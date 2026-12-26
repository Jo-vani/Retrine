#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SRC=${SRC:-$(cd "$HERE/../../tweak/Sources" && pwd)}
OUT=$(mktemp -d "${TMPDIR:-/tmp}/automix-activity.XXXXXX")
trap 'rm -rf "$OUT"' EXIT
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Shared/AutoMix/SGTransitionCommands.x" > "$OUT/commands.m"
xcrun --sdk macosx clang -fobjc-arc -fblocks -Wno-objc-property-implementation \
    -I"$HERE/../shared/foundation" -I"$SRC" -I"$SRC/Shared/AutoMix" \
    -DSG_MEDIA_CLOCK=fixtureTime -DSG_WALL_CLOCK=fixtureTime \
    "$HERE/activity-check.m" "$SRC/Shared/AutoMix/SGTransitionFacts.m" "$OUT/commands.m" \
    -framework QuartzCore -framework Foundation -o "$OUT/automix-activity-check"
"$OUT/automix-activity-check"
sh "$HERE/preference-compat.sh"
