# The same-mistake guess

Status: a guess under test. Not a result, not a candidate. Version 2, 2026-12-21.

## The guess

When a paper or a public record prints a number that could be worked out from the numbers printed beside it, and no machine works it out on the way in, the printed number is wrong at a steady rate. The rate belongs to the kind of check, not to the field. Cardiology, ecology and economics get the same arithmetic wrong equally often.

Where a machine does the sum on the way in, the rate is zero.

If this holds, the error rate of the published record is a property of people typing, and no field can claim to be cleaner than another. If it fails, the fields that sit above or below the line are the finding.

## Why version 1 was dropped

Version 1 (earlier the same day) said that rules joining several entries break more often than rules about one entry. That cannot lose. A sum catches any wrong part, while a range check catches only a value that leaves the range, so a joined rule flags more rows even when every entry is wrong equally often. A test that cannot fail tests nothing. Version 2 compares like with like: one check, many fields.

## What the ledger already holds

These were counted months before the guess, so the guess did not shape them. But the guess was fitted to them, so they are not evidence for it. They set the baseline.

Numbers typed by people, checked under every rounding. "Wrong" is the count after a hand read where one was done.

| Check | Wrong | Checked | Rate | Ledger row |
|---|---|---|---|---|
| Fraction against its percentage, trial abstracts | about 330 | 15,347 | 2.15% | 2026-10-26-medicine-4 |
| SD against its own range, trial abstracts | 8 | 533 | 1.50% | 2026-10-26-medicine-12 |
| Number needed to treat against its risk difference | 7 | 518 | 1.35% | 2026-10-26-medicine-14 |
| Test statistic against its P, wrong side of 0.05 | 41 | 4,243 | 0.97% | 2026-10-26-medicine-15 |
| Difference against its interval and P | about 90 | 11,237 | 0.80% | 2026-10-26-medicine-10 |
| 2x2 counts against their P | 14 | 1,895 | 0.74% | 2026-10-26-medicine-3 |
| Registry Total SD against any arm sizes | 407 | 70,923 | 0.57% | 2026-10-27-medicine-2 |
| Registry Total against its arms (plain average) | 328 | 71,214 | 0.46% | 2026-10-27-medicine-4 |
| Arm sizes against the randomized total | 9 | 2,099 | 0.43% | 2026-10-26-medicine-11 |
| Sex split against its total | 4 | 997 | 0.40% | 2026-10-26-medicine-8 |
| Risk ratio against its own percentages | 3 | 747 | 0.40% | 2026-10-26-medicine-16 |
| Ratio against its interval and P | about 90 | 31,021 | 0.29% | 2026-10-26-medicine-5 |
| Median against its own range | 15 | 6,638 | 0.23% | 2026-10-26-medicine-7 |

Thirteen checks, all between 0.23% and 2.15%, median 0.57%. One more sits outside: 292 of 7,685 registry spreads labelled SD fit standard errors (3.8%), which is a wrong label, not a wrong number.

Numbers a machine sums on the way in:

| Check | Wrong | Checked | Ledger row |
|---|---|---|---|
| Registry head counts against the sum of the arms | 0 | 435,201 | 2026-10-27-medicine-3 |
| Registry adverse-event cell orders | 0 | every term in 80,546 studies | 2026-10-28-medicine-9 |

## Test 1: one check, many fields

The check: `medicine/percents.py`, unchanged. It finds "12/40 (35%)" in an abstract and flags the pair when no rounding of the fraction gives the printed percentage. In randomized-trial abstracts from 2015 to 2024 it flags 387 of 15,347 pairs, 2.52%. That count is mechanical, with no reader, so it is the measure used here.

The papers: PubMed abstracts from 2024, 2023 and 2022 that are not randomized trials, so none is in the baseline. A field is a major MeSH topic. The exact queries are in `medicine/fields.py`. Up to 10,000 abstracts a year per field, the newest first.

The prediction, written before any abstract was fetched: every field's flagged rate is within a factor of two of the trial rate, so between 1.26% and 5.04%.

The verdict for a field, from its 95% Wilson interval:

- **for**: the whole interval is inside 1.26% to 5.04%.
- **against**: the whole interval is outside it.
- **unclear**: the interval crosses an edge.
- **no test**: fewer than 500 pairs.

The first ten fields that give a test are the test. Their order is fixed: cardiovascular, respiratory, digestive, nervous, skin, psychology, nutrition, zoology, agriculture, public health, then the rest of `FIELDS` in order for any that give no test.

- The guess is dropped if 3 of the 10 are against.
- It goes forward if at least 8 are for and none is against. Going forward means a literature search and test 2, not a claim.
- Anything else is "mixed", written up as it stands.

Each pair is judged twice, by `percents.py` in floating point and by `fields.py` in exact fractions, and the run stops if they ever disagree. For each field, 20 flagged pairs picked by a seeded draw are read by hand, and the share that are clear mistakes is reported beside the mechanical rate.

Amendment, made while the first download was running and before any count was read: pairs in one abstract are not independent (in the baseline, 387 flags sit in 283 abstracts), so a plain Wilson interval is too narrow. The interval is now Wilson on the pair count divided by a design effect, the ratio of the between-abstract variance of the rate to its binomial variance, never below 1. This widens every interval, so it makes both "for" and "against" harder to reach.

Known weak points, stated now:

- A paper can sit in two fields, so the ten fields are not fully independent.

- All ten fields share one database and one language. Constancy inside PubMed says nothing yet about physics or law.
- A factor of two is wide. If every field passes, the next step is a tighter band, not a celebration.
- The first five fields are all clinical medicine, where one would expect sameness. Psychology, zoology and agriculture are the ones that could surprise.
- The hand read is done by the same assistant that wrote the check.

Result of test 1 (2026-12-21, all 10 fields): 4 for, 0 against, 2 unclear, 4 no test. The rule set beforehand needed 8 for and none against, so the guess does not go forward. It is not refuted either. It stays a guess.

| Field | Abstracts | Pairs | Flagged | Rate | 95% interval | Verdict |
|---|---|---|---|---|---|---|
| Cardiovascular system | 29,997 | 1,021 | 34 | 3.33% | 2.22% to 4.98% | for |
| Digestive system | 29,989 | 1,001 | 35 | 3.50% | 2.47% to 4.94% | for |
| Respiratory system | 29,975 | 791 | 35 | 4.42% | 3.17% to 6.14% | unclear |
| Nervous system | 29,997 | 764 | 35 | 4.58% | 2.62% to 7.88% | unclear |
| Psychology | 29,997 | 175 | 6 | 3.43% | 1.54% to 7.47% | no test |
| Nutrition | 21,713 | 139 | 8 | 5.75% | 2.69% to 11.88% | no test |
| Zoology | 29,135 | 1,479 | 47 | 3.18% | 2.30% to 4.37% | for |
| Integumentary system | 29,826 | 779 | 25 | 3.21% | 2.09% to 4.90% | for |
| Epidemiology and public health | 29,985 | 291 | 9 | 3.09% | 1.63% to 5.80% | no test |
| Agriculture | 6,905 | 13 | 2 | 15.38% | 4.13% to 43.39% | no test |

What the first three say, read plainly:

- All three rates are above the trial baseline of 2.52%. The band is wide enough to hide that. If the next fields keep landing between 3% and 4.5%, the honest reading is that non-trial abstracts err more often than trial abstracts, which is a difference the guess said would not exist. Watch for it.
- Hand read of 20 seeded flags a field: 20 of 20 real mismatches as printed in cardiovascular and in respiratory. In digestive, 2 of 20 were not fractions (an antibody titre of 1/80, a class label "ATS 1/2") and 2 could not be judged from the snippet. So the check itself misfires more in some fields, which is the very thing the guess is about.
- Two papers appeared in two fields each among the 60 flags read.
- Nervous system, hand read of 20 seeded flags: at least 6 were not fractions but eyesight scores written as 3/60, 6/60 and 6/18, most from one abstract, which is why its design effect is 2.98. So its 4.58% overstates the real rate, and the check misfires in a way that depends on the field's own notation. That is evidence against the simple form of the guess, even though the verdict rule says unclear.
- Psychology gave only 175 pairs in 30,000 abstracts: its summaries seldom print a count beside a percentage. Fields differ in how often the checkable thing is printed at all, which the guess did not consider.
- Zoology, hand read of 20: 3 were not fractions (serovar "5/12", a group named "VD 1/2", "day 21/28"). Nutrition gave 139 pairs, too few to test.
- Integumentary, hand read of 20: 1 was not a fraction (the stain "cytokeratin 5/6").
- Why the test fell short: four of the ten fields print too few count-and-percentage pairs to test at all. The test was planned without checking that first. That is a design mistake, not a finding.
- Seen after the fact, so a guess for a new test and not a result: the six fields with enough pairs all land between 3.2% and 4.6%, 211 of 5,835 pooled, 3.62%, against 2.52% for trial abstracts. Non-trial summaries may go wrong about one and a half times as often. Part of that gap is the check misreading notation (eyesight scores, titres, stage labels), which trial abstracts rarely contain. A fair test 2 would strip those by rule first, fix a prediction for the ratio, and use fresh years.
- The integumentary download failed twice on a cut-off reply, which the retry did not catch; fixed and run a third time.
- The clustering rule was committed before any count was read. Its code was written after the cardiovascular count had been seen, following the committed wording. The design effects came out at 1.52, 1.15 and 1.06.

## Test 2: does the slip rate move with the year, or with AI wording?

Written 2026-12-21, after the literature below was found and before any outcome was read. The commit that adds this section carries the tag `predeclared/test-2`.

What changed. A real search turned up Georgescu and Wren (2018), who ran this same check on all of MEDLINE and found 2.7% of percentage and fraction pairs do not match. So the base rate is known and test 1 was a reproduction, a good one: our fields landed between 3.2% and 4.6% with a looser extractor. They also showed the rate falls in journals with a higher impact factor and with more authors. What nobody seems to have asked is whether the rate has moved since, in the years when a growing share of abstracts were reworded by a language model.

The guess, version 3. A slip happens when a person retypes a number. Tools that reword the sentence around the number do not retype it, so they leave the slip rate alone. The rate is a property of people copying numbers, about 1 pair in 35, and it does not follow the year or the wording.

It can lose in two ways, and either loss would be the more interesting result.

**T2a, the year.** The slip rate in abstracts published in 2024 and 2025 over the rate in 2020 and 2021. Prediction: the ratio and its whole 95% interval lie between 0.87 and 1.15.

**T2b, the wording.** Among abstracts published in 2024 and 2025, those with at least one marker word against those with none: the share of abstracts with at least one slip, compared inside the same journal and the same number of pairs (1, 2, 3 or more), pooled by Mantel and Haenszel with the Greenland and Robins interval. Prediction: the ratio and its whole interval lie between 0.75 and 1.33. The band is wide because the data allow no narrower one: see the power check.

Verdicts, as in test 1: "for" when the whole interval is inside the band, "against" when it is wholly outside, otherwise "unclear". The guess goes forward only if both are "for". It is dropped if either is "against".

The rules, all fixed now:

- Data: PubMed's 2026 baseline bulk files n1020 to n1334, every record, read in the order 1216 to 1334, then 1020 to 1120, then the rest. Each file is checked against NCBI's md5. The year is the journal issue's publication year. `medicine/slips.py harvest`.
- Pairs: `percents.py`, unchanged since test 1. Every pair is judged twice, by `percents.consistent` and in exact fractions by `fields.exact_ok`, and the run stops if they disagree.
- Notation rule, new, built only from the 236 flags of test 1: a fraction written with a slash is left out when the character before it is <, >, ≤ or ≥, when the word before it is a label (grade, stage, day, titre, acuity and the rest of `LABELS`), when the token before it is 2 to 6 capitals and the denominator is 10 or less, or when it is a spoken fraction such as "nearly 1/3". It looks only at what comes before the fraction, never at whether the pair matches. On the test 1 flags it leaves out 23 of 236.
- Marker words: the 76 style words in `medicine/markers.json`, namely those in Kobak and others' published list whose share of abstracts in 2024 was at least three times their mean share in 2021 and 2022, computed from their published counts. An abstract is marked when it has at least one.
- Second method for T2b, sharing no code with the first: the plain pair-level rate ratio with a cluster-robust interval. If it contradicts the first, the verdict is "unclear".
- Blind hand read: 20 flags from marked and 20 from unmarked abstracts, shuffled, read without knowing which is which. If the share that are not real fractions differs between the two by 4 or more of 20, T2b is "unclear".
- Shown but not judged: the rate for each year from 2020 to 2025 beside the share of marked abstracts, the count by number of marker words, and trial abstracts alone.

Power check, made before this was written and looking only at how many pairs there are, never at whether they match: one 2025 file gave 303 pairs in 25,850 abstracts, 38 of them in marked abstracts (27% of abstracts were marked); one 2021 file gave 408 pairs, 7 in marked abstracts (6% marked). So the whole era holds about 33,000 pairs and 4,000 in marked abstracts. That is enough for T2a. For T2b it can settle a large difference and nothing finer, which is why its band is wide, and why marked against unmarked in the earlier years is not a judged comparison: there are too few marked pairs.

Weak points, stated now:

- Marker words catch only some reworded abstracts, and some marked abstracts were written by hand. That blurs any real difference toward 1, which favours the guess in T2b. T2a does not have this problem.
- The mix of who publishes changes from year to year, so a move in T2a need not be the tools.
- An abstract with no count beside a percentage tells us nothing, and marked abstracts hold fewer pairs.
- "For" on T2b means no large difference, not no difference.

**Amendment, 2026-12-21, about 22:00**, while the bulk files were downloading (24 of 315 on disk) and before any outcome was read or counted. It can only make the guess harder to pass. Tag `predeclared/test-2-amended`.

A further search found Holzwarth, Gonzalez-Marquez and Kobak, "Most biomedical publications show signs of LLM-assisted writing" (arXiv 2608.10715, August 2026): by the end of 2025, 89% of open-access biomedical papers show excess vocabulary of this kind. So most "unmarked" abstracts of 2024 and 2025 may have been reworded too. T2b then compares heavy traces with light ones, not tools with no tools, and leans further toward "for". A clean comparison needs abstracts from before the tools existed:

**T2c, wording against before.** Marked abstracts of 2024 and 2025 against all abstracts of 2020 and 2021, the same way as T2b: within journal and number of pairs, the same second method, the same band of 0.75 to 1.33.

The guess now goes forward only if T2a, T2b and T2c are all "for", and is dropped if any is "against". A "for" on T2b alone is not to be read as showing that rewording is harmless. T2c mixes wording with the passing of time, which is what T2a is there to judge.

**Result, 2026-12-23. The guess stays a guess: one unclear, two for, none against.** All 315 files, 8.0 million abstracts from 2020 to 2025 (`medicine/slips/result.json`).

| | Compared | Ratio | 95% interval | Band | Verdict |
|---|---|---|---|---|---|
| T2a | 2024 and 2025 (1,268 of 37,746 pairs) against 2020 and 2021 (1,270 of 34,589) | 0.915 | 0.829 to 1.010 | 0.87 to 1.15 | unclear |
| T2b | marked against unmarked abstracts, 2024 and 2025, within journal | 0.999 | 0.774 to 1.289 | 0.75 to 1.33 | for |
| T2c | marked abstracts of 2024 and 2025 against all of 2020 and 2021, within journal | 1.010 | 0.775 to 1.316 | 0.75 to 1.33 | for |

- The plain pair-level ratio agrees with T2b (1.010, 0.796 to 1.282). For T2c it gives 0.924 (0.729 to 1.171), which leans the other way but does not contradict it.
- Hand read, done before the verdict was run and before the key was opened: 3 of 20 flags from marked abstracts and 2 of 20 from unmarked were not real fractions. The limit was a gap of 4.
- `slips.py` changed after the tag in two ways: it refuses to show an outcome before every file is in, and it prints the tables that are shown but not judged. The comparisons, bands and verdict rules are the tagged ones.

Shown, not judged:

| Year | Marked abstracts | Slip rate | Trials alone |
|---|---|---|---|
| 2020 | 5.4% | 3.70% | 3.65% |
| 2021 | 5.8% | 3.65% | 2.82% |
| 2022 | 6.0% | 3.60% | 2.52% |
| 2023 | 8.3% | 3.31% | 2.15% |
| 2024 | 18.1% | 3.49% | 2.53% |
| 2025 | 24.7% | 3.23% | 2.44% |

By number of marker words in 2024 and 2025: none, 1,160 of 34,561 pairs; one, 93 of 2,766; two, 11 of 340; three or more, 4 of 79.

Run again on 2026-12-24 by a second session that had not seen this result. It read the 40 flags blind and committed its calls (`medicine/slips/blind-read.json`) before opening the key, and picked the same five. Its `result.json` is identical, byte for byte. This checks the running of the test, not the test: the data, the code and the kind of reader are the same.

To fix before any test 3: the check does not know a thousands comma, so "3,550/75001" was read as 550/75001. It was left alone here because the check could not change during the test.

Seen after the fact, so a guess for a new test and not a result: the rate may be falling slowly, from 3.70% in 2020 to 3.23% in 2025. The mix of journals and authors changes too, so this alone would not say why. A next test would need years outside this one.

## Before calling any of it new

Second pass, 2026-12-21, after test 1. This is the one that mattered, and it should have come first.

- **The check itself is published.** Georgescu and Wren, "Algorithmic identification of discrepancies between published ratios and their reported confidence intervals and P-values", Bioinformatics 2018 (PMID 29309530, https://pmc.ncbi.nlm.nih.gov/articles/PMC5946902): percent and ratio pairs pulled from MEDLINE abstracts, 2.7% discrepant, smaller discrepancies commoner than large ones, fewer in journals with a higher impact factor and with more authors. Abstract read in full through Europe PMC; the paper itself not yet. Test 1 is therefore a reproduction of a known rate, and its guess, that the rate belongs to the kind of calculation, is close to their framing.
- Language-model wording in abstracts is measured: Kobak, Gonzalez-Marquez, Horvat and Lause, Science Advances 2025 (https://www.science.org/doi/full/10.1126/sciadv.adt3813), at least 13.5% of 2024 abstracts, from excess style words. Their word list and counts are public and are what `medicine/markers.json` is built from.
- All 13 papers that cite Georgescu and Wren (Europe PMC, 2026-12-21) were listed: none reports a slip rate by year after 2017 or by AI wording. The nearest is a registered report that found no difference in statistical inconsistencies between COVID-19 and other preprints, 9 to 10% in both (PMID 37593717): work done in a hurry did not slip more.
- The full text of Georgescu and Wren is closed to machine download, so whether it breaks its rate down by year up to 2017 is still unchecked. Someone should read it before test 2 is called new.
- Three searches found no study of whether arithmetic slips differ in abstracts reworded by a language model, and none giving the slip rate by year after 2017. Three searches finding nothing is still not proof.

First pass, 2026-12-21, two web searches, before test 1. It missed the paper above because it searched for the idea and not for the method's own words ("percent ratio pairs").

- Typing error rates are measured. Garza and others pooled 93 clinical research papers: 0.29% of fields wrong with single data entry (95% interval 0.24 to 0.35), 0.14% with double entry, 0.74% with optical scanning, 6.57% when abstracted from medical records (https://pmc.ncbi.nlm.nih.gov/articles/PMC10775420/, figures read from the search summary of the preprint, to be checked against the paper). A derived number rests on two or three typed ones, so the baseline median of 0.57% is about what plain typing would give. That is a fit after the fact.
- Sameness across fields has a precedent for one check. statcheck finds about one article in eight with a P value on the wrong side of 0.05 in psychology (Nuijten and others, https://link.springer.com/article/10.3758/s13428-015-0664-2), and a 2000 to 2023 study of thirteen experimental linguistics journals reports 12%, "comparable across journals" and stable over years (https://journalpub.escholarship.org/glossapsycholinguistics/article/47896/galley/40035/download). Neither compares distant fields.
- The search found no study that runs a fraction-against-percentage check on abstracts across disciplines. One search finding nothing is not proof that nothing exists.

Still to read: GRIM (Brown and Heathers), Garcia-Berthou and Alcaraz 2004 on Nature and BMJ, the statistical data editing literature, and anything on numeric consistency in abstracts.

## Fields

`ledger/fields.json` sets one question for each of Fieldbook's 92 fields. A field tested here gets this test's question until it has a study of its own.
