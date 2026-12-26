#pragma once
#include <math.h>
#include <stdint.h>

// Analyse each incoming slice, not the whole held outro on the boundary callback.
static inline uint32_t SGAutoMixSoundEnd(const float *left, const float *right, uint32_t frames) {
    const float quiet = .004f; // -48 dBFS
    while (frames && fabsf(left[frames - 1]) < quiet && fabsf(right[frames - 1]) < quiet) --frames;
    return frames;
}
