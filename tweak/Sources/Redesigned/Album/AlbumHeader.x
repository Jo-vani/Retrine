// Album redesign: the header the Music app gives an album (iOS 26.4), the same one the playlist redesign
// gives a playlist. The cover runs full bleed across the top of the page and dissolves into the page's
// color; the title, the artist and the kind and date are centered on the bottom of that dissolve; and under
// them one row -- shuffle, a white Play capsule, and add.
//
// Tree (trees/clean/album/01.txt:39-152). The header is one element of the page's scrolling stack,
// id=CreativeWorkPlatform.Components.UI.CreativeWorkHeader, a plain UIView whose height the element framework
// measures from what it holds, down a chain of four stack views:
//
//     UIView {0, 78}                     the top inset, the status bar and the navigation bar's room
//       UIStackView                      the two groups
//         UIView 402x321                 the top group: the cover square, a spacer, and the title block --
//                                        TitleRow, and ParentRow, the artist with a facepile
//         UIView {0, 329} 402x71         the bottom group: Components.UI.MetadataRow (the kind and the date,
//                                        cells of a collection view) and the action row
//
// What the header shows is the redesign's own (the Kit's SGRHeaderInfo), not Spotify's rearranged: moving
// Spotify's stacks meant answering every pass of theirs, and the element framework measured the title for
// its own font. So Spotify's whole column is concealed and the Kit's view is drawn over the header in its
// place, reading its text off Spotify's concealed labels -- so it is in the app's language and follows
// whatever Spotify shows -- and drawing and firing Spotify's own controls. The header keeps its height and its
// place in the stack; Spotify's fade of it as the page scrolls is held off, the info clipped under the bar instead.
//
// Play and shuffle are not in the header. The album page floats them over the page, pinned to the top
// trailing corner outside the scroll (01.txt:1431, :1436): they are concealed where they are, and the row
// draws them and fires them all the same.
#import <AVFoundation/AVFoundation.h>
#import <CoreImage/CoreImage.h>
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRModeFinish.h"
#import "Settings/SGPageStyle.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Kit/SGRPass.h"
#import "Shared/ContextMenu/MenuLayout.h"
#import "Shared/AlbumQueue/AlbumQueue.h"
#import "Shared/AppBackground/SGBackgroundContrast.h"
#import "Redesigned/Kit/SGRMotionBudget.h"
#import "Redesigned/Kit/SGRHeaderClip.h"
#import "Redesigned/Kit/SGRDrawnCover.h"
#import "Redesigned/Playlist/Playlist.h"
#import "Redesigned/Kit/SGRDiscView.h"
#import "Shared/SpotifyMetadata/SGShowCover.h"
#import "Redesigned/Player/Player.h"
#import "Redesigned/Kit/SGRCoverRead.h"
#import "Redesigned/Kit/SGRCoverViewer.h"
#import "Redesigned/Kit/SGRHeroVeil.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/AnimatedArtwork/SGMotionClip.h"
#import "Shared/AnimatedArtwork/SGMotionCatalog.h"
#import "Shared/AnimatedArtwork/SGAlbumCovers.h"
#import "Redesigned/ArtworkStudio/SGRArtworkStudio.h"
#import "Album.h"
#import "AlbumNotes.h"
#import "AlbumCountdown.h"
#import "AlbumSpotifyCounts.h"
#import "Redesigned/ContextMenu/PageURI.h"
#import "SGRCoverBeside.h"

@interface SGAlbumQueuePage : NSObject
+ (NSString *)albumURI:(id)controller;
@end

// A header whose text begins nearer the top than this is one mid load, not one to measure the hero from;
// and an artwork view narrower than this is a placeholder glyph rather than the cover.
static const CGFloat kMinHero = 120, kMinCover = 80;
static const CGFloat kSleeveRadius = 4, kSquareGap = 16;
static const CGFloat kDiscTop = 52, kDiscMargin = 16;
// The room between the pinned chrome's bottom and the top of a square drawn smaller to clear it, in points.
static const CGFloat kChromeGapPoints = 8;

static CGFloat artworkInset(UIView *header) {
    return SGRPageFullCover(SGRKeyAlbumFullCover) ? round(header.window.safeAreaInsets.top / 2) : 0;
}

// The picture-aware cover (SGRKeyAlbumAdaptiveCover, with the Full screen cover). The cover is read (Kit/SGRCoverRead.h)
// and stays sharp, itself, down to kSharpRise above the hero's bottom unless the read moves that; from there down a
// picture drawn off the main thread lies over it, blurred up to the read's radius over kBlurRamp on the quintic ramp
// and mixed in OKLab into the page's color, all of it by the hero's bottom. Under the cover its bottom edge is reflected, at
// least kFootMin past the hero's bottom, so the blur there takes in picture rather than an edge. The title's area,
// SGRHeaderInfoTitleRise up from the bottom, is kept to kTitleL of lightness (kTitleLContrast with Increase Contrast)
// over kTitleShare of it by the dissolve, drawn as a scrim fading in on the quintic ramp over 48pt above it: twice
// the 24pt a straight fade had, so the steepest point of the ramp is no steeper than that fade and draws no dark band
// over the cover. Under an animated cover
// the dissolve stays, beginning where the clip's first frame stops being sharp, between kStillFadeMin and
// kStillFadeMax of the hero's height.
// 80pt left a 19/255 row step at a scanned sleeve's pale border, only 16pt below the sharp end.
// Reach the same maximum in 40pt so that border is softened before it crosses the title.
static const CGFloat kSharpRise = 30, kBlurRamp = 40, kFootMin = 24;
static const CGFloat kTitleL = 0.58, kTitleLContrast = 0.50, kTitleShare = 0.9, kTitleBlendMargin = 0.005;
static const size_t kTitleStride = 2;   // pixels and rows of the title's area measured, in pixels
static const CGFloat kStillFadeMin = 0.4384, kStillFadeMax = 0.70;
// A tall still dissolves from kTallLead above its title, so on the quintic ramp the title's top shows at most two thirds
// of the still, as a straight ramp from 24pt above did.
static const CGFloat kTallLead = 40;
// Only the transition band is capped at 2x; the sharp UIImageView above it keeps the display's native scale.
// At 3x a cold simulator render spent 342ms in CI blur alone. 2x bounds that pixel work to four ninths.
// Over the cover (0) and under an animated cover (0.5).
static const CGFloat kRenderMaxScale = 2, kRenderZ = 0.25;
// How long a render waits, once, for the page's color to arrive before it draws into the color there is.
static const NSTimeInterval kColorWait = 0.6;
// Rendered pictures kept, by bytes: three heroes across a 3x phone.
static const NSUInteger kRenderCacheBytes = 20 * 1024 * 1024;
static const NSUInteger kLoggedRenders = 6;

static BOOL adaptiveCoverOn(void) {
    static BOOL on;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ on = SGFlag(SGRKeyAlbumAdaptiveCover, NO); });
    return on;
}

static char kHeaderKey, kCoverKey, kTitleKey, kParentKey, kMetaKey, kAddKey, kPlayKey, kShuffleKey;
static void concealBarWash(UIView *bar);
static char kHeroKey, kHeroHeightKey, kHeaderHeightKey, kInfoKey, kHeaderWatchedKey, kRetryKey;
static char kExploreKey, kRowWatchedKey, kMoreKey, kPinnedMoreKey, kPinnedDownloadKey;
static char kBellKey, kSettingsKey, kFollowKey;

#pragma mark - moving Spotify's views

// The outermost view that still wraps the control exactly: the element view Spotify's layout places, so
// concealing it leaves the control itself alone to be read and fired.
static UIView *wrapperFor(UIView *control, UIView *stop) {
    UIView *wrapper = control;
    for (UIView *v = control.superview; v && v != stop; v = v.superview) {
        if (fabs(v.bounds.size.width - control.bounds.size.width) > 4) break;
        if (fabs(v.bounds.size.height - control.bounds.size.height) > 4) break;
        wrapper = v;
    }
    return wrapper;
}

// One of the two controls Spotify floats over the page. They are direct children of the page and 48pt
// across, so only the small children are searched: the wash, the tab and the navigation bar are the width
// of the page, and walking into the tab would be walking the whole list on every pass that missed.
static UIView *floatingIn(UIView *page, NSString *identifier, const void *cacheKey) {
    for (UIView *sub in page.subviews) {
        if (sub.bounds.size.width > 120) continue;
        UIView *found = SGRFindByIdentifier(sub, identifier, cacheKey);
        if (found) return found;
    }
    return nil;
}

static void setFrame(UIView *view, CGRect frame) {
    if (view && !CGRectIsEmpty(frame) && !CGRectEqualToRect(view.frame, frame)) view.frame = frame;
}

// The stack Spotify arranges the header's buttons in: the first one above `button`.
static UIView *rowOf(UIView *button, UIView *header) {
    for (UIView *v = button.superview; v && v != header; v = v.superview) {
        if ([v isKindOfClass:UIStackView.class]) return v;
    }
    return nil;
}

// Installs `laidOut` on the view's own pass once, under `key`.
static void watch(UIView *view, const void *key, void (^laidOut)(UIView *view)) {
    if (!view || objc_getAssociatedObject(view, key)) return;
    objc_setAssociatedObject(view, key, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SGRObserveLayout(view, laidOut);
}

#pragma mark - the picture-aware cover, drawn

// What a picture-aware cover is drawn from, every length in the hero's points.
typedef struct {
    CGSize size;            // the hero
    CGRect place;           // where the cover is laid out in it
    CGFloat scale;
    CGFloat sharpEnd;       // where it stops being sharp
    CGFloat blurRadius;     // the most the blur below that reaches
    CGFloat mixStart;       // where the mix into the page's color begins; it ends at the bottom
    SGRLab page;
    CGFloat titleL;         // the most the title's area may be
} SGRCoverDrawing;

// The drawn picture, where in the hero it goes from down to the bottom, and the scrim's alpha the title's area needs.
@interface SGRCoverRender : NSObject
@property (nonatomic) UIImage *image;
// A pointer in the cache key is only an index. Zeroing weak identity rejects recycled source addresses.
@property (nonatomic, weak) UIImage *source;
@property (nonatomic) CGFloat top;
@property (nonatomic) CGFloat scrimAlpha;
@property (nonatomic) CGFloat dissolveHeight;
@end

@implementation SGRCoverRender
@end

static dispatch_queue_t renderQueue(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        queue = dispatch_queue_create("spotifyglass.redesign.album.cover", dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_UTILITY, 0));
    });
    return queue;
}

static NSCache<NSString *, SGRCoverRender *> *renderCache(void) {
    static NSCache *cache;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        cache = [NSCache new];
        cache.totalCostLimit = kRenderCacheBytes;
    });
    return cache;
}

static CGColorSpaceRef renderSpace(void) {
    static CGColorSpaceRef space;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB); });
    return space;
}

// Render queue only.
static CIContext *renderContext(void) {
    static CIContext *context;
    if (!context) context = [CIContext contextWithOptions:@{kCIContextCacheIntermediates: @NO}];
    return context;
}

static CGContextRef newRenderBitmap(size_t width, size_t height) {
    return CGBitmapContextCreate(NULL, width, height, 8, width * 4, renderSpace(), (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
}

static CGRect aspectFill(CGSize image, CGRect into) {
    CGFloat scale = MAX(into.size.width / image.width, into.size.height / image.height);
    CGSize drawn = CGSizeMake(image.width * scale, image.height * scale);
    return CGRectMake(CGRectGetMidX(into) - drawn.width / 2, CGRectGetMidY(into) - drawn.height / 2, drawn.width, drawn.height);
}

// The cover as the hero lays it out, over the page's color, with its bottom edge reflected down to `height` points.
static CGContextRef newSharpCanvas(UIImage *cover, const SGRCoverDrawing *d, CGFloat height, size_t pixelsWide, size_t pixelsHigh) {
    CGContextRef context = newRenderBitmap(pixelsWide, pixelsHigh);
    if (!context) return NULL;
    CGContextTranslateCTM(context, 0, pixelsHigh);
    CGContextScaleCTM(context, d->scale, -d->scale);
    CGFloat r, g, b;
    SGRLabToRGB(d->page, &r, &g, &b);
    CGContextSetRGBFillColor(context, r, g, b, 1);
    CGContextFillRect(context, CGRectMake(0, 0, d->size.width, height));
    UIGraphicsPushContext(context);
    CGRect drawn = aspectFill(cover.size, d->place);
    CGContextSaveGState(context);
    CGContextClipToRect(context, d->place);
    [cover drawInRect:drawn];
    CGContextRestoreGState(context);
    CGFloat bottom = CGRectGetMaxY(d->place);
    if (bottom < height) {
        CGContextSaveGState(context);
        CGContextClipToRect(context, CGRectMake(0, bottom, d->size.width, height - bottom));
        CGContextTranslateCTM(context, 0, 2 * bottom);
        CGContextScaleCTM(context, 1, -1);
        CGContextClipToRect(context, d->place);
        [cover drawInRect:drawn];
        CGContextRestoreGState(context);
    }
    UIGraphicsPopContext();
    return context;
}

// Every kTitleStride-th pixel of every kTitleStride-th row of `context` from `from` up to `to`, as RGB.
static void appendSamples(NSMutableData *samples, CGContextRef context, size_t from, size_t to) {
    const uint8_t *pixels = CGBitmapContextGetData(context);
    size_t rowBytes = CGBitmapContextGetBytesPerRow(context), wide = CGBitmapContextGetWidth(context);
    for (size_t row = from; row < to; row += kTitleStride) {
        for (size_t x = 0; x < wide; x += kTitleStride) [samples appendBytes:pixels + row * rowBytes + x * 4 length:3];
    }
}

// The blur's radius, in points, at a row of the canvas: none above the sharp end, then up to the most over kBlurRamp.
static CGFloat blurAt(const SGRCoverDrawing *d, size_t row) {
    CGFloat y = (row + 0.5) / d->scale;
    return d->blurRadius * SGRHeroVeilRamp((y - d->sharpEnd) / kBlurRamp);
}

// Interpolate Gaussian-blurred pictures at neighbouring radii, never the sharp source (except below half a point).
// A fractional variable-blur mask retains sharp edges; an all-white mask pays for a variable blur without using
// its mask. Radius bands keep Gaussian work bounded.
static const CGFloat kFinestBlur = 0.5;
static CGFloat blurOctave(const SGRCoverDrawing *d, CGFloat radius) {
    CGFloat octave = d->blurRadius;
    while (octave / 2 >= radius && octave / 2 >= kFinestBlur) octave /= 2;
    return octave;
}

static CIImage *blurredCover(CIImage *source, CGFloat radiusPixels) {
    if (radiusPixels == 0) return source;
    return [source imageByApplyingGaussianBlurWithSigma:radiusPixels];
}

// The rows from `start` down mixed into the page's color, all of it by the last row.
static void mixRows(CGContextRef context, size_t start, size_t pixelsWide, size_t pixelsHigh, SGRLab page) {
    uint8_t *pixels = CGBitmapContextGetData(context);
    size_t rowBytes = CGBitmapContextGetBytesPerRow(context), span = pixelsHigh - start;
    for (size_t row = start; row < pixelsHigh; row++) {
        CGFloat weight = SGRHeroVeilRamp((CGFloat)(row + 1 - start) / span);
        if (weight <= 0) continue;
        uint8_t *pixel = pixels + row * rowBytes;
        for (size_t x = 0; x < pixelsWide; x++, pixel += 4) {
            SGRLab lab = SGRLabFromRGB8(pixel);
            lab = (SGRLab){lab.L + (page.L - lab.L) * weight, lab.a + (page.a - lab.a) * weight, lab.b + (page.b - lab.b) * weight};
            SGRLabToRGB8(lab, pixel);
        }
    }
}

// The alpha of the page's color over the title's area, as Core Animation blends it, that holds kTitleShare of its
// pixels to the cap: 0 when they already are.
static CGFloat scrimAlpha(NSData *samples, const SGRCoverDrawing *d) {
    const uint8_t *sample = samples.bytes;
    size_t count = samples.length / 3, allowed = (size_t)floor(count * (1 - kTitleShare));
    CGFloat r, g, b, cap = d->titleL - kTitleBlendMargin;
    SGRLabToRGB(d->page, &r, &g, &b);
    // How many are over the cap, by a margin for the 8-bit blend, with the page's color over them at `alpha`.
    size_t (^over)(CGFloat) = ^size_t(CGFloat alpha) {
        size_t lighter = 0;
        for (size_t i = 0; i < count; i++) {
            const uint8_t *s = sample + i * 3;
            lighter += SGRLabFromRGB(s[0] / 255.0 * (1 - alpha) + r * alpha, s[1] / 255.0 * (1 - alpha) + g * alpha,
                                     s[2] / 255.0 * (1 - alpha) + b * alpha).L > cap;
        }
        return lighter;
    };
    if (!count || over(0) <= allowed) return 0;
    CGFloat low = 0, high = 1;
    for (int i = 0; i < 10; i++) {
        CGFloat alpha = (low + high) / 2;
        if (over(alpha) > allowed) low = alpha;
        else high = alpha;
    }
    return ceil(high * 100) / 100;
}

// The picture-aware cover from the sharp end down to the hero's bottom, where it is drawn over the cover: blurred
// below the sharp end, mixed into the page's color from the mix's start to the bottom. Above it the cover itself
// shows, the very pixels the drawing starts from. Render queue.
static SGRCoverRender *renderCover(UIImage *cover, SGRCoverDrawing d) {
    CFTimeInterval began = CACurrentMediaTime();
    size_t wide = (size_t)lround(d.size.width * d.scale), high = (size_t)lround(d.size.height * d.scale);
    CGFloat canvasHeight = d.size.height + kFootMin;
    size_t canvasHigh = (size_t)lround(canvasHeight * d.scale);
    size_t sharpRows = (size_t)MIN(high - 1, MAX(0, lround(d.sharpEnd * d.scale))), rows = high - sharpRows;
    CGContextRef canvas = newSharpCanvas(cover, &d, canvasHeight, wide, canvasHigh);
    CGImageRef canvasImage = canvas ? CGBitmapContextCreateImage(canvas) : NULL;
    CGContextRef context = canvasImage ? newRenderBitmap(wide, rows) : NULL;
    if (!context) {
        CGImageRelease(canvasImage);
        CGContextRelease(canvas);
        return nil;
    }
    // The canvas's rows from the sharp end as they are, its row sharpRows on the drawing's first.
    CGContextDrawImage(context, CGRectMake(0, (CGFloat)rows + sharpRows - canvasHigh, wide, canvasHigh), canvasImage);
    CFTimeInterval canvasDone = CACurrentMediaTime();
    CIImage *source = d.blurRadius > 0 ? [[CIImage imageWithCGImage:canvasImage] imageByClampingToExtent] : nil;
    for (size_t row = sharpRows; source && row < high;) {
        CGFloat radius = blurAt(&d, row);
        if (radius <= 0) {
            row++;
            continue;
        }
        // The band of rows in this octave, the radius only growing down the canvas.
        CGFloat octave = blurOctave(&d, radius);
        size_t end = row + 1;
        while (end < high && blurOctave(&d, blurAt(&d, end)) == octave) end++;
        // Core Image counts up from the bottom of the canvas, the drawing from the bottom of the hero.
        CGRect band = CGRectMake(0, canvasHigh - end, wide, end - row);
        CGFloat lower = octave / 2 < kFinestBlur ? 0 : octave / 2;
        CGContextRef bands[2] = {newRenderBitmap(wide, end - row), newRenderBitmap(wide, end - row)};
        BOOL complete = bands[0] && bands[1];
        for (int i = 0; complete && i < 2; i++) {
            CIImage *blur = blurredCover(source, (i ? octave : lower) * d.scale);
            CGImageRef image = [renderContext() createCGImage:blur fromRect:band format:kCIFormatRGBA8 colorSpace:renderSpace()];
            complete = image != NULL;
            if (image) CGContextDrawImage(bands[i], CGRectMake(0, 0, wide, end - row), image);
            CGImageRelease(image);
        }
        if (complete) {
            uint8_t *target = CGBitmapContextGetData(context);
            const uint8_t *a = CGBitmapContextGetData(bands[0]), *b = CGBitmapContextGetData(bands[1]);
            for (size_t y = row; y < end; y++) {
                CGFloat t = (blurAt(&d, y) - lower) / (octave - lower);
                size_t offset = (y - row) * wide * 4, dest = (y - sharpRows) * wide * 4;
                for (size_t x = 0; x < wide * 4; x++)
                    target[dest + x] = (uint8_t)lround(a[offset + x] + (b[offset + x] - a[offset + x]) * t);
            }
        }
        CGContextRelease(bands[0]);
        CGContextRelease(bands[1]);
        if (!complete) {
            CGImageRelease(canvasImage);
            CGContextRelease(canvas);
            CGContextRelease(context);
            return nil;
        }
        row = end;
    }
    CGImageRelease(canvasImage);
    CFTimeInterval blurDone = CACurrentMediaTime();
    size_t mixRow = (size_t)MIN(high - 1, MAX(sharpRows, lround(d.mixStart * d.scale)));
    mixRows(context, mixRow - sharpRows, wide, rows, d.page);
    CFTimeInterval mixDone = CACurrentMediaTime();
    // The title's area as it shows: the cover above the drawing, the drawing below.
    size_t titleRow = (size_t)MIN(high - 1, MAX(0, lround((d.size.height - SGRHeaderInfoTitleRise) * d.scale)));
    NSMutableData *title = [NSMutableData data];
    if (titleRow < sharpRows) appendSamples(title, canvas, titleRow, sharpRows);
    appendSamples(title, context, titleRow > sharpRows ? titleRow - sharpRows : 0, rows);
    CGContextRelease(canvas);
    SGRCoverRender *render = [SGRCoverRender new];
    render.source = cover;
    render.scrimAlpha = scrimAlpha(title, &d);
    render.top = sharpRows / d.scale;
    render.dissolveHeight = d.size.height - d.mixStart;
    CGImageRef image = CGBitmapContextCreateImage(context);
    CGContextRelease(context);
    render.image = [UIImage imageWithCGImage:image scale:d.scale orientation:UIImageOrientationUp];
    CGImageRelease(image);
    static NSUInteger profiled;
    if (profiled++ < kLoggedRenders)
        SGLog(@"redesign album: cover stages canvas %.1f, blur %.1f, mix %.1f, title %.1f ms; main thread %d; sharp %.1f, mix %.1f pt",
              (canvasDone - began) * 1000, (blurDone - canvasDone) * 1000, (mixDone - blurDone) * 1000,
              (CACurrentMediaTime() - mixDone) * 1000, NSThread.isMainThread, d.sharpEnd, d.mixStart);
    return render;
}

#pragma mark - the cover, full bleed

// Reflect the top edge under the status bar, including the current frame of a playing clip.
@interface SGRAlbumArt : UIView
@end
@implementation SGRAlbumArt
+ (Class)layerClass { return CAReplicatorLayer.class; }
@end

typedef NS_ENUM(NSInteger, SGRAlbumMotionLayout) {
    SGRAlbumMotionPending,
    SGRAlbumMotionFit,
    SGRAlbumMotionReserve
};

// The picture and rendered transition share a rest-sized surface, zoomed by SGRStretchHero on a pull.
// Only that surface dissolves, under the Kit's quintic mask, the
// title contrast scrim on it with the picture: the scrim darkens the picture under the title as much as it did over
// the surface, and it is gone by the hero's foot as the picture is, so the foot meets whatever the field shows under it
// (its fade to black on a pull included) with no edge. The square's shadow stays outside it.
//
// A tap on the picture, above where the title starts, opens the cover full screen (Kit/SGRCoverViewer.h): the still
// cover, even while the animated one plays. The Kit's view over the header answers only its buttons and the
// artist line and Spotify's column takes no touches, so the picture is what a tap anywhere else lands on; a
// drag still scrolls the page, whose pan sees every touch under it. A hold there opens the cover's menu
// (AlbumCoverMenu.m) for the album URI the page has at that moment, and VoiceOver has it as an action.
@interface SGRAlbumHero : SGRStretchHero <UIGestureRecognizerDelegate>
@property (nonatomic, weak) UIView *sourceHeader;
@property (nonatomic, weak) UIView *navigationBar;
@property (nonatomic, readonly) UIImageView *picture;
@property (nonatomic, copy) UIColor *fieldColor;
// Where Spotify lays its cover square out, in the hero's coordinates. With Full bleed covers off the picture is
// drawn there instead (smaller where the pinned chrome covers it, -sgr_card), on the field with neither gradient,
// until an animated cover fills the hero over it.
@property (nonatomic) CGRect square;
// The header's width when the square was taken.
@property (nonatomic) CGFloat squareWidth;
// The page's pinned ⋯ and download (the glass over the top trailing corner) in the hero's coordinates with the page at
// rest, CGRectNull while neither is pinned to the page. Where it covers the square, the square is drawn smaller under
// it (-sgr_card).
@property (nonatomic) CGRect chrome;
@property (nonatomic) CGRect besideFrame;
@property (nonatomic, readonly) BOOL discOn;
@property (nonatomic, readonly) SGRPageStyle pageStyle;
@property (nonatomic, readonly) SGRDiscView *disc;
- (void)configureDisc:(BOOL)enabled style:(SGRPageStyle)style;
- (CGFloat)reserveMotionAspect;
- (BOOL)fitPendingMotion;
@property (nonatomic, readonly) CGFloat stillAspect;
@property (nonatomic, readonly) BOOL displaysMotion;
@property (nonatomic) CGFloat fullBleedTitleTop;
@property (nonatomic) BOOL hasFullBleedLayout;
// The cover in Spotify's artwork view, and every cover it puts there afterward: the hero keeps itself
// right, rather than being handed a picture on each of the header's passes and staying empty between them.
- (void)followCover:(UIImageView *)source;
// The artwork view in Spotify's cover element followed, or, while none in it is at the lookup's size, waited for.
- (void)followCoverIn:(UIView *)element;
// Apple Music's animated cover over the picture, where the album has one. The same album again is a no-op.
- (void)playMotionForArtist:(NSString *)artist album:(NSString *)album;
// The square's shadow, copied off whichever layer under Spotify's concealed cover casts one (its ShadowContainer),
// so the album's square has the shadow the playlist's -- Spotify's own square -- does. Once found, a no-op.
- (void)takeShadowFrom:(UIView *)cover;
// The scroll veil over the picture (Kit/SGRHeroVeil.h); nil while it is off.
@property (nonatomic, readonly) SGRHeroVeil *veil;
@end

static UIView *arrangedHeaderItem(UIView *header);
static NSString *headerURI(UIView *header, UIView *page);

@implementation SGRAlbumHero {
    CAGradientLayer *_dissolve;
    CALayer *_shadow;   // under the square, which clips and so cannot cast its own
    __weak UIImageView *_cover;
    UIImage *_overlayImage, *_shownPicture;
    NSString *_pictureAlbum;
    __weak UIView *_awaited;   // the cover element whose image views wait for the artwork (-followCoverIn:)
    UIView *_artwork;
    UIView *_extension;   // iOS 26's UIBackgroundExtensionView around the picture, nil before it
    NSString *_motionAlbum;
    __weak UIView *_motionPage;
    NSString *_motionRelease;
    NSString *_motionURI, *_artistName, *_albumName;
    SGMotionTicket *_choiceTicket;
    NSUInteger _motionGeneration;
    BOOL _motionInvalidated, _motionEnabled;
    BOOL _waitingForReveal;
    CGFloat _motionAspect;
    SGRAlbumMotionLayout _motionLayout;
    CALayer *_motion;
    SGRHeaderClip *_clip;
    SGRHeaderPage *_clipPage;
    NSHashTable *_motionScrolls;
    BOOL _resigning, _background;
    BOOL _fullCover;
    __weak SGRDiscViewer *_viewer;
    BOOL _discVideo, _mayPrint;
    NSString *_discClipState, *_discSlideState;
    CGRect _sleeve;
    SGRCoverReading *_coverReading, *_stillReading;   // the cover's, and its animated cover's first frame's
    NSURL *_stillFile;                                // the animated cover _stillReading is (being) read from
    UIImage *_poster;
    UIColor *_detailBackground;
    UIImage *_editorial;
    CALayer *_tallStill;
    CALayer *_render;                                 // the drawn picture over the cover, nil until one is drawn
    CGFloat _renderTop;                               // where it begins, down to the hero's bottom
    CGFloat _renderDissolveHeight;
    NSString *_renderKey;                             // what _render shows or is being drawn with
    NSUInteger _renderGeneration;
    CGFloat _scrimAlpha;                              // the dissolve's over the title's area, with _render shown
    BOOL _colorWaitBegun, _colorWaitOver;
}

static char kScrollContext;

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _chrome = CGRectNull;
    self.clipsToBounds = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton | UIAccessibilityTraitImage;
    self.accessibilityLabel = SGL(@"settings.album.cover_viewer.cover", @"Album cover");
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(sgr_tapped:)];
    tap.delegate = self;
    [self addGestureRecognizer:tap];
    UILongPressGestureRecognizer *hold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(sgr_held:)];
    hold.delegate = self;
    [self addGestureRecognizer:hold];

    _artwork = [[SGRAlbumArt alloc] initWithFrame:self.restBounds];
    [self.content addSubview:_artwork];
    _picture = [[UIImageView alloc] initWithFrame:self.bounds];
    SGAlbumCoverMarkOwnedImageView(_picture);
    _picture.contentMode = UIViewContentModeScaleAspectFill;
    _picture.clipsToBounds = YES;
    // The cover is square and the hero runs a little taller, so a fill cut its sides: a title set edge to
    // edge on the cover lost its ends. On iOS 26 the cover stays whole at the top and the system carries its
    // bottom edge down the rest, as the Music app's album page does; before, it fills as it always did.
    Class extension = NSClassFromString(@"UIBackgroundExtensionView");
    if (extension) {
        _extension = [[extension alloc] initWithFrame:self.bounds];
        [_extension setValue:@NO forKey:@"automaticallyPlacesContentView"];
        [_extension setValue:_picture forKey:@"contentView"];
        [_artwork addSubview:_extension];
    } else {
        _picture.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [_artwork addSubview:_picture];
    }

    // At the bottom, under the picture's layer.
    _shadow = [CALayer layer];
    _shadow.hidden = YES;
    [self.layer insertSublayer:_shadow atIndex:0];

    _dissolve = [CAGradientLayer layer];
    _dissolve.zPosition = 2;
    _dissolve.hidden = YES;
    [self.content.layer addSublayer:_dissolve];
    _fullCover = SGRPageFullCover(SGRKeyAlbumFullCover);
    if (SGRHeroScrollVeilOn()) {
        _veil = [[SGRHeroVeil alloc] initWithHero:self];
        _veil.stretchesItself = YES;
        [self sgr_fitVeil];
    }
    self.fieldColor = SGRNeutralField();
    // The color is read off the main thread, so it can land after the last layout pass of the page.
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserver:self selector:@selector(sgr_coverChanged:) name:SGAlbumCoverChanged object:nil];
    [center addObserver:self selector:@selector(sgr_coverChanged:) name:SGArtworkStudioChanged object:nil];
    [center addObserver:self selector:@selector(sgr_updateMotion) name:SGRPlayerVisibilityDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(sgr_updateMotion) name:SGRCoverViewerChanged object:nil];
    [center addObserver:self selector:@selector(sgr_fieldColorDidChange) name:SGRFieldColorDidChangeNotification object:nil];
    __weak SGRAlbumHero *weakHero = self;
    SGAlbumCoverObserveOverlay(_picture, ^(UIImage *image) {
        SGRAlbumHero *hero = weakHero;
        if (!hero) return;
        hero->_overlayImage = image;
        if (image && hero->_editorial) [hero sgr_dropMotion];
        [hero sgr_setPicture:image ?: hero->_picture.image];
    });
    _clipPage = [[SGRHeaderPage alloc] initWithRefresh:^{ [weakHero sgr_updateMotion]; }];
    [center addObserver:self selector:@selector(sgr_updateMotion) name:UIApplicationDidReceiveMemoryWarningNotification object:nil];
    SGRObserveSceneChanges(self, @selector(sgr_updateMotion));
    for (NSNotificationName name in @[UIApplicationDidBecomeActiveNotification, UIApplicationWillResignActiveNotification,
                                      UIApplicationDidEnterBackgroundNotification])
        [center addObserver:self selector:@selector(sgr_appState:) name:name object:nil];
    for (NSNotificationName name in @[NSProcessInfoPowerStateDidChangeNotification, NSProcessInfoThermalStateDidChangeNotification,
                                      UIAccessibilityReduceMotionStatusDidChangeNotification,
                                      UIAccessibilityVideoAutoplayStatusDidChangeNotification]) {
        [center addObserver:self selector:@selector(sgr_updateMotionSoon) name:name object:nil];
    }
    return self;
}

- (void)dealloc {
    [_choiceTicket cancel];
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [self sgr_stopWatchingViewport];
    [self sgr_dropMotion];
}

- (void)sgr_fieldColorDidChange {
    if (self.superview) self.fieldColor = SGRAlbumFieldColor(self);
}

- (void)sgr_discPaletteChanged:(NSNotification *)note {
    if (_disc && note.object == SGRAlbumField(self)) {
        _disc.albumColour = ((SGRArtworkField *)note.object).paletteColor;
        _viewer.disc.albumColour = _disc.albumColour;
    }
}

// A square stays where the page puts it, as the playlist's does (Spotify places that one), with its picture alone
// blurred and dimmed; a picture across the hero, full screen or a clip over the square, is the hero's, moved and all.
- (void)sgr_fitVeil {
    BOOL square = !_fullCover && !self.displaysMotion && CGRectIsEmpty(_besideFrame);
    CALayer *picture = self.stillAspect > 1 ? _tallStill : (_extension ?: _picture).layer;
    NSArray<CALayer *> *art = _motion ? @[picture, _motion] : @[picture];
    if (_render) art = [art arrayByAddingObject:_render];
    _veil.art = square ? @[] : art;
    _veil.surface = square ? _picture : _artwork;
}

- (CGRect)sgr_mediaFrame {
    CGRect bounds = self.restBounds;
    CGFloat inset = _hasFullBleedLayout && CGRectIsEmpty(_besideFrame) ? artworkInset(self.superview) : 0;
    if (self.stillAspect > 1) inset = MIN(inset, kChromeGapPoints);
    return CGRectMake(0, inset, bounds.size.width, MAX(0, bounds.size.height - inset));
}

- (CGRect)sgr_fullPicture {
    CGRect frame = [self sgr_mediaFrame];
    if (_hasFullBleedLayout && CGRectIsEmpty(_besideFrame)) frame.size.height = frame.size.width;
    else if (_extension) frame.size.height = MIN(frame.size.width, frame.size.height);
    return frame;
}

- (CGRect)restBounds {
    return CGRectIsEmpty(_besideFrame) ? [super restBounds] : (CGRect){CGPointZero, _besideFrame.size};
}

- (void)setBesideFrame:(CGRect)frame {
    if (CGRectEqualToRect(_besideFrame, frame)) return;
    BOOL wasTall = self.stillAspect > 0;
    _besideFrame = frame;
    if (!CGRectIsEmpty(frame)) SGRAlbumField(self).awaitingArtwork = NO;
    if (wasTall != (self.stillAspect > 0)) {
        [self sgr_syncStillColor];
        if (self.sgr_adaptive) [self sgr_readCover:_shownPicture];
    }
    [self sgr_place];
    [self setNeedsLayout];
}

- (void)setFullBleedTitleTop:(CGFloat)top {
    if (_fullBleedTitleTop == top) return;
    _fullBleedTitleTop = top;
    [self setNeedsLayout];
}

- (void)setHasFullBleedLayout:(BOOL)hasFullBleedLayout {
    if (_hasFullBleedLayout == hasFullBleedLayout) return;
    _hasFullBleedLayout = hasFullBleedLayout;
    [self setNeedsLayout];
}

- (void)sgr_place {
    if (!CGRectIsEmpty(_besideFrame)) {
        if (!CGRectEqualToRect(self.frame, _besideFrame)) self.frame = _besideFrame;
        return;
    }
    [super sgr_place];
}

// The part of the picture over no text: above the title in full-bleed layout, else SGRHeaderInfoTitleRise from bottom.
- (CGRect)sgr_coverArea {
    if (!CGRectIsEmpty(_besideFrame)) return self.bounds;
    if ((_discOn || _pageStyle) && !self.displaysMotion) {
        CGRect area = _sleeve;
        if (_disc && !_disc.hidden) area = CGRectUnion(area, _disc.frame);
        return [self.content convertRect:area toView:self];
    }
    if (_hasFullBleedLayout) {
        CGFloat end = [self convertPoint:CGPointMake(0, _fullBleedTitleTop) fromView:self.superview].y;
        return CGRectMake(0, 0, self.bounds.size.width, MAX(0, MIN(end, self.bounds.size.height)));
    }
    return CGRectMake(0, 0, self.bounds.size.width, MAX(0, self.bounds.size.height - SGRHeaderInfoTitleRise));
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldReceiveTouch:(UITouch *)touch {
    return _shownPicture && CGRectContainsPoint([self sgr_coverArea], [touch locationInView:self]);
}

- (void)sgr_openCover {
    SGRShowCover(_shownPicture, SGL(@"settings.album.cover_viewer.cover", @"Album cover"));
}

- (void)sgr_tapped:(UITapGestureRecognizer *)tap {
    CGPoint point = [tap locationInView:self.content];
    if (_disc && !_disc.hidden && !CGRectContainsPoint(_sleeve, point) &&
        [[UIBezierPath bezierPathWithOvalInRect:_disc.frame] containsPoint:point]) [self sgr_openDisc];
    else [self sgr_openCover];
}

- (void)sgr_openDisc {
    UIViewController *top = SGTopController();
    if (!top || !_disc.window || _disc.hidden || _viewer) return;
    [_disc.layer removeAnimationForKey:@"slide"];
    __weak SGRAlbumHero *weakSelf = self;
    SGRDiscViewer *viewer = [[SGRDiscViewer alloc] initWithSource:_disc refresh:^{
        [weakSelf sgr_placeClip];
        [weakSelf sgr_updateMotion];
    }];
    _viewer = viewer;
    SGPresentDark(viewer);
    [top presentViewController:viewer animated:NO completion:nil];
}

- (void)sgr_held:(UILongPressGestureRecognizer *)hold {
    if (hold.state == UIGestureRecognizerStateBegan) [self sgr_openCoverMenuAt:[hold locationInView:self]];
}

- (BOOL)sgr_openCoverMenuAt:(CGPoint)point {
    return SGRAlbumCoverShowMenu(self, point, SGRAlbumCoverURI(self), _artistName, _albumName);
}

- (NSArray<UIAccessibilityCustomAction *> *)accessibilityCustomActions {
    if (!SGRAlbumCoverURI(self)) return nil;
    __weak SGRAlbumHero *weakSelf = self;
    return @[[[UIAccessibilityCustomAction alloc] initWithName:SGL(@"settings.album.cover_choice.action", @"Choose cover")
                                                 actionHandler:^BOOL(UIAccessibilityCustomAction *action) {
        SGRAlbumHero *hero = weakSelf;
        CGRect area = [hero sgr_coverArea];
        return [hero sgr_openCoverMenuAt:CGPointMake(CGRectGetMidX(area), CGRectGetMidY(area))];
    }]];
}

- (BOOL)isAccessibilityElement {
    return _shownPicture != nil;
}

- (CGRect)accessibilityFrame {
    if (_disc && !_disc.hidden) return UIAccessibilityConvertFrameToScreenCoordinates(_sleeve, self.content);
    return UIAccessibilityConvertFrameToScreenCoordinates([self sgr_coverArea], self);
}

- (BOOL)accessibilityActivate {
    [self sgr_openCover];
    return YES;
}

- (BOOL)sgr_adaptive {
    return _fullCover && !self.stillAspect && adaptiveCoverOn();
}

- (CGFloat)stillAspect {
    if (!_tallStill || !_fullCover || !CGRectIsEmpty(_besideFrame)) return 0;
    return _editorial.size.height / _editorial.size.width;
}

- (void)setFieldColor:(UIColor *)color {
    if (!color || [_fieldColor isEqual:color]) return;
    _fieldColor = [color copy];
    if (_disc) _disc.albumColour = SGRAlbumField(self).paletteColor ?: color;
    self.scrimColor = color;
    if (self.sgr_adaptive) {
        [self sgr_fitDissolve];
        _veil.color = color;
        [self sgr_render];
        return;
    }
    _veil.color = color;
}

- (void)setSquare:(CGRect)square {
    if (CGRectEqualToRect(_square, square)) return;
    _square = square;
    [self setNeedsLayout];
}

- (void)setChrome:(CGRect)chrome {
    if (CGRectEqualToRect(_chrome, chrome)) return;
    _chrome = chrome;
    [self setNeedsLayout];
}

// The square as drawn, and everything that follows it (its shadow, the veil on its picture): Spotify's square, or, where
// the pinned chrome covers it, the square under the chrome on the same vertical axis, its bottom edge where Spotify's
// is and its top kChromeGapPoints under the chrome's bottom.
- (CGRect)sgr_card {
    if (_pageStyle) return _square;
    if (CGRectIsEmpty(CGRectIntersection(_square, _chrome))) return _square;
    CGFloat top = CGRectGetMaxY(_chrome) + kChromeGapPoints, side = CGRectGetMaxY(_square) - top;
    return CGRectMake(CGRectGetMidX(_square) - side / 2, top, side, side);
}

- (void)configureDisc:(BOOL)on style:(SGRPageStyle)style {
    BOOL video = on && SGHidden(SGRKeyAlbumDiscVideo);
    SGRDiscPrint print = on ? SGRAlbumDiscStyle() : SGRDiscArtwork;
    if (_discOn == on && _pageStyle == style && _discVideo == video && _disc.print == print) return;
    _pageStyle = style;
    _discVideo = video;
    _discOn = on;
    if (on && !_disc) {
        _disc = [SGRDiscView new];
        _disc.covered = YES;
        _disc.artwork = _shownPicture;
        _disc.albumColour = SGRAlbumField(self).paletteColor ?: _fieldColor;
        _disc.isAccessibilityElement = YES;
        __weak SGRAlbumHero *weakSelf = self;
        _disc.open = ^{ [weakSelf sgr_openDisc]; };
        [self.content insertSubview:_disc atIndex:0];
        [self.content.layer insertSublayer:_shadow above:_disc.layer];
        _shadow.shadowColor = UIColor.blackColor.CGColor;
        _shadow.shadowOpacity = 0.45;
        _shadow.shadowRadius = 10;
        _shadow.shadowOffset = CGSizeMake(0, 4);
    } else if (!on && _disc) {
        [_disc removeFromSuperview];
        _disc = nil;
        [self.layer insertSublayer:_shadow atIndex:0];
        _shadow.shadowOpacity = 0;
    }
    if (style) {
        _shadow.shadowOpacity = 0.35;
        _shadow.shadowRadius = 10;
        _shadow.shadowOffset = CGSizeMake(0, 6);
    } else if (!on) _shadow.shadowOpacity = 0;
    _disc.print = print;
    [self sgr_setPicture:_overlayImage ?: _picture.image];
    [self sgr_placeClip];
    [self sgr_watchViewport];
    [self setNeedsLayout];
}

- (BOOL)sgr_printsVideo {
    return _discVideo && (self.sideways || CGRectIsEmpty(_besideFrame));
}

- (void)sgr_placeClip {
    if (!_clip) return;
    BOOL print = [self sgr_printsVideo];
    SGRDiscView *disc = _viewer.visible ? _viewer.disc : _disc;
    CALayer *host = print ? disc.printLayer : _pageStyle ? (_extension ?: _picture).layer : _artwork.layer;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (_motion.superlayer != host) [host addSublayer:_motion];
    _motion.hidden = print && !_mayPrint;
    _clip.alignTop = !print;
    [_clip setFrame:host.bounds];
    if (_choiceTicket) SGRDesignMotion(_motion, _motionURI);
    [CATransaction commit];
}

static NSString *discMotionHold(void) {
    if (NSProcessInfo.processInfo.lowPowerModeEnabled) return @"low power";
    if (SGRMotionHeldForPowerOrHeat()) return @"thermal";
    if (UIAccessibilityIsReduceMotionEnabled()) return @"Reduce Motion";
    return @"reduced motion mode";
}

- (void)sgr_discSlideState:(NSString *)state {
    if ([_discSlideState isEqual:state]) return;
    _discSlideState = state;
    SGLog(@"redesign album: disc slide %@", state);
}

- (void)sgr_slideDiscIfVisible:(BOOL)visible {
    static char slid;
    UIView *page = SGRAlbumPageOf(self);
    BOOL requested = SGEnabled(SGRKeyAlbumDiscEntrance);
    BOOL enabled = requested && !SGRReduceMotion();
    if (!visible || !enabled) [_disc.layer removeAnimationForKey:@"slide"];
    if (!_disc.window || !page) return;
    NSString *album = headerURI(self.superview, page);
    if (!album || [album isEqual:objc_getAssociatedObject(page, &slid)]) return;
    if (_disc.hidden) {
        if (!_disc.artwork) [self sgr_discSlideState:@"waiting: artwork"];
        else if (!CGRectIsEmpty(_besideFrame)) [self sgr_discSlideState:@"skipped: tablet layout"];
        else if (self.displaysMotion) [self sgr_discSlideState:@"skipped: full-width clip"];
        else if (_disc.print == SGRDiscNone) [self sgr_discSlideState:@"skipped: no print"];
        return;
    }
    if (CGRectIsEmpty(_disc.bounds)) return;
    if (!visible && enabled && !_resigning && !_background) return;
    SGRArtworkField *field = SGRAlbumField(self);
    if (visible && enabled && field && !field.sgr_readyForPageZoom) {
        if (!field.willRevealPage) {
            __weak SGRAlbumHero *weakSelf = self;
            field.willRevealPage = ^{ [weakSelf sgr_updateMotion]; };
        }
        return;
    }
    objc_setAssociatedObject(page, &slid, album, OBJC_ASSOCIATION_COPY_NONATOMIC);
    if (!visible || !enabled) {
        NSString *reason = !requested ? @"disabled" : !enabled ? discMotionHold() : @"inactive";
        [self sgr_discSlideState:[@"skipped: " stringByAppendingString:reason]];
        return;
    }
    [_disc slideOutFrom:CGRectGetMidX(_sleeve)];
    [self sgr_discSlideState:@"running"];
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (!self.window) [self sgr_stopWatchingViewport];
    else [self sgr_watchViewport];
    if (_disc) [self setNeedsLayout];
    [self sgr_updateMotion];
}

- (void)layoutSubviews {
    BOOL beside = !CGRectIsEmpty(_besideFrame);
    BOOL bleeds = !beside && (_fullCover || self.displaysMotion);
    self.stretchesContent = bleeds;
    self.dissolves = bleeds;
    [self sgr_fitDissolve];
    [super layoutSubviews];
    CGRect bounds = self.restBounds, card = [self sgr_card];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [_veil artWillLayOut];
    _artwork.frame = [self sgr_mediaFrame];
    _tallStill.hidden = !self.stillAspect;
    if (self.stillAspect) {
        CGFloat width = _artwork.bounds.size.width;
        _tallStill.frame = CGRectMake(0, 0, width, width * self.stillAspect);
    }
    CAReplicatorLayer *surface = (CAReplicatorLayer *)_artwork.layer;
    surface.instanceCount = _artwork.frame.origin.y > 0 ? 2 : 1;
    surface.instanceTransform = CATransform3DScale(CATransform3DMakeTranslation(0, -surface.bounds.size.height, 0), 1, -1, 1);
    BOOL sidewaysDisc = self.sideways && _disc;
    if (_disc) {
        BOOL none = _disc.print == SGRDiscNone && !([self sgr_printsVideo] && _mayPrint && _motion.opacity == 1);
        _disc.covered = (beside && !sidewaysDisc) || none || (self.displaysMotion && ![_motion animationForKey:@"fade"]);
        if (!beside || sidewaysDisc) {
            if (sidewaysDisc) card = none ? bounds : CGRectInset(bounds, kDiscMargin, kDiscMargin);
            else {
                CGFloat over = self.window.safeAreaInsets.top + kDiscTop - card.origin.y;
                if (over > 0 && over < card.size.height / 2)
                    card = CGRectMake(card.origin.x + over / 2, card.origin.y + over, card.size.width - over, card.size.height - over);
            }
            BOOL rtl = SGRAlbumPageOf(self).effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
            CGRect sleeve = SGRDiscPair(_disc, card, bounds.size.width, sidewaysDisc ? 0 : kDiscMargin, rtl);
            if (!none) card = sleeve;
            [_disc layoutIfNeeded];
            CGRect exposed = _disc.frame;
            exposed.size.width = rtl ? CGRectGetMinX(card) - CGRectGetMinX(exposed) : CGRectGetMaxX(exposed) - CGRectGetMaxX(card);
            if (!rtl) exposed.origin.x = CGRectGetMaxX(card);
            _disc.exposedFrame = exposed;
        }
    }
    _sleeve = card;
    BOOL roundCover = _pageStyle == SGRPageRound;
    CGFloat radius = roundCover ? card.size.width / 2 : _disc ? kSleeveRadius : SGRRadiusHeaderCover;
    if ((beside && !sidewaysDisc) || _fullCover) {
        SGRModeRemoveReflection(_extension ?: _picture);
        (_extension ?: _picture).layer.cornerRadius = 0;
        if (beside) {
            self.content.transform = CGAffineTransformIdentity;
            self.content.frame = bounds;
        } else {
            _shadow.hidden = YES;
        }
        if (_extension) _extension.frame = _artwork.bounds;
        _picture.frame = (CGRect){CGPointZero, [self sgr_fullPicture].size};
    } else {
        // Stays square under an animated cover too: the clip covers the whole hero, so nothing moves under its fade.
        UIView *holder = _extension ?: _picture;
        holder.frame = card;
        holder.layer.cornerRadius = radius;
        holder.layer.cornerCurve = roundCover ? kCACornerCurveCircular : kCACornerCurveContinuous;
        holder.clipsToBounds = YES;
        if (SGCurrentVisualMode() && !_disc) {
            SGRModeFinishCover(holder);
            radius = holder.layer.cornerRadius;
        }
        if (_extension) _picture.frame = _extension.bounds;
        _shadow.hidden = bleeds;
    }
    self.scrim.hidden = !bleeds;
    // A path, so the shadow is drawn from it rather than from an offscreen pass over the layer every frame.
    if (!CGSizeEqualToSize(_shadow.bounds.size, card.size) || _shadow.cornerRadius != radius) {
        _shadow.cornerRadius = radius;
        _shadow.shadowPath = [UIBezierPath bezierPathWithRoundedRect:(CGRect){CGPointZero, card.size} cornerRadius:radius].CGPath;
    }
    _shadow.frame = _disc ? card : CGRectOffset(card, 0, self.stretch);
    [self sgr_placeClip];
    [self sgr_updateMotion];
    if (self.sgr_adaptive) [self sgr_placeRender];
    if (beside) {
        _shadow.hidden = YES;
        _render.hidden = YES;
    } else {
        _render.hidden = NO;
    }
    [self sgr_fitVeil];
    [_veil artDidLayOut];
    [CATransaction commit];
    // A new size draws the picture again; the same one is a no-op.
    if (self.sgr_adaptive) [self sgr_render];
}

#pragma mark - the picture-aware cover

// The reading the page goes by: the animated cover's first frame's while the clip shows, else the cover's.
- (SGRCoverReading *)sgr_reading {
    return _motion.opacity == 1 && _stillReading ? _stillReading : _coverReading;
}

// Preserve dark sleeve matches; OKLab lightness alone doesn't guarantee contrast for translucent ink.
static UIColor *coverFieldColor(UIColor *color) {
    if (!color) return nil;
    CGFloat r, g, b;
    [color getRed:&r green:&g blue:&b alpha:NULL];
    NSInteger rgb = (lround(r * 255) << 16) | (lround(g * 255) << 8) | lround(b * 255);
    NSInteger ink = SGMixRGB(rgb, 0xFFFFFF, CGColorGetAlpha(SGRStockSecondary().CGColor));
    CGFloat surface = SGLuminanceRGB(rgb) + .05;
    CGFloat secondary = (SGLuminanceRGB(ink) + .05) / surface;
    if (1.05 / surface >= 8 && secondary >= (SGRIncreaseContrast() ? 7 : 4.5)) return color;
    return SGRFieldColorFor(color);
}

// The reading's color to the page's field (nil gives it back the cover's main color), which hands it back to the hero
// through -setFieldColor:, and the picture drawn for it.
- (void)sgr_showReading {
    SGRAlbumSetCoverColor(self, (self.displaysMotion ? _detailBackground : nil) ?: coverFieldColor([self sgr_reading].pageColor));
    [self sgr_render];
    [self sgr_fitDissolve];
}

- (void)sgr_readCover:(UIImage *)image {
    _coverReading = nil;
    [self sgr_showReading];
    __weak SGRAlbumHero *weakSelf = self;
    SGRCoverRead(image, ^(SGRCoverReading *reading) {
        SGRAlbumHero *hero = weakSelf;
        // Read off a cover the hero no longer shows: another album's, or a copy of this one replaced since.
        if (!hero.sgr_adaptive || hero->_shownPicture != image) return;
        hero->_coverReading = reading;
        [hero sgr_showReading];
    });
}

- (void)sgr_clearStill {
    if (_waitingForReveal && _stillFile && !_motionAspect) SGRAlbumField(self).awaitingArtwork = NO;
    _stillFile = nil;
    _stillReading = nil;
    _poster = nil;
}

// A clip may already be visible when the page switches from Card to Full Screen.
- (void)sgr_readStill {
    if (_stillFile || !_clip) return;
    BOOL opening = _motion.opacity != 1;
    if (opening ? !SGRAlbumField(self).awaitingArtwork : !_fullCover) return;
    if (!opening && _detailBackground && !self.sgr_adaptive) {
        SGRAlbumSetCoverColor(self, _detailBackground);
        return;
    }
    NSURL *file = _clip.file;
    _stillFile = file;
    NSUInteger generation = _motionGeneration;
    __weak SGRAlbumHero *weakSelf = self;
    void (^receive)(UIImage *) = ^(UIImage *poster) {
        SGRAlbumHero *hero = weakSelf;
        if (!hero || hero->_motionGeneration != generation || hero->_stillFile != file) return;
        if (opening) {
            SGRArtworkField *field = SGRAlbumField(hero);
            if (!poster || !field.awaitingArtwork || [hero sgr_deferExpansion]) {
                hero->_stillFile = nil;
                field.awaitingArtwork = NO;
                return;
            }
            [hero->_clip showOpeningFrame:poster];
        }
        if (!hero->_fullCover) {
            hero->_stillFile = nil;
            return;
        }
        if (!hero.sgr_adaptive) {
            if (hero->_detailBackground) return;
            hero->_poster = poster;
            if (hero.displaysMotion && poster) SGRAlbumSetArtwork(hero, poster, hero->_fullCover);
            return;
        }
        SGRCoverRead(poster, ^(SGRCoverReading *reading) {
            SGRAlbumHero *again = weakSelf;
            // Album ownership also changes on A -> B -> A, even if the clip URL is the same object again.
            if (!again || again->_motionGeneration != generation || again->_stillFile != file) return;
            again->_stillReading = reading;
            [again sgr_showReading];
        });
    };
    if (opening) SGMotionOpeningPoster(file, receive);
    else SGMotionPoster(file, receive);
}

// By bounds and position, which a transform the veil gives it leaves alone.
- (void)sgr_placeRender {
    CGRect bounds = self.restBounds;
    CGFloat height = MAX(0, bounds.size.height - _renderTop);
    _render.bounds = CGRectMake(0, 0, bounds.size.width, height);
    _render.position = CGPointMake(CGRectGetMidX(bounds), _renderTop + height / 2 - _artwork.frame.origin.y);
}

// With a drawn picture shown, the dissolve is a scrim over the title's area where the picture is too light there,
// and nothing where it is not; under an animated cover, or before a picture is drawn, it is the dissolve as it always
// was, under a clip beginning where its first frame stops being sharp.
- (BOOL)displaysMotion {
    return !_pageStyle && !_discVideo && _motionAspect > 0 && CGRectIsEmpty(_besideFrame) && _motion.opacity == 1;
}

- (void)sgr_fitDissolve {
    if (!CGRectIsEmpty(_besideFrame)) {
        _dissolve.hidden = YES;
        return;
    }
    CGRect bounds = self.restBounds;
    CGFloat height = bounds.size.height;
    UIColor *color = _fieldColor;
    if (!self.sgr_adaptive) {
        self.dissolveHeight = self.stillAspect ? SGRHeaderInfoTitleRise + kTallLead : round(height * SGRStretchHeroDissolve);
        _dissolve.hidden = YES;
        return;
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (_render && _motion.opacity != 1) {
        self.dissolveHeight = _hasFullBleedLayout ? MAX(_renderDissolveHeight, round(height * SGRStretchHeroDissolve)) : _renderDissolveHeight;
        SGRHeroTitleScrim(_dissolve, bounds, SGRHeaderInfoTitleRise, SGRHeroScrimLead, color, _scrimAlpha);
    } else {
        CGFloat start = round(height * (1 - SGRStretchHeroDissolve));
        if (_motion.opacity == 1 && _stillReading && height > 0) {
            CGFloat sharp = SGRCoverSharpnessFor(_stillReading, (height - kSharpRise) / height).sharpEnd;
            start = round(height * MIN(MAX(sharp, kStillFadeMin), kStillFadeMax));
        }
        self.dissolveHeight = height - start;
        _dissolve.hidden = YES;
    }
    [CATransaction commit];
}

- (void)sgr_dropRender {
    _renderKey = nil;
    _renderGeneration++;
    if (!_render) return;
    [_render removeFromSuperlayer];
    _render = nil;
    [self sgr_fitVeil];
    [self sgr_fitDissolve];
}

// Draws the picture off the main thread for the cover's reading, the hero's size and the page's color, unless that is
// what is shown or being drawn; nothing under an animated cover, which keeps what is there. A color the field has not
// shown yet is waited for once, kColorWait at most.
- (void)sgr_render {
    if (!self.sgr_adaptive) return;
    SGRCoverReading *reading = _coverReading;
    UIImage *image = _shownPicture;
    CGRect bounds = self.restBounds;
    if (!reading || !image || bounds.size.height < kMinHero || bounds.size.width < kMinCover) {
        [self sgr_dropRender];
        return;
    }
    if (_motion.opacity == 1) return;
    // The page's color as the field paints it (SGRArtworkField's fieldColor), which a low grey is not as read.
    UIColor *color = _fieldColor;
    if (!_colorWaitOver && ![color isEqual:SGRFieldShownColor(coverFieldColor(reading.pageColor))]) {
        if (_colorWaitBegun) return;
        _colorWaitBegun = YES;
        __weak SGRAlbumHero *weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kColorWait * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            SGRAlbumHero *hero = weakSelf;
            if (!hero) return;
            hero->_colorWaitOver = YES;
            [hero sgr_render];
        });
        return;
    }
    _colorWaitOver = YES;

    SGRCoverDrawing d = {.size = bounds.size, .place = [self sgr_fullPicture]};
    CGFloat screen = self.traitCollection.displayScale > 0 ? self.traitCollection.displayScale : UIScreen.mainScreen.scale;
    d.scale = MIN(screen, kRenderMaxScale);
    CGFloat placed = MAX(1, d.place.size.height);
    SGRCoverSharpness sharpness = SGRCoverSharpnessFor(reading, (bounds.size.height - kSharpRise - d.place.origin.y) / placed);
    d.sharpEnd = MIN(bounds.size.height, d.place.origin.y + sharpness.sharpEnd * placed);
    d.blurRadius = sharpness.blurRadius;
    d.mixStart = sharpness.mixLength > 0 ? MAX(d.sharpEnd, bounds.size.height - sharpness.mixLength) : d.sharpEnd;
    CGFloat r = 0, g = 0, b = 0, a = 1;
    [color getRed:&r green:&g blue:&b alpha:&a];
    d.page = SGRLabFromRGB(r, g, b);
    d.titleL = SGRIncreaseContrast() ? kTitleLContrast : kTitleL;
    NSString *key = [NSString stringWithFormat:@"%p %.0fx%.0f@%.0f %@ %@ %.2f %.4f %.4f %.4f %.2f %.2f %.2f %.2f", image,
                     image.size.width, image.size.height, image.scale, NSStringFromCGSize(d.size), NSStringFromCGRect(d.place),
                     d.scale, r, g, b, d.sharpEnd, d.blurRadius, d.mixStart, d.titleL];
    if ([key isEqualToString:_renderKey]) return;
    _renderKey = key;
    NSUInteger generation = ++_renderGeneration;
    SGRCoverRender *cached = [renderCache() objectForKey:key];
    if (cached && cached.source == image) {
        [self sgr_installRender:cached];
        return;
    }
    __weak SGRAlbumHero *weakSelf = self;
    CFTimeInterval started = CACurrentMediaTime();
    dispatch_async(renderQueue(), ^{
        CFTimeInterval renderingStarted = CACurrentMediaTime();
        SGRCoverRender *render;
        @autoreleasepool {
            render = renderCover(image, d);
        }
        CFTimeInterval took = CACurrentMediaTime() - renderingStarted;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!render) return;
            CGImageRef drawn = render.image.CGImage;
            [renderCache() setObject:render forKey:key cost:CGImageGetBytesPerRow(drawn) * CGImageGetHeight(drawn)];
            static NSUInteger logged;
            if (logged++ < kLoggedRenders)
                SGLog(@"redesign album: picture-aware cover %zux%zu px in %.0f ms (queue %.0f ms), sharp to %.0f of %.0fpt, blur %.0f, scrim %.2f",
                      CGImageGetWidth(drawn), CGImageGetHeight(drawn), took * 1000, (renderingStarted - started) * 1000,
                      d.sharpEnd, d.size.height, d.blurRadius, render.scrimAlpha);
            SGRAlbumHero *hero = weakSelf;
            // Drawn for what the hero no longer shows.
            if (!hero || generation != hero->_renderGeneration || hero->_shownPicture != image) return;
            [hero sgr_installRender:render];
        });
    });
}

- (void)sgr_installRender:(SGRCoverRender *)render {
    if (!_render) {
        _render = [CALayer layer];
        _render.name = @"SGRAlbumHero.render";
        _render.zPosition = kRenderZ;
        _render.contentsGravity = kCAGravityResize;
        [_artwork.layer addSublayer:_render];
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (self.window) {
        CATransition *fade = [CATransition animation];
        fade.type = kCATransitionFade;
        fade.duration = SGRCrossfade;
        [_render addAnimation:fade forKey:@"contents"];
        [_dissolve addAnimation:fade forKey:@"contents"];
    }
    _renderTop = render.top;
    _renderDissolveHeight = render.dissolveHeight;
    [self sgr_placeRender];
    _render.contents = (__bridge id)render.image.CGImage;
    _render.contentsScale = render.image.scale;
    _scrimAlpha = render.scrimAlpha;
    [self sgr_fitVeil];
    [self sgr_fitDissolve];
    [CATransaction commit];
}

NSString *SGRAlbumCoverURI(UIView *hero) {
    for (UIResponder *r = SGRAlbumPageOf(hero).nextResponder; r; r = r.nextResponder) {
        if (![r isKindOfClass:UIViewController.class]) continue;
        NSString *uri = [NSClassFromString(@"SGAlbumQueuePage") albumURI:r];
        if (uri) return uri;
    }
    return nil;
}

- (void)sgr_coverChanged:(NSNotification *)note {
    if (note.object && ![note.object isEqual:SGRAlbumCoverURI(self)]) return;
    if ([note.name isEqual:SGArtworkStudioChanged]) {
        [self sgr_setPicture:_overlayImage ?: _picture.image];
        [self setNeedsLayout];
        return;
    }
    if ([note.userInfo[SGAlbumCoverChangeKindKey] isEqual:SGAlbumCoverChangeKeys]) return;
    [self takeCover:_cover late:NO];
    if (!SGAlbumCoverMotionChanged(note)) return;
    SGRAlbumResetMotionEvidence(_motionPage);
    _motionInvalidated = YES;
    [self playMotionForArtist:_artistName album:_albumName];
}

- (void)playMotionForArtist:(NSString *)artist album:(NSString *)album {
    NSString *key = artist.length && album.length ? [NSString stringWithFormat:@"%@\n%@", artist, album] : nil;
    UIView *page = SGRAlbumPageOf(self);
    NSString *albumURI = SGRAlbumCoverURI(self);
    NSString *release = SGRFindByIdentifier(_sourceHeader ?: self.superview, @"Components.UI.ContextMenuButton-*", &kMoreKey).accessibilityIdentifier;
    SGRAlbumMotionHeader(page, self, key, release);
    BOOL changedRelease = release.length && _motionRelease.length && ![_motionRelease isEqual:release];
    BOOL enabled = SGEnabled(SGRKeyAlbumMotion);
    if (_motionEnabled == enabled && !_motionInvalidated && _motionPage == page && !changedRelease && (_motionAlbum == key || [key isEqualToString:_motionAlbum])) {
        BOOL sameURI = _motionURI == albumURI || [_motionURI isEqual:albumURI];
        if (!albumURI) return;
        NSError *error = nil;
        if (sameURI || (!_motionURI && _clip && !_choiceTicket && !SGAlbumCoverChoice(albumURI, &error) && !error)) {
            _motionURI = [albumURI copy];
            if (release) _motionRelease = [release copy];
            return;
        }
    }
    SGRAlbumWaitForMotionRow(_motionPage, NO, nil);
    BOOL editing = _motionInvalidated;
    _motionInvalidated = NO;
    _motionPage = page;
    [_choiceTicket cancel];
    _choiceTicket = nil;
    _motionURI = [albumURI copy]; _artistName = [artist copy]; _albumName = [album copy];
    _motionRelease = [release copy];
    NSUInteger generation = ++_motionGeneration;
    _motionAlbum = [key copy];
    // Stop owning A immediately, not only when B supplies a replacement clip.
    [self sgr_dropMotion];
    _motionEnabled = enabled;
    if (!enabled) { SGRAlbumField(self).awaitingArtwork = NO; return; }
    // The player's size: at the screen's full width a square cover ran to the 1920 stream, tens of MB.
    CGFloat pixels = SGMotionPixels();
    __weak SGRAlbumHero *weakSelf = self;
    __weak UIView *weakPage = page;
    _choiceTicket = SGAlbumCoverResolve(albumURI, pixels, ^(NSURL *file) {
        SGRAlbumHero *hero = weakSelf;
        if (!file || !hero || hero->_motionGeneration != generation || SGRAlbumPageOf(hero) != weakPage) return;
        // An explicit edit may resize the open page. A saved choice follows the same reveal as automatic artwork.
        if (editing) hero->_motionLayout = SGRAlbumMotionReserve;
        else if (CGRectIsEmpty(hero->_besideFrame)) SGRAlbumField(hero).awaitingArtwork = YES;
        [hero showMotion:file];
    });
    BOOL lookup = !_choiceTicket && key && SGMotionAppleMusicOn();
    NSArray<NSURL *> *opening = lookup && albumURI && CGRectIsEmpty(_besideFrame)
        ? SGMotionPageArtwork(albumURI, artist, album, _fullCover && !_overlayImage, pixels) : nil;
    SGRAlbumField(self).awaitingArtwork = opening != nil;
    if (!lookup) return;
    // Catalog answers outlive trimmed clips. Never keep the veil through a download.
    for (NSURL *address in opening) SGMotionPeekFile(address, ^(NSURL *local) {
        SGRAlbumHero *hero = weakSelf;
        if (!local && hero && hero->_motionGeneration == generation && SGRAlbumPageOf(hero) == weakPage)
            SGRAlbumField(hero).awaitingArtwork = NO;
    });
    void (^still)(SGMotionIdentifierOutcome) = ^(SGMotionIdentifierOutcome outcome) {
        SGRAlbumHero *hero = weakSelf;
        if (!hero || hero->_overlayImage || !albumURI || !SGMotionAppleMusicOn()) {
            SGRAlbumField(hero).awaitingArtwork = NO;
            return;
        }
        if (!hero->_fullCover || !CGRectIsEmpty(hero->_besideFrame)) SGRAlbumField(hero).awaitingArtwork = NO;
        SGMotionPageStill(artist, album, albumURI, outcome, pixels, ^(UIImage *image, UIColor *background) {
            SGRAlbumHero *target = weakSelf;
            if (!target || target->_motionGeneration != generation || SGRAlbumPageOf(target) != weakPage || target->_clip) return;
            if (!image || target->_overlayImage) { SGRAlbumField(target).awaitingArtwork = NO; return; }
            [target sgr_installStill:image background:background];
        });
    };
    // Tall, as the Music app's album page: the hero runs past the title, taller than wide, and a square clip
    // filled into it lost its sides. An album with only a square clip gets that one.
    void (^byTitle)(SGMotionIdentifierOutcome) = ^(SGMotionIdentifierOutcome outcome) {
        SGMotionPageAlbumCover(artist, album, albumURI, outcome != SGMotionIdentifierMetadataUnavailable, pixels, ^(NSURL *file, BOOL identified) {
            SGRAlbumHero *hero = weakSelf;
            UIView *owner = weakPage;
            if (!hero || hero->_motionGeneration != generation || SGRAlbumPageOf(hero) != owner) return;
            if (file) { [hero showMotion:file]; return; }
            if (identified) { still(outcome); return; }
            SGRAlbumField(hero).awaitingArtwork = NO;
            if (!SGMotionAppleMusicOn()) return;
            // Only one row clip may take ownership of this hero.
            __block BOOL shown = NO;
            void (^show)(NSURL *) = ^(NSURL *clip) {
                SGRAlbumHero *target = weakSelf;
                if (shown || !clip || !target || target->_motionGeneration != generation || SGRAlbumPageOf(target) != weakPage) return;
                shown = YES;
                [target showMotion:clip];
            };
            if (!SGRAlbumMotionRowsAllowed(owner)) return;
            BOOL (^stillCurrent)(void) = ^BOOL {
                SGRAlbumHero *current = weakSelf;
                return current && current->_motionGeneration == generation && SGRAlbumPageOf(current) == weakPage &&
                       SGRAlbumMotionRowsAllowed(weakPage);
            };
            BOOL (^startRows)(NSString *, NSString *) = ^BOOL(NSString *credit, NSString *song) {
                if (!stillCurrent()) return YES;
                SGMotionAlbumRowMatcher(artist, album, albumURI, pixels, ^(SGMotionRowMatch match) {
                    if (!stillCurrent()) return;
                    // Read rows again from the settled list, not strings captured before the search.
                    SGRAlbumWaitForMotionRow(weakPage, YES, match);
                }, ^(NSURL *clip) {
                    if (clip && stillCurrent()) show(clip);
                });
                return YES;
            };
            if (albumURI) startRows(nil, nil);
            else SGRAlbumWaitForMotionRow(owner, NO, startRows);
        });
    };
    // The album's identifiers first: they name the very release, where its title can name another of the same name
    // (the 2016 "Moana (Original Motion Picture Soundtrack)" took the 2026 film's clip). A clip they find is the
    // answer; a still edition they name may not be the one of Apple's that moves (a reissue's barcode), so the title
    // is asked then too, among Apple's releases of the album's year only (SGMotionPageStillEditionCover). Only an album
    // they cannot name goes to the title of every year and the rows.
    if (!albumURI) { byTitle(SGMotionIdentifierMiss); return; }
    SGMotionPageIdentifierCover(albumURI, artist, album, pixels, ^(NSURL *file, SGMotionIdentifierOutcome outcome) {
        SGRAlbumHero *hero = weakSelf;
        if (!hero || hero->_motionGeneration != generation || SGRAlbumPageOf(hero) != weakPage) return;
        if (file) { [hero showMotion:file]; return; }
        if (SGMotionIdentifierPermitsTitleFallback(outcome)) { byTitle(outcome); return; }
        if (outcome != SGMotionIdentifierStill) { SGRAlbumField(hero).awaitingArtwork = NO; return; }
        SGMotionPageStillEditionCover(albumURI, artist, album, pixels, ^(NSURL *clip) {
            SGRAlbumHero *target = weakSelf;
            if (!target || target->_motionGeneration != generation || SGRAlbumPageOf(target) != weakPage) return;
            if (clip) [target showMotion:clip];
            else still(outcome);
        });
    });
}

// Muted and looping, over the picture and under the two gradients. The picture stays under it until the
// first frame is decoded, and only then does the clip fade in: a fade started at once was spent on a layer
// with nothing in it, and the clip cut in after it.
- (void)showMotion:(NSURL *)file {
    NSURL *address = SGMotionHandoffAddress(file);
    if (!address || !_artistName.length || !_albumName.length || _choiceTicket) {
        [self sgr_installMotion:file background:nil];
        return;
    }
    NSUInteger generation = _motionGeneration;
    __weak SGRAlbumHero *weakSelf = self;
    SGMotionPageDetail(_artistName, _albumName, address, SGMotionPixels(), ^(NSURL *detail, UIColor *background) {
        SGRAlbumHero *hero = weakSelf;
        if (!hero || generation != hero->_motionGeneration || SGRAlbumPageOf(hero) != hero->_motionPage) return;
        [hero sgr_installMotion:detail ?: file background:background];
    });
}

- (void)sgr_useBackground:(UIColor *)background {
    CGFloat r, g, b, a;
    [background getRed:&r green:&g blue:&b alpha:&a];
    SGRLabToRGB(SGRCoverPageLab(SGRLabFromRGB(r, g, b), SGRIncreaseContrast()), &r, &g, &b);
    _detailBackground = coverFieldColor([UIColor colorWithRed:r green:g blue:b alpha:1]);
    SGRPreserveArtworkColor(_detailBackground);
}

- (void)sgr_installStill:(UIImage *)image background:(UIColor *)background {
    _editorial = image;
    [self sgr_useBackground:background];
    if ([self sgr_deferExpansion]) [self sgr_watchViewport];
    else [self sgr_showEditorial];
}

- (void)sgr_syncStillColor {
    if (self.stillAspect) [self sgr_dropRender];
    SGRAlbumSetCoverColor(self, self.stillAspect ? _detailBackground : nil);
}

- (void)sgr_showEditorial {
    _tallStill = [CALayer layer];
    _tallStill.contents = (__bridge id)_editorial.CGImage;
    _tallStill.zPosition = 0.5;
    [_artwork.layer addSublayer:_tallStill];
    if (self.stillAspect) [self sgr_syncStillColor];
    if (!self.stillAspect || !arrangedHeaderItem(self.superview)) SGRAlbumField(self).awaitingArtwork = NO;
    [self sgr_fitVeil];
    [self setNeedsLayout];
    [self.superview setNeedsLayout];
    [SGRAlbumPageOf(self) setNeedsLayout];
}

- (void)sgr_installMotion:(NSURL *)file background:(UIColor *)background {
    [self sgr_dropMotion];
    if (background) [self sgr_useBackground:background];
    __weak SGRAlbumHero *weakSelf = self;
    _clip = [[SGRHeaderClip alloc] initWithFile:file appearance:^(BOOL shown, BOOL entrance) {
        [weakSelf sgr_motionShown:shown entrance:entrance];
    }];
    _motion = _clip.layer;
    _motion.zPosition = 0.5;
    [self sgr_placeClip];
    [self sgr_fitVeil];
    // AVQueuePlayer setup can block the layout that releases the veil. The clip
    // waits for the reveal itself, not a poster lookup that a layout change may cancel.
    SGRArtworkField *field = SGRAlbumField(self);
    if (field.awaitingArtwork) {
        _waitingForReveal = YES;
        __weak SGRHeaderClip *openingClip = _clip;
        field.didRevealPage = ^{
            SGRAlbumHero *hero = weakSelf;
            if (!hero || !hero->_clip || hero->_clip != openingClip) return;
            hero->_waitingForReveal = NO;
            [hero sgr_updateMotion];
        };
    }
    [self sgr_readStill];
    [self sgr_watchViewport];
    SGLog(@"redesign album: animated cover %@", file.lastPathComponent);
}

- (void)sgr_watchViewport {
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center removeObserver:self name:SGRFieldPaletteDidChangeNotification object:nil];
    if (!self.window || _resigning || (!_disc && !_clip && !(_editorial && !_tallStill))) {
        [self sgr_stopWatchingViewport];
        [self sgr_updateMotion];
        return;
    }
    if (_disc) {
        _disc.albumColour = SGRAlbumField(self).paletteColor ?: _fieldColor;
        [center addObserver:self selector:@selector(sgr_discPaletteChanged:)
            name:SGRFieldPaletteDidChangeNotification object:nil];
    }
    if (_motionScrolls) { [self sgr_updateMotion]; return; }
    __weak SGRAlbumHero *weakSelf = self;
    _motionScrolls = [NSHashTable weakObjectsHashTable];
    SGRObserveVisibility(self, ^{ [weakSelf sgr_motionHierarchyChanged]; });
    [self sgr_motionHierarchyChanged];
}

- (void)sgr_stopWatchingViewport {
    [NSNotificationCenter.defaultCenter removeObserver:self name:SGRFieldPaletteDidChangeNotification object:nil];
    if (_motionScrolls) {
        SGRObserveVisibility(self, nil);
        SGRBindViewportScrolls(nil, _motionScrolls, self, &kScrollContext);
        _motionScrolls = nil;
    }
}

- (void)sgr_dropMotion {
    if (!_disc) [self sgr_stopWatchingViewport];
    if (_clip) _discClipState = nil;
    _waitingForReveal = NO;
    SGRDesignMotion(_motion, nil);
    [_clip invalidate];
    _clip = nil;
    _motion = nil;
    if (_motionAspect) {
        _motionAspect = 0;
        _motionLayout = SGRAlbumMotionPending;
        [self.superview setNeedsLayout];
    }
    if (_poster && self.superview) SGRAlbumSetArtwork(self, _shownPicture, _fullCover);
    if (_detailBackground && !self.sgr_adaptive && self.superview) SGRAlbumSetCoverColor(self, nil);
    _detailBackground = nil;
    if (_editorial) {
        _editorial = nil;
        [_tallStill removeFromSuperlayer];
        _tallStill = nil;
        [self setNeedsLayout];
        [self.superview setNeedsLayout];
    }
    [self sgr_clearStill];
    [self sgr_fitVeil];
    // The page goes back to the cover's reading. Not from -dealloc, out of the page by then.
    if (self.sgr_adaptive && self.superview) {
        [self sgr_showReading];
    }
    // A square cover's gradients and shadow follow whether a clip covers it.
    if (!_fullCover) [self setNeedsLayout];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &kScrollContext) { [self sgr_updateMotion]; return; }
    [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    if ([keyPath isEqual:@"contentOffset"]) {
        concealBarWash(self.navigationBar);
        UIScrollView *list = object;
        [_disc turnForScroll:list.contentOffset.y + list.adjustedContentInset.top];
    }
}

// The field can reveal between decoder readiness and the stack's first sizing pass.
// Decide here, then keep the reservation through later passes of the same clip.
- (CGFloat)reserveMotionAspect {
    if (!_motionAspect || _discVideo || _pageStyle) return 0;
    if (_motionLayout == SGRAlbumMotionPending)
        _motionLayout = self.window && SGRAlbumField(self).sgr_readyForPageZoom
                      ? SGRAlbumMotionFit : SGRAlbumMotionReserve;
    return _motionLayout == SGRAlbumMotionReserve ? _motionAspect : 0;
}

- (BOOL)fitPendingMotion {
    if (!CGRectIsEmpty(_besideFrame) || _motionLayout != SGRAlbumMotionReserve) return NO;
    _motionLayout = SGRAlbumMotionFit;
    return YES;
}

// Once, when the clip has a frame to show: over 0.2 s on a curve most of the way there at once (the Kit's response,
// an entrance being quick), on screen; at once off it.
- (void)sgr_motionShown:(BOOL)shown entrance:(BOOL)entrance {
    CGFloat before = _motionAspect;
    SGRArtworkField *field = SGRAlbumField(self);
    if (shown) {
        // A clip already visible beside the title isn't a late arrival when the page stacks.
        if (!before && !CGRectIsEmpty(_besideFrame)) _motionLayout = SGRAlbumMotionReserve;
        CGSize size = _clip.videoSize;
        CGFloat ratio = (size.width > 0 && size.height > 0) ? size.height / size.width : 0;
        _motionAspect = ratio > 0 ? ratio : 1.0;
    }
    if (before != _motionAspect) [SGRAlbumPageOf(self) setNeedsLayout];
    if (before || _motionAspect) [self.superview setNeedsLayout];
    if (shown) [self sgr_readStill];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [self sgr_fitVeil];
    // A square cover's hero gains the full-bleed surface only once the clip is ready.
    BOOL contained = _pageStyle || [self sgr_printsVideo];
    NSArray<CALayer *> *fading = _fullCover || contained ? @[_motion] : @[_motion, self.scrim];
    if (shown && !contained) self.scrim.hidden = NO;
    [self setNeedsLayout];
    if (entrance && self.window && !field.awaitingArtwork && !SGRReduceMotion()) {
        CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath:@"opacity"];
        fade.fromValue = @0;
        fade.toValue = @1;
        fade.duration = 0.2;
        fade.timingFunction = [CAMediaTimingFunction functionWithControlPoints:0.23 :1 :0.32 :1];
        if (_disc) {
            __weak SGRAlbumHero *weakSelf = self;
            [CATransaction setCompletionBlock:^{ [weakSelf setNeedsLayout]; }];
        }
        for (CALayer *each in fading) [each addAnimation:fade forKey:@"fade"];
    }
    [CATransaction commit];
    // The clip's first frame now gives the page its color and the dissolve its start.
    if (self.sgr_adaptive) [self sgr_showReading];
    else if (_detailBackground && _fullCover) SGRAlbumSetCoverColor(self, shown ? _detailBackground : nil);
    else if (_poster) SGRAlbumSetArtwork(self, shown ? _poster : _shownPicture, _fullCover);
    if (shown && (contained || !arrangedHeaderItem(self.superview))) field.awaitingArtwork = NO;
}

// The power state is reported off the main thread.
- (void)sgr_updateMotionSoon {
    dispatch_async(dispatch_get_main_queue(), ^{ [self sgr_updateMotion]; });
}

- (void)sgr_appState:(NSNotification *)note {
    _resigning = ![note.name isEqual:UIApplicationDidBecomeActiveNotification];
    _background = [note.name isEqual:UIApplicationDidEnterBackgroundNotification];
    if (_disc || _pageStyle) [self sgr_watchViewport];
    else [self sgr_updateMotion];
}

- (BOOL)sgr_deferExpansion {
    if (_pageStyle || _discVideo || !CGRectIsEmpty(_besideFrame) || !arrangedHeaderItem(self.superview)) return NO;
    UIScrollView *scroll = SGRStretchHeroScrollAbove(self);
    return scroll.contentOffset.y + scroll.adjustedContentInset.top > 0;
}

- (void)sgr_discClipState:(NSString *)state {
    if ([_discClipState isEqual:state]) return;
    _discClipState = state;
    SGLog(@"redesign album: disc clip %@", state);
}

- (void)sgr_reportDiscClip:(BOOL)may front:(BOOL)front visible:(BOOL)visible {
    if (!front) { [self sgr_discClipState:@"held: inactive"]; return; }
    if (!visible) {
        [self sgr_discClipState:_disc.artwork ? @"held: offscreen or covered" : @"held: no artwork"];
        return;
    }
    if (!may) {
        [self sgr_discClipState:SGRReduceMotion() ? [@"held: " stringByAppendingString:discMotionHold()] : @"held: autoplay off"];
        return;
    }
    for (CALayer *layer in _motion.sublayers) {
        if (![layer isKindOfClass:AVPlayerLayer.class]) continue;
        AVPlayerLayer *video = (AVPlayerLayer *)layer;
        if (!video.readyForDisplay || !video.opacity) break;
        [self sgr_discClipState:video.player.rate > 0 ? @"playing: ready" : @"ready: paused or buffering"];
        return;
    }
    [self sgr_discClipState:@"allowed: waiting for first frame"];
}

// The clip moves under the conditions the player's does (Player/PlayerMotion.x), and only with Auto-Play
// Video Previews on; otherwise it holds its frame. Off screen it stops: an album page left on the
// navigation stack would otherwise keep decoding.
- (void)sgr_updateMotion {
    [_clipPage bindHeader:self];
    if (_editorial && !_tallStill && ![self sgr_deferExpansion]) {
        if (!_disc) [self sgr_stopWatchingViewport];
        [self sgr_showEditorial];
    }
    if (!_clip && !_disc && !_viewer) return;
    UIApplicationState state = UIApplication.sharedApplication.applicationState;
    BOOL background = _background || state == UIApplicationStateBackground || SGRSceneBackgrounded(self.window);
    BOOL front = !background && !_resigning && state == UIApplicationStateActive;
    BOOL viewing = _viewer.visible;
    BOOL visible = !background && !SGRCoverViewerCovers(self) &&
                   [_clipPage visibleInViewport:SGRViewInViewport(self, SGRSettledPlayerRect(self.window))];
    if (_disc || _pageStyle) visible = visible && self.window;
    BOOL print = [self sgr_printsVideo];
    if (_disc || viewing) {
        SGRDiscView *disc = viewing ? _viewer.disc : _disc;
        // None hides the disc until playback starts, so eligibility belongs to its slot, not the hidden view.
        CGRect slot = CGRectIntersection(SGRVisibleRectInWindow(disc.superview), [disc convertRect:disc.bounds toView:disc.window]);
        BOOL exposed = self.window && front && (viewing || visible) && disc.artwork && !CGRectIsEmpty(slot) &&
                       !CGRectContainsRect(SGRSettledPlayerRect(disc.window), slot);
        BOOL active = exposed && !SGRReduceMotion();
        BOOL tilt = active && SGEnabled(SGRKeyAlbumDiscShine);
        _disc.tilt = !viewing && tilt;
        _viewer.disc.tilt = viewing && tilt;
        [_viewer setMotionActive:viewing && active];
        if (_disc) [self sgr_slideDiscIfVisible:!viewing && exposed];
        if (viewing) visible = print && exposed;
        else if (print) visible = exposed;
    }
    if (!_clip || _waitingForReveal) {
        if (print) [self sgr_discClipState:_clip ? @"waiting: page reveal" :
            SGEnabled(SGRKeyAlbumMotion) ? @"waiting: no clip" : @"held: animated covers off"];
        return;
    }
    // The first decoded frame reserves the clip's height above the tracks. Don't move them under a scroll.
    if (visible && !_motionAspect && [self sgr_deferExpansion]) visible = NO;
    BOOL may = SGMotionHeaderMayPlay(visible, front, SGRReduceMotion(),
                                   SGRMotionHeldForPowerOrHeat(), UIAccessibilityIsVideoAutoplayEnabled());
    if (_mayPrint != (print && may)) {
        _mayPrint = print && may;
        _motion.hidden = print && !may;
        [self setNeedsLayout];
    }
    [_clip updateVisible:print || _pageStyle ? may : visible active:front mayPlay:may];
    if (print) [self sgr_reportDiscClip:may front:front visible:visible];
    else if (_disc) [self sgr_discClipState:CGRectIsEmpty(_besideFrame) ? @"full-width instead" : @"tablet cover instead"];
}

- (void)sgr_motionHierarchyChanged {
    SGRBindViewportScrolls(self, _motionScrolls, self, &kScrollContext);
    [self sgr_updateMotion];
}

- (void)takeShadowFrom:(UIView *)cover {
    if (_shadow.shadowOpacity > 0) return;
    __block CALayer *found = nil;
    SGFirstView(cover, ^BOOL(UIView *v) {
        if (v.layer.shadowOpacity > 0) found = v.layer;
        return found != nil;
    });
    if (!found) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _shadow.shadowColor = found.shadowColor;
    _shadow.shadowOpacity = found.shadowOpacity;
    _shadow.shadowRadius = found.shadowRadius;
    _shadow.shadowOffset = found.shadowOffset;
    [CATransaction commit];
    SGLog(@"redesign album: square shadow from %@, opacity %.2f radius %.1f offset %@", NSStringFromClass(found.delegate.class),
          found.shadowOpacity, found.shadowRadius, NSStringFromCGSize(found.shadowOffset));
    [self setNeedsLayout];
}

- (void)followCover:(UIImageView *)source {
    if (_cover != source) SGAlbumCoverBindHost(_cover, nil, nil);
    // Spotify's cover holds no artwork view of the lookup's size: the one followed is not its cover any more (a rebuilt
    // header's replacement can still be undersized here), and a picture landing in it later is not the album's.
    if (!source) {
        _cover = nil;
        [self takeCover:nil late:NO];
        return;
    }
    [self takeCover:source late:NO];
    if (_cover == source) return;
    _cover = source;
    __weak SGRAlbumHero *weakSelf = self;
    SGRObserveImage(source, ^(UIImageView *view) { [weakSelf takeCover:view late:YES]; });
}

// A rebuilt header's replacement artwork view can be under the lookup's size on the header's pass and get its size and
// its picture on passes of its own, which reach neither the header nor the page. Until one is followed, every image
// view in the element looks again when it gets a picture and, where its layout can be watched, when it is laid out at
// the lookup's size; the walk is made once per element waited on, and a pass under the size costs one comparison.
- (void)followCoverIn:(UIView *)element {
    UIImageView *artwork = SGRHeaderArtworkIn(element);
    [self followCover:artwork];
    if (artwork) {
        _awaited = nil;
        return;
    }
    if (!element || element == _awaited) return;
    _awaited = element;
    __weak SGRAlbumHero *weakSelf = self;
    __weak UIView *weakElement = element;
    void (^look)(UIView *) = ^(UIView *view) {
        SGRAlbumHero *hero = weakSelf;
        UIView *root = weakElement;
        if (!hero || !root || hero->_cover || view.bounds.size.width < kMinCover) return;
        [hero followCoverIn:root];
    };
    SGForEachView(element, ^(UIView *v) {
        if (![v isKindOfClass:UIImageView.class]) return;
        SGRObserveImage((UIImageView *)v, ^(UIImageView *view) { look(view); });
        SGRObserveLayout(v, look);
    });
}

// `late` is a cover that arrived after the header had laid out -- an album opened for the first time, whose
// artwork is still being fetched while the page is already on screen. The log line says once that the watch,
// and not one of the header's passes, is what filled the hero.
- (void)takeCover:(UIImageView *)source late:(BOOL)late {
    if (late && source != _cover) return;
    NSString *album = SGRAlbumCoverURI(self);
    if (_pictureAlbum != album && ![_pictureAlbum isEqual:album]) {
        _picture.image = nil;
        _pictureAlbum = album.copy;
    }
    SGAlbumCoverBindHost(source, album, album);
    UIImage *image = source.image;
    if (image && source.bounds.size.width >= kMinCover) _picture.image = image;
    SGAlbumCoverBindHost(_picture, album, album);
    [self sgr_setPicture:_overlayImage ?: _picture.image];
    static BOOL logged;
    if (late && !logged) {
        logged = YES;
        SGLog(@"redesign album: the cover landed after the header had laid out; the hero took it");
    }
}

- (void)sgr_setPicture:(UIImage *)image {
    if (image && image == _overlayImage) image = SGRDesignCover(_picture, _pictureAlbum, image);
    BOOL full = !_pageStyle && !_discOn && SGRPageFullCover(SGRKeyAlbumFullCover);
    BOOL changedLayout = _fullCover != full;
    if (_shownPicture == image && !changedLayout) return;
    _shownPicture = image;
    if (_disc) {
        _disc.artwork = image;
        [self setNeedsLayout];
    }
    if (changedLayout) {
        _fullCover = full;
        if (!full) {
            [self sgr_clearStill];
            _coverReading = nil;
            [self sgr_dropRender];
            SGRAlbumSetCoverColor(self, nil);
        }
        [self setNeedsLayout];
    }
    // The page's field takes its color from the same picture.
    SGRAlbumSetArtwork(self, self.displaysMotion && _poster ? _poster : image, _fullCover);
    if (self.stillAspect) [self sgr_syncStillColor];
    if (self.sgr_adaptive) [self sgr_readCover:image];
    if (changedLayout && full) [self sgr_readStill];
}

@end

// The picture runs from the top of the header down past where its text begins, so the title and the artist
// sit on the bottom of its dissolve; below that the page's field is already drawing the very color the
// picture dissolves into, so there is no seam to see.
//
// `bottom` is taken from the header at rest, never from where it is mid scroll, and only ever grows: a header
// still loading is shorter than it will end up, and once the cover and the artist are in it settles and the
// picture does not change size again.
static void applyHero(UIView *header, UIView *cover, CGFloat bottom, const SGRHeaderPlacement *fullBleed,
                      BOOL disc, SGRPageStyle style, CGRect placedCover) {
    SGRAlbumHero *hero = objc_getAssociatedObject(header, &kHeroKey);
    if (!hero) {
        hero = [[SGRAlbumHero alloc] initWithFrame:CGRectZero];
        objc_setAssociatedObject(header, &kHeroKey, hero, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    hero.sourceHeader = header;
    SGRWidePane *pane = [SGRWidePane on:SGRAlbumPageOf(header)];
    UIView *host = pane ?: header;
    if (hero.superview != host) [host insertSubview:hero atIndex:0];
    else if (host.subviews.firstObject != hero) [host sendSubviewToBack:hero];
    [hero configureDisc:disc style:style];

    hero.sidewaysFrame = pane ? pane.cover : SGRSidewaysCoverIn(header);
    if (hero.sideways) {
        hero.besideFrame = hero.sidewaysFrame;
        hero.hasFullBleedLayout = NO;
        hero.fieldColor = SGRAlbumFieldColor(header);
        [hero followCoverIn:cover];
        SGRConcealView(cover);
        return;
    }
    CGFloat height = [objc_getAssociatedObject(header, &kHeroHeightKey) doubleValue];
    if (bottom > height + 0.5) {
        height = round(bottom);
        objc_setAssociatedObject(header, &kHeroHeightKey, @(height), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        SGLog(@"redesign album: hero %.0fpt across the top of the header", height);
    }
    if (style) height = CGRectGetMaxY(placedCover) + SGRSideMargin;
    if (height < kMinHero && !style) return;
    hero.hasFullBleedLayout = fullBleed != NULL;
    hero.fullBleedTitleTop = fullBleed ? fullBleed->titleTop : 0;
    CGFloat displayedAspect = 0;
    if (fullBleed) {
        displayedAspect = hero.displaysMotion ? [hero reserveMotionAspect] : hero.stillAspect;
        if (!displayedAspect && !disc && SGRPageFullCover(SGRKeyAlbumFullCover)) displayedAspect = 1.0;
    }
    CGFloat displayed = displayedAspect > 0 ? round(MIN(SGRCoverAcross(header).size.width * displayedAspect + artworkInset(header),
                                                       fullBleed->titleTop + SGRHeaderInfoTitleRise)) : height;
    if (hero.restHeight != displayed) {
        hero.restHeight = displayed;
        [hero setNeedsLayout];
    }
    [hero sgr_place];
    hero.fieldColor = SGRAlbumFieldColor(header);
    // Spotify's square at full size, in the header's coordinates, which are the hero's: grow-only like the height,
    // so the square stays put while the header fades and collapses. Its bottom too, since the cover can reach its
    // full size before the header's top inset is in. A header of another width (an iPad window resized) has Spotify
    // lay its square out anew: the one kept is dropped and the square taken again from there. Spotify can centre it
    // in the new width a pass later, so one of the same size and height moved sideways is taken too: a scroll never
    // moves the square sideways.
    if (style || !CGRectIsEmpty(placedCover)) {
        hero.square = placedCover;
        hero.squareWidth = 0;
        if (!style) [hero takeShadowFrom:cover];
    } else if (disc || !SGRPageFullCover(SGRKeyAlbumFullCover)) {
        CGRect square = [cover convertRect:cover.bounds toView:header], kept = hero.square;
        CGFloat width = header.bounds.size.width;
        if (hero.bounds.size.width != width) square.origin.x = (hero.bounds.size.width - square.size.width) / 2;
        BOOL sideways = fabs(square.size.width - kept.size.width) <= 0.5 && fabs(square.size.height - kept.size.height) <= 0.5
            && fabs(CGRectGetMinY(square) - CGRectGetMinY(kept)) <= 0.5 && fabs(CGRectGetMinX(square) - CGRectGetMinX(kept)) > 0.5;
        if (square.size.width >= kMinCover && (fabs(width - hero.squareWidth) > 0.5 || sideways || square.size.width > kept.size.width + 0.5
                                               || CGRectGetMaxY(square) > CGRectGetMaxY(kept) + 0.5)) {
            hero.square = square;
            hero.squareWidth = width;
        }
        [hero takeShadowFrom:cover];
    }
    [hero followCoverIn:cover];
    SGRConcealView(cover);
}

#pragma mark - what the header shows

static NSString *trimmed(NSString *text) {
    NSString *clean = [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    return clean.length ? clean : nil;
}

// The kind and the date ("Album • 31. 1. 2025", "Single • 2024") are cells of a collection view, a label each;
// read in the order they are drawn in.
static NSArray<NSString *> *metadataParts(UIView *metadata) {
    NSMutableArray<UILabel *> *labels = [NSMutableArray array];
    SGForEachView(metadata, ^(UIView *v) {
        if ([v isKindOfClass:UILabel.class] && trimmed(((UILabel *)v).text) && v.window) [labels addObject:(UILabel *)v];
    });
    BOOL rtl = SGRRightToLeft(metadata);
    [labels sortUsingComparator:^NSComparisonResult(UILabel *a, UILabel *b) {
        CGRect af = [a convertRect:a.bounds toView:metadata], bf = [b convertRect:b.bounds toView:metadata];
        if (CGRectGetMaxY(af) < CGRectGetMidY(bf)) return NSOrderedAscending;
        if (CGRectGetMaxY(bf) < CGRectGetMidY(af)) return NSOrderedDescending;
        CGFloat ax = rtl ? -CGRectGetMaxX(af) : af.origin.x, bx = rtl ? -CGRectGetMaxX(bf) : bf.origin.x;
        return ax < bx ? NSOrderedAscending : (ax > bx ? NSOrderedDescending : NSOrderedSame);
    }];
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    for (UILabel *label in labels) [parts addObject:trimmed(label.text)];
    return parts;
}

static void applyHeader(UIView *header, UIView *page);

#pragma mark - Local Files and podcast covers

static char kDrawnHostKey, kLineRoomKey, kShowAskedKey, kShowCoverKey;
static const CGFloat kDrawnTop = 68, kDrawnGap = 24, kDrawnColumnTop = 8, kDrawnLine = 18;
static const CGFloat kDrawnFadeStart = 24, kDrawnFadeEnd = 167, kSquareFadeEnd = 90, kDrawnShrink = 0.42 / 250, kDrawnInfoFade = 60;
static const CGFloat kDrawnFindPull = 52, kDrawnFindClear = 42, kShowFindPull = 48, kShowFindClear = 52;

static CGFloat aboveHeader(UIScrollView *list, UIView *page) {
    NSString *uri = SGRCreativeWorkURI(page);
    if ([uri hasPrefix:@"spotify:show:"]) {
        CGFloat top = list.contentInset.top;
        return round(top > kDrawnFindPull ? top - kDrawnFindPull : top);
    }
    return [uri isEqual:@"spotify:local-files"] ? round(list.safeAreaInsets.top - kDrawnFindPull) : 0;
}

@interface SGRDrawnCoverHero : SGRStretchHero
@property (nonatomic, readonly) UIImageView *picture;
@property (nonatomic, weak) UIScrollView *list;
@property (nonatomic, readonly) BOOL show;
@property (nonatomic) CGFloat restTop;
@property (nonatomic, weak) UIView *info;
@property (nonatomic) CGFloat infoGone;
@end

@implementation SGRDrawnCoverHero
- (instancetype)initForShow:(BOOL)show {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _show = show;
    _picture = [UIImageView new];
    _picture.contentMode = UIViewContentModeScaleAspectFill;
    _picture.clipsToBounds = YES;
    [self.content addSubview:_picture];
    self.dissolves = !show && SGRPageFullCover(SGRKeyPlaylistFullCover);
    self.stretchesContent = self.dissolves;
    if (!self.dissolves) {
        self.scrim.hidden = YES;
        _picture.layer.cornerRadius = show ? SGRRadiusCover : SGRRadiusHeaderCover;
        _picture.layer.cornerCurve = kCACornerCurveContinuous;
    }
    return self;
}

- (CGFloat)pull {
    return _list ? MAX(0, -(_list.contentOffset.y + _restTop)) : 0;
}

- (CGFloat)scrolled {
    return _list ? MAX(0, _list.contentOffset.y + _restTop) : 0;
}

// The square stays on screen as the header rises. The pull itself is already in the content's frame.
- (void)placeSquare {
    if (self.sideways) {
        setFrame(_picture, self.restBounds);
        return;
    }
    CGFloat pull = self.stretch, scrolled = MIN(kDrawnFadeEnd, self.scrolled);
    CGFloat width = self.bounds.size.width, top = _show ? kDrawnTop : SGRSquareCoverTop(width);
    CGFloat cleared = _show ? kShowFindClear * MIN(1, pull / kShowFindPull) :
        MAX(0, kDrawnFindClear - (top - kDrawnTop)) * MIN(1, pull / kDrawnFindPull);
    CGFloat side = (_show ? SGRSpotifyCoverSide(width) : SGRSquareCoverSide(width)) * (1 - scrolled * kDrawnShrink) - cleared;
    setFrame(_picture, CGRectMake((width - side) / 2, top + cleared + scrolled, side, side));
}

- (void)listDidScroll {
    CGFloat scrolled = self.scrolled;
    BOOL square = !_show && !self.dissolves;
    CGFloat start = square ? 0 : kDrawnFadeStart, end = square ? kSquareFadeEnd : kDrawnFadeEnd;
    CGFloat alpha = self.sideways ? 1 : MAX(0, MIN(1, (end - scrolled) / (end - start)));
    if (self.alpha != alpha) self.alpha = alpha;
    UIView *info = _info;
    CGFloat shown = _infoGone > 0 ? MAX(0, MIN(1, (_infoGone - scrolled) / kDrawnInfoFade)) : 1;
    if (info && info.alpha != shown) info.alpha = shown;
    if (!self.dissolves && alpha > 0) [self placeSquare];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    [self listDidScroll];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.dissolves) _picture.frame = self.restBounds;
    else [self placeSquare];
}
@end

// The line itself arrives after the column is measured, too late to keep Play and the title still.
static CGFloat localFilesRoom(UIStackView *column, UIView *title, CGFloat under) {
    UIStackView *rows = nil;
    for (UIView *v = column.arrangedSubviews.lastObject; v && !rows; v = v.subviews.firstObject) {
        if ([v isKindOfClass:UIStackView.class]) rows = (UIStackView *)v;
    }
    UIView *place = rows.arrangedSubviews.count > 1 ? rows.arrangedSubviews.firstObject : nil;
    if (place && !objc_getAssociatedObject(place, &kLineRoomKey)) {
        NSLayoutConstraint *room = [place.heightAnchor constraintGreaterThanOrEqualToConstant:kDrawnLine];
        room.priority = UILayoutPriorityRequired - 1;
        room.active = YES;
        objc_setAssociatedObject(place, &kLineRoomKey, room, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    CGFloat titleTop = kDrawnColumnTop + [title convertRect:title.bounds toView:column].origin.y - CGRectGetMinY(column.arrangedSubviews.firstObject.frame);
    return MAX(0, round(under - titleTop));
}

static CGFloat showRoom(UIView *header, UIStackView *column, SGRHeaderInfo *info, CGFloat under) {
    if (info.pinnedTop != under) {
        info.pinnedTop = under;
        [info setNeedsLayout];
    }
    CGFloat width = header.bounds.size.width, now = column.layoutMarginsRelativeArrangement ? column.directionalLayoutMargins.top : 0;
    CGFloat wanted = under + [info stackedContentHeightForWidth:SGRHeaderRoom(header).size.width] + SGRHeaderInfoBottom;
    if (fabs(header.bounds.size.height - wanted) <= 1) return now;
    CGFloat own = [column systemLayoutSizeFittingSize:CGSizeMake(width, UILayoutFittingCompressedSize.height)
                      withHorizontalFittingPriority:UILayoutPriorityRequired verticalFittingPriority:UILayoutPriorityFittingSizeLevel].height - now;
    return MAX(0, round(wanted - own - 2 * kDrawnColumnTop));
}

static void applyDrawnCover(UIView *header, UIView *page, SGRHeaderInfo *info, CGFloat bottom, UIImage *image) {
    BOOL show = info.showActions;
    UIView *title = SGRFindByIdentifier(header, @"CreativeWorkPlatform.Components.UI.TitleRow", &kTitleKey);
    UIStackView *column = nil;
    for (UIView *v = title.superview; v && v != header; v = v.superview) {
        if ([v isKindOfClass:UIStackView.class]) column = (UIStackView *)v;
    }
    UIScrollView *list = SGRStretchHeroScrollAbove(header);
    if (!image || !column.arrangedSubviews.count || !list || title.bounds.size.height < 1) return;
    // The list rests with its find row hidden. It is not at the top of its inset.
    CGRect across = SGRCoverAcross(header);
    CGFloat width = across.size.width, inset = aboveHeader(list, page);
    if (!info.leading && inset <= 0) {
        UIView *host = objc_getAssociatedObject(header, &kDrawnHostKey);
        setFrame(host, CGRectMake(across.origin.x, host.frame.origin.y, width, host.bounds.size.height));
        SGRFadeUnderPlayer(host, header);
        return;
    }
    BOOL square = !show && !SGRPageFullCover(SGRKeyPlaylistFullCover);
    CGFloat under = (square ? SGRSquareCoverTop(width) + SGRSquareCoverSide(width) :
                     kDrawnTop + SGRSpotifyCoverSide(width)) + kDrawnGap - inset;
    CGFloat room = info.leading ? 0 : show ? showRoom(header, column, info, under) : localFilesRoom(column, title, under);
    NSDirectionalEdgeInsets margins = column.directionalLayoutMargins;
    if (!column.layoutMarginsRelativeArrangement || fabs(margins.top - room) > 0.5) {
        margins = column.layoutMarginsRelativeArrangement ? margins : NSDirectionalEdgeInsetsZero;
        margins.top = room;
        column.insetsLayoutMarginsFromSafeArea = NO;
        column.directionalLayoutMargins = margins;
        column.layoutMarginsRelativeArrangement = YES;
        __weak UIView *weakHeader = header;
        __weak UIView *weakPage = page;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (weakHeader && weakPage) applyHeader(weakHeader, weakPage);
        });
    }
    UIView *host = objc_getAssociatedObject(header, &kDrawnHostKey);
    SGRDrawnCoverHero *hero = host.subviews.firstObject;
    if (!host) {
        host = [UIView new];
        host.userInteractionEnabled = NO;
        hero = [[SGRDrawnCoverHero alloc] initForShow:show];
        [host addSubview:hero];
        objc_setAssociatedObject(header, &kDrawnHostKey, host, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (host.superview != header) [header insertSubview:host atIndex:0];
    else if (header.subviews.firstObject != host) [header sendSubviewToBack:host];
    setFrame(host, CGRectMake(across.origin.x, -inset, width, inset + (info.leading ? header.bounds.size.height : bottom)));
    SGRFadeUnderPlayer(host, header);
    hero.sidewaysFrame = SGRSidewaysCoverIn(header);
    hero.list = list;
    hero.restTop = inset;
    hero.info = info;
    hero.infoGone = show ? 0 : header.bounds.size.height - list.safeAreaInsets.top + inset;
    hero.restHeight = host.bounds.size.height;
    [hero sgr_place];
    [hero listDidScroll];
    if (hero.picture.image != image) hero.picture.image = image;
    SGRAlbumSetArtwork(host, image, hero.dissolves);
}

// Spotify loads the small picture it needs for the thumbnail beside the title.
static void applyShowCover(UIView *header, UIView *cover, SGRHeaderInfo *info, UIView *page, CGFloat bottom) {
    __weak UIView *weakHeader = header;
    __weak UIView *weakPage = page;
    NSString *uri = SGRCreativeWorkURI(page);
    if (![uri isEqual:objc_getAssociatedObject(header, &kShowAskedKey)]) {
        objc_setAssociatedObject(header, &kShowAskedKey, uri, OBJC_ASSOCIATION_COPY_NONATOMIC);
        objc_setAssociatedObject(header, &kShowCoverKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        SGSpotifyShowCover(uri, ^(UIImage *large) {
            if (!large || !weakHeader || !weakPage || ![uri isEqual:SGRCreativeWorkURI(weakPage)]) return;
            objc_setAssociatedObject(weakHeader, &kShowCoverKey, large, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            applyHeader(weakHeader, weakPage);
        });
    }
    UIImageView *small = SGRHeaderArtworkIn(cover);
    UIImage *large = objc_getAssociatedObject(header, &kShowCoverKey);
    if (small && !large) SGRObserveImage(small, ^(UIImageView *view) {
        if (weakHeader && weakPage) applyHeader(weakHeader, weakPage);
    });
    applyDrawnCover(header, page, info, bottom, large ?: small.image);
    SGRConcealView(cover);
}

#pragma mark - album metadata

static NSString *headerURI(UIView *header, UIView *page) {
    return SGRCreativeWorkURI(page) ?: SGRAlbumCoverURI(header);
}

static NSString *const kPrereleaseHeaderID = @"Components.UI.VideoHeaderPrerelease";

static void applyPrerelease(UIView *header) {
    static char rowKey, watched;
    UIView *row = SGRFindByIdentifier(header, @"Components.UI.PrereleaseRowImageCountdown", &rowKey);
    SGRAlbumPrereleaseUpdate(header, row);
    __weak UIView *weakHeader = header;
    watch(row, &watched, ^(UIView *view) {
        UIView *owner = weakHeader;
        if (owner && [view isDescendantOfView:owner] && [owner.accessibilityIdentifier isEqual:kPrereleaseHeaderID])
            SGRAlbumPrereleaseUpdate(owner, view);
    });
}

static NSArray *albumCoverPrefs(void) {
    return @[@(SGRPageStyleFor(SGRKeyAlbumHeaderStyle)), @(SGHidden(SGRKeyAlbumDisc)),
             @(SGRAlbumDiscStyle()), @(SGHidden(SGRKeyAlbumDiscVideo)),
             @(SGEnabled(SGRKeyAlbumDiscShine)), @(SGEnabled(SGRKeyAlbumDiscEntrance)),
             @(SGRMotionPreference()), @(SGEnabled(SGRKeyAlbumMotion))];
}

// Redraw open albums when their header settings change.
// The defaults post their change on the writing thread: taken to main, where the headers are.
static void followHeaderPrefs(UIView *header) {
    static NSHashTable<UIView *> *headers;
    static BOOL shown, fullCover, compact, genre, countdown, downloadMenu;
    static NSArray *coverPrefs;
    static SGRAlbumNotesPlace notes;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        headers = [NSHashTable weakObjectsHashTable];
        shown = SGEnabled(SGRKeyAlbumArtistPicture);
        fullCover = SGRPageFullCover(SGRKeyAlbumFullCover);
        coverPrefs = albumCoverPrefs();
        notes = SGRAlbumNotesWhere();
        compact = SGFlag(SGRKeyAlbumCompactMetadata, NO);
        genre = SGFlag(SGRKeyAlbumGenre, NO);
        countdown = SGEnabled(SGRKeyAlbumCountdown);
        downloadMenu = SGFlag(SGKeyAlbumDownloadMenu, NO);
        [NSNotificationCenter.defaultCenter addObserverForName:SGRAlbumReleaseDateDidChange object:nil queue:nil
                                                    usingBlock:^(NSNotification *note) {
            if (!countdown) return;
            for (UIView *known in headers.allObjects) {
                UIView *page = SGRAlbumPageOf(known);
                if (page && [note.object isEqual:headerURI(known, page)]) [page setNeedsLayout];
            }
        }];
        [NSNotificationCenter.defaultCenter addObserverForName:NSUserDefaultsDidChangeNotification object:nil queue:nil
                                                    usingBlock:^(NSNotification *note) {
            dispatch_async(dispatch_get_main_queue(), ^{
                SGPrefsChanged();
                BOOL on = SGEnabled(SGRKeyAlbumArtistPicture);
                BOOL full = SGRPageFullCover(SGRKeyAlbumFullCover);
                SGRAlbumNotesPlace place = SGRAlbumNotesWhere();
                BOOL concise = SGFlag(SGRKeyAlbumCompactMetadata, NO), prefix = SGFlag(SGRKeyAlbumGenre, NO);
                BOOL timer = SGEnabled(SGRKeyAlbumCountdown);
                BOOL move = SGFlag(SGKeyAlbumDownloadMenu, NO);
                NSArray *prefs = albumCoverPrefs();
                if (on == shown && full == fullCover && [prefs isEqual:coverPrefs] && place == notes && compact == concise && genre == prefix && timer == countdown && move == downloadMenu) return;
                coverPrefs = prefs;
                downloadMenu = move;
                countdown = timer;
                compact = concise;
                genre = prefix;
                shown = on;
                fullCover = full;
                notes = place;
                for (UIView *known in headers.allObjects) {
                    if ([known.accessibilityIdentifier isEqual:kPrereleaseHeaderID]) {
                        applyPrerelease(known);
                        continue;
                    }
                    UIView *page = SGRAlbumPageOf(known);
                    if (page) {
                        applyHeader(known, page);
                        [objc_getAssociatedObject(known, &kHeroKey) setNeedsLayout];
                    }
                }
            });
        }];
    });
    [headers addObject:header];
}

// The Kit's view over the whole header, its content on the header's bottom edge; Spotify's own column goes.
static const CGFloat kHeaderSide = 20;
static void displayAlbumInfo(SGRHeaderInfo *info, UIView *page, NSString *album, NSString *artist,
                             NSArray *parts, UIFont *font, CGFloat width) {
    __weak SGRHeaderInfo *weakInfo = info;
    SGRAlbumDisplayMetadata(parts, page, font, width, ^(NSString *line) {
        [weakInfo showTitle:album creator:artist length:line about:nil];
    });
}

static SGRHeaderInfo *applyInfo(UIView *header, UIView *page, UIView *headerItem, NSString **artist, NSString **album, NSArray **parts, BOOL measureBeside) {
    SGRHeaderInfo *info = objc_getAssociatedObject(header, &kInfoKey);
    if (!info) {
        info = [[SGRHeaderInfo alloc] initWithFrame:CGRectZero];
        objc_setAssociatedObject(header, &kInfoKey, info, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    SGRWidePane *pane = [SGRWidePane on:page];
    UIView *host = pane ?: header;
    if (info.superview != host) [host addSubview:info];
    else if (host.subviews.lastObject != info) [host bringSubviewToFront:info];
    SGRAlbumHero *hero = objc_getAssociatedObject(header, &kHeroKey);
    for (UIView *sub in header.subviews) {
        if (sub != info && sub != hero && sub != objc_getAssociatedObject(header, &kDrawnHostKey)) SGRBlankView(sub);
    }
    info.leading = pane || SGRSideways(header);
    info.fillsRow = pane != nil;
    CGRect room = SGRHeaderRoom(header);
    if (info.leading && !pane) room.origin.y -= aboveHeader(SGRStretchHeroScrollAbove(header), page);
    if (!pane && !info.sgr_coverBeside) setFrame(info, room);

    UIView *title = SGRFindByIdentifier(header, @"CreativeWorkPlatform.Components.UI.TitleRow", &kTitleKey);
    NSString *uri = headerURI(header, page);
    BOOL show = [uri hasPrefix:@"spotify:show:"], local = [uri isEqual:@"spotify:local-files"];
    UIView *parent = SGRFindByIdentifier(header, show ? @"CreativeWorkPlatform.Components.UI.AgentRow"
                                                    : @"CreativeWorkPlatform.Components.UI.ParentRow", &kParentKey);
    UIView *metadata = SGRFindByIdentifier(header, @"Components.UI.MetadataRow", &kMetaKey);
    *parts = metadataParts(metadata);
    NSString *line;
    NSArray<UIImageView *> *faces = SGRCreatorFaces(parent, &line);
    *album = SGRFirstLabelText(title);
    *artist = line ?: trimmed(parent.accessibilityLabel);
    NSString *albumURI = SGSpotifyValidURI(uri, @"album") ? uri : nil;
    SGRAlbumNotesUpdate(header, page, *artist, *album, albumURI);
    SGRAlbumCountdownUpdate(page, headerItem, uri, *parts, SGRAlbumKnownReleaseDate(albumURI));
    UIFont *font = !measureBeside && SGFlag(SGRKeyAlbumGenre, NO) ?
        SGCategoryCappedFont(UIFontTextStyleFootnote, UIFontWeightSemibold, UIContentSizeCategoryAccessibilityMedium) : nil;
    if (show || local) [info showTitle:*album creator:*artist length:SGRAlbumJoinedMetadata(*parts, page) ?: (local ? @" " : nil) about:nil];
    else displayAlbumInfo(info, page, *album, *artist, *parts, font, info.leading ? info.bounds.size.width : SGRHeaderTextWidth(room.size.width));
    SGRBindAlbumLogo(info, albumURI, *album, *artist);
    // The line as it reads, without the accessibility label to fall back on: no line, no row loses its artist.
    SGRAlbumSetArtist(page, show || local ? nil : line);
    // And the title, for the rows to find their plays by.
    if (!show && !local) SGRAlbumSetTitle(page, *album);
    // The kind and the date are cells the metadata row's collection view makes on its own pass, after the
    // header's, and nothing lays the header out again when they arrive; the collection is Spotify's own Swift
    // class, which cannot be watched. So an empty row is read again a moment later, a few times at most.
    NSInteger tries = [objc_getAssociatedObject(header, &kRetryKey) integerValue];
    if (!(*parts).count && (metadata || local) && tries < (local ? 12 : 6)) {
        objc_setAssociatedObject(header, &kRetryKey, @(tries + 1), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        __weak UIView *weakHeader = header;
        __weak UIView *weakPage = page;
        double wait = tries < 6 ? 0.25 : 0.25 * (1 << (tries - 5));
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(wait * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            if (weakHeader && weakPage) applyHeader(weakHeader, weakPage);
        });
    }

    // The artist under the title, opened from the line that names them. ParentRow is one control for the
    // whole line however many artists are on the album, so several of them open Spotify's own picker
    // (issue #56).
    [info showCreatorLink:show ? nil : parent];
    // And the artists' faces before the names, the ones Spotify draws at the start of the row (several for several
    // artists), while the Albums page's Artist picture is on.
    [info showCreatorFaces:SGEnabled(SGRKeyAlbumArtistPicture) ? faces : nil from:parent];
    followHeaderPrefs(header);

    // More, pinned over the page rather than left in the header, which is blanked and scrolls away.
    UIView *more = SGRFindByIdentifier(header, @"Components.UI.ContextMenuButton*", &kMoreKey);
    SGRMirrorButton *pinned = SGRPinnedMore(page, &kPinnedMoreKey, more);
    pinned.menuLayoutKey = show ? nil : SGRKeyAlbumMenuLayout;
    pinned.menuURI = albumURI;

    UIView *play = floatingIn(page, @"header-play-button", &kPlayKey);
    UIView *shuffle = floatingIn(page, @"Components.UI.ShuffleButton", &kShuffleKey);
    UIView *add = SGRFindByIdentifier(header, @"Components.UI.AddToButton", &kAddKey);
    UIControl *download = SGRHeaderDownloadControl(header);
    UIView *bell = show ? SGRFindByIdentifier(header, @"Components.UI.NotificationButton", &kBellKey) : nil;
    UIView *gear = show ? SGRFindByIdentifier(header, @"SettingsButton", &kSettingsKey) : nil;
    UIView *follow = show ? SGRFindByIdentifier(header, @"Curation.FollowButtonElementKit.FollowButton", &kFollowKey) : nil;
    info.showActions = show;
    pinned.followsHeaderMaterial = !show;
    BOOL moved = albumURI && SGAlbumDownloadMoves(more, download);
    if (show) [info showShuffle:gear play:follow trailing:bell.hidden ? nil : bell
               trailingFallback:[UIImage systemImageNamed:@"plus"] playColor:SGRAlbumFieldColor(header)];
    else [info showShuffle:shuffle play:play add:add download:moved ? nil : download playColor:SGRAlbumFieldColor(header)];
    if (show || objc_getAssociatedObject(page, &kPinnedDownloadKey))
        SGRPinnedDownload(page, &kPinnedDownloadKey, show ? download : nil).followsHeaderMaterial = !show;
    SGRLayoutCompactTitle(page, info, pane ? nil : *album, nil);
    // Only what the two floating buttons draw goes: a concealed layer still sends the actions the row fires.
    if (play) SGRConcealView(wrapperFor(play, page));
    if (shuffle) SGRConcealView(wrapperFor(shuffle, page));

    // Add arrives after the header has laid out on an album opened for the first time (the next time its state
    // is cached and it is there from the start), in a row that lays nothing else out (Native/Album/Album.x): the
    // row drew download on Play's right, or nothing, until the page was opened again (issue #19). So the row's
    // own pass is watched, a plain UIStackView, as the artist page's is, found from whichever of Spotify's
    // buttons is in it already.
    UIView *inRow = gear ?: bell ?: follow ?: add ?: download ?: SGRFindByIdentifier(header, @"Components.UI.WatchFeedEntityExplorerButton", &kExploreKey) ?: more;
    __weak UIView *weakHeader = header;
    __weak UIView *weakPage = page;
    watch(rowOf(inRow, header), &kRowWatchedKey, ^(UIView *view) {
        if (weakHeader && weakPage) applyHeader(weakHeader, weakPage);
    });

    static BOOL logged;
    if (!logged && header.window && title) {
        logged = YES;
        SGLog(@"redesign album: own block \"%@\" by %@, \"%@\"; shuffle %@, play %@, %@", *album,
              *artist ?: @"nobody", (*parts).count ? [*parts componentsJoinedByString:@" "] : @"no metadata", shuffle ? @"found" : @"missing",
              play ? @"found" : @"missing", add ? @"add" : (download ? @"download" : @"nothing on the right"));
    }
    return info;
}

#pragma mark - the header's pass

// Drawn by nothing, whatever Spotify does to it: an empty mask. Spotify switches the navigation bar's
// gradient on and off with -setHidden:, which writes the layer's own hidden and so undoes concealment; and
// it fades both gradients by alpha. Neither touches a mask.
static void maskOut(UIView *view) {
    if (!view || view.layer.mask) return;
    view.layer.mask = [CALayer layer];
    view.accessibilityElementsHidden = YES;
}

// The color Spotify painted the wash in: the first opaque color of the gradient layer it draws with,
// whether that is the view's own layer or one under it. nil when it draws some other way, or has
// no color yet.
static UIColor *washColorOf(UIView *gradient) {
    NSMutableArray<CALayer *> *layers = [NSMutableArray arrayWithObject:gradient.layer];
    [layers addObjectsFromArray:gradient.layer.sublayers ?: @[]];
    for (CALayer *layer in layers) {
        if (![layer isKindOfClass:CAGradientLayer.class]) continue;
        for (id value in ((CAGradientLayer *)layer).colors) {
            CGColorRef cg = (__bridge CGColorRef)value;
            if (CFGetTypeID(cg) != CGColorGetTypeID() || CGColorGetAlpha(cg) < 0.5) continue;
            // The page's base surface is what a wash is before Spotify has a color for it, not a color.
            if (SGIsBaseSurface(cg)) return nil;
            return [UIColor colorWithCGColor:cg];
        }
    }
    return nil;
}

// The Swift bar can rebuild its scrim during collapse without another page layout.
static void concealBarWash(UIView *bar) {
    static char watched;
    for (UIView *v in bar.subviews) {
        if (SGClassEndsWith(v.class, @"GradientView") || [v.accessibilityIdentifier isEqual:@"LiquidGlass.gradientContainer"]) {
            if (!v.layer.mask) maskOut(v);
            else if (!v.layer.mask.hidden && !CGRectIsEmpty(v.layer.mask.bounds)) v.layer.mask.hidden = YES;
        } else if (![v isKindOfClass:UIControl.class] && ![v isKindOfClass:UILabel.class]) {
            concealBarWash(v);
        }
    }
    if (bar.class == UIView.class)
        watch(bar, &watched, ^(UIView *view) { concealBarWash(view); });
}

static UIView *albumBar(UIView *page) {
    static char barKey;
    return SGFindRemembered(page, &barKey, ^BOOL(UIView *v) {
        return [v.accessibilityIdentifier isEqual:@"CreativeWorkPlatform.HeaderNavigationBar"] ||
               SGClassEndsWith(v.class, @"HeaderNavigationBar");
    });
}

// Swift bars cannot be observed through an instance subclass. Only the bar selected
// by an album header may lose its wash, even if the same class is used elsewhere.
static void watchAlbumBar(UIView *bar) {
    static char installed, selected;
    Class cls = bar.class;
    if (!SGClassEndsWith(cls, @"HeaderNavigationBar")) return;
    objc_setAssociatedObject(bar, &selected, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (objc_getAssociatedObject(cls, &installed)) return;
    objc_setAssociatedObject(cls, &installed, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SGRPassView(cls, ^(UIView *view) {
        if (objc_getAssociatedObject(view, &selected) && albumBar(SGRAlbumPageOf(view)) == view)
            concealBarWash(view);
    });
}

// Spotify's color wash behind the header goes, so the page's field shows through, and the color it was
// painted in goes to the field, to show until the cover's own main color has been read.
//
// The navigation bar's gradient goes too. Hidden at rest, it is shown as the page scrolls under the
// title, and over the field it was a flat dark band across the top (device, 2026-09-18). What keeps the
// title legible over the list is the soft top edge every redesigned page has (SGREdgeEffect.x), as it is
// on Home, Search and Library.
static UIView *applyWash(UIView *page) {
    UIView *bar = albumBar(page);
    watchAlbumBar(bar);
    concealBarWash(bar);
    for (UIView *sub in page.subviews) {
        if (sub == bar || !SGClassNamed(sub.class, @"HeaderView")) continue;
        for (UIView *v in sub.subviews) {
            if (!SGClassNamed(v.class, @"GradientView")) continue;
            UIColor *color = washColorOf(v);
            static BOOL logged;
            if (!logged) {
                logged = YES;
                SGLog(@"redesign album: Spotify's wash %@ on %@, color %@", NSStringFromClass(v.class),
                      NSStringFromClass(v.layer.class), color ?: @"not found");
            }
            SGRAlbumSetSpotifyColor(page, color);
            maskOut(v);
        }
    }
    return bar;
}

// The ⋯ and download pinned to the page, in the header's coordinates with the page at rest: they stay where
// they are while the header scrolls under them, so the scroll is taken back out, read from the scroll owner the hero
// reads its pull from. CGRectNull while neither is shown on the page (Cover beside puts them in the header's info).
static CGRect pinnedChrome(UIView *header, UIView *page) {
    static const void *const keys[] = {&kPinnedMoreKey, &kPinnedDownloadKey};
    CGRect chrome = CGRectNull;
    for (size_t i = 0; i < sizeof keys / sizeof *keys; i++) {
        UIView *button = objc_getAssociatedObject(page, keys[i]);
        if (button.superview == page && !button.hidden) chrome = CGRectUnion(chrome, button.frame);
    }
    if (CGRectIsNull(chrome)) return chrome;
    UIScrollView *scroll = SGRStretchHeroScrollAbove(header);
    CGFloat scrolled = scroll ? scroll.contentOffset.y + scroll.adjustedContentInset.top : 0;
    return CGRectOffset([page convertRect:chrome toView:header], 0, -scrolled);
}

// Minimum height on PCFFTabLayoutViewController's arranged header item (ElementView wrapping CreativeWorkHeader)
// so the header and tracklist grow and restore together without mutating Spotify's inner stacks.
@interface SGRAlbumHeightRequest : NSObject
@property (nonatomic, weak) UIView *item;
@property (nonatomic, strong) NSLayoutConstraint *constraint;
@property (nonatomic) CGFloat constant;
@end

@implementation SGRAlbumHeightRequest
- (void)clear {
    if (_constraint) {
        _constraint.active = NO;
        _constraint = nil;
    }
    _item = nil;
    _constant = 0;
}
- (void)dealloc {
    [self clear];
}
@end

static char kAlbumHeightRequestKey;

static UIView *arrangedHeaderItem(UIView *header) {
    UIView *item = header.superview;
    UIView *stackView = item.superview;
    if (!item || ![stackView isKindOfClass:UIStackView.class]) return nil;
    UIStackView *stack = (UIStackView *)stackView;
    if (stack.axis != UILayoutConstraintAxisVertical) return nil;
    return [stack.arrangedSubviews containsObject:item] ? item : nil;
}

static BOOL clearHeightRequest(UIView *header) {
    SGRAlbumHeightRequest *request = objc_getAssociatedObject(header, &kAlbumHeightRequestKey);
    if (!request.constraint) return NO;
    UIView *oldItem = request.item;
    [request clear];
    objc_setAssociatedObject(header, &kAlbumHeightRequestKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(header, &kHeaderHeightKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(header, &kHeroHeightKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [oldItem setNeedsLayout];
    [header setNeedsLayout];
    return YES;
}

static NSLayoutConstraint *applyHeightRequest(UIView *header, UIView *item, CGFloat targetHeight) {
    if (!item || targetHeight <= 0) return nil;
    SGRAlbumHeightRequest *request = objc_getAssociatedObject(header, &kAlbumHeightRequestKey);
    if (request && request.item == item && request.constraint.active && fabs(request.constant - targetHeight) <= 0.5)
        return nil;
    if (request && request.item != item) [request clear];
    if (!request) {
        request = [SGRAlbumHeightRequest new];
        objc_setAssociatedObject(header, &kAlbumHeightRequestKey, request, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (!request.constraint) {
        request.item = item;
        request.constraint = [item.heightAnchor constraintGreaterThanOrEqualToConstant:targetHeight];
        // Strictly above DefaultHigh hugging/fit and below Required-1 / Required collapse constraints.
        request.constraint.priority = UILayoutPriorityDefaultHigh + 1;
        request.constant = targetHeight;
        request.constraint.active = YES;
    } else {
        request.constant = targetHeight;
        request.constraint.constant = targetHeight;
        if (!request.constraint.active) request.constraint.active = YES;
    }
    return request.constraint;
}

static CGFloat unreservedHeaderHeight(UIView *header, CGFloat width) {
    if (!header || width < kMinHero) return 0;
    CGSize fitted = [header systemLayoutSizeFittingSize:CGSizeMake(width, UILayoutFittingCompressedSize.height)
        withHorizontalFittingPriority:UILayoutPriorityRequired
        verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
    return isfinite(fitted.height) && fitted.height >= kMinHero ? fitted.height : 0;
}

// Spotify's concealed column still sizes the header unless its bottom constraint makes way for the square.
static void holdHeight(UIView *header, CGFloat height) {
    static char kOwnKey, kOursKey;
    NSLayoutConstraint *ours = objc_getAssociatedObject(header, &kOursKey);
    if (height <= 0) {
        if (!ours.active) return;
        ours.active = NO;
        for (UIView *column in header.subviews) ((NSLayoutConstraint *)objc_getAssociatedObject(column, &kOwnKey)).active = YES;
        return;
    }
    for (NSLayoutConstraint *c in header.constraints) {
        if (c.firstAttribute != NSLayoutAttributeBottom || c.secondAttribute != NSLayoutAttributeBottom || c.secondItem != header) continue;
        objc_setAssociatedObject(c.firstItem, &kOwnKey, c, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        c.active = NO;
        break;
    }
    if (!ours) {
        ours = [header.heightAnchor constraintEqualToConstant:height];
        objc_setAssociatedObject(header, &kOursKey, ours, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (fabs(ours.constant - height) > 0.5) ours.constant = height;
    if (!ours.active) ours.active = YES;
}

static NSLayoutConstraint *albumColumn(UIView *page) {
    static char kHeading, kColumn;
    UIView *host = SGRFindByIdentifier(page, @"Components.UI.TabsSection*", &kHeading).superview;
    if (!host) return nil;
    NSLayoutConstraint *column = objc_getAssociatedObject(host, &kColumn);
    if (column.active) return column;
    for (NSLayoutConstraint *constraint in host.constraints) {
        if ([constraint.firstItem isKindOfClass:UILayoutGuide.class] && constraint.firstAttribute == NSLayoutAttributeWidth &&
            !constraint.secondItem && constraint.constant == SGRHeaderColumn) {
            objc_setAssociatedObject(host, &kColumn, constraint, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            return constraint;
        }
    }
    return nil;
}

static SGRWidePane *applyWide(UIView *page, UIView *header) {
    static char kTab, kList, kContainer;
    BOOL had = [SGRWidePane on:page] != nil;
    if (!had && (!SGRIsWide(page) || !SGSpotifyValidURI(headerURI(header, page), @"album"))) return nil;
    UIView *songs = SGRFindByIdentifier(page, @"CreativeWorkPlatform.Tab", &kTab);
    UIScrollView *list = (id)SGRFindByIdentifier(page, @"PCFFTabLayoutViewController.overlayScrollView", &kList);
    SGRWidePane *pane = [SGRWidePane fit:page songs:songs ? @[songs] : @[] list:list];
    UIScrollView *container = pane ? (id)SGRFindByIdentifier(page, @"PCFFTabLayoutViewController.containerScrollView", &kContainer) : nil;
    if (container.contentOffset.x != 0) container.contentOffset = CGPointMake(0, container.contentOffset.y);
    // Spotify remounts the expanded header on the next scroll after leaving two columns.
    if (had && !pane && list.contentOffset.y > 0) dispatch_async(dispatch_get_main_queue(), ^{
        [page layoutIfNeeded];
        CGPoint original = list.contentOffset;
        list.contentOffset = CGPointMake(original.x, original.y - 1);
        [page layoutIfNeeded];
        list.contentOffset = original;
    });
    UIView *bar = albumBar(page);
    if (pane) maskOut(bar);
    else if (had) {
        bar.layer.mask = nil;
        bar.accessibilityElementsHidden = NO;
    }
    return pane;
}

static void applyHeader(UIView *header, UIView *page) {
    UIView *title = SGRFindByIdentifier(header, @"CreativeWorkPlatform.Components.UI.TitleRow", &kTitleKey);
    CGSize size = header.bounds.size;
    SGRWidePane *pane = applyWide(page, header);
    __weak UIView *weakHeader = header;
    __weak UIView *weakPage = page;
    SGRForgetSideways(header, ^{
        SGRAlbumHero *hero = objc_getAssociatedObject(weakHeader, &kHeroKey);
        hero.square = CGRectZero;
        objc_setAssociatedObject(weakHeader, &kHeroHeightKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(weakHeader, &kHeaderHeightKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    });
    holdHeight(header, pane ? MAX(SGRWideSongsTop(page) - SGRGrid, page.safeAreaInsets.top + 1) :
        title && SGRSideways(header) ? SGRSidewaysHeaderHeight() - aboveHeader(SGRStretchHeroScrollAbove(header), page) : 0);
    if (!title) {
        clearHeightRequest(header);
        SGRAlbumCountdownUpdate(page, nil, nil, nil, nil);
        return;
    }
    SGRArtworkField *field = SGRAlbumField(page);
    [field holdPage:page];
    UIView *bar = applyWash(page);
    NSString *artist, *album;
    NSArray *parts;
    BOOL besideEligible = !pane && SGRCoverBesideEligible(header);
    UIView *headerItem = arrangedHeaderItem(header);
    SGRHeaderInfo *info = applyInfo(header, page, headerItem, &artist, &album, &parts, besideEligible);

    // The picture reaches to where the content's top is at rest, plus the title and the artist. The header at
    // rest is the tallest it has been, so the picture does not change size as the header loads or scrolls.
    SGRAlbumHero *existingHero = objc_getAssociatedObject(header, &kHeroKey);
    UIView *cover = SGRFindByIdentifier(header, @"CreativeWorkPlatform.Components.UI.ArtWorkElement.WithCoverArt", &kCoverKey);
    CGRect room = SGRHeaderRoom(header);
    SGRAlbumHeightRequest *existingRequest = objc_getAssociatedObject(header, &kAlbumHeightRequestKey);
    BOOL local = !cover && [SGRCreativeWorkURI(page) isEqual:@"spotify:local-files"];
    UIView *drawn = objc_getAssociatedObject(header, &kDrawnHostKey);
    if (drawn && ((!local && !info.showActions) || ((SGRDrawnCoverHero *)drawn.subviews.firstObject).show != info.showActions)) {
        [drawn removeFromSuperview];
        objc_setAssociatedObject(header, &kDrawnHostKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        info.alpha = 1;
    }
    if (info.showActions || local) {
        if (existingHero) {
            clearHeightRequest(header);
            [existingHero removeFromSuperview];
            objc_setAssociatedObject(header, &kHeroKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [info clipUnderTopBarFollowing:nil onPage:page hero:nil];
        }
        CGFloat bottom = size.height - SGRHeaderInfoBottom - [info stackedContentHeightForWidth:room.size.width] + SGRHeaderInfoTitleRise;
        if (local) {
            SGRKeepOpaque(header.superview);
            CGFloat pin = info.leading ? 0 : [title convertRect:title.bounds toView:header].origin.y;
            if (fabs(pin - info.pinnedTop) > 0.5) {
                info.pinnedTop = pin;
                [info setNeedsLayout];
            }
            applyDrawnCover(header, page, info, bottom, SGRLocalFilesCover());
        } else if (cover) applyShowCover(header, cover, info, page, bottom);
        [info clipUnderTopBarFollowing:SGRStretchHeroScrollAbove(header) onPage:page hero:nil];
        return;
    }
    BOOL requestActive = existingRequest.constraint.active;
    // Measure header's compressed native height when our request is active so Cover Beside sees live native
    // dimensions without feedback from SGRAlbumHeightRequest (which is installed on headerItem above header).
    CGFloat besideHeight = size.height;
    if (besideEligible && requestActive && cover && size.height >= kMinHero) {
        besideHeight = unreservedHeaderHeight(header, size.width);
    }
    CGRect available = CGRectInset(room, kHeaderSide, 0);
    CGFloat top = cover ? CGRectGetMinY([cover convertRect:cover.bounds toView:header]) : 0;
    available.origin.y = top;
    available.size.height = MAX(0, besideHeight - top - SGRHeaderInfoBottom);
    CGRect beside = [info sgr_coverBesideIn:header available:(!info.leading && cover && besideHeight >= kMinHero) ? available : CGRectZero fitHeight:NO
        direction:page.effectiveUserInterfaceLayoutDirection
        stackedParent:pane ?: header stackedFrame:pane ? info.frame : room
        more:objc_getAssociatedObject(page, &kPinnedMoreKey) download:objc_getAssociatedObject(page, &kPinnedDownloadKey)
        refresh:^{ if (weakHeader && weakPage) applyHeader(weakHeader, weakPage); }];
    if (pane) {
        info.pinnedTop = 0;
        [pane layOut:info];
        if (SGFlag(SGRKeyAlbumGenre, NO)) {
            UIFont *font = SGCategoryCappedFont(UIFontTextStyleFootnote, UIFontWeightSemibold, UIContentSizeCategoryAccessibilityMedium);
            displayAlbumInfo(info, page, album, artist, parts, font, info.bounds.size.width);
        }
        [pane set:albumColumn(page) to:page.bounds.size.width - pane.width];
        beside = pane.cover;
    } else if (info.leading) beside = SGRSidewaysCoverIn(header);
    if (besideEligible && SGFlag(SGRKeyAlbumGenre, NO)) {
        UIFont *preferred = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote compatibleWithTraitCollection:header.traitCollection];
        UIFont *font = info.sgr_coverBeside ? [UIFont systemFontOfSize:preferred.pointSize weight:UIFontWeightSemibold] :
            SGCategoryCappedFont(UIFontTextStyleFootnote, UIFontWeightSemibold, UIContentSizeCategoryAccessibilityMedium);
        CGFloat width = info.sgr_coverBeside ? info.bounds.size.width : SGRHeaderTextWidth(room.size.width);
        displayAlbumInfo(info, page, album, artist, parts, font, width);
    }
    CGFloat artworkAspect = 0;
    // stillAspect must see this pass's placement when returning from Cover Beside.
    existingHero.besideFrame = beside;
    SGRPageStyle selected = cover && (info.leading || CGRectIsEmpty(beside)) ? SGRPageStyleFor(SGRKeyAlbumHeaderStyle) : SGRPageClassic;
    BOOL isAlbum = SGSpotifyValidURI(headerURI(header, page), @"album");
    BOOL disc = !selected && SGHidden(SGRKeyAlbumDisc) && isAlbum &&
        (SGRAlbumDiscStyle() != SGRDiscVinyl || (!info.leading && CGRectIsEmpty(beside)));
    SGRPageStyle style = info.leading ? SGRPageClassic : selected;
    [existingHero configureDisc:disc style:style];
    BOOL stacked = headerItem && cover && CGRectIsEmpty(beside);
    // A square's minimum predates the clip; only a full-bleed reservation can outlive a collapse.
    BOOL reservedBleed = requestActive && existingHero.hasFullBleedLayout;
    BOOL waitingForHeight = stacked && (size.width < kMinHero || (!reservedBleed && size.height < kMinHero));
    if (stacked && !style && !waitingForHeight) {
        artworkAspect = [existingHero reserveMotionAspect] ?: (disc ? 0 : existingHero.stillAspect);
        if (!artworkAspect && !disc && SGRPageFullCover(SGRKeyAlbumFullCover)) artworkAspect = 1.0;
    }
    BOOL fullBleed = artworkAspect > 0;
    BOOL card = isAlbum && cover && !disc && !style && !fullBleed && !info.leading && CGRectIsEmpty(beside) &&
        !SGRPageFullCover(SGRKeyAlbumFullCover);
    CGRect square = CGRectZero;
    if (card) {
        CGFloat width = room.size.width, side = SGRSquareCoverSide(width);
        square = CGRectMake(CGRectGetMidX(room) - side / 2, SGRSquareCoverTop(width), side, side);
    }
    // A KVO-observed Spotify header can resize with the stack without reporting layout to us.
    info.autoresizingMask = fullBleed || card ? UIViewAutoresizingFlexibleHeight : UIViewAutoresizingNone;
    CGFloat stackedContentHeight = [info stackedContentHeightForWidth:room.size.width];
    // Spotify's header grows and shrinks as its Play turns to Pause (issue #25), its title row does not;
    // in full-bleed layout the title sits in the dissolve, at most a page width below the top.
    CGFloat targetPin = (!info.leading && !style && !fullBleed && title.window) ? [title convertRect:title.bounds toView:header].origin.y : 0;
    if (card) targetPin = CGRectGetMaxY(square) + kSquareGap;
    if (fabs(targetPin - info.pinnedTop) > 0.5) {
        info.pinnedTop = targetPin;
        [info setNeedsLayout];
    }

    BOOL requestCleared = NO;
    if (fullBleed || (card && stacked && !waitingForHeight)) {
        CGFloat across = SGRCoverAcross(header).size.width;
        CGFloat titleTop = card ? targetPin : MIN(across, round(across * artworkAspect) + artworkInset(header) - SGRHeaderInfoTitleRise);
        CGFloat targetHeight = titleTop + stackedContentHeight + SGRHeaderInfoBottom;
        waitingForHeight = size.height + 0.5 < targetHeight;
        NSLayoutConstraint *minimum = applyHeightRequest(header, headerItem, targetHeight);
        if (minimum) {
            dispatch_async(dispatch_get_main_queue(), ^{
                UIView *owner = weakPage, *current = weakHeader;
                if (!owner || SGRAlbumPageOf(current) != owner || !minimum.active || minimum.constant != targetHeight) return;
                [owner setNeedsLayout];
                if (waitingForHeight) [owner layoutIfNeeded];
            });
        }
    } else if (!waitingForHeight) {
        requestCleared = clearHeightRequest(header);
    }
    SGRAlbumHeightRequest *activeRequest = objc_getAssociatedObject(header, &kAlbumHeightRequestKey);
    requestActive = activeRequest.constraint.active;
    if (requestActive && waitingForHeight && existingHero.displaysMotion && !field.sgr_readyForPageZoom) {
        // The stack may still be holding the opening height after the queued layout pass.
        __weak NSLayoutConstraint *pending = activeRequest.constraint;
        __weak SGRAlbumHero *weakHero = existingHero;
        field.willRevealPage = ^{
            UIView *owner = weakPage, *current = weakHeader;
            NSLayoutConstraint *minimum = pending;
            if (!owner || SGRAlbumPageOf(current) != owner || !minimum.active ||
                current.bounds.size.height + 0.5 >= minimum.constant || ![weakHero fitPendingMotion]) return;
            applyHeader(current, owner);
            [owner setNeedsLayout];
            [owner layoutIfNeeded];
        };
    }

    SGRHeaderPlacement live = [info stackedPlacementForSize:room.size pinnedTop:info.pinnedTop];
    CGFloat rest = [objc_getAssociatedObject(header, &kHeaderHeightKey) doubleValue];
    if (!requestCleared && cover && size.height >= kMinHero && (!requestActive || rest < kMinHero) && size.height > rest) {
        rest = size.height;
        objc_setAssociatedObject(header, &kHeaderHeightKey, @(rest), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    CGFloat bottom = rest - SGRHeaderInfoBottom - stackedContentHeight + SGRHeaderInfoTitleRise;
    // A pass without Spotify's cover element (the header rebuilding) leaves the hero following no artwork view: the
    // one it followed is retired with the element.
    CGRect styledCover = [info sgr_styleCover:style top:header.window.safeAreaInsets.top + kDiscTop];
    if (style) styledCover.origin.x += room.origin.x;
    if (cover) applyHero(header, cover, bottom, fullBleed ? &live : NULL, disc, style, card ? square : styledCover);
    else [existingHero followCover:nil];
    SGRAlbumHero *hero = objc_getAssociatedObject(header, &kHeroKey);
    hero.besideFrame = beside;
    hero.chrome = pinnedChrome(header, page);
    if (hero.displaysMotion || hero.stillAspect) field.awaitingArtwork = waitingForHeight;
    header.accessibilityElements = pane ? nil : info.sgr_coverBeside ? @[hero, info] : hero.disc ? @[hero, hero.disc, info] : nil;
    // The header scrolls with the page's scroll view, the hero and the info with it. Spotify fades its header
    // element as the page scrolls; over the Music app's layout that left the title, the artist and the row faint
    // under the bar, so the element stays solid and the info is clipped under the bar instead.
    UIScrollView *scroll = pane ? nil : SGRStretchHeroScrollAbove(header);
    SGRKeepOpaque(header.superview);
    hero.navigationBar = bar;
    [info clipUnderTopBarFollowing:scroll onPage:page hero:hero];
    SGRHeroVeil *veil = hero.veil;
    if (veil) {
        [veil followScroll:scroll];
        [veil update];
    }
    [hero playMotionForArtist:artist album:album];
}

static void applyPage(UIView *page) {
    UIView *header = SGRFindByIdentifier(page, @"CreativeWorkPlatform.Components.UI.CreativeWorkHeader", &kHeaderKey);
    if (!header) {
        SGRAlbumCountdownUpdate(page, nil, nil, nil, nil);
        return;
    }
    applyHeader(header, page);
    if ([SGRCreativeWorkURI(page) hasPrefix:@"spotify:show:"]) SGRShowDressPage(page);
    // The header lays itself out again whenever its cover, its artist or its buttons arrive, which the
    // page's own pass does not hear about. It is a plain UIView, so its pass can be watched.
    watch(header, &kHeaderWatchedKey, ^(UIView *view) {
        UIView *owner = SGRAlbumPageOf(view);
        if (owner) applyHeader(view, owner);
    });
    // A rotation can lay the page out before the header, whose own pass goes unheard once Spotify observes it.
    static char kWidthKey;
    NSNumber *was = objc_getAssociatedObject(page, &kWidthKey), *now = @(page.bounds.size.width);
    if ([now isEqual:was]) return;
    objc_setAssociatedObject(page, &kWidthKey, now, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!was && header.bounds.size.width == page.bounds.size.width) return;
    SGRLayOutAgain(page);
}

%hook _TtC28CreativeWorkPlatform_PageKit24CreativeWorkTemplateView
- (void)layoutSubviews {
    %orig;
    applyPage((UIView *)self);
}
- (void)safeAreaInsetsDidChange {
    %orig;
    SGRLayOutAgain((UIView *)self);
}
%end

%hook _TtC28CreativeWorkPlatform_TabsKit27PCFFTabLayoutViewController
- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    static char kList;
    UIView *page = SGRAlbumPageOf(((UIViewController *)self).view);
    UIScrollView *list = [SGRCreativeWorkURI(page) hasPrefix:@"spotify:show:"] ?
        (id)SGRFindByIdentifier(page, @"PCFFTabLayoutViewController.overlayScrollView", &kList) : nil;
    CGFloat y = list.contentOffset.y;
    BOOL rested = list && fabs(y + aboveHeader(list, page)) < 1;
    %orig;
    if (!rested) return;
    [coordinator animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> context) {
        if (list.contentOffset.y != y) return;
        [list setContentOffset:CGPointMake(list.contentOffset.x, -aboveHeader(list, page)) animated:!SGRReduceMotion()];
    }];
}
%end

%hook _TtC19LegacyUI_ECMCoreKit12HeaderLayout
- (void)layoutSubviews {
    %orig;
    UIView *header = (UIView *)self;
    if (![header.accessibilityIdentifier isEqual:kPrereleaseHeaderID]) return;
    followHeaderPrefs(header);
    applyPrerelease(header);
}
%end

// The play button arrives in the page after the row that replaces it has been laid out, so a page opening
// showed Spotify's green disc in the corner until something else laid the page out. Its own pass is where
// it goes, and the class is Spotify's own so nothing else pays for the check.
%hook _TtC28EncoreConsumerMobile_BaseKit14PlayButtonView
- (void)layoutSubviews {
    %orig;
    UIView *button = (UIView *)self;
    if (button.layer.hidden || ![button.accessibilityIdentifier isEqualToString:@"header-play-button"]) return;
    UIView *page = SGRAlbumPageOf(button);
    if (!page || floatingIn(page, @"header-play-button", &kPlayKey) != button) return;
    SGRConcealView(wrapperFor(button, page));
    applyPage(page);
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    SGRequireClasses(@[
        @"_TtC28CreativeWorkPlatform_PageKit24CreativeWorkTemplateView",
        @"_TtC28CreativeWorkPlatform_TabsKit27PCFFTabLayoutViewController",
        @"_TtC19LegacyUI_ECMCoreKit12HeaderLayout",
        @"_TtC28EncoreConsumerMobile_BaseKit14PlayButtonView",
    ]);
}
