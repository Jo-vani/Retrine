#import <Foundation/Foundation.h>
#import "Shared/AutoMix/SGTransitionFactsInternal.h"
#import "Shared/Player/PlayerState.h"

@interface UIView : NSObject @end
@interface UIApplication : NSObject
+ (instancetype)sharedApplication;
@property (nonatomic, readonly) NSInteger applicationState;
@end
@implementation UIApplication
+ (instancetype)sharedApplication { return nil; }
@end
enum { UIApplicationStateActive };
static NSString *const UIApplicationDidBecomeActiveNotification = @"active";
static NSString *const UIApplicationWillResignActiveNotification = @"resign";
static NSString *const UIApplicationDidEnterBackgroundNotification = @"background";

static double now = 1000, delay;
double fixtureTime(void) { return now; }
static NSTimer *boundary;
@implementation NSTimer (FixtureTimer)
+ (NSTimer *)fixtureTimerWithTimeInterval:(NSTimeInterval)interval repeats:(BOOL)repeats block:(void (^)(NSTimer *))block {
    if (boundary.valid || repeats) { fprintf(stderr, "FAIL: overlapping or repeating timers\n"); exit(1); }
    delay = interval;
    boundary = [NSTimer timerWithTimeInterval:interval repeats:NO block:block];
    return boundary;
}
@end
#define SG_DRIVER 1
#define timerWithTimeInterval fixtureTimerWithTimeInterval
#import "Shared/AutoMix/SGTransitionActivity.m"
#undef timerWithTimeInterval

@interface SPTEsperantoPlayer : NSObject @end
@implementation SPTEsperantoPlayer
- (id)seekTo:(double)position relative:(long long)relative options:(id)options creatorTimestampPositionMs:(double)creator { return nil; }
- (id)skipToNextTrackWithOptions:(id)options track:(id)track loggingParams:(id)params { return nil; }
- (id)skipToPreviousTrackWithOptions:(id)options track:(id)track loggingParams:(id)params { return nil; }
@end

@interface SPTPlayerTrack ()
@property (nonatomic, strong) id URI;
@property (nonatomic, copy) NSString *UID;
@property (nonatomic, copy) NSDictionary *metadata;
@end
@implementation SPTPlayerTrack @end
@interface SPTPlayerState ()
@property (nonatomic, strong) SPTPlayerTrack *track;
@property (nonatomic, copy) NSArray *future;
@property (nonatomic, strong) NSDate *timestamp;
@property (nonatomic) double duration, positionAsOfTimestamp, playbackSpeed;
@property (nonatomic) BOOL isPaused, isPlaying, isBuffering;
@end
@implementation SPTPlayerState
- (id)contextURI { return @"spotify:playlist:test"; }
- (SPTPlayerOptions *)options { return nil; }
- (BOOL)isLoading { return NO; }
- (double)position { return self.positionAsOfTimestamp + (now - self.timestamp.timeIntervalSinceReferenceDate) * self.playbackSpeed; }
@end

static SPTPlayerState *state;
static BOOL local = YES, enabled = YES, beat;
static NSInteger blendMilliseconds = 5000;
static double duration = 200;
static NSMutableArray<id<SGPlayerStateObserver>> *observers;
static double localProgress(void) { return .25; }
NSNotificationName const SGPlayerPlaybackLocationDidChangeNotification = @"location";
NSNotificationName const SGTransitionSettingsDidChangeNotification = @"settings";
NSNotificationName const SGAutoMixPlayerOptionsDidChangeNotification = @"options";
BOOL SGFlag(NSString *key, BOOL fallback) { return [key isEqual:SGKeyAutoMixShowProgress] && enabled; }
BOOL SGPlayerPlaybackIsLocal(void) { return local; }
BOOL SGTransitionSettingsRead(SGTransitionSettings *out) {
    *out = (SGTransitionSettings){beat, blendMilliseconds > 0, blendMilliseconds};
    return YES;
}
SPTPlayerState *SGPlayerState(void) { return state; }
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) { [observers addObject:observer]; }
NSString *SGURIString(id uri) { return uri; }

#define REQUIRE(test) do { if (!(test)) { fprintf(stderr,"FAIL line %d: %s\n", __LINE__, #test); exit(1); } } while (0)
static void post(NSString *name) { [NSNotificationCenter.defaultCenter postNotificationName:name object:nil]; }
static void setBlend(NSInteger milliseconds) {
    blendMilliseconds = milliseconds;
    SGAutoMixRefreshTransition();
    post(SGTransitionSettingsDidChangeNotification);
}
static NSDictionary *diagnostics(void) {
    NSMutableDictionary *snapshot = [NSMutableDictionary dictionary];
    SGAutoMixAddActivityDiagnostics(snapshot);
    return snapshot;
}
static void sendReport(void) {
    for (id<SGPlayerStateObserver> observer in observers) [observer playerStateDidReport:state];
}
static SPTPlayerTrack *track(NSString *uid) {
    SPTPlayerTrack *item = [SPTPlayerTrack new];
    item.UID = uid;
    item.URI = [uid hasPrefix:@"a"] ? @"spotify:track:a" : @"spotify:track:b";
    item.metadata = beat ? @{@"automix.mode":@"default", @"automix.fade_out_cuepoint.position":@"159403",
        @"automix.fade_out_cuepoint.tempo":@"140", @"automix.fade_in_cuepoint.position":@"0",
        @"automix.fade_in_cuepoint.tempo":@"142"} : @{@"duration":@(duration * 1000)};
    return item;
}
static void prepareReport(NSString *uid, double position, double speed) {
    state = [SPTPlayerState new];
    state.track = track(uid);
    state.future = [uid isEqual:@"a1"] ? @[track(@"b1")] : @[];
    state.timestamp = [NSDate dateWithTimeIntervalSinceReferenceDate:now];
    state.positionAsOfTimestamp = position;
    state.duration = duration;
    state.isPlaying = YES;
    state.playbackSpeed = speed;
}
static void report(NSString *uid, double position, double speed) {
    prepareReport(uid, position, speed);
    sendReport();
}
static void idle(void) {
    REQUIRE(SGAutoMixCurrentActivity().phase == SGTransitionIdle && !boundary.valid);
}
static void crossfade(void) {
    now++;
    report(@"a1", 196, 1);
    REQUIRE(SGAutoMixCurrentActivity().phase == SGTransitionCrossfading);
}

int main(void) {
    @autoreleasepool {
        observers = [NSMutableArray array];
        SGAutoMixStartTransitionObserver();
        SGAutoMixStartActivity();
        __block NSUInteger changes = 0;
        [NSNotificationCenter.defaultCenter addObserverForName:SGAutoMixActivityDidChangeNotification object:nil queue:nil
            usingBlock:^(NSNotification *note) { REQUIRE(NSThread.isMainThread); ++changes; }];
        report(@"a1", 193, 2);
        REQUIRE(SGAutoMixCurrentActivity().phase == SGTransitionIdle && delay == 1);
        now++;
        [boundary fire];
        SGTransitionActivity *start = SGAutoMixCurrentActivity();
        REQUIRE(start.phase == SGTransitionCrossfading && start.hasProgress && start.progress == 0);
        now++;
        REQUIRE(SGAutoMixCurrentActivity().progress == 0.4 && start.progress == 0);
        report(@"b1", 0, 1);
        SGTransitionActivity *incoming = SGAutoMixCurrentActivity();
        REQUIRE(incoming.generation == start.generation && incoming.progress == 0.4 && delay == 3 && changes == 1);
        REQUIRE([incoming.fromUID isEqual:@"a1"] && [incoming.toUID isEqual:@"b1"]);
        now++;
        report(@"b1", 1, 2);
        REQUIRE(SGAutoMixCurrentActivity().progress == 0.6 && delay == 1);
        now++;
        [boundary fire];
        idle();
        REQUIRE(changes == 2);

        setBlend(0);
        report(@"a1", 194, 1);
        idle();
        setBlend(4000);
        REQUIRE(boundary.valid && delay == 2);
        NSDictionary *armed = @{@"enabled": @YES, @"inactive": @NO, @"canPlay": @YES, @"interrupted": @NO,
                                @"hasReport": @YES, @"hasUpcoming": @YES, @"hasIncoming": @NO, @"armed": @YES};
        REQUIRE([diagnostics() isEqual:armed]);
        now += 2;
        [boundary fire];
        REQUIRE(SGAutoMixCurrentActivity().phase == SGTransitionCrossfading);
        setBlend(0);
        idle();
        setBlend(5000);
        REQUIRE(SGAutoMixCurrentActivity().phase == SGTransitionCrossfading && delay == 4);

        observers = observers.reverseObjectEnumerator.allObjects.mutableCopy;
        report(@"a1", 194.5, 1);
        report(@"b1", 0, 1);
        REQUIRE(SGAutoMixCurrentActivity().phase == SGTransitionCrossfading && delay == 5);
        post(SGTransitionSettingsDidChangeNotification);
        idle();
        crossfade();
        report(@"b2", 0, 1);
        idle();

        SPTEsperantoPlayer *player = [SPTEsperantoPlayer new];
        crossfade();
        [player seekTo:197 relative:0 options:nil creatorTimestampPositionMs:0];
        idle();
        sendReport();
        idle();
        now++;
        report(@"a1", 197, 1);
        idle();
        for (int order = 0; order < 2; ++order) {
            [player seekTo:20 relative:0 options:nil creatorTimestampPositionMs:0];
            report(@"a1", 20, 1);
            idle();
            now++;
            prepareReport(@"a1", 20, 1);
            state.future = @[];
            sendReport();
            idle();
            REQUIRE(!SGAutoMixCurrentTransition() && [diagnostics()[@"interrupted"] boolValue]);
            now++;
            report(@"a1", 20, 1);
            REQUIRE(boundary.valid && delay == 175);
            observers = observers.reverseObjectEnumerator.allObjects.mutableCopy;
        }

        [player seekTo:20 relative:0 options:nil creatorTimestampPositionMs:0];
        duration = 24;
        now++;
        report(@"a1", 20, 1);
        idle();
        REQUIRE([diagnostics()[@"interrupted"] boolValue]);
        duration = 200;
        now++;
        report(@"a1", 20, 1);
        REQUIRE(boundary.valid && delay == 175);

        [player seekTo:20 relative:0 options:nil creatorTimestampPositionMs:0];
        setBlend(0);
        now++;
        report(@"a1", 20, 1);
        setBlend(5000);
        idle();
        REQUIRE([diagnostics()[@"interrupted"] boolValue]);

        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        id replacement = [center addObserverForName:SGAutoMixTransitionDidChangeNotification object:nil queue:nil
            usingBlock:^(NSNotification *note) { report(@"a1", 40, 1); }];
        duration = 201;
        now++;
        report(@"a1", 20, 1);
        [center removeObserver:replacement];
        idle();
        REQUIRE([diagnostics()[@"interrupted"] boolValue]);

        id supersede = [center addObserverForName:SGAutoMixTransitionDidChangeNotification object:nil queue:nil
            usingBlock:^(NSNotification *note) {
                [player seekTo:20 relative:0 options:nil creatorTimestampPositionMs:0];
            }];
        duration = 200;
        now++;
        prepareReport(@"a1", 20, 1);
        state.timestamp = [NSDate dateWithTimeIntervalSinceReferenceDate:now + 0.1];
        sendReport();
        [center removeObserver:supersede];
        idle();
        REQUIRE([diagnostics()[@"interrupted"] boolValue]);
        now++;
        report(@"a1", 20, 1);
        REQUIRE(boundary.valid && delay == 175);
        crossfade();
        [player skipToPreviousTrackWithOptions:nil track:nil loggingParams:nil];
        idle();
        now++;
        report(@"a1", 0, 1);
        REQUIRE(boundary.valid && delay == 195);
        now += 195;
        [boundary fire];
        REQUIRE(SGAutoMixCurrentActivity().phase == SGTransitionCrossfading);

        duration = 19;
        report(@"a1", 13.7, 1);
        REQUIRE(SGAutoMixCurrentTransition().outStart == 14 && boundary.valid);
        dispatch_group_t issued = dispatch_group_create();
        dispatch_group_async(issued, dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
            REQUIRE(!NSThread.isMainThread);
            [player seekTo:15 relative:0 options:nil creatorTimestampPositionMs:0];
        });
        dispatch_group_wait(issued, DISPATCH_TIME_FOREVER);
        now += 0.1;
        report(@"a1", 13.8, 1);
        idle();
        __block BOOL delivered = NO;
        dispatch_async(dispatch_get_main_queue(), ^{ delivered = YES; });
        while (!delivered) CFRunLoopRunInMode(kCFRunLoopDefaultMode, 1, true);
        now += 0.1;
        report(@"a1", 15, 1);
        idle();
        setBlend(0);
        sendReport();
        REQUIRE([diagnostics()[@"interrupted"] boolValue]);
        setBlend(5000);
        idle();
        REQUIRE([diagnostics()[@"interrupted"] boolValue]);
        post(UIApplicationWillResignActiveNotification);
        post(UIApplicationDidBecomeActiveNotification);
        idle();
        enabled = NO;
        post(SGAutoMixPlayerOptionsDidChangeNotification);
        enabled = YES;
        post(SGAutoMixPlayerOptionsDidChangeNotification);
        idle();
        [player seekTo:12 relative:0 options:nil creatorTimestampPositionMs:0];
        now += 0.1;
        report(@"a1", 13.9, 1);
        idle();
        now += 0.1;
        report(@"a1", 12, 1);
        REQUIRE(boundary.valid && delay == 2);
        now += 2;
        [boundary fire];
        REQUIRE(SGAutoMixCurrentActivity().phase == SGTransitionCrossfading);

        now++;
        report(@"a1", 13.7, 1);
        [player seekTo:15 relative:0 options:nil creatorTimestampPositionMs:0];
        now += 0.1;
        report(@"a1", 15, 1);
        idle();
        [player seekTo:-3 relative:2 options:nil creatorTimestampPositionMs:0];
        now += 0.1;
        report(@"a1", 12, 1);
        REQUIRE(boundary.valid && delay == 2 && SGAutoMixCurrentActivity().phase == SGTransitionIdle);
        now += 2;
        [boundary fire];
        REQUIRE(SGAutoMixCurrentActivity().phase == SGTransitionCrossfading);
        duration = 200;
        [player skipToNextTrackWithOptions:nil track:nil loggingParams:nil];
        idle();
        report(@"b1", 0, 1);
        idle();
        crossfade();
        state.isPaused = YES;
        sendReport();
        idle();
        crossfade();
        state.isPlaying = NO;
        sendReport();
        idle();
        crossfade();
        state.isBuffering = YES;
        sendReport();
        idle();
        crossfade();
        report(@"a1", 197, 0);
        idle();
        crossfade();
        local = NO;
        post(SGPlayerPlaybackLocationDidChangeNotification);
        idle();
        local = YES;
        post(SGPlayerPlaybackLocationDidChangeNotification);
        idle();
        post(SGTransitionSettingsDidChangeNotification);
        idle();
        REQUIRE(![diagnostics()[@"hasReport"] boolValue]);
        crossfade();
        post(UIApplicationWillResignActiveNotification);
        idle();
        post(UIApplicationDidEnterBackgroundNotification);
        sendReport();
        idle();
        post(UIApplicationDidBecomeActiveNotification);
        REQUIRE(SGAutoMixCurrentActivity().phase == SGTransitionCrossfading);
        enabled = NO;
        post(SGAutoMixPlayerOptionsDidChangeNotification);
        idle();
        enabled = YES;
        post(SGAutoMixPlayerOptionsDidChangeNotification);
        REQUIRE(SGAutoMixCurrentActivity().phase == SGTransitionCrossfading);
        report(@"a1", 190, 1);
        post(UIApplicationWillResignActiveNotification);
        enabled = NO;
        post(SGAutoMixPlayerOptionsDidChangeNotification);
        enabled = YES;
        post(SGAutoMixPlayerOptionsDidChangeNotification);
        idle();
        now++;
        post(UIApplicationDidBecomeActiveNotification);
        REQUIRE(boundary.valid && delay == 4);
        state.isPaused = YES;
        post(UIApplicationWillResignActiveNotification);
        post(UIApplicationDidBecomeActiveNotification);
        idle();

        beat = YES;
        report(@"a1", 155, 1);
        SGTransitionFacts *plan = SGAutoMixCurrentTransition();
        REQUIRE(plan.kind == SGTransitionKindSpotifyAutomix && !plan.timesKnown && !plan.outStart && !plan.inEnd);
        idle();
        now++;
        report(@"b1", 2, 1);
        SGTransitionActivity *mix = SGAutoMixCurrentActivity();
        REQUIRE(mix.phase == SGTransitionMixing && !mix.hasProgress && delay >= 5 && delay <= 6);
        now += 3;
        report(@"b1", 5, 1);
        REQUIRE(delay <= 3 && delay > 0);
        now += delay;
        [boundary fire];
        idle();
        report(@"a1", 199.5, 1);
        report(@"b1", 0, 1);
        idle();
        report(@"a1", 155, 1);
        [player skipToNextTrackWithOptions:nil track:nil loggingParams:nil];
        report(@"b1", 0, 1);
        idle();
        report(@"a1", 155, 1);
        report(@"b1", 199, 1);
        REQUIRE(SGAutoMixCurrentActivity().phase == SGTransitionMixing && delay == 1);
        [player skipToPreviousTrackWithOptions:nil track:nil loggingParams:nil];
        idle();
        beat = NO;
        report(@"a1", 190, 1);
        SGTransitionFacts *localPlan = SGAutoMixCurrentTransition();
        REQUIRE(localPlan.timesKnown);
        enabled = NO;
        post(SGAutoMixPlayerOptionsDidChangeNotification);
        report(@"b1", 1, 1);
        NSUInteger beforeLocal = changes;
        SGAutoMixSetLocalActivity(localPlan, localProgress);
        idle();
        REQUIRE(changes == beforeLocal);
        enabled = YES;
        post(SGAutoMixPlayerOptionsDidChangeNotification);
        REQUIRE(SGAutoMixCurrentActivity().phase == SGTransitionCrossfading);
        enabled = NO;
        post(SGAutoMixPlayerOptionsDidChangeNotification);
        idle();
        enabled = YES;
        post(SGAutoMixPlayerOptionsDidChangeNotification);
        REQUIRE(SGAutoMixCurrentActivity().phase == SGTransitionCrossfading);
        post(UIApplicationWillResignActiveNotification);
        idle();
        post(UIApplicationDidEnterBackgroundNotification);
        SGAutoMixSetLocalActivity(localPlan, localProgress);
        idle();
        post(UIApplicationDidBecomeActiveNotification);
        REQUIRE(SGAutoMixCurrentActivity().phase == SGTransitionCrossfading);
        REQUIRE(SGAutoMixCurrentActivity().progress == .25);
        SGAutoMixSetLocalActivity(nil, NULL);
        idle();
        puts("PASS: progress-only crossfade, settings recovery, diagnostics, clocks, handoff, bounded mix and interruptions");
    }
    return 0;
}
