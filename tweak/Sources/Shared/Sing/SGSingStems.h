#pragma once
#include "SGSingComputePolicy.h"
#include <stdbool.h>

typedef enum { SGStageStems, SGStageBands, SGStageDry } SGStageSource;

static inline SGStageSource SGStageStemRoute(bool bands, bool gpu, bool foreground, bool hot, bool lowPower) {
    if (bands) return SGStageBands;
    if (hot || lowPower) return SGStageDry;
    return gpu && !foreground ? SGStageBands : SGStageStems;
}
