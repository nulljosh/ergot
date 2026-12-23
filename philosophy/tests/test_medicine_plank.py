"""Runs medicine/tests/test_plank_percent.py here too, because the philosophy CI job installs plank and z3 and the
medicine job does not.

    python3 -m unittest discover -s tests
"""
import sys
import unittest
from pathlib import Path

sys.path.append(str(Path(__file__).resolve().parents[2] / 'medicine' / 'tests'))
from test_plank_percent import PlankPercentTests


if __name__ == '__main__':
    unittest.main()
