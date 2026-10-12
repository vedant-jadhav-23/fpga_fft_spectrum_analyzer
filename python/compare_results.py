
import numpy as np
import argparse
from pathlib import Path
def compare_results(expected_file, actual_file, tolerance=0.01):
    expected = np.loadtxt(
        expected_file, delimiter=",", skiprows=1
    )
    actual = np.loadtxt(
        actual_file, delimiter=",", skiprows=1
    )
    if expected.shape != (64, 2):
        raise ValueError(
            f"Expected file must contain 64 rows and 2 columns; "
            f"got {expected.shape}"
        )
    if actual.shape != (64, 2):
        raise ValueError(
            f"Actual file must contain 64 rows and 2 columns; "
            f"got {actual.shape}"
        )
    errors = np.abs(expected - actual)
    max_error = float(np.max(errors))
    rms_error = float(np.sqrt(np.mean(errors ** 2)))
    print(f"Maximum component error: {max_error:.6f}")
    print(f"RMS component error:     {rms_error:.6f}")
    print(f"Allowed tolerance:       {tolerance:.6f}")
    if max_error <= tolerance:
        print("RESULT: PASS")
        return True
    worst_row, worst_col = np.unravel_index(
        np.argmax(errors), errors.shape
    )
    component = "real" if worst_col == 0 else "imag"
    print("RESULT: FAIL")
    print(f"Worst mismatch: bin {worst_row}, {component}")
    print(f"Expected: {expected[worst_row, worst_col]:.6f}")
    print(f"Actual:   {actual[worst_row, worst_col]:.6f}")
    return False
if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("expected", type=Path)
    parser.add_argument("actual", type=Path)
    parser.add_argument("--tolerance", type=float, default=0.01)
    args = parser.parse_args()

    success = compare_results(
        args.expected, args.actual, args.tolerance
    )
    raise SystemExit(0 if success else 1)
