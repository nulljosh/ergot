"""Count the 5-state halters past step 2000 directly, up to CAP, and compare them with halters-5.json.

    python3 longcheck.py CAP

plainwalk.c uses no deciders and shares no code with halters.c, so this is an independent count of every halter
from step 2001 to CAP. It says nothing about halters past CAP. A higher CAP covers more and takes longer.
"""
import json
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))


def compare(out, longs, cap):
    """Halting steps in (2000, cap] where plainwalk's output and the long halters give different machine counts."""
    walked = {int(f[1]): int(f[2]) for f in map(str.split, out.splitlines()) if f[0] == 't' and int(f[1]) > 2000}
    listed = {}
    for step, _, weight in longs:
        if step <= cap:
            listed[step] = listed.get(step, 0) + weight
    return sorted(s for s in walked.keys() | listed.keys() if walked.get(s) != listed.get(s))


def main(cap):
    with open(os.path.join(HERE, 'halters-5.json')) as f:
        longs = json.load(f)['long_halters']
    with tempfile.TemporaryDirectory() as d:
        exe = os.path.join(d, 'plainwalk')
        subprocess.run(['cc', '-O2', '-o', exe, os.path.join(HERE, 'plainwalk.c')], check=True)
        out = subprocess.run([exe, '5', str(cap)], capture_output=True, text=True, check=True).stdout
    bad = compare(out, longs, cap)
    inside = [w for s, _, w in longs if s <= cap]
    print('listed halters from step 2001 to %d: %d leaves, %d machines' % (cap, len(inside), sum(inside)))
    print('differs at steps %s' % bad if bad else 'plainwalk agrees at every step')
    return 1 if bad else 0


if __name__ == '__main__':
    if len(sys.argv) != 2 or int(sys.argv[1]) <= 2000:
        sys.exit('usage: python3 longcheck.py CAP   (CAP above 2000)')
    sys.exit(main(int(sys.argv[1])))
