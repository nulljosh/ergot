import json
import math
import os
import subprocess
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, HERE)
import longcheck  # noqa: E402
import runtimes  # noqa: E402


def walk(n, m, cap):
    """Plain Python tree walk with no deciders, cut only by the cap."""
    hist = runtimes.walk(n, m, cap)
    return sum(hist.values()), sum(k * v for k, v in hist.items())


class HaltersTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.dir = tempfile.mkdtemp()
        cls.bin = os.path.join(cls.dir, 'halters')
        subprocess.run(['cc', '-O2', '-o', cls.bin, os.path.join(HERE, 'halters.c')], check=True)

    def run_c(self, *args, trig=None):
        env = dict(os.environ, **({'TRIG': str(trig)} if trig else {}))
        out = subprocess.run([self.bin, *map(str, args)], capture_output=True, text=True, env=env, check=True).stdout
        vals = dict(line.split()[:2] for line in out.splitlines() if line.split()[0] in ('halters', 'stepsum'))
        return int(vals['halters']), int(vals['stepsum'])

    def test_known_terms(self):  # A004147 and A386859 for n = 1..4
        for n, cap, halt, steps in ((1, 1, 32, 32), (2, 6, 9784, 13504), (3, 21, 7571840, 13141792),
                                    (4, 107, 11140566368, 23076152576)):
            self.assertEqual(self.run_c(n, 2, cap), (halt, steps))

    def test_runtime_spectrum(self):  # 1, 6, 21 distinct halting times; the first gap is the Lazy Beaver (A337805)
        self.assertEqual([len(runtimes.walk(n, 2, c)) for n, c in ((1, 1), (2, 6), (3, 21))], [1, 6, 21])
        self.assertEqual(len(runtimes.walk(2, 3, 38)), 27)  # 2 states, 3 symbols, as halters.c finds

    def test_ones(self):  # ONES=1: every ones count up to Sigma(4) = 13 is left by some 4-state halter
        env = dict(os.environ, ONES='1')
        out = subprocess.run([self.bin, '4', '2', '107'], capture_output=True, text=True, env=env, check=True).stdout
        line = next(l for l in out.splitlines() if l.startswith('ones'))
        self.assertEqual(list(map(int, line.split()[1:])), list(range(14)))

    def test_plainwalk_agrees(self):  # the decider-free C walk, a second program for the 5-state check below 2000
        exe = os.path.join(self.dir, 'plainwalk')
        subprocess.run(['cc', '-O2', '-o', exe, os.path.join(HERE, 'plainwalk.c')], check=True)
        for n, cap, halt, steps, rts in ((2, 6, 9784, 13504, 6), (3, 21, 7571840, 13141792, 21),
                                         (4, 107, 11140566368, 23076152576, 79)):
            out = subprocess.run([exe, str(n), str(cap)], capture_output=True, text=True, check=True).stdout.split()
            self.assertEqual((int(out[1]), int(out[3]), int(out[5])), (halt, steps, rts))

    def test_long_halters_fill_the_gap(self):  # 5 states past step 2000, using nothing from halters.c
        exe = os.path.join(self.dir, 'longones')
        subprocess.run(['cc', '-O2', '-o', exe, os.path.join(HERE, 'longones.c')], check=True)
        with open(os.path.join(HERE, 'halters-5.json')) as f:
            longs = json.load(f)['long_halters']
        out = subprocess.run([exe], input=''.join('%d %s\n' % (s, m) for s, m, _ in longs),
                             capture_output=True, text=True, check=True).stdout.splitlines()
        self.assertEqual(len(out), len(longs))
        self.assertEqual(len({m for _, m, _ in longs}), len(longs))
        for line, (step, m, weight) in zip(out, longs):
            self.assertEqual(int(line.split()[1]), step, m)  # halts there, and is a leaf of the tree
            self.assertGreater(step, 2000)
            rows = [r[i:i + 3] for r in m.split('_') for i in (0, 3)]
            used = [r for r in rows if r != '---']
            states = len({'A'} | {r[2] for r in used})
            # 4 halting rows, 24 choices per unreached row, 2 mirrors, and the ways to name the new states
            self.assertEqual(weight, 4 * 24 ** (9 - len(used)) * 2 * math.perm(4, states - 1), m)
        # A004147(5) and the step sum, less the recorded `./plainwalk 5 2000` run (not rerun here: 14 minutes).
        # A004147(5) is OEIS's figure, so this is a subtraction, not a second direct count past step 2000.
        self.assertEqual(sum(w for _, _, w in longs), 26751695615616 - 26751695551680)
        self.assertEqual(sum(s * w for s, _, w in longs), 64068865333248 - 64014052916160)

    def test_longcheck_compare(self):  # made-up output: only steps past 2000 and up to the cap are compared
        out = 'halters 14\nt 5  7\nt 2001  3\nt 2500  4\n'
        longs = [[2001, 'a', 1], [2001, 'b', 2], [2500, 'c', 4], [9000, 'd', 8]]
        self.assertEqual(longcheck.compare(out, longs, 3000), [])
        self.assertEqual(longcheck.compare(out, longs[:2], 3000), [2500])  # walked, not listed
        self.assertEqual(longcheck.compare(out, longs, 9000), [9000])  # listed, not walked
        split = 't 2001 1\nt 2500 4\nt 2001 2\n'  # longwalk prints one line per leaf
        self.assertEqual(longcheck.compare(split, longs, 3000), [])

    def test_longwalk_cuts_no_halter(self):  # its rules, tried from the first steps on: counts must not move
        exe = os.path.join(self.dir, 'longwalk')
        subprocess.run(['cc', '-O2', '-o', exe, os.path.join(HERE, 'longwalk.c')], check=True)
        for n, cap, age, halt, steps in ((2, 6, 256, 9784, 13504), (3, 21, 1, 7571840, 13141792),
                                         (4, 107, 256, 11140566368, 23076152576),
                                         (4, 3000, 1, 11140566368, 23076152576),
                                         (4, 3000, 5, 11140566368, 23076152576),
                                         (4, 5000, 256, 11140566368, 23076152576)):
            out = subprocess.run([exe, str(n), str(cap), str(age)], capture_output=True, text=True,
                                 check=True).stdout.split()
            self.assertEqual((int(out[1]), int(out[3])), (halt, steps), (n, cap, age))
            if cap >= 3000:  # both rules fired, and they settle more runs than they leave to the cap
                loops, closed, capped = int(out[7]), int(out[9]), int(out[11])
                self.assertGreater(loops, 0)
                self.assertGreater(closed, 0)
                self.assertGreater(loops + closed, capped)

    def test_python_agrees(self):
        for n, m, cap in ((2, 2, 6), (3, 2, 21), (2, 3, 38)):
            self.assertEqual(self.run_c(n, m, cap), walk(n, m, cap))

    def test_deciders_cut_no_halter(self):  # fire every decider early, past the cap: counts must not move
        for trig in (1, 3, 8, 20):
            self.assertEqual(self.run_c(4, 2, 3000, trig=trig), (11140566368, 23076152576))
            self.assertEqual(self.run_c(2, 3, 500, trig=trig), (16525080, 24319536))  # 2-symbol cuts stay off

    def test_split_adds_up(self):
        parts = [self.run_c(4, 2, 107, 2, 3, i) for i in range(3)]
        self.assertEqual((sum(p[0] for p in parts), sum(p[1] for p in parts)), (11140566368, 23076152576))


if __name__ == '__main__':
    unittest.main()
