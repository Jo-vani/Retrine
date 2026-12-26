// Offline dependencies only. The controller, notification subscriptions, timer, controls,
// title/artist labels and animation helpers are compiled from production sources.
#import "title-notification-stubs.h"
#import "../harness-fail.h"
#import "../album-covers/automatic-stills.h"
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Lyrics/SGRKaraokeView.h"
#import "Redesigned/Player/Player.h"
#import "Redesigned/Player/PlayerLyricLine.h"
#import "Redesigned/Lyrics/SGRKaraokeInternal.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"
#import "Shared/Fonts/Fonts.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Redesigned/Kit/SGRRefinements.h"
#import "Shared/Sing/Sing.h"
#import "Shared/Haptics/Haptics.h"
#import "Shared/Player/SGPlayingArtwork.h"
#include "awake.inc"

@implementation SPTPlayerTrack
@end
@implementation SPTPlayerState
@end
@implementation SPTPlayerOptions
@end
@implementation SPTPlayerOptionOverrides
@end
@interface LandscapeState : SPTPlayerState
@property(nonatomic, strong) id restrictions;
@end
@implementation LandscapeState
@end

static SPTPlayerState *state;
static NSHashTable *observers;
static NSMutableDictionary *answers;
static BOOL translations, simplify;

void SGTitleHarnessState(id uri, NSString *title, NSString *artist, BOOL paused) {
    SPTPlayerTrack *track = [SPTPlayerTrack new];
    [track setValue:uri forKey:@"URI"];
    [track setValue:title forKey:@"trackTitle"];
    [track setValue:artist forKey:@"artistName"];
    state = [LandscapeState new];
    [state setValue:[SPTPlayerOptions new] forKey:@"options"];
    [state setValue:track forKey:@"track"];
    [state setValue:@(paused) forKey:@"isPaused"];
    [state setValue:@(!paused) forKey:@"isPlaying"];
    [state setValue:@180 forKey:@"duration"];
    [state setValue:@30 forKey:@"positionAsOfTimestamp"];
    [state setValue:@30 forKey:@"position"];
    [state setValue:@2 forKey:@"playbackSpeed"];
    for (id<SGPlayerStateObserver> observer in observers.allObjects) [observer playerStateDidChange:state];
}
void SGTitleHarnessClearState(void) {
    state = nil;
    for (id<SGPlayerStateObserver> observer in observers.allObjects) [observer playerStateDidChange:nil];
}
SPTPlayerState *SGPlayerState(void) { return state; }
BOOL SGVitrineDJCanRefuse(void) { return NO; }
void SGVitrineDJRefuse(void) {}
BOOL SGVitrineDJOn(void) { return YES; }
void SGNowPlayingSetExtras(NSString *owner, NSDictionary *extras, NSString *title) {}
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) {
    if (!observers) observers = [NSHashTable weakObjectsHashTable];
    [observers addObject:observer];
}
NSUInteger SGTitleHarnessObserverCount(void) { return observers.allObjects.count; }
NSString *SGURIString(id uri) {
    return [uri isKindOfClass:NSURL.class] ? [uri absoluteString] :
        ([uri isKindOfClass:NSString.class] ? uri : nil);
}
void SGTitleHarnessAnswer(NSString *track, NSString *title, NSString *artist) {
    if (!answers) answers = [NSMutableDictionary dictionary];
    answers[track] = @[title, artist];
}
void SGTitleHarnessUseTranslations(BOOL enabled) { translations = enabled; }
void SGTitleHarnessSimplify(BOOL enabled) { simplify = enabled; }
NSString *SGLyricsSimplifiedTitle(NSString *title) { return [title componentsSeparatedByString:@" - "].firstObject; }
NSString *SGLyricsTranslatedTitle(NSString *track, NSString *title, NSString *artist, NSString **shownArtist) {
    NSArray *answer = translations && track ? answers[track] : nil;
    if (shownArtist) *shownArtist = answer ? answer[1] : artist;
    return answer.firstObject;
}
SGAppFont SGAppFontDrawn(void) { return SGAppFontSystem; }
BOOL SGRPlayerTwoColumns(void) { return NO; }
BOOL SGRStarAddOn(void) { return NO; }
BOOL SGRPlainCheckOn(void) { return SGRSavedMarkChosen() == SGRSavedMarkPlainCheck; }
UIView *SGRFindByIdentifier(UIView *root, NSString *identifier, const void *key) { return SGFindIdentifier(root, identifier, key); }
NSNotificationName const SGSimplifyTitlesDidChangeNotification = @"harness.simplify";
// The names are test-local; every subscriber/poster uses the production extern symbols.
NSNotificationName const SGTranslatedTitleDidChangeNotification = @"harness.translatedTitleDidChange";
NSNotificationName const SGTitleTranslationSettingsDidChangeNotification = @"harness.titleSettingsDidChange";
NSNotificationName const SGRNowPlayingArtworkDidChangeNotification = @"harness.artworkDidChange";

BOOL SGRedesignedUI(void) { return YES; }
NSInteger SGInt(NSString *key, NSInteger fallback) {
    return [NSUserDefaults.standardUserDefaults objectForKey:key] ? [NSUserDefaults.standardUserDefaults integerForKey:key] : fallback;
}
void SGPresentDark(UIViewController *controller) {}
void SGPrefsChanged(void) {}
BOOL SGEnabled(NSString *key) {
    if ([key isEqual:SGRKeyLyricsLandscape]) return [NSUserDefaults.standardUserDefaults boolForKey:key];
    return [key isEqualToString:SGRKeyLyricsAutoHide];
}
SGRLyricsHide SGRLyricsHideMode(void) { return SGRLyricsHideAll; }
BOOL SGTitleHarnessMissingLines, SGTitleHarnessLoading, SGTitleHarnessLyricsClosed;
BOOL SGRPlayerLyricsAvailable(void) { return !SGTitleHarnessMissingLines && !SGTitleHarnessLoading; }
BOOL SGRPlayerLyricsNone(void) { return SGTitleHarnessMissingLines; }
NSString *SGKaraokePlayingTrack(void) { return SGURIString(state.track.URI); }
NSArray *SGKaraokeLinesForTrack(NSString *trackID) {
    if (!trackID || !SGRPlayerLyricsAvailable()) return nil;
    return SGRPlayerLyricLineOn() ? SGKaraokeEstimatedLines(@[@30000, @34000], @[@"Verse", @"Next"]) : SGKaraokeStaticLines(@[@"Verse"]);
}
NSNotificationName const SGKaraokeLinesKeptNotification = @"harness.kept";
NSNotificationName const SGLyricsOffsetsDidChangeNotification = @"harness.lyricsOffsets";
NSNotificationName const SGLyricsWordTimingDidChangeNotification = @"harness.wordTiming";
NSNotificationName const SGRQueueSheetPlacedNotification = @"harness.queuePlaced";
NSInteger SGLyricsTrackOffsetMs(NSString *track) { return 0; }
NSInteger SGLyricsRouteOffsetMs(void) { return 0; }
void SGRSeekTapForget(void) {}
BOOL SGRPlayerLyricLineOn(void) { return [NSUserDefaults.standardUserDefaults boolForKey:SGRKeyPlayerLyricLine]; }
BOOL SGRPlayerLyricLineWanted(void) { return SGRPlayerLyricLineOn() && SGRPlayerLyricsAvailable(); }
BOOL SGRPlayerLineSmall(void) { return NO; }
void SGRPlayerHoldField(void) {}
void SGGestureAttach(UIView *host) {}
NSString *const SGDJMark = @"spotify:internal:vitrine-dj:";
BOOL SGRKaraokeReadsRightToLeft(NSString *text) { return NO; }
void SGRedesignForceFlags(NSString *owner, NSDictionary<NSString *, id> *flags) {}
@implementation SGRKaraokeBreakView
- (instancetype)initWithFont:(UIFont *)font { return [super initWithFrame:CGRectZero]; }
- (void)setInk:(UIColor *)ink {}
- (void)playFrom:(NSInteger)start to:(NSInteger)end {}
- (void)showTime:(double)ms running:(BOOL)running at:(CFTimeInterval)shown {}
@end
NSInteger SGKaraokeDelayMs(void) { return 0; }
void SGRObservePlayerTransition(id owner, void (^changed)(id)) {}
void SGRPlayerToggleLyrics(void) {
    SGTitleHarnessLyricsClosed = !SGTitleHarnessLyricsClosed;
    SGRPlayerLandscapeLinesChanged();
}
UIMenu *SGRPlayerLyricsHoldMenu(UIView *glyph) { return nil; }
UIView *SGRPlayerVolumeRowInked(UIColor *ink, UIColor *empty) { return [UIView new]; }
// The lyrics turned sideways: with them closed the screen is the player's, laid out without lines.
BOOL SGRPlayerLyricsOpen(void) { return !SGTitleHarnessLyricsClosed; }
void SGRPlayerLyricsStayAway(void) {}
BOOL SGRPlayerPageOpen(void) { return SGRPlayerLyricsOpen(); }
void SGRBackdropInkObserve(UIView *view, void (^changed)(void)) {}
UIColor *SGRInkFor(UIView *view, CGFloat alpha, CGFloat lightAlpha, BOOL *plusL) {
    if (plusL) *plusL = NO;
    return [UIColor.whiteColor colorWithAlphaComponent:alpha];
}
BOOL SGFlag(NSString *key, BOOL fallback) {
    if ([key hasPrefix:SGRKeyPlayerLandscape]) return [NSUserDefaults.standardUserDefaults boolForKey:key];
    if ([key isEqual:SGRKeyPlayerCoverCD]) return YES;
    if ([key isEqual:SGKeyLyricsSimplifyTitles]) return simplify;
    if ([key isEqual:SGKeyLyricsTranslateTitles]) return translations;
    return fallback;
}
BOOL landscapeTransitioning;
BOOL SGRPlayerIsTransitioning(void) { return landscapeTransitioning; }
void SGRPlayerPreparePortraitLyricsForReveal(void) {}
NSNotificationName const SGRPlayerVisibilityDidChangeNotification = @"harness.visibility";
NSString *const SGPlayerTransitionNotification = @"harness.playerTransition";
NSString *const SGPlayerTransitionEndedNotification = @"harness.playerTransitionEnded";
double landscapeSeek = -1;
void SGKaraokeSeek(NSInteger ms) { landscapeSeek = ms / 1000.0; }
NSInteger SGKaraokePositionMs(void) { return state.position * 1000; }
BOOL SGRPlayerCoveredBySheet(void) { return NO; }
UIView *SGRPlayerSpotifyView(void) { return SGRPlayerSaveControl().superview; }
BOOL SGTitleHarnessVideo;
BOOL SGRPlayerVideoShowing(void) { return SGTitleHarnessVideo; }
BOOL SGRAppTurns(void) { return getenv("LANDSCAPE_DEVICE") && !strcmp(getenv("LANDSCAPE_DEVICE"), "both"); }
BOOL SGRSideways(UIView *view) { return NO; }
CGFloat SGRSidewaysHeaderHeight(void) { return 0; }
void SGRTabBarTurned(void) {}
BOOL SGHidden(NSString *key) { return NO; }
BOOL SGRSystemMenuHolds(UIViewController *sheet) { return NO; }
BOOL SGOpenSpotifyURI(NSURL *uri) { return NO; }
BOOL SGRPlayerVolumeOn(void) { return YES; }
UIView *SGRPlayerMakeVolumeRow(void) { return [UIView new]; }
UIButton *SGRPlayerMenuIn(UIView *host, dispatch_block_t turnBack) {
    UIButton *more = [UIButton new];
    more.accessibilityLabel = @"More";
    [host addSubview:more];
    return more;
}
SGRGlyphButton *SGRPlayerLyricsGlyphIn(UIView *host) {
    SGRGlyphButton *glyph = [SGRGlyphButton buttonWithSymbol:@"quote.bubble" pointSize:20 title:@"Lyrics"];
    glyph.onTap = ^{ SGRPlayerToggleLyrics(); };
    [host addSubview:glyph];
    return glyph;
}
UIView *SGRPlayerFooterGlyph(SGRGlyphButton *button, NSString *name) { return button.glyph; }
void SGRPlayerOpenConnect(void) {}
void SGRPlayerShowRoute(SGRGlyphView *glyph) {}
NSString *SGRPlayerRouteName(void) { return nil; }
UIColor *SGRPlayerLitColor(void) { return UIColor.systemGreenColor; }
CGFloat SGRPlayerCoverScale(void) { return 1; }
CGFloat SGRPlayerCoverRadius(void) { return SGRRadiusArtwork; }
SGRSavedMark SGRSavedMarkChosen(void) { return SGInt(SGRKeySavedMark, SGRSavedMarkSpotify); }
SGSingState SGSingCurrentState(void) { return 0; }
void SGPlayFeedback(SGFeedback feedback) {}
void SGScrubBegan(float position) {}
void SGScrubMoved(float position) {}
NSURL *SGRPlayerMotionClip(UIImage **poster) { return nil; }
NSNotificationName const SGRPlayerMotionDidChangeNotification = @"harness.motion";
NSNotificationName const SGRPlayerRouteDidChangeNotification = @"harness.route";
NSNotificationName const SGTrackColorsChanged = @"harness.ink";
NSNumber *SGTrackColorRGB(NSString *field, NSString *track, NSString *album) { return nil; }
UIColor *SGColorRGB(NSInteger rgb) { return nil; }
@interface LandscapePlayer : NSObject
@end
@implementation LandscapePlayer
- (id)pause:(id)options { return nil; }
- (void)seekTo:(double)seconds { landscapeSeek = seconds; }
- (id)setOptions:(SPTPlayerOptionOverrides *)options loggingParams:(id)params {
    [state.options setValue:options.repeatingContext forKey:@"repeatingContext"];
    [state.options setValue:options.repeatingTrack forKey:@"repeatingTrack"];
    return nil;
}
@end
id SGKaraokePlayer(void) { return [LandscapePlayer new]; }
id SGPlayer(void) { return SGKaraokePlayer(); }
BOOL SGRPlayerCanShuffle(SPTPlayerState *current) { return current.track != nil; }
void SGRPlayerToggleShuffle(void) { [state.options setValue:@YES forKey:@"shufflingContext"]; }
#include "repeat.inc"
UIImage *SGTitleHarnessArtwork;
NSString *SGTitleHarnessArtworkOwner;
NSNotificationName const SGCurrentArtworkDidChange = @"harness.currentArtwork";
UIImage *SGCurrentArtwork(void) {
    return [SGTitleHarnessArtworkOwner isEqual:SGURIString(state.track.URI)] ? SGTitleHarnessArtwork : nil;
}
NSString *SGRTrackArtworkSource(SPTPlayerTrack *track, NSURL **url) {
    NSString *uri = SGURIString(track.URI);
    return [uri isEqual:@"spotify:track:no-source"] || [uri hasPrefix:@"spotify:local:"] ? nil : uri;
}
UIImage *SGRNowPlayingArtwork(NSString **uri, NSString **identity) {
    if (uri) *uri = SGTitleHarnessArtwork ? (SGTitleHarnessArtworkOwner ?: SGURIString(state.track.URI)) : nil;
    return SGTitleHarnessArtwork;
}
UIColor *SGRAccentColor(void) { return nil; }

SGRPlayerBackgroundKind SGRPlayerBackground(void) {
    return [NSUserDefaults.standardUserDefaults integerForKey:SGRKeyPlayerBackground];
}
SGRPlayerBackgroundKind SGRPlayerRenderedBackground(void) { return SGRPlayerBackground(); }
BOOL SGRPlayerTrackHasNoClip(void) { return [SGURIString(state.track.URI) isEqual:@"spotify:track:no-clip"]; }
BOOL SGRPlayerNoClipHoldEnabled(void) { return NO; }
void SGRPlayerConfigureField(SGRArtworkField *field, BOOL withoutClip) {
    SGRPlayerBackgroundKind kind = SGRPlayerBackground();
    field.flows = kind == SGRPlayerBackgroundColours || (kind == SGRPlayerBackgroundAnimated && withoutClip);
    field.fluid = !field.flows && kind != SGRPlayerBackgroundStill;
}
UIView *SGRPlayerBackdropPreview(void) {
    SGRPlayerBackgroundKind kind = SGRPlayerBackground();
    if (SGRPlayerBackgroundFromArtwork(kind)) return nil;
    UIView *preview = [UIView new];
    preview.tag = kind;
    return preview;
}
void SGRPlayerBackdropLaidOut(SGRArtworkField *field) { HARNESS_FAIL(@"landscape replaced portrait backdrop"); }

NSNotificationName const SGRFieldColorDidChangeNotification = @"harness.fieldColor";
@implementation SGRArtworkField
- (UIColor *)fieldColor { return UIColor.blackColor; }
- (void)clearArtwork { self.layer.contents = nil; }
- (void)setArtwork:(UIImage *)image identity:(NSString *)identity animated:(BOOL)animated { if (image) self.layer.contents = (__bridge id)image.CGImage; }
- (void)setProvisionalColor:(UIColor *)color {}
- (void)holdPage:(UIView *)page {}
- (void)showPage {}
@end
@implementation SGRKaraokeView
- (instancetype)initWithSampleLines:(NSArray *)lines length:(NSInteger)length { return [self initWithFrame:CGRectZero]; }
- (void)syncSiblings {}
@end
