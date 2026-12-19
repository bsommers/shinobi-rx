#!/usr/bin/env node
// Generates the Shinobi Rx brand kit (hero banner, square icon, category icons)
// as dependency-free SVGs, then rasterizes PNGs with Inkscape when available.
//
//   node tools/brand.mjs            # write SVGs + PNGs
//   node tools/brand.mjs --svg-only # skip rasterizing
import { mkdirSync, writeFileSync, existsSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');

const C = {
  bg: '#050a14',
  panel: '#070d1c',
  blade: '#0a1a2e',
  cyan: '#00e5ff',
  sky: '#38bdf8',
  green: '#00ff9d',
  ink: '#e6fbff',
};
const MONO = "'DejaVu Sans Mono', Consolas, 'Liberation Mono', monospace";

const f = (n) => Number(n.toFixed(1));

function polar(cx, cy, r, deg) {
  const a = (deg * Math.PI) / 180;
  return [f(cx + r * Math.cos(a)), f(cy + r * Math.sin(a))];
}

function hexPoints(cx, cy, r, rot = -90) {
  return Array.from({ length: 6 }, (_, i) => polar(cx, cy, r, rot + i * 60).join(',')).join(' ');
}

function grid(w, h, step, color, opacity, width) {
  const lines = [];
  for (let x = step; x < w; x += step) lines.push(`M${x} 0V${h}`);
  for (let y = step; y < h; y += step) lines.push(`M0 ${y}H${w}`);
  return `<path d="${lines.join('')}" stroke="${color}" stroke-opacity="${opacity}" stroke-width="${width}" fill="none"/>`;
}

const glowFilter = (id, sd) => `
    <filter id="${id}" x="-30%" y="-30%" width="160%" height="160%">
      <feGaussianBlur in="SourceGraphic" stdDeviation="${sd}" result="b"/>
      <feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge>
    </filter>`;

// Hex shield + four-blade shuriken + antidote cross, drawn in a 512x512 frame.
// Every stroke is >= 12px so the mark survives a 32px downscale.
function emblem() {
  const cx = 256, cy = 256;
  const blades = [0, 90, 180, 270].map((deg) => {
    const tip = polar(cx, cy, 158, deg - 90);
    const l = polar(cx, cy, 58, deg - 90 - 45);
    const r = polar(cx, cy, 58, deg - 90 + 45);
    const hook = polar(cx, cy, 92, deg - 90 + 24);
    return `M${cx} ${cy}L${l}L${tip}L${hook}L${r}Z`;
  });
  const nodes = Array.from({ length: 6 }, (_, i) => polar(cx, cy, 200, -90 + i * 60))
    .map(([x, y]) => `<circle cx="${x}" cy="${y}" r="14" fill="${C.green}"/>`)
    .join('');
  return `
  <g filter="url(#glow)" stroke-linejoin="round" stroke-linecap="round">
    <polygon points="${hexPoints(cx, cy, 200)}" fill="none" stroke="${C.cyan}" stroke-width="14"/>
    <polygon points="${hexPoints(cx, cy, 176, -60)}" fill="none" stroke="${C.sky}" stroke-width="12" stroke-opacity="0.55" stroke-dasharray="28 22"/>
    <path d="${blades.join('')}" fill="${C.blade}" stroke="${C.cyan}" stroke-width="12"/>
    <circle cx="${cx}" cy="${cy}" r="50" fill="${C.bg}" stroke="${C.green}" stroke-width="12"/>
    <path d="M${cx} ${cy - 28}V${cy + 28}M${cx - 28} ${cy}H${cx + 28}" stroke="${C.green}" stroke-width="16"/>
    ${nodes}
  </g>`;
}

function squareIcon() {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <title>Shinobi Rx</title>
  <defs>${glowFilter('glow', 7)}
  </defs>
  <rect width="512" height="512" rx="96" fill="${C.bg}"/>
  ${grid(512, 512, 32, C.cyan, 0.07, 2)}
  <rect x="8" y="8" width="496" height="496" rx="90" fill="none" stroke="${C.cyan}" stroke-opacity="0.35" stroke-width="4"/>
  ${emblem()}
</svg>
`;
}

function heroBanner() {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="360" viewBox="0 0 1200 360">
  <title>Mam's Club: Shinobi Rx — The Prescription of Shadows</title>
  <defs>${glowFilter('glow', 7)}${glowFilter('textglow', 4)}
    <linearGradient id="fade" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0" stop-color="${C.cyan}" stop-opacity="0.9"/>
      <stop offset="1" stop-color="${C.cyan}" stop-opacity="0"/>
    </linearGradient>
  </defs>
  <rect width="1200" height="360" fill="${C.bg}"/>
  ${grid(1200, 360, 40, C.cyan, 0.08, 1)}
  <rect x="6" y="6" width="1188" height="348" rx="18" fill="none" stroke="${C.cyan}" stroke-opacity="0.3" stroke-width="2"/>
  <g transform="translate(36 36) scale(0.5625)">${emblem()}
  </g>
  <g font-family="${MONO}" font-weight="bold">
    <text x="360" y="102" font-size="20" letter-spacing="8" fill="${C.sky}">MAM'S CLUB</text>
    <text x="356" y="196" font-size="92" letter-spacing="10" fill="${C.ink}" stroke="${C.cyan}" stroke-width="2" filter="url(#textglow)">SHINOBI RX</text>
    <rect x="360" y="222" width="640" height="3" fill="url(#fade)"/>
    <text x="360" y="262" font-size="26" letter-spacing="8" fill="${C.sky}">THE PRESCRIPTION OF SHADOWS</text>
    <text x="360" y="306" font-size="16" letter-spacing="3" fill="${C.green}" font-weight="normal">STEALTH · SYNTHESIS · CURE  //  GODOT 4.7  //  APACHE-2.0</text>
  </g>
</svg>
`;
}

// 64x64 category badges sharing one frame and stroke system.
const GLYPHS = {
  stealth: `<path d="M12 32Q32 16 52 32Q32 48 12 32Z"/><circle cx="32" cy="32" r="6" stroke="${C.green}"/><path d="M14 22L50 42" stroke-opacity="0.6"/>`,
  craft: `<path d="M27 14H37M29 14V26L18 46A4 4 0 0 0 22 52H42A4 4 0 0 0 46 46L35 26V14"/><path d="M22 42H42" stroke="${C.green}"/>`,
  mission: `<path d="M12 19Q32 15 52 19M17 27H47M22 19V51M42 19V51"/><path d="M32 27V35" stroke="${C.green}"/>`,
  cast: `<circle cx="32" cy="32" r="17"/><path d="M15 30H49"/><circle cx="26" cy="30" r="1.5" fill="${C.green}" stroke="${C.green}"/><circle cx="38" cy="30" r="1.5" fill="${C.green}" stroke="${C.green}"/>`,
  unlocks: `<circle cx="22" cy="32" r="8"/><path d="M30 32H51M45 32V39M51 32V38"/><circle cx="22" cy="32" r="2" stroke="${C.green}"/>`,
  verify: `<path d="M32 12L48 18V32C48 42 41 49 32 52C23 49 16 42 16 32V18Z"/><path d="M24 32L30 38L41 26" stroke="${C.green}"/>`,
};

function categoryIcon(name, glyph) {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
  <title>Shinobi Rx — ${name}</title>
  <rect x="4" y="4" width="56" height="56" rx="12" fill="${C.panel}" stroke="${C.cyan}" stroke-width="2"/>
  <path d="M20 4V60M36 4V60M52 4V60M4 20H60M4 36H60M4 52H60" stroke="${C.cyan}" stroke-opacity="0.08" stroke-width="1"/>
  <g fill="none" stroke="${C.cyan}" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">${glyph}</g>
</svg>
`;
}

function write(rel, text) {
  const p = join(ROOT, rel);
  mkdirSync(dirname(p), { recursive: true });
  writeFileSync(p, text);
  return p;
}

function rasterize(svg, png, width) {
  execFileSync('inkscape', [svg, '--export-type=png', `--export-filename=${png}`, `--export-width=${width}`], { stdio: 'ignore' });
}

const icon = squareIcon();
const outputs = {
  hero: write('docs/assets/logo.svg', heroBanner()),
  icon: write('assets/logo.svg', icon),
};
write('docs/assets/icon.svg', icon);
write('game/icon.svg', icon);
for (const [name, glyph] of Object.entries(GLYPHS)) {
  write(`docs/assets/icons/icon-${name}.svg`, categoryIcon(name, glyph));
}

if (!process.argv.includes('--svg-only')) {
  try {
    execFileSync('inkscape', ['--version'], { stdio: 'ignore' });
  } catch {
    console.error('inkscape not found; wrote SVGs only');
    process.exit(0);
  }
  rasterize(outputs.hero, join(ROOT, 'docs/assets/logo.png'), 1200);
  rasterize(outputs.icon, join(ROOT, 'assets/logo.png'), 512);
}
console.log(`brand kit written (${Object.keys(GLYPHS).length} category icons)`);
for (const rel of ['docs/assets/logo.png', 'assets/logo.png']) {
  if (existsSync(join(ROOT, rel))) console.log(`  ${rel}`);
}
