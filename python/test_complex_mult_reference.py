
"""Integer reference tests for a signed Q1.15 complex multiplier."""

Q = 15
SCALE = 1 << Q
MIN_Q15 = -32768
MAX_Q15 = 32767


def round_shift_ties_away(value, shift=Q):
    """Round value / 2**shift to nearest; exact ties away from zero."""
    magnitude = abs(value)
    quotient, remainder = divmod(magnitude, 1 << shift)

    if remainder * 2 >= (1 << shift):
        quotient += 1

    return -quotient if value < 0 else quotient


def saturate_q15(value):
    return max(MIN_Q15, min(MAX_Q15, value))


def q15_complex_multiply(ar, ai, br, bi):
    """Return (real, imag) Q1.15 integer components."""
    real_wide = ar * br - ai * bi
    imag_wide = ar * bi + ai * br

    real_rounded = round_shift_ties_away(real_wide)
    imag_rounded = round_shift_ties_away(imag_wide)

    return (
        saturate_q15(real_rounded),
        saturate_q15(imag_rounded),
    )


def run_tests():
   
    cases = [
        ("zero", (0, 0, 16384, -8192), (0, 0)),
        ("real product", (16384, 0, 16384, 0), (8192, 0)),
        ("positive imaginary", (0, 16384, 16384, 0), (0, 8192)),
        ("negative imaginary", (0, -16384, 16384, 0), (0, -8192)),
        ("complex product", (16384, 16384, 16384, -16384),
         (16384, 0)),
        # These are valid near-limit results, but do not saturate.
        ("near positive limit", (32767, 0, 32767, 0),
         (32766, 0)),
        ("near negative limit", (-32768, 0, 32767, 0),
         (-32767, 0)),
        # Real component exceeds Q1.15 range and must saturate.
        ("positive real saturation", (32767, 32767, 32767, -32768),
         (32767, -1)),
        ("negative real saturation", (32767, 32767, -32768, 32767),
         (-32768, -1)),
        # Imaginary component exceeds Q1.15 range and must saturate.
        ("positive imaginary saturation", (32767, 32767, 32767, 32767),
         (0, 32767)),
        ("negative imaginary saturation", (32767, 32767, -32768, -32768),
         (0, -32768)),
    ]


    for name, operands, expected in cases:
        actual = q15_complex_multiply(*operands)
        assert actual == expected, (
            f"{name}: expected {expected}, got {actual}"
        )
        print(f"PASS: {name}: {actual}")

    # Exact halfway cases: +0.5 Q1.15 integer step rounds to +1;
    # -0.5 step rounds to -1.
    assert round_shift_ties_away(1 << 14) == 1
    assert round_shift_ties_away(-(1 << 14)) == -1
    print("PASS: halfway rounding, positive and negative")

    # Saturation boundary checks.
    assert saturate_q15(32768) == 32767
    assert saturate_q15(-32769) == -32768
    print("PASS: saturation limits")

    print("\nALL REFERENCE TESTS PASSED")


if __name__ == "__main__":
    run_tests()
