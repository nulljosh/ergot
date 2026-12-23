import shutil
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import percents
import plank_percent


class PlankPercentTests(unittest.TestCase):
    def test_percents_agrees_with_the_whole_number_rule(self):
        for decimals, s in enumerate(plank_percent.SCALES):
            unit = 10 ** decimals
            for n in range(2, plank_percent.LARGEST + 1):
                for x in range(n + 1):
                    low = s * x // n
                    for v in range(max(0, low - 1), low + 3):
                        printed = '%d.%0*d' % (v // unit, decimals, v % unit) if decimals else str(v)
                        self.assertEqual(percents.consistent(x, n, printed), plank_percent.accepted(n, s, v, x),
                                         (x, n, printed))

    @unittest.skipUnless(shutil.which('plank') and shutil.which('z3'), 'needs plank 40 and z3')
    def test_plank_proves_the_rule_and_rejects_a_looser_one(self):
        self.assertEqual(len(plank_percent.proved()), 297)
        self.assertEqual(plank_percent.proved(loose=True), [])


if __name__ == '__main__':
    unittest.main()
