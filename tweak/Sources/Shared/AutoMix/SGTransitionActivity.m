#import "SGTransitionActivity.h"
#import "SGTransitionCommands.h"
#import "SGTransitionFactsInternal.h"
#import "AutoMix.h"
#import "AutoMixPreview.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/SGMediaClock.h"
#import "Core/SGPrefs.h"

NSNotificationName const SGAutoMixActivityDidChangeNotification = @"SGAutoMixActivityDidChangeNotification";

@implementation SGTransitionActivity
- (instancetype)initWithPlan:(SGTransitionFacts *)plan generation:(NSUInteger)generation progress:(double)progress {
    if ((self = [super init])) {
        _generation = generation;
        _fromURI = plan.fromURI;
        _fromUID = plan.fromUID;
        _toURI = plan.toURI;
        _toUID = plan.toUID;
        _phase = !plan ? SGTransitionIdle : plan.timesKnown ? SGTransitionCrossfading : SGTransitionMixing;
        _hasProgress = _phase == SGTransitionCrossfading;
        if (_hasProgress) _progress = progress;
    }
    return self;
}
@end

static BOOL matches(SPTPlayerTrack *track, NSString *uri, NSString *uid) {
    if (!uri || ![track isKindOfClass:NSClassFromString(@"SPTPlayerTrack")] || ![SGURIString(track.URI) isEqual:uri]) return NO;
    return !uid || ([track respondsToSelector:@selector(UID)] && [track.UID isEqual:uid]);
}

static BOOL canPlay(SPTPlayerState *state) {
    return SGPlayerPlaybackIsLocal() && state.isPlaying && !state.isPaused && !state.isLoading &&
        !([state respondsToSelector:@selector(isBuffering)] && state.isBuffering) &&
        isfinite(state.playbackSpeed) && state.playbackSpeed > 0 && isfinite(state.position) && state.position >= 0 &&
        !state.options.repeatingTrack && [SGURIString(state.contextURI) hasPrefix:@"spotify:playlist:"];
}

static BOOL usablePlan(SGTransitionFacts *plan) {
    return (plan.kind == SGTransitionKindCrossfade && plan.timesKnown) ||
           (plan.kind == SGTransitionKindSpotifyAutomix && !plan.timesKnown);
}

@interface SGTransitionMonitor : NSObject <SGPlayerStateObserver> {
    BOOL _enabled, _inactive;
    SPTPlayerState *_report;
    SGTransitionFacts *_upcoming, *_incoming, *_active, *_local, *_published;
    double (*_localProgress)(void);
    NSUInteger _generation;
    double _progress, _incomingOffset, _mixDeadline;
    NSTimer *_boundary;
    uint64_t _command;
    SPTPlayerTrack *_interrupted;
}
- (SGTransitionActivity *)snapshot;
- (void)setLocalMix:(SGTransitionFacts *)plan progress:(double (*)(void))progress;
@end

@implementation SGTransitionMonitor

- (double)progressFor:(SGTransitionFacts *)plan position:(double)position {
    if (!plan.timesKnown) return 0;
    double fraction = plan == _incoming ?
        (position - plan.inStart + _incomingOffset) / (plan.inEnd - plan.inStart) :
        (position - plan.outStart) / (plan.outEnd - plan.outStart);
    return MIN(1, MAX(plan == _active ? _progress : 0, fraction));
}

- (SGTransitionActivity *)snapshot {
    if (_published && _published == _local) {
        return [[SGTransitionActivity alloc] initWithPlan:_local generation:_generation progress:_localProgress()];
    }
    _progress = [self progressFor:_active position:_report.position];
    return [[SGTransitionActivity alloc] initWithPlan:_published generation:_generation progress:_progress];
}

#if SG_DRIVER
- (void)addDiagnostics:(NSMutableDictionary *)activity {
    activity[@"enabled"] = @(_enabled);
    activity[@"inactive"] = @(_inactive);
    activity[@"canPlay"] = @(canPlay(SGPlayerState()));
    activity[@"interrupted"] = @(_interrupted != nil);
    activity[@"hasReport"] = @(_report != nil);
    activity[@"hasUpcoming"] = @(_upcoming != nil);
    activity[@"hasIncoming"] = @(_incoming != nil);
    activity[@"armed"] = @(_boundary.valid);
}
#endif

- (void)updatePresentation {
    SGTransitionFacts *plan = _enabled && !_inactive ? (_local ?: _active) : nil;
    if (plan == _published) return;
    _published = plan;
    ++_generation;
    [NSNotificationCenter.defaultCenter postNotificationName:SGAutoMixActivityDidChangeNotification object:nil];
}

- (void)setLocalMix:(SGTransitionFacts *)plan progress:(double (*)(void))progress {
    _local = plan;
    _localProgress = progress;
    [self updatePresentation];
}

- (void)publish:(SGTransitionFacts *)plan {
    _progress = [self progressFor:plan position:_report.position];
    _active = plan;
    [self updatePresentation];
}

- (void)cancel {
    [_boundary invalidate];
    _boundary = nil;
    _report = nil;
    _upcoming = _incoming = nil;
    [self publish:nil];
}

- (void)commandIssued {
    uint64_t latest = SGTransitionLatestCommand();
    if (latest == _command) return;
    _command = latest;
    _interrupted = _report.track ?: SGPlayerState().track;
    [self cancel];
}

- (void)evaluate {
    [_boundary invalidate];
    _boundary = nil;
    [self commandIssued];
    if (!_report || !canPlay(_report)) {
        [self cancel];
        return;
    }
    double position = _report.position, speed = _report.playbackSpeed;
    SGTransitionFacts *show = nil;
    double delay = 0;
    if (_incoming) {
        delay = _incoming.timesKnown ? (_incoming.inEnd - _incomingOffset - position) / speed :
            MIN(_mixDeadline - SG_MEDIA_CLOCK(), (_report.duration - position) / speed);
        if (delay > 0) show = _incoming;
        else _incoming = nil;
    }
    if (!show && _upcoming.timesKnown) {
        if (position < _upcoming.outStart) {
            delay = (_upcoming.outStart - position) / speed;
        } else if (position < _upcoming.outEnd) {
            delay = (_upcoming.outEnd - position) / speed;
            show = _upcoming;
        } else {
            _upcoming = nil;
        }
    }
    if (delay > 0) {
        _boundary = [NSTimer timerWithTimeInterval:delay repeats:NO block:^(NSTimer *timer) {
            [self evaluate];
        }];
        [NSRunLoop.mainRunLoop addTimer:_boundary forMode:NSRunLoopCommonModes];
    }
    [self publish:show];
}

- (void)arrive:(SPTPlayerState *)state {
    SGTransitionFacts *plan = _upcoming;
    if (!plan || !matches(state.track, plan.toURI, plan.toUID) ||
        ![SGURIString(state.contextURI) isEqual:SGURIString(_report.contextURI)] ||
        !state.timestamp || !_report.timestamp) return;
    double elapsed = [state.timestamp timeIntervalSinceDate:_report.timestamp];
    double outgoing = _report.positionAsOfTimestamp + elapsed * _report.playbackSpeed;
    if (elapsed < 0 || !isfinite(outgoing)) return;
    if (plan.kind == SGTransitionKindSpotifyAutomix) {
        const double minimumRemainingSeconds = 1, presentationSeconds = 5.5;
        if (!isfinite(_report.duration) || _report.duration - outgoing <= minimumRemainingSeconds ||
            !isfinite(state.duration) || state.duration <= state.position) return;
        _mixDeadline = SG_MEDIA_CLOCK() + presentationSeconds;
    } else {
        const double arrivalSlackSeconds = 1;
        if (outgoing < plan.outStart - arrivalSlackSeconds || outgoing >= plan.outEnd ||
            state.position < plan.inStart || state.position >= plan.inEnd) return;
        // Both clocks describe the same overlap. Only carry the part missing from B's clock.
        double carried = [self progressFor:plan position:outgoing] * (plan.inEnd - plan.inStart);
        _incomingOffset = MAX(0, carried - (state.positionAsOfTimestamp - plan.inStart));
    }
    _incoming = plan;
}

- (void)factsChanged {
    // Either observer can run first for a publication. Only a report may prove handoff.
    if (!_report || _report != SGPlayerState()) return;
    SGTransitionFacts *plan = SGAutoMixCurrentTransition();
    SGTransitionSettings settings;
    if (plan && SGTransitionSettingsRead(&settings) && !settings.automix && !settings.crossfade) plan = nil;
    _upcoming = usablePlan(plan) && matches(_report.track, plan.fromURI, plan.fromUID) && [_report.future isKindOfClass:NSArray.class] &&
        matches(_report.future.firstObject, plan.toURI, plan.toUID) ? plan : nil;
    [self evaluate];
}

- (void)settingsChanged {
    _incoming = nil;
    if (_enabled && !_inactive && !_interrupted) [self factsChanged];
}

- (void)playerStateDidReport:(SPTPlayerState *)state {
    if (!_enabled || _inactive) return;
    [self commandIssued];
    if (!canPlay(state)) {
        [self cancel];
        return;
    }
    SGTransitionObserveActivityClock(state);
    if (_interrupted) {
        NSString *uid = [_interrupted respondsToSelector:@selector(UID)] ? _interrupted.UID : nil;
        if (matches(state.track, SGURIString(_interrupted.URI), uid)) {
            uint64_t command = _command;
            SGAutoMixRefreshTransition();
            if (!_enabled || _inactive || !_interrupted || state != SGPlayerState() || !canPlay(state)) return;
            SGTransitionFacts *plan = SGAutoMixCurrentTransition();
            if (!usablePlan(plan) || !SGTransitionCommandConfirmed(command, state, state.positionAsOfTimestamp,
                                                                   plan.timesKnown ? plan.outStart : INFINITY)) return;
        }
        _interrupted = nil;
    }
    if (_incoming && (!matches(state.track, _incoming.toURI, _incoming.toUID) ||
        ![SGURIString(state.contextURI) isEqual:SGURIString(_report.contextURI)])) _incoming = nil;
    if (_upcoming && !matches(state.track, _upcoming.fromURI, _upcoming.fromUID)) [self arrive:state];
    _report = state;
    [self factsChanged];
}

- (void)playerStateDidChange:(SPTPlayerState *)state {}

- (void)optionsChanged {
    BOOL enabled = SGFlag(SGKeyAutoMixShowProgress, NO);
    if (_enabled == enabled) return;
    _enabled = enabled;
    if (enabled) {
        if (!_interrupted) _command = SGTransitionLatestCommand();
        SGTransitionWatchCommands(^{ [self commandIssued]; });
        [self playerStateDidReport:SGPlayerState()];
    } else {
        SGTransitionWatchCommands(nil);
        [self cancel];
    }
    [self updatePresentation];
}

- (void)lifecycle:(NSNotification *)note {
    _inactive = ![note.name isEqual:UIApplicationDidBecomeActiveNotification];
    if (_inactive) [self cancel];
    else [self playerStateDidReport:SGPlayerState()];
    [self updatePresentation];
}

- (void)start {
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    _inactive = UIApplication.sharedApplication.applicationState != UIApplicationStateActive;
    for (NSString *name in @[UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification,
                              UIApplicationDidBecomeActiveNotification])
        [center addObserver:self selector:@selector(lifecycle:) name:name object:nil];
    [center addObserver:self selector:@selector(optionsChanged) name:SGAutoMixPlayerOptionsDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(factsChanged) name:SGAutoMixTransitionDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(cancel) name:SGPlayerPlaybackLocationDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(settingsChanged) name:SGTransitionSettingsDidChangeNotification object:nil];
    [self optionsChanged];
    SGAddPlayerStateObserver(self);
}
@end

static SGTransitionMonitor *sg_monitor;

void SGAutoMixSetLocalActivity(SGTransitionFacts *plan, double (*progress)(void)) {
    [sg_monitor setLocalMix:plan progress:progress];
}

void SGAutoMixStartActivity(void) {
    sg_monitor = [SGTransitionMonitor new];
    [sg_monitor start];
}

SGTransitionActivity *SGAutoMixCurrentActivity(void) {
    return sg_monitor ? [sg_monitor snapshot] : [SGTransitionActivity new];
}

#if SG_DRIVER
void SGAutoMixAddActivityDiagnostics(NSMutableDictionary *activity) {
    [sg_monitor addDiagnostics:activity];
}
#endif
