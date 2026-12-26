#import <Foundation/Foundation.h>
#import "Shared/AutoMix/AutoMix.h"
#import "Shared/AutoMix/SGAutoMixPairs.h"
#import "Shared/AutoMix/SGAutoMixStructure.h"
#import "Shared/AutoMix/SGAutoMixEngine.h"
#import "Shared/AutoMix/AutoMixPreview.h"
#import "Shared/AutoMix/SGTransitionFactsInternal.h"
#import "Shared/AutoMix/SGTransitionCommands.h"
#import "Shared/AutoMix/SGTransitionActivity.h"
#import "Shared/GlassNotice/SGGlassNotice.h"
#import "Shared/Player/SpeedPitch.h"
#import "Shared/Player/PlayerState.h"

// Real facts and local driver, with Spotify reports and command delivery supplied by the fixture.
@interface SPTPlayerTrack ()
@property (nonatomic, copy) NSString *trackTitle;
@property (nonatomic, strong) id URI;
@property (nonatomic, copy) NSString *UID;
@property (nonatomic, copy) NSDictionary *metadata;
@end
@implementation SPTPlayerTrack
@end
@interface SPTPlayerOptions ()
@property (nonatomic) BOOL repeatingTrack;
@end
@implementation SPTPlayerOptions
@end
@interface Restrictions : NSObject
@property (nonatomic) BOOL disallowSkippingNext;
@end
@implementation Restrictions @end
@interface SPTPlayerState ()
@property (nonatomic) double duration;
@property (nonatomic) double position;
@property (nonatomic) double positionAsOfTimestamp, playbackSpeed;
@property (nonatomic, strong) NSDate *timestamp;
@property (nonatomic, strong) Restrictions *restrictions;
@property (nonatomic) BOOL isPlaying, isPaused, isLoading;
@property (nonatomic, strong) SPTPlayerTrack *track;
@property (nonatomic, strong) id contextURI;
@property (nonatomic, strong) SPTPlayerOptions *options;
@property (nonatomic, copy) NSArray *future;
@end
@implementation SPTPlayerState
@end

static SPTPlayerState *state;
static SGTransitionSettings settings;
static BOOL local = YES, settingsKnown = YES;
static id<SGPlayerStateObserver> observer;
static SGPlayerMixStage mixer;
static SGTransitionFacts *active;
static SGPlayerOutputWatcher outputWatcher;
static BOOL running;
static double wall = 1000;
double fixtureTime(void) { return wall; }
static double seek;
static BOOL skipped;
@interface SPTEsperantoPlayer : NSObject
@end
@implementation SPTEsperantoPlayer
- (SPTPlayerState *)state { return state; }
- (id)seekTo:(double)position relative:(long long)relative options:(id)options creatorTimestampPositionMs:(double)creator {
    seek = position;
    return nil;
}
- (void)seekTo:(double)seconds { [self seekTo:seconds relative:0 options:nil creatorTimestampPositionMs:0]; }
- (id)skipToNextTrackWithOptions:(id)options track:(id)track loggingParams:(id)params { skipped = YES; return nil; }
- (id)skipToPreviousTrackWithOptions:(id)options track:(id)track loggingParams:(id)params { return nil; }
- (id)skipToNextTrackWithOptions:(id)options { return [self skipToNextTrackWithOptions:options track:nil loggingParams:nil]; }
- (id)resume:(id)options {
    running = YES;
    state.isPaused = NO;
    outputWatcher(SGPlayerMusicOutput());
    return nil;
}
@end
static SPTEsperantoPlayer *player;
id<SPTPlayer> SGPublishedPlayer(void) { return (id)player; }
double SGPlayerSpeed(void) { return 1; }
BOOL SGPlayerWatchMusicOutput(SGPlayerOutputWatcher watcher) { outputWatcher = watcher; return YES; }
AudioUnit SGPlayerMusicOutput(void) { return (AudioUnit)(uintptr_t)1; }
BOOL SGPlayerMusicOutputRunning(void) { return running; }
double SGSingHeldLead(void) { return 0; }
void SGSingAfterMixPull(void (*finish)(uint64_t)) { finish(0); }
double SGSingSourceAsOf(SPTPlayerState *s) { return s.positionAsOfTimestamp; }
void SGSingPerformMixCommand(NSString *destination, dispatch_block_t command) { command(); }
void SGSingEndMix(void) {}
BOOL SGPlayerStageFormat(AudioStreamBasicDescription *format) {
    *format = (AudioStreamBasicDescription){48000, kAudioFormatLinearPCM, kAudioFormatFlagsNativeFloatPacked |
        kAudioFormatFlagIsNonInterleaved, 4, 1, 4, 2, 32, 0};
    return YES;
}
void SGPlayerSetMixStage(SGPlayerMixStage stage) { mixer = stage; }
void SGAutoMixSetLocalActivity(SGTransitionFacts *plan, double (*progress)(void)) { active = plan; }
NSNotificationName const SGAutoMixPlayerOptionsDidChangeNotification = @"options";
UIViewController *SGTopController(void) { return nil; }
NSString *SGL(NSString *key, NSString *fallback) { return fallback; }
@implementation SGGlassNotice
+ (void)showIn:(UIWindow *)window title:(NSString *)title detail:(NSString *)detail symbol:(NSString *)symbol {}
@end
NSNotificationName const SGPlayerPlaybackLocationDidChangeNotification = @"local";
NSNotificationName const SGTransitionSettingsDidChangeNotification = @"settings";
BOOL SGFlag(NSString *key, BOOL fallback) { return [key isEqual:SGKeyAutoMix]; }
SGAutoMixStyle SGAutoMixCurrentStyle(void) { return SGAutoMixLocal; }
SPTPlayerTrack *SGPlayerUpNextIn(SPTPlayerState *s) { return s.future.firstObject; }
BOOL SGPlayerPlaybackIsLocal(void) { return local; }
BOOL SGTransitionSettingsRead(SGTransitionSettings *out) { *out = settings; return settingsKnown; }
SPTPlayerState *SGPlayerState(void) { return state; }
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> value) { observer = value; }
NSString *SGURIString(id value) {
    return [value isKindOfClass:NSString.class] ? value :
        [value isKindOfClass:NSURL.class] ? [value absoluteString] : nil;
}

static void require(BOOL ok, NSString *message) {
    if (!ok) { NSLog(@"FAIL: %@", message); exit(1); }
}
void SGSpotifyJSON(NSString *path, void (^done)(id, NSInteger)) {
    require([path isEqual:@"audio-attributes/v1/audio-analysis/0000000000000000000001?format=json"], @"only the track ID in the analysis request");
    done(@{@"track": @{@"duration": @200, @"tempo": @120},
           @"bars": @[@{@"start": @0}, @{@"start": @12}, @{@"start": @160}],
           @"sections": @[@{@"start": @0, @"loudness": @-12}, @{@"start": @11.8, @"loudness": @-5},
                           @{@"start": @161, @"loudness": @-14}]}, 200);
}
static SPTPlayerTrack *track(NSString *URI, NSString *UID, NSDictionary *metadata) {
    SPTPlayerTrack *t = [SPTPlayerTrack new];
    t.URI = URI; t.UID = UID; t.metadata = metadata;
    return t;
}
static void report(void) {
    state.timestamp = [NSDate dateWithTimeIntervalSinceReferenceDate:wall];
    state.positionAsOfTimestamp = state.position;
    [observer playerStateDidReport:state];
}
static void fixture(void) {
    state = [SPTPlayerState new];
    state.duration = 200;
    state.playbackSpeed = 1;
    state.restrictions = [Restrictions new];
    state.track = track(@"spotify:track:a", @"a1", @{@"duration": @"200000"});
    state.future = @[track(@"spotify:track:b", @"b1", @{@"duration": @"180000"})];
    state.contextURI = @"spotify:playlist:test";
    state.options = [SPTPlayerOptions new];
    settings = (SGTransitionSettings){NO, YES, 5000};
    local = settingsKnown = YES;
    report();
}
static OSStatus pullTrack(void *context, UInt32 count, AudioBufferList *data, UInt32 *sounding) {
    for (int c = 0; c < 2; ++c) for (UInt32 i = 0; i < count; ++i)
        ((float *)data->mBuffers[c].mData)[i] = skipped ? .5f : .25f;
    *sounding = count;
    return noErr;
}

static float renderSlices(int count) {
    float l[480], r[480];
    struct { AudioBufferList list; AudioBuffer more; } buffers = {{2, {{1, sizeof l, l}}}, {1, sizeof r, r}};
    for (int i = 0; i < count; ++i) require(mixer && !mixer(480, &buffers.list, NULL, pullTrack, NULL), @"render transition audio");
    return r[479];
}

static void checkPreview(BOOL paused) {
    fixture();
    settings = (SGTransitionSettings){NO, NO, 1000};
    state.isPlaying = YES;
    state.isPaused = paused;
    skipped = NO;
    if (!player) {
        player = [SPTEsperantoPlayer new];
        SGAutoMixStartDriver();
    }
    SGAutoMixPairSave(@"a>b", &(SGAutoMixPair){175, 20});
    state.restrictions.disallowSkippingNext = YES;
    require(!SGAutoMixPlayTransition(@"a>b", (SGAutoMixPair){150, 12}), @"cannot skip a restricted outgoing song");
    state.restrictions.disallowSkippingNext = NO;
    SGTransitionObserveActivityClock(state);
    require(SGAutoMixPlayTransition(@"a>b", (SGAutoMixPair){150, 12}) && seek == 148, @"preview seeks into outgoing song");
    if (paused) {
        require(running && !state.isPaused, @"resume starts the connected output");
        __block BOOL started = NO;
        dispatch_async(dispatch_get_main_queue(), ^{ started = YES; });
        NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:2];
        while (!started && deadline.timeIntervalSinceNow > 0) [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:deadline];
        require(started, @"output watcher delivered before the next report");
        wall += 1;
        state.position = 149;
        report();
    } else {
        state.position = 148;
        report();
        require(!mixer, @"a target stamped before the seek landed is not confirmation");
        wall += .05;
        state.position = 20;
        report();
        require(!mixer && SGAutoMixEnginePhase() == SGAutoMixIdle, @"stale outgoing report cannot arm preview");
        wall += .05;
        state.position = 148;
        report();
        require(SGAutoMixEnginePhase() == SGAutoMixScheduled, @"preview lands two seconds before the chosen exit");
        renderSlices(25);
        wall += .25;
        state.position = 148.25;
        report();
        renderSlices(75);
        wall += .75;
    }
    require(mixer && SGAutoMixEnginePhase() == SGAutoMixGathering, @"preview gathers at 149 seconds");
    renderSlices(100);
    require(SGAutoMixEnginePhase() == SGAutoMixReady && !skipped, @"full overlap is buffered at 150 seconds");
    state.position = 150;
    wall += 1;
    report();
    require(skipped, @"skip only after buffering the exit");
    state.track = state.future.firstObject;
    state.future = @[];
    state.position = 0;
    state.restrictions.disallowSkippingNext = YES;
    report();
    require(seek == 12 && !active, @"wait for the incoming seek");
    wall += .05;
    state.position = 12.05;
    report();
    require(SGAutoMixEnginePhase() == SGAutoMixMixing, @"advancing seek starts blend into a final track without visual observers");
    require(active && [active.toURI isEqual:@"spotify:track:b"], @"publish the arriving transition");
    require(fabsf(renderSlices(100) - .5f) < .0001f, @"incoming audio takes over");
    report();
    require(!active && !mixer, @"the local blend releases the player");
    SGAutoMixPair saved;
    require(SGAutoMixPairStored(@"a>b", &saved) && saved.exit == 175 && saved.entry == 20, @"resumed preview never replaces saved cues");
    SGAutoMixPairSave(@"a>b", NULL);
    puts(paused ? "PASS paused preview resumes 148 -> 149 and blends without saving" :
                  "PASS stale 20 s report rejected; preview lands at 148 s and blends at 150 s");
}

static void checkScheduledJump(double from, double to, int slices) {
    fixture();
    settings = (SGTransitionSettings){NO, NO, 1000};
    skipped = NO;
    SGAutoMixPairSave(@"a>b", &(SGAutoMixPair){175, 20});
    state.isPlaying = YES;
    state.position = from;
    wall += 1;
    report();
    require(SGAutoMixEnginePhase() == SGAutoMixScheduled, @"initial countdown is armed");
    renderSlices(10);
    wall += .1;
    state.position = to;
    report();
    renderSlices(slices - 1);
    require(SGAutoMixEnginePhase() == SGAutoMixScheduled, @"jump must not cause an early gather");
    report();
    renderSlices(1);
    require(SGAutoMixEnginePhase() == SGAutoMixGathering, @"fresh jump reanchors once, duplicate report preserves countdown");
    [player seekTo:40];
    require(!mixer && !skipped, @"external seek cancels the previous transition");
    SGAutoMixPairSave(@"a>b", NULL);
    printf("PASS scheduled jump %.0f -> %.0f gathers at 174 s\n", from, to);
}
int main(void) {
    @autoreleasepool {
        __block NSUInteger changes = 0;
        [NSNotificationCenter.defaultCenter addObserverForName:SGAutoMixTransitionDidChangeNotification
            object:nil queue:nil usingBlock:^(NSNotification *note) {
                require(NSThread.isMainThread, @"notification on main");
                changes++;
            }];
        SGAutoMixStartTransitionObserver();
        NSString *song = @"spotify:track:0000000000000000000001";
        SGAutoMixAskStructure(song, song);
        SGAutoMixSongMap *map = SGAutoMixMap(song);
        require([map structureForExit:YES seconds:5].cue == 160 && [map structureForExit:NO seconds:5].cue == 12,
                @"align the first and last loud sections to bars");
        require(![SGAutoMixSongMap read:@{@"track": NSNull.null}], @"invalid analysis leaves manual points available");
        fixture();
        NSString *key = SGAutoMixPairKey(state);
        require([key isEqual:@"a>b"], @"a transition is ordered");
        SGAutoMixPairSave(key, &(SGAutoMixPair){150.5, 12});
        SGAutoMixPlan plan;
        settings = (SGTransitionSettings){NO, NO, 5000};
        require(SGAutoMixPlanCurrent(state, NULL, &plan) && plan.pair.exit == 150.5 && plan.pair.entry == 12,
                @"saved cues play in another occurrence");
        SGAutoMixSetLocalPlan(state, 150.5, 12, 5);
        require(SGAutoMixCurrentTransition().outEnd == 155.5 && SGAutoMixCurrentTransition().inEnd == 17, @"local transition windows");
        require(SGAutoMixPlanCurrent(state, &(SGAutoMixPair){100, 0}, &plan) && plan.pair.exit == 100,
                @"preview overrides the saved transition");
        SGAutoMixPair original;
        require(!SGAutoMixPairStored(@"b>a", &original), @"reverse order stays automatic");
        require(SGAutoMixPairStored(key, &original) && original.exit == 150.5, @"preview does not persist");
        SGAutoMixPairSave(key, NULL);
        require(!SGAutoMixPairStored(key, &original), @"reset restores automatic");
        SGAutoMixSetLocalPlan(nil, 0, 0, 0);
        changes = 0;
        fixture();
        SGTransitionFacts *facts = SGAutoMixCurrentTransition();
        require(facts.kind == SGTransitionKindCrossfade && facts.timesKnown &&
                facts.outStart == 195 && facts.outEnd == 200 && facts.inStart == 0 && facts.inEnd == 5,
                @"5000 milliseconds crossfade -> literal seconds");
        NSUInteger before = changes;
        report();
        require(SGAutoMixCurrentTransition() == facts && changes == before,
                @"identical report preserves cached object without notification");
        state.track.metadata = @{@"duration": @"200000", @"position": @"198000", @"image_url": @"changed"};
        report();
        require(SGAutoMixCurrentTransition() == facts && changes == before,
                @"seek across window and unrelated metadata are not facts changes");
        ((SPTPlayerTrack *)state.future[0]).UID = @"b2";
        report();
        require([SGAutoMixCurrentTransition().toUID isEqual:@"b2"] && changes == before + 1,
                @"queue UID change notifies once");
        local = NO;
        report();
        require(SGAutoMixCurrentTransition() == nil && changes == before + 2,
                @"remote device must not advertise local blending");
        report();
        require(changes == before + 2, @"repeated absence does not notify");
        fixture();
        state.future = @[];
        report();
        require(!SGAutoMixCurrentTransition(), @"last song has no transition");
        fixture();
        state.contextURI = @"spotify:album:test";
        report();
        require(!SGAutoMixCurrentTransition(), @"ordered album gapless despite crossfade setting");
        fixture();
        settings = (SGTransitionSettings){NO, NO, 5000};
        report();
        require(!SGAutoMixCurrentTransition(), @"both styles off");
        fixture();
        settingsKnown = NO;
        report();
        require(!SGAutoMixCurrentTransition(), @"unloaded preferences are unknown");
        fixture();
        settings.automix = YES;
        report();
        require(SGAutoMixCurrentTransition().kind == SGTransitionKindCrossfade,
                @"no Automix metadata falls back to configured Crossfade");
        state.track.metadata = @{@"duration": @"188357",
            @"automix.fade_out_cuepoint.position": @"159403", @"automix.fade_out_cuepoint.tempo": @"140"};
        ((SPTPlayerTrack *)state.future[0]).metadata = @{@"duration": @"232500",
            @"automix.fade_in_cuepoint.position": @"0", @"automix.fade_in_cuepoint.tempo": @"142"};
        report();
        require(!SGAutoMixCurrentTransition(), @"Automix cue/tempo without mode must not invent Crossfade");
        state.track.metadata = @{@"duration": @"188357", @"automix.mode": @"default",
            @"automix.fade_out_cuepoint.position": @"159403", @"automix.fade_out_cuepoint.tempo": @"140"};
        ((SPTPlayerTrack *)state.future[0]).metadata = @{@"duration": @"232500", @"automix.mode": @"default",
            @"automix.fade_in_cuepoint.position": @"0", @"automix.fade_in_cuepoint.tempo": @"142"};
        report();
        facts = SGAutoMixCurrentTransition();
        require(facts.kind == SGTransitionKindSpotifyAutomix && !facts.timesKnown &&
                facts.outStart == 0 && facts.outEnd == 0 && facts.inStart == 0 && facts.inEnd == 0,
                @"real cue points alone do not expose fade windows (159.403 s is not the boundary)");
        ((SPTPlayerTrack *)state.future[0]).metadata = @{@"duration": @"232500", @"automix.mode": @"default",
            @"automix.fade_in_cuepoint.position": @"NaN", @"automix.fade_in_cuepoint.tempo": @"142"};
        report();
        require(!SGAutoMixCurrentTransition(), @"malformed pair metadata fails closed, not Crossfade");
        fixture();
        ((SPTPlayerTrack *)state.future[0]).URI = @"spotify:track:a";
        report();
        require([SGAutoMixCurrentTransition().fromUID isEqual:@"a1"] &&
                [SGAutoMixCurrentTransition().toUID isEqual:@"b1"],
                @"repeated URI with a different queue UID remains a pair");
        fixture();
        state.track.metadata = @{@"duration": @"3000"};
        ((SPTPlayerTrack *)state.future[0]).metadata = @{@"duration": @"2000"};
        report();
        facts = SGAutoMixCurrentTransition();
        require(facts.timesKnown && facts.outStart == 0 && facts.outEnd == 3 && facts.inEnd == 2,
                @"clamp each crossfade window to its own song");
        fixture();
        ((SPTPlayerTrack *)state.future[0]).metadata = @{};
        report();
        require(!SGAutoMixCurrentTransition().timesKnown, @"missing duration never invents times");
        state.track.metadata = @{@"duration": @"-1000"};
        report();
        require(!SGAutoMixCurrentTransition().timesKnown, @"inverted duration cannot form a window");
        fixture();
        state.options.repeatingTrack = YES;
        report();
        require(!SGAutoMixCurrentTransition(), @"repeating current does not blend to future");
        checkPreview(YES);
        checkPreview(NO);
        checkScheduledJump(20, 173, 100);
        checkScheduledJump(173, 172, 200);
        NSLog(@"PASS: AutoMix transition facts");
    }
    return 0;
}
