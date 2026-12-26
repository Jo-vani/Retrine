// AutoMix's side of Spotify: its settings, through the preferences object Shared/SpotifyPrefs captures, its product
// state, captured as Spotify makes it, and the probe.
#import "Core/SGCore.h"
#import "Shared/AdBlock/AdBlock.h"
#import "Shared/Account/SGAccountScope.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/SpotifyPrefs/SpotifyPrefs.h"
#import "Shared/WireGuard/SGWGABI.h"
#import "AutoMix.h"
#import "SGTransitionFactsInternal.h"
#import "SGTransitionActivity.h"

@interface SPTCoreProductState : NSObject
- (NSString *)stringForKey:(NSString *)key;
@end

static __weak SPTCoreProductState *sg_productState;
static BOOL sg_transitionAPI;

// Made once per session, as the account is known. Its argument is the core's C++ object, not an Objective-C one.
%hook SPTCoreProductState
- (id)initWithCoreProductState:(void *)state {
    id made = %orig;
    sg_productState = made;
    return made;
}
%end

static __weak SPTPreferences *sg_transitionPreferences;
static SGAccountScope *sg_transitionAccount;
static SGTransitionSettings sg_settings;
static BOOL sg_settingsKnown;
static NSUInteger sg_readRevision;

static BOOL currentSettings(void) {
    return sg_settingsKnown && sg_transitionAccount == SGAccountScope.current &&
        sg_transitionPreferences && sg_transitionPreferences == SGSpotifyPreferences();
}

BOOL SGTransitionSettingsRead(SGTransitionSettings *settings) {
    if (!currentSettings()) return NO;
    *settings = sg_settings;
    return YES;
}

BOOL SGTransitionSettingsWrite(SGTransitionSettings settings) {
    SPTPreferences *preferences = sg_transitionPreferences;
    if (!preferences || !currentSettings()) return NO;
    ++sg_readRevision;
    sg_settings = settings;
    // The time first: under Spoof Premium Crossfade.x turns crossfade on or off with it.
    preferences.audioCrossfadeTime = settings.milliseconds;
    preferences.audioCrossfade = settings.crossfade;
    preferences.audioAutomix = settings.automix;
    return YES;
}

static NSString *describe(SGTransitionSettings s) {
    return [NSString stringWithFormat:@"automix %d, crossfade %d, %ld ms", s.automix, s.crossfade, (long)s.milliseconds];
}

#pragma mark - the switch

// Spotify's own default. A stored time of 0 would blend nothing; Spotify's slider never stores one (at 0 it turns
// crossfade off and keeps the time), but another client or an older version might.
static const NSInteger kDefaultMilliseconds = 5000;

// A local blend must never hear a second fade from the decoder.
// Called only once the settings have been read, so the write cannot fail.
static void applyStyle(SGAutoMixStyle style, NSInteger milliseconds) {
    SGTransitionSettings s = {style == SGAutoMixBeatMatched, style != SGAutoMixLocal, milliseconds > 0 ? milliseconds : kDefaultMilliseconds};
    SGTransitionSettingsWrite(s);
    SGLog(@"automix: Spotify set to %@", describe(s));
}

static void startProbe(void);

static NSString *savedKey(void) {
    NSString *account = sg_transitionAccount.key;
    if (!account.length) return nil;
    NSString *key = [SGKeyAutoMixSaved stringByAppendingFormat:@".%@", account];
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSArray *legacy = [defaults arrayForKey:SGKeyAutoMixSaved];
    if (legacy) {
        if (![defaults objectForKey:key]) [defaults setObject:legacy forKey:key];
        [defaults removeObjectForKey:SGKeyAutoMixSaved];
    }
    return key;
}

static SGAutoMixStyle storedStyle(void) {
    NSInteger style = SGInt(SGKeyAutoMixStyle, SGAutoMixBeatMatched);
    return style == SGAutoMixLocal || style == SGAutoMixCrossfade ? style : SGAutoMixBeatMatched;
}

void SGAutoMixApply(BOOL on) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    SGTransitionSettings now;
    if (!SGTransitionSettingsRead(&now)) {
        SGLog(@"automix: Spotify's settings not read yet, applied once they are");
        return;
    }
    NSString *key = savedKey();
    NSArray<NSNumber *> *saved = [defaults arrayForKey:key];
    if (on) {
        if (saved.count != 3) {
            [defaults setObject:@[@(now.automix), @(now.crossfade), @(now.milliseconds)] forKey:key];
            SGLog(@"automix: on, Spotify was %@", describe(now));
        }
        applyStyle(storedStyle(), now.milliseconds);
        startProbe();
    } else if (saved.count == 3) {
        SGTransitionSettings before = {saved[0].boolValue, saved[1].boolValue, saved[2].integerValue};
        if (!SGTransitionSettingsWrite(before)) return;
        [defaults removeObjectForKey:key];
        SGLog(@"automix: off, Spotify back to %@", describe(before));
    }
    [defaults removeObjectForKey:SGKeyAutoMixImported];
}

static void publishSettings(void) {
    SGAutoMixRefreshTransition();
    [NSNotificationCenter.defaultCenter postNotificationName:SGTransitionSettingsDidChangeNotification object:nil];
}

// Transition facts are read on every player report. Never wait for three CoreThread getters there.
static void readSettings(void) {
    SPTPreferences *preferences = sg_transitionPreferences;
    SGAccountScope *account = sg_transitionAccount;
    if (!preferences || !account || account != SGAccountScope.current) return;
    NSUInteger revision = ++sg_readRevision;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        SGTransitionSettings now = {preferences.audioAutomix, preferences.audioCrossfade, preferences.audioCrossfadeTime};
        dispatch_async(dispatch_get_main_queue(), ^{
            if (revision != sg_readRevision || account != SGAccountScope.current || preferences != SGSpotifyPreferences()) return;
            BOOL initial = !sg_settingsKnown;
            sg_settingsKnown = YES;
            sg_settings = now;
            if (initial) {
                // Reapplying an applied switch would undo an edit in Spotify's Playback settings.
                NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
                BOOL on = SGFlag(SGKeyAutoMix, NO);
                if (on != ([defaults arrayForKey:savedKey()].count == 3) || [defaults boolForKey:SGKeyAutoMixImported])
                    SGAutoMixApply(on);
            }
            publishSettings();
        });
    });
}

void SGAutoMixReconcile(void) {
    if (!sg_transitionAPI) return;
    sg_transitionPreferences = SGSpotifyPreferences();
    sg_transitionAccount = SGAccountScope.current;
    sg_settingsKnown = NO;
    readSettings();
}

SGAutoMixStyle SGAutoMixCurrentStyle(void) {
    SGTransitionSettings s;
    if (SGFlag(SGKeyAutoMix, NO) && SGTransitionSettingsRead(&s)) {
        if (!s.automix && !s.crossfade && storedStyle() == SGAutoMixLocal) return SGAutoMixLocal;
        return s.automix ? SGAutoMixBeatMatched : SGAutoMixCrossfade;
    }
    return storedStyle();
}

void SGAutoMixSetStyle(SGAutoMixStyle style) {
    SGSetInt(SGKeyAutoMixStyle, style);
    SGTransitionSettings s;
    if (SGFlag(SGKeyAutoMix, NO) && SGTransitionSettingsRead(&s)) applyStyle(style, s.milliseconds);
}

void SGAutoMixSetSeconds(NSInteger seconds) {
    SGTransitionSettings s;
    if (!SGTransitionSettingsRead(&s)) {
        SGLog(@"automix: Spotify's settings not read yet, %ld s not written", (long)seconds);
        return;
    }
    s.milliseconds = seconds * 1000;
    if (SGFlag(SGKeyAutoMix, NO)) s.crossfade = SGAutoMixCurrentStyle() != SGAutoMixLocal;
    SGTransitionSettingsWrite(s);
}

static NSString *productString(NSString *key, BOOL *compatible) {
    SPTCoreProductState *state = sg_productState;
    // An absent state (not loaded yet) or an absent key was always allowed. A changed API is not.
    BOOL valid = !state || SGWGMethodMatches(class_getInstanceMethod(object_getClass(state), @selector(stringForKey:)), "@", @[@"@"]);
    id value = valid ? [state stringForKey:key] : nil;
    valid = valid && (!value || [value isKindOfClass:NSString.class]);
    if (compatible) *compatible = valid;
    if (!valid) {
        static dispatch_once_t once;
        dispatch_once(&once, ^{ SGLog(@"automix: product state string API unavailable"); });
    }
    return valid ? value : nil;
}

BOOL SGAutoMixAccountAllows(void) {
    if (SGHidden(SGKeyFakePremium)) return YES;
    BOOL compatible;
    NSString *type = productString(@"type", &compatible);
    return compatible && (!type || [type isEqualToString:@"premium"]);
}

NSString *SGAutoMixSummary(void) {
    return SGFlag(SGKeyAutoMix, NO) ? SGL(@"common.on", @"On") : SGL(@"common.off", @"Off");
}

#pragma mark - the probe

static NSString *automixKeys(id track) {
    if (![track isKindOfClass:NSClassFromString(@"SPTPlayerTrack")]) return @"no track";
    NSDictionary *metadata = ((SPTPlayerTrack *)track).metadata;
    if (![metadata isKindOfClass:NSDictionary.class]) return @"no metadata";
    NSMutableArray<NSString *> *found = [NSMutableArray array];
    for (NSString *key in [metadata.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
        if (![key isKindOfClass:NSString.class] || !([key hasPrefix:@"automix."] || [key hasPrefix:@"md_"])) continue;
        NSString *value = [metadata[key] description];
        if (value.length > 160) value = [[value substringToIndex:160] stringByAppendingString:@"…"];
        [found addObject:[NSString stringWithFormat:@"%@=%@", key, value]];
    }
    return [NSString stringWithFormat:@"%lu keys, {%@}", (unsigned long)metadata.count, [found componentsJoinedByString:@", "]];
}

static NSString *trackLine(id track) {
    if (![track isKindOfClass:NSClassFromString(@"SPTPlayerTrack")]) return @"none";
    SPTPlayerTrack *t = track;
    NSDictionary *metadata = t.metadata;
    NSString *uri = SGURIString(t.URI);
    return [NSString stringWithFormat:@"%@ \"%@\" album \"%@\" provider %@, %@", uri, SGLogName(uri, t.trackTitle ?: metadata[@"title"]),
            SGLogName(uri, metadata[@"album_title"]), t.provider, automixKeys(t)];
}

// The previous state, kept from every report so the line can say how much of the old track was left at the change:
// about the blend length when the core overlapped them, about 0 when it did not.
@interface SGAutoMixProbe : NSObject <SGPlayerStateObserver>
@end

@implementation SGAutoMixProbe {
    NSString *_uri;
    NSUInteger _metadataCount;
    SPTPlayerState *_last;
}

static NSUInteger metadataCount(id track) {
    if (![track isKindOfClass:NSClassFromString(@"SPTPlayerTrack")]) return 0;
    NSDictionary *metadata = ((SPTPlayerTrack *)track).metadata;
    return [metadata isKindOfClass:NSDictionary.class] ? metadata.count : 0;
}

- (void)playerStateDidReport:(SPTPlayerState *)state {
    if (!SGFlag(SGKeyAutoMix, NO)) return;
    NSString *uri = SGURIString(state.track.URI);
    id next = state.future.firstObject;
    // Counted rather than formatted, since this runs on every report; a new count is metadata that came after its track.
    NSUInteger count = metadataCount(state.track) + metadataCount(next);
    if (uri && ![uri isEqualToString:_uri]) {
        SGTransitionSettings s;
        NSString *settings = SGTransitionSettingsRead(&s) ? describe(s) : @"not read yet";
        double left = 0;
        if (_last) {
            // Where the old track stood at this report's time, not at now, which comes later.
            double elapsed = [state.timestamp timeIntervalSinceDate:_last.timestamp] * (_last.isPaused ? 0 : _last.playbackSpeed);
            left = MAX(0, _last.duration - (_last.positionAsOfTimestamp + elapsed));
        }
        SGLog(@"automix probe: change, %.2f s of the last track left; context %@; now %@; next %@; Spotify %@", left,
              SGURIString(state.contextURI), trackLine(state.track), trackLine(next), settings);
    } else if (uri && count != _metadataCount) {
        SGLog(@"automix probe: update; now %@; next %@", trackLine(state.track), trackLine(next));
    }
    _uri = uri;
    _metadataCount = count;
    _last = state;
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
}

@end

static void startProbe(void) {
    static SGAutoMixProbe *probe;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        probe = [SGAutoMixProbe new];
        SGAddPlayerStateObserver(probe);
    });
}

#pragma mark - driver

NSNotificationName const SGTransitionSettingsDidChangeNotification = @"SGTransitionSettingsDidChangeNotification";

// Read after the setter batch: the facts, then whoever shows the settings.
static void settingsChanged(void) {
    dispatch_async(dispatch_get_main_queue(), ^{ readSettings(); });
}

// Observe Spotify's own Playback page as well as the mod's writes. None of the facts machinery writes preferences,
// changes the queue, or drives playback.
%group SGTransitionPreferenceHooks
%hook _TtC31Preferences_CorePreferencesImpl28SPTPreferencesImplementation
- (void)setAudioAutomix:(BOOL)on {
    %orig;
    settingsChanged();
}
- (void)setAudioCrossfade:(BOOL)on {
    %orig;
    settingsChanged();
}
- (void)setAudioCrossfadeTime:(NSInteger)milliseconds {
    %orig;
    settingsChanged();
}
%end
%end

#if SG_DRIVER
#import "Diagnostics/Diagnostics.h"
// automix: Spotify's three settings and the product state; --automix, --crossfade and --ms write Spotify's.
NSDictionary *SGAutoMixProbeCommand(NSDictionary *p, NSString **error) {
    __block NSDictionary *result;
    dispatch_sync(dispatch_get_main_queue(), ^{
        SGTransitionSettings s;
        if (!SGTransitionSettingsRead(&s)) return;
        if (p[@"automix"]) s.automix = [p[@"automix"] boolValue];
        if (p[@"crossfade"]) s.crossfade = [p[@"crossfade"] boolValue];
        if (p[@"ms"]) s.milliseconds = [p[@"ms"] integerValue];
        if (p[@"automix"] || p[@"crossfade"] || p[@"ms"]) SGTransitionSettingsWrite(s);
        SGTransitionSettingsRead(&s);
        id next = SGPlayerState().future.firstObject;
        SGTransitionFacts *facts = SGAutoMixCurrentTransition();
        SGTransitionActivity *activity = SGAutoMixCurrentActivity();
        NSMutableDictionary *details = [@{
            @"phase": @[@"Idle", @"Crossfading", @"Mixing"][activity.phase],
            @"generation": @(activity.generation), @"hasProgress": @(activity.hasProgress),
            @"progress": activity.hasProgress ? @(activity.progress) : (id)NSNull.null,
            @"fromURI": activity.fromURI ?: NSNull.null, @"fromUID": activity.fromUID ?: NSNull.null,
            @"toURI": activity.toURI ?: NSNull.null, @"toUID": activity.toUID ?: NSNull.null,
        } mutableCopy];
        SGAutoMixAddActivityDiagnostics(details);
        result = @{
            @"localPlayback" : @(SGPlayerPlaybackIsLocal()),
            @"activity" : details,
            @"transition" : facts ? @{
                @"fromURI": facts.fromURI, @"fromUID": facts.fromUID ?: NSNull.null,
                @"toURI": facts.toURI, @"toUID": facts.toUID ?: NSNull.null,
                @"kind": @(facts.kind), @"timesKnown": @(facts.timesKnown),
                @"outStart": @(facts.outStart), @"outEnd": @(facts.outEnd),
                @"inStart": @(facts.inStart), @"inEnd": @(facts.inEnd),
            } : (id)NSNull.null,
            @"automix" : @(s.automix), @"crossfade" : @(s.crossfade), @"ms" : @(s.milliseconds),
            @"type" : productString(@"type", NULL) ?: @"unknown",
            @"catalogue" : productString(@"catalogue", NULL) ?: @"unknown",
            @"switch" : @(SGFlag(SGKeyAutoMix, NO)), @"style" : @(SGAutoMixCurrentStyle()),
            @"saved" : [NSUserDefaults.standardUserDefaults arrayForKey:savedKey()] ?: @[],
            @"allows" : @(SGAutoMixAccountAllows()),
            // Every metadata key of the playing track and the next, to look for what a transition carries.
            @"now" : SGPlayerState().track.metadata ?: @{},
            @"next" : ([next isKindOfClass:NSClassFromString(@"SPTPlayerTrack")] ? ((SPTPlayerTrack *)next).metadata : nil) ?: @{},
        };
    });
    if (!result) *error = @"Spotify's settings are not read yet";
    return result;
}
#endif

%ctor {
    %init;
    Class cls = NSClassFromString(@"_TtC31Preferences_CorePreferencesImpl28SPTPreferencesImplementation");
    sg_transitionAPI =
        SGWGMethodMatches(class_getInstanceMethod(cls, @selector(audioAutomix)), @encode(BOOL), @[]) &&
        SGWGMethodMatches(class_getInstanceMethod(cls, @selector(audioCrossfade)), @encode(BOOL), @[]) &&
        SGWGMethodMatches(class_getInstanceMethod(cls, @selector(audioCrossfadeTime)), @encode(NSInteger), @[]) &&
        SGWGMethodMatches(class_getInstanceMethod(cls, @selector(setAudioAutomix:)), "v", @[@(@encode(BOOL))]) &&
        SGWGMethodMatches(class_getInstanceMethod(cls, @selector(setAudioCrossfade:)), "v", @[@(@encode(BOOL))]) &&
        SGWGMethodMatches(class_getInstanceMethod(cls, @selector(setAudioCrossfadeTime:)), "v", @[@(@encode(NSInteger))]);
    if (sg_transitionAPI) {
        %init(SGTransitionPreferenceHooks);
    } else {
        SGLog(@"automix: transition preference API unavailable");
    }
    SGRequireClasses(@[@"SPTCoreProductState"]);
    if (SGFlag(SGKeyAutoMix, NO)) startProbe();
    [NSNotificationCenter.defaultCenter addObserverForName:SGAccountDidChange object:nil queue:nil usingBlock:^(NSNotification *note) {
        // A signed-out session's preferences must never be adopted by the next account.
        if (!sg_transitionAccount && sg_transitionPreferences && SGAccountScope.current) SGAutoMixReconcile();
        else if (sg_transitionAccount != SGAccountScope.current) {
            sg_settingsKnown = NO;
            publishSettings();
        }
    }];
    dispatch_async(dispatch_get_main_queue(), ^{
        SGAutoMixStartTransitionObserver();
        SGAutoMixStartActivity();
        SGAutoMixStartDriver();
    });
}
