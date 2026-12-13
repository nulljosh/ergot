# Noema roadmap

> Priority tier 5: exploratory. Each lane keeps its own queue in `math/roadmap.md` and `biology/roadmap.md`; this file is the order across every lane. Raise one study's scope at a time.

## Now

- [ ] **Biology:** review `benchmarks/latest.json`, then read the two annotations no one-base change explains and the original Hb Bristol paper.

## Next

- [ ] **Biology:** the held-out set has only four negatives. Declare, before fetching, a second source of benign labels (common HBB variants by population frequency, cited threshold) and score v0 on it.
- [ ] **Biology:** predictor v1 from structure facts with sources (heme pocket and alpha1-beta1/beta2 interface residues from a cited paper), scored next to v0 on the same split.
- [ ] **Biology:** add a second public gene, but only with expected cases someone else specified.
- [ ] **Both:** one claims ledger. A small `claims.json` per lab: claim, exact domain, bound, level (observed, written, machine-checked, literature), source. The landing pages render from it, so no page can state more than the ledger holds.
- [ ] **Both:** link each study to its Fieldbook entry (Collatz and number theory, genetics and molecular biology), one line each.

## Later

- [ ] **Math:** read Barina's 2025 verification methods and reproduce one tiny congruence-class example before trusting any literature lead.
- [ ] **Biology:** evidence-file fingerprints, so observations cannot inform a revision until the file checks out.
- [ ] **Biology:** test the workbench on Safari, Android hardware and a screen reader.
- [ ] **Biology:** a human-reviewed experiment record (controls, units, outcomes, provenance). No instrument code without a qualified lab partner, simulated commands and explicit human sign-off.

## Discovery ledger

One row per result, in [ledger.md](ledger.md).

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
| Statistics | live (`statistics/`) | Reproduce the birthday-problem and coupon-collector exact values by computation | closed forms |
| AI | live (`ai/`) | Reproduce a published benchmark number from the paper's own released predictions, then rows that contradict themselves (a score that cannot follow from its own counts, a test item in the training split) | the papers' and leaderboards' own released files |
| Medicine | live (`medicine/`) | Recompute the headline effect and its confidence interval from the published counts of landmark trials (ISIS-2 aspirin, the 1954 Salk polio trial) | the papers' own tables |

## Frontier

Each tick adds the sharpest next question its result raised. Prune anything that stays untouched for ten ticks.

- [ ] **Math:** binary patterns in the longest-surviving residues mod 2^20.
- [ ] **Math:** Lean-check one whole level of the tree (every class mod 2^8 that closes does so in 13 steps), so the A100982 row becomes machine-checked rather than observed.
- [ ] **CS:** OEIS. Submitted for review 2026-10-28 from Joshua's account: A386859 (a(5)), A399346 (to 130 terms), A394183 (to 27 terms). OEIS allows 3 pending edits per user; A332718 (`docs/OEIS-A332718.md`) and A399346 (after its fix) were proposed 2026-11-26, and the runtime-spectrum sequence (`docs/OEIS-runtime-spectrum.md`, now A402754) is in. Next up is the A332717 b-file: `cs/b332717.txt`, with the text to paste in `docs/OEIS-A332718.md`.
  - 2026-11-12 (mail): Sean A. Irvine **published** A394183 and A386859, so two slots are open for A332718 and the runtime-spectrum sequence. A399346 is still in draft with his comment: "'a(n) <= 5 exactly for the n in this list' is unclear. What list? Also, multiple consecutive comments need to be signed as a block. See the Style sheet." Fix at https://oeis.org/draft/A399346 (reply on the page, not by mail).
  - 2026-11-26: A399346 fixed and **proposed** (rev #36). Comment rewritten and signed as one block, b-file replaced with n = 1..181 (`b399346_2.txt`), reply posted to Irvine. DATA stays at 130 terms (OEIS 260-character limit). Now waiting on an editor (`oeis` skill).
  - 2026-11-26: A332718 extended to 34 terms and **proposed** (rev #7), checked against an independent Brent run for n = 20 to 22. Next free slot: the runtime-spectrum sequence (`docs/OEIS-runtime-spectrum.md`), then the A332717 b-file.
  - 2026-11-29: A402754 arXiv link fixed to `arXiv:0906.3749 [math.LO], 2009` per Michel Marcus, Discussion note posted, proposed again (rev #5). A399346 and A332718 still proposed; mails archived. All three drafts are out for review.
  - 2026-12-07: A332718 got its EXTENSIONS line per Jason Yuen, reply posted, proposed again (rev #10). Yuen tidied A399346 (rev #41) and A402754 (rev #8) himself and proposed both on 2026-12-01. All three slots still full. The A332717 submission text is rewritten (the old comment named a(22)-a(34), which are not the new rows in a triangle), and A332718 and A402754 are now watched in `discoveries.json`.
- [ ] **CS:** PP(182) and on: the first open n, with 221, 222, 227, 228, 231, 232 and 246 to 251 behind it. Known through 181, with 188 closed. The straddle search (witnesses come in adjacent pairs, so run `nbhd.c` depth 2 from the machines printing the two counts either side of a hole) closed 177, 178 and 188, but it closes no remaining hole below 260, so 182 needs a different lever. A lower bound of 7 needs the 6-state halters, out of reach.
- [ ] **CS:** sorting networks at n = 8 (19), then 9 (25), with permutation symmetry and subsumption pruning.
- [ ] **CS:** machine-check R(4) = 79 and A004147(4) in Lean. BB(4) = 107 is not yet proved in Lean here, and the 4-state tree is far larger, so it needs the symmetry weights proved sound first.
- [ ] **CS:** an independent count of the 5-state halters past step 2000 that does not use halters.c deciders (now only argued complete by A004147(5) minus the two-program count to 2000).
- [ ] **Biology:** after the held-out benchmark, predict the effect class of every HBB substitution and score it only against held-out ClinVar records.
- [ ] **Physics:** the triangular antiferromagnet sequence (6, 42, 42, 3630, ...) is written up for OEIS in `physics/OEIS-DRAFT.md`. Joshua got the summary on 2026-12-07, no reading left for him. It goes ahead of the square-lattice 3x3 and 4x4 rows, which are two finite rows and a weaker entry.
- [ ] **Physics (Joshua or a browser):** read Wei, Lu and Ke, J. Math. 2022, DOI 10.1155/2022/4120166 (hexagon torus matchings by Pfaffians), the 2006 CPC triangular enumeration paper, and Fee and Granville 1991 / Ford and Jha 1993 on Wendt. All block scripts. They decide whether the triangular formula and the 2n+1 bound are new (the OEIS and arXiv pass of 2026-10-27 found neither).
- [ ] **Physics:** an independent Pfaffian (four-determinant) count of the honeycomb torus matchings by parity class for n up to 8, as a check on step 4 of TRIANGULAR.md that does not use the closed form.
- [ ] **Chemistry:** extend the A000628 check past its 38 published terms with a brute force of steric unrooted trees, since the formula has only the b-file behind it there.
- [ ] **Medicine:** seeded sample of the 61 sign slips against their papers (RESULT and DERIVED PMIDs, PMC full text). The Salk report (AJPH 1955, PMID 14361811) and ISIS-2 have no open copy; park them.

## Not doing

No attempt at a proof of the Riemann hypothesis: the Riemann track (`math/roadmap.md`) only reproduces finite checks of statements equivalent to it. No structure prediction, model training, autonomous experiments or instrument control. No universal claim from a finite check.

## Ingested 2026-10-30
- [ ] Was the ClinicalTrials.gov lost-minus-sign note dealt with? Not yet: the PRS Results Team replied (case CAS-1718369, tracking 019948000036024) that it is under review and they will get back. Wait for their answer. (screenshot: notes/attachments/2026-10-30/noema-2.png)
- [ ] ClinicalTrials.gov replied on the SD/SE note (CAS-1718303-N5C1S2, "posted results label standard errors as Standard Deviation, 15 trials"): they say accuracy concerns go to the responsible parties, so contact each trial's Results Point of Contact. Draft per-trial notes from medicine/docs/SDSE-NOTE.md for Joshua to send. Screenshot: ~/Documents/Code/notes/attachments/2026-10-30/new-note-1.png

## Ingested 2026-11-06

## Ingested 2026-11-09
- [ ] CI at 80620c1: the `proof` job failed in noema cs and noema math (2026-11-09) because elan could not download Lean 4.35.0 from releases.lean-lang.org. Rerun to see if it was a passing download failure. Cause beyond the download error is not proven.

## Ingested 2026-11-13
- [ ] Check for stale stuff.
- [ ] See if we need to reply to any of the websites we submitted to. Joshua got a few emails asking to update stale links, and thinks they may be addressed already. Nothing from them in Mail for 2026-11-09 to 11-13.

## State 2026-12-07

- **OEIS:** A332718 (34 terms) was published 2026-12-07. A402754, the runtime spectrum, was published 2026-12-08 (rev #9). A399346 (rev #44) is proposed. Two slots are open: the A332717 b-file goes next (all 195 terms rechecked 2026-12-07), then the triangular antiferromagnet sequence (`physics/OEIS-DRAFT.md`).
- **Landing:** hero now matches Keyrate and Plank (live result under the buttons, claim chips drifting at three depths), SF on Apple and self-hosted Inter elsewhere, no clipping at phone width. Deployed, plus one small captioned chart per field from each lane's own numbers (`viz.js`). No known gaps left.
- **Apps:** `macos/` has a `NoemaiOS` target (iOS 17+, same SwiftUI views, 1024 icon, name Noema). Builds and runs in the simulator; no store record or TestFlight build yet. Version is 2.0.0 (build 4) since 2026-12-10, the Riemann track release; not uploaded, and the copy in ~/Applications is still 1.0.0.

## UI gaps (mobbin pass 2026-11-24)

Compared against Brilliant, Perplexity, Wolfram|Alpha, Papers by ReadCube, NASA, Academia.edu and WorldData App Store screens. One row per minor release; landing and Mac app together.

| Gap | Seen in | Size | Status |
|---|---|---|---|
| Source chips on every result (OEIS, Lean, ClinicalTrials.gov, paper DOI) that open the primary source | Perplexity, ReadCube | S | landing done 2026-11-24; Mac app next |
| Copyable identifiers (A-number, NCT, PMID, DOI) with one-click copy in the Mac app detail | ReadCube | S | open |
| One live visual per field on the landing (a small chart or diagram drawn from the lane's own numbers) | Brilliant, WorldData | M | done 2026-11-26 (`landing/viz.js`, 11 charts, each captioned) |
| Step-by-step "how it was checked" view per result (claim, first method, second method, literature) | Wolfram|Alpha, Brilliant | M | open |
| Sections by field with "See all" in the Mac app sidebar | NASA | S | open |
| Share image per result (og card) | all | S | hub done 2026-11-24 |

## Ingested 2026-11-14
- [ ] (Note "Noema") Needs a better name. (Same note: "check macOS emails, we need a shortcut or skill for handling these": the `mail-ingest` skill covers that.)

## Ingested 2026-11-16
- [ ] (Note "Noema") Needs a more original brand kit/design system; the blue is kind of redundant. README does not need the website URL.

## Ingested 2026-11-29

## Ingested 2026-12-07
- [ ] (Note "Oeis") "Interface app etc" (Q: an app for handling OEIS drafts?)

## Ingested 2026-12-13
- [ ] **Math:** (Note "Noema") "Research risemen theorem". Read as Riemann; the existing track is in `math/roadmap.md`. Question: the hypothesis, or another Riemann theorem (mapping, Riemann-Roch)?
