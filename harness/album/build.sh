#!/bin/sh
set -e
# HARNESS_SRC selects another copy of the sources.
CACHE_KEY=""
if [ -n "${HARNESS_APP_CACHE:-}" ] && [ -z "${HARNESS_SRC:-}" ]; then
    CACHE_KEY="$HARNESS_APP_CACHE/AlbumHarness.app"
fi
SRC=${HARNESS_SRC:-$(cd "$(dirname "$0")/../../tweak/Sources" && pwd)}
OUT=${HARNESS_BUILD_DIR:-$(dirname "$0")/build}
rm -rf "$OUT"
if [ -n "$CACHE_KEY" ] && [ -d "$CACHE_KEY" ]; then
    mkdir -p "$OUT"
    cp -cR "$CACHE_KEY" "$OUT/AlbumHarness.app" 2>/dev/null || { rm -rf "$OUT/AlbumHarness.app"; cp -R "$CACHE_KEY" "$OUT/AlbumHarness.app"; }
    echo "cached $OUT/AlbumHarness.app"
    exit 0
fi
mkdir -p "$OUT/gen" "$OUT/AlbumHarness.app"

# SGRAmoled.x: the redesign's AMOLED rule paints the page as the phone does (a low grey field shows black).
for f in Shared/Fonts/Fonts.x Shared/AlbumQueue/AlbumQueueMenu.x Redesigned/Album/AlbumField.x Redesigned/Album/AlbumHeader.x Redesigned/Album/AlbumRows.x Redesigned/Album/AlbumSections.x \
         Redesigned/Kit/SGRAmoled.x Redesigned/Kit/SGRHeaderAppearance.x Redesigned/Kit/SGRPageLayout.x; do
    name=$(basename "$f" .x)
    "${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/$f" > "$OUT/gen/$name.m"
done

SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
xcrun -sdk iphonesimulator clang -target $(uname -m)-apple-ios17.0-simulator -fobjc-arc -g -O0 \
    -I"$SRC" -I"$SRC/Redesigned/Album" -I"$SRC/Shared/AlbumQueue" -I"$OUT/gen" -isysroot "$SDK" \
    -Wno-deprecated-declarations \
    "$(dirname "$0")/main.m" "$(dirname "$0")/../scene.m" "$(dirname "$0")/stubs.m" \
    "$OUT"/gen/*.m \
    "$SRC/Shared/AlbumQueue/AlbumQueueContext.m" "$SRC/Shared/GlassNotice/SGGlassNotice.m" \
    "$SRC/Shared/ContextMenu/MenuLayout.m" "$SRC/Shared/ContextMenu/SGRContextMenuRows.m" \
    "$SRC/Redesigned/Kit/SGRPlayingBarsView.m" "$(dirname "$0")/../shared/bars-player.m" \
    "$SRC/Redesigned/Kit/SGRDiscView.m" "$SRC/Redesigned/Kit/SGRDrawnCover.m" "$SRC/Shared/Navigation/TabIcons.m" \
    "$SRC/Redesigned/Album/ShowPage.m" "$SRC/Redesigned/Album/AlbumLocalRows.m" \
    "$SRC/Shared/SpotifyMetadata/SGShowCover.m" "$SRC/Shared/SpotifyMetadata/SGSpotifyShowCover.m" \
    "$SRC"/Core/SGLog.m "$SRC"/Core/SGPrefs.m "$SRC"/Core/SGViewTree.m "$SRC"/Core/SG*Glass*.m "$SRC"/Core/SGFileHash.m \
    "$SRC"/Core/SGBackdrop.m "$SRC"/Core/SGFlagForce.m "$SRC"/Core/SGUIMode.m "$(dirname "$0")/../page-style-with-presenter-stubs.m" \
    "$SRC/Core/SGVisualMode.m" "$SRC/Redesigned/Kit/SGRModeCover.m" \
    "$SRC"/Redesigned/Kit/SGRTokens.m "$SRC"/Redesigned/Kit/SGRPalette.m "$SRC"/Redesigned/Kit/SGRField.m "$SRC"/Redesigned/Kit/SGRFlow.m "$SRC"/Redesigned/Kit/SGRFluid.m "$SRC"/Redesigned/Kit/SGRFluidGPU.m "$SRC"/Shared/AnimatedArtwork/SGMotionCatalog.m "$SRC"/Shared/AnimatedArtwork/SGMotionStore.m "$SRC"/Shared/AnimatedArtwork/SGMotionTicket.m \
    "$SRC/Shared/TrackColors/TrackInk.m" \
    "$SRC"/Shared/Lyrics/LyricsLanguage.m -framework NaturalLanguage -Wl,-dead_strip \
    "$SRC"/Redesigned/Kit/SGRGlass.m "$SRC"/Redesigned/Kit/SGRGlyph.m "$SRC"/Redesigned/Kit/SGRRestyle.m "$SRC"/Redesigned/Kit/SGRPass.m \
    "$SRC"/Redesigned/Kit/SGRActionRow.m "$SRC"/Redesigned/Kit/SGRDownload.m "$SRC"/Redesigned/Kit/SGRHeaderInfo.m "$SRC"/Redesigned/Kit/SGRHeroVeil.m "$SRC"/Redesigned/Kit/SGRStretchHero.m \
    "$SRC"/Redesigned/Kit/SGRSideways.m "$SRC"/Redesigned/Kit/SGRWide.m \
    "$SRC"/Redesigned/Kit/SGRedesign.m "$SRC"/Redesigned/Album/AlbumCredits.m "$SRC"/Shared/Fonts/FontLibrary.m "$SRC"/Core/SGLocalize.m \
    "$SRC"/Redesigned/Album/AlbumPlays.m "$SRC"/Redesigned/Album/AlbumPlaysText.m "$SRC"/Redesigned/Album/AlbumSpotifyCounts.m "$SRC"/Redesigned/Kit/SGRCoverViewer.m "$SRC"/Shared/ListeningStats/SGPlayLog.m \
    "$SRC"/Shared/SpotifyMetadata/SGSpotifyCounts.m \
    "$SRC"/Redesigned/Album/AlbumNotes.m "$SRC"/Redesigned/Album/AlbumCountdown.m "$SRC"/Shared/AnimatedArtwork/SGMotionClip.m "$SRC"/Shared/AdBlock/Protobuf.m \
    "$SRC"/Redesigned/Album/AlbumPlaysPlace.m "$SRC"/Redesigned/Kit/SGRRollingDigits.m "$SRC"/Redesigned/Kit/SGRRefinements.m \
    "$SRC"/Redesigned/Kit/SGRCoverRead.m "$SRC"/Redesigned/Kit/SGRHeaderClip.m -I"$SRC/Redesigned/Kit" \
    "$SRC"/Redesigned/Album/AlbumCoverMenu.m -framework PhotosUI -framework UniformTypeIdentifiers \
    -framework UIKit -framework QuartzCore -framework Metal -framework CoreGraphics -framework CoreImage -framework Foundation -framework Symbols -framework CoreText -framework AVFoundation -framework CoreMedia -framework CoreVideo -framework Vision \
    "$SRC/Core/SGFolderLimit.m" "$SRC/Shared/AnimatedArtwork/SGCatalogStore.m" \
    "$SRC/Core/SGDataRoot.m" -o "$OUT/AlbumHarness.app/AlbumHarness"

cat > "$OUT/AlbumHarness.app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>AlbumHarness</string>
<key>CFBundleIdentifier</key><string>com.vojta.albumharness</string>
<key>CFBundleName</key><string>AlbumHarness</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>
<key>UISupportedInterfaceOrientations</key><array><string>UIInterfaceOrientationPortrait</string><string>UIInterfaceOrientationLandscapeRight</string></array>
<key>UIUserInterfaceStyle</key><string>Dark</string>
<key>UILaunchScreen</key><dict/>
<key>UIApplicationSceneManifest</key><dict>
  <key>UIApplicationSupportsMultipleScenes</key><false/>
  <key>UISceneConfigurations</key><dict>
    <key>UIWindowSceneSessionRoleApplication</key><array><dict>
      <key>UISceneConfigurationName</key><string>Default</string>
      <key>UISceneDelegateClassName</key><string>SGRHarnessScene</string>
    </dict></array>
  </dict>
</dict>
</dict></plist>
PLIST
if [ -n "$CACHE_KEY" ] && [ ! -e "$CACHE_KEY" ]; then
    mkdir -p "$HARNESS_APP_CACHE"
    CACHE_TMP="$HARNESS_APP_CACHE/.AlbumHarness.app.$$"
    rm -rf "$CACHE_TMP"
    if cp -cR "$OUT/AlbumHarness.app" "$CACHE_TMP" 2>/dev/null || { rm -rf "$CACHE_TMP"; cp -R "$OUT/AlbumHarness.app" "$CACHE_TMP"; }; then
        if [ ! -e "$CACHE_KEY" ]; then
            mv "$CACHE_TMP" "$CACHE_KEY"
        else
            rm -rf "$CACHE_TMP"
        fi
    else
        rm -rf "$CACHE_TMP"
    fi
fi
echo "built $OUT/AlbumHarness.app"
