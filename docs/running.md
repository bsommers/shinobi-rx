# Running Shinobi Rx

## Prerequisites

| Requirement | Why | Check |
|---|---|---|
| Linux x86_64 | `tools/install_godot.sh` fetches the Linux editor; screenshot and bench tools use Xvfb | `uname -m` |
| Node.js ≥ 20 (ESM, `node --test`) | Core logic, tests, CLIs | `node -v` |
| Godot 4.7 | Game runtime and headless tests | `tools/install_godot.sh` installs it into `.tools/godot/` |
| game-factory `factory` CLI (sibling repo that scaffolded this project) | `library install` / `library verify` for the asset lock (first step of `verify.sh`) | `$FACTORY_BIN library --help` |
| Xvfb + GPU (optional) | `tools/shot.sh`, `tools/bench.sh`, `tools/qa.sh` | `which Xvfb` |
| Inkscape (optional) | PNG export in `tools/brand.mjs` | `inkscape --version` |

No accounts, API keys or network services are needed to build, test or play.

## Install

```bash
git clone https://github.com/bsommers/shinobi-rx
cd shinobi-rx
tools/install_godot.sh            # once: Godot 4.7.2 into .tools/godot/ (pass a version to override)
factory library install --all     # only if assets/library/ is missing; assets.lock.json pins versions
```

The asset library is committed under `assets/library/`, so a fresh clone usually needs only Godot.

## Verify

```bash
scripts/verify.sh
```

Runs, in order, and stops at the first failure:

1. `factory library verify`: installed assets match `assets.lock.json`
2. `node tools/validate-cast.mjs` (TC-01)
3. `node --test test/unit/*.test.mjs` (TC-01, TC-03, TC-04, look-ref, cross-progression, unlock reader)
4. `node --test test/system/*.test.mjs` (TC-02)
5. `node --test test/integration/*.test.mjs` (TC-05, TC-06, unlock consume, Pages site sync)
6. `node --test test/security/*.test.mjs` (TC-07, unlock drop paths)
7. Botplay CLI smoke, then consume-unlocks CLI against `test/fixtures/unlocks`
8. `tools/run_tests.sh`: headless Godot tests

Ends with `VERIFY OK`. `npm test` runs steps 3–6 only.

## Play

```bash
tools/godot.sh --path game                       # run: title screen → pick a mission
tools/godot.sh --path game res://scenes/mission.tscn   # run the Sagano mission directly
tools/godot.sh --path game -- --autostart --mission=castle  # skip the title, play the castle mission
tools/godot.sh --path game -- --autostart        # skip the title screen
tools/package_linux.sh                           # dist/shinobi-rx-<version>-linux-x86_64.tar.gz
tools/smoke_linux.sh                             # unpack the tarball, run title + both missions headless
```

Controls and the playtest checklist: [TESTING.md](TESTING.md).

## CLI reference

| Command | Flags | Output | Exit codes |
|---|---|---|---|
| `node tools/botplay-sagano.mjs` | `--seed N` (default 1), `--cast <id>` (default `neo`) | One JSON summary line: `status`, `seed`, `castId`, `missionId`, `nightLotus`, `lotusGoal`, `inventory`, `log`, `errors` | 0 = `cleared`, 1 = `failed`/`rejected` |
| `node tools/consume-unlocks.mjs` | `--dir PATH` (default `../pallet-runner/out/unlocks`), `-h/--help` | One JSON line: `{ applied, skipped, state }` | 0; invalid files appear in `skipped` |
| `node tools/validate-cast.mjs` | `--library PATH` (default `assets/library`) | Errors on stderr | 0 = valid, 1 = schema or library failure |
| `tools/run_tests.sh` | `[filter]` substring of file or method | `PASS`/`FAIL` lines, `RESULT n passed, m failed` | Non-zero on any failure or `SCRIPT ERROR` |
| `tools/godot.sh` | Any Godot args | Godot | Godot's; 1 if no binary |
| `tools/install_godot.sh` | `[version]` (default 4.7.2) | `.tools/godot/` | Non-zero on download failure |
| `tools/shot.sh` | `<scene.tscn\|level-id> <out.png> [--cam x,y,z,yaw,pitch] [--size WxH] [--frames N] [--fov deg] [--user-arg --k=v]` | One rendered GPU frame | Non-zero on render failure |
| `tools/qa.sh` | `[level\|all] [--limit=SECONDS] [--secrets] [--shots]` | Headless playthrough report | Non-zero on failed level |
| `tools/build.sh` | `linux\|windows\|macos\|all [--debug]` | Export artifacts (config in `tools/build.conf`) | Non-zero on export failure |
| `node tools/brand.mjs` | `--svg-only` | Logo, icon and badge SVG/PNGs | 0 |
| `node site-src/sync.mjs` | `--check` | Regenerates the Pages catalog and doc mirror | 1 with `--check` when stale |

The `npm` scripts in `package.json` wrap the common ones: `npm test`, `npm run botplay`, `npm run verify`.

## Environment variables

| Variable | Used by | Default |
|---|---|---|
| `GODOT_BIN` | `tools/godot.sh` and everything that calls it | First `.tools/godot/Godot_v*_linux.x86_64` |
| `FACTORY_BIN` | `scripts/verify.sh` | The maintainer's local game-factory checkout; **set this on any other machine** |
| `SHOT_GPU` | `tools/shot.sh` | `0` (Vulkan device index; without a GPU Godot falls back to llvmpipe) |

## Exit codes (game)

| Code | Meaning |
|---|---|
| 0 | Normal quit |
| 2 | `AssetGate` refused to start: `assets.lock.json` or a required library bible is missing |

## Related

- [how-to.md](how-to.md): recipes and troubleshooting
- [../quickstart.md](../quickstart.md): the original "see it work" walkthrough
