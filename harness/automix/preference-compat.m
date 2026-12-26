// Real capture and quality guards. Register each Spotify-shaped owner before Logos runs.
#import "../harness-wait.h"
#import "Shared/AutoMix/AutoMix.h"
#import "Shared/Account/SGAccountScope.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/SpotifyPrefs/SpotifyPrefs.h"
#import "Shared/Lossless/LosslessQuality.h"
#import "Shared/VitrineDJ/VitrineDJ.h"
#import <objc/runtime.h>

static NSInteger cellular = 3, wifi = 4;
static BOOL mode(const char *name) { return !strcmp(getenv("PREFS_CASE"), name); }
BOOL SGHidden(NSString *key) { return [key isEqualToString:SGKeyVitrineDJ] && mode("supported"); }
NSNotificationName const SGAccountDidChange = @"fixture.account";
@implementation SGAccountScope
+ (instancetype)current {
    static SGAccountScope *account;
    if (!account) account = [SGAccountScope new];
    return account;
}
- (NSString *)key { return @"fixture"; }
@end
static SGTransitionSettings settings = {YES, NO, 5000};
static NSInteger style;
static BOOL enabled;
BOOL SGFlag(NSString *key, BOOL fallback) { return [key isEqual:SGKeyAutoMix] ? enabled : fallback; }
NSInteger SGInt(NSString *key, NSInteger fallback) { return [key isEqual:SGKeyAutoMixStyle] ? style : fallback; }
void SGSetInt(NSString *key, NSInteger value) { if ([key isEqual:SGKeyAutoMixStyle]) style = value; }
NSString *SGL(NSString *key, NSString *fallback) { return fallback; }
NSString *SGURIString(id uri) { return uri; }
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> value) {}
void SGAutoMixRefreshTransition(void) {}
void SGAutoMixStartTransitionObserver(void) {}
void SGAutoMixStartActivity(void) {}
void SGAutoMixStartDriver(void) {}
void SGRequireClasses(NSArray *names) {}

@interface FixtureInstaller : NSObject
@end
@implementation FixtureInstaller
+ (void)load {
    Class cls = objc_allocateClassPair(NSObject.class, "_TtC31Preferences_CorePreferencesImpl28SPTPreferencesImplementation", 0);
    class_addMethod(cls, @selector(initWithScheduler:), imp_implementationWithBlock(^id(id obj, id scheduler) { return obj; }), "@@:@");
    if (!mode("missing-speed"))
        class_addMethod(cls, @selector(playbackSpeed), imp_implementationWithBlock(^NSInteger(id obj) { return 100; }), "q@:");
    class_addMethod(cls, @selector(audioPlayBitrate), imp_implementationWithBlock(^NSInteger(id obj) { return cellular; }), "q@:");
    class_addMethod(cls, @selector(audioAutomix), imp_implementationWithBlock(^BOOL(id obj) { return settings.automix; }), "B@:");
    class_addMethod(cls, @selector(audioCrossfade), imp_implementationWithBlock(^BOOL(id obj) { return settings.crossfade; }), "B@:");
    class_addMethod(cls, @selector(audioCrossfadeTime), imp_implementationWithBlock(^NSInteger(id obj) { return settings.milliseconds; }), "q@:");
    class_addMethod(cls, @selector(setAudioAutomix:), imp_implementationWithBlock(^(id obj, BOOL on) { settings.automix = on; }), "v@:B");
    class_addMethod(cls, @selector(setAudioCrossfade:), imp_implementationWithBlock(^(id obj, BOOL on) { settings.crossfade = on; }), "v@:B");
    class_addMethod(cls, @selector(setAudioCrossfadeTime:), imp_implementationWithBlock(^(id obj, NSInteger ms) { settings.milliseconds = ms; }), "v@:q");
    class_addMethod(cls, @selector(audioPlayBitrateNonMetered), imp_implementationWithBlock(^NSInteger(id obj) { return wifi; }), "q@:");
    class_addMethod(cls, @selector(setAudioPlayBitrate:), imp_implementationWithBlock(^(id obj, NSInteger level) { cellular = level; }), "v@:q");
    if (mode("wrong-setter"))
        class_addMethod(cls, @selector(setAudioPlayBitrateNonMetered:), imp_implementationWithBlock(^(id obj, double level) { wifi = 0; }), "v@:d");
    else
        class_addMethod(cls, @selector(setAudioPlayBitrateNonMetered:), imp_implementationWithBlock(^(id obj, NSInteger level) { wifi = level; }), "v@:q");
    objc_registerClassPair(cls);
}
@end

@interface NSObject (Fixture)
- (instancetype)initWithScheduler:(id)scheduler;
@end

int main(void) {
    @autoreleasepool {
        id __attribute__((objc_precise_lifetime)) prefs =
            [[NSClassFromString(@"_TtC31Preferences_CorePreferencesImpl28SPTPreferencesImplementation") alloc] initWithScheduler:nil];
        HARNESS_CHECK(SGSpotifyPreferences() == (mode("missing-speed") ? nil : prefs));
        NSInteger a = -1, b = -1;
        BOOL ok = mode("supported");
        HARNESS_CHECK(SGStreamQuality(&a, &b) == ok);
        HARNESS_CHECK(a == (ok ? 3 : -1) && b == (ok ? 4 : -1));
        HARNESS_CHECK(SGSetStreamQuality(1, 2) == ok);
        HARNESS_CHECK(cellular == (ok ? 1 : 3) && wifi == (ok ? 2 : 4));
        if (ok) {
            // A later capture overrides only the second setter, with an incompatible ABI.
            Class later = objc_allocateClassPair(object_getClass(prefs), "LaterPreferences", 0);
            class_addMethod(later, @selector(setAudioPlayBitrateNonMetered:),
                            imp_implementationWithBlock(^(id obj, double level) { wifi = 0; }), "v@:d");
            objc_registerClassPair(later);
            id __attribute__((objc_precise_lifetime)) replacement = [[later alloc] initWithScheduler:nil];
            HARNESS_CHECK(SGSpotifyPreferences() == replacement);
            HARNESS_CHECK(!SGSetStreamQuality(7, 8) && cellular == 1 && wifi == 2);

            HARNESS_AWAIT(SGSpotifyKeptBlends().known);
            SGSpotifyBlends blends = SGSpotifyKeptBlends();
            HARNESS_CHECK(blends.automix && !blends.crossfade && blends.milliseconds == 5000);
            HARNESS_CHECK(SGTransitionSettingsWrite((SGTransitionSettings){NO, YES, 3000}));
            HARNESS_AWAIT(SGSpotifyKeptBlends().crossfade);
            blends = SGSpotifyKeptBlends();
            HARNESS_CHECK(blends.known && !blends.automix && blends.milliseconds == 3000);
            SGAutoMixSetStyle(SGAutoMixLocal);
            enabled = YES;
            SGAutoMixApply(YES);
            SGAutoMixSetSeconds(7);
            HARNESS_CHECK(!settings.automix && !settings.crossfade && settings.milliseconds == 7000);
            HARNESS_CHECK(SGAutoMixCurrentStyle() == SGAutoMixLocal);
            enabled = NO;
            SGAutoMixApply(NO);
            HARNESS_CHECK(!settings.automix && settings.crossfade && settings.milliseconds == 3000);
        }
        printf("[harness] PASS %s\n", getenv("PREFS_CASE"));
    }
    return 0;
}
