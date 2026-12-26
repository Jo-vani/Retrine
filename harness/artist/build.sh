#!/bin/sh
set -e
CACHE_KEY=""
if [ -n "${HARNESS_APP_CACHE:-}" ] && [ -z "${HARNESS_HEADER_SOURCE:-}" ] \
    && [ -z "${HARNESS_ARTIST_SECTIONS_SOURCE:-}" ] \
    && [ -z "${HARNESS_HEADER_INFO_SOURCE:-}" ] \
    && [ -z "${HARNESS_EDITOR_SOURCE:-}" ]; then
    CACHE_KEY="$HARNESS_APP_CACHE/ArtistHarness.app"
fi
SRC=$(cd "$(dirname "$0")/../../tweak/Sources" && pwd)
OUT=${HARNESS_BUILD_DIR:-$(dirname "$0")/build}
rm -rf "$OUT"
if [ -n "$CACHE_KEY" ] && [ -d "$CACHE_KEY" ]; then
    mkdir -p "$OUT"
    cp -cR "$CACHE_KEY" "$OUT/ArtistHarness.app" 2>/dev/null || { rm -rf "$OUT/ArtistHarness.app"; cp -R "$CACHE_KEY" "$OUT/ArtistHarness.app"; }
    echo "cached $OUT/ArtistHarness.app"
    exit 0
fi
mkdir -p "$OUT/gen" "$OUT/ArtistHarness.app"

for f in Redesigned/Artist/ArtistField.x Redesigned/Artist/ArtistHeader.x Redesigned/Artist/ArtistSections.x Shared/ArtistProfile/SGArtistFollow.x Redesigned/Home/HomeHeadings.x Redesigned/Kit/SGRHeaderAppearance.x Redesigned/Kit/SGRPageLayout.x Redesigned/Kit/SGRScrolledTitle.x; do
    name=$(basename "$f" .x)
    source="$SRC/$f"
    if [ "$name" = ArtistHeader ] && [ -n "${HARNESS_HEADER_SOURCE:-}" ]; then source="$HARNESS_HEADER_SOURCE"; fi
    if [ "$name" = ArtistSections ] && [ -n "${HARNESS_ARTIST_SECTIONS_SOURCE:-}" ]; then
        source="$HARNESS_ARTIST_SECTIONS_SOURCE"
    fi
    "${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$source" > "$OUT/gen/$name.m"
done

SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
SWIFT_TARGET=$(uname -m)-apple-ios17.0-simulator
xcrun swiftc -target "$SWIFT_TARGET" -sdk "$SDK" -parse-as-library -emit-object -wmo -module-name RetrineFields \
    "$SRC/Shared/AlbumQueue/AlbumPage.swift" "$SRC/Redesigned/Artist/ArtistReleaseRow.swift" -o "$OUT/gen/fields.o"
# The release rows' models under Spotify's module names, one module each.
for module in CreatorPages_CreatorPageImpl:creator CreatorPages_ReleasesPageImpl:releases; do
    xcrun swiftc -target "$SWIFT_TARGET" -sdk "$SDK" -parse-as-library -emit-object -module-name "${module%%:*}" \
        "$(dirname "$0")/release-rows-${module##*:}.swift" -o "$OUT/gen/release-rows-${module##*:}.o"
done
HEADER_INFO="$SRC/Redesigned/Kit/SGRHeaderInfo.m"
HEADER_INFO=${HARNESS_HEADER_INFO_SOURCE:-$HEADER_INFO}
set --
if [ -n "${HARNESS_EDITOR_SOURCE:-}" ]; then set -- "-DHARNESS_EDITOR_SOURCE=\"$HARNESS_EDITOR_SOURCE\""; fi
xcrun -sdk iphonesimulator clang -target $(uname -m)-apple-ios17.0-simulator -fobjc-arc -g -O0 \
    -I"$SRC" -I"$SRC/Redesigned/Artist" -I"$SRC/Redesigned/Home" -I"$OUT/gen" -isysroot "$SDK" \
    -Wno-deprecated-declarations "$@" \
    "$(dirname "$0")/main.m" "$(dirname "$0")/../scene.m" "$(dirname "$0")/stubs.m" "$(dirname "$0")/../tabbar/touch.m" -framework IOKit \
    "$OUT"/gen/*.m "$OUT"/gen/*.o "$SRC/Redesigned/Artist/ArtistHiddenReleases.m" \
    "$SRC/Redesigned/Artist/ArtistDiscography.m" "$SRC/Redesigned/Artist/ArtistReleaseOverrides.m" \
    "$SRC/Shared/LocalFiles/LocalMusicIndex.m" "$SRC/Shared/LocalFiles/LocalMusicCache.m" \
    "$SRC/Shared/SpotifyMetadata/SGSpotifyReleases.m" "$SRC/Redesigned/Artist/ReleaseCard.m" \
    "$SRC/Core/SGVisualMode.m" "$SRC/Redesigned/Kit/SGRModeCover.m" \
    -L"$(dirname "$(xcrun --find swiftc)")/../lib/swift/iphonesimulator" -L"$SDK/usr/lib/swift" \
    "$SRC/Redesigned/Kit/SGRPlayingBarsView.m" "$(dirname "$0")/../shared/bars-player.m" \
    "$SRC"/Core/SGLog.m "$SRC"/Core/SGPrefs.m "$SRC"/Core/SGViewTree.m "$SRC"/Core/SGGlass.m \
    "$SRC/Core/SGLegacyGlass.m" "$SRC/Core/SGGlassTouch.m" \
    "$SRC"/Core/SGBackdrop.m "$SRC"/Core/SGFlagForce.m "$SRC"/Core/SGUIMode.m "$SRC"/Core/SGLocalize.m "$SRC"/Settings/SGPageStyle.m "$SRC/../../harness/shared/settings-bars.m" \
    "$SRC"/Redesigned/Kit/SGRPalette.m "$SRC"/Redesigned/Kit/SGRField.m "$SRC"/Redesigned/Kit/SGRFlow.m "$SRC"/Redesigned/Kit/SGRFluid.m "$SRC"/Redesigned/Kit/SGRFluidGPU.m "$SRC"/Shared/AnimatedArtwork/SGMotionCatalog.m "$SRC"/Shared/AnimatedArtwork/SGMotionStore.m "$SRC"/Shared/AnimatedArtwork/SGMotionTicket.m \
    "$SRC/Shared/TrackColors/TrackInk.m" \
    "$SRC"/Shared/Lyrics/LyricsLanguage.m -framework NaturalLanguage -Wl,-dead_strip \
    "$SRC"/Redesigned/Kit/SGRGlass.m "$SRC"/Redesigned/Kit/SGRGlyph.m "$SRC"/Redesigned/Kit/SGRRestyle.m \
    "$SRC"/Redesigned/Kit/SGRActionRow.m "$SRC"/Redesigned/Kit/SGRDownload.m "$HEADER_INFO" "$SRC"/Redesigned/Kit/SGRHeroVeil.m "$SRC"/Redesigned/Kit/SGRStretchHero.m \
    "$SRC"/Redesigned/Kit/SGRSideways.m \
    "$SRC"/Redesigned/Kit/SGRedesign.m "$SRC"/Redesigned/Kit/SGRHeaderClip.m -I"$SRC/Redesigned/Kit" \
    "$SRC"/Redesigned/Artist/ArtistPhotoShape.m "$SRC"/Redesigned/Artist/ArtistLogoEffect.m "$SRC"/Redesigned/Artist/ArtistLogoEffectHost.m \
    "$SRC"/Redesigned/Artist/ArtistArtwork.m "$SRC"/Shared/AnimatedArtwork/SGMotionClip.m "$SRC"/Shared/AdBlock/Protobuf.m \
    "$SRC"/Redesigned/Artist/ArtistLogoBinding.m "$(dirname "$0")/logo-editor-fixture.m" \
    "$SRC"/Redesigned/Kit/SGRLogoPicture.m "$SRC"/Redesigned/Kit/SGRLogoMotion.m "$SRC"/Redesigned/Kit/SGRLogoTrim.m \
    "$SRC"/Redesigned/ArtworkStudio/SGRArtworkBinding.m \
    "$SRC"/Shared/AnimatedArtwork/SGArtistLogos.m "$SRC"/Shared/AnimatedArtwork/SGArtistLogoMedia.m \
    "$SRC"/Shared/AnimatedArtwork/SGFanart.m "$SRC"/Shared/AnimatedArtwork/SGFanartKey.m "$SRC"/Core/SGKeychain.m -framework Security \
    "$SRC"/Shared/ArtworkManager/SGArtworkStudio.m "$SRC"/Shared/ArtworkManager/SGArtworkRender.m \
    "$SRC"/Shared/ArtworkManager/SGArtworkItems.m "$SRC"/Shared/ArtworkManager/SGFolderCovers.m "$SRC"/Shared/AnimatedArtwork/SGCoverMedia.m \
    -framework PhotosUI -framework UniformTypeIdentifiers -framework ImageIO -lz \
    "$SRC"/Redesigned/Kit/SGRRollingDigits.m "$SRC"/Redesigned/Kit/SGRRefinements.m "$SRC"/Redesigned/Kit/SGRCoverRead.m \
    -framework UIKit -framework QuartzCore -framework Metal -framework CoreMotion -framework CoreGraphics -framework CoreImage -framework Foundation -framework Symbols -framework CoreText -framework AVFoundation -framework CoreMedia -framework CoreVideo -framework Vision \
    "$SRC/Core/SGFolderLimit.m" "$SRC/Shared/AnimatedArtwork/SGCatalogStore.m" \
    "$SRC/Core/SGDataRoot.m" -o "$OUT/ArtistHarness.app/ArtistHarness"

cat > "$OUT/ArtistHarness.app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>ArtistHarness</string>
<key>CFBundleIdentifier</key><string>com.vojta.artistharness</string>
<key>CFBundleName</key><string>ArtistHarness</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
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
    CACHE_TMP="$HARNESS_APP_CACHE/.ArtistHarness.app.$$"
    rm -rf "$CACHE_TMP"
    if cp -cR "$OUT/ArtistHarness.app" "$CACHE_TMP" 2>/dev/null || { rm -rf "$CACHE_TMP"; cp -R "$OUT/ArtistHarness.app" "$CACHE_TMP"; }; then
        if [ ! -e "$CACHE_KEY" ]; then
            mv "$CACHE_TMP" "$CACHE_KEY"
        else
            rm -rf "$CACHE_TMP"
        fi
    else
        rm -rf "$CACHE_TMP"
    fi
fi
echo "built $OUT/ArtistHarness.app"
