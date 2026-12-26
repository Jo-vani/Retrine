#!/bin/bash
# Portions adapted from SpyGdev/Clover, commit c259ed9d9b3ccd7a41011f5e074bc5ec5693838c (GPL-3.0).
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
SOURCE="$HERE/../../tweak/Sources/Shared/ShaderPort"
OUT="$(mktemp -d "${TMPDIR:-/tmp}/native-cards.XXXXXXXX")"
trap 'rm -f "$OUT/test" "$OUT/card-cues"; rmdir "$OUT"' EXIT

xcrun --sdk macosx clang -std=c11 -Wall -Werror "$HERE/card-cues.c" -o "$OUT/card-cues"
"$OUT/card-cues"

xcrun --sdk macosx clang -O2 -fobjc-arc -Wall -Werror -I"$SOURCE" -I"$HERE" \
    -framework Foundation -framework CoreGraphics -framework CoreText -framework ImageIO \
    "$HERE/native-cards.m" "$SOURCE/SGPortCardDrawing.m" "$SOURCE/SGPortEditions.m" -o "$OUT/test"
"$OUT/test" "$HERE/../../tweak/CloverShaders/LockScreen" "$HERE/fixtures/cards"
