#pragma once
#import <UIKit/UIKit.h>
#import "Settings/SGModPage.h"

static inline NSDictionary *SGRSundownRoles(void) {
    return @{@"canvas":@0x201125, @"card":@0x422038, @"glass":@0x371B32,
             @"primary":@0xFFF7E9, @"secondary":@0xF6C9BB, @"accent":@0xFFB65B};
}

static inline void SGRSundownGradient(CAGradientLayer *layer, BOOL bar, BOOL selected, BOOL play) {
    // Keep the stepped horizon below the controls, with a brighter rim on the active surfaces.
    NSInteger sky = play ? 0xAB3E3D : selected ? 0x973443 : bar ? 0x422038 : 0x61354B;
    NSInteger ridge = play ? 0x833146 : selected ? 0x70283E : bar ? 0x30182E : 0x422038;
    layer.colors = @[(id)SGColorRGB(sky).CGColor, (id)SGColorRGB(ridge).CGColor,
                     (id)SGColorRGB(play || selected ? 0x5E2C42 : 0x201125).CGColor];
    layer.locations = @[@0, @0.78, @0.79];
    layer.borderWidth = 1;
    layer.borderColor = [SGColorRGB(0xFFB65B) colorWithAlphaComponent:play || selected ? 0.92 : 0.48].CGColor;
}

static inline void SGRSundownReflection(CGContextRef ctx) {
    // A sliver of the striped sun on the cached 160 pt cover texture.
    CGContextSaveGState(ctx);
    CGContextAddEllipseInRect(ctx, CGRectMake(-38, -49, 90, 90));
    CGContextClip(ctx);
    CGContextSetRGBFillColor(ctx, 1, 0.82, 0.54, 0.13);
    CGContextFillRect(ctx, CGRectMake(0, 0, 52, 20));
    for (int y = 22; y < 41; y += 7) {
        CGContextFillRect(ctx, CGRectMake(0, y, 52, 4));
    }
    CGContextRestoreGState(ctx);
}
