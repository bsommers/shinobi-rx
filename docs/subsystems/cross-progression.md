# Subsystem: cross-progression from Pallet Runner

Clearing a stage in [Pallet Runner](https://github.com/bsommers/pallet-runner) earns unlocks that Shinobi Rx consumes. The two games share no runtime code; the only seam is a directory of JSON files and the schema `contracts/cross-progression.schema.json`.

## Data flow

```
Pallet Runner                                   Shinobi Rx
tools/write-unlock.mjs ──► out/unlocks/<key>.json ──► loadUnlocks(dir) ──► applyUnlocks(state) ──► { inventory, unlocks, slots }
(last write wins)                                    (unlock-reader.js / unlock_reader.gd)
```

## Unlock record

```json
{
  "sourceGame": "pallet-runner",
  "key": "high-bay-bulk-aisle.cleared.neo",
  "kind": "cosmetic",
  "payload": { "stageId": "high-bay-bulk-aisle", "characterId": "neo", "score": 919, "seed": 1 },
  "earnedAt": "2026-01-01T00:00:00.000Z"
}
```

| Field | Rule |
|---|---|
| `sourceGame` | Must be `"pallet-runner"` |
| `key` | `^[a-z][a-z0-9._-]{0,63}$`, and must equal the file name without `.json` |
| `kind` | `potion`, `weapon-skin`, `inventory-slot` or `cosmetic` |
| `payload` | Optional object |
| `earnedAt` | Optional string, at most 40 characters |
| Other fields | Rejected (`unknown unlock field`) |

## Apply rules

State is `{ inventory: { itemId: count }, unlocks: { key: record }, slots: number }`, matching the save slot in `data-model.md`.

| `kind` | Effect |
|---|---|
| `cosmetic`, `weapon-skin` | Recorded in `unlocks[key]` only; never touches the craft inventory |
| `potion` | Recorded; if `payload` has `itemId` (`^[a-z][a-z0-9-]{0,63}$`) and integer `count` 1–99, that item is granted |
| `inventory-slot` | Recorded; `slots += 1` |

Grants are **once per key**. Re-applying a key refreshes the stored record but never grants items or slots again.

## Reader limits (untrusted input)

`loadUnlocks(dir, fs)` never throws:

- A missing directory yields an empty result.
- Only names ending in `.json` are considered; names that fail the key rule are reported as unsafe and never opened.
- At most 256 files are read; at most 16 KiB per file (checked by size before reading and by byte length after).
- Malformed JSON or invalid records go to `skipped[]` with their errors. One bad file never blocks the rest.
- Files are processed in sorted name order, so results are deterministic.

The fs access is injected (`unlock-reader-node.js` supplies `readdir`, `size`, `readFile`), so the core is testable without a disk.

## Running it

```bash
node tools/consume-unlocks.mjs --dir test/fixtures/unlocks
# {"applied":["high-bay-bulk-aisle.cleared.neo"],"skipped":[{"file":"bad-source.json","errors":["unlock.sourceGame must be \"pallet-runner\" (got \"other-game\")"]}],"state":{...}}
```

## Tests

| Test | Covers |
|---|---|
| `test/unit/cross-progression.test.mjs` | Record validation |
| `test/unit/unlock-reader.test.mjs` | Apply rules, idempotency, potion grants |
| `test/integration/unlock-consume.test.mjs` | CLI against fixtures |
| `test/security/unlock-paths.test.mjs` | Unsafe names, limits |
| `game/tests/test_unlock_reader.gd` | Godot parity |

State persistence (writing the merged state to a save file) is a planned follow-on; this slice keeps it in memory.
