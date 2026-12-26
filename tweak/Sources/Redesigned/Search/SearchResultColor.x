// Search results: the top result's artwork color washed behind the results and the search header, the top result on
// a card, and the live suggestions under hairlines.
//
// The wash is the palette's field color (SGRPalette.h, held dark enough for white text) fading out on a cosine ease in
// screen space, from the top of the screen to kWashHeight below the top of the list. It is drawn in two stretches of
// the one gradient: the list's background view, and a view at the back of the nearest view holding both the list and
// the search header, covering what lies above the list (the header, the filter chips). Spotify's dark scrim behind the
// header (the LiquidGlass GradientView the Browse page loses in SearchPage.x) is hidden for as long as the wash shows,
// so nothing cuts it off at the header.
//
// The top result stands on the page's card over a custom background. Otherwise it stands a step lighter than the
// wash (SGRElevated), darkened for SGRSecondary to keep WCAG AA (AAA with Increase Contrast). Its title
// takes its own family's bold face. Every result row's square cover takes the thumbnail radius, continuous; an artist's
// circle stays a circle. A suggestion row gets a hairline from its text's leading edge.
//
// The list owns the displayed color across typing updates. A refresh invalidates the pending read, not the surface
// behind the next result. Leaving the page or a layout with no results releases both stretches and the card.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRModeFinish.h"
#import "Redesigned/Kit/SGRPalette.h"
#import "Redesigned/Kit/SGRHeaderInfo.h"
#import "Redesigned/Kit/SGRRestingCovers.h"
#import "Redesigned/Kit/SGRGlass.h"
#import "Redesigned/Kit/SGRRestyle.h"
#import "Redesigned/Kit/SGRSideways.h"
#import "Redesigned/Kit/SGRSurface.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Redesigned/Theme/SGRTheme.h"
#import "Search.h"

// The wash fades out this far below the top of the list, drawn in this many stops of the ease per stretch.
static const CGFloat kWashHeight = 480;
static const NSUInteger kWashStops = 12;
// The cover is 48pt; the other images in a result row are small glyphs.
static const CGFloat kMinimumArtwork = 40;
// Keep the previous wash through transient placeholders while typing, not for a permanently empty cover.
static const NSTimeInterval kCoverGraceSeconds = 4.5;
// A cell taller than this is not a row (a carousel, a card) and takes no top result card and no cover radius.
static const CGFloat kRowHeight = 96;
// What the card leaves around the cover at its leading edge, and at its trailing edge.
static const CGFloat kCardPadding = 8;
// A holder within this of the cover's size is the cover's own frame; a radius within this of half the side, a circle.
static const CGFloat kSizeSlack = 1, kCircleSlack = 0.5;
// WCAG 2 contrast for text on the card: AA, AAA with Increase Contrast; the darkening is found in this many halvings.
static const CGFloat kTextContrast = 4.5, kTextContrastIncreased = 7;
static const NSUInteger kContrastSteps = 16;
static NSString *const kSuggestionRow = @"Components.UI.AutocompleteRowSearch";
static NSString *const kRecentRow = @"Components.UI.RecentItemRowSearch";
static NSString *const kScrimClass = @"_TtCO22Reprise_LiquidGlassKit11LiquidGlass12GradientView";

static char kState, kRow, kQuery, kLine, kHeaderWash;
static Class sg_listClass, sg_headerClass, sg_scrimClass;
static BOOL sg_color, sg_topCard, sg_completion;
static char kCardNatural, kPillNatural;

@class SGRSearchWash, SGRSearchCard;

// A stretch of the wash, painted for where it is on screen.
@interface SGRSearchWashStretch : UIView
@property(nonatomic, readonly) CAGradientLayer *gradient;
@property(nonatomic) CGRect paintedSpan;
@property(nonatomic) CGFloat paintedEnd;
@property(nonatomic, strong) UIColor *paintedColor;
@end

@implementation SGRSearchWashStretch
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        _gradient = [CAGradientLayer layer];
        [self.layer addSublayer:_gradient];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect frame = self.bounds;
    // The results start beside the notch, but the wash goes on to the edge of the screen.
    if (SGRAppTurns()) {
        BOOL sideways = SGRSideways(self.window);
        CGRect screen = [self convertRect:self.window.bounds fromView:nil];
        if (sideways) frame = CGRectMake(CGRectGetMinX(screen), 0, screen.size.width, frame.size.height);
        if ([self.superview isKindOfClass:UICollectionView.class]) self.superview.clipsToBounds = !sideways;
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _gradient.frame = frame;
    [CATransaction commit];
}
- (void)willMoveToSuperview:(UIView *)newSuperview {
    if (SGRAppTurns() && [self.superview isKindOfClass:UICollectionView.class])
        self.superview.clipsToBounds = YES;
    [super willMoveToSuperview:newSuperview];
}
@end

// The stretch above the list, one per holder: the list that drew it last owns it, with the scrims it hid.
@interface SGRSearchHeaderWash : SGRSearchWashStretch
@property(nonatomic, weak) SGRSearchWash *owner;
@property(nonatomic, strong) NSHashTable<UIView *> *scrims;
@property(nonatomic) BOOL scrimsCollected;
@end

@implementation SGRSearchHeaderWash
@end

@interface SGRSearchWash : NSObject
@property(nonatomic, weak) UICollectionView *list;
@property(nonatomic, weak) UICollectionViewCell *row;
@property(nonatomic, strong) NSIndexPath *resultPath;
@property(nonatomic, strong) UIImage *image;
@property(nonatomic, strong) UIImage *displayedImage;
@property(nonatomic, strong) UIColor *color;
@property(nonatomic, strong) SGRSearchCard *card;
@property(nonatomic) BOOL refreshing;
@property(nonatomic) BOOL replacing;
@property(nonatomic) BOOL waitingForCover;
@property(nonatomic) NSUInteger generation;
@property(nonatomic, strong) SGRSearchWashStretch *lower;
@property(nonatomic, weak) UIView *header;
@property(nonatomic, weak) UIView *host;
@end

@implementation SGRSearchWash
@end

// The plate behind the top result, and what it did to the row's text: the title's font, the other lines' colors.
@interface SGRSearchCard : UIView
@property(nonatomic, weak) UIView *cover;
@property(nonatomic, weak) UILabel *title;
@property(nonatomic, strong) UIFont *spotifyFont;
@property(nonatomic, strong) UIFont *boldFont;
@property(nonatomic, strong) NSMapTable<UILabel *, UIColor *> *spotifyInks;
@property(nonatomic, strong) UIColor *ink;
@property(nonatomic) BOOL backgroundCard;
@property(nonatomic, weak) UIView *largeCover, *column;
@property(nonatomic) CGAffineTransform originalCoverTransform;
@property(nonatomic, strong) UILabel *largeTitle, *subtitle;
@property(nonatomic, copy) NSArray *read;
@property(nonatomic) BOOL holding;
@property(nonatomic) UIViewAutoresizing resizing;
@end

@implementation SGRSearchCard
- (void)tapped {
    // The first control inside the row can be Add, not the row's own action.
    UIView *row = SGFirstView(((UICollectionViewCell *)self.superview).contentView, ^BOOL(UIView *v) {
        return [v.accessibilityIdentifier hasSuffix:@"RowSearch"];
    });
    [row accessibilityActivate];
}
@end

#pragma mark - the lists

static BOOL autocomplete(UICollectionView *list) {
    return [list.superview.accessibilityIdentifier isEqual:@"AutocompleteSERPViewController"];
}

static BOOL filterList(UICollectionView *list) {
    return [list.superview.accessibilityIdentifier isEqual:@"FilterSERPViewController"];
}

static BOOL resultList(UICollectionView *list) {
    return autocomplete(list) || [list.accessibilityIdentifier isEqual:@"search.results"] || filterList(list);
}

void SGRRefreshSearchResults(UIView *view) {
    if (![view isKindOfClass:sg_listClass]) return;
    UICollectionView *list = (UICollectionView *)view;
    if (!resultList(list)) return;
    [list setNeedsLayout];
    for (UICollectionViewCell *cell in list.visibleCells) [cell setNeedsLayout];
}

static BOOL hasResults(UICollectionView *list) {
    return resultList(list) && list.numberOfSections > 0;
}

// The suggestion or recent search a cell draws, nil for a result.
static UIView *queryRow(UICollectionViewCell *cell) {
    return SGFindRemembered(cell.contentView, &kQuery, ^BOOL(UIView *view) {
        NSString *identifier = view.accessibilityIdentifier;
        return [identifier isEqual:kSuggestionRow] || [identifier isEqual:kRecentRow];
    });
}

// Neither a suggestion, a recent search nor anything taller than a row (a banner, a carousel) above the results.
static BOOL rowHeight(UICollectionViewCell *cell) {
    return cell.bounds.size.height <= kRowHeight || objc_getAssociatedObject(cell, &kCardNatural) != nil;
}

static BOOL resultRow(UICollectionViewCell *cell) {
    return rowHeight(cell) && !queryRow(cell);
}

// A refresh can leave a long list of queries with only its first screen materialized. During scrolling, instead,
// a missing cell may be the result that still owns the wash.
static NSIndexPath *topPath(UICollectionView *list, BOOL *none) {
    SGRSearchWash *wash = objc_getAssociatedObject(list, &kState);
    NSIndexPath *cached = wash.resultPath;
    if (wash.refreshing || !wash.row || (cached && [list cellForItemAtIndexPath:cached] != wash.row)) cached = nil;
    BOOL sawQuery = NO;
    for (NSInteger section = 0, sections = list.numberOfSections; section < sections; section++) {
        for (NSInteger item = 0, items = [list numberOfItemsInSection:section]; item < items; item++) {
            NSIndexPath *path = [NSIndexPath indexPathForItem:item inSection:section];
            UICollectionViewCell *cell = [list cellForItemAtIndexPath:path];
            if (!cell) {
                if (cached) continue;
                if (wash.refreshing) {
                    for (NSIndexPath *visible in list.indexPathsForVisibleItems) {
                        UICollectionViewCell *shown = [list cellForItemAtIndexPath:visible];
                        if (!shown) continue;
                        if (resultRow(shown)) return nil;
                        if (queryRow(shown)) sawQuery = YES;
                    }
                    if (none) *none = sawQuery;
                    return nil;
                }
                // Scrolled past the suggestions: the result found while they showed keeps its place.
                return wash.row ? [list indexPathForCell:wash.row] : nil;
            }
            if (resultRow(cell)) return path;
            if (wash.refreshing && queryRow(cell)) sawQuery = YES;
        }
    }
    if (none) *none = YES;
    return nil;
}

static UICollectionViewCell *top(UICollectionView *list, BOOL *none) {
    NSIndexPath *path = topPath(list, none);
    return path ? [list cellForItemAtIndexPath:path] : nil;
}

static BOOL samePath(NSIndexPath *a, NSIndexPath *b) { return a && b && a.section == b.section && a.item == b.item; }

// Whether an update touches the top result, judged by where it was last laid out and never by the data source, which
// is already ahead of the list while UIKit applies the update. With its row recycled off screen nothing follows the
// result as an insertion or a deletion ahead of it moves it (`shifts`), so any such update counts as touching it.
static BOOL affectsTop(UICollectionView *list, NSArray<NSIndexPath *> *paths, BOOL shifts) {
    SGRSearchWash *wash = objc_getAssociatedObject(list, &kState);
    NSIndexPath *shown = wash.resultPath;
    for (NSIndexPath *path in paths) {
        if (samePath(path, shown)) return YES;
        if (shifts && shown && !wash.row && path.section == shown.section && path.item < shown.item) return YES;
    }
    return NO;
}

static BOOL affectsTopSection(UICollectionView *list, NSIndexSet *sections, BOOL shifts) {
    SGRSearchWash *wash = objc_getAssociatedObject(list, &kState);
    NSIndexPath *shown = wash.resultPath;
    if (!shown) return NO;
    if ([sections containsIndex:shown.section]) return YES;
    return shifts && !wash.row && [sections indexLessThanIndex:shown.section] != NSNotFound;
}

#pragma mark - the wash

// In the coordinates of the root of the view's tree: the window's, on screen.
static CGRect onScreen(UIView *view) {
    UIView *root = view;
    while (root.superview) root = root.superview;
    return [view convertRect:view.bounds toView:root];
}

static CGFloat washAlpha(CGFloat y, CGFloat end) {
    if (y <= 0) return 1;
    if (y >= end) return 0;
    return (1 + cos(M_PI * y / end)) / 2;
}

static void crossfade(CALayer *layer, NSString *key, id from) {
    CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath:key];
    fade.fromValue = from;
    fade.duration = SGRCrossfade;
    fade.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [layer addAnimation:fade forKey:key];
}

// The stretch of the wash where `stretch` is: a color already up crossfades into a new one, a first one fades in.
static void paint(SGRSearchWashStretch *stretch, UIColor *color, CGFloat end, BOOL fade) {
    CGRect span = onScreen(stretch);
    BOOL recolored = ![stretch.paintedColor isEqual:color];
    if (!recolored && CGRectEqualToRect(span, stretch.paintedSpan) && end == stretch.paintedEnd) return;
    CGFloat alpha = CGColorGetAlpha(color.CGColor);
    NSMutableArray *colors = [NSMutableArray arrayWithCapacity:kWashStops + 1];
    NSMutableArray<NSNumber *> *locations = [NSMutableArray arrayWithCapacity:kWashStops + 1];
    for (NSUInteger stop = 0; stop <= kWashStops; stop++) {
        CGFloat location = (CGFloat)stop / kWashStops;
        CGFloat y = CGRectGetMinY(span) + location * CGRectGetHeight(span);
        [colors addObject:(id)[color colorWithAlphaComponent:alpha * washAlpha(y, end)].CGColor];
        [locations addObject:@(location)];
    }
    CAGradientLayer *layer = stretch.gradient;
    if (fade && recolored) {
        NSArray *from = ((CAGradientLayer *)layer.presentationLayer).colors ?: layer.colors;
        if (!stretch.paintedColor) {
            NSMutableArray *clear = [NSMutableArray arrayWithCapacity:colors.count];
            for (NSUInteger stop = 0; stop < colors.count; stop++) [clear addObject:(id)[color colorWithAlphaComponent:0].CGColor];
            from = clear;
        }
        crossfade(layer, @"colors", from);
    } else if (recolored) {
        [layer removeAnimationForKey:@"colors"];
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    layer.colors = colors;
    layer.locations = locations;
    [CATransaction commit];
    stretch.paintedSpan = span;
    stretch.paintedEnd = end;
    stretch.paintedColor = color;
}

// The search header's view, through the controllers holding the list.
static UIView *headerOf(UICollectionView *list) {
    for (UIResponder *r = list.nextResponder; r; r = r.nextResponder) {
        if (![r isKindOfClass:UIViewController.class]) continue;
        for (UIViewController *child in ((UIViewController *)r).childViewControllers) {
            if ([child isKindOfClass:sg_headerClass] && child.viewIfLoaded) return child.viewIfLoaded;
        }
    }
    return nil;
}

// Spotify's scrims above the list, its cells left unwalked.
static void collectScrims(UIView *view, NSHashTable<UIView *> *scrims) {
    for (UIView *sub in view.subviews) {
        if ([sub isKindOfClass:UICollectionView.class]) continue;
        if ([sub isKindOfClass:sg_scrimClass]) [scrims addObject:sub];
        else collectScrims(sub, scrims);
    }
}

static void releaseHeader(SGRSearchHeaderWash *upper) {
    [upper.gradient removeAnimationForKey:@"colors"];
    [upper removeFromSuperview];
    upper.owner = nil;
    upper.paintedColor = nil;
    for (UIView *scrim in upper.scrims.allObjects) scrim.hidden = NO;
    [upper.scrims removeAllObjects];
    upper.scrimsCollected = NO;
}

static void hide(SGRSearchWash *wash) {
    UICollectionView *list = wash.list;
    [wash.lower.gradient removeAnimationForKey:@"colors"];
    if (wash.lower && list.backgroundView == wash.lower) list.backgroundView = nil;
    wash.lower.paintedColor = nil;
    SGRSearchHeaderWash *upper = objc_getAssociatedObject(wash.host, &kHeaderWash);
    if (upper.owner == wash) releaseHeader(upper);
}

static void showHeader(SGRSearchWash *wash, UIColor *color, CGFloat end, BOOL fade) {
    UICollectionView *list = wash.list;
    UIView *header = wash.header, *host = wash.host;
    if (!header || !host || ![header isDescendantOfView:host] || ![list isDescendantOfView:host]) {
        SGRSearchHeaderWash *stale = objc_getAssociatedObject(host, &kHeaderWash);
        if (stale.owner == wash) releaseHeader(stale);
        header = headerOf(list);
        host = list.superview;
        while (host && header && ![header isDescendantOfView:host]) host = host.superview;
        wash.header = header;
        wash.host = header ? host : nil;
        if (!wash.host) return;
    }
    SGRSearchHeaderWash *upper = objc_getAssociatedObject(host, &kHeaderWash);
    if (!upper) {
        upper = [SGRSearchHeaderWash new];
        upper.userInteractionEnabled = NO;
        upper.accessibilityElementsHidden = YES;
        upper.scrims = [NSHashTable weakObjectsHashTable];
        objc_setAssociatedObject(host, &kHeaderWash, upper, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (upper.owner != wash) {
        releaseHeader(upper);
        upper.owner = wash;
    }
    if (host.subviews.firstObject != upper) [host insertSubview:upper atIndex:0];
    CGFloat listTop = CGRectGetMinY([list convertRect:list.bounds toView:host]);
    CGRect frame = CGRectMake(0, 0, host.bounds.size.width, MAX(0, listTop));
    if (!CGRectEqualToRect(upper.frame, frame)) upper.frame = frame;
    paint(upper, color, end, fade);
    // Looked for once per owner: the list lays out on every step of a scroll.
    if (upper.scrimsCollected) return;
    upper.scrimsCollected = YES;
    NSHashTable<UIView *> *scrims = [NSHashTable weakObjectsHashTable];
    collectScrims(host, scrims);
    for (UIView *scrim in scrims) {
        if (scrim.hidden) continue;
        scrim.hidden = YES;
        [upper.scrims addObject:scrim];
    }
}

static BOOL canFade(SGRSearchWash *wash) {
    return wash.list.window && !SGRReduceMotion();
}

static void show(SGRSearchWash *wash, BOOL fade) {
    UICollectionView *list = wash.list;
    UIColor *color = SGRThemeForView && wash.color ? SGRThemeForView(list).card : wash.color;
    if (!sg_color || !color || !list || SGBackgroundEffectiveMode() != SGBackgroundDefault) {
        hide(wash);
        return;
    }
    if (!wash.lower) {
        wash.lower = [SGRSearchWashStretch new];
        wash.lower.userInteractionEnabled = NO;
        wash.lower.accessibilityElementsHidden = YES;
    }
    if (list.backgroundView != wash.lower) list.backgroundView = wash.lower;
    if (!CGRectEqualToRect(wash.lower.frame, list.bounds)) wash.lower.frame = list.bounds;
    CGFloat end = CGRectGetMinY(onScreen(list)) + kWashHeight;
    fade = fade && canFade(wash);
    paint(wash.lower, color, end, fade);
    showHeader(wash, color, end, fade);
}

#pragma mark - the top result's card

// WCAG 2's relative luminance of an sRGB color.
static CGFloat luminance(CGFloat red, CGFloat green, CGFloat blue) {
    CGFloat channels[3] = {red, green, blue};
    for (int i = 0; i < 3; i++) {
        CGFloat c = channels[i];
        channels[i] = c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4);
    }
    return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2];
}

// The contrast of `text` laid over the opaque `red green blue`.
static CGFloat textContrast(UIColor *text, CGFloat red, CGFloat green, CGFloat blue) {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    [text getRed:&r green:&g blue:&b alpha:&a];
    CGFloat ink = luminance(r * a + red * (1 - a), g * a + green * (1 - a), b * a + blue * (1 - a));
    CGFloat surface = luminance(red, green, blue);
    return (MAX(ink, surface) + 0.05) / (MIN(ink, surface) + 0.05);
}

// A step lighter than the wash, darkened to the lightest shade of itself SGRSecondary still reads on.
static UIColor *cardColor(UIColor *field) {
    UIColor *card = SGRElevated(field ?: SGRNeutralField());
    CGFloat red = 0, green = 0, blue = 0, alpha = 0;
    [card getRed:&red green:&green blue:&blue alpha:&alpha];
    UIColor *text = SGRSecondary();
    CGFloat needed = SGRIncreaseContrast() ? kTextContrastIncreased : kTextContrast;
    if (textContrast(text, red, green, blue) >= needed) return card;
    CGFloat dark = 0, light = 1;
    for (NSUInteger step = 0; step < kContrastSteps; step++) {
        CGFloat share = (dark + light) / 2;
        if (textContrast(text, red * share, green * share, blue * share) >= needed) dark = share;
        else light = share;
    }
    return [UIColor colorWithRed:red * dark green:green * dark blue:blue * dark alpha:1];
}

static BOOL isCover(UIView *view) {
    return [view isKindOfClass:UIImageView.class] && view.bounds.size.width >= kMinimumArtwork &&
        view.bounds.size.height >= kMinimumArtwork;
}

// Spotify gives a cover square corners and an artist's picture a circle, on the image view or on a holder of its
// size around it. Only the square takes the thumbnail radius.
static BOOL shapingResult;
static void roundCover(UIView *art, UIView *cell) {
    if (SGCurrentVisualMode()) {
        shapingResult = YES;
        if (((UIImageView *)art).image.isSymbolImage) SGRModeRemoveReflection(art);
        else SGRModeFinishCover(art);
        shapingResult = NO;
        return;
    }
    CGSize size = art.bounds.size;
    CGFloat side = MIN(size.width, size.height);
    NSMutableArray<UIView *> *frames = [NSMutableArray arrayWithObject:art];
    for (UIView *v = art.superview; v && v != cell; v = v.superview) {
        if (fabs(v.bounds.size.width - size.width) > kSizeSlack || fabs(v.bounds.size.height - size.height) > kSizeSlack) break;
        [frames addObject:v];
    }
    for (UIView *v in frames) if (v.layer.cornerRadius >= side / 2 - kCircleSlack) return;
    for (UIView *v in frames) {
        if (v.layer.cornerRadius != SGRRadiusThumb) v.layer.cornerRadius = SGRRadiusThumb;
        if (v.layer.cornerCurve != kCACornerCurveContinuous) v.layer.cornerCurve = kCACornerCurveContinuous;
    }
    if (!art.layer.masksToBounds) art.layer.masksToBounds = YES;
}

static UICollectionViewCell *containingCell(UIView *view) {
    for (UIView *v = view.superview; v; v = v.superview) {
        if ([v isKindOfClass:UICollectionViewCell.class]) return (UICollectionViewCell *)v;
    }
    return nil;
}

static BOOL inResultRow(UIView *view, UICollectionViewCell *cell) {
    UICollectionView *list = (UICollectionView *)cell.superview;
    return [list isKindOfClass:sg_listClass] && resultList(list) && resultRow(cell) && [view isDescendantOfView:cell.contentView];
}

static void alignSave(UIView *row, UIView *card);

#import "SearchTopCard.inc"

static void fitCard(SGRSearchCard *card) {
    UIView *row = card.superview, *cover = card.cover;
    if (!row || ![cover isDescendantOfView:row]) return;
    CGRect art = SGFrameIn(cover, row);
    CGRect bounds = row.bounds;
    CGFloat inset = MIN(CGRectGetMinX(art) - CGRectGetMinX(bounds), CGRectGetMaxX(bounds) - CGRectGetMaxX(art)) - kCardPadding;
    CGRect frame = card.holding ? CGRectInset(cardColumn(bounds), SGRSideMargin, kCardGap) : CGRectInset(bounds, inset, 0);
    if (!CGRectEqualToRect(card.frame, frame)) card.frame = frame;
    alignSave(row, card);
}

// Neither a child settling its bounds nor Spotify resetting a radius after setImage: needs another cell layout.
// Watch the layers themselves so the order of those writes relative to image delivery does not matter.
@interface SGRSearchCoverWatch : NSObject
@property(nonatomic, weak) UIView *frameView;
@property(nonatomic, strong) CALayer *layer;
@end

@implementation SGRSearchCoverWatch
- (void)refresh:(NSString *)path {
    UIView *frame = self.frameView;
    UICollectionViewCell *cell = containingCell(frame);
    if (!inResultRow(frame, cell)) return;
    SGRSearchWash *wash = objc_getAssociatedObject(cell, &kRow);
    if ([wash.card.cover isDescendantOfView:frame]) fitCard(wash.card);
    if ([path isEqual:@"position"]) return;
    SGForEachView(frame, ^(UIView *view) {
        if (isCover(view)) roundCover(view, cell);
    });
}
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if ([path isEqual:@"cornerRadius"] && (SGCurrentVisualMode() ? (NSThread.isMainThread && shapingResult) :
        [change[NSKeyValueChangeNewKey] doubleValue] == SGRRadiusThumb)) return;
    if (NSThread.isMainThread) [self refresh:path];
    else dispatch_async(dispatch_get_main_queue(), ^{ [self refresh:path]; });
}
- (void)dealloc {
    [_layer removeObserver:self forKeyPath:@"bounds"];
    [_layer removeObserver:self forKeyPath:@"position"];
    [_layer removeObserver:self forKeyPath:@"cornerRadius"];
}
@end

static void followCover(UIView *art, UICollectionViewCell *cell) {
    static char key;
    for (UIView *v = art; v && v != cell.contentView; v = v.superview) {
        if (objc_getAssociatedObject(v, &key)) continue;
        SGRSearchCoverWatch *watch = [SGRSearchCoverWatch new];
        watch.frameView = v;
        watch.layer = v.layer;
        [v.layer addObserver:watch forKeyPath:@"bounds" options:0 context:NULL];
        [v.layer addObserver:watch forKeyPath:@"position" options:0 context:NULL];
        [v.layer addObserver:watch forKeyPath:@"cornerRadius" options:NSKeyValueObservingOptionNew context:NULL];
        objc_setAssociatedObject(v, &key, watch, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (isCover(art)) roundCover(art, cell);
}

static void roundCovers(UICollectionViewCell *cell) {
    SGForEachView(cell.contentView, ^(UIView *view) {
        if ([view isKindOfClass:UIImageView.class]) followCover(view, cell);
    });
}

// The row's lines of text, the topmost (its title) first.
static NSArray<UILabel *> *linesIn(UICollectionViewCell *cell) {
    NSMutableArray<UILabel *> *lines = [NSMutableArray array];
    SGForEachView(cell.contentView, ^(UIView *view) {
        if ([view isKindOfClass:UILabel.class] && !view.hidden && view.alpha > 0 && ((UILabel *)view).text.length)
            [lines addObject:(UILabel *)view];
    });
    [lines sortWithOptions:NSSortStable usingComparator:^NSComparisonResult(UILabel *a, UILabel *b) {
        CGFloat ya = CGRectGetMinY(SGFrameIn(a, cell)), yb = CGRectGetMinY(SGFrameIn(b, cell));
        return ya < yb ? NSOrderedAscending : ya > yb ? NSOrderedDescending : NSOrderedSame;
    }];
    return lines;
}

static void themeSearchIcons(UIView *root, UIColor *ink) {
    if (!root) return;
    SGForEachView(root, ^(UIView *view) {
        if ([view isKindOfClass:objc_lookUpClass("SPTEncoreIconView")] ||
            ([view isKindOfClass:UIImageView.class] && !isCover(view)) || [view isKindOfClass:UIButton.class])
            SGRThemeStyle(view, ink, nil);
    });
}

static void themeResultRow(UICollectionViewCell *cell, UIView *query, SGRSearchCard *card, NSArray<UILabel *> *lines) {
    if (!cell.window) return;
    SGRThemePalette *palette = SGRThemeForView(cell.superview);
    SGRThemeStyle(cell, nil, palette.canvas);
    SGRThemeStyle(cell.contentView, nil, UIColor.clearColor);
    UIView *row = query ?: SGFirstView(cell.contentView, ^BOOL(UIView *view) {
        return [view.accessibilityIdentifier hasSuffix:@"RowSearch"];
    });
    if (row) SGRThemeStyle(row, nil, UIColor.clearColor);
    CGFloat r, g, b;
    BOOL artwork = card && !card.backgroundCard && [card.backgroundColor getRed:&r green:&g blue:&b alpha:NULL] &&
                   textContrast(UIColor.whiteColor, r, g, b) >= (SGRIncreaseContrast() ? kTextContrastIncreased : kTextContrast);
    UIColor *primary = artwork ? UIColor.whiteColor : palette.primary;
    if (query) themeSearchIcons(query, primary);
    if (sg_color && [query.accessibilityIdentifier isEqual:kSuggestionRow]) return;
    for (UILabel *line in lines) {
        UIColor *ink = line == lines.firstObject || artwork ? primary : palette.secondary;
        SGRThemeStyle(line, ink, nil);
    }
}

static void restoreInks(SGRSearchCard *card) {
    for (UILabel *label in card.spotifyInks.keyEnumerator.allObjects) {
        if ([label.textColor isEqual:card.ink]) label.textColor = [card.spotifyInks objectForKey:label];
    }
    [card.spotifyInks removeAllObjects];
    card.ink = nil;
}

// The kind and the artist under the title in SGRSecondary, the ink the card's color is held for. Spotify's own color
// comes back when the card goes, or is taken again when Spotify sets one.
static void inkLines(SGRSearchCard *card, NSArray<UILabel *> *lines) {
    UIColor *secondary = SGRSecondary();
    NSArray<UILabel *> *others = lines.count > 1 ? [lines subarrayWithRange:NSMakeRange(1, lines.count - 1)] : @[];
    for (UILabel *label in card.spotifyInks.keyEnumerator.allObjects) {
        if ([others containsObject:label]) continue;
        if ([label.textColor isEqual:card.ink]) label.textColor = [card.spotifyInks objectForKey:label];
        [card.spotifyInks removeObjectForKey:label];
    }
    for (UILabel *label in others) {
        UIColor *current = label.textColor;
        if ([current isEqual:secondary]) continue;
        // Ours from before Increase Contrast changed SGRSecondary is not Spotify's.
        if (![card.spotifyInks objectForKey:label] || ![current isEqual:card.ink]) [card.spotifyInks setObject:current forKey:label];
        label.textColor = secondary;
    }
    card.ink = secondary;
}

static UIFont *boldFace(UIFont *font) {
    UIFontDescriptor *descriptor = font.fontDescriptor;
    UIFontDescriptorSymbolicTraits traits = descriptor.symbolicTraits;
    if (traits & UIFontDescriptorTraitBold) return font;
    UIFontDescriptor *bold = [descriptor fontDescriptorWithSymbolicTraits:traits | UIFontDescriptorTraitBold];
    return bold ? [UIFont fontWithDescriptor:bold size:font.pointSize] : font;
}

static void restoreTitle(SGRSearchCard *card) {
    UILabel *title = card.title;
    if (title && card.spotifyFont && [title.font isEqual:card.boldFont]) title.font = card.spotifyFont;
    card.title = nil;
    card.spotifyFont = card.boldFont = nil;
}

// Spotify sets the title's font again when it configures the row: the bold face follows the one it set last.
static void emboldenTitle(SGRSearchCard *card, UILabel *title) {
    if (card.title != title) restoreTitle(card);
    card.title = title;
    if (!title) return;
    if (![title.font isEqual:card.boldFont]) {
        card.spotifyFont = title.font;
        card.boldFont = boldFace(title.font);
    }
    if (![title.font isEqual:card.boldFont]) title.font = card.boldFont;
}

static void unstyleCard(SGRSearchWash *wash) {
    SGRSearchCard *card = wash.card;
    if (!card) return;
    if (card.superview) SGRRestingCoversMoved();
    releaseCard(card);
    restoreTitle(card);
    restoreInks(card);
    if (card.superview) alignSave(card.superview, nil);
    [card removeFromSuperview];
}

static void styleCard(SGRSearchWash *wash, BOOL result) {
    UICollectionViewCell *row = wash.row;
    if (!row) return;
    if (result) roundCovers(row);
    UIView *cover = sg_topCard && result ? SGFirstView(row.contentView, ^BOOL(UIView *view) { return isCover(view); }) : nil;
    CGSize size = row.bounds.size;
    if (!cover) {
        unstyleCard(wash);
        return;
    }
    SGRSearchCard *card = wash.card;
    if (!card) {
        card = [SGRSearchCard new];
        card.userInteractionEnabled = NO;
        [card addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:card action:@selector(tapped)]];
        card.accessibilityElementsHidden = YES;
        card.layer.cornerCurve = kCACornerCurveContinuous;
        card.spotifyInks = [NSMapTable weakToStrongObjectsMapTable];
        wash.card = card;
    }
    if (row.subviews.firstObject != card) [row insertSubview:card atIndex:0];
    card.cover = cover;
    NSNumber *natural = objc_getAssociatedObject(row, &kCardNatural);
    if (!natural) releaseCard(card);
    BOOL enlarged = natural && layoutCard(row, card, natural.doubleValue);
    card.userInteractionEnabled = card.holding;
    fitCard(card);
    CGFloat radius = MIN(SGRRadiusCard, size.height / 2);
    if (card.layer.cornerRadius != radius) card.layer.cornerRadius = radius;
    UIColor *background = SGRBackgroundCard(nil);
    UIColor *fill = background ?: cardColor(wash.color);
    if (![card.backgroundColor isEqual:fill]) {
        if (!background && !card.backgroundCard && card.backgroundColor && canFade(wash))
            crossfade(card.layer, @"backgroundColor", (__bridge id)(card.layer.presentationLayer.backgroundColor ?: card.backgroundColor.CGColor));
        else [card.layer removeAnimationForKey:@"backgroundColor"];
        [UIView performWithoutAnimation:^{ card.backgroundColor = fill; }];
    }
    card.backgroundCard = background != nil;
    NSArray<UILabel *> *lines = enlarged ? @[card.largeTitle, card.subtitle] : linesIn(row);
    emboldenTitle(card, enlarged ? nil : lines.firstObject);
    if (SGRThemeStyle) themeResultRow(row, nil, card, lines);
    else inkLines(card, lines);
    SGRRestingCoverNote(row, NO, ^UIImageView *(UIView *view) {
        SGRSearchWash *owner = objc_getAssociatedObject(view, &kRow);
        return owner.card.superview == view && [owner.card.cover isDescendantOfView:view] ? (UIImageView *)owner.card.cover : nil;
    }, ^SGRRestingCover *(UIView *view) {
        return albumOf((UICollectionViewCell *)view);
    });
}

#pragma mark - suggestions

// What is typed in the search field: Spotify's own text view (SearchBarSearch.TextField) in the header.
static UITextView *searchField(UICollectionView *list) {
    static char fieldKey;
    id field = SGFindIdentifier(headerOf(list), @"SearchBarSearch.TextField", &fieldKey);
    return [field isKindOfClass:UITextView.class] ? field : nil;
}

static void themeResultList(UICollectionView *list) {
    if (!list.window) return;
    SGRThemePalette *palette = SGRThemeForView(list);
    SGRThemeStyle(list, nil, palette.canvas);
    UIView *header = headerOf(list);
    if (!header) return;
    SGRThemeStyle(searchField(list), palette.primary, nil);
    themeSearchIcons(header, palette.primary);
}

static UILabel *suggestionLabel(UIView *query) {
    if (![query.accessibilityIdentifier isEqual:kSuggestionRow]) return nil;
    return (UILabel *)SGFirstView(query, ^BOOL(UIView *view) {
        return [view isKindOfClass:UILabel.class] && ((UILabel *)view).text.length && SGShownUnder(view, query);
    });
}

@interface SGRSuggestionInk : NSObject
@property(nonatomic, copy) NSAttributedString *drawn;
@property(nonatomic, copy) NSString *typed;
@property(nonatomic, strong) UIColor *primary;
@property(nonatomic, strong) UIColor *secondary;
@end

@implementation SGRSuggestionInk
@end

// The part of the suggestion that matches what is typed in SGRPrimary, the rest of it in SGRSecondary; all of it in
// SGRPrimary when nothing matches. Spotify's font and every other attribute of its text stay.
static void inkSuggestion(UILabel *label, NSString *typed) {
    static char inkKey;
    NSAttributedString *drawn = label.attributedText;
    if (!drawn.length) return;
    typed = [typed stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] ?: @"";
    UIColor *primary = SGRPrimary(), *secondary = SGRSecondary();
    SGRSuggestionInk *ink = objc_getAssociatedObject(label, &inkKey);
    if ([ink.typed isEqual:typed] && [ink.primary isEqual:primary] && [ink.secondary isEqual:secondary] &&
        (ink.drawn == drawn || [ink.drawn isEqualToAttributedString:drawn])) return;
    if (!ink) {
        ink = [SGRSuggestionInk new];
        objc_setAssociatedObject(label, &inkKey, ink, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSMutableAttributedString *inked = drawn.mutableCopy;
    NSRange match = typed.length ? [inked.string rangeOfString:typed options:NSCaseInsensitiveSearch | NSDiacriticInsensitiveSearch]
                                 : NSMakeRange(NSNotFound, 0);
    BOOL matched = match.location != NSNotFound;
    [inked addAttribute:NSForegroundColorAttributeName value:matched ? secondary : primary range:NSMakeRange(0, inked.length)];
    if (matched) [inked addAttribute:NSForegroundColorAttributeName value:primary range:match];
    if (![inked isEqualToAttributedString:drawn]) label.attributedText = inked;
    ink.drawn = label.attributedText;
    ink.typed = typed;
    ink.primary = primary;
    ink.secondary = secondary;
}

#import "SearchActions.inc"

// A suggestion's text inked by what is typed, and a hairline under it from its text's leading edge to the row's
// trailing edge, a layer with its actions off so a reused row does not slide it into place. Any other row hides it.
static void styleSuggestion(UICollectionViewCell *cell, UILabel *text, NSString *typed) {
    CALayer *line = objc_getAssociatedObject(cell, &kLine);
    if (!text) {
        if (line && !line.hidden) line.hidden = YES;
        return;
    }
    inkSuggestion(text, typed);
    if (!line) {
        line = [CALayer layer];
        objc_setAssociatedObject(cell, &kLine, line, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (line.superlayer != cell.layer) [cell.layer addSublayer:line];
    CGColorRef color = SGRHairline().CGColor;
    if (!CGColorEqualToColor(line.backgroundColor, color)) line.backgroundColor = color;
    CGSize size = cell.bounds.size;
    CGFloat thickness = 1 / MAX(1, cell.traitCollection.displayScale);
    CGRect frame = SGFrameIn(text, cell);
    BOOL rtl = cell.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    CGFloat left = rtl ? 0 : CGRectGetMinX(frame), right = rtl ? CGRectGetMaxX(frame) : size.width;
    CGRect place = CGRectMake(left, size.height - thickness, MAX(0, right - left), thickness);
    if (!CGRectEqualToRect(line.frame, place)) line.frame = place;
    line.hidden = NO;
    [CATransaction commit];
}

static void styleRow(UICollectionViewCell *cell) {
    UIView *query = queryRow(cell);
    BOOL result = !query && rowHeight(cell);
    updateSave(cell, result);
    UICollectionView *list = (id)cell.superview;
    UILabel *text = suggestionLabel(query);
    BOOL reconfigured = objc_getAssociatedObject(cell, &kReconfiguredWinner) != nil;
    if (reconfigured) objc_setAssociatedObject(cell, &kReconfiguredWinner, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UITextView *field = nil;
    if (text || reconfigured || objc_getAssociatedObject(cell, &kHintRow)) {
        field = searchField(list);
        updateRowCompletion(list, cell, text, field);
    }
    if (SGRThemeStyle && (query || result)) {
        SGRSearchWash *wash = objc_getAssociatedObject(cell, &kRow);
        if (!(wash.row == cell && wash.card.superview == cell))
            themeResultRow(cell, query, nil, sg_color && [query.accessibilityIdentifier isEqual:kSuggestionRow] ? nil : linesIn(cell));
    }
    if (!sg_color && !sg_topCard) {
        if (result && SGCurrentVisualMode()) roundCovers(cell);
        return;
    }
    if (sg_color) styleSuggestion(cell, objc_getAssociatedObject(cell, &kPillNatural) ? nil : text, field.text);
    SGRSearchWash *wash = objc_getAssociatedObject(cell, &kRow);
    if (wash.row == cell) styleCard(wash, result);
    else if (result) roundCovers(cell);
}

#pragma mark - state

static void detachRow(SGRSearchWash *wash) {
    unstyleCard(wash);
    objc_setAssociatedObject(wash.row, &kRow, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    wash.row = nil;
}

static void clear(UICollectionView *list) {
    SGRSearchWash *wash = objc_getAssociatedObject(list, &kState);
    if (!wash) return;
    hide(wash);
    detachRow(wash);
    objc_setAssociatedObject(list, &kState, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void cancelRead(SGRSearchWash *wash) {
    ++wash.generation;
    wash.image = wash.displayedImage;
    wash.replacing = NO;
    wash.waitingForCover = NO;
}

static void abandonReplacement(SGRSearchWash *wash) {
    if (wash.replacing || wash.waitingForCover) {
        wash.color = nil;
        wash.displayedImage = nil;
        hide(wash);
        styleCard(wash, resultRow(wash.row));
    }
    cancelRead(wash);
}

static void refresh(UICollectionView *list) {
    SGRSearchWash *wash = objc_getAssociatedObject(list, &kState);
    if (!wash) return;
    if (filterList(list)) {
        clear(list);
        return;
    }
    cancelRead(wash);
    wash.refreshing = YES;
    [list setNeedsLayout];
}

static void sample(SGRSearchWash *wash, UIImage *image) {
    if (!image) {
        abandonReplacement(wash);
        return;
    }
    wash.waitingForCover = NO;
    if (image == wash.displayedImage) wash.replacing = NO;
    if (wash.image == image) return;
    wash.image = image;
    NSUInteger generation = ++wash.generation;
    if (image == wash.displayedImage) return;
    __weak SGRSearchWash *weak = wash;
    [SGRPalette paletteForImage:image request:(SGRPaletteRequest){.mainColor = YES} completion:^(SGRPalette *palette) {
        SGRSearchWash *current = weak;
        UICollectionView *owner = current.list;
        if (!current || generation != current.generation || objc_getAssociatedObject(owner, &kState) != current) return;
        if (!hasResults(owner)) { clear(owner); return; }
        BOOL none = NO;
        UICollectionViewCell *visible = top(owner, &none);
        if (none) { clear(owner); return; }
        if (visible && visible != current.row) return;
        if (sg_color && owner.backgroundView && owner.backgroundView != current.lower) return;
        UIColor *color = palette.fieldColor;
        current.replacing = NO;
        current.displayedImage = color ? current.image : nil;
        current.color = color;
        show(current, YES);
        styleCard(current, resultRow(current.row));
    }];
}

static void inspect(SGRSearchWash *wash, UICollectionViewCell *row, UIImageView *preferred) {
    if (wash.refreshing && preferred) return;
    __block UIImageView *cover = nil;
    __block BOOL waitingForImage = NO;
    __weak SGRSearchWash *weak = wash;
    SGForEachView(row.contentView, ^(UIView *view) {
        if (![view isKindOfClass:UIImageView.class]) return;
        UIImageView *art = (UIImageView *)view;
        SGRObserveImageForKey(art, &kState, ^(UIImageView *changed) {
            SGRSearchWash *current = weak;
            UICollectionViewCell *first = current.row;
            if (first && [changed isDescendantOfView:first] && hasResults(current.list) && top(current.list, NULL) == first)
                inspect(current, first, changed);
        });
        UIImage *image = art.image;
        if (!image) waitingForImage = YES;
        if (image.size.width < kMinimumArtwork || image.size.height < kMinimumArtwork || image.isSymbolImage) return;
        // The incoming cover can load before Spotify removes the previous artwork view.
        BOOL incoming = wash.refreshing ? image != wash.displayedImage : image == wash.image;
        if (!cover || art == preferred || (cover != preferred && incoming)) cover = art;
    });
    // A reused row can lose its image without a layout pass. Repeated nil notifications share one deadline.
    if (!cover && waitingForImage && wash.image == wash.displayedImage) {
        if (!wash.color || wash.waitingForCover) return;
        wash.waitingForCover = YES;
        NSUInteger generation = ++wash.generation;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kCoverGraceSeconds * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            SGRSearchWash *current = weak;
            if (current.waitingForCover && current.generation == generation) abandonReplacement(current);
        });
        return;
    }
    sample(wash, cover.image);
}

static NSHashTable<UICollectionView *> *resultLists;

%group ResultLists
%hook SGRResultList
- (void)layoutSubviews {
    %orig;
    UICollectionView *list = (UICollectionView *)self;
    if (SGRThemeStyle && resultList(list)) themeResultList(list);
    if (!hasResults(list)) { removeCompletion(list); clear(list); return; }
    [resultLists addObject:list];
    updateCompletion(list);
    if (!sg_color && !sg_topCard) return;
    BOOL none = NO;
    NSIndexPath *path = topPath(list, &none);
    UICollectionViewCell *row = path ? [list cellForItemAtIndexPath:path] : nil;
    SGRSearchWash *wash = objc_getAssociatedObject(list, &kState);
    if (!row) {
        if (none) clear(list);
        else if (wash.refreshing) detachRow(wash);
        return;
    }
    if (wash.row == row && !wash.refreshing) {
        wash.resultPath = path;
        show(wash, NO);
        return;
    }
    if (sg_color && list.backgroundView && list.backgroundView != wash.lower) return;
    if (!wash) {
        wash = [SGRSearchWash new];
        wash.list = list;
        objc_setAssociatedObject(list, &kState, wash, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (wash.row != row) {
        cancelRead(wash);
        detachRow(wash);
        wash.row = row;
        objc_setAssociatedObject(row, &kRow, wash, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    wash.replacing = wash.color != nil;
    wash.resultPath = path;
    styleCard(wash, resultRow(row));
    inspect(wash, row, nil);
    wash.refreshing = NO;
    show(wash, NO);
}
// Another tab, the page popped or covered: nothing of the wash waits off screen for the list to come back.
- (void)didMoveToWindow {
    %orig;
    UICollectionView *list = (UICollectionView *)self;
    if (!list.window) { [resultLists removeObject:list]; removeCompletion(list); clear(list); }
    else [list setNeedsLayout];
}
- (void)reloadData {
    removeCompletion((UICollectionView *)self);
    refresh((UICollectionView *)self);
    %orig;
}
- (void)reloadItemsAtIndexPaths:(NSArray *)paths {
    if (affectsTop((UICollectionView *)self, paths, NO)) refresh((UICollectionView *)self);
    %orig;
}
- (void)reconfigureItemsAtIndexPaths:(NSArray *)paths {
    UICollectionView *list = (UICollectionView *)self;
    if (resultList(list)) {
        for (NSIndexPath *path in paths) {
            UICollectionViewCell *cell = [list cellForItemAtIndexPath:path];
            BOOL winner = objc_getAssociatedObject(cell, &kHintRow) || objc_getAssociatedObject(cell, &kReconfiguredWinner);
            resetActions(cell);
            if (winner) objc_setAssociatedObject(cell, &kReconfiguredWinner, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
    if (affectsTop(list, paths, NO)) refresh(list);
    %orig;
}
- (void)insertItemsAtIndexPaths:(NSArray *)paths {
    if (affectsTop((UICollectionView *)self, paths, YES)) refresh((UICollectionView *)self);
    %orig;
}
- (void)deleteItemsAtIndexPaths:(NSArray *)paths {
    if (affectsTop((UICollectionView *)self, paths, YES)) refresh((UICollectionView *)self);
    %orig;
}
- (void)moveItemAtIndexPath:(NSIndexPath *)from toIndexPath:(NSIndexPath *)to {
    if (affectsTop((UICollectionView *)self, @[from, to], YES)) refresh((UICollectionView *)self);
    %orig;
}
- (void)reloadSections:(NSIndexSet *)sections {
    if (affectsTopSection((UICollectionView *)self, sections, NO)) refresh((UICollectionView *)self);
    %orig;
}
- (void)insertSections:(NSIndexSet *)sections {
    if (affectsTopSection((UICollectionView *)self, sections, YES)) refresh((UICollectionView *)self);
    %orig;
}
- (void)deleteSections:(NSIndexSet *)sections {
    if (affectsTopSection((UICollectionView *)self, sections, YES)) refresh((UICollectionView *)self);
    %orig;
}
- (void)moveSection:(NSInteger)from toSection:(NSInteger)to {
    NSMutableIndexSet *moved = [NSMutableIndexSet indexSetWithIndex:from];
    [moved addIndex:to];
    if (affectsTopSection((UICollectionView *)self, moved, YES)) refresh((UICollectionView *)self);
    %orig;
}
%end

%hook _TtC12Element_List18CollectionViewCell
- (UICollectionViewLayoutAttributes *)preferredLayoutAttributesFittingAttributes:(UICollectionViewLayoutAttributes *)attributes {
    UICollectionViewLayoutAttributes *result = %orig;
    UICollectionViewCell *cell = (id)self;
    UICollectionView *list = (id)cell.superview;
    if (![list isKindOfClass:sg_listClass] || !resultList(list)) return result;
    NSIndexPath *path = attributes.indexPath;
    UIView *query = queryRow(cell);
    BOOL suggestion = [query.accessibilityIdentifier isEqual:kSuggestionRow];
    BOOL top = sg_topCard && isTopResult(list, path, suggestion);
    objc_setAssociatedObject(cell, &kTopKey, top ? @YES : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    BOOL enlarge = top && !query && result.size.height <= kTallestRow && SGFirstView(cell.contentView, ^BOOL(UIView *v) {
        return [v.accessibilityIdentifier hasSuffix:@"RowSearch"];
    });
    objc_setAssociatedObject(cell, &kCardNatural, enlarge ? @(result.size.height) : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (sg_completion && suggestion && autocomplete(list) && path.section == 0 && suggestionLabel(query) && searchField(list)) {
        objc_setAssociatedObject(cell, &kPillNatural, @(MAX(1, result.size.height)), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        result.size = CGSizeMake(result.size.width, path.item == 0 ? kPillsHeight : 0);
    } else {
        unfold(cell);
        if (enlarge) result.size = CGSizeMake(result.size.width, kRowHeight + 2 * kCardGap);
    }
    return result;
}
- (void)applyLayoutAttributes:(UICollectionViewLayoutAttributes *)attributes {
    %orig;
    UICollectionViewCell *cell = (id)self;
    UICollectionView *list = (id)cell.superview;
    if (![list isKindOfClass:sg_listClass] || !resultList(list)) return;
    NSIndexPath *path = attributes.indexPath;
    if (sg_topCard) {
        BOOL suggestion = [queryRow(cell).accessibilityIdentifier isEqual:kSuggestionRow];
        BOOL top = isTopResult(list, path, suggestion);
        if (top != (objc_getAssociatedObject(cell, &kTopKey) != nil)) {
            objc_setAssociatedObject(cell, &kTopKey, top ? @YES : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [cell invalidateIntrinsicContentSize];
        }
    }
    if (objc_getAssociatedObject(cell, &kPillNatural)) {
        BOOL first = path.item == 0;
        if (first != (attributes.size.height > 1)) [cell invalidateIntrinsicContentSize];
        if (!first) {
            [objc_getAssociatedObject(cell, &kPillsKey) removeFromSuperview];
            objc_setAssociatedObject(cell, &kPillsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
}
- (void)layoutSubviews {
    %orig;
    UICollectionViewCell *cell = (UICollectionViewCell *)self;
    UICollectionView *list = (UICollectionView *)cell.superview;
    if ([list isKindOfClass:sg_listClass] && resultList(list)) {
        NSNumber *natural = objc_getAssociatedObject(cell, &kPillNatural);
        if (natural) {
            if ([queryRow(cell).accessibilityIdentifier isEqual:kSuggestionRow]) {
                SGRHoldContent(cell, CGRectMake(0, 0, cell.bounds.size.width, natural.doubleValue));
                cell.contentView.hidden = YES;
                cell.clipsToBounds = YES;
                SGRSearchPills *pills = objc_getAssociatedObject(cell, &kPillsKey);
                if (pills && !CGRectEqualToRect(pills.frame, cell.bounds)) pills.frame = cell.bounds;
            } else unfold(cell);
        }
        styleRow(cell);
    } else resetActions(cell);
}
- (void)prepareForReuse {
    UICollectionViewCell *cell = (id)self;
    if ((SGRThemeStyle || SGCurrentVisualMode()) && [cell.superview isKindOfClass:sg_listClass] && resultList((id)cell.superview))
        SGForEachView(cell, ^(UIView *view) {
            if (SGRThemeStyle) SGRThemeStyle(view, nil, nil);
            if (SGCurrentVisualMode() && [view isKindOfClass:UIImageView.class]) {
                shapingResult = YES;
                SGRModeRemoveReflection(view);
                shapingResult = NO;
            }
        });
    resetActions((UICollectionViewCell *)self);
    unfold(cell);
    objc_setAssociatedObject(cell, &kTopKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(cell, &kCardNatural, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SGRSearchWash *wash = objc_getAssociatedObject(self, &kRow);
    if (wash) {
        // The result keeps its place (resultPath) for the updates that may reach it off screen.
        if (wash.image != wash.displayedImage) abandonReplacement(wash);
        else cancelRead(wash);
        detachRow(wash);
    }
    %orig;
}
%end

%end
%group ResultImages
// A placeholder can be replaced with an entirely new image view after the row was laid out.
%hook UIImageView
- (void)didMoveToWindow {
    %orig;
    if (!self.window) return;
    UICollectionViewCell *cell = containingCell(self);
    if (!cell) return;
    if (inResultRow(self, cell)) followCover(self, cell);
    SGRSearchWash *wash = objc_getAssociatedObject(cell, &kRow);
    if (wash && hasResults(wash.list) && top(wash.list, NULL) == cell) inspect(wash, cell, self);
}
%end
%end

%ctor {
    if (!SGRedesignedUI()) return;
    sg_color = SGEnabled(SGRKeySearchResultColor);
    sg_topCard = SGEnabled(SGRKeySearchTopCard);
    sg_completion = SGEnabled(SGRKeySearchCompletion);
    sg_listClass = NSClassFromString(@"_TtC18Search_FeatureImpl29TouchCancellingCollectionView");
    sg_headerClass = NSClassFromString(@"_TtC18Search_FeatureImpl20HeaderViewController");
    sg_scrimClass = NSClassFromString(kScrimClass);
    if (sg_listClass && NSClassFromString(@"_TtC12Element_List18CollectionViewCell")) {
        resultLists = [NSHashTable weakObjectsHashTable];
        for (NSString *name in @[SGAppBackgroundChanged, UIAccessibilityReduceTransparencyStatusDidChangeNotification,
                                 UIAccessibilityDarkerSystemColorsStatusDidChangeNotification]) {
            [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
                for (UICollectionView *list in resultLists.allObjects) SGRRefreshSearchResults(list);
            }];
        }
        %init(ResultLists, SGRResultList = sg_listClass);
        if (sg_color || sg_topCard || SGCurrentVisualMode()) {
            %init(ResultImages);
        }
    }
}
