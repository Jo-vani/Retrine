// SGLyricsClip.h says what this draws. The words are laid out once per clip and only the backdrop moves,
// so an animated clip costs a scaled image draw and an encode a frame.
#import <Accelerate/Accelerate.h>
#import <AVFoundation/AVFoundation.h>
#import "SGLyricsClipDrawing.h"
#import "Shared/LyricsBackground/LyricsBackground.h"

// Change this token whenever the drawn picture changes: the system caches artwork across app builds.
static NSString *const kRenderVersion = @"r4";

static CGFloat textScale(SGLyricsClipTextSize size) {
    switch (SGLyricsClipNormalizedTextSize(size)) {
        case SGLyricsClipTextSmall: return 0.78;
        case SGLyricsClipTextLarge: return 1.22;
        default: return 1.0;
    }
}

// Dimmed whole (SGLyricsClipDimmedArtwork): the cover blurred by the shared renderer at kDimBlur (at width 640, about
// the spread the tent of kSoftWidth gives a video's frames), then darkened evenly, by at least kDimLeast so a dark
// cover reads as dimmed too, and by as much more as the brightest pixel of the blurred picture needs for a dimmed line
// (kNextAlpha white over it) to keep kDimContrast and the line kLineContrast: 3:1 with a tenth to spare for the
// encoder and the breath's resampling, and 4.5:1. A white cover comes to about a third of white: grey, not black.
static const CGFloat kDimBlur = 20, kDimLeast = 0.3, kDimContrast = 3.3, kLineContrast = 4.5;
// A still is one frame held this long; an animated clip breathes once over kLoopSeconds, which is all it
// plays before the lock screen loops it.
static const int32_t kStillSeconds = 2;
static const int32_t kLoopSeconds = 4;
static const int32_t kFPS = 15;   // the breath is slow; at 24 a line took about 4 s to write on the CPU
static const CGFloat kBreath = 0.06;   // how much bigger the cover grows at the top of a breath
// Over moving artwork, judged on bright, busy and dark clips in harness/lyrics-clip: the picture is dimmed by
// kMotionDim, and by kBandDim where the words sit, fading between the two over kBandReach of the height above
// and below the middle, so white in it stays under 0.4 of the words' white there; behind the words it is
// blurred, a tent kSoftWidth of the width across (127 pixels at most), so no pattern in it crosses the letters,
// the dimmed ones included; the words carry a tight dark shadow kShadowBlur of the font size wide, and the dimmed lines are
// kMotionNextAlpha white. Over a bright picture the band is darker, held for the clip: enough that the brightest
// tenth behind the words, on the brightest of kBandSamples frames spread across the stretch the clip shows, comes
// to kBandLight of white, up to kBandDarkest.
static const CGFloat kMotionDim = 0.25, kBandDim = 0.6, kBandReach = 0.3, kSoftWidth = 0.16;
static const CGFloat kBandLight = 0.22, kBandDarkest = 0.8;
static const int kBandSamples = 4;
// A faster video keeps only this many frames a second: each costs a draw on the CPU.
static const double kMotionFPS = 30;

CGSize SGLyricsClipSize(CGFloat pixels) {
    // Three 16-pixel blocks across and four down preserve both the ratio and encoder alignment.
    CGFloat blocks = MAX(floor(pixels / (3 * 16)), 1);
    return CGSizeMake(blocks * 3 * 16, blocks * 4 * 16);
}

CGContextRef SGLyricsClipNewContext(CGSize size, void *data, size_t bytesPerRow) CF_RETURNS_RETAINED {
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef context = CGBitmapContextCreate(data, (size_t)size.width, (size_t)size.height, 8, bytesPerRow, space,
                                                 kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little);
    CGColorSpaceRelease(space);
    return context;
}

CGImageRef SGLyricsClipBackdrop(CGImageRef cover, CGSize size) {
    return SGLyricsBackgroundCreate(cover, size, SGLyricsBackgroundDefault(SGLyricsBackgroundLockScreen));
}

// The colours a darkening is judged on: each channel cut into kLightSteps steps of kLightStep levels, and the steps
// of the picture's pixels marked, red, then green, then blue. A step is judged on its worst level in each channel,
// so a judgement on these is never kinder than one on the pixels.
enum { kLightStep = 4, kLightSteps = 256 / kLightStep, kLightCells = kLightSteps * kLightSteps * kLightSteps };
typedef struct {
    uint64_t seen[kLightCells / 64];
} Lights;

static void markLight(Lights *lights, int red, int green, int blue) {
    size_t cell = ((size_t)(red / kLightStep) * kLightSteps + green / kLightStep) * kLightSteps + blue / kLightStep;
    lights->seen[cell / 64] |= 1ull << (cell % 64);
}

// The pixels of a BGRA picture into `lights`.
static void addLights(Lights *lights, const uint8_t *base, size_t width, size_t height, size_t bytesPerRow) {
    for (size_t y = 0; y < height; y++) {
        const uint8_t *pixel = base + y * bytesPerRow;
        for (size_t x = 0; x < width; x++, pixel += 4) markLight(lights, pixel[2], pixel[1], pixel[0]);
    }
}

// An sRGB value, 0 to 1, as linear light.
static double linearOf(double value) {
    return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4);
}

// Whether every colour of `lights` is readable over once `keep` of it is kept, each level then taken one higher for
// the rounding of the darkening: the line keeping kLineContrast, and a dimmed line, kNextAlpha white blended over
// it, kDimContrast. With L a colour's WCAG luminance and D the blend's, those are 1.05 / (L + 0.05) >= kLineContrast
// and D - kDimContrast * L >= 0.05 * (kDimContrast - 1); L and D are each a weighted sum of one function per
// channel, so both tests are too, and a step's worst colour is found channel by channel: its top level for the
// line, its least margin of the blend's light over kDimContrast times its own for the dimmed line. With none, the
// picture is judged as white.
static BOOL readableAt(const Lights *lights, double keep) {
    double light[kLightSteps], margin[kLightSteps], a = kNextAlpha;
    for (int step = 0; step < kLightSteps; step++) {
        margin[step] = INFINITY;
        for (int level = step * kLightStep; level < (step + 1) * kLightStep; level++) {
            double value = MIN(level * keep + 1, 255) / 255;
            light[step] = linearOf(value);
            margin[step] = MIN(margin[step], linearOf(a + (1 - a) * value) - kDimContrast * light[step]);
        }
    }
    double mostLight = 1.05 / kLineContrast - 0.05, leastMargin = 0.05 * (kDimContrast - 1);
    BOOL any = NO;
    for (size_t word = 0; word < kLightCells / 64; word++) {
        for (uint64_t bits = lights->seen[word]; bits; bits &= bits - 1) {
            size_t cell = word * 64 + (size_t)__builtin_ctzll(bits);
            size_t red = cell / (kLightSteps * kLightSteps), green = cell / kLightSteps % kLightSteps, blue = cell % kLightSteps;
            if (0.2126 * light[red] + 0.7152 * light[green] + 0.0722 * light[blue] > mostLight) return NO;
            if (0.2126 * margin[red] + 0.7152 * margin[green] + 0.0722 * margin[blue] < leastMargin) return NO;
            any = YES;
        }
    }
    if (any) return YES;
    Lights white = {0};
    markLight(&white, 255, 255, 255);
    return readableAt(&white, keep);
}

// How much of the picture an even darkening keeps, of 256: the most that leaves all of `lights` readable, and no more
// than kDimLeast leaves. Black always is.
static uint16_t keepFor(const Lights *lights) {
    uint16_t low = 0, high = (uint16_t)floor(256 * (1 - kDimLeast));
    if (readableAt(lights, high / 256.0)) return high;
    while (high - low > 1) {
        uint16_t middle = (low + high) / 2;
        if (readableAt(lights, middle / 256.0)) low = middle;
        else high = middle;
    }
    return low;
}

static CGImageRef createDimmedArtwork(CGImageRef cover, CGSize size) {
    SGLyricsBackgroundStyle style = {SGLyricsBackgroundBlur, 0, kDimBlur, 0};
    CGImageRef blurred = SGLyricsBackgroundCreate(cover, size, style);
    if (!blurred) return NULL;
    CGContextRef context = SGLyricsClipNewContext(size, NULL, 0);
    if (!context) {
        CGImageRelease(blurred);
        return NULL;
    }
    CGContextDrawImage(context, (CGRect){CGPointZero, size}, blurred);
    CGImageRelease(blurred);
    Lights lights = {0};
    addLights(&lights, CGBitmapContextGetData(context), (size_t)size.width, (size_t)size.height, CGBitmapContextGetBytesPerRow(context));
    CGContextSetRGBFillColor(context, 0, 0, 0, MIN(.85, 1 - keepFor(&lights) / 256.0));
    CGContextFillRect(context, (CGRect){CGPointZero, size});
    CGImageRef dimmed = CGBitmapContextCreateImage(context);
    CGContextRelease(context);
    return dimmed;
}

CGImageRef SGLyricsClipDimmedArtwork(CGImageRef cover, CGSize size) {
    // This renderer has a single, fixed style. Preserve the exact draw size, including fractions.
    static NSCache<NSArray *, NSArray *> *cache;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        cache = [NSCache new];
        cache.countLimit = 8;
        cache.totalCostLimit = 32 * 1024 * 1024;
    });
    NSArray *key = @[[NSValue valueWithPointer:cover], @(size.width), @(size.height)];
    @synchronized (cache) {
        NSArray *hit = [cache objectForKey:key];
        if (hit) return CGImageRetain((__bridge CGImageRef)hit[0]);
        CGImageRef image = createDimmedArtwork(cover, size);
        if (image) {
            // Retain the cover with the result: its address cannot be recycled under a live key.
            [cache setObject:@[(__bridge id)image, (__bridge id)cover ?: NSNull.null] forKey:key
                        cost:CGImageGetBytesPerRow(image) * CGImageGetHeight(image)];
        }
        return image;
    }
}

static CGImageRef newBackdrop(CGImageRef backdrop, CGImageRef cover, CGSize size, SGLyricsClipLayout layout) CF_RETURNS_RETAINED {
    if (layout == SGLyricsClipOverArtwork && !backdrop)
        return SGLyricsBackgroundCreate(cover, size, (SGLyricsBackgroundStyle){SGLyricsBackgroundCover, 0, 0, 0});
    return CGImageRetain(backdrop);
}

// A frame `phase` of the way through the loop, 0 to 1, into `context`.
static void drawFrame(CGContextRef context, CGImageRef backdrop, CGImageRef words, CGSize size, double phase) {
    CGFloat grow = kBreath * (1 - cos(2 * M_PI * phase)) / 2;
    CGRect bounds = {CGPointZero, size};
    if (backdrop) CGContextDrawImage(context, CGRectInset(bounds, -size.width * grow / 2, -size.height * grow / 2), backdrop);
    if (words) CGContextDrawImage(context, bounds, words);
}

CGImageRef SGLyricsClipFrameWithLayout(CGImageRef backdrop, CGImageRef cover, NSString *previous, NSString *line,
                                       NSString *translation, NSString *next, CGSize size, SGLyricsClipLayout layout) {
    return SGLyricsClipFrameWithTextSize(backdrop, cover, previous, line, translation, next, size, layout, SGLyricsClipTextMedium);
}

CGImageRef SGLyricsClipFrameWithTextSize(CGImageRef backdrop, CGImageRef cover, NSString *previous, NSString *line,
                                       NSString *translation, NSString *next, CGSize size, SGLyricsClipLayout layout, SGLyricsClipTextSize textSize) {
    return SGLyricsClipFrameWithFont(backdrop, cover, previous, line, translation, next, size, SGLyricsClipStill, layout, textSize, (SGLyricsClipFont){0});
}

CGImageRef SGLyricsClipFrameWithFont(CGImageRef backdrop, CGImageRef cover, NSString *previous, NSString *line,
                                       NSString *translation, NSString *next, CGSize size, SGLyricsClipStyle style, SGLyricsClipLayout layout, SGLyricsClipTextSize textSize, SGLyricsClipFont face) {
    CGImageRef words;
    if (!SGLyricsClipNewPicture(backdrop, cover, previous, line, translation, next, size, style, layout, face, textScale(textSize), &words)) return NULL;
    if (SGLyricsClipHasDesign(style)) return words;
    CGImageRef background = newBackdrop(backdrop, cover, size, layout);
    CGContextRef context = SGLyricsClipNewContext(size, NULL, 0);
    CGImageRef frame = NULL;
    if (context) {
        drawFrame(context, background, words, size, 0);
        frame = CGBitmapContextCreateImage(context);
        CGContextRelease(context);
    }
    CGImageRelease(words);
    CGImageRelease(background);
    return frame;
}

@interface SGLyricsWriterStatus : NSObject
@property (nonatomic, copy) dispatch_block_t failed;
@end
@implementation SGLyricsWriterStatus
- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    AVAssetWriterStatus status = [(AVAssetWriter *)object status];
    if (status == AVAssetWriterStatusFailed || status == AVAssetWriterStatusCancelled) self.failed();
}
@end

// The encoder pulls only when ready. The caller remains on its worker queue until completion.
static BOOL writeReady(AVAssetWriter *writer, AVAssetWriterInput *input, CMTime length,
                       BOOL (^current)(void), NSInteger (^frame)(void)) {
    dispatch_semaphore_t complete = dispatch_semaphore_create(0);
    dispatch_queue_t queue = dispatch_queue_create("spotifyglass.lyrics.encoder", DISPATCH_QUEUE_SERIAL);
    __block BOOL finished = NO;
    dispatch_block_t fail = ^{
        if (finished) return;
        finished = YES;
        [writer cancelWriting];
        dispatch_semaphore_signal(complete);
    };
    SGLyricsWriterStatus *status = [SGLyricsWriterStatus new];
    status.failed = ^{ dispatch_async(queue, fail); };
    [writer addObserver:status forKeyPath:@"status" options:NSKeyValueObservingOptionInitial | NSKeyValueObservingOptionNew context:NULL];
    [input requestMediaDataWhenReadyOnQueue:queue usingBlock:^{
        if (finished) return;
        while (input.readyForMoreMediaData) @autoreleasepool {
            NSInteger result = (!current || current()) && writer.status == AVAssetWriterStatusWriting ? frame() : -1;
            if (result > 0) continue;
            [input markAsFinished];
            if (result < 0) {
                fail();
            } else {
                finished = YES;
                [writer endSessionAtSourceTime:length];
                [writer finishWritingWithCompletionHandler:^{ dispatch_semaphore_signal(complete); }];
            }
            return;
        }
    }];
    dispatch_semaphore_wait(complete, DISPATCH_TIME_FOREVER);
    [writer removeObserver:status forKeyPath:@"status"];
    return writer.status == AVAssetWriterStatusCompleted && (!current || current());
}

static BOOL writeLayoutPartial(NSURL *partial, CGImageRef backdrop, CGImageRef cover, NSString *previous, NSString *line,
                                 NSString *translation, NSString *next, CGSize size, SGLyricsClipStyle style,
                                 SGLyricsClipLayout layout, SGLyricsClipTextSize textSize, SGLyricsClipFont face,
                                 int32_t fps, int32_t seconds, SGLyricsCardOverlay overlay, BOOL (^current)(void)) {
    if (current && !current()) return NO;
    AVAssetWriter *writer = [AVAssetWriter assetWriterWithURL:partial fileType:AVFileTypeMPEG4 error:nil];
    if (!writer) return NO;
    // A scene has no backdrop to breathe: one frame, held as long as the loop.
    int32_t frames = style == SGLyricsClipAnimated && !SGLyricsClipIsScene(layout) ? seconds * fps : 1;
    CMTime length = CMTimeMake(style == SGLyricsClipAnimated ? seconds : kStillSeconds, 1);
    AVAssetWriterInput *input = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeVideo outputSettings:@{
        AVVideoCodecKey: AVVideoCodecTypeH264,
        AVVideoWidthKey: @(size.width),
        AVVideoHeightKey: @(size.height),
        // The CPU backdrop is sRGB. Explicit input/output color tagging prevents the encoder from
        // treating its samples as already Rec.709, which brightened decoded covers versus previews.
        AVVideoColorPropertiesKey: @{
            AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
            AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
            AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2,
        },
        AVVideoCompressionPropertiesKey: @{AVVideoAverageBitRateKey: @(2000000), AVVideoMaxKeyFrameIntervalKey: @(fps)},
    }];
    AVAssetWriterInputPixelBufferAdaptor *adaptor = [AVAssetWriterInputPixelBufferAdaptor assetWriterInputPixelBufferAdaptorWithAssetWriterInput:input
        sourcePixelBufferAttributes:@{
            (id)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA),
            (id)kCVPixelBufferWidthKey: @(size.width),
            (id)kCVPixelBufferHeightKey: @(size.height),
        }];
    if (![writer canAddInput:input]) return NO;
    [writer addInput:input];
    if (![writer startWriting]) return NO;
    [writer startSessionAtSourceTime:kCMTimeZero];
    CGImageRef words = NULL;
    if (!overlay && !SGLyricsClipNewPicture(backdrop, cover, previous, line, translation, next, size, style, layout, face, textScale(textSize), &words)) {
        [writer cancelWriting];
        return NO;
    }
    CGImageRef background = overlay ? CGImageRetain(backdrop) :
        SGLyricsClipHasDesign(style) ? NULL : newBackdrop(backdrop, cover, size, layout);
    __block int32_t i = 0;
    BOOL ok = writeReady(writer, input, length, current, ^NSInteger {
        if (i == frames) return 0;
        CVPixelBufferRef buffer = NULL;
        BOOL allocated = adaptor.pixelBufferPool
            && CVPixelBufferPoolCreatePixelBuffer(NULL, adaptor.pixelBufferPool, &buffer) == kCVReturnSuccess;
        if (!allocated) return -1;
        if (CVPixelBufferLockBaseAddress(buffer, 0) != kCVReturnSuccess) {
            CVPixelBufferRelease(buffer);
            return -1;
        }
        CGContextRef context = SGLyricsClipNewContext(size, CVPixelBufferGetBaseAddress(buffer), CVPixelBufferGetBytesPerRow(buffer));
        if (!context) {
            CVPixelBufferUnlockBaseAddress(buffer, 0);
            CVPixelBufferRelease(buffer);
            return -1;
        }
        CGFloat phase = (CGFloat)i / frames;
        if (overlay) {
            CGContextSetBlendMode(context, kCGBlendModeCopy);
            CGContextDrawImage(context, (CGRect){CGPointZero, size}, background);
            CGContextSetBlendMode(context, kCGBlendModeNormal);
            CGContextTranslateCTM(context, 0, size.height);
            CGContextScaleCTM(context, 1, -1);
            overlay(context, phase);
        } else drawFrame(context, background, words, size, phase);
        CGContextRelease(context);
        CVPixelBufferUnlockBaseAddress(buffer, 0);
        CVBufferSetAttachment(buffer, kCVImageBufferColorPrimariesKey, kCVImageBufferColorPrimaries_ITU_R_709_2, kCVAttachmentMode_ShouldPropagate);
        CVBufferSetAttachment(buffer, kCVImageBufferTransferFunctionKey, kCVImageBufferTransferFunction_sRGB, kCVAttachmentMode_ShouldPropagate);
        CVBufferSetAttachment(buffer, kCVImageBufferYCbCrMatrixKey, kCVImageBufferYCbCrMatrix_ITU_R_709_2, kCVAttachmentMode_ShouldPropagate);
        BOOL appended = [adaptor appendPixelBuffer:buffer withPresentationTime:CMTimeMake(i++, fps)];
        CVPixelBufferRelease(buffer);
        return appended ? 1 : -1;
    });
    CGImageRelease(words);
    CGImageRelease(background);
    return ok;
}

static BOOL publishClip(NSURL *file, BOOL (^writePartial)(NSURL *)) {
    NSURL *partial = [file URLByAppendingPathExtension:@"partial"];
    NSFileManager *files = NSFileManager.defaultManager;
    [files removeItemAtURL:partial error:nil];
    // A destination that appeared while encoding may already be leased to MediaPlayer.
    if (writePartial(partial) && [files moveItemAtURL:partial toURL:file error:nil]) return YES;
    [files removeItemAtURL:partial error:nil];
    return NO;
}

BOOL SGLyricsClipWriteWithLayout(NSURL *file, CGImageRef backdrop, CGImageRef cover, NSString *previous, NSString *line,
                                 NSString *translation, NSString *next, CGSize size, SGLyricsClipStyle style,
                                 SGLyricsClipLayout layout, BOOL (^current)(void)) {
    return SGLyricsClipWriteWithTextSize(file, backdrop, cover, previous, line, translation, next, size, style, layout, SGLyricsClipTextMedium, current);
}

BOOL SGLyricsClipWriteWithTextSize(NSURL *file, CGImageRef backdrop, CGImageRef cover, NSString *previous, NSString *line,
                                 NSString *translation, NSString *next, CGSize size, SGLyricsClipStyle style,
                                 SGLyricsClipLayout layout, SGLyricsClipTextSize textSize, BOOL (^current)(void)) {
    return SGLyricsClipWriteWithFont(file, backdrop, cover, previous, line, translation, next, size, style, layout, textSize, (SGLyricsClipFont){0}, current);
}

BOOL SGLyricsClipWriteWithFont(NSURL *file, CGImageRef backdrop, CGImageRef cover, NSString *previous, NSString *line,
                                 NSString *translation, NSString *next, CGSize size, SGLyricsClipStyle style,
                                 SGLyricsClipLayout layout, SGLyricsClipTextSize textSize, SGLyricsClipFont face, BOOL (^current)(void)) {
    return publishClip(file, ^BOOL(NSURL *partial) {
        return writeLayoutPartial(partial, backdrop, cover, previous, line, translation, next, size, style, layout, textSize, face, kFPS, kLoopSeconds, nil, current);
    });
}

BOOL SGLyricsClipWriteBackdrop(NSURL *file, CGImageRef backdrop, CGSize size, int32_t fps, BOOL (^current)(void)) {
    if (!backdrop || fps <= 0) return NO;
    return publishClip(file, ^BOOL(NSURL *partial) {
        return writeLayoutPartial(partial, backdrop, NULL, nil, nil, nil, nil, size, SGLyricsClipAnimated,
                                  SGLyricsClipLeft, SGLyricsClipTextMedium, (SGLyricsClipFont){0}, fps, kLoopSeconds, nil, current);
    });
}

BOOL SGLyricsClipWriteTimedCard(NSURL *file, CGImageRef card, int32_t seconds, SGLyricsCardOverlay draw,
                                BOOL (^current)(void)) {
    if (!card || !draw || seconds < 1 || seconds > 8) return NO;
    CGSize size = CGSizeMake(CGImageGetWidth(card), CGImageGetHeight(card));
    return publishClip(file, ^BOOL(NSURL *partial) {
        return writeLayoutPartial(partial, card, NULL, nil, nil, nil, nil, size, SGLyricsClipAnimated,
                                  SGLyricsClipLeft, SGLyricsClipTextMedium, (SGLyricsClipFont){0}, 18, seconds, draw, current);
    });
}

// Over moving artwork. The video is read as BGRA, the dimming and the words are drawn into each frame where
// it lies, at the video's own size, and the exact 3:4 middle is copied into the encoder's buffer pool,
// so the picture is never scaled on the CPU: a frame costs a fill, a gradient and one image draw.

typedef struct {
    CGSize stored, cut;   // the video's size, and the 3:4 middle of it the clip keeps
    double length;        // the video's, in seconds
} Motion;

// The video's track, nil when it has none or a transform turns it.
static AVAssetTrack *motionTrack(AVURLAsset *asset, Motion *motion) {
    __block AVAssetTrack *track = nil;
    dispatch_semaphore_t loaded = dispatch_semaphore_create(0);
    [asset loadTracksWithMediaType:AVMediaTypeVideo completionHandler:^(NSArray<AVAssetTrack *> *tracks, NSError *error) {
        track = tracks.firstObject;
        dispatch_semaphore_signal(loaded);
    }];
    dispatch_semaphore_wait(loaded, DISPATCH_TIME_FOREVER);
    // shortcut: a turned video (none seen among Canvases or Apple Music's covers) falls back to the blurred
    // cover; drawing the words turned with it is the step up if one turns up.
    if (!track || !CGAffineTransformIsIdentity(track.preferredTransform)) return nil;
    // Whole pixels: the decoded frames are, and drawOver checks each against this.
    CGSize stored = CGSizeMake(round(track.naturalSize.width), round(track.naturalSize.height));
    double length = CMTimeGetSeconds(track.timeRange.duration);
    if (stored.width < 16 || stored.height < 16 || !(length > 0)) return nil;
    // A 3:4 pair of even sides has a 6x8 unit; rounding its sides independently changes the ratio.
    CGFloat units = floor(MIN(stored.width / 6, stored.height / 8));
    *motion = (Motion){stored, CGSizeMake(units * 6, units * 8), length};
    return track;
}

// Crop in decoded pixels, measured from the top. An odd excess leaves one extra row above.
static CGRect cutIn(Motion motion) {
    return CGRectMake(round((motion.stored.width - motion.cut.width) / 2), round((motion.stored.height - motion.cut.height) / 2),
                      motion.cut.width, motion.cut.height);
}

// What is drawn over every frame of a clip, made once for it.
typedef struct {
    CGImageRef words;     // the words' box, NULL for none
    CGRect drawn;         // where it goes in the cut
    uint16_t *keep;       // how much of the picture each row of the cut keeps, of 256, from the top: the dimming
    CGRect soft;          // top-origin rectangle in decoded pixels; the entire cut for whole-artwork blur
    uint8_t *small;       // two half-size working images, reused across the clip
    uint8_t *blurred;     // those rows blurred, NULL with no words unless dimmed whole
    uint16_t *feather;    // how much of the blurred rows each row takes, of 256, fading in and out at the top and bottom
    BOOL whole;          // Over the artwork, dimmed whole: the cut blurred and darkened evenly, words or none
} Over;

// How dark row `y` of `height` (from the top) is made: `band` across the middle 40% of the band about the
// words, kMotionDim past it, straight between.
static CGFloat dimAt(size_t y, size_t height, CGFloat band) {
    CGFloat reach = height * kBandReach, t = (y - (height * kCentreY - reach)) / (2 * reach);
    if (t <= 0 || t >= 1) return kMotionDim;
    CGFloat edge = MIN(MIN(t, 1 - t) / 0.3, 1);
    return kMotionDim + (band - kMotionDim) * edge;
}

static void setKeep(Over *over, size_t rows, CGFloat band) {
    for (size_t y = 0; y < rows; y++) over->keep[y] = (uint16_t)round(256 * (1 - dimAt(y, rows, band)));
}

static void freeOver(Over over) {
    CGImageRelease(over.words);
    free(over.keep);
    free(over.small);
    free(over.blurred);
    free(over.feather);
}

static BOOL allocateBlur(Over *over) {
    size_t width = over->soft.size.width, height = over->soft.size.height;
    over->blurred = malloc(width * height * 4);
    // Include up to half a kernel of source above and below the soft rectangle.
    size_t smallBytes = (width / 2) * ((height + 127) / 2) * 4;
    over->small = malloc(smallBytes * 2);
    return over->blurred && over->small;
}

static Over makeOver(Motion motion, NSString *previous, NSString *line, NSString *translation, NSString *next,
                     SGLyricsClipLayout layout, SGLyricsClipFont face, CGFloat fontScale) {
    Over over = {0};
    if (!SGLyricsClipNewWords(previous, line, translation, next, motion.cut, layout, face, fontScale, NO, &over.drawn, &over.words)) return over;
    size_t rows = (size_t)motion.cut.height;
    over.keep = malloc(rows * sizeof(uint16_t));
    if (!over.keep) goto failed;
    CGRect cut = cutIn(motion);
    if (layout == SGLyricsClipOverArtwork) {
        // Blurred whole, with no edge to fade; until fitBand judges the stretch, darkened as white needs.
        over.whole = YES;
        over.soft = cut;
        if (!allocateBlur(&over)) goto failed;
        over.feather = malloc(rows * sizeof(uint16_t));
        if (!over.feather) goto failed;
        Lights none = {0};
        uint16_t keep = keepFor(&none);
        for (size_t y = 0; y < rows; y++) over.feather[y] = 256, over.keep[y] = keep;
        return over;
    }
    setKeep(&over, rows, kBandDim);
    if (!over.words) return over;
    // A font size past the margin SGLyricsClipNewWords leaves about the words, itself a font size, and faded in over both, so
    // every line is on picture blurred whole and the blur's edge is gentle and away from them.
    CGFloat reach = round(motion.cut.width * kFont * fontScale);
    over.soft = CGRectIntersection(CGRectMake(cut.origin.x, CGRectGetMaxY(cut) - CGRectGetMaxY(over.drawn) - reach, cut.size.width,
                                              over.drawn.size.height + 2 * reach), cut);
    size_t height = (size_t)over.soft.size.height;
    size_t fade = MAX(MIN((size_t)(2 * reach), height / 2), 1);
    if (!allocateBlur(&over)) goto failed;
    over.feather = malloc(height * sizeof(uint16_t));
    if (!over.feather) goto failed;
    for (size_t y = 0; y < height; y++) over.feather[y] = (uint16_t)(256 * MIN(1.0, MIN(y, height - 1 - y) / (double)fade));
    return over;
failed:
    freeOver(over);
    return (Over){0};
}

// The first of the rows behind the words in a BGRA frame of the video, `base`, at their left edge.
static uint8_t *softRows(uint8_t *base, size_t bytesPerRow, const Over *over) {
    size_t top = (size_t)over->soft.origin.y;
    return base + top * bytesPerRow + (size_t)over->soft.origin.x * 4;
}

// Write the softened rows into the overlay scratch buffer, leaving the decoder frame untouched.
static BOOL blurRows(uint8_t *base, size_t bytesPerRow, size_t frameHeight, const Over *over) {
    size_t top = (size_t)over->soft.origin.y, height = (size_t)over->soft.size.height;
    size_t width = (size_t)over->soft.size.width, rowBytes = width * 4;
    uint8_t *rows = softRows(base, bytesPerRow, over);
    // Match the original full-resolution spread, including its 127-pixel cap.
    uint32_t kernel = MIN((uint32_t)(width * kSoftWidth) | 1, 127);
    // Read from the picture above and below the rows as far as the blur reaches, where the frame has it, so
    // their top and bottom are blurred with what is there rather than their edge drawn out.
    size_t above = MIN(kernel / 2, top), below = MIN(kernel / 2, frameHeight - top - height);
    vImage_Buffer from = {rows - above * bytesPerRow, height + above + below, width, bytesPerRow};
    vImage_Buffer to = {over->blurred, height, width, rowBytes};
    size_t smallWidth = width / 2, smallHeight = (from.height + 1) / 2;
    vImage_Buffer small = {over->small, smallHeight, smallWidth, smallWidth * 4};
    vImage_Buffer blurred = {(uint8_t *)small.data + smallHeight * small.rowBytes, (height + 1) / 2, smallWidth, small.rowBytes};
    uint32_t halfKernel = (kernel / 2) | 1;
    return vImageScale_ARGB8888(&from, &small, NULL, kvImageDoNotTile) == kvImageNoError
        && vImageTentConvolve_ARGB8888(&small, &blurred, NULL, 0, above / 2, halfKernel, halfKernel, NULL, kvImageEdgeExtend | kvImageDoNotTile) == kvImageNoError
        && vImageScale_ARGB8888(&blurred, &to, NULL, kvImageDoNotTile) == kvImageNoError;
}

static void blendRow(uint8_t *out, const uint8_t *sharp, const uint8_t *soft, size_t bytes, uint16_t share) {
    if (share == 256) memcpy(out, soft, bytes);
    else for (size_t i = 0; i < bytes; i++) out[i] = (sharp[i] * (256 - share) + soft[i] * share) >> 8;
}

// The luma (Rec. 709's weights on the stored values) the brightest tenth of the softened picture behind the
// words reaches in a BGRA frame of the video, `base`.
static int lightBehind(uint8_t *base, size_t bytesPerRow, const Over *over) {
    const uint8_t *rows = softRows(base, bytesPerRow, over);
    size_t histogram[256] = {0}, count = 0, seen = 0;
    for (size_t y = 0; y < (size_t)over->soft.size.height; y++) {
        const uint8_t *pixel = rows + y * bytesPerRow + (size_t)over->drawn.origin.x * 4;
        for (size_t x = 0; x < (size_t)over->drawn.size.width; x++, pixel += 4, count++)
            histogram[(pixel[2] * 54 + pixel[1] * 183 + pixel[0] * 19) >> 8]++;
    }
    int light = 255;
    while (light > 0 && (seen += histogram[light]) < count / 10) light--;
    return light;
}

// The band's darkness for the clip's stretch of the video, `from` seconds (taken round its length) for `seconds`,
// set in `over`: by the brightest behind the words of kBandSamples frames spread from its first to its last,
// softened as drawOver softens them. The writer and the preview both call this for the same stretch, so they
// agree. The frames come from an image generator, one decode from a key frame each; one that does not read is
// skipped, and with none the band keeps kBandDim. Dimmed whole, the cut is darkened evenly instead, by what the
// brightest pixel of those frames, blurred, needs (keepFor), as a cover dimmed whole is; with none read, as white needs.
static BOOL measureBand(AVURLAsset *asset, Motion motion, Over *over, double from, double seconds, BOOL (^current)(void)) {
    Lights lights = {0};
    CGRect cut = cutIn(motion);
    AVAssetImageGenerator *generator = [AVAssetImageGenerator assetImageGeneratorWithAsset:asset];
    generator.requestedTimeToleranceBefore = generator.requestedTimeToleranceAfter = kCMTimeZero;
    size_t width = (size_t)motion.stored.width, height = (size_t)motion.stored.height, bytesPerRow = width * 4;
    uint8_t *frame = malloc(bytesPerRow * height);
    double at = fmod(MAX(from, 0), motion.length), span = MAX(seconds - 1 / kMotionFPS, 0);
    int light = 0, samples = 0;
    CMTime previous = kCMTimeInvalid;
    for (int i = 0; frame && i < kBandSamples; i++) {
        if (current && !current()) break;
        CMTime time = CMTimeMakeWithSeconds(fmod(at + span * i / (kBandSamples - 1), motion.length), 600);
        if (CMTIME_IS_VALID(previous) && CMTimeCompare(previous, time) == 0) { samples++; continue; }
        CGImageRef image = [generator copyCGImageAtTime:time actualTime:NULL error:nil];
        if (!image) continue;
        // In the image's own color space, so its values are the decoded ones the clip's frames have.
        CGColorSpaceRef space = CGImageGetColorSpace(image);
        CGContextRef context = space && CGColorSpaceGetModel(space) == kCGColorSpaceModelRGB
            ? CGBitmapContextCreate(frame, width, height, 8, bytesPerRow, space, kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little)
            : SGLyricsClipNewContext(motion.stored, frame, bytesPerRow);
        if (!context) {
            CGImageRelease(image);
            continue;
        }
        CGContextSetBlendMode(context, kCGBlendModeCopy);
        CGContextDrawImage(context, (CGRect){CGPointZero, motion.stored}, image);
        CGContextRelease(context);
        CGImageRelease(image);
        if (!blurRows(frame, bytesPerRow, height, over)) continue;
        previous = time;
        samples++;
        size_t rowBytes = (size_t)over->soft.size.width * 4;
        uint8_t *rows = softRows(frame, bytesPerRow, over);
        for (size_t y = 0; y < (size_t)over->soft.size.height; y++) {
            uint8_t *row = rows + y * bytesPerRow;
            blendRow(row, row, over->blurred + y * rowBytes, rowBytes, over->feather[y]);
        }
        if (over->whole)
            addLights(&lights, frame + (size_t)cut.origin.y * bytesPerRow + (size_t)cut.origin.x * 4, (size_t)cut.size.width,
                      (size_t)cut.size.height, bytesPerRow);
        else light = MAX(light, lightBehind(frame, bytesPerRow, over));
    }
    free(frame);
    if (over->whole) {
        uint16_t keep = keepFor(&lights);
        for (size_t y = 0; y < (size_t)motion.cut.height; y++) over->keep[y] = keep;
    } else if (light) {
        setKeep(over, (size_t)motion.cut.height, MIN(MAX(1 - kBandLight * 255 / light, kBandDim), kBandDarkest));
    }
    return samples == kBandSamples;
}

// One entry per revision, stretch and measured region. Simultaneous preview and video requests
// share the same four seeks. Different lines measure independently, and failed samples can retry.
static void fitBand(AVURLAsset *asset, Motion motion, Over *over, double from, double seconds,
                    SGLyricsClipLayout layout, SGLyricsClipTextSize textSize, BOOL (^current)(void)) {
    if (!over->blurred) return;
    NSDictionary *file = [NSFileManager.defaultManager attributesOfItemAtPath:asset.URL.path error:nil];
    if (!file.fileModificationDate) {
        measureBand(asset, motion, over, from, seconds, current);
        return;
    }
    NSArray *key = @[asset.URL.path, file.fileModificationDate, @(file.fileSize),
        @(CMTimeMakeWithSeconds(from, 600).value), @(CMTimeMakeWithSeconds(seconds, 600).value), @(layout), @(textSize),
        [NSValue valueWithBytes:&over->soft objCType:@encode(CGRect)], [NSValue valueWithBytes:&over->drawn objCType:@encode(CGRect)]];
    static NSCache<NSArray *, NSMutableData *> *bands;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ bands = [NSCache new]; bands.countLimit = 64; });
    NSMutableData *entry;
    @synchronized (bands) {
        entry = [bands objectForKey:key];
        if (!entry) {
            entry = [NSMutableData data];
            [bands setObject:entry forKey:key];
        }
    }
    size_t bytes = (size_t)motion.cut.height * sizeof(*over->keep);
    @synchronized (entry) {
        if (entry.length == bytes) [entry getBytes:over->keep length:bytes];
        else if (measureBand(asset, motion, over, from, seconds, current)) [entry appendBytes:over->keep length:bytes];
    }
}

// Decode read-only and compose directly into the final crop (the preview bitmap or encoder pool).
// Keep the source margins for the convolution so both destinations see the same edge pixels.
static BOOL drawOver(CVPixelBufferRef buffer, Motion motion, Over *over, CGContextRef context) {
    if (!context || CVPixelBufferIsPlanar(buffer) || CVPixelBufferGetPixelFormatType(buffer) != kCVPixelFormatType_32BGRA
        || CVPixelBufferGetWidth(buffer) != (size_t)motion.stored.width || CVPixelBufferGetHeight(buffer) != (size_t)motion.stored.height
        || CVPixelBufferGetBytesPerRow(buffer) < (size_t)motion.stored.width * 4
        || CVPixelBufferLockBaseAddress(buffer, kCVPixelBufferLock_ReadOnly) != kCVReturnSuccess) return NO;
    uint8_t *base = CVPixelBufferGetBaseAddress(buffer);
    size_t stride = CVPixelBufferGetBytesPerRow(buffer);
    if (!base || (over->blurred && !blurRows(base, stride, motion.stored.height, over))) {
        CVPixelBufferUnlockBaseAddress(buffer, kCVPixelBufferLock_ReadOnly);
        return NO;
    }
    CGRect cut = cutIn(motion);
    size_t width = (size_t)cut.size.width, height = (size_t)cut.size.height;
    size_t targetStride = CGBitmapContextGetBytesPerRow(context);
    NSInteger firstSoft = (NSInteger)(over->soft.origin.y - cut.origin.y);
    uint8_t *target = CGBitmapContextGetData(context);
    for (size_t y = 0; y < height; y++) {
        const uint8_t *row = base + ((size_t)cut.origin.y + y) * stride + (size_t)cut.origin.x * 4;
        uint8_t *out = target + y * targetStride;
        NSInteger sy = (NSInteger)y - firstSoft;
        if (over->blurred && sy >= 0 && sy < (NSInteger)over->soft.size.height) {
            const uint8_t *soft = over->blurred + sy * width * 4;
            uint16_t share = over->feather[sy];
            if (share == 256) row = soft;
            else if (share) { blendRow(out, row, soft, width * 4, share); row = out; }
        }
        uint32_t keep = over->keep[y];
        const uint32_t *src = (const uint32_t *)row;
        uint32_t *dst = (uint32_t *)out;
        for (size_t x = 0; x < width; x++) {
            uint32_t v = src[x];
            dst[x] = (((v & 0x00FF00FFu) * keep >> 8) & 0x00FF00FFu) | (((v & 0x0000FF00u) * keep >> 8) & 0x0000FF00u) | (v & 0xFF000000u);
        }
    }
    CVPixelBufferUnlockBaseAddress(buffer, kCVPixelBufferLock_ReadOnly);
    if (over->words) CGContextDrawImage(context, over->drawn, over->words);
    return YES;
}

// Each frame of the video from `from` seconds (taken round its length) for `seconds`, round its end as often
// as needed, timed from 0, to `each`, which returns NO to stop. NO when a read failed.
@interface SGLyricsMotionFrames : NSObject {
    AVURLAsset *asset;
    AVAssetTrack *track;
    Motion motion;
    double at, done, due, seconds, take;
    AVAssetReader *reader;
    AVAssetReaderTrackOutput *output;
}
@property (nonatomic) BOOL failed;
- (instancetype)initWithAsset:(AVURLAsset *)value track:(AVAssetTrack *)video motion:(Motion)shape from:(double)from seconds:(double)duration;
- (CMSampleBufferRef)copyNextSampleAt:(CMTime *)timestamp CF_RETURNS_RETAINED;
@end
@implementation SGLyricsMotionFrames
- (instancetype)initWithAsset:(AVURLAsset *)value track:(AVAssetTrack *)video motion:(Motion)shape from:(double)from seconds:(double)duration {
    if ((self = [super init])) {
        asset = value; track = video; motion = shape;
        at = fmod(MAX(from, 0), motion.length); seconds = duration;
    }
    return self;
}
- (CMSampleBufferRef)copyNextSampleAt:(CMTime *)timestamp {
    const int32_t scale = 600;
    while (!_failed && seconds - done > 0.01) {
      if (!reader) {
        take = MIN(motion.length - at, seconds - done);
        reader = [AVAssetReader assetReaderWithAsset:asset error:nil];
        output = [AVAssetReaderTrackOutput assetReaderTrackOutputWithTrack:track outputSettings:@{
            (id)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA),
        }];
        output.alwaysCopiesSampleData = NO;
        if (!reader || ![reader canAddOutput:output]) { _failed = YES; return NULL; }
        [reader addOutput:output];
        reader.timeRange = CMTimeRangeMake(CMTimeMakeWithSeconds(at, scale), CMTimeMakeWithSeconds(take, scale));
        if (![reader startReading]) { _failed = YES; return NULL; }
      }
        CMSampleBufferRef sample;
        while ((sample = [output copyNextSampleBuffer])) {
            // The first frame may start before `at`; it shows from the start of this stretch.
            CMTime time = CMTimeMakeWithSeconds(done + MAX(CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sample)) - at, 0), scale);
            if (CMTimeGetSeconds(time) < due - 0.002 || CMTimeGetSeconds(time) >= done + take || !CMSampleBufferGetImageBuffer(sample)) {
                CFRelease(sample);
                continue;
            }
            if (timestamp) *timestamp = time;
            // A jump in the video (its loop) starts the schedule again rather than keeping a burst of frames.
            due = due + 1.0 / kMotionFPS < CMTimeGetSeconds(time) ? CMTimeGetSeconds(time) + 0.5 / kMotionFPS : due + 1.0 / kMotionFPS;
            return sample;
        }
        if (reader.status != AVAssetReaderStatusCompleted) { _failed = YES; return NULL; }
        reader = nil; output = nil;
        done += take;
        at = 0;
    }
    return NULL;
}
- (void)dealloc { [reader cancelReading]; }
@end

CGImageRef SGLyricsClipMotionFrame(NSURL *motionFile, NSString *previous, NSString *line, NSString *translation, NSString *next,
                                   double from, double seconds, SGLyricsClipLayout layout) {
    return SGLyricsClipMotionFrameWithTextSize(motionFile, previous, line, translation, next, from, seconds, layout, SGLyricsClipTextMedium);
}

CGImageRef SGLyricsClipMotionFrameWithTextSize(NSURL *motionFile, NSString *previous, NSString *line, NSString *translation, NSString *next,
                                   double from, double seconds, SGLyricsClipLayout layout, SGLyricsClipTextSize textSize) {
    return SGLyricsClipMotionFrameWithFont(motionFile, previous, line, translation, next, from, seconds, layout, textSize, (SGLyricsClipFont){0});
}

CGImageRef SGLyricsClipMotionFrameWithFont(NSURL *motionFile, NSString *previous, NSString *line, NSString *translation, NSString *next,
                                   double from, double seconds, SGLyricsClipLayout layout, SGLyricsClipTextSize textSize, SGLyricsClipFont face) {
    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:motionFile options:nil];
    Motion motion;
    AVAssetTrack *track = motionTrack(asset, &motion);
    if (!track) return NULL;
    Over over = makeOver(motion, previous, line, translation, next, layout, face, textScale(textSize));
    // As the clip judges its band.
    if (!over.keep) return NULL;
    fitBand(asset, motion, &over, from, MIN(seconds, motion.length), layout, textSize, nil);
    CGImageRef frame = NULL;
    SGLyricsMotionFrames *frames = [[SGLyricsMotionFrames alloc] initWithAsset:asset track:track motion:motion from:from seconds:motion.length];
    CMSampleBufferRef sample = [frames copyNextSampleAt:NULL];
    if (sample) {
        CGContextRef context = SGLyricsClipNewContext(motion.cut, NULL, 0);
        if (drawOver(CMSampleBufferGetImageBuffer(sample), motion, &over, context)) frame = CGBitmapContextCreateImage(context);
        if (context) CGContextRelease(context);
        CFRelease(sample);
    }
    freeOver(over);
    return frame;
}

static BOOL writeMotionPartial(NSURL *partial, NSURL *motionFile, NSString *previous, NSString *line, NSString *translation,
                                 NSString *next, double from, double seconds, SGLyricsClipLayout layout, SGLyricsClipTextSize textSize, SGLyricsClipFont face, BOOL (^current)(void)) {
    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:motionFile options:nil];
    Motion motion;
    AVAssetTrack *track = motionTrack(asset, &motion);
    if (!track) return NO;
    // No longer than the video, which is then written whole and loops as it was made to.
    seconds = MIN(seconds, motion.length);
    AVAssetWriter *writer = [AVAssetWriter assetWriterWithURL:partial fileType:AVFileTypeMPEG4 error:nil];
    AVAssetWriterInput *input = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeVideo outputSettings:@{
        AVVideoCodecKey: AVVideoCodecTypeH264,
        AVVideoWidthKey: @(motion.cut.width),
        AVVideoHeightKey: @(motion.cut.height),
        // As SGMotionClip.m's cut: about 2 Mbit/s at a Canvas's 720 x 960.
        AVVideoCompressionPropertiesKey: @{AVVideoAverageBitRateKey: @(motion.cut.width * motion.cut.height * 3)},
    }];
    if (!writer || ![writer canAddInput:input]) return NO;
    [writer addInput:input];
    AVAssetWriterInputPixelBufferAdaptor *adaptor = [AVAssetWriterInputPixelBufferAdaptor
        assetWriterInputPixelBufferAdaptorWithAssetWriterInput:input sourcePixelBufferAttributes:@{
            (id)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA),
            (id)kCVPixelBufferWidthKey: @(motion.cut.width),
            (id)kCVPixelBufferHeightKey: @(motion.cut.height),
            (id)kCVPixelBufferIOSurfacePropertiesKey: @{},
        }];
    if (![writer startWriting]) return NO;
    [writer startSessionAtSourceTime:kCMTimeZero];
    __block Over over = makeOver(motion, previous, line, translation, next, layout, face, textScale(textSize));
    if (!over.keep) {
        [writer cancelWriting];
        return NO;
    }
    fitBand(asset, motion, &over, from, seconds, layout, textSize, current);
    __block BOOL any = NO;
    SGLyricsMotionFrames *frames = [[SGLyricsMotionFrames alloc] initWithAsset:asset track:track motion:motion from:from seconds:seconds];
    BOOL ok = writeReady(writer, input, CMTimeMakeWithSeconds(seconds, 600), current, ^NSInteger {
        CMTime timestamp;
        CMSampleBufferRef sample = [frames copyNextSampleAt:&timestamp];
        if (!sample) return frames.failed || !any ? -1 : 0;
        CVPixelBufferRef buffer = CMSampleBufferGetImageBuffer(sample);
        CVPixelBufferRef cropped = NULL;
        if (writer.status != AVAssetWriterStatusWriting || !adaptor.pixelBufferPool
            || CVPixelBufferPoolCreatePixelBuffer(NULL, adaptor.pixelBufferPool, &cropped) != kCVReturnSuccess) {
            CFRelease(sample);
            return -1;
        }
        if (CVPixelBufferLockBaseAddress(cropped, 0) != kCVReturnSuccess) {
            CVPixelBufferRelease(cropped);
            CFRelease(sample);
            return -1;
        }
        void *pixels = CVPixelBufferGetBaseAddress(cropped);
        CGContextRef context = pixels ? SGLyricsClipNewContext(motion.cut, pixels, CVPixelBufferGetBytesPerRow(cropped)) : NULL;
        BOOL drawn = drawOver(buffer, motion, &over, context);
        if (context) CGContextRelease(context);
        CVPixelBufferUnlockBaseAddress(cropped, 0);
        CFStringRef const colorKeys[] = {kCVImageBufferColorPrimariesKey, kCVImageBufferTransferFunctionKey,
                                        kCVImageBufferYCbCrMatrixKey};
        for (NSUInteger i = 0; i < sizeof(colorKeys) / sizeof(colorKeys[0]); i++) {
            CVAttachmentMode mode;
            CFTypeRef value = CVBufferCopyAttachment(buffer, colorKeys[i], &mode);
            if (value) {
                CVBufferSetAttachment(cropped, colorKeys[i], value, mode);
                CFRelease(value);
            } else {
                CVBufferRemoveAttachment(cropped, colorKeys[i]);
            }
        }
        BOOL appended = drawn && writer.status == AVAssetWriterStatusWriting
            && [adaptor appendPixelBuffer:cropped withPresentationTime:timestamp];
        CVPixelBufferRelease(cropped);
        CFRelease(sample);
        any = YES;
        return appended ? 1 : -1;
    });
    freeOver(over);
    return ok;
}

BOOL SGLyricsClipWriteOverMotion(NSURL *file, NSURL *motionFile, NSString *previous, NSString *line, NSString *translation,
                                 NSString *next, double from, double seconds, SGLyricsClipLayout layout, BOOL (^current)(void)) {
    return SGLyricsClipWriteOverMotionWithTextSize(file, motionFile, previous, line, translation, next, from, seconds, layout, SGLyricsClipTextMedium, current);
}

BOOL SGLyricsClipWriteOverMotionWithTextSize(NSURL *file, NSURL *motionFile, NSString *previous, NSString *line, NSString *translation,
                                 NSString *next, double from, double seconds, SGLyricsClipLayout layout, SGLyricsClipTextSize textSize, BOOL (^current)(void)) {
    return SGLyricsClipWriteOverMotionWithFont(file, motionFile, previous, line, translation, next, from, seconds, layout, textSize, (SGLyricsClipFont){0}, current);
}

BOOL SGLyricsClipWriteOverMotionWithFont(NSURL *file, NSURL *motionFile, NSString *previous, NSString *line, NSString *translation,
                                 NSString *next, double from, double seconds, SGLyricsClipLayout layout, SGLyricsClipTextSize textSize, SGLyricsClipFont face, BOOL (^current)(void)) {
    return publishClip(file, ^BOOL(NSURL *partial) {
        return writeMotionPartial(partial, motionFile, previous, line, translation, next, from, seconds, layout, textSize, face, current);
    });
}

NSString *SGLyricsClipLook(NSURL *motion, SGLyricsClipStyle style, SGLyricsClipLayout layout, BOOL dimmed) {
    return SGLyricsClipLookWithTextSize(motion, style, layout, dimmed, SGLyricsClipTextMedium);
}

NSString *SGLyricsClipLookWithTextSize(NSURL *motion, SGLyricsClipStyle style, SGLyricsClipLayout layout, BOOL dimmed, SGLyricsClipTextSize textSize) {
    return SGLyricsClipLookWithFont(motion, style, layout, dimmed, textSize, (SGLyricsClipFont){0});
}

NSString *SGLyricsClipLookWithFont(NSURL *motion, SGLyricsClipStyle style, SGLyricsClipLayout layout, BOOL dimmed, SGLyricsClipTextSize textSize, SGLyricsClipFont face) {
    long sizeIndex = (long)SGLyricsClipNormalizedTextSize(textSize);
    NSString *dim = dimmed ? @"d" : @"";
    NSString *version = kRenderVersion;
    if (face.kind == SGLyricsClipFontFamily && face.importRevision.length)
        version = [version stringByAppendingFormat:@"i%@", face.importRevision];
    if (face.kind != SGLyricsClipFontSystem) {
        version = [NSString stringWithFormat:@"%@f%ld%@", version, (long)face.kind,
                   face.kind == SGLyricsClipFontFamily ? face.familyName ?: @"" : @""];
    }
    if (!motion) return [NSString stringWithFormat:@"%@-%ldl%ld%@z%ld", version, (long)style, (long)layout, dim, sizeIndex];
    NSString *name = motion.lastPathComponent.stringByDeletingPathExtension;
    return [NSString stringWithFormat:@"%@-m%@s%ldl%ld%@z%ld", version, name.length > 16 ? [name substringToIndex:16] : name, (long)style,
            (long)layout, dim, sizeIndex];
}
