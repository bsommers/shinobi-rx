<!-- Generated from ../../research.md by site-src/sync.mjs. Edit the original, then run: node site-src/sync.mjs -->
# Research: Shinobi Rx runtime

## Options tried / available locally

| Option | Evidence | Fit |
|---|---|---|
| game-factory Godot `mystery-action-3d` / action3d | [game-factory](https://github.com/bsommers/game-factory), [baby-lewis](https://github.com/bsommers/baby-lewis) | Strong for 3D third-person + investigation patterns; adapt stealth |
| game-factory web 3D libs (`locomotion3d`, `combat3d`, `level3d`) | factory-core | Good if web-first; more DIY for stealth AI |
| arthurian stud open-world | arthurian (local sibling) | Stud/block aesthetic; wrong art direction |
| clubpharmacy / pharma3D | same universe | Lore/brand reuse; not stealth ninja |

## Decision (LOCKED — Task 1)

**Godot 4 via game-factory `--genre mystery-action-3d`.**

- Engine: Godot 4.7 (project-local via `tools/install_godot.sh`, or `GODOT_BIN`)
- Layout: Godot project under `game/` (godot-action3d base + mystery-action-3d overlay)
- Style seed: `victorian-gaslight` from the genre (replace with Mam's Club look packs in later tasks)
- Why not web Three.js: third-person camera, headless tests, and factory godot-runtime/parity tooling are ready now; web 3D would reinvent locomotion/camera/level load for stealth

Revisit only if GPU screenshot CI on om1 must ship before Godot shot tooling is usable — web path still has stronger existing shot tooling for Canvas/WebGL.

## Looks vs styles

- Factory **styles** = render/theme presets (`styles.apply`)
- Library **look** = reusable outfit/art-style packs (`type: look`) — new in factory schemas; first consumer is bsommers/shinobi-rx-assets
