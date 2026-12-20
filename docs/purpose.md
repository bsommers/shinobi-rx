# Purpose

## What Shinobi Rx is

**Mam's Club: Shinobi Rx — The Prescription of Shadows** is a 3D third-person stealth-action game built on Godot 4.7. Cyber-shinobi pharmacists from Mam's Club infiltrate feudal-Japan fortresses, gather rare reagents, synthesize antidotes at a hub alembic, and deliver cures against Shogun Orochi's Shadow Plague.

The current build is an MVP vertical slice:

| Piece | State |
|---|---|
| Wholesome Fort hub with an alembic craft station | Logic + Godot mirror |
| Sagano bamboo infiltration level | Greybox scene loaded from `data/levels/sagano-bamboo.json` |
| Castle courtyard infiltration level | Greybox scene loaded from `data/levels/castle-courtyard.json` |
| Loop: scout → craft scout-tonic → infiltrate → gather Night-Lotus → deliver | Deterministic headless sim + Godot bot |
| Cast: Ned, Neo, Kiko, Benkai (playable) and Orochi (antagonist) | Loaded from the shared asset library |
| Cross-progression from [Pallet Runner](https://github.com/bsommers/pallet-runner) | Unlock drops consumed into Shinobi save state |

## Problem it solves

The game started as a single exported HTML pitch that mixed two games, a cast and reusable art direction. Every agent session had to re-derive the characters and rules. This repo fixes that by being **contract-first**:

- Every data shape (cast, mission, recipe, look reference, unlock drop) has a JSON Schema in `contracts/`.
- Each schema is mirrored by a small pure-JS validator in `src/core/` (no AJV) and a GDScript companion in `game/scripts/`, kept in parity by tests.
- Characters and looks come from one shared, hash-locked asset library ([shinobi-rx-assets](https://github.com/bsommers/shinobi-rx-assets)), so both games draw the same cast.
- A single gate, `scripts/verify.sh`, proves the slice works: contract tests, a deterministic botplay, security tests and headless Godot tests.

## Non-goals (this build)

- Open-world scale. The MVP is one hub plus one or two levels.
- Implementing Pallet Runner. It is a sibling repo that shares only the asset library and the cross-progression contract, with no runtime dependency.
- Changing the license away from Apache-2.0 without updating the asset library to match.

## Threat model and security boundaries

The game runs offline. Its trust boundaries are files that come from outside this repo.

| Boundary | Untrusted input | Control | Test |
|---|---|---|---|
| Mission → level file | `levelId` inside a mission JSON | Must match `^[a-z][a-z0-9-]{0,63}$`; resolved only under `data/levels/` by `src/core/paths.js` / `SafePaths` (rejects absolute paths, drive letters, backslashes, NUL, `.`/`..`/empty segments; max 240 chars) | TC-07 |
| Pallet Runner unlock drops | Every file in the unlocks directory | Only `<key>.json` names whose key matches `^[a-z][a-z0-9._-]{0,63}$` and equals the record's `key`; at most 256 files and 16 KiB per file; `sourceGame` must be `pallet-runner`; invalid files are skipped, never fatal | `test/unit/unlock-reader.test.mjs`, `test_unlock_reader.gd` |
| Installed asset library | `assets/library/**` | `assets.lock.json` pins every file by SHA-256; `factory library verify` fails on drift; Godot `AssetGate` refuses to start (exit 2) when the lock or a required bible is missing | TC-06 |
| Cast / mission references | Character ids in missions | Unknown ids fail validation before a mission starts | TC-04 |
| Pages site Markdown | Docs rendered in the browser | DOMPurify sanitizes before DOM insertion; `?doc=` paths reject schemes, absolute paths and `..` | `site-src/smoke.mjs` |

Out of scope: multiplayer, accounts, telemetry and any runtime network access. The only networked code is in optional developer tools (`tools/fetch_assets.mjs`, `tools/fetch_textures.mjs`, `tools/install_godot.sh`), which download CC0 assets or the Godot editor.

## Related

- [architecture.md](architecture.md): how the pieces fit
- [running.md](running.md): install, run, flags, exit codes
- [../spec.md](../spec.md) and [../plan.md](../plan.md): the original spec and the contract-first plan (rendered on the site under `project/`)
