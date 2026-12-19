<!-- Generated from ../../plan.md by site-src/sync.mjs. Edit the original, then run: node site-src/sync.mjs -->
# Implementation Plan: Mam's Club — Shinobi Rx (MVP slice)

## 1. Goal

Deliver a **playable 3D third-person vertical slice** of Shinobi Rx: Club hub, one castle/bamboo infiltration level, stealth + synthesis + delivery loop, using shared `shinobi-rx-assets` characters and `look` packs. A zero-context agent can execute `tasks.md` without re-deriving intent.

## 2. Motivation (Measured)

- Observed: Gemini export is a single HTML blob; two games and reusable looks were tangled — agents would re-prompt characters each session.
- Expected: contract-first dirs + asset library cut rework; library validate already green (`8 assets` indexed).

## 3. Architecture Changes

```
Current:  spec/source HTML dump
Proposed: shinobi-rx/ (this plan)
            → Godot or factory 3D action scaffold (TBD in research.md)
            → assets.lock.json ← [shinobi-rx-assets](https://github.com/bsommers/shinobi-rx-assets) (character + look)
            → data/levels, data/recipes, data/cast
Pallet Runner remains a sibling dir; shared only via shinobi-rx-assets + cross-progression contract.
```

## 4. Contracts & Schemas

See `contracts/` — authoritative seams:

| Contract | Path | Consumer |
|---|---|---|
| Cast roster | `contracts/cast.schema.json` | character select, HUD, co-op slots |
| Look apply | `contracts/look-ref.schema.json` | generators / Meshy prompts / art pipelines |
| Level mission | `contracts/mission.schema.json` | level loader, botplay |
| Synthesis recipe | `contracts/recipe.schema.json` | hub crafting |
| Cross-game unlock | `contracts/cross-progression.schema.json` | Pallet Runner → Shinobi inventory |

Surfaces (uniform): in-game HUD, pause/codex, headless botplay CLI, future MCP `mission.validate` (optional later).

## 5. Global Constraints

- Reuse [game-factory](https://github.com/bsommers/game-factory) library format; do not invent a parallel asset JSON
- Characters and outfits come from [shinobi-rx-assets](https://github.com/bsommers/shinobi-rx-assets) (`type: character|look`); no duplicate bible copies in `game/`
- Shared library + games licensed Apache-2.0 for now (`shinobi-rx-assets` `licenseInfo.status: self-owned`)
- Prefer factory genres/skills (`gameplay-3d-core`, `godot-runtime`, `find-reuse-assets`, `look-assets`) over bespoke engines
- Deterministic botplay seed for CI screenshots
- Sibling tooling: [game-factory](https://github.com/bsommers/game-factory) (`capturing-reusable-tooling`)

## 6. Pre-Build Exhaustive Test Matrix

| ID | Dimension | Scenario | Expected | Tier | Target |
|---|---|---|---|---|---|
| TC-01 | Happy | Load cast JSON with 4 heroes + Orochi ref | All ids resolve to library assets | unit | `tests/unit/test_cast.py` or `.gd` |
| TC-02 | Happy | Mission Sagano harvest completes under bot | `status=cleared`, Night-Lotus count ≥ goal | system | `tests/system/test_mission_sagano.*` |
| TC-03 | Boundary | Empty recipe ingredients | Typed validation error; no craft | unit | `tests/unit/test_recipe.*` |
| TC-04 | Negative | Mission references unknown character id | Fail validate; do not start | unit | `tests/unit/test_mission.*` |
| TC-05 | Idempotency | Replay same seed botplay twice | Byte-identical summary JSON | integration | `tests/integration/test_botplay_seed.*` |
| TC-06 | Fault | Missing library asset on install | `library.verify` fails; game refuses start | integration | `tests/integration/test_assets_lock.*` |
| TC-07 | Security | Path traversal in mission asset path | Rejected by safe path rules | security | `tests/security/test_paths.*` |

## 7. Tasks

### Task 1: Scaffold runtime + wire library — DONE
**Files:** `game/` (scaffold), `assets.lock.json`, `README.md`
**Produces:** Runnable project that installs `shinobi.*.reference` + looks
- [x] Write failing-then-passing TC-06 (`test/integration/assets-lock.test.mjs`; Godot `AssetGate` + `game/tests/test_asset_gate.gd`)
- [x] Scaffold via game-factory `--genre mystery-action-3d` (Godot 4.7 under `game/`) per locked `research.md`
- [x] `library.install --all` from sibling `../assets-library` (8 assets → `assets/library/` + `assets.lock.json`)
- [x] Verify: `scripts/verify.sh` → library.verify + TC-06 + `tools/run_tests.sh` (25 passed)

### Task 2: Cast + look contracts — DONE
**Files:** `data/cast.json`, `contracts/*`, tests
**Produces:** Validated cast roster consuming library ids
- [x] Failing-then-passing TC-01, TC-04 (`test/unit/cast.test.mjs`, `test/unit/mission.test.mjs`; Godot `test_cast_loader.gd` / `test_mission_loader.gd`)
- [x] Implement loaders (`src/core/cast.js`, `look-ref.js`, `mission.js`; Godot `game/scripts/cast/*`; `tools/validate-cast.mjs`)
- [x] Verify unit suite green (`scripts/verify.sh` includes cast validate + node unit + Godot)

### Task 3: Hub synthesis + one mission — DONE
**Files:** `data/recipes/*`, `data/missions/sagano.json`, level scene
**Produces:** Scout→synthesize→infiltrate→deliver loop for Sagano
- [x] Failing-then-passing TC-02, TC-03, TC-05 (`test/system/sagano-mission.test.mjs`, `test/unit/recipe.test.mjs`, `test/integration/botplay-seed.test.mjs`; Godot craft/sagano tests)
- [x] Implement minimal loop (`src/sim/sagano-loop.js`, `tools/botplay-sagano.mjs`, `game/scripts/hub/craft_station.gd`, `game/scenes/sagano.tscn` + `data/levels/sagano-bamboo.json`)
- [x] Verify system/integration (`scripts/verify.sh` includes Sagano botplay + unit/system/integration)

### Task 4: Slice polish gate
**Files:** docs screenshots, `scripts/verify.sh`
**Produces:** Verify script covering matrix tiers present
- [x] Wire TC-07 (`src/core/paths.js`, `test/security/paths.test.mjs`, Godot `SafePaths`)
- [x] `scripts/verify.sh` exit 0 (unit/system/integration/security + Godot)

### Task 5: Consume Pallet Runner unlocks
**Files:** `src/core/cross-progression.js`, `src/core/unlock-reader.js`, `src/core/unlock-reader-node.js`, `tools/consume-unlocks.mjs`, Godot `game/scripts/core/cross_progression.gd` + `unlock_reader.gd`, fixtures `test/fixtures/unlocks/`
**Produces:** `{ inventory, unlocks, slots }` state from `out/unlocks/<key>.json` drops
- [x] Failing-then-passing UC-01..UC-07 (`test/unit/cross-progression.test.mjs`, `test/unit/unlock-reader.test.mjs`, `test/security/unlock-paths.test.mjs`, `test/integration/unlock-consume.test.mjs`; Godot `test_unlock_reader.gd`)
- [x] Apply rules: `cosmetic`/`weapon-skin` recorded only; `potion` grants `payload.itemId`×`count` (1..99) into inventory; `inventory-slot` adds a slot. Grants once per key; a later record for the same key replaces the stored one (last-write-wins, like the writer)
- [x] Untrusted drops: only `<key>.json` names matching the key grammar are read; key must equal file name; at most 256 files and 16 KiB each; bad files are skipped and reported, never fatal
- [x] `scripts/verify.sh` runs the CLI against the fixture dir

## 8. Threat & Failure Model

| Threat | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Asset license drift | Med | Low | Apache-2.0 + public license audit gate |
| Scope explosion to full campaign | High | High | MVP = hub + one mission only |
| Engine choice thrash | Med | High | Lock in `research.md` before Task 1 code |
| Cast drift vs Pallet Runner | Med | Med | Single shinobi-rx-assets source of truth |

## 9. Verification Plan

```bash
cd ../shinobi-rx-assets  # or: git clone https://github.com/bsommers/shinobi-rx-assets && node tools/library/validate-cli.mjs validate .
cd ../shinobi-rx && scripts/verify.sh   # once scaffolded
```

Expected (post-scaffold): library OK; unit/integration/system counts match matrix rows present.
