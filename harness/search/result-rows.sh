#!/bin/bash
# The results page's rows (result-rows.m, Redesigned/Search/SearchResultColor.x), built for Mac Catalyst and run as a
# command-line check: no simulator. Exits nonzero on a failed check.
#     THEOS=$HOME/theos bash result-rows.sh
set -eu
bash "$(dirname "$0")/result-color.sh"
cd "$(dirname "$0")"
src=../../tweak/Sources
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
sdk=$(xcrun --sdk macosx --show-sdk-path)
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$src/Redesigned/Search/SearchResultColor.x" > "$out/hooks.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$src/Redesigned/Pages/ReleasesGlass.x" > "$out/chips.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$src/Redesigned/Search/SearchFilterGlass.x" > "$out/filters.m"
xcrun clang -target "$(uname -m)-apple-ios17.0-macabi" -isysroot "$sdk" \
    -iframework "$sdk/System/iOSSupport/System/Library/Frameworks" -fobjc-arc \
    -I"$src" -I"$src/Redesigned/Search" "$out/hooks.m" result-rows.m result-motion.m "$src/Core/SGViewTree.m" \
    "$src/Core/SGVisualMode.m" "$src/Redesigned/Kit/SGRModeCover.m" \
    "$out/chips.m" "$out/filters.m" "$src/Redesigned/Kit/SGRPass.m" "$src/Core/SGGlassTouch.m" \
    -framework UIKit -framework Foundation -framework CoreGraphics -framework QuartzCore -Wl,-dead_strip -o "$out/check"
"$out/check"
SEARCH_LEGACY_GLASS=1 "$out/check"
SEARCH_PLAIN=1 "$out/check"
SEARCH_NO_WASH=1 "$out/check"
