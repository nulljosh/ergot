"""Seeded sample of the sign slips in registry-ci-sign.json, read against their papers.

    python3 signs.py draw REGISTRY_JSON OUT_JSON    # keep OUT_JSON outside the repo, in the scratchpad

The draw is fixed by the seed before any paper is read, and does not depend on the order the registry lists the
intervals. For each sampled trial it lists the RESULT and DERIVED PMIDs on ClinicalTrials.gov, and for each one with
an open PubMed Central full text, the places where the flipped limits appear together. The snippets only find the
numbers. Whether the paper prints the flip is for the reader to decide by hand.

Parked: the Salk report (AJPH 1955, PMID 14361811) and ISIS-2 have no open copy.
"""
import json
import random
import re
import sys
import time
import urllib.parse
import urllib.request

SEED, SIZE = 'signs-1', 10
CT = 'https://clinicaltrials.gov/api/v2/studies/%s?fields=ReferencesModule'
EUTILS = 'https://eutils.ncbi.nlm.nih.gov/entrez/eutils/'
PARKED = [
    {'paper': 'Salk polio field trial, AJPH 1955', 'pmid': '14361811', 'reason': 'no open copy'},
    {'paper': 'ISIS-2 aspirin trial', 'reason': 'no open copy'},
]


def draw(backed, size=SIZE, seed=SEED):
    """The seeded sample of the backed rows. Rows are sorted first, so the order they arrive in does not matter."""
    rows = sorted(backed, key=lambda r: json.dumps(r, sort_keys=True))
    return random.Random(seed).sample(rows, size)


def limits(row):
    """The flipped interval's two limits as a paper would print them, with the most decimals either posted limit has."""
    places = max(len(s.split('.')[1]) if '.' in s else 0 for s in row['ci'])
    return ['%.*f' % (places, v) for v in row['flipped']]


def beside(text, words, window=200):
    """Snippets where every word appears within window characters of an occurrence of the first. Finds numbers only."""
    def find(word):
        return re.compile(r'(?<![\w.])' + re.escape(word) + r'(?![\d])')
    out = []
    for m in find(words[0]).finditer(text):
        near = text[max(0, m.start() - window): m.end() + window]
        if all(find(w).search(near) for w in words[1:]):
            out.append(' '.join(near.split()))
    return out


def _open(url):
    time.sleep(0.4)
    with urllib.request.urlopen(url, timeout=120) as response:
        return response.read()


def references(nct):
    """(PMID, type) for the RESULT and DERIVED references a trial lists on ClinicalTrials.gov."""
    study = json.loads(_open(CT % nct))
    refs = study.get('protocolSection', {}).get('referencesModule', {}).get('references', [])
    return [(r['pmid'], r['type']) for r in refs if r.get('type') in ('RESULT', 'DERIVED') and r.get('pmid')]


def pmcid(pmid):
    """The PMC id of a PubMed record, or None when PMC has no open full text for it."""
    query = urllib.parse.urlencode({'dbfrom': 'pubmed', 'db': 'pmc', 'id': pmid, 'retmode': 'json', 'tool': 'ergot'})
    for linkset in json.loads(_open(EUTILS + 'elink.fcgi?' + query)).get('linksets', []):
        for db in linkset.get('linksetdbs', []):
            if db.get('dbto') == 'pmc' and db.get('links'):
                return 'PMC' + str(db['links'][0])
    return None


def full_text(pmc):
    """The PMC article as XML text."""
    query = urllib.parse.urlencode({'db': 'pmc', 'id': pmc.replace('PMC', ''), 'retmode': 'xml', 'tool': 'ergot'})
    return _open(EUTILS + 'efetch.fcgi?' + query).decode('utf-8', 'replace')


def report(registry_path, out_path):
    """Write the sample, each trial's papers and the snippets that carry the flipped limits, as one JSON file."""
    backed = json.load(open(registry_path))['backed']
    samples = []
    for row in draw(backed):
        entry = {**row, 'references': references(row['nct']), 'open_full_text': [], 'snippets': []}
        for pmid, kind in entry['references']:
            pmc = pmcid(pmid)
            if pmc:
                entry['open_full_text'].append({'pmid': pmid, 'type': kind, 'pmcid': pmc})
                entry['snippets'] += [{'pmid': pmid, 'text': s} for s in beside(full_text(pmc), limits(row))]
        samples.append(entry)
    json.dump({'seed': SEED, 'size': SIZE, 'of': len(backed), 'parked': PARKED, 'samples': samples},
              open(out_path, 'w'), indent=1)
    print('drew %d of %d, seed %s, written to %s' % (len(samples), len(backed), SEED, out_path))


if __name__ == '__main__':
    if len(sys.argv) != 4 or sys.argv[1] != 'draw':
        sys.exit(__doc__)
    report(sys.argv[2], sys.argv[3])
