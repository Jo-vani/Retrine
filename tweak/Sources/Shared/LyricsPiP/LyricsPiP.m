// Boundary-driven stills and timed word sweeps on Spotify's own playback clock.
// Never owns an audio session or player. Lifecycle/text frames are on main; backgrounds prepare off main.
#import "LyricsPiP.h"
#import "LyricsPiPOverlay.h"
#import "LyricsPiPFrame.h"
#import "LyricsPiPText.h"
#import "LyricsPiPBackground.h"
#import "Shared/AnimatedArtwork/SGAlbumCovers.h"
#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "Shared/Lyrics/KaraokeTiming.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"
#import "Shared/Fonts/FontLibrary.h"
#import "Shared/Fonts/Fonts.h"
#import "Shared/Player/SGLastTrack.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/PlayerEvents.h"
#import "Shared/Player/PlayerVoice.h"
#import "Shared/Player/SpeedPitch.h"
#import "Shared/Player/NowPlayingExtras.h"
#import <AVKit/AVKit.h>
#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>
#import <CoreText/CoreText.h>
#import <math.h>
#import <stdatomic.h>

NSNotificationName const SGLyricsPiPDidChangeNotification = @"spotifyglass.lyrics.pip.didChange";
static const double kPiPClockDriftSeconds = 0.05;
static const double kPiPClockDriftEpsilonSeconds = 1e-9; // absorbs IEEE-754 rounding at 50 ms
static const NSTimeInterval kSweepInterval = 1.0 / 30;
static const NSTimeInterval kSuspensionLeadSeconds = 6, kKeptAliveSeconds = 10, kUpdateGapSeconds = 1.5;
static const NSInteger kSuspensionHorizonMs = 120000;
static const NSUInteger kQueuedFrameLimit = 16, kQueuedByteLimit = 20 * 1024 * 1024;
static BOOL sg_enabled;
static void *kPossibleContext = &kPossibleContext;

@interface SGLyricsPiPBackground (Session)
- (void)refreshForTrack:(NSString *)track size:(CGSize)size background:(SGLyricsBackgroundStyle)style identity:(NSArray *)identity;
@end

@interface SGLyricsPiPHost : UIView
@end
@implementation SGLyricsPiPHost
+ (Class)layerClass { return AVSampleBufferDisplayLayer.class; }
@end

@interface SGPiPStaticPixels : NSObject
@property (nonatomic, copy) NSArray *key;
@property (nonatomic, strong) UIImage *cover;
@property (nonatomic, copy) NSData *bytes;
@property (nonatomic) size_t stride;
@end
@implementation SGPiPStaticPixels
- (BOOL)restoreIn:(CGContextRef)c key:(NSArray *)key cover:(UIImage *)cover {
    if (_cover != cover || ![_key isEqual:key] || CGBitmapContextGetBytesPerRow(c) != _stride ||
        _bytes.length != _stride * CGBitmapContextGetHeight(c)) return NO;
    memcpy(CGBitmapContextGetData(c), _bytes.bytes, _bytes.length);
    return YES;
}
- (void)store:(CGContextRef)c key:(NSArray *)key cover:(UIImage *)cover {
    _stride = CGBitmapContextGetBytesPerRow(c);
    _bytes = [NSData dataWithBytes:CGBitmapContextGetData(c) length:_stride * CGBitmapContextGetHeight(c)];
    _cover = cover;
    _key = key;
}
@end

@interface SGLyricsPiPEngine : NSObject <AVPictureInPictureControllerDelegate,
    AVPictureInPictureSampleBufferPlaybackDelegate, SGPlayerStateObserver, UIGestureRecognizerDelegate> {
    CVPixelBufferPoolRef _pool;
    CMTimebaseRef _timebase;
    SGLyricsBackgroundStyle _backdrop;
    NSArray *_backdropIdentity, *_styleIdentity, *_stylePreferences;
    NSString *_fontIdentifier;
    atomic_bool _defaultsPending;
    SGPiPStaticPixels *_staticPixels;
    SGLyricsPiPTimeline *_timeline;
    SGLyricsPiPLyricLayer *_lyricLayer;
    NSArray *_staticKey, *_lyricKey, *_shownLyricKey;
    NSInteger _frameMs;
    BOOL _animated, _shownAnimated;
    UIBackgroundTaskIdentifier _task;
    BOOL _suspensionArmed, _queued, _keptAlive;
    NSInteger _queueBoundaryMs;
    NSTimeInterval _queueStart, _lastUpdate, _lastTimeCheck;
    UIPinchGestureRecognizer *_pinch;
    CGFloat _startDistance;
}
@property (nonatomic, strong) SGLyricsPiPHost *host;
@property (nonatomic, strong) AVPictureInPictureController *pip;
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, weak) UIWindow *window;
@property (nonatomic, weak) UIView *lyricsPage, *playerSurface;
@property (nonatomic, copy) NSString *track;
@property (nonatomic, copy) NSString *artworkTrack;
@property (nonatomic, copy) NSArray<NSString *> *shown;
@property (nonatomic, strong) SGLyricsPiPBackground *background;
@property (nonatomic) NSUInteger shownBackgroundRevision;
@property (nonatomic, strong) SGLyricsPiPStyle *style;
@property (nonatomic, copy) NSArray *shownStyle;
@property (nonatomic) CGSize raster;
@property (nonatomic, strong) NSArray<SGKaraokeLine *> *sourceLines, *preparedLines, *pendingLines;
@property (nonatomic) BOOL linesDirty;
@property (nonatomic, copy) NSArray *linePreferences;
@property (nonatomic, copy) NSArray<NSString *> *armedMetadata;
@property (nonatomic) NSInteger armedDelayMs, armedStartMs, armedBoundaryMs;
@property (nonatomic) BOOL armedLoadFailed, reportOnly;
@property (nonatomic, copy) void (^seekCompletion)(void);
@property (nonatomic, copy) NSString *seekTrack;
@property (nonatomic) NSInteger seekTarget;
@property (nonatomic) BOOL seekWasPlaying;
@property (nonatomic) NSUInteger seekToken;
@property (nonatomic) BOOL active, starting, startRequested, stopping, playing, alertPending, restoreCredit, refreshPending, waitingLayer;
@property (nonatomic) BOOL ready;
@property (nonatomic, copy) NSArray *pendingFrame;
@property (nonatomic, strong) id poolObserver;
@property (nonatomic) NSUInteger generation, attempt;
@property (nonatomic) double duration, position, speed;
- (void)toggleIn:(UIWindow *)window;
- (void)refresh;
- (void)scheduleRefresh;
- (void)discardSuspension;
- (BOOL)suspensionScheduleCoversPlayback;
- (void)armSuspension;
- (void)updateSurface;
- (void)tick;
- (NSArray *)contentFor:(SGLyricsPiPSelection *)selection;
- (CMSampleBufferRef)sampleForPixel:(CVPixelBufferRef)pixel content:(NSArray *)content
    lyrics:(SGLyricsPiPLyricLayer *)lyrics ms:(NSInteger)ms immediate:(BOOL)immediate animated:(BOOL)animated CF_RETURNS_RETAINED;
@end

static SGLyricsPiPEngine *sg_engine;

static void playerTransitionEnded(void) {
    if (!sg_enabled) return;
    if (SGPlayerIsOpen()) {
        if (!sg_engine) sg_engine = [SGLyricsPiPEngine new];
        sg_engine.playerSurface = SGFirstView(SGTopController().viewIfLoaded, ^BOOL(UIView *v) {
            return SGClassIs(v.class, @"SPTNowPlayingView") ||
                SGClassIs(v.nextResponder.class, @"_TtC19NowPlaying_ViewImpl24NowPlayingViewController");
        });
    } else sg_engine.playerSurface = nil;
    [sg_engine updateSurface];
}

void SGLyricsPiPLyricsPageMoved(UIView *page) {
    if (!sg_enabled) return;
    if (page.window) {
        if (!sg_engine) sg_engine = [SGLyricsPiPEngine new];
        sg_engine.lyricsPage = page;
    } else if (page == sg_engine.lyricsPage) sg_engine.lyricsPage = nil;
    dispatch_async(dispatch_get_main_queue(), ^{ [sg_engine updateSurface]; });
}

BOOL SGLyricsPiPEnabled(void) { return sg_enabled; }
BOOL SGLyricsPiPActive(void) { return sg_engine.active; }
BOOL SGLyricsPiPStarting(void) { return sg_engine.starting; }
NSString *SGLyricsPiPMenuTitle(void) {
    return SGLyricsPiPActive() || SGLyricsPiPStarting()
        ? SGL(@"settings.lyrics.pip.menu.close", @"Close lyrics Picture in Picture")
        : SGL(@"settings.lyrics.pip.menu.open", @"Open lyrics Picture in Picture");
}
static void toggleInWindow(UIWindow *window) {
    if (!sg_enabled) {
        UIViewController *presenter = window.rootViewController ?: SGTopController();
        while (presenter.presentedViewController) presenter = presenter.presentedViewController;
        if ([presenter.transitionCoordinator animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> context) {
            dispatch_async(dispatch_get_main_queue(), ^{ toggleInWindow(window); });
        }]) return;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:SGL(@"settings.lyrics.pip.title", @"Picture in Picture lyrics")
            message:SGL(@"settings.lyrics.pip.disabled", @"Enable lyrics in Mod Settings → Picture in Picture, then restart Spotify.")
            preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.ok", @"OK") style:UIAlertActionStyleDefault handler:nil]];
        SGPresentDark(alert);
        [presenter presentViewController:alert animated:YES completion:nil];
        return;
    }
    if (!sg_engine) sg_engine = [SGLyricsPiPEngine new];
    [sg_engine toggleIn:window];
}

void SGLyricsPiPToggle(UIView *from) {
    UIWindow *window = from.window;
    if ([window conformsToProtocol:@protocol(SGLyricsPiPOverlay)]) window = [(id<SGLyricsPiPOverlay>)window lyricsPiPWindow];
    toggleInWindow(window);
}

extern NSNotificationName const SGKaraokeLookupReadyNotification;

@implementation SGLyricsPiPEngine

- (instancetype)init {
    if (!(self = [super init])) return nil;
    SGAddPlayerStateObserver(self);
    _task = UIBackgroundTaskInvalid;
    _background = [SGLyricsPiPBackground new];
    __weak SGLyricsPiPEngine *weakSelf = self;
    _background.changed = ^{ [weakSelf scheduleRefresh]; };
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    // No queued notification observer: a posting Spotify thread must never wait for main.
    [center addObserver:self selector:@selector(lyricsChanged:) name:SGKaraokeLinesKeptNotification object:nil];
    [center addObserver:self selector:@selector(lyricsChanged:) name:SGPlayerVoiceDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(lyricsChanged:) name:SGKaraokeLookupReadyNotification object:nil];
    [center addObserver:self selector:@selector(lyricsChanged:) name:SGLyricsOffsetsDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(lyricsChanged:) name:SGLyricsDidReloadNotification object:nil];
    [center addObserver:self selector:@selector(lyricsChanged:) name:SGLyricsWordTimingDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(clockAdvanced:) name:SGPlayerSilenceTrimmedNotification object:nil];
    for (NSString *name in @[SGLyricsTranslationSavedNotification, SGLyricsTranslationsDidChangeNotification,
        SGLyricsAIResultDidChangeNotification, SGLyricsLanguageDidChangeNotification])
        [center addObserver:self selector:@selector(lyricsChanged:) name:name object:nil];
    [center addObserver:self selector:@selector(foreground:) name:UIApplicationDidBecomeActiveNotification object:nil];
    [center addObserver:self selector:@selector(resign:) name:UIApplicationWillResignActiveNotification object:nil];
    [center addObserver:self selector:@selector(background:) name:UIApplicationDidEnterBackgroundNotification object:nil];
    [center addObserver:self selector:@selector(backgroundChanged:) name:NSUserDefaultsDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(backgroundChanged:) name:SGFontLibraryChangedNotification object:nil];
    [center addObserver:self selector:@selector(backgroundChanged:) name:SGNowPlayingInfoDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(backgroundChanged:) name:SGAlbumCoverChanged object:nil];
    return self;
}

- (AVSampleBufferDisplayLayer *)displayLayer { return (AVSampleBufferDisplayLayer *)self.host.layer; }

static BOOL visibleSurface(UIView *view) {
    UIWindow *window = view.window;
    if (!SGViewForegroundActive(view) || !window.isKeyWindow || window.hidden ||
        [window conformsToProtocol:@protocol(SGLyricsPiPOverlay)] ||
        !CGRectIntersectsRect(window.bounds, [view convertRect:view.bounds toView:window])) return NO;
    for (UIView *v = view; v; v = v.superview) if (v.hidden || v.alpha <= .01) return NO;
    UIViewController *top = window.rootViewController;
    while (top.presentedViewController) top = top.presentedViewController;
    return top.viewIfLoaded && !top.isBeingDismissed &&
        [view isDescendantOfView:top.viewIfLoaded];
}

- (void)updateSurface {
    UIView *surface = _lyricsPage.window ? _lyricsPage : _playerSurface;
    if (surface != _pinch.view) {
        [_pinch.view removeGestureRecognizer:_pinch];
        _startDistance = 0;
        if (surface) {
            if (!_pinch) {
                _pinch = [[UIPinchGestureRecognizer alloc] initWithTarget:self action:@selector(handlePinch:)];
                _pinch.cancelsTouchesInView = NO;
                _pinch.delaysTouchesBegan = NO;
                _pinch.delaysTouchesEnded = NO;
                _pinch.delegate = self;
            }
            [surface addGestureRecognizer:_pinch];
        }
    }
    if (_active || _starting || _stopping) return;
    BOOL eligible = sg_enabled && visibleSurface(surface) && [AVPictureInPictureController isPictureInPictureSupported];
    if (_ready && (!eligible || _window != surface.window)) [self finish];
    if (!eligible || _ready) return;
    _window = surface.window;
    _ready = YES;
    if (![self prepareIn:_window]) { [self finish]; return; }
    [self refresh];
}

static BOOL pinchThreshold(CGFloat start, CGFloat distance) {
    return start > 0 && isfinite(start) && distance >= 0 && distance / start <= .72 && start - distance >= 56;
}

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gesture {
    return sg_enabled && !_starting && !_active && !_stopping && gesture.view == _pinch.view &&
        visibleSurface(gesture.view);
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return YES;
}

- (void)handlePinch:(UIPinchGestureRecognizer *)pinch {
    if ((pinch.state != UIGestureRecognizerStateBegan && pinch.state != UIGestureRecognizerStateChanged) ||
        pinch.numberOfTouches != 2 || ![self gestureRecognizerShouldBegin:pinch]) { _startDistance = 0; return; }
    UIView *view = pinch.view;
    CGPoint a = [pinch locationOfTouch:0 inView:view], b = [pinch locationOfTouch:1 inView:view];
    for (NSUInteger i = 0; i < 2; i++) {
        CGPoint point = [view convertPoint:i ? b : a toView:view.window];
        UIView *hit = [view.window hitTest:point withEvent:nil];
        while (hit && hit != view && ![hit conformsToProtocol:@protocol(SGLyricsPiPPinchExcluded)])
            hit = hit.superview;
        if (hit != view) { _startDistance = 0; return; }
    }
    CGFloat distance = hypot(a.x - b.x, a.y - b.y);
    if (pinch.state == UIGestureRecognizerStateBegan) _startDistance = pinch.scale > 0 ? distance / pinch.scale : distance;
    if (!pinchThreshold(_startDistance, distance)) return;
    _startDistance = 0;
    [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
    SGLyricsPiPToggle(view);
}

- (void)announce {
    [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsPiPDidChangeNotification object:nil];
}

- (void)showFailure {
    if (!_alertPending || UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return;
    UIViewController *presenter = _window.rootViewController;
    while (presenter.presentedViewController) presenter = presenter.presentedViewController;
    if (!presenter || presenter.isBeingDismissed) return;
    _alertPending = NO;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:SGL(@"settings.lyrics.pip.title", @"Picture in Picture lyrics")
        message:SGL(@"settings.lyrics.pip.failed", @"Picture in Picture could not start. This device or Spotify's current playback session may not support it. Keep Spotify in front and try again.")
        preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.ok", @"OK") style:UIAlertActionStyleDefault handler:nil]];
    SGPresentDark(alert);
    [presenter presentViewController:alert animated:YES completion:nil];
}

- (void)fail:(NSString *)reason {
    SGLog(@"lyrics PiP: %@", reason);
    BOOL silent = _ready;
    _stopping = YES;
    [_pip stopPictureInPicture];
    [self finish];
    if (silent) return;
    _alertPending = YES;
    [self showFailure];
}

- (void)finish {
    [self completeSeek];
    [self discardSuspension];
    _ready = NO;
    _attempt++;
    _generation++;
    _refreshPending = NO;
    _reportOnly = NO;
    _armedMetadata = nil;
    _armedStartMs = NSIntegerMin;
    _armedBoundaryMs = NSIntegerMax;
    _armedLoadFailed = NO;
    [self cancelFrame];
    _starting = NO;
    _startRequested = NO;
    _stopping = NO;
    _active = NO;
    [_timer invalidate];
    _timer = nil;
    [self.displayLayer flushAndRemoveImage];
    if (_timebase) CMTimebaseSetRate(_timebase, 0);
    [_host removeFromSuperview];
    _shown = nil;
    _shownStyle = nil;
    _style = nil;
    _sourceLines = nil;
    _preparedLines = nil;
    _timeline = nil;
    _staticKey = _lyricKey = _shownLyricKey = nil;
    _staticPixels = nil;
    _lyricLayer = nil;
    _pendingLines = nil;
    _track = nil;
    _artworkTrack = nil;
    [_background invalidate];
    // A cancelled start may still deliver callbacks. Give the next attempt its own controller
    // identity so an old didStart/didStop can never start or tear down the new session.
    [_pip removeObserver:self forKeyPath:@"pictureInPicturePossible" context:kPossibleContext];
    _pip.contentSource = nil;
    _pip = nil;
    if (_pool) { CVPixelBufferPoolRelease(_pool); _pool = NULL; }
    [self announce];
}

- (BOOL)prepareIn:(UIWindow *)window {
    if (!_host) {
        _host = [[SGLyricsPiPHost alloc] initWithFrame:CGRectZero];
        _host.userInteractionEnabled = NO;
        _host.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        _host.translatesAutoresizingMaskIntoConstraints = NO;
        [NSLayoutConstraint activateConstraints:@[
            [_host.widthAnchor constraintEqualToConstant:160], [_host.heightAnchor constraintEqualToConstant:90]
        ]];
        self.displayLayer.videoGravity = AVLayerVideoGravityResizeAspect;
        OSStatus status = CMTimebaseCreateWithSourceClock(kCFAllocatorDefault, CMClockGetHostTimeClock(), &_timebase);
        if (status != noErr) return NO;
        self.displayLayer.controlTimebase = _timebase;
    }
    if (!_timebase) return NO;
    if (!_pip) {
        AVPictureInPictureControllerContentSource *source = [[AVPictureInPictureControllerContentSource alloc]
            initWithSampleBufferDisplayLayer:self.displayLayer playbackDelegate:self];
        _pip = [[AVPictureInPictureController alloc] initWithContentSource:source];
        _pip.delegate = self;
        _pip.canStartPictureInPictureAutomaticallyFromInline = NO;
        [_pip addObserver:self forKeyPath:@"pictureInPicturePossible" options:NSKeyValueObservingOptionNew context:kPossibleContext];
    }
    if (!_pip) return NO;
    [self prepareStyle];
    if (![self preparePool:_style.raster]) return NO;
    _host.alpha = _ready ? 0 : 1;
    [window addSubview:_host];
    [NSLayoutConstraint activateConstraints:@[
        [_host.leadingAnchor constraintEqualToAnchor:window.safeAreaLayoutGuide.leadingAnchor constant:12],
        [_host.bottomAnchor constraintEqualToAnchor:window.safeAreaLayoutGuide.bottomAnchor constant:-64]
    ]];
    [window layoutIfNeeded];
    return YES;
}

- (BOOL)preparePool:(CGSize)size {
    if (_pool && CGSizeEqualToSize(size, _raster)) return YES;
    [self resetFrames];
    if (_pool) { CVPixelBufferPoolRelease(_pool); _pool = NULL; }
    _raster = size;
    for (NSLayoutConstraint *constraint in _host.constraints) {
        if (constraint.firstAttribute == NSLayoutAttributeWidth) constraint.constant = 160;
        if (constraint.firstAttribute == NSLayoutAttributeHeight) constraint.constant = 160 * size.height / size.width;
    }
    {
        NSDictionary *attributes = @{(__bridge NSString *)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA),
            (__bridge NSString *)kCVPixelBufferWidthKey: @(size.width),
            (__bridge NSString *)kCVPixelBufferHeightKey: @(size.height),
            (__bridge NSString *)kCVPixelBufferCGImageCompatibilityKey: @YES,
            (__bridge NSString *)kCVPixelBufferCGBitmapContextCompatibilityKey: @YES,
            (__bridge NSString *)kCVPixelBufferIOSurfacePropertiesKey: @{}};
        if (CVPixelBufferPoolCreate(kCFAllocatorDefault, NULL, (__bridge CFDictionaryRef)attributes, &_pool) != kCVReturnSuccess) return NO;
    }
    return YES;
}

- (void)toggleIn:(UIWindow *)window {
    if (_active) {
        _stopping = YES;
        [self discardSuspension];
        [_timer invalidate];
        _timer = nil;
        [_pip stopPictureInPicture];
        return;
    }
    if (_starting) {
        _stopping = YES;
        [_pip stopPictureInPicture];
        [self finish];
        [self updateSurface];
        return;
    }
    if (_ready && window != _window) [self finish];
    BOOL prepared = _ready;
    _ready = NO;
    _window = window;
    if (![AVPictureInPictureController isPictureInPictureSupported]) {
        [self fail:@"PiP is not supported on this device"];
        return;
    }
    if (!_window) {
        [self fail:@"no source window"];
        return;
    }
    if (UIApplication.sharedApplication.applicationState != UIApplicationStateActive) {
        [self fail:@"Spotify is not in the foreground"];
        return;
    }
    if (!prepared && ![self prepareIn:_window]) { [self fail:@"could not prepare the display layer or pixel buffer pool"]; return; }
    _host.alpha = 1;
    _starting = YES;
    _startRequested = NO;
    _alertPending = NO;
    _restoreCredit = NO;
    NSUInteger attempt = ++_attempt;
    [self announce];
    [self refresh]; // enqueue a real first image before asking whether PiP is possible
    [self startIfPossible];
    __weak SGLyricsPiPEngine *weakSelf = self;
    // A bounded readiness/start deadline, not a repeating render timer.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 8 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        SGLyricsPiPEngine *engine = weakSelf;
        if (engine.starting && engine.attempt == attempt) [engine fail:@"timed out waiting for PiP under Spotify's audio session"];
    });
}

- (void)startIfPossible {
    if (!_starting || _startRequested || !_shown || !_pip.isPictureInPicturePossible ||
        UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return;
    _startRequested = YES;
    [_pip startPictureInPicture];
}

- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context != kPossibleContext) { [super observeValueForKeyPath:path ofObject:object change:change context:context]; return; }
    dispatch_async(dispatch_get_main_queue(), ^{ [self startIfPossible]; });
}

- (void)lyricsChanged:(NSNotification *)note {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!note.object || [note.object isEqual:self.track]) {
            [self discardSuspension];
            self.linesDirty = YES;
            self.pendingLines = nil;
            [self scheduleRefresh];
        }
    });
}

- (void)foreground:(NSNotification *)note {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self discardSuspension];
        [self showFailure];
        [self showRestoredCredit];
        [self updateSurface];
        [self scheduleRefresh];
    });
}

- (void)resign:(NSNotification *)note {
    if (_ready) [self finish];
}

- (NSArray *)currentLinePreferences {
    return @[SGLyricsGeminiLanguage(), @([NSUserDefaults.standardUserDefaults integerForKey:SGKeyLyricsPronunciationNotation]),
             @(SGFlag(@"spotifyglass.redesign.lyricsTranslation", NO)), @(SGFlag(@"spotifyglass.redesign.lyricsPronunciation", NO)),
             @(SGFlag(SGKeyLyricsSimulateWords, NO))];
}

// Defaults notifications include unrelated Spotify writes. Compare the inputs only
// on those notifications, never on a playback tick or late-artwork callback.
static NSArray *stylePreferences(void) {
    static NSArray *keys;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSMutableArray *all = [@[SGKeyPiPLayout, SGKeyPiPAlignment, SGKeyPiPVerticalPosition, SGKeyPiPInfo, SGKeyPiPFont, SGKeyAppFont,
            SGKeyAppFontFile, SGKeyAppFontFiles, SGKeyAppFontName, SGKeyAppFontFamily, SGKeyAppFontLibrary] mutableCopy];
        for (NSUInteger i = 0; i < 3; i++)
            for (NSString *field in @[@"size", @"weight"]) [all addObject:SGLyricsPiPRoleKey(i, field)];
        for (NSString *field in @[@"mode", @"darkness", @"blur", @"color"])
            [all addObject:[SGKeyLyricsPiPBackground stringByAppendingFormat:@".%@", field]];
        keys = [all copy];
    });
    NSMutableArray *values = [NSMutableArray arrayWithCapacity:keys.count];
    for (NSString *key in keys) [values addObject:[NSUserDefaults.standardUserDefaults objectForKey:key] ?: NSNull.null];
    return values;
}

- (void)backgroundChanged:(NSNotification *)note {
    if ([note.name isEqual:SGAlbumCoverChanged] && [note.userInfo[SGAlbumCoverChangeKindKey] isEqual:SGAlbumCoverChangeKeys]) return;
    if ([note.name isEqual:NSUserDefaultsDidChangeNotification]) {
        if (atomic_exchange(&_defaultsPending, true)) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            atomic_store(&self->_defaultsPending, false);
            if (!self.active && !self.starting && !self.ready) return;
            BOOL styleChanged = ![self->_stylePreferences isEqual:stylePreferences()];
            if (styleChanged) self.style = nil;
            BOOL linesChanged = ![self.linePreferences isEqual:[self currentLinePreferences]];
            if (linesChanged) {
                self.linesDirty = YES;
                self.pendingLines = nil;
            }
            BOOL delayChanged = SGKaraokeDelayMs() != self.armedDelayMs;
            if (!styleChanged && !linesChanged && !delayChanged) return;
            [self discardSuspension];
            [self scheduleRefresh];
        });
        return;
    }
    // Settings and late artwork must update a paused frame without a polling render timer.
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!self.active && !self.starting && !self.ready) return;
        if ([note.name isEqual:SGAlbumCoverChanged] && note.object && ![note.object isEqual:SGShownTrackNow().albumURI]) return;
        if ([note.name isEqual:SGFontLibraryChangedNotification]) {
            NSString *identifier = note.userInfo[@"identifier"];
            if (![self->_fontIdentifier isEqual:identifier]) return;
            // Custom notifications are registration changes only. Catalog downloads
            // also announce progress, before their registered family changes.
            if (![identifier isEqual:@"custom"] &&
                [self.style.font isEqual:(SGFontLibraryRegisteredFamily(identifier) ?: @"system")]) return;
            self.shownStyle = nil;
            self.style = nil;
            [self discardSuspension];
        }
        [self scheduleRefresh];
    });
}

- (void)background:(NSNotification *)note {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.ready) { [self finish]; return; }
        if (self.starting && !self.startRequested) [self fail:@"left the foreground before PiP was ready"];
        [self armSuspension];
    });
}

- (void)playerStateDidChange:(SPTPlayerState *)state { [self scheduleRefresh]; }
- (void)playerStateDidReport:(SPTPlayerState *)state { [self scheduleReportRefresh]; }
- (void)clockAdvanced:(NSNotification *)note { [self scheduleReportRefresh]; }

- (NSArray<NSString *> *)metadataSnapshotForTrack:(NSString *)artworkTrack {
    if (SGPlayerVoice()) return @[SGL(@"settings.dj.section", @"DJ"), @"", @"", @"", @""];
    SGShownTrack *metadata = SGShownTrackNow();
    BOOL current = metadata.current && [metadata.uri isEqual:artworkTrack];
    return @[current ? metadata.title ?: @"" : @"",
             current ? metadata.artist ?: @"" : @"",
             current ? metadata.artworkURL.absoluteString ?: @"" : @"",
             current ? metadata.albumURI ?: @"" : @"",
             _track.length ? SGLyricsCreditFor(_track) ?: @"" : @""];
}

- (BOOL)reportUnchanged {
    if ((!_active && !_starting) || _seekCompletion || !_shown || !_style || _pendingLines || _linesDirty ||
        _waitingLayer || _poolObserver || !_timebase) return NO;
    if (self.displayLayer.status == AVQueuedSampleBufferRenderingStatusFailed) return NO;
    BOOL voice = SGPlayerVoice();
    NSString *track = voice ? nil : SGKaraokePlayingTrack();
    SPTPlayerState *state = [(id<SPTPlayer>)SGKaraokePlayer() state];
    NSString *artworkTrack = SGURIString(state.track.URI);
    if ((_track || track) && ![_track isEqualToString:track]) return NO;
    if ((_artworkTrack || artworkTrack) && ![_artworkTrack isEqualToString:artworkTrack]) return NO;
    NSArray<SGKaraokeLine *> *lines = track.length ? SGKaraokeLinesForTrack(track) : nil;
    if (lines != _sourceLines) return NO;
    if (!voice && !lines.count && SGLyricsLoadFailed(track) != _armedLoadFailed) return NO;
    if (![_armedMetadata isEqualToArray:[self metadataSnapshotForTrack:artworkTrack]]) return NO;
    BOOL playing = state && state.isPlaying && !state.isPaused && !state.isLoading;
    if (voice) return _playing == playing && _speed == 0;
    double duration = isfinite(state.duration) && state.duration > 0 ? state.duration : 0;
    double speed = isfinite(state.playbackSpeed) && state.playbackSpeed > 0 ? state.playbackSpeed : 1;
    if (playing != _playing || duration != _duration || speed != _speed) return NO;
    NSInteger delayMs = SGKaraokeDelayMs();
    if (delayMs != _armedDelayMs) return NO;
    NSInteger positionMs = SGKaraokePositionMs();
    double position = MAX(0, positionMs) / 1000.0;
    if (!playing) return position == _position;
    double clock = CMTimeGetSeconds(CMTimebaseGetTime(_timebase));
    if (!isfinite(clock) || fabs(clock - position) > kPiPClockDriftSeconds + kPiPClockDriftEpsilonSeconds) return NO;
    if (_suspensionArmed) {
        BOOL queued = _queued;
        if ([self suspensionScheduleCoversPlayback]) return YES;
        if (queued) return NO;
    }
    NSInteger lyricsMs = positionMs - delayMs;
    if (lyricsMs < _armedStartMs) return NO;
    if (_armedBoundaryMs != NSIntegerMax) {
        if (lyricsMs >= _armedBoundaryMs) return NO;
        if (_active && (!_timer || !_timer.valid || clock * 1000.0 - delayMs >= _armedBoundaryMs)) return NO;
    }
    return YES;
}

- (void)enqueueScheduledRefresh {
    _refreshPending = YES;
    NSUInteger generation = _generation;
    // Karaoke's observer may run after ours; read its track/clock after all observers have seen the report.
    dispatch_async(dispatch_get_main_queue(), ^{
        if (generation == self.generation && self.refreshPending) {
            BOOL reportOnly = self.reportOnly;
            self.refreshPending = NO;
            self.reportOnly = NO;
            if (reportOnly && [self reportUnchanged]) return;
            [self refresh];
        }
    });
}

- (void)scheduleRefresh {
    if (!_active && !_starting && !_ready) return;
    _reportOnly = NO;
    if (_refreshPending) return;
    [self enqueueScheduledRefresh];
}

- (void)scheduleReportRefresh {
    if ((!_active && !_starting) || _refreshPending) return;
    _reportOnly = YES;
    [self enqueueScheduledRefresh];
}

- (void)resetFrames {
    [self discardSuspension];
    [_timer invalidate];
    _timer = nil;
    _staticPixels = nil;
    _lyricLayer = nil;
    _lyricKey = nil;
    _generation++;
    _refreshPending = NO;
    _reportOnly = NO;
    [self cancelFrame];
    _shown = nil;
    [self.displayLayer flushAndRemoveImage];
}

- (void)prepareStyle {
    if (_style) return;
    _staticPixels = nil;
    _lyricKey = nil;
    _stylePreferences = stylePreferences();
    _style = SGLyricsPiPReadStyle();
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSString *font = [defaults stringForKey:SGKeyPiPFont] ?: @"app";
    _fontIdentifier = nil;
    if ([font hasPrefix:@"library:"]) _fontIdentifier = [font substringFromIndex:8];
    else if ([font isEqual:@"custom"]) _fontIdentifier = font;
    else if ([font isEqual:@"app"]) {
        if (SGAppFontChosen() == SGAppFontCustom) _fontIdentifier = @"custom";
        else if (SGAppFontChosen() == SGAppFontLibrary) _fontIdentifier = [defaults stringForKey:SGKeyAppFontLibrary];
    }
    _styleIdentity = _style.identity;
    _backdrop = SGLyricsPiPReadBackground();
    _backdropIdentity = @[SGLyricsBackgroundIdentity(_backdrop), [NSValue valueWithCGSize:_style.raster]];
}

- (void)refresh {
    if ((!_active && !_starting && !_ready) || _stopping) return;
    [self prepareStyle];
    if (![self preparePool:_style.raster]) { [self fail:@"could not resize pixel buffer pool"]; return; }
    if (self.displayLayer.status == AVQueuedSampleBufferRenderingStatusFailed) {
        [self fail:[NSString stringWithFormat:@"display layer failed: %@", self.displayLayer.error]];
        return;
    }
    BOOL voice = SGPlayerVoice();
    NSString *track = voice ? nil : SGKaraokePlayingTrack();
    SPTPlayerState *state = [(id<SPTPlayer>)SGKaraokePlayer() state];
    NSString *artworkTrack = SGURIString(state.track.URI);
    NSInteger positionMs = voice ? 0 : SGKaraokePositionMs();
    double position = MAX(0, positionMs) / 1000.0;
    BOOL changedTrack = ![_track isEqualToString:track] && (_track || track);
    changedTrack |= ![_artworkTrack isEqualToString:artworkTrack] && (_artworkTrack || artworkTrack);
    if (_seekCompletion && (voice || ![_seekTrack isEqual:artworkTrack])) [self completeSeek];
    BOOL seekArrived = _seekCompletion && !state.isLoading && fabs(position - _seekTarget / 1000.0) <= .75;
    // Spotify reports loading/not-playing while an asynchronous seek is in flight. That is not
    // a user pause. Keep the pre-seek clock rate until a report lands or a real play/pause arrives.
    BOOL seeking = _seekCompletion != nil;
    if (seeking && !seekArrived) position = _position;
    double clock = CMTimeGetSeconds(CMTimebaseGetTime(_timebase));
    // Position-only reports include scrubs. A discontinuity retires the previous track/seek's image.
    BOOL jumped = !isfinite(clock) || fabs(clock - position) > 0.25;
    if (changedTrack || jumped) [self resetFrames];
    BOOL playing = seeking ? _seekWasPlaying : state && state.isPlaying && !state.isPaused && !state.isLoading;
    double duration = !voice && isfinite(state.duration) && state.duration > 0 ? state.duration : 0;
    double speed = voice ? 0 : isfinite(state.playbackSpeed) && state.playbackSpeed > 0 ? state.playbackSpeed : 1;
    BOOL playbackChanged = changedTrack || jumped || playing != _playing || duration != _duration || speed != _speed;
    if (playbackChanged || fabs(clock - position) > kPiPClockDriftSeconds + kPiPClockDriftEpsilonSeconds ||
        _armedDelayMs != SGKaraokeDelayMs()) [self discardSuspension];
    _track = [track copy];
    _artworkTrack = [artworkTrack copy];
    [_background refreshForTrack:artworkTrack size:_style.raster background:_backdrop identity:_backdropIdentity];
    _position = position;
    _duration = duration;
    _playing = playing;
    _speed = speed;
    CMTimebaseSetTime(_timebase, CMTimeMakeWithSeconds(position, 1000));
    CMTimebaseSetRate(_timebase, _playing ? _speed : 0);
    if (seekArrived) [self completeSeek];
    if (playbackChanged || !_duration) [_pip invalidatePlaybackState];
    [_timer invalidate];
    _timer = nil;
    if (!_ready && track.length && !SGKaraokeLinesForTrack(track)) SGKaraokeRequestLyrics(track);
    NSArray<SGKaraokeLine *> *lines = track.length ? SGKaraokeLinesForTrack(track) : nil;
    if (changedTrack || _linesDirty || _sourceLines != lines) {
        [self discardSuspension];
        _timeline = nil;
        _linePreferences = [self currentLinePreferences];
        _linesDirty = NO;
        _sourceLines = lines;
        if (changedTrack) _preparedLines = nil;
        NSMutableArray *copies = [NSMutableArray arrayWithCapacity:lines.count];
        for (SGKaraokeLine *line in lines) [copies addObject:[line copy]];
        _pendingLines = copies;
        NSString *lyricsTrack = SGKaraokeLinesTrack(track);
        if (track.length && copies.count) {
            NSString *language = SGLyricsGeminiLanguage();
            __weak SGLyricsPiPEngine *weakSelf = self;
            SGLyricsLoadTranslation(lyricsTrack, language, copies, ^BOOL {
                SGLyricsPiPEngine *engine = weakSelf;
                return engine && (engine.active || engine.starting || engine.ready) && [engine.track isEqual:track]
                    && engine.sourceLines == lines && engine.pendingLines == copies
                    && [language isEqual:SGLyricsGeminiLanguage()];
            }, ^{
                SGLyricsPiPEngine *engine = weakSelf;
                [engine discardSuspension];
                engine->_timeline = nil;
                engine.preparedLines = copies;
                engine.pendingLines = nil;
                [engine scheduleRefresh];
            });
        }
        NSString *notation = [NSString stringWithFormat:@"%ld", (long)[NSUserDefaults.standardUserDefaults integerForKey:SGKeyLyricsPronunciationNotation]];
        NSDictionary *saved = track.length && copies.count ? SGLyricsAIValues(@"pronunciation", lyricsTrack, notation) : nil;
        for (SGKaraokeLine *line in copies) {
            if (line.pronunciation && !line.pronunciationMade) continue;
            NSString *text = SGKaraokeLineValue(saved, line);
            SGKaraokeLine *spoken = nil;
            if (text.length) {
                SGKaraokeWord *word = [SGKaraokeWord new]; word.text = text;
                spoken = [SGKaraokeLine new]; spoken.words = @[word];
            }
            line.pronunciation = spoken;
        }
        if (!track.length || !copies.count) {
            _preparedLines = lines ? copies : nil;
            _pendingLines = nil;
        }
    }
    // A refresh never exposes the unfinished copies. Same-track frames keep their
    // prepared supplements; a new track waits for its first ordered store read.
    if (_pendingLines && !_preparedLines) {
        [self armSuspension];
        return;
    }
    // The lyrics views apply language defaults once per song to these shared switches.
    // They are also the current manual choice: reapplying a rule here on open/reopen would
    // undo that choice. Read the effective switches, including a queued next-song update,
    // without owning a second rule ledger or changing preferences.
    if (!_timeline) _timeline = [[SGLyricsPiPTimeline alloc] initWithLines:_preparedLines
        simulate:SGFlag(SGKeyLyricsSimulateWords, NO)
        pronunciation:SGFlag(@"spotifyglass.redesign.lyricsPronunciation", NO)
        translation:SGFlag(@"spotifyglass.redesign.lyricsTranslation", NO)];
    NSInteger delayMs = SGKaraokeDelayMs();
    NSInteger lyricsMs = positionMs - delayMs;
    NSArray *meta = [self metadataSnapshotForTrack:artworkTrack];
    if ((_suspensionArmed || _keptAlive) && (!_background.image || _shownBackgroundRevision != _background.revision ||
        ![_armedMetadata isEqual:meta])) [self discardSuspension];
    if (_suspensionArmed && [self suspensionScheduleCoversPlayback]) return;
    SGLyricsPiPSelection *selection = [_timeline selectionAt:lyricsMs];
    _armedDelayMs = delayMs;
    _armedStartMs = selection.startMs;
    _armedBoundaryMs = selection.boundaryMs;
    _animated = _active && _playing && !_seekCompletion && selection.animated;
    _frameMs = lyricsMs;
    if (_active && _playing && !_seekCompletion && (_animated || _armedBoundaryMs != NSIntegerMax)) {
        __weak SGLyricsPiPEngine *weakSelf = self;
        NSTimeInterval seconds = _animated ? kSweepInterval : (_armedBoundaryMs - lyricsMs) / (1000.0 * _speed);
        _timer = [NSTimer timerWithTimeInterval:seconds repeats:_animated block:^(NSTimer *timer) {
            if (timer == weakSelf.timer) [weakSelf tick];
        }];
        [NSRunLoop.mainRunLoop addTimer:_timer forMode:NSRunLoopCommonModes];
    }
    _armedMetadata = meta;
    NSArray *content = [self contentFor:selection];
    _staticKey = @[_track ?: @"", _artworkTrack ?: @"", _styleIdentity, content[2], meta[0], meta[1], @(_background.revision)];
    NSArray *key = @[_styleIdentity, content[0], content[1], [selection renderIdentityAnimated:_animated]];
    if (![_lyricKey isEqual:key]) {
        _lyricKey = key;
        _lyricLayer = [[SGLyricsPiPLyricLayer alloc] initWithContent:content voices:selection.voices style:_style];
    }
    if (_background.image && (![_shown isEqualToArray:content] || _shownBackgroundRevision != _background.revision ||
        ![_shownStyle isEqual:_styleIdentity] || ![_shownLyricKey isEqual:key] || _animated != _shownAnimated)) {
        _pendingFrame = content;
        if (!_waitingLayer && !_poolObserver) [self enqueue:content generation:_generation];
    } else [self cancelFrame];
    [self startIfPossible];
    [self armSuspension];
}

- (void)tick {
    if (!_active || !_playing || _seekCompletion || _stopping || _queued) return;
    if (!_animated) { [self scheduleRefresh]; return; }
    NSInteger ms = SGKaraokePositionMs() - _armedDelayMs;
    if (ms < _armedStartMs || ms >= _armedBoundaryMs) { [self scheduleRefresh]; return; }
    if (_suspensionArmed && [self suspensionScheduleCoversPlayback]) return;
    if (!_shown || !_background.image || !_style || _refreshPending || _waitingLayer || _poolObserver || ms == _frameMs) return;
    _frameMs = ms;
    _pendingFrame = _shown;
    [self enqueue:_shown generation:_generation];
}

- (NSArray *)contentFor:(SGLyricsPiPSelection *)selection {
    NSString *current = selection.current, *next = selection.next;
    SGLyricsPiPTextKind kind = selection.kind;
    BOOL loadFailed = NO;
    if (SGPlayerVoice()) {
        current = SGL(@"settings.dj.section", @"DJ");
    } else if (kind == SGLyricsPiPTextNoLyrics) {
        loadFailed = SGLyricsLoadFailed(_track);
        current = loadFailed ? SGL(@"settings.lyrics.load_failed", @"Couldn't load lyrics · Retry")
            : SGL(@"settings.lyrics.pip.no_lyrics", @"No lyrics available");
        if (loadFailed) next = SGL(@"settings.lyrics.pip.open_retry", @"Open Spotify to retry");
    } else if (kind == SGLyricsPiPTextInstrumental) {
        current = SGL(@"settings.lyrics.pip.instrumental", @"Instrumental");
    } else if (kind == SGLyricsPiPTextUntimed) {
        next = SGL(@"settings.lyrics.pip.untimed", @"These lyrics are not synced");
    }
    _armedLoadFailed = loadFailed;
    // Always credit every provider, a stronger rule than SGLyricsCreditRequired: full Spicy
    // maker/uploader attribution even with Show source off. Linked again on return from PiP.
    SGLyricsPiPVoice *lead = selection.voices.firstObject;
    return @[current ?: @"", next ?: @"", _armedMetadata[4], lead.pronunciation ?: @"", lead.translation ?: @"",
        _armedMetadata[0], _armedMetadata[1]];
}

// A layer that is not ready, or a full pool, would otherwise drop the frame with nothing left to
// show it: a start waits on _shown, and a paused engine has no repeating refresh.
- (void)cancelFrame {
    if (_waitingLayer) [self.displayLayer stopRequestingMediaData];
    _waitingLayer = NO;
    if (_poolObserver) [NSNotificationCenter.defaultCenter removeObserver:_poolObserver];
    _poolObserver = nil;
    _pendingFrame = nil;
}

- (void)retryFrame:(NSUInteger)generation {
    if (generation != _generation || !_pendingFrame) return;
    NSArray *content = _pendingFrame;
    [self cancelFrame];
    _pendingFrame = content;
    [self enqueue:content generation:generation];
    [self startIfPossible];
    if (_suspensionArmed && !_pendingFrame) [self suspensionScheduleCoversPlayback];
}

- (void)enqueue:(NSArray<NSString *> *)content generation:(NSUInteger)generation {
    AVSampleBufferDisplayLayer *layer = self.displayLayer;
    __weak SGLyricsPiPEngine *weakSelf = self;
    if (!layer.readyForMoreMediaData) {
        _waitingLayer = YES;
        [layer requestMediaDataWhenReadyOnQueue:dispatch_get_main_queue() usingBlock:^{
            if (weakSelf.waitingLayer && layer.readyForMoreMediaData) [weakSelf retryFrame:generation];
        }];
        return;
    }
    CVPixelBufferRef pixel = NULL;
    // The allocation threshold is a hard bound even if the system retains enqueued frames.
    NSDictionary *aux = @{(__bridge NSString *)kCVPixelBufferPoolAllocationThresholdKey: @3};
    // Register before allocating: the buffer can be released on another thread as allocation returns.
    _poolObserver = [NSNotificationCenter.defaultCenter addObserverForName:(__bridge NSString *)kCVPixelBufferPoolFreeBufferNotification
        object:(__bridge id)_pool queue:nil usingBlock:^(NSNotification *note) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (weakSelf.poolObserver) [weakSelf retryFrame:generation];
            });
        }];
    CVReturn result = CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(kCFAllocatorDefault, _pool,
                                                                          (__bridge CFDictionaryRef)aux, &pixel);
    if (result == kCVReturnWouldExceedAllocationThreshold) return;
    [self cancelFrame];
    if (result != kCVReturnSuccess) { [self fail:@"pixel buffer allocation failed"]; return; }
    CMSampleBufferRef sample = [self sampleForPixel:pixel content:content lyrics:_lyricLayer ms:_frameMs
        immediate:YES animated:_animated];
    CVPixelBufferRelease(pixel);
    if (!sample) { [self fail:@"sample buffer creation failed"]; return; }
    if (generation == _generation && (_active || _starting || _ready)) {
        [layer enqueueSampleBuffer:sample];
        _shown = content;
        _shownStyle = _styleIdentity;
        _shownLyricKey = _lyricKey;
        _shownAnimated = _animated;
        _shownBackgroundRevision = _background.revision;
    }
    CFRelease(sample);
}

- (CMSampleBufferRef)sampleForPixel:(CVPixelBufferRef)pixel content:(NSArray *)content
    lyrics:(SGLyricsPiPLyricLayer *)lyrics ms:(NSInteger)ms immediate:(BOOL)immediate animated:(BOOL)animated {
    if (CVPixelBufferLockBaseAddress(pixel, 0) != kCVReturnSuccess) {
        SGLog(@"lyrics PiP: pixel buffer lock failed");
        return NULL;
    }
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(CVPixelBufferGetBaseAddress(pixel), _raster.width,
        _raster.height, 8, CVPixelBufferGetBytesPerRow(pixel), space,
        kCGBitmapByteOrder32Little | kCGImageAlphaPremultipliedFirst);
    CGColorSpaceRelease(space);
    if (context) {
        if (![_staticPixels restoreIn:context key:_staticKey cover:_background.cover]) {
            SGLyricsPiPDrawStaticFrame(context, content, _style, _background.image.CGImage, _background.cover.CGImage);
            _staticPixels = [SGPiPStaticPixels new];
            [_staticPixels store:context key:_staticKey cover:_background.cover];
        }
        [lyrics drawIn:context lyricsMs:ms animated:animated];
        CGContextRelease(context);
    }
    CVPixelBufferUnlockBaseAddress(pixel, 0);
    if (!context) { SGLog(@"lyrics PiP: bitmap context creation failed"); return NULL; }
    CMVideoFormatDescriptionRef format = NULL;
    CMSampleBufferRef sample = NULL;
    OSStatus status = CMVideoFormatDescriptionCreateForImageBuffer(kCFAllocatorDefault, pixel, &format);
    CMSampleTimingInfo timing = {kCMTimeInvalid, CMTimeMake(ms + _armedDelayMs, 1000), kCMTimeInvalid};
    if (status == noErr) status = CMSampleBufferCreateReadyWithImageBuffer(kCFAllocatorDefault, pixel, format, &timing, &sample);
    if (format) CFRelease(format);
    if (status != noErr || !sample) return NULL;
    if (immediate) {
        CFArrayRef attachments = CMSampleBufferGetSampleAttachmentsArray(sample, true);
        CFMutableDictionaryRef attachment = (CFMutableDictionaryRef)CFArrayGetValueAtIndex(attachments, 0);
        CFDictionarySetValue(attachment, kCMSampleAttachmentKey_DisplayImmediately, kCFBooleanTrue);
    }
    return sample;
}

- (void)endTask {
    if (_task == UIBackgroundTaskInvalid) return;
    UIBackgroundTaskIdentifier task = _task;
    _task = UIBackgroundTaskInvalid;
    [UIApplication.sharedApplication endBackgroundTask:task];
}

- (void)discardSuspension {
    _suspensionArmed = NO;
    _keptAlive = NO;
    [self endTask];
    if (!_queued) return;
    _queued = NO;
    [self.displayLayer flush];
    _shown = nil;
}

- (void)queueSuspensionFrames {
    if (!_suspensionArmed || _queued || (!_active && !_starting) || _stopping || !_playing || _seekCompletion ||
        UIApplication.sharedApplication.applicationState != UIApplicationStateBackground ||
        _pendingLines || _pendingFrame || !_shown || !_staticPixels.bytes.length || !_timeline ||
        !_background.image || !_style || !_speed) return;
    NSInteger ms = CMTimeConvertScale(CMTimebaseGetTime(_timebase), 1000, kCMTimeRoundingMethod_Default).value - _armedDelayMs;
    NSInteger end = ms + kSuspensionHorizonMs;
    if (_duration > 0) end = MIN(end, (NSInteger)(_duration * 1000) - _armedDelayMs);
    NSUInteger limit = MIN(kQueuedFrameLimit, kQueuedByteLimit / _staticPixels.bytes.length);
    NSArray *changes = [_timeline changesFrom:ms through:end limit:limit];
    NSUInteger remaining = kQueuedByteLimit;
    CFDictionaryRef attributes = CVPixelBufferPoolGetPixelBufferAttributes(_pool);
    // Don't borrow from the live three-buffer pool. AVKit retains future samples until their PTS.
    for (SGLyricsPiPSelection *change in changes) @autoreleasepool {
        CVPixelBufferRef pixel = NULL;
        if (CVPixelBufferCreate(NULL, _raster.width, _raster.height, kCVPixelFormatType_32BGRA,
            attributes, &pixel) != kCVReturnSuccess) break;
        size_t bytes = CVPixelBufferGetDataSize(pixel);
        if (!bytes || bytes > remaining) { CVPixelBufferRelease(pixel); break; }
        remaining -= bytes;
        NSArray *content = [self contentFor:change];
        SGLyricsPiPLyricLayer *lyrics = [[SGLyricsPiPLyricLayer alloc] initWithContent:content voices:change.voices style:_style];
        CMSampleBufferRef sample = [self sampleForPixel:pixel content:content lyrics:lyrics ms:change.positionMs
            immediate:!_queued animated:NO];
        CVPixelBufferRelease(pixel);
        if (!sample) break;
        if (!_queued) {
            [self cancelFrame];
            [_timer invalidate];
            _timer = nil;
            [self.displayLayer flush];
            _queued = YES;
        }
        [self.displayLayer enqueueSampleBuffer:sample];
        _queueBoundaryMs = change.boundaryMs;
        CFRelease(sample);
    }
    _queueStart = _lastUpdate = NSProcessInfo.processInfo.systemUptime;
}

- (BOOL)suspensionScheduleCoversPlayback {
    NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
    if (!_queued) {
        if (now - _lastTimeCheck >= 1) {
            _lastTimeCheck = now;
            if (_task == UIBackgroundTaskInvalid || UIApplication.sharedApplication.backgroundTimeRemaining < kSuspensionLeadSeconds) {
                [self queueSuspensionFrames];
                [self endTask];
            }
        }
    } else {
        if (now - _lastUpdate > kUpdateGapSeconds) _queueStart = now;
        _lastUpdate = now;
        NSInteger ms = CMTimeConvertScale(CMTimebaseGetTime(_timebase), 1000, kCMTimeRoundingMethod_Default).value - _armedDelayMs;
        BOOL keptAlive = now - _queueStart >= kKeptAliveSeconds;
        if (ms >= _queueBoundaryMs || keptAlive || UIApplication.sharedApplication.applicationState != UIApplicationStateBackground) {
            [self discardSuspension];
            _keptAlive = keptAlive;
        }
    }
    return _queued;
}

- (void)armSuspension {
    if (_suspensionArmed || _keptAlive || (!_active && !_starting) || _stopping || !_playing || _seekCompletion ||
        UIApplication.sharedApplication.applicationState != UIApplicationStateBackground) return;
    _suspensionArmed = YES;
    _lastTimeCheck = -1;
    __weak SGLyricsPiPEngine *weakSelf = self;
    _task = [UIApplication.sharedApplication beginBackgroundTaskWithName:@"Lyrics PiP" expirationHandler:^{
        SGLyricsPiPEngine *engine = weakSelf;
        [engine queueSuspensionFrames];
        [engine endTask];
    }];
    if (!_pendingLines && !_pendingFrame && _shown && _background.image) [self suspensionScheduleCoversPlayback];
}

- (void)pictureInPictureControllerDidStartPictureInPicture:(AVPictureInPictureController *)controller {
    if (controller != _pip || !_starting) { [controller stopPictureInPicture]; return; }
    _starting = NO;
    _active = YES;
    _host.alpha = 0; // the real layer stays attached; only its inline preview goes away
    [self announce];
    [self refresh];
}

- (void)pictureInPictureController:(AVPictureInPictureController *)controller failedToStartPictureInPictureWithError:(NSError *)error {
    if (controller == _pip && _starting) [self fail:[NSString stringWithFormat:@"start failed under Spotify's audio session: %@", error]];
}

- (void)pictureInPictureControllerDidStopPictureInPicture:(AVPictureInPictureController *)controller {
    if (controller != _pip) return;
    [self finish]; // closing the window never sends a player command
    [self showRestoredCredit];
    [self updateSurface];
}

- (void)pictureInPictureControllerWillStopPictureInPicture:(AVPictureInPictureController *)controller {
    if (controller == _pip) {
        _stopping = YES;
        [self discardSuspension];
        [_timer invalidate];
        _timer = nil;
    }
}

- (BOOL)pictureInPictureControllerShouldProhibitBackgroundAudioPlayback:(AVPictureInPictureController *)controller {
    return NO; // Spotify's audio must survive closing the PiP window.
}

- (void)showRestoredCredit {
    if (!_restoreCredit || UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return;
    UIViewController *presenter = _window.rootViewController;
    while (presenter.presentedViewController) presenter = presenter.presentedViewController;
    if (!presenter || presenter.isBeingDismissed) return;
    NSString *track = SGKaraokePlayingTrack();
    NSString *credit = track.length ? SGLyricsCreditFor(track) : nil;
    NSArray<SGLyricsLink *> *links = SGLyricsCreditLinks(credit);
    _restoreCredit = NO;
    if (SGPlayerVoice()) return;
    if (SGLyricsLoadFailed(SGKaraokeLinesTrack(track))) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:
            SGL(@"settings.lyrics.load_failed", @"Couldn't load lyrics · Retry") message:nil preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:SGL(@"settings.lyrics.retry", @"Retry")
            style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) { SGLyricsRetry(track); }]];
        [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
        SGPresentDark(alert);
        [presenter presentViewController:alert animated:YES completion:nil];
        return;
    }
    if (!links.count) return;
    // Return to Spotify first; never launch an uploader's URL merely because PiP was restored.
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:credit message:nil preferredStyle:UIAlertControllerStyleAlert];
    __weak UIWindow *window = _window;
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"settings.lyrics.pip.credit_links", @"View source credits")
        style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            if (window) SGLyricsOpenCreditLinks(links, window);
        }]];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
    SGPresentDark(alert);
    [presenter presentViewController:alert animated:YES completion:nil];
}

- (void)pictureInPictureController:(AVPictureInPictureController *)controller
    restoreUserInterfaceForPictureInPictureStopWithCompletionHandler:(void (^)(BOOL restored))completionHandler {
    // The owning Spotify window never depended on a lyrics page remaining alive.
    if (controller == _pip) _restoreCredit = YES;
    completionHandler(YES);
}

- (void)pictureInPictureController:(AVPictureInPictureController *)controller setPlaying:(BOOL)playing {
    if (controller != _pip || _stopping) return;
    if (!playing) [self discardSuspension];
    // An explicit later request wins over the seek's captured intent. Never resume in a seek
    // completion: doing so would unpause a user-paused song or a newly switched track.
    if (_seekCompletion) _seekWasPlaying = playing;
    id<SPTPlayer> player = SGKaraokePlayer();
    SPTPlayerState *state = player.state;
    if (!state) return;
    if (playing && state.isPaused) [player resume:nil];
    else if (!playing && !state.isPaused) [player pause:nil];
    [self scheduleRefresh];
}

- (BOOL)pictureInPictureControllerIsPlaybackPaused:(AVPictureInPictureController *)controller {
    return controller != _pip || !_playing;
}

- (CMTimeRange)pictureInPictureControllerTimeRangeForPlayback:(AVPictureInPictureController *)controller {
    // Finite, track-relative and always contains the layer's running time, even without a duration.
    double clock = _timebase ? CMTimeGetSeconds(CMTimebaseGetTime(_timebase)) : 0;
    double end = MAX(_duration, MAX(_position, isfinite(clock) ? clock : 0) + 1);
    return CMTimeRangeMake(kCMTimeZero, CMTimeMakeWithSeconds(end, 1000));
}

- (void)pictureInPictureController:(AVPictureInPictureController *)controller
    skipByInterval:(CMTime)interval completionHandler:(void (^)(void))completionHandler {
    double delta = CMTimeGetSeconds(interval);
    SPTPlayerState *state = [(id<SPTPlayer>)SGKaraokePlayer() state];
    NSString *track = SGURIString(state.track.URI);
    double duration = state.duration;
    if (controller == _pip && !_stopping && !SGPlayerVoice() && _timebase && isfinite(delta) && isfinite(duration) && duration > 0) {
        BOOL sameSeekTrack = _seekCompletion && track.length && [_seekTrack isEqual:track];
        double origin = sameSeekTrack ? _seekTarget / 1000.0 : SGKaraokePositionMs() / 1000.0;
        [self completeSeek];
        double target = MIN(duration, MAX(0, origin + delta));
        NSInteger targetMs = (NSInteger)llround(target * 1000);
        _seekCompletion = [completionHandler copy];
        _seekTrack = track;
        _seekTarget = targetMs;
        _seekWasPlaying = !state.isPaused;
        NSUInteger token = ++_seekToken;
        [self resetFrames];
        SGKaraokeSeek(targetMs);
        // Completion is an acknowledgement, not "request sent". The next settled Spotify
        // position must agree before AVKit reads the clock and playback rate.
        _position = targetMs / 1000.0;
        CMTimebaseSetTime(_timebase, CMTimeMake(targetMs, 1000));
        CMTimebaseSetRate(_timebase, _seekWasPlaying ? _speed : 0);
        [_pip invalidatePlaybackState];
        __weak SGLyricsPiPEngine *weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            SGLyricsPiPEngine *self = weakSelf;
            if (!self || self.seekToken != token || !self.seekCompletion) return;
            // Rejected seeks must also release AVKit's controls, but never start audio.
            [self completeSeek];
            [self refresh];
        });
        return;
    }
    completionHandler();
}

- (void)completeSeek {
    void (^completion)(void) = _seekCompletion;
    _seekCompletion = nil;
    _seekTrack = nil;
    ++_seekToken;
    if (completion) {
        // Success, timeout, replacement, stop and track switch all acknowledge with the actual
        // player clock/rate, never the optimistic target or a stale loading state.
        SPTPlayerState *state = [(id<SPTPlayer>)SGKaraokePlayer() state];
        _position = SGPlayerVoice() ? 0 : MAX(0, SGKaraokePositionMs()) / 1000.0;
        _playing = state && state.isPlaying && !state.isPaused && !state.isLoading;
        if (_timebase) {
            CMTimebaseSetTime(_timebase, CMTimeMakeWithSeconds(_position, 1000));
            CMTimebaseSetRate(_timebase, _playing && !SGPlayerVoice() ? _speed : 0);
        }
        completion();
    }
}

- (void)pictureInPictureController:(AVPictureInPictureController *)controller
    didTransitionToRenderSize:(CMVideoDimensions)newRenderSize {
    // The chosen aspect, not the floating window's transient size, bounds our CPU raster.
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [_pip removeObserver:self forKeyPath:@"pictureInPicturePossible" context:kPossibleContext];
    [_timer invalidate];
    if (_pool) CVPixelBufferPoolRelease(_pool);
    if (_timebase) CFRelease(_timebase);
}
@end

__attribute__((constructor)) static void lyricsPiPLaunch(void) {
    @autoreleasepool {
        sg_enabled = SGFlag(SGKeyLyricsPiP, NO);
        if (sg_enabled) [NSNotificationCenter.defaultCenter addObserverForName:SGPlayerTransitionEndedNotification
            object:nil queue:nil usingBlock:^(NSNotification *note) {
                dispatch_async(dispatch_get_main_queue(), ^{ playerTransitionEnded(); });
            }];
    }
}
