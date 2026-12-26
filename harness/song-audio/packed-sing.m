#import <stdatomic.h>
#import "Shared/Player/SpeedPitch.h"
#import "Shared/Sing/SGSingEngine.h"
#import "../harness-fail.h"

static _Atomic(SGSingEngine *) sg_engine;
static atomic_bool sg_formatTaken, sg_staged, sg_formatRefused, sg_rendered;
static atomic_uint_fast64_t sg_engineRenderSequence;
#import "SingStage.inc"

void installPackedSing(void) {
    AudioStreamBasicDescription format;
    HARNESS_CHECK(SGPlayerStageFormat(&format) && format.mSampleRate == 48000 &&
                  !(format.mFormatFlags & kAudioFormatFlagIsNonInterleaved));
    SGSingEngine *engine = SGSingEngineCreate();
    HARNESS_CHECK(engine);
    SGSingEngineChangeOutput(engine, format.mSampleRate);
    SGSingEngineSetOn(engine, true);
    SGSingStageSetBands(SGSingEngineStage(engine), true);
    atomic_store(&sg_engine, engine);
    atomic_store(&sg_formatTaken, true);
    atomic_store(&sg_interleaved, true);
    SGPlayerSetStage(stage);
}

void finishPackedSing(void) {
    SGPlayerSetStage(NULL);
    SGSingEngine *engine = atomic_exchange(&sg_engine, NULL);
    HARNESS_CHECK(SGSingEngineReadStats(engine).played > 0);
    SGSingEngineDestroy(engine);
}
