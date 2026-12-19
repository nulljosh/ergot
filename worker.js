// Old domains move to ergot.jaybulb.com for good; /api/plain explains one ledger row in plain English; the rest is the static site in dist/.
const HOME = 'https://ergot.jaybulb.com';
const MODEL = '@cf/openai/gpt-oss-120b';
const VERSION = 5; // raise it when the prompt changes, so old answers stop being served

const RULES = `You explain one research result from a lab's ledger in plain English, for a reader of the age given.

First work out the outcome: what was asked, and was the answer yes, no, or only so far? Say that outcome in the first sentence or two. Then say how it was checked and how sure the lab is.

Accuracy comes before everything else:
- Use only what the record says. Add no facts, causes, names or uses that are not in it.
- A negative result must read as negative. If an idea was tested and did not hold up, say it did not hold up, and do not present the suspicion as a finding.
- If it was checked over a range or a set of cases, say it held there, and that this does not settle the rest. Never call that a proof.
- If the evidence level says machine-checked or a written proof, say it is proved, for exactly what the record covers.
- If it repeats known work, say so. If it may be new, say nobody outside the lab has confirmed it yet.
- Leave out any detail you cannot explain correctly.

Style: at most 110 words, plain text, no markdown, no lists, no greeting. Do not mention the reader or their age. Use short sentences. For a young child use everyday words and one simple comparison. For an adult use normal adult prose. Do not define a word by repeating it.

For a reader of 14 or under, these are hard rules, not preferences:
- Every sentence under 20 words, and most of them nearer 12.
- Everyday words only. No field words (residue, modulo, determinant, isomer, substitution, lattice, heuristic, asymptotic, confidence interval, standard deviation, hazard ratio, decider, cycle index, partition function) unless you replace them with what they mean in ordinary words.
- No notation, no formulas, no symbols: no =, ^, *, <, >, %, no "sigma(n)", no "10^7". Write numbers out as words of ordinary size ("ten million").
- No sequence ids, paper references, PMIDs, DOIs, arXiv numbers or "et al.".
- Say what was counted or tested in terms the reader can picture.`;

const CHECK = `You check a plain-English explanation of a research result against the lab's record. Be strict.
Go through it sentence by sentence. Each fact, number, unit and cause must be stated in the record. These are failures:
- the main outcome is missing, or a mostly negative result reads as a positive one, or a suspicion reads as a finding;
- a number is attached to the wrong thing (396 means, not 396 days);
- a check over a range or some cases is called a proof, or a proof is called only a partial check;
- a reason, name, use or comparison is presented as fact but is not in the record.
A simple comparison offered as a comparison is fine. Leaving details out is fine.
Reply with the single word PASS if nothing fails. Otherwise reply with FAIL and then, in one or two sentences, what is wrong.`;

/** The answer's text, without the model's own reasoning. */
const said = (out) => (out.output || []).filter((o) => o.type === 'message').flatMap((o) => o.content || []).map((c) => c.text || '').join('').trim();

const reply = (status, body, cache = status === 200 ? 'public, max-age=2592000' : 'no-store') => new Response(JSON.stringify(body), {
  status, headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': cache },
});

/** Ages share an answer once they read alike, which also bounds how many answers can ever be written. */
export const snap = (n) => (n <= 18 ? n : n < 30 ? 25 : n < 60 ? 40 : 65);

// Field words a 12-year-old has no reason to know. The model is told to replace them, and this
// catches it when it does not, before the answer ever reaches a reader.
const JARGON = /\b(residues?|modulo|determinants?|isomers?|substitutions?|lattices?|heuristics?|asymptotic|stochastic|coefficients?|confidence interval|standard (deviation|error)|hazard ratios?|odds ratios?|risk differences?|decider|deciders|cycle index|partition function|enumerations?|conjectures?|congruences?|polynomials?|eigen\w+|holdouts?|transitions?|quartiles?|medians?|parameters?|variances?|probabilit(y|ies)|empirical|theorems?|lemmas?)\b/i;
const CITED = /\b(arXiv|PMID|PMC\d|DOI|NCT\d|et al\.|A\d{6})\b/i;

/**
 * Whether an explanation is still too hard for a reader this young, in plain mechanics only:
 * sentence length, field words, notation and references. Returns the fault, or '' when it reads.
 * Every age gets the stray-script and unfinished-sentence checks. Nothing here judges meaning; the model's own check does that.
 */
export function tooHard(text, years) {
  const stray = text.match(/[\u0400-\u04ff\u0590-\u06ff\u3040-\u30ff\u3400-\u9fff\uac00-\ud7af]+/); // the model sometimes slips into another script
  if (stray) return `the word "${stray[0]}", which is not English. Write every word in English.`;
  if (!/[.!?]["'\u201d\u2019)]?$/.test(text.trim())) return 'it stops in the middle of a sentence. Finish it, and keep it short.';
  if (years > 14) return '';
  const sentences = text.split(/(?<=[.!?])\s+/).map((s) => s.trim()).filter(Boolean);
  const words = (s) => s.split(/\s+/).filter(Boolean).length;
  const long = sentences.find((s) => words(s) >= 20);
  if (long) return `a sentence of ${words(long)} words ("${long.slice(0, 60)}"). Keep every sentence under 20 words.`;
  const all = sentences.reduce((n, s) => n + words(s), 0);
  if (sentences.length && all / sentences.length > 15) return 'the sentences average over 15 words. Make them shorter.';
  const jargon = text.match(JARGON);
  if (jargon) return `the field word "${jargon[0]}". Say what it means in everyday words instead.`;
  const cited = text.match(CITED);
  if (cited) return `the reference "${cited[0]}". Leave sequence ids, papers and their numbers out.`;
  const symbol = text.match(/[=^<>%*]|\b\d+\s*\/\s*\d+\b|\w\(\w\)/i);
  if (symbol) return `the notation "${symbol[0]}". Write it in words.`;
  return '';
}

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
  // ledger/simple.json: every result already explained for a reader of about 12, so young readers never wait and nobody gets an error
  const notes = await env.ASSETS.fetch(new Request(HOME + '/ledger/simple.json'));
  const note = notes.ok ? (await notes.json())[id] : null;
  const ready = note && String(note.len) === len ? note.text : ''; // a claim that changed since is explained live instead
  if (ready && years <= 14) return reply(200, { text: ready }, 'public, max-age=3600');
  const key = new Request(`${HOME}/api/plain?id=${encodeURIComponent(id)}&age=${years}&len=${len}&v=${VERSION}`);
  const hit = await caches.default.match(key);
  if (hit) return hit;
  let text = '';
  try {
    const record = { claim: row.claim, evidence_level: row.level, how_it_was_checked: row.check, literature: row.literature, status: row.status };
    const about = `Record:\n${JSON.stringify(record)}`, ask = `Reader's age: ${years}\n${about}`;
    const run = async (instructions, input, effort) => said(await env.AI.run(MODEL, { instructions, input, reasoning: { effort }, max_output_tokens: 2500 }));
    let wrong = '';
    const start = Date.now(), limit = ready ? 15000 : 45000; // nobody waits minutes: no new try after this long
    for (let go = 0; go < 4 && !text && Date.now() - start < limit; go++) { // written once, checked separately, rewritten if either check finds a fault
      const draft = await run(RULES, wrong ? `${ask}\n\nAn earlier version was rejected: ${wrong}\nWrite it again without that fault.` : ask, 'low'); // thinking longer made it slow and ran it out of room mid-sentence; the checks below catch mistakes
      if (!draft) continue;
      const hard = tooHard(draft, years); // a young reader's answer is measured before the model checks it
      if (hard) { wrong = hard; continue; }
      const verdict = await run(CHECK, `${about}\n\nExplanation:\n${draft}`, 'high');
      if (/^PASS\b/.test(verdict)) text = draft; else wrong = verdict.replace(/^FAIL[:\s]*/, '').slice(0, 400);
    }
    if (!text) console.log('explain rejected', id, years, wrong);
    if (!text && !ready) return reply(422, { error: 'No explanation passed our check for this one. Read the claim below.' });
  } catch (e) { console.log('explain failed', e.message); }
  if (!text && ready) return reply(200, { text: ready }, 'no-store');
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
