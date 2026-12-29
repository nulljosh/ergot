# Architecture

Ergot is a small research lab in one repo. Each field has a folder where a study computes an answer and then checks it a second way. The results go into a ledger, and a website and a SwiftUI app read that ledger. Studies are mostly plain Python, with some C for long counts and Lean for proofs.

## How it runs

- Studies: run from each field's folder. Most need only Python, biology uses `uv`.
- Website: static pages gathered into one folder and served by a Cloudflare Worker at ergot.jaybulb.com.
- Mac and iPhone app: reads the published ledger from GitHub and looks up sequences and trial records on their public sites. Signing in is optional and only syncs which messages you have read.
- Claude Code: `mcp/ergot_mcp.py` is a local server that searches the ledger and reads OEIS comments. It never posts.

## The flow of a result

1. A study runs in its field folder (`math/`, `cs/`, `physics/`, `chemistry/`, `biology/`, `medicine/`, `statistics/`, `astronomy/`, `earth/`, `information/`, `ai/`, `philosophy/`).
2. A row is added to `ledger/ledger.md`, with how strong the evidence is and how it was checked.
3. `scripts/ledger-json.py` turns the rows into `ledger/ledger.json`.
4. The page scripts write the ledger and field pages from it.

`ledger/simple.json` holds a ready plain explanation of each result. For other reader ages, the Worker's `/api/plain` asks a model on Workers AI, checks the answer for hard words and for claims not in the record, and caches what passes.

## Files

| File | What it does |
|---|---|
| `ledger/ledger.md` | One row per result, older rows in `ledger/part-1.md` to `part-5.md` |
| `ledger/discoveries.json` | New or reported results, shown on the site and in the app |
| `math/proofs/`, `cs/proofs/` | Lean proofs |
| `scripts/ledger-json.py`, `ledger-page.py`, `fields-page.py`, `claims-page.py` | Generate data and pages from the ledger |
| `scripts/check.sh` | The quick checks to run before pushing |
| `worker.js` | Old domain redirects, the explain endpoint, static files |
| `landing/` | The website, with `math/landing/` and `biology/landing/` for those two labs |
| `macos/Ergot/` | App screens, ledger loading, OEIS reading and account sync |
| `macos/project.yml` | XcodeGen project for the Mac and iPhone targets |
| `brand/`, `scripts/brand.py` | Mark, colours and diagrams |
| `deploy.sh` | Test, build and publish |

## Where data lives

The ledger and every study's data files are in the repo, so a result can be rerun and compared. The app keeps its read marks on the device, and copies them to your account only if you sign in. Explanations are held in Cloudflare's cache.

## Build and deploy

GitHub Actions has a workflow per lane for most fields, plus one for the site and one for the iPhone app. Proofs are built with Lean in CI, and the hours long second count in `cs` has its own workflow.

A push does not deploy. `./deploy.sh` runs the field tests, regenerates the ledger pages, gathers the site and runs `wrangler deploy` with `wrangler.toml`.
