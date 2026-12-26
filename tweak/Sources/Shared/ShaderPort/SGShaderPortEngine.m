// Portions adapted from SpyGdev/Clover, commit c259ed9d9b3ccd7a41011f5e074bc5ec5693838c (GPL-3.0).
// UIKit owns the live surfaces. The same renderer, without a view or display link, writes the
// Lock Screen movie in SGShaderPortClip.m. All view and library access stays on main.
#import "SGPortHost.h"
#import "SGPortPerformance.h"
#import "SGPortBarBeats.h"
#import "SGPortBarLighting.h"
#import "SGPortLyricMotion.h"
#import "SGPortLyricAudio.h"
#import <CoreMotion/CoreMotion.h>
#import "Core/SGCore.h"
#import "Shared/Lyrics/KaraokeTiming.h"
#import "Shared/Player/PlayerState.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

SGPortFrame SGPortSnapshot(CGSize size, CGFloat scale) {
    SPTPlayerState *state = SGPlayerState();
    NSString *uri = SGURIString(state.track.URI);
    SGPortFrame frame = {
        .size = size, .scale = scale, .position = state.position, .duration = state.duration,
        .playing = state.isPlaying && !state.isPaused, .rate = state.playbackSpeed,
        .reduceMotion = UIAccessibilityIsReduceMotionEnabled(), .focusLine = -1,
        .isTablet = UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPad,
        .trackSeed = (uri.hash & 0xffffff) / 16777216.f,
    };
    return frame;
}

SGShaderPortFeed *SGShaderPortCurrentFeed(void) {
    static SGShaderPortFeed *feed;
    if (!feed) feed = [SGShaderPortFeed new];
    return feed;
}

static dispatch_queue_t preparationQueue(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        queue = dispatch_queue_create("retrine.shader.prepare",
            dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_USER_INITIATED, 0));
    });
    return queue;
}

@interface SGPortTap : UITapGestureRecognizer
@end
@implementation SGPortTap
- (BOOL)canPreventGestureRecognizer:(UIGestureRecognizer *)other { return NO; }
@end

@interface SGShaderPortView : UIView <UIGestureRecognizerDelegate, SGPlayerStateObserver>
@property (nonatomic) BOOL replacesCover;
@property (nonatomic, readonly) SGPortShader *shader;
- (instancetype)initWithShader:(SGPortShader *)shader;
- (void)stop;
- (void)updateMotion;
- (void)requestFrame;
- (void)wakeRail;
@end

@interface SGPortLyricsMask : UIView
@end
@implementation SGPortLyricsMask
+ (Class)layerClass { return CAGradientLayer.class; }
@end

@interface SGPortControlsStage : NSObject
@property (nonatomic, weak) UIView *player;
@property (nonatomic) CGRect frame;
@property (nonatomic, copy) NSArray<NSNumber *> *locations;
@end
@implementation SGPortControlsStage
@end

static char kViewKey, kSpotKey, kTopKey, kControlsStageKey;
static NSHashTable<UIView *> *hosts;
static const CFTimeInterval railActivitySeconds = 1.2;
static const CFTimeInterval barPreviewSeconds = 4;
static const float railIdleFPS = 5;
NSNotificationName const SGShaderPortMotionChanged = @"SGShaderPortMotionChanged";

// Main-thread only. A selection does not take over until its lyrics view can render.
static NSHashTable<UIView *> *activeLyrics;

static void refreshPlayers(void) {
    for (UIView *host in hosts.allObjects) {
        SGShaderPortView *view = objc_getAssociatedObject(host, &kViewKey);
        if (view.shader.spot == SGShaderPortSpotPlayer) [view updateMotion];
    }
}

static BOOL shaderVisible(UIView *view) {
    for (UIView *host = view; host; host = host.superview) {
        if (host.hidden || host.alpha < .01) return NO;
    }
    return YES;
}

static BOOL lyricsCoverPlayer(UIWindow *window) {
    for (UIView *lyrics in activeLyrics) {
        UIWindow *other = lyrics.window;
        if (!other || !shaderVisible(lyrics)) continue;
        if (other == window || (other.windowScene && other.windowScene == window.windowScene &&
                                other.windowLevel > window.windowLevel)) return YES;
    }
    return NO;
}

@implementation SGShaderPortView {
    NSProgress *_preparation, *_edrJob;
    SGPortRenderer *_renderer;
    CADisplayLink *_link;
    CFTimeInterval _started, _lastFrame, _frozenAt;
    float _stillPosition;
    SGPerformanceLimits _limits;
    SGPortLoad _load;
    CFTimeInterval _activeUntil;
    BOOL _idle;
    float _frameRate;
    uint32_t _index;
    uint64_t _analysis;
    float _levels[3];
    float _spectrum[128], _wave[256], _pulse, _average, _bpm, _motion;
    float _keys[12], _lyricHz;
    SGBarBeats _barBeats;
    BOOL _audioActive;
    SGPortShaderParam *_response, *_visualiser, *_brightness;
    NSMutableData *_lyricEnvelope;
    CFTimeInterval _lastLyricBackground;
    NSUInteger _beats;
    CFTimeInterval _beatAt, _trackAt, _sampleAt;
    UITapGestureRecognizer *_tap;
    SGPortObserver *_observer;
    SGPortContacts *_contacts;
    CGPoint _tapUV;
    CFTimeInterval _tapAt;
    NSUInteger _tapCount, _tapStreak, _newTaps;
    NSString *_track;
    CMMotionManager *_tilt;
    AVPlayerItemVideoOutput *_output;
    AVQueuePlayer *_scenePlayer;
    AVPlayerLooper *_sceneLoop;
    AVURLAsset *_loadingScene;
    NSMapTable<AVPlayerItem *, AVPlayerItemVideoOutput *> *_replicaOutputs;
    BOOL _sceneChecked;
    __weak AVPlayerItem *_item;
    CVMetalTextureCacheRef _cache;
    CVMetalTextureRef _video;
    __weak id<SGPortLyricsHost> _page;
    __weak UIView *_canvas;
    CAMetalLayer *_backdrop, *_split;
    BOOL _hdr, _extended, _edrUnavailable;
    BOOL _noDrawable, _reading;
    BOOL _ownsField, _inactive, _sceneInactive, _stillQueued, _needsStill, _waitingForPermit;
    BOOL _suppressed;
    NSUInteger _attempt;
    SGKaraokeLine *_line;
    NSArray<SGKaraokeLine *> *_lyricSource;
    NSInteger _lyricFocus;
    CFTimeInterval _askLyricsAt;
}

+ (Class)layerClass { return CAMetalLayer.class; }

- (instancetype)initWithShader:(SGPortShader *)shader {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _shader = shader;
    if (shader.bundledTabEffect) _activeUntil = CACurrentMediaTime()+barPreviewSeconds;
    if (shader.bundledLyricVisualiser) _lyricEnvelope = [NSMutableData dataWithLength:sizeof(SGPortLyricAudio)];
    if (shader.bundledLyricVisualiser || shader.bundledTabEffect) for (SGPortShaderParam *param in shader.params) {
        if ([param.identifier isEqual:@"response"]) _response = param;
        if ([param.identifier isEqual:@"visualiser"]) _visualiser = param;
        if ([param.identifier isEqual:@"atmosphere"]) _brightness = param;
    }
    _hdr = [NSUserDefaults.standardUserDefaults boolForKey:SGKeyShaderPortHDR];
    self.userInteractionEnabled = NO;
    self.opaque = NO;
    self.backgroundColor = UIColor.clearColor;
    SGAddPlayerStateObserver(self);
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    if (shader.usesSceneVideo)
        [center addObserver:self selector:@selector(sceneVideoChanged:) name:SGPortSceneVideoChanged object:nil];
    for (NSString *name in @[UIApplicationDidBecomeActiveNotification, UIApplicationWillResignActiveNotification,
                             UIApplicationDidEnterBackgroundNotification, UIApplicationDidReceiveMemoryWarningNotification,
                             NSProcessInfoPowerStateDidChangeNotification,
                             NSProcessInfoThermalStateDidChangeNotification, SGPerformanceChanged, UIScreenBrightnessDidChangeNotification,
                             UIAccessibilityReduceMotionStatusDidChangeNotification, UIAccessibilityReduceTransparencyStatusDidChangeNotification,
                             UISceneDidActivateNotification, UISceneWillDeactivateNotification, UISceneDidEnterBackgroundNotification,
                             UIWindowDidBecomeVisibleNotification, UIWindowDidBecomeHiddenNotification,
                             SGRPlayerVisibilityDidChangeNotification, SGShaderPortPaletteReadyNotification,
                             SGKaraokeLinesKeptNotification, SGShaderPortDidChangeNotification])
        [center addObserver:self selector:@selector(stateChanged:) name:name object:nil];

    return self;
}

- (void)prepareRenderer {
    if (_preparation) return;
    self.hidden = YES;
    _track = SGURIString(SGPlayerState().track.URI);
    SGPortShader *shader = _shader;
    NSProgress *job = _preparation = [NSProgress discreteProgressWithTotalUnitCount:1];
    __weak SGShaderPortView *weak = self;
    dispatch_async(preparationQueue(), ^{
        if (job.cancelled) return;
        SGPortRenderer *renderer = [[SGPortRenderer alloc] initWithShader:shader job:job];
        dispatch_async(dispatch_get_main_queue(), ^{
            SGShaderPortView *view = weak;
            if (!view || job != view->_preparation) return;
            if (![view eligible]) { [view stop]; return; }
            [view compiled:renderer];
        });
    });
}

- (void)fail:(SGPortFailure)failure message:(NSString *)message {
    message = message ?: SGL(@"clover.metal.render", @"Metal failed to render this shader.");
    SGLog(@"shader port: %@ failed (%ld)", SGShaderPortLogName(_shader), (long)failure);
    if (failure == SGPortFailureRetryable) {
        _suppressed = YES;
        [self stop];
        _renderer = nil;
        _tilt = nil;
        _line = nil;
        _trackAt = 0;
        _index = 0;
        return;
    }
    _shader.problem = message;
    for (UIView *host in hosts.allObjects) {
        SGShaderPortView *view = objc_getAssociatedObject(host, &kViewKey);
        if (view.shader != _shader) continue;
        [view stop];
        [view removeFromSuperview];
        [host setNeedsLayout];
    }
}

- (void)compiled:(SGPortRenderer *)renderer {
    _preparation = nil;
    if (_shader.problem) return;
    if (renderer.problem || !renderer) {
        [self fail:renderer ? renderer.failure : SGPortFailureRetryable message:renderer.problem];
        return;
    }
    _renderer = renderer;
    CAMetalLayer *metal = (CAMetalLayer *)self.layer;
    metal.device = renderer.device;
    metal.pixelFormat = MTLPixelFormatBGRA8Unorm;
    metal.framebufferOnly = !renderer.feedback;
    metal.opaque = NO;
    _started = CACurrentMediaTime();
    _frozenAt = 0;
    NSArray *uses = _shader.manifest[@"uses"];
    if ([uses isKindOfClass:NSArray.class] && [uses containsObject:@"tilt"]) {
        _tilt = [CMMotionManager new];
    }
    [self applyProfile];
    [self requestFrame];
}

- (void)applyProfile {
    if (!_renderer) return;
    SGPerformanceMode mode = SGSelectedMode();
    _limits = SGLimits(mode == SGAutomatic ? SGDeviceMode(_renderer.device) : mode, SGShaderHeat());
    _load.expensive = _load.cheap = 0;
    _renderer.backgroundScale = MIN(_shader.backgroundScale ?: 1, _limits.scale);
    _needsStill = YES;
    [self setNeedsLayout];
}

- (void)invalidateAttempt {
    _attempt++;
    SGPortCancelPreparation(_preparation);
    _preparation = nil;
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    NSString *uri = SGURIString(state.track.URI);
    BOOL changed = uri != _track && ![_track isEqual:uri];
    if (_suppressed) {
        if (!uri.length || !changed) return;
        _suppressed = NO;
    }
    if (changed) [self invalidateAttempt];
    if (_link && _index && !_shader.linePass && _shader.spot != SGShaderPortSpotTabBar &&
        (!state.isPlaying || state.isPaused) && [_track isEqual:uri]) {
        // Detaching video inputs must not repaint the last drawable with the static cover.
        _stillPosition = state.position;
        _needsStill = NO;
        [self freeze];
        return;
    }
    [self requestFrame];
}

- (void)playerStateDidReport:(SPTPlayerState *)state {
    if (_link || self.hidden || (state.isPlaying && !state.isPaused)) return;
    if ((float)state.position != _stillPosition) [self requestFrame];
}

- (void)requestFrame {
    _needsStill = YES;
    [self updateMotion];
}

- (void)wakeRail {
    _activeUntil = MAX(_activeUntil,CACurrentMediaTime()+railActivitySeconds);
    _idle = NO;
    [self requestFrame];
}

- (void)stateChanged:(NSNotification *)note {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self stateChanged:note]; });
        return;
    }
    NSString *name = note.name;
    if ([name isEqual:UIApplicationDidReceiveMemoryWarningNotification]) {
        [_renderer purgeLiveTextures];
        return;
    }
    if ([name isEqual:UIApplicationWillResignActiveNotification] || [name isEqual:UIApplicationDidEnterBackgroundNotification]) _inactive = YES;
    if ([name isEqual:UIApplicationDidBecomeActiveNotification]) {
        if (_inactive) _suppressed = NO;
        _inactive = NO;
    }
    if ([name isEqual:UISceneWillDeactivateNotification] || [name isEqual:UISceneDidEnterBackgroundNotification] ||
        [name isEqual:UISceneDidActivateNotification]) {
        if (note.object != self.window.windowScene) return;
        if (_sceneInactive && [name isEqual:UISceneDidActivateNotification]) _suppressed = NO;
        _sceneInactive = ![name isEqual:UISceneDidActivateNotification];
    }
    if ([name isEqual:SGShaderPortDidChangeNotification] && note.object && ![note.object isEqual:@(_shader.spot)]) return;
    if ([name isEqual:SGShaderPortPaletteReadyNotification] && (_shader.builtInPrism || _renderer.wantsClip)) return;
    if ([name isEqual:SGKaraokeLinesKeptNotification] && !_renderer.wantsLyrics && _shader.spot != SGShaderPortSpotLyrics) return;
    if ([name isEqual:SGShaderPortDidChangeNotification] && _shader.bundledTabEffect && note.object)
        _activeUntil = CACurrentMediaTime()+barPreviewSeconds;
    if ([name isEqual:SGShaderPortDidChangeNotification])
        _hdr = [NSUserDefaults.standardUserDefaults boolForKey:SGKeyShaderPortHDR];
    if ([name isEqual:SGPerformanceChanged] || [name isEqual:NSProcessInfoThermalStateDidChangeNotification] ||
        [name isEqual:UIApplicationDidBecomeActiveNotification]) [self applyProfile];
    if (!_hdr && ([name isEqual:UIScreenBrightnessDidChangeNotification] ||
        ([name isEqual:UIAccessibilityReduceTransparencyStatusDidChangeNotification] && _shader.spot != SGShaderPortSpotTabBar))) return;
    if ([name isEqual:SGShaderPortDidChangeNotification] || [name isEqual:SGShaderPortPaletteReadyNotification] ||
        [name isEqual:SGKaraokeLinesKeptNotification]) _needsStill = YES;
    [self updateMotion];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return YES;
}

- (void)recordTap:(UITapGestureRecognizer *)gesture {
    CGPoint p = [gesture locationInView:self];
    if (!_reading || !CGRectContainsPoint(self.bounds,p)) return;
    CFTimeInterval now = CACurrentMediaTime();
    _tapStreak = now-_tapAt < .35 ? _tapStreak+1 : 1;
    _tapAt = now;
    _tapUV = CGPointMake(p.x/self.bounds.size.width,1-p.y/self.bounds.size.height);
    _tapCount++;
    _newTaps++;
}

- (void)updateAudioInput {
    BOOL needed = _reading && _renderer.wantsAudio;
    if (_shader.bundledLyricVisualiser)
        needed &= SGPortLyricNeedsAudio(UIAccessibilityIsReduceMotionEnabled(),_visualiser.value,_response.value,_brightness.value);
    if (_shader.bundledTabEffect) {
        SPTPlayerState *state = SGPlayerState();
        needed &= state.isPlaying && !state.isPaused && (!_response || _response.value > 0);
    }
    if (needed == _audioActive) return;
    _audioActive = needed;
    SGRShaderDetailReader(needed,_renderer.wantsSpectrum || _renderer.wantsKeys,_renderer.wantsWave);
    SGRNeedSpectrumReader(needed);
    if (!needed) {
        _barBeats = (SGBarBeats){0};
        if (_lyricEnvelope) memset(_lyricEnvelope.mutableBytes,0,_lyricEnvelope.length);
        if (_renderer.wantsSound) [_renderer takeSound:(float[128]){} wave:(float[256]){}];
    }
}

- (void)stopInputs {
    _reading = NO;
    [self updateAudioInput];
    [_tap.view removeGestureRecognizer:_tap];
    _tap = nil;
    [_observer.view removeGestureRecognizer:_observer];
    _observer = nil;
    _contacts = nil;
    [_tilt stopDeviceMotionUpdates];
    [self detachVideo];
}

- (void)startInputs {
    _reading = YES;
    [self updateAudioInput];
    if ([_shader.manifest[@"uses"] isKindOfClass:NSArray.class] && [_shader.manifest[@"uses"] containsObject:@"touch"]) {
        _tap = [[SGPortTap alloc] initWithTarget:self action:@selector(recordTap:)];
        _tap.delegate = self;
        _tap.cancelsTouchesInView = NO;
        _tap.delaysTouchesBegan = NO;
        _tap.delaysTouchesEnded = NO;
        [self.window addGestureRecognizer:_tap];
        _contacts = [SGPortContacts new];
        _observer = [SGPortObserver new];
        __weak SGShaderPortView *weak = self;
        _observer.sample = ^(UITouch *touch, UITouchPhase phase) {
            SGShaderPortView *view = weak;
            if (!view) return;
            CGPoint p = [touch locationInView:view];
            if (phase == UITouchPhaseBegan && !CGRectContainsPoint(view.bounds,p)) return;
            [view->_contacts update:touch phase:phase point:p at:CACurrentMediaTime()];
            if (view.shader.spot == SGShaderPortSpotTabBar) [view wakeRail];
        };
        [self.window addGestureRecognizer:_observer];
    }
}

- (void)updateTilt {
    BOOL enabled = _tilt.deviceMotionAvailable && !UIAccessibilityIsReduceMotionEnabled();
    if (enabled == _tilt.deviceMotionActive) return;
    if (enabled) [_tilt startDeviceMotionUpdates];
    else [_tilt stopDeviceMotionUpdates];
}

- (void)freeze {
    if (_started && !_frozenAt) _frozenAt = CACurrentMediaTime();
    if (_reading) [self stopInputs];
    [_link invalidate];
#if SG_DRIVER
    if (_link) SGLog(@"shader port: %@ display link invalidated at frame %u", SGShaderPortLogName(_shader), _index);
#endif
    _link = nil;
}

- (void)stop {
    [self invalidateAttempt];
    [self freeze];
    [self setExtended:NO];
    _waitingForPermit = NO;
    self.replacesCover = NO;
    [self setOwnedField:nil];
    self.hidden = YES;
    if ([activeLyrics containsObject:self]) {
        [activeLyrics removeObject:self];
        refreshPlayers();
    }
    [_backdrop removeFromSuperlayer];
    _backdrop = nil;
    [_split removeFromSuperlayer];
    _split = nil;
    _lastLyricBackground = 0;
    [_renderer purgeLiveTextures];
    _canvas = nil;
    [_page sg_restoreWords];
    _page = nil;
    _renderer.lines = nil;
}

- (void)setReplacesCover:(BOOL)active {
    if (_replacesCover == active) return;
    _replacesCover = active;
    SGPortCoverChanged(self.superview);
    [self.superview setNeedsLayout];
    [self.superview.superview setNeedsLayout];
}

- (void)setOwnedField:(UIView *)field {
    UIView *old = _ownsField ? (_shader.backgroundPass ? _canvas : self.superview) : nil;
    if (_ownsField == (field != nil)) return;
    _ownsField = field != nil;
    SGPortOwnField(self, field);
    if (_shader.spot != SGShaderPortSpotTabBar)
        [NSNotificationCenter.defaultCenter postNotificationName:SGShaderPortMotionChanged object:field ?: old];
}

- (SGShaderPortCoverage)coverageOf:(UIView *)field {
    if (!_ownsField || (_shader.backgroundPass ? _canvas : self.superview) != field) return SGShaderPortUncovered;
    if (_renderer.wantsClip && !_shader.usesSceneVideo) return SGShaderPortVideo;
    return _replacesCover ? SGShaderPortFieldAndCover : SGShaderPortFieldOnly;
}

- (BOOL)eligible {
    UIWindow *window = self.window;
    if (_shader.spot == SGShaderPortSpotTabBar &&
        (UIAccessibilityIsReduceMotionEnabled() || UIAccessibilityIsReduceTransparencyEnabled())) return NO;
    return !_shader.problem && window && !CGRectIsEmpty(self.bounds) &&
        !_inactive && !_sceneInactive && UIApplication.sharedApplication.applicationState == UIApplicationStateActive &&
        (!window.windowScene || window.windowScene.activationState == UISceneActivationStateForegroundActive) &&
        !SGCloverPaused() && shaderVisible(self.superview) &&
        CGRectIntersectsRect(self.bounds, [self convertRect:window.bounds fromView:window]) &&
        SGRShaderHostVisible(self.superview, _shader.spot) && (_shader.spot != SGShaderPortSpotPlayer || !lyricsCoverPlayer(window));
}

static void configureOutput(CAMetalLayer *layer, BOOL extended) {
    CGColorSpaceRef space = CGColorSpaceCreateWithName(extended ? kCGColorSpaceExtendedLinearSRGB : kCGColorSpaceSRGB);
    layer.pixelFormat = extended ? MTLPixelFormatRGBA16Float : MTLPixelFormatBGRA8Unorm;
    layer.colorspace = space;
    layer.wantsExtendedDynamicRangeContent = extended;
    CGColorSpaceRelease(space);
}

- (void)setExtended:(BOOL)extended {
    if (!extended && _edrJob) {
        SGPortCancelPreparation(_edrJob);
        _edrJob = nil;
    }
    if (!extended && _renderer.edr) [_renderer releaseEDR];
    if (extended == _extended) return;
    if (extended && !_renderer.edr) {
        if (_edrJob) return;
        NSProgress *job = _edrJob = [NSProgress discreteProgressWithTotalUnitCount:1];
        id<MTLDevice> device = _renderer.device;
        __weak SGShaderPortView *weak = self;
        dispatch_async(preparationQueue(), ^{
            id<MTLRenderPipelineState> pipeline = [SGPortRenderer prepareEDRForDevice:device job:job];
            dispatch_async(dispatch_get_main_queue(), ^{
                SGShaderPortView *view = weak;
                if (!view || job != view->_edrJob) return;
                if (![view eligible]) { [view stop]; return; }
                view->_edrJob = nil;
                view->_edrUnavailable = !pipeline;
                view->_renderer.edr = pipeline;
                [view requestFrame];
            });
        });
        return;
    }
    configureOutput((CAMetalLayer *)self.layer, extended);
    if (_backdrop) configureOutput(_backdrop, extended);
    if (_split) configureOutput(_split, extended);
    _extended = extended;
}

- (void)updateHeadroom {
    UIScreen *screen = self.window.screen;
    BOOL safe = _hdr && !_edrUnavailable && !UIAccessibilityIsReduceTransparencyEnabled() &&
        SGShaderHeat() < NSProcessInfoThermalStateSerious;
    // Current headroom can stay at one until the first EDR layer opts in.
    CGFloat capacity = safe ? screen.potentialEDRHeadroom : 1;
    [self setExtended:capacity > 1];
    if (_extended) _renderer.headroom = MIN(capacity, MAX(1, screen.currentEDRHeadroom));
}

- (void)updateMotion {
    if (_suppressed) return;
    if (![self eligible]) {
        if (!_renderer && !_preparation && !self.hidden && !CGRectIsEmpty(self.bounds)) SGPortSkipPreparation();
        [self stop];
        return;
    }
    if (!_renderer) { [self prepareRenderer]; return; }
    if (_hdr || _extended || _edrJob) {
        float previous = _renderer.headroom;
        [self updateHeadroom];
        if (_renderer.headroom != previous) _needsStill = YES;
    }
    if (self.hidden || _link) _needsStill = YES;
    self.hidden = NO;
    SPTPlayerState *state = SGPlayerState();
    BOOL playing = state.isPlaying && !state.isPaused;
    if (_shader.bundledTabEffect && playing) _activeUntil = 0;
    BOOL preview = _shader.bundledTabEffect && _activeUntil > CACurrentMediaTime();
    if (!playing && (_shader.spot != SGShaderPortSpotTabBar || (_shader.bundledTabEffect && !preview))) {
        [self freeze];
        if (_needsStill && !_stillQueued) {
            _stillQueued = YES;
            dispatch_async(dispatch_get_main_queue(), ^{
                self->_stillQueued = NO;
                if (!self->_link && !self.hidden) {
                    self->_needsStill = NO;
                    [self step:nil];
                }
            });
        }
        return;
    }
    float rate = MIN(self.window.screen.maximumFramesPerSecond, MIN(_limits.fps, _shader.fps ?: 60));
    if (preview) rate = MIN(rate,20);
    if (_shader.bundledLyricVisualiser) rate = MIN(_limits.fps,MAX(rate,_lyricHz));
    if (_reading) [self updateAudioInput];
    rate = SGPortBudgetRate(_load, rate);
    if (_shader.spot == SGShaderPortSpotTabBar && !_shader.bundledTabEffect) {
        if (!_link) _activeUntil = CACurrentMediaTime()+railActivitySeconds;
        _idle = CACurrentMediaTime() >= _activeUntil;
        if (_idle) rate = MIN(rate, railIdleFPS);
    }
    if (_link && _frameRate == rate) {
        [self updateTilt];
        return;
    }
    BOOL fresh = !_link;
    if (fresh) {
        _lastFrame = CACurrentMediaTime();
        if (_frozenAt) _started += _lastFrame - _frozenAt;
        _frozenAt = 0;
        _waitingForPermit = NO;
        _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(step:)];
    }
    _frameRate = rate;
    _link.preferredFrameRateRange = CAFrameRateRangeMake(MIN(rate, 15), rate, rate);
    _tilt.deviceMotionUpdateInterval = 1. / MIN(_limits.motionHz, rate);
    if (fresh) {
        [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
        [self startInputs];
    }
    [self updateTilt];
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    _sceneInactive = NO;
    if (_shader.backgroundPass && self.window) [self.superview setNeedsLayout];
    [self setNeedsLayout];
    [self updateMotion];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CAMetalLayer *metal = (CAMetalLayer *)self.layer;
    CGFloat factor = _shader.scale ?: 1;
    if ((_shader.spot == SGShaderPortSpotPlayer || _shader.spot == SGShaderPortSpotTabBar) && _renderer)
        factor = MIN(factor, _limits.scale);
    CGFloat scale = (self.window.screen.scale ?: self.contentScaleFactor) * factor;
    if (metal.contentsScale != scale) {
        metal.contentsScale = scale;
        _needsStill = YES;
    }
    CGSize size = self.bounds.size;
    CGSize pixels = CGSizeMake(MAX(1, round(size.width * scale)), MAX(1, round(size.height * scale)));
    if (!CGSizeEqualToSize(metal.drawableSize, pixels)) {
        metal.drawableSize = pixels;
        _needsStill = YES;
    }
    [self updateMotion];
}

- (void)detachVideo {
    [_loadingScene cancelLoading];
    _loadingScene = nil;
    [_scenePlayer pause];
    for (AVPlayerItem *item in _replicaOutputs.keyEnumerator) {
        AVPlayerItemVideoOutput *output = [_replicaOutputs objectForKey:item];
        if ([item.outputs containsObject:output]) [item removeOutput:output];
    }
    _replicaOutputs = nil;
    [_sceneLoop disableLooping];
    _sceneLoop = nil;
    _scenePlayer = nil;
    _sceneChecked = NO;
    if (_output && [_item.outputs containsObject:_output]) [_item removeOutput:_output];
    _output = nil;
    _item = nil;
    _renderer.clip = nil;
    if (_video) { CFRelease(_video); _video = NULL; }
    if (_cache) { CFRelease(_cache); _cache = NULL; }
}

// The stage is between the title and scrubber. Its background belongs behind
// both, so use a separate drawable without moving the interactive lyrics view.
- (id<CAMetalDrawable>)backdropFor:(SGPortFrame *)frame {
    if (!_shader.backgroundPass) return nil;
    UIView *page = self.superview;
    if (!_canvas || _canvas.window != self.window) {
        [self setOwnedField:nil];
        [_backdrop removeFromSuperlayer];
        _canvas = [(id<SGPortLyricsHost>)page sg_shaderCanvas];
    }
    UIView *canvas = _canvas;
    if (!canvas || canvas.window != self.window) return nil;
    if (!_backdrop) {
        _backdrop = [CAMetalLayer layer];
        _backdrop.device = _renderer.device;
        _backdrop.pixelFormat = MTLPixelFormatBGRA8Unorm;
        if (_extended) configureOutput(_backdrop, YES);
        _backdrop.framebufferOnly = !_renderer.feedback;
        _backdrop.opaque = NO;
    }
    CGRect full = [canvas convertRect:self.window.bounds fromView:self.window];
    if (CGRectIsEmpty(full)) return nil;
    CGSize pixels = CGSizeMake(MAX(1,round(full.size.width*frame->scale)),MAX(1,round(full.size.height*frame->scale)));
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (_backdrop.superlayer != canvas.layer) {
        if ([page isDescendantOfView:canvas])
            [canvas.layer insertSublayer:_backdrop atIndex:0];
        else {
            _backdrop.zPosition = 2;
            [canvas.layer addSublayer:_backdrop];
        }
    }
    if (!CGRectEqualToRect(_backdrop.frame,full)) _backdrop.frame = full;
    if (!CGSizeEqualToSize(_backdrop.drawableSize,pixels)) _backdrop.drawableSize = pixels;
    if (_backdrop.hidden) _backdrop.hidden = NO;
    [CATransaction commit];
    id<CAMetalDrawable> drawable = [_backdrop nextDrawable];
    if (!drawable) return nil;
    return drawable;
}

- (void)maskLines {
    UIView *page = self.superview;
    CAGradientLayer *source = [(id<SGPortLyricsHost>)page sg_shaderFade];
    SGPortControlsStage *controls = objc_getAssociatedObject(page, &kControlsStageKey);
    UIView *player = controls.player;
    CGRect stage = player ? [self convertRect:controls.frame fromView:player] : [self convertRect:page.bounds fromView:page];
    // Move with UIKit's layout spring, including the inverse offset of a window-sized canvas.
    if (!self.maskView) {
        self.maskView = [[SGPortLyricsMask alloc] initWithFrame:stage];
        ((CAGradientLayer *)self.maskView.layer).colors = source.colors;
    } else if (!CGRectEqualToRect(self.maskView.frame, stage)) {
        self.maskView.frame = stage;
    }
    CAGradientLayer *mask = (CAGradientLayer *)self.maskView.layer;
    NSArray *locations = controls.locations ?: source.locations;
    if ([mask.locations isEqualToArray:locations]) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    mask.locations = locations;
    [CATransaction commit];
}

- (void)placeLinesInWindow:(SGPortFrame *)frame {
    UIView *page = self.superview;
    CGPoint offset = CGPointMake(-self.frame.origin.x,-self.frame.origin.y);
    _renderer.stagePixels = CGRectMake(offset.x*frame->scale,offset.y*frame->scale,
                                       page.bounds.size.width*frame->scale,page.bounds.size.height*frame->scale);
    frame->anchor += offset.y;
    UIEdgeInsets safe = self.window.safeAreaInsets;
    frame->safeArea = (simd_float4){safe.top,safe.right,safe.bottom,safe.left};
    for (SGPortLine *item in _renderer.lines) {
        SGPortLineRecord r = item.record;
        r.rect.x += offset.x;
        r.rect.y += offset.y;
        item.record = r;
    }
}

- (id<CAMetalDrawable>)projectGlass:(UIView *)glass split:(BOOL)split frame:(SGPortFrame *)frame {
    CAMetalLayer *layer = split ? _split : _backdrop;
    CGRect rect = CGRectZero;
    if (glass && glass.window == self.window && shaderVisible(glass)) {
        CALayer *shown = glass.layer.presentationLayer, *canvas = self.layer.presentationLayer;
        rect = shown && canvas ? [shown convertRect:shown.bounds toLayer:canvas]
                              : [self convertRect:glass.bounds fromView:glass];
    }
    if (CGRectIsEmpty(rect) || !CGRectIntersectsRect(rect,[self convertRect:self.window.bounds fromView:self.window])) {
        [layer removeFromSuperlayer];
        if (split) _split = nil;
        else _backdrop = nil;
        return nil;
    }
    if (!layer) {
        layer = [CAMetalLayer layer];
        layer.device = _renderer.device;
        layer.opaque = NO;
        configureOutput(layer,_extended);
        if (split) _split = layer;
        else _backdrop = layer;
    }
    CGSize size = glass.bounds.size;
    CGFloat scale = split ? frame->scale : MIN(frame->scale,_limits.miniScale);
    CGSize pixels = CGSizeMake(MAX(1,round(size.width*scale)),MAX(1,round(size.height*scale)));
    CGFloat radius = glass.layer.cornerRadius;
    if (!isfinite(radius) || radius <= 0) radius = size.height/2;
    if (layer.superlayer != glass.layer || !CGRectEqualToRect(layer.frame,glass.bounds) ||
        !CGSizeEqualToSize(layer.drawableSize,pixels) || layer.cornerRadius != radius) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        if (layer.superlayer != glass.layer) [glass.layer addSublayer:layer];
        layer.frame = glass.bounds;
        layer.cornerRadius = radius;
        layer.cornerCurve = glass.layer.cornerCurve;
        layer.masksToBounds = YES;
        if (!CGSizeEqualToSize(layer.drawableSize,pixels)) layer.drawableSize = pixels;
        [CATransaction commit];
    }
    id<CAMetalDrawable> drawable = [layer nextDrawable];
    if (drawable) {
        simd_float4 box = {rect.origin.x,frame->size.height-CGRectGetMaxY(rect),rect.size.width,rect.size.height};
        if (split) { frame->splitRect = box; frame->splitRadius = radius; }
        else { frame->miniRect = box; frame->miniRadius = radius; }
    }
    return drawable;
}

- (void)sceneVideoChanged:(NSNotification *)note {
    SGPortShader *changed = note.object;
    if (![changed.identifier isEqual:_shader.identifier]) return;
    [self detachVideo];
    [self requestFrame];
}

static AVPlayerItemVideoOutput *newVideoOutput(AVPlayerItem *item) {
    AVPlayerItemVideoOutput *output = [[AVPlayerItemVideoOutput alloc] initWithPixelBufferAttributes:@{
        (id)kCVPixelBufferPixelFormatTypeKey:@(kCVPixelFormatType_32BGRA), (id)kCVPixelBufferMetalCompatibilityKey:@YES}];
    [item addOutput:output];
    return output;
}

- (void)prepareReplicas {
    for (AVPlayerItem *item in _sceneLoop.loopingPlayerItems)
        if (![_replicaOutputs objectForKey:item]) [_replicaOutputs setObject:newVideoOutput(item) forKey:item];
}

- (void)loadScene:(NSURL *)url {
    AVURLAsset *asset = _loadingScene = [AVURLAsset URLAssetWithURL:url options:nil];
    __weak typeof(self) weak = self;
    NSArray *keys = @[@"duration", @"playable", @"tracks"];
    [asset loadValuesAsynchronouslyForKeys:keys completionHandler:^{
        BOOL ready = YES;
        for (NSString *key in keys)
            if ([asset statusOfValueForKey:key error:nil] != AVKeyValueStatusLoaded) ready = NO;
        ready = ready && asset.playable && CMTIME_IS_NUMERIC(asset.duration) &&
            CMTimeGetSeconds(asset.duration) > 0 && [asset tracksWithMediaType:AVMediaTypeVideo].count &&
            ![asset tracksWithMediaType:AVMediaTypeAudio].count;
        dispatch_async(dispatch_get_main_queue(), ^{
            SGShaderPortView *view = weak;
            if (!view || view->_loadingScene != asset) return;
            view->_loadingScene = nil;
            if (!ready || !view->_reading || ![view eligible] || UIAccessibilityIsReduceMotionEnabled()) return;
            AVQueuePlayer *player = [AVQueuePlayer new];
            player.muted = YES;
            player.preventsDisplaySleepDuringVideoPlayback = NO;
            player.allowsExternalPlayback = NO;
            view->_scenePlayer = player;
            view->_replicaOutputs = [NSMapTable weakToStrongObjectsMapTable];
            view->_sceneLoop = [AVPlayerLooper playerLooperWithPlayer:player templateItem:[AVPlayerItem playerItemWithAsset:asset]];
            [view prepareReplicas];
            [player play];
        });
    }];
}

- (AVPlayerItem *)sceneItem {
    if (!_sceneChecked) {
        _sceneChecked = YES;
        NSURL *url = SGPortSceneVideoURL(_shader);
        if (url) [self loadScene:url];
    }
    if (_sceneLoop.status == AVPlayerLooperStatusFailed || _scenePlayer.status == AVPlayerStatusFailed ||
        _scenePlayer.currentItem.status == AVPlayerItemStatusFailed) {
        [self detachVideo];
        _sceneChecked = YES;
    }
    return _scenePlayer.currentItem;
}

- (void)videoAt:(CFTimeInterval)time {
    BOOL local = _shader.usesSceneVideo;
    AVPlayerItem *item = local ? [self sceneItem] : SGRShaderMotionItem();
    if (local && !item) return;
    if (_item != item || (!item && _output)) {
        if (!local) [self detachVideo];
        if (!item) return;
        if (!_cache && CVMetalTextureCacheCreate(NULL,NULL,_renderer.device,NULL,&_cache) != kCVReturnSuccess) {
            [self detachVideo];
            _sceneChecked = local;
            return;
        }
        _item = item;
        if (local) [self prepareReplicas];
        _output = [_replicaOutputs objectForKey:item];
        if (!_output) {
            _output = newVideoOutput(item);
            [_replicaOutputs setObject:_output forKey:item];
        }
    }
    if (!_output) return;
    CMTime when = [_output itemTimeForHostTime:time];
    if (!CMTIME_IS_NUMERIC(when) || ![_output hasNewPixelBufferForItemTime:when]) return;
    CVPixelBufferRef pixels = [_output copyPixelBufferForItemTime:when itemTimeForDisplay:NULL];
    if (!pixels) return;
    CVMetalTextureRef next = NULL;
    if (CVMetalTextureCacheCreateTextureFromImage(NULL,_cache,pixels,NULL,MTLPixelFormatBGRA8Unorm,
        CVPixelBufferGetWidth(pixels),CVPixelBufferGetHeight(pixels),0,&next) == kCVReturnSuccess) {
        if (_video) CFRelease(_video);
        _video = next;
        _renderer.clip = CVMetalTextureGetTexture(next);
    }
    CVPixelBufferRelease(pixels);
}

- (void)audio:(SGPortFrame *)frame at:(CFTimeInterval)now {
    float bands[SGPortBands];
    uint64_t analysis = frame->playing ? SGRShaderSound(_analysis, bands, _renderer.wantsSpectrum ? _spectrum : NULL,
        _renderer.wantsWave ? _wave : NULL,_renderer.wantsKeys ? _keys : NULL) : 0;
    if (_shader.builtInPrism) {
        if (analysis > _analysis) {
            _analysis = analysis;
            _sampleAt = now;
            _levels[0] = 0;
            for (int i=0; i<8; i++) _levels[0] += fmaxf(0,(bands[i]+60)/60)/8;
        } else if (!frame->playing || now-_sampleAt > .1) _levels[0] *= .88f;
        frame->bass = MIN(1,_levels[0]);
        return;
    }
    if (analysis > _analysis) {
        _analysis = analysis;
        _sampleAt = now;
        memset(_levels,0,sizeof(_levels));
        for (int i=0; i<SGPortBands; i++) _levels[i/8] += fmaxf(0,(bands[i]+60)/60)/8;
        float kick = _levels[0];
        if (_shader.bundledTabEffect ? SGBarDetectBeat(&_barBeats,now,bands) :
            kick > .12 && kick > _average*1.25 && now-_beatAt > .27) {
            double interval = now-_beatAt;
            if (interval < 1.1) _bpm = _bpm ? _bpm*.8+12/interval : 60/interval;
            _beatAt = now;
            _pulse = 1;
            _beats++;
        }
        _average += (kick-_average)*.12f;
    } else if (!frame->playing || now-_sampleAt > .1) {
        for (int i=0; i<3; i++) _levels[i] *= .88f;
        if (_renderer.wantsSpectrum) for (int i=0; i<128; i++) _spectrum[i] *= .88f;
        if (_renderer.wantsWave) memset(_wave,0,sizeof(_wave));
        if (_renderer.wantsKeys) memset(_keys,0,sizeof(_keys));
    }
    frame->bass = MIN(1,_levels[0]);
    frame->mid = MIN(1,_levels[1]);
    frame->treble = MIN(1,_levels[2]);
    frame->bpm = _bpm;
    frame->beat = _pulse;
    frame->beatCount = _beats;
    frame->beatPhase = fmin(1,(now-_beatAt)*_bpm/60);
    frame->beatConfidence = _bpm && frame->playing ? fmax(0,1-fmax(0,now-_beatAt-60/_bpm)) : 0;
    _pulse *= expf(-frame->delta*6);
    if (_shader.bundledTabEffect) {
        frame->beat = SGBarAttack(&_barBeats,now);
        for (int i=0; i<SGBarWaveCount; i++) frame->barHits[i] = SGBarWave(&_barBeats,i,now,1);
    }
    if (_renderer.wantsKeys) memcpy(frame->keys,_keys,sizeof(_keys));
    if (_lyricEnvelope) {
        SGPortLyricAudio *light = _lyricEnvelope.mutableBytes;
        SGPortSmoothLyrics(light,_lastLyricBackground ? frame->displayTarget-_lastLyricBackground : frame->delta,
                           frame->bass,frame->mid,_spectrum,_wave);
        frame->bass = light->bass;
        frame->mid = light->mid;
        [_renderer takeSound:light->spectrum wave:light->wave];
    } else [_renderer takeSound:_spectrum wave:_wave];
}

- (void)playerLyrics:(SGPortFrame *)frame at:(CFTimeInterval)now {
    NSString *track = SGKaraokePlayingTrack();
    NSArray<SGKaraokeLine *> *lines = track ? SGKaraokeLinesForTrack(track) : nil;
    if (_shader.spot != SGShaderPortSpotTabBar && _renderer.wantsLyrics && track && !lines && now >= _askLyricsAt) {
        _askLyricsAt = now+5;
        if (!SGKaraokeLooking(track)) SGKaraokeRequestLyrics(track);
        lines = SGKaraokeLinesForTrack(track);
    }
    NSInteger ms = SGKaraokePositionMs();
    SGKaraokeTiming timing = SGKaraokePublishedTiming(lines);
    if (ms >= 0) {
        ms -= SGKaraokeDelayMs();
        if (_renderer.wantsLyrics) frame->position = MAX(0,ms)*.001;
        if (timing != SGKaraokeTimingNone) {
            NSInteger next;
            NSInteger index = SGKaraokePublishedLead(lines, ms, &next);
            frame->focusLine = index;
            if (index >= 0) frame->sinceLine = MAX(0, ms - lines[index].start) / 1000.f;
            if (index + 1 < (NSInteger)lines.count) frame->nextLineIn = MAX(0, lines[index + 1].start - ms) / 1000.f;
        }
    }
    NSInteger focus = frame->focusLine;
    frame->lineCount = lines.count;
    if (!_renderer.wantsLyrics || (_lyricSource == lines && _lyricFocus == focus)) return;
    _lyricSource = lines;
    _lyricFocus = focus;
    if (!_renderer.wantsWordAtlas) {
        SGKaraokeLine *line = (NSUInteger)focus < lines.count ? lines[focus] : nil;
        if (line != _line) {
            _line = line;
            [_renderer takeLyrics:line ? SGKaraokeLineText(line) : nil];
        }
        return;
    }
    if (!lines.count || timing == SGKaraokeTimingNone) {
        [_renderer takeLyricRows:nil timing:0];
        return;
    }
    NSMutableArray *rows = [NSMutableArray array];
    for (NSInteger i=focus-1; i<=focus+2; i++) {
        NSMutableArray *row = [NSMutableArray array];
        [rows addObject:row];
        if ((NSUInteger)i >= lines.count) continue;
        SGKaraokeLine *line = lines[i];
        for (SGKaraokeWord *word in line.words) {
            SGPortWord *w = [SGPortWord new];
            w.text = word.text;
            w.flags = word.joined;
            w.start = word.start*.001;
            w.end = MAX(word.start+1,word.end)*.001;
            [row addObject:w];
        }
    }
    [_renderer takeLyricRows:rows timing:timing == SGKaraokeTimingWords ? 2 : 1];
}

- (void)step:(CADisplayLink *)link {
    if (link != _link) return;
    if (![self eligible]) { [self stop]; return; }
    SPTPlayerState *state = SGPlayerState();
    CFTimeInterval now = CACurrentMediaTime();
    BOOL running = (state.isPlaying && !state.isPaused) ||
        (_shader.spot == SGShaderPortSpotTabBar && (!_shader.bundledTabEffect || now < _activeUntil));
    if ((link != nil) != running) { [self updateMotion]; return; }
    if (_shader.spot == SGShaderPortSpotTabBar && !_shader.bundledTabEffect && !_idle && now >= _activeUntil) [self updateMotion];
    if (link && now - _lastFrame < .92 / _frameRate) return;
    if (![_renderer beginFrame]) { _waitingForPermit = !link; return; }
    if (_hdr) [self updateHeadroom];
    _waitingForPermit = NO;
    CAMetalLayer *metal = (CAMetalLayer *)self.layer;
    SGPortFrame frame = SGPortSnapshot(self.bounds.size, metal.contentsScale);
    if (!link) _stillPosition = frame.position;
    frame.delta = link ? MIN(.1, now - _lastFrame) : 0;
    frame.time = (_frozenAt ?: now) - _started;
    frame.index = _index;
    _lastFrame = now;
    SGShaderPortFeed *feed = SGShaderPortCurrentFeed();
    SPTPlayerTrack *track = state.track;
    NSString *uri = SGURIString(track.URI);
    if (!_trackAt || (uri != _track && ![uri isEqual:_track])) {
        _track = uri;
        _askLyricsAt = 0;
        _lyricSource = nil;
        _lyricFocus = NSIntegerMin;
        _trackAt = now;
        _beatAt = _average = _bpm = _pulse = _beats = _sampleAt = 0;
        _barBeats = (SGBarBeats){0};
        _lastLyricBackground = 0;
        if (_lyricEnvelope) memset(_lyricEnvelope.mutableBytes,0,_lyricEnvelope.length);
        memset(_keys,0,sizeof(_keys));
        memset(_spectrum, 0, sizeof(_spectrum));
        memset(_wave, 0, sizeof(_wave));
        memset(_levels, 0, sizeof(_levels));
        if (_audioActive) _analysis = SGRShaderSound(0, (float[SGPortBands]){}, NULL, NULL, NULL);
        _index = frame.index = 0;
    }
    frame.sinceTrackChange = now-_trackAt;
    frame.tapX = _tapUV.x;
    frame.tapY = _tapUV.y;
    frame.tapAge = now-_tapAt;
    frame.tapStreak = _tapStreak;
    frame.tapCount = _tapCount;
    frame.newTaps = _newTaps;
    if (_contacts) frame.contacts = [_contacts frameAt:now size:frame.size];
    if (_shader.spot == SGShaderPortSpotTabBar && [self.superview conformsToProtocol:@protocol(SGPortRailHost)])
        frame.rail = [(id<SGPortRailHost>)self.superview railAt:now];
    if (frame.playing) _motion += frame.delta*(1+_pulse*.5f);
    frame.motion = _motion;
    UIEdgeInsets safe = self.safeAreaInsets;
    frame.safeArea = (simd_float4){safe.top,safe.right,safe.bottom,safe.left};
    if (!_shader.builtInPrism && _shader.spot == SGShaderPortSpotPlayer)
        SGRShaderElements(self, &frame, _renderer);
    CMDeviceMotion *motion = _tilt.deviceMotion;
    if (motion && !frame.reduceMotion) {
        frame.tiltX = motion.gravity.x;
        frame.tiltY = motion.gravity.y;
        CMRotationRate rate = motion.rotationRate;
        frame.gyro = (simd_float4){rate.x,rate.y,rate.z,0};
    }
    if (!_shader.builtInPrism) [_renderer takeFeed:feed];
    if (link && _renderer.wantsClip) {
        if (_shader.usesSceneVideo && frame.reduceMotion) {
            if (_sceneChecked) [self detachVideo];
        } else [self videoAt:link.targetTimestamp];
    }
    if (!_shader.builtInPrism && (_renderer.wantsLyrics || (_shader.spot == SGShaderPortSpotLyrics && !_shader.bundledLyricVisualiser))) [self playerLyrics:&frame at:now];
    frame.displayTarget = link.targetTimestamp;
    frame.lyricTextOnly = link && _shader.bundledLyricVisualiser && _backdrop.superlayer &&
        SGPortReuseLyricBackground(_lastLyricBackground,frame.displayTarget,_shader.fps);
    if (_audioActive && !frame.lyricTextOnly) {
        [self audio:&frame at:now];
        if (_shader.spot == SGShaderPortSpotTabBar && !_shader.bundledTabEffect && _sampleAt == now && (frame.bass || frame.mid || frame.treble)) {
            _activeUntil = now+railActivitySeconds;
            if (_idle) [self updateMotion];
        }
    }
    id<CAMetalDrawable> drawable = [metal nextDrawable];
    if (!drawable) {
        if (!_noDrawable) SGLog(@"shader port: %@ has no drawable", SGShaderPortLogName(_shader));
        _noDrawable = YES;
        [_renderer cancelFrame];
        return;
    }
    _noDrawable = NO;
    id<CAMetalDrawable> background = nil, split = nil;
    if (_shader.pairedBar && [self.superview conformsToProtocol:@protocol(SGPortBarLighting)]) {
        id<SGPortBarLighting> host = (id)self.superview;
        background = [self projectGlass:host.sg_miniPlayerGlass split:NO frame:&frame];
        UIView *partner = host.sg_splitPlate;
        split = [self projectGlass:partner split:YES frame:&frame];
        if (split && frame.rail.selection.w < 0)
            frame.rail.selection.w = ([(id<SGPortRailHost>)partner railAt:now]).selection.w + 1;
    } else if (!frame.lyricTextOnly) background = [self backdropFor:&frame];
    // The full-size opaque pass must never land in front of the player controls,
    // even during presentation when the background field has not attached yet.
    if (_shader.backgroundPass && !background && !frame.lyricTextOnly) {
        [_renderer cancelFrame];
        if (!_backdrop.superlayer) {
            [_page sg_restoreWords];
            _page = nil;
        }
        return;
    }
    if (_shader.linePass) {
        _page = (id)self.superview;
        [self maskLines];
        _renderer.lines = [_page sg_shaderLines:_shader device:_renderer.device frame:&frame];
        if (background || frame.lyricTextOnly) [self placeLinesInWindow:&frame];
        if (link && _lyricHz != frame.lyricHz) {
            _lyricHz = frame.lyricHz;
            [self updateMotion];
        }
    }
    _renderer.backdrop = background.texture;
    _renderer.split = split.texture;
    id<MTLCommandBuffer> command = [_renderer draw:frame into:drawable.texture opaque:NO];
    _renderer.backdrop = nil;
    _renderer.split = nil;
    if (!command) {
        if (_renderer.problem) [self fail:_renderer.failure message:_renderer.problem];
        else {
            [_page sg_restoreWords];
            _page = nil;
            SGLog(@"shader port: %@: %@", SGShaderPortLogName(_shader), SGL(@"clover.metal.frame", @"Could not encode the Metal frame."));
        }
        return;
    }
    BOOL player = _shader.workshop && _shader.spot == SGShaderPortSpotPlayer;
    BOOL first = _index++ == 0;
    BOOL takeField = !_ownsField && _shader.drawsBackground;
    BOOL coverPlayer = _shader.spot == SGShaderPortSpotLyrics && _shader.drawsBackground && ![activeLyrics containsObject:self];
    BOOL reveal = player && !_replacesCover;
    CVMetalTextureRef held = _video ? (CVMetalTextureRef)CFRetain(_video) : NULL;
    NSUInteger attempt = _attempt;
    float measuredRate = link && !_idle ? _frameRate : 0;
    __weak SGPortRenderer *renderer = _renderer;
    [command addCompletedHandler:^(id<MTLCommandBuffer> result) {
        if (held) CFRelease(held);
        BOOL completed = result.status == MTLCommandBufferStatusCompleted;
        double gpuSeconds = completed && measuredRate ? result.GPUEndTime-result.GPUStartTime : 0;
        NSError *error = result.error;
        dispatch_async(dispatch_get_main_queue(), ^{
            SGShaderPortView *view = self;
            if (!view->_renderer || view->_renderer != renderer || view.shader.problem) return;
            if (view->_waitingForPermit) [view requestFrame];
            if (view->_attempt != attempt) return;
            if (view->_link && measuredRate == view->_frameRate && SGPortMeasure(&view->_load,gpuSeconds,measuredRate))
                [view updateMotion];
            if (!completed) SGLog(@"shader port: GPU error: %@", SGErrorCode(error));
            // A buffer submitted just before suspension can be refused even after we resume.
            SGPortFailure failure = completed ? SGPortFailureNone : SGPortCommandFailure(error);
            if (!completed && failure != SGPortFailureSuspended) {
                // A single device fault need not be a bad shader. Give this pick one fresh renderer.
                static NSMutableSet<NSString *> *failed;
                if (failure == SGPortFailurePermanent) {
                    NSString *key = [NSString stringWithFormat:@"%ld:%@", (long)view.shader.spot, view.shader.identifier];
                    if (!failed) failed = [NSMutableSet set];
                    if (![failed containsObject:key]) {
                        [failed addObject:key];
                        [view fail:SGPortFailureRetryable message:error.localizedDescription];
                        view->_suppressed = NO;
                        [view requestFrame];
                        return;
                    }
                }
                [view fail:failure message:error.localizedDescription];
                return;
            }
            if (completed && (first || reveal || takeField || coverPlayer)) {
                BOOL visible = !view.hidden && [view eligible];
                BOOL takeLyrics = coverPlayer && visible && ![activeLyrics containsObject:view];
                if (takeLyrics) {
                    if (!activeLyrics) activeLyrics = [NSHashTable weakObjectsHashTable];
                    [activeLyrics addObject:view];
                }
                if (reveal && visible) view.replacesCover = YES;
                if (takeField && visible) [view setOwnedField:view.shader.backgroundPass ? view->_canvas : view.superview];
                if (takeLyrics) refreshPlayers();
                if (first) SGLog(@"shader port: first frame %@ on %@", SGShaderPortLogName(view.shader), NSStringFromClass(view.superview.class));
            }
        });
    }];
    if (background) {
        if (_shader.bundledLyricVisualiser) _lastLyricBackground = frame.displayTarget;
        [command presentDrawable:background];
    }
    if (split) [command presentDrawable:split];
    [command presentDrawable:drawable];
    [_contacts submitted];
    _newTaps = 0;
    [command commit];
}

- (void)dealloc {
    SGPortCancelPreparation(_preparation);
    SGPortCancelPreparation(_edrJob);
    [self stopInputs];
    [_backdrop removeFromSuperlayer];
    [_split removeFromSuperlayer];
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [_link invalidate];
}
@end

// A field, the fullscreen page and a landscape window can coexist. Never reparent the same
// CAMetalLayer among them. Remember even the hosts with no pick so enabling applies immediately.
BOOL SGShaderPortReplacesCover(UIView *host) {
    SGShaderPortView *view = objc_getAssociatedObject(host, &kViewKey);
    return view.replacesCover;
}

SGShaderPortCoverage SGShaderPortFieldCoverage(UIView *field) {
    if (!field) return SGShaderPortUncovered;
    for (SGShaderPortView *lyrics in activeLyrics) {
        SGShaderPortCoverage coverage = [lyrics coverageOf:field];
        if (coverage != SGShaderPortUncovered) return coverage;
    }
    SGShaderPortView *view = objc_getAssociatedObject(field, &kViewKey);
    return [view coverageOf:field];
}

void SGPortLyricsStage(UIView *page, UIView *player, CGRect stage, BOOL tucking) {
    if (!page) return;
    SGPortControlsStage *controls = nil;
    if (player) {
        controls = [SGPortControlsStage new];
        controls.player = player;
        controls.frame = stage;
        if (tucking) controls.locations = [(id<SGPortLyricsHost>)page sg_shaderFade].locations;
    }
    objc_setAssociatedObject(page, &kControlsStageKey, controls, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SGShaderPortView *view = objc_getAssociatedObject(page, &kViewKey);
    [UIView performWithoutAnimation:^{ [view maskLines]; }];
    [view requestFrame];
}

void SGPortLyricsChanged(UIView *host) {
    SGShaderPortView *view = objc_getAssociatedObject(host, &kViewKey);
    [view requestFrame];
}

void SGPortWakeRail(UIView *host) {
    SGShaderPortView *view = objc_getAssociatedObject(host, &kViewKey);
    [view wakeRail];
}

void SGShaderPortAttach(UIView *host, SGShaderPortSpot spot, BOOL onTop) {
    if (!host) return;
    if (!hosts) {
        hosts = [NSHashTable weakObjectsHashTable];
        [NSNotificationCenter.defaultCenter addObserverForName:SGShaderPortDidChangeNotification object:nil queue:nil
            usingBlock:^(NSNotification *note) {
                dispatch_block_t refresh = ^{
                    NSNumber *changed = note.object;
                    BOOL enabled = SGShaderPortOn();
                    [UIView performWithoutAnimation:^{
                        for (UIView *view in hosts.allObjects) {
                            NSNumber *spot = objc_getAssociatedObject(view, &kSpotKey);
                            BOOL field = [objc_getAssociatedObject(view, &kTopKey) boolValue];
                            if (!enabled) {
                                SGShaderPortAttach(view, spot.integerValue, field);
                                continue;
                            }
                            if (changed && ![spot isEqual:changed] && !(field &&
                                (changed.integerValue == SGShaderPortSpotPlayer || changed.integerValue == SGShaderPortSpotLyrics))) continue;
                            [view setNeedsLayout];
                            if (field) [view.superview setNeedsLayout];
                            if (view.window) {
                                if (field) [view.superview layoutIfNeeded];
                                [view layoutIfNeeded];
                            }
                        }
                    }];
                };
                if (NSThread.isMainThread) refresh();
                else dispatch_async(dispatch_get_main_queue(), refresh);
            }];
    }
    if (![objc_getAssociatedObject(host, &kSpotKey) isEqual:@(spot)]) {
        [hosts addObject:host];
        objc_setAssociatedObject(host, &kSpotKey, @(spot), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(host, &kTopKey, @(onTop), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    SGPortShader *pick = (spot == SGShaderPortSpotTabBar ? host.window != nil : SGShaderPortOn()) ? SGShaderPortPick(spot) : nil;
    if (spot == SGShaderPortSpotTabBar && [host conformsToProtocol:@protocol(SGPortRailHost)] &&
        !(pick.plates & [(id<SGPortRailHost>)host plate])) pick = nil;
    if (pick.bundledTabEffect && [host conformsToProtocol:@protocol(SGPortBarLighting)] &&
        [(id<SGPortBarLighting>)host secondary]) pick = nil;
    if (pick.linePass != [host conformsToProtocol:@protocol(SGPortLyricsHost)]) pick = nil;
    SGShaderPortView *view = objc_getAssociatedObject(host, &kViewKey);
    if (view.shader != pick) {
        [view stop];
        [view removeFromSuperview];
        view = pick ? [[SGShaderPortView alloc] initWithShader:pick] : nil;
        objc_setAssociatedObject(host, &kViewKey, view, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (view) {
            SGLog(@"shader port: attaching %@ to %@", SGShaderPortLogName(pick), NSStringFromClass(host.class));
            // The visualizer can bring itself to the front every layout. Avoid a reorder loop.
            if (onTop) view.layer.zPosition = 1;
            if (onTop) [host addSubview:view];
            else [host insertSubview:view atIndex:0];
        }
    }
    if (!view || view.shader.problem) return;
    CGRect frame = host.bounds;
    if (pick.backgroundPass && host.window) {
        frame = [host convertRect:host.window.bounds fromView:host.window];
    } else if (onTop && host.window) frame.size.height = host.window.bounds.size.height;
    if (!CGRectEqualToRect(view.frame, frame)) view.frame = frame;
    if (view.hidden || !view.window) [view updateMotion];
    if (pick.linePass) [view maskLines];
    if (!onTop && host.subviews.firstObject != view) [host sendSubviewToBack:view];
}
