#!/usr/bin/env node
// Writes the draw.io diagrams in docs/diagrams/ from the node/edge lists below, then renders
// every *.mmd and *.drawio there to SVG when mmdc / drawio are installed (skipped otherwise).
//
//   node tools/diagrams.mjs              # write .drawio + render SVGs
//   node tools/diagrams.mjs --no-render  # write .drawio only
import { writeFileSync, readdirSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const OUT = join(ROOT, 'docs/diagrams');

const STYLE = {
  group: 'rounded=1;whiteSpace=wrap;html=1;fillColor=#070d1c;strokeColor=#00e5ff;fontColor=#00e5ff;fontStyle=1;verticalAlign=top;align=left;spacingLeft=10;spacingTop=6;arcSize=4;',
  node: 'rounded=1;whiteSpace=wrap;html=1;fillColor=#0a1a2e;strokeColor=#38bdf8;fontColor=#f0f6fc;fontFamily=Courier New;fontSize=11;',
  ext: 'shape=cylinder3;whiteSpace=wrap;html=1;fillColor=#0a1a2e;strokeColor=#00ff9d;fontColor=#00ff9d;fontFamily=Courier New;fontSize=11;size=8;',
  gate: 'shape=hexagon;perimeter=hexagonPerimeter2;whiteSpace=wrap;html=1;fillColor=#02121a;strokeColor=#00ff9d;fontColor=#00ff9d;fontStyle=1;fontFamily=Courier New;size=0.1;',
  bad: 'rounded=1;whiteSpace=wrap;html=1;fillColor=#1a0710;strokeColor=#ff4d6d;fontColor=#ff4d6d;fontFamily=Courier New;fontSize=11;',
  edge: 'edgeStyle=orthogonalEdgeStyle;rounded=1;html=1;strokeColor=#38bdf8;fontColor=#94a3b8;fontSize=10;endArrow=block;endFill=1;',
  dashed: 'edgeStyle=orthogonalEdgeStyle;rounded=1;html=1;strokeColor=#00e5ff;dashed=1;fontColor=#94a3b8;fontSize=10;endArrow=open;',
};

const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

function drawio(name, nodes, edges, w = 1400, h = 900) {
  const cells = ['<mxCell id="0"/>', '<mxCell id="1" parent="0"/>'];
  for (const [id, label, kind, x, y, cw, ch] of nodes) {
    cells.push(`<mxCell id="${id}" value="${esc(label)}" style="${STYLE[kind]}" vertex="1" parent="1"><mxGeometry x="${x}" y="${y}" width="${cw}" height="${ch}" as="geometry"/></mxCell>`);
  }
  edges.forEach(([from, to, label = '', kind = 'edge'], i) => {
    cells.push(`<mxCell id="e${i}" value="${esc(label)}" style="${STYLE[kind]}" edge="1" parent="1" source="${from}" target="${to}"><mxGeometry relative="1" as="geometry"/></mxCell>`);
  });
  const xml = `<mxfile host="tools/diagrams.mjs" type="device">
  <diagram id="${name}" name="${name}">
    <mxGraphModel dx="${w}" dy="${h}" grid="1" gridSize="10" guides="1" page="1" pageWidth="${w}" pageHeight="${h}" background="#050811" math="0" shadow="0">
      <root>
        ${cells.join('\n        ')}
      </root>
    </mxGraphModel>
  </diagram>
</mxfile>
`;
  writeFileSync(join(OUT, `${name}.drawio`), xml);
}

// [id, label, style, x, y, w, h]
drawio(
  'architecture',
  [
    ['assets', 'shinobi-rx-assets', 'ext', 40, 40, 170, 70],
    ['pallet', 'pallet-runner\nout/unlocks/*.json', 'ext', 1180, 40, 180, 70],
    ['gData', 'Repo data', 'group', 40, 160, 400, 200],
    ['lib', 'assets/library/*\nassets.lock.json', 'node', 60, 200, 170, 60],
    ['data', 'data/cast.json\nmissions/ recipes/ levels/', 'node', 250, 200, 170, 60],
    ['contracts', 'contracts/*.schema.json\ncast · mission · recipe ·\nlook-ref · cross-progression', 'node', 150, 280, 200, 66],
    ['gCore', 'Node core  src/', 'group', 520, 160, 400, 320],
    ['jcast', 'cast.js · mission.js · recipe.js\nTC-01 / TC-04 / TC-03', 'node', 540, 275, 360, 50],
    ['jpaths', 'paths.js  TC-07', 'node', 540, 200, 170, 56],
    ['junlock', 'cross-progression.js\nunlock-reader.js', 'node', 730, 200, 170, 56],
    ['jsim', 'sim/sagano-loop.js\nmulberry32(seed)  TC-02 / TC-05', 'node', 540, 340, 360, 50],
    ['cli', 'tools/ botplay-sagano · consume-unlocks · validate-cast', 'node', 540, 410, 360, 50],
    ['gGodot', 'Godot runtime  game/', 'group', 990, 160, 380, 320],
    ['gunlock', 'UnlockReader', 'node', 1010, 200, 340, 40],
    ['boot', 'main_boot.gd → AssetGate\n(needs assets.lock.json)', 'node', 1010, 255, 340, 50],
    ['scene', 'mission_scene.gd → SafePaths → LevelLoader', 'node', 1010, 320, 340, 44],
    ['gmirror', 'CastLoader · MissionLoader\nCraftStation · SaganoBot', 'node', 1010, 380, 340, 56],
    ['quit', 'quit(2)', 'bad', 1400, 265, 90, 30],
    ['gt', 'tools/run_tests.sh\ngame/tests/test_*.gd', 'node', 1010, 540, 340, 56],
    ['nt', 'node --test\nunit · system · integration · security', 'node', 520, 540, 400, 56],
    ['gate', 'scripts/verify.sh → VERIFY OK', 'gate', 620, 680, 420, 70],
  ],
  [
    ['assets', 'lib', 'factory library install'],
    ['contracts', 'gCore', 'mirrored', 'dashed'],
    ['contracts', 'gGodot', 'mirrored', 'dashed'],
    ['data', 'jcast'],
    ['jcast', 'jsim'],
    ['jsim', 'cli'],
    ['pallet', 'junlock', 'drops'],
    ['pallet', 'gunlock', 'drops'],
    ['boot', 'quit', 'missing lock'],
    ['gCore', 'nt'],
    ['gGodot', 'gt'],
    ['nt', 'gate'],
    ['gt', 'gate'],
  ],
  1520,
);

drawio(
  'cross-progression',
  [
    ['writer', 'pallet-runner\ntools/write-unlock.mjs', 'ext', 40, 60, 200, 70],
    ['dir', 'out/unlocks/<key>.json\n(last write wins)', 'node', 300, 70, 220, 50],
    ['load', 'loadUnlocks(dir, fs)\n*.json · key == name\n≤256 files · ≤16 KiB', 'node', 580, 50, 240, 90],
    ['skip', 'skipped[]\n{ file, errors }', 'bad', 600, 200, 200, 50],
    ['apply', 'applyUnlocks(state, records)\nvalidateUnlock → apply', 'node', 880, 60, 240, 70],
    ['cos', 'cosmetic / weapon-skin\n→ unlocks[key]', 'node', 760, 300, 200, 50],
    ['pot', 'potion\n→ unlocks[key] + item ×1..99', 'node', 980, 300, 220, 50],
    ['slot', 'inventory-slot\n→ unlocks[key] + slots+1', 'node', 1220, 300, 200, 50],
    ['state', '{ inventory, unlocks, slots }\ngrants once per key', 'gate', 960, 440, 280, 70],
  ],
  [
    ['writer', 'dir'],
    ['dir', 'load'],
    ['load', 'skip', 'unsafe / too big / invalid'],
    ['load', 'apply', 'records (sorted)'],
    ['apply', 'cos'],
    ['apply', 'pot'],
    ['apply', 'slot'],
    ['cos', 'state'],
    ['pot', 'state'],
    ['slot', 'state'],
  ],
  1460,
  560,
);

console.log('wrote docs/diagrams/architecture.drawio, cross-progression.drawio');

if (!process.argv.includes('--no-render')) {
  const has = (bin) => { try { execFileSync('which', [bin], { stdio: 'ignore' }); return true; } catch { return false; } };
  for (const f of readdirSync(OUT).sort()) {
    const src = join(OUT, f);
    const svg = f.endsWith('.drawio') ? `${src}.svg` : src.replace(/\.mmd$/, '.svg');
    try {
      if (f.endsWith('.mmd') && has('mmdc')) {
        execFileSync('mmdc', ['-i', src, '-o', svg, '-t', 'dark', '-b', '#050811'], { stdio: 'ignore' });
        console.log(`rendered ${f}`);
      } else if (f.endsWith('.drawio') && has('drawio')) {
        execFileSync('drawio', ['-x', '-f', 'svg', '-o', svg, src], { stdio: 'ignore' });
        console.log(`rendered ${f}`);
      }
    } catch (err) {
      console.error(`render failed for ${f}: ${err.message.split('\n')[0]}`);
    }
  }
}
