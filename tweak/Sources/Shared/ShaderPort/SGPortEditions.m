#import "SGPortEditions.h"

BOOL SGPortIsEdition(NSString *layout) {
    return [layout isEqual:@"Messages"] || [layout isEqual:@"Newspaper"] || [layout isEqual:@"Duotone"];
}

CGImageRef SGPortPrintSleeve(CGImageRef image, BOOL news) {
    if (!image) return NULL;
    size_t side = news ? 280 : 356;
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef ctx = CGBitmapContextCreate(NULL, side, side, 8, side * 4, space,
        kCGBitmapByteOrder32Big | (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if (!ctx) return CGImageRetain(image);
    CGContextSetRGBFillColor(ctx, 0, 0, 0, 1);
    CGContextFillRect(ctx, CGRectMake(0,0,side,side));
    CGContextSetInterpolationQuality(ctx, kCGInterpolationHigh);
    CGContextDrawImage(ctx, CGRectMake(0,0,side,side), image);
    uint8_t *pixels = CGBitmapContextGetData(ctx);
    static const uint8_t screen[4][4] = {{0, 8, 2, 10}, {12, 4, 14, 6}, {3, 11, 1, 9}, {15, 7, 13, 5}};
    for (size_t y = 0; y < side; ++y) {
        for (size_t x = 0; x < side; ++x) {
            uint8_t *p = pixels + 4 * (y * side + x);
            int luma = (54 * p[0] + 183 * p[1] + 19 * p[2]) >> 8;
            int grain = news ? 4 * screen[y % 4][x % 4] - 30 : 0;
            int k = (luma * 295 >> 8) + grain - 14;
            k = MAX(0, MIN(k, 255));
            p[0] = news ? 34 + k * 206 / 255 : 23 + k * 232 / 255;
            p[1] = news ? 29 + k * 198 / 255 : 16 + k * 103 / 255;
            p[2] = news ? 25 + k * 176 / 255 : 57 + k * 20 / 255;
        }
    }
    CGImageRef printed = CGBitmapContextCreateImage(ctx);
    CGContextRelease(ctx);
    return printed;
}
