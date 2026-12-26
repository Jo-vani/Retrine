#import <pthread.h>
#import <stdatomic.h>
#import "SGSingEngine.h"
#import "SGSingSeparator.h"
#import "SGSingStage.h"
#import "Shared/Player/SGOutputControl.h"

enum { kMaxRate = kSGSingMaxRate, kRing = 10 * kMaxRate, kFilterHz = 400, kPadding = kMaxRate / kFilterHz };
static const unsigned rates[] = {kSGSingRate, 48000, 88200, kMaxRate};
enum { kRates = sizeof rates / sizeof rates[0] };

typedef struct {
    unsigned step, phases, radius;
    float *weights;
} Resampler;

typedef struct {
    unsigned rate, ticks, window, hop, block, reserve, edge;
    Resampler down, up;
} ClientRate;

// A centered Blackman-Harris sinc at 21 kHz. The 5 ms support puts the first
// stopband null about 800 Hz from cutoff. Phase zero is centered on input[0],
// not delayed by the half-filter length.
static bool prepareFilter(Resampler *filter, unsigned input, unsigned output) {
    unsigned divisor = input, b = output;
    while (b) {
        unsigned remainder = divisor % b;
        divisor = b;
        b = remainder;
    }
    unsigned phases = output / divisor, radius = (input + kFilterHz - 1) / kFilterHz;
    *filter = (Resampler){input / divisor, phases, radius, calloc(phases * 2 * radius, sizeof(float))};
    if (!filter->weights) return false;
    for (unsigned phase = 0; phase < phases; phase++) {
        float *weights = filter->weights + phase * 2 * radius;
        double sum = 0;
        for (unsigned i = 0; i < 2 * radius; i++) {
            double d = (double)i + 1 - radius - (double)phase / phases;
            double a = M_PI * d / radius, x = 2 * M_PI * 21000 * d / input;
            double window = 0.35875 + 0.48829 * cos(a) + 0.14128 * cos(2*a) + 0.01168 * cos(3*a);
            weights[i] = fabs(d) < radius ? window * (x ? sin(x) / x : 1) : 0;
            sum += weights[i];
        }
        for (unsigned i = 0; i < 2 * radius; i++) weights[i] /= sum;
    }
    return true;
}

static void convertWindow(const Resampler *filter, const float *input, float *output, unsigned count) {
    unsigned taps = filter->radius * 2;
    for (unsigned i = 0, time = 0; i < count; i++, time += filter->step) {
        const float *samples = input + time / filter->phases + 1 - filter->radius;
        const float *weights = filter->weights + (time % filter->phases) * taps;
        double sum = 0;
#pragma clang loop vectorize(enable)
        for (unsigned j = 0; j < taps; j++) sum += (double)samples[j] * weights[j];
        output[i] = sum;
    }
}
// The lead asked for over a window: this many times the model's average time, and this much more. Just before each
// window lands, the vocals separated ahead of what plays are down to half the model's time and the spare, which must
// stay above the reserve with room for a window that comes in late.
static const double kLeadPerModelTime = 1.5, kLeadSpare = 0.75;
// The vocals come in and go out over this long, so the switch and the lead filling do not click.
static const float kFadeSeconds = 0.1f;
// A start has no vocals to subtract yet. -20 dB keeps the song audible without a full-volume vocal entrance.
// Duck in 20 ms; crossfade into the separated mix (or back to dry) in kFadeSeconds. Six seconds of rendered audio
// is the whole allowance, including a model still loading: loading it must not renew the quiet hold.
static const float kStartGain = 0.1f, kStartAttackSeconds = 0.02f;
// Changes in what Spotify's clock runs ahead of what plays, kept for SGSingEngineLeadAt: a fill or two's worth, as
// it is read soon after each report; and the moments last asked about, kept for as long as their report stands.
enum { kHistory = 1024, kAsked = 8 };
// Hysteresis, so a model about as fast as the song fades the vocals out once rather than at every window: the mix
// goes back to the song as it is when the vocals separated ahead of what plays fall under the reserve (more than
// the fade), and comes back to them only with a full hop separated ahead, which the lead (a window, 1.5 times the
// model's time and the spare) reaches just as each window lands. Allow one window to fill on startup, then
// budget the wait for the first mix separately from later shortages. A steady mix renews the latter budget.
// While a faster copy is on its way (SGSingEngineHoldBudget) none is spent, and the budget starts full once it is in.
enum { kBehindSeconds = 8 };
// The loudness the Sing page draws: per tenth of a second of the song, kept for the last kLevelSlots of them.
enum { kLevelSlots = 128 };
static const double kLeastKept = 1, kWorthKept = 0.5, kLookAgain = 0.25;
// What the song less its vocals is split into, where the model gives the drums and the bass: they and the rest.
enum { kDrums, kBass, kOther, kInstruments };

struct SGSingEngine {
    ClientRate configs[kRates];
    _Atomic(const ClientRate *) config;
    _Atomic uint64_t sequence, writtenTicks, requested, acknowledged;
    _Atomic uint64_t pinned, reserved;   // oldest input being copied, end of render's write reservation
    float *left, *right;                    // rings, a frame at position p at p % kRing
    float *stemRings[kSGSingMostStems][2];  // the vocals', the drums' and the bass's, silent where the model gives none

    // Positions in frames of Spotify's sound since the engine was made: what was pulled, what was played,
    // and up to where the vocals are in.
    _Atomic uint64_t written, played, ready;
    _Atomic uint64_t base;        // where the worker starts over, at the latest flush
    atomic_uint generation;       // counts the flushes
    atomic_bool on, paused, hasSeparator;
    atomic_bool hasSongs, lastKept, wantsModel;
    _Atomic uint64_t keptTicks, modelTicks;
    atomic_bool mixing, gaveUp;   // the render's, for the stats and Sing.x
    atomic_bool freshBudget;      // switched on again: the render starts the budget over
    atomic_bool budgetHeld;       // a faster copy is on its way: falling behind spends no budget
    _Atomic uint64_t spent;       // the render's `recovering`, for the stats
    _Atomic uint64_t dropped;     // ticks of held sound never played: flushes
    _Atomic uint64_t aheadStops;  // renders whose reading ahead stopped where Spotify's mixer had no sound yet
    // What Spotify's clock had counted past what plays, at each render that changed it (written less played,
    // plus dropped: a flush leaves it as it was), with when; `historyCount` counts the entries made.
    struct { _Atomic double at; _Atomic uint64_t ahead; } history[kHistory];
    _Atomic uint64_t historyCount;
    struct { double when; uint64_t ahead; } asked[kAsked];
    unsigned askedNext;
    atomic_uint levelBits, targetLead;
    atomic_uint instrumentsVersion, instrumentBits[kInstruments];
    SGSingStage *stage;           // where the parts are placed, and the venue
    bool wasBands;
    _Atomic double leadCap;

    // The render thread's own.
    atomic_bool running;
    float amount, vocalsGain, otherGain;
    float startGain;              // gain of the dry side only; the separated side is never attenuated
    bool quietStart;              // until the first mix or the deadline; Behind never rearms it
    uint64_t startFrames;         // rendered frames since switch-on or flush, including time without a model
    float instrumentGain[kInstruments];
    bool established;             // the vocals have been in since the rings last started over or the work resumed
    unsigned filling;             // startup frames allowed for the first window
    bool wasWorking;              // the last render's: working resumed (after a heat hold, a new model) starts over
    uint64_t recovering, steady;  // frames short of vocals since they were in, and frames in with them since
    float faded[kSGStageFrames];  // `amount` at each frame of a stretch the stage runs
    uint64_t ahead;               // the last entry made in `history`

    // The worker's.
    pthread_t worker;
    atomic_bool alive;
    pthread_mutex_t lock;        // the separator, the error, `asked` and the worker's parking predicate
    pthread_cond_t wake;
    dispatch_semaphore_t audio;
    atomic_bool sleeping;
    _Atomic uint64_t dueWritten, duePlayed;
    SGSingMasks *masks;
    struct { uint64_t at; unsigned generation; int count; SGSingPlace places[kSGSingMostPlaces]; } songs;
    atomic_bool playbackPaused;   // parks the worker and suspends budgeting without requesting dry playback
    void *separator;              // retained
    uint64_t separatorEpoch;
    NSString *error;
    struct { _Atomic uint64_t from, to; atomic_uint generation, version; } rest;
    float *window[2], *stems[kSGSingMostStems][2], *modelInput[2], *modelOutput[2];
    bool gaveInstruments;          // a model has given the drums and the bass: their rings are written from then on

    _Atomic uint64_t windows, rested, failures, dryFrames, averageMicroseconds;

    // The worker's loudness of the vocals and the instruments per block, the block's number written last; and the next
    // block it measures.
    struct { _Atomic uint64_t block; atomic_uint generation; _Atomic float rms[SGStageParts]; } levels[kLevelSlots];
    uint64_t nextLevel;
};

static bool readInstruments(SGSingEngine *engine, float gains[kInstruments]) {
    unsigned before = atomic_load(&engine->instrumentsVersion);
    for (int k = 0; k < kInstruments; k++) gains[k] = SGOutputFloat(atomic_load(&engine->instrumentBits[k]));
    return !(before & 1) && before == atomic_load(&engine->instrumentsVersion);
}

#pragma mark - the render thread

static void wakeAudio(SGSingEngine *engine) {
    if (atomic_exchange(&engine->sleeping, false)) dispatch_semaphore_signal(engine->audio);
}

static bool audioDue(SGSingEngine *engine) {
    return atomic_load(&engine->written) >= atomic_load(&engine->dueWritten) && atomic_load(&engine->played) >= atomic_load(&engine->duePlayed);
}

// Starts the rings over where the mixer is now.
static void startOver(SGSingEngine *engine, uint64_t request) {
    const ClientRate *old = atomic_load(&engine->config);
    SGSingStageReset(engine->stage);
    engine->recovering = engine->steady = 0;
    atomic_store(&engine->spent, 0);
    engine->startGain = 1;
    engine->wasWorking = false;
    uint64_t written = atomic_load(&engine->written);
    if (old) atomic_fetch_add(&engine->dropped, (written - atomic_load(&engine->played)) * old->ticks);
    atomic_store(&engine->played, written);
    atomic_store(&engine->base, written);
    atomic_store(&engine->ready, written);
    atomic_store(&engine->acknowledged, request);
    atomic_fetch_add(&engine->generation, 1);
    atomic_store(&engine->lastKept, false);
    atomic_store(&engine->wantsModel, false);
    wakeAudio(engine);
    engine->amount = 0;
    engine->quietStart = true;
    engine->startFrames = 0;
    engine->established = false;
    atomic_store(&engine->mixing, false);
}

// `count` frames from the mixer into the rings at `at`, in up to two runs where the ring wraps. With `kept`, it stops
// at the first part the mixer marks silent and sets the frames before it.
static OSStatus pullInto(SGSingEngine *engine, uint64_t at, uint64_t count, SGSingPull pull, void *context, uint64_t *kept) {
    if (kept) *kept = 0;
    while (count) {
        uint64_t index = at % kRing, run = MIN(count, kRing - index);
        UInt32 sounding = (UInt32)run;
        OSStatus status = pull(context, (UInt32)run, engine->left + index, engine->right + index, kept ? &sounding : NULL);
        if (status != noErr) return status;
        if (kept) *kept += sounding;
        if (sounding < run) return noErr;
        at += run;
        count -= run;
    }
    return noErr;
}

// The gains for a level: the vocals up to 1, then the rest down to nothing at 2.
static void gainsFor(float level, float *vocals, float *other) {
    level = fmaxf(0, fminf(level, 2));
    *vocals = fminf(level, 1);
    *other = level <= 1 ? 1 : 2 - level;
}

// The frames of vocals ahead a start needs: what plays until the next window lands, and twice the reserve, as at one
// reserve they go back and a window can land late; never more than one hop. The window lands once the sound it takes
// is in, at the pace the mixer has given it since the rings started over (up to twice what plays, less where Spotify
// decodes slowly), and the model has run.
static int64_t startsAt(SGSingEngine *engine, const ClientRate *cfg, uint64_t written, uint64_t played, uint64_t ready, UInt32 frames) {
    uint64_t base = atomic_load_explicit(&engine->base, memory_order_relaxed);
    bool kept = atomic_load(&engine->lastKept);
    if ((!kept && !atomic_load(&engine->windows)) || written <= base) return cfg->hop;
    double pace = (double)(written - base) / (double)MAX(played - base, 1);
    double window = kept ? kLeastKept * cfg->rate : cfg->window;
    double missing = fmax(0, (double)ready + window + cfg->down.radius - (double)written) / fmax(pace, 1);
    double model = kept ? 0 : atomic_load(&engine->averageMicroseconds) / 1e6 * cfg->rate;
    return MIN((int64_t)cfg->hop, (int64_t)(missing + model) + cfg->reserve * 2 + frames);
}

OSStatus SGSingEngineRender(SGSingEngine *engine, UInt32 frames, float *left, float *right, SGSingPull pull, void *context) {
    // Larger than any slice an output asks for, and more than the rings leave room for: passed as it is.
    const ClientRate *cfg = atomic_load(&engine->config);
    if (!cfg || !frames || frames > cfg->rate / 4) return pull(context, frames, left, right, NULL);
    bool on = atomic_load_explicit(&engine->on, memory_order_relaxed);
    uint64_t request = atomic_load(&engine->requested);
    if (request != atomic_load(&engine->acknowledged) || (!engine->running && on)) {
        atomic_fetch_add(&engine->sequence, 1);
        startOver(engine, request);
        engine->running = on;
        atomic_fetch_add(&engine->sequence, 1);
    }
    if (!engine->running) return pull(context, frames, left, right, NULL);
    if (atomic_exchange_explicit(&engine->freshBudget, false, memory_order_relaxed)) {
        engine->wasWorking = false;
        engine->quietStart = true;
        engine->startFrames = 0;
    }

    uint64_t written = atomic_load_explicit(&engine->written, memory_order_relaxed);
    uint64_t played = atomic_load_explicit(&engine->played, memory_order_relaxed);
    uint64_t held = written - played;
    bool hasSeparator = atomic_load_explicit(&engine->hasSeparator, memory_order_relaxed);
    bool working = on && !atomic_load_explicit(&engine->paused, memory_order_relaxed)
                   && (hasSeparator || atomic_load_explicit(&engine->hasSongs, memory_order_relaxed))
                   && !atomic_load_explicit(&engine->gaveUp, memory_order_relaxed);
    // Separating: up to twice what plays while the lead fills, half while a shorter target is reached. Not separating
    // (off, held, given up, no model), what plays: the lead held plays on as it is, nothing skipped, until a flush
    // (Spotify seeks, skips, stops, or Sing.x seeks it back to what is heard at a pause), and none is built. Either way
    // never more than the cap, which it drains down to at half speed, every frame still played.
    // The acquire of requested above also observes the cap set before a command's flush.
    double seconds = atomic_load_explicit(&engine->leadCap, memory_order_relaxed);
    int64_t cap = seconds * cfg->rate < kRing ? (int64_t)(seconds * cfg->rate) : kRing;
    int64_t target = atomic_load_explicit(&engine->targetLead, memory_order_relaxed);
    bool capped = cap < target;
    int64_t want = MIN(working ? target : (int64_t)held, cap) - (int64_t)held;
    int64_t count = (int64_t)frames + MAX(-(int64_t)frames / 2, MIN(want, (int64_t)frames));
    count = MAX(count, (int64_t)frames - (int64_t)held);
    count = MIN(count, (int64_t)(kRing - cfg->window) - (int64_t)held);
    if (count > 0) {
        atomic_store(&engine->reserved, written + count);
        uint64_t pinned = atomic_load(&engine->pinned);
        // A suspended copier must never block audio or race a full lap of the ring.
        if (pinned != UINT64_MAX && written + count > pinned + kRing) {
            atomic_fetch_add(&engine->sequence, 1);
            startOver(engine, request);
            atomic_fetch_add(&engine->sequence, 1);
            return pull(context, frames, left, right, NULL);
        }
        // What this render plays and the lead does not hold is pulled whatever it is. The rest reads ahead, and a part of
        // it the mixer marks silent is sound Spotify has not decoded yet: it is not taken into the lead, and reading ahead
        // stops there until the next render.
        uint64_t need = (uint64_t)MIN(count, MAX(0, (int64_t)frames - (int64_t)held)), ahead = 0;
        OSStatus status = pullInto(engine, written, need, pull, context, NULL);
        if (status == noErr && (uint64_t)count > need) {
            pullInto(engine, written + need, (uint64_t)count - need, pull, context, &ahead);
            if (ahead < (uint64_t)count - need) atomic_fetch_add_explicit(&engine->aheadStops, 1, memory_order_relaxed);
        }
        if (status != noErr) {
            memset(left, 0, frames * sizeof(float));
            memset(right, 0, frames * sizeof(float));
            return status;
        }
        written += need + ahead;
    }

    uint64_t ready = atomic_load_explicit(&engine->ready, memory_order_acquire);
    int64_t ahead = (int64_t)ready - (int64_t)played;
    // Work that resumes (cooled down, a model loaded again) has no vocals ahead yet: that is a start, not falling behind.
    if (working && !engine->wasWorking) {
        engine->established = false;
        engine->filling = cfg->window;
        engine->recovering = engine->steady = 0;
    }
    engine->wasWorking = working;
    bool mixing = atomic_load_explicit(&engine->mixing, memory_order_relaxed);
    if (mixing && (!working || ahead < (int64_t)(cfg->reserve + frames))) {
        mixing = false;
        engine->steady = 0;
    } else if (!mixing && working && ahead >= (engine->established ? cfg->hop : startsAt(engine, cfg, written, played, ready, frames))) {
        mixing = true;
    }
    unsigned budget = kBehindSeconds * cfg->rate;
    if (mixing) {
        engine->steady += frames;
        if (!engine->established || engine->steady >= budget) engine->recovering = 0;
        engine->established = true;
        engine->filling = 0;
    } else if (capped || !hasSeparator || atomic_load_explicit(&engine->budgetHeld, memory_order_relaxed)) {
        // Short of vocals for the cap, not the model: none of the budget is spent.
        engine->recovering = 0;
    } else if (working && !atomic_load_explicit(&engine->playbackPaused, memory_order_relaxed)) {
        unsigned fill = MIN(engine->filling, frames);
        engine->filling -= fill;
        engine->recovering += frames - fill;
        if (engine->recovering >= budget) atomic_store_explicit(&engine->gaveUp, true, memory_order_relaxed);
    }
    atomic_store_explicit(&engine->mixing, mixing, memory_order_relaxed);
    atomic_store_explicit(&engine->spent, engine->recovering, memory_order_relaxed);
    // First success ends the start, even if the model subsequently falls behind. Do not rearm when a model loads
    // or a pause ends: only an explicit switch-on or flush gets another bounded quiet start.
    if (mixing) engine->quietStart = false;
    float vocalsTo, otherTo;
    float level = SGOutputFloat(atomic_load(&engine->levelBits));
    gainsFor(level, &vocalsTo, &otherTo);
    bool quiet = on && level != 1 && !atomic_load_explicit(&engine->paused, memory_order_relaxed)
                 && !atomic_load_explicit(&engine->gaveUp, memory_order_relaxed) && engine->quietStart;
    float vocalsStep = (vocalsTo - engine->vocalsGain) / frames, otherStep = (otherTo - engine->otherGain) / frames;
    // The drums, the bass and the rest at levels of their own: none of it is worked out with all three as the song has them.
    float instrumentTo[kInstruments], instrumentStep[kInstruments];
    if (!readInstruments(engine, instrumentTo)) memcpy(instrumentTo, engine->instrumentGain, sizeof instrumentTo);
    bool balanced = false;
    for (int k = 0; k < kInstruments; k++) {
        instrumentStep[k] = (instrumentTo[k] - engine->instrumentGain[k]) / frames;
        balanced |= instrumentTo[k] != 1 || engine->instrumentGain[k] != 1;
    }
    float rate = cfg->rate, fade = 1.0f / (kFadeSeconds * rate), amountTo = on && mixing ? 1 : 0;

    // Everything home and no venue, the stage is left out.
    bool bands = SGSingStageBands(engine->stage);
    if (bands != engine->wasBands) {
        SGSingStageReset(engine->stage);
        engine->wasBands = bands;
    }
    bool staged = !bands && SGSingStageActs(engine->stage);
    float *in[SGStageParts][2];
    for (int p = 0; p < SGStageParts; p++) in[p][0] = SGSingStageInput(engine->stage, p, 0), in[p][1] = SGSingStageInput(engine->stage, p, 1);
    uint64_t dry = 0;
    for (UInt32 i = 0; i < frames; i++) {
        uint64_t position = played + i, index = position % kRing;
        float x = engine->left[index], y = engine->right[index];
        engine->vocalsGain += vocalsStep;
        engine->otherGain += otherStep;
        bool holding = quiet && engine->startFrames < 6 * cfg->rate;
        if (on && engine->quietStart && engine->startFrames < 6 * cfg->rate) engine->startFrames++;
        // Keep the quiet dry side throughout the crossfade, rather than raising the original vocals while the
        // separated side fades in. Once fully mixed its weight is zero, so restoring its gain is inaudible.
        if (amountTo == 0) {
            float toGain = holding ? kStartGain : 1;
            float step = (1 - kStartGain) / ((holding ? kStartAttackSeconds : kFadeSeconds) * cfg->rate);
            engine->startGain += fmaxf(-step, fminf(toGain - engine->startGain, step));
        }
        for (int k = 0; balanced && k < kInstruments; k++) engine->instrumentGain[k] += instrumentStep[k];
        bool separated = position < ready;
        engine->amount = separated ? engine->amount + fmaxf(-fade, fminf(amountTo - engine->amount, fade)) : 0;
        dry += working && !separated;
        // Past `ready` the stems are the worker's.
        float a = engine->amount, v = separated ? engine->stemRings[0][0][index] : 0, w = separated ? engine->stemRings[0][1][index] : 0;
        const float *gain = engine->instrumentGain;
        if (a == 1) engine->startGain = 1;
        if (staged) {
            // Each part at its level, for the stage to place; the song as it came goes with them.
            int at = i % kSGStageFrames;
            float restLeft = x - v, restRight = y - w;
            for (int k = 0; k < kOther; k++) {
                float l = separated ? engine->stemRings[1 + k][0][index] : 0, r = separated ? engine->stemRings[1 + k][1][index] : 0;
                restLeft -= l, restRight -= r;
                in[SGStageDrums + k][0][at] = l * gain[k] * engine->otherGain;
                in[SGStageDrums + k][1][at] = r * gain[k] * engine->otherGain;
            }
            in[SGStageOther][0][at] = restLeft * gain[kOther] * engine->otherGain;
            in[SGStageOther][1][at] = restRight * gain[kOther] * engine->otherGain;
            in[SGStageVoice][0][at] = v * engine->vocalsGain;
            in[SGStageVoice][1][at] = w * engine->vocalsGain;
            engine->faded[at] = a;
            left[i] = x * engine->startGain;
            right[i] = y * engine->startGain;
            if (at == kSGStageFrames - 1 || i == frames - 1) {
                SGSingStageRun(engine->stage, rate, left + i - at, right + i - at, engine->faded, at + 1);
            }
        } else if (separated) {
            // The song less its vocals, as it came and as it is to sound.
            float songLeft = x - v, songRight = y - w, restLeft = songLeft, restRight = songRight;
            if (balanced) {
                // Each at its gain; the rest is what the drums and the bass leave.
                restLeft *= gain[kOther], restRight *= gain[kOther];
                for (int k = 0; k < kOther; k++) {
                    restLeft += (gain[k] - gain[kOther]) * engine->stemRings[1 + k][0][index];
                    restRight += (gain[k] - gain[kOther]) * engine->stemRings[1 + k][1][index];
                }
            }
            float dryGain = (1 - a) * (engine->startGain - 1);
            left[i] = x + x * dryGain + a * (engine->vocalsGain * v - v + (engine->otherGain * restLeft - songLeft));
            right[i] = y + y * dryGain + a * (engine->vocalsGain * w - w + (engine->otherGain * restRight - songRight));
        } else {
            left[i] = x * engine->startGain;
            right[i] = y * engine->startGain;
        }
    }
    if (bands) SGSingStageRunBands(engine->stage, rate, left, right, frames);
    engine->vocalsGain = vocalsTo;
    engine->otherGain = otherTo;
    for (int k = 0; k < kInstruments; k++) engine->instrumentGain[k] = instrumentTo[k];
    played += frames;
    atomic_fetch_add(&engine->sequence, 1);
    atomic_fetch_add(&engine->writtenTicks, (written - atomic_load(&engine->written)) * cfg->ticks);
    atomic_store(&engine->written, written);
    atomic_store(&engine->played, played);
    if (dry) atomic_fetch_add_explicit(&engine->dryFrames, dry, memory_order_relaxed);
    uint64_t counted = (written - played) * cfg->ticks + atomic_load_explicit(&engine->dropped, memory_order_relaxed);
    if (counted != engine->ahead) {
        engine->ahead = counted;
        uint64_t n = atomic_load_explicit(&engine->historyCount, memory_order_relaxed);
        atomic_store_explicit(&engine->history[n % kHistory].at, CFAbsoluteTimeGetCurrent(), memory_order_relaxed);
        atomic_store_explicit(&engine->history[n % kHistory].ahead, counted, memory_order_relaxed);
        atomic_store_explicit(&engine->historyCount, n + 1, memory_order_release);
    }
    // The lead given back and the vocals faded out: a straight pull from the next render on.
    if (!on && played == written && engine->startGain == 1) engine->running = false;
    atomic_fetch_add(&engine->sequence, 1);
    if (atomic_load(&engine->sleeping) && audioDue(engine)) wakeAudio(engine);
    return noErr;
}

uint64_t SGSingEngineBufferedFrames(SGSingEngine *engine) {
    return atomic_load_explicit(&engine->written, memory_order_relaxed) -
        atomic_load_explicit(&engine->played, memory_order_relaxed);
}

#pragma mark - the worker

// The lead that keeps the vocals in ahead of what plays: a window, then the model's time and some spare.
static void updateTarget(SGSingEngine *engine, const ClientRate *cfg, double modelSeconds) {
    double seconds = 2 + modelSeconds * kLeadPerModelTime + kLeadSpare;
    atomic_store(&engine->targetLead, (unsigned)(cfg->rate * fmax(2.5, fmin(seconds, 6))));
}

// The loudness (RMS of both channels) of the vocals and of each instrument, per block not measured yet from `start`, where
// the window just separated begins, to `ready`; read from the worker's own copy of the window and its stems, as the
// render may have pulled new sound over the rings there while the model ran.
static void measureLevels(SGSingEngine *engine, const ClientRate *cfg, unsigned generation, uint64_t start, int stems, unsigned hop) {
    unsigned block = cfg->block;
    engine->nextLevel = MAX(engine->nextLevel, (start + block - 1) / block);
    // Finish the block crossing `ready` too: the window's overlap holds its remaining samples.
    // Otherwise an unaligned hop leaves that block unfinished here and skips it at the next window's start.
    for (; engine->nextLevel * block < start + hop; engine->nextLevel++) {
        double vocals = 0, instruments[kInstruments] = {0};
        for (uint64_t p = engine->nextLevel * block; p < (engine->nextLevel + 1) * block; p++) {
            uint64_t i = p - start;
            float v = engine->stems[0][0][i], w = engine->stems[0][1][i], x = engine->window[0][i] - v, y = engine->window[1][i] - w;
            vocals += v * v + w * w;
            for (int s = 1; s < stems; s++) {
                v = engine->stems[s][0][i], w = engine->stems[s][1][i];
                instruments[s - 1] += v * v + w * w;
                x -= v, y -= w;
            }
            instruments[kOther] += x * x + y * y;
        }
        __typeof__(engine->levels[0]) *slot = &engine->levels[engine->nextLevel % kLevelSlots];
        atomic_store(&slot->block, 0);
        atomic_store(&slot->generation, generation);
        atomic_store(&slot->rms[0], sqrt(vocals / (2 * block)));
        for (int k = 0; k < kInstruments; k++) atomic_store(&slot->rms[1 + k], sqrt(instruments[k] / (2 * block)));
        atomic_store(&slot->block, engine->nextLevel + 1);
    }
}

static bool copyWindow(SGSingEngine *engine, const ClientRate *cfg, uint64_t start, uint64_t base, unsigned length) {
    unsigned pad = cfg->down.radius, before = MIN(start - base, pad);
    uint64_t first = start - before;
    atomic_store(&engine->pinned, first);
    // Paired with render's reserve-then-check: one side must see the other's reservation.
    if (atomic_load(&engine->reserved) > first + kRing) {
        atomic_store(&engine->pinned, UINT64_MAX);
        return false;
    }
    unsigned count = before + length + pad, index = first % kRing, run = MIN(count, kRing - index);
    for (int c = 0; c < 2; c++) {
        const float *ring = c ? engine->right : engine->left;
        float *window = engine->window[c];
        memcpy(window - before, ring + index, run * sizeof(float));
        memcpy(window - before + run, ring, (count - run) * sizeof(float));
        if (length < cfg->window) memset(window + length + pad, 0, (cfg->window - length) * sizeof(float));
        for (int i = before + 1; i <= (int)pad; i++) window[-i] = window[i - 2 * (int)before];
    }
    atomic_store(&engine->pinned, UINT64_MAX);
    return true;
}

static BOOL separateWindow(SGSingEngine *engine, const ClientRate *cfg, SGSingSeparator *separator, int stems,
                           bool recalled, bool silent, bool *keep, NSError **error) {
    bool convert = cfg->rate != kSGSingRate;
    float **input = convert ? engine->modelInput : engine->window;
    for (int s = 0; s < stems; s++) {
        float **output = convert ? engine->modelOutput : engine->stems[s];
        if (silent) for (int c = 0; c < 2; c++) memset(output[c], 0, kSGSingWindowFrames * sizeof(float));
        else if (recalled) for (int c = 0; c < 2; c++) memcpy(output[c], SGSingMasksPart(engine->masks, s, c), kSGSingWindowFrames * sizeof(float));
        else if (s) [separator readStem:s left:output[0] right:output[1]];
        else if (![separator separateLeft:input[0] right:input[1] vocalsLeft:output[0] vocalsRight:output[1] error:error]) return NO;
        for (int c = 0; c < 2; c++) {
            float *v = output[c];
            for (int i = 0; i < kSGSingWindowFrames; i++) if (!isfinite(v[i])) v[i] = 0, *keep = false;
            if (!convert) continue;
            for (int i = 1; i <= (int)cfg->up.radius; i++) {
                v[-i] = v[i];
                v[kSGSingWindowFrames - 1 + i] = v[kSGSingWindowFrames - 1 - i];
            }
            convertWindow(&cfg->up, v, engine->stems[s][c], cfg->window);
            for (unsigned i = 0; i < cfg->window; ++i)
                if (!isfinite(engine->stems[s][c][i])) engine->stems[s][c][i] = 0, *keep = false;
        }
        if (*keep) SGSingMasksAdd(engine->masks, s, output[0], output[1]);
    }
    return YES;
}

// Whether the `span` frames at `start` are all in a break: no vocals to take out, so the model does not run.
static bool inBreak(SGSingEngine *engine, unsigned generation, uint64_t start, uint64_t span) {
    unsigned version = atomic_load(&engine->rest.version);
    bool in = engine->rest.generation == generation && start >= engine->rest.from && start + span <= engine->rest.to;
    return in && !(version & 1) && version == atomic_load(&engine->rest.version);
}

// Arm under the control lock, then recheck both render counters. A simultaneous render must
// observe the flag or its writes must be visible here.
static void waitForAudio(SGSingEngine *engine, unsigned generation, uint64_t written, uint64_t played) {
    atomic_store(&engine->dueWritten, written);
    atomic_store(&engine->duePlayed, played);
    atomic_store(&engine->sleeping, true);
    if (atomic_load(&engine->generation) != generation || audioDue(engine)) {
        if (atomic_exchange(&engine->sleeping, false)) return;
    }
    pthread_mutex_unlock(&engine->lock);
    dispatch_semaphore_wait(engine->audio, DISPATCH_TIME_FOREVER);
    pthread_mutex_lock(&engine->lock);
}

static void notifyWorker(SGSingEngine *engine) {
    wakeAudio(engine);
    pthread_cond_signal(&engine->wake);
}

static void *work(void *argument) {
    SGSingEngine *engine = argument;
    pthread_setname_np("spotifyglass.sing");
    unsigned generation = UINT_MAX;
    uint64_t start = 0, previousEnd = 0, base = 0;
    uint64_t missed = UINT64_MAX, retryAt = 0, failedEpoch = 0;
    for (;;) @autoreleasepool {
        pthread_mutex_lock(&engine->lock);
        SGSingSeparator *separator;
        const ClientRate *cfg;
        uint64_t ready;
        SGSingPlace places[kSGSingMostPlaces] = {0};
        int count;
        unsigned length;
        for (;;) {
            if (!atomic_load(&engine->alive)) {
                pthread_mutex_unlock(&engine->lock);
                return NULL;
            }
            cfg = atomic_load(&engine->config);
            if (!SGSingEngineSeparating(engine) || engine->playbackPaused) {
                pthread_cond_wait(&engine->wake, &engine->lock);
                continue;
            }
            unsigned now = atomic_load(&engine->generation);
            if (now != generation) {
                generation = now;
                start = previousEnd = base = atomic_load(&engine->base);
                engine->nextLevel = 0;
                retryAt = 0;
                missed = UINT64_MAX;
                SGSingMasksReset(engine->masks);
            }
            uint64_t written = atomic_load_explicit(&engine->written, memory_order_acquire);
            uint64_t played = atomic_load_explicit(&engine->played, memory_order_relaxed);
            uint64_t model = engine->hasSongs && missed != start ? 0 : atomic_load(&engine->averageMicroseconds) * cfg->rate / 1000000;
            if (retryAt && failedEpoch == engine->separatorEpoch && played < retryAt) {
                waitForAudio(engine, generation, 0, retryAt);
                continue;
            }
            retryAt = 0;
            bool again = missed == start && !engine->separator;
            uint64_t lookAgain = again ? start + (uint64_t)(kLookAgain * cfg->rate) : 0;
            unsigned least = engine->hasSongs && missed != start && start < played + kLeastKept * cfg->rate ? kLeastKept * cfg->rate : cfg->window;
            uint64_t end = start + least + cfg->down.radius;
            if (written < end || played < lookAgain) {
                waitForAudio(engine, generation, end, lookAgain);
                continue;
            }
            if (start < played && (start + cfg->hop <= played + model || again)) {
                start = previousEnd = played;
                continue;
            }
            length = (unsigned)MIN(cfg->window, written - start - cfg->down.radius);
            ready = atomic_load(&engine->ready);
            if (ready > start || atomic_load(&engine->generation) != generation || !copyWindow(engine, cfg, start, base, length)) continue;
            separator = (__bridge SGSingSeparator *)engine->separator;
            count = engine->songs.generation == generation ? engine->songs.count : 0;
            for (int i = 0; i < count; i++) {
                places[i] = engine->songs.places[i];
                places[i].seconds += ((double)start - engine->songs.at) / cfg->rate;
            }
            break;
        }
        uint64_t separatorEpoch = engine->separatorEpoch;
        pthread_mutex_unlock(&engine->lock);
        CFAbsoluteTime began = CFAbsoluteTimeGetCurrent();
        NSString *failure = nil;
        int stems = separator ? separator.stems : 1;
        bool rests = inBreak(engine, generation, start, length), silent = false, keep = false, recalled = false;
        unsigned overlap = cfg->window - cfg->hop;
        if (rests) {
            for (int c = 0; c < 2 * stems; c++) memset(engine->stems[c / 2][c % 2], 0, length * sizeof(float));
        } else {
            float **input = engine->window;
            if (cfg->rate != kSGSingRate) {
                input = engine->modelInput;
                for (int c = 0; c < 2; c++) convertWindow(&cfg->down, engine->window[c], input[c], kSGSingWindowFrames);
            }
            int samples = (int)((uint64_t)length * kSGSingRate / cfg->rate);
            int64_t at = (int64_t)((start - base) * kSGSingRate / cfg->rate);
            int covered = count ? SGSingMasksTake(engine->masks, input[0], input[1], samples, at, places, count) : 0;
            recalled = covered >= (int)(kWorthKept * kSGSingRate) + kSGSingWindowFrames - kSGSingEngineHop;
            int heard = count ? SGSingMasksHeard(engine->masks) : kSGSingHeardLittle;
            silent = heard == kSGSingHeardNothing && (length == cfg->window || recalled);
            if (recalled && !silent) {
                length = (unsigned)((uint64_t)covered * cfg->rate / kSGSingRate);
                for (int i = 0; i < count; i++) stems = MAX(stems, places[i].song.stems);
            } else if (!silent && (length < cfg->window || !separator)) {
                missed = start;
                bool known = count > 0;
                for (int i = 0; i < count; i++) known &= places[i].song != nil || places[i].seconds > (double)length / cfg->rate;
                if (!separator && length == cfg->window && known && heard == kSGSingHeardPlace && atomic_load(&engine->generation) == generation)
                    atomic_store(&engine->wantsModel, true);
                continue;
            } else if (separator) {
                for (int i = 0; i < count; i++) {
                    if (![places[i].song.model isEqualToString:separator.identity]) places[i].song = nil;
                    keep |= places[i].song != nil;
                }
                int shared = (kSGSingWindowFrames - kSGSingEngineHop) / 2;
                if (keep) SGSingMasksBegin(engine->masks, input[0], input[1], at, start < previousEnd ? shared : 0,
                                           samples - shared, places, count, stems, !recalled);
            }
            NSError *error;
            if (!separateWindow(engine, cfg, separator, stems, recalled, silent, &keep, &error)) failure = SGSingModelErrorText(error) ?: SGL(@"settings.karaoke.error.prediction", @"The voice model could not process the song.");
        }
        unsigned hop = length - overlap;
        double took = CFAbsoluteTimeGetCurrent() - began;
        pthread_mutex_lock(&engine->lock);
        if (atomic_load(&engine->generation) != generation || separatorEpoch != engine->separatorEpoch) {
            pthread_mutex_unlock(&engine->lock);
            continue;
        }
        engine->error = failure;
        if (failure) {
            atomic_fetch_add(&engine->failures, 1);
            failedEpoch = separatorEpoch;
            retryAt = atomic_load(&engine->played) + cfg->rate;
            pthread_mutex_unlock(&engine->lock);
            continue;
        }
        atomic_store(&engine->wantsModel, false);
        atomic_store(&engine->lastKept, recalled || !separator);
        if (rests || silent) {
            atomic_fetch_add(&engine->rested, 1);
        } else if (recalled) {
            atomic_fetch_add(&engine->keptTicks, (uint64_t)hop * cfg->ticks);
        } else {
            atomic_fetch_add(&engine->modelTicks, (uint64_t)hop * cfg->ticks);
            uint64_t average = atomic_load(&engine->averageMicroseconds);
            average = llround(atomic_load(&engine->windows) ? average * 0.8 + took * 1e6 * 0.2 : took * 1e6);
            // The time before the count: the render reads the time once a window is counted.
            atomic_store(&engine->averageMicroseconds, average);
            atomic_fetch_add(&engine->windows, 1);
            updateTarget(engine, cfg, average / 1e6);
        }
        engine->gaveInstruments |= stems > 1;
        for (int s = 0; s < (engine->gaveInstruments ? kSGSingMostStems : 1); s++) {
            for (int c = 0; c < 2; c++) {
                float *ring = engine->stemRings[s][c], *stem = engine->stems[s][c];
                for (unsigned i = 0; i < length - cfg->edge; i++) {
                    uint64_t position = start + i, index = position % kRing;
                    float value = s < stems ? stem[i] : 0;
                    if (position < previousEnd) {
                        float a = i < cfg->edge ? 0 : (float)(i - cfg->edge) / (cfg->window - cfg->hop - 2 * cfg->edge);
                        value = ring[index] * (1 - a) + value * a;
                    }
                    ring[index] = value;
                    if (s < stems) stem[i] = value;
                }
            }
        }
        measureLevels(engine, cfg, generation, start - base, stems, hop);
        previousEnd = start + length - cfg->edge;
        start += hop;
        // A concurrent render flush moves ready to written, strictly beyond the old hop.
        atomic_compare_exchange_strong(&engine->ready, &ready, start);
        pthread_mutex_unlock(&engine->lock);
        if (keep) SGSingMasksKeep(engine->masks);
    }
}

#pragma mark - any thread

bool SGSingEngineSupportsRate(double rate) {
    for (unsigned i = 0; i < kRates; i++) if (rates[i] == rate) return true;
    return false;
}

void SGSingEngineChangeOutput(SGSingEngine *engine, double rate) {
    const ClientRate *cfg = NULL;
    for (unsigned i = 0; i < kRates; i++) if (rates[i] == rate) cfg = &engine->configs[i];
    pthread_mutex_lock(&engine->lock);
    engine->error = nil;
    atomic_fetch_add(&engine->sequence, 1);
    startOver(engine, atomic_load(&engine->requested));
    engine->running = false;
    atomic_store(&engine->config, cfg);
    if (cfg) updateTarget(engine, cfg, atomic_load(&engine->windows) ? atomic_load(&engine->averageMicroseconds) / 1e6 : 1);
    atomic_fetch_add(&engine->sequence, 1);
    notifyWorker(engine);
    pthread_mutex_unlock(&engine->lock);
}

SGSingEngine *SGSingEngineCreate(void) {
    SGSingEngine *engine = calloc(1, sizeof *engine);
    if (!engine) return NULL;
    if (pthread_mutex_init(&engine->lock, NULL) != 0) {
        free(engine);
        return NULL;
    }
    if (pthread_cond_init(&engine->wake, NULL) != 0) {
        pthread_mutex_destroy(&engine->lock);
        free(engine);
        return NULL;
    }
    engine->left = calloc(kRing, sizeof(float));
    engine->right = calloc(kRing, sizeof(float));
    engine->audio = dispatch_semaphore_create(0);
    engine->masks = SGSingMasksCreate();
    bool made = engine->left && engine->right && engine->audio && engine->masks;
    for (int c = 0; c < 2; c++) {
        engine->window[c] = calloc(2 * (kMaxRate + kPadding), sizeof(float));
        engine->modelInput[c] = calloc(kSGSingWindowFrames, sizeof(float));
        engine->modelOutput[c] = calloc(kSGSingWindowFrames + 2 * kPadding, sizeof(float));
        if (engine->window[c]) engine->window[c] += kPadding;
        if (engine->modelOutput[c]) engine->modelOutput[c] += kPadding;
        made &= engine->window[c] && engine->modelInput[c] && engine->modelOutput[c];
        for (int s = 0; s < kSGSingMostStems; s++) {
            made &= (engine->stemRings[s][c] = calloc(kRing, sizeof(float))) != NULL;
            made &= (engine->stems[s][c] = calloc(2 * kMaxRate, sizeof(float))) != NULL;
        }
    }
    for (int k = 0; k < kInstruments; k++) engine->instrumentGain[k] = 1;
    SGSingEngineSetInstruments(engine, 1, 1, 1);
    engine->vocalsGain = engine->otherGain = 1;
    storeFloat(&engine->levelBits, 1);
    engine->startGain = 1;
    made &= (engine->stage = SGSingStageCreate()) != NULL;
    for (unsigned i = 0; i < kRates; i++) {
        unsigned rate = rates[i];
        ClientRate *cfg = &engine->configs[i];
        *cfg = (ClientRate){.rate = rate, .ticks = kSGSingTicksPerSecond / rate, .window = 2 * rate,
                            .hop = (uint64_t)kSGSingEngineHop * rate / kSGSingRate,
                            .block = rate / 10, .reserve = 12 * rate / 100};
        if (rate != kSGSingRate) {
            if (!prepareFilter(&cfg->down, rate, kSGSingRate) || !prepareFilter(&cfg->up, kSGSingRate, rate)) {
                SGSingEngineDestroy(engine);
                return NULL;
            }
            cfg->edge = (cfg->up.radius * rate + kSGSingRate - 1) / kSGSingRate;
        }
    }
    atomic_store(&engine->config, &engine->configs[0]);
    updateTarget(engine, &engine->configs[0], 1);
    atomic_store(&engine->pinned, UINT64_MAX);
    atomic_store(&engine->leadCap, INFINITY);
    atomic_store(&engine->alive, true);
    if (!made || pthread_create(&engine->worker, NULL, work, engine) != 0) {
        atomic_store(&engine->alive, false);
        engine->worker = NULL;
        SGSingEngineDestroy(engine);
        return NULL;
    }
    return engine;
}

void SGSingEngineDestroy(SGSingEngine *engine) {
    if (!engine) return;
    pthread_mutex_lock(&engine->lock);
    atomic_store(&engine->alive, false);
    notifyWorker(engine);
    pthread_mutex_unlock(&engine->lock);
    if (engine->worker) pthread_join(engine->worker, NULL);
    if (engine->separator) CFRelease(engine->separator);
    for (int i = 0; i < engine->songs.count; i++) engine->songs.places[i].song = nil;
    SGSingMasksDestroy(engine->masks);
    engine->audio = nil;
    engine->error = nil;
    for (int c = 0; c < 2; c++) {
        if (engine->window[c]) free(engine->window[c] - kPadding);
        if (engine->modelOutput[c]) free(engine->modelOutput[c] - kPadding);
        free(engine->modelInput[c]);
    }
    free(engine->left);
    free(engine->right);
    for (int s = 0; s < kSGSingMostStems; s++) {
        for (int c = 0; c < 2; c++) {
            free(engine->stemRings[s][c]);
            free(engine->stems[s][c]);
        }
    }
    SGSingStageFree(engine->stage);
    for (unsigned i = 0; i < kRates; i++) {
        free(engine->configs[i].down.weights);
        free(engine->configs[i].up.weights);
    }
    pthread_cond_destroy(&engine->wake);
    pthread_mutex_destroy(&engine->lock);
    free(engine);
}

void SGSingEngineSetSeparator(SGSingEngine *engine, SGSingSeparator *separator) {
    void *retained = separator ? (void *)CFBridgingRetain(separator) : NULL;
    pthread_mutex_lock(&engine->lock);
    void *old = engine->separator;
    engine->separator = retained;
    atomic_store(&engine->hasSeparator, retained != NULL);
    if (old != retained) {
        engine->separatorEpoch++;
        engine->error = nil;
        atomic_store(&engine->wantsModel, false);
        notifyWorker(engine);
    }
    pthread_mutex_unlock(&engine->lock);
    // Released outside the lock; the worker holds its own reference while it runs one.
    if (old) CFRelease(old);
}

void SGSingEngineSetOn(SGSingEngine *engine, bool on) {
    pthread_mutex_lock(&engine->lock);
    // Switched on again, it tries again with a full budget.
    if (atomic_exchange(&engine->on, on) != on) {
        if (on) {
            atomic_store(&engine->freshBudget, true);
            atomic_store(&engine->gaveUp, false);
        }
        notifyWorker(engine);
    }
    pthread_mutex_unlock(&engine->lock);
}

void SGSingEngineHoldBudget(SGSingEngine *engine, bool held) {
    atomic_store(&engine->budgetHeld, held);
}

bool SGSingEngineGaveUp(SGSingEngine *engine) {
    return atomic_load(&engine->gaveUp);
}

bool SGSingEngineOn(SGSingEngine *engine) {
    return atomic_load(&engine->on);
}

bool SGSingEngineSeparating(SGSingEngine *engine) {
    return engine && atomic_load(&engine->config) && atomic_load(&engine->on) && !atomic_load(&engine->paused)
        && (atomic_load(&engine->hasSeparator) || atomic_load(&engine->hasSongs)) && !atomic_load(&engine->gaveUp);
}

void SGSingEngineSetLevel(SGSingEngine *engine, float level) {
    storeFloat(&engine->levelBits, level);
}

void SGSingEngineSetInstruments(SGSingEngine *engine, float drums, float bass, float other) {
    float gains[kInstruments] = {drums, bass, other};
    atomic_fetch_add(&engine->instrumentsVersion, 1);
    for (int k = 0; k < kInstruments; k++) storeFloat(&engine->instrumentBits[k], isfinite(gains[k]) ? fminf(1, fmaxf(0, gains[k])) : 1);
    atomic_fetch_add(&engine->instrumentsVersion, 1);
}

SGSingStage *SGSingEngineStage(SGSingEngine *engine) {
    return engine->stage;
}

void SGSingEngineSetPaused(SGSingEngine *engine, bool paused) {
    pthread_mutex_lock(&engine->lock);
    if (atomic_exchange(&engine->paused, paused) != paused) notifyWorker(engine);
    pthread_mutex_unlock(&engine->lock);
}

void SGSingEngineSetBreak(SGSingEngine *engine, double from, double to) {
    atomic_fetch_add(&engine->rest.version, 1);
    // The generation before the place in it: a flush between the two leaves the break the old rings', which are gone.
    engine->rest.generation = atomic_load(&engine->generation);
    uint64_t played = atomic_load(&engine->played);
    const ClientRate *cfg = atomic_load(&engine->config);
    double rate = cfg ? cfg->rate : 0;
    bool any = to > from && to > 0 && cfg && atomic_load(&engine->requested) == atomic_load(&engine->acknowledged);
    engine->rest.from = any ? played + (uint64_t)(fmax(0, from) * rate) : 0;
    engine->rest.to = any ? played + (uint64_t)(to * rate) : 0;
    atomic_fetch_add(&engine->rest.version, 1);
}

void SGSingEngineSetSongs(SGSingEngine *engine, const SGSingPlace *songs, int count) {
    pthread_mutex_lock(&engine->lock);
    engine->songs.generation = atomic_load(&engine->generation);
    engine->songs.at = atomic_load(&engine->played);
    if (atomic_load(&engine->requested) != atomic_load(&engine->acknowledged)) count = 0;
    count = MIN(count, kSGSingMostPlaces);
    bool any = false;
    for (int i = 0; i < MAX(count, engine->songs.count); i++) {
        engine->songs.places[i] = i < count ? songs[i] : (SGSingPlace){0};
        any |= engine->songs.places[i].song.savedSeconds > 0;
    }
    engine->songs.count = count;
    if (atomic_exchange(&engine->hasSongs, any) != any) notifyWorker(engine);
    if (!any) atomic_store(&engine->wantsModel, false);
    pthread_mutex_unlock(&engine->lock);
}

bool SGSingEngineWantsModel(SGSingEngine *engine) {
    return engine && atomic_load(&engine->wantsModel);
}

void SGSingEngineSetPlaybackPaused(SGSingEngine *engine, bool paused) {
    pthread_mutex_lock(&engine->lock);
    if (engine->playbackPaused != paused) {
        engine->playbackPaused = paused;
        notifyWorker(engine);
    }
    pthread_mutex_unlock(&engine->lock);
}

void SGSingEngineSetLeadCap(SGSingEngine *engine, double seconds) {
    atomic_store(&engine->leadCap, fmax(0, seconds));
}

void SGSingEngineFlush(SGSingEngine *engine) {
    atomic_fetch_add(&engine->requested, 1);
}

typedef struct {
    const ClientRate *cfg;
    uint64_t written, played, writtenTicks, held, dropped, sequence;
    bool pending, running;
} SingClock;

static SingClock readClock(SGSingEngine *engine) {
    SingClock clock;
    for (;;) {
        clock.sequence = atomic_load(&engine->sequence);
        if (clock.sequence & 1) continue;
        clock.cfg = atomic_load(&engine->config);
        clock.written = atomic_load(&engine->written);
        clock.played = atomic_load(&engine->played);
        clock.writtenTicks = atomic_load(&engine->writtenTicks);
        clock.dropped = atomic_load(&engine->dropped);
        clock.running = atomic_load(&engine->running);
        clock.pending = atomic_load(&engine->requested) != atomic_load(&engine->acknowledged);
        if (clock.sequence == atomic_load(&engine->sequence)) break;
    }
    clock.held = clock.cfg ? (clock.written - clock.played) * clock.cfg->ticks : 0;
    return clock;
}

double SGSingEngineLead(SGSingEngine *engine) {
    if (!engine) return 0;
    SingClock clock = readClock(engine);
    return clock.pending ? 0 : (double)clock.held / kSGSingTicksPerSecond;
}

double SGSingEngineLeadAt(SGSingEngine *engine, CFAbsoluteTime when) {
    if (!engine) return 0;
    pthread_mutex_lock(&engine->lock);
    uint64_t ahead = 0;
    bool known = false;
    for (unsigned i = 0; i < kAsked && !known; i++) {
        if (engine->asked[i].when == when) ahead = engine->asked[i].ahead, known = true;
    }
    SingClock clock = readClock(engine);
    while (!known) {
        // What the clock had counted past what played at `when`: the last entry made by then, none before the first;
        // kept for the next time the same report is read.
        // ponytail: a `when` first asked about more than kHistory changes on reads the oldest kept; Sing.x reads the
        // player's state twice a second while on.
        uint64_t n = atomic_load_explicit(&engine->historyCount, memory_order_acquire);
        for (uint64_t k = n; k > 0 && n - k < kHistory; k--) {
            __typeof__(engine->history[0]) *entry = &engine->history[(k - 1) % kHistory];
            ahead = atomic_load_explicit(&entry->ahead, memory_order_relaxed);
            if (atomic_load_explicit(&entry->at, memory_order_relaxed) <= when) break;
            if (k == 1) ahead = 0;
        }
        if (clock.sequence == atomic_load(&engine->sequence)) {
            engine->asked[engine->askedNext++ % kAsked] = (__typeof__(engine->asked[0])){when, ahead};
            break;
        }
        clock = readClock(engine);
    }
    pthread_mutex_unlock(&engine->lock);
    // Less what was dropped since, which what plays skipped, a flush asked for with it.
    int64_t dropped = clock.dropped + (clock.pending ? clock.held : 0);
    return ((int64_t)ahead - dropped) / (double)kSGSingTicksPerSecond;
}

SGSingEngineStats SGSingEngineReadStats(SGSingEngine *engine) {
    SingClock clock;
    uint64_t ready, spent, target;
    bool mixing;
    do {
        clock = readClock(engine);
        ready = atomic_load(&engine->ready);
        spent = atomic_load(&engine->spent);
        target = atomic_load(&engine->targetLead);
        mixing = atomic_load(&engine->mixing);
    } while (clock.sequence != atomic_load(&engine->sequence));
    double rate = clock.cfg ? clock.cfg->rate : 0;
    return (SGSingEngineStats){
        .lead = clock.pending ? 0 : (double)clock.held / kSGSingTicksPerSecond,
        .targetLead = rate ? target / rate : 0,
        .ready = rate ? ((double)ready - clock.played) / rate : 0,
        .averageMS = atomic_load(&engine->averageMicroseconds) / 1000.0,
        .windows = atomic_load(&engine->windows),
        .rested = atomic_load(&engine->rested),
        .kept = atomic_load(&engine->lastKept),
        .fromCache = (double)atomic_load(&engine->keptTicks) / kSGSingTicksPerSecond,
        .fromModel = (double)atomic_load(&engine->modelTicks) / kSGSingTicksPerSecond,
        .failures = atomic_load(&engine->failures),
        .dryFrames = atomic_load(&engine->dryFrames),
        .dropped = clock.dropped / (double)kSGSingTicksPerSecond,
        .aheadStops = atomic_load(&engine->aheadStops),
        .written = clock.written, .played = clock.played,
        .writtenTicks = clock.writtenTicks, .playedTicks = clock.writtenTicks - clock.held,
        .flushPending = clock.pending, .running = clock.running,
        .mixing = mixing,
        .budgetSpent = rate ? spent / rate : 0,
        .budgetHeld = atomic_load(&engine->budgetHeld),
    };
}

NSString *SGSingEngineError(SGSingEngine *engine) {
    pthread_mutex_lock(&engine->lock);
    NSString *error = engine->error;
    pthread_mutex_unlock(&engine->lock);
    return error;
}

static bool readLevels(SGSingEngine *engine, float *vocals, float *rest, int count, float *parts) {
    uint64_t sequence = atomic_load(&engine->sequence);
    unsigned generation = atomic_load(&engine->generation);
    const ClientRate *cfg = atomic_load(&engine->config);
    uint64_t now = cfg ? (atomic_load(&engine->played) - atomic_load(&engine->base)) / cfg->block : 0;
    float gains[kInstruments];
    bool valid = cfg && !(sequence & 1) && engine->requested == engine->acknowledged
                 && sequence == atomic_load(&engine->sequence) && readInstruments(engine, gains);
    for (int k = 0; k < count; k++) {
        uint64_t block = now + k + 1 - (uint64_t)count;
        __typeof__(engine->levels[0]) *slot = &engine->levels[block % kLevelSlots];
        bool known = valid && now + 1 >= (uint64_t)count - k && slot->block == block + 1 && slot->generation == generation;
        float rms[SGStageParts] = {0}, power = 0;
        if (known) {
            rms[0] = slot->rms[0];
            for (int s = 0; s < kInstruments; s++) {
                float level = rms[1 + s] = slot->rms[1 + s] * gains[s];
                power += level * level;
            }
            known = slot->block == block + 1 && engine->generation == generation;
        }
        if (parts) {
            if (known) memcpy(parts, rms, sizeof rms);
            return known;
        }
        vocals[k] = known ? rms[0] : 0;
        rest[k] = known ? sqrtf(power) : 0;
    }
    return valid;
}

void SGSingEngineReadLevels(SGSingEngine *engine, float *vocals, float *rest, int count) {
    readLevels(engine, vocals, rest, count, NULL);
}

BOOL SGSingEngineReadParts(SGSingEngine *engine, float parts[4]) {
    return readLevels(engine, NULL, NULL, 1, parts);
}
