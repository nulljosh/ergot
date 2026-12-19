#!/usr/bin/env python3
"""The claims on each lab's landing page: <lab>/landing/claims.json fills every <p data-claim="id"> in index.html.

python3 scripts/claims-page.py          write the pages
python3 scripts/claims-page.py --check  exit 1 if a page is stale
"""
import html
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LABS = ('math', 'biology')
FIELDS = {'id', 'claim', 'domain', 'bound', 'level', 'source'}
LEVELS = ('observed', 'written', 'machine-checked', 'literature')


def body(c):
    """One claim as the inside of its paragraph."""
    return '%s <small class="claim-meta">%s · %s · %s · <a href="%s">source</a></small>' % (
        html.escape(c['claim'], quote=False), c['level'].capitalize(), html.escape(c['domain'], quote=False),
        html.escape(c['bound'], quote=False), html.escape(c['source']))


def page(lab):
    folder = ROOT / lab / 'landing'
    claims = json.loads((folder / 'claims.json').read_text(encoding='utf-8'))['claims']
    text = (folder / 'index.html').read_text(encoding='utf-8')
    if sorted(c['id'] for c in claims) != sorted(re.findall(r'data-claim="([^"]*)"', text)):
        raise ValueError('%s: claims.json and index.html name different claims' % lab)
    for c in claims:
        if set(c) != FIELDS or not all(c.values()) or c['level'] not in LEVELS:
            raise ValueError('%s: bad claim %s' % (lab, c.get('id')))
        text, n = re.subn(r'(<p\b[^>]*\bdata-claim="%s"[^>]*>).*?(</p>)' % re.escape(c['id']),
                          lambda m: m[1] + body(c) + m[2], text, flags=re.S)
        if n != 1:
            raise ValueError('%s: claim %s needs one paragraph' % (lab, c['id']))
    return text


if __name__ == '__main__':
    for lab in LABS:
        path = ROOT / lab / 'landing/index.html'
        text = page(lab)
        if '--check' not in sys.argv:
            path.write_text(text, encoding='utf-8')
        elif path.read_text(encoding='utf-8') != text:
            sys.exit('the %s page is stale: run scripts/claims-page.py' % lab)
