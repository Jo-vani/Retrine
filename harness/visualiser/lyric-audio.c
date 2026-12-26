#include "../../tweak/Sources/Shared/ShaderPort/SGPortLyricAudio.h"
#include "../../tweak/Sources/Shared/ShaderPort/SGPortLyricMotion.h"
#include <assert.h>
#include <stdio.h>

static SGPortLyricAudio sample(int fps) {
    SGPortLyricAudio light = {0};
    float bins[128] = {[127] = 1}, wave[256] = {[255] = -.5f};
    for (int i = 0; i < fps / 3; ++i)
        SGPortSmoothLyrics(&light, 1.f / fps, .75f, .5f, bins, wave);
    assert(light.bass > .7f && light.bass < .75f);
    assert(light.spectrum[127] > .95f && light.spectrum[0] == 0);
    assert(light.wave[255] < -.48f && light.wave[0] == 0);
    bins[127] = wave[255] = 0;
    for (int i = 0; i < fps / 3; ++i)
        SGPortSmoothLyrics(&light, 1.f / fps, 0, 0, bins, wave);
    return light;
}

int main(void) {
    assert(fabs(SGPortLyricPosition(1001,1000,10,10.016,1.5,false,false)-1024)<.001);
    assert(SGPortLyricPosition(1001,1000,10,10.1,1,false,false)==1001);
    assert(SGPortLyricPosition(1001,1000,10,10.016,1,true,false)==1001);
    assert(SGPortLyricPosition(9000,1000,10,10.016,1,false,false)==9000);
    assert(SGPortLyricPosition(9000,1000,10,10.016,1,false,true)==1000);
    assert(!SGPortLyricMoving(-1,4,true));
    assert(SGPortLyricMoving(-.4,4,false));
    assert(!SGPortLyricMoving(2,4,false));
    assert(SGPortLyricMoving(2,4,true));
    assert(SGPortLyricMoving(4.3,4,false));
    assert(!SGPortLyricMoving(4.5,4,true));
    for (int hz=30; hz<=120; hz*=2) {
        double last = 0;
        int draws = 0;
        for (int i=0; i<hz; i++) {
            double target = 1. + (double)i / hz;
            if (!SGPortReuseLyricBackground(last,target,30)) {
                draws++;
                last = target;
            }
        }
        assert(draws == 30);
    }
    assert(SGPortLyricNeedsAudio(false,1,1,.9f));
    assert(!SGPortLyricNeedsAudio(true,1,1,.9f));
    assert(!SGPortLyricNeedsAudio(false,0,1,.9f));
    assert(!SGPortLyricNeedsAudio(false,1,0,.9f));
    assert(!SGPortLyricNeedsAudio(false,1,1,0));
    SGPortLyricAudio a = sample(15), b = sample(30);
    assert(a.mid > .08f && a.mid < .13f && fabsf(a.mid - b.mid) < .0001f);
    assert(fabsf(a.spectrum[127] - b.spectrum[127]) < .0001f);
    assert(fabsf(a.wave[255] - b.wave[255]) < .0001f);
    puts("Lyric audio response passed");
}
