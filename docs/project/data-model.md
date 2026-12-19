<!-- Generated from ../../data-model.md by site-src/sync.mjs. Edit the original, then run: node site-src/sync.mjs -->
# Data model: Shinobi Rx

## Entities

```
LibraryAsset (external)     CastMember                 Mission
 id, type, tags      ←──    id, libraryAssetId         id, levelId
 look? / bible?             role, loadout[]            objectives[]
                            lookIds[]                  rewards[]

Recipe                      InventoryState             CrossUnlock
 id, inputs[], output       memberId, items[]          sourceGame, key, payload
```

## Relationships

- `CastMember.libraryAssetId` → shinobi-rx-assets character id
- `CastMember.lookIds` → look assets (uniform + optional art-style for generation)
- `Mission.objectives` reference item ids produced by `Recipe`
- `CrossUnlock` written by Pallet Runner; consumed here for skins/slots

## Persistence

- Authored: `data/cast.json`, `data/missions/*.json`, `data/recipes/*.json`
- Runtime: save slot with inventory + unlock keys — `{ inventory, unlocks, slots }` built by `src/core/unlock-reader.js` (Task 5)
- Lock: `assets.lock.json` (sha256) from library install
