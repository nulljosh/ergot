"""Check the engine on a gene against the protein changes ClinVar states. Expected cases are never written here."""
import json
from pathlib import Path
import re
import sys
from urllib.request import urlopen

from evidna import SOURCE, analyze
import heldout

DATA = Path(__file__).resolve().parent / 'data'
GENES = {'HBB': 'NM_000518.5', 'INS': 'NM_000207.3'}


def paths(gene):
    return DATA / f'{gene.lower()}.gb', DATA / f'clinvar-{gene.lower()}.json'


def fetch(gene):
    """Pin one gene's public NCBI and ClinVar records. Run by hand; tests never touch the network."""
    genbank, clinvar = paths(gene)
    with urlopen(SOURCE.replace(GENES['HBB'], GENES[gene]), timeout=30) as response:
        raw = response.read(2_000_000)
    temp = genbank.with_suffix('.tmp')
    temp.write_bytes(raw)
    try:
        if analyze(temp, 'c.1A>G')['accession'] != GENES[gene]:
            raise ValueError('Unexpected accession from NCBI.')
        temp.replace(genbank)
    finally:
        temp.unlink(missing_ok=True)
    return heldout.fetch(gene, clinvar)


def check(gene):
    """Compare every single-base coding change that ClinVar names a protein change for."""
    genbank, clinvar = paths(gene)
    title = re.compile(re.escape(f'{GENES[gene]}({gene}):') +
                       r'(c\.[1-9]\d*[ACGT]>[ACGT]) \(p\.([A-Z][a-z]{2})(\d+)([A-Z][a-z]{2}|=)\)')
    checked, disagreements = 0, []
    for r in json.loads(clinvar.read_text())['records']:
        match = title.fullmatch(r['title'])
        if not match:
            continue
        checked += 1
        before = heldout.THREE.get(match[2])
        expected = (before, int(match[3]), before if match[4] == '=' else heldout.THREE.get(match[4]))
        try:
            report = analyze(genbank, match[1])
            actual = (report['reference_amino_acid'], report['codon_position'], report['mutant_amino_acid'])
        except ValueError as error:
            actual = str(error)
        if actual != expected:
            disagreements.append({'accession': r['accession'], 'title': r['title'], 'engine': actual})
    return {'gene': gene, 'transcript': GENES[gene], 'checked': checked, 'disagreements': disagreements,
            'limits': 'Protein-change agreement only. It says nothing about disease or function.'}


if __name__ == '__main__':
    args = sys.argv[1:]
    fetching = args[:1] == ['fetch']
    names = args[1:] if fetching else args
    if len(names) != 1 or names[0] not in GENES:
        raise SystemExit(f'Usage: genes.py [fetch] {"|".join(GENES)}')
    if fetching:
        print(fetch(names[0]), 'ClinVar records pinned')
        raise SystemExit
    if not all(path.exists() for path in paths(names[0])):
        raise SystemExit(f'{names[0]} is not pinned yet. Run: uv run genes.py fetch {names[0]}')
    report = check(names[0])
    print(json.dumps(report, indent=2))
    raise SystemExit(bool(report['disagreements']) or not report['checked'])
