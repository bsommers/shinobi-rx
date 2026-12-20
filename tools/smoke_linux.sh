#!/bin/sh
# usage: tools/smoke_linux.sh [tarball]   Unpacks the SHIPPED tarball into a fresh temp dir and runs it headless
# (600 frames). Tests the package, not build/. Fails on non-zero exit or any script/load error. No window is shown.
# Runs twice: title screen as shipped, then `-- --autostart` straight into the Sagano mission (must print SAGANO_READY).
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TB="${1:-$(ls -t "$ROOT"/dist/*linux-x86_64.tar.gz | head -1)}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
tar -xzf "$TB" -C "$T"
BIN="$(find "$T" -maxdepth 2 -name '*.x86_64' | head -1)"
[ -n "$BIN" ] || { echo "no .x86_64 in $TB" >&2; exit 1; }
cd "$(dirname "$BIN")"
mkdir -p "$T/xdg"
set +e
timeout 120 env XDG_DATA_HOME="$T/xdg" XDG_CONFIG_HOME="$T/xdg" "$BIN" --headless --quit-after 600 > "$T/run.log" 2>&1; RC=$?
timeout 120 env XDG_DATA_HOME="$T/xdg" XDG_CONFIG_HOME="$T/xdg" "$BIN" --headless --quit-after 600 -- --autostart > "$T/mission.log" 2>&1; RC2=$?
set -e
ERRS="$(cat "$T/run.log" "$T/mission.log" | grep -ciE 'SCRIPT ERROR|Parse Error|Failed loading|Cannot open|ERROR:' || true)"
READY="$(grep -c '^SAGANO_READY pickups=4 guards=2 goal=3' "$T/mission.log" || true)"
echo "SMOKE_LINUX exit=$RC mission_exit=$RC2 mission_ready=$READY script_errors=$ERRS pkg=$(basename "$TB")"
[ "$ERRS" = 0 ] || cat "$T/run.log" "$T/mission.log" | grep -iE 'SCRIPT ERROR|Parse Error|Failed loading|Cannot open|ERROR:' | head -10
[ "$RC" = 0 ] && [ "$RC2" = 0 ] && [ "$READY" = 1 ] && [ "$ERRS" = 0 ]
