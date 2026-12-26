#!/bin/bash
set -eu
cd "$(dirname "$0")"
src=../../tweak/Sources
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
sdk=$(xcrun --sdk macosx --show-sdk-path)
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$src/Redesigned/Search/SearchResultColor.x" > "$out/hooks.m"
xcrun clang -target "$(uname -m)-apple-ios17.0-macabi" -isysroot "$sdk" \
    -iframework "$sdk/System/iOSSupport/System/Library/Frameworks" -fobjc-arc \
    -I"$src" -I"$src/Redesigned/Search" "$out/hooks.m" result-color.m result-motion.m "$src/Core/SGViewTree.m" \
    "$src/Core/SGVisualMode.m" "$src/Redesigned/Kit/SGRModeCover.m" \
    -framework UIKit -framework Foundation -framework CoreGraphics -framework QuartzCore -Wl,-dead_strip -o "$out/check"
"$out/check"
