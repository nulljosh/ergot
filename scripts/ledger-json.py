#!/usr/bin/env python3
"""Every row of ledger/ledger.md and ledger/part-1..5.md as ledger/ledger.json, for the Mac app and the site.

python3 scripts/ledger-json.py          write ledger.json
python3 scripts/ledger-json.py --check  exit 1 if ledger.json is stale
"""
import html
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FILES = [f'ledger/part-{i}.md' for i in range(1, 6)] + ['ledger/ledger.md']

IDS = [  # kind, pattern, link
    ('oeis', r'\bA\d{6}\b', 'https://oeis.org/{}'),
    ('nct', r'\bNCT\d{8}\b', 'https://clinicaltrials.gov/study/{}'),
    ('pmc', r'\bPMC\d{5,8}\b', 'https://pmc.ncbi.nlm.nih.gov/articles/{}/'),
    ('pmid', r'(?<=PMID )\d{6,9}\b', 'https://pubmed.ncbi.nlm.nih.gov/{}/'),
    ('doi', r'\b10\.\d{4,9}/[^\s,;)]+[^\s,;).]', 'https://doi.org/{}'),
    ('arxiv', r'(?<=arXiv )\d{4}\.\d{4,5}\b', 'https://arxiv.org/abs/{}'),
]


# Words a cut title must not end on, so a shortened title still reads as a finished phrase.
DANGLING = (r'(?:and|or|but|with|for|from|to|of|in|on|at|by|as|the|an?|that|which|then|than|per|plus|vs|so|if'
            r'|when|while|where|its|their|it|is|are|was|were|has|have|had|not|no|only|also|after|before|over'
            r'|under|up|down|into|about|against|between|through|each|every|all|both|using|gives|give|still)')


# Claims no cut can shorten without changing what they say: a dropped range ("for n from 2 to 8"), a dropped "but",
# or nothing left to read. Written by hand, by how the claim starts. tests/test_ledger_json.py says when a row needs one.
SHORT = {
    'The four determinants in step 4 of the triangular ground-state proof':
        'The four determinants in step 4 of the triangular ground-state proof match a separate count for n = 2 to 8',
    'PP(177) search: ':
        'PP(177) search finds 6-state witnesses for nine other values from 179 to 189, none for 177',
    'Every decider here ':
        "Every decider here, run over bbchallenge's open lists for BB(2,5) and BB(6), settles none of them",
    'Predeclared BLOSUM62 rule scores 0.67':
        'Predeclared BLOSUM62 rule scores 0.67 balanced accuracy on 28 held-out ClinVar HBB records vs 0.50 for both baselines',
    'Flagged abstracts carry PubMed erratum links':
        'Flagged abstracts show no clear excess of PubMed erratum links against matched abstracts',
    'Adverse-event counting orders over 80,546':
        'Adverse-event counts over 80,546 studies: 28 serious totals in 26 trials exceed the sum of their terms',
}


def kind(level):
    """One of six claim classes, from the ledger's own words. The full wording stays in 'level'."""
    l = level.lower()
    if l.startswith(('computed', 'observed')) or 'floating point' in l:  # never stronger than the row says it is
        return 'observed'
    if 'machine-checked' in l or 'lean' in l and 'proved' in l:
        return 'machine-checked'
    if l.startswith('written') or 'written proof' in l or 'proved' in l:
        return 'written'
    if 'candidate' in l:
        return 'candidate'
    if l.startswith(('literature', 'reproduced')):
        return 'literature'
    if l.startswith(('observed', 'computed', 'machine-decided', 'exact')):
        return 'observed'
    return 'note'


def _end_cleanly(text):
    """Trim a cut title back to a word it can end on: no trailing joining word, no half-open bracket."""
    text = text.strip().rstrip(' ,;:.-')
    while True:
        m = re.search(r'(?i)[\s(]+' + DANGLING + r'$', text)
        if not m or m.start() < 40:
            break
        text = text[:m.start()].rstrip(' ,;:.-')
    if text.count('(') > text.count(')'):
        text = text[:text.rfind('(')].rstrip(' ,;:.-')
    while True:  # a list or a count cut off after a few characters says nothing
        tail = re.search(r'[,:] [^,:]{1,14}$', text)
        if not tail or tail.start() < 40:
            break
        text = text[:tail.start()]
    return text


def title(claim):
    """The claim's first sentence without its code, cut at a clause before 110 characters (140 if the
    first clause runs long), never mid-phrase and never with an ellipsis. A short label gives way to
    the next sentence."""
    for start, short in SHORT.items():
        if claim.startswith(start):
            return short
    plain = re.sub(r'\s*\([^()]*`[^()]*\)', '', claim).replace('`', '')
    parts = re.split(r'(?<=[a-z0-9)])\. (?=[A-Z])', plain, maxsplit=2)
    first = parts[1] if len(parts) > 1 and len(parts[0]) <= 40 and 'study' in parts[0] else parts[0]
    first = first.strip().rstrip('.')
    if len(first) > 110 and first[:110].rfind('. ') > 40:  # a sentence that starts with a symbol, such as zeta(s)
        first = first[:first[:110].rfind('. ')]
    if len(first) <= 110:
        return first
    for m in re.finditer(r'[:;] ', first[:110]):  # the part before a colon stands alone, so it needs no ellipsis
        if m.start() >= 25 and first[:m.start()].count('(') == first[:m.start()].count(')'):
            return first[:m.start()]
    for window in (110, 140):  # end on a clause, not mid-phrase; a long first clause may run to 140
        cuts = [m.start() for m in re.finditer(r'[,;:] | \(| - ', first[:window])
                if m.start() >= 40 and first[:m.start()].count('(') == first[:m.start()].count(')')]
        if cuts:
            return _end_cleanly(first[:cuts[-1]])
    return _end_cleanly(first[:110].rsplit(' ', 1)[0])


def ids(text):
    seen, out = set(), []
    for k, pat, link in IDS:
        for m in re.finditer(pat, text):
            v = m.group(0)
            if v not in seen:
                seen.add(v)
                out.append({'kind': k, 'id': v, 'url': link.format(v)})
    return out


def plain(out):
    """Put the everyday title and explanation from ledger/simple.json on each row. `len` guards against an id that now
    names another row: such a row keeps its technical title until someone writes it a plain one."""
    simple = json.loads((ROOT / 'ledger' / 'simple.json').read_text())
    for r in out:
        note = simple.get(r['id'])
        if note and note['len'] == len(r['claim'].encode('utf-16-le')) // 2:
            r['title'], r['plain'] = note['title'], note['text']
    return out


def rows():
    out = []
    for name in FILES:
        for line in (ROOT / name).read_text().splitlines():
            if not re.match(r'\| 20\d\d-\d\d-\d\d \|', line):
                continue
            cells = [c.strip().replace('\\|', '|') for c in line.strip().strip('|').split(' | ')]
            date, lane, claim, level, *mid = cells
            status = mid.pop() if mid else ''
            check, lit = (mid + ['', ''])[:2]
            out.append({'date': date, 'lane': lane, 'title': title(claim), 'claim': claim, 'level': level,
                        'kind': kind(level), 'check': check, 'literature': lit, 'status': status,
                        'ids': ids(' '.join(cells)), 'file': name})
    out.sort(key=lambda r: r['date'], reverse=True)  # stable: same-day rows keep ledger order
    seen = {}
    for r in out:
        base = f"{r['date']}-{r['lane']}"
        seen[base] = seen.get(base, 0) + 1
        r['id'] = f'{base}-{seen[base]}'
    return plain(out)


def proofs():
    """The plain-language proofs on the site, so the app shows the same words."""
    page = (ROOT / 'landing' / 'proofs' / 'index.html').read_text()
    clean = lambda h: html.unescape(re.sub(r'<[^>]+>', '', h)).strip()
    out, group = [], ''
    for label, article in re.findall(r'(?s)<p class="label"[^>]*>(.*?)</p>|<article class="proof">(.*?)</article>', page):
        if label:
            group = clean(label)
            continue
        text, refs = re.findall(r'(?s)<p>(.*?)</p>', article)
        out.append({'group': group, 'level': clean(re.search(r'class="lvl">(.*?)</p>', article)[1]),
                    'title': clean(re.search(r'<h3>(.*?)</h3>', article)[1]), 'text': clean(text),
                    'links': [{'name': clean(n), 'url': u} for u, n in re.findall(r'<a href="([^"]+)">(.*?)</a>', refs)]})
    return out


def build():
    r = rows()
    return {'about': 'Every row of the Ergot ledger (ledger.md and part-1 to part-5), newest first. '
                     'Generated by scripts/ledger-json.py; edit the ledger, never this file.',
            'count': len(r), 'rows': r, 'proofs': proofs()}


if __name__ == '__main__':
    text = json.dumps(build(), indent=1, ensure_ascii=False) + '\n'
    path = ROOT / 'ledger' / 'ledger.json'
    if '--check' in sys.argv:
        sys.exit(0 if path.exists() and path.read_text() == text else 'ledger.json is stale: run scripts/ledger-json.py')
    path.write_text(text)
    print(f'{len(build()["rows"])} rows -> ledger.json')
