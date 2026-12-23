"""Held-out HBB benchmark: a predeclared rule scored against pinned ClinVar labels."""
import json
from pathlib import Path
import re
import sys
import urllib.parse
import urllib.request

from Bio import SeqIO
from Bio.Align import substitution_matrices

from evidna import analyze

ROOT = Path(__file__).resolve().parent
DATA, GENBANK = ROOT / 'data/clinvar-hbb.json', ROOT / 'data/hbb.gb'
FREQUENCIES = ROOT / 'data/gnomad-hbb.json'
STRUCTURE = ROOT / 'data/hbb-structure.json'
EUTILS = 'https://eutils.ncbi.nlm.nih.gov/entrez/eutils/'
GNOMAD = 'https://gnomad.broadinstitute.org/api'
TITLE = re.compile(r'NM_000518\.5\(HBB\):(c\.[1-9]\d*[ACGT]>[ACGT])(?: \(p\.(\w+)\))?$')
# inputs v1 also takes NM_000518.4 titles: its CDS is byte-identical to .5 (checked 2026-10-26), so c. positions agree
TITLE_V1 = re.compile(r'NM_000518\.[45]\(HBB\):(c\.[1-9]\d*[ACGT]>[ACGT])(?: \(p\.(\w+)\))?$')
POSITIVE = {'Pathogenic', 'Likely pathogenic', 'Pathogenic/Likely pathogenic'}
NEGATIVE = {'Benign', 'Likely benign', 'Benign/Likely benign'}
THREE = {'Ala': 'A', 'Arg': 'R', 'Asn': 'N', 'Asp': 'D', 'Cys': 'C', 'Gln': 'Q', 'Glu': 'E',
         'Gly': 'G', 'His': 'H', 'Ile': 'I', 'Leu': 'L', 'Lys': 'K', 'Met': 'M', 'Phe': 'F',
         'Pro': 'P', 'Ser': 'S', 'Thr': 'T', 'Trp': 'W', 'Tyr': 'Y', 'Val': 'V', 'Ter': '*'}
# benign_frequency_set in benchmarks/heldout-spec.json, declared 2026-12-22 before any frequency data was fetched
CODING = re.compile(r'c\.[1-9]\d*[ACGT]>[ACGT]')
BENIGN_FREQUENCY = 0.05
# gnomAD ids; founder groups (asj, fin, ami), mid, remaining, sexes and subgroups never set the frequency
CONTINENTAL = {'afr', 'amr', 'eas', 'nfe', 'sas'}
TWO_COPIES = {'c.20A>T': 'HbS', 'c.19G>A': 'HbC', 'c.79G>A': 'HbE'}
# gnomAD's MANE Select transcript for HBB, whose coding sequence is the one in NM_000518.5.
# Written from memory: check it against data/gnomad-hbb.json before trusting the first score.
TRANSCRIPT = 'ENST00000335295'


def fetch(gene='HBB', path=DATA):
    """Pin one gene's public ClinVar summaries. Run by hand; tests never touch the network."""
    def get(endpoint, **params):
        params.update(db='clinvar', retmode='json')
        body = urllib.parse.urlencode(params).encode()
        with urllib.request.urlopen(EUTILS + endpoint, body, timeout=60) as response:
            return json.load(response)
    ids = get('esearch.fcgi', term=f'{gene}[gene]', retmax=5000)['esearchresult']['idlist']
    rows = []
    for i in range(0, len(ids), 300):
        result = get('esummary.fcgi', id=','.join(ids[i:i + 300]))['result']
        for uid in result['uids']:
            d = result[uid]
            rows.append({'uid': uid, 'accession': d['accession'], 'title': d['title'],
                         'classification': d['germline_classification'].get('description', ''),
                         'review_status': d['germline_classification'].get('review_status', ''),
                         'protein_change': d.get('protein_change', '')})
    rows.sort(key=lambda r: r['accession'])
    path.write_text(json.dumps({'source': EUTILS, 'query': f'{gene}[gene]',
                                'records': rows}, indent=1) + '\n')
    return len(rows)


def max_group_frequency(variant):
    """Highest allele frequency in any continental group, exome and genome counts summed."""
    counts = {}
    for source in ('exome', 'genome'):
        for group in (variant.get(source) or {}).get('populations') or []:
            if group['id'] in CONTINENTAL:
                ac, an = counts.get(group['id'], (0, 0))
                counts[group['id']] = (ac + group['ac'], an + group['an'])
    return max(((ac / an, name) for name, (ac, an) in counts.items() if an), default=(None, None))


def fetch_frequencies(path=FREQUENCIES, dataset='gnomad_r4'):
    """Pin public gnomAD allele frequencies for HBB. Run by hand; tests never touch the network.
    Check the field names against the current gnomAD GraphQL schema before trusting a first run."""
    query = ('query HBB($dataset: DatasetId!) {'
             ' gene(gene_symbol: "HBB", reference_genome: GRCh38) {'
             ' variants(dataset: $dataset) { variant_id hgvsc transcript_id'
             ' exome { populations { id ac an } } genome { populations { id ac an } } } } }')
    body = json.dumps({'query': query, 'variables': {'dataset': dataset}}).encode()
    request = urllib.request.Request(GNOMAD, body, {'Content-Type': 'application/json'})
    with urllib.request.urlopen(request, timeout=120) as response:
        payload = json.load(response)
    if payload.get('errors'):
        raise ValueError(f'gnomAD returned errors: {payload["errors"]}')
    rows = []
    for variant in payload['data']['gene']['variants']:
        frequency, population = max_group_frequency(variant)
        rows.append({'variant_id': variant['variant_id'], 'hgvsc': variant.get('hgvsc'),
                     'transcript_id': variant.get('transcript_id'),
                     'max_group_frequency': frequency, 'population': population})
    rows.sort(key=lambda r: r['variant_id'])
    path.write_text(json.dumps(
        {'source': GNOMAD, 'dataset': dataset, 'gene': 'HBB', 'reference_genome': 'GRCh38',
         'frequency': 'allele frequency in each continental ancestry group, exome and genome counts summed',
         'records': rows}, indent=1) + '\n')
    return len(rows)


def predict(report, blosum=substitution_matrices.load('BLOSUM62')):
    consequence = report['consequence']
    if consequence == 'synonymous':
        return 0
    if consequence == 'missense':
        return int(blosum[report['reference_amino_acid']][report['mutant_amino_acid']] <= -2)
    return 1


def structure_facts(path=STRUCTURE):
    """Published beta-globin structure facts with a source for each group of residues."""
    return json.loads(path.read_text())


def structure_codons(facts=None):
    """Codon positions of the cited structure residues. Mature beta-globin numbering drops the
    initiator methionine, so the codon position is the residue number plus one."""
    return {r['residue'] + 1 for group in (facts or structure_facts())['groups'].values()
            for r in group['residues']}


def structure_disagreements(facts=None):
    """Every residue in the facts file must match the amino acid in the pinned translation."""
    facts = facts or structure_facts()
    mature = analyze(GENBANK, 'c.20A>T')['reference_protein'][1:]  # drop the initiator methionine
    return [{'group': name, 'residue': r['residue'], 'facts_say': r['amino_acid'],
             'translation_says': mature[r['residue'] - 1] if r['residue'] <= len(mature) else None}
            for name, group in facts['groups'].items() for r in group['residues']
            if r['residue'] > len(mature) or mature[r['residue'] - 1] != r['amino_acid']]


def predict_v1(report, residues=structure_codons()):
    """predictor_v1: predictor_v0, plus every missense at a cited structure residue is 1.
    The residue lists come from the structure literature, never from a label in this benchmark."""
    if report['consequence'] == 'missense' and report['codon_position'] in residues:
        return 1
    return predict(report)


def score(pairs):
    tp = sum(1 for y, p in pairs if y == p == 1)
    tn = sum(1 for y, p in pairs if y == p == 0)
    pos, neg = sum(y for y, _ in pairs), sum(1 - y for y, _ in pairs)
    sensitivity, specificity = tp / pos if pos else None, tn / neg if neg else None
    balanced = (sensitivity + specificity) / 2 if pos and neg else None
    return {'n': len(pairs), 'positives': pos, 'negatives': neg, 'tp': tp, 'tn': tn,
            'fp': neg - tn, 'fn': pos - tp, 'sensitivity': sensitivity,
            'specificity': specificity, 'balanced_accuracy': balanced}


def predict_all():
    """Predict the effect class (1 = pathogenic-like, 0 = benign-like) of every HBB coding substitution.
    Nothing here reads a label; scoring happens only in run(), on held-out ClinVar records."""
    record = SeqIO.read(GENBANK, 'genbank')
    cds = str(next(f for f in record.features if f.type == 'CDS').extract(record.seq)).upper()
    predictions = {}
    for pos, old in enumerate(cds, 1):
        for new in 'ACGT':
            if new != old:
                variant = f'c.{pos}{old}>{new}'
                predictions[variant] = predict(analyze(GENBANK, variant))
    return predictions


def benign_frequency(rows=None, threshold=BENIGN_FREQUENCY):
    """Score predictor_v0 on common HBB coding substitutions. Every label here is 0 and comes from
    population frequency, not from a ClinVar assertion, so only specificity is defined."""
    if rows is None:
        rows = json.loads(FREQUENCIES.read_text())['records']
    pathogenic = {match[1] for r in json.loads(DATA.read_text())['records']
                  if (match := TITLE_V1.match(r['title'])) and r['classification'] in POSITIVE}
    kept, dropped = [], {'below_threshold': 0, 'other_transcript': 0,
                         'not_one_coding_substitution': 0,
                         'disease_in_two_copies': 0, 'clinvar_pathogenic': 0}
    for r in rows:
        frequency = r.get('max_group_frequency')
        if frequency is None or frequency < threshold:
            dropped['below_threshold'] += 1
            continue
        if (r.get('transcript_id') or '').split('.')[0] != TRANSCRIPT:
            dropped['other_transcript'] += 1  # c. coordinates only count on the declared transcript
            continue
        match = CODING.fullmatch(r.get('hgvsc') or '')
        try:
            report = analyze(GENBANK, match[0]) if match else None
        except ValueError:
            report = None
        if report is None:
            dropped['not_one_coding_substitution'] += 1
            continue
        if match[0] in TWO_COPIES:  # named before ClinVar so these three stay visible in the counts
            dropped['disease_in_two_copies'] += 1
            continue
        if match[0] in pathogenic:
            dropped['clinvar_pathogenic'] += 1
            continue
        kept.append({'variant': match[0], 'consequence': report['consequence'],
                     'predictor_v0': predict(report), 'max_group_frequency': frequency,
                     'population': r.get('population')})
    kept.sort(key=lambda v: v['variant'])
    predicted_0 = sum(1 for v in kept if v['predictor_v0'] == 0)
    return {'set': 'hbb-benign-frequency-v1', 'source': 'gnomAD allele frequencies pinned in data/gnomad-hbb.json',
            'transcript': TRANSCRIPT, 'threshold': threshold, 'threshold_source': 'stand-alone benign rule BA1, Richards et al., Genetics in Medicine, 2015',
            'candidates': len(rows), 'n': len(kept), 'dropped': dropped, 'label': 0,
            'predicted_0': predicted_0, 'predicted_1': len(kept) - predicted_0,
            'specificity': predicted_0 / len(kept) if kept else None, 'variants': kept,
            'limits': 'Common variants are usually benign, but frequency does not measure harm and the 5 percent '
                      'cut-off is a convention. Frequency data also reflects which populations were sequenced. '
                      'Sensitivity and balanced accuracy are undefined here because the set has no positives. '
                      'Report this next to the ClinVar held-out result, never instead of it.'}


def run(title=TITLE, suite_name='hbb-heldout-v1'):
    records = json.loads(DATA.read_text())['records']
    labeled, disagreements, skipped = [], [], 0
    for r in records:
        match = title.match(r['title'])
        label = 1 if r['classification'] in POSITIVE else 0 if r['classification'] in NEGATIVE else None
        if not match or label is None:
            skipped += 1
            continue
        report = analyze(GENBANK, match[1])
        if match[2]:
            m = re.fullmatch(r'([A-Z][a-z]{2})(\d+)([A-Z][a-z]{2}|=)', match[2])
            expected = m and (THREE.get(m[1]), int(m[2]),
                              THREE.get(m[1]) if m[3] == '=' else THREE.get(m[3]))
            actual = (report['reference_amino_acid'], report['codon_position'], report['mutant_amino_acid'])
            if expected and expected != actual:
                disagreements.append({'accession': r['accession'], 'title': r['title'], 'engine': actual})
        labeled.append((int(r['accession'][3:]), label, predict(report), predict_v1(report),
                        report['consequence']))
    labeled.sort()
    cut = int(len(labeled) * 0.7)
    development, held_out = labeled[:cut], labeled[cut:]
    majority = int(sum(y for _, y, _, _, _ in development) * 2 >= len(development))
    def suite(rows):
        return {'predictor_v0': score([(y, p) for _, y, p, _, _ in rows]),
                'predictor_v1': score([(y, q) for _, y, _, q, _ in rows]),
                'majority_class': score([(y, majority) for _, y, _, _, _ in rows]),
                'non_synonymous_is_1': score([(y, int(c != 'synonymous')) for _, y, _, _, c in rows])}
    everything = predict_all()
    facts = structure_facts()
    return {'suite': suite_name, 'records': len(records), 'skipped': skipped,
            'structure_facts': {'file': 'data/hbb-structure.json',
                                'residues': sum(len(g['residues']) for g in facts['groups'].values()),
                                'groups': {name: sorted(r['residue'] for r in g['residues'])
                                           for name, g in facts['groups'].items()},
                                'sources': [s['citation'] for s in facts['sources']],
                                'disagreements': structure_disagreements(facts)},
            'all_substitutions': {'n': len(everything), 'predicted_1': sum(everything.values()),
                                  'predicted_0': len(everything) - sum(everything.values()),
                                  'scored_against': 'held-out ClinVar records only'},
            'labeled': len(labeled), 'engine_disagreements': disagreements,
            'held_out_from_accession': f'VCV{held_out[0][0]:09d}' if held_out else None,
            'development': suite(development), 'held_out': suite(held_out),
            'limits': 'ClinVar classifications are submitter assertions, not measurements. '
                      'Balanced accuracy on one gene says nothing about other genes. '
                      'predictor_v1 uses published residue positions, not a structure measured here, '
                      'and its citations are still marked unchecked in the facts file.'}


if __name__ == '__main__':
    if sys.argv[1:] == ['fetch']:
        print(fetch(), 'records pinned')
        raise SystemExit
    if sys.argv[1:] == ['fetch-frequencies']:
        print(fetch_frequencies(), 'gnomAD records pinned')
        raise SystemExit
    for name, report in (('heldout-latest.json', run()), ('heldout-inputs-v1-latest.json', run(TITLE_V1, 'hbb-heldout-inputs-v1'))):
        (ROOT / 'benchmarks' / name).write_text(json.dumps(report, indent=2) + '\n')
        print(json.dumps({k: report[k] for k in ('suite', 'labeled', 'held_out_from_accession')} |
                         {'engine_disagreements': len(report['engine_disagreements']),
                          'held_out': {k: v['balanced_accuracy'] for k, v in report['held_out'].items()}}, indent=1))
    if FREQUENCIES.exists():
        benign = benign_frequency()
        (ROOT / 'benchmarks/heldout-benign-frequency-latest.json').write_text(json.dumps(benign, indent=2) + '\n')
        print(json.dumps({k: benign[k] for k in ('set', 'n', 'dropped', 'predicted_0', 'specificity')}, indent=1))
    else:
        print('The benign frequency set is not pinned yet. Run: uv run heldout.py fetch-frequencies')
