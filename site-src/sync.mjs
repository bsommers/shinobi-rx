#!/usr/bin/env node
// Derives every generated input of the Pages site from the repository itself:
//   docs/assets/catalog.json   explorer entries + counters (cast, missions, recipes, levels, contracts, tests, tools)
//   docs/project/*.md          root docs mirrored inside the Pages root, links rewritten
//   docs/assets/cast/*.jpg     cast + look thumbnails from the installed asset library
//
//   node site-src/sync.mjs           write
//   node site-src/sync.mjs --check   exit 1 if any generated file is stale (images: presence only)
import { readFileSync, writeFileSync, readdirSync, existsSync, mkdirSync, statSync } from 'node:fs';
import { dirname, join, relative, resolve, posix } from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const DOCS = join(ROOT, 'docs');
const REPO = 'bsommers/shinobi-rx';
const BRANCH = 'main';
const CHECK = process.argv.includes('--check');

/** Root docs mirrored into docs/project/ so the in-page viewer can fetch them. */
export const PROJECT_DOCS = ['README.md', 'spec.md', 'plan.md', 'research.md', 'data-model.md', 'quickstart.md', 'tasks.md', 'CREDITS.md'];

const read = (rel) => readFileSync(join(ROOT, rel), 'utf8');
const readJson = (rel) => JSON.parse(read(rel));
const list = (rel, re) => (existsSync(join(ROOT, rel)) ? readdirSync(join(ROOT, rel)).filter((n) => re.test(n)).sort() : []);

/* ---------- catalog ---------- */

function castEntries() {
  const roster = readJson('data/cast.json').members;
  return roster.map((m) => {
    const bible = readJson(`assets/library/${m.libraryAssetId}/bible.json`);
    return {
      category: 'cast',
      id: m.id,
      title: `${bible.name} — ${bible.title}`,
      summary: bible.playstyle?.shinobiRx ?? bible.appearance?.outfit ?? bible.role,
      tags: [...new Set([m.role, m.playable ? 'playable' : 'antagonist'])],
      image: `assets/cast/${m.id}.jpg`,
      href: `https://github.com/${REPO}/blob/${BRANCH}/data/cast.json`,
    };
  });
}

function missionEntries() {
  return list('data/missions', /^[^_].*\.json$/).map((f) => {
    const m = readJson(`data/missions/${f}`);
    const steps = m.objectives.map((o) => `${o.kind} ${o.target}${o.count ? ` ×${o.count}` : ''}`).join(' → ');
    return { category: 'mission', id: m.id, title: m.title, summary: steps, tags: [`level:${m.levelId}`, ...m.allowedCast], href: blob(`data/missions/${f}`) };
  });
}

function recipeEntries() {
  return list('data/recipes', /\.json$/).map((f) => {
    const r = readJson(`data/recipes/${f}`);
    const ins = r.inputs.map((i) => `${i.itemId} ×${i.count}`).join(' + ');
    return { category: 'recipe', id: r.id, title: r.name, summary: `${ins} → ${r.output.itemId} ×${r.output.count}`, tags: [`station:${r.station}`], href: blob(`data/recipes/${f}`) };
  });
}

function levelEntries() {
  return list('data/levels', /\.json$/).map((f) => {
    const l = readJson(`data/levels/${f}`);
    const n = (k) => (Array.isArray(l[k]) ? l[k].length : 0);
    return {
      category: 'level',
      id: l.id,
      title: l.name ?? l.id,
      summary: `${n('pieces')} pieces, ${n('spawns')} spawns, ${n('triggers')} triggers, ${n('hazards')} hazards, ${n('checkpoints')} checkpoints`,
      tags: ['level3d'],
      href: blob(`data/levels/${f}`),
    };
  });
}

function contractEntries() {
  return list('contracts', /\.schema\.json$/).map((f) => {
    const s = readJson(`contracts/${f}`);
    return { category: 'contract', id: f.replace('.schema.json', ''), title: s.title ?? f, summary: `JSON Schema: contracts/${f}`, tags: ['schema'], href: blob(`contracts/${f}`) };
  });
}

function walk(rel) {
  const out = [];
  for (const name of readdirSync(join(ROOT, rel)).sort()) {
    const p = posix.join(rel, name);
    if (statSync(join(ROOT, p)).isDirectory()) out.push(...walk(p));
    else out.push(p);
  }
  return out;
}

function testEntries() {
  const files = walk('test').filter((p) => p.endsWith('.test.mjs'));
  const rows = [...read('plan.md').matchAll(/^\|\s*(TC-\d+)\s*\|\s*([^|]+?)\s*\|\s*([^|]+?)\s*\|\s*([^|]+?)\s*\|\s*([^|]+?)\s*\|/gm)];
  return rows.map(([, id, kind, scenario, expected, tier]) => {
    const where = files.filter((f) => read(f).includes(id));
    return {
      category: 'test',
      id,
      title: `${id} · ${scenario}`,
      summary: expected.replace(/`/g, ''),
      tags: [...new Set([kind.toLowerCase(), tier, ...where])],
      href: where[0] ? blob(where[0]) : blob('plan.md'),
    };
  });
}

function toolSummary(src) {
  for (const raw of src.split('\n').slice(0, 8)) {
    const line = raw.replace(/^#!.*$/, '').replace(/^\s*(\/\*\*|\/\/|\*|#)\s?/, '').trim();
    if (line && !line.startsWith('*/')) return line.replace(/^usage:\s*/i, '');
  }
  return '';
}

function toolEntries() {
  return list('tools', /\.(mjs|sh)$/).map((f) => ({
    category: 'tool',
    id: f,
    title: `tools/${f}`,
    summary: toolSummary(read(`tools/${f}`)),
    tags: [f.endsWith('.sh') ? 'bash' : 'node'],
    href: blob(`tools/${f}`),
  }));
}

const blob = (p) => `https://github.com/${REPO}/blob/${BRANCH}/${p}`;

function buildCatalog() {
  const engine = /config\/features=PackedStringArray\("([\d.]+)"/.exec(read('game/project.godot'))?.[1] ?? '?';
  const entries = [...castEntries(), ...missionEntries(), ...recipeEntries(), ...levelEntries(), ...contractEntries(), ...testEntries(), ...toolEntries()];
  const counts = {};
  for (const e of entries) counts[e.category] = (counts[e.category] ?? 0) + 1;
  return { repo: REPO, branch: BRANCH, engine: `Godot ${engine}`, license: 'Apache-2.0', counts, entries };
}

/* ---------- project doc mirror ---------- */

/** Rewrite a relative link in a root doc so it still resolves from docs/project/<doc>. */
export function rewriteRootLink(href) {
  if (/^([a-z][a-z0-9+.-]*:|#|\/\/)/i.test(href)) return href;
  const [path, hash] = href.split('#', 2);
  const suffix = hash ? `#${hash}` : '';
  const target = posix.normalize(path).replace(/\/$/, '');
  if (target.startsWith('..')) return href;
  if (PROJECT_DOCS.includes(target)) return target + suffix;
  if (target.startsWith('docs/')) return `../${target.slice(5)}${suffix}`;
  const isDir = path.endsWith('/') || (existsSync(join(ROOT, target)) && statSync(join(ROOT, target)).isDirectory());
  return `https://github.com/${REPO}/${isDir ? 'tree' : 'blob'}/${BRANCH}/${target}${suffix}`;
}

function mirrorDoc(name) {
  const body = read(name)
    .replace(/(\]\()([^)\s]+)(\))/g, (_, a, href, b) => a + rewriteRootLink(href) + b)
    .replace(/(src=")([^"]+)(")/g, (_, a, src, b) => a + rewriteRootLink(src).replace(`/blob/${BRANCH}/`, `/raw/${BRANCH}/`) + b);
  return `<!-- Generated from ../../${name} by site-src/sync.mjs. Edit the original, then run: node site-src/sync.mjs -->\n${body}`;
}

/* ---------- images ---------- */

function thumbnails() {
  const out = [];
  for (const m of readJson('data/cast.json').members) {
    out.push([`assets/library/${m.libraryAssetId}/preview.png`, `docs/assets/cast/${m.id}.jpg`]);
  }
  return out;
}

/* ---------- main ---------- */

function emit(rel, text, stale) {
  const p = join(ROOT, rel);
  const current = existsSync(p) ? readFileSync(p, 'utf8') : null;
  if (current === text) return;
  if (CHECK) stale.push(rel);
  else {
    mkdirSync(dirname(p), { recursive: true });
    writeFileSync(p, text);
    console.log(`wrote ${rel}`);
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const stale = [];
  emit('docs/assets/catalog.json', JSON.stringify(buildCatalog(), null, 2) + '\n', stale);
  for (const name of PROJECT_DOCS) emit(`docs/project/${name}`, mirrorDoc(name), stale);
  for (const [src, dst] of thumbnails()) {
    if (existsSync(join(ROOT, dst))) continue;
    if (CHECK) stale.push(dst);
    else {
      mkdirSync(dirname(join(ROOT, dst)), { recursive: true });
      execFileSync('magick', [join(ROOT, src), '-resize', '384x384>', '-strip', '-quality', '82', join(ROOT, dst)]);
      console.log(`wrote ${dst}`);
    }
  }
  if (stale.length) {
    console.error(`stale generated site files (run: node site-src/sync.mjs):\n  ${stale.join('\n  ')}`);
    process.exit(1);
  }
  if (CHECK) console.log(`site sync OK (${relative(ROOT, DOCS)}/)`);
}
