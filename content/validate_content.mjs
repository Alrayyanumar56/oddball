// Node port of validate_content.py. Run from the repo root: node content/validate_content.mjs
import fs from 'node:fs';
import path from 'node:path';

const ROOT = path.join(path.dirname(new URL(import.meta.url).pathname.replace(/^\/(\w:)/, '$1')), 'packs');
const APP = path.join(ROOT, '..', '..', 'app', 'assets', 'content');
const TIERS = new Set(['normal', 'wild', 'chaos']);
const LOCALES = new Set(['en', 'ur-Latn']);
const ID = /^[a-z0-9]+(-[a-z0-9]+)*$/;
const problems = [];
const load = (p) => { try { return JSON.parse(fs.readFileSync(p, 'utf8')); } catch (e) { problems.push(`${path.basename(p)}: cannot parse (${e.message})`); return null; } };

const seen = new Set();
let regionCodes = new Set();
function common(where, it) {
  if (!ID.test(it.id || '')) problems.push(`${where}: bad id '${it.id}'`);
  if (seen.has(it.id)) problems.push(`${where}: duplicate id '${it.id}'`);
  seen.add(it.id);
  if (!TIERS.has(it.tier ?? 'normal')) problems.push(`${where}: unknown tier '${it.tier}'`);
  if (!LOCALES.has(it.locale ?? 'en')) problems.push(`${where}: unknown locale '${it.locale}'`);
  for (const r of it.regions ?? ['*']) if (r !== '*' && !regionCodes.has(r)) problems.push(`${where}: unknown region '${r}'`);
}

const regions = load(path.join(ROOT, 'regions.json')) ?? { regions: [] };
regionCodes = new Set(regions.regions.map((r) => r.code));
if (!regionCodes.has('INTL')) problems.push('regions.json: the INTL fallback region is missing');

const totals = {};
const deckKeys = new Set();
for (const f of fs.readdirSync(path.join(ROOT, 'decks')).sort()) {
  const deck = load(path.join(ROOT, 'decks', f));
  if (!deck) continue;
  if (deckKeys.has(deck.key)) problems.push(`${f}: duplicate deck key '${deck.key}'`);
  deckKeys.add(deck.key);
  const texts = new Set();
  for (const it of deck.items ?? []) {
    common(`${f}/${it.id}`, it);
    const t = (it.text ?? '').trim().toLowerCase();
    if (!t) problems.push(`${f}/${it.id}: empty text`);
    if (texts.has(t)) problems.push(`${f}: duplicate text '${it.text}'`);
    texts.add(t);
  }
  totals[`deck:${deck.key}`] = (deck.items ?? []).length;
  if ((deck.items ?? []).length < 30) problems.push(`${f}: fewer than 30 items`);
}

const pairs = load(path.join(ROOT, 'word-pairs.json')) ?? { pairs: [] };
for (const p of pairs.pairs) {
  common(`word-pairs/${p.id}`, p);
  if ((p.a ?? '').toLowerCase() === (p.b ?? '').toLowerCase()) problems.push(`word-pairs/${p.id}: both words are the same`);
}
totals['word-pairs'] = pairs.pairs.length;

const phrases = load(path.join(ROOT, 'phrases.json')) ?? { phrases: [] };
const ptexts = new Set();
for (const p of phrases.phrases) {
  common(`phrases/${p.id}`, p);
  const t = (p.text ?? '').toLowerCase();
  if (ptexts.has(t)) problems.push(`phrases: duplicate text '${p.text}'`);
  ptexts.add(t);
}
totals.phrases = phrases.phrases.length;

const themes = load(path.join(ROOT, 'number-themes.json')) ?? { themes: [] };
const themeKeys = new Set();
for (const th of themes.themes) {
  themeKeys.add(th.key);
  if (!th.ranges.some((r) => r.region === 'INTL')) problems.push(`theme ${th.key}: no INTL range`);
  for (const r of th.ranges) if (!(r.wildMin <= r.min && r.min < r.max && r.max <= r.wildMax)) problems.push(`theme ${th.key}/${r.region}: ranges out of order`);
  for (const c of th.chaos ?? []) {
    common(`theme ${th.key}/${c.id}`, c);
    if (![null, undefined, 'min', 'max'].includes(c.relativeTo)) problems.push(`theme ${th.key}/${c.id}: bad relativeTo`);
  }
  totals[`chaos:${th.key}`] = (th.chaos ?? []).length;
}

const prompts = load(path.join(ROOT, 'prompts.json')) ?? { prompts: [] };
const scopes = new Set([...themeKeys, 'guess-it', 'number', 'odd-one-out', 'odd-one-out-number']);
const ptext = new Set();
for (const p of prompts.prompts) {
  common(`prompts/${p.id}`, p);
  if (!scopes.has(p.scope) && !String(p.scope).startsWith('guess-it:')) problems.push(`prompts/${p.id}: unknown scope '${p.scope}'`);
  if ((p.text ?? '').length > 70) problems.push(`prompts/${p.id}: longer than 70 characters`);
  const k = `${p.scope}|${p.text.toLowerCase()}`;
  if (ptext.has(k)) problems.push(`prompts: duplicate text '${p.text}' in ${p.scope}`);
  ptext.add(k);
}
totals.prompts = prompts.prompts.length;

// The bundled app copy must match the packs.
const files = ['regions.json', 'number-themes.json', 'word-pairs.json', 'phrases.json', 'prompts.json',
  ...fs.readdirSync(path.join(ROOT, 'decks')).map((f) => `decks/${f}`)];
for (const f of files) {
  const a = path.join(ROOT, f), b = path.join(APP, f);
  if (!fs.existsSync(b) || fs.readFileSync(a, 'utf8') !== fs.readFileSync(b, 'utf8')) problems.push(`${f}: app/assets/content copy differs from content/packs`);
}

for (const [k, v] of Object.entries(totals)) console.log(k.padEnd(32), String(v).padStart(5));
console.log('total items'.padEnd(32), String(seen.size).padStart(5));
if (problems.length) { console.log(`\n${problems.length} problem(s):`); problems.forEach((p) => console.log(' -', p)); process.exit(1); }
console.log('\nAll content packs are valid.');
