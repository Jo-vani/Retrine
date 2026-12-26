#import "../harness-fail.h"
#import "../shared/no-artist-profile.h"
#import <objc/runtime.h>
#import "Core/SGViewTree.h"
#import "Core/SGPrefs.h"
#import "Native/Appearance/Repaint.h"
#import "Native/Appearance/Appearance.h"
#import "Native/Album/Album.h"
#import "Native/LocalFiles/LocalLyrics.h"
#import "Native/Navbar/Navbar.h"
#import "Native/Player/NowPlaying.h"
#import "Shared/LocalFiles/LocalLyrics.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SpeedPitch.h"

BOOL SGAlbumDownloadMoves(UIView *more, UIView *download) { return NO; }
#import "Shared/LyricsPiP/LyricsPiP.h"

BOOL SGArtistFollowing(UIView *page, NSString *identity, BOOL *following, dispatch_block_t changed) { return NO; }
NSInteger SGAccentRGB(void) { return 0x1ED760; }
UIColor *SGColorRGB(NSInteger rgb) { return UIColor.greenColor; }

@interface SPTEncoreLabel : UILabel
@property (nonatomic, weak) UIView *watchedAncestor;
@property NSUInteger walks;
@property BOOL isolateSetter;
@property CGPoint requestedCenter;
@end
@implementation SPTEncoreLabel
- (BOOL)isDescendantOfView:(UIView *)ancestor {
    if (ancestor == self.watchedAncestor && ancestor) self.walks++;
    return [super isDescendantOfView:ancestor];
}
- (void)setCenter:(CGPoint)center {
    if (self.isolateSetter) self.requestedCenter = center;
    else [super setCenter:center];
}
@end
@interface SPTEncoreIconView : UIView
@property BOOL isolateSetter;
@property CGPoint requestedCenter;
@end
@implementation SPTEncoreIconView
- (void)setFrame:(CGRect)frame {
    if (!self.isolateSetter) [super setFrame:frame];
}
- (void)setCenter:(CGPoint)center {
    if (self.isolateSetter) self.requestedCenter = center;
    else [super setCenter:center];
}
@end
@interface _TtC22Lyrics_CardElementImpl8CardView : UIView @end
@implementation _TtC22Lyrics_CardElementImpl8CardView @end
@interface SectionHeadingHome : UIView @end
@implementation SectionHeadingHome @end
@interface StackGradientView : UIView @end
@implementation StackGradientView
+ (Class)layerClass { return CAGradientLayer.class; }
@end
@interface OtherListPage : UIView
@property NSUInteger identifierReads;
@end
@implementation OtherListPage
- (NSString *)accessibilityIdentifier {
    self.identifierReads++;
    return super.accessibilityIdentifier;
}
@end
@interface SectionSource : NSObject <UICollectionViewDataSource>
@property NSInteger firstSectionCount;
@end
@implementation SectionSource
- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)list { return 3; }
- (NSInteger)collectionView:(UICollectionView *)list numberOfItemsInSection:(NSInteger)section {
    return section == 0 ? self.firstSectionCount : 7;
}
- (UICollectionViewCell *)collectionView:(UICollectionView *)list cellForItemAtIndexPath:(NSIndexPath *)path {
    return [list dequeueReusableCellWithReuseIdentifier:@"ordinary" forIndexPath:path];
}
@end
@interface _TtC23NavigationUI_TabBarImpl10TabBarView : UIView @end
@implementation _TtC23NavigationUI_TabBarImpl10TabBarView @end
@interface _TtC23NavigationUI_TabBarImpl21TabBarItemElementView : UIView @end
@implementation _TtC23NavigationUI_TabBarImpl21TabBarItemElementView @end
@interface _TtC32Lyrics_FullscreenElementPageImpl14FullscreenView : UIView
@property BOOL settled;
@end
@implementation _TtC32Lyrics_FullscreenElementPageImpl14FullscreenView
- (void)bringSubviewToFront:(UIView *)view {
    if (self.settled) HARNESS_FAIL(@"Settled lyrics overlays changed z-order");
    [super bringSubviewToFront:view];
}
@end
@interface UnrelatedContainer : UIView
@property BOOL measuring;
@end
@implementation UnrelatedContainer
- (UIView *)superview {
    if (self.measuring) HARNESS_FAIL(@"Unrelated Encore positioning inspected an ancestor");
    return super.superview;
}
@end
@interface UnrelatedAction : UIView
@property BOOL measuring;
@end
@implementation UnrelatedAction
- (NSString *)accessibilityIdentifier {
    if (self.measuring) HARNESS_FAIL(@"Disabled album buttons inspected unrelated action identifiers");
    return super.accessibilityIdentifier;
}
@end

NSString *const SGTabIconSetSymbols = @"symbols";
UIView *SGTabIconView(NSString *name, BOOL symbol, UIColor *color) { return [SPTEncoreIconView new]; }
BOOL SGOpenSpotifyURI(NSURL *uri) { return NO; }
id SGLinkDispatcher(void) { return nil; }
void SGOpenModSettings(UIView *view) {}
static BOOL checkingStatus;
BOOL SGLyricsLoadFailed(NSString *track) {
    if (checkingStatus) HARNESS_FAIL(@"Settled lyrics layout fetched retry status");
    return NO;
}
BOOL SGKaraokeLooking(NSString *track) { return NO; }
void SGLyricsRetry(NSString *track) {}
NSArray<SGLyricsLink *> *SGLyricsCreditLinks(NSString *credit) { return @[]; }
void SGLyricsOpenCreditLinks(NSArray<SGLyricsLink *> *links, UIView *from) {}
NSNotificationName const SGKaraokeLinesKeptNotification = @"harness.linesKept";
NSNotificationName const SGLyricsPiPDidChangeNotification = @"harness.pip";
BOOL SGLyricsPiPEnabled(void) { return YES; }
BOOL SGLyricsPiPActive(void) { return NO; }
BOOL SGLyricsPiPStarting(void) { return NO; }
void SGLyricsPiPToggle(UIView *view) {}
void SGLyricsPiPLyricsPageMoved(UIView *page) {}

static void checkOverlays(UIWindow *window) {
    [NSUserDefaults.standardUserDefaults setBool:NO forKey:SGKeyLyricsCard];
    _TtC32Lyrics_FullscreenElementPageImpl14FullscreenView *page =
        [[_TtC32Lyrics_FullscreenElementPageImpl14FullscreenView alloc] initWithFrame:window.bounds];
    [window addSubview:page];
    [page layoutSubviews];
    NSArray *overlays = page.subviews;
    HARNESS_CHECK(overlays.count == 2);
    [page addSubview:[UIView new]];
    [page layoutSubviews];
    HARNESS_CHECK(page.subviews.count == 3 && page.subviews[1] == overlays[0] && page.subviews[2] == overlays[1]);
    page.settled = checkingStatus = YES;
    [page layoutSubviews];
    page.settled = checkingStatus = NO;
    [page removeFromSuperview];
}

static void checkAppearance(void) {
    CAGradientLayer *gradient = [CAGradientLayer layer];
    CGColorRef red = UIColor.redColor.CGColor;
    gradient.colors = @[(__bridge id)red, (__bridge id)[UIColor colorWithWhite:0.07 alpha:0.5].CGColor];
    HARNESS_CHECK(CGColorEqualToColor((__bridge CGColorRef)gradient.colors[0], red));
    CGColorRef dark = (__bridge CGColorRef)gradient.colors[1];
    HARNESS_CHECK(CGColorGetComponents(dark)[0] == 0 && CGColorGetAlpha(dark) == 0.5);
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:SGKeyHideExplicit];
    SGRefreshExplicitBadges();
    UIView *badge = [UIView new];
    CALayer *original = [CALayer layer];
    badge.layer.mask = original;
    badge.accessibilityIdentifier = @"Components.UI.ExplicitIcon";
    CALayer *hidden = badge.layer.mask;
    HARNESS_CHECK(hidden && hidden != original);
    badge.layer.mask = hidden;
    [NSUserDefaults.standardUserDefaults setBool:NO forKey:SGKeyHideExplicit];
    SGRefreshExplicitBadges();
    HARNESS_CHECK(badge.layer.mask == original);
}

static void checkTabLanguage(void) {
    NSArray *english = @[@"Home", @"Search", @"Your Library", @"Create"];
    NSArray *korean = @[@"홈", @"검색하기", @"내 라이브러리", @"만들기"];
    SGSetNavbarLayout(@[@{SGNavbarID:@"Search", SGNavbarTitle:@"Search"},
                        @{SGNavbarID:@"Your Library", SGNavbarTitle:@"Shelf"},
                        @{SGNavbarID:@"Home", SGNavbarTitle:@"Home"},
                        @{SGNavbarID:@"Create", SGNavbarHidden:@YES}]);
    SGSetNavbarSplit(@[@"Search"]);
    SGSetEnabled(SGKeyNavbar, YES);
    NSMutableArray *split;
    for (NSArray *labels in @[korean, english]) {
        UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 310, 48)];
        UIStackView *stack = [[UIStackView alloc] initWithFrame:bar.bounds];
        [bar addSubview:stack];
        for (NSString *title in labels) {
            SPTEncoreLabel *label = [SPTEncoreLabel new];
            label.text = title;
            UIView *slot = [UIView new];
            [slot addSubview:label];
            [stack addArrangedSubview:slot];
        }
        SGComposeTabBar(bar);
        [stack layoutSubviews];
        NSArray<UIView *> *slots = stack.arrangedSubviews;
        HARNESS_CHECK(slots[3].hidden);
        HARNESS_CHECK(CGRectGetMinX(slots[2].frame) == 0 && CGRectGetMinX(slots[0].frame) == 100);
        HARNESS_CHECK(CGRectGetMinX(slots[1].frame) == 210);

        NSArray *entries = SGNavbarEditorEntries(&split);
        HARNESS_CHECK(([[entries valueForKey:SGNavbarID] isEqual:@[labels[1], labels[2], labels[0], labels[3]]]));
        HARNESS_CHECK([entries[0][SGNavbarTitle] isEqual:labels[1]] && [entries[1][SGNavbarTitle] isEqual:@"Shelf"]);
        HARNESS_CHECK([split isEqual:@[labels[1]]]);
        SGSaveNavbarEditor(entries, split);
        HARNESS_CHECK([SGNavbarLayout() isEqual:entries] && [SGNavbarSplit() isEqual:split]);
    }
    SGSetEnabled(SGKeyNavbar, NO);
    SGSetNavbarLayout(@[@{@"id":@"Home"}, @{@"id":@3}, @{@"id":@"Bad", @"hidden":@[]}, @{@"title":@"No ID"}]);
    HARNESS_CHECK([SGNavbarLayout() isEqual:@[@{@"id":@"Home"}]]);
    NSArray *ambiguous = @[@{SGNavbarID:@"Home"}, @{SGNavbarID:@"Accueil", SGNavbarHidden:@YES},
                           @{SGNavbarID:@"Search"}, @{SGNavbarID:@"Search", SGNavbarTitle:@"Other"}];
    SGSetNavbarStock(@[@"홈", @"검색하기", @"만들기"]);
    SGSetNavbarLayout(ambiguous);
    SGSetNavbarSplit(@[@"Accueil", @"Search", @"Create"]);
    NSArray *entries = SGNavbarEditorEntries(&split);
    SGSaveNavbarEditor(entries, split);
    HARNESS_CHECK(([[SGNavbarLayout() valueForKey:SGNavbarID] isEqual:
                    @[@"Home", @"Accueil", @"Search", @"Search", @"홈", @"검색하기", @"만들기"]]));
    HARNESS_CHECK(([[SGNavbarLayout() subarrayWithRange:NSMakeRange(0, 4)] isEqual:ambiguous]));
    HARNESS_CHECK(([SGNavbarSplit() isEqual:@[@"Accueil", @"Search", @"만들기"]]));
    SGSetNavbarStock(@[@"홈", @"Accueil"]);
    SGSetNavbarLayout(@[@{SGNavbarID:@"Home"}]);
    SGSetNavbarSplit(@[@"Home"]);
    entries = SGNavbarEditorEntries(&split);
    HARNESS_CHECK(([[entries valueForKey:SGNavbarID] isEqual:@[@"Home", @"홈", @"Accueil"]] && [split isEqual:@[@"Home"]]));
    SGSetNavbarSplit(@[]);
}

static void checkTabLabels(void) {
    SGSetEnabled(SGKeyNavbar, NO);
    SGSetNavbarStock(@[@"Previous", @"Library"]);
    SGSetNavbarLayout(@[]);
    UIView *bar = [UIView new];
    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectMake(0, 0, 320, 48)];
    bar.frame = stack.frame;
    [bar addSubview:stack];
    SPTEncoreLabel *first = [SPTEncoreLabel new], *second = [SPTEncoreLabel new];
    for (UILabel *label in @[first, second]) {
        UIView *slot = [UIView new];
        [slot addSubview:label];
        [stack addArrangedSubview:slot];
    }
    UIView *slot = first.superview;
    SPTEncoreIconView *icon = [[SPTEncoreIconView alloc] initWithFrame:CGRectMake(0, 0, 24, 24)];
    [slot addSubview:icon];
    UIView *library = second.superview;
    library.hidden = YES;
    slot.frame = CGRectMake(8, 2, 94, 45);
    slot.transform = CGAffineTransformMakeTranslation(2, 3);
    CGRect nativeFrame = slot.frame;
    first.center = CGPointMake(7, 14);
    first.text = @"Home";
    SGComposeTabBar(bar);
    HARNESS_CHECK(([SGNavbarStock() isEqual:@[@"Previous", @"Library"]]));
    second.text = @"Home";
    SGComposeTabBar(bar);
    HARNESS_CHECK(([SGNavbarStock() isEqual:@[@"Previous", @"Library"]]));
    second.text = @"Library";
    SGComposeTabBar(bar);
    HARNESS_CHECK(([SGNavbarStock() isEqual:@[@"Home", @"Library"]]));
    HARNESS_CHECK(library.hidden && CGRectEqualToRect(slot.frame, nativeFrame) &&
                  slot.transform.tx == 2 && first.center.x == 7);
    first.center = CGPointMake(4, 20);
    HARNESS_CHECK(first.center.x == 4);
    NSDictionary *custom = @{SGNavbarID:@"saved", SGNavbarURI:@"spotify:home", SGNavbarTitle:@"Custom"};
    NSDictionary *old = @{SGNavbarID:@"Previous", SGNavbarTitle:@"Previous", SGNavbarHidden:@YES};
    SGSetNavbarLayout(@[old, custom]);
    SGSetNavbarSplit(@[@"Previous", @"saved", @"Missing"]);
    NSMutableArray *split;
    NSMutableArray<NSMutableDictionary *> *entries = SGNavbarEditorEntries(&split);
    entries[2][SGNavbarHidden] = @YES;
    SGSaveNavbarEditor(entries, split);
    HARNESS_CHECK([SGNavbarLayout()[0] isEqual:old] && [SGNavbarLayout()[1] isEqual:custom] &&
                  ([SGNavbarSplit() isEqual:@[@"Previous", @"saved", @"Missing"]]));
    for (NSUInteger pass = 0; pass < 2; pass++) {
        SGSetEnabled(SGKeyNavbar, YES);
        SGComposeTabBar(bar);
        [stack layoutSubviews];
        UIView *extra = stack.arrangedSubviews.lastObject;
        HARNESS_CHECK(stack.arrangedSubviews.count == 3 && stack.arrangedSubviews[0] == slot &&
                      stack.arrangedSubviews[1] == library && slot.hidden && !library.hidden &&
                      CGRectGetMinX(extra.frame) == 165 && [[extra valueForKey:@"uri"] isEqual:@"spotify:home"]);
        SGSetEnabled(SGKeyNavbar, NO);
        SGComposeTabBar(bar);
        HARNESS_CHECK(!extra.superview && !slot.hidden && library.hidden);
    }
    SGSetNavbarSplit(@[]);
    SGSetNavbarLayout(@[@{SGNavbarID:@"Home", SGNavbarHidden:@YES}, @{SGNavbarID:@"Library", SGNavbarHidden:@YES}]);
    SGSetEnabled(SGKeyNavbar, YES);
    SGComposeTabBar(bar);
    HARNESS_CHECK(!slot.hidden && !library.hidden);
    SGSetNavbarLayout(@[]);
    SGComposeTabBar(bar);
    [stack layoutSubviews];
    first.center = CGPointMake(4, 20);
    HARNESS_CHECK(first.center.x == 80);

    [slot removeFromSuperview];
    icon.isolateSetter = YES;
    first.center = icon.center = CGPointMake(9, 20);
    HARNESS_CHECK(first.center.x == 9 && icon.requestedCenter.x == 9);
    [stack insertArrangedSubview:slot atIndex:0];
    SGComposeTabBar(bar);
    [stack layoutSubviews];
    first.center = icon.center = CGPointMake(9, 20);
    HARNESS_CHECK(first.center.x == 80 && icon.requestedCenter.x == 80);

    UnrelatedContainer *other = [UnrelatedContainer new];
    first.watchedAncestor = slot;
    first.isolateSetter = YES;
    NSUInteger beforeMove = first.walks;
    [other addSubview:first];
    [other addSubview:icon];
    other.measuring = YES;
    first.center = CGPointMake(4, 20);
    icon.frame = CGRectMake(1, 2, 20, 20);
    icon.center = CGPointMake(33, 44);
    other.measuring = NO;
    HARNESS_CHECK(first.walks == beforeMove && first.requestedCenter.x == 4 && icon.requestedCenter.x == 33);
    SGSetEnabled(SGKeyNavbar, NO);
}

static UICollectionViewCell *newCell(void) {
    return [[NSClassFromString(@"_TtC12Element_List18CollectionViewCell") alloc] initWithFrame:CGRectMake(0, 0, 320, 80)];
}

static void checkTabPass(void (^done)(void)) {
    NSArray *before = SGNavbarStock();
    UIView *bar = [[_TtC23NavigationUI_TabBarImpl10TabBarView alloc] initWithFrame:CGRectMake(0, 0, 320, 48)];
    UIStackView *stack = [[UIStackView alloc] initWithFrame:bar.bounds];
    [bar addSubview:stack];
    for (NSString *title in @[@"Old A", @"Old B"]) {
        UIView *item = [_TtC23NavigationUI_TabBarImpl21TabBarItemElementView new];
        UILabel *label = [SPTEncoreLabel new];
        label.text = title;
        [item addSubview:label];
        [stack addArrangedSubview:item];
    }
    [bar layoutSubviews];
    NSArray *titles = @[@"Home", @"Create"];
    [stack.arrangedSubviews enumerateObjectsUsingBlock:^(UIView *item, NSUInteger i, BOOL *stop) {
        ((UILabel *)item.subviews.firstObject).text = titles[i];
        [item layoutSubviews];
        HARNESS_CHECK([SGNavbarStock() isEqual:before]);
    }];
    dispatch_async(dispatch_get_main_queue(), ^{
        HARNESS_CHECK([SGNavbarStock() isEqual:titles]);
        NSUInteger holds = 0;
        for (UIGestureRecognizer *gesture in stack.arrangedSubviews.firstObject.gestureRecognizers)
            if ([gesture isKindOfClass:NSClassFromString(@"SGHomeHold")]) holds++;
        HARNESS_CHECK(holds == 1);
        done();
    });
}

static CGFloat heightInSection(UICollectionViewCell *cell, NSInteger item, NSInteger section) {
    UICollectionViewLayoutAttributes *proposed = [UICollectionViewLayoutAttributes
        layoutAttributesForCellWithIndexPath:[NSIndexPath indexPathForItem:item inSection:section]];
    proposed.size = CGSizeMake(320, 80);
    return [cell preferredLayoutAttributesFittingAttributes:proposed].size.height;
}

static CGFloat height(UICollectionViewCell *cell, NSInteger item) {
    return heightInSection(cell, item, 0);
}

static void checkMovedHeadings(UICollectionView *list, UICollectionViewCell *heading, UICollectionViewCell *card) {
    HARNESS_CHECK(height(heading, 0) == 0 && height(card, 1) == 0);
    HARNESS_CHECK(height(heading, 5) == 0 && height(card, 6) == 0);
    HARNESS_CHECK(heightInSection(heading, 0, 2) == 0 && heightInSection(card, 1, 2) == 0);
    [heading removeFromSuperview];
    [list moveItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]
                  toIndexPath:[NSIndexPath indexPathForItem:1 inSection:0]];
    HARNESS_CHECK(height(card, 1) > 0);
    HARNESS_CHECK(height(card, 6) == 0);
    [list moveSection:1 toSection:0];
    HARNESS_CHECK(height(card, 6) > 0);
    HARNESS_CHECK(heightInSection(card, 1, 2) == 0);
    [list addSubview:heading];
}

static void checkAlbum(UIWindow *window) {
    UIStackView *row = [UIStackView new];
    UIView *action = [UIView new];
    UnrelatedAction *button = [UnrelatedAction new];
    [action addSubview:button];
    [row addArrangedSubview:action];
    button.measuring = YES;
    [row layoutSubviews];
    button.measuring = NO;
    UIView *page = [UIView new];
    page.accessibilityIdentifier = @"CreativeWorkPlatform.CreativeWorkTemplateView";
    UICollectionView *list = [[UICollectionView alloc] initWithFrame:window.bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
    __attribute__((objc_precise_lifetime)) SectionSource *source = [SectionSource new];
    source.firstSectionCount = 7;
    [list registerClass:UICollectionViewCell.class forCellWithReuseIdentifier:@"ordinary"];
    list.dataSource = source;
    [window addSubview:page];
    [page addSubview:list];
    UICollectionViewCell *heading = newCell(), *card = newCell();
    SectionHeadingHome *title = [SectionHeadingHome new];
    title.accessibilityLabel = @"Merch";
    [heading.contentView addSubview:title];
    [list addSubview:heading];
    [list addSubview:card];
    [list layoutIfNeeded];
    [NSUserDefaults.standardUserDefaults setBool:NO forKey:SGHideAlbumMerch];
    HARNESS_CHECK(height(heading, 0) > 0);
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:SGHideAlbumMerch];
    checkMovedHeadings(list, heading, card);
    HARNESS_CHECK(height(heading, 0) == 0);
    HARNESS_CHECK(height(card, 1) == 0);
    [heading removeFromSuperview];
    NSArray *later = @[[NSIndexPath indexPathForItem:1 inSection:0]];
    [list reloadItemsAtIndexPaths:later];
    HARNESS_CHECK(height(card, 1) == 0);
    [list reconfigureItemsAtIndexPaths:later];
    HARNESS_CHECK(height(card, 1) == 0);
    [list reloadSections:[NSIndexSet indexSetWithIndex:1]];
    HARNESS_CHECK(height(card, 1) == 0);
    [list reloadSections:[NSIndexSet indexSetWithIndex:0]];
    HARNESS_CHECK(height(card, 1) > 0);
    [list addSubview:heading];
    HARNESS_CHECK(height(heading, 0) == 0);
    [list reloadData];
    HARNESS_CHECK(height(card, 1) > 0);
    HARNESS_CHECK(height(heading, 0) == 0 && height(card, 1) == 0);
    [heading removeFromSuperview];
    [list performBatchUpdates:^{
        source.firstSectionCount++;
        [list insertItemsAtIndexPaths:@[[NSIndexPath indexPathForItem:source.firstSectionCount - 1 inSection:0]]];
    } completion:nil];
    HARNESS_CHECK(height(card, 1) == 0);
    NSIndexPath *first = [NSIndexPath indexPathForItem:0 inSection:0];
    source.firstSectionCount++;
    [list insertItemsAtIndexPaths:@[first]];
    HARNESS_CHECK(height(card, 2) > 0);
    [list addSubview:heading];
    HARNESS_CHECK(height(heading, 1) == 0 && height(card, 2) == 0);
    [heading removeFromSuperview];
    source.firstSectionCount--;
    [list deleteItemsAtIndexPaths:@[first]];
    HARNESS_CHECK(height(card, 2) > 0);
    [list addSubview:heading];
    OtherListPage *other = [OtherListPage new];
    [window addSubview:other];
    [other addSubview:list];
    HARNESS_CHECK(height(heading, 0) > 0);
    NSUInteger reads = other.identifierReads;
    HARNESS_CHECK(reads > 0 && height(card, 1) > 0 && other.identifierReads == reads);
    [page addSubview:list];
    HARNESS_CHECK(height(heading, 0) == 0);
    [other removeFromSuperview];
    [page removeFromSuperview];
}

static void checkRecycledCard(UIWindow *window) {
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:SGKeyLyricsCard];
    UICollectionViewCell *cell = newCell();
    [window addSubview:cell];
    UIView *lyrics = [_TtC22Lyrics_CardElementImpl8CardView new];
    UIStackView *stack = [UIStackView new];
    StackGradientView *gradient = [StackGradientView new];
    gradient.alpha = 0.375;
    [stack addArrangedSubview:gradient];
    [lyrics addSubview:stack];
    CAGradientLayer *decoration = [CAGradientLayer layer];
    [lyrics.layer addSublayer:decoration];
    cell.layer.backgroundColor = UIColor.redColor.CGColor;
    [cell.contentView addSubview:lyrics];
    [lyrics layoutSubviews];
    HARNESS_CHECK(!gradient.hidden && gradient.alpha == 0 && decoration.hidden);
    UIView *glass = cell.subviews.firstObject;
    HARNESS_CHECK([glass isKindOfClass:UIVisualEffectView.class]);
    cell.layer.backgroundColor = UIColor.blueColor.CGColor;
    HARNESS_CHECK(!cell.layer.backgroundColor);
    UIView *materialChild = [[UIView alloc] initWithFrame:cell.bounds];
    [((UIVisualEffectView *)glass).contentView addSubview:materialChild];
    materialChild.layer.backgroundColor = UIColor.redColor.CGColor;
    HARNESS_CHECK(materialChild.layer.backgroundColor != NULL);
    [cell prepareForReuse];
    HARNESS_CHECK(!gradient.hidden && gradient.alpha == 0.375 && !decoration.hidden);
    [lyrics removeFromSuperview];
    HARNESS_CHECK(!glass.superview);
    HARNESS_CHECK(CGColorEqualToColor(cell.layer.backgroundColor, UIColor.redColor.CGColor));
    cell.layer.backgroundColor = UIColor.greenColor.CGColor;
    HARNESS_CHECK(CGColorEqualToColor(cell.layer.backgroundColor, UIColor.greenColor.CGColor));
    [cell removeFromSuperview];
}

@interface HarnessTrack : NSObject
@property (nonatomic, copy) NSString *URI, *trackTitle, *artistName;
@end
@implementation HarnessTrack @end
@interface HarnessState : NSObject
@property (nonatomic, strong) HarnessTrack *track;
@property (nonatomic) double position, playbackSpeed;
@end
@implementation HarnessState
- (BOOL)isPaused { return NO; }
- (BOOL)isPlaying { return YES; }
- (BOOL)isLoading { return NO; }
@end
static HarnessState *state;
static __weak id<SGPlayerStateObserver> observer;
static SGLyricsResult *sheet;
@implementation SGLyricsResult @end
SPTPlayerState *SGPlayerState(void) { return (id)state; }
NSString *SGURIString(id uri) { return uri; }
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> viewer) { observer = viewer; }
NSString *SGKaraokePlayingTrack(void) { return state.track.URI; }
NSInteger SGKaraokeDelayMs(void) { return 0; }
NSNumber *SGLyricsPinnedID(NSString *key) { return nil; }
NSString *SGLyricsChosenSource(NSString *key) { return nil; }
void SGLyricsFetch(NSString *key, void (^done)(SGLyricsResult *)) { done(sheet); }
NSString *SGImportedLRCLinkedTo(NSString *uri) { return nil; }
SGLyricsResult *SGNativeCurrentFileSheet(BOOL *loading) { *loading = NO; return sheet; }
NSNotificationName const SGNativeFileSheetDidChange = @"harness.fileSheet";
NSNotificationName const SGLyricsPinDidChangeNotification = @"harness.pin";
NSNotificationName const SGLyricsSourceChosenNotification = @"harness.choice";
NSNotificationName const SGLyricsOffsetsDidChangeNotification = @"harness.offsets";

static UILabel *lineIn(UIView *view, NSString *text) {
    __block UILabel *found;
    SGForEachView(view, ^(UIView *v) {
        if ([v isKindOfClass:UILabel.class] && [((UILabel *)v).text isEqual:text]) found = (UILabel *)v;
    });
    return found;
}

static NSMutableArray<NSTimer *> *scheduled;
@interface NSRunLoop (HarnessClock)
- (void)harnessAddTimer:(NSTimer *)timer forMode:(NSRunLoopMode)mode;
@end
@implementation NSRunLoop (HarnessClock)
- (void)harnessAddTimer:(NSTimer *)timer forMode:(NSRunLoopMode)mode {
    if ([mode isEqual:NSRunLoopCommonModes]) [scheduled addObject:timer];
    [self harnessAddTimer:timer forMode:mode];
}
@end

static void checkLocalLyrics(void) {
    state = [HarnessState new];
    state.position = 30;
    state.playbackSpeed = 1;
    state.track = [HarnessTrack new];
    state.track.URI = @"spotify:local:fixture";
    sheet = [SGLyricsResult new];
    sheet.karaokeLines = SGKaraokeEstimatedLines(@[@60000, @80000], @[@"First", @"Next"]);
    SGKaraokeLine *lead = sheet.karaokeLines.firstObject;
    lead.backing = [SGKaraokeLine new];
    lead.backing.end = 85000;
    UIViewController *viewer = SGLocalLyricsPage();
    [viewer loadViewIfNeeded];
    scheduled = [NSMutableArray array];
    Method schedule = class_getInstanceMethod(NSRunLoop.class, @selector(addTimer:forMode:));
    Method capture = class_getInstanceMethod(NSRunLoop.class, @selector(harnessAddTimer:forMode:));
    method_exchangeImplementations(schedule, capture);
    NSDate *before = NSDate.date;
    [viewer viewWillAppear:NO];
    method_exchangeImplementations(schedule, capture);
    NSDate *after = NSDate.date;
    NSTimer *timer = [viewer valueForKey:@"timer"];
    HARNESS_CHECK(timer.valid && [timer.fireDate timeIntervalSinceDate:before] >= 30 &&
                  [timer.fireDate timeIntervalSinceDate:after] <= 30);
    NSArray *boundaryTimers = [scheduled filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSTimer *t, NSDictionary *bindings) {
        return [t.fireDate timeIntervalSinceDate:before] >= 30 && [t.fireDate timeIntervalSinceDate:after] <= 30;
    }]];
    HARNESS_CHECK([boundaryTimers containsObject:timer]);
    [observer playerStateDidReport:SGPlayerState()];
    HARNESS_CHECK(timer.valid && [viewer valueForKey:@"timer"] == timer);
    before = NSDate.date;
    state.playbackSpeed = 2;
    [NSNotificationCenter.defaultCenter postNotificationName:SGPlayerSpeedDidChangeNotification object:nil];
    after = NSDate.date;
    HARNESS_CHECK(!timer.valid);
    timer = [viewer valueForKey:@"timer"];
    HARNESS_CHECK(timer.valid && [timer.fireDate timeIntervalSinceDate:before] >= 15 &&
                  [timer.fireDate timeIntervalSinceDate:after] <= 15);
    state.position = 61;
    state.playbackSpeed = 1;
    [observer playerStateDidReport:SGPlayerState()];
    HARNESS_CHECK(!timer.valid && lineIn(viewer.view, @"First").alpha == 1);
    timer = [viewer valueForKey:@"timer"];
    state.position = 72;
    [observer playerStateDidReport:SGPlayerState()];
    HARNESS_CHECK(!timer.valid && lineIn(viewer.view, @"First").alpha == 1);
    state.position = 83;
    [observer playerStateDidReport:SGPlayerState()];
    HARNESS_CHECK(lineIn(viewer.view, @"First").alpha == 1 && [[viewer valueForKey:@"timer"] isValid]);
    state.position = 85;
    [observer playerStateDidReport:SGPlayerState()];
    HARNESS_CHECK(lineIn(viewer.view, @"Next").alpha == 1 && lineIn(viewer.view, @"First").alpha < 1);
    state.position = 61;
    [observer playerStateDidReport:SGPlayerState()];
    timer = [viewer valueForKey:@"timer"];
    HARNESS_CHECK(timer.valid);
    [viewer viewDidDisappear:NO];
    HARNESS_CHECK(!timer.valid);
    for (NSTimer *pending in boundaryTimers) HARNESS_CHECK(!pending.valid);
    scheduled = nil;
    sheet.karaokeLines = SGKaraokeStaticLines(@[@"Replacement"]);
    [NSNotificationCenter.defaultCenter postNotificationName:SGNativeFileSheetDidChange object:state.track.URI];
    HARNESS_CHECK(lineIn(viewer.view, @"First") && !lineIn(viewer.view, @"Replacement"));
    [viewer viewWillAppear:NO];
    HARNESS_CHECK(lineIn(viewer.view, @"Replacement") && !lineIn(viewer.view, @"First"));
    [viewer viewDidDisappear:NO];
}

void CheckNativeUI(UIWindow *window, void (^done)(void)) {
    checkTabLanguage();
    checkTabLabels();
    checkAlbum(window);
    checkRecycledCard(window);
    checkLocalLyrics();
    checkOverlays(window);
    checkAppearance();
    checkTabPass(done);
}
