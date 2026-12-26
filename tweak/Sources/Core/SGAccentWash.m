#import "SGAccentWash.h"
#import "SGPrefs.h"
#import "SGUIMode.h"
#import <stdatomic.h>

NSNotificationName const SGAccentWashDidChangeNotification = @"spotifyglass.accent.wash.didChange";

// One switch per literal RGB, shared by both looks and the custom picker.
static NSString *washKey(NSInteger rgb) {
    return [NSString stringWithFormat:SGAccentWashKeyPrefix @"%06lX", (long)rgb];
}

BOOL SGAccentWashEnabled(NSInteger rgb) {
    return rgb >= 0 && rgb <= 0xFFFFFF && SGHidden(washKey(rgb));
}

static CGFloat limit(void) {
    return UIAccessibilityDarkerSystemColorsEnabled() || UIAccessibilityIsReduceTransparencyEnabled() ? 0.06 : 0.16;
}

static UIColor *sample(NSInteger rgb, CGFloat opacity, CGFloat maximum) {
    if (rgb < 0 || opacity <= 0 || !isfinite(opacity)) return nil;
    // Avoid the global UIColor component substitutions for both Spotify greens.
    CGColorRef cg = CGColorCreateSRGB(((rgb >> 16) & 255) / 255.0, ((rgb >> 8) & 255) / 255.0,
                                     (rgb & 255) / 255.0, MIN(opacity, maximum));
    UIColor *color = [UIColor colorWithCGColor:cg];
    CGColorRelease(cg);
    return color;
}

UIColor *SGAccentWashForRGB(NSInteger rgb, CGFloat opacity) {
    return SGAccentWashEnabled(rgb) ? sample(rgb, opacity, limit()) : nil;
}

static NSInteger activeRGB = -1;
static CGFloat ceiling;

NSInteger SGAccentWashRGB(BOOL redesign) {
    NSInteger rgb = SGInt(redesign ? SGRKeyAccent : SGKeyAccent, redesign ? SGRDefaultAccent : -1);
    return rgb >= 0 && rgb <= 0xFFFFFF ? rgb : SGSpotifyGreen;
}

static void readSelection(void) {
    NSInteger rgb = SGAccentWashRGB(SGRedesignedUI());
    activeRGB = SGAccentWashEnabled(rgb) ? rgb : -1;
    ceiling = limit();
}

// Defaults can arrive on any thread, including unrelated bursts of writes during playback.
// Read once on the next main turn and only refresh views when their tint actually changes.
static void observe(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        readSelection();
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        for (NSString *name in @[NSUserDefaultsDidChangeNotification, UIApplicationDidBecomeActiveNotification,
                                 UIAccessibilityDarkerSystemColorsStatusDidChangeNotification,
                                 UIAccessibilityReduceTransparencyStatusDidChangeNotification]) {
            [center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
                static atomic_bool pending;
                if (atomic_exchange(&pending, true)) return;
                dispatch_async(dispatch_get_main_queue(), ^{
                    atomic_store(&pending, false);
                    SGRefreshAccentWash();
                });
            }];
        }
    });
}

void SGRefreshAccentWash(void) {
    observe();
    NSInteger previous = activeRGB;
    CGFloat oldCeiling = ceiling;
    readSelection();
    if (activeRGB != previous || (activeRGB >= 0 && ceiling != oldCeiling))
        [NSNotificationCenter.defaultCenter postNotificationName:SGAccentWashDidChangeNotification object:nil];
}

void SGSetAccentWashEnabled(NSInteger rgb, BOOL enabled) {
    if (rgb < 0 || rgb > 0xFFFFFF) return;
    observe();
    SGSetEnabled(washKey(rgb), enabled);
    SGRefreshAccentWash();
}

UIColor *SGAccentWash(CGFloat opacity) {
    observe();
    return sample(activeRGB, opacity, ceiling);
}
