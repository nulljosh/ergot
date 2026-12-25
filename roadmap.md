# Ergot roadmap

> Priority tier 5: exploratory. Each lane keeps its own queue in `math/roadmap.md` and `biology/roadmap.md`; this file is the order across every lane. Raise one study's scope at a time.

## Next steps, in order

1. **OEIS: all three approved** (A399346 on 2026-12-14, A332717 and A400776 on 2026-12-20). Three slots are free. Next submission candidates: the 4-input circuit counts (`math/circuits.py`), then the 3x3 and 4x4 Ising rows.
2. **Send the 15 trial notes.** ClinicalTrials.gov said to write to each trial's own contact. Draft them from `medicine/docs/SDSE-NOTE.md`; Joshua sends.
3. **Write one result up for outside readers.** The best candidate is the 5-state running times (A402754), as a short arXiv note with the code and both counts.
4. **Get the app to TestFlight** under the new name and icon.
5. **Fold Evidna into Ergot.** The biology page still has its own name, fonts and logo. Put it and the math page on the shared design system.
6. **One claims ledger for the landing pages**, so no page can say more than the ledger holds.

## Toward 3.0

3.0 is "every field": Ergot covers Fieldbook's 92 fields, not 11 lanes. It ships when all of these hold.

- [x] Test 2 of the guess, tagged `predeclared/test-2`: does the slip rate move with the year or with AI wording? Ran 2026-12-23: two for, one unclear, so it stays a guess. Rules and result in THEORY.md, code in `medicine/slips.py`.
- [ ] The Mac app lists the 92 fields and their questions.
- [x] A second prover beside Lean: Plank contracts checked by `plank prove` (Z3), for claims about whole numbers and true or false. First use 2026-12-21: the 256 syllogisms (`philosophy/solver.py`). It runs in CI too. The Collatz step bounds are written for k below 2^50 (`math/plank_descent.py`) and tested under Plank by the philosophy CI job, which does not start on a change under `math/` alone. The percentage rounding rule is written for totals up to 100 (`medicine/plank_percent.py`) and runs in the same job, which does not start on a change under `medicine/` alone either.

## Now

- [x] **Biology:** review `benchmarks/latest.json` and the two annotations no one-base change explains (Hb Edmonton and Hb Bristol). Written up in `biology/WHITEPAPER.md`.
- [ ] **Biology:** read the original Hb Bristol paper (Rees and colleagues, Blood 1996, PMID 8704193) in full and check the whitepaper's account against it.

## Next

- [x] **Biology:** the held-out set has only four negatives. The second source of benign labels was declared before fetching (`benign_frequency_set` in `biology/benchmarks/heldout-spec.json`), and the gnomAD data is now pinned (`biology/data/gnomad-hbb.json`, 868 rows, 2026-12-23). The declared transcript and the BA1 threshold were checked against gnomAD's own schema and Richards et al. (PMC4544753). Only one variant clears 5 percent, the synonymous c.9T>C, which v0 calls benign: specificity 1 of 1. A set of one measures nothing, so HBB specificity is still open; a gene with commoner variants would be the way to show it.
- [x] **Biology:** predictor v1 from structure facts with sources, scored next to v0 on the same split. Both citations were checked against PubMed on 2026-12-23 (Fermi 1984 matches exactly; PubMed and Crossref differ on the last page of Perutz 1970, noted in the facts file). On the same held-out records v1 scores 0.75 balanced accuracy against v0's 0.67, both baselines 0.50.
- [x] **Biology:** add a second public gene, but only with expected cases someone else specified. Insulin (INS, NM_000207.3) is pinned (`biology/data/ins.gb`, `biology/data/clinvar-ins.json`, 255 records, 2026-12-23) and checked by `biology/genes.py`: 117 stated protein changes, no disagreements, with a test in `tests/test_genes.py`. ClinVar set every expected answer.

Fieldbook entries for the studies:

- Math, Collatz residue tree (`math/descent.py`): [Differential equations and dynamics](https://fieldbook.jaybulb.com/#differential-equations-and-dynamics)
- Math, Robin's inequality (`math/robin.py`): [Arithmetic and number theory](https://fieldbook.jaybulb.com/#arithmetic-and-number-theory)
- Biology, HBB substitutions and held-out benchmark (`biology/`): [Genetics](https://fieldbook.jaybulb.com/#genetics)
- Biology, beta-globin substitutions (`biology/`): [Molecular biology](https://fieldbook.jaybulb.com/#molecular-biology)

## Later

- [x] **Math:** read Barina's 2025 verification methods and check the tiny congruence-class example (3k+2) against the paper (2026-12-23). It is his equation (5), and all six rows of his Table 1 come out the same (`math/docs/RESEARCH.md`).
- [ ] **Biology:** test the workbench on Safari, Android hardware and a screen reader. `biology/tests/test_page.py` checks the page's source for names, headings, contrast and phone zoom. Still open: trying it by hand on each.
- [ ] **Biology:** a human-reviewed experiment record (controls, units, outcomes, provenance). The blank template is `biology/examples/experiment-record.json` and a filled record for the committed HBB mass and charge study is `biology/examples/experiment-record-hbb-study.json`. Both set simulated commands only, record no physical authorization and name no lab partner. No instrument code. Left open until the repository owner signs off the filled record.

## Discovery ledger

One row per result, in [ledger/ledger.md](ledger/ledger.md).

## Fields

Every STEM field is welcome. A field gets a folder only when a tick starts its first study, and its first study must reproduce something published before it aims at anything new.

| Field | Status | First study (reproduce first) | Check against |
|---|---|---|---|
| Math | live (`math/`) | Collatz residue tree, Lean first-descent lemmas, Riemann track (Robin, Lagarias, zeta zeros) | OEIS A076227, A067698, A057641, A114856, Odlyzko |
| Computer science | live (`cs/`) | Busy Beaver through 4 states | Rado, Brady, bbchallenge |
| Biology | live (`biology/`) | HBB substitutions, held-out ClinVar benchmark | UniProt, ClinVar |
| Physics | live (`physics/`) | Exact 2D Ising partition function on small periodic lattices | known exact values, Onsager limit |
| Chemistry | live (`chemistry/`) | Count alkane structural isomers C1 to C20 by tree enumeration | OEIS A000602 |
| Information engineering | live (`information/`) | Largest binary codes A(n, d) for small n by exhaustive search | published code tables |
| Astronomy | live (`astronomy/`) | Kepler's third law across the NASA Exoplanet Archive, with the scatter reported | the archive itself |
| Earth science | live (`earth/`) | Gutenberg-Richter b-value on the USGS earthquake catalog, then entries that contradict themselves (magnitude, depth, location) | the USGS ComCat feed |
| Ecology | queued | Species-area and abundance laws on GBIF occurrence counts, then records that contradict their own coordinates or dates | GBIF itself |
| Cancer research | queued | Fit the rise of cancer death rates with age as a power law (the multistage model), then list the sites that do not follow it | Armitage and Doll, British Journal of Cancer 1954 |
| Statistics | live (`statistics/`) | Reproduce the birthday-problem and coupon-collector exact values by computation | closed forms |
| AI | live (`ai/`) | Reproduce a published benchmark number from the paper's own released predictions, then rows that contradict themselves (a score that cannot follow from its own counts, a test item in the training split) | the papers' and leaderboards' own released files |
| Medicine | live (`medicine/`) | Recompute the headline effect and its confidence interval from the published counts of landmark trials (ISIS-2 aspirin, the 1954 Salk polio trial) | the papers' own tables |
| Philosophy | live (`philosophy/`) | Which of the 256 classical syllogisms are valid, by exhaustive search over worlds | the 24 named forms of the textbooks |

## Frontier

Each tick adds the sharpest next question its result raised. Prune anything that stays untouched for ten ticks.

- [ ] **Math:** binary patterns in the longest-surviving residues mod 2^20.
- [ ] **CS:** PP(182) and on: the first open n, with 221, 222, 227, 228, 231, 232 and 246 to 251 behind it. Known through 181, with 188 closed. The straddle search (witnesses come in adjacent pairs, so run `nbhd.c` depth 2 from the machines printing the two counts either side of a hole) closed 177, 178 and 188, but it closes no remaining hole below 260, so 182 needs a different lever. A lower bound of 7 needs the 6-state halters, out of reach.
- [x] **CS:** sorting networks at n = 8 (19), then 9 (25), with permutation symmetry and subsumption pruning (`cs/sortbound.cpp`, 2026-12-23; a path bound does most of the work).
- [ ] **CS:** machine-check R(4) = 79 and A004147(4) in Lean. BB(4) = 107 is not yet proved in Lean here, and the 4-state tree is far larger. The symmetry weights are written in `cs/proofs/FarCerts/Symmetry.lean`, and `first_rule4` there cuts the count to two first rules. `tree4` in `cs/proofs/FarCerts/CountSym.lean` uses the weights below the first rule. Still open: BB(4) as its step bound, and the replay in pieces.
- [ ] **CS:** an independent count of the 5-state halters past step 2000 that does not use halters.c deciders (now only argued complete by A004147(5) minus the two-program count to 2000). The program is written (`cs/longwalk.c`, with its own rules for runs that never halt). Still open: run `python3 cs/longcheck.py 47176870` in full and record the result.
- [ ] **Biology:** after the held-out benchmark, predict the effect class of every HBB substitution and score it only against held-out ClinVar records.
- [ ] **Physics (Joshua or a browser):** read Wei, Lu and Ke, J. Math. 2022, DOI 10.1155/2022/4120166 (hexagon torus matchings by Pfaffians), the 2006 CPC triangular enumeration paper, and Fee and Granville 1991 / Ford and Jha 1993 on Wendt. All block scripts. They decide whether the triangular formula and the 2n+1 bound are new (the OEIS and arXiv pass of 2026-10-27 found neither). Also read Jiang and Hou, arXiv:2611.00154, Eqs. (8)-(10) and Prop. 2, which the 2026-12-10 row of `ledger/ledger.md` cites for the formula. Both questions stay open here until Joshua has read them.
- [ ] **Medicine:** seeded sample of the 61 sign slips against their papers (RESULT and DERIVED PMIDs, PMC full text). The Salk report (AJPH 1955, PMID 14361811) and ISIS-2 have no open copy; park them.

## Not doing

No attempt at a proof of the Riemann hypothesis: the Riemann track (`math/roadmap.md`) only reproduces finite checks of statements equivalent to it. No structure prediction, model training, autonomous experiments or instrument control. No universal claim from a finite check. No claim that Collatz terminates for every start: a density result (Terras 1976, Tao 2019) is not "all", and a model's "proof" that stops at density is not one either.

## Ingested 2026-10-30
- [ ] Was the ClinicalTrials.gov lost-minus-sign note dealt with? Not yet: the PRS Results Team replied (case CAS-1718369, tracking 019948000036024) that it is under review and they will get back. Wait for their answer. (screenshot: notes/attachments/2026-10-30/ergot-2.png)
- [ ] ClinicalTrials.gov replied on the SD/SE note (CAS-1718303-N5C1S2, "posted results label standard errors as Standard Deviation, 15 trials"): they say accuracy concerns go to the responsible parties, so contact each trial's Results Point of Contact. Draft per-trial notes from medicine/docs/SDSE-NOTE.md for Joshua to send. Screenshot: ~/Documents/Code/notes/attachments/2026-10-30/new-note-1.png

## Ingested 2026-11-13

## State 2026-12-13

- **Name:** Noema became Ergot on 2026-12-13: repo, site, app, brand kit and folders. The old repo and domains redirect. The Lean file keeps its old name because its checked hash depends on it.
- **OEIS:** A386859, A394183, A332718, A402754, A399346, A332717 and A400776 are all published (last three approved 2026-12-14 and 2026-12-20, per `ledger/ledger.md`, row of 2026-12-21).
- **Apps:** `macos/` builds Mac and iPhone targets at 2.0.0 (build 4). There is no App Store record or TestFlight build.
- [ ] **App:** "Explain it simply" is still too technical for a 12-year-old. Rewrite it in plain words.
- [ ] **App:** run it on a real iPhone; so far it has only run in the simulator.
- [ ] **App:** the app is ad-hoc signed and not on the App Store; sign it properly and submit.

## UI gaps (mobbin pass 2026-11-24)

Compared against Brilliant, Perplexity, Wolfram|Alpha, Papers by ReadCube, NASA, Academia.edu and WorldData App Store screens. One row per minor release; landing and Mac app together.

| Gap | Seen in | Size | Status |
|---|---|---|---|
| Source chips on every result (OEIS, Lean, ClinicalTrials.gov, paper DOI) that open the primary source | Perplexity, ReadCube | S | landing done 2026-11-24; Mac app next |
| Copyable identifiers (A-number, NCT, PMID, DOI) with one-click copy in the Mac app detail | ReadCube | S | done: each source row in the detail has a copy button (`RefRow`), checked 2026-12-18 |
| One live visual per field on the landing (a small chart or diagram drawn from the lane's own numbers) | Brilliant, WorldData | M | done 2026-11-26 (`landing/viz.js`, 11 charts, each captioned) |
| Step-by-step "how it was checked" view per result (claim, first method, second method, literature) | Wolfram|Alpha, Brilliant | M | done, Mac app 2.3: numbered steps on one rail (how strong it is, the second method, the literature, where it stands) |
| Sections by field with "See all" in the Mac app sidebar | NASA | S | done: the sidebar's "Fields" section shows the five busiest, "All fields" opens the rest, checked 2026-12-18 |
| Share image per result (og card) | all | S | hub done 2026-11-24 |

## Ingested 2026-12-07

## Ingested 2026-12-13

## Ingested 2026-12-17
- [ ] (Note "Ergot") Ship to the App Store?

## Ingested 2026-12-22
- [ ] (Note "Ergot") Loop on breakthrough theories?
- [ ] (Note "Ergot") Screenshot only: a Reddit post about asking Opus 5.6 to "prove the Collatz Conjecture". It gave Terras (1976), almost every n eventually drops below itself, and Tao (2019), almost all orbits reach almost bounded values, then said density 1 is not "all", and switched to Opus 5.5 when pushed. Question: a Collatz lane, or just kept as a joke? notes/attachments/2026-12-22/24559-1.heic
