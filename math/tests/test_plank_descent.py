import shutil
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import plank_descent


class PlankDescentTests(unittest.TestCase):
    def test_every_class_is_written_once(self):
        text = plank_descent.program()
        self.assertEqual(text.count('ensures { result }'), 3)
        self.assertIn('fn mod32_23(', text)

    @unittest.skipUnless(shutil.which('plank') and shutil.which('z3'), 'needs plank 40 and z3')
    def test_plank_proves_the_bounds_and_rejects_an_earlier_step(self):
        self.assertEqual(plank_descent.proved(), sorted(plank_descent.CLASSES))
        self.assertEqual(plank_descent.proved(early=1), [])


if __name__ == '__main__':
    unittest.main()
