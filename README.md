<img src="brand/icon.svg" width="96" alt="Ergot icon: an ear of rye whose odd grain makes a check mark">

# Ergot

**Every claim, checked.** One lab for every STEM field. Each lane asks one exact question, computes it inside a fixed bound, then checks the answer a second way. [Open the site](https://ergot.jaybulb.com).

Ergot is the dark spur a fungus leaves where a grain of rye should be. Miss it and the bread makes you sick. Find it and it makes medicine. This lab looks for the odd grain in published data.

![How a claim moves through the lab](docs/architecture.svg)

## What it has found

| Result | Where it stands |
|---|---|
| Three integer sequences extended, one new one added ([A386859](https://oeis.org/A386859), [A394183](https://oeis.org/A394183), [A332718](https://oeis.org/A332718), [A402754](https://oeis.org/A402754)) | Published in OEIS |
| Busy Beaver for 2 and 3 states, and for 2 states with 3 symbols | Proved in Lean |
| Robin's inequality to 10^30, and the first ten thousand zeta zeros on the line | Finite check, not a proof of the Riemann hypothesis |
| 61 confidence intervals on ClinicalTrials.gov with a lost minus sign, 292 standard errors filed as standard deviations | Reported to the registry |

Every result, including the failures, is one row in [the ledger](ledger/ledger.md).

## The lanes

| Lane | What it studies |
|---|---|
| [math](math) | Collatz, Goldbach, small SAT, and finite checks around the Riemann hypothesis |
| [cs](cs) | Busy Beaver, the Placid Platypus sequence and other Turing machine counts |
| [physics](physics) | Exact Ising energy counts on small grids, and nuclear data tables checked against each other |
| [chemistry](chemistry) | Alkane and alcohol isomer counts |
| [biology](biology) | Every one-base change in the human beta-globin gene |
| [medicine](medicine) | Landmark trials recomputed, and registry results checked for contradictions |
| [statistics](statistics) | Birthday problem and coupon collector, as exact fractions |
| [astronomy](astronomy) | Kepler's third law on every planet in the NASA archive |
| [earth](earth) | How often earthquakes of each size happen, from the USGS catalog |
| [information](information) | The largest binary codes, by exhaustive search |
| [ai](ai) | Published benchmark scores recounted from their own files |

## Run it

Plain Python, standard library only. Biology also needs Biopython, so use `uv`.

```sh
git clone https://github.com/nulljosh/ergot && cd ergot
cd math && python3 -m unittest discover -s tests
cd ../biology && uv run python -m unittest discover -s tests
```

## Find your way around

| Folder | What is in it |
|---|---|
| `math/` to `ai/` | One folder per lane: code, data, tests and a README |
| [`ledger/`](ledger) | Every result and its claim level, plus the JSON the site and app read |
| [`docs/`](docs) | OEIS drafts, research notes and the loop handoff |
| [`landing/`](landing) | The site. `deploy.sh` tests every lane, then builds and deploys it |
| [`macos/`](macos) | The Mac and iPhone app, in SwiftUI |
| [`brand/`](brand/BRAND.md) | The mark, colours, type and diagrams |
| [`roadmap.md`](roadmap.md) | What is next |

## The rules

1. Say how far a check went. A finite check is never a proof.
2. Two methods that share no code must agree.
3. Search the literature before calling anything new.
4. Keep the failures.

Apache 2.0 licensed. Independent, not affiliated with Anthropic or Apple.
