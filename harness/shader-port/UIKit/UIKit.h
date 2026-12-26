// Portions adapted from SpyGdev/Clover, commit 3c1fc529d5a4b653ba562360229e7c3407057da1 (GPL-3.0).
// Only the UIKit surface used by the package parser and offscreen renderer.
#import <AppKit/AppKit.h>
@class UIView;
#define UIColor NSColor
#define UIFont NSFont
#define UIFontWeightBold NSFontWeightBold
@interface UIImage : NSObject
@property CGImageRef CGImage;
@end
@implementation UIImage
- (void)dealloc { if (_CGImage) CGImageRelease(_CGImage); }
@end
@interface UIGraphicsImageRendererFormat : NSObject
+ (id)defaultFormat;
@property CGFloat scale;
@end
@implementation UIGraphicsImageRendererFormat
+ (id)defaultFormat { return [self new]; }
@end
@class UIGraphicsImageRendererContext;
@interface UIGraphicsImageRenderer : NSObject
- (instancetype)initWithSize:(CGSize)size format:(id)format;
- (UIImage *)imageWithActions:(void (^)(UIGraphicsImageRendererContext *))block;
@end
@implementation UIGraphicsImageRenderer {
    CGSize _size;
}
- (instancetype)initWithSize:(CGSize)size format:(id)format {
    if ((self = [super init])) _size = size;
    return self;
}
- (UIImage *)imageWithActions:(void (^)(UIGraphicsImageRendererContext *))block {
    CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(NULL,_size.width,_size.height,8,0,rgb,(CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(rgb);
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithCGContext:ctx flipped:NO];
    block(nil);
    [NSGraphicsContext restoreGraphicsState];
    UIImage *result = [UIImage new];
    result.CGImage = CGBitmapContextCreateImage(ctx);
    CGContextRelease(ctx);
    return result;
}
@end
