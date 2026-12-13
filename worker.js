// Old domains move to ergot.jaybulb.com for good; /api/plain explains one ledger row in plain English; the rest is the static site in dist/.
const HOME = 'https://ergot.jaybulb.com';
const MODEL = '@cf/meta/llama-3.3-70b-instruct-fp8-fast';
const VERSION = 1; // raise it when the prompt changes, so old answers stop being served

const RULES = `You explain one research result from a lab's ledger in plain English.
Write at most 110 words of plain text: no markdown, no lists, no greeting, and do not mention the reader or their age.
Use only what the record says. Add no facts, names, numbers or uses that are not in it.
Never make the result sound stronger than its evidence level. If it is a finite check or a computation, say it was checked that far, and never call it a proof.
If it reproduces known work, say so. Use short sentences and everyday words, and explain any technical word you must keep.`;

const reply = (status, body) => new Response(JSON.stringify(body), {
  status, headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': status === 200 ? 'public, max-age=2592000' : 'no-store' },
});

/** Ages share an answer once they read alike, which also bounds how many answers can ever be written. */
export const snap = (n) => (n <= 18 ? n : n < 30 ? 25 : n < 60 ? 40 : 65);

async function plain(request, env, ctx, url) {
  if (request.method !== 'GET') return reply(405, { error: 'Use GET.' });
  const id = url.searchParams.get('id') || '', age = url.searchParams.get('age') || '', len = url.searchParams.get('len') || '';
  if (!/^\d{1,2}$/.test(age) || +age < 5) return reply(400, { error: 'Age must be a whole number from 5 to 99.' });
  const file = await env.ASSETS.fetch(new Request(HOME + '/ledger/ledger.json'));
  if (!file.ok) return reply(502, { error: 'The ledger could not be read.' });
  const row = (await file.json()).rows.find((r) => r.id === id);
  if (!row) return reply(404, { error: 'No such result.' });
  if (len !== String(row.claim.length)) return reply(409, { error: 'This result has changed. Reload and try again.' });

  const years = snap(+age);
  const key = new Request(`${HOME}/api/plain?id=${encodeURIComponent(id)}&age=${years}&len=${len}&v=${VERSION}`);
  const hit = await caches.default.match(key);
  if (hit) return hit;
  let text = '';
  try {
    const record = { claim: row.claim, evidence_level: row.level, how_it_was_checked: row.check, literature: row.literature, status: row.status };
    const out = await env.AI.run(MODEL, {
      messages: [{ role: 'system', content: RULES }, { role: 'user', content: `Reader's age: ${years}\nRecord:\n${JSON.stringify(record)}` }],
      max_tokens: 300, temperature: 0.2,
    });
    text = String(out.response || '').trim();
  } catch (e) { console.log('explain failed', e.message); }
  if (!text) return reply(502, { error: 'The explanation could not be written. Try again in a minute.' });
  const done = reply(200, { text });
  ctx.waitUntil(caches.default.put(key, done.clone()));
  return done;
}

export default {
  fetch(request, env, ctx) {
    const url = new URL(request.url);
    if (url.hostname === 'noema.jaybulb.com') return Response.redirect(HOME + url.pathname + url.search, 301);
    if (url.hostname === 'evidna.jaybulb.com') {
      const path = url.pathname.startsWith('/biology') ? url.pathname : '/biology' + url.pathname;
      return Response.redirect(HOME + path + url.search, 301);
    }
    if (url.pathname === '/api/plain') return plain(request, env, ctx, url);
    return env.ASSETS.fetch(request);
  },
};
