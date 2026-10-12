# Verification Plan

## 1. Goal

Verify the FFT arithmetic, pipeline behavior, scaling, and data ordering independently before testing the complete design on the Nexys-4 DDR.

Verification proceeds from individual combinational modules to sequential R2SDF stages, the complete FFT, and finally the FPGA hardware.

The fixed-point conventions are defined in `fixed_point.md`. All RTL tests and the Python reference must use consistent integer arithmetic, twiddle quantization, rounding, saturation, stage scaling, and output ordering.

## 2. Unit Tests

| Unit | Minimum tests | Expected result |
|---|---|---|
| Butterfly | Zero inputs, equal inputs, opposite inputs, positive and negative values, boundary values | Correct unscaled complex sums and differences with signed 17-bit outputs |
| Complex multiplier | Real-only, imaginary-only, positive/negative operands, boundary values, rounding cases, overflow cases | Correct Q1.15 result using the specified rounding and saturation rules |
| Twiddle ROM | All addresses, boundary addresses, signed coefficients, special coefficients | Correct table contents, quantization, and forward FFT sign convention |
| Delay line | Reset, impulse sequence, continuous samples | Correct delay length and ordering |
| R2SDF stage | Known short sequences, valid gaps if supported, scaling boundaries | Correct feedback schedule, butterfly selection, scaling, and twiddle timing |
| Tone generator | Reset and multiple phase cycles | Repeatable periodic output with expected frequency and phase behavior |
| Magnitude | Real-only, imaginary-only, zero, mixed signs, maximum inputs | Correct magnitude algorithm, output width, scaling, and clipping |
| VGA sync | Frame and line timing | Expected visible area and sync timing for the selected mode |

### 2.1 Butterfly verification status

The initial `butterfly.v` testbench covers eight directed test cases:

- Zero inputs.
- Positive inputs.
- Negative inputs.
- Mixed positive and negative inputs.
- Maximum positive inputs.
- Minimum negative inputs.
- Large positive sums.
- Large negative differences.

**Status:** All eight initial tests passed after correcting an incorrect expected result in the testbench.

These tests verify the butterfly's unscaled 17-bit sum and difference behavior. They do not verify FFT stage scaling or complex multiplication.

### 2.2 Complex multiplier verification

The complex multiplier must be checked for:

- Correct real and imaginary product equations.
- Correct signed 32-bit individual products.
- Sufficient width for intermediate product sums and differences.
- Conversion from 30 fractional bits to 15 fractional bits.
- Round-to-nearest, with halfway cases rounded away from zero.
- Saturation at the signed 16-bit limits.
- Correct behavior for negative intermediate values.

Expected values must be calculated independently of the RTL implementation. The testbench must not reuse the same implementation expression to generate its expected result.

## 3. FFT-Level Tests

### 3.1 Zero input

**Input:** 64 zero-valued complex samples.

**Expected:** All FFT bins are zero.

No nonzero bins should appear unless a specific implementation behavior is documented and justified.

### 3.2 Impulse input

**Input:** One nonzero sample followed by 63 zero samples.

**Expected:** All frequency bins have the same ideal complex value and magnitude.

The observed values must account for the selected FFT scaling convention, Q1.15 twiddle quantization, rounding, and saturation.

### 3.3 Known-bin sinusoid

**Input:** A real sinusoid at a frequency corresponding to an integer FFT bin.

**Expected:** Dominant responses at the corresponding positive- and negative-frequency bins in the two-sided spectrum.

The test must account for:

- The forward FFT sign convention.
- Bit-reversed output ordering or the selected reordering mechanism.
- Twiddle quantization and finite-precision error.
- The overall nominal amplitude scale of `1/64`.

### 3.4 Multiple tones

**Input:** A sum of two sinusoids at distinct FFT-bin frequencies.

**Expected:** Dominant responses at the expected bins for both tones, including the corresponding negative-frequency components for real-valued input.

### 3.5 Stage-scaling verification

Test each stage's scaling independently.

Verify that:

- Each butterfly initially produces full-width sum and difference values.
- Each stage applies its defined one-bit scaling.
- Signed rounding behaves correctly for positive and negative values.
- Narrowing uses the specified saturation policy.
- The complex multiplier does not apply an additional stage-level divide-by-two.
- The measured overall nominal scale agrees with the intended six-stage factor of `1/64`, subject to finite-precision effects.

## 4. Python Reference Comparison

Use NumPy as the mathematical baseline for the ideal transform.

The comparison must account for:

- The chosen FFT sign convention.
- DIF output ordering.
- Fixed-point twiddle coefficient quantization.
- Stage scaling.
- Product rescaling and rounding.
- Saturation.
- Output latency and frame boundaries.

### 4.1 Floating-point reference

First compare the RTL algorithm's behavior against an ideal floating-point FFT. This helps identify algorithmic mistakes independently of fixed-point effects.

### 4.2 Bit-accurate fixed-point reference

Next, implement a Python reference that reproduces the RTL's integer operations.

The reference must use the same:

- Signed integer widths at each operation.
- Twiddle coefficients and quantization.
- Intermediate product widths.
- Rounding rule, including negative values and exact halfway cases.
- Saturation points.
- Stage-scaling order.
- Output ordering.

A floating-point FFT alone is not a bit-accurate reference for the fixed-point implementation.

Compare the RTL and Python outputs bin by bin. Report mismatched bins, expected values, actual values, and the maximum absolute integer error.

For exact bit-accurate comparisons, the expected difference is zero when both implementations follow the same arithmetic and data ordering.

## 5. Integration Tests

1. **Static VGA pattern:** Verify display timing without FFT data.
2. **Tone generator:** Verify the generated sample sequence and frequency in simulation.
3. **Arithmetic modules:** Pass butterfly, complex multiplier, and twiddle ROM unit tests.
4. **Single R2SDF stage:** Verify delay behavior, valid-signal alignment, scaling, and twiddle timing.
5. **Complete FFT:** Compare all valid output bins against the Python reference.
6. **Magnitude and spectrum buffer:** Verify magnitude calculation, bin addresses, and display scaling.
7. **Complete synthetic-tone path:** Verify tone → FFT → magnitude → spectrum buffer → VGA.
8. **Optional microphone path:** Test only after the synthetic-tone path is stable.

A module passing its unit test does not establish that the integrated pipeline is correct.

## 6. FPGA Validation

- Confirm the selected Vivado part is `xc7a100tcsg324-1`.
- Confirm XDC pin assignments correspond to the Nexys-4 DDR.
- Run synthesis and implementation.
- Review timing summary and resource utilization.
- Check reset behavior after programming the board.
- Demonstrate the expected spectrum for one or more known tones.
- Confirm VGA synchronization and display stability.
- Record differences between simulation and hardware.
- Record any known numerical limitations, including observed saturation or quantization effects.

## 7. Acceptance Criteria

The primary demonstration is accepted when:

- The design synthesizes and implements for the target FPGA.
- The deterministic synthetic tone reaches the FFT core.
- The FFT produces the expected dominant frequency bin or bins, allowing for documented scaling and fixed-point error.
- The VGA displays a stable, interpretable spectrum.
- Unit and integration test results are recorded.
- Any known limitations are documented.

The microphone path is optional and is not required for acceptance of the initial demonstration.

## 8. Verification Status Tracking

| Component | Status |
|---|---|
| Butterfly RTL | Implemented |
| Butterfly directed tests | Passed: 8 test cases |
| Complex multiplier | Pending implementation and verification |
| Twiddle ROM | Pending implementation and verification |
| Delay line | Pending implementation and verification |
| R2SDF stage | Pending implementation and verification |
| Python floating-point reference | Pending |
| Python bit-accurate reference | Pending |
| Complete 64-point FFT | Pending |
| VGA timing | Pending hardware/project verification |
| End-to-end FPGA demonstration | Pending |
