#import "Shared/ShaderPort/SGPortHost.h"
#import "Redesigned/Player/SGRSpectrum.h"

void SGRShaderDetailReader(BOOL need, BOOL power, BOOL waveform) {
    static NSInteger powers, waves;
    if (power) powers += need ? 1 : -1;
    if (waveform) waves += need ? 1 : -1;
    SGRSpectrumShaderInputs(powers != 0, waves != 0);
}

uint64_t SGRShaderSound(uint64_t previous, float bands[SGPortBands], float spectrum[128], float wave[256], float keys[12]) {
    _Static_assert(SGPortBands == SGRSpectrumBands, "Shader and player band counts must match");
    uint64_t generation = SGRSpectrumRead(bands);
    if (generation > previous) SGRSpectrumShaderRead(spectrum,wave,keys);
    return generation;
}
