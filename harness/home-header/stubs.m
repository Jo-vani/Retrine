// What HomeHeader.x links against and the header's layout does not use: the title's font, the edge effect,
// Top picks' Show all, the probes and the digits Kit/SGRRestyle.m rolls. The Home look is on, so the pill is laid out.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "Core/SGUIMode.h"
#import "Core/SGViewTree.h"
#import "Settings/SGPageStyle.h"
#import "Redesigned/Kit/SGRRestyle.h"
#import "Home.h"
#import "../album/motion-player-double.h"

UIView *SGBarTab(NSString *ident) { return nil; }

// The hooks install: this is the redesign.
BOOL SGRedesignedUI(void) { return YES; }
BOOL SGRSidewaysWidth(CGFloat width) { return NO; }
BOOL SGRedesignAvailable(void) { return ![NSUserDefaults.standardUserDefaults boolForKey:@"harness.below26"]; }
BOOL SGRHomeCanEditShelves(UICollectionView *list) { return NO; }
UIView *SGRRadioHomeShelf(void) {
    UIView *shelf = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 0, 180)];
    shelf.accessibilityIdentifier = @"radio.shelf";
    return shelf;
}
BOOL harnessFridaySection;
NSArray<NSURL *> *harnessItemURIs;
NSURL *harnessCampaignTarget;
id harnessEpoch;
BOOL harnessEpochUnavailable;
id SGRHomeArtworkSlots(UICollectionView *list, NSIndexPath **banner, NSIndexPath **shelf, NSIndexPath **playlist) {
    NSIndexPath *first = [NSIndexPath indexPathForItem:0 inSection:0];
    NSUInteger item = harnessCampaignTarget ? [harnessItemURIs indexOfObject:harnessCampaignTarget] : NSNotFound;
    NSIndexPath *target = item == NSNotFound ? nil : [NSIndexPath indexPathForItem:item inSection:0];
    if (banner) *banner = harnessFridaySection ? first : nil;
    if (shelf) *shelf = target ? first : nil;
    if (playlist) *playlist = target;
    return harnessEpochUnavailable ? nil : harnessEpoch ?: list;
}
UIFont *SGCategoryCappedFont(UIFontTextStyle style, UIFontWeight weight, UIContentSizeCategory largest) {
    // Catalyst fixes Dynamic Type at Large. Supply iOS Title 3 metrics at the Kit boundary.
    if ([style isEqual:UIFontTextStyleTitle3]) {
        NSDictionary *sizes = @{UIContentSizeCategoryAccessibilityMedium: @31, UIContentSizeCategoryAccessibilityLarge: @37,
            UIContentSizeCategoryAccessibilityExtraLarge: @45, UIContentSizeCategoryAccessibilityExtraExtraLarge: @53,
            UIContentSizeCategoryAccessibilityExtraExtraExtraLarge: @60};
        if (sizes[largest]) return [UIFont systemFontOfSize:[sizes[largest] doubleValue] weight:weight];
    }
    UITraitCollection *traits = [UITraitCollection traitCollectionWithPreferredContentSizeCategory:largest];
    return [UIFont systemFontOfSize:[UIFont preferredFontForTextStyle:style compatibleWithTraitCollection:traits].pointSize weight:weight];
}
void SGRHardTopEdge(UIScrollView *scrollView) {
    if (@available(iOS 26.0, *)) scrollView.topEdgeEffect.style = UIScrollEdgeEffectStyle.hardStyle;
}
CFTimeInterval SGRHomeProbeBegin(void) { return 0; }
void SGRHomeProbeEnd(SGRHomeProbe probe, CFTimeInterval began) {}
UIFont *SGMonospacedDigitsFont(UIFont *font) { return font; }
void SGRRollingDigitsMovedToWindow(UIView *view) {}
void SGRRollingDigitsTextChanged(UIView *view) {}
BOOL SGRRollingDigitsWatched(UIView *view) { return NO; }
UIColor *SGRAccentColor(void) { return UIColor.whiteColor; }
void SGRHomeNoteMovingCard(UIView *card, BOOL entered) {}
CGFloat SGRHomeTileRadius = 14;
void SGRHomeMeasureAgain(UIView *view) {}
id SGRHomeFeedReceipt(UICollectionView *list) { return nil; }
NSArray *SGRHomeFeedModel(UICollectionView *list) { return nil; }
UICollectionView *SGRHomeShelfList(UIView *shelf) { return nil; }

#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
BOOL harnessTopPicksColour = YES;
#define SGEnabled(key) ([key isEqual:SGRKeyHomeTopPicksColour] && harnessTopPicksColour)
#include "HomeTopPicks.gen.m"
#undef SGEnabled
SGModRow *SGSwitchRow(NSString *title, NSString *subtitle, NSString *key) { return nil; }
SGModRow *SGWithSymbol(SGModRow *row, NSString *symbol) { return row; }

@interface _TtC16Home_CarouselKit29TouchCancellingCollectionView : UICollectionView
@end
@implementation _TtC16Home_CarouselKit29TouchCancellingCollectionView
@end
UIView *harnessTopPicksShelf(CGRect frame) {
    UICollectionView *shelf = [[_TtC16Home_CarouselKit29TouchCancellingCollectionView alloc]
        initWithFrame:frame collectionViewLayout:[UICollectionViewFlowLayout new]];
    objc_setAssociatedObject(shelf.collectionViewLayout, &kLargeKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    sg_largeShelf = shelf;
    return shelf;
}

static char kTintedKey;

static UIImageView *coverOf(UIView *card, UIView **holder) {
    __block UIImageView *cover = nil;
    SGForEachView(card, ^(UIView *v) {
        if (!cover && [v isKindOfClass:UIImageView.class] && [v.superview.accessibilityIdentifier isEqualToString:@"Encore.ImageView"]) cover = (UIImageView *)v;
    });
    if (holder) *holder = cover.superview;
    return cover;
}

UIImageView *harnessTopPicksCopy(UIView *card) {
    for (UIView *child in card.subviews) if ([child isKindOfClass:UIImageView.class]) return (id)child;
    return nil;
}
UIImage *harnessTinted(UIView *card) { return objc_getAssociatedObject(card, &kTintedKey); }

// HomeTiles.m's watching of a shortcut tile: its cover's watcher in the same default place tints the tile.
void SGRHomeStyleTile(UIView *tile) {
    UIImageView *cover = coverOf(tile, NULL);
    __weak UIView *weakTile = tile;
    SGRObserveImage(cover, ^(UIImageView *view) {
        UIView *strongTile = weakTile;
        if (strongTile && [view isDescendantOfView:strongTile]) objc_setAssociatedObject(strongTile, &kTintedKey, view.image, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    });
}
void SGRHomeUnstyleTile(UIView *tile) {}

// What the sampler's double has been asked, for check.m.
NSUInteger harnessTintAsks;
__weak UIImage *harnessPaletteImage;
// While check.m holds them, the double's answers are kept here for it to hand back in its own order.
NSMutableArray<dispatch_block_t> *harnessHeldTints;

// The sampler's double for covers of one color: that color, read off the picture drawn into one pixel, handed back on a
// later turn of the main queue as a sample that misses the cache is; nil for a picture with no bitmap, as SGRPalette.h
// documents.
void SGRHomeTintForCover(UIImage *image, BOOL strong, void (^completion)(UIColor *color)) {
    harnessTintAsks++;
    if (image && image == harnessPaletteImage) {
        [SGRPalette tintForImage:image surface:SGRElevated(UIColor.blackColor) strong:strong completion:completion];
        return;
    }
    UIColor *color = nil;
    if (image.CGImage) {
        unsigned char pixel[4] = {0};
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGContextRef context = CGBitmapContextCreate(pixel, 1, 1, 8, 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
        CGContextDrawImage(context, CGRectMake(0, 0, 1, 1), image.CGImage);
        CGContextRelease(context);
        CGColorSpaceRelease(space);
        color = [UIColor colorWithRed:pixel[0] / 255.0 green:pixel[1] / 255.0 blue:pixel[2] / 255.0 alpha:1];
    }
    dispatch_block_t answer = ^{ completion(color); };
    if (harnessHeldTints) [harnessHeldTints addObject:answer];
    else dispatch_async(dispatch_get_main_queue(), answer);
}
