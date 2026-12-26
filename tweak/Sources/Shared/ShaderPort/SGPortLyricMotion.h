#pragma once
#include <math.h>
#include <stdbool.h>

static inline double SGPortLyricPosition(double raw, double held, double sampled, double target,
                                         double rate, bool stopped, bool seeking) {
    double elapsed = target - sampled;
    if (!isfinite(held) || !isfinite(elapsed) || sampled <= 0 || elapsed < -.01 || elapsed > .09) return raw;
    if (seeking) return held;
    if (raw < 0 || stopped || !isfinite(rate) || rate <= 0) return raw;
    double next = held + fmax(0., elapsed) * 1000. * rate;
    return fabs(next - raw) <= 100. ? next : raw;
}

static inline bool SGPortLyricMoving(double age, double duration, bool timed) {
    return (age >= -.42 && age < .72) || (timed && age >= 0 && age < duration) ||
           (age >= duration && age < duration + .38);
}

static inline bool SGPortReuseLyricBackground(double last, double target, double fps) {
    return last > 0 && target > last && fps > 0 && (target - last) * fps < .96;
}
