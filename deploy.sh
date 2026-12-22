#!/bin/sh
# Test every lane, rebuild the shared site into dist/, deploy. Git pushes do not deploy.
set -eu
cd "$(dirname "$0")"
for lane in math cs physics chemistry medicine statistics astronomy information earth philosophy; do (cd $lane && python3 -m unittest discover -s tests); done
(cd biology && uv run python -m unittest discover -s tests && uv run evidna.py export-demo >/dev/null)
python3 scripts/ledger-json.py  # every ledger row as ledger.json, which the Mac app reads from GitHub
python3 scripts/ledger-page.py  # and as landing/ledger/
python3 scripts/fields-page.py  # the field atlas and the three numbers on the landing
python3 scripts/claims-page.py  # each lab's claims, from its claims.json
rm -rf dist &&mkdir -p dist/math dist/biology
cp -R landing/. dist/ && cp -R brand dist/brand && cp -R math/landing/. dist/math/ && cp math/WHITEPAPER.md math/docs/RESEARCH.md dist/math/ && cp -R biology/landing/. dist/biology/ && cp ledger/ledger.json ledger/simple.json dist/ledger/
env -u CLOUDFLARE_API_TOKEN npx --yes wrangler deploy
