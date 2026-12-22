import unittest
from triangulations import flipped, listed, shapes, widest

# OEIS A000108, A000207 and A005152, for polygons of 3 sides and up.
CUTTINGS = [1, 2, 5, 14, 42, 132, 429, 1430]
SHAPES = [1, 1, 1, 3, 4, 12, 27, 82]
WIDEST = [0, 1, 2, 4, 5, 7, 9]


class TriangulationTests(unittest.TestCase):
    def test_both_lists_are_the_same_and_match_the_published_counts(self):
        for n, (count, distinct) in enumerate(zip(CUTTINGS, SHAPES), 3):
            both = listed(n)
            self.assertEqual(both, flipped(n))
            self.assertEqual((len(both), len(shapes(both, n))), (count, distinct))

    def test_every_cutting_has_the_right_number_of_lines_and_none_cross(self):
        for cutting in listed(8):
            self.assertEqual(len(cutting), 5)
            self.assertFalse(any(a < c < b < d for a, b in cutting for c, d in cutting))

    def test_most_swaps_apart(self):
        self.assertEqual([widest(n) for n in range(3, 10)], WIDEST)


if __name__ == "__main__":
    unittest.main()
