#!/usr/bin/env python3
"""Which of the 256 classical syllogisms are valid, decided by trying every possible world.

A syllogism has two premises and a conclusion about three groups: S, M and P. Each line is one of four kinds:
A "all X are Y", E "no X are Y", I "some X are Y", O "some X are not Y". The figure says which way round the
premises put M. That gives 4 x 4 x 4 x 4 = 256 forms.

Three groups cut the world into 8 regions (in S or not, in M or not, in P or not). All that matters is which
regions have anything in them, so there are 2^8 = 256 worlds. A form is valid when no world makes both premises
true and the conclusion false.

    python3 syllogisms.py          print both counts and the valid forms
"""
from itertools import product

KINDS = 'AEIO'
S, M, P = 0, 1, 2
# figure -> (major premise terms, minor premise terms); the conclusion is always S-P
FIGURES = {1: ((M, P), (S, M)), 2: ((P, M), (S, M)), 3: ((M, P), (M, S)), 4: ((P, M), (M, S))}
REGIONS = list(product((False, True), repeat=3))  # (in S, in M, in P)


def holds(kind, x, y, world):
    """Is "kind X Y" true in a world, given as the set of regions that are not empty?"""
    both = any(r[x] and r[y] for r in world)
    x_only = any(r[x] and not r[y] for r in world)
    return {'A': not x_only, 'E': not both, 'I': both, 'O': x_only}[kind]


def worlds(import_):
    """Every world. With import_, only worlds where S, M and P each have at least one member."""
    for bits in product((False, True), repeat=8):
        world = [r for r, on in zip(REGIONS, bits) if on]
        if import_ and not all(any(r[t] for r in world) for t in (S, M, P)):
            continue
        yield world


def valid(import_=False):
    """The valid forms as strings like 'AAA-1', by brute force over worlds."""
    ws = list(worlds(import_))
    out = []
    for fig, (major, minor) in FIGURES.items():
        for a, b, c in product(KINDS, repeat=3):
            if not any(holds(a, *major, w) and holds(b, *minor, w) and not holds(c, S, P, w) for w in ws):
                out.append('%s%s%s-%d' % (a, b, c, fig))
    return sorted(out)


if __name__ == '__main__':
    modern, classic = valid(False), valid(True)
    print('forms: 256')
    print('valid when a group may be empty: %d' % len(modern))
    print(' '.join(modern))
    print('valid when every group has a member: %d' % len(classic))
    print(' '.join(f for f in classic if f not in modern))
