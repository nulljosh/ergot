#!/usr/bin/env python3
"""Draft every result's plain-English explanation ahead of time, at four reading ages, into ledger/plain.json.

    python3 scripts/plain.py

Each text comes from the live explain service (worker.js), which writes it and then checks it against the record.
Safe to stop and restart: finished ones are skipped, and one whose claim changed is asked for again.
These are drafts: read them before the app or the site ships them.
"""
import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'ledger/plain.json'
AGES = (8, 12, 16, 40)


def ask(row, age):
    q = urllib.parse.urlencode({'id': row['id'], 'age': age, 'len': len(row['claim'].encode('utf-16-le')) // 2})
    req = urllib.request.Request('https://ergot.jaybulb.com/api/plain?' + q, headers={'User-Agent': 'Ergot-drafts/1.0'})
    try:
        with urllib.request.urlopen(req, timeout=180) as r:
            return json.load(r)['text'], None
    except urllib.error.HTTPError as e:
        return None, e.code
    except Exception as e:
        return None, type(e).__name__


def main():
    rows = json.loads((ROOT / 'ledger/ledger.json').read_text())['rows']
    done = json.loads(OUT.read_text()) if OUT.exists() else {}
    jobs = [(r, a) for r in rows for a in AGES if done.get(r['id'], {}).get('len') != len(r['claim']) or str(a) not in done[r['id']]]
    print(len(jobs), 'to write', flush=True)
    bad, row_errors, t = {}, 0, time.time()
    with ThreadPoolExecutor(3) as pool:
        futures = {pool.submit(ask, r, a): (r, a) for r, a in jobs}
        for n, f in enumerate(as_completed(futures), 1):
            (r, a), (text, err) = futures[f], f.result()
            if text:
                row_errors = 0
                if done.get(r['id'], {}).get('len') != len(r['claim']):
                    done[r['id']] = {'len': len(r['claim'])}
                done[r['id']][str(a)] = text
                OUT.write_text(json.dumps(done, ensure_ascii=False, indent=1, sort_keys=True) + '\n')
            else:
                bad[err] = bad.get(err, 0) + 1
                row_errors = 0 if err == 422 else row_errors + 1  # 422: nothing passed the check, which is an answer
                if row_errors >= 8:
                    for g in futures:
                        g.cancel()
                    sys.exit('stopped: eight failures in a row, last %s' % err)
            if n % 20 == 0:
                print('%d/%d  %.0f min  not written %s' % (n, len(jobs), (time.time() - t) / 60, bad), flush=True)
    print('finished', len(jobs), 'in %.0f min, not written %s' % ((time.time() - t) / 60, bad))


if __name__ == '__main__':
    main()
