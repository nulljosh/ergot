<img src="brand/icon.svg" width="96" alt="Ergot icon: an ear of rye whose odd grain makes a check mark">

# Ergot

**Every claim, checked.** A small open lab that asks exact questions across twelve fields, computes the answers, then checks them a second way.

[Website](https://ergot.jaybulb.com) · [Ledger](https://ergot.jaybulb.com/ledger/) · [Proofs](https://ergot.jaybulb.com/proofs/) · [Mac app](https://github.com/nulljosh/ergot/releases/latest)

![The Ergot Mac app showing the ledger and one result](docs/app.png)

## What it does

- **Checks claims.** Each study has one question, a fixed limit and a second method that shares no code with the first.
- **Keeps a ledger.** Every result is listed with how strong its evidence is, including the ones that failed.
- **Explains itself.** Press "Explain it simply" on any result and pick a reader's age from 5 to 80.
- **Follows up.** The app shows whether OEIS and ClinicalTrials.gov have acted on what the lab reported, and which OEIS editors are waiting for a reply.
- **Searches OEIS.** The app looks up any sequence by its terms, words or number, with its plot, formulas and programs.
- **Lets you try it.** Collatz, Goldbach, a logic puzzle and a real gene, on the [site](https://ergot.jaybulb.com/math/) and in the app.

## What it has found

| Result | Where it stands |
|---|---|
| Three integer sequences extended and one added: [A386859](https://oeis.org/A386859), [A394183](https://oeis.org/A394183), [A332718](https://oeis.org/A332718), [A402754](https://oeis.org/A402754) | Published in OEIS |
| Busy Beaver for 2 and 3 states, and for 2 states with 3 symbols | Proved in Lean |
| Robin's inequality up to 10^30 | Finite check, not a proof of the Riemann hypothesis |
| 61 confidence intervals with a lost minus sign and 292 standard errors filed as standard deviations on ClinicalTrials.gov | Confirmed cases reported to the registry |

## The fields

| Field | What it studies |
|---|---|
| [Computer science](cs) | Busy Beaver and other counts of small Turing machines |
| [Medicine](medicine) | Landmark trials recomputed, and registry results that contradict themselves |
| [Physics](physics) | Exact energy counts for small magnets, and nuclear data tables compared |
| [Astronomy](astronomy) | Kepler's third law on every planet in the NASA archive |
| [Math](math) | Collatz, Goldbach and finite checks around the Riemann hypothesis |
| [Biology](biology) | Every one-base change in the human beta-globin gene |
| [Chemistry](chemistry) | How many alkanes and alcohols can exist |
| [Earth](earth) | How often earthquakes of each size happen |
| [Information](information) | The largest binary codes, by exhaustive search |
| [Statistics](statistics) | The birthday problem and coupon collector, as exact fractions |
| [Philosophy](philosophy) | All 256 classical syllogisms, decided by trying every world |
| [AI](ai) | Published benchmark scores recounted from their own files |

## Run it

Plain Python with no packages to install. Biology needs [uv](https://docs.astral.sh/uv/).

```sh
git clone https://github.com/nulljosh/ergot && cd ergot/math
python3 -m unittest discover -s tests
```

The rest of the repo: [`ledger/`](ledger) holds the results, [`landing/`](landing) the website, [`macos/`](macos) the app, [`brand/`](brand/BRAND.md) the mark and colours, [`docs/`](docs) the notes, and [`roadmap.md`](roadmap.md) what comes next.

## Use it from Claude

Open this repo in Claude Code and it offers the `ergot` MCP server ([`mcp/`](mcp)). It searches the ledger and reads OEIS comments, so you can ask "who is waiting on me?" and get a draft reply. It never posts: you send the reply yourself.

## Why the name

Ergot is the dark spur a fungus leaves where a grain of rye should be. Miss it and the bread makes you sick. Find it and it makes medicine. This lab looks for the odd grain in published data.

Apache 2.0.
