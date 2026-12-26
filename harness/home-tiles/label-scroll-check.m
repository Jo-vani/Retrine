#import "Redesigned/Home/Home.h"
#import "Redesigned/Navbar/Navbar.h"
#import "Core/SGPrefs.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Theme/SGRTheme.h"
atomic_bool SGRThemeActive;
SGRThemePalette *SGRThemeForPage(NSString *page) { return nil; }
void (*SGRThemeStyle)(UIView *, UIColor *, UIColor *);
#import "../harness-wait.h"
#import "../album/motion-player-double.h"

static NSUInteger labels;
static BOOL minimized;
BOOL SGRedesignedUI(void) { return YES; }
BOOL SGRHomeLook(void) { return YES; }
BOOL SGRHomeShowcase(void) { return NO; }
BOOL SGRSideways(UIView *view) { return NO; }
BOOL SGRHomeShortcutGlass(void) { return YES; }
void SGRequireClasses(NSArray *names) {}
CFTimeInterval SGRHomeProbeBegin(void) { return 0; }
void SGRHomeProbeEnd(SGRHomeProbe probe, CFTimeInterval began) { if (probe == SGRHomeProbeLabels) labels++; }
const CGFloat SGRRadiusCover = 8, SGRRadiusCard = 16;
CGFloat SGRHomeTileRadius = 8;
UIView *SGRFindByIdentifier(UIView *root, NSString *identifier, const void *key) { return nil; }
void SGRSuppress(UIView *view) {}
void SGRObserveVisibilityForKey(UIView *view, const void *key, dispatch_block_t changed) {}
BOOL SGRHomeStyleLargeCard(UIView *card) { return NO; }
void SGRHomeNoteMovingCard(UIView *card, BOOL entered) {}
void SGRHomeStyleTile(UIView *tile) {}
void SGRHomeUnstyleTile(UIView *tile) {}
void SGRHomeContentChanged(UIView *view) {}
NSString *const SGPlayerTransitionNotification = @"transition";
BOOL SGRedesignAvailable(void) { return ![NSProcessInfo.processInfo.arguments containsObject:@"legacy"]; }
BOOL SGRLegacyNowPlayingHeld(void) { return NO; }
BOOL SGRTabBarMinimized(void) { return minimized; }
void SGRSetTabBarMinimized(BOOL on, BOOL animated) { minimized = on; }

@interface _TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton : UIButton
@property NSUInteger marks;
@end
@implementation _TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton
- (void)setNeedsLayout { _marks++; [super setNeedsLayout]; }
@end
@interface _TtC23NavigationUI_TabBarImpl19TabBarContainerImpl : UIViewController @end
@implementation _TtC23NavigationUI_TabBarImpl19TabBarContainerImpl @end
@interface FeedPan : UIPanGestureRecognizer
@property CGFloat travel;
@end
@implementation FeedPan
- (CGPoint)translationInView:(UIView *)view { return CGPointMake(0, -self.travel); }
@end
@interface PlayerScroll : UIScrollView
@property NSUInteger reads;
@property NSUInteger chainReads;
@property (nonatomic, strong) FeedPan *finger;
@end
@implementation PlayerScroll
- (BOOL)isTracking { _reads++; return YES; }
- (BOOL)isDragging { return self.finger != nil; }
- (BOOL)isDecelerating { return !self.finger; }
- (UIPanGestureRecognizer *)panGestureRecognizer { return self.finger ?: super.panGestureRecognizer; }
- (UIResponder *)nextResponder { _chainReads++; return super.nextResponder; }
@end

static void scrollTo(PlayerScroll *scroll, CGFloat y) {
    scroll.contentOffset = CGPointMake(0, y);
    __block BOOL delivered = NO;
    dispatch_async(dispatch_get_main_queue(), ^{ delivered = YES; });
    HARNESS_AWAIT(delivered);
}

static void checkRubberBand(UIView *page) {
    for (NSInteger direction = 1; direction >= -1; direction -= 2) {
        PlayerScroll *feed = [[PlayerScroll alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
        feed.contentSize = CGSizeMake(390, 1844);
        feed.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
        [page addSubview:feed];
        CGFloat edge = direction > 0 ? 1000 : 0;
        feed.finger = [FeedPan new];
        scrollTo(feed, edge);
        HARNESS_CHECK(!minimized);
        feed.finger.travel = direction * 80;
        scrollTo(feed, edge + direction * 40);
        HARNESS_CHECK(!minimized);
        feed.finger = nil;
        scrollTo(feed, edge + direction * 12);
        HARNESS_CHECK(!minimized);
        scrollTo(feed, edge);
        HARNESS_CHECK(!minimized);
        [feed removeFromSuperview];
    }
}

static void checkSlowDrag(UIView *page) {
    PlayerScroll *feed = [[PlayerScroll alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
    feed.contentSize = CGSizeMake(390, 3000);
    feed.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [page addSubview:feed];
    feed.finger = [FeedPan new];
    PlayerScroll *shelf = [[PlayerScroll alloc] initWithFrame:CGRectMake(0, 0, 358, 216)];
    shelf.contentSize = CGSizeMake(720, 216);
    [feed addSubview:shelf];
    scrollTo(feed, 0);
    for (NSInteger travel = 8; travel <= 400; travel += 8) {
        feed.finger.travel = travel;
        feed.contentInset = UIEdgeInsetsMake(travel % 96 >= 48 ? 56 : 0, 0, 0, 0);
        scrollTo(feed, travel == 192 ? 0 : travel == 288 ? -8 : travel);
        if (travel == 280) scrollTo(shelf, 0);
        if (travel >= 32 && !minimized) HARNESS_FAIL(@"Home expanded during forward drag at %ld pt", (long)travel);
    }
    feed.finger.travel = 376;
    scrollTo(feed, 376);
    HARNESS_CHECK(!minimized);
    feed.finger.travel = 0;
    scrollTo(feed, 0);
    feed.finger.travel = 32;
    scrollTo(feed, 32);
    HARNESS_CHECK(minimized);
    feed.finger.travel = -16;
    scrollTo(feed, -8);
    HARNESS_CHECK(!minimized);
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (!strcmp(argv[1], "labels")) {
            UIView *branch = [UIView new];
            UILabel *label = [UILabel new];
            label.accessibilityIdentifier = @"Encore.Label-internal";
            [branch addSubview:label];
            labels = 0;
            for (int i = 0; i < 40; i++) label.text = @"player";
            HARNESS_CHECK(!labels);
            _TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton *card = [_TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton new];
            card.accessibilityIdentifier = @"Components.UI.HomeCard";
            [card addSubview:branch];
            card.marks = 0;
            label.attributedText = [[NSAttributedString alloc] initWithString:@"on Home"];
            HARNESS_CHECK(labels && card.marks);
            [branch removeFromSuperview];
            labels = 0;
            label.text = @"player";
            HARNESS_CHECK(!labels);
        } else {
            UIViewController *page = [_TtC23NavigationUI_TabBarImpl19TabBarContainerImpl new];
            PlayerScroll *scroll = [[PlayerScroll alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
            scroll.contentSize = CGSizeMake(100, 1000);
            UIView *wrapper = [UIView new];
            [wrapper addSubview:scroll];
            scroll.contentOffset = CGPointMake(0, 1);
            scroll.reads = scroll.chainReads = 0;
            for (int i = 0; i < 40; i++) scroll.contentOffset = CGPointMake(0, i);
            HARNESS_CHECK(!scroll.reads && !scroll.chainReads && !minimized);
            [page.view addSubview:wrapper];
            scroll.contentOffset = CGPointMake(0, 50);
            scrollTo(scroll, 100);
            HARNESS_CHECK(minimized);
            scrollTo(scroll, 600);
            scrollTo(scroll, 576);
            HARNESS_CHECK(!minimized);
            scrollTo(scroll, 620);
            HARNESS_CHECK(minimized);
            if (!SGRedesignAvailable()) {
                SGSetEnabled(SGRKeyNavbarExpandOnScrollUp, NO);
                scrollTo(scroll, 300);
                HARNESS_CHECK(minimized);
                [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyNavbarExpandOnScrollUp];
            }
            scrollTo(scroll, 0);
            HARNESS_CHECK(!minimized);
            checkSlowDrag(page.view);
            checkRubberBand(page.view);
        }
        printf("%s: unchanged outsiders skipped, inside path active\n", argv[1]);
    }
}
