#!/bin/zsh
set -u

if [ $# -lt 2 ]; then
    echo "usage: Scripts/snapshot.sh <out folder> <name> [ENV=VALUE ...]" >&2
    echo "example: Scripts/snapshot.sh /path/outside/the/repository git DEVHUB_TAB=git DEVHUB_PANEL_SIZE=640x820" >&2
    echo "takes the Debug build of DEVHUB_DERIVED_DATA (default DerivedData) on the mock ports" >&2
    exit 2
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DERIVED="${DEVHUB_DERIVED_DATA:-$ROOT/DerivedData}"
BIN="$DERIVED/Build/Products/Debug/DevHub.app/Contents/MacOS/DevHub"
OUT="$1"
NAME="$2"
shift 2

if [ ! -x "$BIN" ]; then
    echo "snapshot: no Debug build at $BIN; run Scripts/build.sh first" >&2
    exit 1
fi

mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
PNG="$OUT/$NAME.png"
rm -f "$PNG"
pkill -f "^$BIN" 2>/dev/null

(
    export DEVHUB_PORTS=mock DEVHUB_OPEN_PANEL=1 DEVHUB_SNAPSHOT="$PNG" DEVHUB_SNAPSHOT_DELAY=3
    for pair in "$@"; do
        export "$pair"
    done
    exec "$BIN"
) >/dev/null 2>&1 &

for _ in {1..160}; do
    [ -f "$PNG" ] && break
    sleep 0.25
done
sleep 0.3
pkill -f "^$BIN" 2>/dev/null
for _ in {1..20}; do
    pgrep -f "^$BIN" >/dev/null || break
    sleep 0.25
done

if [ -f "$PNG" ]; then
    echo "$PNG"
else
    echo "snapshot: no picture for $NAME" >&2
    exit 1
fi
