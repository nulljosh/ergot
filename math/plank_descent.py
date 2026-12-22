"""The three Collatz first-descent bounds that proofs/ checks in Lean, again as Plank contracts for `plank prove` (Z3):
4k+1 (k >= 1) first falls below its start at step 3, and 32k+11 and 32k+23 (k >= 0) at step 8. Shares no code with
descent.py. Needs `plank` 40 or newer and `z3`. Says nothing about other starts.

    python3 plank_descent.py      prints the bounds proved for every k
"""
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

# name: (modulus, remainder, smallest k, step of the first descent)
CLASSES = {'mod4_1': (4, 1, 1, 3), 'mod32_11': (32, 11, 0, 8), 'mod32_23': (32, 23, 0, 8)}


def contract(name, modulus, remainder, low, steps):
    """One class as a contract: n0 is the start and each requires makes the next number one ordinary Collatz step."""
    args = ', '.join(['k: int'] + ['n%d: int' % i for i in range(steps + 1)])
    out = ['fn %s(%s) -> bool' % (name, args),
           '  requires { k >= %d }' % low,
           '  requires { n0 == %d * k + %d }' % (modulus, remainder)]
    for i in range(steps):
        out.append('  requires { (n%d %% 2 == 0 and 2 * n%d == n%d) or (n%d %% 2 == 1 and n%d == 3 * n%d + 1) }'
                   % (i, i + 1, i, i, i + 1, i))
    claim = ['n%d >= n0' % i for i in range(1, steps)] + ['n%d < n0' % steps]
    return out + ['  ensures { result }', '{', '  return %s' % ' and '.join(claim), '}', '']


def program(early=0):
    """The classes as one Plank file. early claims each descent that many steps too soon, which must fail."""
    out = []
    for name, (modulus, remainder, low, steps) in CLASSES.items():
        out += contract(name, modulus, remainder, low, steps - early)
    return '\n'.join(out + ['fn main() {', '  print(0)', '}', ''])


def proved(early=0):
    """The names of the classes plank proves for every k."""
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder) / 'descent.pk'
        path.write_text(program(early))
        lines = subprocess.run(['plank', 'prove', str(path)], capture_output=True, text=True).stdout.splitlines()
    ok = [line.split()[1].rstrip(':') for line in lines if line.startswith('ok ')]
    failed = [line.split()[1] for line in lines if line.startswith('FAIL ')]
    if len(ok) + len(failed) != len(CLASSES):
        raise RuntimeError('plank answered for %d classes, not %d' % (len(ok) + len(failed), len(CLASSES)))
    return sorted(ok)


if __name__ == '__main__':
    if not shutil.which('plank'):
        sys.exit('plank is not installed')
    print(' '.join(proved()))
