# Module Interfaces and Signal Conventions

## 1. Purpose

This document defines the shared interface contract between the FFT core, input path, display path, and integration owner.

Interfaces marked **Finalized** are the conventions agreed upon for the initial implementation. Interfaces marked **Provisional** must be verified or finalized before dependent modules are integrated.

If an interface changes, update this document and notify all affected team members.

## 2. Global Conventions

- **HDL:** Verilog.
- **Target FPGA:** `xc7a100tcsg324-1`.
- **Board:** Digilent Nexys-4 DDR.
- **FFT size:** 64 complex samples per frame.
- **Input and FFT data:** Signed 16-bit Q1.15, unless explicitly documented otherwise.
- **Clocking:** Use the board clock and clock-enable signals for slower sample rates where practical.
- **Naming:** Use descriptive names and `_in`, `_out`, and `_valid` suffixes where helpful.
- **Data validity:** A data value must only be consumed when its corresponding valid signal indicates that it is meaningful.

## 3. Reset Contract

**Status: Provisional for the complete system.**

The initial system-level convention is:

- Reset signal: `rst`.
- Polarity: active-high.
- Reset behavior: synchronous reset for sequential modules.
- Combinational modules do not require a reset.
- Sequential modules must initialize their control state and valid flags on reset.

The exact board-level reset source, reset conditioning, and reset behavior of individual modules must be verified during integration.

The combinational butterfly defined in Section 6 has no clock or reset ports.

## 4. Sample Stream Contract

The input path supplies a stream of real-valued samples.

| Signal | Width | Meaning |
|---|---:|---|
| `clk` | 1 | Active system clock |
| `rst` | 1 | Active-high reset for sequential logic |
| `sample_valid` | 1 | `sample_in` contains a new sample accepted on this clock edge |
| `sample_in` | 16 | Signed Q1.15 real-valued input sample |

The initial synthetic-tone input is real-valued. The FFT's imaginary input component is therefore zero for each input sample.

A sample is accepted only on a rising clock edge where `sample_valid` is high and reset is inactive.

One frame contains 64 accepted samples. The sample controller and FFT core must agree on frame boundaries and on the behavior when valid samples are separated by invalid cycles.

**Status:** The exact frame-start mechanism and supported input cadence remain provisional until the FFT architecture and controller are implemented and tested.

## 5. FFT Core Boundary

The intended FFT core is a 64-point radix-2 DIF FFT implemented using an R2SDF pipeline.

The proposed external data interface is:

```verilog
module fft64_core (
    input  wire clk,
    input  wire rst,

    input  wire sample_valid,
    input  wire signed [15:0] sample_real_in,
    input  wire signed [15:0] sample_imag_in,

    output wire output_valid,
    output wire signed [15:0] output_real,
    output wire signed [15:0] output_imag,
    output wire [5:0] output_bin
);
```

This declaration is a **proposed interface**, not a verified implementation.

Before finalizing it, the FFT owner must verify:

- Whether the core accepts one sample every clock or supports gaps between valid samples.
- Whether a `frame_start` input is necessary.
- Whether `output_valid` marks each individual FFT bin.
- How `output_bin` is generated.
- Whether a `frame_done` signal is needed.
- The output latency and frame association.
- The scaling and numerical range of the 16-bit outputs.
- The FFT output ordering.

If the core requires a different interface, update this contract before integration.

## 6. Butterfly Module Interface

**Status: Finalized for the initial combinational implementation.**

The butterfly calculates the complex sum and difference of two complex inputs:

\[
U=A+B,\qquad V=A-B
\]

The module does not perform twiddle multiplication. That operation belongs in `complex_mult.v`.

### Verilog interface

```verilog
module butterfly (
    input  wire signed [15:0] a_real,
    input  wire signed [15:0] a_imag,
    input  wire signed [15:0] b_real,
    input  wire signed [15:0] b_imag,

    output wire signed [16:0] sum_real,
    output wire signed [16:0] sum_imag,
    output wire signed [16:0] diff_real,
    output wire signed [16:0] diff_imag
);
```

### Butterfly conventions

- Inputs are signed 16-bit Q1.15 values.
- Outputs are signed 17-bit values with 15 fractional bits.
- The output width preserves the full sum and difference of any two signed 16-bit inputs.
- No rounding, truncation, saturation, or scaling is performed.
- The module is combinational and has no clock or reset ports.
- The surrounding FFT stage is responsible for subsequent twiddle multiplication and any required scaling.

The implementation must use explicit sign extension before arithmetic.

## 7. FFT Output Ordering and Frame Semantics

A radix-2 DIF FFT commonly produces frequency bins in bit-reversed order.

The implementation will use one of the following approaches:

1. Reorder bins to natural frequency order inside the FFT core; or
2. Preserve bit-reversed output order and map each bin to the appropriate display-buffer address.

The final choice must be documented after the FFT architecture is verified.

The implementation must also define:

- The first valid output cycle after a frame is accepted.
- The number and ordering of valid output bins per frame.
- The behavior when input samples contain gaps.
- Whether frame boundaries require an explicit signal.

The actual pipeline latency must be measured in simulation rather than inferred from the number of stages.

## 8. Display Interface

The proposed logical signals between the spectrum data path and VGA renderer are:

| Signal | Suggested width | Meaning |
|---|---:|---|
| `bin_write_en` | 1 | Write a magnitude value into the spectrum buffer |
| `bin_write_addr` | 6 | Spectrum-buffer address, 0–63 |
| `bin_magnitude` | 16 | Scaled magnitude value |
| `pixel_x` | 10 | Horizontal pixel coordinate |
| `pixel_y` | 10 | Vertical pixel coordinate |
| `video_active` | 1 | Pixel is within the visible display area |
| `hsync` | 1 | Horizontal synchronization |
| `vsync` | 1 | Vertical synchronization |
| `red`, `green`, `blue` | TBD | RGB output channels |

The target display mode is 640 × 480.

Actual RGB widths, synchronization polarity, timing, and physical pin mappings must match the selected Nexys-4 DDR VGA implementation and XDC constraints.

The spectrum buffer must account for the FFT's selected output ordering.

## 9. Fixed-Point Interface Rules

- FFT input samples and nominal FFT outputs use signed 16-bit Q1.15 values.
- Internal modules may use wider signed values when needed to preserve precision or prevent overflow.
- The butterfly inputs are 16-bit signed Q1.15; its outputs are 17-bit signed values with 15 fractional bits.
- Twiddle factors use the fixed-point representation specified in `fixed_point.md`.
- Complex multiplication must preserve sufficient intermediate product width before rescaling.
- Product slicing, rounding, stage scaling, and overflow policy must be documented in `fixed_point.md`.
- Magnitude output is not automatically Q1.15. Its scale, width, and clipping behavior must be specified separately.

The butterfly's 17-bit output does not imply that every FFT stage uses 17-bit values. The stage implementation must explicitly define how the widened values are consumed or converted.

## 10. Interface Change Procedure

Before changing a shared interface:

1. Notify the affected module owners.
2. Update this document in the same branch or pull request as the interface change.
3. Update affected module instantiations and testbenches.
4. Run unit tests and relevant integration simulations.
5. Record any changes to latency, ordering, scaling, or reset behavior.

## 11. Current Implementation Status

| Component | Status |
|---|---|
| Global data representation | Intended Q1.15 convention |
| Butterfly interface | Finalized for initial implementation |
| Butterfly arithmetic | To be implemented and tested |
| Complex multiplier interface | To be defined |
| R2SDF stage interface | To be defined and verified |
| FFT core streaming interface | Provisional |
| FFT output ordering | To be finalized |
| FFT latency and frame control | To be verified |
| Display interface | Provisional |
| Board pin assignments | To be verified against the official Nexys-4 DDR constraints |
