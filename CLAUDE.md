# Ergot

One lab for every STEM field. Every claim, checked. A lane is a folder at the root: `math`, `cs`, `physics`, `chemistry`, `biology`, `medicine`, `statistics`, `astronomy`, `earth`, `information`, `ai`, `philosophy`. Each has its own CLAUDE.md; read the one you touch.

## Where things are

- `roadmap.md`: what is next, across lanes. `docs/LOOP-HANDOFF.md`: current state, the tick protocol and the restart prompt.
- `ledger/ledger.md`: one row per result (older rows in `part-1` to `part-5`). `scripts/ledger-json.py` turns them into `ledger.json`.
- `ledger/simple.json`: each result explained for a 12-year-old, written ahead and read against the row. Add one with every new row (`len` is the claim's length, `title` is the plain title the app and site show, no jargon); without it the page asks a model live, which is slow and sometimes fails.
- `ledger/discoveries.json`: results that are new or reported. The site hero and the app read it from GitHub, so add a row there too.
- `ledger/fields.json`: one question per Fieldbook field (92); `scripts/fields-page.py` writes the landing's atlas and numbers from it.
- `math/landing/claims.json`, `biology/landing/claims.json`: each lab page's claims; `scripts/claims-page.py` writes them into the page. Edit the JSON, not the marked blocks.
- `landing/`: the site. `brand/`: mark, tokens, diagrams, all written by `scripts/brand.py` (see `brand/BRAND.md`). `macos/`: the app.

## The loop

Loop handoffs live in `docs/LOOP-HANDOFF.md`: the research loop and the app loop (`/loop until a+ app.`). Each has its restart prompt there.

## Rules

- Claim levels, never blurred: observed, written, machine-checked, literature. A finite check is never a proof.
- Two methods that share no code must agree. Search the literature before calling anything new.
- Lanes stay at the root and published files keep their paths: OEIS entries link straight to them, and GitHub does not redirect a moved file.
- Called Noema until 2026-12-13. Never create a new `nulljosh/noema` repo, or the old links break. The Lean file keeps the old name because `verification.json` records its hash.
- No daemons, no automatic model calls. Downloads go to the scratchpad, not Git.

## Ship

- Push to `main`; CI runs one workflow per lane. Wait for green (`cs` takes about 10 minutes).
- A push does not deploy. `./deploy.sh` tests every lane, builds `dist/` and deploys. `worker.js` redirects the old noema and evidna domains.
- When a result changes, check the landing and proofs pages still say what the ledger says.

## This iMac

8 GB and a Fusion drive. One compute job at a time under `nice -n 20`. Check `memory_pressure` first, and never run one beside Godot, Chrome automation or another heavy session.
