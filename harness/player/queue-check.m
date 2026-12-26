#import <UIKit/UIKit.h>
#ifdef EXTRA_COVERS_FIXTURE
#import <objc/runtime.h>
#import "Shared/AnimatedArtwork/SGAlbumCovers.h"
static NSString *SGFixtureAlbum;
static NSURL *SGFixtureStill;
void SGFixtureTag(UIImage *, NSString *);
#else
#import "../album-covers/automatic-stills.h"
#endif
#import "Core/SGCore.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/LyricsPiP/LyricsPiPOverlay.h"
#import "Shared/Player/DJQueue.h"
#import "Shared/Player/SleepTimer.h"
#import "Redesigned/Player/PlayerMix.h"
#import "Redesigned/Player/PlayerQueue.h"
#import "Redesigned/Player/Player.h"
#import "Redesigned/Player/PlayerElements.h"
#import "Redesigned/Theme/SGRTheme.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Kit/SGRPlayingBarsView.h"
#import "../harness-fail.h"
#ifdef EXTRA_COVERS_FIXTURE
#import "Redesigned/Kit/SGRAnimatedCovers.h"
#import "Redesigned/NowPlayingBar/NowPlayingBar.h"
static BOOL extras;
static NSInteger shape = SGRBarArtworkShapeCircle;
#endif

@implementation SPTPlayerTrack
@end
@implementation SPTPlayerState
@end
@interface SGDJPlayableSnapshot ()
@property(nonatomic,copy,readwrite) NSArray<SPTPlayerTrack *> *tracks;
@end
@implementation SGDJPlayableSnapshot
@end
NSNotificationName const SGDJQueueDidChangeNotification = @"fixture.djQueue";
static SGDJPlayableSnapshot *djSet, *selectedSet;
static NSUInteger selectedIndex;
static BOOL allowDJPick;
SGDJPlayableSnapshot *SGDJQueuePlayableSnapshot(void) { return djSet; }
BOOL SGDJQueueSelectOccurrence(SGDJPlayableSnapshot *snapshot, NSUInteger index) {
    selectedSet = snapshot;
    selectedIndex = index;
    return allowDJPick && snapshot == djSet;
}
@implementation SGRGlyphView
- (instancetype)initWithSymbol:(NSString *)symbol pointSize:(CGFloat)size weight:(UIImageSymbolWeight)weight {
    return [super initWithFrame:CGRectZero];
}
- (void)setSymbol:(NSString *)symbol animated:(BOOL)animated {}
@end
@interface QueueTrack : SPTPlayerTrack
@property(nonatomic, copy) NSString *UID;
@end
static NSUInteger metadataReads;
@implementation QueueTrack
@synthesize UID = _queueUID;
- (NSDictionary *)metadata { metadataReads++; return super.metadata; }
@end
@interface QueueState : SPTPlayerState
@property NSString *queueRevision;
@property NSString *playbackId;
@end
static NSUInteger historyReads;
@implementation QueueState
- (NSArray *)reverse { historyReads++; return super.reverse; }
@end
@interface SPTCommandOptions : NSObject
@property (nonatomic) BOOL overrideRestrictions;
@end
@implementation SPTCommandOptions
@end
@interface SPTSkipPrevOptions : SPTCommandOptions
@end
@implementation SPTSkipPrevOptions
@end
@interface QueueSnapshot : NSObject <NSCopying>
@property SPTPlayerTrack *track;
@property NSArray *prevTracks;
@property NSArray *nextTracks;
@end
@implementation QueueSnapshot
- (id)copyWithZone:(NSZone *)zone {
    QueueSnapshot *copy = [QueueSnapshot new];
    copy.track = self.track;
    copy.prevTracks = self.prevTracks;
    copy.nextTracks = self.nextTracks;
    return copy;
}
@end
@interface QueuePlayer : NSObject
@property QueueSnapshot *currentQueue;
@property BOOL withoutQueueAPI;
@property NSArray<SPTPlayerTrack *> *sentNextTracks;
@property BOOL sentOverrideRestrictions;
@property SPTPlayerTrack *skippedTo, *rewoundTo;
@property NSUInteger moves;
@property NSUInteger fetches;
@property (copy) NSString *fetchedRevision;
@property BOOL delayFetch;
@property (copy) void (^reply)(id);
@end
@implementation QueuePlayer
- (BOOL)respondsToSelector:(SEL)selector {
    if (selector == @selector(fetchQueue:on:) && self.withoutQueueAPI) return NO;
    return [super respondsToSelector:selector];
}
- (void)fetchQueue:(void (^)(id))callback on:(dispatch_queue_t)queue {
    self.fetches++;
    self.fetchedRevision = ((QueueState *)SGPlayerState()).queueRevision;
    if (self.delayFetch) self.reply = callback;
    else callback(self.currentQueue);
}
- (id)setQueue:(QueueSnapshot *)queue options:(SPTCommandOptions *)options {
    self.sentNextTracks = queue.nextTracks;
    self.moves++;
    self.sentOverrideRestrictions = options.overrideRestrictions;
    return nil;
}
- (id)skipToNextTrackWithOptions:(id)options track:(SPTPlayerTrack *)track {
    self.skippedTo = track;
    self.currentQueue.track = track; return nil;
}
- (id)skipToPreviousTrackWithOptions:(id)options track:(SPTPlayerTrack *)track {
    self.rewoundTo = track;
    self.currentQueue.track = track; return nil;
}
@end

static QueueState *state;
static QueuePlayer *player;
static NSHashTable *observers;
static UITableViewController *screen;
static UIWindow *window;
static int checked;
SPTPlayerState *SGPlayerState(void) { return state; }
id SGPlayerInstance(void) { return player; }
static QueuePlayer *reportedPlayer;
id<SPTPlayer> SGPublishedPlayer(void) { return (id)(reportedPlayer ?: player); }
id SGPlayer(void) { return player; }
id SGPlayerAdvanceRepeat(id<SPTPlayer> player, SPTPlayerOptions *options) { return nil; }
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) {
    if (!observers) observers = [NSHashTable weakObjectsHashTable];
    [observers addObject:observer];
}
NSString *SGURIString(id uri) { return [uri isKindOfClass:NSURL.class] ? [uri absoluteString] : uri; }
NSArray *SGPlayerUpcomingTracks(SPTPlayerState *value, NSUInteger limit) { return value.future ?: @[]; }
NSString *SGL(NSString *key, NSString *english) { return english; }
static BOOL stubAutoMixFlag;
static NSNumber *playingBars;
static BOOL reduceMotion;
static NSNumber *historyPreference;
static BOOL stubAutoMixApplied;
static NSInteger stubAutoMixApplies;
static BOOL stubTransitionKnown;
static SGTransitionSettings stubTransitionSettings;
BOOL SGRedesignedUI(void) { return YES; }
BOOL SGEnabled(NSString *key) { return SGFlag(key, YES); }
BOOL SGFlag(NSString *key, BOOL fallback) {
#ifdef EXTRA_COVERS_FIXTURE
    if ([key isEqual:SGRKeyAnimatedCoversEverywhere]) return extras;
#endif
    if ([key isEqual:SGRKeyPlayingBars] && playingBars) return playingBars.boolValue;
    if ([key isEqualToString:@"spotifyglass.automix"]) return stubAutoMixFlag;
    if ([key isEqualToString:SGRKeyPlayerQueueHistory] && historyPreference) return historyPreference.boolValue;
    return fallback;
}
static NSInteger badgeStyle = -1;
static NSInteger searchStyle;
UIVisualEffect *SGRGlassEffect(void) { return [UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]; }
NSInteger SGInt(NSString *key, NSInteger fallback) {
    if ([key isEqual:SGRKeyQueueSearchStyle]) return searchStyle;
#ifdef EXTRA_COVERS_FIXTURE
    if ([key isEqual:SGRKeyBarArtworkShape]) return shape;
#endif
    return [key isEqual:SGRKeyExplicitBadgeStyle] ? badgeStyle : fallback;
}
void SGSetEnabled(NSString *key, BOOL on) {
    if ([key isEqualToString:@"spotifyglass.automix"]) stubAutoMixFlag = on;
}
void SGPresentDark(UIViewController *controller) { controller.overrideUserInterfaceStyle = UIUserInterfaceStyleDark; }
UIViewController *SGTopController(void) { return window.rootViewController; }
static BOOL lightPlayer;
@interface QueuePlayerPalette : NSObject
@property (nonatomic) UIUserInterfaceStyle style;
@property (nonatomic, strong) UIColor *primary, *secondary;
@end
@implementation QueuePlayerPalette
@end
static QueuePlayerPalette *playerPalette;
#ifndef EXTRA_COVERS_FIXTURE
SGRThemePalette *SGRThemeForPage(NSString *page) {
    return [page isEqual:@"player"] ? (id)playerPalette : nil;
}
#endif
UIColor *SGRPrimary(void) { return lightPlayer ? UIColor.blackColor : UIColor.whiteColor; }
UIColor *SGRAccent(void) { return UIColor.greenColor; }
CGRect SGRSettledPlayerRect(UIWindow *window) { return CGRectNull; }
NSNotificationName const SGRPlayerVisibilityDidChangeNotification = @"FixturePlayerVisibility";
NSNotificationName const SGRAccentDidChangeNotification = @"FixtureAccentChange";
UIColor *SGRStockSecondary(void) { return [UIColor colorWithWhite:1 alpha:0.65]; }
UIColor *SGRSecondary(void) { return lightPlayer ? UIColor.darkGrayColor : SGRStockSecondary(); }
const CGFloat SGRGrid = 8;
const NSTimeInterval SGRCrossfade = 0;
BOOL SGRIncreaseContrast(void) { return NO; }
BOOL SGRReduceMotion(void) { return reduceMotion; }
void SGRAnimate(SGRMotion motion, void (^animations)(void), void (^completion)(BOOL finished)) {
    if (animations) animations();
    if (completion) completion(YES);
}
UIFont *SGCategoryCappedFont(UIFontTextStyle style, UIFontWeight weight, UIContentSizeCategory largest) {
    return [UIFont preferredFontForTextStyle:style];
}
SGTransitionFacts *SGAutoMixCurrentTransition(void) { return nil; }
BOOL SGAutoMixAccountAllows(void) { return YES; }
void SGAutoMixApply(BOOL on) {
    stubAutoMixApplied = on;
    stubAutoMixApplies++;
    if (on && stubTransitionKnown) stubTransitionSettings = (SGTransitionSettings){YES, YES, 5000};
    else if (!on && stubTransitionKnown) stubTransitionSettings = (SGTransitionSettings){NO, NO, 0};
}
static SGSleepTimerMode sleepMode;
static NSDate *sleepEnd;
static NSUInteger sleepRevision;
SGSleepTimerMode SGSleepTimerCurrentMode(void) { return sleepMode; }
NSDate *SGSleepTimerEnd(void) { return sleepEnd; }
NSUInteger SGSleepTimerRevision(void) { return sleepRevision; }
void SGSetSleepTimer(SGSleepTimerMode mode, NSTimeInterval seconds) {
    sleepRevision++;
    sleepMode = mode;
    sleepEnd = mode == SGSleepTimerAtTime ? [NSDate dateWithTimeIntervalSinceNow:seconds] : nil;
}
void SGSleepTimerAdd(NSTimeInterval seconds) {
    NSDate *start = sleepEnd.timeIntervalSinceNow > 0 ? sleepEnd : NSDate.date;
    SGSetSleepTimer(SGSleepTimerAtTime, seconds);
    sleepEnd = [start dateByAddingTimeInterval:seconds];
}
BOOL SGRMixShowsQueue(void) { return NO; }
BOOL SGRMixTrackIs(SPTPlayerTrack *track, NSString *uri, NSString *uid) { return NO; }
BOOL SGTransitionSettingsRead(SGTransitionSettings *settings) {
    if (!stubTransitionKnown) return NO;
    if (settings) *settings = stubTransitionSettings;
    return YES;
}
const CGFloat SGRRadiusThumb = 6;
// The cover each song's metadata names, landing a turn of the run loop later as a fetched one does; "Current" names none.
// While covers are held none lands, as a slow download's; each fetch's progress is kept by the song's title.
static UIImage *fetchedCover;
static BOOL coversHeld;
static BOOL offline;
static NSMutableDictionary<NSString *, NSProgress *> *coverFetches;
static NSCountedSet<NSString *> *coverAsks;
NSURL *SGRPlayerTrackCoverURL(SPTPlayerTrack *track, NSString *album, BOOL small) {
    NSURL *chosen = SGAlbumCoverStillURL(album);
    if (chosen) return chosen;
    if ([SGURIString(track.URI) isEqual:@"spotify:track:snapshot-art"] && !track.metadata[@"image_url"]) return nil;
    if ([track.trackTitle isEqual:@"Current"] || [SGURIString(track.URI) isEqual:@"spotify:track:without-art"]) return nil;
    return [[NSURL fileURLWithPath:@"/fixture"] URLByAppendingPathComponent:track.trackTitle];
}
NSProgress *SGRLoadTrackCover(NSURL *url, void (^done)(UIImage *image)) {
    UIImage *chosen = [url isEqual:SGFixtureStill] ? [UIImage systemImageNamed:@"star.fill"] : nil;
    NSProgress *progress = [NSProgress discreteProgressWithTotalUnitCount:1];
    if (!coverFetches) coverFetches = [NSMutableDictionary dictionary];
    if (!coverAsks) coverAsks = [NSCountedSet set];
    coverFetches[url.lastPathComponent] = progress;
    [coverAsks addObject:url.lastPathComponent];
    // On the run loop rather than the main queue, so a check waiting in the run loop (spin) sees it land.
    if (!coversHeld) CFRunLoopPerformBlock(CFRunLoopGetMain(), kCFRunLoopCommonModes, ^{ if (!progress.cancelled) done(chosen ?: (offline ? nil : fetchedCover)); });
    return progress;
}
NSNotificationName const SGAutoMixTransitionDidChangeNotification = @"queue-test.mix";
NSNotificationName const SGAutoMixPlayerOptionsDidChangeNotification = @"queue-test.options";
NSNotificationName const SGTransitionSettingsDidChangeNotification = @"queue-test.transition-settings";

static void check(BOOL condition, NSString *message) {
    checked++;
    printf("%s %s\n", condition ? "PASS" : "FAIL", message.UTF8String);
    fflush(stdout);
    if (!condition) HARNESS_FAIL(@"%@", message);
}
static QueueTrack *song(NSString *uid, NSString *title) {
    QueueTrack *track = [QueueTrack new];
    track.UID = uid;
    [track setValue:@"spotify:track:duplicate" forKey:@"URI"];
    [track setValue:title forKey:@"trackTitle"];
    [track setValue:@"context" forKey:@"provider"];
    return track;
}
#ifdef QUEUE_TOUCH_APP
#import "queue-touch/App.inc"
#else
static NSIndexPath *row(NSInteger section, NSInteger index) {
    return [NSIndexPath indexPathForRow:index inSection:section];
}
static NSArray *titles(NSInteger section) {
    NSMutableArray *values = [NSMutableArray new];
    for (NSInteger i = 0; i < [screen tableView:screen.tableView numberOfRowsInSection:section]; i++) {
        UITableViewCell *cell = [screen tableView:screen.tableView cellForRowAtIndexPath:row(section, i)];
        [values addObject:((UIListContentConfiguration *)cell.contentConfiguration).text];
    }
    return values;
}
static UILabel *labelIn(UIView *view, NSString *text) {
    if ([view isKindOfClass:UILabel.class] && [((UILabel *)view).text isEqual:text]) return (UILabel *)view;
    for (UIView *child in view.subviews) {
        UILabel *found = labelIn(child, text);
        if (found) return found;
    }
    return nil;
}
static void until(NSString *what, BOOL (^ready)(void)) {
    NSTimeInterval deadline = NSProcessInfo.processInfo.systemUptime + 45;
    while (!ready()) {
        if (NSProcessInfo.processInfo.systemUptime >= deadline) HARNESS_FAIL(@"queue: waiting for %@", what);
        [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.01]];
    }
}
static NSUInteger visibleHeadings(UIView *view, NSString *text) {
    if (view.hidden || view.alpha <= 0 || !view.window) return 0;
    NSUInteger count = [view isKindOfClass:UILabel.class] &&
        [((UILabel *)view).text isEqual:text] && !CGRectIsEmpty(view.bounds) ? 1 : 0;
    for (UIView *child in view.subviews) count += visibleHeadings(child, text);
    return count;
}
static void report(NSString *revision) {
    state.queueRevision = revision;
    for (id<SGPlayerStateObserver> observer in observers.allObjects) {
        if ([observer respondsToSelector:@selector(playerStateDidReport:)]) [observer playerStateDidReport:state];
    }
}

static UIView *findReorderControl(UIView *view) {
    if ([NSStringFromClass(view.class) containsString:@"Reorder"]) return view;
    for (UIView *sub in view.subviews) {
        UIView *found = findReorderControl(sub);
        if (found) return found;
    }
    return nil;
}

@interface SGRPlayerQueueController : UITableViewController
- (instancetype)initMusicStyle;
- (BOOL)tableView:(UITableView *)table canMoveRowAtIndexPath:(NSIndexPath *)path;
- (void)tableView:(UITableView *)table willBeginReorderingRowAtIndexPath:(NSIndexPath *)path;
- (void)tableView:(UITableView *)table moveRowAtIndexPath:(NSIndexPath *)from toIndexPath:(NSIndexPath *)to;
- (void)tableView:(UITableView *)table didEndReorderingRowAtIndexPath:(NSIndexPath *)path;
- (void)tableView:(UITableView *)table didCancelReorderingRowAtIndexPath:(NSIndexPath *)path;
- (SPTPlayerTrack *)trackAt:(NSIndexPath *)path;
- (CGFloat)restOffset;
- (void)goToRest;
- (void)setHeadHeight:(CGFloat)height;
- (void)playerStateDidReport:(SPTPlayerState *)state;
- (void)refreshQueue;
@end

// Hand the data source a known, previously clipped cell on its next dequeue.
@interface ReuseTable : UITableView
@property UITableViewCell *reused;
@end
@implementation ReuseTable
- (UITableViewCell *)dequeueReusableCellWithIdentifier:(NSString *)identifier { return self.reused; }
@end

@interface SGRQueueTableView : UITableView
@end
static NSUInteger motionAdds, motionRemovals;
static NSString *const barMotion = @"bounds.size.height";
@interface CountedBar : CALayer
@end
@implementation CountedBar
- (void)addAnimation:(CAAnimation *)animation forKey:(NSString *)key {
    if ([key isEqual:barMotion]) motionAdds++;
    [super addAnimation:animation forKey:key];
}
- (void)removeAnimationForKey:(NSString *)key {
    if ([key isEqual:barMotion]) motionRemovals++;
    [super removeAnimationForKey:key];
}
@end

static void moveVisibleRow(UIView *row) {
    for (NSInteger i = 1; i <= 8; i++) row.transform = CGAffineTransformMakeTranslation(0, i);
    row.transform = CGAffineTransformIdentity;
}

@interface CountedQueueTable : SGRQueueTableView
@end
static NSUInteger queueReloads;
@implementation CountedQueueTable
- (void)reloadData {
    queueReloads++;
    [super reloadData];
}
@end
@interface MusicQueueCheck : SGRPlayerQueueController
@end
@implementation MusicQueueCheck {
    NSUInteger _passes;
}
- (void)viewDidLayoutSubviews {
    // Bound a non-converging UIKit layout (nested or successive passes) without crashing the harness.
    if (++_passes > 32) HARNESS_FAIL(@"offscreen empty queue layout did not settle");
    [super viewDidLayoutSubviews];
}
@end

static void queueDrop(SGRPlayerQueueController *list, NSIndexPath *from, NSIndexPath *to) {
    [list tableView:list.tableView willBeginReorderingRowAtIndexPath:from];
    [list tableView:list.tableView moveRowAtIndexPath:from toIndexPath:to];
    [list tableView:list.tableView didEndReorderingRowAtIndexPath:to];
}

static void dropRow(SGRPlayerQueueController *list, NSIndexPath *from, NSIndexPath *to) {
    queueDrop(list, from, to);
    until(@"drop finished", ^BOOL { return ![[list valueForKey:@"reordering"] boolValue]; });
}

static void drainMainQueue(void) {
    __block BOOL drained = NO;
    dispatch_async(dispatch_get_main_queue(), ^{ drained = YES; });
    until(@"queued callbacks drained", ^BOOL { return drained; });
}

static CFTimeInterval clockSeconds;
static NSMutableDictionary<NSNumber *, NSMutableArray<dispatch_block_t> *> *deadlines;

CFTimeInterval queueNow(void) { return clockSeconds; }

void queueAfter(CFTimeInterval seconds, dispatch_block_t callback) {
    HARNESS_CHECK(NSThread.isMainThread);
    if (!deadlines) deadlines = [NSMutableDictionary dictionary];
    NSNumber *due = @(clockSeconds + seconds);
    if (!deadlines[due]) deadlines[due] = [NSMutableArray array];
    [deadlines[due] addObject:[callback copy]];
}

static void advanceQueueClock(CFTimeInterval seconds) {
    HARNESS_CHECK(NSThread.isMainThread);
    CFTimeInterval target = clockSeconds + seconds;
    while (deadlines.count) {
        NSNumber *due = [deadlines.allKeys valueForKeyPath:@"@min.self"];
        if (due.doubleValue > target) break;
        clockSeconds = due.doubleValue;
        NSArray *callbacks = deadlines[due];
        [deadlines removeObjectForKey:due];
        for (dispatch_block_t callback in callbacks) callback();
    }
    clockSeconds = target;
}

static void checkFetchRecovery(SGRPlayerQueueController *list, NSIndexPath *from, NSIndexPath *to) {
    SPTPlayerTrack *original = [list trackAt:from];
    NSUInteger moves = player.moves;
    NSInteger history = [list tableView:list.tableView numberOfRowsInSection:0];
    player.delayFetch = YES;
    dropRow(list, from, to);
    advanceQueueClock(1);
    HARNESS_CHECK(player.reply);
    player.reply(nil);
    player.reply = nil;
    check(player.moves == moves + 1 && [list trackAt:from] == original &&
          [list tableView:list.tableView numberOfRowsInSection:0] == history &&
          ![list tableView:list.tableView canMoveRowAtIndexPath:from],
          @"a nil response immediately restores the player's row order and matching History");

    player.delayFetch = NO;
    [list playerStateDidReport:state];
    dropRow(list, from, to);
    check(player.moves == moves + 1 && [list trackAt:from] == original,
          @"a failed read restores the display without releasing the submitted revision for another move");
    advanceQueueClock(4);
    check(player.moves == moves + 1 && [list trackAt:from] == original && ![list valueForKey:@"submittedKey"] &&
          [list valueForKey:@"snapshot"] == player.currentQueue && [list tableView:list.tableView canMoveRowAtIndexPath:from],
          @"after a failed read the deadline reads the queue again and gives the grips back");
    state.queueRevision = @"303-retry";
    [list playerStateDidReport:state];
    dropRow(list, from, to);
    player.delayFetch = YES;
    advanceQueueClock(1);
    HARNESS_CHECK(player.reply);
    void (^expired)(id) = player.reply;
    player.reply = nil;
    QueueSnapshot *late = [player.currentQueue copy];
    late.nextTracks = @[];
    state.queueRevision = @"304";
    [list playerStateDidReport:state];
    advanceQueueClock(4);
    HARNESS_CHECK(player.reply);
    expired(late);
    check(player.moves == moves + 2 && [list trackAt:from] == original &&
          ![list tableView:list.tableView canMoveRowAtIndexPath:from],
          @"a lost reply expires, rolls back the move and cannot replace the in-flight retry with stale rows");
    player.delayFetch = NO;
    player.reply(player.currentQueue);
    player.reply = nil;
    dropRow(list, from, to);
    check(player.moves == moves + 3 && [list trackAt:to] == original,
          @"editing works again after the retry supplies a fresh snapshot");
    player.delayFetch = YES;
    advanceQueueClock(1);
    HARNESS_CHECK(player.reply);
    player.reply = nil; // The read expires with both the revision and the queue still unchanged.
    advanceQueueClock(4);
    HARNESS_CHECK(player.reply);
    player.delayFetch = NO;
    player.reply(player.currentQueue);
    player.reply = nil;
    check(player.moves == moves + 3 && [list trackAt:from] == original && ![list valueForKey:@"submittedKey"] &&
          [list valueForKey:@"snapshot"] == player.currentQueue && [list tableView:list.tableView canMoveRowAtIndexPath:from],
          @"a timeout gives the move up: the retry's same-revision queue is taken as Spotify's and the grips come back");

    // Spotify rejects the move without a new revision and answers the post-drop read with the old queue at once.
    dropRow(list, from, to);
    check(player.moves == moves + 4 && [list valueForKey:@"submittedKey"] && [list trackAt:to] == original,
          @"the rejected move is shown optimistically until its deadline");
    advanceQueueClock(4.5);
    HARNESS_CHECK(![list valueForKey:@"snapshot"]);
    advanceQueueClock(.5);
    check(player.moves == moves + 4 && [list trackAt:from] == original && ![list valueForKey:@"submittedKey"] &&
          [list valueForKey:@"snapshot"] == player.currentQueue && [list tableView:list.tableView canMoveRowAtIndexPath:from],
          @"a move rejected within its revision gets Spotify's order and its grips back after the deadline");

    // Hidden and shown again while the move waits (its deadline gone with the suspension): the old queue read
    // on the way back is not taken and allows no second move, and the move is given up once its wait is out.
    dropRow(list, from, to);
    UITableView *table = list.tableView;
    NSArray *waiting = [list valueForKey:@"submittedKey"];
    table.hidden = YES;
    check(player.moves == moves + 5 && [[list valueForKey:@"submittedKey"] isEqual:waiting] &&
          [[list valueForKey:@"optimisticMove"] boolValue], @"a quick suspension keeps the move waiting");
    NSUInteger fetches = player.fetches;
    advanceQueueClock(3);
    table.hidden = NO;
    dropRow(list, to, from);
    check(player.fetches == fetches + 1 && player.moves == moves + 5 && [list trackAt:to] == original &&
          [[list valueForKey:@"submittedKey"] isEqual:waiting] && [list valueForKey:@"snapshot"] == nil,
          @"shown again within the wait, the old queue is not taken and a second move is not sent");
    advanceQueueClock(2);
    check(player.moves == moves + 5 && [list trackAt:from] == original && ![list valueForKey:@"submittedKey"] &&
          [list valueForKey:@"snapshot"] == player.currentQueue && [list tableView:table canMoveRowAtIndexPath:from],
          @"once the wait is out the same revision's queue is taken and the grips come back");

    // Hidden past the wait: shown again, the same revision's queue is taken at once.
    dropRow(list, from, to);
    table.hidden = YES;
    advanceQueueClock(5.2);
    check(player.moves == moves + 6 && [list valueForKey:@"submittedKey"] && [list valueForKey:@"snapshot"] == nil,
          @"while hidden the move's wait runs out with nothing read");
    fetches = player.fetches;
    table.hidden = NO;
    check(player.fetches == fetches + 1 && [list trackAt:from] == original && ![list valueForKey:@"submittedKey"] &&
          [list valueForKey:@"snapshot"] == player.currentQueue && [list tableView:table canMoveRowAtIndexPath:from],
          @"shown again past the wait, the same revision's queue is editable at once and the grips come back");
    player.currentQueue.nextTracks = player.sentNextTracks;
    [state setValue:player.sentNextTracks forKey:@"future"];
    QueueTrack *current = (QueueTrack *)state.track;
    current.UID = nil;
    report(@"305");
    dropRow(list, to, from);
    check(player.moves == moves + 7 && [list trackAt:from] == original,
          @"the acknowledged revision permits the next move after timeout recovery");
    player.delayFetch = YES;
    current.UID = @"resolved-current-uid";
    [list playerStateDidReport:state];
    check(player.reply != nil, @"a newly available current track UID refreshes the queue display");
    player.delayFetch = NO;
    player.reply(player.currentQueue);
    player.reply = nil;
    dropRow(list, to, from);
    check(player.moves == moves + 7,
          @"a late current track UID cannot authorize a second move on the same playback ID and revision");
    state.playbackId = @"new playback";
    [list playerStateDidReport:state];
    dropRow(list, to, from);
    check(player.moves == moves + 8 && [list trackAt:from] == original,
          @"a new playback session can edit its own queue with the same revision number");
    player.currentQueue.nextTracks = player.sentNextTracks;
    [state setValue:player.sentNextTracks forKey:@"future"];
    report(@"306");
}

static NSString *renderedTitle(UITableView *table, NSIndexPath *path) {
    return ((UIListContentConfiguration *)[table cellForRowAtIndexPath:path].contentConfiguration).text;
}

static const CGFloat queueHeadHeight = 90;

static CGFloat controlsYInViewport(SGRPlayerQueueController *list) {
    UIView *controls = [list valueForKey:@"controls"];
    UITableView *table = list.tableView;
    return CGRectGetMinY([controls convertRect:controls.bounds toView:table.window]) -
           CGRectGetMinY([table convertRect:table.bounds toView:table.window]);
}

static CGFloat visibleSongY(UITableView *table, NSString *title) {
    for (UITableViewCell *cell in table.visibleCells) {
        if ([((UIListContentConfiguration *)cell.contentConfiguration).text isEqual:title])
            return CGRectGetMinY([cell convertRect:cell.bounds toView:table.window]);
    }
    HARNESS_FAIL(@"expected visible queue song: %@", title);
}

static void checkReadingPosition(SGRPlayerQueueController *list) {
    UITableView *table = list.tableView;
    QueueState *previousState = state;
    QueuePlayer *previousPlayer = player;
    state = [QueueState new];
    state.playbackId = @"reading";
    player = [QueuePlayer new];
    player.currentQueue = [QueueSnapshot new];
    NSMutableArray<QueueTrack *> *songs = [NSMutableArray array];
    for (NSInteger i = 0; i < 40; i++) {
        NSString *name = [NSString stringWithFormat:@"Song %ld", (long)i];
        [songs addObject:song(name, name)];
    }
    [songs[9] setValue:@"spotify:track:nine" forKey:@"URI"];
    void (^play)(NSUInteger, BOOL) = ^(NSUInteger i, BOOL omitHistory) {
        NSArray *past = [songs subarrayWithRange:NSMakeRange(0, i)];
        NSArray *future = [songs subarrayWithRange:NSMakeRange(i + 1, songs.count - i - 1)];
        [state setValue:songs[i] forKey:@"track"];
        [state setValue:omitHistory ? @[] : past forKey:@"reverse"];
        [state setValue:future forKey:@"future"];
        player.currentQueue.track = songs[i];
        player.currentQueue.prevTracks = past;
        player.currentQueue.nextTracks = future;
        state.queueRevision = songs[i].UID;
        [list playerStateDidReport:state];
        [table layoutIfNeeded];
    };
    void (^finishFetch)(void) = ^{
        player.delayFetch = NO;
        HARNESS_CHECK(player.reply);
        player.reply(player.currentQueue);
        player.reply = nil;
        [table layoutIfNeeded];
    };
    play(7, NO);
    [list goToRest];
    table.contentOffset = CGPointMake(0, [list restOffset] + queueHeadHeight + 10);
    [table layoutIfNeeded];
    check(!table.tracking && !table.dragging && !table.decelerating &&
          [renderedTitle(table, row(2, 0)) isEqual:@"Song 8"], @"the first Upcoming song is visible off rest");
    CGFloat y = visibleSongY(table, @"Song 9");
    play(8, NO);
    check(fabs(visibleSongY(table, @"Song 9") - y) < 1,
          @"when the first visible song starts, the next visible Upcoming song stays in place");
    [list goToRest];
    CGFloat rest = [list restOffset];
    play(9, NO);
    check([list restOffset] > rest && fabs(table.contentOffset.y - [list restOffset]) < 1,
          @"advance at rest follows the new end of History");
    table.contentOffset = CGPointMake(0, [list restOffset] + 520);
    [table layoutIfNeeded];
    y = visibleSongY(table, @"Song 20");
    check(!table.tracking && !table.dragging && !table.decelerating, @"Upcoming scroll has settled");
    player.delayFetch = YES;
    play(10, NO);
    check(fabs(visibleSongY(table, @"Song 20") - y) < 1, @"advance preserves the visible Upcoming occurrence");
    player.currentQueue.nextTracks = [songs subarrayWithRange:NSMakeRange(12, 28)];
    finishFetch();
    check(fabs(visibleSongY(table, @"Song 20") - y) < 1, @"the fetched queue can lose another earlier occurrence without moving the reader");
    [list setHeadHeight:queueHeadHeight + 30];
    [table layoutIfNeeded];
    check(fabs(visibleSongY(table, @"Song 20") - y) < 1, @"a header resize keeps the same Upcoming song in place");
    [list setHeadHeight:queueHeadHeight];
    [list goToRest];
    check(fabs(table.contentOffset.y - [list restOffset]) < 1, @"opening the page explicitly returns to rest");

    table.contentOffset = CGPointMake(0, 140);
    [table layoutIfNeeded];
    y = visibleSongY(table, @"Song 5");
    check(!table.tracking && !table.dragging && !table.decelerating, @"History scroll has settled");
    player.delayFetch = YES;
    play(11, NO);
    void (^checkHistory)(void) = ^{
        HARNESS_CHECK([table numberOfRowsInSection:0] == 10);
        for (NSInteger i = 0; i < 10; i++)
            check([list trackAt:row(0, i)] == songs[i + 1], @"History runs from Song 1 through Song 10");
    };
    checkHistory();
    finishFetch();
    checkHistory();
    check(fabs(visibleSongY(table, @"Song 5") - y) < 1, @"eviction of the oldest History song keeps the visible occurrence in place");
    table.contentOffset = CGPointMake(0, 140);
    [table layoutIfNeeded];
    y = visibleSongY(table, @"Song 6");
    player.delayFetch = YES;
    play(12, YES);
    finishFetch();
    check(fabs(visibleSongY(table, @"Song 6") - y) < 1,
          @"an empty intermediate reverse does not lose the History reading position before the fetch");

    table.contentOffset = CGPointMake(0, 140);
    [table layoutIfNeeded];
    y = visibleSongY(table, @"Song 6");
    player.delayFetch = YES;
    play(13, YES);
    NSMutableArray *revised = [player.currentQueue.prevTracks mutableCopy];
    [revised removeObject:songs[4]];
    player.currentQueue.prevTracks = revised;
    finishFetch();
    check(fabs(visibleSongY(table, @"Song 6") - y) < 1,
          @"losing the first visible History song keeps the next surviving rows in place");

    player.delayFetch = YES;
    play(14, YES);
    [list goToRest];
    finishFetch();
    check(fabs(table.contentOffset.y - [list restOffset]) < 1,
          @"an explicit return to rest wins over a delayed History fetch");
    UIEdgeInsets inset = table.contentInset;
    UIEdgeInsets padded = inset;
    padded.top += CGRectGetHeight([table rectForRowAtIndexPath:row(0, 0)]);
    table.contentInset = padded;
    table.contentOffset = CGPointMake(0, 30);
    [table layoutIfNeeded];
    check([renderedTitle(table, row(0, 0)) isEqual:@"Song 4"], @"the oldest History row is still visible before eviction");
    y = visibleSongY(table, @"Song 5");
    play(15, NO);
    check(fabs(visibleSongY(table, @"Song 5") - y) < 1,
          @"evicting the visible oldest History song preserves the second row when the top inset allows it");
    table.contentInset = inset;
    table.contentOffset = CGPointMake(0, 140);
    [table layoutIfNeeded];
    play(0, NO);
    check(table.numberOfSections == 2 && fabs(table.contentOffset.y + table.adjustedContentInset.top) < 1,
          @"losing the entire History anchor clamps to the new top");
    state = previousState;
    player = previousPlayer;
    [list playerStateDidReport:state];
}

static void checkSubmittedReports(SGRPlayerQueueController *list, NSIndexPath *from, NSIndexPath *to) {
    UITableView *table = list.tableView;
    CGFloat y = table.contentOffset.y;
    NSArray *next = player.currentQueue.nextTracks, *past = player.currentQueue.prevTracks;
    SPTPlayerTrack *current = state.track;
    NSUInteger moves = player.moves, loads = queueReloads;
    queueDrop(list, from, to);
    NSMutableArray *accepted = [next mutableCopy];
    [accepted exchangeObjectAtIndex:6 withObjectAtIndex:8];
    player.currentQueue.nextTracks = accepted;
    report(@"submitted-order");
    check(queueReloads == loads, @"Spotify's new order does not reload the Music table inside the drop");
    drainMainQueue();
    check(queueReloads == loads + 1 && player.moves == moves + 1 &&
          [renderedTitle(table, from) isEqual:@"Upcoming 8"] && [renderedTitle(table, to) isEqual:@"Upcoming 7"],
          @"the deferred end renders Spotify's fetched order with one reload and one write");

    NSInteger sections = table.numberOfSections;
    CGFloat anchor = visibleSongY(table, @"Upcoming 9");
    loads = queueReloads;
    queueDrop(list, from, to);
    player.currentQueue.prevTracks = @[];
    report(@"submitted-no-history");
    check(queueReloads == loads, @"removing History waits for the deferred end");
    drainMainQueue();
    check(queueReloads == loads + 1 && player.moves == moves + 2 && table.numberOfSections == sections - 1 &&
          fabs(visibleSongY(table, @"Upcoming 9") - anchor) < 1,
          @"empty fetched History removes its section in one reload without shifting a visible Upcoming song");

    NSInteger upcoming = table.numberOfSections - 1;
    check(fabs(controlsYInViewport(list)) < 1 &&
          !table.tracking && !table.dragging && !table.decelerating, @"the next drop starts off rest with scrolling idle");
    loads = queueReloads;
    queueDrop(list, row(upcoming, 6), row(upcoming, 7));
    QueueTrack *changed = song(@"new-current", @"New current");
    [changed setValue:@"spotify:track:new-current" forKey:@"URI"];
    [state setValue:changed forKey:@"track"];
    [state setValue:next.reverseObjectEnumerator.allObjects forKey:@"future"];
    player.currentQueue.track = changed;
    report(state.queueRevision);
    check(queueReloads == loads, @"the new playing song waits for the deferred end");
    drainMainQueue();
    check(fabs(controlsYInViewport(list)) < 1 && player.moves == moves + 3,
          @"the deferred track change keeps the scrolled list off rest without another write");
    [list goToRest];
    [table layoutIfNeeded];
    check([renderedTitle(table, row(upcoming, 0)) isEqual:@"Upcoming 49"] &&
          [renderedTitle(table, row(upcoming, 1)) isEqual:@"Upcoming 48"],
          @"the new playing song renders its state-reported Upcoming order");
    dropRow(list, row(upcoming, 0), row(upcoming, 1));
    check(player.moves == moves + 3, @"a new playing song cannot authorize a second write on the submitted revision");

    [state setValue:current forKey:@"track"];
    [state setValue:next forKey:@"future"];
    player.currentQueue.track = current;
    player.currentQueue.nextTracks = next;
    player.currentQueue.prevTracks = past;
    report(@"submitted-restored");
    table.contentOffset = CGPointMake(0, y);
    [table layoutIfNeeded];
}

static void checkNoLiftMoves(SGRPlayerQueueController *list, NSIndexPath *from, NSIndexPath *to) {
    UITableView *table = list.tableView;
    NSUInteger loads = queueReloads, reads = player.fetches, moves = player.moves;
    [list tableView:table moveRowAtIndexPath:to toIndexPath:from];
    check(queueReloads == loads, @"a visible no-lift callback defers its reload");
    drainMainQueue();
    check(queueReloads == loads + 1 && player.fetches == reads && player.moves == moves,
          @"a visible no-lift move reloads once without reading or writing the queue");

    for (NSNumber *hiddenAtDelivery in @[@YES, @NO]) {
        [table layoutIfNeeded];
        check([renderedTitle(table, to) isEqual:@"Upcoming 6"],
              [NSString stringWithFormat:@"the pending move shows its optimistic destination before the no-lift callback (%@, %@, offset %.0f)",
               renderedTitle(table, from), renderedTitle(table, to), table.contentOffset.y]);
        [UIView performWithoutAnimation:^{
            [table moveRowAtIndexPath:to toIndexPath:from];
            [table layoutIfNeeded];
        }];
        check([renderedTitle(table, from) isEqual:@"Upcoming 6"],
              [NSString stringWithFormat:@"UIKit moved the submitted row away from its optimistic destination (%@, %@)",
               renderedTitle(table, from), renderedTitle(table, to)]);
        loads = queueReloads;
        reads = player.fetches;
        if (hiddenAtDelivery.boolValue) [list viewDidDisappear:NO];
        [list tableView:table moveRowAtIndexPath:to toIndexPath:from];
        if (!hiddenAtDelivery.boolValue) {
            [list viewDidDisappear:NO];
            drainMainQueue();
            check(queueReloads == loads && player.fetches == reads && player.moves == moves,
                  @"a visible no-lift callback hidden before its reload does no work before appearance");
        }
        [list viewDidAppear:NO];
        check([renderedTitle(table, from) isEqual:@"Upcoming 7"] && [renderedTitle(table, to) isEqual:@"Upcoming 6"],
              @"same-revision appearance restores the optimistic order after UIKit moved a row without a lift");
        loads = queueReloads;
        drainMainQueue();
        check(queueReloads == loads && player.moves == moves,
              @"a no-lift move delivered while hidden leaves no reload queued past appearance");
    }

    [list tableView:table moveRowAtIndexPath:from toIndexPath:to];
    [list tableView:table willBeginReorderingRowAtIndexPath:from];
    [list viewWillDisappear:NO];
    [list viewDidAppear:NO];
    loads = queueReloads;
    drainMainQueue();
    check(queueReloads == loads, @"a queued no-lift reload cannot outlive a newer drag and its appearance resync");
}

static void checkDropHandoff(SGRPlayerQueueController *list, NSIndexPath *from, NSIndexPath *to) {
    UITableView *table = list.tableView;
    Class original = object_setClass(table, CountedQueueTable.class);
    checkSubmittedReports(list, from, to);
    NSIndexPath *other = row(from.section, from.row + 2);
    CGFloat y = table.contentOffset.y;
    NSUInteger loads = queueReloads, reads = player.fetches, moves = player.moves;
    [list tableView:table willBeginReorderingRowAtIndexPath:other];
    [list tableView:table didEndReorderingRowAtIndexPath:other];
    [list tableView:table willBeginReorderingRowAtIndexPath:from];
    check(queueReloads == loads, @"acquiring another grip does not reload its cell");
    [list tableView:table didEndReorderingRowAtIndexPath:other];
    [list tableView:table didCancelReorderingRowAtIndexPath:other];
    drainMainQueue();
    [list tableView:table moveRowAtIndexPath:from toIndexPath:to];
    check(player.moves == moves + 1, @"a queued end and late duplicate terminals for A leave B able to submit");
    [list tableView:table didEndReorderingRowAtIndexPath:to];
    [list tableView:table didEndReorderingRowAtIndexPath:to];
    until(@"drag B finished", ^BOOL { return ![[list valueForKey:@"reordering"] boolValue]; });
    UIListContentConfiguration *shown = (id)[table cellForRowAtIndexPath:to].contentConfiguration;
    check(queueReloads == loads + 1 && [shown.text isEqual:@"Upcoming 6"] && table.contentOffset.y == y &&
          player.fetches == reads && [list valueForKey:@"submittedKey"] && ![list valueForKey:@"snapshot"],
          @"a matching drop rebuilds the displayed destination once at the same offset without a read or write base");

    report(@"handoff-clamp");
    [list tableView:table willBeginReorderingRowAtIndexPath:from];
    [list tableView:table moveRowAtIndexPath:from toIndexPath:to];
    CGFloat bottom = table.contentSize.height + table.adjustedContentInset.bottom - table.bounds.size.height;
    table.contentOffset = CGPointMake(0, bottom + table.rowHeight);
    [list tableView:table didEndReorderingRowAtIndexPath:to];
    until(@"overscrolled drop finished", ^BOOL { return ![[list valueForKey:@"reordering"] boolValue]; });
    check(table.contentOffset.y == bottom, @"an overscrolled drop clamps to the bottom of the queue");
    table.contentOffset = CGPointMake(0, y);
    report(@"handoff-disappear");
    for (NSNumber *send in @[@NO, @YES]) {
        [list tableView:table willBeginReorderingRowAtIndexPath:from];
        if (send.boolValue) [list tableView:table moveRowAtIndexPath:from toIndexPath:to];
        loads = queueReloads;
        reads = player.fetches;
        [list viewWillDisappear:NO];
        check(queueReloads == loads && player.fetches == reads && ![list valueForKey:@"lifted"],
              send.boolValue ? @"leaving after submission releases the lift without reloading or fetching"
                             : @"leaving before submission releases the lift without reloading or fetching");
        NSArray *next = player.currentQueue.nextTracks;
        if (send.boolValue) {
            [list viewIsAppearing:NO];
        } else {
            player.currentQueue.nextTracks = next.reverseObjectEnumerator.allObjects;
            state.queueRevision = @"disappeared-latest";
            moves = player.moves;
            [list tableView:table moveRowAtIndexPath:from toIndexPath:to];
            drainMainQueue();
            check(table.window && queueReloads == loads && player.fetches == reads && player.moves == moves,
                  @"a late move on the disappeared, still-attached table does not reload, fetch or write");
            [list viewDidAppear:NO];
            check([renderedTitle(table, from) isEqual:@"Upcoming 43"] && [list tableView:table canMoveRowAtIndexPath:from],
                  @"viewDidAppear alone renders Spotify's latest editable queue after disappearance mid-lift");
        }
        check(queueReloads > loads && player.fetches > reads, @"the deferred disappearance sync runs on appearance");
        if (!send.boolValue) {
            player.currentQueue.nextTracks = next;
            report(@"handoff-visible");
        }
    }
    checkNoLiftMoves(list, from, to);
    object_setClass(table, original);
}

static void searchQueue(SGRPlayerQueueController *list, NSString *text) {
    UISearchTextField *field = [list valueForKey:@"search"];
    HARNESS_CHECK(field.window);
    field.text = text;
    [field sendActionsForControlEvents:UIControlEventEditingChanged];
    [list.tableView layoutIfNeeded];
}

static void checkFilteredReplay(SGRPlayerQueueController *list) {
    QueueState *savedState = state;
    QueuePlayer *savedPlayer = player;
    BOOL savedMotion = reduceMotion;
    reduceMotion = YES;
    state = [QueueState new];
    player = [QueuePlayer new];
    player.currentQueue = [QueueSnapshot new];
    QueueTrack *older = song(@"a1", @"Earlier copy"), *carried = song(@"a2", @"Carried copy");
    QueueTrack *now = song(@"other", @"Different song");
    [now setValue:@"spotify:track:other" forKey:@"URI"];
    player.currentQueue.track = carried;
    player.currentQueue.nextTracks = @[now];
    [state setValue:carried forKey:@"track"];
    state.queueRevision = @"before-replay";
    [list playerStateDidReport:state];
    [list tableView:list.tableView didSelectRowAtIndexPath:row(list.tableView.numberOfSections - 1, 0)];
    QueueTrack *forward = song(@"a2", @"Carried copy");
    player.currentQueue.prevTracks = @[older];
    player.currentQueue.nextTracks = @[forward];
    [state setValue:now forKey:@"track"];
    state.queueRevision = @"replay";
    [list playerStateDidReport:state];
    searchQueue(list, @"carried");
    HARNESS_CHECK([list trackAt:row(0, 0)] == carried);
    [list tableView:list.tableView didSelectRowAtIndexPath:row(0, 0)];
    check(player.skippedTo == forward && !player.rewoundTo,
          @"filtered carried History skips to its exact future UID before an earlier duplicate URI");
    state = savedState;
    player = savedPlayer;
    reduceMotion = savedMotion;
}

static UIAction *sleepChoice(UIMenu *menu, NSString *title) {
    for (UIMenuElement *item in menu.children) {
        if ([item isKindOfClass:UIMenu.class]) {
            UIAction *found = sleepChoice((UIMenu *)item, title);
            if (found) return found;
        } else if ([item.title isEqual:title]) return (UIAction *)item;
    }
    return nil;
}

static void checkSleepMenu(UIControl *toggle) {
    UIMenu *(^menu)(void) = [toggle valueForKey:@"menu"];
    check(!sleepChoice(menu(), @"+15 min"), @"Off has no extension");
    [toggle sendAction:sleepChoice(menu(), @"30 min")];
    UIMenu *timed = menu();
    UIAction *extend = sleepChoice(timed, @"+15 min");
    NSDate *original = sleepEnd;
    NSDateFormatter *clock = [NSDateFormatter new];
    clock.timeStyle = NSDateFormatterShortStyle;
    check(extend && [timed.title hasSuffix:@" left"] &&
          [extend.subtitle isEqual:[@"Stops at " stringByAppendingString:[clock stringFromDate:original]]],
          @"Timed menu shows remaining time and the local stop time");
    [toggle sendAction:extend];
    check([sleepEnd timeIntervalSinceDate:original] == 900 && [toggle.accessibilityValue isEqual:@"On"],
          @"Extend adds 15 minutes to the existing deadline");
    UIMenu *extended = menu();
    [toggle sendAction:sleepChoice(extended, @"Off")];
    check(sleepMode == SGSleepTimerOff && [toggle.accessibilityValue isEqual:@"Off"], @"Off cancels and refreshes the toggle");
    [toggle sendAction:sleepChoice(extended, @"+15 min")];
    check(sleepMode == SGSleepTimerOff, @"Canceled timer cannot be restarted by extension");

    SGSetSleepTimer(SGSleepTimerAtTime, 600);
    timed = menu();
    sleepEnd = NSDate.distantPast;
    NSUInteger revision = sleepRevision;
    [toggle sendAction:sleepChoice(timed, @"+15 min")];
    [toggle sendAction:sleepChoice(timed, @"30 min")];
    check(sleepRevision == revision, @"Past deadline refuses both extension and preset before expiry callback");

    SGSetSleepTimer(SGSleepTimerAtTime, 600);
    timed = menu();
    SGSetSleepTimer(SGSleepTimerEndOfTrack, 0);
    toggle.accessibilityValue = @"Off";
    [toggle sendAction:sleepChoice(timed, @"+15 min")];
    check(sleepMode == SGSleepTimerEndOfTrack && !sleepChoice(menu(), @"+15 min") && [toggle.accessibilityValue isEqual:@"On"],
          @"Stale extension refreshes the toggle without converting End of Song");
    SGSetSleepTimer(SGSleepTimerAtTime, 600);
    timed = menu();
    SGSetSleepTimer(SGSleepTimerAtTime, 600);
    revision = sleepRevision;
    [toggle sendAction:sleepChoice(timed, @"+15 min")];
    [toggle sendAction:sleepChoice(timed, @"End of Album or Playlist")];
    [toggle sendAction:sleepChoice(timed, @"Off")];
    check(sleepRevision == revision, @"Old menu cannot extend, replace or cancel a replacement timed run");
    [toggle sendAction:sleepChoice(menu(), @"Off")];
}

static void checkSearch(UIView *host) {
    UIViewController *page = SGRPlayerQueuePage();
    check([page.view conformsToProtocol:@protocol(SGLyricsPiPPinchExcluded)], @"embedded queue page excludes player pinch");
    page.view.frame = host.bounds;
    [host addSubview:page.view];
    SGRPlayerQueuePageConfigure(page, queueHeadHeight, nil);
    [page.view layoutIfNeeded];
    SGRPlayerQueueController *music = (id)page.childViewControllers.firstObject;
    music.traitOverrides.displayScale = 2;
    UIView *bar = [music valueForKey:@"searchBar"];
    CGFloat fullHeight = CGRectGetHeight(page.view.bounds);
    check(CGRectGetMaxY(bar.frame) == fullHeight && CGRectGetHeight(music.tableView.bounds) == CGRectGetMinY(bar.frame),
          @"the list reaches the search bar before any keyboard frame is available");
    CGRect keyboard = [page.view convertRect:CGRectMake(0, fullHeight - 120, page.view.bounds.size.width, 120)
                           toCoordinateSpace:page.view.window.screen.coordinateSpace];
    [NSNotificationCenter.defaultCenter postNotificationName:UIKeyboardWillChangeFrameNotification object:page.view.window.screen
        userInfo:@{UIKeyboardFrameEndUserInfoKey:[NSValue valueWithCGRect:keyboard]}];
    check(fabs(CGRectGetMaxY(bar.frame) - (fullHeight - 120)) < 1 && CGRectGetHeight(music.tableView.bounds) == CGRectGetMinY(bar.frame),
          @"a keyboard frame in screen coordinates leaves the search bar above it and the list above the bar");
    [NSNotificationCenter.defaultCenter postNotificationName:UIKeyboardWillHideNotification object:page.view.window.screen];
    check(CGRectGetMaxY(bar.frame) == fullHeight, @"keyboard dismissal restores the full page");
    SGRPlayerQueueController *side = (id)SGRPlayerQueueList();
    check([side.view conformsToProtocol:@protocol(SGLyricsPiPPinchExcluded)], @"side queue list excludes player pinch");
    side.view.frame = CGRectMake(0, 0, 320, 360);
    side.traitOverrides.displayScale = 2;
    [host addSubview:side.view];
    check(CGColorGetAlpha(side.tableView.backgroundColor.CGColor) == 0 && !side.tableView.backgroundView,
          @"the embedded queue keeps the player background");
    QueueSnapshot *original = player.currentQueue;
    player.currentQueue = [original copy];
    QueueTrack *match = song(@"match", @"Café 밤하늘 🌙");
    [match setValue:@"Björk 서울" forKey:@"artistName"];
    NSMutableArray *songs = [original.nextTracks mutableCopy];
    songs[12] = match;
    player.currentQueue.nextTracks = songs;
    report(@"search");
    void (^style)(NSInteger) = ^(NSInteger value) {
        searchStyle = value;
        [NSNotificationCenter.defaultCenter postNotificationName:SGRPlayerElementChanged object:SGRKeyQueueSearchStyle];
        [page.view layoutIfNeeded];
        [side.view layoutIfNeeded];
    };
    UIView *strip = [side valueForKey:@"searchBar"];
    UITextBorderStyle initialBorder = ((UISearchTextField *)[music valueForKey:@"search"]).borderStyle;
    for (UIView *search in @[bar, strip]) {
        check([search.subviews.firstObject isKindOfClass:UIVisualEffectView.class] == !UIAccessibilityIsReduceTransparencyEnabled(),
              @"default search material respects Reduce Transparency");
    }
    void (^checkInk)(UIUserInterfaceStyle, UIColor *, UIColor *) = ^(UIUserInterfaceStyle appearance, UIColor *primary, UIColor *secondary) {
        for (SGRPlayerQueueController *list in @[side, music]) {
            UISearchTextField *field = [list valueForKey:@"search"];
            UIButton *jump = [list valueForKey:@"jump"];
            UIColor *placeholder = [field.attributedPlaceholder attribute:NSForegroundColorAttributeName atIndex:0 effectiveRange:nil];
            check(field.traitCollection.userInterfaceStyle == appearance, @"search clear button follows its surface appearance");
            check([field.textColor isEqual:primary] &&
                  [field.tintColor isEqual:primary] && [jump.tintColor isEqual:primary] &&
                  [placeholder isEqual:secondary] && [field.leftView.tintColor isEqual:secondary],
                  @"queue search text, cursor, controls and placeholder contrast with their surface");
        }
    };
    playerPalette = [QueuePlayerPalette new];
    playerPalette.style = UIUserInterfaceStyleLight;
    playerPalette.primary = UIColor.blackColor;
    playerPalette.secondary = UIColor.darkGrayColor;
    style(1);
    checkInk(UIUserInterfaceStyleLight, UIColor.blackColor, UIColor.darkGrayColor);
    for (SGRPlayerQueueController *list in @[side, music]) {
        UISearchTextField *field = [list valueForKey:@"search"];
        UIView *search = field.superview;
        check(![search.subviews.firstObject isKindOfClass:UIVisualEffectView.class] && CGColorGetAlpha(search.backgroundColor.CGColor) == 0 &&
              CGColorGetAlpha(field.backgroundColor.CGColor) == 0 && field.borderStyle == UITextBorderStyleNone &&
              field.placeholder.length && field.leftView && field.clearButtonMode == UITextFieldViewModeAlways,
              @"No Glass leaves only the search controls without a strip or field border");
        [field layoutIfNeeded];
        HARNESS_CHECK(!CGRectIsEmpty(field.bounds));
        uint8_t alpha = 0;
        CGContextRef sample = CGBitmapContextCreate(&alpha, 1, 1, 8, 1, NULL, (CGBitmapInfo)kCGImageAlphaOnly);
        CGContextTranslateCTM(sample, -CGRectGetMidX(field.bounds), -2);
        [field.layer renderInContext:sample];
        CGContextRelease(sample);
        check(!alpha, @"UIKit draws no search pill above the placeholder");
        UITableView *table = list.tableView;
        [table layoutIfNeeded];
        UIButton *jump = [list valueForKey:@"jump"];
        HARNESS_CHECK(jump.window);
        for (NSNumber *history in @[@YES, @NO]) {
            table.contentOffset = CGPointMake(0, history.boolValue ? -table.adjustedContentInset.top : table.contentSize.height - table.bounds.size.height);
            [table layoutIfNeeded];
            check(!jump.hidden, @"the jump button is available in History and deep in Up Next");
            if (list == side && !history.boolValue) {
                UIView *strip = jump.superview;
                strip.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
                table.contentOffset = CGPointMake(0, table.contentOffset.y - 100);
                [table layoutIfNeeded];
                check(CGRectGetMaxX(jump.frame) <= CGRectGetMinX(field.frame), @"RTL places jump left of search");
                BOOL clipped = NO;
                for (UITableViewCell *cell in table.visibleCells) {
                    if (CGRectIntersectsRect(strip.frame, [cell convertRect:cell.bounds toView:table])) {
                        clipped = cell.layer.mask != nil;
                        break;
                    }
                }
                check(clipped, @"scrolled queue rows are clipped behind bare search");
                for (UIView *control in @[field, jump]) {
                    CGPoint center = [strip convertPoint:control.center toView:table];
                    UIView *hit = [table hitTest:center withEvent:nil];
                    check([hit isDescendantOfView:control], @"scrolled rows cannot take taps from search or jump");
                }
            }
            HARNESS_CHECK([field becomeFirstResponder] && field.isFirstResponder);
            [jump sendActionsForControlEvents:UIControlEventTouchUpInside];
            [table layoutIfNeeded];
            check(!field.isFirstResponder && jump.hidden && (list == music ? fabs(table.contentOffset.y - [list restOffset]) < 1 :
                  [table cellForRowAtIndexPath:row(1,0)] != nil), @"jump restores the active queue position");
        }
        searchQueue(list, @"upCOMING");
        NSIndexPath *first = row(table.numberOfSections - 1, 0);
        check([table numberOfRowsInSection:first.section] == 49 && ![list tableView:table canMoveRowAtIndexPath:first],
              @"case-insensitive results never expose a movable subset");
        for (NSString *text in @[@"CAFE", @"bjOrK", @"서울", @"밤하늘 🌙"]) {
            searchQueue(list, text);
            check([table numberOfRowsInSection:first.section] == 1 && [list trackAt:first] == match,
                  @"title and artist searches preserve Unicode and match without accents");
        }
        [list tableView:table didSelectRowAtIndexPath:first];
        check(player.currentQueue.track == match, @"a filtered tap skips to the exact duplicate URI occurrence");
        player.currentQueue.track = original.track;
        HARNESS_CHECK([field becomeFirstResponder] && field.isFirstResponder);
        searchQueue(list, @"unmatched");
        check(labelIn(list == music ? table.tableFooterView : table.backgroundView, @"No matching tracks.") != nil,
              @"a search miss shows a specific empty message");
        searchQueue(list, @"");
        NSIndexPath *restored = row(2, 12);
        check(field.isFirstResponder && [list trackAt:restored] == match && jump.hidden &&
              [list tableView:table canMoveRowAtIndexPath:restored] == (list == music),
              @"clearing search returns to current and restores the original grips");
        [field insertText:@"z"];
        check(jump.hidden == NO && [field.text isEqual:@"z"], @"typing resumes after clearing");
        [field deleteBackward];
        [table layoutIfNeeded];
        check(field.isFirstResponder && !field.text.length && jump.hidden && [list trackAt:restored] == match,
              @"deleting the last character keeps search focused at rest");
        [field insertText:@"Café"];
        check([list trackAt:row(table.numberOfSections - 1, 0)] == match, @"typing resumes after backspace");
        [jump sendActionsForControlEvents:UIControlEventTouchUpInside];
        [table layoutIfNeeded];
        check(!field.isFirstResponder && !field.text.length && jump.hidden && [list trackAt:restored] == match,
              @"filtered jump dismisses editing and restores the full queue");
    }
    for (SGRPlayerQueueController *list in @[side, music]) searchQueue(list, @"unmatched");
    UISearchTextField *editor = [music valueForKey:@"search"];
    HARNESS_CHECK(editor.window && [editor becomeFirstResponder] && editor.isFirstResponder);
    playerPalette.style = UIUserInterfaceStyleDark;
    playerPalette.primary = UIColor.yellowColor;
    playerPalette.secondary = UIColor.lightGrayColor;
    [NSNotificationCenter.defaultCenter postNotificationName:SGPageThemeDidChange object:nil];
    [page.view layoutIfNeeded];
    [side.view layoutIfNeeded];
    checkInk(UIUserInterfaceStyleDark, UIColor.yellowColor, UIColor.lightGrayColor);
    for (SGRPlayerQueueController *list in @[side, music]) {
        UISearchTextField *field = [list valueForKey:@"search"];
        check([field.text isEqual:@"unmatched"] &&
              [[field.attributedText attribute:NSForegroundColorAttributeName atIndex:0 effectiveRange:nil] isEqual:UIColor.yellowColor],
              @"live player theme recolors existing search text without clearing the query");
    }
    check(editor.isFirstResponder, @"live theme changes preserve search focus");
    style(0);
    checkInk(UIUserInterfaceStyleDark, UIColor.whiteColor, SGRStockSecondary());
    style(1);
    checkInk(UIUserInterfaceStyleDark, UIColor.yellowColor, UIColor.lightGrayColor);
    style(2);
    playerPalette = nil;
    check(!editor.isFirstResponder && !editor.isEditing, @"hiding an active queue search closes editing");
    check(bar.hidden && strip.hidden && CGRectGetHeight(music.tableView.bounds) == fullHeight &&
          !side.tableView.contentInset.top && !side.tableView.verticalScrollIndicatorInsets.top,
          @"hidden search releases both list reservations");
    for (SGRPlayerQueueController *list in @[side, music]) {
        UISearchTextField *field = [list valueForKey:@"search"];
        check(!field.text.length && !field.isFirstResponder && [list trackAt:row(2, 12)] == match &&
              field.superview.accessibilityElementsHidden, @"hidden search exits filtering and VoiceOver");
        check(![field becomeFirstResponder] && !field.isFirstResponder, @"hidden search rejects focus restoration");
    }
    style(-1);
    check(!bar.hidden && !strip.hidden && side.tableView.contentInset.top == 48 &&
          CGRectGetHeight(music.tableView.bounds) == fullHeight - 48, @"invalid style restores default search layout");
    style(0);
    for (SGRPlayerQueueController *list in @[side, music]) {
        UISearchTextField *field = [list valueForKey:@"search"];
        BOOL reduced = UIAccessibilityIsReduceTransparencyEnabled();
        check(field.borderStyle == initialBorder && CGColorGetAlpha(field.backgroundColor.CGColor) > 0 &&
              [field.superview.subviews.firstObject isKindOfClass:UIVisualEffectView.class] == !reduced &&
              CGColorGetAlpha(field.superview.backgroundColor.CGColor) == (reduced ? 1 : 0),
              @"restoring Glass brings back search chrome and the appropriate material");
    }
    check([editor becomeFirstResponder] && editor.isFirstResponder && !editor.text.length,
          @"restored search accepts focus with a clean field");
    [editor insertText:@"Café"];
    check([music trackAt:row(music.tableView.numberOfSections - 1, 0)] == match,
          @"typing filters the queue after restoring search");
    [[music valueForKey:@"jump"] sendActionsForControlEvents:UIControlEventTouchUpInside];
    check(!editor.isFirstResponder && !editor.text.length && [music trackAt:row(2, 12)] == match,
          @"jump ends restored editing and removes the filter");
    [side.view removeFromSuperview];
    checkFilteredReplay(music);
    [page.view removeFromSuperview];
    player.currentQueue = original;
    report(@"search-end");
}

static void checkDragReports(SGRPlayerQueueController *list, NSIndexPath *from, NSIndexPath *to) {
    UITableView *table = list.tableView;
    Class originalClass = object_setClass(table, CountedQueueTable.class);
    QueueSnapshot *original = player.currentQueue;
    NSArray *next = original.nextTracks;
    CGFloat y = table.contentOffset.y;
    NSUInteger loads = queueReloads, moves = player.moves;
    [list tableView:table willBeginReorderingRowAtIndexPath:from];
    player.currentQueue = [original copy];
    player.currentQueue.nextTracks = @[];
    report(@"drag-intermediate");
    QueueTrack *fresh = song(@"Upcoming 6", @"Updated");
    NSMutableArray *updated = [next mutableCopy];
    updated[6] = fresh;
    [updated insertObject:song(@"inserted", @"Inserted") atIndex:0];
    player.currentQueue.nextTracks = updated;
    report(@"drag-latest");
    check(queueReloads == loads && table.contentOffset.y == y && [list trackAt:from] == next[6] &&
          [list valueForKey:@"snapshot"] == original, @"reports freeze the lifted occurrence, viewport and write base");
    [list tableView:table moveRowAtIndexPath:from toIndexPath:to];
    [list tableView:table didEndReorderingRowAtIndexPath:to];
    drainMainQueue();
    [updated exchangeObjectAtIndex:7 withObjectAtIndex:8];
    check(player.moves == moves + 1 && [player.sentNextTracks isEqual:updated] &&
          [list trackAt:row(from.section, 8)] == fresh && queueReloads == loads + 1,
          @"drop moves the refreshed occurrence against the latest neighbor without losing the new head or unseen tail");
    player.currentQueue = original;
    report(@"drag-restored");
    [list tableView:table willBeginReorderingRowAtIndexPath:from];
    report(@"pending-read");
    player.delayFetch = YES;
    [list tableView:table moveRowAtIndexPath:from toIndexPath:to];
    [list tableView:table didEndReorderingRowAtIndexPath:to];
    drainMainQueue();
    HARNESS_CHECK(player.reply);
    check([renderedTitle(table, from) isEqual:@"Upcoming 7"] && [renderedTitle(table, to) isEqual:@"Upcoming 6"] &&
          player.moves == moves + 1, @"the dropped destination stays rendered while waiting for the new write base");
    player.delayFetch = NO;
    player.reply(original);
    player.reply = nil;
    check(player.moves == moves + 2 && [list trackAt:to] == next[6] &&
          [renderedTitle(table, to) isEqual:@"Upcoming 6"],
          @"a compatible delayed authoritative read still applies the completed drag");
    report(@"drag-confirmed");
    player.delayFetch = YES;
    [list refreshQueue];
    [list tableView:table willBeginReorderingRowAtIndexPath:from];
    loads = queueReloads;
    QueueSnapshot *during = [original copy];
    during.nextTracks = updated;
    HARNESS_CHECK(player.reply);
    player.reply(during);
    player.reply = nil;
    player.delayFetch = NO;
    check([list trackAt:from] == next[6] && queueReloads == loads && [list valueForKey:@"snapshot"] == original,
          @"a read completing during a lift leaves the write base and rows untouched");
    [list tableView:table didCancelReorderingRowAtIndexPath:from];
    drainMainQueue();
    check(player.moves == moves + 2 && [list trackAt:row(from.section, 0)] == updated.firstObject &&
          [list valueForKey:@"snapshot"] == during, @"cancellation accepts the held snapshot without sending a move");
    report(@"drag-after-cancel");
    [list tableView:table willBeginReorderingRowAtIndexPath:from];
    id context = state.contextURI;
    [state setValue:@"spotify:album:other" forKey:@"contextURI"];
    report(@"changed-context");
    player.currentQueue = [original copy];
    player.currentQueue.nextTracks = updated;
    report(@"changed-latest");
    [list tableView:table moveRowAtIndexPath:from toIndexPath:to];
    [list tableView:table didEndReorderingRowAtIndexPath:to];
    drainMainQueue();
    check(player.moves == moves + 2 && [list trackAt:row(from.section, 0)] == updated.firstObject &&
          ![[list valueForKey:@"reordering"] boolValue], @"another context wins even when both dragged occurrences remain");
    [state setValue:context forKey:@"contextURI"];
    player.currentQueue = original;
    report(@"drag-reset");
    table.contentOffset = CGPointMake(0, y);
    object_setClass(table, originalClass);
}

static void checkQueueDrag(SGRPlayerQueueController *list, UIViewController *page, UIScrollView *outer, NSArray *past) {
    UITableView *table = list.tableView;
    until(@"previous drop finished", ^BOOL { return ![[list valueForKey:@"reordering"] boolValue]; });
    outer.frame = CGRectMake(0, 0, 320, 460);
    page.view.frame = outer.bounds;
    [page.view layoutIfNeeded];
    checkReadingPosition(list);
    NSMutableArray *next = [NSMutableArray array];
    for (NSInteger i = 0; i < 50; i++) {
        NSString *title = [NSString stringWithFormat:@"Upcoming %ld", (long)i];
        [next addObject:song(title, title)];
    }
    [state setValue:player.currentQueue.track forKey:@"track"];
    [state setValue:next forKey:@"future"];
    [next[8] setValue:@"spotify:track:without-art" forKey:@"URI"];
    [next[7] setValue:@"spotify:track:snapshot-art" forKey:@"URI"];
    for (QueueTrack *track in @[next[4], next[5]]) {
        track.UID = nil;
        [track setValue:@"spotify:track:ambiguous" forKey:@"URI"];
    }
    player.currentQueue.nextTracks = next;
    player.currentQueue.prevTracks = past;
    report(@"300");
    checkSearch(outer);
    NSInteger section = table.numberOfSections - 1;
    CGFloat rest = [list restOffset], shift = 320;
    table.contentOffset = CGPointMake(0, rest + shift);
    [table layoutIfNeeded];
    NSIndexPath *from = row(section, 6), *to = row(section, 7);
    checkDragReports(list, from, to);
    checkDropHandoff(list, from, to);
    report(@"300");
    [table layoutIfNeeded];
    UITableViewCell *lifted = [table cellForRowAtIndexPath:from];
    check(lifted && !table.dragInteractionEnabled && table.estimatedRowHeight == 0 && table.estimatedSectionHeaderHeight == 0,
          @"narrow queue uses measured heights and native editing grips");

    // Both cells have the same local frame. Only the one under the pin in TABLE coordinates should be clipped.
    UIView *wrapper = [[UIView alloc] initWithFrame:CGRectMake(0, table.contentOffset.y + 200, 100, 100)];
    UITableViewCell *probe = [[lifted.class alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"track"];
    probe.frame = CGRectMake(0, 0, 100, 56);
    [table addSubview:wrapper];
    [wrapper addSubview:probe];
    [list tableView:table willDisplayCell:probe forRowAtIndexPath:from];
    check(!probe.layer.mask, @"a row in a translated container stays visible below the pins");
    wrapper.frame = CGRectOffset(wrapper.frame, 0, -200);
    [list tableView:table willDisplayCell:probe forRowAtIndexPath:from];
    CALayer *cut = probe.layer.mask;
    ReuseTable *reuse = [ReuseTable new];
    reuse.reused = probe;
    [list tableView:reuse cellForRowAtIndexPath:to];
    check(cut && !probe.layer.mask, @"reconfiguring a reused row clears the queue's clipping mask");
    CALayer *other = [CAGradientLayer layer];
    probe.layer.mask = other;
    [list tableView:reuse cellForRowAtIndexPath:to];
    [list tableView:table willDisplayCell:probe forRowAtIndexPath:from];
    check(probe.layer.mask == other, @"reuse and pinning preserve another component's mask");
    [wrapper removeFromSuperview];

    NSIndexPath *noArt = row(section, 8);
    UIImage *(^thumbnail)(void) = ^UIImage *{
        return ((UIListContentConfiguration *)[table cellForRowAtIndexPath:noArt].contentConfiguration).image;
    };
    UIImage *placeholder = thumbnail();
    HARNESS_CHECK(placeholder);
    SGFixtureAlbum = @"spotify:album:0000000000000000000004";
    QueueTrack *snapshotRow = next[8], *pausedRow = song(snapshotRow.UID, snapshotRow.trackTitle);
    [pausedRow setValue:snapshotRow.URI forKey:@"URI"];
    [pausedRow setValue:@{@"album_uri":SGFixtureAlbum} forKey:@"metadata"];
    NSMutableArray *pausedNext = [next mutableCopy];
    pausedNext[8] = pausedRow;
    QueueTrack *ambiguous = song(nil, [next[5] trackTitle]);
    [ambiguous setValue:@"spotify:track:ambiguous" forKey:@"URI"];
    [ambiguous setValue:@{@"album_uri":SGFixtureAlbum} forKey:@"metadata"];
    pausedNext[5] = ambiguous;
    [state setValue:pausedNext forKey:@"future"];
    report(state.queueRevision);
    SGFixtureStill = [NSURL fileURLWithPath:@"/queue-lift.still.jpg"];
    SPTPlayerTrack *current = player.currentQueue.track;
    QueueTrack *unidentified = song(@"blank", @"Unidentified");
    [unidentified setValue:@"" forKey:@"URI"];
    player.currentQueue.track = unidentified;
    [state setValue:unidentified forKey:@"track"];
    @try {
        [NSNotificationCenter.defaultCenter postNotificationName:SGAlbumCoverChanged object:SGFixtureAlbum];
    } @catch (NSException *exception) {
        HARNESS_FAIL(@"empty occurrence interrupted thumbnail reconciliation: %@", exception.reason);
    }
    until(@"first still displays without another state report on the editable queue", ^BOOL { return thumbnail().isSymbolImage; });
    player.currentQueue.track = current;
    [state setValue:current forKey:@"track"];
    UITableViewCell *ambiguousCell = [list tableView:table cellForRowAtIndexPath:row(section, 5)];
    check(((UIListContentConfiguration *)ambiguousCell.contentConfiguration).image == fetchedCover,
          @"a late album on one of two UID-less duplicates does not replace the snapshot thumbnail");
    NSUInteger before = player.moves;
    lifted.layer.mask = cut;
    [list tableView:table willBeginReorderingRowAtIndexPath:from];
    table.contentOffset = CGPointMake(0, CGRectGetMinY([table rectForRowAtIndexPath:from]) - 1);
    UITableViewCell *cachedDuringLift = [list tableView:table cellForRowAtIndexPath:noArt];
    UITableViewCell *emptyDuringLift = [list tableView:table cellForRowAtIndexPath:to];
    check(((UIListContentConfiguration *)cachedDuringLift.contentConfiguration).image.isSymbolImage &&
          ((UIListContentConfiguration *)emptyDuringLift.contentConfiguration).image == placeholder,
          @"new cells during a lift draw the cached thumbnail or placeholder");
    [list tableView:table willDisplayCell:lifted forRowAtIndexPath:from];
    check(lifted.backgroundView && !lifted.layer.mask, @"a lifted row loses its clipping mask and stays unmasked");
    table.contentOffset = CGPointMake(0, rest + shift);
    UIImage *beforeRemoval = thumbnail();
    QueueTrack *reportedMove = song(((QueueTrack *)next[6]).UID, [next[6] trackTitle]);
    [reportedMove setValue:@{@"album_uri":SGFixtureAlbum} forKey:@"metadata"];
    pausedNext[6] = reportedMove;
    [state setValue:pausedNext forKey:@"future"];
    report(state.queueRevision);
    SGFixtureStill = nil;
    [NSNotificationCenter.defaultCenter postNotificationName:SGAlbumCoverChanged object:nil userInfo:@{SGAlbumCoverChangedURIsKey:@[SGFixtureAlbum]}];
    check(thumbnail() == beforeRemoval, @"late metadata and Remove All leave the lifted thumbnails untouched until drop");
    id writeBase = [list valueForKey:@"snapshot"];
    NSUInteger reads = player.fetches;
    [state setValue:[next subarrayWithRange:NSMakeRange(0, 10)] forKey:@"reverse"];
    // A fresh state instance for the same queue occurrence carries new metadata.
    QueueTrack *changed = song(((QueueTrack *)next[6]).UID, [next[6] trackTitle]);
    [changed setValue:@{@"is_explicit": @"true"} forKey:@"metadata"];
    NSMutableArray *reportedNext = [next mutableCopy];
    reportedNext[6] = changed;
    [state setValue:reportedNext forKey:@"future"];
    metadataReads = 0;
    report(state.queueRevision);
    check(!metadataReads && player.fetches == reads && [list valueForKey:@"snapshot"] == writeBase,
          @"a same-revision tick reads no badge metadata for current, 50 upcoming or 10 past tracks");
    badgeStyle = SGRExplicitBadgeE;
    [NSNotificationCenter.defaultCenter postNotificationName:SGRExplicitBadgeDidChangeNotification object:nil];
    check([list valueForKey:@"snapshot"] == writeBase && ![list valueForKey:@"heldShow"] && player.fetches == reads,
          @"badge-only state changes preserve the lifted queue's snapshot and pending move");
    SGFixtureAlbum = @"spotify:album:0000000000000000000004";
    SGFixtureStill = [NSURL fileURLWithPath:@"/queue-lift.still.jpg"];
    [next[6] setValue:@{@"album_uri":SGFixtureAlbum} forKey:@"metadata"];
    report(state.queueRevision);
    check([list valueForKey:@"snapshot"] == writeBase && ![list valueForKey:@"heldShow"] && player.fetches == reads,
          @"cover-only state changes during a lift preserve the lifted queue's snapshot and pending move");
    [next[6] setValue:@{} forKey:@"metadata"];
    SGFixtureStill = nil;
    SGFixtureAlbum = nil;
    [list tableView:table moveRowAtIndexPath:from toIndexPath:to];
    UITableViewCell *afterMove = [list tableView:table cellForRowAtIndexPath:from];
    check(((UIListContentConfiguration *)afterMove.contentConfiguration).image == placeholder,
          @"a cell dequeued before drop finishes never shows the previous occupant's cached cover");
    [list tableView:table didEndReorderingRowAtIndexPath:to];
    check(player.moves == before + 1 && player.sentNextTracks[7] == next[6],
          @"a drop after the badge change submits the original Spotify occurrence");
    badgeStyle = SGRExplicitBadgeSpotify;
    [NSNotificationCenter.defaultCenter postNotificationName:SGRExplicitBadgeDidChangeNotification object:nil];
    [state setValue:nil forKey:@"reverse"];
    [state setValue:next forKey:@"future"];
    until(@"optimistic drop finished", ^BOOL { return ![[list valueForKey:@"reordering"] boolValue]; });
    check(thumbnail() == placeholder, @"dropping restores the placeholder after removing a cover during the drag");
    check(player.moves == before + 1 && [list trackAt:to] == next[6] && [list trackAt:from] == next[7] &&
          fabs(table.contentOffset.y - rest - shift) < 1 && [list tableView:table numberOfRowsInSection:0] == 10,
          @"the scrolled queue keeps its dropped order, viewport and History before Spotify acknowledges the move");

    player.delayFetch = YES;
    advanceQueueClock(1);
    HARNESS_CHECK(player.reply);
    player.reply(player.currentQueue);
    player.reply = nil;
    dropRow(list, from, to);
    check(player.moves == before + 1 && [list trackAt:to] == next[6],
          @"an old queue fetched before the new revision cannot undo the move or authorize a second submission");
    state.queueRevision = @"301";
    [list playerStateDidReport:state];
    [list tableView:table willBeginReorderingRowAtIndexPath:from];
    [list tableView:table moveRowAtIndexPath:from toIndexPath:to];
    [list tableView:table didCancelReorderingRowAtIndexPath:from];
    until(@"unconfirmed second lift cancelled", ^BOOL { return ![[list valueForKey:@"reordering"] boolValue]; });
    check(player.reply && player.moves == before + 1 && [list trackAt:to] == next[6] &&
          [list tableView:table numberOfRowsInSection:0] == 10 && [list tableView:table canMoveRowAtIndexPath:from],
          @"a report with empty reverse keeps History and grips while a second drag cannot submit the old revision");
    player.currentQueue.nextTracks = player.sentNextTracks;
    player.currentQueue.prevTracks = [past subarrayWithRange:NSMakeRange(0, 4)];
    player.delayFetch = NO;
    player.reply(player.currentQueue);
    player.reply = nil;
    check([list restOffset] < rest && fabs(table.contentOffset.y - [list restOffset] - shift) < 1 &&
          [list trackAt:to] == next[6], @"a shorter fetched History keeps the same upcoming songs under the viewport");
    SGFixtureAlbum = @"spotify:album:0000000000000000000005";
    SGFixtureStill = [NSURL fileURLWithPath:@"/queue-prelift.still.jpg"];
    NSMutableArray *fresh = [player.currentQueue.nextTracks mutableCopy];
    QueueTrack *base = fresh[from.row], *late = song(base.UID, base.trackTitle);
    [late setValue:base.URI forKey:@"URI"];
    [base setValue:@{@"image_url":@"spotify:image:snapshot"} forKey:@"metadata"];
    [late setValue:@{@"album_uri":SGFixtureAlbum} forKey:@"metadata"];
    fresh[from.row] = late;
    [state setValue:fresh forKey:@"future"];
    [state setValue:player.currentQueue.prevTracks forKey:@"reverse"];
    report(state.queueRevision);
    until(@"fresh state metadata supplies the editable row's artwork", ^BOOL {
        return ((UIListContentConfiguration *)[table cellForRowAtIndexPath:from].contentConfiguration).image.isSymbolImage;
    });
    SGFixtureStill = nil;
    [NSNotificationCenter.defaultCenter postNotificationName:SGAlbumCoverChanged object:SGFixtureAlbum];
    until(@"removing the choice fetches the snapshot's Spotify thumbnail", ^BOOL {
        return ((UIListContentConfiguration *)[table cellForRowAtIndexPath:from].contentConfiguration).image == fetchedCover;
    });
    [list tableView:table willBeginReorderingRowAtIndexPath:from];
    [list tableView:table moveRowAtIndexPath:from toIndexPath:to];
    [list tableView:table didEndReorderingRowAtIndexPath:to];
    until(@"confirmed second lift finished", ^BOOL { return ![[list valueForKey:@"reordering"] boolValue]; });
    check(player.moves == before + 2 && [player.sentNextTracks isEqual:next] && player.sentNextTracks[to.row] == base,
          @"a pre-lift cover refresh still submits the snapshot's exact Spotify occurrences");
    SGFixtureStill = nil;
    SGFixtureAlbum = nil;
    [state setValue:next forKey:@"future"];
    player.currentQueue.nextTracks = player.sentNextTracks;
    report(@"302");

    historyPreference = @NO;
    report(@"302");
    check(table.numberOfSections == 2 && screen.tableView.numberOfSections == 2 &&
          [[screen tableView:screen.tableView titleForHeaderInSection:0] isEqual:@"Now Playing"],
          @"turning off History removes its section from the Music and sheet lists on the same revision");
    historyPreference = @YES;
    report(@"302");
    check(table.numberOfSections == 3 && screen.tableView.numberOfSections == 3 &&
          [list tableView:table numberOfRowsInSection:0] == 4 && titles(0).count == 4,
          @"turning History on restores the cached tracks to both lists");

    [list tableView:table willBeginReorderingRowAtIndexPath:from];
    NSArray *replacement = next.reverseObjectEnumerator.allObjects;
    [state setValue:replacement forKey:@"future"];
    player.currentQueue.nextTracks = replacement;
    report(@"303");
    [list tableView:table moveRowAtIndexPath:from toIndexPath:to];
    [list tableView:table didEndReorderingRowAtIndexPath:to];
    until(@"interrupted drop finished", ^BOOL { return ![[list valueForKey:@"reordering"] boolValue]; });
    check(player.moves == before + 2 && [list trackAt:from] == replacement[6],
          @"an authoritative queue received during a lift wins without submitting the interrupted move");
    checkFetchRecovery(list, from, to);

    UIView *host = outer.superview;
    UIPanGestureRecognizer *active = [UIPanGestureRecognizer new], *disabled = [UIPanGestureRecognizer new];
    [host addGestureRecognizer:active];
    [host addGestureRecognizer:disabled];
    disabled.enabled = NO;
    [table layoutIfNeeded];
    lifted = [table cellForRowAtIndexPath:from];
    [list tableView:table willBeginReorderingRowAtIndexPath:from];
    [list viewWillDisappear:NO];
    check(![[list valueForKey:@"reordering"] boolValue] && active.enabled && !disabled.enabled && !lifted.backgroundView,
          @"a disappearing controller releases its lift and preserves ancestor pans before detachment");
    [list tableView:table willBeginReorderingRowAtIndexPath:from];
    lifted = [table cellForRowAtIndexPath:from];
    check(lifted.backgroundView != nil, @"a second lift starts cleanly before window detachment");
    [page.view removeFromSuperview];
    [list tableView:table didCancelReorderingRowAtIndexPath:from];
    [list viewWillDisappear:NO];
    check(![[list valueForKey:@"reordering"] boolValue] && ![list valueForKey:@"dragSnapshot"] &&
          !lifted.backgroundView && active.enabled && outer.panGestureRecognizer.enabled && !disabled.enabled,
          @"detaching mid-drag clears the lift and restores only originally active pans across repeated cleanup");
    [host removeGestureRecognizer:active];
    [host removeGestureRecognizer:disabled];
}

static UIApplicationState appState = UIApplicationStateActive;
#ifndef EXTRA_COVERS_FIXTURE
#undef applicationState
#undef activationState
#undef isKeyWindow
@implementation UIApplication (QueueFixture)
- (UIApplicationState)queueApplicationState { return appState; }
@end
@implementation UIScene (QueueFixture)
- (UISceneActivationState)queueActivationState {
    return self.activationState == UISceneActivationStateUnattached ?
        UISceneActivationStateUnattached : UISceneActivationStateForegroundActive;
}
@end
@implementation UIWindow (QueueFixture)
- (BOOL)queueIsKeyWindow { return self == window && self.windowScene && !self.hidden; }
@end
#endif

static void checkQueueVisibility(SGRPlayerQueueController *list, UIViewController *page, UIScrollView *outer) {
    screen.view.hidden = YES;
    NSArray *submitted = [list valueForKey:@"submittedKey"];
    check(submitted != nil, @"the visibility fixture has a submitted queue move");
    NSUInteger fetches = player.fetches;
    UITableView *table = list.tableView;
    table.hidden = YES;
    historyReads = 0;
    report(state.queueRevision);
    check(historyReads == 0, @"a hidden position report without a pick reads no History");
    report(@"hidden-1");
    report(@"hidden-2");
    check(player.fetches == fetches && [[list valueForKey:@"submittedKey"] isEqual:submitted] &&
          [list valueForKey:@"snapshot"] == nil,
          @"hidden reports defer RPC and keep the submitted revision");
    report(submitted.lastObject);
    table.hidden = NO;
    check(player.fetches == ++fetches && [player.fetchedRevision isEqual:submitted.lastObject] &&
          [[list valueForKey:@"submittedKey"] isEqual:submitted] && [list valueForKey:@"snapshot"] == nil,
          @"unhiding fetches the current revision once without allowing a duplicate move");

    appState = UIApplicationStateInactive;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center postNotificationName:UIApplicationWillResignActiveNotification object:nil];
    report(@"inactive-1");
    report(@"inactive-2");
    check(player.fetches == fetches && [[list valueForKey:@"submittedKey"] isEqual:submitted],
          @"inactive reports defer RPC and keep the submitted revision");
    appState = UIApplicationStateActive;
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    check(player.fetches == ++fetches && [player.fetchedRevision isEqual:@"inactive-2"] &&
          [list valueForKey:@"snapshot"] != nil, @"activation fetches only the latest inactive revision");
    player.delayFetch = YES;
    report(@"in-flight");
    void (^firstReply)(id) = player.reply;
    player.reply = nil;
    check(firstReply && player.fetches == ++fetches, @"first same-revision RPC is in flight");
    appState = UIApplicationStateInactive;
    [center postNotificationName:UIApplicationWillResignActiveNotification object:nil];
    check(![[list valueForKey:@"fetching"] boolValue] && [list valueForKey:@"snapshot"] == nil,
          @"the registered resign observer invalidates the in-flight request");
    appState = UIApplicationStateActive;
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    void (^freshReply)(id) = player.reply;
    player.reply = nil;
    check(freshReply && player.fetches == ++fetches && [player.fetchedRevision isEqual:@"in-flight"],
          @"the registered activation observer refetches the same revision once");
    QueueSnapshot *stale = [player.currentQueue copy];
    stale.nextTracks = @[];
    firstReply(stale);
    check([[list valueForKey:@"fetching"] boolValue] && [list valueForKey:@"snapshot"] == nil,
          @"the old callback cannot consume the new request");
    freshReply(player.currentQueue);
    firstReply(stale);
    check([list valueForKey:@"snapshot"] == player.currentQueue && player.fetches == fetches,
          @"the late old callback leaves the fresh editable snapshot intact");
    player.delayFetch = NO;

    UIControl *mix = [page valueForKey:@"mix"];
    check([[mix valueForKey:@"on"] boolValue], @"parent visibility fixture starts with AutoMix on");
    page.view.hidden = YES;
    check([list valueForKey:@"snapshot"] == nil, @"hiding the page immediately clears the list snapshot");
    QueueTrack *latest = song(@"page-latest", @"Latest while page hidden");
    NSArray *originalTracks = player.currentQueue.nextTracks;
    player.currentQueue.nextTracks = @[latest];
    stubTransitionSettings = (SGTransitionSettings){NO, NO, 0};
    report(@"page-hidden-1");
    report(@"page-hidden-2");
    check(player.fetches == fetches && [[mix valueForKey:@"on"] boolValue],
          @"reports while only the parent is hidden defer RPC and options");
    page.view.hidden = NO;
    NSInteger section = list.tableView.numberOfSections - 1;
    check(player.fetches == ++fetches && [player.fetchedRevision isEqual:@"page-hidden-2"] &&
          [list valueForKey:@"snapshot"] == player.currentQueue && [list trackAt:row(section, 0)] == latest &&
          ![[mix valueForKey:@"on"] boolValue],
          @"unhiding the parent restores latest rows, editable snapshot and options without another report");
    player.currentQueue.nextTracks = originalTracks;

    [page.view removeFromSuperview];
    report(@"detached-1");
    report(@"detached-2");
    check(player.fetches == fetches, @"detached reports do not fetch");
    [outer addSubview:page.view];
    check(player.fetches == ++fetches && [player.fetchedRevision isEqual:@"detached-2"],
          @"reattachment fetches only the latest detached revision");

    // A cancelled swipe down puts the page back while an ancestor is still hidden, then shows the ancestor. UIKit tells
    // the views under it nothing; the caller does (SGRPlayerQueueVisibilityChanged).
    UIView *holder = [[UIView alloc] initWithFrame:outer.bounds];
    holder.hidden = YES;
    [outer addSubview:holder];
    [page.view removeFromSuperview];
    [holder addSubview:page.view];
    check(player.fetches == fetches && [list valueForKey:@"snapshot"] == nil,
          @"attached under a hidden ancestor, the queue stays suspended");
    QueueTrack *shownLatest = song(@"ancestor-latest", @"Latest under hidden ancestor");
    player.currentQueue.nextTracks = @[shownLatest, song(@"ancestor-next", @"Next under hidden ancestor")];
    stubTransitionSettings = (SGTransitionSettings){YES, YES, 5000};
    report(@"ancestor-hidden-1");
    report(@"ancestor-hidden-2");
    holder.hidden = NO;
    check(player.fetches == fetches && [list valueForKey:@"snapshot"] == nil && ![[mix valueForKey:@"on"] boolValue],
          @"the ancestor shown again goes unnoticed without the visibility call");
    NSUInteger shownAsks = [coverAsks countForObject:shownLatest.trackTitle];
    SGRPlayerQueueVisibilityChanged(page);
    [list.tableView layoutIfNeeded];
    section = list.tableView.numberOfSections - 1;
    check(player.fetches == ++fetches && [player.fetchedRevision isEqual:@"ancestor-hidden-2"] &&
          [list valueForKey:@"snapshot"] == player.currentQueue && [list trackAt:row(section, 0)] == shownLatest &&
          [list tableView:list.tableView canMoveRowAtIndexPath:row(section, 0)] &&
          [coverAsks countForObject:shownLatest.trackTitle] > shownAsks && [[mix valueForKey:@"on"] boolValue],
          @"the visibility call resumes the queue: latest rows, editable snapshot, covers and options");
    [page.view removeFromSuperview];
    [outer addSubview:page.view];
    [holder removeFromSuperview];
    player.currentQueue.nextTracks = originalTracks;
    report(@"ancestor-restored");
    screen.view.hidden = NO;
}

static void checkHiddenHistory(SGRPlayerQueueController *list) {
    UITableView *table = list.tableView;
    QueueState *previousState = state;
    QueuePlayer *previousPlayer = player;
    state = [QueueState new];
    state.playbackId = @"carry";
    player = [QueuePlayer new];
    player.currentQueue = [QueueSnapshot new];
    QueueTrack *old = song(@"old-carry", @"Old"), *from = song(@"from", @"From");
    QueueTrack *skipped = song(@"skipped", @"Skipped"), *pick = song(@"pick", @"Pick"), *next = song(@"after", @"After");
    for (QueueTrack *track in @[old, from, skipped, pick, next])
        [track setValue:[@"spotify:track:" stringByAppendingString:track.UID] forKey:@"URI"];
    void (^play)(QueueTrack *, NSArray *) = ^(QueueTrack *track, NSArray *past) {
        [state setValue:track forKey:@"track"];
        [state setValue:past forKey:@"reverse"];
        player.currentQueue.track = track;
        player.currentQueue.prevTracks = past;
        report(track.UID);
    };
    player.currentQueue.nextTracks = @[skipped, pick, next];
    play(from, @[old]);
    [list tableView:table didSelectRowAtIndexPath:row(table.numberOfSections - 1, 1)];
    table.hidden = YES;
    play(pick, @[from, skipped]);
    play(next, @[from, skipped, pick]);
    table.hidden = NO;
    check([list tableView:table numberOfRowsInSection:0] == 3 && [list trackAt:row(0, 0)] == old &&
          [list trackAt:row(0, 1)] == from && [list trackAt:row(0, 2)] == pick,
          @"hidden pick and forward progress preserve carried History without skipped rows");
    table.hidden = YES;
    play(from, @[old]);
    play(skipped, @[old, from]);
    play(next, @[old, from, skipped]);
    table.hidden = NO;
    check([list tableView:table numberOfRowsInSection:0] == 3 && [list trackAt:row(0, 0)] == old &&
          [list trackAt:row(0, 1)] == from && [list trackAt:row(0, 2)] == skipped,
          @"hidden rewind drops the carry and a skipped song played while hidden returns to History");
    state = previousState;
    player = previousPlayer;
    report(state.queueRevision);
}

static NSData *badgePixels(UIImage *image) {
    if (!image) return nil;
    CGSize size = CGSizeMake(24, 24);
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:size];
    return [renderer PNGDataWithActions:^(UIGraphicsImageRendererContext *context) {
        [image drawInRect:(CGRect){CGPointZero,size}];
    }];
}

static void prepareQueue(void) {
    fetchedCover = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(8, 8)] imageWithActions:^(UIGraphicsImageRendererContext *context) {}];
    player = [QueuePlayer new];
    player.currentQueue = [QueueSnapshot new];
    player.currentQueue.track = song(@"current", @"Current");
    [player.currentQueue.track setValue:@"spotify:track:current" forKey:@"URI"];
    player.currentQueue.prevTracks = @[song(@"old", @"Earlier"), song(@"recent", @"Recent")];
    player.currentQueue.nextTracks = @[song(@"one", @"First occurrence"), song(@"two", @"Second occurrence")];
    state = [QueueState new]; state.playbackId = @"playback"; state.queueRevision = @"100";
    [state setValue:player.currentQueue.track forKey:@"track"];
    lightPlayer = YES;
    screen = [NSClassFromString(@"SGRPlayerQueueController") new];
    window.rootViewController = [[NSClassFromString(@"SGRQueueSheet") alloc] initWithRootViewController:screen];
    SGPresentDark(window.rootViewController);
}

static BOOL opaqueQueueMargin(UIView *sheet) {
    // Render the inset margin from the navigation bar through the rows, without a window behind it.
    size_t height = CGRectGetHeight(sheet.bounds);
    if (!height) return NO;
    CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(NULL, 1, height, 8, 4, rgb, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(rgb);
    [sheet.layer renderInContext:context];
    const uint8_t *pixels = CGBitmapContextGetData(context);
    BOOL opaque = YES;
    for (size_t y = 0; y < height; ++y)
        if (pixels[4 * y + 3] != 255) { opaque = NO; break; }
    CGContextRelease(context);
    return opaque;
}

static void run(void) {
    until(@"attached queue receives its first snapshot", ^BOOL { return titles(2).count == 2; });
    check([titles(0) isEqual:@[@"Earlier", @"Recent"]] && [titles(1) isEqual:@[@"Current"]] &&
          [titles(2) isEqual:@[@"First occurrence", @"Second occurrence"]], @"Spotify History appears chronologically above current and Up Next");
    UITableView *table = screen.tableView;
    [table layoutIfNeeded];
    // Model the partial-height sheet without UIKit's container and table paint.
    screen.navigationController.view.backgroundColor = UIColor.clearColor;
    table.backgroundColor = UIColor.clearColor;
    check(opaqueQueueMargin(screen.navigationController.view),
          @"the queue sheet obscures the player from the navigation bar to the bottom inset");
    until(@"Up Next section mounted", ^BOOL { return [table headerViewForSection:2].window != nil; });
    UITableViewCell *currentCell = [table cellForRowAtIndexPath:row(1,0)];
    UIListContentConfiguration *currentInk = (id)currentCell.contentConfiguration;
    check([currentInk.textProperties.color isEqual:UIColor.whiteColor] &&
          [currentInk.secondaryTextProperties.color isEqual:[UIColor colorWithWhite:1 alpha:0.65]],
          @"light player keeps white track and artist ink on its black queue sheet");
    lightPlayer = NO;
    SGRPlayingBarsView *(^indicator)(UIView *) = ^SGRPlayingBarsView *(UIView *parent) {
        for (UIView *view in parent.subviews) if ([view isKindOfClass:SGRPlayingBarsView.class]) return (id)view;
        return nil;
    };
    void (^toggleBars)(BOOL) = ^(BOOL on) {
        playingBars = @(on);
        [NSNotificationCenter.defaultCenter postNotificationName:SGRPlayingBarsDidChangeNotification object:nil];
    };
    check(!indicator(currentCell.contentView), @"clean defaults leave Now Playing undecorated");
    [state.track setValue:@"spotify:track:duplicate" forKey:@"URI"];
    [state setValue:@YES forKey:@"isPlaying"];
    toggleBars(YES);
    SGRPlayingBarsView *mark = indicator(currentCell.contentView);
    check(mark && !mark.userInteractionEnabled && mark.accessibilityElementsHidden && !mark.isAccessibilityElement,
          @"live opt-in decorates mounted Now Playing without adding an accessibility element");
    for (UITableViewCell *visible in table.visibleCells) {
        check((indicator(visible.contentView) != nil) == (visible == currentCell), @"only the Now Playing occurrence has bars");
    }
    [state.track setValue:@"spotify:track:current" forKey:@"URI"];
    UIListContentView *contentView = (id)currentCell.contentView;
    if (![contentView isKindOfClass:UIListContentView.class])
        for (UIView *v in currentCell.contentView.subviews) if ([v isKindOfClass:UIListContentView.class]) contentView = (id)v;
    UILayoutGuide *guide = contentView.imageLayoutGuide;
    check(guide && CGRectEqualToRect(mark.frame, [guide.owningView convertRect:guide.layoutFrame toView:mark.superview]), @"bars match the UIKit artwork guide");
    UIListContentConfiguration *originalContent = (id)currentCell.contentConfiguration;
    UIListContentConfiguration *changedContent = [originalContent copy];
    changedContent.image = fetchedCover;
    changedContent.imageProperties.reservedLayoutSize = CGSizeMake(32,32);
    currentCell.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
    currentCell.traitOverrides.preferredContentSizeCategory = UIContentSizeCategoryAccessibilityLarge;
    currentCell.contentConfiguration = changedContent;
    [currentCell setNeedsLayout]; [currentCell layoutIfNeeded];
    UIListContentView *rebound = (id)currentCell.contentView;
    if (![rebound isKindOfClass:UIListContentView.class])
        for (UIView *v in currentCell.contentView.subviews) if ([v isKindOfClass:UIListContentView.class]) rebound = (id)v;
    UILayoutGuide *changedGuide = rebound.imageLayoutGuide;
    HARNESS_CHECK(changedGuide && CGRectEqualToRect(mark.frame, [changedGuide.owningView convertRect:changedGuide.layoutFrame toView:mark.superview]));
    currentCell.semanticContentAttribute = UISemanticContentAttributeUnspecified;
    [currentCell.traitOverrides removeTrait:UITraitPreferredContentSizeCategory.class];
    currentCell.contentConfiguration = originalContent;
    [currentCell setNeedsLayout]; [currentCell layoutIfNeeded];
    CALayer *bar = mark.layer.sublayers.firstObject;
    [CATransaction flush];
    until(@"foreground playback starts", ^BOOL { return bar.animationKeys.count > 0; });
    for (CALayer *column in mark.layer.sublayers) {
        CAAnimation *motion = [column animationForKey:barMotion];
        check(CAFrameRateRangeIsEqualToRange(motion.preferredFrameRateRange, CAFrameRateRangeMake(20, 120, 30)),
              @"playing bars prefer 30 Hz without limiting ProMotion scrolling");
    }
    CGFloat sample = bar.presentationLayer.bounds.size.height;
    until(@"bar height changes with the clock", ^BOOL { return fabs(bar.presentationLayer.bounds.size.height - sample) > 1; });
    currentCell.transform = CGAffineTransformMakeTranslation(0, -CGRectGetHeight(window.bounds) * 2);
    HARNESS_CHECK(!bar.animationKeys.count);
    currentCell.transform = CGAffineTransformIdentity;
    [currentCell layoutIfNeeded];
    HARNESS_CHECK(bar.animationKeys.count);
    Class originalBar = object_setClass(bar, CountedBar.class);
    motionAdds = motionRemovals = 0;
    moveVisibleRow(currentCell);
    check(!motionAdds && !motionRemovals, @"visible scrolling keeps running bar animations intact");
    CGRect fullBounds = mark.bounds;
    CAKeyframeAnimation *beforeResize = (id)[bar animationForKey:barMotion];
    mark.bounds = CGRectMake(0, 0, fullBounds.size.width, 12);
    [mark layoutIfNeeded];
    CAKeyframeAnimation *resized = (id)[bar animationForKey:barMotion];
    check(motionAdds == 1 && ![resized.values isEqual:beforeResize.values] &&
          resized.beginTime == beforeResize.beginTime && resized.timeOffset == beforeResize.timeOffset,
          @"bar height changes rebuild keyframes without resetting phase");
    mark.bounds = fullBounds;
    [mark layoutIfNeeded];
    CALayer *neighbor = mark.layer.sublayers.lastObject;
    CFTimeInterval neighborPhase = [neighbor animationForKey:barMotion].beginTime;
    [bar removeAnimationForKey:barMotion];
    motionAdds = 0;
    moveVisibleRow(currentCell);
    check(motionAdds == 1 && [bar animationForKey:barMotion] && [neighbor animationForKey:barMotion].beginTime == neighborPhase,
          @"scroll restores a missing animation without restarting its neighbor");
    CFTimeInterval phase = [bar animationForKey:barMotion].beginTime;
    [currentCell setNeedsLayout]; [currentCell layoutIfNeeded];
    check([bar animationForKey:barMotion].beginTime == phase, @"row layout preserves the bar phase");
    [state setValue:@YES forKey:@"isPaused"];
    for (id<SGPlayerStateObserver> observer in observers.allObjects) [observer playerStateDidChange:state];
    CALayer *peak = mark.layer.sublayers[mark.layer.sublayers.count / 2];
    check(!bar.animationKeys.count && bar.bounds.size.height >= bar.bounds.size.width && bar.bounds.size.height * 2 < peak.bounds.size.height,
          @"pause exposes a low nonblank static bar");
    motionAdds = motionRemovals = 0;
    moveVisibleRow(currentCell);
    check(!motionAdds && !motionRemovals, @"scrolling a paused row makes no redundant animation changes");
    object_setClass(bar, originalBar);
    [state setValue:@NO forKey:@"isPaused"];
    reduceMotion = YES;
    [NSNotificationCenter.defaultCenter postNotificationName:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil];
    [currentCell setNeedsLayout]; [currentCell layoutIfNeeded];
    check(!bar.animationKeys.count, @"Reduce Motion keeps playing bars static");
    reduceMotion = NO;
    [currentCell setNeedsLayout]; [currentCell layoutIfNeeded];
    appState = UIApplicationStateBackground;
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidEnterBackgroundNotification object:nil];
    until(@"background removes animations", ^BOOL { return !bar.animationKeys.count; });
    SPTPlayerTrack *beforeSkip = state.track;
    QueueTrack *duplicate = song(@"other-uid", @"Current");
    [duplicate setValue:beforeSkip.URI forKey:@"URI"];
    [state setValue:duplicate forKey:@"track"];
    appState = UIApplicationStateActive;
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    until(@"foreground rejects a stale UID", ^BOOL { return !mark.superview; });
    [state setValue:beforeSkip forKey:@"track"];
    for (id<SGPlayerStateObserver> observer in observers.allObjects) [observer playerStateDidChange:state];
    until(@"foreground snapshot rebind", ^BOOL {
        [table layoutIfNeeded];
        UIView *current = [table cellForRowAtIndexPath:row(1,0)].contentView;
        return indicator(current).layer.sublayers.firstObject.animationKeys.count > 0;
    });
    currentCell = [table cellForRowAtIndexPath:row(1,0)];
    mark = indicator(currentCell.contentView);
    check(mark && mark.layer.sublayers.firstObject.animationKeys.count, @"rebind after background resumes the live occurrence");
    duplicate.UID = nil;
    [state setValue:duplicate forKey:@"track"];
    [currentCell setNeedsLayout]; [currentCell layoutIfNeeded];
    check(!indicator(currentCell.contentView), @"a snapshot UID cannot match a missing player UID");
    [state setValue:beforeSkip forKey:@"track"];
    [currentCell setNeedsLayout]; [currentCell layoutIfNeeded];
    mark = indicator(currentCell.contentView);
    CALayer *reboundBar = mark.layer.sublayers.firstObject;
    HARNESS_CHECK(reboundBar.animationKeys.count);
    toggleBars(NO);
    check(!mark.superview && !reboundBar.animationKeys.count, @"live opt-out detaches and stops the bars");
    check(visibleHeadings([table headerViewForSection:2], @"Up Next") == 1,
          @"Up Next has exactly one visible heading");
    UILabel *now = labelIn([table headerViewForSection:1], @"Now Playing"), *next = labelIn([table headerViewForSection:2], @"Up Next");
    CGFloat nowX = CGRectGetMinX([table convertRect:now.bounds fromView:now]), nextX = CGRectGetMinX([table convertRect:next.bounds fromView:next]);
    check(now && next && fabs(nowX - nextX) < 0.5,
          [NSString stringWithFormat:@"the Up Next heading starts where the system's Now Playing heading does (%.1f, %.1f)", nextX, nowX]);
    NSString *screenshot = NSProcessInfo.processInfo.environment[@"QUEUE_SCREENSHOT"];
    if (screenshot.length) {
        UIImage *image = [[[UIGraphicsImageRenderer alloc] initWithBounds:window.bounds]
            imageWithActions:^(UIGraphicsImageRendererContext *context) {
                [window drawViewHierarchyInRect:window.bounds afterScreenUpdates:YES];
            }];
        check([UIImagePNGRepresentation(image) writeToFile:screenshot atomically:YES], @"queue screenshot saved");
    }
    UIImage *(^shown)(NSIndexPath *) = ^UIImage *(NSIndexPath *path) {
        return ((UIListContentConfiguration *)[table cellForRowAtIndexPath:path].contentConfiguration).image;
    };
    until(@"first row's fetched cover", ^BOOL { return shown(row(2, 0)) == fetchedCover; });
    check(shown(row(2, 0)) == fetchedCover && shown(row(1, 0)) && shown(row(1, 0)) != fetchedCover,
          @"a row takes the cover its song's metadata names as it lands; a song without one keeps the placeholder");
    QueueTrack *original = player.currentQueue.nextTracks.firstObject;
    NSArray *savedNext = player.currentQueue.nextTracks;
    SGFixtureAlbum = @"spotify:album:0000000000000000000003";
    SGFixtureStill = [NSURL fileURLWithPath:@"/queue.still.jpg"];
    [state setValue:savedNext forKey:@"future"];
    [state setValue:player.currentQueue.prevTracks forKey:@"reverse"];
    report(@"100");
    [original setValue:@{@"album_uri":SGFixtureAlbum} forKey:@"metadata"];
    report(@"100");
    until(@"same revision resolves a late row album's chosen still", ^BOOL { return shown(row(2, 0)).isSymbolImage; });
    QueueTrack *pastRow = player.currentQueue.prevTracks.firstObject;
    [pastRow setValue:@{@"album_uri":SGFixtureAlbum} forKey:@"metadata"];
    report(@"100");
    until(@"same revision resolves a late History row album's chosen still", ^BOOL { return shown(row(0, 0)).isSymbolImage; });
    [original setValue:@{} forKey:@"metadata"];
    [pastRow setValue:@{} forKey:@"metadata"];
    [state setValue:nil forKey:@"reverse"];
    SGFixtureStill = nil;
    SGFixtureAlbum = nil;
    report(@"100");
    UIListContentConfiguration *(^firstContent)(void) = ^UIListContentConfiguration *{
        [table layoutIfNeeded];
        return (id)[table cellForRowAtIndexPath:row(2, 0)].contentConfiguration;
    };
    for (NSDictionary *metadata in @[@{@"is_explicit":@"true"}, @{@"is_19_plus":@"true"},
                                      @{@"is_explicit":@"true", @"is_19_plus":@"true"}]) {
        NSString *key = [metadata.allKeys componentsJoinedByString:@"+"];
        // State still reports the old object. The fetch for the new revision supplies the same
        // occurrence with updated metadata, as it would for other track details.
        [state setValue:player.currentQueue.nextTracks forKey:@"future"];
        QueueTrack *first = song(original.UID, original.trackTitle);
        [first setValue:metadata forKey:@"metadata"];
        player.currentQueue.nextTracks = @[first, player.currentQueue.nextTracks.lastObject];
        report([key stringByAppendingString:@"-marked"]);
        check(firstContent().attributedText.length && [player.fetchedRevision isEqual:state.queueRevision],
              @"the fetched track's metadata adds a mark to the mounted row");
        for (NSNumber *choice in @[@(SGRExplicitBadgeHidden), @(SGRExplicitBadge19), @(SGRExplicitBadgeE), @(SGRExplicitBadgeSpotify)]) {
            badgeStyle = choice.integerValue;
            [NSNotificationCenter.defaultCenter postNotificationName:SGRExplicitBadgeDidChangeNotification object:nil];
            UIListContentConfiguration *content = firstContent();
            if (badgeStyle == SGRExplicitBadgeHidden) {
                check(!content.attributedText && [content.text isEqual:first.trackTitle], @"Hidden leaves a plain title");
                continue;
            }
            NSAttributedString *title = content.attributedText;
            NSTextAttachment *attachment = title.length ? [title attribute:NSAttachmentAttributeName atIndex:title.length - 1 effectiveRange:nil] : nil;
            SGRExplicitBadgeStyle expected = (SGRExplicitBadgeStyle)badgeStyle;
            if (expected == SGRExplicitBadgeSpotify) expected = metadata[@"is_19_plus"] ? SGRExplicitBadge19 : SGRExplicitBadgeE;
            UIImage *reference = SGRExplicitBadgeImage(expected, attachment.bounds.size.height, SGRSecondary());
            check([title.string hasPrefix:first.trackTitle] && [badgePixels(attachment.image) isEqual:badgePixels(reference)],
                  [NSString stringWithFormat:@"queue style %@ draws the expected glyph for %@", choice, key]);
        }
        [state setValue:player.currentQueue.nextTracks forKey:@"future"];
        player.currentQueue.nextTracks = @[original, player.currentQueue.nextTracks.lastObject];
        report([key stringByAppendingString:@"-clean"]);
        UIListContentConfiguration *clean = firstContent();
        check(!clean.attributedText && [clean.text isEqual:original.trackTitle], @"a new clean snapshot clears the same occurrence's badge");
    }
    [state setValue:nil forKey:@"future"];
    UITableViewCell *history = [screen tableView:screen.tableView cellForRowAtIndexPath:row(0, 1)];
    [screen tableView:screen.tableView didSelectRowAtIndexPath:row(0, 1)];
    check(history.selectionStyle == UITableViewCellSelectionStyleNone &&
          history.accessibilityTraits == UIAccessibilityTraitStaticText &&
          [player.currentQueue.track.trackTitle isEqual:@"Current"], @"History is readable without changing playback");
    NSMutableArray *past = [NSMutableArray new];
    for (NSInteger i = 1; i <= 12; i++) {
        NSString *title = [NSString stringWithFormat:@"%ld", (long)i];
        [past addObject:song(title, title)];
    }
    player.currentQueue.prevTracks = past;
    report(@"101");
    check([titles(0) isEqual:@[@"3", @"4", @"5", @"6", @"7", @"8", @"9", @"10", @"11", @"12"]], @"queue reports show only the ten most recent songs");
    player.currentQueue.prevTracks = nil;
    report(@"102");
    check(titles(0).count == 0 && [screen tableView:screen.tableView titleForHeaderInSection:0] == nil,
          @"empty Spotify History has no heading or rows");
    QueueTrack *episode = song(@"episode", @"Podcast"), *local = song(@"local", @"Local recording");
    [episode setValue:@"spotify:episode:episode" forKey:@"URI"];
    [local setValue:@"spotify:local:artist:album:title:123" forKey:@"URI"];
    player.currentQueue.nextTracks = @[episode, local];
    report(@"103");
    check([titles(2) isEqual:@[@"Podcast", @"Local recording"]], @"whole queue preserves episode and local Up Next eligibility");
    for (NSNumber *missingAPI in @[@NO, @YES]) {
        player.withoutQueueAPI = missingAPI.boolValue;
        [state setValue:@[episode] forKey:@"future"];
        report(missingAPI.boolValue ? @"104" : nil);
        [state setValue:@[local, episode] forKey:@"future"];
        report(missingAPI.boolValue ? @"104" : nil);
        check([titles(2) isEqual:@[@"Local recording", @"Podcast"]], @"compatibility reports refresh changed future with the same current track");
    }
    [screen tableView:screen.tableView didSelectRowAtIndexPath:row(2, 1)];
    check([((QueueTrack *)player.currentQueue.track).UID isEqual:@"episode"], @"Up Next retains its episode skip action");
    coversHeld = YES;
    player.withoutQueueAPI = NO;
    QueueTrack *kept = song(@"kept", @"Kept"), *dropped = song(@"dropped", @"Dropped");
    [kept setValue:@"spotify:track:kept" forKey:@"URI"];
    [dropped setValue:@"spotify:track:dropped" forKey:@"URI"];
    player.currentQueue.nextTracks = @[kept, dropped];
    [state setValue:@[kept, dropped] forKey:@"future"];
    report(@"105");
    titles(2);
    NSProgress *keptCover = coverFetches[@"Kept"], *droppedCover = coverFetches[@"Dropped"];
    player.currentQueue.nextTracks = @[kept];
    [state setValue:@[kept] forKey:@"future"];
    report(@"106");
    check(keptCover && droppedCover && droppedCover.cancelled && !keptCover.cancelled,
          @"a cover still coming for a song gone from the list is cancelled; a listed song's keeps coming");
    [screen.navigationController pushViewController:[UIViewController new] animated:NO];
    until(@"pending cover cancelled on departure", ^BOOL { return keptCover.cancelled; });
    check(keptCover.cancelled, @"Playing Next leaving the screen cancels the covers still coming");
    // Back with the same cells: first the cancelled request is retried offline, then the failed request online.
    coversHeld = NO;
    offline = YES;
    NSUInteger cancelledAsks = [coverAsks countForObject:@"Kept"];
    [screen.navigationController popViewControllerAnimated:NO];
    until(@"offline row displayed and cover requested", ^BOOL {
        return shown(row(2, 0)) && [coverAsks countForObject:@"Kept"] > cancelledAsks;
    });
    check(shown(row(2, 0)) && shown(row(2, 0)) != fetchedCover && [coverAsks countForObject:@"Kept"] == cancelledAsks + 1,
          @"back on screen offline, the cancelled cover is requested again but stays a placeholder");
    [screen.navigationController pushViewController:[UIViewController new] animated:NO];
    until(@"queue left the window", ^BOOL { return !screen.view.window; });
    offline = NO;
    NSUInteger keptAsks = [coverAsks countForObject:@"Kept"];
    [screen.navigationController popViewControllerAnimated:NO];
    until(@"retried cover displayed", ^BOOL { return shown(row(2, 0)) == fetchedCover; });
    check(shown(row(2, 0)) == fetchedCover && [coverAsks countForObject:@"Kept"] == keptAsks + 1,
          [NSString stringWithFormat:@"Playing Next shown again retries the failed cover once and shows it (%lu asks)",
                                     (unsigned long)([coverAsks countForObject:@"Kept"] - keptAsks)]);
    NSUInteger asksShown = coverAsks.count, totalAsks = 0;
    for (NSString *title in coverAsks) totalAsks += [coverAsks countForObject:title];
    [screen.navigationController pushViewController:[UIViewController new] animated:NO];
    [screen.navigationController popViewControllerAnimated:NO];
    until(@"queue redisplayed with cached cover", ^BOOL { return screen.view.window && shown(row(2, 0)) == fetchedCover; });
    NSUInteger totalAfter = 0;
    for (NSString *title in coverAsks) totalAfter += [coverAsks countForObject:title];
    check(coverAsks.count == asksShown && totalAfter == totalAsks, @"shown again with every cover in, no cover is asked for again");
    QueueTrack *late = song(@"late", @"Late");
    [late setValue:@"spotify:track:late" forKey:@"URI"];
    offline = YES;
    player.currentQueue.nextTracks = @[late];
    report(@"107");
    until(@"new row requested its cover", ^BOOL { return [coverAsks countForObject:@"Late"] > 0 && [table cellForRowAtIndexPath:row(2, 0)]; });
    // Deliver the fixture's offline completion before switching it online.
    __block BOOL drained = NO;
    CFRunLoopPerformBlock(CFRunLoopGetMain(), kCFRunLoopCommonModes, ^{ drained = YES; });
    until(@"offline reply delivered", ^BOOL { return drained; });
    NSIndexPath *path = row(2, 0);
    UITableViewCell *prepared = [table cellForRowAtIndexPath:path];
    check(prepared && shown(path) != fetchedCover && [coverAsks countForObject:@"Late"] > 0,
          @"the prepared row has a failed cover");
    offline = NO;
    // UIKit can redisplay this cell without asking the data source to configure it again.
    if ([table.delegate respondsToSelector:@selector(tableView:willDisplayCell:forRowAtIndexPath:)])
        [table.delegate tableView:table willDisplayCell:prepared forRowAtIndexPath:path];
    until(@"prepared row shows fetched cover", ^BOOL { return shown(path) == fetchedCover; });
    check(shown(path) == fetchedCover, @"redisplay of the prepared row retries and shows its failed cover");
    // The closed Music page lays out the local empty state without fetching a snapshot.
    MusicQueueCheck *music = [[MusicQueueCheck alloc] initMusicStyle];
    player.withoutQueueAPI = NO;
    player.currentQueue.nextTracks = @[];
    [state setValue:@[] forKey:@"future"];
    UITableView *closedTable = music.tableView;
    check(CGColorGetAlpha(closedTable.backgroundColor.CGColor) == 0 && !closedTable.backgroundView,
          @"the Music queue keeps the player background");
    closedTable.frame = CGRectMake(0, 0, 402, 446);
    do {
        [closedTable layoutIfNeeded];
    } while (closedTable.layer.needsLayout);
    UIView *footer = closedTable.tableFooterView;
    check(!closedTable.window && CGRectGetMinY(footer.frame) > 0 &&
          labelIn(footer, @"No songs are in the queue."),
          @"the offscreen empty Music queue lays out its message below the sections and settles");

    // Issue #74: Music queue grip drags immediately even inside an outer scroll view, toggles still cancel into scroll,
    // reordering submits the moved track order, and the AutoMix toggle follows Spotify Playback settings.
    QueueTrack *moveA = song(@"moveA", @"Move First"), *moveB = song(@"moveB", @"Move Second");
    [moveA setValue:@"spotify:track:moveA" forKey:@"URI"];
    [moveB setValue:@"spotify:track:moveB" forKey:@"URI"];
    player.currentQueue.nextTracks = @[moveA, moveB];
    player.sentNextTracks = nil;
    player.sentOverrideRestrictions = NO;
    [state setValue:@[moveA, moveB] forKey:@"future"];
    state.queueRevision = @"200";
    stubAutoMixFlag = YES;
    stubTransitionKnown = YES;
    stubTransitionSettings = (SGTransitionSettings){YES, YES, 5000};
    stubAutoMixApplies = 0;
    UIViewController *musicPage = ((UIViewController *(*)(void))SGRPlayerQueuePage)();
    UIScrollView *outer = [[UIScrollView alloc] initWithFrame:window.bounds];
    outer.delaysContentTouches = YES;
    [window.rootViewController.view addSubview:outer];
    [window.rootViewController addChildViewController:musicPage];
    [musicPage loadViewIfNeeded];
    musicPage.view.frame = outer.bounds;
    [outer addSubview:musicPage.view];
    [musicPage didMoveToParentViewController:window.rootViewController];
    SGRPlayerQueuePageConfigure(musicPage, queueHeadHeight, nil);
    [musicPage.view layoutIfNeeded];
    SGRPlayerQueueController *musicList = (SGRPlayerQueueController *)musicPage.childViewControllers.firstObject;
    musicList.traitOverrides.displayScale = 2;
    UITableView *musicTable = musicList.tableView;
    toggleBars(YES);
    [musicTable layoutIfNeeded];
    for (UITableViewCell *visible in musicTable.visibleCells)
        check(!indicator(visible.contentView), @"Music queue has no Now Playing row");
    NSInteger upcomingSection = [musicTable numberOfSections] - 1;
    UITableViewCell *firstCell = [musicTable cellForRowAtIndexPath:row(upcomingSection, 0)];
    [firstCell layoutIfNeeded];
    UIView *reorderGrip = findReorderControl(firstCell);
    UIControl *mixToggle = [musicPage valueForKey:@"mix"];
    checkSleepMenu([musicPage valueForKey:@"sleep"]);
    UIButton *clearButton = [UIButton new];
    BOOL canMove = [musicList tableView:musicTable canMoveRowAtIndexPath:row(upcomingSection, 0)];
    check(canMove && reorderGrip != nil &&
          !musicTable.delaysContentTouches &&
          [musicTable touchesShouldCancelInContentView:mixToggle] &&
          [musicTable touchesShouldCancelInContentView:clearButton] &&
          ![musicTable touchesShouldCancelInContentView:reorderGrip],
          [NSString stringWithFormat:@"Music queue cell mounts a real reorder grip that starts dragging without touch delay while toggles still scroll (sec=%ld canMove=%d cell=%d grip=%@ delay=%d)",
           (long)upcomingSection, canMove, firstCell != nil, reorderGrip, musicTable.delaysContentTouches]);
    check(!outer.delaysContentTouches && outer.panGestureRecognizer.enabled,
          @"Music queue clears outer scroll view touch delay while mounted");
    NSIndexPath *first = row(upcomingSection,0), *second = row(upcomingSection,1);
    QueuePlayer *bPlayer = [QueuePlayer new];
    bPlayer.currentQueue = [player.currentQueue copy];
    [musicList tableView:musicTable willBeginReorderingRowAtIndexPath:first];
    NSUInteger movesA = player.moves;
    reportedPlayer = bPlayer;
    [musicList playerStateDidReport:state];
    [musicList tableView:musicTable moveRowAtIndexPath:first toIndexPath:second];
    [musicList tableView:musicTable didEndReorderingRowAtIndexPath:second]; drainMainQueue();
    check(player.moves == movesA && !bPlayer.moves && bPlayer.fetches, @"a new reporting player invalidates the old lift at the same revision");
    dropRow(musicList,first,second);
    check(bPlayer.moves == 1 && player.moves == movesA && bPlayer.sentNextTracks.firstObject == moveB,
          @"the fresh reporting player's snapshot is moved only on that player");
    reportedPlayer = nil;
    [musicList playerStateDidReport:state];
    NSUInteger movesBeforeDJ = player.moves;
    [musicList tableView:musicTable willBeginReorderingRowAtIndexPath:first];
    id regularContext = state.contextURI;
    [state setValue:@"spotify:playlist:37i9dQZF1EYkqdzj48dyYq" forKey:@"contextURI"];
    [musicList playerStateDidReport:state];
    [musicList tableView:musicTable moveRowAtIndexPath:first toIndexPath:second];
    [musicList tableView:musicTable didEndReorderingRowAtIndexPath:second];
    drainMainQueue();
    check(player.moves == movesBeforeDJ, @"a regular queue lift cannot submit across DJ entry");
    player.delayFetch = YES;
    [state setValue:regularContext forKey:@"contextURI"];
    [musicList playerStateDidReport:state];
    void (^oldQueue)(id) = player.reply;
    [state setValue:@"spotify:playlist:37i9dQZF1EYkqdzj48dyYq" forKey:@"contextURI"];
    [musicList playerStateDidReport:state];
    oldQueue(player.currentQueue);
    check(![musicList tableView:musicTable canMoveRowAtIndexPath:first], @"a regular queue fetched before DJ entry is not editable");
    check(musicTable.numberOfSections == upcomingSection, @"an indeterminate DJ set has no raw upcoming section");
    djSet = [SGDJPlayableSnapshot new];
    QueueTrack *djFirst = song(@"dj1", @"Projected first"), *djSecond = song(@"dj2", @"Projected second");
    [djFirst setValue:@{@"hidden":@"true"} forKey:@"metadata"];
    djSet.tracks = @[djSecond, djFirst];
    [NSNotificationCenter.defaultCenter postNotificationName:SGDJQueueDidChangeNotification object:nil];
    check([musicList trackAt:first] == djSecond && [musicList trackAt:second] == djFirst &&
          ![musicList tableView:musicTable canEditRowAtIndexPath:second], @"DJ notification shows both duplicate URI occurrences in projection order without editing");
    SGDJPlayableSnapshot *shownSet = djSet;
    djSet = [SGDJPlayableSnapshot new];
    djSet.tracks = @[djFirst, djSecond];
    id playingBeforePick = player.currentQueue.track;
    [musicList tableView:musicTable didSelectRowAtIndexPath:second];
    check(selectedSet == shownSet && selectedIndex == 1 && player.currentQueue.track == playingBeforePick,
          @"stale tap submits the displayed DJ occurrence and sends no native skip");
    [NSNotificationCenter.defaultCenter postNotificationName:SGDJQueueDidChangeNotification object:nil];
    allowDJPick = YES;
    [musicList tableView:musicTable didSelectRowAtIndexPath:second];
    check(selectedSet == djSet && selectedIndex == 1 && [musicList trackAt:second] == djSecond &&
          player.currentQueue.track == playingBeforePick, @"reordered DJ occurrence is picked through its new snapshot only");
    searchQueue(musicList, @"second");
    selectedSet = nil;
    [musicList tableView:musicTable didSelectRowAtIndexPath:row(musicTable.numberOfSections - 1, 0)];
    check(selectedSet == djSet && selectedIndex == 1, @"filtered DJ selection uses the full projection index");
    searchQueue(musicList, @"");
    djSet = nil;
    [musicList playerStateDidReport:state];
    check([musicList trackAt:first] == djFirst && [musicList trackAt:second] == djSecond,
          @"a report before DJ history catches up keeps the displayed occurrences");
    [NSNotificationCenter.defaultCenter postNotificationName:SGDJQueueDidChangeNotification object:nil];
    check(musicTable.numberOfSections == upcomingSection, @"an authoritative indeterminate DJ notification clears the occurrences");
    player.delayFetch = NO;
    [state setValue:regularContext forKey:@"contextURI"];
    [musicList playerStateDidReport:state];
    [musicList tableView:musicTable willBeginReorderingRowAtIndexPath:row(upcomingSection, 0)];
    [musicList tableView:musicTable moveRowAtIndexPath:row(upcomingSection, 0) toIndexPath:row(upcomingSection, 1)];
    [musicList tableView:musicTable didEndReorderingRowAtIndexPath:row(upcomingSection, 1)];
    check(player.sentOverrideRestrictions && player.sentNextTracks.count == 2 &&
          player.sentNextTracks[0] == moveB && player.sentNextTracks[1] == moveA,
          @"Music queue submits the moved track order");
    check([[mixToggle valueForKey:@"on"] boolValue],
          @"Music queue AutoMix toggle starts on when AutoMix and Spotify transitions are active");
    stubTransitionSettings = (SGTransitionSettings){NO, NO, 0};
    [NSNotificationCenter.defaultCenter postNotificationName:SGTransitionSettingsDidChangeNotification object:nil];
    check(![[mixToggle valueForKey:@"on"] boolValue],
          @"Music queue AutoMix toggle turns off when Spotify Playback disables both Automix and Crossfade");
    [mixToggle sendActionsForControlEvents:UIControlEventTouchUpInside];
    check(stubAutoMixApplies == 1 && stubAutoMixApplied && [[mixToggle valueForKey:@"on"] boolValue],
          @"tapping the AutoMix toggle after Spotify disabled transitions re-applies AutoMix");
    checkQueueVisibility(musicList, musicPage, outer);
    checkHiddenHistory(musicList);
    checkQueueDrag(musicList, musicPage, outer, past);
    [musicPage willMoveToParentViewController:nil];
    [musicPage.view removeFromSuperview];
    [musicPage removeFromParentViewController];
    [outer removeFromSuperview];
    check(outer.delaysContentTouches && outer.panGestureRecognizer.enabled,
          @"removing Music queue restores outer scroll view touch delay and pan");
    printf("queue checks: %d of %d right -- PASS\n", checked, checked);
    fflush(stdout);
    exit(0);
}
@interface QueueApp : UIResponder <UIApplicationDelegate>
@end
#ifdef EXTRA_COVERS_FIXTURE
#import "../animated-covers/fixtures.inc"
#endif
@implementation QueueApp
- (UIWindow *)window { return window; }
- (void)startQueueChecks:(NSNotification *)note {
    [NSNotificationCenter.defaultCenter removeObserver:self name:note.name object:nil];
    [NSTimer scheduledTimerWithTimeInterval:0 repeats:NO block:^(NSTimer *timer) {
#ifdef EXTRA_COVERS_FIXTURE
        checkExtraCovers();
#else
        run();
#endif
    }];
}
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
#ifdef EXTRA_COVERS_FIXTURE
    window.rootViewController = [UIViewController new];
    NSNotificationName ready = UIApplicationDidBecomeActiveNotification;
#else
    window.traitOverrides.displayScale = 2;
    prepareQueue();
    NSNotificationName ready = UISceneWillConnectNotification;
#endif
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(startQueueChecks:)
        name:ready object:nil];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 120 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        HARNESS_FAIL(@"queue checks did not finish");
    });
    return YES;
}
@end
int main(int argc, char **argv) {
    @autoreleasepool {
#ifdef EXTRA_COVERS_FIXTURE
        [NSUserDefaults.standardUserDefaults registerDefaults:@{@"ApplePersistenceIgnoreState": @YES}];
#endif
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(QueueApp.class));
    }
}
#endif
