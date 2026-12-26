#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Home.h"
BOOL SGRSidewaysWidth(CGFloat width) { return NO; }
#import "harness-fail.h"
#import "Settings/SGModPage.h"
#include "rows.inc"

static NSArray *feed;

void CheckPlayingColour(void (^expect)(UIColor *), void (^scroll)(void));
void CheckRetainedHomeColour(void (^show)(BOOL second), void (^expect)(UIColor *));

BOOL SGRedesignAvailable(void) { return ![NSUserDefaults.standardUserDefaults boolForKey:@"harness.legacy"]; }
SGPaneKind SGGlassPaneKind(void) {
    return [NSUserDefaults.standardUserDefaults boolForKey:@"harness.material"] ? SGPaneLegacy : SGPaneSystem;
}
void SGRedesignForceFlags(NSString *owner, NSDictionary *flags) {}

@interface SGRHomeFeed : NSObject
@end
@implementation SGRHomeFeed
+ (NSArray *)sectionsOf:(id)page items:(NSArray *)items generation:(id)generation awaitingGeneration:(BOOL *)pending {
    return feed ?: @[@[@"musicPreview"]];
}
+ (NSArray *)sectionsOf:(id)page { return feed; }
@end

@interface _TtC16Home_EvoPageImpl33EvoLoadableResourceViewController : UIViewController <UICollectionViewDelegate>
@end
@implementation _TtC16Home_EvoPageImpl33EvoLoadableResourceViewController
+ (void)load {
    if ([NSProcessInfo.processInfo.arguments containsObject:@"-harness.legacy"]) return;
    Class sibling = objc_allocateClassPair(UIViewController.class, "_TtC16Home_EvoPageImpl39HomeIAEvoLoadableResourceViewController", 0);
    HARNESS_CHECK(sibling);
    class_addProtocol(sibling, @protocol(UICollectionViewDelegate));
    objc_registerClassPair(sibling);
}
@end
@interface FollowingList : UICollectionView
@property NSUInteger reloads;
@property BOOL holdUpdates, deferred;
@end
@implementation FollowingList
- (BOOL)hasUncommittedUpdates {
    if (!self.holdUpdates) return super.hasUncommittedUpdates;
    self.deferred = YES;
    return YES;
}
- (void)reloadData {
    self.reloads++;
    [super reloadData];
}
@end
@interface _TtC19Home_FunkisPageImpl20FunkisViewController : UIViewController {
@public UIViewController *contentViewController;
}
@end
@implementation _TtC19Home_FunkisPageImpl20FunkisViewController
@end
@interface FollowingHeader : UIView
@end
@implementation FollowingHeader
@end
@interface _TtC14Home_PillUIKit8PillView : UIView
@end
@implementation _TtC14Home_PillUIKit8PillView
@end
@interface _TtCO22Reprise_LiquidGlassKit11LiquidGlass13ChipGlassView : UIView
@end
@implementation _TtCO22Reprise_LiquidGlassKit11LiquidGlass13ChipGlassView
@end
@interface _TtC12Element_List18CollectionViewCell : UICollectionViewCell
@end
@implementation _TtC12Element_List18CollectionViewCell
- (UICollectionViewLayoutAttributes *)preferredLayoutAttributesFittingAttributes:(UICollectionViewLayoutAttributes *)attrs {
    UICollectionViewLayoutAttributes *fit = attrs.copy;
    fit.size = CGSizeMake(attrs.size.width, self.contentView.hidden ? 0 : 84);
    return fit;
}
@end

static void waitFor(NSString *event, BOOL (^ready)(void)) {
    CFTimeInterval deadline = CACurrentMediaTime() + 5;
    while (!ready()) {
        if (CACurrentMediaTime() >= deadline) HARNESS_FAIL(@"%@", event);
        CFRunLoopRunInMode(kCFRunLoopDefaultMode, .01, true);
    }
}

static UIControl *chip(NSString *identifier) {
    UIControl *control = [UIControl new];
    control.accessibilityIdentifier = identifier;
    UIView *paint = SGRedesignAvailable() ? [_TtCO22Reprise_LiquidGlassKit11LiquidGlass13ChipGlassView new]
                                         : [_TtC14Home_PillUIKit8PillView new];
    paint.accessibilityIdentifier = identifier;
    [control addSubview:paint];
    return control;
}

static void selectChip(UIControl *control, BOOL selected) {
    UIView *paint = control.subviews.firstObject;
    if (SGRedesignAvailable()) paint.hidden = selected;
    else paint.backgroundColor = selected ? UIColor.greenColor : UIColor.darkGrayColor;
}

static FollowingList *addFeed(_TtC19Home_FunkisPageImpl20FunkisViewController *home, UICollectionViewLayout *layout) {
    Class original = _TtC16Home_EvoPageImpl33EvoLoadableResourceViewController.class;
    Class sibling = NSClassFromString(@"_TtC16Home_EvoPageImpl39HomeIAEvoLoadableResourceViewController");
    HARNESS_CHECK(SGRedesignAvailable() ? class_getSuperclass(sibling) == UIViewController.class : !sibling);
    Class controller = sibling && [home->contentViewController isKindOfClass:original] ? sibling : original;
    UIViewController<UICollectionViewDelegate> *page = [controller new];
    [home addChildViewController:page];
    page.view.frame = CGRectMake(0, 64, 320, 400);
    [home.view addSubview:page.view];
    [page didMoveToParentViewController:home];
    FollowingList *list = [[FollowingList alloc] initWithFrame:page.view.bounds collectionViewLayout:layout];
    list.delegate = page;
    [page.view addSubview:list];
    home->contentViewController = page;
    return list;
}

#include "featured.inc"
#include "shortcuts.inc"

static void checkHeader(UIView *header, UICollectionView *list, BOOL look) {
    BOOL kept = [NSUserDefaults.standardUserDefaults boolForKey:SGRKeyHomeKeepTitle];
    BOOL modern = SGRedesignAvailable() && look;
    BOOL inlineTitle = modern && !kept && ![NSUserDefaults.standardUserDefaults boolForKey:@"harness.noTitle"];
    UILabel *large = nil, *compact = nil;
    for (UILabel *label in header.subviews) {
        if (![label isKindOfClass:UILabel.class] || ![label.text isEqual:@"홈"]) continue;
        if (label.textAlignment == NSTextAlignmentCenter) compact = label;
        else large = label;
    }
    HARNESS_CHECK(large && large.alpha == 1 && large.isAccessibilityElement && !compact.alpha && !compact.isAccessibilityElement);
    CGFloat rest = -list.adjustedContentInset.top;
    HARNESS_CHECK(list.contentInset.top == (modern ? 8 : 0) && list.contentOffset.y == rest);
    list.contentOffset = CGPointMake(0, rest + large.bounds.size.height / 2);
    HARNESS_CHECK(large.alpha == (kept ? 1 : 0.5));
    if (inlineTitle) HARNESS_CHECK(compact.alpha > 0 && compact.alpha < 1);
    list.contentOffset = CGPointMake(0, rest + 283);
    HARNESS_CHECK(large.alpha == (kept ? 1 : 0) && compact.alpha == (inlineTitle ? 1 : 0));
    if (inlineTitle) {
        HARNESS_CHECK(!compact.hidden && compact.center.x == 160 && compact.center.y == 32);
        HARNESS_CHECK(!compact.userInteractionEnabled && compact.isAccessibilityElement && !large.isAccessibilityElement);
    }
    list.contentOffset = CGPointMake(0, rest);
    HARNESS_CHECK(large.alpha == 1 && large.isAccessibilityElement && !compact.alpha && !compact.isAccessibilityElement);
}

static __weak UIView *homeItem;
UIView *SGBarTab(NSString *ident) { return [ident isEqual:@"tab:home"] ? homeItem : nil; }

static void check(UIWindow *window) {
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyHomeShelvesSeen];
    BOOL look = ![NSUserDefaults.standardUserDefaults boolForKey:@"harness.lookOff"];
    _TtC19Home_FunkisPageImpl20FunkisViewController *home = [_TtC19Home_FunkisPageImpl20FunkisViewController new];
    home.traitOverrides.displayScale = 2;
    window.rootViewController = home;
    UIView *tab = [UIView new];
    tab.accessibilityIdentifier = @"TabBar.Item.홈";
    homeItem = tab;
    UILabel *name = [UILabel new];
    name.text = @"홈";
    [tab addSubview:name];
    [home.view addSubview:tab];
    UIView *wrapper = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 64)];
    UIView *header = [[FollowingHeader alloc] initWithFrame:wrapper.bounds];
    UIControl *music = chip(@"home-feed-music-chip"), *following = chip(@"home-feed-music-following-chip");
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[music, following]];
    stack.frame = header.bounds;
    [header addSubview:stack];
    [wrapper addSubview:header];
    [home.view addSubview:wrapper];
    if ([NSUserDefaults.standardUserDefaults integerForKey:SGRKeyHomeLayout] == 2) {
        checkShortcuts(home, music, following);
        puts("PASS Focus shelf menu");
        exit(0);
    }

    UICollectionView *inactive = addFeed(home, [UICollectionViewFlowLayout new]);
    UICollectionViewLayout *layout = [[UICollectionViewCompositionalLayout alloc]
        initWithSectionProvider:^NSCollectionLayoutSection *(NSInteger section, id<NSCollectionLayoutEnvironment> env) {
            NSCollectionLayoutSize *size = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1]
                heightDimension:[NSCollectionLayoutDimension estimatedDimension:84]];
            return [NSCollectionLayoutSection sectionWithGroup:[NSCollectionLayoutGroup verticalGroupWithLayoutSize:size
                subitems:@[[NSCollectionLayoutItem itemWithLayoutSize:size]]]];
        }];
    FollowingList *list = addFeed(home, layout);
    Class cellClass = _TtC12Element_List18CollectionViewCell.class;
    [list registerClass:cellClass forCellWithReuseIdentifier:@"release"];
    UICollectionViewDiffableDataSource *source = [[UICollectionViewDiffableDataSource alloc] initWithCollectionView:list
        cellProvider:^UICollectionViewCell *(UICollectionView *collection, NSIndexPath *path, id item) {
            return [collection dequeueReusableCellWithReuseIdentifier:@"release" forIndexPath:path];
        }];
    NSDiffableDataSourceSnapshot *snapshot = [NSDiffableDataSourceSnapshot new];
    [snapshot appendSectionsWithIdentifiers:@[@0]];
    [snapshot appendItemsWithIdentifiers:@[@"release"]];
    __block BOOL applied = NO;
    [source applySnapshot:snapshot animatingDifferences:YES completion:^{ applied = YES; }];
    waitFor(@"initial snapshot", ^{ return applied; });
    __block NSIndexPath *path = [NSIndexPath indexPathForItem:0 inSection:0];
    void (^expectRelease)(BOOL, NSString *) = ^(BOOL visible, NSString *transition) {
        NSMutableString *event = [NSMutableString string];
        waitFor(event, ^BOOL{
            [list layoutIfNeeded];
            UICollectionViewLayoutAttributes *attrs = [layout layoutAttributesForItemAtIndexPath:path];
            UICollectionViewCell *release = [list cellForItemAtIndexPath:path];
            BOOL displayed = release && [list.visibleCells containsObject:release];
            BOOL ready = visible ? attrs.size.height == 84 && displayed && !release.hidden && !release.contentView.hidden && !release.accessibilityElementsHidden
                                 : attrs && attrs.size.height == 0 && !displayed;
            if (!ready) [event setString:[NSString stringWithFormat:@"%@ after %@: frame=%@ offset=%.1f cell=%d displayed=%d cellHidden=%d contentHidden=%d accessibilityHidden=%d updating=%d app=%ld",
                visible ? @"Following release not rendered" : @"release not decluttered", transition,
                attrs ? NSStringFromCGRect(attrs.frame) : @"nil", list.contentOffset.y, release != nil, displayed, release.hidden, release.contentView.hidden,
                release.accessibilityElementsHidden, list.hasUncommittedUpdates, (long)UIApplication.sharedApplication.applicationState]];
            return ready;
        });
    };
    expectRelease(NO, @"initial snapshot");
    selectChip(following, YES);
    [home viewDidLayoutSubviews];
    expectRelease(NO, @"Following alone");
    selectChip(music, YES);
    [home viewDidLayoutSubviews];
    expectRelease(look, @"selecting Music");
    checkHeader(header, list, look);
    if (look && SGRedesignAvailable() && ![NSUserDefaults.standardUserDefaults boolForKey:SGRKeyHomeKeepTitle])
        checkFeatured(home, list);

    UICollectionViewCell *reuse = [[cellClass alloc] initWithFrame:CGRectMake(0, 0, 320, 84)];
    UIView *element = [UIView new];
    [element addSubview:[UIView new]];
    [reuse.contentView addSubview:element];
    [inactive addSubview:reuse];
    UICollectionViewLayoutAttributes *fit = [UICollectionViewLayoutAttributes layoutAttributesForCellWithIndexPath:path];
    fit.size = reuse.bounds.size;
    HARNESS_CHECK([reuse preferredLayoutAttributesFittingAttributes:fit].size.height == 0 && reuse.contentView.hidden);
    if (look) {
        [list addSubview:reuse];
        HARNESS_CHECK([reuse preferredLayoutAttributesFittingAttributes:fit].size.height == 84);
        HARNESS_CHECK(!reuse.contentView.hidden && !reuse.accessibilityElementsHidden && !reuse.clipsToBounds);
        [reuse prepareForReuse];
        [inactive addSubview:reuse];
        HARNESS_CHECK([reuse preferredLayoutAttributesFittingAttributes:fit].size.height == 0);
        [list addSubview:reuse];
        [reuse setNeedsLayout];
        [reuse layoutIfNeeded];
        HARNESS_CHECK(!reuse.contentView.hidden && !reuse.accessibilityElementsHidden && !reuse.clipsToBounds);
        [reuse removeFromSuperview];
    }
    selectChip(following, NO);
    [home viewDidLayoutSubviews];
    expectRelease(NO, @"leaving Following");
    selectChip(following, YES);
    [home viewDidLayoutSubviews];
    expectRelease(look, @"reselecting Following");
    UIViewController *originalPage = home->contentViewController;
    home->contentViewController = (UIViewController *)inactive.delegate;
    [home viewDidLayoutSubviews];
    expectRelease(NO, @"switching pages");
    // Commit the dropped layout before UIKit brings back the retained cell.
    [CATransaction flush];
    home->contentViewController = originalPage;
    [home viewDidLayoutSubviews];
    expectRelease(look, @"returning to original page");
    selectChip(music, NO);
    [home viewDidLayoutSubviews];
    expectRelease(NO, @"leaving Music");
    HARNESS_CHECK(source.snapshot.numberOfItems == 1);
    if (look) {
        feed = @[NSNull.null, NSNull.null, @[@"musicPreview"], NSNull.null, NSNull.null,
                 NSNull.null, NSNull.null, NSNull.null, NSNull.null];
        snapshot = [NSDiffableDataSourceSnapshot new];
        for (NSUInteger section = 0; section < feed.count; section++) {
            [snapshot appendSectionsWithIdentifiers:@[@(section)]];
            [snapshot appendItemsWithIdentifiers:@[@(section)]];
        }
        applied = NO;
        [source applySnapshot:snapshot animatingDifferences:NO completion:^{ applied = YES; }];
        waitFor(@"scrollable snapshot", ^{ return applied; });
        path = [NSIndexPath indexPathForItem:0 inSection:2];
        expectRelease(NO, @"scrollable feed");
        list.contentOffset = CGPointMake(0, 84);
        list.holdUpdates = YES;
        selectChip(music, YES);
        [home viewDidLayoutSubviews];
        waitFor(@"deferred Following restoration", ^BOOL{ return list.deferred; });
        list.holdUpdates = NO;
        expectRelease(YES, @"scrolled Following");
        HARNESS_CHECK(list.contentOffset.y == 84);
        NSUInteger reloads = list.reloads;
        [NSNotificationCenter.defaultCenter postNotificationName:SGRHomeShelvesChanged object:nil];
        __block BOOL drained = NO;
        dispatch_async(dispatch_get_main_queue(), ^{ drained = YES; });
        waitFor(@"Following shelf refit", ^BOOL{ return drained && !list.hasUncommittedUpdates; });
        expectRelease(YES, @"shelf refit while Following");
        HARNESS_CHECK(list.reloads == reloads && list.contentOffset.y == 84);
        selectChip(music, NO);
        [home viewDidLayoutSubviews];
        expectRelease(NO, @"scrolled return");
        HARNESS_CHECK(list.contentOffset.y == 84);
    }
    if ([NSUserDefaults.standardUserDefaults boolForKey:SGRKeyHomePlayingColour]) {
        UIView *page = originalPage.view;
        page.accessibilityIdentifier = @"HomePageView-playing";
        [originalPage viewDidLayoutSubviews];
        SGRHomeTintForList(list).color = UIColor.orangeColor;
        void (^expectTint)(UIColor *) = ^(UIColor *color) {
            CAGradientLayer *gradient = (id)home->contentViewController.view.subviews.firstObject.layer;
            HARNESS_CHECK([gradient isKindOfClass:CAGradientLayer.class]);
            HARNESS_CHECK(CGColorEqualToColor((__bridge CGColorRef)gradient.colors.firstObject, (color ?: UIColor.orangeColor).CGColor));
        };
        CheckPlayingColour(expectTint, ^{
            list.contentOffset = CGPointMake(0, list.contentOffset.y + 1);
            [originalPage viewDidLayoutSubviews];
        });
        UIViewController *secondPage = (UIViewController *)inactive.delegate;
        secondPage.view.accessibilityIdentifier = @"HomePageView-retained";
        CheckRetainedHomeColour(^(BOOL second) {
            originalPage.view.hidden = second;
            secondPage.view.hidden = !second;
            home->contentViewController = second ? secondPage : originalPage;
            [home viewDidLayoutSubviews];
            [home->contentViewController viewDidLayoutSubviews];
        }, expectTint);
    }
    checkShortcuts(home, music, following);
    puts("PASS Following feed");
    exit(0);
}

@interface FollowingStart : UIViewController
@end
@implementation FollowingStart
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    UIWindow *window = self.view.window;
    CFRunLoopPerformBlock(CFRunLoopGetMain(), kCFRunLoopCommonModes, ^{ check(window); });
}
@end
@interface FollowingDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation FollowingDelegate
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [FollowingStart new];
    return YES;
}
@end
int main(int argc, char **argv) {
    @autoreleasepool {
        @try { return UIApplicationMain(argc, argv, nil, NSStringFromClass(FollowingDelegate.class)); }
        @catch (NSException *exception) { HARNESS_FAIL(@"%@", exception); }
    }
}
