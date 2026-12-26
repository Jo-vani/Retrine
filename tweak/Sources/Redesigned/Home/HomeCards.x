// Home redesign: every card Home keeps is the same Encore button, told apart where it lays out:
//   id=Shortcut.Card.Home          a shortcut tile 181x48 r=4 that clips, in a ConfigurableUIEventObservingView
//                                  r=4 (trees/clean/home/01.txt:36-37): the cover radius, continuous, and its
//                                  picture run across it (HomeTiles.m)
//   id=Components.UI.HomeCard      a shelf card, its picture Encore.ImageView 149x149 > UIImageView with no radius
//                                  of its own (10.txt:2280-2286): cut at the cover radius, continuous, over the
//                                  4pt Spotify bakes into the picture (an artist's round one sits inside it)
//   in Discovery_MediumDensityCardKit.DJMDCView   the DJ card 370x192 r=8 that clips (01.txt:477-478): the card
//                                  radius, and without the Beta badge (:503). The transcript Spotify's DJ talks
//                                  through (Discovery_MediumDensityCardKit.TranscriptView, :500) stays, as it is
//                                  without the redesign: taken off, the card had nothing to say
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRModeFinish.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Player/Player.h"
#import "Home.h"
#import "Redesigned/Kit/SGRFocus.h"
#import "Redesigned/Theme/SGRTheme.h"

// Below this a card's picture is a glyph or a placeholder, not a cover.
static const CGFloat kCoverMinWidth = 80;

static char kImageKey;

static void roundCorners(UIView *view, CGFloat radius) {
    CALayer *layer = view.layer;
    if (layer.cornerRadius != radius) layer.cornerRadius = radius;
    if (layer.cornerCurve != kCACornerCurveContinuous) layer.cornerCurve = kCACornerCurveContinuous;
}

static void roundCover(UIView *card) {
    UIView *holder = SGRFindByIdentifier(card, @"Encore.ImageView", &kImageKey);
    if (SGCurrentVisualMode()) {
        if (CGRectIsEmpty(holder.bounds) || holder.bounds.size.width >= 36) SGRModeFinishCover(holder);
        else SGRModeRemoveReflection(holder);
        return;
    }
    if (holder.bounds.size.width < kCoverMinWidth) return;
    for (UIView *sub in holder.subviews) {
        if (![sub isKindOfClass:UIImageView.class]) continue;
        roundCorners(sub, SGRFocus() ? 8 : SGRRadiusCover);
        if (!sub.layer.masksToBounds) sub.layer.masksToBounds = YES;
    }
}

// The badge's own labels are plain UILabels the Kit keeps transparent; the Swift views around them take their alpha
// again on every pass.
static void calmDJ(UIView *card) {
    for (UIView *sub in card.subviews) {
        if (!SGClassNamed(sub.class, @"BetaBadge")) continue;
        if (sub.alpha != 0) sub.alpha = 0;
        sub.accessibilityElementsHidden = YES;
        SGForEachView(sub, ^(UIView *v) {
            if ([v isKindOfClass:UILabel.class]) SGRSuppress(v);
        });
    }
}

// The button's content (Encore's card, the cover's holder, a tile's row with its playing indicator) is laid out after
// the button's own pass otherwise; brought up to date now, the styling reads final frames.
static void settle(UIView *button) {
    if (!SGRHomeLook() && !SGRHomeShortcutGlass()) return;
    for (UIView *sub in button.subviews) [sub layoutIfNeeded];
}

static char kGridKey, kPendingGridKey, kShortcutKey;
enum { kPosterColumns = 4, kPosterCount = 8 };

static BOOL eightShortcuts(UICollectionView *list) {
    return !list.accessibilityIdentifier.length && list.numberOfSections == 1 && [list numberOfItemsInSection:0] == kPosterCount;
}

static CGRect shortcutBand(UICollectionViewLayout *layout) {
    NSValue *value = objc_getAssociatedObject(layout, &kGridKey);
    if (!value) return CGRectNull;
    UICollectionView *list = layout.collectionView;
    CGRect band = value.CGRectValue;
    if (!eightShortcuts(list) || fabs(CGRectGetWidth(band) + 2 * band.origin.x - list.bounds.size.width) > 2) {
        objc_setAssociatedObject(layout, &kGridKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return CGRectNull;
    }
    return band;
}

static void recognizeGrid(UIView *button) {
    UIView *parent = button.superview;
    while (parent && ![parent isKindOfClass:UICollectionView.class]) parent = parent.superview;
    UICollectionView *list = (UICollectionView *)parent;
    UICollectionViewLayout *layout = list.collectionViewLayout;
    if (![layout isKindOfClass:UICollectionViewCompositionalLayout.class] && ![layout isKindOfClass:UICollectionViewFlowLayout.class]) return;
    if (objc_getAssociatedObject(layout, &kGridKey) || objc_getAssociatedObject(layout, &kPendingGridKey)) return;
    objc_setAssociatedObject(layout, &kPendingGridKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // Wait for the nested collection's first pass before inspecting sibling cells.
    __weak UICollectionView *weakList = list;
    dispatch_async(dispatch_get_main_queue(), ^{
        objc_setAssociatedObject(layout, &kPendingGridKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        UICollectionView *grid = weakList;
        if (grid.collectionViewLayout != layout || !eightShortcuts(grid)) return;
        CGRect band = CGRectNull;
        for (NSInteger i = 0; i < kPosterCount; i++) {
            NSIndexPath *path = [NSIndexPath indexPathForItem:i inSection:0];
            UICollectionViewCell *cell = [grid cellForItemAtIndexPath:path];
            UIView *tile = SGRFindByIdentifier(cell, @"Shortcut.Card.Home", &kShortcutKey);
            if (![tile.accessibilityIdentifier isEqual:@"Shortcut.Card.Home"]) return;
            CGRect rect = [layout layoutAttributesForItemAtIndexPath:path].frame;
            if (rect.size.height < 44 || rect.size.height > 60 || rect.size.width < 120) return;
            band = CGRectUnion(band, rect);
        }
        if (band.size.height < 190 || band.size.height > 280 || band.size.width < 276 ||
            fabs(band.size.width + 2 * band.origin.x - grid.bounds.size.width) > 2) return;
        objc_setAssociatedObject(layout, &kGridKey, [NSValue valueWithCGRect:band], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [layout invalidateLayout];
    });
}

static UICollectionViewLayoutAttributes *shortcutItem(UICollectionViewLayoutAttributes *item, CGRect band, UICollectionView *list) {
    if (!item || CGRectIsNull(band) || item.representedElementCategory != UICollectionElementCategoryCell) return item;
    NSInteger index = item.indexPath.item;
    if (index >= kPosterCount || item.indexPath.section != 0) return item;
    BOOL rtl = list.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    NSInteger column = index % kPosterColumns;
    if (rtl) column = kPosterColumns - 1 - column;
    CGFloat gap = 8, w = (band.size.width - (kPosterColumns - 1) * gap) / kPosterColumns, h = (band.size.height - gap) / 2;
    UICollectionViewLayoutAttributes *copy = [item copy];
    copy.frame = CGRectMake(band.origin.x + column * (w + gap), band.origin.y + (index / kPosterColumns) * (h + gap), w, h);
    return copy;
}

static NSArray *shortcutItems(NSArray *items, CGRect rect, CGRect band, UICollectionView *list) {
    NSMutableArray *result = [NSMutableArray arrayWithCapacity:items.count];
    for (UICollectionViewLayoutAttributes *item in items) {
        UICollectionViewLayoutAttributes *moved = shortcutItem(item, band, list);
        if (CGRectIntersectsRect(rect, moved.frame)) [result addObject:moved];
    }
    return result;
}

static BOOL isHomeCardLabel(UIView *label);

static void themeShelfLabels(UIView *card) {
    if (!SGRThemeStyle || !card.window) return;
    SGRThemePalette *palette = SGRThemeForPage(@"home");
    __block BOOL first = YES;
    SGForEachView(card, ^(UIView *view) {
        if (![view isKindOfClass:UILabel.class] || !isHomeCardLabel(view)) return;
        for (UIView *parent = view.superview; parent && parent != card; parent = parent.superview)
            if ([parent isKindOfClass:UIImageView.class] && ((UIImageView *)parent).image) return;
        SGRThemeStyle(view, first ? palette.primary : palette.secondary, nil);
        first = NO;
    });
}

static void style(UIView *button) {
    NSString *identifier = button.accessibilityIdentifier;
    // Spotify reuses a button across kinds (a tile's became a shelf card on the phone, 2026-10-11): what the other
    // kind put on it comes off first.
    if ([identifier isEqualToString:@"Shortcut.Card.Home"]) {
        SGRHomeContentChanged(button);
        settle(button);
        SGRHomeStyleLargeCard(button);
        CGFloat radius = SGRHomeShortcutGlass() ? SGRHomeTileRadius : SGRRadiusCover;
        if (SGCurrentVisualMode() == SGModePixelCity || SGAeroMode()) radius = 2;
        roundCorners(button, radius);
        if (button.superview.layer.cornerRadius > 0) roundCorners(button.superview, radius);
        if (SGRHomeShowcase()) recognizeGrid(button);
        SGRHomeStyleTile(button);
        return;
    }
    if ([identifier isEqualToString:@"Components.UI.HomeCard"]) {
        SGRHomeContentChanged(button);
        settle(button);
        SGRHomeUnstyleTile(button);
        if (!SGRHomeStyleLargeCard(button)) {
            roundCover(button);
            if (SGRThemeEnabled()) themeShelfLabels(button);
        }
        SGRHomeNoteMovingCard(button, NO);
        return;
    }
    static Class dj;
    if (!dj) dj = NSClassFromString(@"_TtC30Discovery_MediumDensityCardKit9DJMDCView");
    if (dj && [button.superview isKindOfClass:dj]) {
        roundCorners(button, SGRRadiusCard);
        calmDJ(button);
        static dispatch_once_t once;
        dispatch_once(&once, ^{ SGLog(@"redesign home: DJ card at the card radius, its Beta badge gone"); });
    }
}

%hook _TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton
- (void)layoutSubviews {
    %orig;
    CFTimeInterval began = SGRHomeProbeBegin();
    style((UIView *)self);
    SGRHomeProbeEnd(SGRHomeProbeCards, began);
}
- (void)didMoveToWindow {
    %orig;
    UIView *card = (UIView *)self;
    if (card.window && [card.accessibilityIdentifier isEqual:@"Components.UI.HomeCard"]) SGRHomeNoteMovingCard(card, YES);
}
%end

// Spotify gives a reused card or tile its new text, and a feed switched by the filter its new cards, without
// laying the button out again: a label of its own (Encore.Label-internal, the tile title's -internal) given text
// under a card or tile marks the button, so the next layout pass styles it with the text as it is then. Spotify's
// SPTEncoreLabel is KVO-observed, so the Kit's per-instance observers cannot take it (SGRRestyle.h).
static void relayoutButtonAround(UIView *view);

static BOOL isHomeCardLabel(UIView *label) {
    NSString *identifier = label.accessibilityIdentifier;
    return [identifier hasSuffix:@"-internal"] || [identifier hasSuffix:@".playback"];
}

static void retextedUnder(UILabel *label, BOOL ours, NSString *beforeText, NSAttributedString *beforeAttributed) {
    CFTimeInterval began = SGRHomeProbeBegin();
    if (ours) {
        NSString *afterText = label.text;
        NSAttributedString *afterAttributed = label.attributedText;
        BOOL sameText = (beforeText == afterText) || [beforeText isEqualToString:afterText];
        BOOL sameAttributed = (beforeAttributed == afterAttributed) || [beforeAttributed isEqualToAttributedString:afterAttributed];
        if (!sameText || !sameAttributed) relayoutButtonAround(label);
    }
    SGRHomeProbeEnd(SGRHomeProbeLabels, began);
    if (ours) SGRHomeProbeEnd(SGRHomeProbeLabelsMatched, began);
}

static void relayoutButtonAround(UIView *label) {
    static Class backing;
    if (!backing) backing = NSClassFromString(@"_TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton");
    UIView *button = label.superview;
    for (NSUInteger depth = 0; button && depth < 16 && ![button isKindOfClass:backing]; depth++) button = button.superview;
    if (![button isKindOfClass:backing]) return;
    NSString *identifier = button.accessibilityIdentifier;
    if (![identifier isEqualToString:@"Shortcut.Card.Home"] && ![identifier isEqualToString:@"Components.UI.HomeCard"]) return;
    if (SGRThemeEnabled()) themeShelfLabels(button);
    [button setNeedsLayout];
    SGRHomeContentChanged(button);
}

// The hooks the Home look and the shortcuts' glass need (SGRKeyHomeLook, SGRKeyHomeShortcutGlass): none of them install
// while both are off.
%group SGRHomeLook

// A shortcut's looping animation keeps the compositor busy even behind a full-screen player.
// Hold the container, not the animation Spotify replaces as playback changes.
static Class sg_indicator;
static NSHashTable<UIView *> *sg_indicators;
static char kIndicatorWatch, kHeldIndicator;
static void updateIndicator(UIView *view) {
    UIWindow *window = view.window;
    BOOL covered = window && CGRectContainsRect(SGRSettledPlayerRect(window), window.bounds) &&
        [sg_indicators containsObject:view];
    BOOL held = objc_getAssociatedObject(view, &kHeldIndicator) != nil;
    if (covered == held) return;
    if (covered) {
        if (view.layer.speed != 1) return;
        view.layer.speed = 0;
    } else if (view.layer.speed == 0) view.layer.speed = 1;
    objc_setAssociatedObject(view, &kHeldIndicator, covered ? @YES : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

// A whole branch can move between cards (or out of Home) without any of its labels
// changing superview. Propagate membership on those moves, not on every text write.
static char kInHomeCard;
static Class sg_backing;
static void markCardBranch(UIView *view, BOOL inside) {
    if ([view isKindOfClass:sg_backing]) {
        NSString *identifier = view.accessibilityIdentifier;
        inside = [identifier isEqualToString:@"Shortcut.Card.Home"] || [identifier isEqualToString:@"Components.UI.HomeCard"];
    }
    if ((objc_getAssociatedObject(view, &kInHomeCard) != nil) == inside) return;
    objc_setAssociatedObject(view, &kInHomeCard, inside ? @YES : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([view isKindOfClass:sg_indicator]) {
        if (inside) {
            [sg_indicators addObject:view];
            __weak UIView *weak = view;
            SGRObserveVisibilityForKey(view, &kIndicatorWatch, ^{ updateIndicator(weak); });
        } else {
            SGRObserveVisibilityForKey(view, &kIndicatorWatch, nil);
            [sg_indicators removeObject:view];
        }
        updateIndicator(view);
    }
    for (UIView *child in view.subviews) markCardBranch(child, inside);
}

%hook UIView
- (void)didMoveToSuperview {
    %orig;
    markCardBranch(self, objc_getAssociatedObject(self.superview, &kInHomeCard) != nil);
}
%end

%hook _TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton
- (void)setAccessibilityIdentifier:(NSString *)identifier {
    %orig;
    markCardBranch((UIView *)self, NO);
}
%end

// The tile's playing indicator comes and goes with what plays, on its own, without the tile laying out: shown or
// hidden, the tile's pass is asked for again, and HomeTiles.m moves it to the trailing edge or lets the title have
// the room back.
%hook _TtC11Home_ECMKit36ShortcutCardHomePlayingIndicatorView
- (void)setHidden:(BOOL)hidden {
    BOOL was = ((UIView *)self).hidden;
    %orig;
    if (was == hidden) return;
    CFTimeInterval began = SGRHomeProbeBegin();
    relayoutButtonAround((UIView *)self);
    SGRHomeProbeEnd(SGRHomeProbeFrames, began);
}
%end

// A new card's labels get their text before the card is in the window, under no button yet: once Spotify's label
// joins the window under a card or tile, that button is marked, so the pass that styles it sees the labels.
%hook SPTEncoreLabel
- (void)didMoveToWindow {
    %orig;
    UIView *label = (UIView *)self;
    if (!label.window) return;
    CFTimeInterval began = SGRHomeProbeBegin();
    // Spotify's card and tile text (id Encore.Label, Shortcut.Card.Home.Content.title); the rest of its labels pass.
    NSString *identifier = label.accessibilityIdentifier;
    BOOL ours = [identifier isEqualToString:@"Encore.Label"] || [identifier hasSuffix:@".Content.title"];
    if (ours) relayoutButtonAround(label);
    SGRHomeProbeEnd(SGRHomeProbeLabels, began);
    if (ours) SGRHomeProbeEnd(SGRHomeProbeLabelsMatched, began);
}
%end

%hook UILabel
- (void)setText:(NSString *)text {
    BOOL tracked = objc_getAssociatedObject(self, &kInHomeCard) != nil;
    BOOL ours = tracked && isHomeCardLabel((UIView *)self);
    NSString *beforeText = ours ? [self.text copy] : nil;
    NSAttributedString *beforeAttributed = ours ? [self.attributedText copy] : nil;
    %orig;
    if (tracked) retextedUnder(self, ours, beforeText, beforeAttributed);
}
- (void)setAttributedText:(NSAttributedString *)text {
    BOOL tracked = objc_getAssociatedObject(self, &kInHomeCard) != nil;
    BOOL ours = tracked && isHomeCardLabel((UIView *)self);
    NSString *beforeText = ours ? [self.text copy] : nil;
    NSAttributedString *beforeAttributed = ours ? [self.attributedText copy] : nil;
    %orig;
    if (tracked) retextedUnder(self, ours, beforeText, beforeAttributed);
}
%end

%end   // SGRHomeLook

%group SGRShowcaseGrid
%hook UICollectionViewCompositionalLayout
- (NSArray *)layoutAttributesForElementsInRect:(CGRect)rect {
    CGRect band = shortcutBand(self);
    if (CGRectIsNull(band)) return %orig;
    NSArray *items = %orig(CGRectUnion(rect, band));
    return shortcutItems(items, rect, band, self.collectionView);
}
- (UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)path {
    UICollectionViewLayoutAttributes *item = %orig;
    return shortcutItem(item, shortcutBand(self), self.collectionView);
}
%end
%hook UICollectionViewFlowLayout
- (NSArray *)layoutAttributesForElementsInRect:(CGRect)rect {
    CGRect band = shortcutBand(self);
    if (CGRectIsNull(band)) return %orig;
    NSArray *items = %orig(CGRectUnion(rect, band));
    return shortcutItems(items, rect, band, self.collectionView);
}
- (UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)path {
    UICollectionViewLayoutAttributes *item = %orig;
    return shortcutItem(item, shortcutBand(self), self.collectionView);
}
%end
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    SGRequireClasses(@[
        @"_TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton",
        @"_TtC30Discovery_MediumDensityCardKit9DJMDCView",
    ]);
    if (!SGRHomeLook() && !SGRHomeShortcutGlass()) return;
    sg_backing = NSClassFromString(@"_TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton");
    NSString *indicator = @"_TtC11Home_ECMKit36ShortcutCardHomePlayingIndicatorView";
    sg_indicator = NSClassFromString(indicator);
    sg_indicators = [NSHashTable weakObjectsHashTable];
    [NSNotificationCenter.defaultCenter addObserverForName:SGRPlayerVisibilityDidChangeNotification object:nil queue:nil
                                               usingBlock:^(NSNotification *note) {
        for (UIView *view in sg_indicators.allObjects) updateIndicator(view);
    }];
    %init(SGRHomeLook);
    if (SGRHomeShowcase()) %init(SGRShowcaseGrid);
    SGRequireClasses(@[indicator, @"SPTEncoreLabel"]);
}
