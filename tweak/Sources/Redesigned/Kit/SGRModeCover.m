#import "SGRModeFinish.h"

// One shared, small lighting texture for all sizes of a cover, independent
// of which bitmap the image loader or an animated cover is displaying.
static UIImage *SGRModeReflection(void) {
    static UIImage *texture;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
        format.scale = 1;
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(160, 160) format:format];
        texture = [renderer imageWithActions:^(UIGraphicsImageRendererContext *drawing) {
            CGContextRef ctx = drawing.CGContext;
            if (SGCurrentVisualMode() == SGModeNightCity) {
                SGRNightCityReflection(ctx);
                return;
            }
            if (SGCurrentVisualMode() == SGModePeriapsis) {
                SGRPeriapsisReflection(ctx);
                return;
            }
            if (SGCurrentVisualMode() == SGModeDigitalRain) {
                CGContextSetRGBFillColor(ctx, 0.05, 0.98, 0.39, 0.12);
                for (int y = 0; y < 160; y += 4) CGContextFillRect(ctx, CGRectMake(0, y, 160, 1));
                return;
            }
            if (SGCurrentVisualMode() == SGModeAurora) {
                SGRAuroraReflection(ctx);
                return;
            }
            if (SGCurrentVisualMode() == SGModeSundown) {
                SGRSundownReflection(ctx);
                return;
            }
            if (SGCurrentVisualMode() == SGModePixelCity) {
                CGContextSetGrayFillColor(ctx, 0, 0.20);
                for (int y = 0; y < 160; y += 4)
                    for (int x = y % 8; x < 160; x += 8) CGContextFillRect(ctx, CGRectMake(x, y, 4, 4));
                return;
            }
            BOOL bubble = SGCurrentVisualMode() == SGModeBubbles;
            if (bubble) {
                CGFloat rim[] = {0,0,0,0, 0,0,0,0.34, 0.72,0.94,1,0.56};
                CGFloat stops[] = {0,0.84,1};
                CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
                CGGradientRef glow = CGGradientCreateWithColorComponents(rgb, rim, stops, 3);
                CGPoint center = CGPointMake(80,80);
                CGContextDrawRadialGradient(ctx, glow, center, 38, center, 80, kCGGradientDrawsAfterEndLocation);
                CGGradientRelease(glow);
                CGColorSpaceRelease(rgb);
            }
            CGContextAddEllipseInRect(ctx, bubble ? CGRectMake(19,5,122,68) : CGRectMake(-130,-90,350,163));
            CGContextClip(ctx);
            CGFloat shine[] = {1, bubble ? 0.57 : 0.29, 1, 0.045};
            CGColorSpaceRef gray = CGColorSpaceCreateDeviceGray();
            CGGradientRef gloss = CGGradientCreateWithColorComponents(gray, shine, NULL, 2);
            CGContextDrawLinearGradient(ctx, gloss, CGPointZero, CGPointMake(0,74), 0);
            CGGradientRelease(gloss);
            CGColorSpaceRelease(gray);
        }];
    });
    return texture;
}

static char reflectionKey;

// Keep the original outline on the one layer we already allocate. A recycled
// cell can become a folder, an action, or a rectangular video in the same pass.
@interface SGRModeCoverLayer : CALayer
@property(nonatomic) CGFloat originalRadius;
@property(nonatomic, copy) CALayerCornerCurve originalCurve;
@property(nonatomic) BOOL originalClip;
@property(nonatomic, weak) CALayer *waiting;
@end

@implementation SGRModeCoverLayer
- (void)observeValueForKeyPath:(NSString *)path ofObject:(CALayer *)layer change:(NSDictionary *)change context:(void *)context {
    if (CGRectIsEmpty(layer.bounds)) return;
    [layer removeObserver:self forKeyPath:@"bounds"];
    self.waiting = nil;
    UIView *view = (id)layer.delegate;
    if ([view isKindOfClass:UIView.class] && view.layer == layer) SGRModeFinishCover(view);
}
@end

void SGRModeRemoveReflection(UIView *art) {
    if (!SGCurrentVisualMode() || !art) return;
    SGRModeCoverLayer *shine = objc_getAssociatedObject(art, &reflectionKey);
    if (!shine) return;
    [shine.waiting removeObserver:shine forKeyPath:@"bounds"];
    if (shine.superlayer) {
        CALayer *host = art.layer;
        if (host.cornerRadius == shine.cornerRadius) host.cornerRadius = shine.originalRadius;
        if (host.cornerCurve == shine.cornerCurve) host.cornerCurve = shine.originalCurve;
        if (host.masksToBounds) host.masksToBounds = shine.originalClip;
    }
    [shine removeFromSuperlayer];
    objc_setAssociatedObject(art, &reflectionKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

void SGRModeFinishCover(UIView *art) {
    SGVisualMode mode = SGCurrentVisualMode();
    if (!mode || !art) return;
    SGRModeCoverLayer *shine = objc_getAssociatedObject(art, &reflectionKey);
    CALayer *host = art.layer;
    CGRect bounds = art.bounds;
    CGSize size = bounds.size;
    CGFloat side = MIN(size.width, size.height);
    if (side <= 0) {
        // Only observe an empty slot, and only up to its first real layout.
        if (!shine) {
            shine = [SGRModeCoverLayer layer];
            objc_setAssociatedObject(art, &reflectionKey, shine, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if (!shine.waiting) {
            shine.waiting = host;
            [host addObserver:shine forKeyPath:@"bounds" options:0 context:NULL];
        }
        return;
    }
    if (side < 22 || fabs(size.width - size.height) > MAX(2, side * 0.04)) {
        if (shine) SGRModeRemoveReflection(art);
        return;
    }
    if (shine && shine.superlayer == host && CGRectEqualToRect(shine.frame, bounds) &&
        shine.cornerRadius == host.cornerRadius && shine.cornerCurve == host.cornerCurve && host.masksToBounds) return;
    if (!shine) {
        shine = [SGRModeCoverLayer layer];
        objc_setAssociatedObject(art, &reflectionKey, shine, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (!shine.superlayer) {
        shine.originalRadius = host.cornerRadius;
        shine.originalCurve = host.cornerCurve;
        shine.originalClip = host.masksToBounds;
    }
    BOOL circle = mode == SGModeBubbles || host.cornerRadius >= side/2 - 0.5;
    CGFloat radius = circle ? side/2 : SGRModeCoverRadius(side);
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (host.cornerRadius != radius) host.cornerRadius = radius;
    if (circle && host.cornerCurve != kCACornerCurveCircular) host.cornerCurve = kCACornerCurveCircular;
    if (!host.masksToBounds) host.masksToBounds = YES;
    if (!shine.superlayer) {
        shine.contents = (__bridge id)SGRModeReflection().CGImage;
        shine.zPosition = 1;
        UIColor *rim = [UIColor colorWithWhite:1 alpha:mode == SGModeBubbles ? 0.48 : 0.66];
        if (mode == SGModeAurora) rim = [UIColor colorWithRed:0.63 green:1 blue:0.92 alpha:0.45];
        if (mode == SGModeSundown) rim = [UIColor colorWithRed:1 green:0.714 blue:0.357 alpha:0.68];
        if (mode == SGModeNightCity) rim = [UIColor colorWithRed:0.12 green:0.96 blue:1 alpha:0.72];
        if (mode == SGModePeriapsis) rim = [UIColor colorWithRed:0.918 green:0.86 blue:0.773 alpha:0.62];
        if (mode == SGModeDigitalRain) rim = [UIColor colorWithRed:0.38 green:1 blue:0.57 alpha:0.6];
        shine.borderColor = rim.CGColor;
        if (mode == SGModePixelCity) shine.magnificationFilter = kCAFilterNearest;
        [host addSublayer:shine];
    }
    shine.borderWidth = MIN(side / 72, 1) * (mode == SGModePixelCity ? 1.5 : 0.9);
    shine.frame = bounds;
    shine.cornerCurve = host.cornerCurve;
    shine.cornerRadius = radius;
    [CATransaction commit];
}
