// Top picks: cards take 60% of the page, and no more than kWidestCard, so the next one shows at the trailing edge.
//
// A shelf is a Home_CarouselKit.TouchCancellingCollectionView in a cell of the page's list (HomeSections.x), a
// compositional layout of its own with cards under a 40pt heading (9.1.78: cards 149 by 195, a square picture
// over 46pt of text; 9.1.90's Recents: 98 by 144, the picture 94 at 2pt in, over 38pt of text). Its sizes are
// Spotify's, made by the layout's section provider each time the layout is asked for one. So every
// compositional layout's provider is wrapped, and while the large shelf's provider runs, a size kSmallest or
// more wide is made as many times wider as the card needs to reach kCardShare of the page, and taller by what
// the card grows: the card to its new width plus kFooter, the row that holds the cards by the same amount.
// The page's cell is made taller by the same amount.
//
// The shelf drawn large is the first eligible shelf in feed order, or the one Cards from names. A measured
// section takes precedence over its model entry for the lifetime of that snapshot.
// Cells are reused across shelves, so each measuring sets or clears the mark on the layout it holds.
//
// A large card (SGRHomeStyleLargeCard, from HomeCards.x on every layout of the card) keeps Spotify's button, cover
// and touch. Only editorial artwork wide enough for a showcase takes the footer's place.
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRModeFinish.h"
#import "Settings/SGModPage.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Home.h"
#import "HomeSizing.h"
#import "HomeArtwork.h"
#import "HomeCaptions.inc"
#import "Redesigned/Kit/SGRFocus.h"
#import "Redesigned/Theme/SGRTheme.h"

static const CGFloat kCardShare = 0.6, kWidestCard = 320, kFooter = 76, kSmallest = 80, kHeading = 40;
static const CGFloat kFooterGap = 2, kWideAspect = 4.0 / 3.0;
// How far under the page's title the large shelf's cards sit, once its heading has gone.
// The reference's cards start 2pt above the feed's top (110pt on a 393pt phone against the feed's 112).
static const CGFloat kBandAbove = -2;
// The footer's text, in from the card's edges (the reference's first glyph sits 13.7pt in; a glyph's side bearing
// is about 1.5).
static const CGFloat kFooterInset = 12;
static char kLargeKey, kNaturalKey, kWrappedKey, kGrowKey, kMinimumKey, kAskedKey, kListKey, kOffsetKey, kHeldKey, kShowAllKey, kHeadingKey, kServedKey;
static __weak UICollectionView *sg_largeShelf;
static __weak UICollectionView *sg_topList;
static id sg_receipt;
static BOOL sg_active;
static _Thread_local BOOL sg_enlarging;
// The list section the shortcuts grid is in, from its measuring; NSNotFound until one is.
static NSInteger sg_gridSection = NSNotFound;
static _Thread_local CGFloat sg_containerWidth;
// Spotify's card in the running provider: the narrowest size kSmallest or more wide, and how much taller the
// large one is than it. 0 until a card is made.
static _Thread_local CGFloat sg_cardWidth, sg_cardGrow;
static NSInteger sg_topIndex = NSIntegerMax;
static __weak UICollectionViewLayout *sg_topLayout;
static CGFloat sg_topHeight;
// SGRKeyHomeTopPicksHeading, read at launch.
static BOOL sg_showHeading;

// The layout a wrapped provider belongs to, set once the layout is made.
@interface SGRLayoutBox : NSObject
@property (nonatomic, weak) UICollectionViewCompositionalLayout *layout;
@end
@implementation SGRLayoutBox
@end

static CGFloat targetWidth(void) {
    if (SGRFocus()) return SGRHomeCoverWidth(sg_containerWidth, SGRGallery());
    if (SGRHomeShowcase()) return SGRHomeSleeveWidth(sg_containerWidth);
    static const CGFloat kLargeCard = 200;
    if (SGRSidewaysWidth(sg_containerWidth)) return kLargeCard;
    // 60% of an iPad's page held sideways is a card taller than its screen.
    return MIN(round(sg_containerWidth * kCardShare), kWidestCard);
}

// The large shelf's heading goes, and the band it took with it, unless Show Top picks heading keeps both. Its
// section's header is a boundary item (kind UICollectionElementKindSectionHeader, 39pt tall over the cards on
// 9.1.90, extending the section); it is made again not extending the section, so it takes no room and lies over the
// cards' top instead, where it stays in the shelf's visible rect, and so alive with the Show all the header's menu
// offers, transparent and without touches (the shelf's layout pass). The section's top inset goes the same way. What
// they took together is the band the shelf's cell loses (kOffsetKey, read as the cell is measured).
static void headingAside(NSCollectionLayoutSection *made, UICollectionViewLayout *layout) {
    NSMutableArray<NSCollectionLayoutBoundarySupplementaryItem *> *items = [NSMutableArray array];
    CGFloat band = made.contentInsets.top;
    for (NSCollectionLayoutBoundarySupplementaryItem *item in made.boundarySupplementaryItems) {
        if (![item.elementKind isEqualToString:UICollectionElementKindSectionHeader] || !item.extendsBoundary) {
            [items addObject:item];
            continue;
        }
        NSCollectionLayoutBoundarySupplementaryItem *aside = [NSCollectionLayoutBoundarySupplementaryItem boundarySupplementaryItemWithLayoutSize:item.layoutSize
                                                                                                                                      elementKind:item.elementKind
                                                                                                                                        alignment:item.alignment];
        aside.extendsBoundary = NO;
        aside.pinToVisibleBounds = item.pinToVisibleBounds;
        aside.zIndex = item.zIndex;
        [items addObject:aside];
        if (item.layoutSize.heightDimension.isAbsolute || item.layoutSize.heightDimension.isEstimated) band += item.layoutSize.heightDimension.dimension;
    }
    made.boundarySupplementaryItems = items;
    NSDirectionalEdgeInsets insets = made.contentInsets;
    insets.top = 0;
    made.contentInsets = insets;
    if (layout) objc_setAssociatedObject(layout, &kOffsetKey, band > 0 ? @(band) : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static CGFloat resizedHeight(void) {
    return SGRFocus() ? SGRHomeCoverHeight(sg_containerWidth, SGRGallery()) : SGRHomeSleeveHeight(sg_containerWidth);
}

static UICollectionViewCompositionalLayoutSectionProvider wrapped(UICollectionViewCompositionalLayoutSectionProvider provider, SGRLayoutBox *box) {
    return ^NSCollectionLayoutSection *(NSInteger section, id<NSCollectionLayoutEnvironment> environment) {
        UICollectionViewCompositionalLayout *layout = box.layout;
        BOOL was = sg_enlarging;
        CGFloat wasWidth = sg_cardWidth, wasGrow = sg_cardGrow, wasContainer = sg_containerWidth;
        sg_enlarging = layout && objc_getAssociatedObject(layout, &kLargeKey) != nil;
        sg_containerWidth = environment.container.effectiveContentSize.width;
        sg_cardWidth = sg_cardGrow = 0;
        NSCollectionLayoutSection *made = provider(section, environment);
        if (sg_enlarging && made && !sg_showHeading) headingAside(made, layout);
        if (sg_enlarging && sg_cardWidth > 0 && (SGRFocus() || SGRHomeShowcase())) {
            CGFloat height = resizedHeight();
            objc_setAssociatedObject(layout, &kMinimumKey, @(height + (sg_showHeading ? kHeading : 0)), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(layout, &kGrowKey, @(sg_cardGrow), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        } else if (layout && sg_cardGrow > 0) objc_setAssociatedObject(layout, &kGrowKey, @(sg_cardGrow), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        sg_enlarging = was;
        sg_cardWidth = wasWidth;
        sg_cardGrow = wasGrow;
        sg_containerWidth = wasContainer;
        return made;
    };
}

static UICollectionViewCompositionalLayout *boxed(UICollectionViewCompositionalLayout *made, SGRLayoutBox *box) {
    box.layout = made;
    if (made) objc_setAssociatedObject(made, &kWrappedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return made;
}

#pragma mark - the shelf above the grid

// Spotify's feed puts the shortcuts grid first and the shelves after it; the reference puts the large shelf first,
// right under the title, and the grid under it. The list's layout is Spotify's, one cell per section, so its
// attributes are moved as the list asks for them: the shelf's block takes the grid's place and the grid's moves
// down by the shelf's height, the gap between them kept. The sections between (dropped, 0 tall) stay where they
// are. Nothing else about the layout changes: its content size and every other section's place are its own.
static _Thread_local BOOL sg_unmoved;   // reading the layout's own frames, not the moved ones

// The grid's and the shelf's frames as the layout has them, and where the sections before the shelf end (the
// grid's bottom, or a kept shelf's when Cards from names a later one), worked out once per layout pass (the
// cache goes as the layout prepares again); NO while there is no swap to make. The sections and items asked for
// are checked against what the list has now: the feed can have changed under the indexes the measuring left.
static void topLost(UICollectionView *list);
static __weak UICollectionViewLayout *sg_blocksLayout;
static BOOL sg_blocksKnown, sg_blocksSwap;
static CGRect sg_blocksGrid, sg_blocksShelf;
static CGFloat sg_blocksBefore;
// The sections the cached frames belong to: move() reads these, not the globals, which the measuring can change
// between two queries of one pass.
static NSInteger sg_blocksGridSection, sg_blocksShelfSection;

static BOOL blocks(UICollectionViewLayout *layout, CGRect *grid, CGRect *shelf, CGFloat *before) {
    if (!objc_getAssociatedObject(layout, &kListKey) || layout.collectionView != sg_topList) return NO;
    if (sg_blocksKnown && sg_blocksLayout == layout) {
        *grid = sg_blocksGrid;
        *shelf = sg_blocksShelf;
        *before = sg_blocksBefore;
        return sg_blocksSwap;
    }
    sg_blocksLayout = layout;
    sg_blocksKnown = YES;
    sg_blocksSwap = NO;
    NSInteger shelfSection = sg_topIndex == NSIntegerMax ? NSNotFound : sg_topIndex / 10000, shelfItem = sg_topIndex % 10000;
    UICollectionView *list = layout.collectionView;
    NSInteger sections = list.numberOfSections;
    NSInteger anchor = sg_gridSection;
    if ((anchor == NSNotFound || SGHidden(SGRKeyHomeHideShortcuts)) && SGRHomeTopPicksFrom()) {
        for (NSInteger i = 0; i < MIN(sections, shelfSection); i++) {
            if ([list numberOfItemsInSection:i]) { anchor = i; break; }
        }
    }
    sg_blocksGridSection = anchor;
    sg_blocksShelfSection = shelfSection;
    if (anchor == NSNotFound || shelfSection == NSNotFound || anchor >= shelfSection) return NO;
    if (anchor >= sections || [list numberOfItemsInSection:anchor] < 1) {
        sg_gridSection = NSNotFound;
        return NO;
    }
    if (shelfSection >= sections || shelfItem >= [list numberOfItemsInSection:shelfSection]) {
        // The feed changed under the index (a filter, a reload): the shelves on screen are measured again for a new top.
        topLost(list);
        return NO;
    }
    sg_unmoved = YES;
    UICollectionViewLayoutAttributes *a = [layout layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:anchor]];
    UICollectionViewLayoutAttributes *b = [layout layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:shelfItem inSection:shelfSection]];
    CGFloat last = CGRectGetMaxY(a.frame);
    if (a && b) {
        for (UICollectionViewLayoutAttributes *between in [layout layoutAttributesForElementsInRect:CGRectUnion(a.frame, b.frame)]) {
            NSInteger section = between.indexPath.section;
            if (section >= anchor && section < shelfSection) last = MAX(last, CGRectGetMaxY(between.frame));
        }
    }
    sg_unmoved = NO;
    if (!a || !b || last > CGRectGetMinY(b.frame)) return NO;
    *grid = sg_blocksGrid = a.frame;
    *shelf = sg_blocksShelf = b.frame;
    *before = sg_blocksBefore = last;
    sg_blocksSwap = YES;
    return YES;
}

// The shelf's block takes the grid's place, kBandAbove higher (the reference's cards start 2pt above the feed's
// top); the grid and everything between it and the shelf move down by the shelf's block, the gap above the shelf
// (its section inset) kept between the two.
static UICollectionViewLayoutAttributes *placed(UICollectionViewLayoutAttributes *attributes, CGRect grid, CGRect shelf, CGFloat before) {
    NSInteger section = attributes.indexPath.section, gridSection = sg_blocksGridSection, shelfSection = sg_blocksShelfSection;
    CGRect frame = attributes.frame;
    if (section >= gridSection && section < shelfSection) frame.origin.y += CGRectGetMaxY(shelf) - before + kBandAbove;
    else if (section == shelfSection) frame.origin.y += CGRectGetMinY(grid) - CGRectGetMinY(shelf) + kBandAbove;
    else return attributes;
    attributes = [attributes copy];
    attributes.frame = frame;
    return attributes;
}

%hook UICollectionViewCompositionalLayout
- (instancetype)initWithSectionProvider:(UICollectionViewCompositionalLayoutSectionProvider)provider
                          configuration:(UICollectionViewCompositionalLayoutConfiguration *)configuration {
    if (!provider) return %orig;
    SGRLayoutBox *box = [SGRLayoutBox new];
    return boxed(%orig(wrapped(provider, box), configuration), box);
}
- (instancetype)initWithSectionProvider:(UICollectionViewCompositionalLayoutSectionProvider)provider {
    if (!provider) return %orig;
    SGRLayoutBox *box = [SGRLayoutBox new];
    return boxed(%orig(wrapped(provider, box)), box);
}
- (void)prepareLayout {
    %orig;
    if (sg_blocksLayout == (UICollectionViewLayout *)self) sg_blocksKnown = NO;
}

- (NSArray<UICollectionViewLayoutAttributes *> *)layoutAttributesForElementsInRect:(CGRect)rect {
    if (sg_unmoved) return %orig;
    CFTimeInterval began = SGRHomeProbeBegin();
    CGRect grid, shelf;
    CGFloat before;
    BOOL swap = blocks((UICollectionViewLayout *)self, &grid, &shelf, &before);
    if (!swap) {
        SGRHomeProbeEnd(SGRHomeProbeListAttrs, began);
        return %orig;
    }
    // Everything between the two blocks moves within their band, so the band is asked for whole. The moved blocks reach
    // kBandAbove past the layout's own: a rect that touches only that strip (the prefetch rect above the feed's top,
    // as Home is pulled to refresh) gets the shelf too, or the list takes its cell for gone and keeps it hidden.
    CGRect own = CGRectUnion(grid, shelf);
    CGRect band = CGRectUnion(own, CGRectOffset(own, 0, kBandAbove));
    if (!CGRectIntersectsRect(rect, band)) {
        SGRHomeProbeEnd(SGRHomeProbeListAttrs, began);
        return %orig;
    }
    NSMutableArray<UICollectionViewLayoutAttributes *> *moved = [NSMutableArray array];
    CGRect whole = CGRectUnion(rect, band);
    NSArray<UICollectionViewLayoutAttributes *> *all = %orig(whole);
    for (UICollectionViewLayoutAttributes *attributes in all) {
        UICollectionViewLayoutAttributes *item = placed(attributes, grid, shelf, before);
        if (CGRectIntersectsRect(item.frame, rect)) [moved addObject:item];
    }
    SGRHomeProbeEnd(SGRHomeProbeListAttrs, began);
    return moved;
}

- (UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)indexPath {
    UICollectionViewLayoutAttributes *attributes = %orig;
    if (sg_unmoved || !attributes) return attributes;
    CFTimeInterval began = SGRHomeProbeBegin();
    CGRect grid, shelf;
    CGFloat before;
    if (blocks((UICollectionViewLayout *)self, &grid, &shelf, &before)) {
        attributes = placed(attributes, grid, shelf, before);
    }
    SGRHomeProbeEnd(SGRHomeProbeListAttrs, began);
    return attributes;
}
%end

%hook NSCollectionLayoutSize
+ (instancetype)sizeWithWidthDimension:(NSCollectionLayoutDimension *)width heightDimension:(NSCollectionLayoutDimension *)height {
    if (!width.isAbsolute || width.dimension < kSmallest || sg_containerWidth <= 0) return %orig;
    BOOL sized = height.isAbsolute || height.isEstimated;
    BOOL resize = sg_enlarging && (SGRFocus() || SGRHomeShowcase());
    if (resize && !sized) return %orig;
    // The cards come first, then the row that holds them all (1634 by 195 on the phone): the row is as many cards
    // wide, so it widens as much, but grows in height only as much as a card does.
    if (sg_cardWidth == 0 || width.dimension < sg_cardWidth) {
        sg_cardWidth = width.dimension;
        if (resize) sg_cardGrow = resizedHeight() - height.dimension;
        else if (sized) sg_cardGrow = MAX(0, targetWidth() + kFooter - height.dimension);
    }
    if (!sg_enlarging || !sized || (resize ? height.dimension + sg_cardGrow <= 0 : sg_cardGrow <= 0)) return %orig;
    CGFloat scale = targetWidth() / sg_cardWidth;
    NSCollectionLayoutDimension *wider = [NSCollectionLayoutDimension absoluteDimension:round(width.dimension * scale)];
    NSCollectionLayoutDimension *taller = height.isAbsolute || resize ? [NSCollectionLayoutDimension absoluteDimension:height.dimension + sg_cardGrow]
                                                            : [NSCollectionLayoutDimension estimatedDimension:height.dimension + sg_cardGrow];
    return %orig(wider, taller);
}
%end

#pragma mark - the shelf Cards from names, from the feed

// NSNull marks a non-shelf. Measured identities survive preference changes, not list or snapshot changes.
static NSArray *sg_feed;
static NSInteger sg_feedSections = -1;
static NSMutableDictionary<NSNumber *, id> *sg_measured;

// One identity per section of the list from the model, nil when the model can't be read or does not match the
// list's sections (a snapshot the list has not taken yet).
static NSArray *modelIdentities(UICollectionView *list) {
    NSInteger sections = list.numberOfSections;
    CFTimeInterval began = SGRHomeProbeBegin();
    NSArray *model = SGRHomeFeedModel(list);
    NSMutableArray *identities = [NSMutableArray arrayWithCapacity:model.count];
    for (id entry in model) {
        NSArray *heading = [entry isKindOfClass:NSArray.class] && ([entry[0] isEqual:@"shelf"] || [entry[0] isEqual:@"recents"]) ? entry[1] : nil;
        [identities addObject:heading.count == 2 ? SGRHomeShelfIdentityFrom(heading[0], heading[1]) : NSNull.null];
    }
    SGRHomeProbeEnd(SGRHomeProbeFeed, began);
    return model && (NSInteger)model.count == sections ? identities : nil;
}

static NSArray *feed(UICollectionView *list) {
    NSInteger sections = list.numberOfSections;
    if (sg_feed && sg_feedSections == sections) return sg_feed;
    sg_feed = modelIdentities(list);
    sg_feedSections = sections;
    return sg_feed;
}

// The section's identity in the model, nil for none or when the model can't be read.
static NSString *feedIdentity(UICollectionView *list, NSInteger section) {
    NSArray *identities = feed(list);
    id identity = section < (NSInteger)identities.count ? identities[section] : nil;
    return [identity isKindOfClass:NSString.class] ? identity : nil;
}

// A preference refit reaches only visible cells. Resolve the offscreen top before any of them can claim it.
static void topFromFeed(UICollectionView *list) {
    if (sg_topIndex != NSIntegerMax) return;
    NSString *from = SGRHomeTopPicksFrom();
    if (SGRHomeShelfHidden(from)) return;
    NSArray *identities = feed(list);
    for (NSInteger section = 0; section < sg_feedSections; section++) {
        id name = sg_measured[@(section)] ?: identities[section];
        if (![name isKindOfClass:NSString.class] || (from && ![name isEqual:from]) || SGRHomeShelfHidden(name)) continue;
        sg_topIndex = section * 10000;
        break;
    }
    if (sg_topIndex == NSIntegerMax) return;
    sg_blocksKnown = NO;
    // Mid-measure here: the list lays out again once this pass is over, so the swap shows now and not on a scroll.
    __weak UICollectionView *weakList = list;
    dispatch_async(dispatch_get_main_queue(), ^{ [weakList.collectionViewLayout invalidateLayout]; });
}

// The top shelf is no longer one (hidden, not the one Cards from names, or gone with the feed): the page's color goes,
// and every shelf on screen is measured again, so the next one takes the place now rather than on the next scroll.
static void topLost(UICollectionView *list) {
    sg_topIndex = NSIntegerMax;
    sg_topHeight = 0;
    sg_blocksKnown = NO;
    sg_largeShelf = nil;
    SGRHomeTintForList(list).color = nil;
    static Class shelf;
    if (!shelf) shelf = NSClassFromString(@"_TtC16Home_CarouselKit29TouchCancellingCollectionView");
    for (UICollectionViewCell *cell in list.visibleCells) {
        UIView *root = cell.contentView.subviews.firstObject.subviews.firstObject;
        if (shelf && [root isKindOfClass:shelf]) SGRHomeMeasureAgain(root);
    }
}

// A shelf stops being large: its mark goes, and what read the mark as "the top" (the Show all control, the page's
// color) with it. Its cells are made again from Spotify's layout: a cell the new layout puts off screen kept its old
// frame on screen.
static void dropLarge(UICollectionView *shelf, UICollectionView *list) {
    objc_setAssociatedObject(shelf.collectionViewLayout, &kLargeKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (sg_largeShelf == shelf) {
        sg_largeShelf = nil;
        SGRHomeTintForList(list).color = nil;
    }
    [shelf.collectionViewLayout invalidateLayout];
    __weak UICollectionView *weakShelf = shelf;
    dispatch_async(dispatch_get_main_queue(), ^{
        UICollectionView *current = weakShelf;
        if (current && !objc_getAssociatedObject(current.collectionViewLayout, &kLargeKey)) [current reloadData];
    });
}

static void resetSelection(void) {
    UICollectionView *shelf = sg_largeShelf;
    if (shelf) {
        dropLarge(shelf, sg_topList);
        objc_setAssociatedObject(shelf.collectionViewLayout, &kServedKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    sg_topIndex = NSIntegerMax;
    sg_topHeight = 0;
    sg_feedSections = -1;
    sg_feed = nil;
    sg_blocksKnown = NO;
    SGRHomeTintForList(sg_topList).color = nil;
}

BOOL SGRHomeTopPicksActive(void) {
    return sg_active && SGEnabled(SGRKeyHomeTopPicks) && SGEnabled(SGRKeyHomeLook);
}

void SGRHomePinShelf(UICollectionView *list, NSString *identity) {
    if (!SGRHomeCanEditShelves(list) || !SGRHomeTopPicksActive() || SGRHomeShelfHidden(identity)) return;
    SGRHomeSelectShelf(identity);
}

static UIMenu *pinMenu(UICollectionView *list) {
    NSMutableOrderedSet *names = [NSMutableOrderedSet orderedSet];
    NSArray *model = modelIdentities(list);
    for (id name in model) if ([name isKindOfClass:NSString.class]) [names addObject:name];
    if (!model) {
        for (UICollectionViewCell *cell in list.visibleCells) {
            UIView *shelf = cell.contentView.subviews.firstObject.subviews.firstObject;
            NSString *name = SGRHomeShelfList(shelf) == list ? SGRHomeShelfIdentity(shelf) : nil;
            if (name.length) [names addObject:name];
        }
    }
    __weak UICollectionView *weakList = list;
    NSString *current = SGRHomeTopPicksFrom();
    UIAction *automatic = [UIAction actionWithTitle:SGL(@"settings.home.layout.unpin", @"Use Spotify’s order")
        image:[UIImage systemImageNamed:@"pin.slash"] identifier:nil handler:^(UIAction *action) {
            SGRHomePinShelf(weakList, nil);
        }];
    automatic.state = current ? UIMenuElementStateOff : UIMenuElementStateOn;
    NSMutableArray *items = [NSMutableArray arrayWithObject:automatic];
    for (NSString *name in names) {
        if (SGRHomeShelfHidden(name)) continue;
        UIAction *choice = [UIAction actionWithTitle:name image:nil identifier:nil handler:^(UIAction *action) {
            SGRHomePinShelf(weakList, name);
        }];
        choice.state = [name isEqual:current] ? UIMenuElementStateOn : UIMenuElementStateOff;
        [items addObject:choice];
    }
    if (!current && items.count == 1) return nil;
    return [UIMenu menuWithTitle:SGL(@"settings.home.layout.choose_first", @"Choose first shelf")
        image:[UIImage systemImageNamed:@"pin"] identifier:nil options:0 children:items];
}

UIMenu *SGRHomeOptionsMenu(UICollectionView *list) {
    if (!SGRHomeCanEditShelves(list)) return nil;
    NSMutableArray *options = [NSMutableArray array];
    UIMenu *pin = SGRHomeTopPicksActive() ? pinMenu(list) : nil;
    if (pin) [options addObject:pin];
    NSMutableArray *hidden = [NSMutableArray array];
    __weak UICollectionView *weakList = list;
    for (NSString *name in SGRHomeHiddenShelves()) {
        [hidden addObject:[UIAction actionWithTitle:name image:nil identifier:nil handler:^(UIAction *action) {
            if (SGRHomeCanEditShelves(weakList)) SGRHomeSetShelfShown(name, YES);
        }]];
    }
    if (hidden.count) [options addObject:[UIMenu menuWithTitle:SGL(@"settings.home.layout.restore", @"Restore shelf")
        image:[UIImage systemImageNamed:@"eye"] identifier:nil options:0 children:hidden]];
    return options.count ? [UIMenu menuWithTitle:@"" image:nil identifier:nil options:UIMenuOptionsDisplayInline children:options] : nil;
}

CGFloat SGRHomeTopPicksHeight(UICollectionViewLayout *layout, id receipt, NSInteger section) {
    return sg_topLayout == layout && sg_receipt == receipt && sg_topIndex / 10000 == section ? sg_topHeight : 0;
}

static CGFloat resolvedRowEnd(UICollectionViewLayout *layout) {
    UICollectionView *shelf = layout.collectionView;
    if (shelf.numberOfSections != 1) return 0;
    NSInteger count = [shelf numberOfItemsInSection:0];
    if (!count) return 0;
    UICollectionViewLayoutAttributes *first = [layout layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]];
    UICollectionViewLayoutAttributes *last = [layout layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:count - 1 inSection:0]];
    if (!first || !last || fabs(CGRectGetMinY(first.frame) - CGRectGetMinY(last.frame)) > 0.5 ||
        fabs(first.size.height - last.size.height) > 0.5) return 0;
    return MAX(CGRectGetMaxY(first.frame), CGRectGetMaxY(last.frame));
}

%hook _TtC12Element_List18CollectionViewCell
- (UICollectionViewLayoutAttributes *)preferredLayoutAttributesFittingAttributes:(UICollectionViewLayoutAttributes *)attributes {
    static Class shelf;
    if (!shelf) shelf = NSClassFromString(@"_TtC16Home_CarouselKit29TouchCancellingCollectionView");
    UIView *content = ((UICollectionViewCell *)self).contentView.subviews.firstObject;
    // Home's sections only, as HomeSections.x tells them: a shelf on another page is not Home's top.
    if (!SGClassNamed(object_getClass(content), @"Home_EvoPageImpl13HomeStructure")) return %orig;
    UIView *root = content.subviews.firstObject;
    NSInteger index = attributes.indexPath.section * 10000 + attributes.indexPath.item;
    UIView *list = ((UIView *)self).superview;
    while (list && ![list isKindOfClass:UICollectionView.class]) list = list.superview;
    if (!list) return %orig;
    id receipt = SGRHomeFeedReceipt((UICollectionView *)list);
    if (sg_topList != list || receipt != sg_receipt || (sg_feedSections >= 0 && sg_feedSections != ((UICollectionView *)list).numberOfSections)) {
        resetSelection();
        sg_topList = (UICollectionView *)list;
        sg_receipt = receipt;
        sg_measured = [NSMutableDictionary dictionary];
        sg_gridSection = NSNotFound;
    }
    UICollectionViewLayout *listLayout = ((UICollectionView *)list).collectionViewLayout;
    if (listLayout && !objc_getAssociatedObject(listLayout, &kListKey)) objc_setAssociatedObject(listLayout, &kListKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // The heading on screen, read before the measuring sizes the cell; nil while the shelf has none to read, when
    // the model's heading for the section stands in.
    NSString *onScreen = nil;
    // Spotify reuses a shelf's view for another section as the feed scrolls (and for another shelf at the same index
    // when the feed comes again), and its layout, which carries the mark and the sizes read from it, comes along. A
    // view serving a new shelf drops both before Spotify lays it out for this measuring: the other shelf's cards are
    // never drawn large for a pass, and a view back on the top is measured at Spotify's size first, then made large.
    if (shelf && [root isKindOfClass:shelf]) {
        UICollectionViewLayout *layout = ((UICollectionView *)root).collectionViewLayout;
        BOOL marked = objc_getAssociatedObject(layout, &kLargeKey) != nil;
        if (marked && index != sg_topIndex) dropLarge((UICollectionView *)root, (UICollectionView *)list);
        onScreen = SGRHomeShelfIdentity(root);
        // The same name before and after the heading comes in, so the sizes and the mark stay with the shelf.
        NSString *served = onScreen ?: (list ? feedIdentity((UICollectionView *)list, attributes.indexPath.section) : nil) ?: [@(index) stringValue];
        if (![served isEqualToString:objc_getAssociatedObject(layout, &kServedKey)]) {
            objc_setAssociatedObject(layout, &kServedKey, served, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            char *keys[] = {&kNaturalKey, &kGrowKey, &kMinimumKey, &kOffsetKey, &kAskedKey};
            for (size_t i = 0; i < sizeof(keys) / sizeof(keys[0]); i++) objc_setAssociatedObject(layout, keys[i], nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (objc_getAssociatedObject(layout, &kLargeKey)) dropLarge((UICollectionView *)root, (UICollectionView *)list);
        }
    }
    UICollectionViewLayoutAttributes *result = %orig;
    NSNumber *section = @(attributes.indexPath.section);
    if (attributes.indexPath.item == 0) {
        if (onScreen) sg_measured[section] = onScreen;
        else if (root && ![root isKindOfClass:shelf]) sg_measured[section] = NSNull.null;
    }
    topFromFeed((UICollectionView *)list);
    if (!shelf || ![root isKindOfClass:shelf] || result.size.height <= kHeading) {
        // The top's place holds something else now (the feed came again): the next shelf measured takes it.
        if (index == sg_topIndex) {
            sg_measured[section] = NSNull.null;
            topLost((UICollectionView *)list);
        }
        // The shortcuts grid is the one bare list Home has (HomeSections.x); a section of anything else in its place
        // (no shortcuts) leaves the order alone.
        BOOL grid = [root isKindOfClass:UICollectionView.class] && !(shelf && [root isKindOfClass:shelf]) && !root.accessibilityIdentifier.length
                    && result.size.height > 0;
        if (grid) sg_gridSection = attributes.indexPath.section;
        else if (attributes.indexPath.section == sg_gridSection) sg_gridSection = NSNotFound;
        sg_blocksKnown = NO;
        return result;
    }
    UICollectionViewLayout *layout = ((UICollectionView *)root).collectionViewLayout;
    // The shelf drawn large: the one Cards from names, else the one nearest the top; never one switched off.
    NSString *identity = onScreen ?: feedIdentity((UICollectionView *)list, attributes.indexPath.section), *from = SGRHomeTopPicksFrom();
    BOOL candidate = !SGRHomeShelfHidden(identity) && (!from || [identity isEqualToString:from]);
    if (candidate && index < sg_topIndex) {
        UICollectionView *previous = sg_largeShelf;
        if (previous && previous != root) {
            dropLarge(previous, (UICollectionView *)list);
            SGRHomeMeasureAgain(previous);
        }
        sg_topIndex = index;
        sg_blocksKnown = NO;
    }
    else if (!candidate && index == sg_topIndex) topLost((UICollectionView *)list);
    BOOL large = index == sg_topIndex, was = objc_getAssociatedObject(layout, &kLargeKey) != nil;
    if (large) sg_largeShelf = (UICollectionView *)root;
    // The shelf's height as Spotify sizes it, from a measuring before it was large.
    if (!was) objc_setAssociatedObject(layout, &kNaturalKey, @(result.size.height), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (was && !large) dropLarge((UICollectionView *)root, (UICollectionView *)list);
    if (large && !was) {
        objc_setAssociatedObject(layout, &kLargeKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [layout invalidateLayout];
        // Laid out large now, so the band its heading took (kOffsetKey) and the cards' height are known to the size
        // below on this pass, not on a later one, which would set the cell to a wrong height in between.
        [root layoutIfNeeded];
        static dispatch_once_t once;
        dispatch_once(&once, ^{
            SGLog(@"redesign home: top picks at %ld, its layout %@ (%@)", (long)index, NSStringFromClass(layout.class),
                  objc_getAssociatedObject(layout, &kWrappedKey) ? @"sized by a provider" : @"not made by a provider: left as it is");
        });
    }
    NSNumber *natural = objc_getAssociatedObject(layout, &kNaturalKey);
    // Spotify's height for the shelf: its first measuring can be an estimate (244 for 235), so a lower one replaces
    // it. Measured with its cards drawn large it comes out taller, and is not taken: grown again, it would grow on
    // every pass.
    CGFloat minimum = [objc_getAssociatedObject(layout, &kMinimumKey) doubleValue];
    if (!minimum && large && natural && result.size.height < natural.doubleValue) {
        natural = @(result.size.height);
        objc_setAssociatedObject(layout, &kNaturalKey, natural, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSNumber *grow = objc_getAssociatedObject(layout, &kGrowKey);
    // The band the heading and the section's top inset took, which the large shelf no longer has (headingAside): its
    // cell is that much shorter.
    CGFloat offset = large ? [objc_getAssociatedObject(layout, &kOffsetKey) doubleValue] : 0;
    // Never shorter than what the shelf lays out: Spotify's height can be taken before its tallest card sized
    // itself (a title on 4 lines), and the shelf then scrolls inside its cell. The shelf's height comes from its
    // cards, not from the cell, so taking it does not feed back.
    if (natural && large && grow) result.size = CGSizeMake(result.size.width,
        SGRHomeShelfHeight(natural.doubleValue + grow.doubleValue - offset, layout.collectionViewContentSize.height,
            minimum, minimum ? resolvedRowEnd(layout) : 0));
    else if (natural && was) result.size = CGSizeMake(result.size.width, natural.doubleValue);
    // The feed's fitting hook can run inside %orig, before the cards have grown.
    if (large) {
        sg_topLayout = listLayout;
        sg_topHeight = result.size.height;
    }
    return result;
}
%end

%hook _TtC16Home_CarouselKit29TouchCancellingCollectionView
// The large shelf's cards sized themselves after its cell was measured and no longer fit: measure the cell again.
- (void)setContentSize:(CGSize)size {
    %orig;
    UICollectionView *shelf = (UICollectionView *)self;
    UICollectionViewLayout *layout = shelf.collectionViewLayout;
    if (!objc_getAssociatedObject(layout, &kLargeKey) || size.height <= shelf.bounds.size.height + 0.5) return;
    NSNumber *asked = objc_getAssociatedObject(layout, &kAskedKey);
    if (asked && asked.doubleValue == size.height) return;
    objc_setAssociatedObject(layout, &kAskedKey, @(size.height), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SGRHomeMeasureAgain(shelf);
}

// VoiceOver reads a list's cells in their index order, which the swap no longer draws: while the swap is in
// effect, the page's list reads the cells on screen in the order they are on screen (the list's own answer is its
// cells on screen too; reaching the rest is UIScrollView's accessibilityScroll:, which this leaves alone).
- (NSArray *)accessibilityElements {
    UICollectionView *list = (UICollectionView *)self;
    CGRect grid, shelf;
    CGFloat before;
    if (!blocks(list.collectionViewLayout, &grid, &shelf, &before)) return %orig;
    NSArray<UICollectionViewCell *> *cells = [list.visibleCells sortedArrayUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        return a.frame.origin.y < b.frame.origin.y ? NSOrderedAscending : a.frame.origin.y > b.frame.origin.y ? NSOrderedDescending : NSOrderedSame;
    }];
    NSMutableArray *elements = [NSMutableArray array];
    for (UICollectionViewCell *cell in cells) {
        if (!cell.accessibilityElementsHidden && cell.bounds.size.height > 0) [elements addObject:cell];
    }
    return elements;
}
%end

// Installed only while the heading is hidden.
%group SGRTopPicksHeadingAside
%hook _TtC16Home_CarouselKit29TouchCancellingCollectionView
// The large shelf's heading lies over its cards' top (headingAside), transparent and without touches; a shelf no
// longer large gets it back. Set here, on the shelf's own pass, since the heading's button lays out before the
// shelf is marked and not after.
- (void)layoutSubviews {
    %orig;
    CFTimeInterval began = SGRHomeProbeBegin();
    UICollectionView *shelf = (UICollectionView *)self;
    BOOL large = objc_getAssociatedObject(shelf.collectionViewLayout, &kLargeKey) != nil;
    BOOL held = objc_getAssociatedObject(shelf, &kHeldKey) != nil;
    // Every shelf and the page's list are this class: only the large one, or one that was, has work here.
    if (large || held) {
        UIView *heading = SGRFindByIdentifier(shelf, @"Components.UI.SectionHeadingHome", &kHeadingKey);
        BOOL aside = objc_getAssociatedObject(heading, &SGRHomeHeadingAsideKey) != nil;
        if (heading && (aside != large || (large && heading.alpha != 0))) {
            objc_setAssociatedObject(heading, &SGRHomeHeadingAsideKey, large ? @YES : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            heading.alpha = large ? 0 : 1;
            heading.userInteractionEnabled = !large;
            heading.accessibilityElementsHidden = large;
            [NSNotificationCenter.defaultCenter postNotificationName:SGRHomeHeadingVisibilityChanged object:heading];
        }
        if (held != large) objc_setAssociatedObject(shelf, &kHeldKey, large ? @YES : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    SGRHomeProbeEnd(SGRHomeProbeShelfLayout, began);
}
%end
%end

UIControl *SGRHomeTopPicksShowAll(NSString **title) {
    UICollectionView *shelf = sg_largeShelf;
    // A heading kept on screen offers its own.
    if (sg_showHeading || !shelf.window) return nil;
    UIView *showAll = SGRFindByIdentifier(shelf, @"Components.UI.NavigationButtonHome", &kShowAllKey);
    __block UIControl *control = [showAll isKindOfClass:UIControl.class] ? (UIControl *)showAll : nil;
    if (!control) control = (UIControl *)SGFirstView(showAll, ^BOOL(UIView *v) {
        return [v isKindOfClass:UIControl.class];
    });
    if (!control || showAll.bounds.size.width < 1 || !SGShownUnder(showAll, shelf)) return nil;
    if (title) *title = SGRHomeShelfTitle(shelf);
    return control;
}

#pragma mark - the large card

static char kPartsKey, kCoverKey;
CGFloat SGRHomeCardRadius = 16;

@interface SGRHomeCardSample : NSObject
@property (nonatomic, strong) UIImage *image;
@property (nonatomic, strong) UIColor *color;
@property (nonatomic, strong) SGRHomePageTint *page;
@end
@implementation SGRHomeCardSample
@end

@interface SGRLargeCardParts : NSObject
@property (nonatomic, strong) UIView *surface;
@property (nonatomic, strong) UIImageView *cover;   // the Kit's, edge to edge at the card's top
@property (nonatomic, weak) UIImageView *source;
@property (nonatomic, strong) UILabel *eyebrow, *title, *detail;
@property (nonatomic, strong) CAGradientLayer *shade, *cap;
@property (nonatomic, strong) CALayer *record, *back, *middle;
@property (nonatomic, strong) SGRHomeCardSample *sample;
@property (nonatomic) BOOL editorial, themed;
@property (nonatomic, copy) NSArray<UILabel *> *theirs;   // Spotify's labels made transparent, to bring back
@end
@implementation SGRLargeCardParts
@end

UIImageView *SGRHomeLargeCardCover(UIView *card) {
    return ((SGRLargeCardParts *)objc_getAssociatedObject(card, &kPartsKey)).cover;
}

static UILabel *footerLabel(UIFont *font, UIColor *color) {
    UILabel *label = [UILabel new];
    label.font = font;
    label.textColor = color;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    label.userInteractionEnabled = NO;
    label.accessibilityElementsHidden = YES;   // the button reads the whole card out already
    return label;
}

// Spotify's labels with text, top to bottom: its first line, then its second (the kind over the name on a
// "More like" card, the name over "Album • Artist" in Recents), then the sponsored line when there is one.
static NSArray<UILabel *> *spotifyLabels(UIView *card, SGRLargeCardParts *parts) {
    NSMutableArray<UILabel *> *labels = [NSMutableArray array];
    SGForEachView(card, ^(UIView *v) {
        if (![v isKindOfClass:UILabel.class] || v == parts.eyebrow || v == parts.title || v == parts.detail) return;
        if (((UILabel *)v).text.length && SGShownUnder(v, card)) [labels addObject:(UILabel *)v];
    });
    return [labels sortedArrayUsingComparator:^NSComparisonResult(UILabel *a, UILabel *b) {
        CGFloat ya = [a convertRect:a.bounds toView:card].origin.y, yb = [b convertRect:b.bounds toView:card].origin.y;
        return ya < yb ? NSOrderedAscending : ya > yb ? NSOrderedDescending : NSOrderedSame;
    }];
}

static void restore(UIView *card, SGRLargeCardParts *parts) {
    UIView *holder = SGRFindByIdentifier(card, @"Encore.ImageView", &kCoverKey);
    if (holder.alpha == 0) holder.alpha = 1;
    card.layer.cornerRadius = 0;
    card.layer.masksToBounds = NO;
    [parts.cover removeFromSuperview];
    [parts.back removeFromSuperlayer];
    [parts.middle removeFromSuperlayer];
    [parts.surface removeFromSuperview];
    [parts.eyebrow removeFromSuperview];
    [parts.title removeFromSuperview];
    [parts.detail removeFromSuperview];
    for (UILabel *label in parts.theirs) label.alpha = 1;
    objc_setAssociatedObject(card, &kPartsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void setColor(SGRLargeCardParts *parts, UIColor *color, BOOL animated) {
    color = color ?: SGRStockElevated(UIColor.blackColor);
    if ([parts.surface.backgroundColor isEqual:color]) return;
    if (!animated || !parts.surface.window) {
        parts.surface.backgroundColor = color;
        return;
    }
    SGRAnimate(SGRMotionFade, ^{ parts.surface.backgroundColor = color; }, nil);
}

static SGRHomePageTint *pageForFirstCard(UIView *card) {
    UIView *cell = card;
    while (cell && ![cell isKindOfClass:UICollectionViewCell.class]) cell = cell.superview;
    UICollectionView *shelf = sg_largeShelf;
    if (!cell || !shelf || ![cell isDescendantOfView:shelf]) return nil;
    NSIndexPath *path = [shelf indexPathForCell:(UICollectionViewCell *)cell];
    if (!path || path.item != 0) return nil;
    UIView *list = shelf.superview;
    while (list && ![list isKindOfClass:UICollectionView.class]) list = list.superview;
    return SGRHomeTintForList((UICollectionView *)list);
}

static void tintCard(UIView *card, UIImageView *cover) {
    SGRLargeCardParts *parts = objc_getAssociatedObject(card, &kPartsKey);
    UIImage *image = cover.image;
    if (!parts) return;
    SGRHomePageTint *page = pageForFirstCard(card);
    if (!image || !SGEnabled(SGRKeyHomeTopPicksColour)) {
        parts.sample = nil;
        setColor(parts, nil, NO);
        page.color = nil;
        return;
    }
    SGRHomeCardSample *sample = parts.sample;
    if (sample.image == image) {
        // A cell can be styled before it has an index path. Once bound, the sample never follows a filter change.
        if (!sample.page) sample.page = page;
        if (page == sample.page) page.color = sample.color;
        return;
    }
    sample = [SGRHomeCardSample new];
    sample.image = image;
    sample.page = page;
    parts.sample = sample;
    page.color = nil;
    setColor(parts, nil, NO);
    __weak UIView *weakCard = card;
    // Top picks is the Home look's, whose cards take the strong tint.
    SGRHomeTintForCover(image, YES, ^(UIColor *color) {
        UIView *strongCard = weakCard;
        // A card reused for another cover in the meantime has asked for that one.
        SGRLargeCardParts *now = objc_getAssociatedObject(strongCard, &kPartsKey);
        if (now.sample != sample || now.source.image != image || ![now.source isDescendantOfView:strongCard]) return;
        sample.color = color;
        setColor(now, color, YES);
        if (sample.page && sample.page == pageForFirstCard(strongCard)) sample.page.color = color;
    });
}

static CAGradientLayer *textShade(UIImageView *cover, BOOL upper) {
    CAGradientLayer *shade = [CAGradientLayer layer];
    UIColor *black = UIColor.blackColor;
    shade.colors = @[(id)[black colorWithAlphaComponent:0].CGColor,
                     (id)[black colorWithAlphaComponent:0.72].CGColor,
                     (id)[black colorWithAlphaComponent:0.87].CGColor];
    if (upper) {
        shade.startPoint = CGPointMake(0.5, 1);
        shade.endPoint = CGPointMake(0.5, 0);
    }
    [cover.layer addSublayer:shade];
    return shade;
}

void SGRHomeResetLargeCard(UIView *card) {
    SGRLargeCardParts *parts = objc_getAssociatedObject(card, &kPartsKey);
    if (!parts.themed) return;
    parts.themed = NO;
    parts.title.textColor = UIColor.whiteColor;
    parts.eyebrow.textColor = parts.detail.textColor = SGRStockSecondary();
    setColor(parts, parts.sample.color, NO);
}

static void layoutSleeve(UIView *card, SGRLargeCardParts *parts) {
    CGFloat width = card.bounds.size.width, height = card.bounds.size.height;
    CGFloat side = MIN(round(height * 0.7), round(width * 0.43));
    BOOL rtl = card.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    CGFloat inset = round(width * 0.12);
    CGRect cover = CGRectMake(rtl ? inset : width - inset - side, round((height - side) / 2), side, side);
    parts.cover.frame = cover;
    if (!parts.record) {
        CAGradientLayer *record = [CAGradientLayer layer];
        record.colors = @[(id)UIColor.blackColor.CGColor, (id)UIColor.darkGrayColor.CGColor,
            (id)UIColor.blackColor.CGColor, (id)UIColor.darkGrayColor.CGColor, (id)UIColor.blackColor.CGColor];
        record.startPoint = CGPointMake(0, 0);
        record.endPoint = CGPointMake(1, 1);
        [parts.surface.layer addSublayer:record];
        parts.record = record;
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    parts.record.frame = CGRectOffset(cover, (rtl ? -1 : 1) * round(inset * 0.68), 0);
    parts.record.cornerRadius = side / 2;
    [CATransaction commit];
    CGFloat textWidth = MAX(0, width - side - inset - 2 * kFooterInset);
    CGFloat x = rtl ? width - kFooterInset - textWidth : kFooterInset;
    CGFloat eyebrow = ceil(parts.eyebrow.font.lineHeight);
    CGFloat title = ceil(parts.title.font.lineHeight);
    CGFloat detail = parts.detail.text.length ? ceil(parts.detail.font.lineHeight) : 0;
    CGFloat y = round((height - eyebrow - title - detail) / 2);
    parts.eyebrow.frame = CGRectMake(x, y - kFooterGap, textWidth, eyebrow);
    parts.title.frame = CGRectMake(x, y + eyebrow, textWidth, title);
    parts.detail.frame = CGRectMake(x, y + eyebrow + title + kFooterGap, textWidth, detail);
}

static void layoutCard(UIView *card, SGRLargeCardParts *parts) {
    CGFloat side = CGRectGetWidth(card.bounds), height = CGRectGetHeight(card.bounds);
    BOOL stack = SGRFocus() && !SGRGallery(), poster = SGRHomeShowcase();
    UIImage *image = SGRFocus() || poster ? SGRHomeSquareCover(parts.source) : parts.source.image;
    UIView *holder = parts.source.superview;
    if (holder.alpha != (image ? 0 : 1)) holder.alpha = image ? 0 : 1;
    if (parts.cover.image != image) parts.cover.image = image;
    BOOL showcase = !SGRFocus() && !poster && parts.editorial && image.CGImage && !image.isSymbolImage &&
        image.size.width >= kWideAspect * image.size.height && image.size.height * image.scale >= height;
    if (SGRThemeStyle) {
        parts.themed = YES;
        SGRThemePalette *palette = SGRThemeForPage(@"home");
        SGRThemeStyle(parts.surface, nil, palette.card);
        SGRThemeStyle(parts.title, showcase ? UIColor.whiteColor : palette.primary, nil);
        SGRThemeStyle(parts.eyebrow, showcase ? UIColor.whiteColor : palette.secondary, nil);
        SGRThemeStyle(parts.detail, showcase ? UIColor.whiteColor : palette.secondary, nil);
    } else if (parts.themed) SGRHomeResetLargeCard(card);
    if (poster) {
        layoutSleeve(card, parts);
        tintCard(card, parts.source);
        return;
    }
    if (stack) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        parts.back.frame = CGRectMake(12, 0, MAX(0, side - 24), 20);
        parts.middle.frame = CGRectMake(6, 4, MAX(0, side - 12), 20);
        [CATransaction commit];
    }
    parts.cover.frame = CGRectMake(0, stack ? 8 : 0, side, showcase ? height : side);
    SGRModeFinishCover(parts.cover);
    CGFloat inset = stack ? 0 : kFooterInset;
    CGFloat width = MAX(0, side - 2 * inset);
    CGFloat eyebrow = parts.eyebrow.text.length ? ceil(parts.eyebrow.font.lineHeight) : 0;
    CGFloat title = ceil(parts.title.font.lineHeight);
    CGFloat detail = parts.detail.text.length ? ceil(parts.detail.font.lineHeight) : 0;
    CGFloat copy = title + (detail ? detail + kFooterGap : 0);
    CGFloat above = eyebrow ? eyebrow + kFooterGap : 0;
    CGFloat y = showcase ? height - kFooterInset - copy : floor((height + side - copy - above) / 2) + above;
    parts.eyebrow.frame = CGRectMake(kFooterInset, showcase ? kFooterInset : y - above, width, eyebrow);
    if (stack) y = side + MIN(14, MAX(8, height - side - copy));
    parts.title.frame = CGRectMake(inset, y, width, title);
    parts.detail.frame = CGRectMake(inset, y + title + kFooterGap, width, detail);
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (showcase) {
        if (!parts.shade) parts.shade = textShade(parts.cover, NO);
        CGFloat depth = copy + kFooterInset;
        parts.shade.frame = CGRectMake(0, height - 2 * depth, side, 2 * depth);
        if (eyebrow) {
            if (!parts.cap) parts.cap = textShade(parts.cover, YES);
            parts.cap.frame = CGRectMake(0, 0, side, 2 * (kFooterInset + eyebrow));
        }
    }
    parts.shade.hidden = !showcase;
    parts.cap.hidden = !showcase || !eyebrow;
    [CATransaction commit];
    tintCard(card, parts.source);
}

static BOOL descriptionLabel(UILabel *label, UIView *card) {
    for (UIView *view = label; view && view != card; view = view.superview) {
        NSString *role = [view.accessibilityIdentifier componentsSeparatedByString:@"."].lastObject.lowercaseString;
        if ([role hasSuffix:@"-internal"]) role = [role substringToIndex:role.length - @"-internal".length];
        if ([role isEqual:@"description"] || [role isEqual:@"descriptionlabel"]) return YES;
    }
    return NO;
}

static BOOL styleLargeCard(UIView *card);
BOOL SGRHomeStyleLargeCard(UIView *card) {
    CFTimeInterval began = SGRHomeProbeBegin();
    BOOL styled = styleLargeCard(card);
    SGRHomeProbeEnd(SGRHomeProbeLargeCard, began);
    return styled;
}
static BOOL styleLargeCard(UIView *card) {
    SGRLargeCardParts *parts = objc_getAssociatedObject(card, &kPartsKey);
    UIView *holder = SGRFindByIdentifier(card, @"Encore.ImageView", &kCoverKey);
    UIImageView *cover = nil;
    for (UIView *sub in holder.subviews) {
        if ([sub isKindOfClass:UIImageView.class]) cover = (UIImageView *)sub;
    }
    BOOL stack = SGRFocus();
    if (![card.accessibilityIdentifier isEqual:@"Components.UI.HomeCard"] || !SGRHomeInTopPicks(card) ||
        (!stack && !SGRHomeShowcase() && card.bounds.size.height < card.bounds.size.width + kFooter)) {
        if (parts) restore(card, parts);
        return NO;
    }
    if (!parts) {
        parts = [SGRLargeCardParts new];
        parts.surface = [UIView new];
        parts.surface.userInteractionEnabled = NO;
        parts.surface.backgroundColor = SGRStockElevated(UIColor.blackColor);
        parts.eyebrow = footerLabel(SGCategoryCappedFont(UIFontTextStyleCaption2, UIFontWeightSemibold, UIContentSizeCategoryLarge), SGRStockSecondary());
        parts.title = footerLabel(SGCategoryCappedFont(UIFontTextStyleBody, UIFontWeightBold, UIContentSizeCategoryLarge), UIColor.whiteColor);
        parts.detail = footerLabel(SGCategoryCappedFont(UIFontTextStyleFootnote, UIFontWeightRegular, UIContentSizeCategoryLarge), SGRStockSecondary());
        if (stack && !SGRGallery()) {
            parts.surface.hidden = YES;
            parts.title.font = SGCategoryCappedFont(UIFontTextStyleSubheadline, UIFontWeightSemibold, UIContentSizeCategoryLarge);
            parts.back = [CALayer layer];
            parts.middle = [CALayer layer];
            parts.back.backgroundColor = [UIColor colorWithWhite:0.21 alpha:1].CGColor;
            parts.middle.backgroundColor = [UIColor colorWithWhite:0.32 alpha:1].CGColor;
            parts.back.cornerRadius = parts.middle.cornerRadius = 7;
        } else if (SGRHomeShowcase()) {
            parts.title.font = SGCategoryCappedFont(UIFontTextStyleTitle2, UIFontWeightBold, UIContentSizeCategoryLarge);
            parts.detail.textColor = parts.eyebrow.textColor = UIColor.whiteColor;
        }
        // The cover drawn by the Kit, edge to edge at the card's top: Spotify keeps its own 2pt in on every side (9.1.90),
        // and a transform scaling its holder out to the edges was reset by the stack's later pass. Spotify's image view
        // goes transparent and keeps everything else (the button's touches, its accessibility label, the image the tint
        // and this view read).
        parts.cover = [UIImageView new];
        parts.cover.contentMode = UIViewContentModeScaleAspectFill;
        // Spotify's card covers come with rounded corners in the bitmap (about 3pt of 237, transparent); the outer
        // 1.5% of each side is left out so the cover's bottom meets the footer square.
        parts.cover.layer.contentsRect = CGRectInset(CGRectMake(0, 0, 1, 1), 0.015, 0.015);
        parts.cover.clipsToBounds = YES;
        parts.cover.userInteractionEnabled = NO;
        parts.cover.accessibilityElementsHidden = YES;
        objc_setAssociatedObject(card, &kPartsKey, parts, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        static dispatch_once_t once;
        dispatch_once(&once, ^{ SGLog(@"redesign home: top picks card %@ styled", NSStringFromCGRect(card.bounds)); });
    }
    // On every pass: the block is replaced, so a cover taken into another card tells the card it is in now, and a
    // card given a new image view is followed from this pass on.
    __weak UIView *weakCard = card;
    parts.source = cover;
    SGRObserveImage(cover, ^(UIImageView *view) {
        UIView *strongCard = weakCard;
        SGRLargeCardParts *now = objc_getAssociatedObject(strongCard, &kPartsKey);
        if (now.source == view && [view isDescendantOfView:strongCard]) layoutCard(strongCard, now);
    });
    CALayer *layer = card.layer;
    CGFloat radius = stack && !SGRGallery() ? 0 : SGRHomeCardRadius;
    if (layer.cornerRadius != radius) layer.cornerRadius = radius;
    if (layer.cornerCurve != kCACornerCurveContinuous) layer.cornerCurve = kCACornerCurveContinuous;
    if (!layer.masksToBounds) layer.masksToBounds = YES;
    // The card's own corners round the cover's top; its bottom meets the footer square.
    CGFloat coverRadius = stack && !SGRGallery() ? 8 : SGRHomeShowcase() ? 9 : 0;
    if (parts.cover.layer.cornerRadius != coverRadius) parts.cover.layer.cornerRadius = coverRadius;

    if (parts.surface.superview != card) [card insertSubview:parts.surface atIndex:0];
    if (!CGRectEqualToRect(parts.surface.frame, card.bounds)) parts.surface.frame = card.bounds;
    // Above the surface and under Spotify's views, which draw nothing over it but keep their place for touches.
    if (parts.cover.superview != card) [card insertSubview:parts.cover aboveSubview:parts.surface];
    if (parts.back && parts.back.superlayer != card.layer) {
        [card.layer insertSublayer:parts.back below:parts.cover.layer];
        [card.layer insertSublayer:parts.middle below:parts.cover.layer];
    }

    NSArray<UILabel *> *theirs = spotifyLabels(card, parts);
    for (UILabel *label in theirs) {
        if (label.alpha != 0) label.alpha = 0;
    }
    if (![parts.theirs isEqualToArray:theirs]) {
        for (UILabel *label in parts.theirs) {
            if (![theirs containsObject:label]) label.alpha = 1;
        }
        parts.theirs = theirs;
    }
    NSMutableArray<UILabel *> *lines = [NSMutableArray array];
    for (UILabel *label in theirs) {
        if (![label.accessibilityIdentifier containsString:@"SponsoredLabel"] &&
            [label.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length) [lines addObject:label];
    }
    UILabel *second = lines.count > 1 ? lines[1] : nil;
    BOOL three = lines.count == 3;
    parts.editorial = (three || lines.count == 2) && descriptionLabel(lines.lastObject, card);
    BOOL kindFirst = !parts.editorial && second && ![second.text containsString:@" • "] &&
        (three || lines.firstObject.font.pointSize < second.font.pointSize);
    parts.eyebrow.text = parts.editorial && three ? lines.firstObject.text : nil;
    if (stack || SGRHomeShowcase()) {
        NSString *title = lines.firstObject.text, *detail = second.text;
        NSString *kind = SGRHomeSleeveCaption(&title, &detail, SGRHomeShowcase() || SGRGallery());
        parts.eyebrow.text = SGRHomeShowcase() ? kind ?: SGL(@"settings.home.top_picks.title", @"Top picks") : nil;
        parts.title.text = title;
        parts.detail.text = detail ?: (three ? lines.lastObject.text : kind);
    } else if (kindFirst) {
        parts.title.text = second.text;
        parts.detail.text = three ? [NSString stringWithFormat:@"%@ • %@", lines.firstObject.text, lines.lastObject.text] : lines.firstObject.text;
    } else {
        parts.title.text = parts.eyebrow.text.length ? second.text : lines.firstObject.text;
        parts.detail.text = parts.editorial ? lines.lastObject.text : second.text;
    }
    if (parts.eyebrow.superview != card) [card addSubview:parts.eyebrow];
    if (parts.title.superview != card) [card addSubview:parts.title];
    if (parts.detail.superview != card) [card addSubview:parts.detail];
    layoutCard(card, parts);
    return YES;
}

BOOL SGRHomeInTopPicks(UIView *view) {
    static Class shelf;
    if (!shelf) shelf = NSClassFromString(@"_TtC16Home_CarouselKit29TouchCancellingCollectionView");
    for (UIView *v = view; v; v = v.superview) {
        if (shelf && [v isKindOfClass:shelf]) return objc_getAssociatedObject(((UICollectionView *)v).collectionViewLayout, &kLargeKey) != nil;
    }
    return NO;
}

SGModRow *SGRHomeTopPicksRow(void) {
    return SGWithSymbol(SGSwitchRow(SGL(@"settings.home.top_picks.title", @"Top picks"), SGL(@"settings.home.top_picks.subtitle", @"Home's first shelf above the shortcuts, as large cards in their covers' colors"), SGRKeyHomeTopPicks), @"rectangle.stack");
}

%ctor {
    if (!SGRedesignedUI() || !SGRHomeLook() || !SGEnabled(SGRKeyHomeTopPicks)) return;
    sg_showHeading = SGFlag(SGRKeyHomeTopPicksHeading, SGRFocus());
    sg_active = YES;
    [NSNotificationCenter.defaultCenter addObserverForName:SGRHomeShelvesChanged object:nil queue:nil usingBlock:^(NSNotification *note) {
        resetSelection();
    }];
    %init;
    if (!sg_showHeading) %init(SGRTopPicksHeadingAside);
}
