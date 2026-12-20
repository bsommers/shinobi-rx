# Architecture

Shinobi Rx has three layers that share one set of contracts:

1. **Contracts** (`contracts/*.schema.json`): the source of truth for every data shape.
2. **Pure-JS core** (`src/core/`, `src/sim/`): validators, crafting, path safety, unlock application and the headless mission loop. No dependencies, deterministic, run by `node --test`.
3. **Godot runtime** (`game/`): scenes and GDScript mirrors of the same rules, tested headless by `tools/run_tests.sh`.

Data lives in `data/` and shared art lives in `assets/library/` (installed from the asset library and pinned by `assets.lock.json`). Full ASCII schematic: [diagrams/ascii_architecture.txt](diagrams/ascii_architecture.txt).

```mermaid
flowchart TB
  Assets[(shinobi-rx-assets)] -->|factory library install| Lib[assets/library<br/>assets.lock.json]
  Pallet[(pallet-runner)] -->|out/unlocks/*.json| Drops[unlock drops]
  Contracts[contracts/*.schema.json<br/>cast · mission · recipe · look-ref · cross-progression]
  Data[data/<br/>cast · missions · recipes · levels]
  Core[src/ Node core<br/>cast · mission · recipe · paths<br/>unlock-reader · sagano-loop]
  Godot[game/ Godot 4.7<br/>AssetGate · SafePaths · LevelLoader<br/>CraftStation · SaganoBot · UnlockReader]

  Contracts -.->|mirrored| Core
  Contracts -.->|mirrored| Godot
  Data --> Core
  Data --> Godot
  Lib --> Godot
  Drops --> Core
  Drops --> Godot

  Core --> NT[node --test + tools/*.mjs CLIs]
  Godot --> GT[tools/run_tests.sh]
  NT --> Gate{{scripts/verify.sh → VERIFY OK}}
  GT --> Gate
```

## Repository layout

| Path | Role |
|---|---|
| `contracts/` | JSON Schemas: `cast`, `mission`, `recipe`, `look-ref`, `cross-progression` |
| `data/` | Game data: `cast.json`, `missions/`, `recipes/`, `levels/`, `look-refs/` |
| `assets/library/` | Installed shared assets (bibles, previews, look packs); `assets.lock.json` pins hashes |
| `game/assets/library/` | Installed Meshy models (`model.*`: Neo, samurai guard, props); `.glb` git-ignored, restored by `tools/install_models.sh` |
| `src/core/` | Validators and rules mirrored from the contracts |
| `src/sim/sagano-loop.js` | Deterministic headless mission loop (seeded mulberry32) |
| `game/` | Godot project (`project.godot`, `scenes/`, `scripts/`, `tests/`, `vfx/`) |
| `tools/` | CLIs: botplay, unlock consume, cast validation, screenshots, builds, asset fetchers, brand kit |
| `test/` | Node tests by tier: `unit/`, `system/`, `integration/`, `security/`, plus `fixtures/` |
| `scripts/verify.sh` | The single verify gate |
| `site-src/` | Build tooling for the GitHub Pages site in `docs/` |

## Module map: JS core and its Godot mirror

| Rule | JS (`src/`) | GDScript (`game/scripts/`) | Tests |
|---|---|---|---|
| Cast roster, library id resolution | `core/cast.js` | `cast/cast_loader.gd` | TC-01, `test_cast_loader.gd` |
| Mission shape + cast references | `core/mission.js` | `cast/mission_loader.gd` | TC-04, `test_mission_loader.gd` |
| Recipe validation and crafting | `core/recipe.js` | `hub/craft_station.gd` | TC-03, `test_craft_station.gd` |
| Look references (generator input) | `core/look-ref.js` | none (`look/look_apply.gd` applies environment looks, a different format) | `test/unit/look-ref.test.mjs` |
| Safe level paths | `core/paths.js` | `core/safe_paths.gd` | TC-07, `test_safe_paths.gd` |
| Unlock validation + apply | `core/cross-progression.js`, `core/unlock-reader.js` (+ `unlock-reader-node.js` fs adapter) | `core/cross_progression.gd`, `core/unlock_reader.gd` | `cross-progression`, `unlock-reader`, `unlock-consume`, `unlock-paths` tests; `test_unlock_reader.gd` |
| Sagano mission loop | `sim/sagano-loop.js` | `mission/sagano_bot.gd` (companion clear check) | TC-02, TC-05, `test_sagano_bot.gd` |
| Asset install gate | `factory library verify` | `bootstrap/asset_gate.gd` | TC-06, `test_asset_gate.gd` |

The Node implementation is the source of truth for determinism (TC-05). The Godot bot only confirms the mission clears.

## Execution flows

### Game boot (`scenes/main.tscn`)

`main_boot.gd` calls `AssetGate.assert_or_quit()` before anything else. The gate resolves the repo root as the parent of `res://` (the lock and library sit beside `game/`, not inside it), then requires `assets.lock.json` and `assets/library/shinobi.neo.reference/bible.json`. If either is missing it logs `AssetGate: <reason>` and quits with exit code 2.

### Mission scene (`scenes/mission.tscn`)

One scene runs every mission. `mission_scene.gd` picks the mission id (title screen selection, then `-- --mission=<id>`, then `sagano`), reads `data/missions/<id>.json` and its `data/recipes/<recipeId>.json` through `SafePaths`, and builds `MissionState` from the recipe and the mission's `gather` objective (reagent and count). Missions listed in `MissionScene.MISSIONS` each get a Play button on the title screen. It then resolves the mission's `levelId` through `SafePaths` and passes the JSON to `LevelLoader`, which builds:

| level3d key | Godot node |
|---|---|
| `pieces` | `StaticBody3D` (collision layer 1) with a simple mesh |
| `triggers` | `Area3D` in group `trigger`, emits `trigger_entered` |
| `hazards` | Hazard volumes (`startActive`) |
| `checkpoints` | `SphereShape3D` areas built from `radius` |
| `spawns` | Spawn markers |

Volumes need a `shape` of `box`, `sphere` or `cylinder`.

### Headless mission loop (`runSaganoLoop`)

See [subsystems/mission-loop.md](subsystems/mission-loop.md) and [diagrams/sagano-loop-sequence.mmd](diagrams/sagano-loop-sequence.mmd).

### Cross-progression

Pallet Runner writes `out/unlocks/<key>.json` (last write wins). Shinobi reads the directory, validates each record, and folds it into `{ inventory, unlocks, slots }`. See [subsystems/cross-progression.md](subsystems/cross-progression.md).

## Storage

There is no database and no runtime network. State is plain JSON:

| Store | Writer | Reader |
|---|---|---|
| `data/**/*.json` | Developers (validated by contracts) | Core + Godot loaders |
| `assets/library/**`, `assets.lock.json` | `factory library install` | `factory library verify`, `AssetGate`, cast loaders |
| `../pallet-runner/out/unlocks/*.json` | Pallet Runner | `consume-unlocks.mjs`, `UnlockReader` |
| Save state `{ inventory, unlocks, slots }` | `applyUnlocks` / craft | In-memory in this slice; persistence is a follow-on |

## Determinism

- `mulberry32(seed)` drives every random choice in the sim.
- `summary()` emits keys in a fixed order and sorts inventory keys, so the same seed yields byte-identical JSON (TC-05).
- Unlock application is idempotent per key: replaying a drop records it again but grants items or slots only once.

## Related

- [diagrams/](diagrams/README.md): ASCII, Mermaid and draw.io versions of these flows
- [../data-model.md](../data-model.md): entity definitions
- [running.md](running.md): commands and exit codes
