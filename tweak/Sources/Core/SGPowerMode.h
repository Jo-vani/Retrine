#import "SGPrefs.h"

// Follow iOS by default. A saved opt-out or a reset to stock still wins.
// Never write over individual style preferences as power conditions change.
#define SGKeyOptimizeLowPower @"spotifyglass.optimizeLowPower"
#define SGOptimizedModeDidChange @"spotifyglass.optimizedModeChanged"

static inline BOOL SGOptimizedModeActive(void) {
    NSProcessInfo *process = NSProcessInfo.processInfo;
    return (process.lowPowerModeEnabled || process.thermalState >= NSProcessInfoThermalStateFair)
        && SGEnabled(SGKeyOptimizeLowPower);
}
