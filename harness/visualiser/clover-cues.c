#include "../../tweak/Sources/Shared/ShaderPort/SGPortCue.h"
#include <assert.h>
#include <stdio.h>

int main(void) {
    SGPortCueClock playing = {5500, 100., 1.5};
    assert(!SGPortCueMoved(playing, 104., 11500));
    assert(!SGPortCueMoved(playing, 104., 11460));
    assert(SGPortCueMoved(playing, 104., 11700));
    assert(SGPortCueMoved(playing, 104., 9000));
    SGPortCueClock paused = {5500, 100., 0};
    assert(!SGPortCueMoved(paused, 180., 5500));
    assert(SGPortCueMoved(paused, 180., 5499));
    SGPortCueClock loading = {-1, 100., 1};
    assert(!SGPortCueMoved(loading, 101., -1));
    assert(SGPortCueMoved(loading, 101., 0));
    SGPortCueClock cue = {1000, 80., 1.};
    assert(SGPortTraceFresh(cue, 80.5, 2350));
    assert(!SGPortTraceFresh(cue, 80.5, 2349));
    assert(!SGPortTraceFresh(cue, 80.56, 5000));
    assert(!SGPortTraceFresh(cue, 79.9, 5000));
    assert(!SGPortTraceFresh(cue, NAN, 5000));
    assert(!SGPortTraceFresh(paused, 100., 8000));
    assert(!SGPortTraceFresh(playing, 100., 6700));
    assert(SGPortTraceFresh(playing, 100., 6900));
    assert(SGPortTraceProgress(990, 1000, 1200) == 0);
    assert(SGPortTraceProgress(1050, 1000, 1200) == .25);
    assert(SGPortTraceProgress(1800, 1000, 1200) == 1);
    assert(SGPortTraceProgress(1500, 1000, 1000) == 0);
    puts("Clover trace clock passed");
}
