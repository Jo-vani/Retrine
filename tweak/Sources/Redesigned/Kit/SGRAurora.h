#pragma once
#import <UIKit/UIKit.h>
#import "Settings/SGModPage.h"

static inline NSDictionary *SGRAuroraRoles(void) {
    return @{@"canvas":@0x080F28, @"card":@0x172747, @"glass":@0x111F40,
             @"primary":@0xF4FCFF, @"secondary":@0xC2D6F4, @"accent":@0x79F1D2};
}

static inline void SGRAuroraGradient(CAGradientLayer *layer, BOOL bar, BOOL selected, BOOL play) {
    NSInteger left, middle, right;
    if (bar) {
        left = 0x20204B; middle = 0x0E2240; right = 0x103A45;
    } else if (selected) {
        left = 0x4B408C; middle = 0x255380; right = 0x10645D;
    } else if (play) {
        left = 0x126558; middle = 0x145E78; right = 0x524594;
    } else {
        left = 0x25355E; middle = 0x182849; right = 0x332C60;
    }
    layer.startPoint = CGPointMake(0, 0.25);
    layer.endPoint = CGPointMake(1, 0.75);
    layer.colors = @[(id)SGColorRGB(left).CGColor, (id)SGColorRGB(middle).CGColor, (id)SGColorRGB(right).CGColor];
    layer.borderColor = [SGColorRGB(0xA0FFEA) colorWithAlphaComponent:play || selected ? 0.78 : 0.36].CGColor;
    layer.borderWidth = 1;
}

// Two ribbons in the shared cover texture leave the middle of the artwork clear.
static inline void SGRAuroraReflection(CGContextRef ctx) {
    CGFloat colors[] = {0.46, 1, 0.86, 0.24, 0.49, 0.74, 1, 0.08, 0.7, 0.61, 1, 0.18};
    CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
    CGGradientRef light = CGGradientCreateWithColorComponents(rgb, colors, NULL, 3);
    CGContextSaveGState(ctx);
    CGContextMoveToPoint(ctx, 0, 20);
    CGContextAddCurveToPoint(ctx, 43, 53, 78, -8, 160, 10);
    CGContextAddCurveToPoint(ctx, 97, 8, 46, 73, 0, 34);
    CGContextClosePath(ctx);
    CGContextMoveToPoint(ctx, 0, 159);
    CGContextAddCurveToPoint(ctx, 63, 125, 96, 168, 160, 115);
    CGContextAddCurveToPoint(ctx, 120, 171, 51, 141, 0, 159);
    CGContextClosePath(ctx);
    CGContextClip(ctx);
    CGContextDrawLinearGradient(ctx, light, CGPointZero, CGPointMake(160, 0), 0);
    CGContextRestoreGState(ctx);
    CGGradientRelease(light);
    CGColorSpaceRelease(rgb);
}
