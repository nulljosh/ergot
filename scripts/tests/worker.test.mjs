// The plain-English service's mechanical checks.
//
//     node --test scripts/tests/
//
// worker.js is a Cloudflare module worker with no package.json beside it, so it is imported
// through a data URL rather than by path.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../../', import.meta.url));
const source = readFileSync(root + 'worker.js', 'utf8');
const { snap, tooHard } = await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));

const plain = 'The lab asked whether a rule about numbers ever breaks. It checked every number up to ten '
  + 'million. The rule held each time. That is not a proof. It only means no counterexample turned up yet.';

test('a plain answer passes for a twelve-year-old', () => {
  assert.equal(tooHard(plain, 12), '');
});

test('a long sentence is sent back', () => {
  const long = 'The lab checked every single number from five thousand and forty one all the way up to ten million and found that the rule held.';
  assert.match(tooHard(long, 12), /sentence of \d+ words/);
});

test('field words are sent back', () => {
  assert.match(tooHard('The lab counted the residues. They all closed. Nothing broke.', 12), /field word "residues"/);
});

test('notation and references are sent back', () => {
  assert.match(tooHard('The rule says sigma(n) stays small. It held every time. Nothing broke.', 12), /notation/);
  assert.match(tooHard('The lab read the paper. It is on arXiv. The numbers matched.', 12), /reference "arXiv"/);
});

test('a word in another script is sent back at any age', () => {
  for (const age of [12, 40]) assert.match(tooHard('The run took about 4 hours on a 普通 laptop.', age), /not English/);
});

test('an answer cut off mid-sentence is sent back at any age', () => {
  for (const age of [12, 40]) assert.match(tooHard('They checked sizes from two to eight. They built a big table of numbers for each size', age), /middle of a sentence/);
});

test('an adult answer is left alone', () => {
  const grown = 'Robin\'s inequality sigma(n) < e^gamma n ln ln n was verified for every integer from 5041 to 10^7, '
    + 'with 27 exceptions below 5041 matching OEIS A067698, which is a finite check rather than a proof of anything.';
  assert.equal(tooHard(grown, 40), '');
  assert.equal(tooHard(grown, 16), '');
});

test('ages read alike share one answer', () => {
  assert.equal(snap(12), 12);
  assert.equal(snap(35), 40);
});

const at = (path) => JSON.parse(readFileSync(root + path, 'utf8'));
const simple = at('ledger/simple.json'), ledger = at('ledger/ledger.json');

test('every explanation written ahead reads easily at 12 and names a real result', () => {
  for (const [id, note] of Object.entries(simple)) {
    assert.equal(tooHard(note.text, 12), '', id);
    assert.ok(note.text.split(/\s+/).length <= 110, id + ' is too long');
    assert.ok(ledger.rows.some((r) => r.id === id), id + ' is not in the ledger');
  }
  const missing = ledger.rows.filter((r) => simple[r.id]?.len !== r.claim.length).map((r) => r.id);
  if (missing.length) console.log('no explanation in ledger/simple.json yet:', missing.join(', ')); // those are explained live
});

test('a young reader gets the written one at once; an older one gets it when the model fails', async () => {
  const { default: worker } = await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));
  let asked = 0;
  const env = { ASSETS: { fetch: async (r) => new Response(readFileSync(root + new URL(r.url).pathname.slice(1))) }, AI: { run: async () => { asked++; throw new Error('down'); } } };
  globalThis.caches = { default: { match: async () => undefined, put: async () => {} } };
  const row = ledger.rows.find((r) => simple[r.id]?.len === r.claim.length);
  const get = (age, len = row.claim.length) => worker.fetch(new Request(`https://ergot.jaybulb.com/api/plain?id=${row.id}&age=${age}&len=${len}`), env, { waitUntil() {} });
  assert.equal((await (await get(12)).json()).text, simple[row.id].text);
  assert.equal(asked, 0);
  const old = await get(40);
  assert.equal(old.status, 200); assert.equal((await old.json()).text, simple[row.id].text); assert.equal(asked, 1);
  assert.equal((await get(12, 1)).status, 409);
});
