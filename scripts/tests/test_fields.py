"""The field atlas: every Fieldbook field once, every started field pointing at a real lane.

    python3 -m unittest discover -s scripts/tests
"""
import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
ROWS = json.loads((ROOT / 'ledger' / 'fields.json').read_text())['fields']
DOMAINS = {'Physics': 12, 'Chemistry': 7, 'Biology': 13, 'Anatomy & Physiology': 12, 'Earth & Space': 6, 'Mathematics': 13, 'Computing': 8, 'Mind & Society': 12, 'Applied': 9}


class FieldTests(unittest.TestCase):
    def test_every_fieldbook_field_once(self):
        """Fieldbook has 92 fields in nine domains (labs/fieldbook/fields.json, 2026-12-21)."""
        self.assertEqual(len(ROWS), 92)
        self.assertEqual(len({r[1] for r in ROWS}), 92)
        for dom, n in DOMAINS.items():
            self.assertEqual(sum(1 for r in ROWS if r[0] == dom), n, dom)

    def test_a_started_field_has_its_lane(self):
        lanes = {r['lane'] for r in json.loads((ROOT / 'ledger' / 'ledger.json').read_text())['rows']}
        for dom, name, lane, ask, src in ROWS:
            if lane:
                self.assertTrue((ROOT / lane).is_dir(), name)
                self.assertIn(lane, lanes, name)

    def test_each_question_is_one_question(self):
        for dom, name, lane, ask, src in ROWS:
            self.assertTrue(ask.endswith('?') and ask.count('?') == 1 and 20 <= len(ask) <= 130, ask)
            self.assertTrue(src and not src.endswith('.'), name)


if __name__ == '__main__':
    unittest.main()
