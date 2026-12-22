import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import sortnet  # noqa: E402


class SortnetTests(unittest.TestCase):
    def test_best_known_networks_sort_everything(self):
        self.assertEqual(len(sortnet.N8), 19)
        self.assertEqual(len(sortnet.N9), 25)
        self.assertTrue(sortnet.sorts(sortnet.N8, 8))
        self.assertTrue(sortnet.sorts(sortnet.N9, 9))

    def test_a_broken_network_is_caught(self):
        self.assertFalse(sortnet.sorts(sortnet.N8[:-1], 8))

    def test_small_optimal_sizes(self):
        self.assertEqual([sortnet.optimal_size(n) for n in range(2, 6)], [1, 3, 5, 9])

    def test_c_search_agrees(self):
        with tempfile.TemporaryDirectory() as tmp:
            exe = os.path.join(tmp, 'sortnet')
            subprocess.run(['cc', '-O2', '-o', exe, str(Path(sortnet.__file__).with_suffix('.c'))], check=True)
            found = [int(subprocess.run([exe, str(n)], check=True, capture_output=True).stdout) for n in range(1, 8)]
        self.assertEqual(found, [0, 1, 3, 5, 9, 12, 16])  # OEIS A003075


if __name__ == "__main__":
    unittest.main()
