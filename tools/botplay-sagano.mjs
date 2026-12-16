#!/usr/bin/env node
/**
 * Headless Sagano loop (Task 3). Prints one JSON summary line (TC-02 / TC-05).
 * Usage: node tools/botplay-sagano.mjs [--seed N] [--cast neo]
 */
import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const args = process.argv.slice(2);
const seedIdx = args.indexOf('--seed');
const castIdx = args.indexOf('--cast');
const seed = seedIdx >= 0 ? Number(args[seedIdx + 1]) : 1;
const castId = castIdx >= 0 ? args[castIdx + 1] : 'neo';

const { runSaganoLoop, summaryJson } = await import(
  pathToFileURL(join(root, 'src/sim/sagano-loop.js')).href
);

const mission = JSON.parse(readFileSync(join(root, 'data/missions/sagano.json'), 'utf8'));
const cast = JSON.parse(readFileSync(join(root, 'data/cast.json'), 'utf8'));
const recipe = JSON.parse(readFileSync(join(root, 'data/recipes/scout-tonic.json'), 'utf8'));

const result = runSaganoLoop({ mission, cast, recipe, seed, castId });
process.stdout.write(summaryJson(result));
if (result.status !== 'cleared') process.exit(1);
