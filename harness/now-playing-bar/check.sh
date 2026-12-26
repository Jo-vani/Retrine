#!/bin/sh
# The now playing bar's text split (Redesigned/NowPlayingBar/NowPlayingBar.x placeText) as a Mac Catalyst app; no
# simulator. NowPlayingBar.x goes through Logos and is included in check.m, which plays Spotify's pages (with and
# without a device line, titles with and without " • ", the current track, a neighbor in the pager, a track the
# player does not know) over a player state double. Needs Theos ($THEOS, else ~/theos). The build goes to a
# temporary folder (or OUT) and is removed on exit unless OUT is given.
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
LOGOS=${THEOS:-$HOME/theos}/bin/logos.pl
if [ -n "${OUT:-}" ]; then mkdir -p "$OUT"; else OUT=$(mktemp -d /tmp/now-playing-bar.XXXXXX); trap 'rm -rf "$OUT"' EXIT; fi
APP=$OUT/NowPlayingBarCheck.app
if [ "${SIMULATOR:-0}" = 1 ]; then
    . "$HERE/../app-cache.sh"
    restore_app "$APP" "${SRC:-}"
fi
SRC=${SRC:-$(cd "$HERE/../../tweak/Sources" && pwd)}
mkdir -p "$APP/Contents/MacOS"
"$LOGOS" -c generator=internal "$SRC/Redesigned/NowPlayingBar/NowPlayingBar.x" > "$OUT/NowPlayingBar.gen.m"
"$LOGOS" -c generator=internal "$SRC/Redesigned/Kit/SGRAccent.x" > "$OUT/SGRAccent.gen.m"
# The device button on the full card (SGRBarPlaceConnect), checked with the minimized row's tuck.
"$LOGOS" -c generator=internal "$SRC/Redesigned/NowPlayingBar/BarConnect.x" > "$OUT/BarConnect.gen.m"
"$LOGOS" -c generator=internal "$SRC/Shared/Haptics/ControlHaptics.x" > "$OUT/ControlHaptics.gen.m"
"$LOGOS" -c generator=internal "$SRC/Shared/Player/PlayerEvents.x" > "$OUT/PlayerEvents.gen.m"
python3 - "$SRC/Shared/Player/PlayerState.x" "$OUT/repeat.inc" <<'PY'
import pathlib, sys
text = pathlib.Path(sys.argv[1]).read_text()
start = text.index("id SGPlayerAdvanceRepeat(")
pathlib.Path(sys.argv[2]).write_text(text[start:text.index("\nstatic NSHashTable", start)])
PY
if [ "${SIMULATOR:-0}" = 1 ]; then
    SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
    TARGET=$(uname -m)-apple-ios17.0-simulator
    FRAMEWORKS=
    SWIFT_FRAMEWORKS=
    SWIFT_PLATFORM=iphonesimulator
    set --
else
    SDK=$(xcrun --sdk macosx --show-sdk-path)
    TARGET=$(uname -m)-apple-ios17.0-macabi
    FRAMEWORKS="-iframework $SDK/System/iOSSupport/System/Library/Frameworks"
    SWIFT_FRAMEWORKS="-F $SDK/System/iOSSupport/System/Library/Frameworks"
    SWIFT_PLATFORM=maccatalyst
    set -- "$HERE/../catalyst-start.c"
fi
xcrun swiftc -target "$TARGET" -sdk "$SDK" $SWIFT_FRAMEWORKS -parse-as-library -emit-object -wmo -module-name BarTooltip \
    "$SRC/Shared/Connect/ListeningTooltip.swift" "$HERE/Tooltip.swift" -o "$OUT/tooltip.o"
xcrun clang -target "$TARGET" -fobjc-arc -g -O0 -DSG_MEDIA_CLOCK=SGBarFixtureClock -isysroot "$SDK" $FRAMEWORKS \
    -I"$SRC" -I"$SRC/Redesigned/NowPlayingBar" -I"$OUT" -Wall -Werror -Wno-unused-parameter -Wno-unused-function -Wno-deprecated-declarations \
    -I"$SRC/Shared/Haptics" -I"$SRC/Shared/Player" "$OUT/ControlHaptics.gen.m" "$OUT/PlayerEvents.gen.m" \
    "$SRC/Redesigned/NowPlayingBar/BarSwipe.m" "$SRC/Redesigned/NowPlayingBar/BarSwipeArtwork.m" \
    "$SRC/Redesigned/Player/PlayerTrackMotion.m" \
    "$@" "$HERE/check.m" "$HERE/../scene.m" "$HERE/stubs.m" "$OUT/BarConnect.gen.m" \
    "$SRC/Shared/Connect/ListeningBanner.m" "$OUT/tooltip.o" \
    -L"$(dirname "$(xcrun --find swiftc)")/../lib/swift/$SWIFT_PLATFORM" -L"$SDK/usr/lib/swift" \
    "$SRC/Settings/SGMarquee.m" "$SRC/Redesigned/Kit/SGRTokens.m" "$SRC/Redesigned/Kit/SGRPalette.m" \
    -I"$SRC/Redesigned/Kit" "$SRC/Redesigned/Kit/SGRPlayingColour.m" "$OUT/SGRAccent.gen.m" \
    "$SRC/Redesigned/Kit/SGRAccentContext.m" "$SRC/Redesigned/Theme/SGRThemeStore.m" "$SRC/Core/SGTopController.m" \
    "$SRC/Core/SGLog.m" "$SRC/Core/SGViewTree.m" "$SRC/Core/SGPrefs.m" "$SRC"/Core/SG*Glass*.m \
    "$SRC/Core/SGVisualMode.m" "$SRC/Core/SGAccentWash.m" \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework CoreText -framework Foundation -framework CoreImage \
    -o "$APP/Contents/MacOS/now-playing-bar-check"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>now-playing-bar-check</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIdentifier</key><string>com.retrine.nowplayingbar.check</string>
<key>CFBundleVersion</key><string>1</string>
<key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>
<key>UILaunchScreen</key><dict/>
<key>UIUserInterfaceStyle</key><string>Dark</string>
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
if [ "${SIMULATOR:-0}" = 1 ]; then
    cp "$APP/Contents/Info.plist" "$APP/Info.plist"
    mv "$APP/Contents/MacOS/now-playing-bar-check" "$APP/now-playing-bar-check"
    cache_app "$APP"
    exit 0
fi
codesign -f -s - "$APP" >/dev/null 2>&1
sh "$HERE/../launch-catalyst.sh" "$APP" 'PASS now playing bar' \
    ${NPB_SHOTS+--env "NPB_SHOTS=$NPB_SHOTS"} \
    ${HARNESS_CAPSULE+--env "HARNESS_CAPSULE=$HARNESS_CAPSULE"} \
    ${HARNESS_COMPACT+--env "HARNESS_COMPACT=$HARNESS_COMPACT"} \
    ${HARNESS_RTL+--env "HARNESS_RTL=$HARNESS_RTL"} \
    ${HARNESS_OPTIONS_ACTIVE+--env "HARNESS_OPTIONS_ACTIVE=$HARNESS_OPTIONS_ACTIVE"}
