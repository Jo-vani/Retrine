#!/bin/sh
# Home's shortcut tiles (Redesigned/Home/HomeTiles.m) styled, tinted, reused and glazed with the listener's glass, as a
# Mac Catalyst app; no simulator. Runs with the shortcuts' glass (untinted and in the accent, through theme changes),
# without it, and as before iOS 26 with and without
# Legacy glass. The build goes to a
# temporary folder (or OUT) and is removed on exit unless OUT is given. SRC points at another copy of tweak/Sources.
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SRC=${SRC:-$(cd "$HERE/../../tweak/Sources" && pwd)}
if [ -n "${OUT:-}" ]; then mkdir -p "$OUT"; else OUT=$(mktemp -d /tmp/home-tiles.XXXXXX); trap 'rm -rf "$OUT"' EXIT; fi
APP=$OUT/HomeTilesCheck.app
mkdir -p "$APP/Contents/MacOS"
SDK=$(xcrun --sdk macosx --show-sdk-path)
xcrun clang -target $(uname -m)-apple-ios17.0-macabi -fobjc-arc -g -O0 -isysroot "$SDK" \
    -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" \
    -I"$SRC" -I"$SRC/Redesigned/Home" -Wall -Werror -Wno-unused-parameter -Wno-unused-function -Wno-deprecated-declarations \
    "$HERE/../catalyst-start.c" "$HERE/main.m" "$HERE/../scene.m" \
    "$SRC/Redesigned/Home/HomeTiles.m" "$SRC/Redesigned/Home/HomeShelves.m" "$SRC/Redesigned/Kit/SGRGlass.m" \
    "$SRC/Redesigned/Kit/SGRRestyle.m" "$SRC/Redesigned/Kit/SGRTokens.m" \
    "$SRC/Core/SGLog.m" "$SRC/Core/SGViewTree.m" "$SRC/Settings/SGPageStyle.m" "$SRC/../../harness/shared/settings-bars.m" "$SRC/Core/SGLocalize.m" \
    "$SRC/Core/SGPrefs.m" "$SRC/Core/SGFlagForce.m" "$SRC/Core/SGGlass.m" \
    "$SRC/Core/SGVisualMode.m" "$SRC/Redesigned/Kit/SGRModeCover.m" \
    "$SRC/Core/SGLegacyGlass.m" "$SRC/Core/SGGlassTouch.m" \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework CoreText -framework Foundation \
    -o "$APP/Contents/MacOS/home-tiles-check"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>home-tiles-check</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIdentifier</key><string>com.retrine.hometiles.check</string>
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
codesign -f -s - "$APP" >/dev/null 2>&1
check() {
    sh "$HERE/../launch-catalyst.sh" "$APP" 'PASS Home tiles' --args "$@"
}
check
check -spotifyglass.redesign.glass.tint 3
check -spotifyglass.redesign.home.shortcutGlass NO
check -harness.below26 YES
check -harness.below26 YES -spotifyglass.redesign.legacyglass YES
sh "$HERE/../launch-catalyst.sh" "$APP" 'PASS Home tiles poster' --args -spotifyglass.redesign.home.layout 1
