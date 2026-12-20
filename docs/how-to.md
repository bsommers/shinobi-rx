# How-to

Practical recipes. Commands run from the repo root unless noted.

## Add a mission

1. Write `data/missions/<id>.json` against `contracts/mission.schema.json`. `levelId` must match `^[a-z][a-z0-9-]{0,63}$` and name a file in `data/levels/`. `allowedCast` may only use ids from `data/cast.json`.
2. Add the level as `data/levels/<levelId>.json` (level3d format: `pieces`, `spawns`, `triggers`, `hazards`, `checkpoints`; volumes need `shape`, checkpoints need `radius`, hazards use `startActive`). Copy it to `game/data/levels/` too, because Godot reads from `res://`.
3. Prove it validates:

   ```bash
   node -e "import('./src/core/mission.js').then(async m=>{const fs=await import('node:fs');const r=m.validateMission(JSON.parse(fs.readFileSync('data/missions/<id>.json')),JSON.parse(fs.readFileSync('data/cast.json')));console.log(r)})"
   ```

4. Files starting with `_` (for example `_fixture-hub-scout.json`) are fixtures; the Pages catalog skips them.

## Add a recipe

Write `data/recipes/<id>.json` with `inputs` (non-empty), `output` and `station`. An empty `inputs` array is rejected by `validateRecipe` and `CraftStation` (TC-03). Add a unit test next to `test/unit/recipe.test.mjs`.

## Replay a botplay run and compare seeds

```bash
node tools/botplay-sagano.mjs --seed 7 > a.json
node tools/botplay-sagano.mjs --seed 7 > b.json
cmp a.json b.json && echo identical          # TC-05 guarantee
node tools/botplay-sagano.mjs --seed 7 --cast kiko | node -e "process.stdin.on('data',d=>console.log(JSON.parse(d).log))"
```

An unknown `--cast` returns `status: "rejected"` and exit 1.

## Consume Pallet Runner unlocks

```bash
(cd ../pallet-runner && node tools/write-unlock.mjs --seed 1 --cast neo)   # writes out/unlocks/<key>.json
node tools/consume-unlocks.mjs                                  # default dir ../pallet-runner/out/unlocks
node tools/consume-unlocks.mjs --dir test/fixtures/unlocks      # fixture: 1 applied, 1 skipped
```

Read `skipped[].errors` to see why a drop was rejected. Rules are in [subsystems/cross-progression.md](subsystems/cross-progression.md).

## Capture a screenshot for docs

```bash
tools/shot.sh scenes/mission.tscn docs/screenshots/sagano.png --size 1280x720 --frames 45 --cam 0,8,18,0,-25
```

Needs a GPU and Xvfb. It renders in a private X server, never on your desktop.

## Run only part of the suite

```bash
node --test test/unit/recipe.test.mjs     # one Node file
tools/run_tests.sh unlock                 # Godot tests whose file or method contains "unlock"
npm test                                  # all Node tiers, no Godot, no factory
```

## Rebuild the brand kit and the Pages site

```bash
node tools/brand.mjs                                   # logos, icon, badges (Inkscape for PNGs)
node site-src/sync.mjs                                 # catalog, docs/project mirror, cast thumbnails
cd site-src && npm ci && npm run build && npm run smoke
```

`test/integration/pages-site.test.mjs` fails if you edit a root doc or data file without re-running `sync.mjs`.

## CI

The repo has no hosted CI workflow on purpose (hosted minutes are conserved). Run the gate locally before pushing:

```bash
FACTORY_BIN=/path/to/game-factory/bin/factory scripts/verify.sh
```

A minimal hosted job, if one is added later, would install Node 20, run `tools/install_godot.sh`, and run `npm test && tools/run_tests.sh` (skipping `library verify` unless `factory` is available).

## Debugging

There is no telemetry. The debugging signals are:

| Signal | Where |
|---|---|
| Botplay phase log | `log[]` in the botplay JSON: `scout`, `synthesize`, `infiltrate`, `gather`, `deliver` |
| Validation errors | `errors[]` in botplay output; `skipped[].errors` in consume-unlocks output |
| Godot test output | `tools/run_tests.sh` prints `PASS`/`FAIL` per method and fails on any `SCRIPT ERROR` |
| Boot refusal | `AssetGate: <reason>` on stderr, exit code 2 |
| Render logs | `tools/shot.sh` captures the Godot log in a temp file and prints its `SHOT_`, `ERROR` and `Vulkan` lines |

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `godot.sh: no Godot binary` | Godot not installed | `tools/install_godot.sh` or set `GODOT_BIN` |
| `verify.sh` fails at `library.verify` with "not found" | `FACTORY_BIN` points at a path that does not exist on this machine | Set `FACTORY_BIN` to your `factory` binary |
| `run_tests.sh` fails although every test printed `PASS` | A GDScript `SCRIPT ERROR` (parse error) was printed | Read the first `SCRIPT ERROR` line; common causes below |
| `Parse Error: Invalid escape` in a `.gd` file | GDScript rejects `"\0"` | Use `String.chr(0)` |
| Type inference error on `:=` with a preloaded script's static call | Godot cannot infer the type | Declare the type explicitly (`var x: int = ...`) |
| `abs()` parse error | Ambiguous numeric type | Use `absi()` / `absf()` |
| `class_name` lookups fail on a fresh clone | Cold `.godot/` cache | `run_tests.sh` refreshes imports first; run it once before the editor |
| Game quits immediately with code 2 | `AssetGate`: lock or `shinobi.neo.reference/bible.json` missing | `factory library install --all` |
| Level loads with no collision | Volume missing `shape`, or checkpoint uses `size` instead of `radius` | Match `game/tests/level/fixtures/*.json` |
| `SyntaxError: Cannot use import statement` | Running a `.js` file outside the ESM package | Run from the repo root; `package.json` sets `"type": "module"` |
| Pages integration test reports stale files | Root doc or data changed without a resync | `node site-src/sync.mjs` |
