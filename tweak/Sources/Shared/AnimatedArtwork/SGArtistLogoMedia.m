#import "SGArtistLogoMedia.h"
#import <ImageIO/ImageIO.h>
#import <Vision/Vision.h>
#import <CoreImage/CoreImage.h>
#import <fcntl.h>
#import <sys/stat.h>
#import <unistd.h>

enum { maxInputBytes = 32 * 1024 * 1024, maxInputPixels = 16 * 1024 * 1024, maxInputSide = 32768,
       masterWidth = 1200, masterHeight = 400 };

static NSError *problem(NSInteger code) { return [NSError errorWithDomain:NSCocoaErrorDomain code:code userInfo:nil]; }
static NSError *systemError(void) { return [NSError errorWithDomain:NSPOSIXErrorDomain code:errno userInfo:nil]; }
static NSError *fileBudget(struct stat st) {
    if (!S_ISREG(st.st_mode) || st.st_size <= 0) return problem(NSFileReadCorruptFileError);
    return st.st_size <= maxInputBytes ? nil : problem(NSFileReadTooLargeError);
}

NSURL *SGArtistLogoCopyProviderFile(NSURL *source, NSProgress *progress, NSError **error) {
    NSError *reason = nil;
    int input = -1, output = -1;
    NSURL *copy = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString]];
    if (!source.isFileURL) reason = problem(NSFileReadUnsupportedSchemeError);
    else if ((input = open(source.fileSystemRepresentation, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)) < 0) reason = systemError();
    struct stat st;
    if (!reason) reason = fstat(input, &st) ? systemError() : fileBudget(st);
    if (!reason && (output = open(copy.fileSystemRepresentation, O_CREAT | O_EXCL | O_WRONLY | O_CLOEXEC, 0600)) < 0) reason = systemError();
    uint8_t buf[64 * 1024];
    size_t total = 0;
    while (!reason) {
        if (progress.cancelled) { reason = problem(NSUserCancelledError); break; }
        ssize_t n = read(input, buf, sizeof(buf));
        if (n < 0) { reason = systemError(); break; }
        if (!n) break;
        if ((total += n) > maxInputBytes) { reason = problem(NSFileReadTooLargeError); break; }
        for (ssize_t pos = 0; pos < n;) {
            ssize_t written = write(output, buf + pos, n - pos);
            if (written < 0) { reason = systemError(); break; }
            pos += written;
        }
    }
    if (input >= 0) close(input);
    if (output >= 0) {
        if (close(output) && !reason) reason = systemError();
        if (reason) unlink(copy.fileSystemRepresentation);
    }
    if (error) *error = reason;
    return reason ? nil : copy;
}

@interface SGLogoReadCoordinator : NSFileCoordinator
@end
@implementation SGLogoReadCoordinator
- (void)observeValueForKeyPath:(NSString *)key ofObject:(NSProgress *)progress change:(NSDictionary *)change context:(void *)context {
    if (progress.cancelled) [self cancel];
}
@end

NSURL *SGArtistLogoCopyScopedFile(NSURL *source, NSProgress *progress, NSError **error) {
    BOOL scoped = [source startAccessingSecurityScopedResource];
    SGLogoReadCoordinator *coordinator = [[SGLogoReadCoordinator alloc] initWithFilePresenter:nil];
    [progress addObserver:coordinator forKeyPath:@"cancelled" options:NSKeyValueObservingOptionInitial context:NULL];
    __block NSURL *copy = nil;
    __block NSError *copyError = nil;
    NSError *coordError = nil;
    if (!progress.cancelled) [coordinator coordinateReadingItemAtURL:source options:NSFileCoordinatorReadingWithoutChanges
        error:&coordError byAccessor:^(NSURL *newURL) { copy = SGArtistLogoCopyProviderFile(newURL, progress, &copyError); }];
    [progress removeObserver:coordinator forKeyPath:@"cancelled"];
    if (scoped) [source stopAccessingSecurityScopedResource];
    if (!copy && error) *error = progress.cancelled ? problem(NSUserCancelledError) : coordError ?: copyError;
    return copy;
}

static BOOL inspectRaster(CGImageSourceRef src, BOOL master, CGSize *size, NSError **error) {
    NSString *type = src ? (__bridge NSString *)CGImageSourceGetType(src) : nil;
    NSArray *types = @[@"public.png", @"public.jpeg", @"com.compuserve.gif", @"org.webmproject.webp",
                       @"public.heic", @"public.heif", @"public.heics", @"public.heifs", @"public.tiff"];
    if (type && (master ? [type isEqual:@"public.png"] && CGImageSourceGetCount(src) == 1 : [types containsObject:type])) {
        NSDictionary *props = CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(src, 0, NULL));
        uint64_t w = [props[(id)kCGImagePropertyPixelWidth] unsignedLongLongValue];
        uint64_t h = [props[(id)kCGImagePropertyPixelHeight] unsignedLongLongValue];
        NSInteger orientation = [props[(id)kCGImagePropertyOrientation] integerValue];
        if (w && h && w <= maxInputSide && h <= maxInputSide && w <= maxInputPixels / h &&
            (!master || (w <= masterWidth && h <= masterHeight && orientation <= 1))) {
            *size = orientation >= 5 && orientation <= 8 ? CGSizeMake(h, w) : CGSizeMake(w, h);
            return YES;
        }
        if (error) *error = problem(NSFileReadTooLargeError);
    } else if (error) *error = problem(NSFileReadCorruptFileError);
    return NO;
}

static UIImage *decodeMaster(NSData *data, NSError **error) {
    CGSize size;
    __attribute__((objc_precise_lifetime)) id handle = CFBridgingRelease(CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL));
    CGImageSourceRef src = (__bridge CGImageSourceRef)handle;
    if (!inspectRaster(src, YES, &size, error)) return nil;
    NSDictionary *decode = @{(id)kCGImageSourceShouldCacheImmediately:@YES};
    CGImageRef image = CGImageSourceCreateImageAtIndex(src, 0, (__bridge CFDictionaryRef)decode);
    UIImage *result = image && CGImageSourceGetStatusAtIndex(src, 0) == kCGImageStatusComplete &&
        CGImageGetWidth(image) == size.width && CGImageGetHeight(image) == size.height &&
        CGImageGetBitsPerComponent(image) == 8 ? [UIImage imageWithCGImage:image] : nil;
    CGImageRelease(image);
    if (!result && error) *error = problem(NSFileReadCorruptFileError);
    return result;
}

static CGRect inkBounds(CGContextRef ctx) {
    size_t w = CGBitmapContextGetWidth(ctx), h = CGBitmapContextGetHeight(ctx);
    const uint8_t *pixels = CGBitmapContextGetData(ctx);
    size_t x0 = w, x1 = 0, y0 = h, y1 = 0;
    for (size_t y = 0; y < h; y++) for (size_t x = 0; x < w; x++) {
        if (!pixels[(y*w + x)*4 + 3]) continue;
        x0 = MIN(x0,x); x1 = MAX(x1,x+1); y0 = MIN(y0,y); y1 = MAX(y1,y+1);
    }
    return x1 ? CGRectMake((CGFloat)x0/w, (CGFloat)y0/h, (CGFloat)(x1-x0)/w, (CGFloat)(y1-y0)/h) : CGRectZero;
}

UIImage *SGArtistLogoFromFanart(NSData *png) {
    if (!png.length || png.length > 4 * 1024 * 1024) return nil;
    UIImage *image = decodeMaster(png, NULL);
    if (!image) return nil;
    size_t w = CGImageGetWidth(image.CGImage), h = CGImageGetHeight(image.CGImage);
    CGColorSpaceRef rgb = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef ctx = CGBitmapContextCreate(NULL, w, h, 8, w * 4, rgb,
        kCGBitmapByteOrder32Big | (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(rgb);
    if (!ctx) return nil;
    CGContextDrawImage(ctx, CGRectMake(0,0,w,h), image.CGImage);
    CGRect ink = inkBounds(ctx);
    CGContextRelease(ctx);
    if (CGRectIsEmpty(ink)) return nil;
    CGImageRef crop = CGImageCreateWithImageInRect(image.CGImage,
        CGRectMake(round(ink.origin.x*w), round(ink.origin.y*h), round(ink.size.width*w), round(ink.size.height*h)));
    UIImage *logo = crop ? [UIImage imageWithCGImage:crop] : nil;
    CGImageRelease(crop);
    return logo;
}

CGRect SGArtistLogoMeasureInk(UIImage *image) {
    if (!image.CGImage) return CGRectZero;
    size_t w = CGImageGetWidth(image.CGImage), h = CGImageGetHeight(image.CGImage);
    CGColorSpaceRef rgb = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef ctx = CGBitmapContextCreate(NULL, w, h, 8, w * 4, rgb, kCGBitmapByteOrder32Big | (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(rgb);
    if (!ctx) return CGRectZero;
    CGContextDrawImage(ctx, CGRectMake(0,0,w,h), image.CGImage);
    CGRect ink = inkBounds(ctx);
    CGContextRelease(ctx);
    return ink;
}

static NSData *normalize(NSURL *file, NSProgress *progress, CGRect *trim, NSError **error) {
    CGSize size;
    struct stat st;
    NSError *reason = !file.isFileURL ? problem(NSFileReadUnsupportedSchemeError) :
        lstat(file.fileSystemRepresentation, &st) ? systemError() : fileBudget(st);
    if (reason) { *error = reason; return nil; }
    NSDictionary *openOptions = @{(id)kCGImageSourceShouldCache:@NO};
    __attribute__((objc_precise_lifetime)) id handle = CFBridgingRelease(CGImageSourceCreateWithURL((__bridge CFURLRef)file, (__bridge CFDictionaryRef)openOptions));
    CGImageSourceRef src = (__bridge CGImageSourceRef)handle;
    if (!inspectRaster(src, NO, &size, error)) return nil;
    CGFloat scale = MIN(1, MIN(masterWidth / size.width, masterHeight / size.height));
    size_t w = MAX(1, lround(size.width * scale)), h = MAX(1, lround(size.height * scale));
    NSDictionary *options = @{(id)kCGImageSourceCreateThumbnailFromImageAlways:@YES,
        (id)kCGImageSourceCreateThumbnailWithTransform:@YES, (id)kCGImageSourceThumbnailMaxPixelSize:@(MAX(w,h))};
    CGImageRef thumb = CGImageSourceCreateThumbnailAtIndex(src, 0, (__bridge CFDictionaryRef)options);
    CGContextRef ctx = NULL;
    if (thumb && CGImageSourceGetStatusAtIndex(src, 0) == kCGImageStatusComplete && !progress.cancelled) {
        CGColorSpaceRef rgb = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
        ctx = CGBitmapContextCreate(NULL, w, h, 8, w * 4, rgb, kCGBitmapByteOrder32Big | (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
        CGColorSpaceRelease(rgb);
        if (ctx) CGContextDrawImage(ctx, CGRectMake(0, 0, w, h), thumb);
    }
    CGImageRelease(thumb);
    if (!ctx) return nil;
    *trim = inkBounds(ctx);
    CGImageRef image = !CGRectIsEmpty(*trim) && !progress.cancelled ? CGBitmapContextCreateImage(ctx) : NULL;
    CGContextRelease(ctx);
    if (!image) return nil;
    NSMutableData *png = [NSMutableData data];
    CGImageDestinationRef dst = CGImageDestinationCreateWithData((__bridge CFMutableDataRef)png, CFSTR("public.png"), 1, NULL);
    if (dst) CGImageDestinationAddImage(dst, image, NULL);
    CGImageRelease(image);
    BOOL ok = dst && CGImageDestinationFinalize(dst);
    if (dst) CFRelease(dst);
    return ok ? png.copy : nil;
}

void SGArtistLogoPerformMedia(dispatch_block_t work) {
    static dispatch_queue_t decoder;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ decoder = dispatch_queue_create("app.retrine.artistLogo.decoder", DISPATCH_QUEUE_SERIAL); });
    dispatch_async(decoder, work);
}

UIImage *SGArtistLogoReadMaster(int fd, NSData *expected, NSError **error) {
    struct stat st;
    NSError *reason = fstat(fd, &st) ? systemError() : fileBudget(st);
    NSMutableData *data = reason ? nil : [NSMutableData dataWithLength:st.st_size];
    for (size_t pos = 0; pos < data.length;) {
        ssize_t n = read(fd, (uint8_t *)data.mutableBytes + pos, data.length - pos);
        if (n <= 0) { reason = n ? systemError() : problem(NSFileReadCorruptFileError); break; }
        pos += n;
    }
    if (close(fd) && !reason) reason = systemError();
    if (!reason && expected && ![data isEqualToData:expected]) reason = problem(NSFileReadCorruptFileError);
    if (reason) { if (error) *error = reason; return nil; }
    return decodeMaster(data, error);
}

UIImage *SGArtistLogoForeground(UIImage *master, CGRect *ink) {
    if (@available(iOS 17.0, *)) {
        VNImageRequestHandler *handler = [[VNImageRequestHandler alloc] initWithCGImage:master.CGImage options:@{}];
        VNGenerateForegroundInstanceMaskRequest *request = [VNGenerateForegroundInstanceMaskRequest new];
        if (![handler performRequests:@[request] error:nil]) return master;
        VNInstanceMaskObservation *mask = request.results.firstObject;
        if (!mask.allInstances.count) return master;
        CVPixelBufferRef buffer = [mask generateMaskedImageOfInstances:mask.allInstances fromRequestHandler:handler
            croppedToInstancesExtent:NO error:nil];
        if (!buffer) return master;
        CIImage *ci = [CIImage imageWithCVPixelBuffer:buffer];
        CVPixelBufferRelease(buffer);
        CGImageRef cut = [[CIContext contextWithOptions:nil] createCGImage:ci fromRect:ci.extent];
        if (!cut) return master;
        size_t w = CGImageGetWidth(master.CGImage), h = CGImageGetHeight(master.CGImage);
        CGColorSpaceRef rgb = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
        CGContextRef ctx = CGBitmapContextCreate(NULL, w, h, 8, w*4, rgb, kCGBitmapByteOrder32Big | (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
        CGColorSpaceRelease(rgb);
        if (ctx) {
            CGContextDrawImage(ctx, CGRectMake(0,0,w,h), cut);
            CGRect bounds = inkBounds(ctx);
            CGContextRelease(ctx);
            if (!CGRectIsEmpty(bounds)) {
                *ink = bounds;
                master = [UIImage imageWithCGImage:cut];
            }
        }
        CGImageRelease(cut);
    }
    return master;
}

NSProgress *SGArtistLogoPreviewForeground(UIImage *master, CGRect ink, void (^done)(UIImage *, CGRect)) {
    NSProgress *selection = [NSProgress progressWithTotalUnitCount:-1];
    SGArtistLogoPerformMedia(^{
        if (selection.cancelled) return;
        CGRect bounds = ink;
        UIImage *result = SGArtistLogoForeground(master, &bounds);
        dispatch_async(dispatch_get_main_queue(), ^{ if (!selection.cancelled) done(result, bounds); });
    });
    return selection;
}

void SGArtistLogoNormalize(NSURL *source, NSProgress *progress, void (^done)(NSData *, CGRect, NSError *)) {
    SGArtistLogoPerformMedia(^{
        CGRect trim = CGRectZero;
        NSError *error = nil;
        NSData *png = !progress.cancelled ? normalize(source, progress, &trim, &error) : nil;
        if (progress.cancelled) { done(nil, CGRectZero, problem(NSUserCancelledError)); return; }
        done(png, trim, png ? nil : error ?: problem(NSFileReadCorruptFileError));
    });
}
