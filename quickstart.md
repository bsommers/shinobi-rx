# Quickstart: Shinobi Rx

## Prerequisites

- Sibling asset library at `../assets-library` (or clone [shinobi-rx-assets](https://github.com/bsommers/shinobi-rx-assets))
- Node 22+ (for TC-06 / factory CLI)
- Godot 4.7 via `tools/install_godot.sh` (or `GODOT_BIN`)

## Verify (Tasks 1–4 gate)

```bash
cd ../shinobi-rx
scripts/verify.sh
# → library.verify OK (8 assets)
# → cast validate (TC-01) + unit contracts (TC-01/03/04)
# → system Sagano (TC-02) + botplay seed (TC-05) + assets.lock (TC-06)
# → security paths (TC-07)
# → Godot headless RESULT N passed, 0 failed
```

Cast roster: `data/cast.json` (ned/neo/kiko/benkai + orochi). Look-ref sample: `data/look-refs/cyber-shinobi.json`. Mission cast binding rejects unknown `allowedCast` ids (TC-04).

## Sagano slice (Task 3)

```bash
node tools/botplay-sagano.mjs --seed 1 --cast neo
# → {"status":"cleared","nightLotus":N,"lotusGoal":3,...}

# Godot level scene
tools/godot.sh --path game game/scenes/sagano.tscn
```

Loop: scout hub → craft `scout-tonic` → infiltrate `sagano-bamboo` → gather Night-Lotus → deliver to Wholesome Fort.

## Play

```bash
tools/install_godot.sh   # once
tools/godot.sh --path game
# Main scene refuses start if assets.lock / shinobi.neo.reference are missing (TC-06)
# Demo district look: open game/scenes/district_demo.tscn
```

## Re-install library assets

```bash
/path/to/game-factory/bin/factory library install \
  --project . --library ../assets-library --all --yes
factory library verify --project .
```

## Related

- Spec parts: `../spec/parts/03-shinobi-rx-pitch.md`
- Companion game: `../pallet-runner/`
- Factory: [game-factory](https://github.com/bsommers/game-factory) skills `look-assets`, `find-reuse-assets`, `godot-runtime`
