#pragma once
#include <CoreGraphics/CoreGraphics.h>

static inline CGFloat SGPortScatter(unsigned i) {
    unsigned n = i * 2654435761u;
    n ^= n >> 16;
    return (n * 2246822519u >> 8) / 16777216.;
}
