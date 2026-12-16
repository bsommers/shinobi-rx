# Quickstart: Shinobi Rx

## Prerequisites

- Sibling asset library at `../assets-library` (or clone [shinobi-rx-assets](https://github.com/bsommers/shinobi-rx-assets))
- Node 22+ (for TC-06 / factory CLI)
- Godot 4.7 via `tools/install_godot.sh` (or `GODOT_BIN`)

## Verify (Task 1 gate)

```bash
# Shared assets (optional if already installed into this repo)
cd ../assets-library
node tools/library/validate-cli.mjs validate .

cd ../shinobi-rx
scripts/verify.sh
# → library.verify OK (8 assets)
# → TC-06 node:test pass
# → Godot headless RESULT N passed, 0 failed
```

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
