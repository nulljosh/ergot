import json
from pathlib import Path
import unittest

RECORD = Path(__file__).resolve().parent.parent / 'examples' / 'experiment-record.json'


class ExperimentRecordTemplateTests(unittest.TestCase):
    def setUp(self):
        self.record = json.loads(RECORD.read_text())

    def test_template_has_every_required_section(self):
        for key in ['record_type', 'status', 'study', 'question', 'hypothesis_source', 'controls',
                    'measurements', 'outcomes', 'provenance', 'limits', 'human_signoff',
                    'simulated_commands_only']:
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
        self.assertEqual(set(self.record['provenance']),
                         {'raw_data_location', 'sample_source', 'date_started', 'date_finished',
                          'software_versions'})

    def test_template_cannot_authorize_physical_steps(self):
        self.assertTrue(self.record['simulated_commands_only'])
        signoff = self.record['human_signoff']
        self.assertFalse(signoff['approved_to_run_physical_steps'])
        self.assertIsNone(signoff['reviewer'])
        self.assertIsNone(signoff['qualified_lab_partner'])
        self.assertIsNone(signoff['date'])
        self.assertIn('no experiment has been run', self.record['status'])


if __name__ == '__main__':
    unittest.main()
