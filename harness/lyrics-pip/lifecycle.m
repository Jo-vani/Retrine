// Compile the real engine, replacing only its system PiP transport. No real PiP/audio session starts.
#import "tests.h"
#import <CoreMedia/CoreMedia.h>
#import <objc/runtime.h>
#import "../dispatch-clock.h"
#import "Shared/LyricsPiP/LyricsPiPText.h"
#import <AVKit/AVKit.h>

static NSUInteger impacts;
@interface PiPImpact : NSObject
@end
@implementation PiPImpact
- (instancetype)initWithStyle:(UIImpactFeedbackStyle)style { return [super init]; }
- (void)impactOccurred { impacts++; }
@end

@interface PiPApplication : NSObject
@property (nonatomic) UIApplicationState applicationState;
@property (nonatomic) NSTimeInterval backgroundTimeRemaining, systemUptime;
@property (nonatomic, copy) dispatch_block_t expiration;
@property (nonatomic) BOOL unavailable;
@property (nonatomic) NSUInteger ended;
@end
@implementation PiPApplication
+ (instancetype)sharedApplication {
    static PiPApplication *app;
    if (!app) app = [PiPApplication new];
    return app;
}
+ (instancetype)processInfo { return self.sharedApplication; }
- (UIBackgroundTaskIdentifier)beginBackgroundTaskWithName:(NSString *)name expirationHandler:(dispatch_block_t)block {
    if (_unavailable) return UIBackgroundTaskInvalid;
    self.expiration = block;
    return 42;
}
- (void)endBackgroundTask:(UIBackgroundTaskIdentifier)task {
    SGTestAssert(task == 42 && _expiration, @"only an outstanding application task ends");
    self.expiration = nil;
    _ended++;
}
@end
static NSUInteger selections;
static NSInteger countedLead(NSArray *lines, NSInteger ms) { selections++; return SGKaraokeLeadLine(lines, ms); }
#define SGKaraokeLeadLine countedLead
#import "Shared/LyricsPiP/LyricsPiPText.m"
#undef SGKaraokeLeadLine
static NSUInteger timebaseTimeSets, timebaseRateSets;
static BOOL controlledPiPClock;
static CMTime controlledPiPTime;
static CMTime countedTimebaseGetTime(CMTimebaseRef tb) {
    return controlledPiPClock ? controlledPiPTime : CMTimebaseGetTime(tb);
}
static OSStatus countedTimebaseSetTime(CMTimebaseRef tb, CMTime time) {
    timebaseTimeSets++;
    if (controlledPiPClock) controlledPiPTime = time;
    return CMTimebaseSetTime(tb, time);
}
static OSStatus countedTimebaseSetRate(CMTimebaseRef tb, Float64 rate) {
    timebaseRateSets++;
    return CMTimebaseSetRate(tb, rate);
}
#define CMTimebaseGetTime countedTimebaseGetTime
#define CMTimebaseSetTime countedTimebaseSetTime
#define CMTimebaseSetRate countedTimebaseSetRate
#define dispatch_time HarnessTime
#define dispatch_after HarnessAfter
#define UIApplication PiPApplication
#define NSProcessInfo PiPApplication
#define UIImpactFeedbackGenerator PiPImpact
#import "../../tweak/Sources/Shared/LyricsPiP/LyricsPiP.m"
#undef UIImpactFeedbackGenerator
#undef NSProcessInfo
#undef UIApplication
#undef dispatch_after
#undef dispatch_time
#undef CMTimebaseSetRate
#undef CMTimebaseSetTime
#undef CMTimebaseGetTime

static NSTimer *boundaryTimer;
static double wallSeconds, nextFire, repeatSeconds;
static NSUInteger boundaryFires, boundaryArms;
static IMP makeTimer;
static NSTimer *drivenTimer(id cls, SEL cmd, double interval, BOOL repeats, void (^block)(NSTimer *)) {
    NSTimer *timer = ((id (*)(id,SEL,double,BOOL,id))makeTimer)(cls,cmd,interval,repeats,block);
    timer.fireDate = NSDate.distantFuture;
    boundaryTimer = timer;
    boundaryArms++;
    nextFire = wallSeconds + interval;
    repeatSeconds = repeats ? interval : 0;
    return timer;
}
static void advanceBoundary(double seconds) {
    wallSeconds += seconds;
    while (boundaryTimer.valid && nextFire <= wallSeconds) {
        boundaryFires++;
        nextFire = repeatSeconds ? nextFire + repeatSeconds : INFINITY;
        [boundaryTimer fire];
    }
}

static BOOL paused = YES, loading;
static double testSpeed = 1;
static BOOL loadFailed;
static NSString *retriedTrack;
BOOL SGLyricsLoadFailed(NSString *track) { return loadFailed && ![track isEqual:@"video-song"]; }
void SGLyricsRetry(NSString *track) { retriedTrack = track; }
static NSInteger requestedSeek;
static NSArray<SGKaraokeLine *> *testLines;
@interface CountedSourceWord : SGKaraokeWord
@property NSUInteger textReads;
@end
@implementation CountedSourceWord
- (NSString *)text { self.textReads++; return super.text; }
@end
static NSUInteger translationReads, pronunciationReads;
static NSMutableArray<void (^)(void)> *heldTranslationLoads;
static BOOL rulePresent, ruleTranslation, rulePronunciation;
@implementation SPTPlayerTrack
- (id)URI { return SGTestTrackURI(); }
@end
@implementation SPTPlayerState
- (SPTPlayerTrack *)track { return [SPTPlayerTrack new]; }
- (BOOL)isPlaying { return !paused && !loading; }
- (BOOL)isPaused { return paused; }
- (BOOL)isLoading { return loading; }
- (double)duration { return 180; }
- (double)playbackSpeed { return testSpeed; }
@end
@interface TestPlayer : NSObject
@property (nonatomic) NSUInteger pauses, resumes;
@end
@implementation TestPlayer
- (SPTPlayerState *)state { return [SPTPlayerState new]; }
- (id)pause:(id)options { _pauses++; paused = YES; return nil; }
- (id)resume:(id)options { _resumes++; paused = NO; return nil; }
@end
static TestPlayer *player;
static NSInteger position = 1500;
static NSString *credit = @"Spicy Lyrics · Maker · Uploader https://example.org/credit";
NSString *SGURIString(id uri) { return [uri isKindOfClass:NSURL.class] ? [uri absoluteString] : uri; }
SPTPlayerState *SGPlayerState(void) { return [SPTPlayerState new]; }
void SGAddPlayerStateObserver(id observer) {}
NSString *SGKaraokePlayingTrack(void) {
    return [SGTestTrackURI() hasPrefix:@"spotify:track:"] ? [SGTestTrackURI() substringFromIndex:14] : SGTestTrackURI();
}
id SGKaraokePlayer(void) { return player; }
static NSUInteger clockReads;
NSInteger SGKaraokePositionMs(void) { clockReads++; return position; }
static NSInteger delay;
NSInteger SGKaraokeDelayMs(void) { return delay; }
static BOOL playerOpen;
BOOL SGPlayerIsOpen(void) { return playerOpen; }
NSString *const SGPlayerTransitionEndedNotification = @"test.player.transition";
NSNotificationName const SGLyricsWordTimingDidChangeNotification = @"test.word.timing";
void SGKaraokeSeek(NSInteger ms) { requestedSeek = ms; loading = YES; }
NSArray *SGKaraokeLinesForTrack(NSString *track) { return testLines; }
static NSString *pairedSong, *translatedSong, *pronouncedSong;
NSString *SGKaraokeLinesTrack(NSString *track) { return pairedSong ?: track; }
static NSUInteger lyricsRequests;
static NSString *lastRequestedTrack;
void SGKaraokeRequestLyrics(NSString *track) { lyricsRequests++; lastRequestedTrack = track; }
static NSString *translationLanguage = @"en";
NSString *SGLyricsGeminiLanguage(void) { return translationLanguage; }
void SGLyricsSyncSavedTranslation(NSString *track, NSString *language, NSArray<SGKaraokeLine *> *lines) {
    translationReads++;
    translatedSong = track;
    for (SGKaraokeLine *line in lines) if (!line.translation.length) line.translation = @"Saved translation";
}
void SGLyricsLoadTranslation(NSString *track, NSString *language, NSArray<SGKaraokeLine *> *lines,
                             BOOL (^current)(void), void (^done)(void)) {
    void (^load)(void) = ^{
        if (!current()) return;
        SGLyricsSyncSavedTranslation(track, language, lines);
        done();
    };
    if (heldTranslationLoads) [heldTranslationLoads addObject:[load copy]];
    else dispatch_async(dispatch_get_main_queue(), load);
}
NSDictionary *SGLyricsAIValues(NSString *kind, NSString *track, NSString *notation) {
    pronunciationReads++;
    pronouncedSong = track;
    return @{@"Original": @"Saved pronunciation"};
}
NSString *SGLyricsSongLanguage(NSString *track, NSArray *lines) { return @"ko"; }
BOOL SGLyricsLanguageRule(NSString *language, BOOL *translation, BOOL *pronunciation) {
    if (!rulePresent) return NO;
    *translation = ruleTranslation; *pronunciation = rulePronunciation; return YES;
}
NSNotificationName const SGLyricsTranslationSavedNotification = @"test.translation.saved";
NSNotificationName const SGLyricsTranslationsDidChangeNotification = @"test.translation.changed";
NSNotificationName const SGLyricsAIResultDidChangeNotification = @"test.ai.saved";
NSNotificationName const SGLyricsLanguageDidChangeNotification = @"test.language";
static NSString *supplierCredit = @"Song supplier";
NSString *SGLyricsCreditFor(NSString *track) { return [SGKaraokeLinesTrack(track) isEqual:@"video-song"] ? supplierCredit : credit; }
@implementation SGLyricsLink
@end
static __weak UIView *creditSource;
static NSString *openedCredit;
NSArray *SGLyricsCreditLinks(NSString *text) {
    if (!text.length) return @[];
    SGLyricsLink *link = SGLyricsLink.new;
    link.title = text;
    return @[link];
}
void SGLyricsOpenCreditLinks(NSArray *links, UIView *from) { creditSource = from; openedCredit = [links.firstObject title]; }
NSNotificationName const SGKaraokeLinesKeptNotification = @"test.lines";
NSNotificationName const SGKaraokeLookupReadyNotification = @"test.lookupReady";
NSNotificationName const SGLyricsOffsetsDidChangeNotification = @"test.offset";
NSNotificationName const SGLyricsDidReloadNotification = @"test.reload";
NSNotificationName const SGNowPlayingInfoDidChangeNotification = @"test.artwork";
NSString *SGL(NSString *key, NSString *english) { return english; }
BOOL SGFlag(NSString *key, BOOL fallback) {
    id value = [NSUserDefaults.standardUserDefaults objectForKey:key]; return value ? [value boolValue] : fallback;
}
void SGPresentDark(UIViewController *controller) {}
// SGPageStyle's accent preferences are not part of the PiP transport fixture.
NSInteger SGInt(NSString *key, NSInteger fallback) { return fallback; }
BOOL SGRedesignedUI(void) { return NO; }

static NSUInteger alerts;
static UIAlertAction *lyricsRetry;
static UIAlertController *retryAlert;
@interface TestPresenter : UIViewController
@property (nonatomic, strong) UIAlertController *lastAlert;
@property (nonatomic, strong) UIViewController *modal;
@property (nonatomic, weak) UIView *surface;
@end
@implementation TestPresenter
- (UIView *)viewIfLoaded { return self.surface ?: super.viewIfLoaded; }
- (UIViewController *)presentedViewController { return self.modal; }
- (void)presentViewController:(UIViewController *)controller animated:(BOOL)animated completion:(void (^)(void))completion {
    if ([controller isKindOfClass:UIAlertController.class]) {
        UIAlertController *alert = (id)controller;
        self.lastAlert = alert;
        if ([alert.title isEqual:SGLyricsCreditFor(SGKaraokePlayingTrack())] ||
            [alert.message hasPrefix:@"Picture in Picture could not start."]) return;
        if ([alert.title isEqual:@"Couldn't load lyrics · Retry"]) {
            retryAlert = alert;
            lyricsRetry = alert.actions.firstObject;
            return;
        }
        SGTestAssert([alert.message isEqual:@"Enable lyrics in Mod Settings → Picture in Picture, then restart Spotify."],
            [NSString stringWithFormat:@"disabled tap gives exact activation and restart guidance (got %@: %@)", alert.title, alert.message]);
        alerts++;
    }
    if (completion) completion();
}
@end
static TestPresenter *presenter;
UIViewController *SGTopController(void) { return presenter; }
// The engine needs only window identity and a presenter; creating a real UIWindow would require
// NSApplication/UIApplicationMain and turn this host-only lifecycle check into an application run.
@interface TestWindow : NSObject
@property (nonatomic, weak) UIView *hit;
@property (nonatomic, weak) UIView *secondHit;
@end
@implementation TestWindow
- (UIViewController *)rootViewController { return presenter; }
- (BOOL)isKeyWindow { return YES; }
- (BOOL)isHidden { return NO; }
- (CGRect)bounds { return CGRectMake(0, 0, 390, 844); }
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event { return point.x > 100 && _secondHit ? _secondHit : _hit; }
@end
static TestWindow *window;
@interface TestOverlay : NSObject <SGLyricsPiPOverlay>
@property (nonatomic, strong) TestPresenter *rootViewController;
@end
@implementation TestOverlay
- (UIWindow *)lyricsPiPWindow { return (id)window; }
@end
@interface TestSource : UIView
@property (nonatomic, strong) TestOverlay *overlay;
@end
@implementation TestSource
- (UIWindow *)window { return self.overlay ? (id)self.overlay : (id)window; }
- (CGRect)convertRect:(CGRect)rect toView:(UIView *)view { return view == (id)window ? rect : [super convertRect:rect toView:view]; }
- (CGPoint)convertPoint:(CGPoint)point toView:(UIView *)view { return view == (id)window ? point : [super convertPoint:point toView:view]; }
@end
@interface SPTNowPlayingView : TestSource
@property (nonatomic) BOOL covered;
@end
@implementation SPTNowPlayingView
- (BOOL)isHidden { return self.covered; }
@end

@interface TestHit : UIView
@property (nonatomic, weak) UIView *parent;
@end
@implementation TestHit
- (UIView *)superview { return _parent; }
@end
@interface EmbeddedQueue : TestHit <SGLyricsPiPPinchExcluded>
@end
@implementation EmbeddedQueue
@end

@interface TestPinch : UIPinchGestureRecognizer
@property (nonatomic) UIGestureRecognizerState phase;
@property (nonatomic) CGFloat distance;
@property (nonatomic, weak) UIView *source;
@end
@implementation TestPinch
- (UIGestureRecognizerState)state { return _phase; }
- (NSUInteger)numberOfTouches { return 2; }
- (UIView *)view { return _source; }
- (CGPoint)locationOfTouch:(NSUInteger)i inView:(UIView *)view { return CGPointMake(50 + i * _distance, 150); }
@end
UIView *SGTestSourceView(void) { return [TestSource new]; }
NSUInteger SGTestDisabledAlerts(void) { return alerts; }

@interface TestPiP : NSObject
@property (nonatomic, getter=isPictureInPicturePossible) BOOL pictureInPicturePossible;
@property (nonatomic, strong) id contentSource;
@property (nonatomic) NSUInteger starts, stops, invalidations;
@end
@implementation TestPiP
- (void)startPictureInPicture { _starts++; }
- (void)stopPictureInPicture { _stops++; }
- (void)invalidatePlaybackState { _invalidations++; }
@end

@interface TestLayer : AVSampleBufferDisplayLayer
@property (nonatomic) NSUInteger frames, flushes;
@property (nonatomic) CGSize raster;
@property (nonatomic, copy) NSData *pixels;
@property (nonatomic) BOOL blocked;
@property (nonatomic, copy) dispatch_block_t ready;
@property (nonatomic, strong) NSMutableArray *samples;
@end
@implementation TestLayer
- (BOOL)isReadyForMoreMediaData { return !_blocked; }
- (void)requestMediaDataWhenReadyOnQueue:(dispatch_queue_t)queue usingBlock:(dispatch_block_t)block { self.ready = block; }
- (void)stopRequestingMediaData { self.ready = nil; }
- (AVQueuedSampleBufferRenderingStatus)status { return AVQueuedSampleBufferRenderingStatusRendering; }
- (void)enqueueSampleBuffer:(CMSampleBufferRef)sample {
    [_samples addObject:(__bridge id)sample];
    SGTestAssert(CMSampleBufferGetImageBuffer(sample) != NULL, @"real engine enqueues a rendered pixel buffer");
    CVPixelBufferRef pixel = CMSampleBufferGetImageBuffer(sample);
    _raster = CGSizeMake(CVPixelBufferGetWidth(pixel), CVPixelBufferGetHeight(pixel));
    CVPixelBufferLockBaseAddress(pixel, kCVPixelBufferLock_ReadOnly);
    _pixels = [NSData dataWithBytes:CVPixelBufferGetBaseAddress(pixel) length:CVPixelBufferGetBytesPerRow(pixel) * CVPixelBufferGetHeight(pixel)];
    CVPixelBufferUnlockBaseAddress(pixel, kCVPixelBufferLock_ReadOnly);
    _frames++;
}
- (void)flush { [_samples removeAllObjects]; _flushes++; }
- (void)flushAndRemoveImage { [self flush]; }
@end

@interface TestEngine : SGLyricsPiPEngine
@property (nonatomic, strong) TestLayer *testLayer;
@property (nonatomic, weak) UIWindow *layerWindow;
@property (nonatomic, readonly) CMTimebaseRef clock;
@end
@implementation TestEngine
- (CMTimebaseRef)clock { return _timebase; }
- (void)occupyPool:(CVPixelBufferRef *)pixels {
    for (int i = 0; i < 3; i++) {
        CVReturn result = CVPixelBufferPoolCreatePixelBuffer(NULL, _pool, &pixels[i]);
        SGTestAssert(result == kCVReturnSuccess, @"hold display buffers");
    }
}
- (AVSampleBufferDisplayLayer *)displayLayer { return self.testLayer; }
- (BOOL)prepareIn:(UIWindow *)source {
    self.layerWindow = source;
    self.testLayer = [TestLayer new];
    if (!_timebase) CMTimebaseCreateWithSourceClock(kCFAllocatorDefault, CMClockGetHostTimeClock(), &_timebase);
    [self preparePool:SGLyricsPiPReadStyle().raster];
    TestPiP *pip = [TestPiP new];
    pip.pictureInPicturePossible = YES;
    [pip addObserver:self forKeyPath:@"pictureInPicturePossible" options:0 context:kPossibleContext];
    self.pip = (id)pip;
    return _pool && _timebase;
}
@end

void SGTestPiPState(BOOL enabled, BOOL active, BOOL starting) {
    [sg_engine finish];
    sg_engine = [TestEngine new];
    [sg_engine prepareIn:(id)window];
    sg_enabled = enabled;
    sg_engine.active = active;
    sg_engine.starting = starting;
}

static void prepareLifecycle(void) {
    player = [TestPlayer new];
    presenter = [TestPresenter new];
    window = [TestWindow new];
    // Report supported without constructing or starting a real system PiP controller.
    Method supported = class_getClassMethod(AVPictureInPictureController.class, @selector(isPictureInPictureSupported));
    method_setImplementation(supported, imp_implementationWithBlock(^BOOL(id object) { return YES; }));
}

static void checkOverlay(void) {
    TestSource *source = [TestSource new];
    source.overlay = [TestOverlay new];
    source.overlay.rootViewController = [TestPresenter new];
    SGTestPiPState(NO, NO, NO);
    presenter.lastAlert = nil;
    SGLyricsPiPToggle(source);
    SGTestAssert(presenter.lastAlert && !source.overlay.rootViewController.lastAlert, @"disabled notice reaches Spotify, not the closing overlay");
    SGTestPiPState(YES, NO, NO);
    TestEngine *engine = (id)sg_engine;
    SGLyricsPiPToggle(source);
    AVPictureInPictureController *controller = engine.pip;
    [engine pictureInPictureControllerDidStartPictureInPicture:controller];
    source.overlay = nil;
    SGTestAssert(engine.active && engine.layerWindow == (id)window, @"PiP layer remains in the player window after landscape closes");
    __block BOOL restored = NO;
    [engine pictureInPictureController:controller restoreUserInterfaceForPictureInPictureStopWithCompletionHandler:^(BOOL ok) { restored = ok; }];
    [engine pictureInPictureControllerDidStopPictureInPicture:controller];
    SGTestAssert(restored && [presenter.lastAlert.title isEqual:credit], @"restore offers credits in Spotify after landscape exits");
    UIAlertAction *action = presenter.lastAlert.actions.firstObject;
    void (^open)(UIAlertAction *) = [action valueForKey:@"handler"];
    if (open) open(action);
    SGTestAssert(creditSource == (id)window, @"credit links use the surviving player window");

    source.overlay = [TestOverlay new];
    SGLyricsPiPToggle(source);
    source.overlay = nil;
    [engine pictureInPictureController:engine.pip failedToStartPictureInPictureWithError:[NSError errorWithDomain:@"test" code:1 userInfo:nil]];
    SGTestAssert([presenter.lastAlert.message hasPrefix:@"Picture in Picture could not start."], @"late start failure still appears after exit");
}

static void checkReadiness(void) {
    SGTestAssert(pinchThreshold(200, 144) && !pinchThreshold(200, 144.1) && !pinchThreshold(150, 95) &&
        !pinchThreshold(300, 220) && !pinchThreshold(0, 0) && !pinchThreshold(200, -1), @"pinch needs both inclusive thresholds");
    SPTNowPlayingView *source = [[SPTNowPlayingView alloc] initWithFrame:window.bounds];
    window.hit = source;
    presenter.surface = source;
    testLines = @[];
    paused = NO;
    playerOpen = YES;
    SGTestPiPState(NO, NO, NO);
    playerTransitionEnded();
    SGTestAssert(!source.gestureRecognizers.count && !sg_engine.ready, @"disabled player installs nothing");
    sg_enabled = YES;
    playerTransitionEnded();
    TestEngine *engine = (id)sg_engine;
    TestPiP *pip = (id)engine.pip;
    SGTestAssert(SGTestPump(^BOOL { return engine.shown != nil; }) && engine.ready && !engine.timer && !pip.starts,
        @"visible player primes a frame without starting or polling");
    UIPinchGestureRecognizer *gesture = source.gestureRecognizers.firstObject;
    SGTestAssert(gesture && !gesture.cancelsTouchesInView && !gesture.delaysTouchesBegan && !gesture.delaysTouchesEnded &&
        [gesture.delegate gestureRecognizer:gesture shouldRecognizeSimultaneouslyWithGestureRecognizer:[UITapGestureRecognizer new]],
        @"pinch leaves other controls and gestures intact");
    TestPinch *pinch = [TestPinch new];
    pinch.source = source;
    pinch.phase = UIGestureRecognizerStateBegan;
    pinch.distance = 144;
    pinch.scale = .72;
    presenter.modal = [UIViewController new];
    [engine handlePinch:pinch];
    presenter.modal = nil;
    UIView *overlay = [UIView new];
    window.hit = overlay;
    [engine handlePinch:pinch];
    window.hit = source;
    NSUInteger notices = alerts;
    sg_enabled = NO;
    [engine handlePinch:pinch];
    sg_enabled = YES;
    source.covered = YES;
    [engine handlePinch:pinch];
    source.covered = NO;
    SGTestAssert(!pip.starts && notices == alerts, @"modal, overlay, disabled and invisible player cannot trigger");
    EmbeddedQueue *queue = [EmbeddedQueue new];
    queue.parent = source;
    TestHit *row = [TestHit new];
    row.parent = queue;
    window.secondHit = row;
    [engine handlePinch:pinch];
    SGTestAssert(!pip.starts && !impacts, @"one finger on an embedded queue row suppresses both haptic and start");
    row.parent = source;
    [engine handlePinch:pinch];
    SGTestAssert(pip.starts == 1 && impacts == 1 && engine.starting && !engine.ready,
        @"ordinary player descendants permit synchronous start and one haptic");
    pinch.phase = UIGestureRecognizerStateChanged;
    [engine handlePinch:pinch];
    SGTestAssert(!pip.stops && engine.starting, @"continued pinch cannot cancel a pending start");
    SGLyricsPiPToggle(source);
    SGTestAssert(SGTestPump(^BOOL { return engine.ready && engine.shown; }) && !engine.timer && engine.pip != (id)pip,
        @"cancelling alone prepares a new hidden frame without polling");
    TestPiP *next = (id)engine.pip;
    SGLyricsPiPToggle(source);
    SGTestAssert(next.starts == 1 && engine.starting, @"first tap after cancellation starts synchronously");
    SGLyricsPiPToggle(source);
    window.secondHit = nil;
    TestSource *lyrics = [[TestSource alloc] initWithFrame:window.bounds];
    window.hit = lyrics;
    presenter.surface = lyrics;
    SGLyricsPiPLyricsPageMoved(lyrics);
    SGTestAssert(SGTestPump(^BOOL { return lyrics.gestureRecognizers.count && engine.ready && engine.shown; }),
        @"full screen lyrics receives the pinch");
    pinch.source = lyrics;
    pinch.phase = UIGestureRecognizerStateBegan;
    [engine handlePinch:pinch];
    SGTestAssert(impacts == 2 && engine.starting && [(TestPiP *)engine.pip starts] == 1,
        @"ordinary lyrics pinch still gives feedback and starts synchronously");
    SGLyricsPiPToggle(lyrics);
    [engine resign:nil];
    SGTestAssert(!engine.ready && !engine.pip && !engine.timer, @"leaving foreground dismantles unused readiness");
    presenter.surface = source;
    engine.lyricsPage = nil;
    [engine foreground:nil];
    SGTestAssert(SGTestPump(^BOOL { return engine.ready && engine.shown; }), @"returning to the player restores readiness");
    playerOpen = NO;
    playerTransitionEnded();
    SGTestAssert(!engine.ready && !source.gestureRecognizers.count && !engine.pip, @"closing player removes readiness and gesture");
    presenter.surface = nil;
}

static void checkSuspension(void) {
    PiPApplication *app = PiPApplication.sharedApplication;
    SGTestSetTrack(@"spotify:track:timeline", nil);
    SGTestPiPState(YES, YES, NO);
    TestEngine *engine = (id)sg_engine;
    NSMutableArray *verses = [NSMutableArray array];
    for (NSInteger i = 0; i < 30; i++) {
        SGKaraokeWord *word = [SGKaraokeWord new];
        word.start = 1000 + 2000 * i;
        word.end = word.start + 2000;
        word.text = [NSString stringWithFormat:@"Verse %ld", (long)i];
        SGKaraokeLine *verse = [SGKaraokeLine new];
        verse.start = word.start;
        verse.end = word.end;
        verse.words = @[word];
        [verses addObject:verse];
    }
    testLines = verses;
    controlledPiPClock = YES;
    position = 1500;
    delay = 100;
    paused = NO;
    loading = NO;
    [engine refresh];
    SGTestAssert(SGTestPump(^BOOL { return engine.shown != nil; }) && engine.timer.timeInterval >= 1.0 / 30 &&
        engine.timer.timeInterval <= 1.0 / 20, @"playing timed words arm bounded refresh");
    TestLayer *layer = engine.testLayer;
    NSData *early = layer.pixels;
    NSUInteger before = selections;
    position = 2400;
    [engine.timer fire];
    SGTestAssert(![early isEqual:layer.pixels] && before == selections, @"karaoke tick advances pixels without selecting again");
    controlledPiPTime = CMTimeMake(position, 1000);
    layer.samples = [NSMutableArray array];
    app.applicationState = UIApplicationStateBackground;
    app.backgroundTimeRemaining = 20;
    app.systemUptime = 100;
    [engine background:nil];
    SGTestAssert(SGTestPump(^BOOL { return app.expiration != nil; }) && !layer.samples.count,
        @"engaged background starts a task before scheduling");
    if (app.expiration) app.expiration();
    NSUInteger bytes = 0;
    BOOL timestamps = YES;
    for (NSUInteger i = 0; i < layer.samples.count; i++) {
        CMSampleBufferRef sample = (__bridge CMSampleBufferRef)layer.samples[i];
        bytes += CVPixelBufferGetDataSize(CMSampleBufferGetImageBuffer(sample));
        NSArray *attachments = (__bridge NSArray *)CMSampleBufferGetSampleAttachmentsArray(sample, true);
        BOOL immediate = [attachments.firstObject[(__bridge NSString *)kCMSampleAttachmentKey_DisplayImmediately] boolValue];
        timestamps &= (immediate == (i == 0)) &&
            CMTimeCompare(CMSampleBufferGetPresentationTimeStamp(sample), CMTimeMake(i ? 1100 + i * 2000 : 2400, 1000)) == 0;
    }
    SGTestAssert(layer.samples.count > 3 && layer.samples.count <= 16 && bytes <= 20 * 1024 * 1024 &&
        !engine.timer && app.ended == 1 && timestamps, @"expiration queues retained samples with track-relative PTS and bounded memory");
    NSUInteger flushes = layer.flushes;
    app.backgroundTimeRemaining = 5;
    void (^report)(void) = ^{
        controlledPiPTime = CMTimeMake(position, 1000);
        [engine playerStateDidReport:SGPlayerState()];
        __block BOOL drained = NO;
        dispatch_async(dispatch_get_main_queue(), ^{ drained = YES; });
        SGTestAssert(SGTestPump(^BOOL { return drained; }), @"position-only background report drained");
    };
    for (int i = 0; i < 10; i++) {
        app.systemUptime++;
        position += 1000;
        report();
    }
    SGTestAssert(layer.flushes > flushes && engine.timer && layer.samples.count == 1 &&
        [engine.shown[0] isEqual:@"Verse 5"] && [engine.shown[2] isEqual:credit],
        @"position reports hand the queue back to the current sung line even with low background time");
    NSData *handoff = layer.pixels;
    position += 400;
    app.systemUptime += .4;
    report();
    [engine.timer fire];
    SGTestAssert(engine.timer && !app.expiration && layer.samples.count == 2 && ![handoff isEqual:layer.pixels],
        @"live word pixels keep advancing without requeueing stills after handback");
    NSString *previousCredit = credit;
    credit = @"Updated background provider";
    report();
    SGTestAssert(!engine.timer && !app.expiration && layer.samples.count > 3 && [engine.shown[2] isEqual:credit],
        @"a real provider credit change on a report rearms suspension with the new attribution");
    delay = 200;
    report();
    SGTestAssert(layer.samples.count > 3 && !app.expiration &&
        CMTimeCompare(CMSampleBufferGetPresentationTimeStamp((__bridge CMSampleBufferRef)layer.samples[1]), CMTimeMake(13200, 1000)) == 0,
        @"delay update in low background time queues the adjusted timeline proactively");
    paused = YES;
    [engine refresh];
    SGTestAssert(layer.samples.count == 1 && !engine.timer, @"pause immediately replaces queued samples with one still");
    credit = previousCredit;
    paused = NO;
    delay = 100;
    app.unavailable = YES;
    [engine refresh];
    SGTestAssert(layer.samples.count > 3 && !engine.timer, @"background resume queues immediately when the task is invalid");
    app.unavailable = NO;
    app.backgroundTimeRemaining = 20;
    app.systemUptime += 40;
    position += 40000;
    controlledPiPTime = CMTimeMake(position, 1000);
    [engine refresh];
    SGTestAssert([engine.shown[0] isEqual:@"Verse 25"] && engine.timer && layer.samples.count == 1,
        @"resuming beyond the memory-bounded schedule shows the current line immediately");
    position = 2400;
    [engine refresh];
    if (app.expiration) app.expiration();
    SGTestAssert(layer.samples.count > 3 && !engine.timer, @"background clock jump rearms an expiring schedule");
    [engine pictureInPictureController:engine.pip skipByInterval:CMTimeMake(2, 1) completionHandler:^{}];
    SGTestAssert(!layer.samples.count && !app.expiration, @"seek flushes before acknowledgement without arming on the old clock");
    loading = NO;
    position = requestedSeek;
    [engine refresh];
    if (app.expiration) app.expiration();
    SGTestAssert(layer.samples.count > 3 &&
        CMTimeCompare(CMSampleBufferGetPresentationTimeStamp((__bridge CMSampleBufferRef)layer.samples[0]), CMTimeMake(4400, 1000)) == 0,
        @"settled seek schedules from its acknowledged position without a second background event");
    SGTestSetTrack(@"spotify:track:replacement", @"https://example.org/replacement");
    [engine refresh];
    SGTestAssert(!layer.samples.count, @"track replacement flushes scheduled lyrics immediately");
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"Verse 1"] && app.expiration; }),
        @"replacement track arms after publishing its frame");
    if (app.expiration) app.expiration();
    SGTestAssert(layer.samples.count > 3 && !engine.timer, @"replacement task expiry prequeues the new song");
    UIImage *late = SGTestCover();
    SGTestTakeArtwork()(late);
    SGTestAssert(SGTestPump(^BOOL { return engine.background.cover == late && app.expiration && engine.timer; }),
        @"late artwork refreshes and rearms the background schedule");
    if (app.expiration) app.expiration();
    SGTestAssert(layer.samples.count > 3 && !engine.timer, @"late artwork task expiry queues replacement frames");
    testLines = SGKaraokeEstimatedLines(@[@3000,@6000,@10000], @[@"New verse",@"Refrain",@"Final"]);
    [NSNotificationCenter.defaultCenter postNotificationName:SGKaraokeLinesKeptNotification object:@"replacement"];
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"New verse"] && app.expiration; }),
        @"late lyrics publish and arm while still backgrounded");
    if (app.expiration) app.expiration();
    SGTestAssert(layer.samples.count == 3 &&
        CMTimeCompare(CMSampleBufferGetPresentationTimeStamp((__bridge CMSampleBufferRef)layer.samples[1]), CMTimeMake(6100, 1000)) == 0,
        @"expiration uses replacement lyrics and discards the old verse boundaries");
    app.applicationState = UIApplicationStateActive;
    [engine foreground:nil];
    SGTestAssert(SGTestPump(^BOOL { return engine.timer && layer.samples.count == 1; }), @"foreground flushes future samples");
    paused = YES;
    [engine refresh];
    app.applicationState = UIApplicationStateBackground;
    [engine background:nil];
    __block BOOL entered = NO;
    dispatch_async(dispatch_get_main_queue(), ^{ entered = YES; });
    SGTestAssert(SGTestPump(^BOOL { return entered; }) && !app.expiration, @"paused background entry does not arm");
    paused = NO;
    [engine refresh];
    if (app.expiration) app.expiration();
    SGTestAssert(layer.samples.count == 3 && !engine.timer, @"play after paused background entry arms the first schedule");
    SGKaraokeLine *estimated = [verses[2] copy];
    estimated.timing = SGKaraokeTimingLine;
    testLines = @[estimated];
    position = 5400;
    app.applicationState = UIApplicationStateActive;
    [engine refresh];
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"Verse 2"]; }) && !engine.timer,
        @"estimated final lyric uses no cadence by default");
    SGTestSetting(SGKeyLyricsSimulateWords, @YES);
    [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsWordTimingDidChangeNotification object:nil];
    SGTestAssert(SGTestPump(^BOOL { return engine.timer && engine.timer.timeInterval <= .05; }),
        @"word timing switch enables the live sweep");
    SGTestSetting(SGKeyLyricsSimulateWords, nil);
    [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsWordTimingDidChangeNotification object:nil];
    SGTestAssert(SGTestPump(^BOOL { return !engine.timer; }), @"disabling estimated times stops the sweep");
    [engine finish];
    app.unavailable = NO;
    controlledPiPClock = NO;
    delay = 0;
    paused = YES;
    position = 1500;
}

static void checkStaticPixels(void) {
    SGLyricsPiPStyle *style = SGLyricsPiPReadStyle();
    NSArray *content = @[@"Visible", @"Next", @"Provider", @"", @"", @"Title", @"Artist"];
    NSArray *key = @[@"track", style.identity, @1];
    UIImage *cover = SGTestCover();
    NSUInteger width = style.raster.width, height = style.raster.height;
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef c = CGBitmapContextCreate(NULL, width, height, 8, width * 4, space,
        kCGBitmapByteOrder32Little | kCGImageAlphaPremultipliedFirst);
    CGColorSpaceRelease(space);
    SGPiPStaticPixels *cache = [SGPiPStaticPixels new];
    SGTestAssert(![cache restoreIn:c key:key cover:cover], @"empty pixel cache misses");
    SGLyricsPiPDrawStaticFrame(c, content, style, NULL, cover.CGImage);
    [cache store:c key:key cover:cover];
    SGTestAssert(![cache restoreIn:c key:@[@"track", style.identity, @2] cover:cover] &&
        ![cache restoreIn:c key:key cover:nil], @"background revision or cover identity invalidates the static base");
    SGLyricsPiPDrawStyledFrame(c, content, style, NULL, cover.CGImage);
    NSData *uncached = [NSData dataWithBytes:CGBitmapContextGetData(c) length:width * height * 4];
    memset(CGBitmapContextGetData(c), 0, uncached.length);
    SGTestAssert([cache restoreIn:c key:key cover:cover], @"identical key restores the static layer");
    SGLyricsPiPLyricLayer *lyrics = [[SGLyricsPiPLyricLayer alloc] initWithContent:content voices:nil style:style];
    [lyrics drawIn:c lyricsMs:0 animated:NO];
    SGTestAssert(!memcmp(CGBitmapContextGetData(c), uncached.bytes, uncached.length), @"restored BGRA plus lyrics equals uncached pixels");
    CGContextRelease(c);
}

void SGTestLifecycle(void) {
    prepareLifecycle();
    SGTestSetTrack(@"spotify:track:A", nil);
    testLines = @[];
    SGTestPiPState(NO, NO, NO);
    SGLyricsPiPToggle(SGTestSourceView());
    SGTestAssert(alerts == 1 && !SGLyricsPiPStarting(), @"disabled action never force-enables or starts");
    SGTestPiPState(YES, NO, NO);
    TestEngine *engine = (id)sg_engine;
    [engine refresh];
    SGTestAssert(engine.testLayer.frames == 0 && engine.background.image == nil, @"inactive refresh creates no frame or artwork");
    SGLyricsPiPToggle(SGTestSourceView());
    SGTestAssert(SGTestPump(^BOOL { return engine.shown != nil; }), @"user open prepares first production frame");
    TestPiP *pip = (id)engine.pip;
    SGTestAssert(pip.starts == 1 && engine.starting && !engine.active, @"readiness starts only once after first frame");
    SGTestAssert([SGLyricsPiPMenuTitle() isEqual:@"Close lyrics Picture in Picture"], @"starting action is cancel/close");
    SGTestAssert([engine.shown[2] isEqual:credit], @"provider maker/uploader credit is never filtered");
    testLines = nil;
    loadFailed = YES;
    [engine refresh];
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"Couldn't load lyrics · Retry"]; }),
        @"PiP renders failure distinctly from healthy absence");
    engine.window = (id)window;
    engine.restoreCredit = YES;
    [engine showRestoredCredit];
    SGTestAssert(lyricsRetry != nil, @"restoring failed PiP offers retry");
    void (^retry)(UIAlertAction *) = [lyricsRetry valueForKey:@"handler"];
    SGTestAssert(retry != nil, @"retry action exposes a runnable handler");
    if (retry) retry(lyricsRetry);
    SGTestAssert([retriedTrack isEqual:@"A"], @"PiP retry uses the shared keeper for the displayed track");
    lyricsRetry = nil;
    retryAlert = nil;
    loadFailed = NO;
    [engine refresh];
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"No lyrics available"]; }),
        @"PiP returns to genuine absence after a healthy miss");
    NSUInteger frames = engine.testLayer.frames;
    SGLyricsPiPStyle *steady = engine.style;
    for (int i = 0; i < 20; i++) [engine refresh];
    SGTestAssert(engine.style == steady, @"unchanged line keeps the same prepared style");
    SGTestAssert(engine.testLayer.frames == frames, @"unchanged content and background do not repeat frames");
    [engine pictureInPictureControllerDidStartPictureInPicture:(id)pip];
    SGTestAssert(engine.active && !engine.starting && engine.timer == nil, @"paused active session has no render timer");
    extern NSString *SGFixtureAlbum;
    extern NSURL *SGFixtureStill;
    SGFixtureAlbum = @"spotify:album:pip";
    SGFixtureStill = [NSURL fileURLWithPath:@"/pip-fixture.still.jpg"];
    SGTestSetTrack(@"spotify:track:A", nil);
    [NSNotificationCenter.defaultCenter postNotificationName:SGAlbumCoverChanged object:SGFixtureAlbum];
    SGTestAssert(SGTestPump(^BOOL { return SGTestArtworkRequests() > 0; }), @"paused PiP requests the chosen still without a Spotify URL");
    UIImage *custom = SGTestCover();
    SGTestTakeArtwork()(custom);
    SGTestAssert(SGTestPump(^BOOL { return engine.background.cover == custom && engine.background.image; }), @"paused PiP publishes the custom background");
    SGFixtureStill = nil;
    [NSNotificationCenter.defaultCenter postNotificationName:SGAlbumCoverChanged object:nil];
    SGTestAssert(SGTestPump(^BOOL { return !engine.background.cover && engine.background.image; }), @"Remove All restores the coverless PiP background");
    SGTestSetting(@"spotifyglass.lyrics.pip.background.darkness", @60);
    [NSNotificationCenter.defaultCenter postNotificationName:NSUserDefaultsDidChangeNotification object:nil];
    SGTestAssert(SGTestPump(^BOOL { return engine.testLayer.frames > frames; }), @"paused defaults notification refreshes actual engine");
    frames = engine.testLayer.frames;
    SGTestSetTrack(@"spotify:track:A", @"https://i.scdn.co/image/late");
    [NSNotificationCenter.defaultCenter postNotificationName:SGNowPlayingInfoDidChangeNotification object:nil];
    SGTestAssert(SGTestPump(^BOOL { return SGTestArtworkRequests() > 0; }), @"late artwork notification refreshes paused source");
    SGTestTakeArtwork()(SGTestCover());
    SGTestAssert(SGTestPump(^BOOL { return engine.testLayer.frames > frames; }), @"late cover refreshes actual paused frame");
    for (NSNumber *layout in @[@1, @2, @0]) {
        frames = engine.testLayer.frames;
        SGTestSetting(SGKeyPiPLayout, layout);
        [NSNotificationCenter.defaultCenter postNotificationName:NSUserDefaultsDidChangeNotification object:nil];
        SGTestAssert(SGTestPump(^BOOL { return engine.testLayer.frames > frames; }), @"paused aspect change enqueues a new frame");
        SGTestAssert(CGSizeEqualToSize(engine.testLayer.raster, SGLyricsPiPReadStyle().raster) &&
            CGImageGetWidth(engine.background.image.CGImage) == engine.testLayer.raster.width &&
            CGImageGetHeight(engine.background.image.CGImage) == engine.testLayer.raster.height,
            @"pool, background and enqueued pixel dimensions change together");
    }
    SGTestSetting(SGKeyPiPLayout, nil);
    for (NSNumber *positionChoice in @[@2, @1]) {
        frames = engine.testLayer.frames;
        NSData *before = engine.testLayer.pixels;
        SGTestSetting(SGKeyPiPVerticalPosition, positionChoice);
        [NSNotificationCenter.defaultCenter postNotificationName:NSUserDefaultsDidChangeNotification object:nil];
        SGTestAssert(SGTestPump(^BOOL { return engine.testLayer.frames > frames &&
            engine.style.verticalPosition == positionChoice.integerValue && ![before isEqual:engine.testLayer.pixels]; }),
            @"paused vertical position change redraws the current lyrics");
    }
    SGTestSetting(SGKeyPiPVerticalPosition, nil);
    frames = engine.testLayer.frames;
    NSData *oldPixels = engine.testLayer.pixels;
    SGTestSetting(SGKeyPiPFont, @"Georgia");
    [NSNotificationCenter.defaultCenter postNotificationName:NSUserDefaultsDidChangeNotification object:nil];
    SGTestAssert(SGTestPump(^BOOL { return engine.testLayer.frames > frames; }) &&
        ![oldPixels isEqual:engine.testLayer.pixels], @"paused font change invalidates style cache and changes real pixels");
    frames = engine.testLayer.frames;
    for (NSUInteger i = 0; i < 10; i++) [engine refresh];
    SGTestAssert(engine.testLayer.frames == frames, @"new style identity is cached after one frame");
    SGTestSetting(SGKeyPiPFont, @"library:fixture");
    [NSNotificationCenter.defaultCenter postNotificationName:NSUserDefaultsDidChangeNotification object:nil];
    SGTestAssert(SGTestPump(^BOOL { return [engine.style.font isEqual:@"system"]; }), @"unregistered selection draws in system font");
    frames = engine.testLayer.frames;
    steady = engine.style;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    for (NSUInteger i = 0; i < 10; i++)
        [center postNotificationName:SGFontLibraryChangedNotification object:nil userInfo:@{@"identifier": @"fixture"}];
    __block BOOL drained = NO;
    dispatch_async(dispatch_get_main_queue(), ^{ drained = YES; });
    SGTestAssert(SGTestPump(^BOOL { return drained; }) && engine.style == steady && engine.testLayer.frames == frames,
                 @"download progress does not rebuild style or redraw a paused frame");
    extern NSString *SGTestRegisteredFamily;
    SGTestRegisteredFamily = @"Georgia";
    [center postNotificationName:SGFontLibraryChangedNotification object:nil userInfo:@{@"identifier": @"fixture"}];
    SGTestAssert(SGTestPump(^BOOL { return [engine.style.font isEqual:@"Georgia"] && engine.testLayer.frames > frames; }),
                 @"registration of the selected family refreshes paused PiP");
    SGTestRegisteredFamily = nil;
    SGTestSetting(SGKeyPiPFont, nil);

    CountedSourceWord *word = [CountedSourceWord new]; word.text = @"Original";
    SGKaraokeLine *line = [SGKaraokeLine new]; line.words = @[word]; line.start = 1000; line.end = 4000;
    line.timing = SGKaraokeTimingLine; testLines = @[line];
    pairedSong = @"video-song";
    SGTestSetting(@"spotifyglass.redesign.lyricsTranslation", @YES);
    SGTestSetting(@"spotifyglass.redesign.lyricsPronunciation", @YES);
    [engine refresh];
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[4] isEqual:@"Saved translation"]; }) &&
        [engine.shown[3] isEqual:@"Saved pronunciation"] &&
        !line.translation && !line.pronunciation, @"saved supplements appear without modifying shared source lines");
    SGTestAssert([translatedSong isEqual:pairedSong] && [pronouncedSong isEqual:pairedSong],
        @"a music video reads the supplements of the song supplying its lines");
    SGTestAssert([engine.shown[2] isEqual:supplierCredit], @"video credits its song supplier");
    loadFailed = YES;
    engine.window = (id)window;
    engine.restoreCredit = YES;
    [engine showRestoredCredit];
    SGTestAssert([presenter.lastAlert.title isEqual:supplierCredit], @"missing video lyrics do not hide song credit links");
    UIAlertAction *viewLinks = presenter.lastAlert.actions.firstObject;
    void (^showLinks)(UIAlertAction *) = [viewLinks valueForKey:@"handler"];
    if (showLinks) showLinks(viewLinks);
    SGTestAssert([openedCredit isEqual:supplierCredit], @"restoration opens the supplier's credit links");
    loadFailed = NO;
    pairedSong = nil;
    clockReads = 0;
    SGPlayerSetVoice(YES);
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"DJ"]; }) &&
        ![engine.shown[1] length] && ![engine.shown[3] length] && ![engine.shown[4] length] &&
        !clockReads && CMTimebaseGetRate(engine.clock) == 0, @"DJ intro hides song lines, supplements and clock");
    SGPlayerSetVoice(NO);
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"Original"] && [engine.shown[4] isEqual:@"Saved translation"]; }),
        @"PiP resumes the same song without another report");
    word.textReads = 0;
    [engine refresh];
    SGTestAssert(word.textReads == 1 && [engine.shown[4] isEqual:@"Saved translation"],
        @"displaying a distinct translation reads the original text only once");
    line.translation = @"ORIGINAL!";
    [engine lyricsChanged:[NSNotification notificationWithName:SGLyricsTranslationSavedNotification object:nil]];
    SGTestAssert(SGTestPump(^BOOL { return ![engine.shown[4] length]; }), @"equivalent translation is omitted from the frame");
    line.translation = nil;
    [engine lyricsChanged:[NSNotification notificationWithName:SGLyricsTranslationSavedNotification object:nil]];
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[4] isEqual:@"Saved translation"]; }), @"distinct translation returns after an edit");
    NSUInteger reads = translationReads + pronunciationReads;
    clockReads = 0;
    for (NSUInteger i = 0; i < 10; i++) [engine refresh];
    SGTestAssert(clockReads == 10, @"text and annotation share the frame's single clock sample");
    SGTestAssert(translationReads + pronunciationReads == reads, @"saved supplements are not reread from storage on each tick");
    Method timerFactory = class_getClassMethod(NSTimer.class,@selector(timerWithTimeInterval:repeats:block:));
    makeTimer = method_setImplementation(timerFactory,(IMP)drivenTimer);
    paused = NO;
    selections = 0;
    [engine playerStateDidChange:SGPlayerState()];
    [engine playerStateDidReport:SGPlayerState()];
    __block BOOL reportsDrained = NO;
    dispatch_async(dispatch_get_main_queue(), ^{ reportsDrained = YES; });
    SGTestAssert(SGTestPump(^BOOL { return reportsDrained; }) && selections == 1,
                 @"a report/change pair selects the sung line once");
    advanceBoundary(60);
    SGTestAssert(!boundaryFires, @"final line-timed lyric stays visible without render callbacks");
    SGKaraokeLine *later = [line copy]; later.start = 9000; later.end = 19000;
    SGKaraokeWord *laterWord = [SGKaraokeWord new]; laterWord.text = @"Later"; later.words = @[laterWord];
    testLines = @[line,later];
    [engine refresh];
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[1] isEqual:@"Later"]; }), @"next line arrives");
    // Ordinary periodic reports within drift must not reset timebase or re-arm the boundary timer.
    NSUInteger tbSets = timebaseTimeSets, tbRates = timebaseRateSets, arms = boundaryArms, selBefore = selections;
    for (int i = 0; i < 5; i++) {
        position = (NSInteger)llround(CMTimeGetSeconds(CMTimebaseGetTime(engine.clock)) * 1000.0);
        [engine playerStateDidReport:SGPlayerState()];
        __block BOOL drained = NO;
        dispatch_async(dispatch_get_main_queue(), ^{ drained = YES; });
        SGTestAssert(SGTestPump(^BOOL { return drained; }), @"periodic report drained");
    }
    SGTestAssert(timebaseTimeSets == tbSets && timebaseRateSets == tbRates && boundaryArms == arms && selections == selBefore,
                 @"ordinary PiP playback reports do not reset timebase, boundary timer or selection");
    // Small forward and backward seeks, speed change, pause/resume and late lyrics update promptly.
    position = (NSInteger)llround(CMTimeGetSeconds(CMTimebaseGetTime(engine.clock)) * 1000.0) + 150;
    [engine playerStateDidReport:SGPlayerState()];
    SGTestAssert(SGTestPump(^BOOL { return timebaseTimeSets == tbSets + 1 && boundaryArms == arms + 1; }),
                 @"small forward seek updates PiP timebase and deadline");
    tbSets = timebaseTimeSets; arms = boundaryArms;
    position = (NSInteger)llround(CMTimeGetSeconds(CMTimebaseGetTime(engine.clock)) * 1000.0) - 150;
    [engine playerStateDidReport:SGPlayerState()];
    SGTestAssert(SGTestPump(^BOOL { return timebaseTimeSets == tbSets + 1 && boundaryArms == arms + 1; }),
                 @"small backward seek updates PiP timebase and deadline");
    tbSets = timebaseTimeSets; arms = boundaryArms;
    testSpeed = 2;
    [engine playerStateDidReport:SGPlayerState()];
    SGTestAssert(SGTestPump(^BOOL { return timebaseTimeSets == tbSets + 1 && boundaryArms == arms + 1 && CMTimebaseGetRate(engine.clock) == 2; }),
                 @"rate change updates PiP timebase rate and deadline");
    testSpeed = 1;
    [engine playerStateDidReport:SGPlayerState()];
    SGTestAssert(SGTestPump(^BOOL { return CMTimebaseGetRate(engine.clock) == 1; }), @"rate restore updates PiP timebase");
    // B1/B2/B5 under a controlled PiP timebase: intro stays unbounded below, exact +/-50 ms
    // in-interval jitter stays quiet, >50 ms rearms, and forward/backward boundary crossings update.
    controlledPiPClock = YES;
    position = 20;
    [engine refresh];
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"Instrumental"] && [engine.shown[1] isEqual:@"Original"]; }),
                 @"B1 PiP setup displays instrumental intro before first lyric at 1000 ms");
    tbSets = timebaseTimeSets; arms = boundaryArms; selBefore = selections;
    position = 0; // backward report to 0 ms stays in the unbounded instrumental intro
    [engine playerStateDidReport:SGPlayerState()];
    {
        __block BOOL drained = NO;
        dispatch_async(dispatch_get_main_queue(), ^{ drained = YES; });
        SGTestAssert(SGTestPump(^BOOL { return drained; }) &&
                     timebaseTimeSets == tbSets && boundaryArms == arms && selections == selBefore &&
                     [engine.shown[0] isEqual:@"Instrumental"],
                     @"B1: intro jitter back to 0 ms stays quiet without timebase reset or rearm");
    }
    position = 4000;
    [engine refresh];
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"Original"] && [engine.shown[1] isEqual:@"Later"]; }),
                 @"B2 PiP setup displays first line well inside [1000, 9000)");
    tbSets = timebaseTimeSets; arms = boundaryArms; selBefore = selections;
    for (NSNumber *sample in @[@4050, @3950]) {
        position = sample.integerValue; // exact +/-50 ms jitter well inside the displayed interval
        [engine playerStateDidReport:SGPlayerState()];
        __block BOOL drained = NO;
        dispatch_async(dispatch_get_main_queue(), ^{ drained = YES; });
        SGTestAssert(SGTestPump(^BOOL { return drained; }), @"B2 quiet-jitter report drained");
    }
    SGTestAssert(timebaseTimeSets == tbSets && boundaryArms == arms && selections == selBefore &&
                 [engine.shown[0] isEqual:@"Original"],
                 @"B2: exact +/-50 ms jitter inside PiP displayed interval causes no timebase reset or rearm");
    position = 4051; // +51 ms exceeds the 50 ms jitter endpoint
    [engine playerStateDidReport:SGPlayerState()];
    SGTestAssert(SGTestPump(^BOOL { return timebaseTimeSets == tbSets + 1 && boundaryArms == arms + 1; }),
                 @"B2: 51 ms drift still updates PiP timebase and deadline");
    position = 8985;
    [engine refresh];
    position = 9010; // +25 ms forward crossing past 9000 ms boundary
    [engine playerStateDidReport:SGPlayerState()];
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"Later"]; }),
                 @"B5: forward boundary crossing within 50 ms updates PiP displayed line");
    position = 8985; // -25 ms backward crossing back below 9000 ms boundary
    [engine playerStateDidReport:SGPlayerState()];
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"Original"]; }),
                 @"B5: backward boundary crossing within 50 ms reverts PiP displayed line");
    controlledPiPClock = NO;
    position = 1500;
    [engine refresh];
    advanceBoundary(7.25);
    SGTestAssert(!boundaryFires, @"long line has no 250 ms callbacks before its successor");
    position = 9000;
    advanceBoundary(.25);
    SGTestAssert(boundaryFires == 1 && SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"Later"]; }),
        @"successor boundary alone renders the next lyric");
    __block BOOL landed = NO;
    [engine pictureInPictureController:(id)pip skipByInterval:CMTimeMake(-5,1) completionHandler:^{ landed = YES; }];
    position = 4000; loading = NO;
    [engine playerStateDidReport:SGPlayerState()];
    SGTestAssert(SGTestPump(^BOOL { return landed && [engine.shown[0] isEqual:@"Original"]; }),
        @"playing seek lands back inside the long lyric");
    position = 9000;
    advanceBoundary(5);
    SGTestAssert(boundaryFires == 2 && SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"Later"]; }),
        @"playing seek landing arms the next lyric without a further report");
    method_setImplementation(timerFactory,makeTimer);
    boundaryTimer = nil;
    paused = YES; position = 1500; testLines = @[line];
    [engine refresh];
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"Original"] && ![engine.shown[1] length]; }),
                 @"paused seek restores first line");
    engine.testLayer.blocked = YES;
    NSString *oldCredit = credit;
    credit = @"Updated credit";
    HarnessStartClock();
    [engine refresh];
    clockReads = 0;
    HarnessAdvanceClock(NSEC_PER_SEC);
    SGTestAssert(clockReads == 0 && engine.testLayer.ready != nil, @"paused blocked layer requests readiness without clock refreshes");
    engine.testLayer.blocked = NO;
    if (engine.testLayer.ready) engine.testLayer.ready();
    SGTestAssert([engine.shown[2] isEqual:credit] && !clockReads, @"layer readiness delivers the pending paused frame directly");
    HarnessStopClock();
    CVPixelBufferRef heldPixels[3];
    [engine occupyPool:heldPixels];
    credit = oldCredit;
    [engine refresh];
    clockReads = 0;
    SGTestAssert(![engine.shown[2] isEqual:credit], @"allocation threshold defers the frame");
    for (unsigned i = 0; i < 3; i++) CVPixelBufferRelease(heldPixels[i]);
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[2] isEqual:credit]; }) && !clockReads,
        @"releasing a pool buffer delivers the pending paused frame directly");
    heldTranslationLoads = [NSMutableArray array];
    frames = engine.testLayer.frames;
    NSData *translatedPixels = engine.testLayer.pixels;
    NSUInteger tbBeforeDefaults = timebaseTimeSets, selBeforeDefaults = selections;
    [engine backgroundChanged:[NSNotification notificationWithName:NSUserDefaultsDidChangeNotification object:nil]];
    __block BOOL refreshed = NO;
    dispatch_async(dispatch_get_main_queue(), ^{ refreshed = YES; });
    SGTestAssert(SGTestPump(^BOOL { return refreshed; }) && !heldTranslationLoads.count
                 && timebaseTimeSets == tbBeforeDefaults && selections == selBeforeDefaults,
        @"unrelated defaults changes keep prepared lines and skip refresh");
    translationLanguage = @"ko";
    [engine backgroundChanged:[NSNotification notificationWithName:NSUserDefaultsDidChangeNotification object:nil]];
    SGTestAssert(SGTestPump(^BOOL { return heldTranslationLoads.count == 1; }), @"defaults refresh reaches the held saved-translation read");
    SGTestAssert([engine.shown[4] isEqual:@"Saved translation"] && [engine.testLayer.pixels isEqual:translatedPixels]
        && engine.testLayer.frames == frames, @"a pending defaults read never removes the translated presentation");
    void (^releaseTranslation)(void) = heldTranslationLoads.firstObject;
    heldTranslationLoads = nil;
    if (releaseTranslation) releaseTranslation();
    SGTestAssert(engine.testLayer.frames == frames && [engine.shown[4] isEqual:@"Saved translation"],
        @"an unchanged prepared result does not publish a duplicate frame");
    rulePresent = YES; ruleTranslation = NO; rulePronunciation = YES;
    // followLanguageRule in the lyrics view owns applying defaults to the effective switches.
    SGTestSetting(@"spotifyglass.redesign.lyricsTranslation", @NO);
    reads = translationReads;
    [engine backgroundChanged:[NSNotification notificationWithName:NSUserDefaultsDidChangeNotification object:nil]];
    SGTestAssert(SGTestPump(^BOOL { return translationReads > reads; }), @"translation preference changes reprepare source lines");
    SGTestAssert(SGTestPump(^BOOL { return ![engine.shown[4] length]; }) && [engine.shown[3] length],
        @"effective language-rule switches independently hide translation");
    SGTestSetting(@"spotifyglass.redesign.lyricsPronunciation", @NO);
    [engine backgroundChanged:[NSNotification notificationWithName:NSUserDefaultsDidChangeNotification object:nil]];
    SGTestAssert(SGTestPump(^BOOL { return ![engine.shown[3] length]; }), @"manual display change wins after the song language default");
    rulePresent = NO;
    SGTestSetting(@"spotifyglass.redesign.lyricsTranslation", nil);
    SGTestSetting(@"spotifyglass.redesign.lyricsPronunciation", nil);
    testLines = nil;
    [engine lyricsChanged:[NSNotification notificationWithName:SGKaraokeLinesKeptNotification object:nil]];
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"No lyrics available"]; }) &&
        ![engine.shown[3] length] && ![engine.shown[4] length], @"nil lyrics clear stale supplements and use honest no-lyrics state");

    // B1: transient lookup failure leaves PiP with no boundary timer and unchanged reports stay quiet,
    // while SGKaraokeLookupReadyNotification for the current track re-requests lyrics and recovers.
    paused = NO; loading = NO; position = 1500;
    SGTestSetTrack(@"spotify:track:pip-b1", nil);
    testLines = nil;
    loadFailed = YES;
    [engine refresh];
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"Couldn't load lyrics · Retry"]; }),
        @"B1: transient failure displays retry state without lyrics");
    NSUInteger reqBefore = lyricsRequests, tbBefore = timebaseTimeSets;
    [engine playerStateDidReport:SGPlayerState()];
    SGTestAssert(SGTestPump(^BOOL { return YES; }) && lyricsRequests == reqBefore && timebaseTimeSets == tbBefore,
        @"B1: unchanged report after lookup failure does not re-request or reset timebase");
    [NSNotificationCenter.defaultCenter postNotificationName:SGKaraokeLookupReadyNotification object:@"other-track"];
    {
        __block BOOL drained = NO;
        dispatch_async(dispatch_get_main_queue(), ^{ drained = YES; });
        SGTestAssert(SGTestPump(^BOOL { return drained; }) && lyricsRequests == reqBefore,
            @"B1: lookup-ready notification for another track does not re-request current track");
    }
    [NSNotificationCenter.defaultCenter postNotificationName:SGKaraokeLookupReadyNotification object:@"pip-b1"];
    SGTestAssert(SGTestPump(^BOOL { return lyricsRequests == reqBefore + 1; }) && [lastRequestedTrack isEqual:@"pip-b1"],
        @"B1: lookup-ready notification for current track re-requests lyrics");
    loadFailed = NO;
    SGKaraokeWord *recoveredWord = [SGKaraokeWord new]; recoveredWord.text = @"Recovered PiP line";
    SGKaraokeLine *recoveredLine = [SGKaraokeLine new]; recoveredLine.words = @[recoveredWord];
    recoveredLine.start = 1000; recoveredLine.end = 5000; recoveredLine.timing = SGKaraokeTimingLine;
    testLines = @[recoveredLine];
    [NSNotificationCenter.defaultCenter postNotificationName:SGKaraokeLinesKeptNotification object:@"pip-b1"];
    SGTestAssert(SGTestPump(^BOOL { return [engine.shown[0] isEqual:@"Recovered PiP line"]; }),
        @"B1: PiP renders recovered lyrics after lookup-ready retry completes");
    testLines = nil;
    SGTestSetTrack(@"spotify:track:A", nil);
    [engine refresh];

    // Invoke real delegate interactions. Only Spotify's asynchronous transport is simulated.
    paused = NO; loading = NO; position = 30000; [engine refresh];
    __block NSUInteger completions = 0;
    [engine pictureInPictureController:(id)pip skipByInterval:CMTimeMake(-10, 1) completionHandler:^{ completions++; }];
    SGTestAssert(requestedSeek == 20000 && completions == 0, @"backward skip waits for Spotify acknowledgement, not request dispatch");
    [engine refresh]; // loading report still contains the old position
    SGTestAssert(![engine pictureInPictureControllerIsPlaybackPaused:(id)pip] &&
        CMTimebaseGetRate(engine.clock) == 1 && completions == 0, @"seek-loading report preserves pre-seek playing rate");
    position = requestedSeek; loading = NO; [engine playerStateDidReport:SGPlayerState()];
    SGTestAssert(SGTestPump(^BOOL { return completions == 1; }) && !paused && player.resumes == 0 &&
        CMTimeGetSeconds(CMTimebaseGetTime(engine.clock)) >= 20, @"backward seek completes after landing without blind resume");
    paused = YES; position = 175000; [engine refresh];
    [engine pictureInPictureController:(id)pip skipByInterval:CMTimeMake(10, 1) completionHandler:^{ completions++; }];
    SGTestAssert(requestedSeek == 180000 && completions == 1, @"forward skip clamps to duration and remains pending");
    position = requestedSeek; loading = NO; [engine refresh];
    SGTestAssert(completions == 2 && paused && CMTimebaseGetRate(engine.clock) == 0 && player.resumes == 0,
        @"paused forward seek stays paused when completion runs");
    position = 2000; [engine refresh];
    [engine pictureInPictureController:(id)pip skipByInterval:CMTimeMake(-10, 1) completionHandler:^{ completions++; }];
    SGTestAssert(requestedSeek == 0, @"backward skip clamps at zero");
    position = 0; loading = NO; [engine refresh];
    SGTestAssert(completions == 3, @"zero-bound seek completes");
    paused = NO; position = 50000; [engine refresh];
    [engine pictureInPictureController:(id)pip skipByInterval:CMTimeMake(10, 1) completionHandler:^{ completions++; }];
    [engine pictureInPictureController:(id)pip setPlaying:NO];
    position = requestedSeek; loading = NO; [engine refresh];
    SGTestAssert(completions == 4 && paused && player.pauses == 1 && player.resumes == 0,
        @"a user pause after skip is never overwritten by its completion");
    [engine pictureInPictureController:(id)pip skipByInterval:CMTimeMake(10, 1) completionHandler:^{ completions++; }];
    SGTestSetTrack(@"spotify:track:seek-switch", nil); loading = NO; position = 0; [engine refresh];
    SGTestAssert(completions == 5 && paused && player.resumes == 0, @"track switch releases stale completion without resuming another song");
    NSInteger lastSeek = requestedSeek;
    [engine pictureInPictureController:(id)[TestPiP new] skipByInterval:CMTimeMake(10, 1) completionHandler:^{ completions++; }];
    SGTestAssert(completions == 6 && requestedSeek == lastSeek, @"stale controller acknowledges without seeking");
    [engine pictureInPictureController:(id)pip skipByInterval:kCMTimeInvalid completionHandler:^{ completions++; }];
    SGTestAssert(completions == 7 && requestedSeek == lastSeek, @"invalid interval acknowledges without seeking");
    __block NSUInteger replaced = 0;
    [engine pictureInPictureController:(id)pip skipByInterval:CMTimeMake(10, 1) completionHandler:^{ replaced++; }];
    [engine pictureInPictureController:(id)pip skipByInterval:CMTimeMake(10, 1) completionHandler:^{ replaced++; }];
    SGTestAssert(requestedSeek == 20000 && replaced == 1, @"rapid skips accumulate the target and acknowledge superseded requests once");
    position = requestedSeek; loading = NO; [engine refresh];
    SGTestAssert(replaced == 2 && paused && player.resumes == 0, @"newest rapid skip completes at its own target");
    HarnessStartClock();
    [engine pictureInPictureController:(id)pip skipByInterval:CMTimeMake(10, 1) completionHandler:^{ completions++; }];
    HarnessAdvanceClock(2 * NSEC_PER_SEC - 1);
    SGTestAssert(completions == 7, @"unacknowledged seek stays pending before its deadline");
    HarnessAdvanceClock(1);
    HarnessStopClock();
    SGTestAssert(completions == 8 && player.resumes == 0,
        @"unacknowledged seek times out once without starting audio");
    loading = NO; [engine refresh];
    NSUInteger pausesBeforeClose = player.pauses;
    SGLyricsPiPToggle(SGTestSourceView());
    SGTestAssert(pip.stops == 1 && player.pauses == pausesBeforeClose, @"close stops PiP without pausing Spotify");
    [engine pictureInPictureControllerDidStopPictureInPicture:(id)pip];
    SGTestAssert(!engine.active && engine.background.image == nil, @"stop clears pending background ownership");
    SGTestSetTrack(@"spotify:track:B", nil);
    SGLyricsPiPToggle(SGTestSourceView());
    TestPiP *cancelled = (id)engine.pip;
    SGLyricsPiPToggle(SGTestSourceView());
    SGTestAssert(!engine.starting && !engine.active && cancelled.stops == 1, @"second tap cancels pending start");
    SGLyricsPiPToggle(SGTestSourceView());
    TestPiP *newAttempt = (id)engine.pip;
    [engine pictureInPictureControllerDidStartPictureInPicture:(id)cancelled];
    [engine pictureInPictureControllerDidStopPictureInPicture:(id)cancelled];
    SGTestAssert(engine.pip == (id)newAttempt && engine.starting && !engine.active, @"stale delegate cannot start or tear down next attempt");
    [engine finish];
    checkOverlay();
    checkStaticPixels();
    checkReadiness();
    checkSuspension();
    SGTestPiPState(NO, NO, NO);
    SGTestSetTrack(@"spotify:track:menus", nil);
}

void SGTestIntent(void) {
    prepareLifecycle();
    paused = YES; loading = NO; position = 1500;
    SGKaraokeWord *word = [SGKaraokeWord new]; word.text = @"Original";
    SGKaraokeLine *line = [SGKaraokeLine new]; line.words = @[word];
    line.start = 1000; line.end = 4000; line.timing = SGKaraokeTimingLine;
    testLines = @[line];
    rulePresent = YES;
    for (NSNumber *manual in @[@NO, @YES]) {
        ruleTranslation = !manual.boolValue;
        rulePronunciation = !manual.boolValue;
        SGTestSetTrack(manual.boolValue ? @"spotify:track:manual-show" : @"spotify:track:manual-hide", nil);
        SGTestSetting(@"spotifyglass.redesign.lyricsTranslation", manual);
        SGTestSetting(@"spotifyglass.redesign.lyricsPronunciation", manual);
        SGTestPiPState(YES, NO, NO);
        TestEngine *engine = (id)sg_engine;
        NSDictionary *preferences = NSUserDefaults.standardUserDefaults.dictionaryRepresentation;
        for (NSUInteger opening = 0; opening < 2; opening++) {
            SGLyricsPiPToggle(SGTestSourceView());
            SGTestAssert(SGTestPump(^BOOL { return engine.shown != nil; }), @"manual-choice open/reopen renders");
            SGTestAssert(([engine.shown[4] length] > 0) == manual.boolValue &&
                ([engine.shown[3] length] > 0) == manual.boolValue,
                @"open/reopen preserves manual hide/show despite the opposite language default");
            SGTestAssert([preferences isEqual:NSUserDefaults.standardUserDefaults.dictionaryRepresentation],
                @"opening PiP never writes global display preferences");
            if (!opening) [engine finish];
        }
        SGTestSetTrack(manual.boolValue ? @"spotify:track:next-hide" : @"spotify:track:next-show", nil);
        [engine refresh];
        // Model the existing rule owner's queued switch update after track arrival, not a
        // second implementation of its per-song ledger. PiP must consume it even with cached lines.
        SGTestSetting(@"spotifyglass.redesign.lyricsTranslation", @(ruleTranslation));
        SGTestSetting(@"spotifyglass.redesign.lyricsPronunciation", @(rulePronunciation));
        preferences = NSUserDefaults.standardUserDefaults.dictionaryRepresentation;
        [engine refresh];
        SGTestAssert(SGTestPump(^BOOL {
            return engine.shown != nil && ([engine.shown[4] length] > 0) == ruleTranslation &&
                ([engine.shown[3] length] > 0) == rulePronunciation;
        }),
            @"next-song effective language defaults replace the previous song's manual choice");
        SGTestAssert([preferences isEqual:NSUserDefaults.standardUserDefaults.dictionaryRepresentation],
            @"next-song refresh only reads the rule owner's preferences");
        [engine finish];
    }
    rulePresent = NO;
    SGTestSetting(@"spotifyglass.redesign.lyricsTranslation", nil);
    SGTestSetting(@"spotifyglass.redesign.lyricsPronunciation", nil);
    testLines = @[];
    for (NSNumber *delta in @[@10, @-10]) {
        SGTestSetTrack(@"spotify:track:old-seek", nil);
        position = 100000; paused = YES; loading = NO;
        SGTestPiPState(YES, NO, NO);
        TestEngine *engine = (id)sg_engine;
        SGLyricsPiPToggle(SGTestSourceView());
        SGTestAssert(SGTestPump(^BOOL { return engine.shown != nil; }), @"queued-track seek fixture opens");
        TestPiP *pip = (id)engine.pip;
        __block NSUInteger oldDone = 0, newDone = 0;
        [engine pictureInPictureControllerDidStartPictureInPicture:(id)pip];
        HarnessStartClock();
        [engine pictureInPictureController:(id)pip skipByInterval:CMTimeMake(10, 1) completionHandler:^{ oldDone++; }];
        SGTestAssert(requestedSeek == 110000 && oldDone == 0, @"old track has an unacknowledged seek target");
        SGTestSetTrack(@"spotify:track:new-seek", nil);
        position = 3000; paused = YES; loading = NO;
        [engine playerStateDidReport:SGPlayerState()]; // refresh queued, deliberately not pumped yet
        [engine pictureInPictureController:(id)pip skipByInterval:CMTimeMake(delta.intValue, 1) completionHandler:^{ newDone++; }];
        NSInteger expected = delta.intValue > 0 ? 13000 : 0;
        SGTestAssert(requestedSeek == expected && oldDone == 1 && newDone == 0,
            @"second skip before queued refresh bases forward/backward bounds on actual new-track position");
        SGTestAssert(paused && player.resumes == 0 && player.pauses == 0 && CMTimebaseGetRate(engine.clock) == 0,
            @"retiring old seek does not change the new song's paused playback");
        // The refresh queued before the second skip belongs to the frames that skip reset, so the
        // engine drops it; Spotify's report after the seek settles is what acknowledges it. The
        // seek timeout runs on the driven clock and cannot fire here.
        position = requestedSeek; loading = NO;
        [engine playerStateDidReport:SGPlayerState()];
        SGTestAssert(SGTestPump(^BOOL { return newDone == 1; }) && oldDone == 1,
            @"the settled report acknowledges only the new track's target");
        HarnessAdvanceClock(2100 * NSEC_PER_MSEC);
        HarnessStopClock();
        SGTestAssert(oldDone == 1 && newDone == 1 && paused && player.resumes == 0 && player.pauses == 0,
            @"stale seek timeout callbacks cannot repeat completion or change playback");
        [engine finish];
    }
    testLines = nil;
    // finish closes the session, not the launch-time enable gate. Restore the fixture too.
    SGTestPiPState(NO, NO, NO);
    SGTestAssert(!SGLyricsPiPEnabled() && !SGLyricsPiPActive() && !SGLyricsPiPStarting(),
        @"intent fixture restores disabled idle state before menu tests");
}
