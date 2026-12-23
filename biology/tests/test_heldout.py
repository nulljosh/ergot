import json
import unittest
from pathlib import Path

from evidna import analyze
from heldout import GENBANK, STRUCTURE, TITLE_V1, predict, predict_all, predict_v1, run, score

SPEC = json.loads((Path(__file__).resolve().parents[1] / 'benchmarks/heldout-spec.json').read_text())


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

    def test_structure_residues_match_the_reference_protein(self):
        reference = analyze(GENBANK, 'c.20A>T')['reference_protein']
        for group in STRUCTURE.values():
            for mature, amino_acid in group.items():
                # Mature numbering drops the initiator methionine, so mature n is reference[n].
                self.assertEqual(reference[mature], amino_acid, f'mature residue {mature}')

    def test_structure_residues_match_the_declared_spec(self):
        for name, group in STRUCTURE.items():
            self.assertEqual({str(k): v for k, v in group.items()}, SPEC['predictor_v1'][name])

    def test_v1_calls_a_mild_change_at_a_structure_residue(self):
        # c.277C>T is His to Tyr at codon 93, the proximal histidine of the heme pocket.
        structure = analyze(GENBANK, 'c.277C>T')
        self.assertEqual(predict(structure), 0)
        self.assertEqual(predict_v1(structure), 1)
        # c.4G>A is Val to Met at codon 2, which is in none of the declared lists.
        elsewhere = analyze(GENBANK, 'c.4G>A')
        self.assertEqual(predict(elsewhere), 0)
        self.assertEqual(predict_v1(elsewhere), 0)

    def test_v1_is_scored_beside_v0_on_the_same_split(self):
        report = run()
        # The scored output must say the same about its source as the declared spec.
        for key in ('source', 'to_check_against'):
            self.assertEqual(report['predictor_v1'][key], SPEC['predictor_v1'][key])
        for part in ('development', 'held_out'):
            v0, v1 = report[part]['predictor_v0'], report[part]['predictor_v1']
            self.assertEqual((v1['n'], v1['positives'], v1['negatives']),
                             (v0['n'], v0['positives'], v0['negatives']))
            # v1 only turns 0 into 1, so it can never miss a positive that v0 caught.
            self.assertGreaterEqual(v1['tp'], v0['tp'])
            self.assertLessEqual(v1['tn'], v0['tn'])

    def test_score(self):
        self.assertEqual(score([(1, 1), (0, 0), (1, 0), (0, 0)])['balanced_accuracy'], 0.75)
