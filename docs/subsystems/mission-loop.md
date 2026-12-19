# Subsystem: the Sagano mission loop

The MVP's core loop is implemented twice. `src/sim/sagano-loop.js` is the deterministic source of truth. `game/scripts/mission/sagano_bot.gd` is a Godot companion that only confirms the mission clears.

## Inputs

| Input | File | Validated by |
|---|---|---|
| Mission | `data/missions/sagano.json` | `validateMission(mission, cast)` (TC-04: unknown cast ids reject) |
| Cast roster | `data/cast.json` | `validateCast` (TC-01) |
| Hub recipe | `data/recipes/scout-tonic.json` | `validateRecipe` / `craft` (TC-03: empty inputs reject) |
| Seed, cast id | CLI `--seed`, `--cast` | `getCastMember` |

## Phases

```mermaid
sequenceDiagram
  autonumber
  participant CLI as botplay-sagano.mjs
  participant Sim as runSaganoLoop
  participant Mission as mission.js
  participant Recipe as recipe.js
  participant RNG as mulberry32(seed)
  CLI->>Sim: mission, cast, recipe, seed, castId
  Sim->>Mission: validateMission(mission, cast)
  alt invalid mission or unknown castId
    Sim-->>CLI: status "rejected", errors[]
  end
  Sim->>Sim: scout hub → inventory {spirit-water 1, bamboo-fiber 1}
  Sim->>Recipe: craft(scout-tonic, inventory)
  alt craft fails
    Sim-->>CLI: status "failed"
  end
  Sim->>RNG: scoutEncounters = floor(rng*3)  (flavor only)
  Sim->>RNG: bonus = floor(rng*2)
  Sim->>Sim: gather night-lotus = goal + bonus
  Sim->>Sim: deliver to wholesome-fort
  Sim-->>CLI: status "cleared" when nightLotus ≥ lotusGoal
```

| # | Phase | Effect |
|---|---|---|
| 1 | `scout` | Hub grants `spirit-water ×1`, scouting adds `bamboo-fiber ×1` |
| 2 | `synthesize` | `craft(scout-tonic)` consumes both, yields `scout-tonic ×1` |
| 3 | `infiltrate` | Enters `levelId`; `scoutEncounters` 0–2 from the RNG (never fails the MVP bot) |
| 4 | `gather` | `nightLotus = lotusGoal + (0 or 1)`; goal comes from the mission's gather objective (default 3) |
| 5 | `deliver` | Delivers to `wholesome-fort` |

## Output contract

One JSON line with keys in this fixed order: `status`, `seed`, `castId`, `missionId`, `nightLotus`, `lotusGoal`, `inventory` (keys sorted), `log`, `errors`.

```json
{"status":"cleared","seed":1,"castId":"neo","missionId":"sagano","nightLotus":3,"lotusGoal":3,"inventory":{"night-lotus":3,"scout-tonic":1},"log":[...],"errors":[]}
```

| `status` | Meaning | CLI exit |
|---|---|---|
| `cleared` | `nightLotus ≥ lotusGoal` | 0 |
| `failed` | Craft failed or goal not met | 1 |
| `rejected` | Mission invalid or unknown cast id | 1 |

## Guarantees and tests

| Guarantee | Test |
|---|---|
| Sagano clears under the bot with `nightLotus ≥ 3` | TC-02 `test/system/sagano-mission.test.mjs` |
| Same seed → byte-identical JSON | TC-05 `test/integration/botplay-seed.test.mjs` |
| Empty recipe inputs never craft | TC-03 `test/unit/recipe.test.mjs`, `test_craft_station.gd` |
| Godot bot clears too | `game/tests/test_sagano_bot.gd` |
