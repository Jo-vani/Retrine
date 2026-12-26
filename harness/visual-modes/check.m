#import "../harness-fail.h"
#import "Core/SGAccentWash.h"
#import "Core/SGPageWash.h"
#import "Core/SGVisualMode.h"
#import "Core/SGUIMode.h"
#import "Redesigned/Kit/SGRModeFinish.h"
#import "Redesigned/Player/Player.h"

BOOL SGRedesignedUI(void) { return !getenv("NATIVE"); }
BOOL SGNativeUI(void) { return !SGRedesignedUI(); }
NSBundle *SGResourceBundle(void) { return [NSBundle bundleWithPath:@(getenv("MODES_BUNDLE"))]; }

@interface LaunchDefaults : NSUserDefaults
@property(nonatomic, strong) NSMutableDictionary *values;
@end
@implementation LaunchDefaults
- (id)objectForKey:(NSString *)key { return self.values[key]; }
- (void)setInteger:(NSInteger)value forKey:(NSString *)key { self.values[key] = @(value); }
- (void)setBool:(BOOL)value forKey:(NSString *)key { self.values[key] = @(value); }
@end
@implementation NSUserDefaults (VisualModeFixture)
+ (NSUserDefaults *)visualModeDefaults {
    static LaunchDefaults *store;
    if (!store) {
        store = [LaunchDefaults new];
        store.values = [NSMutableDictionary new];
        const char *mode = getenv("MODE_INDEX");
        if (mode) store.values[SGKeyVisualMode] = @(atoi(mode));
    }
    return store;
}
@end
#define standardUserDefaults visualModeDefaults
#import "Core/SGPrefs.m"
#import "Core/SGVisualMode.m"
#undef standardUserDefaults

@interface Conditions : NSObject
@property BOOL lowPowerModeEnabled;
@property NSProcessInfoThermalState thermalState;
@end
@implementation Conditions
+ (instancetype)processInfo {
    static Conditions *current;
    if (!current) current = [Conditions new];
    return current;
}
@end
#define NSProcessInfo Conditions
#import "Core/SGPowerMode.h"
#undef NSProcessInfo
#import "power.inc"
BOOL SGRReduceTransparency(void) { return NO; }
#import "player.inc"

static void checkModes(void) {
    NSArray *files = @[@"AeroDay", @"AeroNight", @"PixelCity", @"Bubbles", @"NightCity",
                       @"Periapsis", @"DigitalRain", @"Aurora", @"Sundown"];
    HARNESS_CHECK(!SGModeWallpaperName(SGModeNormal) && !SGModeWallpaperName(10));
    for (NSUInteger i = 0; i < files.count; ++i) {
        NSString *path = [NSString stringWithFormat:@"Modes/%@.jpg", files[i]];
        HARNESS_CHECK([SGModeWallpaperName(i + 1) isEqual:path]);
        HARNESS_CHECK([UIImage imageWithContentsOfFile:[SGResourceBundle().bundlePath stringByAppendingPathComponent:path]]);
    }
    UIView *cover = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    cover.layer.cornerRadius = 7;
    SGRModeFinishCover(cover);
    if (SGRedesignedUI() && getenv("MODE_INDEX")) {
        HARNESS_CHECK(SGCurrentVisualMode() == SGModeBubbles && cover.layer.cornerRadius == 50);
        HARNESS_CHECK(SGRPlayerBackground() == SGRPlayerBackgroundScene);
        SGRModeRemoveReflection(cover);
        HARNESS_CHECK(cover.layer.cornerRadius == 7 && !cover.clipsToBounds);
    } else {
        HARNESS_CHECK(SGCurrentVisualMode() == SGModeNormal && !SGModeWallpaper());
        HARNESS_CHECK(cover.layer.cornerRadius == 7 && !cover.layer.sublayers.count && !cover.clipsToBounds);
        HARNESS_CHECK(SGRPlayerBackground() == SGRPlayerBackgroundColours);
    }
}

static void checkWash(void) {
    SGSetInt(SGRedesignedUI() ? SGRKeyAccent : SGKeyAccent, 0x336699);
    UICollectionView *list = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 320, 640)
        collectionViewLayout:[UICollectionViewFlowLayout new]];
    SGApplyPageWash(list, nil);
    HARNESS_CHECK(!list.backgroundView && !SGAccentWash(0.14));
    SGSetAccentWashEnabled(0x336699, YES);
    HARNESS_CHECK(!SGAccentWashForRGB(0x123456, 0.1));
    CAGradientLayer *layer = (id)list.backgroundView.layer;
    HARNESS_CHECK(layer.colors.count && !list.backgroundView.userInteractionEnabled);
    CGFloat r, g, b, a;
    UIColor *top = [UIColor colorWithCGColor:(__bridge CGColorRef)layer.colors.firstObject];
    HARNESS_CHECK([top getRed:&r green:&g blue:&b alpha:&a]);
    HARNESS_CHECK(fabs(r - 0.2) < 0.001 && fabs(g - 0.4) < 0.001 && fabs(b - 0.6) < 0.001);
    HARNESS_CHECK(a > 0 && a <= 0.141 && !CGColorGetAlpha((__bridge CGColorRef)layer.colors.lastObject));
    SGSetAccentWashEnabled(0x336699, NO);
    HARNESS_CHECK(!list.backgroundView);
    UIView *original = [UIView new];
    list.backgroundView = original;
    SGSetAccentWashEnabled(0x336699, YES);
    HARNESS_CHECK(list.backgroundView == original);
    SGSetAccentWashEnabled(0x336699, NO);
}

static void checkPowerAndBlur(void) {
    UIView *host = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 640)], *background = [UIView new];
    [host addSubview:background];
    SGRPlayerPlaceControlsBlur(background, 360, 610);
    HARNESS_CHECK(host.subviews.count == 1);
    SGSetEnabled(SGRKeyPlayerControlsBlur, YES);
    SGRPlayerPlaceControlsBlur(background, 360, 610);
    UIView *blur = host.subviews.lastObject;
    HARNESS_CHECK([blur isKindOfClass:UIVisualEffectView.class] && !blur.userInteractionEnabled && blur.maskView);
    __block NSMutableArray *changes = [NSMutableArray array];
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    id observer = [center addObserverForName:SGOptimizedModeDidChange object:nil queue:nil usingBlock:^(NSNotification *note) {
        [changes addObject:@(SGOptimizedModeActive())];
        SGRPlayerPlaceControlsBlur(background, 360, 610);
    }];
    Conditions *process = Conditions.processInfo;
    process.lowPowerModeEnabled = YES;
    refreshOptimizedMode();
    HARNESS_CHECK(!blur.superview && SGHidden(SGRKeyPlayerControlsBlur));
    HARNESS_CHECK(SGRPlayerRenderedBackground() == SGRPlayerBackgroundStill && SGRPlayerBackground() == SGRPlayerBackgroundColours);
    process.thermalState = NSProcessInfoThermalStateFair;
    process.lowPowerModeEnabled = NO;
    refreshOptimizedMode();
    process.thermalState = NSProcessInfoThermalStateNominal;
    refreshOptimizedMode();
    HARNESS_CHECK(host.subviews.count == 2);
    process.thermalState = NSProcessInfoThermalStateSerious;
    refreshOptimizedMode();
    SGSetEnabled(SGKeyOptimizeLowPower, NO);
    refreshOptimizedMode();
    HARNESS_CHECK(([changes isEqual:@[@YES, @NO, @YES, @NO]]));
    HARNESS_CHECK(SGRPlayerRenderedBackground() == SGRPlayerBackgroundColours);
    [center removeObserver:observer];
    SGSetEnabled(SGRKeyPlayerControlsBlur, NO);
    SGRPlayerPlaceControlsBlur(background, 360, 610);
    HARNESS_CHECK(host.subviews.count == 1);
}

int main(void) {
    @autoreleasepool {
        checkModes();
        checkWash();
        if (!getenv("MODE_INDEX")) checkPowerAndBlur();
        puts("Visual modes, wash and player checks passed");
    }
    return 0;
}
