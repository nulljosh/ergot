# Ergot computer science

Python 3.9+, standard library only. `busy.py` enumerates 2-symbol Turing machines as a tree, growing only transitions a run actually reaches.

- `halters.c` (C, needs `cc` with `__int128`) counts halting machines and sums their halting times; `halters-5.json` is the 5-state result, curated, never overwrite it with raw output.
- `longcheck.py CAP` checks the recorded 5-state halters from step 2001 to CAP against `plainwalk.c`, which uses no deciders. Halters past CAP stay unchecked. It is slow: the walk to 2000 alone took 14 minutes. `longcheck.py 47176870` checks all of them and the totals against `longwalk.c`, which has its own rules for runs that never halt and shares no code with `halters.c`. The full run took 4 hours 14 minutes on a GitHub machine on 2026-12-26 (`cs-long.yml`) and agreed at every step.
- Test: `python3 -m unittest discover -s tests` (n up to 3, under a second; the halters tests take about 15 seconds). Study: `python3 busy.py 4` (about 25 seconds; no holdouts remain at 4 states).
- A machine still running at the step cap is a holdout, not a proof of non-halting. Max steps are "within the cap" until every holdout is decided.
