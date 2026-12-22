"""A third way to decide the 256 syllogisms: write each one as a Plank contract and let `plank prove` (Z3) look
for a world that breaks it. Shares no code with syllogisms.py or rules.py. Needs `plank` 40 or newer and `z3`.

    python3 solver.py            prints the forms proved for every world, with and without members
"""
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

# Seven regions of three circles, named by the circles they lie in. The outside does not matter.
REGIONS = ('s', 'sm', 'sp', 'smp', 'm', 'mp', 'p')
TERMS = {1: ('mp', 'sm'), 2: ('pm', 'sm'), 3: ('mp', 'ms'), 4: ('pm', 'ms')}  # subject then predicate, major then minor


def inside(x, y, keep):
    """The regions in circle x that are in y (keep) or outside y (not keep)."""
    return [r for r in REGIONS if x in r and (y in r) == keep]


def says(kind, x, y):
    """One statement as a Plank bool expression."""
    if kind == 'A':
        return ' and '.join('not ' + r for r in inside(x, y, False))
    if kind == 'E':
        return ' and '.join('not ' + r for r in inside(x, y, True))
    return '(' + ' or '.join(inside(x, y, kind == 'I')) + ')'


def program(members):
    """All 256 forms as one Plank file. members adds: every circle has someone in it."""
    args = ', '.join(r + ': bool' for r in REGIONS)
    out = []
    for figure, (major, minor) in TERMS.items():
        for a in 'AEIO':
            for b in 'AEIO':
                for c in 'AEIO':
                    out.append('fn %s%s%s_%d(%s) -> bool' % (a, b, c, figure, args))
                    out.append('  requires { %s }' % says(a, *major))
                    out.append('  requires { %s }' % says(b, *minor))
                    if members:
                        out += ['  requires { %s }' % ' or '.join(r for r in REGIONS if t in r) for t in 'smp']
                    out += ['  ensures { result }', '{', '  return %s' % says(c, 's', 'p'), '}', '']
    return '\n'.join(out + ['fn main() {', '  print(0)', '}', ''])


def proved(members=False):
    """The forms plank proves for every world, as names like AAA-1."""
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder) / 'forms.pk'
        path.write_text(program(members))
        lines = subprocess.run(['plank', 'prove', str(path)], capture_output=True, text=True).stdout.splitlines()
    ok = [line.split()[1].rstrip(':') for line in lines if line.startswith('ok ')]
    failed = [line.split()[1] for line in lines if line.startswith('FAIL ')]
    if len(ok) + len(failed) != 256:
        raise RuntimeError('plank answered for %d forms, not 256' % (len(ok) + len(failed)))
    return sorted(name.replace('_', '-') for name in ok)


if __name__ == '__main__':
    if not shutil.which('plank'):
        sys.exit('plank is not installed')
    for members in (False, True):
        forms = proved(members)
        print(len(forms), 'with members' if members else 'in every world', ' '.join(forms))
