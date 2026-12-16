#!/usr/bin/env bash
# Shinobi Rx verify gate (plan.md §9 / Task 1 smoke).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FACTORY="${FACTORY_BIN:-/home/bill/src/fun/game-factory/bin/factory}"
cd "$ROOT"

echo "== library.verify =="
"$FACTORY" library verify --project "$ROOT"

echo "== TC-06 assets.lock (node:test) =="
node --test test/integration/assets-lock.test.mjs

echo "== godot headless tests =="
tools/run_tests.sh

echo "VERIFY OK"
