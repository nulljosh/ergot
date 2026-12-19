from pathlib import Path
import subprocess
import sys
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / 'claims-page.py'


class ClaimsPageTests(unittest.TestCase):
    def test_landing_pages_match_their_claims(self):
        run = subprocess.run([sys.executable, str(SCRIPT), '--check'], capture_output=True, text=True)
        self.assertEqual(run.returncode, 0, run.stderr)
