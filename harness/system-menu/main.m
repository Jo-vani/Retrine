// Redesigned/ContextMenu/ContextMenu.x and Redesigned/Player/PlayerMenu.m run for real against a mock of
// Spotify's player ⋯ and its context menu sheet (its class name, a table of rows that are Encore-style ListRow
// controls and no didSelect, as on the phone), and the system menu checked as it comes up.
//
//     THEOS=$HOME/theos ./build.sh && xcrun simctl install <udid> build/SystemMenuHarness.app
//     xcrun simctl launch --console-pty <udid> com.retrine.systemmenuharness <scenario>
//
// The ⋯ is the mod's own pull-down button over Spotify's ⋯, and a tap on it is a finger's touch (../tabbar/touch.m),
// down and up, at its middle: UIKit opens the button's menu on the touch down. (Tapped with -performPrimaryAction
// before, the harness missed that a finger's touch on a button holding no menu yet opened nothing, 2026-10-06.)
// Every scenario taps at 1 s and prints PASS or FAIL lines, then `done` (README.md lists them). A pick or a
// submenu is opened the way a finger on the menu does it, through the menu view's own selection
// (_UIContextMenuView's _handleSelectionForElement:, the harness's only private call).
#import <UIKit/UIKit.h>
#import "../automix/editor-stubs.h"
#import <objc/message.h>
#import <objc/runtime.h>
#import "Redesigned/ContextMenu/ContextMenu.h"
UIAction *SGRPlayerSkinDeviceItem(void) { return nil; }
BOOL SGRIsLandscapePlayer(UIWindow *window) { return NO; }
UIView *SGRPlayerSpotifyView(void) { return nil; }
#import "Redesigned/ContextMenu/SGRDropdownController.h"
#import "Redesigned/Theme/SGRTheme.h"
atomic_bool SGRThemeActive;
SGRThemePalette *SGRThemeForPage(NSString *page) { return nil; }
SGRThemePalette *(*SGRThemeForView)(UIView *);
void (*SGRThemeStyle)(UIView *, UIColor *, UIColor *);
#import "Core/SGGlass.h"
#import "../tabbar/touch.h"
#import "Shared/ContextMenu/SGRContextMenuRows.h"
#import "Redesigned/Album/Album.h"
#import "Core/SGViewTree.h"
#import "Headers/SPTPlayer.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "../harness-fail.h"
#import "../background-work.h"

// The album footer is exercised by harness/album-queue and the Spotify simulator test. These
// player-menu fixtures do not provide an album page or the shared album footer.
void SGAlbumQueueInstall(UIViewController *menu) {}
void SGArtistProfileInstall(UIViewController *menu) {}
void SGFolderMenuInstall(UIViewController *menu) {}
void SGStatsMenuInstall(UIViewController *menu) {}
UIView *SGFolderMenuSource(UIViewController *menu) { return nil; }

#import "Shared/ContextMenu/MenuLayout.h"
#import "Shared/Fonts/Fonts.h"
void SGRShownTitleWatch(UIView *unit);
BOOL SGRPlayerTitleSetVideoSwitch(UIControl *control, BOOL videoActive, BOOL (^onTap)(void));
BOOL SGRPlayerPageOpen(void) { return NO; }
BOOL SGRPlayerTwoColumns(void) { return NO; }
SGAppFont SGAppFontDrawn(void) { return SGAppFontSystem; }
UIFont *SGCategoryCappedFont(UIFontTextStyle style, UIFontWeight weight, UIContentSizeCategory largest) {
    return [UIFont preferredFontForTextStyle:style];
}
void SGRBackdropInkObserve(UIView *view, void (^changed)(void)) {}
UIColor *SGRInkFor(UIView *view, CGFloat alpha, CGFloat lightAlpha, BOOL *plusL) { return UIColor.whiteColor; }
NSString *SGLyricsTranslatedTitle(NSString *trackID, NSString *title, NSString *artist, NSString **artistOut) { return nil; }
NSString *SGLyricsSimplifiedTitle(NSString *title) { return title; }
NSNotificationName const SGTranslatedTitleDidChangeNotification = @"menu.translated";
NSNotificationName const SGTitleTranslationSettingsDidChangeNotification = @"menu.settings";
NSNotificationName const SGSimplifyTitlesDidChangeNotification = @"menu.simplify";
void SGRPlayerMenuWatch(UIView *button);
UIMenu *SGRPlayerLyricsHoldMenu(UIView *glyph);
void SGRPlayerMenuInTitleRow(UIView *title);
// The Kit around PlayerMenu.m: the title's white, and Star add button (below) on for the `star` scenario alone.
BOOL SGRStarAddOn(void);
UIColor *SGRPrimary(void) { return UIColor.whiteColor; }
// SGRRestyle.m is not built: the view under `root` with that identifier, looked for afresh each time.
UIView *SGRFindByIdentifier(UIView *root, NSString *identifier, const void *cacheKey) {
    if ([root.accessibilityIdentifier isEqualToString:identifier]) return root;
    for (UIView *child in root.subviews) {
        UIView *found = SGRFindByIdentifier(child, identifier, cacheKey);
        if (found) return found;
    }
    return nil;
}
extern NSArray<NSString *> *SGRPlayerMenuIdentity(void);
// The real request owner, for supersession without replaying UIKit's still-dismissing menu animation.
// Other delayed scenarios exercise creation and release entirely through the real pull-down menu.
@interface SGRMenuSession : NSObject
@property (nonatomic, copy) NSString *kind;
@property (nonatomic, copy) NSArray<NSString *> *playerIdentity;
- (void)storeRows;
@property (nonatomic) BOOL direct;
@property (nonatomic, weak) UIControl *spotify;
@property (nonatomic, weak) UIViewController *presented;
@property (nonatomic, weak) UIButton *anchor;
- (void)requestSheet;
- (void)menuEnded;
- (void)pollRows;
- (void)shown;
- (UIDeferredMenuElement *)deferredRows;
- (NSArray<UIMenuElement *> *)rowElements;
- (void)adoptSheet:(UIViewController *)sheet from:(UIViewController *)presenter completion:(dispatch_block_t)completion;
@end
#import "deferred-provider.h"

static NSArray<NSString *> *scenarios;
static NSUInteger scenarioIndex;
static NSString *scenario(void) { return scenarios[scenarioIndex]; }
static void resetMenuPrefs(void);

static BOOL is(NSString *run) {
    return [scenario() isEqualToString:run];
}

BOOL SGRStarAddOn(void) { return is(@"star"); }
static BOOL lyricsOff;
BOOL SGRPlayerLyricLineOn(void) { return is(@"lyrics-switch") || is(@"lyrics-missing"); }
BOOL SGRPlayerLyricsSwitchedOff(void) { return lyricsOff; }

static void check(BOOL ok, NSString *what) {
    if (!ok) HARNESS_FAIL(@"%@", what);
    NSLog(@"[harness] %@ %@", ok ? @"PASS" : @"FAIL", what);
}

#import "timer-stubs.h"

static void after(NSTimeInterval seconds, dispatch_block_t block) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)), dispatch_get_main_queue(), block);
}

@interface SGHarnessGlyphCell : UITableViewCell
@end
@implementation SGHarnessGlyphCell
- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.bounds.size.width == 375 && self.bounds.size.height > 0) self.textLabel.text = @"Hide song";
}
@end

@interface SGHarnessGlyphSource : NSObject <UITableViewDataSource>
@property (nonatomic, strong) UIImage *glyph;
@end
@implementation SGHarnessGlyphSource
- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section { return 1; }
- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = [SGHarnessGlyphCell new];
    cell.frame = CGRectZero;
    UIImageView *icon = [UIImageView new];
    icon.image = self.glyph;
    icon.frame = CGRectZero;
    [cell.contentView addSubview:icon];
    return cell;
}
@end

static void checkRowGlyphs(void) {
    SGHarnessGlyphSource *source = [SGHarnessGlyphSource new];
    source.glyph = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(24, 24)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [context fillRect:CGRectMake(4, 4, 16, 16)];
    }];
    UITableView *table = [[UITableView alloc] initWithFrame:CGRectZero];
    table.dataSource = source;
    SGRSheetRow *row = SGRContextMenuReadRow(table, [NSIndexPath indexPathForRow:0 inSection:0], YES);
    check([row.title isEqual:@"Hide song"] && row.image.CGImage == source.glyph.CGImage &&
          row.image.renderingMode == UIImageRenderingModeAlwaysTemplate, @"unlaid-out data source glyph reaches the menu as a template");

    UIView *root = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 375, 64)];
    UIImageView *accessory = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.right"]];
    accessory.frame = CGRectMake(320, 0, 20, 20);
    [root addSubview:accessory];
    UIImageView *icon = [[UIImageView alloc] initWithImage:source.glyph];
    icon.frame = CGRectMake(8, 0, 44, 44);
    [root addSubview:icon];
    check(SGRContextMenuGlyph(root, nil).CGImage == source.glyph.CGImage, @"padded leading icon wins over the trailing chevron");
    [accessory removeFromSuperview];
    icon.frame = CGRectMake(8, 0, 72, 36);
    check(!SGRContextMenuGlyph(root, nil), @"banner is not a row glyph");
    [icon removeFromSuperview];
    [root addSubview:[[UIView alloc] initWithFrame:CGRectMake(2, 4, 16, 16)]];
    check(!SGRContextMenuGlyph(root, nil), @"a transparent spacer alone has no glyph");
    UIView *drawn = [[UIView alloc] initWithFrame:CGRectMake(22, 4, 24, 24)];
    drawn.backgroundColor = UIColor.whiteColor;
    [root addSubview:drawn];
    check(CGSizeEqualToSize(SGRContextMenuGlyph(root, nil).size, CGSizeMake(24, 24)), @"spacer does not shadow the drawn leading glyph");
}

#import "../harness-wait.h"
// Stringify the missing condition at the scenario site, not the wait helper.
#define waitFor(condition, limit, ...) HarnessWhen(@#condition, condition, __VA_ARGS__)

#pragma mark - what the menu's code calls

static double sg_speed = 1;
static float sg_pitch, sg_reverb;
static BOOL sg_follows = YES, sg_animated;
static NSInteger sg_background = 2;
double SGPlayerSpeed(void) { return sg_speed; }
BOOL SGPlayerSpeedAllowed(void) { return YES; }
void SGSetPlayerSpeed(double speed) { sg_speed = speed; NSLog(@"[harness] speed %.2f", speed); }
void SGPlayerShowSpeedPitchPanel(UIView *from) { NSLog(@"[harness] speed and pitch panel requested"); }
float SGPlayerPitch(void) { return sg_pitch; }
void SGSetPlayerPitch(float semitones) { sg_pitch = semitones; NSLog(@"[harness] pitch %.0f", semitones); }
BOOL SGPlayerPitchAvailable(void) { return YES; }
BOOL SGPlayerPitchFollowsSpeed(void) { return sg_follows; }
BOOL SGSetPlayerPitchFollowsSpeed(BOOL follows) { sg_follows = follows; return YES; }
float SGPlayerReverb(void) { return sg_reverb; }
void SGPlayerSetReverb(float amount) { sg_reverb = amount; }
BOOL SGPlayerMenuOffersAnimatedArtwork(void) { return YES; }
BOOL SGSponsorBlockContributeAvailable(void) { return NO; }
void SGSponsorBlockShowContribute(void) {}
BOOL SGPlayerMenuAnimatedArtwork(void) { return sg_animated; }
void SGPlayerMenuSetAnimatedArtwork(BOOL on) { sg_animated = on; NSLog(@"[harness] animated artwork %d", on); }
static NSUInteger sg_marked;
void SGPlayerMenuMarkPlayers(void) { sg_marked++; }
static BOOL sg_lyricsEnabled;
static NSString *sg_lyricsTrack = @"harness", *sg_synced;
static __weak UIView *sg_sourceAnchor;
NSString *SGKaraokePlayingTrack(void) { return sg_lyricsTrack; }
BOOL SGLyricsEnabled(void) { return sg_lyricsEnabled; }
void SGRShowLyricsSync(NSString *track) { sg_synced = track; }
NSArray<NSString *> *SGLyricsOrder(void) { return @[]; }
SGLyricsProvider *SGLyricsProviderFor(NSString *key) { return nil; }
NSString *SGLyricsCreditFor(NSString *trackID) { return nil; }
NSString *SGLyricsChosenSource(NSString *trackID) { return nil; }
NSDictionary<NSString *, SGLyricsResult *> *SGLyricsOffersSoFar(NSString *trackID, NSArray<NSString *> **asking) { return @{}; }
void SGLyricsChooseSource(NSString *trackID, NSString *key) {}
void SGLyricsChooseAutomatic(NSString *trackID) {}
void SGLyricsAskOffers(NSString *trackID) {}
NSNotificationName const SGLyricsOffersDidChangeNotification = @"harness.offers";
SGKaraokeTiming SGKaraokeLinesTiming(NSArray<SGKaraokeLine *> *lines) { return SGKaraokeTimingNone; }
void SGPresentPopover(UIViewController *panel, UIView *from) {
    check(is(@"lyrics-hold") && [[panel valueForKey:@"track"] isEqual:@"harness"], @"source panel shows the held song");
    sg_sourceAnchor = from;
}
NSInteger SGRPlayerBackground(void) { return sg_background; }
NSArray *SGRPlayerPrimaryBackgroundNames(void) { return @[@"Still", @"Colors", @"Fluid", @"Animated", @"Visualizer", @"Pure Black", @"Your Photo"]; }
NSArray *SGRVisualiserStyleIDs(void) { return @[@"builtin:bars"]; }
NSArray *SGRVisualiserStyleNames(void) { return @[@"Bars"]; }
NSString *SGRVisualiserStyle(void) { return @"builtin:bars"; }
static __weak UIView *sg_backgroundFrom;
dispatch_block_t SGRPlayerBackgroundPresentation(UIView *anchor, BOOL (^current)(UIView *)) {
    __weak UIView *source = anchor;
    return ^{ if (current(source)) sg_backgroundFrom = source; };
}
@interface SPTPlayerTrack ()
@property (nonatomic, readwrite) id URI;
@end
@implementation SPTPlayerTrack
@end
@interface SGSongMenuModel : NSObject @end
@implementation SGSongMenuModel
+ (id)model:(id)sheet { return nil; }
@end
@interface SPTPlayerState ()
@property (nonatomic, readwrite) SPTPlayerTrack *track;
@property (nonatomic, readwrite) id contextURI;
@property (nonatomic, readwrite) double position;
@property (nonatomic, readwrite) double duration;
@end
@implementation SPTPlayerState
@end
static SPTPlayerState *sg_state;
SPTPlayerState *SGPlayerState(void) { return sg_state; }
NSInteger SGKaraokePositionMs(void) { return -1; }
NSString *SGURIString(id uri) {
    if ([uri isKindOfClass:NSString.class]) return uri;
    if ([uri isKindOfClass:NSURL.class]) return ((NSURL *)uri).absoluteString;
    return nil;
}
// Song blocking (ArtistBlock.m): with no track URI the menu never offers it here.
BOOL SGSongBlocked(NSString *uri) { return NO; }
void SGSetSongBlocked(NSString *uri, NSString *title, NSString *artist, BOOL blocked) {}
// A page's pinned ⋯ (Kit/SGRActionRow.m; its own claim is pinned-check.m's) claims one sheet per tap.
@interface PinnedMenuButton : UIButton
@property (nonatomic, copy) NSString *menuLayoutKey;
@property (nonatomic, copy) NSString *menuURI;
@end
@implementation PinnedMenuButton @end
static __weak UIView *sg_pinnedMore;
UIView *SGRPinnedMoreRecentButton(void) { return sg_pinnedMore; }
void SGRPresentBulkTranslation(UIViewController *presenter, NSString *uri) {}
void SGShowTrackColors(UIViewController *presenter, NSString *uri) {}
void SGRPinnedMoreTaken(void) { sg_pinnedMore = nil; }
void SGRAnimate(NSInteger motion, void (^animations)(void), void (^completion)(BOOL finished)) {
    [UIView animateWithDuration:0.2 animations:animations completion:completion];
}
// SGRGlass.m is not built (group-check.sh runs the group's capsule for real): the source each menu told the Kit its
// group's menu opened from and closed on.
static __weak UIView *sg_groupOpened, *sg_groupClosed;
void SGRGlassGroupMenuOpened(UIView *source, id<UIContextMenuInteractionAnimating> animator) { sg_groupOpened = source; }
void SGRGlassGroupDropdownOpened(UIView *source, void (*hold)(UIView *, BOOL)) { sg_groupOpened = source; }
void SGRHideDropdownPeer(UIView *peer, BOOL hide) {}
void SGRGlassGroupMenuClosed(UIView *source) { sg_groupClosed = source; }
// AudioEffectsPage.m is not built (harness/audio-effects-page has the page): the summary reads 2 effects, and
// Audio effects counts the sheet it is asked for, with the player's ⋯ as its source.
static NSUInteger sg_effectsSheets;
static __weak UIView *sg_effectsFrom;
NSString *SGDSPSummary(void) { return @"2 effects"; }
void SGDSPShowSettingsSheet(UIView *from) { sg_effectsSheets++; sg_effectsFrom = from; NSLog(@"[harness] audio effects sheet requested"); }
// LyricsTools.m is not built; no lyrics action is offered.
UIAction *SGRLyricsSearchAction(NSString *trackID) { return nil; }
// ShareCards.m is not built; with no track playing, the menu offers no song card.
void SGRShareSongCard(UIView *source) {}
void SGShowTrackReleases(NSString *track, UIViewController *menu) {}
NSString *SGLyricsPiPMenuTitle(void) { return @"Open lyrics Picture in Picture"; }
void SGLyricsPiPToggle(UIView *from) { NSLog(@"[harness] lyrics PiP"); }
// LyricsStyle.m and PlayerQueue.m are not built. Playing Next presents a real navigation panel, after the
// menu's transition, so the production menu handler exercises ContextMenu.x's presentation interception.
UIMenu *SGRLyricsStyleMenu(NSString *title) {
    UIAction *choice = [UIAction actionWithTitle:@"Apple Music" image:nil identifier:nil handler:^(UIAction *picked) {}];
    return [UIMenu menuWithTitle:title image:[UIImage systemImageNamed:@"textformat"] identifier:@"lyricsStyle" options:0 children:@[choice]];
}
static __weak UIViewController *sg_modPanel;
void SGRPlayerShowQueue(UIView *from, BOOL fromBar) {
    UIViewController *root = from.window.rootViewController;
    waitFor(^BOOL { return !root.presentedViewController && !root.transitionCoordinator; }, 1, ^{
        check(root != nil && !root.presentedViewController && !root.transitionCoordinator, @"the mod panel can present after the menu");
        UIViewController *content = [UIViewController new];
        content.view.backgroundColor = UIColor.systemBlueColor;
        UINavigationController *panel = [[UINavigationController alloc] initWithRootViewController:content];
        panel.modalPresentationStyle = UIModalPresentationPageSheet;
        sg_modPanel = panel;
        [root presentViewController:panel animated:NO completion:nil];
    });
}

// Every action and submenu the menu makes, by its title, so the harness can pick or open one.
static NSMutableDictionary<NSString *, UIMenuElement *> *sg_elements;
static IMP sg_actionWithTitle, sg_menuWithTitle;
static UIAction *recordAction(id self, SEL _cmd, NSString *title, UIImage *image, NSString *identifier, UIActionHandler handler) {
    UIAction *action = ((UIAction *(*)(id, SEL, NSString *, UIImage *, NSString *, UIActionHandler))sg_actionWithTitle)(self, _cmd, title, image, identifier, handler);
    if (title) sg_elements[title] = action;
    return action;
}
static UIMenu *recordMenu(id self, SEL _cmd, NSString *title, UIImage *image, NSString *identifier, UIMenuOptions options, NSArray *children) {
    UIMenu *menu = ((UIMenu *(*)(id, SEL, NSString *, UIImage *, NSString *, UIMenuOptions, NSArray *))sg_menuWithTitle)(self, _cmd, title, image, identifier, options, children);
    if (title.length) sg_elements[title] = menu;
    return menu;
}

#pragma mark - Spotify's sheet

// Whether the song plays in a playlist, whose sheet has Hide in this playlist (`playlist` switches it off between menus),
// and whether that row is grayed out (`stalecache`'s last menu).
static BOOL sg_inPlaylist, sg_hideGrayed;

// Rows as a playlist's sheet leaves them stored: Spotify's Like row and Hide in this playlist, enabled.
static void storePlaylistRows(void) {
    SGRMenuSession *session = [SGRMenuSession new];
    session.kind = @"track";
    session.playerIdentity = SGRPlayerMenuIdentity();
    NSMutableArray *rows = [NSMutableArray array];
    for (NSArray *entry in @[@[@"Add to Liked Songs", @"18"], @[@"Hide in this playlist", @"7"], @[@"Go to album", @"1"]]) {
        SGRSheetRow *row = [SGRSheetRow new];
        row.title = entry[0];
        row.identifier = entry[1];
        row.enabled = YES;
        [rows addObject:row];
    }
    [session setValue:@[rows] forKey:@"groups"];
    [session storeRows];
}

// The rows of 9.1.78's player sheet, with their item numbers; Sleep timer last, below what the sheet shows.
static NSArray<NSArray<NSString *> *> *spotifyRows(void) {
    if (is(@"songcredits")) return @[@[@"person.2", @"Credits", @"22"]];
    if (is(@"podcast")) return @[@[@"text.badge.plus", @"Add to queue", @"11"], @[@"square.stack", @"Go to show", @"40"], @[@"square.and.arrow.up", @"Share", @"9"]];
    NSMutableArray *rows = [@[@[@"plus.circle", @"Add to playlist", @"19"], @[@"text.badge.plus", @"Add to queue", @"11"],
                              @[@"square.and.arrow.up", @"Share", @"9"]] mutableCopy];
    // Spotify's own Like row (18), as 9.1.90's and 9.2.0's sheets have it for a song not saved yet; a saved one's
    // (titleitems') has none.
    if (!is(@"titleitems") && !is(@"layout-missing")) [rows addObject:@[@"heart", @"Add to Liked Songs", @"18"]];
    // Hide in this playlist (7), the X's action, as those sheets have it in a playlist.
    if (sg_inPlaylist) [rows addObject:@[@"eye.slash", @"Hide in this playlist", @"7"]];
    [rows addObjectsFromArray:@[@[@"square.stack", @"Go to album", @"1"], @[@"quote.bubble", @"Lyrics", @"30"]]];
    if (is(@"lyrics-switch"))
        [rows insertObject:lyricsOff ? @[@"quote.bubble", @"Lyrics • Off", @"28"] : @[@"quote.bubble", @"Lyrics • On", @"29"] atIndex:0];
    for (int i = 0; i < 8; i++) [rows addObject:@[@"circle", [NSString stringWithFormat:@"Row %d", i + 1], [NSString stringWithFormat:@"%d", 60 + i]]];
    [rows addObject:@[@"moon", @"Sleep timer", @"44"]];
    return rows;
}

// The titles of Spotify's rows the menu shows as rows (the quick row has the rest).
static NSArray<NSString *> *spotifyRowTitles(void) {
    NSMutableArray<NSString *> *titles = [NSMutableArray array];
    for (NSArray<NSString *> *row in spotifyRows()) {
        if (![@[@"Add to playlist", @"Add to queue", @"Share"] containsObject:row[1]]) [titles addObject:row[1]];
    }
    return titles;
}

static NSString *sg_selected, *sg_selectedRowID;
static NSUInteger sg_spotifyTaps;
static NSUInteger sg_selectionCount;
// Hold the presentation itself, not just its rows, until the menu has released its session.
static BOOL sg_sheetHeld;
static CFTimeInterval sg_sheetAskedAt;
// When the sheet got its rows, and when its presentation completed (`slowsheet`).
static CFTimeInterval sg_rowsGivenAt, sg_sheetCompletedAt;
// The sheet waits for the harness to give it its rows (sg_rowsAfter seconds after it loads, or never).
static BOOL sg_rowsHeld, sg_rowsNever;
static NSTimeInterval sg_rowsAfter;

// A row of the mod's own in the sheet's header, as Redesigned/Playlist/PlaylistMenu.x puts Sort there.
@interface SGHarnessSortRow : UIControl
@end
@implementation SGHarnessSortRow
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    UIImageView *glyph = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"arrow.up.arrow.down"]];
    glyph.frame = CGRectMake(16, 16, 24, 24);
    [self addSubview:glyph];
    self.accessibilityLabel = @"Sort";
    [self addTarget:self action:@selector(fired) forControlEvents:UIControlEventTouchUpInside];
    return self;
}
- (void)fired {
    UIViewController *sheet = nil;
    for (UIResponder *responder = self; responder && !sheet; responder = responder.nextResponder) {
        if ([responder isKindOfClass:UINavigationController.class]) sheet = (UIViewController *)responder;
    }
    sg_selected = @"Sort";
    [sheet.presentingViewController dismissViewControllerAnimated:YES completion:^{ NSLog(@"[harness] sort fired"); }];
}
@end

// Spotify's row: an Encore ListRow, a control whose identifier is the item number, acting on touch up inside.
@interface SGHarnessListRow : UIControl
@property (nonatomic, copy) NSString *title;
@end
@implementation SGHarnessListRow
@end

@class SGHarnessPlayer;
static SGHarnessPlayer *sg_player;

@interface _TtC24ContextMenu_InternalImpl25ContextMenuViewController : UIViewController <UITableViewDataSource>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic) BOOL loaded, sleepOptions, laidOutInWindow;
- (void)giveRows;
@end

@interface _TtCE16Encore_LayoutKitO16EncoreFoundation6Encore7ListRow : UIView @end
@implementation _TtCE16Encore_LayoutKitO16EncoreFoundation6Encore7ListRow @end
@interface _TtC19LegacyUI_ECMCoreKitP33_7AC6ABDB5A3E514EA5239D6986C3C90912EncoreButton : UIButton @end
@implementation _TtC19LegacyUI_ECMCoreKitP33_7AC6ABDB5A3E514EA5239D6986C3C90912EncoreButton @end

@interface _TtC22NavigationUI_SheetImpl20TransitionController : NSObject <UIViewControllerTransitioningDelegate, UIPopoverPresentationControllerDelegate>
@property (nonatomic, weak) UIView *more;
@end
@implementation _TtC22NavigationUI_SheetImpl20TransitionController
- (UIPresentationController *)presentationControllerForPresentedViewController:(UIViewController *)presented presentingViewController:(UIViewController *)presenting sourceViewController:(UIViewController *)source {
    UIPopoverPresentationController *popover = [[UIPopoverPresentationController alloc] initWithPresentedViewController:presented presentingViewController:presenting];
    popover.sourceView = self.more;
    popover.sourceRect = self.more.bounds;
    popover.delegate = self;
    return popover;
}
- (UIModalPresentationStyle)adaptivePresentationStyleForPresentationController:(UIPresentationController *)controller traitCollection:(UITraitCollection *)traits {
    return UIModalPresentationNone;
}
@end

@interface SGHarnessPlayer : UIViewController <UIPopoverPresentationControllerDelegate>
@property (nonatomic, strong) _TtC22NavigationUI_SheetImpl20TransitionController *transition;
@property (nonatomic, strong) _TtC22NavigationUI_SheetImpl20TransitionController *creditsTransition;
@property (nonatomic, weak) UIViewController *credits;
@property (nonatomic, weak) UIButton *song;
@property (nonatomic, strong) UIButton *more, *arrow, *add;
@property (nonatomic, strong) UIControl *ban;
@property (nonatomic, strong) UIView *header, *titleElement, *addElement, *banElement;
@property (nonatomic, strong) UIStackView *titleRow;
@property (nonatomic, strong) UIView *secondTitle;
@property (nonatomic) NSUInteger arrowTaps, addTaps, banTaps, frontDowns, frontUps, frontCancels;
@property (nonatomic) BOOL started;
@property (nonatomic, weak) UINavigationController *sheet;
@property (nonatomic, weak) UIViewController *sleepSheet;
@property (nonatomic, weak) UIViewController *createSheet;
- (void)presentSleepOptions;
- (void)presentMenuSheet;
- (UIButton *)front;
@end

@implementation _TtC24ContextMenu_InternalImpl25ContextMenuViewController

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (self.view.window) self.laidOutInWindow = YES;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0.07 alpha:1];
    self.loaded = self.sleepOptions || !sg_rowsHeld;
    self.table = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
    self.table.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.table.rowHeight = 64;
    self.table.dataSource = self;
    self.table.allowsSelection = NO;
    [self.table registerClass:UITableViewCell.class forCellReuseIdentifier:@"row"];
    if (is(@"sort")) {
        UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 100, 56)];
        SGHarnessSortRow *sort = [[SGHarnessSortRow alloc] initWithFrame:header.bounds];
        sort.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        [header addSubview:sort];
        self.table.tableHeaderView = header;
    }
    [self.view addSubview:self.table];
    if (!self.loaded && !sg_rowsNever && sg_rowsAfter > 0) {
        __weak typeof(self) weakSelf = self;
        after(sg_rowsAfter, ^{ [weakSelf giveRows]; });
    }
}

- (void)giveRows {
    if (self.loaded) return;
    self.loaded = YES;
    sg_rowsGivenAt = CACurrentMediaTime();
    [self.table reloadData];
    NSLog(@"[harness] the sheet has its rows");
}

- (NSArray<NSArray<NSString *> *> *)rows {
    if (self.sleepOptions) return @[@[@"timer", @"1 minute", @"s1"], @[@"timer", @"5 minutes", @"s5"]];
    return spotifyRows();
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.loaded ? self.rows.count : 0;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"row" forIndexPath:indexPath];
    for (UIView *old in cell.contentView.subviews) [old removeFromSuperview];
    NSArray<NSString *> *row = self.rows[indexPath.row];
    SGHarnessListRow *control = [[SGHarnessListRow alloc] initWithFrame:cell.contentView.bounds];
    control.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    control.accessibilityIdentifier = row[2];
    control.title = row[1];
    [control addTarget:self action:@selector(rowTapped:) forControlEvents:UIControlEventTouchUpInside];
    UIImageView *glyph = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:row[0]]];
    glyph.frame = CGRectMake(16, 20, 24, 24);
    glyph.tintColor = UIColor.whiteColor;
    [control addSubview:glyph];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(56, 0, 280, 64)];
    title.text = row[1];
    // Lyrics grayed out, as for a track no source has them for.
    BOOL grayed = [row[1] isEqualToString:@"Lyrics"] || (sg_hideGrayed && [row[1] isEqualToString:@"Hide in this playlist"]);
    title.textColor = grayed ? [UIColor colorWithWhite:1 alpha:0.3] : UIColor.whiteColor;
    [control addSubview:title];
    [cell.contentView addSubview:control];
    cell.backgroundColor = UIColor.clearColor;
    return cell;
}

// Share opens a page of its own inside the sheet; Sleep timer opens its options, inside the sheet 0.3 s later
// (`sleep`) or as a context menu sheet of its own presented from the player (`sleeppresent`).
- (void)rowTapped:(SGHarnessListRow *)row {
    sg_selectionCount++;
    sg_selected = row.title;
    sg_selectedRowID = row.accessibilityIdentifier;
    if ([row.title hasPrefix:@"Lyrics • "]) lyricsOff = !lyricsOff;
    NSLog(@"[harness] selected %@", row.title);
    if (is(@"songcredits")) {
        UIViewController *panel = [UIViewController new];
        panel.preferredContentSize = CGSizeMake(220, 120);
        panel.modalPresentationStyle = UIModalPresentationCustom;
        sg_player.creditsTransition = [_TtC22NavigationUI_SheetImpl20TransitionController new];
        sg_player.creditsTransition.more = self.table;
        panel.transitioningDelegate = sg_player.creditsTransition;
        sg_player.credits = panel;
        UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
        [close setTitle:@"Close credits" forState:UIControlStateNormal];
        close.frame = CGRectMake(20, 20, 160, 48);
        [close addAction:[UIAction actionWithHandler:^(UIAction *action) {
            [sg_player dismissViewControllerAnimated:NO completion:nil];
        }] forControlEvents:UIControlEventTouchUpInside];
        [panel.view addSubview:close];
        check(self.table.window && self.table.window != sg_player.view.window, @"Credits starts from Spotify's hidden table");
        sg_player.song.frame = CGRectOffset(sg_player.song.frame, -60, 0);
        [self presentViewController:panel animated:NO completion:nil];
        return;
    }
    if (is(@"player-presenter")) {
        UIViewController *panel = [UIViewController new];
        panel.modalPresentationStyle = UIModalPresentationPageSheet;
        panel.sheetPresentationController.detents = @[UISheetPresentationControllerDetent.largeDetent];
        sg_player.sleepSheet = panel;
        [self presentViewController:panel animated:NO completion:nil];
        return;
    }
    // The action ran but Spotify left its original card presented.
    if (is(@"pinned-icons") || is(@"layout-open")) return;
    UINavigationController *navigation = self.navigationController;
    if ([row.title isEqualToString:@"Share"] || ([row.title isEqualToString:@"Sleep timer"] && !is(@"sleeppresent"))) {
        after([row.title isEqualToString:@"Share"] ? 0 : 0.3, ^{
            UIViewController *page = [UIViewController new];
            page.title = [row.title stringByAppendingString:@" page"];
            page.view.backgroundColor = UIColor.darkGrayColor;
            [navigation pushViewController:page animated:YES];
        });
        return;
    }
    if ([row.title isEqualToString:@"Sleep timer"]) {
        // As on the phone: the card stays while Spotify presents the timer's own sheet from the player.
        after(0.3, ^{ [sg_player presentSleepOptions]; });
        return;
    }
    [navigation.presentingViewController dismissViewControllerAnimated:YES completion:nil];
}

@end

@interface SGHarnessNowPlayingOverlayContainer : UIViewController
@end
@implementation SGHarnessNowPlayingOverlayContainer
@end

// A controller of Spotify's own presented in place of the sheet's navigation controller, which it puts the sheet
// into only as it appears (`wrapped`), as NavigationUI_SheetImpl.ContainerViewController does on the phone.
__attribute__((objc_runtime_name("NavigationUI_SheetImpl.ContainerViewController")))
@interface SGHarnessWrapper : UIViewController
@property (nonatomic, strong) UINavigationController *inner;
- (void)attachSheet;
@end
@implementation SGHarnessWrapper
- (BOOL)shouldAutomaticallyForwardAppearanceMethods {
    return !is(@"legacy-reopen-late") && [super shouldAutomaticallyForwardAppearanceMethods];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (!is(@"legacy-reopen-late")) [self attachSheet];
}
- (void)attachSheet {
    if (self.inner.parentViewController) return;
    [self addChildViewController:self.inner];
    self.inner.view.frame = self.view.bounds;
    self.inner.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.inner.view];
    [self.inner didMoveToParentViewController:self];
}
@end

#pragma mark - the Library's Create sheet

// Spotify's Create sheet as the Library header's + brings it up, under its class name
// (PlaylistCreation_SheetPageImpl.BICreatePlaylistSheetViewController, whose own viewWillAppear: and
// viewDidLayoutSubviews ContextMenu.x hooks: both are its own on 9.1.90 and 9.2.0, notes/spotify-*/data/di-objc-*.txt).
// Its rows are controls with id=Components.UI.CreateMenuItemRow acting on touch up inside, each a glyph, a 17pt title
// and a 13pt line under it, in Korean; one has a promotional badge set smaller above its title. A pick dismisses
// the sheet, as Spotify's does before its next screen.
static NSString *sg_created;
static NSUInteger sg_creates, sg_createRequests;
static __weak UITextField *sg_nameField;

@interface SGHarnessDimmingView : UIView @end
@implementation SGHarnessDimmingView @end

@interface SGHarnessCreateRow : UIControl
@property (nonatomic, copy) NSString *title;
@end
@implementation SGHarnessCreateRow
@end

// Exercise disappearance delivery after UIKit releases the presenter, independently of its animation timing.
@interface SGHarnessLateNamingSheet : UIViewController
@end
@implementation SGHarnessLateNamingSheet
- (void)viewDidDisappear:(BOOL)animated {
    __weak UIViewController *create = sg_player.createSheet;
    waitFor(^BOOL { return !create; }, 3, ^{ [super viewDidDisappear:animated]; });
}
@end

@interface _TtC30PlaylistCreation_SheetPageImpl35BICreatePlaylistSheetViewController : UIViewController
@end

@implementation _TtC30PlaylistCreation_SheetPageImpl35BICreatePlaylistSheetViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.darkGrayColor;
    NSString *title = is(@"legacy-create-direct-wrapped-naming") && sg_createRequests == 2 ? @"새 플레이리스트" : @"플레이리스트";
    NSArray<NSArray<NSString *> *> *rows = @[@[@"music.note.list", title, @"곡이나 에피소드로 플레이리스트 만들기", @""],
                                             @[@"person.2", @"블렌드", @"친구들의 취향을 하나의 플레이리스트로", @"새 기능"]];
    CGFloat y = 40;
    for (NSArray<NSString *> *spec in rows) {
        SGHarnessCreateRow *row = [[SGHarnessCreateRow alloc] initWithFrame:CGRectMake(0, y, 402, 72)];
        row.accessibilityIdentifier = @"Components.UI.CreateMenuItemRow";
        row.title = spec[1];
        UIImageView *glyph = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:spec[0]]];
        glyph.frame = CGRectMake(16, 24, 24, 24);
        [row addSubview:glyph];
        NSArray<NSArray *> *labels = @[@[spec[3], @11, @4], @[spec[1], @17, @20], @[spec[2], @13, @44]];
        for (NSArray *label in labels) {
            if (![label[0] length]) continue;
            UILabel *text = [[UILabel alloc] initWithFrame:CGRectMake(56, [label[2] doubleValue], 300, ceil([label[1] doubleValue] * 1.3))];
            text.text = label[0];
            text.font = [UIFont systemFontOfSize:[label[1] doubleValue]];
            [row addSubview:text];
        }
        [row addTarget:self action:@selector(picked:) forControlEvents:UIControlEventTouchUpInside];
        [self.view addSubview:row];
        y += 72;
    }
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
}

- (void)picked:(SGHarnessCreateRow *)row {
    sg_creates++;
    sg_created = row.title;
    NSLog(@"[harness] Spotify's Create row %@ ran", row.title);
    if ([scenario() hasPrefix:@"create-naming"] || [scenario() hasSuffix:@"-naming"]) {
        UIViewController *naming = is(@"create-naming") && sg_creates == 2 ? [SGHarnessLateNamingSheet new] : [UIViewController new];
        naming.modalPresentationStyle = UIModalPresentationPageSheet;
        naming.view.backgroundColor = UIColor.systemBackgroundColor;
        UITextField *field = [[UITextField alloc] initWithFrame:CGRectMake(20, 64, 250, 44)];
        [naming.view addSubview:field];
        sg_nameField = field;
        [self presentViewController:naming animated:NO completion:^{
            check([field becomeFirstResponder], @"the naming sheet starts editing");
        }];
        return;
    }
    if (is(@"legacy-create-deferred")) {
        dispatch_async(dispatch_get_main_queue(), ^{
            check(!HarnessFocus, @"focus returned before the scheduled dismissal");
            [self.presentingViewController dismissViewControllerAnimated:NO completion:nil];
        });
        return;
    }
    [self.presentingViewController dismissViewControllerAnimated:YES completion:nil];
}
@end

// A controller presented empty for the Create sheet, the sheet put into it only once that presentation is over and
// with no appearance calls forwarded to it (`create-wrapped`): the sheet's first pass is a layout in the window, the
// presentation done, and the presentation hook saw no sheet.
@interface SGHarnessLateWrapper : UIViewController
@end
@implementation SGHarnessLateWrapper
- (BOOL)shouldAutomaticallyForwardAppearanceMethods {
    return NO;
}
@end

#pragma mark - the player

static UIView *menuView(UIView *root) {
    // UIKit can keep the dismissed menu in its window at alpha zero; it is no longer an open menu.
    if (root.hidden || root.alpha == 0) return nil;
    if ([NSStringFromClass(root.class) isEqualToString:@"_UIContextMenuView"]) return root;
    for (UIView *child in root.subviews) {
        UIView *found = menuView(child);
        if (found) return found;
    }
    return nil;
}

// Ordinary primary-action buttons are converted to dropdowns on legacy iOS.
@interface SGHarnessUIKitMenuButton : UIButton <SGRDropdownSessionSource>
@end
@implementation SGHarnessUIKitMenuButton
@end

static UIView *openMenu(void) {
    for (UIWindowScene *scene in UIApplication.sharedApplication.connectedScenes) {
        for (UIWindow *window in scene.windows) {
            UIView *found = menuView(window);
            if (found) return found;
        }
    }
    return nil;
}

static UIButton *dropdownRow(UIView *root, NSString *title) {
    if ([root isKindOfClass:UIButton.class] && [((UIButton *)root).configuration.title isEqual:title]) return (id)root;
    for (UIView *child in root.subviews) {
        UIButton *button = dropdownRow(child, title);
        if (button) return button;
    }
    return nil;
}

// Whether `element`, or an item laid out in it (not one in a submenu), has `title` or that subtitle.
static BOOL laidOut(UIMenuElement *element, NSString *title) {
    if ([element.title isEqualToString:title] || [element.subtitle isEqualToString:title]) return YES;
    if (![element isKindOfClass:UIMenu.class]) return NO;
    UIMenu *menu = (UIMenu *)element;
    if (menu.title.length && !(menu.options & UIMenuOptionsDisplayInline)) return NO;
    for (UIMenuElement *child in menu.children) if (laidOut(child, title)) return YES;
    return NO;
}

// Whether the open menu has an item reading exactly `title`: a label on screen, or an item of the menu laid out
// below the screen's fold (the player's menu, Spotify's rows in place, is taller than the screen).
static BOOL menuShows(NSString *title) {
    __block BOOL found = NO;
    UIView *menu = openMenu();
    if (menu) {
        [sg_player.front.contextMenuInteraction updateVisibleMenuWithBlock:^UIMenu *(UIMenu *visible) {
            found = laidOut(visible, title);
            return visible;
        }];
        if (found) return YES;
    }
    void (^walk)(UIView *);
    __block __weak void (^weakWalk)(UIView *);
    weakWalk = walk = ^(UIView *view) {
        if ([view isKindOfClass:UILabel.class] && !view.hidden && view.window && [((UILabel *)view).text isEqualToString:title]) found = YES;
        for (UIView *child in view.subviews) weakWalk(child);
    };
    if (menu) walk(menu);
    return found;
}

static BOOL menuShowsAll(NSArray<NSString *> *titles) {
    for (NSString *title in titles) if (!menuShows(title)) return NO;
    return YES;
}

static BOOL menuShowsAny(NSArray<NSString *> *titles) {
    for (NSString *title in titles) if (menuShows(title)) return YES;
    return NO;
}

// The open menu's first level in order, whether on screen or scrolled past: actions by title, a submenu by its title in
// brackets, an inline group's children in place, Spotify's rows not in yet as <loading>.
static void flatten(UIMenuElement *element, NSMutableArray<NSString *> *titles) {
    if ([element isKindOfClass:UIDeferredMenuElement.class]) {
        [titles addObject:@"<loading>"];
        return;
    }
    if ([element isKindOfClass:UIMenu.class]) {
        UIMenu *menu = (UIMenu *)element;
        if (menu.title.length && !(menu.options & UIMenuOptionsDisplayInline)) {
            [titles addObject:[NSString stringWithFormat:@"[%@]", menu.title]];
            return;
        }
        for (UIMenuElement *child in menu.children) flatten(child, titles);
        return;
    }
    [titles addObject:element.title ?: @""];
}

static UIMenu *visibleMenu(UIButton *front) {
    __block UIMenu *visible = nil;
    [front.contextMenuInteraction updateVisibleMenuWithBlock:^UIMenu *(UIMenu *menu) {
        visible = menu;
        return menu;
    }];
    return visible;
}

static NSArray<NSString *> *shownOrder(UIButton *front) {
    UIMenu *visible = visibleMenu(front);
    NSMutableArray<NSString *> *titles = [NSMutableArray array];
    if (visible) flatten(visible, titles);
    return titles;
}

// Whether `titles` holds each of `want`, in that order.
static BOOL inOrder(NSArray<NSString *> *titles, NSArray<NSString *> *want) {
    NSUInteger from = 0;
    for (NSString *title in want) {
        NSUInteger at = from < titles.count ? [titles indexOfObject:title inRange:NSMakeRange(from, titles.count - from)] : NSNotFound;
        if (at == NSNotFound) return NO;
        from = at + 1;
    }
    return YES;
}

static void pickElement(UIMenuElement *element) {
    UIView *menu = openMenu();
    if (menu && element) ((void (*)(id, SEL, id))objc_msgSend)(menu, NSSelectorFromString(@"_handleSelectionForElement:"), element);
}

static void pick(NSString *title) {
    UIMenuElement *element = sg_elements[title];
    NSLog(@"[harness] picking %@ (%@)", title, element ? @"made" : @"never made");
    pickElement(element);
}

@implementation SGHarnessPlayer

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.25 green:0.1 blue:0.2 alpha:1];
    // Spotify's header row (trees/clean/player/01.txt: HeaderElementsUnit's view is a 402x48 row holding the
    // down arrow, 48x48 at x 12, and the ⋯, 48x48 at the trailing edge). PlayerHeader.x puts both away and hands
    // the ⋯ over, whose action brings the sheet up.
    self.header = [[UIView alloc] initWithFrame:CGRectMake(0, 70, 402, 48)];
    [self.view addSubview:self.header];
    self.arrow = [self headerButton:@"chevron.down" at:12 identifier:@"now-playing-minimize-button" label:@"Minimize"];
    if (![scenario() hasPrefix:@"player-late-header"]) [self mountHeaderMore];
    // Spotify's title row (trees/clean, player-off-full-tree.txt:1886-1896): the title's element, then the X's (24pt
    // wide, hidden unless Spotify offers it) and the add button's (48x48), arranged in a stack 24pt in from the sides.
    self.titleRow = [[UIStackView alloc] initWithFrame:CGRectMake(24, 560, 354, 48)];
    self.titleRow.alignment = UIStackViewAlignmentCenter;
    if (is(@"star") || is(@"beside")) {
        UIView *stack = [[UIView alloc] initWithFrame:CGRectMake(0, 512, 393, 300)];
        UIView *info = [[UIView alloc] initWithFrame:CGRectMake(0, 40, 393, 64)];
        self.titleRow.frame = CGRectMake(32, 8, 329, 48);
        stack.clipsToBounds = info.clipsToBounds = self.titleRow.clipsToBounds = YES;
        [self.view addSubview:stack];
        [stack addSubview:info];
        [info addSubview:self.titleRow];
    } else [self.view addSubview:self.titleRow];
    self.titleElement = [UIView new];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 200, 25)];
    title.text = @"Paradise City";
    title.accessibilityIdentifier = @"now-playing-title-label";
    [self.titleElement addSubview:title];
    [self.titleElement.heightAnchor constraintEqualToConstant:44].active = YES;
    [self.titleElement setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    // The X is an Encore button, a UIControl that is no UIButton (9.2.0's tree: Encore.Button.Tertiary).
    self.banElement = [self titleButton:nil width:24 identifier:@"feedback_headunit_right_ban_button_accessibility_identifier" label:@"Don't play this"];
    self.ban = self.banElement.subviews.firstObject;
    [self.ban addTarget:self action:@selector(banTapped) forControlEvents:UIControlEventTouchUpInside];
    self.banElement.hidden = YES;
    // Spotify's words for its add button (9.2.0's tree), which say nothing of what a tap on a saved song's does.
    self.addElement = [self titleButton:@"plus.circle" width:48 identifier:@"Components.UI.AddToButton" label:@"Add to playlist"];
    self.add = self.addElement.subviews.firstObject;
    [self.add addTarget:self action:@selector(addTapped) forControlEvents:UIControlEventTouchUpInside];
    for (UIView *element in @[self.titleElement, self.banElement, self.addElement]) [self.titleRow addArrangedSubview:element];
    if (is(@"animated")) {
        UIView *secondRow = [[UIView alloc] initWithFrame:CGRectOffset(self.titleRow.frame, 0, -60)];
        self.secondTitle = [UIView new];
        [secondRow addSubview:self.secondTitle];
        [self.view addSubview:secondRow];
    }
    [self.view layoutIfNeeded];
    // The press the ⋯'s targets listen to: down, and up or drag out (not the cancel UIKit sends as the menu comes up,
    // which the mod's button turns into a touch up outside once the menu ends).
    [self.front addTarget:self action:@selector(frontDown) forControlEvents:UIControlEventTouchDown];
    [self.front addTarget:self action:@selector(frontUp) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchDragExit];
    [self.front addTarget:self action:@selector(frontCancel) forControlEvents:UIControlEventTouchCancel];
}

// As PlayerHeader.x does on every layout of Spotify's header unit, and PlayerLyrics.x on every one of its title row.
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    SGRPlayerMenuWatch(self.more);
    if (is(@"star") || is(@"beside")) SGRShownTitleWatch(self.titleRow.superview);
    SGRPlayerMenuInTitleRow(self.titleElement);
    if (self.secondTitle) SGRPlayerMenuInTitleRow(self.secondTitle);
}

- (void)mountHeaderMore {
    self.more = [self headerButton:@"ellipsis" at:342 identifier:@"Context menu" label:@"More options"];
    [self.more addTarget:self action:@selector(moreTapped) forControlEvents:UIControlEventTouchUpInside];
}

- (UIButton *)headerButton:(NSString *)symbol at:(CGFloat)x identifier:(NSString *)identifier label:(NSString *)label {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setImage:[UIImage systemImageNamed:symbol] forState:UIControlStateNormal];
    button.frame = CGRectMake(x, 0, 48, 48);
    button.accessibilityIdentifier = identifier;
    button.accessibilityLabel = label;
    button.alpha = 0;
    [self.header addSubview:button];
    return button;
}

// A button of the title row in an element of its own, as Spotify's ElementView holds each: a UIButton drawing
// `symbol`, or with none a plain UIControl.
- (UIView *)titleButton:(NSString *)symbol width:(CGFloat)width identifier:(NSString *)identifier label:(NSString *)label {
    UIView *element = [UIView new];
    [element.widthAnchor constraintEqualToConstant:width].active = YES;
    [element.heightAnchor constraintEqualToConstant:48].active = YES;
    UIControl *button = symbol ? [UIButton buttonWithType:UIButtonTypeSystem] : [UIControl new];
    if (symbol) [(UIButton *)button setImage:[UIImage systemImageNamed:symbol] forState:UIControlStateNormal];
    button.frame = CGRectMake(0, 0, width, 48);
    button.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    button.accessibilityIdentifier = identifier;
    button.accessibilityLabel = label;
    [element addSubview:button];
    return element;
}

- (void)addTapped {
    self.addTaps++;
    NSLog(@"[harness] Spotify's add button action ran");
}

- (void)banTapped {
    self.banTaps++;
    NSLog(@"[harness] Spotify's X action ran");
}

- (void)frontDown {
    self.frontDowns++;
}

- (void)frontUp {
    self.frontUps++;
}

- (void)frontCancel {
    self.frontCancels++;
}

// A finger on `button`'s middle.
- (void)touch:(UIView *)button {
    CGPoint middle = [button convertPoint:CGPointMake(CGRectGetMidX(button.bounds), CGRectGetMidY(button.bounds)) toView:nil];
    NSLog(@"[harness] a finger taps %@ at %@ (hit view %@)", button.accessibilityIdentifier, NSStringFromCGPoint(middle),
          NSStringFromClass([button.window hitTest:middle withEvent:nil].class));
    SGHarnessTap(button.window, middle);
}

// What Spotify's ⋯ does: build its sheet and present it, animated.
- (void)moreTapped {
    sg_spotifyTaps++;
    sg_sheetAskedAt = CACurrentMediaTime();
    NSLog(@"[harness] Spotify's ⋯ action ran");
    if (!sg_sheetHeld) [self presentMenuSheet];
}

- (void)presentMenuSheet {
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:[_TtC24ContextMenu_InternalImpl25ContextMenuViewController new]];
    self.sheet = navigation;
    if (is(@"songs") || is(@"songcredits")) {
        navigation.modalPresentationStyle = UIModalPresentationCustom;
        self.transition = [_TtC22NavigationUI_SheetImpl20TransitionController new];
        self.transition.more = self.song;
        navigation.transitioningDelegate = self.transition;
    } else if (is(@"popover")) {
        // As on an iPad (9.2.0): a popover from Spotify's ⋯, in the app's window, kept a popover at any width.
        navigation.modalPresentationStyle = UIModalPresentationPopover;
        navigation.popoverPresentationController.sourceView = self.more;
        navigation.popoverPresentationController.sourceRect = self.more.bounds;
        navigation.popoverPresentationController.delegate = self;
    }
    if (is(@"notup") || is(@"notup-stored")) {
        // A popover anchored to the ⋯ as a source item, not a source view, which the mod does not move: UIKit drops it
        // from the mod's window as it did Spotify's iPad popover, so the sheet is taken and never up.
        navigation.modalPresentationStyle = UIModalPresentationPopover;
        navigation.popoverPresentationController.sourceItem = self.more;
        navigation.popoverPresentationController.delegate = self;
    }
    if (is(@"wrapped") || [scenario() hasPrefix:@"delayed-wrapped-"] || [scenario() hasPrefix:@"legacy-reopen-"]) {
        SGHarnessWrapper *wrapper = [SGHarnessWrapper new];
        wrapper.inner = navigation;
        if (is(@"legacy-reopen-late")) {
            [self presentViewController:wrapper animated:NO completion:^{ [wrapper attachSheet]; }];
            return;
        }
        UIViewController *presenter = self;
        if (is(@"delayed-wrapped-pick")) {
            presenter = [SGHarnessNowPlayingOverlayContainer new];
            [self addChildViewController:presenter];
            [self.view addSubview:presenter.view];
            [presenter didMoveToParentViewController:self];
        }
        [presenter presentViewController:wrapper animated:YES completion:nil];
        return;
    }
    [self presentViewController:navigation animated:YES completion:nil];
}

- (UIModalPresentationStyle)adaptivePresentationStyleForPresentationController:(UIPresentationController *)controller
                                                               traitCollection:(UITraitCollection *)traits {
    return UIModalPresentationNone;
}

// What the Library header's + does: Spotify's Create sheet in a navigation controller, presented animated; in
// `create-wrapped`, an empty wrapper presented first and the sheet put in once it is up.
- (void)presentCreateSheet {
    sg_createRequests++;
    if (sg_createRequests == 2 && [scenario() hasPrefix:@"legacy-create-direct"])
        check(dropdownRow(self.view.window, @"플레이리스트") != nil, @"cached Create rows displayed before the second sheet");
    if (is(@"legacy-create-direct-interrupt") && sg_createRequests == 2) {
        UIViewController *other = [UIViewController new];
        [self presentViewController:other animated:NO completion:nil];
        return;
    }
    UIViewController *create = [_TtC30PlaylistCreation_SheetPageImpl35BICreatePlaylistSheetViewController new];
    if (is(@"create-wrapped") || is(@"create-naming-wrapped") || is(@"legacy-create-direct-wrapped-naming")) {
        SGHarnessLateWrapper *wrapper = [SGHarnessLateWrapper new];
        self.createSheet = wrapper;
        [self presentViewController:wrapper animated:YES completion:^{
            [wrapper addChildViewController:create];
            create.view.frame = wrapper.view.bounds;
            [wrapper.view addSubview:create.view];
            [create didMoveToParentViewController:wrapper];
        }];
        return;
    }
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:create];
    if (is(@"legacy-create-self-dismiss")) {
        SGHarnessWrapper *wrapper = [SGHarnessWrapper new];
        wrapper.inner = navigation;
        self.createSheet = wrapper;
        [self presentViewController:wrapper animated:YES completion:nil];
        return;
    }
    self.createSheet = navigation;
    [self presentViewController:navigation animated:YES completion:nil];
}

// The Create sheet's rows laid out in a window.
- (BOOL)createRowsUp {
    __block BOOL up = NO;
    SGForEachView(self.createSheet.viewIfLoaded, ^(UIView *view) {
        if ([view.accessibilityIdentifier isEqualToString:@"Components.UI.CreateMenuItemRow"] && view.window) up = YES;
    });
    return up;
}

// The Create sheet seen as Spotify's: in the app's window, its container opaque.
- (BOOL)createShown {
    UIView *container = self.createSheet.presentationController.containerView;
    return self.createSheet.viewIfLoaded.window && container && container.alpha == 1;
}

- (void)checkWholeCreateDismissalFrom:(UIButton *)plus completion:(dispatch_block_t)finish {
    CFTimeInterval pickedAt = CACurrentMediaTime();
    BOOL animations = UIView.areAnimationsEnabled;
    [UIView setAnimationsEnabled:NO];
    pick(@"플레이리스트");
    waitFor(^BOOL { return sg_nameField.isFirstResponder; }, 3, ^{
        [self dismissViewControllerAnimated:NO completion:^{
            waitFor(^BOOL { return !self.createSheet; }, 3, ^{
                [UIView setAnimationsEnabled:animations];
                check(!self.presentedViewController, @"Spotify dismissed both naming and Create");
                [self touch:plus];
                waitFor(^BOOL { return self.createSheet != nil; }, 3, ^{
                    check(CACurrentMediaTime() - pickedAt < 1, @"the next + presented Create before the old pick settled");
                    waitFor(^BOOL { return openMenu() || self.createShown; }, 3, ^{
                        check(openMenu() && !self.createShown, @"a whole-stack dismissal immediately frees + for a new menu");
                        finish();
                    });
                });
            });
        }];
    });
}

- (void)checkNamingSheetFrom:(UIButton *)plus completion:(dispatch_block_t)finish {
    pick(@"플레이리스트");
    waitFor(^BOOL { return sg_nameField.isFirstResponder; }, 3, ^{
        UIViewController *create = self.createSheet;
        UIViewController *naming = create.presentedViewController;
        dispatch_block_t cancel = ^{
            [naming dismissViewControllerAnimated:NO completion:^{
                dispatch_async(dispatch_get_main_queue(), ^{
                    check(!self.presentedViewController || create.isBeingDismissed,
                          @"cancelling only the name immediately dismisses hidden Create");
                    waitFor(^BOOL { return !self.presentedViewController; }, 3, ^{
                        [self touch:plus];
                        waitFor(^BOOL { return openMenu() != nil; }, 3, ^{
                            check(self.createRowsUp && !self.createShown, @"the next + tap opens a fresh Create menu");
                            if (is(@"create-naming")) [self checkWholeCreateDismissalFrom:plus completion:finish];
                            else finish();
                        });
                    });
                });
            }];
        };
        if (is(@"create-naming-wrapped")) {
            cancel();
            return;
        }
        after(1.5, ^{
            UITextField *field = sg_nameField;
            check(self.presentedViewController == create && create.presentedViewController == naming &&
                  !self.createShown && field.window == self.view.window && field.isFirstResponder,
                  @"the naming sheet stays presented and editing past settle");
            CGPoint point = [field convertPoint:CGPointMake(10, 10) toView:field.window];
            check([[field.window hitTest:point withEvent:nil] isDescendantOfView:field], @"the name field accepts touches");
            [field insertText:@"Mix"];
            check([field.text isEqual:@"Mix"], @"the name field accepts text past settle");
            UIViewController *cover = [UIViewController new];
            cover.modalPresentationStyle = UIModalPresentationFullScreen;
            [naming presentViewController:cover animated:NO completion:^{
                dispatch_async(dispatch_get_main_queue(), ^{
                    check(cover.view.window && naming.presentedViewController == cover &&
                          self.presentedViewController == create, @"covering the naming sheet preserves the stack");
                    [cover dismissViewControllerAnimated:NO completion:^{
                        dispatch_async(dispatch_get_main_queue(), ^{
                            check(naming.view.window && create.presentedViewController == naming && !self.createShown,
                                  @"closing the cover returns to the naming sheet over hidden Create");
                            cancel();
                        });
                    }];
                });
            }];
        });
    });
}

- (void)presentSleepOptions {
    _TtC24ContextMenu_InternalImpl25ContextMenuViewController *options = [_TtC24ContextMenu_InternalImpl25ContextMenuViewController new];
    options.sleepOptions = YES;
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:options];
    self.sleepSheet = navigation;
    NSLog(@"[harness] Spotify presents the sleep timer's own sheet");
    [self presentViewController:navigation animated:YES completion:nil];
}

// The ⋯ beside the title: the mod's button in the title row.
- (UIButton *)front {
    for (UIView *view in self.titleRow.subviews) if ([NSStringFromClass(view.class) isEqualToString:@"SGRMenuFront"]) return (UIButton *)view;
    return nil;
}

// A finger's tap on the ⋯, which opens its menu on the touch down, as UIKit opens any button's menu. The time from
// the touch down to the menu on screen, looked at every 10 ms.
- (void)tap:(void (^)(CFTimeInterval took))up {
    CFTimeInterval tapped = CACurrentMediaTime();
    [self touch:self.front];
    waitFor(^BOOL { return openMenu() != nil; }, 3, ^{
        CFTimeInterval took = CACurrentMediaTime() - tapped;
        NSLog(@"[harness] the menu view is on screen %.0f ms after the touch down", took * 1000);
        if (up) up(openMenu() ? took : -1);
    });
}

- (UIWindow *)sheetWindow {
    return self.sheet.viewIfLoaded.window;
}

- (CGFloat)sheetAlpha {
    UIViewController *outer = self.sheet;
    while (outer.parentViewController) outer = outer.parentViewController;
    UIView *container = outer.presentationController.containerView;
    return container ? container.alpha : -1;
}

// Seen: in the app's window, or in the mod's window raised over it, its container opaque.
- (BOOL)sheetShown {
    UIWindow *window = self.sheetWindow;
    return window && self.sheetAlpha == 1 && (window == self.view.window || window.windowLevel > self.view.window.windowLevel);
}

- (BOOL)sheetGone {
    return !self.sheet.viewIfLoaded.window;
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (self.started) return;
    self.started = YES;
    HarnessWhen(@"active player window ready for a finger", ^BOOL {
                    UIWindow *window = self.view.window;
                    return window.isKeyWindow && window.windowScene.activationState == UISceneActivationStateForegroundActive && !self.transitionCoordinator;
                },
                ^{ [self run:scenario()]; });
}

static NSArray<NSString *> *quickTitles(void) {
    return @[@"Share", @"Add to Playlist", @"Add to Queue"];
}

static UIMenu *moreMenu(UIMenu *root) {
    for (UIMenuElement *item in root.children) if ([item.title isEqual:@"More"]) return (UIMenu *)item;
    return nil;
}

static NSArray *moreTitles(UIMenu *root) {
    UIMenu *more = moreMenu(root);
    if (!more) return nil;
    NSMutableArray *titles = [NSMutableArray array];
    for (UIMenuElement *child in more.children) flatten(child, titles);
    return titles;
}

static BOOL noIcons(UIMenuElement *item) {
    if (item.image) return NO;
    if ([item isKindOfClass:UIMenu.class])
        for (UIMenuElement *child in ((UIMenu *)item).children) if (!noIcons(child)) return NO;
    return YES;
}

- (void)checkLayout:(NSString *)run finish:(dispatch_block_t)finish {
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    BOOL reverse = is(@"layout-reverse"), missing = is(@"layout-missing"), fail = is(@"layout-failure");
    [prefs setObject:reverse
        ? @{@"main": @[@"sound", @"spotify", @"background"], @"more": @[@"hide", @"save", @"queue"]}
        : @{@"main": @[@"background", @"hide", @"save", @"lyricsStyle", @"lyricsPiP"], @"more": @[@"queue", @"spotify", @"audioEffects", @"sound"]}
        forKey:SGRKeyPlayerMenuLayout];
    if (missing || fail) storePlaylistRows();
    sg_rowsHeld = YES;
    sg_inPlaylist = !missing;
    self.banElement.hidden = NO;
    [self.view layoutIfNeeded];
    [self tap:^(CFTimeInterval took) {
        waitFor(^BOOL { return self.sheetWindow != nil; }, 3, ^{
            NSArray *lead = reverse ? moreTitles(visibleMenu(self.front)) : shownOrder(self.front);
            check(inOrder(lead, missing || fail ? @[@"Hide in this playlist", @"Add to Liked Songs"] : @[@"Don't play this", @"Save to Your Library"]),
                  @"configured lead slots reflect cached rows or loading");
            if (is(@"layout-open")) {
                pick(@"More");
                waitFor(^BOOL { return menuShows(@"Playing Next"); }, 3, ^{
                    [self.mockSheet giveRows];
                    waitFor(^BOOL { return menuShows(@"Go to album"); }, 3, ^{
                        check(!self.sheetShown && !sg_selectionCount, @"opening More leaves Spotify's card unseen without selecting a row");
                        pick(@"Go to album");
                        [self gone:@"picked from the open More submenu" selected:@"Go to album" from:CACurrentMediaTime() finish:finish];
                    });
                });
                return;
            }
            if (!fail) [self.mockSheet giveRows];
            NSString *last = fail ? @"Spotify's options did not load" : @"Sleep timer";
            waitFor(^BOOL {
                return [(reverse ? shownOrder(self.front) : moreTitles(visibleMenu(self.front))) containsObject:last];
            }, 6, ^{
                NSMutableArray *spotify = fail ? [NSMutableArray arrayWithObject:last] : [spotifyRowTitles() mutableCopy];
                [spotify removeObjectsInArray:@[@"Hide in this playlist", @"Add to Liked Songs"]];
                NSArray *controls = missing || fail ? @[@"Don't play this", @"Save to Your Library"] : @[@"Hide in this playlist", @"Add to Liked Songs"];
                NSMutableArray *main = [quickTitles() mutableCopy], *more = [NSMutableArray array];
                if (reverse) {
                    [main addObject:@"Speed, Pitch & Reverb"];
                    [main addObjectsFromArray:spotify];
                    [main addObjectsFromArray:@[@"Customize Player", @"Audio effects", @"Open lyrics Picture in Picture", @"[Lyrics Style]"]];
                    [more addObjectsFromArray:controls];
                    [more addObject:@"Playing Next"];
                } else {
                    [main addObject:@"Customize Player"];
                    [main addObjectsFromArray:controls];
                    [main addObjectsFromArray:@[@"[Lyrics Style]", @"Open lyrics Picture in Picture"]];
                    [more addObject:@"Playing Next"];
                    [more addObjectsFromArray:spotify];
                    [more addObjectsFromArray:@[@"Audio effects", @"Speed, Pitch & Reverb"]];
                }
                [main addObject:@"[More]"];
                NSArray *actualMain = shownOrder(self.front), *actualMore = moreTitles(visibleMenu(self.front));
                check([main isEqual:actualMain] && [more isEqual:actualMore],
                      [NSString stringWithFormat:@"configured Main = %@; More = %@", actualMain, actualMore]);
                finish();
            });
        });
    }];
}

- (_TtC24ContextMenu_InternalImpl25ContextMenuViewController *)mockSheet {
    return (id)self.sheet.viewControllers.firstObject;
}

- (void)finishScenario {
    NSLog(@"[harness] done %@", scenario());
    if (scenarioIndex + 1 == scenarios.count) exit(0);
    UIWindow *window = self.view.window;
    SGRDropdownInterrupt(window);
    dispatch_block_t next = ^{
        HarnessWhen(@"previous menu and hidden sheets dismissed", ^BOOL {
            return !openMenu() && !SGRDropdownSource(window) && !self.presentedViewController &&
                   !self.createSheet.viewIfLoaded.window && self.sheetGone;
        }, ^{
            window.rootViewController = nil;
            [sg_elements removeAllObjects];
            resetMenuPrefs();
            sg_pinnedMore = sg_groupOpened = sg_groupClosed = HarnessFocus = nil;
            sg_nameField = nil;
            sg_state = nil;
            sg_selected = sg_selectedRowID = sg_created = nil;
            sg_marked = sg_selectionCount = sg_spotifyTaps = sg_creates = sg_createRequests = 0;
            sg_inPlaylist = sg_hideGrayed = sg_sheetHeld = sg_rowsHeld = sg_rowsNever = NO;
            lyricsOff = NO;
            sg_sheetAskedAt = sg_rowsGivenAt = sg_sheetCompletedAt = sg_rowsAfter = 0;
            scenarioIndex++;
            sg_player = [SGHarnessPlayer new];
            window.rootViewController = sg_player;
            [window makeKeyAndVisible];
        });
    };
    if (self.presentedViewController) [self dismissViewControllerAnimated:NO completion:next];
    else next();
}

- (void)songTapped:(UIButton *)more {
    self.song = more;
    [self moreTapped];
}

- (void)runSongs:(dispatch_block_t)finish {
    NSMutableArray<UIButton *> *buttons = [NSMutableArray array];
    for (NSInteger i = 0; i < 3; i++) {
        UIView *row = i == 0 ? [_TtCE16Encore_LayoutKitO16EncoreFoundation6Encore7ListRow new] : [UIView new];
        if (i == 1) row.accessibilityIdentifier = @"Components.UI.TrackRowSearch";
        row.accessibilityLabel = [NSString stringWithFormat:@"Song %ld", (long)i];
        row.frame = CGRectMake(0, 180 + i * 64, self.view.bounds.size.width, 64);
        [self.view addSubview:row];
        UIButton *more = [_TtC19LegacyUI_ECMCoreKitP33_7AC6ABDB5A3E514EA5239D6986C3C90912EncoreButton buttonWithType:UIButtonTypeCustom];
        more.frame = CGRectMake(row.bounds.size.width - 56, 8, 48, 48);
        more.accessibilityIdentifier = @"Components.UI.ContextMenuButton";
        more.accessibilityLabel = @"More options";
        more.isAccessibilityElement = YES;
        [more addTarget:self action:@selector(songTapped:) forControlEvents:UIControlEventTouchUpInside];
        [row addSubview:more];
        [buttons addObject:more];
    }
    UIButton *one = buttons[0], *two = buttons[1];
    UIView *(^target)(UIButton *) = ^UIView *(UIButton *button) {
        return [button hitTest:CGPointMake(24, 24) withEvent:nil];
    };
    BOOL (^lit)(UIButton *) = ^BOOL(UIButton *button) {
        UIView *behind = button.superview.subviews.firstObject;
        return behind != button && behind.alpha > 0;
    };
    check(target(buttons[2]) == buttons[2], @"an unrelated ⋯ keeps its own action");
    check(target(one).isAccessibilityElement && [target(one).accessibilityLabel isEqual:@"More options"], @"VoiceOver retains the song's action");
    sg_rowsHeld = YES;
    [self touch:one];
    [self touch:two];
    HarnessWhen(@"hidden song sheet", ^BOOL { return self.sheetWindow && !self.sheet.isBeingPresented; }, ^{
        check(self.song == one && sg_spotifyTaps == 1 && lit(one) && !lit(two), @"only the first song is highlighted and requested");
        check(!openMenu() && !self.sheetShown && self.sheetWindow != self.view.window, @"the first song waits on its own hidden sheet");
        if (is(@"songnever")) {
            HarnessWhen(@"unreadable sheet revealed", ^BOOL { return self.sheetShown; }, ^{
                check(!openMenu() && !lit(one), @"fallback leaves no lit row or menu");
                [self.sheet dismissViewControllerAnimated:NO completion:finish];
            });
            return;
        }
        if (is(@"songreuse")) {
            one.superview.accessibilityLabel = @"A different song";
            [self.mockSheet giveRows];
            HarnessWhen(@"reused song released", ^BOOL { return self.sheetGone && !lit(one); }, ^{
                check(!openMenu() && !sg_selected, @"a reused song never gets its predecessor's menu");
                finish();
            });
            return;
        }
        check([self.sheet.presentationController isKindOfClass:UIPopoverPresentationController.class], @"Spotify supplied the popover");
        UIPopoverPresentationController *initial = (id)self.sheet.presentationController;
        UIView *source = initial.sourceView;
        UIWindow *host = self.sheetWindow;
        check(source.window == host, [NSString stringWithFormat:@"Spotify's popover belongs to the sheet window (source %@ in %@, sheet %@)",
                                     NSStringFromClass(source.class), NSStringFromClass(source.window.class), NSStringFromClass(host.class)]);
        CGRect wanted = [host convertRect:[one convertRect:one.bounds toView:nil] fromWindow:one.window];
        check(CGRectEqualToRect([source convertRect:initial.sourceRect toView:host], wanted), @"the hidden popover points to the original song's ⋯");
        [self.mockSheet giveRows];
        if (is(@"songcredits")) {
            HarnessWhen(@"Credits available in song menu", ^BOOL { return menuShows(@"Credits"); }, ^{
                // A deliberate pick outside the opening double-tap interval.
                after(0.6, ^{
                    pick(@"Credits");
                    HarnessWhen(@"Credits remains after the hidden song sheet closes", ^BOOL {
                        return self.credits.viewIfLoaded.window && !self.credits.isBeingPresented && !openMenu() && self.sheetGone;
                    }, ^{
                        UIViewController *panel = self.credits;
                        UIWindow *window = self.view.window;
                        check(self.presentedViewController == panel && panel.view.window == window && !lit(one),
                              @"Credits is presented in the visible app window");
                        check([panel.presentationController isKindOfClass:UIPopoverPresentationController.class], @"Credits remains a popover");
                        UIPopoverPresentationController *popover = (id)panel.presentationController;
                        CGRect source = [popover.sourceView convertRect:popover.sourceRect toView:window];
                        check(popover.sourceView.window == window && CGRectEqualToRect(source, [one convertRect:one.bounds toView:window]),
                              @"Credits points to the song's current ⋯, not the hidden sheet or its old position");
                        UIView *close = SGFirstView(panel.view, ^BOOL(UIView *view) { return [view isKindOfClass:UIButton.class]; });
                        check(close.window == window && panel.presentationController.containerView.alpha == 1, @"Credits has a visible close button");
                        [self touch:close];
                        HarnessWhen(@"Credits closes on a touch", ^BOOL { return !panel.view.window && !self.presentedViewController; }, finish);
                    });
                });
            });
            return;
        }
        HarnessWhen(@"Spotify's live song rows", ^BOOL { return menuShows(@"Go to album"); }, ^{
            check(lit(one) && !self.sheetShown, @"first row stays lit under the menu");
            for (UIView *v in one.subviews) if ([v isKindOfClass:UIButton.class]) [((UIButton *)v).contextMenuInteraction dismissMenu];
            HarnessWhen(@"first song closed", ^BOOL { return !openMenu() && self.sheetGone && !lit(one) && !self.presentedViewController; }, ^{
                [self touch:two];
                HarnessWhen(@"cached search menu with a pending sheet", ^BOOL {
                    return self.song == two && self.sheetWindow && !self.mockSheet.loaded && menuShows(@"Go to album");
                }, ^{
                    check(lit(two) && !lit(one), @"the Search row has its own highlight");
                    // A deliberate selection outside the double-tap interval, before Spotify supplies the new rows.
                    after(0.6, ^{
                        pick(@"Go to album");
                        HarnessWhen(@"closed while the song's rows are outstanding", ^BOOL { return !openMenu(); }, ^{
                            check(!sg_selected && !lit(two), @"a cached pick waits for the live sheet");
                            [self.mockSheet giveRows];
                            [self gone:@"picked Search song" selected:@"Go to album" from:CACurrentMediaTime() finish:^{
                                check(sg_selectionCount == 1 && self.song == two, @"the second song's action ran once");
                                finish();
                            }];
                        });
                    });
                });
            });
        });
    });
}

- (void)run:(NSString *)run {
    if ([run isEqual:@"background"]) {
        sg_rowsHeld = sg_rowsNever = YES;
        SGRMenuSession *session = [SGRMenuSession new];
        UIButton *anchor = [[NSClassFromString(@"SGRMenuAnchor") alloc] initWithFrame:CGRectMake(0, 0, 44, 44)];
        [self.view addSubview:anchor];
        session.anchor = anchor;
        _TtC24ContextMenu_InternalImpl25ContextMenuViewController *sheet = [_TtC24ContextMenu_InternalImpl25ContextMenuViewController new];
        [session shown];
        [session adoptSheet:sheet from:self completion:^{
        dispatch_async(dispatch_get_main_queue(), ^{
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        [center postNotificationName:UIApplicationWillResignActiveNotification object:nil];
        SGHarnessBeginBackgroundWork();
        [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
        check(SGHarnessLiveTimers() == 1, @"unresolved rows arm one poll");
        MenuProvider provider = deferredProvider(session);
        __block NSArray<UIMenuElement *> *received;
        __block NSUInteger completions = 0;
        provider(^(NSArray<UIMenuElement *> *elements) { received = elements; completions++; });
        [center postNotificationName:UIApplicationWillResignActiveNotification object:nil];
        check(SGHarnessLiveTimers() == 0, @"resign-active stops row polling before app state changes");
        sg_testAppState = UIApplicationStateBackground;
        [session pollRows];
        check(SGHarnessLiveTimers() == 0, @"background cannot restart row polling");
        sg_testAppState = UIApplicationStateActive;
        [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
        check(SGHarnessLiveTimers() == 1, @"foreground resumes unresolved rows");
        NSTimer *poll = sg_testTimers.lastObject;
        for (NSUInteger attempt = 0; attempt < 50; attempt++) [poll fire];
        check(SGHarnessLiveTimers() == 0, @"unresolved rows exhaust a finite polling budget");
        BOOL completedAtExpiry = completions == 1 && received.count > 0;
        provider(^(NSArray<UIMenuElement *> *elements) { received = elements; completions++; });
        BOOL completedAfterExpiry = completions == 2 && received.count > 0;
        [sheet giveRows];
        [sheet viewDidLayoutSubviews];
        BOOL shareArrived = NO;
        for (UIMenu *group in [session rowElements])
            for (UIAction *action in group.children)
                if ([action.title isEqual:@"Share"]) shareArrived = YES;
        NSLog(@"[harness] expiry fallback %d, late Share %d, completions %lu",
              completedAtExpiry, shareArrived, (unsigned long)completions);
        check(completedAtExpiry && completedAfterExpiry && shareArrived && completions == 2 && SGHarnessLiveTimers() == 0,
              @"expiry completes deferred rows; late layout accepts Spotify rows without polling or duplicate completion");
        SGHarnessEndBackgroundWork();
        NSLog(@"[harness] background PASS");
        exit(0);
        });
        }];
        return;
    }
    void (^finish)(void) = ^{
        dispatch_async(dispatch_get_main_queue(), ^{ [self finishScenario]; });
    };
    if (is(@"songs") || is(@"songcredits") || is(@"songnever") || is(@"songreuse")) {
        [self runSongs:finish];
        return;
    }
    if ([run isEqual:@"cover-repeat"]) {
        UIView *art = [[UIView alloc] initWithFrame:CGRectMake(0, 120, 180, 180)];
        [self.view addSubview:art];
        dispatch_block_t open = ^{
            check(SGRAlbumCoverShowMenu(art, CGPointMake(90, 90), @"spotify:album:0000000000000000000001", @"Artist", @"Album"), @"cover tap accepted");
        };
        open();
        HarnessWhen(@"first cover menu", ^BOOL { return menuShows(@"Automatic"); }, ^{
            UIWindow *menuWindow = openMenu().window;
            SGHarnessTap(menuWindow, CGPointMake(20, CGRectGetMaxY(menuWindow.bounds)-80));
            HarnessWhen(@"cover menu closed", ^BOOL { return !openMenu() && [art.subviews.lastObject isKindOfClass:UIButton.class] && !art.subviews.lastObject.userInteractionEnabled; }, ^{
                [art setNeedsLayout];
                [art layoutIfNeeded];
                open();
                HarnessWhen(@"second cover menu", ^BOOL { return menuShows(@"Automatic"); }, finish);
            });
        });
        return;
    }
    if ([run hasPrefix:@"legacy-reopen-"]) {
        BOOL player = is(@"legacy-reopen-player");
        PinnedMenuButton *pinned = [PinnedMenuButton new];
        pinned.menuLayoutKey = SGRKeyAlbumMenuLayout;
        pinned.frame = CGRectMake(self.view.bounds.size.width - 60, 62, 44, 44);
        if (!player) [self.view addSubview:pinned];
        dispatch_block_t open = ^{
            if (player) [self touch:self.front];
            else {
                sg_pinnedMore = pinned;
                [self presentMenuSheet];
            }
        };
        UIWindow *window = self.view.window;
        NSString *queueTitle = player ? @"Add to Queue" : @"Add to queue";
        open();
        HarnessWhen(@"live queue action over hidden sheet", ^BOOL {
            return self.sheetAlpha == 0 && !self.presentedViewController.isBeingPresented &&
                   dropdownRow(window, @"Go to album") && dropdownRow(window, queueTitle);
        }, ^{
            BOOL animations = UIView.areAnimationsEnabled;
            [UIView setAnimationsEnabled:NO];
            CFTimeInterval pickedAt = CACurrentMediaTime();
            [dropdownRow(window, queueTitle) sendActionsForControlEvents:UIControlEventTouchUpInside];
            HarnessWhen(@"queue action dismissed its backing sheet", ^BOOL {
                return sg_selectionCount && self.sheetGone && !self.presentedViewController && !SGRDropdownSource(window);
            }, ^{
                check([sg_selected isEqual:@"Add to queue"], @"the first menu queued the item");
                open();
                [UIView setAnimationsEnabled:animations];
                check(CACurrentMediaTime() - pickedAt < 1, @"reopened before the prior pick settled");
                HarnessWhen(@"second menu or original sheet", ^BOOL {
                    // The late wrapper finishes presenting before its child gets a layout pass to hide the sheet.
                    if (is(@"legacy-reopen-late") && !self.mockSheet.laidOutInWindow) return NO;
                    return (self.sheetShown && !self.presentedViewController.isBeingPresented) ||
                           (self.sheetWindow && dropdownRow(window, @"Go to album"));
                }, ^{
                    check(self.sheetAlpha == 0 && dropdownRow(window, @"Go to album").enabled && sg_selectionCount == 1,
                          @"immediate reopen shows a usable menu over a new hidden sheet without repeating the pick");
                    finish();
                });
            });
        });
        return;
    }
    if ([run isEqual:@"legacy-replace"]) {
        __block NSString *waiting = @"the dropdown's live Player rows";
        // HarnessWhen's 60 s deadline is later than this scenario's 45 s launcher limit.
        after(30, ^{
            if (waiting) HARNESS_FAIL(@"still waiting for %@", waiting);
        });
        [self touch:self.front];
        waitFor(^BOOL { return dropdownRow(self.view.window, @"Go to album") != nil; }, 4, ^{
            check(dropdownRow(self.view.window, @"Go to album") && self.sheetAlpha == 0, @"dropdown read the live Player sheet rows");
            UIButton *button = [[SGHarnessUIKitMenuButton alloc] initWithFrame:CGRectMake(20, 100, 44, 44)];
            button.menu = [UIMenu menuWithChildren:@[[UIAction actionWithTitle:@"Test" image:nil identifier:nil handler:^(UIAction *action) {}]]];
            button.showsMenuAsPrimaryAction = YES;
            [self.view addSubview:button];
            check(button.showsMenuAsPrimaryAction, @"the fixture still opens a UIKit menu");
            waiting = @"UIKit to present its own menu and finish transitioning";
            [button performPrimaryAction];
            HarnessWhen(waiting, ^BOOL { return openMenu() && !self.transitionCoordinator; }, ^{
                check(SGRDropdownSource(self.view.window) == self.front && self.sheetAlpha == 0,
                      @"UIKit's menu did not interrupt the dropdown or discard its live sheet");
                waiting = @"UIKit to close its menu and release its presentation";
                [button.contextMenuInteraction dismissMenu];
                HarnessWhen(waiting, ^BOOL { return !openMenu() && !self.presentedViewController; }, ^{
                    [button removeFromSuperview];
                    check(SGRDropdownSource(self.view.window) == self.front && self.sheetAlpha == 0,
                          @"the dropdown and live sheet survived UIKit menu dismissal");
                    UIViewController *replacement = [UIViewController new];
                    waiting = @"replacement modal presentation completion";
                    [self presentViewController:replacement animated:NO completion:^{
                        check(self.presentedViewController == replacement && !dropdownRow(self.view.window, @"Go to album") && sg_spotifyTaps == 1, @"modal replaces the dropdown without reopening it on finger-up");
                        waiting = @"the hidden Player sheet to close";
                        waitFor(^BOOL { return self.sheetGone; }, 3, ^{
                            check(self.sheetGone && self.presentedViewController == replacement, @"dropdown cleanup preserved the replacement");
                            waiting = nil;
                            finish();
                        });
                    }];
                });
            });
        });
        return;
    }
    if (is(@"chapters") || is(@"nochapters")) {
        BOOL found = is(@"chapters");
        NSString *uri = [NSString stringWithFormat:@"spotify:episode:harness%lu", (unsigned long)scenarioIndex];
        chapterReply = nil;
        timerMode = SGSleepTimerOff;
        sg_state = [SPTPlayerState new];
        sg_state.track = [SPTPlayerTrack new];
        sg_state.track.URI = uri;
        sg_state.contextURI = @"spotify:show:harness";
        sg_state.position = 10;
        sg_state.duration = 1200;
        _TtC30PlaybackControl_SleepTimerImpl21OptionsViewController *sheet = [_TtC30PlaybackControl_SleepTimerImpl21OptionsViewController new];
        [self presentViewController:sheet animated:NO completion:^{
            HarnessWhen(@"native options visible with metadata still pending", ^BOOL {
                return chapterReply && timerButton(sheet.options, @"5 Minutes") && timerButton(sheet.options, @"End of Episode");
            }, ^{
                UICollectionView *options = sheet.options;
                CGFloat height = options.bounds.size.height;
                check(!timerButton(options, @"End of Chapter"), @"no chapter option before metadata arrives");
                deliverChapters(uri, found);
                HarnessWhen(@"chapter request settled", ^BOOL {
                    return found ? SGPodcastChaptersForURI(uri).count > 0 : SGPodcastChaptersFailedForURI(uri);
                }, ^{
                    [sheet.view layoutIfNeeded];
                    UIButton *chapter = timerButton(options, @"End of Chapter");
                    UIButton *ordinary = timerButton(options, @"End of Episode");
                    check(timerButton(options, @"5 Minutes") && ordinary && [options numberOfItemsInSection:0] == 2,
                          @"both ordinary options survive the metadata response");
                    check((chapter != nil) == found && timerMode == SGSleepTimerOff, @"only available chapters add an option, initially off");
                    if (!found) {
                        check(options.bounds.size.height == height, @"offline response leaves no blank row");
                        [self touch:ordinary];
                        HarnessWhen(@"original option still works", ^BOOL { return [sheet.picked isEqual:@"End of Episode"]; }, ^{
                            check(timerMode == SGSleepTimerOff, @"ordinary tap did not arm a chapter timer");
                            [sheet dismissViewControllerAnimated:NO completion:finish];
                        });
                        return;
                    }
                    CGRect last = [ordinary convertRect:ordinary.bounds toView:options];
                    check(CGRectGetMinY(chapter.frame) >= CGRectGetMaxY(last) && CGRectContainsRect(options.bounds, chapter.frame),
                          @"chapter button is below the original options and inside the sheet");
                    [self touch:chapter];
                    HarnessWhen(@"chapter selection dismissed the sheet", ^BOOL { return !self.presentedViewController && !sheet.view.window; }, ^{
                        check(timerMode == SGSleepTimerEndOfChapter && !sheet.picked, @"chapter tap activated only the chapter timer");
                        finish();
                    });
                });
            });
        }];
        return;
    }
    if ([run isEqual:@"layout-empty"]) {
        sg_state = [SPTPlayerState new];
        sg_state.track = [SPTPlayerTrack new];
        sg_state.track.URI = @"spotify:episode:harness";
        [NSUserDefaults.standardUserDefaults setObject:@{@"more": @[@"lyricsStyle", @"lyricsSource", @"lyricsSearch"]} forKey:SGRKeyPlayerMenuLayout];
        [self tap:^(CFTimeInterval took) {
            NSArray *order = shownOrder(self.front);
            check([order containsObject:@"Playing Next"] && ![order containsObject:@"[More]"], @"an episode omits More when no configured item applies");
            finish();
        }];
        return;
    }
    if (is(@"layout-same-section")) {
        [NSUserDefaults.standardUserDefaults setObject:@{@"more": @[@"save", @"sound", @"hide", @"spotify"]} forKey:SGRKeyPlayerMenuLayout];
        sg_rowsHeld = sg_inPlaylist = YES;
        self.banElement.hidden = NO;
        [self.view layoutIfNeeded];
        storePlaylistRows();
        [self tap:^(CFTimeInterval took) {
            waitFor(^BOOL { return self.sheetWindow != nil; }, 3, ^{
                NSArray *cached = @[@"Add to Liked Songs", @"Speed, Pitch & Reverb", @"Hide in this playlist", @"Go to album"];
                check([moreTitles(visibleMenu(self.front)) isEqual:cached], @"cached Like and Hide occupy their configured slots in More");
                check([moreMenu(visibleMenu(self.front)).children[2].image isEqual:[UIImage systemImageNamed:@"xmark.circle"]],
                      @"Hide without a Spotify glyph keeps the lead X");
                [self.mockSheet giveRows];
                waitFor(^BOOL { return [moreTitles(visibleMenu(self.front)) containsObject:@"Sleep timer"]; }, 3, ^{
                    NSArray *live = [cached arrayByAddingObjectsFromArray:@[@"Lyrics", @"Row 1", @"Row 2", @"Row 3", @"Row 4",
                        @"Row 5", @"Row 6", @"Row 7", @"Row 8", @"Sleep timer"]];
                    UIMenu *root = visibleMenu(self.front), *more = moreMenu(root);
                    check([moreTitles(root) isEqual:live], @"live Like and Hide are each shown once at the configured positions");
                    check([more.children[2].image isEqual:[[UIImage systemImageNamed:@"eye.slash"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]],
                          @"Hide uses Spotify's glyph when available");
                    UIMenuElement *firstSlot = more.children.firstObject;
                    pickElement(more);
                    waitFor(^BOOL { return menuShows(@"Speed, Pitch & Reverb"); }, 3, ^{
                        pickElement(firstSlot);
                        [self gone:@"picked the first slot in More" selected:@"Add to Liked Songs" from:CACurrentMediaTime() finish:^{
                            check([sg_selectedRowID isEqual:@"18"] && sg_selectionCount == 1 && !self.addTaps,
                                  @"the relocated Like picks Spotify row 18 once, not the title control");
                            finish();
                        }];
                    });
                });
            });
        }];
        return;
    }
    if ([run hasPrefix:@"layout-"]) { [self checkLayout:run finish:finish]; return; }
    if ([run isEqual:@"icons"]) {
        checkRowGlyphs();
        sg_inPlaylist = YES;
        self.banElement.hidden = NO;
        [self.view layoutIfNeeded];
        NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
        [prefs setBool:NO forKey:SGRKeyMenuIcons];
        [prefs setObject:@{@"more": @[@"lyricsStyle", @"sound"]} forKey:SGRKeyPlayerMenuLayout];
        [self tap:^(CFTimeInterval took) {
            waitFor(^BOOL { return menuShows(@"Go to album"); }, 3, ^{
                UIMenu *root = visibleMenu(self.front);
                check([shownOrder(self.front) containsObject:@"Hide in this playlist"], @"icons-off check includes relocated Hide");
                UIMenu *quick = (UIMenu *)root.children.firstObject;
                check([[quick.children valueForKey:@"title"] isEqual:quickTitles()] &&
                      quick.preferredElementSize == UIMenuElementSizeMedium, @"quick row remains a three-button palette");
                for (UIAction *action in quick.children) check(action.image != nil, @"quick button keeps its symbol");
                for (UIMenuElement *item in root.children) if (item != quick) check(noIcons(item), @"list items and submenus hide their icons");
                [self.front.contextMenuInteraction dismissMenu];
                waitFor(^BOOL { return !openMenu() && self.sheetGone && !self.presentedViewController; }, 3, ^{
                    sg_rowsHeld = YES;
                    [prefs setBool:YES forKey:SGRKeyMenuIcons];
                    [self tap:^(CFTimeInterval second) {
                        check(menuShows(@"Go to album") && sg_elements[@"Go to album"].image && sg_elements[@"More"].image &&
                              sg_elements[@"Speed, Pitch & Reverb"].image, @"turning icons on restores cached glyphs, mod rows and the submenu before live rows arrive");
                        finish();
                    }];
                });
            });
        }];
        return;
    }
    // A page's pinned ⋯ tapped: Spotify's sheet for it is taken over and its menu opens from the ⋯. Closed, a track's ⋯
    // tapped well within the claim's window (SGRPinnedMoreWindow): its sheet is Spotify's, not the page's menu again.
    if ([run isEqualToString:@"pinned"] || is(@"pinned-icons")) {
        if (is(@"pinned-icons")) [NSUserDefaults.standardUserDefaults setBool:NO forKey:SGRKeyMenuIcons];
        PinnedMenuButton *pinned = [PinnedMenuButton new];
        [pinned setImage:[UIImage systemImageNamed:@"ellipsis"] forState:UIControlStateNormal];
        pinned.menuLayoutKey = SGRKeyAlbumMenuLayout;
        pinned.menuURI = @"spotify:album:0000000000000000000001";
        pinned.frame = CGRectMake(self.view.bounds.size.width - 60, 62, 44, 44);
        [self.view addSubview:pinned];
        sg_pinnedMore = pinned;
        CFTimeInterval tapped = CACurrentMediaTime();
        [self presentMenuSheet];
        waitFor(^BOOL { return openMenu() != nil; }, 3, ^{
            check(openMenu() && !self.sheetShown, @"the pinned ⋯'s sheet is taken over: its menu is up, the sheet unseen");
            UIButton *anchor = nil;
            for (UIView *view in pinned.subviews) if ([NSStringFromClass(view.class) isEqualToString:@"SGRMenuAnchor"]) anchor = (UIButton *)view;
            if (is(@"pinned-icons")) {
                waitFor(^BOOL { return [shownOrder(anchor) containsObject:@"Sleep timer"]; }, 3, ^{
                    check(noIcons(visibleMenu(anchor)), @"pinned page list has no icons");
                    pick(@"Add to queue");
                    [self gone:@"queued from the pinned album menu" selected:@"Add to queue" from:CACurrentMediaTime() finish:finish];
                });
                return;
            }
            [anchor.contextMenuInteraction dismissMenu];
            waitFor(^BOOL { return self.sheetGone && !openMenu(); }, 4, ^{
                check(self.sheetGone && !openMenu(), @"closed with no pick, the menu and its sheet went");
                NSLog(@"[harness] the track's ⋯ comes %.1f s after the pinned ⋯'s tap", CACurrentMediaTime() - tapped);
                [self presentMenuSheet];
                waitFor(^BOOL { return self.sheetShown || openMenu(); }, 2, ^{
                    dispatch_block_t verdict = ^{
                        check(self.sheetShown && !openMenu(), [NSString stringWithFormat:@"a track's ⋯ then shows Spotify's sheet, not the page's menu (sheet shown %d, menu up %d)",
                                                               self.sheetShown, openMenu() != nil]);
                        finish();
                    };
                    // HARNESS_HOLD in the environment: READY, and the screen held three seconds for a screenshot first.
                    if (!getenv("HARNESS_HOLD")) {
                        verdict();
                        return;
                    }
                    printf("READY\n");
                    fflush(stdout);
                    after(3, verdict);
                });
            });
        });
        return;
    }
    // The Library header's +, Spotify's control between Search and the avatar: a finger on it brings Spotify's Create
    // sheet up, which is taken over and its rows read into the system menu from the +. A Create sheet that no touch on
    // the + brought is Spotify's. `create-wrapped` presents an empty wrapper and puts the sheet in once it is up.
    if ([run isEqualToString:@"create"] || [run isEqualToString:@"create-wrapped"] ||
        [run hasPrefix:@"create-naming"] || [run hasPrefix:@"legacy-create"]) {
        UIView *row = [[UIView alloc] initWithFrame:CGRectMake(self.view.bounds.size.width - 152, 62, 144, 48)];
        [self.view addSubview:row];
        NSArray<NSString *> *symbols = @[@"magnifyingglass", @"plus", @"person.crop.circle"];
        UIButton *plus = nil;
        for (NSUInteger i = 0; i < symbols.count; i++) {
            UIButton *button = [UIButton systemButtonWithImage:[UIImage systemImageNamed:symbols[i]] target:nil action:nil];
            button.frame = CGRectMake(48 * i, 0, 48, 48);
            [row addSubview:button];
            if (i == 1) plus = button;
        }
        plus.accessibilityIdentifier = @"YourLibraryHeader.plus";
        plus.isAccessibilityElement = YES;
        plus.accessibilityLabel = @"만들기";
        [plus addTarget:self action:@selector(presentCreateSheet) forControlEvents:UIControlEventTouchUpInside];
        SGRSystemMenuWatchCreate(plus);
        if ([run hasPrefix:@"legacy-create-direct"]) SGRWatchLegacyLibraryCreateDropdown(plus);
        SGHarnessDimmingView *dimmer = nil;
        CALayer *original = nil;
        if (is(@"legacy-create-self-dismiss")) {
            SGInstallGlassChoices((SGGlassChoices){.legacy = YES});
            check(SGUseLegacyGlass(), @"legacy policy installed after the menu constructor");
            dimmer = [SGHarnessDimmingView new];
            original = [CALayer layer];
            dimmer.layer.mask = original;
            [self.view.window addSubview:dimmer];
        }
        if (is(@"legacy-create-direct-hold")) {
            CGPoint point = [plus convertPoint:CGPointMake(24, 24) toView:nil];
            SGHarnessHold(self.view.window, point, 1);
        } else [self touch:plus];
        if ([run hasPrefix:@"legacy-create"]) {
            waitFor(^BOOL { return dropdownRow(self.view.window, @"블렌드") != nil; }, 3, ^{
                UIButton *pick = dropdownRow(self.view.window, @"블렌드");
                check(pick.enabled && [sg_groupOpened isDescendantOfView:plus] && !self.createShown, @"Create rows opened from Library +");
                if (is(@"legacy-create-self-dismiss")) {
                    UIViewController *sheet = self.createSheet;
                    check(dimmer.layer.mask != original, @"hidden sheet suppresses the presenter dimmer");
                    [sheet dismissViewControllerAnimated:NO completion:^{
                        check(sheet.viewIfLoaded.window == nil && dimmer.layer.mask == original, @"self-dismissal restored the original mask");
                        finish();
                    }];
                    return;
                }
                if (is(@"legacy-create-direct-hold")) {
                    UIButton *front = (id)sg_groupOpened;
                    check(!front.menu, @"direct rows do not install a second UIKit long-press menu");
                    after(1, ^{
                        check(sg_createRequests == 1 && !openMenu() && pick.window && SGRDropdownSource(self.view.window) == front,
                              @"holding Library + retains a single dropdown and a single Create request");
                        finish();
                    });
                    return;
                }
                void (^namePlaylist)(NSString *) = ^(NSString *title) {
                    [dropdownRow(self.view.window, title) sendActionsForControlEvents:UIControlEventTouchUpInside];
                    waitFor(^BOOL { return sg_nameField.isFirstResponder; }, 3, ^{
                        after(1.5, ^{
                            [sg_nameField insertText:@"Mix"];
                            check(sg_creates == 1 && sg_nameField.window == self.view.window && sg_nameField.isFirstResponder &&
                                  [sg_nameField.text isEqual:@"Mix"], @"name entry remains editable after Create settles");
                            finish();
                        });
                    });
                };
                if (is(@"legacy-create-direct-wrapped-naming") || is(@"legacy-create-direct-interrupt")) {
                    SGRDropdownInterrupt(self.view.window);
                    HarnessWhen(@"first Create dismissal", ^BOOL { return !self.createSheet.viewIfLoaded.window && !self.presentedViewController; }, ^{
                        sg_groupClosed = nil;
                        [self touch:plus];
                        if (is(@"legacy-create-direct-interrupt")) {
                            HarnessWhen(@"unrelated presentation interrupts cached menu", ^BOOL {
                                return self.presentedViewController.viewIfLoaded.window && !SGRDropdownSource(self.view.window);
                            }, finish);
                        } else {
                            HarnessWhen(@"late wrapper refreshes live Create rows", ^BOOL {
                                return dropdownRow(self.view.window, @"새 플레이리스트") != nil;
                            }, ^{
                                check(sg_createRequests == 2 && !sg_groupClosed && !self.createShown, @"second Create retained its dropdown");
                                namePlaylist(@"새 플레이리스트");
                            });
                        }
                    });
                    return;
                }
                if ([run hasSuffix:@"-naming"]) {
                    BOOL direct = [run hasPrefix:@"legacy-create-direct"];
                    check((self.createSheet.view.window != self.view.window) == direct, @"native Create sheet in the requested presentation path");
                    namePlaylist(@"플레이리스트");
                    return;
                }
                if ([run isEqual:@"legacy-create-replace"]) {
                    check(self.createSheet.view.window == self.view.window, @"fixture must replace a hidden same-window sheet");
                    UIViewController *replacement = [UIViewController new];
                    [self presentViewController:replacement animated:NO completion:^{
                        dispatch_async(dispatch_get_main_queue(), ^{
                            check(self.presentedViewController == replacement && replacement.view.window && !self.createSheet.viewIfLoaded.window &&
                                  !dropdownRow(self.view.window, @"블렌드"), @"same-window replacement lost to dropdown cleanup");
                            finish();
                        });
                    }];
                    return;
                }
                [pick sendActionsForControlEvents:UIControlEventTouchUpInside];
                waitFor(^BOOL { return !self.createSheet.viewIfLoaded.window && HarnessFocus != nil; }, 3, ^{
                    check(sg_creates == 1 && [sg_created isEqual:@"블렌드"] && sg_groupOpened == sg_groupClosed, @"dropdown fires Spotify's original Create row and closes its group");
                    check(HarnessFocus == plus && plus.isAccessibilityElement && !plus.accessibilityElementsHidden && !plus.hidden,
                          [NSString stringWithFormat:@"Library focus %@, expected %@", HarnessFocus, plus]);
                    finish();
                });
            });
            return;
        }
        waitFor(^BOOL { return openMenu() != nil; }, 3, ^{
            check(openMenu() && self.createSheet.viewIfLoaded.window && !self.createShown,
                  @"a finger on the + opens the system menu over Spotify's Create sheet, the sheet unseen");
            check([sg_groupOpened isDescendantOfView:plus], @"the menu comes from the +, which tells its group the menu opened");
            check(sg_elements[@"플레이리스트"] && sg_elements[@"블렌드"] && !sg_elements[@"새 기능"],
                  @"each Create row is titled by its title, the Korean badge set above one left out");
            if ([run hasPrefix:@"create-naming"]) {
                [self checkNamingSheetFrom:plus completion:finish];
                return;
            }
            pick(@"블렌드");
            waitFor(^BOOL { return sg_creates == 1 && !self.createSheet.viewIfLoaded.window && !openMenu(); }, 3, ^{
                check(sg_creates == 1 && [sg_created isEqualToString:@"블렌드"], @"the pick runs Spotify's own Create row, once");
                check(!self.createSheet.viewIfLoaded.window && !openMenu(), @"the menu and the Create sheet went");
                check(sg_groupClosed && sg_groupClosed == sg_groupOpened, @"the menu's end told the group, from the source it opened from");
                [self presentCreateSheet];
                waitFor(^BOOL { return (self.createShown && self.createRowsUp) || openMenu(); }, 2, ^{
                    // Its own passes in the window, past the Create sheet's first, take nothing either.
                    after(0.5, ^{
                        check(self.createShown && self.createRowsUp && !openMenu(), @"a Create sheet no touch on the + brought is Spotify's, shown");
                        finish();
                    });
                });
            });
        });
        return;
    }
    sg_rowsHeld = is(@"loading") || is(@"quick") || is(@"quicklate") || is(@"podcast") || is(@"stored") || is(@"playlist") || is(@"stalecache")
               || is(@"slowsheet") || is(@"star") || is(@"lyrics-switch");
    sg_rowsNever = is(@"quicklate");
    sg_rowsAfter = is(@"slowsheet") ? 3.4 : 0;

    if (is(@"star") || is(@"beside")) {
        UIControl *video = [[UIControl alloc] initWithFrame:CGRectMake(24, 510, 100, 32)];
        [self.view addSubview:video];
        check(SGRPlayerTitleSetVideoSwitch(video, NO, ^BOOL{ HARNESS_FAIL(@"video switch took the menu tap"); }),
              @"video switch occupies the leading auxiliary slot");
        UIView *front = self.front;
        for (UIView *v = front.superview; v; v = v.superview)
            check(CGRectContainsRect(v.bounds, [front convertRect:front.bounds toView:v]), @"the whole menu target fits its ancestor");
        for (NSNumber *y in @[@2, @24, @46]) {
            CGPoint p = [front convertPoint:CGPointMake(24, y.doubleValue) toView:front.window];
            check([front.window hitTest:p withEvent:nil] == front, @"the menu wins the hit test with the video switch mounted");
        }
    }
    if ([run hasPrefix:@"player-late-header"]) {
        BOOL selection = [run hasSuffix:@"-pick"];
        sg_rowsHeld = selection;
        dispatch_block_t mount = ^{
            [self mountHeaderMore];
            SGRPlayerMenuWatch(self.more);
            SGRPlayerMenuWatch(self.more);
        };
        [self tap:^(CFTimeInterval took) {
            check(took >= 0 && !sg_spotifyTaps, @"title menu opens without a header action");
            if (is(@"player-late-header")) {
                mount();
                HarnessWhen(@"the late header supplies live actions", ^BOOL{ return menuShows(@"Go to album"); }, ^{
                    check(sg_spotifyTaps == 1 && self.sheetWindow && !self.sheetShown, @"one hidden sheet supplies the open menu");
                    finish();
                });
                return;
            }
            HarnessWhen(@"presented pull-down with a quick action", ^BOOL{
                return self.presentedViewController.viewIfLoaded.window && !self.transitionCoordinator && menuShows(@"Add to Queue");
            }, ^{
                __weak id session = [self.front valueForKey:@"session"];
                check(session != nil, @"quick action available before the header mounts");
                if (selection) pick(@"Add to Queue");
                else [self.front.contextMenuInteraction dismissMenu];
                HarnessWhen(@"pull-down released its session", ^BOOL{ return ![self.front valueForKey:@"session"]; }, ^{
                    check(session != nil, @"the outstanding request survived dismissal");
                    check(!sg_spotifyTaps && !sg_selectionCount, @"no action before the late header arrives");
                    mount();
                    if (!selection) {
                        HarnessWhen(@"cancelled request released", ^BOOL{ return !session; }, ^{
                            check(!sg_spotifyTaps && !sg_selectionCount && self.sheetGone, @"closing without a pick never requests a sheet");
                            finish();
                        });
                        return;
                    }
                    HarnessWhen(@"late header supplied a backing sheet", ^BOOL{ return self.mockSheet.laidOutInWindow; }, ^{
                        check(self.sheetWindow && self.sheetWindow != self.view.window && !self.sheetShown, @"the waiting pick keeps the backing sheet hidden");
                        [self.mockSheet giveRows];
                        HarnessWhen(@"queue selection and sheet released", ^BOOL{ return !session && self.sheetGone && !openMenu(); }, ^{
                            check(sg_spotifyTaps == 1 && sg_selectionCount == 1 && [sg_selected isEqual:@"Add to queue"],
                                  @"one header dispatch queues the track exactly once");
                            finish();
                        });
                    });
                });
            });
        }];
        return;
    }
    if (is(@"player-presenter")) {
        sg_sheetHeld = YES;
        [self tap:^(CFTimeInterval took) {
            HarnessWhen(@"Spotify requested with the pull-down visible", ^BOOL {
                return sg_spotifyTaps && self.presentedViewController.viewIfLoaded.window && !self.transitionCoordinator;
            }, ^{
                UIViewController *menu = self.presentedViewController;
                UIViewController *page = [UIViewController new];
                [self addChildViewController:page];
                [self.view addSubview:page.view];
                [page didMoveToParentViewController:self];
                page.definesPresentationContext = YES;
                UIViewController *other = [_TtC24ContextMenu_InternalImpl25ContextMenuViewController new];
                other.modalPresentationStyle = UIModalPresentationCurrentContext;
                [page presentViewController:other animated:NO completion:^{
                    check(other.view.window == self.view.window, @"an unrelated page keeps its own sheet");
                    [page dismissViewControllerAnimated:NO completion:^{
                        UINavigationController *sheet = [[UINavigationController alloc] initWithRootViewController:
                            [_TtC24ContextMenu_InternalImpl25ContextMenuViewController new]];
                        self.sheet = sheet;
                        [menu presentViewController:sheet animated:NO completion:nil];
                        HarnessWhen(@"live Spotify rows in the player menu", ^BOOL {
                            return menuShows(@"Go to album");
                        }, ^{
                            check(self.sheetWindow && self.sheetWindow != self.view.window && !self.sheetShown,
                                  @"the pull-down's Spotify sheet stays hidden");
                            pick(@"Go to album");
                            HarnessWhen(@"row presents on the player after the pull-down closes", ^BOOL {
                                return self.sleepSheet.viewIfLoaded.window == self.view.window && self.presentedViewController == self.sleepSheet;
                            }, ^{
                                UIViewController *panel = self.sleepSheet;
                                HarnessWhen(@"backing card gone; first page remains visible", ^BOOL {
                                    return self.sheetGone && !panel.isBeingPresented;
                                }, ^{
                                    check(self.presentedViewController == panel && panel.view.window == self.view.window &&
                                          panel.view.bounds.size.height > 0 && panel.presentationController.containerView.alpha == 1,
                                          @"the row opened a nonempty page in the app window");
                                    [self dismissViewControllerAnimated:NO completion:finish];
                                });
                            });
                        });
                    }];
                }];
            });
        }];
        return;
    }

    if ([run hasPrefix:@"delayed-"] || [run hasPrefix:@"request-timeout-"] || is(@"request-superseded")) {
        sg_sheetHeld = YES;
        BOOL selection = [run hasSuffix:@"pick"];
        BOOL modPanel = [run hasSuffix:@"mod-panel"];
        BOOL timeout = [run hasPrefix:@"request-timeout-"];
        [self tap:^(CFTimeInterval took) {
            check(took >= 0, @"the menu opened before Spotify presents");
            __weak id session = [self.front valueForKey:@"session"];
            check(session != nil, @"the open menu owns its session");
            waitFor(^BOOL { return sg_spotifyTaps == 1; }, 1, ^{
                check(sg_spotifyTaps == 1 && !self.sheet, @"Spotify was asked once but has not presented");
                UIViewController *menu = [run hasPrefix:@"delayed-menu-"] ? self.presentedViewController : nil;
                if ([run hasPrefix:@"delayed-menu-"]) check(menu != nil, @"the player pull-down is presented before the early close");
                if (selection) pick(@"Add to Queue");
                else if (modPanel) pick(@"Playing Next");
                else [self.front.contextMenuInteraction dismissMenu];
                waitFor(^BOOL { return [self.front valueForKey:@"session"] == nil; }, 1, ^{
                    check([self.front valueForKey:@"session"] == nil, @"the ended menu released its session");
                    // Let menuEnded's queued block finish: neither the harness nor an anchor owns the request.
                    dispatch_async(dispatch_get_main_queue(), ^{
                        if (!modPanel) check(session != nil, @"an outstanding request survives the menu ending");
                        check(sg_selectionCount == 0, @"no action runs before the sheet arrives");
                        if (modPanel) {
                            waitFor(^BOOL { return sg_modPanel.viewIfLoaded.window == self.view.window; }, 1, ^{
                                UIViewController *panel = sg_modPanel;
                                check(panel != nil && panel.viewIfLoaded.window == self.view.window,
                                      @"the picked mod panel is visible in the app window");
                                check(self.presentedViewController == panel && panel.presentationController.containerView.alpha == 1,
                                      @"the mod panel is not hidden or dismissed");
                                check(CACurrentMediaTime() - sg_sheetAskedAt < 3, @"the late Spotify sheet is released within the request window");
                                [self presentMenuSheet];
                                after(4.3, ^{
                                    check(self.sheetGone && sg_selectionCount == 0, @"only the late Spotify sheet is discarded without firing a row");
                                    check(self.presentedViewController == panel && panel.viewIfLoaded.window == self.view.window
                                          && panel.presentationController.containerView.alpha == 1 && !panel.isBeingDismissed,
                                          @"the mod panel stays visible after the late Spotify sheet");
                                    check(session == nil, @"the adopted request releases its session after the late sheet goes");
                                    finish();
                                });
                            });
                            return;
                        }
                        if (timeout) {
                            after(3.2, ^{
                                check(session == nil, @"a timed-out request releases its session");
                                check(sg_spotifyTaps == 1 && sg_selectionCount == 0 && !self.sheet,
                                      @"a timed-out request neither reopens Spotify nor fires an action");
                                finish();
                            });
                            return;
                        }
                        if (is(@"request-superseded")) {
                            __weak SGRMenuSession *newer;
                            @autoreleasepool {
                                SGRMenuSession *replacement = [SGRMenuSession new];
                                replacement.direct = YES;
                                replacement.spotify = self.more;
                                [replacement requestSheet];
                                [replacement menuEnded];
                                newer = replacement;
                            }
                            waitFor(^BOOL { return sg_spotifyTaps == 2; }, 60, ^{
                                check(sg_spotifyTaps == 2, @"the newer session requested Spotify's sheet");
                                check(session == nil, @"superseding releases the old request immediately");
                                check(newer != nil, @"the newer request survives its menu ending");
                                [self presentMenuSheet];
                                after(4.3, ^{
                                    check(newer == nil && self.sheetGone, @"the newer cancelled menu drops its sheet and releases its session");
                                    check(sg_selectionCount == 0, @"superseded and cancelled requests fire no actions");
                                    finish();
                                });
                            });
                            return;
                        }
                        __block BOOL adopted = NO;
                        if (menu) {
                            UINavigationController *sheet = [[UINavigationController alloc] initWithRootViewController:
                                [_TtC24ContextMenu_InternalImpl25ContextMenuViewController new]];
                            self.sheet = sheet;
                            [menu presentViewController:sheet animated:NO completion:^{
                                adopted = self.sheetWindow && self.sheetWindow != self.view.window && !self.sheetShown;
                            }];
                        } else [self presentMenuSheet];
                        // Beyond both timeout callbacks and the picked row's settle timer: no double fire or leak.
                        after(4.3, ^{
                            if (menu) check(adopted, @"the ended pull-down's late sheet was adopted outside the player window");
                            check(sg_selectionCount == (selection ? 1 : 0), selection
                                  ? @"the early selection fires exactly once" : @"the early dismissal fires no action");
                            if (selection) check([sg_selected isEqualToString:@"Add to queue"], @"the selected Spotify action runs");
                            check(self.sheetGone, selection ? @"the selected action dismisses the late sheet"
                                                          : @"the early dismissal drops the late sheet");
                            check(session == nil, @"the adopted request releases its session after the sheet goes");
                            finish();
                        });
                    });
                });
            });
        }];
        return;
    }

    if (is(@"stored-disabled")) {
        sg_rowsHeld = YES;
        [NSUserDefaults.standardUserDefaults setObject:@[@[@{@"title": @"Lyrics", @"enabled": @YES}]]
                                               forKey:@"spotifyglass.redesign.player.menuRows.track"];
        [self tap:^(CFTimeInterval took) {
            check(took >= 0, @"menu opened with stored actions");
            waitFor(^BOOL { return menuShows(@"Lyrics") && self.mockSheet != nil; }, 2, ^{
                check(menuShows(@"Lyrics"), @"the previously enabled Lyrics action is offered");
                pick(@"Lyrics");
                waitFor(^BOOL { return self.mockSheet != nil && !self.mockSheet.isBeingPresented; }, 60, ^{
                    [self.mockSheet giveRows];
                    waitFor(^BOOL { return self.sheetShown; }, 2, ^{
                        check(!sg_selected && self.sheetShown, @"disabled live Lyrics is not fired; its sheet is shown");
                        finish();
                    });
                });
            });
        }];
        return;
    }
    if ([run isEqualToString:@"beside"]) {
        // The ⋯ beside the title, where the Music app has it: in the add button's slot of the title row, the add button
        // and the X drawn by nothing and read by nothing, VoiceOver reading it with Spotify's ⋯'s words; a finger there
        // reaches it, and its touch down opens the menu.
        UIView *front = self.front;
        check(front.superview == self.titleRow && CGRectEqualToRect(front.frame, self.addElement.frame),
              [NSString stringWithFormat:@"the ⋯ in the add button's slot (%@, the slot %@)", NSStringFromCGRect(front.frame), NSStringFromCGRect(self.addElement.frame)]);
        // Spotify gives the add button its alpha back as it redraws its state; it stays put away.
        self.add.alpha = 1;
        [self.view layoutIfNeeded];
        check(self.addElement.alpha == 0 && self.addElement.accessibilityElementsHidden && self.banElement.alpha == 0 && self.banElement.accessibilityElementsHidden,
              @"the add button and the X are put away, their slots not drawn and not read, whatever alpha Spotify gives the button");
        check(front.isAccessibilityElement && [front.accessibilityLabel isEqualToString:@"More options"], [NSString stringWithFormat:@"VoiceOver reads it as Spotify's ⋯ (%@)", front.accessibilityLabel]);
        UIImage *glyph = [(UIButton *)front imageForState:UIControlStateNormal];
        check([glyph.description containsString:@"ellipsis"], @"it draws the ⋯");
        CGPoint slot = [self.titleRow convertPoint:CGPointMake(CGRectGetMidX(self.addElement.frame), CGRectGetMidY(self.addElement.frame)) toView:nil];
        check([self.view.window hitTest:slot withEvent:nil] == front, @"a touch in the slot reaches the ⋯");
        waitFor(^BOOL { return front.window && !self.transitionCoordinator; }, 60, ^{
            check(self.frontDowns == 0 && !openMenu() && sg_spotifyTaps == 0, @"nothing opened before the finger");
            [self tap:^(CFTimeInterval took) {
                check(took >= 0, @"a finger on the ⋯ opens the menu");
                check(self.frontDowns == 1, [NSString stringWithFormat:@"the mod's ⋯ sent its touch down (%lu)", (unsigned long)self.frontDowns]);
                // The finger lifted 0.08 s after the touch down; the press holds while the menu is up.
                after(0.5, ^{
                    check(self.frontUps == 0, [NSString stringWithFormat:@"with the menu up the press holds: no touch up yet (canceled %lu)", (unsigned long)self.frontCancels]);
                    [self.front.contextMenuInteraction dismissMenu];
                    waitFor(^BOOL { return self.frontUps > 0; }, 2, ^{
                        check(self.frontUps == 1, [NSString stringWithFormat:@"the menu's end lets the press go (%lu)", (unsigned long)self.frontUps]);
                        finish();
                    });
                });
            }];
        });
        return;
    }
    if ([run isEqualToString:@"star"]) {
        // Star add button on (issue #44): Spotify's add button stays on the row, drawn and read, its tap Spotify's, the X
        // put away and the ⋯ in the row's end. Spotify's rows held back, the menu,
        // which would have the add button's item then, has none: the button is on the row.
        UIView *front = self.front;
        CGRect bounds = self.titleRow.bounds;
        check(front.superview == self.titleRow && fabs(CGRectGetMaxX(front.frame) - CGRectGetMaxX(bounds)) < 0.5 && front.frame.size.width == 48,
              [NSString stringWithFormat:@"the ⋯ in the row's end (%@, the row %@)", NSStringFromCGRect(front.frame), NSStringFromCGRect(bounds)]);
        [self.view layoutIfNeeded];
        check(self.addElement.alpha == 1 && !self.addElement.accessibilityElementsHidden && self.banElement.alpha == 0 && self.banElement.accessibilityElementsHidden,
              @"the add button stays on the row, drawn and read; the X is put away");
        check(CGRectGetMaxX(self.addElement.frame) <= CGRectGetMinX(front.frame) + 0.5,
              [NSString stringWithFormat:@"the add button ends where the ⋯ starts (%@, ⋯ %@)", NSStringFromCGRect(self.addElement.frame), NSStringFromCGRect(front.frame)]);
        [self touch:self.addElement];
        waitFor(^BOOL { return self.addTaps > 0; }, 60, ^{
            check(self.addTaps == 1 && !openMenu() && self.frontDowns == 0, @"a finger on the add button runs Spotify's add action, not the menu");
            [self.more removeFromSuperview];
            [self tap:^(CFTimeInterval took) {
                check(took >= 0 && menuShowsAll(quickTitles()), @"a finger on the ⋯ opens the menu");
                check(!menuShowsAny(@[@"Save to Your Library", @"Change Where It's Saved"]), @"the menu has no add item, the add button being on the row");
                check(!sg_spotifyTaps, @"a detached header button does not receive the tap");
                [self mountHeaderMore];
                SGRPlayerMenuWatch(self.more);
                HarnessWhen(@"replacement header action reaches the sheet", ^BOOL{ return self.sheetWindow != nil; }, ^{
                    check(sg_spotifyTaps == 1 && !self.sheetShown, @"only the replacement supplies the hidden sheet");
                    finish();
                });
            }];
        });
        return;
    }

    if ([run isEqualToString:@"titleitems"]) {
        // A saved song, Spotify offering its X.
        self.add.selected = YES;
        self.add.accessibilityLabel = @"Added to playlist";
        self.banElement.hidden = NO;
        [self.view layoutIfNeeded];
    }
    if ([run isEqualToString:@"playlist"]) {
        // A song not saved yet, in a playlist, Spotify offering its X.
        sg_inPlaylist = YES;
        self.banElement.hidden = NO;
        [self.view layoutIfNeeded];
    }
    if ([run isEqualToString:@"stalecache"]) {
        // A song not saved yet out of a playlist, Spotify offering its X, the rows stored from a playlist's sheet.
        storePlaylistRows();
        self.banElement.hidden = NO;
        [self.view layoutIfNeeded];
    }
    if ([run hasPrefix:@"notup"]) {
        // Spotify's sheet taken into the mod's window but never up there, its rows never read: no rows stored
        // (`notup`), or a playlist's (`notup-stored`) standing for the add button and the X.
        sg_rowsHeld = sg_rowsNever = YES;
        if (is(@"notup-stored")) storePlaylistRows();
        else [NSUserDefaults.standardUserDefaults removeObjectForKey:@"spotifyglass.redesign.player.menuRows.track"];
        self.banElement.hidden = NO;
        [self.view layoutIfNeeded];
    }

    if ([run isEqualToString:@"timing"]) {
        [self tap:^(CFTimeInterval cold) {
            check(cold >= 0 && cold < 1, @"cold finger-down opens the menu within one second");
            [self.front.contextMenuInteraction dismissMenu];
            waitFor(^BOOL { return !openMenu() && self.sheetGone; }, 3, ^{
                check(!openMenu() && self.sheetGone, @"cold menu and backing sheet dismissed");
                [self tap:^(CFTimeInterval warm) {
                    check(warm >= 0 && warm < 0.25, @"warm finger-down opens the menu within 250 ms");
                    finish();
                }];
            });
        }];
        return;
    }

    [self tap:^(CFTimeInterval took) {
        // The simulator's first menu of a launch is slow (UIKit loading its menu classes); `timing` measures the rest.
        check(took >= 0 && took < 1, [NSString stringWithFormat:@"the menu is on screen %.0f ms after the tap", took * 1000]);
        check(self.front.userInteractionEnabled, @"the mod's ⋯ takes touches");
        check(menuShowsAll(quickTitles()), @"the quick row has Share, Add to Playlist and Add to Queue");
        // The song's actions first, laid out (no More), the player's own after them.
        NSArray<NSString *> *order = shownOrder(self.front);
        NSUInteger rows = [order indexOfObjectPassingTest:^BOOL(NSString *title, NSUInteger index, BOOL *stop) {
            return [title isEqualToString:@"<loading>"] || [spotifyRowTitles() containsObject:title];
        }];
        // The add button named for what its tap does (titleitems' song is saved), where it is sure to be: Spotify's
        // rows held back, or with no Like row (titleitems'). Rows that come at once with Spotify's Like row take it
        // out, as do rows stored with it (stalecache's).
        NSString *add = [run isEqualToString:@"titleitems"] ? @"Change Where It's Saved"
                      : sg_rowsHeld && ![run isEqualToString:@"stalecache"] && ![run isEqualToString:@"notup-stored"] ? @"Save to Your Library" : nil;
        NSMutableArray<NSString *> *want = [quickTitles() mutableCopy];
        if (add) [want addObject:add];
        if (rows != NSNotFound) [want addObjectsFromArray:@[order[rows], @"Speed, Pitch & Reverb", @"Customize Player"]];
        check(rows != NSNotFound && inOrder(order, want) && ![order containsObject:@"[More]"],
              [NSString stringWithFormat:@"the quick row, the add button, Spotify's rows, then the player's own: %@", [order componentsJoinedByString:@" | "]]);
        if ([run hasPrefix:@"notup"]) {
            [self run:run finish:finish];
            return;
        }
        // Spotify's sheet is asked for once the menu is up, into the mod's window, under the app's.
        waitFor(^BOOL { return self.sheetWindow != nil; }, 2, ^{
            check(sg_spotifyTaps == 1, [NSString stringWithFormat:@"Spotify's ⋯ action ran once, from code (%lu)", (unsigned long)sg_spotifyTaps]);
            check(sg_marked == 1, @"Speed and pitch was told the sheet is the player's");
            check(self.sheetWindow && self.sheetWindow != self.view.window && self.sheetWindow.windowLevel < self.view.window.windowLevel,
                  @"Spotify's sheet is in the mod's window, under the app's");
            check(!self.sheetShown, @"Spotify's sheet is not seen");
            check(openMenu() != nil, @"the menu is still up");
            [self run:run finish:finish];
        });
    }];
}

// `stalecache`'s next menu, a second after the last and its sheet went, on rows stored from a playlist's sheet again;
// `then` once Spotify's sheet is in the mod's window (its view loaded, so rows given then are kept).
- (void)nextStaleMenu:(dispatch_block_t)then {
    waitFor(^BOOL { return self.sheetGone && !openMenu(); }, 3, ^{
        check(self.sheetGone && !openMenu(), @"the last menu and its sheet went");
        waitFor(^BOOL { return !self.transitionCoordinator && !self.presentedViewController; }, 60, ^{
            storePlaylistRows();
            [self tap:^(CFTimeInterval took) {
                check(took >= 0, @"the next menu opened");
                waitFor(^BOOL { return self.sheetWindow != nil; }, 2, then);
            }];
        });
    });
}

// Waits for the sheet and the menu to go, then reports.
- (void)gone:(NSString *)what selected:(NSString *)selected from:(CFTimeInterval)from finish:(dispatch_block_t)finish {
    waitFor(^BOOL { return self.sheetGone && !openMenu(); }, 6, ^{
        check(self.sheetGone, [NSString stringWithFormat:@"%@: Spotify's sheet went, %.2f s later", what, CACurrentMediaTime() - from]);
        if (selected) check([sg_selected isEqualToString:selected], [NSString stringWithFormat:@"Spotify's %@ was selected (%@)", selected, sg_selected]);
        check(self.front.userInteractionEnabled, @"the mod's ⋯ still takes touches");
        finish();
    });
}

- (void)run:(NSString *)run finish:(dispatch_block_t)finish {
    if (is(@"lyrics-missing")) {
        HarnessWhen(@"live Spotify rows", ^BOOL { return menuShows(@"Go to album"); }, ^{
            check(!menuShows(@"Lyrics Line"), @"no switch when the sheet has no lyrics toggle");
            pick(@"Go to album");
            [self gone:@"album" selected:@"Go to album" from:CACurrentMediaTime() finish:finish];
        });
        return;
    }
    if (is(@"lyrics-switch")) {
        [self.mockSheet giveRows];
        HarnessWhen(@"live lyrics switch", ^BOOL { return menuShows(@"Lyrics Line"); }, ^{
            check(!menuShows(@"Lyrics • On") && [sg_elements[@"Lyrics Line"].subtitle isEqual:@"On"], @"one Lyrics Line, on");
            pick(@"Lyrics Line");
            [self gone:@"hide" selected:@"Lyrics • On" from:CACurrentMediaTime() finish:^{
                check(lyricsOff && sg_selectionCount == 1, @"hide fires once");
                sg_rowsHeld = NO;
                [self tap:^(CFTimeInterval took) {
                    HarnessWhen(@"lyrics off", ^BOOL {
                        return menuShows(@"Lyrics Line") && [sg_elements[@"Lyrics Line"].subtitle isEqual:@"Off"];
                    }, ^{
                        check(!menuShows(@"Lyrics • Off"), @"no duplicate native switch");
                        pick(@"Lyrics Line");
                        [self gone:@"show" selected:@"Lyrics • Off" from:CACurrentMediaTime() finish:^{
                            check(!lyricsOff && sg_selectionCount == 2, @"show fires once");
                            finish();
                        }];
                    });
                }];
            }];
        });
        return;
    }
    if ([run hasPrefix:@"notup"]) {
        // Never up, the sheet has no rows to give: the wait for them ends with the request window (3 s from Spotify's
        // ⋯ action), the loading row (`notup`) gives way, and the add button and the X are in the menu, also where
        // stored rows stood for them (`notup-stored`); the X's item fires the X.
        BOOL stored = [run isEqualToString:@"notup-stored"];
        __weak id session = [self.front valueForKey:@"session"];
        check(session != nil, @"the open player menu owns its session");
        check(stored ? menuShows(@"Hide in this playlist") && !menuShowsAny(@[@"Save to Your Library", @"Don't play this"])
                     : [shownOrder(self.front) containsObject:@"<loading>"],
              stored ? @"the stored Like and Hide stand for the add button and the X at first" : @"the loading row stands for Spotify's rows at first");
        waitFor(^BOOL { return menuShowsAll(@[@"Save to Your Library", @"Don't play this"]) && ![shownOrder(self.front) containsObject:@"<loading>"]; }, 5, ^{
            NSArray<NSString *> *order = shownOrder(self.front);
            CFTimeInterval waited = CACurrentMediaTime() - sg_sheetAskedAt;
            NSArray *expired = [quickTitles() arrayByAddingObjectsFromArray:@[@"Hide in this playlist", @"Add to Liked Songs", @"Go to album"]];
            check(![order containsObject:@"<loading>"] && [order containsObject:@"Spotify's options did not load"] &&
                  ![[NSSet setWithArray:order] intersectsSet:[NSSet setWithArray:expired]],
                  [NSString stringWithFormat:@"the loading row is gone %.1f s after Spotify's sheet was asked for: %@", waited, [order componentsJoinedByString:@" | "]]);
            check(menuShowsAll(@[@"Save to Your Library", @"Don't play this"]) && waited < 4,
                  [NSString stringWithFormat:@"the add button and the X are in the menu within the request window (%.1f s)", waited]);
            check(sg_spotifyTaps == 1 && !self.sheetWindow, @"Spotify's sheet was asked for once and never came up");
            check(openMenu() != nil && sg_selectionCount == 0, @"the menu is still up, nothing fired");
            pick(@"Don't play this");
            waitFor(^BOOL { return self.banTaps == 1 && !session; }, 2, ^{
                check(self.banTaps == 1 && self.addTaps == 0, @"picking the X's item fired Spotify's X");
                check(!session && sg_spotifyTaps == 1 && !sg_selectionCount, @"expired sheet releases without a late pick or second request");
                finish();
            });
        });
        return;
    }
    if ([run isEqualToString:@"rows"] || [run isEqualToString:@"sort"] || [run isEqualToString:@"wrapped"] || [run isEqualToString:@"popover"]) {
        waitFor(^BOOL { return menuShows(@"Go to album"); }, 3, ^{
                check(menuShowsAll(@[@"Go to album", @"Lyrics", @"Sleep timer"]), @"the menu lays out the rest of Spotify's rows, Sleep timer below the sheet's fold too");
                check(!menuShowsAny(@[@"Add to playlist", @"Add to queue"]), @"it leaves out the rows the quick row has");
                if ([run isEqualToString:@"sort"]) check(menuShows(@"Sort"), @"the mod's row in the sheet's header is among them");
                NSString *title = [run isEqualToString:@"sort"] ? @"Sort" : @"Go to album";
                pick(title);
                [self gone:[@"picked " stringByAppendingString:title] selected:title from:CACurrentMediaTime() finish:finish];
        });
        return;
    }
    if ([run isEqualToString:@"loading"]) {
        // The first menu ever: the system's loading row in place of Spotify's rows until they come, 1.5 s after the sheet.
        waitFor(^BOOL { return self.mockSheet.viewIfLoaded.window != nil; }, 60, ^{
            check(openMenu() && !menuShows(@"Go to album"), @"no rows before the sheet has them");
            [self.mockSheet giveRows];
            waitFor(^BOOL { return menuShows(@"Go to album"); }, 4, ^{
                check(menuShows(@"Go to album"), @"Spotify's rows came into the open menu");
                pick(@"Go to album");
                [self gone:@"picked Go to album" selected:@"Go to album" from:CACurrentMediaTime() finish:finish];
            });
        });
        return;
    }
    if ([run isEqualToString:@"stored"]) {
        // A second menu, its sheet's rows held back: it shows the first one's rows at once, and a pick on them
        // waits for the live ones.
        waitFor(^BOOL { return self.mockSheet.viewIfLoaded.window != nil; }, 60, ^{
            check(!menuShows(@"Go to album"), @"the first menu has no stored rows: it waits for the live ones");
            [self.mockSheet giveRows];
            waitFor(^BOOL { return menuShows(@"Go to album"); }, 3, ^{
                [self.front.contextMenuInteraction dismissMenu];
                waitFor(^BOOL { return self.sheetGone && !openMenu(); }, 3, ^{
                    check(self.sheetGone, @"the first menu closed with no pick took its sheet with it");
                    waitFor(^BOOL { return !self.transitionCoordinator; }, 60, ^{
                        [self tap:^(CFTimeInterval took) {
                            check(took >= 0 && took < 0.5, [NSString stringWithFormat:@"the second menu is on screen %.0f ms after the tap", took * 1000]);
                            waitFor(^BOOL { return menuShowsAll(@[@"Go to album", @"Sleep timer"]) && self.mockSheet; }, 60, ^{
                                check(menuShowsAll(@[@"Go to album", @"Sleep timer"]), @"the menu shows the stored rows at once, the live ones not in yet");
                                check(!self.mockSheet.loaded, @"(the live rows are not in)");
                                pick(@"Go to album");
                                waitFor(^BOOL { return !openMenu() && self.sheetWindow; }, 60, ^{
                                    check(!self.sheetGone && ![sg_selected isEqualToString:@"Go to album"], @"the pick waits for the live rows");
                                    [self.mockSheet giveRows];
                                    [self gone:@"picked Go to album from the stored rows" selected:@"Go to album" from:CACurrentMediaTime() finish:finish];
                                });
                            });
                        }];
                    });
                });
            });
        });
        return;
    }
    if ([run isEqualToString:@"slowsheet"]) {
        // Add to Queue picked while the sheet, up in the mod's window but its presentation not done, has no rows; the
        // request window ends (3 s) before the rows (3.4 s after the sheet loads) and the presentation's completion
        // (3.5 s late): the pick still waits for its row and fires it once, the sheet never shown.
        pick(@"Add to Queue");
        waitFor(^BOOL { return sg_selectionCount > 0 || self.sheetShown; }, 6, ^{
            check([sg_selected isEqualToString:@"Add to queue"] && !self.sheetShown,
                  [NSString stringWithFormat:@"the pick fired Spotify's Add to queue once its row came (%@), the sheet not shown (%d)", sg_selected, self.sheetShown]);
            check(sg_rowsGivenAt - sg_sheetAskedAt > 3, [NSString stringWithFormat:@"(the rows came %.1f s after the sheet was asked for, past the request window)",
                                                         sg_rowsGivenAt - sg_sheetAskedAt]);
            waitFor(^BOOL { return sg_sheetCompletedAt > sg_sheetAskedAt && self.sheetGone && !openMenu(); }, 60, ^{
                check(sg_sheetCompletedAt - sg_sheetAskedAt > 3, @"(the sheet's presentation completed after the request window)");
                check(sg_selectionCount == 1 && !self.sheetShown, [NSString stringWithFormat:@"it fired once (%lu), nothing shown after the late completion",
                                                                   (unsigned long)sg_selectionCount]);
                check(self.sheetGone && !openMenu(), @"the sheet and the menu are gone");
                finish();
            });
        });
        return;
    }
    if ([run isEqualToString:@"quick"] || [run isEqualToString:@"quicklate"]) {
        BOOL late = [run isEqualToString:@"quicklate"];
        pick(late ? @"Add to Playlist" : @"Add to Queue");
        CFTimeInterval picked = CACurrentMediaTime();
        waitFor(^BOOL { return self.sheetWindow && self.mockSheet && !openMenu(); }, 60, ^{
            check(!self.sheetShown && !self.sheetGone, @"the sheet stays hidden while the pick waits for its row");
            if (!late) {
                [self.mockSheet giveRows];
                [self gone:@"Add to Queue picked before the rows" selected:@"Add to queue" from:picked finish:finish];
                return;
            }
            HarnessWhen(@"sheet shown or 6 s elapsed since the pick", ^BOOL {
                return self.sheetShown || CACurrentMediaTime() - picked >= 6;
            }, ^{
                CFTimeInterval elapsed = CACurrentMediaTime() - picked;
                check(self.sheetShown && elapsed >= 3.5 && elapsed <= 6,
                      [NSString stringWithFormat:@"with no rows in 4 s Spotify's sheet is shown (%.2f s after the pick, shown %d)", elapsed, self.sheetShown]);
                check(!sg_selected, @"nothing was selected");
                finish();
            });
        });
        return;
    }
    if ([run isEqualToString:@"podcast"]) {
        [self.mockSheet giveRows];
        waitFor(^BOOL { return !menuShows(@"Add to Playlist"); }, 4, ^{
            check(!menuShows(@"Add to Playlist"), @"once the rows are in, the quick item this sheet has no row for is gone");
            check(menuShowsAll(@[@"Share", @"Add to Queue"]), @"the other quick items are still there");
            waitFor(^BOOL { return menuShows(@"Go to show"); }, 3, ^{
                check(menuShows(@"Go to show"), @"the menu lays out the podcast's other rows");
                pick(@"Go to show");
                [self gone:@"picked Go to show" selected:@"Go to show" from:CACurrentMediaTime() finish:finish];
            });
        });
        return;
    }
    if ([run isEqualToString:@"close"]) {
        after(0.3, ^{
            [self.front.contextMenuInteraction dismissMenu];
            CFTimeInterval closed = CACurrentMediaTime();
            // The sheet timed alone: the simulator's menu takes a second and more to fade out on its own.
            __block CFTimeInterval took = -1;
            waitFor(^BOOL { if (took < 0 && self.sheetGone) took = CACurrentMediaTime() - closed; return self.sheetGone && !openMenu(); }, 4, ^{
                check(self.sheetGone && took < 1, [NSString stringWithFormat:@"closing with no pick took the hidden sheet away, %.2f s later", took]);
                check(!sg_selected, @"nothing was selected");
                [self tap:^(CFTimeInterval took) {
                    check(took >= 0 && took < 0.5, [NSString stringWithFormat:@"a second tap opens the menu again, %.0f ms after it", took * 1000]);
                    finish();
                }];
            });
        });
        return;
    }
    if ([run isEqualToString:@"subpage"] || [run isEqualToString:@"sleep"]) {
        BOOL sleep = [run isEqualToString:@"sleep"];
        after(0.3, ^{
            waitFor(^BOOL { return !sleep || menuShows(@"Sleep timer"); }, 3, ^{
                pick(sleep ? @"Sleep timer" : @"Share");
                waitFor(^BOOL { return self.sheetShown && [self.sheet.topViewController.title hasSuffix:@"page"]; }, 4, ^{
                    check([sg_selected isEqualToString:sleep ? @"Sleep timer" : @"Share"], [NSString stringWithFormat:@"Spotify's row was tapped (%@)", sg_selected]);
                    check(self.sheetShown, @"the sheet is shown, over the player");
                    check([self.sheet.topViewController.title hasSuffix:@"page"], [NSString stringWithFormat:@"on the page the row pushed (%@)", self.sheet.topViewController.title]);
                    waitFor(^BOOL { return !openMenu(); }, 3, ^{
                        check(!openMenu(), @"the menu is gone");
                        // Closed, the mod's window goes back under the app's.
                        [self.sheet.presentingViewController dismissViewControllerAnimated:NO completion:nil];
                        waitFor(^BOOL { return !self.sheetWindow && !self.transitionCoordinator; }, 60, ^{
                            check(self.view.window.windowLevel > [self.front.window windowLevel] - 1 && !self.sheetWindow, @"the sheet closed, nothing of the mod's stays over the player");
                            UIWindow *host = nil;
                            for (UIWindow *window in self.view.window.windowScene.windows) if ([NSStringFromClass(window.class) isEqualToString:@"SGRSheetWindow"]) host = window;
                            check(host.windowLevel < self.view.window.windowLevel, [NSString stringWithFormat:@"the mod's window is back under the app's (level %.0f)", host.windowLevel]);
                            finish();
                        });
                    });
                });
            });
        });
        return;
    }
    if ([run isEqualToString:@"sleeppresent"]) {
        after(0.3, ^{
            waitFor(^BOOL { return menuShows(@"Sleep timer"); }, 3, ^{
                pick(@"Sleep timer");
                waitFor(^BOOL { return self.sleepSheet.viewIfLoaded.window && !self.sleepSheet.isBeingPresented; }, 4, ^{
                    UIViewController *sleepSheet = self.sleepSheet;
                    check(sleepSheet.viewIfLoaded.window == self.view.window && sleepSheet.presentingViewController == self,
                          @"Spotify's sleep timer sheet is up, from the player, in the app's window");
                    UIView *container = sleepSheet.presentationController.containerView;
                    check(container.alpha == 1 && container.userInteractionEnabled, @"and it is seen and takes touches, as Spotify's");
                    waitFor(^BOOL { return !openMenu(); }, 3, ^{
                        check(!openMenu(), @"no menu came up for it (the picked one faded out)");
                        check(sg_spotifyTaps == 1, @"Spotify's ⋯ action ran only once");
                        waitFor(^BOOL { return self.sheetGone; }, 60, ^{
                            check(self.sheetGone, @"the card it came from is gone, unseen");
                            check(sleepSheet.viewIfLoaded.window != nil, @"the sleep timer sheet is still up");
                            finish();
                        });
                    });
                });
            });
        });
        return;
    }
    if ([run isEqualToString:@"titleitems"]) {
        // The title row's buttons as items, after the quick row: a saved song's add button named for what its tap does
        // (not Spotify's "Added to playlist", nor a Liked Songs checkmark), drawn as Spotify's circled tick, beside the quick row's
        // playlist picker; and Spotify's X while Spotify shows it; a pick fires the button. Out of a playlist, a saved
        // song's sheet has neither a Like row nor Hide in this playlist, so both stay once Spotify's rows are in.
        waitFor(^BOOL { return menuShows(@"Go to album"); }, 3, ^{
            UIMenuElement *add = sg_elements[@"Change Where It's Saved"], *ban = sg_elements[@"Don't play this"];
            check(menuShows(@"Go to album") && menuShowsAll(@[@"Change Where It's Saved", @"Don't play this"]) && !menuShows(@"Added to playlist")
                  && !menuShows(@"Save to Your Library"), @"with Spotify's rows in, the saved song's add button and the X are in the menu");
            check([add isKindOfClass:UIAction.class] && ((UIAction *)add).state == UIMenuElementStateOff && [((UIAction *)add).image.description containsString:@"checkmark.circle.fill"],
                  [NSString stringWithFormat:@"the saved song's add button: not checked, Spotify's circled tick (%@)", ((UIAction *)add).image]);
            check(menuShows(@"Add to Playlist"), @"the quick row's playlist picker stays its own");
            check([ban isKindOfClass:UIAction.class] && ((UIAction *)ban).state == UIMenuElementStateOff, @"the X is a plain item");
            pick(@"Don't play this");
            check(self.banTaps == 1 && self.addTaps == 0, [NSString stringWithFormat:@"picking the X fired Spotify's X (%lu, add %lu)", (unsigned long)self.banTaps, (unsigned long)self.addTaps]);
            [self gone:@"picked the X" selected:nil from:CACurrentMediaTime() finish:finish];
        });
        return;
    }
    if ([run isEqualToString:@"playlist"]) {
        // In a playlist Spotify's rows have the add button's action (Add to Liked Songs) and the X's (Hide in this
        // playlist): their items go once the rows are in, and the next menu leaves them out at once from the stored
        // rows. Out of the playlist the live rows have no Hide, and the X's item comes back and fires the X.
        check(menuShowsAll(@[@"Save to Your Library", @"Don't play this"]), @"before Spotify's rows are in, both items are in the menu");
        [self.mockSheet giveRows];
        waitFor(^BOOL { return menuShows(@"Hide in this playlist") && !menuShowsAny(@[@"Save to Your Library", @"Don't play this"]); }, 3, ^{
            check(menuShowsAll(@[@"Add to Liked Songs", @"Hide in this playlist"]) && !menuShowsAny(@[@"Save to Your Library", @"Don't play this"]),
                  [NSString stringWithFormat:@"with Spotify's rows in, Spotify's Like and Hide rows stand for the add button and the X: %@",
                   [shownOrder(self.front) componentsJoinedByString:@" | "]]);
            [self.front.contextMenuInteraction dismissMenu];
            waitFor(^BOOL { return self.sheetGone && !openMenu(); }, 3, ^{
                check(self.sheetGone, @"the first menu closed with no pick took its sheet with it");
                waitFor(^BOOL { return !self.transitionCoordinator; }, 60, ^{
                    [self tap:^(CFTimeInterval took) {
                        check(took >= 0, @"the second menu opened");
                        waitFor(^BOOL { return self.mockSheet && menuShowsAll(@[@"Add to Liked Songs", @"Hide in this playlist"]); }, 60, ^{
                            check(!self.mockSheet.loaded && menuShowsAll(@[@"Add to Liked Songs", @"Hide in this playlist"])
                                  && !menuShowsAny(@[@"Save to Your Library", @"Don't play this"]),
                                  @"before its live rows, the stored rows' Like and Hide stand for the add button and the X");
                            sg_inPlaylist = NO;
                            [self.mockSheet giveRows];
                            // The menu's views follow the update with an animation, the old row's label going with it.
                            waitFor(^BOOL { return menuShows(@"Don't play this") && !menuShows(@"Hide in this playlist"); }, 3, ^{
                                check(menuShows(@"Don't play this") && !menuShows(@"Hide in this playlist"),
                                      @"out of the playlist the live rows have no Hide: the X's item is back");
                                check(menuShows(@"Add to Liked Songs") && !menuShows(@"Save to Your Library"), @"Spotify's Like row still stands for the add button");
                                check(inOrder(shownOrder(self.front), @[@"Add to Queue", @"Don't play this", @"Add to Liked Songs"]),
                                      [NSString stringWithFormat:@"the X's item is back after the quick row: %@", [shownOrder(self.front) componentsJoinedByString:@" | "]]);
                                pick(@"Don't play this");
                                check(self.banTaps == 1 && self.addTaps == 0, [NSString stringWithFormat:@"picking it fired Spotify's X (%lu, add %lu)",
                                                                               (unsigned long)self.banTaps, (unsigned long)self.addTaps]);
                                [self gone:@"picked the X" selected:nil from:CACurrentMediaTime() finish:finish];
                            });
                        });
                    }];
                });
            });
        });
        return;
    }
    if ([run isEqualToString:@"stalecache"]) {
        // Rows stored from a playlist's sheet, the song now out of one: the stored Hide in this playlist stands for the
        // X until the live rows are in, so the menu opens as the last one did. Picked, it is any stale stored row:
        // Spotify's sheet is shown once the live rows come without Hide, or once they never come, and the X is never
        // fired for it; with the menu up and no rows coming, the X's item comes back; and a live Hide grayed out
        // leaves the X's item in.
        check(menuShowsAll(@[@"Add to Liked Songs", @"Hide in this playlist"]) && !menuShowsAny(@[@"Save to Your Library", @"Don't play this"]),
              @"before the live rows, the stored Like and Hide rows stand for the add button and the X");
        pick(@"Hide in this playlist");
        waitFor(^BOOL { return self.mockSheet.viewIfLoaded.window && !openMenu(); }, 60, ^{
            check(self.banTaps == 0 && sg_selectionCount == 0, @"the stored Hide waits for the live rows");
            [self.mockSheet giveRows];
            waitFor(^BOOL { return self.sheetShown; }, 3, ^{
                check(self.sheetShown && self.banTaps == 0 && self.addTaps == 0 && sg_selectionCount == 0,
                      [NSString stringWithFormat:@"the live rows have no Hide: Spotify's sheet is shown, neither the X (%lu) nor the add button (%lu) nor a row (%lu) fired",
                       (unsigned long)self.banTaps, (unsigned long)self.addTaps, (unsigned long)sg_selectionCount]);
                [self.sheet.presentingViewController dismissViewControllerAnimated:NO completion:nil];
                [self nextStaleMenu:^{
                    pick(@"Hide in this playlist");
                    waitFor(^BOOL { return self.sheetShown; }, 6, ^{
                        check(self.sheetShown && self.banTaps == 0 && self.addTaps == 0 && sg_selectionCount == 0,
                              [NSString stringWithFormat:@"no live rows in time: Spotify's sheet is shown, neither the X (%lu) nor the add button (%lu) fired",
                               (unsigned long)self.banTaps, (unsigned long)self.addTaps]);
                        [self.sheet.presentingViewController dismissViewControllerAnimated:NO completion:nil];
                        [self nextStaleMenu:^{
                            check(!menuShows(@"Don't play this"), @"the next menu opens as the last did, the stored Hide standing for the X");
                            waitFor(^BOOL { return menuShows(@"Don't play this"); }, 6, ^{
                                check(menuShows(@"Don't play this") && inOrder(shownOrder(self.front), @[@"Add to Queue", @"Don't play this", @"Add to Liked Songs"]),
                                      [NSString stringWithFormat:@"the rows given up on, the X's item is back after the quick row: %@",
                                       [shownOrder(self.front) componentsJoinedByString:@" | "]]);
                                pick(@"Don't play this");
                                check(self.banTaps == 1, @"picking it fired Spotify's X");
                                sg_inPlaylist = sg_hideGrayed = YES;
                                [self nextStaleMenu:^{
                                    [self.mockSheet giveRows];
                                    // The menu's views follow the update with an animation, the stored rows' labels going with it.
                                    waitFor(^BOOL { return menuShowsAll(@[@"Don't play this", @"Hide in this playlist"]); }, 3, ^{
                                        check(menuShowsAll(@[@"Don't play this", @"Hide in this playlist"]) && !menuShows(@"Save to Your Library"),
                                              [NSString stringWithFormat:@"a live Hide grayed out leaves the X's item in; the enabled Like row still stands for the add button: %@",
                                               [shownOrder(self.front) componentsJoinedByString:@" | "]]);
                                        pick(@"Don't play this");
                                        check(self.banTaps == 2 && sg_selectionCount == 0, @"picking it fired Spotify's X, no row of Spotify's");
                                        [self gone:@"picked the X" selected:nil from:CACurrentMediaTime() finish:finish];
                                    });
                                }];
                            });
                        }];
                    });
                }];
            });
        });
        return;
    }
    if ([run isEqualToString:@"animated"]) {
        check([self.secondTitle.superview.subviews.lastObject isKindOfClass:UIButton.class] &&
              self.secondTitle.superview.subviews.lastObject != self.front, @"two distinct title rows have installed menu buttons");
        check([((UIAction *)sg_elements[@"Customize Player"]).subtitle isEqual:@"Fluid"], @"Customize Player shows the current choice");
        pick(@"Customize Player");
        check(sg_backgroundFrom == self.front, @"Customize Player from row A uses A's button after row B lays out");
        [self gone:@"picked Customize Player" selected:nil from:CACurrentMediaTime() finish:finish];
        return;
    }
    if ([run isEqualToString:@"effects"]) {
        check(menuShowsAll(@[@"Audio effects", @"2 effects"]), @"Audio effects is in the menu with the effects' summary under it");
        pick(@"Audio effects");
        check(sg_effectsSheets == 1 && sg_effectsFrom == self.front, @"Audio effects asks for the page's sheet once, from the player's ⋯");
        [self gone:@"picked Audio effects" selected:nil from:CACurrentMediaTime() finish:finish];
        return;
    }
    check(NO,[NSString stringWithFormat:@"no scenario %@", run]);
    finish();
}

@end

@interface SGHarnessApp : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation SGHarnessApp
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    if (is(@"normalize")) {
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        NSArray *all = @[@"save", @"hide", @"chapters", @"spotify", @"sound", @"audioEffects", @"songCard", @"trackReleases", @"blockSong",
                         @"lyricsPiP", @"queue", @"lyricsSearch", @"lyricsStyle", @"customVideo", @"background", @"lyricsSource", @"trackColors"];
        for (id corrupt in @[@"not a dictionary", @{@"main": @1, @"more": @{}}]) {
            [defaults setObject:corrupt forKey:SGRKeyPlayerMenuLayout];
            check([SGRMenuLayoutForKey(SGRKeyPlayerMenuLayout) isEqual:@{@"main":all, @"more":@[], @"hidden":@[]}], @"malformed layout restores default order");
        }
        [defaults setObject:@{@"main":@[@"queue", @17, @"invalid", @"queue"], @"more":@[@"queue", @"sound", @"sound", @{}]} forKey:SGRKeyPlayerMenuLayout];
        check([SGRMenuLayoutForKey(SGRKeyPlayerMenuLayout) isEqual:@{@"main":@[@"queue", @"save", @"hide", @"chapters", @"spotify", @"audioEffects", @"songCard", @"trackReleases", @"blockSong",
             @"lyricsPiP", @"lyricsSearch", @"lyricsStyle", @"customVideo", @"background", @"lyricsSource", @"trackColors"], @"more":@[@"sound"], @"hidden":@[]}], @"main wins duplicates and missing known items return in default order");
        exit(0);
    }
    if (is(@"lyrics-hold")) {
        UIControl *glyph = [UIControl new];
        sg_state = [SPTPlayerState new];
        sg_state.track = [SPTPlayerTrack new];
        sg_state.track.URI = @"spotify:track:harness";
        check(!SGRPlayerLyricsHoldMenu(glyph), @"lyrics off offers no menu");
        sg_lyricsEnabled = YES;
        UIMenu *menu = SGRPlayerLyricsHoldMenu(glyph);
        check([[menu.children valueForKey:@"title"] isEqual:@[@"Lyrics Source", @"Sync"]], @"hold offers source and sync");
        for (UIAction *action in menu.children) {
            [glyph addAction:action forControlEvents:UIControlEventPrimaryActionTriggered];
            [glyph sendActionsForControlEvents:UIControlEventPrimaryActionTriggered];
            [glyph removeAction:action forControlEvents:UIControlEventPrimaryActionTriggered];
        }
        check(sg_sourceAnchor == glyph && [sg_synced isEqual:@"harness"], @"source anchors to glyph and sync opens for song");
        sg_state.track.URI = [NSURL URLWithString:@"spotify:episode:harness"];
        check(!SGRPlayerLyricsHoldMenu(glyph), @"episode offers no menu");
        sg_state.track.URI = @"spotify:track:harness";
        __weak UIButton *released;
        @autoreleasepool {
            UIButton *button = [UIButton new];
            released = button;
            button.menu = SGRPlayerLyricsHoldMenu(button);
        }
        check(!released, @"the menu does not retain its presenting button");
        sg_lyricsTrack = nil;
        check(!SGRPlayerLyricsHoldMenu(glyph), @"missing song offers no menu");
        exit(0);
    }
    if (is(@"slowsheet")) {
        // Over ContextMenu.x's own hook (installed before launch): Spotify's sheet presented in the mod's window goes up at
        // once, attached and with its presenting controller, but its presentation's completion comes 3.5 s late, after
        // the request window.
        Method present = class_getInstanceMethod(UIViewController.class, @selector(presentViewController:animated:completion:));
        __block IMP hooked = NULL;
        hooked = method_setImplementation(present, imp_implementationWithBlock(^(UIViewController *from, UIViewController *presented, BOOL animated, void (^completion)(void)) {
            void (^done)(void) = completion;
            if (completion && [NSStringFromClass(from.viewIfLoaded.window.class) isEqualToString:@"SGRSheetWindow"] && presented == sg_player.sheet) {
                done = ^{
                    after(3.5, ^{
                        sg_sheetCompletedAt = CACurrentMediaTime();
                        NSLog(@"[harness] the sheet's presentation completes, %.1f s after it was asked for", sg_sheetCompletedAt - sg_sheetAskedAt);
                        completion();
                    });
                };
            }
            ((void (*)(id, SEL, id, BOOL, id))hooked)(from, @selector(presentViewController:animated:completion:), presented, animated, done);
        }));
    }
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.traitOverrides.displayScale = 3;
    sg_player = [SGHarnessPlayer new];
    self.window.rootViewController = sg_player;
    [self.window makeKeyAndVisible];
    return YES;
}
@end

static void resetMenuPrefs(void) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setBool:YES forKey:@"spotifyglass.redesign"];
    [defaults removeObjectForKey:SGRKeyMenuIcons];
    [defaults removeObjectForKey:SGRKeyPlayerMenuLayout];
    for (NSString *key in defaults.dictionaryRepresentation.allKeys) {
        if ([key hasPrefix:@"spotifyglass.redesign.player.menuRows"]) [defaults removeObjectForKey:key];
    }
}

__attribute__((constructor(101))) static void sgr_harnessDefaults(void) {
    NSArray<NSString *> *arguments = NSProcessInfo.processInfo.arguments;
    scenarios = arguments.count > 1 ? [arguments.lastObject componentsSeparatedByString:@","] : @[@"rows"];
    resetMenuPrefs();
    sg_elements = [NSMutableDictionary dictionary];
    Method make = class_getClassMethod(UIAction.class, @selector(actionWithTitle:image:identifier:handler:));
    sg_actionWithTitle = method_setImplementation(make, (IMP)recordAction);
    Method menu = class_getClassMethod(UIMenu.class, @selector(menuWithTitle:image:identifier:options:children:));
    sg_menuWithTitle = method_setImplementation(menu, (IMP)recordMenu);
}

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(SGHarnessApp.class));
    }
}
