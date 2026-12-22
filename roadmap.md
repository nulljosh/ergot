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

- [x] A question for every Fieldbook field (`ledger/fields.json`, on the landing as the field atlas). 2026-12-21.
- [x] 30 fields with a first result. Done 2026-12-21 with cryptography (`cs/sboxes.py`) and geometry (`math/triangulations.py`).
- [x] The same-mistake guess (`docs/research/THEORY.md`, version 2): test 1 run on its first ten fields (`medicine/fields.py`), then the literature search. Version 1 was dropped the day it was written because it could not lose. Done 2026-12-21: 4 for, 0 against, 2 unclear, 4 no test; inconclusive. The base rate turned out to be published (Georgescu and Wren 2018).
- [ ] Test 2 of the guess, tagged `predeclared/test-2`: does the slip rate move with the year or with AI wording? Rules in THEORY.md, code in `medicine/slips.py`.
- [x] One claims ledger for the landing pages (step 6 below).
- [ ] The Mac app lists the 92 fields and their questions.
- [ ] A second prover beside Lean: Plank contracts checked by `plank prove` (Z3), for claims about whole numbers and true or false. First use 2026-12-21: the 256 syllogisms (`philosophy/solver.py`). It runs in CI too. Next: the percentage rounding rule and a Collatz step bound.

## Now

- [ ] **Biology:** review `benchmarks/latest.json`, then read the two annotations no one-base change explains and the original Hb Bristol paper.

## Next

- [ ] **Biology:** the held-out set has only four negatives. Declare, before fetching, a second source of benign labels (common HBB variants by population frequency, cited threshold) and score v0 on it.
- [ ] **Biology:** predictor v1 from structure facts with sources (heme pocket and alpha1-beta1/beta2 interface residues from a cited paper), scored next to v0 on the same split.
- [ ] **Biology:** add a second public gene, but only with expected cases someone else specified.
- [x] **Both:** one claims ledger. A small `claims.json` per lab: claim, exact domain, bound, level (observed, written, machine-checked, literature), source. The landing pages render from it, so no page can state more than the ledger holds.
- [x] **Both:** link each study to its Fieldbook entry. Done 2026-12-21 for all 92 fields: the landing's field atlas links each one.

## Later

- [ ] **Math:** read Barina's 2025 verification methods and reproduce one tiny congruence-class example before trusting any literature lead.
- [x] **Biology:** evidence-file fingerprints, so observations cannot inform a revision until the file checks out.
- [ ] **Biology:** test the workbench on Safari, Android hardware and a screen reader.
- [ ] **Biology:** a human-reviewed experiment record (controls, units, outcomes, provenance). No instrument code without a qualified lab partner, simulated commands and explicit human sign-off.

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
- [x] **Math:** Lean-check one whole level of the tree (every class mod 2^8 that closes does so in 13 steps), so the A100982 row becomes machine-checked rather than observed.
- [x] **CS:** OEIS. All three open edits are now approved (A399346 on 2026-12-14, A332717 and A400776 on 2026-12-20; dates as recorded in `ledger/ledger.md` on 2026-12-21, read from the OEIS history pages), so the slots are free. Submitted for review 2026-10-28 from Joshua's account: A386859 (a(5)), A399346 (to 130 terms), A394183 (to 27 terms). OEIS allows 3 pending edits per user; A332718 (`docs/oeis/A332718.md`) and A399346 (after its fix) were proposed 2026-11-26, and the runtime-spectrum sequence (`docs/oeis/A402754-runtime-spectrum.md`, now A402754) is in. A332717 (`cs/b332717.txt`) and A400776 were proposed on 2026-12-13; all three slots were full until the approvals above.
  - 2026-11-12 (mail): Sean A. Irvine **published** A394183 and A386859, so two slots are open for A332718 and the runtime-spectrum sequence. A399346 is still in draft with his comment: "'a(n) <= 5 exactly for the n in this list' is unclear. What list? Also, multiple consecutive comments need to be signed as a block. See the Style sheet." Fix at https://oeis.org/draft/A399346 (reply on the page, not by mail).
  - 2026-11-26: A399346 fixed and **proposed** (rev #36). Comment rewritten and signed as one block, b-file replaced with n = 1..181 (`b399346_2.txt`), reply posted to Irvine. DATA stays at 130 terms (OEIS 260-character limit). Now waiting on an editor (`oeis` skill).
  - 2026-11-26: A332718 extended to 34 terms and **proposed** (rev #7), checked against an independent Brent run for n = 20 to 22. Next free slot: the runtime-spectrum sequence (`docs/oeis/A402754-runtime-spectrum.md`), then the A332717 b-file.
  - 2026-11-29: A402754 arXiv link fixed to `arXiv:0906.3749 [math.LO], 2009` per Michel Marcus, Discussion note posted, proposed again (rev #5). A399346 and A332718 still proposed; mails archived. All three drafts are out for review.
  - 2026-12-07: A332718 got its EXTENSIONS line per Jason Yuen, reply posted, proposed again (rev #10). Yuen tidied A399346 (rev #41) and A402754 (rev #8) himself and proposed both on 2026-12-01. All three slots still full. The A332717 submission text is rewritten (the old comment named a(22)-a(34), which are not the new rows in a triangle), and A332718 and A402754 are now watched in `ledger/discoveries.json`.
- [ ] **CS:** PP(182) and on: the first open n, with 221, 222, 227, 228, 231, 232 and 246 to 251 behind it. Known through 181, with 188 closed. The straddle search (witnesses come in adjacent pairs, so run `nbhd.c` depth 2 from the machines printing the two counts either side of a hole) closed 177, 178 and 188, but it closes no remaining hole below 260, so 182 needs a different lever. A lower bound of 7 needs the 6-state halters, out of reach.
- [ ] **CS:** sorting networks at n = 8 (19), then 9 (25), with permutation symmetry and subsumption pruning.
- [ ] **CS:** machine-check R(4) = 79 and A004147(4) in Lean. BB(4) = 107 is not yet proved in Lean here, and the 4-state tree is far larger, so it needs the symmetry weights proved sound first.
- [ ] **CS:** an independent count of the 5-state halters past step 2000 that does not use halters.c deciders (now only argued complete by A004147(5) minus the two-program count to 2000).
- [ ] **Biology:** after the held-out benchmark, predict the effect class of every HBB substitution and score it only against held-out ClinVar records.
- [ ] **Physics (Joshua or a browser):** read Wei, Lu and Ke, J. Math. 2022, DOI 10.1155/2022/4120166 (hexagon torus matchings by Pfaffians), the 2006 CPC triangular enumeration paper, and Fee and Granville 1991 / Ford and Jha 1993 on Wendt. All block scripts. They decide whether the triangular formula and the 2n+1 bound are new (the OEIS and arXiv pass of 2026-10-27 found neither).
- [x] **Chemistry:** extend the A000628 check past its 38 published terms with a brute force of steric unrooted trees, since the formula has only the b-file behind it there. Done: the brute force reaches n = 12 (enumeration cannot reach 39); past 38 a dissymmetry formula agrees with the centroid one to n = 100.
- [ ] **Medicine:** seeded sample of the 61 sign slips against their papers (RESULT and DERIVED PMIDs, PMC full text). The Salk report (AJPH 1955, PMID 14361811) and ISIS-2 have no open copy; park them.

## Not doing

No attempt at a proof of the Riemann hypothesis: the Riemann track (`math/roadmap.md`) only reproduces finite checks of statements equivalent to it. No structure prediction, model training, autonomous experiments or instrument control. No universal claim from a finite check.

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
- [x] (Note "Ergot") Add cancer research: a lane for it. Queued under Fields; the folder comes with its first study.

## Ingested 2026-12-17
- [ ] (Note "Ergot") Ship to the App Store?
- [x] (Note "Ergot") Make it easier to message users etc., and mark messages as read, addressed etc. In the app's OEIS comments: "Message" on each person's comment, and "Mark read" and "Mark addressed" on each thread (kept on the device).

## Ingested 2026-12-22
- [ ] (Note "Ergot") Loop on breakthrough theories?
- [ ] (Note "Ergot") Screenshot only: a Reddit post about asking Opus 5.6 to "prove the Collatz Conjecture". It gave Terras (1976), almost every n eventually drops below itself, and Tao (2019), almost all orbits reach almost bounded values, then said density 1 is not "all", and switched to Opus 5.5 when pushed. Question: a Collatz lane, or just kept as a joke? notes/attachments/2026-12-22/24559-1.heic
