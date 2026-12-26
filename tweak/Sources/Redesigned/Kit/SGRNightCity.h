#pragma once
#import <UIKit/UIKit.h>
#import "Settings/SGModPage.h"

static inline NSDictionary *SGRNightCityRoles(void) {
    return @{@"canvas":@0x080818, @"card":@0x211635, @"glass":@0x17152D,
             @"primary":@0xFCFAFF, @"secondary":@0xDECDEF, @"accent":@0x39EEFF};
}

static inline void SGRNightCityGradient(CAGradientLayer *layer, BOOL bar, BOOL selected, BOOL play) {
    // Keep the two shopfront colors on opposite sides of the street.
    BOOL lit = play || selected;
    layer.startPoint = CGPointMake(0, 0.3);
    layer.endPoint = CGPointMake(1, 0.7);
    layer.colors = @[(id)SGColorRGB(play ? 0xB41452 : selected ? 0x8E1553 : 0x4A103B).CGColor,
                     (id)SGColorRGB(lit ? 0x451348 : bar ? 0x100E26 : 0x281234).CGColor,
                     (id)SGColorRGB(lit ? 0x182D60 : 0x101832).CGColor,
                     (id)SGColorRGB(selected ? 0x005B79 : 0x093C58).CGColor];
    layer.locations = @[@0, @0.46, @0.52, @1];
    layer.borderColor = [SGColorRGB(play ? 0xFF448B : 0x39EEFF) colorWithAlphaComponent:lit ? 0.95 : 0.55].CGColor;
    layer.borderWidth = lit ? 1.5 : 1;
}

static inline void SGRNightCityReflection(CGContextRef ctx) {
    // Reflected signs along the edges, with a few streaks of rain in the light.
    CGFloat colors[] = {1, 0.03, 0.34, 0.27, 1, 0.03, 0.34, 0, 0, 0.94, 1, 0, 0, 0.94, 1, 0.21};
    CGFloat stops[] = {0, 0.18, 0.82, 1};
    CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
    CGGradientRef light = CGGradientCreateWithColorComponents(rgb, colors, stops, 4);
    CGContextDrawLinearGradient(ctx, light, CGPointZero, CGPointMake(160, 0), 0);
    CGGradientRelease(light);
    CGColorSpaceRelease(rgb);
    CGContextSaveGState(ctx);
    CGContextSetLineWidth(ctx, 1.5);
    CGContextSetRGBStrokeColor(ctx, 1, 0.46, 0.71, 0.53);
    CGContextMoveToPoint(ctx, 13, 0);
    CGContextAddLineToPoint(ctx, 5, 44);
    CGContextMoveToPoint(ctx, 19, 7);
    CGContextAddLineToPoint(ctx, 16, 23);
    CGContextStrokePath(ctx);
    CGContextSetRGBStrokeColor(ctx, 0.5, 1, 1, 0.53);
    CGContextMoveToPoint(ctx, 154, 107);
    CGContextAddLineToPoint(ctx, 145, 160);
    CGContextMoveToPoint(ctx, 142, 135);
    CGContextAddLineToPoint(ctx, 139, 151);
    CGContextStrokePath(ctx);
    CGContextRestoreGState(ctx);
}
