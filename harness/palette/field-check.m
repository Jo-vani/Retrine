// Production field and flow layers, with palette completions delivered in a chosen order.
#import <UIKit/UIKit.h>
#import "Redesigned/Kit/SGRField.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Redesigned/Theme/SGRTheme.h"
#import "Redesigned/Kit/SGRFlow.h"
#import "Redesigned/Kit/SGRFluid.h"
#import "Redesigned/Kit/SGRFluidGPU.h"
#import "Shared/ShaderPort/SGShaderPort.h"
#import "Redesigned/Kit/SGRPalette.h"
#import "Redesigned/Lyrics/LyricsLook.h"
#import "Redesigned/Kit/SGRBridges.h"
#import "Shared/Player/SGPlayingArtwork.h"
#import "Shared/Player/SGMusicSpectrum.h"
#import "../harness-wait.h"

UIColor *SGRAccentColor(void) { return UIColor.greenColor; }
static CFTimeInterval renderHold;
static void (^transitionChanged)(id);
CFTimeInterval SGPlayerRenderHoldEnds(void) { return renderHold; }
void SGRObservePlayerTransition(id owner, void (^changed)(id)) { transitionChanged = changed; }
#import "field-colors.h"

static dispatch_block_t preparation;
void SGRProbeScheduleFluid(UIImage *image, dispatch_block_t prepare) { preparation = prepare; }
static BOOL allowSpectrum;
static NSInteger readers;
void SGMusicSpectrumAddReader(void) {
    if (!allowSpectrum) HARNESS_FAIL(@"held field started audio analysis");
    readers++;
}
void SGMusicSpectrumRemoveReader(void) { readers--; }
uint64_t SGMusicSpectrumReadings(void) { return 0; }
BOOL SGMusicSpectrumReading(uint64_t index, float levels[3]) { return NO; }

@interface FieldPlayback : NSObject
@property (nonatomic, copy) NSDictionary *metadata;
@end
@implementation FieldPlayback
- (id)track { return self; }
- (NSString *)URI { return @"current"; }
@end
static FieldPlayback *playback;
static UIImage *previousCover;
static UIImage *currentCover;
static BOOL withdrawn;
NSNotificationName const SGCurrentArtworkDidChange = @"SGCurrentArtworkDidChange";
UIImage *SGCurrentArtwork(void) { return withdrawn ? nil : currentCover; }
static UIColor *sg_spotifyColor;
static NSString *sg_spotifyColorTrack;
SPTPlayerState *SGPlayerState(void) { return (id)playback; }
NSString *SGURIString(id uri) { return uri; }
NSURL *SGAlbumCoverStillURL(NSString *album) {
    return [album isEqual:@"custom"] ? [NSURL fileURLWithPath:@"/picked.jpg"] : nil;
}
NSString *SGLocalFileCoverInURL(NSString *url) { return [url isEqual:@"edited"] ? @"/edited.jpg" : nil; }
UIImage *SGRNowPlayingArtwork(NSString **owner, NSString **identity) {
    *owner = currentCover ? @"current" : @"previous";
    if (identity) *identity = *owner;
    return currentCover ?: previousCover;
}
static BOOL SGRPlayerPageOpen(void) { return YES; }
static BOOL SGRPlayerTwoColumns(void) { return NO; }
#include "artwork-source.inc"

@interface SGRPalette ()
@property (nonatomic, readwrite) UIColor *fieldColor;
@property (nonatomic, readwrite) NSArray<UIColor *> *flowColors;
@property (nonatomic, readwrite) UIImage *backdrop;
@end

static NSMutableArray<void (^)(void)> *pending;
// During the inactive-track check the still field asks for a backdrop and the accent asks for flow.
static NSMutableArray<UIImage *> *fieldRequests, *accentRequests;
static BOOL active = YES;
static BOOL sg_resigned = NO;
static SGRArtworkField *sg_field;
static SGRArtworkField *SGRPlayerField(void) { return sg_field; }
static BOOL sg_covering;
static SGShaderPortCoverage shader;
SGShaderPortCoverage SGShaderPortFieldCoverage(UIView *field) { return shader; }
#define SG_CLOVER 1
#include "motion-coverage.inc"
#undef SG_CLOVER
BOOL SGRArtworkAppIsActive(void) { return active; }
static NSUInteger accents;
static BOOL controlsFollow = YES;
static BOOL SGRPlayerFollowsCover(void) { return controlsFollow; }
static void SGRPlayerSetCoverAccent(UIColor *color) { accents++; }
#include "follow-cover.inc"

@implementation SGRPalette
+ (void)paletteForImage:(UIImage *)image request:(SGRPaletteRequest)request completion:(void (^)(SGRPalette *))completion {
    if (request.flow) [accentRequests addObject:image];
    else [fieldRequests addObject:image];
    SGRPalette *palette = [SGRPalette new];
    palette.fieldColor = request.flow ? UIColor.cyanColor : request.mainColor ? UIColor.blueColor : UIColor.redColor;
    if (request.backdropSize.width > 0) {
        palette.backdrop = image;
        palette.fieldColor = UIColor.greenColor;
    }
    if (request.flow) palette.flowColors = @[UIColor.blueColor, UIColor.blueColor, UIColor.blueColor,
                                           UIColor.blueColor, UIColor.blueColor];
    [pending addObject:^{ completion(palette); }];
}
+ (void)tintForImage:(UIImage *)image surface:(UIColor *)surface strong:(BOOL)strong completion:(void (^)(UIColor *))completion {
    fprintf(stderr, "FAIL unexpected tint request\n");
    exit(1);
}
@end

static NSArray *takeReplies(void) {
    NSArray *replies = [pending copy];
    [pending removeAllObjects];
    return replies;
}

static void deliver(NSArray *replies) {
    for (void (^reply)(void) in replies) reply();
}

static BOOL showsFlow(SGRArtworkField *field) {
    for (CALayer *layer in field.layer.sublayers) {
        if ([layer isKindOfClass:SGRFlowLayer.class] && !layer.hidden &&
            ((SGRFlowLayer *)layer).baseColor != nil) return YES;
    }
    return NO;
}

static CALayer *backdropWithImage(SGRArtworkField *field, UIImage *image) {
    for (CALayer *layer in field.layer.sublayers) {
        if (layer.contents == (__bridge id)image.CGImage) return layer;
    }
    return nil;
}

static BOOL showsBackdrop(SGRArtworkField *field, UIImage *image) {
    CALayer *layer = backdropWithImage(field, image);
    return layer && !layer.hidden;
}

static int failures;
static void check(BOOL passed, const char *description) {
    printf("%s %s\n", passed ? "PASS" : "FAIL", description);
    if (!passed) failures++;
}

#include "background-kinds.inc"
static BOOL optimized;
static SGRPlayerBackgroundKind background = SGRPlayerBackgroundStill;
static BOOL SGOptimizedModeActive(void) { return optimized; }
static SGRPlayerBackgroundKind SGRPlayerBackground(void) { return background; }
static SGRPlayerBackgroundKind SGRPlayerArtworkBackground(void) { return SGRPlayerBackgroundStill; }
static SGRPlayerBackgroundKind noClipFieldKind(void) { HARNESS_FAIL(@"Unexpected clip fallback"); }
#include "configure-field.inc"

static void checkRetainedStill(UIImage *first, UIImage *next) {
    SGRArtworkField *field = [[SGRArtworkField alloc] initWithFrame:CGRectMake(0, 0, 300, 500)];
    field.traitOverrides.displayScale = 2;
    SGRPlayerConfigureField(field, NO);
    [field setArtwork:first identity:@"first" animated:NO];
    deliver(takeReplies());
    HARNESS_CHECK(showsBackdrop(field, first));

    optimized = YES;
    SGRPlayerConfigureField(field, NO);
    check(!backdropWithImage(field, first),
          "Optimized mode releases the previous Still bitmap immediately");
    [field setArtwork:next identity:@"next" animated:NO];
    deliver(takeReplies());
    check(!showsBackdrop(field, next), "a track change during optimization stays color-only");
    optimized = NO;
    SGRPlayerConfigureField(field, NO);
    deliver(takeReplies());
    check(showsBackdrop(field, next), "leaving optimization restores the latest Still bitmap without a track change");

    background = SGRPlayerBackgroundScene;
    field.backdropCovered = YES;
    SGRPlayerConfigureField(field, NO);
    NSArray *sceneReplies = takeReplies();
    check(!backdropWithImage(field, next), "wallpaper removes the retained Still bitmap");
    background = SGRPlayerBackgroundStill;
    field.backdropCovered = NO;
    SGRPlayerConfigureField(field, NO);
    deliver(takeReplies());
    deliver(sceneReplies);
    check(showsBackdrop(field, next) && [field.fieldColor isEqual:UIColor.greenColor],
          "wallpaper to Still restores the same track and rejects the late color-only palette");
}

static NSArray<CALayer *> *discsOf(SGRFlowLayer *flow) {
    NSMutableArray *discs = [NSMutableArray array];
    for (CALayer *layer in flow.sublayers) {
        if ([layer isKindOfClass:CAGradientLayer.class] && [((CAGradientLayer *)layer).type isEqual:kCAGradientLayerRadial])
            [discs addObject:layer];
    }
    return discs;
}

// How far the disc that moved most is from where `from` has it, and the discs' places now.
static CGFloat moved(SGRFlowLayer *flow, NSArray<NSValue *> *from, NSArray<NSValue *> **now) {
    NSMutableArray *places = [NSMutableArray array];
    CGFloat most = 0;
    NSArray<CALayer *> *discs = discsOf(flow);
    for (NSUInteger i = 0; i < discs.count; i++) {
        CGPoint p = discs[i].position;
        [places addObject:[NSValue valueWithCGPoint:p]];
        if (i < from.count) most = MAX(most, hypot(p.x - from[i].CGPointValue.x, p.y - from[i].CGPointValue.y));
    }
    if (now) *now = places;
    return most;
}

static void spin(NSTimeInterval seconds) {
    [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:seconds]];
}

// The drift is stepped by the layer, not played by the render server: an animation there draws the whole screen
// again on every frame (21% of an iPhone 13 Pro's GPU under the player, measured). The layer is in no window here,
// so only its own steps can move the discs.
static void checkDrift(void) {
    SGRFlowLayer *flow = [SGRFlowLayer layer];
    flow.frame = CGRectMake(0, 0, 300, 500);
    [flow layoutIfNeeded];
    NSArray<NSValue *> *rest, *drifted, *held;
    moved(flow, nil, &rest);
    spin(0.4);
    check(rest.count == 5 && moved(flow, rest, NULL) == 0, "a flow that was never started stays at rest");
    flow.moving = YES;
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:45];
    while (moved(flow, rest, NULL) <= 1 && deadline.timeIntervalSinceNow > 0) spin(.02);
    check(moved(flow, rest, &drifted) > 1, "a moving flow drifts, by the layer's own steps");
    flow.moving = NO;
    moved(flow, nil, &drifted);
    spin(0.4);
    check(moved(flow, drifted, &held) == 0, "a stopped flow holds its picture");
    flow.moving = YES;
    check(moved(flow, held, NULL) < 1, "starting again carries on from the held picture");
    flow.moving = NO;
}

@interface HarnessSceneStub : NSObject
@property (nonatomic) UISceneActivationState activationState;
@end
@implementation HarnessSceneStub
@end

@interface HarnessSceneWindow : UIView
@property (nonatomic, strong) HarnessSceneStub *windowScene;
@end
@implementation HarnessSceneWindow
@end

@interface HarnessAttachedField : SGRArtworkField
@property (nonatomic) BOOL attached;
@property (nonatomic, strong) HarnessSceneWindow *hostWindow;
@end
@implementation HarnessAttachedField
- (UIWindow *)window { return _hostWindow ? (UIWindow *)_hostWindow : (self.attached ? (UIWindow *)self : nil); }
- (UIWindowScene *)windowScene { return nil; }
@end

@interface FieldTheme : NSObject
@property (nonatomic, strong) UIColor *canvas;
@end
@implementation FieldTheme
@end

static void setTheme(UIColor *detail) {
    FieldTheme *base = [FieldTheme new], *page = [FieldTheme new];
    base.canvas = UIColor.whiteColor;
    page.canvas = detail;
    SGRSetTokenTheme(detail ? @{@"": (id)base, @"detail": (id)page} : nil);
    [NSNotificationCenter.defaultCenter postNotificationName:SGPageThemeDidChange object:detail ? base : nil];
}

static void checkThemeRefresh(UIImage *image) {
    setTheme(UIColor.yellowColor);
    UIView *page = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 300, 500)];
    HarnessAttachedField *field = [[HarnessAttachedField alloc] initWithFrame:page.bounds];
    field.attached = YES;
    field.accentPage = page;
    [field holdPage:page];
    UIView *veil = page.subviews.lastObject;
    CALayer *cover = veil.layer.sublayers.firstObject;
    CALayer *solid = field.layer.sublayers.firstObject;
    check(CGColorEqualToColor(cover.backgroundColor, UIColor.yellowColor.CGColor) &&
          CGColorEqualToColor(solid.backgroundColor, UIColor.whiteColor.CGColor), "held page uses detail canvas, field uses base");
    setTheme(UIColor.cyanColor);
    check(CGColorEqualToColor(cover.backgroundColor, UIColor.cyanColor.CGColor), "held veil follows detail-only change");
    SGRArtworkField *resolved = [SGRArtworkField new], *fixed = [SGRArtworkField new];
    [resolved setArtwork:image identity:@"resolved" animated:NO];
    deliver(takeReplies());
    fixed.overrideColor = UIColor.blueColor;
    [field setArtwork:image identity:@"pending" animated:NO];
    NSArray *replies = takeReplies();
    field.attached = NO;
    [field didMoveToWindow];
    __block UIColor *hero, *accent;
    id observer = [NSNotificationCenter.defaultCenter addObserverForName:SGRFieldColorDidChangeNotification object:field
        queue:nil usingBlock:^(NSNotification *note) {
            hero = [note.object fieldColor];
            if (note.userInfo[@"color"]) accent = note.userInfo[@"color"];
        }];
    setTheme(nil);
    UIColor *stock = SGRNeutralField();
    check(!field.resolvedColor && [hero isEqual:stock] && !accent && CGColorEqualToColor(solid.backgroundColor, stock.CGColor),
          "detached unresolved field refreshes hero and solid without publishing artwork accent");
    field.attached = YES;
    [field didMoveToWindow];
    check(!field.resolvedColor && [field.fieldColor isEqual:stock] && [resolved.fieldColor isEqual:UIColor.redColor] &&
          [fixed.fieldColor isEqual:UIColor.blueColor], "reattachment keeps neutral and preserves resolved and override paints");
    check(veil.superview == page && CGColorEqualToColor(cover.backgroundColor, UIColor.blackColor.CGColor),
          "Default restores black without releasing hold");
    __block NSUInteger will = 0, did = 0;
    field.willRevealPage = ^{ will++; };
    field.didRevealPage = ^{ did++; };
    [field showPage];
    setTheme(UIColor.yellowColor);
    check(CGColorEqualToColor(cover.backgroundColor, UIColor.yellowColor.CGColor), "veil refresh survives fade start");
    [field sgr_revealImmediately];
    setTheme(nil);
    [field holdPage:page];
    [field sgr_revealImmediately];
    deliver(replies);
    HARNESS_AWAIT(did);
    check(!page.subviews.count && will == 1 && did == 1, "immediate release remains one-shot");
    check([field.resolvedColor isEqual:UIColor.redColor] && [accent isEqual:UIColor.redColor],
          "pending palette still resolves and publishes artwork accent");
    [NSNotificationCenter.defaultCenter removeObserver:observer];
}

static void finishPreparation(void) {
    HARNESS_CHECK(preparation);
    preparation();
    preparation = nil;
    __block BOOL drained = NO;
    dispatch_async(dispatch_get_main_queue(), ^{ drained = YES; });
    while (!drained) [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:NSDate.distantFuture];
}

static void checkShaderHold(UIImage *art) {
    SGRFluidRenderer original = SGRFluidRendererChosen();
    SGRSetFluidRenderer(SGRFluidRendererSmooth);
    HarnessAttachedField *field = [[HarnessAttachedField alloc] initWithFrame:CGRectMake(0, 0, 300, 500)];
    field.traitOverrides.displayScale = 2;
    sg_field = field;
    field.hostWindow = [[HarnessSceneWindow alloc] initWithFrame:field.bounds];
    field.motionHeld = YES;
    field.fluid = YES;
    [field layoutIfNeeded];
    SGRFluidLayer *fluid = [field valueForKey:@"fluidLayer"];
    SGRFluidGPULayer *gpu = [fluid valueForKey:@"gpu"];
    HARNESS_CHECK(gpu);
    HARNESS_AWAIT(gpu.ready);
    [field setArtwork:art identity:@"shader" animated:NO];
    finishPreparation();
    deliver(takeReplies());
    cover(YES);
    shader = SGShaderPortFieldOnly;
    updateFieldCoverage();
    cover(NO);
    field.motionHeld = NO;
    HARNESS_CHECK(gpu.held && !gpu.rendering && !readers);
    shader = SGShaderPortUncovered;
    allowSpectrum = YES;
    updateFieldCoverage();
    HARNESS_AWAIT(gpu.rendering && readers == 1);
    allowSpectrum = NO;
    shader = SGShaderPortFieldAndCover;
    updateFieldCoverage();
    HARNESS_CHECK(gpu.held && !gpu.rendering && !readers);
    field.hostWindow = nil;
    [field didMoveToWindow];
    shader = SGShaderPortUncovered;
    sg_field = nil;
    SGRSetFluidRenderer(original);
    puts("PASS: Smooth Fluid display link and spectrum stay off across clip-to-shader handoff, resume on release");
}

static void checkHandover(UIImage *first, UIImage *second, UIImage *third) {
    playback = [FieldPlayback new];
    previousCover = first;
    SGRArtworkField *still = [[SGRArtworkField alloc] initWithFrame:CGRectMake(0, 0, 300, 500)];
    still.showsBackdrop = YES;
    for (NSDictionary *metadata in @[@{@"album_uri": @"custom"}, @{@"image_url": @"edited"},
                                      @{@"image_url": @"https://example.org/cover.jpg"}, @{}]) {
        [still setArtwork:first identity:@"previous" animated:NO];
        deliver(takeReplies());
        playback.metadata = metadata;
        showArtwork(still, YES);
        if (metadata.count)
            check(showsBackdrop(still, first) && !still.paletteColor, "pending artwork keeps the previous rendered backdrop");
        else
            check(!showsBackdrop(still, first) && !still.resolvedColor, "no artwork source clears the rendered backdrop");
    }
    SGRFluidRenderer original = SGRFluidRendererChosen();
    SGRSetFluidRenderer(SGRFluidRendererLight);
    HarnessAttachedField *field = [[HarnessAttachedField alloc] initWithFrame:still.bounds];
    field.attached = YES;
    field.motionHeld = YES;
    field.fluid = YES;
    [field layoutIfNeeded];
    [field setArtwork:first identity:@"A" animated:NO];
    finishPreparation();
    deliver(takeReplies());
    SGRFluidLayer *layer = [field valueForKey:@"fluidLayer"];
    CALayer *canvas = [layer valueForKey:@"canvas"];
    CALayer *copy = canvas.sublayers.firstObject.sublayers.firstObject;
    id frame = copy.contents;
    HARNESS_CHECK(frame && !canvas.hidden && !layer.hidden);
    [field setArtwork:second identity:@"B" animated:NO];
    playback.metadata = @{@"album_uri": @"custom"};
    showArtwork(field, YES);
    finishPreparation();
    deliver(takeReplies());
    check(copy.contents == frame && !canvas.hidden && !layer.hidden && !field.paletteColor,
          "retired Fluid preparation cannot publish B over rendered A while waiting for C");
    [field setArtwork:third identity:@"C" animated:NO];
    finishPreparation();
    deliver(takeReplies());
    check(copy.contents && copy.contents != frame && !layer.hidden && [layer valueForKey:@"presentedSource"] == third,
          "valid Fluid replacement C supersedes the held frame");
    [field clearArtwork];
    SGRSetFluidRenderer(original);
}

static void checkSceneOnlyBackgroundAndMove(UIImage *image, UIImage *second) {
    active = YES;
    sg_resigned = NO;
    HarnessSceneStub *sceneA = [HarnessSceneStub new];
    sceneA.activationState = UISceneActivationStateForegroundActive;
    HarnessSceneStub *sceneB = [HarnessSceneStub new];
    sceneB.activationState = UISceneActivationStateForegroundActive;
    HarnessSceneWindow *windowA = [[HarnessSceneWindow alloc] initWithFrame:CGRectMake(0, 0, 300, 500)];
    windowA.windowScene = sceneA;
    HarnessSceneWindow *windowB = [[HarnessSceneWindow alloc] initWithFrame:CGRectMake(0, 0, 300, 500)];
    windowB.windowScene = sceneB;

    HarnessAttachedField *field = [[HarnessAttachedField alloc] initWithFrame:CGRectMake(0, 0, 300, 500)];
    field.hostWindow = windowA;
    field.flows = YES;
    [field didMoveToWindow];
    [field setArtwork:image identity:@"scene1" animated:NO];
    deliver(takeReplies());
    check(field.artworkMoving, "active scene starts flow motion");

    __block NSUInteger backdropCalls = 0;
    field.backdropChanged = ^(NSTimeInterval duration) { backdropCalls++; };
    accentRequests = [NSMutableArray array];

    // Scene A backgrounds while app stays active (another scene such as CarPlay keeps app active).
    [NSNotificationCenter.defaultCenter postNotificationName:UISceneDidEnterBackgroundNotification object:sceneA];
    check(!field.artworkMoving, "scene-only background stops flow while app stays active");
    check(backdropCalls == 1, "scene-only background delivers backdropChanged(0) to stop ink sampler");

    // Track change while in backgrounded scene defers palette work.
    [field setArtwork:second identity:@"scene2" animated:NO];
    check(accentRequests.count == 0, "backgrounded scene defers field palette work");

    sceneA.activationState = UISceneActivationStateBackground;
    [NSNotificationCenter.defaultCenter postNotificationName:UISceneWillEnterForegroundNotification object:sceneA];
    check(accentRequests.count == 1 && accentRequests.firstObject == second && !field.artworkMoving,
          "scene entry reads the current palette without motion before the scene accessor advances");
    deliver(takeReplies());
    [accentRequests removeAllObjects];
    [NSNotificationCenter.defaultCenter postNotificationName:UISceneDidEnterBackgroundNotification object:sceneA];
    [field setArtwork:image identity:@"scene3" animated:NO];
    [field setArtwork:second identity:@"scene4" animated:NO];

    // Moving field to an active scene flushes deferred palette and resumes motion without app activation.
    field.hostWindow = windowB;
    [field didMoveToWindow];
    check(accentRequests.count == 1 && accentRequests.firstObject == second,
          "moving field from backgrounded scene to active scene flushes deferred palette");
    check(field.artworkMoving, "moving field to active scene resumes flow motion");
    deliver(takeReplies());

    [NSNotificationCenter.defaultCenter postNotificationName:UISceneDidActivateNotification object:sceneA];
    field.hostWindow = nil;
    [field didMoveToWindow];
}

static SGRFlowLayer *flowLayerOf(SGRArtworkField *field) {
    for (CALayer *layer in field.layer.sublayers) {
        if ([layer isKindOfClass:SGRFlowLayer.class]) return (SGRFlowLayer *)layer;
    }
    return nil;
}

static void checkResignWhileAccessorActive(UIImage *image, UIImage *second) {
    active = YES;
    sg_resigned = NO;
    HarnessAttachedField *field = [[HarnessAttachedField alloc] initWithFrame:CGRectMake(0, 0, 300, 500)];
    field.attached = YES;
    field.flows = YES;
    [field setArtwork:image identity:@"flow1" animated:NO];
    deliver(takeReplies());
    [field layoutIfNeeded];
    SGRFlowLayer *flow = flowLayerOf(field);
    check(flow != nil && field.artworkMoving && flow.moving, "attached flow field starts moving while active");
    renderHold = CACurrentMediaTime() + 1;
    transitionChanged(field);
    check(!field.artworkMoving, "automatic close holds the field");
    renderHold = 0;
    transitionChanged(field);
    check(field.artworkMoving, "a held interactive close keeps the field live");

    NSArray<NSValue *> *start = nil, *drifted = nil, *held = nil;
    moved(flow, nil, &start);
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5];
    while (moved(flow, start, NULL) <= 1 && deadline.timeIntervalSinceNow > 0) spin(.02);
    check(moved(flow, start, &drifted) > 1, "attached flow timer advances discs while active");

    // Resign while SGRArtworkAppIsActive() still reports YES: motion must stop synchronously on main and hold its frame.
    [pending removeAllObjects];
    [fieldRequests removeAllObjects];
    [accentRequests removeAllObjects];
    sg_resigned = YES;
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationWillResignActiveNotification object:nil];
    check(!field.artworkMoving && !flow.moving, "resign stops flow synchronously even while accessor says active");
    moved(flow, nil, &drifted);

    // Queued power notification, layout pass, and cover accent update while resigned must not restart flow or fetch.
    [NSNotificationCenter.defaultCenter postNotificationName:NSProcessInfoPowerStateDidChangeNotification object:nil];
    [field setNeedsLayout];
    [field layoutIfNeeded];
    [field setArtwork:second identity:@"flow2" animated:YES];
    followCover(second, @"flow2");
    spin(0.3);
    check(!field.artworkMoving && !flow.moving && moved(flow, drifted, &held) == 0 && !pending.count,
          "queued power update, layout and artwork change keep flow stopped and frame held while resigned");

    // Transitioning to background and delivering another power update keeps flow stopped.
    active = NO;
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidEnterBackgroundNotification object:nil];
    [NSNotificationCenter.defaultCenter postNotificationName:NSProcessInfoPowerStateDidChangeNotification object:nil];
    spin(0.25);
    check(!field.artworkMoving && !flow.moving && moved(flow, held, NULL) == 0,
          "backgrounded flow stays stopped after queued power update");

    // Reactivation resumes the real flow timer and resolves the deferred palette/accent once.
    active = YES;
    sg_resigned = NO;
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    resumeCoverAccent();
    __block BOOL resumed = NO;
    dispatch_async(dispatch_get_main_queue(), ^{ resumed = YES; });
    while (!resumed) spin(.01);
    check(field.artworkMoving && flow.moving, "reactivation resumes eligible flow motion");
    check(accentRequests.count == 2 && accentRequests.firstObject == second && accentRequests.lastObject == second,
          "reactivation fetches deferred flow palette and cover accent once for latest cover");
    deliver(takeReplies());
    deadline = [NSDate dateWithTimeIntervalSinceNow:5];
    while (moved(flow, held, NULL) <= 0.5 && deadline.timeIntervalSinceNow > 0) spin(.02);
    check(moved(flow, held, NULL) > 0.5, "resumed flow timer advances discs again after activation");
    field.attached = NO;
    [field didMoveToWindow];
}

int main(void) {
    @autoreleasepool {
        pending = [NSMutableArray array];
        UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
        format.scale = 1;
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(8, 8) format:format];
        UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [UIColor.blueColor setFill];
            UIRectFill(CGRectMake(0, 0, 8, 8));
        }];
        checkThemeRefresh(image);
        SGRArtworkField *field = [[SGRArtworkField alloc] initWithFrame:CGRectMake(0, 0, 300, 500)];
        [field setArtwork:image identity:@"cover" animated:NO];
        NSArray *oldStill = takeReplies();
        field.flows = YES;
        deliver(takeReplies());
        check(showsFlow(field), "artwork supplied before Colours configuration becomes a visible flow");
        deliver(oldStill);
        check(showsFlow(field) && ![field.fieldColor isEqual:UIColor.redColor],
              "a late still-mode palette cannot overwrite the Colours field");

        // A completed palette must not make the same artwork permanently ineligible for another mode.
        field.flows = NO;
        deliver(takeReplies());
        field.flows = YES;
        [field setArtwork:image identity:@"cover" animated:NO];
        deliver(takeReplies());
        check(showsFlow(field), "retained artwork restores Colours after a completed mode change");

        SGRArtworkField *returning = [[SGRArtworkField alloc] initWithFrame:CGRectMake(0, 0, 300, 500)];
        returning.flows = YES;
        [returning setArtwork:image identity:@"cover" animated:NO];
        NSArray *oldFlow = takeReplies();
        returning.flows = NO;
        deliver(takeReplies());
        deliver(oldFlow);
        check(!showsFlow(returning) && [returning.fieldColor isEqual:UIColor.redColor],
              "leaving Colours retires its pending palette and applies the still-mode palette");

        returning.mainColor = YES;
        [returning setArtwork:image identity:@"cover" animated:NO];
        deliver(takeReplies());
        check([returning.fieldColor isEqual:UIColor.blueColor], "same cover switches from edge to dominant color");
        returning.mainColor = NO;
        deliver(takeReplies());
        check([returning.fieldColor isEqual:UIColor.redColor], "same cover switches back to its edge color");

        SGRArtworkField *fluid = [[SGRArtworkField alloc] initWithFrame:CGRectMake(0, 0, 300, 500)];
        fluid.showsBackdrop = YES;
        fluid.fluid = YES;
        SGRFluidLayer *surface = [fluid valueForKey:@"fluidLayer"];
        fluid.frame = CGRectMake(0, 0, 358, 480);
        fluid.backdropHeight = 480;
        [fluid layoutIfNeeded];
        HARNESS_CHECK(CGRectEqualToRect(surface.visibleRect, CGRectMake(0, 0, 358, 480)));
        fluid.bounds = CGRectMake(0, 0, 358, 236);
        fluid.backdropHeight = 0;
        [fluid layoutIfNeeded];
        HARNESS_CHECK(CGRectEqualToRect(surface.visibleRect, CGRectMake(0, 0, 358, 236)));
        puts("PASS: preview and short windowless fields fit their painted bounds");
        [fluid setArtwork:image identity:@"cover" animated:NO];
        NSArray *oldFluid = takeReplies();
        fluid.fluid = NO;
        [fluid setArtwork:image identity:@"cover" animated:NO];
        deliver(takeReplies());
        check(showsBackdrop(fluid, image), "Fluid to Still restores the retained cover without a new track");
        deliver(oldFluid);
        check(showsBackdrop(fluid, image) && [fluid.fieldColor isEqual:UIColor.greenColor],
              "a late Fluid-mode palette cannot replace the restored still palette");

        fluid.fluid = YES;
        BOOL covered = !showsBackdrop(fluid, image);
        fluid.fluid = NO;
        deliver(takeReplies());
        check(covered && showsBackdrop(fluid, image),
              "a completed still backdrop returns after another Fluid round trip");
        fluid.fluid = YES;
        [fluid clearArtwork];
        [fluid setProvisionalColor:UIColor.blueColor];
        check([fluid.fieldColor isEqual:UIColor.blueColor],
              "a field cleared after a background skip shows Spotify's color while waiting for new artwork");
        // A still-only field never registered the motion observers. It must resume too.
        SGRArtworkField *still = [[SGRArtworkField alloc] initWithFrame:field.bounds];
        still.showsBackdrop = YES;
        [still setArtwork:image identity:@"first" animated:NO];
        followCover(image, @"first");
        NSArray *late = takeReplies();
        fieldRequests = [NSMutableArray array];
        accentRequests = [NSMutableArray array];
        active = NO;
        UIImage *second = [UIImage imageWithCGImage:image.CGImage];
        UIImage *latest = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [UIColor.redColor setFill];
            UIRectFill(CGRectMake(0, 0, 8, 8));
        }];
        [still setArtwork:second identity:@"second" animated:NO];
        followCover(second, @"second");
        [still setArtwork:latest identity:@"latest" animated:NO];
        followCover(latest, @"latest");
        check(!pending.count, "inactive track changes request neither a field palette nor a cover accent");
        active = YES;
        for (int i = 0; i < 2; i++) {
            [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
            resumeCoverAccent();
        }
        __block BOOL resumed = NO;
        dispatch_async(dispatch_get_main_queue(), ^{ resumed = YES; });
        while (!resumed) spin(.01);
        check(fieldRequests.count == 1 && fieldRequests.firstObject == latest, "activation reads one field palette for the last cover");
        check(accentRequests.count == 1 && accentRequests.firstObject == latest, "activation reads one accent for the last cover");
        deliver(takeReplies());
        deliver(late);
        check(showsBackdrop(still, latest) && accents == 1, "late field and accent replies cannot overwrite the last cover");
        displayCover(still, image, @"in-flight", NO, nil, NO);
        NSArray *stale = takeReplies();
        displayCover(still, image, @"in-flight", YES, nil, YES);
        NSUInteger waitingAccents = accents;
        deliver(stale);
        check(showsBackdrop(still, latest) && accents == waitingAccents,
              "waiting for the next track keeps the rendered backdrop but rejects obsolete palette and accent replies");
        displayCover(still, image, @"in-flight", YES, UIColor.blueColor, YES);
        check(!showsBackdrop(still, latest) && [still.fieldColor isEqual:UIColor.blueColor],
              "the next track's provisional color replaces the held backdrop");
        displayCover(still, image, @"new", NO, nil, NO);
        deliver(takeReplies());
        check(showsBackdrop(still, image), "the new track's own cover supersedes its provisional color");
        checkRetainedStill(image, latest);
        checkResignWhileAccessorActive(image, latest);
        checkSceneOnlyBackgroundAndMove(image, latest);
        checkShaderHold(image);
        checkHandover(image, latest, [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [UIColor.greenColor setFill];
            UIRectFill(CGRectMake(0, 0, 8, 8));
        }]);
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        id saved = [defaults objectForKey:SGRKeyLyricsColors];
        observeCurrentCover();
        SGRSetLyricsColorMode(SGRLyricsColorCover);
        for (NSNumber *enabled in @[@NO, @YES]) {
            controlsFollow = enabled.boolValue;
            NSUInteger before = accents;
            currentCover = image;
            refreshLyricsCover();
            deliver(takeReplies());
            UIColor *ink = SGRLyricsVoiceColor(SGRLyricsSolo, SGRLyricsColorModeNow(), NO);
            CGFloat r, g, b;
            check([ink getRed:&r green:&g blue:&b alpha:NULL] && b > r && b > g &&
                  accents == before + enabled.integerValue, "blue lyrics follow artwork independently of the player controls");
            NSUInteger painted = accents;
            withdrawn = YES;
            [NSNotificationCenter.defaultCenter postNotificationName:SGCurrentArtworkDidChange object:nil];
            check([SGRLyricsVoiceColor(SGRLyricsSolo, SGRLyricsColorModeNow(), NO) isEqual:UIColor.whiteColor] &&
                  accents == painted, "withdrawal clears lyrics immediately without clearing the held control accent");
            withdrawn = NO;
            [NSNotificationCenter.defaultCenter postNotificationName:SGCurrentArtworkDidChange object:nil];
            NSArray *lateCover = takeReplies();
            withdrawn = YES;
            [NSNotificationCenter.defaultCenter postNotificationName:SGCurrentArtworkDidChange object:nil];
            deliver(lateCover);
            check(lateCover.count && [SGRLyricsVoiceColor(SGRLyricsSolo, SGRLyricsColorModeNow(), NO) isEqual:UIColor.whiteColor],
                  "a late palette cannot tint lyrics with withdrawn artwork");
            currentCover = latest;
            withdrawn = NO;
            showArtwork(nil, YES);
            [NSNotificationCenter.defaultCenter postNotificationName:SGCurrentArtworkDidChange object:nil];
            deliver(takeReplies());
            ink = SGRLyricsVoiceColor(SGRLyricsSolo, SGRLyricsColorModeNow(), NO);
            check([ink getRed:&r green:&g blue:&b alpha:NULL] && b > r && b > g,
                  "same-track replacement restores cover ink despite the retained display identity");
            currentCover = nil;
            refreshLyricsCover();
            check([SGRLyricsVoiceColor(SGRLyricsSolo, SGRLyricsColorModeNow(), NO) isEqual:UIColor.whiteColor],
                  "the previous track's held artwork cannot tint lyrics");
        }
        if (saved) [defaults setObject:saved forKey:SGRKeyLyricsColors];
        else [defaults removeObjectForKey:SGRKeyLyricsColors];
        checkDrift();
        printf("%d failed\n", failures);
        return failures ? 1 : 0;
    }
}
