#!/usr/bin/env python3
"""The fraction-and-percentage check, one field at a time: does every field get its own arithmetic wrong equally often?

This is test 1 of docs/research/THEORY.md, and its rules were committed before any abstract was fetched. An abstract
that prints "12/40 (35%)" can be checked against itself. `percents.py` found 387 such pairs wrong among 15,347 in
randomized-trial abstracts (2.52%). The prediction: in papers that are not trials, sorted by field, the share is
within a factor of two of that, in every field.

    python3 fields.py fetch cardiovascular-system DIR     download that field's abstracts into DIR (not Git)
    python3 fields.py measure cardiovascular-system DIR   count, and write fields/cardiovascular-system.json
    python3 fields.py table                               every field measured so far, with its verdict

The pairs are found by percents.py, unchanged. Each pair is then judged twice: by percents.py in floating point and
here in exact fractions. The two must agree on every pair.
"""
import http.client
import json
import math
import sys
import time
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from decimal import Decimal
from fractions import Fraction
from pathlib import Path

import percents

HERE = Path(__file__).resolve().parent
EUTILS = 'https://eutils.ncbi.nlm.nih.gov/entrez/eutils/'
BASE_FLAGGED, BASE_PAIRS = 387, 15347   # randomized-trial abstracts 2015 to 2024, ledger row 2026-10-26-medicine-4
LOW, HIGH = Fraction(BASE_FLAGGED, BASE_PAIRS) / 2, Fraction(BASE_FLAGGED, BASE_PAIRS) * 2
MIN_PAIRS = 500                         # fewer pairs than this is no test
YEARS = (2024, 2023, 2022)              # up to 10,000 abstracts a year, the newest first, as PubMed returns them

# Fieldbook field -> PubMed query. Major MeSH topics, so a paper is in a field only when the field is its subject.
FIELDS = {
    'cardiovascular-system': ('Cardiovascular system', '"Cardiovascular Diseases"[majr]'),
    'respiratory-system': ('Respiratory system', '"Respiratory Tract Diseases"[majr]'),
    'digestive-system': ('Digestive system', '"Digestive System Diseases"[majr]'),
    'nervous-system': ('Nervous system', '"Nervous System Diseases"[majr]'),
    'integumentary-system': ('Integumentary system', '"Skin Diseases"[majr]'),
    'skeletal-system': ('Skeletal system', '"Bone Diseases"[majr]'),
    'muscular-system': ('Muscular system', '"Muscular Diseases"[majr]'),
    'endocrine-system': ('Endocrine system', '"Endocrine System Diseases"[majr]'),
    'urinary-system': ('Urinary system', '"Urologic Diseases"[majr]'),
    'reproductive-system': ('Reproductive system', '"Genital Diseases"[majr] OR "Reproduction"[majr]'),
    'lymphatic-and-immune-system': ('Lymphatic and immune system', '"Immune System Diseases"[majr]'),
    'psychology': ('Psychology', '"Mental Disorders"[majr] OR "Behavior"[majr]'),
    'nutrition': ('Nutrition', '"Nutritional Physiological Phenomena"[majr]'),
    'zoology': ('Zoology', '"Animal Diseases"[majr]'),
    'agriculture': ('Agriculture', '"Agriculture"[majr]'),
    'epidemiology-and-public-health': ('Epidemiology and public health', '"Public Health"[majr]'),
    'virology': ('Virology', '"Virus Diseases"[majr]'),
    'microbiology': ('Microbiology', '"Bacterial Infections"[majr]'),
    'genetics': ('Genetics', '"Genetic Diseases, Inborn"[majr]'),
    'ecology': ('Ecology', '"Ecosystem"[majr]'),
}

# The test is the first ten of these that give at least MIN_PAIRS pairs, in this order, then the rest of FIELDS in its order.
ORDER = ('cardiovascular-system', 'respiratory-system', 'digestive-system', 'nervous-system', 'integumentary-system', 'psychology', 'nutrition',
         'zoology', 'agriculture', 'epidemiology-and-public-health')


def term(query, year):
    """One field, one year, with an abstract, and never a randomized trial: those set the baseline."""
    return '(%s) AND hasabstract AND %d[dp] NOT randomized controlled trial[pt]' % (query, year)


def exact_ok(x, n, printed):
    """Does some rounding of 100 x / n to the printed decimals give the printed number? Exact arithmetic only."""
    shown = Decimal(printed)
    scale = 10 ** max(0, -shown.as_tuple().exponent)
    target = Fraction(shown) * scale
    exact = Fraction(100 * x * scale, n)
    return target in (math.floor(exact), math.ceil(exact))


def wilson(k, n, z=1.959964):
    """The 95% Wilson interval for k of n."""
    if n == 0:
        return 0.0, 1.0
    p = k / n
    mid = (p + z * z / (2 * n)) / (1 + z * z / n)
    half = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / (1 + z * z / n)
    return max(0.0, mid - half), min(1.0, mid + half)


def design_effect(counts):
    """How much wider the interval must be because pairs in one abstract go wrong together: the variance of the
    rate between abstracts over its binomial variance, never below 1. counts holds (flagged, pairs) per abstract."""
    m, n, k = len(counts), sum(c[1] for c in counts), sum(c[0] for c in counts)
    if m < 2 or k in (0, n):
        return 1.0
    p = k / n
    between = m / (m - 1) * sum((f - p * t) ** 2 for f, t in counts) / (n * n)
    return max(1.0, between / (p * (1 - p) / n))


def interval(flagged, pairs, effect=1.0):
    """The Wilson interval on counts shrunk by the design effect."""
    return wilson(flagged / effect, pairs / effect)


def verdict(flagged, pairs, effect=1.0):
    """'for' when the whole interval is inside the band, 'against' when it is wholly outside, else 'unclear'."""
    if pairs < MIN_PAIRS:
        return 'no test'
    lo, hi = interval(flagged, pairs, effect)
    if LOW <= lo and hi <= HIGH:
        return 'for'
    if hi < LOW or lo > HIGH:
        return 'against'
    return 'unclear'


def measure(abstracts):
    """Counts for a {pmid: text} map. Raises if the two ways of judging a pair ever disagree."""
    pairs = flagged = 0
    rows, counts = [], []
    for pmid in sorted(abstracts):
        before = (flagged, pairs)
        for x, n, printed, snippet in percents.pairs(abstracts[pmid]):
            pairs += 1
            ok = percents.consistent(x, n, printed)
            if ok != exact_ok(x, n, printed):
                raise ValueError('the two checks disagree on %d/%d (%s%%), PMID %s' % (x, n, printed, pmid))
            if not ok:
                flagged += 1
                rows.append({'pmid': pmid, 'x': x, 'n': n, 'printed': printed, 'exact': round(100 * x / n, 3), 'snippet': ' '.join(snippet.split())})
        if pairs > before[1]:
            counts.append((flagged - before[0], pairs - before[1]))
    effect = design_effect(counts)
    lo, hi = interval(flagged, pairs, effect)
    return {'abstracts': len(abstracts), 'with_pairs': len(counts), 'pairs': pairs, 'flagged': flagged,
            'rate': round(flagged / pairs, 5) if pairs else None, 'design_effect': round(effect, 3),
            'interval': [round(lo, 5), round(hi, 5)], 'verdict': verdict(flagged, pairs, effect), 'rows': rows}


def _get(url, body=None):
    """One request, kept under NCBI's 3 a second without a key. A busy server gets three more tries, each slower."""
    for wait in (0.4, 5, 20, 60):
        time.sleep(wait)
        try:
            with urllib.request.urlopen(url, body, timeout=120) as response:
                return response.read()
        except (OSError, http.client.HTTPException) as error:  # URLError, HTTPError, timeouts and cut-off replies
            last = error
    raise last


def fetch(slug, folder):
    """Download the field's abstracts, a year at a time, into folder/slug.json. Returns how many."""
    out = {}
    for year in YEARS:
        query = urllib.parse.urlencode({'db': 'pubmed', 'term': term(FIELDS[slug][1], year), 'retmax': 10000, 'retmode': 'json', 'sort': 'pub_date', 'tool': 'ergot'})
        ids = json.loads(_get(EUTILS + 'esearch.fcgi?' + query))['esearchresult']['idlist']
        for i in range(0, len(ids), 200):
            body = urllib.parse.urlencode({'db': 'pubmed', 'id': ','.join(ids[i:i + 200]), 'retmode': 'xml', 'tool': 'ergot'}).encode()
            for art in ET.fromstring(_get(EUTILS + 'efetch.fcgi', body)).iter('PubmedArticle'):
                out[art.findtext('.//PMID')] = ' '.join(''.join(a.itertext()) for a in art.iter('AbstractText'))
        print(slug, year, len(ids), 'ids,', len(out), 'abstracts so far', flush=True)
    Path(folder).mkdir(parents=True, exist_ok=True)
    (Path(folder) / (slug + '.json')).write_text(json.dumps(out))
    return len(out)


def table():
    rows = []
    for path in sorted((HERE / 'fields').glob('*.json')):
        r = json.loads(path.read_text())
        rows.append('%-32s %6d abstracts %6d pairs %4d flagged  %.2f%% (%.2f to %.2f)  %s' % (
            r['field'], r['abstracts'], r['pairs'], r['flagged'], 100 * r['rate'], 100 * r['interval'][0], 100 * r['interval'][1], r['verdict']))
    return '\n'.join(rows)


if __name__ == '__main__':
    if sys.argv[1:2] == ['fetch']:
        fetch(sys.argv[2], sys.argv[3])
    elif sys.argv[1:2] == ['measure']:
        slug = sys.argv[2]
        result = measure(json.loads((Path(sys.argv[3]) / (slug + '.json')).read_text()))
        result = {'field': FIELDS[slug][0], 'query': FIELDS[slug][1], 'years': list(YEARS), **result}
        (HERE / 'fields').mkdir(exist_ok=True)
        (HERE / 'fields' / (slug + '.json')).write_text(json.dumps(result, indent=1) + '\n')
        print({k: v for k, v in result.items() if k != 'rows'})
    else:
        print('band: %.2f%% to %.2f%%' % (100 * LOW, 100 * HIGH))
        print(table())
