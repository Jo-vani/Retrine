#!/bin/sh
# Cached release selection and the language of the notes only: no simulator, app UI or network request.
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SRC=$(cd "$HERE/../../tweak/Sources" && pwd)
OUT=$(mktemp -d "${TMPDIR:-/tmp}/retrine-update-check.XXXXXX")
trap 'rm -rf "$OUT"' EXIT
SDK=$(xcrun --sdk macosx --show-sdk-path)
# In an app with the mod's bundle, so the Korean run finds its table and reads as Korean.
CHECK_APP="$OUT/Update.app"
mkdir -p "$CHECK_APP/Contents/MacOS" "$CHECK_APP/Contents/Resources"
cp -R "$SRC/../layout/Library/Application Support/Retrine.bundle" "$CHECK_APP/Contents/Resources/"
xcrun clang -target $(uname -m)-apple-ios17.0-macabi -fobjc-arc -isysroot "$SDK" \
    -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" \
    -I"$SRC" -DSG_VERSION='"1.0.0+build-meta"' \
    "$SRC/App/About/Update.m" "$SRC/Core/SGPrefs.m" "$SRC/Core/SGLocalize.m" \
    "$HERE/offline-check.m" \
    -framework UIKit -framework Foundation -o "$CHECK_APP/Contents/MacOS/check"
"$CHECK_APP/Contents/MacOS/check" en -spotifyglass.language 1
"$CHECK_APP/Contents/MacOS/check" ko -spotifyglass.language 2
for choice in 3 4 5 6 7 8 9 10; do
    "$CHECK_APP/Contents/MacOS/check" en -spotifyglass.language "$choice"
done
APP="$OUT/Language.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp -R "$SRC/../layout/Library/Application Support/Retrine.bundle" "$APP/Contents/Resources/"
xcrun --sdk macosx clang -fobjc-arc -fblocks -I"$SRC" \
    "$SRC/Core/SGLocalize.m" "$HERE/language-check.m" \
    -framework Foundation -o "$APP/Contents/MacOS/Language"
for choice in absent 0 2 11 -1; do
    "$APP/Contents/MacOS/Language" "$choice" ko ko
done
"$APP/Contents/MacOS/Language" 1 en ko
"$APP/Contents/MacOS/Language" 2 ko en
"$APP/Contents/MacOS/Language" absent en en
"$APP/Contents/MacOS/Language" 3 es ko
"$APP/Contents/MacOS/Language" 4 vi ko
"$APP/Contents/MacOS/Language" 5 ru ko
"$APP/Contents/MacOS/Language" 6 zh-Hans ko
"$APP/Contents/MacOS/Language" absent zh-Hans zh-Hans-CN
"$APP/Contents/MacOS/Language" 0 zh-Hans zh-CN
"$APP/Contents/MacOS/Language" absent zh-Hans zh
"$APP/Contents/MacOS/Language" 0 zh-Hans zh-SG
"$APP/Contents/MacOS/Language" absent en zh-Hant-TW
"$APP/Contents/MacOS/Language" 0 en zh-TW
"$APP/Contents/MacOS/Language" absent es es-MX
"$APP/Contents/MacOS/Language" 0 vi vi-VN
"$APP/Contents/MacOS/Language" absent ru ru-RU
"$APP/Contents/MacOS/Language" 7 cs ko
"$APP/Contents/MacOS/Language" absent cs cs-CZ
"$APP/Contents/MacOS/Language" 8 uk ko
"$APP/Contents/MacOS/Language" absent uk uk-UA
"$APP/Contents/MacOS/Language" 9 pl ko
"$APP/Contents/MacOS/Language" absent pl pl-PL
"$APP/Contents/MacOS/Language" 10 it ko
"$APP/Contents/MacOS/Language" absent it it-IT
"$APP/Contents/MacOS/Language" 11 es es-MX
"$APP/Contents/MacOS/Language" 0 en fr-FR
