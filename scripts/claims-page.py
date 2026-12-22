#!/usr/bin/env python3
"""The claims on each lab's landing page, written from its claims.json so the page cannot say more than the ledger holds.

<lab>/landing/claims.json has one row per claim: id, claim, domain, bound, level, source.
This fills the block between <!-- claim:ID --> and <!-- /claim:ID --> marks in <lab>/landing/index.html.

python3 scripts/claims-page.py          write the blocks
python3 scripts/claims-page.py --check  exit 1 if a page is stale
"""
import html
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LABS = ('math', 'biology')
LEVELS = ('observed', 'written', 'machine-checked', 'literature')
KEYS = {'id', 'claim', 'domain', 'bound', 'level', 'source'}
MARK = re.compile(r'(<!-- claim:([a-z0-9-]+) -->)(.*?)(<!-- /claim:\2 -->)', re.S)


def claims(lab):
    rows = json.loads((ROOT / lab / 'landing/claims.json').read_text())['claims']
    for r in rows:
        if set(r) != KEYS or not all(r.values()) or r['level'] not in LEVELS:
            sys.exit('%s/landing/claims.json has a bad row: %s' % (lab, r.get('id')))
    return {r['id']: r for r in rows}


def block(r):
    e = html.escape
    return '%s<br><small>%s · %s · %s · <a href="%s">Source</a></small>' % (
        e(r['claim']), e(r['level'].capitalize()), e(r['domain']), e(r['bound']), e(r['source']))


def render(lab, text, rows):
    marked = [m.group(2) for m in MARK.finditer(text)]
    if sorted(marked) != sorted(rows):
        sys.exit('%s/landing/index.html and claims.json list different claims' % lab)
    return MARK.sub(lambda m: m.group(1) + block(rows[m.group(2)]) + m.group(4), text)


if __name__ == '__main__':
    for lab in LABS:
        page = ROOT / lab / 'landing/index.html'
        old = page.read_text()
        new = render(lab, old, claims(lab))
        if '--check' not in sys.argv:
            page.write_text(new)
        elif old != new:
            sys.exit('%s/landing/index.html is stale: run scripts/claims-page.py' % lab)
