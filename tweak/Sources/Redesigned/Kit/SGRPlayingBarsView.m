#import "SGRPlayingBarsView.h"
#import "Core/SGPowerMode.h"
#import "SGRAccent.h"
#import "SGRTokens.h"
#import "SGRRestyle.h"
#import "Redesigned/Player/Player.h"
#import "Shared/Player/PlayerState.h"
#import "Core/SGPrefs.h"
#import <objc/runtime.h>

const CGFloat SGRInlineBarsWidth = 14;
static char kBars, kVisibility, kSignal;
static BOOL suspended;
static NSMapTable<UIView *, NSNumber *> *rows;

BOOL SGRPlayingBarsEnabled(void) { return SGFlag(SGRKeyPlayingBars, NO); }

static void refreshRow(UIView *cell) {
    [cell setNeedsLayout];
    [cell layoutIfNeeded];
}

static void dropSignal(UIView *cell);

static void refreshRows(void) {
    for (UIView *cell in rows.keyEnumerator.allObjects) {
        if (!SGRPlayingBarsEnabled()) dropSignal(cell);
        if (!cell.window && !objc_getAssociatedObject(cell, &kBars)) continue;
        refreshRow(cell);
    }
}

@interface SGRBarsEvents : NSObject <SGPlayerStateObserver>
@end

void SGRPlayingBarsVisibilityChanged(void) {
    if (rows && SGRPlayingBarsEnabled()) refreshRows();
}
@implementation SGRBarsEvents
- (void)playerStateDidChange:(SPTPlayerState *)state {
    SGRPlayingBarsVisibilityChanged();
}
@end

void SGRWatchBarsRow(UIView *cell, SGRBarsSurface surface) {
    if (!rows) {
        rows = [NSMapTable weakToStrongObjectsMapTable];
        static SGRBarsEvents *events;
        events = [SGRBarsEvents new];
        SGAddPlayerStateObserver(events);
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        [center addObserverForName:SGRPlayingBarsDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
            refreshRows();
        }];
        for (NSString *name in @[UIApplicationDidBecomeActiveNotification, UIApplicationWillResignActiveNotification,
                                 UIApplicationDidEnterBackgroundNotification, UIAccessibilityReduceMotionStatusDidChangeNotification,
                                 SGOptimizedModeDidChange,
                                 UIWindowDidBecomeKeyNotification, UIWindowDidResignKeyNotification,
                                 UISceneDidActivateNotification, UISceneWillDeactivateNotification, SGRAccentDidChangeNotification,
                                 SGRPlayerVisibilityDidChangeNotification]) {
            [center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    if ([name isEqual:UIApplicationDidBecomeActiveNotification]) suspended = NO;
                    if ([name isEqual:UIApplicationWillResignActiveNotification] || [name isEqual:UIApplicationDidEnterBackgroundNotification]) suspended = YES;
                    SGRPlayingBarsVisibilityChanged();
                });
            }];
        }
    }
    NSNumber *old = [rows objectForKey:cell];
    if (old && old.unsignedIntegerValue == surface) return;
    if (old) SGRForgetBarsRow(cell, old.unsignedIntegerValue);
    [rows setObject:@(surface) forKey:cell];
}

BOOL SGRVisibleThroughRow(UIView *view, UIView *row) {
    for (; view; view = view.superview) {
        if (view.hidden || view.alpha <= .01 || CGRectIsEmpty(view.bounds)) return NO;
        if (view == row) return YES;
    }
    return NO;
}

@interface SGRSignalWatch : NSObject
@property (nonatomic, copy) NSString *rankedURI;
- (instancetype)initWithLayers:(NSArray<CALayer *> *)layers cell:(UIView *)cell peers:(UICollectionView *)list;
- (BOOL)matches:(NSArray<CALayer *> *)layers peers:(UICollectionView *)list;
- (void)retire;
@end

static void refreshPeers(UICollectionView *list, UIView *except) {
    for (UIView *peer in list.visibleCells) if (peer != except) refreshRow(peer);
}

@implementation SGRSignalWatch {
    NSHashTable<CALayer *> *_layers;
    __weak UIView *_cell;
    __weak UICollectionView *_peers;
    BOOL _scheduled;
}
static NSArray *signalKeys(void) { return @[@"opacity", @"hidden", @"bounds"]; }
- (instancetype)initWithLayers:(NSArray<CALayer *> *)layers cell:(UIView *)cell peers:(UICollectionView *)list {
    if (!(self = [super init])) return nil;
    _layers = [NSHashTable weakObjectsHashTable];
    _cell = cell;
    _peers = list;
    for (CALayer *layer in layers) {
        [_layers addObject:layer];
        for (NSString *key in signalKeys())
            [layer addObserver:self forKeyPath:key options:NSKeyValueObservingOptionOld | NSKeyValueObservingOptionNew context:&kSignal];
    }
    return self;
}
- (BOOL)matches:(NSArray<CALayer *> *)layers peers:(UICollectionView *)list {
    if (list != _peers || layers.count != _layers.count) return NO;
    for (CALayer *layer in layers) if (![_layers containsObject:layer]) return NO;
    return YES;
}
- (void)dealloc {
    for (CALayer *layer in _layers.allObjects)
        for (NSString *key in signalKeys()) [layer removeObserver:self forKeyPath:key context:&kSignal];
}
- (void)observeValueForKeyPath:(NSString *)key ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context != &kSignal) { [super observeValueForKeyPath:key ofObject:object change:change context:context]; return; }
    if ([change[NSKeyValueChangeOldKey] isEqual:change[NSKeyValueChangeNewKey]]) return;
    @synchronized (self) {
        if (_scheduled) return;
        _scheduled = YES;
    }
    __weak SGRSignalWatch *weak = self;
    dispatch_async(dispatch_get_main_queue(), ^{ [weak refresh]; });
}
- (void)refresh {
    @synchronized (self) { _scheduled = NO; }
    UIView *cell = _cell;
    if (!cell.window || objc_getAssociatedObject(cell, &kSignal) != self || !SGRPlayingBarsEnabled()) return;
    refreshRow(cell);
    // A second native signal gaining or losing visibility changes the first rank's ambiguity too.
    refreshPeers(_peers, cell);
}
- (void)retire {
    if (!_peers || !SGRPlayingBarsEnabled()) return;
    __weak UICollectionView *list = _peers;
    __weak UIView *cell = _cell;
    // Finish the departing row's layout/reuse before asking peers about the new list.
    dispatch_async(dispatch_get_main_queue(), ^{
        if (list.window && SGRPlayingBarsEnabled()) refreshPeers(list, cell);
    });
}
@end

static void dropSignal(UIView *cell) {
    SGRSignalWatch *watch = objc_getAssociatedObject(cell, &kSignal);
    if (!watch) return;
    objc_setAssociatedObject(cell, &kSignal, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [watch retire];
}

void SGRObserveIndicator(UIView *cell, UIView *wrapper, UIView *row, UIView *leading, UICollectionView *rankedList, NSString *rankedURI) {
    if (!wrapper || !cell.window || !SGRPlayingBarsEnabled() || ![wrapper isDescendantOfView:row]) {
        dropSignal(cell);
        return;
    }
    NSMutableArray *layers = [NSMutableArray array];
    for (UIView *v = wrapper; v; v = v.superview) {
        [layers addObject:v.layer];
        if (v == row) break;
    }
    for (UIView *v = leading; v && ![layers containsObject:v.layer]; v = v.superview)
        [layers addObject:v.layer];
    SGRSignalWatch *watch = objc_getAssociatedObject(cell, &kSignal);
    if (![watch matches:layers peers:rankedList] || !(watch.rankedURI == rankedURI || [watch.rankedURI isEqual:rankedURI])) {
        [watch retire];
        watch = [[SGRSignalWatch alloc] initWithLayers:layers cell:cell peers:rankedList];
        watch.rankedURI = rankedURI;
        objc_setAssociatedObject(cell, &kSignal, watch, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

void SGRBarsRowMoved(UIView *cell) {
    if (!cell.window) dropSignal(cell);
    else if ([rows objectForKey:cell] && (SGRPlayingBarsEnabled() || SGRHasMountedBars(cell))) [cell setNeedsLayout];
}

static UIView *paintIn(UIView *wrapper) {
    for (UIView *child in wrapper.subviews) {
        NSString *name = NSStringFromClass(child.class);
        if ([name containsString:@"StatefulAnimationView"] || [name containsString:@"LottieAnimationView"]) return child;
        UIView *nested = paintIn(child);
        if (nested) return nested;
    }
    return nil;
}

typedef struct { __weak UIView *view; CGFloat before; } SGRSuppression;

static void suppress(SGRSuppression *slot, UIView *view) {
    UIView *old = slot->view;
    if (old != view) {
        if (old && old.alpha == 0 && slot->before != 0) old.alpha = slot->before;
        slot->view = view;
        slot->before = view.alpha;
    }
    if (view.alpha != 0) {
        slot->before = view.alpha;
        view.alpha = 0;
    }
}

enum { SGRBarCount = 5 };
// Bars are two units wide with one-unit gaps between them.
static const NSInteger kBarSpanUnits = 3 * SGRBarCount - 1;
static const CGFloat kOverlayBoxPoints = 20;
static NSString *const kMotionKey = @"bounds.size.height";
// Fractions of the box height: the resting silhouette and each bar's loudest moment, center-weighted.
static const CGFloat kRestHeights[SGRBarCount] = {.36, .64, .86, .64, .36};
static const CGFloat kPeakHeights[SGRBarCount] = {.58, .82, 1, .82, .58};
static const CFTimeInterval kLoopSeconds[SGRBarCount] = {1.21, .93, 1.07, .87, 1.33};
static const CFTimeInterval kPhaseSeconds[SGRBarCount] = {.37, .11, 0, .53, .24};

// Each loop runs from the bar's dot (0) to its peak (1) and closes on its first value.
enum { SGRMotionLevels = 7 };
static const CGFloat kMotionShapes[SGRBarCount][SGRMotionLevels] = {
    {.15, .70, .35, 1, .25, .55, .15},
    {.35, 1, .50, .80, .20, .95, .35},
    {.50, .85, 1, .40, .90, .30, .50},
    {.30, .75, .20, 1, .55, .85, .30},
    {.20, .60, 1, .30, .75, .45, .20}
};

@implementation SGRPlayingBarsView {
    BOOL _inline;
    BOOL _validated, _pageRow;
    __weak UIView *_row;
    SGRSuppression _paint, _ordinal;
    NSHashTable<CALayer *> *_ancestors;
    CGSize _barSize, _animatedSize;
}
- (instancetype)initInline:(BOOL)inlineStyle {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _inline = inlineStyle;
    self.userInteractionEnabled = self.isAccessibilityElement = NO;
    self.accessibilityElementsHidden = self.clipsToBounds = YES;
    self.backgroundColor = inlineStyle ? UIColor.clearColor : [UIColor colorWithWhite:0 alpha:0.45];
    for (NSInteger i = 0; i < SGRBarCount; i++) [self.layer addSublayer:[CALayer layer]];
    return self;
}
- (BOOL)displayed {
    UIWindow *window = self.window;
    if (!window || !window.isKeyWindow || suspended || UIApplication.sharedApplication.applicationState != UIApplicationStateActive ||
        (window.windowScene && window.windowScene.activationState != UISceneActivationStateForegroundActive)) return NO;
    CGRect visible = SGRVisibleRectInWindow(self);
    if (CGRectIsEmpty(visible) || (_pageRow && CGRectContainsRect(SGRSettledPlayerRect(window), visible))) return NO;
    BOOL covered = NO;
    for (UIViewController *vc = window.rootViewController.presentedViewController; vc; vc = vc.presentedViewController) {
        UIView *cover = vc.viewIfLoaded;
        if (cover.window != window) continue;
        if ([self isDescendantOfView:cover]) covered = NO;
        else if (CGRectIntersectsRect(visible, SGRVisibleRectInWindow(cover))) covered = YES;
    }
    return !covered;
}
- (void)updateMotion {
    BOOL displayed = [self displayed];
    if (!displayed) _validated = NO;
    else if (!_validated) [_row setNeedsLayout];
    SPTPlayerState *state = SGPlayerState();
    BOOL moving = _validated && displayed && state.isPlaying && !state.isPaused && !SGRReduceMotion();
    BOOL resized = !CGSizeEqualToSize(_animatedSize, _barSize);
    CGFloat dot = _barSize.width, box = _barSize.height;
    NSInteger i = 0;
    for (CALayer *bar in self.layer.sublayers) {
        CAAnimation *running = [bar animationForKey:kMotionKey];
        if (!moving) {
            if (running) [bar removeAnimationForKey:kMotionKey];
        } else if (!running || resized) {
            CGFloat peak = MAX(dot, kPeakHeights[i] * box);
            NSMutableArray *heights = [NSMutableArray array], *curves = [NSMutableArray array];
            for (NSInteger j = 0; j < SGRMotionLevels; j++) {
                [heights addObject:@(dot + kMotionShapes[i][j] * (peak - dot))];
                if (heights.count > 1) [curves addObject:[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut]];
            }
            CAKeyframeAnimation *motion = [CAKeyframeAnimation animationWithKeyPath:kMotionKey];
            motion.values = heights;
            motion.timingFunctions = curves;
            motion.duration = kLoopSeconds[i];
            motion.beginTime = running ? running.beginTime : [bar convertTime:CACurrentMediaTime() fromLayer:nil];
            motion.timeOffset = kPhaseSeconds[i];
            motion.repeatCount = HUGE_VALF;
            if (@available(iOS 15.0, *)) motion.preferredFrameRateRange = CAFrameRateRangeMake(20, 120, 30);
            [bar addAnimation:motion forKey:kMotionKey];
        }
        i++;
    }
    if (moving) _animatedSize = _barSize;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat box = _inline ? SGRInlineBarsWidth : kOverlayBoxPoints;
    CGFloat scale = MAX(self.traitCollection.displayScale, 1);
    CGFloat unitPixels = floor(MIN(box, self.bounds.size.width) * scale / kBarSpanUnits);
    CGFloat barPixels = 2 * unitPixels, stridePixels = barPixels + unitPixels;
    CGFloat leftPixels = round(CGRectGetMidX(self.bounds) * scale - unitPixels * kBarSpanUnits / 2);
    CGFloat midY = round(CGRectGetMidY(self.bounds) * scale) / scale;
    _barSize = CGSizeMake(barPixels / scale, MIN(box, self.bounds.size.height));
    NSInteger i = 0;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (CALayer *bar in self.layer.sublayers) {
        // Even pixel heights keep both capsule ends on pixel edges around the shared center line.
        CGFloat rest = MAX(_barSize.width, 2 * round(kRestHeights[i] * _barSize.height * scale / 2) / scale);
        bar.bounds = CGRectMake(0, 0, _barSize.width, rest);
        bar.position = CGPointMake((leftPixels + i++ * stridePixels + barPixels / 2) / scale, midY);
        bar.cornerRadius = _barSize.width / 2;
        bar.backgroundColor = (_inline ? SGRAccent() : UIColor.whiteColor).CGColor;
    }
    [CATransaction commit];
    [self updateMotion];
}
- (void)observeValueForKeyPath:(NSString *)key ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &kVisibility) [self updateMotion];
    else [super observeValueForKeyPath:key ofObject:object change:change context:context];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    NSArray *properties = @[@"bounds", @"position", @"opacity", @"hidden", @"transform"];
    for (CALayer *layer in _ancestors.allObjects)
        for (NSString *key in properties) [layer removeObserver:self forKeyPath:key context:&kVisibility];
    _ancestors = [NSHashTable weakObjectsHashTable];
    if (self.window) for (UIView *v = self.superview; v; v = v.superview) {
        [_ancestors addObject:v.layer];
        for (NSString *key in properties) [v.layer addObserver:self forKeyPath:key options:0 context:&kVisibility];
    }
    [self updateMotion];
}
- (void)suppressWrapper:(UIView *)wrapper ordinal:(UIView *)ordinal {
    suppress(&_paint, paintIn(wrapper));
    suppress(&_ordinal, ordinal);
}
- (void)validateRow:(UIView *)row page:(BOOL)page {
    _row = row;
    _pageRow = page;
    _validated = YES;
}
- (BOOL)keepOrdinal:(UILabel *)number alpha:(CGFloat)alpha {
    if (_ordinal.view != number) return NO;
    _ordinal.before = alpha;
    return YES;
}
@end

void SGRApplyOrdinalAlpha(UIView *cell, UILabel *number, CGFloat alpha) {
    SGRPlayingBarsView *bars = objc_getAssociatedObject(cell, &kBars);
    if (![bars keepOrdinal:number alpha:alpha] && number.alpha != alpha) number.alpha = alpha;
}

void SGRWithdrawBars(UIView *cell) {
    SGRPlayingBarsView *bars = objc_getAssociatedObject(cell, &kBars);
    if (!bars) return;
    [bars suppressWrapper:nil ordinal:nil];
    [bars removeFromSuperview];
    objc_setAssociatedObject(cell, &kBars, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

BOOL SGRHasMountedBars(UIView *cell) { return objc_getAssociatedObject(cell, &kBars) != nil; }

void SGRForgetBarsRow(UIView *cell, SGRBarsSurface surface) {
    if (![[rows objectForKey:cell] isEqual:@(surface)]) return;
    [rows removeObjectForKey:cell];
    dropSignal(cell);
    SGRWithdrawBars(cell);
}

void SGRMountBars(UIView *cell, UIView *parent, CGRect frame, CGFloat radius, CALayerCornerCurve curve,
                  BOOL inlineStyle, UIView *wrapper, UIView *ordinal) {
    if (!parent || CGRectIsEmpty(frame) || !cell.window || !SGRPlayingBarsEnabled()) { SGRWithdrawBars(cell); return; }
    SGRPlayingBarsView *bars = objc_getAssociatedObject(cell, &kBars);
    if (!bars) {
        bars = [[SGRPlayingBarsView alloc] initInline:inlineStyle];
        objc_setAssociatedObject(cell, &kBars, bars, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    bars.frame = frame;
    bars.layer.cornerRadius = radius;
    bars.layer.cornerCurve = curve;
    if (bars.superview != parent) [parent addSubview:bars];
    else if (parent.subviews.lastObject != bars) [parent bringSubviewToFront:bars];
    [bars validateRow:cell page:inlineStyle || wrapper != nil];
    [bars setNeedsLayout];
    [bars layoutIfNeeded];
    [bars suppressWrapper:wrapper ordinal:ordinal];
}

void SGRArtworkBars(UIView *cell, UIView *row, UIView *art, UIView *wrapper) {
    if (!art || !SGRVisibleThroughRow(wrapper, row)) { SGRWithdrawBars(cell); return; }
    UIView *parent = art.superview;
    while ([parent isKindOfClass:UIImageView.class]) parent = parent.superview;
    SGRMountBars(cell, parent, [art convertRect:art.bounds toView:parent], art.layer.cornerRadius, art.layer.cornerCurve, NO, wrapper, nil);
}
