#import "Shared/ShaderPort/SGPortHost.h"
#import "metal-failure.h"
#import "Shared/Player/PlayerState.h"
#import "../now-playing/artwork.h"
#import <QuartzCore/QuartzCore.h>

static NSInteger links, readers, drawableRequests;
static BOOL covered, playerVisible, failEncoding, reducedMotion, reducedTransparency;
extern BOOL harnessPlaying;
BOOL SGRedesignedUI(void) { return YES; }
void SGRNeedSpectrumReader(BOOL need) { readers += need ? 1 : -1; }
void SGRShaderElements(UIView *host, SGPortFrame *frame, SGPortRenderer *renderer) {}
BOOL SGRShaderHostVisible(UIView *host, SGShaderPortSpot spot) {
    return !covered && !(spot == SGShaderPortSpotTabBar && playerVisible);
}
NSNotificationName const SGRPlayerVisibilityDidChangeNotification = @"fixture.visibility";
static AVPlayerItem *motionItem;
NSNotificationName const SGPortSceneVideoChanged = @"scene-video";
NSURL *SGPortSceneVideoURL(SGPortShader *shader) { return nil; }
AVPlayerItem *SGRShaderMotionItem(void) { return motionItem; }
void SGPortOwnField(UIView *shader, UIView *field) {}
void SGPortCoverChanged(UIView *field) {}

@interface FrameClock : NSObject
@property CAFrameRateRange preferredFrameRateRange;
@property CFTimeInterval targetTimestamp;
@end
static __weak FrameClock *lastClock;
@implementation FrameClock
+ (instancetype)displayLinkWithTarget:(id)target selector:(SEL)selector { return [self new]; }
- (void)addToRunLoop:(NSRunLoop *)loop forMode:(NSString *)mode { links++; lastClock = self; }
- (void)invalidate { links--; }
@end

// Render into a readable Metal texture without a WindowServer drawable. Only presentation
// and the command-buffer result are controlled by the fixture.
static NSError *injected;
static dispatch_block_t deliverFailure;
static NSUInteger submissions;
static SGPortLineRecord renderedLine;
@interface OffscreenCommand : NSObject
@property id<MTLCommandBuffer> buffer;
@property (copy) MTLCommandBufferHandler reply;
@property NSError *error;
@end
@implementation OffscreenCommand
- (void)addCompletedHandler:(MTLCommandBufferHandler)reply { self.reply = reply; }
- (void)presentDrawable:(id)drawable {}
- (MTLCommandBufferStatus)status { return MTLCommandBufferStatusError; }
- (void)commit {
    submissions++;
    [_buffer commit];
    [_buffer waitUntilCompleted];
    HARNESS_CHECK(_buffer.status == MTLCommandBufferStatusCompleted);
    if (!injected) { _reply(_buffer); return; }
    self.error = injected;
    injected = nil;
    deliverFailure = ^{ self.reply((id)self); };
}
@end
static void (^beforeDelivery)(SGPortRenderer *);
static __weak SGPortRenderer *drawnRenderer;
@interface OffscreenRenderer : SGPortRenderer
@property BOOL permitsHeld;
@end
@implementation OffscreenRenderer
- (BOOL)beginFrame { return !self.permitsHeld && [super beginFrame]; }
- (instancetype)initWithShader:(SGPortShader *)shader job:(NSProgress *)job {
    if (!(self = [super initWithShader:shader job:job])) return nil;
    // Enqueue ahead of the engine's delivery on the same main queue.
    dispatch_async(dispatch_get_main_queue(), ^{
        if (beforeDelivery) beforeDelivery(self);
    });
    return self;
}
- (id<MTLCommandBuffer>)draw:(SGPortFrame)frame into:(id<MTLTexture>)texture opaque:(BOOL)opaque {
    drawnRenderer = self;
    if (failEncoding) {
        [self cancelFrame];
        return nil;
    }
    OffscreenCommand *command = [OffscreenCommand new];
    command.buffer = [super draw:frame into:texture opaque:opaque];
    HARNESS_CHECK(command.buffer);
    if (self.lines.count) renderedLine = self.lines.firstObject.record;
    return (id)command;
}
@end
@interface TiltSensor : NSObject
@property BOOL deviceMotionActive;
@property NSTimeInterval deviceMotionUpdateInterval;
@end
@implementation TiltSensor
- (BOOL)isDeviceMotionAvailable { return YES; }
- (void)startDeviceMotionUpdates { _deviceMotionActive = YES; }
- (void)stopDeviceMotionUpdates { _deviceMotionActive = NO; }
- (BOOL)isDeviceMotionActive { return _deviceMotionActive; }
- (id)deviceMotion { return nil; }
@end
@interface Power : NSObject
@property BOOL lowPowerModeEnabled;
@property NSProcessInfoThermalState thermalState;
@end
@implementation Power
+ (Power *)processInfo {
    static Power *power;
    if (!power) power = [Power new];
    return power;
}
@end
@interface TestLayer : CAMetalLayer
@property BOOL render;
@property id<MTLTexture> texture;
@end
#define CAMetalLayer TestLayer
#define NSProcessInfo Power
#define UIAccessibilityIsReduceMotionEnabled() reducedMotion
#define UIAccessibilityIsReduceTransparencyEnabled() reducedTransparency
#define SGPortRenderer OffscreenRenderer
#define CADisplayLink FrameClock
static CFTimeInterval advanceSeconds;
#define CACurrentMediaTime() (CACurrentMediaTime()+advanceSeconds)
#import "Shared/ShaderPort/SGShaderPortEngine.m"
#undef CACurrentMediaTime
#undef CADisplayLink
#undef SGPortRenderer
#undef UIAccessibilityIsReduceMotionEnabled
#undef UIAccessibilityIsReduceTransparencyEnabled
#undef NSProcessInfo
#undef CAMetalLayer

@interface Screen : NSObject
@property CGRect bounds;
@property UIEdgeInsets safeAreaInsets;
@property UISceneActivationState activationState;
@property CGFloat currentEDRHeadroom, potentialEDRHeadroom;
@end
@implementation Screen
- (id)windowScene { return self; }
- (id)screen { return self; }
- (NSInteger)maximumFramesPerSecond { return 120; }
- (CGFloat)scale { return 2; }
@end
@implementation TestLayer
+ (instancetype)layer {
    TestLayer *layer = [super layer];
    layer.render = YES;
    layer.contentsScale = 2;
    return layer;
}
- (id<CAMetalDrawable>)nextDrawable {
    drawableRequests++;
    if (!_render) return nil;
    MTLTextureDescriptor *desc = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:self.pixelFormat
        width:self.bounds.size.width*self.contentsScale height:self.bounds.size.height*self.contentsScale mipmapped:NO];
    desc.usage = MTLTextureUsageRenderTarget;
    desc.storageMode = MTLStorageModeShared;
    self.texture = [self.device newTextureWithDescriptor:desc];
    return (id)self;
}
- (NSInteger)firstInk {
    NSUInteger width = _texture.width, height = _texture.height;
    NSMutableData *rgba = [NSMutableData dataWithLength:width*height*4];
    [_texture getBytes:rgba.mutableBytes bytesPerRow:width*4 fromRegion:MTLRegionMake2D(0,0,width,height) mipmapLevel:0];
    for (NSUInteger i = 0; i < width*height; i++)
        if (((const uint8_t *)rgba.bytes)[4*i+3]) return i/width;
    HARNESS_FAIL(@"missing shader glyphs");
}
@end
@interface TestSurface : SGShaderPortView
@property (nonatomic) Screen *display;
@property BOOL surfaceHidden;
@end
@implementation TestSurface
+ (Class)layerClass { return TestLayer.class; }
- (void)setDisplay:(Screen *)display {
    _display = display;
    display.bounds = self.bounds;
    [self didMoveToWindow];
}
- (UIWindow *)window { return (id)self.display; }
- (CGRect)convertRect:(CGRect)rect fromView:(UIView *)view {
    return view && view == (id)self.display ? rect : [super convertRect:rect fromView:view];
}
- (void)removeFromSuperview {
    self.display = nil;
    [super removeFromSuperview];
}
- (BOOL)isHidden { return self.surfaceHidden; }
- (void)setHidden:(BOOL)value { self.surfaceHidden = value; }
@end

static dispatch_block_t heldGPUError(TestSurface *view, MTLCommandBufferError code) {
    injected = [NSError errorWithDomain:MTLCommandBufferErrorDomain code:code userInfo:nil];
    [view requestFrame];
    HARNESS_AWAIT(deliverFailure != nil);
    dispatch_block_t completion = deliverFailure;
    deliverFailure = nil;
    return completion;
}

static BOOL SGRKaraokeReadsRightToLeft(NSString *text) { return NO; }
#import "Redesigned/ShaderPort/SGRShaderAtlas.inc"

@interface SGRKaraokeLineView : UIView
@property NSArray<UIView *> *lyricWords;
@property NSArray<UIView *> *lyricGlyphs;
@property SGKaraokeLine *line;
@property BOOL right;
@property CGFloat blur;
@end
@implementation SGRKaraokeLineView
@end

static uint8_t maskAlpha(CALayer *mask, CGFloat y) {
    uint8_t rgba[4] = {};
    CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(rgba, 1, 1, 8, 4, rgb, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGContextTranslateCTM(context, 0, -y);
    [mask renderInContext:context];
    CGContextRelease(context);
    CGColorSpaceRelease(rgb);
    return rgba[3];
}

enum { SGRLyricsPlacePlayer = 1 };
static UIView *SGRPlayerField(void) { return nil; }
static CAFrameRateRange lyricsFrameRate(void) { return CAFrameRateRangeMake(30,60,60); }
@interface TestPage : UIView <SGPortLyricsHost, UIScrollViewDelegate>
@property NSInteger sizePlace;
@property UIView *shaderCanvas;
- (void)exercise:(SGPortShader *)shader;
@end
@implementation TestPage {
    SGRShaderLyricsState *_shaderState;
    UIScrollView *_scroll;
    NSDictionary *_shown;
    NSArray<SGKaraokeLine *> *_lines;
    NSInteger _focus, _openBreak;
    CGFloat _fontSize, _margin;
    double _clock, _clockTime, _stillSince, _seekAt;
    BOOL _browsing, _sweepsEstimates, _plain;
    CAGradientLayer *_fade;
    UIView *_sing, *_extrasBox, *_rotateBox, *_statusBox, *_study;
    BOOL _extrasHidden, _behindMic;
    CGFloat _micScrollClearance;
    CGFloat _anchorTop;
    struct { BOOL study; } _style;
}
- (void)placeLinesWithBudget:(NSTimeInterval)budget {}
- (void)updateScrollExtent {}
#define SGHidden(key) _behindMic
#import "Redesigned/Lyrics/SGRKaraokeFade.inc"
#undef SGHidden
- (CGFloat)restingAnchor { return 0; }
#import "Redesigned/ShaderPort/SGRShaderLines.inc"
- (void)scrollViewDidScroll:(UIScrollView *)scrollView { [self sg_syncShaderGeometry]; }

- (TestSurface *)attach:(SGPortShader *)shader {
    _fade = karaokeFade();
    _scroll.layer.mask = _fade;
    SGShaderPortAttach(self, SGShaderPortSpotLyrics, NO);
    TestSurface *view = [[TestSurface alloc] initWithShader:shader];
    view.frame = self.bounds;
    ((TestLayer *)view.layer).render = YES;
    [self insertSubview:view atIndex:0];
    objc_setAssociatedObject(self, &kViewKey, view, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [view maskLines];
    view.display = [Screen new];
    view.display.activationState = UISceneActivationStateForegroundActive;
    return view;
}

- (void)exerciseClearance:(TestSurface *)view {
    _scroll.contentInset = UIEdgeInsetsMake(200, 0, 0, 0);
    self.sizePlace = SGRLyricsPlacePlayer;
    _anchorTop = 40;
    [self addSubview:_extrasBox = [[UIView alloc] initWithFrame:CGRectMake(0, 264, 40, 40)]];
    [self addSubview:_sing = [[UIView alloc] initWithFrame:CGRectMake(200, 280, 40, 40)]];
    [self clearBottomRow];
    _scroll.contentOffset = CGPointMake(0, 138);
    HARNESS_AWAIT(renderedLine.rect.y == -38);
    CALayer *mask = view.layer.mask;
    HARNESS_CHECK(mask && CGRectEqualToRect(mask.frame, self.bounds));
    HARNESS_CHECK(renderedLine.fade == .5f && maskAlpha(mask, 10) == 0 && maskAlpha(mask, 40) == 255);
    _scroll.contentOffset = CGPointMake(0, 148);
    HARNESS_AWAIT(renderedLine.rect.y == -48);
    HARNESS_CHECK(renderedLine.fade == 0);
    _anchorTop = 4;
    [self clearBottomRow];
    HARNESS_AWAIT(renderedLine.fade == 8.f/28);
    HARNESS_CHECK(maskAlpha(mask, 10) > 0);

    _scroll.contentOffset = CGPointMake(0, -140);
    HARNESS_AWAIT(renderedLine.rect.y == 240);
    HARNESS_CHECK(renderedLine.fade == .5f && maskAlpha(mask, 256) == 0);
    _extrasBox.userInteractionEnabled = _sing.userInteractionEnabled = NO;
    [self clearBottomRow];
    HARNESS_AWAIT(renderedLine.fade == 1);
    HARNESS_CHECK(maskAlpha(mask, 280) == 255 && !links);
    _sing.userInteractionEnabled = YES;
    [self clearBottomRow];
    HARNESS_AWAIT(maskAlpha(mask, 272) == 0);
    HARNESS_CHECK(renderedLine.fade == 1 && maskAlpha(mask, 260) > 0);
    _behindMic = YES;
    [self clearBottomRow];
    HARNESS_CHECK(maskAlpha(mask, 272) == 0);
    _extrasHidden = YES;
    _extrasBox.userInteractionEnabled = YES;
    [self clearBottomRow];
    HARNESS_AWAIT(maskAlpha(mask, 256) == 0);
    _extrasBox.userInteractionEnabled = NO;
    [self addSubview:_statusBox = [UIView new]];
    [self clearBottomRow];
    HARNESS_AWAIT(maskAlpha(mask, 272) == 0 && maskAlpha(mask, 260) > 0);
    _statusBox.userInteractionEnabled = NO;
    _style.study = YES;
    [self clearBottomRow];
    _scroll.contentOffset = CGPointMake(0, -179);
    HARNESS_AWAIT(renderedLine.rect.y == 279);
    HARNESS_CHECK(renderedLine.fade == 1 && maskAlpha(mask, 279) == 255 && maskAlpha(mask, 280) == 0);
    _scroll.contentOffset = CGPointMake(0, -180);
    HARNESS_AWAIT(renderedLine.rect.y == 280);
    HARNESS_CHECK(renderedLine.fade == 0);
    _style.study = NO;
    self.sizePlace = 0;
    [self clearBottomRow];
    _scroll.contentOffset = CGPointMake(0, 144);
    HARNESS_AWAIT(renderedLine.rect.y == -44);
    HARNESS_CHECK(renderedLine.fade == .5f && maskAlpha(mask, 272) == 0 && !links);
}

- (void)exerciseTuck:(TestSurface *)view {
    UIView *player = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
    [player addSubview:self];
    CGRect visible = CGRectMake(0, 160, 390, 420);
    CGRect alone = CGRectMake(0, 55, 390, 747);
    self.sizePlace = SGRLyricsPlacePlayer;
    _style.study = NO;
    _extrasHidden = NO;
    _behindMic = YES;
    _anchorTop = 40;
    _sing.frame = CGRectMake(320, 350, 40, 40);
    void (^layout)(CGRect) = ^(CGRect frame) {
        self.frame = frame;
        view.frame = [self convertRect:player.bounds fromView:player];
        [self clearBottomRow];
        [view maskLines];
    };
    layout(visible);
    CALayer *mask = view.layer.mask;
    HARNESS_CHECK(CGRectEqualToRect(mask.frame, visible) && maskAlpha(mask, 350) == 0);
    SGPortLyricsStage(self, player, visible, YES);
    _extrasHidden = YES;
    _anchorTop = 0;
    _sing.frame = CGRectMake(320, 677, 40, 40);
    layout(CGRectMake(0, 105, 390, 580));
    HARNESS_CHECK(CGRectEqualToRect(mask.frame, visible));
    NSUInteger before = submissions;
    layout(alone);
    HARNESS_AWAIT(submissions > before);
    HARNESS_CHECK(CGRectEqualToRect(mask.frame, visible) && maskAlpha(mask, 350) == 0 && !links);
    SGPortFrame frame = SGPortSnapshot(view.bounds.size, 2);
    [view placeLinesInWindow:&frame];
    HARNESS_CHECK(CGRectEqualToRect(drawnRenderer.stagePixels, CGRectMake(0, 110, 780, 1494)));
    SGPortLyricsStage(self, nil, CGRectZero, NO);
    HARNESS_CHECK(CGRectEqualToRect(mask.frame, alone) && maskAlpha(mask, 100) == 255 && maskAlpha(mask, 677) > 0);
    _behindMic = NO;
    [self clearBottomRow];
    HARNESS_AWAIT(maskAlpha(mask, 677) == 0);
    _behindMic = YES;
    [self clearBottomRow];
    HARNESS_AWAIT(maskAlpha(mask, 677) > 0 && maskAlpha(mask, 677) < 255);
    SGPortLyricsStage(self, player, visible, NO);
    HARNESS_CHECK(CGRectEqualToRect(mask.frame, visible));
    _anchorTop = 40;
    _extrasHidden = NO;
    _sing.frame = CGRectMake(320, 350, 40, 40);
    layout(visible);
    SGPortLyricsStage(self, nil, CGRectZero, NO);
    HARNESS_CHECK(CGRectEqualToRect(mask.frame, visible) && maskAlpha(mask, 350) == 0);
    [self removeFromSuperview];
}

- (void)exercise:(SGPortShader *)shader {
    SGRKaraokeLineView *row = [[SGRKaraokeLineView alloc] initWithFrame:CGRectMake(0, 100, 200, 60)];
    NSInteger originalPosition = SGKaraokePositionMs();
    harnessPosition(1000);
    row.line = lineOf(@"夜", 0, 5000);
    row.line.words = [row.line.words arrayByAddingObjectsFromArray:lineOf(@"空", 5000, 10000).words];
    row.line.end = 10000;
    UIView *word = [[UIView alloc] initWithFrame:CGRectMake(0, 12, 40, 30)];
    UIView *glyphs = [[UIView alloc] initWithFrame:word.bounds];
    UILabel *reading = [[UILabel alloc] initWithFrame:CGRectMake(0, -12, 40, 12)];
    reading.text = @"よる";
    [word addSubview:glyphs];
    [word addSubview:reading];
    UIView *second = [[UIView alloc] initWithFrame:CGRectOffset(word.frame, 40, 0)];
    UIView *secondGlyphs = [[UIView alloc] initWithFrame:second.bounds];
    [second addSubview:secondGlyphs];
    row.lyricWords = @[word, second];
    row.lyricGlyphs = @[glyphs, secondGlyphs];
    [row addSubview:word];
    [row addSubview:second];
    [row addSubview:[[UILabel alloc] initWithFrame:CGRectMake(0, 42, 100, 18)]];
    _fontSize = 24;
    _lines = @[row.line];
    _shown = @{@0:row};
    _scroll = [[UIScrollView alloc] initWithFrame:self.bounds];
    _scroll.contentSize = CGSizeMake(240, 640);
    _scroll.delegate = self;
    [self addSubview:_scroll];
    [_scroll addSubview:row];
    TestSurface *view = [self attach:shader];
    TestLayer *layer = (id)view.layer;
    HARNESS_AWAIT(glyphs.layer.mask || shader.problem);
    HARNESS_CHECK(!shader.problem && !links);
    HARNESS_CHECK(!row.layer.mask && !word.layer.mask && !row.subviews.lastObject.layer.mask);
    HARNESS_CHECK(!reading.layer.mask && !reading.hidden && !word.hidden && reading.alpha > 0);
    NSInteger initial = layer.firstInk;
    _scroll.contentOffset = CGPointMake(0, 50);
    drainMain();
    HARNESS_CHECK(layer.firstInk == initial - 50*layer.contentsScale && !links);
    NSUInteger settled = submissions;
    HARNESS_CHECK(renderedLine.activeWord == 0);
    harnessPosition(7500);
    [view playerStateDidReport:SGPlayerState()];
    drainMain();
    HARNESS_CHECK(renderedLine.activeWord == 1 && renderedLine.progress == .75f && glyphs.layer.mask);
    HARNESS_CHECK(!links && !readers && submissions == settled + 1);
    settled = submissions;
    [view playerStateDidReport:SGPlayerState()];
    [self sg_syncShaderGeometry];
    drainMain();
    HARNESS_CHECK(!links && submissions == settled);
    failEncoding = YES;
    harnessPosition(2500);
    [view playerStateDidReport:SGPlayerState()];
    drainMain();
    failEncoding = NO;
    HARNESS_CHECK(!glyphs.layer.mask && !secondGlyphs.layer.mask && !shader.problem && !links);
    harnessPosition(1000);
    [view playerStateDidReport:SGPlayerState()];
    // Restoring native words discarded the atlas; its rebuild requests another frame.
    HARNESS_AWAIT(glyphs.layer.mask || shader.problem);
    HARNESS_CHECK(!shader.problem && !links && secondGlyphs.layer.mask && renderedLine.activeWord == 0 && renderedLine.progress == .1f);
    settled = submissions;
    self.hidden = YES;
    HARNESS_CHECK(view.hidden && !glyphs.layer.mask && !secondGlyphs.layer.mask);
    self.hidden = NO;
    HARNESS_AWAIT(glyphs.layer.mask || shader.problem);
    HARNESS_CHECK(!view.hidden && !shader.problem && secondGlyphs.layer.mask && submissions > settled);
    HARNESS_CHECK(layer.firstInk == initial - 50*layer.contentsScale && !links && !readers);
    [self exerciseClearance:view];
    [self exerciseTuck:view];
    self.hidden = YES;
    HARNESS_CHECK(view.hidden && !glyphs.layer.mask && !secondGlyphs.layer.mask && !links && !readers);
    self.hidden = NO;
    HARNESS_AWAIT(glyphs.layer.mask || shader.problem);
    SGShaderPortAttach(self, SGShaderPortSpotLyrics, NO);
    HARNESS_CHECK(!view.superview && !glyphs.layer.mask && !reading.layer.mask && !reading.hidden);
    harnessPosition(originalPosition);
}

- (void)exerciseFailure:(SGPortShader *)shader {
    TestPage *other = [[TestPage alloc] initWithFrame:self.bounds];
    TestSurface *first = [self attach:shader], *second = [other attach:shader];
    TestLayer *a = (id)first.layer, *b = (id)second.layer;
    HARNESS_AWAIT(a.texture && b.texture);
    drainMain();
    heldGPUError(first, MTLCommandBufferErrorNotPermitted)();
    drainMain();
    HARNESS_CHECK(!shader.problem && first.superview && second.superview);
    dispatch_block_t fault = heldGPUError(first, MTLCommandBufferErrorInvalidResource);
    NSUInteger failedFrame = submissions;
    a.texture = b.texture = nil;
    fault();
    HARNESS_AWAIT(shader.problem || (a.texture && submissions > failedFrame));
    HARNESS_CHECK(!shader.problem && !first.hidden && first.superview == self);
    NSUInteger recovered = submissions;
    SGPortLyricsChanged(other);
    HARNESS_AWAIT(b.texture && submissions > recovered);
    HARNESS_CHECK(!second.hidden && second.superview == other);
    dispatch_block_t repeat = heldGPUError(second, MTLCommandBufferErrorInvalidResource);
    harnessPlaying = YES;
    [first playerStateDidChange:SGPlayerState()];
    [second playerStateDidChange:SGPlayerState()];
    HARNESS_CHECK(links == 2);
    repeat();
    drainMain();
    HARNESS_CHECK(shader.problem && !links && !first.superview && !second.superview);
    NSUInteger stopped = submissions;
    harnessPlaying = NO;
    [first playerStateDidChange:SGPlayerState()];
    [second playerStateDidChange:SGPlayerState()];
    drainMain();
    HARNESS_CHECK(submissions == stopped);
}
@end

static void checkDeallocation(SGPortShader *shader) {
    SGPortRenderer *renderer = [[SGPortRenderer alloc] initWithShader:shader];
    motionItem = [AVPlayerItem playerItemWithAsset:[AVMutableComposition composition]];
    __weak TestSurface *released;
    @autoreleasepool {
        TestSurface *view = [[TestSurface alloc] initWithFrame:CGRectZero];
        released = view;
        [view setValue:renderer forKey:@"renderer"];
        [view startInputs];
        [view videoAt:CACurrentMediaTime()];
        renderer.clip = [renderer.device newTextureWithDescriptor:[MTLTextureDescriptor
            texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm width:2 height:2 mipmapped:NO]];
        HARNESS_CHECK(readers == 1 && motionItem.outputs.count == 1 && renderer.clip);
    }
    HARNESS_CHECK(!released && !readers && !motionItem.outputs.count && !renderer.clip);
    motionItem = nil;
}

static void checkHDR(void) {
    NSInteger originalPosition = SGKaraokePositionMs();
    harnessPosition(1000);
    SGPortShader *shader = [SGPortShader new];
    shader.spot = SGShaderPortSpotPlayer;
    shader.source = @"#include <metal_stdlib>\nusing namespace metal;\n"
        "vertex float4 port_vertex(uint i [[vertex_id]]) {return float4(float2((i<<1)&2u,i&2u)*2-1,0,1);}\n"
        "fragment float4 port_fragment(float4 p [[position]],"
        "texture2d<float> cloverLyricsTexture [[texture(0)]],texture2d<float> cloverTextTexture [[texture(1)]],"
        "texture2d<float> cloverArtworkTexture [[texture(2)]],"
        "texture2d<float> cloverImage0 [[texture(12)]],texture2d<float> cloverImage1 [[texture(13)]],"
        "texture2d<float> cloverImage2 [[texture(14)]],texture2d<float> cloverImage3 [[texture(15)]]) {"
        "if (min(cloverLyricsTexture.get_width(),min(cloverTextTexture.get_width(),cloverArtworkTexture.get_width())) < 2"
        " || min(min(cloverImage0.get_width(),cloverImage1.get_width()),"
        "min(cloverImage2.get_width(),cloverImage3.get_width())) < 2) return float4(0);"
        "return p.x < 1 ? float4(.5,0,0,.5) : float4(.5,.5,.5,1);}";
    NSURL *file = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString]];
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1;
    UIGraphicsImageRenderer *image = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(2,2) format:format];
    HARNESS_CHECK([[image PNGDataWithActions:^(UIGraphicsImageRendererContext *context) {}] writeToURL:file atomically:YES]);
    shader.imageFiles = @{@0:file,@1:file,@2:file,@3:file};
    UIView *host = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 8, 8)];
    TestSurface *view = [[TestSurface alloc] initWithShader:shader];
    view.frame = host.bounds;
    [host addSubview:view];
    view.display = [Screen new];
    view.display.activationState = UISceneActivationStateForegroundActive;
    view.display.potentialEDRHeadroom = 4;
    view.display.currentEDRHeadroom = 3;
    TestLayer *layer = (id)view.layer;
    layer.render = YES;
    HARNESS_AWAIT(layer.texture || shader.problem);
    HARNESS_CHECK([NSFileManager.defaultManager removeItemAtURL:file error:nil]);
    HARNESS_CHECK(!shader.problem && layer.texture.pixelFormat == MTLPixelFormatBGRA8Unorm && !layer.wantsExtendedDynamicRangeContent);
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    NSInteger requests = drawableRequests;
    NSUInteger frames = submissions;
    Power.processInfo.thermalState = NSProcessInfoThermalStateSerious;
    [center postNotificationName:NSProcessInfoThermalStateDidChangeNotification object:nil];
    drainMain();
    reducedTransparency = YES;
    [center postNotificationName:UIAccessibilityReduceTransparencyStatusDidChangeNotification object:nil];
    drainMain();
    HARNESS_CHECK(!links && drawableRequests == requests && submissions == frames);
    Power.processInfo.thermalState = NSProcessInfoThermalStateNominal;
    reducedTransparency = NO;
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setBool:YES forKey:SGKeyShaderPortHDR];
    SGPortCompileMetrics before = SGPortCompilation();
    SGShaderPortChanged();
    HARNESS_AWAIT(layer.texture.pixelFormat == MTLPixelFormatRGBA16Float);
    HARNESS_CHECK(SGPortCompilation().mainCompiles == before.mainCompiles);
    HARNESS_CHECK(layer.wantsExtendedDynamicRangeContent && layer.texture.pixelFormat == MTLPixelFormatRGBA16Float);
    HARNESS_CHECK(CFEqual(CGColorSpaceGetName(layer.colorspace), kCGColorSpaceExtendedLinearSRGB));
    __fp16 pixels[8];
    [layer.texture getBytes:pixels bytesPerRow:sizeof(pixels) fromRegion:MTLRegionMake2D(0,0,2,1) mipmapLevel:0];
    HARNESS_CHECK(fabs(pixels[0]-1.5) < .01 && fabs(pixels[3]-.5) < .01 && fabs(pixels[4]-.216) < .005 && pixels[7] == 1);
    SGPortRenderer *renderer = drawnRenderer;
    NSArray *keys = @[@"lyrics", @"artwork", @"text"];
    NSDictionary *inputs = [renderer dictionaryWithValuesForKeys:keys];
    HARNESS_CHECK(![inputs.allValues containsObject:NSNull.null]);
    HARNESS_CHECK([renderer valueForKey:@"scene"]);
    [center postNotificationName:UIApplicationDidReceiveMemoryWarningNotification object:nil];
    HARNESS_CHECK(![renderer valueForKey:@"scene"] && !view.hidden);
    HARNESS_CHECK([inputs isEqual:[renderer dictionaryWithValuesForKeys:keys]]);
    [view requestFrame];
    drainMain();
    HARNESS_CHECK([renderer valueForKey:@"scene"]);
    [layer.texture getBytes:pixels bytesPerRow:sizeof(pixels) fromRegion:MTLRegionMake2D(0,0,2,1) mipmapLevel:0];
    HARNESS_CHECK(pixels[7] == 1);
    for (NSString *event in @[UIApplicationDidEnterBackgroundNotification, UISceneDidEnterBackgroundNotification]) {
        BOOL scene = [event isEqual:UISceneDidEnterBackgroundNotification];
        [center postNotificationName:event object:scene ? view.display : nil];
        HARNESS_CHECK(view.hidden && ![renderer valueForKey:@"scene"]);
        [center postNotificationName:UIApplicationDidReceiveMemoryWarningNotification object:nil];
        HARNESS_CHECK(view.hidden && [inputs isEqual:[renderer dictionaryWithValuesForKeys:keys]]);
        [center postNotificationName:scene ? UISceneDidActivateNotification : UIApplicationDidBecomeActiveNotification
                              object:scene ? view.display : nil];
        HARNESS_AWAIT([renderer valueForKey:@"scene"] && layer.texture.pixelFormat == MTLPixelFormatRGBA16Float);
        HARNESS_CHECK(!view.hidden && [renderer valueForKey:@"scene"] && layer.texture.pixelFormat == MTLPixelFormatRGBA16Float);
        HARNESS_CHECK([inputs isEqual:[renderer dictionaryWithValuesForKeys:keys]]);
        [layer.texture getBytes:pixels bytesPerRow:sizeof(pixels) fromRegion:MTLRegionMake2D(0,0,2,1) mipmapLevel:0];
        HARNESS_CHECK(pixels[7] == 1);
    }
    for (NSString *name in @[UIScreenBrightnessDidChangeNotification, NSProcessInfoThermalStateDidChangeNotification,
                              UIAccessibilityReduceTransparencyStatusDidChangeNotification, NSProcessInfoPowerStateDidChangeNotification]) {
        view.display.potentialEDRHeadroom = [name isEqual:UIScreenBrightnessDidChangeNotification] ? 1 : 4;
        Power.processInfo.thermalState = [name isEqual:NSProcessInfoThermalStateDidChangeNotification] ? NSProcessInfoThermalStateSerious : NSProcessInfoThermalStateNominal;
        reducedTransparency = [name isEqual:UIAccessibilityReduceTransparencyStatusDidChangeNotification];
        Power.processInfo.lowPowerModeEnabled = [name isEqual:NSProcessInfoPowerStateDidChangeNotification];
        [center postNotificationName:name object:nil];
        drainMain();
        HARNESS_CHECK(!layer.wantsExtendedDynamicRangeContent && layer.pixelFormat == MTLPixelFormatBGRA8Unorm);
        view.display.potentialEDRHeadroom = 4;
        Power.processInfo.thermalState = NSProcessInfoThermalStateNominal;
        reducedTransparency = Power.processInfo.lowPowerModeEnabled = NO;
        [center postNotificationName:name object:nil];
        HARNESS_AWAIT(layer.wantsExtendedDynamicRangeContent && layer.texture.pixelFormat == MTLPixelFormatRGBA16Float);
    }
    HARNESS_CHECK(SGPortCompilation().pipelines == before.pipelines + 1);
    [defaults removeObjectForKey:SGKeyShaderPortHDR];
    SGShaderPortChanged();
    drainMain();
    HARNESS_CHECK(!layer.wantsExtendedDynamicRangeContent && layer.texture.pixelFormat == MTLPixelFormatBGRA8Unorm);
    [view removeFromSuperview];
    harnessPosition(originalPosition);
}

extern void checkLyricsMotionDemand(UIView *field, dispatch_block_t removeBackdrop);
static void checkBackdropRecovery(SGPortShader *line) {
    SGPortShader *stage = [SGPortShader new];
    stage.spot = SGShaderPortSpotLyrics;
    stage.linePass = stage.backgroundPass = YES;
    stage.source = [line.source stringByAppendingString:
        @"\nvertex float4 cloverBackgroundVertex(uint i [[vertex_id]]) {return float4(float2((i<<1)&2u,i&2u)*2-1,0,1);}"
        "fragment float4 cloverBackgroundFragment(float4 p [[position]], texture2d<float> cloverLineMapTexture [[texture(6)]],"
        "texture2d<float> cloverPreviousTexture [[texture(5)]]) {"
        "return float4(cloverLineMapTexture.read(uint2(p.xy/4)).r,cloverPreviousTexture.read(uint2(p.xy)).g,.5,1);}"];
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setBool:YES forKey:SGKeyShaderPortHDR];
    TestPage *page = [[TestPage alloc] initWithFrame:CGRectMake(0,0,16,16)];
    TestSurface *view = [page attach:stage];
    page.shaderCanvas = view;
    view.display.bounds = page.bounds;
    view.display.potentialEDRHeadroom = view.display.currentEDRHeadroom = 2;
    HARNESS_AWAIT(((TestLayer *)[view valueForKey:@"backdrop"]).texture.pixelFormat == MTLPixelFormatRGBA16Float || stage.problem);
    HARNESS_CHECK(!stage.problem);
    SGPortRenderer *renderer = [view valueForKey:@"renderer"];
    NSArray *targets = @[@"scene", @"sceneBackdrop", @"previous", @"background", @"map"];
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    for (NSString *event in @[UIApplicationDidReceiveMemoryWarningNotification, UIApplicationDidEnterBackgroundNotification]) {
        TestLayer *old = [view valueForKey:@"backdrop"];
        HARNESS_CHECK(old.superlayer == view.layer && old.texture);
        for (NSString *key in targets) HARNESS_CHECK([renderer valueForKey:key]);
        [center postNotificationName:event object:nil];
        for (NSString *key in targets) HARNESS_CHECK(![renderer valueForKey:key]);
        if ([event isEqual:UIApplicationDidEnterBackgroundNotification]) {
            HARNESS_CHECK(!old.superlayer && ![view valueForKey:@"backdrop"]);
            [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
        } else {
            HARNESS_CHECK(old.superlayer == view.layer && [view valueForKey:@"backdrop"] == old);
            [view requestFrame];
        }
        HARNESS_AWAIT(((TestLayer *)[view valueForKey:@"backdrop"]).texture.pixelFormat == MTLPixelFormatRGBA16Float && [renderer valueForKey:@"scene"]);
        for (NSString *key in targets) HARNESS_CHECK([renderer valueForKey:key]);
        TestLayer *layer = [view valueForKey:@"backdrop"];
        HARNESS_CHECK(layer.superlayer == view.layer && layer.wantsExtendedDynamicRangeContent &&
                      layer.texture.pixelFormat == MTLPixelFormatRGBA16Float);
        __fp16 pixel[4];
        [layer.texture getBytes:pixel bytesPerRow:sizeof(pixel) fromRegion:MTLRegionMake2D(0,0,1,1) mipmapLevel:0];
        HARNESS_CHECK(pixel[2] > 0 && pixel[3] == 1);
    }
    HARNESS_AWAIT(SGShaderPortFieldCoverage(view) == SGShaderPortFieldOnly);
    checkLyricsMotionDemand(view, ^{ [view removeFromSuperview]; });
    [defaults removeObjectForKey:SGKeyShaderPortHDR];
}

static void checkProfiles(void) {
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    SGPortShader *shader = [SGPortShader new];
    shader.spot = SGShaderPortSpotPlayer;
    shader.source = SGShaderPortPick(SGShaderPortSpotPlayer).source;
    UIView *host = [[UIView alloc] initWithFrame:CGRectMake(0,0,100,100)];
    TestSurface *view = [[TestSurface alloc] initWithShader:shader];
    view.frame = host.bounds;
    [host addSubview:view];
    view.display = [Screen new];
    view.display.activationState = UISceneActivationStateForegroundActive;
    TestLayer *layer = (id)view.layer;
    layer.render = YES;
    HARNESS_AWAIT(layer.texture || shader.problem);
    HARNESS_CHECK(!shader.problem);
    id<MTLTexture> lastFrame = layer.texture;
    TiltSensor *sensor = [TiltSensor new];
    [view setValue:sensor forKey:@"tilt"];
    harnessPlaying = YES;
    [view playerStateDidChange:SGPlayerState()];
    HARNESS_CHECK(links == 1 && readers == 1);
    HARNESS_CHECK(sensor.deviceMotionActive);
    reducedMotion = YES;
    [center postNotificationName:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil];
    HARNESS_CHECK(links == 1 && !sensor.deviceMotionActive);
    reducedMotion = NO;
    [center postNotificationName:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil];
    HARNESS_CHECK(links == 1 && sensor.deviceMotionActive);
    harnessPlaying = NO;
    [view playerStateDidReport:SGPlayerState()];
    [view playerStateDidChange:SGPlayerState()];
    drainMain();
    HARNESS_CHECK(!links && !readers && !view.hidden && layer.texture == lastFrame);
    harnessPlaying = YES;
    [view playerStateDidChange:SGPlayerState()];
    for (NSArray *profile in @[@[@(SGBatterySaver), @20, @80], @[@(SGBalanced), @30, @110], @[@(SGQuality), @60, @200]]) {
        [defaults setObject:profile[0] forKey:SGPerformanceKey];
        [center postNotificationName:SGPerformanceChanged object:nil];
        [view layoutSubviews];
        HARNESS_CHECK(lastClock.preferredFrameRateRange.maximum == [profile[1] floatValue]);
        HARNESS_CHECK(((TestLayer *)view.layer).drawableSize.width == [profile[2] doubleValue]);
    }
    Power.processInfo.thermalState = NSProcessInfoThermalStateFair;
    [center postNotificationName:NSProcessInfoThermalStateDidChangeNotification object:nil];
    HARNESS_CHECK(links == 1 && lastClock.preferredFrameRateRange.maximum == 20);
    Power.processInfo.thermalState = NSProcessInfoThermalStateSerious;
    [center postNotificationName:NSProcessInfoThermalStateDidChangeNotification object:nil];
    HARNESS_CHECK(!links && !readers && view.hidden);
    Power.processInfo.thermalState = NSProcessInfoThermalStateNominal;
    [center postNotificationName:NSProcessInfoThermalStateDidChangeNotification object:nil];
    HARNESS_CHECK(links == 1 && lastClock.preferredFrameRateRange.maximum == 60);
    [view removeFromSuperview];
    [view didMoveToWindow];
    [defaults removeObjectForKey:SGPerformanceKey];
    harnessPlaying = NO;
    HARNESS_CHECK(!links && !readers);
}

// The Catalyst command-line runner has no UIApplication. Keep UIKit's hierarchy offscreen.
@interface RailFixture : NSObject <SGPortRailHost>
@property(nonatomic) SGPortPlates plate;
@property UIView *canvas;
@property Screen *window;
@end
@implementation RailFixture
- (id)forwardingTargetForSelector:(SEL)selector { return self.canvas; }
- (SGPortRail)railAt:(CFTimeInterval)now { return (SGPortRail){}; }
@end

static void checkLayers(void) {
    SGShaderPortSpot spot = SGShaderPortSpotTabBar;
    RailFixture *behind = [RailFixture new], *glass = [RailFixture new], *front = [RailFixture new];
    behind.plate = SGPlateBehind;
    glass.plate = SGPlateGlass;
    front.plate = SGPlateFront;
    for (RailFixture *fixture in @[behind,glass,front]) {
        fixture.canvas = [[UIView alloc] initWithFrame:CGRectMake(0,0,320,60)];
        fixture.window = [Screen new];
    }
    for (NSString *identifier in @[@"builtin:rail.tide",@"builtin:rail.signal",@"off"]) {
        SGShaderPortSetPick(spot,identifier);
        for (RailFixture *fixture in @[behind,glass,front]) {
            SGShaderPortAttach((id)fixture,spot,NO);
            if ([identifier isEqual:@"builtin:rail.tide"]) HARNESS_CHECK(fixture.canvas.subviews.count == 1);
            else if ([identifier isEqual:@"builtin:rail.signal"]) HARNESS_CHECK(fixture.canvas.subviews.count == (fixture == glass));
            else HARNESS_CHECK(!fixture.canvas.subviews.count);
        }
    }
}

@interface LightingFixture : UIView <SGPortBarLighting, SGPortRailHost>
@property (nonatomic) Screen *display;
@property (nonatomic) UIView *mini;
@end
@implementation LightingFixture
- (UIWindow *)window { return (id)self.display; }
- (UIView *)sg_miniPlayerGlass { return self.mini; }
- (UIView *)sg_splitPlate { return nil; }
- (BOOL)secondary { return NO; }
- (SGPortPlates)plate { return SGPlateGlass; }
- (SGPortRail)railAt:(CFTimeInterval)now { return (SGPortRail){.rect={0,0,200,60}}; }
@end

static void checkPairedGlass(void) {
    LightingFixture *host = [[LightingFixture alloc] initWithFrame:CGRectMake(0,0,200,60)];
    LightingFixture *glass = [[LightingFixture alloc] initWithFrame:CGRectMake(0,-50,200,40)];
    host.mini = glass;
    [host addSubview:glass];
    Screen *display = [Screen new];
    display.activationState = UISceneActivationStateForegroundActive;
    SGPortShader *shader = [SGPortShader new];
    shader.source = SGShaderPortTabAmbience().source;
    shader.spot = SGShaderPortSpotTabBar;
    shader.bundledTabEffect = YES;
    shader.fps = 24;
    TestSurface *view = [[TestSurface alloc] initWithShader:shader];
    [host addSubview:view];
    view.frame = host.bounds;
    ((TestLayer *)view.layer).render = YES;
    harnessPlaying = YES;
    glass.display = display;
    view.display = display;
    display.bounds = CGRectMake(0,-50,200,110);
    HARNESS_AWAIT(links == 1 || shader.problem);
    HARNESS_CHECK(!shader.problem && readers == 1);
    NSUInteger frames = submissions, requests = drawableRequests;
    advanceSeconds = 1;
    [view step:lastClock];
    HARNESS_CHECK(submissions==frames+1 && drawableRequests==requests+2);
    glass.hidden = YES;
    advanceSeconds = 2;
    [view step:lastClock];
    HARNESS_CHECK(submissions==frames+2 && drawableRequests==requests+3);
    glass.display = nil;
    [view removeFromSuperview];
    advanceSeconds = 0;
    harnessPlaying = NO;
    HARNESS_CHECK(!links && !readers);
}

static void checkAmbience(void) {
    harnessPlaying = NO;
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    UIView *host = [[UIView alloc] initWithFrame:CGRectMake(0,0,200,80)];
    SGShaderPortAttach(host, SGShaderPortSpotTabBar, NO);
    HARNESS_CHECK(!host.subviews.count && !links);
    [defaults setBool:YES forKey:SGKeyShaderPortAmbience];
    TestSurface *view = [[TestSurface alloc] initWithShader:SGShaderPortTabAmbience()];
    [host addSubview:view];
    view.frame = host.bounds;
    objc_setAssociatedObject(host, &kViewKey, view, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    view.display = [Screen new];
    view.display.activationState = UISceneActivationStateForegroundActive;
    HARNESS_AWAIT(links == 1 || view.shader.problem);
    HARNESS_CHECK(!view.shader.problem && !view.hidden);
    advanceSeconds = 3;
    [view step:lastClock];
    HARNESS_CHECK(lastClock.preferredFrameRateRange.maximum == 5);
    SGPortWakeRail(host);
    HARNESS_CHECK(lastClock.preferredFrameRateRange.maximum > 5);
    advanceSeconds = 0;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    for (int i = 0; i < 5; i++) {
        BOOL *flags[] = {&playerVisible, &covered, &reducedMotion, &reducedTransparency, NULL};
        NSString *name = @[SGRPlayerVisibilityDidChangeNotification, SGRPlayerVisibilityDidChangeNotification,
            UIAccessibilityReduceMotionStatusDidChangeNotification, UIAccessibilityReduceTransparencyStatusDidChangeNotification,
            NSProcessInfoPowerStateDidChangeNotification][i];
        for (NSNumber *blocked in @[@YES, @NO]) {
            if (flags[i]) *flags[i] = blocked.boolValue;
            else Power.processInfo.lowPowerModeEnabled = blocked.boolValue;
            [center postNotificationName:name object:nil];
            HARNESS_CHECK(view.hidden == blocked.boolValue && links == !blocked.boolValue);
        }
    }
    [center postNotificationName:UIApplicationDidEnterBackgroundNotification object:nil];
    HARNESS_CHECK(!links);
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    HARNESS_CHECK(links == 1);
    [defaults removeObjectForKey:SGKeyShaderPortAmbience];
    SGShaderPortAttach(host, SGShaderPortSpotTabBar, NO);
    HARNESS_CHECK(!links && !readers && !host.subviews.count);
}

static void checkBarLyrics(void) {
    extern void (^harnessLyricsRequested)(NSString *);
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setBool:NO forKey:SGKeyShaderPort];
    NSString *track = SGKaraokePlayingTrack();
    HARNESS_CHECK(track.length && !SGShaderPortOn());
    NSArray *saved = SGKaraokeLinesForTrack(track);
    harnessLines(nil);
    harnessLyricsRequested = ^(NSString *uri) { HARNESS_FAIL(@"Bar requested missing lyrics for %@",uri); };
    SGPortShader *shader = [SGPortShader new];
    shader.spot = SGShaderPortSpotTabBar;
    shader.source = @"#include <metal_stdlib>\nusing namespace metal;\n"
        "vertex float4 port_vertex(uint i [[vertex_id]]) {return float4(float2((i<<1)&2u,i&2u)*2-1,0,1);}\n"
        "fragment float4 port_fragment(texture2d<float> cloverLyricsTexture [[texture(5)]]) {"
        "return cloverLyricsTexture.read(uint2(0));}";
    UIView *host = [[UIView alloc] initWithFrame:CGRectMake(0,0,120,64)];
    TestSurface *view = [[TestSurface alloc] initWithShader:shader];
    [host addSubview:view];
    view.frame = host.bounds;
    ((TestLayer *)view.layer).render = YES;
    view.display = [Screen new];
    HARNESS_AWAIT(links == 1 || shader.problem);
    HARNESS_CHECK(!shader.problem);
    NSUInteger before = submissions;
    advanceSeconds = 1;
    [view step:lastClock];
    HARNESS_CHECK(submissions == before+1);
    HARNESS_CHECK(drawnRenderer.wantsLyrics);
    [view removeFromSuperview];
    advanceSeconds = 0;
    harnessLyricsRequested = nil;
    harnessLines(saved);
    [defaults setBool:YES forKey:SGKeyShaderPort];
}

static void checkPower(void) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    HARNESS_CHECK(![defaults boolForKey:SGKeyShaderPortHeatOverride]);
    int expected[2][4] = {{60,20,0,0},{60,60,60,0}};
    for (int ignore=0; ignore<2; ignore++) {
        [defaults setBool:ignore forKey:SGKeyShaderPortHeatOverride];
        for (int power=0; power<2; power++) {
            Power.processInfo.lowPowerModeEnabled = power;
            for (int heat=0; heat<4; heat++) {
                Power.processInfo.thermalState = heat;
                NSInteger fps = SGCloverPaused() ? 0 : SGLimits(SGQuality,SGShaderHeat()).fps;
                HARNESS_CHECK(fps == (power ? 0 : expected[ignore][heat]));
            }
        }
    }
    Power.processInfo.thermalState = NSProcessInfoThermalStateNominal;
    Power.processInfo.lowPowerModeEnabled = NO;
    [defaults removeObjectForKey:SGKeyShaderPortHeatOverride];
    SGPortLoad load = {};
    for (int i=0; i<7; i++) HARNESS_CHECK(!SGPortMeasure(&load,.025,60));
    HARNESS_CHECK(SGPortMeasure(&load,.025,60) && SGPortBudgetRate(load,60) == 40);
    for (int i=0; i<100; i++) HARNESS_CHECK(!SGPortMeasure(&load,.018,40));
    for (int i=0; i<89; i++) HARNESS_CHECK(!SGPortMeasure(&load,.005,40));
    HARNESS_CHECK(SGPortMeasure(&load,.005,40) && SGPortBudgetRate(load,60) == 60);
}

static void checkClipConsumer(UIView *host) {
    SGPortShader *video = [SGPortShader new];
    video.workshop = YES;
    video.spot = SGShaderPortSpotPlayer;
    video.source = @"#include <metal_stdlib>\nusing namespace metal;\n"
        "vertex float4 cloverVertex(uint i [[vertex_id]]) {return float4(float2((i<<1)&2u,i&2u)*2-1,0,1);}\n"
        "fragment float4 cloverFragment(texture2d<float> cloverClipTexture [[texture(0)]]) {"
        "return cloverClipTexture.read(uint2(0));}";
    TestSurface *view = [[TestSurface alloc] initWithShader:video];
    view.frame = host.bounds;
    [host addSubview:view];
    objc_setAssociatedObject(host, &kViewKey, view, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    ((TestLayer *)view.layer).render = YES;
    view.display = [Screen new];
    HARNESS_AWAIT(SGShaderPortReplacesCover(host) || video.problem);
    HARNESS_CHECK(!video.problem && SGShaderPortFieldCoverage(host) == SGShaderPortVideo);
    video.manifest = @{@"sceneClip":@YES};
    HARNESS_CHECK(SGShaderPortFieldCoverage(host) == SGShaderPortFieldAndCover);
    SGShaderPortAttach(host, SGShaderPortSpotPlayer, YES);
}

static void checkPreparation(SGShaderPortSpot spot) {
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    SGPortCompileMetrics before = SGPortCompilation();
    SGShaderPortSetPick(spot, @"builtin:prism");
    SGPortShader *shader = SGShaderPortPick(spot);
    HARNESS_CHECK(shader && SGShaderPortOn());
    UIView *host = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    SGShaderPortAttach(host, spot, YES);
    drainMain();
    HARNESS_CHECK(!links && !readers && SGPortCompilation().preparations == before.preparations);
    SGShaderPortSetPick(spot, nil);
    SGShaderPortAttach(host, spot, YES);
    SGPortShader *fixture = [SGPortShader new];
    fixture.spot = spot;
    fixture.workshop = YES;
    fixture.source = [shader.source stringByAppendingFormat:@"\nconstant int surface = %ld;", (long)spot];
    TestSurface *view = [[TestSurface alloc] initWithShader:fixture];
    view.frame = host.bounds;
    [host addSubview:view];
    objc_setAssociatedObject(host, &kViewKey, view, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    TestLayer *layer = (id)view.layer;
    layer.render = YES;
    host.hidden = YES;
    view.display = [Screen new];
    [view requestFrame];
    host.hidden = NO;
    view.display.activationState = UISceneActivationStateBackground;
    [view requestFrame];
    HARNESS_CHECK(SGPortCompilation().skipped > before.skipped && !layer.texture);
    __block __weak SGPortRenderer *stale;
    beforeDelivery = ^(SGPortRenderer *renderer) {
        HARNESS_CHECK(!renderer.problem && SGShaderPortFieldCoverage(host) == SGShaderPortUncovered);
        stale = renderer;
        [center postNotificationName:UIApplicationDidEnterBackgroundNotification object:nil];
        beforeDelivery = nil;
    };
    view.display.activationState = UISceneActivationStateForegroundActive;
    [view requestFrame];
    [view requestFrame];
    HARNESS_AWAIT(!beforeDelivery && !stale);
    SGPortCompileMetrics compiled = SGPortCompilation();
    HARNESS_CHECK(!layer.texture && !links && !readers && compiled.cancelled == before.cancelled + 1);
    HARNESS_CHECK(compiled.preparations == before.preparations + 1 && compiled.libraries == before.libraries + 1 &&
                  compiled.pipelines == before.pipelines + 1 && compiled.mainCompiles == before.mainCompiles);
    HARNESS_CHECK(compiled.libraryNS > before.libraryNS && compiled.pipelineNS > before.pipelineNS && compiled.prepareNS > before.prepareNS);
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    HARNESS_AWAIT(SGShaderPortFieldCoverage(host) != SGShaderPortUncovered || fixture.problem);
    HARNESS_CHECK(!fixture.problem && drawnRenderer && layer.texture);
    HARNESS_CHECK(SGShaderPortFieldCoverage(host) == (spot == SGShaderPortSpotPlayer ? SGShaderPortFieldAndCover : SGShaderPortFieldOnly));
    SGPortCompileMetrics resumed = SGPortCompilation();
    HARNESS_CHECK(resumed.hits == compiled.hits + 1 && resumed.libraries == compiled.libraries && resumed.pipelines == compiled.pipelines);
    __weak SGPortRenderer *active = drawnRenderer;
    layer.texture = nil;
    [center postNotificationName:UIApplicationDidEnterBackgroundNotification object:nil];
    HARNESS_CHECK(active && !links && !readers && SGShaderPortFieldCoverage(host) == SGShaderPortUncovered);
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    HARNESS_AWAIT(layer.texture != nil);
    HARNESS_CHECK(active && drawnRenderer == active && SGPortCompilation().preparations == resumed.preparations);
    SGShaderPortAttach(host, spot, YES);
    drainMain();
    HARNESS_CHECK(!links && !readers && SGShaderPortFieldCoverage(host) == SGShaderPortUncovered);
    if (spot == SGShaderPortSpotPlayer) checkClipConsumer(host);
    NSLog(@"Spot %ld: offscreen skipped, cancelled stale result, cached resume; prepare %.2f ms, library %.2f ms, pipeline %.2f ms",
        (long)spot, (compiled.prepareNS-before.prepareNS)/1e6, (compiled.libraryNS-before.libraryNS)/1e6,
        (compiled.pipelineNS-before.pipelineNS)/1e6);
}

static void checkRecovery(SGPortShader *shader) {
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    UIView *host = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    TestSurface *view = [[TestSurface alloc] initWithShader:shader];
    view.frame = host.bounds;
    ((TestLayer *)view.layer).render = YES;
    [host addSubview:view];
    objc_setAssociatedObject(host, &kViewKey, view, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    view.display = [Screen new];
    HARNESS_AWAIT(SGShaderPortFieldCoverage(host) != SGShaderPortUncovered);
    TestSurface *peer = [[TestSurface alloc] initWithShader:shader];
    UIView *other = [[UIView alloc] initWithFrame:host.bounds];
    peer.frame = other.bounds;
    ((TestLayer *)peer.layer).render = YES;
    [other addSubview:peer];
    objc_setAssociatedObject(other, &kViewKey, peer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    peer.display = [Screen new];
    HARNESS_AWAIT(SGShaderPortFieldCoverage(other) != SGShaderPortUncovered);
    dispatch_block_t held = heldGPUError(view, MTLCommandBufferErrorInvalidResource);
    OffscreenRenderer *busy = (id)drawnRenderer;
    busy.permitsHeld = YES;
    NSUInteger paused = submissions;
    [view invalidateAttempt];
    [view requestFrame];
    drainMain();
    HARNESS_CHECK(submissions == paused);
    busy.permitsHeld = NO;
    busy = nil;
    held();
    HARNESS_AWAIT(submissions > paused || shader.problem);
    HARNESS_CHECK(!shader.problem && !view.hidden);
    dispatch_block_t stale = heldGPUError(view, MTLCommandBufferErrorInvalidResource);
    __weak SGPortRenderer *failed = drawnRenderer;
    heldGPUError(view, MTLCommandBufferErrorTimeout)();
    drainMain();
    HARNESS_CHECK(view.hidden && !failed && view.superview == host && !shader.problem);
    HARNESS_CHECK(SGShaderPortFieldCoverage(host) == SGShaderPortUncovered &&
                  SGShaderPortFieldCoverage(other) != SGShaderPortUncovered && !peer.hidden);
    NSUInteger attempts = SGPortCompilation().preparations;
    for (int i = 0; i < 3; i++) {
        [view layoutSubviews];
        SGShaderPortAttach(host, SGShaderPortSpotPlayer, YES);
        [view playerStateDidChange:SGPlayerState()];
        [view playerStateDidReport:SGPlayerState()];
    }
    dispatch_sync(preparationQueue(), ^{});
    drainMain();
    HARNESS_CHECK(view.hidden && SGPortCompilation().preparations == attempts && SGShaderPortPick(shader.spot) == shader);
    [center postNotificationName:UIApplicationWillResignActiveNotification object:nil];
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    HARNESS_AWAIT(SGShaderPortFieldCoverage(host) != SGShaderPortUncovered);
    stale();
    drainMain();
    HARNESS_CHECK(!shader.problem && !view.hidden && SGPortCompilation().preparations == attempts + 1);
    heldGPUError(view, MTLCommandBufferErrorOutOfMemory)();
    drainMain();
    SPTPlayerTrack *original = SGPlayerState().track;
    withoutCommandQueue(^{
        harnessReport(@"new-track", @"Song");
        [view playerStateDidChange:SGPlayerState()];
        dispatch_sync(preparationQueue(), ^{});
        drainMain();
        HARNESS_CHECK(view.hidden && !shader.problem && SGPortCompilation().preparations == attempts + 2);
    });
    [view layoutSubviews];
    [view playerStateDidChange:SGPlayerState()];
    dispatch_sync(preparationQueue(), ^{});
    drainMain();
    HARNESS_CHECK(view.hidden && SGPortCompilation().preparations == attempts + 2);
    beforeDelivery = ^(SGPortRenderer *renderer) {
        HARNESS_CHECK(renderer.failure == SGPortFailureRetryable);
        HARNESS_CHECK([SGURIString(SGPlayerState().track.URI) isEqual:@"track-c"]);
        beforeDelivery = nil;
    };
    withoutCommandQueue(^{
        harnessReport(@"track-b", @"Song B");
        [view playerStateDidChange:SGPlayerState()];
        dispatch_sync(preparationQueue(), ^{});
    });
    harnessReport(@"track-c", @"Song C");
    [view playerStateDidChange:SGPlayerState()];
    HARNESS_AWAIT(SGShaderPortFieldCoverage(host) != SGShaderPortUncovered);
    HARNESS_CHECK(!beforeDelivery && !shader.problem && SGPortCompilation().preparations == attempts + 4);
    heldGPUError(view, MTLCommandBufferErrorInvalidResource)();
    HARNESS_AWAIT(SGPortCompilation().preparations == attempts + 5 && SGShaderPortFieldCoverage(host) != SGShaderPortUncovered);
    HARNESS_CHECK(!shader.problem);
    [view removeFromSuperview];
    [peer removeFromSuperview];
    harnessReport(SGURIString(original.URI), original.trackTitle);
}

void checkSurfaces(void) {
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    SGShaderPortSetPick(SGShaderPortSpotPlayer, @"builtin:prism");
    SGPortShader *shader = SGShaderPortPick(SGShaderPortSpotPlayer);
    UIView *host = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    TestSurface *view = [[TestSurface alloc] initWithShader:shader];
    view.frame = host.bounds;
    [host addSubview:view];
    NSUInteger cold = SGPortCompilation().libraries;
    withLibraryError(MTLLibraryErrorInternal, ^{
        view.display = [Screen new];
        view.display.activationState = UISceneActivationStateForegroundActive;
        dispatch_sync(preparationQueue(), ^{});
        drainMain();
        HARNESS_CHECK(SGPortCompilation().libraries == cold + 1 && view.hidden && !shader.problem);
        HARNESS_CHECK(SGShaderPortPick(SGShaderPortSpotPlayer) == shader);
    });
    [center postNotificationName:UIApplicationWillResignActiveNotification object:nil];
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    HARNESS_AWAIT(drawableRequests > 0);
    HARNESS_CHECK(SGPortCompilation().libraries == cold + 2);
    HARNESS_CHECK(!links && !readers && !shader.problem);
    harnessPlaying = YES;
    [view playerStateDidChange:SGPlayerState()];
    HARNESS_CHECK(links == 1 && readers == 1);
    host.hidden = YES;
    [center postNotificationName:SGRPlayerVisibilityDidChangeNotification object:nil];
    HARNESS_CHECK(!links && !readers);
    host.hidden = NO;
    [center postNotificationName:SGRPlayerVisibilityDidChangeNotification object:nil];
    HARNESS_CHECK(links == 1 && readers == 1);
    covered = YES;
    [center postNotificationName:SGRPlayerVisibilityDidChangeNotification object:nil];
    HARNESS_CHECK(!links && !readers);
    covered = NO;
    view.display.activationState = UISceneActivationStateBackground;
    [center postNotificationName:UISceneDidEnterBackgroundNotification object:view.display];
    HARNESS_CHECK(!links && !readers);
    view.display.activationState = UISceneActivationStateForegroundActive;
    [center postNotificationName:UISceneDidActivateNotification object:view.display];
    HARNESS_CHECK(links == 1 && readers == 1);
    harnessPlaying = NO;
    NSInteger before = drawableRequests;
    [view playerStateDidChange:SGPlayerState()];
    drainMain();
    HARNESS_CHECK(!links && !readers && drawableRequests == before + 1 && !shader.problem);
    [center postNotificationName:SGRPlayerVisibilityDidChangeNotification object:nil];
    drainMain();
    HARNESS_CHECK(drawableRequests == before + 1);
    [center postNotificationName:SGShaderPortDidChangeNotification object:@(SGShaderPortSpotPlayer)];
    drainMain();
    HARNESS_CHECK(!links && !readers && drawableRequests == before + 2);
    [view removeFromSuperview];
    checkProfiles();
    checkRecovery(shader);
    checkDeallocation(shader);
    SGShaderPortSetPick(SGShaderPortSpotPlayer, nil);
    checkPreparation(SGShaderPortSpotPlayer);
    checkPreparation(SGShaderPortSpotLyrics);
    checkHDR();
    checkPower();
    checkAmbience();
    checkPairedGlass();
    checkLayers();
    checkBarLyrics();

    NSURL *here = [[NSURL fileURLWithPath:@(__FILE__)] URLByDeletingLastPathComponent];
    SGPortShader *line = SGShaderPortRead([here URLByAppendingPathComponent:@"fixtures/lyrics/line.metal"], SGShaderPortSpotLyrics);
    HARNESS_CHECK(line.linePass && !line.problem);
    checkBackdropRecovery(line);
    TestPage *page = [[TestPage alloc] initWithFrame:CGRectMake(0, 0, 240, 320)];
    [page exercise:line];
    [[[TestPage alloc] initWithFrame:page.bounds] exerciseFailure:line];
}
