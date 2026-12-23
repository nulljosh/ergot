import json
from pathlib import Path
import unittest

EXAMPLES = Path(__file__).resolve().parent.parent / 'examples'
RECORD = EXAMPLES / 'experiment-record.json'
FILLED = EXAMPLES / 'experiment-record-hbb-study.json'

SECTIONS = ['record_type', 'status', 'study', 'question', 'hypothesis_source', 'controls',
            'measurements', 'outcomes', 'provenance', 'limits', 'human_signoff',
            'simulated_commands_only']
PROVENANCE = {'raw_data_location', 'sample_source', 'date_started', 'date_finished',
              'software_versions'}


class ExperimentRecordTemplateTests(unittest.TestCase):
    def setUp(self):
        self.record = json.loads(RECORD.read_text())

    def test_template_has_every_required_section(self):
        for key in SECTIONS:
            self.assertIn(key, self.record)

    def test_controls_units_and_outcomes_are_declared(self):
        self.assertTrue(self.record['controls'])
        for control in self.record['controls']:
            self.assertEqual(set(control), {'name', 'kind', 'why_it_is_there'})
        for measurement in self.record['measurements']:
            self.assertIn('unit', measurement)
            self.assertIn('lab_partner', measurement)
        self.assertIn('predeclared', self.record['outcomes'])
        self.assertIn('observed_by', self.record['outcomes'])

    def test_provenance_fields_are_declared(self):
        self.assertEqual(set(self.record['provenance']), PROVENANCE)

    def test_template_cannot_authorize_physical_steps(self):
        self.assertTrue(self.record['simulated_commands_only'])
        signoff = self.record['human_signoff']
        self.assertFalse(signoff['approved_to_run_physical_steps'])
        self.assertIsNone(signoff['reviewer'])
        self.assertIsNone(signoff['qualified_lab_partner'])
        self.assertIsNone(signoff['date'])
        self.assertIn('no experiment has been run', self.record['status'])


class FilledExperimentRecordTests(unittest.TestCase):
    def setUp(self):
        self.record = json.loads(FILLED.read_text())

    def test_same_sections_as_the_template(self):
        self.assertEqual(set(self.record), set(SECTIONS))
        self.assertEqual(set(self.record['provenance']), PROVENANCE)

    def test_controls_and_units_are_filled_in(self):
        kinds = set()
        for control in self.record['controls']:
            self.assertEqual(set(control), {'name', 'kind', 'why_it_is_there'})
            for value in control.values():
                self.assertTrue(value.strip())
            kinds.add(control['kind'])
        self.assertIn('negative', kinds)
        self.assertTrue(self.record['measurements'])
        for measurement in self.record['measurements']:
            for key in ['quantity', 'unit', 'method', 'instrument', 'lab_partner']:
                self.assertTrue(measurement[key].strip())

    def test_outcomes_and_provenance_are_filled_in(self):
        for key in ['predeclared', 'observed', 'observed_by']:
            self.assertTrue(self.record['outcomes'][key].strip())
        for value in self.record['provenance'].values():
            self.assertTrue(value.strip())
        self.assertTrue(self.record['limits'].strip())

    def test_outcomes_match_the_committed_run(self):
        study = json.loads((EXAMPLES / 'hbb-study.json').read_text())
        variants = {variant['variant']: variant for variant in study['variants']}
        observed = self.record['outcomes']['observed']
        self.assertIn(str(variants['c.20A>T']['mass_delta_da']), observed)
        self.assertIn(str(variants['c.20A>T']['charge_delta_pH7']), observed)
        self.assertIn(study['reference_sha256'], self.record['provenance']['raw_data_location'])
        self.assertIn(study['cross_check']['sha256'],
                      self.record['provenance']['raw_data_location'])

    def test_record_claims_no_physical_experiment(self):
        self.assertTrue(self.record['simulated_commands_only'])
        signoff = self.record['human_signoff']
        self.assertFalse(signoff['approved_to_run_physical_steps'])
        self.assertIsNone(signoff['reviewer'])
        self.assertIsNone(signoff['qualified_lab_partner'])
        self.assertIsNone(signoff['date'])
        self.assertIn('no physical experiment has been run', self.record['status'])
        self.assertIn('sign-off pending', self.record['status'])
        for measurement in self.record['measurements']:
            self.assertIn('none', measurement['instrument'])


if __name__ == '__main__':
    unittest.main()
