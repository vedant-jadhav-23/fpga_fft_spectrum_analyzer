# Fixed-Point Arithmetic Convention

## 1. Status and Scope

**Target FPGA:** Digilent Nexys-4 DDR (`xc7a100tcsg324-1`).

**FFT architecture:** 64-point radix-2 DIF/R2SDF FFT.

**Nominal data format:** Signed 16-bit Q1.15 for FFT input samples, twiddle coefficients, and narrowed FFT data.

This document defines the numerical conventions for the butterfly, complex multiplier, FFT stage scaling, twiddle coefficients, and subsequent magnitude calculation.

The butterfly implementation and its testbench have passed the initial simulation tests. The remaining arithmetic modules must be verified against the conventions defined here before complete FFT integration.

## 2. Q1.15 Representation

A signed 16-bit Q1.15 value has 15 fractional bits and one sign/integer bit.

The represented real value is:

`real_value = signed_integer / 32768`

Representable range:

- Minimum: `-1.0`, stored integer `-32768`.
- Maximum: `1.0 - 2^-15`, stored integer `32767`.

Examples:

- Integer `0` represents `0.0`.
- Integer `8192` represents `0.25`.
- Integer `16384` represents `0.5`.
- Integer `-16384` represents `-0.5`.

Positive `+1.0` cannot be represented exactly in signed Q1.15.

For a signed integer with 15 fractional bits, the binary-point position must be preserved during arithmetic. The bit width alone does not determine the numerical scale.

## 3. Complex Values

A complex value contains two components:

- `real`: signed fixed-point real component.
- `imag`: signed fixed-point imaginary component.

For nominal FFT samples, both components are represented as signed 16-bit Q1.15 values.

Complex multiplication follows:

`(a + jb)(c + jd) = (ac - bd) + j(ad + bc)`

Therefore:

- Real result: `ac - bd`
- Imaginary result: `ad + bc`

All products and intermediate sums must retain sufficient signed width before rescaling.

## 4. Butterfly Arithmetic — Finalized

The butterfly accepts two complex Q1.15 inputs:

- `a_real`, `a_imag`: signed 16-bit Q1.15.
- `b_real`, `b_imag`: signed 16-bit Q1.15.

It calculates:

`sum = a + b`

`difference = a - b`

Component-wise:

- `sum_real = a_real + b_real`
- `sum_imag = a_imag + b_imag`
- `diff_real = a_real - b_real`
- `diff_imag = a_imag - b_imag`

### Output representation

All four outputs are signed 17-bit values with 15 fractional bits.

The additional bit preserves the full sum or difference of any two signed 16-bit inputs.

The implementation explicitly sign-extends each input before performing arithmetic.

### Butterfly rules

- No twiddle multiplication.
- No division by two.
- No rounding.
- No truncation.
- No saturation.
- No clock or reset ports; the module is combinational.

The surrounding FFT stage is responsible for stage scaling, twiddle multiplication, and conversion to narrower widths.

### Verification status

The initial butterfly testbench covers zero, positive, negative, equal, opposite, and boundary-value inputs. All eight initial test cases passed after correcting an incorrect expected result in the testbench.

The butterfly itself does not need additional narrowing or overflow handling because its 17-bit outputs accommodate the complete sum and difference of two signed 16-bit inputs.

## 5. Complex Multiplication and Product Rescaling

The complex multiplier accepts two signed 16-bit Q1.15 complex values.

Each individual signed multiplication produces a 32-bit product with 30 fractional bits:

- `ac`
- `bd`
- `ad`
- `bc`

The real and imaginary intermediate results are:

- `real_product = ac - bd`
- `imag_product = ad + bc`

The combined intermediate results must use sufficient signed width. A 33-bit signed intermediate is sufficient for the sum or difference of two full-range signed 32-bit products.

### Conversion back to Q1.15

The multiplier converts its wide intermediate results from 30 fractional bits to 15 fractional bits.

The conversion policy is:

1. Retain full-width individual products.
2. Combine products using sufficiently wide signed arithmetic.
3. Round when removing 15 fractional bits.
4. Use round-to-nearest, with exact halfway cases rounded away from zero.
5. Saturate the result to the signed 16-bit Q1.15 range.

The rounding rule must be implemented symmetrically for positive and negative values. It must not depend on an accidental consequence of an arithmetic right shift.

### Saturation

After rounding, clamp values outside the signed 16-bit range:

- If the rounded result exceeds `32767`, return `32767`.
- If the rounded result is less than `-32768`, return `-32768`.
- Otherwise, return the rounded result.

The implementation must avoid overflow while calculating the rounded intermediate value itself.

### Multiplier interface convention

The proposed complex multiplier interface is:

- Inputs: four signed 16-bit Q1.15 components.
- Outputs: two signed 16-bit Q1.15 components.
- No stage scaling inside the multiplier.
- Rounding and saturation occur when the wide complex product is narrowed to Q1.15.

The multiplier must be verified against a bit-accurate reference before integration.

## 6. FFT Stage Scaling

A 64-point radix-2 FFT contains six stages because:

`log2(64) = 6`

Butterfly results can grow in magnitude as they pass through successive stages. To manage this growth, the initial design uses fixed scaling by one bit per stage.

### Scaling policy

Each stage applies a factor of one-half to the butterfly sum and difference branches.

Conceptually:

`scaled_sum = sum / 2`

`scaled_difference = difference / 2`

For the fixed-point implementation:

1. Calculate the butterfly outputs using the full 17-bit results.
2. Divide each branch by two using the agreed signed rounding rule.
3. Narrow the scaled result to signed 16-bit Q1.15, saturating if required.
4. Apply the twiddle multiplication to the appropriately scaled difference branch, following the selected DIF/R2SDF data path.

The exact register placement and twiddle multiplication timing must match the R2SDF architecture.

**Important:** The butterfly itself remains unscaled. The stage performs scaling explicitly. The complex multiplier must not apply another stage-level division by two.

### Overall amplitude convention

Six factors of one-half produce an overall scale factor of:

`1 / 2^6 = 1 / 64`

Thus, the intended FFT output is the unscaled DFT divided by 64, subject to finite-precision effects from twiddle quantization, rounding, and saturation.

This amplitude convention must be reflected in the Python reference model and the expected spectrum-display levels.

### Implementation requirement

The precise order of scaling and twiddle multiplication must be confirmed against the implemented R2SDF stage. The numerical convention above defines the intended stage-level behavior; it does not replace verification of the actual data path.

## 7. Overflow Policy

The design uses explicit overflow handling when converting wide intermediate values to narrower signed values.

### Butterfly

The butterfly uses signed 17-bit outputs, which are wide enough to represent the exact sum and difference of any two signed 16-bit inputs.

### Complex multiplier

The complex multiplier uses full-width products and wide intermediate sums. When converting the combined result to Q1.15, it applies rounding followed by saturation.

### FFT stages

After the one-bit stage scaling and rounding, each branch is converted to signed 16-bit Q1.15 using saturation if necessary.

### General rule

- Do not silently discard significant bits.
- Do not rely on wraparound as an overflow-control strategy.
- Make every narrowing conversion explicit.
- Verify signed arithmetic and overflow boundaries with testbenches.

Saturation prevents wraparound but does not preserve information beyond the representable range. Repeated saturation can distort the spectrum, so the Python reference must track whether saturation occurs.

## 8. Twiddle Factors

For the forward FFT convention:

`W_N^k = cos(2*pi*k/N) - j*sin(2*pi*k/N)`

For a 64-point FFT, the standard half-circle lookup table contains 32 unique twiddle factors.

Twiddle coefficients are stored as signed 16-bit Q1.15 values.

### Quantization policy

Twiddle coefficients are generated from their mathematical cosine and negative-sine values, then quantized to the nearest representable Q1.15 integer. Exact halfway cases are rounded away from zero, followed by saturation to the Q1.15 range.

Important considerations:

- Positive `+1.0` is represented by `32767`.
- Negative `-1.0` is represented exactly by `-32768`.
- Quadrature coefficients should be encoded deliberately and verified.
- Twiddle sign convention and table addressing must match the forward DIF FFT algorithm.
- ROM output timing must align with the corresponding data in the R2SDF stage.

The Python reference model must use the same quantized integer coefficients as the RTL. The RTL ROM contents and address mapping must be verified before FFT integration.

## 9. Magnitude Scaling

For complex FFT output `(real_out, imag_out)`, the Euclidean magnitude is:

`sqrt(real_out^2 + imag_out^2)`

A lower-cost approximation is:

`abs(real_out) + abs(imag_out)`

The approximation is not numerically identical to the Euclidean magnitude.

The magnitude module must define:

- Which magnitude algorithm is used.
- Intermediate and output widths.
- Scaling and clipping behavior.
- How the result maps to VGA bar height.

Magnitude values must not automatically be treated as Q1.15. Their scale depends on the selected algorithm, output width, and FFT stage scaling.

The input/display owner must verify the chosen magnitude implementation against known complex values and the expected FFT amplitude convention.

## 10. Verification Requirements

### Butterfly tests

- Zero inputs.
- Positive and negative inputs.
- Equal inputs.
- Opposite inputs.
- Maximum and minimum signed 16-bit inputs.
- Cases that require the 17th output bit.

### Complex multiplier tests

- Known positive and negative products.
- Real-only and imaginary-only inputs.
- Twiddle coefficients near unity and quadrature rotations.
- Positive and negative rounding cases.
- Exact halfway rounding cases.
- Maximum and minimum representable inputs.
- Saturation at both signed 16-bit limits.
- Comparison against a bit-accurate Python reference.

### FFT stage tests

- Verify the one-bit scaling rule for positive and negative values.
- Verify rounding at stage-scaling boundaries.
- Verify saturation and confirm whether it occurs for expected input ranges.
- Verify twiddle alignment with the corresponding butterfly difference branch.

### Complete FFT tests

- Zero input.
- Impulse input.
- Known-bin sinusoid.
- Sum of two known-bin sinusoids.
- Comparison against a Python reference using matching twiddle quantization, stage scaling, rounding, saturation, and output ordering.

Tests should distinguish expected quantization error from genuine RTL defects.

## 11. Convention Summary

| Property | Convention |
|---|---|
| Nominal FFT input | Signed 16-bit Q1.15 |
| Butterfly input | Signed 16-bit Q1.15 |
| Butterfly output | Signed 17-bit, 15 fractional bits |
| Butterfly arithmetic | Complex sum and difference |
| Butterfly scaling | None |
| Complex multiplier inputs | Signed 16-bit Q1.15 |
| Complex multiplier intermediates | Full-width products and wide signed sums |
| Complex multiplier outputs | Signed 16-bit Q1.15 |
| Product rounding | Nearest, ties away from zero |
| Narrowing overflow | Saturation |
| FFT stage scaling | One-bit scaling per stage |
| Intended overall FFT scale | Unscaled DFT divided by 64 |
| Twiddle convention | Forward FFT, Q1.15 quantization |
| Magnitude algorithm | To be finalized by input/display owner |
| Verification | Bit-accurate Python reference and RTL testbenches |
