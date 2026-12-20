<!-- Generated from ../../README.md by site-src/sync.mjs. Edit the original, then run: node site-src/sync.mjs -->
<p align="center"><img src="../assets/logo.png" alt="Mam's Club: Shinobi Rx — The Prescription of Shadows" width="900"></p>

# Mam's Club: Shinobi Rx

> **Part of the Game Factory ecosystem** — see the [Game Factory Handbook](https://github.com/bsommers/game-factory-handbook) ([this repo's page](https://github.com/bsommers/game-factory-handbook/blob/HEAD/handbook/02-repos/shinobi-rx.md)) for how this repo fits with the others.

**The Prescription of Shadows** — 3D third-person cyber-shinobi stealth on Godot 4.7. Cyber-shinobi pharmacists infiltrate feudal fortresses, gather reagents, synthesize antidotes and deliver the cure for Shogun Orochi's Shadow Plague.

**Site:** [bsommers.github.io/shinobi-rx](https://bsommers.github.io/shinobi-rx/) — gallery, cast, searchable explorer, and every doc rendered in-page (source in [`docs/index.html`](../index.html), built by [`site-src/`](https://github.com/bsommers/shinobi-rx/tree/main/site-src)).

## Features

- **Playable MVP slice:** Wholesome Fort hub with an alembic, the Sagano bamboo infiltration level, and the loop scout → craft scout-tonic → infiltrate → gather Night-Lotus → deliver.
- **Shared cast:** Ned, Neo, Kiko and Benkai (playable) and Shogun Orochi, installed from the hash-locked [shinobi-rx-assets](https://github.com/bsommers/shinobi-rx-assets) library.
- **Contract-first:** JSON Schemas in `contracts/`, mirrored by zero-dependency JS validators in `src/core/` and GDScript companions in `game/scripts/`.
- **Deterministic botplay:** the same seed produces byte-identical JSON (TC-05).
- **Cross-progression:** consumes unlock drops from the companion arcade [Pallet Runner](https://github.com/bsommers/pallet-runner), with strict limits on untrusted files.
- **One gate:** `scripts/verify.sh` runs the asset lock check, Node contract/system/integration/security tests, CLI smokes and headless Godot tests.

## Quickstart

```bash
git clone https://github.com/bsommers/shinobi-rx && cd shinobi-rx
tools/install_godot.sh                          # once: Godot 4.7 into .tools/
FACTORY_BIN=/path/to/factory scripts/verify.sh  # full gate → VERIFY OK
node tools/botplay-sagano.mjs --seed 1          # headless mission run → JSON
tools/godot.sh --path game                      # play (title → pick a mission)
tools/package_linux.sh && tools/smoke_linux.sh  # tester tarball in dist/
```

Playtesting: controls, mission steps and what to report are in [docs/TESTING.md](../TESTING.md).

## CLI reference

| Command | Purpose | Key flags |
|---|---|---|
| `scripts/verify.sh` | Full verify gate | env `FACTORY_BIN` |
| `node tools/botplay-sagano.mjs` | Headless Sagano run; exit 0 when cleared | `--seed N`, `--cast <id>` |
| `node tools/consume-unlocks.mjs` | Apply Pallet Runner unlock drops; prints `{applied, skipped, state}` | `--dir PATH` |
| `node tools/validate-cast.mjs` | Validate `data/cast.json` and resolve library ids | `--library PATH` |
| `tools/run_tests.sh` | Headless Godot tests | `[filter]` |
| `tools/godot.sh` | Project-local Godot wrapper | env `GODOT_BIN` |
| `tools/shot.sh` | Render one GPU frame to PNG | `--size`, `--frames`, `--cam` |
| `tools/build.sh` | Export builds | `linux\|windows\|macos\|all` |
| `npm test` | Node test tiers only | |

Full flags, environment variables and exit codes: [docs/running.md](../running.md).

## Documentation

| Doc | Role |
|---|---|
| [docs/purpose.md](../purpose.md) | What and why, threat model |
| [docs/architecture.md](../architecture.md) | Layers, module map, flows, storage |
| [docs/running.md](../running.md) | Install, run, flags, env vars, exit codes |
| [docs/TESTING.md](../TESTING.md) | Playtest guide: launch, controls, mission, what to report |
| [docs/how-to.md](../how-to.md) | Recipes, debugging, troubleshooting |
| [docs/subsystems/](../README.md#subsystems) | Mission loop, cross-progression, assets and safe paths |
| [docs/diagrams/](../diagrams/README.md) | ASCII, Mermaid and draw.io diagrams |
| [spec.md](spec.md) · [plan.md](plan.md) · [research.md](research.md) · [data-model.md](data-model.md) · [tasks.md](tasks.md) · [quickstart.md](quickstart.md) | Original spec, contract-first plan, engine decision, entities, tasks, walkthrough |
| [contracts/](https://github.com/bsommers/shinobi-rx/tree/main/contracts) · [spec/](https://github.com/bsommers/shinobi-rx/tree/main/spec) | Schemas; pitch and cast/look notes |

Godot project lives in `game/`. Shared cast & looks are installed under `assets/library/` (`assets.lock.json`).

License: [Apache-2.0](https://github.com/bsommers/shinobi-rx/blob/main/LICENSE). See [CREDITS.md](CREDITS.md) for installed asset attribution.
