// Spotify owns the queue. In the sheet and the two-column side list History is read-only
// above the current song; only Up Next offers a skip.
// History adapted from the GPL-3 jadetheda and michaelmelita1 forks.
//
// The Music app's queue (SGRKeyPlayerQueueStyle) is the same list drawn its way, as the page PlayerLyrics.x puts under the
// cover's thumbnail: a row of toggles over it (shuffle, repeat, the sleep timer where the Music app has Autoplay, and
// AutoMix, each on as the Music app marks one, a light capsule with the glyph cut out of it), then the songs to come
// under the headings the Music app gives them (Playing Next for songs queued by hand, Continue Playing for the album or
// playlist, Autoplaying similar music for autoplay), each with a grip that moves it among its section's songs, and
// History above them, out of sight until the list is pulled down. The gaps and sizes follow the Music
// app's player as measured: 13 pt between the toggles, rows of a 48 pt cover with 4 pt corners and the titles
// beside it.
// Threading: main thread only; Spotify delivers fetches on main.
#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "Redesigned/Theme/SGRTheme.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/LyricsPiP/LyricsPiPOverlay.h"
#import "Shared/Player/DJQueue.h"
#import "Shared/AnimatedArtwork/SGAlbumCovers.h"
#import "Shared/AutoMix/AutoMix.h"
#import "Shared/AutoMix/AutoMixPreview.h"
#import "Shared/Player/SleepTimer.h"
#import "Player.h"
#import "Redesigned/Kit/SGRModeFinish.h"
#import "PlayerMix.h"
#import "PlayerQueue.h"
#import "PlayerElements.h"
#import "Redesigned/Kit/SGRGlass.h"
#import "Redesigned/Kit/SGRPlayingBarsView.h"
#import "Redesigned/Kit/SGRAnimatedCovers.h"
#import <UIKit/UIGestureRecognizerSubclass.h>
#import <objc/message.h>

static const NSUInteger kMaxRows = 50;
static const NSUInteger kHistoryRows = 10;
@interface SGRQueueArtwork : NSObject
@property(nonatomic, strong) SPTPlayerTrack *occurrence;
@property(nonatomic, copy) NSIndexPath *path;
@property(nonatomic, copy) NSString *album;
@property(nonatomic, copy) NSArray *sourceSize;
@end
@implementation SGRQueueArtwork
@end
@interface SGRQueueCoverRequest : NSObject
@property(nonatomic, strong) NSProgress *progress;
@property(nonatomic, strong) NSMapTable<UITableViewCell *, SGRQueueArtwork *> *cells;
@end
@implementation SGRQueueCoverRequest
@end
static char kCellArtwork;
// How long after a move a read of its revision may still be the queue before it: the post-drop read's second and
// refreshQueue's four second deadline. Past it the move is taken as rejected.
static const CFTimeInterval kPostMoveDelay = 1, kFetchTimeout = 4;
static const CFTimeInterval kSubmittedWait = kPostMoveDelay + kFetchTimeout;
#ifdef SGR_QUEUE_TEST_CLOCK
extern CFTimeInterval queueNow(void);
extern void queueAfter(CFTimeInterval seconds, dispatch_block_t callback);
#else
static inline CFTimeInterval queueNow(void) { return CACurrentMediaTime(); }
static inline void queueAfter(CFTimeInterval seconds, dispatch_block_t callback) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)), dispatch_get_main_queue(), callback);
}
#endif
static const CGFloat kBlendPadding = 8, kBlendGap = 6;
// A row's cover, the Music app's list thumbnail (iOS 26, design/applemusic-gap item 22).
static const CGFloat kCoverSide = 44;
// The Music app's queue in the player: its rows' cover (48 pt square) and corners, the
// room between the cover and the titles (its titles start 48 + 12 in from the margin), and the room above and below each
// row (56 pt a row on its player, 2026-11-25).
static const CGFloat kMusicCoverSide = 48, kMusicCoverRadius = 4, kMusicCoverGap = 12, kMusicRowPad = 4;
// Its headings: the title 16 pt under the heading's top and 15 over its bottom; with the
// line under it (what is playing from), the title 12 under the top, the line 1 under the title and 11 over the bottom.
// The title stops 10 short of the buttons at the trailing end.
static const CGFloat kMusicHeadTop = 16, kMusicHeadBottom = 15;
static const CGFloat kMusicHeadTopWithLine = 12, kMusicHeadGap = 1, kMusicHeadBottomWithLine = 11, kMusicHeadActionGap = 10;
// Its toggles' row: the controls section's header is 43 pt and its buttons'
// stack stands 5 pt short of that, so the buttons stand 38 pt with 5 under them.
static const CGFloat kMusicControlsHeight = 38, kMusicControlsBelow = 5;
// Its message when nothing is to come: white at 0.45 (the label's color in its queue's empty state).
static const CGFloat kMusicEmptyAlpha = 0.45;

// A text style's font with tight leading, as the Music app's queue rows ask for theirs (its font variant 0x100, which
// UIFont turns into this trait).
static UIFont *tightFont(UIFontTextStyle style) {
    UIFont *font = SGCategoryCappedFont(style, UIFontWeightRegular, UIContentSizeCategoryAccessibilityMedium);
    UIFontDescriptor *tight = [font.fontDescriptor fontDescriptorWithSymbolicTraits:font.fontDescriptor.symbolicTraits | UIFontDescriptorTraitTightLeading];
    return tight ? [UIFont fontWithDescriptor:tight size:0] : font;
}

static SGRPlayerQueueStyleKind sg_queueStyle;
static BOOL sg_djQueue;
__attribute__((constructor)) static void readQueueStyle(void) {
    if (!SGRedesignedUI()) return;
    sg_djQueue = SGEnabled(SGKeyDJQueue);
    if (SGInt(SGRKeyPlayerQueueStyle, SGRPlayerQueueStyleSpotify) == SGRPlayerQueueStyleMusic) sg_queueStyle = SGRPlayerQueueStyleMusic;
}

SGRPlayerQueueStyleKind SGRPlayerQueueStyle(void) {
    return sg_queueStyle;
}

static BOOL metadataSays(SPTPlayerTrack *track, NSString *key) {
    NSDictionary *metadata = [track respondsToSelector:@selector(metadata)] ? track.metadata : nil;
    return [metadata isKindOfClass:NSDictionary.class] && [[metadata[key] description] isEqualToString:@"true"];
}

// A clean track has no attachment. Spotify's regional age mark takes precedence when both flags are set.
static SGRExplicitBadgeStyle trackBadge(SPTPlayerTrack *track) {
    NSDictionary *metadata = [track respondsToSelector:@selector(metadata)] ? track.metadata : nil;
    if (![metadata isKindOfClass:NSDictionary.class]) return SGRExplicitBadgeHidden;
    if ([metadata[@"is_19_plus"] isEqual:@"true"]) return SGRExplicitBadge19;
    return [metadata[@"is_explicit"] isEqual:@"true"] ? SGRExplicitBadgeE : SGRExplicitBadgeHidden;
}

static SGRExplicitBadgeStyle shownBadge(SPTPlayerTrack *track) {
    SGRExplicitBadgeStyle source = trackBadge(track), style = SGRExplicitBadgeStyleNow();
    if (!track.trackTitle.length || source == SGRExplicitBadgeHidden || style == SGRExplicitBadgeHidden) return SGRExplicitBadgeHidden;
    return style == SGRExplicitBadgeSpotify ? source : style;
}

static NSAttributedString *markedTitle(SPTPlayerTrack *track, UIFont *font, SGRExplicitBadgeStyle shown, UIColor *ink) {
    if (!track.trackTitle.length || shown == SGRExplicitBadgeHidden) return nil;
    CGFloat side = ceil(font.capHeight * 1.1);
    NSTextAttachment *attachment = [NSTextAttachment new];
    attachment.image = SGRExplicitBadgeImage(shown, side, ink);
    attachment.bounds = CGRectMake(0, (font.capHeight - side) / 2, side, side);
    NSMutableAttributedString *title = [[NSMutableAttributedString alloc] initWithString:[track.trackTitle stringByAppendingString:@" "]];
    [title appendAttributedString:[NSAttributedString attributedStringWithAttachment:attachment]];
    return title;
}

// Where a track to come comes from, the way Shared/Player/SleepTimer.m reads it: queued by hand, autoplay, or the album
// or playlist playing.
typedef NS_ENUM(NSInteger, SGRQueueSource) { SGRQueueSourceContext, SGRQueueSourceQueued, SGRQueueSourceAutoplay };
static SGRQueueSource sourceOf(SPTPlayerTrack *track) {
    NSString *provider = [track respondsToSelector:@selector(provider)] ? track.provider : nil;
    if (![provider isKindOfClass:NSString.class]) provider = nil;
    if ([provider isEqualToString:@"autoplay"] || metadataSays(track, @"autoplay.is_autoplay")) return SGRQueueSourceAutoplay;
    if ([provider isEqualToString:@"queue"] || metadataSays(track, @"is_queued")) return SGRQueueSourceQueued;
    return SGRQueueSourceContext;
}

// One section of the list: its heading, the line under it, its tracks, and whether a pick skips ahead to one.
@interface SGRQueueGroup : NSObject
@property (nonatomic, copy) NSString *title, *subtitle;
@property (nonatomic, copy) NSArray<SPTPlayerTrack *> *tracks;
@property (nonatomic, copy) NSArray<NSNumber *> *positions;
@property (nonatomic) BOOL upcoming;
@property (nonatomic) BOOL nowPlaying;
// The sheet's Up Next, with its heading and the blend under it (SGRQueueUpNextHeader).
@property (nonatomic) BOOL upNext;
// The Music app's page: the room the player's thumbnail and title stand in and the toggles under them, as a section of
// no rows, so they ride with the list.
@property (nonatomic) BOOL controls;
// History, whose heading has Clear.
@property (nonatomic) BOOL history;
@end
@implementation SGRQueueGroup
@end

static SGRQueueGroup *groupOf(NSString *title, NSString *subtitle, NSArray<SPTPlayerTrack *> *tracks, BOOL upcoming) {
    SGRQueueGroup *group = [SGRQueueGroup new];
    group.title = title;
    group.subtitle = subtitle;
    group.tracks = tracks ?: @[];
    group.upcoming = upcoming;
    return group;
}

// Verified against Spotify 9.1.90's metadata and live runtime. Every optional surface is gated below.
@protocol SGRQueueSnapshot <NSObject>
@property (nonatomic, readonly) SPTPlayerTrack *track;
@property (nonatomic, readonly) NSArray *prevTracks;
@property (nonatomic, readonly) NSArray *nextTracks;
@end
@protocol SGRQueuePlayer <SPTPlayer>
- (void)fetchQueue:(void (^)(id<SGRQueueSnapshot>))callback on:(dispatch_queue_t)queue;
@end

// Moving a song in the queue, the way Spotify's own queue screen does it (Spotify 9.2.0's binary, the function at
// 0x108439ed4 that calls setQueue:options:): a copy of the queue Spotify reported (copyWithZone:), its whole list of
// tracks to come in the new order (-[SPTPlayerQueueImplementation setNextTracks:]), and the copy handed back with a
// fresh SPTCommandOptions whose overrideRestrictions is on (-[SPTEsperantoPlayer setQueue:options:]). The copy keeps
// the reported queue's revision, which setQueue:options:loggingParams: sends on with the tracks (parseQueueRevision:),
// so a move goes against the queue it was made on. Each track keeps its own uid and provider: setQueue: rebuilds them
// from the SPTPlayerTrack objects themselves, which is why the objects Spotify reported are moved, never new ones.
static BOOL queueEditable(id queue, id player) {
    static Class options;
    if (!options) options = NSClassFromString(@"SPTCommandOptions");
    return queue && options && [queue respondsToSelector:@selector(copyWithZone:)] && [queue respondsToSelector:NSSelectorFromString(@"setNextTracks:")]
        && [options instancesRespondToSelector:NSSelectorFromString(@"setOverrideRestrictions:")]
        && [player respondsToSelector:NSSelectorFromString(@"setQueue:options:")];
}

// Only a reorder sends a queue. Keep its revision; never use the submitted copy as an editable snapshot.
static void sendMove(id player, id queue, NSArray *next) {
    id copy = [queue copy];
    ((void (*)(id, SEL, NSArray *))objc_msgSend)(copy, NSSelectorFromString(@"setNextTracks:"), next);
    id options = [NSClassFromString(@"SPTCommandOptions") new];
    ((void (*)(id, SEL, BOOL))objc_msgSend)(options, NSSelectorFromString(@"setOverrideRestrictions:"), YES);
    ((id (*)(id, SEL, id, id))objc_msgSend)(player, NSSelectorFromString(@"setQueue:options:"), copy, options);
}

static id queueValue(id object, NSString *name) {
    SEL selector = NSSelectorFromString(name);
    return [object respondsToSelector:selector] ? ((id (*)(id, SEL))objc_msgSend)(object, selector) : nil;
}

static NSArray *trackIdentity(SPTPlayerTrack *track) {
    if (![track isKindOfClass:NSClassFromString(@"SPTPlayerTrack")]) return nil;
    NSString *uri = SGURIString(track.URI), *uid = queueValue(track, @"UID");
    if (!uri.length || ![uid isKindOfClass:NSString.class] || !uid.length) return nil;
    return @[uri, uid, track.provider ?: @""];
}

static NSString *historyKey(SPTPlayerTrack *track) {
    NSString *uri = SGURIString(track.URI), *uid = queueValue(track, @"UID");
    if (!uri.length) return nil;
    return [NSString stringWithFormat:@"%@\t%@", uri, [uid isKindOfClass:NSString.class] ? uid : @""];
}

static NSArray<SPTPlayerTrack *> *queueTracks(NSArray *tracks, NSUInteger limit, BOOL history) {
    NSMutableArray *songs = [NSMutableArray new];
    if (![tracks isKindOfClass:NSArray.class]) return songs;
    for (SPTPlayerTrack *track in tracks) {
        if (![track isKindOfClass:NSClassFromString(@"SPTPlayerTrack")] || !track.trackTitle.length ||
            !SGURIString(track.URI) || (history && ![SGURIString(track.URI) hasPrefix:@"spotify:track:"])) continue;
        [songs addObject:track];
        if (songs.count == limit) break;
    }
    return songs;
}

// The blend from the playing song into `next`; nil when the facts say nothing about that pair.
static NSString *blendInto(SPTPlayerTrack *next) {
    SGTransitionFacts *facts = SGAutoMixCurrentTransition();
    if (!SGRMixShowsQueue() || !facts || !SGRMixTrackIs(SGPlayerState().track, facts.fromURI, facts.fromUID)
        || !SGRMixTrackIs(next, facts.toURI, facts.toUID)) return nil;
    if (facts.kind == SGTransitionKindSpotifyAutomix) return SGL(@"settings.player.queue.blend.spotify", @"Spotify AutoMix");
    SGTransitionSettings settings;
    if (facts.kind != SGTransitionKindCrossfade || !SGTransitionSettingsRead(&settings)) return nil;
    return [NSString stringWithFormat:SGL(@"settings.player.queue.blend.crossfade", @"Crossfade, %ld s"), lround(settings.milliseconds / 1000.0)];
}

#import "Redesigned/Player/PlayerQueueViews.inc"

@class SGRQueueTrackCell;
@interface SGRPlayerQueueController : UITableViewController <SGPlayerStateObserver>
- (void)bindMotionCell:(SGRQueueTrackCell *)cell;
// In the two column player's side column, or the Music app's page in the player, rather than a sheet: nothing to close.
@property (nonatomic) BOOL embedded;
@property (nonatomic) BOOL fromBar;
// Drawn the Music app's way, for its page in the player (SGRPlayerQueuePage).
@property (nonatomic, readonly) BOOL musicStyle;
@property (nonatomic, copy) void (^visibilityChanged)(void);
- (instancetype)initMusicStyle;
// The Music app's page: the room over the toggles where the player's thumbnail and title stand (PlayerLyrics.x), the
// toggles, and what is told how far the list has moved from where it rests (positive as it scrolls up), so the thumbnail
// and the title ride with it.
@property (nonatomic) CGFloat headHeight;
// The toggles. The Music app pins them, and under them the heading of the songs passing beneath, to the top of its queue
// (as a collection view pins boundary items to its visible bounds): they ride up with the list until
// they reach its top and stay there, the heading pushed out by the next one as its section ends, and the rows go out of
// sight under them. Both are drawn over the rows in the list's scroll view.
@property (nonatomic, strong) UIView *controls;
@property (nonatomic, readonly) UIView *searchBar;
@property (nonatomic, copy) void (^scrolled)(CGFloat shift);
// Back to rest at once, unless a finger is on the list.
- (void)goToRest;
- (void)placeAtUpcomingForcingLayout:(BOOL)forceLayout;
- (void)updateQueueVisibility;
- (void)tableVisibilityChanged;
@end

static BOOL djOwnsQueue(SPTPlayerState *state) {
    return sg_djQueue && SGIsDJSession(state);
}

static NSArray *reportKey(SPTPlayerState *state) {
    if (djOwnsQueue(state)) return nil;
    id revision = queueValue(state, @"queueRevision");
    if (!revision || ![SGPublishedPlayer() respondsToSelector:@selector(fetchQueue:on:)]) return nil;
    NSArray *queueKey = @[queueValue(state, @"playbackId") ?: NSNull.null, revision];
    return @[queueKey, trackIdentity(state.track) ?: SGURIString(state.track.URI) ?: @"", SGURIString(state.contextURI) ?: @""];
}

#import "Redesigned/Player/PlayerQueueTrackCell.inc"

typedef NS_ENUM(NSUInteger, SGRQueueDragFinish) {
    SGRQueueDragEnd, SGRQueueDragCancel, SGRQueueDragReplaced, SGRQueueDragDisappear
};

@implementation SGRPlayerQueueController {
    NSArray<SPTPlayerTrack *> *_tracks;
    SPTPlayerTrack *_current;
    NSArray *_signature;
    BOOL _djOwned;
    SGDJPlayableSnapshot *_displayedDJ;

    NSArray<SPTPlayerTrack *> *_history;
    // The History Spotify reported last, oldest first, before the page's own carry and hiding (_history is drawn from it).
    NSArray *_past;
    BOOL _showsHistory;
    NSMutableOrderedSet<NSString *> *_hiddenHistory;
    // A song picked on this page (one to come, or one of History played again). Spotify keeps no record the page can
    // show for either: a song of History goes back to it by rewinding its History (the songs after it go back to come),
    // and a song of another context (autoplay's) starts a History of its own. So History as the page showed it, with
    // the song that was playing, is carried on (_carry) ahead of what Spotify records once the song picked is playing.
    // _carryTarget is the song picked; _carryPhase 0 until it plays, 1 while it plays (_carryBase follows the newest song
    // Spotify records meanwhile, all of which the carry already stands for), 2 once it has moved on (Spotify's songs
    // after _carryBase follow the carry). Let go once Spotify has recorded a whole History's worth since.
    NSArray<SPTPlayerTrack *> *_carry;
    SPTPlayerTrack *_carryTarget, *_carryFrom, *_carryBase;
    NSInteger _carryPhase;

    BOOL _needsSync, _disappeared;
    BOOL _badgeRefreshPending;
    UILabel *_empty;
    UISearchTextField *_search;
    UITextBorderStyle _searchBorderStyle;
    BOOL _bareSearch;
    UIVisualEffectView *_searchMaterial;
    UIButton *_jump;
    NSString *_query;
    SGRQueueUpNextHeader *_upNext;
    // The sections as shown, and the blend into the first song to come.
    NSArray<SGRQueueGroup *> *_groups;
    NSString *_blendText;
    BOOL _placed;
    // The Music app's snapping between rest and History: where a drag started, and its tick.
    CGFloat _dragStart;
    BOOL _hapticArmed;
    // The heading held under the toggles at the top and the section it was last set for (NSNotFound once the list
    // changed, so it is set again), the section held now (NSNotFound for none), and the line in the list's visible frame
    // above which its rows are out of sight (0 while nothing is held).
    SGRQueueMusicHeader *_pinnedHeading;
    NSInteger _pinnedSection, _heldSection;
    CGFloat _cut;
    // A new song playing (a pick, a skip, the song ending): the song after it, by historyKey, and where it stood on screen
    // a moment ago. The list is put at rest at once, so the thumbnail and the title, which follow its offset, stay where
    // they are, and its rows slide up from where they stood (slideRowsBy:), as the Music app's rows move when its queue
    // changes. _slideDelta is the slide's distance and _slideStart its time,
    // for a report that reloads the rows while they are still on their way.
    NSString *_anchorKey;
    CGFloat _anchorY, _slideDelta;
    CFTimeInterval _slideStart;
    // The new song's own row as it stood a moment ago (a picture of it, and its frame in the list's visible frame), which
    // rises into the room at the top where the player's thumbnail and title stand (risePicked).
    UIView *_pickedSnap;
    CGRect _pickedFrame;
    // How far the rows still stood below their places when a report reloaded them mid-slide, read off what is on screen
    // (the slide is a spring, far ahead of a straight line), so the new rows carry on from there rather than jump back.
    CGFloat _slideRemaining;
    // The songs to come before the one picked, as they stood a moment ago (pictures and frames in the list's visible
    // frame): they move up with the rows after them and fade, rather than vanish and leave a gap (carryOffSkipped:).
    NSArray<UIView *> *_skippedSnaps;
    NSArray<NSValue *> *_skippedFrames;
    // A song of History picked: the list glides back down to rest as the Music app's does at the tap,
    // the thumbnail, the title and the toggles coming
    // down with it. _returning while it glides; what Spotify reports meanwhile is held (_heldShow, showTracks:'s
    // arguments) and shown once it is at rest, so the rows are not reloaded under the move.
    BOOL _returning;
    NSArray *_heldShow;
    NSUInteger _returnGeneration;

    NSDictionary<NSIndexPath *, SGRQueueArtwork *> *_descriptors;
    // Share pixels by source and size, never by the URI of the song that requested them.
    NSCache<NSArray *, UIImage *> *_covers;
    NSMutableDictionary<NSArray *, SGRQueueCoverRequest *> *_coming;

    // A finger is moving a row: the list is not reloaded under it, and the queue Spotify reported meanwhile is shown once
    // it lets go.
    BOOL _reordering;
    BOOL _collectingDrop;
    dispatch_block_t _heldRead;
    NSArray *(^_pendingMove)(id<SGRQueueSnapshot>);
    BOOL _movedRow, _finishingDrop, _optimisticMove;
    id _dragSnapshot;
    NSIndexPath *_dragSource, *_dragDestination;
    NSUInteger _dragGeneration;
    // The row a finger is moving, drawn lifted (lift:).
    __weak UITableViewCell *_lifted;

    // The submitted move's playback ID and queue revision. Track metadata can change within that revision.
    NSArray *_submittedKey;
    // Until when (CACurrentMediaTime) a read of that revision may still predate the move: Spotify can answer before it
    // applies setQueue. Past it, a move still unanswered within its revision is taken as rejected (kSubmittedWait).
    CFTimeInterval _submittedUntil;

    // Only the Music page holds an editable snapshot, and only until the next state fallback or edit.
    id _snapshot;
    id _reportPlayer, _dragPlayer;
    NSArray *_reportedKey, *_completedKey;
    BOOL _fetching;
    NSUInteger _fetchGeneration;
}

- (void)dealloc {
    [self stopCoversExcept:nil];
}

- (instancetype)init {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = SGL(@"settings.player.queue.title", @"Playing Next");
    _groups = @[];
    return self;
}

- (instancetype)initMusicStyle {
    if (!(self = [super initWithStyle:UITableViewStyleGrouped])) return nil;
    self.title = SGL(@"settings.player.queue.title", @"Playing Next");
    _musicStyle = YES;
    _hiddenHistory = [NSMutableOrderedSet orderedSet];
    _embedded = YES;
    _groups = @[];
    _pinnedSection = _heldSection = NSNotFound;
    return self;
}

- (void)loadView {
    SGRQueueAttachedTable *table = _musicStyle
        ? [[SGRQueueTableView alloc] initWithFrame:CGRectZero style:UITableViewStyleGrouped]
        : [[SGRQueueAttachedTable alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    table.delegate = self;
    table.dataSource = self;
    __weak typeof(self) weakSelf = self;
    table.visibilityChanged = ^{ [weakSelf tableVisibilityChanged]; };
    self.tableView = table;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    if (!self.embedded) {
        self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose
                                                                                             target:self action:@selector(close)];
    }
    self.tableView.backgroundColor = UIColor.clearColor;
    if (_musicStyle) {
        UITableView *table = self.tableView;
        table.separatorStyle = UITableViewCellSeparatorStyleNone;
        table.sectionHeaderTopPadding = 0;
        table.sectionFooterHeight = CGFLOAT_MIN;
        table.estimatedSectionFooterHeight = 0;
        table.estimatedSectionHeaderHeight = 0;
        table.estimatedRowHeight = 0;
        table.cellLayoutMarginsFollowReadableWidth = NO;
        table.tableHeaderView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 0, CGFLOAT_MIN)];
        table.rowHeight = kMusicCoverSide + 2 * kMusicRowPad;
        [table registerClass:SGRQueueMusicHeader.class forHeaderFooterViewReuseIdentifier:@"heading"];
        [table registerClass:UITableViewHeaderFooterView.class forHeaderFooterViewReuseIdentifier:@"controls"];
        // The Music app's grips on the songs to come: the table stays in editing mode, rows still picked with a tap.
        table.allowsSelectionDuringEditing = YES;
        table.editing = YES;
    }
    [self installSearch];
    _empty = [UILabel new];
    _empty.font = SGCategoryCappedFont(UIFontTextStyleBody, UIFontWeightRegular, UIContentSizeCategoryAccessibilityMedium);
    _empty.textColor = self.embedded ? SGRSecondary() : SGRStockSecondary();
    _empty.textAlignment = NSTextAlignmentCenter;
    _empty.numberOfLines = 0;
    if (_musicStyle) {
        // With nothing to come, a message as the Music app's queue shows one: in white at 0.45, under the toggles rather than over the middle of the list (placeEmpty).
        _empty.textColor = [UIColor colorWithWhite:1 alpha:kMusicEmptyAlpha];
    }
    _upNext = [[SGRQueueUpNextHeader alloc] initWithReuseIdentifier:nil];
    if (!self.embedded) _upNext.title.textColor = SGRStockSecondary();
    [_upNext.blend setInk:_upNext.title.textColor];
    _covers = [NSCache new];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(coversChanged:) name:SGAlbumCoverChanged object:nil];
    _coming = [NSMutableDictionary dictionary];
    self.tableView.accessibilityIdentifier = @"retrine.queue";
    SPTPlayerState *state = SGPlayerState();
    _reportedKey = reportKey(state);
    _needsSync = YES;
    [self showPlayerState:state key:_reportedKey];
    SGAddPlayerStateObserver(self);
    // Both are posted on the main thread.
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserver:self selector:@selector(showBlend) name:SGAutoMixTransitionDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(showBlend) name:SGAutoMixPlayerOptionsDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(djQueueChanged) name:SGDJQueueDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(refreshBadgeStyle) name:SGRExplicitBadgeDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(suspendQueue) name:UIApplicationWillResignActiveNotification object:nil];
    [center addObserver:self selector:@selector(syncVisibleQueue) name:UIApplicationDidBecomeActiveNotification object:nil];
}

// Only the upcoming section owns the transition from current to next, never History.
- (void)showBlend {
    if (![self queueIsVisible]) {
        [self suspendQueue];
        return;
    }
    if (_reordering || _collectingDrop) return;
    NSString *text = _query.length ? nil : blendInto(_tracks.firstObject);
    if (_musicStyle) {
        if (_blendText == text || [_blendText isEqualToString:text]) return;
        _blendText = text;
        NSUInteger first = [self firstUpcomingSection];
        SGRQueueMusicHeader *header = first == NSNotFound ? nil : (id)[self.tableView headerViewForSection:(NSInteger)first];
        if ([header isKindOfClass:SGRQueueMusicHeader.class]) {
            [header.blend setText:text];
            [header setNeedsLayout];
        }
        _pinnedSection = NSNotFound;
        [self.tableView beginUpdates];
        [self.tableView endUpdates];
        [self reportScroll];
        return;
    }
    SGRQueueBlendView *blend = _upNext.blend;
    if (blend.label.text == text || [blend.label.text isEqualToString:text]) return;
    [blend setText:text];
    [_upNext setNeedsLayout];
    [self.tableView beginUpdates];
    [self.tableView endUpdates];
}

// The Up Next header's height for the table's width: the heading, and the blend when there is one, measured at the
// margins the header was last given (the table's own until it has been laid out once).
- (CGFloat)upNextHeight {
    UITableView *table = self.tableView;
    SGRQueueBlendView *blend = _upNext.blend;
    _upNext.title.font = SGCategoryCappedFont(UIFontTextStyleHeadline, UIFontWeightSemibold, UIContentSizeCategoryAccessibilityMedium);
    BOOL showsBlend = blend.label.text.length > 0;
    blend.hidden = !showsBlend;
    if (UIEdgeInsetsEqualToEdgeInsets(blend.layoutMargins, UIEdgeInsetsZero)) blend.layoutMargins = table.layoutMargins;
    return [_upNext headingHeight] + (showsBlend ? [blend heightForWidth:table.bounds.size.width] : 0);
}

- (void)close {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (BOOL)queueIsVisible {
    return !_disappeared && queueViewIsVisible(self.viewIfLoaded);
}

- (void)suspendQueue {
    if (_reordering) {
        [self finishReordering:SGRQueueDragDisappear];
        return;
    }
    _heldRead = nil;
    _pendingMove = nil;
    [_search resignFirstResponder];
    [SGRExtraCovers() changed];
    _needsSync = YES;
    _fetchGeneration++;
    _fetching = NO;
    _snapshot = nil;
    // A move still within its wait stays submitted, so a quick hide and show (a cancelled swipe, Notification Center)
    // cannot take the old queue for Spotify's or send the move twice; the read on the way back waits out the rest
    // (refreshQueue). One past its wait, whose deadline went with the fetch, is let go.
    if (_submittedKey && queueNow() >= _submittedUntil) [self releaseSubmission];
    _completedKey = nil;
    _returnGeneration++;
    _returning = NO;
    _heldShow = nil;
    [self stopCoversExcept:nil];
}

- (void)syncVisibleQueue {
    if (![self queueIsVisible]) return;
    if (_reportedKey && !_fetching && ![_reportedKey isEqual:_completedKey]) _needsSync = YES;
    if (_needsSync) [self takeState:SGPlayerState()];
    [self repaintVisibleArtwork];
}

- (void)updateQueueVisibility {
    if ([self queueIsVisible]) {
        [self syncVisibleQueue];
    } else if (_reordering) {
        [self finishReordering:SGRQueueDragDisappear];
    } else {
        [self suspendQueue];
    }
}

- (void)tableVisibilityChanged {
    if (self.viewIfLoaded.window) _disappeared = NO;
    [self updateQueueVisibility];
    if (self.visibilityChanged) self.visibilityChanged();
}

- (void)resumeQueueOnAppearance {
    _disappeared = NO;
    [self syncVisibleQueue];
    if ([self queueIsVisible]) [self updateHistoryVisibility];
}

- (void)viewIsAppearing:(BOOL)animated {
    [super viewIsAppearing:animated];
    [self resumeQueueOnAppearance];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (_disappeared) [self resumeQueueOnAppearance];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    if (_reordering) _disappeared = YES;
    [self finishReordering:SGRQueueDragDisappear];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    _disappeared = YES;
    [self suspendQueue];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    _empty.font = SGCategoryCappedFont(UIFontTextStyleBody, UIFontWeightRegular, UIContentSizeCategoryAccessibilityMedium);
}

#import "Redesigned/Player/PlayerQueueHistory.inc"

- (void)noteAdvanceAtRest:(SPTPlayerTrack *)current {
    UITableView *table = self.tableView;
    NSString *currentKey = historyKey(current);
    if (!currentKey || [currentKey isEqualToString:historyKey(_current) ?: @""]) return;
    NSUInteger at = NSNotFound, byURI = NSNotFound;
    NSString *uri = SGURIString(current.URI);
    for (NSUInteger i = 0; i < _tracks.count; i++) {
        if ([historyKey(_tracks[i]) isEqualToString:currentKey]) {
            at = i;
            break;
        }
        if (byURI == NSNotFound && uri && [SGURIString(_tracks[i].URI) isEqualToString:uri]) byURI = i;
    }
    // Diagnostic (docs/tweaks.md, Queue): what the list knew when the playing song changed, so a pick that jumps instead
    // of rising can be read from `make log`.
    SGLog(@"redesign queue: playing song changed to %@ (uid %@), found by uid pair at %ld, by URI alone at %ld of %lu to come; offset %.0f, rest %.0f",
          uri, queueValue(current, @"UID"), at == NSNotFound ? -1L : (long)at, byURI == NSNotFound ? -1L : (long)byURI,
          (unsigned long)_tracks.count, table.contentOffset.y, [self restOffset]);
    // The song that began playing is its row by URI when the queue's uid for it is not the one the row carries.
    if (at == NSNotFound) at = byURI;
    _pickedSnap = nil;
    _skippedSnaps = nil;
    _skippedFrames = nil;
    // The songs before it, skipped: pictures of the rows still on screen, carried off with the rows (carryOffSkippedBy:).
    if (at != NSNotFound && at > 0) {
        NSMutableArray<UIView *> *snaps = [NSMutableArray array];
        NSMutableArray<NSValue *> *frames = [NSMutableArray array];
        for (NSUInteger i = 0; i < at; i++) {
            NSString *skippedKey = historyKey(_tracks[i]);
            NSIndexPath *path = skippedKey ? [self pathOfKey:skippedKey history:NO] : nil;
            if (!path || path.section >= table.numberOfSections || path.row >= [table numberOfRowsInSection:path.section]) continue;
            UITableViewCell *cell = [table cellForRowAtIndexPath:path];
            if (!cell || cell.hidden || cell.alpha <= 0.01) continue;
            CGRect frame = cell.frame;
            frame.origin.y -= table.contentOffset.y;
            if (CGRectGetMaxY(frame) <= _cut || CGRectGetMinY(frame) >= table.bounds.size.height) continue;
            UIView *snap = [cell snapshotViewAfterScreenUpdates:NO];
            if (!snap) continue;
            [snaps addObject:snap];
            [frames addObject:[NSValue valueWithCGRect:frame]];
        }
        if (snaps.count) {
            _skippedSnaps = snaps;
            _skippedFrames = frames;
        }
    }
    NSString *pickedKey = at == NSNotFound ? nil : historyKey(_tracks[at]);
    NSIndexPath *picked = pickedKey ? [self pathOfKey:pickedKey history:NO] : nil;
    UITableViewCell *pickedCell = picked && picked.section < table.numberOfSections && picked.row < [table numberOfRowsInSection:picked.section]
        ? [table cellForRowAtIndexPath:picked] : nil;
    if (pickedCell && !pickedCell.hidden && pickedCell.alpha > 0.01) {
        CGRect frame = pickedCell.frame;
        frame.origin.y -= table.contentOffset.y;
        if (CGRectGetMaxY(frame) > 0 && CGRectGetMinY(frame) < table.bounds.size.height) {
            _pickedSnap = [pickedCell snapshotViewAfterScreenUpdates:NO];
            _pickedFrame = frame;
        }
    }
    if (at == NSNotFound || at + 1 >= _tracks.count) return;
    NSString *key = historyKey(_tracks[at + 1]);
    NSIndexPath *path = key ? [self pathOfKey:key history:NO] : nil;
    if (!path || path.section >= table.numberOfSections || path.row >= [table numberOfRowsInSection:path.section]) return;
    CGRect row = [table rectForRowAtIndexPath:path];
    CGFloat y = CGRectGetMinY(row) - table.contentOffset.y;
    BOOL shown = y > -row.size.height && y < table.bounds.size.height;
    SGLog(@"redesign queue: anchor row is %@ at %.0f", shown ? @"on screen" : @"off screen", y);
    if (shown) {
        _anchorKey = key;
        _anchorY = y;
    }
}

- (NSIndexPath *)pathOfKey:(NSString *)key history:(BOOL)history {
    for (NSUInteger s = 0; s < _groups.count; s++) {
        if (!(history ? _groups[s].history : _groups[s].upcoming)) continue;
        NSArray<SPTPlayerTrack *> *tracks = _groups[s].tracks;
        for (NSUInteger r = 0; r < tracks.count; r++) {
            if ([historyKey(tracks[r]) isEqualToString:key]) return [NSIndexPath indexPathForRow:(NSInteger)r inSection:(NSInteger)s];
        }
    }
    return nil;
}

- (void)showTracks:(NSArray *)next past:(NSArray *)past current:(SPTPlayerTrack *)current dj:(SGDJPlayableSnapshot *)snapshot {
    if (_reordering || _returning || _collectingDrop) {
        _heldShow = @[next ?: NSNull.null, past ?: NSNull.null, current ?: NSNull.null, snapshot ?: NSNull.null];
        return;
    }
    dispatch_block_t restore = [self readingPositionFor:current];
    if (_musicStyle && !_query.length && !restore && self.isViewLoaded && self.tableView.window) [self noteAdvanceAtRest:current];
    _displayedDJ = snapshot;
    _tracks = snapshot ? snapshot.tracks : queueTracks(next, kMaxRows, NO);
    _past = past;
    // An empty reverse before the queue answers isn't authoritative. Keep the rows being read,
    // not a pending offset: the fetch then anchors wherever the user has moved in the meantime.
    BOOL holdHistory = restore && !past.count && _reportedKey && !_completedKey && self.tableView.contentOffset.y < [self restOffset];
    NSArray *history = holdHistory ? _history : queueTracks(past, NSUIntegerMax, YES);
    // Carried on from a pick (see _carry): what the page showed, then what Spotify has recorded since the song picked
    // played (nothing before), each song once, at its latest place, never the song playing.
    BOOL carried = _musicStyle && _carry && !holdHistory;
    if (carried) history = _carryPhase < 2 ? @[] : [self carriedOn:history];
    _history = history.count > kHistoryRows ? [history subarrayWithRange:NSMakeRange(history.count - kHistoryRows, kHistoryRows)] : history;
    if (_musicStyle && _hiddenHistory.count) {
        _history = [_history filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(SPTPlayerTrack *track, NSDictionary *bindings) {
            return ![self->_hiddenHistory containsObject:historyKey(track)];
        }]];
    }
    if (carried) {
        NSMutableArray<SPTPlayerTrack *> *kept = [NSMutableArray array];
        NSMutableSet<NSString *> *seen = [NSMutableSet set];
        NSArray<SPTPlayerTrack *> *all = [_carry arrayByAddingObjectsFromArray:_history];
        for (SPTPlayerTrack *track in all.reverseObjectEnumerator) {
            NSString *key = historyKey(track);
            if ((key && [seen containsObject:key]) || sameSong(track, current)) continue;
            if (key) [seen addObject:key];
            [kept insertObject:track atIndex:0];
            if (kept.count == kHistoryRows) break;
        }
        _history = kept;
    }
    _current = current;
    _showsHistory = SGFlag(SGRKeyPlayerQueueHistory, YES);
    [self presentGroupsRestoring:restore];
}

- (void)presentGroupsRestoring:(dispatch_block_t)restore {
    NSArray *signature = [self signature];
    // Rebuilt every time, so the rows hold the very objects Spotify reported last (a move hands them back).
    _groups = _musicStyle ? [self musicGroups] : [self sheetGroups];
    if (_query.length) [self filterGroups];
    [self reconcileArtwork:SGPlayerState() repaint:[_signature isEqual:signature]];
    if (![_signature isEqual:signature]) {
        _signature = signature;
        _empty.text = _query.length ? SGL(@"settings.player.queue.no_matches", @"No matching tracks.")
            : _musicStyle ? SGL(@"settings.player.queue.empty_music", @"No songs are in the queue.")
                          : SGL(@"settings.player.queue.empty", @"Nothing is playing next.");
        if (_musicStyle) [self placeEmpty];
        else self.tableView.backgroundView = (_query.length ? _groups.count : _tracks.count || (_showsHistory && _history.count) || _current) ? nil : _empty;
        _pinnedSection = NSNotFound;
        if (_musicStyle && !restore) {
            _placed = NO;
            _slideRemaining = [self slideOnScreen];
        }
        [self reloadRestoring:restore];
        // Taken by a slide placing started, or left unused where placing stopped early (not at rest, a finger on the
        // list, gliding back): never left for a later placing to slide by.
        _slideRemaining = 0;
    }
    [self showBlend];
}

static char kCellBadgeKey;

- (void)refreshBadgeStyle {
    if (_reordering) {
        _badgeRefreshPending = YES;
        return;
    }
    _badgeRefreshPending = NO;
    UITableView *table = self.tableView;
    for (NSIndexPath *path in table.indexPathsForVisibleRows) {
        UITableViewCell *cell = [table cellForRowAtIndexPath:path];
        UIListContentConfiguration *content = (id)cell.contentConfiguration;
        if (![content isKindOfClass:UIListContentConfiguration.class]) continue;
        SPTPlayerTrack *track = [self trackAt:path];
        SGRExplicitBadgeStyle shown = shownBadge(track);
        if ([objc_getAssociatedObject(cell, &kCellBadgeKey) isEqual:@(shown)]) continue;
        [self setTitleIn:content cell:cell track:track shown:shown];
        cell.contentConfiguration = content;
    }
}

- (void)setTitleIn:(UIListContentConfiguration *)content cell:(UITableViewCell *)cell track:(SPTPlayerTrack *)track shown:(SGRExplicitBadgeStyle)shown {
    NSAttributedString *marked = markedTitle(track, content.textProperties.font, shown, content.secondaryTextProperties.color);
    if (marked) content.attributedText = marked;
    else content.text = track.trackTitle;
    objc_setAssociatedObject(cell, &kCellBadgeKey, @(shown), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSArray *)signature {
    return @[_query ?: @"", @(SGRExplicitBadgeStyleNow()), @(_showsHistory), _showsHistory ? signatureOf(_history) : @[], signatureOf(_current ? @[_current] : @[]),
             signatureOf(_tracks), _musicStyle ? [self sourcesOf:_tracks] : @[], @(_musicStyle && (_optimisticMove || queueEditable(_snapshot, _reportPlayer)))];
}

// The sheet's three sections: History, Now Playing and Up Next, the last under its own heading.
- (NSArray<SGRQueueGroup *> *)sheetGroups {
    SGRQueueGroup *history = groupOf(_history.count ? SGL(@"settings.player.queue.history", @"History") : nil, nil, _history, NO);
    SGRQueueGroup *now = groupOf(_current ? SGL(@"settings.player.queue.now", @"Now Playing") : nil, nil, _current ? @[_current] : @[], NO);
    now.nowPlaying = YES;
    SGRQueueGroup *next = groupOf(nil, nil, _tracks, YES);
    next.upNext = YES;
    return _showsHistory ? @[history, now, next] : @[now, next];
}

- (NSArray<NSNumber *> *)sourcesOf:(NSArray<SPTPlayerTrack *> *)tracks {
    NSMutableArray<NSNumber *> *sources = [NSMutableArray arrayWithCapacity:tracks.count];
    for (SPTPlayerTrack *track in tracks) [sources addObject:@(sourceOf(track))];
    return sources;
}

// The line under Continue Playing, where the Music app names what playing started from ("From " and the container's
// name, under its heading): an album's title, read off its songs (album_title, the key
// SGLastTrack.m reads) while the context playing is that album. Nil for any other context, a playlist included: its
// name is in nothing Retrine reads from Spotify.
static NSString *playingFrom(NSArray<SPTPlayerTrack *> *run) {
    NSString *context = SGURIString(SGPlayerState().contextURI);
    if (![context hasPrefix:@"spotify:album:"]) return nil;
    for (SPTPlayerTrack *track in run) {
        id album = [track.metadata isKindOfClass:NSDictionary.class] ? track.metadata[@"album_title"] : nil;
        id albumURI = [track.metadata isKindOfClass:NSDictionary.class] ? track.metadata[@"album_uri"] : nil;
        // A song of another album (a run Spotify could mark as the context's) names nothing.
        if ([albumURI isKindOfClass:NSString.class] && ![albumURI isEqualToString:context]) continue;
        if ([album isKindOfClass:NSString.class] && [album length])
            return [NSString stringWithFormat:SGL(@"settings.player.queue.from", @"From %@"), album];
    }
    return nil;
}

// The Music app's: History, then the songs to come in runs by where they come from, each under its heading. The song
// playing has none, being the player's own title over the list.
- (NSArray<SGRQueueGroup *> *)musicGroups {
    NSMutableArray<SGRQueueGroup *> *groups = [NSMutableArray array];
    if (_showsHistory && _history.count) {
        SGRQueueGroup *history = groupOf(SGL(@"settings.player.queue.history", @"History"), nil, _history, NO);
        history.history = YES;
        [groups addObject:history];
    }
    SGRQueueGroup *controls = groupOf(nil, nil, @[], NO);
    controls.controls = YES;
    [groups addObject:controls];
    BOOL context = NO;
    NSMutableArray<SPTPlayerTrack *> *run = nil;
    SGRQueueSource runSource = SGRQueueSourceContext;
    for (SPTPlayerTrack *track in [_tracks arrayByAddingObject:(id)NSNull.null]) {
        BOOL end = track == (id)NSNull.null;
        SGRQueueSource source = end ? runSource : sourceOf(track);
        if (run.count && (end || source != runSource)) {
            NSString *title, *subtitle = nil;
            if (runSource == SGRQueueSourceQueued) {
                title = SGL(@"settings.player.queue.playing_next", @"Playing Next");
            } else if (runSource == SGRQueueSourceAutoplay) {
                title = context ? SGL(@"settings.player.queue.autoplay", @"Autoplay") : SGL(@"settings.player.queue.continue", @"Continue Playing");
                subtitle = SGL(@"settings.player.queue.autoplaying", @"Autoplaying similar music");
            } else {
                title = SGL(@"settings.player.queue.continue", @"Continue Playing");
                subtitle = playingFrom(run);
                context = YES;
            }
            [groups addObject:groupOf(title, subtitle, run, YES)];
            run = nil;
        }
        if (end) break;
        if (!run) run = [NSMutableArray array];
        runSource = source;
        [run addObject:track];
    }
    return groups;
}

- (NSUInteger)firstUpcomingSection {
    for (NSUInteger i = 0; i < _groups.count; i++) {
        if (_groups[i].upcoming && _groups[i].tracks.count) return i;
    }
    return NSNotFound;
}

- (NSUInteger)controlsSection {
    for (NSUInteger i = 0; i < _groups.count; i++) if (_groups[i].controls) return i;
    return NSNotFound;
}

#import "Redesigned/Player/PlayerQueueSearch.inc"
#import "Redesigned/Player/PlayerQueueLayout.inc"

// A move given up on: the next read of its revision is Spotify's word on the queue and a write base again.
- (void)releaseSubmission {
    _submittedKey = nil;
    _submittedUntil = 0;
    _optimisticMove = NO;
}

// Restore the display. A failed read (`retry` NO) keeps the submitted revision, so the old queue still cannot carry
// another move; the deadline (`retry` YES) gives the move up, rejected within its revision or never answered, and reads
// the queue again, which then gives the grips their write base back.
- (void)restorePlayerStateRetrying:(BOOL)retry {
    if (_reordering) {
        __weak typeof(self) weakSelf = self;
        _heldRead = ^{ [weakSelf restorePlayerStateRetrying:retry]; };
        return;
    }
    _pendingMove = nil;
    _optimisticMove = NO;
    _snapshot = nil;
    SPTPlayerState *state = SGPlayerState();
    NSArray *key = reportKey(state);
    _reportedKey = retry || [_submittedKey isEqual:key.firstObject] ? key : nil;
    if (retry) [self releaseSubmission];
    [self showPlayerState:state key:key];
    if (retry && key) [self refreshQueue];
}

- (void)refreshQueue {
    if (![self queueIsVisible]) {
        [self suspendQueue];
        return;
    }
    id<SGRQueuePlayer> player = _reportPlayer;
    if (![player respondsToSelector:@selector(fetchQueue:on:)]) {
        [self restorePlayerStateRetrying:NO];
        return;
    }
    NSUInteger generation = ++_fetchGeneration;
    _fetching = YES;
    NSArray *reported = _reportedKey;
    __weak typeof(self) weakSelf = self;
    queueAfter(kFetchTimeout, ^{
        typeof(self) self = weakSelf;
        if (!self || generation != self->_fetchGeneration) return;
        if (![self queueIsVisible]) { [self suspendQueue]; return; }
        BOOL retry = self->_optimisticMove || [self->_submittedKey isEqual:reported.firstObject] ||
            (self->_reportedKey && ![self->_reportedKey isEqual:reported]);
        self->_fetchGeneration++;
        self->_fetching = NO;
        [self restorePlayerStateRetrying:retry];
    });
    CFTimeInterval asked = queueNow();
    [player fetchQueue:^(id<SGRQueueSnapshot> queue) {
        typeof(self) self = weakSelf;
        if (!self) return;
        void (^logRead)(NSString *) = ^(NSString *disposition) {
            SGLog(@"redesign queue: read %tu after %.0f ms: %@", generation, (queueNow() - asked) * 1000, disposition);
        };
        if (generation != self->_fetchGeneration || !self->_fetching) { logRead(@"stale generation"); return; }
        if ((id)player != SGPublishedPlayer()) { [self takeState:SGPlayerState()]; return; }
        if (![self queueIsVisible]) { logRead(@"not visible"); [self suspendQueue]; return; }
        self->_fetching = NO;
        if (self->_reportedKey != reported) {
            logRead(@"superseded report");
            // A newer state is already on screen. Fetch for that report, not the one that just completed.
            self->_fetchGeneration++;
            if (self->_reportedKey) [self refreshQueue];
            return;
        }
        if (![queue respondsToSelector:@selector(nextTracks)] || ![queue respondsToSelector:@selector(prevTracks)] ||
            ![queue respondsToSelector:@selector(track)] ||
            (queue.nextTracks && ![queue.nextTracks isKindOfClass:NSArray.class]) ||
            (queue.prevTracks && ![queue.prevTracks isKindOfClass:NSArray.class]) ||
            (queue.track && ![queue.track isKindOfClass:NSClassFromString(@"SPTPlayerTrack")])) {
            logRead(@"invalid snapshot");
            if (!self->_submittedKey) self->_fetchGeneration++;
            [self restorePlayerStateRetrying:NO];
            return;
        }
        // Spotify can answer the post-drop fetch before applying setQueue. Keep the optimistic
        // rows and leave the deadline armed until a new revision, even if this read looks editable.
        self->_completedKey = reported;
        if ([self->_submittedKey isEqual:reported.firstObject]) {
            CFTimeInterval left = self->_submittedUntil - queueNow();
            if (left > 0) {
                logRead(@"same-revision wait");
                // Still within the move's wait. Its own deadline may have gone with a suspension: the move is given up
                // once the wait is out, whichever of this and refreshQueue's deadline comes first.
                queueAfter(MAX(0.05, left), ^{
                    typeof(self) self = weakSelf;
                    if (!self || generation != self->_fetchGeneration || ![self->_submittedKey isEqual:reported.firstObject]) return;
                    if (![self queueIsVisible]) { [self suspendQueue]; return; }
                    self->_fetchGeneration++;
                    self->_fetching = NO;
                    [self restorePlayerStateRetrying:YES];
                });
                return;
            }
            // Past the wait the move did not take: this read is the queue as Spotify has it.
            [self releaseSubmission];
        }
        logRead(@"accepted");
        self->_fetchGeneration++;
        if (self->_reordering) {
            self->_heldRead = ^{ [weakSelf acceptQueue:queue]; };
        } else [self acceptQueue:queue];
    } on:dispatch_get_main_queue()];
}

- (void)acceptQueue:(id<SGRQueueSnapshot>)queue {
    NSArray *(^move)(id<SGRQueueSnapshot>) = _pendingMove;
    _pendingMove = nil;
    if (_musicStyle) {
        _snapshot = queue;
        [self releaseSubmission];
    }
    [self noteHistory:queue.prevTracks current:queue.track];
    NSArray *submitted = nil;
    if (move && _reportPlayer == SGPublishedPlayer() && [_reportedKey isEqual:reportKey(SGPlayerState())] &&
        queueEditable(queue, _reportPlayer)) {
        submitted = move(queue);
        if (submitted) [self submitTracks:submitted snapshot:queue];
    }
    [self showTracks:submitted ?: queue.nextTracks past:queue.prevTracks current:queue.track dj:nil];
    [self takeState:SGPlayerState()];
}

- (void)playerStateDidReport:(SPTPlayerState *)state {
    if (!self.isViewLoaded) return;
    // History may not have received this publication yet; its notification resolves the miss.
    if (_displayedDJ && _djOwned && _reportPlayer == SGPublishedPlayer() && djOwnsQueue(state) &&
        [self queueIsVisible] && !SGDJQueuePlayableSnapshot()) return;
    [self takeState:state];
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    [self playerStateDidReport:state];
}

#import "Redesigned/Player/PlayerQueueCovers.inc"

#import "Redesigned/Player/PlayerQueueRows.inc"

#import "Redesigned/Player/PlayerQueueMoves.inc"

- (BOOL)canReplay:(SGRQueueGroup *)group {
    return _musicStyle && group.history &&
        [SGPlayerInstance() respondsToSelector:NSSelectorFromString(@"skipToPreviousTrackWithOptions:track:")] &&
        [NSClassFromString(@"SPTSkipPrevOptions") instancesRespondToSelector:NSSelectorFromString(@"setOverrideRestrictions:")];
}

// What Spotify can play for a row of History, as Spotify reported it: the song in its own History, gone back to
// (`back`), or, for a row only the page keeps (a carry, see _carry), the song among those to come, skipped ahead to.
// Nil when Spotify has the song in neither: the row then plays nothing.
- (SPTPlayerTrack *)replayable:(SPTPlayerTrack *)track back:(BOOL *)back {
    if (back) *back = NO;
    if (!track) return nil;
    NSArray<SPTPlayerTrack *> *past = queueTracks(_past, NSUIntegerMax, YES);
    NSUInteger at = [past indexOfObjectIdenticalTo:track];
    if (at == NSNotFound) at = lastIndexOf(past, track);
    NSString *key = historyKey(track), *uri = SGURIString(track.URI);
    if (at != NSNotFound && (past[at] == track || [historyKey(past[at]) isEqual:key])) {
        if (back) *back = YES;
        return past[at];
    }
    BOOL canSkip = [SGPlayerInstance() respondsToSelector:@selector(skipToNextTrackWithOptions:track:)];
    NSUInteger byURI = NSNotFound;
    for (NSUInteger i = 0; i < _tracks.count; i++) {
        if (_tracks[i] == track || (key && [historyKey(_tracks[i]) isEqualToString:key])) return canSkip ? _tracks[i] : nil;
        if (byURI == NSNotFound && uri.length && [SGURIString(_tracks[i].URI) isEqualToString:uri]) byURI = i;
    }
    if (at != NSNotFound) {
        if (back) *back = YES;
        return past[at];
    }
    return canSkip && byURI != NSNotFound ? _tracks[byURI] : nil;
}

- (void)hideFromHistory:(NSArray<SPTPlayerTrack *> *)tracks {
    for (SPTPlayerTrack *track in tracks) {
        NSString *key = historyKey(track);
        if (!key) continue;
        [_hiddenHistory removeObject:key];
        [_hiddenHistory addObject:key];
    }
    while (_hiddenHistory.count > kHistoryRows + kMaxRows) [_hiddenHistory removeObjectAtIndex:0];
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:YES];
    SPTPlayerTrack *track = [self trackAt:path];
    SGRQueueGroup *group = [self groupAt:path.section];
    if (!track) return;
    if ([self canReplay:group]) {
        BOOL back = NO;
        SPTPlayerTrack *spotify = [self replayable:track back:&back];
        if (!spotify) return;
        NSUInteger at = back ? NSNotFound : [_tracks indexOfObjectIdenticalTo:spotify];
        BOOL djPick = !back && _displayedDJ;
        if (djPick && !SGDJQueueSelectOccurrence(_displayedDJ, at)) return;
        [self carryHistoryTo:spotify replaying:track];
        [self returnToRest];
        if (back) {
            [self replay:spotify];
        } else {
            // Kept by the page only, the song is among the songs to come (gone back there when Spotify rewound): played
            // as a pick of it, the songs before it left out of History.
            if (at != NSNotFound && at > 0) [self hideFromHistory:[_tracks subarrayWithRange:NSMakeRange(0, at)]];
            if (!djPick) [SGPlayerInstance() skipToNextTrackWithOptions:nil track:spotify];
        }
        return;
    }
    if (!group.upcoming) return;
    SGDJPlayableSnapshot *snapshot = _displayedDJ;
    NSUInteger at = group.positions ? group.positions[path.row].unsignedIntegerValue : (NSUInteger)path.row;
    for (NSInteger i = 0; !group.positions && i < path.section; ++i) {
        SGRQueueGroup *before = [self groupAt:i];
        if (before.upcoming) at += before.tracks.count;
    }
    id<SPTPlayer> player = nil;
    if (snapshot) {
        if (!SGDJQueueSelectOccurrence(snapshot, at)) return;
    } else {
        player = SGPlayerInstance();
        if (![player respondsToSelector:@selector(skipToNextTrackWithOptions:track:)]) return;
    }
    // The Music app plays the picked song next and drops the ones before it; Spotify keeps them as played, so History
    // leaves them out.
    if (_musicStyle) {
        if (at > 0) [self hideFromHistory:[_tracks subarrayWithRange:NSMakeRange(0, at)]];
        [self carryHistoryTo:track replaying:nil];
        // Picked with History pulled down: the list glides back to rest at the tap, as for a song of History, and the
        // change is shown from there (the rows sliding up, the song picked rising) rather than the thumbnail and the
        // title jumping to the top.
        if (self.tableView.contentOffset.y < [self restOffset] - 1.5) [self returnToRest];
    }
    if (!snapshot) [player skipToNextTrackWithOptions:nil track:track];
    if (!self.embedded) [self close];
}

// A song of History played again, the way Spotify's previous button goes back to one (-[SPTEsperantoPlayer
// skipToPreviousTrackWithOptions:track:], 9.2.0): with its restrictions overridden, as Spotify's own skip to a song in
// the queue sends them (skipToNextTrackWithOptions:track:loggingParams: sets overrideRestrictions), and no seek.
// Spotify rewinds its History to the song, the songs after it going back to come; the page's History keeps them
// (carryHistoryTo:replaying:).
- (void)replay:(SPTPlayerTrack *)track {
    id player = SGPlayerInstance();
    SEL skip = NSSelectorFromString(@"skipToPreviousTrackWithOptions:track:");
    Class optionsClass = NSClassFromString(@"SPTSkipPrevOptions");
    id options = [optionsClass new];
    ((void (*)(id, SEL, BOOL))objc_msgSend)(options, NSSelectorFromString(@"setOverrideRestrictions:"), YES);
    ((id (*)(id, SEL, id, id))objc_msgSend)(player, skip, options, track);
}

// The Music app asks before History goes (a confirmation with a Clear action, presented
// from the heading's button).
- (void)confirmClearHistoryFrom:(UIView *)source {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:nil
        message:SGL(@"settings.player.queue.clear_history.message", @"Hide the history shown on this page? Your Spotify history and upcoming songs won't change.")
        preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"settings.player.queue.clear", @"Clear") style:UIAlertActionStyleDestructive
                                            handler:^(UIAlertAction *action) { [weakSelf clearHistory]; }]];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
    UIView *anchor = source.window ? source : self.view;
    alert.popoverPresentationController.sourceView = anchor;
    alert.popoverPresentationController.sourceRect = anchor.bounds;
    SGPresentDark(alert);
    [self presentViewController:alert animated:YES completion:nil];
}

// Filter the displayed history window; do not backfill it with older tracks or submit a queue to Spotify.
- (void)clearHistory {
    [self hideFromHistory:_history];
    // Before the song picked plays, the song still playing has not reached History yet: it is kept for when it does.
    if (_carry) _carry = _carryPhase == 0 ? queueTracks(_carryFrom ? @[_carryFrom] : @[], 1, YES) : @[];
    if (!_heldShow) [self showTracks:_tracks past:@[] current:_current dj:_displayedDJ];
}

@end

#import "Redesigned/Player/PlayerQueuePage.inc"

UIViewController *SGRPlayerQueuePage(void) {
    return [SGRPlayerQueuePageController new];
}

void SGRPlayerQueuePageConfigure(UIViewController *page, CGFloat headHeight, void (^scrolled)(CGFloat shift)) {
    if ([page isKindOfClass:SGRPlayerQueuePageController.class]) [(SGRPlayerQueuePageController *)page setHeadHeight:headHeight scrolled:scrolled];
}

void SGRPlayerQueueVisibilityChanged(UIViewController *queue) {
    if (!queue.isViewLoaded) return;
    if ([queue isKindOfClass:SGRPlayerQueuePageController.class]) [(SGRPlayerQueuePageController *)queue pageVisibilityChanged];
    else if ([queue isKindOfClass:SGRPlayerQueueController.class]) [(SGRPlayerQueueController *)queue tableVisibilityChanged];
}

#pragma mark - opening it

NSNotificationName const SGRQueueSheetPlacedNotification = @"SGRQueueSheetPlaced";

@interface SGRQueueSheet : UINavigationController
@end
@implementation SGRQueueSheet
- (void)viewDidLoad {
    [super viewDidLoad];
    // Partial-height glass sheets can show through a table's system background, even between rows.
    UIView *backing = [[UIView alloc] initWithFrame:self.view.bounds];
    backing.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    backing.backgroundColor = UIColor.blackColor;
    backing.userInteractionEnabled = NO;
    [self.view insertSubview:backing atIndex:0];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (!self.isBeingDismissed)
        [NSNotificationCenter.defaultCenter postNotificationName:SGRQueueSheetPlacedNotification object:self.view];
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [NSNotificationCenter.defaultCenter postNotificationName:SGRQueueSheetPlacedNotification object:self.view];
}
- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [NSNotificationCenter.defaultCenter postNotificationName:SGRQueueSheetPlacedNotification object:nil];
}
@end

// The controller on top in `from`'s window, through whatever is presented over it; the key window's without one.
static UIViewController *topIn(UIView *from) {
    UIViewController *top = from.window.rootViewController;
    if (!top) return SGTopController();
    while (top.presentedViewController && !top.presentedViewController.isBeingDismissed) top = top.presentedViewController;
    return top;
}

UIViewController *SGRPlayerQueueList(void) {
    SGRPlayerQueueController *list = [SGRPlayerQueueController new];
    list.embedded = YES;
    return list;
}

void SGRPlayerShowQueue(UIView *from, BOOL fromBar) {
    SGRPlayerQueueController *list = [SGRPlayerQueueController new];
    list.fromBar = fromBar;
    UINavigationController *navigation = [[SGRQueueSheet alloc] initWithRootViewController:list];
    navigation.modalPresentationStyle = UIModalPresentationPageSheet;
    SGPresentDark(navigation);
    UISheetPresentationController *sheet = navigation.sheetPresentationController;
    sheet.detents = @[UISheetPresentationControllerDetent.mediumDetent, UISheetPresentationControllerDetent.largeDetent];
    sheet.prefersGrabberVisible = YES;
    sheet.prefersEdgeAttachedInCompactHeight = YES;
    sheet.prefersScrollingExpandsWhenScrolledToEdge = YES;
    // Picked from the system menu, which is still going away: the sheet waits for it, as the sound panel does.
    __weak UIView *weakFrom = from;
    __block int tries = 0;
    __block void (^present)(void);
    present = ^{
        UIViewController *top = topIn(weakFrom);
        if ((top.isBeingDismissed || top.isBeingPresented || top.transitionCoordinator) && ++tries < 20) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), present);
            return;
        }
        present = nil;
        if (!top) return;
        if ([top isKindOfClass:UINavigationController.class]
            && [((UINavigationController *)top).viewControllers.firstObject isKindOfClass:SGRPlayerQueueController.class]) return;
        [top presentViewController:navigation animated:YES completion:nil];
    };
    dispatch_async(dispatch_get_main_queue(), present);
}
