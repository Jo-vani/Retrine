typedef struct {
    Output *output;
    AudioUnit source;
    const AudioTimeStamp *time;
    AudioBufferList *destination;
    UInt32 frames;
    AudioUnitRenderActionFlags *flags;
    uint32_t pullWork;
} MixerPull;

// A pitch unit can pull several slices. Use one snapshot through post-render,
// even if output effects are switched off during the pull.
bool SGPlayerStageHasOutputLimiter(void *context) {
    Output *output = ((MixerPull *)context)->output;
    if (!output->stageControlGen) {
        output->stageControlGen = atomic_load_explicit(&sg_controlGen, memory_order_acquire);
        output->stageControlComplete = SGOutputRead(&output->outputPublication, &output->outputSettings);
    }
    return isfinite(output->outputSettings.threshold);
}

static OSStatus pullMixer(void *context, UInt32 frames, AudioBufferList *data, UInt32 *sounding) {
    MixerPull *mixer = context;
    // A drained Sing engine wraps the destination lanes in a fresh list; read-ahead pulls into private lanes.
    BOOL direct = mixer->flags && !sounding && frames == mixer->frames;
    if (direct && data != mixer->destination) {
        direct = data->mNumberBuffers == mixer->destination->mNumberBuffers;
        for (UInt32 b = 0; direct && b < data->mNumberBuffers; ++b)
            direct = data->mBuffers[b].mData == mixer->destination->mBuffers[b].mData;
    }
    return pullSource(mixer->output, mixer->source, mixer->time, frames, data, sounding, YES, direct ? mixer->flags : NULL, mixer->pullWork);
}

static OSStatus pullTrimmed(void *context, UInt32 frames, AudioBufferList *data, UInt32 *sounding) {
    MixerPull *mixer = context;
    SGTrimSilence *trim = sg_trim;
    TrimProgress progress = atomic_load(&sg_trimProgress);
    double rate = SGTrimSilenceRate(trim);
    if (sg_appliedTrimEpoch != progress.epoch) {
        SGTrimSilenceReset(trim);
        SGTrimSilenceSetOn(trim, atomic_load(&sg_trims));
        sg_finishSpan = NO;
        sg_trimRemainderUS = 0;
        sg_appliedTrimEpoch = progress.epoch;
    }
    if (atomic_load(&sg_trimSuspended)) {
        silence(data);
        if (sounding) *sounding = 0;
        else if (mixer->flags) *mixer->flags |= kAudioUnitRenderAction_OutputIsSilence;
        return noErr;
    }
    double native = atomic_load(&sg_episodeSpeed);
    double clientRate = rateOf(&mixer->output->client);
    BOOL pending = atomic_load(&mixer->output->formatVerified) != atomic_load(&mixer->output->formatIngress);
    if (pending || rate != clientRate || SGTrimSilenceChannels(trim) != data->mNumberBuffers) {
        if (pending) clientRate = atomic_load(&mixer->output->pendingClientRate) ?: clientRate;
        UInt32 got = 0;
        OSStatus status = pullMixer(context, frames, data, &got);
        if (status) got = 0;
        if (got && clientRate > 0) {
            TrimProgress next = progress;
            next.playedUS += (uint64_t)llround(got * native * 1e6 / clientRate);
            atomic_compare_exchange_strong(&sg_trimProgress, &progress, next);
        }
        if (sounding) *sounding = got;
        else if (!got && mixer->flags) *mixer->flags |= kAudioUnitRenderAction_OutputIsSilence;
        return status;
    }
    float speed = loadFloat(&sg_speedBits);
    double held = SGTrimSilenceHeld(trim);
    if (held && sg_trimHeldSpeed != native) sg_finishSpan = YES;
    if (sg_finishSpan) SGTrimSilenceSetOn(trim, false);
    SGTrimSilenceSetPullRatio(trim, kMostPull / speed);
    double before = SGTrimSilenceCut(trim);
    UInt32 got = 0;
    OSStatus status = SGTrimSilencePull(trim, frames, data, &got, pullMixer, mixer);
    double cut = SGTrimSilenceCut(trim) - before;
    double remaining = SGTrimSilenceHeld(trim);
    // A drain can end in the middle of a slice: only its prefix has the old speed.
    double prefix = sg_finishSpan ? held - remaining : 0;
    double advance = prefix * sg_trimHeldSpeed + (got / rate - prefix + cut) * native;
    if (sg_finishSpan && !remaining) {
        sg_finishSpan = NO;
        SGTrimSilenceReset(trim);
        SGTrimSilenceSetOn(trim, atomic_load(&sg_trims));
    }
    if (!sg_finishSpan) sg_trimHeldSpeed = native;
    double us = advance * 1e6 + sg_trimRemainderUS;
    TrimProgress next = {progress.playedUS + (uint64_t)us,
                         (uint32_t)llround(remaining * sg_trimHeldSpeed * 1e6), progress.epoch};
    if (atomic_compare_exchange_strong(&sg_trimProgress, &progress, next)) {
        sg_trimRemainderUS = us - (uint64_t)us;
        if (cut > 0) {
            atomic_fetch_add(&sg_trimmedUS, (uint64_t)llround(cut * 1e6 * native));
            atomic_fetch_add(&sg_savedUS, (uint64_t)llround(cut * 1e6 / speed));
        }
        if (!SGTrimSilenceNeeded(trim)) releaseTrim();
    }
    if (sounding) *sounding = got;
    else if (!got && mixer->flags && data == mixer->destination) *mixer->flags |= kAudioUnitRenderAction_OutputIsSilence;
    return got ? noErr : status;
}

static OSStatus pullMix(void *context, UInt32 frames, AudioBufferList *data, UInt32 *sounding) {
    SGPlayerMixStage mix = atomic_load_explicit(&sg_mixStage, memory_order_acquire);
    return mix ? mix(frames, data, sounding, pullMixer, context) : pullMixer(context, frames, data, sounding);
}

// Trim handles episodes, AutoMix handles songs. Sing hears the result of either.
static OSStatus pullChain(Output *output, AudioUnit source, const AudioTimeStamp *time, UInt32 frames, AudioBufferList *data, AudioUnitRenderActionFlags *flags, uint32_t pullWork) {
    SGPlayerStage stage = (pullWork & kWorkStage) ? atomic_load_explicit(&sg_stage, memory_order_acquire) : NULL;
    BOOL mix = (pullWork & kWorkMixStage) != 0;
    if (stage || mix) {
        uint64_t generation = atomic_load(&output->stageGeneration);
        if (generation != atomic_load(&output->formatVerified) || generation != atomic_load(&output->formatIngress)
            || !atomic_load(&output->taken)) {
            stage = NULL;
            mix = NO;
        }
    }
    BOOL trim = (pullWork & kWorkTrim) && sg_trim && atomic_load(&output->taken);
    if (!trim) pullWork &= ~kWorkTrim;
    if (!stage && !trim && !mix) return pullSource(output, source, time, frames, data, NULL, YES, flags, pullWork);
    MixerPull mixer = {output, source, time, data, frames, flags, pullWork & ~kWorkStage};
    SGPlayerPull pull = trim ? pullTrimmed : mix ? pullMix : pullMixer;
    if (!stage) return pull(&mixer, frames, data, NULL);
    bool gap = output->stageGap;
    output->stageGap = false;
    return stage(frames, data, pull, &mixer, gap);
}

// Whether the time and pitch unit pulled the mixer during the render under way. The music's render thread only.
static bool sg_unitPulled;

// The time and pitch unit's input. It renders only on the music's output, and a change of music takes the
// unit out first (disengage), so the music here is the output rendering it.
static OSStatus pullForUnit(void *context, UInt32 frames, AudioBufferList *data) {
    sg_unitPulled = true;
    Output *output = music();
    AudioUnit source = output ? atomic_load(&output->source) : NULL;
    if (!source) {
        silence(data);
        return noErr;
    }
    uint32_t work = atomic_load_explicit(&sg_workMask, memory_order_acquire);
    #if SG_DRIVER
    work |= kWorkSourceObserve;
    #endif
    return pullChain(output, source, NULL, frames, data, NULL, work);
}

static BOOL fitsUnit(const AudioBufferList *data, UInt32 frames, SGTimePitch *unit) {
    if (data->mNumberBuffers != SGTimePitchChannels(unit) || frames > kSGTimePitchMaxFrames) return NO;
    for (UInt32 b = 0; b < data->mNumberBuffers; b++) {
        if (!data->mBuffers[b].mData || data->mBuffers[b].mDataByteSize < frames * sizeof(float)) return NO;
    }
    return YES;
}

// A RemoteIO unit's input, in place of Spotify's connection from its mixer. `refCon` is its Output.
static BOOL verifiedFormat(Output *output) {
    uint64_t verified = atomic_load(&output->formatVerified);
    return verified == atomic_load(&output->formatIngress);
}

static bool enterRender(Output *output) {
    void *idle = NULL;
    if (!atomic_compare_exchange_strong(&output->renderOwner, &idle, pthread_self())) return false;
    if (!retiring(output)) return true;
    atomic_store(&output->renderOwner, NULL);
    return false;
}

static OSStatus feed(void *refCon, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *timestamp, UInt32 bus,
                     UInt32 frames, AudioBufferList *data) {
    Output *output = refCon;
    if (!enterRender(output)) {
        silence(data);
        *flags |= kAudioUnitRenderAction_OutputIsSilence;
        return noErr;
    }
    AudioUnit source = atomic_load(&output->source);
    OSStatus status = noErr;
    *flags &= ~kAudioUnitRenderAction_OutputIsSilence;
    if (!source) {
        silence(data);
        *flags |= kAudioUnitRenderAction_OutputIsSilence;
    } else {
        uint32_t work = atomic_load_explicit(&sg_workMask, memory_order_acquire);
        #if SG_DRIVER
        work |= kWorkSourceObserve;
        #endif
        BOOL needGate = (work & kWorkFeedGateMask) != 0;
        #if SG_DRIVER
        needGate = YES;
        #endif
        if (!needGate) {
            output->filledMusic = output == atomic_load_explicit(&sg_music, memory_order_relaxed);
            status = pullSource(output, source, timestamp, frames, data, NULL, NO, flags, work & (kWorkClock | kWorkSourceObserve));
        } else if (!SGPlayerBeginProcessing(atomic_load(&output->unit))) {
            // Another chain, or a control-side handoff: native sound, no shared stage.
            status = pullSource(output, source, timestamp, frames, data, NULL, NO, flags, work & (kWorkClock | kWorkSourceObserve | kWorkStage));
        } else {
            BOOL consumed = NO;
            output->filledMusic = YES;
            status = -1;
            if ((work & kWorkFeedPitch) && SGRenderGateEnter(&sg_dspGate)) {
                if (sg_dspUnit && sg_bound.pull && sg_bound.output == output && verifiedFormat(output) && fitsUnit(data, frames, sg_dspUnit)) {
                    sg_unitPulled = false;
                    status = SGTimePitchRender(sg_dspUnit, frames, data);
                    consumed = sg_unitPulled;
                }
                SGRenderGateLeave(&sg_dspGate);
            }
            if (status != noErr && consumed) {
                // The failed render took the mixer's sound already: a second pull would skip a buffer of the song,
                // so this one is silent instead.
                silence(data);
                *flags |= kAudioUnitRenderAction_OutputIsSilence;
                status = noErr;
            } else if (status != noErr) {
                if (work & (kWorkStage | kWorkMixStage | kWorkTrim)) status = pullChain(output, source, timestamp, frames, data, flags, work);
                else status = pullSource(output, source, timestamp, frames, data, NULL, YES, flags, work);
            }
            SGPlayerEndProcessing();
        }
    }
    atomic_store_explicit(&output->renderOwner, NULL, memory_order_release);
    return status;
}

#pragma mark - the render thread: in place, the fallback

static float sg_scratch[kSGTimePitchMaxChannels][kSGTimePitchMaxFrames];

static inline void writeSample(void *data, UInt32 index, float value, UInt32 bytes, BOOL isFloat, UInt32 fraction) {
    if (bytes == 4 && isFloat) {
        ((float *)data)[index] = value;
        return;
    }
    if (bytes == 4) {
        double scale = fraction ? (double)(1u << fraction) : 2147483648.0;
        ((int32_t *)data)[index] = (int32_t)llrint(fmax(-2147483648.0, fmin(value * scale, 2147483647.0)));
    } else {
        ((int16_t *)data)[index] = (int16_t)lrintf(fmaxf(-32768, fminf(value * 32768, 32767)));
    }
}

static BOOL shiftsSampleWidth(UInt32 bytes) { return bytes == 2 || bytes == 4; }

static void shiftInPlace(SGTimePitch *unit, Format *hardware, AudioUnitRenderActionFlags *flags, UInt32 frames, AudioBufferList *data) {
    UInt32 formatFlags = atomic_load_explicit(&hardware->flags, memory_order_relaxed);
    UInt32 bytes = atomic_load_explicit(&hardware->bytes, memory_order_relaxed);
    UInt32 channels = SGTimePitchChannels(unit);
    BOOL isFloat = (formatFlags & kAudioFormatFlagIsFloat) != 0;
    BOOL split = (formatFlags & kAudioFormatFlagIsNonInterleaved) != 0;
    UInt32 fraction = (formatFlags & kLinearPCMFormatFlagsSampleFractionMask) >> kLinearPCMFormatFlagsSampleFractionShift;
    if (frames > kSGTimePitchMaxFrames || !shiftsSampleWidth(bytes)) return;
    if (split ? data->mNumberBuffers != channels : data->mNumberBuffers != 1 || data->mBuffers[0].mNumberChannels != channels) return;
    for (UInt32 b = 0; b < data->mNumberBuffers; b++) {
        if (!data->mBuffers[b].mData || data->mBuffers[b].mDataByteSize < frames * bytes * (split ? 1 : channels)) return;
    }
    // Silence still goes through, so the sound the unit holds plays out rather than coming back later.
    BOOL silent = (*flags & kAudioUnitRenderAction_OutputIsSilence) != 0;

    float *lanes[kSGTimePitchMaxChannels];
    BOOL direct = split && isFloat && bytes == 4 && !silent;
    for (UInt32 c = 0; c < channels; c++) {
        if (direct) {
            lanes[c] = data->mBuffers[c].mData;
            continue;
        }
        lanes[c] = sg_scratch[c];
        const void *source = data->mBuffers[split ? c : 0].mData;
        for (UInt32 i = 0; i < frames; i++) {
            lanes[c][i] = silent ? 0 : SGPCMReadSample(source, split ? i : i * channels + c, bytes, isFloat, fraction);
        }
    }
    if (!SGTimePitchProcess(unit, lanes, frames) || direct) return;
    for (UInt32 c = 0; c < channels; c++) {
        void *target = data->mBuffers[split ? c : 0].mData;
        for (UInt32 i = 0; i < frames; i++) writeSample(target, split ? i : i * channels + c, lanes[c][i], bytes, isFloat, fraction);
    }
    *flags &= ~kAudioUnitRenderAction_OutputIsSilence;
}

// Whether a buffer in `format` holds sound: float over -80 dB, so a mixer's noise floor is not taken for
// music, and in any other format anything but zeros.
static BOOL hasSound(Format *format, AudioUnitRenderActionFlags flags, const AudioBufferList *data) {
    if (flags & kAudioUnitRenderAction_OutputIsSilence) return NO;
    BOOL floats = (atomic_load_explicit(&format->flags, memory_order_relaxed) & kAudioFormatFlagIsFloat)
                  && atomic_load_explicit(&format->bytes, memory_order_relaxed) == 4;
    for (UInt32 b = 0; b < data->mNumberBuffers; b++) {
        const uint32_t *words = data->mBuffers[b].mData;
        UInt32 count = words ? data->mBuffers[b].mDataByteSize / sizeof *words : 0;
        for (UInt32 i = 0; i < count; i++) {
            if (floats ? fabsf(((const float *)words)[i]) > 1e-4f : words[i] != 0) return YES;
        }
    }
    return NO;
}

#pragma mark - the render thread: the gain

// Each continuing output slews toward the timer's global fade level. A new
// stream starts at that level directly; no output transfers an envelope.
static const double kGainSlew = 0.5;
static const double kBalanceSlewSeconds = 0.020;

static void scaleSample(void *data, UInt32 at, UInt32 bytes, BOOL isFloat, float scale) {
    if (scale == 1) return;
    if (bytes == 4 && isFloat) ((float *)data)[at] *= scale;
    else if (bytes == 4) ((int32_t *)data)[at] = (int32_t)llrint(fmax(-2147483648.0, fmin(2147483647.0, ((int32_t *)data)[at] * (double)scale)));
    else ((int16_t *)data)[at] = (int16_t)lrintf(fmaxf(-32768, fminf(32767, ((int16_t *)data)[at] * scale)));
}

// Always runs, including when shared effects are unavailable during handoff.
// Envelopes are per-output. Only admitted effects use the shared scratch lanes;
// their float headroom survives mandatory control and is quantized at the end.
static void applyOutputControl(Output *output, AudioUnitRenderActionFlags *flags, UInt32 frames, AudioBufferList *data,
                               BOOL musicBuffer, SGPlayerOutputEffects effects, const AudioTimeStamp *timestamp) {
    uint64_t genBefore = output->stageControlGen ?: atomic_load_explicit(&sg_controlGen, memory_order_acquire);
    Format *hardware = &output->hardware;
    UInt32 bytes = atomic_load_explicit(&hardware->bytes, memory_order_relaxed);
    double rate = rateOf(hardware);
    if ((bytes != 2 && bytes != 4) || rate <= 0) { output->settledControlGen = 0; return; }
    UInt32 formatFlags = atomic_load_explicit(&hardware->flags, memory_order_relaxed);
    BOOL isFloat = (formatFlags & kAudioFormatFlagIsFloat) != 0;
    BOOL split = (formatFlags & kAudioFormatFlagIsNonInterleaved) != 0;
    UInt32 channels = atomic_load_explicit(&hardware->channels, memory_order_relaxed);
    if (!channels || (split ? data->mNumberBuffers != channels
        : data->mNumberBuffers != 1 || data->mBuffers[0].mNumberChannels != channels)) { output->settledControlGen = 0; return; }
    for (UInt32 b = 0; b < data->mNumberBuffers; b++) {
        if (!data->mBuffers[b].mData || data->mBuffers[b].mDataByteSize / bytes / (split ? 1 : channels) < frames) { output->settledControlGen = 0; return; }
    }
    BOOL complete = output->stageControlGen ? output->stageControlComplete : SGOutputRead(&output->outputPublication, &output->outputSettings);
    SGOutputSettings settings = musicBuffer ? output->outputSettings : (SGOutputSettings){1, INFINITY, 0};
    // A newly selected output starts at the configured gain, not at its former
    // nonmusic unity level. Setting changes within one stream still ramp.
    BOOL beginsMusic = musicBuffer && !output->controlledMusic;
    if (beginsMusic)
        output->outputEnvelope = (SGOutputEnvelope){settings.gain, 1};
    if (settings.threshold == INFINITY) output->outputEnvelope.limiter = 1;
    output->controlledMusic = musicBuffer;
    float from = output->outputEnvelope.gain, step = (settings.gain - from) / frames;
    BOOL starting = atomic_load_explicit(&output->sleepStarting, memory_order_relaxed) &&
                    atomic_exchange(&output->sleepStarting, false);
    float target = loadFloat(&sg_sleepLevelBits);
    float sleepFrom = starting || beginsMusic ? target : output->sleepGain;
    float most = (float)(frames / (kGainSlew * rate));
    float sleepTo = sleepFrom + fmaxf(-most, fminf(target - sleepFrom, most));
    output->sleepGain = sleepTo;
    float balance = musicBuffer && channels >= 2
        ? (output->musicBuffer ? output->bufferBalance : atomic_load_explicit(&sg_balanceTarget, memory_order_relaxed)) : 0;
    BOOL bypassBalance = isnan(balance);
    if (bypassBalance) balance = 0;
    float leftTo = 1 - fmaxf(balance, 0), rightTo = 1 + fminf(balance, 0);
    BOOL resetBalance = !musicBuffer || beginsMusic || starting || bypassBalance;
    float leftFrom = resetBalance ? leftTo : output->balanceLeft, rightFrom = resetBalance ? rightTo : output->balanceRight;
    BOOL balancing = balance != 0 || leftFrom != 1 || rightFrom != 1;
    float leftStep = 0, rightStep = 0;
    if (leftFrom != leftTo || rightFrom != rightTo) {
        float span = (float)(frames / (rate * kBalanceSlewSeconds));
        leftTo = fmaxf(leftFrom - span, fminf(leftFrom + span, leftTo));
        rightTo = fmaxf(rightFrom - span, fminf(rightFrom + span, rightTo));
        leftStep = (leftTo - leftFrom) / frames;
        rightStep = (rightTo - rightFrom) / frames;
    }
    output->balanceLeft = leftTo;
    output->balanceRight = rightTo;
    BOOL neutral = from == 1 && settings.gain == 1 && settings.threshold == INFINITY
        && output->outputEnvelope.limiter == 1 && sleepFrom == 1 && sleepTo == 1 && !balancing;
    if (!neutral || effects) {
        UInt32 fraction = (formatFlags & kLinearPCMFormatFlagsSampleFractionMask) >> kLinearPCMFormatFlagsSampleFractionShift;
        BOOL silent = (*flags & kAudioUnitRenderAction_OutputIsSilence) != 0;
        BOOL loud = !silent;
        for (UInt32 done = 0; done < frames;) {
            UInt32 count = MIN(frames - done, (UInt32)kSGTimePitchMaxFrames);
            BOOL direct = split && isFloat && bytes == 4 && channels >= 2;
            float *left = NULL, *right = NULL;
            BOOL processed = NO;
            if (effects) {
                // Only an admitted callback uses the shared scratch lanes. The
                // in-place pitch stage has finished with them before this stage.
                left = direct ? (float *)data->mBuffers[0].mData + done : sg_scratch[0];
                right = direct ? (float *)data->mBuffers[1].mData + done : sg_scratch[1];
                if (!direct || silent) for (UInt32 j = 0; j < count; ++j) {
                    UInt32 at = split ? done + j : (done + j) * channels;
                    left[j] = silent ? 0 : SGPCMReadSample(data->mBuffers[0].mData, at, bytes, isFloat, fraction);
                    right[j] = channels < 2 ? left[j] : silent ? 0
                        : SGPCMReadSample(data->mBuffers[split ? 1 : 0].mData, split ? done + j : at + 1, bytes, isFloat, fraction);
                }
                processed = effects(left, right, count, rate, timestamp->mHostTime);
            }
            if (neutral && (!processed || (direct && !silent))) {
                done += count;
                continue;
            }
            for (UInt32 j = 0; j < count; ++j) {
                UInt32 i = done + j, at = split ? i : i * channels;
                float l = processed ? left[j] : silent ? 0 : SGPCMReadSample(data->mBuffers[0].mData, at, bytes, isFloat, fraction);
                float r = processed ? right[j] : channels < 2 ? l : silent ? 0
                    : SGPCMReadSample(data->mBuffers[split ? 1 : 0].mData, split ? i : at + 1, bytes, isFloat, fraction);
                if (processed && channels == 1) l = r = 0.5f * (l + r);
                float balL = 1, balR = 1;
                if (balancing) {
                    balL = leftFrom + leftStep * (i + 1);
                    balR = rightFrom + rightStep * (i + 1);
                    l *= balL;
                    r *= balR;
                }
                float gain = from == settings.gain ? from : from + step * (i + 1);
                float scale = neutral ? 1 : SGOutputFrameScale(&output->outputEnvelope, settings, gain, l, r);
                float sleep = sleepFrom + (sleepTo - sleepFrom) * (i + 1) / frames;
                if (processed) {
                    l *= scale * sleep;
                    r *= scale * sleep;
                    writeSample(data->mBuffers[0].mData, at, l, bytes, isFloat, fraction);
                    if (channels > 1) writeSample(data->mBuffers[split ? 1 : 0].mData, split ? i : at + 1, r, bytes, isFloat, fraction);
                    loud = loud || l != 0 || r != 0;
                }
                if (!silent) for (UInt32 c = processed ? 2 : 0; c < channels; ++c) {
                    float channelScale = c < 2 ? scale : 1;
                    if (balancing && c < 2) channelScale *= c == 0 ? balL : balR;
                    scaleSample(data->mBuffers[split ? c : 0].mData, split ? i : at + c, bytes, isFloat, channelScale * sleep);
                }
            }
            done += count;
        }
        if (loud) *flags &= ~kAudioUnitRenderAction_OutputIsSilence;
        output->outputEnvelope.gain = settings.gain;
    }
    BOOL balanceMatchesLive = YES;
    if (musicBuffer && channels >= 2 && output->musicBuffer) {
        float liveBalance = atomic_load_explicit(&sg_balanceTarget, memory_order_relaxed);
        balanceMatchesLive = isnan(liveBalance) ? bypassBalance : (!bypassBalance && liveBalance == balance);
    }
    BOOL settledNow = complete && !effects && balanceMatchesLive
        && output->outputEnvelope.gain == 1 && output->outputEnvelope.limiter == 1
        && settings.gain == 1 && settings.threshold == INFINITY
        && output->sleepGain == 1 && target == 1
        && output->balanceLeft == 1 && output->balanceRight == 1 && balance == 0
        && atomic_load_explicit(&sg_controlGen, memory_order_acquire) == genBefore;
    if (settledNow) {
        output->settledControlGen = genBefore;
        output->settledMusic = musicBuffer;
    } else {
        output->settledControlGen = 0;
    }
}

#pragma mark - the render thread: a voice over the music (SGPlayerSpeak), read by harness/vitrine-dj too

static const float kUnderVoice = 0.22f;          // the music under it, -13 dB
static const double kDuckSlew = 0.35, kVoiceSlew = 0.15, kAloneSlew = 0.05;   // seconds from the whole way up to none
static const double kVoiceWait = 1, kAloneWait = 5;   // the longest wait for a buffer with sound
static const double kAloneAfter = 2;             // the longest the music stays silent after a voice said alone
typedef struct {
    double rate, at;      // samples a second, and the next one to say
    uint64_t asked;
    uint32_t number;
    BOOL alone;
    float level;
    NSUInteger count;
    float samples[];
} Voice;
// The render thread takes the voice out of its place for each buffer. One that is over, or that another took the place of
// meanwhile, goes to sg_voiceDone, where SGPlayerSpeak frees it: at most one between two of its calls.
static _Atomic(Voice *) sg_voice, sg_voiceDone;
static atomic_bool sg_voiceEnding;
static float sg_duckNow = 1;
static atomic_bool sg_ducking;   // Advertise the tail outside the render gate.
static double sg_duckSlew = kDuckSlew;           // the last voice's
static uint32_t sg_voiceNumber;                  // main queue
static atomic_uint_fast64_t sg_voiceSaid;        // the number of a voice, and the milliseconds said of it

// `sounds` is whether the music has sound in this buffer. Spotify does not flag one that has none (9.2.10).
static void mixVoice(Format *hardware, AudioUnitRenderActionFlags *flags, UInt32 frames, AudioBufferList *data, BOOL sounds) {
    BOOL silent = (*flags & kAudioUnitRenderAction_OutputIsSilence) != 0;
    if (!atomic_load_explicit(&sg_voice, memory_order_relaxed) && (sg_duckNow == 1 || silent)) return;
    UInt32 bytes = atomic_load_explicit(&hardware->bytes, memory_order_relaxed), format = atomic_load_explicit(&hardware->flags, memory_order_relaxed);
    double rate = rateOf(hardware);
    if ((bytes != 2 && bytes != 4) || rate <= 0) return;
    static mach_timebase_info_data_t timebase;
    if (!timebase.denom) mach_timebase_info(&timebase);
    Voice *voice = atomic_exchange(&sg_voice, NULL);
    if (voice && !voice->at && (mach_continuous_time() - voice->asked) * (double)timebase.numer / timebase.denom > (voice->alone ? kAloneWait : kVoiceWait) * 1e9) voice->level = 0;   // too late
    BOOL ending = atomic_load(&sg_voiceEnding) || SGPlayerFades();
    if (voice && !voice->at && ending) voice->level = 0;
    BOOL alone = voice && voice->alone && voice->level > 0;
    if (voice) sg_duckSlew = voice->alone ? kAloneSlew : kDuckSlew;
    // A voice said alone waits for the song with the music down already, and once begun it goes on where the song has a gap.
    BOOL waits = alone && !voice->at && !sounds;
    if (waits) sg_duckNow = 0;
    // The song has gone back to its start, and what is left of its old place is over.
    if (alone && ending && !sounds) voice->level = 0;
    if (silent && alone && voice->at) {
        for (UInt32 b = 0; b < data->mNumberBuffers; b++) if (data->mBuffers[b].mData) memset(data->mBuffers[b].mData, 0, data->mBuffers[b].mDataByteSize);
        *flags &= ~kAudioUnitRenderAction_OutputIsSilence;
        silent = NO;
    }
    BOOL isFloat = (format & kAudioFormatFlagIsFloat) != 0;
    UInt32 fraction = (format & kLinearPCMFormatFlagsSampleFractionMask) >> kLinearPCMFormatFlagsSampleFractionShift;
    float duckStep = (float)(1 / (sg_duckSlew * rate)), voiceStep = (float)(1 / (kVoiceSlew * rate));
    for (UInt32 i = 0; i < frames && !silent && !waits; i++) {
        float said = 0;
        BOOL speaking = NO;
        if (voice && voice->level > 0) {
            NSUInteger whole = (NSUInteger)voice->at;
            speaking = !ending && (whole + 1 < voice->count || (alone && voice->at < voice->count + kAloneAfter * voice->rate));
            if (!speaking) voice->level = fmaxf(0, voice->level - voiceStep);
            if (whole + 1 < voice->count) said = (voice->samples[whole] + (voice->samples[whole + 1] - voice->samples[whole]) * (float)(voice->at - whole)) * voice->level;
            voice->at += voice->rate / rate;
        }
        sg_duckNow += fmaxf(-duckStep, fminf((alone && voice->level > 0 ? 0 : speaking ? kUnderVoice : 1) - sg_duckNow, duckStep));
        for (UInt32 b = 0; b < data->mNumberBuffers; b++) {
            AudioBuffer *buffer = &data->mBuffers[b];
            UInt32 channels = MAX(buffer->mNumberChannels, 1u);
            if (!buffer->mData || buffer->mDataByteSize / bytes < frames * channels) continue;
            for (UInt32 c = i * channels; c < (i + 1) * channels; c++) {
                float mixed = SGPCMReadSample(buffer->mData, c, bytes, isFloat, fraction) * sg_duckNow + said;
                writeSample(buffer->mData, c, fmaxf(-1, fminf(mixed, 1)), bytes, isFloat, fraction);
            }
        }
    }
    atomic_store_explicit(&sg_ducking, sg_duckNow != 1, memory_order_relaxed);
    if (!voice) return;
    if (voice->at) atomic_store(&sg_voiceSaid, (uint64_t)voice->number << 32 | (uint32_t)(voice->at / voice->rate * 1000));
    Voice *none = NULL;
    if (voice->level <= 0 || !atomic_compare_exchange_strong(&sg_voice, &none, voice)) atomic_store(&sg_voiceDone, voice);
}

void SGPlayerSpeak(NSData *samples, double rate, BOOL alone) {
    free(atomic_exchange(&sg_voiceDone, NULL));
    atomic_store(&sg_voiceEnding, !samples.length);
    if (!samples.length) return;
    Voice *voice = malloc(sizeof(Voice) + samples.length);
    *voice = (Voice){.rate = rate, .asked = mach_continuous_time(), .number = ++sg_voiceNumber, .alone = alone, .level = 1, .count = samples.length / sizeof(float)};
    memcpy(voice->samples, samples.bytes, samples.length);
    free(atomic_exchange(&sg_voice, voice));
}

double SGPlayerSaid(void) {
    uint64_t said = atomic_load(&sg_voiceSaid);
    return said >> 32 == sg_voiceNumber ? (uint32_t)said / 1000.0 : -1;
}

// On every started output, `refCon` its Output: notes when it has sound, and shifts the pitch on the music's
// when it is not fed by the callback.
static void renderNotification(Output *output, AudioUnitRenderActionFlags *flags, UInt32 frames, AudioBufferList *data, const AudioTimeStamp *timestamp) {
    if (*flags & kAudioUnitRenderAction_PreRender) {
        output->stageControlGen = 0;
        output->bufferBalance = atomic_load_explicit(&sg_balanceTarget, memory_order_relaxed);
        output->musicBuffer = output == atomic_load_explicit(&sg_music, memory_order_relaxed);
        output->filledMusic = NO;
    }
    if (!(*flags & kAudioUnitRenderAction_PostRender) || !data || !data->mNumberBuffers || !frames) return;
    uint32_t work = atomic_load_explicit(&sg_workMask, memory_order_acquire);
    BOOL isMusic = output == atomic_load_explicit(&sg_music, memory_order_relaxed);
    BOOL musicBuffer = output->musicBuffer || isMusic;
    uint64_t controlGen = atomic_load_explicit(&sg_controlGen, memory_order_acquire);
    BOOL controlSettled = (output->settledControlGen == controlGen) && (output->settledMusic == musicBuffer);
    BOOL voice = isMusic && (atomic_load_explicit(&sg_voice, memory_order_relaxed) || atomic_load_explicit(&sg_ducking, memory_order_relaxed));
    if (!voice && !(work & kWorkPostMask) && controlSettled) return;
    if (!voice && !(work & (kWorkPostMask & ~kWorkTiming)) && controlSettled
        && atomic_load_explicit(&output->taken, memory_order_acquire)) return;
    if ((work & kWorkMetering)
        && atomic_load_explicit(&output->running, memory_order_relaxed)
        && atomic_load_explicit(&output->source, memory_order_relaxed)) {
        BOOL sourceMetered = (work & kWorkSourceSelector)
                             && atomic_load_explicit(&output->taken, memory_order_relaxed)
                             && output == music()
                             && atomic_load_explicit(&sg_sourceSelector, memory_order_relaxed);
        if (!sourceMetered && hasSound(&output->hardware, *flags, data))
            atomic_store_explicit(&output->loudAt, mach_absolute_time(), memory_order_relaxed);
    }
    BOOL needAdmission = voice || (work & kWorkPostGateMask) != 0
                         || ((work & kWorkTiming) && !atomic_load_explicit(&output->taken, memory_order_acquire));
    BOOL admitted = needAdmission && SGPlayerBeginProcessing(atomic_load(&output->unit));
    musicBuffer = output->musicBuffer || output == music() || admitted;
    if (admitted) {
        if ((work & kWorkTiming) && !atomic_load(&output->taken) && !(*flags & kAudioUnitRenderAction_OutputIsSilence))
            atomic_fetch_add(&output->nativeFrames, frames);
        if ((work & kWorkPostPitch) && SGRenderGateEnter(&sg_dspGate)) {
            if (sg_dspUnit && !sg_bound.pull && sg_bound.output == output && verifiedFormat(output))
                shiftInPlace(sg_dspUnit, &output->hardware, flags, frames, data);
            SGRenderGateLeave(&sg_dspGate);
        }
    }
    // The shared render gate serializes the voice across output handoffs. Output control applies the sleep fade to both.
    if (voice && admitted) mixVoice(&output->hardware, flags, frames, data, hasSound(&output->hardware, *flags, data));
    SGPlayerOutputEffects effects = (admitted && (work & kWorkEffects))
        ? atomic_load_explicit(&sg_outputEffects, memory_order_acquire) : NULL;
    if (!controlSettled || effects || output->settledMusic != musicBuffer)
        applyOutputControl(output, flags, frames, data, musicBuffer, effects, timestamp);
    work = atomic_load_explicit(&sg_workMask, memory_order_acquire);
    BOOL muted = (work & kWorkHoldMute) && atomic_load_explicit(&sg_holdMuted, memory_order_acquire);
    if (work & kWorkDJMute) {
        uint64_t until = atomic_load_explicit(&sg_muteUntilNS, memory_order_acquire);
        if (until && (musicBuffer || output->filledMusic)) {
            if (clock_gettime_nsec_np(CLOCK_UPTIME_RAW) < until) muted = YES;
            else if (atomic_compare_exchange_strong_explicit(&sg_muteUntilNS, &until, 0,
                                                             memory_order_acq_rel, memory_order_relaxed)) {
                signalMuteExpired();
            }
        }
    }
    if (muted) {
        silence(data);
        *flags |= kAudioUnitRenderAction_OutputIsSilence;
    }
    if (work & kWorkReader) {
        if (!admitted) admitted = SGPlayerBeginProcessing(atomic_load(&output->unit));
        if (admitted) {
            SGPlayerOutputProcessor reader = atomic_load_explicit(&sg_outputReader, memory_order_acquire);
            if (reader) reader(flags, frames, data);
        }
    }
    if (admitted) SGPlayerEndProcessing();
}

static OSStatus rendered(void *refCon, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *timestamp, UInt32 bus,
                         UInt32 frames, AudioBufferList *data) {
    Output *output = refCon;
    if (bus != 0) return noErr;
    if (enterRender(output)) {
        renderNotification(output, flags, frames, data, timestamp);
        atomic_store_explicit(&output->renderOwner, NULL, memory_order_release);
    } else if ((*flags & kAudioUnitRenderAction_PostRender) && data) {
        // Never deliver uncontrolled audio during a route change.
        silence(data);
        *flags |= kAudioUnitRenderAction_OutputIsSilence;
    }
    return noErr;
}
