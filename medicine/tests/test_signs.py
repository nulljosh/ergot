import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import signs


class SignsTests(unittest.TestCase):
    def test_draw_is_seeded_and_does_not_depend_on_order(self):
        rows = [{'nct': 'NCT%08d' % i, 'estimate': '1.0', 'ci': ['0.0', '2.0'], 'flipped': [0.0, 2.0]} for i in range(61)]
        first = signs.draw(rows)
        self.assertEqual(len(first), signs.SIZE)
        self.assertEqual(first, signs.draw(rows))
        self.assertEqual(first, signs.draw(list(reversed(rows))))
        self.assertTrue(all(r in rows for r in first))

    def test_limits_keep_the_posted_decimals(self):  # NCT00288912: posted -0.6 (-1.0, 0.2), flipped -1.0 and -0.2
        row = {'ci': ['-1.0', '0.2'], 'flipped': [-1.0, -0.2]}
        self.assertEqual(signs.limits(row), ['-1.0', '-0.2'])
        self.assertEqual(signs.limits({'ci': ['-8', '32'], 'flipped': [-8.0, 32.0]}), ['-8', '32'])

    def test_beside_needs_every_number_near_the_first(self):
        text = 'a 0.6 point lower (CI, -1.0 to -0.2 point; P = 0.007)'
        self.assertEqual(len(signs.beside(text, ['-1.0', '-0.2'])), 1)
        self.assertEqual(signs.beside('CI, -1.0 to -0.25', ['-1.0', '-0.2']), [])  # -0.25 is not -0.2
        self.assertEqual(signs.beside('CI, -1.0 to -0.2', ['-1.0', '-0.2'], window=3), [])


if __name__ == '__main__':
    unittest.main()
