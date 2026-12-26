// Run the compact transition against UIKit, with the card and player supplied by the harness.
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <AVFoundation/AVFoundation.h>
#import <objc/runtime.h>
#import "../harness-fail.h"
#import "../harness-wait.h"
#import "../album-covers/automatic-stills.h"
#import "PlayerCoverCD.h"
#import "Core/SGGlass.h"
#import "Core/SGPowerMode.h"

static __weak UIView *sg_card, *sg_barArt, *sg_cover, *sg_proxy;
static UIImage *sg_art;
static __weak UIView *sg_liveDisc;
static BOOL sg_reduced, sg_stage, sg_coverHeld;
static NSMutableSet *sg_claims;

static UIColor *sg_fieldColor;
@interface MorphField : UIView @end
@implementation MorphField
- (UIColor *)fieldColor { return sg_fieldColor ?: UIColor.blackColor; }
@end
static __weak MorphField *liveField;

@interface SGRAnimatedCovers : NSObject @end
@implementation SGRAnimatedCovers
+ (instancetype)shared {
    static SGRAnimatedCovers *shared;
    if (!shared) { shared = [self new]; sg_claims = [NSMutableSet set]; }
    return shared;
}
- (void)claim:(id)owner active:(BOOL)active {
    NSValue *identity = [NSValue valueWithNonretainedObject:owner];
    if (active) [sg_claims addObject:identity]; else [sg_claims removeObject:identity];
}
@end

#import "encore-cover.h"

UIView *SGRPlayerEncoreSlot(UIView *proxy, BOOL *ordinary) {
    BOOL owned = proxy && proxy == sg_proxy && proxy.superview == sg_cover;
    if (ordinary) *ordinary = owned;
    return owned ? sg_cover : nil;
}

CGRect SGRNowPlayingCardFrameIn(UIView *host, CGFloat *radius) {
    if (!sg_card.window) return CGRectNull;
    if (radius) *radius = 24;
    return [host convertRect:sg_card.bounds fromView:sg_card];
}
CGRect SGRNowPlayingArtworkFrameIn(UIView *host, CGFloat *radius) {
    if (!sg_barArt.window) return CGRectNull;
    if (radius) *radius = sg_barArt.layer.cornerRadius;
    return [host convertRect:sg_barArt.bounds fromView:sg_barArt];
}
CGRect SGRPlayerCoverFrameIn(UIView *host) {
    return sg_cover.window ? [host convertRect:sg_cover.bounds fromView:sg_cover] : CGRectNull;
}
void SGRPlayerSetCoverHidden(BOOL hidden) {
    sg_coverHeld = hidden;
    sg_cover.alpha = hidden || sg_stage ? 0 : 1;
    sg_liveDisc.alpha = hidden ? 0 : 1;
}
CGRect SGRPlayerCoverCDFrameIn(UIView *host, CFTimeInterval *phase) {
    if (!sg_liveDisc) return CGRectNull;
    if (phase) *phase = 2;
    return [host convertRect:sg_liveDisc.bounds fromView:sg_liveDisc];
}
static CGFloat sg_coverScale = 1;
CGFloat SGRPlayerCoverScale(void) { return sg_coverScale; }
CGFloat SGRPlayerCoverRadius(void) { return 12; }
BOOL SGRPlayerMotionShowing(void) { return NO; }
BOOL SGRPlayerSkinShowing(void) { return NO; }
BOOL SGRPlayerCoverHidden(void) { return sg_stage; }
UIView *SGRPlayerOpeningStill(UIImage *image, CGRect bounds) { return nil; }
BOOL SGRPlayerWantsStill(void) { return sg_stage; }
void SGRPlayerOpeningCoverChanged(UIView *overlay, BOOL opening) {}
id SGRPlayerField(void) { return liveField; }
static NSMutableSet<NSValue *> *activeMorphs;
void SGRPlayerFieldMorphChanged(id morph, BOOL active) {
    if (!activeMorphs) activeMorphs = [NSMutableSet set];
    NSValue *identity = [NSValue valueWithNonretainedObject:morph];
    HARNESS_CHECK([activeMorphs containsObject:identity] != active);
    if (active) [activeMorphs addObject:identity];
    else [activeMorphs removeObject:identity];
}
UIColor *SGRPlayerOpeningColor(void) { return liveField.fieldColor ?: sg_fieldColor; }
CGRect SGRPlayerOpeningCoverIn(UIView *host) {
    if (sg_stage) return CGRectNull;
    if (sg_coverScale < 1) return CGRectMake(70, 126, 250, 250);
    return CGRectMake(57, 130, 276, 276);
}
BOOL SGRPlayerBackdropShowing(void) { return NO; }
NSNotificationName const SGCurrentArtworkDidChange = @"morph.artwork";
UIImage *SGCurrentArtwork(void) { return sg_art; }
const CGFloat SGRRadiusArtwork = 12;
BOOL SGRReduceMotion(void) { return sg_reduced; }
BOOL SGRedesignedUI(void) { return YES; }
UIColor *SGColorRGB(NSInteger rgb) {
    return [UIColor colorWithRed:((rgb >> 16) & 255) / 255.0 green:((rgb >> 8) & 255) / 255.0 blue:(rgb & 255) / 255.0 alpha:1];
}
BOOL SGRedesignAvailable(void) { return getenv("MORPH_LEGACY") == NULL; }
UIVisualEffect *SGRGlassEffect(void) { return SGGlassEffect(); }
static __weak UIView *sg_pane;
UIView *SGRNowPlayingCardSource(UIView **glass) {
    *glass = sg_pane;
    return sg_card;
}
static BOOL inlineCard = YES, imageTab;
UIView *SGRInlineGlassSource(CGFloat *shift) {
    if (SGRedesignAvailable() || !inlineCard || !sg_pane.window) return nil;
    if (shift) *shift = sg_card.transform.ty;
    return sg_pane;
}
void SGRRestoreInlineGlass(void) { sg_pane.hidden = NO; }
BOOL SGHidden(NSString *key) { return getenv("MORPH_MUSIC") && strcmp(getenv("MORPH_MUSIC"), "1") == 0; }
static BOOL sg_pullUp = YES;
BOOL SGEnabled(NSString *key) {
    if ([key isEqual:SGKeyOptimizeLowPower]) return NO;
    HARNESS_CHECK([key isEqualToString:@"spotifyglass.redesign.player.pullUp"]);
    return sg_pullUp;
}

#import "compact.inc"

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation AppDelegate
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    if (!SGRedesignAvailable()) SGInstallGlassChoices((SGGlassChoices){.legacy=YES});
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [UIViewController new];
    [self.window makeKeyAndVisible];
    runCompactChecks(self.window);
    return YES;
}
@end

int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(AppDelegate.class)); }
}
