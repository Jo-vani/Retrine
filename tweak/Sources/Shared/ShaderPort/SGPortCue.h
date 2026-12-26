// Portions adapted from SpyGdev/Clover, commit c259ed9d9b3ccd7a41011f5e074bc5ec5693838c (GPL-3.0).
#pragma once

#include <stdbool.h>
#include <stdint.h>
#include <math.h>

typedef struct {
    long positionMs;
    double sampledAt, rate;
} SGPortCueClock;

static inline bool SGPortCueMoved(SGPortCueClock clock, double now, long positionMs) {
    if (clock.positionMs < 0 || positionMs < 0) return (clock.positionMs < 0) != (positionMs < 0);
    if (!clock.rate) return clock.positionMs != positionMs;
    double expected = clock.positionMs + (now - clock.sampledAt) * clock.rate * 1000.;
    return fabs(positionMs - expected) >= 50.;
}

static inline long SGPortTraceEnd(long wordEnd, long nextLead) {
    long tail = wordEnd + 240;
    return nextLead >= 0 && nextLead < tail ? nextLead : tail;
}

static inline double SGPortTraceProgress(double ms, double start, double end) {
    if (ms <= start || end <= start) return 0;
    return ms >= end ? 1 : (ms - start) / (end - start);
}

static inline long SGPortTraceSliceEnd(long start, long end, long position, double rate) {
    if (position < start || position >= end || !isfinite(rate) || rate <= 0) return -1;
    int64_t length = end - start;
    if (length <= 7500. * rate) return end;
    if (7500. * rate < 1) return -1;
    int64_t slices = 1 + (length - 1) / (int64_t)(7500. * rate);
    int64_t next = 1 + (position - start) * slices / length;
    return start + (long)((next * length + slices - 1) / slices);
}

static inline bool SGPortTraceFresh(SGPortCueClock clock, double now, long endMs) {
    double age = now - clock.sampledAt;
    if (!isfinite(clock.rate) || clock.rate <= 0 || !(age >= 0 && age <= .55)) return false;
    return (endMs - clock.positionMs) / (1000. * clock.rate) - age >= .85;
}

typedef struct {
    bool resting;
    long delayMs;
} SGPortCue;

// The caller supplies the lead chosen by SGKaraokeLeadLine. A still card
// changes only when the lead changes or a gap or outro begins.
static inline SGPortCue SGPortCueAt(long position, bool hasLine, long sungEnd,
                                    bool hasNext, long nextStart, long breakMs) {
    long change = hasNext ? nextStart : position;
    bool resting = !hasLine;
    if (hasLine && (!hasNext || nextStart - sungEnd > 2 * breakMs)) {
        // Use the whole gap so the previous line stays hidden until the next one.
        long restAt = sungEnd + breakMs + 1;
        resting = position >= restAt;
        if (!resting) change = restAt;
    } else if (hasLine && nextStart < sungEnd) {
        // The earlier voice keeps the lead throughout an overlap.
        change = sungEnd;
    }
    return (SGPortCue){resting, change > position ? change - position : -1};
}
