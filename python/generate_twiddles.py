import math

N = 64
SCALE = 1 << 15

def quantize_q15(value):
    scaled = value * SCALE

    # Round to nearest; exact ties away from zero.
    if scaled >= 0:
        rounded = math.floor(scaled + 0.5)
    else:
        rounded = math.ceil(scaled - 0.5)

    # Saturate to signed 16-bit range.
    return max(-32768, min(32767, rounded))


print("k, twiddle_real, twiddle_imag")

for k in range(N // 2):
    angle = 2 * math.pi * k / N

    real = quantize_q15(math.cos(angle))
    imag = quantize_q15(-math.sin(angle))

    print(f"{k:2d}, {real:6d}, {imag:6d}")