# Subsystem: asset library, asset gate and safe paths

## Shared asset library

Characters and looks come from [shinobi-rx-assets](https://github.com/bsommers/shinobi-rx-assets), installed by game-factory into `assets/library/<asset-id>/`:

| Asset type | Files | Ids |
|---|---|---|
| Character reference | `asset.json`, `bible.json`, `preview.png`, `reference.png` | `shinobi.{ned,neo,kiko,benkai,orochi}.reference` |
| Look pack | `asset.json`, `look.json`, `preview.png` | `look.mams-club-cyber-shinobi-uniform`, `look.inked-feudal-character-art`, `look.shogun-samurai-armor` |

`assets.lock.json` records every installed file with its byte size and SHA-256. `data/cast.json` maps each cast member to a `libraryAssetId` and `lookIds`; `validate-cast.mjs` and `CastLoader` check that every id resolves on disk (TC-01).

```bash
factory library install --all      # install / refresh from the lock
factory library verify --project . # fail on any missing or changed file (first step of verify.sh)
```

## Asset gate (TC-06)

`game/scripts/bootstrap/asset_gate.gd` runs from `main_boot.gd` before the main scene does anything:

1. Resolve the repo root as two levels above `res://` (the lock lives beside `game/`).
2. Require `assets.lock.json`.
3. Require `assets/library/shinobi.neo.reference/bible.json`.
4. On failure: `push_error("AssetGate: <reason>")` and `get_tree().quit(2)`.

The Node side of TC-06 (`test/integration/assets-lock.test.mjs`) proves that a missing locked file makes `library verify` fail.

## Safe paths (TC-07)

Mission JSON names its level by id; the id becomes a file path, so it is treated as untrusted.

| Function (`src/core/paths.js`) | Rule |
|---|---|
| `isSafeRel(p)` | Relative only: no leading `/`, no drive letter, no backslash, no NUL, no empty / `.` / `..` segment, at most 240 characters |
| `resolveInside(root, rel)` | Returns the absolute path; **throws** if `rel` is unsafe or the result escapes `root` |
| `missionLevelRel(levelId)` | `levelId` must match `^[a-z][a-z0-9-]{0,63}$`; returns `<levelId>.json`, else `null` |
| `resolveMissionLevelPath(levelsRoot, levelId)` | Both of the above under `data/levels/`; never throws, returns `{ ok, path, rel }` or `{ ok: false, error }` |

`SafePaths` (`game/scripts/core/safe_paths.gd`) mirrors these rules; `mission_scene.gd` resolves the mission, recipe and level ids through it before `LevelLoader` reads anything. GDScript cannot use `"\0"`, so the NUL check uses `String.chr(0)`.

| Test | Covers |
|---|---|
| `test/security/paths.test.mjs` | Traversal, absolute, drive-letter, backslash, NUL, length |
| `game/tests/test_safe_paths.gd` | Godot parity |
