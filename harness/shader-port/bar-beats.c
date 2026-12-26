#include <assert.h>
#include <stdio.h>
#include "Shared/ShaderPort/SGPortBarBeats.h"
#include "Shared/ShaderPort/SGPortBarPalette.h"

int main(void) {
    SGBarBeats state = {0};
    float levels[SGBarBandCount];
    for (int i=0; i<SGBarBandCount; ++i) levels[i] = -80;
    for (int i=0; i<20; ++i) assert(!SGBarDetectBeat(&state,1+.05*i,levels));
    assert(SGBarAttack(&state,1.95)==0);
    for (int i=0; i<SGBarBandCount; ++i) levels[i] = -19;
    assert(SGBarDetectBeat(&state,2,levels));
    for (int i=1; i<=30; ++i) assert(!SGBarDetectBeat(&state,2+.05*i,levels));
    assert(SGBarWave(&state,0,3.5,1)==0);
    for (int i=1; i<=24; ++i) {
        bool kick = i==1 || i==10 || i==23;
        for (int j=0; j<8; ++j) levels[j] = kick ? -13 : -19;
        double now = 3.5+.05*i;
        assert(SGBarDetectBeat(&state,now,levels)==kick);
        if (kick) assert(SGBarAttack(&state,now)==1);
    }
    assert(SGBarWave(&state,0,4.7,1)>SGBarWave(&state,2,4.7,1));
    assert(SGBarWave(&state,2,4.7,1)>SGBarWave(&state,1,4.7,1));
    for (int i=0; i<3; ++i) assert(SGBarWave(&state,i,5.1,1)==0);
    assert(SGBarAttack(&state,5.1)==0);
    uint8_t thumb[256][4] = {0};
    for (int i=0; i<256; ++i) {
        thumb[i][3] = 255;
        if (i<80) thumb[i][0] = thumb[i][1] = thumb[i][2] = 245;
    }
    SGBarPalette grey = SGBarCoverPalette(thumb[0],256);
    assert(grey.primary.r==grey.primary.g && grey.primary.g==grey.primary.b);
    for (int i=80; i<120; ++i) thumb[i][0] = 140;
    for (int i=120; i<132; ++i) thumb[i][2] = 230;
    SGBarPalette warm = SGBarCoverPalette(thumb[0],256);
    assert(warm.primary.r>.99f && warm.primary.b<.01f && warm.secondary.b>.99f);
    puts("Bar onsets, overlapping waves and cover palettes passed");
}
