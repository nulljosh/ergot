"""Test 2 of the same-mistake guess: does the rate of fraction-against-percentage slips in PubMed abstracts move
with the year, or with wording that marks help from a language model? Rules are in docs/research/THEORY.md and
were committed before any outcome was read.

    python3 slips.py harvest DIR               stream every PubMed bulk file of the test into DIR (not Git), resumable
    python3 slips.py harvest DIR 1216 1334     the same for files n1216 to n1334 only
    python3 slips.py power DIR                 pairs and marker share by year. Never says whether a pair matches
    python3 slips.py analyse DIR               the verdicts, written to medicine/slips/result.json
    python3 slips.py blind DIR KEYFILE         40 shuffled flags to read by hand, the arm of each hidden in KEYFILE

analyse and blind show outcomes, so both refuse to run until every file is harvested.
The pair extractor is percents.py, unchanged. Every pair is judged twice (percents.consistent and fields.exact_ok).
"""
import gzip
import hashlib
import http.client
import json
import math
import random
import re
import sys
import time
import urllib.request
import xml.etree.ElementTree as ET
from collections import defaultdict
from pathlib import Path

import fields
import percents

HERE = Path(__file__).parent
BULK = 'https://ftp.ncbi.nlm.nih.gov/pubmed/baseline/pubmed26n%04d.xml.gz'
FILES = ((1216, 1334), (1020, 1120), (1121, 1215))    # the bulk files of the test, in the order fixed in THEORY.md
MARKERS = frozenset(w['word'] for w in json.loads((HERE / 'markers.json').read_text())['words'])
ERA, BEFORE = (2024, 2025), (2020, 2021)
TIME_BAND = (0.87, 1.15)    # T2a: slip rate in ERA over slip rate in BEFORE
WORDING_BAND = (0.75, 1.33)  # T2b: marked over unmarked abstracts in ERA; T2c: marked in ERA over all of BEFORE; within journal
Z = 1.959964

# Words that make "3/4" a label, a score or a dilution and not a count of people. From the flags read in test 1.
LABELS = frozenset('''grade grades stage stages phase phases day days week weeks month months type types class classes
score scores zone zones level levels cytokeratin ck serovar serovars serotype serotypes genotype genotypes titer titers
titre titres dilution dilutions acuity bcva va vision nyha asa ecog figo ats vd isup gleason cin hpv ratio
below above than'''.split())
ABOUT = frozenset('nearly almost about approximately roughly around over under'.split())


def pairs(text):
    """percents.pairs again, with where each one starts and whether it was written with a slash."""
    for index, (pattern, gx, gn, gp) in enumerate(percents.PATTERNS):
        for m in pattern.finditer(text):
            x, n, printed = int(m.group(gx)), int(m.group(gn)), m.group(gp)
            if 1 < n and x <= n:
                yield x, n, printed, m.start(), index == 0


def notation(text, start, n):
    """Is this slash fraction a label, a threshold or a spoken fraction? Looks only at what comes before it."""
    before = text[:start].rstrip()
    if before[-1:] in '<>≤≥':
        return True
    word = re.search(r'([A-Za-z][A-Za-z-]*)$', before)
    if not word:
        return False
    token = word.group(1)
    if token.lower() in LABELS:
        return True
    if token.isupper() and 2 <= len(token) <= 6 and n <= 10:
        return True
    return token.lower() in ABOUT and n <= 10


def read(text):
    """One abstract's pairs as [x, n, printed, ok, dropped, snippet]. Raises if the two judgements disagree."""
    out = []
    for x, n, printed, start, slash in pairs(text):
        ok = percents.consistent(x, n, printed)
        if ok != fields.exact_ok(x, n, printed):
            raise ValueError('the two checks disagree on %d/%d (%s%%)' % (x, n, printed))
        dropped = slash and notation(text, start, n)
        out.append([x, n, printed, ok, dropped, '' if ok else ' '.join(text[max(0, start - 60):start + 40].split())])
    return out


def marks(text):
    """The marker words in an abstract."""
    return sorted(MARKERS & set(re.findall(r'[a-z]+', text.lower())))


def articles(stream):
    """Each PubMed record in a bulk XML stream as a small dict; memory stays flat."""
    context = ET.iterparse(stream, events=('start', 'end'))
    _, root = next(context)
    for event, art in context:
        if event != 'end' or art.tag != 'PubmedArticle':
            continue
        date = art.find('./MedlineCitation/Article/Journal/JournalIssue/PubDate')
        year = '' if date is None else (date.findtext('Year') or (date.findtext('MedlineDate') or '')[:4])
        yield {
            'pmid': art.findtext('./MedlineCitation/PMID'),
            'year': int(year) if year.isdigit() else 0,
            'journal': art.findtext('./MedlineCitation/MedlineJournalInfo/NlmUniqueID') or '',
            'authors': len(art.findall('./MedlineCitation/Article/AuthorList/Author')),
            'trial': any(t.text == 'Randomized Controlled Trial' for t in art.iter('PublicationType')),
            'text': ' '.join(''.join(a.itertext()) for a in art.findall('./MedlineCitation/Article/Abstract/AbstractText')),
        }
        root.clear()


def digest(stream, number):
    """One bulk file as lines for its .jsonl: a header of abstracts and marked abstracts by year, then every
    abstract that has a pair."""
    years, lines = defaultdict(lambda: [0, 0]), []
    for a in articles(stream):
        if not a['text']:
            continue
        found = marks(a['text'])
        years[a['year']][0] += 1
        years[a['year']][1] += bool(found)
        got = read(a['text'])
        if got:
            lines.append({'pmid': a['pmid'], 'year': a['year'], 'journal': a['journal'], 'authors': a['authors'],
                          'trial': a['trial'], 'marks': found, 'pairs': got})
    return [{'file': number, 'years': {str(y): v for y, v in sorted(years.items())}}] + lines


def _download(url, path):
    """The file, checked against NCBI's own md5. A cut-off or busy reply gets three more tries."""
    for wait in (0, 10, 40, 120):
        time.sleep(wait)
        try:
            data = urllib.request.urlopen(url, timeout=300).read()
            want = urllib.request.urlopen(url + '.md5', timeout=60).read().decode().split()[-1]
            if hashlib.md5(data).hexdigest() == want:
                path.write_bytes(data)
                return
            last = ValueError('md5 mismatch for ' + url)
        except (OSError, http.client.HTTPException) as error:
            last = error
    raise last


def harvest(folder, first, last):
    """Stream bulk files first..last into folder/NNNN.jsonl, skipping those already done. Prints counts only."""
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    for number in range(first, last + 1):
        out = folder / ('%04d.jsonl' % number)
        if out.exists():
            continue
        raw = folder / 'bulk.xml.gz'
        _download(BULK % number, raw)
        with gzip.open(raw) as stream:
            lines = digest(stream, number)
        raw.unlink()
        tmp = folder / 'part.tmp'
        tmp.write_text('\n'.join(json.dumps(line, ensure_ascii=False) for line in lines) + '\n')
        tmp.rename(out)
        print(number, sum(v[0] for v in lines[0]['years'].values()), 'abstracts', len(lines) - 1, 'with pairs', flush=True)


def missing(folder):
    """The test's bulk files not harvested yet, in reading order."""
    return [number for first, last in FILES for number in range(first, last + 1)
            if not (Path(folder) / ('%04d.jsonl' % number)).exists()]


def load(folder):
    """Every harvested abstract once, and the per-year abstract counts."""
    seen, years = {}, defaultdict(lambda: [0, 0])
    for path in sorted(Path(folder).glob('[0-9]*.jsonl')):
        with path.open() as lines:
            for y, v in json.loads(next(lines))['years'].items():
                years[int(y)][0] += v[0]
                years[int(y)][1] += v[1]
            for line in lines:
                record = json.loads(line)
                seen[record['pmid']] = record
    return list(seen.values()), years


def counts(record):
    """(flagged, pairs) for one abstract, after the notation rule."""
    kept = [p for p in record['pairs'] if not p[4]]
    return sum(1 for p in kept if not p[3]), len(kept)


def rate(records):
    """Pooled slip rate, its cluster-robust variance, flagged and pairs. Abstracts are the clusters."""
    each = [c for c in map(counts, records) if c[1]]
    k, n, m = sum(c[0] for c in each), sum(c[1] for c in each), len(each)
    if not n or m < 2:
        return 0.0, 0.0, k, n
    p = k / n
    return p, m / (m - 1) * sum((f - p * t) ** 2 for f, t in each) / (n * n), k, n


def ratio(top, bottom):
    """Rate ratio of two groups of abstracts with a 95% interval on the log scale."""
    (p1, v1, k1, n1), (p0, v0, k0, n0) = rate(top), rate(bottom)
    if not (p1 and p0):
        return None
    r, se = p1 / p0, math.sqrt(v1 / p1 ** 2 + v0 / p0 ** 2)
    return {'ratio': round(r, 4), 'interval': [round(r * math.exp(-Z * se), 4), round(r * math.exp(Z * se), 4)],
            'top': [k1, n1], 'bottom': [k0, n0]}


def mantel_haenszel(strata):
    """Risk ratio over strata of (a, n1, b, n0): cases and totals, exposed then unexposed. Greenland-Robins interval."""
    num = den = var = 0.0
    for a, n1, b, n0 in strata:
        t = n1 + n0
        if n1 and n0:
            num += a * n0 / t
            den += b * n1 / t
            var += (n1 * n0 * (a + b) - a * b * t) / (t * t)
    if not (num and den):
        return None
    r, se = num / den, math.sqrt(var / (num * den))
    return {'ratio': round(r, 4), 'interval': [round(r * math.exp(-Z * se), 4), round(r * math.exp(Z * se), 4)]}


def within_journal(exposed, unexposed):
    """Abstracts with a slip, one group against the other, within journal and number of pairs. Also how many
    strata hold both groups, since only those say anything."""
    strata = defaultdict(lambda: [0, 0, 0, 0])
    for side, group in ((0, exposed), (2, unexposed)):
        for record in group:
            flagged, kept = counts(record)
            if kept:
                cell = strata[(record['journal'], min(kept, 3))]
                cell[side] += flagged > 0
                cell[side + 1] += 1
    return mantel_haenszel(strata.values()), sum(1 for a, n1, b, n0 in strata.values() if n1 and n0)


def two_ways(exposed, unexposed):
    """The within-journal ratio, the plain ratio, and the verdict: 'unclear' when the second contradicts the first."""
    within, informative = within_journal(exposed, unexposed)
    crude = ratio(exposed, unexposed)
    first = verdict(within and within['interval'], WORDING_BAND)
    if crude and first in ('for', 'against') and verdict(crude['interval'], WORDING_BAND) not in (first, 'unclear'):
        first = 'unclear'
    return {'within_journal': within, 'strata_with_both': informative, 'crude': crude, 'verdict': first}


def verdict(interval, band):
    """'for' when the whole interval is inside the band, 'against' when it is wholly outside, else 'unclear'."""
    if interval is None:
        return 'no test'
    lo, hi = interval
    if band[0] <= lo and hi <= band[1]:
        return 'for'
    if hi < band[0] or lo > band[1]:
        return 'against'
    return 'unclear'


def analyse(folder):
    """Everything the test reports, as one dict."""
    records, years = load(folder)
    by_year = defaultdict(list)
    for record in records:
        by_year[record['year']].append(record)
    era = [r for y in ERA for r in by_year[y]]
    before = [r for y in BEFORE for r in by_year[y]]
    marked, plain = [r for r in era if r['marks']], [r for r in era if not r['marks']]
    time_ratio = ratio(era, before)
    a = verdict(time_ratio and time_ratio['interval'], TIME_BAND)
    b, c = two_ways(marked, plain), two_ways(marked, before)
    verdicts = (a, b['verdict'], c['verdict'])
    table = []
    for year in sorted(y for y in by_year if 2019 <= y <= 2026):
        p, v, k, n = rate(by_year[year])
        tp, tv, tk, tn = rate([r for r in by_year[year] if r['trial']])
        table.append({'year': year, 'abstracts': years[year][0], 'marked_share': round(years[year][1] / max(1, years[year][0]), 4),
                      'pairs': n, 'flagged': k, 'rate': round(p, 5), 'se': round(math.sqrt(v), 5),
                      'trials': {'pairs': tn, 'flagged': tk, 'rate': round(tp, 5), 'se': round(math.sqrt(tv), 5)}})
    by_words = defaultdict(list)    # era abstracts by number of marker words; shown, not judged
    for record in era:
        by_words[len(record['marks'])].append(record)
    words = {str(count): dict(zip(('flagged', 'pairs'), rate(group)[2:])) for count, group in sorted(by_words.items())}
    dropped = sum(1 for r in records for p in r['pairs'] if p[4])
    return {'files': len(list(Path(folder).glob('[0-9]*.jsonl'))), 'abstracts_with_pairs': len(records), 'pairs_dropped_as_notation': dropped,
            'years': table, 'marker_words': words, 'T2a_time': dict(time_ratio or {}, verdict=a), 'T2b_marked_against_unmarked': b, 'T2c_marked_against_before': c,
            'guess': 'goes forward' if set(verdicts) == {'for'} else 'dropped' if 'against' in verdicts else 'stays a guess'}


def power(folder):
    """Pairs and marker share by year. Nothing here depends on whether a pair matches."""
    records, years = load(folder)
    tally = defaultdict(lambda: [0, 0, 0])
    for record in records:
        kept = sum(1 for p in record['pairs'] if not p[4])
        tally[record['year']][0] += kept
        tally[record['year']][1] += kept * bool(record['marks'])
        tally[record['year']][2] += 1
    for year in sorted(y for y in tally if 2019 <= y <= 2026):
        print(year, years[year][0], 'abstracts, marked %.3f,' % (years[year][1] / max(1, years[year][0])),
              tally[year][2], 'with pairs,', tally[year][0], 'pairs,', tally[year][1], 'in marked abstracts')


def blind(folder, keyfile, each=20, seed='test-2'):
    """Print 20 flags from marked and 20 from unmarked era abstracts, shuffled, without saying which is which."""
    records, _ = load(folder)
    rng = random.Random(seed)
    picks = []
    for want in (True, False):
        pool = sorted((r['pmid'], i) for r in records if r['year'] in ERA and bool(r['marks']) == want
                      for i, p in enumerate(r['pairs']) if not p[3] and not p[4])
        picks += [(pmid, i, want) for pmid, i in rng.sample(pool, min(each, len(pool)))]
    rng.shuffle(picks)
    by_pmid = {r['pmid']: r for r in records}
    Path(keyfile).write_text(json.dumps([[n + 1, pmid, i, want] for n, (pmid, i, want) in enumerate(picks)]))
    for n, (pmid, i, _) in enumerate(picks):
        x, total, printed, _, _, snippet = by_pmid[pmid]['pairs'][i]
        print('%2d  %d/%d printed %s exact %.3f | %s' % (n + 1, x, total, printed, 100 * x / total, snippet))


if __name__ == '__main__':
    command, folder = sys.argv[1], sys.argv[2]
    if command in ('analyse', 'blind') and missing(folder):
        sys.exit('%d files still to harvest, so no outcome is shown. Run: python3 slips.py harvest %s' % (len(missing(folder)), folder))
    if command == 'harvest':
        for first, last in [(int(sys.argv[3]), int(sys.argv[4]))] if len(sys.argv) > 3 else FILES:
            harvest(folder, first, last)
    elif command == 'power':
        power(folder)
    elif command == 'blind':
        blind(folder, sys.argv[3])
    elif command == 'analyse':
        result = analyse(folder)
        (HERE / 'slips').mkdir(exist_ok=True)
        (HERE / 'slips' / 'result.json').write_text(json.dumps(result, indent=1) + '\n')
        print(json.dumps(result, indent=1))
