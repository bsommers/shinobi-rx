# Testing Shinobi Rx (playable MVP)

Two missions, each playable start to finish: **Bamboo Sea of Sagano** and **Courtyard of Castle Kurogane**.
Pick one from the title screen. Greybox art: the ninja is a white capsule, guards are red capsules with a
ground-level sight cone.

## Launch

From a release tarball (Linux x86_64):

```bash
tar -xzf shinobi-rx-*-linux-x86_64.tar.gz
cd shinobi-rx-*-linux-x86_64
./run.sh
```

Keep the folder together: the game refuses to start if `assets.lock.json` or `assets/library/` is missing.

From source: `tools/package_linux.sh` builds the tarball into `dist/`; or run in place with
`tools/godot.sh --path game`.

## Controls

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move | WASD / arrows | Left stick |
| Look | Mouse (click the window to capture it) | Right stick |
| Jump / sprint / dodge | Space / Shift / Ctrl or C | A / L3 / B |
| Zoom camera in / out | Mouse wheel, or = / - | D-pad up / down |
| Interact (alembic) | E | X |
| Restart mission | R | Start |
| Pause / menu | Esc | Back |

## Cross-progression (Pallet Runner unlocks)

On launch, the title screen and each mission check for Pallet Runner unlock drop files (`<key>.json`) in this order:

1. `--unlocks-dir=<path>` or `--unlocks-dir <path>` after `--` (e.g. `./run.sh -- --unlocks-dir=/path/to/unlocks`)
2. `SHINOBI_UNLOCKS_DIR` environment variable
3. `unlocks/` next to the game binary / repo root
4. Sibling checkout `../pallet-runner/out/unlocks`

Valid unlocks appear on the title screen and in the top-right corner of the mission HUD; potion grants add to the starting pack and slot unlocks increment bonus slots.

## Mission 1: Bamboo Sea of Sagano

1. Pick up the **bamboo fiber** (green bar, ahead and to the right of the start).
2. Walk to the **alembic** (copper still, ahead and to the left) and press **E** to craft a Scout Tonic.
3. Collect **3 Night-Lotus** (pink orbs): one on the raised bank, one far west, one far east.
4. Reach the **extraction point** at the far north end.

Two guards patrol: one crosses the middle of the grove, one walks the line in front of extraction.
If a guard's cone touches you, the red **alert bar** at the top fills; when it is full you are spotted.
Tall bamboo clumps block line of sight. Falling off the world also ends the run. Press **R** to retry.

## Mission 2: Courtyard of Castle Kurogane

A night raid on a walled castle courtyard: more guards and longer sight lines than Sagano.

1. Pick up the **iron moss** (dark green bar) by the south-west wall.
2. Walk to the **alembic** (south-east of the start) and press **E** to craft a Shade Draught.
3. Collect **4 Moon-Orchid** (pale blue orbs): one on the garden bed in the middle, one behind the west
   storehouse, one in the south-east corner, one behind the keep to the north-west.
4. Reach the **extraction point** in the north-east corner.

Three guards patrol: one crosses the yard between the stone lanterns and the garden, one walks behind the keep, one walks the
east side. The keep, the storehouses and the stone lanterns block line of sight.

To jump straight in from a terminal: `./run.sh -- --autostart --mission=castle`.

## What to test and report

- Can you finish each mission? How many tries, how long? Which mission felt fairer?
- Did a guard spot you when you thought you were hidden (or miss you in plain sight)?
- Any place you got stuck, fell through, or could leave the play area?
- Is the objective text always clear about what to do next?
- Camera: did it clip through bamboo or castle walls, or feel wrong?
- Any crash, freeze, or error text in the terminal (run `./run.sh` from a terminal to see it).

Report with: what you did, what you expected, what happened, and the version in the tarball name.
