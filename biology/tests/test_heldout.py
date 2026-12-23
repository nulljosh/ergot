import unittest
from heldout import TITLE_V1, benign_frequency, predict_all, run, score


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
        report = benign_frequency(rows)
        self.assertEqual(report['dropped'], {'below_threshold': 1, 'not_one_coding_substitution': 2,
                                            'disease_in_two_copies': 1, 'clinvar_pathogenic': 1})
        self.assertEqual([v['variant'] for v in report['variants']], ['c.21G>A'])
        self.assertEqual(report['n'], 1)
        self.assertEqual(report['predicted_0'], 1)
        self.assertEqual(report['specificity'], 1.0)

    def test_score(self):
        self.assertEqual(score([(1, 1), (0, 0), (1, 0), (0, 0)])['balanced_accuracy'], 0.75)
