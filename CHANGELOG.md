# Changelog

All notable changes to Mam's Club: Shinobi Rx are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Changed
- Castle courtyard is easier after play-testing ("almost no place to move without getting caught"). Guards see 7 m in a 60° fan (was 9 m, 80°) and need 1.2 s of sight to raise the alarm (was 0.8 s). The yard guard patrols 2 m farther north (z 2, x −7 to 7), so the garden orchid is outside its fan from every point of the patrol. Lantern lights glow less in the fog (volumetric energy 0.6, was 2.0), so they no longer look like searchlights. Guard spawns can set `sightRange`, `sightFov` and `alertFill`; Sagano keeps the defaults.

### Added
- Camera zoom: mouse wheel, `=`/`-` (or keypad +/-) and D-pad up/down move the follow camera between 2 m and 16 m (default 4.5 m), eased over about a tenth of a second. Zoom out for a tactical view of the guards' sight cones. Rules in `scripts/mission/camera_zoom.gd`; `mission_scene.gd` writes the distance into the factory-shared camera rig without editing it.
- Neo is a real rigged 3D model instead of a capsule: generated with Meshy from `assets/library/shinobi.neo.reference/reference.png` (smart topology, 12k vertices, 2K texture), auto-rigged, with idle, walk and run clips (library asset `model.shinobi-neo`). `scripts/characters/character_model.gd` merges the clips and picks one from the locomotion state (sprint plays run faster).
- Guards are armored samurai instead of red capsules: a Meshy model from `assets/library/look.shogun-samurai-armor/preview.png` (smart topology, 2K texture), auto-rigged, with idle and walk clips (library asset `model.samurai-guard`, `scenes/characters/samurai.tscn`). A patrolling guard plays walk (scaled to its speed) and a stopped or frozen guard plays idle; the sight cone is unchanged. If the model is missing, `guard.gd` falls back to the capsule.
- Level props are Meshy models instead of coloured boxes: bamboo clumps, stone lanterns, storehouses and the keep (library assets `model.prop-*`). `scripts/props/prop_fit.gd` stretches each model to its greybox piece and hides the box; collision is still the box, so cover and sight lines are unchanged. Night-Lotus and Moon-Orchid pickups and the alembic are models too, and the flower pickups keep a soft glow light. Missing models fall back to the greybox.
- Lighting pass: each level has a look/v1 file (`game/data/look/sagano-bamboo.json`, `castle-courtyard.json`) with colours from the asset library looks (ink, crimson, brocade purple, gold, Mam's blue). `mission_scene.gd` applies it through `look_apply.gd` (colour ambient, light volumetric fog, glow, AgX tonemap, SSAO) plus the sky, depth fog and moonlight, and puts a warm gold light in every stone lantern. Sagano is a purple dusk and the castle is a moonlit night.

- The Meshy models live in the shared asset library (`shinobi-rx-assets`, new `model` asset type) and are installed into `game/assets/library/` and pinned in `assets.lock.json`. The `.glb` files are git-ignored here; `tools/install_models.sh` (run by `scripts/verify.sh`) installs them from `../assets-library` (or `ASSETS_LIBRARY`).

### Changed
- Per-level sky and fog moved from the hardcoded `LEVEL_ENV` table in `mission_scene.gd` into the level look files.

## [v0.3.0] - 2026-12-20

Two missions: Sagano and the new Castle Kurogane courtyard, chosen from the title screen.

### Added
- Second mission, **Courtyard of Castle Kurogane** (`data/missions/castle.json`, level `castle-courtyard`): a walled courtyard with a keep, two storehouses, stone lanterns and three patrolling guards. Craft a Shade Draught (new recipe `shade-draught`: spirit-water + iron-moss), steal 4 Moon-Orchid, reach the north-east extraction point. Night sky and fog of its own.
- Title screen lists every mission with its own Play button and summary; `-- --autostart --mission=<id>` jumps straight into one.
- Mission contract field `recipeId` (optional, safe id) naming the recipe crafted at the alembic.

### Changed
- One mission scene for every mission: `scenes/sagano.tscn` / `sagano_scene.gd` are now `scenes/mission.tscn` / `mission_scene.gd`, which read the mission, recipe and level from data instead of hardcoding Sagano. `MissionState` takes the reagent and goal from the mission's gather objective (`lotus_goal` is now `reagent_goal`).
- The ready line is now `MISSION_READY id=<id> ...` (was `SAGANO_READY`); `tools/smoke_linux.sh` boots both missions from the package.
- The fall banner reads "YOU FELL" in every mission.

## [v0.2.0] - 2026-12-20

The first playable release: a keyboard-and-mouse Sagano mission from the title screen to extraction, packaged for Linux testers.

### Added
- Title screen (`game/scenes/title.tscn`) as the new main scene; `-- --autostart` skips it.
- Playable Sagano mission (`sagano.tscn`): pickups and the alembic (E crafts), two guards with sight cones, line-of-sight occlusion and an alert meter, sky and fog, and an extraction beacon. R restarts the mission.
- Pure mission rules in `mission_state.gd` (gather fiber, craft Scout Tonic, collect three Night-Lotus, then deliver; the run fails if you are caught or fall) and guard vision in `guard_vision.gd`.
- HUD showing objectives and alert state.
- Pallet Runner unlocks shown on the title screen and in the mission HUD; `mission_state` applies unlock state and bonus slots. Unlock lookup order: `--unlocks-dir`, `SHINOBI_UNLOCKS_DIR`, `unlocks/` next to the binary, `../pallet-runner/out/unlocks`.
- Esc pause menu: resume, restart, return to title, quit.
- Linux tester package: `tools/package_linux.sh` builds `dist/shinobi-rx-<version>-linux-x86_64.tar.gz` (binary, `run.sh`, asset lock, locked library, `TESTING.md`); `tools/smoke_linux.sh` unpacks it and runs the mission headless.
- `docs/TESTING.md` playtest guide; the Pages site gains playable screenshots and a tester packaging recipe.

### Changed
- `AssetGate` resolves the asset root next to the executable in exported builds; the export includes `data/*.json`.
- `smoke_linux.sh` runs with isolated `XDG_DATA_HOME`/`XDG_CONFIG_HOME`.

## [v0.1.0] - 2026-12-19

First tagged release: the contract-first MVP vertical slice. Pre-1.0, so the slice is verified headless but not yet a player-driven loop.

### Added
- Godot 4.7 project scaffolded from game-factory `mystery-action-3d`, wired to the hash-locked [shinobi-rx-assets](https://github.com/bsommers/shinobi-rx-assets) library (`assets.lock.json`); `AssetGate` refuses to start when the lock or a required bible is missing (TC-06).
- Contracts in `contracts/` for cast, mission, recipe, look-ref and cross-progression, mirrored by zero-dependency validators in `src/core/` and GDScript loaders (TC-01, TC-04).
- Sagano loop: Wholesome Fort hub, alembic crafting of scout-tonic (empty inputs rejected, TC-03), greybox Sagano bamboo level, and a deterministic headless botplay (`tools/botplay-sagano.mjs`; TC-02, byte-identical per seed TC-05).
- Safe path rules for mission level ids in Node and Godot (TC-07).
- Cross-progression: consumes Pallet Runner unlock drops into `{ inventory, unlocks, slots }` with per-key idempotent grants and strict file limits (`tools/consume-unlocks.mjs`, `UnlockReader`).
- Single verify gate `scripts/verify.sh`: asset lock, Node unit/system/integration/security tiers, CLI smokes, headless Godot tests.
- Brand kit generated by `tools/brand.mjs`: hero banner, square emblem (also the Godot project icon) and six subsystem badges.
- GitHub Pages site in `docs/` with gallery, cast, searchable explorer and an in-page GitHub-fidelity Markdown viewer (built from `site-src/`, no runtime CDN), guarded by `test/integration/pages-site.test.mjs` and a headless smoke test.
- Documentation suite: purpose, architecture, running, how-to, subsystem deep dives, and ASCII/Mermaid/draw.io diagrams (`tools/diagrams.mjs`).

### Security
- Untrusted unlock drops are limited to safe `<key>.json` names, 256 files and 16 KiB each; invalid files are skipped, never fatal.
- Site dependencies pinned to patched versions (`npm audit`: 0 vulnerabilities); Markdown is sanitized with DOMPurify before insertion.

[v0.1.0]: https://github.com/bsommers/shinobi-rx/releases/tag/v0.1.0
[v0.2.0]: https://github.com/bsommers/shinobi-rx/releases/tag/v0.2.0
[v0.3.0]: https://github.com/bsommers/shinobi-rx/releases/tag/v0.3.0
