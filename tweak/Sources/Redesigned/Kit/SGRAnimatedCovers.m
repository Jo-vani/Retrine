#import "SGRAnimatedCovers.h"
#import "SGRMotionBudget.h"
#import "SGRRestyle.h"
#import "Core/SGPrefs.h"
#import "Core/SGPowerMode.h"
#import "Core/SGUIMode.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/AnimatedArtwork/SGAlbumCovers.h"
#import "Shared/SpotifyMetadata/SGSpotifyAlbumIdentity.h"
#import <AVFoundation/AVFoundation.h>

@interface SGRExtraSlot : NSObject
@property(nonatomic, weak) UIView *owner, *parent;
@property(nonatomic, copy) NSString *album;
@property(nonatomic, strong) id occurrence;
@property(nonatomic, copy) BOOL (^valid)(void);
@property(nonatomic) CGRect frame;
@property(nonatomic) CGFloat radius;
@property(nonatomic) BOOL bar, missed;
@end
@implementation SGRExtraSlot
@end

static void onMain(dispatch_block_t block) {
    if (NSThread.isMainThread) block(); else dispatch_async(dispatch_get_main_queue(), block);
}

static BOOL motionChanged(NSNotification *note, NSString *album) {
    if (!SGAlbumCoverMotionChanged(note)) return NO;
    if (note.object) return [note.object isEqual:album];
    NSArray *albums = note.userInfo[SGAlbumCoverChangedURIsKey];
    return !albums || [albums containsObject:album];
}

static BOOL scrollMoving(UIScrollView *scroll) {
    UIGestureRecognizerState state = scroll.panGestureRecognizer.state;
    return scroll.dragging || scroll.decelerating || state == UIGestureRecognizerStateBegan || state == UIGestureRecognizerStateChanged;
}

static BOOL front(UIView *view, CGRect frame, BOOL bar) {
    UIWindow *window = view.window;
    if (!window.isKeyWindow || (window.windowScene && window.windowScene.activationState != UISceneActivationStateForegroundActive) ||
        CGRectIsEmpty(CGRectIntersection(SGRVisibleRectInWindow(view), [view convertRect:frame toView:window]))) return NO;
    UIViewController *page = window.rootViewController.presentedViewController;
    while (page.presentedViewController) page = page.presentedViewController;
    if (page && ![view isDescendantOfView:page.viewIfLoaded] &&
        (!bar || CGRectIntersectsRect([view convertRect:frame toView:window], SGRVisibleRectInWindow(page.viewIfLoaded)))) return NO;
    if (bar) return YES;
    for (UIResponder *r = view; r; r = r.nextResponder) {
        if ([r isKindOfClass:UINavigationController.class] && ![view isDescendantOfView:((UINavigationController *)r).topViewController.viewIfLoaded]) return NO;
        if ([r isKindOfClass:UITabBarController.class] && ![view isDescendantOfView:((UITabBarController *)r).selectedViewController.viewIfLoaded]) return NO;
    }
    return YES;
}

@interface SGRReleaseSignal : NSObject
@property(nonatomic, copy) dispatch_block_t released;
@end
@implementation SGRReleaseSignal
- (void)dealloc { if (_released) dispatch_async(dispatch_get_main_queue(), _released); }
@end

@interface SGRPlayerAppearanceClaim : NSObject
@property(nonatomic, weak) id<UIViewControllerTransitionCoordinator> coordinator;
@property(nonatomic) BOOL settled, visible, appearing;
@end
@implementation SGRPlayerAppearanceClaim
@end

static char kReady, kStatus, kScroll, kHierarchy, kClaim, kAppearance, kRetired, kScrollOwner, kBarTree;

static void observeScrollEnd(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        SEL selector = NSSelectorFromString(@"_scrollViewDidEndDecelerating");
        Method method = class_getInstanceMethod(UIScrollView.class, selector);
        if (method && method_getNumberOfArguments(method) == 2 && method_getTypeEncoding(method)[0] == 'v') {
            IMP original = method_getImplementation(method);
            method_setImplementation(method, imp_implementationWithBlock(^(UIScrollView *view) {
                ((void (*)(id, SEL))original)(view, selector);
                [(SGRAnimatedCovers *)objc_getAssociatedObject(view, &kScrollOwner) changed];
            }));
        }
    });
}

@implementation SGRAnimatedCovers {
    NSHashTable<UIView *> *_hosts;
    NSMapTable<UIImageView *, UIView *> *_imageRows;
    NSMapTable<UIView *, SGRExtraSlot *> *_slots;
    NSHashTable *_claims;
    NSHashTable<UIScrollView *> *_scrolls;
    __weak AVQueuePlayer *_retiring;
    __weak UIView *_barCard;
    NSHashTable<CALayer *> *_barLayers;
    BOOL _enabled, _inactive, _scheduled, _barScheduled, _scrollsDirty;
    NSArray *_sources;
    NSUInteger _generation;
    SGRExtraSlot *_slot;
    SGRExtraSlot *_candidate;
    NSNumber *_revision, *_candidateRevision;
    SGMotionTicket *_pending;
    NSURL *_lease;
    AVQueuePlayer *_player;
    AVPlayerLooper *_loop;
    AVPlayerLayer *_layer;
    __weak UIView *_barShape;
    BOOL (^_barAdmission)(void);
    __weak UIImageView *_barImage;
    NSString *_track, *_album;
    NSSet *_keys;
    NSURL *_resolved;
    NSString *_resolvedTrack, *_resolvedAlbum, *_resolvedSource;
}
+ (instancetype)shared {
    static SGRAnimatedCovers *arbiter;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ if (SGRedesignedUI()) arbiter = [self new]; });
    return arbiter;
}
- (instancetype)init {
    if (!(self = [super init])) return nil;
    _hosts = [NSHashTable weakObjectsHashTable];
    _imageRows = [NSMapTable weakToWeakObjectsMapTable];
    _slots = [NSMapTable weakToStrongObjectsMapTable];
    _claims = [NSHashTable weakObjectsHashTable];
    _scrolls = [NSHashTable weakObjectsHashTable];
    _enabled = SGFlag(SGRKeyAnimatedCoversEverywhere, NO);
    if (_enabled) _sources = SGMotionSourceOrder();
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    for (NSString *name in @[SGRExtraCoverPreferencesChanged, SGOptimizedModeDidChange, NSUserDefaultsDidChangeNotification,
            SGAlbumCoverChanged, SGAlbumCoverPosterDidAppear, SGMotionLocalAvailabilityChanged, UIApplicationWillResignActiveNotification,
            UIApplicationDidEnterBackgroundNotification, UIApplicationDidBecomeActiveNotification,
            NSProcessInfoPowerStateDidChangeNotification, NSProcessInfoThermalStateDidChangeNotification,
            UIAccessibilityReduceMotionStatusDidChangeNotification, UIAccessibilityVideoAutoplayStatusDidChangeNotification,
            UISceneDidActivateNotification, UISceneWillDeactivateNotification, UIWindowDidBecomeKeyNotification, UIWindowDidResignKeyNotification]) {
        [center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            onMain(^{ [self notification:note]; });
        }];
    }
    return self;
}
- (void)notification:(NSNotification *)note {
    NSString *name = note.name;
    if ([name isEqual:SGAlbumCoverPosterDidAppear]) {
        if (_layer && note.object == _slot.parent) [_slot.parent.layer addSublayer:_layer];
        if (_enabled && note.object == _barImage) [self bindBar];
        return;
    }
    BOOL changedSetting = _enabled != SGFlag(SGRKeyAnimatedCoversEverywhere, NO);
    if (changedSetting) {
        _enabled = !_enabled;
        _sources = _enabled ? SGMotionSourceOrder() : nil;
    }
    if ([name isEqual:UIApplicationDidBecomeActiveNotification]) _inactive = NO;
    if ([name isEqual:UIApplicationWillResignActiveNotification] || [name isEqual:UIApplicationDidEnterBackgroundNotification]) _inactive = YES;
    if (_resolved && [name isEqual:SGAlbumCoverChanged] && motionChanged(note, _resolvedAlbum)) _resolved = nil;
    if (!_enabled) {
        if (changedSetting) {
            [self revoke];
            for (SGRExtraSlot *slot in _slots.objectEnumerator) SGRObserveVisibilityForKey(slot.parent, &kHierarchy, nil);
            [_slots removeAllObjects];
            [_imageRows removeAllObjects];
            [_hosts removeAllObjects];
            _scrollsDirty = YES;
            [self bindScrolls];
            [self detachBarSignal];
            [self bindBarLayers];
        }
        return;
    }
    if ([name isEqual:SGMotionLocalAvailabilityChanged] && !note.object) {
        [self revoke];
    }
    if ([name isEqual:SGAlbumCoverChanged] || [name isEqual:SGMotionLocalAvailabilityChanged] || changedSetting ||
        [name isEqual:NSUserDefaultsDidChangeNotification]) {
        if ([name isEqual:NSUserDefaultsDidChangeNotification] && !changedSetting) {
            NSArray *order = SGMotionSourceOrder();
            if ([_sources isEqual:order]) { [self changed]; return; }
            _sources = order.copy;
            [self revoke];
        }
        for (SGRExtraSlot *slot in _slots.objectEnumerator)
            if (![name isEqual:SGAlbumCoverChanged] || motionChanged(note, slot.album)) slot.missed = NO;
        if (changedSetting || [name isEqual:SGAlbumCoverChanged]) {
            if (changedSetting) {
                for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) if ([scene isKindOfClass:UIWindowScene.class]) {
                    for (UIWindow *window in ((UIWindowScene *)scene).windows)
                        if (window.isKeyWindow) [self refreshCells:window];
                }
            }
            for (UIView *host in _hosts) [host setNeedsLayout];
            [self bindBar];
        }
    }
    [self changed];
}
- (void)refreshCells:(UIView *)view {
    if (view.hidden || view.alpha <= 0) return;
    if ([view isKindOfClass:UICollectionViewCell.class] || [view isKindOfClass:UITableViewCell.class]) [view setNeedsLayout];
    for (UIView *child in view.subviews) [self refreshCells:child];
}
- (BOOL)watch:(UIView *)owner {
    if (!_enabled) return NO;
    if (owner) [_hosts addObject:owner];
    return YES;
}
- (BOOL)allowed {
    return _enabled && !_inactive && !_claims.allObjects.count &&
        UIApplication.sharedApplication.applicationState == UIApplicationStateActive &&
        !UIAccessibilityIsReduceMotionEnabled() && UIAccessibilityIsVideoAutoplayEnabled() &&
        !SGRMotionHeldForPowerOrHeat() && !SGOptimizedModeActive();
}
- (BOOL)eligible:(SGRExtraSlot *)slot {
    if (!slot.owner || [_slots objectForKey:slot.owner] != slot) return NO;
    for (UIView *v = slot.parent; v; v = v.superview)
        if ([v isKindOfClass:UIScrollView.class] && scrollMoving((id)v)) return NO;
    return front(slot.parent, slot.frame, slot.bar) && slot.valid();
}
- (BOOL)current:(SGRExtraSlot *)slot revision:(NSNumber *)revision {
    if (![self allowed] || ![self eligible:slot]) return NO;
    NSNumber *now = SGAlbumCoverGeneration(slot.album);
    return now == revision || [now isEqual:revision];
}
- (void)cancelRead {
    ++_generation;
    [_pending cancel]; _pending = nil;
    _candidate = nil; _candidateRevision = nil;
}
- (void)dispose {
    @autoreleasepool {
        if (_player) _retiring = _player;
        [_layer removeObserver:self forKeyPath:@"readyForDisplay" context:&kReady];
        [_loop removeObserver:self forKeyPath:@"status" context:&kStatus];
        [_player pause];
        [_loop disableLooping];
        _loop = nil;
        _layer.player = nil;
        [_layer removeFromSuperlayer];
        [_player removeAllItems];
        _layer = nil; _player = nil;
        _lease = nil; _slot = nil; _revision = nil;
    }
}
- (void)revoke { [self cancelRead]; [self dispose]; }
- (BOOL)mayPlayOnceIn:(UIView *)view replacing:(id)owner {
    if (_slot || _candidate || _retiring) return NO;
    for (id claim in _claims) if (claim != owner) return NO;
    return front(view, view.bounds, NO);
}
- (void)claim:(id)owner active:(BOOL)active {
    if (!owner || [_claims containsObject:owner] == active) return;
    if (active) {
        [_claims addObject:owner];
        if (_slot || _candidate) [self revoke];
        [self signalRelease:owner key:&kClaim];
        [NSNotificationCenter.defaultCenter postNotificationName:SGRExtraCoverClaimed object:owner];
    } else {
        [_claims removeObject:owner];
        ((SGRReleaseSignal *)objc_getAssociatedObject(owner, &kClaim)).released = nil;
        objc_setAssociatedObject(owner, &kClaim, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [self changed];
}
- (void)signalRelease:(id)owner key:(const void *)key {
    SGRReleaseSignal *signal = [SGRReleaseSignal new];
    __weak typeof(self) weakSelf = self;
    signal.released = ^{ [weakSelf changed]; };
    objc_setAssociatedObject(owner, key, signal, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)playerWillChange:(UIViewController *)unit opening:(BOOL)opening {
    [self claim:unit active:YES];
    id<UIViewControllerTransitionCoordinator> coordinator = unit.transitionCoordinator;
    SGRPlayerAppearanceClaim *state = objc_getAssociatedObject(unit, &kAppearance);
    if (coordinator && state.coordinator == coordinator) {
        state.appearing = opening;
        return;
    }
    state = [SGRPlayerAppearanceClaim new];
    state.appearing = opening;
    state.coordinator = coordinator;
    objc_setAssociatedObject(unit, &kAppearance, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!coordinator) return;
    [self claim:state active:YES];
    __weak UIViewController *owner = unit;
    BOOL registered = [coordinator animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> context) {
        if (owner && objc_getAssociatedObject(owner, &kAppearance) == state) {
            BOOL visible = state.settled ? state.visible :
                (opening != context.isCancelled || !CGRectIsEmpty(SGRVisibleRectInWindow(owner.viewIfLoaded)));
            [self claim:owner active:visible];
            state.coordinator = nil;
        }
        [self claim:state active:NO];
    }];
    if (!registered) [self claim:state active:NO];
}
- (void)playerDidChange:(UIViewController *)unit visible:(BOOL)visible {
    SGRPlayerAppearanceClaim *state = objc_getAssociatedObject(unit, &kAppearance);
    if (!visible && state.appearing && unit.viewIfLoaded.window) return;
    state.settled = YES;
    state.visible = visible;
    [self claim:unit active:visible];
}
- (void)hierarchyChanged {
    _scrollsDirty = YES;
    [self changed];
}
- (void)forget:(UIView *)owner {
    if (!owner || ![_slots objectForKey:owner]) return;
    SGRObserveVisibilityForKey([_slots objectForKey:owner].parent, &kHierarchy, nil);
    [_slots removeObjectForKey:owner];
    _scrollsDirty = YES;
    [self changed];
}
- (void)bind:(UIView *)owner parent:(UIView *)parent frame:(CGRect)frame radius:(CGFloat)radius
       album:(NSString *)album occurrence:(id)occurrence bar:(BOOL)bar valid:(BOOL (^)(void))valid {
    if (!_enabled || !owner) return;
    if (!parent || !occurrence || !SGSpotifyValidURI(album, @"album") || CGRectIsEmpty(frame)) { [self forget:owner]; return; }
    SGRExtraSlot *slot = [_slots objectForKey:owner];
    BOOL parentChanged = !slot || slot.parent != parent;
    if (parentChanged || ![slot.album isEqual:album] || ![slot.occurrence isEqual:occurrence]) {
        if (slot.parent != parent && slot.parent) SGRObserveVisibilityForKey(slot.parent, &kHierarchy, nil);
        slot = [SGRExtraSlot new];
        slot.owner = owner; slot.parent = parent; slot.bar = bar; slot.album = album; slot.occurrence = occurrence;
        [_slots setObject:slot forKey:owner];
        __weak typeof(self) weakSelf = self;
        SGRObserveVisibilityForKey(parent, &kHierarchy, ^{ [weakSelf hierarchyChanged]; });
        if (parentChanged) _scrollsDirty = YES;
    }
    slot.frame = frame; slot.radius = radius; slot.valid = valid;
    if (slot == _slot && _layer) [self place];
    [self changed];
}
- (void)place {
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    _layer.frame = _slot.frame;
    _layer.cornerRadius = _slot.radius;
    _layer.cornerCurve = (_slot.bar ? _barShape : _slot.parent).layer.cornerCurve;
    [CATransaction commit];
}
- (void)changed {
    if (_candidate && ![self current:_candidate revision:_candidateRevision]) [self cancelRead];
    if (_slot && ![self current:_slot revision:_revision]) [self dispose];
    if (!_enabled || _scheduled) return;
    _scheduled = YES;
    dispatch_async(dispatch_get_main_queue(), ^{ self->_scheduled = NO; [self elect]; });
}
- (void)bindScrolls {
    _scrollsDirty = NO;
    NSHashTable *wanted = [NSHashTable weakObjectsHashTable];
    for (SGRExtraSlot *slot in _slots.objectEnumerator)
        for (UIView *v = slot.parent.window ? slot.parent : nil; v; v = v.superview)
            if ([v isKindOfClass:UIScrollView.class]) [wanted addObject:v];
    for (UIScrollView *v in _scrolls) if (![wanted containsObject:v]) {
        [v removeObserver:self forKeyPath:@"contentOffset" context:&kScroll];
        [v.panGestureRecognizer removeObserver:self forKeyPath:@"state" context:&kScroll];
        objc_setAssociatedObject(v, &kScrollOwner, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    for (UIScrollView *v in wanted) if (![_scrolls containsObject:v]) {
        [v addObserver:self forKeyPath:@"contentOffset" options:0 context:&kScroll];
        observeScrollEnd();
        [v.panGestureRecognizer addObserver:self forKeyPath:@"state" options:0 context:&kScroll];
        objc_setAssociatedObject(v, &kScrollOwner, self, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    _scrolls = wanted;
}
- (void)elect {
    if (_scrollsDirty) [self bindScrolls];
    if (![self allowed]) { if (_slot || _candidate) [self revoke]; return; }
    if (_retiring) return;
    if (_slot && ![self current:_slot revision:_revision]) [self dispose];
    SGRExtraSlot *winner = nil;
    for (SGRExtraSlot *s in _slots.objectEnumerator) {
        if (s.missed || ![self eligible:s]) continue;
        if (s.bar) { winner = s; break; }
        if (_slot == s || (!winner || (winner != _slot && [self before:s other:winner]))) winner = s;
    }
    if (_candidate && winner == _candidate && [self current:_candidate revision:_candidateRevision]) return;
    if (_candidate) [self cancelRead];
    if (winner == _slot || !winner) return;
    _candidate = winner; _candidateRevision = SGAlbumCoverGeneration(winner.album);
    NSUInteger generation = _generation;
    NSURL *resolved = winner.bar && _resolved && [_track isEqual:_resolvedTrack] && [winner.album isEqual:_resolvedAlbum] &&
        [_sources containsObject:_resolvedSource] ? _resolved : nil;
    _pending = SGAlbumCoverPeek(winner.album, resolved, ^(SGLocalCoverResult result, NSURL *file) {
        if (self->_generation != generation) return;
        self->_pending = nil;
        NSNumber *revision = self->_candidateRevision;
        self->_candidate = nil; self->_candidateRevision = nil;
        if (![self current:winner revision:revision]) { [self changed]; return; }
        if (!file) { winner.missed = YES; [self changed]; return; }
        [self dispose];
        if (self->_retiring) return;
        self->_slot = winner; self->_revision = revision;
        [self prepare:file];
    });
}
- (BOOL)before:(SGRExtraSlot *)s other:(SGRExtraSlot *)other {
    CGRect a = [s.parent convertRect:s.frame toView:s.parent.window], b = [other.parent convertRect:other.frame toView:other.parent.window];
    if (CGRectGetMinY(a) != CGRectGetMinY(b)) return CGRectGetMinY(a) < CGRectGetMinY(b);
    return s.parent.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft ?
        CGRectGetMaxX(a) > CGRectGetMaxX(b) : CGRectGetMinX(a) < CGRectGetMinX(b);
}
- (void)prepare:(NSURL *)file {
    _lease = file;
    _player = [AVQueuePlayer new]; _player.muted = YES; _player.volume = 0;
    [self signalRelease:_player key:&kRetired];
    _player.preventsDisplaySleepDuringVideoPlayback = NO;
    _loop = [[AVPlayerLooper alloc] initWithPlayer:_player templateItem:[AVPlayerItem playerItemWithURL:file] timeRange:kCMTimeRangeInvalid];
    _layer = [AVPlayerLayer playerLayerWithPlayer:_player];
    _layer.videoGravity = AVLayerVideoGravityResizeAspectFill;
    _layer.hidden = _layer.masksToBounds = YES;
    [self place];
    [_slot.parent.layer addSublayer:_layer];
    [_loop addObserver:self forKeyPath:@"status" options:0 context:&kStatus];
    [_layer addObserver:self forKeyPath:@"readyForDisplay" options:0 context:&kReady];
    [self ready];
}
- (void)ready {
    if (!_slot) return;
    if (![self current:_slot revision:_revision] || _loop.status == AVPlayerLooperStatusFailed) {
        if (_loop.status == AVPlayerLooperStatusFailed) _slot.missed = YES;
        [self revoke]; [self changed]; return;
    }
    if (_layer.readyForDisplay) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        _layer.hidden = NO;
        [CATransaction commit];
        [_player play];
    }
}
- (void)scheduleBarBind {
    if (_barScheduled) return;
    _barScheduled = YES;
    dispatch_async(dispatch_get_main_queue(), ^{
        self->_barScheduled = NO;
        [self bindBar];
    });
}
- (void)observeValueForKeyPath:(NSString *)key ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &kScroll) { onMain(^{ [self changed]; }); return; }
    if (context == &kBarTree) {
        if (NSThread.isMainThread) [self scheduleBarBind];
        else dispatch_async(dispatch_get_main_queue(), ^{ [self bindBar]; });
        return;
    }
    if (context == &kReady || context == &kStatus) {
        __weak typeof(self) weakSelf = self;
        __weak id weakSource = object;
        dispatch_async(dispatch_get_main_queue(), ^{
            SGRAnimatedCovers *arbiter = weakSelf;
            id source = weakSource;
            if (arbiter && source && (source == arbiter->_layer || source == arbiter->_loop)) [arbiter ready];
        });
    }
}
static void collectLayers(CALayer *layer, CALayer *except, NSHashTable *result) {
    if (!layer || layer == except) return;
    [result addObject:layer];
    if (![layer isKindOfClass:AVPlayerLayer.class])
        for (CALayer *child in layer.sublayers) collectLayers(child, except, result);
}
static NSArray<NSString *> *barLayerKeys(CALayer *layer) {
    return [layer isKindOfClass:AVPlayerLayer.class] ? @[@"hidden", @"opacity"] : @[@"sublayers", @"hidden", @"opacity"];
}
- (void)detachBarSignal {
    UIView *card = _barCard;
    ((SGRReleaseSignal *)objc_getAssociatedObject(card, &kBarTree)).released = nil;
    objc_setAssociatedObject(card, &kBarTree, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)bindBarLayers {
    UIView *card = _enabled ? _barCard : nil;
    if (card && !objc_getAssociatedObject(card, &kBarTree)) {
        SGRReleaseSignal *signal = [SGRReleaseSignal new];
        __weak typeof(self) weakSelf = self;
        signal.released = ^{ [weakSelf bindBar]; };
        objc_setAssociatedObject(card, &kBarTree, signal, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSHashTable *wanted = [NSHashTable hashTableWithOptions:NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPointerPersonality];
    collectLayers(card.layer, _layer, wanted);
    for (CALayer *layer in _barLayers) if (![wanted containsObject:layer])
        for (NSString *key in barLayerKeys(layer)) [layer removeObserver:self forKeyPath:key context:&kBarTree];
    for (CALayer *layer in wanted) if (![_barLayers containsObject:layer])
        for (NSString *key in barLayerKeys(layer)) [layer addObserver:self forKeyPath:key options:0 context:&kBarTree];
    _barLayers = wanted;
}
- (void)barCard:(UIView *)card shape:(UIView *)shape admission:(BOOL (^)(void))admission {
    if (_barCard != card) [self detachBarSignal];
    _barCard = card;
    _barShape = shape;
    _barAdmission = admission;
    [self bindBar];
}
- (BOOL)hasOtherVideo:(CALayer *)layer {
    if (!layer || layer == _layer || layer.hidden || layer.opacity <= 0) return NO;
    if ([layer isKindOfClass:AVPlayerLayer.class]) return YES;
    for (CALayer *child in layer.sublayers) if ([self hasOtherVideo:child]) return YES;
    return NO;
}
- (void)barImage:(UIImageView *)image track:(NSString *)track album:(NSString *)album keys:(NSSet *)keys {
    if (![_track isEqual:track] || ![_album isEqual:album]) _resolved = nil;
    if (image != _barImage) [self forget:_barImage];
    _barImage = image; _track = track; _album = album; _keys = keys;
    [self bindBar];
}
- (void)resolved:(NSURL *)file source:(NSString *)source track:(NSString *)track album:(NSString *)album {
    if (!_enabled || !file || ![_track isEqual:track] || ![_album isEqual:album] || SGAlbumCoverPeekRecord(album)) return;
    NSURL *address = SGMotionHandoffAddress(file);
    if (!address || ([_resolved isEqual:address] && [_resolvedSource isEqual:source])) return;
    if (_candidate.bar) [self cancelRead];
    _resolved = address;
    _resolvedTrack = track.copy; _resolvedAlbum = album.copy; _resolvedSource = source.copy;
    [_slots objectForKey:_barImage].missed = NO;
    [self changed];
}
- (BOOL)barValid {
    if (!_barShape || !_barAdmission || !_barAdmission()) return NO;
    NSUInteger shown = 0;
    for (UIView *sibling in _barImage.superview.subviews) {
        if ([sibling isKindOfClass:UIImageView.class] && !sibling.hidden && sibling.alpha > 0 &&
            ![sibling conformsToProtocol:@protocol(SGAlbumCoverPresentation)]) shown++;
    }
    if (shown != 1) return NO;
    NSString *key = SGAlbumCoverDigest(_barImage.image);
    return [_barImage isDescendantOfView:_barShape] &&
        ((key && [_keys containsObject:key]) || SGAlbumCoverShowsSelection(_barImage, _track, _album));
}
- (void)bindBar {
    if (!_enabled) return;
    [self bindBarLayers];
    if (![self barValid]) { [self forget:_barImage]; return; }
    [self bind:_barImage parent:_barImage frame:_barImage.bounds radius:_barShape.layer.cornerRadius
         album:_album occurrence:_track bar:YES valid:^BOOL { return [self barValid]; }];
}
static UIImageView *artImage(UIView *v) {
    if ([v conformsToProtocol:@protocol(SGAlbumCoverPresentation)]) return nil;
    if ([v isKindOfClass:UIImageView.class]) return (id)v;
    for (UIView *sub in v.subviews) { UIImageView *found = artImage(sub); if (found) return found; }
    return nil;
}
- (void)libraryRow:(UIView *)cell artwork:(UIView *)art {
    if (![self watch:cell]) return;
    UIView *row = art;
    while (row && ![row.accessibilityIdentifier isEqual:@"Album.Row.Library"] && row != cell) row = row.superview;
    BOOL albumRow = [row.accessibilityIdentifier isEqual:@"Album.Row.Library"];
    [self list:cell art:albumRow ? art : nil albumRow:albumRow track:nil valid:nil];
}
- (void)trackRow:(UIView *)cell artwork:(UIView *)art track:(NSString *)track valid:(BOOL (^)(void))valid {
    if ([self watch:cell]) [self list:cell art:art albumRow:NO track:track valid:valid];
}
static id itemOf(UIView *cell) {
    if (![cell isKindOfClass:UICollectionViewCell.class]) return nil;
    UIView *v = cell.superview;
    while (v && ![v isKindOfClass:UICollectionView.class]) v = v.superview;
    UICollectionView *list = (id)v;
    id source = list.dataSource;
    if (![source isKindOfClass:UICollectionViewDiffableDataSource.class]) return nil;
    NSIndexPath *path = [list indexPathForCell:(id)cell];
    return path ? [(UICollectionViewDiffableDataSource *)source itemIdentifierForIndexPath:path] : nil;
}
static NSString *itemURI(id item) {
    return SGURIString([item respondsToSelector:@selector(URI)] ? [item URI] : item);
}
static NSString *modelAlbum(id item, NSString *uri, NSString *track, BOOL albumRow) {
    if (!albumRow && [item respondsToSelector:@selector(URI)]) {
        if ([item respondsToSelector:@selector(metadata)] && SGSpotifyValidURI(uri, @"track")) return SGTrackAlbumURI(item);
        uri = SGURIString(item);
    }
    if (SGSpotifyValidURI(uri, @"album")) return uri;
    if (albumRow) return nil;
    NSString *song = track ?: uri;
    if (!SGSpotifyValidURI(song, @"track")) return nil;
    SPTPlayerTrack *playing = SGPlayerState().track;
    return [song isEqual:SGURIString(playing.URI)] ? SGTrackAlbumURI(playing) : nil;
}
- (void)list:(UIView *)cell art:(UIView *)art albumRow:(BOOL)albumRow track:(NSString *)track valid:(BOOL (^)(void))valid {
    UIImageView *image = artImage(art);
    if (image) [_imageRows setObject:cell forKey:image];
    if (!image || CGRectIsEmpty(SGRVisibleRectInWindow(image))) { [self forget:cell]; return; }
    id item = itemOf(cell);
    NSString *uri = itemURI(item);
    NSString *album = modelAlbum(item, uri, track, albumRow);
    NSString *key = nil;
    if (!album && albumRow && ![uri hasPrefix:@"spotify:"]) {
        key = SGAlbumCoverDigest(image.image);
        album = SGAlbumCoverUniqueAlbum(key);
    }
    __weak UIView *weakCell = cell;
    __weak UIView *weakArt = art;
    __weak UIImageView *weakImage = image;
    [self bind:cell parent:image frame:image.bounds radius:art.layer.cornerRadius album:album occurrence:item ?: track ?: key bar:NO valid:^BOOL {
        if (artImage(weakArt) != weakImage || ![weakImage isDescendantOfView:weakCell] || (valid && !valid())) return NO;
        id current = itemOf(weakCell);
        if (current != item && ![current isEqual:item]) return NO;
        NSString *liveURI = itemURI(current);
        if (!key) return [modelAlbum(current, liveURI, track, albumRow) isEqual:album];
        if ([liveURI hasPrefix:@"spotify:"]) return NO;
        for (UIView *v = weakImage; v; v = v.superview) {
            if ([v.accessibilityIdentifier isEqual:@"Album.Row.Library"])
                return [SGAlbumCoverDigest(weakImage.image) isEqual:key] && [SGAlbumCoverUniqueAlbum(key) isEqual:album];
            if (v == weakCell) break;
        }
        return NO;
    }];
}
- (void)imageChanged:(UIImageView *)image {
    if (!_enabled) return;
    UIView *row = [_imageRows objectForKey:image];
    if (row) { [row setNeedsLayout]; [self changed]; }
    if (image == _barImage) [self bindBar];
}
@end
