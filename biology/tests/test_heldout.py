import unittest
from evidna import analyze
from heldout import (GENBANK, TITLE_V1, TRANSCRIPT, benign_frequency, max_group_frequency, predict,
                     predict_all, predict_v1, run, score, structure_codons, structure_disagreements)


class HeldOutTests(unittest.TestCase):
    def test_engine_agrees_with_clinvar_protein_changes(self):
        report = run()
        self.assertEqual(report['engine_disagreements'], [])
        self.assertEqual(report['labeled'], 93)
        self.assertEqual(report['held_out']['predictor_v0']['n'], 28)

    def test_inputs_v1_adds_the_older_transcript(self):
        report = run(TITLE_V1, 'hbb-heldout-inputs-v1')
        self.assertEqual(report['engine_disagreements'], [])
        self.assertEqual(report['labeled'], 134)
        self.assertEqual(report['held_out']['predictor_v0']['n'], 41)

    def test_structure_facts_match_the_pinned_translation(self):
        self.assertEqual(structure_disagreements(), [])
        self.assertEqual(run()['structure_facts']['disagreements'], [])

    def test_predictor_v1_scores_next_to_v0_on_the_same_split(self):
        report = run()
        for part in ('development', 'held_out'):
            self.assertEqual(report[part]['predictor_v1']['n'], report[part]['predictor_v0']['n'])
            self.assertEqual(report[part]['predictor_v1']['positives'],
                             report[part]['predictor_v0']['positives'])

    def test_predictor_v1_calls_structure_missense_pathogenic(self):
        # c.278A>G turns the proximal histidine into arginine: mature residue 92, codon 93 here
        report = analyze(GENBANK, 'c.278A>G')
        self.assertEqual((report['consequence'], report['codon_position']), ('missense', 93))
        self.assertIn(93, structure_codons())
        self.assertEqual(predict(report), 0)
        self.assertEqual(predict_v1(report), 1)

    def test_predictor_v1_leaves_synonymous_changes_at_0(self):
        report = analyze(GENBANK, 'c.279C>T')
        self.assertEqual((report['consequence'], report['codon_position']), ('synonymous', 93))
        self.assertEqual(predict_v1(report), 0)

    def test_every_substitution_gets_a_prediction(self):
        predictions = predict_all()
        self.assertEqual(len(predictions), 3 * 444)
        self.assertTrue(set(predictions.values()) <= {0, 1})
        summary = run()['all_substitutions']
        self.assertEqual(summary['n'], len(predictions))
        self.assertEqual(summary['predicted_0'] + summary['predicted_1'], summary['n'])

    def test_benign_frequency_set_keeps_only_common_benign_candidates(self):
        rows = [{'hgvsc': 'c.21G>A', 'max_group_frequency': 0.31, 'population': 'afr'},
                {'hgvsc': 'c.79G>A', 'max_group_frequency': 0.06, 'population': 'eas'},
                {'hgvsc': 'c.92G>A', 'max_group_frequency': 0.07, 'population': 'sas'},
                {'hgvsc': 'c.20A>C', 'max_group_frequency': 0.004, 'population': 'nfe'},
                {'hgvsc': 'c.315+16G>C', 'max_group_frequency': 0.2, 'population': 'amr'},
                {'hgvsc': 'c.21C>T', 'max_group_frequency': 0.09, 'population': 'mid'}]
        for row in rows:
            row['transcript_id'] = f'{TRANSCRIPT}.4'
        rows.append({'hgvsc': 'c.21G>A', 'transcript_id': 'ENST00000000000.1',
                     'max_group_frequency': 0.31, 'population': 'afr'})
        report = benign_frequency(rows)
        self.assertEqual(report['dropped'], {'below_threshold': 1, 'other_transcript': 1,
                                            'not_one_coding_substitution': 2,
                                            'disease_in_two_copies': 1, 'clinvar_pathogenic': 1})
        self.assertEqual([v['variant'] for v in report['variants']], ['c.21G>A'])
        self.assertEqual(report['n'], 1)
        self.assertEqual(report['predicted_0'], 1)
        self.assertEqual(report['specificity'], 1.0)

    def test_only_continental_groups_set_the_frequency(self):
        variant = {'exome': {'populations': [{'id': 'afr', 'ac': 1, 'an': 10}, {'id': 'fin', 'ac': 9, 'an': 10},
                                             {'id': 'afr_XX', 'ac': 5, 'an': 5}, {'id': 'nfe', 'ac': 0, 'an': 0}]},
                   'genome': {'populations': [{'id': 'afr', 'ac': 4, 'an': 10}, {'id': 'ami', 'ac': 3, 'an': 4}]}}
        self.assertEqual(max_group_frequency(variant), (0.25, 'afr'))
        self.assertEqual(max_group_frequency({'exome': None, 'genome': None}), (None, None))

    def test_score(self):
        self.assertEqual(score([(1, 1), (0, 0), (1, 0), (0, 0)])['balanced_accuracy'], 0.75)
