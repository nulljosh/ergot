# Ergot math

Python 3.9+, standard library only. `mathlab.py` is small SAT, `conjectures.py` is bounded Goldbach, Collatz and twin primes, `descent.py` is first descent and the residue tree. `proofs/` is Lean 4.35.0, no Mathlib. `plank_descent.py` restates its three first-descent bounds for `plank prove`, for k below 2^50 where Lean covers every k; that test is skipped without `plank` and `z3`. Math CI installs neither, so the philosophy CI job runs it too (`philosophy/tests/test_math_plank.py`); a change under `math/` alone does not start that job.

- Riemann track: `robin.py` (Robin's inequality), `superabundant.py` (Robin to 10^30 through superabundant numbers), `lagarias.py` (Lagarias's criterion), `zeta.py` (zeros of zeta on the critical line, Gram's law, Turing's method), `lehmer.py` (Lehmer pairs). Reference data (Odlyzko zeros1, OEIS b-files) is downloaded to the session scratchpad, not committed.
- `tiny.py` is pigeonhole DPLL node counts and prime gaps on disjoint windows.
- Test: `python3 -m unittest discover -s tests`. Studies: `python3 mathlab.py benchmark`, `python3 descent.py`, `python3 descent.py tree`. Proofs: `cd proofs && lake build` (Lean via `brew install elan-init`).
- State the domain, bound and rejection rule before computing. Read `docs/RESEARCH.md` before extending a study.
- Never overwrite a baseline to make a run pass. Finite checks are never universal claims. First descent is not termination.
- This lane also has its own `roadmap.md`.
