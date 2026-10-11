# Fixed-Point Arithmetic Convention

## 1. Status

**Intended format:** signed 16-bit Q1.15 for input samples and FFT data.

This file establishes the intended convention. Product slicing, rounding, stage scaling, and overflow behavior must be explicitly selected and verified before the full FFT is integrated.

## 2. Q1.15 Representation

A signed 16-bit Q1.15 value uses one sign/integer bit and 15 fractional bits. Its represented real value is approximately:

`real_value = signed_integer / 32768`

Typical range:
- Minimum: `-1.0` (integer `-32768`)
- Maximum: `1.0 - 2^-15` (integer `32767`)

Example:
- `0` represents `0.0`.
- `16384` represents `0.5`.
- `-16384` represents `-0.5`.

The positive value `+1.0` cannot be represented exactly in signed Q1.15.

## 3. Complex Values

A complex sample consists of:
- `real`: signed 16-bit Q1.15.
- `imag`: signed 16-bit Q1.15.

For a complex multiplication:

`(a + jb)(c + jd) = (ac - bd) + j(ad + bc)`

The four real products must be sized wide enough to preserve the multiplication result before the selected rescaling step. Do not assume a 16-bit destination is sufficient for an unscaled product.

## 4. Product Width and Rescaling

Two signed 16-bit operands produce a 32-bit product. If both operands are Q1.15, the product has 30 fractional bits before rescaling.

The implementation must explicitly decide:
- Which product bits are retained.
- Whether rounding is applied before truncation.
- How negative values are rounded.
- How sums/differences are widened before assignment.

Avoid relying on implicit Verilog expression sizing. Use explicit signed declarations, sign extension, and intermediate widths.

## 5. FFT Stage Scaling

A 64-point FFT can grow in magnitude through its butterfly stages. The team must choose a scaling strategy, such as:
- Divide each stage's butterfly outputs by two to limit growth; or
- Preserve more amplitude and handle wider intermediate data or carefully controlled scaling elsewhere.

The choice affects numerical amplitude and must match the Python reference model. Record the selected strategy and its expected gain here before integration.

**Current status:** stage-scaling policy is not yet finalized.

## 6. Overflow

The team must choose between:
- Wraparound arithmetic; or
- Saturation to the representable range.

Saturation is more complex but can avoid severe wraparound distortion. Whatever strategy is selected must be applied consistently and tested.

**Current status:** overflow policy is not yet finalized.

## 7. Twiddle Factors

The twiddle factors are derived from:

`W_N^k = cos(2πk/N) - j sin(2πk/N)` for the usual forward DIF FFT convention.

For a 64-point FFT, the usual unique table has 32 entries. Quantize coefficients to the agreed signed fixed-point format and document the table-generation method. Confirm the sign convention with the Python reference model and a known-tone test.

Be careful with the coefficient `+1.0`, which is not exactly representable in signed Q1.15. Use a documented representation/implementation for unity and other special coefficients.

## 8. Magnitude Scaling

An exact magnitude is:

`sqrt(real_out^2 + imag_out^2)`

A lower-cost approximation such as:

`abs(real_out) + abs(imag_out)`

may be sufficient for a visual spectrum, but it is not numerically identical to Euclidean magnitude. The magnitude module must document its algorithm, output width, scale, and clipping behavior.

## 9. Required Tests

- Positive and negative input values.
- Zero and near-full-scale values.
- Multiplication of known Q1.15 values.
- Butterfly sum/difference boundary cases.
- Twiddle values near `1`, `-1`, and quadrature rotations.
- Overflow and rounding behavior.
- FFT output compared against a reference model that applies the same quantization and scaling rules.
