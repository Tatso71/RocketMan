#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
python3 "$ROOT/tools/check_asset_checkout.py"
if [ -n "${GODOT_BIN:-}" ]; then
    GODOT=$GODOT_BIN
elif command -v godot >/dev/null 2>&1; then
    GODOT=$(command -v godot)
elif command -v godot4 >/dev/null 2>&1; then
    GODOT=$(command -v godot4)
elif [ -x /Applications/Godot.app/Contents/MacOS/Godot ]; then
    GODOT=/Applications/Godot.app/Contents/MacOS/Godot
else
    echo "Godot non trovato. Imposta GODOT_BIN sul suo eseguibile." >&2
    exit 1
fi
exec "$GODOT" --path "$ROOT" "$@"
