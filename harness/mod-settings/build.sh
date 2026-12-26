#!/bin/sh
# Builds the Mod Settings harness for the simulator: App/ModSettings.x run through Logos, App/Pages.m and the
# AboutSettings.m and Settings/ framework as they are in the tweak, stubs.m for other pages and actions.
set -e
SRC=$(cd "$(dirname "$0")/../../tweak/Sources" && pwd)
OUT=${OUT:-$(dirname "$0")/build}
rm -rf "$OUT"; mkdir -p "$OUT/gen" "$OUT/ModSettingsHarness.app"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/App/ModSettings.x" > "$OUT/gen/ModSettings.m"

SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
set --
if [ "${PIXIE_HARNESS:-0}" = 1 ]; then
    HERE=$(cd "$(dirname "$0")" && pwd)
    python3 -B "$HERE/../pixie-settings/objects" "$OUT"
    set -- -DSG_CLOVER=1 -DSG_PIXIE_HARNESS=1 -Wl,-export_dynamic "$HERE/clover-stubs.m" "$HERE/../pixie-settings/main.m"
fi
xcrun -sdk iphonesimulator clang -target $(uname -m)-apple-ios17.0-simulator -fobjc-arc -g -O0 \
    "$@" \
    -I"$SRC" -I"$SRC/App" -I"$SRC/Redesigned/Playlist" -I"$SRC/Redesigned/Search" -isysroot "$SDK" -Wall -Werror -Wno-deprecated-declarations -DSG_VERSION=\"1.0.0-harness\" \
    "$(dirname "$0")/main.m" "$(dirname "$0")/background-check.m" "$(dirname "$0")/information-check.m" "$(dirname "$0")/prompt-check.m" "$(dirname "$0")/search-pull-check.m" "$(dirname "$0")/../tabbar/touch.m" "$(dirname "$0")/../scene.m" "$(dirname "$0")/stubs.m" \
    "$OUT"/gen/ModSettings.m "$SRC"/App/RootHeader.m "$SRC"/App/Onboarding/LayoutChoice.m \
    "$(dirname "$0")/playback-probe.m" "$SRC"/App/About/Signing.m "$SRC"/App/About/AboutSettings.m "$SRC"/Shared/AnimatedArtwork/AnimatedArtworkSettings.m \
    "$SRC/Shared/AnimatedArtwork/SGFanartKey.m" "$SRC/Core/SGKeychain.m" \
    "$SRC"/Shared/AnimatedArtwork/SGLyricsClipPicture.m "$SRC"/Shared/LockScreenLyrics/SGLyricsClip.m \
    "$SRC"/Shared/LockScreenLyrics/SGLyricsClipDrawing.m "$SRC"/Shared/LyricsBackground/LyricsBackground.m \
    "${APP_ICON_SOURCE:-$SRC/Shared/AppIcon/AppIcon.m}" "$SRC"/Shared/ArtistBlock/ArtistBlockSettings.m \
    "$SRC"/Shared/LocalFiles/LocalAudioImport.m \
    "$SRC"/Shared/Gestures/GesturesSettings.m "$SRC"/Shared/Gestures/GestureZones.m "$SRC"/Shared/Gestures/GestureHold.m \
    "$SRC"/Shared/Gestures/TapActionsSettings.m "$SRC"/Shared/Gestures/TapActionStore.m "$SRC"/Shared/Navigation/BarTabs.m "$SRC"/Shared/Navigation/StockNavbar.m \
    "$SRC"/Settings/SGPage.m "$SRC/Settings/SGRestartBar.m" "${PAGE_STYLE_SOURCE:-$SRC/Settings/SGPageStyle.m}" "$SRC"/Settings/SGModPage.m "$SRC/Settings/SGPictureCell.m" "$SRC/Redesigned/Kit/SGRMiniatures.m" "$SRC"/Settings/SGSettingsSearch.m "$SRC"/Settings/SGSettingsIndex.m \
    "$SRC"/Settings/SGGlowSwitch.m \
    "$SRC"/Redesigned/Playlist/PlaylistSettings.m "$SRC"/Redesigned/Search/SearchSettings.m "$SRC"/Redesigned/Library/LibrarySettings.m \
    "$SRC"/Redesigned/Library/SGRLikedArtwork.m "$SRC"/Redesigned/Kit/SGRDrawnCover.m "$SRC"/Shared/Navigation/TabIcons.m \
    "$SRC"/Native/Home/HomeSettings.m "$SRC"/Native/Home/HomeGradientChoices.m \
    "$SRC"/Redesigned/Kit/SGRPagePreview.m "$SRC"/Redesigned/Kit/SGRDiscView.m "$SRC"/Redesigned/Kit/SGRTokens.m "$SRC"/Redesigned/Kit/SGRPalette.m \
    "$SRC"/Redesigned/Kit/SGRAccentContext.m "$SRC"/Redesigned/Theme/SGRThemeStore.m "$SRC"/Core/SGTopController.m \
    "$SRC"/Core/SGLog.m "$SRC"/Core/SGPrefs.m "$SRC"/Core/SGLocalize.m "$SRC"/Core/SGGlass.m "$SRC"/Core/SGViewTree.m "$SRC"/Core/SGFlagForce.m "$SRC"/Core/SGUIMode.m \
    "$SRC/Core/SGAccentWash.m" \
    "$SRC/Core/SGLegacyGlass.m" "$SRC/Core/SGGlassTouch.m" \
    "${PROMPT_SOURCE:-$SRC/Shared/LyricsTranslation/TranslationPrompt.m}" \
    -framework UIKit -framework IOKit -framework QuartzCore -framework CoreGraphics -framework CoreImage -framework Foundation -framework Security \
    -framework AVFoundation -framework CoreMedia -framework CoreVideo -framework CoreText -framework Accelerate \
    -o "$OUT/ModSettingsHarness.app/ModSettingsHarness"

cat > "$OUT/ModSettingsHarness.app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>ModSettingsHarness</string>
<key>CFBundleIdentifier</key><string>com.retrine.modsettingsharness</string>
<key>CFBundleName</key><string>ModSettingsHarness</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>UIUserInterfaceStyle</key><string>Dark</string>
<key>CFBundleIcons</key><dict><key>CFBundleAlternateIcons</key><dict>
  <key>Night_Café</key><dict><key>CFBundleIconFiles</key><array><string>Night_Café</string></array></dict>
  <key>Fixture</key><dict><key>CFBundleIconFiles</key><array><string>Fixture</string></array></dict>
  <key>Moon_Café</key><dict><key>CFBundleIconFiles</key><array><string>Moon_Café</string></array></dict>
</dict></dict>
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
# The mod's translations, inside the app where cyan puts them in the IPA: launch with -AppleLanguages '(ko)' to read them.
cp -R "$SRC/../layout/Library/Application Support/Retrine.bundle" "$OUT/ModSettingsHarness.app/"
echo "built $OUT/ModSettingsHarness.app"
