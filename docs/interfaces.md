# Module Interfaces and Signal Conventions

## 1. Purpose

This document is the shared contract between the FFT core, input path, display path, and integration owner.

**Important:** The interfaces below are proposed conventions, not a claim that all modules have already been implemented. Before merging dependent modules, the owners must agree on port names, timing, reset behavior, and frame semantics. If an interface changes, update this file and notify the team.

## 2. Global Conventions

- HDL: Verilog.
- Target FPGA: `xc7a100tcsg324-1` on the Digilent Nexys-4 DDR.
- FFT size: 64 complex samples per frame.
- Intended sample/coefficient format: signed 16-bit Q1.15.
- Clock: use the top-level board clock, with clock enables for slower sample updates where practical.
- Signal names: `_in` and `_out` indicate direction where helpful; `_valid` marks meaningful data.
- Do not assume data is valid on every cycle unless the module contract says so.

## 3. Reset Contract — To Confirm

The team must settle these points before integration:

- Reset signal name and polarity (for example, active-high `rst`).
- Whether reset is synchronous or asynchronous.
- Which state, counters, valid flags, and buffers are reset.
- Whether outputs are guaranteed invalid until the first complete frame after reset.

Recommended practice: use one consistent reset convention across the design and document any exceptions. Do not mix reset polarities without explicit inversion and documentation.

## 4. Sample Stream Contract

The proposed sample-stream handshake is:

| Signal | Width | Meaning |
|---|---:|---|
| `clk` | 1 | Active clock for the module |
| `rst` | 1 | Reset; polarity/behavior to be confirmed |
| `sample_valid` | 1 | `sample_in` is a new accepted sample on this clock edge |
| `sample_in` | 16 | Signed real-valued input sample in Q1.15 |

For the first synthetic-tone demonstration, the input is real-valued, so the imaginary input to the FFT can be treated as zero internally or provided as a separate zero-valued signal, depending on the chosen FFT interface.

The sample controller must define whether a frame begins automatically every 64 accepted samples or uses an explicit `frame_start` signal. Do not count invalid cycles as samples.

## 5. Proposed FFT Core Boundary

A possible streaming interface is shown below. This is a proposal to discuss, not a finalized module declaration.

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

The team must decide and document:
- Whether the core accepts a continuous stream or only one sample per specified interval.
- Whether an explicit `frame_start` input is needed.
- Whether `output_valid` marks each individual FFT bin.
- Whether `output_bin` is provided by the core or inferred by downstream logic.
- Whether output bins are bit-reversed or natural-order.
- Whether a `frame_done` signal is needed.
- Pipeline latency and behavior when samples are not valid.

Do not use this example declaration unchanged until the FFT owner has confirmed the implementation supports the contract.

## 6. FFT Output Ordering and Frame Semantics

For a radix-2 DIF FFT, the usual output order is bit-reversed. The team must choose one of these approaches:

1. The FFT core reorders bins to natural order; or
2. The core emits bit-reversed bins and the spectrum-buffer/display path maps each bin to its correct index.

Choose one approach and test it with a known-bin sinusoid. Document the choice here once implemented.

A frame contains 64 accepted input samples. The design must specify how output samples are associated with frames and when the first valid output appears. Do not infer exact latency from the number of stages alone; verify it in simulation.

## 7. Display Interface

Proposed logical signals between the spectrum data path and VGA renderer:

| Signal | Suggested width | Meaning |
|---|---:|---|
| `bin_write_en` | 1 | Write a magnitude value into the spectrum buffer |
| `bin_write_addr` | 6 | FFT bin index, 0–63 |
| `bin_magnitude` | 16 | Scaled magnitude value |
| `pixel_x` | 10 | Horizontal pixel coordinate |
| `pixel_y` | 10 | Vertical pixel coordinate |
| `video_active` | 1 | Pixel lies inside the visible region |
| `hsync` | 1 | Horizontal synchronization output |
| `vsync` | 1 | Vertical synchronization output |
| `red`, `green`, `blue` | TBD | RGB channel widths; decide based on board/VGA output wiring |

These are logical suggestions. Actual RGB widths and physical pin mappings must match the Nexys-4 DDR board and selected XDC constraints.

## 8. Fixed-Point Interface Rules

- All FFT real and imaginary samples use signed 16-bit values unless a module explicitly documents a wider internal result.
- Declare signed values with `signed`; verify expression sizing and sign extension in Verilog.
- Twiddle factors use the same documented convention.
- Product widths, rounding/truncation, stage scaling, and overflow behavior are defined in `fixed_point.md`.
- Magnitude output is not automatically Q1.15; its scale and clipping range must be documented separately.

## 9. Interface Change Procedure

Before changing a shared interface:
1. Tell the other module owners.
2. Update this document in the same branch/PR as the interface change.
3. Update all affected module instantiations and testbenches.
4. Run unit tests and the relevant integration simulation.
5. Record any changed latency, ordering, or scaling assumptions.
