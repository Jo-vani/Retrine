#pragma once
#import <UIKit/UIKit.h>
#import "Settings/SGModPage.h"

static inline NSDictionary *SGRPeriapsisRoles(void) {
    // Keep the ivory ink and champagne accent of the Periapsis cinema card.
    return @{@"canvas":@0x090E17, @"card":@0x192433, @"glass":@0x111B29,
             @"primary":@0xFFFAEC, @"secondary":@0xBFCFDF, @"accent":@0xEADBC5};
}

static inline void SGRPeriapsisGradient(CAGradientLayer *layer, BOOL bar, BOOL selected, BOOL play) {
    BOOL lit = play || selected;
    layer.startPoint = CGPointMake(0.30, 0);
    layer.endPoint = CGPointMake(0.70, 1);
    layer.colors = @[(id)SGColorRGB(play ? 0x755032 : selected ? 0x59463B : bar ? 0x263544 : 0x394659).CGColor,
                     (id)SGColorRGB(lit ? 0x322D32 : 0x111B29).CGColor,
                     (id)SGColorRGB(lit ? 0x263544 : 0x080D18).CGColor];
    layer.borderWidth = 1;
    layer.borderColor = [SGColorRGB(lit ? 0xEADBC5 : 0xBFCFDF) colorWithAlphaComponent:lit ? 0.90 : 0.46].CGColor;
}

static inline void SGRPeriapsisReflection(CGContextRef ctx) {
    // Two fine orbits just inside the corners of the shared cover texture.
    CGContextSaveGState(ctx);
    CGContextTranslateCTM(ctx, 80, 80);
    CGContextRotateCTM(ctx, -0.43);
    CGContextSetRGBStrokeColor(ctx, 1, 0.91, 0.74, 0.24);
    CGContextSetLineWidth(ctx, 1.2);
    CGContextStrokeEllipseInRect(ctx, CGRectMake(-137, -89, 274, 178));
    CGContextSetRGBStrokeColor(ctx, 0.78, 0.87, 1, 0.18);
    CGContextSetLineWidth(ctx, 0.7);
    CGContextStrokeEllipseInRect(ctx, CGRectMake(-139, -93, 278, 186));
    CGContextRestoreGState(ctx);
}
