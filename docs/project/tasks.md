<!-- Generated from ../../tasks.md by site-src/sync.mjs. Edit the original, then run: node site-src/sync.mjs -->
# Tasks: Shinobi Rx

Dependency order mirrors `plan.md` §7.

1. **Scaffold + library install** — depends on: none (research decision locked)
2. **Cast + look contracts** — depends on: 1
3. **Hub synthesis + Sagano mission** — depends on: 2
4. **Verify gate + screenshots** — depends on: 3
5. **Consume Pallet Runner unlocks** — depends on: 4 (TC-07 safe path rules) and Pallet Runner Task 3 (writer)

Checklist copies live in `plan.md` task bodies. Do not start Task 3 until cast loader rejects unknown ids (TC-04).
