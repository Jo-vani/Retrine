#!/bin/sh
set -eu
here=$(cd "$(dirname "$0")" && pwd)
sh "$here/../pin-order/check.sh"
src=$(cd "$here/../../tweak/Sources" && pwd)
out=$(mktemp -d "${TMPDIR:-/tmp}/retrine-library.XXXXXX")
trap 'rm -rf "$out"' EXIT
APP="$out/LibraryAction.app"
mkdir -p "$APP/Contents/MacOS"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$src/Redesigned/Library/LibraryRows.x" > "$out/LibraryRows.gen.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$src/Shared/ArtworkManager/SGFolderRows.x" > "$out/SGFolderRows.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$src/Shared/FolderPhoto/FolderRows.x" > "$out/FolderRows.gen.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$src/Shared/ContextMenu/SGFolderMenu.x" > "$out/SGFolderMenu.m"
sdk=$(xcrun --sdk macosx --show-sdk-path)
target="$(uname -m)-apple-ios17.0-macabi"
xcrun swiftc -target "$target" -sdk "$sdk" -parse-as-library -emit-object -wmo -module-name LibraryFields \
    -Fsystem "$sdk/System/iOSSupport/System/Library/Frameworks" -I "$sdk/System/iOSSupport/usr/lib/swift" \
    -import-objc-header "$src/Shared/SGSwiftBridge.h" "$src/Shared/Player/SongMenuModel.swift" \
    "$src/Shared/ContextMenu/SGFolderSubject.swift" "$src/Shared/AlbumQueue/AlbumPage.swift" \
    "$src/Shared/ArtworkManager/LibraryItem.swift" "$here/liked.swift" "$here/folders.swift" -o "$out/fields.o"
xcrun clang -target "$target" -isysroot "$sdk" -iframework "$sdk/System/iOSSupport/System/Library/Frameworks" \
    -fobjc-arc -I"$src" -include "$here/folder-probe.h" -c "$src/Shared/ArtworkManager/SGFolderCovers.m" -o "$out/folders.o"
xcrun clang -target "$target" -isysroot "$sdk" -iframework "$sdk/System/iOSSupport/System/Library/Frameworks" \
    "$out/fields.o" -L"$(dirname "$(xcrun --find swiftc)")/../lib/swift/maccatalyst" -L"$sdk/usr/lib/swift" \
    -fobjc-arc -Wno-deprecated-declarations -I"$src" -I"$src/Redesigned/Library" -I"$out" "$here/action-check.m" \
    "$src/Redesigned/Library/SGRLikedArtwork.m" "$src/Redesigned/Kit/SGRDrawnCover.m" "$here/../playlist/cover-stubs.m" \
    "$src/Core/SGGlass.m" "$src/Core/SGLog.m" "$src/Core/SGViewTree.m" "$src/Redesigned/Kit/SGRGlass.m" "$src/Redesigned/Kit/SGRTokens.m" \
    "$src/Core/SGVisualMode.m" "$src/Redesigned/Kit/SGRModeCover.m" \
    "$src/Core/SGLegacyGlass.m" "$src/Core/SGGlassTouch.m" "$src/Redesigned/Kit/SGRRestyle.m" \
    "$out/SGFolderMenu.m" -I"$src/Shared/ContextMenu" "$out/folders.o" \
    "$out/SGFolderRows.m" "$out/FolderRows.gen.m" -I"$src/Shared/ArtworkManager" \
    "$src/Shared/AnimatedArtwork/SGCoverMedia.m" -framework PhotosUI -framework UniformTypeIdentifiers \
    -framework ImageIO -framework AVFoundation -framework CoreMedia -framework CoreVideo \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework Foundation \
    "$here/../catalyst-start.c" -o "$APP/Contents/MacOS/library"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>library</string>
<key>CFBundleIdentifier</key><string>com.retrine.library.action</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
</dict></plist>
PLIST
sh "$here/../catalyst-scene.sh" "$APP" LibraryActionDelegate
codesign -f -s - "$APP"
mkdir "$out/native" "$out/redesigned"
sh "$here/../launch-catalyst.sh" "$APP" "PASS Library checks: Native" \
    --env "FOLDER_FIXTURE_ROOT=$out/native" --env LIBRARY_NATIVE=1
sh "$here/../launch-catalyst.sh" "$APP" "PASS Library checks: Redesigned" \
    --env "FOLDER_FIXTURE_ROOT=$out/redesigned" --env LIBRARY_NATIVE=0
