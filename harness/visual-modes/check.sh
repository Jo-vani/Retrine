#!/bin/bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
src="$here/../../tweak/Sources"
out=$(mktemp -d "${TMPDIR:-/tmp}/retrine-modes.XXXXXX")
trap 'rm -rf "$out"' EXIT
sdk=$(xcrun --sdk macosx --show-sdk-path)
sed -n '/^SGRPlayerBackgroundKind SGRPlayerBackground(void)/,/^void SGRPlayerRefreshControlsBlur(void)/{ /^void SGRPlayerRefreshControlsBlur(void)/!p; }' \
    "$src/Redesigned/Player/PlayerField.x" > "$out/player.inc"
sed -n '/^static BOOL lastOptimized;/,/^}/p' "$src/App/ModSettings.x" > "$out/power.inc"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$src/Native/Appearance/PageWash.x" > "$out/native.m"
xcrun clang -target "$(uname -m)-apple-ios17.0-macabi" -isysroot "$sdk" -fobjc-arc \
    -iframework "$sdk/System/iOSSupport/System/Library/Frameworks" -I"$src" -I"$out" \
    "$here/check.m" "$out/native.m" "$src/Core/SGViewTree.m" \
    "$src/Core/SGPageWash.m" "$src/Core/SGAccentWash.m" "$src/Redesigned/Kit/SGRModeCover.m" \
    -framework UIKit -framework Foundation -framework CoreGraphics -framework QuartzCore -Wl,-dead_strip -o "$out/visual-modes"
export CFFIXED_USER_HOME="$out"
export MODES_BUNDLE="$src/../layout/Library/Application Support/Retrine.bundle"
"$out/visual-modes"
MODE_INDEX=4 "$out/visual-modes"
MODE_INDEX=4 NATIVE=1 "$out/visual-modes"
