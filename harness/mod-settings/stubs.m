// What Mod Settings' main page links to and reads, stood in for: every page is an empty page of its own
// name, the values beside the chevrons are what a fresh install reads, and the update check does nothing.
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Shared/TrackColors/TrackColorSettings.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"
#import "Shared/Fonts/Fonts.h"
#import "App/SGFontPreview.h"
#import "App/RedesignHelp.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Sing/Sing.h"
#import "Redesigned/Kit/SGRBridges.h"
#import "Redesigned/Kit/SGRField.h"
#import "Redesigned/Kit/SGRHeaderInfo.h"
#import "Redesigned/Player/Player.h"
#import "App/About/About.h"
#import "Shared/AnimatedArtwork/SGAlbumCovers.h"
#import "Shared/Gestures/TapActions.h"
#import "Shared/Navigation/BarTabs.h"
#import "Shared/Navigation/StartPage.h"
#import "Shared/AnimatedArtwork/SGArtistLogos.h"
#import "../shared/no-profile-storage.h"
UIViewController *SGRArtworkManager(void) { return nil; }
UIViewController *SGRFolderCoverManager(void) { return nil; }
NSString *SGArtworkCount(void) { return @"0"; }
NSDictionary *SGAlbumLogoRevisions(NSError **error) { return @{}; }
BOOL SGArtistLogosUsage(NSUInteger *count, uint64_t *bytes, NSError **error) { *count = 0; *bytes = 0; return YES; }
SGArtistLogoClearResult SGArtistLogosRemoveAll(NSError **error) { return SGArtistLogoClearComplete; }
void SGAlbumCoverUsage(void (^done)(NSUInteger, uint64_t, NSError *)) { done(2, 4000, nil); }
BOOL SGAlbumCoverRemoveAll(NSError **error) { return YES; }

// The page previews' cards read the player and the artwork the redesign publishes; with no player here, they are
// never told anything, and the preview draws its placeholder instead.
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) {}
void SGPlayerRememberSpeedPitchChanged(BOOL on) {}
SPTPlayerState *SGPlayerState(void) { return nil; }
NSString *SGURIString(id uri) { return nil; }
UIImage *SGPlaceholderArtwork(UIColor *tint) { return nil; }
NSNotificationName const SGRFieldColorDidChangeNotification = @"harness.sgr.fieldcolor";
NSNotificationName const SGRLyricsTextDidChangeNotification = @"harness.sgr.lyricsText";
NSNotificationName const SGRNowPlayingArtworkDidChangeNotification = @"harness.sgr.artwork";
UIImage *SGRNowPlayingArtwork(NSString **trackURI, NSString **identity) { return nil; }
BOOL SGRPageFullCover(NSString *key) { return NO; }

extern BOOL SGHarnessWarning;

static UIViewController *blank(NSString *title) {
    return [[SGModPage alloc] initWithTitle:title intro:nil sections:@[] footer:nil];
}

#define PAGE(name) UIViewController *name(void) { return blank(@#name); }
PAGE(SGAdsSettingsPage) PAGE(SGAutoMixSettingsPage)
UIViewController *SGDSPSettingsPage(void) {
    SGPage *page = [SGPage new];
    page.title = @"Audio effects";
    return page;
}
UIViewController *SGAllFlagsPage(void) {
    SGPage *page = [SGPage new];
    page.title = @"All flags";
    return page;
}
PAGE(SGHeadGesturesSettingsPage) PAGE(SGLabsPage)
PAGE(SGListeningStatsPage) PAGE(SGLiveActivitySettingsPage) PAGE(SGLockScreenWidgetPage) PAGE(SGNavbarSettingsPage)
PAGE(SGNowPlayingBarSettingsPage) PAGE(SGQueueSettingsPage) PAGE(SGRAlbumSettingsPage) PAGE(SGRArtistSettingsPage)
PAGE(SGRNavbarSettingsPage)
// The bar's tabs, for the Double tap and hold page.
static NSArray<NSDictionary *> *shownTabs(void) {
    return @[@{SGBarTabKeyID: @"tab:home", SGBarTabKeyTitle: @"Home"}, @{SGBarTabKeyID: @"tab:search", SGBarTabKeyTitle: @"Search"}];
}
NSArray<NSDictionary *> *SGNavbarShownTabs(void) { return shownTabs(); }
NSArray<NSDictionary *> *SGRNavbarShownTabs(void) { return shownTabs(); }
void SGRefreshTabBar(void) {}
void SGRRefreshTabBar(void) {}
void SGTapActionsChanged(void) {}
void SGTapPerform(NSString *place, SGTapKind kind) {}
void SGStartPageGiveUp(void) {}
PAGE(SGLocalFilesSettingsPage)
PAGE(SGAlbumSettingsPage) PAGE(SGArtistSettingsPage) PAGE(SGPlaylistSettingsPage)
PAGE(SGPodcastsSettingsPage)
PAGE(SGRHomeSettingsPage)
PAGE(SGVibrationsSettingsPage)
UIViewController *SGSingSettingsPage(void) {
    SGModRow *part = SGSearchIdentified(SGStatRow(SGL(@"settings.karaoke.part.title", @"Your part"), nil), SGKeySingPart);
    return [[SGModPage alloc] initWithTitle:SGL(@"settings.karaoke.title", @"Karaoke") intro:nil sections:@[SGSection(nil, @[part])] footer:nil];
}
UIViewController *SGStageSettingsPage(BOOL linksToKaraoke) {
    SGModRow *venue = SGSearchIdentified(SGStatRow(SGL(@"settings.stage.venue", @"Venue"), nil), SGKeyStageVenue);
    return [[SGModPage alloc] initWithTitle:SGL(@"settings.stage.title", @"Stage") intro:nil sections:@[SGSection(nil, @[venue])] footer:nil];
}
UIViewController *SGRPlayerSettingsPage(NSArray *more) { return blank(@"SGRPlayerSettingsPage"); }
UIViewController *SGRLyricsSettingsPage(NSString *title, NSArray<SGModSection *> *sections) {
    return [[SGModPage alloc] initWithTitle:title intro:nil sections:sections footer:nil];
}
// Redesigned/Lyrics/LyricsStylesSettings.m, whose cards play the real karaoke view: a blank page here.
PAGE(SGRLyricsStylesSettingsPage)
PAGE(SGLicensesPage) PAGE(SGUpdatePage) PAGE(SGReportListPage)

// AboutSettings.m builds the real Mod rows; their external actions stay offline here.
NSString *SGSpotifyVersion(void) { return @"9.1.90"; }
NSString *SGUpdateStatus(void) { return @"up to date"; }
NSString *SGUpdateVersion(void) { return nil; }
BOOL SGBuildIsBeta(void) { return NO; }
NSArray<SGUpdateChange *> *SGWhatsNewChanges(void) { return @[]; }
void SGShowOnboarding(void) {}
UIView *SGRHomePreviewFeed(void) { return nil; }
UIButton *SGOnboardingButton(NSString *title) {
    UIButton *button = [UIButton buttonWithConfiguration:UIButtonConfiguration.filledButtonConfiguration primaryAction:nil];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    return button;
}
void SGShowWhatsNew(void) {}
void SGShowRedesignHelp(void) {}
void SGExportSettings(void) {}
void SGImportSettings(UIViewController *presenter) {}
void SGShareDiagnostics(UIViewController *presenter) {}
void SGAutoMixApply(BOOL on) {}
void SGLosslessLowerQuality(BOOL lower) {}
void SGAudioQualitySettingChanged(void) {}
BOOL SGGeminiForgetKey(void) { return YES; }
BOOL SGClaudeForgetKey(void) { return YES; }
NSURL *SGHarnessStorageURI;
BOOL SGOpenSpotifyURI(NSURL *uri) { SGHarnessStorageURI = uri; return YES; }
SGModRow *SGNativeVideoSwitchRow(void) { return SGHideRow(@"Switch to video", nil, @"spotifyglass.hideVideoSwitch"); }
BOOL SGOpenAIForgetKeys(void) { return YES; }
BOOL SGDJElevenForget(void) { return YES; }
BOOL SGDeepLForgetKey(void) { return YES; }
BOOL SGSpicyLyricsForgetKey(void) { return YES; }
BOOL SGDeezerForgetKey(void) { return YES; }
BOOL SGSponsorBlockForgetUserIDs(void) { return YES; }
void SGLyricsTranslationServiceSettingsChanged(void) {}
NSString *SGKaraokePlayingTrack(void) { return nil; }
NSNotificationName const SGLyricsDidReloadNotification = @"harness.lyrics.reload";

#define ROW(name) SGModRow *name(void) { return SGPageRow(@#name, ^UIViewController *{ return nil; }); }
ROW(SGGeminiKeyRow) ROW(SGGlassLyricsRow) ROW(SGLockScreenLyricsRow) ROW(SGLyricsMeaningsRow)
ROW(SGSpicyLyricsKeyRow) ROW(SGDeezerARLRow)
ROW(SGClaudeKeyRow) ROW(SGOpenAIKeyRow)
void SGLockScreenStarWillChange(void) {}
void SGKaraokeReaderWillChange(void) {}
ROW(SGLyricsTranslationLanguageRow) ROW(SGLyricsWordTimingRow) ROW(SGRLyricsTextSizesRow)
NSArray<SGModRow *> *SGLyricsDelayRows(void) { return @[SGStatRow(@"General delay", ^NSString *{ return @"0 ms"; })]; }
ROW(SGBingTranslateRow) ROW(SGDeepLKeyRow) ROW(SGGoogleTranslateRow) ROW(SGLyricsCulturalNotesRow)
ROW(SGLyricsFuriganaRow) ROW(SGLyricsJapaneseReadingRow) ROW(SGLyricsLanguageRulesRow) ROW(SGLyricsPiPRow)
ROW(SGLyricsAlphabetRow)
SGModRow *SGDeleteSavedLyricsRow(dispatch_block_t open) { return SGActionRow(@"Delete saved lyrics", nil, open); }
ROW(SGLyricsPronunciationNotationRow) ROW(SGRAutoTranslationOrderRow) ROW(SGRAutoTranslationRow)
ROW(SGRLyricsKeepAwakeRow) ROW(SGRLyricsFullRateRow) ROW(SGSavedTranslationsRow) ROW(SGSimplifyTitlesRow) ROW(SGTranslateEverySongRow)
ROW(SGRLyricsHideRow) ROW(SGRLyricsKeepMicRow) ROW(SGRLyricsBehindMicRow)
ROW(SGTranslateTitlesRow) ROW(SGPlanLabelRow)
ROW(SGAppBackgroundRow)
// Shared/LyricsTranslation/AIServices.m: API keys adds the shared timeout at its top level.
SGModRow *SGLyricsAIThinkingRow(SGLyricsAI service) { return [SGModRow new]; }
SGModRow *SGLyricsAITimeoutRow(void) { return [SGModRow new]; }
NSString *SGLyricsAIName(SGLyricsAI service) { return @[@"Gemini", @"Claude", @"OpenAI"][service]; }
SGModRow *SGLyricsAIServiceRow(SGLyricsAI service) {
    return SGSearchIdentified(SGPageRow(SGLyricsAIName(service), ^UIViewController *{ return nil; }),
                              @[@"page.lyrics.gemini", @"page.lyrics.claude", @"page.lyrics.openai"][service]);
}
// Shared/LyricsTranslation/LyricsTranslation.m: its two switches, as a fresh install has them.
NSArray<SGModRow *> *SGOnDeviceTranslatorRows(void) {
    NSArray *rows = @[SGSwitchRow(@"Translate on iPhone", @"Apple's Translate in the lyrics' translate menu and automatic translation",
                                  SGKeyLyricsTranslateOnDevice),
                      SGSwitchRow(@"Apple Intelligence", @"Apple Intelligence in the lyrics' translate menu and automatic translation",
                                  SGKeyLyricsAppleIntelligence)];
    for (SGModRow *row in rows) row.changed = ^(BOOL on) {};
    return rows;
}
SGModSection *SGPlaybackRulesSection(SGModRow *artists, SGModRow *songs) { return SGSection(nil, @[artists, songs]); }
SGModSection *SGDJSettingsSection(void) { return SGSection(nil, @[]); }
SGModSection *SGVitrineDJSettingsSection(void) { return SGSection(nil, @[]); }
NSArray *SGDJMatchSettingsSections(void) { return @[]; }
SGModSection *SGDJLabsSection(void) { return nil; }
SGModSection *SGSponsorBlockSettingsSection(void) { return SGSection(nil, @[]); }
SGModSection *SGRPlayerButtonsSection(void) { return SGSection(nil, @[]); }
BOOL SGRLibraryPinnedRowAvailable(void) { return NO; }
void SGRLibraryRestorePinLayout(void) {}
void SGMotionCacheBytes(void (^done)(uint64_t bytes)) { done(0); }
void SGMotionCacheClear(void (^done)(BOOL complete)) { done(YES); }
SGAppFont SGAppFontChosen(void) { return SGAppFontSpotify; }
SGModSection *SGAppFontSection(UIView<SGFontPreview> *preview) { return SGSection(nil, @[]); }
@implementation SGFontPreview
@synthesize refreshFonts;
- (void)showFont:(UIFont *(^)(CGFloat size, BOOL bold))make {}
@end
@implementation SGTrackColorPage @end
UIViewController *SGStudioAppearancePage(NSArray<SGModSection *> *sections, NSString *note, SGModRow *wash) {
    return [[SGTrackColorPage alloc] initWithTitle:SGL(@"settings.appearance.title", @"Appearance")
                                             intro:nil sections:sections footer:note];
}
NSArray<SGModSection *> *SGNativeAppearanceSections(void) { return @[]; }
NSArray<SGModSection *> *SGRAppearanceSections(void) { return @[]; }
NSArray<SGModSection *> *SGLyricsSourcesSections(BOOL namingSource) { return @[]; }
NSArray<SGModSection *> *SGNativePlayerScreenSections(void) { return @[]; }
NSArray<NSDictionary *> *SGBlockedArtists(void) { return @[]; }
NSArray<NSDictionary *> *SGPlayingArtists(void) { return @[]; }
NSString *const SGArtistURI = @"uri", *const SGArtistName = @"name";
BOOL SGArtistBlocked(NSString *uri) { return NO; }
void SGBlockArtist(NSDictionary *artist) {}
void SGUnblockArtist(NSString *uri) {}
NSDictionary<NSString *, NSArray<NSString *> *> *SGBlockedSongs(void) { return @{}; }
void SGSetSongBlocked(NSString *uri, NSString *title, NSString *artist, BOOL blocked) {}

NSArray<NSString *> *SGDSPAmbientSoundNames(void) { return @[@"Rain"]; }
NSUInteger SGHarnessReads;
NSString *SGDSPSummary(void) { SGHarnessReads++; return @"Off"; }
NSString *SGLiveActivitySummary(void) { return @"Off"; }
NSString *SGListeningStatsSummary(void) { return @"On"; }
BOOL SGMusicHapticsOn(void) { return NO; }
BOOL SGMusicHapticsInBackground(void) { return NO; }
NSString *SGAutoMixSummary(void) { return @"Off"; }
NSString *SGSingSummary(void) { return @"Off"; }
BOOL SGSingOSSupported(void) { return YES; }
BOOL SGStageOn(void) { return NO; }
SGRPlayerBackgroundKind SGRPlayerBackground(void) { return SGRPlayerBackgroundStill; }
NSArray<NSString *> *SGRPlayerPrimaryBackgroundNames(void) { return @[@"Still"]; }
NSString *SGRLyricsLookSummary(void) { SGHarnessReads++; return @"Apple Music"; }

BOOL SGCheckForUpdate(BOOL force) { return NO; }
void SGWatchForUpdates(void) {}
void SGRefreshCaptureReport(void) {}
// Signing.m is the real one: its row stays away while the harness's own signature is sound, and its
// "Signed until" row shows once the .app holds an embedded.mobileprovision (README).
BOOL SGOnboardingShowing(void) { return NO; }
// Environment.m's red row, as a phone with EeveeSpotify injected too shows it.
NSArray<SGModRow *> *SGEnvironmentWarningRows(void) {
    if (!SGHarnessWarning) return @[];
    return @[SGWarningRow(@"EeveeSpotify is injected too", @"Tap to see what that changes", ^{})];
}
// The Lyrics page's Romanized lyrics row (Shared/Lyrics/Romanise.m).
SGModRow *SGLyricsRomanisedRow(void) { return SGOptionRow(@"Romanized lyrics", nil, @"spotifyglass.harness.romanised"); }
// The lock screen's source order row (MotionSources.m), for AnimatedArtworkSettings.m.
SGModRow *SGMotionSourcesRow(void) { return SGStatRow(@"Sources", ^NSString *{ return @"Canvas, Apple Music"; }); }
// The lock screen's background rows (LyricsBackgroundSettings.m), empty here.
NSArray<SGModRow *> *SGLyricsBackgroundRows(NSString *prefix) { return @[]; }
