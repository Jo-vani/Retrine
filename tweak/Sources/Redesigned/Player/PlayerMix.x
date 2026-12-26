#import "Shared/AutoMix/SGTransitionCommands.h"
#import "Shared/SGMediaClock.h"
#import "Shared/AnimatedArtwork/SGAlbumCovers.h"
#import <stdatomic.h>
// PlayerMix.h says what this is for.
//
// The facts are read again on their notification and on every player report (reconcile). The last facts with known
// times are kept: when their next song starts playing as their song reaches its window (a skip there is no blend),
// that blend's incoming window is the new song's until playback passes it.
//
// The bands: views of the mod's at the back of Spotify's slider, behind its track and knob, each a flat segment of
// the track's own thickness in a faint white, so they lighten the unplayed bar and never show over the played part.
// Only an end that is the bar's own end is rounded, as the bar's cap is. A time of the song sits where the knob's
// center is at that time, the bar's own ends standing for the start and the end. Spotify keeps three such sliders in
// the tree at once (the full player's, the now playing bar's and the sticky header's, the last two hidden while the
// player shows), so each slider has its own pair, put into it once and never moved, and a hidden slider does nothing.
// A pair is placed again only when the facts, the options, the song's length, its slider's bounds or its track
// (thicker while scrubbed) changed, and placing it sets frames only, which lays out nothing again.
//
// The playing song's clock blends a stationary sleeve or the animated field. Only the sleeve waits for a page
// to settle before handback; the field promotes its poster in place.
#import "Core/SGCore.h"
#import "Core/SGPowerMode.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Shared/AutoMix/AutoMixPreview.h"
#import "Shared/LocalFiles/LocalFiles.h"
#import "Player.h"
#import "PlayerMix.h"

static BOOL sg_progressOn, sg_queueOn, sg_artworkOn;
static atomic_bool sg_mixEnabled;
static void artworkCommand(uint64_t epoch, uint64_t serial);

static void readOptions(void) {
    sg_progressOn = SGFlag(SGKeyAutoMixShowProgress, NO);
    sg_queueOn = SGFlag(SGKeyAutoMixShowQueue, NO);
    sg_artworkOn = SGFlag(SGKeyAutoMixArtwork, NO) && !SGOptimizedModeActive();
    atomic_store(&sg_mixEnabled, sg_progressOn || sg_queueOn || sg_artworkOn);
    SGTransitionWatchArtworkCommands(atomic_load(&sg_mixEnabled) ? artworkCommand : NULL);
}

BOOL SGRMixShowsQueue(void) {
    return sg_queueOn;
}

static BOOL compatibleUID(NSString *a, NSString *b) {
    return !a.length || !b.length || [a isEqual:b];
}

BOOL SGRMixTrackIs(SPTPlayerTrack *track, NSString *uri, NSString *uid) {
    static Class trackClass;
    if (!trackClass) trackClass = NSClassFromString(@"SPTPlayerTrack");
    if (!uri || ![track isKindOfClass:trackClass] || ![SGURIString(track.URI) isEqualToString:uri]) return NO;
    return compatibleUID(SGTrackUID(track), uid);
}

// Where playback is in the song now, read as the lyrics read it (Shared/Lyrics/KaraokeSource.x).
static double positionOf(SPTPlayerState *state) {
    return state.isPaused ? state.positionAsOfTimestamp : state.position;
}

#pragma mark - the facts

// A next song that starts this far before its blend's outgoing window was skipped to, not blended into.
static const NSTimeInterval kArrivalSlack = 1;

static SGTransitionFacts *sg_facts;     // as last read
static SGTransitionFacts *sg_arrived;   // a blend with known times whose next song is playing, until it passes its window
static SPTPlayerState *sg_fromReport;   // the last report of sg_facts' song, for where it stood when the next one came
static NSUInteger sg_generation;        // advances with every change the bands draw from
static NSHashTable<UISlider *> *sg_sliders;  // every progress slider laid out, weakly

@class SGRMixStage;
static SGRMixStage *sg_mixStage;
static NSString *sg_playURI, *sg_playUID;
static void stageFollows(void);
static SPTPlayerState *sg_acceptedState;
static void acceptStageReport(void);
static void occurrenceChanged(uint64_t epoch);
static BOOL stateHolds(SPTPlayerState *state);

static BOOL playing(NSString *uri, NSString *uid) {
    return uri && [uri isEqual:sg_playURI] && compatibleUID(uid, sg_playUID);
}

static BOOL sameTransitionFacts(SGTransitionFacts *a, SGTransitionFacts *b) {
    if (a == b) return YES;
    return a && b && [a.fromURI isEqual:b.fromURI] && [a.toURI isEqual:b.toURI] &&
        (a.fromUID == b.fromUID || [a.fromUID isEqual:b.fromUID]) && (a.toUID == b.toUID || [a.toUID isEqual:b.toUID]) &&
        a.kind == b.kind && a.timesKnown == b.timesKnown && a.outStart == b.outStart && a.outEnd == b.outEnd &&
        a.inStart == b.inStart && a.inEnd == b.inEnd;
}

// Where the song of the last report stood at `state`'s time.
static double fromPositionAt(SPTPlayerState *state) {
    SPTPlayerState *last = sg_fromReport;
    double elapsed = last.isPaused ? 0 : [state.timestamp timeIntervalSinceDate:last.timestamp] * last.playbackSpeed;
    return last.positionAsOfTimestamp + elapsed;
}

static BOOL sg_slidersDirty;

static BOOL mixIsInactive(void);

static void layOutSliders(void) {
    if (mixIsInactive()) {
        sg_slidersDirty = YES;
        return;
    }
    sg_slidersDirty = NO;
    for (UISlider *slider in sg_sliders.allObjects) [slider setNeedsLayout];
}

static void bandsChanged(void) {
    sg_generation++;
    layOutSliders();
}

static void reconcile(BOOL report) {
    SPTPlayerState *state = SGPlayerState();
    NSString *uri = SGURIString(state.track.URI), *uid = SGTrackUID(state.track);
    BOOL differentURI = !(uri == sg_playURI || [uri isEqual:sg_playURI]);
    BOOL changedOccurrence = differentURI || !compatibleUID(uid, sg_playUID);
    sg_acceptedState = state;
    if (changedOccurrence) {
        sg_playURI = uri.copy;
        sg_playUID = uid.copy;
    } else if (!sg_playUID && uid) sg_playUID = uid.copy;
    BOOL distinct;
    double speed = state.playbackSpeed;
    double rate = !state || stateHolds(state) || speed <= 0 ? 0 : speed;
    uint64_t epoch = SGTransitionUpdateCommandClock(state, changedOccurrence, report, rate, positionOf(state), &distinct);
    if (changedOccurrence) occurrenceChanged(epoch);
    SGTransitionFacts *now = SGAutoMixCurrentTransition();
    BOOL changed = NO;
    if ((!now || playing(now.fromURI, now.fromUID)) && !sameTransitionFacts(now, sg_facts)) {
        SGTransitionFacts *before = sg_facts;
        if (before.timesKnown && before.inEnd > before.inStart && SGRMixTrackIs(state.track, before.toURI, before.toUID)
            && sg_fromReport && fromPositionAt(state) >= before.outStart - kArrivalSlack) {
            sg_arrived = before;
        }
        sg_facts = now;
        sg_fromReport = nil;
        changed = YES;
    }
    if (sg_facts && SGRMixTrackIs(state.track, sg_facts.fromURI, sg_facts.fromUID)) sg_fromReport = state;
    if (sg_arrived && (!SGRMixTrackIs(state.track, sg_arrived.toURI, sg_arrived.toUID) || positionOf(state) >= sg_arrived.inEnd)) {
        sg_arrived = nil;
        changed = YES;
    }
    if (changed) bandsChanged();
    if (distinct) acceptStageReport();
    stageFollows();
}

#pragma mark - the bands

static const CGFloat kBandWhiteAlpha = 0.2;

@interface SGRMixBand : UIView
@end
@implementation SGRMixBand
@end

static SGRMixBand *makeBand(void) {
    SGRMixBand *band = [SGRMixBand new];
    band.userInteractionEnabled = NO;
    band.isAccessibilityElement = NO;
    band.backgroundColor = [UIColor colorWithWhite:1 alpha:kBandWhiteAlpha];
    return band;
}

// One slider's pair, in it from when it is made, and what it was last placed by.
@interface SGRMixBands : NSObject
@property (nonatomic, readonly) SGRMixBand *outgoing, *incoming;
@property (nonatomic) BOOL placed;
@property (nonatomic) BOOL reversed;
@property (nonatomic) CGRect track;
@property (nonatomic) CGFloat start, end;
@property (nonatomic) double duration;
@property (nonatomic) NSUInteger generation;
@end

@implementation SGRMixBands
- (instancetype)initIn:(UISlider *)slider {
    if (!(self = [super init])) return nil;
    _outgoing = makeBand();
    _incoming = makeBand();
    _outgoing.hidden = YES;
    _incoming.hidden = YES;
    [slider insertSubview:_outgoing atIndex:0];
    [slider insertSubview:_incoming atIndex:0];
    return self;
}

- (void)hide {
    _outgoing.hidden = YES;
    _incoming.hidden = YES;
    _placed = NO;
}
@end

static char kBandsKey;

static SGRMixBands *bandsOf(UISlider *slider) {
    return objc_getAssociatedObject(slider, &kBandsKey);
}

void SGRPlayerInsertRestingRail(UISlider *slider, UIView *rail) {
    // SponsorBlock mounts above the episode bar, or at index zero without one.
    Class marks = NSClassFromString(@"SGSponsorBlockMarks"), episode = NSClassFromString(@"_TtCO17NowPlaying_ECMKit11ProgressBar9AudioView");
    for (UIView *view in slider.subviews.reverseObjectEnumerator) {
        if ([view isKindOfClass:SGRMixBand.class] || [view isKindOfClass:marks] || [view isKindOfClass:episode]) {
            [slider insertSubview:rail aboveSubview:view];
            return;
        }
    }
    [slider insertSubview:rail atIndex:0];
}

// Hidden itself or under a hidden view, as Spotify keeps the sliders not shown (alpha is not asked: a faded player
// comes back by its alpha without laying its slider out again).
static BOOL hiddenUp(UIView *view) {
    for (UIView *v = view; v; v = v.superview) {
        if (v.hidden) return YES;
    }
    return NO;
}

static CGFloat thumbCentre(UISlider *slider, CGRect bounds, CGRect track, float value) {
    return CGRectGetMidX([slider thumbRectForBounds:bounds trackRect:track value:value]);
}

// The x of `seconds` into a song `duration` long.
static CGFloat barX(CGFloat start, CGFloat end, CGRect track, BOOL reversed, double seconds, double duration) {
    double share = seconds / duration;
    if (share <= 0) return reversed ? CGRectGetMaxX(track) : CGRectGetMinX(track);
    if (share >= 1) return reversed ? CGRectGetMinX(track) : CGRectGetMaxX(track);
    return start + share * (end - start);
}

// The band over `from` to `to` seconds of the song, at the back of its slider; hidden for a window that is not one.
static void placeBand(SGRMixBand *band, CGFloat minimum, CGFloat maximum, CGRect track, BOOL reversed, double from, double to, double duration) {
    if (!(duration > 0 && to > from)) {
        band.hidden = YES;
        return;
    }
    CGFloat start = barX(minimum, maximum, track, reversed, MAX(0, from), duration), end = barX(minimum, maximum, track, reversed, MIN(duration, to), duration);
    band.frame = CGRectMake(reversed ? end : start, CGRectGetMinY(track), reversed ? start - end : end - start, track.size.height);
    CACornerMask caps = 0;
    CACornerMask left = kCALayerMinXMinYCorner | kCALayerMinXMaxYCorner, right = kCALayerMaxXMinYCorner | kCALayerMaxXMaxYCorner;
    if (from <= 0) caps |= reversed ? right : left;
    if (to >= duration) caps |= reversed ? left : right;
    band.layer.maskedCorners = caps;
    band.layer.cornerRadius = caps ? track.size.height / 2 : 0;
    band.hidden = NO;
}

void SGRPlayerMixSliderLaidOut(UISlider *slider, BOOL fullPlayer) {
    [sg_sliders addObject:slider];
    if (mixIsInactive()) {
        sg_slidersDirty = YES;
        return;
    }
    SGRMixBands *bands = bandsOf(slider);
    if (!sg_progressOn || !slider.window || hiddenUp(slider)) {
        [bands hide];
        return;
    }
    SPTPlayerState *state = sg_acceptedState;
    SGTransitionFacts *facts = sg_facts, *arrived = sg_arrived;
    BOOL outgoing = facts.timesKnown && SGRMixTrackIs(state.track, facts.fromURI, facts.fromUID);
    // A slider gets its pair once there is a window to show.
    if (!bands && !outgoing && !arrived) return;
    CGRect bounds = slider.bounds, track = [slider trackRectForBounds:bounds];
    double duration = state.duration;
    CGFloat start = thumbCentre(slider, bounds, track, slider.minimumValue), end = thumbCentre(slider, bounds, track, slider.maximumValue);
    BOOL reversed = fullPlayer && start > end;
    if (bands.placed && bands.generation == sg_generation && bands.duration == duration && bands.start == start && bands.end == end && bands.reversed == reversed
        && CGRectEqualToRect(bands.track, track)) return;
    if (!bands) {
        bands = [[SGRMixBands alloc] initIn:slider];
        objc_setAssociatedObject(slider, &kBandsKey, bands, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    bands.placed = YES;
    bands.generation = sg_generation;
    bands.duration = duration;
    bands.start = start;
    bands.end = end;
    bands.track = track;
    bands.reversed = reversed;
    placeBand(bands.outgoing, start, end, track, reversed, outgoing ? facts.outStart : 0, outgoing ? facts.outEnd : 0, duration);
    placeBand(bands.incoming, start, end, track, reversed, arrived.inStart, arrived.inEnd, duration);
}

#pragma mark - the stage's view

// The two covers' cross-dissolve: both whole, in the cover's place, the stage's rounded shape their only clip, so no
// edge of either crosses the other.
@interface SGRMixStageView : UIView
- (void)setIncomingImage:(UIImage *)image;
@end

static UIImageView *stageImage(UIImage *image) {
    UIImageView *view = [[UIImageView alloc] initWithImage:image];
    SGAlbumCoverMarkOwnedImageView(view);
    view.contentMode = UIViewContentModeScaleAspectFill;
    view.clipsToBounds = YES;
    return view;
}

@implementation SGRMixStageView {
    UIView *_outgoing;
    UIView *_incoming;
}

- (instancetype)initWithOutgoing:(UIView *)outgoing incoming:(UIView *)incoming {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;
    self.clipsToBounds = YES;
    self.layer.cornerRadius = SGRPlayerCoverRadius() * SGRPlayerCoverScale();
    self.layer.cornerCurve = kCACornerCurveContinuous;
    _outgoing = outgoing;
    _incoming = incoming;
    [self addSubview:_outgoing];
    [self addSubview:_incoming];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.layer.cornerRadius = SGRPlayerCoverRadius() * SGRPlayerCoverScale();
    _outgoing.frame = self.bounds;
    _incoming.frame = self.bounds;
}

// `progress` 0 is the outgoing cover alone, 1 the incoming one.
- (void)setOutgoingImage:(UIImage *)image {
    if ([_outgoing isKindOfClass:UIImageView.class]) { ((UIImageView *)_outgoing).image = image; return; }
    UIImageView *replacement = stageImage(image);
    replacement.frame = _outgoing.frame;
    replacement.alpha = _outgoing.alpha;
    [self insertSubview:replacement belowSubview:_incoming];
    [_outgoing removeFromSuperview];
    _outgoing = replacement;
}
- (void)setIncomingImage:(UIImage *)image { ((UIImageView *)_incoming).image = image; }

- (void)show:(CGFloat)opacity { _incoming.alpha = opacity; }

@end

#pragma mark - a track's cover

NSArray<NSURL *> *SGRPlayerNativeCoverURLs(SPTPlayerTrack *track) {
    NSDictionary *metadata = [track respondsToSelector:@selector(metadata)] ? track.metadata : nil;
    if (![metadata isKindOfClass:NSDictionary.class]) return @[];
    NSMutableArray<NSURL *> *urls = [NSMutableArray array];
    for (NSString *field in @[@"image_xlarge_url", @"image_large_url", @"image_url"]) {
        id value = metadata[field];
        if (![value isKindOfClass:NSString.class] || ![value length]) continue;
        NSString *local = SGLocalFileCoverInURL(value);
        NSURL *url = nil;
        if (local) url = [NSURL fileURLWithPath:local];
        else if ([value hasPrefix:@"https://"]) url = [NSURL URLWithString:value];
        else if ([value hasPrefix:@"spotify:image:"]) url = [NSURL URLWithString:[@"https://i.scdn.co/image/" stringByAppendingString:[value substringFromIndex:14]]];
        if (url) [urls addObject:url];
    }
    return urls;
}

static NSURL *SGRPlayerNativeCoverURL(SPTPlayerTrack *track, BOOL small) {
    NSArray<NSURL *> *urls = SGRPlayerNativeCoverURLs(track);
    return small ? urls.lastObject : urls.firstObject;
}

NSURL *SGRPlayerTrackCoverURL(SPTPlayerTrack *track, NSString *album, BOOL small) {
    return SGAlbumCoverStillURL(album) ?: SGRPlayerNativeCoverURL(track, small);
}

static dispatch_queue_t coverQueue(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ queue = dispatch_queue_create("spotifyglass.redesign.player.covers", DISPATCH_QUEUE_SERIAL); });
    return queue;
}

static NSURLSession *coverSession(void) {
    static NSURLSession *session;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSURLSessionConfiguration *configuration = NSURLSessionConfiguration.defaultSessionConfiguration;
        configuration.requestCachePolicy = NSURLRequestReturnCacheDataElseLoad;
        configuration.timeoutIntervalForRequest = 20;
        session = [NSURLSession sessionWithConfiguration:configuration];
    });
    return session;
}

NSProgress *SGRLoadTrackCover(NSURL *url, void (^done)(UIImage *image)) {
    if (!url) {
        done(nil);
        return nil;
    }
    NSProgress *progress = [NSProgress discreteProgressWithTotalUnitCount:1];
    void (^decode)(NSData *) = ^(NSData *data) {
        if (progress.cancelled) return;
        UIImage *image = [[UIImage imageWithData:data] imageByPreparingForDisplay];
        if (!image) SGLog(@"redesign player: the cover %@ did not come", url.lastPathComponent);
        dispatch_async(dispatch_get_main_queue(), ^{
            if (progress.cancelled) return;
            progress.completedUnitCount = 1;
            done(image);
        });
    };
    if (url.isFileURL) {
        dispatch_async(coverQueue(), ^{ decode(progress.cancelled ? nil : [NSData dataWithContentsOfURL:url]); });
        return progress;
    }
    NSURLSessionDataTask *task = [coverSession() dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        dispatch_async(coverQueue(), ^{ decode(error ? nil : data); });
    }];
    __weak NSURLSessionDataTask *weakTask = task;
    progress.cancellationHandler = ^{ [weakTask cancel]; };
    [task resume];
    return progress;
}

#pragma mark - the stage

// The next song must be playing this long after the outgoing window ended, or the stage gives up.
static const NSTimeInterval kArrivalWait = 3;
// A shortened outgoing clock switches tracks at outStart, before an arm at that position can run.
static const NSTimeInterval kAcquisitionLeadSeconds = 1;

static double acquisitionStart(SGTransitionFacts *plan) {
    return MAX(0, plan.outStart - kAcquisitionLeadSeconds);
}
// While something holds the stage back inside the window, it looks again this often.
static const NSTimeInterval kHeldRetry = 0.25;
// The AI DJ's playlist (Shared/AdBlock/DJ.x).
static NSString *const kDJContext = @"spotify:playlist:37i9dQZF1EYkqdzj48dyYq";

static BOOL wideLayout(UITraitCollection *traits) {
    return traits.verticalSizeClass == UIUserInterfaceSizeClassCompact || traits.horizontalSizeClass == UIUserInterfaceSizeClassRegular;
}

// Below this alpha UIKit treats a view as not there (it takes no touches).
static const CGFloat kUnseenAlpha = 0.01;

// Whether `view` can be seen: in a shown window, nothing from it up hidden or faded out, and some of it on screen.
static BOOL seen(UIView *view) {
    UIWindow *window = view.window;
    if (!window) return NO;
    for (UIView *v = view; v; v = v.superview) {
        if (v.hidden || v.alpha < kUnseenAlpha) return NO;
        CALayer *visible = v.layer.presentationLayer;
        if (visible && visible.opacity < kUnseenAlpha) return NO;
    }
    if (!CGRectIntersectsRect(window.bounds, [view convertRect:view.bounds toView:window])) return NO;
    CALayer *drawn = view.layer.presentationLayer, *screen = window.layer.presentationLayer;
    return !drawn || !screen || CGRectIntersectsRect(screen.bounds, [drawn convertRect:drawn.bounds toLayer:screen]);
}

static BOOL surfaceHeld(UIView *view) {
    return !sg_artworkOn || !seen(view) || SGRReduceMotion() || SGRPlayerIsTransitioning() || SGRPlayerPageOpen()
        || SGRPlayerMorphHoldsCover() || mixIsInactive() || wideLayout(view.traitCollection);
}

static BOOL heldBack(UIView *view) {
    return SGRPlayerCoverHidden() || surfaceHeld(view);
}

// What the player state holds it back by: a pause or a stop, or the AI DJ.
static BOOL stateHolds(SPTPlayerState *state) {
    return state.isPaused || !state.isPlaying || [SGURIString(state.contextURI) isEqualToString:kDJContext];
}

typedef NS_ENUM(NSUInteger, SGRMixPhase) {
    MixReleased, MixWatching, MixAcquiring, MixOwningA, MixBlendingB, MixHoldingB
};

@interface SGRMixStage : NSObject
@property (nonatomic, readonly) BOOL isInactive;
- (void)evaluate;
- (void)restart;
- (void)wake;
- (void)commandAtEpoch:(uint64_t)epoch serial:(uint64_t)serial;
- (void)resumeIfReported;
- (void)occurrenceChanged:(uint64_t)epoch;
@end

static BOOL mixIsInactive(void) {
    return sg_mixStage.isInactive || !SGRArtworkAppIsActive();
}

@implementation SGRMixStage {
    SGRMixPhase _phase;
    SGTransitionFacts *_plan;
    uint64_t _session, _cancelledSerial;
    uint64_t _occurrence, _watchOccurrence, _blendOccurrence;
    BOOL _missed;
    SGTransitionFacts *_interrupted;
    __weak SGRMixPage *_renderCandidate;
    BOOL _wakePending, _inactive, _installing, _closePending, _fromLoaded, _toLoaded;
    NSString *_fromAlbum, *_toAlbum;
    NSURL *_fromNativeURL, *_toNativeURL, *_fromSource, *_toSource;
    NSProgress *_fromLoad, *_toLoad;
    NSUInteger _fromLoadToken, _toLoadToken;
    UIImage *_toImage;
    SGRMixPage *_anchor;
    __weak SGRMixPage *_handbackPage;
    NSUInteger _handbackGeneration;
    SGRArtworkLease *_lease;
    SGRMixMotion *_motion;
    SGRMixStageView *_view;
    CADisplayLink *_link;
    NSTimer *_arm;
    CGFloat _progress;
    CFTimeInterval _arrivalDeadline, _settleDeadline;
    NSUInteger _renderBoundaries;
    double _deadlineSpeed;
}

- (instancetype)init {
    if (!(self = [super init])) return nil;
    _inactive = !SGRArtworkAppIsActive();
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(resigned) name:UIApplicationWillResignActiveNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(resigned) name:UIApplicationDidEnterBackgroundNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(activated) name:UIApplicationDidBecomeActiveNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(coversChanged:) name:SGAlbumCoverChanged object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(visibilityChanged) name:SGRPlayerVisibilityDidChangeNotification object:nil];
    return self;
}

- (BOOL)isInactive {
    return _inactive || !SGRArtworkAppIsActive();
}

- (void)cancelPendingLoads {
    ++_fromLoadToken;
    if (_fromLoad) {
        [_fromLoad cancel];
        _fromLoad = nil;
    }
    if (!_fromLoaded) _fromSource = nil;
    ++_toLoadToken;
    if (_toLoad) {
        [_toLoad cancel];
        _toLoad = nil;
    }
    if (!_toLoaded) {
        _toSource = nil;
        _toImage = nil;
    }
}

- (void)visibilityChanged {
    BOOL pending = SGRPlayerClosePending(), visible = SGRPlayerIsVisible();
    BOOL closed = _closePending && !pending && !visible;
    _closePending = pending;
    if (!visible) [self interruptArtwork];
    if (closed) {
        _anchor = nil;
        _renderCandidate = nil;
        BOOL pastStart = _phase == MixWatching && _watchOccurrence == _occurrence &&
            positionOf(sg_acceptedState) >= acquisitionStart(_plan);
        if (_interrupted || pastStart) {
            _missed = YES;
            [self endInto:MixReleased];
        }
    }
    [self wake];
}

- (void)resigned {
    _inactive = YES;
    [_arm invalidate];
    _arm = nil;
    [_link invalidate];
    _link = nil;
    [self cancelPendingLoads];
    [self evaluate];
}

- (void)activated {
    _inactive = NO;
    if (sg_slidersDirty) layOutSliders();
    [self readTracks:sg_acceptedState];
    [self evaluate];
}

- (void)wake {
    if (_wakePending || [self isInactive]) return;
    _wakePending = YES;
    dispatch_async(dispatch_get_main_queue(), ^{
        self->_wakePending = NO;
        if (![self isInactive]) [self evaluate];
    });
}

- (void)endInto:(SGRMixPhase)phase {
    BOOL incoming = (_phase == MixBlendingB || _phase == MixHoldingB) && _occurrence == _blendOccurrence;
    if (phase == MixReleased) _interrupted = nil;
    if (_phase == MixAcquiring) ++_session;
    _phase = phase;
    [_arm invalidate];
    _arm = nil;
    [_link invalidate];
    _link = nil;
    SGRArtworkLease *lease = _lease;
    SGRMixMotion *motion = _motion;
    _motion = nil;
    _lease = nil;
    _handbackPage = nil;
    _view = nil;
    if (lease) {
        _renderBoundaries = 2;
        SGRPlayerReleaseArtwork(lease);
    }
    [motion finish:incoming];
}

- (void)restart {
    [self endInto:MixReleased];
    _plan = nil;
    [self evaluate];
}

- (void)lostCover {
    if (_lease || _motion || _phase == MixAcquiring) [self endInto:MixReleased];
}

- (void)interruptArtwork {
    BOOL outgoing = _phase == MixOwningA || _phase == MixAcquiring;
    [self lostCover];
    if (outgoing) {
        _interrupted = _plan;
        _anchor = nil;
    }
}

- (void)morphChanged:(BOOL)hidden {
    if (hidden) [self interruptArtwork];
    else [self wake];
}

- (void)readTracks:(SPTPlayerState *)state {
    if (!sg_artworkOn || !_plan.timesKnown || _plan.kind != SGTransitionKindCrossfade) return;
    SPTPlayerTrack *incoming = nil;
    if (_occurrence == _watchOccurrence && SGRMixTrackIs(state.track, _plan.fromURI, _plan.fromUID)) {
        _fromAlbum = SGTrackAlbumURI(state.track) ?: _fromAlbum;
        _fromNativeURL = SGRPlayerNativeCoverURL(state.track, NO) ?: _fromNativeURL;
        incoming = SGPlayerUpcomingTracks(state, 1).firstObject;
    } else incoming = state.track;
    if (SGRMixTrackIs(incoming, _plan.toURI, _plan.toUID)) {
        _toAlbum = SGTrackAlbumURI(incoming) ?: _toAlbum;
        _toNativeURL = SGRPlayerNativeCoverURL(incoming, NO) ?: _toNativeURL;
    }
    [self loadImagesForAlbums:nil];
}

- (void)coversChanged:(NSNotification *)note {
    if (!_plan || [note.userInfo[SGAlbumCoverChangeKindKey] isEqual:SGAlbumCoverChangeKeys]) return;
    NSArray *albums = note.object ? @[note.object] : note.userInfo[SGAlbumCoverChangedURIsKey];
    if (albums.count) [self loadImagesForAlbums:albums];
}

- (void)loadImagesForAlbums:(NSArray<NSString *> *)albums {
    if ([self isInactive]) {
        [self cancelPendingLoads];
        return;
    }
    SGTransitionFacts *plan = _plan;
    BOOL from = !albums || [albums containsObject:_fromAlbum], to = !albums || [albums containsObject:_toAlbum];
    NSURL *fromURL = from ? (SGAlbumCoverStillURL(_fromAlbum) ?: _fromNativeURL) : nil;
    NSURL *toURL = to ? (SGAlbumCoverStillURL(_toAlbum) ?: _toNativeURL) : nil;
    if (from && !(_fromSource == fromURL || [_fromSource isEqual:fromURL])) {
        ++_fromLoadToken;
        _fromSource = fromURL;
        [_fromLoad cancel];
        _fromLoad = nil;
        __weak SGRMixStageView *view = _view;
        _fromLoaded = view == nil;
        if (view) {
            NSUInteger token = _fromLoadToken;
            _fromLoad = SGRLoadTrackCover(fromURL, ^(UIImage *image) {
                if (self->_plan != plan || token != self->_fromLoadToken || !view || self->_view != view || [self isInactive]) {
                    if (self->_plan == plan && token == self->_fromLoadToken) {
                        self->_fromSource = nil;
                        self->_fromLoaded = NO;
                    }
                    return;
                }
                self->_fromLoad = nil;
                self->_fromLoaded = YES;
                if (!image) { [self endInto:MixReleased]; return; }
                [self->_view setOutgoingImage:image];
                if (self->_phase == MixOwningA) SGRPlayerUpdateArtwork(self->_lease, sg_playURI, sg_playUID ?: plan.fromUID, image);
            });
        }
    }
    if (to && !(_toSource == toURL || [_toSource isEqual:toURL])) {
        ++_toLoadToken;
        _toSource = toURL;
        [_toLoad cancel];
        _toLoad = nil;
        _toLoaded = NO;
        _toImage = nil;
        NSUInteger token = _toLoadToken;
        _toLoad = SGRLoadTrackCover(toURL, ^(UIImage *image) {
            if (self->_plan != plan || token != self->_toLoadToken || [self isInactive]) {
                if (self->_plan == plan && token == self->_toLoadToken) {
                    self->_toSource = nil;
                    self->_toLoaded = NO;
                }
                return;
            }
            self->_toLoad = nil;
            self->_toLoaded = YES;
            self->_toImage = image;
            if (self->_motion.poster) return;
            if (!image && self->_lease) { [self endInto:MixReleased]; return; }
            [self->_view setIncomingImage:image];
            if (self->_lease && self->_phase != MixOwningA) SGRPlayerUpdateArtwork(self->_lease, sg_playURI, sg_playUID ?: plan.toUID, image);
            [self wake];
        });
    }
}

- (void)adopt:(SGTransitionFacts *)facts {
    BOOL usable = sg_artworkOn && facts.kind == SGTransitionKindCrossfade && facts.timesKnown && facts.outEnd > facts.outStart && facts.inEnd > facts.inStart;
    if (playing(facts.fromURI, facts.fromUID) && _watchOccurrence != _occurrence) {
        _watchOccurrence = _occurrence;
        _anchor = nil;
        _renderCandidate = nil;
        _missed = _cancelledSerial != 0;
    }
    [self endInto:usable && !_missed ? MixWatching : MixReleased];
    _plan = facts;
    double restartBefore = usable && _watchOccurrence == _occurrence && playing(facts.fromURI, facts.fromUID) ? facts.outStart : NAN;
    SGTransitionSetRestartBoundary(restartBefore);
    ++_fromLoadToken;
    ++_toLoadToken;
    [_fromLoad cancel];
    [_toLoad cancel];
    _fromLoad = _toLoad = nil;
    _fromLoaded = _toLoaded = NO;
    _fromAlbum = _toAlbum = nil;
    _fromNativeURL = _toNativeURL = _fromSource = _toSource = nil;
    _toImage = nil;
    if (!usable) return;
    [self resumeIfReported];
    [self readTracks:sg_acceptedState];
}

- (void)waitSeconds:(double)seconds {
    [_arm invalidate];
    _arm = nil;
    if ([self isInactive]) return;
    _arm = [NSTimer timerWithTimeInterval:seconds target:self selector:@selector(armed) userInfo:nil repeats:NO];
    [NSRunLoop.mainRunLoop addTimer:_arm forMode:NSRunLoopCommonModes];
}

- (void)armed {
    _arm = nil;
    [self evaluate];
}

- (BOOL)eligibleState:(SPTPlayerState *)state {
    return sameTransitionFacts(_plan, sg_facts) && _occurrence == _watchOccurrence && playing(_plan.fromURI, _plan.fromUID) &&
        SGRMixTrackIs(SGPlayerUpcomingTracks(state, 1).firstObject, _plan.toURI, _plan.toUID) &&
        ![self isInactive] && SGRPlayerIsVisible() && !stateHolds(state) && state.playbackSpeed > 0 &&
        positionOf(state) >= acquisitionStart(_plan) && positionOf(state) < _plan.outEnd;
}

- (BOOL)eligible:(SGRMixPage *)page state:(SPTPlayerState *)state {
    return [self eligibleState:state] && SGRPlayerPageMatches(page, sg_playURI, sg_playUID ?: _plan.fromUID) && !heldBack(page.cover);
}

- (void)acquire {
    _phase = MixAcquiring;
    uint64_t token = ++_session;
    _installing = YES;
    [self install:token];
    _installing = NO;
}

- (void)install:(uint64_t)token {
    SPTPlayerState *state = sg_acceptedState;
    if (SGRPlayerMotionShowing() && surfaceHeld(SGRPlayerField())) {
        [self endInto:MixWatching];
        [self waitSeconds:kHeldRetry];
        return;
    }
    SGRMixMotion *motion = [self eligibleState:state] ? SGRPlayerAcquireMixMotion(_plan, _toImage) : nil;
    if (_phase != MixAcquiring || token != _session) { [motion finish:NO]; return; }
    _motion = motion;
    if (SGRPlayerMotionShowing()) {
        if (!motion.field || surfaceHeld(motion.field) || ![motion validForIncoming:NO] || ![self eligibleState:sg_acceptedState]) {
            [self endInto:MixWatching];
            [self waitSeconds:kHeldRetry];
            return;
        }
        [self startStage:state];
        return;
    }
    SGRMixPage *page = SGRPlayerObservePage((id)SGRPlayerCoverList());
    BOOL eligible = (_toImage || motion.poster) && [self eligible:page state:state];
    if (_phase != MixAcquiring || token != _session) return;
    if (eligible && (page != _renderCandidate || !page.cover.layer.presentationLayer)) {
        _renderCandidate = page;
        _renderBoundaries = 2;
        [self endInto:MixWatching];
        [self wake];
        return;
    }
    eligible = eligible && page == SGRPlayerObservePage((id)SGRPlayerCoverList());
    UIImage *poster = eligible ? SGRPlayerMixCoverPoster(page.cover) : nil;
    UIView *outgoing = poster ? stageImage(poster) : eligible ? [page.cover snapshotViewAfterScreenUpdates:NO] : nil;
    if (_phase != MixAcquiring || token != _session) return;
    SGRMixPage *current = SGRPlayerObservePage((id)SGRPlayerCoverList());
    if (!outgoing || current != page || ![self eligible:current state:sg_acceptedState]) {
        BOOL missed = (outgoing && current != page) || (current && !SGRPlayerPageMatches(current, sg_playURI, sg_playUID ?: _plan.fromUID));
        if (missed) _missed = YES;
        [self endInto:missed ? MixReleased : MixWatching];
        if (!missed) [self waitSeconds:kHeldRetry];
        return;
    }
    SGRMixStageView *view = [[SGRMixStageView alloc] initWithOutgoing:outgoing incoming:motion.incoming ?: stageImage(_toImage)];
    [view show:0];
    if (_phase != MixAcquiring || token != _session) return;
    SGRArtworkLease *lease = SGRPlayerAcquireArtwork(current, view);
    if (_phase != MixAcquiring || token != _session || !lease || heldBack(view) || !seen(current.pager) ||
        _occurrence != _watchOccurrence || !playing(_plan.fromURI, _plan.fromUID) || !sameTransitionFacts(_plan, sg_facts) || stateHolds(sg_acceptedState) || SGRPlayerObservePage(current.pager) != current) {
        SGRPlayerReleaseArtwork(lease);
        if (lease) _renderBoundaries = 2;
        if (_phase == MixAcquiring && token == _session) [self endInto:MixReleased];
        return;
    }
    _lease = lease;
    _anchor = current;
    _view = view;
    [self startStage:state];
}

- (void)startStage:(SPTPlayerState *)state {
    _interrupted = nil;
    _phase = MixOwningA;
    _settleDeadline = 0;
    _progress = 0;
    double position = positionOf(state);
    _deadlineSpeed = state.playbackSpeed;
    _arrivalDeadline = SG_MEDIA_CLOCK() + (_plan.outEnd - position) / _deadlineSpeed + kArrivalWait;
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(frame:)];
    [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    static NSUInteger logged;
    if (logged++ < 6) SGLog(@"redesign player: AutoMix %@, %@ into %@ at %.2f s",
        _motion.field ? @"field" : _motion ? @"animated sleeve" : @"cover", _plan.fromURI, _plan.toURI, position);
    [self advance:state];
}

- (void)frame:(CADisplayLink *)link {
    if (link != _link) return;
    if (_renderBoundaries) {
        // A release after the previous transaction committed may not have drawn at the first callback.
        if (--_renderBoundaries) return;
        [_link invalidate];
        _link = nil;
    }
    SGRArtworkLease *lease = _lease;
    SGRMixPage *previous = _handbackPage;
    NSUInteger generation = _handbackGeneration;
    [self evaluate];
    if (previous && _phase == MixHoldingB && _lease == lease && _handbackPage == previous &&
        generation == _handbackGeneration && generation == SGRPlayerMutationGeneration(lease)) {
        [self endInto:MixReleased];
        [self wake];
    }
}

- (void)advance:(SPTPlayerState *)state {
    UIView *field = _motion.field;
    UICollectionView *pager = field ? (id)SGRPlayerCoverList() : _anchor.pager;
    BOOL manual = pager.dragging || pager.decelerating;
    BOOL held = field ? surfaceHeld(field) : heldBack(_view) || !seen(pager);
    if (manual || held || (_motion && ![_motion validForIncoming:_phase != MixOwningA]) || stateHolds(state) || !SGRPlayerIsVisible()) {
        if (manual) _missed = YES;
        [self endInto:!manual && _phase == MixOwningA ? MixWatching : MixReleased];
        [self wake];
        return;
    }
    double position = positionOf(state);
    CGFloat progress;
    if (_phase != MixOwningA) {
        progress = MAX(_progress, (position - _plan.inStart) / (_plan.inEnd - _plan.inStart));
    } else {
        if (position < acquisitionStart(_plan)) {
            [self endInto:MixWatching];
            [self wake];
            return;
        }
        CFTimeInterval now = SG_MEDIA_CLOCK();
        if (state.playbackSpeed > 0 && _deadlineSpeed != state.playbackSpeed) {
            _deadlineSpeed = state.playbackSpeed;
            _arrivalDeadline = now + MAX(0, _plan.outEnd - position) / _deadlineSpeed + kArrivalWait;
        }
        if (now > _arrivalDeadline) {
            _missed = YES;
            [self endInto:MixReleased];
            return;
        }
        progress = MAX(0, (MIN(position, state.duration) - _plan.outStart) / (_plan.outEnd - _plan.outStart));
    }
    if (progress >= 1) {
        if (_phase != MixOwningA) {
            _phase = MixHoldingB;
            if (field) {
                [self endInto:MixReleased];
                [self wake];
                return;
            }
            SGRMixPage *settled = SGRPlayerObservePage(pager);
            CFTimeInterval now = SG_MEDIA_CLOCK();
            if (!_settleDeadline) _settleDeadline = now + kArrivalWait;
            _handbackPage = SGRPlayerPageMatches(settled, sg_playURI, sg_playUID ?: _plan.toUID) ? settled : nil;
            _handbackGeneration = SGRPlayerMutationGeneration(_lease);
            if (now >= _settleDeadline) {
                [self endInto:MixReleased];
                [self wake];
                return;
            }
        }
        progress = 1;
    }
    _progress = progress;
    CGFloat opacity = progress * progress * (3 - 2 * progress);
    [_view show:opacity];
    [_motion show:opacity];
}

- (void)evaluate {
    if (_installing && _phase != MixAcquiring) { [self wake]; return; }
    SPTPlayerState *state = sg_acceptedState;
    if (_interrupted && (_cancelledSerial || _occurrence != _watchOccurrence || !sameTransitionFacts(_interrupted, sg_facts) ||
        positionOf(state) >= _interrupted.outEnd ||
        (!SGRPlayerMorphHoldsCover() && !SGRPlayerClosePending() && !SGRPlayerIsVisible()))) {
        [self endInto:MixReleased];
        _missed = YES;
    }
    if (SGRPlayerMorphHoldsCover() || (_interrupted && SGRPlayerClosePending())) return;
    if (_interrupted && _phase == MixReleased) {
        if (_wakePending) return;
        _phase = MixWatching;
    }
    BOOL from = playing(_plan.fromURI, _plan.fromUID);
    BOOL to = playing(_plan.toURI, _plan.toUID);
    if (_lease || _motion || _phase == MixAcquiring) {
        from = from && _occurrence == _watchOccurrence;
        to = to && _occurrence != _watchOccurrence && (_phase == MixOwningA || _occurrence == _blendOccurrence);
    }
    if (_phase == MixAcquiring) {
        if (!from || !sameTransitionFacts(_plan, sg_facts) || [self isInactive] || stateHolds(state) || !SGRPlayerIsVisible() || SGRPlayerMorphHoldsCover() ||
            (SGRPlayerCoverHidden() && !SGRPlayerMotionShowing())) {
            [self endInto:MixReleased];
            [self wake];
        }
        return;
    }
    if (_lease || _motion) {
        if ([self isInactive]) {
            [self endInto:_phase == MixOwningA ? MixWatching : MixReleased];
            return;
        }
        if (from && _phase == MixOwningA && sameTransitionFacts(_plan, sg_facts)) {
            [self advance:state];
            return;
        }
        if (to && (_phase != MixOwningA || sameTransitionFacts(_plan, sg_arrived) || sameTransitionFacts(_plan, sg_facts) || positionOf(state) >= _plan.inEnd)) {
            if (_phase == MixOwningA) {
                _blendOccurrence = _occurrence;
                _phase = MixBlendingB;
                if (_lease) SGRPlayerUpdateArtwork(_lease, sg_playURI, sg_playUID ?: _plan.toUID, _motion.poster ?: _toImage);
            }
            [self advance:state];
            return;
        }
        [self endInto:MixReleased];
    }
    if (!sameTransitionFacts(_plan, sg_facts) || (from && _watchOccurrence != _occurrence)) [self adopt:sg_facts];
    from = playing(_plan.fromURI, _plan.fromUID);
    if (_phase != MixWatching) return;
    [_arm invalidate];
    _arm = nil;
    double position = positionOf(state), start = acquisitionStart(_plan);
    if (!from || position >= _plan.outEnd) {
        _missed = YES;
        [self endInto:MixReleased];
        return;
    }
    if ([self isInactive]) {
        [_link invalidate];
        _link = nil;
        return;
    }
    if (SGRPlayerMotionShowing()) {
        [_link invalidate];
        _link = nil;
        _renderBoundaries = 0;
        _anchor = _renderCandidate = nil;
        if (stateHolds(state) || !SGRPlayerIsVisible() || state.playbackSpeed <= 0) return;
        if (position < start) [self waitSeconds:(start - position) / state.playbackSpeed];
        else [self acquire];
        return;
    }
    UICollectionView *pager = (id)SGRPlayerCoverList();
    SGRMixPage *observed = SGRPlayerCandidatePage(pager);
    BOOL verified = SGRPlayerPageMatches(observed, sg_playURI, sg_playUID ?: _plan.fromUID);
    // A crossfade clamped to the song's start has no earlier position to anchor on.
    BOOL firstPosition = start == 0 && position == 0;
    if ((position < start || firstPosition || _interrupted) && SGRPlayerIsVisible()) {
        if (!verified) observed = nil;
        if (observed != _anchor) {
            [_link invalidate];
            _link = nil;
            _anchor = observed;
            _renderCandidate = observed;
            _renderBoundaries = observed ? 2 : 0;
        }
    }
    if (!_interrupted && !firstPosition && ((!_anchor && position >= start) ||
        (position >= _plan.outStart && seen(pager) && !SGRPlayerPagerMoving(pager) && !verified))) {
        _missed = YES;
        [self endInto:MixReleased];
        return;
    }
    if (_interrupted && !_anchor) return;
    if (stateHolds(state) || !SGRPlayerIsVisible() || state.playbackSpeed <= 0) return;
    if (_renderBoundaries) {
        if (!_link) {
            _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(frame:)];
            [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
        }
    } else if (firstPosition && !_anchor) {
        if (seen(pager)) [self waitSeconds:kHeldRetry];
    } else if (position < start) {
        double wait = (start - position) / state.playbackSpeed;
        [self waitSeconds:_anchor ? wait : MIN(wait, kHeldRetry)];
    } else if (_toImage || SGRPlayerBackground() == SGRPlayerBackgroundAnimated) [self acquire];
}

- (void)resumeIfReported {
    if (!_cancelledSerial || _occurrence != _watchOccurrence || !playing(_plan.fromURI, _plan.fromUID) ||
        !_plan.timesKnown || !sameTransitionFacts(_plan, sg_facts) || !sg_artworkOn) return;
    if (!SGTransitionConsumeRestart(_occurrence, _cancelledSerial, _plan.outStart)) return;
    _cancelledSerial = 0;
    _missed = NO;
    _phase = MixWatching;
}

- (void)commandAtEpoch:(uint64_t)epoch serial:(uint64_t)serial {
    if (epoch != _occurrence) return;
    _cancelledSerial = serial;
    _missed = YES;
    [self endInto:MixReleased];
    [self resumeIfReported];
    [self wake];
}

- (void)occurrenceChanged:(uint64_t)epoch {
    _occurrence = epoch;
    _cancelledSerial = 0;
}
@end

static void occurrenceChanged(uint64_t epoch) {
    [sg_mixStage occurrenceChanged:epoch];
}

static void acceptStageReport(void) {
    [sg_mixStage resumeIfReported];
}

static void stageFollows(void) {
    [sg_mixStage evaluate];
}

void SGRPlayerMixStageLostCover(void) {
    [sg_mixStage lostCover];
}

void SGRPlayerMixMorphChanged(BOOL hidden) {
    [sg_mixStage morphChanged:hidden];
}

void SGRPlayerMixCoverLaidOut(void) {
    if (!atomic_load(&sg_mixEnabled)) return;
    [sg_mixStage wake];
}

#pragma mark - wiring

@interface SGRMixWatcher : NSObject <SGPlayerStateObserver>
@end

@implementation SGRMixWatcher
- (void)playerStateDidReport:(SPTPlayerState *)state {
    if (!atomic_load(&sg_mixEnabled)) return;
    reconcile(YES);
    [sg_mixStage readTracks:sg_acceptedState];
}
- (void)playerStateDidChange:(SPTPlayerState *)state {
    if (!atomic_load(&sg_mixEnabled)) return;
    // A new song's length, which the bands are placed by.
    layOutSliders();
    reconcile(NO);
}
@end

static SGRMixWatcher *sg_mixWatcher;

static void artworkCommand(uint64_t epoch, uint64_t serial) {
    [sg_mixStage commandAtEpoch:epoch serial:serial];
}

%ctor {
    if (!SGRedesignedUI()) return;
    readOptions();
    sg_sliders = [NSHashTable weakObjectsHashTable];
    sg_mixStage = [SGRMixStage new];
    sg_mixWatcher = [SGRMixWatcher new];
    SGAddPlayerStateObserver(sg_mixWatcher);
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    // Both are posted on the main thread.
    [center addObserverForName:SGAutoMixTransitionDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        if (!atomic_load(&sg_mixEnabled)) return;
        reconcile(NO);
    }];
    void (^optionsChanged)(NSNotification *) = ^(NSNotification *note) {
        BOOL wasEnabled = atomic_load(&sg_mixEnabled);
        BOOL wasArtworkOn = sg_artworkOn;
        readOptions();
        if ([note.name isEqual:SGOptimizedModeDidChange] && wasArtworkOn == sg_artworkOn) return;
        if (!wasEnabled && atomic_load(&sg_mixEnabled)) {
            sg_facts = sg_arrived = nil;
            sg_fromReport = nil;
            sg_playURI = sg_playUID = nil;
            reconcile(YES);
        }
        bandsChanged();
        [sg_mixStage restart];
    };
    [center addObserverForName:SGAutoMixPlayerOptionsDidChangeNotification object:nil queue:nil usingBlock:optionsChanged];
    [center addObserverForName:SGOptimizedModeDidChange object:nil queue:nil usingBlock:optionsChanged];
}
