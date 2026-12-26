#!/bin/bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=$(cd "$HERE/../../tweak/Sources" && pwd)
OUT=$(mktemp -d "${TMPDIR:-/tmp}/retrine-theme.XXXXXX")
trap 'rm -rf "$OUT"' EXIT
SDK=$(xcrun --sdk macosx --show-sdk-path)
APP="$OUT/Theme.app"
mkdir -p "$APP/Contents/MacOS"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Theme</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIdentifier</key><string>com.retrine.theme-check</string>
<key>CFBundleVersion</key><string>1</string>
<key>UIApplicationSceneManifest</key><dict>
<key>UIApplicationSupportsMultipleScenes</key><false/>
<key>UISceneConfigurations</key><dict>
<key>UIWindowSceneSessionRoleApplication</key><array><dict>
<key>UISceneDelegateClassName</key><string>ThemeScene</string>
</dict></array></dict></dict>
</dict></plist>
PLIST
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Redesigned/Theme/SGRTheme.x" > "$OUT/SGRTheme.m"
printf '\nid FixturePaint(UIView *view) { return [bindings objectForKey:view]; }\n' >> "$OUT/SGRTheme.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Redesigned/Theme/LookPages.x" > "$OUT/LookPages.m"
sed -n '/^void SGRSkinDraw(/,/^}/p' "$SRC/Redesigned/Theme/SkinView.m" >> "$OUT/LookPages.m"
sed -n '/^BOOL SGRPictureIsRound(/,/^}/p' "$SRC/Redesigned/Library/LibraryPinnedRow.x" >> "$OUT/LookPages.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Redesigned/Navbar/SearchField.x" > "$OUT/SearchField.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Redesigned/Search/SearchPage.x" > "$OUT/SearchPage.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Redesigned/Search/SearchResultColor.x" > "$OUT/SearchResultColor.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Redesigned/Home/HomeHeadings.x" > "$OUT/HomeHeadings.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Redesigned/Kit/SGRAmoled.x" > "$OUT/SGRAmoled.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Redesigned/Kit/SGRRepaint.x" > "$OUT/SGRRepaint.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Shared/AppBackground/SGAppBackground.x" > "$OUT/SGAppBackground.m"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Redesigned/Kit/SGRAccent.x" > "$OUT/SGRAccent.m"
sed -n -e '/^void SGRPlayerPlaceGlyph(/,/^}/p' \
    -e '/^static const CGFloat kBarFillAlpha =/,/^static char kBarKey,/{ /^static char kBarKey,/!p; }' \
    "$SRC/Redesigned/Player/PlayerControls.x" > "$OUT/bar-colors.inc"
sed -n '/^static const CGFloat kMoreGlyphSize =/,/^}/p' "$SRC/Redesigned/Player/PlayerMenu.m" >> "$OUT/bar-colors.inc"
sed -n '/^static __weak UIView \*sg_cardGlass;/,/^}/p' "$SRC/Redesigned/NowPlayingBar/NowPlayingBar.x" >> "$OUT/bar-colors.inc"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$SRC/Redesigned/Library/LibraryRows.x" > "$OUT/LibraryRows.gen.m"
sed -n -e '/^static NSString \*const kSortID =/p' -e '/^static NSString \*const kViewID =/p' -e '/^static NSString \*const kChipsID =/p' \
    -e '/^static NSString \*const kClearChipMarker =/p' \
    -e '/^static UICollectionView \*chipsIn(/,/^}/p' -e '/^static UIView \*liveIn(/,/^}/p' \
    -e '/^static BOOL selectedChip(/,/^static BOOL filterOn(/{ /^static BOOL filterOn(/!p; }' \
    "$SRC/Redesigned/Library/LibraryMenu.m" > "$OUT/library-layers.inc"
sed -n -e '/^static void paintHeaderLayers(/,/^static void reconcileLibraryInset(/{ /^static void reconcileLibraryInset(/!p; }' \
    -e '/^UIView \*SGRLibraryRootHeaderIn(/,/^}/p' \
    -e '/^UIView \*SGRLibraryPageAbove(/,/^}/p' \
    -e '/^static void backRootChips(/,/^}/p' "$SRC/Redesigned/Library/LibraryHeader.x" >> "$OUT/library-layers.inc"
sed -n -e '/^static BOOL isHomeCardLabel(UIView \*label);/p' -e '/^static BOOL isHomeCardLabel(UIView \*label) {/,/^}/p' \
    -e '/^static void themeShelfLabels(/,/^}/p' \
    "$SRC/Redesigned/Home/HomeCards.x" > "$OUT/home-labels.inc"
sed -n -e '/^#import /p' -e '/^static const CGFloat kCardShare =/p' -e '/^static const CGFloat kFooter/p' \
    -e '/^static __weak UICollectionView \*sg_largeShelf;/p' \
    -e '/^static char kPartsKey,/,/^BOOL SGRHomeInTopPicks(/{ /^BOOL SGRHomeInTopPicks(/!p; }' \
    "$SRC/Redesigned/Home/HomeTopPicks.x" > "$OUT/LargeCard.m"
sed -n -e '/^@interface SGRTrackInk :/,/^SGRArtworkField \*SGRPageFieldOn(/{ /^SGRArtworkField \*SGRPageFieldOn(/!p; }' \
    -e '/^static NSDictionary \*noActions(/,/^}/p' \
    -e '/^static void runOnMainSyncOrAsync(/,/^}/p' \
    -e '/^@interface SGRFieldVeil :/,/^@end/p' -e '/^@implementation SGRFieldVeil /,/^@end/p' \
    "$SRC/Redesigned/Kit/SGRField.m" > "$OUT/track-ink.inc"
xcrun clang -target $(uname -m)-apple-ios17.0-macabi -fobjc-arc -O0 -isysroot "$SDK" -Wl,-dead_strip \
    -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" -I"$SRC" -I"$SRC/Redesigned/Kit" -I"$SRC/Redesigned/Theme" \
    -DUIAccessibilityIsReduceTransparencyEnabled=FixtureSolid -DUIAccessibilityDarkerSystemColorsEnabled=FixtureContrast \
    -I"$OUT" -I"$SRC/Redesigned/Library" -I"$SRC/Redesigned/Home" "$HERE/check.m" "$OUT/SGRTheme.m" "$OUT/SearchField.m" \
    -I"$SRC/Redesigned/Search" "$OUT/SearchPage.m" "$OUT/SearchResultColor.m" "$HERE/../search/result-motion.m" \
    "$OUT/HomeHeadings.m" "$OUT/LargeCard.m" "$OUT/SGRAmoled.m" "$OUT/SGRAccent.m" \
    "$SRC/Shared/LikedSongs/LikedMarks.m" "$SRC/Redesigned/Kit/SGRRestyle.m" "$SRC/Redesigned/Kit/SGRRollingDigits.m" \
    "$SRC/Shared/TrackColors/TrackInk.m" "$SRC/Shared/TrackColors/TrackColors.m" \
    "$SRC/Shared/TrackColors/TrackColorSettings.m" \
    "$HERE/../catalyst-start.c" "$SRC/Redesigned/Kit/SGRRefinements.m" "$SRC/Redesigned/Kit/SGRPress.m" \
    "$OUT/SGRRepaint.m" "$OUT/SGAppBackground.m" -I"$SRC/Shared/AppBackground" \
    "$SRC/Shared/AppBackground/SGAppBackgroundView.m" "$SRC/Shared/AppBackground/SGAppBackgroundStore.m" \
    "$SRC/Shared/AppBackground/SGAppBackgroundSettings.m" "$SRC/Shared/AppBackground/SGAppBackgroundPhoto.m" \
    "$SRC/Core/SGDataRoot.m" -framework ImageIO -framework PhotosUI \
    "$SRC/Redesigned/Kit/SGRHeaderInfo.m" "$SRC/Redesigned/Kit/SGRActionRow.m" "$SRC/Redesigned/Kit/SGRDownload.m" \
    "$SRC/Redesigned/Kit/SGRSideways.m" \
    "$SRC/Redesigned/Kit/SGRStretchHero.m" "$SRC/Redesigned/Kit/SGRHeroVeil.m" \
    "$SRC/Redesigned/Theme/SGRThemeStore.m" "$SRC/Redesigned/Theme/SGRThemePalette.m" "$SRC/Redesigned/Theme/SGRThemeSettings.m" \
    "$SRC/Redesigned/Theme/SkinPictures.m" \
    "$OUT/LookPages.m" "$SRC/Redesigned/Theme/AppLook.m" "$SRC/Redesigned/Theme/LookKit.m" \
    "$SRC/Redesigned/Theme/LookTextures.m" "$SRC/Redesigned/Theme/SkinTextures.m" \
    "$SRC/Redesigned/Kit/SGRPalette.m" "$SRC/Redesigned/Kit/SGRAccentContext.m" \
    "$SRC/Redesigned/Library/SGRLikedArtwork.m" "$SRC/Redesigned/Kit/SGRDrawnCover.m" "$SRC/Shared/Navigation/TabIcons.m" \
    "$SRC/Redesigned/Kit/SGRAccentSheet.m" "$SRC/Native/Appearance/AccentSheet.m" \
    "$SRC/Redesigned/Kit/SGRSurface.m" "$SRC/Redesigned/Kit/SGRGlass.m" "$SRC/Redesigned/Kit/SGRGlyph.m" \
    "$SRC/Settings/SGPageStyle.m" "$SRC/Settings/SGPage.m" "$SRC/Settings/SGRestartBar.m" "$SRC/Settings/SGModPage.m" "$SRC/Settings/SGPictureCell.m" "$SRC/Settings/SGGlowSwitch.m" \
    "$SRC/Settings/SGSettingsSearch.m" "$SRC/Settings/SGSettingsIndex.m" \
    "$SRC/Core/SGPrefs.m" "$SRC/Core/SGLog.m" "$SRC/Core/SGFlagForce.m" "$SRC/Core/SGTopController.m" "$SRC/Core/SGLocalize.m" \
    "$SRC/Core/SGVisualMode.m" "$SRC/Redesigned/Kit/SGRModeCover.m" "$SRC/Core/SGAccentWash.m" "$SRC/Core/SGPageWash.m" \
    "$SRC/Core/SGViewTree.m" "$SRC/Core/SGGlass.m" "$SRC/Core/SGGlassTouch.m" "$HERE/../glass-choices/legacy-renderer.m" \
    "$SRC/Shared/ContextMenu/MenuLayout.m" "$SRC/Shared/AudioEffects/AudioEffectsPresets.m" "$SRC/Shared/AudioEffects/AudioEffectsSettings.m" \
    -DSG_VERSION=\"test\" -framework OSLog -framework UniformTypeIdentifiers -framework Symbols \
    -framework UIKit -framework CoreImage -framework CoreText -framework QuartzCore -framework CoreGraphics -framework Foundation \
    -o "$APP/Contents/MacOS/Theme"
codesign -f -s - "$APP"
sh "$HERE/../launch-catalyst.sh" "$APP" 'theme: Spotify pick plus Light launch uses the clamped accent' --args themed-launch
sh "$HERE/../launch-catalyst.sh" "$APP" 'theme: retained pages and cell reuse passed' --args navigation
sh "$HERE/../launch-catalyst.sh" "$APP" 'theme: retained pages and cell reuse passed' --args navigation look
sh "$HERE/../launch-catalyst.sh" "$APP" 'theme: bright, dark, saturated, coverless, cleared and stale artwork passed'
