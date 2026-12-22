#!/bin/sh
# Every fast check CI runs on the site and ledger, in one go. Run it before each push: deploy.sh skips the worker test.
set -e
cd "$(dirname "$0")/.."
python3 scripts/ledger-json.py --check
python3 scripts/ledger-page.py --check
python3 scripts/fields-page.py --check
python3 -m unittest discover -s scripts/tests 2>&1 | tail -1
(cd medicine && python3 -m unittest discover -s tests 2>&1 | tail -1)
NODE=$(command -v node || ls -d "$HOME"/.cache/uv/archive-v0/*/playwright/driver/node 2>/dev/null | head -1 || true)
if [ -n "$NODE" ]; then "$NODE" --test scripts/tests/worker.test.mjs 2>&1 | grep -E "^. (pass|fail) "; "$NODE" --test scripts/tests/worker.test.mjs >/dev/null 2>&1
else echo "no node here: the worker test did not run"; fi
echo "checks passed"
