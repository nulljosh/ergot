"""Titles in ledger.json: shortened on purpose, never trailing off.

    python3 -m unittest discover -s scripts/tests
"""
import importlib.util
import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
spec = importlib.util.spec_from_file_location('ledger_json', ROOT / 'scripts' / 'ledger-json.py')
lj = importlib.util.module_from_spec(spec)
spec.loader.exec_module(lj)

JARGON = re.compile(r'\bA\d{6}\b|\bNCT\d|\bPP\(|\bBB\(|\.lean\b|Lean \d|OEIS|[`=<>^~]|\b\w\(\w\)|\bn = |\b\d+-state\b|'
                    r'\b(?:halters?|decider|holdouts?|witness(?:es)?|spectrum|determinants?|lemma|theorem|modulo|sigma|b-file|'
                    r'enumeration|denominators?|unsatisfiable|isomers?|automat\w+|cyclers?|tor(?:us|i)|eigen\w+)\b', re.I)


class TitleTests(unittest.TestCase):
    def test_no_title_trails_off(self):
        for row in json.loads((ROOT / 'ledger' / 'ledger.json').read_text())['rows']:
            self.assertFalse(row['title'].endswith(('\u2026', '...')), row['title'])
            self.assertTrue(12 <= len(row['title']) <= 140, row['title'])
            self.assertEqual(row['title'].count('('), row['title'].count(')'), row['title'])

    def test_every_title_is_plain_english(self):
        """The app, the site and the reports show these. Someone with no maths or medicine must be able to read them."""
        rows = json.loads((ROOT / 'ledger' / 'ledger.json').read_text())['rows']
        found = json.loads((ROOT / 'ledger' / 'discoveries.json').read_text())['discoveries']
        self.assertEqual([r['id'] for r in rows if 'plain' not in r], [], 'write a title and text for these in ledger/simple.json')
        for r in rows + found:
            self.assertLessEqual(len(r['title']), 90, r['title'])
            for text in (r['title'], r['plain']):
                self.assertIsNone(JARGON.search(text), f'{JARGON.search(text)} in: {text[:90]}')
        self.assertEqual(len({r['title'] for r in rows}), len(rows), 'two results share a title')

    def test_no_cut_changes_the_claim(self):
        """The fallback title, for a row with no plain one yet, may stop at a comma, colon or bracket. Stopping mid-phrase
        can drop a range or a limit, and stopping before a "but" can drop the point, so those rows go in SHORT."""
        for row in json.loads((ROOT / 'ledger' / 'ledger.json').read_text())['rows']:
            if any(row['claim'].startswith(s) for s in lj.SHORT):
                continue
            title = lj.title(row['claim'])
            plain = re.sub(r'\s*\([^()]*`[^()]*\)', '', row['claim']).replace('`', '')
            at = plain.find(title)
            self.assertGreaterEqual(at, 0, title)
            rest = plain[at + len(title):]
            self.assertRegex(rest, r'^(?:$|[.,;:]| \(| - )', 'cut mid-phrase: ' + title)
            self.assertNotRegex(rest.split('. ')[0], r'^[,;:][^.;]{0,80}\bbut\b', 'cut before a but: ' + title)

    def test_every_hand_written_title_is_used(self):
        claims = [row['claim'] for row in json.loads((ROOT / 'ledger' / 'ledger.json').read_text())['rows']]
        for start in lj.SHORT:
            self.assertEqual(sum(c.startswith(start) for c in claims), 1, start)

    def test_a_long_claim_is_cut_at_a_clause(self):
        claim = ('Rule 110 cycle lengths on rings of 22 to 34 cells (A332717 rows, A332718 counts 10, 3, 11, 7, 8, 9, '
                 '15, 7, 13, 11, 14, 21 and 9), where OEIS stopped at 21. The walk is exact.')
        self.assertEqual(lj.title(claim), 'Rule 110 cycle lengths on rings of 22 to 34 cells')

    def test_a_short_claim_is_left_whole(self):
        self.assertEqual(lj.title('BB(3) = 21 steps and Sigma(3) = 6 ones, decided by this code.'),
                         'BB(3) = 21 steps and Sigma(3) = 6 ones, decided by this code')

    def test_a_cut_title_does_not_end_on_a_joining_word_or_half_a_bracket(self):
        self.assertEqual(lj._end_cleanly('Backward reasoning cut the three-state holdouts 92 to 4 and the four-state ones from'),
                         'Backward reasoning cut the three-state holdouts 92 to 4 and the four-state ones')
        self.assertEqual(lj._end_cleanly('Every decider here over the open lists (cycle and translated runs to 200,000 steps, blocks to'),
                         'Every decider here over the open lists')

    def test_a_cut_list_is_dropped_rather_than_left_hanging(self):
        self.assertEqual(lj._end_cleanly('Raising the step cap to 200,000 over 25 witnesses gives 19 first witnesses: 236, 237'),
                         'Raising the step cap to 200,000 over 25 witnesses gives 19 first witnesses')


if __name__ == '__main__':
    unittest.main()
