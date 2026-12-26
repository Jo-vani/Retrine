#pragma once
#include <math.h>
#include <stdbool.h>

enum { SGBarBandCount = 24, SGBarWaveCount = 3 };
typedef struct {
    double sampled, last, starts[SGBarWaveCount];
    float previous[SGBarBandCount], noise;
    unsigned count;
} SGBarBeats;

static inline bool SGBarDetectBeat(SGBarBeats *state, double now, const float *bands) {
    if (now-state->sampled > .30) *state = (SGBarBeats){0};
    float rise = 0, peak = 0;
    for (int i=0; i<SGBarBandCount; i++) {
        float level = fmaxf(0, fminf(60, bands[i]+60));
        float weight = i<8 ? .64f : i<16 ? .26f : .10f;
        rise += weight*fmaxf(0, level-state->previous[i]-.8f)/8;
        peak = fmaxf(peak,level);
        state->previous[i] = level;
    }
    float threshold = fmaxf(1.05f, state->noise*1.65f+.28f);
    state->noise += .14f*(fminf(rise,8)-state->noise);
    state->sampled = now;
    if (peak < 9 || rise < threshold || (state->count && now-state->last < .235)) return false;
    state->last = now;
    state->starts[state->count++ % SGBarWaveCount] = now;
    return true;
}

static inline float SGBarWave(const SGBarBeats *state, int lane, double now, float speed) {
    if (state->count <= (unsigned)lane || now-state->sampled > .30) return 0;
    float age = (float)fmax(0,now-state->starts[lane]);
    return fmaxf(0, 1-age*fmaxf(.6f,speed)/1.25f);
}

static inline float SGBarAttack(const SGBarBeats *state, double now) {
    if (!state->count || now-state->sampled > .30) return 0;
    return expf(-7.5f*(float)(now-state->last));
}
