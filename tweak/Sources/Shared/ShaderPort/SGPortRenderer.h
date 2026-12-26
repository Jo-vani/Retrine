// Portions adapted from SpyGdev/Clover, commit c259ed9d9b3ccd7a41011f5e074bc5ec5693838c (GPL-3.0).
// One renderer per live surface or movie job. Snapshot UIKit/player state on main; the movie
// writer can then render the same pipeline on a serial queue without touching a view or player.
#import "SGShaderPort.h"
#import "SGPortInput.h"
#import "SGPortLine.h"
#import <Metal/Metal.h>

typedef struct {
    CGSize size;
    float scale, time, delta, position, duration, rate;
    uint32_t index;
    BOOL playing, reduceMotion, isTablet;
    NSInteger lineCount, focusLine;
    float sinceLine, nextLineIn;
    float bass, mid, treble;
    float tiltX, tiltY, beat, beatPhase, beatCount, bpm, motion;
    float beatConfidence, tapX, tapY, tapAge, tapStreak, tapCount, newTaps;
    float trackSeed, sinceTrackChange, focusX, focusY, focusRadius;
    float margin, anchor, em, timing, inBreak;
    double displayTarget;
    float lyricHz;
    BOOL lyricTextOnly;
    simd_float4 safeArea, gyro;
    SGPortRail rail;
    simd_float4 barHits, miniRect, splitRect;
    float miniRadius, splitRadius, keys[12];
    SGPortContactFrame contacts;
    simd_float4 rects[SGPortElements], states[SGPortElements];
} SGPortFrame;

SGPortFrame SGPortSnapshot(CGSize size, CGFloat scale);

typedef struct {
    NSUInteger preparations, libraries, pipelines, mainCompiles, skipped, hits, cancelled;
    uint64_t prepareNS, libraryNS, pipelineNS;
} SGPortCompileMetrics;
SGPortCompileMetrics SGPortCompilation(void);
void SGPortSkipPreparation(void);
void SGPortCancelPreparation(NSProgress *job);

typedef NS_ENUM(NSUInteger, SGPortFailure) {
    SGPortFailureNone,
    SGPortFailurePermanent,
    SGPortFailureRetryable,
    SGPortFailureSuspended,
};
SGPortFailure SGPortCommandFailure(NSError *error);

@interface SGPortRenderer : NSObject
@property (nonatomic, readonly) id<MTLDevice> device;
@property (nonatomic, readonly) NSString *problem;
@property (nonatomic, readonly) SGPortFailure failure;
@property (nonatomic, readonly) BOOL wantsLyrics;
@property (nonatomic, readonly) BOOL wantsWordAtlas;
@property (nonatomic, readonly) BOOL feedback, wantsClip, wantsText;
@property (nonatomic, readonly) BOOL wantsAudio, wantsSound;
@property (nonatomic, readonly) BOOL wantsSpectrum, wantsWave, wantsKeys;
@property (nonatomic, copy) NSArray<SGPortLine *> *lines;
@property (nonatomic, strong) id<MTLTexture> clip;
// Optional full-screen drawable behind the controls. Lines stay in their own stage.
@property (nonatomic, strong) id<MTLTexture> backdrop;
@property (nonatomic, strong) id<MTLTexture> split;
@property (nonatomic) CGRect stagePixels;
@property (nonatomic) float backgroundScale;
@property (nonatomic) float headroom;
@property (nonatomic, strong) id<MTLRenderPipelineState> edr;
+ (id<MTLRenderPipelineState>)prepareEDRForDevice:(id<MTLDevice>)device job:(NSProgress *)job;
- (void)releaseEDR;
- (void)purgeLiveTextures;
// Live surfaces reserve before preparing inputs. Cancel a reservation if skipping draw.
- (BOOL)beginFrame;
- (void)cancelFrame;
- (void)takeSound:(const float *)spectrum wave:(const float *)wave;
- (instancetype)initWithShader:(SGPortShader *)shader;
- (instancetype)initWithShader:(SGPortShader *)shader job:(NSProgress *)job;
// Mutable feeds are used on main only. A clip receives its own immutable snapshot.
- (void)takeFeed:(SGShaderPortFeed *)feed;
- (void)takeDisc:(UIImage *)disc logo:(UIImage *)logo;
- (void)takeLyrics:(NSString *)line;
// Previous, current, next and following. Player word times are absolute seconds.
- (void)takeLyricRows:(NSArray<NSArray<SGPortWord *> *> *)rows timing:(float)timing;
// Consumes a reservation, or takes one for offscreen use. Commit every non-nil result.
- (id<MTLCommandBuffer>)draw:(SGPortFrame)frame into:(id<MTLTexture>)target opaque:(BOOL)opaque;
@end
