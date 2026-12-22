#!/usr/bin/env python3
"""The same 256 syllogisms, decided by the medieval rule book instead of by worlds. Shares no code with syllogisms.py.

A term is "distributed" in a line when the line speaks about all of it: the subject of A and E, the predicate of E and O.

1. The middle term is distributed in at least one premise.
2. A term distributed in the conclusion is distributed in its premise.
3. The premises are not both negative.
4. The conclusion is negative exactly when one premise is.
5. (Only when a group may be empty.) Two universal premises do not give a particular conclusion.
"""

NEGATIVE = {'E', 'O'}
UNIVERSAL = {'A', 'E'}
SUBJECT_ALL = {'A', 'E'}
PREDICATE_ALL = {'E', 'O'}
# figure -> where the middle term sits: (in the major premise, in the minor premise), 's' subject or 'p' predicate
MIDDLE = {1: ('s', 'p'), 2: ('p', 'p'), 3: ('s', 's'), 4: ('p', 's')}


def spoken_of(kind, place):
    return kind in (SUBJECT_ALL if place == 's' else PREDICATE_ALL)


def other(place):
    return 'p' if place == 's' else 's'


def passes(form, empty_allowed):
    major, minor, concl, fig = form[0], form[1], form[2], int(form[4])
    mid_major, mid_minor = MIDDLE[fig]
    if not (spoken_of(major, mid_major) or spoken_of(minor, mid_minor)):
        return False
    if spoken_of(concl, 's') and not spoken_of(minor, other(mid_minor)):  # S: subject of the conclusion, the non-middle term of the minor
        return False
    if spoken_of(concl, 'p') and not spoken_of(major, other(mid_major)):  # P likewise, in the major
        return False
    negatives = (major in NEGATIVE) + (minor in NEGATIVE)
    if negatives == 2 or (concl in NEGATIVE) != (negatives == 1):
        return False
    if empty_allowed and major in UNIVERSAL and minor in UNIVERSAL and concl not in UNIVERSAL:
        return False
    return True


def valid(import_=False):
    forms = ['%s%s%s-%d' % (a, b, c, f) for f in (1, 2, 3, 4) for a in 'AEIO' for b in 'AEIO' for c in 'AEIO']
    return sorted(f for f in forms if passes(f, not import_))


if __name__ == '__main__':
    print(len(valid(False)), len(valid(True)))
