#import "Core/SGCore.h"
#import <objc/message.h>
#include <stdatomic.h>
#import "SGRField.h"
#if SG_CLOVER
#import "Redesigned/ShaderPort/SGRShaderPlayer.h"
#endif
#import "SGRMotionBudget.h"
#import "SGRFlow.h"
#import "SGRFluid.h"
#import "SGRBridges.h"
#import "Shared/Player/PlayerEvents.h"
#import "Shared/TrackColors/TrackInk.h"
#import "SGRPalette.h"
#import "SGRBarTitle.h"
#import "SGRAccent.h"
#import "SGRTokens.h"
#import "Redesigned/Theme/SGRTheme.h"

NSNotificationName const SGRFieldColorDidChangeNotification = @"spotifyglass.redesign.fieldColorDidChange";
NSNotificationName const SGRFieldPaletteDidChangeNotification = @"spotifyglass.redesign.fieldPaletteDidChange";

static const UIEdgeInsets kPageBleed = {600, 0, 600, 0};

@interface SGRTrackInk : NSObject
@property (nonatomic, weak) UIView *cell, *bars;
@property (nonatomic, weak) UILabel *title;
@property (nonatomic, copy) NSArray<CALayer *> *signal;
@property (nonatomic, copy) NSArray<CALayer *> *painted;
@property (nonatomic, strong) UIColor *color, *applied;
@property (nonatomic, strong) id filter;
@end

static char kTrackInk;
@implementation SGRTrackInk
- (void)clearLayers {
    for (CALayer *layer in _painted) {
        NSMutableArray *filters = [layer.filters mutableCopy];
        [filters removeObject:_filter];
        layer.filters = filters.count ? filters : nil;
    }
    _painted = nil;
    _applied = nil;
}
- (void)clear {
    SGSetPlayingInk(_title, nil);
    [self clearLayers];
}
- (void)detach {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [self clear];
    for (NSString *key in @[@"textColor", @"attributedText", @"text"])
        [_title removeObserver:self forKeyPath:key];
    for (CALayer *layer in _signal)
        for (NSString *key in @[@"hidden", @"opacity", @"bounds"]) [layer removeObserver:self forKeyPath:key];
    _title = nil;
    _signal = nil;
}
- (void)dealloc {
    [self detach];
}
- (void)paint {
    if (SGRBindThemeTrackTitle && _title.window) SGRBindThemeTrackTitle(_title);
    if (!_title || !SGEnabled(SGRKeyPlayingTrackInPageColour)) { [self clear]; return; }
    UIColor *accent = SGRThemeEnabled() ? SGRThemeForPage(@"detail").accent : nil;
    BOOL playing = _signal.count != 0;
    for (CALayer *layer in _signal)
        if (layer.hidden || layer.opacity <= .01 || CGRectIsEmpty(layer.bounds)) { playing = NO; break; }
    if (!_signal.count) {
        UIColor *token = SGRAccentColor();
        CGFloat r, g, b, a, ar, ag, ab;
        // Picked white must not make every ordinary white title a playing title.
        UIColor *source = _title.textColor;
        playing = token ? source == token :
            [source getRed:&r green:&g blue:&b alpha:&a] && [SGRAccent() getRed:&ar green:&ag blue:&ab alpha:&a]
            && fabs(r - ar) <= .02 && fabs(g - ag) <= .02 && fabs(b - ab) <= .02;
        if (accent && source == accent) playing = YES;
    }
    playing |= _bars != nil;
    UIColor *bright = playing ? (accent ?: SGRPagePlayingColor(_color, SGRAccent())) : nil;
    if (!bright) {
        [self clear];
        return;
    }
    SGSetPlayingInk(_title, bright);
    NSMutableArray *layers = [NSMutableArray array];
    if (_signal.firstObject) [layers addObject:_signal.firstObject];
    if (_bars) [layers addObjectsFromArray:_bars.layer.sublayers];
    if ([_applied isEqual:bright] && [_painted isEqual:layers]) return;
    [self clearLayers];
    if (!layers.count) return;
    CGFloat r, g, b, a;
    [bright getRed:&r green:&g blue:&b alpha:&a];
    const float matrix[] = {0,0,0,r,0, 0,0,0,g,0, 0,0,0,b,0, 0,0,0,1,0};
    Class cls = NSClassFromString(@"CAFilter");
    SEL make = NSSelectorFromString(@"filterWithType:");
    if (![cls respondsToSelector:make]) return;
    _filter = ((id (*)(id, SEL, id))objc_msgSend)(cls, make, @"colorMatrix");
    [_filter setValue:[NSValue valueWithBytes:matrix objCType:"{CAColorMatrix=ffffffffffffffffffff}"] forKey:@"inputColorMatrix"];
    if (!_filter) return;
    for (CALayer *layer in layers) layer.filters = [(layer.filters ?: @[]) arrayByAddingObject:_filter];
    _painted = layers;
    _applied = bright;
}
- (void)trackColourChanged:(NSNotification *)note {
    [self paint];
}
- (void)fieldChanged:(NSNotification *)note {
    SGRArtworkField *field = note.object;
    if (field.accentPage && [_cell isDescendantOfView:field.accentPage]) {
        self.color = field.resolvedColor;
        [self paint];
    }
}
- (void)observeValueForKeyPath:(NSString *)key ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (object == _title) {
        if (!_signal.count) [_cell setNeedsLayout];
        return;
    }
    if (![change[NSKeyValueChangeNewKey] isEqual:change[NSKeyValueChangeOldKey]]) [_cell setNeedsLayout];
}
@end

void SGRFieldForgetTrack(UIView *cell) {
    SGRTrackInk *ink = objc_getAssociatedObject(cell, &kTrackInk);
    [ink detach];
    if (ink) objc_setAssociatedObject(cell, &kTrackInk, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

void SGRFieldStyleTrack(UIView *cell, UILabel *title, UIView *indicator, UIView *bars, UIView *row, UIColor *fieldColor) {
    if (!title) { SGRFieldForgetTrack(cell); return; }
    SGRTrackInk *ink = objc_getAssociatedObject(cell, &kTrackInk);
    NSMutableArray *signal = nil;
    if (indicator) {
        signal = [NSMutableArray array];
        for (UIView *v = indicator; v; v = v.superview) {
            [signal addObject:v.layer];
            if (v == row) break;
        }
    }
    if (ink.title != title || !(ink.signal == signal || [ink.signal isEqual:signal])) {
        SGRFieldForgetTrack(cell);
        ink = [SGRTrackInk new];
        ink.cell = cell;
        ink.title = title;
        ink.signal = signal;
        for (NSString *key in @[@"textColor", @"attributedText", @"text"])
            [title addObserver:ink forKeyPath:key options:0 context:NULL];
        for (CALayer *layer in signal)
            for (NSString *key in @[@"hidden", @"opacity", @"bounds"])
                [layer addObserver:ink forKeyPath:key options:NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld context:NULL];
        [NSNotificationCenter.defaultCenter addObserver:ink selector:@selector(fieldChanged:) name:SGRFieldColorDidChangeNotification object:nil];
        [NSNotificationCenter.defaultCenter addObserver:ink selector:@selector(trackColourChanged:) name:SGRPlayingTrackInPageColourDidChangeNotification object:nil];
        objc_setAssociatedObject(cell, &kTrackInk, ink, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    ink.bars = bars;
    ink.color = fieldColor;
    [ink paint];
}

SGRArtworkField *SGRPageFieldOn(UIView *view, const void *key) {
    for (UIView *v = view; v; v = v.superview) {
        SGRArtworkField *field = objc_getAssociatedObject(v, key);
        if (field) return field;
    }
    return nil;
}

SGRArtworkField *SGRPageFieldIn(UIView *page, const void *key, NSString *pageName) {
    SGRArtworkField *field = objc_getAssociatedObject(page, key);
    if (!field) {
        field = [[SGRArtworkField alloc] initWithFrame:page.bounds];
        field.bleed = kPageBleed;
        field.accentPage = page;
        field.mainColor = YES;
        objc_setAssociatedObject(page, key, field, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        SGLog(@"redesign %@: field on the page %.0fx%.0f", pageName, page.bounds.size.width, page.bounds.size.height);
    }
    if (field.superview != page) [page insertSubview:field atIndex:0];
    else if (page.subviews.firstObject != field) [page sendSubviewToBack:field];
    if (!CGRectEqualToRect(field.frame, page.bounds)) field.frame = page.bounds;
    return field;
}

static const CGFloat kFallbackHeight = 874;   // a window-less field sizes for an iPhone 17 Pro

// Where the color starts fading to black and where it is black, as shares of the window's height:
// the redesign is AMOLED throughout (SGRAmoled.x).
static const CGFloat kBlackFrom = 0.55, kBlackTo = 1;
static const CGFloat kPageShadeFrom = 0.5, kPageShade = 0.21;

static CGFloat windowHeight(UIView *view) {
    CGFloat height = view.window.bounds.size.height;
    return height > 0 ? height : kFallbackHeight;
}

// The field paints on sublayers of its own rather than on the view's layer: a repaint hook only clears
// the paint of a view's own layer, so the neutral color cannot be taken for Spotify's base surface.
static NSDictionary *noActions(void) {
    static NSDictionary *none;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSNull *off = NSNull.null;
        none = @{@"bounds": off, @"position": off, @"frame": off, @"contents": off, @"backgroundColor": off, @"hidden": off, @"locations": off};
    });
    return none;
}

const NSTimeInterval SGRFieldHoldLimit = 0.5;

// `color` given to `layer` as its paint, and the paint as the layer took it: the redesign's paint rules (SGRAmoled.x)
// apply as it is set, so this is what the layer shows rather than what it was asked for.
static UIColor *paint(CALayer *layer, UIColor *color) {
    layer.backgroundColor = color.CGColor;
    return [UIColor colorWithCGColor:layer.backgroundColor];
}

UIColor *SGRFieldShownColor(UIColor *color) {
    return color ? paint([CALayer layer], color) : nil;
}

static void runOnMainSyncOrAsync(dispatch_block_t work) {
    if (NSThread.isMainThread) work();
    else dispatch_async(dispatch_get_main_queue(), work);
}

// Paint on a sublayer so the repaint hook does not take the veil for Spotify's base surface.
@interface SGRFieldVeil : UIView
@end

@implementation SGRFieldVeil {
    CALayer *_paint;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;
    _paint = [CALayer layer];
    _paint.actions = noActions();
    [self themeChanged:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(themeChanged:) name:SGPageThemeDidChange object:nil];
    [self.layer addSublayer:_paint];
    return self;
}

- (void)themeChanged:(NSNotification *)note {
    runOnMainSyncOrAsync(^{
        self->_paint.backgroundColor = (SGRThemeForPage(@"detail").canvas ?: UIColor.blackColor).CGColor;
    });
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _paint.frame = self.bounds;
}

@end

@interface SGRArtworkField () <SGRInkSource>
@end

@implementation SGRArtworkField {
    SGRFieldVeil *_veil;
    __weak SGRFieldVeil *_fadingVeil;
    CFTimeInterval _heldSince;
    BOOL _shown;   // the page has been shown once, and is never held again
    CALayer *_solid;
    CAGradientLayer *_black;
    CALayer *_backdrop;
    SGRFlowLayer *_flow;
    SGRFluidLayer *_fluidLayer;
    BOOL _watching, _deferredPalette, _sceneBackgrounded;
    UIColor *_color;          // the color asked for
    UIColor *_shownColor;     // and the one _solid paints for it (-fieldColor)
    UIColor *_paletteColor;   // the last palette's field color, shown again when the override goes
    BOOL _paletteCurrent;     // _paletteColor is the one of _image
    UIImage *_image;
    NSString *_identity;
    NSUInteger _generation;
    BOOL _read, _clipCovered;
}

static _Atomic BOOL sg_fieldAppResigned;
static _Atomic BOOL sg_fieldEnteringForeground;
static NSHashTable<SGRArtworkField *> *sg_liveFields;
static NSHashTable *sg_backgroundedScenes;
static NSHashTable *sg_enteringScenes;
NSNotificationName const SGRArtworkSceneDidChangeNotification = @"spotifyglass.redesign.artworkSceneDidChange";

static id fieldWindowScene(UIWindow *window) {
    return [window respondsToSelector:@selector(windowScene)] ? window.windowScene : nil;
}

static BOOL sceneIsBackgrounded(id scene) {
    if (!scene) return NO;
    if ([sg_backgroundedScenes containsObject:scene]) return YES;
    return [scene respondsToSelector:@selector(activationState)] &&
        [(UIWindowScene *)scene activationState] == UISceneActivationStateBackground;
}

BOOL SGRArtworkSceneCanPrepare(UIWindow *window) {
    id scene = fieldWindowScene(window);
    return [sg_enteringScenes containsObject:scene] || !sceneIsBackgrounded(scene);
}

+ (void)load {
    sg_liveFields = [NSHashTable weakObjectsHashTable];
    sg_backgroundedScenes = [NSHashTable weakObjectsHashTable];
    sg_enteringScenes = [NSHashTable weakObjectsHashTable];
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserverForName:SGPageThemeDidChange object:nil queue:nil usingBlock:^(NSNotification *note) {
        runOnMainSyncOrAsync(^{
            for (SGRArtworkField *live in sg_liveFields.allObjects)
                if (!live->_color) [live applyColor:nil animated:NO];
        });
    }];
    for (NSNotificationName name in @[UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification]) {
        [center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            atomic_store(&sg_fieldAppResigned, YES);
            atomic_store(&sg_fieldEnteringForeground, NO);
            runOnMainSyncOrAsync(^{
                for (SGRArtworkField *live in sg_liveFields.allObjects) [live updateMotion];
            });
        }];
    }
    [center addObserverForName:UIApplicationWillEnterForegroundNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        if (!atomic_load(&sg_fieldAppResigned)) return;
        atomic_store(&sg_fieldEnteringForeground, YES);
        runOnMainSyncOrAsync(^{
            for (SGRArtworkField *live in sg_liveFields.allObjects) [live becameActive];
        });
    }];
    [center addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        atomic_store(&sg_fieldAppResigned, NO);
        atomic_store(&sg_fieldEnteringForeground, NO);
        runOnMainSyncOrAsync(^{
            for (SGRArtworkField *live in sg_liveFields.allObjects) [live becameActive];
        });
    }];
    for (NSNotificationName name in @[UISceneDidEnterBackgroundNotification, UISceneWillEnterForegroundNotification, UISceneDidActivateNotification]) {
        [center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            id scene = note.object;
            if (!scene) return;
            BOOL backgrounded = [note.name isEqualToString:UISceneDidEnterBackgroundNotification];
            runOnMainSyncOrAsync(^{
                if ([note.name isEqualToString:UISceneWillEnterForegroundNotification]) [sg_enteringScenes addObject:scene];
                else [sg_enteringScenes removeObject:scene];
                if (backgrounded) [sg_backgroundedScenes addObject:scene];
                else [sg_backgroundedScenes removeObject:scene];
                // Reconcile the scene's wanted artwork before resuming deferred palette and blur work.
                [NSNotificationCenter.defaultCenter postNotificationName:SGRArtworkSceneDidChangeNotification object:scene];
                for (SGRArtworkField *live in sg_liveFields.allObjects) {
                    if (fieldWindowScene(live.window) != scene) continue;
                    live->_sceneBackgrounded = backgrounded;
                    if (backgrounded) [live updateMotion];
                    else [live becameActive];
                }
            });
        }];
    }
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.userInteractionEnabled = NO;
    self.clipsToBounds = NO;
    self.accessibilityElementsHidden = YES;
    _solid = [CALayer layer];
    _solid.actions = noActions();
    [self paintFieldAnimated:NO];
    [self.layer addSublayer:_solid];

    _black = [CAGradientLayer layer];
    _black.actions = noActions();
    _black.colors = @[(id)[UIColor colorWithWhite:0 alpha:0].CGColor, (id)UIColor.blackColor.CGColor];
    [self.layer addSublayer:_black];

    _backdrop = [CALayer layer];
    _backdrop.actions = noActions();
    _backdrop.contentsGravity = kCAGravityResize;
    _backdrop.hidden = YES;
    [self.layer addSublayer:_backdrop];
    [sg_liveFields addObject:self];
    return self;
}

- (UIColor *)fieldColor {
    return _shownColor;
}
- (UIColor *)resolvedColor {
    return _color;
}

- (CGFloat)backdropHeightNow {
    return _backdropHeight > 0 ? _backdropHeight : windowHeight(self);
}

- (void)setBleed:(UIEdgeInsets)bleed {
    _bleed = bleed;
    [self setNeedsLayout];
}

- (void)setBackdropHeight:(CGFloat)height {
    _backdropHeight = height;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect bounds = self.bounds;
    UIEdgeInsets bleed = _bleed;
    CGRect painted = CGRectMake(-bleed.left, -bleed.top, bounds.size.width + bleed.left + bleed.right, bounds.size.height + bleed.top + bleed.bottom);
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _solid.frame = painted;
    CGFloat height = windowHeight(self), total = MAX(1, painted.size.height);
    CGFloat from = height * (_accentPage ? kPageShadeFrom : kBlackFrom) + bleed.top;
    CGFloat to = MAX(from + 1, height * kBlackTo + bleed.top);
    _black.frame = painted;
    _black.locations = @[@(MIN(1, from / total)), @(MIN(1, to / total))];
    CGFloat backdropHeight = [self backdropHeightNow];
    BOOL changed = !CGRectEqualToRect(_backdrop.frame, CGRectMake(0, 0, bounds.size.width, backdropHeight));
    _backdrop.frame = CGRectMake(0, 0, bounds.size.width, backdropHeight);
    _flow.frame = CGRectMake(0, 0, bounds.size.width, backdropHeight);
    _fluidLayer.frame = painted;
    CGFloat visibleHeight = CGRectIsEmpty(painted) ? backdropHeight : MIN(backdropHeight, painted.size.height - bleed.top);
    _fluidLayer.visibleRect = CGRectMake(bleed.left, bleed.top, bounds.size.width, visibleHeight);
    [CATransaction commit];
    if (changed && _backdropChanged && [self isFrontActive]) _backdropChanged(0);
#if SG_CLOVER
    SGRShaderFieldLayout(self);
#endif
}

#pragma mark - the moving field

- (void)prepareRenderer {
    if (_fluid && !_fluidLayer) {
        _fluidLayer = [SGRFluidLayer layer];
        _fluidLayer.backdropChanged = _backdropChanged;
        _fluidLayer.activity = SGRFluidActivityInactive;
        _fluidLayer.hidden = YES;
        [self.layer insertSublayer:_fluidLayer above:_solid];
        [self setNeedsLayout];
    }
    if (_flows && !_flow) {
        _flow = [SGRFlowLayer layer];
        _flow.hidden = YES;
        [self.layer insertSublayer:_flow above:_solid];
        [self setNeedsLayout];
    }
}

- (void)clearBackdrop {
    [_backdrop removeAllAnimations];
    _backdrop.contents = nil;
    _backdrop.hidden = YES;
}

- (void)setShowsBackdrop:(BOOL)showsBackdrop {
    if (_showsBackdrop == showsBackdrop) return;
    _showsBackdrop = showsBackdrop;
    if (!showsBackdrop) [self clearBackdrop];
    // Switching between Still and color alone leaves both renderer setters idle.
    if (!_flows && !_fluid && _image) [self readPaletteAnimated:NO];
}

- (void)setFluid:(BOOL)fluid {
    if (fluid == _fluid) return;
    _fluid = fluid;
    [self prepareRenderer];
    // Turning off Colours also updates motion, which may uncover a retained Fluid layer.
    if (fluid) self.flows = NO;
    _black.hidden = fluid || _flows;
    if (fluid) _backdrop.hidden = YES;
    if (!fluid && !_flows) [self readPaletteAnimated:NO];
    [self watch];
    [self updateMotion];
    if (fluid && _image) [_fluidLayer setArtwork:_image animated:NO];
    [self setNeedsLayout];
}

- (void)setFlows:(BOOL)flows {
    if (flows == _flows) return;
    _flows = flows;
    if (flows) self.fluid = NO;
    [self prepareRenderer];
    // The moving field is the whole picture: no still backdrop over it, no fade to black under it.
    _black.hidden = flows;
    if (flows) _backdrop.hidden = YES;
    else _flow.hidden = YES;
    [self readPaletteAnimated:NO];
    [self watch];
    [self updateMotion];
    [self setNeedsLayout];
}

- (void)setMotionHeld:(BOOL)held {
    if (held == _motionHeld) return;
    _motionHeld = held;
    [self updateMotion];
}

- (void)setOffscreen:(BOOL)offscreen {
    if (_offscreen == offscreen) return;
    _offscreen = offscreen;
    [self updateMotion];
}

- (void)setCovered:(BOOL)covered {
    if (covered == _clipCovered) return;
    _clipCovered = covered;
    [self updateCoverage];
}

- (BOOL)covered {
    return _clipCovered || _backdropCovered;
}

- (void)setBackdropCovered:(BOOL)covered {
    if (covered == _backdropCovered) return;
    _backdropCovered = covered;
    [self updateCoverage];
}

- (void)updateCoverage {
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [self updateMotion];
    [CATransaction commit];
}

- (void)watch {
    if (_watching || (!_flows && !_fluid)) return;
    _watching = YES;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    for (NSNotificationName name in @[NSProcessInfoPowerStateDidChangeNotification, NSProcessInfoThermalStateDidChangeNotification,
                                      UIAccessibilityReduceMotionStatusDidChangeNotification]) {
        [center addObserver:self selector:@selector(updateMotionSoon) name:name object:nil];
    }
    SGRObservePlayerTransition(self, ^(id owner) { [owner updateMotion]; });
}

- (BOOL)isFrontActive {
    if (atomic_load(&sg_fieldAppResigned) || !SGRArtworkAppIsActive() || _sceneBackgrounded) return NO;
    id scene = fieldWindowScene(self.window);
    return ![sg_enteringScenes containsObject:scene] && !sceneIsBackgrounded(scene);
}

- (BOOL)canPrepareArtwork {
    return SGRArtworkAppCanPrepare(atomic_load(&sg_fieldAppResigned), atomic_load(&sg_fieldEnteringForeground)) &&
        SGRArtworkSceneCanPrepare(self.window);
}

- (void)becameActive {
    if (_deferredPalette && [self canPrepareArtwork]) [self readPaletteAnimated:NO];
    [self updateMotion];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

// Power and thermal changes can be reported off the main thread.
- (void)updateMotionSoon {
    dispatch_async(dispatch_get_main_queue(), ^{ [self updateMotion]; });
}

- (void)setBackdropChanged:(void (^)(NSTimeInterval))backdropChanged {
    _backdropChanged = [backdropChanged copy];
    _fluidLayer.backdropChanged = _backdropChanged;
}

- (BOOL)artworkMoving {
    return _flow.moving || _fluidLayer.artworkMoving;
}

- (CALayer<SGRInkSurface> *)sgr_inkSurface {
    CALayer *surface = _flows ? _flow : _fluid ? _fluidLayer : nil;
    if (!surface || surface.superlayer != self.layer || self.covered || surface.hidden || surface.opacity != 1 ||
        surface.animationKeys.count || !_black.hidden || !_backdrop.hidden) return nil;
    for (CALayer *layer in self.layer.sublayers) {
        if (layer == _solid || layer == surface) continue;
        // A clip can still be fading out after its model opacity reaches zero.
        if ((!layer.hidden && layer.opacity > 0) || layer.animationKeys.count) return nil;
    }
    return _flows ? _flow : _fluidLayer.sgr_inkSurface;
}

- (BOOL)isFieldOnscreen {
    return self.window && !self.hidden && !_offscreen;
}

- (void)updateMotion {
    if (!_flow && !_fluidLayer) return;
    BOOL wasMoving = self.artworkMoving;
    // Keep the last frame for the switcher snapshot.
    BOOL front = [self isFrontActive];
    BOOL prep = [self canPrepareArtwork];
    BOOL visible = self.isFieldOnscreen;
    BOOL covered = self.covered;
    BOOL may = visible && front && !SGPlayerRenderHoldEnds() && !SGRReduceMotion()
            && !SGRMotionHeldForPowerOrHeat() && !_motionHeld;
    if (prep) {
        _fluidLayer.hidden = !_fluid || covered || !visible;
        _fluidLayer.moving = may && _fluid && !covered;
        _fluidLayer.activity = front ? SGRFluidActivityActive : SGRFluidActivityPreparing;
    } else {
        _fluidLayer.activity = SGRFluidActivityInactive;
        _fluidLayer.moving = NO;
        _fluidLayer.hidden = !_fluid || covered || !visible;
    }
    BOOL moving = may && _flows && !covered && !_flow.hidden;
    if (_flow.moving != moving) _flow.moving = moving;
    if (wasMoving != self.artworkMoving && _backdropChanged) _backdropChanged(0);
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    _sceneBackgrounded = sceneIsBackgrounded(fieldWindowScene(self.window));
    if (self.window && [self canPrepareArtwork]) [self becameActive];
    else [self updateMotion];
}

- (void)setHidden:(BOOL)hidden {
    [super setHidden:hidden];
    [self updateMotion];
}

- (void (^)(void))backdropCompletion {
    if (!_backdropChanged) return nil;
    __weak SGRArtworkField *weakSelf = self;
    return ^{
        SGRArtworkField *field = weakSelf;
        if (field.isFieldOnscreen && field.alpha > 0.01 && !field.covered && [field isFrontActive] &&
            field->_backdropChanged) field->_backdropChanged(0);
    };
}

- (void)paintFieldAnimated:(BOOL)animated {
    _shownColor = paint(_solid, _color ?: (_accentPage && !SGRThemeEnabled() ? SGRPageColorFor(nil) : SGRNeutralField()));
    if (_accentPage) SGRColorBarShade(_accentPage, _shownColor, animated ? SGRCrossfade : 0);
}

- (void)applyColor:(UIColor *)color animated:(BOOL)animated {
    if (color && (color == _color || [color isEqual:_color])) return;
    UIColor *previous = _shownColor;
    BOOL refreshingNeutral = !color && !_color;
    if (refreshingNeutral) [_solid removeAnimationForKey:@"backgroundColor"];
    BOOL front = [self isFrontActive];
    animated = animated && front;
    CALayer *shown = _solid.presentationLayer ?: _solid;
    id from = (__bridge id)shown.backgroundColor;
    _color = color;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [self paintFieldAnimated:animated];
    if (animated && from) {
        [CATransaction setCompletionBlock:[self backdropCompletion]];
        CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath:@"backgroundColor"];
        fade.fromValue = from;
        fade.toValue = (__bridge id)_shownColor.CGColor;
        fade.duration = SGRCrossfade;
        fade.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        [_solid addAnimation:fade forKey:@"backgroundColor"];
    }
    [CATransaction commit];
    if (refreshingNeutral && [_shownColor isEqual:previous]) return;
    [NSNotificationCenter.defaultCenter postNotificationName:SGRFieldColorDidChangeNotification object:self
                                                    userInfo:color ? @{@"color": color} : nil];
    if (_backdropChanged && front) _backdropChanged(animated ? SGRCrossfade : 0);
}

- (void)setProvisionalColor:(UIColor *)color {
    if (_read || !color) return;
    [self applyColor:_accentPage ? SGRPageColorFor(color) : SGRFieldColorFor(color) animated:_color && self.window != nil];
}

- (void)setAccentPage:(UIView *)page {
    if (_accentPage == page) return;
    _accentPage = page;
    _black.colors = @[(id)[UIColor colorWithWhite:0 alpha:0].CGColor,
                      (id)[UIColor colorWithWhite:0 alpha:page ? kPageShade : 1].CGColor];
    [self paintFieldAnimated:NO];
    [self setNeedsLayout];
}

- (void)setMainColor:(BOOL)mainColor {
    if (_mainColor == mainColor) return;
    _mainColor = mainColor;
    _paletteCurrent = NO;
    [self readPaletteAnimated:YES];
}

- (void)setArtwork:(UIImage *)image identity:(NSString *)identity animated:(BOOL)animated {
    if (!image || image == _image || (identity && [identity isEqualToString:_identity])) return;
    _image = image;
    _identity = [identity copy];
    _paletteCurrent = NO;
    [self prepareRenderer];
    [self updateMotion];
    if (_fluid) [_fluidLayer setArtwork:image animated:animated && !_fluidLayer.hidden && [self isFrontActive]];
    [self readPaletteAnimated:animated];
}

- (void)retireArtwork {
    ++_generation;
    [_fluidLayer retireArtwork];
    _image = nil;
    _identity = nil;
    _read = NO;
    _paletteColor = nil;
    _paletteCurrent = _deferredPalette = NO;
}

- (void)clearArtwork {
    BOOL changed = _image != nil || _flow || _backdrop.contents || _color;
    [self retireArtwork];
    _flow.moving = NO;
    _fluidLayer.moving = NO;
    [_flow removeFromSuperlayer];
    _flow = nil;
    [_fluidLayer setArtwork:nil animated:NO];
    [self clearBackdrop];
    [_solid removeAnimationForKey:@"backgroundColor"];
    [self applyColor:nil animated:NO];
    if (changed && _backdropChanged) _backdropChanged(0);
}

- (void)readPaletteAnimated:(BOOL)animated {
    NSUInteger generation = ++_generation;
    if (!_image) return;
    _deferredPalette = ![self canPrepareArtwork];
    if (_deferredPalette) return;
    // A portrait's shadow can be darker than the page floor; the photo reader needs that original foot color.
    SGRPaletteRequest request = {.flow = _flows, .mainColor = _mainColor && !_artistPhoto,
                                 .artistPhoto = _artistPhoto, .page = _accentPage && !_artistPhoto};
    if (_showsBackdrop && !_flows && !_fluid) request.backdropSize = CGSizeMake(self.bounds.size.width > 0 ? self.bounds.size.width : 402, [self backdropHeightNow]);
    __weak SGRArtworkField *weakSelf = self;
    [SGRPalette paletteForImage:_image request:request completion:^(SGRPalette *palette) {
        SGRArtworkField *field = weakSelf;
        if (!field || !palette || generation != field->_generation) return;
        if (![field canPrepareArtwork]) {
            field->_deferredPalette = YES;
            return;
        }
        [field applyPalette:palette animated:animated && field.window != nil && [field isFrontActive]];
    }];
}

#pragma mark - holding a page

- (void)holdPage:(UIView *)page {
    if (!page) return;
    if (!_shown && !_read && !_veil) {
        _veil = [[SGRFieldVeil alloc] initWithFrame:page.bounds];
        _heldSince = CACurrentMediaTime();
        __weak SGRArtworkField *weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(SGRFieldHoldLimit * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [weakSelf sgr_showPage:@"the artwork took too long"];
        });
    }
    [self sgr_layoutPageVeil:page];
}

- (void)sgr_layoutPageVeil:(UIView *)page {
    SGRFieldVeil *veil = _veil ?: _fadingVeil;
    if (!veil) return;
    if (!CGRectEqualToRect(veil.frame, page.bounds)) veil.frame = page.bounds;
    // On top of everything the page holds but its pinned buttons, which bring themselves to the front on the
    // header's passes: ⋯, and download right under it carrying the glass capsule the two share (SGRActionRow.m).
    // Under both, not between them, or the veil would cover ⋯'s half of the capsule and leave ⋯ a bare glyph for
    // the hold. Moved only when out of place: a move lays the page out again. The class is looked up by name so a
    // screen that has a field and no action row (the player) does not have to link SGRActionRow.m.
    static Class pinned;
    if (!pinned) pinned = NSClassFromString(@"SGRMirrorButton");
    NSArray<UIView *> *subviews = page.subviews;
    NSUInteger lowest = subviews.count;
    while (pinned && lowest > 0 && [subviews[lowest - 1] isKindOfClass:pinned]) lowest--;
    if (lowest == subviews.count) {
        if (subviews.lastObject != veil) [page addSubview:veil];
    } else if (lowest == 0 || subviews[lowest - 1] != veil) {
        [page insertSubview:veil belowSubview:subviews[lowest]];
    }
}

- (void)setAwaitingArtwork:(BOOL)awaiting {
    if (!_veil || _awaitingArtwork == awaiting) return;
    if (!awaiting && _read) [self sgr_showPage:@"its replacement artwork is ready"];
    else _awaitingArtwork = awaiting;
}

- (BOOL)sgr_readyForPageZoom {
    return _shown;
}

- (void)sgr_finishReveal {
    [_fadingVeil removeFromSuperview];
    _fadingVeil = nil;
    if (_didRevealPage) {
        dispatch_async(dispatch_get_main_queue(), _didRevealPage);
        _didRevealPage = nil;
    }
}

- (void)sgr_revealImmediately {
    [self sgr_showPage:@"the navigation transition is revealing"];
    [self sgr_finishReveal];
}

- (void)showPage {
    [self sgr_showPage:@"it has no artwork"];
}

- (void)sgr_showPage:(NSString *)why {
    if (_shown) return;
    _shown = YES;
    SGRMotion motion = _awaitingArtwork ? SGRMotionRespond : SGRMotionFade;
    _awaitingArtwork = NO;
    SGRFieldVeil *veil = _veil;
    _fadingVeil = veil;
    _veil = nil;
    if (!veil) return;
    dispatch_block_t willReveal = _willRevealPage;
    _willRevealPage = nil;
    if (willReveal) willReveal();
    static NSUInteger logged;
    if (logged++ < 4) SGLog(@"redesign kit: page shown whole after %.0f ms, %@", (CACurrentMediaTime() - _heldSince) * 1000, why);
    SGRAnimate(motion, ^{ veil.alpha = 0; }, ^(BOOL finished) { [self sgr_finishReveal]; });
}

- (void)applyPalette:(SGRPalette *)palette animated:(BOOL)animated {
    _read = YES;
    // Under the veil the color goes in at once, and the page fades in with it.
    if (_veil) animated = NO;
    if (_flows && palette.flowColors) {
        BOOL blend = animated && !_flow.hidden;
        [_flow setColors:palette.flowColors animated:blend completion:blend ? [self backdropCompletion] : nil];
        _flow.hidden = NO;
        if (_backdropChanged && !self.covered) _backdropChanged(blend ? SGRFlowRecolorDuration : 0);
        [self updateMotion];
        // Past the moving field's edges (the pull that dismisses the player) the color under it goes on.
        [self applyColor:_flow.baseColor animated:animated];
        return;
    }
    if (_showsBackdrop && !_flows && !_fluid && palette.backdrop) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        if (animated) {
            [CATransaction setCompletionBlock:[self backdropCompletion]];
            CATransition *fade = [CATransition animation];
            fade.type = kCATransitionFade;
            fade.duration = SGRCrossfade;
            [_backdrop addAnimation:fade forKey:@"contents"];
        }
        _backdrop.contents = (__bridge id)palette.backdrop.CGImage;
        _backdrop.hidden = NO;
        [CATransaction commit];
        if (_backdropChanged && !self.covered) _backdropChanged(animated ? SGRCrossfade : 0);
    }
    _paletteColor = palette.fieldColor;
    _paletteCurrent = YES;
    if (!_overrideColor) [self applyColor:palette.fieldColor animated:animated];
    if (!_awaitingArtwork) [self sgr_showPage:@"its artwork was read"];
    [NSNotificationCenter.defaultCenter postNotificationName:SGRFieldPaletteDidChangeNotification object:self];
}

- (UIColor *)paletteColor {
    return _paletteCurrent ? _paletteColor : nil;
}

- (void)setOverrideColor:(UIColor *)color {
    if (color == _overrideColor || [color isEqual:_overrideColor]) return;
    _overrideColor = [color copy];
    BOOL animated = self.window != nil && !_veil;
    if (_veil) [_solid removeAnimationForKey:@"backgroundColor"];
    if (color) {
        _read = YES;
        [self applyColor:color animated:animated];
        if (!_awaitingArtwork) [self sgr_showPage:@"its owner gave it its color"];
    } else {
        [self applyColor:_paletteColor animated:animated];
    }
}

@end
