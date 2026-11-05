
"""Q1.15 arithmetic helpers for FFT verification."""

Q_FRAC = 15
SCALE = 1 << Q_FRAC
Q15_MIN = -32768
Q15_MAX = 32767


def round_shift_ties_away(value: int, shift: int = Q_FRAC) -> int:
    """Round value / 2**shift to nearest, ties away from zero."""
    if shift < 0:
        raise ValueError("shift must be non-negative")

    magnitude = abs(value)
    divisor = 1 << shift
    quotient, remainder = divmod(magnitude, divisor)

    if 2 * remainder >= divisor:
        quotient += 1

    return -quotient if value < 0 else quotient


def saturate_signed(value: int, width: int = 16) -> int:
    """Saturate an integer to a signed width."""
    if width < 1:
        raise ValueError("width must be positive")

    minimum = -(1 << (width - 1))
    maximum = (1 << (width - 1)) - 1
    return max(minimum, min(maximum, value))


def q15_multiply(a: int, b: int) -> int:
    """Multiply two Q1.15 integers and return a saturated Q1.15 result."""
    product = a * b
    rounded = round_shift_ties_away(product)
    return saturate_signed(rounded, 16)


def q15_complex_multiply(
    a_real: int,
    a_imag: int,
    b_real: int,
    b_imag: int,
) -> tuple[int, int]:
    """Complex Q1.15 multiplication with one final rescale per component."""
    real_wide = a_real * b_real - a_imag * b_imag
    imag_wide = a_real * b_imag + a_imag * b_real

    real_out = saturate_signed(round_shift_ties_away(real_wide), 16)
    imag_out = saturate_signed(round_shift_ties_away(imag_wide), 16)

    return real_out, imag_out


def run_tests():
    assert q15_multiply(16384, 16384) == 8192
    assert q15_multiply(1, 16384) == 1
    assert q15_multiply(-1, 16384) == -1

    assert q15_complex_multiply(0, 0, 16384, -8192) == (0, 0)
    assert q15_complex_multiply(16384, 0, 16384, 0) == (8192, 0)
    assert q15_complex_multiply(0, 16384, 0, 16384) == (-8192, 0)
    assert q15_complex_multiply(32767, 0, 32767, 0) == (32766, 0)

    print("PASS: scalar Q1.15 multiplication")
    print("PASS: positive and negative halfway rounding")
    print("PASS: complex multiplication")
    print("PASS: fixed-point reference tests completed")


if __name__ == "__main__":
    run_tests()
