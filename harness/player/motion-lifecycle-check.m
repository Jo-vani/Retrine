// The player clip's lifecycle (issue #82), with production code from PlayerField.x and PlayerMotion.x pasted in by
// motion-lifecycle-check.sh. A drag that closes the player a little and is let go back, and Notification Center
// pulled over the player, keep the clip on screen. Switching apps keeps it too, without walking in the background;
// a memory warning, a close that ends and a player that is really gone let it go. The field goes on drawing through a close that
// is dragged; a song without a clip keeps its Still or Colors field while it is walked again; and the field is Fluid
// under the Visualizer and the full-screen cover, whatever was stored before them. Fails through harness-fail.h.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>
#import "Redesigned/Kit/SGRRestyle.h"
#import "Redesigned/Kit/SGRAnimatedCovers.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/ShaderPort/SGShaderPort.h"
#import "Core/SGPrefs.h"
#import "Core/SGPowerMode.h"
#import "harness-wait.h"

NSString *const SGPlayerTransitionEndedNotification = @"spotifyglass.playerTransitionEnded";
static UIApplicationState harnessAppState = UIApplicationStateActive;
static BOOL harnessCD;
#define SGRKeyPlayerCoverCD @"cd"
#define SGRKeyPlayerAnimatedVisualiser @"visualiser"
BOOL SGFlag(NSString *key, BOOL fallback) { return [key isEqual:SGRKeyPlayerCoverCD] ? harnessCD : fallback; }
BOOL SGEnabled(NSString *key) { return SGFlag(key, YES); }
void SGSetEnabled(NSString *key, BOOL on) {}
SPTPlayerState *SGPlayerState(void) { return nil; }
static UIView *inkSource;
static UIWindow *coveredWindow;
static BOOL inkMoving, clipMoving, visualiserMoving;
static void SGRBackdropInkSetSource(UIView *source, BOOL moving) { inkSource = source; inkMoving = moving; }
static void SGRBackdropInkFollow(NSTimeInterval duration) {}
static BOOL SGRPlayerMotionMoving(void) { return clipMoving; }
static BOOL SGRPlayerVisualiserMoving(void) { return visualiserMoving; }
static BOOL SGRPlayerLandscapeCovers(UIWindow *window) { return window && window == coveredWindow; }
static void SGRPlayerLandscapeBackgroundChanged(void) {}
static void resumeCoverAccent(void) {}
BOOL SGRPlayerTrackHasNoClip(void);
void SGRPlayerHoldField(void);
static BOOL fieldHeld(BOOL withoutClip) { return NO; }
#include "kinds.inc"
static SGRPlayerBackgroundKind storedNoClip = SGRPlayerBackgroundColours;
static BOOL stillOn, visualiserOn;
static SGRPlayerBackgroundKind SGRPlayerArtworkBackground(void) { return SGRPlayerBackgroundAnimated; }
static SGRPlayerBackgroundKind SGRPlayerBackground(void) { return SGRPlayerBackgroundAnimated; }
static SGRPlayerBackgroundKind SGRPlayerNoClipBackground(void) { return storedNoClip; }
static BOOL SGRPlayerStillOn(void) { return stillOn; }
static BOOL SGRPlayerAnimatedVisualiserOn(void) { return visualiserOn; }

// The field in the player: the overlay above it is what Spotify's animator fades to its end alpha.
@interface MotionScreen : UIView
@property UISceneActivationState activationState;
@end
@implementation MotionScreen
- (id)windowScene { return self; }
@end
static MotionScreen *screen;
static BOOL inScreen;   // set once the hierarchy is built: UIKit's own addSubview: asks the real window
// Each change of what the field draws (flows, fluid) is counted: one is a blur or palette read again.
static int redraws;
@interface SGRArtworkField : UIView
@property (nonatomic) BOOL offscreen, motionHeld;
@property (nonatomic) BOOL artworkMoving, backdropCovered, covered;
@property (nonatomic) BOOL flows, fluid, showsBackdrop;
@end
@implementation SGRArtworkField
- (UIWindow *)window { return inScreen ? (UIWindow *)screen : nil; }
- (CGRect)convertRect:(CGRect)rect toView:(UIView *)view { return screen.bounds; }
- (void)setFlows:(BOOL)flows {
    if (flows != _flows) redraws++;
    _flows = flows;
}
- (void)setFluid:(BOOL)fluid {
    if (fluid != _fluid) redraws++;
    _fluid = fluid;
}
@end

#include "field.inc"

#pragma mark - doubles for PlayerMotion.x

#define SGLog(...) do {} while (0)
static const CGFloat kSquareAspect = 1.05;
static const NSTimeInterval SGRCrossfade = 0.35;

@interface SGRPlayerMotionView : UIView
@property (nonatomic) BOOL inCover;
@property (nonatomic, copy) void (^gaveUp)(NSString *);
@property (nonatomic, strong) UIImage *stillImage;
- (void)playFile:(NSURL *)file poster:(UIImage *)poster;
- (void)showStill:(UIImage *)cover;
- (void)handover;
- (void)setBlurred:(BOOL)blurred animated:(BOOL)animated;
- (void)stop;
- (void)retireDecoder;
- (void)appear:(BOOL)animated then:(dispatch_block_t)done;
- (void)disappear:(dispatch_block_t)done;
@end
static dispatch_block_t finishIncoming;
static BOOL holdIncoming, liveFades;
@implementation SGRPlayerMotionView
- (UIWindow *)window { return inScreen ? (UIWindow *)screen : nil; }
- (void)removeFromSuperview {
    BOOL visible = inScreen;
    inScreen = NO;
    [super removeFromSuperview];
    inScreen = visible;
}
- (void)playFile:(NSURL *)file poster:(UIImage *)poster {}
- (void)showStill:(UIImage *)cover { self.stillImage = cover; }
- (void)handover {}
- (void)setBlurred:(BOOL)blurred animated:(BOOL)animated {}
- (void)stop {}
- (void)retireDecoder {}
- (void)fadeTo:(float)opacity then:(dispatch_block_t)done {
    CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath:@"opacity"];
    fade.duration = SGRCrossfade;
    fade.fromValue = @(1 - opacity);
    fade.toValue = @(opacity);
    [CATransaction begin];
    [CATransaction setCompletionBlock:done];
    self.layer.opacity = opacity;
    [self.layer addAnimation:fade forKey:@"opacity"];
    [CATransaction commit];
}
- (void)disappear:(dispatch_block_t)done {
    if (liveFades) [self fadeTo:0 then:done];
    else done();
}
- (void)appear:(BOOL)animated then:(dispatch_block_t)done {
    if (animated && liveFades) [self fadeTo:1 then:done];
    else if (animated && holdIncoming) finishIncoming = [done copy];
    else done();
}
@end

// The track Spotify reports playing, and whether the follower walks it on a restart, as SGMotionFollower does.
static NSString *harnessPlayingURI;
static BOOL beginTrack(NSString *track);

@interface FollowerDouble : NSObject
@property (nonatomic, copy) NSString *foundSource;
@property (nonatomic) int restarts;
@property (nonatomic) BOOL walks;
@property (nonatomic) BOOL lookup;
- (void)suspend;
- (void)restart;
@end
@implementation FollowerDouble
- (void)suspend { self.lookup = NO; }
- (void)restart {
    self.restarts++;
    if (self.walks && harnessPlayingURI) self.lookup = beginTrack(harnessPlayingURI);
}
@end

static SGRPlayerMotionView *sg_motion, *sg_coverClip;
static UIView *sg_customVideo;
@interface MotionMixDouble : NSObject
@property(nonatomic) SGRPlayerMotionView *picture;
@property(nonatomic) BOOL superseded, reserved;
@end
static MotionMixDouble *sg_mix;
static id sg_ahead;
static NSString *sg_shownUID;
static BOOL reserveMix(NSString *track) { return NO; }
static BOOL mixOwnsAnswer(NSURL *file) { return NO; }
static void SGRPlayerMixStageLostCover(void) {}
static NSString *sg_track, *sg_shown, *sg_stillOf;
static NSURL *sg_motionFile;
static UIImage *sg_motionPoster;
static NSDictionary *sg_shownChoice;
#define SGAlbumCoverChoice(uri, error) nil
static NSUInteger sg_begun;
static BOOL sg_inactive;
static FollowerDouble *sg_follower;

static int clears, rebuilds, posterReads;
static BOOL lastClearAnimated;
static UIImage *tallPoster;

static void forget(void) {
    sg_motion = sg_coverClip = nil;
    sg_shown = sg_stillOf = nil;
    sg_motionFile = nil;
    sg_motionPoster = nil;
}

static BOOL sg_covering;
static void clearPresentation(BOOL animated);
static void clear(BOOL animated) {
    clears++;
    lastClearAnimated = animated;
    clearPresentation(animated);
}

static NSString *sg_noClip;
static const NSTimeInterval kHandOver = 0.4;
static int visualiserUpdates;
static BOOL harnessAnimated = YES, harnessMotionAllowed = YES;
static BOOL holdPoster;
static void (^pendingPoster)(UIImage *);
static UIImage *harnessArtwork;
static NSString *harnessArtworkURI, *harnessArtworkIdentity;
static BOOL motionAllowed(void) { return harnessMotionAllowed; }
BOOL SGRPlayerNativeVideoShowing(void);
static BOOL animatedBackground(void) { return harnessAnimated && !SGRPlayerNativeVideoShowing(); }
static BOOL clipWanted(void) { return animatedBackground() && harnessMotionAllowed; }
static NSURL *SGRPlayerTrackCoverURL(SPTPlayerTrack *track, NSString *album, BOOL small) { return nil; }
static UIImage *SGRNowPlayingArtwork(NSString **uri, NSString **identity) {
    if (uri) *uri = harnessArtworkURI;
    if (identity) *identity = harnessArtworkIdentity;
    return harnessArtwork;
}
static void SGRPlayerVisualiserUpdate(void) { visualiserUpdates++; }

static void SGMotionPoster(NSURL *file, void (^done)(UIImage *poster)) {
    posterReads++;
    if (holdPoster) pendingPoster = [done copy];
    else done(tallPoster);
}

static UIView *fixtureSleeve;
static void attachCoverClip(void) {
    if (!sg_coverClip) return;
    inScreen = NO;
    [fixtureSleeve addSubview:sg_coverClip];
    inScreen = YES;
}
static void SGRPlayerCoverRolesChanged(void) {}

static void clipFailed(NSString *track);
static void SGRPlayerLyricClipChanged(void) {}
static void layOut(void) {
    rebuilds++;
    if (!liveFades || !sg_motion || sg_motion.superview == sg_field) return;
    inScreen = NO;
    sg_motion.frame = sg_field.bounds;
    [sg_field addSubview:sg_motion];
    inScreen = YES;
}

#define SG_CLOVER 1
NSNotificationName const SGShaderPortMotionChanged = @"shader.motion";
static SGShaderPortCoverage shaderCoverageMode;
SGShaderPortCoverage SGShaderPortFieldCoverage(UIView *field) { return shaderCoverageMode; }
static BOOL lyricsOpen, pageOpen;
static BOOL SGRPlayerLyricsOpen(void) { return lyricsOpen; }
static BOOL SGRPlayerPageOpen(void) { return pageOpen; }
static __weak UIView *sg_replacedCoverList;
static UIView *SGRPlayerCoverList(void) { return fixtureSleeve; }
static UIView *reusedTilt;
static NSArray<UIView *> *playerTilts(void) { return reusedTilt ? @[reusedTilt] : @[]; }
static UIView *audioCoverCellOf(UIView *tilt) { return tilt.superview; }
#define sleeveShown (SGRPlayerCoverList().layer.mask == nil)
static void SGRPlayerRefreshCoverSpin(void) {}
static void SGRPlayerBackdropLyricsChanged(void) {}
static void SGRPlayerRefreshControlsBlur(void) {}
@protocol FixtureVideo
- (void)refresh;
@end
static id<FixtureVideo> SGCustomVideos(void) { return nil; }
static BOOL skinVideo, landscapeVideo;
static void SGRPlayerSkinUpdate(void) { skinVideo = SGRPlayerNativeVideoShowing(); }
static void SGRPlayerLandscapeVideoChanged(void) { landscapeVideo = SGRPlayerNativeVideoShowing(); }
#include "motion.inc"
#include "events.inc"

@interface FixtureTransitionContext : NSObject
@property (nonatomic) BOOL cancelled;
@end
@implementation FixtureTransitionContext
- (BOOL)isCancelled { return self.cancelled; }
@end

@interface FixtureTransitionCoordinator : NSObject
@property (nonatomic) NSTimeInterval transitionDuration;
@property (nonatomic) BOOL initiallyInteractive;
@property (nonatomic, copy) void (^completion)(id);
- (BOOL)animateAlongsideTransition:(void (^)(id))animation completion:(void (^)(id))completion;
@end
@implementation FixtureTransitionCoordinator
- (BOOL)animateAlongsideTransition:(void (^)(id))animation completion:(void (^)(id))completion {
    self.completion = completion;
    return YES;
}
@end

@interface FixtureTransitionController : UIViewController
@property (nonatomic, strong) id fixtureCoordinator;
@end
@implementation FixtureTransitionController
- (id<UIViewControllerTransitionCoordinator>)transitionCoordinator { return self.fixtureCoordinator; }
@end

static void transitionProducer(void) {
    __block int started = 0, ended = 0;
    id startToken = [NSNotificationCenter.defaultCenter addObserverForName:SGPlayerTransitionNotification object:nil queue:nil
        usingBlock:^(NSNotification *note) { started++; }];
    id endToken = [NSNotificationCenter.defaultCenter addObserverForName:SGPlayerTransitionEndedNotification object:nil queue:nil
        usingBlock:^(NSNotification *note) { ended++; }];

    FixtureTransitionController *vc = [FixtureTransitionController new];
    // 1. Non-animated open notifies ended once; a duplicate non-animated open does not spam ended.
    announceTransition(vc, NO, YES, @"opens");
    HARNESS_CHECK(SGPlayerTransitionEnds() == 0 && started == 0 && ended == 1);
    announceTransition(vc, NO, YES, @"opens");
    HARNESS_CHECK(SGPlayerTransitionEnds() == 0 && started == 0 && ended == 1);

    // 2. Animated close interrupted by a coordinator-less open: clears sg_transitionEnds,
    //    posts ended, and invalidates the stale animated completion.
    FixtureTransitionCoordinator *closeCoord = [FixtureTransitionCoordinator new];
    closeCoord.transitionDuration = 0.4;
    vc.fixtureCoordinator = closeCoord;
    announceTransition(vc, YES, NO, @"closes");
    HARNESS_CHECK(SGPlayerTransitionEnds() > 0 && started == 1 && ended == 1 && closeCoord.completion != nil);
    HARNESS_CHECK(SGPlayerRenderHoldEnds() == SGPlayerTransitionEnds());
    vc.fixtureCoordinator = nil;
    announceTransition(vc, YES, YES, @"opens");
    HARNESS_CHECK(SGPlayerTransitionEnds() == 0 && started == 1 && ended == 2);
    FixtureTransitionContext *staleCtx = [FixtureTransitionContext new];
    closeCoord.completion(staleCtx);
    HARNESS_CHECK(SGPlayerTransitionEnds() == 0 && ended == 2);

    // 3. Cancelled animated close restores open state so a following non-animated close notifies ended.
    FixtureTransitionCoordinator *cancelCoord = [FixtureTransitionCoordinator new];
    cancelCoord.transitionDuration = 0.3;
    cancelCoord.initiallyInteractive = YES;
    vc.fixtureCoordinator = cancelCoord;
    announceTransition(vc, YES, NO, @"closes");
    HARNESS_CHECK(SGPlayerTransitionEnds() > 0 && started == 2 && ended == 2);
    HARNESS_CHECK(!SGPlayerRenderHoldEnds());
    FixtureTransitionContext *cancelledCtx = [FixtureTransitionContext new];
    cancelledCtx.cancelled = YES;
    cancelCoord.completion(cancelledCtx);
    HARNESS_CHECK(SGPlayerTransitionEnds() == 0 && ended == 3);
    vc.fixtureCoordinator = nil;
    announceTransition(vc, NO, NO, @"closes");
    HARNESS_CHECK(SGPlayerTransitionEnds() == 0 && ended == 4);

    vc.fixtureCoordinator = closeCoord;
    announceTransition(vc, YES, YES, @"opens");
    HARNESS_CHECK(SGPlayerRenderHoldEnds() > 0);
    closeCoord.completion(staleCtx);
    vc.fixtureCoordinator = cancelCoord;
    announceTransition(vc, YES, NO, @"closes");
    HARNESS_CHECK(!SGPlayerRenderHoldEnds() && SGPlayerTransitionEnds() > 0);
    cancelCoord.completion(staleCtx);
    HARNESS_CHECK(!SGPlayerTransitionEnds() && !SGPlayerRenderHoldEnds() && ended == 6);

    [NSNotificationCenter.defaultCenter removeObserver:startToken];
    [NSNotificationCenter.defaultCenter removeObserver:endToken];
    puts("motion lifecycle: PlayerEvents transition producer passed");
}

#pragma mark - the scenarios

static UIView *overlay;
static int posts;
static NSURL *fileA, *fileB;
static NSString *const kTrack = @"spotify:track:a";

@interface InteractiveFieldController : FixtureFieldController @end
@implementation InteractiveFieldController
- (id<UIViewControllerTransitionCoordinator>)transitionCoordinator { return (id)self; }
- (BOOL)initiallyInteractive { return YES; }
- (UIView *)viewForKey:(UITransitionContextViewKey)key {
    return [key isEqual:UITransitionContextFromViewKey] ? overlay : nil;
}
@end

static UIImage *imageOf(size_t width, size_t height) {
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(NULL, width, height, 8, 0, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGImageRef image = CGBitmapContextCreateImage(context);
    UIImage *picture = [UIImage imageWithCGImage:image];
    CGImageRelease(image);
    CGContextRelease(context);
    CGColorSpaceRelease(space);
    return picture;
}

static void post(NSNotificationName name) {
    [NSNotificationCenter.defaultCenter postNotificationName:name object:nil];
}

// Spotify's animator writing the overlay's alpha; SGRObserveVisibility reports the setter.
static void overlayAlpha(CGFloat alpha) {
    overlay.alpha = alpha;
    visibilityChanged();
}

// The player open and in front, the clip of the playing track on screen, counters at zero.
static SGRPlayerMotionView *seat(void) {
    harnessAppState = UIApplicationStateActive;
    sg_inactive = NO;
    overlay.alpha = 1;
    field_viewWillAppear();
    field_viewDidAppear();
    HARNESS_CHECK(SGRPlayerIsVisible() && !SGRPlayerClosePending());
    sg_track = sg_shown = kTrack;
    sg_motion = [SGRPlayerMotionView new];
    sg_motionFile = fileA;
    clears = rebuilds = posterReads = posts = 0;
    sg_follower.restarts = 0;
    return sg_motion;
}

static void setShader(SGShaderPortCoverage mode) {
    shaderCoverageMode = mode;
    [NSNotificationCenter.defaultCenter postNotificationName:SGShaderPortMotionChanged object:sg_field];
}

static void shaderCoverage(void) {
    seat();
    harnessPlayingURI = kTrack;
    sg_follower.walks = YES;
    holdPoster = YES;
    motion_found(kTrack, fileB);
    HARNESS_CHECK(pendingPoster);
    setShader(SGShaderPortFieldAndCover);
    HARNESS_CHECK(!sg_motion && !sg_coverClip && !sg_follower.lookup && !lastClearAnimated);
    harnessPlayingURI = @"spotify:track:covered";
    [sg_follower restart];
    HARNESS_CHECK(!sg_follower.lookup);
    setShader(SGShaderPortUncovered);
    HARNESS_CHECK(sg_follower.lookup && [sg_track isEqual:harnessPlayingURI]);
    pendingPoster(tallPoster);
    pendingPoster = nil;
    holdPoster = NO;
    HARNESS_CHECK(!sg_motion);
    motion_found(harnessPlayingURI, fileB);
    HARNESS_CHECK(sg_motion && [sg_shown isEqual:harnessPlayingURI]);
    sg_follower.walks = NO;
    harnessPlayingURI = nil;
    puts("motion lifecycle: shader coverage cancels lookup, rejects stale posters and restores the latest clip");
}

static void fieldOnlyShader(void) {
    stillOn = YES;
    for (NSNumber *fallback in @[@NO, @YES]) {
        seat();
        harnessPlayingURI = kTrack;
        sg_follower.walks = YES;
        if (fallback.boolValue) {
            harnessArtwork = imageOf(320, 320);
            harnessArtworkURI = kTrack;
            harnessArtworkIdentity = @"full-still";
            motion_found(kTrack, nil);
            HARNESS_CHECK(sg_motion.stillImage == harnessArtwork);
        }
        cover(YES);
        setShader(SGShaderPortFieldOnly);
        HARNESS_CHECK(!sg_motion && !sg_follower.lookup && sg_field.covered && SGRPlayerCoverHidden() && !sleeveShown);
        setShader(SGShaderPortUncovered);
        HARNESS_CHECK(sg_follower.lookup && sg_field.covered == fallback.boolValue);
        if (fallback.boolValue) HARNESS_CHECK(sg_motion.stillImage == harnessArtwork);
        else {
            motion_found(kTrack, fileA);
            HARNESS_CHECK(sg_motion && !sg_stillOf);
        }
        sg_noClip = nil;
        forget();
    }
    harnessArtwork = nil;
    harnessArtworkURI = harnessArtworkIdentity = nil;
    stillOn = NO;
    seat();
    setShader(SGShaderPortFieldOnly);
    HARNESS_CHECK(consumerVisible());
    pageOpen = lyricsOpen = YES;
    SGRPlayerMotionLyricsChanged();
    replaceCoverList(YES);
    HARNESS_CHECK(!sg_follower.lookup && !sg_motion && sg_field.covered);
    lyricsOpen = NO;
    SGRPlayerMotionLyricsChanged();
    HARNESS_CHECK(!SGRPlayerLyricsOpen() && SGRPlayerPageOpen() && !sg_follower.lookup && fixtureSleeve.alpha == 0);
    pageOpen = NO;
    SGRPlayerMotionLyricsChanged();
    HARNESS_CHECK(!sg_follower.lookup && fixtureSleeve.alpha == 0);
    replaceCoverList(NO);
    HARNESS_CHECK(sg_follower.lookup && !SGRPlayerCoverHidden() && sleeveShown && sg_field.covered);
    // Wide Queue has neither page flag, but the thumbnail still replaces the native sleeve.
    replaceCoverList(YES);
    HARNESS_CHECK(!sg_follower.lookup && fixtureSleeve.alpha == 0);
    replaceCoverList(NO);
    HARNESS_CHECK(sg_follower.lookup && fixtureSleeve.alpha == 1);
    setShader(SGShaderPortUncovered);
    HARNESS_CHECK(!sg_field.covered);
    sg_follower.walks = NO;
    harnessPlayingURI = nil;
    puts("motion lifecycle: field-only shader preserves full-screen slots; Lyrics to Queue and wide Queue resume only on sleeve restoration");
}

static void owningScene(void) {
    SGRPlayerMotionView *clip = seat();
    harnessPlayingURI = kTrack;
    sg_follower.walks = YES;
    screen.activationState = UISceneActivationStateBackground;
    [NSNotificationCenter.defaultCenter postNotificationName:UISceneDidEnterBackgroundNotification object:screen];
    motion_found(kTrack, fileB);
    HARNESS_CHECK(!sg_follower.lookup && sg_motion == clip && !posterReads);
    screen.activationState = UISceneActivationStateForegroundActive;
    [NSNotificationCenter.defaultCenter postNotificationName:UISceneDidActivateNotification object:screen];
    HARNESS_CHECK(sg_follower.lookup && sg_motion == clip);
    sg_follower.walks = NO;
    harnessPlayingURI = nil;
    puts("motion lifecycle: the owning scene suspends lookup without an app-wide background transition");
}

static void dragLetGoBack(void) {
    SGRPlayerMotionView *clip = seat();
    field_viewWillDisappear();
    overlayAlpha(0);   // the close's end alpha, given as the drag starts
    HARNESS_CHECK(!SGRPlayerIsVisible() && SGRPlayerClosePending());
    HARNESS_CHECK(clears == 0 && sg_motion == clip);
    int restartsHeld = sg_follower.restarts;
    // A walk's answer while held is not shown (the player cannot be seen), and nothing is read for it.
    show(kTrack, fileA);
    HARNESS_CHECK(posterReads == 0 && rebuilds == 0 && sg_motion == clip);
    overlayAlpha(1);   // the animator ends where it began
    field_viewWillAppear();
    field_viewDidAppear();
    HARNESS_CHECK(SGRPlayerIsVisible() && !SGRPlayerClosePending());
    HARNESS_CHECK(clears == 0 && sg_motion == clip);
    HARNESS_CHECK(sg_follower.restarts > restartsHeld);   // walked again once seen
    // The walk finds the file on screen: the clip plays on, no poster is read and no copy fades in.
    show(kTrack, fileA);
    HARNESS_CHECK(posterReads == 0 && rebuilds == 0 && sg_motion == clip && [sg_shown isEqualToString:kTrack]);
    // Another file for the track (its Canvas came late) still replaces it.
    show(kTrack, fileB);
    HARNESS_CHECK(posterReads == 1 && rebuilds == 1 && sg_motion && sg_motion != clip);
    puts("motion lifecycle: a close dragged a little and let go back keeps the clip");
}

// The field goes on drawing while the close is dragged, and stops once the close is over.
static void fieldThroughDrag(void) {
    seat();
    SGRArtworkField *field = sg_field;
    HARNESS_CHECK(!field.offscreen);
    FixtureFieldController *automatic = fieldController;
    fieldController = [InteractiveFieldController new];
    fieldController.view = overlay;
    field_viewWillDisappear();
    overlayAlpha(0);
    HARNESS_CHECK(SGRPlayerIsVisible() && !field.offscreen);
    overlayAlpha(1);
    field_viewWillAppear();
    field_viewDidAppear();
    fieldController.view = nil;
    fieldController = automatic;
    field_viewWillDisappear();
    overlayAlpha(0);
    HARNESS_CHECK(!SGRPlayerIsVisible() && SGRPlayerClosePending() && !field.offscreen);
    overlayAlpha(0.5);
    HARNESS_CHECK(!field.offscreen);
    overlayAlpha(1);
    field_viewWillAppear();
    field_viewDidAppear();
    HARNESS_CHECK(!field.offscreen);
    // Let go to close: ended by viewDidDisappear.
    field_viewWillDisappear();
    overlayAlpha(0);
    HARNESS_CHECK(!field.offscreen);
    field_viewDidDisappear();
    HARNESS_CHECK(!SGRPlayerClosePending() && field.offscreen);
    // Ended by the coordinator alone.
    seat();
    field_viewWillDisappear();
    overlayAlpha(0);
    HARNESS_CHECK(!field.offscreen);
    post(SGPlayerTransitionEndedNotification);
    HARNESS_CHECK(!SGRPlayerClosePending() && field.offscreen);
    // The field out of its window mid close.
    seat();
    field_viewWillDisappear();
    overlayAlpha(0);
    HARNESS_CHECK(!field.offscreen);
    inScreen = NO;
    visibilityChanged();
    HARNESS_CHECK(!SGRPlayerClosePending() && field.offscreen);
    inScreen = YES;
    overlayAlpha(1);
    field_viewWillAppear();
    field_viewDidAppear();
    HARNESS_CHECK(!field.offscreen);
    puts("motion lifecycle: the field draws through a dragged close and stops when the close is over");
}

// A song whose walk found no clip, with Colors chosen for it: walking it again (Notification Center, a dragged close
// let go back) keeps the Colors field, and only an answer changes it.
static void noClipWalkedAgain(void) {
    seat();
    forget();
    storedNoClip = SGRPlayerBackgroundColours;
    harnessPlayingURI = kTrack;
    beginTrack(kTrack);
    motion_found(kTrack, nil);
    SGRArtworkField *field = sg_field;
    HARNESS_CHECK(SGRPlayerTrackHasNoClip() && field.flows && !field.fluid);
    redraws = 0;
    sg_follower.walks = YES;
    int restarts = sg_follower.restarts;
    post(UIApplicationWillResignActiveNotification);
    harnessAppState = UIApplicationStateInactive;
    harnessAppState = UIApplicationStateActive;
    post(UIApplicationDidBecomeActiveNotification);
    HARNESS_CHECK(sg_follower.restarts == restarts + 2);
    HARNESS_CHECK(SGRPlayerTrackHasNoClip() && redraws == 0 && field.flows && !field.fluid);
    motion_found(kTrack, nil);
    HARNESS_CHECK(redraws == 0 && field.flows);
    field_viewWillDisappear();
    overlayAlpha(0);
    overlayAlpha(1);
    field_viewWillAppear();
    field_viewDidAppear();
    HARNESS_CHECK(sg_follower.restarts > restarts + 2);
    HARNESS_CHECK(SGRPlayerTrackHasNoClip() && redraws == 0 && field.flows);
    motion_found(kTrack, nil);
    HARNESS_CHECK(redraws == 0 && field.flows && !field.fluid);
    // A clip found for it later (its Canvas came late): Fluid under the clip, and the Visualizer told.
    int updates = visualiserUpdates;
    motion_found(kTrack, fileA);
    HARNESS_CHECK(!SGRPlayerTrackHasNoClip() && field.fluid && !field.flows && visualiserUpdates > updates && sg_motion);
    motion_found(kTrack, nil);
    HARNESS_CHECK(SGRPlayerTrackHasNoClip() && field.flows);
    // Another track has no answer yet: Fluid until its walk gives one.
    harnessPlayingURI = @"spotify:track:b";
    beginTrack(harnessPlayingURI);
    HARNESS_CHECK(!SGRPlayerTrackHasNoClip() && field.fluid && !field.flows);
    motion_found(harnessPlayingURI, nil);
    HARNESS_CHECK(SGRPlayerTrackHasNoClip() && field.flows && !field.fluid);
    sg_follower.walks = NO;
    harnessPlayingURI = nil;
    sg_noClip = nil;
    puts("motion lifecycle: a song without a clip keeps its Colors field while it is walked again");
}

// Still or Colors stored before the Visualizer or the full-screen cover was chosen leaves the field Fluid under them.
static void fieldUnderStandIns(void) {
    SGRArtworkField *field = [[SGRArtworkField alloc] initWithFrame:CGRectZero];
    for (NSNumber *stored in @[@(SGRPlayerBackgroundStill), @(SGRPlayerBackgroundColours)]) {
        storedNoClip = stored.integerValue;
        SGRPlayerConfigureField(field, YES);
        HARNESS_CHECK(field.flows == (storedNoClip == SGRPlayerBackgroundColours) && !field.fluid);
        visualiserOn = YES;
        SGRPlayerConfigureField(field, YES);
        HARNESS_CHECK(field.fluid && !field.flows);
        visualiserOn = NO;
        stillOn = YES;
        SGRPlayerConfigureField(field, NO);
        HARNESS_CHECK(field.fluid && !field.flows);
        SGRPlayerConfigureField(field, YES);
        HARNESS_CHECK(field.fluid && !field.flows);
        stillOn = NO;
    }
    storedNoClip = SGRPlayerBackgroundColours;
    puts("motion lifecycle: the field is Fluid under the Visualizer and the full-screen cover");
}

static void closeEnds(void) {
    seat();
    field_viewWillDisappear();
    overlayAlpha(0);
    HARNESS_CHECK(clears == 0 && sg_motion);
    int before = posts;
    field_viewDidDisappear();
    HARNESS_CHECK(posts == before + 1);   // the end of the close is told, though the player was already unseen
    HARNESS_CHECK(clears == 1 && !lastClearAnimated && !sg_motion);
    HARNESS_CHECK(!SGRPlayerClosePending());
    puts("motion lifecycle: a close that ends lets the clip go at once");
}

static void coveredInk(void) {
    seat();
    HARNESS_CHECK(inkSource == sg_field);
    HARNESS_CHECK(!inkMoving);
    clipMoving = YES;
    SGRPlayerHoldField();
    HARNESS_CHECK(inkMoving);
    clipMoving = NO;
    visualiserMoving = YES;
    SGRPlayerHoldField();
    HARNESS_CHECK(inkMoving);
    visualiserMoving = NO;
    sg_field.artworkMoving = YES;
    SGRPlayerHoldField();
    HARNESS_CHECK(inkMoving);
    sg_field.artworkMoving = NO;
    SGRPlayerHoldField();
    HARNESS_CHECK(!inkMoving);
    coveredWindow = sg_field.window;
    post(SGRPlayerVisibilityDidChangeNotification);
    HARNESS_CHECK(posts == 1 && !inkSource && sg_field.offscreen);
    post(UIApplicationWillResignActiveNotification);
    post(UIApplicationDidBecomeActiveNotification);
    __block BOOL activeDelivered = NO;
    dispatch_async(dispatch_get_main_queue(), ^{ activeDelivered = YES; });
    HARNESS_AWAIT(activeDelivered);
    HARNESS_CHECK(!inkSource);
    coveredWindow = nil;
    post(SGRPlayerVisibilityDidChangeNotification);
    HARNESS_CHECK(posts == 2 && inkSource == sg_field && !sg_field.offscreen);
    puts("backdrop ink: landscape holds sampling across activation and releases it without a second notification");
}

static void closeEndedByCoordinator(void) {
    seat();
    field_viewWillDisappear();
    overlayAlpha(0);
    HARNESS_CHECK(clears == 0 && sg_motion);
    post(SGPlayerTransitionEndedNotification);   // no didDisappear: the coordinator's end alone
    HARNESS_CHECK(clears == 1 && !lastClearAnimated && !sg_motion);
    puts("motion lifecycle: a close the coordinator ended lets the clip go");
}

static void coveredSkip(void) {
    seat();
    coveredWindow = sg_field.window;
    post(SGRPlayerVisibilityDidChangeNotification);
    harnessPlayingURI = @"spotify:track:covered-skip";
    sg_follower.walks = YES;
    int before = sg_follower.restarts;
    [sg_follower restart];
    HARNESS_CHECK(sg_field.offscreen && sg_follower.lookup);
    holdPoster = YES;
    motion_found(harnessPlayingURI, fileB);
    HARNESS_CHECK(pendingPoster);
    coveredWindow = nil;
    post(SGRPlayerVisibilityDidChangeNotification);
    post(SGRPlayerVisibilityDidChangeNotification); // the fade finished during the poster read
    HARNESS_CHECK(sg_follower.restarts == before + 1);
    pendingPoster(tallPoster);
    HARNESS_CHECK([sg_shown isEqualToString:harnessPlayingURI] && [sg_motionFile isEqual:fileB]);
    pendingPoster = nil;
    holdPoster = sg_follower.walks = NO;
    harnessPlayingURI = nil;
    puts("motion lifecycle: both dismissal notifications share one lookup and the covered skip's poster survives");
}

static void notificationCenter(SGRPlayerMotionView *(^put)(void)) {
    SGRPlayerMotionView *clip = put();
    post(UIApplicationWillResignActiveNotification);   // still active as it is posted
    harnessAppState = UIApplicationStateInactive;
    HARNESS_CHECK(sg_inactive && clears == 0 && sg_follower.restarts == 0);
    HARNESS_CHECK(sg_motion == clip || sg_coverClip == clip);
    show(kTrack, fileA);
    HARNESS_CHECK(posterReads == 0 && rebuilds == 0);
    visibilityChanged();   // PlayerField.x's own pass changes nothing
    HARNESS_CHECK(clears == 0);
    harnessAppState = UIApplicationStateActive;
    post(UIApplicationDidBecomeActiveNotification);
    HARNESS_CHECK(!sg_inactive && clears == 0 && sg_follower.restarts == 1);
    HARNESS_CHECK(sg_motion == clip || sg_coverClip == clip);
    show(kTrack, fileA);
    HARNESS_CHECK(posterReads == 0 && rebuilds == 0 && (sg_motion == clip || sg_coverClip == clip));
}

static void background(UIApplicationState stateAtPost, BOOL square) {
    SGRPlayerMotionView *clip = seat();
    if (square) {
        sg_coverClip = clip;
        sg_motion = nil;
    }
    harnessPlayingURI = kTrack;
    sg_follower.walks = sg_follower.lookup = YES;
    post(UIApplicationWillResignActiveNotification);
    harnessAppState = stateAtPost;
    post(UIApplicationDidEnterBackgroundNotification);
    HARNESS_CHECK((square ? sg_coverClip : sg_motion) == clip && clears == 0);
    HARNESS_CHECK(!sg_follower.lookup);
    HARNESS_CHECK(square || SGRPlayerCoverHidden());
    motion_found(kTrack, fileB);
    HARNESS_CHECK(posterReads == 0 && rebuilds == 0);
    harnessAppState = UIApplicationStateActive;
    post(UIApplicationDidBecomeActiveNotification);
    HARNESS_CHECK(sg_follower.lookup && (square || SGRPlayerCoverHidden()));
    motion_found(kTrack, fileA);
    HARNESS_CHECK((square ? sg_coverClip : sg_motion) == clip && clears == 0 && posterReads == 0 && rebuilds == 0);
    sg_follower.walks = NO;
    harnessPlayingURI = nil;
    forget();
}

static void backgroundMemoryWarning(void) {
    seat();
    post(UIApplicationWillResignActiveNotification);
    harnessAppState = UIApplicationStateBackground;
    post(UIApplicationDidEnterBackgroundNotification);
    HARNESS_CHECK(SGRPlayerCoverHidden());
    post(UIApplicationDidReceiveMemoryWarningNotification);
    HARNESS_CHECK(!sg_motion && !sg_coverClip && !SGRPlayerCoverHidden() && !lastClearAnimated);
    harnessAppState = UIApplicationStateActive;
    post(UIApplicationDidBecomeActiveNotification);
    puts("motion lifecycle: a memory warning releases the held clip and uncovers the cover");
}

static void foregroundMemoryWarning(void) {
    seat();
    forget();
    stillOn = YES;
    harnessPlayingURI = harnessArtworkURI = kTrack;
    harnessArtwork = imageOf(600, 600);
    harnessArtworkIdentity = @"foreground";
    UIView *list = SGRPlayerCoverList();
    void (^evict)(void) = ^{
        HARNESS_CHECK(list.layer.mask && SGRPlayerCoverHidden() && SGRPlayerMotionOwnsSlot(list));
        post(UIApplicationDidReceiveMemoryWarningNotification);
        HARNESS_CHECK(!sg_motion);
        HARNESS_CHECK(!list.layer.mask);
        HARNESS_CHECK(!SGRPlayerCoverHidden() && !SGRPlayerMotionOwnsSlot(list));
        SGRPlayerMotionFieldLaidOut();
        SGRPlayerMotionCoverLaidOut();
        HARNESS_CHECK(!list.layer.mask && !SGRPlayerCoverHidden());
    };
    HARNESS_CHECK(beginTrack(kTrack) && sg_motion.stillImage == harnessArtwork && sg_field.covered);
    evict();
    HARNESS_CHECK(!sg_field.covered);
    harnessArtwork = nil;
    HARNESS_CHECK(beginTrack(kTrack) && !sg_motion && list.layer.mask);
    evict();
    HARNESS_CHECK(!showStill() && !list.layer.mask);
    harnessArtwork = imageOf(300, 300);
    HARNESS_CHECK(showStill() && sg_motion.stillImage == harnessArtwork && list.layer.mask);
    evict();
    post(SGRPlayerVisibilityDidChangeNotification);
    HARNESS_CHECK(list.layer.mask && !sg_motion);
    evict();
    setShader(SGShaderPortFieldOnly);
    HARNESS_CHECK(list.layer.mask && !sg_motion);
    evict();
    post(SGRPlayerVisibilityDidChangeNotification);
    HARNESS_CHECK(list.layer.mask && !sg_motion);
    stillOn = NO;
    harnessArtwork = nil;
    harnessPlayingURI = harnessArtworkURI = harnessArtworkIdentity = nil;
    setShader(SGShaderPortUncovered);
    puts("motion lifecycle: foreground eviction releases active, pending and field-only masks across layout; track, artwork and visibility recover");
}

static void fieldCrossfades(void) {
    seat();
    clear(NO);
    UIView *savedList = fixtureSleeve;
    inScreen = NO;
    fixtureSleeve = [[SGRArtworkField alloc] initWithFrame:screen.bounds];
    fixtureSleeve.traitOverrides.displayScale = 3;
    SGRPlayerMotionView *morph = [SGRPlayerMotionView new];
    [overlay addSubview:morph];
    inScreen = YES;
    liveFades = YES;
    harnessPlayingURI = harnessArtworkURI = kTrack;
    harnessArtworkIdentity = @"fade";
    harnessArtwork = imageOf(600, 600);
    void (^start)(void) = ^{
        stillOn = YES;
        HARNESS_CHECK(beginTrack(kTrack) && sg_motion.superview == sg_field && sg_field.covered);
    };
    void (^switchOff)(void) = ^{
        start();
        UIView *outgoing = sg_motion;
        stillOn = NO;
        SGRPlayerStillChanged();
        CALayer *mask = fixtureSleeve.layer.mask;
        CAAnimation *fade = [mask animationForKey:@"opacity"];
        HARNESS_CHECK(mask.opacity == 1 && fade.duration > 0 && !sg_field.covered);
        HARNESS_CHECK(outgoing.superview == sg_field && [outgoing.layer animationForKey:@"opacity"].duration == fade.duration);
        SGRPlayerMotionFieldLaidOut();
        SGRPlayerMotionCoverLaidOut();
        HARNESS_CHECK(fixtureSleeve.layer.mask == mask && [mask animationForKey:@"opacity"].duration == fade.duration);
    };
    void (^evict)(void) = ^{
        post(UIApplicationDidReceiveMemoryWarningNotification);
        HARNESS_CHECK(!sg_field.subviews.count && !fixtureSleeve.layer.mask && !sg_field.covered);
        HARNESS_CHECK(morph.superview == overlay);
    };
    switchOff();
    HARNESS_AWAIT(!fixtureSleeve.layer.mask && !sg_field.subviews.count);
    puts("motion lifecycle: field and cover layout preserve the matching opacity fades through completion");
    switchOff();
    evict();
    start();
    UIView *previous = sg_motion;
    motion_found(kTrack, fileA);
    HARNESS_CHECK(previous != sg_motion && previous.superview == sg_field && sg_motion.superview == sg_field);
    HARNESS_CHECK([sg_motion.layer animationForKey:@"opacity"].duration > 0 && fixtureSleeve.layer.mask);
    evict();
    [morph removeFromSuperview];
    fixtureSleeve = savedList;
    liveFades = stillOn = NO;
    harnessPlayingURI = harnessArtworkURI = harnessArtworkIdentity = nil;
    harnessArtwork = nil;
    puts("motion lifecycle: eviction detaches disappearing and overlapping field pictures and mask immediately, preserving morph artwork");
}

static void inactiveOverHiddenPlayer(void) {
    seat();
    overlay.alpha = 0;   // the player not on screen, and no close under way
    post(UIApplicationWillResignActiveNotification);
    HARNESS_CHECK(clears == 1 && !sg_motion);
    harnessAppState = UIApplicationStateActive;
    overlay.alpha = 1;
    post(UIApplicationDidBecomeActiveNotification);
    puts("motion lifecycle: an inactive app over a player that is not seen lets the clip go");
}

static void inactiveWithoutClip(void) {
    seat();
    forget();
    post(UIApplicationWillResignActiveNotification);
    HARNESS_CHECK(clears == 1 && sg_follower.restarts == 1);   // as before: nothing held, the walk begun again
    harnessAppState = UIApplicationStateActive;
    post(UIApplicationDidBecomeActiveNotification);
    HARNESS_CHECK(sg_follower.restarts == 2);
}

static void squareClipHandover(void) {
    seat();
    forget();
    UIImage *savedPoster = tallPoster;
    tallPoster = imageOf(100, 100);
    stillOn = NO;
    show(kTrack, fileA);
    UIView *outgoing = sg_coverClip;
    holdIncoming = YES;
    NSString *next = @"spotify:track:next";
    HARNESS_CHECK(beginTrack(next));
    show(next, fileB);
    HARNESS_CHECK(finishIncoming && outgoing != sg_coverClip && fixtureSleeve.subviews.firstObject == outgoing &&
                  fixtureSleeve.subviews.lastObject == sg_coverClip && outgoing.alpha == 1 && !outgoing.hidden);
    inScreen = NO;
    finishIncoming();
    HARNESS_CHECK(!outgoing.superview && fixtureSleeve.subviews.count == 1 && sg_coverClip.superview == fixtureSleeve);
    finishIncoming = nil;
    holdIncoming = NO;
    [sg_coverClip removeFromSuperview];
    inScreen = YES;
    tallPoster = savedPoster;
    forget();
    puts("motion lifecycle: square successor covers the outgoing clip before its removal");
}

static void squareClipStillPreference(void) {
    seat();
    forget();
    UIImage *savedPoster = tallPoster;
    UIImage *squarePoster = imageOf(100, 100);
    tallPoster = squarePoster;
    stillOn = NO;
    show(kTrack, fileA);
    HARNESS_CHECK(sg_coverClip != nil && !sg_motion && [sg_motionFile isEqual:fileA] && alreadyShowing(kTrack, fileA));
    stillOn = YES;
    HARNESS_CHECK(!alreadyShowing(kTrack, fileA));
    show(kTrack, fileA);
    HARNESS_CHECK(sg_motion != nil && !sg_coverClip && [sg_motionFile isEqual:fileA] && alreadyShowing(kTrack, fileA));
    stillOn = NO;
    HARNESS_CHECK(!alreadyShowing(kTrack, fileA));
    show(kTrack, fileA);
    HARNESS_CHECK(sg_coverClip != nil && !sg_motion && [sg_motionFile isEqual:fileA] && alreadyShowing(kTrack, fileA));
    tallPoster = savedPoster;
    show(kTrack, fileB);
    HARNESS_CHECK(sg_motion != nil && !sg_coverClip && alreadyShowing(kTrack, fileB));
    stillOn = YES;
    HARNESS_CHECK(alreadyShowing(kTrack, fileB));
    stillOn = NO;
    forget();
    puts("motion lifecycle: 1:1 clips route full-screen when stillOn is enabled and in-cover when disabled");
}

static void motionHeldOffWithStill(void) {
    seat();
    forget();
    harnessPlayingURI = kTrack;
    UIImage *cover = imageOf(600, 600);
    harnessArtwork = cover;
    harnessArtworkURI = kTrack;
    harnessArtworkIdentity = @"id-hold";
    stillOn = YES;
    harnessMotionAllowed = YES;
    sg_noClip = kTrack;
    HARNESS_CHECK(showStill() && sg_motion != nil && [sg_stillOf isEqualToString:@"id-hold"]);
    SGRPlayerMotionView *existingStill = sg_motion;
    clears = rebuilds = 0;
    // Flipping motionAllowed off keeps an already-showing static still without lookup or rebuild.
    harnessMotionAllowed = NO;
    HARNESS_CHECK(!beginTrack(kTrack) && sg_motion == existingStill && clears == 0 && rebuilds == 0);
    // Flipping motionAllowed off while a video clip plays tears down the clip and replaces it with the static still.
    sg_noClip = nil;
    sg_stillOf = nil;
    sg_motionFile = fileA;
    sg_motion = [SGRPlayerMotionView new];
    sg_shown = kTrack;
    HARNESS_CHECK(!beginTrack(kTrack) && sg_motion != nil && !sg_motionFile && [sg_stillOf isEqualToString:@"id-hold"]);
    // With stillOn disabled, motionAllowed off clears an active clip and declines lookup.
    stillOn = NO;
    sg_stillOf = nil;
    sg_motionFile = fileA;
    sg_motion = [SGRPlayerMotionView new];
    sg_shown = kTrack;
    HARNESS_CHECK(!beginTrack(kTrack) && !sg_motion && !sg_coverClip);
    harnessMotionAllowed = YES;
    harnessPlayingURI = nil;
    harnessArtwork = nil;
    harnessArtworkURI = harnessArtworkIdentity = nil;
    sg_noClip = nil;
    forget();
    puts("motion lifecycle: motion hold-off preserves or substitutes static stills and blocks clip lookups");
}

static void posterFailureFallsBackToStill(void) {
    seat();
    forget();
    UIImage *cover = imageOf(600, 600);
    harnessArtwork = cover;
    harnessArtworkURI = kTrack;
    harnessArtworkIdentity = @"id-poster-fail";
    harnessPlayingURI = kTrack;
    stillOn = YES;
    holdPoster = YES;
    int updates = visualiserUpdates;
    motion_found(kTrack, fileA);
    HARNESS_CHECK(pendingPoster != nil);
    pendingPoster(nil);
    pendingPoster = nil;
    holdPoster = NO;
    HARNESS_CHECK(SGRPlayerTrackHasNoClip() && sg_motion != nil && [sg_stillOf isEqualToString:@"id-poster-fail"]
                  && sg_motion.stillImage == cover && visualiserUpdates > updates);
    harnessPlayingURI = @"spotify:track:failed-poster-before-art";
    HARNESS_CHECK(beginTrack(harnessPlayingURI));
    holdPoster = YES;
    motion_found(harnessPlayingURI, fileB);
    HARNESS_CHECK(pendingPoster != nil);
    pendingPoster(nil);
    pendingPoster = nil;
    holdPoster = NO;
    HARNESS_CHECK(sg_motion.stillImage == cover && SGRPlayerCoverHidden());
    harnessArtworkURI = harnessPlayingURI;
    harnessArtworkIdentity = @"id-new-art";
    harnessArtwork = imageOf(600, 600);
    HARNESS_CHECK(showStill() && sg_motion.stillImage == harnessArtwork);
    stillOn = NO;
    harnessPlayingURI = nil;
    harnessArtwork = nil;
    harnessArtworkURI = harnessArtworkIdentity = nil;
    sg_noClip = nil;
    forget();
    puts("motion lifecycle: clip poster failure falls back to the full-screen still");
}

static void fullBleedOpen(void) {
    field_viewDidDisappear();
    stillOn = YES;
    sg_follower.walks = YES;
    harnessPlayingURI = kTrack;
    holdIncoming = YES;
    for (NSNumber *cancel in @[@YES, @NO]) {
        harnessCD = !cancel.boolValue;
        field_viewWillAppear();
        HARNESS_CHECK(!sg_motion && !sleeveShown && SGRPlayerCoverHidden());
        if (!cancel.boolValue) {
            field_viewDidAppear();
            motion_found(kTrack, nil);
            HARNESS_CHECK(!sg_motion && !sleeveShown && SGRPlayerCoverHidden());
            stillOn = NO;
            SGRPlayerStillChanged();
            HARNESS_CHECK(sleeveShown && !SGRPlayerCoverHidden());
            stillOn = YES;
            SGRPlayerStillChanged();
            HARNESS_CHECK(!sleeveShown && SGRPlayerCoverHidden());
            harnessPlayingURI = @"spotify:episode:pending";
            beginTrack(harnessPlayingURI);
            HARNESS_CHECK(sleeveShown && !SGRPlayerCoverHidden());
            harnessPlayingURI = kTrack;
            harnessAnimated = NO;
            beginTrack(kTrack);
            HARNESS_CHECK(sleeveShown && !SGRPlayerCoverHidden());
            harnessAnimated = YES;
            beginTrack(kTrack);
            HARNESS_CHECK(!sleeveShown && !sg_motion);
            harnessArtwork = imageOf(600, 600);
            harnessArtworkURI = kTrack;
            harnessArtworkIdentity = @"delayed";
            HARNESS_CHECK(showStill() && sg_motion.stillImage == harnessArtwork && !finishIncoming);
            HARNESS_CHECK(sg_field.covered && !sleeveShown);
        }
        field_viewWillDisappear();
        field_viewDidDisappear();
        HARNESS_CHECK(!sg_motion && sleeveShown && !SGRPlayerCoverHidden());
    }
    puts("motion lifecycle: withheld cold and repeat artwork masks the sleeve until delivery, mode change or cancellation");
    harnessArtwork = imageOf(120, 120);
    harnessArtworkIdentity = @"bar";
    SGRPlayerMotionView *opening = (id)SGRPlayerOpeningStill(harnessArtwork, overlay.bounds);
    HARNESS_CHECK(opening.stillImage == harnessArtwork && !finishIncoming);
    field_viewWillAppear();
    field_viewDidAppear();
    HARNESS_CHECK(sg_follower.lookup && sg_motion.stillImage == harnessArtwork && !finishIncoming);
    HARNESS_CHECK(!sleeveShown && SGRPlayerCoverHidden() && sg_field.covered);
    motion_found(kTrack, fileA);
    HARNESS_CHECK(finishIncoming && sg_motionFile && !sleeveShown && sg_field.covered);
    finishIncoming();
    finishIncoming = nil;
    holdIncoming = NO;
    field_viewWillDisappear();
    field_viewDidDisappear();
    HARNESS_CHECK(!sg_motion);
    field_viewWillAppear();
    field_viewDidAppear();
    HARNESS_CHECK(sg_motion.stillImage == harnessArtwork && !sleeveShown && sg_field.covered);
    motion_found(kTrack, nil);
    HARNESS_CHECK(SGRPlayerTrackHasNoClip() && sg_motion.stillImage == harnessArtwork && !sleeveShown);
    sg_follower.walks = NO;
    stillOn = NO;
    SGRPlayerStillChanged();
    HARNESS_CHECK(!sg_motion && sleeveShown && !SGRPlayerCoverHidden());
    harnessCD = NO;
    puts("motion lifecycle: full-screen wins over CD for delayed and available art and clip miss; switching off restores the sleeve");
    harnessPlayingURI = harnessArtworkURI = harnessArtworkIdentity = nil;
    harnessArtwork = nil;
    clear(NO);
    puts("motion lifecycle: cold and repeat opens show the bar artwork before lookup and hand off over it");
}

static void skipWhileClosed(void) {
    seat();
    stillOn = harnessCD = sg_follower.walks = YES;
    harnessPlayingURI = kTrack;
    SGRPlayerMotionCoverLaidOut();
    HARNESS_CHECK(!sleeveShown);
    field_viewWillDisappear();
    field_viewDidDisappear();
    HARNESS_CHECK(!sg_motion && sleeveShown);

    harnessPlayingURI = @"spotify:track:skipped";
    HARNESS_CHECK(!beginTrack(harnessPlayingURI));
    UIView *previous = fixtureSleeve;
    UICollectionView *pager = [[UICollectionView alloc] initWithFrame:screen.bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
    pager.traitOverrides.displayScale = 3;
    reusedTilt = [[UIView alloc] initWithFrame:CGRectMake(420, 50, 342, 342)];
    [pager addSubview:reusedTilt];
    [overlay addSubview:pager];
    SGRPlayerOpeningCoverChanged(overlay, YES);
    HARNESS_CHECK(!SGRPlayerIsVisible() && !sg_motion && !previous.layer.mask);
    HARNESS_CHECK(pager.layer.mask && pager.layer.mask.opacity == 0);
    SGRPlayerMotionCoverLaidOut();
    SGRPlayerMotionFieldLaidOut();
    HARNESS_CHECK(pager.layer.mask && pager.layer.mask.opacity == 0);
    SGRPlayerOpeningCoverChanged(overlay, NO);
    HARNESS_CHECK(!pager.layer.mask);

    SGRPlayerOpeningCoverChanged(overlay, YES);
    CALayer *mask = pager.layer.mask;
    HARNESS_CHECK(mask && mask.opacity == 0);
    reusedTilt.center = CGPointMake(CGRectGetMidX(pager.bounds), 221);
    fixtureSleeve = pager;
    field_viewWillAppear();
    HARNESS_CHECK(SGRPlayerIsVisible() && !sg_motion && sg_follower.lookup && pager.layer.mask == mask);
    harnessArtwork = imageOf(342, 342);
    harnessArtworkURI = harnessPlayingURI;
    harnessArtworkIdentity = @"skipped";
    SGRPlayerMotionView *bridge = (id)SGRPlayerOpeningStill(harnessArtwork, overlay.bounds);
    HARNESS_CHECK(bridge.stillImage == harnessArtwork && showStill());
    field_viewDidAppear();
    SGRPlayerOpeningCoverChanged(overlay, NO);
    HARNESS_CHECK(sg_motion.stillImage == harnessArtwork && pager.layer.mask == mask);
    motion_found(harnessPlayingURI, fileB);
    HARNESS_CHECK(sg_motionFile == fileB && pager.layer.mask == mask && mask.opacity == 0);
    field_viewWillDisappear();
    field_viewDidDisappear();
    HARNESS_CHECK(!pager.layer.mask);
    [pager removeFromSuperview];
    reusedTilt = nil;
    fixtureSleeve = previous;
    stillOn = harnessCD = sg_follower.walks = NO;
    harnessPlayingURI = harnessArtworkURI = harnessArtworkIdentity = nil;
    harnessArtwork = nil;
    puts("motion lifecycle: closed skip masks the off-center 342pt pager before visibility, releases on cancel and hands off to the animated track");
}

static void terminalArtworkMiss(void) {
    stillOn = YES;
    for (NSNumber *allowed in @[@YES, @NO]) {
        for (NSNumber *clip in @[@YES, @NO]) {
            harnessPlayingURI = kTrack;
            harnessMotionAllowed = YES;
            seat();
            if (!clip.boolValue) {
                harnessArtwork = imageOf(600, 600);
                harnessArtworkURI = kTrack;
                harnessArtworkIdentity = @"outgoing";
                motion_found(kTrack, nil);
                HARNESS_CHECK(sg_motion.stillImage == harnessArtwork);
            }
            SGRPlayerMotionView *outgoing = sg_motion;
            harnessMotionAllowed = allowed.boolValue;
            harnessPlayingURI = @"spotify:local:artist:album:missing:120";
            BOOL lookup = beginTrack(harnessPlayingURI);
            HARNESS_CHECK(lookup == allowed.boolValue);
            if (lookup) motion_found(harnessPlayingURI, nil);
            HARNESS_CHECK(outgoing && sg_motion == outgoing && SGRPlayerCoverHidden());
            HARNESS_AWAIT(!sg_motion);
            HARNESS_CHECK(!sg_field.covered && !sg_motionFile && !sg_stillOf && !sleeveShown);
            harnessArtwork = nil;
            harnessArtworkURI = harnessArtworkIdentity = nil;
        }
    }
    harnessMotionAllowed = YES;
    stillOn = NO;
    harnessPlayingURI = nil;
    clear(NO);
    puts("motion lifecycle: terminal artwork miss retires outgoing still and clip with and without lookup");
}

static void stillSurvivesBackgroundAndHandover(void) {
    seat();
    forget();
    UIImage *coverA = imageOf(600, 600), *coverB = imageOf(600, 600);
    stillOn = YES;
    harnessPlayingURI = kTrack;
    harnessArtwork = coverA;
    harnessArtworkURI = kTrack;
    harnessArtworkIdentity = @"id-bg-a";
    sg_noClip = kTrack;
    HARNESS_CHECK(showStill() && sg_motion != nil && [sg_stillOf isEqualToString:@"id-bg-a"]);
    SGRPlayerMotionView *stillA = sg_motion;
    clears = rebuilds = 0;
    sg_follower.walks = sg_follower.lookup = YES;

    // Backgrounding preserves the static still and cancels follower lookups; returning keeps it.
    post(UIApplicationWillResignActiveNotification);
    harnessAppState = UIApplicationStateBackground;
    post(UIApplicationDidEnterBackgroundNotification);
    HARNESS_CHECK(sg_motion == stillA && [sg_stillOf isEqualToString:@"id-bg-a"] && clears == 0
                  && !sg_follower.lookup && SGRPlayerCoverHidden());
    harnessAppState = UIApplicationStateActive;
    post(UIApplicationDidBecomeActiveNotification);
    HARNESS_CHECK(sg_motion == stillA && [sg_stillOf isEqualToString:@"id-bg-a"] && clears == 0 && sg_follower.lookup);

    // Backgrounding under motion hold-off preserves the still and resumes without starting a video lookup.
    harnessMotionAllowed = NO;
    post(UIApplicationWillResignActiveNotification);
    harnessAppState = UIApplicationStateBackground;
    post(UIApplicationDidEnterBackgroundNotification);
    HARNESS_CHECK(sg_motion == stillA && !sg_follower.lookup);
    harnessAppState = UIApplicationStateActive;
    post(UIApplicationDidBecomeActiveNotification);
    HARNESS_CHECK(sg_motion == stillA && !sg_follower.lookup);
    harnessMotionAllowed = YES;

    // B2: Valid replacement artwork for the same track arriving while backgrounded retains the still without
    // clearing, and updates it in place on resume (even when the still is shown without a confirmed miss).
    UIImage *coverA2 = imageOf(600, 600);
    sg_noClip = nil;
    clears = rebuilds = 0;
    post(UIApplicationWillResignActiveNotification);
    harnessAppState = UIApplicationStateBackground;
    post(UIApplicationDidEnterBackgroundNotification);
    HARNESS_CHECK(sg_motion == stillA && [sg_stillOf isEqualToString:@"id-bg-a"] && clears == 0);
    harnessArtwork = coverA2;
    harnessArtworkURI = kTrack;
    harnessArtworkIdentity = @"id-bg-a2";
    HARNESS_CHECK(!showStill() && sg_motion == stillA && [sg_stillOf isEqualToString:@"id-bg-a"] && clears == 0
                  && SGRPlayerCoverHidden());
    harnessAppState = UIApplicationStateActive;
    post(UIApplicationDidBecomeActiveNotification);
    HARNESS_CHECK(sg_motion == stillA && sg_motion.stillImage == coverA2 && [sg_stillOf isEqualToString:@"id-bg-a2"]
                  && clears == 0 && rebuilds == 0);

    // Invalid/removed artwork while backgrounded revokes the retained still immediately.
    post(UIApplicationWillResignActiveNotification);
    harnessAppState = UIApplicationStateBackground;
    post(UIApplicationDidEnterBackgroundNotification);
    harnessArtwork = nil;
    harnessArtworkURI = harnessArtworkIdentity = nil;
    HARNESS_CHECK(!showStill() && !sg_motion && !sg_stillOf && !SGRPlayerCoverHidden() && !lastClearAnimated);
    harnessAppState = UIApplicationStateActive;
    harnessArtwork = coverA;
    harnessArtworkURI = kTrack;
    harnessArtworkIdentity = @"id-bg-a";
    sg_noClip = kTrack;
    post(UIApplicationDidBecomeActiveNotification);
    HARNESS_CHECK(sg_motion != nil && [sg_stillOf isEqualToString:@"id-bg-a"] && SGRPlayerCoverHidden());

    // Memory warning releases the backgrounded still, and returning restores it immediately for a confirmed no-clip track.
    post(UIApplicationWillResignActiveNotification);
    harnessAppState = UIApplicationStateBackground;
    post(UIApplicationDidEnterBackgroundNotification);
    post(UIApplicationDidReceiveMemoryWarningNotification);
    HARNESS_CHECK(!sg_motion && !sg_stillOf && !SGRPlayerCoverHidden());
    harnessAppState = UIApplicationStateActive;
    post(UIApplicationDidBecomeActiveNotification);
    HARNESS_CHECK(sg_motion != nil && [sg_stillOf isEqualToString:@"id-bg-a"] && SGRPlayerCoverHidden());

    // The artwork source and the clip follower observe the same state in either order.
    harnessPlayingURI = harnessArtworkURI = @"spotify:track:same-record";
    HARNESS_CHECK(!showStill() && SGRPlayerCoverHidden());
    SGRPlayerMotionView *sameRecord = sg_motion;
    HARNESS_CHECK(beginTrack(harnessPlayingURI));
    motion_found(harnessPlayingURI, nil);
    HARNESS_CHECK(sg_motion == sameRecord && sg_motion.stillImage == coverA && SGRPlayerCoverHidden());
    harnessPlayingURI = @"spotify:track:miss-before-art";
    HARNESS_CHECK(beginTrack(harnessPlayingURI));
    motion_found(harnessPlayingURI, nil);
    HARNESS_CHECK(SGRPlayerCoverHidden() && sg_motion.stillImage == coverA);
    harnessArtworkURI = harnessPlayingURI;
    harnessArtwork = coverA2;
    harnessArtworkIdentity = @"id-miss-before-art";
    HARNESS_CHECK(showStill() && sg_motion.stillImage == coverA2 && SGRPlayerCoverHidden());

    // The new picture can arrive before clip lookup finishes.
    SGRPlayerMotionView *outgoingStill = sg_motion;
    NSString *trackB = @"spotify:track:handover-b";
    harnessPlayingURI = trackB;
    clears = 0;
    HARNESS_CHECK(beginTrack(trackB) && sg_motion == outgoingStill && clears == 0);
    harnessArtwork = coverB;
    harnessArtworkURI = trackB;
    harnessArtworkIdentity = @"id-bg-b";
    HARNESS_CHECK(showStill() && sg_motion.stillImage == coverB && clears == 0 && SGRPlayerCoverHidden());

    // A late-arriving clip replaces the handover still cleanly.
    motion_found(trackB, fileB);
    HARNESS_CHECK(sg_motion != nil && !sg_stillOf && [sg_motionFile isEqual:fileB]);

    // The outgoing poster remains while neither artwork nor a clip is available.
    NSString *trackC = @"spotify:track:handover-c";
    UIImage *coverC = imageOf(600, 600);
    harnessPlayingURI = trackC;
    clears = 0;
    SGRPlayerMotionView *outgoingClip = sg_motion;
    HARNESS_CHECK(beginTrack(trackC) && sg_motion == outgoingClip && !sg_motionFile);
    HARNESS_CHECK(!showStill() && !sleeveShown && !SGRPlayerTrackHasNoClip() && clears == 0);
    harnessArtwork = coverC;
    harnessArtworkURI = trackC;
    harnessArtworkIdentity = @"id-bg-c";
    HARNESS_CHECK(showStill() && sg_motion != nil && [sg_shown isEqualToString:trackC]
                  && [sg_stillOf isEqualToString:@"id-bg-c"] && SGRPlayerCoverHidden());
    motion_found(trackC, fileA);
    HARNESS_CHECK(sg_motion != nil && !sg_stillOf && [sg_motionFile isEqual:fileA]);
    SGRPlayerMotionView *clipC = sg_motion;
    HARNESS_CHECK(!showStill() && sg_motion == clipC && !sg_stillOf);

    // Revoking the current track's still artwork clears immediately.
    motion_found(trackC, nil);
    HARNESS_CHECK(sg_motion != nil && [sg_stillOf isEqualToString:@"id-bg-c"]);
    harnessArtwork = nil;
    harnessArtworkURI = harnessArtworkIdentity = nil;
    HARNESS_CHECK(!showStill() && !sg_motion && !sg_stillOf && !lastClearAnimated);

    sg_follower.walks = NO;
    stillOn = NO;
    harnessPlayingURI = nil;
    sg_noClip = nil;
    forget();
    puts("motion lifecycle: static stills survive backgrounding and handover while revoking invalid artwork immediately");
}

static void videoHandoff(void) {
    NSObject *unit = [NSObject new];
    UIView *surface = [UIView new];
    CALayer *video = [CALayer layer];
    sg_videos = [NSMapTable weakToWeakObjectsMapTable];
    for (NSString *order in @[@"detach first", @"layer first", @"observed removal"]) {
        seat();
        harnessPlayingURI = kTrack;
        sg_follower.walks = YES;
        [surface.layer addSublayer:video];
        videoSurface(unit, surface, YES);
        HARNESS_AWAIT(skinVideo && landscapeVideo);
        HARNESS_CHECK(!sg_follower.lookup);
        int before = sg_follower.restarts;
        if ([order isEqual:@"detach first"]) videoSurface(unit, surface, NO);
        [video removeFromSuperlayer];
        if ([order isEqual:@"observed removal"]) {
            HARNESS_CHECK(!SGRPlayerNativeVideoShowing());
            HARNESS_AWAIT(!skinVideo && !landscapeVideo);
        }
        if (![order isEqual:@"detach first"]) videoSurface(unit, surface, NO);
        HARNESS_CHECK(!SGRPlayerNativeVideoShowing());
        __block BOOL drained = NO;
        dispatch_async(dispatch_get_main_queue(), ^{ drained = YES; });
        HARNESS_AWAIT(drained);
        HARNESS_CHECK(sg_follower.lookup && sg_follower.restarts == before + 1 && !skinVideo && !landscapeVideo);
        printf("PASS video to audio: %s, one lookup and both presentations restored\n", order.UTF8String);
    }
    sg_follower.walks = NO;
    harnessPlayingURI = nil;
}

int main(void) { @autoreleasepool { @try {
    screen = [[MotionScreen alloc] initWithFrame:CGRectMake(0, 0, 402, 874)];
    screen.traitOverrides.displayScale = 3;
    fixtureSleeve = [[UIView alloc] initWithFrame:screen.bounds];
    fixtureSleeve.traitOverrides.displayScale = 3;
    overlay = [[UIView alloc] initWithFrame:screen.bounds];
    SGRArtworkField *field = [[SGRArtworkField alloc] initWithFrame:screen.bounds];
    [overlay addSubview:field];
    inScreen = YES;
    sg_field = field;
    fieldController = [FixtureFieldController new];
    sg_follower = [FollowerDouble new];
    tallPoster = imageOf(90, 160);
    fileA = [NSURL fileURLWithPath:@"/tmp/a.mp4"];
    fileB = [NSURL fileURLWithPath:@"/tmp/b.mp4"];
    [NSNotificationCenter.defaultCenter addObserverForName:SGRPlayerVisibilityDidChangeNotification object:nil queue:nil
                                                usingBlock:^(NSNotification *note) { posts++; }];
    field_observe();
    motion_observe();

    fullBleedOpen();
    skipWhileClosed();
    coveredInk();
    coveredSkip();
    shaderCoverage();
    fieldOnlyShader();
    owningScene();
    dragLetGoBack();
    closeEnds();
    closeEndedByCoordinator();
    notificationCenter(^{ return seat(); });
    notificationCenter(^{
        seat();
        SGRPlayerMotionView *square = [SGRPlayerMotionView new];
        sg_motion = nil;
        sg_coverClip = square;
        return square;
    });
    puts("motion lifecycle: Notification Center pulled over the player pauses the clip and goes on with it");
    background(UIApplicationStateBackground, NO);
    background(UIApplicationStateInactive, YES);
    puts("motion lifecycle: switching apps keeps the same clip without revealing the cover");
    backgroundMemoryWarning();
    foregroundMemoryWarning();
    fieldCrossfades();
    inactiveOverHiddenPlayer();
    inactiveWithoutClip();
    fieldThroughDrag();
    noClipWalkedAgain();
    fieldUnderStandIns();
    squareClipHandover();
    squareClipStillPreference();
    motionHeldOffWithStill();
    posterFailureFallsBackToStill();
    stillSurvivesBackgroundAndHandover();
    terminalArtworkMiss();
    videoHandoff();
    transitionProducer();
    puts("motion lifecycle: all checks passed");
    return 0;
} @catch (NSException *e) { HARNESS_FAIL(@"%@ %@", e, e.callStackSymbols); } } }
