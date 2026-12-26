#include "Shared/AutoMix/SGAutoMixEngine.h"
#include "Shared/AutoMix/SGAutoMixAnalysis.h"
#include <assert.h>
#include <stdio.h>

static OSStatus pull(void *context, UInt32 frames, AudioBufferList *data, UInt32 *sounding) {
    int *position = context;
    for (UInt32 i = 0; i < frames; i++) {
        float x = ++*position / 128.f;
        ((float *)data->mBuffers[0].mData)[i] = x;
        ((float *)data->mBuffers[1].mData)[i] = -x;
    }
    if (sounding) *sounding = frames;
    return noErr;
}

static OSStatus shortPull(void *context, UInt32 frames, AudioBufferList *data, UInt32 *sounding) {
    return pull(context, 6, data, sounding);
}

int main(void) {
    float quiet[5] = {0}, right[5] = {0, .05f, -.05f, .001f, 0};
    assert(SGAutoMixSoundEnd(quiet, right, 5) == 3);
    SGAutoMixPlan plan;
    SGAutoMixStructure a = {180, 170, 120}, b = {200, 12, 120};
    assert(SGAutoMixPlanFor(a, b, 8, NULL, &plan) && plan.pair.exit == 166 && plan.pair.entry == 8);
    assert(!SGAutoMixPlanFor(a, b, 5, &(SGAutoMixPair){NAN, 1}, &plan));
    assert(!SGAutoMixPlanFor(a, b, 5, &(SGAutoMixPair){150, 200}, &plan));
    assert(fabsf(SGAutoMixBlend(.5f, 0, .5f) - .35355339f) < 1e-6f);
    assert(SGAutoMixBlend(1, 1, .5f) == 1);
    float l[8], r[8];
    struct { AudioBufferList list; AudioBuffer more; } buffers = {{2, {{1, sizeof l, l}}}, {1, sizeof r, r}};
    int cursor = 0;
    UInt32 got = 0;
    SGAutoMixEngineGather(8, 0);
    assert(!SGAutoMixEngineStage(8, &buffers.list, &got, pull, &cursor));
    assert(got == 8 && l[7] == .0625f && r[0] == -1.f / 128 && SGAutoMixEnginePhase() == SGAutoMixReady);
    SGAutoMixEngineBegin(48000, false);
    cursor = 56;
    assert(!SGAutoMixEngineStage(8, &buffers.list, &got, pull, &cursor));
    assert(fabsf(l[3] - .39774756f) < 1e-6f && fabsf(r[7] + .5f) < 1e-6f);
    SGAutoMixEngineFinish(0);
    assert(SGAutoMixEnginePhase() == SGAutoMixIdle);
    cursor = 0;
    SGAutoMixEngineGather(4, 0);
    assert(!SGAutoMixEngineStage(4, &buffers.list, NULL, pull, &cursor));
    SGAutoMixEngineCancel(false);
    assert(!SGAutoMixEngineStage(8, &buffers.list, &got, pull, &cursor));
    assert(got == 8 && l[0] == 5.f / 128 && l[7] == 12.f / 128);
    SGAutoMixEngineGather(UINT32_MAX, 0);
    assert(SGAutoMixEnginePhase() == SGAutoMixIdle);
    cursor = 0;
    SGAutoMixEngineGather(8, 0);
    assert(!SGAutoMixEngineStage(4, &buffers.list, &got, shortPull, &cursor));
    assert(got == 4 && SGAutoMixEnginePhase() == SGAutoMixDraining);
    assert(!SGAutoMixEngineStage(8, &buffers.list, &got, pull, &cursor));
    assert(l[0] == 5.f / 128 && r[7] == -12.f / 128);
    puts("PASS AutoMix cues, stereo gains, deck handoff, pressure and lossless drain");
}
