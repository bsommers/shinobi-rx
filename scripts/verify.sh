#!/usr/bin/env bash
# Shinobi Rx verify gate (plan.md §9).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FACTORY="${FACTORY_BIN:-/home/bill/src/fun/game-factory/bin/factory}"
cd "$ROOT"

echo "== library.install models (git-ignored .glb) =="
tools/install_models.sh

echo "== library.verify =="
"$FACTORY" library verify --project "$ROOT"

echo "== cast validate (TC-01) =="
node tools/validate-cast.mjs

echo "== unit contracts (TC-01 / TC-03 / TC-04 / look-ref / unlock consume) =="
node --test test/unit/*.test.mjs

echo "== system Sagano (TC-02) =="
node --test test/system/*.test.mjs

echo "== integration botplay seed (TC-05) + assets.lock (TC-06) =="
node --test test/integration/*.test.mjs

echo "== security paths (TC-07) =="
node --test test/security/*.test.mjs

echo "== botplay-sagano CLI =="
node tools/botplay-sagano.mjs --seed 1 --cast neo >/dev/null

echo "== consume-unlocks CLI (Task 5, fixture dir) =="
node tools/consume-unlocks.mjs --dir test/fixtures/unlocks \
  | grep -q '"applied":\["high-bay-bulk-aisle.cleared.neo"\]'

echo "== godot headless tests =="
tools/run_tests.sh

echo "VERIFY OK"
