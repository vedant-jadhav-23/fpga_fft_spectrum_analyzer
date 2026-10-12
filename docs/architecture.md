# FFT Spectrum Analyzer — System Architecture

## 1. Project Overview

**Target board:** Digilent Nexys-4 DDR  
**FPGA part:** `xc7a100tcsg324-1`  
**FFT:** 64-point, radix-2, decimation-in-frequency (DIF), radix-2 single-path delay feedback (R2SDF) pipeline  
**Arithmetic:** Signed 16-bit fixed-point, nominal Q1.15 representation  
**Display:** VGA 640 × 480  
**Primary demonstration:** Generate a known test tone, process it through the FFT, and display the spectrum.

This document records the intended architecture. Detailed timing, latency, scaling, and interface behavior must be confirmed as the RTL is implemented and verified.

## 2. High-Level Data Flow

```text
                 +----------------------+
                 |    Tone Generator    |
                 |     (test input)     |
                 +----------+-----------+
                            |
                            v
                 +----------------------+
Optional mic --> | Input Select /       |
 interface       | Sample Controller    |
                 +----------+-----------+
                            |
                            v
                 +----------------------+
                 |     64-point FFT     |
                 |   six R2SDF stages   |
                 +----------+-----------+
                            |
                            v
                 +----------------------+
                 | Magnitude Calculator |
                 +----------+-----------+
                            |
                            v
                 +----------------------+
                 |   Spectrum Buffer    |
                 +----------+-----------+
                            |
                            v
                 +----------------------+
                 |  Spectrum Renderer   |
                 +----------+-----------+
                            |
                            v
                 +----------------------+
                 | VGA Sync / RGB Output|
                 +----------------------+
```

The microphone input is an optional extension. The first milestone is a working synthetic-tone path from input through FFT to VGA.

## 3. Main Blocks

### 3.1 Input and Sample Control

- `tone_generator.v` produces a repeatable sinusoidal test signal.
- `input_mux.v` selects the test tone or an optional microphone-derived sample stream.
- `sample_controller.v` defines when samples are accepted and how a 64-sample frame is delimited.
- `pdm_mic_interface.v` is optional and must not block the core demonstration.

The input path must produce samples in the agreed signed Q1.15 format and indicate valid samples using the interface contract.

The synthetic-tone path is the initial priority. Microphone support will be considered only after the primary demonstration is stable.

### 3.2 FFT Core

The intended transform is a 64-point radix-2 DIF FFT implemented as an R2SDF pipeline.

- Number of stages: `log2(64) = 6`.
- Intended delay lengths, in stage order: 32, 16, 8, 4, 2, 1 samples.
- A 64-point FFT has 32 unique twiddle factors for the usual half-circle lookup.
- The DIF algorithm normally emits frequency bins in bit-reversed order unless an output-reordering mechanism is added.

The FFT core is owned by Person 1.

Its exact internal schedule, valid-signal timing, output ordering, and latency must be documented after the stage implementation is verified. A conceptual SDF diagram or unverified RTL must not be treated as a verified implementation.

#### FFT data path

The intended data path consists of:

1. Delay and feedback control for each R2SDF stage.
2. A butterfly that calculates full-width complex sums and differences.
3. Explicit stage scaling and narrowing.
4. Twiddle multiplication on the appropriate difference branch.
5. Pipeline registers and valid-signal alignment.
6. Output-bin handling consistent with the selected DIF ordering.

The exact order of scaling, multiplication, delay-line updates, and register placement must follow the implemented R2SDF schedule.

#### FFT scaling convention

The initial numerical policy uses one-bit scaling at each of the six stages.

Each stage applies a factor of one-half to its butterfly sum and difference branches, using the rounding and narrowing rules defined in `fixed_point.md`.

The butterfly itself does not scale its outputs. The complex multiplier also does not apply an additional stage-level division by two.

The intended overall amplitude scale is `1/64` relative to the unscaled 64-point DFT, subject to finite-precision effects.

The implementation must be checked against the bit-accurate Python reference to confirm that the actual data path follows this convention.

### 3.3 Magnitude and Spectrum Storage

- `magnitude.v` converts complex FFT output `(real, imag)` into a displayable magnitude.
- An exact square-root implementation is not required for the first demonstration. An approximation such as `abs(real) + abs(imag)` may be considered if documented and validated.
- `spectrum_buffer.v` stores magnitude values for the bins to be displayed.
- The bin ordering must account for the FFT core's output ordering.

The input/display owner must decide and document:

- Whether DC and other bins are displayed.
- Which magnitude algorithm is used.
- How magnitudes are scaled and clipped.
- How magnitudes map to bar height.

Magnitude values must not automatically be treated as Q1.15. Their scale depends on the magnitude algorithm, the FFT output scaling, and the chosen display mapping.

### 3.4 VGA Output

- `vga_sync.v` generates horizontal and vertical sync and pixel coordinates for 640 × 480 output.
- `spectrum_renderer.v` draws spectrum bars from the stored bin magnitudes.
- `vga_color.v` determines RGB output for each pixel.

Bring up a static VGA test pattern before integrating the FFT spectrum renderer. This separates display timing problems from FFT and data-path problems.

### 3.5 Top-Level Integration

`fft_spectrum_top.v` connects the board clock and reset, sample source, FFT core, magnitude path, spectrum storage, and VGA signals.

The top module should contain integration wiring and minimal control only. Keep algorithmic logic inside dedicated modules.

## 4. Clocking and Reset

- Use the board clock input selected by the team and constrained in the XDC file.
- Any derived sample rate should be implemented with a clock-enable/sample strobe where practical, rather than creating an unconstrained fabric-generated clock.
- Reset polarity and synchronous/asynchronous behavior must be consistent across modules and documented in `interfaces.md`.
- VGA timing and the FFT sample path may need different clock-enable rates, but any clock-domain crossing must be explicitly designed and verified.

Exact clock frequency, pixel-clock strategy, sample rate, and reset behavior remain decisions to confirm against the board constraints and implementation.

## 5. Fixed-Point Arithmetic

The numerical conventions are specified in `fixed_point.md`.

The agreed initial policy is:

- **Nominal data:** signed 16-bit Q1.15.
- **Butterfly inputs:** signed 16-bit Q1.15.
- **Butterfly outputs:** signed 17-bit values with 15 fractional bits.
- **Butterfly behavior:** exact widened sum and difference; no scaling, rounding, truncation, or saturation inside the module.
- **Complex multiplier:** full-width individual products and sufficiently wide signed intermediate arithmetic.
- **Multiplier output:** signed 16-bit Q1.15 after round-to-nearest, ties away from zero, and saturation.
- **FFT stage scaling:** one-bit scaling per stage, applied explicitly by the stage logic.
- **Twiddle factors:** signed Q1.15 using the forward FFT convention.
- **Overflow:** explicit saturation when narrowing to signed 16-bit values.

The exact placement of scaling and narrowing must match the R2SDF implementation and the bit-accurate Python reference. Do not independently choose different scaling or product slicing in different modules.

## 6. Development Milestones

1. **Display bring-up:** static VGA pattern and verified sync timing.
2. **Input bring-up:** deterministic test tone and sample-valid behavior.
3. **Arithmetic verification:** butterfly completed and initial tests passed; implement and verify the complex multiplier and twiddle lookup.
4. **Stage verification:** one R2SDF stage with correct delay, scaling, and twiddle timing.
5. **FFT verification:** full 64-point output compared with a quantization-aware Python reference.
6. **End-to-end integration:** tone → FFT → magnitude → spectrum buffer → VGA.
7. **Board validation:** synthesize, implement, check timing/resource use, and demonstrate on the Nexys-4 DDR.
8. **Optional extension:** microphone input, only after the primary demonstration is stable.

Each milestone should have a reproducible test or observable acceptance criterion before the team moves to the next one.

## 7. Ownership

- **Person 1:** `rtl/fft/`, FFT testbenches, and `docs/fixed_point.md`.
- **Person 2:** `rtl/input/`, `rtl/display/`, and related unit tests.
- **Person 3:** Python reference/verification, constraints, Vivado scripts, and integration coordination.
- **All team members:** shared interfaces, architecture decisions, review, and end-to-end testing.

## 8. Verification and Integration Rules

- Verify each arithmetic module independently before connecting it to an R2SDF stage.
- Verify one R2SDF stage before replicating the design across all six stages.
- Compare RTL output against a Python reference that reproduces integer arithmetic, twiddle quantization, rounding, saturation, scaling, and output ordering.
- Measure pipeline latency and verify valid-signal alignment in simulation.
- Do not treat successful synthesis as proof of numerical correctness.
- Do not treat successful simulation of an isolated module as proof that the complete FFT works.
- Record changes to interfaces, scaling, latency, and output ordering in the shared documentation.

The initial butterfly has passed its eight directed test cases. All remaining blocks must be verified individually and then as an integrated system.
