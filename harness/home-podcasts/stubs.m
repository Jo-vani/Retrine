// What HomeHeader.x links against and the podcasts choice does not use: the look, the glass, the title's
// font, the edge effect, Top picks' Show all and the digits Kit/SGRRestyle.m rolls.
#import <UIKit/UIKit.h>
#import "Core/SGUIMode.h"
#import "Core/SGGlass.h"
#import "Settings/SGPageStyle.h"
#import "Redesigned/Kit/SGRGlass.h"
#import "Redesigned/Kit/SGRRestyle.h"
#import "Home.h"
#import "../album/motion-player-double.h"
void SGRLayoutPageAmbient(UIView *owner, UIView *page, UIScrollView *list) {}

// The hooks install: this is the redesign.
BOOL SGRedesignedUI(void) { return YES; }
BOOL SGRedesignAvailable(void) { return YES; }
SGPaneKind SGGlassPaneKind(void) { return SGPaneSystem; }
BOOL SGRHomeLook(void) { return NO; }
#ifndef SGRHomeLook
UIMenu *SGRHomeOptionsMenu(UICollectionView *list) { return nil; }
UIView *SGBarTab(NSString *ident) { return nil; }
id SGRHomeFeedReceipt(UICollectionView *list) { return nil; }
NSArray *SGRHomeFeedModel(UICollectionView *list) { return nil; }
#endif
UIView *SGRRadioHomeShelf(void) { return nil; }
id SGRHomeArtworkSlots(UICollectionView *list, NSIndexPath **banner, NSIndexPath **shelf, NSIndexPath **playlist) { return nil; }
UIFont *SGCategoryCappedFont(UIFontTextStyle style, UIFontWeight weight, UIContentSizeCategory largest) { return [UIFont systemFontOfSize:17 weight:weight]; }
UIView *SGRGlassCapsuleInside(UIView *control, const void *key, CGSize size, BOOL prominent) { return nil; }
void SGRShowGlass(UIView *shape, BOOL shown) {}
void SGRGlassBacks(UIView *shape, UIControl *control) {}
// The pill's group with no menu up (system-menu/group-check.sh runs the Kit's group for real): the avatar fades itself.
UIView *SGRGlassGroupPillInside(UIView *holder, NSArray<UIView *> *controls, const void *key, CGSize size) { return nil; }
void SGRGlassGroupMenuOpened(UIView *source, id<UIContextMenuInteractionAnimating> animator) {}
void SGRGlassGroupMenuClosed(UIView *source) {}
void SGRGlassGroupSetAlpha(UIView *control, CGFloat alpha) { control.alpha = alpha; }
void SGRHardTopEdge(UIScrollView *scrollView) {}
UIControl *SGRHomeTopPicksShowAll(NSString **title) { return nil; }
CFTimeInterval SGRHomeProbeBegin(void) { return 0; }
void SGRHomeProbeEnd(SGRHomeProbe probe, CFTimeInterval began) {}
UIFont *SGMonospacedDigitsFont(UIFont *font) { return font; }
void SGRRollingDigitsMovedToWindow(UIView *view) {}
void SGRRollingDigitsTextChanged(UIView *view) {}
BOOL SGRRollingDigitsWatched(UIView *view) { return NO; }
UIColor *SGRAccentColor(void) { return UIColor.whiteColor; }

// The sampler's double for covers of one color: that color, read off the picture drawn into one pixel, handed back on a
// later turn of the main queue as a sample that misses the cache is; nil for a picture with no bitmap, as SGRPalette.h
// documents.
void SGRHomeTintForCover(UIImage *image, BOOL strong, void (^completion)(UIColor *color)) {
    if (!image.CGImage) {
        dispatch_async(dispatch_get_main_queue(), ^{ completion(nil); });
        return;
    }
    unsigned char pixel[4] = {0};
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(pixel, 1, 1, 8, 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGContextDrawImage(context, CGRectMake(0, 0, 1, 1), image.CGImage);
    CGContextRelease(context);
    CGColorSpaceRelease(space);
    UIColor *color = [UIColor colorWithRed:pixel[0] / 255.0 green:pixel[1] / 255.0 blue:pixel[2] / 255.0 alpha:1];
    dispatch_async(dispatch_get_main_queue(), ^{ completion(color); });
}
