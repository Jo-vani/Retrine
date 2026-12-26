#pragma once
#include <math.h>
#include <stdbool.h>

static inline bool SGPortLyricNeedsAudio(bool reduceMotion, float toggle, float response, float brightness) {
    return !reduceMotion && toggle > .5f && response > 0 && brightness >= .001f;
}

typedef struct {
    float bass, mid, spectrum[128], wave[256];
} SGPortLyricAudio;

static inline void SGPortSmoothLyrics(SGPortLyricAudio *out, float seconds, float bass, float mid,
                                     const float *spectrum, const float *wave) {
    float attack = 1 - expf(-seconds / .085f);
    float release = 1 - expf(-seconds / .22f);
    float trace = 1 - expf(-seconds / .065f);
    out->bass += (bass - out->bass) * (bass > out->bass ? attack : release);
    out->mid += (mid - out->mid) * (mid > out->mid ? attack : release);
    for (int i = 0; i < 128; ++i) {
        float delta = spectrum[i] - out->spectrum[i];
        out->spectrum[i] += delta * (delta > 0 ? attack : release);
    }
    for (int i = 0; i < 256; ++i)
        out->wave[i] += trace * (wave[i] - out->wave[i]);
}
