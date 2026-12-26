#!/bin/sh
set -e
# The sources of the checkout this harness sits in, unless SRC names others.
OUT=${OUT:-$(dirname "$0")/build}
rm -rf "$OUT"
. "$(dirname "$0")/../app-cache.sh"
restore_app "$OUT/AddTabHarness.app" "${SRC:-}"
SRC=${SRC:-$(cd "$(dirname "$0")/../../tweak/Sources" && pwd)}
mkdir -p "$OUT/gen" "$OUT/AddTabHarness.app"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Shared/Navigation/Links.x" > "$OUT/gen/Links.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Redesigned/Navbar/TabBarLegacy.x" > "$OUT/gen/TabBarLegacy.m"

SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
xcrun -sdk iphonesimulator clang -target $(uname -m)-apple-ios17.0-simulator -fobjc-arc -g -O0 \
    -I"$SRC" -I"$SRC/Shared/Navigation" -isysroot "$SDK" -Wno-deprecated-declarations \
    "$(dirname "$0")/main.m" "$(dirname "$0")/stubs.m" "$OUT/gen/Links.m" "$OUT/gen/TabBarLegacy.m" \
    -I"$SRC/Redesigned/Navbar" "$SRC/Redesigned/Navbar/TabBarLens.m" \
    "$(dirname "$0")/../tabbar/touch.m" \
    "$SRC"/Shared/Navigation/AddTabSheet.m "$SRC"/Shared/Navigation/TabIcons.m "$SRC"/Shared/Navigation/LinkURL.m "$SRC"/Shared/Navigation/InboundLinks.m \
    "$SRC"/Redesigned/Navbar/NavbarSettings.m "$SRC"/Redesigned/Navbar/NavbarLayout.m \
    "$SRC"/Redesigned/NowPlayingBar/NowPlayingBarSettings.m "$SRC"/Redesigned/Kit/SGRMiniatures.m \
    "$SRC"/Redesigned/Navbar/TabBarColor.m "$SRC"/Redesigned/Kit/SGRBackdropLuma.m \
    "$SRC"/Redesigned/Kit/SGRAccentSwatches.m "$SRC"/Redesigned/Kit/SGRAccentHistory.m "$SRC"/Redesigned/Kit/SGRAccentSheet.m \
    "$SRC"/Shared/Navigation/StockNavbar.m "$SRC"/Shared/Navigation/BarTabs.m "$SRC"/Shared/Navigation/StartPageSettings.m \
    "$SRC"/Shared/Gestures/TapActionStore.m "$SRC"/Shared/Gestures/TapActionsSettings.m "$SRC"/Shared/Gestures/GestureZones.m \
    "$SRC"/Redesigned/Kit/SGRMotionPolicy.m \
    "$SRC"/Redesigned/Kit/SGRPagePreview.m "$SRC"/Redesigned/Kit/SGRPalette.m "$SRC"/Redesigned/Kit/SGRTokens.m \
    "$SRC"/Settings/SGPage.m "$SRC/Settings/SGRestartBar.m" "$SRC"/Settings/SGPageStyle.m \
    "$SRC"/Settings/SGModPage.m "$SRC/Settings/SGPictureCell.m" "$SRC"/Settings/SGSettingsSearch.m "$SRC"/Settings/SGSettingsIndex.m "$SRC"/Settings/SGGlowSwitch.m \
    "$SRC"/Settings/SGSourcesPage.m "$SRC"/Settings/SGMarquee.m "$SRC"/Redesigned/Kit/SGRGlass.m "$SRC"/Redesigned/Kit/SGRPress.m "$SRC"/Redesigned/Kit/SGRHeroVeil.m \
    "$SRC"/Core/SGLog.m "$SRC"/Core/SGPrefs.m "$SRC"/Core/SGLocalize.m "$SRC"/Core/SGViewTree.m "$SRC"/Core/SG*Glass*.m \
    "$SRC"/Core/SGBackdrop.m "$SRC"/Core/SGFlagForce.m "$SRC"/Core/SGUIMode.m \
    "$SRC/Core/SGVisualMode.m" \
    -framework UIKit -framework IOKit -framework QuartzCore -framework CoreGraphics -framework CoreImage -framework Foundation \
    -o "$OUT/AddTabHarness.app/AddTabHarness"
# The mod's translations, inside the app where cyan puts them in the IPA; main() picks their language per check.
cp -R "$SRC/../layout/Library/Application Support/Retrine.bundle" "$OUT/AddTabHarness.app/"

# iOS 27 ends an app without a scene delegate at launch, so the scene is named here.
cat > "$OUT/AddTabHarness.app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>AddTabHarness</string>
<key>CFBundleIdentifier</key><string>com.retrine.addtabharness</string>
<key>CFBundleName</key><string>AddTabHarness</string>
<key>CFBundleVersion</key><string>1</string>
<key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>UIUserInterfaceStyle</key><string>Dark</string>
<key>UILaunchScreen</key><dict/>
<key>UIApplicationSceneManifest</key><dict>
  <key>UIApplicationSupportsMultipleScenes</key><false/>
  <key>UISceneConfigurations</key><dict>
    <key>UIWindowSceneSessionRoleApplication</key><array><dict>
      <key>UISceneConfigurationName</key><string>Default</string>
      <key>UISceneDelegateClassName</key><string>SGHarnessScene</string>
    </dict></array>
  </dict>
</dict>
</dict></plist>
PLIST
codesign -f -s - "$OUT/AddTabHarness.app" >/dev/null 2>&1
cache_app "$OUT/AddTabHarness.app"
echo "built $OUT/AddTabHarness.app"
