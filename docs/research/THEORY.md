# The joined-numbers guess

Status: a guess under test. Not a result, not a candidate. Written 2026-12-21.

## The guess

In a public record, mistakes gather in the rules that tie several entries together: a total and its parts, a value and the two numbers it was worked out from, a spread and the interval beside it. A rule about one entry alone (a percentage under 100, a date that exists) is mostly kept, because the form can test it as the entry goes in. A rule across entries is tested by nobody, so its errors stay.

If this is right, it says where to look in any field before looking: list the rules, split them into "one entry" and "joined", and expect the joined ones to break more often.

## What the ledger already holds

For it:

- ClinicalTrials.gov, 80,750 studies with results. Joined rules break: 407 Total SDs that no arm sizes allow, 328 baseline Totals that are a plain average of unequal arms, 292 intervals labelled SD that fit standard errors, 28 serious-event totals above the sum of their terms.
- NASA Exoplanet Archive, 5,609 planets. The 55 rows that miss Kepler's third law by 2x come from columns joined from different papers, such as a = (a/R*) R*.
- SWE-bench Verified. A score is joined to a results file; only 13 of 182 submissions list every task, and 6 of those do not cover the 500.

Against it, or not yet for it:

- ClinicalTrials.gov also has one-entry breaks: 62 percentages above 100 in 11 trials. Few, but not none.
- USGS earthquakes, 45,844 rows: no row contradicts itself on the fields checked. That catalog has few joined rules, so it does not test the guess either way.
- Every count above was made after the fact. None was predicted.

So far the guess fits what was found, which is weak evidence: it was written after seeing the data.

## What would prove it wrong

For each new field, before fetching anything, write in the lane's README:

1. The rules to check, each marked "one entry" or "joined".
2. The prediction: the joined rules break at a higher rate than the one-entry rules.

Then count. The guess loses a field when the one-entry rate is higher, or when both are zero in a table with at least 10,000 rows per rule. It is dropped if it loses in 3 of the first 10 fields tested this way. A field with no joined rules does not count.

Scoreboard (predeclared tests only): 0 for, 0 against, 1 no test (philosophy: syllogisms have no public table).

## Before calling any of it new

Data curators very likely know this as common sense. Search the data-quality literature (statcheck, GRIM, registry audits, database integrity constraints) before any claim. The most this can become here is a measured rate across many fields, with the rules and the code published.

## Fields

`ledger/fields.json` sets one question for each of Fieldbook's 92 fields. Most of the unstarted ones are joined-rule checks on a public table, so each new lane is one more test.
