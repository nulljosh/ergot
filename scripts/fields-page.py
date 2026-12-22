#!/usr/bin/env python3
"""The field atlas and the three numbers on the landing page, written from the ledger so the page cannot say more than it holds.

ledger/fields.json has one row per Fieldbook field: domain, field, lane (or null), question, what it is checked against.
This fills the blocks between <!-- atlas --> and <!-- facts --> marks in landing/index.html.

python3 scripts/fields-page.py          write the blocks
python3 scripts/fields-page.py --check  exit 1 if the page is stale
"""
import html
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PAGE = ROOT / 'landing/index.html'
REPO = 'https://github.com/nulljosh/ergot/tree/main/'
BOOK = 'https://fieldbook.jaybulb.com/#'


def slug(s):
    """Fieldbook's own anchor for a field."""
    return re.sub(r'(^-|-$)', '', re.sub(r'[^a-z0-9]+', '-', s.lower()))


def fields():
    return json.loads((ROOT / 'ledger/fields.json').read_text())['fields']


def atlas(rows):
    out = []
    for dom in dict.fromkeys(r[0] for r in rows):
        mine = [r for r in rows if r[0] == dom]
        live = sum(1 for r in mine if r[2])
        items = []
        for _, name, lane, ask, src in mine:
            e = html.escape
            tag = '<a class="st on" href="%s%s">First result</a>' % (REPO, lane) if lane else '<span class="st">Question set</span>'
            items.append('<li><a class="fn" href="%s%s">%s</a><p>%s</p><small>Checked against %s</small>%s</li>' % (BOOK, slug(name), e(name), e(ask), e(src), tag))
        out.append('<details class="spec dom" name="dom"><summary><span>%s</span><small>%d of %d started</small></summary><ul class="qs">%s</ul></details>'
                   % (html.escape(dom), live, len(mine), ''.join(items)))
    return '\n      '.join(out)


def facts(rows):
    led = json.loads((ROOT / 'ledger/ledger.json').read_text())['rows']
    proved = sum(1 for r in led if r['kind'] == 'machine-checked')
    live = sum(1 for r in rows if r[2])
    cell = '<div><dt>%s</dt><dd>%s</dd></div>'
    return ''.join([cell % ('results in the ledger', len(led)), cell % ('checked by a proof assistant', proved),
                    cell % ('fields started', '%d<small>of %d</small>' % (live, len(rows)))])


def page():
    rows = fields()
    text = PAGE.read_text()
    for name, body in (('atlas', atlas(rows)), ('facts', facts(rows))):
        a, b = '<!-- %s -->' % name, '<!-- /%s -->' % name
        if a not in text or b not in text:
            sys.exit('landing/index.html has no %s block' % name)
        text = text[:text.index(a) + len(a)] + body + text[text.index(b):]
    return text


if __name__ == '__main__':
    text = page()
    if '--check' in sys.argv:
        sys.exit(0 if PAGE.read_text() == text else 'the landing is stale: run scripts/fields-page.py')
    PAGE.write_text(text)
