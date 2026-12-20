#!/bin/sh
# Install the git-ignored Meshy models (model.* assets) from the shared asset library into game/assets/library/,
# verifying sha256 on copy and updating assets.lock.json. A partial install (asset.json but no .glb) is overwritten
# from the library (--yes): the library is the source of truth for these files.
# usage: tools/install_models.sh   (ASSETS_LIBRARY=<path to shinobi-rx-assets checkout>, default ../assets-library)
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FACTORY="${FACTORY_BIN:-/home/bill/src/fun/game-factory/bin/factory}"
LIB="${ASSETS_LIBRARY:-$ROOT/../assets-library}"
IDS="$(node -e 'const l=require(process.argv[1]);console.log(l.assets.filter(a=>a.id.startsWith("model.")).map(a=>a.id).join(","))' "$ROOT/assets.lock.json")"
[ -n "$IDS" ] || exit 0
if [ ! -d "$LIB/assets" ]; then
  echo "install_models: asset library not found at $LIB (set ASSETS_LIBRARY)" >&2
  exit 1
fi
"$FACTORY" library install --project "$ROOT" --library "$LIB" --source local:../assets-library --dest game/assets/library --assets "$IDS" --yes >"${TMPDIR:-/tmp}/install_models.log" 2>&1 || { cat "${TMPDIR:-/tmp}/install_models.log" >&2; exit 1; }
echo "install_models: $IDS"
