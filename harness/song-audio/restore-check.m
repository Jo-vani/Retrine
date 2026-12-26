#import <Foundation/Foundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import <pthread.h>
static AudioComponent remoteComponent;
static AudioUnit unreadableHardware;
static OSStatus fixtureGetProperty(AudioUnit unit, AudioUnitPropertyID property, AudioUnitScope scope, AudioUnitElement bus,
                                   void *data, UInt32 *size) {
    if (unit == unreadableHardware && property == kAudioUnitProperty_StreamFormat && scope == kAudioUnitScope_Output && bus == 0)
        return kAudioUnitErr_InvalidProperty;
    return AudioUnitGetProperty(unit,property,scope,bus,data,size);
}
static OSStatus fixtureDescription(AudioComponent component, AudioComponentDescription *description) {
    OSStatus status = AudioComponentGetDescription(component, description);
    if (!status && component == remoteComponent) {
        description->componentType = kAudioUnitType_Output;
        description->componentSubType = kAudioUnitSubType_RemoteIO;
    }
    return status;
}
static dispatch_block_t beforeMainLock, graceDeadline;
static int fixtureLock(pthread_mutex_t *lock) {
    if (NSThread.isMainThread && beforeMainLock) {
        dispatch_block_t action = beforeMainLock;
        beforeMainLock = nil;
        action();
    }
    return pthread_mutex_lock(lock);
}
static void fixtureAfter(dispatch_time_t when, dispatch_queue_t queue, dispatch_block_t action) {
    graceDeadline = action;
}
#define pthread_mutex_lock fixtureLock
#define dispatch_after fixtureAfter
static uint64_t renderClockNS;
#define clock_gettime_nsec_np(clock) renderClockNS
#define AudioComponentGetDescription fixtureDescription
#define AudioUnitGetProperty fixtureGetProperty
#import "SpeedPitch.gen.m"
#undef clock_gettime_nsec_np
#undef AudioUnitGetProperty
#undef AudioComponentGetDescription
#undef dispatch_after
#undef pthread_mutex_lock
#import "SpeedPitchSongs.m"
#import "../harness-fail.h"
#import "Shared/Haptics/Haptics.h"
#import "Settings/SGPageStyle.h"
#import "Shared/Lossless/SGPCMReplacement.h"

static SPTPlayerState *state;
static BOOL remotePlayback;
BOOL SGPlayerPlaybackIsRemote(void) { return remotePlayback; }
NSNotificationName const SGPlayerPlaybackLocationDidChangeNotification = @"fixture.playbackLocation";
static NSString *uri;
static BOOL follows = YES;
static float reverb;
static BOOL rejectCreate, rejectPitch;
static BOOL failVari, failCompensation, failRollbackPitch;
static BOOL rejectNextPitch;
static OSType failedReset, failedCreate;
static dispatch_block_t creating, rateWritten, resetting, readingLead;
static float marker;
static double tone = 375, trackPosition = 12, reportLead, heldLead;
static NSDate *trackStamp;
static AudioUnit sourceUnit, outputUnit;
static NSUInteger decoded;
static double sampleRate = 48000;
static BOOL packed;
void installPackedSing(void);
void finishPackedSing(void);

OSStatus RestoreCreate(AudioComponent c, AudioComponentInstance *instance) {
    if (creating) {
        dispatch_block_t action = creating;
        creating = nil;
        action();
    }
    AudioComponentDescription desc;
    HARNESS_CHECK(!AudioComponentGetDescription(c,&desc));
    return rejectCreate || desc.componentSubType == failedCreate ? kAudioUnitErr_FailedInitialization : AudioComponentInstanceNew(c, instance);
}
OSStatus RestoreParameter(AudioUnit unit, AudioUnitParameterID param, AudioUnitScope scope, AudioUnitElement element,
                          AudioUnitParameterValue value, UInt32 offset) {
    AudioComponentDescription desc;
    HARNESS_CHECK(!AudioComponentGetDescription(AudioComponentInstanceGetComponent(unit), &desc));
    BOOL vari = desc.componentSubType == kAudioUnitSubType_Varispeed;
    if (vari && failVari && value != 2) return kAudioUnitErr_InvalidParameter;
    if (!vari && param == kNewTimePitchParam_Rate && failCompensation && value == 2) return kAudioUnitErr_InvalidParameter;
    if (!vari && param == kNewTimePitchParam_Pitch && rejectPitch && (value == 700 || failRollbackPitch))
        return kAudioUnitErr_InvalidParameter;
    if (!vari && param == kNewTimePitchParam_Pitch && rejectNextPitch) {
        rejectNextPitch = NO;
        return kAudioUnitErr_InvalidParameter;
    }
    OSStatus result = AudioUnitSetParameter(unit, param, scope, element, value, offset);
    if (!result && vari && rateWritten) {
        dispatch_block_t action = rateWritten;
        rateWritten = nil;
        action();
    }
    return result;
}
OSStatus RestoreReset(AudioUnit unit, AudioUnitScope scope, AudioUnitElement element) {
    AudioComponentDescription desc;
    HARNESS_CHECK(!AudioComponentGetDescription(AudioComponentInstanceGetComponent(unit), &desc));
    if (resetting) {
        dispatch_block_t action = resetting;
        resetting = nil;
        action();
    }
    if (desc.componentSubType == failedReset) {
        failedReset = 0;
        return kAudioUnitErr_FailedInitialization;
    }
    return AudioUnitReset(unit, scope, element);
}

static OSStatus samples(void *ref, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *time, UInt32 bus,
                        UInt32 frames, AudioBufferList *buffers) {
    for (UInt32 i = 0; i < frames; i++) {
        float value = marker ?: .1 * sin(2*M_PI*tone*(decoded+i)/sampleRate);
        float *lane = buffers->mBuffers[0].mData;
        if (packed) lane[2*i] = lane[2*i+1] = value;
        else lane[i] = value;
    }
    decoded += frames;
    return noErr;
}

static void prepareOutput(AudioComponent component, AudioStreamBasicDescription format) {
    HARNESS_CHECK(!AudioComponentInstanceNew(component, &outputUnit));
    HARNESS_CHECK(!AudioUnitSetProperty(outputUnit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Input,0,&format,sizeof format));
    HARNESS_CHECK(!AudioUnitSetProperty(outputUnit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Output,0,&format,sizeof format));
    sg_setProperty = AudioUnitSetProperty;
    HARNESS_CHECK(outputFor(outputUnit) == &sg_outputs[0]);
    atomic_store(&sg_outputs[0].source, sourceUnit);
    AudioStreamBasicDescription client, hardware;
    HARNESS_CHECK(!settle(&sg_outputs[0], &client, &hardware, NULL, NULL));
    HARNESS_CHECK(!AudioUnitInitialize(outputUnit));
}

static void prepareSource(void) {
    AudioComponentDescription desc = { kAudioUnitType_FormatConverter, kAudioUnitSubType_AUConverter, kAudioUnitManufacturer_Apple };
    AudioComponent component = AudioComponentFindNext(NULL,&desc);
    HARNESS_CHECK(!AudioComponentInstanceNew(component, &sourceUnit));
    AudioStreamBasicDescription format = {sampleRate,kAudioFormatLinearPCM,kAudioFormatFlagsNativeFloatPacked | kAudioFormatFlagIsNonInterleaved,
                                          4,1,4,1,32,0};
    if (packed) format = (AudioStreamBasicDescription){48000,kAudioFormatLinearPCM,kAudioFormatFlagsNativeFloatPacked,8,1,8,2,32,0};
    AURenderCallbackStruct input = {samples, NULL};
    HARNESS_CHECK(!AudioUnitSetProperty(sourceUnit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Input,0,&format,sizeof format));
    HARNESS_CHECK(!AudioUnitSetProperty(sourceUnit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Output,0,&format,sizeof format));
    HARNESS_CHECK(!AudioUnitSetProperty(sourceUnit,kAudioUnitProperty_SetRenderCallback,kAudioUnitScope_Input,0,&input,sizeof input));
    HARNESS_CHECK(!AudioUnitInitialize(sourceUnit));
    prepareOutput(component, format);
}

@implementation SPTPlayerTrack
@dynamic artistURI, artistName, trackTitle, metadata, provider;
- (id)URI { return uri; }
@end
@implementation SPTPlayerState
@dynamic sleepTimer, contextURI, options, future, reverse;
- (SPTPlayerTrack *)track { return [SPTPlayerTrack new]; }
- (double)position { return trackPosition; }
- (double)positionAsOfTimestamp { return trackPosition; }
- (double)playbackSpeed { return 1; }
- (double)duration { return 300; }
- (BOOL)isPaused { return NO; }
- (BOOL)isPlaying { return YES; }
- (BOOL)isLoading { return NO; }
- (NSDate *)timestamp { return trackStamp ?: NSDate.date; }
@end
NSString *SGURIString(id value) { return value; }
SPTPlayerState *SGPlayerState(void) { return state; }
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) {}
BOOL SGDSPSwitch(NSString *key) { return reverb != 0; }
void SGDSPSetSwitch(NSString *key, BOOL on) { if (!on) reverb = 0; }
double SGDSPNumber(NSString *key) { return reverb; }
void SGDSPSetNumber(NSString *key, double value) { reverb = value; }
void SGPlayFeedback(SGFeedback feedback) {}
NSString *SGL(NSString *key, NSString *english) { return english; }
NSString *SGLyricsPiPMenuTitle(void) { return @"PiP"; }
BOOL SGPlayerMenuOffersAnimatedArtwork(void) { return NO; }
BOOL SGSponsorBlockContributeAvailable(void) { return NO; }
void SGSponsorBlockShowContribute(void) {}
BOOL SGPlayerMenuAnimatedArtwork(void) { return NO; }
void SGPlayerMenuSetAnimatedArtwork(BOOL on) {}
BOOL SGPlayerMenuReplaced(UIViewController *menu) { return NO; }
void SGPresentPopover(UIViewController *panel, UIView *from) {}
UIFont *SGCategoryCappedFont(UIFontTextStyle style, UIFontWeight weight, UIContentSizeCategory cap) {
    return [UIFont preferredFontForTextStyle:style];
}
UIFont *SGMonospacedDigitsFont(UIFont *font) { return font; }
BOOL SGEnabled(NSString *key) { return follows; }
void SGSetEnabled(NSString *key, BOOL on) { follows = on; }
BOOL SGJailbroken(void) { return NO; }
BOOL SGRebindImport(const char *name, void *fn, void **orig) { return NO; }
BOOL SGHookFunctionsInline(SGInlineHook *h, size_t n) { return NO; }
BOOL SGHookFunctionInline(SGInlineHook *h) { return NO; }
void *SGInlineHookOriginal(const SGInlineHook *h) { return NULL; }
BOOL SGCalledFromMainExecutable(void *pc) { return NO; }
void SGRequireClasses(NSArray *classes) {}

static void drainMain(void) {
    __block BOOL done = NO;
    dispatch_async(dispatch_get_main_queue(), ^{ done = YES; });
    NSDate *end = [NSDate dateWithTimeIntervalSinceNow:2];
    while (!done && end.timeIntervalSinceNow > 0) [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:end];
    HARNESS_CHECK(done);
}
static void mixer(BOOL ready) {
    atomic_store(&sg_music, ready ? &sg_outputs[0] : NULL);
    applyToFormat();
    drainMain();
}
static void play(NSString *track) {
    uri = [@"spotify:track:" stringByAppendingString:track];
    state = [SPTPlayerState new];
    [sg_songs playerStateDidReport:state];
}
static void expect(double rate, float pitch) {
    HARNESS_CHECK(SGPlayerSpeed() == rate && state.playbackSpeed == rate);
    HARNESS_CHECK(SGPlayerPitch() == pitch && loadFloat(&sg_semitoneBits) == pitch);
}
static void remember(NSUserDefaults *defaults, BOOL on) {
    [defaults setBool:on forKey:SGKeyRememberSpeedPitch];
    SGPlayerRememberSpeedPitchChanged(on);
}

static void waitSignal(dispatch_semaphore_t signal) {
    HARNESS_CHECK(!dispatch_semaphore_wait(signal, dispatch_time(DISPATCH_TIME_NOW, 3*NSEC_PER_SEC)));
}
static void renderFrames(void *lane, UInt32 frames) {
    static double frame;
    UInt32 channels = packed ? 2 : 1;
    AudioBufferList buffers = {1, {{channels,frames*channels*sizeof(float),lane}}};
    AudioTimeStamp time = {.mSampleTime = frame, .mFlags = kAudioTimeStampSampleTimeValid};
    frame += frames;
    AudioUnitRenderActionFlags flags = 0;
    HARNESS_CHECK(!AudioUnitRender(outputUnit,&flags,&time,0,frames,&buffers));
}
static void render(void *lane) { renderFrames(lane,1024); }
static void measure(double rate, double frequency) {
    float lane[2048], previous = 0;
    for (int i=0; i<24; ++i) render(lane);
    NSUInteger start = decoded, crossings = 0;
    const int frames = 96*1024;
    for (int i=0; i<frames; i+=1024) {
        render(lane);
        for (int j=0; j<1024; ++j) {
            float sample = lane[packed ? 2*j : j];
            if (previous <= 0 && sample > 0) ++crossings;
            previous = sample;
        }
    }
    HARNESS_CHECK(fabs((double)(decoded-start) - frames*rate) < kSGTimePitchMaxFrames);
    HARNESS_CHECK(fabs(crossings*sampleRate/frames - frequency) < 2);
}
static void movePitch(UIView *panel, UISlider *slider, float pitch) {
    for (NSNumber *event in @[@(UIControlEventTouchDown), @(UIControlEventValueChanged), @(UIControlEventTouchUpInside)]) {
        if (event.unsignedIntegerValue == UIControlEventValueChanged) slider.value = pitch;
        NSArray *actions = [slider actionsForTarget:panel forControlEvent:event.unsignedIntegerValue];
        HARNESS_CHECK(actions.count == 1);
        ((void (*)(id,SEL,id))objc_msgSend)(panel, NSSelectorFromString(actions.firstObject), slider);
    }
    HARNESS_CHECK(slider.value == pitch);
}
static void manualCases(NSUserDefaults *d) {
    sg_reachable = YES;
    play(@"ordinary");
    UIView *panel = [[NSClassFromString(@"SGSpeedPitchView") alloc] initWithFrame:CGRectMake(0,0,320,400)];
    __block UISlider *slider;
    SGForEachView(panel, ^(UIView *view) {
        if ([view isKindOfClass:UISlider.class] && [view.accessibilityLabel isEqual:@"Pitch"]) slider = (UISlider *)view;
    });
    HARNESS_CHECK(slider && slider.enabled);
    movePitch(panel,slider,4);
    HARNESS_CHECK(SGPlayerPitch() == 4 && [[d objectForKey:@"spotifyglass.speed.savedPitch"] isEqual:@4]);
    HARNESS_CHECK(!SGTrySetPlayerSpeed(1) && !SGTrySetPlayerPitch(4));
    prepareSource();
    Output *output = &sg_outputs[0];
    atomic_store(&output->taken,false);
    atomic_store(&sg_music,output);
    movePitch(panel,slider,3);
    HARNESS_CHECK(SGPlayerPitch() == 3 && !SGTrySetPlayerPitch(4));
    movePitch(panel,slider,4);
    atomic_store(&output->hardware.bytes,3);
    HARNESS_CHECK(!SGAcceptManualPlayerPitch(5));
    atomic_store(&output->hardware.bytes,4);
    output->notifyAttempted = YES;
    atomic_store(&output->running,true);
    HARNESS_CHECK(!SGAcceptManualPlayerPitch(5));
    atomic_store(&output->taken,true);
    rejectCreate = YES;
    HARNESS_CHECK(!SGAcceptManualPlayerPitch(5) && SGPlayerPitch() == 4);
    rejectCreate = NO;
    failedCreate = kAudioUnitSubType_Varispeed;
    HARNESS_CHECK(!SGTrySetPlayerSpeed(2) && state.playbackSpeed == 1);
    failedCreate = 0;
    mixer(YES);
    measure(1,tone*pow(2,4./12));

    HARNESS_CHECK(SGTrySetPlayerPitch(0));
    mixer(NO);
    [d setObject:@{@"pitch":@4} forKey:SGKeySpeedPitchBaseline];
    [d setObject:@{@"spotify:track:kept":@{@"speed":@1,@"pitch":@4,@"reverb":@0,@"follows":@YES,@"timestamp":@1}}
          forKey:SGKeySpeedPitchSongs];
    sg_songs = [[SGSpeedPitchSongs alloc] initWithDefaults:d];
    play(@"kept");
    HARNESS_CHECK(SGPlayerPitch() == 0);
    HARNESS_CHECK([[d dictionaryForKey:SGKeySpeedPitchBaseline][@"pitch"] isEqual:@4]);
    rejectCreate = YES;
    mixer(YES);
    HARNESS_CHECK([[d dictionaryForKey:SGKeySpeedPitchBaseline][@"pitch"] isEqual:@4]);
    rejectCreate = NO;
    mixer(YES);
    HARNESS_CHECK(SGPlayerPitch() == 4 && [d dictionaryForKey:SGKeySpeedPitchBaseline]);
    mixer(NO);
    play(@"ordinary");
    HARNESS_CHECK([[d dictionaryForKey:SGKeySpeedPitchBaseline][@"pitch"] isEqual:@4]);
    mixer(YES);
    HARNESS_CHECK(![d objectForKey:SGKeySpeedPitchBaseline]);
}

static dispatch_queue_t writerQueue(void) { return dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0); }
static void raceCases(void) {
    for (int pitchOnly=0; pitchOnly<2; ++pitchOnly) {
        for (int seekFirst=0; seekFirst<2; ++seekFirst) {
            HARNESS_CHECK(SGTrySetPlayerSpeed(1) && SGTrySetPlayerPitch(0));
            // Keep a different algorithm active so the seek also has a real AU to reset.
            HARNESS_CHECK(SGTrySetPlayerPitch(-3));
            dispatch_semaphore_t entered = dispatch_semaphore_create(0), release = dispatch_semaphore_create(0);
            dispatch_semaphore_t done = dispatch_semaphore_create(0);
            if (seekFirst) {
                resetting = ^{
                    dispatch_semaphore_signal(entered);
                    waitSignal(release);
                };
                dispatch_async(writerQueue(), ^{ handBack(); dispatch_semaphore_signal(done); });
                waitSignal(entered);
                beforeMainLock = ^{ dispatch_semaphore_signal(release); };
            } else {
                rateWritten = ^{
                    dispatch_async(writerQueue(), ^{
                        dispatch_semaphore_signal(entered);
                        handBack();
                        dispatch_semaphore_signal(done);
                    });
                    waitSignal(entered);
                };
            }
            HARNESS_CHECK(pitchOnly ? SGTrySetPlayerPitch(12) : SGTrySetPlayerSpeed(2));
            waitSignal(done);
            measure(pitchOnly ? 1 : 2, tone*2);
        }
    }
}

static void markSelector(AudioUnit output,uint64_t epoch,double frame,double rate,UInt32 frames,AudioBufferList *data) {
    float *lane = data->mBuffers[0].mData;
    for (UInt32 i=0; i<frames; ++i) lane[i] = .125f;
}
static bool heardGap;
static OSStatus markedStage(UInt32 frames, AudioBufferList *data, SGPlayerPull pull, void *context, bool gap) {
    heardGap = gap;
    OSStatus status = pull(context,frames,data,NULL);
    float *lane = data->mBuffers[0].mData;
    for (UInt32 i=0; i<frames; ++i) lane[i] *= 2;
    return status;
}
static void rollbackCases(NSUserDefaults *d) {
    // Identical buffer layout: only the settled generation distinguishes these pulls.
    Output *output = music();
    marker = .125f;
    float samples[1024];
    SGPlayerSetStage(markedStage);
    invalidateFormat(output, NULL, sampleRate);
    render(samples);
    HARNESS_CHECK(samples[0] == .125f);
    pthread_mutex_lock(&sg_outputsLock);
    AudioStreamBasicDescription client, hardware;
    HARNESS_CHECK(!settle(output, &client, &hardware, NULL, NULL));
    HARNESS_CHECK(verifiedFormat(output));
    render(samples);
    HARNESS_CHECK(samples[0] == .125f);
    reselect(YES, nil);
    pthread_mutex_unlock(&sg_outputsLock);
    render(samples);
    HARNESS_CHECK(samples[0] == .25f && heardGap);
    invalidateFormat(output, NULL, sampleRate);
    pthread_mutex_lock(&sg_outputsLock);
    HARNESS_CHECK(!settle(output, &client, &hardware, NULL, NULL));
    reselect(YES, nil);
    pthread_mutex_unlock(&sg_outputsLock);
    render(samples);
    HARNESS_CHECK(samples[0] == .25f && !heardGap);
    marker = 0;
    drainMain();
    HARNESS_CHECK(SGTrySetPlayerSpeed(2));
    SGPlayerSetSourceSelector(markSelector);
    rateWritten = ^{
        dispatch_semaphore_t finished = dispatch_semaphore_create(0);
        dispatch_async(writerQueue(), ^{
            float lane[1024];
            NSUInteger start = decoded;
            render(lane);
            HARNESS_CHECK(decoded-start == 1024 && lane[0] == .25f && lane[1023] == .25f);
            dispatch_semaphore_signal(finished);
        });
        waitSignal(finished);
    };
    rejectNextPitch = YES;
    SGPlayerEditSpeed(.75);
    HARNESS_CHECK(![d objectForKey:@"spotifyglass.speed.savedRate"] && SGPlayerPitch() == 0 && state.playbackSpeed == 2);
    SGPlayerSetSourceSelector(NULL);
    SGPlayerSetStage(NULL);
    measure(2,2*tone);
    rejectPitch = NO;
    // Fail a single Varispeed write; a full restoration may write the old rate.
    failVari = YES;
    SGPlayerEditSpeed(.75);
    HARNESS_CHECK(![d objectForKey:@"spotifyglass.speed.savedRate"] && state.playbackSpeed == 2);
    failVari = NO;
    measure(2,2*tone);
    failVari = failCompensation = YES;
    SGPlayerEditSpeed(.75);
    HARNESS_CHECK(state.playbackSpeed == 1 && SGPlayerSpeed() == 2);
    measure(1,tone);
    failVari = failCompensation = NO;
    mixer(YES);
    measure(2,2*tone);
    [d setObject:@{@"pitch":@7} forKey:SGKeySpeedPitchBaseline];
    sg_songs = [[SGSpeedPitchSongs alloc] initWithDefaults:d];
    rejectPitch = failRollbackPitch = YES;
    play(@"ordinary");
    HARNESS_CHECK([[d dictionaryForKey:SGKeySpeedPitchBaseline][@"pitch"] isEqual:@7] && state.playbackSpeed == 1);
    measure(1,tone);
    rejectPitch = failRollbackPitch = NO;
    mixer(YES);
    HARNESS_CHECK(![d objectForKey:SGKeySpeedPitchBaseline] && SGPlayerPitch() == 7 && state.playbackSpeed == 2);
}

static void fallback(void) {
    HARNESS_CHECK(!AudioUnitUninitialize(outputUnit));
    AURenderCallbackStruct cb = {samples,NULL};
    HARNESS_CHECK(!AudioUnitSetProperty(outputUnit,kAudioUnitProperty_SetRenderCallback,kAudioUnitScope_Input,0,&cb,sizeof cb));
    HARNESS_CHECK(!AudioUnitAddRenderNotify(outputUnit,rendered,&sg_outputs[0]));
    sg_outputs[0].notified = YES;
    atomic_store(&sg_outputs[0].taken,false);
    HARNESS_CHECK(!AudioUnitInitialize(outputUnit));
    mixer(YES);
}
static void seekCases(void) {
    HARNESS_CHECK(SGTrySetPlayerPitch(12));
    for (int i=0; i<3; ++i) {
        if (i==1) HARNESS_CHECK(SGTrySetPlayerSpeed(2));
        if (i==2) {
            HARNESS_CHECK(SGTrySetPlayerSpeed(1));
            fallback();
        }
        float lane[1024];
        marker = -.25;
        for (int j=0; j<16; ++j) render(lane);
        failedReset = i == 1 ? kAudioUnitSubType_Varispeed : kAudioUnitSubType_NewTimePitch;
        BOOL recover = handBack();
        mixer(YES); // A queued pre-seek ready event cannot rebuild inside the original seek.
        render(lane);
        for (int j=0; j<1024; ++j) HARNESS_CHECK(lane[j] == -.25f);
        HARNESS_CHECK(recover);
        marker = 0;
        double postTone = tone;
        tone = 0;
        seekReturned(recover);
        drainMain();
        for (int block=0; block<8; ++block) {
            render(lane);
            for (int j=0; j<1024; ++j) HARNESS_CHECK(lane[j] == 0);
        }
        tone = postTone;
        measure(i == 1 ? 2 : 1,2*tone);
    }
}

static void changeFormat(double hz) {
    HARNESS_CHECK(!AudioUnitUninitialize(outputUnit) && !AudioUnitUninitialize(sourceUnit));
    sampleRate = hz;
    AudioStreamBasicDescription f = {hz,kAudioFormatLinearPCM,kAudioFormatFlagsNativeFloatPacked|kAudioFormatFlagIsNonInterleaved,
                                     4,1,4,1,32,0};
    for (int i=0; i<2; ++i) {
        AudioUnit au = i ? outputUnit : sourceUnit;
        HARNESS_CHECK(!AudioUnitSetProperty(au,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Input,0,&f,sizeof f));
        HARNESS_CHECK(!AudioUnitSetProperty(au,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Output,0,&f,sizeof f));
        HARNESS_CHECK(!AudioUnitInitialize(au));
    }
    pthread_mutex_lock(&sg_outputsLock);
    AudioStreamBasicDescription client,hardware;
    HARNESS_CHECK(!settle(&sg_outputs[0], &client,&hardware, NULL, NULL));
    pthread_mutex_unlock(&sg_outputsLock);
}
static void neutralCases(void) {
    HARNESS_CHECK(SGTrySetPlayerSpeed(2));
    rejectNextPitch = YES;
    HARNESS_CHECK(SGTrySetPlayerSpeed(1) && state.playbackSpeed == 1);
    measure(1,tone);
    HARNESS_CHECK(SGTrySetPlayerSpeed(2));
    changeFormat(44100);
    rejectCreate = YES;
    creating = ^{ HARNESS_FAIL(@"neutral constructed an AU"); };
    HARNESS_CHECK(SGTrySetPlayerSpeed(1));
    measure(1,tone);
    changeFormat(48000);
    mixer(YES);
    measure(1,tone);
    creating = nil;
    rejectCreate = NO;
    HARNESS_CHECK(SGTrySetPlayerSpeed(2) && SGTrySetPlayerSpeed(1));
    dispatch_block_t oldDeadline = graceDeadline;
    HARNESS_CHECK(oldDeadline && SGTrySetPlayerSpeed(1.5));
    oldDeadline();
    measure(1.5,1.5*tone);
}

static double leadOf(SPTPlayerState *report) {
    if (readingLead) {
        dispatch_block_t action = readingLead;
        readingLead = nil;
        action();
    }
    return reportLead;
}
static double held(void) { return heldLead; }
static void anchorCases(void) {
    SGPlayerSetLeadReaders(held,leadOf);
    for (int i=0; i<4; ++i) {
        handBack();
        HARNESS_CHECK(SGTrySetPlayerSpeed(1));
        if (graceDeadline) graceDeadline();
        heldLead = reportLead = 0;
        trackStamp = NSDate.date;
        trackPosition = 12;
        if (i==1) { heldLead = 1; reportLead = .5; }
        if (i==3) readingLead = ^{ handBack(); trackPosition = 50; };
        NSUInteger start = decoded;
        creating = ^{
            float lane[1024];
            for (int j=0; j<6; ++j) render(lane);
            if (i==1) { heldLead = 1.25; reportLead = .625; }
        };
        rejectCreate = i==2;
        BOOL ok = SGTrySetPlayerSpeed(2);
        HARNESS_CHECK(ok != rejectCreate && decoded-start == 6*1024);
        if (i==2 || i==3) {
            HARNESS_CHECK(state.position == trackPosition);
        } else {
            double want = 12 + 6*1024/sampleRate - (i==1 ? .125 : 0);
            double actual = state.position;
            if (fabs(actual-want) >= .00001) HARNESS_FAIL(@"anchor case %d: got %.6f expected %.6f",i,actual,want);
        }
        rejectCreate = NO;
    }
}

static OSStatus deviceOK(AudioUnit unit) { return noErr; }

static void packedCase(NSUserDefaults *d, BOOL sing) {
    remoteComponent = AudioComponentInstanceGetComponent(outputUnit);
    sg_startOutput = sg_stopOutput = deviceOK;
    HARNESS_CHECK(!startOutput(outputUnit));
    drainMain();
    AudioStreamBasicDescription format;
    HARNESS_CHECK(SGPlayerStageFormat(&format) && format.mSampleRate == 48000 && format.mBytesPerFrame == 8);
    if (sing) installPackedSing();
    SGPlayerEditPitch(12);
    measure(1,750);
    [d setObject:@{@"spotify:track:kept":@{@"speed":@1,@"pitch":@(-12),@"reverb":@0,@"follows":@YES,@"timestamp":@1}}
          forKey:SGKeySpeedPitchSongs];
    sg_songs = [[SGSpeedPitchSongs alloc] initWithDefaults:d];
    play(@"kept");
    measure(1,187.5);
    if (sing) finishPackedSing();
}

static void continuityCases(void) {
    remoteComponent = AudioComponentInstanceGetComponent(outputUnit);
    sg_startOutput = sg_stopOutput = deviceOK;
    HARNESS_CHECK(!startOutput(outputUnit));
    drainMain();
    HARNESS_CHECK(SGTrySetPlayerSpeed(1.5));
    measure(1.5,1.5*tone);
    double audible = state.position;
    HARNESS_CHECK(audible > trackPosition + 1);
    rejectCreate = YES;
    resetting = ^{ HARNESS_FAIL(@"same route reset a healthy processor"); };
    HARNESS_CHECK(!stopOutput(outputUnit) && !startOutput(outputUnit));
    HARNESS_CHECK(state.playbackSpeed == 1.5 && fabs(state.position-audible) < .00001);
    drainMain();
    NSUInteger start = decoded;
    measure(1.5,1.5*tone);
    HARNESS_CHECK(fabs(state.position - audible - (decoded-start)/sampleRate) < .001);
    HARNESS_CHECK(SGTrySetPlayerSpeed(2));
    audible = state.position;
    UInt32 slice = 2048;
    HARNESS_CHECK(!setProperty(sourceUnit,kAudioUnitProperty_MaximumFramesPerSlice,kAudioUnitScope_Global,0,&slice,sizeof slice));
    dispatch_sync(sg_outputsQueue, ^{});
    drainMain();
    HARNESS_CHECK(state.playbackSpeed == 2 && fabs(state.position-audible) < .00001);
    AudioStreamBasicDescription f;
    UInt32 size = sizeof f;
    HARNESS_CHECK(!AudioUnitGetProperty(outputUnit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Input,0,&f,&size));
    HARNESS_CHECK(!setProperty(outputUnit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Input,0,&f,sizeof f));
    dispatch_sync(sg_outputsQueue, ^{});
    drainMain();
    HARNESS_CHECK(state.playbackSpeed == 2 && fabs(state.position-audible) < .00001);
    start = decoded;
    measure(2,2*tone);
    HARNESS_CHECK(fabs(state.position - audible - (decoded-start)/sampleRate) < .001);
    resetting = nil;
    rejectCreate = NO;
    audible = state.position;
    changeFormat(44100);
    dispatch_sync(sg_outputsQueue, ^{});
    drainMain();
    HARNESS_CHECK(fabs(state.position-audible) < .00001);
    start = decoded;
    measure(2,2*tone);
    HARNESS_CHECK(fabs(state.position - audible - (decoded-start)/sampleRate) < .001);
}

static void notifyNativeRate(double rate) {
    HARNESS_CHECK(!AudioUnitUninitialize(outputUnit));
    sampleRate = rate;
    AudioStreamBasicDescription input = {sampleRate,kAudioFormatLinearPCM,
        kAudioFormatFlagsNativeFloatPacked|kAudioFormatFlagIsNonInterleaved,4,1,4,1,32,0};
    HARNESS_CHECK(!AudioUnitSetProperty(outputUnit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Input,0,&input,sizeof input));
    AudioStreamBasicDescription integer = {sampleRate,kAudioFormatLinearPCM,
        kAudioFormatFlagIsSignedInteger|kAudioFormatFlagIsPacked|kAudioFormatFlagIsNonInterleaved,4,1,4,1,32,0};
    HARNESS_CHECK(!AudioUnitSetProperty(outputUnit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Output,0,&integer,sizeof integer));
    HARNESS_CHECK(!AudioUnitInitialize(outputUnit));
    formatChanged(&sg_outputs[0],outputUnit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Output,0);
}

static void notificationCase(void) {
    HARNESS_CHECK(SGTrySetPlayerSpeed(2) && SGTrySetPlayerPitch(12));
    measure(2,2*tone);
    atomic_store(&sg_outputs[0].source,NULL);
    fallback();
    atomic_store(&sg_outputs[0].running,true);
    measure(1,2*tone);
    double audible = state.position;
    HARNESS_CHECK(audible > trackPosition + 1);
    dispatch_suspend(sg_outputsQueue);
    notifyNativeRate(96000);
    marker = .25;
    int32_t lane[1024];
    renderFrames(lane,960);
    for (int j=0; j<960; ++j) HARNESS_CHECK(lane[j] == (1<<29));
    notifyNativeRate(48000);
    renderFrames(lane,480);
    HARNESS_CHECK(fabs(state.position - audible) < .00001);
    dispatch_resume(sg_outputsQueue);
    dispatch_sync(sg_outputsQueue, ^{});
    drainMain();
    HARNESS_CHECK(fabs(state.position - audible - .020) < .00001);
    audible = state.position;
    dispatch_suspend(sg_outputsQueue);
    unreadableHardware = outputUnit;
    notifyNativeRate(96000);
    renderFrames(lane,960);
    unreadableHardware = NULL;
    formatChanged(&sg_outputs[0],outputUnit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Input,0);
    dispatch_resume(sg_outputsQueue);
    dispatch_sync(sg_outputsQueue, ^{});
    drainMain();
    HARNESS_CHECK(fabs(state.position - audible - .010) < .00001);
    audible = state.position;
    dispatch_suspend(sg_outputsQueue);
    unreadableHardware = outputUnit;
    notifyNativeRate(96000);
    renderFrames(lane,960);
    dispatch_resume(sg_outputsQueue);
    dispatch_sync(sg_outputsQueue, ^{});
    drainMain();
    HARNESS_CHECK(fabs(state.position - audible) < .00001 && !SGSetPlayerPitchFollowsSpeed(NO));
    unreadableHardware = NULL;
    remoteComponent = AudioComponentInstanceGetComponent(outputUnit);
    sg_startOutput = deviceOK;
    HARNESS_CHECK(!startOutput(outputUnit));
    drainMain();
    HARNESS_CHECK(fabs(state.position - audible - .010) < .00001);
    marker = 0;
    for (int j=0; j<24; ++j) render(lane);
    int crossings = 0;
    int32_t prev = 0;
    for (int block=0; block<96; ++block) {
        render(lane);
        for (int j=0; j<1024; ++j) { if (prev<=0 && lane[j]>0) ++crossings; prev = lane[j]; }
    }
    HARNESS_CHECK(fabs(crossings*sampleRate/(96*1024) - 2*tone) < 2);
}

static void directContinuityCase(void) {
    remoteComponent = AudioComponentInstanceGetComponent(outputUnit);
    sg_startOutput = sg_stopOutput = deviceOK;
    sg_dispose = AudioComponentInstanceDispose;
    HARNESS_CHECK(SGTrySetPlayerSpeed(2) && SGTrySetPlayerPitch(12));
    measure(2,2*tone);
    double audible = state.position;
    HARNESS_CHECK(audible > trackPosition+1);
    atomic_store(&sg_outputs[0].source,NULL);
    fallback();
    HARNESS_CHECK(!startOutput(outputUnit));
    drainMain();
    HARNESS_CHECK(fabs(state.position-audible) < .00001);
    measure(1,2*tone);
    audible = state.position;
    rejectCreate = YES;
    resetting = ^{ HARNESS_FAIL(@"direct stop/start reset a healthy processor"); };
    HARNESS_CHECK(!stopOutput(outputUnit));
    drainMain();
    HARNESS_CHECK(!startOutput(outputUnit));
    drainMain();
    HARNESS_CHECK(fabs(state.position-audible) < .00001);
    measure(1,2*tone);
    resetting = nil;
    rejectCreate = NO;
    audible = state.position;
    AudioStreamBasicDescription format;
    UInt32 size = sizeof format;
    HARNESS_CHECK(!AudioUnitGetProperty(outputUnit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Input,0,&format,&size));
    HARNESS_CHECK(!disposeUnit(outputUnit));
    drainMain();
    HARNESS_CHECK(fabs(state.position-audible) < .00001);
    prepareOutput(remoteComponent,format);
    HARNESS_CHECK(!startOutput(outputUnit));
    drainMain();
    HARNESS_CHECK(fabs(state.position-audible) < .00001);
    NSUInteger start = decoded;
    measure(2,2*tone);
    HARNESS_CHECK(fabs(state.position-audible-(decoded-start)/sampleRate) < .001);
    audible = state.position;
    HARNESS_CHECK(!disposeUnit(outputUnit));
    outputUnit = NULL;
    drainMain();
    HARNESS_CHECK(fabs(state.position-audible) < .00001);
    remotePlayback = YES;
    [NSNotificationCenter.defaultCenter postNotificationName:SGPlayerPlaybackLocationDidChangeNotification object:nil];
    trackPosition += .25;
    HARNESS_CHECK(state.position == trackPosition);
    trackPosition += .5;
    HARNESS_CHECK(state.position == trackPosition);
}

static OSStatus rejectNativeConnection(AudioUnit unit, AudioUnitPropertyID property, AudioUnitScope scope,
                                       AudioUnitElement bus, const void *data, UInt32 size) {
    if (property == kAudioUnitProperty_MakeConnection) return kAudioUnitErr_FormatNotSupported;
    return AudioUnitSetProperty(unit,property,scope,bus,data,size);
}

static void reconnectCase(void) {
    HARNESS_CHECK(SGTrySetPlayerSpeed(2));
    remoteComponent = AudioComponentInstanceGetComponent(outputUnit);
    AudioStreamBasicDescription format;
    UInt32 size = sizeof format;
    HARNESS_CHECK(!AudioUnitGetProperty(sourceUnit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Output,0,&format,&size));
    HARNESS_CHECK(!AudioUnitUninitialize(sourceUnit));
    format.mSampleRate = 44100;
    HARNESS_CHECK(!AudioUnitSetProperty(sourceUnit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Output,0,&format,size));
    sg_setProperty = rejectNativeConnection;
    AudioUnitConnection connection = {sourceUnit,0,0};
    HARNESS_CHECK(setProperty(outputUnit,kAudioUnitProperty_MakeConnection,kAudioUnitScope_Input,0,&connection,sizeof connection)
                  == kAudioUnitErr_FormatNotSupported);
    mixer(YES);
    HARNESS_CHECK(state.playbackSpeed == 1 && !SGPlayerSpeedAllowed() && !SGTrySetPlayerSpeed(1.5) && SGPlayerSpeed() == 2);
    sg_setProperty = AudioUnitSetProperty;
    format.mSampleRate = sampleRate;
    HARNESS_CHECK(!setProperty(sourceUnit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Output,0,&format,size));
    HARNESS_CHECK(!AudioUnitInitialize(sourceUnit));
    drainMain();
    measure(2,2*tone);
}

static void commitGenerationCase(NSUserDefaults *d) {
    HARNESS_CHECK(SGTrySetPlayerSpeed(2));
    [d setObject:@{@"speed":@1.5} forKey:SGKeySpeedPitchBaseline];
    sg_songs = [[SGSpeedPitchSongs alloc] initWithDefaults:d];
    dispatch_suspend(sg_outputsQueue);
    rateWritten = ^{ formatChanged(&sg_outputs[0],outputUnit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Input,0); };
    play(@"ordinary");
    HARNESS_CHECK([[d dictionaryForKey:SGKeySpeedPitchBaseline][@"speed"] isEqual:@1.5]);
    HARNESS_CHECK(SGPlayerSpeed() == 2 && state.playbackSpeed == 1);
    measure(1,tone);
    dispatch_resume(sg_outputsQueue);
    dispatch_sync(sg_outputsQueue, ^{});
    drainMain();
    HARNESS_CHECK(![d objectForKey:SGKeySpeedPitchBaseline] && state.playbackSpeed == 1.5);
    measure(1.5,1.5*tone);
}

static void dormantCase(void) {
    HARNESS_CHECK(SGTrySetPlayerSpeed(2));
    measure(2,2*tone);
    HARNESS_CHECK(SGSetPlayerPitchFollowsSpeed(NO));
    failVari = YES;
    HARNESS_CHECK(SGTrySetPlayerSpeed(1.5));
    measure(1.5,tone);
    failVari = NO;
    failedCreate = kAudioUnitSubType_Varispeed;
    HARNESS_CHECK(!SGSetPlayerPitchFollowsSpeed(YES));
    failedCreate = 0;
    HARNESS_CHECK(SGSetPlayerPitchFollowsSpeed(YES) && SGSetPlayerPitchFollowsSpeed(NO));
    failedReset = kAudioUnitSubType_Varispeed;
    HARNESS_CHECK(!handBack());
    measure(1.5,tone);
    failedCreate = kAudioUnitSubType_Varispeed;
    HARNESS_CHECK(!SGSetPlayerPitchFollowsSpeed(YES));
}

static void followsCases(NSUserDefaults *d) {
    NSDictionary *baseline = @{@"speed":@2, @"pitch":@3, @"follows":@YES, @"reverb":@0};
    [d setObject:baseline forKey:SGKeySpeedPitchBaseline];
    [d setObject:@{@"spotify:track:kept":@{@"speed":@1.5,@"pitch":@(-2),@"follows":@NO,@"reverb":@0,@"timestamp":@1}}
          forKey:SGKeySpeedPitchSongs];
    sg_songs = [[SGSpeedPitchSongs alloc] initWithDefaults:d];
    failedCreate = kAudioUnitSubType_Varispeed;
    play(@"kept");
    measure(1.5,tone*pow(2,-2./12));
    play(@"ordinary");
    HARNESS_CHECK(([[d objectForKey:SGKeySpeedPitchBaseline] isEqual:@{@"follows":@YES}]));
    HARNESS_CHECK(!SGPlayerPitchFollowsSpeed() && SGPlayerSpeed() == 2 && SGPlayerPitch() == 3);
    measure(2,tone*pow(2,3./12));
    failedCreate = 0;
    mixer(YES);
    HARNESS_CHECK(SGPlayerPitchFollowsSpeed() && ![d objectForKey:SGKeySpeedPitchBaseline]);
    measure(2,2*tone);
    play(@"kept");
    rejectNextPitch = YES;
    play(@"ordinary");
    HARNESS_CHECK(([[d objectForKey:SGKeySpeedPitchBaseline] isEqual:@{@"follows":@YES}]));
    HARNESS_CHECK(SGSetPlayerPitchFollowsSpeed(NO));
    mixer(YES);
    HARNESS_CHECK(!SGPlayerPitchFollowsSpeed() && ![d objectForKey:SGKeySpeedPitchBaseline]);
}
@interface DJPCMFixture : NSObject
@end
@implementation DJPCMFixture
- (double)sampleRate { return 48000; }
- (uint64_t)frameCount { return 8; }
- (const float *)left { static const float lane[] = {1,2,3,4,5,6,7,8}; return lane; }
- (const float *)right { static const float lane[] = {8,7,6,5,4,3,2,1}; return lane; }
@end

static void djMuteCase(void) {
    Output *first = &sg_outputs[0], *next = &sg_outputs[1];
    atomic_store(&next->unit, (AudioUnit)next);
    SGPCMReplacementEnable();
    HARNESS_CHECK(SGPCMReplacementInstall((id)[DJPCMFixture new], (AudioUnit)next, SGPlayerSourceEpoch(), 0, 0));
    uint64_t old = SGPlayerArmDJMute(2);
    ++renderClockNS;
    uint64_t current = SGPlayerArmDJMute(1);
    SGPlayerEndDJMute(old);
    dispatch_group_t renders = dispatch_group_create();
    dispatch_group_async(renders, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0), ^{
        for (int step = 0; step < 5; ++step) {
            float l = 0.25, r = 0.25;
            struct { AudioBufferList list; AudioBuffer right; } data = {{2, {{1,4,&l}}}, {1,4,&r}};
            if (step == 2) atomic_store(&sg_music, next);
            Output *output = step == 0 || step == 3 ? first : next;
            AudioUnitRenderActionFlags pre = kAudioUnitRenderAction_PreRender;
            rendered(output,&pre,NULL,0,1,&data.list);
            if (step == 2 || step == 4) {
                SGPCMReplacementApply((AudioUnit)next, SGPlayerSourceEpoch(), step, 48000, 1, &data.list);
                HARNESS_CHECK(l == step+1 && r == 8-step);
            }
            if (step == 4) renderClockNS += NSEC_PER_SEC;
            if (step == 0) atomic_store(&sg_music, next);
            if (step == 1) atomic_store(&sg_music, next);
            AudioUnitRenderActionFlags flags = kAudioUnitRenderAction_PostRender;
            rendered(output,&flags,NULL,0,1,&data.list);
            if (step <= 2) HARNESS_CHECK(l == 0 && r == 0 && (flags & kAudioUnitRenderAction_OutputIsSilence));
            else if (step == 4) HARNESS_CHECK(l == 5 && r == 4);
            else HARNESS_CHECK(l == 0.25 && r == 0.25);
            if (step == 0) atomic_store(&sg_music, first);
        }
        uint64_t fillToken = SGPlayerArmDJMute(1);
        marker = .25f;
        for (NSUInteger cycle=0;cycle<2;cycle++) {
            float lane = .25f;
            AudioBufferList data = {1,{{1,sizeof(lane),&lane}}};
            AudioTimeStamp stamp = {.mFlags=kAudioTimeStampSampleTimeValid};
            AudioUnitRenderActionFlags flags = kAudioUnitRenderAction_PreRender;
            rendered(first,&flags,&stamp,0,1,&data);
            if (!cycle) {
                atomic_store(&sg_music,first);
                flags = 0; HARNESS_CHECK(!feed(first,&flags,&stamp,0,1,&data) && lane != 0);
                atomic_store(&sg_music,next);
            }
            flags = kAudioUnitRenderAction_PostRender;
            rendered(first,&flags,&stamp,0,1,&data);
            if (!cycle) HARNESS_CHECK(lane == 0 && (flags & kAudioUnitRenderAction_OutputIsSilence));
            else HARNESS_CHECK(lane == .25f && !(flags & kAudioUnitRenderAction_OutputIsSilence));
        }
        SGPlayerEndDJMute(fillToken);
    });
    HARNESS_CHECK(!dispatch_group_wait(renders,dispatch_time(DISPATCH_TIME_NOW,3*NSEC_PER_SEC)));
    SGPlayerEndDJMute(current);
    SGPCMReplacementCancel();
}

#import "SGMixerLimit.m"

static _Atomic int64_t mixerTime;
static int64_t interveningRead;
static BOOL interruptRebase;
static int64_t mixerClock(void) {
    int64_t sample = mixerTime;
    if (interruptRebase) {
        interruptRebase = NO;
        mixerTime += 100;
        interveningRead = warped(mixerClock);
    }
    return sample;
}

static dispatch_semaphore_t sampled, rebased;
static int64_t crossingClock(void) {
    int64_t sample = mixerTime;
    dispatch_semaphore_signal(sampled);
    HARNESS_CHECK(!dispatch_semaphore_wait(rebased, dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC)));
    return sample;
}

static void mixerClockCase(void) {
    sg_realNow = mixerClock;
    sg_timelines[0].rate = 1;
    mixerTime = 100;
    SGMixerLimitSetSpeed(2);
    mixerTime = 200;
    HARNESS_CHECK(warped(mixerClock) == 300);
    interruptRebase = YES;
    SGMixerLimitSetSpeed(1);
    HARNESS_CHECK(interveningRead == 500 && warped(mixerClock) == 500);
    mixerTime = 400;
    HARNESS_CHECK(warped(mixerClock) == 600);
    interruptRebase = YES;
    SGMixerLimitSetSpeed(2);
    HARNESS_CHECK(interveningRead == 700 && warped(mixerClock) == 700);
    mixerTime = 600;
    HARNESS_CHECK(warped(mixerClock) == 900);

    sampled = dispatch_semaphore_create(0);
    rebased = dispatch_semaphore_create(0);
    dispatch_group_t readers = dispatch_group_create();
    __block int64_t crossed;
    dispatch_group_async(readers, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        crossed = warped(crossingClock);
    });
    for (int i = 0; i < 2; i++) {
        HARNESS_CHECK(!dispatch_semaphore_wait(sampled, dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC)));
        mixerTime += 100;
        SGMixerLimitSetSpeed(i ? 2 : 1);
        dispatch_semaphore_signal(rebased);
    }
    HARNESS_CHECK(!dispatch_group_wait(readers, dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC)));
    HARNESS_CHECK(crossed >= 900 && crossed <= 1200 && warped(mixerClock) == 1200);

    for (int i = 0; i < 2; i++) {
        dispatch_group_async(readers, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            int64_t previous = 1200;
            for (int j = 0; j < 4096; j++) {
                int64_t next = warped(mixerClock);
                HARNESS_CHECK(next >= previous && next <= 10800);
                previous = next;
            }
        });
    }
    for (int i = 0; i < 64; i++) {
        mixerTime += 100;
        SGMixerLimitSetSpeed(i & 1 ? 2 : 1);
    }
    HARNESS_CHECK(!dispatch_group_wait(readers, dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC)));
    HARNESS_CHECK(warped(mixerClock) == 10800);
}

int main(int argc, char **argv) {
    @autoreleasepool {
        HARNESS_CHECK(argc == 3);
        NSString *suite = @(argv[1]);
        NSUserDefaults *d = [[NSUserDefaults alloc] initWithSuiteName:suite];
        [d removePersistentDomainForName:suite];
        NSString *scenario = @(argv[2]);
        packed = [scenario isEqual:@"packed"] || [scenario isEqual:@"packed-sing"];
        if ([scenario isEqual:@"mixer"]) mixerClockCase();
        if (![@[@"report",@"mixer"] containsObject:scenario]) {
            sg_songs = [[SGSpeedPitchSongs alloc] initWithDefaults:d];
            if ([scenario isEqual:@"manual"]) manualCases(d);
            else {
                play(@"ordinary");
                prepareSource();
                mixer(YES);
                if (packed) packedCase(d, [scenario isEqual:@"packed-sing"]);
                else if ([scenario isEqual:@"dj-mute"]) djMuteCase();
                else if ([scenario isEqual:@"race"]) raceCases();
                else if ([scenario isEqual:@"rollback"]) rollbackCases(d);
                else if ([scenario isEqual:@"seek"]) seekCases();
                else if ([scenario isEqual:@"neutral"]) neutralCases();
                else if ([scenario isEqual:@"anchor"]) anchorCases();
                else if ([scenario isEqual:@"continuity"]) continuityCases();
                else if ([scenario isEqual:@"notification"]) notificationCase();
                else if ([scenario isEqual:@"direct"]) directContinuityCase();
                else if ([scenario isEqual:@"reconnect"]) reconnectCase();
                else if ([scenario isEqual:@"commit-generation"]) commitGenerationCase(d);
                else if ([scenario isEqual:@"dormant"]) dormantCase();
                else if ([scenario isEqual:@"follows"]) followsCases(d);
                else HARNESS_FAIL(@"unknown scenario %@",scenario);
            }
            if (outputUnit) HARNESS_CHECK(!AudioComponentInstanceDispose(outputUnit));
            HARNESS_CHECK(!AudioComponentInstanceDispose(sourceUnit));
            [d removePersistentDomainForName:suite];
            printf("PASS %s transaction\n",argv[2]);
            return 0;
        }
        NSString *rate = @"spotifyglass.speed.savedRate", *pitch = @"spotifyglass.speed.savedPitch";
        NSUserDefaults *startup = NSUserDefaults.standardUserDefaults;
        [startup setObject:@{@"reverb":@90} forKey:SGKeySpeedPitchBaseline];
        [startup setObject:@1.75 forKey:rate];
        state = [SPTPlayerState new];
        SGPlayerRememberSpeedPitchChanged(NO);
        HARNESS_CHECK(reverb == 0 && [startup objectForKey:SGKeySpeedPitchBaseline] && ![startup objectForKey:rate]);
        [startup removeObjectForKey:SGKeySpeedPitchBaseline];
        state = nil;
        [d setObject:@1.75 forKey:rate];
        [d setObject:@3 forKey:pitch];
        [d setObject:@{@"speed":@0.75, @"pitch":@(-2), @"reverb":@25, @"follows":@YES} forKey:SGKeySpeedPitchBaseline];
        NSDictionary *record = @{@"speed":@1.5, @"pitch":@5, @"reverb":@60, @"follows":@NO, @"timestamp":@1};
        [d setObject:@{@"spotify:track:kept":record} forKey:SGKeySpeedPitchSongs];
        sg_songs = [[SGSpeedPitchSongs alloc] initWithDefaults:d];
        prepareSource();
        rejectCreate = YES;
        BOOL reportFirst = [@(argv[2]) isEqual:@"report"];
        if (reportFirst) {
            play(@"kept");
            expect(1, 0);
            mixer(YES);
        } else {
            mixer(YES);
            HARNESS_CHECK(SGPlayerSpeed() == 1 && SGPlayerPitch() == 0);
            play(@"kept");
        }
        HARNESS_CHECK(state.playbackSpeed == 1 && SGPlayerPitch() == 0);
        rejectCreate = NO;
        __block BOOL restored = NO;
        id listener = [NSNotificationCenter.defaultCenter addObserverForName:SGSpeedPitchDidRestore object:sg_songs queue:nil
            usingBlock:^(NSNotification *note) { restored = state.playbackSpeed == 1.5 && SGPlayerPitch() == 5; }];
        mixer(YES);
        expect(1.5, 5);
        HARNESS_CHECK(restored);
        [NSNotificationCenter.defaultCenter removeObserver:listener];
        double start = state.position;
        float lane[1024];
        AudioBufferList buffers = {1, {{1,sizeof lane,lane}}};
        BOOL audible = NO;
        for (int i = 0; i < 10; ++i) {
            AudioUnitRenderActionFlags flags = 0;
            AudioTimeStamp time = {.mSampleTime = i*1024, .mFlags = kAudioTimeStampSampleTimeValid};
            HARNESS_CHECK(!AudioUnitRender(outputUnit, &flags, &time, 0, 1024, &buffers));
            for (int j = 0; j < 1024; j++) audible |= fabsf(lane[j]) > .001f;
        }
        HARNESS_CHECK(audible && decoded > 10240 && fabs(state.position - start - decoded/sampleRate) < .001);
        rejectPitch = YES;
        HARNESS_CHECK(!SGTrySetPlayerPitch(7));
        rejectPitch = NO;
        expect(1.5, 5);
        HARNESS_CHECK([[d objectForKey:rate] isEqual:@1.75] && [[d objectForKey:pitch] isEqual:@3]);
        play(@"ordinary");
        expect(0.75, -2);
        HARNESS_CHECK(reverb == 25 && follows);
        sg_songs = [[SGSpeedPitchSongs alloc] initWithDefaults:d];
        play(@"ordinary");
        expect(1.75, 3);
        play(@"kept");
        mixer(NO);
        play(@"ordinary");
        SGPlayerEditSpeed(2); // not admitted
        HARNESS_CHECK([[d objectForKey:rate] isEqual:@1.75]);
        atomic_store(&sg_music, &sg_outputs[0]); // admitted before the main-queue format callback
        SGPlayerEditSpeed(1.25);
        mixer(YES);
        expect(1.25, 3);
        HARNESS_CHECK([[d objectForKey:rate] isEqual:@1.25]);
        SGSetPlayerSpeed(2);
        HARNESS_CHECK([[d objectForKey:rate] isEqual:@1.25]);
        SGSetPlayerSpeed(1.25);
        play(@"kept");
        NSDictionary *before = [d dictionaryForKey:SGKeySpeedPitchBaseline];
        remember(d, NO);
        remember(d, YES);
        expect(1.5, 5);
        HARNESS_CHECK(![d objectForKey:rate] && ![d objectForKey:pitch] && reverb == 60 && !follows);
        HARNESS_CHECK([[d dictionaryForKey:SGKeySpeedPitchBaseline] isEqual:before] &&
                      [[d dictionaryForKey:SGKeySpeedPitchSongs][@"spotify:track:kept"] isEqual:record]);
        play(@"ordinary");
        expect(1.25, 3);
        remember(d, NO);
        SGSetPlayerSpeed(2);
        remember(d, YES);
        HARNESS_CHECK(![d objectForKey:rate] && ![d objectForKey:pitch]);
        SGPlayerEditSpeed(1);
        SGPlayerEditPitch(0);
        HARNESS_CHECK([[d objectForKey:rate] isEqual:@1] && [[d objectForKey:pitch] isEqual:@0]);
        mixer(NO);
        [d setObject:@1.75 forKey:rate];
        [d setObject:@9 forKey:pitch];
        [d setObject:@{@"speed":@0.5} forKey:SGKeySpeedPitchBaseline];
        sg_songs = [[SGSpeedPitchSongs alloc] initWithDefaults:d];
        play(@"ordinary");
        remember(d, NO);
        remember(d, YES);
        mixer(YES);
        expect(0.5, 0);
        for (NSArray *pair in @[@[@(NAN), @13], @[@"2", @(NAN)], @[@3, @"-1"], @[@YES, @YES]]) {
            [d setObject:pair[0] forKey:rate];
            [d setObject:pair[1] forKey:pitch];
            sg_songs = [[SGSpeedPitchSongs alloc] initWithDefaults:d];
            play(@"ordinary");
            expect(0.5, 0);
        }
        SGPlayerEditSpeed(1.25);
        SGPlayerEditPitch(-1);
        HARNESS_CHECK(SGPlayerBeginSpeedHold(3));
        play(@"kept");
        expect(3, 5);
        HARNESS_CHECK([[d dictionaryForKey:SGKeySpeedPitchBaseline][@"speed"] isEqual:@1.25]);
        SGPlayerEndSpeedHold();
        expect(1.5, 5);
        SGPlayerEditSpeed(2);
        SGPlayerEditPitch(7);
        play(@"ordinary");
        expect(1.25, -1);
        HARNESS_CHECK([[d objectForKey:rate] isEqual:@1.25] && [[d objectForKey:pitch] isEqual:@(-1)]);
        [d setObject:@1.75 forKey:rate];
        sg_songs = [[SGSpeedPitchSongs alloc] initWithDefaults:d];
        HARNESS_CHECK(SGPlayerBeginSpeedHold(3));
        play(@"ordinary");
        expect(3, -1);
        SGPlayerEndSpeedHold();
        expect(1.75, -1);
        SGPlayerEditSpeed(1.25);
        SGPlayerEditPitch(4);
        SGPlayerSongSetKept(YES);
        play(@"next");
        expect(1.75, -1);
        HARNESS_CHECK([[d objectForKey:rate] isEqual:@1.75] && [[d objectForKey:pitch] isEqual:@(-1)]);
        play(@"ordinary");
        expect(1.25, 4);
        SGPlayerSongSetKept(NO);
        expect(1.75, -1);
        atomic_store(&sg_outputs[0].source, NULL);
        HARNESS_CHECK(!SGTrySetPlayerSpeed(1.25));
        HARNESS_CHECK(state.playbackSpeed == 1 && SGPlayerSpeed() == 1.75 && SGPlayerPitch() == -1);
        HARNESS_CHECK(!AudioComponentInstanceDispose(outputUnit));
        HARNESS_CHECK(!AudioComponentInstanceDispose(sourceUnit));
        [d removePersistentDomainForName:suite];
        printf("PASS %s-first competing restore, explicit intent, disable, validation, clock and pitch mirror\n", argv[2]);
    }
}
