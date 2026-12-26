#!/bin/sh
set -e
SRC=$(cd "$(dirname "$0")/../../tweak/Sources" && pwd)
OUT=${MORPH_OUT:-$(mktemp -d "${TMPDIR:-/tmp}/retrine-morph.XXXXXX")}
mkdir -p "$OUT/gen" "$OUT/MorphHarness.app"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "${MORPH_SOURCE:-$SRC/Redesigned/Player/PlayerMorph.x}" > "$OUT/gen/PlayerMorph.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Redesigned/Player/PlayerCoverSlot.x" > "$OUT/gen/PlayerCoverSlot.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Redesigned/NowPlayingBar/BarTransition.x" > "$OUT/gen/BarTransition.m"
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
xcrun swiftc -target $(uname -m)-apple-ios17.0-simulator -sdk "$SDK" -parse-as-library -emit-object \
    "$SRC/Shared/AlbumQueue/AlbumPage.swift" -o "$OUT/gen/fields.o"
xcrun -sdk iphonesimulator clang -target $(uname -m)-apple-ios17.0-simulator -fobjc-arc -g -O0 \
    -DMORPH_UNSUPPORTED_OWNER=${MORPH_UNSUPPORTED_OWNER:-0} \
    -I"$SRC" -I"$SRC/Redesigned/Player" -isysroot "$SDK" -Wno-deprecated-declarations \
    "$(dirname "$0")/main.m" "$OUT/gen/PlayerMorph.m" "$OUT/gen/PlayerCoverSlot.m" "$OUT/gen/fields.o" \
    "$SRC/Redesigned/Player/PlayerCoverCD.m" "$OUT/gen/BarTransition.m" -I"$SRC/Redesigned/NowPlayingBar" \
    "$SRC/Core/SGVisualMode.m" \
    "$SRC"/Core/SG*Glass*.m "$SRC/Core/SGViewTree.m" "$SRC/Core/SGLog.m" \
    -L"$(dirname "$(xcrun --find swiftc)")/../lib/swift/iphonesimulator" -L"$SDK/usr/lib/swift" \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework Foundation -framework AVFoundation \
    -o "$OUT/MorphHarness.app/MorphHarness"
cat > "$OUT/MorphHarness.app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>MorphHarness</string>
<key>CFBundleIdentifier</key><string>com.vojta.morphharness</string>
<key>CFBundleName</key><string>MorphHarness</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>UIUserInterfaceStyle</key><string>Dark</string>
<key>UILaunchScreen</key><dict/>
</dict></plist>
PLIST
codesign -f -s - "$OUT/MorphHarness.app" >/dev/null 2>&1
echo "built $OUT/MorphHarness.app"
