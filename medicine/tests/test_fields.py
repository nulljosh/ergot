"""The field-by-field percentage check: its arithmetic, its interval and its verdict rule. No network.

    python3 -m unittest discover -s tests
"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import fields
import percents


class FieldTests(unittest.TestCase):
    def test_exact_check_agrees_with_the_float_check_everywhere_small(self):
        for n in range(2, 60):
            for x in range(0, n + 1):
                for printed in ('%d' % round(100 * x / n), '%.1f' % (100 * x / n), '%.1f' % (100 * x / n + 0.2), '%d' % (round(100 * x / n) + 1)):
                    self.assertEqual(fields.exact_ok(x, n, printed), percents.consistent(x, n, printed), (x, n, printed))

    def test_known_cases(self):
        self.assertTrue(fields.exact_ok(12, 40, '30'))
        self.assertFalse(fields.exact_ok(12, 40, '35'))
        self.assertTrue(fields.exact_ok(1, 3, '33.3'))
        self.assertTrue(fields.exact_ok(1, 3, '33.4'))   # rounding up is forgiven
        self.assertFalse(fields.exact_ok(1, 3, '33.5'))

    def test_wilson_matches_a_published_example(self):
        """Newcombe 1998, Statistics in Medicine 17:857, Table I: 81 of 263 gives 0.2553 to 0.3662."""
        lo, hi = fields.wilson(81, 263)
        self.assertAlmostEqual(lo, 0.2553, places=4)
        self.assertAlmostEqual(hi, 0.3662, places=4)

    def test_the_band_is_a_factor_of_two_around_the_trial_rate(self):
        self.assertAlmostEqual(float(fields.LOW), 0.01261, places=5)
        self.assertAlmostEqual(float(fields.HIGH), 0.05043, places=5)

    def test_design_effect(self):
        alone = [(1, 1)] * 5 + [(0, 1)] * 95
        self.assertAlmostEqual(fields.design_effect(alone), 100 / 99)          # one pair an abstract: no clustering
        together = [(5, 5)] + [(0, 5)] * 19
        self.assertGreater(fields.design_effect(together), 4)                  # all the flags in one abstract
        self.assertEqual(fields.design_effect([(0, 3), (0, 2)]), 1.0)
        self.assertEqual(fields.verdict(38, 1500), 'for')
        self.assertEqual(fields.verdict(38, 1500, effect=8), 'unclear')        # a wider interval leaves the band

    def test_verdicts(self):
        self.assertEqual(fields.verdict(5, 400), 'no test')
        self.assertEqual(fields.verdict(38, 1500), 'for')        # 2.5%, interval inside the band
        self.assertEqual(fields.verdict(150, 1500), 'against')   # 10%
        self.assertEqual(fields.verdict(3, 1500), 'against')     # 0.2%
        self.assertEqual(fields.verdict(9, 600), 'unclear')      # 1.5%, interval crosses the low edge

    def test_measure_counts_pairs_and_flags(self):
        got = fields.measure({'1': 'Response in 12/40 (30%) and 12/40 (35%) of patients.', '2': 'No fractions here.'})
        self.assertEqual((got['abstracts'], got['pairs'], got['flagged']), (2, 2, 1))
        self.assertEqual(got['rows'][0]['printed'], '35')

    def test_no_field_query_takes_trials(self):
        for slug, (name, query) in fields.FIELDS.items():
            self.assertIn('NOT randomized controlled trial[pt]', fields.term(query, 2024))
            self.assertIn('[majr]', query)

    def test_the_order_names_real_fields(self):
        self.assertEqual(len(set(fields.ORDER)), 10)
        self.assertTrue(set(fields.ORDER) <= set(fields.FIELDS))


if __name__ == '__main__':
    unittest.main()
