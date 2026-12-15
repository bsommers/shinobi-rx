# Research: Shinobi Rx runtime

## Options tried / available locally

| Option | Evidence | Fit |
|---|---|---|
| game-factory Godot `mystery-action-3d` / action3d | [game-factory](https://github.com/bsommers/game-factory), [baby-lewis](https://github.com/bsommers/baby-lewis) | Strong for 3D third-person + investigation patterns; adapt stealth |
| game-factory web 3D libs (`locomotion3d`, `combat3d`, `level3d`) | factory-core | Good if web-first; more DIY for stealth AI |
| arthurian stud open-world | arthurian (local sibling) | Stud/block aesthetic; wrong art direction |
| clubpharmacy / pharma3D | same universe | Lore/brand reuse; not stealth ninja |

## Decision (provisional)

**Prefer Godot 4 action3d scaffold** from game-factory for third-person camera, levels, and headless tests — unless the first implementation sprint explicitly chooses web three.js for faster art iteration.

Lock before Task 1 implementation. Revisit if GPU screenshot CI on om1 is required immediately (web path has stronger existing shot tooling).

## Looks vs styles

- Factory **styles** = render/theme presets (`styles.apply`)
- Library **look** = reusable outfit/art-style packs (`type: look`) — new in factory schemas; first consumer is bsommers/shinobi-rx-assets
