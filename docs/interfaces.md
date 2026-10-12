# Module Interfaces and Signal Conventions

## 1. Purpose

This document defines the shared interface contract between the FFT core, input path, display path, and integration owner.

Interfaces marked **Finalized** are agreed conventions for the initial implementation. Interfaces marked **Provisional** must be verified or finalized before dependent modules are integrated.

If an interface changes, update this document and notify all affected team members.

## 2. Global Conventions

- **HDL:** Verilog.
- **Target FPGA:** `xc7a100tcsg324-1`.
- **Board:** Digilent Nexys-4 DDR.
- **FFT size:** 64 complex samples per frame.
- **Nominal input and narrowed FFT data:** Signed 16-bit Q1.15.
- **Internal arithmetic:** Wider signed values where needed to preserve intermediate precision.
- **Clocking:** Use the board clock and clock-enable signals for slower sample rates where practical.
- **Naming:** Use descriptive names and `_in`, `_out`, and `_valid` suffixes where helpful.
- **Data validity:** A data value must only be consumed when its corresponding valid signal indicates that it is meaningful.

The fixed-point rules are specified in `fixed_point.md`.

## 3. Reset Contract

**Status: Provisional for the complete system.**

The initial system-level convention is:

- Reset signal: `rst`.
- Polarity: active-high.
- Reset behavior: synchronous reset for sequential modules.
- Combinational modules do not require a reset.
- Sequential modules must initialize their control state and valid flags on reset.

The exact board-level reset source, reset conditioning, and reset behavior of individual modules must be verified during integration.

The combinational butterfly and proposed combinational complex multiplier have no clock or reset ports.

## 4. Sample Stream Contract

The input path supplies a stream of real-valued samples.

| Signal | Width | Meaning |
|---|---:|---|
| `clk` | 1 | Active system clock |
| `rst` | 1 | Active-high reset for sequential logic |
| `sample_valid` | 1 | A new sample is available for acceptance |
| `sample_in` | 16 | Signed Q1.15 real-valued input sample |

The initial synthetic-tone input is real-valued. The FFT imaginary input component is therefore zero for each input sample.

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

The intended numerical convention is one-bit scaling per FFT stage, for six stages and an overall nominal scale factor of `1/64`. The actual R2SDF implementation must demonstrate this behavior before the interface is considered verified.

If the core requires a different interface, update this contract before integration.

## 6. Butterfly Module Interface

**Status: Finalized and initially tested.**

The butterfly calculates the complex sum and difference of two complex inputs:

`U = A + B`

`V = A - B`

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
- The surrounding FFT stage is responsible for stage scaling and subsequent twiddle multiplication.

The implementation uses explicit sign extension before arithmetic.

The initial testbench covers eight test cases, including positive and negative values and cases requiring the 17th output bit. All eight tests passed after correcting an incorrect expected value in the testbench.

## 7. Complex Multiplier Interface

**Status: Proposed contract; RTL and testbench pending.**

The complex multiplier computes:

`(a_real + j*a_imag) * (b_real + j*b_imag)`

Its proposed interface is:

```verilog
module complex_mult (
    input  wire signed [15:0] a_real,
    input  wire signed [15:0] a_imag,
    input  wire signed [15:0] b_real,
    input  wire signed [15:0] b_imag,

    output wire signed [15:0] product_real,
    output wire signed [15:0] product_imag
);
```

### Arithmetic conventions

- Inputs are signed 16-bit Q1.15 values.
- Individual products are signed 32-bit values with 30 fractional bits.
- Intermediate real and imaginary combinations use sufficiently wide signed arithmetic.
- Conversion back to Q1.15 uses round-to-nearest, with halfway cases rounded away from zero.
- Out-of-range narrowed results saturate to the signed 16-bit range.
- The multiplier does not perform FFT stage scaling.
- The proposed multiplier is combinational and has no clock or reset ports.

The RTL must implement the specified signed rounding and saturation explicitly. The interface and numerical behavior must be verified by a dedicated testbench before integration.

## 8. R2SDF Stage Interface and Scaling

**Status: Proposed numerical contract; module interface and timing pending verification.**

Each R2SDF stage implements its portion of the radix-2 DIF FFT data path, including delay storage, butterfly operations, and the required twiddle multiplication.

The intended stage-level numerical behavior is:

1. Produce full-width butterfly sum and difference values.
2. Apply one-bit scaling to each branch using the agreed signed rounding rule.
3. Convert the scaled values to signed 16-bit Q1.15 with saturation if necessary.
4. Apply the required twiddle multiplication to the appropriate difference branch.
5. Align the twiddle address and data with the correct pipeline sample.

The exact ordering of scaling, multiplication, registers, and delay-line updates must match the chosen R2SDF schedule. It must be verified through stage-level simulation rather than inferred from this description alone.

The stage module's clock, reset, valid signals, delay-line control, twiddle address, and output timing remain to be finalized during implementation.

**Important:** The complex multiplier must not introduce another implicit division by two. Stage scaling is owned by the R2SDF stage.

## 9. FFT Output Ordering and Frame Semantics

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
- Whether a reorder buffer is needed.

The actual pipeline latency must be measured in simulation rather than inferred from the number of stages.

## 10. Display Interface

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

Magnitude scaling, clipping, and bar-height mapping must be defined by the input/display owner.

## 11. Fixed-Point Interface Rules

- FFT input samples and nominal narrowed FFT outputs use signed 16-bit Q1.15 values.
- Internal modules may use wider signed values to preserve precision or prevent overflow.
- The butterfly inputs are signed 16-bit Q1.15; its outputs are signed 17-bit values with 15 fractional bits.
- The complex multiplier returns signed 16-bit Q1.15 values using round-to-nearest, ties away from zero, and saturation.
- FFT stages apply one-bit scaling per stage; the multiplier does not apply stage scaling.
- Twiddle factors use signed Q1.15 values and the forward FFT convention.
- Magnitude output is not automatically Q1.15. Its scale, width, and clipping behavior must be specified separately.

The exact narrowing points, twiddle quantization, and scaling order must be consistent with `fixed_point.md` and the bit-accurate Python reference model.

## 12. Interface Change Procedure

Before changing a shared interface:

1. Notify the affected module owners.
2. Update this document in the same branch or pull request as the interface change.
3. Update affected module instantiations and testbenches.
4. Run unit tests and relevant integration simulations.
5. Record any changes to latency, ordering, scaling, or reset behavior.

## 13. Current Implementation Status

| Component | Status |
|---|---|
| Global data representation | Q1.15 convention established |
| Butterfly interface | Finalized |
| Butterfly arithmetic | Implemented; initial testbench passed |
| Complex multiplier interface | Proposed; implementation pending |
| R2SDF stage numerical policy | Proposed; implementation pending |
| R2SDF stage interface and timing | To be defined and verified |
| FFT core streaming interface | Provisional |
| FFT output ordering | To be finalized |
| FFT latency and frame control | To be verified |
| Display interface | Provisional |
| Board pin assignments | To be verified against official Nexys-4 DDR constraints |
