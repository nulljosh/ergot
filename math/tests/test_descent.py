import unittest
from descent import first_descent, accelerated_check, study, residue_tree, longest_open, skipped_residues


class DescentTests(unittest.TestCase):
    def test_known_cases(self):
        self.assertEqual(first_descent(3), {'start': 3, 'steps': 6, 'first_below': 2, 'status': 'descended'})
        self.assertEqual(first_descent(27)['steps'], 96)
        self.assertEqual(first_descent(626331)['steps'], 287)
        self.assertEqual(first_descent(626331)['first_below'], 597017)
        self.assertEqual(first_descent(3, 5)['status'], 'unresolved_at_cap')
        self.assertEqual(first_descent(3, 6)['first_below'], 2)
        self.assertEqual(first_descent(2, 1)['first_below'], 1)
        for start in range(2, 1000, 2):
            self.assertEqual(first_descent(start)['steps'], 1)

    def test_acceleration_at_odd_caps(self):
        for start in (2, 3, 7, 27, 97, 6171):
            for cap in (1, 2, 5, 6, 95, 96, 1000):
                result = first_descent(start, cap)
                self.assertEqual((result['steps'], result['first_below']), accelerated_check(start, cap))

    def test_boundaries_and_coverage(self):
        for invalid in (0, 1, -1, 1.5, True, 1000001):
            with self.assertRaises(ValueError):
                first_descent(invalid)
        for invalid in (0, 1001, 1.5, True):
            with self.assertRaises(ValueError):
                first_descent(3, invalid)
        result = study(10000)
        self.assertEqual(result['starts_checked'], 9999)
        self.assertEqual(sum(result['step_histogram'].values()), 9999)
        self.assertEqual(result['unresolved'], [])
        self.assertEqual(result['independent_disagreements'], 0)
        for modulus in (8, 16):
            groups = result['residue_groups'][str(modulus)]
            self.assertEqual(sum(g['checked'] for g in groups), 9999)
            for group in groups:
                r = group['remainder']
                expected = sum(n % modulus == r for n in range(2, 10001))
                self.assertEqual(group['checked'], expected)
                self.assertEqual(group['unresolved'], 0)
                if r % 2 == 0:
                    self.assertEqual(group['minimum_steps'], 1)
                    self.assertEqual(group['maximum']['steps'], 1)
                if r % 4 == 1:
                    self.assertEqual(group['minimum_steps'], 3)
                    self.assertEqual(group['maximum']['steps'], 3)
        class_three = result['residue_groups']['16'][3]
        self.assertEqual(class_three['minimum_steps'], 6)
        self.assertEqual(class_three['maximum']['steps'], 6)

    def test_remaining_modulo_32_groups(self):
        result = study(10000)
        groups = result['residue_groups']['32']
        self.assertEqual([g['remainder'] for g in groups], [7,11,15,23,27,31])
        self.assertEqual(sum(g['checked'] for g in groups), 1875)
        for group in groups:
            r = group['remainder']
            self.assertEqual(group['checked'], sum(n % 32 == r for n in range(2,10001)))
            if r in (11,23):
                self.assertEqual(group['minimum_steps'], 8)
                self.assertEqual(group['maximum']['steps'], 8)
            else:
                self.assertGreater(group['maximum']['steps'], group['minimum_steps'])
        for k in range(100):
            for r in (11,23):
                self.assertEqual(first_descent(32*k+r)['steps'], 8)


class ModuloThreeTests(unittest.TestCase):
    # Written argument in docs/RESEARCH.md: 2k+1 -> 6k+4 -> 3k+2, so a start 3k+2 needs no run of its own.
    def test_smaller_start_reaches_every_member(self):
        for k in range(10000):
            source, value = 2*k + 1, 2*k + 1
            for _ in range(2):
                value = 3*value + 1 if value % 2 else value // 2
            self.assertEqual(value, 3*k + 2)
            self.assertLess(source, value)

    def test_search_finds_exactly_that_class(self):
        # Forward search from every odd start, with no use of the formula for the source.
        limit = 30000
        reached = {(3*s + 1) // 2 for s in range(1, limit, 2)}
        self.assertEqual({n for n in reached if n < limit}, {n for n in range(1, limit) if n % 3 == 2})


class SkippedResidueTests(unittest.TestCase):
    # Table 1 of Barina, J Supercomput 81, 810 (2025), doi 10.1007/s11227-025-07337-0, read 2026-12-23.
    # It prints the residues up to 27 and only percentages after that (45.9533 for 729 is 45.95336, cut short).
    RESIDUES = {1: [2], 2: [2, 4, 5, 8], 3: [2, 4, 5, 8, 11, 13, 14, 17, 20, 22, 23, 26]}
    PERCENT = {1: 33.3333, 2: 44.4444, 3: 44.4444, 4: 45.6790, 5: 45.6790, 6: 45.9533}

    def test_matches_the_paper(self):
        for k, residues in self.RESIDUES.items():
            self.assertEqual(sorted(skipped_residues(k)), residues)
        for k, percent in self.PERCENT.items():
            self.assertAlmostEqual(100*len(skipped_residues(k))/3**k, percent, delta=0.0001)

    def test_the_smaller_start_really_passes_through(self):
        # Runs the ordinary map forward, one step at a time, with no use of the backward search.
        for k in range(1, 6):
            for m, (a, b) in skipped_residues(k).items():
                for n in range(40):
                    source, target = a*n + b, 3**k*n + m
                    self.assertTrue(0 < source < target)
                    value = source
                    for _ in range(4*k):
                        value = 3*value + 1 if value % 2 else value // 2
                        if value == target:
                            break
                    self.assertEqual(value, target)

    def test_the_other_classes_mod_9_cannot_be_skipped(self):
        # Each has a member that no smaller start reaches on its way to one.
        reached = lambda target: any(target in self.orbit(s) for s in range(1, target))
        self.assertEqual({n % 9 for n in (1, 3, 6, 7, 9) if not reached(n)}, set(range(9)) - {2, 4, 5, 8})

    @staticmethod
    def orbit(n):
        seen = {n}
        while n != 1:
            n = 3*n + 1 if n % 2 else n // 2
            seen.add(n)
        return seen

    def test_rejects_bad_input(self):
        for bad in (0, 9, 2.0, True):
            with self.assertRaises(ValueError):
                skipped_residues(bad)


class ResidueTreeTests(unittest.TestCase):
    # OEIS A076227 a(1)..a(20), fetched 2026-10-26 from oeis.org.
    A076227 = [1, 1, 2, 3, 4, 8, 13, 19, 38, 64, 128, 226, 367, 734, 1295, 2114, 4228, 7495, 14990, 27328]

    def test_matches_oeis(self):
        self.assertEqual([l['open'] for l in residue_tree(20)], self.A076227)

    def test_closed_counts_match_a100982(self):
        # OEIS A100982 a(0)..a(12), admissible sequences; fetched 2026-10-26.
        closed = [l['closed'] for l in residue_tree(20) if l['closed']]
        self.assertEqual(closed, [1, 1, 1, 2, 3, 7, 12, 30, 85, 173, 476, 961, 2652])

    def test_open_prefix_lengths(self):
        # Each open class needs 12 halvings, with at most one odd step before each.
        last = residue_tree(12)[-1]
        self.assertEqual(sorted(last['_open_steps']), last['_open'])
        self.assertEqual(len(last['_open_steps']), last['open'])
        for steps in last['_open_steps'].values():
            self.assertTrue(12 <= steps <= 24, steps)

    def test_longest_open_report(self):
        report = longest_open(8, 5)
        self.assertEqual(report['open'], 19)  # A076227 a(8)
        self.assertEqual(len(report['top']), 5)
        self.assertEqual(report['top'][0]['steps'], report['longest_prefix'])
        steps = [t['steps'] for t in report['top']]
        self.assertEqual(steps, sorted(steps, reverse=True))
        for t in report['top']:
            self.assertEqual(len(t['binary']), 8)
            self.assertEqual(int(t['binary'], 2), t['residue'])
        self.assertEqual(len(report['ones_in_top']), 8)
        self.assertEqual(len(report['ones_in_all_open']), 8)

    def test_longest_open_mod_2_20(self):
        # Written argument in docs/RESEARCH.md: twenty ones is alone at 40 steps, and the
        # 39-step classes end in a run of 2 to 19 ones then a zero, one class per run length.
        report = longest_open(20, 20)
        self.assertEqual(report['longest_prefix'], 40)
        self.assertEqual(report['classes_at_longest'], 1)
        self.assertEqual(report['top'][0]['binary'], '1' * 20)
        second = report['top'][1:19]
        self.assertTrue(all(t['steps'] == 39 for t in second))
        runs = sorted(len(t['binary']) - len(t['binary'].rstrip('1')) for t in second)
        self.assertEqual(runs, list(range(2, 20)))
        self.assertLess(report['top'][19]['steps'], 39)

    def test_closed_classes_descend_numerically(self):
        for level in residue_tree(12):
            m = level['modulus']
            for r, steps in level['_closed'].items():
                for n in range(r if r >= 2 else r + m, 60000, m * 7):
                    self.assertLessEqual(first_descent(n)['steps'], steps, (m, r, n))
