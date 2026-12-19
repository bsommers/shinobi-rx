#!/bin/sh
# usage: tools/package_linux.sh [--debug]
# Exports the Linux build (tools/build.sh linux) and packs a tester tarball:
#   dist/shinobi-rx-<version>-linux-x86_64.tar.gz
#     shinobi-rx-<version>-linux-x86_64/{shinobi-rx.x86_64, run.sh, TESTING.md, assets.lock.json, assets/library/<locked assets>}
# The game's AssetGate (TC-06) looks for assets.lock.json and the locked library next to the executable.
# Verify with: tools/smoke_linux.sh
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(git -C "$ROOT" describe --tags --always --dirty 2>/dev/null || echo dev)"
NAME="shinobi-rx-$VERSION-linux-x86_64"
"$ROOT/tools/build.sh" linux ${1:-}
STAGE="$ROOT/dist/$NAME"
rm -rf "$STAGE"
mkdir -p "$STAGE/assets/library"
cp "$ROOT/build/linux/shinobi-rx.x86_64" "$STAGE/"
cp "$ROOT/assets.lock.json" "$STAGE/"
cp -r "$ROOT/assets/library/shinobi.neo.reference" "$STAGE/assets/library/"
cp "$ROOT/docs/TESTING.md" "$STAGE/"
cat > "$STAGE/run.sh" <<'EOF'
#!/bin/sh
# Launch Shinobi Rx from this folder (the game checks assets.lock.json next to the binary).
cd "$(dirname "$0")" && exec ./shinobi-rx.x86_64 "$@"
EOF
chmod +x "$STAGE/run.sh" "$STAGE/shinobi-rx.x86_64"
rm -f "$ROOT/dist/$NAME.tar.gz"
tar -czf "$ROOT/dist/$NAME.tar.gz" -C "$ROOT/dist" "$NAME"
echo "PACKAGE_OK dist/$NAME.tar.gz $(du -h "$ROOT/dist/$NAME.tar.gz" | cut -f1)"
