// Blocking Gates 2 & 3 (F4 scene-aware layout, karaoke, thumbnail, glass and reconciliation):
// Exercises real SGViewTree.m + SGRKaraokeView.m + Redesigned/Lyrics/LyricsPage.x + PlayerLyricLine.x + PlayerLyrics.x slice.
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Shared/Fonts/Fonts.h"
#import "Shared/Player/PlayerEvents.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/PlayerVoice.h"
#import "Shared/Player/PlayerSettings.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsPiP/LyricsPiP.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"
#import "Shared/Sing/Sing.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Kit/SGRRepaint.h"
#import "Redesigned/Player/Player.h"
#import "Redesigned/Player/PlayerCoverSlot.h"
#import "Redesigned/Player/PlayerLyricLine.h"
#import "progress-line-stub.inc"
#import "Redesigned/Lyrics/SGRKaraokeView.h"
#import "Redesigned/Lyrics/AutoTranslation.h"
#import "Redesigned/Lyrics/LyricsLook.h"
#import "Redesigned/Lyrics/LyricsText.h"
#import "Redesigned/Lyrics/LyricCardPicker.h"
#import "Settings/SGModPage.h"
#import "../harness-fail.h"
#import "../dispatch-clock.h"

#pragma mark - Spy counters & stubs

static NSString *g_trackURI;
static NSMutableDictionary<NSString *, NSArray<SGKaraokeLine *> *> *g_linesByTrack;
static NSMutableDictionary<NSString *, UIImage *> *g_artByTrack;
static NSMutableDictionary<NSString *, NSDictionary<NSString *, NSString *> *> *g_savedTranslations;
static BOOL g_wideHost;
static BOOL g_lyricLineOffMode;
static CFTimeInterval g_transitionEnds;
static NSInteger g_positionMs = 1000;
static __weak UIView *g_showingCover;
static __weak UIView *g_trackedLine;
static __weak UIView *g_trackedKaraoke;
static __weak UIView *g_trackedPreview;
static __weak UIImageView *g_trackedThumbImageView;

static NSInteger g_lineLabelMeasurements;
static NSInteger g_lineSuperLayout;
static NSInteger g_lineSetNeedsLayout;
static NSInteger g_hostSetNeedsLayout;
static NSInteger g_karaokeSetNeedsLayout;
static NSInteger g_previewSetNeedsLayout;
static NSInteger g_npvOrigLayout;
static NSInteger g_fullscreenOrigLayout;
static NSInteger g_glassForCalls;
static NSInteger g_shapeGlassCalls;
static CGRect g_lastGlassFrame;
static NSInteger g_artworkReads;
static NSInteger g_thumbWrites;
static NSInteger g_replaceCalls;
static NSInteger g_answerPreviewCalls;
static NSInteger g_reserveCoverCalls;
static NSInteger g_emptyStripCalls;
static NSInteger g_lyricsChangedCalls;
static NSInteger g_setOpenCalls;
static BOOL g_lastSetOpen;
static NSInteger g_setAloneCalls;
static NSInteger g_refreshSideCalls;
static NSInteger g_requestLyricsCalls;
static NSString *g_lastRequestedTrack;
static NSInteger g_karaokeMeasureDispatches;
static BOOL g_holdKaraokeCompletions;
static NSMutableArray<dispatch_block_t> *g_heldKaraokeMainBlocks;
static dispatch_group_t g_karaokeWorkGroup;

static void resetCounters(void) {
    g_lineLabelMeasurements = 0;
    g_lineSuperLayout = 0;
    g_lineSetNeedsLayout = 0;
    g_hostSetNeedsLayout = 0;
    g_karaokeSetNeedsLayout = 0;
    g_previewSetNeedsLayout = 0;
    g_npvOrigLayout = 0;
    g_fullscreenOrigLayout = 0;
    g_glassForCalls = 0;
    g_shapeGlassCalls = 0;
    g_lastGlassFrame = CGRectNull;
    g_artworkReads = 0;
    g_thumbWrites = 0;
    g_replaceCalls = 0;
    g_answerPreviewCalls = 0;
    g_reserveCoverCalls = 0;
    g_emptyStripCalls = 0;
    g_lyricsChangedCalls = 0;
    g_setOpenCalls = 0;
    g_setAloneCalls = 0;
    g_refreshSideCalls = 0;
    g_requestLyricsCalls = 0;
    g_lastRequestedTrack = nil;
    g_karaokeMeasureDispatches = 0;
}

extern void sg_gate_setLyricsState(BOOL open, BOOL wide, UIView *host, UIImageView **outCover);
extern BOOL sg_gate_isLyricsOpen(void);
extern void sg_gate_clearLyricsHost(void);

static __weak UIView *leavingPage;
void SGRPlayerMorphLeavingPage(UIView *player) { leavingPage = player; }

dispatch_time_t sg_gate_clockTime(dispatch_time_t base, int64_t ns) { return HarnessTime(base, ns); }
void sg_gate_clockAfter(dispatch_time_t when, dispatch_queue_t queue, dispatch_block_t block) { HarnessAfter(when, queue, block); }

void sg_gate_karaokeAsync(dispatch_queue_t queue, dispatch_block_t block) {
    if (!g_karaokeWorkGroup) g_karaokeWorkGroup = dispatch_group_create();
    if (queue == dispatch_get_main_queue()) {
        if (g_holdKaraokeCompletions) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!g_heldKaraokeMainBlocks) g_heldKaraokeMainBlocks = [NSMutableArray array];
                [g_heldKaraokeMainBlocks addObject:[block copy]];
            });
            return;
        }
        dispatch_group_async(g_karaokeWorkGroup, queue, block);
        return;
    }
    g_karaokeMeasureDispatches++;
    dispatch_group_async(g_karaokeWorkGroup, queue, block);
}

static void drainKaraokeWork(void) {
    if (!g_karaokeWorkGroup) return;
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
    while (dispatch_group_wait(g_karaokeWorkGroup, DISPATCH_TIME_NOW) != 0 && deadline.timeIntervalSinceNow > 0) {
        [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
    }
    HARNESS_CHECK(dispatch_group_wait(g_karaokeWorkGroup, DISPATCH_TIME_NOW) == 0);
    // Flush any already-queued main callbacks.
    __block BOOL flushed = NO;
    dispatch_async(dispatch_get_main_queue(), ^{ flushed = YES; });
    while (!flushed && deadline.timeIntervalSinceNow > 0) {
        [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
    }
    HARNESS_CHECK(flushed);
}

static NSArray<UIView *> *karaokeRowViews(SGRKaraokeView *karaoke);

static void awaitKaraokeRows(SGRKaraokeView *karaoke) {
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
    while (karaokeRowViews(karaoke).count == 0 && deadline.timeIntervalSinceNow > 0) {
        [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
    }
    drainKaraokeWork();
    HARNESS_CHECK(karaokeRowViews(karaoke).count > 0);
}

static void waitForHeldKaraokeCompletion(void) {
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
    while (g_heldKaraokeMainBlocks.count == 0 && deadline.timeIntervalSinceNow > 0) {
        [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
    }
    HARNESS_CHECK(g_heldKaraokeMainBlocks.count > 0);
}

static void releaseHeldKaraokeCompletions(void) {
    NSArray<dispatch_block_t> *blocks = [g_heldKaraokeMainBlocks copy];
    [g_heldKaraokeMainBlocks removeAllObjects];
    for (dispatch_block_t b in blocks) b();
}

void sg_gate_recordReplace(void) { g_replaceCalls++; }
void sg_gate_recordAnswerPreview(void) { g_answerPreviewCalls++; }
void sg_gate_recordSetOpen(BOOL open, BOOL animated) { g_setOpenCalls++; g_lastSetOpen = open; }
void sg_gate_recordSetAlone(BOOL alone, BOOL animated) { g_setAloneCalls++; }
void sg_gate_recordRefreshSide(BOOL animated) { g_refreshSideCalls++; }
BOOL sg_gate_isWideIn(UIView *host) { return g_wideHost && host.bounds.size.width >= 600; }
BOOL sg_gate_lyricsAvailable(void) { return g_trackURI.length && g_linesByTrack[g_trackURI].count > 0; }
static BOOL djPlaying;
BOOL SGVitrineDJPlays(void) { return djPlaying; }

#pragma mark - PlayerState & Lyrics stubs

@implementation SPTPlayerTrack
- (NSURL *)URI { return (NSURL *)g_trackURI; }
- (NSString *)trackTitle { return @"Title"; }
- (NSString *)artistName { return @"Artist"; }
@end

@implementation SPTPlayerState
- (SPTPlayerTrack *)track { return g_trackURI.length ? [SPTPlayerTrack new] : nil; }
- (BOOL)isPaused { return NO; }
- (BOOL)isPlaying { return YES; }
- (double)playbackSpeed { return 1.0; }
- (double)position { return g_positionMs / 1000.0; }
- (double)positionAsOfTimestamp { return g_positionMs / 1000.0; }
@end

static NSHashTable<id<SGPlayerStateObserver>> *g_playerStateObservers;
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) {
    if (!observer) return;
    if (!g_playerStateObservers) g_playerStateObservers = [NSHashTable weakObjectsHashTable];
    [g_playerStateObservers addObject:observer];
}

__weak UIView *sgr_lyricsPageRoot = nil;

static NSMutableDictionary<NSString *, id> *g_prefs;
static NSMutableDictionary<NSString *, id> *gatePrefs(void) {
    if (!g_prefs) g_prefs = [NSMutableDictionary dictionary];
    return g_prefs;
}

BOOL SGRedesignedUI(void) { return YES; }
BOOL SGRedesignAvailable(void) { return YES; }
BOOL SGNativeUI(void) { return NO; }
SGAppFont SGAppFontDrawn(void) { return SGAppFontSystem; }
BOOL SGEnabled(NSString *key) { return [gatePrefs()[key] boolValue]; }
void SGSetEnabled(NSString *key, BOOL enabled) { gatePrefs()[key] = @(enabled); }
BOOL SGFlag(NSString *key, BOOL fallback) {
    id v = gatePrefs()[key];
    if (v) return [v boolValue];
    if ([key isEqualToString:SGRKeyLyricsTranslation]) return YES;
    return fallback;
}
NSInteger SGInt(NSString *key, NSInteger fallback) {
    id v = gatePrefs()[key];
    return v ? [v integerValue] : fallback;
}
void SGSetInt(NSString *key, NSInteger value) { gatePrefs()[key] = @(value); }
double SGDouble(NSString *key, double fallback) {
    id v = gatePrefs()[key];
    return v ? [v doubleValue] : fallback;
}
void SGSetDouble(NSString *key, double value) { gatePrefs()[key] = @(value); }
NSString *SGString(NSString *key) { return gatePrefs()[key]; }
void SGSetString(NSString *key, NSString *value) { gatePrefs()[key] = value; }
BOOL SGHidden(NSString *key) {
    if ([key isEqualToString:SGRKeyPlayerLyricLine]) return !getenv("SG_GATE_LINE_OFF");
    return NO;
}
NSString *SGLyricsGeminiLanguage(void) { return @"en"; }
NSString *SGLyricsTranslationLanguage(void) { return @"en"; }

NSNotificationName const SGLyricsOffsetsDidChangeNotification = @"gate.offsets";
NSNotificationName const SGLyricsPinDidChangeNotification = @"gate.pin";
NSNotificationName const SGLyricsDidReloadNotification = @"gate.reload";
NSNotificationName const SGLyricsSourceChosenNotification = @"gate.sourceChosen";
NSNotificationName const SGLyricsTranslationSavedNotification = @"gate.trSaved";
NSNotificationName const SGLyricsTranslationsDidChangeNotification = @"gate.trsChanged";
NSNotificationName const SGLyricsTranslationServiceSettingsDidChangeNotification = @"gate.trSvcSettings";
NSNotificationName const SGLyricsWordTimingDidChangeNotification = @"gate.wordTiming";
NSNotificationName const SGLyricsAIResultDidChangeNotification = @"gate.aiResult";
NSNotificationName const SGRQueueSheetPlacedNotification = @"gate.queuePlaced";
NSNotificationName const SGKaraokeLinesKeptNotification = @"gate.karaokeKept";
NSNotificationName const SGLyricsTranslationSettingsDidChangeNotification = @"gate.trSettings";
NSNotificationName const SGLyricsTranslationDidChangeNotification = @"gate.trChanged";
NSNotificationName const SGPlayerSpeedDidChangeNotification = @"gate.speed";
NSNotificationName const SGRNowPlayingArtworkDidChangeNotification = @"gate.artworkChanged";
NSNotificationName const SGLocalFileEditsDidChangeNotification = @"gate.localEdits";
NSNotificationName const SGSingChangedNotification = @"gate.singChanged";
NSNotificationName const SGSingButtonDidChangeNotification = @"gate.singButton";
NSString *const SGPlayerTransitionNotification = @"gate.playerTransition";
NSString *const SGPlayerTransitionEndedNotification = @"gate.playerTransitionEnded";
CFTimeInterval SGPlayerRenderHoldEnds(void) { return g_transitionEnds; }

void SGPlayFeedback(NSInteger feedback) {}
void SGRPlayFeedback(NSInteger feedback) {}
void SGRPlayerMotionLineMoved(void) {}
void SGRPlayerOpenPreviewLyrics(UIView *preview) {}
SGModRow *SGShownRow(NSString *title, NSString *subtitle, NSString *key) { return nil; }
SGModRow *SGPickRow(NSString *title, NSString *subtitle, NSString *key, NSArray *choices, NSInteger fallback) { return nil; }
void SGPresentDark(UIViewController *controller) {}
UIColor *SGRAccentColor(void) { return nil; }
SPTPlayerState *SGPlayerState(void) { return g_trackURI.length ? [SPTPlayerState new] : nil; }
id SGKaraokePlayer(void) { return nil; }
id SGKaraokeTrackFor(NSString *trackID) { return g_trackURI.length ? [SPTPlayerTrack new] : nil; }
NSString *SGURIString(id uri) { return [uri isKindOfClass:NSString.class] ? uri : nil; }
BOOL SGRPlayerPageOpen(void) { return NO; }
BOOL SGRPlayerOverlayFaded(UIView *view) { return NO; }
BOOL SGRPlayerTwoColumns(void) { return NO; }
BOOL SGRPlayerMotionShowing(void) { return NO; }
void SGRBackdropInkObserve(UIView *view, void (^changed)(void)) {}
UIColor *SGRInkFor(UIView *view, CGFloat alpha, CGFloat lightAlpha, BOOL *plusL) {
    if (plusL) *plusL = NO;
    return [UIColor colorWithWhite:1 alpha:alpha];
}
UIColor *SGRInkPlainColor(UIView *view, CGFloat floorAlpha, CGFloat add) { return [UIColor colorWithWhite:1 alpha:floorAlpha]; }
UIView *SGRFindByIdentifier(UIView *root, NSString *identifier, const void *cacheKey) {
    if ([root.accessibilityIdentifier isEqualToString:identifier]) return root;
    for (UIView *child in root.subviews) {
        UIView *found = SGRFindByIdentifier(child, identifier, cacheKey);
        if (found) return found;
    }
    return nil;
}
void SGRPlayerHoldMargin(UIView *view, CGFloat inset) {}
void SGRPlayerEmptyStripIn(UIView *host) { g_emptyStripCalls++; }
UIView *SGRPlayerShowingCover(void) { return g_showingCover; }
UIView *SGRPlayerCoverList(void) { return nil; }
CGRect SGRPlayerNormalCover(UIView *host, UIView *tilt, CGFloat maxSide) {
    return host && tilt && [tilt isDescendantOfView:host] ? CGRectMake(24, 95, maxSide, maxSide) : CGRectNull;
}
void SGRPlayerReserveCover(UIView *tilt, CGFloat reserve) { g_reserveCoverCalls++; }
BOOL SGRPlayerReservingCover(void) { return NO; }
void SGRPlayerToggleLyrics(void) {}
void SGRPlayerLyricsChanged(void) { g_lyricsChangedCalls++; }
NSString *SGKaraokePlayingTrack(void) { return g_trackURI ?: @""; }
NSArray<SGKaraokeLine *> *SGKaraokeLinesForTrack(NSString *trackID) { return trackID ? g_linesByTrack[trackID] : nil; }
NSInteger SGKaraokePositionMs(void) { return g_positionMs; }
NSInteger SGKaraokeDelayMs(void) { return 0; }
BOOL SGKaraokeLooking(NSString *trackID) { return NO; }
static BOOL sourceActive;
BOOL SGKaraokeLookupEnded(NSString *trackID) { return SGKaraokeLinesForTrack(trackID) != nil; }
BOOL SGLyricsPlaybackRequestsActive(void) { return sourceActive; }
NSNotificationName const SGLyricsPlaybackRequestsDidIdleNotification = @"harness.lyrics.idle";
BOOL SGLyricsLoadFailed(NSString *trackID) { return NO; }
void SGLyricsRetry(NSString *trackID) {}
void SGKaraokeSeek(NSInteger ms) { g_positionMs = ms; }
void SGKaraokeRequestLyrics(NSString *trackID) {
    g_requestLyricsCalls++;
    g_lastRequestedTrack = [trackID copy];
}
double SGPlayerSpeed(void) { return 1.0; }

// Lyrics translation / AI / Sing / PiP / tools stubs for SGRKaraokeView.m
void SGLyricsSyncSavedTranslation(NSString *track, NSString *language, NSArray<SGKaraokeLine *> *lines) {
    NSDictionary<NSString *, NSString *> *saved = g_savedTranslations[track];
    if (!saved) return;
    for (SGKaraokeLine *line in lines) {
        NSString *t = saved[SGKaraokeLineText(line) ?: @""];
        if (t.length) {
            line.translation = t;
            line.translationMade = YES;
        }
    }
}
void SGLyricsLoadTranslation(NSString *track, NSString *language, NSArray<SGKaraokeLine *> *lines,
                             BOOL (^current)(void), void (^done)(void)) {
    if (!current || !current()) return;
    SGLyricsSyncSavedTranslation(track, language, lines);
    if (done) done();
}
void SGLyricsSaveTranslation(NSString *track, NSString *language, NSArray<SGKaraokeLine *> *lines) {}
NSUInteger SGLyricsBeginTranslation(NSString *track, NSString *language) { return 1; }
BOOL SGLyricsTranslationIsCurrent(NSString *track, NSString *language, NSUInteger token) { return YES; }
void SGLyricsEndTranslation(NSString *track, NSString *language, NSUInteger token) {}
void SGLyricsDeleteTranslation(NSString *track, NSString *language) {}
void SGLyricsDeleteTranslationWithCompletion(NSString *track, NSString *language, void (^done)(NSError *)) { if (done) done(nil); }
BOOL SGGeminiKeySet(void) { return NO; }
BOOL SGDeepLKeySet(void) { return NO; }
BOOL SGOpenAIKeySet(void) { return NO; }
BOOL SGClaudeKeySet(void) { return NO; }
void SGLyricsTranslateWithGemini(NSString *trackID, NSArray<SGKaraokeLine *> *lines, NSString *languageTag,
                                 void (^done)(NSArray<NSString *> *, NSString *)) { if (done) done(nil, @"stub"); }
void SGLyricsTranslateWithDeepL(NSString *trackID, NSArray<SGKaraokeLine *> *lines, NSString *languageTag,
                                void (^done)(NSArray<NSString *> *, NSString *)) { if (done) done(nil, @"stub"); }
void SGLyricsTranslateWithGoogle(NSString *trackID, NSArray<SGKaraokeLine *> *lines, NSString *languageTag,
                                 void (^done)(NSArray<NSString *> *, NSString *)) { if (done) done(nil, @"stub"); }
void SGLyricsTranslateWithBing(NSString *trackID, NSArray<SGKaraokeLine *> *lines, NSString *languageTag,
                               void (^done)(NSArray<NSString *> *, NSString *)) { if (done) done(nil, @"stub"); }
void SGLyricsTranslateWithOpenAI(NSString *trackID, NSArray<SGKaraokeLine *> *lines, NSString *languageTag,
                                 void (^done)(NSArray<NSString *> *, NSString *)) { if (done) done(nil, @"stub"); }
void SGLyricsTranslateWithClaude(NSString *trackID, NSArray<SGKaraokeLine *> *lines, NSString *languageTag,
                                 void (^done)(NSArray<NSString *> *, NSString *)) { if (done) done(nil, @"stub"); }
NSString *SGGoogleTargetLanguage(NSString *language) { return language; }
NSString *SGBingTargetLanguage(NSString *language) { return language; }
NSString *SGDeepLTargetLanguage(NSString *language) { return language; }
NSURL *SGOpenAICompletionURL(NSString *base) { return [NSURL URLWithString:base ?: @""]; }
BOOL SGLyricsTranslateTextsAvailable(void) { return NO; }
void SGLyricsTranslateTexts(NSArray<NSString *> *texts, NSString *languageTag, UIView *presentingView,
                            void (^done)(NSArray<NSString *> *, NSString *)) { if (done) done(nil, @"stub"); }
@implementation SGOnDeviceTranslation
+ (BOOL)translationAvailable { return NO; }
+ (BOOL)appleIntelligenceAvailable:(NSString *)languageTag { return NO; }
+ (void)translate:(NSArray<NSString *> *)lines to:(NSString *)languageTag done:(void (^)(NSArray<NSString *> *, NSString *))done { if (done) done(nil, @"stub"); }
+ (void)translate:(NSArray<NSString *> *)lines to:(NSString *)languageTag from:(UIView *)view done:(void (^)(NSArray<NSString *> *, NSString *))done { if (done) done(nil, @"stub"); }
+ (void)openTranslateSettings {}
+ (void)translateWithAppleIntelligence:(NSArray<NSString *> *)lines to:(NSString *)languageTag song:(NSString *)song progress:(void (^)(NSArray<NSString *> *))progress done:(void (^)(NSArray<NSString *> *, NSString *))done { if (done) done(nil, @"stub"); }
@end
NSArray<NSNumber *> *SGLyricsAIAvailable(void) { return @[]; }
NSString *SGLyricsAIName(NSInteger service) { return @"AI"; }
void SGLyricsAIPronounce(NSInteger service, NSString *trackID, NSArray<SGKaraokeLine *> *lines, void (^done)(NSArray<NSString *> *, NSString *)) { if (done) done(nil, @"stub"); }
void SGLyricsAINotes(NSInteger service, NSString *trackID, NSArray<SGKaraokeLine *> *lines, NSString *languageTag, void (^done)(NSArray<NSString *> *, NSString *)) { if (done) done(nil, @"stub"); }
NSDictionary<NSString *, NSString *> *SGLyricsAIValues(NSString *kind, NSString *track, NSString *variant) { return nil; }
NSString *SGLyricsCreditFor(NSString *trackID) { return nil; }
BOOL SGLyricsCreditRequired(NSString *credit) { return NO; }
NSArray *SGLyricsCreditLinks(NSString *text) { return nil; }
void SGLyricsOpenCreditLinks(NSArray *links, UIView *from) {}
NSString *SGLyricsSongName(NSString *trackID) { return @"Song"; }
NSNumber *SGLyricsPinnedID(NSString *trackID) { return nil; }
void SGRShowLyricsSync(NSString *trackID) {}
void SGRShowLyricsSearch(NSString *trackID) {}
NSString *SGRLyricsSyncSummary(NSString *trackID) { return nil; }
void SGLyricsReload(NSString *trackID) {}
BOOL SGRLyricsKeepAwakeOn(void) { return NO; }
void SGRLyricsHoldAwake(id holder, BOOL hold) {}
@implementation SGRLyricCardLine @end
void SGRPresentLyricCardPicker(NSArray<SGRLyricCardLine *> *lines, NSUInteger picked, BOOL pronunciation, NSString *trackID) {}
NSURL *SGLyricsURL(NSString *base, NSDictionary<NSString *, NSString *> *query) { return [NSURL URLWithString:base ?: @"https://example.org"]; }
BOOL SGLyricsPiPEnabled(void) { return NO; }
BOOL SGLyricsPiPActive(void) { return NO; }
BOOL SGLyricsPiPStarting(void) { return NO; }
void SGLyricsPiPToggle(UIView *from) {}
void SGLyricsPiPLyricsPageMoved(UIView *page) {}
NSNotificationName const SGLyricsPiPDidChangeNotification = @"gate.pip";
SGSingState SGSingCurrentState(void) { return SGSingStateOff; }
NSString *SGSingStatusText(void) { return @"Off"; }
NSString *SGSingStatusDetail(void) { return @"Off"; }
NSString *SGSingMissing(void) { return @""; }
BOOL SGSingOn(void) { return NO; }
void SGSetSingOn(BOOL on) {}
float SGSingLevel(void) { return 0.15f; }
void SGSetSingLevel(float level) {}
NSString *SGSingLevelText(double level) { return @""; }
double SGSingModelProgress(void) { return 0; }
BOOL SGSingModelWaitingForNetwork(void) { return NO; }
NSString *SGSingModelSizeText(void) { return @""; }
NSString *SGSingModelError(void) { return nil; }
void SGSingDownloadModel(void) {}
void SGSingCancelModelDownload(void) {}
BOOL SGSingButtonShown(void) { return NO; }
double SGSingHeldLead(void) { return 0; }

void SGRequireClasses(NSArray<NSString *> *names) {}
NSString *SGRFireControl(UIControl *control) { return nil; }
BOOL SGRPlayerMenuAvailableIn(UIWindow *window) { return NO; }
void SGRPlayerMenuSetChaptersProvider(UIControl *(^live)(void), BOOL (^fire)(void)) {}
void SGRPlayerTitleSetFloatingObserver(void (^observer)(void)) {}
BOOL SGRPlayerTitleSetVideoSwitch(UIControl *control, BOOL videoActive, BOOL (^onTap)(void)) { return NO; }

UIImage *SGRNowPlayingArtwork(NSString **trackURI, NSString **identity) {
    g_artworkReads++;
    if (trackURI) *trackURI = g_trackURI;
    if (identity) *identity = g_trackURI;
    return g_trackURI ? g_artByTrack[g_trackURI] : nil;
}

UIImageView *SGRPlayerSlotBitmap(UIView *slot) { return nil; }

UIView *SGGlassFor(UIView *host, const void *key) {
    g_glassForCalls++;
    UIView *pane = objc_getAssociatedObject(host, key);
    if (!pane) {
        pane = [[UIView alloc] initWithFrame:host.bounds];
        objc_setAssociatedObject(host, key, pane, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [host insertSubview:pane atIndex:0];
    }
    return pane;
}

void SGShapeGlass(UIView *glass, CGFloat radius, BOOL capsule) {
    g_shapeGlassCalls++;
    g_lastGlassFrame = glass.frame;
}

void SGGlassTouchInstall(UIView *host, UIView *glass) {}
void SGGlassTouchSync(UIView *host, UIView *glass, CGFloat radius, BOOL capsule) {}
void SGLegacyGlassSync(UIView *glass, CGFloat radius, BOOL capsule) {}
UIView *SGGlassCreate(CGRect frame) { return [[UIView alloc] initWithFrame:frame]; }
UIView *SGRGlassInside(UIView *host, const void *key, CGFloat side) { return SGGlassFor(host, key); }
UIView *SGRGlassCapsuleInside(UIView *host, const void *key, CGSize size, BOOL interactive) { return SGGlassFor(host, key); }
void SGRGlassBacks(UIView *shape, UIControl *control) {}
void SGRShowGlass(UIView *shape, BOOL shown) { shape.hidden = !shown; }
void SGRRefreshGlass(UIView *shape) {}

#pragma mark - Mock multi-scene & Spotify host classes

@interface GateMockScene : NSObject
@property (nonatomic) UISceneActivationState activationState;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, weak) UIWindowScene *realScene;
@end
@implementation GateMockScene
- (BOOL)respondsToSelector:(SEL)aSelector {
    return [super respondsToSelector:aSelector] || [_realScene respondsToSelector:aSelector];
}
- (id)forwardingTargetForSelector:(SEL)aSelector {
    return [_realScene respondsToSelector:aSelector] ? _realScene : nil;
}
- (BOOL)isKindOfClass:(Class)aClass {
    return [super isKindOfClass:aClass] || [_realScene isKindOfClass:aClass];
}
@end

@interface GateSceneWindow : UIWindow
@property (nonatomic, weak) GateMockScene *mockScene;
@end
@implementation GateSceneWindow
- (UIWindowScene *)windowScene {
    UIWindowScene *real = [super windowScene];
    if (_mockScene) {
        if (!_mockScene.realScene && real) _mockScene.realScene = real;
        return (UIWindowScene *)_mockScene;
    }
    return real;
}
- (UITraitCollection *)traitCollection {
    UITraitCollection *base = [super traitCollection];
    UITraitCollection *scale = [UITraitCollection traitCollectionWithDisplayScale:3.0];
    return [UITraitCollection traitCollectionWithTraitsFromCollections:@[base, scale]];
}
@end

@interface GateHostView : UIView
@property (nonatomic) BOOL countSetNeedsLayout;
@end
@implementation GateHostView
- (void)setNeedsLayout {
    if (_countSetNeedsLayout) g_hostSetNeedsLayout++;
    [super setNeedsLayout];
}
@end

@interface _TtC19NowPlaying_ViewImpl24NowPlayingViewController : UIViewController
@end
@implementation _TtC19NowPlaying_ViewImpl24NowPlayingViewController
- (void)loadView { self.view = [[GateHostView alloc] initWithFrame:CGRectMake(0, 0, 390, 844)]; }
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    g_npvOrigLayout++;
}
@end

@interface _TtC32Lyrics_FullscreenElementPageImpl14FullscreenView : UIView
@end
@implementation _TtC32Lyrics_FullscreenElementPageImpl14FullscreenView
- (void)layoutSubviews {
    [super layoutSubviews];
    g_fullscreenOrigLayout++;
}
@end

@interface _TtC22Lyrics_NPVContainerKit19LyricsContainerView : UIView
@end
@implementation _TtC22Lyrics_NPVContainerKit19LyricsContainerView
@end

@interface MockBackgroundLyricsConsumer : NSObject <SGPlayerStateObserver>
@property (nonatomic, strong) NSMutableArray<NSString *> *tracksSeen;
@property (nonatomic) NSInteger linesNotifications;
@end
@implementation MockBackgroundLyricsConsumer
- (instancetype)init {
    if (!(self = [super init])) return nil;
    _tracksSeen = [NSMutableArray array];
    SGAddPlayerStateObserver(self);
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(linesKept:)
                                               name:SGKaraokeLinesKeptNotification object:nil];
    return self;
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
- (void)playerStateDidChange:(SPTPlayerState *)state {
    NSString *uri = SGURIString(state.track.URI);
    if (uri.length) [_tracksSeen addObject:uri];
}
- (void)linesKept:(NSNotification *)note { _linesNotifications++; }
@end

#pragma mark - Runtime spies

static BOOL isInsideTrackedLine(UIView *v) {
    UIView *line = g_trackedLine;
    return line && (v == line || [v isDescendantOfView:line]);
}

static void (*orig_UIView_layoutSubviews)(id, SEL);
static void spy_UIView_layoutSubviews(UIView *self, SEL _cmd) {
    if (self == g_trackedLine) g_lineSuperLayout++;
    orig_UIView_layoutSubviews(self, _cmd);
}

static void (*orig_UIView_setNeedsLayout)(id, SEL);
static void spy_UIView_setNeedsLayout(UIView *self, SEL _cmd) {
    if (self == g_trackedLine) g_lineSetNeedsLayout++;
    if (self == g_trackedKaraoke) g_karaokeSetNeedsLayout++;
    if (self == g_trackedPreview) g_previewSetNeedsLayout++;
    orig_UIView_setNeedsLayout(self, _cmd);
}

static CGSize (*orig_UILabel_sizeThatFits)(id, SEL, CGSize);
static CGSize spy_UILabel_sizeThatFits(UILabel *self, SEL _cmd, CGSize size) {
    if (isInsideTrackedLine(self)) g_lineLabelMeasurements++;
    return orig_UILabel_sizeThatFits(self, _cmd, size);
}

static CGRect (*orig_UILabel_textRect)(id, SEL, CGRect, NSInteger);
static CGRect spy_UILabel_textRect(UILabel *self, SEL _cmd, CGRect bounds, NSInteger lines) {
    if (isInsideTrackedLine(self)) g_lineLabelMeasurements++;
    return orig_UILabel_textRect(self, _cmd, bounds, lines);
}

static void (*orig_UIImageView_setImage)(id, SEL, UIImage *);
static void spy_UIImageView_setImage(UIImageView *self, SEL _cmd, UIImage *image) {
    if (self == g_trackedThumbImageView) g_thumbWrites++;
    orig_UIImageView_setImage(self, _cmd, image);
}

static void installSpies(void) {
    Method m1 = class_getInstanceMethod(UIView.class, @selector(layoutSubviews));
    orig_UIView_layoutSubviews = (void (*)(id, SEL))method_setImplementation(m1, (IMP)spy_UIView_layoutSubviews);

    Method m2 = class_getInstanceMethod(UIView.class, @selector(setNeedsLayout));
    orig_UIView_setNeedsLayout = (void (*)(id, SEL))method_setImplementation(m2, (IMP)spy_UIView_setNeedsLayout);

    Method m3 = class_getInstanceMethod(UILabel.class, @selector(sizeThatFits:));
    orig_UILabel_sizeThatFits = (CGSize (*)(id, SEL, CGSize))method_setImplementation(m3, (IMP)spy_UILabel_sizeThatFits);

    Method m4 = class_getInstanceMethod(UILabel.class, @selector(textRectForBounds:limitedToNumberOfLines:));
    orig_UILabel_textRect = (CGRect (*)(id, SEL, CGRect, NSInteger))method_setImplementation(m4, (IMP)spy_UILabel_textRect);

    Method m5 = class_getInstanceMethod(UIImageView.class, @selector(setImage:));
    orig_UIImageView_setImage = (void (*)(id, SEL, UIImage *))method_setImplementation(m5, (IMP)spy_UIImageView_setImage);
}

#pragma mark - Helpers

static UIImage *makeSolidImage(UIColor *color) {
    UIGraphicsImageRendererFormat *fmt = [UIGraphicsImageRendererFormat defaultFormat];
    fmt.scale = 3.0;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(8, 8) format:fmt];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        [color setFill];
        [ctx fillRect:CGRectMake(0, 0, 8, 8)];
    }];
}

static SGKaraokeLine *makeLine(NSString *text, NSString *translation) {
    SGKaraokeWord *word = [SGKaraokeWord new];
    word.start = 0;
    word.end = 5000;
    word.text = text;
    SGKaraokeLine *line = [SGKaraokeLine new];
    line.start = 0;
    line.end = 5000;
    line.timing = SGKaraokeTimingLine;
    line.words = @[word];
    line.translation = translation;
    return line;
}

static void publishTrack(NSString *uri, NSString *text, NSString *translation, UIImage *artwork) {
    g_trackURI = uri;
    g_linesByTrack[uri] = @[makeLine(text, translation)];
    if (artwork) g_artByTrack[uri] = artwork;
    SPTPlayerState *state = [SPTPlayerState new];
    for (id<SGPlayerStateObserver> obs in [g_playerStateObservers.allObjects copy]) {
        [obs playerStateDidChange:state];
    }
    [NSNotificationCenter.defaultCenter postNotificationName:SGKaraokeLinesKeptNotification object:uri];
    if (artwork) {
        [NSNotificationCenter.defaultCenter postNotificationName:SGRNowPlayingArtworkDidChangeNotification object:nil];
    }
}

static void publishTrackWithoutLyrics(NSString *uri) {
    g_trackURI = uri;
    [g_linesByTrack removeObjectForKey:uri];
    SPTPlayerState *state = [SPTPlayerState new];
    for (id<SGPlayerStateObserver> obs in [g_playerStateObservers.allObjects copy]) {
        [obs playerStateDidChange:state];
    }
    [NSNotificationCenter.defaultCenter postNotificationName:SGKaraokeLinesKeptNotification object:uri];
}

static NSArray<UIView *> *karaokeRowViews(SGRKaraokeView *karaoke) {
    Class rowClass = NSClassFromString(@"SGRKaraokeLineView");
    NSMutableArray<UIView *> *rows = [NSMutableArray array];
    for (UIView *sub in karaoke.subviews) {
        if (![sub isKindOfClass:UIScrollView.class]) continue;
        for (UIView *child in sub.subviews) {
            if (rowClass && [child isKindOfClass:rowClass]) [rows addObject:child];
        }
    }
    return rows;
}

@interface SGRKaraokeView (GateTap)
- (void)showPress:(BOOL)down;
- (void)tapped:(UITapGestureRecognizer *)tap;
@end

@interface GateLineTap : UITapGestureRecognizer
@property (nonatomic, weak) UIView *row;
@end

@implementation GateLineTap
- (CGPoint)locationInView:(UIView *)view {
    return [self.row.superview convertPoint:self.row.center toView:view];
}
@end

static void checkTapHighlight(SGRKaraokeView *karaoke, UIView *row) {
    GateLineTap *tap = [GateLineTap new];
    tap.row = row;
    id originalTap = [karaoke valueForKey:@"tap"];
    [karaoke setValue:tap forKey:@"tap"];
    NSInteger position = g_positionMs;
    NSUInteger layers = row.layer.sublayers.count;
    [karaoke showPress:YES];
    HARNESS_CHECK(row.layer.sublayers.count == layers + 1 && row.layer.sublayers.firstObject.backgroundColor);
    [karaoke showPress:NO];
    HARNESS_CHECK(row.layer.sublayers.count == layers);
    [karaoke tapped:tap];
    HARNESS_CHECK(g_positionMs == 0 && [row.layer.sublayers.firstObject animationForKey:@"flash"]);

    [karaoke showPress:YES];
    HARNESS_CHECK(row.layer.sublayers.count == layers + 2);
    SGSetEnabled(SGRKeyLyricsTapHighlight, NO);
    [NSNotificationCenter.defaultCenter postNotificationName:SGRKeyLyricsTapHighlight object:nil];
    HARNESS_CHECK(row.layer.sublayers.count == layers);
    [karaoke showPress:YES];
    HARNESS_CHECK(row.layer.sublayers.count == layers);
    g_positionMs = position;
    [karaoke tapped:tap];
    HARNESS_CHECK(g_positionMs == 0 && row.layer.sublayers.count == layers);
    g_positionMs = position;
    [gatePrefs() removeObjectForKey:SGRKeyLyricsTapHighlight];
    [karaoke setValue:originalTap forKey:@"tap"];
}

static void setSceneActive(GateMockScene *scene, BOOL active) {
    scene.activationState = active ? UISceneActivationStateForegroundActive : UISceneActivationStateForegroundInactive;
    NSNotificationName name = active ? UISceneDidActivateNotification : UISceneWillDeactivateNotification;
    [NSNotificationCenter.defaultCenter postNotificationName:name object:scene];
}

static NSArray<UILabel *> *labelsIn(UIView *root) {
    NSMutableArray<UILabel *> *out = [NSMutableArray array];
    for (UIView *v in root.subviews) {
        if ([v isKindOfClass:UILabel.class]) [out addObject:(UILabel *)v];
    }
    return out;
}

static UIView *findLyricLineIn(UIView *root) {
    Class cls = NSClassFromString(@"SGRLyricLineView");
    for (UIView *v in root.subviews) {
        if (cls && [v isKindOfClass:cls]) return v;
    }
    return nil;
}

static UIView *buildPlayerHierarchy(GateHostView *host, UIView **outCover) {
    // Minimal cover + title stack so PlayerLyricLine.x's placeLine() finds a valid room.
    UIView *tilt = [[UIView alloc] initWithFrame:CGRectMake(24, 95, 342, 342)];
    UIView *cover = [[UIView alloc] initWithFrame:tilt.bounds];
    [tilt addSubview:cover];
    [host addSubview:tilt];

    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectMake(24, 520, 342, 80)];
    stack.accessibilityIdentifier = @"npv.bottomStackView";
    stack.axis = UILayoutConstraintAxisVertical;
    UIView *title = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 342, 56)];
    title.accessibilityIdentifier = @"now-playing-title-label";
    [stack addArrangedSubview:title];
    [host addSubview:stack];

    if (outCover) *outCover = cover;
    return tilt;
}

#pragma mark - Tests

static void runLyricLineOffChecks(UIWindowScene *scene) {
        installSpies();
        g_linesByTrack = [NSMutableDictionary dictionary];
        g_artByTrack = [NSMutableDictionary dictionary];
        HARNESS_CHECK(!SGRPlayerLyricLineOn());

        GateMockScene *sceneB = [GateMockScene new];
        sceneB.name = @"sceneB";
        sceneB.activationState = UISceneActivationStateForegroundActive;
        GateSceneWindow *windowB = [[GateSceneWindow alloc] initWithWindowScene:scene];
        windowB.frame = CGRectMake(0, 0, 390, 844);
        windowB.mockScene = sceneB;
        HARNESS_CHECK(windowB.traitCollection.displayScale == 3.0);

        _TtC19NowPlaying_ViewImpl24NowPlayingViewController *npvB = [_TtC19NowPlaying_ViewImpl24NowPlayingViewController new];
        GateHostView *hostB = (GateHostView *)npvB.view;
        hostB.frame = CGRectMake(0, 0, 390, 844);
        UIView *coverB = nil;
        buildPlayerHierarchy(hostB, &coverB);
        g_showingCover = coverB;
        [windowB addSubview:hostB];

        // --- B4 + Note 2 regressions: single cover reconciliation with lyric line OFF, and non-descendant preview ---
        [npvB viewDidLayoutSubviews];
        setSceneActive(sceneB, NO);
        resetCounters();
        [npvB viewDidLayoutSubviews];
        HARNESS_CHECK(g_emptyStripCalls == 0 && g_reserveCoverCalls == 0);

        // Note 2: a preview outside hostB laid out while inactive must NOT register a deferred refresh.
        _TtC22Lyrics_NPVContainerKit19LyricsContainerView *foreignPreview =
            [[_TtC22Lyrics_NPVContainerKit19LyricsContainerView alloc] initWithFrame:CGRectMake(0, 0, 300, 120)];
        [windowB addSubview:foreignPreview];
        g_trackedPreview = foreignPreview;
        [foreignPreview layoutSubviews];
        HARNESS_CHECK(g_previewSetNeedsLayout == 0);

        // Activate sceneB: cover placement reconciles ONCE (not twice), and foreignPreview is untouched.
        setSceneActive(sceneB, YES);
        HARNESS_CHECK(g_emptyStripCalls == 1);
        HARNESS_CHECK(g_reserveCoverCalls == 1);
        HARNESS_CHECK(g_previewSetNeedsLayout == 0);
        [foreignPreview removeFromSuperview];
        g_trackedPreview = nil;

        puts("lyrics scene gate (line off): B4 single cover reconcile and Note 2 preview ancestry passed");
        fflush(stdout);
        exit(0);
}

static void runSceneGateChecks(UIWindowScene *scene) {
        if (getenv("SG_GATE_LINE_OFF")) {
            g_lyricLineOffMode = YES;
            runLyricLineOffChecks(scene);
            return;
        }
        installSpies();
        g_linesByTrack = [NSMutableDictionary dictionary];
        g_artByTrack = [NSMutableDictionary dictionary];
        SGRSetPlayerLineSmall(NO);

        GateMockScene *sceneA = [GateMockScene new];
        sceneA.name = @"sceneA";
        sceneA.activationState = UISceneActivationStateForegroundActive;

        GateMockScene *sceneB = [GateMockScene new];
        sceneB.name = @"sceneB";
        sceneB.activationState = UISceneActivationStateForegroundActive;

        GateSceneWindow *windowA = [[GateSceneWindow alloc] initWithWindowScene:scene];
        windowA.frame = CGRectMake(0, 0, 390, 844);
        windowA.mockScene = sceneA;
        GateSceneWindow *windowB = [[GateSceneWindow alloc] initWithWindowScene:scene];
        windowB.frame = CGRectMake(0, 0, 700, 844);
        windowB.mockScene = sceneB;
        HARNESS_CHECK(windowA.traitCollection.displayScale == 3.0);
        HARNESS_CHECK(windowB.traitCollection.displayScale == 3.0);

        MockBackgroundLyricsConsumer *bgConsumer = [MockBackgroundLyricsConsumer new];

        UIImage *art1 = makeSolidImage(UIColor.redColor);
        UIImage *art2 = makeSolidImage(UIColor.greenColor);
        UIImage *art3 = makeSolidImage(UIColor.blueColor);
        UIImage *art4 = makeSolidImage(UIColor.yellowColor);
        UIImage *art5 = makeSolidImage(UIColor.purpleColor);
        UIImage *art6 = makeSolidImage(UIColor.orangeColor);

        // --- 1. Foreground baseline (Gate 4 sanity) ---
        _TtC32Lyrics_FullscreenElementPageImpl14FullscreenView *pageA =
            [[_TtC32Lyrics_FullscreenElementPageImpl14FullscreenView alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
        [windowA addSubview:pageA];
        _TtC32Lyrics_FullscreenElementPageImpl14FullscreenView *pageB =
            [[_TtC32Lyrics_FullscreenElementPageImpl14FullscreenView alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
        [windowB addSubview:pageB];

        _TtC19NowPlaying_ViewImpl24NowPlayingViewController *npvB = [_TtC19NowPlaying_ViewImpl24NowPlayingViewController new];
        GateHostView *hostB = (GateHostView *)npvB.view;
        hostB.frame = CGRectMake(0, 0, 390, 844);
        UIView *coverB = nil;
        buildPlayerHierarchy(hostB, &coverB);
        g_showingCover = coverB;
        [windowB addSubview:hostB];

        UIImageView *thumbViewB = nil;
        sg_gate_setLyricsState(YES, NO, hostB, &thumbViewB);
        g_trackedThumbImageView = thumbViewB;
        SGRPlayerMorphLeavingPage(hostB);
        [npvB viewWillAppear:YES];
        HARNESS_CHECK(!leavingPage);

        publishTrack(@"spotify:track:1", @"Track 1 line", @"Tr 1", art1);
        [npvB viewDidLayoutSubviews];
        UIView *lineB = findLyricLineIn(hostB);
        HARNESS_CHECK(lineB != nil);
        g_trackedLine = lineB;
        [lineB layoutSubviews];
        [pageB layoutSubviews];

        NSArray<UILabel *> *lineLabels = labelsIn(lineB);
        HARNESS_CHECK(lineLabels.count == 2);
        HARNESS_CHECK([lineLabels[0].text isEqualToString:@"Track 1 line"]);
        HARNESS_CHECK([lineLabels[1].text isEqualToString:@"Tr 1"]);
        CGFloat normalFontSize = lineLabels[0].font.pointSize;
        HARNESS_CHECK(normalFontSize > 0);
        HARNESS_CHECK(thumbViewB.image == art1);
        HARNESS_CHECK(g_glassForCalls == 1 && g_shapeGlassCalls == 1);
        HARNESS_CHECK(CGRectEqualToRect(g_lastGlassFrame, CGRectMake(0, 0, 390, 844)));

        // --- 2. Multi-scene inactivity: sceneA active, sceneB inactive (Gates 2 & 3) ---
        setSceneActive(sceneB, NO);
        HARNESS_CHECK(SGViewForegroundActive(pageA) == YES);
        HARNESS_CHECK(SGViewForegroundActive(pageB) == NO);
        HARNESS_CHECK(SGViewForegroundActive(lineB) == NO);
        HARNESS_CHECK(SGViewForegroundActive(hostB) == NO);

        // Make hostB wide-eligible so artwork notifications would call [hostB setNeedsLayout] if ungated.
        g_wideHost = YES;
        hostB.frame = CGRectMake(0, 0, 700, 844);
        hostB.countSetNeedsLayout = YES;

        NSUInteger bgTracksBefore = bgConsumer.tracksSeen.count;
        NSInteger bgLinesBefore = bgConsumer.linesNotifications;
        resetCounters();

        // Drive repeated track, artwork, trait, text, size and stock layout changes while sceneB is inactive.
        publishTrack(@"spotify:track:2", @"Track 2 line", @"Tr 2", art2);
        publishTrack(@"spotify:track:3", @"Track 3 line", @"Tr 3", art3);
        publishTrack(@"spotify:track:4", @"Track 4 line", @"Tr 4", art4);

        [lineB traitCollectionDidChange:nil];
        [lineB traitCollectionDidChange:nil];
        SGRSetPlayerLineSmall(YES);
        SGRSetPlayerLineSmall(NO);
        SGRSetPlayerLineSmall(YES);
        [NSNotificationCenter.defaultCenter postNotificationName:SGRLyricsTextDidChangeNotification object:nil];
        [NSNotificationCenter.defaultCenter postNotificationName:SGRLyricsTextDidChangeNotification object:nil];

        [lineB layoutSubviews];
        [lineB layoutSubviews];
        [lineB layoutSubviews];
        [npvB viewDidLayoutSubviews];
        [npvB viewDidLayoutSubviews];
        [npvB viewDidLayoutSubviews];
        pageB.frame = CGRectMake(0, 0, 390, 700);
        [pageB layoutSubviews];
        pageB.frame = CGRectMake(0, 0, 410, 800);
        [pageB layoutSubviews];
        pageB.frame = CGRectMake(0, 0, 430, 900);
        [pageB layoutSubviews];

        // Gate 2: ZERO mod-owned measurements, thumbnail/glass updates and layout requests; stock layout still runs.
        HARNESS_CHECK(g_lineLabelMeasurements == 0);
        HARNESS_CHECK(g_lineSetNeedsLayout == 0);
        HARNESS_CHECK(g_hostSetNeedsLayout == 0);
        HARNESS_CHECK(g_glassForCalls == 0 && g_shapeGlassCalls == 0);
        HARNESS_CHECK(g_artworkReads == 0 && g_thumbWrites == 0);
        HARNESS_CHECK(g_replaceCalls == 0 && g_answerPreviewCalls == 0);
        HARNESS_CHECK(g_reserveCoverCalls == 0);
        HARNESS_CHECK(g_lineSuperLayout == 3);
        HARNESS_CHECK(g_npvOrigLayout == 3);
        HARNESS_CHECK(g_fullscreenOrigLayout == 3);
        // Line and thumb still reflect pre-inactivity state until activation.
        HARNESS_CHECK([lineLabels[0].text isEqualToString:@"Track 1 line"]);
        HARNESS_CHECK(thumbViewB.image == art1);

        // Gate 3: Independent active sceneA continues working normally while sceneB stays quiet.
        pageA.frame = CGRectMake(0, 0, 390, 812);
        [pageA layoutSubviews];
        HARNESS_CHECK(g_glassForCalls == 1 && g_shapeGlassCalls == 1);
        HARNESS_CHECK(CGRectEqualToRect(g_lastGlassFrame, CGRectMake(0, 0, 390, 812)));
        HARNESS_CHECK(g_lineLabelMeasurements == 0 && g_hostSetNeedsLayout == 0 && g_thumbWrites == 0);

        // Gate 3: Background data consumers (lock-screen/PiP/Live Activity) remain independent.
        HARNESS_CHECK(bgConsumer.tracksSeen.count == bgTracksBefore + 3);
        HARNESS_CHECK([bgConsumer.tracksSeen.lastObject isEqualToString:@"spotify:track:4"]);
        HARNESS_CHECK(bgConsumer.linesNotifications == bgLinesBefore + 3);

        // --- 3. Activation reconciliation (Gate 2: ONE reconciliation with LATEST state) ---
        resetCounters();
        setSceneActive(sceneB, YES);
        // Flush any layout pass requested by activation reconciliation.
        [lineB layoutIfNeeded];

        // Glass reconciled ONCE with LATEST bounds (430x900), not first deferred (390x700).
        HARNESS_CHECK(g_glassForCalls == 1 && g_shapeGlassCalls == 1);
        HARNESS_CHECK(CGRectEqualToRect(g_lastGlassFrame, CGRectMake(0, 0, 430, 900)));
        // PlayerLyrics reconciled ONCE with LATEST artwork (art4), not art2; wide host requested layout.
        HARNESS_CHECK(g_replaceCalls == 1);
        HARNESS_CHECK(g_answerPreviewCalls >= 1);
        HARNESS_CHECK(g_thumbWrites == 1);
        HARNESS_CHECK(thumbViewB.image == art4);
        HARNESS_CHECK(g_hostSetNeedsLayout >= 1);
        // SGRLyricLineView reconciled to LATEST track 4 text, LATEST translation, and LATEST small font.
        HARNESS_CHECK([lineLabels[0].text isEqualToString:@"Track 4 line"]);
        HARNESS_CHECK([lineLabels[1].text isEqualToString:@"Tr 4"]);
        HARNESS_CHECK(lineLabels[0].font.pointSize < normalFontSize);
        HARNESS_CHECK(g_lineLabelMeasurements > 0);
        // Only one layout pass ran on lineB after activation.
        HARNESS_CHECK(g_lineSuperLayout == 1);

        // --- 4. Reattachment & discarded host (Gate 3) ---
        setSceneActive(sceneB, NO);
        hostB.countSetNeedsLayout = NO;
        resetCounters();

        // 4a. Deferred FullscreenView reattached from inactive sceneB to active sceneA flushes immediately once.
        _TtC32Lyrics_FullscreenElementPageImpl14FullscreenView *reattachPage =
            [[_TtC32Lyrics_FullscreenElementPageImpl14FullscreenView alloc] initWithFrame:CGRectMake(0, 0, 380, 820)];
        [windowB addSubview:reattachPage];
        [reattachPage layoutSubviews];
        HARNESS_CHECK(g_glassForCalls == 0 && g_shapeGlassCalls == 0);
        [windowA addSubview:reattachPage];
        HARNESS_CHECK(g_glassForCalls == 1 && g_shapeGlassCalls == 1);
        HARNESS_CHECK(CGRectEqualToRect(g_lastGlassFrame, CGRectMake(0, 0, 380, 820)));

        // 4b. Deferred SGRLyricLineView moved from inactive sceneB to active sceneA reconciles to latest track.
        Class lineClass = NSClassFromString(@"SGRLyricLineView");
        HARNESS_CHECK(lineClass != nil);
        UIView *reattachLine = [[lineClass alloc] initWithFrame:CGRectMake(0, 0, 342, 60)];
        [windowB addSubview:reattachLine];
        g_trackedLine = reattachLine;
        resetCounters();
        publishTrack(@"spotify:track:5", @"Track 5 reattach", @"Tr 5", art5);
        [reattachLine layoutSubviews];
        HARNESS_CHECK(g_lineLabelMeasurements == 0 && g_lineSuperLayout == 1);
        [windowA addSubview:reattachLine];
        // Note: reattachLine has null room until placed, so tick still updates _text and accessibilityLabel.
        HARNESS_CHECK([reattachLine.accessibilityLabel isEqualToString:@"Track 5 reattach"]);
        [reattachLine removeFromSuperview];
        g_trackedLine = lineB;

        // 4c. Discarded deferred hosts are NOT retained and NOT refreshed on activation.
        __weak UIView *weakDiscardedPage = nil;
        __weak UIView *weakDiscardedHost = nil;
        __block NSInteger discardedRefreshCalls = 0;
        static char kDiscardedKey;
        @autoreleasepool {
            _TtC32Lyrics_FullscreenElementPageImpl14FullscreenView *ephemeralPage =
                [[_TtC32Lyrics_FullscreenElementPageImpl14FullscreenView alloc] initWithFrame:CGRectMake(0, 0, 390, 760)];
            [windowB addSubview:ephemeralPage];
            [ephemeralPage layoutSubviews];
            [ephemeralPage removeFromSuperview];
            weakDiscardedPage = ephemeralPage;

            UIView *ephemeralHost = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 390, 760)];
            [windowB addSubview:ephemeralHost];
            SGViewDeferRefresh(ephemeralHost, &kDiscardedKey, ^(UIView *h) {
                discardedRefreshCalls++;
            });
            [ephemeralHost removeFromSuperview];
            weakDiscardedHost = ephemeralHost;
        }
        HARNESS_CHECK(weakDiscardedPage == nil);
        HARNESS_CHECK(weakDiscardedHost == nil);

        // Detach pageB/hostB before activating sceneB so only discarded hosts could possibly fire if leaked.
        [pageB removeFromSuperview];
        [hostB removeFromSuperview];
        sg_gate_clearLyricsHost();
        resetCounters();
        setSceneActive(sceneB, YES);
        HARNESS_CHECK(g_glassForCalls == 0 && g_shapeGlassCalls == 0);
        HARNESS_CHECK(discardedRefreshCalls == 0);

        // --- 5. App-wide inactivity with active scene: quiet foreground + independent data delivery ---
        [windowB addSubview:pageB];
        [windowB addSubview:hostB];
        sg_gate_setLyricsState(YES, NO, hostB, &thumbViewB);
        g_trackedThumbImageView = thumbViewB;
        [npvB viewDidLayoutSubviews];
        resetCounters();

        [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationWillResignActiveNotification object:nil];
        HARNESS_CHECK(SGViewForegroundActive(pageA) == NO);
        HARNESS_CHECK(SGViewForegroundActive(pageB) == NO);
        NSUInteger bgBeforeAppInactive = bgConsumer.tracksSeen.count;
        publishTrack(@"spotify:track:6", @"Track 6 app inactive", @"Tr 6", art6);
        pageB.frame = CGRectMake(0, 0, 400, 860);
        [pageB layoutSubviews];
        [lineB layoutSubviews];
        HARNESS_CHECK(g_glassForCalls == 0 && g_thumbWrites == 0 && g_lineLabelMeasurements == 0);
        HARNESS_CHECK(bgConsumer.tracksSeen.count == bgBeforeAppInactive + 1);
        HARNESS_CHECK([bgConsumer.tracksSeen.lastObject isEqualToString:@"spotify:track:6"]);

        [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
        HARNESS_CHECK(g_glassForCalls == 1 && CGRectEqualToRect(g_lastGlassFrame, CGRectMake(0, 0, 400, 860)));
        HARNESS_CHECK(g_thumbWrites == 1 && thumbViewB.image == art6);
        HARNESS_CHECK([lineLabels[0].text isEqualToString:@"Track 6 app inactive"]);

        // --- 6. B1 regression: SGRKaraokeView inactive restyle, completion, translation delivery & width+restyle ---
        g_savedTranslations = [NSMutableDictionary dictionary];
        g_transitionEnds = 0;
        SGRKaraokeView *karaoke = [[SGRKaraokeView alloc] initWithFrame:CGRectMake(0, 0, 390, 700)];
        g_trackedKaraoke = karaoke;
        publishTrack(@"spotify:track:k1", @"Karaoke line one", nil, art1);
        resetCounters();
        [windowB addSubview:karaoke];
        [karaoke layoutIfNeeded];
        awaitKaraokeRows(karaoke);
        HARNESS_CHECK(g_karaokeMeasureDispatches == 1);
        NSArray<UIView *> *initialRows = karaokeRowViews(karaoke);
        HARNESS_CHECK(initialRows.count == 1);
        UIView *initialRowPtr = initialRows[0];

        // 6a. In-flight restyle completion landing after scene becomes inactive must NOT replace visible rows.
        resetCounters();
        g_holdKaraokeCompletions = YES;
        [NSNotificationCenter.defaultCenter postNotificationName:SGRLyricsTextDidChangeNotification object:nil];
        waitForHeldKaraokeCompletion();
        HARNESS_CHECK(g_karaokeMeasureDispatches == 1);
        setSceneActive(sceneB, NO);
        releaseHeldKaraokeCompletions();
        g_holdKaraokeCompletions = NO;
        HARNESS_CHECK(karaokeRowViews(karaoke).count == 1 && karaokeRowViews(karaoke)[0] == initialRowPtr);

        // 6b. Notifications, saved translation completion, and width resize while inactive:
        //     zero measurements/layout requests while inactive; saved translation data still lands on lines.
        resetCounters();
        g_savedTranslations[@"spotify:track:k1"] = @{@"Karaoke line one": @"Translated karaoke line one"};
        [NSNotificationCenter.defaultCenter postNotificationName:SGRTranslationNotification
                                                          object:@"spotify:track:k1"
                                                        userInfo:@{@"language": @"en", @"lines": @YES}];
        [NSNotificationCenter.defaultCenter postNotificationName:SGRLyricsTextDidChangeNotification object:nil];
        [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsRomanisedDidChangeNotification object:nil];
        [NSNotificationCenter.defaultCenter postNotificationName:SGRLyricsStyleDidChangeNotification object:nil];
        [NSNotificationCenter.defaultCenter postNotificationName:SGRLyricsLookDidChangeNotification object:nil];
        [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsTranslationsDidChangeNotification object:nil];
        [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsLanguageDidChangeNotification object:nil];
        [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsWordTimingDidChangeNotification object:nil];
        HARNESS_CHECK(g_karaokeMeasureDispatches == 0);
        HARNESS_CHECK(g_karaokeSetNeedsLayout == 0);
        karaoke.frame = CGRectMake(0, 0, 430, 700);
        [karaoke layoutSubviews];
        HARNESS_CHECK(g_karaokeMeasureDispatches == 0);
        // Translation data delivery stayed live even while inactive.
        SGKaraokeLine *k1Line = g_linesByTrack[@"spotify:track:k1"].firstObject;
        HARNESS_CHECK([k1Line.translation isEqualToString:@"Translated karaoke line one"]);

        // 6c. Activation reconciles ONCE at the new width (430), NOT restyle + rebuild twice.
        resetCounters();
        setSceneActive(sceneB, YES);
        [karaoke layoutIfNeeded];
        drainKaraokeWork();
        HARNESS_CHECK(g_karaokeMeasureDispatches == 1);
        HARNESS_CHECK(karaokeRowViews(karaoke).count == 1);
        HARNESS_CHECK(karaokeRowViews(karaoke)[0] != initialRowPtr);

        // --- 7. B3 regression: Karaoke reattachment in inactive window & transition-delayed activation ---
        // Detach while active -> rows dropped, _detached pending.
        [karaoke removeFromSuperview];
        HARNESS_CHECK(karaokeRowViews(karaoke).count == 0);
        setSceneActive(sceneB, NO);
        resetCounters();
        // Reattach into INACTIVE windowB: must NOT build rows or dispatch measurements.
        [windowB addSubview:karaoke];
        HARNESS_CHECK(karaokeRowViews(karaoke).count == 0);
        HARNESS_CHECK(g_karaokeMeasureDispatches == 0);

        // While still inactive, change track to k2 and simulate an active player transition delay.
        publishTrack(@"spotify:track:k2", @"Karaoke track two", nil, art2);
        g_transitionEnds = CACurrentMediaTime() + 10.0;
        HARNESS_CHECK(karaokeRowViews(karaoke).count == 0);
        HARNESS_CHECK(g_karaokeMeasureDispatches == 0);

        // Activate sceneB during transition delay: reconciles current track immediately without waiting for display link.
        resetCounters();
        setSceneActive(sceneB, YES);
        [karaoke layoutIfNeeded];
        awaitKaraokeRows(karaoke);
        HARNESS_CHECK(g_karaokeMeasureDispatches == 1);
        HARNESS_CHECK(karaokeRowViews(karaoke).count == 1);
        HARNESS_CHECK([karaokeRowViews(karaoke)[0].accessibilityLabel containsString:@"Karaoke track two"]);

        // Reattach to inactive windowB, then move directly to active windowA (same track) during transition delay:
        // rows must be restored immediately on active attachment.
        [karaoke removeFromSuperview];
        setSceneActive(sceneB, NO);
        [windowB addSubview:karaoke];
        HARNESS_CHECK(karaokeRowViews(karaoke).count == 0);
        [windowA addSubview:karaoke];
        HARNESS_CHECK(karaokeRowViews(karaoke).count == 1);
        checkTapHighlight(karaoke, karaokeRowViews(karaoke).firstObject);
        [karaoke removeFromSuperview];
        g_trackedKaraoke = nil;
        g_transitionEnds = 0;

        // --- 8. B2 regression: PlayerLyrics inactive track change + no-lyrics close deferred to scene activation ---
        setSceneActive(sceneB, YES);
        g_wideHost = NO;
        hostB.frame = CGRectMake(0, 0, 390, 844);
        sg_gate_setLyricsState(YES, NO, hostB, &thumbViewB);
        HARNESS_CHECK(sg_gate_isLyricsOpen() == YES);
        HarnessStartClock();
        // Deactivate sceneB while sceneA remains active (app stays UIApplicationStateActive).
        setSceneActive(sceneB, NO);
        HARNESS_CHECK(SGAppForegroundActive() == YES);
        HARNESS_CHECK(SGViewForegroundActive(hostB) == NO);
        resetCounters();

        // Track changes to tracks with NO lyrics while sceneB is inactive; advance clock well past kLyricsGrace (3s).
        publishTrackWithoutLyrics(@"spotify:track:nolyrics1");
        HarnessAdvanceClock(5 * NSEC_PER_SEC);
        HARNESS_CHECK(g_lyricsChangedCalls == 0);
        HARNESS_CHECK(g_setOpenCalls == 0);
        HARNESS_CHECK(sg_gate_isLyricsOpen() == YES);

        publishTrackWithoutLyrics(@"spotify:track:nolyrics2");
        HarnessAdvanceClock(5 * NSEC_PER_SEC);
        HARNESS_CHECK(g_lyricsChangedCalls == 0);
        HARNESS_CHECK(g_setOpenCalls == 0);
        HARNESS_CHECK(sg_gate_isLyricsOpen() == YES);

        // Scene-only return (app was active throughout): restarts fresh grace once for latest track, then closes after 3s.
        setSceneActive(sceneB, YES);
        HARNESS_CHECK(g_lyricsChangedCalls == 1);
        HARNESS_CHECK(g_requestLyricsCalls == 1 && [g_lastRequestedTrack isEqualToString:@"spotify:track:nolyrics2"]);
        HARNESS_CHECK(g_setOpenCalls == 0 && sg_gate_isLyricsOpen() == YES);
        HarnessAdvanceClock(2 * NSEC_PER_SEC);
        HARNESS_CHECK(g_setOpenCalls == 0 && sg_gate_isLyricsOpen() == YES);
        HarnessAdvanceClock(2 * NSEC_PER_SEC);
        HARNESS_CHECK(g_setOpenCalls == 1 && g_lastSetOpen == NO && sg_gate_isLyricsOpen() == NO);
        sg_gate_setLyricsState(YES, NO, hostB, &thumbViewB);
        sourceActive = YES;
        publishTrackWithoutLyrics(@"spotify:track:slow");
        HarnessAdvanceClock(5 * NSEC_PER_SEC);
        HARNESS_CHECK(sg_gate_isLyricsOpen() && !SGRPlayerLyricsNone());
        publishTrack(@"spotify:track:slow", @"Late lines", nil, art1);
        sourceActive = NO;
        [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsPlaybackRequestsDidIdleNotification object:nil];
        HARNESS_CHECK(sg_gate_isLyricsOpen() && SGRPlayerLyricsAvailable());
        SGPlayerSetVoice(YES);
        HARNESS_CHECK(!sg_gate_isLyricsOpen() && SGRPlayerLyricsNone());
        SGPlayerSetVoice(NO);
        HARNESS_CHECK(sg_gate_isLyricsOpen());
        SGPlayerSetVoice(YES);
        djPlaying = YES;
        publishTrack(@"spotify:track:first-dj", @"First DJ song", nil, art1);
        HARNESS_CHECK(!sg_gate_isLyricsOpen());
        SGPlayerSetVoice(NO);
        HARNESS_CHECK(sg_gate_isLyricsOpen());
        SGPlayerSetVoice(YES);
        SGRPlayerLyricsStayAway();
        publishTrack(@"spotify:track:next-dj", @"After navigation", nil, art1);
        SGPlayerSetVoice(NO);
        HARNESS_CHECK(!sg_gate_isLyricsOpen());
        SGPlayerSetVoice(YES);
        SGPlayerSetVoice(NO);
        HARNESS_CHECK(!sg_gate_isLyricsOpen());
        sg_gate_setLyricsState(YES, NO, hostB, &thumbViewB);
        SGPlayerSetVoice(YES);
        djPlaying = NO;
        publishTrack(@"spotify:track:other", @"Other music", nil, art1);
        SGPlayerSetVoice(NO);
        HARNESS_CHECK(!sg_gate_isLyricsOpen());
        puts("DJ: open lyrics follow an uninterrupted greeting, not navigation or other music");
        sg_gate_setLyricsState(YES, NO, hostB, &thumbViewB);
        sourceActive = YES;
        publishTrackWithoutLyrics(@"spotify:track:slow-miss");
        HarnessAdvanceClock(5 * NSEC_PER_SEC);
        HARNESS_CHECK(sg_gate_isLyricsOpen());
        sourceActive = NO;
        [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsPlaybackRequestsDidIdleNotification object:nil];
        HARNESS_CHECK(!sg_gate_isLyricsOpen() && SGRPlayerLyricsNone());
        puts("lyrics: native requests still loading after grace keep split eligibility until lines or a miss");
        HarnessStopClock();

        puts("lyrics scene gate: multi-scene isolation, B1 karaoke restyle/size, B2 no-lyrics grace/close, B3 karaoke reattach/transition passed");
        fflush(stdout);
        exit(0);
}

@interface SceneGateApp : UIResponder <UIWindowSceneDelegate>
@property (nonatomic, weak) UIWindowScene *scene;
@end
@implementation SceneGateApp
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(startChecks:)
                                              name:UIApplicationDidBecomeActiveNotification object:nil];
    self.scene = (UIWindowScene *)scene;
}
- (void)startChecks:(NSNotification *)note {
    [NSNotificationCenter.defaultCenter removeObserver:self name:note.name object:nil];
    runSceneGateChecks(self.scene);
}
@end

int main(int argc, char **argv) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, nil);
    }
}
