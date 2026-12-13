# Ergot

Called Noema until 2026-12-13. The Lean file, its namespace and `verification.json` keep the old name because they record a checked hash. Never create a new `nulljosh/noema` repo: published OEIS links rely on the GitHub redirect.

One lab for all of STEM. Live lanes: `math/`, `cs/`, `physics/`, `chemistry/`, `medicine/`, `statistics/`, `biology/`, `astronomy/`, `earth/`, `information/`, `ai/`. New fields are listed in `roadmap.md` under Fields and get a folder only when a tick starts their first study. Each has its own short CLAUDE.md; read the side you touch.

- Claim levels, never blurred: observed, written, machine-checked, literature.
- `./deploy.sh` tests every lane, builds `dist/` (hub, `/math`, `/biology`) and deploys with wrangler. `worker.js` sends the old noema and evidna domains here. CI is one workflow per lane (`<lane>.yml`) in this repo's own `.github/workflows` (moved out of labs 2026-10-29).
- `macos/` is the Mac app over `ledger/discoveries.json` (see `macos/CLAUDE.md`); add a row there when a result is new or reported.
- Commit and push only `ergot/` paths; other sessions share this repo. No daemons, no automatic model calls.

## The loop

This iMac has 8 GB and a Fusion drive. Run one compute job at a time under `nice -n 20`, check `memory_pressure` first, and never alongside Godot renders, Chrome automation or a second heavy session (the Mac froze twice on 2026-12-10).


The live `/loop` is documented in `docs/LOOP-HANDOFF.md`: what it is, where things stand, what is next, and the restart prompt. Every tick follows its protocol and discovery gate and logs a row in `ledger/ledger.md`.
