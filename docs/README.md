# Shinobi Rx docs

This folder is also the root of the GitHub Pages site: **[bsommers.github.io/shinobi-rx](https://bsommers.github.io/shinobi-rx/)** (`index.html`). Every document below renders in-page on the site.

## Start here

| Doc | Read it to |
|---|---|
| [purpose.md](purpose.md) | Understand what the game is, why it is contract-first, and its threat model |
| [architecture.md](architecture.md) | See the three layers (contracts, Node core, Godot), module map, flows and storage |
| [running.md](running.md) | Install, verify, play; CLI flags, environment variables, exit codes |
| [how-to.md](how-to.md) | Add missions and recipes, replay seeds, consume unlocks, debug, troubleshoot |

## Subsystems

| Doc | Covers |
|---|---|
| [subsystems/mission-loop.md](subsystems/mission-loop.md) | `runSaganoLoop` phases, output contract, TC-02 / TC-05 |
| [subsystems/cross-progression.md](subsystems/cross-progression.md) | Pallet Runner unlock drops: record rules, apply rules, reader limits |
| [subsystems/assets-and-safety.md](subsystems/assets-and-safety.md) | Asset library and lock, `AssetGate` (TC-06), safe paths (TC-07) |

## Diagrams

[diagrams/](diagrams/README.md): ASCII schematic, Mermaid (architecture, sequence, state, verify gate) and draw.io sources, with rendered SVGs.

## Project records

| Doc | Role |
|---|---|
| [GENRE.md](GENRE.md) | mystery-action-3d scaffold notes |
| [PLAYBOOK.md](PLAYBOOK.md) | Rules for running an agent swarm |
| [LEARNINGS.md](LEARNINGS.md) | Running log of gotchas and fixes |
| [screenshots/](screenshots/README.md) | Slice screenshot evidence |
| [project/](project/README.md) | Generated mirrors of the root docs (spec, plan, data model…) for the site viewer |

## Generated files

Do not hand-edit these; they are rebuilt from the repo:

- `project/*.md`, `assets/catalog.json`, `assets/cast/*.jpg`: `node site-src/sync.mjs`
- `assets/js/`, `assets/css/{katex.min.css,hljs.css,github-markdown-dark.css,fonts/}`: `cd site-src && npm run build`
- `assets/logo.*`, `assets/icon.svg`, `assets/icons/`: `node tools/brand.mjs`
- `diagrams/*.drawio`, `diagrams/*.svg`: `node tools/diagrams.mjs`

`test/integration/pages-site.test.mjs` fails when generated site files drift or a link in `index.html` breaks. `cd site-src && npm run smoke` checks the in-page Markdown viewer in headless Chromium.
