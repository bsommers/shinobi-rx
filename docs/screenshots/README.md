# Slice screenshots

Evidence for Task 4 polish gate. Regenerate with:

```bash
tools/shot.sh scenes/mission.tscn docs/screenshots/sagano.png \
  --size 1280x720 --frames 45 --cam 0,8,18,0,-25
```

Requires GPU + Xvfb (`tools/shot.sh`). Scene-only harness: `game/tests/shot.tscn`.

## Playable MVP

- `title.png`: title screen (`game/scenes/title.tscn`).
- `play.png`: the playable Sagano mission (`scenes/mission.tscn`): HUD, guard sight cones, pickups, extraction beacon.

Both are 1024x576 frames captured from the exported Linux build (`tools/package_linux.sh`) during the playable-MVP check.
