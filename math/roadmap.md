# Research queue

> Priority tier 5 (2026-10-17): exploratory, this year. Order: live blockers, ship pushes, active features, portfolio, exploratory. See ~/Documents/Code/LOOP-HANDOFF.md.

- [ ] Check tiny pigeonhole formulas and DPLL node counts.
- [ ] Measure prime gaps on disjoint intervals with checked endpoints.
- [ ] Review a specific complexity technique against its computation model and barriers.

Raise one study's scope at a time.

## Riemann track (started 2026-12-10)

Finite checks of statements equivalent to RH, each reproduced against a published source first. None of them can prove RH; they can only fail to find a counterexample.

- [x] Robin's inequality, every n to 10^7 (`robin.py`): holds past 5040, 27 exceptions = A067698, closest 10080 at 0.98582.
- [x] Lagarias, every n to 10^7 (`lagarias.py`): holds, all 20,000 A057641 b-file terms match, tightest n = 12 at 0.98864.
- [x] Robin past 10^7 through superabundant numbers (`superabundant.py 1e30`, 2 s): all 191 superabundant numbers to 10^30 match A004394, and the 172 past 5040 satisfy Robin's inequality in 60-digit decimal, so by Akbary and Friggstad (Th. 3, read via Nazardonyavi and Yakubovich, arXiv:1211.2147) every n in (5040, 10^30] does. Closest past 55440: 3.5e28 at 0.97903.
- [x] Zeta zeros, first 1,000 (`zeta.py`): all match Odlyzko to 5e-10; 42 Gram's-law failures = A114856.
- [x] 10,000 zeros (`zeta.py 10000 zeros1 b114856.txt`, 419 s): all match Odlyzko to 3e-9, 824 Gram failures = A114856. Lehmer's pair 6709/6710 (0.042 of the mean spacing) is caught by ordinary sign changes on the 12-per-Gram grid; the dip search found no hidden pair. (A first run reported three hidden pairs; that came from a grid bug, fixed the same day.)
- [x] Turing's method (Brent 1979, Theorem 3.2, read from the scanned paper): Rosser's rule on the Gram blocks just past the range bounds N(g_m) above, the sign changes bound it below, so the 1,000- and 10,000-zero counts are exact and every zero there is on the line and simple.
- [x] Bounded error for Z (`z_error_bound`): a worst-case forward error analysis (main sum, summation, Euler-Maclaurin remainder by Rubinstein's bound, tail, theta rotation), assuming libm is within 2 ulp. Every sign the counts rest on clears it: by 2.6e5x at 1,000 zeros and 3.9e3x at 10,000 (bound 1.8e-8 at t = 9878). True interval arithmetic would drop the libm assumption.
- [x] Lehmer pairs (`lehmer.py`, Csordas-Smith-Varga definition): 29 among the first 649 zeros, exactly Stopple's count (arXiv:1508.05870), confirmed by an unfiltered brute force; 541 among the first 10,000 with none undecided, tightest Lehmer's own pair 6709/6710 (Delta^2 G = 0.0069), then 4765/4766 (0.0087).

## P vs NP track (added 2026-12-10)

P vs NP asks whether every problem whose answer is quick to check is also quick to solve. Like the Riemann track, this only reproduces finite, published facts; none of it can settle the question, and the barriers (relativization, natural proofs, algebrization) say which kinds of argument cannot.

- [x] Smallest circuits (`circuits.py 4 6`, 20 s): all 65,536 four-input functions have cost 0..7 in counts 10, 60, 456, 2474, 10624, 24184, 25008, 2720 (222 classes: 2, 2, 5, 20, 34, 75, 72, 12), Knuth's TAOCP 4A 7.1.2 numbers; the book page itself is not yet checked. Not in OEIS: a submission candidate.
- [ ] Shannon's counting argument made exact for n <= 4: how many n-input functions need more than k gates.
- [ ] Pigeonhole formulas: DPLL and resolution node counts for PHP(n+1, n), showing the exponential growth Haken proved (1985).
- [ ] Random 3-SAT: satisfiable fraction and DPLL cost against clause ratio for small n, reproducing the threshold near 4.27.
- [ ] Parity formula size for small n against Khrapchenko's n^2 lower bound.

## Living literature queue

Last reviewed: October 14, 2026. Update this file after each completed study or source review, not with background automation.

- [x] Reproduce one tiny congruence-class example (2026-12-22): every start 3k+2 is reached from the smaller start 2k+1, so a search can skip it. Written proof in `docs/RESEARCH.md`, finite check in `tests/test_descent.py`.
- [x] Read Barina's 2025 verification methods and check that example against the paper's own text (2026-12-23): it is his equation (5), and `skipped_residues` gives every row of his Table 1.
- [ ] Review the 2025 paradoxical-Collatz preprint, pin its map convention and select one reproducible statement.
- [ ] Read the 2025 missing-string/algebrization preprint after the basic complexity barriers.
- [ ] Recheck primary sources for later progress before promoting any literature lead.

Recent papers are leads, not assumed solutions. Keep a precise source and status with every added item.

## Next after the first-descent run

Current evidence: starts 2 through 1,000,000 all descended within 1,000 ordinary steps. The maximum was 287 steps at 626,331. No universal claim follows.

## Cycle 2 completed

Modulo 8 and 16 summaries preserve all earlier aggregate results. Elementary first-descent proofs cover even starts, 4k+1 for k >= 1, and 16k+3 for k >= 0. Remaining remainders modulo 16: 7, 11 and 15. This is known algebra reproduced in the notebook, not a new Collatz result.

Do not infer termination for an initial class merely because its first descent is proved: its smaller endpoint may belong to an uncovered class.

## Next after cycle 3

Modulo-32 splits and the first small Lean proof are complete. Written first-descent arguments cover 28 of 32 residue classes; Lean checks the 4k+1 three-step lemma and the 32k+11 and 32k+23 eight-step lemmas. Remaining classes: 7, 15, 27 and 31. Keep the bound fixed.

- [x] Formalize the two exact eight-step lemmas, 32k+11 and 32k+23, in Lean using the ordinary map and all earlier steps (2026-10-26, only propext and Quot.sound).
- [ ] Formalize the remaining written first-descent arguments (even starts, 16k+3, and the others) in Lean, one at a time.
- [x] Derive forced prefixes for the four remaining groups modulo 64 (2026-10-26, symbolic). Result: none of the eight classes (7, 39, 15, 47, 27, 59, 31, 63) resolves. Each runs 10 to 12 forced steps, then reaches coefficient 81, 243 or 729 with parity depending on k, still above the start. Observation from algebra, not a Collatz result.
- [x] Automate the split (`python3 descent.py tree`, 2026-10-26). Open classes mod 2^m for m = 1..20 match OEIS A076227 term for term (27,328 open at 2^20). Known sequence reproduced; it is now a regression test.
- [ ] Push the tree to m = 24 and compare with A076227's later terms. Memory and runtime stay bounded; stop if a level takes over a minute.
- [ ] Tabulate closed classes by descent step per level and search OEIS for that triangle before calling it new.
- [x] Ask a sharper question of the open set: which open residues mod 2^20 have the longest forced prefixes, and do they share a pattern in binary? (2026-12-22, written argument in `docs/RESEARCH.md`, check in `tests/test_descent.py`.) Only 2^20 - 1, twenty ones, reaches 40 steps. The 18 classes at 39 steps each end in a run of 2 to 19 ones and then a zero. Known algebra, not a new result.
- [ ] Keep proof-assistant status separate from bounded software checks and written algebra in every public claim.
