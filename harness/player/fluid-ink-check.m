#import <Metal/Metal.h>
#import "Redesigned/Kit/SGRFluid.h"
#import "Redesigned/Kit/SGRFluidGPU.h"
#import "Shared/Player/SGMusicSpectrum.h"
#import "../harness-fail.h"

NSInteger SGInt(NSString *key, NSInteger fallback) { return fallback; }
void SGSetInt(NSString *key, NSInteger value) {}
BOOL SGFlag(NSString *key, BOOL fallback) { return fallback; }
BOOL SGEnabled(NSString *key) { return SGFlag(key, YES); }
UIColor *SGRAccentColor(void) { return UIColor.greenColor; }
CFTimeInterval SGPlayerRenderHoldEnds(void) { return 0; }
void SGRObservePlayerTransition(id owner, void (^changed)(id)) {}
BOOL SGRArtworkAppIsActive(void) { return YES; }
void SGMusicSpectrumAddReader(void) {}
void SGMusicSpectrumRemoveReader(void) {}
uint64_t SGMusicSpectrumReadings(void) { return 0; }
BOOL SGMusicSpectrumReading(uint64_t index, float levels[3]) { return NO; }
BOOL SGRProbeNoCommandBuffer(CAMetalLayer *layer) { return NO; }
BOOL SGRProbeDestination(CAMetalLayer *layer, void (^present)(BOOL)) { return NO; }
BOOL SGRProbeFailUprightCover(UIImage *image) { return NO; }
BOOL SGRProbeHoldPreparation(UIImage *image, dispatch_block_t publish) { return NO; }
void SGRProbeLightBlur(UIImage *image) {}
void SGRProbeFluidPreparation(SGRFluidLayer *layer) {}

static id<MTLBuffer> frame;
static NSUInteger stride;
void SGRProbeFluidFrame(CAMetalLayer *layer, id<CAMetalDrawable> drawable, id<MTLCommandBuffer> command) {
    id<MTLTexture> t = drawable.texture;
    stride = (t.width * 4 + 255) & ~255UL;
    frame = [t.device newBufferWithLength:stride * t.height options:MTLResourceStorageModeShared];
    id<MTLBlitCommandEncoder> copy = [command blitCommandEncoder];
    [copy copyFromTexture:t sourceSlice:0 sourceLevel:0 sourceOrigin:MTLOriginMake(0, 0, 0)
               sourceSize:MTLSizeMake(t.width, t.height, 1) toBuffer:frame destinationOffset:0
    destinationBytesPerRow:stride destinationBytesPerImage:stride * t.height];
    [copy endEncoding];
}

static void compare(const uint8_t *rgba, const uint8_t *bgra, NSUInteger rowBytes, CGRect crop) {
    HARNESS_CHECK(rgba && bgra);
    double worst = 0, darkest = 1, brightest = 0;
    for (int y = 0; y < kInkRows; y++) for (int x = 0; x < kInkColumns; x++) {
        double left = crop.origin.x + x * crop.size.width / kInkColumns;
        double right = crop.origin.x + (x + 1) * crop.size.width / kInkColumns;
        double top = crop.origin.y + y * crop.size.height / kInkRows;
        double bottom = crop.origin.y + (y + 1) * crop.size.height / kInkRows;
        double mean[3] = {0};
        for (int j = floor(top); j < bottom; j++) for (int i = floor(left); i < right; i++) {
            double area = (MIN(right, i + 1) - MAX(left, i)) * (MIN(bottom, j + 1) - MAX(top, j));
            for (int c = 0; c < 3; c++) mean[c] += area * bgra[j * rowBytes + 4 * i + 2 - c];
        }
        double delta[3];
        for (int c = 0; c < 3; c++) {
            mean[c] /= (right - left) * (bottom - top) * 255;
            delta[c] = rgba[4 * (y * kInkColumns + x) + c] / 255.0 - mean[c];
            worst = MAX(worst, fabs(delta[c]));
        }
        worst = MAX(worst, fabs(.299 * delta[0] + .587 * delta[1] + .114 * delta[2]));
        darkest = MIN(darkest, mean[1]);
        brightest = MAX(brightest, mean[1]);
    }
    HARNESS_CHECK(brightest - darkest > .2);
    if (worst > .02) HARNESS_FAIL(@"%@ maximum channel/luma error %.5f", NSStringFromCGRect(crop), worst);
    printf("PASS: Smooth minimum blur %s area average, maximum channel/luma error %.5f\n",
           NSStringFromCGRect(crop).UTF8String, worst);
}

@interface FluidInkApp : UIResponder <UIWindowSceneDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation FluidInkApp
- (void)sceneDidBecomeActive:(UIScene *)scene {
    if (self.window) return;
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window.frame = CGRectMake(0, 0, 390, 844);
    self.window.rootViewController = [UIViewController new];
    [self.window makeKeyAndVisible];
    SGRFluidGPULayer *gpu = [SGRFluidGPULayer layer];
    gpu.framebufferOnly = NO;
    SGRFluidLimits limits = SGRFluidLimitsOf(SGRFluidBlur);
    gpu.blur = (float)limits.least / limits.standard;
    [self.window.rootViewController.view.layer addSublayer:gpu];
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat new];
    format.scale = 1;
    UIImage *cover = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(1182, 1182) format:format]
        imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [UIColor.blackColor setFill];
            UIRectFill(CGRectMake(0, 0, 1182, 1182));
            [UIColor.greenColor setFill];
            for (int x = 0; x < 1182; x += 72) UIRectFill(CGRectMake(x, 0, 24, 1182));
        }];
    gpu.frame = CGRectMake(-13, -200, 432, 1664);
    gpu.visibleRect = CGRectMake(13, 200, 390, 844);
    __weak SGRFluidGPULayer *weakGPU = gpu;
    gpu.drawn = ^{
        SGRFluidGPULayer *layer = weakGPU;
        CGRect crop = layer.visibleRect;
        id<MTLBuffer> display = frame;
        NSUInteger rowBytes = stride;
        BOOL accepted = [layer sgr_readInkInRect:crop completion:^(const uint8_t *pixels) {
            compare(pixels, display.contents, rowBytes, crop);
            if (layer.moving) exit(0);
            layer.frame = CGRectMake(-27, -93, 480, 1280);
            layer.visibleRect = CGRectMake(27, 93, 428, 926);
            [layer setValue:@1 forKey:@"settle"];
            layer.moving = YES;
            [layer setCover:cover.CGImage animated:NO];
        }];
        HARNESS_CHECK(accepted);
    };
    [gpu setCover:cover.CGImage animated:NO];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 30 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        HARNESS_FAIL(@"Smooth ink completion not delivered");
    });
}
@end

int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, nil); }
}
