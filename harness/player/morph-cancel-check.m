#import <UIKit/UIKit.h>
#import "Redesigned/Player/PlayerCoverCD.h"
#import "Shared/WireGuard/SGWGABI.h"
#import "../harness-fail.h"

@interface SGRMorphAttachment : UIView
@property(nonatomic,copy) dispatch_block_t retired;
@end
@interface CoverOwner : NSObject
@property(nonatomic,readonly) UIColor *fieldColor;
- (void)claim:(id)owner active:(BOOL)active;
@end
static UIImageView *sleeve;
static const CGFloat SGRRadiusArtwork = 12;
static NSString *const SGCurrentArtworkDidChange = @"harness.art";
static CGFloat SGRPlayerCoverScale(void) { return 0.80; }
static CGFloat SGRPlayerCoverRadius(void) { return SGRRadiusArtwork; }
static BOOL SGRPlayerSkinShowing(void) { return NO; }
static CGRect SGRPlayerCoverFrameIn(UIView *host) { return [host convertRect:sleeve.bounds fromView:sleeve]; }
static CGRect SGRPlayerOpeningCoverIn(UIView *host) { return CGRectNull; }
static BOOL fullBleed, fieldOwnsPicture;
static void SGRPlayerOpeningCoverChanged(UIView *overlay, BOOL opening) {}
static BOOL SGRPlayerWantsStill(void) { return fullBleed; }
static UIView *SGRPlayerOpeningStill(UIImage *image, CGRect bounds) {
    if (!fullBleed || !image || fieldOwnsPicture) return nil;
    UIImageView *still = [[UIImageView alloc] initWithImage:image];
    still.frame = bounds;
    return still;
}
static CGRect SGRNowPlayingCardFrameIn(UIView *host, CGFloat *radius) {
    *radius = 25;
    return CGRectMake(12, 720, 369, 58);
}
static CGRect SGRNowPlayingArtworkFrameIn(UIView *host, CGFloat *radius) {
    *radius = 6;
    return CGRectMake(24, 728, 42, 42);
}
void SGAlbumCoverMarkOwnedImageView(UIImageView *view) {}
static BOOL withCD;
static CGRect SGRPlayerCoverCDFrameIn(UIView *host, CFTimeInterval *phase) {
    return withCD ? CGRectMake(96, 160, 250, 250) : CGRectNull;
}
static UIView *flyingDisc(UIView *container) {
    for (UIView *view in container.subviews)
        if ([view isKindOfClass:SGRPlayerCoverCDView.class]) return view;
    return nil;
}
#define SGRPlayerCoverHidden() NO
#define SGRPlayerSetCoverHidden(hiddenValue) sleeve.hidden = (hiddenValue)
static UIImage *currentArtwork;
static UIView *barCard;
static __weak UIImageView *landed;
static void SGRPlayerLandOpeningCover(UIView *host) {
    UIImageView *picture = [[UIImageView alloc] initWithImage:currentArtwork];
    picture.frame = sleeve.frame;
    [host addSubview:picture];
    landed = picture;
}
static UIView *SGRNowPlayingCardSource(UIView **glass) {
    *glass = barCard;
    return barCard;
}
#define SGCurrentArtwork() currentArtwork
#define SGRPlayerBackdropShowing() YES
#define SGRPlayerField() ((CoverOwner *)nil)
#define SGRInlineGlassSource(shift) nil
#define SGRCopyBarGlass(glass) [UIView new]
#define SGRExtraCovers() ((CoverOwner *)nil)
#define SGRSyncCompactStandIns(transition, bar, glass)
#define SGBelowiOS26() NO
#define SGRRetireBarStandIn(view) ((void)0)
#define SGRRestoreInlineGlass() ((void)0)
#define SGShapeGlass(view, radius, dark)
#define SGLog(...) ((void)0)
static BOOL allowPull = YES;
BOOL SGEnabled(NSString *key) { return allowPull; }
static __weak UIView *expectedOverlay;
static __weak id retiredMorph;
static NSUInteger retirements;
void SGRPlayerFieldMorphChanged(id morph, BOOL active) {
    HARNESS_CHECK(!active && sleeve.superview == expectedOverlay && !expectedOverlay.layer.mask &&
                  CATransform3DIsIdentity(expectedOverlay.layer.sublayerTransform));
    retiredMorph = morph;
    retirements++;
}
#include "morph.inc"
#include "dismiss.inc"

@protocol DismissActions
@property(nonatomic, readonly) UIViewPropertyAnimator *active, *released;
- (void)handlePresentPan:(UIPanGestureRecognizer *)pan;
@property(nonatomic) BOOL atTop;
@property(nonatomic, readonly) UIGestureRecognizerState received;
- (void)handleDismissPan:(UIPanGestureRecognizer *)pan;
- (void)scrollPanAction:(UIPanGestureRecognizer *)pan;
@end

@interface MorphContainer : UIView
@end
@implementation MorphContainer
- (UITraitCollection *)traitCollection {
    return [UITraitCollection traitCollectionWithDisplayScale:3];
}
@end

@interface DismissFixture : UIPanGestureRecognizer
@property(nonatomic) CGFloat distance, speed;
@property(nonatomic) UIGestureRecognizerState phase;
@end
@implementation DismissFixture
- (UIGestureRecognizerState)state { return self.phase; }
- (CGPoint)translationInView:(UIView *)view { return CGPointMake(0, self.distance); }
- (CGPoint)velocityInView:(UIView *)view { return CGPointMake(0, self.speed); }
@end

static void checkPull(id<DismissActions> coordinator, UIView *bar, BOOL cancel) {
    DismissFixture *owner = [DismissFixture new], *other = [DismissFixture new];
    [bar addGestureRecognizer:owner];
    owner.phase = UIGestureRecognizerStateBegan;
    [coordinator handlePresentPan:owner];
    UIViewPropertyAnimator *opening = coordinator.active;
    HARNESS_CHECK(opening);
    HARNESS_CHECK(opening.state == UIViewAnimatingStateActive);
    owner.phase = UIGestureRecognizerStateChanged;
    [coordinator handlePresentPan:owner];
    other.phase = UIGestureRecognizerStateBegan;
    [coordinator handlePresentPan:other];
    other.phase = UIGestureRecognizerStateChanged;
    [coordinator handleDismissPan:other];
    other.phase = UIGestureRecognizerStateCancelled;
    [coordinator scrollPanAction:other];
    [coordinator handlePresentPan:other];
    HARNESS_CHECK(coordinator.active == opening);
    HARNESS_CHECK(opening.fractionComplete == .6);
    owner.phase = cancel ? UIGestureRecognizerStateCancelled : UIGestureRecognizerStateEnded;
    [coordinator handlePresentPan:owner];
    HARNESS_CHECK(coordinator.released == opening && !coordinator.active);
    owner.phase = UIGestureRecognizerStateBegan;
    [coordinator handlePresentPan:owner];
    HARNESS_CHECK(!coordinator.active);
    [opening stopAnimation:YES];
    owner.phase = UIGestureRecognizerStateChanged;
    [coordinator handlePresentPan:owner];
    owner.phase = UIGestureRecognizerStateEnded;
    [coordinator handlePresentPan:owner];
    HARNESS_CHECK(coordinator.released == opening);
    [bar removeGestureRecognizer:owner];
}

int main(void) { @autoreleasepool { @try {
    HARNESS_CHECK(elasticOffset(-844, 844, YES) == 0);
    HARNESS_CHECK(fabs(elasticOffset(-944, 844, YES) + 30.463766) < .00001);
    HARNESS_CHECK(fabs(elasticOffset(944, 844, NO) - 30.463766) < .00001);
    HARNESS_CHECK(fabs(elasticOffset(-100, 844, NO) + 30.463766) < .00001);
    HARNESS_CHECK(fabs(elasticOffset(2000, 844, YES) - 40) < .00001);
    puts("PASS compact translation: both ends and saturation");
    UIView *container = [[MorphContainer alloc] initWithFrame:CGRectMake(0, 0, 393, 852)];
    UIView *overlay = [[UIView alloc] initWithFrame:container.bounds];
    [container addSubview:overlay];
    expectedOverlay = overlay;
    DismissFixture *pan = [DismissFixture new];
    [overlay addGestureRecognizer:pan];
    installCompactDismiss();
    id<DismissActions> coordinator = [NSClassFromString(@"MainUI_TabBarUIImpl.CompactGestureCoordinator") new];
    UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(12, 720, 369, 58)];
    allowPull = NO;
    pan.phase = UIGestureRecognizerStateBegan;
    [coordinator handlePresentPan:pan];
    allowPull = YES;
    pan.phase = UIGestureRecognizerStateChanged;
    [coordinator handlePresentPan:pan];
    pan.phase = UIGestureRecognizerStateEnded;
    [coordinator handlePresentPan:pan];
    HARNESS_CHECK(!coordinator.active && !coordinator.released);
    checkPull(coordinator, bar, NO);
    bar.frame = CGRectMake(72, 780, 249, 58);
    checkPull(coordinator, bar, YES);
    pan.phase = UIGestureRecognizerStateEnded;
    pan.distance = 45;
    [coordinator handleDismissPan:pan];
    HARNESS_CHECK(coordinator.received == UIGestureRecognizerStateCancelled && pan.state == UIGestureRecognizerStateEnded);
    pan.speed = 900;
    [coordinator handleDismissPan:pan];
    HARNESS_CHECK(coordinator.received == UIGestureRecognizerStateEnded);
    pan.distance = 120;
    pan.speed = 0;
    [coordinator handleDismissPan:pan];
    HARNESS_CHECK(coordinator.received == UIGestureRecognizerStateEnded);
    UIGestureRecognizerState (^scroll)(CGFloat, CGFloat, CGFloat) = ^(CGFloat before, CGFloat travel, CGFloat speed) {
        pan.phase = UIGestureRecognizerStateBegan;
        pan.distance = 0;
        coordinator.atTop = NO;
        [coordinator scrollPanAction:pan];
        pan.phase = UIGestureRecognizerStateChanged;
        pan.speed = 100;
        pan.distance = before;
        [coordinator scrollPanAction:pan];
        coordinator.atTop = YES;
        [coordinator scrollPanAction:pan];
        pan.distance += travel;
        [coordinator scrollPanAction:pan];
        pan.phase = UIGestureRecognizerStateEnded;
        pan.speed = speed;
        [coordinator scrollPanAction:pan];
        return coordinator.received;
    };
    HARNESS_CHECK(scroll(0, 45, 0) == UIGestureRecognizerStateCancelled);
    HARNESS_CHECK(scroll(125, 45, 0) == UIGestureRecognizerStateCancelled);
    HARNESS_CHECK(scroll(125, 110, 0) == UIGestureRecognizerStateEnded);
    HARNESS_CHECK(scroll(125, 45, 600) == UIGestureRecognizerStateEnded);
    pan.phase = UIGestureRecognizerStateChanged;
    pan.distance = -45;
    pan.speed = -100;
    [coordinator scrollPanAction:pan];
    pan.phase = UIGestureRecognizerStateEnded;
    [coordinator scrollPanAction:pan];
    HARNESS_CHECK(coordinator.received == UIGestureRecognizerStateEnded);
    sleeve = [[UIImageView alloc] initWithFrame:CGRectMake(24, 150, 345, 345)];
    sleeve.image = [UIImage systemImageNamed:@"music.note"];
    currentArtwork = sleeve.image;
    sleeve.layer.cornerRadius = 12;
    sleeve.transform = CGAffineTransformMakeScale(SGRPlayerCoverScale(), SGRPlayerCoverScale());
    [overlay addSubview:sleeve];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(24, 550, 260, 24)];
    title.text = @"A long track title that is wider than its available space";
    [overlay addSubview:title];
    SGRMorphRoute *route = [SGRMorphRoute new];
    route.closing = route.drag = route.live = YES;
    SGRPlayerMorph *morph = [[SGRPlayerMorph alloc] initWithContainer:container overlay:overlay bar:nil route:route];
    [morph apply:0.45];
    UIView *flyer = container.subviews.lastObject;
    HARNESS_CHECK(sleeve.hidden && flyer.frame.size.width < 200);
    currentArtwork = nil;
    [NSNotificationCenter.defaultCenter postNotificationName:SGCurrentArtworkDidChange object:nil];
    [morph apply:0.6];
    HARNESS_CHECK(!sleeve.hidden && !((UIImageView *)flyer).image);
    currentArtwork = [UIImage systemImageNamed:@"star.fill"];
    [NSNotificationCenter.defaultCenter postNotificationName:SGCurrentArtworkDidChange object:nil];
    [morph apply:1];
    HARNESS_CHECK(sleeve.hidden && ((UIImageView *)flyer).image == currentArtwork);
    CGRect frame = flyer.frame;
    CGPoint leading = [title convertPoint:CGPointZero toView:container];
    HARNESS_CHECK(fabs(flyer.layer.cornerRadius - 9.6) < 0.001 && flyer.alpha == 1 && !flyer.hidden);
    [morph finish];
    [morph finish];
    HARNESS_CHECK(retiredMorph == morph && retirements == 1);
    HARNESS_CHECK(!sleeve.hidden && sleeve.superview == overlay && !flyer.superview);
    CGRect restored = SGRPlayerCoverFrameIn(container);
    CGFloat pixels = container.traitCollection.displayScale;
    CGAffineTransform raster = CGAffineTransformMakeScale(pixels, pixels);
    CGRect expected = CGRectMake(175, 553, 829, 829);
    HARNESS_CHECK(CGRectEqualToRect(CGRectIntegral(CGRectApplyAffineTransform(frame, raster)), expected));
    HARNESS_CHECK(CGRectEqualToRect(CGRectIntegral(CGRectApplyAffineTransform(restored, raster)), expected));
    HARNESS_CHECK(CGPointEqualToPoint(leading, CGPointMake(24, 550)) &&
                  CGPointEqualToPoint(leading, [title convertPoint:CGPointZero toView:container]));
    puts("PASS paused live dismiss cancellation: matching sleeve, corners and long-title origin");

    barCard = [[UIView alloc] initWithFrame:CGRectMake(12, 720, 369, 58)];
    barCard.traitOverrides.displayScale = 3;
    [container insertSubview:barCard belowSubview:overlay];
    UIImage *placeholder = sleeve.image;
    UIImage *replacement = currentArtwork;
    NSArray *resting = container.subviews;
    NSArray *native = overlay.subviews;
    void (^open)(BOOL, BOOL) = ^(BOOL deliver, BOOL cancel) {
        currentArtwork = nil;
        SGRMorphRoute *opening = [SGRMorphRoute new];
        opening.opening = YES;
        SGRPlayerMorph *flight = [[SGRPlayerMorph alloc] initWithContainer:container overlay:overlay bar:nil route:opening];
        [flight apply:.25];
        UIImageView *art = (id)container.subviews.lastObject;
        UIView *thumbnail = nil;
        for (UIView *view in container.subviews)
            if (CGRectEqualToRect(view.frame, barCard.frame) && view != barCard) thumbnail = view.subviews.lastObject;
        HARNESS_CHECK(thumbnail && !thumbnail.hidden && !sleeve.hidden && sleeve.image == placeholder);
        HARNESS_CHECK(![flight fliesSleeve] && !art.image);
        if (deliver) {
            currentArtwork = replacement;
            [NSNotificationCenter.defaultCenter postNotificationName:SGCurrentArtworkDidChange object:nil];
            [flight apply:.6];
            HARNESS_CHECK([flight fliesSleeve] && sleeve.hidden && thumbnail.hidden);
            HARNESS_CHECK(art.image == replacement && !art.hidden && art.alpha == 1 && art.bounds.size.width > 42);
            if (cancel) {
                currentArtwork = nil;
                [NSNotificationCenter.defaultCenter postNotificationName:SGCurrentArtworkDidChange object:nil];
                HARNESS_CHECK(![flight fliesSleeve] && !sleeve.hidden && !thumbnail.hidden && !art.image);
                currentArtwork = replacement;
                [NSNotificationCenter.defaultCenter postNotificationName:SGCurrentArtworkDidChange object:nil];
            }
        }
        [flight apply:1];
        [flight landOpeningCoverAtProgress:1 cancelled:cancel];
        NSUInteger before = retirements;
        [flight finish];
        HARNESS_CHECK(retiredMorph == flight && retirements == before + 1);
        HARNESS_CHECK(!sleeve.hidden && !overlay.layer.mask && [container.subviews isEqual:resting]);
        if (cancel) HARNESS_CHECK([overlay.subviews isEqual:native]);
        else {
            HARNESS_CHECK(landed.image == replacement && landed.superview == overlay && overlay.subviews.count == native.count + 1);
            [landed removeFromSuperview];
        }
        currentArtwork = placeholder;
        [NSNotificationCenter.defaultCenter postNotificationName:SGCurrentArtworkDidChange object:nil];
        HARNESS_CHECK(!art.superview && art.image != placeholder && !sleeve.hidden);
    };
    open(NO, YES);
    open(YES, YES);
    open(YES, NO);
    puts("PASS opening without art: delayed sleeve lands once, cancellation and withdrawal restore native art");
    withCD = YES;
    fullBleed = YES;
    for (NSNumber *cancel in @[@YES, @NO]) {
        currentArtwork = nil;
        SGRMorphRoute *pending = [SGRMorphRoute new];
        pending.opening = YES;
        SGRPlayerMorph *transition = [[SGRPlayerMorph alloc] initWithContainer:container overlay:overlay bar:nil route:pending];
        [transition apply:0];
        HARNESS_CHECK(sleeve.hidden);
        [NSNotificationCenter.defaultCenter postNotificationName:SGCurrentArtworkDidChange object:nil];
        [transition apply:.6];
        HARNESS_CHECK(sleeve.hidden && !flyingDisc(container));
        CGFloat end = cancel.boolValue ? 0 : 1;
        [transition apply:end];
        [transition landOpeningCoverAtProgress:end cancelled:cancel.boolValue];
        HARNESS_CHECK(sleeve.hidden && !landed.superview);
        [transition finish];
        HARNESS_CHECK(!sleeve.hidden && !overlay.layer.mask && [overlay.subviews isEqual:native]);
    }
    puts("PASS withheld full-screen art: no placeholder during opening, morph hold released on cancel or finish");
    currentArtwork = replacement;
    SGRMorphRoute *cold = [SGRMorphRoute new];
    cold.opening = YES;
    SGRPlayerMorph *flight = [[SGRPlayerMorph alloc] initWithContainer:container overlay:overlay bar:nil route:cold];
    [flight apply:0];
    UIImageView *backdrop = (id)overlay.subviews.firstObject;
    UIImageView *art = (id)container.subviews.lastObject;
    HARNESS_CHECK(backdrop.image == replacement && CGRectEqualToRect(backdrop.frame, overlay.bounds));
    HARNESS_CHECK(sleeve.hidden && (art.hidden || art.alpha == 0));
    [flight apply:.6];
    HARNESS_CHECK(sleeve.hidden && (art.hidden || art.alpha == 0) && backdrop.alpha == 1 && !flyingDisc(container));
    [flight apply:1];
    [flight landOpeningCoverAtProgress:1 cancelled:NO];
    [flight finish];
    HARNESS_CHECK([overlay.subviews isEqual:native] && !landed.superview);
    puts("PASS cold full-screen opening: masked overlay carries the artwork without a square flight or landing");
    fieldOwnsPicture = YES;
    SGRMorphRoute *reopen = [SGRMorphRoute new];
    reopen.opening = YES;
    SGRPlayerMorph *returnFlight = [[SGRPlayerMorph alloc] initWithContainer:container overlay:overlay bar:nil route:reopen];
    [returnFlight apply:0];
    UIImageView *flyerOnReturn = (id)container.subviews.lastObject;
    HARNESS_CHECK(sleeve.hidden && flyerOnReturn.image == replacement && (flyerOnReturn.hidden || flyerOnReturn.alpha == 0));
    [returnFlight apply:.6];
    HARNESS_CHECK(!flyingDisc(container) && (flyerOnReturn.hidden || flyerOnReturn.alpha == 0));
    [returnFlight finish];
    fieldOwnsPicture = NO;
    puts("PASS reopening without a bridge never flies a sleeve or CD during field visibility changes");
    fullBleed = NO;
    SGRMorphRoute *ordinary = [SGRMorphRoute new];
    ordinary.opening = YES;
    SGRPlayerMorph *cdFlight = [[SGRPlayerMorph alloc] initWithContainer:container overlay:overlay bar:nil route:ordinary];
    [cdFlight apply:.6];
    UIImageView *cdSleeve = (id)container.subviews.lastObject;
    HARNESS_CHECK(flyingDisc(container).alpha == 1 && cdSleeve.alpha == 1 && cdSleeve.image == replacement);
    [cdFlight finish];
    HARNESS_CHECK(!flyingDisc(container) && !sleeve.hidden && [container.subviews isEqual:resting]);
    puts("PASS CD disc and sleeve fly only after full-screen cover is switched off");
    return 0;
} @catch (NSException *e) { HARNESS_FAIL(@"%@", e); } } }
