// Portions adapted from SpyGdev/Clover, commit c259ed9d9b3ccd7a41011f5e074bc5ec5693838c (GPL-3.0).
#import <Metal/Metal.h>
#import "SGShaderPort.h"

static NSString *const SGPerformanceKey = @"spotifyglass.shaderport.performance";
static NSString *const SGPerformanceChanged = @"CloverPerformanceChanged";

static inline NSProcessInfoThermalState SGShaderHeat(void) {
    NSProcessInfoThermalState state = NSProcessInfo.processInfo.thermalState;
    if ((state == NSProcessInfoThermalStateFair || state == NSProcessInfoThermalStateSerious) &&
        [NSUserDefaults.standardUserDefaults boolForKey:SGKeyShaderPortHeatOverride]) return NSProcessInfoThermalStateNominal;
    return state;
}

static inline BOOL SGCloverPaused(void) {
    NSProcessInfo *process = NSProcessInfo.processInfo;
    return process.lowPowerModeEnabled || SGShaderHeat() >= NSProcessInfoThermalStateSerious;
}

typedef struct {
    int level, expensive, cheap;
} SGPortLoad;

static inline float SGPortBudgetRate(SGPortLoad load, float peak) {
    return peak / (1 + .5f*load.level);
}

static inline BOOL SGPortMeasure(SGPortLoad *load, double gpuSeconds, float fps) {
    enum { slowFrames = 8, recoveryFrames = 90, maxLevel = 3 };
    if (!(gpuSeconds > 0)) return NO;
    double share = gpuSeconds*fps;
    load->expensive = share > 1 && load->level < maxLevel ? load->expensive+1 : 0;
    load->cheap = share < .45 && load->level > 0 ? load->cheap+1 : 0;
    if (load->expensive < slowFrames && load->cheap < recoveryFrames) return NO;
    load->level += load->expensive ? 1 : -1;
    load->expensive = load->cheap = 0;
    return YES;
}

typedef NS_ENUM(NSInteger, SGPerformanceMode) {
    SGAutomatic, SGBatterySaver, SGBalanced, SGQuality
};

static inline SGPerformanceMode SGSelectedMode(void) {
    NSInteger mode = [NSUserDefaults.standardUserDefaults integerForKey:SGPerformanceKey];
    return mode >= SGAutomatic && mode <= SGQuality ? (SGPerformanceMode)mode : SGAutomatic;
}

static inline SGPerformanceMode SGDeviceMode(id<MTLDevice> device) {
    return [device supportsFamily:MTLGPUFamilyApple6] ? SGBalanced : SGBatterySaver;
}

typedef struct {
    NSInteger fps, motionHz;
    CGFloat scale, miniScale;
} SGPerformanceLimits;

static inline SGPerformanceLimits SGLimits(SGPerformanceMode mode, NSProcessInfoThermalState heat) {
    if (mode == SGBatterySaver || heat >= NSProcessInfoThermalStateFair) return (SGPerformanceLimits){20, 15, .4, 1};
    if (mode == SGQuality) return (SGPerformanceLimits){60, 60, 1, CGFLOAT_MAX};
    return (SGPerformanceLimits){30, 30, .55, 1.25};
}
