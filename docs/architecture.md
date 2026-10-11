# FFT Spectrum Analyzer — System Architecture

## 1. Project Overview

**Target board:** Digilent Nexys-4 DDR  
**FPGA part:** `xc7a100tcsg324-1`  
**FFT:** 64-point, radix-2, decimation-in-frequency (DIF), radix-2 single-path delay feedback (R2SDF) pipeline  
**Arithmetic:** Signed 16-bit fixed-point, intended Q1.15 representation  
**Display:** VGA 640 × 480  
**Primary demonstration:** Generate a known test tone, process it through the FFT, and display the spectrum.

> This document records the current intended architecture. Detailed timing, latency, scaling, and interface choices must be confirmed as the RTL is implemented and verified.

## 2. High-Level Data Flow

```text
                  +----------------------+
                  |   Tone Generator     |
                  |   (test input)       |
                  +----------+-----------+
                             |
                             v
                  +----------------------+
 Optional mic --> | Input Select /       |
   interface     | Sample Controller    |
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
                  | Spectrum Renderer    |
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

The input path must produce samples in the agreed signed fixed-point format and indicate valid samples using the interface contract.

### 3.2 FFT Core

The intended transform is a 64-point radix-2 DIF FFT implemented as an R2SDF pipeline.

- Number of stages: `log2(64) = 6`.
- Intended delay lengths, in stage order: 32, 16, 8, 4, 2, 1 samples.
- A 64-point FFT has 32 unique twiddle factors for the usual half-circle lookup.
- The DIF algorithm normally emits frequency bins in bit-reversed order unless an output reordering mechanism is added.

The FFT core is owned by Person 1. Its exact internal schedule, valid-signal timing, output ordering, and latency must be documented after the stage implementation is verified. Do not assume that a conceptual SDF diagram or unverified RTL is a correct implementation.

### 3.3 Magnitude and Spectrum Storage

- `magnitude.v` converts the complex FFT output `(real, imag)` into a displayable magnitude.
- An exact square-root implementation is not required for the first demonstration; an approximation such as `abs(real) + abs(imag)` may be considered if documented and validated.
- `spectrum_buffer.v` stores the magnitude values for the bins to be displayed.
- The bin ordering must account for the FFT core's output ordering.

The team must decide whether DC and other bins are displayed, how magnitudes are scaled, and whether values are clipped to fit the bar height.

### 3.4 VGA Output

- `vga_sync.v` generates horizontal and vertical sync and pixel coordinates for 640 × 480 output.
- `spectrum_renderer.v` draws spectrum bars from the stored bin magnitudes.
- `vga_color.v` determines RGB output for each pixel.

Bring up a static VGA test pattern before integrating the FFT spectrum renderer. This separates display timing problems from FFT/data-path problems.

### 3.5 Top-Level Integration

`fft_spectrum_top.v` connects the board clock and reset, sample source, FFT core, magnitude path, spectrum storage, and VGA signals.

The top module should contain integration wiring and minimal control only. Keep algorithmic logic inside dedicated modules.

## 4. Clocking and Reset

- Use the board clock input selected by the team and constrained in the XDC file.
- Any derived sample rate should be implemented with a clock-enable/sample strobe where practical, rather than creating an unconstrained fabric-generated clock.
- The reset polarity and synchronous/asynchronous behavior must be consistent across modules and documented in `interfaces.md`.
- The VGA timing and FFT sample path may need different clock-enable rates, but any clock-domain crossing must be explicitly designed and verified.

Exact clock frequency, pixel clock strategy, sample rate, and reset behavior remain decisions to confirm against the board constraints and implementation.

## 5. Fixed-Point Arithmetic

The intended data format is signed 16-bit Q1.15. The team must define:
- Twiddle coefficient representation.
- Product width and the bit slice used after multiplication.
- Whether each FFT stage scales by 1/2 or uses another scaling scheme.
- Rounding versus truncation.
- Overflow handling (wrap or saturation).
- How magnitude values are scaled for display.

These rules are specified in `fixed_point.md`. Do not independently choose different scaling or slicing in different modules.

## 6. Development Milestones

1. **Display bring-up:** static VGA pattern and verified sync timing.
2. **Input bring-up:** deterministic test tone and sample-valid behavior.
3. **Arithmetic verification:** butterfly, complex multiplier, and twiddle lookup unit tests.
4. **Stage verification:** one R2SDF stage with correct delay and twiddle timing.
5. **FFT verification:** full 64-point output compared with a quantization-aware Python reference.
6. **End-to-end integration:** tone → FFT → magnitude → spectrum buffer → VGA.
7. **Board validation:** synthesize, implement, check timing/resource use, and demonstrate on the Nexys-4 DDR.
8. **Optional extension:** microphone input, only after the primary demo is stable.

## 7. Ownership

- **Person 1:** `rtl/fft/`, FFT testbenches, and `docs/fixed_point.md`.
- **Person 2:** `rtl/input/`, `rtl/display/`, and related unit tests.
- **Person 3:** Python reference/verification, constraints, Vivado scripts, and integration coordination.
- **All team members:** shared interfaces, architecture decisions, review, and end-to-end testing.
