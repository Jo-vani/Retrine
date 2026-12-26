#import "Core/SGCore.h"
#import "SGRTokens.h"
#import "SGRAccent.h"
#import "SGRMotionBudget.h"
#import "Core/SGPowerMode.h"
#import "Redesigned/Theme/SGRTheme.h"

SGRThemePalette *(*SGRThemeForView)(UIView *);
void (*SGRThemeStyle)(UIView *, UIColor *, UIColor *);
void (*SGRBindThemeTrackTitle)(UILabel *);
void (*SGRThemeHeaderCoverageChanged)(UIView *);
static SGRThemePalette *theme;
static NSDictionary<NSString *, SGRThemePalette *> *palettes;
atomic_bool SGRThemeActive;

void SGRSetTokenTheme(NSDictionary<NSString *, SGRThemePalette *> *next) {
    palettes = next;
    theme = next[@""];
    atomic_store_explicit(&SGRThemeActive, theme != nil, memory_order_relaxed);
}

SGRThemePalette *SGRThemeForPage(NSString *page) {
    return (page ? palettes[page] : nil) ?: theme;
}

// Background palette extraction must never pick up a previously displayed theme's neutral field.
static inline BOOL useTheme(void) {
    return SGRThemeEnabled() && NSThread.isMainThread;
}

const CGFloat SGRSideMargin = 16;
const CGFloat SGRGrid = 8;
const CGFloat SGRRadiusArtwork = 12;
const CGFloat SGRRadiusCard = 16;
const CGFloat SGRRadiusCover = 8;
const CGFloat SGRRadiusHeaderCover = 10;
const CGFloat SGRRadiusThumb = 6;
const CGFloat SGRGlassCircleSize = 44;
const CGFloat SGRActionHeight = 48;
const CGFloat SGRActionSpacing = 12;
const NSTimeInterval SGRCrossfade = 0.35;

CGFloat SGRSquareCoverSide(CGFloat width) { return MIN(width - 136, 304); }
CGFloat SGRSquareCoverTop(CGFloat width) { return (width - SGRSquareCoverSide(width)) / 2 > 112 ? 68 : 114; }
CGFloat SGRSpotifyCoverSide(CGFloat width) { return MIN(width - 160, 287); }

// A layout spring settles in about this long without overshooting; a press gives a little back.
static const NSTimeInterval kLayoutDuration = 0.45, kPressDuration = 0.32;
static const NSTimeInterval kBarDuration = 0.34;
static const CGFloat kPressDamping = 0.62;
// A response lands within the press feedback's budget, on a curve that is most of the way there at once.
static const NSTimeInterval kRespondDuration = 0.2;
// An exit is quicker still; Native/Player/PlayerGestures.x keeps its own copy of the value.
static const NSTimeInterval kExitDuration = 0.15;

UIColor *SGRPrimary(void) {
    if (useTheme()) return theme.primary;
    return UIColor.whiteColor;
}

UIColor *SGRSecondary(void) {
    return useTheme() ? theme.secondary : SGRStockSecondary();
}

UIColor *SGRStockSecondary(void) {
    return [UIColor colorWithWhite:1 alpha:SGRIncreaseContrast() ? 0.80 : 0.65];
}

UIColor *SGRPageSecondary(void) {
    return useTheme() ? theme.secondary : SGRStockPageSecondary();
}

UIColor *SGRStockPageSecondary(void) {
    return [UIColor colorWithWhite:1 alpha:SGRIncreaseContrast() ? 0.80 : 0.70];
}

UIColor *SGRTertiary(void) {
    if (useTheme()) return theme.tertiary;
    return [UIColor colorWithWhite:1 alpha:SGRIncreaseContrast() ? 0.60 : 0.40];
}

// Read per call: the accent is stored as it is picked, and the color row reads it the same way.
UIColor *SGRAccent(void) {
    if (useTheme()) return theme.accent;
    return SGRAccentColor() ?: [UIColor colorWithRed:0x1E / 255.0 green:0xD7 / 255.0 blue:0x60 / 255.0 alpha:1];
}

UIColor *SGRNeutralField(void) {
    if (useTheme()) return theme.canvas;
    return [UIColor colorWithRed:0x12 / 255.0 green:0x12 / 255.0 blue:0x12 / 255.0 alpha:1];
}

UIColor *SGRSolidGlassFill(void) {
    if (useTheme()) return theme.glass;
    return [UIColor colorWithWhite:1 alpha:0.16];
}

UIColor *SGRFlatControlFill(void) {
    if (useTheme()) return theme.card;
    return [UIColor colorWithWhite:0.18 alpha:1];
}

UIColor *SGRHairline(void) {
    return useTheme() ? theme.hairline : SGRStockHairline();
}

UIColor *SGRStockHairline(void) {
    return [UIColor colorWithWhite:1 alpha:SGRIncreaseContrast() ? 0.20 : 0.12];
}

UIColor *SGRElevated(UIColor *field) {
    return useTheme() ? theme.card : SGRStockElevated(field);
}

UIColor *SGRStockElevated(UIColor *field) {
    CGFloat r = 0, g = 0, b = 0, a = 1;
    if (![field getRed:&r green:&g blue:&b alpha:&a]) return [UIColor colorWithWhite:1 alpha:0.08];
    // 12% toward white keeps a card on a black field clear of the grays SGRAmoled.x turns black.
    CGFloat lift = 0.12;
    return [UIColor colorWithRed:r + (1 - r) * lift green:g + (1 - g) * lift blue:b + (1 - b) * lift alpha:1];
}

SGRMotionMode SGRCurrentMotion(void) {
    return SGRResolveMotion(SGRMotionPreference(), UIAccessibilityIsReduceMotionEnabled(), SGRMotionHeldForPowerOrHeat());
}

BOOL SGRReduceMotion(void) {
    return SGOptimizedModeActive() || SGRCurrentMotion() == SGRMotionReduced;
}

BOOL SGRReduceTransparency(void) {
    return UIAccessibilityIsReduceTransparencyEnabled();
}

BOOL SGRIncreaseContrast(void) {
    return UIAccessibilityDarkerSystemColorsEnabled();
}

SGRMotionTiming SGRMotionToken(SGRMotion motion, SGRMotionMode mode) {
    switch (motion) {
        case SGRMotionLayout: return SGRTimingFor(mode, kLayoutDuration, 1);
        case SGRMotionPress: return SGRTimingFor(mode, kPressDuration, kPressDamping);
        case SGRMotionBar: return SGRTimingFor(mode, kBarDuration, 1);
        case SGRMotionFade: return SGRTimingFor(mode, SGRCrossfade, 0);
        case SGRMotionRespond: return SGRTimingFor(mode, kRespondDuration, 0);
        case SGRMotionExit: return SGRTimingFor(mode, kExitDuration, 0);
    }
}

void SGRAnimate(SGRMotion motion, void (^animations)(void), void (^completion)(BOOL finished)) {
    SGRMotionTiming timing = SGRMotionToken(motion, SGRCurrentMotion());
    if (!animations || !timing.duration) {
        if (animations) [UIView performWithoutAnimation:animations];
        if (completion) completion(YES);
        return;
    }
    UIViewAnimationOptions options = UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionBeginFromCurrentState;
    switch (motion) {
        case SGRMotionLayout:
        case SGRMotionBar:
        case SGRMotionPress:
            [UIView animateWithDuration:timing.duration delay:0 usingSpringWithDamping:timing.damping initialSpringVelocity:0 options:options animations:animations completion:completion];
            break;
        case SGRMotionFade:
            [UIView animateWithDuration:timing.duration delay:0 options:options | UIViewAnimationOptionCurveEaseInOut animations:animations completion:completion];
            break;
        case SGRMotionRespond: {
            // UIView's own curves are too soft for this; a property animator takes any curve, and like the
            // others it starts from what is on screen, so it can take over a fade halfway out.
            UICubicTimingParameters *curve = [[UICubicTimingParameters alloc] initWithControlPoint1:CGPointMake(0.23, 1)
                                                                                     controlPoint2:CGPointMake(0.32, 1)];
            UIViewPropertyAnimator *animator = [[UIViewPropertyAnimator alloc] initWithDuration:timing.duration timingParameters:curve];
            [animator addAnimations:animations];
            if (completion) [animator addCompletion:^(UIViewAnimatingPosition position) { completion(position == UIViewAnimatingPositionEnd); }];
            [animator startAnimation];
            break;
        }
        case SGRMotionExit:
            [UIView animateWithDuration:timing.duration delay:0 options:options | UIViewAnimationOptionCurveEaseOut animations:animations completion:completion];
            break;
    }
}

void SGRAnimateLayout(UIView *host, void (^animations)(void), void (^completion)(BOOL finished)) {
    if (!animations || !SGRReduceMotion() || !host.window) {
        SGRAnimate(SGRMotionLayout, animations, completion);
        return;
    }
    // Snapshot the host, so the layout changes in place while the old picture dissolves.
    [UIView transitionWithView:host duration:kRespondDuration
        options:UIViewAnimationOptionTransitionCrossDissolve | UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
        animations:^{ [UIView performWithoutAnimation:animations]; } completion:completion];
}
