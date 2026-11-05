
"""Compare Verilog twiddle ROM coefficients with the Python reference."""

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ROM_FILE = ROOT / "rtl" / "fft" / "twiddle_rom.v"
GENERATOR = Path(__file__).resolve().parent / "generate_twiddles.py"

if not ROM_FILE.exists():
    sys.exit(f"ERROR: ROM not found: {ROM_FILE}")

# Parse case entries such as:
# 5'd1: begin twiddle_real = 16'sd32610;
#       twiddle_imag = -16'sd3212; end
entry_pattern = re.compile(
    r"(?m)^\s*(\d+)'d(\d+)\s*:\s*begin\b(.*?)\bend\b",
    re.DOTALL,
)

def parse_assignment(block, signal):
    match = re.search(
        rf"\b{signal}\s*=\s*(-?)\s*16'sd\s*(\d+)\s*;",
        block,
    )
    if not match:
        return None
    value = int(match.group(2))
    return -value if match.group(1) == "-" else value

rom = {}

for match in entry_pattern.finditer(ROM_FILE.read_text(encoding="utf-8")):
    k = int(match.group(2))
    block = match.group(3)
    real = parse_assignment(block, "twiddle_real")
    imag = parse_assignment(block, "twiddle_imag")

    if real is not None and imag is not None:
        rom[k] = (real, imag)

# Generate the Python reference coefficients.
result = subprocess.run(
    [sys.executable, str(GENERATOR)],
    capture_output=True,
    text=True,
    check=True,
)

reference = {}
for line in result.stdout.splitlines()[1:]:
    if line.strip():
        k, real, imag = map(int, line.split(","))
        reference[k] = (real, imag)

errors = []

if len(reference) != 32:
    errors.append(f"Expected 32 Python entries; found {len(reference)}")

if len(rom) != 32:
    errors.append(f"Expected 32 Verilog entries; found {len(rom)}")

for k in range(32):
    expected = reference.get(k)
    actual = rom.get(k)
    if expected != actual:
        errors.append(f"k={k}: Python={expected}, Verilog={actual}")

if errors:
    print("FAIL: Twiddle verification")
    for error in errors:
        print("  " + error)
    sys.exit(1)

print("PASS: All 32 twiddle coefficients match.")
