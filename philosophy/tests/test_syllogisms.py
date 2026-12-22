"""Two ways of deciding all 256 syllogisms, against each other and against the traditional list of 24.

    python3 -m unittest discover -s tests
"""
import sys
import shutil
import unittest
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import rules
import syllogisms

# The 24 named forms, by figure, as printed in Wikipedia's "Syllogism" table (read 2026-12-21). The vowels of each name
# are its three line kinds, so Barbara is AAA. The second list in each figure is the one printed in italics there: forms
# that need a group to have a member. The first three figures' ALWAYS forms are Aristotle's own 14 less Darapti and
# Felapton (Stanford Encyclopedia of Philosophy, "Aristotle's Logic", section 5.4).
ALWAYS = {1: 'Barbara Celarent Darii Ferio', 2: 'Cesare Camestres Festino Baroco', 3: 'Datisi Disamis Ferison Bocardo', 4: 'Calemes Dimatis Fresison'}
WITH_MEMBERS = {1: 'Barbari Celaront', 2: 'Cesaro Camestros', 3: 'Felapton Darapti', 4: 'Calemos Fesapo Bamalip'}


def named(table):
    return sorted('%s-%d' % (''.join(c for c in name.upper() if c in 'AEIO')[:3], f) for f, names in table.items() for name in names.split())


class SyllogismTests(unittest.TestCase):
    def test_fifteen_hold_in_every_world(self):
        self.assertEqual(syllogisms.valid(False), named(ALWAYS))
        self.assertEqual(len(syllogisms.valid(False)), 15)

    def test_twenty_four_hold_when_no_group_is_empty(self):
        self.assertEqual(syllogisms.valid(True), sorted(named(ALWAYS) + named(WITH_MEMBERS)))
        self.assertEqual(len(syllogisms.valid(True)), 24)

    def test_the_rule_book_agrees_on_all_256(self):
        self.assertEqual(rules.valid(False), syllogisms.valid(False))
        self.assertEqual(rules.valid(True), syllogisms.valid(True))

    def test_a_known_bad_form_fails_with_a_world_to_show_it(self):
        """All P are M, all S are M, so all S are P: the undistributed middle."""
        self.assertNotIn('AAA-2', syllogisms.valid(True))
        self.assertFalse(rules.passes('AAA-2', False))

    def test_there_are_256_worlds_and_256_forms(self):
        self.assertEqual(len(list(syllogisms.worlds(False))), 256)
        self.assertEqual(len(list(syllogisms.worlds(True))), 218)

class SolverTests(unittest.TestCase):
    """The third way: each form as a Plank contract, proved or broken by Z3. Runs where plank and z3 are installed."""

    @unittest.skipUnless(shutil.which('plank') and shutil.which('z3'), 'needs plank 40 and z3')
    def test_plank_proves_the_same_forms(self):
        import solver
        with ThreadPoolExecutor(2) as pool:  # two separate plank runs, side by side
            every, members = pool.map(solver.proved, (False, True))
        self.assertEqual(every, sorted(syllogisms.valid(False)))
        self.assertEqual(members, sorted(syllogisms.valid(True)))

    def test_every_form_is_written_once(self):
        import solver
        text = solver.program(False)
        self.assertEqual(text.count('ensures { result }'), 256)
        self.assertIn('fn AAA_1(', text)


if __name__ == '__main__':
    unittest.main()
