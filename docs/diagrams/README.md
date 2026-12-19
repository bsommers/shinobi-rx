# Diagrams

Sources and rendered SVGs for the Shinobi Rx architecture. Regenerate the draw.io files and every SVG with:

```bash
node tools/diagrams.mjs              # needs mmdc (Mermaid CLI) and drawio on PATH to render; skips what is missing
node tools/diagrams.mjs --no-render  # rewrite the .drawio files only
```

Edit `.mmd` files directly. Edit the draw.io diagrams in `tools/diagrams.mjs` (node and edge lists), or open the `.drawio` file in [diagrams.net](https://app.diagrams.net/) and keep the generator in step.

| Diagram | Source | Rendered | Shows |
|---|---|---|---|
| System schematic | [ascii_architecture.txt](ascii_architecture.txt) | (text) | Every layer, the save-state fold and the Pages build in one view |
| Architecture (Mermaid) | [architecture.mmd](architecture.mmd) | [architecture.svg](architecture.svg) | Contracts mirrored into Node core and Godot, inputs, verify gate |
| Architecture (draw.io) | [architecture.drawio](architecture.drawio) | [architecture.drawio.svg](architecture.drawio.svg) | Same, with module-level boxes and the AssetGate exit path |
| Sagano loop | [sagano-loop-sequence.mmd](sagano-loop-sequence.mmd) | [sagano-loop-sequence.svg](sagano-loop-sequence.svg) | `runSaganoLoop` phases, RNG calls, reject/fail exits |
| Unlock reader states | [unlock-state.mmd](unlock-state.mmd) | [unlock-state.svg](unlock-state.svg) | How each drop file ends up skipped, recorded or granted |
| Cross-progression (draw.io) | [cross-progression.drawio](cross-progression.drawio) | [cross-progression.drawio.svg](cross-progression.drawio.svg) | Pallet Runner writer → reader → apply rules → save state |
| Verify gate | [verify-gate.mmd](verify-gate.mmd) | [verify-gate.svg](verify-gate.svg) | Order of `scripts/verify.sh` stages |

## Architecture

![Architecture (draw.io)](architecture.drawio.svg)

## Sagano loop

```mermaid
sequenceDiagram
  autonumber
  participant CLI as tools/botplay-sagano.mjs
  participant Sim as runSaganoLoop
  participant Mission as mission.js
  participant Recipe as recipe.js
  participant RNG as mulberry32(seed)
  CLI->>Sim: mission, cast, recipe, seed, castId
  Sim->>Mission: validateMission(mission, cast)
  alt invalid mission or unknown castId
    Sim-->>CLI: status "rejected" (exit 1)
  end
  Sim->>Recipe: craft(scout-tonic, inventory)
  Sim->>RNG: scoutEncounters, bonus
  Sim-->>CLI: status "cleared" (exit 0)
```

## Cross-progression

![Cross-progression (draw.io)](cross-progression.drawio.svg)
