#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SRC=${SRC:-$(cd "$HERE/../../tweak/Sources" && pwd)}
FACTS_SOURCE=${FACTS_SOURCE:-$SRC/Shared/AutoMix/SGTransitionFacts.m}
OUT=$(mktemp -d "${TMPDIR:-/tmp}/automix-check.XXXXXX")
trap 'rm -rf "$OUT"' EXIT
xcrun --sdk macosx clang -std=gnu11 -Wall -Werror -I"$SRC" "$HERE/mix.c" "$SRC/Shared/AutoMix/SGAutoMixEngine.m" -o "$OUT/automix-mix"
"$OUT/automix-mix"
SDK=$(xcrun --sdk macosx --show-sdk-path)
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Shared/AutoMix/SGTransitionCommands.x" > "$OUT/commands.m"
xcrun clang -target "$(uname -m)-apple-ios17.0-macabi" -fobjc-arc -fblocks -Wno-objc-property-implementation \
    -DSG_WALL_CLOCK=fixtureTime -DSG_MEDIA_CLOCK=fixtureTime "$OUT/commands.m" \
    -isysroot "$SDK" -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" \
    -I"$SRC" -I"$SRC/Shared/AutoMix" "$HERE/check.m" "$FACTS_SOURCE" \
    "$SRC/Shared/AutoMix/SGAutoMixPairs.m" "$SRC/Shared/AutoMix/SGAutoMixStructure.m" \
    "$SRC/Shared/AutoMix/SGAutoMixEngine.m" "$SRC/Shared/AutoMix/AutoMixEngine.m" \
    -framework UIKit -framework Foundation -o "$OUT/automix-facts-check"
CFFIXED_USER_HOME="$OUT" "$OUT/automix-facts-check"
