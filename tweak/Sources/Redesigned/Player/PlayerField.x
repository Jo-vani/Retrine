// Player redesign: the artwork field behind the full screen player, and what the switch forces.
//
// Tree (trees/clean/player/01.txt:449): NPVBackgroundViewController's view is a plane inside the NPV's
// own list (scrolling_npv_collection_view), painted the album color with Spotify's gradients
// (NPVGradientView) stacked on it. Its top stays at the top of the content and it grows as the list
// scrolls (874 at rest, 1495 and 2144 further down, 02.txt:757, 03.txt:861), so a field inside it
// scrolls with the cards and is laid out again on every scroll frame: the hook only compares a frame.
// The field goes on top of the plane's own subviews, so Spotify's gradients are covered rather than
// fought over, and nothing depends on a repaint hook.
//
// With Moving background on (SGRKeyPlayerMotion, the default) the field is the Kit's moving field of the
// artwork's colors (SGRFlow.h) rather than the still blurred artwork; a paused song holds it still.
//
// The picture comes from the Kit's now playing artwork, keyed on the picture the playing track names
// (SGRBridges.h, issue #58): the Kit's own fetch of it, the now playing bar's 40pt cover, published by
// the Kit, and the player's own 354pt cover, published by PlayerArtwork.x from the settled cell of the
// sideways list of covers (AccessibleCollectionView, 01.txt:28, one CoverArtCellImpl per queued track,
// the ones out of view hidden). Until the first picture has been read the field takes the color
// Spotify already has for the player, from -[NPVBackgroundViewController
// backgroundViewModel:didChangeColor:playerState:] (objc-methods.txt:57949).
#import "Core/SGCore.h"
#import "Core/SGVisualMode.h"
#import "Core/SGPowerMode.h"
#import "Settings/SGModPage.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Lyrics/LyricsLook.h"
#import "Player.h"
#import "Redesigned/Theme/PlayerSkin.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/Player/PlayerEvents.h"
#import "Shared/Player/SGPlayingArtwork.h"
#import "Redesigned/Kit/SGRAnimatedCovers.h"

// Past the plane's edges: above for the pull that dismisses the player, below for the bounce at the end
// of the cards.
static const UIEdgeInsets kBleed = {200, 0, 600, 0};
static char kFieldKey;
static __weak SGRArtworkField *sg_field;
// Spotify's color for the player, which can arrive before the plane has laid out once.
static UIColor *sg_spotifyColor;
static NSString *sg_spotifyColorTrack;

NSNotificationName const SGRPlayerVisibilityDidChangeNotification = @"SGRPlayerVisibilityDidChangeNotification";
static BOOL sg_disappeared, sg_wasVisible;
static BOOL sg_closing, sg_wasClosing;
static BOOL sg_appeared, sg_resigned;
static BOOL sg_inkHidden;
static NSHashTable *sg_backgroundedScenes;
static __weak id sg_followedMorph;
static __weak UIWindow *sg_coveredWindow;
static CGRect sg_coveredRect;

static id fieldWindowScene(UIWindow *window) {
    return [window respondsToSelector:@selector(windowScene)] ? window.windowScene : nil;
}

static BOOL fieldSceneBackgrounded(UIWindow *window) {
    id scene = fieldWindowScene(window);
    if (!scene) return NO;
    if ([sg_backgroundedScenes containsObject:scene]) return YES;
    return [scene respondsToSelector:@selector(activationState)] &&
        [(UIWindowScene *)scene activationState] == UISceneActivationStateBackground;
}

BOOL SGRPlayerIsVisible(void) {
    UIWindow *window = sg_field.window;
    if (sg_disappeared || !window) return NO;
    UIView *draggedOverlay = nil;
    if (sg_closing) {
        UIResponder *owner = sg_field.superview.nextResponder;
        if ([owner isKindOfClass:UIViewController.class]) {
            id<UIViewControllerTransitionCoordinator> coordinator = ((UIViewController *)owner).transitionCoordinator;
            if (coordinator.initiallyInteractive) draggedOverlay = [coordinator viewForKey:UITransitionContextFromViewKey];
        }
    }
    for (UIView *view = sg_field; view; view = view.superview) {
        if (view.hidden) return NO;
        // The compact animator writes the overlay's offscreen endpoint as
        // soon as the drag begins; its descendants are still being displayed.
        if (view == draggedOverlay) return YES;
        if (view.alpha <= 0.01) return NO;
    }
    return CGRectIntersectsRect(window.bounds, [sg_field convertRect:sg_field.bounds toView:window]);
}

CGRect SGRSettledPlayerRect(UIWindow *window) {
    return window && window == sg_coveredWindow ? sg_coveredRect : CGRectNull;
}

// The player's close has begun (viewWillDisappear) and is not over: a drag that may yet be let go, or a close on its
// way. The close is over at viewDidDisappear, viewDidAppear (a drag let go back) or the coordinator's end,
// and each posts the visibility notification, so what waited for it (PlayerMotion.x) learns which it was.
BOOL SGRPlayerClosePending(void) {
    return sg_closing && !sg_disappeared && sg_field.window != nil;
}

static void updateFieldVisibility(BOOL visible) {
    // A close dragged and not over still shows the player under the finger, though the animator's end alpha makes it
    // read as not visible: the field goes on drawing until the close ends (viewDidDisappear, the coordinator's end or
    // the field leaving its window), each of which calls visibilityChanged again. A separate window can hide the
    // portrait player while its own view stays onscreen.
    sg_field.offscreen = (!visible && !SGRPlayerClosePending()) || SGRPlayerLandscapeCovers(sg_field.window);
    BOOL sampling = visible && !sg_field.offscreen && sg_appeared && !sg_resigned && !sg_inkHidden &&
        !fieldSceneBackgrounded(sg_field.window) &&
        UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
    SGRBackdropInkSetSource(sampling ? sg_field : nil, sampling && !sg_field.backdropCovered &&
        (sg_field.artworkMoving || SGRPlayerMotionMoving() || SGRPlayerVisualiserMoving()));
}

void SGRPlayerInkHidden(BOOL hidden) {
    if (sg_inkHidden == hidden) return;
    sg_inkHidden = hidden;
    updateFieldVisibility(SGRPlayerIsVisible());
}

static void visibilityChanged(void) {
    BOOL visible = SGRPlayerIsVisible();
    updateFieldVisibility(visible);
    UIWindow *window = sg_appeared && visible && !sg_followedMorph ? sg_field.window : nil;
    CGRect rect = window ? SGRVisibleRectInWindow(sg_field) : CGRectNull;
    BOOL closing = SGRPlayerClosePending();
    if (visible == sg_wasVisible && closing == sg_wasClosing && window == sg_coveredWindow &&
        (!window || CGRectEqualToRect(rect, sg_coveredRect))) return;
    sg_wasVisible = visible;
    sg_wasClosing = closing;
    sg_coveredWindow = window;
    sg_coveredRect = rect;
    SGRBackdropInkFollow(0);
    [NSNotificationCenter.defaultCenter postNotificationName:SGRPlayerVisibilityDidChangeNotification object:nil];
}

SGRArtworkField *SGRPlayerField(void) {
    return sg_field;
}

// CompactOverlayTransition's follower can still transform the field after didAppear and
// the coordinator's completion. Neither applying nor removing a sublayerTransform lays
// the field out. Only publish coverage after the owner restores its geometry.
void SGRPlayerFieldMorphChanged(id morph, BOOL active) {
    if ((sg_followedMorph == morph) == active) return;
    sg_followedMorph = active ? morph : nil;
    visibilityChanged();
}

SGRPlayerBackgroundKind SGRPlayerBackground(void) {
    if (SGCurrentVisualMode()) {
        NSInteger mode = SGInt(SGKeyModePlayerBackground, SGRPlayerBackgroundScene);
        return mode >= SGRPlayerBackgroundStill && mode <= SGRPlayerBackgroundScene ?
            (SGRPlayerBackgroundKind)mode : SGRPlayerBackgroundScene;
    }
    NSInteger kind = SGInt(SGRKeyPlayerBackground, SGEnabled(SGRKeyPlayerMotion) ? SGRPlayerBackgroundColours : SGRPlayerBackgroundStill);
    return kind >= SGRPlayerBackgroundStill && kind <= SGRPlayerBackgroundPhoto ? kind : SGRPlayerBackgroundColours;
}

SGRPlayerBackgroundKind SGRPlayerRenderedBackground(void) {
    SGRPlayerBackgroundKind choice = SGRPlayerBackground();
    return SGRPlayerBackgroundFromArtwork(choice) && SGOptimizedModeActive() ? SGRPlayerBackgroundStill : choice;
}

static char kControlsBlur, kControlsStack, kControlsTitle;

@interface SGRPlayerBlurMask : UIView
@end
@implementation SGRPlayerBlurMask
+ (Class)layerClass { return CAGradientLayer.class; }
@end

static BOOL controlsBlurEnabled(void) {
    return SGHidden(SGRKeyPlayerControlsBlur) && !SGOptimizedModeActive() && !SGRReduceTransparency()
        && SGRPlayerBackground() != SGRPlayerBackgroundBlack;
}

void SGRPlayerPlaceControlsBlur(UIView *background, CGFloat titleTop, CGFloat bottom) {
    UIView *host = background.superview;
    UIVisualEffectView *blur = objc_getAssociatedObject(background, &kControlsBlur);
    if (!host || bottom <= titleTop || !controlsBlurEnabled()) {
        if (blur) {
            [blur removeFromSuperview];
            objc_setAssociatedObject(background, &kControlsBlur, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return;
    }
    CGFloat top = MAX(0, floor(titleTop - MIN(84, (bottom - titleTop) / 4)));
    CGRect frame = CGRectMake(0, top, host.bounds.size.width, ceil(bottom) - top);
    if (!blur) {
        blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]];
        blur.accessibilityIdentifier = @"retrine.player.controlsBlur";
        blur.userInteractionEnabled = NO;
        blur.accessibilityElementsHidden = YES;
        objc_setAssociatedObject(background, &kControlsBlur, blur, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (!CGRectEqualToRect(blur.frame, frame)) {
        blur.frame = frame;
        UIView *mask = blur.maskView;
        if (!mask) {
            mask = [SGRPlayerBlurMask new];
            CAGradientLayer *fade = (CAGradientLayer *)mask.layer;
            id clear = (id)UIColor.clearColor.CGColor, soft = (id)[UIColor colorWithWhite:0 alpha:0.64].CGColor;
            fade.colors = @[clear, soft, soft, clear];
            fade.locations = @[@0, @0.2, @0.87, @1];
        }
        mask.frame = blur.bounds;
        blur.maskView = mask;
    }
    if (blur.superview != host || host.subviews.lastObject == background)
        [host insertSubview:blur aboveSubview:background];
}

void SGRPlayerRefreshControlsBlur(void) {
    SGRArtworkField *field = sg_field;
    if (!field) return;
    UIView *plane = field.superview;
    if (!field.window || field.offscreen || SGRPlayerPageOpen() || !controlsBlurEnabled()) {
        SGRPlayerPlaceControlsBlur(field, 0, 0);
        return;
    }
    UIView *list = plane.superview;
    while (list && ![list isKindOfClass:UIScrollView.class]) list = list.superview;
    UIView *stack = SGRFindByIdentifier(list, @"npv.bottomStackView", &kControlsStack);
    UIView *title = SGRFindByIdentifier(stack, @"now-playing-title-label", &kControlsTitle);
    UIView *footer = [stack isKindOfClass:UIStackView.class] ? ((UIStackView *)stack).arrangedSubviews.lastObject : nil;
    CGFloat screen = MIN(field.window.bounds.size.height, plane.bounds.size.height);
    CGFloat top = title ? CGRectGetMinY([title convertRect:title.bounds toView:plane]) : 0;
    CGFloat end = footer ? CGRectGetMidY([footer convertRect:footer.bounds toView:plane]) : 0;
    if (top < screen * 0.25 || top > screen * 0.85) top = screen * 0.6;
    if (end <= top || end > screen) end = screen - field.window.safeAreaInsets.bottom;
    SGRPlayerPlaceControlsBlur(field, top, end);
}

static NSUInteger sg_backgroundGeneration;

static void reconcileField(BOOL motionChanged) {
    if (!sg_field) return;
    if (SGRPlayerBackgroundFromArtwork(SGRPlayerBackground())) SGRPlayerHoldField();
    SGRPlayerBackdropLaidOut(sg_field);
    if (motionChanged) SGRPlayerBackgroundDidChange();
    SGRPlayerMotionFieldLaidOut();
    SGRPlayerVisualiserUpdate();
    SGRPlayerHoldField();
    SGRPlayerRefreshControlsBlur();
}

static void commitBackground(SGRPlayerBackgroundKind kind, dispatch_block_t changed) {
    SGRPlayerBackgroundKind old = SGRPlayerBackground();
    if (old == kind) return;
    if (!SGRPlayerBackgroundFromArtwork(kind) && SGRPlayerBackgroundFromArtwork(old))
        SGSetInt(SGRKeyPlayerArtworkBackground, old);
    SGSetInt(SGCurrentVisualMode() ? SGKeyModePlayerBackground : SGRKeyPlayerBackground, kind);
    BOOL motionChanged = kind == SGRPlayerBackgroundAnimated || old == SGRPlayerBackgroundAnimated;
    if (sg_field.window) reconcileField(motionChanged);
    else if (motionChanged) SGRPlayerBackgroundDidChange();
    SGRBackdropInkFollow(0);
    if (changed) changed();
}

void SGRSelectPlayerBackground(SGRPlayerBackgroundKind kind, UIViewController *host, dispatch_block_t changed) {
    NSUInteger token = ++sg_backgroundGeneration;
    if (kind != SGRPlayerBackgroundPhoto || kind == SGRPlayerBackground()) {
        commitBackground(kind, changed);
        return;
    }
    __weak UIViewController *weakHost = host;
    SGRPlayerLoadPhoto(^(BOOL available) {
        if (token != sg_backgroundGeneration) return;
        if (available) {
            commitBackground(kind, changed);
            return;
        }
        UIViewController *page = weakHost;
        if (!page.viewIfLoaded.window || page.presentedViewController || page.navigationController.presentedViewController || page.isBeingDismissed ||
            page.navigationController.isBeingDismissed || page.isMovingFromParentViewController ||
            (page.navigationController && page.navigationController.topViewController != page)) return;
        SGRPlayerPickPhoto(page, ^(BOOL stored) {
            if (stored && token == sg_backgroundGeneration) commitBackground(kind, changed);
        });
    });
}

SGRPlayerBackgroundKind SGRPlayerArtworkBackground(void) {
    SGRPlayerBackgroundKind kind = SGRPlayerBackground();
    if (SGRPlayerBackgroundFromArtwork(kind)) return kind;
    NSInteger last = SGInt(SGRKeyPlayerArtworkBackground, SGRPlayerBackgroundColours);
    return last >= SGRPlayerBackgroundStill && last <= SGRPlayerBackgroundVisualiser ? last : SGRPlayerBackgroundColours;
}

static SGRPlayerBackgroundKind noClipKind(NSInteger value) {
    return value >= SGRPlayerBackgroundStill && value <= SGRPlayerBackgroundFluid ? value : SGRPlayerBackgroundFluid;
}

SGRPlayerBackgroundKind SGRPlayerNoClipBackground(void) {
    return noClipKind(SGInt(SGRKeyPlayerNoClipBackground, SGRPlayerBackgroundFluid));
}

void SGRSetPlayerNoClipBackground(SGRPlayerBackgroundKind kind) {
    SGSetInt(SGRKeyPlayerNoClipBackground, noClipKind(kind));
    SGRPlayerHoldField();
}

// What the field shows for a song without a clip. The full-screen cover and the Visualizer are choices of their own on
// the same menu (PlayerSettings.m, pickNoClip) that leave an earlier Still or Colors stored: under them the field is
// Fluid, the Visualizer's hills drawn over it and the cover over it where the full-screen still cannot be shown.
static SGRPlayerBackgroundKind noClipFieldKind(void) {
    return SGRPlayerStillOn() || SGRPlayerAnimatedVisualiserOn() ? SGRPlayerBackgroundFluid : SGRPlayerNoClipBackground();
}

void SGRPlayerConfigureField(SGRArtworkField *field, BOOL withoutClip) {
    if (SGOptimizedModeActive() || SGRPlayerBackground() == SGRPlayerBackgroundScene) {
        field.showsBackdrop = NO;
        field.flows = NO;
        field.fluid = NO;
        return;
    }
    SGRPlayerBackgroundKind kind = SGRPlayerArtworkBackground();
    if (kind == SGRPlayerBackgroundAnimated) kind = withoutClip ? noClipFieldKind() : SGRPlayerBackgroundFluid;
    field.flows = kind == SGRPlayerBackgroundColours;
    field.fluid = kind == SGRPlayerBackgroundFluid || kind == SGRPlayerBackgroundVisualiser;
    field.showsBackdrop = YES;
}

NSArray<NSString *> *SGRPlayerBackgroundNames(void) {
    return @[SGL(@"settings.player.background.still", @"Still"), SGL(@"settings.player.background.colors", @"Colors"),
             SGL(@"settings.player.background.fluid", @"Fluid"), SGL(@"settings.player.background.animated", @"Animated"),
             SGL(@"settings.player.background.visualizer", @"Visualizer")];
}

BOOL SGRPlayerNoClipHoldEnabled(void) {
    return SGHidden(SGRKeyPlayerHoldNoClip) && SGRPlayerBackground() == SGRPlayerBackgroundAnimated &&
        !SGRPlayerStillOn() && !SGRPlayerAnimatedVisualiserOn() && SGRPlayerNoClipBackground() != SGRPlayerBackgroundStill;
}

// A paused song holds the colors still, the way it rests the cover (PlayerArtwork.x), and so does what lies over
// the field: an animated artwork's clip, which covers it (PlayerMotion.x), or the Visualizer's hills, which are
// the one thing moving.
static BOOL fieldHeld(BOOL withoutClip) {
    return sg_field.offscreen || SGPlayerState().isPaused || SGRPlayerSkinShowing() ||
        SGRPlayerMotionShowing() || SGRPlayerVisualiserShowing() || SGRPlayerBackdropShowing() ||
        (withoutClip && SGRPlayerNoClipHoldEnabled());
}

void SGRPlayerHoldField(void) {
    if (!sg_field) return;
    SGRPlayerLandscapeBackgroundChanged();
    BOOL withoutClip = SGRPlayerTrackHasNoClip();
    updateFieldVisibility(SGRPlayerIsVisible());
    SGRPlayerConfigureField(sg_field, withoutClip);
    sg_field.motionHeld = fieldHeld(withoutClip);
}

#pragma mark - the field

// Prepare the palette before the player's plane exists; only the attached field owns visibility.
static SGRArtworkField *sg_preparedField;
static id sg_preparedIdentity;
static UIImage *prepareOpeningArtwork(void);

// Follow the cover: the most colorful of the cover's five colors (its quarters and the whole), once per artwork. A
// white wall behind a pink subject has the wall as the whole's color, too gray to give an accent.
static UIImage *sg_deferredCover;
static BOOL sg_coverDeferred;
static NSString *sg_followedCoverID;
static NSUInteger sg_coverGeneration;

static BOOL fieldAppIsActive(void) {
    UIWindow *window = sg_field.window;
    UIWindowScene *scene = window.windowScene;
    return !sg_resigned && SGRArtworkAppIsActive() && SGRArtworkSceneCanPrepare(window) &&
        (!scene || scene.activationState == UISceneActivationStateForegroundActive);
}

static void readCoverAccent(UIImage *image) {
    NSUInteger generation = sg_coverGeneration;
    [SGRPalette paletteForImage:image request:(SGRPaletteRequest){.flow = YES} completion:^(SGRPalette *palette) {
        if (generation != sg_coverGeneration) return;
        if (!fieldAppIsActive()) {
            sg_coverDeferred = YES;
            sg_deferredCover = image;
            return;
        }
        UIColor *best = nil;
        CGFloat bestSaturation = -1;
        for (UIColor *color in palette.flowColors) {
            CGFloat h, saturation, v, a;
            if ([color getHue:&h saturation:&saturation brightness:&v alpha:&a] && saturation > bestSaturation) {
                best = color;
                bestSaturation = saturation;
            }
        }
        if (SGRPlayerFollowsCover()) SGRPlayerSetCoverAccent(best);
        if (image == SGCurrentArtwork() && image == SGRCurrentTrackArtwork(NULL)) SGRSetLyricsCoverColor(best);
    }];
}

static void followCover(UIImage *image, NSString *identity) {
    if (!SGRPlayerFollowsCover() && SGRLyricsColorModeNow() != SGRLyricsColorCover) {
        sg_followedCoverID = nil;
        sg_coverGeneration++;
        sg_coverDeferred = NO;
        sg_deferredCover = nil;
        SGRSetLyricsCoverColor(nil);
        return;
    }
    if (!sg_coverDeferred && identity && [identity isEqualToString:sg_followedCoverID]) return;
    sg_followedCoverID = [identity copy];
    sg_coverGeneration++;
    sg_coverDeferred = !fieldAppIsActive();
    sg_deferredCover = sg_coverDeferred ? image : nil;
    if (sg_coverDeferred) return;
    SGRSetLyricsCoverColor(nil);
    if (image) readCoverAccent(image);
    else if (SGRPlayerFollowsCover()) SGRPlayerSetCoverAccent(nil);
}

static void refreshLyricsCover(void) {
    NSString *identity = nil;
    UIImage *image = SGRCurrentTrackArtwork(&identity);
    if (!image || image != SGCurrentArtwork()) {
        // Withdrawal keeps the displayed frame and its control accent, not the lyrics tint.
        sg_followedCoverID = nil;
        if (fieldAppIsActive()) SGRSetLyricsCoverColor(nil);
        return;
    }
    followCover(image, identity);
}

static void resumeCoverAccent(void) {
    if (!fieldAppIsActive()) return;
    if (sg_coverDeferred) followCover(sg_deferredCover, sg_followedCoverID);
    if (SGRLyricsColorModeNow() == SGRLyricsColorCover) refreshLyricsCover();
}

static void observeCurrentCover(void) {
    [NSNotificationCenter.defaultCenter addObserverForName:SGCurrentArtworkDidChange object:nil queue:nil usingBlock:^(NSNotification *note) {
        if (SGRLyricsColorModeNow() == SGRLyricsColorCover || !SGCurrentArtwork()) refreshLyricsCover();
    }];
}

static void displayCover(SGRArtworkField *field, UIImage *image, NSString *identity, BOOL waiting, UIColor *color, BOOL animated) {
    if (waiting) {
        followCover(nil, nil);
        if (!color) {
            [field retireArtwork];
            return;
        }
        image = nil;
    }
    if (image) [field setArtwork:image identity:identity animated:animated];
    else [field clearArtwork];
    [field setProvisionalColor:color];
    if (!waiting) followCover(image, identity);
}

static void showArtwork(SGRArtworkField *field, BOOL animated) {
    NSString *owner = nil, *identity = nil;
    UIImage *image = SGRNowPlayingArtwork(&owner, &identity);
    SPTPlayerTrack *track = SGPlayerState().track;
    NSString *playing = SGURIString(track.URI);
    UIColor *color = [playing isEqualToString:sg_spotifyColorTrack] ? sg_spotifyColor : nil;
    BOOL waiting = playing && image && ![owner isEqualToString:playing] && (color || SGRPlayerPageOpen() || SGRPlayerTwoColumns());
    if (!playing || (waiting && !SGRTrackArtworkSource(track, NULL))) {
        waiting = NO;
        image = nil;
        identity = nil;
    }
    displayCover(field, image, identity, waiting, color, animated);
}

void SGRPlayerRefreshFieldArtwork(void) {
    if (sg_field) showArtwork(sg_field, YES);
    else if (sg_preparedField) prepareOpeningArtwork();
}

static void prepareField(SGRArtworkField *field) {
    field.offscreen = YES;
    field.motionHeld = YES;
    field.backdropCovered = !SGRPlayerBackgroundFromArtwork(SGRPlayerBackground());
    // Under black or a photo the field is made as the artwork's last choice, so going back to it needs no restart.
    SGRPlayerConfigureField(field, SGRPlayerTrackHasNoClip());
    field.bleed = kBleed;
    showArtwork(field, NO);
}

static void discardPreparedField(void) {
    sg_preparedField = nil;
    sg_preparedIdentity = nil;
}

static UIImage *prepareOpeningArtwork(void) {
    NSString *identity = nil;
    UIImage *image = SGRCurrentTrackArtwork(&identity);
    if (!image) {
        discardPreparedField();
        return nil;
    }
    id key = (id)identity ?: image;
    if (![sg_preparedIdentity isEqual:key]) {
        // A field retains its last painted color until the next palette arrives.
        sg_preparedField = [[SGRArtworkField alloc] initWithFrame:CGRectZero];
        sg_preparedIdentity = key;
    }
    prepareField(sg_preparedField);
    return image;
}

static UIColor *openingSample(CGImageRef image) {
    if (!image) return nil;
    // Prefer a chromatic patch over the grey average of complementary cover colors.
    enum { side = 4 };
    uint8_t pixels[side * side][4] = {};
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef ctx = CGBitmapContextCreate(pixels, side, side, 8, side * 4, space,
        kCGBitmapByteOrder32Big | (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if (!ctx) return nil;
    CGContextDrawImage(ctx, CGRectMake(0, 0, side, side), image);
    CGContextRelease(ctx);
    const uint8_t *best = NULL;
    int chroma = -1;
    for (int i = 0; i < side * side; i++) {
        const uint8_t *p = pixels[i];
        int range = MAX(MAX(p[0], p[1]), p[2]) - MIN(MIN(p[0], p[1]), p[2]);
        if (p[3] && range > chroma) { best = p; chroma = range; }
    }
    if (!best) return nil;
    CGFloat alpha = best[3];
    return SGRNonTokenRGB(best[0] / alpha, best[1] / alpha, best[2] / alpha);
}

UIColor *SGRPlayerOpeningColor(void) {
    if (SGRPlayerBackdropShowing() || !SGRPlayerBackgroundFromArtwork(SGRPlayerBackground())) return UIColor.blackColor;
    UIImage *image = sg_field ? SGRCurrentTrackArtwork(NULL) : prepareOpeningArtwork();
    SGRArtworkField *field = sg_field ?: sg_preparedField;
    if (image && !field.resolvedColor) [field setProvisionalColor:openingSample(image.CGImage)];
    return field.fieldColor ?: UIColor.blackColor;
}

static SGRArtworkField *fieldIn(UIView *plane) {
    SGRArtworkField *field = objc_getAssociatedObject(plane, &kFieldKey);
    if (field) return field;
    field = sg_preparedField ?: [[SGRArtworkField alloc] initWithFrame:plane.bounds];
    discardPreparedField();
    field.frame = plane.bounds;
    objc_setAssociatedObject(plane, &kFieldKey, field, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    sg_field = field;
    prepareField(field);
    __weak SGRArtworkField *weakField = field;
    field.backdropChanged = ^(NSTimeInterval duration) {
        if (weakField != sg_field) return;
        updateFieldVisibility(SGRPlayerIsVisible());
        SGRBackdropInkFollow(duration);
    };
    SGRObserveVisibility(field, ^{ visibilityChanged(); });
    SGLog(@"redesign player: field in the background plane %.0fx%.0f, artwork %@, color %@", plane.bounds.size.width, plane.bounds.size.height,
          SGRNowPlayingArtwork(NULL, NULL) ? @"ready" : @"not read yet", field.resolvedColor ? @"read" : @"not read yet");
    return field;
}

%hook _TtC21NowPlaying_ScrollImpl27NPVBackgroundViewController
- (void)viewWillAppear:(BOOL)animated {
    [SGRExtraCovers() playerWillChange:(UIViewController *)self opening:YES];
    %orig;
    sg_disappeared = NO;
    visibilityChanged();
}
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    [SGRExtraCovers() playerDidChange:(UIViewController *)self visible:YES];
    sg_appeared = YES;
    sg_closing = NO;
    visibilityChanged();
}
- (void)viewWillDisappear:(BOOL)animated {
    [SGRExtraCovers() playerWillChange:(UIViewController *)self opening:NO];
    sg_appeared = NO;
    sg_closing = YES;
    visibilityChanged();
    %orig;
}
- (void)viewDidDisappear:(BOOL)animated {
    %orig;
    sg_disappeared = YES;
    [SGRExtraCovers() playerDidChange:(UIViewController *)self visible:NO];
    sg_closing = NO;
    visibilityChanged();
}
- (void)viewDidLayoutSubviews {
    %orig;
    UIView *plane = ((UIViewController *)self).viewIfLoaded;
    if (!plane || plane.bounds.size.height < 200) return;
    SGRArtworkField *field = fieldIn(plane);
    sg_field = field;
    SGRSetNowPlayingArtworkHost(field);
    if (field.superview != plane) {
        // didMoveToWindow can resume a deferred cover during addSubview:. Give the field
        // its opaque backdrop (or the clip's actual fade state) before it reaches the window.
        if (!field.covered && SGRPlayerMotionShowing()) SGRPlayerMotionFieldLaidOut();
        [plane addSubview:field];
    } else {
        NSArray<UIView *> *layers = plane.subviews;
        BOOL blurOverField = layers.count >= 2 && layers.lastObject == objc_getAssociatedObject(field, &kControlsBlur)
            && layers[layers.count - 2] == field;
        if (layers.lastObject != field && !blurOverField) [plane bringSubviewToFront:field];
    }
    if (!CGRectEqualToRect(field.frame, plane.bounds)) {
        field.frame = plane.bounds;
        SGRBackdropInkFollow(0);
    }
    visibilityChanged();
    reconcileField(NO);
}

- (void)backgroundViewModel:(id)model didChangeColor:(id)color playerState:(id)state {
    %orig;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ SGLog(@"redesign player: Spotify's color %@ (%@), state %@", color, [color class], [state class]); });
    if (![color isKindOfClass:UIColor.class]) return;
    if (![state respondsToSelector:@selector(track)]) return;
    NSString *source = SGURIString(((SPTPlayerState *)state).track.URI);
    NSString *playing = SGURIString(SGPlayerState().track.URI);
    if (![source isEqualToString:playing]) return;
    sg_spotifyColor = color;
    sg_spotifyColorTrack = [source copy];
    UIView *plane = ((UIViewController *)self).viewIfLoaded;
    SGRArtworkField *field = plane ? objc_getAssociatedObject(plane, &kFieldKey) : nil;
    if (field) showArtwork(field, YES);
}
%end

#pragma mark - Canvas

// The artwork is the picture; Spotify's Canvas video would cover the field and the corners. The player makes
// its Canvas cell (CanvasNowPlayingCell) only for a track whose metadata names a Canvas, so the keys move under
// SGMotionHiddenCanvas. ios-feature-canvas.canvas_enabled stays on: forced off, it also took the Canvas off the
// share sheet's story card (issue #87), which finds it without these keys.
static char kTrackMetadataKey;

%hook SPTPlayerTrack
- (NSDictionary *)metadata {
    NSDictionary *metadata = %orig;
    if (!metadata) return nil;
    // Read for every track many times a second, so the stripped copy is kept beside the dictionary it copies,
    // as LyricsHook.x does. A local file's edit (LocalFileInfo.x) hands out a new one, which is looked at again.
    NSArray *cached = objc_getAssociatedObject(self, &kTrackMetadataKey);
    if (cached.firstObject == metadata) return cached.lastObject;
    NSMutableDictionary *stripped = nil;
    for (NSString *key in metadata) {
        if (![key hasPrefix:@"canvas."]) continue;
        if (!stripped) stripped = [metadata mutableCopy];
        stripped[[SGMotionHiddenCanvas stringByAppendingString:key]] = metadata[key];
        [stripped removeObjectForKey:key];
    }
    NSDictionary *result = stripped ? [stripped copy] : metadata;   // handed out again, so unchangeable
    objc_setAssociatedObject(self, &kTrackMetadataKey, @[metadata, result], OBJC_ASSOCIATION_RETAIN);
    return result;
}
%end

@interface SGRPlayerCoverWatcher : NSObject <SGPlayerStateObserver>
@end

@implementation SGRPlayerCoverWatcher {
    NSString *_track;
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    SGRPlayerHoldField();
    NSString *track = SGURIString(state.track.URI);
    if (track != _track && ![track isEqualToString:_track]) {
        _track = track;
        if (![track isEqualToString:sg_spotifyColorTrack]) {
            sg_spotifyColor = nil;
            sg_spotifyColorTrack = nil;
        }
        if (!track) discardPreparedField();
        if (sg_field && (!track || SGRPlayerPageOpen() || SGRPlayerTwoColumns())) showArtwork(sg_field, YES);
        else if (SGRLyricsColorModeNow() == SGRLyricsColorCover) refreshLyricsCover();
    }
}

@end

static SGRPlayerCoverWatcher *sg_coverWatcher;

%ctor {
    // Registered whatever the switch says: the flag rows elsewhere lock to these while it is on.
    NSMutableDictionary<NSString *, id> *flags = [@{
        // The header, slider and sheets the trees were recorded with (trees/clean/player/01.txt:122
        // id=Context menu, :216 SPTNowPlayingSliderV2).
        @"ios-feature-nowplaying.new_redesign_header_with_context_menu_enabled": @YES,
        @"ios-feature-encoreexperiments.new_npv_slider_enabled": @YES,
        @"ios-feature-nowplaying.bottom_sheet_queue_enabled": @YES,
        @"ios-feature-nowplaying-elements.enable_connect_bottom_sheet": @YES,
        @"ios-feature-nowplaying.sheet_style_npv": @YES,
        // Art around the play disc would sit under a bare glyph.
        @"ios-feature-nowplaying-elements.mixing_play_button": @NO,
    } mutableCopy];
    for (NSString *egg in @[@"ariana_petal_play_button_easter_egg", @"attack_on_titan_easter_egg_enabled", @"barbie_easter_egg_enabled",
                            @"black_panther_easter_egg_enabled", @"demogorgon_easter_egg", @"harry_potter_play_button_surround_easter_egg",
                            @"luma_easter_egg", @"pokemon_easter_egg_enabled", @"sanremo_easter_egg_enabled", @"sanrio_easter_egg_enabled",
                            @"spiderman_easter_egg_enabled", @"star_easter_egg", @"wednesday_easter_egg", @"wicked_easter_egg_enabled",
                            @"world_cup_easter_egg"]) {
        flags[[@"ios-feature-nowplaying." stringByAppendingString:egg]] = @NO;
    }
    SGRedesignForceFlags(@"player", flags);
    if (!SGRedesignedUI()) return;
    %init;
    for (NSNotificationName name in @[UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification]) {
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            sg_resigned = YES;
            SGRBackdropInkSetSource(nil, NO);
        }];
    }
    // Whatever the appearance callbacks said, a close the coordinator has ended is over, a drag let go back included.
    [NSNotificationCenter.defaultCenter addObserverForName:SGPlayerTransitionEndedNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        sg_closing = NO;
        visibilityChanged();
    }];
    [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationWillEnterForegroundNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        if (!sg_resigned) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            visibilityChanged();
        });
    }];
    [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        sg_resigned = NO;
        dispatch_async(dispatch_get_main_queue(), ^{
            visibilityChanged();
            resumeCoverAccent();
        });
    }];
    for (NSNotificationName name in @[UISceneDidEnterBackgroundNotification, UISceneWillEnterForegroundNotification, UISceneDidActivateNotification]) {
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            id scene = note.object;
            if (!scene) return;
            BOOL backgrounded = [note.name isEqualToString:UISceneDidEnterBackgroundNotification];
            dispatch_block_t apply = ^{
                if (!sg_backgroundedScenes) sg_backgroundedScenes = [NSHashTable weakObjectsHashTable];
                if (backgrounded) [sg_backgroundedScenes addObject:scene];
                else [sg_backgroundedScenes removeObject:scene];
                if (fieldWindowScene(sg_field.window) != scene) {
                    if (!sg_field.window && !backgrounded) resumeCoverAccent();
                    return;
                }
                if (backgrounded) SGRBackdropInkSetSource(nil, NO);
                else {
                    visibilityChanged();
                    resumeCoverAccent();
                }
            };
            if (NSThread.isMainThread) apply();
            else dispatch_async(dispatch_get_main_queue(), apply);
        }];
    }
    sg_coverWatcher = [SGRPlayerCoverWatcher new];
    SGAddPlayerStateObserver(sg_coverWatcher);
    for (NSNotificationName name in @[SGOptimizedModeDidChange, UIAccessibilityReduceTransparencyStatusDidChangeNotification,
                                      SGRPlayerVisibilityDidChangeNotification]) {
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            if (NSThread.isMainThread) SGRPlayerRefreshControlsBlur();
            else dispatch_async(dispatch_get_main_queue(), ^{ SGRPlayerRefreshControlsBlur(); });
        }];
    }
    observeCurrentCover();
    __block BOOL lyricsFollow = SGRLyricsColorModeNow() == SGRLyricsColorCover;
    if (lyricsFollow) refreshLyricsCover();
    [NSNotificationCenter.defaultCenter addObserverForName:SGRLyricsStyleDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        BOOL follow = SGRLyricsColorModeNow() == SGRLyricsColorCover;
        if (follow == lyricsFollow) return;
        lyricsFollow = follow;
        if (follow) refreshLyricsCover();
        else if (!SGRPlayerFollowsCover()) followCover(nil, nil);
    }];
    [NSNotificationCenter.defaultCenter addObserverForName:SGRPlayerVisibilityDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        SGRPlayerHoldField();
    }];
    [NSNotificationCenter.defaultCenter addObserverForName:SGRNowPlayingArtworkDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        if (sg_field || !prepareOpeningArtwork()) showArtwork(sg_field, YES);
    }];
    [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidReceiveMemoryWarningNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        discardPreparedField();
    }];
    SGRequireClasses(@[
        @"_TtC21NowPlaying_ScrollImpl27NPVBackgroundViewController",
        @"_TtC35NowPlaying_ContentLayerPlatformImpl24AccessibleCollectionView",
    ]);
}
