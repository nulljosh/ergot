"""The three Collatz first-descent bounds that proofs/ checks in Lean, again as Plank contracts for `plank prove` (Z3):
4k+1 (k >= 1) first falls below its start at step 3, and 32k+11 and 32k+23 (k >= 0) at step 8. Lean covers every k;
here k stays below 2^50, so that no number can outgrow a 64-bit integer. Shares no code with descent.py. Needs `plank`
40 or newer and `z3`. Says nothing about other starts.

    python3 plank_descent.py      prints the bounds proved for every k below 2^50
"""
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

# name: (modulus, remainder, smallest k, step of the first descent)
CLASSES = {'mod4_1': (4, 1, 1, 3), 'mod32_11': (32, 11, 0, 8), 'mod32_23': (32, 23, 0, 8)}
LIMIT = 2 ** 50  # k stays below this; the largest number on any of the paths is 216k + 160, far inside 64 bits


def term(a, b):
    """The number a*k + b as a Plank expression."""
    return '(%d * k + %d)' % (a, b)


def contract(name, modulus, remainder, low, steps):
    """One class as a contract about k alone. The numbers on the path are written as a*k + b, and plank has to prove
    that each is one ordinary Collatz step after the last and that only the final one is below the start."""
    a, b = modulus, remainder
    start = term(a, b)
    claim = []
    for i in range(1, steps + 1):
        now = term(a, b)
        if b % 2:
            claim.append('2 * %s + 1 == %s' % (term(a // 2, b // 2), now))  # now is odd
            a, b = 3 * a, 3 * b + 1
            claim.append('%s == 3 * %s + 1' % (term(a, b), now))
        else:
            a, b = a // 2, b // 2
            claim.append('2 * %s == %s' % (term(a, b), now))  # now is even
        claim.append('%s - %s >= 0' % (term(a, b), start) if i < steps else '%s - %s >= 1' % (start, term(a, b)))
    return ['fn %s(k: int) -> bool' % name, '  requires { k >= %d }' % low, '  requires { k < %d }' % LIMIT,
            '  ensures { result }', '{', '  return %s' % ' and '.join(claim), '}', '']


def program(early=0):
    """The classes as one Plank file. early claims each descent that many steps too soon, which must fail."""
    out = []
    for name, (modulus, remainder, low, steps) in CLASSES.items():
        out += contract(name, modulus, remainder, low, steps - early)
    return '\n'.join(out + ['fn main() {', '  print(0)', '}', ''])


def proved(early=0):
    """The names of the classes plank proves for every k below LIMIT."""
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
