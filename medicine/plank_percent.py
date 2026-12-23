"""The percentage rounding rule of percents.py as Plank contracts for `plank prove` (Z3), in whole numbers only: a printed
value v (in units of its last decimal) is within one unit of s*x/n exactly when it is that number rounded down or up.
Proved for every fraction x/n with n from 2 to 100 and 0, 1 or 2 decimals; says nothing about larger n. Shares no code
with percents.py. Needs `plank` 40 or newer and `z3`.

    python3 plank_percent.py      prints how many of the contracts plank proves
"""
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

LARGEST = 100  # the largest denominator covered; each n gets its own contract, so n is a constant to the solver
SCALES = (100, 1000, 10000)  # s, for 0, 1 and 2 decimals


def accepted(n, s, v, x):
    """The rule in whole numbers: v*n is less than n away from s*x."""
    return abs(v * n - s * x) < n


def contract(n, s, loose):
    """One denominator and scale as a contract about x, v and q, where q is s*x/n rounded down."""
    gap = '%d * x - q * %d' % (s, n)
    less = '<=' if loose else '<'
    near = '(v * %d - %d * x %s %d and %d * x - v * %d %s %d)' % (n, s, less, n, s, n, less, n)
    rounded = '(v == q or (v == q + 1 and %s >= 1))' % gap
    return ['fn n%d_s%d(x: int, v: int, q: int) -> bool' % (n, s),
            '  requires { x >= 0 }', '  requires { x < %d }' % (n + 1),
            '  requires { v >= 0 }', '  requires { v < %d }' % (s + 2),
            '  requires { q >= 0 }', '  requires { q < %d }' % (s + 1),
            '  requires { %s >= 0 }' % gap, '  requires { %s < %d }' % (gap, n),
            '  ensures { result }', '{',
            '  return (%s and %s) or (not %s and not %s)' % (near, rounded, near, rounded), '}', '']


def program(loose=False):
    """Every contract as one Plank file. loose also accepts a value a whole unit away, which must fail."""
    out = []
    for n in range(2, LARGEST + 1):
        for s in SCALES:
            out += contract(n, s, loose)
    return '\n'.join(out + ['fn main() {', '  print(0)', '}', ''])


def proved(loose=False):
    """The names of the contracts plank proves."""
    total = (LARGEST - 1) * len(SCALES)
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder) / 'percent.pk'
        path.write_text(program(loose))
        lines = subprocess.run(['plank', 'prove', str(path)], capture_output=True, text=True).stdout.splitlines()
    ok = [line.split()[1].rstrip(':') for line in lines if line.startswith('ok ')]
    failed = [line.split()[1] for line in lines if line.startswith('FAIL ')]
    if len(ok) + len(failed) != total:
        raise RuntimeError('plank answered for %d contracts, not %d' % (len(ok) + len(failed), total))
    return ok


if __name__ == '__main__':
    if not shutil.which('plank'):
        sys.exit('plank is not installed')
    print(len(proved()), 'of', (LARGEST - 1) * len(SCALES), 'proved')
