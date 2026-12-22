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

Known weak points, stated now:

- All ten fields share one database and one language. Constancy inside PubMed says nothing yet about physics or law.
- A factor of two is wide. If every field passes, the next step is a tighter band, not a celebration.
- The first five fields are all clinical medicine, where one would expect sameness. Psychology, zoology and agriculture are the ones that could surprise.
- The hand read is done by the same assistant that wrote the check.

Scoreboard: 0 for, 0 against, 0 unclear, 0 no test.

## Test 2, not yet designed in full

Sources outside PubMed where people type a number that could be computed: court vote counts, election returns, company balance sheets, textbook answer keys. Prediction to be fixed per source before fetching, from the table above: between 0.2% and 2.2%. And sources where a machine does the sum (World Bank density, FAO yield): zero.

## Before calling any of it new

Not searched yet. Likely neighbours: statcheck (Nuijten and others, psychology), GRIM (Brown and Heathers), reviews of data-entry error rates in clinical research, and the statistical data editing literature. A real search comes before the word "candidate", as the discovery gate in `docs/LOOP-HANDOFF.md` requires.

## Fields

`ledger/fields.json` sets one question for each of Fieldbook's 92 fields. A field tested here gets this test's question until it has a study of its own.
