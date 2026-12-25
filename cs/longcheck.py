"""Count the 5-state halters past step 2000 directly, up to CAP, and compare them with halters-5.json.

    python3 longcheck.py CAP
    python3 longcheck.py 47176870    # every halter, and the totals

Below 47176870, which is BB(5), plainwalk.c does the count. It uses no deciders, and it says nothing about halters
past CAP. A higher CAP covers more and takes longer. At 47176870 longwalk.c does the count, with its own rules for
cutting runs that never halt. Neither program shares code with halters.c.
"""
import json
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
BB5 = 47176870  # proved, so no 5-state machine halts later


def compare(out, longs, cap):
    """Halting steps in (2000, cap] where the walk's output and the long halters give different machine counts."""
    walked, listed = {}, {}
    for f in map(str.split, out.splitlines()):
        if f[0] == 't' and int(f[1]) > 2000:
            walked[int(f[1])] = walked.get(int(f[1]), 0) + int(f[2])
    for step, _, weight in longs:
        if step <= cap:
            listed[step] = listed.get(step, 0) + weight
    return sorted(s for s in walked.keys() | listed.keys() if walked.get(s) != listed.get(s))


def main(cap):
    with open(os.path.join(HERE, 'halters-5.json')) as f:
        data = json.load(f)
    longs, full = data['long_halters'], cap == BB5
    walker = 'longwalk' if full else 'plainwalk'
    with tempfile.TemporaryDirectory() as d:
        exe = os.path.join(d, walker)
        subprocess.run(['cc', '-O2', '-o', exe, os.path.join(HERE, walker + '.c')], check=True)
        out = subprocess.run([exe, '5', str(cap)], capture_output=True, text=True, check=True).stdout
    bad = compare(out, longs, cap)
    inside = [w for s, _, w in longs if s <= cap]
    print('listed halters from step 2001 to %d: %d leaves, %d machines' % (cap, len(inside), sum(inside)))
    print('differs at steps %s' % bad if bad else '%s agrees at every step' % walker)
    if full:
        print('\n'.join(line for line in out.splitlines() if not line.startswith('t ')))
        wrong = [k for k in ('halters', 'stepsum') if '%s %d' % (k, data[k]) not in out.splitlines()]
        print('totals differ: %s' % ', '.join(wrong) if wrong else 'totals agree')
        bad = bad or wrong
    return 1 if bad else 0


if __name__ == '__main__':
    if len(sys.argv) != 2 or not 2000 < int(sys.argv[1]) <= BB5:
        sys.exit('usage: python3 longcheck.py CAP   (CAP from 2001 to %d)' % BB5)
    sys.exit(main(int(sys.argv[1])))
