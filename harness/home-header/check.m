// The Home header's pill and avatar, and the page's tint behind them, through a turn of the iPad and a resize of its
// window. HomeHeader.x's Logos output is included and run from a page laid out in Spotify's order (trees/clean/home/10.txt):
// the page's controller passes first (FunkisViewController's viewDidLayoutSubviews, where HomeHeader.x places the row),
// then the header's element sizes the header, then the header sizes its stack, which holds the avatar and the pills the
// redesign hides. The page view (HomePageView, which holds the feed and the tint) is the view of the feed's controller
// (EvoLoadableResourceViewController, whose pass lays the tint out) and is sized by its container after the page's pass,
// as on the device (still 1016pt wide in that pass after a turn to 1360); at launch the feed can arrive after the page's
// last pass, and Spotify can replace it with another. Every place is measured once layout has settled, with nothing
// after it, as on a device that has stopped turning.
#import <UIKit/UIKit.h>
#import "harness-fail.h"
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Theme/SGRTheme.h"
#import "Home.h"
#define SGUseLegacyGlass() SGBelowiOS26()
static CFTimeInterval clockAdvance;
#define CACurrentMediaTime() (CACurrentMediaTime() + clockAdvance)
#include "HomeHeader.gen.m"
#undef CACurrentMediaTime
#undef SGUseLegacyGlass

static NSUInteger sg_checks;

static void waitFor(NSString *stage, BOOL (^ready)(void)) {
    CFTimeInterval deadline = CACurrentMediaTime() + 30;
    while (!ready()) {
        if (CACurrentMediaTime() >= deadline) HARNESS_FAIL(@"timed out waiting for %@", stage);
        CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.05, true);
    }
}

// Spotify's header, as recorded: the element at {0, 62} 50pt tall, the stack at {0, 8} 34pt tall across it, the avatar
// 32pt wide at its leading margin of 16pt (right to left once the redesign turns the stack).
static const CGFloat kElementTop = 62, kElementHeight = 50, kStackTop = 8, kStackHeight = 34, kAvatarWidth = 32, kStackMargin = 16;
// The row as the redesign means it: the filter button 6pt before the avatar, the pill 6pt past the avatar's trailing edge,
// so 16 - 6 from the header's, and the large title ending one 8pt grid step before the pill.
static const CGFloat kExpectedGap = 6, kExpectedTrailingInset = 10, kExpectedTitleGap = 8;
// The avatar with friends listening beside it, wider than alone.
static const CGFloat kWideAvatarWidth = 56;
// A cell of the feed's list, a shelf's size (reach-9.2.0-baseline-visible-appearance-only-tree.txt), and its card's
// cover (149pt square in a 153x194 card, 39pt under the shelf's heading).
static const CGFloat kFeedCellWidth = 402, kFeedCellHeight = 233, kCardTop = 39, kCardWidth = 153, kCardHeight = 194, kCoverSide = 149;
static const CGFloat kLargeCardWidth = 240, kTileWidth = 181, kTileHeight = 48;
extern UIView *harnessTopPicksShelf(CGRect frame);
extern UIImageView *harnessTopPicksCopy(UIView *card);
extern UIImage *harnessTinted(UIView *card);
extern BOOL harnessTopPicksColour;

// Spotify's card (Components.UI.HomeCard, Shortcut.Card.Home) and shelf heading button, under the names HomeCards.x and
// HomeHeadings.x hook, so their passes are the ones the device runs.
@interface _TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton : UIButton
@end
@implementation _TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton
@end
@interface _TtC11Home_ECMKit36ShortcutCardHomePlayingIndicatorView : UIView
@end
@implementation _TtC11Home_ECMKit36ShortcutCardHomePlayingIndicatorView
@end
@interface _TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton : UIButton
@end
@implementation _TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton
@end

// The feed's controller, under the name HomeHeader.x hooks, with no viewDidLayoutSubviews of its own, as on the device;
// its view is the page view, which counts the passes of any feed's controller (its view's, which they come in).
@interface _TtC16Home_EvoPageImpl33EvoLoadableResourceViewController : UIViewController
@end
@interface _TtC16Home_EvoPageImpl39HomeIAEvoLoadableResourceViewController : UIViewController
@end
static NSUInteger sg_feedPasses;
@interface HarnessFeedPageView : UIView
@end
@implementation HarnessFeedPageView
- (void)layoutSubviews {
    [super layoutSubviews];
    sg_feedPasses++;
}
@end
static UIView *feedPageView(void) {
    UIView *view = [HarnessFeedPageView new];
    view.accessibilityIdentifier = [@"HomePageView-" stringByAppendingString:NSUUID.UUID.UUIDString];
    return view;
}
@implementation _TtC16Home_EvoPageImpl33EvoLoadableResourceViewController
- (void)loadView { self.view = feedPageView(); }
@end
@implementation _TtC16Home_EvoPageImpl39HomeIAEvoLoadableResourceViewController
- (void)loadView { self.view = feedPageView(); }
@end

// Spotify's full-bleed banner, under its class's name (notes/spotify-9.2.0/data/classes-9.2.0.txt:6035).
@interface _TtC19Discovery_BannerKit26FullBleedBannerElementView : UIView
@end
@implementation _TtC19Discovery_BannerKit26FullBleedBannerElementView
@end

// What one cell of the feed's list holds, built into its content view.
typedef void (^HarnessCellContent)(UIView *content);

@interface HarnessFeedLayout : UICollectionViewFlowLayout
@property BOOL readingTint;
@end
@implementation HarnessFeedLayout
- (void)invalidateLayout {
    HARNESS_CHECK(!self.readingTint);
    [super invalidateLayout];
}
@end

@interface HarnessFeedList : NSObject <UICollectionViewDataSource>
@property (nonatomic, copy) NSArray<HarnessCellContent> *items;
@end
@implementation HarnessFeedList
- (NSInteger)collectionView:(UICollectionView *)list numberOfItemsInSection:(NSInteger)section {
    return self.items.count;
}
- (UICollectionViewCell *)collectionView:(UICollectionView *)list cellForItemAtIndexPath:(NSIndexPath *)path {
    UICollectionViewCell *cell = [list dequeueReusableCellWithReuseIdentifier:@"cell" forIndexPath:path];
    for (UIView *old in cell.contentView.subviews) [old removeFromSuperview];
    self.items[path.item](cell.contentView);
    return cell;
}
@end

// What holds the page view and gives it its size in its own pass.
@interface HarnessHomeContent : UIView
@property (nonatomic, strong) UIView *pageView;
@end
@implementation HarnessHomeContent
- (void)layoutSubviews {
    [super layoutSubviews];
    self.pageView.frame = self.bounds;
}
@end

@interface HarnessHomeWindow : UIWindow
@property UIEdgeInsets exclusions;
@end
@implementation HarnessHomeWindow
- (UIEdgeInsets)safeAreaInsets { return self.exclusions; }
@end

@interface HarnessHomeHeaderView : UIView
@property (nonatomic, strong) UIStackView *stack;
@property BOOL recentersAfterStackPass;
@property UIEdgeInsets exclusions;
@end
@implementation HarnessHomeHeaderView
- (UIEdgeInsets)safeAreaInsets { return self.exclusions; }
- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect frame = CGRectMake(0, kStackTop, self.bounds.size.width, kStackHeight);
    if (!self.recentersAfterStackPass) {
        self.stack.frame = frame;
        return;
    }
    // The stack takes its new width about its old center and lays its avatar out, then the header moves it by its layer,
    // which lays nothing out (UIKit's setCenter: would mark the stack's arranged views for another pass).
    self.stack.bounds = (CGRect){self.stack.bounds.origin, frame.size};
    [self.stack layoutIfNeeded];
    self.stack.layer.position = CGPointMake(CGRectGetMidX(frame), CGRectGetMidY(frame));
}
@end

@interface HarnessHomeHeaderElement : UIView
@property (nonatomic, strong) HarnessHomeHeaderView *header;
@end
@implementation HarnessHomeHeaderElement
- (void)layoutSubviews {
    [super layoutSubviews];
    self.header.frame = self.bounds;
}
@end

// The Home's controller; its content, FunkisViewController's, is the feed it shows, set as Spotify's setter does: the old
// one out before the new one is set and put in (HomeHeader.x, kHomeContentIvar).
@interface HarnessHomePage : UIViewController {
@public
    UIViewController *contentViewController;
}
@property (nonatomic, strong) HarnessHomeHeaderElement *element;
@property (nonatomic, strong) HarnessHomeContent *content;
@property (nonatomic, strong) UIViewController *feed;
@property (nonatomic, strong) HarnessFeedList *feedSource;
@property (nonatomic, strong) UICollectionView *feedList;
@property (nonatomic, strong) UIView *avatar;
@property (nonatomic, strong) NSLayoutConstraint *avatarWidth;
@property CGRect avatarAtHeaderLayout;
@property NSUInteger pagePasses;
@end
@implementation HarnessHomePage
// The feed in its page view, in place of the one before it, with no pass of the page after.
- (void)arriveFeed {
    [self arriveFeedWithItems:nil];
}
// The same with the page's list in its page view, one cell for each item, the way Spotify's page holds its feed.
- (void)arriveFeedWithItems:(NSArray<HarnessCellContent> *)items {
    UIViewController *old = self.feed;
    [old willMoveToParentViewController:nil];
    [old.view removeFromSuperview];
    [old removeFromParentViewController];
    [self addFeedWithItems:items];
    [self.content setNeedsLayout];
}
// A filter's new feed in front of the one before it, which stays in the window, laid out at once with no pass of the
// page; the one before is the caller's to lay out, scroll and take out. Spotify's own setter never leaves both in (it
// takes the old one out first): this is the most a Home could show at once.
- (void)overlayFeedWithItems:(NSArray<HarnessCellContent> *)items {
    [self addFeedWithItems:items];
    [self.content setNeedsLayout];
    [self.content layoutIfNeeded];
}
- (void)addFeedWithItems:(NSArray<HarnessCellContent> *)items {
    Class controller = [self.feed isKindOfClass:_TtC16Home_EvoPageImpl33EvoLoadableResourceViewController.class]
        ? _TtC16Home_EvoPageImpl39HomeIAEvoLoadableResourceViewController.class
        : _TtC16Home_EvoPageImpl33EvoLoadableResourceViewController.class;
    self.feed = [controller new];
    self.feedSource = nil;
    self.feedList = nil;
    if (items) [self.feed.view addSubview:[self listWithItems:items]];
    contentViewController = self.feed;
    [self addChildViewController:self.feed];
    self.content.pageView = self.feed.view;
    [self.content addSubview:self.feed.view];
    [self.feed didMoveToParentViewController:self];
}
// Another list in the page view in place of its list, laid out with the page view at once.
- (void)replaceListWithItems:(NSArray<HarnessCellContent> *)items {
    UICollectionView *old = self.feedList;
    [self.feed.view addSubview:[self listWithItems:items]];
    [old removeFromSuperview];
    [self.feed.view layoutIfNeeded];
}
- (UICollectionView *)listWithItems:(NSArray<HarnessCellContent> *)items {
    self.feedSource = [HarnessFeedList new];
    self.feedSource.items = items;
    UICollectionViewFlowLayout *layout = [HarnessFeedLayout new];
    layout.minimumLineSpacing = 0;
    layout.itemSize = CGSizeMake(kFeedCellWidth, kFeedCellHeight);
    self.feedList = [[UICollectionView alloc] initWithFrame:self.feed.view.bounds collectionViewLayout:layout];
    if (@available(iOS 26.0, *)) self.feedList.topEdgeEffect.style = UIScrollEdgeEffectStyle.softStyle;
    self.feedList.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.feedList registerClass:UICollectionViewCell.class forCellWithReuseIdentifier:@"cell"];
    self.feedList.dataSource = self.feedSource;
    return self.feedList;
}
// Another page view, taken from the Home it was in, in place of this page's, as Spotify swaps a Home's page views; laid
// out on the next pass, none run here. The one taken out is handed back.
- (UIViewController *)showFeed:(UIViewController *)feed {
    UIViewController *old = self.feed;
    [old willMoveToParentViewController:nil];
    [old.view removeFromSuperview];
    [old removeFromParentViewController];
    HarnessHomePage *from = (HarnessHomePage *)feed.parentViewController;
    if (from.feed == feed) {
        from.feed = nil;
        from.content.pageView = nil;
    }
    [feed willMoveToParentViewController:nil];
    [feed.view removeFromSuperview];
    [feed removeFromParentViewController];
    if (from && from->contentViewController == feed) from->contentViewController = nil;
    self.feed = feed;
    contentViewController = feed;
    [self addChildViewController:feed];
    self.content.pageView = feed.view;
    [self.content addSubview:feed.view];
    [feed didMoveToParentViewController:self];
    [self.content setNeedsLayout];
    return old;
}
- (void)loadView {
    self.view = [UIView new];
    self.content = [HarnessHomeContent new];
    [self.view addSubview:self.content];
    self.avatar = [UIView new];
    self.avatar.accessibilityIdentifier = @"Components.UI.SideDrawerButton";
    self.avatarWidth = [self.avatar.widthAnchor constraintEqualToConstant:kAvatarWidth];
    self.avatarWidth.active = YES;
    UIView *pills = [UIView new];
    [pills setContentHuggingPriority:UILayoutPriorityDefaultLow - 1 forAxis:UILayoutConstraintAxisHorizontal];
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[self.avatar, pills]];
    stack.layoutMarginsRelativeArrangement = YES;
    stack.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(0, kStackMargin, 0, 0);
    HarnessHomeHeaderView *header = [HarnessHomeHeaderView new];
    header.stack = stack;
    [header addSubview:stack];
    self.element = [HarnessHomeHeaderElement new];
    self.element.header = header;
    [self.element addSubview:header];
    [self.view addSubview:self.element];
}
- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    self.content.frame = self.view.bounds;
    self.element.frame = CGRectMake(0, kElementTop, self.view.bounds.size.width, kElementHeight);
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    layoutHeader(self);
    self.avatarAtHeaderLayout = self.avatar.frame;
    self.pagePasses++;
}
@end

static UIViewController *host(void) {
    return [(id)UIApplication.sharedApplication.delegate window].rootViewController;
}

// Wait for the fixture's size to reach the render tree, not for the mod's
// filter/pill/tint to match expectations. Never induce a second page pass.
static void waitForSize(HarnessHomePage *page, CGSize size) {
    waitFor([NSString stringWithFormat:@"header and feed to display at %@", NSStringFromCGSize(size)], ^BOOL {
        for (UIView *view in @[page.element.header.stack, page.content.pageView ?: page.content]) {
            CALayer *display = view.layer.presentationLayer;
            if (!display || CGRectGetWidth(display.bounds) != size.width) return NO;
        }
        return YES;
    });
}

static NSString *rowError(HarnessHomePage *page);

// A page opened at this size: Home as Spotify shows it when the app launches in that orientation or window, its feed
// there from the start or arriving after the page's passes (arriveFeed).
static HarnessHomePage *openPage(CGSize size, BOOL feedFirst) {
    HarnessHomePage *page = [HarnessHomePage new];
    [page loadViewIfNeeded];
    if (feedFirst) [page arriveFeed];
    [host() addChildViewController:page];
    page.view.frame = (CGRect){CGPointZero, size};
    [host().view addSubview:page.view];
    [page didMoveToParentViewController:host()];
    [page.view layoutIfNeeded];
    waitForSize(page, size);
    // A header first discovered at zero size schedules its own first layout.
    // Let that launch finish before starting any turns. Resizes below never
    // wait for the pill's position, or request another pass to correct it.
    waitFor(@"the newly opened header to place its row", ^BOOL { return rowError(page) == nil; });
    return page;
}

static void closePage(HarnessHomePage *page) {
    [page willMoveToParentViewController:nil];
    [page.view removeFromSuperview];
    [page removeFromParentViewController];
}

// Each page goes with its pool and the run loop's turn after it, so the next page's tint is its own (HomeHeader.x
// keeps the last one weakly).
static void withPage(void (^check)(void)) {
    @autoreleasepool { check(); }
    waitFor(@"the closed page to release its tint", ^BOOL { return !sg_tintView; });
}

// The page given its new size in one pass, as a turn or a resize does, and left to settle.
static void resize(HarnessHomePage *page, CGSize size) {
    page.view.frame = (CGRect){CGPointZero, size};
    [page.view layoutIfNeeded];
    waitForSize(page, size);
}

static CGRect inPage(UIView *view, HarnessHomePage *page) {
    return [view convertRect:view.bounds toView:page.view];
}

// The filter button 6pt before the avatar, the pill 10pt from the page's trailing edge and level with the avatar, the
// title ending 8pt before the pill.
static NSString *rowError(HarnessHomePage *page) {
    UIView *header = page.element.header;
    SGRHomePillButtons *buttons = objc_getAssociatedObject(header, &kButtonsKey);
    UIView *glass = objc_getAssociatedObject(header, &kGlassKey);
    UILabel *title = objc_getAssociatedObject(header, &kTitleKey);
    if (!buttons || !glass || !title) return [NSString stringWithFormat:@"row not placed (buttons %@, pill %@, title %@)", buttons, glass, title];
    CGRect filter = inPage(buttons.filter, page), avatar = inPage(page.avatar, page), pill = inPage(glass, page), text = inPage(title, page);
    CGFloat gap = CGRectGetMinX(avatar) - CGRectGetMaxX(filter);
    CGFloat inset = CGRectGetWidth(page.view.bounds) - CGRectGetMaxX(pill);
    CGFloat titleGap = CGRectGetMinX(pill) - CGRectGetMaxX(text);
    if (fabs(gap - kExpectedGap) > 0.5 || fabs(inset - kExpectedTrailingInset) > 0.5 || fabs(CGRectGetMidY(pill) - CGRectGetMidY(avatar)) > 0.5 ||
        fabs(titleGap - kExpectedTitleGap) > 0.5) {
        return [NSString stringWithFormat:@"filter %@, avatar %@, pill %@, title %@ (gap %.1f, trailing inset %.1f, title gap %.1f); avatar in stack at last page pass %@, now %@",
                NSStringFromCGRect(filter), NSStringFromCGRect(avatar), NSStringFromCGRect(pill), NSStringFromCGRect(text), gap, inset, titleGap,
                NSStringFromCGRect(page.avatarAtHeaderLayout), NSStringFromCGRect(page.avatar.frame)];
    }
    return nil;
}

static void checkHorizontalInsets(void) {
    HarnessHomePage *page = openPage(CGSizeMake(390, 844), YES);
    HarnessHomeHeaderView *header = page.element.header;
    HarnessHomeWindow *window = (id)header.window;
    for (NSNumber *direction in @[@NO, @YES]) {
        header.semanticContentAttribute = direction.boolValue ? UISemanticContentAttributeForceRightToLeft : UISemanticContentAttributeForceLeftToRight;
        for (NSNumber *edge in @[@59, @-59, @0]) {
            BOOL rtl = direction.boolValue && edge.doubleValue != 0;
            CGFloat left = MAX(0, -edge.doubleValue), right = 390 - MAX(0, edge.doubleValue);
            UIEdgeInsets insets = UIEdgeInsetsMake(0, left, 0, 390 - right);
            window.exclusions = direction.boolValue ? insets : UIEdgeInsetsZero;
            header.exclusions = direction.boolValue ? UIEdgeInsetsZero : insets;
            [header setNeedsLayout];
            [header layoutIfNeeded];
            [header.stack layoutIfNeeded];
            SGRHomePillButtons *buttons = objc_getAssociatedObject(header, &kButtonsKey);
            CGRect filter = inPage(buttons.filter, page), face = inPage(page.avatar, page);
            CGRect pill = inPage(objc_getAssociatedObject(header, &kGlassKey), page);
            CGRect title = inPage(objc_getAssociatedObject(header, &kTitleKey), page);
            HARNESS_CHECK(pill.size.width == 94 && pill.size.height == 44 && CGRectContainsRect(pill, face) && CGRectContainsRect(pill, filter));
            HARNESS_CHECK((rtl ? CGRectGetMinX(pill) - left : right - CGRectGetMaxX(pill)) == kExpectedTrailingInset);
            HARNESS_CHECK((rtl ? CGRectGetMinX(filter) - CGRectGetMaxX(face) : CGRectGetMinX(face) - CGRectGetMaxX(filter)) == kExpectedGap);
            HARNESS_CHECK((rtl ? right - CGRectGetMaxX(title) : CGRectGetMinX(title) - left) == 16);
            HARNESS_CHECK((rtl ? CGRectGetMinX(title) - CGRectGetMaxX(pill) : CGRectGetMinX(pill) - CGRectGetMaxX(title)) == kExpectedTitleGap);
        }
    }
    closePage(page);
    puts("[harness] PASS Home horizontal insets 59 left/right and portrait, LTR/RTL");
}

static void checkRow(HarnessHomePage *page, NSString *when) {
    NSString *error = rowError(page);
    if (error) HARNESS_FAIL(@"%@: %@", when, error);
    sg_checks++;
}

// One tint on the page, at the back of its page view, from its leading edge across its whole width.
static void checkTint(HarnessHomePage *page, NSString *when) {
    UIView *pageView = page.content.pageView;
    UIView *tint = objc_getAssociatedObject(pageView, &kTintKey);
    __block NSUInteger tints = 0;
    SGForEachView(page.view, ^(UIView *view) { if ([view isKindOfClass:SGRHomeTintView.class]) tints++; });
    CGFloat width = CGRectGetWidth(page.view.bounds);
    CGRect frame = tint.frame;
    if (tints != 1 || tint.superview != pageView || !CGPointEqualToPoint(frame.origin, CGPointZero) || frame.size.width != width || frame.size.height <= 0) {
        HARNESS_FAIL(@"%@: tint %@ in a page %@ wide, not from its top leading corner across %@ (%lu tints on the page)", when,
                     tint ? NSStringFromCGRect(frame) : @"missing", @(CGRectGetWidth(pageView.bounds)), @(width), (unsigned long)tints);
    }
    sg_checks++;
}

static void checkPage(HarnessHomePage *page, NSString *when) {
    checkRow(page, when);
    checkTint(page, when);
}

// The reporter's iPad (11-inch, 2nd generation) turned both ways and back again, and windows of Stage Manager's sizes.
static const CGSize kPortrait = {834, 1194}, kLandscape = {1194, 834};
static const CGSize kWindows[] = {{694, 834}, {1194, 834}, {507, 834}, {980, 700}, {834, 1194}};

static void checkTurns(CGSize launch, CGSize turned) {
    HarnessHomePage *page = openPage(launch, YES);
    checkPage(page, [NSString stringWithFormat:@"opened at %@", NSStringFromCGSize(launch)]);
    for (NSUInteger turn = 1; turn <= 4; turn++) {
        CGSize size = turn % 2 ? turned : launch;
        resize(page, size);
        checkPage(page, [NSString stringWithFormat:@"opened at %@, turn %lu to %@", NSStringFromCGSize(launch), (unsigned long)turn,
                        NSStringFromCGSize(size)]);
    }
    closePage(page);
}

static void checkWindows(void) {
    HarnessHomePage *page = openPage(kPortrait, YES);
    for (NSUInteger i = 0; i < sizeof kWindows / sizeof kWindows[0]; i++) {
        resize(page, kWindows[i]);
        checkPage(page, [NSString stringWithFormat:@"window resized to %@", NSStringFromCGSize(kWindows[i])]);
    }
    closePage(page);
}

// The feed arriving after the page's last pass, as it does at launch on an iPad, then replaced by another page view, then
// the page turned: the tint comes with each page view, without a pass of the page.
static void checkFeedLate(CGSize launch, CGSize turned) {
    HarnessHomePage *page = openPage(launch, NO);
    [page arriveFeed];
    waitForSize(page, launch);
    checkPage(page, [NSString stringWithFormat:@"opened at %@, the feed after", NSStringFromCGSize(launch)]);
    [page arriveFeed];
    waitForSize(page, launch);
    checkPage(page, [NSString stringWithFormat:@"opened at %@, the page view replaced", NSStringFromCGSize(launch)]);
    resize(page, turned);
    checkPage(page, [NSString stringWithFormat:@"opened at %@, the feed after, turned to %@", NSStringFromCGSize(launch), NSStringFromCGSize(turned)]);
    closePage(page);
}

// Two Homes open at once: the first page's stack lays its avatar out again (friends listening widen it) right after the
// second page's pass, with no pass of its own page. Checked straight after the stack's pass, with no turn of the run loop
// in which a header's own retry (layoutHeaderOnceSized) could lay its page's row out again.
static void checkTwoPages(void) {
    HarnessHomePage *first = openPage(kPortrait, YES);
    HarnessHomePage *second = openPage(kLandscape, YES);
    NSUInteger passes = first.pagePasses, secondPasses = second.pagePasses;
    [second.view setNeedsLayout];
    [second.view layoutIfNeeded];
    if (second.pagePasses == secondPasses) HARNESS_FAIL(@"the second page did not lay out");
    first.avatarWidth.constant = kWideAvatarWidth;
    UIStackView *stack = first.element.header.stack;
    [stack setNeedsLayout];
    [stack layoutIfNeeded];
    if (first.pagePasses != passes) HARNESS_FAIL(@"the first page laid out again (%lu passes after %lu), so its stack's own pass is not what is checked",
                                                 (unsigned long)first.pagePasses, (unsigned long)passes);
    if (CGRectGetWidth(first.avatar.frame) != kWideAvatarWidth) HARNESS_FAIL(@"the first page's avatar not widened: %@", NSStringFromCGRect(first.avatar.frame));
    checkRow(first, @"the first of two pages, its avatar widened after the second page's pass");
    checkRow(second, @"the second of two pages, after the first one's avatar widened");
    closePage(second);
    closePage(first);
}

// A header that recenters its stack after the stack's own pass at the new width, which lays nothing out, through turns.
static void checkRecenter(CGSize launch, CGSize turned) {
    HarnessHomePage *page = openPage(launch, YES);
    page.element.header.recentersAfterStackPass = YES;
    for (NSUInteger turn = 1; turn <= 2; turn++) {
        CGSize size = turn % 2 ? turned : launch;
        resize(page, size);
        checkRow(page, [NSString stringWithFormat:@"opened at %@, the stack recentered after its pass, turn %lu to %@", NSStringFromCGSize(launch),
                        (unsigned long)turn, NSStringFromCGSize(size)]);
    }
    closePage(page);
}

#pragma mark - New Music Friday

// Spotify's own text (reach-9.2.0-baseline-visible-appearance-only-tree.txt: a Korean account's card and another shelf's
// heading; upstream's English Friday heading).
static NSString *const kKoreanNMFCard = @"New Music Friday Korea. Ella Langley, U2, ATEEZ, Tove Lo, NCT DREAM";
static NSString *const kOtherHeading = @"추억의 명곡";
static NSString *const kFridayHeading = @"It’s New Music Friday!";
// A card of an ordinary shelf.
static NSString *const kOtherCard = @"Daily Mix 1";
// More shelves than the list's first screen shows at kPortrait (834x1194, two 402x233 cells to a row).
static const NSUInteger kScreenfulOfShelves = 14;
// Hues of the pictures' colors (green, blue) and how near the ring's must come.
static const CGFloat kGreenHue = 1.0 / 3, kBlueHue = 2.0 / 3, kHueTolerance = 0.01, kOpacityTolerance = 0.01;
// How long the ring may take to take a color: the sampler's double answers on the next turn of the main queue.
static const CFTimeInterval kColorWait = 5;
// Turns of the main queue after which a settled color must not be read again.
static const NSUInteger kSettledTurns = 10;
// What the sampler's double has been asked, and its answers while held (stubs.m).
extern NSUInteger harnessTintAsks;
extern NSMutableArray<dispatch_block_t> *harnessHeldTints;

// The device's calendar answers the weekday a check asks for (Sunday 1); 0 leaves it the calendar's own.
static NSInteger sg_weekday;
static IMP sg_component;
static NSInteger answerComponent(NSCalendar *self, SEL _cmd, NSCalendarUnit unit, NSDate *date) {
    if (unit == NSCalendarUnitWeekday && sg_weekday) return sg_weekday;
    return ((NSInteger (*)(NSCalendar *, SEL, NSCalendarUnit, NSDate *))sg_component)(self, _cmd, unit, date);
}

static void answerWeekday(NSInteger weekday) {
    if (!sg_component) {
        Method method = class_getInstanceMethod(NSCalendar.currentCalendar.class, @selector(component:fromDate:));
        sg_component = method_setImplementation(method, (IMP)answerComponent);
    }
    sg_weekday = weekday;
}

// The device's calendar starts its days this many days on, so today is a week later for 7; 0 leaves them its own.
static NSInteger sg_daysAhead;
static IMP sg_startOfDay;
static NSDate *answerStartOfDay(NSCalendar *self, SEL _cmd, NSDate *date) {
    NSDate *ahead = sg_daysAhead ? [self dateByAddingUnit:NSCalendarUnitDay value:sg_daysAhead toDate:date options:0] : date;
    return ((NSDate *(*)(NSCalendar *, SEL, NSDate *))sg_startOfDay)(self, _cmd, ahead);
}

static void answerDaysAhead(NSInteger days) {
    if (!sg_startOfDay) {
        Method method = class_getInstanceMethod(NSCalendar.currentCalendar.class, @selector(startOfDayForDate:));
        sg_startOfDay = method_setImplementation(method, (IMP)answerStartOfDay);
    }
    sg_daysAhead = days;
}

static CGFloat hueOf(UIColor *color) {
    CGFloat hue = -1, saturation = 0, brightness = 0, alpha = 0;
    [color getHue:&hue saturation:&saturation brightness:&brightness alpha:&alpha];
    return hue;
}

static UIImage *artwork(UIColor *color, CGSize size) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 2;
    return [[[UIGraphicsImageRenderer alloc] initWithSize:size format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [color setFill];
        [context fillRect:(CGRect){CGPointZero, size}];
    }];
}

static UIImage *picture(UIColor *color) {
    return artwork(color, CGSizeMake(8, 8));
}

// Spotify's picture holder with its image view (10.txt:2280-2286), the one given or a new one with no picture yet.
static UIView *coverHolder(UIImageView *cover) {
    UIView *holder = [[UIView alloc] initWithFrame:CGRectMake(2, 2, kCoverSide, kCoverSide)];
    holder.accessibilityIdentifier = @"Encore.ImageView";
    cover = cover ?: [UIImageView new];
    cover.frame = holder.bounds;
    [holder addSubview:cover];
    return holder;
}

// A shelf heading as Spotify's cell holds it: the heading's button, labelled with it, over Spotify's label with its text.
static void addHeading(UIView *content, NSString *heading) {
    UIView *headingView = [[UIView alloc] initWithFrame:CGRectMake(16, 0, 370, 23)];
    headingView.accessibilityIdentifier = @"Components.UI.SectionHeadingHome";
    UIButton *title = [[_TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton alloc]
                       initWithFrame:headingView.bounds];
    title.accessibilityLabel = heading;
    UILabel *label = [[UILabel alloc] initWithFrame:title.bounds];
    label.text = heading;
    [title addSubview:label];
    [headingView addSubview:title];
    [content addSubview:headingView];
}

@interface HeadingTouch : NSObject
@property (nonatomic, weak) UIView *view;
@end
@implementation HeadingTouch
@end

static void checkPlainHeading(CGFloat height, UIContentSizeCategory category) {
    UIView *heading = [[UIView alloc] initWithFrame:CGRectMake(0, 32, 320, height)];
    heading.accessibilityIdentifier = @"Components.UI.SectionHeadingHome";
    heading.traitOverrides.displayScale = 2;
    heading.traitOverrides.preferredContentSizeCategory = category;
    [host().view addSubview:heading];
    UIButton *button = [[_TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton alloc]
        initWithFrame:heading.bounds];
    [heading addSubview:button];
    UILabel *source = [[UILabel alloc] initWithFrame:button.bounds];
    source.text = @"Recently played";
    source.font = [UIFont systemFontOfSize:17];
    [button addSubview:source];
    [button layoutSubviews];
    [heading layoutIfNeeded];
    UILabel *line = (id)SGFirstView(button, ^BOOL(UIView *view) {
        return [view isKindOfClass:UILabel.class] && view.accessibilityElementsHidden;
    });
    HARNESS_CHECK(line.font.pointSize >= 20 && !line.hidden && line.alpha == 1);
    HARNESS_CHECK(line.bounds.size.height >= line.intrinsicContentSize.height && line.bounds.size.height >= line.font.lineHeight);
    HARNESS_CHECK(!button.clipsToBounds && !heading.clipsToBounds);
    HARNESS_CHECK(fabs(CGRectGetMidY(line.frame) - CGRectGetMidY(source.frame)) <= 0.5);
    [heading removeFromSuperview];
}

static void drainMainQueue(void);

@interface LateHeadingButton : _TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton
@property (nonatomic) BOOL finished;
@end
@implementation LateHeadingButton
- (void)layoutSubviews {
    if (!self.finished) [super layoutSubviews];
}
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {}
@end

static void checkLateHeading(BOOL overline) {
    UIView *heading = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 48)];
    heading.accessibilityIdentifier = @"Components.UI.SectionHeadingHome";
    heading.traitOverrides.displayScale = 2;
    heading.traitOverrides.preferredContentSizeCategory = UIContentSizeCategoryLarge;
    [host().view addSubview:heading];
    LateHeadingButton *button = [[LateHeadingButton alloc] initWithFrame:heading.bounds];
    [heading addSubview:button];
    UIControl *show = [[UIControl alloc] initWithFrame:CGRectMake(276, 0, 44, 48)];
    show.accessibilityIdentifier = @"Components.UI.NavigationButtonHome";
    show.accessibilityLabel = @"Show all";
    __block BOOL opened = NO;
    [show addAction:[UIAction actionWithHandler:^(__unused UIAction *a) { opened = YES; }] forControlEvents:UIControlEventPrimaryActionTriggered];
    [heading addSubview:show];
    UIView *stack = [[UIView alloc] initWithFrame:CGRectMake(56, 0, 264, 48)];
    [button addSubview:stack];
    UILabel *title = [UILabel new], *caption = [UILabel new];
    title.text = @"Artist";
    title.font = [UIFont systemFontOfSize:17];
    caption.text = @"For fans of";
    caption.font = [UIFont systemFontOfSize:11];
    for (UILabel *line in @[title, caption]) {
        UIView *wrapper = [UIView new];
        [wrapper addObserver:button forKeyPath:@"alpha" options:0 context:NULL];
        HARNESS_CHECK([NSStringFromClass(object_getClass(wrapper)) hasPrefix:@"NSKVONotifying_"]);
        [stack addSubview:wrapper];
        [wrapper addSubview:line];
    }
    [button layoutSubviews];
    button.finished = YES;
    drainMainQueue();
    HARNESS_CHECK(title.alpha == 1 && caption.alpha == 1);
    HARNESS_CHECK(!button.accessibilityCustomActions.count);
    title.frame = CGRectMake(0, 0, 160, 21);
    caption.frame = CGRectMake(0, 0, 160, 14);
    drainMainQueue();
    HARNESS_CHECK(title.alpha == 1 && caption.alpha == 1);
    title.superview.frame = CGRectMake(0, overline ? 22 : 4, 160, 21);
    caption.superview.frame = CGRectMake(0, overline ? 3 : 30, 160, 14);
    drainMainQueue();
    HARNESS_CHECK(title.alpha == 0 && caption.alpha == 0);
    UIAccessibilityCustomAction *action = button.accessibilityCustomActions.firstObject;
    HARNESS_CHECK([action.name isEqual:@"Show all"]);
    HARNESS_CHECK(action.actionHandler(action));
    HARNESS_CHECK(opened);
    HARNESS_CHECK(heading.gestureRecognizers.firstObject.enabled);
    [heading layoutIfNeeded];
    UILabel *drawn = nil, *secondary = nil;
    for (UILabel *line in button.subviews) {
        if (![line isKindOfClass:UILabel.class] || !line.accessibilityElementsHidden) continue;
        if ([line.text isEqual:title.text]) drawn = line;
        if ([line.text isEqual:caption.text]) secondary = line;
    }
    HARNESS_CHECK(drawn.font.pointSize == 20 && secondary.bounds.size.height > 0);
    HARNESS_CHECK(CGRectGetMinX(drawn.frame) >= 56 && CGRectGetMinX(secondary.frame) >= 56);
    HARNESS_CHECK(overline ? CGRectGetMaxY(secondary.frame) <= CGRectGetMinY(drawn.frame)
                           : CGRectGetMaxY(drawn.frame) <= CGRectGetMinY(secondary.frame));
    for (UIView *wrapper in stack.subviews) [wrapper removeObserver:button forKeyPath:@"alpha"];
    [heading removeFromSuperview];
}

static void checkShelfHeading(BOOL rtl, UIContentSizeCategory category, BOOL beside, BOOL inlineInfo, CGFloat scale) {
    BOOL ax = UIContentSizeCategoryIsAccessibilityCategory(category);
    CGFloat height = ax ? 72 : 48;
    UIView *heading = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, height)];
    heading.accessibilityIdentifier = @"Components.UI.SectionHeadingHome";
    heading.semanticContentAttribute = rtl ? UISemanticContentAttributeForceRightToLeft : UISemanticContentAttributeForceLeftToRight;
    heading.traitOverrides.displayScale = scale;
    heading.traitOverrides.preferredContentSizeCategory = category;
    [host().view addSubview:heading];
    UIButton *button = [[_TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton alloc]
        initWithFrame:heading.bounds];
    [heading addSubview:button];
    CGFloat line = beside ? height / 2 : ax ? 49 : 33;
    UILabel *over = [[UILabel alloc] initWithFrame:CGRectMake(0, 2, 320, ax ? 24 : 14)];
    over.text = ax ? @"For fans of an artist with a very long name" : @"For fans of";
    over.font = [UIFont systemFontOfSize:ax ? 18 : 11];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 320, ax ? 40 : 21)];
    title.text = ax ? @"A long shelf title that cannot fit on this screen" : @"SongDNA";
    title.font = [UIFont systemFontOfSize:ax ? 30 : 17];
    CGFloat width = inlineInfo ? ceil(title.intrinsicContentSize.width) : 320;
    title.bounds = CGRectMake(0, 0, width, title.bounds.size.height);
    title.center = CGPointMake(rtl ? 320 - width / 2 : width / 2, line);
    if (beside) over.center = CGPointMake(rtl ? 60 : 260, line);
    button.accessibilityLabel = title.text;
    title.accessibilityIdentifier = over.accessibilityIdentifier = @"Encore.Label-internal";
    [button addSubview:over];
    [button addSubview:title];
    CGFloat x = inlineInfo ? width : 276;
    UIButton *info = [[UIButton alloc] initWithFrame:CGRectMake(rtl ? 276 - x : x, height - 44, 44, 44)];
    info.accessibilityIdentifier = @"Encore.Button.Tertiary";
    [heading addSubview:info];
    UIControl *show = [[UIControl alloc] initWithFrame:info.frame];
    show.accessibilityIdentifier = @"Components.UI.NavigationButtonHome";
    show.accessibilityLabel = @"Show all";
    __block BOOL opened = NO;
    [show addAction:[UIAction actionWithHandler:^(__unused UIAction *a) { opened = YES; }] forControlEvents:UIControlEventPrimaryActionTriggered];
    [heading addSubview:show];
    [button layoutSubviews];
    [heading layoutIfNeeded];
    UILabel *drawn = nil, *caption = nil;
    for (UILabel *line in button.subviews) {
        if (![line isKindOfClass:UILabel.class] || !line.accessibilityElementsHidden) continue;
        if ([line.text isEqual:title.text]) drawn = line;
        if ([line.text isEqual:over.text]) caption = line;
    }
    UIView *arrow = SGFirstView(heading, ^BOOL(UIView *v) { return v.superview == heading && [v isKindOfClass:UIImageView.class]; });
    if (ax) HARNESS_CHECK(drawn.font.pointSize > 20);
    else HARNESS_CHECK(drawn.font.pointSize == 20 && (drawn.font.fontDescriptor.symbolicTraits & UIFontDescriptorTraitBold));
    HARNESS_CHECK(drawn.bounds.size.width > 0 && caption.bounds.size.width > 0 && [caption.textColor isEqual:SGRSecondary()]);
    HARNESS_CHECK(!CGRectIntersectsRect(caption.frame, drawn.frame) && !CGRectIntersectsRect(caption.frame, arrow.frame));
    if (beside) HARNESS_CHECK(fabs(CGRectGetMidY(caption.frame) - CGRectGetMidY(drawn.frame)) <= 0.5);
    else HARNESS_CHECK(CGRectGetMaxY(caption.frame) <= CGRectGetMinY(drawn.frame));
    if (!ax) HARNESS_CHECK(drawn.bounds.size.width >= drawn.intrinsicContentSize.width);
    HARNESS_CHECK(CGRectContainsRect(heading.bounds, info.frame));
    if (!inlineInfo) HARNESS_CHECK(info.transform.tx == 0);
    HARNESS_CHECK(arrow.bounds.size.width > 0 && !arrow.hidden && !CGRectIntersectsRect(arrow.frame, drawn.frame));
    for (UIView *part in @[arrow, drawn, caption]) {
        if (!CGRectContainsRect(heading.bounds, part.frame) || CGRectIntersectsRect(info.frame, part.frame))
            HARNESS_FAIL(@"%@ rtl %d beside %d: %@ outside %@ or behind %@", category, rtl, beside, part,
                         NSStringFromCGRect(heading.bounds), NSStringFromCGRect(info.frame));
        if ([part alignmentRectForFrame:part.frame].size.height < floor(part.intrinsicContentSize.height))
            HARNESS_FAIL(@"%@ %@ frame %@ intrinsic %@", category, part, NSStringFromCGRect(part.frame), NSStringFromCGSize(part.intrinsicContentSize));
    }
    HARNESS_CHECK(rtl ? CGRectGetMaxX(arrow.frame) <= CGRectGetMinX(drawn.frame) : CGRectGetMinX(arrow.frame) >= CGRectGetMaxX(drawn.frame));
    HARNESS_CHECK([button.accessibilityLabel isEqual:title.text] && [button.accessibilityCustomActions.firstObject.name isEqual:@"Show all"]);
    HARNESS_CHECK(button.accessibilityCustomActions.count == 1);
    CGPoint infoTap = CGPointMake(CGRectGetMidX(info.frame), CGRectGetMidY(info.frame));
    HARNESS_CHECK([heading hitTest:infoTap withEvent:nil] == info);
    UITapGestureRecognizer *tap = (id)heading.gestureRecognizers.firstObject;
    HeadingTouch *touch = [HeadingTouch new];
    touch.view = info;
    HARNESS_CHECK(![tap.delegate gestureRecognizer:tap shouldReceiveTouch:(id)touch]);
    touch.view = button;
    HARNESS_CHECK([tap.delegate gestureRecognizer:tap shouldReceiveTouch:(id)touch]);
    UIAccessibilityCustomAction *action = button.accessibilityCustomActions.firstObject;
    HARNESS_CHECK(action.actionHandler(action));
    HARNESS_CHECK(opened);
    over.hidden = info.hidden = show.hidden = YES;
    [button layoutSubviews];
    [heading layoutIfNeeded];
    HARNESS_CHECK(arrow.hidden && caption.hidden && over.alpha == 1 && info.transform.tx == 0 && !tap.enabled);
    if (ax) HARNESS_CHECK(drawn.bounds.size.width == 320);
    HARNESS_CHECK(!button.accessibilityCustomActions.count);
    title.text = nil;
    [button layoutSubviews];
    HARNESS_CHECK(drawn.hidden && title.alpha == 1);
    [heading removeFromSuperview];
}

static UIButton *addCard(UIView *content, NSString *identifier, NSString *label, CGRect frame, UIImageView *cover) {
    UIButton *card = [[_TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton alloc] initWithFrame:frame];
    card.accessibilityIdentifier = identifier;
    card.accessibilityLabel = label;
    [card addSubview:coverHolder(cover)];
    [content addSubview:card];
    return card;
}

// A shelf as Spotify's cell holds it: its heading, then a card with its cover in its holder, which has no picture yet for
// nil.
static HarnessCellContent shelf(NSString *heading, NSString *card, UIImage *cover) {
    return ^(UIView *content) {
        addHeading(content, heading);
        UIImageView *coverView = [UIImageView new];
        coverView.image = cover;
        addCard(content, @"Components.UI.HomeCard", card, CGRectMake(16, kCardTop, kCardWidth, kCardHeight), coverView);
    };
}

// The same card in the large shelf or an ordinary shelf.
static HarnessCellContent cardShelf(NSString *heading, NSString *card, CGFloat width, BOOL topPicks, UIImageView *cover) {
    return ^(UIView *content) {
        UIView *shelfView = topPicks ? harnessTopPicksShelf(content.bounds) : content;
        if (topPicks) [content addSubview:shelfView];
        addHeading(shelfView, heading);
        addCard(shelfView, @"Components.UI.HomeCard", card, CGRectMake(16, kCardTop, width, topPicks ? width + 76 : kCardHeight), cover);
    };
}

// A row of the shortcuts holding the image view given in its one tile.
static HarnessCellContent tileRow(NSString *tile, UIImageView *cover) {
    return ^(UIView *content) {
        addCard(content, @"Shortcut.Card.Home", tile, CGRectMake(16, 0, kTileWidth, kTileHeight), cover);
    };
}

// The Music filter's full-bleed banner, its picture labelled as Spotify labels it.
static HarnessCellContent banner(UIImage *picture) {
    return ^(UIView *content) {
        UIView *bannerView = [[_TtC19Discovery_BannerKit26FullBleedBannerElementView alloc] initWithFrame:content.bounds];
        UIImageView *image = [[UIImageView alloc] initWithFrame:bannerView.bounds];
        if (SGBelowiOS26()) {
            image.accessibilityLabel = @"새 음악";
            content.backgroundColor = bannerView.backgroundColor = UIColor.blackColor;
            content.opaque = bannerView.opaque = YES;
        } else image.accessibilityLabel = @"New Music Friday";
        image.image = picture;
        [bannerView addSubview:image];
        [content addSubview:bannerView];
    };
}

// Every turn of the main queue queued so far has run (the page's reading of its feed, the sampler's answer).
static void drainMainQueue(void) {
    for (NSUInteger round = 0; round < 2; round++) {
        __block BOOL ran = NO;
        dispatch_async(dispatch_get_main_queue(), ^{ ran = YES; });
        waitFor(@"the main queue to drain", ^BOOL { return ran; });
    }
}

static void arrive(HarnessHomePage *page, NSArray<HarnessCellContent> *items) {
    [page arriveFeedWithItems:items];
    [page.view layoutIfNeeded];
    drainMainQueue();
}

// The ring on the pill, when it shows.
static CALayer *shownRing(HarnessHomePage *page) {
    UIView *glass = objc_getAssociatedObject(page.element.header, &kGlassKey);
    CALayer *ring = objc_getAssociatedObject(glass, &kFridayKey);
    return ring.superlayer == glass.layer && !ring.hidden ? ring : nil;
}

static CGFloat ringHue(CALayer *ring) {
    CAGradientLayer *colors = (CAGradientLayer *)ring.sublayers.firstObject;
    return hueOf([UIColor colorWithCGColor:(CGColorRef)colors.colors.firstObject]);
}

// The ring shows, in this hue (its sweep's first stop) once the picture's color has been read.
static void expectRing(HarnessHomePage *page, CGFloat hue, NSString *when) {
    CFTimeInterval deadline = CACurrentMediaTime() + kColorWait;
    while (!shownRing(page) || fabs(ringHue(shownRing(page)) - hue) > kHueTolerance) {
        if (CACurrentMediaTime() >= deadline) {
            CALayer *ring = shownRing(page);
            if (!ring) HARNESS_FAIL(@"%@: no ring on a Friday", when);
            HARNESS_FAIL(@"%@: the ring shows hue %.3f, not %.3f", when, ringHue(ring), hue);
        }
        CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.05, true);
    }
    sg_checks++;
}

static void expectNoRing(HarnessHomePage *page, NSString *when) {
    if (shownRing(page)) HARNESS_FAIL(@"%@: the ring shows on another day than Friday", when);
    sg_checks++;
}

// The ring shows in this hue now, with no turn of the run loop for a pass, a picture or the sampler's answer.
static void expectRingNow(HarnessHomePage *page, CGFloat hue, NSString *when) {
    CALayer *ring = shownRing(page);
    if (!ring) HARNESS_FAIL(@"%@: no ring on a Friday", when);
    if (fabs(ringHue(ring) - hue) > kHueTolerance) HARNESS_FAIL(@"%@: the ring shows hue %.3f, not %.3f", when, ringHue(ring), hue);
    sg_checks++;
}

static void expectNoAsks(NSUInteger asks, NSString *when) {
    if (harnessTintAsks != asks) HARNESS_FAIL(@"%@: a color asked for %lu times", when, (unsigned long)(harnessTintAsks - asks));
    sg_checks++;
}

// The first image view in the page's list for which `match` holds.
static UIImageView *imageIn(HarnessHomePage *page, BOOL (^match)(UIImageView *view)) {
    __block UIImageView *found = nil;
    SGForEachView(page.feedList, ^(UIView *view) {
        if (!found && [view isKindOfClass:UIImageView.class] && match((UIImageView *)view)) found = (UIImageView *)view;
    });
    return found;
}

// Spotify's cover of the card in the page's list, and the banner's picture.
static UIImageView *coverIn(HarnessHomePage *page) {
    return imageIn(page, ^BOOL(UIImageView *view) { return [view.superview.accessibilityIdentifier isEqualToString:@"Encore.ImageView"]; });
}

static UIImageView *bannerIn(HarnessHomePage *page) {
    return imageIn(page, ^BOOL(UIImageView *view) { return [view.superview isKindOfClass:_TtC19Discovery_BannerKit26FullBleedBannerElementView.class]; });
}

// Spotify giving the shelf heading in the page's list new text, as a cell keeps its place for another shelf: its
// button's label and accessibility label change and the button lays out in the list's pass, none of the page's.
static void retitleShelf(HarnessHomePage *page, NSString *heading) {
    __block UIButton *button = nil;
    SGForEachView(page.feedList, ^(UIView *view) {
        if (!button && [view isKindOfClass:UIButton.class] && [view.superview.accessibilityIdentifier isEqualToString:@"Components.UI.SectionHeadingHome"]) button = (UIButton *)view;
    });
    button.accessibilityLabel = heading;
    // Spotify's label, not the one HomeHeadings.x draws over it (hidden from VoiceOver).
    for (UIView *sub in button.subviews) {
        if ([sub isKindOfClass:UILabel.class] && !sub.accessibilityElementsHidden) ((UILabel *)sub).text = heading;
    }
    [button setNeedsLayout];
    [page.feedList layoutIfNeeded];
}

static void scrollTitle(HarnessHomePage *page, CGFloat share) {
    UILabel *title = objc_getAssociatedObject(page.element.header, &kTitleKey);
    UIScrollView *list = page.feedList;
    list.contentOffset = CGPointMake(0, title.bounds.size.height * share - list.adjustedContentInset.top);
}

API_AVAILABLE(ios(26.0))
static void expectTitleEdge(UIView *header, UIScrollView *feed) {
    NSUInteger count = 0;
    for (id interaction in header.interactions) {
        if (![interaction isKindOfClass:UIScrollEdgeElementContainerInteraction.class]) continue;
        UIScrollEdgeElementContainerInteraction *edge = interaction;
        HARNESS_CHECK(edge.edge == UIRectEdgeTop && edge.scrollView == feed);
        count++;
    }
    HARNESS_CHECK(count == (feed ? 1 : 0));
    if (feed) HARNESS_CHECK(feed.topEdgeEffect.style == UIScrollEdgeEffectStyle.softStyle);
}

@interface HarnessScrollingFeed : UICollectionView
@property BOOL flinging;
@end
@implementation HarnessScrollingFeed
- (BOOL)isDecelerating { return self.flinging || super.isDecelerating; }
@end

static void checkFeedIndicator(void) {
    HarnessHomePage *page = openPage(CGSizeMake(390, 800), YES);
    HarnessScrollingFeed *list = [[HarnessScrollingFeed alloc] initWithFrame:page.feed.view.bounds
                                                     collectionViewLayout:[UICollectionViewFlowLayout new]];
    list.traitOverrides.displayScale = 3;
    list.verticalScrollIndicatorInsets = UIEdgeInsetsMake(12, 0, 8, 0);
    [page.feed.view addSubview:list];
    for (NSNumber *right in @[@0, @350, @0]) {
        page.feed.additionalSafeAreaInsets = UIEdgeInsetsMake(40, 0, 90, right.doubleValue);
        [page.feed.view setNeedsLayout];
        [page.feed.view layoutIfNeeded];
        HARNESS_CHECK(list.safeAreaInsets.right == right.doubleValue);
        list.contentSize = CGSizeMake(390, 3200);
        [list flashScrollIndicators];
        [list layoutIfNeeded];
        UIView *track = nil;
        for (UIView *view in list.subviews) {
            if ([view isKindOfClass:NSClassFromString(@"_UIScrollerImpContainerView")] &&
                view.bounds.size.height > view.bounds.size.width) track = view;
        }
        HARNESS_CHECK(track && CGRectGetMaxX(track.frame) == 390);
        HARNESS_CHECK(UIEdgeInsetsEqualToEdgeInsets(list.verticalScrollIndicatorInsets, UIEdgeInsetsMake(52, 0, 98, 0)));
    }
    // Catalyst exposes the track, not the iOS thumb. Supply the two frames UIKit
    // proposes at the same offset before and after a shelf estimate changes.
    UIView *thumb = [UIView new];
    [list addSubview:thumb];
    list.flinging = YES;
    list.contentSize = CGSizeMake(390, 3200);
    list.contentOffset = CGPointMake(0, 800);
    CGRect initial = CGRectMake(384, 1020, 3, 140);
    SGRPageIndicatorFrame(thumb, initial);
    list.contentSize = CGSizeMake(390, 4000);
    CGRect resized = CGRectMake(384, 984, 3, 112);
    HARNESS_CHECK(CGRectEqualToRect(SGRPageIndicatorFrame(thumb, resized), initial));
    closePage(page);
}

@interface HarnessPillTheme : NSObject
@property UIUserInterfaceStyle style;
@end
@implementation HarnessPillTheme
- (UIColor *)glass { return self.style == UIUserInterfaceStyleDark ? UIColor.blackColor : UIColor.cyanColor; }
@end

static HarnessPillTheme *pillTheme;
static SGRThemePalette *themeForPill(UIView *view) {
    return [view isKindOfClass:SGRHomeGlassHolder.class] ? (id)pillTheme : nil;
}

static UIControl *filterChip(NSString *identifier, NSString *title, NSMutableArray *actions) {
    UIControl *chip = [UIControl new];
    chip.accessibilityIdentifier = identifier;
    chip.accessibilityLabel = title;
    [chip addAction:[UIAction actionWithHandler:^(UIAction *action) {
        [actions addObject:title];
    }] forControlEvents:UIControlEventPrimaryActionTriggered];
    return chip;
}

static UIAction *filterAction(NSString *title) {
    UIMenu *filters = (id)menuElements().firstObject;
    HARNESS_CHECK(filters.children.count == 3);
    for (UIAction *action in filters.children) if ([action.title isEqual:title]) return action;
    HARNESS_FAIL(@"Missing Home filter %@", title);
}

static void checkRadioShelf(void) {
    HarnessHomePage *page = openPage(kPortrait, NO);
    page.view.traitOverrides.displayScale = 3;
    [page arriveFeedWithItems:@[]];
    [page.view layoutIfNeeded];
    UICollectionView *list = page.feedList;
    CGFloat initial = list.contentInset.top;
    SGSetInt(SGRKeyRadioPlacement, SGRRadioHome);
    [NSNotificationCenter.defaultCenter postNotificationName:SGRRadioPlacementChanged object:nil];
    UIView *shelf = SGFirstView(list, ^BOOL(UIView *view) { return [view.accessibilityIdentifier isEqual:@"radio.shelf"]; });
    HARNESS_CHECK(shelf.window && CGRectGetMaxY(shelf.frame) == 0 && shelf.bounds.size.width == list.bounds.size.width);
    HARNESS_CHECK(list.contentInset.top == initial + 180);
    SGSetInt(SGRKeyRadioPlacement, SGRRadioTab);
    [NSNotificationCenter.defaultCenter postNotificationName:SGRRadioPlacementChanged object:nil];
    HARNESS_CHECK(!shelf.superview && list.contentInset.top == initial);
    for (Class controller in @[_TtC16Home_EvoPageImpl39HomeIAEvoLoadableResourceViewController.class,
                               _TtC16Home_EvoPageImpl33EvoLoadableResourceViewController.class]) {
        arrive(page, @[]);
        HARNESS_CHECK(page.feed.class == controller && page.feedList.contentInset.top == initial);
    }
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyRadioPlacement];
    closePage(page);
}

@interface _TtC14Home_PillUIKit14PillScrollView : UIScrollView
@end
@implementation _TtC14Home_PillUIKit14PillScrollView
@end

@interface _TtC11RiveRuntime13RiveViewModel : NSObject
@property (nonatomic) BOOL playing;
@end
@implementation _TtC11RiveRuntime13RiveViewModel
- (void)pause { self.playing = NO; }
- (void)playerWithPlayedWithModel:(id)model { self.playing = YES; }
@end

__attribute__((objc_runtime_name("RiveRuntime.RiveView")))
@interface HarnessChipPicture : UIView
@property (nonatomic, strong) _TtC11RiveRuntime13RiveViewModel *playerDelegate;
@property (nonatomic) BOOL paused;
@end
@implementation HarnessChipPicture
@end

static HarnessChipPicture *playingPicture(UIView *parent) {
    HarnessChipPicture *picture = [HarnessChipPicture new];
    picture.playerDelegate = [_TtC11RiveRuntime13RiveViewModel new];
    picture.playerDelegate.playing = YES;
    [parent addSubview:picture];
    return picture;
}

static void checkHiddenPills(void) {
    HarnessHomePage *page = openPage(kPortrait, YES);
    UIStackView *stack = page.element.header.stack;
    UIView *host = [UIView new];
    UIView *row = [_TtC14Home_PillUIKit14PillScrollView new];
    [host addSubview:row];
    HarnessChipPicture *chip = playingPicture(row);
    HarnessChipPicture *avatar = playingPicture(page.avatar);
    HarnessChipPicture *other = playingPicture(host);
    [stack addArrangedSubview:host];
    layoutHeader(page);
    HARNESS_CHECK(host.window && host.alpha == 0 && chip.paused && !chip.playerDelegate.playing);

    chip.paused = NO;
    [chip.playerDelegate playerWithPlayedWithModel:nil];
    HARNESS_CHECK(chip.playerDelegate.playing);
    drainMainQueue();
    HARNESS_CHECK(chip.paused && !chip.playerDelegate.playing);
    HARNESS_CHECK(avatar.playerDelegate.playing && !avatar.paused && other.playerDelegate.playing && !other.paused);

    chip.paused = NO;
    [chip.playerDelegate playerWithPlayedWithModel:nil];
    [page.view addSubview:row];
    drainMainQueue();
    HARNESS_CHECK(row.window && chip.playerDelegate.playing && !chip.paused);
    [host addSubview:row];
    [chip.playerDelegate playerWithPlayedWithModel:nil];
    closePage(page);
    drainMainQueue();
    HARNESS_CHECK(!row.window && chip.playerDelegate.playing && !chip.paused);
}

static void checkQuickFollowing(void) {
    HarnessHomePage *page = openPage(kPortrait, YES);
    HarnessHomeHeaderView *header = page.element.header;
    UIStackView *stack = header.stack;
    SGRHomePillButtons *buttons = buttonsIn(header);
    NSMutableArray *actions = [NSMutableArray array];
    UIControl *all = filterChip(@"home-feed-default", @"All", actions);
    UIControl *music = filterChip(@"home-feed-music-chip", @"Music", actions);
    UIControl *following = filterChip(@"home-feed-music-following-chip", @"Abonnements", actions);
    [stack addSubview:all];
    [stack addSubview:music];
    all.selected = YES;
    HARNESS_CHECK(!buttons.following && buttons.bounds.size.width == 94);
    [filterAction(SGL(@"settings.home.following", @"Following")) performWithSender:buttons.filter target:nil];
    HARNESS_CHECK([actions isEqual:@[@"Music"]]);
    all.selected = NO;
    music.selected = YES;
    [stack addSubview:following];
    [stack setNeedsLayout];
    [stack layoutIfNeeded];
    drainMainQueue();
    HARNESS_CHECK([actions isEqual:(@[@"Music", @"Abonnements"])]);
    HARNESS_CHECK(filterAction(@"Abonnements").state == UIMenuElementStateOff);
    following.selected = YES;
    HARNESS_CHECK(filterAction(@"Abonnements").state == UIMenuElementStateOn);

    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setBool:YES forKey:SGRKeyHomeFollowingButton];
    waitFor(@"live Following button", ^BOOL { return buttons.following.selected; });
    HARNESS_CHECK([buttons.following.accessibilityLabel isEqual:@"Abonnements"]);
    HARNESS_CHECK(buttons.bounds.size.width == 138 && CGRectGetMaxX(buttons.filter.frame) == CGRectGetMinX(buttons.following.frame));
    HARNESS_CHECK([buttons hitTest:buttons.following.center withEvent:nil] == buttons.following);
    header.exclusions = UIEdgeInsetsMake(0, 59, 0, 0);
    header.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
    [header setNeedsLayout];
    [header layoutIfNeeded];
    HARNESS_CHECK(CGRectGetMaxX(buttons.following.frame) == CGRectGetMinX(buttons.filter.frame));
    [buttons.following sendActionsForControlEvents:UIControlEventPrimaryActionTriggered];
    [buttons.following sendActionsForControlEvents:UIControlEventPrimaryActionTriggered];
    HARNESS_CHECK([actions isEqual:(@[@"Music", @"Abonnements", @"All"])]);
    all.selected = YES;
    [header setNeedsLayout];
    [header layoutIfNeeded];
    HARNESS_CHECK(!buttons.following.selected);
    following.selected = music.selected = NO;
    [actions removeAllObjects];
    [buttons.following sendActionsForControlEvents:UIControlEventPrimaryActionTriggered];
    [buttons.following sendActionsForControlEvents:UIControlEventPrimaryActionTriggered];
    [stack setNeedsLayout];
    [stack layoutIfNeeded];
    drainMainQueue();
    HARNESS_CHECK([actions isEqual:@[@"Music"]]);
    all.selected = NO;
    music.selected = YES;
    [stack setNeedsLayout];
    [stack layoutIfNeeded];
    drainMainQueue();
    [buttons.following sendActionsForControlEvents:UIControlEventPrimaryActionTriggered];
    HARNESS_CHECK([actions isEqual:(@[@"Music", @"Abonnements"])]);
    [filterAction(@"All") performWithSender:buttons.filter target:nil];
    music.selected = NO;
    all.selected = YES;
    [following removeFromSuperview];
    [header setNeedsLayout];
    [header layoutIfNeeded];
    HARNESS_CHECK(!buttons.following.selected);

    for (NSNumber *timeout in @[@NO, @YES]) {
        [actions removeAllObjects];
        [buttons.following sendActionsForControlEvents:UIControlEventPrimaryActionTriggered];
        HARNESS_CHECK([actions isEqual:@[@"Music"]]);
        if (timeout.boolValue) clockAdvance = 10;
        else [filterAction(@"All") performWithSender:buttons.filter target:nil];
        [stack addSubview:following];
        [header setNeedsLayout];
        [header layoutIfNeeded];
        drainMainQueue();
        HARNESS_CHECK([actions isEqual:(timeout.boolValue ? @[@"Music"] : @[@"Music", @"All"])]);
        [following removeFromSuperview];
        clockAdvance = 0;
    }
    [defaults removeObjectForKey:SGRKeyHomeFollowingButton];
    waitFor(@"original pill restored", ^BOOL { return !buttons.following && buttons.bounds.size.width == 94; });
    closePage(page);
    puts("[harness] PASS quick Following, cancellation, timeout and live LTR/RTL pill");
}

static void checkScrollPill(BOOL pinned) {
    HarnessHomePage *page = openPage(kPortrait, NO);
    arrive(page, @[]);
    UIView *header = page.element.header;
    UIView *holder = objc_getAssociatedObject(header, &kGlassKey);
    UIView *pane = holder.subviews.firstObject;
    SGRHomePillButtons *buttons = buttonsIn(header);
    HARNESS_CHECK(pane && !pane.hidden && !holder.hidden);
    scrollTitle(page, 2);
    if (pinned) {
        HARNESS_CHECK(!pane.hidden && !holder.hidden && buttons.alpha == 1 && page.avatar.alpha == 1);
        closePage(page);
        return;
    }
    HARNESS_CHECK(pane.hidden && buttons.alpha == 0 && page.avatar.alpha == 0);
    HarnessHomeHeaderView *replacement = [HarnessHomeHeaderView new];
    replacement.frame = header.frame;
    replacement.stack = page.element.header.stack;
    [replacement addSubview:replacement.stack];
    [header removeFromSuperview];
    page.element.header = replacement;
    [page.element addSubview:replacement];
    [page viewDidLayoutSubviews];
    holder = objc_getAssociatedObject(replacement, &kGlassKey);
    buttons = buttonsIn(replacement);
    HARNESS_CHECK(holder.subviews.firstObject.hidden && buttons.alpha == 0);
    SGRThemeForView = themeForPill;
    for (NSNumber *style in @[@(UIUserInterfaceStyleDark), @(UIUserInterfaceStyleLight)]) {
        pillTheme = [HarnessPillTheme new];
        pillTheme.style = style.integerValue;
        [page viewDidLayoutSubviews];
        UIVisualEffectView *glass = (id)holder.subviews.firstObject;
        HARNESS_CHECK(glass.hidden && !glass.effect && CGColorGetAlpha(glass.contentView.backgroundColor.CGColor) == 0);
        scrollTitle(page, 0);
        HARNESS_CHECK(!glass.hidden && CGColorGetAlpha(glass.contentView.backgroundColor.CGColor) > 0);
        SGRGlassGroupMenuOpened(buttons.filter, nil);
        HARNESS_CHECK(holder.hidden);
        scrollTitle(page, 0.25);
        scrollTitle(page, 0.75);
        HARNESS_CHECK(holder.hidden && !glass.effect);
        scrollTitle(page, 1);
        SGRGlassGroupMenuClosed(buttons.filter);
        HARNESS_CHECK(!holder.hidden && glass.hidden && page.avatar.alpha == 0);
    }
    SGRThemeForView = NULL;
    pillTheme = nil;
    [page viewDidLayoutSubviews];
    HARNESS_CHECK(holder.subviews.firstObject.hidden);
    scrollTitle(page, 0);
    HARNESS_CHECK(!holder.subviews.firstObject.hidden && buttons.alpha == 1 && page.avatar.alpha == 1);
    closePage(page);
}

static void checkCompactTitleEdge(void) {
    if (@available(iOS 26.0, *)) {
        HarnessHomePage *page = openPage(kPortrait, NO);
        UIView *header = page.element.header;
        arrive(page, @[]);
        expectTitleEdge(header, nil);
        scrollTitle(page, 1);
        expectTitleEdge(header, page.feedList);
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        id saved = [defaults objectForKey:SGRKeyPageTitleWhenScrolled];
        SGSetEnabled(SGRKeyPageTitleWhenScrolled, NO);
        drainMainQueue();
        [defaults setObject:saved forKey:SGRKeyPageTitleWhenScrolled];
        expectTitleEdge(header, nil);
        drainMainQueue();
        expectTitleEdge(header, page.feedList);
        [page overlayFeedWithItems:nil];
        drainMainQueue();
        expectTitleEdge(header, nil);
        [page replaceListWithItems:@[]];
        scrollTitle(page, 1);
        expectTitleEdge(header, page.feedList);
        scrollTitle(page, 0);
        expectTitleEdge(header, nil);
        closePage(page);
    }
}

// The ring at the title's opacity, which has faded to the given alpha.
static void expectRingFaded(HarnessHomePage *page, CGFloat alpha, NSString *when) {
    UILabel *title = objc_getAssociatedObject(page.element.header, &kTitleKey);
    CALayer *ring = shownRing(page);
    if (fabs(title.alpha - alpha) > kOpacityTolerance || fabs(ring.opacity - title.alpha) > kOpacityTolerance) {
        HARNESS_FAIL(@"%@: ring opacity %.3f, title alpha %.3f", when, ring.opacity, title.alpha);
    }
    sg_checks++;
}

// The palette's first stop (HomeHeader.x, fridayColors).
static CGFloat pinkHue(void) {
    return hueOf([UIColor colorWithRed:1 green:0.36 blue:0.72 alpha:1]);
}

// The ring shows on a Friday only, whatever the feed. Its color is the New Music Friday banner's picture's, else the
// card cover's under the Friday shelf heading (not the card's in an ordinary shelf), else the palette's pinks. A picture
// landing after layout colors it as it lands, whatever the title's fade; a new picture in the same place takes over and
// one with no bitmap gives the place up, while an answer for a picture no longer shown changes nothing; two with no
// bitmap leave the pinks for good; a new Home starts with the pinks, and so does the same page the next Friday.
static void checkFriday(void) {
    answerWeekday(5);
    HarnessHomePage *page = openPage(kPortrait, NO);
    arrive(page, @[shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.greenColor))]);
    expectNoRing(page, @"a Thursday with the Friday shelf");

    // Friday comes to a header laid out already: the next pass of the page lays the ring out, as midnight's would.
    answerWeekday(6);
    [page.view setNeedsLayout];
    [page.view layoutIfNeeded];
    arrive(page, @[shelf(kOtherHeading, kKoreanNMFCard, picture(UIColor.greenColor))]);
    expectRing(page, pinkHue(), @"the card in an ordinary shelf");

    arrive(page, @[shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.greenColor))]);
    expectRing(page, kGreenHue, @"the Friday shelf");
    scrollTitle(page, 0.5);
    expectRingFaded(page, 0.5, @"scrolled half the title's height");
    scrollTitle(page, 0);

    arrive(page, @[banner(picture(UIColor.blueColor)), shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.greenColor))]);
    expectRing(page, kBlueHue, @"the banner over the Friday shelf");
    bannerIn(page).image = [UIImage new];
    expectRing(page, kGreenHue, @"the banner's picture replaced by one with no bitmap, over the Friday shelf");

    arrive(page, @[shelf(kFridayHeading, kKoreanNMFCard, nil)]);
    expectRing(page, pinkHue(), @"the Friday shelf before its cover lands");
    scrollTitle(page, 0.5);
    UIImageView *cover = coverIn(page);
    cover.image = picture(UIColor.greenColor);
    expectRing(page, kGreenHue, @"the Friday shelf's cover landing with no layout after it, the title half faded");
    expectRingFaded(page, 0.5, @"the cover's color come with the title half faded");
    scrollTitle(page, 0);
    cover.image = [UIImage new];
    expectRing(page, pinkHue(), @"the same cover given a picture with no bitmap");
    cover.image = picture(UIColor.greenColor);
    expectRing(page, kGreenHue, @"the same cover given a picture with a color again");

    harnessHeldTints = [NSMutableArray array];
    cover.image = picture(UIColor.blueColor);
    expectRingNow(page, pinkHue(), @"the cover's next picture being read, its color not come");
    cover.image = picture(UIColor.greenColor);
    NSArray<dispatch_block_t> *answers = harnessHeldTints;
    harnessHeldTints = nil;
    if (answers.count != 2) HARNESS_FAIL(@"two pictures in turn on the cover asked for %lu colors", (unsigned long)answers.count);
    answers[1]();
    answers[0]();
    expectRingNow(page, kGreenHue, @"the answer for the cover's earlier picture coming after its later one's");

    // A picture with no bitmap in place of one still being read: the ring gives the cover's color up at once, and the
    // first picture's answer, coming after, does not bring its color back.
    harnessHeldTints = [NSMutableArray array];
    cover.image = picture(UIColor.blueColor);
    cover.image = [UIImage new];
    expectRingNow(page, pinkHue(), @"the cover's picture, still being read, replaced by one with no bitmap");
    answers = harnessHeldTints;
    harnessHeldTints = nil;
    if (answers.count != 2) HARNESS_FAIL(@"two pictures in turn on the cover asked for %lu colors", (unsigned long)answers.count);
    answers[0]();
    expectRingNow(page, pinkHue(), @"the answer for the replaced picture coming after the one with no bitmap");
    answers[1]();
    cover.image = picture(UIColor.greenColor);
    expectRing(page, kGreenHue, @"the cover given a picture with a color after one with none");

    // A cell loading its cover again has none for a moment; the color stays. A week on, the page with no artwork read
    // that Friday has the pinks.
    cover.image = nil;
    drainMainQueue();
    expectRingNow(page, kGreenHue, @"the Friday shelf's cover emptied");
    answerDaysAhead(7);
    [page.view setNeedsLayout];
    [page.view layoutIfNeeded];
    expectRingNow(page, pinkHue(), @"the same page the next Friday, with no artwork on it");
    answerDaysAhead(0);

    arrive(page, @[banner([UIImage new]), shelf(kFridayHeading, kKoreanNMFCard, [UIImage new])]);
    expectRing(page, pinkHue(), @"a banner and a cover with no bitmap");
    NSUInteger asks = harnessTintAsks;
    for (NSUInteger turn = 0; turn < kSettledTurns; turn++) drainMainQueue();
    expectNoAsks(asks, @"two pictures with no color, settled");
    expectRing(page, pinkHue(), @"a banner and a cover with no bitmap, settled");

    arrive(page, @[banner([UIImage new]), shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.greenColor))]);
    expectRing(page, kGreenHue, @"a banner with no color over the Friday shelf");
    closePage(page);

    HarnessHomePage *next = openPage(kPortrait, NO);
    expectRing(next, pinkHue(), @"a new Home after one in the Friday shelf's color");
    closePage(next);
    answerWeekday(0);
}

// Two Homes open at once, A's page green and B's blue, B's controller laying out last: each pill's ring wears its own
// Home's page's color through a pass of A's stack alone. A page view going to another Home (Spotify swaps a Home's page
// views) takes its color there as that Home's header follows it, with no pass of the page, scroll, picture or answer.
static void checkFridayHomes(void) {
    answerWeekday(6);
    HarnessHomePage *a = openPage(kPortrait, NO);
    arrive(a, @[shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.greenColor))]);
    expectRing(a, kGreenHue, @"Home A");
    HarnessHomePage *b = openPage(kPortrait, NO);
    arrive(b, @[shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.blueColor))]);
    expectRing(b, kBlueHue, @"Home B");
    [b.view setNeedsLayout];
    [b.view layoutIfNeeded];

    NSUInteger passes = a.pagePasses, asks = harnessTintAsks;
    UIView *glass = objc_getAssociatedObject(a.element.header, &kGlassKey);
    CGFloat pillWidth = glass.bounds.size.width;
    a.avatarWidth.constant = kWideAvatarWidth;
    UIStackView *stack = a.element.header.stack;
    [stack setNeedsLayout];
    [stack layoutIfNeeded];
    if (a.pagePasses != passes) HARNESS_FAIL(@"Home A laid out again, so its stack's own pass is not what is checked");
    if (glass.bounds.size.width == pillWidth) HARNESS_FAIL(@"Home A's pill kept its width %.1f with its avatar widened", pillWidth);
    expectRingNow(a, kGreenHue, @"Home A's pill resized by its stack's pass after B's");
    expectRingNow(b, kBlueHue, @"Home B after A's pill resized");

    UIViewController *aFeed = a.feed, *bFeed = b.feed;
    NSUInteger feedPasses = sg_feedPasses;
    [a showFeed:bFeed];
    layoutHeader(a);
    if (sg_feedPasses != feedPasses) HARNESS_FAIL(@"a page laid out as B's page view went to A");
    expectRingNow(a, kBlueHue, @"Home A's header following B's page view, sampled in B");
    [a.view setNeedsLayout];
    [a.view layoutIfNeeded];
    expectRingNow(a, kBlueHue, @"Home A laid out with B's page view");
    [a showFeed:aFeed];
    [a.view setNeedsLayout];
    [a.view layoutIfNeeded];
    expectRingNow(a, kGreenHue, @"Home A with its own page view again");
    [b showFeed:bFeed];
    [b.view setNeedsLayout];
    [b.view layoutIfNeeded];
    expectRingNow(b, kBlueHue, @"Home B with its own page view again");
    expectNoAsks(asks, @"page views moved between Homes");
    closePage(b);
    closePage(a);
    answerWeekday(0);
}

extern __weak UIView *harnessSettledPlayerField;
static void checkCoveredShortcut(void) {
    HarnessHomePage *page = openPage(kPortrait, NO);
    UIImageView *cover = [UIImageView new];
    arrive(page, @[tileRow(kOtherCard, cover)]);
    UIView *tile = cover.superview.superview;
    UIView *indicator = [[_TtC11Home_ECMKit36ShortcutCardHomePlayingIndicatorView alloc] initWithFrame:CGRectMake(0, 0, 12, 12)];
    [tile addSubview:indicator];
    UIView *field = [[UIView alloc] initWithFrame:tile.window.bounds];
    [tile.window addSubview:field];
    void (^settlePlayer)(UIView *) = ^(UIView *player) {
        harnessSettledPlayerField = player;
        [NSNotificationCenter.defaultCenter postNotificationName:SGRPlayerVisibilityDidChangeNotification object:nil];
    };
    settlePlayer(field);
    HARNESS_CHECK(indicator.layer.speed == 0);
    UIView *replacement = [_TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton new];
    replacement.accessibilityIdentifier = @"Shortcut.Card.Home";
    [replacement addSubview:indicator];
    HARNESS_CHECK(indicator.layer.speed == 1);
    [tile addSubview:replacement];
    HARNESS_CHECK(indicator.layer.speed == 0);
    settlePlayer(nil);
    HARNESS_CHECK(indicator.layer.speed == 1);
    indicator.layer.speed = 0;
    settlePlayer(field);
    settlePlayer(nil);
    HARNESS_CHECK(indicator.layer.speed == 0);
    [field removeFromSuperview];
    closePage(page);
}

static void checkCardReuse(void) {
    UIView *shelf = harnessTopPicksShelf(CGRectMake(0, 0, 320, 300));
    UIImageView *source = [UIImageView new];
    UIButton *card = addCard(shelf, @"Components.UI.HomeCard", @"Mix", CGRectMake(0, 0, 192, 268), source);
    NSMutableArray<UILabel *> *native = [NSMutableArray array];
    for (NSUInteger i = 0; i < 3; i++) {
        UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(0, 192 + i * 20, 192, 20)];
        [card addSubview:label];
        [native addObject:label];
    }
    NSArray<UILabel *> *(^show)(NSArray<NSString *> *, NSArray<NSString *> *) = ^NSArray *(NSArray<NSString *> *lines, NSArray<NSString *> *expected) {
        for (NSUInteger i = 0; i < native.count; i++) native[i].text = i < lines.count ? lines[i] : nil;
        HARNESS_CHECK(SGRHomeStyleLargeCard(card));
        NSMutableArray *shown = [NSMutableArray array];
        for (UIView *view in card.subviews) {
            if (![view isKindOfClass:UILabel.class] || !view.alpha || !((UILabel *)view).text.length) continue;
            HARNESS_CHECK(CGRectContainsRect(card.bounds, view.frame) && !view.hidden && !CGRectIsEmpty(view.frame));
            [shown addObject:view];
        }
        HARNESS_CHECK([[shown valueForKey:@"text"] isEqual:(expected ?: lines)]);
        return shown;
    };
    extern __weak UIImage *harnessPaletteImage;
    source.image = artwork(UIColor.redColor, CGSizeMake(200, 200));
    harnessPaletteImage = source.image;
    NSArray<UILabel *> *album = show(@[@"Night", @"Album • Dawn"], nil);
    UIImageView *copy = harnessTopPicksCopy(card);
    HARNESS_CHECK(CGRectGetHeight(copy.frame) == 192 && CGRectGetMinY(album.firstObject.frame) >= 192);
    HARNESS_CHECK(album.firstObject.font.fontDescriptor.symbolicTraits & UIFontDescriptorTraitBold);
    waitFor(@"the red cover's palette", ^BOOL {
        CGFloat r, g, b, alpha;
        if (![card.subviews.firstObject.backgroundColor getRed:&r green:&g blue:&b alpha:&alpha] || r <= g || r <= b) return NO;
        HARNESS_CHECK(alpha == 1 && r < 0.5);
        return YES;
    });
    show(@[@"Dawn"], nil);
    NSArray *ordinary = @[@"Album", @"Night", @"Dawn"];
    NSArray<UILabel *> *standard = show(ordinary, @[@"Night", @"Album • Dawn"]);
    HARNESS_CHECK(CGRectGetMinY(standard.firstObject.frame) >= 192 && (standard.firstObject.font.fontDescriptor.symbolicTraits & UIFontDescriptorTraitBold));
    UIImage *square = source.image;
    source.image = artwork(UIColor.whiteColor, CGSizeMake(320, 180));
    HARNESS_CHECK(CGRectGetHeight(copy.frame) == 192 && CGRectGetMinY(standard.firstObject.frame) >= 192);
    source.image = square;
    native[2].accessibilityIdentifier = @"description";
    NSArray<UILabel *> *playlist = show(@[@"Featured", @"Late Shift", @"After dark selections"], nil);
    HARNESS_CHECK(CGRectGetMinY(playlist.firstObject.frame) >= 192);
    source.image = artwork(UIColor.whiteColor, CGSizeMake(320, 180));
    HARNESS_CHECK(CGRectEqualToRect(copy.frame, card.bounds) && CGRectGetMaxY(playlist.firstObject.frame) < 48);
    NSUInteger shades = 0;
    for (CALayer *layer in copy.layer.sublayers) {
        if (![layer isKindOfClass:CAGradientLayer.class] || layer.hidden) continue;
        HARNESS_CHECK(!CGRectContainsPoint(layer.frame, CGPointMake(96, 134)));
        shades++;
    }
    HARNESS_CHECK(shades == 2);
    native[2].accessibilityIdentifier = nil;
    native[1].accessibilityIdentifier = @"description";
    NSArray<UILabel *> *noBadge = show(@[@"Late Shift", @"After dark selections"], nil);
    HARNESS_CHECK(CGRectEqualToRect(copy.frame, card.bounds) && CGRectGetMinY(noBadge.firstObject.frame) > 134);
    NSUInteger lower = 0;
    for (CALayer *layer in copy.layer.sublayers) {
        if (![layer isKindOfClass:CAGradientLayer.class] || layer.hidden) continue;
        HARNESS_CHECK(CGRectGetMinY(layer.frame) > 134);
        lower++;
    }
    HARNESS_CHECK(lower == 1);
    source.image = artwork(UIColor.blueColor, CGSizeMake(40, 20));
    HARNESS_CHECK(CGRectGetHeight(copy.frame) == 192);
    source.image = nil;
    HARNESS_CHECK(!copy.image && CGColorGetAlpha(card.subviews.firstObject.backgroundColor.CGColor) == 1);
    HARNESS_CHECK(source.superview.alpha == 1);
    source.image = artwork(UIColor.whiteColor, CGSizeMake(320, 180));
    HARNESS_CHECK(source.superview.alpha == 0);
    native[1].accessibilityIdentifier = nil;
    show(@[@"Radio", @"Podcast • Dawn"], nil);
    HARNESS_CHECK(CGRectGetHeight(copy.frame) == 192);
    for (CALayer *layer in copy.layer.sublayers) if ([layer isKindOfClass:CAGradientLayer.class]) HARNESS_CHECK(layer.hidden);
    card.accessibilityIdentifier = @"Shortcut.Card.Home";
    HARNESS_CHECK(!SGRHomeStyleLargeCard(card) && !copy.superview && source.superview.alpha == 1 && native.firstObject.alpha == 1);
}

static void checkFieldSwitch(void) {
    HarnessHomePage *page = openPage(kPortrait, NO);
    UICollectionView *shelf = (id)harnessTopPicksShelf(CGRectMake(0, 0, 320, 300));
    ((UICollectionViewFlowLayout *)shelf.collectionViewLayout).itemSize = CGSizeMake(192, 268);
    [shelf registerClass:UICollectionViewCell.class forCellWithReuseIdentifier:@"cell"];
    HarnessFeedList *items = [HarnessFeedList new];
    UIImageView *art = [UIImageView new];
    items.items = @[^ (UIView *content) {
        addCard(content, @"Components.UI.HomeCard", @"Mix", CGRectMake(0, 0, 192, 268), art);
    }];
    shelf.dataSource = items;
    arrive(page, @[^ (UIView *content) { [content addSubview:shelf]; [shelf layoutIfNeeded]; }]);
    UIView *card = art.superview.superview;
    HARNESS_CHECK(card && SGRHomeStyleLargeCard(card));
    CAGradientLayer *field = (id)((UIView *)objc_getAssociatedObject(page.feed.view, &kTintKey)).layer;
    waitFor(@"the initial black field", ^BOOL { return ((CAGradientLayer *)field.presentationLayer).colors.count == 2; });
    SGRHomePageTint *all = SGRHomeTintForList(page.feedList);
    all.color = UIColor.redColor;
    NSArray *visible = ((CAGradientLayer *)field.presentationLayer).colors;
    all.color = UIColor.blueColor;
    CABasicAnimation *fade = (id)[field animationForKey:@"colors"];
    HARNESS_CHECK([fade.fromValue isEqual:visible] && CGColorEqualToColor((__bridge CGColorRef)field.colors.firstObject, UIColor.blueColor.CGColor));
    UIButton *music = [UIButton new];
    music.accessibilityIdentifier = @"home-feed-music-chip";
    [page.element.header.stack addSubview:music];
    harnessHeldTints = [NSMutableArray array];
    art.image = picture(UIColor.redColor);
    NSArray<dispatch_block_t> *oldSamples = harnessHeldTints;
    harnessHeldTints = nil;
    HARNESS_CHECK(oldSamples.count == 1);
    music.selected = YES;
    [page viewDidLayoutSubviews];
    HARNESS_CHECK(SGRHomeStyleLargeCard(card));
    oldSamples.firstObject();
    HARNESS_CHECK(SGRHomeStyleLargeCard(card));
    HARNESS_CHECK(CGColorEqualToColor((__bridge CGColorRef)field.colors.firstObject, UIColor.blackColor.CGColor));
    art.image = picture(UIColor.greenColor);
    drainMainQueue();
    HARNESS_CHECK(fabs(hueOf([UIColor colorWithCGColor:(__bridge CGColorRef)field.colors.firstObject]) - kGreenHue) < kHueTolerance);
    music.selected = NO;
    [page viewDidLayoutSubviews];
    HARNESS_CHECK(SGRHomeStyleLargeCard(card));
    HARNESS_CHECK(CGColorEqualToColor((__bridge CGColorRef)field.colors.firstObject, UIColor.blackColor.CGColor));
    art.image = picture(UIColor.blueColor);
    drainMainQueue();
    HARNESS_CHECK(fabs(hueOf([UIColor colorWithCGColor:(__bridge CGColorRef)field.colors.firstObject]) - kBlueHue) < kHueTolerance);
    SGRHomePageTint *before = SGRHomeTintForList(page.feedList);
    before.color = UIColor.orangeColor;
    [page replaceListWithItems:@[]];
    [page viewDidLayoutSubviews];
    before.color = UIColor.redColor;
    HARNESS_CHECK(CGColorEqualToColor((__bridge CGColorRef)field.colors.firstObject, UIColor.blackColor.CGColor));
    closePage(page);
}

// One Spotify image view taken from a large New Music Friday card in Top picks into a shortcut tile, then into an
// ordinary-width New Music Friday card; Top picks and the tile each watch it in the view's one default place (stubs.m).
// The ring reads Spotify's image view, which Top picks has made transparent, never its copy, by a watcher of its own
// beside theirs: a picture landing after the last pass reaches the watcher in the default place and the ring, whichever
// watcher has taken the default place by then. With Top picks colors on and off.
static void checkFridayCoverShared(BOOL colours) {
    answerWeekday(6);
    harnessTopPicksColour = colours;
    NSString *setting = colours ? @"Top picks colors on" : @"Top picks colors off";
    HarnessHomePage *page = openPage(kPortrait, NO);
    UIImageView *cover = [UIImageView new];
    arrive(page, @[cardShelf(kFridayHeading, kKoreanNMFCard, kLargeCardWidth, YES, cover)]);
    expectRing(page, pinkHue(), [setting stringByAppendingString:@": a large Friday card in Top picks before its cover lands"]);
    UIView *card = cover.superview.superview;
    UIImageView *copy = harnessTopPicksCopy(card);
    if (!copy || copy.image || cover.superview.hidden || cover.superview.alpha != 1)
        HARNESS_FAIL(@"%@: the empty Friday card must show Spotify's placeholder until the copy has artwork", setting);

    cover.image = picture(UIColor.greenColor);
    expectRing(page, kGreenHue, [setting stringByAppendingString:@": the large Friday card's cover landing after the last pass"]);
    UIColor *surface = card.subviews.firstObject.backgroundColor;
    if (!copy.image || copy.image != cover.image || cover.superview.alpha != 0 || (fabs(hueOf(surface) - kGreenHue) < kHueTolerance) != colours)
        HARNESS_FAIL(@"%@: Top picks' watcher left the copy %@ and the card tinted with %@ for the cover's %@", setting, copy.image, surface, cover.image);
    sg_checks++;

    __block NSUInteger told = 0;
    SGRObserveImage(cover, ^(UIImageView *view) { told++; });
    cover.image = picture(UIColor.blueColor);
    expectRing(page, kBlueHue, [setting stringByAppendingString:@": the large card's cover, another watcher in the default place"]);
    if (told != 1 || copy.image == cover.image) HARNESS_FAIL(@"%@: the default place's watcher told %lu times, the copy %@", setting, (unsigned long)told, copy.image);
    sg_checks++;

    arrive(page, @[tileRow(kOtherCard, cover)]);
    UIView *tile = cover.superview.superview;
    arrive(page, @[cardShelf(kFridayHeading, kKoreanNMFCard, kCardWidth, NO, cover)]);
    expectRing(page, kBlueHue, [setting stringByAppendingString:@": the image view taken through a tile into an ordinary-width Friday card"]);
    told = 0;
    SGRObserveImage(cover, ^(UIImageView *view) { told++; });
    cover.image = picture(UIColor.greenColor);
    expectRing(page, kGreenHue, [setting stringByAppendingString:@": the ordinary-width card's cover landing after the last pass, another watcher in the default place"]);
    if (told != 1 || harnessTinted(tile) == cover.image) HARNESS_FAIL(@"%@: the default place's watcher told %lu times, the tile tinted with the Friday card's cover", setting, (unsigned long)told);
    sg_checks++;
    closePage(page);
    harnessTopPicksColour = YES;
    answerWeekday(0);
}

// A filter's new page comes in front of the old one, both in the window, as the Home's content: the ring takes the new
// page's color before the old one goes. The old one then lays out and its list scrolls while it is still in the window:
// the ring keeps the new page's color, and the title and the ring fade with the new page's list only. The old one goes
// with no pass of a page and changes nothing.
static void checkFridayFilterSwap(void) {
    answerWeekday(6);
    HarnessHomePage *page = openPage(kPortrait, NO);
    arrive(page, @[shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.blueColor))]);
    expectRing(page, kBlueHue, @"the page before the filter's");
    UIViewController *old = page.feed;
    UICollectionView *oldList = page.feedList;
    [page overlayFeedWithItems:@[shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.greenColor))]];
    expectRing(page, kGreenHue, @"the filter's page come in front, the old one still in the window");
    [old.view setNeedsLayout];
    [old.view layoutIfNeeded];
    drainMainQueue();
    expectRingNow(page, kGreenHue, @"the old page laid out after the filter's, both in the window");
    UILabel *title = objc_getAssociatedObject(page.element.header, &kTitleKey);
    oldList.contentOffset = CGPointMake(0, title.bounds.size.height * 0.5 - oldList.adjustedContentInset.top);
    [oldList layoutIfNeeded];
    drainMainQueue();
    expectRingNow(page, kGreenHue, @"the old page's list scrolled, both in the window");
    expectRingFaded(page, 1, @"the old page's list scrolled half the title's height, both in the window");
    scrollTitle(page, 0.5);
    expectRingFaded(page, 0.5, @"the filter's list scrolled half the title's height, the old page in the window");
    scrollTitle(page, 0);
    NSUInteger passes = sg_feedPasses;
    [old willMoveToParentViewController:nil];
    [old.view removeFromSuperview];
    [old removeFromParentViewController];
    if (sg_feedPasses != passes) HARNESS_FAIL(@"a page laid out as the old one went");
    expectRingNow(page, kGreenHue, @"the old page gone");
    closePage(page);
    answerWeekday(0);
}

// The Friday shelf below the list's first screen at its controller's last pass, scrolled into view with no pass of its
// controller, colors the ring.
static void checkFridayScrolledTo(void) {
    answerWeekday(6);
    HarnessHomePage *page = openPage(kPortrait, NO);
    NSMutableArray<HarnessCellContent> *items = [NSMutableArray array];
    for (NSUInteger item = 0; item < kScreenfulOfShelves; item++) [items addObject:shelf(kOtherHeading, kOtherCard, picture(UIColor.blueColor))];
    [items addObject:shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.greenColor))];
    arrive(page, items);
    expectRing(page, pinkHue(), @"the Friday shelf below the list's first screen");
    NSUInteger passes = sg_feedPasses;
    UICollectionView *list = page.feedList;
    UICollectionViewLayoutAttributes *friday = [list layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:kScreenfulOfShelves inSection:0]];
    list.contentOffset = CGPointMake(0, CGRectGetMinY(friday.frame) - list.adjustedContentInset.top);
    [list layoutIfNeeded];
    expectRing(page, kGreenHue, @"the Friday shelf scrolled into view");
    if (sg_feedPasses != passes) HARNESS_FAIL(@"the page laid out as its list scrolled, so the scroll's own reading is not what is checked");
    scrollTitle(page, 0);
    closePage(page);
    answerWeekday(0);
}

// A filter's page come in front with no list yet: the old page's list, still in the window, scrolls and the title and the
// ring stay as they were. The new page's list comes: the title follows it.
static void checkFridayListLate(void) {
    answerWeekday(6);
    HarnessHomePage *page = openPage(kPortrait, NO);
    arrive(page, @[shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.blueColor))]);
    expectRing(page, kBlueHue, @"the page before the filter's");
    UICollectionView *oldList = page.feedList;
    [page overlayFeedWithItems:nil];
    drainMainQueue();
    UILabel *title = objc_getAssociatedObject(page.element.header, &kTitleKey);
    oldList.contentOffset = CGPointMake(0, title.bounds.size.height * 0.5 - oldList.adjustedContentInset.top);
    [oldList layoutIfNeeded];
    drainMainQueue();
    expectRingFaded(page, 1, @"the old page's list scrolled half the title's height, the filter's page there with no list yet");
    [page replaceListWithItems:@[shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.greenColor))]];
    expectRing(page, kGreenHue, @"the filter's page given its list");
    scrollTitle(page, 0.5);
    expectRingFaded(page, 0.5, @"the filter's list scrolled half the title's height");
    scrollTitle(page, 0);
    closePage(page);
    answerWeekday(0);
}

// The Home's content unset, or a page shown nowhere in the Home's view: the ring keeps the color of the page the Home
// shows in front. A page in front gone fully transparent shows nothing: the one behind it is the shown one.
static void checkFridayShownFallback(void) {
    answerWeekday(6);
    HarnessHomePage *page = openPage(kPortrait, NO);
    arrive(page, @[shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.blueColor))]);
    expectRing(page, kBlueHue, @"the Home's page");
    page->contentViewController = nil;
    [page.view setNeedsLayout];
    [page.view layoutIfNeeded];
    expectRingNow(page, kBlueHue, @"the Home's content unset, its page shown");
    UIViewController *elsewhere = [_TtC16Home_EvoPageImpl33EvoLoadableResourceViewController new];
    [elsewhere loadViewIfNeeded];
    page->contentViewController = elsewhere;
    [page.view setNeedsLayout];
    [page.view layoutIfNeeded];
    expectRingNow(page, kBlueHue, @"the Home's content a page out of its view, its page shown");
    [page overlayFeedWithItems:@[shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.greenColor))]];
    expectRing(page, kGreenHue, @"a page come in front as the Home's content");
    page->contentViewController = nil;
    page.feed.view.alpha = 0;
    [page.view setNeedsLayout];
    [page.view layoutIfNeeded];
    expectRingNow(page, kBlueHue, @"the Home's content unset, the page in front fully transparent");
    closePage(page);
    answerWeekday(0);
}

// The Home's content, still set, in a wrapper within the Home's view that is hidden, then fully transparent, with the page
// before it shown beside it: the ring takes the shown page's color and the title follows its list. The wrapper shown again,
// with no layout, hands them back to the content.
static void checkFridayContentHidden(void) {
    answerWeekday(6);
    HarnessHomePage *page = openPage(kPortrait, NO);
    arrive(page, @[shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.blueColor))]);
    UICollectionView *shownList = page.feedList;
    [page overlayFeedWithItems:@[shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.greenColor))]];
    UIView *wrapper = [[UIView alloc] initWithFrame:page.content.bounds];
    [page.content addSubview:wrapper];
    [wrapper addSubview:page.feed.view];
    [page.view setNeedsLayout];
    [page.view layoutIfNeeded];
    expectRing(page, kGreenHue, @"the Home's content in a wrapper, shown");
    UILabel *title = objc_getAssociatedObject(page.element.header, &kTitleKey);
    NSArray<NSString *> *ways = @[@"hidden", @"fully transparent"];
    for (NSString *way in ways) {
        if ([way isEqualToString:@"hidden"]) wrapper.hidden = YES;
        else wrapper.alpha = 0;
        [page.view setNeedsLayout];
        [page.view layoutIfNeeded];
        expectRingNow(page, kBlueHue, [NSString stringWithFormat:@"the content's wrapper %@, the page before it shown", way]);
        shownList.contentOffset = CGPointMake(0, title.bounds.size.height * 0.5 - shownList.adjustedContentInset.top);
        [shownList layoutIfNeeded];
        expectRingFaded(page, 0.5, [NSString stringWithFormat:@"the shown page's list scrolled half the title's height, the content's wrapper %@", way]);
        shownList.contentOffset = CGPointMake(0, -shownList.adjustedContentInset.top);
        // Shown again with no pass of any page: the content's coming back alone hands the ring and the title back.
        NSUInteger feedPasses = sg_feedPasses, pagePasses = page.pagePasses;
        if ([way isEqualToString:@"hidden"]) wrapper.hidden = NO;
        else wrapper.alpha = 1;
        if (sg_feedPasses != feedPasses || page.pagePasses != pagePasses) HARNESS_FAIL(@"a page laid out as the content's wrapper came back");
        expectRingNow(page, kGreenHue, [NSString stringWithFormat:@"the content's wrapper no longer %@, with no layout", way]);
        scrollTitle(page, 0.5);
        expectRingFaded(page, 0.5, [NSString stringWithFormat:@"the content's list scrolled half the title's height, its wrapper no longer %@", way]);
        scrollTitle(page, 0);
    }
    closePage(page);
    answerWeekday(0);
}

// Two Homes: Spotify's image view of A's Friday cover moves into B's Friday card, then A's card takes another image view.
// A late picture in the moved one colors B's ring.
static void checkFridayCoverMoved(void) {
    answerWeekday(6);
    HarnessHomePage *a = openPage(kPortrait, NO);
    arrive(a, @[shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.greenColor))]);
    expectRing(a, kGreenHue, @"Home A");
    UIImageView *moving = coverIn(a);
    UIView *aHolder = moving.superview;
    HarnessHomePage *b = openPage(kPortrait, NO);
    arrive(b, @[cardShelf(kFridayHeading, kKoreanNMFCard, kCardWidth, NO, moving)]);
    expectRing(b, kGreenHue, @"Home B, A's cover's image view moved into its Friday card");
    UIImageView *replacement = [[UIImageView alloc] initWithFrame:aHolder.bounds];
    replacement.image = picture(UIColor.blueColor);
    [aHolder addSubview:replacement];
    UIView *aCard = aHolder.superview;
    [aCard setNeedsLayout];
    [aCard layoutIfNeeded];
    expectRing(a, kBlueHue, @"Home A's card given another image view");
    moving.image = picture(UIColor.blueColor);
    expectRing(b, kBlueHue, @"the moved image view's late picture in Home B");
    closePage(b);
    closePage(a);
    answerWeekday(0);
}

// The same cell, where it is in the list, given the Friday heading over the card it holds, its cover loaded already: the
// heading's own pass colors the ring, with no pass of the page's controller. Given an ordinary heading again, the card
// it keeps, the playlist's name on it, takes another picture: the ring keeps the Friday shelf's color.
static void checkFridayRetitled(void) {
    answerWeekday(6);
    HarnessHomePage *page = openPage(kPortrait, NO);
    arrive(page, @[shelf(kOtherHeading, kKoreanNMFCard, picture(UIColor.greenColor))]);
    expectRing(page, pinkHue(), @"the card in an ordinary shelf, its cover loaded");
    UICollectionViewCell *cell = page.feedList.visibleCells.firstObject;
    NSUInteger passes = sg_feedPasses;
    retitleShelf(page, kFridayHeading);
    expectRing(page, kGreenHue, @"the same cell given the Friday heading over its loaded card");
    if (sg_feedPasses != passes || page.feedList.visibleCells.count != 1 || page.feedList.visibleCells.firstObject != cell ||
        [page.feedList indexPathForCell:cell].item != 0) HARNESS_FAIL(@"the heading changed with a pass of the page or another cell");
    retitleShelf(page, kOtherHeading);
    drainMainQueue();
    coverIn(page).image = picture(UIColor.blueColor);
    drainMainQueue();
    expectRingNow(page, kGreenHue, @"the cell given an ordinary heading again, its card's cover another picture");
    closePage(page);
    answerWeekday(0);
}

// The page's list replaced while a reading of the old one waits: the reading is of the list the page holds by then.
static void checkFridayListReplaced(void) {
    answerWeekday(6);
    HarnessHomePage *page = openPage(kPortrait, NO);
    arrive(page, @[shelf(kOtherHeading, kKoreanNMFCard, picture(UIColor.greenColor))]);
    expectRing(page, pinkHue(), @"the card in an ordinary shelf");
    [page.feed.view setNeedsLayout];
    [page.feed.view layoutIfNeeded];
    [page replaceListWithItems:@[shelf(kFridayHeading, kKoreanNMFCard, picture(UIColor.greenColor))]];
    expectRing(page, kGreenHue, @"a list with the Friday shelf in place of the one a waiting reading was asked for");
    closePage(page);
    answerWeekday(0);
}

@interface ReenteringFeed : UIScrollView
@property (nonatomic) NSUInteger writes;
@property (nonatomic) NSUInteger depth;
@property (nonatomic) BOOL reentered;
@end
@implementation ReenteringFeed
- (void)setContentInset:(UIEdgeInsets)inset {
    self.writes++;
    if (self.depth > 0) self.reentered = YES;
    HARNESS_CHECK(!self.reentered);
    self.depth++;
    insetFeed(self);
    [super setContentInset:inset];
    self.depth--;
}
@end

static void checkShowcaseShortcuts(void) {
    UICollectionViewFlowLayout *layout = [UICollectionViewFlowLayout new];
    layout.itemSize = CGSizeMake(176, 48);
    layout.sectionInset = UIEdgeInsetsMake(0, 16, 0, 16);
    layout.minimumLineSpacing = layout.minimumInteritemSpacing = 8;
    UICollectionView *grid = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 392, 216) collectionViewLayout:layout];
    grid.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    grid.traitOverrides.displayScale = 2;
    [grid registerClass:UICollectionViewCell.class forCellWithReuseIdentifier:@"cell"];
    HarnessFeedList *source = [HarnessFeedList new];
    NSMutableArray<HarnessCellContent> *tiles = [NSMutableArray array];
    for (NSInteger i = 0; i < 8; i++) {
        [tiles addObject:^(UIView *content) {
            UIButton *tile = addCard(content, @"Shortcut.Card.Home", @"Mix", content.bounds, [UIImageView new]);
            tile.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        }];
    }
    source.items = tiles;
    grid.dataSource = source;
    [host().view addSubview:grid];
    [grid layoutIfNeeded];
    drainMainQueue();
    [grid layoutIfNeeded];
    HARNESS_CHECK(grid.visibleCells.count == 8 && grid.dataSource == source);
    NSMutableDictionary<NSNumber *, NSMutableSet *> *rows = [NSMutableDictionary dictionary];
    for (UICollectionViewCell *cell in grid.visibleCells) {
        NSNumber *y = @(CGRectGetMinY(cell.frame));
        if (!rows[y]) rows[y] = [NSMutableSet set];
        [rows[y] addObject:@(CGRectGetMinX(cell.frame))];
    }
    HARNESS_CHECK(rows.count == 2);
    for (NSSet *columns in rows.allValues) HARNESS_CHECK(columns.count == 4);
    [grid removeFromSuperview];
    puts("PASS Showcase cold launch: two rows of four shortcuts");
}

static void checkAlternateLayout(NSInteger layout) {
    BOOL focus = layout == 2, gallery = layout == 3;
    CGSize size = focus ? CGSizeMake(140, 194) : gallery ? CGSizeMake(257, 321) : CGSizeMake(335, 208);
    UIView *shelf = harnessTopPicksShelf(CGRectMake(0, 0, 390, 400));
    UIImageView *source = [UIImageView new];
    UIButton *card = addCard(shelf, @"Components.UI.HomeCard", @"Mix", (CGRect){CGPointZero, size}, source);
    source.image = picture(UIColor.orangeColor);
    HARNESS_CHECK(SGRHomeStyleLargeCard(card));
    UIImageView *copy = harnessTopPicksCopy(card);
    HARNESS_CHECK(copy.image == source.image && CGRectContainsRect(card.bounds, copy.frame));
    if (!focus && !gallery) {
        HARNESS_CHECK(copy.frame.origin.x > 120 && copy.frame.size.width == 144);
        checkShowcaseShortcuts();
        return;
    }
    HARNESS_CHECK(copy.frame.origin.y == (focus ? 8 : 0) && copy.frame.size.width == size.width);
    HarnessHomePage *page = openPage(kPortrait, YES);
    page.view.traitOverrides.displayScale = 2;
    UIStackView *stack = page.element.header.stack;
    NSMutableArray *actions = [NSMutableArray array];
    UIControl *all = filterChip(@"home-feed-default", @"All", actions);
    UIControl *music = filterChip(@"home-feed-music-chip", @"Music", actions);
    all.selected = YES;
    music.frame = CGRectMake(80, 0, 60, 44);
    [stack addSubview:all];
    [stack addSubview:music];
    [stack setNeedsLayout];
    [stack layoutIfNeeded];
    UISegmentedControl *strip = (id)SGFirstView(page.element.header, ^BOOL(UIView *v) {
        return [v isKindOfClass:UISegmentedControl.class] && !v.hidden;
    });
    HARNESS_CHECK(strip.numberOfSegments == 2 && strip.selectedSegmentIndex == 0);
    strip.selectedSegmentIndex = 1;
    [strip sendActionsForControlEvents:UIControlEventValueChanged];
    HARNESS_CHECK([actions isEqual:@[@"Music"]]);
    closePage(page);
}

static void run(void) {
    NSInteger layout = [NSUserDefaults.standardUserDefaults integerForKey:SGRKeyHomeLayout];
    if (layout) {
        withPage(^{ checkAlternateLayout(layout); });
        printf("PASS Home layout %ld\n", (long)layout);
        exit(0);
    }
    BOOL pinned = [NSUserDefaults.standardUserDefaults boolForKey:SGRKeyHomeKeepTitle];
    withPage(^{ checkScrollPill(pinned); });
    if (pinned) {
        puts("PASS pinned Home pill");
        exit(0);
    }
    if (SGBelowiOS26()) {
        UIEdgeInsets saved = host().additionalSafeAreaInsets;
        host().additionalSafeAreaInsets = UIEdgeInsetsMake(44, saved.left, saved.bottom, saved.right);
        [host().view layoutIfNeeded];
        for (NSNumber *behavior in @[@(UIScrollViewContentInsetAdjustmentNever), @(UIScrollViewContentInsetAdjustmentAlways)])
        for (NSNumber *reverse in @[@NO, @YES]) {
            UIView *root = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 300, 600)];
            [host().view addSubview:root];
            UIView *element = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 300, 98)];
            ReenteringFeed *feed = [[ReenteringFeed alloc] initWithFrame:CGRectMake(0, 98, 300, 502)];
            [root addSubview:element];
            [root addSubview:feed];
            element.translatesAutoresizingMaskIntoConstraints = NO;
            feed.translatesAutoresizingMaskIntoConstraints = NO;
            feed.contentInsetAdjustmentBehavior = behavior.integerValue;
            feed.contentSize = CGSizeMake(300, 1200);
            NSLayoutConstraint *join = reverse.boolValue ? [element.bottomAnchor constraintEqualToAnchor:feed.topAnchor] :
                [feed.topAnchor constraintEqualToAnchor:element.bottomAnchor];
            [NSLayoutConstraint activateConstraints:@[join, [element.topAnchor constraintEqualToAnchor:root.topAnchor],
                [element.leadingAnchor constraintEqualToAnchor:root.leadingAnchor], [element.widthAnchor constraintEqualToConstant:300],
                [element.heightAnchor constraintEqualToConstant:98], [feed.bottomAnchor constraintEqualToAnchor:root.bottomAnchor],
                [feed.leadingAnchor constraintEqualToAnchor:root.leadingAnchor], [feed.trailingAnchor constraintEqualToAnchor:root.trailingAnchor]]];
            [root layoutIfNeeded];
            liftFeed(root, element, feed);
            [root layoutIfNeeded];
            liftFeed(root, element, feed);
            BOOL always = behavior.integerValue == UIScrollViewContentInsetAdjustmentAlways;
            CGFloat safe = feed.safeAreaInsets.top;
            NSUInteger expectedWrites = always ? 2 : 1;
            void (^checkSettled)(void) = ^{
                if (feed.frame.origin.y != 0 || safe < 44 || (always && safe > 98) || feed.writes != expectedWrites ||
                    feed.reentered || feed.contentInset.top != (always ? MAX(0, 98 - safe) + 12 : 110) ||
                    feed.adjustedContentInset.top != 110 || feed.contentOffset.y != -110)
                    HARNESS_FAIL(@"%@ reverse %@ frame %@ safeAreaInsets %@ writes %lu reentered %d contentInset %@ adjustedContentInset %@ contentOffset %@",
                        always ? @"always" : @"never", reverse, NSStringFromCGRect(feed.frame), NSStringFromUIEdgeInsets(feed.safeAreaInsets),
                        (unsigned long)feed.writes, feed.reentered, NSStringFromUIEdgeInsets(feed.contentInset),
                        NSStringFromUIEdgeInsets(feed.adjustedContentInset), NSStringFromCGPoint(feed.contentOffset));
            };
            checkSettled();
            liftFeed(root, element, feed);
            checkSettled();
            [root removeFromSuperview];
        }
        host().additionalSafeAreaInsets = saved;
        [host().view layoutIfNeeded];
        HarnessHomePage *page = openPage(kPortrait, YES);
        UIButton *chip = [UIButton new];
        chip.accessibilityIdentifier = @"home-feed-music-chip";
        chip.accessibilityLabel = @"음악";
        __block BOOL filtered = NO;
        [chip addAction:[UIAction actionWithHandler:^(__unused UIAction *action){ filtered = YES; }] forControlEvents:UIControlEventTouchUpInside];
        [page.element.header.stack addSubview:chip];
        UIButton *filter = buttonsIn(page.element.header).filter;
        [filter layoutIfNeeded];
        CGPoint center = CGPointMake(CGRectGetMidX(filter.bounds), CGRectGetMidY(filter.bounds));
        UIView *target = [filter hitTest:center withEvent:nil];
        HARNESS_CHECK([target.accessibilityLabel isEqual:@"홈 필터"] && [target accessibilityActivate]);
        __block UIButton *pick = nil;
        waitFor(@"the Korean Home filter action", ^BOOL {
            SGForEachView(filter.window, ^(UIView *v) {
                if ([v isKindOfClass:UIButton.class] && [((UIButton *)v).configuration.title isEqual:@"음악"]) pick = (id)v;
            });
            return pick != nil;
        });
        UIScrollView *panel = (id)pick.superview;
        while (panel && ![panel isKindOfClass:UIScrollView.class]) panel = (id)panel.superview;
        CGRect buttonRect = [filter convertRect:filter.bounds toView:panel.superview];
        HARNESS_CHECK(panel && fabs(panel.center.y-panel.bounds.size.height/2-CGRectGetMinY(buttonRect)) < 1);
        [pick sendActionsForControlEvents:UIControlEventTouchUpInside];
        waitFor(@"the original Home filter chip", ^BOOL { return filtered; });
        HARNESS_CHECK(HarnessFocus == target && target.isAccessibilityElement && !target.accessibilityElementsHidden && !target.hidden);
        chip.selected = YES;
        chip.backgroundColor = UIColor.greenColor;
        answerWeekday(7);
        extern BOOL harnessFridaySection;
        harnessFridaySection = YES;
        harnessHeldTints = [NSMutableArray array];
        NSMutableArray *items = [NSMutableArray arrayWithObject:banner(picture(UIColor.blueColor))];
        for (NSUInteger i = 0; i <= kScreenfulOfShelves; ++i) [items addObject:shelf(kOtherHeading, kOtherCard, nil)];
        arrive(page, items);
        NSArray<dispatch_block_t> *replies = harnessHeldTints;
        harnessHeldTints = nil;
        UIImageView *cached = bannerIn(page);
        HARNESS_CHECK(cached && replies.count);
        for (UIView *v = cached.superview; v != page.feedList; v = v.superview)
            HARNESS_CHECK(v && !v.opaque && !SGIsBaseSurface(v.layer.backgroundColor));
        NSIndexPath *firstPath = [NSIndexPath indexPathForItem:0 inSection:0];
        [page.feedList scrollToItemAtIndexPath:[NSIndexPath indexPathForItem:items.count - 1 inSection:0]
                              atScrollPosition:UICollectionViewScrollPositionBottom animated:NO];
        [page.feedList layoutIfNeeded];
        HARNESS_CHECK(![page.feedList.indexPathsForVisibleItems containsObject:firstPath]);
        HarnessFeedLayout *feedLayout = (id)page.feedList.collectionViewLayout;
        feedLayout.readingTint = YES;
        for (dispatch_block_t reply in replies) reply();
        HARNESS_CHECK(!shownRing(page));
        feedLayout.readingTint = NO;
        [page.feedList scrollToItemAtIndexPath:firstPath atScrollPosition:UICollectionViewScrollPositionTop animated:NO];
        [page.feedList layoutIfNeeded];
        SGRHomeContentChanged(page.feedList);
        expectRing(page, kBlueHue, @"the current Korean Music Friday banner on Saturday");
        CAGradientLayer *tint = (id)((UIView *)objc_getAssociatedObject(page.feed.view, &kTintKey)).layer;
        HARNESS_CHECK(tint.colors.count && fabs(hueOf([UIColor colorWithCGColor:(CGColorRef)tint.colors.firstObject]) - kGreenHue) < kHueTolerance);
        harnessFridaySection = NO;
        SGRHomeContentChanged(page.feedList);
        drainMainQueue();
        HARNESS_CHECK(!shownRing(page));
        feedLayout.readingTint = NO;
        extern NSArray<NSURL *> *harnessItemURIs;
        extern NSURL *harnessCampaignTarget;
        extern id harnessEpoch;
        extern BOOL harnessEpochUnavailable;
        harnessFridaySection = YES;
        SGRHomeContentChanged(page.feedList);
        expectRing(page, kBlueHue, @"the first list has accepted its blue banner");
        harnessEpochUnavailable = YES;
        [page replaceListWithItems:@[]];
        SGRHomeContentChanged(page.feedList);
        drainMainQueue();
        HARNESS_CHECK(fridayAccent(page.feed.view) == nil && !shownRing(page));
        SGRHomeTintForList(page.feedList).color = UIColor.greenColor;
        HARNESS_CHECK(tint.colors.count && CGColorEqualToColor((__bridge CGColorRef)tint.colors.firstObject, UIColor.blackColor.CGColor));
        harnessEpochUnavailable = NO;
        harnessFridaySection = NO;
        answerWeekday(6);
        HarnessFeedLayout *horizontal = [HarnessFeedLayout new];
        horizontal.scrollDirection = UICollectionViewScrollDirectionHorizontal;
        horizontal.minimumLineSpacing = horizontal.minimumInteritemSpacing = 0;
        horizontal.itemSize = CGSizeMake(100, 160);
        UICollectionView *carousel = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 200, 160) collectionViewLayout:horizontal];
        [carousel registerClass:UICollectionViewCell.class forCellWithReuseIdentifier:@"cell"];
        HarnessFeedList *innerSource = [HarnessFeedList new];
        UIImageView *firstCover = [UIImageView new];
        firstCover.image = picture(UIColor.greenColor);
        UIImageView *targetCover = [UIImageView new];
        targetCover.image = picture(UIColor.blueColor);
        innerSource.items = @[cardShelf(@"금요일", @"다른 목록", 100, NO, firstCover),
            cardShelf(@"금요일", @"새 음악", 100, NO, targetCover),
            shelf(@"금요일", @"다른 음반", picture(UIColor.redColor)), shelf(@"금요일", @"다른 곡", nil)];
        carousel.dataSource = innerSource;
        harnessItemURIs = @[[NSURL URLWithString:@"fixture:playlist:ordinary"], [NSURL URLWithString:@"fixture:playlist:friday"],
                            [NSURL URLWithString:@"fixture:album:another"], [NSURL URLWithString:@"fixture:track:another"]];
        HarnessCellContent nested = ^(UIView *content) { [content addSubview:carousel]; [carousel layoutIfNeeded]; };
        harnessEpoch = [NSObject new];
        arrive(page, @[nested]);
        feedLayout = (id)page.feedList.collectionViewLayout;
        feedLayout.readingTint = horizontal.readingTint = YES;
        expectRingNow(page, pinkHue(), @"the campaign alone does not identify the green playlist");
        harnessCampaignTarget = [NSURL URLWithString:@"fixture:playlist:friday"];
        NSIndexPath *harnessPlaylist = [NSIndexPath indexPathForItem:1 inSection:0];
        harnessEpoch = [NSObject new];
        SGRHomeContentChanged(carousel);
        expectRing(page, kBlueHue, @"the identified second carousel playlist");
        CAGradientLayer *musicTint = (id)((UIView *)objc_getAssociatedObject(page.feed.view, &kTintKey)).layer;
        HARNESS_CHECK(fabs(hueOf([UIColor colorWithCGColor:(CGColorRef)musicTint.colors.firstObject]) - kGreenHue) < kHueTolerance);
        harnessHeldTints = [NSMutableArray array];
        UIImage *replacement = picture(UIColor.redColor);
        targetCover.image = replacement;
        firstCover.image = picture(UIColor.blueColor);
        NSArray<dispatch_block_t> *late = harnessHeldTints;
        harnessHeldTints = nil;
        HARNESS_CHECK(late.count == 2);
        carousel.contentOffset = CGPointMake(200, 0);
        [carousel layoutIfNeeded];
        HARNESS_CHECK(![carousel.indexPathsForVisibleItems containsObject:harnessPlaylist] &&
                      ![carousel.indexPathsForVisibleItems containsObject:firstPath]);
        UIView *reused = [carousel cellForItemAtIndexPath:[NSIndexPath indexPathForItem:2 inSection:0]].contentView;
        [reused addSubview:targetCover];
        for (dispatch_block_t reply in late) reply();
        expectRingNow(page, kBlueHue, @"a rejected offscreen sample retains the accepted blue");
        harnessEpochUnavailable = YES;
        SGRHomeContentChanged(carousel);
        drainMainQueue();
        expectRingNow(page, kBlueHue, @"temporary loss of the committed epoch retains blue");
        harnessEpochUnavailable = NO;
        carousel.contentOffset = CGPointMake(100, 0);
        [carousel layoutIfNeeded];
        HARNESS_CHECK([carousel.indexPathsForVisibleItems containsObject:harnessPlaylist] &&
                      ![carousel.indexPathsForVisibleItems containsObject:firstPath]);
        UIView *visibleTarget = [carousel cellForItemAtIndexPath:harnessPlaylist].contentView;
        UIView *targetHolder = SGRFindByIdentifier(visibleTarget, @"Encore.ImageView", NULL);
        HARNESS_CHECK(targetHolder);
        [targetHolder addSubview:targetCover];
        HARNESS_CHECK(targetCover.image == replacement);
        SGRHomeContentChanged(carousel);
        expectRing(page, 0, @"the same red image is sampled when its binding returns");
        drainMainQueue();
        HARNESS_CHECK(fabs(hueOf([UIColor colorWithCGColor:(CGColorRef)musicTint.colors.firstObject]) - kGreenHue) < kHueTolerance);
        targetCover.image = picture(UIColor.blueColor);
        expectRing(page, kBlueHue, @"the verified blue cover before its slot is removed");
        carousel.contentOffset = CGPointMake(200, 0);
        [carousel layoutIfNeeded];
        SGRHomeContentChanged(carousel);
        drainMainQueue();
        expectRingNow(page, kBlueHue, @"scrolling away does not remove the playlist");
        harnessCampaignTarget = nil;
        harnessEpoch = [NSObject new];
        SGRHomeContentChanged(carousel);
        drainMainQueue();
        expectRingNow(page, pinkHue(), @"a new epoch without the playlist clears its color");
        HARNESS_CHECK(carousel.dataSource == innerSource);
        closePage(page);
        puts("[harness] PASS Korean Home filter");
        exit(0);
    }
    extern void CheckPageAmbient(UIView *, void (*)(NSString *, BOOL (^)(void)));
    CheckPageAmbient(host().view, waitFor);
    for (NSNumber *height in @[@20.7, @23]) {
        checkPlainHeading(height.doubleValue, UIContentSizeCategoryLarge);
        checkPlainHeading(height.doubleValue, UIContentSizeCategoryAccessibilityExtraExtraExtraLarge);
    }
    checkLateHeading(YES);
    checkLateHeading(NO);
    puts("PASS plain 20.7/23pt headings at Large and AX5, late overline and subtitle");
    for (NSNumber *rtl in @[@NO, @YES]) for (CGFloat scale = 1; scale <= 2; scale++) {
        checkShelfHeading(rtl.boolValue, UIContentSizeCategoryLarge, NO, YES, scale);
        checkShelfHeading(rtl.boolValue, UIContentSizeCategoryLarge, YES, NO, scale);
        for (UIContentSizeCategory category in @[UIContentSizeCategoryAccessibilityMedium, UIContentSizeCategoryAccessibilityLarge,
            UIContentSizeCategoryAccessibilityExtraLarge, UIContentSizeCategoryAccessibilityExtraExtraLarge,
            UIContentSizeCategoryAccessibilityExtraExtraExtraLarge]) {
            checkShelfHeading(rtl.boolValue, category, NO, NO, scale);
            checkShelfHeading(rtl.boolValue, category, YES, NO, scale);
        }
    }
    puts("PASS shelf headings Title3, AX1–AX5, stacked/inline, info, Show all, RTL and reuse");
    checkCardReuse();
    withPage(^{ checkCompactTitleEdge(); });
    withPage(^{ checkFeedIndicator(); });
    withPage(^{ checkRadioShelf(); });
    withPage(^{ checkFieldSwitch(); });
    withPage(^{ checkHorizontalInsets(); });
    withPage(^{ checkHiddenPills(); });
    withPage(^{ checkQuickFollowing(); });
    withPage(^{ checkFriday(); });
    withPage(^{ checkFridayHomes(); });
    withPage(^{ checkCoveredShortcut(); });
    withPage(^{ checkFridayCoverShared(YES); });
    withPage(^{ checkFridayCoverShared(NO); });
    withPage(^{ checkFridayFilterSwap(); });
    withPage(^{ checkFridayListLate(); });
    withPage(^{ checkFridayShownFallback(); });
    withPage(^{ checkFridayContentHidden(); });
    withPage(^{ checkFridayCoverMoved(); });
    withPage(^{ checkFridayScrolledTo(); });
    withPage(^{ checkFridayRetitled(); });
    withPage(^{ checkFridayListReplaced(); });
    withPage(^{ checkTwoPages(); });
    withPage(^{ checkRecenter(kPortrait, kLandscape); });
    withPage(^{ checkRecenter(kLandscape, kPortrait); });
    withPage(^{ checkTurns(kPortrait, kLandscape); });
    withPage(^{ checkTurns(kLandscape, kPortrait); });
    withPage(^{ checkWindows(); });
    withPage(^{ checkFeedLate(kPortrait, kLandscape); });
    withPage(^{ checkFeedLate(kLandscape, kPortrait); });
    printf("[harness] home-header: %lu checks passed\n", (unsigned long)sg_checks);
    fflush(stdout);
    exit(0);
}

@interface HomeHeaderApp : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation HomeHeaderApp
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyHomeFollowingButton];
    SGPrefsChanged();
    self.window = [[HarnessHomeWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
    self.window.rootViewController = [UIViewController new];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(sceneActivated:) name:UISceneDidActivateNotification object:nil];
    return YES;
}
- (void)sceneActivated:(NSNotification *)note {
    [NSNotificationCenter.defaultCenter removeObserver:self name:UISceneDidActivateNotification object:nil];
    // Outside the launch transaction and main queue: layout waits service the run loop.
    [NSTimer scheduledTimerWithTimeInterval:0 repeats:NO block:^(NSTimer *timer) { run(); }];
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HomeHeaderApp.class));
    }
}
