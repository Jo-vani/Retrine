#!/bin/bash
# Real appearance row builders and history, with settings/picker UI replaced by row data doubles.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=$(cd "$HERE/../../tweak/Sources" && pwd)
OUT=$(mktemp -d /tmp/retrine-appearance-rows.XXXXXX)
trap 'rm -rf "$OUT"' EXIT
SDK=$(xcrun --sdk macosx --show-sdk-path)
cat > "$OUT/local-notification.m" <<'EOF'
#import "Shared/LocalFiles/LocalMusicStore.h"
NSNotificationName const SGLocalMusicFilesDidChangeNotification = @"spotifyglass.localFiles.importsDidChange";
EOF
xcrun clang -target $(uname -m)-apple-ios17.0-macabi -fobjc-arc -O0 -isysroot "$SDK" \
    -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" -I"$SRC" \
    "$HERE/rows-check.m" "$SRC/App/Pages.m" "$SRC/App/Appearance/Studio.m" "$SRC/Shared/AppIcon/AppIcon.m" -Wl,-dead_strip \
    "$SRC/Core/SGAccentWash.m" \
    "$SRC/Shared/LocalFiles/LocalAudioImport.m" "$OUT/local-notification.m" \
    "$SRC/Native/Appearance/AppearanceSettings.m" "$SRC/Native/Appearance/AccentHistory.m" \
    "$SRC/Native/Player/PlayerSettings.m" \
    "$SRC/Shared/TrackColors/TrackColors.m" "$SRC/Shared/TrackColors/TrackColorSettings.m" \
    "$SRC/Redesigned/Kit/SGRAppearanceSettings.m" "$SRC/Redesigned/Kit/SGRAccentSwatches.m" "$SRC/Redesigned/Kit/SGRAccentHistory.m" \
    "$SRC/Shared/ContextMenu/MenuLayout.m" "$SRC/Shared/ContextMenu/MenuSection.m" \
    "$SRC/Core/SGGlass.m" "$SRC/Core/SGGlassTouch.m" "$HERE/../glass-choices/legacy-renderer.m" \
    "$SRC/Redesigned/Kit/SGRGlass.m" "$SRC/Redesigned/Kit/SGRRefinements.m" "$SRC/Core/SGViewTree.m" \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework Foundation -o "$OUT/check"
"$OUT/check"
