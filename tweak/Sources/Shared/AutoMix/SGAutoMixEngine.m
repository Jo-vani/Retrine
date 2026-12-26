#include "SGAutoMixEngine.h"
#include "SGAutoMixAnalysis.h"
#include <stdatomic.h>
#include <string.h>

enum { maxOverlap = SGAutoMixMaxRate * SGAutoMixMaxSeconds, capacity = maxOverlap + SGAutoMixMaxRate,
       phaseBits = 3, phaseMask = (1 << phaseBits) - 1 };
static float deck[2][capacity];
static uint32_t readAt, held, overlap, cycle, silentTail;
static uint64_t remaining;
static _Atomic uint64_t scheduledDelay;
static uint64_t emitted;
static _Atomic double progress;
// A single publication prevents a late render from acknowledging a replacement plan.
static _Atomic uint64_t command;

SGAutoMixPhase SGAutoMixEnginePhase(void) {
    return atomic_load(&command) & phaseMask;
}

void SGAutoMixEngineGather(UInt32 frames, uint64_t delayFrames) {
    if (!frames || frames > maxOverlap) return;
    uint64_t before = atomic_load(&command);
    if ((before & phaseMask) != SGAutoMixIdle) return;
    uint64_t generation = (before >> 32) + 1;
    atomic_store(&scheduledDelay, delayFrames);
    uint64_t after = (generation << 32) | ((uint64_t)frames << phaseBits) | (delayFrames ? SGAutoMixScheduled : SGAutoMixGathering);
    atomic_compare_exchange_strong(&command, &before, after);
}

bool SGAutoMixEngineUnschedule(void) {
    uint64_t before = atomic_load(&command);
    return (before & phaseMask) == SGAutoMixScheduled &&
        atomic_compare_exchange_strong(&command, &before, before & ~(uint64_t)phaseMask);
}

static void advance(uint64_t before, SGAutoMixPhase next) {
    uint64_t after = (before & ~(uint64_t)phaseMask) | next;
    atomic_compare_exchange_strong(&command, &before, after);
}

void SGAutoMixEngineBegin(double rate, bool buffered) {
    uint64_t before = atomic_load(&command);
    const double decaySeconds = .15;
    uint64_t decay = (uint64_t)llround(decaySeconds * rate);
    while ((before & phaseMask) == SGAutoMixReady || (before & phaseMask) == SGAutoMixGathering) {
        atomic_store(&progress, buffered ? -1 : 0);
        uint64_t next = (before & ~UINT64_C(0xffffffff)) | (decay << phaseBits) | SGAutoMixMixing;
        if (atomic_compare_exchange_strong(&command, &before, next)) break;
    }
}

double SGAutoMixEngineProgress(void) {
    return atomic_load(&progress);
}

bool SGAutoMixEngineFinish(uint64_t bufferedFrames) {
    uint64_t snapshot = atomic_load(&command);
    if ((snapshot & phaseMask) != SGAutoMixMixing || snapshot >> 32 != cycle || !emitted) return false;
    // Everything still in Sing is a suffix of the stream emitted since the first overlap sample.
    if (emitted <= bufferedFrames) return false;
    uint64_t audible = emitted - bufferedFrames;
    if (audible >= overlap) {
        advance(snapshot, SGAutoMixIdle);
        return true;
    }
    return atomic_exchange(&progress, (double)audible / overlap) < 0;
}

void SGAutoMixEngineCancel(bool discontinuity) {
    if (discontinuity) {
        atomic_fetch_and(&command, ~(uint64_t)phaseMask);
        return;
    }
    uint64_t before = atomic_load(&command);
    while ((before & phaseMask) != SGAutoMixIdle &&
           !atomic_compare_exchange_strong(&command, &before, (before & ~(uint64_t)phaseMask) | SGAutoMixDraining)) {}
}

OSStatus SGAutoMixEngineStage(UInt32 frames, AudioBufferList *data, UInt32 *sounding, SGAutoMixPull pull, void *context) {
    uint64_t snapshot = atomic_load(&command);
    SGAutoMixPhase phase = snapshot & phaseMask;
    if (phase == SGAutoMixIdle || !frames) return pull(context, frames, data, sounding);
    AudioBuffer *lanes = data->mBuffers;
    if (frames > SGAutoMixMaxRate || data->mNumberBuffers != 2 || !lanes[0].mData || !lanes[1].mData ||
        lanes[0].mNumberChannels != 1 || lanes[1].mNumberChannels != 1 || lanes[0].mData == lanes[1].mData ||
        lanes[0].mDataByteSize / sizeof(float) < frames || lanes[1].mDataByteSize / sizeof(float) < frames) {
        advance(snapshot, SGAutoMixIdle);
        return pull(context, frames, data, sounding);
    }
    if (cycle != snapshot >> 32) {
        uint64_t delay = atomic_load(&scheduledDelay);
        if (snapshot != atomic_load(&command)) return pull(context, frames, data, sounding);
        cycle = snapshot >> 32;
        remaining = delay;
        emitted = 0;
        readAt = held = overlap = silentTail = 0;
    }
    UInt32 extra = frames;
    if (phase == SGAutoMixScheduled) {
        if (remaining >= frames) {
            UInt32 got = 0;
            OSStatus status = pull(context, frames, data, &got);
            if (sounding) *sounding = status ? 0 : got;
            if (!status) remaining -= got;
            if (!remaining) advance(snapshot, SGAutoMixGathering);
            return status;
        }
        extra -= (UInt32)remaining;
        remaining = 0;
        uint64_t next = (snapshot & ~(uint64_t)phaseMask) | SGAutoMixGathering;
        if (!atomic_compare_exchange_strong(&command, &snapshot, next)) return pull(context, frames, data, sounding);
        snapshot = next;
        phase = SGAutoMixGathering;
    }
    UInt32 target = (uint32_t)snapshot >> phaseBits;
    OSStatus status = noErr;
    bool shortPull = false;
    if (phase == SGAutoMixGathering) {
        // Read at most one extra slice, only until the handover is buffered.
        UInt32 want = frames + (target - held < extra ? target - held : extra);
        if (want > capacity - held) want = capacity - held;
        while (want) {
            UInt32 at = (readAt + held) % capacity;
            UInt32 count = want < capacity - at ? want : capacity - at;
            struct { AudioBufferList list; AudioBuffer more; } part;
            part.list.mNumberBuffers = 2;
            for (int c = 0; c < 2; ++c)
                part.list.mBuffers[c] = (AudioBuffer){1, count * sizeof(float), deck[c] + at};
            UInt32 got = 0;
            status = pull(context, count, &part.list, &got);
            if (status) break;
            UInt32 end = SGAutoMixSoundEnd(deck[0] + at, deck[1] + at, got);
            silentTail = end ? got - end : silentTail + got;
            held += got;
            if (got < count) {
                shortPull = true;
                break;
            }
            want -= count;
        }
    }
    if (phase == SGAutoMixMixing && !overlap) {
        UInt32 decay = target;
        if (silentTail > decay) held -= silentTail - decay;
        overlap = held;
    }
    UInt32 old = frames < held ? frames : held, fresh = 0;
    if (phase == SGAutoMixMixing) {
        status = pull(context, frames, data, &fresh);
        if (status) fresh = 0;
    }
    for (int c = 0; c < 2; ++c) {
        float *out = lanes[c].mData;
        for (UInt32 i = 0; i < old; ++i) {
            float sample = deck[c][(readAt + i) % capacity];
            out[i] = i < fresh ? SGAutoMixBlend(sample, out[i], (float)(overlap - held + i + 1) / overlap) : sample;
        }
    }
    held -= old;
    if (silentTail > held) silentTail = held;
    readAt = (readAt + old) % capacity;
    UInt32 produced = old > fresh ? old : fresh;
    if (phase == SGAutoMixDraining && old < frames) {
        struct { AudioBufferList list; AudioBuffer more; } tail;
        tail.list.mNumberBuffers = 2;
        for (int c = 0; c < 2; ++c)
            tail.list.mBuffers[c] = (AudioBuffer){1, (frames - old) * sizeof(float), (float *)lanes[c].mData + old};
        status = pull(context, frames - old, &tail.list, &fresh);
        if (!status) produced += fresh;
    }
    if (produced < frames) for (int c = 0; c < 2; ++c)
        memset((float *)lanes[c].mData + produced, 0, (frames - produced) * sizeof(float));
    if (sounding) *sounding = produced;
    if (phase == SGAutoMixGathering) {
        if (shortPull || status) advance(snapshot, held ? SGAutoMixDraining : SGAutoMixIdle);
        else if (held == target) advance(snapshot, SGAutoMixReady);
    } else if (phase == SGAutoMixMixing) {
        emitted += sounding ? produced : frames;
    } else if (!held) advance(snapshot, SGAutoMixIdle);
    return produced ? noErr : status;
}
