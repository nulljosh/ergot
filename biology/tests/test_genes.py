import io
import json
from pathlib import Path
import shutil
import tempfile
import unittest
from unittest.mock import patch

import genes


class GeneTests(unittest.TestCase):
    def test_engine_agrees_with_every_stated_hbb_protein_change(self):
        report = genes.check('HBB')
        self.assertEqual(report['disagreements'], [])
        self.assertEqual(report['checked'], 446)

    def test_engine_agrees_with_every_stated_ins_protein_change(self):
        report = genes.check('INS')
        self.assertEqual(report['disagreements'], [])
        self.assertEqual(report['checked'], 117)

    def test_wrong_expected_cases_are_reported(self):
        titles = ['NM_000518.5(HBB):c.20A>T (p.Glu7Val)', 'NM_000518.5(HBB):c.20A>T (p.Glu7Lys)',
                  'NM_000518.5(HBB):c.20C>T (p.Glu7Val)']
        records = [{'accession': str(i), 'title': title} for i, title in enumerate(titles)]
        with tempfile.TemporaryDirectory() as folder:
            shutil.copy(genes.DATA / 'hbb.gb', folder)
            (Path(folder) / 'clinvar-hbb.json').write_text(json.dumps({'records': records}))
            with patch('genes.DATA', Path(folder)):
                report = genes.check('HBB')
        self.assertEqual(report['checked'], 3)
        self.assertEqual([d['accession'] for d in report['disagreements']], ['1', '2'])

    def test_fetch_refuses_the_wrong_transcript(self):
        raw = (genes.DATA / 'hbb.gb').read_bytes()
        with tempfile.TemporaryDirectory() as folder:
            with patch('genes.DATA', Path(folder)), patch('genes.urlopen', return_value=io.BytesIO(raw)) as get:
                with self.assertRaises(ValueError):
                    genes.fetch('INS')
            self.assertIn('id=NM_000207.3&', get.call_args.args[0])
            self.assertEqual(list(Path(folder).iterdir()), [])


if __name__ == '__main__':
    unittest.main()
