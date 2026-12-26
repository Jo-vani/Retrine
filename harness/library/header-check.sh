#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SRC=$(cd "$HERE/../../tweak/Sources" && pwd)
OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT
LOGOS=${THEOS:-$HOME/theos}/bin/logos.pl
"$LOGOS" -c generator=internal "$SRC/Redesigned/Library/LibraryHeader.x" > "$OUT/LibraryHeader.m"
"$LOGOS" -c generator=internal "$SRC/Redesigned/Pages/AppLandscape.x" > "$OUT/AppLandscape.m"
"$LOGOS" -c generator=internal "$SRC/Redesigned/Search/SearchPage.x" > "$OUT/SearchPage.m"
PLAYLIST="$SRC/Redesigned/Playlist/PlaylistHeader.x"
{ sed -n '/^@class SGRPlaylistDescription;/,/^@end/p' "$PLAYLIST"
  sed -n '/^@interface SGRPlaylistDescription :/,/^static void concealHeaderPlay(/p' "$PLAYLIST" | sed '$d'; } > "$OUT/PlaylistDescription.inc"
SDK=$(xcrun --sdk macosx --show-sdk-path)
xcrun clang -target "$(uname -m)-apple-ios17.0-macabi" -fobjc-arc -isysroot "$SDK" \
    -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" -Wno-deprecated-declarations \
    -I"$SRC" -I"$SRC/Redesigned/Library" -I"$SRC/Redesigned/Search" -I"$OUT" \
    "$HERE/header-check.m" "$HERE/stubs.m" "$OUT/LibraryHeader.m" "$OUT/SearchPage.m" \
    "$HERE/rotation.m" "$OUT/AppLandscape.m" "$SRC/Redesigned/Kit/SGROrientation.m" \
    "$SRC/Redesigned/Library/LibraryMenu.m" "$SRC/Redesigned/Kit/SGRActionRow.m" "$SRC/Redesigned/Kit/SGRHeaderInfo.m" \
    "$SRC/Redesigned/Kit/SGRGlass.m" "$SRC/Redesigned/Kit/SGRGlyph.m" "$SRC/Redesigned/Kit/SGRRestyle.m" \
    "$SRC/Redesigned/Kit/SGRDownload.m" "$SRC/Redesigned/Kit/SGRTokens.m" "$SRC/Redesigned/Kit/SGRPalette.m" \
    "$SRC/Redesigned/Kit/SGRRollingDigits.m" "$SRC/Redesigned/Kit/SGRRefinements.m" \
    "$SRC/Core/SGLog.m" "$SRC/Core/SGPrefs.m" "$SRC/Core/SGLocalize.m" "$SRC"/Core/SG*Glass*.m "$SRC/Core/SGViewTree.m" \
    "$SRC/Core/SGAccentWash.m" "$SRC/Core/SGPageWash.m" \
    "$SRC/Core/SGFlagForce.m" "$SRC/Settings/SGPageStyle.m" "$SRC/../../harness/shared/settings-bars.m" \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework CoreImage -framework Foundation -framework Symbols -framework CoreText \
    -o "$OUT/headers"
"$OUT/headers" -spotifyglass.redesign.search.spotifyCodes YES
"$OUT/headers" -spotifyglass.redesign.library.hideChips YES -spotifyglass.redesign.landscape YES
