// Sing on Spotify's sound (Sing.h): the engine put between Spotify's mixer and its output, the voice model
// loaded while the mic is on, Spotify's clock and seeks kept true to what plays, the heat, and what Sing is
// doing for the button and the page.
//
// The engine sits in the chain Speed and pitch takes over (Shared/Player/SpeedPitch.x): its stage is handed
// the mixer's pull, so the engine can pull the mixer ahead of what plays. It takes Spotify's sound as Spotify
// hands it to the music's output, whose format this file reads each time Shared/Player says that output changed,
// started again or changed format (SGPlayerWatchMusicOutput; voice search's unit or a second chain's is not the
// music's): Sing needs a supported client rate and float stereo, planar or packed, and otherwise passes
// it as it is. A new output or a new format drops the sound held ahead, which was in the old one.
//
// The lead is sound Spotify's decoder has handed over and the speaker has not played yet, and Spotify's clock
// counts what the decoder handed over when the player reports. -[SPTPlayerState position] is [self
// positionAsOfTimestamp] run on by the time since [self timestamp] (disassembly at 0x1057735ec, its -1 kept for no
// position), and the player reports on a change (a seek, a pause, a track), not as it plays. So what is heard is the
// reported position less the lead held when that line of the clock began, less what was dropped since, and not
// less the lead now: a lead filling after a report does not move what is heard, and taking it off lagged the lyrics
// by it. A state stamped again on the same line (the same position run on at the same speed) is the same report, so
// the lead is looked up by the line, not by the state's stamp (SGSingLeadOf). positionAsOfTimestamp and position are
// hooked to take that off: the scrubber, the lyrics, the Live Activity and the lock screen follow what is heard. Run on
// (position), the lead comes off after running on and never below 0: the next track is reported as its first frames
// are handed over, with the last one's end still held, and its clock holds at 0 until that end has played rather than
// running on from the title change. A seek, a
// skip or a stop drops the lead (-[SPTEsperantoPlayer seekTo:...] and skipTo...TrackWithOptions:track:loggingParams:
// in the binary's method list, each returning Spotify's own result for the command; the shorter skips are
// trampolines into those two through objc_msgSend, 0x1096da9e4-0x1096daa08), and so does a track changing well
// before the last one ended: something new was played. The next track in the queue coming up to 12 s early is
// crossfade, which keeps it. Until a seek or a skip lands (Spotify reports the target or the new track, or 5 s pass)
// nothing is read ahead, as Spotify's mixer still hands over what came before it; and on the queue's last track the
// lead drains a second before Spotify's decoder reaches the end, where Spotify may stop its output with it held
// (SGSingEngineSetLeadCap).
//
// The engine runs while Karaoke or the stage is on (SGSingRuns), Karaoke's levels only while Karaoke is. The model is
// loaded by SGSingLoader.m, only while Spotify is active and one of them is on, and kept a minute after both are off: a CPU copy, then on Automatic a Neural Engine copy beside it, which runs the windows once it is in. From the thermal state Serious up the engine is held, plays the song as it is and lets the model go,
// unless Ignore heat warnings is on; it loads again once the iPhone is back at Fair. The model is what heats it, so
// Sing does not keep a hot iPhone hot. A model that falls 8 s behind stops Sing for the rest of the song, which then
// plays as it is; Sing tries again with the next track, when the iPhone cools or when Runs on changes, and stays
// stopped after three in a row with no song kept up. While the Neural Engine copy loads (its first compile among
// them), the CPU's falling behind counts for none of that: the song plays with what vocals are in.
// With the vocals as sung, the stage off or doing nothing and the Sing page's lines not on screen, what Sing plays is the song
// itself, so it rests: the engine is held as for the heat and the model kept a minute as for a mic switched off.
// Whenever Sing does not separate (stopped, held, resting, standing aside), the engine plays the sound it holds ahead
// on as it is, dry, and the clock stays corrected for it: letting it go mid-song would skip that much of the song.
// It goes where nothing heard is lost: a seek, a skip, Spotify's output stopping, or a pause, where Spotify is
// seeked back to what was heard (SGSingTrackWatcher), as it is when the headphones it played on go.
//
// Sing stands aside, the model kept, over AirPlay, for what is not a song, and while Spotify plays but its output has
// not rendered for 3 s (another device plays, through Connect). An interruption (a call, Siri, another app's audio)
// holds the worker and keeps the model and the lead for when Spotify plays again, until iOS says it ended or the sound
// comes back; Spotify decides whether it resumes.
//
// The stage's Head tracking listens to Shared/HeadGestures' motion (the app's one CMHeadphoneMotionManager) while the
// stage is on and Spotify plays, and hands the engine the head's yaw off a front that follows where the head points (Recenter,
// 5 s unless set), so the stage drifts back ahead of a head that stays turned and the attitude's own drift never carries
// it off. With no motion (no such headphones, Motion & Fitness not allowed) the stage stays ahead. iOS's own
// spatial audio on the route already holds the whole song in place, so Head tracking stands down for it.
//
// Threading: the render on Spotify's render thread (`stage` below, the chain's name for it, not the Stage page's); Spotify starts its output on a thread of its own; the head's
// motion on HeadGestures' queue; the rest main.
#import <AudioToolbox/AudioToolbox.h>
#import <AVFoundation/AVFoundation.h>
#import <CoreML/CoreML.h>
#import <MediaPlayer/MediaPlayer.h>
#import <objc/runtime.h>
#import <os/lock.h>
#import <pthread.h>
#import <stdatomic.h>
#import "Core/SGCore.h"
#import "Shared/HeadGestures/HeadGestures.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SpeedPitch.h"
#import "Sing.h"
#import "SGSingEngine.h"
#import "SGSingCommands.h"
#import "SGSingLoader.h"
#import "SGSingStems.h"
#import "SGSingSeparator.h"
#import "SingParts.h"

#if SG_DRIVER
// Test builds only: a stand-in for the voice model that hands every window back as all vocals, as harness/sing's does,
// with no model and no heat. The engine reads ahead and builds its lead as it would, and the stage places the
// whole song as the voice, so the clock, the lead and the placing can be checked on a phone too hot for the model.
// pref --key spotifyglass.sing.devStandIn --value 1, then a relaunch.
@interface SGSingWholeSeparator : SGSingSeparator
@end

@implementation SGSingWholeSeparator
- (BOOL)separateLeft:(const float *)left right:(const float *)right vocalsLeft:(float *)vocalsLeft vocalsRight:(float *)vocalsRight error:(NSError **)error {
    memcpy(vocalsLeft, left, kSGSingWindowFrames * sizeof(float));
    memcpy(vocalsRight, right, kSGSingWindowFrames * sizeof(float));
    return YES;
}
@end

static SGSingSeparator *standIn(void) {
    static SGSingSeparator *separator;
    static BOOL on;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        on = SGFlag(@"spotifyglass.sing.devStandIn", NO);
        if (on) separator = [[SGSingWholeSeparator alloc] initWithModel:nil];
        if (on) SGLog(@"sing: STAND-IN: every window is all vocals, no model and no heat hold");
    });
    return separator;
}
#else
static SGSingSeparator *standIn(void) {
    return nil;
}
#endif

// The separator the engine runs: the loader's, or a test build's stand-in.
static SGSingSeparator *separatorNow(void) {
    if (standIn()) return standIn();
    SGSingSeparator *separator = SGSingLoaderSeparator();
    if (separator && !separator.identity) separator.identity = SGSingModelIdentity(SGSingLoaderURLs());
    return separator;
}

static double speedOf(SPTPlayerState *state) {
    double speed = [state respondsToSelector:@selector(playbackSpeed)] ? state.playbackSpeed : 1;
    return speed > 0 ? speed : 1;
}

// The vocals' level until one is chosen: down to a guide.
static const float kDefaultLevel = 0.15f;
// How often what Sing is doing is read while the mic is on.
static const NSTimeInterval kWatchEvery = 0.5;
// A track changing more than this before the last one's end is something new played, not the next track; the next
// track in the queue, up to Spotify's longest crossfade more.
static const double kEndSlack = 2;
static const double kCrossfadeMost = 12;
// Spotify playing with its music output silent this long: it plays on another device.
static const NSTimeInterval kNoOutputFor = 3;

static _Atomic(SGSingEngine *) sg_engine;   // made the first time the mic is on, never freed
static atomic_bool sg_formatTaken;          // Spotify's output is in a format Sing takes
static atomic_bool sg_staged;               // the stage has run: Spotify's sound comes through the chain
static atomic_bool sg_formatRefused;        // the stage was handed buffers it does not take
static atomic_bool sg_outputStarted;        // Spotify has started or connected the music's output
static atomic_bool sg_rendered;             // the stage ran since tick last looked
static atomic_uint_fast64_t sg_engineRenderSequence; // odd while a render can still start holding audio
static os_unfair_lock sg_formatLock = OS_UNFAIR_LOCK_INIT;
static double sg_clientRate;
static BOOL sg_outputReachable;             // Shared/Player watches the music's output for Sing
static BOOL sg_stageInstalled;              // main thread: stage currently published to Shared/Player
static BOOL sg_drainPending;                // main thread: engine may still be draining or ramping
static BOOL sg_drainSawQuiet;               // main thread: observed one engine render pass with written == played
static uint64_t sg_drainLastPlayed;
static uint64_t sg_drainLastRenderCount;
static void reconcileWatch(void);
static void updateHead(void);
static void syncStage(void);
static void updateCap(void);
static os_unfair_lock sg_commandAdmission = OS_UNFAIR_LOCK_INIT;

#pragma mark - the render thread

typedef struct {
    SGPlayerPull pull;
    void *context;
    bool packed;
} ChainPull;

static atomic_bool sg_interleaved;
// The stage gate admits one render. Read-ahead takes up to twice its slice.
static float sg_split[2][kSGSingMaxSlice], sg_packed[4 * kSGSingMaxSlice];
static bool sg_inSingRender;
static void (*sg_finishMix)(uint64_t);

void SGSingAfterMixPull(void (*finish)(uint64_t)) {
    if (sg_inSingRender) sg_finishMix = finish;
    else finish(0);
}

static OSStatus pullChain(void *context, UInt32 frames, float *left, float *right, UInt32 *sounding) {
    ChainPull *chain = context;
    if (chain->packed) {
        if (frames > 2 * kSGSingMaxSlice) return kAudio_ParamError;
        AudioBufferList packed = {1, {{2, frames * 2 * (UInt32)sizeof(float), sg_packed}}};
        OSStatus status = chain->pull(chain->context, frames, &packed, sounding);
        if (status) return status;
        const float *samples = packed.mBuffers[0].mData;
        UInt32 count = sounding ? *sounding : frames;
        if (!samples || count > frames || packed.mBuffers[0].mDataByteSize < count * 2 * sizeof(float)) return kAudio_ParamError;
        for (UInt32 i = 0; i < count; ++i) {
            left[i] = samples[2 * i];
            right[i] = samples[2 * i + 1];
        }
        return noErr;
    }
    struct { AudioBufferList list; AudioBuffer second; } buffers = {{2, {{1, frames * 4, left}}}, {1, frames * 4, right}};
    return chain->pull(chain->context, frames, &buffers.list, sounding);
}

#if SG_DRIVER
static atomic_bool sg_anchorStageActive;
BOOL SGSingAnchorStageActive(void) { return atomic_load(&sg_anchorStageActive); }
#endif

static OSStatus stage(UInt32 frames, AudioBufferList *data, SGPlayerPull pull, void *context, bool gap) {
    SGSingEngine *engine = atomic_load_explicit(&sg_engine, memory_order_acquire);
    #if SG_DRIVER
    atomic_store(&sg_anchorStageActive, false);
    #endif
    if (!engine) return pull(context, frames, data, NULL);
    if (gap) SGSingEngineFlush(engine);
    atomic_store_explicit(&sg_staged, true, memory_order_relaxed);
    atomic_store_explicit(&sg_rendered, true, memory_order_relaxed);
    bool packed = atomic_load_explicit(&sg_interleaved, memory_order_relaxed);
    unsigned channels = packed ? 2 : 1;
    if (!frames || frames > kSGSingMaxSlice) return pull(context, frames, data, NULL);
    BOOL takes = atomic_load_explicit(&sg_formatTaken, memory_order_relaxed) && data->mNumberBuffers == (packed ? 1 : 2);
    for (UInt32 b = 0; takes && b < data->mNumberBuffers; b++) {
        takes = data->mBuffers[b].mData && data->mBuffers[b].mNumberChannels == channels && data->mBuffers[b].mDataByteSize >= frames * channels * sizeof(float);
    }
    takes = takes && (packed || data->mBuffers[0].mData != data->mBuffers[1].mData);
    atomic_store_explicit(&sg_formatRefused, !takes, memory_order_relaxed);
    if (!takes) {
        SGSingEngineFlush(engine);
        return pull(context, frames, data, NULL);
    }
    #if SG_DRIVER
    atomic_store(&sg_anchorStageActive, true);
    #endif
    ChainPull chain = {pull, context, packed};
    float *left = packed ? sg_split[0] : data->mBuffers[0].mData;
    float *right = packed ? sg_split[1] : data->mBuffers[1].mData;
    SGSingStageSetDownstreamLimiter(SGSingEngineStage(engine), context && SGPlayerStageHasOutputLimiter(context));
    atomic_fetch_add(&sg_engineRenderSequence, 1);
    sg_inSingRender = true;
    OSStatus status = SGSingEngineRender(engine, frames, left, right, pullChain, &chain);
    sg_inSingRender = false;
    if (sg_finishMix) {
        sg_finishMix(SGSingEngineBufferedFrames(engine));
        sg_finishMix = NULL;
    }
    if (status == noErr && packed) {
        float *samples = data->mBuffers[0].mData;
        for (UInt32 i = 0; i < frames; ++i) {
            samples[2 * i] = left[i];
            samples[2 * i + 1] = right[i];
        }
    }
    if (status == noErr)
        for (UInt32 b = 0; b < data->mNumberBuffers; b++) data->mBuffers[b].mDataByteSize = frames * channels * sizeof(float);
    atomic_fetch_add(&sg_engineRenderSequence, 1);
    return status;
}

#pragma mark - Spotify's audio thread

static BOOL engineHasBufferedFrames(SGSingEngine *engine) {
    if (!engine) return NO;
    SGSingEngineStats stats = SGSingEngineReadStats(engine);
    return stats.written > stats.played;
}

// Under Shared/Player's lock, one call at a time: the last output and format seen are this function's own.
static void musicOutputChanged(AudioUnit output) {
    static AudioUnit last;
    static AudioStreamBasicDescription lastFormat;
    AudioStreamBasicDescription format = {0};
    BOOL known = output && SGPlayerStageFormat(&format);
    atomic_store_explicit(&sg_outputStarted, output != NULL, memory_order_relaxed);
    BOOL packed = !(format.mFormatFlags & kAudioFormatFlagIsNonInterleaved);
    BOOL takes = known && format.mFormatID == kAudioFormatLinearPCM && SGSingEngineSupportsRate(format.mSampleRate)
                 && (format.mFormatFlags & kAudioFormatFlagIsBigEndian) == kAudioFormatFlagsNativeEndian
                 && format.mChannelsPerFrame == 2 && format.mBitsPerChannel == 32 && (format.mFormatFlags & kAudioFormatFlagIsFloat)
                 && (!format.mBytesPerFrame || format.mBytesPerFrame == (packed ? 2 : 1) * sizeof(float));
    atomic_store(&sg_interleaved, packed);
    BOOL changed = output != last || memcmp(&format, &lastFormat, sizeof format) != 0;
    BOOL takesChanged = takes != atomic_exchange(&sg_formatTaken, takes);
    last = output;
    lastFormat = format;
    if (changed || takesChanged) {
        os_unfair_lock_lock(&sg_formatLock);
        sg_clientRate = takes ? format.mSampleRate : 0;
        SGSingEngine *engine = atomic_load(&sg_engine);
        os_unfair_lock_unlock(&sg_formatLock);
        if (engine) SGSingEngineChangeOutput(engine, sg_clientRate);
        atomic_store(&sg_engineRenderSequence, 0);
        atomic_store(&sg_staged, false);
        atomic_store(&sg_formatRefused, false);
        dispatch_async(dispatch_get_main_queue(), ^{
            updateHead();
            reconcileWatch();
        });
    }
    if (takesChanged || (changed && !takes)) {
        SGLog(@"sing: Spotify hands the music's output %.0f Hz, %u channels, %u bits, flags 0x%x: %@", format.mSampleRate,
              (unsigned)format.mChannelsPerFrame, (unsigned)format.mBitsPerChannel, (unsigned)format.mFormatFlags,
              takes ? @"Sing takes it" : output ? @"not a format Sing takes, its sound passes as it is" : @"no music output now");
    }
}

#pragma mark - the model

static NSString *sg_refused;      // why Sing stands aside for what plays now (AirPlay, not a song); clears by itself

// What stopped it. Falling behind tries again with the next track, when the iPhone cools or when Runs on changes;
// a memory warning with the next track once there is room for the model; this many falls behind in a row, with no
// song kept up between them, stay stopped until the switch goes off and on, so a phone that can never keep up does
// not start and give up all day.
typedef NS_ENUM(NSInteger, SGSingStop) { SGSingStopNone, SGSingStopBehind, SGSingStopMemory, SGSingStopForGood };
static SGSingStop sg_stopKind;
static const int kGiveUpsKept = 3;
static int sg_giveUps;            // falls behind since a song was last kept up
static BOOL sg_sangThisTrack;     // the shared engine kept up at some point during this track

// AirPlay's delay changes as it plays, Spotify playing on another device leaves this iPhone nothing to take the vocals
// from, nor does a podcast or an ad: Sing stands aside, the song plays as it is, and the model is kept for when it can
// run again. Whether that changed.
static NSString *const kOverAirPlay = @"Karaoke does not run over AirPlay, whose delay changes as it plays, so the song plays as it is.";
static NSString *const kElsewhere = @"Spotify plays, but this iPhone has not played any of it for 3 s (it plays on another device), and Karaoke works on "
                                    @"what this iPhone plays itself. It starts once the song plays here.";
static NSString *const kNotASong = @"Karaoke works on songs, and what plays now is not one, so it plays as it is.";
static BOOL sg_elsewhere;         // Spotify plays and its music output has not rendered for 3 s (tick)
static BOOL readRefusal(void) {
    NSString *refused = nil;
    for (AVAudioSessionPortDescription *port in AVAudioSession.sharedInstance.currentRoute.outputs) {
        if ([port.portType isEqualToString:AVAudioSessionPortAirPlay]) refused = kOverAirPlay;
    }
    if (!refused && sg_elsewhere) refused = kElsewhere;
    NSString *uri = SGURIString(SGPlayerState().track.URI);
    if (!refused && uri && ![uri hasPrefix:@"spotify:track:"] && ![uri hasPrefix:@"spotify:local:"]) refused = kNotASong;
    if (refused == sg_refused || [refused isEqualToString:sg_refused]) return NO;
    sg_refused = refused;
    SGLog(@"sing: %@", refused ?: @"runs again: what plays is a song, on this iPhone, not over AirPlay");
    return YES;
}
static BOOL sg_hot;
static BOOL sg_active;            // Spotify is the active app: the only time a load starts
static BOOL sg_leaving, sg_modelNeeded = YES;
static BOOL sg_interrupted;       // a call, Siri or another app's audio holds the session: the worker is held
static CFAbsoluteTime sg_interruptedAt;

static void announce(void) {
    [NSNotificationCenter.defaultCenter postNotificationName:SGSingChangedNotification object:nil];
}

// Runs on: Automatic or CPU only. Automatic is a Neural Engine copy beside the CPU's, on an iPhone with a Neural Engine
// (A12 on): on an iPhone 15 Pro it takes 231-325 ms a window there, against 632-723 ms on the CPU (which keeps up,
// warmer). Once that copy has failed to load, warm up or run a window in this launch, Automatic is the CPU's alone
// until Spotify is opened again or Runs on changes (falling behind is not a failure: that is the budget's, as on any
// copy). A copy past its deadline is not remembered as failed: Core ML carries on compiling a load given up on and
// keeps the result, so the next launch may load it at once.
// The iOS, the app's bundle and the model's folder the Neural Engine copy last loaded on and from: Core ML has kept its
// compiled form, so it loads in seconds. An install moves the bundle (device 2026-10-07: 48-65 s again after each).
static NSString *const kNeuralReadyOn = @"spotifyglass.sing.neuralReadyOn";
static NSString *sg_neuralFailed;   // why the Neural Engine copy is not used for the rest of this launch

static NSInteger runsOn(void) {
    return SGInt(SGKeySingComputeUnits, 0);
}

static BOOL gpuStems(void) {
    return SGSingDevicePolicy() == SGSingForegroundGPU && runsOn() != 1 && !SGSingOn() &&
           SGStageOn() && SGSingChosenModel() == SGSingModelStems && !sg_neuralFailed;
}

static SGStageSource stageSource(void) {
    if (!SGStageOn()) return SGStageDry;
    return SGStageStemRoute(SGHidden(SGKeyStageBands), gpuStems(), sg_active && !sg_leaving,
                            sg_hot, NSProcessInfo.processInfo.lowPowerModeEnabled);
}

static BOOL stageWithoutModel(void) {
    return SGStageOn() && stageSource() != SGStageStems && (!SGSingOn() || SGSingMissing());
}

static NSString *runsOnName(void) {
    return SGSingComputeUnitNames()[runsOn() == 1];
}

static BOOL hasNeuralEngine(void) {
    static int has = -1;
    if (has < 0) {
        has = 0;
        if (@available(iOS 17.0, *)) {
            for (id<MLComputeDeviceProtocol> device in MLAllComputeDevices()) {
                if ([device isKindOfClass:MLNeuralEngineComputeDevice.class]) has = 1;
            }
        }
    }
    return has;
}

// Runs on is Automatic, the iPhone has a Neural Engine, its copy has not failed in this launch, and the model is not the
// old one, which the Neural Engine does not run.
static BOOL neuralWanted(void) {
    return SGSingDevicePolicy() == SGSingStandard && runsOn() != 1 && hasNeuralEngine() && !sg_neuralFailed && !SGSingModelUpdateAvailable();
}

// What Core ML keeps the compiled model for: this iOS, this install and the model's folder, or both of Combined's.
static NSString *neuralCompiled(void) {
    return [NSString stringWithFormat:@"%@ %@ %@", NSProcessInfo.processInfo.operatingSystemVersionString, NSBundle.mainBundle.bundlePath, [[SGSingModelURLs() valueForKey:@"path"] componentsJoinedByString:@" "]];
}

static void wantModel(void) {
    SGSingLoaderWant(SGSingModelURLs(), neuralWanted() || (gpuStems() && stageSource() == SGStageStems));
}

// The Neural Engine copy given up on for the rest of the launch: the CPU's carries on alone.
static void apply(void);
static void neuralFailed(NSString *why) {
    if (sg_neuralFailed) return;
    sg_neuralFailed = why;
    SGLog(@"sing: Neural Engine copy failed (loader state %ld), using CPU for the rest of this launch", (long)SGSingLoaderFastState());
    if (SGSingRuns()) apply();
}

// The first load on this iOS, from this folder, compiles the model for the Neural Engine.
static BOOL preparingNeural(void) {
    return SGSingLoaderFastState() == SGSingFastLoading
           && ![[NSUserDefaults.standardUserDefaults stringForKey:kNeuralReadyOn] isEqualToString:neuralCompiled()];
}

// While the Neural Engine copy loads or warms up, the CPU's falling behind is "not yet", not "cannot": the engine's
// budget is held, so no song is given up and no strike counted, until the copy is in or has failed.
static void holdBudget(SGSingEngine *engine) {
    static BOOL held;
    BOOL hold = SGSingLoaderFastState() == SGSingFastLoading;
    if (engine) SGSingEngineHoldBudget(engine, hold);
    if (hold == held) return;
    held = hold;
    SGLog(@"sing: %@", hold ? @"falling behind spends none of the 8 s while the Neural Engine copy loads" : @"falling behind counts again");
}

// The loader's news: the separator into the engine, the Neural Engine copy loaded (remembered) or failed (the CPU's
// alone from then on).
static void loaderChanged(void) {
    SGSingEngine *engine = atomic_load(&sg_engine);
    if (engine) SGSingEngineSetSeparator(engine, stageWithoutModel() ? nil : separatorNow());
    switch (SGSingLoaderFastState()) {
        case SGSingFastReady:
            if (SGSingDevicePolicy() == SGSingStandard) [NSUserDefaults.standardUserDefaults setObject:neuralCompiled() forKey:kNeuralReadyOn];
            break;
        case SGSingFastFailed: neuralFailed(SGL(@"settings.karaoke.note.neural_reason.not_loaded", @"did not load")); break;
        case SGSingFastTimedOut: neuralFailed([NSString stringWithFormat:SGL(@"settings.karaoke.note.neural_reason.timed_out", @"did not load in %.0f minutes"), SGSingLoaderNeuralDeadline / 60]); break;
        default: break;
    }
    holdBudget(engine);
    updateHead();
    announce();
}

// After an install or an iOS update the Neural Engine copy compiles again (48-65 s on an iPhone 15 Pro), a minute in
// which the mic has only the CPU's copy, which a warm iPhone cannot keep up with. With the model in and the mic off it
// compiles ahead instead, once Spotify has been in front a while with the music paused, the iPhone is below Fair,
// Low Power Mode is off and nothing else loads: compiled while music plays, it heated the iPhone for a minute with
// nobody asking for it. Pausing, cooling down or Low Power Mode going off looks again.
static const NSTimeInterval kPrepareAfter = 15;

static void prepareAhead(void) {
    // What did not compile ahead in this launch: not tried again each time Spotify comes to the front. The mic still tries.
    static NSString *failed;
    NSString *compiled = neuralCompiled();
    if ([compiled isEqualToString:failed]) return;
    if (!SGEnabled(SGKeySingPrepareAhead) || SGSingRuns() || !sg_active || !neuralWanted() || SGSingModelCurrentState() != SGSingModelReady
        || [[NSUserDefaults.standardUserDefaults stringForKey:kNeuralReadyOn] isEqualToString:compiled]) return;
    SPTPlayerState *player = SGPlayerState();
    BOOL playing = player.isPlaying && !player.isPaused;
    if (playing || NSProcessInfo.processInfo.lowPowerModeEnabled || NSProcessInfo.processInfo.thermalState >= NSProcessInfoThermalStateFair) {
        static BOOL told;
        if (!told) SGLog(@"sing: the Neural Engine copy waits to be prepared until the music is paused, the iPhone is cool and Low Power Mode is off "
                         "(%s, thermal state %s%s)", playing ? "playing" : "paused", SGSingThermalName(),
                         NSProcessInfo.processInfo.lowPowerModeEnabled ? ", Low Power Mode" : "");
        told = YES;
        return;
    }
    CFAbsoluteTime began = CFAbsoluteTimeGetCurrent();
    BOOL started = SGSingLoaderPrepareNeural(SGSingModelURLs(), ^(BOOL loaded) {
        if (loaded) [NSUserDefaults.standardUserDefaults setObject:compiled forKey:kNeuralReadyOn];
        else failed = compiled;
        SGLog(@"sing: the Neural Engine copy %@ ahead of the mic in %.0f s, and is let go (thermal state now %s)",
              loaded ? @"is prepared" : @"was not prepared", CFAbsoluteTimeGetCurrent() - began, SGSingThermalName());
        reconcileWatch();
    });
    if (started) {
        SGLog(@"sing: prepares the Neural Engine copy ahead of the mic, for this install");
        reconcileWatch();
    }
}

// Main thread. One look at a time, however many pauses and changes ask for it.
static void prepareAheadSoon(void) {
    static BOOL waiting;
    if (waiting) return;
    waiting = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kPrepareAfter * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        waiting = NO;
        prepareAhead();
    });
}

#pragma mark - the stage

static BOOL sg_headListening;
static CFAbsoluteTime sg_listensSince;
// When the head was last heard, 0 once its motion has stopped. Written on HeadGestures' motion queue.
static _Atomic CFAbsoluteTime sg_headHeard;
// Whether a head turns the stage now (readHead). Main thread.
static BOOL sg_headTurns;
static const CFTimeInterval kHeadGone = 2;
// On HeadGestures' motion queue only.
static SGStageFront sg_front;
// Recenter, read on the motion queue: stored on the main thread.
static _Atomic double sg_frontSeconds = 5;

static void updateRest(void);

static void turnsNow(BOOL turns) {
    if (turns == sg_headTurns) return;
    sg_headTurns = turns;
    SGLog(@"sing: %@", turns ? @"a head turns the stage" : @"no head turns the stage");
    updateRest();
}

// Head tracking is on for headphones to come too, and on the speaker, or with Motion & Fitness off, no motion does: the
// stage then has nothing to follow, and the model may rest. Listening asks nothing of the engine, so motion is heard
// while it rests. Each song that plays on after a pause gives the headphones kHeadGone to send their first again.
static void readHead(void) {
    if (!sg_headListening) return;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    turnsNow(now - atomic_load(&sg_headHeard) < kHeadGone || (sg_headTurns && now - sg_listensSince < kHeadGone));
}

static void headMoved(CMDeviceMotion *motion) {
    CFAbsoluteTime before = atomic_exchange(&sg_headHeard, motion ? CFAbsoluteTimeGetCurrent() : 0);
    if (!before != !motion) dispatch_async(dispatch_get_main_queue(), ^{ readHead(); });
    SGSingEngine *engine = atomic_load_explicit(&sg_engine, memory_order_acquire);
    if (!motion) sg_front.hasFront = false;
    double angle = motion ? SGStageHeadAngle(&sg_front, motion.attitude.yaw, motion.timestamp, sg_frontSeconds) : 0;
    if (engine) SGSingStageSetHead(SGSingEngineStage(engine), (float)angle);
}

// iOS's own spatial audio (Spatialize Stereo, or a spatial headphone's own) on the route.
BOOL SGStageSystemSpatial(void) {
    for (AVAudioSessionPortDescription *port in AVAudioSession.sharedInstance.currentRoute.outputs) {
        if (port.spatialAudioEnabled) return YES;
    }
    return NO;
}

// Listens to the head while the stage turns with it and Spotify plays, and iOS does not hold the song in
// place itself; otherwise the stage goes back ahead (HeadGestures hands a listener taken out nil).
static void updateHead(void) {
    SPTPlayerState *player = SGPlayerState();
    BOOL follows = SGStageOn() && atomic_load(&sg_formatTaken) && !sg_refused && !sg_stopKind && !sg_interrupted
                   && stageSource() != SGStageDry && (stageWithoutModel() || !SGSingMissing()) && SGStageHead();
    BOOL wanted = follows && player.isPlaying && !player.isPaused;
    BOOL listen = wanted && !SGStageSystemSpatial();
    // A pause stops the listening and keeps the rest, so the song plays on with the stage as it was.
    if (!listen && (wanted || !follows)) turnsNow(NO);
    if (listen == sg_headListening) return;
    sg_listensSince = CFAbsoluteTimeGetCurrent();
    sg_headListening = listen;
    SGLog(@"sing: the stage %@", listen ? @"follows the head" : wanted ? @"stands down for iOS's own spatial audio" : @"is ahead");
    SGHeadMotionListen(@"sing", listen ? ^(CMDeviceMotion *motion) { headMoved(motion); } : nil);
}

BOOL SGStageOn(void) {
    return SGHidden(SGKeyStage);
}

BOOL SGStageHeadAvailable(void) {
    return SGSingOSSupported() && SGHeadGesturesAvailable();
}

BOOL SGStageHead(void) {
    return SGHidden(SGKeyStageHead) && SGStageHeadAvailable();
}

static double storedNumber(NSString *key, double fallback, double low, double high) {
    id value = [NSUserDefaults.standardUserDefaults objectForKey:key];
    double number = [value isKindOfClass:NSNumber.class] ? [value doubleValue] : fallback;
    return isfinite(number) ? fmin(high, fmax(low, number)) : fallback;
}

double SGStageNumber(NSString *key) {
    if ([key isEqualToString:SGKeyStageReverb]) return storedNumber(key, SGStageNumber(SGKeyStageRoom), 0, 100);
    if ([key isEqualToString:SGKeyStageFront]) return storedNumber(key, 5, 5, 60);
    if ([key isEqualToString:SGKeyStageWidth]) return storedNumber(key, 100, 0, 200);
    return storedNumber(key, 50, 0, 100);
}

SGStageVenue SGStageVenueNow(void) {
    NSInteger venue = SGInt(SGKeyStageVenue, SGStageVenueOff);
    return venue > 0 && venue < SGStageVenueCount ? (SGStageVenue)venue : SGStageVenueOff;
}

// The voice's distance is Spatial voice's, stored before the stage was.
static NSString *spotKey(SGStagePlace place, BOOL angle) {
    if (place == SGStageVoice && !angle) return SGKeyStageVoiceDistance;
    return [NSString stringWithFormat:@"spotifyglass.sing.stage.%@.%@", @[@"voice", @"drums", @"bass", @"other", @"band"][place], angle ? @"angle" : @"distance"];
}

SGStageSpot SGStageSpotOf(SGStagePlace place) {
    SGStageSpot home = SGStageHome(place);
    return (SGStageSpot){(float)storedNumber(spotKey(place, YES), home.degrees, -90, 90),
                         (float)storedNumber(spotKey(place, NO), home.meters, SGStageNearest, SGStageFarthest)};
}

BOOL SGStagePartsApart(void) {
    SGSingModelKind model = SGSingChosenModel();
    return model == SGSingModelStems || model == SGSingModelCombined;
}

// Whether the stage changes anything: something is off its home, a venue or a width is in play, or a head turns it.
static BOOL stageActs(void) {
    if (!SGStageOn()) return NO;
    if (sg_headTurns || SGStageNumber(SGKeyStageWidth) != 100 ||
        (SGStageVenueNow() && (SGStageNumber(SGKeyStageRoom) > 0 || SGStageNumber(SGKeyStageReverb) > 0))) return YES;
    for (int place = 0; place < SGStagePlaces; place++) {
        BOOL shown = place == SGStageVoice || (place == SGStageBand) != (stageSource() == SGStageBands || SGStagePartsApart());
        SGStageSpot spot = SGStageSpotOf(place), home = SGStageHome(place);
        if (shown && (spot.degrees != home.degrees || spot.meters != home.meters)) return YES;
    }
    return NO;
}

// The stage as stored, or everything home while it is off.
static void applyStage(SGSingEngine *engine) {
    if (!engine) return;
    SGSingStage *stage = SGSingEngineStage(engine);
    SGStageSource source = stageSource();
    BOOL on = source != SGStageDry, apart = source == SGStageBands || SGStagePartsApart();
    SGSingStageSetBands(stage, source == SGStageBands);
    for (int part = 0; part < SGStageParts; part++) {
        SGStagePlace place = apart || part != SGStageOther ? (SGStagePlace)part : SGStageBand;
        // A model that gives the voice alone gives no drums and no bass to place.
        BOOL given = apart || place == SGStageVoice || place == SGStageBand;
        SGSingStageSetPlace(stage, place, on && given ? SGStageSpotOf(place) : SGStageHome(place));
    }
    SGSingStageSetWidth(stage, on ? (float)SGStageNumber(SGKeyStageWidth) / 100 : 1);
    SGSingStageSetVenue(stage, on ? SGStageVenueNow() : SGStageVenueOff, (float)SGStageNumber(SGKeyStageRoom) / 100);
    SGSingStageSetReverb(stage, (float)SGStageNumber(SGKeyStageReverb) / 100);
}

float SGSingInstrument(NSString *key) {
    return SGStagePartsApart() ? storedNumber(key, 1, 0, 1) : 1;
}

// An instrument's level as heard: its own only while Karaoke is on.
static float instrumentNow(NSString *key) {
    return SGSingOn() ? SGSingInstrument(key) : 1;
}

static void applyInstruments(SGSingEngine *engine) {
    if (engine) SGSingEngineSetInstruments(engine, instrumentNow(SGKeySingDrums), instrumentNow(SGKeySingBass), instrumentNow(SGKeySingOther));
}

void SGStageChanged(void) {
    sg_frontSeconds = SGStageNumber(SGKeyStageFront);
    applyStage(atomic_load(&sg_engine));
    updateHead();
    updateRest();
    reconcileWatch();
}

void SGSetStageSpot(SGStagePlace place, SGStageSpot spot) {
    [NSUserDefaults.standardUserDefaults setDouble:spot.degrees forKey:spotKey(place, YES)];
    [NSUserDefaults.standardUserDefaults setDouble:spot.meters forKey:spotKey(place, NO)];
    SGStageChanged();
}

void SGStageResetSpots(void) {
    for (int place = 0; place < SGStagePlaces; place++) {
        for (int angle = 0; angle < 2; angle++) [NSUserDefaults.standardUserDefaults removeObjectForKey:spotKey(place, angle)];
    }
    SGStageChanged();
}

void SGSetStageHead(BOOL on) {
    SGSetEnabled(SGKeyStageHead, on);
    // Asked while the page is in front, rather than with the next song.
    if (on) SGHeadMotionAskPermission();
    SGStageChanged();
}

// Spatial voice, which the stage took over, was on with its own sound where none was stored: 1.5 m off, a room for the
// voice alone at 25%, the instruments at 110%, turned by the head. Stored now, as the stage starts with nothing changed.
// It was only heard with Karaoke on, so with it off the stage is too: a voice model starts for nobody by itself.
static void takeOverSpatialVoice(void) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    if (!SGStageOn() || [defaults objectForKey:SGKeyStageVenue]) return;
    [defaults setDouble:storedNumber(SGKeyStageVoiceDistance, 1.5, SGStageNearest, SGStageFarthest) forKey:SGKeyStageVoiceDistance];
    [defaults setDouble:storedNumber(SGKeyStageRoom, 25, 0, 100) forKey:SGKeyStageRoom];
    [defaults setDouble:storedNumber(SGKeyStageWidth, 110, 0, 200) forKey:SGKeyStageWidth];
    SGSetEnabled(SGKeyStageHead, YES);
    if (!SGSingOn()) SGSetEnabled(SGKeyStage, NO);
    SGSetInt(SGKeyStageVenue, SGStageVenueVoice);
    SGLog(@"sing: Spatial voice is the stage's now, %@", SGSingOn() ? @"on as it was" : @"off, as it was not heard without Karaoke");
}

#pragma mark - the state

// Resting: nothing needs the model, so the engine is held as for the heat and the song plays straight. The vocals and
// the instruments are as sung (which plays exactly the song), the stage is off or changes nothing, and no page traces the lines: the Sing page's card
// reads them thirty times a second while it shows with Spotify in front (SGSingReadLevels), so a second without a
// read is the page gone (popped, covered or in the background). The lyrics page reads none: it is not a viewer. The
// Stage page says when it shows (SGStageShown), as its lights read nothing until the parts are told apart.
static const CFTimeInterval kLinesGoneAfter = 1;
static CFAbsoluteTime sg_linesReadAt;
static int sg_stagesShown;
static BOOL sg_resting;

// Whether nothing but the vocals' level needs the model: nothing on the stage, no level for an instrument, no page
// reading the lines or showing the stage.
static BOOL needsInstruments(void) {
    return (stageSource() == SGStageStems && (stageActs() || sg_stagesShown)) ||
        instrumentNow(SGKeySingDrums) != 1 || instrumentNow(SGKeySingBass) != 1 || instrumentNow(SGKeySingOther) != 1;
}

static BOOL onlyTheVocals(void) {
    return !needsInstruments() && (!SGSingOn() || CFAbsoluteTimeGetCurrent() - sg_linesReadAt > kLinesGoneAfter);
}

static BOOL canRest(void) {
    BOOL held = sg_hot && !SGHidden(SGKeySingIgnoreHeat) && !standIn();
    return SGSingRuns() && !SGSingMissing() && !held && !sg_stopKind && !sg_refused && (!SGSingOn() || fabsf(SGSingLevel() - 1) <= 0.001f) && !needsInstruments();
}

static BOOL restful(void) {
    return canRest() && (!SGSingOn() || CFAbsoluteTimeGetCurrent() - sg_linesReadAt > kLinesGoneAfter);
}

#pragma mark - the parts the lyrics name

// Another part is sung, so the vocals stay in (updatePart). Main thread.
static BOOL sg_stays;

// The vocals' level as heard: the slider's while Karaoke is on, or as sung while only what stays is sung.
static float levelNow(void) {
    if (!SGSingOn()) return 1;
    float level = SGSingLevel();
    return sg_stays ? fmaxf(level, 1) : level;
}

static void setPart(SGSingEngine *engine, BOOL stays) {
    if (stays == sg_stays) return;
    sg_stays = stays;
    SGLog(@"sing: the vocals %@ (%.2f s into the song)", stays ? @"stay in: another part is sung" : @"go: the user's part is next", SGKaraokePositionMs() / 1000.0);
    SGSingEngineSetLevel(engine, levelNow());
}

// Reads who sings now (SingParts.h), sets the vocals by it, and comes back when that changes. Every tick, state of the
// player and change of its settings starts it over, so a turn is aimed at from half a second off at most and a seek is
// caught up with.
static void updatePart(void) {
    static unsigned turn;
    static BOOL followed;
    static NSArray<SGKaraokeLine *> *lines;
    static SGSingPart part;
    static BOOL keep, breaks;
    static NSIndexSet *others, *idle;
    static const CFTimeInterval kAskAgain = 10;
    static NSString *asked;
    static CFAbsoluteTime askedAt;
    SGSingEngine *engine = atomic_load(&sg_engine);
    // Above as sung the slider is after the vocals alone: no part of them is taken out.
    BOOL follows = engine && SGKaraokeRuns() && SGSingFollowsLyrics() && SGSingOn() && SGSingLevel() < 1;
    if (!follows && !followed) return;
    followed = follows;
    unsigned thisTurn = ++turn;
    NSString *track = follows ? SGKaraokePlayingTrack() : nil;
    NSArray<SGKaraokeLine *> *now = track ? SGKaraokeLinesForTrack(track) : nil;
    // Again now and then, as an answer can be lost; not at every tick, which for a song no source has starts the search over.
    if (track && !now && (![track isEqualToString:asked] || CFAbsoluteTimeGetCurrent() - askedAt >= kAskAgain)) {
        asked = track;
        askedAt = CFAbsoluteTimeGetCurrent();
        SGKaraokeRequestLyrics(track);
    }
    NSInteger ms = now ? SGKaraokePositionMs() : -1;
    if (ms < 0) {
        setPart(engine, NO);
        SGSingEngineSetBreak(engine, 0, 0);
        return;
    }
    SGSingPart partNow = (SGSingPart)SGInt(SGKeySingPart, SGSingPartAll);
    BOOL keepNow = SGHidden(SGKeySingKeepBacking), breaksNow = SGHidden(SGKeySingBreaks);
    if (now != lines || partNow != part || keepNow != keep || breaksNow != breaks) {
        lines = now;
        part = partNow;
        keep = keepNow;
        breaks = breaksNow;
        NSIndexSet *mine, *theirs;
        SGSingWhoSings(lines, part, keep, &mine, &theirs);
        others = theirs;
        // Through another part the vocals are in whether the model runs or not, so it rests there without being asked to.
        idle = breaks ? SGSingOutside(mine) : others;
    }
    // The song's own offset moves its lyrics onto its sound; the Lyrics page's Delay is for headphones that play late,
    // which this sound has yet to reach.
    ms -= SGLyricsTrackOffsetMs(track);
    setPart(engine, ms >= 0 && [others containsIndex:(NSUInteger)ms]);

    SPTPlayerState *state = SGPlayerState();
    BOOL plays = state.isPlaying && !state.isPaused;
    // A seek on its way: the position is not yet the sound's.
    NSRange gap = plays && !SGSingCommandRead().at && onlyTheVocals() ? SGSingBreak(idle, ms, (NSInteger)(state.duration * 1000)) : NSMakeRange(0, 0);
    SGSingEngineSetBreak(engine, ((double)gap.location - ms) / 1000, gap.length ? ((double)NSMaxRange(gap) - ms) / 1000 : 0);

    NSInteger next = plays ? SGSingNextTurn(others, ms) : -1;
    double seconds = next / 1000.0 / speedOf(state);
    if (next < 0 || seconds > 1.5 * kWatchEvery) return;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (thisTurn == turn) updatePart();
    });
}

void SGSingPartChanged(void) {
    updatePart();
}

#pragma mark - on and off

static void updateSongs(void);
static BOOL modelNeeded(void);

static void apply(void) {
    BOOL standalone = stageWithoutModel();
    BOOL on = standalone ? stageSource() == SGStageBands : SGSingRuns() && !SGSingMissing();
    if (SGSingDevicePolicy() == SGSingForegroundGPU && (!gpuStems() || stageSource() != SGStageStems) &&
        SGSingLoaderFastState() != SGSingFastNone) SGSingLoaderDropFast(@"foreground stems ended");
    SGSingEngine *engine = atomic_load(&sg_engine);
    if (on && !engine) {
        engine = SGSingEngineCreate();
        if (!engine) return;
        os_unfair_lock_lock(&sg_formatLock);
        SGSingEngineChangeOutput(engine, sg_clientRate);
        atomic_store_explicit(&sg_engine, engine, memory_order_release);
        os_unfair_lock_unlock(&sg_formatLock);
    }
    if (engine) SGSingEngineSetLevel(engine, levelNow());
    applyInstruments(engine);
    applyStage(engine);
    BOOL held = sg_hot && !SGHidden(SGKeySingIgnoreHeat) && !standIn();
    // Off, the model is kept a minute for a quick off and on. Held for the heat, it is let go at once, which frees
    // its memory and stops its work; it loads again once the iPhone cools.
    // ponytail: a phone flickering about Serious loads and drops the model each time; add a cooling-off delay if logs show it.
    // Stopped by itself, the song plays as it is and the switch stays on to say why; the model is kept, but for a
    // memory warning's stop, which let it go. Resting, the model is kept as for a mic switched off.
    BOOL rest = restful(), toRest = rest && !sg_resting;
    if (rest != sg_resting) {
        sg_resting = rest;
        if (rest) SGLog(@"sing: rests, the vocals and the instruments as sung, nothing on the stage and no page shown: the song plays as it is, the model kept %.0f s",
                        SGSingLoaderKeepSeconds);
        else if (on && !held && !sg_stopKind && !sg_refused) SGLog(@"sing: separates again (the vocals at %.2f, the drums, the bass and the rest at %.2f, %.2f and %.2f, the stage %@, the lines %@)",
                   levelNow(), instrumentNow(SGKeySingDrums), instrumentNow(SGKeySingBass), instrumentNow(SGKeySingOther), stageActs() ? @"in use" : @"not in use", CFAbsoluteTimeGetCurrent() - sg_linesReadAt > kLinesGoneAfter ? @"not shown" : @"shown");
    }
    updateSongs();
    static BOOL released;
    BOOL unneeded = on && !modelNeeded();
    if (!on) SGSingLoaderRelease();
    else if (held) SGSingLoaderPurge(@"the iPhone is too hot (thermal state serious or above)");
    else if (!sg_stopKind && !sg_refused) {
        if (rest) { if (toRest) SGSingLoaderRelease(); }
        else if (unneeded) {
            if (SGSingLoaderURLs() && ![SGSingLoaderURLs() isEqual:SGSingModelURLs()]) SGSingLoaderPurge(@"the model changed");
            else if (!released) SGSingLoaderRelease();
        } else if (sg_active && !standIn()) wantModel();
    }
    released = unneeded;
    if (!engine) return;
    SGSingEngineSetSeparator(engine, standalone ? nil : separatorNow());
    holdBudget(engine);
    SGSingEngineSetPaused(engine, standalone || held || rest || sg_interrupted);
    SGSingEngineSetPlaybackPaused(engine, SGPlayerState().isPaused);
    os_unfair_lock_lock(&sg_commandAdmission);
    if (sg_stopKind || sg_refused) on = NO;
    SGSingEngineSetOn(engine, on);
    BOOL cancelled = !on && SGSingCommandFinish(SGSingCommandRead());
    os_unfair_lock_unlock(&sg_commandAdmission);
    if (cancelled) updateCap();
    double lead = SGSingEngineLead(engine);
    if ((!on || held || rest || sg_interrupted) && lead > 0.05) SGLog(@"sing: keeps the %.2f s held ahead, played as it is, until Spotify pauses, seeks or skips", lead);
    // A previous stage call may itself have been idle passthrough. It needs no further callbacks.
    sg_drainPending = on || (atomic_load(&sg_engineRenderSequence) & 1);
    if (!sg_drainPending) {
        SGSingEngineStats stats = SGSingEngineReadStats(engine);
        sg_drainPending = stats.running || stats.flushPending;
    }
    sg_drainSawQuiet = NO;
    syncStage();
    updateHead();
    updatePart();
}

// Called as often as the slider moves: applies only when resting would change.
static void updateRest(void) {
    if (restful() != sg_resting) apply();
}

void SGStageShown(BOOL shown) {
    sg_stagesShown += shown ? 1 : -1;
    updateRest();
    reconcileWatch();
}

BOOL SGSingOn(void) {
    return SGHidden(SGKeySing);
}

BOOL SGSingRuns(void) {
    return SGSingOn() || SGStageOn();
}

BOOL SGSingChangesSound(void) {
    return SGSingOn() || (stageSource() == SGStageBands ? stageActs() : SGStageOn() && !sg_resting);
}

// Karaoke or the stage switched on or off: a fresh try, whatever stopped it before.
static void switched(void) {
    sg_stopKind = SGSingStopNone;
    sg_giveUps = 0;
    // A failed load too, which stays failed while the other of the two keeps the loader wanted.
    if (SGSingLoaderCurrentState() == SGSingLoaderFailed) SGSingLoaderRelease();
    // Read only while on: what it was when last on may be gone.
    if (SGSingRuns()) readRefusal();
    apply();
    announce();
}

void SGSetSingOn(BOOL on) {
    SGSetEnabled(SGKeySing, on);
    SGLog(@"sing: the mic is %@", on ? @"on" : @"off");
    switched();
}

void SGSetStageOn(BOOL on) {
    SGSetEnabled(SGKeyStage, on);
    // Stored, so the next launch does not take it for Spatial voice's switch (takeOverSpatialVoice).
    SGSetInt(SGKeyStageVenue, SGStageVenueNow());
    SGLog(@"sing: the stage is %@", on ? @"on" : @"off");
    switched();
}

// A stop for falling behind is over (and one for memory too, with `memory` and room for the model): Sing tries again.
static void retry(NSString *why, BOOL memory) {
    BOOL behind = sg_stopKind == SGSingStopBehind, lowMemory = memory && sg_stopKind == SGSingStopMemory && SGSingLoaderHasRoom();
    if (!SGSingRuns() || (!behind && !lowMemory)) return;
    sg_stopKind = SGSingStopNone;
    SGLog(@"sing: tries again, %@ (%d fell behind in a row)", why, sg_giveUps);
    apply();
    announce();
}

BOOL SGSingReadLevels(float *vocals, float *rest, int count) {
    // A page tracing the lines is on screen: Sing separates for it.
    sg_linesReadAt = CFAbsoluteTimeGetCurrent();
    if (sg_resting) {
        updateRest();
        reconcileWatch();
    }
    SGSingEngine *engine = atomic_load(&sg_engine);
    if (!engine || SGSingCurrentState() != SGSingStateSinging) return NO;
    SGSingEngineReadLevels(engine, vocals, rest, count);
    // As heard: the vocals' gain up to 1, then the rest's down to nothing at 2.
    float level = levelNow(), vocalsGain = fminf(level, 1), restGain = level <= 1 ? 1 : 2 - level;
    for (int k = 0; k < count; k++) {
        vocals[k] *= vocalsGain;
        rest[k] *= restGain;
    }
    return YES;
}

BOOL SGStageReadLoudness(float loudness[SGStageParts]) {
    _Static_assert(SGStageVoice == 0 && SGStageDrums == 1 && SGStageBass == 2 && SGStageOther == 3 && SGStageParts == 4, "the engine's order");
    SGSingEngine *engine = atomic_load(&sg_engine);
    if (engine && stageSource() == SGStageBands && SGStageCurrentState() == SGSingStateSinging) {
        SGSingStageBandLevels(SGSingEngineStage(engine), loudness);
        return YES;
    }
    if (!engine || SGStageCurrentState() != SGSingStateSinging || !SGSingEngineReadParts(engine, loudness)) return NO;
    float level = levelNow(), restGain = level <= 1 ? 1 : 2 - level;
    for (int part = 0; part < SGStageParts; part++) loudness[part] *= part == SGStageVoice ? fminf(level, 1) : restGain;
    return YES;
}

float SGSingLevel(void) {
    NSNumber *stored = [NSUserDefaults.standardUserDefaults objectForKey:SGKeySingLevel];
    return [stored isKindOfClass:NSNumber.class] ? fmaxf(0, fminf(stored.floatValue, 2)) : kDefaultLevel;
}

void SGSetSingLevel(float level) {
    level = fmaxf(0, fminf(level, 2));
    BOOL crosses = (SGSingLevel() < 1) != (level < 1);
    [NSUserDefaults.standardUserDefaults setFloat:level forKey:SGKeySingLevel];
    // The parts are followed only below as sung.
    if (crosses) updatePart();
    SGSingEngine *engine = atomic_load(&sg_engine);
    if (engine) SGSingEngineSetLevel(engine, levelNow());
    updateRest();
    reconcileWatch();
}

void SGSetSingInstrument(NSString *key, float level) {
    [NSUserDefaults.standardUserDefaults setFloat:level forKey:key];
    applyInstruments(atomic_load(&sg_engine));
    updateRest();
    reconcileWatch();
}

void SGSingComputeUnitsChanged(void) {
    // A choice made is a new try, the Neural Engine's included.
    sg_neuralFailed = nil;
    SGLog(@"sing: Runs on is now %@", runsOnName());
    // Somewhere else to run is a fresh try, however often it fell behind before.
    sg_giveUps = 0;
    if (sg_stopKind == SGSingStopForGood) sg_stopKind = SGSingStopBehind;
    retry(@"Runs on changed", NO);
    if (SGSingRuns()) apply();
    announce();
}

void SGSetSingIgnoresHeat(BOOL ignores) {
    SGSetEnabled(SGKeySingIgnoreHeat, ignores);
    apply();
    announce();
}

NSString *SGSingMissing(void) {
    if (standIn()) return nil;
    if (!SGSingOSSupported()) return [NSString stringWithFormat:SGL(@"settings.karaoke.error.os_unsupported", @"Karaoke needs iOS 18, the first its voice model runs on. This iPhone has iOS %@."), UIDevice.currentDevice.systemVersion];
    if (SGSingModelCurrentState() != SGSingModelReady) return [NSString stringWithFormat:SGL(@"settings.karaoke.error.needs_model", @"Karaoke needs its voice model, which is downloaded from Mod Settings > Karaoke (%@)."), SGSingModelSizeText()];
    return nil;
}

// What the engine is doing, for Karaoke, the stage or both.
static SGSingState stateNow(void) {
    if (!SGSingOSSupported()) return SGSingStateUnavailable;
    SGSingModelState model = standIn() ? SGSingModelReady : SGSingModelCurrentState();
    if (model == SGSingModelDownloading) return SGSingStateDownloading;
    if (model != SGSingModelReady) return SGSingStateNoModel;
    if (!SGSingRuns()) return SGSingStateOff;
    // Held for the heat, the model is let go: held, not loading.
    if (sg_hot && !SGHidden(SGKeySingIgnoreHeat)) return SGSingStateHot;
    SGSingEngine *engine = atomic_load(&sg_engine);
    if (sg_stopKind || sg_refused || SGSingLoaderError() || !engine || SGSingEngineError(engine)) return SGSingStateFailed;
    // Resting, ready for the level to move, whether the model is still kept or not.
    if (sg_resting) return SGSingStateWaiting;
    // Interrupted: held, nothing plays, nothing is behind.
    if (sg_interrupted && (separatorNow() || !sg_modelNeeded)) return SGSingStateWaiting;
    if (!separatorNow() && sg_modelNeeded && !SGSingEngineReadStats(engine).mixing) return SGSingStatePreparing;
    // Spotify plays and Speed and pitch never took its output over: the stage, and so Sing, never runs.
    if (!atomic_load(&sg_staged) && atomic_load(&sg_outputStarted) && !SGPlayerSpeedAllowed()) return SGSingStateFailed;
    if (!sg_outputReachable || (atomic_load(&sg_staged) && atomic_load(&sg_formatRefused) && !atomic_load(&sg_formatTaken))) return SGSingStateFailed;
    SGSingEngineStats stats = SGSingEngineReadStats(engine);
    if (!atomic_load(&sg_staged) || stats.lead < 0.05) return SGSingStateWaiting;
    if (stats.mixing) return SGSingStateSinging;
    // The lead is full and the vocals are still not in: the model is slower than the song.
    if (stats.windows && (stats.averageMS > kSGSingEngineHop * 1000.0 / kSGSingRate || stats.lead >= stats.targetLead - 0.25)) return SGSingStateBehind;
    return SGSingStateBuffering;
}

SGSingState SGSingCurrentState(void) {
    SGSingState state = stateNow();
    return SGSingOn() ? state : MIN(state, SGSingStateOff);
}

SGSingState SGStageCurrentState(void) {
    if (SGStageOn() && stageSource() == SGStageBands) {
        SGSingEngine *engine = atomic_load(&sg_engine);
        if (sg_refused || sg_stopKind || !engine || !SGSingEngineOn(engine) || atomic_load(&sg_formatRefused)) return SGSingStateFailed;
        return atomic_load(&sg_staged) && atomic_load(&sg_formatTaken) && !sg_interrupted ? SGSingStateSinging : SGSingStateWaiting;
    }
    if (SGStageOn() && stageSource() == SGStageDry) return sg_hot ? SGSingStateHot : SGSingStateWaiting;
    SGSingState state = stateNow();
    return SGStageOn() ? state : MIN(state, SGSingStateOff);
}

BOOL SGStageSounds(void) {
    SPTPlayerState *player = SGPlayerState();
    return player.isPlaying && !player.isPaused && SGStageCurrentState() == SGSingStateSinging;
}

static NSString *textOf(SGSingState state) {
    switch (state) {
        case SGSingStateUnavailable: return SGL(@"settings.karaoke.status.unavailable", @"Unavailable");
        case SGSingStateNoModel: return SGL(@"settings.karaoke.status.no_model", @"Needs its voice model");
        case SGSingStateDownloading:
            if (SGSingModelChecking()) return SGL(@"settings.karaoke.status.checking_download", @"Checking the download");
            if (SGSingModelWaitingForNetwork()) return SGSingModelOverCellular() ? SGL(@"settings.karaoke.status.waiting_network", @"Waiting for the network") : SGL(@"settings.karaoke.status.waiting_wifi", @"Waiting for Wi-Fi");
            return [NSString stringWithFormat:SGL(@"settings.karaoke.status.downloading_format", @"Downloading %.0f%%"), SGSingModelProgress() * 100];
        case SGSingStateOff: return SGSingLoaderPreparingSeconds() >= 0 ? SGL(@"settings.karaoke.status.off_preparing", @"Off · preparing for the Neural Engine") : SGL(@"common.off", @"Off");
        case SGSingStatePreparing: {
            NSTimeInterval seconds = SGSingLoaderSeconds();
            return seconds >= 1 ? [NSString stringWithFormat:SGL(@"settings.karaoke.status.loading_model_seconds", @"Loading the voice model, %.0f s"), seconds] : SGL(@"settings.karaoke.status.loading_model", @"Loading the voice model");
        }
        case SGSingStateWaiting: return !sg_resting ? SGL(@"settings.karaoke.status.ready", @"Ready") : SGSingOn() ? SGL(@"settings.karaoke.status.as_sung", @"As sung") : SGL(@"settings.stage.as_recorded", @"As recorded");
        case SGSingStateBuffering: return SGL(@"settings.karaoke.status.buffering", @"Listening ahead");
        case SGSingStateSinging: {
            if (SGSingEngineReadStats(atomic_load(&sg_engine)).kept) return SGL(@"settings.karaoke.status.saved", @"On, saved");
            SGSingSeparator *separator = SGSingLoaderSeparator();
            return separator && [separator stats].fast ? SGL(@"settings.karaoke.status.on_neural_engine", @"On, Neural Engine") : SGL(@"settings.karaoke.status.on_cpu", @"On, CPU");
        }
        // The Neural Engine copy on its way: the budget is held (holdBudget), so this is not yet Too slow.
        case SGSingStateBehind:
            return SGSingLoaderFastState() == SGSingFastLoading ? SGL(@"settings.karaoke.status.preparing_neural_engine", @"Preparing for the Neural Engine") : SGL(@"settings.karaoke.status.too_slow", @"Too slow");
        case SGSingStateHot: return SGL(@"settings.karaoke.status.held_too_hot", @"Held, too hot");
        case SGSingStateFailed:
            if (!sg_stopKind && sg_refused) return sg_refused == kOverAirPlay ? SGL(@"settings.karaoke.status.off_airplay", @"Off over AirPlay") : sg_refused == kElsewhere ? SGL(@"settings.karaoke.status.not_on_iphone", @"Not on this iPhone") : SGL(@"settings.karaoke.status.songs_only", @"Songs only");
            return sg_stopKind ? SGL(@"settings.karaoke.status.stopped", @"Stopped") : SGL(@"settings.karaoke.status.failed", @"Failed");
    }
    return @"";
}

// Where the model runs now, for the details of a working Sing.
static NSString *runsOnNote(BOOL stage) {
    if (SGSingDevicePolicy() != SGSingStandard) {
        if (stage && gpuStems() && SGSingLoaderFastState() == SGSingFastReady) return SGL(@"settings.stage.gpu", @"Stage uses the CPU and GPU.");
        return stage ? SGL(@"settings.stage.note.no_neural", @"The Neural Engine is unavailable. Stage uses the CPU.") : SGL(@"settings.karaoke.note.no_neural_engine", @"This iPhone has no Neural Engine Karaoke can use, so it runs on the CPU.");
    }
    if (SGSingModelUpdateAvailable()) {
        if (stage) return [NSString stringWithFormat:SGL(@"settings.stage.note.update", @"Stage uses the CPU. Update the voice model (%@) to use the Neural Engine."), SGSingModelSizeText()];
        return [NSString stringWithFormat:SGL(@"settings.karaoke.note.cpu_model_update", @"Karaoke runs on the CPU with the voice model it had before. Its update (%@, on the Voice model row) runs "
                                          @"on the Neural Engine, faster and cooler."), SGSingModelSizeText()];
    }
    if (runsOn() == 1) return stage ? SGL(@"settings.stage.note.cpu", @"Stage is set to use only the CPU.") : SGL(@"settings.karaoke.note.cpu_by_setting", @"Karaoke runs on the CPU alone, as Runs on says.");
    if (!hasNeuralEngine()) return stage ? SGL(@"settings.stage.note.no_neural", @"The Neural Engine is unavailable. Stage uses the CPU.") : SGL(@"settings.karaoke.note.no_neural_engine", @"This iPhone has no Neural Engine Karaoke can use, so it runs on the CPU.");
    if (sg_neuralFailed) {
        if (stage) return [NSString stringWithFormat:SGL(@"settings.stage.note.failed", @"Neural Engine: %@. Stage will use the CPU until you restart Spotify."), sg_neuralFailed];
        return [NSString stringWithFormat:SGL(@"settings.karaoke.note.neural_engine_failed", @"The Neural Engine copy of the voice model %@, so Karaoke runs on the CPU until Spotify is opened again."), sg_neuralFailed];
    }
    if (preparingNeural()) {
        if (stage) return [NSString stringWithFormat:SGL(@"settings.stage.note.first", @"Stage uses the CPU during initial Neural Engine setup (%.0f s so far)."), SGSingLoaderFastSeconds()];
        return [NSString stringWithFormat:SGL(@"settings.karaoke.note.preparing_first_time", @"Preparing for the Neural Engine, first time only (%.0f s so far). Karaoke runs on the CPU until then."),
                SGSingLoaderFastSeconds()];
    }
    switch (SGSingLoaderFastState()) {
        case SGSingFastNone: return stage ? SGL(@"settings.stage.note.open", @"Stage uses the CPU. Open Spotify to load the Neural Engine model.") : SGL(@"settings.karaoke.note.cpu_loads_on_open", @"Karaoke runs on the CPU; the Neural Engine copy loads once Spotify is open.");
        case SGSingFastLoading: return stage ? SGL(@"settings.stage.note.loading", @"Stage uses the CPU while the Neural Engine model loads.") : SGL(@"settings.karaoke.note.cpu_while_loading", @"Karaoke runs on the CPU while the Neural Engine copy loads.");
        case SGSingFastReady: return stage ? SGL(@"settings.stage.note.neural", @"Stage uses the Neural Engine.") : SGL(@"settings.karaoke.note.running_on_neural", @"Karaoke runs on the Neural Engine.");
        case SGSingFastSkipped: return stage ? SGL(@"settings.stage.note.low", @"Not enough memory for the Neural Engine model. Stage uses the CPU.") : SGL(@"settings.karaoke.note.low_memory_cpu", @"Too little memory is left for the Neural Engine copy, so Karaoke runs on the CPU alone.");
        case SGSingFastFailed: return stage ? SGL(@"settings.stage.note.no_neural", @"The Neural Engine is unavailable. Stage uses the CPU.") : SGL(@"settings.karaoke.note.neural_failed_cpu", @"The Neural Engine could not load the voice model, so Karaoke runs on the CPU alone.");
        case SGSingFastTimedOut: return [NSString stringWithFormat:stage ? SGL(@"settings.stage.note.timeout", @"Neural Engine loading timed out after %.0f minutes. Stage uses the CPU.") : SGL(@"settings.karaoke.note.neural_timeout_cpu", @"The Neural Engine did not load the voice model in %.0f minutes, so Karaoke runs on the CPU alone."),
                                         SGSingLoaderNeuralDeadline / 60];
    }
    return nil;
}

NSString *SGSingStatusText(void) {
    return textOf(SGSingCurrentState());
}

NSString *SGStageStatusText(void) {
    SGSingState state = SGStageCurrentState();
    if (stageSource() == SGStageBands && state == SGSingStateSinging) return SGL(@"settings.stage.bands", @"Frequency bands");
    return textOf(state);
}

static NSString *detailOf(SGSingState state, BOOL stage) {
    switch (state) {
        case SGSingStateUnavailable:
        case SGSingStateNoModel:
            if (stage) return state == SGSingStateUnavailable
                ? [NSString stringWithFormat:SGL(@"settings.stage.note.os", @"Stage requires iOS 18 or later. This iPhone has iOS %@."), UIDevice.currentDevice.systemVersion]
                : [NSString stringWithFormat:SGL(@"settings.stage.note.model", @"Download the voice model (%@) on the Stage page."), SGSingModelSizeText()];
            return SGSingMissing();
        case SGSingStateDownloading:
            if (SGSingModelWaitingForNetwork()) {
                if (!SGSingModelOverCellular()) {
                    if (stage) return [NSString stringWithFormat:SGL(@"settings.stage.note.wifi", @"Waiting for Wi-Fi to resume downloading %@ at %.0f%%. You can allow cellular data on the Stage page."), SGSingModelSizeText(), SGSingModelProgress() * 100];
                    return [NSString stringWithFormat:SGL(@"settings.karaoke.note.download_waiting_wifi", @"The voice model's download waits for Wi-Fi, as %@ is a lot of a cellular plan, and carries on from %.0f%% once "
                                                      @"the iPhone is on Wi-Fi. The Voice model row on the Karaoke page can let it use cellular."),
                            SGSingModelSizeText(), SGSingModelProgress() * 100];
                }
                return [NSString stringWithFormat:SGL(@"settings.karaoke.note.download_offline", @"The iPhone is offline. The voice model's download carries on from %.0f%% of %@ once it is online again."),
                        SGSingModelProgress() * 100, SGSingModelSizeText()];
            }
            return [NSString stringWithFormat:stage ? SGL(@"settings.stage.note.download", @"Downloading the voice model: %.0f%% of %@. Stage starts after verification.") : SGL(@"settings.karaoke.note.download_progress", @"The voice model is coming in, %.0f%% of %@. Karaoke starts once it is checked."), SGSingModelProgress() * 100, SGSingModelSizeText()];
        case SGSingStateOff: {
            NSTimeInterval seconds = SGSingLoaderPreparingSeconds();
            if (seconds < 0) return nil;
            if (stage) return [NSString stringWithFormat:SGL(@"settings.stage.note.background", @"Preparing the Neural Engine in the background for a faster start (%.0f s so far)."), seconds];
            return [NSString stringWithFormat:SGL(@"settings.karaoke.note.preparing_background", @"After an update, the iPhone prepares the voice model for the Neural Engine once, which takes about a minute. "
                                              @"Retrine does it now, in the background, so Karaoke starts at full speed when it is switched on (%.0f s so far)."), seconds];
        }
        case SGSingStateWaiting:
            if (sg_resting) {
                if (stage) return SGL(@"settings.stage.note.resting", @"The song is playing as recorded. Move a part or open the Stage page to resume separation.");
                return SGL(@"settings.karaoke.note.resting", @"Nothing changes the song, so it plays as it is and the voice model rests. Karaoke starts again "
                       @"when a level or something on the stage moves, or the Karaoke page opens.");
            }
            return [NSString stringWithFormat:stage ? SGL(@"settings.stage.note.ready", @"Stage is ready and will start when Spotify plays a song. %@") : SGL(@"settings.karaoke.note.ready_to_play", @"The voice model is ready, and Karaoke starts once Spotify plays a song. %@"), runsOnNote(stage)];
        case SGSingStatePreparing:
            if (SGSingLoaderCurrentState() == SGSingLoaderIdle) return SGL(@"settings.karaoke.note.loads_on_open", @"The voice model loads once Spotify is open.");
            return [NSString stringWithFormat:stage ? SGL(@"settings.stage.note.preparing", @"Preparing the voice model for Stage (%.0f s so far). The first time may take a minute.") : SGL(@"settings.karaoke.note.cpu_preparing", @"Core ML prepares the voice model for this iPhone's CPU, %.0f s so far, then Karaoke starts. The first time, that can take a minute."),
                    SGSingLoaderSeconds()];
        case SGSingStateBuffering:
            if (stage) return SGL(@"settings.stage.note.buffering", @"Stage is reading ahead to separate the parts.");
            return SGL(@"settings.karaoke.note.buffering_quiet_start", @"Karaoke listens ahead to separate the vocals. Except at As sung, the song starts quietly for up to six seconds, then fades into the separated mix or back to normal volume if the vocals are late.");
        case SGSingStateSinging:
            if (SGSingEngineReadStats(atomic_load(&sg_engine)).kept)
                return SGL(@"settings.karaoke.note.saved", @"Karaoke uses the results saved the last time you sang this song, so the voice model doesn't need to run.");
            return runsOnNote(stage);
        case SGSingStateBehind: {
            SGSingEngine *engine = atomic_load(&sg_engine);
            double ms = engine ? SGSingEngineReadStats(engine).averageMS : 0;
            return [NSString stringWithFormat:SGL(@"settings.karaoke.note.processing_lag", @"The voice model takes %.1f s for every 1.75 s of song on this iPhone, so the song plays as it is until it catches up. %@"),
                    ms / 1000, runsOnNote(stage)];
        }
        case SGSingStateHot:
            if (stage) return SGL(@"settings.stage.note.hot", @"Stage will resume when the iPhone cools down. Until then the song plays as recorded.");
            return SGL(@"settings.karaoke.note.thermal_throttled", @"The iPhone is hot, so Karaoke has let go of the voice model and the song plays as it is. Karaoke loads it again once the iPhone cools. "
                   @"Ignore heat warnings keeps Karaoke going.");
        case SGSingStateFailed: {
            SGSingEngine *engine = atomic_load(&sg_engine);
            if (sg_stopKind == SGSingStopMemory) return stage ? SGL(@"settings.stage.note.memory", @"Stage stopped to free memory. It will try again on the next song if memory allows.")
                : SGL(@"settings.karaoke.note.stopped_memory", @"Karaoke stopped to free memory, so the song plays as it is. It loads the voice model again with the next song if there is room, or switch Karaoke off and on.");
            if (sg_stopKind == SGSingStopBehind) return stage ? SGL(@"settings.stage.note.behind", @"Stage could not keep up. It will try again on the next song.")
                : SGL(@"settings.karaoke.note.stopped_behind", @"Karaoke could not keep up with this song on this iPhone, so it plays as it is. Karaoke tries again with the next song.");
            if (sg_stopKind == SGSingStopForGood) return [NSString stringWithFormat:stage ? SGL(@"settings.stage.note.stopped", @"Stage fell behind %d times in a row. Turn Stage off and on to try again.")
                : SGL(@"settings.karaoke.note.stopped_for_good", @"Karaoke could not keep up on this iPhone %d times in a row, so it stopped and songs play as they are. Switch Karaoke off and on, or choose another Runs on, to try again."), sg_giveUps];
            if (stage && sg_refused) return sg_refused == kOverAirPlay ? SGL(@"settings.stage.note.airplay", @"Stage is unavailable over AirPlay because its delay varies.")
                : sg_refused == kElsewhere ? SGL(@"settings.stage.note.elsewhere", @"Stage works only when the song plays on this iPhone.")
                : SGL(@"settings.stage.note.song", @"Stage works only with songs. Other audio plays unchanged.");
            if (sg_refused) return sg_refused == kOverAirPlay ? SGL(@"settings.karaoke.note.over_airplay", @"Karaoke does not run over AirPlay, whose delay changes as it plays, so the song plays as it is.")
                : sg_refused == kElsewhere ? SGL(@"settings.karaoke.note.elsewhere", @"Spotify plays, but this iPhone has not played any of it for 3 s (it plays on another device), and Karaoke works on what this iPhone plays itself. It starts once the song plays here.")
                : SGL(@"settings.karaoke.note.not_a_song", @"Karaoke turns down the vocals of songs, and what plays now is not one, so it plays as it is.");
            NSString *error = SGSingLoaderError();
            if (error) return [error stringByAppendingString:stage ? SGL(@"settings.stage.note.retry", @" Turn Stage off and on to try again.") : SGL(@"settings.karaoke.note.error_toggle_hint", @" Switch Karaoke off and on again to try again.")];
            if (!engine) return stage ? SGL(@"settings.stage.note.song_memory", @"Stage could not allocate memory for the song.") : SGL(@"settings.karaoke.error.no_memory_song", @"Karaoke could not set aside memory for the song.");
            error = SGSingEngineError(engine);
            if (error) return error;
            if (!sg_outputReachable) return SGL(@"settings.karaoke.error.output_unreachable", @"Spotify's output could not be reached.");
            if (!atomic_load(&sg_staged) && !SGPlayerSpeedAllowed()) return stage ? SGL(@"settings.stage.note.output", @"Stage could not take control of Spotify’s audio output.") : SGL(@"settings.karaoke.error.output_not_staged", @"Spotify's output could not be taken over, so Karaoke cannot reach its sound.");
            return stage ? SGL(@"settings.stage.note.format", @"Stage does not support this audio format. The song plays as recorded.") : SGL(@"settings.karaoke.error.format_not_stereo", @"Spotify's audio format isn't supported by Karaoke, so the song plays as it is.");
        }
        default:
            return nil;
    }
}

NSString *SGSingStatusDetail(void) {
    return detailOf(SGSingCurrentState(), NO);
}

BOOL SGSingCanRetry(void) {
    return SGSingCurrentState() == SGSingStateFailed && (sg_stopKind || (!sg_refused && (SGSingLoaderError() || !atomic_load(&sg_engine))));
}

NSString *SGStageStatusDetail(void) {
    SGSingState state = SGStageCurrentState();
    if (stageSource() == SGStageBands && (state == SGSingStateSinging || state == SGSingStateWaiting))
        return SGL(@"settings.stage.subtitle", @"Places the voice and the instruments around you");
    return detailOf(state, YES);
}

NSString *SGSingSummary(void) {
    switch (SGSingCurrentState()) {
        case SGSingStateUnavailable: return SGL(@"settings.karaoke.status.unavailable", @"Unavailable");
        case SGSingStateNoModel: return SGL(@"common.off", @"Off");
        case SGSingStateDownloading: return [NSString stringWithFormat:SGL(@"settings.karaoke.status.download_percent", @"%.0f%%"), SGSingModelProgress() * 100];
        case SGSingStateOff: return SGL(@"common.off", @"Off");
        default: return SGL(@"common.on", @"On");
    }
}

#pragma mark - watching while the mic is on

static NSTimer *sg_watch;
static CFAbsoluteTime sg_silentSince;
static SGSingState sg_shown = -1;
static NSString *sg_shownText;
static NSString *sg_lastTrack;
static double sg_lastRaw = -1, sg_lastDuration;
static _Atomic CFAbsoluteTime sg_lastFlush;   // Sing.x's own flushes: each comes with a report of Spotify's
static __thread BOOL sg_rawPosition;   // the hook below hands Spotify's own value back

static double rawPosition(SPTPlayerState *state) {
    BOOL was = sg_rawPosition;
    sg_rawPosition = YES;
    double position = state.position;
    sg_rawPosition = was;
    return position;
}

double SGSingSourcePosition(SPTPlayerState *state) { return rawPosition(state); }

double SGSingHeldLead(void) {
    return SGSingEngineLead(atomic_load_explicit(&sg_engine, memory_order_acquire));
}

// Spotify's clock runs on lines: a position at a moment, run on at the playback speed (paused, it holds). A seek, a
// track, a pause or a resume starts a new line; a state that is the same line stamped again later is not a new
// report of what the decoder handed over, so its lead is the one at the line's first state seen, not at its own
// timestamp. Two states are one line when they put the clock within kSameLine of each other at the same speed.
typedef struct {
    double origin;           // the position at the reference date, running; the held position, paused
    double speed;
    bool paused;
    CFAbsoluteTime firstAt;  // when the line began, by the first state of it seen
} ClockLine;
enum { kLines = 8 };
static const double kSameLine = 0.25;
static ClockLine sg_lines[kLines];
static unsigned sg_lineCount;
static os_unfair_lock sg_linesLock = OS_UNFAIR_LOCK_INIT;

double SGSingSourceAsOf(SPTPlayerState *state) {
    BOOL was = sg_rawPosition;
    sg_rawPosition = YES;
    double position = state.positionAsOfTimestamp;
    sg_rawPosition = was;
    return position;
}

// When the line `state` is on began, for the lead held then: the stamp of the first state of it seen. The stamp is this
// iPhone's clock, as -position runs on from it by timeIntervalSinceNow.
// ponytail: a line first seen through a state stamped after it began reads the lead of that later moment; Spotify's
// own UI, the lyrics and tick read the player at least twice a second, so that is a fill's half second at most.
static double leadForState(SPTPlayerState *state, BOOL remember) {
    SGSingEngine *engine = atomic_load_explicit(&sg_engine, memory_order_acquire);
    if (!engine || !state) return 0;
    NSDate *stamp = [state respondsToSelector:@selector(timestamp)] ? state.timestamp : nil;
    double asOf = SGSingSourceAsOf(state);
    if (![stamp isKindOfClass:NSDate.class] || asOf < 0) return SGSingEngineLead(engine);
    CFAbsoluteTime at = stamp.timeIntervalSinceReferenceDate;
    double speed = speedOf(state);
    bool paused = state.isPaused;
    double origin = paused ? asOf : asOf - at * speed;
    CFAbsoluteTime first = at;
    os_unfair_lock_lock(&sg_linesLock);
    bool found = false;
    for (unsigned k = 0; k < MIN(sg_lineCount, (unsigned)kLines) && !found; k++) {
        ClockLine *line = &sg_lines[(sg_lineCount - 1 - k) % kLines];
        // A state stamped after a seek, a skip or a pause's seek back is that report, a new line even where it runs on
        // from the last (a seek back to what was heard).
        CFAbsoluteTime flushed = atomic_load_explicit(&sg_lastFlush, memory_order_relaxed);
        bool reported = line->firstAt < flushed && flushed <= at;
        if (!reported && line->paused == paused && fabs(line->speed - speed) < 1e-3 && fabs(line->origin - origin) < kSameLine * (paused ? 1 : speed)) {
            first = line->firstAt;
            found = true;
        }
    }
    if (!found && remember) sg_lines[sg_lineCount++ % kLines] = (ClockLine){origin, speed, paused, at};
    os_unfair_lock_unlock(&sg_linesLock);
    return SGSingEngineLeadAt(engine, first);
}

double SGSingLeadOf(SPTPlayerState *state) {
    return leadForState(state, YES);
}

// The last absolute seek's target and the frames pulled when it was asked: from then to the next track, what is heard
// is the target run on by the frames played since, whatever Spotify's clock does. For the log only.
typedef struct {
    double target;
    uint64_t written;
} SeekAnchor;
static os_unfair_lock sg_seekLock = OS_UNFAIR_LOCK_INIT;
static SeekAnchor sg_seek = {-1, 0};

static void setSeekAnchor(SeekAnchor anchor) {
    os_unfair_lock_lock(&sg_seekLock);
    sg_seek = anchor;
    os_unfair_lock_unlock(&sg_seekLock);
}

static SeekAnchor seekAnchor(void) {
    os_unfair_lock_lock(&sg_seekLock);
    SeekAnchor anchor = sg_seek;
    os_unfair_lock_unlock(&sg_seekLock);
    return anchor;
}

// Every 5 s while a lead is held or was: Spotify's clock against what the engine pulled and played, for the state
// Shared/Player reports and the one the lyrics read, so a phone's log says which clock Spotify keeps.
static void logClock(SGSingEngine *engine) {
    static CFAbsoluteTime last;
    static SGSingEngineStats before;
    static double rawBefore = -1;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    if (!engine || now - last < 5) return;
    SGSingEngineStats stats = SGSingEngineReadStats(engine);
    if (stats.lead <= 0 && stats.dropped == before.dropped && last) {
        before = stats;
        last = now;
        return;
    }
    NSMutableString *line = [NSMutableString stringWithFormat:@"sing: clock: lead %.2f s held, %.2f s dropped", stats.lead, stats.dropped];
    double elapsed = last ? now - last : 0;
    if (elapsed > 0) {
        [line appendFormat:@"; over %.1f s Spotify's mixer gave %.2f s, %.2f s played", elapsed, (double)(stats.writtenTicks - before.writtenTicks) / kSGSingTicksPerSecond,
                           (double)(stats.playedTicks - before.playedTicks) / kSGSingTicksPerSecond - (stats.dropped - before.dropped)];
    }
    SPTPlayerState *reported = SGPlayerState();
    id player = SGKaraokePlayer();
    SPTPlayerState *read = [player respondsToSelector:@selector(state)] ? [(id<SPTPlayer>)player state] : nil;
    NSArray *states = read && read != reported ? @[reported ?: (id)NSNull.null, read] : @[reported ?: (id)NSNull.null];
    SeekAnchor anchor = seekAnchor();
    for (NSUInteger i = 0; i < states.count; i++) {
        SPTPlayerState *state = states[i];
        if (![state isKindOfClass:objc_getClass("SPTPlayerState")]) continue;
        double raw = rawPosition(state), correction = SGSingLeadOf(state);
        NSDate *at = [state respondsToSelector:@selector(timestamp)] ? state.timestamp : nil;
        [line appendFormat:@"; %@ state: Spotify's position %.2f s (as of %.2f s, stamped %.2f s ago%@), %.2f s taken off", i ? @"the lyrics'" : @"the reported",
                           raw, SGSingSourceAsOf(state), at ? now - at.timeIntervalSinceReferenceDate : -1, state.isPaused ? @", paused" : @"", correction];
        if (i == 0 && rawBefore >= 0 && elapsed > 0) [line appendFormat:@", moved %.2f s", raw - rawBefore];
        if (i == 0) rawBefore = raw;
        if (i == 0 && anchor.target >= 0) {
            double heard = anchor.target + ((double)stats.playedTicks - (double)anchor.written) / kSGSingTicksPerSecond;
            [line appendFormat:@", heard by the last seek %.2f s (Spotify's position less that: %.2f s)", heard, raw - heard];
        }
    }
    SGLog(@"%@", line);
    last = now;
    before = stats;
}

// Reading ahead stopped where Spotify's mixer had no sound yet (SGSingEngineRender): the first few times a launch, then
// how often a minute.
static void logAheadStops(SGSingEngine *engine) {
    static const int kTold = 3;
    static int told;
    static unsigned long long seen, atMinute;
    static CFAbsoluteTime minute;
    if (!engine) return;
    unsigned long long stops = SGSingEngineReadStats(engine).aheadStops;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    if (stops > seen && told < kTold) {
        told++;
        SGLog(@"sing: read ahead: Spotify's mixer marked the sound past what plays silent (not decoded yet), so it is not "
              @"taken into the lead and reading ahead stops until the next buffer (%llu so far, %.2f s held)", stops, SGSingEngineLead(engine));
    }
    seen = stops;
    if (!minute) {
        minute = now;
        atMinute = stops;
    } else if (now - minute >= 60) {
        if (stops > atMinute) SGLog(@"sing: read ahead: stopped %llu times in the last minute where Spotify had not decoded the sound yet", stops - atMinute);
        minute = now;
        atMinute = stops;
    }
}


static void flush(NSString *why) {
    SGSingEngine *engine = atomic_load(&sg_engine);
    double lead = SGSingHeldLead();
    if (!engine || lead <= 0) return;
    sg_lastFlush = CFAbsoluteTimeGetCurrent();
    SGSingEngineFlush(engine);
    if (!SGSingEngineOn(engine)) dispatch_async(dispatch_get_main_queue(), ^{ reconcileWatch(); });
    SGLog(@"sing: %@, the %.1f s held ahead are dropped", why, lead);
}

// The lead let go with nothing heard lost: Spotify is seeked back to what was heard, so it resumes in step.
static void dropLead(NSString *why, SPTPlayerState *state) {
    if (!state || SGSingHeldLead() <= 0.05) return;
    // Hooked: what is heard, held while paused and run on while playing.
    double heard = state.isPaused ? state.positionAsOfTimestamp : state.position;
    if (heard < 0) return;
    if (![SGKaraokePlayer() respondsToSelector:@selector(seekTo:)]) {
        flush(why);
        return;
    }
    SGLog(@"sing: %@, seeking Spotify back to %.2f s", why, heard);
    SGKaraokeSeek((NSInteger)llround(heard * 1000));
}

// A seek or a skip Spotify was asked for and has not carried out yet: until then its mixer hands over what came before
// it, which read ahead would play after the jump, so nothing is read ahead (a cap of 0) until Spotify reports the new
// track or the target (a seek's, 0 for a skip's), or kLandWithin passes. Hooks set it from any thread, tick and the
// track watcher clear it on main.
static const NSTimeInterval kLandWithin = 5;
// On the queue's last track the lead is let play out a second before Spotify's decoder reaches the end, where Spotify
// may stop its output with the lead still held.
static const double kEndMargin = 1;

// The track after this one, the same one on repeat; nil at the end of the queue.
static NSString *nextTrack(SPTPlayerState *state) {
    if (state.options.repeatingTrack) return SGURIString(state.track.URI);
    id future = [state respondsToSelector:@selector(future)] ? state.future : nil;
    id next = [future isKindOfClass:NSArray.class] ? [(NSArray *)future firstObject] : nil;
    return [next isKindOfClass:objc_getClass("SPTPlayerTrack")] ? SGURIString([(SPTPlayerTrack *)next URI]) : nil;
}

static _Thread_local BOOL sg_mixCommand;
static NSString *sg_mixDestination;

void SGSingPerformMixCommand(NSString *destination, dispatch_block_t command) {
    sg_mixDestination = destination;
    BOOL previous = sg_mixCommand;
    sg_mixCommand = YES;
    @try { command(); }
    @finally { sg_mixCommand = previous; }
}

void SGSingEndMix(void) {
    sg_mixDestination = nil;
}

static void commanded(NSString *why, double target) {
    SGSingEngine *engine = atomic_load(&sg_engine);
    if (!engine) return;
    NSString *track = SGURIString(SGPlayerState().track.URI);
    double lead = SGSingEngineLead(engine);
    os_unfair_lock_lock(&sg_commandAdmission);
    BOOL protect = SGSingEngineOn(engine);
    if (protect || lead > 0) {
        CFAbsoluteTime at = CFAbsoluteTimeGetCurrent();
        sg_lastFlush = at;
        if (protect) SGSingCommandBegin(engine, track, target, at);
        else SGSingEngineFlush(engine);
    }
    os_unfair_lock_unlock(&sg_commandAdmission);
    if (!protect && lead <= 0) return;
    if (lead > 0) SGLog(@"sing: %@, the %.1f s held ahead are dropped", why, lead);
    dispatch_async(dispatch_get_main_queue(), ^{ reconcileWatch(); });
}

static void updateCap(void) {
    SGSingEngine *engine = atomic_load(&sg_engine);
    SPTPlayerState *state = SGPlayerState();
    if (!engine) return;
    static BOOL wasLast;
    BOOL last = state.duration > 0 && !nextTrack(state) && !state.options.repeatingContext;
    if (last != wasLast) {
        wasLast = last;
        SGLog(@"sing: %@", last ? @"the queue's last track: the lead is let play out a second before its end" : @"a track follows: the lead is read ahead to the end");
    }
    double cap = last ? fmax(0, state.duration - rawPosition(state) - kEndMargin) : INFINITY;
    SGSingCommandCap(engine, cap);
}

// The seek or skip on its way landed, or is given up on: the lead is read ahead again.
static void checkLanding(SPTPlayerState *state) {
    SGSingCommand command = SGSingCommandRead();
    if (!command.at) return;
    NSString *track = SGURIString(state.track.URI);
    NSDate *stamp = [state respondsToSelector:@selector(timestamp)] ? state.timestamp : nil;
    double at = state ? SGSingSourceAsOf(state) : -1;
    CFAbsoluteTime reported = [stamp isKindOfClass:NSDate.class] ? stamp.timeIntervalSinceReferenceDate : NAN;
    BOOL landed = state && SGSingCommandLanded(command, track, reported, at);
    double waited = CFAbsoluteTimeGetCurrent() - command.at;
    if (!landed && waited < kLandWithin) return;
    if (!SGSingCommandFinish(command)) return;
    updateSongs();
    SGLog(@"sing: %@ %.2f s after it was asked, the lead is read ahead again", landed ? [NSString stringWithFormat:@"Spotify landed at %.2f s", at]
          : [NSString stringWithFormat:@"no landing reported (Spotify at %.2f s, %@)", at, command.target < 0 ? @"a relative seek" : [NSString stringWithFormat:@"asked for %.2f s", command.target]], waited);
    updateCap();
}

static const double kLoadAhead = 25, kLetGo = 60, kTail = 3, kJump = 1.5;
typedef struct {
    NSString *track;
    unsigned serial;
    double line;
} Playing;
static Playing sg_before, sg_playing, sg_following;
static unsigned sg_serials, sg_missedIn;
static NSString *sg_songsModel;
static NSMutableDictionary<NSString *, SGSingSong *> *sg_songs;
static NSMutableSet<NSString *> *sg_opening;

static SGSingSong *songOf(NSString *track) {
    SGSingSong *song = sg_songs[track];
    if (song || [sg_opening containsObject:track]) return song;
    [sg_opening addObject:track];
    NSMutableSet *opening = sg_opening;
    SGSingCacheOpen(track, sg_songsModel, SGStagePartsApart() ? kSGSingMostStems : 1, ^(SGSingSong *opened) {
        [opening removeObject:track];
        if (opening != sg_opening) return;
        sg_songs[track] = opened;
        if (SGSingRuns()) {
            apply();
            reconcileWatch();
        }
    });
    return nil;
}

static double heardOf(SPTPlayerState *state) {
    double raw = state ? rawPosition(state) : -1;
    // A cache lookup at seek landing must not pin the player's clock to the pre-fill lead.
    return raw < 0 ? NAN : raw - leadForState(state, NO);
}

static void forgetSongs(void) {
    sg_songs = [NSMutableDictionary dictionary];
    sg_opening = [NSMutableSet set];
    sg_before.serial = ++sg_serials;
    sg_playing.serial = ++sg_serials;
    sg_following.serial = ++sg_serials;
}

static void updateSongs(void) {
    SGSingEngine *engine = atomic_load(&sg_engine);
    if (!engine) return;
    SPTPlayerState *state = SGPlayerState();
    NSString *track = SGURIString(state.track.URI);
    BOOL keeps = SGSingRuns() && !stageWithoutModel() && !sg_resting && !sg_refused && !sg_stopKind && !standIn();
    NSString *model = keeps ? SGSingModelIdentity(SGSingModelURLs()) : nil;
    double heard = model && track && !SGSingCommandRead().at ? heardOf(state) : NAN;
    if (!isfinite(heard)) {
        SGSingEngineSetSongs(engine, NULL, 0);
        if (!model && sg_songsModel) {
            sg_songsModel = nil;
            forgetSongs();
        }
        return;
    }
    if (![model isEqualToString:sg_songsModel]) {
        sg_songsModel = model;
        forgetSongs();
    }
    SGSingEngineStats stats = SGSingEngineReadStats(engine);
    double played = (double)stats.playedTicks / kSGSingTicksPerSecond, line = heard - played;
    BOOL another = ![track isEqualToString:sg_playing.track];
    if (another || fabs(line - sg_playing.line) > kJump) {
        BOOL follows = [track isEqualToString:sg_following.track] && (another || sg_playing.line - line > state.duration / 2);
        sg_before = follows ? sg_playing : (Playing){0};
        sg_playing = (Playing){track, follows ? sg_following.serial : ++sg_serials, line};
        if (follows) sg_following = (Playing){0};
    }
    sg_playing.line = line;
    NSString *next = nextTrack(state);
    if (next != sg_following.track && ![next isEqualToString:sg_following.track]) sg_following = (Playing){next, ++sg_serials, 0};
    SGSingPlace places[3];
    int count = 0;
    if (heard < 0 && sg_before.track) places[count++] = (SGSingPlace){songOf(sg_before.track), sg_before.line + played, sg_before.serial};
    places[count++] = (SGSingPlace){songOf(track), heard, sg_playing.serial};
    if (next && state.duration > 0) places[count++] = (SGSingPlace){songOf(next), heard - state.duration, sg_following.serial};
    SGSingEngineSetSongs(engine, places, count);
    for (NSString *old in sg_songs.allKeys) {
        if (![old isEqualToString:track] && ![old isEqualToString:next] && !(heard < 0 && [old isEqualToString:sg_before.track])) {
            [sg_songs[old] flush];
            [sg_songs removeObjectForKey:old];
        }
    }
}

static double keptAhead(void) {
    SPTPlayerState *state = SGPlayerState();
    double heard = heardOf(state), duration = state.duration;
    if (!sg_songsModel || !sg_playing.track || !isfinite(heard) || duration <= 0) return 0;
    if ([sg_opening containsObject:sg_playing.track]) return INFINITY;
    double at = fmax(0, heard), gap = [sg_songs[sg_playing.track] gapAfter:at];
    if (gap < duration - kTail || (!sg_songs[sg_playing.track].savedSeconds && gap <= at)) return fmax(0, gap - at);
    NSString *next = nextTrack(state);
    if (!next) return state.options.repeatingContext ? duration - at : INFINITY;
    return duration - at + [sg_songs[next] gapAfter:0];
}

static BOOL modelNeeded(void) {
    if (stageWithoutModel()) return sg_modelNeeded = NO;
    SGSingEngine *engine = atomic_load(&sg_engine);
    if (!engine || !sg_songsModel) return sg_modelNeeded = YES;
    if (SGSingCommandRead().at) return sg_modelNeeded;
    SPTPlayerState *state = SGPlayerState();
    if (SGSingEngineWantsModel(engine) && !(state.duration > 0 && rawPosition(state) > state.duration - kTail - 2)) sg_missedIn = sg_playing.serial;
    if (sg_missedIn && sg_missedIn == sg_playing.serial) return sg_modelNeeded = YES;
    double kept = keptAhead();
    return sg_modelNeeded = !sg_active || sg_leaving ? kept < INFINITY : kept < (sg_modelNeeded ? kLetGo : kLoadAhead);
}

static void writeSongs(void) {
    for (SGSingSong *song in sg_songs.allValues) [song flush];
}

void SGSingForgetSongs(void) {
    SGSingCacheDelete();
    forgetSongs();
    if (SGSingRuns()) apply();
}

// A call, Siri or another app's audio began or ended. iOS does not always say it ended: sound rendered with Spotify
// playing, a second on, says it (tick).
static void interrupted(BOOL began, NSString *why) {
    if (began) {
        sg_interruptedAt = CFAbsoluteTimeGetCurrent();
        atomic_store(&sg_rendered, false);
        sg_silentSince = 0;
    }
    SGLog(@"sing: an interruption (a call, Siri, another app's audio) %@%@", why, began == sg_interrupted ? @""
          : began ? [NSString stringWithFormat:@": the worker is held, the model and the %.2f s held ahead kept", SGSingHeldLead()] : @": Karaoke separates again");
    if (began == sg_interrupted) return;
    sg_interrupted = began;
    apply();
    announce();
}

// The headphones Spotify played on are gone, and iOS has it pause: the lead is let go there with nothing heard lost, so
// the song resumes in step on the new route whatever Spotify does with its output meanwhile. A route that plays on
// keeps it, where a seek would be heard; iOS's spatial audio and AirPlay are read again for any.
static void routeChanged(AVAudioSessionRouteChangeReason reason) {
    if (!atomic_load(&sg_engine)) return;
    NSArray *outputs = [AVAudioSession.sharedInstance.currentRoute.outputs valueForKey:@"portType"];
    SGLog(@"sing: the route changed (reason %lu), now %@", (unsigned long)reason, [outputs componentsJoinedByString:@", "]);
    if (reason == AVAudioSessionRouteChangeReasonOldDeviceUnavailable) dropLead(@"the headphones it played on are gone", SGPlayerState());
}

static BOOL publishStatus(void) {
    static BOOL sounded;
    SGSingState state = stateNow();
    NSString *text = textOf(state);
    BOOL sounds = SGStageSounds();
    if (state != sg_shown || ![text isEqualToString:sg_shownText] || sounds != sounded) {
        sg_shown = state;
        sg_shownText = text;
        sounded = sounds;
        announce();
        return YES;
    }
    return NO;
}

static void tick(void) {
    readHead();
    // The Sing page gone a second ago: Sing may rest.
    updateRest();
    updatePart();
    SPTPlayerState *player = SGPlayerState();
    if (player) {
        sg_lastRaw = rawPosition(player);
        sg_lastDuration = player.duration;
        // Seen soon after it is reported, its lead is kept for as long as it stands (SGSingEngineLeadAt).
        SGSingLeadOf(player);
    }
    checkLanding(player);
    updateSongs();
    BOOL needed = sg_modelNeeded;
    if (SGSingRuns() && modelNeeded() != needed) apply();
    updateCap();
    // Spotify plays and its music output has not rendered for 3 s, outside an interruption: it plays on another device.
    // Its output reached but not taken over is a failure of its own (SGSingCurrentState).
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    BOOL rendered = atomic_exchange(&sg_rendered, false), playing = player.isPlaying && !player.isPaused && !player.isLoading;
    if (rendered || !playing || sg_interrupted) sg_silentSince = 0;
    else if (!sg_silentSince) sg_silentSince = now;
    BOOL elsewhere = sg_silentSince && now - sg_silentSince >= kNoOutputFor && !(atomic_load(&sg_outputStarted) && !SGPlayerSpeedAllowed());
    if (elsewhere != sg_elsewhere) {
        sg_elsewhere = elsewhere;
        if (SGSingRuns() && readRefusal()) {
            apply();
            announce();
        }
    }
    if (sg_interrupted && rendered && playing && now - sg_interruptedAt > 1) interrupted(NO, @"is over: Spotify plays again");
    SGSingEngine *engine = atomic_load(&sg_engine);
    if (engine && !SGSingEngineOn(engine) && sg_drainPending) {
        uint64_t renderCount = atomic_load(&sg_engineRenderSequence) / 2;
        SGSingEngineStats stats = SGSingEngineReadStats(engine);
        if (stats.written == stats.played && !stats.flushPending && !stats.running) {
            if (!atomic_load(&sg_staged) && renderCount == 0) {
                sg_drainPending = NO;
                sg_drainSawQuiet = NO;
            } else if (sg_drainSawQuiet) {
                if (renderCount != sg_drainLastRenderCount) {
                    if (stats.played == sg_drainLastPlayed) {
                        sg_drainPending = NO;
                        sg_drainSawQuiet = NO;
                    } else {
                        sg_drainLastPlayed = stats.played;
                        sg_drainLastRenderCount = renderCount;
                    }
                }
            } else if (renderCount != 0) {
                sg_drainLastPlayed = stats.played;
                sg_drainLastRenderCount = renderCount;
                sg_drainSawQuiet = YES;
            }
        } else {
            sg_drainSawQuiet = NO;
        }
    }
    logClock(engine);
    logAheadStops(engine);
    if (stateNow() == SGSingStateSinging) sg_sangThisTrack = YES;
    // A Neural Engine copy that failed a window (Core ML's error) is given up on for the launch. One that is only slow
    // stays: falling behind is the budget's, as on any copy.
    SGSingSeparator *current = SGSingLoaderSeparator();
    if (current && [current stats].fastFailed) {
        // Even with the screen locked: the CPU may no longer be resident in this running session.
        SGSingLoaderDropFast(@"failed a window");
        neuralFailed(SGL(@"settings.karaoke.note.neural_reason.failed_window", @"failed a window"));
    }
    if (engine && SGSingRuns() && !sg_stopKind && SGSingEngineGaveUp(engine)) {
        BOOL forGood = ++sg_giveUps >= kGiveUpsKept;
        sg_stopKind = forGood ? SGSingStopForGood : SGSingStopBehind;
        SGLog(@"sing: stopped, the vocals fell short for 8 s, %d in a row%@", sg_giveUps, forGood ? @", so until switched off and on" : @"");
        apply();
    }
    // Now and then while on, what the model costs on this iPhone.
    static CFAbsoluteTime summarized;
    if (engine && SGSingRuns() && CFAbsoluteTimeGetCurrent() - summarized >= 30) {
        summarized = CFAbsoluteTimeGetCurrent();
        SGSingEngineStats stats = SGSingEngineReadStats(engine);
        SGSingSeparator *separator = SGSingLoaderSeparator();
        SGSingSeparatorStats copies = separator ? [separator stats] : (SGSingSeparatorStats){0};
        NSString *fastPart = !neuralWanted() && SGSingLoaderFastState() == SGSingFastNone ? @"no Neural Engine copy"
            : [NSString stringWithFormat:@"Neural Engine copy %@, %llu at %.0f ms",
               @[@"not started", @"loading", @"ready", @"skipped", @"failed", @"timed out"][(NSUInteger)SGSingLoaderFastState()], copies.windows[1], copies.averageMS[1]];
        NSString *last = copies.windows[0] + copies.windows[1] == 0 ? @"none run yet" : copies.fast ? @"the last on the Neural Engine" : @"the last on the CPU";
        SGLog(@"sing: %@, %llu windows at %.0f ms each and %llu passed in breaks or silence, %.1f s saved, %.1f s model (1750 ms keeps up; CPU copy %llu at %.0f ms, %@, %llu redone on the CPU, %@), "
              @"lead %.2f s of %.2f s (the clock's %.2f s), %.2f s separated ahead, %llu frames dry, %.1f s dropped, %.1f s of 8 s short%@, %llu failures, Spotify %@, "
              @"thermal state %s, %@, Runs on %@%@",
              textOf(stateNow()), stats.windows, stats.averageMS, stats.rested, stats.fromCache, stats.fromModel, copies.windows[0], copies.averageMS[0], fastPart,
              copies.fallbacks, last, stats.lead, stats.targetLead, player ? SGSingLeadOf(player) : 0, stats.ready,
              stats.dryFrames, stats.dropped, stats.budgetSpent, stats.budgetHeld ? @" (held while the Neural Engine copy loads)" : @"", stats.failures, sg_active ? @"active" : @"not active", SGSingThermalName(),
              SGSingMemoryText(), runsOnName(),
              sg_headListening ? @", the stage follows the head" : @"");
    }
    publishStatus();
    reconcileWatch();
}

static BOOL stageNeeded(void) {
    SGSingEngine *engine = atomic_load(&sg_engine);
    if (!engine) return NO;
    if (SGSingEngineOn(engine) || SGSingHeldLead() > 0 || sg_watch != nil) return YES;
    if (sg_drainPending) return YES;
    return engineHasBufferedFrames(engine);
}

static void syncStage(void) {
    BOOL wanted = stageNeeded();
    if (wanted == sg_stageInstalled) return;
    sg_stageInstalled = wanted;
    SGPlayerSetStage(wanted ? stage : NULL);
    #if SG_DRIVER
    if (!wanted) atomic_store(&sg_anchorStageActive, false);
    #endif
}

static BOOL watchNeeded(void) {
    SPTPlayerState *player = SGPlayerState();
    BOOL playing = player.isPlaying && !player.isPaused;
    BOOL playback = playing || player.isLoading;
    SGSingEngine *engine = atomic_load(&sg_engine);
    BOOL draining = engine && (sg_drainPending || engineHasBufferedFrames(engine));
    return (engine && SGSingCommandRead().at)
        || (sg_interrupted && playing && !player.isLoading && engine)
        || (playing && draining)
        || SGSingLoaderPreparingSeconds() >= 0
        || (SGSingRuns() && (stageSource() == SGStageBands || !SGSingMissing()) &&
            (playback || sg_elsewhere || SGSingLoaderCurrentState() == SGSingLoaderLoading
             || SGSingLoaderFastState() == SGSingFastLoading || (!sg_resting && canRest())));
}

static void reconcileWatch(void) {
    SGSingEngine *engine = atomic_load(&sg_engine);
    if (engine && !SGSingEngineOn(engine) && !atomic_load(&sg_engineRenderSequence) && !SGSingEngineReadStats(engine).running) {
        sg_drainPending = sg_drainSawQuiet = NO;
    }
    BOOL wanted = watchNeeded();
    if (!wanted) {
        if (sg_watch && (sg_elsewhere || sg_refused == kElsewhere)) {
            sg_elsewhere = NO;
            readRefusal();
        }
        // A final status observer can itself change demand (for example by reading the lines).
        if (publishStatus()) wanted = watchNeeded();
    }
    if (wanted != (sg_watch != nil)) {
        sg_silentSince = 0;
        atomic_store(&sg_rendered, false);
        if (wanted) {
            updateCap();
            sg_watch = [NSTimer scheduledTimerWithTimeInterval:kWatchEvery repeats:YES block:^(NSTimer *timer) { tick(); }];
        } else {
            [sg_watch invalidate];
            sg_watch = nil;
        }
    }
    syncStage();
}

@interface SGSingTrackWatcher : NSObject <SGPlayerStateObserver>
@end

@implementation SGSingTrackWatcher
// A new track well before the last one's end was played, not reached: the lead is the old track's.
- (void)playerStateDidChange:(SPTPlayerState *)state {
    if (SGSingRuns() && readRefusal()) {
        apply();
        announce();
    }
    // Paused music is when the Neural Engine copy may be prepared ahead (prepareAhead).
    if (state.isPaused) prepareAheadSoon();
    updateHead();
    checkLanding(state);
    updatePart();
    updateSongs();
    if (state.isPaused) writeSongs();
    if (sg_watch) publishStatus();
    // Paused while not separating: the lead is dropped with nothing heard lost. Not through an interruption, which
    // holds the worker and keeps the lead for when Spotify plays again.
    SGSingEngine *engine = atomic_load(&sg_engine);
    if (engine) SGSingEngineSetPlaybackPaused(engine, state.isPaused);
    if (state.isPaused && !sg_interrupted && !SGSingEngineSeparating(engine)) dropLead(@"paused while not separating", state);
    NSString *track = SGURIString(state.track.URI);
    BOOL another = track && sg_lastTrack && ![track isEqualToString:sg_lastTrack];
    if (another) setSeekAnchor((SeekAnchor){-1, 0});
    // The queue's next track, up to a crossfade early, is reached: its lead is kept.
    static NSString *expected;
    double slack = kEndSlack + kWatchEvery + (another && [track isEqualToString:expected] ? kCrossfadeMost : 0);
    if (another && ![track isEqual:sg_mixDestination] && sg_lastRaw >= 0 && sg_lastDuration > 0 && sg_lastDuration - sg_lastRaw > slack && CFAbsoluteTimeGetCurrent() - sg_lastFlush > 1) {
        flush(@"another track was played");
    }
    if (track) sg_lastTrack = track;
    expected = nextTrack(state);
    updateCap();
    if (another) {
        // A track Sing kept up with to its end clears the count of falls behind.
        if (!sg_stopKind && sg_sangThisTrack) sg_giveUps = 0;
        sg_sangThisTrack = NO;
        retry(@"a new track", YES);
    }
    reconcileWatch();
}
@end

#pragma mark - the heat

static void readHeat(void) {
    static NSProcessInfoThermalState last;
    NSProcessInfoThermalState thermal = NSProcessInfo.processInfo.thermalState;
    BOOL cooler = thermal < last;
    last = thermal;
    // A cooler iPhone runs the model faster.
    if (cooler) retry([NSString stringWithFormat:@"the iPhone is cooler (%s)", SGSingThermalName()], NO);
    if (cooler) prepareAhead();
    // Serious and Critical hold; Fair lets it run again.
    BOOL hot = thermal >= NSProcessInfoThermalStateSerious;
    if (hot == sg_hot) return;
    sg_hot = hot;
    SGLog(@"sing: the iPhone is %@ (thermal state %s)%@", hot ? @"hot" : @"cool again", SGSingThermalName(),
          hot && SGHidden(SGKeySingIgnoreHeat) ? @", and heat warnings are ignored" : @", the engine held");
    apply();
    announce();
}

#pragma mark - Spotify's clock and commands

%hook SPTPlayerState
// For a paused state, which holds still there.
- (double)positionAsOfTimestamp {
    double position = %orig;
    if (sg_rawPosition || position < 0) return position;
    double lead = SGSingLeadOf(self);
    return lead != 0 ? MAX(0, position - lead) : position;
}
// Run on, the lead is taken off after, not before: a track reached as the last one ends is reported with less of it
// handed over than the lead holds, and its clock stays at 0 until its first frame plays rather than running on from the
// title change.
- (double)position {
    if (sg_rawPosition || !atomic_load_explicit(&sg_engine, memory_order_acquire)) return %orig;
    double position = rawPosition(self);
    if (position < 0) return position;
    double lead = SGSingLeadOf(self);
    return lead != 0 ? MAX(0, position - lead) : position;
}
%end

// The lock screen's elapsed time, when Spotify gives it its own count, which runs off what is heard by the state's
// lead. Which of the player's getters Spotify's now playing code reads is not known, so the time is moved only when it
// is nearer Spotify's own count than the heard one: one already taken through the hook above is left as it is.
%hook MPNowPlayingInfoCenter
- (void)setNowPlayingInfo:(NSDictionary *)info {
    if (self != MPNowPlayingInfoCenter.defaultCenter) {
        %orig;
        return;
    }
    SPTPlayerState *state = SGPlayerState();
    double lead = state ? SGSingLeadOf(state) : 0;
    NSNumber *elapsed = info[MPNowPlayingInfoPropertyElapsedPlaybackTime];
    if (fabs(lead) > 0.05 && [elapsed isKindOfClass:NSNumber.class]) {
        double raw = rawPosition(state), at = elapsed.doubleValue;
        if (raw >= 0 && fabs(at - raw) < fabs(at - (raw - lead))) {
            NSMutableDictionary *heard = [info mutableCopy];
            heard[MPNowPlayingInfoPropertyElapsedPlaybackTime] = @(MAX(0, at - lead));
            %orig(heard);
            return;
        }
    }
    %orig;
}
%end

%hook SPTEsperantoPlayer
// Each seek runs on into the last one with the creator's timestamp (seekTo: 0x1096db0c0 into seekTo:options:, that
// and seekTo:relative: into seekTo:relative:options:, that into the last, which sends the position times 1000 as
// milliseconds). Flush only there, with read-ahead already held, and anchor absolute seeks (relative 0).
- (id)seekTo:(double)position relative:(long long)relative options:(id)options creatorTimestampPositionMs:(double)creator {
    if (sg_mixCommand) return %orig;
    commanded(@"Spotify seeks", relative == 0 ? position : -1);
    if (relative == 0) {
        SGSingEngine *engine = atomic_load(&sg_engine);
        if (engine) setSeekAnchor((SeekAnchor){position, SGSingEngineReadStats(engine).writtenTicks});
    }
    return %orig;
}
// Every skip of Spotify's ends up in one of these two; a skip back early in a track starts it again, at 0.
- (id)skipToNextTrackWithOptions:(id)options track:(id)track loggingParams:(id)params {
    if (!sg_mixCommand) commanded(@"Spotify skips", 0);
    return %orig;
}
- (id)skipToPreviousTrackWithOptions:(id)options track:(id)track loggingParams:(id)params {
    commanded(@"Spotify skips back", 0);
    return %orig;
}
- (id)stop {
    flush(@"Spotify stops");
    return %orig;
}
%end

%ctor {
    sg_outputReachable = SGPlayerWatchMusicOutput(musicOutputChanged);
    if (!sg_outputReachable) SGLog(@"sing: Spotify's output cannot be watched, Sing cannot read its format");
    SGPlayerSetLeadReaders(SGSingHeldLead, SGSingLeadOf);
    takeOverSpatialVoice();
    sg_frontSeconds = SGStageNumber(SGKeyStageFront);
    %init;
    SGRequireClasses(@[@"SPTPlayerState", @"SPTEsperantoPlayer"]);
    // Runs on is Automatic or CPU only: GPU, Neural Engine and GPU and Neural Engine (2-4) are Automatic now, as is every
    // value of the earlier key (GPU, GPU and Neural Engine, Neural Engine). The GPU's memory of a stuck load and the
    // one-model test's switch are gone with them.
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSInteger units = runsOn();
    if (units > 1) SGLog(@"sing: Runs on was %ld, which is gone, so it is Automatic", (long)units);
    for (NSString *key in @[SGKeySingComputeUnits, SGKeySingComputeUnitsBefore, @"spotifyglass.sing.gpuStuckOn", @"spotifyglass.sing.oneModel"]) {
        if (units == 1 && [key isEqualToString:SGKeySingComputeUnits]) continue;
        if ([defaults objectForKey:key]) [defaults removeObjectForKey:key];
    }
    // The 489 MB model this one replaces, deleted off the main thread once this one is in (kept and run until then).
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{ SGSingRemoveOldModel(); });
    dispatch_async(dispatch_get_main_queue(), ^{
        static SGSingTrackWatcher *watcher;
        watcher = [SGSingTrackWatcher new];
        SGAddPlayerStateObserver(watcher);
        SGSingLoaderSetChanged(^{ loaderChanged(); });
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        // Posted on whichever thread saw the change: handed to main without waiting.
        [center addObserverForName:NSProcessInfoThermalStateDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
            dispatch_async(dispatch_get_main_queue(), ^{ readHeat(); });
        }];
        // Low Power Mode going off may let the Neural Engine copy be prepared ahead.
        [center addObserverForName:NSProcessInfoPowerStateDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (SGStageOn()) { apply(); announce(); }
                prepareAheadSoon();
            });
        }];
        // Headphones in or out, or iOS's own spatial audio switched.
        for (NSNotificationName name in @[AVAudioSessionRouteChangeNotification, AVAudioSessionSpatialPlaybackCapabilitiesChangedNotification]) {
            // Posted on the audio session's thread: handed to main without waiting, so it cannot deadlock against main.
            [center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
                NSNumber *reason = [note.name isEqualToString:AVAudioSessionRouteChangeNotification] ? note.userInfo[AVAudioSessionRouteChangeReasonKey] : nil;
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (reason) routeChanged(reason.unsignedIntegerValue);
                    if (SGSingRuns() && readRefusal()) {
                        apply();
                        announce();
                    }
                    updateHead();
                    reconcileWatch();
                });
            }];
        }
        // A call, Siri or another app's audio. Posted on the audio session's thread too.
        [center addObserverForName:AVAudioSessionInterruptionNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
            BOOL began = [note.userInfo[AVAudioSessionInterruptionTypeKey] unsignedIntegerValue] == AVAudioSessionInterruptionTypeBegan;
            BOOL resume = [note.userInfo[AVAudioSessionInterruptionOptionKey] unsignedIntegerValue] & AVAudioSessionInterruptionOptionShouldResume;
            dispatch_async(dispatch_get_main_queue(), ^{
                interrupted(began, began ? @"began" : resume ? @"ended, iOS says Spotify may resume" : @"ended, iOS says Spotify should not resume");
            });
        }];
        // A load starts only while Spotify is active, so never in a launch into the background.
        [center addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            sg_active = YES;
            sg_leaving = NO;
            SGSingLoaderSetForeground(YES);
            if (SGSingRuns()) apply();
            prepareAheadSoon();
            reconcileWatch();
        }];
        [center addObserverForName:UIApplicationWillResignActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            sg_leaving = YES;
            if (SGSingRuns()) apply();
            sg_active = NO;
            SGSingLoaderSetForeground(NO);
            writeSongs();
            reconcileWatch();
        }];
        [center addObserverForName:SGWillRestartNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
            writeSongs();
            SGSingCacheWait();
        }];
        // Low on memory, the model goes at once, before iOS closes Spotify for it.
        void (^memoryWarning)(void) = ^{
            if (SGHidden(SGKeySingIgnoreMemory)) {
                SGLog(@"sing: iOS warned that memory is low; the model is kept (Ignore memory warnings)");
                return;
            }
            SGSingLoaderPurge(@"iOS warned that memory is low");
            // Over a stop for falling behind, which would load the model again with the next track whatever the memory.
            if (!SGSingRuns() || (sg_stopKind && sg_stopKind != SGSingStopBehind)) return;
            sg_stopKind = SGSingStopMemory;
            apply();
            announce();
        };
        [center addObserverForName:UIApplicationDidReceiveMemoryWarningNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
            if (NSThread.isMainThread) memoryWarning();
            else dispatch_async(dispatch_get_main_queue(), memoryWarning);
        }];
        __block BOOL modelReady = SGSingModelCurrentState() == SGSingModelReady;
        [center addObserverForName:SGSingChangedNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
            // The model chosen may be another, with or without the instruments apart.
            applyInstruments(atomic_load(&sg_engine));
            applyStage(atomic_load(&sg_engine));
            updateRest();
            BOOL wasReady = modelReady;
            modelReady = SGSingModelCurrentState() == SGSingModelReady;
            if (!modelReady) {
                if (wasReady) SGSingLoaderPurge(@"the voice model is gone from the iPhone");
                SGSingEngine *engine = atomic_load(&sg_engine);
                if (sg_resting || (engine && SGSingEngineOn(engine))) apply();
            } else if (SGSingRuns() && sg_active && !sg_resting && !(sg_hot && !SGHidden(SGKeySingIgnoreHeat))
                       && (SGSingLoaderCurrentState() == SGSingLoaderIdle || ![SGSingLoaderURLs() isEqual:SGSingModelURLs()])) {
                // A download finishing with the mic already on loads the model, or the update in place of the old one
                // (whose files are gone; its copies in memory run until the new ones are in).
                apply();
            }
            reconcileWatch();
        }];
        sg_active = UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
        SGSingLoaderSetForeground(sg_active);
        readHeat();
        if (SGSingRuns()) {
            readRefusal();
            apply();
        }
        prepareAheadSoon();
        reconcileWatch();
    });
}
