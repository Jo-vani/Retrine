#pragma once
#import <UIKit/UIKit.h>
#import "SGLocalize.h"

#define SGKeyVisualMode @"spotifyglass.redesign.visualMode"
#define SGKeyModePlayerBackground @"spotifyglass.redesign.visualMode.playerBackground"
// Persisted choice indices. Append new modes before SGModeCount.
typedef NS_ENUM(NSInteger, SGVisualMode) {
    SGModeNormal, SGModeAeroDay, SGModeAeroNight, SGModePixelCity, SGModeBubbles,
    SGModeNightCity, SGModePeriapsis, SGModeDigitalRain, SGModeAurora, SGModeSundown, SGModeCount,
};

SGVisualMode SGCurrentVisualMode(void);
static inline BOOL SGAeroMode(void) {
    SGVisualMode mode = SGCurrentVisualMode();
    return mode == SGModeAeroDay || mode == SGModeAeroNight;
}

static inline CGFloat SGModeSceneOpacity(BOOL contrast) {
    SGVisualMode mode = SGCurrentVisualMode();
    if (mode == SGModeSundown) return contrast ? 0.35 : 0.38;
    if (mode == SGModePeriapsis) return contrast ? 0.38 : 0.39;
    if (contrast) return 0.42;
    switch (mode) {
        case SGModePixelCity: return 0.58;
        case SGModeAurora: return 0.62;
        case SGModeNightCity: return 0.45;
        case SGModeDigitalRain: return 0.46;
        default: return 0.76;
    }
}

static inline NSString *SGModeWallpaperName(SGVisualMode mode) {
    switch (mode) {
        case SGModeAeroDay: return @"Modes/AeroDay.jpg";
        case SGModeAeroNight: return @"Modes/AeroNight.jpg";
        case SGModePixelCity: return @"Modes/PixelCity.jpg";
        case SGModeBubbles: return @"Modes/Bubbles.jpg";
        case SGModeNightCity: return @"Modes/NightCity.jpg";
        case SGModePeriapsis: return @"Modes/Periapsis.jpg";
        case SGModeDigitalRain: return @"Modes/DigitalRain.jpg";
        case SGModeAurora: return @"Modes/Aurora.jpg";
        case SGModeSundown: return @"Modes/Sundown.jpg";
        default: return nil;
    }
}

// Only the active mode enters UIKit's full-size image cache.
static inline UIImage *SGModeWallpaper(void) {
    NSString *name = SGModeWallpaperName(SGCurrentVisualMode());
    if (!name) return nil;
    static NSBundle *bundle;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ bundle = SGResourceBundle(); });
    return bundle ? [UIImage imageNamed:name inBundle:bundle compatibleWithTraitCollection:nil] : nil;
}
