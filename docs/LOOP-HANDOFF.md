# Ergot loop handoff (2026-12-07, small hours)

## Every-field loop (2026-12-21, stopped; no loop is live on 2026-12-27)

Joshua's loop toward 3.0 and toward a theory that survives: Fieldbook's 92 fields, one question each (`ledger/fields.json`), and one guess at a time in `docs/research/THEORY.md`. On 2026-12-21 he said to keep going until there is a breakthrough and to strengthen the loop. The 3.0 list is in `roadmap.md` under "Toward 3.0".

Where it stands: test 1 is finished and inconclusive (4 for, 0 against, 2 unclear, 4 too small), and a later search showed its base rate was published in 2018. Test 2 ran on 2026-12-23 over all 315 files and is finished: the year unclear (0.915, 0.829 to 1.010), both wording comparisons for, so the guess stays a guess. Result in THEORY.md and `medicine/slips/result.json`; the harvest is in `~/.cache/ergot/slips` on the iMac and can be deleted once nobody wants to rerun it.

**Pick up here, in order.**

1. `./deploy.sh` (about 7 minutes), so the live page says what the ledger says about test 2.
2. Pick test 3 or an unstarted field, best first from the queue below.

**The theory cycle.** Every guess goes through these in order. Each step exists because skipping it cost a tick.

1. Search first, three ways: the idea, the method's own words, and the nearest named paper's citations. Test 1's base rate was already published and the first search missed it by searching only for the idea.
2. Say what would prove the guess wrong, with numbers, and what each outcome would be called.
3. Power check: count how much checkable material there is, looking only at counts and never at outcomes. Four of test 1's ten fields had too few pairs to test.
4. Commit the rules, tag the commit `predeclared/<name>`, push the tag. Only then fetch outcomes.
5. Run it. Never change the check, the bands, the order or the word lists mid-test. A rule found missing is added as a dated amendment that can only make the test harder to pass.
6. Read a seeded sample by hand, blind to the arm where there are arms.
7. Give the verdict by the rule, including "inconclusive". Write what was seen after the fact as a guess for the next test, never as a result.
8. `scripts/check.sh`, then push, wait for green, `./deploy.sh`, and check the live page says what the ledger says.

Between tests, one tick each: start an unstarted field from `ledger/fields.json` (30 of 92 have a first result, which meets the 3.0 list), with its rules written in the lane README before fetching.

**Queue, best first.**

1. Is the slip rate falling? Test 2 saw 3.70% in 2020 and 3.23% in 2025 after the fact. A test needs years outside 2020 to 2025 and a rule for the changing mix of journals.
2. A finer look at wording (test 2 can only rule out a change of about a third): the same comparison on full texts from the PMC open access set, where tables hold many more count and percentage pairs.
3. The trial against non-trial gap seen after test 1 (3.62% against 2.52%), tested inside the same journals so impact factor cannot explain it.
4. Plank as a second prover (it runs in CI since 2026-12-21): the Collatz step bounds and the percentage rounding rule (totals up to 100) are written. Rattle is untried.
5. The rest of the 3.0 list: the claims ledger (PR #59), and the Mac app listing all 92 fields.

**Needs Joshua.** The lab's strongest candidate is still the link between the triangular magnet count and Wendt's determinant. It waits on two paywalled papers (Blakeley and Millane 2006 is one) that someone with library access has to read. Three OEIS slots are free and need his sign-in.

"Breakthrough" keeps the discovery gate below. Nothing in this loop has passed it.

Restart prompt:

```text
/loop Ergot: refresh the landing page to match Joshua Tree and Plank, work towards the next major semver, and keep going until we have a breakthrough theory, incorporating all fields of study from Fieldbook
```

Outside the lab (2026-12-27): All 15 trial teams were written to on 2026-12-27 about a Standard Deviation label that should read Standard Error, as ClinicalTrials.gov advised on 2026-10-30. Rechecking against each paper first changed several drafts. Five bounced and were resent the same day to newer addresses; two out-of-office replies are due back in early January. Replies by 2026-12-28: NCT05998616 confirmed by the team, label being changed; NCT04016779 revised by the sponsor, waiting on PRS review; NCT02346136 passed on to colleagues. Next, look for replies and re-read the 15 records in January for corrected labels. The landing was rebuilt to Joshua Tree's layout with a film of the 2.4 app (9b2615f).

## App loop (2026-12-14, stopped)

### What the loop is

`/loop until a+ app.` worked the Mac, iPad and iPhone apps in `macos/`, driving the real app, clicking every control, checking VoiceOver, fixing the smallest thing that broke, rebuilding and grading again. Joshua asked to wind it down, so it is STOPPED. Nothing is running and no tick re-arms.

The terminal app (jmux) has no macOS Accessibility permission, so Mac QA ran inside a test window in the app. iPhone QA ran in the simulator. No background sleep or polling loops.

### Where things stand

- Commit 3a851c5 (pushed) fixed both known iPhone bugs, text size, 44-point buttons, iPad landscape and welcome VoiceOver, and the OEIS second-comment date. Mac suite: 22 tests, 0 failures, 2 skipped. The /Applications copy was rebuilt from 3a851c5.
- Grades: Mac A, iPad A, iPhone A-. None is A+.
- Open, all in roadmap.md and filed as issues: "Explain it simply" is too technical for a 12-year-old; 34 titles still end in an ellipsis; only the simulator has run the app, never a real iPhone; the app is ad-hoc signed and not on the App Store; the ergot site was not redeployed.
- OEIS: A332717, A399346 and A400776 were all approved by 2026-12-20. Nothing is waiting.

### Next, in order (only if Joshua restarts the loop)

1. Rewrite "Explain it simply" for a 12-year-old.
2. Fix the 34 ellipsis titles.
3. Run on a real iPhone, then sign and redeploy the site.

### Restart prompt

```text
/loop until a+ app.
```

## What a loop is

`/loop forever until we find a breakthrough discovery; don't tell me it's not possible.` Each tick is a bounded cycle: state one exact question, compute inside a fixed bound, check a second way, keep failures and baselines visible, separate what was observed from what was proved. Ticks re-arm themselves every 25 to 30 minutes and alternate CS and medicine unless another lane's ledger row is older. Long searches run as background shell jobs inside the session (never cron or daemons), each sized to finish in 15 to 20 minutes and flushing every result line; the next tick reads their output. Time a small sample first and assume the Mac is shared (load can sit near 90 from other sessions). Commits push automatically once tests are green. No paid models.

Joshua decides nothing mid-loop: make the call, act, report in one line. The exceptions are his: logins, passwords and 2FA. For a CAPTCHA, send him the image (and the audio version when the site has one) and type the code he replies with; never solve it.

## Tick protocol (every loop tick, in order)

0. Read any finished background job's output, and check `https://oeis.org/draft?user=Joshua%20Trommel`: OEIS allows three pending edits, so submit the next queued one the moment a slot opens (queue below).
1. Read `roadmap.md`. Rotate lanes in ledger order (math, cs, physics, chemistry, medicine, statistics, biology, then any queued field): take the lane whose last ledger row is oldest. Starting a queued field counts as that lane's tick.
2. Run the lane's tests before touching anything. A red baseline is the tick's only job.
3. Do one bounded study: an exact question, a fixed bound, a stop condition.
4. Check it a second way: an independent implementation, a numeric check of a symbolic result, or a primary source (OEIS, the paper, UniProt, ClinVar).
5. Search the literature before thinking it is new. A match means "reproduced", which is still a win and becomes a regression test.
6. Write the ledger row in `ledger/ledger.md` (claim, level, second check, literature, status). Mark the roadmap item done and add the one to three sharper questions the result raised to Frontier or the lane roadmap.
7. Commit and push only the lab's paths. Then re-arm.

**Discovery gate.** A row may say "candidate" only if it is reproducible from a committed command, passes a second check, and has no match after a real literature search. It may say "breakthrough" only after that, plus a written or machine-checked argument for anything universal, plus a written description someone outside the lab could check. Finite checks never become universal claims.

## Where things stand

Math: SAT checked 18,069 formulas; Goldbach and Collatz stopping cover 10,000; first descent covers starts 2 through 1,000,000 with two implementations agreeing (max 287 steps at 626,331). Written algebra covers 28 of 32 classes modulo 32; Lean 4.35.0 checks three of those lemmas (4k+1, 32k+11, 32k+23). Lean comes from `brew install elan-init`; `lake build` in `math/proofs` fetches the pinned toolchain. Sixteen tests.

Biology: the pinned HBB reference, 1,332 single-base substitutions, and 256 UniProt annotations reproduced (two outside a one-base explanation, three complex ones excluded). Hb Bristol explained with sources. Eleven tests.

Computer science: every 2-, 3- and 4-state machine and every 2-state 3-symbol machine is settled in Python. BB(2) = 6, BB(3) = 21 and BB(2,3) = 38 are proved in full in Lean (`FAR.bb2`, `FAR.bb3`, `FAR.bb23`), `Count2.lean` machine-checks A004147(2) and A386859(2) over all 20,736 two-state tables, and `Count3.lean` machine-checks A004147(3), A386859(3) and R(3) = 21 by a tree-counting theorem (`CountTree.lean`), in 182 pieces from `count_lean.py`. Axioms propext and Quot.sound only. `halters.c` counts every halting machine and sums the halting times. At 5 states it gives 26,751,695,615,616 halters, exactly A004147(5), and a sum of 64,068,865,333,248, a new fifth term for A386859 (published on OEIS 2026-11-12). The runtime spectrum is 1, 6, 21, 79, 1,207 for 1 to 5 states; `runtimes.py`, a plain walk sharing no code with halters.c, agrees through 4 states (published as A402754 on 2026-12-08). The runner-up 23,554,764 is Marxen and Buntrock's, not ours. `plainwalk.c`, a decider-free C walk, matches the 5-state count to step 2000 exactly (919 runtimes), and with A004147(5) that shows the 333 long halters are complete. `platypus.py` adds the ones each halter leaves: 74 is the smallest count no 5-state machine prints, and PP(n) (A399346, Placid Platypus) is known for n = 1 to 181, where OEIS has 37 (the 181-term b-file went with the 2026-11-26 proposal). Witnesses past 130 come from the sixth-state extender started from 5-state machines with 25 or more ones, from a random walk over 6-state machines (`walk.c`), and from `nbhd.c`, which tries every machine within two transition changes of a known witness; all land in `platypus-walk.txt` and every one is rerun by `platypus.sim`. Witnesses come in adjacent pairs, because a machine halts by writing one cell, so the way to close a hole is to seed `nbhd.c` from the machines printing the counts either side of it and ask for the hole alone: that is what gave 178. 182 is the first open n. `circular.c` extends A394183 (2-state machines on a circular tape) from 19 to 27 terms. `sortnet.py` reproduces optimal sorting networks to 7 inputs. Novelty report: `docs/reports/Ergot candidates novelty check.md`.

Medicine: 235,860 abstracts scanned for numbers that contradict themselves. On ClinicalTrials.gov (details in `medicine/docs/REGISTRY.md`): 328 baseline Totals are the plain average of unequal arms; 407 Total SDs cannot come from any arm sizes, and 71 of the too-wide ones fit once the arms are read as standard errors; 61 CIs in 52 trials have a sign slip the p-value confirms; 292 outcome intervals in 90 trials are labelled SD but fit standard errors (`registry-spread.json`, with a scale rule that drops mixed units); linked papers confirm it: 15 of the 16 that print the flagged values and name the spread say SE, and the 16th shows a wrong registry interval instead. One-sided P values posted without a label explain most interval-versus-P clashes. The Salk primary source (AJPH 1955, PMID 14361811) has no open copy. Raw downloads live in the session scratchpad: `analyses.py fetch` and `fetch-arms`, `registry.py fetch`.

Medicine, 2026-10-28 afternoon: three more registry-wide checks over all 80,750 studies with results, each a counting rule the data cannot break. Adverse events (`ae.py`): 28 serious totals in 26 trials exceed the sum of their terms, 6 group counts in 3 trials exceed those at risk. Outcomes (`outcomes.py`): 274 participant counts in 79 trials exceed the number analysed, 62 percentages in 11 trials pass 100. Participant flow (`flow.py`): conserved everywhere except 11 cells in 4 trials. The registry enforces the per-cell rules on entry, not the group sums.

Astronomy (`astronomy/`, new): Kepler's third law holds over 5,609 archive planets (median ratio 1.000, IQR 0.014 dex); 55 miss by 2x, 16 because a = (a/R*) R* (XO-6 b traced to its paper), KOI-2513.01's default is its paper's weak grazing fit (a = 0.5 +0.2 -0.4 au, so the law's 0.135 fits inside). M sin i exceeds M for 99 of 440 composite rows (`docs/KEPLER.md`).

Information engineering (`information/`, new): A(n, d) reproduced to n = 7 by exhaustive clique search; A(8,3) = 20 is slow in Python, a C search is next.

Earth science (`earth/`, new): Gutenberg-Richter b = 1.03 +- 0.02 (Mw, above 5.5) on USGS 2020 to 2025; the catalog has no self-contradicting rows on the fields checked.

Physics: the triangular closed form and 2n + 1 bound are not in OEIS or the arXiv sources read on 2026-10-27; three papers that could settle novelty block scripts (see roadmap). Krawczyk citation fixed.

Both sites now deploy as one from `./deploy.sh` (last deploy 2026-10-30, after the labs link fix).

PP hunt, 2026-10-29 small hours: PP(n) now runs unbroken to 181 and 182 is the first open n, with 221, 222, 227, 228, 231, 232, 246 to 248 and 251 behind it. What works is the straddle search, not more compute: witnesses come in adjacent pairs because a machine halts by writing one cell, so collect the machines printing the two counts either side of a hole and run `nbhd.c` depth 2 from them with the hole as the only window. That gave 178 in ten hits after million-step probes and general depth-2 sweeps had all come back empty. Two cheaper tricks come first: keep every machine a sweep prints rather than one per ones count (the discards are the best seeds, and one depth-1 pass over 4,339 of them gave 188 plus 23 more), and rewrite the halting write on machines already in hand, which costs one simulation each. The step cap matters least; past 200,000 it stopped paying. 182 is hard because its straddle set is only 10 machines against 178's 52, and that set is closed: depth 1 over all 22,258 pool machines and depth 2 over all 146 witnesses both return the same 10. Depth 3 on those 10 (`scratchpad/pp177/e3.sh K`, about 12 minutes a seed) is the last unexplored space near it. Sweeps must pipe through `awk '!seen[$2]++'`: an unfiltered one wrote 350,000 lines and filled the disk, killing four jobs at once.

Repo links: after the labs split (2026-10-29) every link in the repo points at github.com/nulljosh/ergot, fixed 2026-10-30 across the landing, proofs, OEIS drafts, Mac app, `ledger/discoveries.json` and the Evidna page.

Mac app (`macos/`): reads `ledger/discoveries.json` and checks OEIS and ClinicalTrials.gov live; installed at ~/Applications/Ergot.app. Add a row to `ledger/discoveries.json` for each new or reported result.

Outside the lab: two reports went to the NLM help desk on 2026-10-28, SD-as-SE (`medicine/docs/SDSE-NOTE.md`) and sign slips (`medicine/docs/SIGN-NOTE.md`). OEIS drafts are checked with curl on the public page https://oeis.org/draft?user=Joshua%20Trommel, so Joshua's Safari tabs stay his; open a new tab only to edit. A386859 (a(5)) and A394183 (to 27 terms) were published on 2026-11-12. A399346 (b-file to n = 181, fixed 2026-11-26) and A332718 (34 terms, 2026-11-26) are proposed. A402754 (distinct running times of halting machines: 1, 6, 21, 79, 1207) had its arXiv link fixed on 2026-11-29 per Michel Marcus, a note went on its Discussion, and it was proposed again as rev 5. On 2026-12-07 A332718 got the EXTENSIONS line Jason Yuen asked for and was proposed again as rev 10, then published the same day. A399346 had its comment cut to one line per Sean A. Irvine and is proposed as rev 44. It waits on OEIS editors. A402754 was published by Sean A. Irvine on 2026-12-08 (rev #9), so two slots are open. Queued for it: the A332717 b-file (same upload route as the A399346 one, a File set on the edit page's upload input), then the triangular antiferromagnet sequence.

## Riemann track (2026-12-10)

Joshua's current loop works the Riemann track in `math/roadmap.md` in order toward the next major version; the track closed and v2.0.0 shipped on 2026-12-10. Restart prompt: `/loop ergot Riemann track toward next major semver: take the next unchecked item in math/roadmap.md "Riemann track", research the source, implement, verify against published data, commit+push. Machine safety: run compute with nice -n 20, one job at a time, no Godot/Chrome/mongod launches, check memory_pressure before each run, stop at usage brake.` The Mac froze twice on 2026-12-10, both times from Godot off-screen rendering in another session plus Chrome and mongod, not from ergot; compute still runs niced and alone. Robin's inequality and Lagarias's criterion are done to 10^7 (both reproduced, ledger rows 2026-12-10). The first 1,000 zeta zeros match Odlyzko's table and the 42 Gram's-law failures match A114856 (`math/zeta.py`). The first 10,000 zeros also match (824 Gram failures = A114856), Lehmer's pair at t = 7005 included. `zeta.py` searches dips in |Z| for pairs inside one grid step; on the fixed uniform grid it finds none (an early run's three "hidden pairs" were a grid bug, corrected in the ledger). Results go to `math/benchmarks/zeta-K.json`; without an Odlyzko file they go to `zeta-K-unchecked.json` and never overwrite a baseline. Turing's method (Brent 1979, Theorem 3.2) now makes both counts exact: N(g_9999 = 9878.1) = 10,000, all on the line, and every sign used clears a worst-case float error bound (`z_error_bound`, 3,860x margin; assumes libm within 2 ulp). Robin's inequality now holds to 10^30 through the 191 superabundant numbers (`superabundant.py`, A004394 matches). Lehmer pairs (`lehmer.py`): 29 among the first 649 zeros, Stopple's count, and 541 among the first 10,000. The Riemann track is closed and tagged v2.0.0; next is the P vs NP track in `math/roadmap.md` (item 1, smallest circuits, is done). These checks reproduce published work; a discovery is more likely from PP(182) or new OEIS terms. The landing was restyled after Joshua Tree on 2026-12-10 and pushed; `./deploy.sh` is blocked in auto mode, so Joshua runs it.

## Restart prompts

Math lane:

```text
Continue Ergot's math lane. Read CLAUDE.md, math/CLAUDE.md, math/WHITEPAPER.md, math/docs/RESEARCH.md, math/proofs/README.md and roadmap.md. In math/, run the Python tests, python3 mathlab.py benchmark, python3 descent.py and lake build in proofs/. Derive forced affine prefixes for remainders 7, 15, 27 and 31 modulo 32 when split modulo 64, before any numerical comparison. Keep the bound at one million. Preserve parity branches, failures and the frozen baseline. Report proof status and measured results separately. No paid models, background jobs or universal claims from finite checks. Stop when the cycle ends.
```

Biology lane:

```text
Continue Ergot's biology lane. Read CLAUDE.md, biology/CLAUDE.md, biology/WHITEPAPER.md and biology/benchmarks/README.md. In biology/, run uv run evidna.py benchmark and inspect regressions before changing anything. Then take the next open item in roadmap.md in one small, tested change: first the held-out hypothesis-quality benchmark with predeclared scoring, then a second public gene with independently specified expected cases. Update the whitepaper and landing findings only with measured evidence. Keep evidence provenance separate from sequence correctness. No Claude calls, background jobs or instrument code. Stop when useful work is done and report results and remaining limits.
```

CS lane:

```text
Continue Ergot's CS lane. Read CLAUDE.md, cs/CLAUDE.md, cs/README.md and ledger/ledger.md. In cs/, run python3 -m unittest discover -s tests. Next: PP(177) onward: the extender from 5-state machines with fewer than 25 ones, then the walk aimed at the first gap; or prove the mirror and state-swap weights sound in CountTree.lean so the 4-state counts come within reach. Every claim names its level. No universal claims from finite checks. Stop when the cycle ends.
```

Medicine lane:

```text
Continue Ergot's medicine lane. Read CLAUDE.md, medicine/CLAUDE.md, medicine/README.md and ledger/ledger.md. Run python3 -m unittest discover -s tests. Next: read a seeded sample of the 61 sign slips against their papers, then the unread "mean outside range" and over-cap age flags. A mismatch with a paper is an open note until the full text is read. NCBI calls use tool=ergot only. Stop when the cycle ends.
```

Cross-lab (use when both lanes are quiet):

```text
Continue Ergot across every lane. Read CLAUDE.md and roadmap.md. Build the claims ledger: a claims.json in each lane with claim, exact domain, bound, level (observed, written, machine-checked, literature) and source, then make each landing page render its claims from it. Add the Fieldbook links. Run every lane's tests and ./deploy.sh's checks, but do not deploy without Joshua's yes. Stop at the end of the cycle.
```

## OEIS loop (2026-12-07)

A separate loop works Joshua's OEIS submissions, hourly when it runs. It was stopped on 2026-12-07 with nothing left to answer; restart it when an editor writes. It is not the research loop above. It handles OEIS mail only: never touch, file or archive any other mail. State lives in `ledger/ledger.md` and `roadmap.md`. A332718 got the EXTENSIONS line an editor asked for and was proposed again (rev 10). A399346 (rev 41) and A402754 (rev 8) are proposed too, so all three slots are full and nothing new is submitted until one clears. 
Next, in order:

1. Done 2026-12-13: `cs/b332717.txt` is on A332717; published on OEIS 2026-12-27 (mail). All 195 terms matched a fresh run on 2026-12-07, and a second program matched rows 1 to 24.
2. Done 2026-12-13: the triangular antiferromagnet sequence is A400776; published on OEIS 2026-12-27 (mail). All 3 slots are in use (with A399346).
3. PP(182) needs a new lever. First run `nbhd.c` with STARTS 6, which also begins each known machine in its other five states (command in `cs/docs/SEQUENCES.md`). Depth 3 on its 10 straddle seeds (about 12 minutes a seed) is the last unexplored space near it.

Restart prompt:

```text
/loop 1h /oeis check macOS Mail for OEIS emails only and work them, no other mail
```
