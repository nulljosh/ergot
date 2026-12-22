"""Runs math/tests/test_plank_descent.py here too, because the philosophy CI job installs plank and z3 and the math
job does not.

    python3 -m unittest discover -s tests
"""
import sys
import unittest
from pathlib import Path

sys.path.append(str(Path(__file__).resolve().parents[2] / 'math' / 'tests'))
from test_plank_descent import PlankDescentTests


if __name__ == '__main__':
    unittest.main()
