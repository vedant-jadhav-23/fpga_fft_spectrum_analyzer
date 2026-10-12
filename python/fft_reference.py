
import numpy as np
N = 64
def calculate_fft(samples):
    """Calculate the 64-point reference FFT."""
    samples = np.asarray(samples, dtype=float)
    if len(samples) != N:
        raise ValueError("Input must contain exactly 64 samples.")
    return np.fft.fft(samples)

def main():
    """samples = np.zeros(N)
    samples[0] = 1.0
    result = calculate_fft(samples)
    print("Number of FFT bins:", len(result))
    print("First 5 FFT values:", np.round(result[:5], 4))
    print("First 5 magnitudes:", np.round(np.abs(result[:5]), 4))"""

def main():
    impulse = np.zeros(N)
    impulse[0] = 1.0
    impulse_result = calculate_fft(impulse)
    print("IMPULSE TEST")
    print("Number of FFT bins:", len(impulse_result))
    print("First 5 magnitudes:",
          np.round(np.abs(impulse_result[:5]), 4))
    dc_samples = np.full(N, 0.25)
    dc_result = calculate_fft(dc_samples)
    dc_magnitudes = np.abs(dc_result)
    print("\nDC TEST")
    print("DC bin magnitude:", round(dc_magnitudes[0], 4))
    print("Largest other-bin magnitude:",
          round(np.max(dc_magnitudes[1:]), 8))
    assert np.allclose(np.abs(impulse_result), 1.0)
    assert np.isclose(dc_magnitudes[0], 16.0)
    assert np.allclose(dc_magnitudes[1:], 0.0, atol=1e-9)
    
    # Test 3: Sine wave at FFT bin 5
    bin_index = 5
    amplitude = 0.75

    n = np.arange(N)
    tone = amplitude * np.sin(2 * np.pi * bin_index * n / N)

    tone_result = calculate_fft(tone)
    tone_magnitudes = np.abs(tone_result)

    print("\nSINGLE-TONE TEST")
    print("Expected peak bins:", bin_index, N - bin_index)
    print("Magnitude at bin 5:", round(tone_magnitudes[5], 4))
    print("Magnitude at bin 59:", round(tone_magnitudes[59], 4))

    assert np.isclose(tone_magnitudes[5], 24.0, atol=1e-9)
    assert np.isclose(tone_magnitudes[59], 24.0, atol=1e-9)

    print("\nRESULT: ALL THREE TESTS PASSED")

if __name__ == "__main__":
    main()

