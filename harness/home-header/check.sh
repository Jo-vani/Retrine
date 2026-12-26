#!/bin/sh
# The Home header's pill and avatar, and the page's tint, through turns and resizes of the page (Redesigned/Home/HomeHeader.x) as a Mac Catalyst
# app; no simulator. HomeHeader.x goes through Logos and check.m includes its output and lays a page out the way Spotify's
# is; HomeCards.x and HomeHeadings.x go through Logos too, so the shelves' own passes reach the header as on Home. Needs Theos ($THEOS, else ~/theos). The build goes to a temporary folder (or OUT) and is removed on exit unless OUT
# is given. SRC points at another copy of tweak/Sources.
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SRC=${SRC:-$(cd "$HERE/../../tweak/Sources" && pwd)}
LOGOS=${THEOS:-$HOME/theos}/bin/logos.pl
if [ -n "${OUT:-}" ]; then mkdir -p "$OUT"; else OUT=$(mktemp -d /tmp/home-header.XXXXXX); trap 'rm -rf "$OUT"' EXIT; fi
APP=$OUT/HomeHeaderCheck.app
mkdir -p "$APP/Contents/MacOS"
"$LOGOS" -c generator=internal "$SRC/Redesigned/Home/HomeHeader.x" > "$OUT/HomeHeader.gen.m"
"$LOGOS" -c generator=internal "$SRC/Redesigned/Home/HomeCards.x" > "$OUT/HomeCards.gen.m"
"$LOGOS" -c generator=internal "$SRC/Redesigned/Home/HomeTopPicks.x" > "$OUT/HomeTopPicks.gen.m"
"$LOGOS" -c generator=internal "$SRC/Redesigned/Home/HomeHeadings.x" > "$OUT/HomeHeadings.gen.m"
"$LOGOS" -c generator=internal "$SRC/Redesigned/ContextMenu/SGRDropdownButtons.x" > "$OUT/DropdownButtons.gen.m"
SDK=$(xcrun --sdk macosx --show-sdk-path)
# Keep HomeCards before HomeShelves: its hook installer asks for the layout before the shelf constructor.
xcrun clang -target $(uname -m)-apple-ios17.0-macabi -fobjc-arc -g -O0 -isysroot "$SDK" \
    -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" \
    -I"$SRC" -I"$SRC/Redesigned/Home" -I"$HERE/.." -I"$OUT" -Wall -Werror -Wno-unused-parameter -Wno-unused-function -Wno-deprecated-declarations \
    -include "$HERE/../system-menu/focus.h" "$HERE/../system-menu/focus.m" \
    -x objective-c "$HERE/../catalyst-start.c" -x none \
    "$HERE/check.m" "$HERE/../scene.m" "$HERE/stubs.m" "$OUT/HomeCards.gen.m" "$OUT/HomeHeadings.gen.m" \
    "$SRC/Redesigned/Home/HomeShelves.m" \
    "$HERE/ambient.m" "$HERE/../shared/bars-player.m" "$SRC/Redesigned/Kit/SGRFlow.m" \
    "$SRC/Redesigned/Kit/SGRStretchHero.m" "$SRC/Redesigned/Kit/SGRHeroVeil.m" \
    -I"$SRC/Redesigned/ContextMenu" "$OUT/DropdownButtons.gen.m" "$SRC/Redesigned/ContextMenu/SGRDropdownController.m" \
    "$SRC/Redesigned/Kit/SGRGlass.m" "$SRC/Redesigned/Kit/SGRSurface.m" "$SRC/Core/SGGlass.m" "$SRC/Core/SGLegacyGlass.m" "$SRC/Core/SGGlassTouch.m" \
    "$SRC/Redesigned/Kit/SGRRestyle.m" "$SRC/Redesigned/Kit/SGRTokens.m" "$SRC/Redesigned/Kit/SGRPalette.m" "$SRC/Core/SGLocalize.m" \
    "$SRC/Core/SGLog.m" "$SRC/Core/SGViewTree.m" "$SRC/Core/SGPrefs.m" \
    "$SRC/Core/SGVisualMode.m" "$SRC/Redesigned/Kit/SGRModeCover.m" "$SRC/Core/SGAccentWash.m" "$SRC/Core/SGPageWash.m" \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework CoreImage -framework CoreText -framework Foundation \
    -o "$APP/Contents/MacOS/home-header-check"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>home-header-check</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIdentifier</key><string>com.retrine.homeheader.check</string>
<key>CFBundleVersion</key><string>1</string>
<key>UIApplicationSceneManifest</key><dict>
<key>UIApplicationSupportsMultipleScenes</key><false/>
<key>UISceneConfigurations</key><dict>
<key>UIWindowSceneSessionRoleApplication</key><array><dict>
<key>UISceneConfigurationName</key><string>Default</string>
<key>UISceneDelegateClassName</key><string>SGRHarnessScene</string>
</dict></array>
</dict></dict>
</dict></plist>
PLIST
mkdir -p "$APP/Contents/Resources"
cp -R "$SRC/../layout/Library/Application Support/Retrine.bundle" "$APP/Contents/Resources/"
codesign -f -s - "$APP" >/dev/null 2>&1
sh "$HERE/../launch-catalyst.sh" "$APP" 'PASS shelf headings Title3, AX1–AX5, stacked/inline, info, Show all, RTL and reuse'
sh "$HERE/../launch-catalyst.sh" "$APP" 'PASS pinned Home pill' --args -spotifyglass.redesign.home.keepTitle YES
sh "$HERE/../launch-catalyst.sh" "$APP" '\[harness\] PASS Korean Home filter' --args -harness.below26 YES -AppleLanguages '(ko)'
for layout in 1 2 3; do
    sh "$HERE/../launch-catalyst.sh" "$APP" "PASS Home layout $layout" --args -spotifyglass.redesign.home.layout "$layout"
done
