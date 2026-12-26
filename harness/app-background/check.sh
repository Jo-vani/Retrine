#!/bin/bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=$(cd "$HERE/../../tweak/Sources" && pwd)
OUT=$(mktemp -d "${TMPDIR:-/tmp}/retrine-background.XXXXXX")
trap 'rm -rf "$OUT"' EXIT
SDK=$(xcrun --sdk macosx --show-sdk-path)
APP="$OUT/Background.app"
mkdir -p "$APP/Contents/MacOS" "$OUT/home"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Background</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIdentifier</key><string>com.retrine.background-check</string>
<key>CFBundleVersion</key><string>1</string>
<key>UIApplicationSceneManifest</key><dict><key>UISceneConfigurations</key><dict>
<key>UIWindowSceneSessionRoleApplication</key><array><dict>
<key>UISceneDelegateClassName</key><string>BackgroundScene</string>
</dict></array></dict></dict></dict></plist>
PLIST
for source in Shared/AppBackground/SGAppBackground.x Native/Appearance/Repaint.x Native/Appearance/Amoled.x Native/Album/Album.x; do
    "${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/$source" > "$OUT/$(basename "$source" .x).m"
done
xcrun clang -target "$(uname -m)-apple-ios17.0-macabi" -isysroot "$SDK" -fobjc-arc -O0 \
    -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" -I"$SRC" -I"$SRC/Native/Appearance" -I"$SRC/Shared/AppBackground" \
    "$HERE/../catalyst-start.c" "$HERE/check.m" "$OUT/SGAppBackground.m" "$OUT/Repaint.m" "$OUT/Amoled.m" \
    -I"$SRC/Native/Album" "$OUT/Album.m" "$SRC/Native/Declutter/Declutter.m" "$SRC/Core/SGBackdrop.m" \
    "$SRC/Shared/AppBackground/SGAppBackgroundView.m" "$SRC/Shared/AppBackground/SGAppBackgroundStore.m" \
    "$SRC/Core/SGVisualMode.m" \
    "$SRC/Shared/AppBackground/SGAppBackgroundPhoto.m" "$SRC/Shared/Player/SGPlayingArtwork.m" "$SRC/Shared/Player/PlayerVoice.m" \
    "$SRC/Core/SGViewTree.m" "$SRC/Core/SGLog.m" "$SRC/Core/SGTopController.m" \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework ImageIO \
    -framework Foundation -framework UniformTypeIdentifiers -o "$APP/Contents/MacOS/Background"
codesign -f -s - "$APP"
export CFFIXED_USER_HOME="$OUT/home"
sh "$HERE/../launch-catalyst.sh" "$APP" \
    'background: stale provider, downscale, private permissions, failed import and atomic replace passed' --args "$OUT" seed
sh "$HERE/../launch-catalyst.sh" "$APP" \
    'background: reopen, remove and fallback passed' --args "$OUT" reopen
