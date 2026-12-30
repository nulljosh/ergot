#!/usr/bin/env python3
"""The claims ledger as a page: ledger/ledger.json becomes landing/ledger/index.html.

python3 scripts/ledger-page.py          write the page
python3 scripts/ledger-page.py --check  exit 1 if the page is stale
"""
import html
import json
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PAGE = ROOT / 'landing/ledger/index.html'
LANES = {'math': 'Math', 'cs': 'Computer science', 'physics': 'Physics', 'chemistry': 'Chemistry', 'biology': 'Biology', 'medicine': 'Medicine',
         'statistics': 'Statistics', 'astronomy': 'Astronomy', 'earth': 'Earth', 'information': 'Information', 'ai': 'AI', 'philosophy': 'Philosophy'}
KINDS = {'machine-checked': 'Computer-checked proof', 'written': 'Proof on paper', 'candidate': 'May be new', 'literature': 'Matches known work', 'observed': 'Seen in our checks', 'note': 'Note'}


def rich(text):
    """Ledger text as HTML: escaped, with `code` spans kept."""
    return re.sub(r'`([^`]+)`', r'<code>\1</code>', html.escape(text, quote=False))


def row(r):
    """One result. data-id and data-len are what the explain service needs to find the same row."""
    parts = [('In plain words', r.get('plain', '')), ('Exact claim', r['claim']), ('Evidence', r['level']), ('How it was checked', r['check']), ('Literature', r['literature']), ('Status', r['status'])]
    body = ''.join('<dt>%s</dt><dd>%s</dd>' % (k, rich(v)) for k, v in parts if v)
    links = ''.join('<a href="%s">%s</a>' % (html.escape(i['url']), html.escape(i['id'])) for i in r['ids'])
    return ('<details class="row" data-lane="%s" data-kind="%s" data-id="%s" data-len="%d"><summary><i class="lg" style="--g: url(../brand/glyphs/%s.svg)" aria-hidden="true"></i>'
            '<span class="rt">%s</span><span class="rk">%s</span></summary><dl>%s</dl>%s</details>'
            % (r['lane'], r['kind'], html.escape(r['id']), len(r['claim'].encode('utf-16-le')) // 2, r['lane'], rich(r['title'].replace('`', '')), KINDS[r['kind']], body, '<p class="src">%s</p>' % links if links else ''))


def options(names, seen):
    return ''.join('<option value="%s">%s</option>' % (k, v) for k, v in names.items() if k in seen)


def by_count(rows):
    """Field names, the busiest field first."""
    n = Counter(r['lane'] for r in rows)
    return {k: LANES[k] for k in sorted(LANES, key=lambda k: (-n[k], k))}


def page():
    rows = json.loads((ROOT / 'ledger/ledger.json').read_text())['rows']
    shell = (ROOT / 'landing/proofs/index.html').read_text()  # same head, nav and footer as the proofs page
    head, rest = shell.split('<main id="top">')
    foot = rest.split('</main>')[1]
    head = head.replace('<title>Ergot Proofs</title>', '<title>Ergot Ledger</title>').replace('href="./">Proofs', 'href="../proofs/">Proofs').replace('href="../ledger/"', 'href="./"')
    head = re.sub(r'(<meta name="description" content=")[^"]*', r'\g<1>Every claim the lab has made, with its evidence, its check and its status.', head)
    head = head.replace('</head>', '<link rel="stylesheet" href="ledger.css?v=3">\n<script src="ledger.js?v=2" defer></script>\n</head>')
    foot = foot.replace('href="./">Proofs', 'href="../proofs/">Proofs').replace('href="../ledger/"', 'href="./"')
    main = '''<main id="top">
<section class="hero"><div class="wrap center">
  <p class="label">%d results</p>
  <h1 class="display">The ledger</h1>
  <p class="lead">Every claim the lab has made, how strong the evidence is, and how it was checked. Tap a row to read it.</p>
</div></section>
<section class="sec"><div class="wrap">
  <form class="tools" role="search"><input type="search" name="q" placeholder="Search" aria-label="Search the ledger" autocomplete="off">
    <select name="lane" aria-label="Field"><option value="">All fields</option>%s</select>
    <select name="kind" aria-label="Evidence"><option value="">All evidence</option>%s</select></form>
  <p class="count" aria-live="polite"></p>
  <div class="rows">
%s
  </div>
</div></section>
</main>''' % (len(rows), options(by_count(rows), {r['lane'] for r in rows}), options(KINDS, {r['kind'] for r in rows}), '\n'.join(row(r) for r in rows))
    return head + main + foot


if __name__ == '__main__':
    text = page()
    if '--check' in sys.argv:
        sys.exit(0 if PAGE.exists() and PAGE.read_text() == text else 'the ledger page is stale: run scripts/ledger-page.py')
    PAGE.parent.mkdir(exist_ok=True)
    PAGE.write_text(text)
