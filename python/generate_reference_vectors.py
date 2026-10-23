#!/usr/bin/env python3
"""Generate deterministic test vectors and a bit-accurate integer R2SDF reference.

Run from this directory or pass --outdir. The generated .hex files are read
by tb_sdf_stage.v and tb_fft64_core.v. This script is intentionally independent
of RTL expressions and uses Python integer arithmetic for products/rounding.
"""
from __future__ import annotations
import argparse
import math
import random
from pathlib import Path
import numpy as np

QMIN, QMAX = -32768, 32767

# Exact integer table matching the documented forward-FFT Q1.15 convention.
TWIDDLES = [
    (32767, 0), (32610, -3212), (32138, -6393), (31357, -9512),
    (30274, -12540), (28899, -15447), (27246, -18205), (25330, -20788),
    (23170, -23170), (20788, -25330), (18205, -27246), (15447, -28899),
    (12540, -30274), (9512, -31357), (6393, -32138), (3212, -32610),
    (0, -32768), (-3212, -32610), (-6393, -32138), (-9512, -31357),
    (-12540, -30274), (-15447, -28899), (-18205, -27246), (-20788, -25330),
    (-23170, -23170), (-25330, -20788), (-27246, -18205), (-28899, -15447),
    (-30274, -12540), (-31357, -9512), (-32138, -6393), (-32610, -3212),
]

def sat16(x: int) -> int:
    return min(QMAX, max(QMIN, int(x)))

def round_away_div(value: int, divisor: int) -> int:
    """Round value/divisor to nearest integer; exact ties away from zero."""
    mag = (abs(value) + divisor // 2) // divisor
    return -mag if value < 0 else mag

def scale_half(value: int) -> int:
    # Matches stage rule: signed round-to-nearest, ties away from zero.
    return sat16(round_away_div(value, 2))

def complex_mult_q15(a: tuple[int, int], b: tuple[int, int]) -> tuple[int, int]:
    ar, ai = a
    br, bi = b
    real_wide = ar * br - ai * bi
    imag_wide = ar * bi + ai * br
    return (
        sat16(round_away_div(real_wide, 1 << 15)),
        sat16(round_away_div(imag_wide, 1 << 15)),
    )

def stage_model(samples: list[tuple[int, int]], depth: int, tw_step: int):
    """Model one stage over its compact stream of accepted samples.

    Returns only valid output transactions. The first `depth` accepted
    samples prime the stage and produce no valid output.
    """
    delay = [(0, 0) for _ in range(depth)]  # newest at [0], oldest at [-1]
    phase_count = 0
    seen = 0
    output: list[tuple[int, int]] = []
    for x in samples:
        delayed = delay[-1]
        if phase_count < depth:
            # Fill phase: shift current input into the delay.
            delay = [x] + delay[:-1]
            if seen >= depth:
                output.append(delayed)
        else:
            # Compute phase: butterfly delayed A and current B.
            sr = scale_half(delayed[0] + x[0])
            si = scale_half(delayed[1] + x[1])
            dr = scale_half(delayed[0] - x[0])
            di = scale_half(delayed[1] - x[1])
            tw_idx = ((phase_count - depth) * tw_step) % 32
            rotated = complex_mult_q15((dr, di), TWIDDLES[tw_idx])
            # DIF SDF: sum leaves now; twiddled difference is fed back.
            output.append((sr, si))
            delay = [rotated] + delay[:-1]

        seen += 1
        phase_count = (phase_count + 1) % (2 * depth)
    return output

def core_model(samples: list[tuple[int, int]]) -> list[tuple[int, int]]:
    values = samples
    for depth, step in [(32,1), (16,2), (8,4), (4,8), (2,16), (1,0)]:
        values = stage_model(values, depth, step)
    return values

def bit_reverse6(value: int) -> int:
    return int(f"{value:06b}"[::-1], 2)

def round_float_away(value: float) -> int:
    return math.floor(value + 0.5) if value >= 0 else math.ceil(value - 0.5)

def make_core_frames() -> list[list[tuple[int, int]]]:
    frames: list[list[tuple[int, int]]] = []
    # Frame 0: all zeros.
    frames.append([(0, 0) for _ in range(64)])
    # Frame 1: impulse, expected to spread evenly across all bins.
    frames.append([(16384, 0)] + [(0, 0) for _ in range(63)])
    # Frame 2: real cosine at bin 5.
    frames.append([
        (round_float_away(6000 * math.cos(2 * math.pi * 5 * n / 64)), 0)
        for n in range(64)
    ])
    # Frame 3: sum of two real cosines at bins 3 and 11.
    frames.append([
        (round_float_away(
            4000 * math.cos(2 * math.pi * 3 * n / 64)
            + 3000 * math.cos(2 * math.pi * 11 * n / 64)
        ), 0)
        for n in range(64)
    ])
    # Frame 4: deterministic complex-valued stress frame with both signs.
    rng = random.Random(0xFF764)
    frames.append([(rng.randint(-5000, 5000), rng.randint(-5000, 5000))
                   for _ in range(64)])
    # Frame 5: alternating-sign complex sequence, useful for signed-path stress.
    frames.append([
        (12000 if (n & 1) == 0 else -12000,
         -9000 if (n & 2) == 0 else 9000)
        for n in range(64)
    ])
    return frames

def make_stage_samples() -> list[tuple[int, int]]:
    vals = [
        (32767, -32768), (-32768, 32767), (32767, 32767),
        (-32768, -32768), (1, -1), (-1, 1), (3, -3), (-3, 3),
    ]
    rng = random.Random(0x5DF)
    vals.extend((rng.randint(-24000, 24000), rng.randint(-24000, 24000))
                for _ in range(88))
    return vals  # 96 accepted samples

def pack_input(valid: int, sample: tuple[int, int]) -> int:
    r, i = sample
    return ((valid & 1) << 32) | ((r & 0xFFFF) << 16) | (i & 0xFFFF)

def write_hex(path: Path, values: list[int], width: int):
    path.write_text("".join(f"{v:0{width}X}\n" for v in values))

def with_gaps(samples: list[tuple[int, int]], every: int):
    """Insert one invalid cycle after each `every` accepted samples."""
    cycles = []
    for idx, sample in enumerate(samples, 1):
        cycles.append((1, sample))
        if idx % every == 0:
            cycles.append((0, (0, 0)))
    return cycles

def ideal_frame_errors(frames, outputs):
    """Check model frames against numpy FFT/64, mapping bit-reversed stream bins."""
    reports = []
    for frame_idx, frame in enumerate(frames):
        stream = outputs[frame_idx * 64:(frame_idx + 1) * 64]
        if len(stream) != 64:
            break
        by_bin = {bit_reverse6(j): complex(stream[j][0], stream[j][1]) for j in range(64)}
        x = np.array([complex(r, i) for r, i in frame], dtype=np.complex128)
        ideal = np.fft.fft(x) / 64.0
        max_err = max(abs(by_bin[k] - ideal[k]) for k in range(64))
        reports.append((frame_idx, max_err))
    return reports

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--outdir", default=".", help="directory for generated .hex files")
    args = parser.parse_args()
    out = Path(args.outdir)
    out.mkdir(parents=True, exist_ok=True)

    # Stage test: 96 valid samples, with one bubble after every third sample.
    stage_samples = make_stage_samples()
    stage_cycles = with_gaps(stage_samples, every=3)
    assert len(stage_cycles) == 128
    stage_expected = stage_model(stage_samples, depth=4, tw_step=8)
    assert len(stage_expected) == 92
    write_hex(out / "tb_sdf_stage_input.hex",
              [pack_input(v, x) for v, x in stage_cycles], 9)
    write_hex(out / "tb_sdf_stage_expected.hex",
              [((r & 0xFFFF) << 16) | (i & 0xFFFF) for r, i in stage_expected], 8)

    frames = make_core_frames()
    core_samples = [x for frame in frames for x in frame]
    core_cycles = with_gaps(core_samples, every=10)
    assert len(core_cycles) == 422
    core_expected = core_model(core_samples)
    assert len(core_expected) == len(core_samples) - 63 == 321
    expected_packed = []
    for idx, (r, i) in enumerate(core_expected):
        bin_num = bit_reverse6(idx % 64)
        expected_packed.append(((bin_num & 0x3F) << 32)
                                | ((r & 0xFFFF) << 16) | (i & 0xFFFF))
    write_hex(out / "tb_fft64_core_input.hex",
              [pack_input(v, x) for v, x in core_cycles], 9)
    write_hex(out / "tb_fft64_core_expected.hex", expected_packed, 10)

    reports = ideal_frame_errors(frames, core_expected)

    # Independent qualitative checks on the bit-accurate reference:
    # frame 0 must be zero; impulse must have equal magnitude in every bin;
    # real tones must peak at the expected positive/negative frequency bins.
    assert all(value == (0, 0) for value in core_expected[:64])
    impulse = core_expected[64:128]
    impulse_bins = [complex(r, i) for r, i in impulse]
    assert max(impulse_bins, key=abs) == min(impulse_bins, key=abs)
    for frame_idx, expected_peaks in [(2, {5, 59}), (3, {3, 61, 11, 53})]:
        frame_values = core_expected[frame_idx*64:(frame_idx+1)*64]
        by_bin = {bit_reverse6(j): complex(frame_values[j][0], frame_values[j][1])
                  for j in range(64)}
        peak_bins = {k for k, val in by_bin.items()
                     if abs(val) >= max(abs(v) for v in by_bin.values()) * 0.70}
        assert expected_peaks.issubset(peak_bins), (
            f"tone frame {frame_idx}: expected peaks {expected_peaks}, observed {peak_bins}"
        )

    print("Generated reference vectors:")
    print(f"  stage input cycles: {len(stage_cycles)}; accepted samples: {len(stage_samples)}")
    print(f"  stage expected outputs: {len(stage_expected)}")
    print(f"  core input cycles: {len(core_cycles)}; accepted samples: {len(core_samples)}")
    print(f"  core expected outputs: {len(core_expected)} (warm-up loss: 63 samples)")
    print("  core output-bin convention: bit-reversed index, repeating every 64 outputs")
    print("Model-vs-ideal NumPy FFT/64 max complex error by complete frame:")
    for frame_idx, err in reports:
        print(f"  frame {frame_idx}: {err:.3f} integer LSB")
    if reports and max(err for _, err in reports) > 80:
        raise SystemExit("Reference sanity check failed: error from ideal FFT unexpectedly large.")

if __name__ == "__main__":
    main()
