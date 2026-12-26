// Home redesign: a shortcut tile the way an Apple list row holds artwork. The cover sits inset from the tile's
// edges with its own corners, the title follows it in, and the tile is a dark surface tinted faintly toward the
// cover's dominant color (Kit/SGRPalette.h, +tintForImage:), so the grid is not one gray and white text always
// reads. Until the cover has loaded, the tile is the untinted surface. With the shortcuts' glass, the listener's
// glass lies over that surface in the tile's corners, so its edges catch the light as the Kit's glass controls do.
//
// The surface sits behind Spotify's stack, over the tile's own fill, so the title, the playing indicator and
// the button's touches stay Spotify's. The inset and the title's move are transforms, which Spotify's layout
// never reads, so its constraints are left as they are. The tint is worked out off the main thread once per
// picture and follows the cover as Spotify sets it (SGRObserveImage), since a cover lands after layout.
//
// Tree (trees/home 3 more scrolled.txt:36-50, 2026-09-17): InteractableLayoutBackingButton id=Shortcut.Card.Home
// 181x48 clips > UIView 181x48 bg=#FFFFFF@0.10 (the fill), then Encore.StackView > AutoLayoutStackView >
// UIView 173x48 (the row) > UIView {0, 0} 48x48 bg=#000000@0.90 r=4 (the cover's square) > Encore.ImageView >
// UIImageView 48x48 and the PlaceholderView; then the row's 8pt spacer and the title's stack at x 56.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRModeFinish.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Home.h"
#import "HomeArtwork.h"
#import "Redesigned/Kit/SGRFocus.h"
#import "Redesigned/Theme/AppLook.h"
#import "Redesigned/Theme/SGRTheme.h"
#import "Redesigned/Kit/SGRSurface.h"

// How far the cover sits in from the tile's top, bottom and leading edges, and its corners there (the reference's
// 37pt covers at 5pt in, with corners of about 6).
static const CGFloat kInset = 5, kCoverRadius = 6, kCoverRadiusBefore = 4;   // Before: with the shortcuts' glass off.
CGFloat SGRHomeTileRadius = 14;

static char kSurfaceKey, kImageKey, kShownKey, kTitleKey, kMineKey, kPlayingKey, kPaneKey, kOwnershipKey;
static char kPosterKey;
static void glaze(UIView *tile, UIView *surface);
static NSHashTable<UIView *> *surfaces(void);
// The tile's trailing padding, after the title or the playing indicator.
static const CGFloat kTrailing = 12;

// Tints already worked out, by the image object while it lives, one table per strength (main thread only).
static NSMapTable<UIImage *, UIColor *> *tints(BOOL strong) {
    static NSMapTable *tables[2];
    if (!tables[strong]) tables[strong] = [NSMapTable weakToStrongObjectsMapTable];
    return tables[strong];
}

static UIColor *untinted(void) {
    static UIColor *color;
    if (!color) color = SGRStockElevated(UIColor.blackColor);
    return color;
}

// With the shortcuts' glass, the tinted surface lets the page show through it a little (the white title still stands
// well over 4.5:1 on it over Home's dark page); without, it stays solid.
static const CGFloat kGlassSurfaceAlpha = 0.72;

static UIColor *surfaceColor(UIColor *color) {
    UIColor *card = SGRBackgroundCard(@"home");
    if (card) return card;
    color = color ?: untinted();
    if (SGRFocus() && SGRHomeShortcutGlass() && !UIAccessibilityIsReduceTransparencyEnabled())
        return [color colorWithAlphaComponent:SGRGallery() ? 0.34 : 0.54];
    return SGRHomeShortcutGlass() ? [color colorWithAlphaComponent:kGlassSurfaceAlpha] : color;
}

@interface SGRTileParts : NSObject
@property (nonatomic, weak) UIView *fill;
@property (nonatomic, weak) UIView *square;
@property (nonatomic, weak) UIImageView *cover;
@end

@implementation SGRTileParts
@end

static SGRTileParts *partsOf(UIView *tile) {
    UIView *holder = SGRFindByIdentifier(tile, @"Encore.ImageView", &kImageKey);
    SGRTileParts *parts = [SGRTileParts new];
    for (UIView *sub in holder.subviews) {
        if ([sub isKindOfClass:UIImageView.class]) parts.cover = (UIImageView *)sub;
    }
    parts.square = holder.superview;
    UIView *first = tile.subviews.firstObject;
    if (object_getClass(first) == UIView.class && CGRectEqualToRect(first.frame, tile.bounds)) parts.fill = first;
    return parts;
}

static UIView *surfaceIn(UIView *tile, UIView *fill) {
    UIView *surface = objc_getAssociatedObject(tile, &kSurfaceKey);
    if (!surface) {
        surface = [UIView new];
        surface.userInteractionEnabled = NO;
        surface.accessibilityElementsHidden = YES;
        surface.backgroundColor = surfaceColor(nil);
        [surfaces() addObject:surface];
        objc_setAssociatedObject(tile, &kSurfaceKey, surface, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (surface.superview != tile) {
        if (fill) [tile insertSubview:surface aboveSubview:fill];
        else [tile insertSubview:surface atIndex:0];
    }
    if (!CGRectEqualToRect(surface.frame, tile.bounds)) surface.frame = tile.bounds;
    if (SGRThemeStyle) SGRThemeStyle(surface, nil, SGRBackgroundCard(@"home") ?: SGRThemeForPage(@"home").card);
    if (SGRHomeShortcutGlass()) glaze(tile, surface);
    return surface;
}

static void matchStyle(UIView *pane) {
    SGRThemePalette *theme = SGRThemeStyle ? SGRThemeForPage(@"home") : nil;
    UIUserInterfaceStyle style = theme ? theme.style : UIUserInterfaceStyleDark;
    if (pane.overrideUserInterfaceStyle != style) pane.overrideUserInterfaceStyle = style;
}

// The glass in the page's theme, its tint the one a pane made now would take: SGRGlassEffect reads the accent as it
// makes the effect, so a pane made under another theme keeps that theme's accent until given the new one.
static void retheme(UIView *pane) {
    matchStyle(pane);
    if (![pane isKindOfClass:UIVisualEffectView.class]) return;
    UIVisualEffectView *glass = (UIVisualEffectView *)pane;
    UIVisualEffect *effect = SGRGlassEffect();
    if (@available(iOS 26.0, *)) {
        if ([glass.effect isKindOfClass:UIGlassEffect.class] && [effect isKindOfClass:UIGlassEffect.class]) {
            UIColor *was = ((UIGlassEffect *)glass.effect).tintColor, *now = ((UIGlassEffect *)effect).tintColor;
            if (was == now || [was isEqual:now]) return;
        }
    }
    glass.effect = effect;
}

// Offscreen tiles in the reuse pool may return with the same cover and no new tint callback.
static NSHashTable<UIView *> *surfaces(void) {
    static NSHashTable *table;
    if (!table) {
        table = [NSHashTable weakObjectsHashTable];
        for (NSString *name in @[SGPageThemeDidChange, SGAppBackgroundChanged,
                                 UIAccessibilityReduceTransparencyStatusDidChangeNotification,
                                 UIAccessibilityDarkerSystemColorsStatusDidChangeNotification]) {
            [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
                for (UIView *surface in table.allObjects) {
                    UIView *tile = surface.superview;
                    UIImage *image = objc_getAssociatedObject(tile, &kShownKey);
                    UIColor *tint = image ? [tints(SGRHomeShortcutGlass()) objectForKey:image] : nil;
                    surface.backgroundColor = surfaceColor(tint);
                    UIView *pane = objc_getAssociatedObject(surface, &kPaneKey);
                    if (pane) retheme(pane);
                    if (tile) surfaceIn(tile, nil);
                }
            }];
        }
    }
    return table;
}

// The glass is the surface's own subview, so the tint shows through it and the tile's content stays above it.
// Spotify's button keeps the touches and the glass answers them. Under Reduce Transparency the tinted surface stands alone.
static void glaze(UIView *tile, UIView *surface) {
    UIView *pane = objc_getAssociatedObject(surface, &kPaneKey);
    if (!pane) {
        pane = SGRGlassPane();
        if (!pane) return;
        objc_setAssociatedObject(surface, &kPaneKey, pane, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (pane.superview != surface) [surface addSubview:pane];
    if (!CGRectEqualToRect(pane.frame, surface.bounds)) pane.frame = surface.bounds;
    SGShapeGlass(pane, SGRHomeTileRadius, NO);
    matchStyle(pane);
    BOOL hidden = SGRReduceTransparency();
    if (pane.hidden != hidden) pane.hidden = hidden;
    if ([tile isKindOfClass:UIControl.class]) SGRGlassBacks(pane, (UIControl *)tile);
}

// Encore bakes the artist's circle into the image alpha. Only the loading placeholder needs Spotify's dark square.
static char kBackingKey;
static void setArtworkVisible(UIView *square, BOOL visible) {
    UIColor *backing = square.backgroundColor;
    if (visible) {
        if (!backing) return;
        objc_setAssociatedObject(square, &kBackingKey, backing, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        square.backgroundColor = nil;
    } else {
        UIColor *saved = objc_getAssociatedObject(square, &kBackingKey);
        if (!saved) return;
        if (!backing) square.backgroundColor = saved;
        objc_setAssociatedObject(square, &kBackingKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

// The square scaled about its center so it clears the tile's edges by kInset, and everything after it in the
// row moved in by what that took off its trailing side.
static void inset(UIView *square) {
    CGFloat side = square.bounds.size.height;
    if (side <= kInset * 4) return;
    CGFloat scale = (side - kInset * 2) / side;
    CGAffineTransform shrink = CGAffineTransformMakeScale(scale, scale);
    if (!CGAffineTransformEqualToTransform(square.transform, shrink)) square.transform = shrink;
    CALayer *layer = square.layer;
    // The radius is drawn scaled with the square.
    CGFloat radius = (SGRHomeShortcutGlass() ? kCoverRadius : kCoverRadiusBefore) / scale;
    if (layer.cornerRadius != radius) layer.cornerRadius = radius;
    if (layer.cornerCurve != kCACornerCurveContinuous) layer.cornerCurve = kCACornerCurveContinuous;
    if (!layer.masksToBounds) layer.masksToBounds = YES;

    CGAffineTransform follow = CGAffineTransformMakeTranslation(-square.bounds.size.width * (1 - scale) / 2, 0);
    BOOL after = NO;
    for (UIView *sibling in square.superview.subviews) {
        if (sibling == square) {
            after = YES;
            continue;
        }
        if (after && !CGAffineTransformEqualToTransform(sibling.transform, follow)) sibling.transform = follow;
    }
}

// The title in semibold on up to two lines, a label of the Kit's own over Spotify's one, which goes transparent
// (it keeps the tile's layout and the button's accessibility label). The playing indicator, which Spotify sets
// right after its own title, moves to the tile's trailing edge once Spotify has laid it out (HomeCards.x asks
// for this pass again when it does; moved before that, the move and Spotify's own placing added up and put it
// past the tile's edge), and the title ends before it.
static void retitle(UIView *tile, BOOL poster) {
    UIView *theirs = SGRFindByIdentifier(tile, @"Shortcut.Card.Home.Content.title-internal", &kTitleKey);
    if (![theirs isKindOfClass:UILabel.class]) return;
    UILabel *mine = objc_getAssociatedObject(tile, &kMineKey);
    if (!mine) {
        mine = [UILabel new];
        mine.numberOfLines = 2;
        mine.lineBreakMode = NSLineBreakByTruncatingTail;
        mine.textColor = SGRPrimary();
        mine.userInteractionEnabled = NO;
        mine.accessibilityElementsHidden = YES;
        objc_setAssociatedObject(tile, &kMineKey, mine, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    // 13pt: the reference's "DRIP" is 27px of cap height at 3px/pt.
    UIFont *font = SGCategoryCappedFont(UIFontTextStyleFootnote, UIFontWeightSemibold, UIContentSizeCategoryLarge);
    if (![mine.font isEqual:font]) mine.font = font;
    NSString *text = ((UILabel *)theirs).text;
    if (text ? ![mine.text isEqualToString:text] : mine.text != nil) mine.text = text;
    if (theirs.alpha != 0) theirs.alpha = 0;
    if (mine.superview != tile) [tile addSubview:mine];
    if (SGRThemeStyle) SGRThemeStyle(mine, SGRThemeForPage(@"home").primary, nil);
    mine.textAlignment = poster ? NSTextAlignmentCenter : NSTextAlignmentNatural;

    CGFloat x = CGRectGetMinX([theirs convertRect:theirs.bounds toView:tile]);
    CGFloat end = tile.bounds.size.width - kTrailing;
    UIView *playing = SGRFindByIdentifier(tile, @"Shortcut.Card.Home.Content.playback", &kPlayingKey);
    if (poster) {
        CGFloat h = MIN(tile.bounds.size.height / 3, ceil(font.lineHeight * 2));
        mine.frame = CGRectMake(4, tile.bounds.size.height - h - 2, tile.bounds.size.width - 8, h);
        if (playing && !playing.hidden) {
            playing.transform = CGAffineTransformIdentity;
            CGRect frame = [playing.superview convertRect:playing.frame toView:tile];
            playing.transform = CGAffineTransformMakeTranslation(tile.bounds.size.width - 8 - CGRectGetMaxX(frame), 8 - frame.origin.y);
        }
        return;
    }
    if (playing && !playing.hidden) {
        CGAffineTransform was = playing.transform;
        playing.transform = CGAffineTransformIdentity;
        CGRect base = [playing.superview convertRect:playing.frame toView:tile];
        // Laid out by Spotify: after the title, with a size. Before that it sits at the row's origin.
        if (base.size.width > 0 && CGRectGetMinX(base) > x) {
            CGAffineTransform moved = CGAffineTransformMakeTranslation(end - CGRectGetMaxX(base), 0);
            playing.transform = CGAffineTransformEqualToTransform(was, moved) ? was : moved;
            end = CGRectGetMinX(base) + moved.tx - SGRGrid;
        } else {
            playing.transform = was;
        }
    }
    CGRect frame = CGRectMake(x, 0, MAX(0, end - x), tile.bounds.size.height);
    if (!CGRectEqualToRect(mine.frame, frame)) mine.frame = frame;
}

void SGRHomeUnstyleTile(UIView *button) {
    objc_setAssociatedObject(button, &kOwnershipKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UIView *surface = objc_getAssociatedObject(button, &kSurfaceKey);
    UILabel *mine = objc_getAssociatedObject(button, &kMineKey);
    if (!surface && !mine) return;
    // Out of the surface first: a Legacy pane takes its touch response off the button as it leaves its superview.
    [objc_getAssociatedObject(surface, &kPaneKey) removeFromSuperview];
    [surface removeFromSuperview];
    [mine removeFromSuperview];
    objc_setAssociatedObject(button, &kSurfaceKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(button, &kMineKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(button, &kShownKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UIView *theirs = SGRFindByIdentifier(button, @"Shortcut.Card.Home.Content.title-internal", &kTitleKey);
    if (theirs.alpha == 0) theirs.alpha = 1;
    UIView *square = partsOf(button).square;
    SGRModeRemoveReflection(square);
    if (objc_getAssociatedObject(button, &kPosterKey)) {
        [objc_getAssociatedObject(button, &kPosterKey) removeFromSuperview];
        objc_setAssociatedObject(button, &kPosterKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        square.alpha = 1;
    }
    setArtworkVisible(square, NO);
    for (UIView *sibling in square.superview.subviews) {
        if (!CGAffineTransformIsIdentity(sibling.transform)) sibling.transform = CGAffineTransformIdentity;
    }
}

static void tint(UIView *tile, UIView *surface, UIColor *color, BOOL animated) {
    color = surfaceColor(color);
    if (SGRLookNow().tile) color = SGRLookNow().tile(color);
    if ([surface.backgroundColor isEqual:color]) return;
    if (!animated || !tile.window) {
        surface.backgroundColor = color;
        return;
    }
    SGRAnimate(SGRMotionFade, ^{ surface.backgroundColor = color; }, nil);
}

static void refresh(UIView *tile) {
    SGRTileParts *parts = partsOf(tile);
    UIImageView *cover = parts.cover;
    UIView *square = parts.square;
    if (!cover || !square) return;
    BOOL poster = SGRHomeShowcase() && tile.bounds.size.height >= 90 && tile.bounds.size.width >= 60;
    if (!poster && (square.bounds.size.width < 20 || tile.bounds.size.width <= square.bounds.size.width)) return;
    UIView *surface = surfaceIn(tile, parts.fill);
    UIImage *image = poster ? SGRHomeSquareCover(cover) : cover.image;
    UIImageView *art = objc_getAssociatedObject(tile, &kPosterKey);
    if (poster) {
        if (!art) {
            art = [UIImageView new];
            art.layer.cornerRadius = kCoverRadius;
            art.clipsToBounds = YES;
            art.contentMode = UIViewContentModeScaleAspectFill;
            art.accessibilityElementsHidden = YES;
            objc_setAssociatedObject(tile, &kPosterKey, art, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [tile insertSubview:art aboveSubview:surface];
        }
        CGFloat side = MIN(tile.bounds.size.width - 8, floor(tile.bounds.size.height * 2 / 3) - 6);
        art.frame = CGRectMake((tile.bounds.size.width - side) / 2, 4, side, side);
        art.image = image;
        SGRModeFinishCover(art);
        square.alpha = 0;
    } else {
        if (art) {
            [art removeFromSuperview];
            objc_setAssociatedObject(tile, &kPosterKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            square.alpha = 1;
            if (!SGRHomeShortcutGlass()) {
                [objc_getAssociatedObject(tile, &kMineKey) removeFromSuperview];
                SGRFindByIdentifier(tile, @"Shortcut.Card.Home.Content.title-internal", &kTitleKey).alpha = 1;
            }
        }
        inset(square);
        SGRModeFinishCover(square);
    }
    if (SGRHomeShortcutGlass() || poster) retitle(tile, poster);
    setArtworkVisible(square, image != nil);
    if (!image) {
        objc_setAssociatedObject(tile, &kShownKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        tint(tile, surface, nil, NO);
        return;
    }
    if (objc_getAssociatedObject(tile, &kShownKey) == image) return;
    objc_setAssociatedObject(tile, &kShownKey, image, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    __weak UIView *weakTile = tile;
    SGRHomeTintForCover(image, SGRHomeShortcutGlass(), ^(UIColor *color) {
        UIView *strongTile = weakTile;
        // A tile reused for another cover in the meantime has asked for that one.
        if (!strongTile || objc_getAssociatedObject(strongTile, &kShownKey) != image) return;
        tint(strongTile, surfaceIn(strongTile, partsOf(strongTile).fill), color, YES);
    });
}

void SGRHomeTintForCover(UIImage *image, BOOL strong, void (^completion)(UIColor *color)) {
    SGRHomeProbeEnd(SGRHomeProbeTint, SGRHomeProbeBegin());
    UIColor *known = [tints(strong) objectForKey:image];
    if (known) {
        completion(known);
        return;
    }
    [SGRPalette tintForImage:image surface:untinted() strong:strong completion:^(UIColor *color) {
        if (color) [tints(strong) setObject:color forKey:image];
        completion(color);
    }];
}

void SGRHomeStyleTile(UIView *tile) {
    CFTimeInterval began = SGRHomeProbeBegin();
    UIImageView *cover = partsOf(tile).cover;
    if (!cover) return;
    NSObject *ownership = objc_getAssociatedObject(tile, &kOwnershipKey);
    if (!ownership) {
        ownership = [NSObject new];
        objc_setAssociatedObject(tile, &kOwnershipKey, ownership, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    __weak UIView *weakTile = tile;
    // The block is replaced on every pass, so a cover taken into another tile tells the tile it is in now.
    SGRObserveImage(cover, ^(UIImageView *view) {
        UIView *strongTile = weakTile;
        if (strongTile && objc_getAssociatedObject(strongTile, &kOwnershipKey) == ownership
            && [view isDescendantOfView:strongTile]) refresh(strongTile);
    });
    refresh(tile);
    SGRHomeProbeEnd(SGRHomeProbeTiles, began);
}
