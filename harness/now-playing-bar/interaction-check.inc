#import "../harness-wait.h"
#import "../tabbar/tint-pixel.h"
#import "Shared/Player/PlayerEvents.h"
#import "Shared/Haptics/Haptics.h"
#import "Shared/Gestures/Gestures.h"
#import "Shared/Player/SGLastTrack.h"
#import "Redesigned/Player/PlayerTrackMotion.h"
#import "Shared/AnimatedArtwork/SGAlbumCovers.h"
#import <objc/runtime.h>

@interface BarCoordinator : NSObject
@property(nonatomic, copy) void (^completion)(id);
@property(nonatomic, getter=isCancelled) BOOL cancelled;
@end
@implementation BarCoordinator
- (BOOL)initiallyInteractive { return YES; }
- (NSTimeInterval)transitionDuration { return 0.4; }
- (BOOL)animateAlongsideTransition:(void (^)(id))animation completion:(void (^)(id))completion {
    self.completion = completion;
    return YES;
}
@end

@interface _TtC21NowPlaying_ScrollImpl27NPVBackgroundViewController : UIViewController
@property(nonatomic, strong) BarCoordinator *driver;
@end
@implementation _TtC21NowPlaying_ScrollImpl27NPVBackgroundViewController
- (id<UIViewControllerTransitionCoordinator>)transitionCoordinator { return (id)self.driver; }
@end

@interface JamAttachmentsImplHat : UIView @end
@implementation JamAttachmentsImplHat @end

static void checkBarTransitions(void) {
    UIWindow *window = [(id)UIApplication.sharedApplication.delegate window];
    CGRect bounds = CGRectMake(0, 0, 390, 844), slot = CGRectMake(91, 736, 208, 56);
    __block SGRBarVisualState state = {.phase = SGRBarInline};
    HARNESS_CHECK(SGRBarValidSlot(state, slot, bounds, YES));
    HARNESS_CHECK(!SGRBarValidSlot(state, CGRectMake(91, 736, 99, 56), bounds, YES));
    HARNESS_CHECK(!SGRBarValidSlot(state, CGRectOffset(slot, 0, 56), bounds, YES));
    HARNESS_CHECK(!SGRBarValidSlot(state, CGRectOffset(slot, -92, 0), bounds, YES));

    UIViewController *container = [UIViewController new], *child = [UIViewController new];
    [container addChildViewController:child];
    container.view.frame = CGRectMake(0, 0, 390, 56);
    child.view.frame = container.view.bounds;
    [container.view addSubview:child.view];
    [window.rootViewController.view addSubview:container.view];
    sg_container = container;
    sg_capsule = NO;
    child.view.translatesAutoresizingMaskIntoConstraints = NO;
    [child.view.leadingAnchor constraintEqualToAnchor:container.view.leadingAnchor].active = YES;
    HARNESS_CHECK(!SGRNowPlayingInlineHeight(window));
    [child.view.trailingAnchor constraintEqualToAnchor:container.view.trailingAnchor].active = YES;
    HARNESS_CHECK(SGRNowPlayingInlineHeight(window) == 56);
    JamAttachmentsImplHat *strip = [[JamAttachmentsImplHat alloc] initWithFrame:CGRectMake(0, 0, 390, 44)];
    [child.view addSubview:strip];
    HARNESS_CHECK(!SGRNowPlayingInlineHeight(window));
    [container.view removeFromSuperview];
    sg_container = nil;

    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    NSMutableArray *tokens = [NSMutableArray array];
    for (NSString *name in @[SGPlayerTransitionNotification, SGPlayerTransitionEndedNotification]) {
        [tokens addObject:[center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            SGRBarReceivePlayer(&state, [note.userInfo[@"generation"] unsignedIntegerValue],
                [note.userInfo[@"open"] boolValue], [name isEqual:SGPlayerTransitionEndedNotification], slot);
        }]];
    }
    _TtC21NowPlaying_ScrollImpl27NPVBackgroundViewController *player = [_TtC21NowPlaying_ScrollImpl27NPVBackgroundViewController new];
    BarCoordinator *drag = [BarCoordinator new];
    player.driver = drag;
    [player viewWillAppear:YES];
    HARNESS_CHECK(state.phase == SGRBarPresenting && SGRBarPlacement(state) == SGRBarInline);
    drag.cancelled = YES;
    [player viewWillDisappear:YES];
    drag.completion(drag);
    HARNESS_CHECK(state.phase == SGRBarInline && CGRectEqualToRect(state.slotInWindow, slot));

    [player viewWillAppear:NO];
    HARNESS_CHECK(state.phase == SGRBarPresented && SGRBarValidSlot(state, slot, bounds, NO));
    player.driver = [BarCoordinator new];
    [player viewWillDisappear:YES];
    HARNESS_CHECK(state.phase == SGRBarDismissing);
    HARNESS_CHECK(!SGRBarValidSlot(state, slot, CGRectMake(0, 0, 375, 700), NO));
    HARNESS_CHECK(!SGRBarValidSlot(state, CGRectMake(91, 605, 193, 56), CGRectMake(0, 0, 375, 700), NO));
    player.driver.completion(player.driver);
    puts("PASS stale and offscreen covered slots rejected before dismissal completion");

    BarCoordinator *open = [BarCoordinator new], *reverse = [BarCoordinator new];
    player.driver = open;
    [player viewWillAppear:YES];
    player.driver = reverse;
    [player viewWillDisappear:YES];
    open.completion(open);
    HARNESS_CHECK(state.phase == SGRBarDismissing);
    SGRBarPlace(&state, SGRBarExpanded);
    reverse.completion(reverse);
    HARNESS_CHECK(state.phase == SGRBarExpanded);
    [player viewWillAppear:NO];
    HARNESS_CHECK(state.phase == SGRBarPresented);
    [player viewWillDisappear:NO];
    HARNESS_CHECK(state.phase == SGRBarExpanded);
    for (id token in tokens) [center removeObserver:token];
    puts("PASS bar slots, interactive cancellation, fast reverse and changed destination");
}

static NSMutableArray<NSNumber *> *feedback;
static NSMutableDictionary<NSString *, id> *pendingArtwork;
static CFTimeInterval fixtureTime = 1;
CFTimeInterval SGBarFixtureClock(void) { return fixtureTime; }

static char digestKey;
static UIImage *picture(UIColor *color, NSString *digest) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 2;
    format.opaque = YES;
    UIImage *image = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(40, 40) format:format]
        imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [color setFill];
            [context fillRect:CGRectMake(0, 0, 40, 40)];
        }];
    HARNESS_CHECK(image.CGImage);
    objc_setAssociatedObject(image, &digestKey, digest, OBJC_ASSOCIATION_COPY_NONATOMIC);
    return image;
}

NSString *SGAlbumCoverDigest(UIImage *image) { return objc_getAssociatedObject(image, &digestKey); }
NSArray<NSString *> *SGAlbumCoverMetadataKeys(NSDictionary *metadata) {
    return metadata[@"image_url"] ? @[metadata[@"image_url"]] : @[];
}
static __weak UIImageView *customHost;
BOOL SGAlbumCoverShowsSelection(UIImageView *host, NSString *owner, NSString *album) {
    return host == customHost && [owner isEqual:@"spotify:track:next"] && [album isEqual:@"spotify:album:custom"];
}

@interface HarnessPoster : UIImageView <SGAlbumCoverPresentation> @end
@implementation HarnessPoster @end
void SGGestureSetObserver(void (^observer)(SGGestureAction)) {}
void SGPlayFeedback(SGFeedback kind) { [feedback addObject:@(kind)]; }
void SGPrepareFeedback(SGFeedback kind) {}
SGShownTrack *SGShownTrackUpcoming(SPTPlayerTrack *track) { return (id)track; }
void SGShownTrackArtwork(SGShownTrack *shown, void (^done)(UIImage *)) {
    pendingArtwork[((SPTPlayerTrack *)(id)shown).trackTitle] = [done copy];
}

@interface HarnessPagePan : UIPanGestureRecognizer
@property(nonatomic, weak) id receiver;
@property(nonatomic) SEL action;
@property(nonatomic) UIGestureRecognizerState phase;
@property(nonatomic) CGPoint finger;
@property(nonatomic) NSUInteger frames;
@end
@implementation HarnessPagePan
- (void)frame:(CADisplayLink *)link { self.frames++; }
- (void)advanceFrame {
    self.frames = 0;
    CADisplayLink *link = [CADisplayLink displayLinkWithTarget:self selector:@selector(frame:)];
    [link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    HARNESS_AWAIT(self.frames >= 2);
    [link invalidate];
}
- (void)addTarget:(id)target action:(SEL)action { self.receiver = target; self.action = action; }
- (void)removeTarget:(id)target action:(SEL)action { self.receiver = nil; }
- (UIGestureRecognizerState)state { return self.phase; }
- (CGPoint)translationInView:(UIView *)view { return self.finger; }
- (CGPoint)velocityInView:(UIView *)view { return self.finger; }
- (void)send:(UIGestureRecognizerState)phase {
    self.phase = phase;
    if (self.receiver) [UIApplication.sharedApplication sendAction:self.action to:self.receiver from:self forEvent:nil];
}
@end

@interface _TtC18NowPlaying_BarImpl25InformationCollectionView : UIScrollView
@property(nonatomic, strong) HarnessPagePan *finger;
@property(nonatomic) BOOL moving;
@property(nonatomic) BOOL coasting;
@end
@implementation _TtC18NowPlaying_BarImpl25InformationCollectionView
- (UIPanGestureRecognizer *)panGestureRecognizer { return self.finger ?: super.panGestureRecognizer; }
- (BOOL)isTracking { return self.moving; }
- (BOOL)isDecelerating { return self.coasting; }
- (void)setContentOffset:(CGPoint)offset { [super setContentOffset:offset]; }
@end

static void playTintTrack(NSString *uri) {
    sg_state.track = makeTrack(@"Song", @"Artist");
    sg_state.track.URI = uri;
    for (id<SGPlayerStateObserver> observer in stateObservers.allObjects)
        [observer playerStateDidChange:sg_state];
}

static void checkArtworkTint(dispatch_block_t done) {
    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 348, 56)];
    container.traitOverrides.displayScale = 2;
    static char glassKey;
    UIVisualEffectView *pane = (id)SGGlassFor(container, &glassKey);
    pane.frame = container.bounds;
    sg_cardGlass = pane;
    sg_glassRadius = 24;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    sg_state = [SPTPlayerState new];
    coverOwner = @"spotify:track:A";
    playTintTrack(coverOwner);
    SGSetInt(SGRKeyMiniTintMode, 1);
    playingCover = picture(UIColor.redColor, @"A");
    [center postNotificationName:SGRKeyMiniTintMode object:nil];
    HarnessWhen(@"red cover tint", ^BOOL {
        BarPixel pixel = barPixel(pane.contentView.subviews.lastObject);
        return pixel.r > pixel.b;
    }, ^{
        NSString *local = @"spotify:local:artist:album:B:123";
        playTintTrack(local);
        HARNESS_CHECK(!pane.contentView.subviews.count);
        playTintTrack(coverOwner);
        playTintTrack(local);
        // A second request on the serial palette queue completes after A's now-stale callback.
        [SGRPalette tintForImage:playingCover surface:UIColor.blackColor strong:YES completion:^(UIColor *tint) {
            HARNESS_CHECK(tint && !pane.contentView.subviews.count);
            coverOwner = local;
            playingCover = picture(UIColor.greenColor, @"B");
            [center postNotificationName:SGRNowPlayingArtworkDidChangeNotification object:nil];
        }];
        HarnessWhen(@"replacement green cover tint", ^BOOL {
            BarPixel pixel = barPixel(pane.contentView.subviews.lastObject);
            return pixel.g > pixel.r;
        }, ^{
            playingCover = nil;
            coverOwner = nil;
            [center postNotificationName:SGRNowPlayingArtworkDidChangeNotification object:nil];
            HARNESS_CHECK(!pane.contentView.subviews.count);
            [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyMiniTintMode];
            SGPrefsChanged();
            sg_cardGlass = nil;
            puts("PASS retained and late previous-track artwork ignored; current artwork replacement and removal");
            done();
        });
    });
}

static void checkBrandTints(UIVisualEffectView *pane) {
    SGSetInt(SGRKeyAccent, 0xFF0000);
    SGRAccentPreferencesChanged();
    UIView *tab = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 300, 56)];
    tab.traitOverrides.displayScale = 2;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    for (NSNumber *number in @[@0x1ED760, @0x1DB954]) {
        NSInteger rgb = number.integerValue;
        CALayer *control = [CALayer layer];
        control.backgroundColor = SGColorRGB(rgb).CGColor;
        const CGFloat *components = CGColorGetComponents(control.backgroundColor);
        HARNESS_CHECK(components[0] > 0.8 && !components[1]);
        UIImageView *swatch = SGRBarTintSwatch(rgb);
        swatch.traitOverrides.displayScale = 2;
        BarPixel picked = barPixel(swatch);
        HARNESS_CHECK(picked.a == 255 && ((picked.r << 16) | (picked.g << 8) | picked.b) == rgb);
        SGSetInt(SGRKeyTabTint, rgb);
        SGSetInt(SGRKeyMiniTint, rgb);
        SGSetInt(SGRKeyMiniTintMode, 2);
        [center postNotificationName:SGRKeyMiniTintMode object:nil];
        for (NSNumber *solid in @[@NO, @YES]) {
            reducedTransparency = solid.boolValue;
            [center postNotificationName:UIAccessibilityReduceTransparencyStatusDidChangeNotification object:nil];
            SGRTintTabPane(tab, YES);
            UIView *copy = [[UIView alloc] initWithFrame:pane.bounds];
            copy.traitOverrides.displayScale = 2;
            SGRCopyBarFilm(pane, copy);
            for (UIView *surface in @[tab, pane.contentView, copy]) {
                BarPixel pixel = barPixel(surface.subviews.firstObject);
                HARNESS_CHECK(pixel.g > pixel.b && pixel.b > pixel.r && pixel.r > 0);
                HARNESS_CHECK(reducedTransparency ? pixel.a == 255 && pixel.g < 100 : pixel.a > 0 && pixel.a < 128);
            }
        }
    }
    reducedTransparency = NO;
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyTabTint];
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyAccent];
    SGRAccentPreferencesChanged();
    puts("PASS both brand greens survive red accent on tab, mini, stand-in and picker swatch");
}

static CGFloat blurOf(UIView *view) {
    return [[view.layer.filters.firstObject valueForKey:@"inputRadius"] doubleValue];
}

static void awaitShift(UIView *view, CGFloat target) {
    [CATransaction flush];
    if (!HarnessRunUntil(^BOOL { return fabs(view.layer.presentationLayer.transform.m41 - target) < .1; }))
        HARNESS_FAIL(@"expected shift %.1f, got %.1f (opacity %.2f, blur %.2f, animations %@)", target,
            view.layer.presentationLayer.transform.m41, view.layer.presentationLayer.opacity, blurOf(view), view.layer.animationKeys);
}

static void checkDepth(UIScrollView *pager, UIView *art, UIImageView *native, HarnessPagePan *pan) {
    UIView *host = pager.superview;
    NSArray *rest = host.subviews;
    SPTPlayerTrack *start = sg_state.track, *next = sg_state.future.firstObject;
    HARNESS_CHECK(SGEnabled(SGRKeyBarTrackDepth));
    UIImage *red = native.image, *green = picture(UIColor.greenColor, @"B");
    SGRBarText *line = (id)SGRBarPreviewText(start, pager, 300);
    line.frame = pager.bounds;
    [pager addSubview:line];
    line.title.text = @"Next";
    sg_state.track = next;
    sg_state.future = @[];
    [sg_swipe trackChanged:next visible:YES];
    HARNESS_CHECK(host.subviews.count == rest.count + 2 && blurOf(art) == 6 && blurOf(pager) == 6);
    UIView *old = host.subviews[[host.subviews indexOfObject:art] + 1];
    HARNESS_CHECK(!old.userInteractionEnabled && old.accessibilityElementsHidden);
    HARNESS_CHECK(barPixel(old).r == 255 && [((SGRBarText *)sg_swipe.metadataPreview).title.text isEqual:@"Current"]);
    awaitShift(art, 165);
    fixtureTime += .30;
    [pan advanceFrame];
    HARNESS_CHECK(!CGRectIsNull(SGRNowPlayingCardFrameIn(host.window, NULL)) && old.window);
    HARNESS_CHECK(old.transform.tx < -125 && fabs(old.transform.a - .8) < .001 && blurOf(old) == 6);
    fixtureTime += .85;
    HARNESS_AWAIT(old.alpha == 0 && pager.layer.presentationLayer.opacity > .99);
    HARNESS_CHECK(art.layer.presentationLayer.opacity == 0 && barPixel(native).r == 255 && [line.title.text isEqual:@"Next"]);
    native.image = green;
    HARNESS_AWAIT(!sg_swipe.preview && art.layer.presentationLayer.opacity > .99);
    HARNESS_CHECK(barPixel(native).g == 255);
    native.image = red;
    sg_state.track = start;
    sg_state.future = @[next];
    [sg_swipe trackChanged:start visible:YES];
    HARNESS_CHECK(!old.superview && host.subviews.count == rest.count + 2);
    HARNESS_CHECK(barPixel(sg_swipe.preview).g == 255 && [((SGRBarText *)sg_swipe.metadataPreview).title.text isEqual:@"Next"]);
    awaitShift(pager, -165);
    fixtureTime += 1.1;
    HARNESS_AWAIT(sg_swipe.preview.alpha == 0 && art.layer.presentationLayer.opacity > .99 &&
                  pager.layer.presentationLayer.opacity == 0);
    HARNESS_CHECK(barPixel(native).r == 255 && [line.title.text isEqual:@"Next"]);
    line.title.text = @"Current";
    HARNESS_AWAIT([rest isEqual:host.subviews]);
    HARNESS_CHECK([rest isEqual:host.subviews] && !art.layer.filters && !pager.layer.filters &&
                  !art.layer.animationKeys.count && !pager.layer.animationKeys.count);
    sg_state.track = next;
    sg_state.future = @[];
    [sg_swipe trackChanged:next visible:YES];
    HARNESS_CHECK(blurOf(art) == 6);
    UIView *leaving = sg_swipe.preview;
    sg_state.track = start;
    [sg_swipe trackChanged:start visible:YES];
    HARNESS_CHECK(!leaving.window && host.subviews.count == rest.count + 2);
    harnessMotion = reduceMotion;
    HARNESS_AWAIT(!art.layer.filters && !pager.layer.filters);
    [sg_swipe trackChanged:start visible:YES];
    HARNESS_CHECK([rest isEqual:host.subviews] && !art.layer.animationKeys.count && !pager.layer.animationKeys.count);
    harnessMotion = allowMotion;
    SPTPlayerTrack *local = makeTrack(@"Local", @"Artist");
    local.URI = @"spotify:local:test";
    sg_state.track = local;
    line.title.text = @"Local";
    [sg_swipe trackChanged:local visible:YES];
    fixtureTime += 2.9;
    HARNESS_AWAIT(sg_swipe.preview.alpha == 0 && pager.layer.presentationLayer.opacity > .99);
    HARNESS_CHECK(art.layer.presentationLayer.opacity == 0 && [line.title.text isEqual:@"Local"]);
    native.image = nil;
    fixtureTime += .11;
    HARNESS_AWAIT(!art.layer.animationKeys.count && !pager.layer.animationKeys.count && [rest isEqual:host.subviews]);
    [line removeFromSuperview];
    native.image = red;
    sg_state.track = start;
    sg_state.future = @[next];
    [sg_swipe trackChanged:start visible:NO];
    puts("PASS automatic outgoing and arriving track cards, reverse, interruption and completed cleanup");

    NSDictionary *savedMetadata = start.metadata;
    start.metadata = @{@"image_url": @"A", @"album_uri": @"spotify:album:shared",
                       @"artist_name": @"Artist", @"artist_name:1": @"Guest"};
    [sg_swipe followPager:nil artwork:nil];
    void (^finishArrival)(void) = ^{
        HARNESS_AWAIT(art.layer.presentationLayer.opacity > 0 && art.layer.presentationLayer.opacity < 1 &&
                      pager.layer.presentationLayer.opacity > 0 && pager.layer.presentationLayer.opacity < 1);
        HARNESS_CHECK(blurOf(art) > 0 && blurOf(pager) > 0);
        fixtureTime += .75;
        HARNESS_AWAIT(!sg_swipe.preview && !sg_swipe.metadataPreview && art.layer.presentationLayer.opacity > .99 &&
                      pager.layer.presentationLayer.opacity > .99);
        HARNESS_CHECK(!art.layer.animationKeys.count && !pager.layer.animationKeys.count);
    };
    for (NSNumber *minimized in @[@NO, @YES]) {
        sg_inline = minimized.boolValue ? host : nil;
        UIView *page = makePage(@"Current", nil, NO, @"Artist");
        page.frame = pager.bounds;
        [pager addSubview:page];
        placeText(page);
        SGRBarText *live = objc_getAssociatedObject(page, &kTextKey);
        HARNESS_CHECK(live.inRow == minimized.boolValue && [live.title.text isEqual:@"Current"] &&
                      [live.artists.text isEqual:@"Artist"]);
        for (NSNumber *early in @[@NO, @YES]) {
            BOOL rapid = minimized.boolValue;
            native.image = rapid ? red : picture(UIColor.redColor, nil);
            [sg_swipe followPager:pager artwork:art];
            if (rapid) {
                sg_state.track = next;
                [sg_swipe trackChanged:next visible:YES];
                fixtureTime += .15;
                [pan advanceFrame];
            }
            SPTPlayerTrack *partial = makeTrack(rapid ? @"Third" : @"Next", @"Artist");
            partial.URI = rapid ? @"spotify:track:third" : next.URI;
            partial.metadata = @{@"album_uri": @"spotify:album:other"};
            void (^install)(void) = ^{
                live.title.text = partial.trackTitle;
                live.artists.text = @"Artist & Guest";
                native.image = picture(UIColor.greenColor, nil);
                [sg_swipe followPager:pager artwork:art];
                [sg_swipe refreshArtwork];
            };
            if (early.boolValue) install();
            sg_state.track = partial;
            [sg_swipe trackChanged:partial visible:YES];
            SGRBarText *out = (id)sg_swipe.metadataPreview;
            HARNESS_CHECK(barPixel(sg_swipe.preview).r == 255 && [out.title.text isEqual:@"Current"] &&
                          [out.artists.text isEqual:@"Artist"]);
            if (!early.boolValue) {
                fixtureTime += .35;
                [pan advanceFrame];
                HARNESS_CHECK(sg_swipe.preview && art.layer.presentationLayer.opacity == 0 &&
                              pager.layer.presentationLayer.opacity == 0);
                install();
                fixtureTime += .05;
            } else fixtureTime += .40;
            finishArrival();
            HARNESS_CHECK(barPixel(native).g == 255);
            sg_state.track = start;
            [sg_swipe trackChanged:start visible:NO];
            live.title.text = @"Current";
            live.artists.text = @"Artist";
        }
        [page removeFromSuperview];
    }
    sg_inline = nil;
    puts("PASS full and minimized delayed and early arrivals, rapid skips and invisible return");

    line.title.text = @"Current";
    line.artists.text = @"Artist";
    [pager addSubview:line];
    SPTPlayerTrack *shared = makeTrack(@"Current", @"Second");
    shared.URI = @"spotify:track:shared";
    shared.metadata = @{@"album_uri": @"spotify:album:shared"};
    native.image = red;
    [sg_swipe refreshArtwork];
    for (NSNumber *early in @[@NO, @YES]) {
        if (early.boolValue) {
            line.artists.text = @"Second & Guest";
            [sg_swipe followPager:pager artwork:art];
        }
        sg_state.track = shared;
        [sg_swipe trackChanged:shared visible:YES];
        SGRBarText *out = (id)sg_swipe.metadataPreview;
        HARNESS_CHECK([out.title.text isEqual:@"Current"] && [out.artists.text isEqual:@"Artist"]);
        if (!early.boolValue) {
            fixtureTime += .35;
            HARNESS_AWAIT(art.layer.presentationLayer.opacity > 0 && art.layer.presentationLayer.opacity < 1);
            HARNESS_CHECK(blurOf(art) > 0 && barPixel(native).r == 255 && pager.layer.presentationLayer.opacity == 0);
            line.artists.text = @"Second & Guest";
            fixtureTime += .05;
        } else fixtureTime += .40;
        finishArrival();
        if (!early.boolValue) {
            line.artists.text = @"Artist";
            sg_state.track = start;
            [sg_swipe trackChanged:start visible:NO];
        }
    }
    sg_state.track = next;
    [sg_swipe trackChanged:next visible:YES];
    HARNESS_CHECK([((SGRBarText *)sg_swipe.metadataPreview).artists.text isEqual:@"Second & Guest"]);
    fixtureTime += .30;
    [pan advanceFrame];
    HARNESS_CHECK(art.layer.presentationLayer.opacity == 0 && pager.layer.presentationLayer.opacity == 0);
    line.title.text = @"";
    native.image = picture(UIColor.blueColor, @"C");
    fixtureTime += .05;
    [pan advanceFrame];
    HARNESS_CHECK(art.layer.presentationLayer.opacity == 0 && pager.layer.presentationLayer.opacity == 0);
    line.title.text = @"Next";
    line.artists.text = @"Artist";
    native.image = green;
    fixtureTime += .05;
    finishArrival();
    [line removeFromSuperview];
    native.image = red;
    start.metadata = savedMetadata;
    sg_state.track = start;
    [sg_swipe trackChanged:start visible:NO];
    puts("PASS same-title credits, shared album, unrelated stale artwork, tagged mismatch and empty title");

    void (^checkLateCredits)(NSString *, BOOL) = ^(NSString *credits, BOOL duringEntrance) {
        line.title.text = @"Current";
        line.artists.text = @"Artist";
        [pager addSubview:line];
        [sg_swipe followPager:pager artwork:art];
        SPTPlayerTrack *partial = makeTrack(@"Next", @"Artist");
        partial.URI = next.URI;
        partial.metadata = @{@"album_uri": @"spotify:album:partial"};
        sg_state.track = partial;
        [sg_swipe trackChanged:partial visible:YES];
        [line removeFromSuperview];
        UIView *late = makePage(@"Next", nil, NO, nil);
        late.frame = pager.bounds;
        [pager addSubview:late];
        placeText(late);
        SGRBarText *live = objc_getAssociatedObject(late, &kTextKey);
        HARNESS_CHECK([live.title.text isEqual:@"Next"] && !live.artists.text.length);
        native.image = green;
        fixtureTime += .40;
        if (duringEntrance) {
            HARNESS_AWAIT(sg_swipe.preview && pager.layer.presentationLayer.opacity > 0 &&
                          pager.layer.presentationLayer.opacity < 1);
        } else finishArrival();
        UIView *unit = late.subviews.firstObject;
        ((UILabel *)unit.subviews[1].subviews.firstObject).text = credits;
        placeText(late);
        HARNESS_CHECK([live.artists.text isEqual:credits]);
        if (duringEntrance) finishArrival();
        HARNESS_CHECK(barPixel(native).g == 255);
        SPTPlayerTrack *third = makeTrack(@"Third", @"Other");
        third.URI = @"spotify:track:third";
        third.metadata = partial.metadata;
        sg_state.track = third;
        [sg_swipe trackChanged:third visible:YES];
        SGRBarText *completed = (id)sg_swipe.metadataPreview;
        HARNESS_CHECK([completed.title.text isEqual:@"Next"] && [completed.artists.text isEqual:credits] &&
                      barPixel(sg_swipe.preview).g == 255);
        fixtureTime += .35;
        [pan advanceFrame];
        HARNESS_CHECK(art.layer.presentationLayer.opacity == 0 && pager.layer.presentationLayer.opacity == 0);
        live.title.text = @"Third";
        live.artists.text = @"Other";
        native.image = picture(UIColor.blueColor, @"C");
        fixtureTime += .05;
        finishArrival();
        [late removeFromSuperview];
        native.image = red;
        sg_state.track = start;
        [sg_swipe trackChanged:start visible:NO];
    };
    checkLateCredits(@"Artist", NO);
    checkLateCredits(@"Artist & Guest", YES);
    checkLateCredits(@"Artist, Guest", NO);
    puts("PASS tagged replacement without image keys, unverified album and late credits during and after entrance");

    for (NSInteger direction = -1; direction <= 1; direction += 2) {
        pager.contentOffset = CGPointMake(300, 0);
        pan.finger = CGPointMake(-direction, 0);
        [pan send:UIGestureRecognizerStateBegan];
        pan.finger = CGPointMake(-135*direction, 0);
        pager.contentOffset = CGPointMake(300 + 135*direction, 0);
        [pan send:UIGestureRecognizerStateChanged];
        void (^reply)(UIImage *) = pendingArtwork[direction > 0 ? @"Next" : @"Previous"];
        HARNESS_CHECK(reply);
        reply(picture(UIColor.greenColor, direction > 0 ? @"B" : @"C"));
        [pan send:UIGestureRecognizerStateChanged];
        HARNESS_CHECK(sg_swipe.preview && sg_swipe.metadataPreview);
        for (UIView *clip in @[sg_swipe.preview, sg_swipe.metadataPreview]) {
            UIView *current = clip.subviews.firstObject, *incoming = clip.subviews.lastObject;
            HARNESS_CHECK(fabs(current.transform.a - .919) < .001 && fabs(current.alpha - .55) < .001 &&
                          fabs(blurOf(current) - 1.35) < .001);
            HARNESS_CHECK(fabs(incoming.transform.a - .84) < .001 && fabs(incoming.alpha - .968) < .001 &&
                          fabs(blurOf(incoming) - 3.5) < .001);
            HARNESS_CHECK((incoming.center.x - current.center.x)*direction == clip.bounds.size.width);
        }
        UIView *current = sg_swipe.preview.subviews.firstObject;
        pan.finger = CGPointMake(4500*direction, 0);
        [pan send:UIGestureRecognizerStateCancelled];
        fixtureTime += .06;
        [pan advanceFrame];
        HARNESS_CHECK(current.window && current.transform.a > .99 && current.alpha > .98 && blurOf(current) < .06);
        fixtureTime += .40;
        [pan advanceFrame];
        HARNESS_CHECK(!current.window && !art.layer.mask && !pager.layer.mask && [rest isEqual:host.subviews]);
        [pendingArtwork removeAllObjects];
        [feedback removeAllObjects];
        pager.contentOffset = CGPointMake(300, 0);
        pan.finger = CGPointMake(-direction, 0);
        [pan send:UIGestureRecognizerStateBegan];
        pan.finger = CGPointMake(-270*direction, 0);
        pager.contentOffset = CGPointMake(300 + 270*direction, 0);
        [pan send:UIGestureRecognizerStateChanged];
        UIView *clip = sg_swipe.preview;
        UIImageView *face = (id)clip.subviews.lastObject;
        HARNESS_CHECK(!face.image && fabs(clip.subviews.firstObject.center.x - 20) > 30 && barPixel(clip).a == 0);
        ((_TtC18NowPlaying_BarImpl25InformationCollectionView *)pager).coasting = YES;
        [pan send:UIGestureRecognizerStateEnded];
        sg_state.track = direction > 0 ? next : sg_state.reverse.lastObject;
        native.image = direction > 0 ? green : picture(UIColor.blueColor, @"C");
        [sg_swipe trackChanged:sg_state.track visible:YES];
        HARNESS_AWAIT(face.image == native.image);
        SGRBarText *incoming = (id)sg_swipe.metadataPreview.subviews.lastObject;
        HARNESS_CHECK([incoming.title.text isEqual:sg_state.track.trackTitle] && fabs(face.transform.a - .88) < .001);
        pager.contentOffset = CGPointMake(300 + 300*direction, 0);
        ((_TtC18NowPlaying_BarImpl25InformationCollectionView *)pager).coasting = NO;
        HARNESS_AWAIT([feedback.lastObject isEqual:@(SGFeedbackSkip)]);
        fixtureTime += .08;
        HARNESS_AWAIT(face.transform.a > .88);
        BarPixel pixel = barPixel(clip);
        HARNESS_CHECK(!pixel.r && (direction > 0 ? pixel.g : pixel.b) && incoming.window && face.transform.a < 1);
        fixtureTime += .4;
        HARNESS_AWAIT(!art.layer.mask || CGAffineTransformIsIdentity(face.transform));
        [sg_swipe reset];
        native.image = red;
        sg_state.track = start;
        [feedback removeAllObjects];
    }
    SPTPlayerTrack *replacement = makeTrack(@"Replacement", @"New artist");
    replacement.URI = @"spotify:track:replacement";
    replacement.metadata = @{@"image_url": @"D"};
    UIImage *blue = picture(UIColor.blueColor, @"D");
    for (NSInteger direction = -1; direction <= 1; direction += 2) {
        SPTPlayerTrack *candidate = direction > 0 ? next : sg_state.reverse.lastObject;
        for (NSNumber *early in @[@NO, @YES]) {
            [pendingArtwork removeAllObjects];
            [feedback removeAllObjects];
            pager.contentOffset = CGPointMake(300, 0);
            pan.finger = CGPointMake(-direction, 0);
            [pan send:UIGestureRecognizerStateBegan];
            pan.finger = CGPointMake(-240*direction, 0);
            pager.contentOffset = CGPointMake(300 + 240*direction, 0);
            [pan send:UIGestureRecognizerStateChanged];
            UIView *clip = sg_swipe.preview, *origin = clip.subviews.firstObject;
            clip.traitOverrides.displayScale = 2;
            UIImageView *arriving = (id)clip.subviews.lastObject;
            void (^preview)(UIImage *) = pendingArtwork[candidate.trackTitle];
            HARNESS_CHECK(preview);
            preview(picture(UIColor.greenColor, direction > 0 ? @"B" : @"C"));
            pager.contentOffset = CGPointMake(300 + 300*direction, 0);
            [pan send:UIGestureRecognizerStateEnded];
            HARNESS_AWAIT([feedback.lastObject isEqual:@(SGFeedbackSkip)]);
            if (early.boolValue) {
                sg_state.track = candidate;
                [sg_swipe trackChanged:candidate visible:YES];
            }
            fixtureTime += .08;
            HARNESS_AWAIT(arriving.transform.a > .88 && arriving.transform.a < 1);
            HARNESS_CHECK(origin.window && barPixel(clip).g > 0);
            sg_state.track = replacement;
            [sg_swipe trackChanged:replacement visible:YES];
            SGRBarText *shown = (id)sg_swipe.metadataPreview.subviews.firstObject;
            HARNESS_CHECK([shown.title.text isEqual:@"Replacement"] && [shown.artists.text isEqual:@"New artist"]);
            HARNESS_CHECK(!origin.window && !arriving.window && art.layer.mask && barPixel(clip).a == 0);
            fixtureTime += .5;
            [pan advanceFrame];
            HARNESS_CHECK(shown.window && barPixel(clip).a == 0);
            void (^deliver)(UIImage *) = pendingArtwork[@"Replacement"];
            HARNESS_CHECK(deliver);
            deliver(blue);
            HARNESS_CHECK(barPixel(clip).b == 255 && !barPixel(clip).r && shown.window);
            pager.contentOffset = CGPointMake(300, 0);
            line.frame = pager.bounds;
            line.title.text = replacement.trackTitle;
            line.artists.text = replacement.artistName;
            [pager addSubview:line];
            if (early.boolValue) {
                native.image = nil;
                fixtureTime += 3.1;
            } else {
                native.image = blue;
            }
            HARNESS_AWAIT(!clip.window && !shown.window && !art.layer.mask && !pager.layer.mask);
            HARNESS_CHECK([line.title.text isEqual:@"Replacement"] && !barPixel(native).r);
            [line removeFromSuperview];
            native.image = red;
            sg_state.track = start;
        }
    }
    [feedback removeAllObjects];
    puts("PASS external replacement during both depth springs, early commit, native handoff and timeout");
    pager.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
    pager.contentOffset = CGPointMake(300, 0);
    pan.finger = CGPointMake(1, 0);
    [pan send:UIGestureRecognizerStateBegan];
    pan.finger = CGPointMake(300, 0);
    pager.contentOffset = CGPointZero;
    [pan send:UIGestureRecognizerStateChanged];
    void (^reply)(UIImage *) = pendingArtwork[@"Next"];
    HARNESS_CHECK(reply);
    reply(picture(UIColor.greenColor, @"B"));
    [pan send:UIGestureRecognizerStateChanged];
    UIView *arriving = sg_swipe.preview.subviews.lastObject;
    HARNESS_CHECK(fabs(arriving.transform.a - .88) < .001 && blurOf(arriving) == 2);
    [pan send:UIGestureRecognizerStateEnded];
    HARNESS_AWAIT([feedback.lastObject isEqual:@(SGFeedbackSkip)]);
    sg_state.track = next;
    [sg_swipe trackChanged:next visible:YES];
    fixtureTime += .08;
    [pan advanceFrame];
    HARNESS_CHECK(arriving.window && arriving.transform.a > .88 && arriving.transform.a < 1 &&
                  blurOf(arriving) > 0 && blurOf(arriving) < 2 && !sg_player.skips);
    fixtureTime += .4;
    [pan advanceFrame];
    HARNESS_CHECK(arriving.window && CGAffineTransformIsIdentity(arriving.transform) && !arriving.layer.filters);
    [sg_swipe reset];
    sg_state.track = start;
    pager.semanticContentAttribute = UISemanticContentAttributeForceLeftToRight;
    pager.contentOffset = CGPointMake(300, 0);
    pan.finger = CGPointMake(-1, 0);
    [pan send:UIGestureRecognizerStateBegan];
    pager.contentOffset = CGPointMake(375, 0);
    [pan send:UIGestureRecognizerStateChanged];
    harnessMotion = reduceMotion;
    [pan advanceFrame];
    HARNESS_CHECK(!sg_swipe.metadataPreview.subviews.firstObject.layer.filters &&
                  CGAffineTransformIsIdentity(sg_swipe.metadataPreview.subviews.lastObject.transform));
    [pan send:UIGestureRecognizerStateCancelled];
    HARNESS_CHECK(!art.layer.mask && !pager.layer.mask && [rest isEqual:host.subviews]);
    harnessMotion = allowMotion;
    pager.contentOffset = CGPointMake(300, 0);
    [feedback removeAllObjects];
    [pendingArtwork removeAllObjects];
    puts("PASS two-way drag depth, velocity spring cancel, RTL commit handoff and live reduction");
}

static void checkSwipes(void) {
    UIView *host = [(id)UIApplication.sharedApplication.delegate window].rootViewController.view;
    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 348, 56)];
    container.traitOverrides.displayScale = 2;
    [host addSubview:container];
    static char glassKey;
    UIVisualEffectView *pane = (id)SGGlassFor(container, &glassKey);
    pane.frame = container.bounds;
    sg_cardGlass = pane;
    sg_glassRadius = 24;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    checkBrandTints(pane);
    SGSetInt(SGRKeyMiniTint, 0x0000FF);
    SGSetInt(SGRKeyMiniTintMode, 2);
    [center postNotificationName:SGRKeyMiniTintMode object:nil];
    _TtC18NowPlaying_BarImpl25InformationCollectionView *pager =
        [[_TtC18NowPlaying_BarImpl25InformationCollectionView alloc] initWithFrame:CGRectMake(48, 0, 300, 56)];
    pager.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    pager.traitOverrides.displayScale = 2;
    [host addSubview:pager];
    pager.contentSize = CGSizeMake(900, 56);
    pager.contentOffset = CGPointMake(300, 0);
    UIView *page = makePage(@"Next", nil, NO, @"Artist");
    page.frame = CGRectMake(600, 0, 300, 56);
    [pager addSubview:page];
    placeText(page);
    SGRBarText *text = objc_getAssociatedObject(page, &kTextKey);
    UIView *art = [[UIView alloc] initWithFrame:CGRectMake(4, 8, 40, 40)];
    art.traitOverrides.displayScale = 2;
    UIImageView *native = [[UIImageView alloc] initWithFrame:art.bounds];
    UIImage *original = picture(UIColor.redColor, @"A");
    native.image = original;
    [art addSubview:native];
    [host addSubview:art];
    [art snapshotViewAfterScreenUpdates:YES];
    HarnessPagePan *pan = [HarnessPagePan new];
    pager.finger = pan;
    SPTPlayerState *saved = sg_state;
    sg_state = [SPTPlayerState new];
    sg_state.track = makeTrack(@"Current", @"Artist");
    sg_state.future = @[makeTrack(@"Next", @"Artist")];
    sg_state.reverse = @[makeTrack(@"Previous", @"Artist")];
    SPTPlayerTrack *start = sg_state.track, *second = sg_state.future.firstObject, *third = sg_state.reverse.lastObject;
    start.URI = @"spotify:track:current";
    second.URI = @"spotify:track:next";
    third.URI = @"spotify:track:previous";
    start.metadata = @{@"image_url": @"A"};
    second.metadata = @{@"image_url": @"B", @"album_uri": @"spotify:album:custom"};
    third.metadata = @{@"image_url": @"C"};
    sg_player = [SGHarnessPlayer new];
    feedback = [NSMutableArray array];
    pendingArtwork = [NSMutableDictionary dictionary];
    harnessMotion = allowMotion;
    [sg_swipe followPager:pager artwork:art];
    HARNESS_CHECK(pan.receiver);
    checkDepth(pager, art, native, pan);
    SGSetEnabled(SGRKeyBarTrackDepth, NO);
    [sg_swipe trackChanged:sg_state.future.firstObject visible:YES];
    [sg_swipe trackChanged:sg_state.track visible:YES];
    HARNESS_CHECK(art.layer.animationKeys.count == 1 && pager.layer.animationKeys.count == 1);
    CAAnimationGroup *entry = (id)[art.layer animationForKey:art.layer.animationKeys.firstObject];
    for (CAPropertyAnimation *part in entry.animations)
        HARNESS_CHECK(![part.keyPath isEqual:@"opacity"] || ![((CABasicAnimation *)part).fromValue isEqual:@0]);
    [NSNotificationCenter.defaultCenter postNotificationName:SGPlayerTransitionNotification object:nil];
    HARNESS_CHECK(!art.layer.animationKeys.count && !pager.layer.animationKeys.count);
    harnessMotion = reduceMotion;
    [sg_swipe trackChanged:sg_state.reverse.lastObject visible:YES];
    HARNESS_CHECK(!art.layer.animationKeys.count && !pager.layer.animationKeys.count);
    harnessMotion = allowMotion;
    pan.finger = CGPointMake(0, -30);
    [pan send:UIGestureRecognizerStateBegan];
    [pan send:UIGestureRecognizerStateCancelled];
    HARNESS_CHECK(!sg_swipe.preview && !feedback.count);

    pager.moving = YES;
    pan.finger = CGPointMake(-75, 0);
    [pan send:UIGestureRecognizerStateBegan];
    pager.contentOffset = CGPointMake(375, 0);
    [pan send:UIGestureRecognizerStateChanged];
    void (^next)(UIImage *) = pendingArtwork[@"Next"];
    if (!next || feedback.count) HARNESS_FAIL(@"no next preview or early tick: clip %@, requests %@, haptics %@, offset %@",
        sg_swipe.preview, pendingArtwork.allKeys, feedback, NSStringFromCGPoint(pager.contentOffset));
    UIView *clip = sg_swipe.preview;
    UIImageView *forward = (id)clip.subviews.lastObject;
    HARNESS_CHECK(!forward.image && forward.frame.origin.x == 30 && clip.subviews.firstObject.frame.origin.x == 0);
    next(picture(UIColor.greenColor, @"B"));
    BarPixel pixel = barPixel(pane.contentView.subviews.lastObject);
    HARNESS_CHECK(pixel.b == pixel.a && !pixel.r && !pixel.g && pixel.a > 0 && pixel.a < 128);
    [pan send:UIGestureRecognizerStateChanged];
    HARNESS_CHECK(!clip.userInteractionEnabled && clip.subviews.firstObject.frame.origin.x == -10);
    HARNESS_CHECK(!forward.layer.filters && CGAffineTransformIsIdentity(clip.subviews.firstObject.transform));
    HARNESS_CHECK(forward.image && forward.frame.origin.x == 30 && [text.title.text isEqual:@"Next"]);
    SGRBarText *nextText = (id)sg_swipe.metadataPreview.subviews.lastObject;
    HARNESS_CHECK([nextText.title.text isEqual:@"Next"] && [nextText.artists.text isEqual:@"Artist"] &&
                  nextText.frame.origin.x == 225 && !sg_swipe.metadataPreview.userInteractionEnabled);
    HARNESS_CHECK([text convertRect:text.bounds toView:host].origin.x == 273);
    pager.contentOffset = CGPointMake(470, 0);
    [pan send:UIGestureRecognizerStateChanged];
    pager.contentOffset = CGPointMake(475, 0);
    HARNESS_CHECK([feedback isEqual:@[@(SGFeedbackDetent)]]);
    pager.contentOffset = CGPointMake(600, 0);
    pager.moving = NO;
    [pan send:UIGestureRecognizerStateEnded];
    HARNESS_AWAIT(feedback.count == 2);
    fixtureTime += 1;
    HARNESS_AWAIT(forward.frame.origin.x == 0);
    HARNESS_CHECK(([feedback isEqual:@[@(SGFeedbackDetent), @(SGFeedbackSkip)]]));
    HARNESS_CHECK(sg_swipe.preview == clip && clip.window && forward.alpha == 1 && !forward.hidden && art.layer.mask);
    sg_state.track = sg_state.future.firstObject;
    [sg_swipe trackChanged:sg_state.track visible:YES];
    [pan advanceFrame];
    HARNESS_CHECK(art.layer.mask && native.image == original && forward.window && forward.image);
    native.image = picture(UIColor.greenColor, @"B");
    HARNESS_CHECK(native.image != forward.image && native.image.CGImage != forward.image.CGImage);
    [pan advanceFrame];
    HARNESS_CHECK(!sg_swipe.preview && !clip.superview);
    HARNESS_CHECK(!art.layer.mask && !pager.layer.mask && !sg_swipe.metadataPreview && !sg_player.skips);
    HARNESS_CHECK(!art.layer.animationKeys.count && !pager.layer.animationKeys.count);

    sg_state.track = start;
    native.image = original;
    [feedback removeAllObjects];
    pager.contentOffset = CGPointMake(300, 0);
    harnessMotion = reduceMotion;
    pager.moving = YES;
    [pan send:UIGestureRecognizerStateBegan];
    pager.contentOffset = CGPointMake(375, 0);
    [pan send:UIGestureRecognizerStateChanged];
    void (^late)(UIImage *) = pendingArtwork[@"Next"];
    UIView *outgoing = sg_swipe.preview.subviews.firstObject;
    HARNESS_CHECK(outgoing.frame.origin.x == 0 && outgoing.alpha == 1);
    pager.contentOffset = CGPointMake(225, 0);
    [pan send:UIGestureRecognizerStateChanged];
    void (^back)(UIImage *) = pendingArtwork[@"Previous"];
    HARNESS_CHECK(back && late);
    UIImageView *incoming = (id)sg_swipe.preview.subviews.lastObject;
    SGRBarText *previousText = (id)sg_swipe.metadataPreview.subviews.lastObject;
    HARNESS_CHECK([previousText.title.text isEqual:@"Previous"] && [previousText.artists.text isEqual:@"Artist"] &&
                  previousText.frame.origin.x == 0 && previousText.alpha == .25);
    HARNESS_CHECK(!incoming.image && incoming.alpha == .25 && outgoing.alpha == 1);
    UIImage *previous = picture(UIColor.blueColor, @"C");
    back(previous);
    late(picture(UIColor.greenColor, @"B"));
    [pan send:UIGestureRecognizerStateChanged];
    HARNESS_CHECK(incoming.image == previous && !incoming.hidden && incoming.frame.origin.x == 0 && incoming.alpha == .25);
    HARNESS_CHECK(outgoing.frame.origin.x == 0 && outgoing.alpha == 1);
    puts("PASS quarter-page progress before and after delayed artwork, including reduced-motion reversal");
    [pan send:UIGestureRecognizerStateCancelled];
    HARNESS_CHECK([feedback isEqual:@[@(SGFeedbackRelease)]] && !art.layer.mask);

    NSArray *restingViews = host.subviews;
    void (^play)(SPTPlayerTrack *) = ^(SPTPlayerTrack *track) {
        sg_state.track = track;
        [sg_optionsWatcher playerStateDidReport:sg_state];
        [sg_swipe trackChanged:track visible:YES];
    };
    void (^deliver)(NSString *, UIImage *) = ^(NSString *title, UIImage *image) {
        void (^reply)(UIImage *) = pendingArtwork[title];
        HARNESS_CHECK(reply);
        [pendingArtwork removeObjectForKey:title];
        reply(image);
    };
    void (^held)(NSString *) = ^(NSString *digest) {
        [pan advanceFrame];
        UIImageView *cover = (id)sg_swipe.preview.subviews.lastObject;
        HARNESS_CHECK([cover isKindOfClass:UIImageView.class] && cover.window && !cover.hidden && cover.alpha == 1 &&
                      CGRectEqualToRect(cover.frame, sg_swipe.preview.bounds) && [SGAlbumCoverDigest(cover.image) isEqual:digest]);
        HARNESS_CHECK(art.layer.mask && (!!pager.layer.mask == !!sg_swipe.metadataPreview));
        HARNESS_CHECK(!art.layer.animationKeys.count && !pager.layer.animationKeys.count);
    };
    void (^unmasked)(void) = ^{
        [pan advanceFrame];
        HARNESS_CHECK(!sg_swipe.preview && !sg_swipe.metadataPreview && !art.layer.mask && !pager.layer.mask);
        HARNESS_CHECK([host.subviews isEqual:restingViews] && !art.layer.animationKeys.count && !pager.layer.animationKeys.count);
    };
    void (^released)(void) = ^{
        unmasked();
        HARNESS_CHECK(([feedback isEqual:@[@(SGFeedbackDetent), @(SGFeedbackSkip)]]) && !sg_player.skips);
    };
    UIView *(^beginCommit)(BOOL) = ^UIView *(BOOL deliverCover) {
        sg_state.track = start;
        native.image = picture(UIColor.redColor, @"A");
        pan.finger = CGPointMake(-75, 0);
        [feedback removeAllObjects];
        [pendingArtwork removeAllObjects];
        pager.contentOffset = CGPointMake(300, 0);
        pager.moving = YES;
        [pan send:UIGestureRecognizerStateBegan];
        pan.finger = CGPointMake(-300, 0);
        pager.contentOffset = CGPointMake(600, 0);
        [pan send:UIGestureRecognizerStateChanged];
        UIView *startingCover = sg_swipe.preview.subviews.firstObject;
        if (deliverCover) deliver(@"Next", picture(UIColor.greenColor, @"B"));
        pager.moving = NO;
        [pan send:UIGestureRecognizerStateEnded];
        HARNESS_AWAIT([feedback.lastObject isEqual:@(SGFeedbackSkip)]);
        return startingCover;
    };
    void (^commit)(void) = ^{
        beginCommit(YES);
        held(@"B");
    };
    harnessMotion = allowMotion;
    SGSetEnabled(SGRKeyBarTrackDepth, YES);
    beginCommit(YES);
    fixtureTime += 1;
    held(@"B");
    HARNESS_CHECK(!CGRectIsNull(SGRNowPlayingCardFrameIn(host.window, NULL)));
    native.image = nil;
    play(second);
    held(@"B");
    HARNESS_CHECK(!sg_swipe.metadataPreview && [text.title.text isEqual:@"Next"]);
    native.image = picture(UIColor.greenColor, @"B");
    released();
    puts("PASS playlist header measurement preserves settled cover through delayed skip without replay");

    beginCommit(YES);
    play(second);
    native.image = picture(UIColor.greenColor, @"B");
    UIView *replacement = [[UIView alloc] initWithFrame:art.frame];
    [host addSubview:replacement];
    [replacement addSubview:native];
    [sg_swipe followPager:pager artwork:replacement];
    play(second);
    HARNESS_CHECK(!sg_swipe.metadataPreview && !sg_swipe.preview && !replacement.layer.animationKeys.count &&
                  !pager.layer.animationKeys.count && !art.layer.mask && !pager.layer.mask);
    [art addSubview:native];
    [replacement removeFromSuperview];
    [sg_swipe followPager:pager artwork:art];
    puts("PASS acknowledged skip interrupted by artwork replacement does not replay on the next report");

    beginCommit(YES);
    fixtureTime += 1;
    held(@"B");
    HarnessPoster *still = [[HarnessPoster alloc] initWithFrame:art.bounds];
    [art addSubview:still];
    coverOwner = start.URI;
    still.image = playingCover = original;
    play(second);
    held(@"B");
    native.alpha = 0;
    coverOwner = second.URI;
    still.image = playingCover = picture(UIColor.greenColor, nil);
    released();
    native.alpha = 1;
    play(third);
    HARNESS_CHECK(barPixel(sg_swipe.preview).g == 255 &&
                  [((SGRBarText *)sg_swipe.metadataPreview).title.text isEqual:@"Next"]);
    text.title.text = @"Previous";
    fixtureTime += .4;
    HARNESS_AWAIT(pager.layer.presentationLayer.opacity > 0 && art.layer.presentationLayer.opacity == 0);
    coverOwner = third.URI;
    still.image = playingCover = picture(UIColor.blueColor, nil);
    HARNESS_AWAIT(art.layer.presentationLayer.opacity > 0);
    fixtureTime += .75;
    HARNESS_AWAIT(!sg_swipe.preview && !sg_swipe.metadataPreview);
    HARNESS_CHECK(barPixel(art).b == 255);
    [still removeFromSuperview];
    playingCover = nil;
    coverOwner = nil;
    text.title.text = @"Next";
    SGSetEnabled(SGRKeyBarTrackDepth, NO);
    puts("PASS current sibling still releases swipe and supplies outgoing and incoming button artwork");

    for (NSNumber *reduced in @[@NO, @YES]) {
        harnessMotion = reduced.boolValue ? reduceMotion : allowMotion;
        UIView *heldArtwork = beginCommit(NO);
        play(second);
        HARNESS_CHECK(heldArtwork.window && !heldArtwork.hidden && heldArtwork.alpha == 1 &&
                      CGRectEqualToRect(heldArtwork.frame, sg_swipe.preview.bounds));
        deliver(@"Next", picture(UIColor.greenColor, @"B"));
        held(@"B");
        native.image = picture(UIColor.greenColor, @"B");
        released();

        beginCommit(NO);
        play(second);
        play(third);
        UIImage *previewC = picture(UIColor.blueColor, @"C");
        deliver(@"Previous", previewC);
        native.image = picture(UIColor.redColor, @"A");
        held(@"C");
        native.image = picture(UIColor.greenColor, @"B");
        deliver(@"Next", picture(UIColor.greenColor, @"B"));
        held(@"C");
        native.image = picture(UIColor.blueColor, @"C");
        HARNESS_CHECK(native.image != previewC && native.image.CGImage != previewC.CGImage);
        released();

        beginCommit(NO);
        play(second);
        pan.finger = CGPointMake(75, 0);
        pager.moving = YES;
        [pan send:UIGestureRecognizerStateBegan];
        pager.contentOffset = CGPointMake(525, 0);
        [pan send:UIGestureRecognizerStateChanged];
        if (!reduced.boolValue) {
            deliver(@"Previous", picture(UIColor.blueColor, @"C"));
            [pan send:UIGestureRecognizerStateChanged];
            deliver(@"Next", picture(UIColor.greenColor, @"B"));
            UIImageView *carried = (id)sg_swipe.preview.subviews.firstObject;
            HARNESS_CHECK([carried isKindOfClass:UIImageView.class] && [SGAlbumCoverDigest(carried.image) isEqual:@"B"] &&
                          carried.frame.origin.x == 10 && carried.alpha == 1 && !carried.hidden && art.layer.mask);
        }
        [pan send:UIGestureRecognizerStateCancelled];
        fixtureTime += 1;
        [pan advanceFrame];
        if (reduced.boolValue) deliver(@"Next", picture(UIColor.greenColor, @"B"));
        fixtureTime += 4;
        [pan advanceFrame];
        held(@"B");
        pager.contentOffset = CGPointMake(600, 0);
        [feedback removeAllObjects];
        [pan send:UIGestureRecognizerStateBegan];
        pager.contentOffset = CGPointMake(525, 0);
        [pan send:UIGestureRecognizerStateChanged];
        UIImageView *carried = (id)sg_swipe.preview.subviews.firstObject;
        HARNESS_CHECK([carried isKindOfClass:UIImageView.class] && [SGAlbumCoverDigest(carried.image) isEqual:@"B"] &&
                      CGRectEqualToRect(carried.frame, sg_swipe.preview.bounds) && carried.alpha == 1 &&
                      !carried.hidden && art.layer.mask);
        deliver(@"Previous", picture(UIColor.blueColor, @"C"));
        if (reduced.boolValue) {
            sg_swipe.preview.traitOverrides.displayScale = 2;
            sg_swipe.preview.backgroundColor = UIColor.redColor;
            pager.contentOffset = CGPointMake(450, 0);
            [pan send:UIGestureRecognizerStateChanged];
            BarPixel midpoint = barPixel(sg_swipe.preview);
            HARNESS_CHECK(!midpoint.r && midpoint.g && midpoint.b && midpoint.a == 255);
            HARNESS_CHECK(sg_swipe.metadataPreview.subviews.firstObject.alpha == .5 &&
                          sg_swipe.metadataPreview.subviews.lastObject.alpha == .5);
        }
        pager.contentOffset = CGPointMake(300, 0);
        pager.moving = NO;
        [pan send:UIGestureRecognizerStateEnded];
        HARNESS_AWAIT([feedback.lastObject isEqual:@(SGFeedbackSkip)]);
        fixtureTime += 1;
        held(@"C");
        native.image = picture(UIColor.blueColor, @"C");
        held(@"C");
        play(third);
        released();
    }
    puts("PASS independent native digests, supersession and chained cancel/recommit in both motion modes");

    SPTPlayerTrack *fourth = makeTrack(@"Fourth", @"Another");
    fourth.URI = @"spotify:track:fourth";
    fourth.metadata = @{@"image_url": @"D"};
    sg_state.reverse = @[];
    sg_state.future = @[second, third, fourth];
    void (^chain)(NSInteger, NSString *, UIImage *) = ^(NSInteger direction, NSString *title, UIImage *cover) {
        pager.contentOffset = CGPointMake(300, 0);
        pan.finger = CGPointMake(-10 * direction, 0);
        pager.moving = YES;
        [pan send:UIGestureRecognizerStateBegan];
        pan.finger = CGPointMake(-300 * direction, 0);
        pager.contentOffset = CGPointMake(300 + 300 * direction, 0);
        [pan send:UIGestureRecognizerStateChanged];
        SGRBarText *incomingText = (id)sg_swipe.metadataPreview.subviews.lastObject;
        HARNESS_CHECK([incomingText.title.text isEqual:title]);
        deliver(title, cover);
        pager.moving = NO;
        [pan send:UIGestureRecognizerStateEnded];
        [pan advanceFrame];
    };
    for (NSNumber *reduced in @[@NO, @YES]) {
        harnessMotion = reduced.boolValue ? reduceMotion : allowMotion;
        commit();
        chain(1, @"Previous", picture(UIColor.blueColor, @"C"));
        held(@"C");
        HARNESS_CHECK([((SGRBarText *)sg_swipe.metadataPreview.subviews.firstObject).title.text isEqual:@"Previous"]);
        native.image = picture(UIColor.greenColor, @"B");
        play(second);
        held(@"C");
        native.image = picture(UIColor.grayColor, nil);
        play(second);
        held(@"C");
        play(third);
        held(@"C");
        native.image = picture(UIColor.blueColor, @"C");
        unmasked();

        commit();
        chain(-1, @"Current", original);
        play(start);
        held(@"A");
        if (reduced.boolValue) fixtureTime += 4;
        else {
            play(second);
            held(@"A");
            play(start);
        }
        unmasked();
    }
    puts("PASS recycled titles, delayed A-B-C and repeated A-B-A acknowledgements or coalesced deadline");

    harnessMotion = allowMotion;
    commit();
    chain(1, @"Previous", picture(UIColor.blueColor, @"C"));
    chain(1, @"Fourth", picture(UIColor.purpleColor, @"D"));
    held(@"D");
    native.image = picture(UIColor.purpleColor, @"D");
    play(fourth);
    unmasked();

    commit();
    chain(1, @"Previous", picture(UIColor.blueColor, @"C"));
    play(fourth);
    UIImageView *retained = (id)sg_swipe.preview.subviews.firstObject;
    HARNESS_CHECK(retained.window && retained.alpha == 1 && [SGAlbumCoverDigest(retained.image) isEqual:@"C"]);
    deliver(@"Fourth", picture(UIColor.purpleColor, @"D"));
    held(@"D");
    native.image = picture(UIColor.purpleColor, @"D");
    unmasked();
    play(second);
    HARNESS_CHECK(art.layer.animationKeys.count && pager.layer.animationKeys.count);
    [sg_swipe reset];
    puts("PASS three rapid skips, coalesced final report and external replacement retire old expectations");

    beginCommit(NO);
    coverOwner = second.URI;
    playingCover = picture(UIColor.greenColor, @"B");
    play(second);
    held(@"B");
    CGRect full = art.frame;
    art.frame = CGRectMake(60, 2, 36, 36);
    art.layer.cornerRadius = 18;
    [sg_swipe followPager:pager artwork:art];
    HARNESS_CHECK(CGRectEqualToRect(sg_swipe.preview.frame, art.frame) && sg_swipe.preview.layer.cornerRadius == 18);
    deliver(@"Next", picture(UIColor.redColor, @"A"));
    held(@"B");
    native.image = playingCover;
    released();
    playingCover = nil;
    coverOwner = nil;
    art.frame = full;
    art.layer.cornerRadius = 0;

    id secondURI = second.URI;
    second.URI = start.URI;
    [start setValue:@"first" forKey:@"UID"];
    [second setValue:@"repeat" forKey:@"UID"];
    commit();
    native.image = picture(UIColor.greenColor, @"B");
    play(start);
    held(@"B");
    play(second);
    released();
    second.URI = secondURI;
    [start setValue:nil forKey:@"UID"];
    [second setValue:nil forKey:@"UID"];
    puts("PASS queue UID distinguishes repeated URI");

    for (NSNumber *fast in @[@NO, @YES]) {
        commit();
        pager.moving = YES;
        pan.finger = CGPointMake(-10, 0);
        [pan send:UIGestureRecognizerStateBegan];
        pan.finger = CGPointMake(-30, 0);
        pager.contentOffset = CGPointMake(630, 0);
        [pan send:UIGestureRecognizerStateChanged];
        deliver(@"Previous", picture(UIColor.blueColor, @"C"));
        [pan send:UIGestureRecognizerStateChanged];
        UIImageView *towardC = (id)sg_swipe.preview.subviews.lastObject;
        SGRBarText *titleC = (id)sg_swipe.metadataPreview.subviews.lastObject;
        HARNESS_CHECK([titleC.title.text isEqual:@"Previous"] && towardC.frame.origin.x == 36);
        pan.finger = CGPointMake(fast.boolValue ? -210 : -35, 0);
        pager.contentOffset = CGPointMake(fast.boolValue ? 510 : 330, 0);
        [pan send:UIGestureRecognizerStateChanged];
        [pan advanceFrame];
        HARNESS_CHECK(!towardC.hidden && !titleC.hidden && !pendingArtwork[@"Current"]);
        if (fast.boolValue) {
            HARNESS_CHECK(round(towardC.frame.origin.x) == 12 && round(titleC.frame.origin.x) == 90 &&
                          sg_swipe.preview.subviews.firstObject.frame.origin.x == -28);
        } else {
            HARNESS_CHECK(towardC.frame.origin.x == 36 && titleC.frame.origin.x == 270 &&
                          sg_swipe.preview.subviews.firstObject.frame.origin.x == -4);
        }
        pan.finger = CGPointMake(-300, 0);
        pager.contentOffset = CGPointMake(600, 0);
        [pan send:UIGestureRecognizerStateChanged];
        pager.moving = NO;
        [pan send:UIGestureRecognizerStateEnded];
        held(@"C");
        play(second);
        held(@"C");
        native.image = picture(UIColor.blueColor, @"C");
        play(third);
        unmasked();
    }
    puts("PASS chained drag 630 to 330 or 510 stays on B-C and never requests A");

    void (^coast)(BOOL) = ^(BOOL delayed) {
        sg_state.track = start;
        native.image = original;
        pager.contentOffset = CGPointMake(300, 0);
        pan.finger = CGPointMake(-10, 0);
        [pan send:UIGestureRecognizerStateBegan];
        pan.finger = CGPointMake(-180, 0);
        pager.contentOffset = CGPointMake(480, 0);
        [pan send:UIGestureRecognizerStateChanged];
        if (!delayed) deliver(@"Next", picture(UIColor.greenColor, @"B"));
        pager.coasting = YES;
        [pan send:UIGestureRecognizerStateEnded];
        pager.contentOffset = CGPointMake(590, 0);
        [pan advanceFrame];
    };
    CGRect pagerFrame = pager.frame;
    pager.frame = CGRectOffset(pagerFrame, -8, 0);
    for (NSNumber *delayed in @[@NO, @YES]) {
        coast(delayed.boolValue);
        pager.coasting = NO;
        [pan send:UIGestureRecognizerStateBegan];
        pager.contentOffset = CGPointMake(690, 0);
        [pan send:UIGestureRecognizerStateChanged];
        deliver(@"Previous", picture(UIColor.blueColor, @"C"));
        [pan send:UIGestureRecognizerStateChanged];
        UIView *titles = sg_swipe.metadataPreview;
        HARNESS_CHECK(CGRectGetMinX(titles.frame) >= CGRectGetMaxX(art.frame) && titles.clipsToBounds);
        HARNESS_CHECK([((SGRBarText *)titles.subviews.firstObject).title.text isEqual:@"Next"] &&
                      [((SGRBarText *)titles.subviews.lastObject).title.text isEqual:@"Previous"]);
        if (!delayed.boolValue) {
            sg_swipe.preview.traitOverrides.displayScale = 2;
            BarPixel interrupted = barPixel(sg_swipe.preview);
            HARNESS_CHECK(interrupted.g == 255 && interrupted.a == 255);
        }
        [pan send:UIGestureRecognizerStateCancelled];
        fixtureTime += 1;
        [pan advanceFrame];
        if (delayed.boolValue) deliver(@"Next", picture(UIColor.greenColor, @"B"));
        held(@"B");
        native.image = picture(UIColor.grayColor, nil);
        play(second);
        held(@"B");
        native.image = picture(UIColor.greenColor, @"B");
        unmasked();
    }
    pager.frame = pagerFrame;
    sg_state.reverse = @[third];
    sg_state.future = @[second];
    puts("PASS interrupted deceleration keeps the visible page through cancellation, delayed playback and native placeholder");

    for (NSInteger direction = 1; direction >= -1; direction -= 2) {
        pager.semanticContentAttribute = direction > 0 ? UISemanticContentAttributeForceLeftToRight :
                                                        UISemanticContentAttributeForceRightToLeft;
        sg_state.track = start;
        native.image = original;
        [pendingArtwork removeAllObjects];
        pager.contentOffset = CGPointMake(300, 0);
        pan.finger = CGPointMake(-10 * direction, 0);
        [pan send:UIGestureRecognizerStateBegan];
        pan.finger = CGPointMake(-30 * direction, 0);
        pager.contentOffset = CGPointMake(300 + 30 * direction, 0);
        [pan send:UIGestureRecognizerStateChanged];
        deliver(@"Next", picture(UIColor.greenColor, @"B"));
        UIImageView *towardB = (id)sg_swipe.preview.subviews.lastObject;
        pager.coasting = YES;
        [pan send:UIGestureRecognizerStateEnded];
        pager.contentOffset = CGPointMake(300 + 210 * direction, 0);
        [pan advanceFrame];
        HARNESS_CHECK(!towardB.hidden && round(towardB.frame.origin.x) == 12 * direction && !pendingArtwork[@"Previous"]);
        pager.contentOffset = CGPointMake(300 + 290 * direction, 0);
        [pan advanceFrame];
        CGRect beforeRebase = towardB.frame;
        pager.contentOffset = CGPointMake(300 - 10 * direction, 0);
        [pan advanceFrame];
        HARNESS_CHECK(!towardB.hidden && [SGAlbumCoverDigest(towardB.image) isEqual:@"B"] &&
                      towardB.frame.origin.x * direction > 0 && towardB.frame.origin.x * direction < 2 &&
                      CGRectEqualToRect(towardB.frame, beforeRebase) && !pendingArtwork[@"Previous"]);
        pager.contentOffset = CGPointMake(300, 0);
        pager.coasting = NO;
        [pan advanceFrame];
        fixtureTime += 1;
        held(@"B");
        native.image = picture(UIColor.greenColor, @"B");
        play(second);
        unmasked();
    }
    pager.semanticContentAttribute = UISemanticContentAttributeForceLeftToRight;
    puts("PASS fast 330 to 510 coast and off-center recycle keep B without requesting previous in LTR and RTL");

    for (NSNumber *atEnd in @[@NO, @YES]) {
        coast(NO);
        pager.coasting = !atEnd.boolValue;
        pager.contentOffset = CGPointMake(300, 0);
        [pan advanceFrame];
        HARNESS_CHECK(art.layer.mask && sg_swipe.preview.subviews.lastObject.frame.origin.x < 2);
        pager.coasting = NO;
        [pan advanceFrame];
        fixtureTime += 1;
        held(@"B");
        native.image = picture(UIColor.greenColor, @"B");
        play(second);
        unmasked();
    }
    sg_state.track = start;
    native.image = original;
    pan.finger = CGPointMake(-10, 0);
    [pan send:UIGestureRecognizerStateBegan];
    pan.finger = CGPointMake(-250, 0);
    pager.contentOffset = CGPointMake(550, 0);
    [pan send:UIGestureRecognizerStateChanged];
    pan.finger = CGPointMake(-60, 0);
    pager.contentOffset = CGPointMake(360, 0);
    [pan send:UIGestureRecognizerStateChanged];
    pan.finger = CGPointMake(60, 0);
    pager.contentOffset = CGPointMake(240, 0);
    [pan send:UIGestureRecognizerStateChanged];
    deliver(@"Previous", picture(UIColor.blueColor, @"C"));
    [pan send:UIGestureRecognizerStateChanged];
    UIImageView *reverseCover = (id)sg_swipe.preview.subviews.lastObject;
    HARNESS_CHECK(!reverseCover.hidden && reverseCover.frame.origin.x == -32 &&
                  [SGAlbumCoverDigest(reverseCover.image) isEqual:@"C"]);
    pager.coasting = YES;
    [pan send:UIGestureRecognizerStateEnded];
    pager.contentOffset = CGPointMake(300, 0);
    [pan advanceFrame];
    pager.coasting = NO;
    unmasked();
    puts("PASS deceleration recenter during and at end, finger reversal still cancels");

    sg_state.track = start;
    native.image = picture(UIColor.redColor, @"A");
    pager.contentOffset = CGPointMake(300, 0);
    pan.finger = CGPointMake(-10, 0);
    [feedback removeAllObjects];
    pager.moving = YES;
    [pan send:UIGestureRecognizerStateBegan];
    pan.finger = CGPointMake(-180, 0);
    pager.contentOffset = CGPointMake(480, 0);
    [pan send:UIGestureRecognizerStateChanged];
    deliver(@"Next", picture(UIColor.greenColor, @"B"));
    pager.contentOffset = CGPointMake(600, 0);
    pager.moving = NO;
    [pan send:UIGestureRecognizerStateEnded];
    HARNESS_AWAIT([feedback.lastObject isEqual:@(SGFeedbackSkip)]);
    play(third);
    fixtureTime += 1;
    [pan advanceFrame];
    deliver(@"Previous", picture(UIColor.blueColor, @"C"));
    held(@"C");
    native.image = picture(UIColor.blueColor, @"C");
    released();
    puts("PASS newer playback wins during settlement");

    commit();
    second.metadata = start.metadata;
    play(second);
    released();
    second.metadata = @{@"image_url": @"B", @"album_uri": @"spotify:album:custom"};
    commit();
    fixtureTime += 4;
    released();
    commit();
    play(second);
    native.image = picture(UIColor.grayColor, nil);
    held(@"B");
    fixtureTime += 4;
    held(@"B");
    native.image = nil;
    [sg_optionsWatcher playerStateDidReport:sg_state];
    held(@"B");
    native.image = picture(UIColor.greenColor, @"B");
    [sg_optionsWatcher playerStateDidReport:sg_state];
    released();
    beginCommit(NO);
    play(second);
    deliver(@"Next", nil);
    native.image = nil;
    fixtureTime += 4;
    released();
    commit();
    play(second);
    fixtureTime += 4;
    held(@"B");
    native.image = picture(UIColor.redColor, @"A");
    [sg_optionsWatcher playerStateDidReport:sg_state];
    held(@"B");
    native.image = picture(UIColor.greenColor, @"B");
    [sg_optionsWatcher playerStateDidReport:sg_state];
    released();
    commit();
    play(second);
    UIImageView *other = [[UIImageView alloc] initWithFrame:art.bounds];
    other.image = picture(UIColor.greenColor, @"B");
    [art addSubview:other];
    held(@"B");
    [other removeFromSuperview];
    HarnessPoster *poster = [[HarnessPoster alloc] initWithFrame:native.bounds];
    poster.image = picture(UIColor.purpleColor, @"B");
    [native addSubview:poster];
    held(@"B");
    customHost = native;
    released();
    [poster removeFromSuperview];
    customHost = nil;
    commit();
    play(second);
    fixtureTime += 4;
    held(@"B");
    [NSNotificationCenter.defaultCenter postNotificationName:SGPlayerTransitionNotification object:nil];
    released();
    puts("PASS shared album, rejected skip, untagged expiry, parked mismatch, custom selection and lifecycle reset");
    sg_state.track = start;
    native.image = original;
    [feedback removeAllObjects];
    pager.moving = NO;
    harnessMotion = allowMotion;
    pan.finger = CGPointMake(-75, 0);
    pager.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
    pager.contentOffset = CGPointMake(300, 0);
    [pan send:UIGestureRecognizerStateBegan];
    pager.contentOffset = CGPointMake(225, 0);
    [pan send:UIGestureRecognizerStateChanged];
    SGRBarText *rtlText = (id)sg_swipe.metadataPreview.subviews.lastObject;
    HARNESS_CHECK([rtlText.title.text isEqual:@"Next"] && rtlText.frame.origin.x == -225);
    [NSNotificationCenter.defaultCenter postNotificationName:SGPlayerTransitionNotification object:nil];
    HARNESS_CHECK(!art.layer.mask && !pager.layer.mask && !sg_swipe.preview && !sg_swipe.metadataPreview);
    pager.semanticContentAttribute = UISemanticContentAttributeForceLeftToRight;
    sg_state.reverse = @[];
    pager.contentOffset = CGPointZero;
    pan.finger = CGPointMake(170, 0);
    [pan send:UIGestureRecognizerStateBegan];
    CGFloat resisted = sg_swipe.metadataPreview.subviews.firstObject.frame.origin.x;
    HARNESS_CHECK(resisted > 0 && resisted < 170);
    [pan send:UIGestureRecognizerStateEnded];
    HARNESS_AWAIT(feedback.count);
    fixtureTime += 1;
    HARNESS_AWAIT(feedback.count && !pager.layer.mask && !art.layer.mask);
    HARNESS_CHECK([feedback isEqual:@[@(SGFeedbackEdge)]]);
    [sg_swipe followPager:nil artwork:nil];
    [pan send:UIGestureRecognizerStateBegan];
    [pan send:UIGestureRecognizerStateCancelled];
    HARNESS_CHECK(feedback.count == 1 && !sg_player.skips);
    [page removeFromSuperview];
    pager.contentOffset = CGPointMake(300, 0);
    pan.finger = CGPointMake(-75, 0);
    harnessMotion = reduceMotion;
    [sg_swipe followPager:pager artwork:art];
    for (NSNumber *formatted in @[@NO, @YES]) {
        if (formatted.boolValue) {
            SGSetEnabled(SGKeyLyricsSimplifyTitles, YES);
            sg_showTitles = showTitlesEnabled();
        }
        sg_state = [SPTPlayerState new];
        sg_state.track = makeTrack(@"Echo", @"First");
        sg_state.track.URI = @"spotify:track:a";
        SPTPlayerTrack *neighbor = makeTrack(@"Echo", @"Second");
        neighbor.URI = @"spotify:track:b";
        neighbor.metadata = @{@"image_url": @"B"};
        sg_state.future = @[neighbor];
        native.image = original;
        UIView *settled = makePage(@"Echo", nil, NO, @"Second");
        UIView *candidate = formatted.boolValue ? settled : makePage(@"Echo", nil, NO, @"First");
        candidate.frame = CGRectMake(600, 0, 300, 56);
        [pager addSubview:candidate];
        placeText(candidate);
        [pan send:UIGestureRecognizerStateBegan];
        pager.contentOffset = CGPointMake(375, 0);
        [pan send:UIGestureRecognizerStateChanged];
        SGRBarText *preview = (id)sg_swipe.metadataPreview.subviews.lastObject;
        HARNESS_CHECK([preview.title.text isEqual:(formatted.boolValue ? @"Title b" : @"Echo")] &&
                      [preview.artists.text isEqual:(formatted.boolValue ? @"Artist b" : @"Second")]);
        pager.contentOffset = CGPointMake(600, 0);
        [pan send:UIGestureRecognizerStateEnded];
        [pan advanceFrame];
        native.image = picture(UIColor.greenColor, @"B");
        play(neighbor);
        HARNESS_CHECK(!sg_swipe.metadataPreview && !pager.layer.mask);
        [candidate removeFromSuperview];
        pager.contentOffset = CGPointMake(300, 0);
        settled.frame = CGRectMake(300, 0, 300, 56);
        [pager addSubview:settled];
        placeText(settled);
        SGRBarText *actual = objc_getAssociatedObject(settled, &kTextKey);
        HARNESS_CHECK([preview.title.text isEqual:actual.title.text] && [preview.artists.text isEqual:actual.artists.text]);
        [settled removeFromSuperview];
    }
    [sg_swipe followPager:nil artwork:nil];
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyLyricsSimplifyTitles];
    SGPrefsChanged();
    sg_showTitles = showTitlesEnabled();
    puts("PASS same-title swipe rejects recycled artist and preserves formatted title and artist at rest");
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyBarTrackDepth];
    harnessMotion = useHostMotion;
    [pager removeFromSuperview];
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyMiniTint];
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyMiniTintMode];
    SGPrefsChanged();
    [center postNotificationName:SGRKeyMiniTintMode object:nil];
    HARNESS_CHECK(!pane.contentView.subviews.count && pane.effect);
    [container removeFromSuperview];
    sg_cardGlass = nil;
    [art removeFromSuperview];
    sg_state = saved;
    sg_player = nil;
    pendingArtwork = nil;
    feedback = nil;
    puts("PASS native title and cover progress, shared detent, skip, reverse, cancel, reduced motion, edge and isolation");
}
