// Browse uses the same identifier for the compact opening hub and the tall category grid.
// Without a compact hub, only the opening row of the first grid is featured.
//
// Tree (trees/clean/search/01.txt:332-339): Control<Box> id=Components.UI.CategoryCardBrowse 177x108 >
// Encore.Box 177x108 clips > UIView r=4 clips (the Box's content view) > Encore.ImageView (the cover, turned 25 degrees
// at the trailing edge) and SPTEncoreLabel {8, 8} 120x18 (the title). The color is in no view: Box's layoutSubviews sets
// the path and the fill color of its animationLayer, a CAShapeLayer among its layer's sublayers, from the card's color
// set on every pass (Encore_LayoutKit.Box's fields, and -[Box layoutSubviews] calling setPath: and setFillColor:,
// 2026-09-17). Read the color off that layer and leave it intact behind the opaque plate.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRModeFinish.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Search.h"

// The tint the glass takes of the card's color, and how dark the far corner of the color under it gets.
static const CGFloat kTintAlpha = 0.35;
static const CGFloat kFarBrightness = 0.55;
// The compact hub is about 64pt tall; full tiles start around 100pt.
static const CGFloat kCompactHeight = 80;
static const CGFloat kMinimumTitleSize = 14;
static const CGFloat kGlassHighlight = 0.1;
static const NSInteger kTitleLines = 2;
static const CGFloat kPressScale = 0.96;

static char kPartsKey, kVisibilityKey;
static NSString *const kCategoryIdentifier = @"Components.UI.CategoryCardBrowse";

@interface UIView (SGREncoreBox)
- (BOOL)isHighlighted;
@end

@interface SGRSearchCardPlate : UIView
@end

@implementation SGRSearchCardPlate
+ (Class)layerClass {
    return CAGradientLayer.class;
}
@end

@interface SGRSearchCardParts : NSObject
@property (nonatomic) SGRSearchCardPlate *plate;
@property (nonatomic) SGRSearchCardPlate *shade;
@property (nonatomic) UILabel *title;
@property (nonatomic) UIVisualEffectView *glass;
@property (nonatomic) UIColor *color;
@property (nonatomic) BOOL highContrast;
@property (nonatomic, weak) UIView *content;
@property (nonatomic, weak) UILabel *original;
@property (nonatomic) NSHashTable<UILabel *> *captions;
@property (nonatomic) CGFloat originalAlpha;
@property (nonatomic) BOOL settingCaptionAlpha;
@property (nonatomic, weak) UIImageView *cover;
@property (nonatomic, copy) dispatch_block_t restoreCover;
@property (nonatomic, copy) dispatch_block_t restoreBox;
@property (nonatomic) NSIndexPath *path;
@property (nonatomic) NSValue *resting;
@property (nonatomic) NSUInteger pressGeneration;
@property (nonatomic) BOOL pressed;
@end

@implementation SGRSearchCardParts
@end

static BOOL isCategoryCard(UIView *box) {
    return [box.superview.accessibilityIdentifier isEqualToString:kCategoryIdentifier];
}

// The Box's animationLayer: a shape layer no view owns.
static CAShapeLayer *fillLayerOf(UIView *box) {
    for (CALayer *layer in box.layer.sublayers) {
        if ([layer isKindOfClass:CAShapeLayer.class] && ![layer.delegate isKindOfClass:UIView.class]) return (CAShapeLayer *)layer;
    }
    return nil;
}

static NSIndexPath *browsePath(UIView *box, UICollectionView **collection) {
    UIView *cell = box.superview;
    while (cell && ![cell isKindOfClass:UICollectionViewCell.class]) cell = cell.superview;
    UIView *list = cell.superview;
    while (list && ![list isKindOfClass:UICollectionView.class]) list = list.superview;
    if (![list.accessibilityIdentifier isEqualToString:SGRSearchListIdentifier]) return nil;
    *collection = (UICollectionView *)list;
    return [*collection indexPathForCell:(UICollectionViewCell *)cell];
}

static BOOL featuredCard(UICollectionView *list, NSIndexPath *path, BOOL compact) {
    if (!path || (!compact && path.item >= SGRSearchColumns)) return NO;
    // Browse sections are homogeneous. Offscreen, the two-column grid still has layout attributes;
    // carousels and promos span the list, and sections collapsed by SearchSections have no height.
    for (NSInteger section = 0; section < path.section; section++) {
        if (![list numberOfItemsInSection:section]) continue;
        NSIndexPath *first = [NSIndexPath indexPathForItem:0 inSection:section];
        UICollectionViewCell *cell = [list cellForItemAtIndexPath:first];
        if (cell) {
            if (SGFirstView(cell.contentView, ^BOOL(UIView *view) {
                return [view.accessibilityIdentifier isEqualToString:kCategoryIdentifier];
            })) return NO;
            continue;
        }
        UICollectionViewLayoutAttributes *item = [list layoutAttributesForItemAtIndexPath:first];
        if (!item) return NO;
        if (item.size.height > 0 && item.size.width > 0 && item.size.width <= list.bounds.size.width / SGRSearchColumns) return NO;
    }
    return YES;
}

// The Box's content view: its one subview of its own size that clips.
static UIView *contentOf(UIView *box) {
    for (UIView *sub in box.subviews) {
        if (sub.clipsToBounds && CGSizeEqualToSize(sub.bounds.size, box.bounds.size)) return sub;
    }
    return nil;
}

static void roundCorners(UIView *view, CGFloat radius) {
    CALayer *layer = view.layer;
    if (layer.cornerRadius != radius) layer.cornerRadius = radius;
    if (layer.cornerCurve != kCACornerCurveContinuous) layer.cornerCurve = kCACornerCurveContinuous;
}

static dispatch_block_t savedCorners(UIView *view) {
    __weak UIView *weakView = view;
    CGFloat radius = view.layer.cornerRadius;
    CALayerCornerCurve curve = view.layer.cornerCurve;
    BOOL clipped = view.clipsToBounds;
    return ^{
        UIView *target = weakView;
        SGRModeRemoveReflection(target);
        target.layer.cornerRadius = radius;
        target.layer.cornerCurve = curve;
        target.clipsToBounds = clipped;
    };
}

static UIColor *darker(UIColor *color) {
    CGFloat hue = 0, saturation = 0, brightness = 0, alpha = 1;
    if (![color getHue:&hue saturation:&saturation brightness:&brightness alpha:&alpha]) return color;
    return [UIColor colorWithHue:hue saturation:saturation brightness:brightness * kFarBrightness alpha:alpha];
}

static BOOL glassAllowed(void) {
    return !SGBelowiOS26() && !SGRReduceTransparency();
}

static void style(UIView *box);

static void cancelPress(UIView *box, SGRSearchCardParts *parts) {
    if (!parts.resting) return;
    parts.pressGeneration++;
    parts.pressed = NO;
    [box.layer removeAnimationForKey:@"transform"];
    [UIView performWithoutAnimation:^{ box.transform = parts.resting.CGAffineTransformValue; }];
    parts.resting = nil;
}

static void setCaptionAlpha(SGRSearchCardParts *parts, CGFloat alpha) {
    UILabel *label = parts.original;
    if (!label || label.alpha == alpha) return;
    parts.settingCaptionAlpha = YES;
    label.alpha = alpha;
    parts.settingCaptionAlpha = NO;
}

static void restoreTitle(SGRSearchCardParts *parts) {
    setCaptionAlpha(parts, parts.originalAlpha);
    parts.original = nil;
}

static void forgetCaption(UILabel *label) {
    SGRObserveVisibilityForKey(label, &kVisibilityKey, nil);
    SGRObserveText(label, nil);
}

static void clearCard(UIView *box, SGRSearchCardParts *parts) {
    if (!parts) return;
    objc_setAssociatedObject(box, &kPartsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SGRObserveVisibilityForKey(box, &kVisibilityKey, nil);
    SGRObserveLayout(parts.content, nil);
    for (UILabel *caption in parts.captions) forgetCaption(caption);
    restoreTitle(parts);
    cancelPress(box, parts);
    [parts.plate removeFromSuperview];
    [parts.glass removeFromSuperview];
    [parts.shade removeFromSuperview];
    if (parts.restoreCover) parts.restoreCover();
    parts.restoreBox();
}

static SGRSearchCardParts *partsIn(UIView *box, UIView *content, BOOL featured) {
    SGRSearchCardParts *parts = objc_getAssociatedObject(box, &kPartsKey);
    if (!parts) {
        parts = [SGRSearchCardParts new];
        parts.content = content;
        parts.captions = [NSHashTable weakObjectsHashTable];
        dispatch_block_t outer = savedCorners(box), inner = savedCorners(content);
        parts.restoreBox = ^{ outer(); inner(); };
        SGRSearchCardPlate *plate = [SGRSearchCardPlate new];
        plate.userInteractionEnabled = NO;
        plate.accessibilityElementsHidden = YES;
        plate.layer.zPosition = -2;
        CAGradientLayer *gradient = (CAGradientLayer *)plate.layer;
        gradient.startPoint = CGPointMake(0, 0);
        gradient.endPoint = CGPointMake(1, 1);
        parts.plate = plate;
        parts.shade = [SGRSearchCardPlate new];
        parts.shade.userInteractionEnabled = NO;
        parts.shade.accessibilityElementsHidden = YES;
        parts.shade.layer.zPosition = 1;
        parts.title = [UILabel new];
        parts.title.numberOfLines = kTitleLines;
        parts.title.lineBreakMode = NSLineBreakByTruncatingTail;
        parts.title.userInteractionEnabled = NO;
        parts.title.accessibilityElementsHidden = YES;
        parts.title.textColor = UIColor.whiteColor;
        [parts.shade addSubview:parts.title];
        objc_setAssociatedObject(box, &kPartsKey, parts, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        __weak UIView *weakBox = box;
        SGRObserveVisibilityForKey(box, &kVisibilityKey, ^{
            UIView *owner = weakBox;
            if (owner) style(owner);
        });
        SGRObserveLayout(content, ^(UIView *view) {
            UIView *owner = view.superview;
            SGRSearchCardParts *current = objc_getAssociatedObject(owner, &kPartsKey);
            if (current.content == view) style(owner);
        });
    }
    // Behind the cover and the title whatever order Spotify keeps its own views in, by depth.
    if (parts.plate.superview != content) [content insertSubview:parts.plate atIndex:0];
    if (parts.shade.superview != content) [content addSubview:parts.shade];
    if (!glassAllowed()) {
        [parts.glass removeFromSuperview];
        parts.glass = nil;
    } else if (!parts.glass) {
        UIVisualEffectView *glass = [UIVisualEffectView new];
        // Dark like every glass of the redesign's, rather than by grace of the navigation stack Spotify
        // hosts the page in (Navbar/TabBar.x).
        glass.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        glass.userInteractionEnabled = NO;
        glass.accessibilityElementsHidden = YES;
        glass.layer.zPosition = -1;
        parts.glass = glass;
        parts.color = nil;
    }
    if (parts.glass && parts.glass.superview != content) [content insertSubview:parts.glass aboveSubview:parts.plate];
    parts.shade.layer.borderWidth = featured ? 1 / MAX(1, content.traitCollection.displayScale) : 0;
    parts.shade.layer.borderColor = featured ? SGRTertiary().CGColor : nil;
    return parts;
}

static CGFloat linearChannel(CGFloat value) {
    return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4);
}

// Keep the lightest passing plate to within one sRGB step. Reserve some white for glass highlights.
static CGFloat titleShade(UIColor *color, BOOL highContrast) {
    CGFloat red, green, blue, alpha;
    if (![color getRed:&red green:&green blue:&blue alpha:&alpha]) red = green = blue = 1;
    CGFloat limit = 1.05 / (highContrast ? 7 : 4.5) - 0.05;
    CGFloat dark = 0, light = 1;
    while (light - dark > 1.0 / 255) {
        CGFloat share = (light + dark) / 2;
        CGFloat base = share * (1 - kGlassHighlight), lift = share * kGlassHighlight;
        CGFloat luminance = 0.2126 * linearChannel(red * base + lift)
                          + 0.7152 * linearChannel(green * base + lift)
                          + 0.0722 * linearChannel(blue * base + lift);
        if (luminance <= limit) dark = share;
        else light = share;
    }
    return 1 - dark;
}

static void paint(SGRSearchCardParts *parts, UIColor *color) {
    BOOL changed = !parts.color || !CGColorEqualToColor(parts.color.CGColor, color.CGColor);
    BOOL highContrast = SGRIncreaseContrast();
    if (changed || parts.highContrast != highContrast) {
        parts.highContrast = highContrast;
        UIColor *black = [UIColor colorWithWhite:0 alpha:titleShade(color, highContrast)];
        ((CAGradientLayer *)parts.shade.layer).colors = @[(id)black.CGColor, (id)UIColor.clearColor.CGColor];
    }
    if (!changed) return;
    parts.color = color;
    ((CAGradientLayer *)parts.plate.layer).colors = @[(id)color.CGColor, (id)darker(color).CGColor];
    if (@available(iOS 26.0, *)) {
        if (parts.glass) {
            UIGlassEffect *effect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleClear];
            effect.tintColor = [color colorWithAlphaComponent:kTintAlpha];
            parts.glass.effect = effect;
        }
    }
}

// Encore swaps the title between holders. Even an empty placeholder can receive the next title
// without a content layout pass, so watch both but only draw the populated, visible one.
static UILabel *spotifyTitleIn(SGRSearchCardParts *parts) {
    UIView *content = parts.content;
    for (UILabel *label in parts.captions.allObjects) {
        if (label.superview.superview == content) continue;
        forgetCaption(label);
        [parts.captions removeObject:label];
    }
    UILabel *title = nil;
    for (UIView *sub in content.subviews) {
        if (!SGClassNamed(sub.class, @"EncoreLabel")) continue;
        for (UIView *inner in sub.subviews) {
            if (![inner isKindOfClass:UILabel.class]) continue;
            UILabel *label = (UILabel *)inner;
            if (![parts.captions containsObject:label]) {
                [parts.captions addObject:label];
                // The caption also observes its holder. Keep the old owner reachable on detach.
                __weak UIView *weakBox = content.superview;
                __weak SGRSearchCardParts *weakParts = parts;
                dispatch_block_t refresh = ^{
                    UIView *owner = weakBox;
                    SGRSearchCardParts *current = weakParts;
                    if (owner && current && !current.settingCaptionAlpha) style(owner);
                };
                SGRObserveVisibilityForKey(label, &kVisibilityKey, refresh);
                SGRObserveText(label, ^(UILabel *caption) { refresh(); });
            }
            if (sub.hidden || sub.alpha == 0 || CGRectIsEmpty(sub.bounds) || label.hidden || !label.text.length) continue;
            if (!title && (label.alpha > 0 || label == parts.original)) title = label;
        }
    }
    return title;
}

// Only the portion of each turned edge within the text band can limit its width.
static CGRect clearArtwork(CGRect band, UIView *art) {
    if (!art || art.hidden || !CGRectIntersectsRect(band, art.frame)) return band;
    CGRect bounds = art.bounds;
    CGFloat x0 = CGRectGetMinX(bounds), x1 = CGRectGetMaxX(bounds);
    CGFloat y0 = CGRectGetMinY(bounds), y1 = CGRectGetMaxY(bounds);
    CGPoint corners[] = {{x0, y0}, {x1, y0}, {x1, y1}, {x0, y1}};
    BOOL right = CGRectGetMidX(art.frame) > CGRectGetMidX(band);
    CGFloat leftEdge = CGRectGetMinX(band), rightEdge = CGRectGetMaxX(band);
    CGPoint a = [art convertPoint:corners[3] toView:art.superview];
    for (NSUInteger i = 0; i < 4; i++) {
        CGPoint b = [art convertPoint:corners[i] toView:art.superview];
        CGPoint low = a.y < b.y ? a : b, high = a.y < b.y ? b : a;
        a = b;
        if (low.y > CGRectGetMaxY(band) || high.y < CGRectGetMinY(band)) continue;
        CGFloat slope = high.y == low.y ? 0 : (high.x - low.x) / (high.y - low.y);
        CGFloat start = low.x + MAX(0, CGRectGetMinY(band) - low.y) * slope;
        CGFloat end = high.x - MAX(0, high.y - CGRectGetMaxY(band)) * slope;
        if (right) rightEdge = MIN(rightEdge, MIN(start, end) - SGRGrid / 2);
        else leftEdge = MAX(leftEdge, MAX(start, end) + SGRGrid / 2);
    }
    return CGRectMake(leftEdge, band.origin.y, rightEdge - leftEdge, band.size.height);
}

static void placeTitle(SGRSearchCardParts *parts, UILabel *theirs, UIView *art, BOOL featured, BOOL compact) {
    UIView *content = parts.content;
    UILabel *mine = parts.title;
    if (parts.original != theirs) {
        restoreTitle(parts);
        parts.original = theirs;
        parts.originalAlpha = theirs.alpha;
    }
    CGFloat inset = featured && !compact ? SGRSideMargin : SGRGrid * 1.5;
    CGFloat vertical = compact ? SGRGrid : inset;
    CGSize size = content.bounds.size;
    CGFloat width = size.width - 2 * inset;
    parts.shade.hidden = !theirs || width <= 0 || size.height <= 2 * vertical;
    if (parts.shade.hidden) {
        mine.text = nil;
        setCaptionAlpha(parts, parts.originalAlpha);
        return;
    }
    UIFontTextStyle style = compact ? UIFontTextStyleHeadline : featured ? UIFontTextStyleTitle3 : UIFontTextStyleCallout;
    UIFont *font = SGCategoryCappedFont(style,
                                        featured ? UIFontWeightBold : UIFontWeightSemibold, UIContentSizeCategoryExtraExtraLarge);
    if (![mine.text isEqual:theirs.text]) mine.text = theirs.text;
    BOOL rtl = content.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    mine.textAlignment = rtl ? NSTextAlignmentRight : NSTextAlignmentLeft;
    // UILabel's Korean line breaks differ from NSString's bounding rect. Compare its full and capped layouts.
    CGRect frame;
    for (;;) {
        if (![mine.font isEqual:font]) mine.font = font;
        CGFloat height = ceil([mine sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height);
        // A narrower line can wrap, bringing the second line into the cover's path.
        for (;;) {
            CGFloat top = compact ? (size.height - height) / 2 : vertical;
            frame = clearArtwork(CGRectMake(inset, top, width, height), art);
            if (frame.size.width <= 0) {
                parts.shade.hidden = YES;
                setCaptionAlpha(parts, parts.originalAlpha);
                return;
            }
            if (frame.size.width == width) break;
            CGFloat wrapped = ceil([mine sizeThatFits:CGSizeMake(frame.size.width, CGFLOAT_MAX)].height);
            if (wrapped <= height) break;
            height = wrapped;
        }
        CGRect measure = CGRectMake(0, 0, frame.size.width, size.height);
        if (font.pointSize <= kMinimumTitleSize ||
            (height <= size.height - 2 * vertical && [mine textRectForBounds:measure limitedToNumberOfLines:0].size.height <= height)) break;
        font = [font fontWithSize:font.pointSize - 1];
    }
    setCaptionAlpha(parts, 0);
    if (!CGRectEqualToRect(mine.frame, frame)) mine.frame = frame;
    CAGradientLayer *shade = (CAGradientLayer *)parts.shade.layer;
    shade.startPoint = CGPointMake(0.5, CGRectGetMaxY(frame) / size.height);
    shade.endPoint = CGPointMake(0.5, 1);
}

static UIView *artIn(UIView *content) {
    for (UIView *sub in content.subviews) {
        if ([sub.accessibilityIdentifier isEqualToString:@"Encore.ImageView"]) return sub;
    }
    return nil;
}

static void style(UIView *box) {
    SGRSearchCardParts *parts = objc_getAssociatedObject(box, &kPartsKey);
    if (!isCategoryCard(box)) {
        clearCard(box, parts);
        return;
    }
    UIView *content = contentOf(box);
    CGColorRef fillColor = fillLayerOf(box).fillColor;
    if (parts && parts.content != content) {
        clearCard(box, parts);
        parts = nil;
    }
    if (!content || !fillColor || !CGColorGetAlpha(fillColor)) {
        clearCard(box, parts);
        return;
    }
    UICollectionView *list = nil;
    NSIndexPath *path = browsePath(box, &list);
    BOOL compact = content.bounds.size.height <= kCompactHeight;
    BOOL featured = featuredCard(list, path, compact);
    UIColor *base = parts.pressed && [box isHighlighted] ? parts.color : [UIColor colorWithCGColor:fillColor];
    parts = partsIn(box, content, featured);
    UILabel *title = spotifyTitleIn(parts);
    if (parts.resting && (![parts.path isEqual:path] || (parts.pressed && ![box isHighlighted]) ||
                          parts.original != title || ![parts.title.text isEqual:title.text])) {
        cancelPress(box, parts);
        base = [UIColor colorWithCGColor:fillColor];
    }
    CGFloat radius = featured ? SGRRadiusCard : SGRRadiusArtwork;
    parts.path = path;
    paint(parts, base);
    roundCorners(box, radius);
    if (!box.layer.masksToBounds) box.layer.masksToBounds = YES;
    roundCorners(content, radius);
    roundCorners(parts.shade, radius);
    CGRect bounds = content.bounds;
    if (!CGRectEqualToRect(parts.plate.frame, bounds)) parts.plate.frame = bounds;
    if (!CGRectEqualToRect(parts.shade.frame, bounds)) parts.shade.frame = bounds;
    if (parts.glass) {
        if (!CGRectEqualToRect(parts.glass.frame, bounds)) parts.glass.frame = bounds;
        SGShapeGlass(parts.glass, radius, NO);
    }
    UIView *art = artIn(content);
    placeTitle(parts, title, art, featured, compact);
    UIImageView *cover = nil;
    for (UIView *image in art.subviews) {
        if ([image isKindOfClass:UIImageView.class]) {
            cover = (UIImageView *)image;
            break;
        }
    }
    if (parts.cover != cover) {
        if (parts.restoreCover) parts.restoreCover();
        parts.cover = cover;
        parts.restoreCover = savedCorners(cover);
    }
    if (cover && SGCurrentVisualMode()) SGRModeFinishCover(cover);
    else if (cover) {
        roundCorners(cover, featured ? SGRRadiusCover : SGRRadiusThumb);
        cover.clipsToBounds = YES;
    }
}

%hook _TtCE16Encore_LayoutKitO16EncoreFoundation6Encore3Box
- (void)layoutSubviews {
    %orig;
    style((UIView *)self);
}

- (void)setHighlighted:(BOOL)highlighted {
    UIView *box = (UIView *)self;
    %orig;
    SGRSearchCardParts *parts = objc_getAssociatedObject(box, &kPartsKey);
    if (!isCategoryCard(box)) {
        clearCard(box, parts);
        return;
    }
    if (!parts || parts.pressed == highlighted) return;
    if (highlighted && !parts.resting) parts.resting = [NSValue valueWithCGAffineTransform:box.transform];
    parts.pressed = highlighted;
    NSUInteger generation = ++parts.pressGeneration;
    CGAffineTransform resting = parts.resting.CGAffineTransformValue;
    SGRAnimate(SGRMotionPress, ^{
        box.transform = highlighted ? CGAffineTransformScale(resting, kPressScale, kPressScale) : resting;
    }, ^(BOOL finished) {
        if (!highlighted && parts.pressGeneration == generation) parts.resting = nil;
    });
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    // Switched off (SGRKeySearchGlassCards), the cards are Spotify's own.
    if (!SGEnabled(SGRKeySearchGlassCards)) return;
    %init;
    SGRequireClasses(@[@"_TtCE16Encore_LayoutKitO16EncoreFoundation6Encore3Box"]);
}
