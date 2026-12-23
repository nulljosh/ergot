import unittest
from heldout import TITLE_V1, predict_all, run, score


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

    def test_score(self):
        self.assertEqual(score([(1, 1), (0, 0), (1, 0), (0, 0)])['balanced_accuracy'], 0.75)
