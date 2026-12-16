#!/usr/bin/env node
/**
 * Validate data/cast.json against contracts/cast.schema.json (mirrored in src/core/cast.js)
 * and resolve every libraryAssetId / lookId under assets/library (or --library).
 */
import { readFileSync, existsSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const castPath = process.argv[2] || join(root, 'data/cast.json');
const libIdx = process.argv.indexOf('--library');
const libraryRoot = libIdx >= 0
  ? process.argv[libIdx + 1]
  : join(root, 'assets/library');

const { validateCast, resolveCastLibraryIds } = await import(
  pathToFileURL(join(root, 'src/core/cast.js')).href
);

const def = JSON.parse(readFileSync(castPath, 'utf8'));
const shape = validateCast(def);
if (!shape.ok) {
  console.error('INVALID cast shape:', shape.errors.join('; '));
  process.exit(1);
}
const resolved = resolveCastLibraryIds(def, libraryRoot, { existsSync });
if (!resolved.ok) {
  console.error('INVALID missing library assets:', resolved.missing.join(', '));
  process.exit(1);
}
const heroes = def.members.filter((m) => m.playable !== false && m.role !== 'antagonist');
const orochi = def.members.find((m) => m.id === 'orochi');
console.log(
  'OK',
  def.members.length,
  'members (',
  heroes.length,
  'heroes +',
  orochi ? 'orochi' : 'no-orochi',
  '), all library ids resolved under',
  libraryRoot,
);
