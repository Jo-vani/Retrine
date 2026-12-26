#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SRC=${SRC:-$(cd "$HERE/../../tweak/Sources" && pwd)}
OUT=$(mktemp -d "${TMPDIR:-/tmp}/home-following.XXXXXX")
trap 'rm -rf "$OUT"' EXIT
APP="$OUT/Following.app"
mkdir -p "$APP/Contents/MacOS"
LOGOS="${THEOS:-$HOME/theos}/bin/logos.pl"
"$LOGOS" -c generator=internal "$SRC/Redesigned/Home/HomeHeader.x" > "$OUT/HomeHeader.m"
"$LOGOS" -c generator=internal "$SRC/Redesigned/Home/HomeSections.x" > "$OUT/HomeSections.m"
"$LOGOS" -c generator=internal "$SRC/Redesigned/Home/HomeHeadings.x" > "$OUT/HomeHeadings.m"
"$LOGOS" -c generator=internal "$SRC/Redesigned/Home/HomeTopPicks.x" > "$OUT/HomeTopPicks.m"
sed -n -e '/^@implementation SGModRow {$/,/^@end/p' \
    -e '/^SGModRow \*SGSwitchRow(/,/^}/p' -e '/^SGModRow \*SGHideRow(/,/^}/p' -e '/^SGModRow \*SGShownRow(/,/^}/p' \
    -e '/^SGModRow \*SGWithSymbol(/,/^}/p' -e '/^SGModRow \*SGStatRow(/,/^}/p' -e '/^SGModRow \*SGMenuRow(/,/^}/p' \
    -e '/^SGModRow \*SGActionRow(/,/^}/p' -e '/^SGModRow \*SGAppliesAtOnce(/,/^}/p' \
    "$SRC/Settings/SGModPage.m" > "$OUT/rows.inc"
sed -n -e '/^#define kFirstShelf /p' -e '/^    NSArray<NSString \*> \*shelves = /,/^    });/p' \
    -e '/^    NSMutableArray<SGModRow \*> \*rows = /,/^    \[rows insertObject:restore /p' "$SRC/Redesigned/Home/HomeSettings.m" > "$OUT/shelves.inc"
SDK=$(xcrun --sdk macosx --show-sdk-path)
cc() {
    xcrun clang -target "$(uname -m)-apple-ios17.0-macabi" -isysroot "$SDK" -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" \
        -fobjc-arc -Wall -Werror -Wno-deprecated-declarations -Wno-unused-function -I"$SRC" -I"$SRC/Redesigned/Home" -I"$HERE/.." "$@"
}
cc -DSGRHomeTopPicksShowAll=unusedShowAll -DSGRHomeArtworkSlots=unusedSlots -DSGRHomeLook=unusedLook -DSGRedesignAvailable=unusedAvailability -DSGGlassPaneKind=unusedPane \
    -c "$HERE/../home-podcasts/stubs.m" -o "$OUT/glass.o"
cc "$HERE/check.m" "$HERE/../scene.m" "$OUT/glass.o" "$OUT/HomeHeader.m" "$OUT/HomeSections.m" "$SRC/Redesigned/Home/HomeShelves.m" \
    "$SRC/Redesigned/Home/HomeFollowing.m" "$SRC/Redesigned/Artist/ReleaseCard.m" \
    "$SRC/Shared/SpotifyMetadata/SGSpotifyReleases.m" "$SRC/Shared/AdBlock/Protobuf.m" \
    -I"$OUT" "$OUT/HomeHeadings.m" "$OUT/HomeTopPicks.m" \
    "$HERE/playing-colour.m" "$HERE/../shared/bars-player.m" "$SRC/Redesigned/Kit/SGRPlayingColour.m" \
    "$SRC/Redesigned/Kit/SGRStretchHero.m" "$SRC/Redesigned/Kit/SGRHeroVeil.m" \
    "$SRC/Redesigned/Kit/SGRRestyle.m" "$SRC/Redesigned/Kit/SGRTokens.m" "$SRC/Redesigned/Kit/SGRPalette.m" \
    "$SRC/Core/SGLocalize.m" "$SRC/Core/SGLog.m" "$SRC/Core/SGViewTree.m" "$SRC/Core/SGPrefs.m" \
    "$SRC/Core/SGVisualMode.m" "$SRC/Redesigned/Kit/SGRModeCover.m" "$SRC/Core/SGAccentWash.m" "$SRC/Core/SGPageWash.m" \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework CoreImage -framework CoreText -framework Foundation \
    "$HERE/../catalyst-start.c" -o "$APP/Contents/MacOS/Following"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Following</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIdentifier</key><string>com.retrine.home.following</string>
<key>CFBundleVersion</key><string>1</string>
<key>UIApplicationSceneManifest</key><dict>
<key>UISceneConfigurations</key><dict>
<key>UIWindowSceneSessionRoleApplication</key><array><dict>
<key>UISceneDelegateClassName</key><string>SGRHarnessScene</string>
</dict></array></dict></dict>
</dict></plist>
PLIST
codesign -f -s - "$APP"
following() {
    sh "$HERE/../launch-catalyst.sh" "$APP" 'PASS Following feed' --args "$@"
}
following
following -spotifyglass.redesign.home.keepTitle YES
following -harness.noTitle YES -spotifyglass.redesign.pageTitleWhenScrolled NO
following -harness.legacy YES
following -harness.legacy YES -harness.material YES
following -spotifyglass.redesign.home.playingColor YES
following -harness.lookOff YES -spotifyglass.redesign.home.look NO
following -spotifyglass.redesign.home.topPicks NO
following -spotifyglass.redesign.home.hide.shortcuts YES -spotifyglass.redesign.home.topPicksHeading YES
sh "$HERE/../launch-catalyst.sh" "$APP" 'PASS Focus shelf menu' --args -spotifyglass.redesign.home.layout 2
