# Quickstart: Shinobi Rx

## Today (specs only)

```bash
# Shared assets
cd ../shinobi-rx-assets  # or: git clone https://github.com/bsommers/shinobi-rx-assets
node tools/library/validate-cli.mjs validate .
node tools/library/validate-cli.mjs index . --check

# Read contracts
ls contracts/
```

## After scaffold (Task 1)

```bash
# Expected once game/ exists:
scripts/verify.sh
# Play hub → Sagano slice per README in game/
```

## Related

- Spec parts: `../spec/parts/03-shinobi-rx-pitch.md`
- Companion game: `../pallet-runner/`
- Factory: [game-factory](https://github.com/bsommers/game-factory) skills `look-assets`, `find-reuse-assets`, `godot-runtime`
