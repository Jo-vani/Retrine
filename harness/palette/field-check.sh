#!/bin/bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=$(cd "$HERE/../../tweak/Sources" && pwd)
OUT=$(mktemp -d /tmp/retrine-field-check.XXXXXX)
trap 'rm -rf "$OUT"' EXIT
SDK=$(xcrun --sdk macosx --show-sdk-path)
sed -n -e '/^static NSString \*imageIDIn(/,/^NSString \*SGPlayingArtworkSource(/{ /^NSString \*SGPlayingArtworkSource(/!p; }' \
    -e '/^NSString \*SGPlayingArtworkSource(/,/^}/p' "$SRC/Shared/Player/SGPlayingArtwork.m" > "$OUT/artwork-source.inc"
sed -n '/^NSString \*SGRTrackArtworkSource(/,/^}/p' "$SRC/Redesigned/Kit/SGRBridges.x" >> "$OUT/artwork-source.inc"
sed -n '/^static UIImage \*sg_deferredCover;/,/^void SGRPlayerRefreshFieldArtwork(/{ /^void SGRPlayerRefreshFieldArtwork(/!p; }' \
    "$SRC/Redesigned/Player/PlayerField.x" > "$OUT/follow-cover.inc"
sed -n '/^typedef NS_ENUM(NSInteger, SGRPlayerBackgroundKind)/,/^};/p' \
    "$SRC/Redesigned/Player/Player.h" > "$OUT/background-kinds.inc"
sed -n '/^void SGRPlayerConfigureField(/,/^}/p' \
    "$SRC/Redesigned/Player/PlayerField.x" > "$OUT/configure-field.inc"
sed -n -e '/^static void updateFieldCoverage(void) {/,/^}/p' -e '/^static void cover(BOOL covering) {/,/^}/p' \
    "$SRC/Redesigned/Player/PlayerMotion.x" > "$OUT/motion-coverage.inc"
mkdir -p "$OUT/FieldCheck.app/Contents/MacOS"
cat > "$OUT/FieldCheck.app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>field-check</string>
<key>CFBundleIdentifier</key><string>com.retrine.palette.field-check</string>
<key>CFBundleVersion</key><string>1</string>
</dict></plist>
PLIST
xcrun clang -DSGR_ARTWORK_PREPARE_PROBE -I"$OUT" -fobjc-arc -O0 -g -target $(uname -m)-apple-ios17.0-macabi -isysroot "$SDK" \
    -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" -I"$SRC" \
    "$HERE/field-check.m" "$SRC/Redesigned/Lyrics/LyricsStyle.m" "$SRC/Redesigned/Kit/SGRField.m" "$SRC/Redesigned/Kit/SGRFlow.m" \
    "$SRC/Shared/TrackColors/TrackInk.m" \
    "$SRC/Redesigned/Kit/SGRFluid.m" "$SRC/Redesigned/Kit/SGRFluidGPU.m" -framework Metal -framework CoreImage \
    "$SRC/Redesigned/Kit/SGRTokens.m" "$SRC/Core/SGLog.m" "$SRC/Core/SGPrefs.m" "$SRC/Settings/SGPageStyle.m" "$SRC/../../harness/shared/settings-bars.m" "$SRC/Core/SGLocalize.m" \
    "$SRC/Core/SGViewTree.m" "$SRC/Core/SGUIMode.m" "$SRC/Core/SGFlagForce.m" "$SRC/Core/SGGlass.m" \
    "$SRC/Core/SGLegacyGlass.m" "$SRC/Core/SGGlassTouch.m" \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework Symbols \
    -o "$OUT/FieldCheck.app/Contents/MacOS/field-check"
codesign -f -s - "$OUT/FieldCheck.app" >/dev/null 2>&1
"$OUT/FieldCheck.app/Contents/MacOS/field-check"
mkdir -p "$OUT/FluidStepsCheck.app/Contents/MacOS"
cat > "$OUT/FluidStepsCheck.app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>fluid-steps-check</string>
<key>CFBundleIdentifier</key><string>com.retrine.palette.fluid-steps-check</string>
<key>CFBundleVersion</key><string>1</string>
</dict></plist>
PLIST
xcrun clang -DSGR_ARTWORK_PREPARE_PROBE -DSGR_FLUID_FRAME_PROBE -fobjc-arc -O0 -g -target $(uname -m)-apple-ios17.0-macabi -isysroot "$SDK" \
    -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" -I"$SRC" \
    "$HERE/fluid-steps-check.m" "$SRC/Redesigned/Kit/SGRFluid.m" "$SRC/Redesigned/Kit/SGRFluidGPU.m" \
    "$SRC/Redesigned/Kit/SGRTokens.m" "$SRC/Core/SGLog.m" "$SRC/Core/SGPrefs.m" "$SRC/Core/SGLocalize.m" \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework CoreImage -framework Metal \
    -o "$OUT/FluidStepsCheck.app/Contents/MacOS/fluid-steps-check"
codesign -f -s - "$OUT/FluidStepsCheck.app" >/dev/null 2>&1
"$OUT/FluidStepsCheck.app/Contents/MacOS/fluid-steps-check"
APP="$OUT/SceneSpinnerCheck.app"
mkdir -p "$APP/Contents/MacOS"
xcrun clang -fobjc-arc -O0 -g -target $(uname -m)-apple-ios17.0-macabi -isysroot "$SDK" \
    -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" -I"$SRC" -Wno-undeclared-selector \
    "$HERE/../catalyst-start.c" "$HERE/scene-spinner-check.m" "$HERE/../scene.m" \
    "$SRC/Redesigned/Kit/SGRRestyle.m" "$SRC/Redesigned/Kit/SGRDownload.m" "$SRC/Redesigned/Kit/SGRActionRow.m" \
    "$SRC/Redesigned/Lyrics/SGRSingButton.m" "$SRC/Redesigned/Kit/SGRGlass.m" "$SRC/Redesigned/Kit/SGRTokens.m" \
    "$SRC/Core/SGLog.m" "$SRC/Core/SGPrefs.m" "$SRC/Core/SGLocalize.m" "$SRC/Core/SGViewTree.m" \
    "$SRC/Core/SGUIMode.m" "$SRC/Core/SGFlagForce.m" "$SRC/Core/SGGlass.m" "$SRC/Core/SGLegacyGlass.m" \
    "$SRC/Core/SGGlassTouch.m" \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework CoreText -framework Symbols \
    -o "$APP/Contents/MacOS/scene-spinner-check"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>scene-spinner-check</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIdentifier</key><string>com.retrine.scenespinner.check</string>
<key>CFBundleVersion</key><string>1</string>
<key>UILaunchScreen</key><dict/>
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
sh "$HERE/../launch-catalyst.sh" "$APP" 'PASS scene-only ink sampler, download mirror/glyph reveal, and Sing button reveal/timer'
