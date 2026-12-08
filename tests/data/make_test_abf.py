"""Write tiny_episodic.abf, the ABF 1 test file that ABFAdapterTest reads.

Three sweeps of 50 samples at 10 kHz on one channel in mV. Sample i of
sweep s is 50 * s + i - 70. pyabf (pip install pyabf) writes ABF 1.3
files with a 2048-byte header. abfload also reads a few header fields
past the end of such a short file, so the file is padded with zeros to
6144 bytes.

Run from this folder:  python make_test_abf.py
"""
import numpy as np
from pyabf.abfWriter import writeABF1

FILE_NAME = "tiny_episodic.abf"
PADDED_SIZE = 6144

sweeps = np.arange(3 * 50, dtype=float).reshape(3, 50) - 70.0
writeABF1(sweeps, FILE_NAME, 10000, units="mV")

with open(FILE_NAME, "ab") as f:
    f.write(b"\0" * (PADDED_SIZE - f.tell()))
