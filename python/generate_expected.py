
import numpy as np
from pathlib import Path
N = 64
VECTOR_DIR = Path(__file__).parent / "vectors"
EXPECTED_DIR = Path(__file__).parent / "expected"
def main():
    EXPECTED_DIR.mkdir(parents=True, exist_ok=True)

    for input_file in sorted(VECTOR_DIR.glob("*.csv")):
        samples = np.loadtxt(input_file, delimiter=",")

        if samples.shape != (N,):
            raise ValueError(f"{input_file.name}: expected {N} samples")

        result = np.fft.fft(samples)
        output = np.column_stack((result.real, result.imag))
        output_file = EXPECTED_DIR / f"{input_file.stem}_expected.csv"
        np.savetxt(
            output_file,
            output,
            delimiter=",",
            header="real,imag",
            comments="",
            fmt="%.10f",
        )
        peak_bin = int(np.argmax(np.abs(result)))
        print(
            f"{input_file.stem}: "
            f"peak bin {peak_bin}, "
            f"magnitude {abs(result[peak_bin]):.4f}"
        )


if __name__ == "__main__":
    main()
