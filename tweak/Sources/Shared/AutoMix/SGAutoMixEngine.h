#pragma once
#include <AudioToolbox/AudioToolbox.h>
#include "SGAutoMixPlan.h"

typedef OSStatus (*SGAutoMixPull)(void *, UInt32, AudioBufferList *, UInt32 *);
typedef enum {
    SGAutoMixIdle, SGAutoMixScheduled, SGAutoMixGathering, SGAutoMixReady, SGAutoMixMixing, SGAutoMixDraining
} SGAutoMixPhase;

void SGAutoMixEngineGather(UInt32 frames, uint64_t delayFrames);
bool SGAutoMixEngineUnschedule(void);
SGAutoMixPhase SGAutoMixEnginePhase(void);
void SGAutoMixEngineBegin(double rate, bool buffered);
bool SGAutoMixEngineFinish(uint64_t bufferedFrames);
double SGAutoMixEngineProgress(void);
void SGAutoMixEngineCancel(bool discontinuity);
OSStatus SGAutoMixEngineStage(UInt32 frames, AudioBufferList *data, UInt32 *sounding, SGAutoMixPull pull, void *context);
