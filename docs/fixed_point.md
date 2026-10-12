# Fixed-Point Arithmetic Convention

## 1. Status and Scope

**Target FPGA:** Digilent Nexys-4 DDR (`xc7a100tcsg324-1`).

**Initial data format:** Signed 16-bit Q1.15 for FFT input samples and nominal FFT data.

This document defines the numerical conventions for the initial butterfly implementation and establishes rules for the remaining FFT arithmetic.

The butterfly convention is finalized for initial implementation. Complex multiplication, twiddle quantization, FFT stage scaling, and overflow behavior across the complete FFT must be verified before integration.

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

## 3. Complex Values

A complex value contains two components:

- `real`: signed fixed-point real component.
- `imag`: signed fixed-point imaginary component.

For nominal FFT samples, both components are represented as signed 16-bit Q1.15 values.

Complex multiplication follows:

`(a + jb)(c + jd) = (ac - bd) + j(ad + bc)`

All products and intermediate sums must use sufficient width before rescaling.

## 4. Butterfly Arithmetic — Finalized for Initial Implementation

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

The butterfly uses explicit sign extension before arithmetic.

### Butterfly rules

- No twiddle multiplication.
- No division by two.
- No rounding.
- No truncation.
- No saturation.
- No clock or reset ports; the module is combinational.

The surrounding FFT stage is responsible for twiddle multiplication and any subsequent scaling or width conversion.

## 5. Complex Multiplication and Product Rescaling

Two signed 16-bit operands produce a signed 32-bit product. For two Q1.15 operands, the raw product has 30 fractional bits.

For a complex multiplier, the real and imaginary results combine two such products:

- Real result: `ac - bd`
- Imaginary result: `ad + bc`

The implementation must explicitly define:

- Intermediate product widths.
- Intermediate sum/difference widths.
- The bit slice used when converting a product back to the chosen output format.
- Whether rounding is applied.
- How negative values are rounded.
- How out-of-range results are handled.

**Current status:** Complex multiplier output width, product slicing, rounding, and overflow behavior remain to be finalized before implementing the multiplier.

Do not assume the butterfly's 17-bit output convention automatically applies to the complex multiplier.

## 6. FFT Stage Scaling

FFT butterfly results can grow in magnitude as they pass through multiple stages.

Two possible approaches are:

1. Scale the butterfly results at selected stages to control numerical growth.
2. Preserve wider intermediate values and apply scaling at defined points in the pipeline.

For this project, the butterfly itself does not scale its outputs. Scaling must be performed explicitly by the surrounding stage or arithmetic logic.

The final policy must specify:
- Where scaling occurs.
- Whether every stage is scaled equally.
- The resulting amplitude convention for the FFT.
- How the Python reference model reproduces the same scaling.

**Current status:** The complete FFT stage-scaling policy is not yet finalized.

## 7. Overflow Policy

The butterfly's widened 17-bit outputs can represent the exact sum and difference of any two signed 16-bit inputs. Therefore, its sum/difference operations do not overflow for valid 16-bit inputs.

This does not eliminate overflow risks in later FFT stages, complex multiplication, magnitude calculation, or conversion back to narrower data widths.

For those operations, the team must choose and document the appropriate policy:

- **Wraparound:** retain the selected bits, allowing the represented value to wrap.
- **Saturation:** clamp the result to the representable minimum or maximum.

The policy may differ between internal arithmetic operations, but every conversion must be explicit and tested.

**Current status:** The full FFT overflow policy is not yet finalized.

## 8. Twiddle Factors

For the usual forward FFT convention:

`W_N^k = cos(2*pi*k/N) - j*sin(2*pi*k/N)`

For a 64-point FFT, the standard half-circle lookup table contains 32 unique twiddle factors.

Twiddle coefficients will be stored as signed fixed-point values. The coefficient-generation and quantization method must be documented and checked against the Python reference model.

Important considerations:

- Signed Q1.15 cannot represent positive `+1.0` exactly.
- Special coefficients, including unity and quadrature rotations, should be handled deliberately.
- Twiddle sign convention and table addressing must match the selected DIF FFT algorithm.
- ROM output timing must align with the corresponding data in the R2SDF stage.

**Current status:** Twiddle ROM representation, table contents, and timing are to be verified.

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

Magnitude values must not automatically be treated as Q1.15 without documenting their scale.

**Current status:** Magnitude implementation and display scaling are to be finalized by the input/display owner.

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
- Product slicing, rounding, and overflow cases.

### FFT tests
- Zero input.
- Impulse input.
- Known-bin sinusoid.
- Sum of two known-bin sinusoids.
- Comparison against a Python reference using matching twiddle quantization, scaling, output ordering, and arithmetic precision.

## 11. Convention Summary

| Property | Convention |
|---|---|
| Nominal FFT input | Signed 16-bit Q1.15 |
| Butterfly input | Signed 16-bit Q1.15 |
| Butterfly output | Signed 17-bit, 15 fractional bits |
| Butterfly arithmetic | Complex sum and difference |
| Butterfly scaling | None |
| Butterfly rounding/truncation | None |
| Butterfly overflow | Avoided by widened outputs |
| Complex multiplication | Separate module; details pending verification |
| FFT stage scaling | Pending verification |
| Full FFT overflow policy | Pending verification |
| Twiddle coefficient convention | Forward FFT convention; implementation pending verification |
