#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "Shared/Sing/Sing.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Redesigned/Kit/SGRGlass.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "SGRSingButton.h"
#import "Core/SGPowerMode.h"

static const CGFloat kGlyph = 17, kRingWidth = 2.5, kRingInset = 1.5;
// The pill the mic grows into under a finger, standing on the mic's bottom edge: the whole range of the level, so the
// fill's top moves as far as the finger does.
static const CGFloat kPillHeight = 176;   // pt
// The fill's near white, as Apple Music's: the glyph turns dark where it covers it.
static const CGFloat kFillWhite = 0.94;
static const float kLevelStep = 0.05f;
static char kGlassKey;
// A tap that turns Sing on turns the ring at least this long, so a start the engine makes at once still reads as one.
static const NSTimeInterval kActivationSpin = 0.45;
static const float kVocalsOnly = 2, kVocalsGone = 0, kAsSung = 1;
// Where a tap turning Sing on takes the vocals from as sung: down to a guide under the voice.
static const float kTurnOnLevel = 0.15f;
// A level this close to either end shows that end's mode.
static const float kModeEdge = 0.01f;

#pragma mark - the Sing glyph

// Apple Music Sing's mark, drawn: SF Symbols has the mic but not the mic with its sparkles. Made in a square of side
// 1 scaled onto the glyph's square, a template the button tints. The mic is laid out upright about its collar and
// turned toward the top trailing corner; the sparkles stand clear of it in the corner across.
typedef NS_ENUM(NSInteger, SGRSingGlyph) {
    SGRSingGlyphIdle,          // off: the mic's head open, the sparkles solid
    SGRSingGlyphGuide,         // on, the vocals turned down: all of it solid
    SGRSingGlyphVocalsOnly,    // on, the vocals alone: the sparkles grown
    SGRSingGlyphVocalsGone,    // on, the vocals gone: the sparkles faint
};
// The glyph's square, of the circle's side, rounded to an even number of points so it sits on whole points: 24pt in
// the 44pt circle, 20pt in a 38pt one.
static const CGFloat kGlyphShare = 0.545;
static const CGFloat kMicTilt = M_PI_4;                  // clockwise from upright
static const CGPoint kMicCollar = {0.63, 0.525};         // where the upright mic's origin lands
static const CGFloat kHeadRadius = 0.19, kHeadY = -0.2;  // the head, above the collar
static const CGFloat kHeadRim = 0.075;                   // the open head's ring, a semibold symbol's line at 24pt
static const CGRect kCollar = {{-0.15, 0.03}, {0.30, 0.07}};
static const CGFloat kCollarRadius = 0.025;
// The handle tapers from under the collar to a round end.
static const CGFloat kHandleTop = 0.14, kHandleTopHalf = 0.11, kHandleEnd = 0.47, kHandleEndHalf = 0.065;
typedef struct { CGFloat x, y, radius; } SGRSparkle;
static const SGRSparkle kSparkles[] = {{0.26, 0.28, 0.17}, {0.53, 0.135, 0.095}, {0.10, 0.58, 0.07}};
static const CGFloat kSparklePinch = 0.22;               // how far in a sparkle's sides bow, of its radius
static const CGFloat kVocalsOnlyGrowth = 1.3;            // as far as they grow and stay clear of each other and the mic
static const CGFloat kVocalsGoneSparkles = 0.35;         // the faint sparkles' alpha

static SGRSingGlyph singGlyphForLevel(float level) {
    if (level <= kVocalsGone + kModeEdge) return SGRSingGlyphVocalsGone;
    if (level >= kVocalsOnly - kModeEdge) return SGRSingGlyphVocalsOnly;
    return SGRSingGlyphGuide;
}

static CGFloat singGlyphSide(CGSize bounds) {
    return 2 * round(kGlyphShare * MIN(bounds.width, bounds.height) / 2);
}

// Four points joined by sides bowed in toward the middle.
static UIBezierPath *sparklePath(SGRSparkle sparkle, CGFloat growth) {
    CGFloat r = sparkle.radius * growth, k = r * kSparklePinch, x = sparkle.x, y = sparkle.y;
    UIBezierPath *path = [UIBezierPath bezierPath];
    [path moveToPoint:CGPointMake(x, y - r)];
    [path addQuadCurveToPoint:CGPointMake(x + r, y) controlPoint:CGPointMake(x + k, y - k)];
    [path addQuadCurveToPoint:CGPointMake(x, y + r) controlPoint:CGPointMake(x + k, y + k)];
    [path addQuadCurveToPoint:CGPointMake(x - r, y) controlPoint:CGPointMake(x - k, y + k)];
    [path addQuadCurveToPoint:CGPointMake(x, y - r) controlPoint:CGPointMake(x - k, y - k)];
    [path closePath];
    return path;
}

static UIImage *singGlyphImage(SGRSingGlyph glyph, CGFloat side, UITraitCollection *traits) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat formatForTraitCollection:traits];
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side, side) format:format];
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGContextRef cg = context.CGContext;
        CGContextScaleCTM(cg, side, side);
        CGContextSaveGState(cg);
        CGContextTranslateCTM(cg, kMicCollar.x, kMicCollar.y);
        CGContextRotateCTM(cg, kMicTilt);
        [UIColor.blackColor set];
        if (glyph == SGRSingGlyphIdle) {
            // The ring inside the solid head's edge, so off and on keep one outline.
            UIBezierPath *rim = [UIBezierPath bezierPathWithArcCenter:CGPointMake(0, kHeadY) radius:kHeadRadius - kHeadRim / 2
                                                           startAngle:0 endAngle:2 * M_PI clockwise:YES];
            rim.lineWidth = kHeadRim;
            [rim stroke];
        } else {
            [[UIBezierPath bezierPathWithArcCenter:CGPointMake(0, kHeadY) radius:kHeadRadius startAngle:0 endAngle:2 * M_PI clockwise:YES] fill];
        }
        [[UIBezierPath bezierPathWithRoundedRect:kCollar cornerRadius:kCollarRadius] fill];
        UIBezierPath *handle = [UIBezierPath bezierPath];
        [handle moveToPoint:CGPointMake(-kHandleTopHalf, kHandleTop)];
        [handle addLineToPoint:CGPointMake(kHandleTopHalf, kHandleTop)];
        [handle addLineToPoint:CGPointMake(kHandleEndHalf, kHandleEnd)];
        [handle addArcWithCenter:CGPointMake(0, kHandleEnd) radius:kHandleEndHalf startAngle:0 endAngle:M_PI clockwise:YES];
        [handle closePath];
        [handle fill];
        CGContextRestoreGState(cg);
        [[UIColor colorWithWhite:0 alpha:glyph == SGRSingGlyphVocalsGone ? kVocalsGoneSparkles : 1] setFill];
        CGFloat growth = glyph == SGRSingGlyphVocalsOnly ? kVocalsOnlyGrowth : 1;
        for (size_t i = 0; i < sizeof kSparkles / sizeof kSparkles[0]; i++) [sparklePath(kSparkles[i], growth) fill];
    }];
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

static BOOL sg_singInactive;
static NSHashTable<SGRSingButton *> *sg_singButtons;
static NSHashTable *sg_singBackgroundedScenes;

static id singWindowScene(UIWindow *window) {
    return [window respondsToSelector:@selector(windowScene)] ? window.windowScene : nil;
}

static BOOL singViewIsActive(UIView *view) {
    UIApplication *app = UIApplication.sharedApplication;
    if (sg_singInactive || (app && app.applicationState != UIApplicationStateActive)) return NO;
    id scene = singWindowScene(view.window);
    if (!scene) return YES;
    if ([sg_singBackgroundedScenes containsObject:scene]) return NO;
    return !([scene respondsToSelector:@selector(activationState)] &&
             [(UIWindowScene *)scene activationState] == UISceneActivationStateBackground);
}

@interface SGRSingButton () <UIGestureRecognizerDelegate>
@end

@implementation SGRSingButton {
    UIButton *_button;   // holds no glass, so its alpha is free to fade
    CAShapeLayer *_ring;
    BOOL _ringShown;
    BOOL _turning;
    BOOL _paused;
    NSString *_symbol;   // a status symbol in the Sing glyph's place; nil for the Sing glyph
    SGRSingGlyph _sing;
    NSString *_glyphKey; // what the button shows, so it is drawn again only on a change
    UIColor *_tint;      // the glyph's color for what Sing is doing
    NSTimer *_activation;   // the tap's turn of the ring, while it holds
    UIPanGestureRecognizer *_swipe;
    CGFloat _swipeFrom;  // where the swipe's finger came down, in the mic
    float _swipeLevel;   // the level as the swipe began
    UIView *_track;      // the pill's shape over its glass, clipping the fill
    UIView *_fill;
    BOOL _expanded;      // grown into the pill
    UISelectionFeedbackGenerator *_feedback;
    float _shownLevel;
}

static void ensureSingActivityObserver(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        sg_singBackgroundedScenes = [NSHashTable weakObjectsHashTable];
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        for (NSString *name in @[UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification, UIApplicationDidBecomeActiveNotification]) {
            [center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
                BOOL active = [note.name isEqualToString:UIApplicationDidBecomeActiveNotification];
                dispatch_block_t apply = ^{
                    sg_singInactive = !active;
                    for (SGRSingButton *button in [sg_singButtons allObjects]) {
                        if (active) [button resumeActivity];
                        else [button pauseActivity];
                    }
                };
                if (NSThread.isMainThread) apply();
                else dispatch_async(dispatch_get_main_queue(), apply);
            }];
        }
        for (NSString *name in @[UISceneDidEnterBackgroundNotification, UISceneWillEnterForegroundNotification, UISceneDidActivateNotification]) {
            [center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
                id scene = note.object;
                if (!scene) return;
                BOOL backgrounded = [note.name isEqualToString:UISceneDidEnterBackgroundNotification];
                dispatch_block_t apply = ^{
                    if (backgrounded) [sg_singBackgroundedScenes addObject:scene];
                    else [sg_singBackgroundedScenes removeObject:scene];
                    for (SGRSingButton *button in [sg_singButtons allObjects]) {
                        if (singWindowScene(button.window) != scene) continue;
                        if (backgrounded) [button pauseActivity];
                        else [button resumeActivity];
                    }
                };
                if (NSThread.isMainThread) apply();
                else dispatch_async(dispatch_get_main_queue(), apply);
            }];
        }
    });
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    ensureSingActivityObserver();
    if (!sg_singButtons) sg_singButtons = [NSHashTable weakObjectsHashTable];
    [sg_singButtons addObject:self];
    // The pill's fill, over the Kit's glass (layoutSubviews) and under the glyph; none of it shows while the mic is a
    // circle.
    _track = [UIView new];
    _track.userInteractionEnabled = NO;
    _track.clipsToBounds = YES;
    _track.layer.cornerCurve = kCACornerCurveContinuous;
    _track.alpha = 0;
    _fill = [UIView new];
    _fill.backgroundColor = [UIColor colorWithWhite:kFillWhite alpha:1];
    [_track addSubview:_fill];
    [self addSubview:_track];
    // The Kit's glass behind a plain button, the same material as the pronunciation and translation button across
    // from it, so the glass can be faded by its effect when the controls go.
    UIButtonConfiguration *config = [UIButtonConfiguration plainButtonConfiguration];
    config.preferredSymbolConfigurationForImage = [UIImageSymbolConfiguration configurationWithPointSize:kGlyph weight:UIImageSymbolWeightSemibold];
    _button = [UIButton buttonWithConfiguration:config primaryAction:nil];
    _button.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    _tint = UIColor.whiteColor;
    _button.tintColor = _tint;
    _button.isAccessibilityElement = NO;
    [_button addTarget:self action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
    // Begins as soon as the finger moves up or down from the mic, with no hold first; once it has, the button's
    // touch is cancelled, so a swipe is never a tap.
    _swipe = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(swiped:)];
    _swipe.maximumNumberOfTouches = 1;
    _swipe.delegate = self;
    [_button addGestureRecognizer:_swipe];
    _feedback = [UISelectionFeedbackGenerator new];
    [self addSubview:_button];
    _shownLevel = SGSingLevel();

    // VoiceOver has the mic itself as one adjustable button: the pill shows only under a finger.
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = SGL(@"settings.karaoke.title", @"Karaoke");
    self.accessibilityHint = SGL(@"settings.sing.button.hint", @"Turns the vocals down");
    self.accessibilityTraits = UIAccessibilityTraitButton | UIAccessibilityTraitAdjustable;

    _ring = [CAShapeLayer layer];
    _ring.fillColor = UIColor.clearColor.CGColor;
    _ring.strokeColor = UIColor.whiteColor.CGColor;
    _ring.lineWidth = kRingWidth;
    _ring.lineCap = kCALineCapRound;
    _ring.opacity = 0;
    [self.layer addSublayer:_ring];

    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(refresh) name:SGSingChangedNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(refresh) name:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(refresh) name:SGOptimizedModeDidChange object:nil];
    // The level lives in the defaults: the Sing page and its card move it too.
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(defaultsChanged) name:NSUserDefaultsDidChangeNotification object:nil];
    [self refresh];
    return self;
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [_activation invalidate];
}

// The mic's circle, or the pill standing on the circle's bottom edge.
- (CGRect)pillFrame {
    CGRect bounds = self.bounds;
    CGFloat side = MIN(bounds.size.width, bounds.size.height), height = _expanded ? kPillHeight : side;
    return CGRectMake(CGRectGetMidX(bounds) - side / 2, CGRectGetMidY(bounds) + side / 2 - height, side, height);
}

- (void)updateGlass {
    CGRect pill = [self pillFrame];
    UIView *shape = SGRGlassCapsuleInside(self, &kGlassKey, pill.size, NO);
    // The Kit centers its shape in the mic; the pill grows up from the mic's bottom edge instead.
    shape.center = CGPointMake(CGRectGetMidX(pill), CGRectGetMidY(pill));
    SGRGlassBacks(shape, _button);
    SGRShowGlass(shape, !_tucked);
}

// The fill rises from the pill's bottom as far as the level goes, the whole pill being the vocals alone.
- (void)placeTrack {
    CGRect pill = [self pillFrame];
    _track.frame = pill;
    _track.layer.cornerRadius = pill.size.width / 2;
    CGFloat filled = pill.size.height * SGSingLevel() / kVocalsOnly;
    _fill.frame = CGRectMake(0, pill.size.height - filled, pill.size.width, filled);
}

// Dark where the pill's fill covers the glyph, else the color of what Sing is doing.
- (void)tintGlyph {
    CGRect pill = [self pillFrame];
    BOOL covered = _expanded && pill.size.height * SGSingLevel() / kVocalsOnly > pill.size.width / 2;
    UIColor *color = covered ? UIColor.blackColor : _tint;
    if (![color isEqual:_button.tintColor]) _button.tintColor = color;
}

- (void)refreshGlass {
    if (_tucked) return;
    SGRRefreshGlass(objc_getAssociatedObject(self, &kGlassKey));
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect bounds = self.bounds;
    _button.frame = bounds;
    [self updateGlass];
    [self placeTrack];
    _ring.frame = bounds;
    // Starting at the top and running clockwise, as a download ring does.
    CGFloat radius = MIN(bounds.size.width, bounds.size.height) / 2 - kRingInset - kRingWidth / 2;
    _ring.path = [UIBezierPath bezierPathWithArcCenter:CGPointMake(CGRectGetMidX(bounds), CGRectGetMidY(bounds)) radius:radius
                                            startAngle:-M_PI_2 endAngle:3 * M_PI_2 clockwise:YES].CGPath;
    // The Sing glyph is drawn for the circle's size, which the first layout gives.
    [self showSymbol:_symbol sing:_sing animated:NO];
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (self.window && singViewIsActive(self)) [self refreshAnimated:NO];
    else [self pauseActivity];
}

static void removeAnimations(CALayer *layer) {
    [layer removeAllAnimations];
    for (CALayer *sublayer in layer.sublayers) removeAnimations(sublayer);
}

// Unseen, nothing moves: the start's turn is over, the finger's swipe ends, what was animating is where it was going,
// the pill back in the mic.
- (void)pauseActivity {
    _paused = YES;
    [self stopActivation];
    [self endSwipe:NO];
    [_ring removeAllAnimations];
    removeAnimations(_button.layer);
    removeAnimations(_track.layer);
    removeAnimations([objc_getAssociatedObject(self, &kGlassKey) layer]);
}

- (void)resumeActivity {
    if (!singViewIsActive(self)) return;
    [self refreshAnimated:NO];
}

- (void)installTurn {
    if ([_ring animationForKey:@"turn"]) return;
    CABasicAnimation *turn = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    turn.fromValue = @0;
    turn.toValue = @(2 * M_PI);
    turn.duration = 1;
    turn.repeatCount = HUGE_VALF;
    turn.removedOnCompletion = NO;
    [_ring addAnimation:turn forKey:@"turn"];
}

// Goes with the host's controls, in the host's animation: the glass dematerializes, the glyph and the ring
// fade, and a pill under a finger goes back into the mic with them.
- (void)setTucked:(BOOL)tucked {
    // Before the glass is tucked, so the pill's glass shrinks back shown and dematerializes as the mic's.
    if (tucked) [self endSwipe:NO];
    _tucked = tucked;
    if (tucked) {
        if (_activation) {
            [self stopActivation];
            [self refreshAnimated:NO];
        }
        [_ring removeAnimationForKey:@"turn"];
        removeAnimations(_button.layer);
    }
    [self updateGlass];
    _button.alpha = tucked ? 0 : 1;
    [self showRingAnimated:singViewIsActive(self)];
    self.userInteractionEnabled = !tucked;
}

#pragma mark - what Sing is doing

- (void)refresh {
    [self refreshAnimated:!_paused];
}

- (void)refreshAnimated:(BOOL)animated {
    if (!singViewIsActive(self)) {
        [self pauseActivity];
        return;
    }
    BOOL animate = animated && !_paused && self.window != nil;
    _paused = NO;
    SGSingState state = SGSingCurrentState();
    // The tap's turn of the ring holds over a start that is quick or still preparing; anything else ends it.
    BOOL starting = state == SGSingStatePreparing || state == SGSingStateBuffering || state == SGSingStateWaiting || state == SGSingStateSinging;
    if (_activation && !starting) [self stopActivation];
    if (_activation) state = SGSingStatePreparing;
    NSString *symbol = nil;
    SGRSingGlyph sing = singGlyphForLevel(SGSingLevel());
    UIColor *tint = UIColor.whiteColor;
    CGFloat alpha = 1;
    double progress = -1;   // a ring at a fraction; 2 for a turning one, -1 for none
    switch (state) {
        case SGSingStateUnavailable: symbol = @"mic.slash"; alpha = 0.5; break;
        case SGSingStateNoModel: sing = SGRSingGlyphIdle; alpha = 0.7; break;
        case SGSingStateDownloading:
            // Offline, the ring stays where the download stopped and the glyph says why, dimmed like the other
            // states that wait.
            if (SGSingModelWaitingForNetwork()) {
                symbol = @"wifi.slash";
                alpha = 0.7;
            } else {
                symbol = @"arrow.down";
            }
            progress = SGSingModelProgress();
            break;
        case SGSingStateOff: sing = SGRSingGlyphIdle; break;
        // Each a wait on work under way, so each the same turning ring around the mark.
        case SGSingStatePreparing:
        case SGSingStateBuffering:
        case SGSingStateBehind: progress = 2; break;
        case SGSingStateWaiting: alpha = 0.7; break;
        case SGSingStateSinging: tint = SGRAccentColor() ?: UIColor.systemGreenColor; break;
        case SGSingStateHot: symbol = @"thermometer.high"; tint = UIColor.systemOrangeColor; break;
        case SGSingStateFailed: symbol = @"exclamationmark.triangle.fill"; tint = UIColor.systemYellowColor; break;
    }
    [self showSymbol:symbol sing:sing animated:animate];
    UIColor *color = [tint colorWithAlphaComponent:alpha];
    if (![color isEqual:_tint]) {
        _tint = color;
        if (animate) SGRAnimate(SGRMotionFade, ^{ [self tintGlyph]; }, nil);
        else [self tintGlyph];
    }

    // A turning ring under Reduce Motion is a quarter of one standing still: repetitive motion is what it asks
    // to be left out.
    _ringShown = progress >= 0;
    BOOL turns = progress > 1 && !SGRReduceMotion();
    _turning = turns;
    if (progress > 1) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        _ring.strokeEnd = 0.25;
        [CATransaction commit];
    } else if (progress >= 0) {
        [CATransaction begin];
        if (!animate) [CATransaction setDisableActions:YES];
        _ring.strokeEnd = progress;
        [CATransaction commit];
    }
    // A ring going because Sing started keeps turning as it fades; turned off, it stops at once.
    if (turns && !_tucked && self.window) {
        [self installTurn];
    } else if (!animate || (!turns && progress >= 0) || _tucked || !self.window || !SGSingOn()) {
        [_ring removeAnimationForKey:@"turn"];
    }
    [self showRingAnimated:animate];
}

// The ring fades rather than popping in and out; a turning one keeps turning until it is gone, and turns again when it
// comes back. The pill hides it while it stands over the mic.
- (void)showRingAnimated:(BOOL)animated {
    float opacity = _ringShown && !_tucked && !_expanded ? 1 : 0;
    if (opacity == 1 && _turning && self.window && singViewIsActive(self)) [self installTurn];
    if (_ring.opacity == opacity) {
        if (opacity == 0) [_ring removeAnimationForKey:@"turn"];
        return;
    }
    [CATransaction begin];
    if (!animated || !singViewIsActive(self)) {
        [CATransaction setDisableActions:YES];
        [_ring removeAnimationForKey:@"opacity"];
    } else {
        [CATransaction setAnimationDuration:SGRCrossfade];
    }
    [CATransaction setCompletionBlock:^{
        if (self->_ring.opacity == 0) [self->_ring removeAnimationForKey:@"turn"];
    }];
    _ring.opacity = opacity;
    [CATransaction commit];
}

// One status symbol replaces another in place, as the Kit's download glyph does (none under Reduce Motion); the Sing
// glyph's modes and anything to or from it crossfade, a fade being kept under Reduce Motion. Drawn only on a change:
// the download's progress refreshes many times a second.
- (void)showSymbol:(NSString *)symbol sing:(SGRSingGlyph)sing animated:(BOOL)animate {
    CGFloat side = singGlyphSide(self.bounds.size), scale = self.traitCollection.displayScale;
    NSString *key = symbol ?: [NSString stringWithFormat:@"sing %ld %g@%g", (long)sing, side, scale];
    BOOL symbolToSymbol = symbol && _symbol;
    _symbol = symbol;
    _sing = sing;
    if ([key isEqualToString:_glyphKey]) return;
    _glyphKey = key;
    UIButtonConfiguration *config = _button.configuration;
    BOOL replaces = NO;
    if (@available(iOS 26.0, *)) {
        replaces = animate && symbolToSymbol && !SGRReduceMotion();
        config.symbolContentTransition = replaces
            ? [UISymbolContentTransition transitionWithContentTransition:[NSSymbolReplaceContentTransition replaceDownUpTransition]] : nil;
    }
    config.image = symbol ? [UIImage systemImageNamed:symbol] : side > 0 && scale > 0 ? singGlyphImage(sing, side, self.traitCollection) : nil;
    if (!animate || replaces) {
        _button.configuration = config;
        return;
    }
    [UIView transitionWithView:_button duration:SGRCrossfade
                       options:UIViewAnimationOptionTransitionCrossDissolve | UIViewAnimationOptionAllowUserInteraction
                    animations:^{ self->_button.configuration = config; } completion:nil];
}

#pragma mark - turning on

static BOOL isAsSung(float level) {
    return fabsf(level - kAsSung) < kLevelStep / 2;
}

// On, never at as sung, where Sing would rest and play the song as it is under the lit mic.
static void turnSingOn(void) {
    if (isAsSung(SGSingLevel())) SGSetSingLevel(kTurnOnLevel);
    SGSetSingOn(YES);
}

// The ring turns at once for a tap that starts Sing, and goes on turning if the engine is still preparing when the
// time is up; turning Sing off, going unseen or tucked ends it early.
- (void)turnOn {
    [self stopActivation];
    if (self.window && !_tucked && singViewIsActive(self)) {
        __weak SGRSingButton *weakSelf = self;
        _activation = [NSTimer timerWithTimeInterval:kActivationSpin repeats:NO block:^(NSTimer *timer) { [weakSelf activationSpun]; }];
        [NSRunLoop.mainRunLoop addTimer:_activation forMode:NSRunLoopCommonModes];
    }
    turnSingOn();
}

- (void)activationSpun {
    _activation = nil;
    [self refresh];
}

- (void)stopActivation {
    [_activation invalidate];
    _activation = nil;
}

#pragma mark - the level

// A level on the slider's steps, never as sung: one that would land there goes on by `past` (signed) instead.
static float singingLevel(float level, float past) {
    level = fmaxf(kVocalsGone, fminf(roundf(level / kLevelStep) * kLevelStep, kVocalsOnly));
    return isAsSung(level) ? kAsSung + past : level;
}

- (void)defaultsChanged {
    if (NSThread.isMainThread) [self levelChanged];
    else dispatch_async(dispatch_get_main_queue(), ^{ [self levelChanged]; });
}

// The level moved, here or anywhere else (the Sing page, VoiceOver): the glyph shows its mode and the pill's fill
// follows. Only on a real move: the defaults change for much else.
- (void)levelChanged {
    float level = SGSingLevel();
    if (level == _shownLevel) return;
    _shownLevel = level;
    if (SGSingOn()) [self refresh];
    [self placeTrack];
    [self tintGlyph];
}

#pragma mark - VoiceOver

- (NSString *)accessibilityValue {
    return [NSString stringWithFormat:@"%@. Vocals level: %@", SGSingStatusText(), SGSingLevelText(SGSingLevel())];
}

- (BOOL)accessibilityActivate {
    [self tapped];
    return YES;
}

// Two of the slider's steps at a time, so the whole range is twenty swipes.
- (void)accessibilityIncrement {
    [self stepLevel:1];
}

- (void)accessibilityDecrement {
    [self stepLevel:-1];
}

- (void)stepLevel:(int)direction {
    float step = direction * 2 * kLevelStep;
    SGSetSingLevel(singingLevel(SGSingLevel() + step, step));
    [self levelChanged];
}

#pragma mark - the tap

static void tell(NSString *message, NSString *action, void (^then)(void)) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:SGL(@"settings.karaoke.title", @"Karaoke") message:message preferredStyle:UIAlertControllerStyleAlert];
    SGPresentDark(alert);
    if (action) [alert addAction:[UIAlertAction actionWithTitle:action style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { then(); }]];
    [alert addAction:[UIAlertAction actionWithTitle:action ? SGL(@"common.cancel", @"Cancel") : SGL(@"common.ok", @"OK") style:UIAlertActionStyleCancel handler:nil]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

- (void)tapped {
    if ([self toldWhatIsMissing]) return;
    if (!SGSingOn()) {
        [self turnOn];
        return;
    }
    SGSetSingOn(NO);
}

// What keeps Sing from running, said with what would let it: NO when nothing does.
- (BOOL)toldWhatIsMissing {
    switch (SGSingCurrentState()) {
        case SGSingStateUnavailable:
            tell(SGSingMissing(), nil, nil);
            return YES;
        case SGSingStateNoModel:
            tell([NSString stringWithFormat:SGL(@"settings.sing.button.nomodel_format", @"Karaoke turns the vocals down with a voice model that runs on this iPhone. Download it now (%@)? It is best over Wi-Fi.%@"),
                  SGSingModelSizeText(), SGSingModelError() ? [NSString stringWithFormat:SGL(@"settings.sing.button.lasterror_format", @"\n\nThe last try failed: %@"), SGSingModelError()] : @""],
                 SGL(@"settings.karaoke.model.action.download", @"Download"), ^{
                     SGSingDownloadModel();
                     // Downloaded for the mic, so the mic is on once it is in.
                     turnSingOn();
                 });
            return YES;
        case SGSingStateDownloading:
            tell(SGSingStatusDetail(), SGL(@"settings.sing.button.stop_download", @"Stop the download"), ^{ SGSingCancelModelDownload(); });
            return YES;
        case SGSingStateFailed:
            tell(SGSingStatusDetail(), SGL(@"settings.sing.button.turn_off", @"Turn Karaoke off"), ^{ SGSetSingOn(NO); });
            return YES;
        default:
            return NO;
    }
}

#pragma mark - the pill

// Vertical only: a sideways drag is left to the tap and the views around.
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)recognizer {
    if (recognizer != _swipe) return [super gestureRecognizerShouldBegin:recognizer];
    CGPoint speed = [_swipe velocityInView:self];
    return fabs(speed.y) > fabs(speed.x);
}

// A vertical swipe on the mic is the mic's: the lyrics' and the player's recognizers around it wait for it to fail.
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)recognizer shouldBeRequiredToFailByGestureRecognizer:(UIGestureRecognizer *)other {
    return recognizer == _swipe && other.view && other.view != _button && [_button isDescendantOfView:other.view];
}

// From where the finger came down, since a pan's translation leaves out the way it went before it began.
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)recognizer shouldReceiveTouch:(UITouch *)touch {
    if (recognizer == _swipe) _swipeFrom = [touch locationInView:self].y;
    return YES;
}

// Measured in the mic, which stays put while the pill grows out of it.
- (void)swiped:(UIPanGestureRecognizer *)swipe {
    switch (swipe.state) {
        case UIGestureRecognizerStateBegan:
            // Where Sing cannot run, the swipe says why as the tap does, and moves nothing.
            if ([self toldWhatIsMissing]) {
                [self endSwipe:NO];
                return;
            }
            _swipeLevel = SGSingLevel();
            [_feedback prepare];
            [self expand];
            [self follow:swipe];
            break;
        case UIGestureRecognizerStateChanged:
            [self follow:swipe];
            break;
        case UIGestureRecognizerStateEnded:
            // Where the finger was let go, which may be past its last move.
            [self follow:swipe];
            [self retract:singViewIsActive(self)];
            break;
        default:
            [self retract:singViewIsActive(self)];
    }
}

// The level the finger found, moved as far as the finger has moved since it came down: the pill's whole height is
// the whole range. A tick at either end and where it steps over as sung.
- (void)follow:(UIPanGestureRecognizer *)swipe {
    CGFloat moved = [swipe locationInView:self].y - _swipeFrom;
    float wanted = _swipeLevel - (float)(moved / kPillHeight) * (kVocalsOnly - kVocalsGone);
    float was = SGSingLevel(), level = singingLevel(wanted, wanted < kAsSung ? -kLevelStep : kLevelStep);
    if (level == was) return;
    if (level == kVocalsGone || level == kVocalsOnly || (level > kAsSung) != (was > kAsSung)) [_feedback selectionChanged];
    SGSetSingLevel(level);
    [self levelChanged];
}

// The mic grows up into the pill, its fill fading in; under Reduce Motion it is the pill at once, the fill still fading.
- (void)expand {
    if (_expanded) return;
    _expanded = YES;
    SGRAnimate(SGRMotionLayout, ^{
        [self updateGlass];
        [self placeTrack];
    }, nil);
    SGRAnimate(SGRMotionRespond, ^{ self->_track.alpha = 1; }, nil);
    [self tintGlyph];
    [self showRingAnimated:singViewIsActive(self)];
}

// The pill goes back into the mic: in the motion's spring, or in whatever animation the caller has open.
- (void)retract:(BOOL)animated {
    if (!_expanded) return;
    _expanded = NO;
    void (^back)(void) = ^{
        [self updateGlass];
        [self placeTrack];
    };
    void (^fade)(void) = ^{ self->_track.alpha = 0; };
    if (animated) {
        SGRAnimate(SGRMotionLayout, back, nil);
        SGRAnimate(SGRMotionExit, fade, nil);
    } else {
        back();
        fade();
    }
    [self tintGlyph];
    [self showRingAnimated:animated];
}

// The pill back in the mic and the finger's swipe over, whatever the finger does next.
- (void)endSwipe:(BOOL)animated {
    [self retract:animated];
    if (_swipe.state == UIGestureRecognizerStateBegan || _swipe.state == UIGestureRecognizerStateChanged) {
        _swipe.enabled = NO;
        _swipe.enabled = YES;
    }
}

@end
