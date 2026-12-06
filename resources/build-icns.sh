#!/bin/bash
# build-icns.sh — build resources/electrs.icns from resources/electrs.png
# Requires macOS (sips + iconutil). Expects a square PNG; 1024x1024 ideal.
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
SRC="$DIR/electrs.png"
OUT="$DIR/electrs.icns"
[ -f "$SRC" ] || { echo "put the logo PNG at $SRC first" >&2; exit 1; }
IX="$DIR/electrs.iconset"
rm -rf "$IX"; mkdir -p "$IX"
for s in 16 32 128 256 512; do
  sips -z $s $s "$SRC" --out "$IX/icon_${s}x${s}.png" >/dev/null
  d=$((s*2)); sips -z $d $d "$SRC" --out "$IX/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$IX" -o "$OUT"
rm -rf "$IX"
echo "built $OUT"
echo "Attach: cp $OUT '<bundle>/Contents/Resources/electrs.icns' + CFBundleIconFile=electrs"
