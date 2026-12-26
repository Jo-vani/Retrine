// Mod Settings' main page as App/ModSettings.x builds it, opened the way holding Home opens it
// (SGOpenModSettings), with the real App/Pages.m behind its Redesigned UI switch and the real Settings/
// framework and About page; stubs.m stands in for other pages and actions. The launch line sets the look up and then plays
// actions, one every 0.9 s from 1 s in; screenshot after.
//
//     THEOS=$HOME/theos ./build.sh && xcrun simctl install <udid> build/ModSettingsHarness.app
//     xcrun simctl launch <udid> com.retrine.modsettingsharness [setup...] [action...]
//
// Setup: redesign (Redesigned UI stored on), warning (a red environment row at the top), keep (the stored
// look stays; otherwise it is cleared first), system (the window in the system's appearance under a dark
// navigation stack, as Spotify's is; light-check.sh).
// Actions: toggle=<section>.<row> (that row's switch flipped the way a tap does), cancel (the alert that
// switch brings up closed with Later), bottom (scrolled to the end), dump (the rows of each section and
// what each reads beside its chevron, to the log), gated (a page of a switch, ten rows, a headed and noted
// section of twelve rows shown only while the switch is on, and a row that comes by itself), later (that row
// let come; the page's ticker brings it), top (scrolled to the start), layout (the scroll offset, and each
// section's rows and heading and note heights, to the log), needs (the Lock screen artwork section below iOS
// 26), tap=<section>.<row> (that row selected, and the alert it brings up logged), rows (the row the mod adds to
// Spotify's settings list and drawer, after each list is emptied of its subviews, counted to the log), alerts (a
// page of SGModPage's alerts) with info, lock and toggle=0.1 bringing each up, information (SGPresentInformation
// over the page), look (log the top controller, appearance and frame; look=alert waits for a settled alert).
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Settings/SGPage.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import <CoreText/SFNTLayoutTypes.h>
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/Flags/Flags.h"

static BOOL hasDenserRows;
SGFlagCatalog SGGetFlagCatalog(void) {
    static const SGFlagDef flags[] = {
        {"ios-feature-yourlibaryx.denser_rows_enabled", SGFlagBool},
        {"ios-feature-yourlibaryx.recents_enabled", SGFlagBool},
    };
    return hasDenserRows ? (SGFlagCatalog){flags, 2} : (SGFlagCatalog){flags + 1, 1};
}
#import "Shared/Gestures/Gestures.h"
#import "App/About/About.h"
#import "App/RootHeader.h"
#import "App/Onboarding/Onboarding.h"
#import "Redesigned/Kit/SGRLayout.h"
#import "Shared/AutoMix/AutoMix.h"
#import "Shared/VitrineDJ/VitrineDJ.h"
#import "App/Pages.h"
#import "Shared/LocalFiles/LocalAudioImport.h"
#import "Shared/LocalFiles/LocalMusicStore.h"
#import "../harness-wait.h"
#if SG_PIXIE_HARNESS
void SGLoadPixie(void);
void SGCheckPixie(UINavigationController *navigation);
#endif
#import <stdatomic.h>

extern atomic_uint playbackReads;
extern BOOL holdPlaybackResult;
extern dispatch_block_t heldPlaybackResult;

// Spotify's page protocol, so SGRegisterPages finds one and the page is pushed as on the phone.
@protocol SPTPageController <NSObject>
@end

// Settings/SGSettingsIndex.m's search rules, tested without a search bar.
#import "Settings/SGSettingsIndex.h"
#import "Settings/SGSettingsSearch.h"

// A page of the search's own: rows whose titles stand in for real settings, and one row that opens a page under it.
@interface SGSearchFixturePage : SGModPage
@property(nonatomic,strong) UINavigationController *fallback;
@end
@implementation SGSearchFixturePage
- (void)presentViewController:(UIViewController *)page animated:(BOOL)animated completion:(void (^)(void))completion {
    if ([page isKindOfClass:UINavigationController.class]) self.fallback=(id)page;
    else [super presentViewController:page animated:animated completion:completion];
}
@end
static SGModPage *searchHarnessPage(void) {
    SGModRow *plain = SGModRow.new;
    plain.title = @"Plain row";
    plain.key = @"spotifyglass.harness.search.plain";
    SGModRow *under = SGModRow.new;
    under.title = @"Second row";
    under.key = @"spotifyglass.harness.search.second";
    under.markedNewAs = @"fixtureChild";
    SGModRow *page = SGWithNew(SGPageRow(@"Live Activity", ^UIViewController *{
        return [[SGModPage alloc] initWithTitle:@"Live Activity" intro:nil
                                       sections:@[SGSection(nil, @[under])] footer:nil];
    }), @"fixturePage");
    page.searchIdentifier = @"page.liveactivity";
    SGModRow *foreign = SGPageRow(@"Pixie Download Manager", ^UIViewController *{
        UIViewController *result=[UIViewController new];result.title=@"Unregistered page";return result;
    });
    return [[SGSearchFixturePage alloc] initWithTitle:@"Search" intro:nil sections:@[
        SGSection(nil, @[plain]),
        SGSection(nil, @[page,foreign]),
    ] footer:nil];
}

static NSUInteger searchControllerChecks(UINavigationController *nav) {
    __block NSUInteger failures = 0;
    void (^check)(BOOL, NSString *) = ^(BOOL ok, NSString *what) {
        if (!ok) {
            failures++;
            fprintf(stderr, "[harness] search controller FAIL %s\n", what.UTF8String);
        }
    };
    // Two places to show on the empty field, stored the way the results would store them.
    SGSearchForgetRecents();
    SGSettingsIndex *history = [SGSettingsIndex new];
    [history rememberPlace:@[@"page.liveactivity"]];
    [history rememberPlace:@[@"spotifyglass.harness.search.plain"]];

    SGModPage *page = (SGModPage *)nav.topViewController;
    UITableView *root = page.tableView;
    root.tableFooterView = [[UIView alloc] initWithFrame:root.bounds];
    [root layoutIfNeeded];
    root.contentOffset = CGPointMake(0, 44 - root.adjustedContentInset.top);
    [root layoutIfNeeded];
    CGFloat offset = root.contentOffset.y;
    NSIndexPath *path = [NSIndexPath indexPathForRow:0 inSection:1];
    UITableViewCell *cell = [root cellForRowAtIndexPath:path];
    UIListContentConfiguration *content = (id)cell.contentConfiguration;
    NSString *badge = SGL(@"settings.common.new", @"New");
    check(cell.window && content.attributedText.length && [cell.accessibilityLabel containsString:badge],
          @"the unvisited page shows and announces New");
    SGSettingsResults *search = SGSettingsSearchField(page);
    check(search != nil, @"a searchable page heads itself with a field");

    // An empty field, up: the recents' table is what shows, and it holds them.
    search.active = YES;
    check(search.tableView.window != nil, @"an empty field up shows its results");
    UITableView *table = search.tableView;
    NSInteger recents = [table.dataSource tableView:table numberOfRowsInSection:0];
    check(recents == 2, @"the empty field's results hold both stored places");

    // Typed, then cleared: the table stays, and the recents come back.
    search.field.text = @"plain";
    [search.field sendActionsForControlEvents:UIControlEventEditingChanged];
    check(search.tableView.window != nil && [table.dataSource tableView:table numberOfRowsInSection:1] == 1,
          @"a typed query shows its row");
    search.field.text = @"";
    [search.field sendActionsForControlEvents:UIControlEventEditingChanged];
    check(search.tableView.window != nil, @"an emptied field still shows its results");
    check([table.dataSource tableView:table numberOfRowsInSection:0] == 2, @"the recents are back on an emptied field");

    search.active = NO;
    check(!table.window, @"a closed field shows no results");
    search.active = YES;
    check([table.dataSource tableView:table numberOfRowsInSection:0] == 2, @"up again, the recents are shown once more");

    search.field.text=@"Pixie Download Manager";
    [search.field sendActionsForControlEvents:UIControlEventEditingChanged];
    if ([table.dataSource tableView:table numberOfRowsInSection:1]==1) {
        [table.delegate tableView:table didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:1]];
        check(nav.topViewController==page && [((SGSearchFixturePage *)page).fallback.topViewController.title isEqual:@"Unregistered page"],
              @"nonconforming search destination is presented outside the host stack");
    }else check(NO,@"Pixie row is indexed");

    search.active = YES;
    search.field.text = @"Live Activity";
    [search.field sendActionsForControlEvents:UIControlEventEditingChanged];
    HARNESS_CHECK([table.dataSource tableView:table numberOfRowsInSection:1] > 0);
    [table.delegate tableView:table didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:1]];
    NSDictionary *seen = [NSUserDefaults.standardUserDefaults dictionaryForKey:SGKeySeenNew];
    HARNESS_CHECK([seen[@"fixturePage"] boolValue] && ![seen[@"fixtureChild"] boolValue]);
    HARNESS_AWAIT([nav.topViewController.title isEqual:@"Live Activity"] && !nav.transitionCoordinator);
    [nav popViewControllerAnimated:YES];
    HARNESS_AWAIT(nav.topViewController == page && root.window && !nav.transitionCoordinator);
    [root layoutIfNeeded];
    cell = [root cellForRowAtIndexPath:path];
    content = (id)cell.contentConfiguration;
    check(cell.window && !content.attributedText && [content.text isEqual:@"Live Activity"],
          @"the visited page returns with a plain title");
    check(![cell.accessibilityLabel containsString:badge], @"the visited page no longer announces New");
    check(fabs(root.contentOffset.y - offset) <= 0.5, @"returning from search keeps the root offset");

    SGSearchForgetRecents();
    fprintf(stderr, "[harness] search controller checks: %lu failure(s)\n", (unsigned long)failures);
    return failures;
}

// A real search over the page Mod Settings makes: the places its rows are stored as are the rows' own names (their
// searchIdentifier, else their key), never their titles, so a place survives a language switch and a look switch.
static NSUInteger searchPlacesChecks(void) {
    __block NSUInteger failures = 0;
    void (^check)(BOOL, NSString *) = ^(BOOL ok, NSString *what) {
        if (!ok) {
            failures++;
            fprintf(stderr, "[harness] search places FAIL %s\n", what.UTF8String);
        }
    };
    SGSearchForgetRecents();
    // The page the app opens, over a navigation stack of the harness's own.
    UIViewController *home = [UIViewController new];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:home];
    UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
    window.traitOverrides.displayScale = 2;
    window.rootViewController = nav;
    window.hidden = NO;
    SGOpenModSettings(home.view);
    SGModPage *page = (SGModPage *)nav.topViewController;
    [page loadViewIfNeeded];
    SGSettingsIndex *index = [SGSettingsIndex new];
    NSArray *headings = @[SGL(@"settings.main.look.header", @"Look & navigation"), SGL(@"settings.main.screens.header", @"Screens"),
        SGL(@"settings.main.sound", @"Audio, playback & vibrations"), SGL(@"settings.main.outside.header", @"Outside Spotify & devices"),
        SGL(@"settings.main.privacy.header", @"Privacy, network & downloads"), SGL(@"settings.main.advanced.header", @"More")];
    NSMutableArray *namedSections = [NSMutableArray array];
    for (SGModSection *section in page.sections) if (section.title.length) [namedSections addObject:section.title];
    check([namedSections isEqual:headings], @"six root headings in navigation order");
    // Search the visible language, but keep the stored place independent of it. Reindex the same open
    // page after a look switch, as live search does when settings change.
    BOOL savedLook = SGRedesignedUIStored();
    for (NSNumber *look in @[@NO, @YES]) {
        SGSetEnabled(SGKeyRedesign, look.boolValue);
        [index startWithRoot:page];
        while (index.running) [index step];
        NSArray<SGSettingsHit *> *hits = [index hitsForQuery:SGL(@"settings.main.appearance.title", @"Appearance")];
        check(hits.count > 0 && hits.firstObject.place != nil, @"the main page's rows have places");
        BOOL titled = NO;
        for (SGSettingsHit *hit in [index hitsForQuery:SGL(@"settings.main.player.title", @"Player")]) {
            if (hit.place.count == 1 && [hit.place.firstObject isEqual:hit.title]) titled = YES;
        }
        check(!titled, @"no place is a row's title");
        NSArray *place = look.boolValue ? @[@"page.appearance.redesigned"] : @[@"page.appearance.native"];
        check([hits.firstObject.place isEqualToArray:place], @"the Appearance row's place names the stored look");
        NSString *venue = [NSString stringWithFormat:@"%@ %@", SGL(@"settings.main.sing.title", @"Karaoke"), SGL(@"settings.stage.venue", @"Venue")];
        NSString *part = [NSString stringWithFormat:@"%@ %@", SGL(@"settings.stage.title", @"Stage"), SGL(@"settings.karaoke.part.title", @"Your part")];
        check([[[index hitsForQuery:venue] valueForKey:@"place"] containsObject:@[@"page.stage", @"spotifyglass.sing.stage.venue"]],
              @"Karaoke leads to the Stage venue");
        check([[[index hitsForQuery:part] valueForKey:@"place"] containsObject:@[@"page.sing", @"spotifyglass.sing.part"]],
              @"Stage leads to Karaoke's duet setting");
        NSArray *libraryPlace = look.boolValue ? @[@"page.search.redesigned", @"spotifyglass.redesign.library.hideChips"]
                                               : @[@"page.search.native", @"spotifyglass.adblock.searchVideos"];
        NSString *libraryQuery = look.boolValue ? SGL(@"settings.library.compact.title", @"Compact library")
                                                : SGL(@"settings.privacy.hide_search_carousel.title", @"Hide the video carousel in Search");
        check([[index hitsForQuery:libraryQuery].firstObject.place isEqual:libraryPlace], @"Search & Library indexes the selected look's settings");
        if (!look.boolValue) {
            NSString *denser = SGL(@"settings.home.library.denser_rows.title", @"Denser rows");
            check(![index hitsForQuery:denser].count, @"an unavailable Library flag is not searchable");
            hasDenserRows = YES;
            [index startWithRoot:page];
            while (index.running) [index step];
            check([[index hitsForQuery:denser].firstObject.title isEqual:denser], @"the catalog enables Denser rows in Library search");
        }
        SGSearchForgetRecents();
        // Seed as the previous release wrote them, without the current root's redirects.
        SGSettingsIndex *legacy = [SGSettingsIndex new];
        [legacy rememberPlace:look.boolValue ? @[@"page.library.redesigned", @"spotifyglass.redesign.library.hideChips"]
                                             : @[@"page.ads", @"spotifyglass.adblock.searchVideos"]];
        check([index.recentHits.firstObject.place isEqual:libraryPlace], @"a saved Library or carousel result now leads to its new page");
        [legacy rememberPlace:@[look.boolValue ? @"page.player.native" : @"page.player.redesigned", @"page.player.localfiles"]];
        check([index.recentHits.firstObject.place isEqual:@[@"page.playback", @"page.player.localfiles"]], @"the other look's old Player recent opens Local files in Playback");
        [legacy rememberPlace:@[look.boolValue ? @"page.lyrics.native" : @"page.lyrics.redesigned", @"page.lyrics.sing"]];
        check([index.recentHits.firstObject.place isEqual:@[@"page.sing"]], @"the other look's old Karaoke recent opens the shared destination");
        [legacy rememberPlace:@[@"page.mod", SGKeyShowCacheLimit]];
        check([index.recentHits.firstObject.place isEqual:@[@"page.mod", @"page.mod.storage", SGKeyShowCacheLimit]], @"the old cache setting resolves inside Mod Storage");
        NSArray *translation = @[look.boolValue ? @"page.lyrics.redesigned" : @"page.lyrics.native", @"page.lyrics.translation", @"spotifyglass.lyrics.translationPrompt"];
        [legacy rememberPlace:@[@"page.lyrics.redesigned", translation[1], @"page.lyrics.gemini", translation[2]]];
        check([index.recentHits.firstObject.place isEqual:translation], @"both looks resolve the shared translation prompt");
        [legacy rememberPlace:@[translation[0], translation[1], @"page.lyrics.gemini"]];
        check([index.recentHits.firstObject.place isEqual:@[@"page.apiKeys", @"page.lyrics.gemini"]], @"a saved provider opens under API keys");
        check([[[index hitsForQuery:@"Gemini"] valueForKey:@"place"] containsObject:@[@"page.apiKeys", @"page.lyrics.gemini.key"]],
              @"the API key row itself can be found by provider");
    }
    SGSearchForgetRecents();
    SGSetEnabled(SGKeyRedesign, savedLook);
    // One real import and one stale record. Read the parent first: visiting Imported files prunes stale records.
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    NSArray *savedImports = [store arrayForKey:SGKeyLocalAudioImported];
    [store removeObjectForKey:SGKeyLocalAudioImported];
    atexit_b(^{ [store setObject:savedImports forKey:SGKeyLocalAudioImported]; });
    NSURL *input = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString]];
    HARNESS_CHECK([NSData.data writeToURL:input atomically:YES]);
    NSArray *failed;
    NSString *copied = SGLocalAudioImport(@[input], SGLocalAudioFolder(), store, &failed).firstObject;
    HARNESS_CHECK(copied && !failed.count);
    NSArray *records = [store arrayForKey:SGKeyLocalAudioImported];
    [store setObject:[records arrayByAddingObject:@{@"name":@"missing.mp3", @"inode":@0}] forKey:SGKeyLocalAudioImported];
    SGModPage *playback = (id)SGPlaybackSettingsPage();
    SGModRow *local = nil;
    for (SGModSection *group in playback.sections) for (SGModRow *row in group.rows)
        if ([row.searchIdentifier isEqual:@"page.player.localfiles"]) local = row;
    HARNESS_CHECK(local.value && local.value() && playbackReads == 0);
    [playback loadViewIfNeeded];
    [playback beginAppearanceTransition:YES animated:NO];
    [playback endAppearanceTransition];
    HARNESS_AWAIT([local.value() isEqual:@"1"]);
    HARNESS_CHECK([store arrayForKey:SGKeyLocalAudioImported].count == 1);
    unsigned reads = playbackReads;
    for (int i = 0; i < 3; i++) {
        [playback tick];
        HARNESS_CHECK([local.value() isEqual:@"1"]);
    }
    HARNESS_CHECK(reads > 0 && playbackReads == reads);
    NSString *second = SGLocalAudioImport(@[input], SGLocalAudioFolder(), store, &failed).firstObject;
    HARNESS_CHECK(second && !failed.count);
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center postNotificationName:SGLocalMusicFilesDidChangeNotification object:nil];
    HARNESS_AWAIT([local.value() isEqual:@"2"]);
    holdPlaybackResult = YES;
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    HARNESS_AWAIT(heldPlaybackResult != nil);
    holdPlaybackResult = NO;
    HARNESS_CHECK(SGLocalAudioDelete(second, SGLocalAudioFolder(), store));
    [center postNotificationName:SGLocalMusicFilesDidChangeNotification object:nil];
    HARNESS_AWAIT([local.value() isEqual:@"1"]);
    heldPlaybackResult();
    heldPlaybackResult = nil;
    HARNESS_CHECK([local.value() isEqual:@"1"]);
    HARNESS_CHECK(SGLocalAudioDelete(copied, SGLocalAudioFolder(), store));
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    HARNESS_AWAIT([local.value() isEqual:@"0"]);
    [playback beginAppearanceTransition:NO animated:NO];
    [playback endAppearanceTransition];
    fprintf(stderr, "[harness] playback: search and ticks 0 reads, worker counts 1→2→1→0, stale result ignored\n");
    [store removeObjectForKey:SGKeyLocalAudioImported];
    HARNESS_CHECK([NSFileManager.defaultManager removeItemAtURL:input error:nil]);
    window.hidden = YES;
    fprintf(stderr, "[harness] search places checks: %lu failure(s)\n", (unsigned long)failures);
    return failures;
}

BOOL SGHarnessWarning;
extern NSUInteger SGHarnessReads;

@interface SGSearchDestinationCheck : NSObject <UINavigationControllerDelegate>
@property (nonatomic, strong) UINavigationController *nav;
@property (nonatomic, strong) SGModPage *root;
@property (nonatomic) NSUInteger destination;
@end

@implementation SGSearchDestinationCheck
- (void)start {
    self.root = (SGModPage *)self.nav.topViewController;
    self.nav.delegate = self;
    SGSearchForgetRecents();
    [self search];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 15 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        HARNESS_FAIL(@"search did not finish opening destination %lu", (unsigned long)self.destination);
    });
}
- (void)search {
    SGSettingsResults *search = SGSettingsSearchField(self.root);
    search.field.text = self.destination == 0
        ? SGL(@"settings.main.audio_effects.title", @"Audio effects")
        : SGL(@"settings.main.all_flags.title", @"All flags");
    search.active = YES;
    UITableView *table = search.tableView;
    HARNESS_CHECK([table.dataSource tableView:table numberOfRowsInSection:1] > 0);
    [table.delegate tableView:table didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:1]];
}
- (void)navigationController:(UINavigationController *)nav didShowViewController:(UIViewController *)page animated:(BOOL)animated {
    if (page == self.root) {
        [self search];
        return;
    }
    NSString *expected = self.destination == 0 ? @"Audio effects" : @"All flags";
    if (![page.title isEqualToString:expected]) HARNESS_FAIL(@"expected %@, opened %@", expected, page.title);
    HARNESS_CHECK(![page isKindOfClass:SGModPage.class]);
    HARNESS_CHECK(!SGSettingsSearchField(self.root).active);
    if (++self.destination == 2) {
        SGSearchForgetRecents();
        NSLog(@"[harness] search destinations PASS");
        exit(0);
    }
    [nav popToViewController:self.root animated:YES];
}
@end

static void lockScreenSizeChoiceChecks(void) {
    SGModRow *size = nil;
    for (SGModRow *row in SGLockScreenMotionRows()) {
        if ([row.title isEqual:SGL(@"settings.lockscreen.lyrics_size.title", @"Lock Screen lyrics size")]) size = row;
    }
    HARNESS_CHECK(size.value && size.page);
    UITableViewController *page = (id)size.page();
    UITableView *table = page.tableView;
    HARNESS_CHECK([page tableView:table numberOfRowsInSection:0] == 3);
    for (NSNumber *stored in @[@(-1), @3, @0, @1, @2]) {
        SGSetInt(SGKeyLockScreenLyricsSize, stored.integerValue);
        NSInteger expected = stored.integerValue < 0 || stored.integerValue >= 3 ? 1 : stored.integerValue;
        for (NSInteger index = 0; index < 3; index++) {
            NSIndexPath *path = [NSIndexPath indexPathForRow:index inSection:0];
            UITableViewCell *cell = [page tableView:table cellForRowAtIndexPath:path];
            HARNESS_CHECK((cell.accessoryView != nil) == (index == expected));
            if (index == expected) HARNESS_CHECK([size.value() isEqual:((UIListContentConfiguration *)cell.contentConfiguration).text]);
        }
        HARNESS_CHECK(SGInt(SGKeyLockScreenLyricsSize, 1) == stored.integerValue);
    }
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyLockScreenLyricsSize];
    SGPrefsChanged();
    NSLog(@"[harness] lock screen text size choice PASS");
}

static void refactorChecks(void) {
    if (@available(iOS 26.0, *)) lockScreenSizeChoiceChecks();
    UITableViewController *gestures = (id)SGGesturesSettingsPage();
    UITableView *gestureTable = gestures.tableView;
    NSIndexPath *split = [NSIndexPath indexPathForRow:1 inSection:0];
    NSIndexPath *hold = [NSIndexPath indexPathForRow:0 inSection:1];
    for (NSNumber *enabled in @[@NO, @YES]) {
        SGSetEnabled(SGKeyGestures, enabled.boolValue);
        SGSetInt(SGKeyGestureSplit, 1);
        UITableViewCell *choice = [gestures tableView:gestureTable cellForRowAtIndexPath:split];
        UIButton *menu = (id)SGEndWithoutInfo(choice.accessoryView);
        HARNESS_CHECK([menu isKindOfClass:UIButton.class] && menu.showsMenuAsPrimaryAction);
        HARNESS_CHECK(choice.userInteractionEnabled && menu.enabled == enabled.boolValue && menu.userInteractionEnabled == enabled.boolValue);
        UITableViewCell *edge = [gestures tableView:gestureTable cellForRowAtIndexPath:hold];
        UISwitch *toggle = (id)edge.accessoryView;
        HARNESS_CHECK([((UIListContentConfiguration *)edge.contentConfiguration).text isEqual:SGL(@"settings.gestures.hold.edge", @"Hold edge to change speed")]);
        HARNESS_CHECK(edge.userInteractionEnabled && [toggle isKindOfClass:UISwitch.class] && toggle.enabled && toggle.userInteractionEnabled);
        if (enabled.boolValue) {
            UIAction *twoColumns = (id)menu.menu.children.firstObject;
            HARNESS_CHECK([twoColumns.title isEqual:SGL(@"settings.gestures.split.two_columns", @"Two columns")]);
            [twoColumns performWithSender:menu target:nil];
        } else {
            [gestures tableView:gestureTable didSelectRowAtIndexPath:split];
        }
        HARNESS_CHECK(SGGestureSplit() == (enabled.boolValue ? 0 : 1));
    }
    // The Mod page keeps its action's symbol when row decoration is shared with Settings.
    SGModPage *about = (SGModPage *)SGAboutPage();
    SGModRow *reset = nil, *storageLink = nil;
    NSArray<SGModRow *> *links = nil;
    for (SGModSection *section in about.sections) {
        if ([section.rows.firstObject.title isEqual:@"GitHub"]) links = section.rows;
        for (SGModRow *row in section.rows) {
            if ([row.title isEqualToString:SGL(@"settings.mod.reset.title", @"Reset all settings")]) reset = row;
            if ([row.searchIdentifier isEqualToString:@"page.mod.storage"]) storageLink = row;
        }
    }
    HARNESS_CHECK([reset.symbol isEqualToString:@"trash"]);

    extern NSURL *SGHarnessStorageURI;
    HARNESS_CHECK(storageLink.page);
    SGModPage *hub = (id)storageLink.page();
    SGModRow *covers = nil;
    for (SGModRow *row in hub.sections.lastObject.rows)
        if ([row.title isEqual:SGL(@"settings.mod.storage.covers", @"Custom album covers")]) covers = row;
    HARNESS_CHECK(covers.value && covers.action);
    NSString *expectedSize = [NSString stringWithFormat:SGL(@"settings.mod.storage.covers.usage", @"Albums: %lu · %@"), 2UL,
        [NSByteCountFormatter stringFromByteCount:4000 countStyle:NSByteCountFormatterCountStyleFile]];
    HARNESS_CHECK([covers.value() isEqual:expectedSize]);
    NSUInteger storage = [hub.sections indexOfObjectPassingTest:^BOOL(SGModSection *section, NSUInteger idx, BOOL *stop) {
        return [section.rows.firstObject.key isEqualToString:SGKeyShowCacheLimit];
    }];
    HARNESS_CHECK(storage != NSNotFound);
    SGModSection *group = hub.sections[storage];
    HARNESS_CHECK(group.rows.count == 2 && group.rows.firstObject.defaultOn && group.footer.length);
    UITableView *table = hub.tableView;
    table.frame = CGRectMake(0, 0, 375, 667);
    NSIndexPath *firstRow = [NSIndexPath indexPathForRow:0 inSection:storage];
    NSIndexPath *action = [NSIndexPath indexPathForRow:1 inSection:storage];
    [table reloadData];
    [table scrollToRowAtIndexPath:firstRow atScrollPosition:UITableViewScrollPositionTop animated:NO];
    [table layoutIfNeeded];
    UITableViewCell *toggleCell = [table cellForRowAtIndexPath:firstRow], *actionCell = [table cellForRowAtIndexPath:action];
    HARNESS_CHECK(toggleCell && actionCell && CGRectGetMaxY(toggleCell.frame) <= CGRectGetMinY(actionCell.frame));
    HARNESS_CHECK(CGRectGetMaxY(actionCell.frame) <= CGRectGetMinY([table rectForFooterInSection:storage]));
    [table.delegate tableView:table didSelectRowAtIndexPath:action];
    HARNESS_CHECK([SGHarnessStorageURI.absoluteString isEqualToString:@"spotify:config:storage"]);

    // A navigation controller reached through the source's parents includes itself in the search.
    UIViewController *home = [UIViewController new];
    UINavigationController *root = [[UINavigationController alloc] initWithRootViewController:home];
    SGOpenModSettings(home.view);
    HARNESS_CHECK([root.topViewController.title isEqualToString:@"Retrine"]);
    SGModPage *page = (SGModPage *)root.topViewController;
    page.view.traitOverrides.displayScale = 2;
    SGRootHeader *header = (id)SGFirstView(page.tableView.tableHeaderView, ^BOOL(UIView *v) {
        return [v isKindOfClass:SGRootHeader.class];
    });
    HARNESS_CHECK([header.accessibilityLabel hasPrefix:@"Retrine. "]);
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    id originalDJ = [defaults objectForKey:SGKeyVitrineDJ], originalMix = [defaults objectForKey:SGKeyAutoMix];
    SGSetEnabled(SGKeyVitrineDJ, YES);
    SGSetEnabled(SGKeyAutoMix, YES);
    [header refresh];
    HARNESS_CHECK([header.accessibilityLabel hasSuffix:SGL(@"settings.root.status.both_on", @"The DJ and AutoMix are on.")]);
    [defaults setObject:originalDJ forKey:SGKeyVitrineDJ];
    [defaults setObject:originalMix forKey:SGKeyAutoMix];
    SGPrefsChanged();
    SGModRow *layout = nil;
    for (SGModSection *section in page.sections) for (SGModRow *row in section.rows)
        if ([row.searchIdentifier isEqual:SGRKeyHomeLayout]) layout = row;
    HARNESS_CHECK(layout && layout.visible() == SGRedesignedUIStored() && [layout.page() isKindOfClass:SGLayoutChoiceController.class]);

    // A deeper stack in the first child's subtree wins over a shallower later sibling.
    UIViewController *container = [UIViewController new], *wrapper = [UIViewController new];
    UINavigationController *first = [[UINavigationController alloc] initWithRootViewController:[UIViewController new]];
    UINavigationController *later = [[UINavigationController alloc] initWithRootViewController:[UIViewController new]];
    [container addChildViewController:wrapper];
    [wrapper didMoveToParentViewController:container];
    [wrapper addChildViewController:first];
    [first didMoveToParentViewController:wrapper];
    [container addChildViewController:later];
    [later didMoveToParentViewController:container];
    SGOpenModSettings(container.view);
    HARNESS_CHECK([first.topViewController.title isEqualToString:@"Retrine"]);
    HARNESS_CHECK(links.count == 5);
    HARNESS_CHECK([links[1].title isEqual:@"Discord"]);
    HARNESS_CHECK([links[2].title isEqual:@"Telegram"]);
    HARNESS_CHECK([links[3].title isEqual:SGL(@"settings.mod.licenses.title", @"Licenses")]);
    HARNESS_CHECK([links.lastObject.title isEqual:SGL(@"settings.mod.tour.title", @"Welcome tour")]);

    NSMutableArray<NSString *> *opened = [NSMutableArray array];
    Method openURL = class_getInstanceMethod(UIApplication.class, @selector(openURL:options:completionHandler:));
    IMP original = method_setImplementation(openURL, imp_implementationWithBlock(
        ^(UIApplication *app, NSURL *url, NSDictionary *options, void (^completion)(BOOL)) {
            [opened addObject:url.absoluteString];
        }));
    for (SGModRow *row in @[links[1], links[2]]) {
        HARNESS_CHECK(row.symbol.length && [UIImage systemImageNamed:row.symbol]);
        HARNESS_CHECK(row.action);
        row.action();
    }
    // SGOpenURL enqueues both opens on the main queue.
    dispatch_async(dispatch_get_main_queue(), ^{
        imp_removeBlock(method_setImplementation(openURL, original));
        HARNESS_CHECK(([opened isEqual:@[@"https://discord.gg/mWHvvFhBrz", @"https://t.me/RetrineChat"]]));
        NSLog(@"[harness] refactor checks PASS");
        exit(0);
    });
}

static void findViews(UIView *root, Class kind, NSMutableArray *found) {
    if ([root isKindOfClass:kind]) [found addObject:root];
    for (UIView *sub in root.subviews) findViews(sub, kind, found);
}

// With `rows` on the launch line, Spotify's settings list controller and the side drawer's list by their own
// names, made before ModSettings.x's %ctor hooks them (constructor priorities hold within this binary).
static const char *const kDrawerClass = "_TtC23SideDrawer_ListPageImplP33_EC26843CE7F7B34D401C435D0D00839328SideDrawerListCollectionView";
static const char *const kSettingsClass = "_TtC21Settings_PlatformImpl26SettingsListViewController";

__attribute__((constructor(101))) static void harnessClasses(void) {
    if (![NSProcessInfo.processInfo.arguments containsObject:@"rows"]) return;
    objc_registerClassPair(objc_allocateClassPair(UICollectionView.class, kDrawerClass, 0));
    objc_registerClassPair(objc_allocateClassPair(UIViewController.class, kSettingsClass, 0));
}

// The `gated` page: a switch, ten rows of filler, then a headed and noted section whose twelve rows show only
// while the switch is on, and a row that comes by itself once `later` is played.
static BOOL sg_later;
static NSString *const kGate = @"spotifyglass.harness.gate";

static UIViewController *gatedPage(void) {
    SGSetEnabled(kGate, NO);
    NSMutableArray<SGModRow *> *filler = [NSMutableArray array], *gated = [NSMutableArray array];
    for (int i = 0; i < 10; i++) [filler addObject:SGStatRow([NSString stringWithFormat:@"Filler %d", i + 1], ^NSString *{ return @"-"; })];
    for (int i = 0; i < 12; i++) {
        SGModRow *row = SGStatRow([NSString stringWithFormat:@"Gated %d", i + 1], ^NSString *{ return @"on"; });
        row.visible = ^BOOL { return SGFlag(kGate, NO); };
        [gated addObject:row];
    }
    SGModRow *later = SGStatRow(@"Came by itself", ^NSString *{ return @"later"; });
    later.visible = ^BOOL { return sg_later; };
    return [[SGModPage alloc] initWithTitle:@"Gated" intro:nil sections:@[
        SGSection(@"Gate", [@[SGOptionRow(@"Show the gated rows", nil, kGate)] arrayByAddingObjectsFromArray:filler]),
        SGNotedSection(@"Gated", gated, @"A note under the gated rows, which goes with them."),
        SGSection(@"Later", @[later]),
    ] footer:nil];
}

// The `alerts` page, for the alerts SGModPage itself brings up: a switch with an ⓘ (`info`) and a switch whose
// warning comes up as it is turned on (`toggle=0.1`); `lock` asks the page why a locked row will not move.
@interface SGModPage (HarnessAlerts)
- (void)explainLock;
@end

static UIViewController *alertsPage(void) {
    SGModRow *info = SGOptionRow(@"With an info button", nil, @"spotifyglass.harness.alerts.info");
    info.info = @"What the row does, read out under its title.";
    SGModRow *warned = SGOptionRow(@"Unstable", nil, @"spotifyglass.harness.alerts.warned");
    warned.warning = @"This one can misbehave.";
    SGSetEnabled(warned.key, NO);
    return [[SGModPage alloc] initWithTitle:@"Alerts" intro:nil sections:@[SGSection(nil, @[info, warned])] footer:nil];
}

static NSString *styleName(UIUserInterfaceStyle style) {
    return style == UIUserInterfaceStyleDark ? @"dark" : style == UIUserInterfaceStyleLight ? @"light" : @"unspecified";
}

@interface SGInformationPresenter : UIViewController
@property (nonatomic, strong) UIAlertController *information;
@property (nonatomic) BOOL animated;
@property (nonatomic, copy) void (^completion)(void);
@end
@implementation SGInformationPresenter
- (void)presentViewController:(UIViewController *)controller animated:(BOOL)animated completion:(void (^)(void))completion {
    self.information = (UIAlertController *)controller;
    self.animated = animated;
    self.completion = completion;
}
@end

static void rowChecks(void) {
    NSString *key = [@"spotifyglass.harness." stringByAppendingString:NSUUID.UUID.UUIDString];
    SGModRow *hidden = SGHiddenAtFirstRow(@"Art", nil, key);
    SGModRow *pick = SGPickRow(@"Size", nil, [key stringByAppendingString:@".size"], @[@"Small", @"Large"], 1);
    pick.choiceNotes = @[@"Compact", @"Full"];
    pick.dimsWithout = key;
    SGModRow *erase = SGEraseRow(@"Remove", nil, ^{ HARNESS_FAIL(@"Unavailable row ran"); });
    erase.lacks = ^BOOL { return YES; };
    SGModRow *font = SGPictureRow(@"Font", @[@"Default", @"Imported"], ^NSInteger { return 1; }, ^(NSInteger index) {},
        ^UIImage *(NSInteger index, CGSize size) { return [UIImage systemImageNamed:@"textformat"]; });
    font.preview = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 250, 64)];
    font.value = ^NSString *{ return @"Imported"; };
    font.canDelete = ^BOOL(NSInteger index) { return index == 1; };
    __block NSInteger deleted = NSNotFound;
    font.deleteChoice = ^(NSInteger index) { deleted = index; };
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Rows" intro:nil
        sections:@[SGSection(nil, @[hidden, pick, erase, font])] footer:nil];
    UITableView *table = page.tableView;
    table.frame = CGRectMake(0, 0, 390, 844);
    [table reloadData];
    [table layoutIfNeeded];
    UITableViewCell *(^cell)(NSInteger) = ^UITableViewCell *(NSInteger row) {
        return [table cellForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:0]];
    };
    UISwitch *toggle = (UISwitch *)cell(0).accessoryView;
    HARNESS_CHECK([toggle isKindOfClass:UISwitch.class] && !toggle.on);
    UIButton *menu = (UIButton *)cell(1).accessoryView;
    HARNESS_CHECK(menu.enabled && menu.userInteractionEnabled && cell(1).contentView.alpha < 1);
    UIAction *selected = (UIAction *)menu.menu.children.lastObject;
    HARNESS_CHECK(selected.state == UIMenuElementStateOn && [selected.title isEqual:@"Large"] && [selected.subtitle isEqual:@"Full"]);
    [table.delegate tableView:table didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:2 inSection:0]];
    HARNESS_CHECK([font.preview isDescendantOfView:cell(3)] && CGRectGetHeight(font.preview.frame) == 64);
    NSMutableArray<UIControl *> *cards = [NSMutableArray array];
    findViews(cell(3), UIControl.class, cards);
    for (UIControl *card in cards) {
        UIAccessibilityCustomAction *remove = card.accessibilityCustomActions.firstObject;
        if (!remove) continue;
        HARNESS_CHECK(card.contextMenuInteractionEnabled && remove.actionHandler(remove));
    }
    HARNESS_CHECK(deleted == 1);
}

static void pageStyleChecks(void) {
    UIColor *dynamic = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traits) {
        return traits.userInterfaceStyle == UIUserInterfaceStyleDark ? UIColor.redColor : UIColor.blueColor;
    }];
    UIImage *tile = SGTileImageTinted(@"star", dynamic);
    HARNESS_CHECK(tile && tile == SGTileImageTinted(@"star", UIColor.redColor));
    HARNESS_CHECK(tile != SGTileImageTinted(@"heart", dynamic));
    HARNESS_CHECK(tile != SGTileImageTinted(@"star", UIColor.blueColor));
    HARNESS_CHECK(tile.renderingMode == UIImageRenderingModeAlwaysOriginal && CGSizeEqualToSize(tile.size, CGSizeMake(29, 29)));
    HARNESS_CHECK(!SGTileImageTinted(nil, dynamic) && !SGTileImageTinted(@"star", nil));
    SGInformationPresenter *presenter = [SGInformationPresenter new];
    SGPresentInformation(presenter, @"Information", @"Details");
    UIAlertController *alert = presenter.information;
    HARNESS_CHECK(alert.preferredStyle == UIAlertControllerStyleAlert &&
        [alert.title isEqual:@"Information"] && [alert.message isEqual:@"Details"] &&
        alert.actions.count == 1 && [alert.actions.firstObject.title isEqual:@"확인"] &&
        alert.actions.firstObject.style == UIAlertActionStyleCancel && presenter.animated && !presenter.completion);

    HARNESS_CHECK(UIContentSizeCategoryCompareToCategory(UIApplication.sharedApplication.preferredContentSizeCategory,
        UIContentSizeCategoryExtraSmall) == NSOrderedDescending);
    UIFont *capped = SGCategoryCappedFont(UIFontTextStyleBody, UIFontWeightBold, UIContentSizeCategoryExtraSmall);
    UITraitCollection *small = [UITraitCollection traitCollectionWithPreferredContentSizeCategory:UIContentSizeCategoryExtraSmall];
    HARNESS_CHECK(capped.pointSize == [UIFont preferredFontForTextStyle:UIFontTextStyleBody compatibleWithTraitCollection:small].pointSize &&
        (capped.fontDescriptor.symbolicTraits & UIFontDescriptorTraitBold));
    HARNESS_CHECK(SGCategoryCappedFont(UIFontTextStyleBody, UIFontWeightRegular, nil).pointSize ==
        [UIFont preferredFontForTextStyle:UIFontTextStyleBody].pointSize);

    UITableView *table = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, 320, 480)];
    table.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    table.contentSize = CGSizeMake(320, 1000);
    table.contentInset = UIEdgeInsetsMake(20, 3, 40, 5);
    table.contentOffset = CGPointMake(0, -20);
    UIView *header = [UIView new];
    [table addSubview:header];
    [table addSubview:[UIView new]];
    SGPositionPinnedPreview(table, header, 80);
    HARNESS_CHECK(table.contentOffset.y == -80 &&
        UIEdgeInsetsEqualToEdgeInsets(table.contentInset, UIEdgeInsetsMake(80, 3, 40, 5)) &&
        UIEdgeInsetsEqualToEdgeInsets(table.verticalScrollIndicatorInsets, table.contentInset) &&
        CGRectEqualToRect(header.frame, CGRectMake(0, -80, 320, 80)) && table.subviews.lastObject == header);
    table.contentOffset = CGPointMake(0, 200);
    SGPositionPinnedPreview(table, header, 100);
    HARNESS_CHECK(table.contentOffset.y == 200 && CGRectEqualToRect(header.frame, CGRectMake(0, 200, 320, 100)));
    NSLog(@"[harness] page style checks PASS");
}

static UIView *numberCard(void) {
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 350, 150)];
    card.backgroundColor = SGCardBackground();
    card.layer.cornerRadius = 26;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    for (int i = 0; i < 2; i++) {
        UILabel *part = [[UILabel alloc] initWithFrame:CGRectMake(24, 28 + 52 * i, 200, 36)];
        part.text = i ? @"Second part" : @"First part";
        part.textColor = UIColor.whiteColor;
        part.font = [UIFont systemFontOfSize:22 weight:UIFontWeightBold];
        [part sizeToFit];
        [card addSubview:part];
    }
    return card;
}

// One of every kind of row under a pinned preview, on keys of the harness's own.
@interface SamplerPage : SGModPage
@property (nonatomic, strong) UIView *card;
@end

@implementation SamplerPage
- (void)viewDidLoad {
    [super viewDidLoad];
    self.card = numberCard();
    [self leadWithPreview:self.card below:nil];
}
- (CGFloat)layOutHeaderForWidth:(CGFloat)width {
    UIEdgeInsets margins = self.tableView.layoutMargins;
    self.card.frame = CGRectMake(margins.left, 8, width - margins.left - margins.right, 150);
    return CGRectGetMaxY(self.card.frame);
}
@end

static NSString *const kSample = @"spotifyglass.harness.sample.";
static NSString *sample(NSString *name) { return [kSample stringByAppendingString:name]; }

static UIImage *sampleDrawing(NSInteger index, CGSize size) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 2;
    return [[[UIGraphicsImageRenderer alloc] initWithSize:size format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [@[UIColor.systemIndigoColor, UIColor.systemTealColor, UIColor.systemOrangeColor][(NSUInteger)index % 3] setFill];
        [context fillRect:(CGRect){CGPointZero, size}];
        [[UIColor colorWithWhite:1 alpha:0.8] setFill];
        for (int i = 0; i < 4; i++) UIRectFill(CGRectMake(10, 14 + 18 * i, size.width - 20 - 12 * ((i + index) % 3), 7));
    }];
}

static UIViewController *samplerPage(void) {
    __block double percent = 120, level = 0;
    __block NSInteger look = 0;
    SGModRow *size = SGSliderRow(@"Size", nil, 50, 200, 5, ^double { return percent; }, ^(double v) { percent = v; },
                                 ^NSString *(double v) { return [NSString stringWithFormat:@"%.0f%%", v]; });
    SGModRow *bass = SGSliderRow(@"Bass", @"Raises or lowers the low end", -12, 12, 0.5, ^double { return level; }, ^(double v) { level = v; },
                                 ^NSString *(double v) { return [NSString stringWithFormat:@"%+.1f dB", v]; });
    size.neutral = @100;
    bass.neutral = @0;
    __block __weak SamplerPage *made;
    SGModRow *gate = SGOptionRow(@"Second part", @"What the rows under it need", sample(@"gate"));
    SGModRow *waiting = SGOptionRow(@"Follow the cover", nil, sample(@"follow"));
    waiting.waitsOn = gate.key;
    gate.changed = ^(BOOL on) { [made ringInPreview:^UIView *{ return made.card.subviews.lastObject; }]; };
    SGModRow *waitingSlider = SGSliderRow(@"Strength", nil, 0, 100, 5, ^double { return 40; }, ^(double v) {},
                                          ^NSString *(double v) { return [NSString stringWithFormat:@"%.0f%%", v]; });
    waitingSlider.waitsOn = gate.key;
    SGModRow *pictures = SGPictureRow(@"Look", @[@"Quiet", @"Even", @"Loud"], ^NSInteger { return look; }, ^(NSInteger i) { look = i; },
                                      ^UIImage *(NSInteger i, CGSize box) { return sampleDrawing(i, box); });
    SGModRow *info = SGOptionRow(@"With pictures", @"Its button shows both looks", sample(@"info"));
    info.looks = ^UIImage *(BOOL on, CGSize box) { return sampleDrawing(on, box); };
    SGModRow *restart = SGNeedsRestart(SGOptionRow(@"Needs a restart", nil, sample(@"restart")));
    SGModRow *page = SGPageRow(@"A new page", ^UIViewController *{ return gatedPage(); });
    SGWithNew(page, sample(@"new"));
    page.value = ^NSString *{ return @"Off"; };
    SamplerPage *sampler = [[SamplerPage alloc] initWithTitle:@"Sampler" intro:nil sections:@[
        SGSection(@"Sliders", @[size, bass]),
        SGNotedSection(@"Waiting", @[gate, waiting, waitingSlider], @"The rows under the switch wait for it."),
        SGSection(@"Choices", @[pictures, info,
            SGMenuRow(@"Menu", @[@"Spotify", @"Artwork"], ^NSString *{ return @"Spotify"; }, ^(NSInteger i) {}),
            SGPickRow(@"List", nil, sample(@"list"), @[@"Small", @"Medium", @"Large"], 1), page]),
        SGSection(@"Restart", @[restart, SGActionRow(@"Reset", nil, ^{})]),
    ] footer:nil];
    made = sampler;
    return sampler;
}

// Stand-ins for Spotify's tab bar and now playing bar, under the names the pages look for.
static UIView *sg_card;

// The player into the minimized tab bar's row or back, as the redesign's Apple Music style takes it.
static void movePlayer(BOOL minimized) {
    [UIView animateWithDuration:0.4 animations:^{
        sg_card.transform = minimized ? CGAffineTransformMakeTranslation(0, 67) : CGAffineTransformIdentity;
        SGPlayerBarMoved();
    }];
}

static void addBars(UIWindow *window) {
    CGFloat width = window.bounds.size.width, height = window.bounds.size.height;
    CGRect frames[] = {CGRectMake(0, height - 83, width, 83), CGRectMake(0, height - 83 - 64, width, 64)};
    const char *names[] = {"_TtC23NavigationUI_TabBarImpl10TabBarView", "_TtC22NowPlaying_BarPageImplP33_CCC0D2EEA6D4725EECD8965E8C38C86D20TouchPassthroughView"};
    for (int i = 0; i < 2; i++) {
        Class class = objc_allocateClassPair(UIView.class, names[i], 0);
        objc_registerClassPair(class);
        UIView *bar = [[class alloc] initWithFrame:frames[i]];
        // The player is a card inside a view that stays in place while the card moves, as Spotify's is.
        UIView *shown = i ? [[UIView alloc] initWithFrame:CGRectMake(21, 0, width - 42, 56)] : bar;
        shown.backgroundColor = [UIColor colorWithWhite:0.16 alpha:0.96];
        shown.layer.cornerRadius = i ? 24 : 0;
        if (i) [bar addSubview:sg_card = shown];
        [window addSubview:bar];
    }
}

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) UINavigationController *nav;
@end

@implementation AppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    if ([NSProcessInfo.processInfo.arguments containsObject:@"background-check"]) {
        extern void SGCheckSettingsBackground(void);
        SGCheckSettingsBackground();
        exit(0);
    }
    if ([NSProcessInfo.processInfo.arguments containsObject:@"page-style-check"]) {
        pageStyleChecks();
        exit(0);
    }
    if ([NSProcessInfo.processInfo.arguments containsObject:@"font-check"]) {
        UIFont *base = [UIFont systemFontOfSize:23.5 weight:UIFontWeightSemibold];
        UIFont *font = SGMonospacedDigitsFont(base);
        NSArray *features = [font.fontDescriptor objectForKey:UIFontDescriptorFeatureSettingsAttribute];
        HARNESS_CHECK(([features containsObject:@{
            UIFontFeatureTypeIdentifierKey: @(kNumberSpacingType),
            UIFontFeatureSelectorIdentifierKey: @(kMonospacedNumbersSelector)
        }]));
        HARNESS_CHECK(font.pointSize == 23.5);
        HARNESS_CHECK(SGMonospacedDigitsFont(nil) == nil);
        NSLog(@"[harness] tabular font checks PASS");
        exit(0);
    }
    if ([NSProcessInfo.processInfo.arguments containsObject:@"refactor-check"]) {
        refactorChecks();
        return YES;
    }
    if ([NSProcessInfo.processInfo.arguments containsObject:@"search-controller"]) {
        NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
        NSDictionary *saved = [store dictionaryForKey:SGKeySeenNew];
        [store removeObjectForKey:SGKeySeenNew];
        SGModPage *page = searchHarnessPage();
        page.searchable = YES;
        self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
        self.window.traitOverrides.displayScale = 2;
        self.nav = [[UINavigationController alloc] initWithRootViewController:page];
        self.window.rootViewController = self.nav;
        HarnessWhen(@"search root appeared", ^BOOL { return page.viewIfLoaded.window && !self.nav.transitionCoordinator; }, ^{
            NSUInteger failures = searchControllerChecks(self.nav);
            [store setObject:saved forKey:SGKeySeenNew];
            NSLog(@"[harness] search controller %@", failures ? @"failed" : @"passed");
            exit(failures ? 1 : 0);
        });
        return YES;
    }
    if ([NSProcessInfo.processInfo.arguments containsObject:@"search-places"]) {
        [NSTimer scheduledTimerWithTimeInterval:0 repeats:NO block:^(NSTimer *timer) {
            NSUInteger failures = searchPlacesChecks();
            NSLog(@"[harness] search places %@", failures ? @"failed" : @"passed");
            exit(failures ? 1 : 0);
        }];
        return YES;
    }
    NSLog(@"[harness] page protocol %@", NSStringFromProtocol(@protocol(SPTPageController)));
    NSArray<NSString *> *args = NSProcessInfo.processInfo.arguments;
    if (![args containsObject:@"keep"]) {
        SGSetEnabled(SGKeyRedesign, NO);
        SGSetEnabled(SGKeyRedesignUntested, NO);
    }
    for (NSString *key in NSUserDefaults.standardUserDefaults.dictionaryRepresentation) {
        if ([key hasPrefix:kSample]) [NSUserDefaults.standardUserDefaults removeObjectForKey:key];
    }
    NSMutableArray<NSString *> *actions = [NSMutableArray array];
    BOOL bars = NO, rtl = NO;
    for (NSString *arg in [args subarrayWithRange:NSMakeRange(1, args.count - 1)]) {
        if ([arg isEqualToString:@"redesign"]) SGSetEnabled(SGKeyRedesign, YES);
#if SG_PIXIE_HARNESS
        else if ([arg isEqualToString:@"pixie"]) SGLoadPixie();
#endif
        else if ([arg isEqualToString:@"bars"]) bars = YES;
        else if ([arg isEqualToString:@"rtl"]) rtl = YES;
        else if ([arg isEqualToString:@"warning"]) SGHarnessWarning = YES;
        else if (![arg isEqualToString:@"keep"] && ![arg isEqualToString:@"system"]) [actions addObject:arg];
    }

    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.traitOverrides.displayScale = 2;
    if (rtl) self.window.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
    UIViewController *home = [UIViewController new];
    home.view.backgroundColor = UIColor.blackColor;
    self.nav = [[UINavigationController alloc] initWithRootViewController:home];
    // `system`: the window takes the system's appearance and only the navigation stack is dark, as in Spotify, whose
    // Info.plist sets no style (light-check.sh drops the harness's).
    if ([args containsObject:@"system"]) self.nav.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    else self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.window.rootViewController = self.nav;
    [self.window makeKeyAndVisible];
    if (bars) {
        addBars(self.window);
        SGPlayerBarDrop = ^CGFloat { return sg_card.transform.ty; };
        SGPlayerBarRow = ^CGRect(UIView *host) { return [sg_card convertRect:sg_card.bounds toView:host]; };
    }
    if ([args containsObject:@"information-check"]) {
        extern void SGCheckInformationAlerts(void);
        dispatch_async(dispatch_get_main_queue(), ^{ SGCheckInformationAlerts(); });
        return YES;
    }
    dispatch_async(dispatch_get_main_queue(), ^{ SGOpenModSettings(home.view); });

    [self play:actions index:0];
    return YES;
}

- (void)play:(NSArray<NSString *> *)actions index:(NSUInteger)i {
    if (i == actions.count) return;
    HarnessWhen(actions[i], ^BOOL {
        UIViewController *page = self.nav.topViewController;
        if (![page isKindOfClass:UITableViewController.class] || !page.view.window || self.nav.transitionCoordinator) return NO;
        if ([actions[i] isEqual:@"look"]) return self.nav.presentedViewController.view.window && !self.nav.presentedViewController.transitionCoordinator;
        return !self.table.hasUncommittedUpdates;
    }, ^{
        [self run:actions[i]];
        [self play:actions index:i + 1];
    });
}

- (UITableView *)table {
    return ((UITableViewController *)self.nav.topViewController).tableView;
}

- (NSIndexPath *)pathFrom:(NSString *)text {
    NSArray<NSString *> *at = [text componentsSeparatedByString:@"."];
    return [NSIndexPath indexPathForRow:at[1].integerValue inSection:at[0].integerValue];
}

- (void)logField:(NSString *)when {
    NSMutableArray<UITextField *> *fields = [NSMutableArray array];
    findViews(self.window, UITextField.class, fields);
    UIView *field = fields.firstObject;
    while (field && ![NSStringFromClass(field.class) isEqualToString:@"SGModSearchBar"]) field = field.superview;
    CALayer *card = sg_card.layer.presentationLayer;
    NSLog(@"[harness] field at %@: %@ (going to %@), card drop %.1f, list inset %.0f", when, NSStringFromCGRect([field.layer.presentationLayer frame]),
          NSStringFromCGRect(field.frame), card.affineTransform.ty, self.table.contentInset.bottom);
}

- (void)run:(NSString *)action {
    if ([action isEqualToString:@"scroll-return"]) {
        extern void SGCheckScrollReturn(UINavigationController *, UIView *);
        SGCheckScrollReturn(self.nav, sg_card.superview);
        return;
    }
    if ([action isEqualToString:@"search-destinations"]) {
        SGSearchDestinationCheck *check = [SGSearchDestinationCheck new];
        check.nav = self.nav;
        [check start];
        return;
    }
    if ([action isEqualToString:@"search-pull"]) {
        extern void SGCheckSearchPull(UINavigationController *);
        SGCheckSearchPull(self.nav);
        return;
    }
#if SG_PIXIE_HARNESS
    if ([action isEqualToString:@"pixie-check"]) {
        SGCheckPixie(self.nav);
        return;
    }
#endif
    if ([action isEqualToString:@"prompt-check"]) {
        extern void SGCheckTranslationPromptUI(UINavigationController *);
        SGCheckTranslationPromptUI(self.nav);
        return;
    }
    NSArray<NSString *> *parts = [action componentsSeparatedByString:@"="];
    NSString *verb = parts.firstObject, *value = parts.count > 1 ? parts[1] : @"";
    UITableView *table = self.table;
    if ([verb isEqualToString:@"toggle"]) {
        NSMutableArray<UIControl *> *controls = [NSMutableArray array];
        findViews([table cellForRowAtIndexPath:[self pathFrom:value]].accessoryView, UIControl.class, controls);
        UIControl *toggle = nil;
        for (UIControl *control in controls) if ([control respondsToSelector:@selector(setOn:animated:)]) toggle = control;
        if (!toggle) HARNESS_FAIL(@"no switch at %@", value);
        [(id)toggle setOn:![(id)toggle isOn] animated:YES];
        [toggle sendActionsForControlEvents:UIControlEventValueChanged];
    } else if ([verb isEqualToString:@"cancel"]) {
        UIAlertController *alert = (UIAlertController *)self.nav.presentedViewController;
        if (![alert isKindOfClass:UIAlertController.class]) return;
        NSLog(@"[harness] alert \"%@\": %@", alert.title, alert.message);
        [alert dismissViewControllerAnimated:YES completion:nil];
    } else if ([verb isEqualToString:@"bottom"]) {
        [table setContentOffset:CGPointMake(0, MAX(-table.adjustedContentInset.top, table.contentSize.height - table.bounds.size.height + table.adjustedContentInset.bottom)) animated:NO];
    } else if ([verb isEqualToString:@"sampler"]) {
        [self.nav pushViewController:samplerPage() animated:NO];
    } else if ([verb isEqualToString:@"scroll"]) {
        [table setContentOffset:CGPointMake(0, value.doubleValue - table.adjustedContentInset.top) animated:NO];
    } else if ([verb isEqualToString:@"search"]) {
        [table.accessibilityCustomActions.firstObject actionHandler](table.accessibilityCustomActions.firstObject);
    } else if ([verb isEqualToString:@"type"]) {
        NSMutableArray<UITextField *> *fields = [NSMutableArray array];
        findViews(self.window, UITextField.class, fields);
        [fields.firstObject insertText:value];
    } else if ([verb isEqualToString:@"minimize"] || [verb isEqualToString:@"expand"]) {
        movePlayer([verb isEqualToString:@"minimize"]);
        [self logField:@"moving"];
    } else if ([verb isEqualToString:@"field"]) {
        [self logField:@"now"];
    } else if ([verb isEqualToString:@"back"]) {
        [self.nav popViewControllerAnimated:YES];
    } else if ([verb isEqualToString:@"close"]) {
        NSMutableArray<UIButton *> *buttons = [NSMutableArray array];
        findViews(self.window, UIButton.class, buttons);
        for (UIButton *button in buttons) if ([button.accessibilityIdentifier isEqualToString:@"retrine.settings.search.close"]) [button sendActionsForControlEvents:UIControlEventTouchUpInside];
    } else if ([verb isEqualToString:@"gated"]) {
        [self.nav pushViewController:gatedPage() animated:NO];
    } else if ([verb isEqualToString:@"row-checks"]) {
        rowChecks();
    } else if ([verb isEqualToString:@"alerts"]) {
        [self.nav pushViewController:alertsPage() animated:NO];
    } else if ([verb isEqualToString:@"info"]) {
        // The ⓘ beside the first row's switch, tapped.
        NSMutableArray<UIButton *> *buttons = [NSMutableArray array];
        findViews([table cellForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]].accessoryView, UIButton.class, buttons);
        [buttons.firstObject sendActionsForControlEvents:UIControlEventTouchUpInside];
    } else if ([verb isEqualToString:@"lock"]) {
        [(SGModPage *)self.nav.topViewController explainLock];
    } else if ([verb isEqualToString:@"information"]) {
        SGPresentInformation(self.nav.topViewController, @"Information", @"An alert the mod presents through SGPresentDark.");
    } else if ([verb isEqualToString:@"restart"]) {
        SGOfferRestart(@"Restart Spotify?");
    } else if ([verb isEqualToString:@"look"]) {
        UIViewController *(^top)(void) = ^{
            UIViewController *shown = self.window.rootViewController;
            while (shown.presentedViewController) shown = shown.presentedViewController;
            return shown;
        };
        void (^logFrame)(void) = ^{
            UIViewController *shown = top();
            NSLog(@"[harness] look %@ controller %@ presentation %@ frame %@ window %.0f", NSStringFromClass(shown.class),
                  styleName(shown.traitCollection.userInterfaceStyle), styleName(shown.presentationController.traitCollection.userInterfaceStyle),
                  NSStringFromCGRect([shown.view convertRect:shown.view.bounds toView:nil]), self.window.bounds.size.width);
        };
        if (![value isEqualToString:@"alert"]) {
            logFrame();
            return;
        }
        __block UIViewController *previous = nil;
        __block CGRect last = CGRectNull;
        HarnessWhen(@"a settled alert presentation", ^BOOL {
            UIViewController *shown = top();
            if (![shown isKindOfClass:UIAlertController.class] || shown.viewIfLoaded.window != self.window ||
                shown.isBeingPresented || shown.isBeingDismissed || shown.transitionCoordinator) {
                previous = nil;
                return NO;
            }
            CGRect frame = [shown.view convertRect:shown.view.bounds toView:nil];
            BOOL settled = shown == previous && !CGRectIsEmpty(frame) && CGRectEqualToRect(frame, last);
            previous = shown;
            last = frame;
            return settled;
        }, logFrame);
    } else if ([verb isEqualToString:@"rows"]) {
        // The row ModSettings.x adds to Spotify's settings list and to the side drawer's list, each emptied of its
        // subviews afterward as Spotify can do, then laid out again.
        NSUInteger (^count)(UIView *) = ^NSUInteger(UIView *list) {
            NSUInteger n = 0;
            for (UIView *sub in list.subviews) n += [NSStringFromClass(sub.class) isEqualToString:@"SGModSettingsRow"];
            return n;
        };
        void (^empty)(UIView *) = ^(UIView *list) {
            for (UIView *sub in [list.subviews copy]) [sub removeFromSuperview];
            [list setNeedsLayout];
            [list layoutIfNeeded];
        };
        UICollectionView *drawer = [[NSClassFromString(@(kDrawerClass)) alloc] initWithFrame:CGRectMake(0, 0, 390, 600)
                                                                         collectionViewLayout:[UICollectionViewFlowLayout new]];
        [self.window addSubview:drawer];
        [drawer layoutIfNeeded];
        HARNESS_CHECK(count(drawer) == 1 && drawer.contentInset.top == 56);
        empty(drawer);
        HARNESS_CHECK(count(drawer) == 1 && drawer.contentInset.top == 56);
        UIViewController *settings = [NSClassFromString(@(kSettingsClass)) new];
        UICollectionView *list = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 390, 600) collectionViewLayout:[UICollectionViewFlowLayout new]];
        list.contentInset = UIEdgeInsetsMake(2, 3, 17, 5);
        [settings.view addSubview:list];
        [settings viewDidLayoutSubviews];
        [list layoutIfNeeded];
        HARNESS_CHECK(count(list) == 1 && list.contentInset.bottom == 73);
        empty(list);
        HARNESS_CHECK(count(list) == 1 && list.contentInset.bottom == 73);
        UIViewController *root = [NSClassFromString(@(kSettingsClass)) new];
        UINavigationController *stack = [[UINavigationController alloc] initWithRootViewController:root];
        for (NSNumber *replacement in @[@NO, @YES]) {
            list.contentInset = UIEdgeInsetsMake(9, 3, replacement.boolValue ? 42 : 73, 5);
            stack.viewControllers = @[root, settings];
            [settings viewDidLayoutSubviews];
            [settings viewDidLayoutSubviews];
            [list layoutSubviews];
            HARNESS_CHECK(count(list) == 0);
            HARNESS_CHECK(UIEdgeInsetsEqualToEdgeInsets(list.contentInset, UIEdgeInsetsMake(9, 3, replacement.boolValue ? 42 : 17, 5)));
            if (replacement.boolValue) list.contentInset = UIEdgeInsetsMake(2, 3, 73, 5);
            stack.viewControllers = @[settings];
            [settings viewDidLayoutSubviews];
            [list layoutSubviews];
            HARNESS_CHECK(count(list) == 1 && list.contentInset.bottom == (replacement.boolValue ? 129 : 73));
        }
        HARNESS_CHECK(count(drawer) == 1 && drawer.contentInset.top == 56);
        [drawer removeFromSuperview];
        fprintf(stderr, "[harness] rows PASS: restored 17, preserved 42, reattached 73/129, drawer 56\n");
        if ([NSProcessInfo.processInfo.arguments.lastObject isEqual:@"rows"]) exit(0);
    } else if ([verb isEqualToString:@"styles"]) {
        SGSetInt(SGKeyLockScreenArtwork, SGLockArtworkLyrics);
        NSArray *rows = SGLockScreenMotionRows();
        SGModRow *style = nil;
        for (SGModRow *row in rows) {
            if ([row.title isEqual:SGL(@"settings.lockscreen.lyrics_style.title", @"Lyrics style")]) style = row;
        }
        HARNESS_CHECK(style.picture && style.segmentIndex && style.setSegmentIndex && style.visible() && style.segments.count == 5);
        SGModPage *page = [[SGModPage alloc] initWithTitle:@"Lock screen" intro:nil sections:@[
            SGSection(@"Lock screen artwork", rows),
        ] footer:nil];
        CFTimeInterval start = CACurrentMediaTime();
        [self.nav pushViewController:page animated:NO];
        [self.nav.view layoutIfNeeded];
        NSLog(@"[harness] styles: the page laid out in %.0f ms", (CACurrentMediaTime() - start) * 1000);
        HarnessWhen(@"five lyrics style previews", ^BOOL {
            NSMutableArray *cards = [NSMutableArray array];
            findViews(page.tableView, NSClassFromString(@"SGPictureCard"), cards);
            for (UIControl *card in cards) if (![[card valueForKey:@"picture"] image]) return NO;
            return cards.count == 5;
        }, ^{
            NSLog(@"[harness] styles PASS");
        });
    } else if ([verb isEqualToString:@"needs"]) {
        [self.nav pushViewController:[[SGModPage alloc] initWithTitle:@"Lock screen" intro:nil sections:@[
            SGSection(@"Lock screen artwork", @[SGLockScreenArtworkNeedsRow()]),
        ] footer:nil] animated:NO];
    } else if ([verb isEqualToString:@"tap"]) {
        NSIndexPath *path = [self pathFrom:value];
        [table.delegate tableView:table didSelectRowAtIndexPath:path];
        UIAlertController *alert = (UIAlertController *)self.nav.presentedViewController;
        if ([alert isKindOfClass:UIAlertController.class]) NSLog(@"[harness] alert \"%@\": %@", alert.title, alert.message);
    } else if ([verb isEqualToString:@"top"]) {
        [table setContentOffset:CGPointMake(0, -table.adjustedContentInset.top) animated:NO];
    } else if ([verb isEqualToString:@"later"]) {
        sg_later = YES;
    } else if ([verb isEqualToString:@"layout"]) {
        UIEdgeInsets inset = table.adjustedContentInset;
        NSLog(@"[harness] offset %.0f of room %.0f", table.contentOffset.y + inset.top, table.bounds.size.height - inset.top - inset.bottom);
        for (NSInteger section = 0; section < table.numberOfSections; section++) {
            NSLog(@"[harness] section %ld: %ld rows, heading %.0f pt, note %.0f pt", (long)section, (long)[table numberOfRowsInSection:section],
                  [table rectForHeaderInSection:section].size.height, [table rectForFooterInSection:section].size.height);
        }
    } else if ([verb isEqualToString:@"ticks"]) {
        NSUInteger before = SGHarnessReads;
        HarnessWhen(@"visible values refresh", ^BOOL { return SGHarnessReads > before; }, ^{
            NSLog(@"[harness] ticks: %lu values read", (unsigned long)(SGHarnessReads - before));
        });
    } else if ([verb isEqualToString:@"dump"]) {
        NSLog(@"[harness] Redesigned UI stored %d", SGRedesignedUIStored());
        for (NSInteger section = 0; section < table.numberOfSections; section++) {
            NSMutableArray<NSString *> *rows = [NSMutableArray array];
            for (NSInteger row = 0; row < [table numberOfRowsInSection:section]; row++) {
                NSIndexPath *path = [NSIndexPath indexPathForRow:row inSection:section];
                UITableViewCell *cell = [table.dataSource tableView:table cellForRowAtIndexPath:path];
                NSMutableArray<UILabel *> *labels = [NSMutableArray array];
                findViews(cell.accessoryView, UILabel.class, labels);
                NSString *text = [(UIListContentConfiguration *)cell.contentConfiguration text] ?: @"(own cell)";
                [rows addObject:labels.count ? [NSString stringWithFormat:@"%@ [%@]", text, labels.firstObject.text] : text];
            }
            NSLog(@"[harness] section %ld: %@", (long)section, [rows componentsJoinedByString:@", "]);
        }
    }
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(AppDelegate.class));
    }
}
