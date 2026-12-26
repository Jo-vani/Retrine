#import "Core/SGCore.h"
#import "AutoMix.h"
#import "AutoMixPreview.h"
#import "SGTransitionFactsInternal.h"
#import "SGTransitionActivity.h"
#import "SGAutoMixPairs.h"
#import "SGAutoMixStructure.h"
#import "SGAutoMixEngine.h"
#import "SGTransitionCommands.h"
#import "Shared/Player/SpeedPitch.h"
#import "Shared/Sing/Sing.h"
#import "Settings/SGPageStyle.h"
#import "Shared/GlassNotice/SGGlassNotice.h"
#import <stdatomic.h>

static _Atomic(AudioUnit) previewOutput;
static _Atomic double previewRate;

static double outputRate(void) {
    AudioStreamBasicDescription f;
    if (!SGPlayerStageFormat(&f) || f.mFormatID != kAudioFormatLinearPCM || f.mChannelsPerFrame != 2 ||
        f.mBitsPerChannel != 32 || f.mBytesPerFrame != sizeof(float) || !(f.mFormatFlags & kAudioFormatFlagIsFloat) ||
        !(f.mFormatFlags & kAudioFormatFlagIsNonInterleaved) || f.mFormatFlags & kAudioFormatFlagIsBigEndian ||
        !(f.mSampleRate > 0 && f.mSampleRate <= SGAutoMixMaxRate)) return 0;
    return f.mSampleRate;
}

static BOOL eligible(SPTPlayerState *state, BOOL arriving) {
    return SGFlag(SGKeyAutoMix, NO) && SGAutoMixCurrentStyle() == SGAutoMixLocal && SGPlayerPlaybackIsLocal() &&
        !state.options.repeatingTrack && fabs(SGPlayerSpeed() - 1) < .001 && SGPublishedPlayer() &&
        (arriving || !SGPlayerRestricted(state, @"disallowSkippingNext")) && !SGPlayerRestricted(state, @"disallowSeeking");
}

@interface SGAutoMixDriver : NSObject <SGPlayerStateObserver>
- (void)updateFromReport:(BOOL)report;
- (void)reset;
- (BOOL)preview:(NSString *)key pair:(SGAutoMixPair)pair;
@end

static SGAutoMixDriver *driver;
static void *phaseSignal;
static BOOL issuing;

static void commandIssued(void) {
    if (!issuing) [driver reset];
}

static void finishMix(uint64_t bufferedFrames) {
    if (SGAutoMixEngineFinish(bufferedFrames))
        dispatch_source_merge_data((__bridge dispatch_source_t)phaseSignal, 1);
}

// SpeedPitch's release/acquire handoff publishes the process-lifetime source before the first pull.
static OSStatus mixStage(UInt32 frames, AudioBufferList *data, UInt32 *sounding, SGPlayerPull pull, void *context) {
    SGAutoMixPhase before = SGAutoMixEnginePhase();
    OSStatus status = SGAutoMixEngineStage(frames, data, sounding, pull, context);
    SGAutoMixPhase after = SGAutoMixEnginePhase();
    if (after == SGAutoMixMixing) SGSingAfterMixPull(finishMix);
    else if (before != after) dispatch_source_merge_data((__bridge dispatch_source_t)phaseSignal, 1);
    return status;
}

@implementation SGAutoMixDriver {
    NSString *_key, *_source, *_destination;
    SGAutoMixPlan _plan;
    BOOL _preview, _awaitingLanding, _skipped, _seeking, _announced;
    double _previewTarget, _previewIssuedAt;
    double _scheduledAt, _scheduledPosition;
    uint64_t _intent;
    double _rate;
    SGTransitionFacts *_facts;
}

- (void)reset {
    _key = _source = _destination = nil;
    atomic_store(&previewOutput, NULL);
    _preview = _awaitingLanding = _skipped = _seeking = _announced = NO;
    _facts = nil;
    SGAutoMixSetLocalActivity(nil, NULL);
    SGAutoMixSetLocalPlan(nil, 0, 0, 0);
    SGTransitionTrackLocalCommands(NULL);
    SGSingEndMix();
    SGAutoMixEngineCancel(true);
    SGPlayerSetMixStage(NULL);
}

- (void)issue:(dispatch_block_t)command {
    issuing = YES;
    if (_destination) SGSingPerformMixCommand(_destination, command);
    else command();
    _intent = SGTransitionLatestCommand();
    issuing = NO;
}

- (void)present:(SPTPlayerState *)state {
    if (SGAutoMixEngineProgress() < 0) return;
    SGAutoMixSetLocalActivity(_facts, SGAutoMixEngineProgress);
    if (_announced) return;
    _announced = YES;
    if (UIApplication.sharedApplication.applicationState == UIApplicationStateActive)
        [SGGlassNotice showIn:SGTopController().view.window title:SGL(@"settings.automix.title", @"AutoMix")
            detail:state.track.trackTitle symbol:@"arrow.triangle.merge"];
}

- (void)updateFromReport:(BOOL)report {
    if (issuing && _awaitingLanding) return;
    SPTPlayerState *state = SGPlayerState();
    id<SPTPlayer> player = SGPublishedPlayer();
    SGAutoMixPhase phase = SGAutoMixEnginePhase();
    if (_key && _intent != SGTransitionLatestCommand()) {
        [self reset];
        return;
    }
    if (phase == SGAutoMixIdle && _destination) [self reset];
    if (phase == SGAutoMixDraining) return;
    BOOL arriving = phase != SGAutoMixScheduled && [_destination isEqual:SGURIString(state.track.URI)];
    if (!eligible(state, arriving)) {
        SGAutoMixAskStructure(nil, nil);
        if ((phase == SGAutoMixGathering || phase == SGAutoMixReady) && SGPlayerPlaybackIsLocal()) {
            SGAutoMixEngineCancel(false);
        } else if (_key) [self reset];
        else SGAutoMixSetLocalPlan(nil, 0, 0, 0);
        return;
    }
    if (state.isPaused || !state.isPlaying || state.isLoading) {
        SGAutoMixSetLocalActivity(nil, NULL);
        return;
    }
    if (phase == SGAutoMixMixing) {
        if (!arriving) [self reset];
        else [self present:state];
        return;
    }
    if (arriving) {
        _skipped = YES;
        if (!_seeking && _plan.pair.entry > 0) {
            _seeking = YES;
            SGTransitionObserveActivityClock(state);
            [self issue:^{ [player seekTo:self->_plan.pair.entry]; }];
        } else if (!_seeking || SGTransitionCommandConfirmed(_intent, state, SGSingSourceAsOf(state), state.duration)) {
            SGAutoMixEngineBegin(_rate, SGSingHeldLead() > 0);
            if (SGAutoMixEnginePhase() == SGAutoMixMixing) [self present:state];
        }
        return;
    }
    NSString *key = SGAutoMixPairKey(state);
    if (_key && ![_key isEqual:key]) {
        if (phase == SGAutoMixScheduled && SGAutoMixEngineUnschedule()) phase = SGAutoMixIdle;
        if (phase != SGAutoMixIdle) {
            SGAutoMixEngineCancel(![_source isEqual:SGURIString(state.track.URI)]);
            if (SGAutoMixEnginePhase() == SGAutoMixIdle) [self reset];
            return;
        }
        [self reset];
    }
    if (phase == SGAutoMixReady) {
        if (!_skipped) {
            if (![_key isEqual:SGAutoMixPairKey(player.state)]) {
                SGAutoMixEngineCancel(false);
                return;
            }
            _skipped = YES;
            [self issue:^{ [player skipToNextTrackWithOptions:nil]; }];
        }
        return;
    }
    if (phase == SGAutoMixGathering) return;
    double stamp = state.timestamp.timeIntervalSinceReferenceDate;
    double sourcePosition = SGSingSourceAsOf(state);
    if (_awaitingLanding) {
        // A paused seek has no running command clock. Its resumed report does.
        double elapsed = stamp - _previewIssuedAt;
        if (!report || !state.timestamp || elapsed <= 0 ||
            !SGTransitionSeekMatches(_previewTarget, sourcePosition, elapsed * state.playbackSpeed)) return;
        _awaitingLanding = NO;
    }
    if (key) SGAutoMixAskStructure(SGURIString(state.track.URI), SGURIString(SGPlayerUpNextIn(state).URI));
    SGAutoMixPlan plan = _plan;
    BOOL planned = key && (_preview || SGAutoMixPlanCurrent(state, NULL, &plan));
    double rate = outputRate();
    if (phase == SGAutoMixScheduled) {
        BOOL fresh = report && (stamp > _scheduledAt || (stamp == _scheduledAt && sourcePosition != _scheduledPosition));
        if (!fresh && planned && _rate == rate && plan.pair.exit == _plan.pair.exit &&
            plan.pair.entry == _plan.pair.entry && plan.seconds == _plan.seconds) return;
        if (!SGAutoMixEngineUnschedule()) return;
    }
    double until = planned ? plan.pair.exit - state.position - SGSingHeldLead() : 0;
    if (!isfinite(until) || !rate || until * rate < 1) {
        if (_key) [self reset];
        else SGAutoMixSetLocalPlan(nil, 0, 0, 0);
        return;
    }
    _plan = plan;
    SGAutoMixSetLocalPlan(state, _plan.pair.exit, _plan.pair.entry, _plan.seconds);
    _key = key;
    _source = SGURIString(state.track.URI);
    _rate = rate;
    _scheduledAt = stamp;
    _scheduledPosition = sourcePosition;
    _destination = SGURIString(SGPlayerUpNextIn(state).URI);
    _facts = SGAutoMixCurrentTransition();
    if (phase != SGAutoMixScheduled && !_preview) {
        SGTransitionTrackLocalCommands(commandIssued);
        _intent = SGTransitionLatestCommand();
    }
    atomic_store(&previewOutput, NULL);
    // Count upstream pulls: Sing can start reading ahead without another player report.
    uint64_t toExit = llround(until * rate);
    UInt32 overlap = (UInt32)llround(fmin(until, _plan.seconds) * rate);
    SGAutoMixEngineGather(overlap, toExit - overlap);
    SGPlayerSetMixStage(mixStage);
}

- (BOOL)preview:(NSString *)key pair:(SGAutoMixPair)pair {
    SPTPlayerState *state = SGPlayerState();
    double rate = outputRate();
    SGAutoMixPlan draft;
    if (!eligible(state, NO) || !rate || ![key isEqual:SGAutoMixPairKey(state)] ||
        !SGAutoMixPlanCurrent(state, &pair, &draft) ||
        (SGAutoMixEnginePhase() != SGAutoMixIdle && !SGAutoMixEngineUnschedule())) return NO;
    [self reset];
    _plan = draft;
    _preview = YES;
    if (state.isPaused && !SGPlayerMusicOutputRunning()) {
        atomic_store(&previewRate, rate);
        atomic_store(&previewOutput, SGPlayerMusicOutput());
    }
    _key = key;
    SGTransitionTrackLocalCommands(commandIssued);
    id<SPTPlayer> player = SGPublishedPlayer();
    _awaitingLanding = YES;
    _previewTarget = fmax(0, pair.exit - 2 * _plan.seconds);
    _previewIssuedAt = SG_WALL_CLOCK();
    uint64_t before = SGTransitionLatestCommand();
    [self issue:^{ [player seekTo:self->_previewTarget]; }];
    if (_intent == before) {
        [self reset];
        return NO;
    }
    if (state.isPaused) [player resume:nil];
    return YES;
}

- (void)playerStateDidReport:(SPTPlayerState *)state { [self updateFromReport:YES]; }
- (void)playerStateDidChange:(SPTPlayerState *)state {}
@end

BOOL SGAutoMixPlayTransition(NSString *key, SGAutoMixPair pair) {
    return [driver preview:key pair:pair];
}

static void outputChanged(AudioUnit unit) {
    // A stopped connected output is announced again by startOutput on preview resume.
    if (unit && unit == atomic_load(&previewOutput) && outputRate() == atomic_load(&previewRate)) return;
    SGAutoMixEngineCancel(true);
    dispatch_async(dispatch_get_main_queue(), ^{
        [driver reset];
        [driver updateFromReport:NO];
    });
}

void SGAutoMixStartDriver(void) {
    if (!SGPlayerWatchMusicOutput(outputChanged)) return;
    dispatch_source_t updates = dispatch_source_create(DISPATCH_SOURCE_TYPE_DATA_ADD, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_event_handler(updates, ^{ [driver updateFromReport:NO]; });
    dispatch_resume(updates);
    phaseSignal = (__bridge_retained void *)updates;
    driver = [SGAutoMixDriver new];
    SGAddPlayerStateObserver(driver);
    for (NSString *name in @[SGTransitionSettingsDidChangeNotification, SGPlayerPlaybackLocationDidChangeNotification,
                              SGAutoMixPlayerOptionsDidChangeNotification])
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            [driver updateFromReport:NO];
        }];
    [driver updateFromReport:NO];
}
