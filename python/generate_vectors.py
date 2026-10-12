
import numpy as np
from pathlib import Path

N = 64
OUTPUT_DIR = Path(__file__).parent / "vectors"


def generate_vectors():
    n = np.arange(N)

    vectors = {
        "impulse": np.zeros(N),
        "dc": np.full(N, 0.25),
        "tone_bin5": 0.75 * np.sin(2 * np.pi * 5 * n / N),
        "tone_bin12": 0.75 * np.sin(2 * np.pi * 12 * n / N),
        "two_tones": (
            0.35 * np.sin(2 * np.pi * 5 * n / N)
            + 0.35 * np.sin(2 * np.pi * 12 * n / N)
        ),
    }

    vectors["impulse"][0] = 1.0

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    for name, samples in vectors.items():
        # Floating-point samples for reference and inspection.
        np.savetxt(
            OUTPUT_DIR / f"{name}.csv",
            samples,
            delimiter=",",
            fmt="%.10f",
        )

        # Signed Q1.15 samples for RTL testing.
        fixed = np.round(samples * 32768).astype(np.int64)
        fixed = np.clip(fixed, -32768, 32767)

        np.savetxt(
            OUTPUT_DIR / f"{name}_q15.txt",
            fixed,
            fmt="%d",
        )

        print(f"Generated {name}: {len(samples)} samples")


if __name__ == "__main__":
    generate_vectors()
