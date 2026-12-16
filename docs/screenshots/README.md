# Slice screenshots

Evidence for Task 4 polish gate. Regenerate with:

```bash
tools/shot.sh scenes/sagano.tscn docs/screenshots/sagano.png \
  --size 1280x720 --frames 45 --cam 0,8,18,0,-25
```

Requires GPU + Xvfb (`tools/shot.sh`). Scene-only harness: `game/tests/shot.tscn`.
