"""Test 2's machinery: the notation rule, the bulk reader, the two ratios and the verdict. No network."""
import io
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import percents
import slips

XML = '''<PubmedArticleSet>
<PubmedArticle><MedlineCitation><PMID>1</PMID><Article><Journal><JournalIssue><PubDate><Year>2025</Year></PubDate></JournalIssue></Journal>
<Abstract><AbstractText Label="RESULTS">This study delves into outcomes. Fever in 12/40 (30%) and rash in 5/40 (15%).</AbstractText></Abstract>
<AuthorList><Author/><Author/></AuthorList><PublicationTypeList><PublicationType>Randomized Controlled Trial</PublicationType></PublicationTypeList>
</Article><MedlineJournalInfo><NlmUniqueID>J1</NlmUniqueID></MedlineJournalInfo></MedlineCitation></PubmedArticle>
<PubmedArticle><MedlineCitation><PMID>2</PMID><Article><Journal><JournalIssue><PubDate><MedlineDate>2021 Jan-Feb</MedlineDate></PubDate></JournalIssue></Journal>
<Abstract><AbstractText>Acuity below 6/60 (70.2%) was common. No counts here.</AbstractText></Abstract></Article>
<MedlineJournalInfo><NlmUniqueID>J2</NlmUniqueID></MedlineJournalInfo></MedlineCitation></PubmedArticle>
<PubmedArticle><MedlineCitation><PMID>3</PMID><Article><Journal><JournalIssue><PubDate><Year>2025</Year></PubDate></JournalIssue></Journal></Article>
<MedlineJournalInfo><NlmUniqueID>J3</NlmUniqueID></MedlineJournalInfo></MedlineCitation></PubmedArticle>
</PubmedArticleSet>'''


class SlipTests(unittest.TestCase):
    def test_same_pairs_as_percents(self):
        text = 'Seen in 12/40 (30%), 7 of 9 (77.8%) and 3 (25%) of 12; grade 3/4 (10%) too, HPV16 aside.'
        self.assertEqual([p[:3] for p in slips.pairs(text)], [p[:3] for p in percents.pairs(text)])

    def test_notation_rule(self):
        def dropped(text):
            return [p[4] for p in slips.read(text)]
        self.assertEqual(dropped('CSC at BCVA <3/60 (99.1%) was high'), [True])        # a threshold
        self.assertEqual(dropped('antibodies ≥1/80 (75% of cases)'), [True])            # a titre
        self.assertEqual(dropped('distributed by ATS 1/2 (28.7 %)'), [True])            # a class label
        self.assertEqual(dropped('titers on day 21/28 (68% vs 0%)'), [True])            # a day range
        self.assertEqual(dropped('Nearly 1/3 (30.9%) of the sample'), [True])           # a spoken fraction
        self.assertEqual(dropped('PH in 34/192 (17.6%) infants'), [False])              # a count of people
        self.assertEqual(dropped('after TAVR 12/100 (12%) died'), [False])              # an abbreviation, but a real count
        self.assertEqual(dropped('grade 3 of 4 (75%) reviewers'), [False])              # only slashes are ever dropped

    def test_marks(self):
        self.assertEqual(slips.marks('This study delves into the intricate realm.'), ['delves', 'intricate', 'realm'])
        self.assertEqual(slips.marks('We measured blood pressure.'), [])
        self.assertEqual(len(slips.MARKERS), 76)

    def test_bulk_reader(self):
        lines = slips.digest(io.BytesIO(XML.encode()), 7)
        self.assertEqual(lines[0], {'file': 7, 'years': {'2021': [1, 0], '2025': [1, 1]}})
        first, second = lines[1], lines[2]
        self.assertEqual((first['pmid'], first['year'], first['journal'], first['authors'], first['trial']), ('1', 2025, 'J1', 2, True))
        self.assertEqual(first['marks'], ['delves'])
        self.assertEqual([p[:5] for p in first['pairs']], [[12, 40, '30', True, False], [5, 40, '15', False, False]])
        self.assertTrue(first['pairs'][1][5])                      # a flag keeps its snippet
        self.assertEqual(slips.counts(first), (1, 2))
        self.assertEqual(slips.counts(second), (0, 0))             # its only pair is a threshold
        self.assertEqual(len(lines), 3)                            # the record with no abstract is skipped

    def test_load_counts_each_abstract_once(self):
        lines = slips.digest(io.BytesIO(XML.encode()), 7)
        with tempfile.TemporaryDirectory() as folder:
            for name in ('0007.jsonl', '0008.jsonl'):
                (Path(folder) / name).write_text('\n'.join(json.dumps(l) for l in lines) + '\n')
            records, years = slips.load(folder)
        self.assertEqual(len(records), 2)
        self.assertEqual(years[2025], [2, 2])

    def test_no_outcome_from_a_part_harvest(self):
        script = str(Path(slips.__file__))
        with tempfile.TemporaryDirectory() as folder:
            self.assertEqual(len(slips.missing(folder)), 315)
            self.assertEqual(slips.missing(folder)[0], 1216)           # the order fixed in THEORY.md
            for number in range(1020, 1334):
                (Path(folder) / ('%04d.jsonl' % number)).touch()
            self.assertEqual(slips.missing(folder), [1334])
            key = Path(folder) / 'key.json'
            for command in (['analyse', folder], ['blind', folder, str(key)]):
                run = subprocess.run([sys.executable, script] + command, capture_output=True, text=True)
                self.assertEqual((run.returncode, run.stdout), (1, ''))
                self.assertIn('1 files still to harvest', run.stderr)
            self.assertFalse(key.exists())
            (Path(folder) / '1334.jsonl').touch()
            self.assertEqual(slips.missing(folder), [])

    def test_mantel_haenszel(self):
        one = slips.mantel_haenszel([(10, 100, 5, 100)])
        self.assertEqual(one['ratio'], 2.0)                        # one stratum is the plain risk ratio
        self.assertTrue(one['interval'][0] < 2.0 < one['interval'][1])
        mixed = slips.mantel_haenszel([(10, 100, 5, 100), (4, 50, 0, 0), (0, 0, 3, 40)])
        self.assertEqual(mixed['ratio'], 2.0)                      # strata with one arm add nothing
        same = slips.mantel_haenszel([(8, 200, 4, 100), (3, 30, 10, 100)])
        self.assertEqual(same['ratio'], 1.0)
        self.assertIsNone(slips.mantel_haenszel([(1, 10, 0, 0)]))

    def test_rate_and_ratio(self):
        def abstract(flags, total):
            return {'pairs': [[1, 2, '50', i >= flags, False, ''] for i in range(total)], 'marks': []}
        group = [abstract(1, 10)] * 3 + [abstract(0, 10)] * 7
        p, v, k, n = slips.rate(group)
        self.assertEqual((k, n), (3, 100))
        self.assertAlmostEqual(p, 0.03)
        self.assertGreater(v, 0)
        r = slips.ratio(group, group)
        self.assertEqual(r['ratio'], 1.0)
        self.assertTrue(r['interval'][0] < 1 < r['interval'][1])

    def test_within_journal_and_the_whole_verdict(self):
        def abstract(pmid, year, journal, slip, marked):
            return {'pmid': str(pmid), 'year': year, 'journal': journal, 'authors': 1, 'trial': False,
                    'marks': ['delves'] if marked else [], 'pairs': [[1, 2, '50', not slip, False, '']]}
        # journal A slips 1 in 10 and is mostly marked; journal B slips 4 in 10 and is mostly not: no effect inside either
        exposed = [abstract(i, 2025, 'A', i % 10 == 0, True) for i in range(900)] + [abstract(i, 2025, 'B', i % 10 < 4, True) for i in range(1000, 1100)]
        plain = [abstract(i, 2025, 'A', i % 10 == 0, False) for i in range(2000, 2100)] + [abstract(i, 2025, 'B', i % 10 < 4, False) for i in range(3000, 3900)]
        within, both = slips.within_journal(exposed, plain)
        self.assertEqual((within['ratio'], both), (1.0, 2))
        self.assertLess(slips.ratio(exposed, plain)['ratio'], 0.5)     # the plain ratio is fooled by the journals
        self.assertEqual(slips.two_ways(exposed, plain)['verdict'], 'unclear')
        before = [abstract(i, 2021, 'A' if i % 2 else 'B', i % 20 < 5, False) for i in range(5000, 7000)]
        exposed[0]['trial'] = True
        with tempfile.TemporaryDirectory() as folder:
            lines = [{'file': 1, 'years': {'2021': [2000, 0], '2025': [2000, 1000]}}] + exposed + plain + before
            (Path(folder) / '0001.jsonl').write_text('\n'.join(json.dumps(l) for l in lines) + '\n')
            result = slips.analyse(folder)
        self.assertEqual({k for k in result if k.startswith('T2')}, {'T2a_time', 'T2b_marked_against_unmarked', 'T2c_marked_against_before'})
        self.assertIn(result['guess'], ('goes forward', 'dropped', 'stays a guess'))
        self.assertEqual(result['marker_words'], {'0': {'flagged': 370, 'pairs': 1000}, '1': {'flagged': 130, 'pairs': 1000}})
        trials = result['years'][-1]['trials']                        # 2025: the one trial abstract, which slipped
        self.assertEqual((trials['flagged'], trials['pairs']), (1, 1))

    def test_verdict(self):
        self.assertEqual(slips.verdict([0.95, 1.08], slips.TIME_BAND), 'for')
        self.assertEqual(slips.verdict([1.2, 1.4], slips.TIME_BAND), 'against')
        self.assertEqual(slips.verdict([0.8, 1.0], slips.TIME_BAND), 'unclear')
        self.assertEqual(slips.verdict(None, slips.TIME_BAND), 'no test')


if __name__ == '__main__':
    unittest.main()
