// The scheduler runs 20 opportunities per simulated second. Its physical switch is independent
// of what Spotify sees through isPaused. The playback clock keeps advancing during suppression.
#import "Player.h"
#import "Core/SGVisualMode.h"
#import "Shared/Player/PlayerState.h"
#import "Redesigned/Kit/SGRRestyle.h"
#import "Redesigned/Theme/SGRTheme.h"
atomic_bool SGRThemeActive;
SGRThemePalette *SGRThemeForPage(NSString *page) { return nil; }
#import "../harness-fail.h"
#import <objc/runtime.h>
#import <stdatomic.h>
#import <CoreText/SFNTLayoutTypes.h>

// Window geometry, not a desktop application. Mount delivers the same visibility notification
// as UIKit; geometry in these flat fixtures is already expressed in window coordinates.
@interface TrackerNode : NSObject
@property CGRect bounds;
@property CGFloat alpha;
@property (getter=isHidden) BOOL hidden;
@property BOOL clipsToBounds;
@property UISceneActivationState activationState;
@property (nonatomic, copy) NSString *accessibilityIdentifier;
@property (nonatomic, weak) TrackerNode *superview;
@end
static TrackerNode *surface;
@implementation TrackerNode
- (instancetype)init { if ((self = [super init])) _alpha = 1; return self; }
- (id)window { return _superview.window ?: (self == surface ? self : nil); }
- (id)windowScene { return self; }
- (BOOL)isDescendantOfView:(id)view { return self == view || [_superview isDescendantOfView:view]; }
- (void)didMoveToWindow {}
- (id)screen { return self; }
- (CGFloat)scale { return 3; }
- (CGRect)convertRect:(CGRect)rect toView:(id)view { return rect; }
@end
@interface TrackerLabel : TrackerNode
@property (copy) NSString *text;
@property (copy) NSAttributedString *attributedText;
@end
@implementation TrackerLabel
@end
// Hold the installer at the instant the runtime has published the invalidate hook, before
// method_setImplementation returns. The background caller must already be able to forward.
static dispatch_block_t atPublication;
static IMP publish(Method method, IMP imp) {
    IMP original = method_setImplementation(method, imp);
    if (method_getName(method) == @selector(invalidate) && atPublication) atPublication();
    return original;
}
#define method_setImplementation publish
#import "Shared/Lyrics/SGLyricsClockHold.m"
#import "PlayerProgress.m"
#undef method_setImplementation

BOOL SGRRollingDigitsWatched(UILabel *label) { return NO; }
void SGRRollingDigitsMovedToWindow(UILabel *label) {}
void SGRRollingDigitsTextChanged(UILabel *label, NSAttributedString *before) {}
void SGRBackdropInkObserve(UIView *view, void (^changed)(void)) {}
UIColor *SGRInkFor(UIView *view, CGFloat alpha, CGFloat lightAlpha, BOOL *plusL) { return UIColor.whiteColor; }
#include "digits.inc"

static CGRect cover;
static BOOL lyrics, twoColumns;
static NSUInteger position;
static char kNotice;
NSNotificationName const SGRPlayerVisibilityDidChangeNotification = @"settled";
NSString *const SGPlayerTransitionNotification = @"transition-began";
NSString *const SGPlayerTransitionEndedNotification = @"transition-ended";
NSNotificationName const SGPlayerSpeedDidChangeNotification = @"speed-changed";
@interface TrackerPlayback : NSObject
@property double duration, playbackSpeed;
@property double positionAsOfTimestamp;
@property (nonatomic, strong) NSDate *timestamp;
@property (nonatomic, copy) NSString *URI;
@end
@implementation TrackerPlayback
- (id)track { return self; }
@end
static TrackerPlayback *playback;
SPTPlayerState *SGPlayerState(void) { return (SPTPlayerState *)playback; }
BOOL SGRedesignedUI(void) { return NO; } // install on the scheduler double, not the system scheduler
BOOL SGRPlayerTwoColumns(void) { return twoColumns; }
BOOL SGRPlayerLyricsOpen(void) { return lyrics; }
BOOL SGRPlayerLandscapeCovers(UIWindow *window) { return NO; }
static BOOL interactive = YES;
BOOL SGRPlayerInteractiveMorph(void) { return interactive; }
__weak UIView *sgr_hiddenBarProgress;
CGRect SGRSettledPlayerRect(UIWindow *window) { return cover; }
void SGRObserveVisibility(UIView *view, dispatch_block_t changed) {
    HARNESS_CHECK(NSThread.isMainThread);
    objc_setAssociatedObject(view, &kNotice, changed, OBJC_ASSOCIATION_COPY_NONATOMIC);
}
static void settled(CGRect rect) {
    cover = rect;
    [NSNotificationCenter.defaultCenter postNotificationName:SGRPlayerVisibilityDidChangeNotification object:nil];
}
@interface TrackerSliderBase : TrackerNode
@property float value;
@property float minimumValue, maximumValue;
@property (getter=isTracking) BOOL tracking;
- (CGRect)trackRectForBounds:(CGRect)bounds;
@end
@implementation TrackerSliderBase
- (CGRect)trackRectForBounds:(CGRect)bounds { return bounds; }
- (void)setValue:(float)value animated:(BOOL)animated { _value = value; }
@end

NSString *SGURIString(id uri) { return uri; }
static UIView *durationUnit;
UIView *SGRFindByIdentifier(UIView *root, NSString *identifier, const void *key) {
    return root == durationUnit && [identifier isEqual:@"now-playing-time-take-label"] ? root : nil;
}
static BOOL deferLayout(UIView *view) { return NO; }
#include "seek-hold.inc"

static char kBarKey;
typedef UIView SGRBarRail;
static BOOL nativeSplitSupersedes(UISlider *slider, SGRBarRail *rail) { return NO; }
static BOOL mountedRail(UISlider *slider, SGRBarRail *rail) { return NO; }
static void placeRestingRail(UISlider *slider, SGRBarRail *rail) {}
@interface TrackerSlider : TrackerSliderBase
@end
@implementation TrackerSlider
- (id)window { return durationUnit && self.superview == (id)durationUnit ? surface : [super window]; }
#include "slider-setters.inc"
@end

// The mini player's UIKit fill (Spotify's ProgressBar.Slider: a hidden 10 pt thumb over 2 pt track images) drawn to
// either end of its track, and any other such slider left to UIKit's thumb travel.
#include "mini-bar.inc"
@interface TravelSlider : UISlider
@end
@implementation TravelSlider
#include "thumb-travel.inc"
@end

static UIImage *travelImage(CGFloat side, UIColor *color) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 1;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side, side) format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [color setFill];
        UIRectFill(CGRectMake(0, 0, side, side));
    }];
}

// Whether the slider draws its played (white) part at x on its track's middle row.
static BOOL playedAt(UISlider *slider, CGFloat x) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 1;
    format.opaque = YES;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:slider.bounds.size format:format];
    CGFloat row = CGRectGetMidY([slider trackRectForBounds:slider.bounds]);
    UIImage *drawn = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [slider.layer renderInContext:context.CGContext];
    }];
    uint8_t pixel[4] = {0};
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef probe = CGBitmapContextCreate(pixel, 1, 1, 8, 4, space, (CGBitmapInfo)kCGImageAlphaNoneSkipLast);
    CGContextDrawImage(probe, CGRectMake(-floor(x), -(slider.bounds.size.height - 1 - floor(row)),
                                         slider.bounds.size.width, slider.bounds.size.height), drawn.CGImage);
    CGContextRelease(probe);
    CGColorSpaceRelease(space);
    return pixel[0] > 200;
}

static void checkThumbTravel(void) {
    UIView *slot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 346, 20)];
    slot.accessibilityIdentifier = @"now-playing-bar-duration";
    UIView *element = [[UIView alloc] initWithFrame:slot.bounds];
    [slot addSubview:element];
    for (NSNumber *mini in @[@YES, @NO]) {
        TravelSlider *slider = [[TravelSlider alloc] initWithFrame:CGRectMake(0, 0, 346, 20)];
        [slider setMinimumTrackImage:travelImage(2, UIColor.whiteColor) forState:UIControlStateNormal];
        [slider setMaximumTrackImage:travelImage(2, UIColor.darkGrayColor) forState:UIControlStateNormal];
        [slider setThumbImage:travelImage(10, UIColor.clearColor) forState:UIControlStateNormal];
        if (mini.boolValue) [element addSubview:slider];
        CGRect track = [slider trackRectForBounds:slider.bounds];
        CGFloat first = CGRectGetMinX(track) + 0.5, last = CGRectGetMaxX(track) - 0.5;
        slider.value = 1;
        [slider layoutIfNeeded];
        BOOL end = playedAt(slider, last);
        slider.value = 0;
        [slider layoutIfNeeded];
        BOOL start = playedAt(slider, first);
        HARNESS_CHECK(track.size.width == 340);
        HARNESS_CHECK(mini.boolValue ? end && !start : !end && start);
    }
}

static void checkRelease(TrackerSlider *slider) {
    playback = [TrackerPlayback new];
    playback.duration = 200;
    playback.URI = @"song";
    slider.minimumValue = 10;
    slider.maximumValue = 110;
    slider.value = 85;
    sg_scrubSlider = (UISlider *)slider;
    sg_scrubTrack = playback.URI;
}

static void finishRelease(TrackerSlider *slider) {
    playback.timestamp = NSDate.distantPast;
    playback.positionAsOfTimestamp = 150;
    HARNESS_CHECK(seekHeld());
    playback.timestamp = NSDate.distantFuture;
    playback.positionAsOfTimestamp = 20;
    HARNESS_CHECK(seekHeld());
    playback.positionAsOfTimestamp = 150;
    HARNESS_CHECK(!seekHeld());
    playback.URI = @"next";
    sg_scrubSlider = (UISlider *)slider;
    HARNESS_CHECK(!holdScrubRelease((UISlider *)slider));
    sg_scrubSlider = nil;
    puts("drag release: rejects stale timestamps and old positions, acknowledges the scaled target, rejects changed track");
}

@interface NowPlaying_ElementsImpl_TestWeakWrapper : NSObject
@property (nonatomic) TrackerSlider *slider;
@property (nonatomic) TrackerLabel *label;
@property (nonatomic) TrackerLabel *remaining;
@property NSUInteger fires;
@end
@implementation NowPlaying_ElementsImpl_TestWeakWrapper
- (void)displayLinkFired:(id)link {
    ++_fires;
    [_slider setValue:position animated:NO];
    _label.text = @(position).stringValue;
    _remaining.text = @(position).stringValue;
}
@end
__attribute__((objc_runtime_name("Lyrics_TextElementImpl.UpdateProgressEffectHandler")))
@interface _TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler : NSObject
@property NSUInteger fires;
@property NSUInteger lastPosition;
@property (nonatomic, copy) dispatch_block_t onFire;
@end
@implementation _TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler
- (void)onDisplayLink {
    ++_fires;
    _lastPosition = position;
    if (_onFire) _onFire();
}
@end
@interface _TtC28NowPlaying_PublishersKitImplP33_511666F69F010A0FB8E91DF20F9CD1E911WeakWrapper : NSObject
@property NSUInteger fires;
@end
@implementation _TtC28NowPlaying_PublishersKitImplP33_511666F69F010A0FB8E91DF20F9CD1E911WeakWrapper
- (void)displayLinkFired:(id)link { ++_fires; }
@end
@interface UnrelatedDisplayLinkTarget : NSObject
@property NSUInteger fires;
@end
@implementation UnrelatedDisplayLinkTarget
- (void)onDisplayLink { ++_fires; }
@end
@interface _TtC11RiveRuntime17RiveCADisplayLink : NSObject
@property NSUInteger fires;
@end
@implementation _TtC11RiveRuntime17RiveCADisplayLink
- (void)_tick { ++_fires; }
@end
@interface TrackerLink : NSObject
@property (getter=isPaused) BOOL paused;
@property id target;
@property SEL selector;
@property BOOL invalidatedOnWorker;
@property CAFrameRateRange preferredFrameRateRange;
@property BOOL scheduledTracking;
@end
@implementation TrackerLink
- (void)addToRunLoop:(NSRunLoop *)loop forMode:(NSRunLoopMode)mode {
    if ([mode isEqual:NSRunLoopCommonModes] || [mode isEqual:UITrackingRunLoopMode]) _scheduledTracking = YES;
}
- (void)removeFromRunLoop:(NSRunLoop *)loop forMode:(NSRunLoopMode)mode {
    if ([mode isEqual:NSRunLoopCommonModes] || [mode isEqual:UITrackingRunLoopMode]) _scheduledTracking = NO;
}
- (void)setPreferredFramesPerSecond:(NSInteger)fps {
    _preferredFrameRateRange = CAFrameRateRangeMake(fps, fps, fps);
}
+ (instancetype)displayLinkWithTarget:(id)owner selector:(SEL)selector {
    TrackerLink *link = [self new]; link.target = owner; link.selector = selector;
    link.preferredFrameRateRange = CAFrameRateRangeMake(20, 20, 20);
    return link;
}
- (NSUInteger)second {
    NSUInteger before = ((NSNumber *)[_target valueForKey:@"fires"]).unsignedIntegerValue;
    int opportunities = _preferredFrameRateRange.preferred;
    for (int i = 0; i < opportunities; ++i) {
        if (_paused || !_target) continue;
        if (_selector == @selector(onDisplayLink) || _selector == @selector(_tick)) ((void (*)(id, SEL))objc_msgSend)(_target, _selector);
        else ((void (*)(id, SEL, id))objc_msgSend)(_target, _selector, self);
    }
    return ((NSNumber *)[_target valueForKey:@"fires"]).unsignedIntegerValue - before;
}
- (void)invalidate { _paused = YES; _target = nil; _invalidatedOnWorker = !NSThread.isMainThread; }
- (NSUInteger)trackingSecond { return _scheduledTracking ? [self second] : 0; }
@end
@interface NativeTrackerLink : TrackerLink
@end
@implementation NativeTrackerLink
@end
@interface TrackerScreen : NSObject
@end
@implementation TrackerScreen
- (TrackerLink *)displayLinkWithTarget:(id)target selector:(SEL)sel {
    TrackerLink *link = [TrackerLink new];
    link.target = target;
    link.selector = sel;
    link.preferredFrameRateRange = CAFrameRateRangeMake(60, 60, 60);
    return link;
}
@end
static void checkRiveHold(void) {
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    _TtC11RiveRuntime17RiveCADisplayLink *owner = [_TtC11RiveRuntime17RiveCADisplayLink new];
    TrackerLink *link = [TrackerScreen.new displayLinkWithTarget:owner selector:@selector(_tick)];
    HARNESS_CHECK([link second] == 60);
    [center postNotificationName:UIApplicationDidEnterBackgroundNotification object:nil];
    link.paused = NO;
    HARNESS_CHECK(!link.isPaused && [link second] == 0);
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    HARNESS_CHECK(owner.fires == 60 && [link second] == 60);
    [link invalidate];
}
static void invalidateOnWorker(TrackerLink *link) {
    dispatch_group_t group = dispatch_group_create();
    dispatch_group_async(group, dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{ [link invalidate]; });
    HARNESS_CHECK(!dispatch_group_wait(group, dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC)));
    HARNESS_CHECK(link.invalidatedOnWorker);
}

static TrackerSlider *railIn(TrackerNode *parent) {
    TrackerSlider *slider = [TrackerSlider new];
    slider.bounds = CGRectMake(0, 0, 342, 17);
    slider.superview = parent;
    return slider;
}

@interface NowPlaying_ElementsImpl_ScrubWeakWrapper : NSObject
@property (nonatomic) TrackerSlider *slider;
@property (nonatomic) UILabel *elapsed, *remaining;
@end
@implementation NowPlaying_ElementsImpl_ScrubWeakWrapper
- (void)displayLinkFired:(id)link {
    [_slider setValue:31 animated:NO];
    _elapsed.text = @"0:42";
    _remaining.attributedText = [[NSAttributedString alloc] initWithString:@"-2:38"];
}
@end

static void checkStyledScrub(void) {
    durationUnit = [UIView new];
    NowPlaying_ElementsImpl_ScrubWeakWrapper *tracker = [NowPlaying_ElementsImpl_ScrubWeakWrapper new];
    tracker.slider = railIn((id)durationUnit);
    tracker.elapsed = [UILabel new];
    tracker.remaining = [UILabel new];
    tracker.elapsed.accessibilityIdentifier = @"now-playing-time-take-label-internal";
    tracker.remaining.accessibilityIdentifier = @"now-playing-time-remaning-label-internal";
    for (UILabel *label in @[tracker.elapsed, tracker.remaining]) {
        [durationUnit addSubview:label];
        SGRTimeLabelStyle(label);
    }
    TrackerLink *link = [TrackerLink displayLinkWithTarget:tracker selector:@selector(displayLinkFired:)];
    checkRelease(tracker.slider);
    tracker.elapsed.text = @"2:30";
    tracker.remaining.text = @"-0:50";
    [tracker displayLinkFired:link];
    HARNESS_CHECK(tracker.slider.value == 85 && [tracker.elapsed.text isEqual:@"2:30"] &&
                  [tracker.remaining.text isEqual:@"−0:50"]);
    tracker.elapsed.text = @"0:42";
    tracker.remaining.attributedText = [[NSAttributedString alloc] initWithString:@"-2:38"];
    HARNESS_CHECK([tracker.elapsed.text isEqual:@"0:42"] && [tracker.remaining.text isEqual:@"−2:38"]);
    tracker.elapsed.text = @"2:30";
    tracker.remaining.text = @"-0:50";
    HARNESS_CHECK(holdScrubRelease((UISlider *)tracker.slider));
    sg_scrubSlider = nil;
    [tracker displayLinkFired:link];
    HARNESS_CHECK(tracker.slider.value == 85 && [tracker.elapsed.text isEqual:@"2:30"] &&
                  [tracker.remaining.text isEqual:@"−0:50"]);
    finishRelease(tracker.slider);
    [tracker displayLinkFired:link];
    HARNESS_CHECK(tracker.slider.value == 31 && [tracker.elapsed.text isEqual:@"0:42"] &&
                  [tracker.remaining.text isEqual:@"−2:38"]);
    [link invalidate];
    durationUnit = nil;
    puts("styled scrub: plain and attributed times accept the vetoed value on drag and release; slider follows only after release");
}

static void checkBindingAndRange(TrackerNode *bar) {
    NSMutableArray *failed = [NSMutableArray array];
    surface.accessibilityIdentifier = nil; // mini player's window is not the full-player container
    settled(CGRectNull);
    playback = [TrackerPlayback new];
    playback.duration = 150;
    playback.playbackSpeed = 1;
    SGRProgressPlaybackChanged(150, 1);
    NowPlaying_ElementsImpl_TestWeakWrapper *tracker = [NowPlaying_ElementsImpl_TestWeakWrapper new];
    __attribute__((objc_precise_lifetime)) TrackerSlider *old = railIn(bar);
    tracker.slider = old;
    TrackerLink *clock = [TrackerLink displayLinkWithTarget:tracker selector:@selector(displayLinkFired:)];
    CAFrameRateRange own = CAFrameRateRangeMake(16, 30, 24);
    clock.preferredFrameRateRange = own;
    [clock second]; // confirm old
    HARNESS_CHECK([clock second] == 10);
    playback.playbackSpeed = 2;
    [NSNotificationCenter.defaultCenter postNotificationName:SGPlayerSpeedDidChangeNotification object:nil];
    if ([clock second] != 24) [failed addObject:@"notification-only 2x speed"];
    playback.playbackSpeed = 1;
    [NSNotificationCenter.defaultCenter postNotificationName:SGPlayerSpeedDidChangeNotification object:nil];
    settled(surface.bounds);
    HARNESS_CHECK([clock second] == 0);
    clock.paused = YES;
    old.superview = nil;
    settled(CGRectNull);
    tracker.slider = railIn(bar);
    SGRProgressOutputMounted((UIView *)tracker.slider);
    position = 137;
    HARNESS_CHECK([clock second] == 0);
    clock.paused = NO;
    // The first, unconfirmed second starts at Spotify's cadence. The scheduler snapshots
    // its opportunities at the start of each simulated second.
    if ([clock second] != 24 || tracker.slider.value != 137 || [clock second] != 10)
        [failed addObject:@"replacement while Spotify-paused"];

    TrackerNode *sticky = [TrackerNode new];
    sticky.accessibilityIdentifier = @"now-playing-sticky-header";
    sticky.superview = surface;
    NowPlaying_ElementsImpl_TestWeakWrapper *header = [NowPlaying_ElementsImpl_TestWeakWrapper new];
    header.slider = railIn(sticky);
    TrackerLink *h = [TrackerLink displayLinkWithTarget:header selector:@selector(displayLinkFired:)];
    h.preferredFrameRateRange = own;
    [h second];
    if ([h second] != 24) [failed addObject:@"sticky slider range"];
    sticky.hidden = YES;
    SGRProgressVisibilityChanged();
    HARNESS_CHECK([h second] == 0);
    sticky.hidden = NO;
    sticky.clipsToBounds = YES;
    sticky.bounds = CGRectMake(0, 80, 342, 17);
    SGRProgressVisibilityChanged();
    HARNESS_CHECK([h second] == 0);
    sticky.bounds = header.slider.bounds;
    SGRProgressVisibilityChanged();
    HARNESS_CHECK([h second] == 24);
    [h invalidate];

    NowPlaying_ElementsImpl_TestWeakWrapper *last = [NowPlaying_ElementsImpl_TestWeakWrapper new];
    last.slider = railIn(bar);
    TrackerLink *l = [TrackerLink displayLinkWithTarget:last selector:@selector(displayLinkFired:)];
    l.preferredFrameRateRange = own;
    [l second];
    HARNESS_CHECK([l second] == 10);
    [l invalidate];
    if (!CAFrameRateRangeIsEqualToRange(l.preferredFrameRateRange, own))
        [failed addObject:@"range after invalidation"];
    [clock invalidate];
    if (failed.count) HARNESS_FAIL(@"%@", [failed componentsJoinedByString:@"; "]);
}

static void drainMainQueue(void) {
    __block BOOL drained = NO;
    dispatch_async(dispatch_get_main_queue(), ^{ drained = YES; });
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5];
    while (!drained && deadline.timeIntervalSinceNow > 0)
        [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:deadline];
    HARNESS_CHECK(drained);
}

static TrackerLink *createOnWorker(Class linkClass, id target, SEL sel) {
    __block TrackerLink *created = nil;
    dispatch_group_t group = dispatch_group_create();
    dispatch_group_async(group, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        HARNESS_CHECK(!NSThread.isMainThread);
        created = (TrackerLink *)[linkClass displayLinkWithTarget:target selector:sel];
    });
    HARNESS_CHECK(!dispatch_group_wait(group, dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC)));
    return created;
}

static void checkLyricsOwnerForClass(Class linkClass) {
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    _TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler *handler = [_TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler new];
    TrackerLink *link = (TrackerLink *)[linkClass displayLinkWithTarget:handler selector:@selector(onDisplayLink)];
    CAFrameRateRange own = CAFrameRateRangeMake(15, 60, 30);
    link.preferredFrameRateRange = own;
    position = 200;
    // Foreground cadence and covered player state never pause or throttle the lyrics owner.
    settled(surface.bounds);
    HARNESS_CHECK([link second] == 30 && CAFrameRateRangeIsEqualToRange(link.preferredFrameRateRange, own));
    HARNESS_CHECK(handler.lastPosition == 200);
    // Unproven PublishersKit WeakWrapper and generic onDisplayLink targets remain untouched while inactive.
    _TtC28NowPlaying_PublishersKitImplP33_511666F69F010A0FB8E91DF20F9CD1E911WeakWrapper *pub = [_TtC28NowPlaying_PublishersKitImplP33_511666F69F010A0FB8E91DF20F9CD1E911WeakWrapper new];
    TrackerLink *pubLink = (TrackerLink *)[linkClass displayLinkWithTarget:pub selector:@selector(displayLinkFired:)];
    UnrelatedDisplayLinkTarget *other = [UnrelatedDisplayLinkTarget new];
    TrackerLink *otherLink = (TrackerLink *)[linkClass displayLinkWithTarget:other selector:@selector(onDisplayLink)];
    // Off-main construction while active registers safely and later obeys inactivity hold.
    _TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler *workerActiveHandler = [_TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler new];
    TrackerLink *workerActiveLink = createOnWorker(linkClass, workerActiveHandler, @selector(onDisplayLink));
    drainMainQueue();
    HARNESS_CHECK([workerActiveLink second] == 20);
    // Resign pauses the lyrics owner physically while preserving Spotify's requested pause = NO.
    [center postNotificationName:UIApplicationWillResignActiveNotification object:nil];
    position = 245;
    HARNESS_CHECK(!link.isPaused && [link second] == 0 && handler.lastPosition == 200);
    HARNESS_CHECK(!workerActiveLink.isPaused && [workerActiveLink second] == 0 && workerActiveHandler.lastPosition == 200);
    HARNESS_CHECK([pubLink second] == 20 && [otherLink second] == 20);
    // Cold creation while inactive (both main and off-main): starts paused, 0 callbacks while held.
    _TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler *coldRunHandler = [_TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler new];
    TrackerLink *coldRun = (TrackerLink *)[linkClass displayLinkWithTarget:coldRunHandler selector:@selector(onDisplayLink)];
    HARNESS_CHECK(!coldRun.isPaused && [coldRun second] == 0 && coldRunHandler.fires == 0);
    _TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler *coldPausedHandler = [_TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler new];
    TrackerLink *coldPaused = (TrackerLink *)[linkClass displayLinkWithTarget:coldPausedHandler selector:@selector(onDisplayLink)];
    HARNESS_CHECK([coldPaused second] == 0);
    coldPaused.paused = YES;
    _TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler *workerColdHandler = [_TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler new];
    TrackerLink *workerCold = createOnWorker(linkClass, workerColdHandler, @selector(onDisplayLink));
    // Immediately held before main queue drains!
    HARNESS_CHECK(!workerCold.isPaused && [workerCold second] == 0 && workerColdHandler.fires == 0);
    _TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler *workerColdInvalidHandler = [_TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler new];
    TrackerLink *workerColdInvalid = createOnWorker(linkClass, workerColdInvalidHandler, @selector(onDisplayLink));
    invalidateOnWorker(workerColdInvalid);
    // Activation reconciles immediately (once) for running links; paused/invalidated stay stopped.
    NSUInteger firesBeforeActivate = handler.fires;
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    drainMainQueue();
    HARNESS_CHECK(handler.fires == firesBeforeActivate + 1 && handler.lastPosition == 245 && [link second] == 30);
    HARNESS_CHECK(CAFrameRateRangeIsEqualToRange(link.preferredFrameRateRange, own));
    HARNESS_CHECK(workerActiveHandler.lastPosition == 245 && [workerActiveLink second] == 20);
    HARNESS_CHECK(coldRunHandler.fires == 1 && coldRunHandler.lastPosition == 245 && [coldRun second] == 20);
    HARNESS_CHECK(coldPaused.isPaused && [coldPaused second] == 0 && coldPausedHandler.fires == 0);
    HARNESS_CHECK(workerColdHandler.fires == 1 && workerColdHandler.lastPosition == 245 && [workerCold second] == 20);
    HARNESS_CHECK(workerColdInvalid.isPaused && [workerColdInvalid second] == 0 && workerColdInvalidHandler.fires == 0);
    // Worker-thread invalidation preserves requested range and detaches cleanly.
    invalidateOnWorker(link);
    HARNESS_CHECK(link.isPaused && CAFrameRateRangeIsEqualToRange(link.preferredFrameRateRange, own));
    [workerActiveLink invalidate];
    [coldRun invalidate];
    [coldPaused invalidate];
    [workerCold invalidate];
    [pubLink invalidate];
    [otherLink invalidate];

    // Worker invalidation racing lyrics reveal: once invalidate returns, no reveal or unpause may land after it.
    dispatch_queue_t worker = dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0);
    for (int i = 0; i < 200; i++) {
        _TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler *raceHandler = [_TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler new];
        TrackerLink *raceLink = (TrackerLink *)[linkClass displayLinkWithTarget:raceHandler selector:@selector(onDisplayLink)];
        raceLink.preferredFrameRateRange = own;
        [center postNotificationName:UIApplicationWillResignActiveNotification object:nil];
        position = 300 + (NSUInteger)i;
        __block atomic_bool invalidDone = NO;
        __block atomic_bool firedAfterInvalid = NO;
        raceHandler.onFire = ^{
            if (atomic_load(&invalidDone)) atomic_store(&firedAfterInvalid, YES);
        };
        dispatch_semaphore_t ready = dispatch_semaphore_create(0);
        dispatch_semaphore_t done = dispatch_semaphore_create(0);
        dispatch_async(worker, ^{
            dispatch_semaphore_wait(ready, DISPATCH_TIME_FOREVER);
            [raceLink invalidate];
            atomic_store(&invalidDone, YES);
            dispatch_semaphore_signal(done);
        });
        dispatch_semaphore_signal(ready);
        [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
        HARNESS_CHECK(!dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC)));
        HARNESS_CHECK(!atomic_load(&firedAfterInvalid));
        HARNESS_CHECK(raceLink.isPaused && CAFrameRateRangeIsEqualToRange(raceLink.preferredFrameRateRange, own));
    }

    // Worker setPaused:YES before reveal wins over activation reveal even before main queue drains.
    _TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler *pauseHandler = [_TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler new];
    TrackerLink *pauseLink = (TrackerLink *)[linkClass displayLinkWithTarget:pauseHandler selector:@selector(onDisplayLink)];
    [center postNotificationName:UIApplicationWillResignActiveNotification object:nil];
    position = 510;
    dispatch_group_t pauseGroup = dispatch_group_create();
    dispatch_group_async(pauseGroup, worker, ^{ pauseLink.paused = YES; });
    HARNESS_CHECK(!dispatch_group_wait(pauseGroup, dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC)));
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    HARNESS_CHECK(pauseLink.isPaused && [pauseLink second] == 0 && pauseHandler.fires == 0);
    [pauseLink invalidate];

    // Re-entrant invalidation inside onDisplayLink during reveal completes without deadlock.
    _TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler *reentrantHandler = [_TtC22Lyrics_TextElementImpl27UpdateProgressEffectHandler new];
    TrackerLink *reentrantLink = (TrackerLink *)[linkClass displayLinkWithTarget:reentrantHandler selector:@selector(onDisplayLink)];
    reentrantLink.preferredFrameRateRange = own;
    __weak TrackerLink *weakReentrant = reentrantLink;
    reentrantHandler.onFire = ^{ [weakReentrant invalidate]; };
    [center postNotificationName:UIApplicationWillResignActiveNotification object:nil];
    position = 520;
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    HARNESS_CHECK(reentrantHandler.fires == 1 && reentrantLink.isPaused &&
                  CAFrameRateRangeIsEqualToRange(reentrantLink.preferredFrameRateRange, own));

    settled(CGRectNull);
}

static void checkNativeMode(TrackerNode *bar) {
    // Native mode: SGRedesignedUI() == NO, so progressStart() does not install Redesign hooks.
    IMP labelSetTextBefore = class_getMethodImplementation(TrackerLabel.class, @selector(setText:));
    IMP labelDidMoveBefore = class_getMethodImplementation(TrackerLabel.class, @selector(didMoveToWindow));
    progressStart();
    SGLyricsClockHoldInstall(NativeTrackerLink.class, Nil);
    // Label hooks must NOT be installed in Native mode.
    HARNESS_CHECK(class_getMethodImplementation(TrackerLabel.class, @selector(setText:)) == labelSetTextBefore);
    HARNESS_CHECK(class_getMethodImplementation(TrackerLabel.class, @selector(didMoveToWindow)) == labelDidMoveBefore);
    // Shared lyrics clock hold works identically in Native mode.
    checkLyricsOwnerForClass(NativeTrackerLink.class);
    // Redesign-only progress/label/visibility behavior must NOT appear in Native mode.
    NowPlaying_ElementsImpl_TestWeakWrapper *nativeProgress = [NowPlaying_ElementsImpl_TestWeakWrapper new];
    nativeProgress.slider = railIn(bar);
    nativeProgress.label = [TrackerLabel new];
    nativeProgress.label.accessibilityIdentifier = @"now-playing-time-take-label-internal";
    nativeProgress.remaining = [TrackerLabel new];
    nativeProgress.remaining.accessibilityIdentifier = @"now-playing-time-remaning-label-internal";
    TrackerLink *nativeLink = [NativeTrackerLink displayLinkWithTarget:nativeProgress selector:@selector(displayLinkFired:)];
    CAFrameRateRange own = CAFrameRateRangeMake(16, 30, 20);
    nativeLink.preferredFrameRateRange = own;
    settled(surface.bounds);
    HARNESS_CHECK([nativeLink second] == 20); // never throttled to 10 Hz or paused by Redesign coverage
    HARNESS_CHECK(objc_getAssociatedObject(nativeProgress.label, &kNotice) == nil);
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationWillResignActiveNotification object:nil];
    HARNESS_CHECK([nativeLink second] == 20); // Redesign progress tracker untouched in Native
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    [nativeLink invalidate];
    settled(CGRectNull);
}

int main(void) { @autoreleasepool { @try {
    checkThumbTravel();
    cover = CGRectNull;
    surface = [TrackerNode new];
    surface.bounds = CGRectMake(0, 0, 390, 840);
    TrackerNode *bar = [TrackerNode new];
    bar.bounds = CGRectMake(8, 720, 360, 30);
    bar.accessibilityIdentifier = @"SPTNowPlayingBar";
    bar.superview = surface;
    checkNativeMode(bar);
    hookTimeLabels(TrackerLabel.class);
    SGLyricsClockHoldInstall(TrackerLink.class, TrackerScreen.class);
    installProgress(TrackerLink.class);
    checkRiveHold();
    NowPlaying_ElementsImpl_TestWeakWrapper *mini = [NowPlaying_ElementsImpl_TestWeakWrapper new];
    mini.slider = [TrackerSlider new];
    mini.slider.bounds = bar.bounds;
    mini.slider.superview = bar;
    TrackerLink *unrelated = [TrackerLink new];
    atPublication = ^{ invalidateOnWorker(unrelated); };
    TrackerLink *m = [TrackerLink displayLinkWithTarget:mini selector:@selector(displayLinkFired:)];
    atPublication = nil;
    HARNESS_CHECK(unrelated.isPaused);
    position = 11;
    HARNESS_CHECK([m second] == 20 && mini.slider.value == 11);
    mini.slider.bounds = CGRectMake(0, 0, 342, 17);
    SGRProgressRailChanged((UISlider *)mini.slider, NO);
    CAFrameRateRange own = CAFrameRateRangeMake(16, 30, 20);
    m.preferredFrameRateRange = own;
    SGRProgressPlaybackChanged(200, 1);
    HARNESS_CHECK([m second] == 10 && CAFrameRateRangeIsEqualToRange(m.preferredFrameRateRange, own));
    [m setPreferredFramesPerSecond:24];
    HARNESS_CHECK([m second] == 10 && m.preferredFrameRateRange.preferred == 24);
    mini.slider.tracking = YES;
    SGRProgressRailChanged((UISlider *)mini.slider, YES);
    HARNESS_CHECK([m second] == 24);
    m.preferredFrameRateRange = own;
    mini.slider.tracking = NO;
    SGRProgressRailChanged((UISlider *)mini.slider, NO);
    HARNESS_CHECK([m second] == 10);
    SGRProgressPlaybackChanged(60, 1);
    HARNESS_CHECK([m second] == 20);
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    surface.activationState = UISceneActivationStateBackground;
    [center postNotificationName:UISceneDidEnterBackgroundNotification object:surface];
    HARNESS_CHECK([m second] == 0);
    surface.activationState = UISceneActivationStateForegroundActive;
    [center postNotificationName:UISceneDidActivateNotification object:surface];
    HARNESS_CHECK([m second] == 20);
    [center postNotificationName:UIApplicationWillResignActiveNotification object:nil];
    position = 56;
    HARNESS_CHECK(!m.isPaused && [m second] == 0 && mini.slider.value == 11);
    [center postNotificationName:UIApplicationDidEnterBackgroundNotification object:nil];
    TrackerLink *cold = [TrackerLink displayLinkWithTarget:mini selector:@selector(displayLinkFired:)];
    HARNESS_CHECK([cold second] == 0);
    cold.paused = YES;
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    HARNESS_CHECK(mini.slider.value == 56 && [m second] == 20 && cold.isPaused && [cold second] == 0);
    [cold invalidate];
    settled(surface.bounds);
    position = 97;
    HARNESS_CHECK(!m.isPaused && [m second] == 0 && mini.slider.value == 56);
    NSUInteger before = mini.fires;
    bar.hidden = YES;
    settled(CGRectNull);
    HARNESS_CHECK([m second] == 0 && mini.fires == before && mini.slider.value == 56);
    bar.hidden = NO;
    SGRProgressVisibilityChanged();
    HARNESS_CHECK(mini.fires == before + 1 && mini.slider.value == 97);
    HARNESS_CHECK([m second] == 20);
    settled(surface.bounds);
    m.paused = YES;
    before = mini.fires;
    position = 99;
    settled(CGRectNull);
    HARNESS_CHECK(m.isPaused && [m second] == 0 && mini.fires == before);
    m.paused = NO;
    SGRProgressVisibilityChanged();
    HARNESS_CHECK(mini.slider.value == 99 && mini.fires == before + 1);
    HARNESS_CHECK([m second] == 20);
    TrackerNode *slot = [TrackerNode new];
    slot.superview = bar;
    slot.accessibilityIdentifier = @"now-playing-bar-duration";
    mini.slider.superview = slot;
    interactive = NO;
    [center postNotificationName:SGPlayerTransitionNotification object:nil];
    slot.hidden = YES;
    sgr_hiddenBarProgress = (UIView *)slot;
    SGRProgressVisibilityChanged();
    position = 100;
    HARNESS_CHECK([m second] == 0 && mini.slider.value == 99);
    slot.hidden = NO;
    sgr_hiddenBarProgress = nil;
    SGRProgressVisibilityChanged();
    HARNESS_CHECK(mini.slider.value == 100 && [m second] == 20);
    [center postNotificationName:SGPlayerTransitionEndedNotification object:nil];
    interactive = YES;
    mini.slider.superview = bar;

    NowPlaying_ElementsImpl_TestWeakWrapper *times = [NowPlaying_ElementsImpl_TestWeakWrapper new];
    times.label = [TrackerLabel new];
    times.label.accessibilityIdentifier = @"now-playing-time-take-label-internal";
    times.remaining = [TrackerLabel new];
    times.remaining.accessibilityIdentifier = @"now-playing-time-remaning-label-internal";
    times.label.bounds = CGRectZero;
    TrackerLink *t = [TrackerLink displayLinkWithTarget:times selector:@selector(displayLinkFired:)];
    HARNESS_CHECK([t second] == 1 && [t second] == 0);
    position = 101;
    times.label.superview = surface;
    dispatch_block_t mounted = objc_getAssociatedObject(times.label, &kNotice);
    HARNESS_CHECK(mounted != nil);
    mounted();
    HARNESS_CHECK([t second] == 0);
    times.label.bounds = CGRectMake(20, 100, 80, 20);
    mounted();
    HARNESS_CHECK([times.label.text isEqual:@"101"] && [t second] == 20);
    SGRProgressPlaybackChanged(0, 0);
    playback = [TrackerPlayback new];
    playback.duration = 300;
    playback.playbackSpeed = 1;
    SGRProgressVisibilityChanged();
    HARNESS_CHECK([t second] == 20);
    times.slider = railIn(surface);
    [times displayLinkFired:t];
    HARNESS_CHECK([t second] == 5);
    SGRProgressPlaybackChanged(300, 2);
    HARNESS_CHECK([t second] == 10);
    SGRProgressPlaybackChanged(150, 0.5);
    HARNESS_CHECK([t second] == 5 && t.preferredFrameRateRange.preferred == 20);
    SGRProgressPlaybackChanged(90, 0.5);
    HARNESS_CHECK([t second] == 10 && t.preferredFrameRateRange.preferred == 20);
    SGRProgressRailChanged((UISlider *)times.slider, YES);
    HARNESS_CHECK([t second] == 20);
    SGRProgressRailChanged((UISlider *)times.slider, NO);
    HARNESS_CHECK([t second] == 10);
    SGRProgressPlaybackChanged(60, 1);
    t.preferredFrameRateRange = CAFrameRateRangeDefault;
    HARNESS_CHECK([t second] == 20 && CAFrameRateRangeIsEqualToRange(t.preferredFrameRateRange, CAFrameRateRangeDefault));
    [t setPreferredFramesPerSecond:20];
    playback = nil;
    surface.accessibilityIdentifier = @"SPTNowPlayingViewContainerViewController";
    settled(surface.bounds);
    times.slider.superview = slot;
    slot.hidden = YES;
    sgr_hiddenBarProgress = (UIView *)slot;
    // A held property animator has written the overlay's final model alpha. Neither the
    // held frames nor the reversal write another alpha; only the coordinator knows it ended.
    [NSNotificationCenter.defaultCenter postNotificationName:SGPlayerTransitionNotification object:nil];
    surface.alpha = 0;
    SGRProgressVisibilityChanged();
    [t addToRunLoop:NSRunLoop.mainRunLoop forMode:NSDefaultRunLoopMode];
    position = 102;
    HARNESS_CHECK([t trackingSecond] == 20 && times.slider.value == 102 && [times.label.text isEqual:@"102"] && [times.remaining.text isEqual:@"102"]);
    position = 103;
    HARNESS_CHECK([t trackingSecond] == 20 && times.slider.value == 103 && [times.label.text isEqual:@"103"] && [times.remaining.text isEqual:@"103"]);
    [t removeFromRunLoop:NSRunLoop.mainRunLoop forMode:NSDefaultRunLoopMode];
    HARNESS_CHECK([t trackingSecond] == 0);
    times.slider.superview = nil;
    times.slider = nil;
    sgr_hiddenBarProgress = nil;
    surface.alpha = 1;
    [NSNotificationCenter.defaultCenter postNotificationName:SGPlayerTransitionEndedNotification object:nil];
    lyrics = YES;
    times.label.alpha = 0;
    SGRProgressVisibilityChanged();
    HARNESS_CHECK([t second] == 20);
    SGRProgressControlsFaded(YES);
    HARNESS_CHECK([t second] == 0);
    [NSNotificationCenter.defaultCenter postNotificationName:SGPlayerTransitionNotification object:nil];
    HARNESS_CHECK([t second] == 20);
    [NSNotificationCenter.defaultCenter postNotificationName:SGPlayerTransitionEndedNotification object:nil];
    HARNESS_CHECK([t second] == 0);
    twoColumns = YES;
    SGRProgressVisibilityChanged();
    HARNESS_CHECK([t second] == 20);
    twoColumns = NO;
    SGRProgressVisibilityChanged();
    position = 131;
    SGRProgressControlsFaded(NO);
    HARNESS_CHECK([times.label.text isEqual:@"131"] && times.label.alpha == 0);
    times.label.alpha = 1;

    NowPlaying_ElementsImpl_TestWeakWrapper *unknown = [NowPlaying_ElementsImpl_TestWeakWrapper new];
    TrackerLink *empty = [TrackerLink displayLinkWithTarget:unknown selector:@selector(displayLinkFired:)];
    settled(surface.bounds);
    HARNESS_CHECK([empty second] == 20);
    TrackerNode *sticky = [TrackerNode new];
    sticky.accessibilityIdentifier = @"now-playing-sticky-header";
    times.label.superview = sticky; // no window
    mounted();
    HARNESS_CHECK([t second] == 0);
    invalidateOnWorker(t);
    HARNESS_CHECK(t.isPaused && objc_getAssociatedObject(times.label, &kNotice) != nil);
    __block BOOL drained = NO;
    dispatch_async(dispatch_get_main_queue(), ^{ drained = YES; });
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:45];
    while (!drained && deadline.timeIntervalSinceNow > 0)
        [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:deadline];
    HARNESS_CHECK(drained && !objc_getAssociatedObject(times.label, &kNotice));
    [m invalidate]; [empty invalidate];
    HARNESS_CHECK(m.isPaused && t.isPaused && empty.isPaused);
    checkBindingAndRange(bar);
    checkLyricsOwnerForClass(TrackerLink.class);
    checkStyledScrub();
    puts("progress: native/redesigned shared lyrics clock hold (main + off-main), covered mini 20/0/20 Hz, detached/mounted times 0/20 Hz, unknown 20 Hz; first reveal and requested pause passed");
    return 0;
} @catch (NSException *e) { HARNESS_FAIL(@"%@", e); } } }
