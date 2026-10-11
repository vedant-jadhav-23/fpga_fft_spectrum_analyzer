# Verification Plan

## 1. Goal

Verify the FFT arithmetic and data ordering independently before the complete design is tested on the Nexys-4 DDR.

## 2. Unit Tests

| Unit | Minimum tests | Expected result |
|---|---|---|
| Butterfly | Zero inputs, equal inputs, opposite inputs, signed values | Correct complex sums and differences under the chosen scaling rule |
| Complex multiplier | Real-only, imaginary-only, positive/negative operands, boundary values | Correct result with documented product slicing and rounding |
| Twiddle ROM | All addresses, boundary addresses, signed coefficients | Correct table contents and twiddle sign convention |
| Delay line | Reset, impulse sequence, continuous samples | Correct delay length and ordering |
| R2SDF stage | Known short sequences, valid gaps if supported | Correct feedback schedule, butterfly selection, and twiddle timing |
| Tone generator | Reset and multiple phase cycles | Repeatable periodic output with expected frequency/phase behavior |
| Magnitude | Real-only, imaginary-only, zero, mixed signs | Correct magnitude approximation and scaling |
| VGA sync | Frame and line timing | Expected visible area and sync timing for the selected mode |

## 3. FFT-Level Tests

### 3.1 Zero input

Input: 64 zero-valued samples.

Expected: all FFT bins are zero, apart from any documented implementation artifacts. Ideally, no nonzero bins occur.

### 3.2 Impulse input

Input: one nonzero sample followed by 63 zeros.

Expected: all frequency bins have the same ideal magnitude. Exact values depend on the FFT scaling strategy and fixed-point quantization.

### 3.3 Known-bin sinusoid

Input: a real sinusoid at a frequency corresponding to an integer FFT bin.

Expected: a dominant response at the corresponding bin(s). For a real-valued sinusoid, positive- and negative-frequency components appear in the two-sided spectrum. Account for output ordering and leakage caused by quantization.

### 3.4 Multiple tones

Input: a sum of two sinusoids at distinct FFT-bin frequencies.

Expected: dominant responses at the expected bins for both tones.

## 4. Python Reference Comparison

Use NumPy as the mathematical baseline. Ensure the comparison accounts for:
- The chosen FFT sign convention.
- DIF output ordering.
- Fixed-point coefficient quantization.
- Stage scaling.
- Product truncation/rounding.
- Output latency and frame boundaries.

First compare ideal floating-point behavior to establish algorithm correctness. Then use a quantization-aware reference or equivalent fixed-point model to compare bit-accurate behavior.

## 5. Integration Tests

1. Static VGA pattern without FFT data.
2. Tone generator output observed in simulation.
3. FFT core tested independently against Python.
4. FFT output connected to magnitude and spectrum buffer.
5. Complete tone-to-VGA demonstration.
6. Optional microphone path only after the synthetic-tone path is stable.

## 6. FPGA Validation

- Confirm the selected Vivado part is `xc7a100tcsg324-1`.
- Confirm XDC pin assignments correspond to the Nexys-4 DDR.
- Run synthesis and implementation.
- Review timing summary and resource utilization.
- Check reset behavior after programming the board.
- Demonstrate the expected spectrum for one or more known tones.
- Record any differences between simulation and hardware.

## 7. Acceptance Criteria

The primary demonstration is accepted when:
- The design synthesizes and implements for the target FPGA.
- A deterministic test tone reaches the FFT core.
- The FFT output has the expected dominant bin(s), allowing for documented scaling and fixed-point error.
- The VGA displays a stable, interpretable spectrum.
- Test results and any known limitations are documented.
