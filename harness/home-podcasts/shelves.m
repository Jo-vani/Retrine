// The real Home section hooks over a self-sizing Spotify-shaped feed.
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Home.h"
#import "harness-fail.h"

BOOL SGRedesignedUI(void) { return YES; }
BOOL SGRedesignAvailable(void) { return NO; }
SGPaneKind SGGlassPaneKind(void) { return SGPaneLegacy; }
void SGRedesignForceFlags(NSString *owner, NSDictionary *flags) {}
CFTimeInterval SGRHomeProbeBegin(void) { return 0; }
void SGRHomeProbeEnd(SGRHomeProbe probe, CFTimeInterval began) {}
void SGRRollingDigitsMovedToWindow(UIView *view) {}
void SGRRollingDigitsTextChanged(UIView *view) {}
BOOL SGRRollingDigitsWatched(UIView *view) { return NO; }
UIColor *SGRAccentColor(void) { return UIColor.whiteColor; }
UIFont *SGMonospacedDigitsFont(UIFont *font) { return font; }
// The Friday ring's reading of a page (HomeHeader.x), which these sections do not need.
void SGRHomeContentChanged(UIView *view) {}
CGFloat SGRHomeTopPicksHeight(UICollectionViewLayout *layout, id receipt, NSInteger section) { return 0; }
BOOL SGRHomeTopPicksActive(void) { return NO; }
BOOL SGRHomeInTopPicks(UIView *view) { return NO; }
UIFont *SGCategoryCappedFont(UIFontTextStyle style, UIFontWeight weight, UIContentSizeCategory largest) {
    return [UIFont systemFontOfSize:17 weight:weight];
}
UIImageView *SGRHomeFridayBannerImage(UIView *root) { return nil; }

@interface _TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton : UIButton
@end
@implementation _TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton
@end
@interface ShelfNoIntrinsicContentSizeButton : UIView
@end
@implementation ShelfNoIntrinsicContentSizeButton
@end
static NSUInteger fittings, provisions;
static NSUInteger requestedRefits;
static __weak CADisplayLink *observedWake;
static BOOL wakeInvalidated;
static IMP originalInvalidate;
static void observeInvalidate(id link, SEL selector) {
    ((void (*)(id, SEL))originalInvalidate)(link, selector);
    if (link == observedWake) wakeInvalidated = YES;
}
static BOOL storing, holdUpdates;
// UIKit also invalidates for its own self-sizing. Only the calls issued by the tweak run in this executable.
static BOOL fixtureImage(void *caller) {
    Dl_info origin, fixture;
    HARNESS_CHECK(dladdr(caller, &origin) && dladdr((void *)fixtureImage, &fixture));
    return origin.dli_fbase == fixture.dli_fbase;
}
@interface ShelfLayout : UICollectionViewCompositionalLayout @end
@implementation ShelfLayout
- (void)invalidateLayout {
    if (fixtureImage(__builtin_return_address(0))) HARNESS_CHECK(!storing && !holdUpdates);
    [super invalidateLayout];
}
- (void)invalidateLayoutWithContext:(UICollectionViewLayoutInvalidationContext *)context {
    if (fixtureImage(__builtin_return_address(0))) {
        HARNESS_CHECK(!storing && !holdUpdates);
        if (context.invalidatedItemIndexPaths.count) requestedRefits++;
    }
    [super invalidateLayoutWithContext:context];
}
@end
@interface _TtC16Home_CarouselKit29TouchCancellingCollectionView : UICollectionView
@end
@implementation _TtC16Home_CarouselKit29TouchCancellingCollectionView
@end
@interface _TtC12Element_List18CollectionViewCell : UICollectionViewCell
@property UILabel *heading;
@property CGFloat changedHeight;
@end
@implementation _TtC12Element_List18CollectionViewCell
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    UIView *element = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 400, 200)];
    [self.contentView addSubview:element];
    UICollectionView *shelf = [[_TtC16Home_CarouselKit29TouchCancellingCollectionView alloc]
        initWithFrame:element.bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
    [element addSubview:shelf];
    UIView *heading = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 400, 30)];
    heading.accessibilityIdentifier = @"Components.UI.SectionHeadingHome";
    [shelf addSubview:heading];
    UIView *button = [[ShelfNoIntrinsicContentSizeButton alloc] initWithFrame:heading.bounds];
    [heading addSubview:button];
    UILabel *title = [[UILabel alloc] initWithFrame:button.bounds];
    title.accessibilityIdentifier = @"Encore.Label-internal";
    title.text = @"Hidden shelf";
    [button addSubview:title];
    self.heading = title;
    return self;
}
- (UICollectionViewLayoutAttributes *)preferredLayoutAttributesFittingAttributes:(UICollectionViewLayoutAttributes *)attributes {
    fittings++;
    UICollectionViewLayoutAttributes *result = [attributes copy];
    result.size = CGSizeMake(attributes.size.width, self.changedHeight ?: 200);
    return result;
}
@end

@interface ShelfSourceWithoutTransaction : NSObject <UICollectionViewDataSource>
@property (nonatomic, weak) UICollectionView *list;
@property (nonatomic, copy) NSArray<NSString *> *titles;
@end
@implementation ShelfSourceWithoutTransaction
- (UICollectionView *)_collectionView { return _list; }
- (void)_storeState:(NSArray *)titles { self.titles = titles; }
- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)list { return _titles.count; }
- (NSInteger)collectionView:(UICollectionView *)list numberOfItemsInSection:(NSInteger)section { return 1; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)list cellForItemAtIndexPath:(NSIndexPath *)path {
    _TtC12Element_List18CollectionViewCell *cell = (id)[list dequeueReusableCellWithReuseIdentifier:@"shelf" forIndexPath:path];
    cell.heading.text = _titles[path.section];
    return cell;
}
@end

static Class fixtureClass(NSString *name) {
    if ([name isEqual:@"__UIDiffableDataSource"] && [NSProcessInfo.processInfo.environment[@"SG_SHELF_CASE"] isEqual:@"no-transaction"])
        return ShelfSourceWithoutTransaction.class;
    return NSClassFromString(name);
}

#define NSClassFromString(name) fixtureClass(name)
#include "HomeSections.gen.m"
#undef NSClassFromString

@interface Fixture_Home_HeadingElementKit : UIView @end
@implementation Fixture_Home_HeadingElementKit @end
@interface Fixture_MediumDensityCard : UIView @end
@implementation Fixture_MediumDensityCard @end
@interface _TtGC13Element_UIKit15LazyElementViewVV22Discovery_DJElementKit12DJMDCElement5Props_ : UIView @end
@implementation _TtGC13Element_UIKit15LazyElementViewVV22Discovery_DJElementKit12DJMDCElement5Props_ @end
@interface _TtC30Discovery_MediumDensityCardKit9DJMDCView : UIView @end
@implementation _TtC30Discovery_MediumDensityCardKit9DJMDCView @end
@interface _TtC16Home_EvoPageImpl33EvoLoadableResourceViewController : UIViewController <UICollectionViewDelegate> @end
@implementation _TtC16Home_EvoPageImpl33EvoLoadableResourceViewController @end
@interface _TtC16Home_EvoPageImpl39HomeIAEvoLoadableResourceViewController : UIViewController <UICollectionViewDelegate> @end
@implementation _TtC16Home_EvoPageImpl39HomeIAEvoLoadableResourceViewController @end

static void djReuse(void) {
    UICollectionViewCell *cell = [[_TtC12Element_List18CollectionViewCell alloc] initWithFrame:CGRectMake(0,0,400,200)];
    UICollectionView *list = [[UICollectionView alloc] initWithFrame:cell.frame collectionViewLayout:[UICollectionViewFlowLayout new]];
    _TtC16Home_EvoPageImpl33EvoLoadableResourceViewController *page = [NSClassFromString(@"_TtC16Home_EvoPageImpl33EvoLoadableResourceViewController") new];
    page.view = list;
    list.delegate = page;
    [list addSubview:cell];
    UIView *element = cell.contentView.subviews.firstObject;
    [element.subviews.firstObject removeFromSuperview];
    UIView *heading = [Fixture_Home_HeadingElementKit new], *preview = [Fixture_MediumDensityCard new], *dj = [_TtC30Discovery_MediumDensityCardKit9DJMDCView new];
    UIView *lazy = [_TtGC13Element_UIKit15LazyElementViewVV22Discovery_DJElementKit12DJMDCElement5Props_ new];
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[heading,lazy]];
    [element addSubview:stack];
    UICollectionViewLayoutAttributes *attr = [UICollectionViewLayoutAttributes layoutAttributesForCellWithIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]];
    attr.size = cell.bounds.size;
    HARNESS_CHECK([cell preferredLayoutAttributesFittingAttributes:attr].size.height == 200);
    [lazy addSubview:dj];
    HARNESS_CHECK([cell preferredLayoutAttributesFittingAttributes:attr].size.height == 200 && !heading.alpha && !heading.userInteractionEnabled);
    [cell prepareForReuse];
    [dj removeFromSuperview];
    [lazy removeFromSuperview];
    [stack addArrangedSubview:preview];
    HARNESS_CHECK(heading.alpha == 1 && heading.userInteractionEnabled && stack.arrangedSubviews.firstObject == heading);
    HARNESS_CHECK([cell preferredLayoutAttributesFittingAttributes:attr].size.height == 0);
    HARNESS_CHECK(page.view == list);
}

typedef UICollectionViewCell *(^ShelfProvider)(UICollectionView *, NSIndexPath *, id);
@interface ShelfSwiftSource : NSObject
- (instancetype)initWithList:(UICollectionView *)list provider:(ShelfProvider)provider;
- (void)apply:(id)generation completion:(dispatch_block_t)completion;
@property (readonly) NSInteger numberOfItems;
@end

@interface ShelfFeedFixture : NSObject
+ (NSObject *)renderer;
+ (BOOL)rejectsScalarRenderer;
+ (id)generation:(NSInteger)phase;
+ (void)publish:(id)generation renderer:(NSObject *)renderer;
@end

@interface NSObject (ShelfSnapshotBoundary)
- (id)impl;
- (id)snapshot;
- (id)state;
- (id)generationID;
- (id)dataSourceSnapshot;
- (id)currentTransaction;
- (id)finalSnapshot;
- (void)applyDifferencesFromSnapshot:(id)snapshot animatingDifferences:(BOOL)animated completion:(void (^)(void))completion;
- (void)_storeState:(id)state;
@end

@interface ShelvesList : UICollectionView
@end
@implementation ShelvesList
- (BOOL)hasUncommittedUpdates { return holdUpdates || super.hasUncommittedUpdates; }
- (UICollectionViewLayout *)collectionViewLayout {
    HARNESS_CHECK(NSThread.isMainThread);
    return [super collectionViewLayout];
}
@end

static void (^afterCommit)(void);
static id lastStore;
static void (*storeState)(id, SEL, id);
static void observeStoreState(id self, SEL command, id state) {
    storing = YES;
    storeState(self, command, state);
    lastStore = state;
    storing = NO;
    if (!NSThread.isMainThread) return;
    NSLog(@"[harness] committed generation %@ input %@", [state generationID],
        [[(NSObject *)[[[self currentTransaction] finalSnapshot] impl] state] generationID]);
    if (afterCommit) {
        HARNESS_CHECK(NSThread.isMainThread);
        void (^publish)(void) = afterCommit;
        afterCommit = nil;
        publish();
    }
}

@interface Home_EvoPageImplShelvesController : _TtC16Home_EvoPageImpl33EvoLoadableResourceViewController <UICollectionViewDataSource>
@property UICollectionView *list;
@property UICollectionViewDiffableDataSource *source;
@property ShelfSwiftSource *swiftSource;
@property ShelfSourceWithoutTransaction *bareSource;
@property NSObject *collectionViewRenderer;
@property dispatch_queue_t applyQueue;
@property NSUInteger phase;
@property NSObject *renderer;
@property id generation;
@property BOOL unavailableCase;
@end
static void waitUntil(BOOL (^condition)(void), NSString *event);
static void finishShelves(void) {
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRHomeShelfHideKey(@"Hidden shelf")];
    puts("PASS Home shelves");
    exit(0);
}
@implementation Home_EvoPageImplShelvesController
@synthesize collectionViewRenderer = collectionViewRenderer;
- (void)viewDidLoad {
    [super viewDidLoad];
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:SGRHomeShelfHideKey(@"Hidden shelf")];
    SGPrefsChanged();
    __weak typeof(self) weakSelf = self;
    UICollectionViewCompositionalLayout *layout = [[ShelfLayout alloc]
        initWithSectionProvider:^NSCollectionLayoutSection *(NSInteger section, id<NSCollectionLayoutEnvironment> environment) {
            NSCollectionLayoutSize *size = [NSCollectionLayoutSize
                sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1]
                heightDimension:[NSCollectionLayoutDimension estimatedDimension:weakSelf.phase == 2 ? 500 : 200]];
            NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:size];
            NSCollectionLayoutSection *made = [NSCollectionLayoutSection sectionWithGroup:
                [NSCollectionLayoutGroup verticalGroupWithLayoutSize:size subitems:@[item]]];
            made.contentInsets = NSDirectionalEdgeInsetsMake(24, 0, 0, 0);
            return made;
        }];
    HARNESS_CHECK([ShelfFeedFixture rejectsScalarRenderer]);
    self.renderer = [ShelfFeedFixture renderer];
    self.collectionViewRenderer = self.renderer;
    self.unavailableCase = [NSProcessInfo.processInfo.environment[@"SG_SHELF_CASE"] isEqualToString:@"unavailable"];
    self.applyQueue = dispatch_queue_create("home-shelves-snapshots", DISPATCH_QUEUE_SERIAL);
    self.list = [[ShelvesList alloc] initWithFrame:CGRectMake(0, 0, 400, 800) collectionViewLayout:layout];
    self.list.traitOverrides.displayScale = 3;
    self.list.delegate = (id<UICollectionViewDelegate>)self;
    [self.list registerClass:_TtC12Element_List18CollectionViewCell.class forCellWithReuseIdentifier:@"shelf"];
    [self.list registerClass:_TtC12Element_List18CollectionViewCell.class forCellWithReuseIdentifier:@"shortcuts"];
    if ([NSProcessInfo.processInfo.environment[@"SG_SHELF_CASE"] isEqual:@"no-transaction"]) {
        self.bareSource = [ShelfSourceWithoutTransaction new];
        self.bareSource.list = self.list;
        self.list.dataSource = self.bareSource;
        [self.bareSource _storeState:@[@"Visible shelf", @"Visible shelf"]];
        [self.view addSubview:self.list];
        return;
    }
    ShelfProvider provider = ^UICollectionViewCell *(UICollectionView *list, NSIndexPath *path, id identifier) {
        typeof(self) self = weakSelf;
        provisions++;
        // Disabled previews must never ask DataElement for its unready data.
        HARNESS_CHECK(self.phase != 1 && self.phase != 4);
        if (self.phase == 2 && path.section == 0) {
            UICollectionViewCell *grid = [list dequeueReusableCellWithReuseIdentifier:@"shortcuts" forIndexPath:path];
            UIView *element = grid.contentView.subviews.firstObject;
            [element.subviews.firstObject removeFromSuperview];
            UICollectionView *shortcuts = [[UICollectionView alloc] initWithFrame:element.bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
            shortcuts.backgroundColor = UIColor.blackColor;
            [element addSubview:shortcuts];
            return grid;
        }
        _TtC12Element_List18CollectionViewCell *cell = [list dequeueReusableCellWithReuseIdentifier:@"shelf" forIndexPath:path];
        cell.heading.text = self.unavailableCase || self.phase == 3 || (self.phase == 2 && [identifier integerValue] % 2)
            ? @"Visible shelf" : @"Hidden shelf";
        return cell;
    };
    if ([NSProcessInfo.processInfo.environment[@"SG_SHELF_CASE"] isEqual:@"trailing"])
        self.swiftSource = [[ShelfSwiftSource alloc] initWithList:self.list provider:provider];
    else self.source = [[UICollectionViewDiffableDataSource alloc] initWithCollectionView:self.list cellProvider:provider];
    [self.view addSubview:self.list];
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (self.bareSource) {
        CFRunLoopPerformBlock(CFRunLoopGetMain(), kCFRunLoopCommonModes, ^{ [self checkMissingTransaction]; });
        return;
    }
    if ([NSProcessInfo.processInfo.environment[@"SG_SHELF_CASE"] hasPrefix:@"store-"]) self.phase = 3;
    [self applyPhase];
}
- (NSInteger)collectionView:(UICollectionView *)list numberOfItemsInSection:(NSInteger)section { return 1; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)list cellForItemAtIndexPath:(NSIndexPath *)path {
    _TtC12Element_List18CollectionViewCell *cell = (id)[list dequeueReusableCellWithReuseIdentifier:@"bare" forIndexPath:path];
    cell.heading.text = nil;
    return cell;
}
- (void)checkUntrackedList {
    NSCollectionLayoutSize *size = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1]
        heightDimension:[NSCollectionLayoutDimension estimatedDimension:200]];
    NSCollectionLayoutGroup *group = [NSCollectionLayoutGroup verticalGroupWithLayoutSize:size subitems:@[[NSCollectionLayoutItem itemWithLayoutSize:size]]];
    ShelfLayout *layout = [[ShelfLayout alloc] initWithSection:[NSCollectionLayoutSection sectionWithGroup:group]];
    UICollectionView *list = [[ShelvesList alloc] initWithFrame:CGRectMake(0, 0, 400, 400) collectionViewLayout:layout];
    list.traitOverrides.displayScale = 3;
    _TtC16Home_EvoPageImpl39HomeIAEvoLoadableResourceViewController *page = [_TtC16Home_EvoPageImpl39HomeIAEvoLoadableResourceViewController new];
    list.delegate = page;
    list.dataSource = self;
    [list registerClass:_TtC12Element_List18CollectionViewCell.class forCellWithReuseIdentifier:@"bare"];
    [self.view addSubview:list];
    [list layoutIfNeeded];
    _TtC12Element_List18CollectionViewCell *cell = (id)list.visibleCells.firstObject;
    NSIndexPath *path = [list indexPathForCell:cell];
    HARNESS_CHECK(path && !SGRHomeFeedReceipt(list) && !list.hasUncommittedUpdates);
    HARNESS_CHECK([layout layoutAttributesForItemAtIndexPath:path].size.height == 200 && !cell.contentView.hidden);
    UIView *heading = cell.heading.superview.superview;
    [cell.heading.superview removeFromSuperview];
    UIButton *button = [[_TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton alloc] initWithFrame:heading.bounds];
    [heading addSubview:button];
    [button addSubview:cell.heading];
    cell.heading.text = @"Hidden shelf";
    holdUpdates = YES;
    [button setNeedsLayout];
    [button layoutIfNeeded];
    waitUntil(^BOOL{ return listState(list, YES).link != nil; }, @"late heading held during untracked update");
    holdUpdates = NO;
    waitUntil(^BOOL{
        [list layoutIfNeeded];
        UICollectionViewLayoutAttributes *attrs = [layout layoutAttributesForItemAtIndexPath:path];
        return attrs && attrs.size.height == 0 && ![list.indexPathsForVisibleItems containsObject:path];
    }, @"late hidden shelf to collapse without a store receipt");
    HARNESS_CHECK(list.delegate == page && !SGRHomeFeedReceipt(list));
    [list removeFromSuperview];
    CFRunLoopPerformBlock(CFRunLoopGetMain(), kCFRunLoopCommonModes, ^{ [self checkStoreBoundary:YES]; });
}
static void waitUntil(BOOL (^condition)(void), NSString *event) {
    CFTimeInterval end = CACurrentMediaTime() + 5;
    while (!condition()) {
        if (CACurrentMediaTime() >= end) HARNESS_FAIL(@"timed out waiting for %@", event);
        [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
    }
}
- (void)storeOffMain:(id)source state:(id)state {
    dispatch_semaphore_t returned = dispatch_semaphore_create(0);
    dispatch_async(self.applyQueue, ^{
        [source _storeState:state];
        dispatch_semaphore_signal(returned);
    });
    HARNESS_CHECK(dispatch_semaphore_wait(returned, dispatch_time(DISPATCH_TIME_NOW, 5*NSEC_PER_SEC)) == 0);
}
- (void)checkStoreBoundary:(BOOL)race {
    if (!race) { [self checkReplacement]; return; }
    NSIndexPath *path = [NSIndexPath indexPathForItem:0 inSection:0];
    UICollectionView *list = self.list;
    id source = [self.source impl], state = lastStore;
    _TtC12Element_List18CollectionViewCell *cell = (id)[list cellForItemAtIndexPath:path];
    HARNESS_CHECK(state && cell);
    [self storeOffMain:source state:state];
    UICollectionViewLayoutAttributes *a = [list.collectionViewLayout layoutAttributesForItemAtIndexPath:path];
    cell.heading.text = @"Hidden shelf";
    HARNESS_CHECK([cell preferredLayoutAttributesFittingAttributes:a].size.height == 0);
    waitUntil(^BOOL{ return [list.collectionViewLayout layoutAttributesForItemAtIndexPath:path].size.height == 0; }, @"cell-discovered drop");
    cell.heading.text = @"Visible shelf";
    [self storeOffMain:source state:state];
    HARNESS_CHECK([cell preferredLayoutAttributesFittingAttributes:a].size.height == 200);
    waitUntil(^BOOL{ return [list.collectionViewLayout layoutAttributesForItemAtIndexPath:path].size.height == 200; }, @"replacement epoch geometry");
    NSLog(@"[harness] PASS off-main receipt race and same-identifier replacement");
    finishShelves();
}
- (void)checkMissingTransaction {
    HARNESS_CHECK(!class_getInstanceMethod(self.bareSource.class, @selector(currentTransaction)));
    UICollectionView *list = self.list;
    NSIndexPath *first = [NSIndexPath indexPathForItem:0 inSection:0], *next = [NSIndexPath indexPathForItem:0 inSection:1];
    [list layoutIfNeeded];
    _TtC12Element_List18CollectionViewCell *cell = (id)[list cellForItemAtIndexPath:first];
    HARNESS_CHECK(cell && [list.collectionViewLayout layoutAttributesForItemAtIndexPath:first].size.height == 200);
    [self.bareSource _storeState:@[@"Hidden shelf", @"Visible shelf"]];
    cell.heading.text = @"Hidden shelf";
    HARNESS_CHECK([cell preferredLayoutAttributesFittingAttributes:[list.collectionViewLayout layoutAttributesForItemAtIndexPath:first]].size.height == 0);
    waitUntil(^BOOL{
        return [list.collectionViewLayout layoutAttributesForItemAtIndexPath:first].size.height == 0 &&
            [list.collectionViewLayout layoutAttributesForItemAtIndexPath:next].frame.origin.y == 24;
    }, @"the missing-selector source to collapse its whole section");
    [self checkDrainAt:next acrossStore:NO];
}
- (void)checkDrainAt:(NSIndexPath *)path acrossStore:(BOOL)store {
    UICollectionView *list = self.list;
    _TtC12Element_List18CollectionViewCell *cell = (id)[list cellForItemAtIndexPath:path];
    HARNESS_CHECK(cell && [list.collectionViewLayout layoutAttributesForItemAtIndexPath:path].size.height == 200);
    holdUpdates = YES;
    NSUInteger before = requestedRefits;
    SGRHomeMeasureAgain(cell);
    if (store) {
        [[self.source impl] _storeState:lastStore];
        HARNESS_CHECK([list cellForItemAtIndexPath:path] == cell);
    }
    waitUntil(^BOOL{ return stateForList(list).link != nil; }, @"armed drain");
    observedWake = stateForList(list).link;
    Method invalidate = class_getInstanceMethod(object_getClass(observedWake), @selector(invalidate));
    originalInvalidate = method_setImplementation(invalidate, (IMP)observeInvalidate);
    HARNESS_CHECK(requestedRefits == before && [list.collectionViewLayout layoutAttributesForItemAtIndexPath:path].size.height == 200);
    cell.changedHeight = 137;
    holdUpdates = NO;
    waitUntil(^BOOL{
        return requestedRefits > before && wakeInvalidated && [list.collectionViewLayout layoutAttributesForItemAtIndexPath:path].size.height == 137;
    }, @"unprompted refit and display-link invalidation");
    method_setImplementation(invalidate, originalInvalidate);
    HARNESS_CHECK(!stateForList(list).link);
    NSLog(@"[harness] PASS autonomous heading refit after the held update");
    finishShelves();
}
- (void)checkReplacement {
    UICollectionView *list = self.list;
    UICollectionViewLayout *layout = list.collectionViewLayout;
    UICollectionViewDiffableDataSource *old = self.source;
    id source = old.impl;
    SGRHomeStoreReceipt *a1 = beginStore(source);
    NSIndexPath *first = [NSIndexPath indexPathForItem:0 inSection:0];
    NSIndexPath *friday = [NSIndexPath indexPathForItem:0 inSection:1];
    void (^apply)(NSInteger) = ^(NSInteger phase) {
        id generation = [ShelfFeedFixture generation:phase];
        [ShelfFeedFixture publish:generation renderer:self.renderer];
        __block BOOL complete = NO;
        [self.source applySnapshot:[generation snapshot] animatingDifferences:NO completion:^{ complete = YES; }];
        waitUntil(^BOOL{ return complete; }, @"new diffable epoch");
        [list layoutIfNeeded];
    };
    apply(5);
    __block BOOL returned = NO;
    dispatch_async(self.applyQueue, ^{
        finishStore(source, a1);
        dispatch_async(dispatch_get_main_queue(), ^{ returned = YES; });
    });
    waitUntil(^BOOL{ return returned; }, @"delayed A1 reconciliation");
    NSIndexPath *banner = nil;
    HARNESS_CHECK(SGRHomeArtworkSlots(list, &banner, NULL, NULL) && [banner isEqual:friday]);
    HARNESS_CHECK([layout layoutAttributesForItemAtIndexPath:first].size.height == 0);
    _TtC12Element_List18CollectionViewCell *outgoing = (id)[list cellForItemAtIndexPath:friday];
    HARNESS_CHECK(outgoing && [[list indexPathForCell:outgoing] isEqual:friday]);
    UICollectionViewLayoutAttributes *previous = [UICollectionViewLayoutAttributes layoutAttributesForCellWithIndexPath:first];
    previous.size = CGSizeMake(list.bounds.size.width, 200);
    NSUInteger before = requestedRefits;
    holdUpdates = YES;
    HARNESS_CHECK([outgoing preferredLayoutAttributesFittingAttributes:previous].size.height == 200);
    outgoing.changedHeight = 151;
    holdUpdates = NO;
    waitUntil(^BOOL{
        return requestedRefits > before && [layout layoutAttributesForItemAtIndexPath:friday].size.height == 151;
    }, @"the outgoing cell to refit at its live index path after the reorder");
    id oldState = lastStore;
    list.dataSource = nil;
    self.source = [[UICollectionViewDiffableDataSource alloc] initWithCollectionView:list cellProvider:^UICollectionViewCell *(UICollectionView *cv, NSIndexPath *p, id item) {
        _TtC12Element_List18CollectionViewCell *cell = (id)[cv dequeueReusableCellWithReuseIdentifier:@"shelf" forIndexPath:p];
        cell.heading.text = @"Visible shelf";
        return cell;
    }];
    apply(3);
    id epoch = SGRHomeArtworkSlots(list, &banner, NULL, NULL);
    HARNESS_CHECK(epoch && [banner isEqual:friday] && list.collectionViewLayout == layout);
    [self storeOffMain:source state:oldState];
    dispatch_async(dispatch_get_main_queue(), ^{
        NSIndexPath *live = nil;
        HARNESS_CHECK(SGRHomeArtworkSlots(list, &live, NULL, NULL) == epoch && [live isEqual:friday]);
        HARNESS_CHECK([layout layoutAttributesForItemAtIndexPath:first].size.height == 200);
        NSLog(@"[harness] PASS delayed A1 and displaced source A leave live geometry and banner alone");
        finishShelves();
    });
}
- (void)applyPhase {
    self.generation = [ShelfFeedFixture generation:self.unavailableCase ? 0 : self.phase];
    if (self.unavailableCase) {
        [ShelfFeedFixture publish:self.generation renderer:self.renderer];
        self.collectionViewRenderer = self.phase == 0 ? nil : self.renderer;
        if (self.phase == 0) {
            afterCommit = ^{ self.collectionViewRenderer = self.renderer; };
        }
    } else if (self.phase == 2) {
        // The model trails the commit: at commit neither current nor previous is this generation.
        // Publishing later must not make an older generation's classifications hide the new cells.
        afterCommit = ^{ [ShelfFeedFixture publish:self.generation renderer:self.renderer]; };
    } else {
        [ShelfFeedFixture publish:self.generation renderer:self.renderer];
        if (self.phase == 1 && ![NSProcessInfo.processInfo.environment[@"SG_SHELF_CASE"] isEqualToString:@"trailing"]) {
            // The next model leads the pending UIKit commit, retaining the committed model as previous.
            [ShelfFeedFixture publish:[ShelfFeedFixture generation:3] renderer:self.renderer];
        }
    }
    NSDiffableDataSourceSnapshot *snapshot = [self.generation snapshot];
    NSLog(@"[harness] submitting phase %lu generation %@ snapshot %p", (unsigned long)self.phase,
        [[(NSObject *)[snapshot impl] state] generationID], [[(NSObject *)[snapshot impl] state] dataSourceSnapshot]);
    dispatch_block_t completion = ^{
        HARNESS_CHECK(NSThread.isMainThread);
        // Deferred refits can need a display tick and main-queue work after this completion returns.
        if (self.phase == 2 || self.phase == 4)
            CFRunLoopPerformBlock(CFRunLoopGetMain(), kCFRunLoopCommonModes, ^{ [self settle:0]; });
        else [self settle:24];
    };
    if (self.swiftSource) {
        [self.swiftSource apply:self.generation completion:completion];
        return;
    }
    id sourceImpl = [self.source impl];
    id snapshotImpl = [snapshot impl];
    dispatch_async(self.applyQueue, ^{
        // Exercise the entry the tweak hooks directly: callers are allowed to submit off-main.
        [sourceImpl applyDifferencesFromSnapshot:snapshotImpl animatingDifferences:
            [NSProcessInfo.processInfo.environment[@"SG_SHELF_ANIMATED"] boolValue] completion:completion];
    });
}
- (void)settle:(NSUInteger)passes {
    [self.list layoutIfNeeded];
    if (passes) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self settle:passes - 1]; });
        return;
    }
    if (self.phase == 4) {
        waitUntil(^BOOL{
            [self.list layoutIfNeeded];
            return !self.list.visibleCells.count && self.list.collectionViewLayout.collectionViewContentSize.height == 0;
        }, @"outgoing visible cells to leave the collapsed feed");
    } else if (self.phase == 2) {
        // Odd identifiers occupy even sections after reversal. Six visible shelves
        // include 24 points of spacing each; hidden shelves must cost nothing even offscreen.
        waitUntil(^BOOL{
            [self.list layoutIfNeeded];
            for (NSInteger section = 0; section < 12; section++) {
                NSIndexPath *path = [NSIndexPath indexPathForItem:0 inSection:section];
                UICollectionViewLayoutAttributes *attributes = [self.list.collectionViewLayout layoutAttributesForItemAtIndexPath:path];
                if (!attributes || attributes.frame.size.height != (section % 2 ? 0 : 200)) return NO;
            }
            return YES;
        }, @"the reordered feed to collapse offscreen hidden shelves");
    }
    HARNESS_CHECK(self.list.numberOfSections == 12);
    NSIndexPath *banner = nil, *shelf = nil, *inner = nil;
    SGRHomeArtworkSlots(self.list, &banner, &shelf, &inner);
    HARNESS_CHECK(!shelf && !inner);
    HARNESS_CHECK([banner isEqual:[NSIndexPath indexPathForItem:0 inSection:1]] == (self.phase == 3));
    NSInteger itemsPerSection = self.phase == 4 ? 2 : 1;
    HARNESS_CHECK((self.swiftSource ? self.swiftSource.numberOfItems : self.source.snapshot.numberOfItems) == 12 * itemsPerSection);
    for (NSInteger section = 0; section < 12; section++) {
        HARNESS_CHECK([self.list numberOfItemsInSection:section] == itemsPerSection);
        for (NSInteger item = 0; item < itemsPerSection; item++) {
            NSIndexPath *path = [NSIndexPath indexPathForItem:item inSection:section];
            UICollectionViewLayoutAttributes *attributes = [self.list.collectionViewLayout layoutAttributesForItemAtIndexPath:path];
            HARNESS_CHECK(attributes != nil);
            if ((!self.unavailableCase && (self.phase <= 1 || self.phase == 4)) || (self.unavailableCase && self.phase == 1))
                HARNESS_CHECK(CGRectGetHeight(attributes.frame) == 0);
        }
    }
    if (self.unavailableCase) {
        HARNESS_CHECK(self.list.collectionViewLayout.collectionViewContentSize.height == (self.phase == 0 ? 2688 : 0));
        if (self.phase == 0) {
            NSLog(@"[harness] PASS unavailable model is not retried during repeated layouts");
            self.phase++;
            [self applyPhase];
            return;
        }
        NSLog(@"[harness] PASS next snapshot retries previously unavailable extraction");
        finishShelves();
    }
    if (self.phase == 2) {
        BOOL lookOff = [NSProcessInfo.processInfo.environment[@"SG_SHELF_CASE"] isEqual:@"look-off"];
        if (lookOff) HARNESS_CHECK(!SGRHomeLook());
        NSIndexPath *grid = [NSIndexPath indexPathForItem:0 inSection:0];
        NSIndexPath *firstShelf = [NSIndexPath indexPathForItem:0 inSection:2];
        UICollectionViewLayout *layout = self.list.collectionViewLayout;
        for (NSNumber *offset in @[@0, @224, @448, @544, @300, @224, @0]) {
            self.list.contentOffset = CGPointMake(0, offset.doubleValue);
            [self.list layoutIfNeeded];
            if (offset.integerValue == 544) {
                HARNESS_CHECK(![self.list.indexPathsForVisibleItems containsObject:grid]);
                HARNESS_CHECK(![self.list.indexPathsForVisibleItems containsObject:firstShelf]);
                [layout invalidateLayout];
                [self.list layoutIfNeeded];
            }
            HARNESS_CHECK(self.list.contentOffset.y == offset.doubleValue);
            HARNESS_CHECK(self.list.contentSize.height == 1344);
            HARNESS_CHECK([layout layoutAttributesForItemAtIndexPath:grid].size.height == 200);
            HARNESS_CHECK([layout layoutAttributesForItemAtIndexPath:firstShelf].size.height == 200);
        }
        UICollectionViewCell *cell = [self.list cellForItemAtIndexPath:grid];
        HARNESS_CHECK(cell != nil);
        if (lookOff) HARNESS_CHECK([cell.contentView.subviews.firstObject.subviews.firstObject.backgroundColor isEqual:UIColor.blackColor]);
        // With real item attributes UIKit may retain a measured, zero-height shelf as a prepared cell.
        HARNESS_CHECK(![self.list.indexPathsForVisibleItems containsObject:[NSIndexPath indexPathForItem:0 inSection:1]]);
        NSLog(@"[harness] PASS trailing model does not lend stale classifications to a same-identity reordered commit");
        self.phase++;
        [self applyPhase];
        return;
    }
    if (self.phase == 3) {
        HARNESS_CHECK(self.list.collectionViewLayout.collectionViewContentSize.height == 2688);
        NSString *scenario = NSProcessInfo.processInfo.environment[@"SG_SHELF_CASE"];
        if ([scenario hasPrefix:@"store-"]) {
            // The waits pump the run loop, but cannot reenter the main queue that delivers the drain.
            CFRunLoopPerformBlock(CFRunLoopGetMain(), kCFRunLoopCommonModes, ^{
                if ([scenario isEqual:@"store-apply"]) [self checkUntrackedList];
                else if ([scenario hasPrefix:@"store-drain"])
                    [self checkDrainAt:[NSIndexPath indexPathForItem:0 inSection:0] acrossStore:[scenario isEqual:@"store-drain-retained"]];
                else [self checkStoreBoundary:NO];
            });
            return;
        }
        NSLog(@"[harness] PASS next generation replaces unavailable and previous classifications");
        self.phase++;
        [self applyPhase];
        return;
    }
    HARNESS_CHECK(self.list.collectionViewLayout.collectionViewContentSize.height == 0);
    HARNESS_CHECK(self.list.visibleCells.count == 0);
    NSUInteger previousFits = fittings, previousProvisions = provisions;
    for (NSUInteger i = 0; i < 24; i++) {
        [self.list setNeedsLayout];
        [self.list layoutIfNeeded];
    }
    HARNESS_CHECK(fittings == previousFits && provisions == previousProvisions);
    if (self.phase == 4) {
        finishShelves();
    }
    NSLog(@"[harness] PASS %@", self.phase == 0 ? @"all hidden shelves preserve the snapshot and settle without visible cells"
                                               : @"committed hidden previews are not constructed");
    if (!self.phase) {
        CFRunLoopPerformBlock(CFRunLoopGetMain(), kCFRunLoopCommonModes, ^{ [self checkDuplicateShelves]; });
        return;
    }
    self.phase++;
    [self applyPhase];
}
- (void)checkDuplicateShelves {
    SGRHomeSetShelfShown(nil, YES);
    waitUntil(^BOOL{
        [self.list layoutIfNeeded];
        return self.list.visibleCells.count && self.list.contentSize.height == 2688;
    }, @"restore every duplicate from a fully collapsed feed");
    SGRHomeSelectShelf(@"Hidden shelf");
    SGRHomeSetShelfShown(@"Hidden shelf", NO);
    HARNESS_CHECK(!SGRHomeTopPicksFrom());
    waitUntil(^BOOL{
        [self.list layoutIfNeeded];
        return !self.list.visibleCells.count && self.list.contentSize.height == 0;
    }, @"hide every duplicate without a new snapshot");
    self.phase++;
    [self applyPhase];
}
@end

@interface ShelvesDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation ShelvesDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    djReuse();
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [Home_EvoPageImplShelvesController new];
    [self.window makeKeyAndVisible];
    return YES;
}
@end
static void failed(NSException *exception) {
    NSLog(@"[harness] FAIL %@", exception);
    exit(1);
}
int main(int argc, char **argv) {
    @autoreleasepool {
        NSSetUncaughtExceptionHandler(failed);
        Method method = class_getInstanceMethod(NSClassFromString(@"__UIDiffableDataSource"), NSSelectorFromString(@"_storeState:"));
        HARNESS_CHECK(method != NULL);
        storeState = (void *)method_setImplementation(method, (IMP)observeStoreState);
        @try {
            return UIApplicationMain(argc, argv, nil, NSStringFromClass(ShelvesDelegate.class));
        } @catch (NSException *exception) {
            failed(exception);
            return 1;
        }
    }
}
