#import <UIKit/UIKit.h>
#import <OSLog/OSLog.h>
#import <Security/Security.h>
#import <sys/stat.h>
#import "../harness-fail.h"
#import "Core/SGPrefs.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"

// Simulator log enumeration can outlast an export's deadline even for a short launch.
@interface BackupLogEntry : NSObject
@property NSString *composedMessage;
@end
@implementation BackupLogEntry
- (NSDate *)date { return [NSDate dateWithTimeIntervalSince1970:0]; }
@end

static NSString *passwordCanary;
@interface BackupLogStore : NSObject
@end
@implementation BackupLogStore
+ (instancetype)storeWithScope:(OSLogStoreScope)scope error:(NSError **)error {
    HARNESS_CHECK(!NSThread.isMainThread && scope == OSLogStoreCurrentProcessIdentifier);
    return [self new];
}
- (NSEnumerator *)entriesEnumeratorWithOptions:(OSLogEnumeratorOptions)options position:(OSLogPosition *)position
                                    predicate:(NSPredicate *)predicate error:(NSError **)error {
    NSMutableArray *entries = [NSMutableArray array];
    for (NSString *message in @[@"[spotifyglass]", @"[spotifyglass] settings opened",
                                @"[spotifyglass] driver: listening", @"[spotifyglass] spotify%3Alocalfileimage%3Aprivate.jpg",
                                @"[spotifyglass] navbar: open spotify:playlist:example?pt=TAB_QUERY_MARKER -> PlaylistHandler",
                                @"[spotifyglass] navbar: cannot open spotify:playlist:example?pt=TAB_QUERY_MARKER, dispatcher missing",
                                [@"[spotifyglass] screen dump 1/1\n" stringByAppendingString:passwordCanary]]) {
        BackupLogEntry *entry = [BackupLogEntry new];
        entry.composedMessage = message;
        [entries addObject:entry];
    }
    return [[entries filteredArrayUsingPredicate:predicate] objectEnumerator];
}
@end

static NSString *exportDirectory;
extern NSURL *layoutHome;
static NSUInteger restartCount;
static void recordRestart(void) {
    SGRestartPrepareExit();
    restartCount++;
}
static void recordRestartAfter(void (^last)(void)) {
    recordRestart();
    last();
}
#define NSTemporaryDirectory() exportDirectory
#define SGRestartSpotify recordRestart
#define SGRestartSpotifyAfter recordRestartAfter
#define OSLogStore BackupLogStore
#define SecItemCopyMatching(q, out) (exit(1), errSecInteractionNotAllowed)
#import "App/About/Backup.m"
#import "Shared/AudioEffects/AudioEffects.h"
#undef OSLogStore
#import "App/About/AboutSettings.m"
#undef SGRestartSpotifyAfter
#undef SGRestartSpotify
#undef NSTemporaryDirectory
#import "Redesigned/Navbar/Navbar.h"
#import "Shared/ShaderPort/SGShaderPort.h"
#import "flag-conversions.inc"
#import "mod-state.inc"
static id oldOverride;
void SGAutoMixApply(BOOL on) {}
void SGLosslessLowerQuality(BOOL lower) {}
id SGForcedFlagValue(NSString *key) { return oldOverride; }
SGFlagCatalog SGGetFlagCatalog(void) {
    static const SGFlagDef fixture[] = {{"bad", SGFlagBool, 0, 0, 1}};
    return (SGFlagCatalog){fixture, 1};
}

@interface ExportPresenter : UIViewController
@property UIViewController *last;
@end
@implementation ExportPresenter
- (UIViewController *)presentedViewController { return self.last; }
- (void)presentViewController:(UIViewController *)controller animated:(BOOL)animated completion:(void (^)(void))completion {
    self.last = controller;
}
@end
static ExportPresenter *owner;
UIViewController *SGTopController(void) { return owner; }
#import "capture-check.m"
#undef SecItemCopyMatching
#import "injection-stub.inc"
static uint64_t playerTimeNS;
#define clock_gettime_nsec_np(clock) playerTimeNS
#import "player-state.inc"
#undef clock_gettime_nsec_np

NSArray<NSString *> *SGAdBlockLabels(void) {
    HARNESS_CHECK(NSThread.isMainThread);
    return @[@"X-Phone-Token"];
}
NSUInteger SGAdBlockCount(NSString *label) { return 0; }
NSUInteger SGAdBlockChecked(NSString *label) { return NSNotFound; }

@interface DiagnosticState : NSObject
@property (nonatomic) id track;
@property (nonatomic) NSString *URI, *contextURI, *trackTitle, *artistName;
@property (nonatomic) NSDictionary *metadata;
@property (nonatomic) BOOL isPaused, isPlaying, isLoading;
@property (nonatomic) double playbackSpeed, position;
@end
@implementation DiagnosticState
@end

static void checkDiagnostics(NSString *expected) {
    for (int synchronous = 0; synchronous <= 1; synchronous++) {
        __block NSURL *result;
        if (synchronous) {
            dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
                NSURL *file = SGWriteDiagnosticsFile();
                HARNESS_CHECK(file);
                dispatch_async(dispatch_get_main_queue(), ^{ result = file; });
            });
        } else {
            NSURL *file = [NSURL fileURLWithPath:[exportDirectory stringByAppendingPathComponent:@"async.txt"]];
            SGExportDiagnosticsToURL(file, ^(NSError *error) {
                HARNESS_CHECK(NSThread.isMainThread && !error);
                result = file;
            });
            HARNESS_CHECK(!result);
        }
        NSTimeInterval deadline = NSProcessInfo.processInfo.systemUptime + 10;
        while (!result && NSProcessInfo.processInfo.systemUptime < deadline)
            CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.01, false);
        if (!result) HARNESS_FAIL(@"timed out waiting for %@ diagnostics", synchronous ? @"synchronous" : @"async");
        NSString *text = [NSString stringWithContentsOfURL:result encoding:NSUTF8StringEncoding error:nil];
        HARNESS_CHECK(![text containsString:@"X-Phone-Token"] && ![text containsString:passwordCanary]);
        NSString *section = [@"\n[redacted]\n\n== playback transitions\n" stringByAppendingString:expected];
        HARNESS_CHECK([text containsString:[section stringByAppendingString:@"\n== player layout, this launch\n#34 ns=0 playerLayout"]]);
        HARNESS_CHECK([text containsString:@"\n== player layout, latest churn\n#33 ns=0 playerLayout"]);
        HARNESS_CHECK([text containsString:
            @"\n== log, this launch\n1970-01-01 00:00:00 +0000 settings opened\n1970-01-01 00:00:00 +0000 spotify:local:(file)"
            @"\n1970-01-01 00:00:00 +0000 navbar: open (link) -> PlaylistHandler"
            @"\n1970-01-01 00:00:00 +0000 navbar: cannot open (link), dispatcher missing\n\n== config Spotify's server last sent\n"]);
    }
}

static void checkPlaybackExports(void) {
    layoutHome = [NSURL fileURLWithPath:exportDirectory isDirectory:YES];
    for (int i = 0; i < 129; ++i) SGLayoutRecord(SGLayoutPlayer, (SGLayoutDetail){0});
    DiagnosticState *sample = [DiagnosticState new], *track = [DiagnosticState new];
    sample.track = track;
    track.URI = @"spotify:track:private";
    track.artistName = @"Private artist";
    track.trackTitle = @"Private title";
    track.metadata = @{@"hash": @"deadbeef"};
    sample.position = 12345;
    sample.contextURI = @"spotify:album:private";
    sample.playbackSpeed = 1;
    publish((id)sample);
    checkDiagnostics(@"(none)\n");
    sample.isPlaying = YES;
    playerTimeNS = 700 * NSEC_PER_MSEC;
    publish((id)sample);
    sample.isLoading = YES;
    playerTimeNS += 37 * NSEC_PER_MSEC;
    publish((id)sample);
    checkDiagnostics(@"+0ms paused=0 playing=1 loading=0 shuffling=0 speed=1\n"
                      "+37ms paused=0 playing=1 loading=1 shuffling=0 speed=1\n");
    for (int rate = 2; rate <= 66; rate++) {
        playerTimeNS += 2 * NSEC_PER_MSEC;
        sample.playbackSpeed = rate;
        publish((id)sample);
    }
    NSMutableString *wrapped = [NSMutableString string];
    for (int i = 0; i < 64; i++)
        [wrapped appendFormat:@"+%dms paused=0 playing=1 loading=1 shuffling=0 speed=%d\n", i * 2, i + 3];
    checkDiagnostics(wrapped);
}

// Model UIKit forwarding presentation from a pushed page to its navigation controller.
@interface ImportNavigation : UINavigationController
@property (nonatomic, strong) UIViewController *modal;
@end
@implementation ImportNavigation
- (UIViewController *)presentedViewController { return self.modal; }
@end

@interface ImportPresenter : UIViewController <UIAdaptivePresentationControllerDelegate>
@property (nonatomic) BOOL suppliesPresentationDelegate;
@property (nonatomic) NSUInteger alertPresentations;
@property (nonatomic, copy) void (^attach)(void);
@end
@implementation ImportPresenter
- (UIViewController *)presentedViewController { return nil; }
- (void)presentViewController:(UIViewController *)controller animated:(BOOL)animated completion:(void (^)(void))completion {
    if (self.suppliesPresentationDelegate && [controller isKindOfClass:UIDocumentPickerViewController.class]) {
        controller.presentationController.delegate = self;
    }
    if ([controller isKindOfClass:UIAlertController.class]) self.alertPresentations++;
    HARNESS_CHECK(!self.attach);
    ImportNavigation *nav = (ImportNavigation *)self.navigationController;
    self.attach = ^{
        nav.modal = controller;
        if (completion) completion();
    };
}
- (void)attachModal {
    HARNESS_CHECK(self.attach != nil);
    self.attach();
    self.attach = nil;
}
@end

@interface AbandoningPresenter : ImportPresenter
@property (nonatomic, weak) UIView *settingsView;
@end
@implementation AbandoningPresenter
- (UIView *)viewIfLoaded { return self.settingsView; }
@end

@interface DismissingPicker : UIDocumentPickerViewController
@property (nonatomic) BOOL remotelyDismissing;
@property (nonatomic) NSUInteger dismissalCalls;
@property (nonatomic) NSUInteger statusReads;
@end
@implementation DismissingPicker
- (BOOL)isBeingDismissed {
    self.statusReads++;
    return self.remotelyDismissing;
}
- (id<UIViewControllerTransitionCoordinator>)transitionCoordinator { return nil; }
- (void)dismissViewControllerAnimated:(BOOL)animated completion:(void (^)(void))completion {
    self.dismissalCalls++;
}
@end

static void waitForPickerStatusRead(DismissingPicker *picker) {
    NSUInteger reads = picker.statusReads;
    NSTimeInterval deadline = NSProcessInfo.processInfo.systemUptime + 2;
    while (picker.statusReads == reads && NSProcessInfo.processInfo.systemUptime < deadline) {
        CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.01, false);
    }
    HARNESS_CHECK(picker.statusReads > reads);
}

static UIDocumentPickerViewController *startImport(ImportPresenter *presenter, ImportNavigation *nav) {
    SGImportSettings(presenter);
    [presenter attachModal];
    HARNESS_CHECK([nav.modal isKindOfClass:UIDocumentPickerViewController.class]);
    UIDocumentPickerViewController *picker = (UIDocumentPickerViewController *)nav.modal;
    HARNESS_CHECK(picker.overrideUserInterfaceStyle == UIUserInterfaceStyleDark);
    HARNESS_CHECK(((SGSettingsPicker *)picker.delegate).pending);
    return picker;
}

static void waitForAlertRequest(ImportPresenter *presenter) {
    NSTimeInterval deadline = NSProcessInfo.processInfo.systemUptime + 4;
    while (!presenter.attach && NSProcessInfo.processInfo.systemUptime < deadline) {
        CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.01, false);
    }
    HARNESS_CHECK(presenter.attach != nil);
}

static UIAlertController *waitForImportAlert(ImportNavigation *nav, NSString *title) {
    ImportPresenter *presenter = (ImportPresenter *)nav.topViewController;
    waitForAlertRequest(presenter);
    SGImportSettings(presenter);
    [presenter attachModal];
    HARNESS_CHECK([nav.modal isKindOfClass:UIAlertController.class]);
    UIAlertController *alert = (UIAlertController *)nav.modal;
    HARNESS_CHECK(alert.overrideUserInterfaceStyle == UIUserInterfaceStyleDark);
    HARNESS_CHECK([alert.title isEqualToString:title]);
    return alert;
}

static void chooseAlertAction(UIAlertAction *action) {
    HARNESS_CHECK(action != nil);
    void (^handler)(UIAlertAction *) = [action valueForKey:@"handler"];
    HARNESS_CHECK(handler != nil);
    handler(action);
}

static void checkImport(UIWindowScene *scene) {
    ImportPresenter *presenter = [ImportPresenter new];
    ImportNavigation *nav = [[ImportNavigation alloc] initWithRootViewController:presenter];
    __attribute__((objc_precise_lifetime)) UIWindow *window = [[UIWindow alloc] initWithWindowScene:scene];
    [window addSubview:nav.view];
    [nav.view addSubview:presenter.view];
    HARNESS_CHECK(presenter.view.window == window && presenter.parentViewController == nav);

    NSString *directory = exportDirectory;
    NSURL *valid = [NSURL fileURLWithPath:[directory stringByAppendingPathComponent:@"import.json"]];
    NSURL *invalid = [NSURL fileURLWithPath:[directory stringByAppendingPathComponent:@"invalid.json"]];
    HARNESS_CHECK([@"{\"settings\":{\"spotifyglass.sponsorblock.enabled\":true}}" writeToURL:valid
        atomically:YES encoding:NSUTF8StringEncoding error:nil]);
    HARNESS_CHECK([@"{invalid" writeToURL:invalid atomically:YES encoding:NSUTF8StringEncoding error:nil]);
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSString *domain = NSBundle.mainBundle.bundleIdentifier;
    NSDictionary *saved = [defaults persistentDomainForName:domain];
    [defaults setPersistentDomain:@{SGKeySponsorBlock: @NO} forName:domain];

    presenter.suppliesPresentationDelegate = YES;
    SGImportSettings(presenter);
    UIDocumentPickerViewController *picker = startImport(presenter, nav);
    HARNESS_CHECK(picker.presentationController.delegate == presenter);
    presenter.suppliesPresentationDelegate = NO;
    SGSettingsPicker *delegate = (SGSettingsPicker *)picker.delegate;
    HARNESS_CHECK(!presenter.presentedViewController && nav.presentedViewController == picker);
    [delegate documentPicker:picker didPickDocumentsAtURLs:@[valid]];
    nav.modal = nil;
    UIAlertController *alert = waitForImportAlert(nav, SGL(@"settings.mod.backup.import_confirm.alert.title", @"Import settings?"));
    HARNESS_CHECK(![defaults boolForKey:SGKeySponsorBlock] && restartCount == 0 && presenter.alertPresentations == 1);
    chooseAlertAction(alert.actions.firstObject);
    HARNESS_CHECK([defaults boolForKey:SGKeySponsorBlock] && restartCount == 1 && !delegate.pending);
    nav.modal = nil;
    NSDictionary *beforeCancel = @{SGKeySponsorBlock: @NO};
    [defaults setPersistentDomain:beforeCancel forName:domain];

    SGImportSettings(presenter);
    picker = startImport(presenter, nav);
    DismissingPicker *dismissing = [[DismissingPicker alloc] initForOpeningContentTypes:@[UTTypeJSON] asCopy:YES];
    dismissing.remotelyDismissing = YES;
    nav.modal = dismissing;
    delegate.picker = dismissing;
    NSUInteger previousAlerts = presenter.alertPresentations;
    [presenter.view removeFromSuperview];
    HARNESS_CHECK(!presenter.view.window);
    [delegate documentPicker:dismissing didPickDocumentsAtURLs:@[valid]];
    SGImportSettings(presenter);
    waitForPickerStatusRead(dismissing);
    HARNESS_CHECK(delegate.reading && nav.modal == dismissing && dismissing.dismissalCalls == 0);
    dismissing.remotelyDismissing = NO;
    waitForPickerStatusRead(dismissing);
    HARNESS_CHECK(nav.modal == dismissing && dismissing.dismissalCalls == 0);
    nav.modal = nil;
    waitForPickerStatusRead(dismissing);
    HARNESS_CHECK(delegate.reading && !nav.modal && !presenter.view.window &&
                  presenter.alertPresentations == previousAlerts);
    [nav.view addSubview:presenter.view];
    alert = waitForImportAlert(nav, SGL(@"settings.mod.backup.import_confirm.alert.title", @"Import settings?"));
    HARNESS_CHECK(presenter.alertPresentations == previousAlerts + 1 && dismissing.dismissalCalls == 0);
    chooseAlertAction(alert.actions.lastObject);
    HARNESS_CHECK(!delegate.pending);
    HARNESS_CHECK([[defaults persistentDomainForName:domain] isEqual:beforeCancel] && restartCount == 1);
    if (saved) [defaults setPersistentDomain:saved forName:domain];
    else [defaults removePersistentDomainForName:domain];
    nav.modal = nil;

    picker = startImport(presenter, nav);
    [delegate documentPicker:picker didPickDocumentsAtURLs:@[invalid]];
    nav.modal = nil;
    alert = waitForImportAlert(nav, SGL(@"settings.mod.backup.invalid_file.alert.title", @"Not a settings file"));
    chooseAlertAction(alert.actions.lastObject);
    HARNESS_CHECK(!delegate.pending && restartCount == 1);
    nav.modal = nil;

    @autoreleasepool {
        startImport(presenter, nav);
        nav.modal = nil;
    }
    HARNESS_CHECK(!delegate.picker && delegate.pending);
    picker = startImport(presenter, nav);
    UIDocumentPickerViewController *detachedPicker = picker;
    nav.modal = nil;
    HARNESS_CHECK(delegate.picker == detachedPicker && delegate.pending);
    picker = startImport(presenter, nav);
    previousAlerts = presenter.alertPresentations;
    [delegate documentPicker:detachedPicker didPickDocumentsAtURLs:@[invalid]];
    [delegate documentPickerWasCancelled:detachedPicker];
    [delegate presentationControllerDidDismiss:detachedPicker.presentationController];
    [delegate documentPicker:picker didPickDocumentsAtURLs:@[valid]];
    nav.modal = nil;
    alert = waitForImportAlert(nav, SGL(@"settings.mod.backup.import_confirm.alert.title", @"Import settings?"));
    HARNESS_CHECK(presenter.alertPresentations == previousAlerts + 1);
    nav.modal = nil;
    @autoreleasepool {
        picker = startImport(presenter, nav);
        [delegate documentPicker:picker didPickDocumentsAtURLs:@[valid]];
        nav.modal = nil;
        waitForAlertRequest(presenter);
        presenter.attach = nil;
    }
    picker = startImport(presenter, nav);
    [delegate documentPickerWasCancelled:picker];
    HARNESS_CHECK(!delegate.pending);
    nav.modal = nil;
    __attribute__((objc_precise_lifetime)) void (^abandonedPresentation)(void);
    @autoreleasepool {
        AbandoningPresenter *original = [AbandoningPresenter new];
        original.settingsView = presenter.view;
        SGImportSettings(original);
        abandonedPresentation = original.attach;
        HARNESS_CHECK(abandonedPresentation != nil);
    }
    picker = startImport(presenter, nav);
    [delegate presentationControllerDidDismiss:picker.presentationController];
    HARNESS_CHECK(!delegate.pending);
    puts("backup import: ok");
}

static void checkPresetBackups(NSUserDefaults *store, NSString *suite) {
    NSString *key = @"spotifyglass.audioPresets", *gain = @"spotifyglass.dsp.bass.gain";
    NSString *file = @"spotifyglass.dsp.convolver.file";
    NSDictionary *old = @{@"Car": @{gain: @3}, @"Night": @{gain: @4}};
    NSDictionary *local = @{key: old, SGKeySponsorBlock: @YES};
    [store setPersistentDomain:local forName:suite];
    NSString *longName = [@"" stringByPaddingToLength:512 withString:@"é" startingAtIndex:0];
    NSString *oversized = [longName stringByAppendingString:@"2"];
    NSDictionary *input = @{@"Car": @{file: @"Hall.wav", gain: @"loud", @"spotifyglass.dsp": @YES},
                            @" Desk ": @{gain: @8, file: @"../outside.wav", @"spotifyglass.unknown": @2},
                            @"Desk": @{gain: @7}, @"Empty": @{}, @"Night": NSNull.null, longName: @{gain: @1},
                            oversized: @{gain: @2}, @"": @{gain: @1}, @" ": @{gain: @6}};
    NSDictionary *clean = @{@"Car": @{file: @"Hall.wav"}, @" Desk ": @{gain: @8}, @"Desk": @{gain: @7},
                            longName: @{gain: @1}, @" ": @{gain: @6}};
    HARNESS_CHECK([exportSettings(@{key: input})[key] isEqual:clean]);
    importSettings(@{key: input}, store, local);
    NSMutableDictionary *expected = [clean mutableCopy];
    expected[@"Night"] = @{gain: @4};
    NSDictionary *merged = @{key: expected};
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:merged]);
    NSMutableDictionary *tooMany = [NSMutableDictionary dictionary];
    for (NSUInteger i = 0; i < 1025; i++) tooMany[@(i).stringValue] = @{gain: @5};
    HARNESS_CHECK([exportSettings(@{key: tooMany})[key] isEqual:tooMany]);
    for (NSDictionary *invalid in @[@{}, @{key: @[]}, @{key: tooMany}]) {
        importSettings(invalid, store, merged);
        HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:merged]);
    }
    NSDictionary *foreign = @{@"foreign": @{@"preset": @"Bass boost", @"path": @"foreign/hp", @"nodes": @"GraphicEQ: 100 -3"}};
    NSDictionary *catalog = @{@"Bass boost": @{gain: @4}};
    NSDictionary *audio = @{SGKeyTrimSilence: @YES, SGKeyDSPAmbient: @YES, SGKeyDSPAmbientSound: @3, SGKeyDSPAmbientLevel: @39};
    NSMutableDictionary *localAudio = [audio mutableCopy];
    localAudio[SGKeyTrimSilenceSaved] = @45;
    HARNESS_CHECK([exportSettings(localAudio) isEqual:audio]);
    NSDictionary *counter = @{SGKeyTrimSilenceSaved: @45};
    [store setPersistentDomain:counter forName:suite];
    importSettings(audio, store, counter);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:localAudio]);
    NSDictionary *mix = @{@"spotifyglass.sing.model": @3, @"spotifyglass.sing.part": @2,
                          @"spotifyglass.sing.drums": @0.25, @"spotifyglass.sing.stage.venue": @0,
                          @"spotifyglass.sing.stage.head": @NO, @"spotifyglass.sing.stage.bass.angle": @42};
    [store removePersistentDomainForName:suite];
    importSettings(exportSettings(mix), store, @{});
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:mix]);
    NSDictionary *spatial = @{@"spotifyglass.sing": @YES, @"spotifyglass.sing.spatial": @YES,
                              @"spotifyglass.sing.spatial.distance": @3.5, @"spotifyglass.sing.spatial.room": @20};
    importSettings(spatial, store, mix);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:spatial]);
    NSDictionary *exported = exportSettings(@{key: catalog, SGKeyDSPOutputs: foreign});
    HARNESS_CHECK(([exported isEqual:@{key: catalog}]));
    NSDictionary *bindings = @{@"local1": @{@"preset": @{@"factory": @"bass_boost"}, @"path": @"local/hp", @"nodes": @"GraphicEQ: 70 4"},
                               @"local2": @{@"preset": @"Bass boost", @"path": @"", @"nodes": @""}};
    NSDictionary *destination = @{SGKeyDSPOutputs: bindings, key: @{@"Bass boost": @{gain: @1}, @"Other": @{gain: @3}}};
    for (NSDictionary *backup in @[exported, @{key: catalog, SGKeyDSPOutputs: foreign}]) {
        [store setPersistentDomain:destination forName:suite];
        importSettings(backup, store, destination);
        HARNESS_CHECK(([[store persistentDomainForName:suite] isEqual:
                        @{SGKeyDSPOutputs: bindings, key: @{@"Bass boost": @{gain: @4}, @"Other": @{gain: @3}}}]));
    }
    puts("G4: replacement import merges colliding user name and preserves only device-local routes");
    [store removePersistentDomainForName:suite];
}

// Releases hidden from an artist's page travel with the settings as they are; a file with any other shape for them
// leaves the install's list alone while the rest of the file is still applied, and a file without them shows them all.
static void checkHiddenReleaseBackups(NSUserDefaults *store, NSString *suite) {
    NSString *key = @"spotifyglass.redesign.artist.hiddenReleases";
    NSString *artist = @"spotify:artist:1dfeR4HaWDbWqFHLkxsg1d", *album = @"spotify:album:6i6folBtxKV28WX3msQ4FE";
    NSDictionary *hidden = @{artist: @{album: @[@"Live Killers", @"Queen"]}};
    NSDictionary *local = @{key: hidden, SGKeySponsorBlock: @YES};
    NSDictionary *exported = exportSettings(local);
    HARNESS_CHECK([exported isEqual:local]);
    NSData *document = [NSJSONSerialization dataWithJSONObject:@{@"settings": exported} options:0 error:nil];
    [store removePersistentDomainForName:suite];
    importSettings([NSJSONSerialization JSONObjectWithData:document options:0 error:nil][@"settings"], store, @{});
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:local]);
    NSArray *invalid = @[@[], @{@"spotify:artist:short": @{album: @[@"Live Killers", @"Queen"]}}, @{artist: @{}},
                         @{artist: @{album: @[@"Live Killers"]}}, @{artist: @{@"spotify:track:6i6folBtxKV28WX3msQ4FE": @[@"Live Killers", @"Queen"]}},
                         @{artist: @{album: @[@1, @"Queen"]}}, @{artist: @[album]}];
    for (id value in invalid) {
        [store setPersistentDomain:local forName:suite];
        importSettings(@{key: value, SGKeySponsorBlock: @NO}, store, local);
        HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:(@{key: hidden, SGKeySponsorBlock: @NO})]);
        HARNESS_CHECK(!exportSettings(@{key: value})[key]);
    }
    [store setPersistentDomain:local forName:suite];
    importSettings(@{SGKeySponsorBlock: @YES}, store, local);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:@{SGKeySponsorBlock: @YES}]);
    [store removePersistentDomainForName:suite];
    puts("backup: hidden releases round-trip; a malformed list is skipped alone");
}

static void checkDJBackups(NSUserDefaults *store, NSString *suite) {
    NSString *cloud = SGKeyVitrineDJElevenVoice, *phone = SGKeyVitrineDJPhoneVoice;
    NSString *limit = SGKeyVitrineDJDailyLimit, *suggest = SGKeyVitrineDJSuggestions;
    NSDictionary *remote = @{cloud:@"foreignVoice"};
    [store removePersistentDomainForName:suite];
    importSettings(remote, store, @{});
    HARNESS_CHECK(![store objectForKey:cloud]);
    NSDictionary *local = @{cloud:@"localVoice"};
    [store setPersistentDomain:local forName:suite];
    HARNESS_CHECK(!exportSettings(local)[cloud]);
    importSettings(remote, store, local);
    HARNESS_CHECK([[store objectForKey:cloud] isEqual:@"localVoice"]);

    for (NSDictionary *choices in @[@{limit:@0, suggest:@0}, @{limit:@250, suggest:@YES, phone:@"com.apple.voice.compact.en-US.Samantha"}]) {
        NSData *data = [NSJSONSerialization dataWithJSONObject:exportSettings(choices) options:0 error:nil];
        importSettings([NSJSONSerialization JSONObjectWithData:data options:0 error:nil], store, [store persistentDomainForName:suite]);
        NSMutableDictionary *expected = [choices mutableCopy];
        expected[cloud] = @"localVoice";
        HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:expected]);
    }

    NSDictionary *invalid = @{limit:@[@(-1), @1.5, @YES, @NO, @(NAN), @(INFINITY)],
                              suggest:@[@2, @"1"], phone:@[@"", @"   ", @"voice\nid"]};
    NSDictionary *saved = [store persistentDomainForName:suite];
    for (NSString *key in invalid) for (id bad in invalid[key]) {
        NSMutableDictionary *incoming = [saved mutableCopy];
        incoming[key] = bad;
        importSettings(incoming, store, saved);
        HARNESS_CHECK([[store objectForKey:key] isEqual:saved[key]]);
    }
    [store removePersistentDomainForName:suite];
    puts("backup: paid DJ voice stays local, valid DJ settings round-trip and malformed values are skipped");
}

static void checkReleaseOverrides(NSUserDefaults *store, NSString *suite) {
    NSDictionary *featured = @{@"spotifyglass.redesign.artist.featuredReleases":@YES};
    importSettings(exportSettings(featured), store, @{});
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:featured]);
    [store removePersistentDomainForName:suite];
    NSString *key = @"spotifyglass.redesign.artist.releaseOverrides";
    NSString *artist = @"spotify:artist:1dfeR4HaWDbWqFHLkxsg1d", *album = @"spotify:album:6i6folBtxKV28WX3msQ4FE";
    NSDictionary *edit = @{@"date":@"2000-02-29", @"type":@"mixtape"};
    NSDictionary *page = @{@"releases":@{album:edit}, @"order":@[album]};
    NSDictionary *snapshot = @{key:@{artist:page}};
    NSData *data = [NSJSONSerialization dataWithJSONObject:exportSettings(snapshot) options:0 error:nil];
    importSettings([NSJSONSerialization JSONObjectWithData:data options:0 error:nil], store, @{});
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:snapshot]);
    NSString *local = @"local:archives\nsolo";
    NSDictionary *mixed = @{@"local":@[local], @"order":@[local, album],
                            @"releases":@{album:edit, local:@{@"date":@"1999", @"type":@"ep"}}};
    snapshot = @{key:@{artist:mixed}};
    data = [NSJSONSerialization dataWithJSONObject:exportSettings(snapshot) options:0 error:nil];
    importSettings([NSJSONSerialization JSONObjectWithData:data options:0 error:nil], store, [store persistentDomainForName:suite]);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:snapshot]);
    importSettings(@{}, store, snapshot);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:snapshot]);
    NSMutableArray *bad = [@[@[], @{}, @{album:page}, @{artist:@{}}, @{artist:@{@"order":@[album, album]}},
        @{artist:@{@"order":@[artist]}}, @{artist:@{@"order":@[]}}, @{artist:@{@"order":@YES}},
        @{artist:@{@"releases":@{artist:edit}}}, @{artist:@{@"releases":@{}}}] mutableCopy];
    for (id invalid in @[@[], @YES, @[local, local], @[album], @[@1], @[@"local:a"], @[@"local:a\nb\nc"],
                         @[@"local:Title\nartist"], @[[@"local:" stringByAppendingFormat:@"%@\nb",
                           [@"" stringByPaddingToLength:513 withString:@"a" startingAtIndex:0]]]])
        [bad addObject:@{artist:@{@"local":invalid}}];
    [bad addObject:@{artist:@{@"order":@[local]}}];
    [bad addObject:@{artist:@{@"local":@[local], @"releases":@{@"local:other\nsolo":edit}}}];
    for (id invalid in @[@{}, @YES, @{@"type":@"EP"}, @{@"type":@YES}, @{@"date":@2024},
                          @{@"date":@"0000"}, @{@"date":@"1900-02-29"}, @{@"date":@"2024-04-31"},
                          @{@"date":@"2024-13-01"}, @{@"date":@"2024-1-01"}, @{@"type":@"album", @"extra":@1}])
        [bad addObject:@{artist:@{@"releases":@{album:invalid}}}];
    for (id invalid in bad) {
        importSettings(@{key:invalid}, store, snapshot);
        HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:snapshot] && !exportSettings(@{key:invalid}).count);
    }
    [store removePersistentDomainForName:suite];
    puts("backup: release overrides round-trip, older backups and malformed input");
}

void SGRRefreshTabBar(void) {}

static void checkStockLanguages(NSUserDefaults *store, NSString *suite, NSString *main, NSString *apart, NSString *legacy) {
    NSData *(^snapshot)(void) = ^{
        return [NSPropertyListSerialization dataWithPropertyList:[store persistentDomainForName:suite]
                                                          format:NSPropertyListXMLFormat_v1_0 options:0 error:NULL];
    };
    NSDictionary *custom = @{@"id":@"Buscar", @"uri":@"spotify:find", @"title":@"Search"};
    NSDictionary *hidden = @{@"id":@"Home", @"hidden":@YES};
    NSDictionary *library = @{@"id":@"Your Library", @"title":@"Books", @"icon":@"star", @"iconSet":@"symbols", @"extra":@1};
    NSDictionary *search = @{@"id":@"Search", @"title":@"Search"};
    NSArray *en = @[@[library, custom, hidden], @[search]];
    [store setPersistentDomain:@{main:[en[0] arrayByAddingObject:@{@"id":@"Search", @"hidden":@YES}], apart:en[1]} forName:suite];
    NSData *before = snapshot();
    NSArray *ko = SGRReadNavbarGroups(store, @[@"홈", @"검색하기", @"내 라이브러리"]);
    HARNESS_CHECK(([ko isEqual:@[@[@{@"id":@"내 라이브러리", @"title":@"Books", @"icon":@"star", @"iconSet":@"symbols", @"extra":@1},
                                  custom, @{@"id":@"홈", @"hidden":@YES}], @[@{@"id":@"검색하기", @"title":@"검색하기"}]]]));
    HARNESS_CHECK([SGRNavbarEntryTitle(ko[1][0]) isEqual:@"검색"] && [before isEqual:snapshot()]);
    [store setPersistentDomain:@{main:ko[0], apart:ko[1]} forName:suite];
    HARNESS_CHECK([SGRReadNavbarGroups(store, (@[@"Home", @"Search", @"Your Library"])) isEqual:en]);

    NSDictionary *exact = @{@"id":@"검색하기", @"title":@"Lookup"};
    NSDictionary *unknown = @{@"id":@"Missing", @"title":@"Home"};
    [store setPersistentDomain:@{main:@[search, unknown], apart:@[exact]} forName:suite];
    HARNESS_CHECK(([SGRReadNavbarGroups(store, @[@"검색하기", @0, @"홈"]) isEqual:
                    @[@[search, unknown, @{@"id":@0}, @{@"id":@"홈", @"title":@"홈"}], @[exact]]]));
    [store setPersistentDomain:@{main:@[search], apart:@[exact]} forName:suite];
    HARNESS_CHECK(([SGRReadNavbarGroups(store, @[@"Buscar"]) isEqual:
                    @[@[search, @{@"id":@"Buscar", @"title":@"Buscar"}], @[exact]]]));
    [store setPersistentDomain:@{main:@[search]} forName:suite];
    HARNESS_CHECK(([[SGRReadNavbarGroups(store, @[@"Buscar", @"검색하기"])[0] valueForKey:@"id"]
                    isEqual:@[@"Search", @"Buscar", @"검색하기"]]));

    [store setPersistentDomain:@{main:@[hidden], legacy:@[@"Home", @"Search"]} forName:suite];
    before = snapshot();
    HARNESS_CHECK(([SGRReadNavbarGroups(store, @[@"홈", @"검색하기"]) isEqual:
                    @[@[@{@"id":@"홈", @"hidden":@YES}], @[@{@"id":@"검색하기", @"title":@"검색하기"}]]]));
    HARNESS_CHECK([before isEqual:snapshot()]);
    [store setObject:@[] forKey:apart];
    HARNESS_CHECK(([SGRReadNavbarGroups(store, @[@"홈", @"검색하기"]) isEqual:
                    @[@[@{@"id":@"홈", @"hidden":@YES}, @{@"id":@"검색하기", @"title":@"검색하기"}], @[]]]));
    puts("backup: localized stock tabs and legacy splits");
}

static void checkMovingCustomTab(NSDictionary *entry, NSString *main, NSString *apart, NSString *legacy) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSString *domain = NSBundle.mainBundle.bundleIdentifier;
    NSDictionary *saved = [defaults persistentDomainForName:domain];
    [defaults setObject:@[entry] forKey:main];
    [defaults removeObjectForKey:apart];
    [defaults setObject:@[] forKey:legacy];
    __block BOOL lostEntry = NO;
    BOOL savedBothMoves = YES;
    id observer = [NSNotificationCenter.defaultCenter addObserverForName:NSUserDefaultsDidChangeNotification
        object:defaults queue:nil usingBlock:^(NSNotification *note) {
            NSDictionary *state = [defaults persistentDomainForName:domain];
            if (![state[main] containsObject:entry] && ![state[apart] containsObject:entry]) lostEntry = YES;
        }];
    for (NSNumber *place in @[@1, @0]) {
        SGRNavbarGroups *groups = @[[NSMutableArray array], [NSMutableArray array]];
        [groups[place.unsignedIntegerValue] addObject:entry];
        SGRSaveNavbarGroups(groups);
        NSDictionary *state = [defaults persistentDomainForName:domain];
        savedBothMoves &= [state[main] isEqual:groups[0]] && [state[apart] isEqual:groups[1]] && !state[legacy];
    }
    [NSNotificationCenter.defaultCenter removeObserver:observer];
    if (saved) [defaults setPersistentDomain:saved forName:domain];
    else [defaults removePersistentDomainForName:domain];
    HARNESS_CHECK(!lostEntry && savedBothMoves);
}

static void checkSourceBackups(NSUserDefaults *store, NSString *suite) {
    NSString *album = @"spotifyglass.motion.sources", *artist = @"spotifyglass.motion.artistSources";
    NSDictionary *choices = @{album:@[@"canvas"], artist:@[@"applemusic", @"spotify"]};
    NSData *json = [NSJSONSerialization dataWithJSONObject:exportSettings(choices) options:0 error:nil];
    importSettings([NSJSONSerialization JSONObjectWithData:json options:0 error:nil], store, @{});
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:choices]);
    for (id bad in @[@[@"canvas"], @[@"spotify", @"spotify"], @[@1], @"applemusic"]) {
        importSettings(@{artist:bad}, store, [store persistentDomainForName:suite]);
        HARNESS_CHECK([[store objectForKey:artist] isEqual:choices[artist]] && !exportSettings(@{artist:bad})[artist]);
    }
    NSDictionary *old = @{album:@[], @"spotifyglass.redesign.artist.applePhoto":@YES};
    importSettings(old, store, [store persistentDomainForName:suite]);
    HARNESS_CHECK([[store objectForKey:artist] isEqual:choices[artist]] &&
                  [[store objectForKey:@"spotifyglass.redesign.artist.motion"] isEqual:@NO]);
    HARNESS_CHECK([exportSettings(old) isEqual:[store persistentDomainForName:suite]]);
    NSDictionary *optOut = @{album:@[@"applemusic"], SGRKeyArtistApplePhoto:@NO, SGRKeyArtistMotion:@NO};
    importSettings(optOut, store, [store persistentDomainForName:suite]);
    HARNESS_CHECK([[store arrayForKey:artist] isEqual:@[@"spotify"]] && ![store boolForKey:SGRKeyArtistMotion]);
    NSDictionary *motionOnly = exportSettings(@{album:@[@"applemusic"], SGRKeyArtistMotion:@YES});
    importSettings(motionOnly, store, [store persistentDomainForName:suite]);
    HARNESS_CHECK([[store arrayForKey:artist] isEqual:@[@"spotify"]] && [store boolForKey:SGRKeyArtistMotion]);
    importSettings(@{album:@[@"canvas"], SGRKeyArtistMotion:@YES}, store, [store persistentDomainForName:suite]);
    HARNESS_CHECK([[store arrayForKey:artist] isEqual:@[@"spotify"]] && [[store objectForKey:SGRKeyArtistMotion] isEqual:@NO]);
    NSDictionary *secondary = @{artist:@[@"spotify", @"applemusic"], album:@[], SGRKeyArtistMotion:@YES};
    importSettings(exportSettings(secondary), store, [store persistentDomainForName:suite]);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:secondary]);
    importSettings(@{artist:@[], album:@[@"applemusic"]}, store, [store persistentDomainForName:suite]);
    HARNESS_CHECK([[store objectForKey:artist] isEqual:@[]]);
    [store removePersistentDomainForName:suite];
    puts("backup: independent photo priorities and motion round-trip, malformed orders rejected, legacy opt-outs preserved");
}

static void checkCoverBackups(NSUserDefaults *store, NSString *suite) {
    NSDictionary *migrated = @{SGRKeyFullBleedCovers:@YES, SGRKeyFullCoverMigrated:@YES, SGRKeyPlaylistFullCover:@NO};
    [store removePersistentDomainForName:suite];
    importSettings(exportSettings(migrated), store, @{});
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:@{SGRKeyPlaylistFullCover:@NO}]);

    NSDictionary *legacy = @{SGRKeyFullBleedCovers:@YES};
    [store setPersistentDomain:migrated forName:suite];
    importSettings(legacy, store, migrated);
    HARNESS_CHECK([store boolForKey:SGRKeyAlbumFullCover] && [store boolForKey:SGRKeyPlaylistFullCover]);

    [store setPersistentDomain:legacy forName:suite];
    importSettings(@{SGRKeyAlbumFullCover:@"invalid"}, store, legacy);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:legacy]);
    importSettings(exportSettings(migrated), store, legacy);
    HARNESS_CHECK([store boolForKey:SGRKeyFullCoverMigrated] && ![store boolForKey:SGRKeyAlbumFullCover] &&
                  [[store objectForKey:SGRKeyPlaylistFullCover] isEqual:@NO]);
    NSDictionary *mixed = @{SGRKeyFullBleedCovers:@NO, SGRKeyAlbumFullCover:@YES};
    HARNESS_CHECK(([exportSettings(mixed) isEqual:@{SGRKeyAlbumFullCover:@YES, SGRKeyPlaylistFullCover:@NO}]));
    [store removePersistentDomainForName:suite];
}

static void checkTrackColors(void) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    NSString *key = @"spotifyglass.trackColors";
    id previous = [store objectForKey:key];
    NSString *track = @"spotify:track:0123456789012345678901", *album = @"spotify:album:0123456789012345678901";
    NSString *local = @"spotify:local:A#B:Record:Song?:300";
    NSDictionary *choices = @{@"global":@{@"title":@0x102030, @"artist":@0xFFFFFF}, album:@{@"artist":@0},
                              track:@{@"title":@0x445566}, local:@{@"artist":@0xABCDEF}};
    NSDictionary *saved = @{key:choices};
    NSData *json = [NSJSONSerialization dataWithJSONObject:exportSettings(saved) options:0 error:nil];
    importSettings([NSJSONSerialization JSONObjectWithData:json options:0 error:nil], store, @{});
    HARNESS_CHECK([[store objectForKey:key] isEqual:choices]);
    HARNESS_CHECK([SGTrackColorRGB(@"title", track, album) isEqual:@0x445566] && [SGTrackColorRGB(@"artist", track, album) isEqual:@0]);
    HARNESS_CHECK([SGTrackColorRGB(@"artist", track, nil) isEqual:@0xFFFFFF]);
    HARNESS_CHECK([SGTrackColorRGB(@"title", @"spotify:track:0123456789012345678902", album) isEqual:@0x102030]);
    HARNESS_CHECK([SGTrackColorRGB(@"artist", SGTrackColorSubject(@"spotify:local:A#B:Record:Song?:300?ctx"), nil) isEqual:@0xABCDEF]);
    for (id invalid in @[@[], @{}, @{@"global":@{}}, @{@"global":@{@"title":@YES}}, @{album:@{@"artist":@1.5}},
                         @{track:@{@"title":@(-1)}}, @{track:@{@"title":@0x1000000}}, @{track:@{@"title":@"123"}},
                         @{track:@{@"title":@1, @"unknown":@42}}, @{@"spotify:local:a:b:c:no":@{@"title":@1}},
                         @{@"spotify:show:0123456789012345678901":@{@"title":@1}},
                         @{[track stringByAppendingString:@"?ctx"]:@{@"artist":@1}}]) {
        importSettings(@{key:invalid}, store, saved);
        HARNESS_CHECK([[store objectForKey:key] isEqual:choices] && !exportSettings(@{key:invalid})[key]);
    }
    NSMutableDictionary *full = [@{@"global":@{@"title":@0}} mutableCopy];
    for (int i = 0; i < 500; i++) full[[NSString stringWithFormat:@"spotify:track:%022d", i]] = @{@"artist":@7};
    importSettings(@{key:full}, store, saved);
    HARNESS_CHECK(SGTrackColorsFullFor(album) && !SGSetTrackColor(album, @"title", @9));
    HARNESS_CHECK([[store objectForKey:key] isEqual:full]);
    NSDictionary *atLimit = @{key:[full copy]};
    full[album] = @{@"artist":@2};
    importSettings(@{key:full}, store, atLimit);
    HARNESS_CHECK([[store objectForKey:key] isEqual:atLimit[key]] && !exportSettings(@{key:full})[key]);
    HARNESS_CHECK(SGSetTrackColor(@"spotify:track:0000000000000000000001", @"title", @3));
    HARNESS_CHECK(SGSetTrackColor(@"spotify:track:0000000000000000000001", nil, nil) && SGSetTrackColor(album, @"title", @9));
    importSettings(@{}, store, @{key:[store objectForKey:key]});
    HARNESS_CHECK(![store objectForKey:key] && !SGTrackColorRGB(@"title", track, album));
    HARNESS_CHECK(SGSetTrackColor(track, @"title", @0) && SGSetTrackColor(track, @"title", nil) && ![store objectForKey:key]);
    if (previous) [store setObject:previous forKey:key];
    SGReloadTrackColors();
}

static void checkSongBackups(NSUserDefaults *store, NSString *suite) {
    NSMutableDictionary *songs = [NSMutableDictionary dictionary];
    NSDictionary *record = @{@"speed":@1.25, @"pitch":@-2, @"follows":@YES, @"reverb":@10, @"timestamp":@100};
    for (NSUInteger i = 0; i < 200; i++) songs[[NSString stringWithFormat:@"spotify:track:%lu", (unsigned long)i]] = record;
    songs[@"spotify:track:0"] = @{@"speed":@0.5, @"pitch":@-12, @"follows":@0, @"reverb":@0, @"timestamp":@1};
    songs[@"spotify:track:1"] = @{@"speed":@2, @"pitch":@12, @"follows":@1, @"reverb":@100, @"timestamp":@2};
    NSDictionary *saved = @{SGKeySpeedPitchSongs:[songs copy], SGKeyLyricsPins:@{@"first":@42}, SGKeyLyricsAlsongPins:@{@"second":@12}};
    importSettings(exportSettings(saved), store, @{});
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:saved]);
    songs[@"extra"] = record;
    importSettings(@{SGKeySpeedPitchSongs:songs, SGKeyLyricsAlsongPins:@[]}, store, saved);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:saved]);
    NSMutableDictionary *invalid = [record mutableCopy];
    invalid[@"speed"] = @"fast";
    importSettings(@{SGKeySpeedPitchSongs:@{@"track":invalid}, SGKeyLyricsPins:@{@"first":@YES},
                     SGKeyLyricsAlsongPins:@{@"second":@"12"}}, store, saved);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:saved]);
    importSettings(@{}, store, saved);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:saved]);
    for (NSDictionary *change in @[@{@"speed":@3}, @{@"pitch":@13}, @{@"follows":@2}, @{@"reverb":@101}]) {
        NSMutableDictionary *bad = [record mutableCopy];
        [bad addEntriesFromDictionary:change];
        importSettings(@{SGKeySpeedPitchSongs:@{@"track":bad}}, store, saved);
        HARNESS_CHECK([[store objectForKey:SGKeySpeedPitchSongs] isEqual:saved[SGKeySpeedPitchSongs]]);
    }
    NSMutableDictionary *pins = [NSMutableDictionary dictionary];
    for (NSUInteger i = 0; i < 500; i++) pins[@(i).stringValue] = @(i + 1);
    for (NSDictionary *conflict in @[@{SGKeyLyricsPins:pins}, @{SGKeyLyricsAlsongPins:@{@"first":@13}},
                                     @{SGKeyLyricsPins:@{@"same":@1}, SGKeyLyricsAlsongPins:@{@"same":@2}}]) {
        importSettings(conflict, store, saved);
        HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:saved]);
    }
    [pins removeObjectForKey:@"0"];
    importSettings(@{SGKeyLyricsPins:pins}, store, saved);
    HARNESS_CHECK([[store objectForKey:SGKeyLyricsPins] isEqual:pins] &&
                  [[store objectForKey:SGKeyLyricsAlsongPins] isEqual:saved[SGKeyLyricsAlsongPins]]);
    [store removePersistentDomainForName:suite];
}

static void checkAIBackups(NSUserDefaults *store, NSString *suite) {
    NSDictionary *saved = @{SGKeyAIThinking:@"high", SGKeyAIClaudeThinking:@"medium",
        SGKeyAIOpenAIThinking:@"minimal", SGKeyAITimeout:@90};
    NSDictionary *existing = @{SGKeyAIThinking:@"medium", SGKeyAIClaudeThinking:@"max",
        SGKeyAIOpenAIThinking:@"high", SGKeyAITimeout:@0};
    [store setPersistentDomain:existing forName:suite];
    NSDictionary *backup = exportSettings(saved);
    HARNESS_CHECK([backup isEqual:saved]);
    importSettings(backup, store, existing);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:saved]);

    NSDictionary *invalid = @{SGKeyAIThinking:@1, SGKeyAIClaudeThinking:@2,
        SGKeyAIOpenAIThinking:@3, SGKeyAITimeout:@"60"};
    HARNESS_CHECK(!exportSettings(invalid).count);
    importSettings(invalid, store, saved);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:saved]);
    importSettings(@{}, store, saved);
    HARNESS_CHECK(![store persistentDomainForName:suite].count);
}

#import "theme-check.inc"

static void checkPlayerPreferenceBackups(NSUserDefaults *store, NSString *suite) {
    NSDictionary *defaults = @{SGKeyQueueToastStyle:@0, SGKeyQueueToastSeconds:@0, SGKeyLikedColor:@(-1),
        SGKeyVisualMode:@0, SGKeyModePlayerBackground:@0, SGKeyOptimizeLowPower:@NO, SGRKeyPlayerControlsBlur:@NO,
        @"spotifyglass.accent.wash.1ED760":@NO,
        SGRKeyLook:@0, SGRKeyPlayerStyle:@0, SGRKeyAppLandscape:@NO, SGRKeyLibraryPinnedRow:@0, SGKeyLockScreenLyricsStyle:@0,
        SGRKeyAlbumHeaderStyle:@0, SGRKeyPlaylistHeaderStyle:@0, SGRKeyAlbumDiscPrint:@0, SGRKeyArtistPhotoStyle:@0, SGRKeyArtistLogoEffect:@0,
        SGRKeyAlbumDiscEntrance:@0, SGRKeyAlbumDiscShine:@0, SGRKeyAlbumDiscVideo:@0, SGRKeyArtistLogoTilt:@0,
        SGRKeyTabTintAccent:@NO, SGRKeyTabTintCustom:@0, SGRKeyDiscVinyl:@0, SGRKeyPlaylistDisc:@0, SGRKeyRestingCovers:@NO,
        SGKeyPictureInPicture:@0, SGKeySponsorBlockContribute:@0,
        SGKeyQueueToastSwipe:@NO, SGKeyLiveActivityExplicitBadge:@0, SGRKeyPlayerHideDislike:@NO,
        SGRKeyPlayerHideAIChat:@0, SGRKeyPlayerDeviceSymbols:@NO, SGRKeyPlayerDeviceSpeakerIcon:@0, SGKeyShaderPort:@0};
    NSDictionary *upper = @{SGKeyQueueToastStyle:@2, SGKeyQueueToastSeconds:@3, SGKeyLikedColor:@0xFFFFFF,
        SGKeyVisualMode:@9, SGKeyModePlayerBackground:@7, SGKeyOptimizeLowPower:@YES, SGRKeyPlayerControlsBlur:@YES,
        @"spotifyglass.accent.wash.1ED760":@YES,
        SGRKeyLook:@4, SGRKeyPlayerStyle:@4, SGRKeyAppLandscape:@1, SGRKeyLibraryPinnedRow:@YES, SGKeyLockScreenLyricsStyle:@4,
        SGRKeyAlbumHeaderStyle:@2, SGRKeyPlaylistHeaderStyle:@2, SGRKeyAlbumDiscPrint:@3, SGRKeyArtistPhotoStyle:@2, SGRKeyArtistLogoEffect:@10,
        SGRKeyAlbumDiscEntrance:@1, SGRKeyAlbumDiscShine:@YES, SGRKeyAlbumDiscVideo:@1, SGRKeyArtistLogoTilt:@YES,
        SGRKeyTabTintAccent:@1, SGRKeyTabTintCustom:@0xFFFFFF, SGRKeyDiscVinyl:@YES, SGRKeyPlaylistDisc:@2, SGRKeyRestingCovers:@1,
        SGKeyPictureInPicture:@1, SGKeySponsorBlockContribute:@YES,
        SGKeyQueueToastSwipe:@1, SGKeyLiveActivityExplicitBadge:@YES, SGRKeyPlayerHideDislike:@1,
        SGRKeyPlayerHideAIChat:@YES, SGRKeyPlayerDeviceSymbols:@1, SGRKeyPlayerDeviceSpeakerIcon:@YES, SGKeyShaderPort:@YES};
    NSDictionary *native = @{SGKeyRedesign:@NO, SGRKeyTabTint:@0x1ED760, SGRKeyTabTintAccent:@YES,
        SGRKeyTabTintCustom:@0x2255FF, SGRKeyDiscVinyl:@YES, SGRKeyPlaylistDisc:@1, SGRKeyRestingCovers:@YES};
    for (NSDictionary *snapshot in @[defaults, native, @{SGRKeyTabTint:@0x123456},
                                     @{SGRKeyPlayerDeviceSpeakerIcon:@NO}, @{SGRKeyPlayerDeviceSpeakerIcon:@1},
                                     @{SGKeyLockScreenLyricsStyle:@2}, @{SGKeyLockScreenLyricsStyle:@3}, upper]) {
        NSData *json = [NSJSONSerialization dataWithJSONObject:exportSettings(snapshot) options:0 error:nil];
        importSettings([NSJSONSerialization JSONObjectWithData:json options:0 error:nil], store, [store persistentDomainForName:suite]);
        HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:snapshot]);
    }
    for (id bad in @[@"1", @0.5, @(-2)]) {
        NSMutableDictionary *invalid = [NSMutableDictionary dictionary];
        for (NSString *key in upper) invalid[key] = bad;
        importSettings(invalid, store, upper);
        HARNESS_CHECK(!exportSettings(invalid).count && [[store persistentDomainForName:suite] isEqual:upper]);
    }
    for (NSNumber *flag in @[@YES, @NO]) {
        NSMutableDictionary *invalid = [upper mutableCopy];
        invalid[SGKeyQueueToastStyle] = invalid[SGKeyQueueToastSeconds] = invalid[SGKeyLikedColor] = flag;
        invalid[SGRKeyLook] = invalid[SGRKeyPlayerStyle] = invalid[SGKeyLockScreenLyricsStyle] = flag;
        invalid[SGKeyVisualMode] = invalid[SGKeyModePlayerBackground] = flag;
        invalid[SGRKeyAlbumHeaderStyle] = invalid[SGRKeyPlaylistHeaderStyle] = invalid[SGRKeyAlbumDiscPrint] = flag;
        invalid[SGRKeyPlaylistDisc] = invalid[SGRKeyTabTintCustom] = flag;
        invalid[SGRKeyArtistPhotoStyle] = invalid[SGRKeyArtistLogoEffect] = flag;
        importSettings(invalid, store, upper);
        HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:upper]);
    }
    NSDictionary *mixed = @{SGKeyQueueToastStyle:@3, SGKeyQueueToastSeconds:@4, SGKeyLikedColor:@0x1000000,
        SGKeyVisualMode:@10, SGKeyModePlayerBackground:@8, SGKeyOptimizeLowPower:@2, SGRKeyPlayerControlsBlur:@2,
        @"spotifyglass.accent.wash.1ED760":@2, @"spotifyglass.accent.wash.ZZZZZZ":@YES,
        SGRKeyLook:@5, SGRKeyPlayerStyle:@5, SGRKeyAppLandscape:@2, SGRKeyLibraryPinnedRow:@2, SGKeyLockScreenLyricsStyle:@5,
        SGRKeyAlbumHeaderStyle:@3, SGRKeyPlaylistHeaderStyle:@3, SGRKeyAlbumDiscPrint:@4, SGRKeyArtistPhotoStyle:@3, SGRKeyArtistLogoEffect:@11,
        SGRKeyAlbumDiscEntrance:@2, SGRKeyAlbumDiscShine:@2, SGRKeyAlbumDiscVideo:@2, SGRKeyArtistLogoTilt:@2,
        SGRKeyTabTintAccent:@2, SGRKeyTabTintCustom:@0x1000000, SGRKeyDiscVinyl:@2, SGRKeyPlaylistDisc:@3, SGRKeyRestingCovers:@2,
        SGKeyPictureInPicture:@2, SGKeySponsorBlockContribute:@2,
        SGKeyQueueToastSwipe:@2, SGKeyLiveActivityExplicitBadge:@2, SGRKeyPlayerHideDislike:@2,
        SGRKeyPlayerHideAIChat:@2, SGRKeyPlayerDeviceSymbols:@2, SGRKeyPlayerDeviceSpeakerIcon:@2, SGKeyShaderPort:@NO, SGKeyShaderPortPlayer:@"foreign"};
    NSMutableDictionary *expected = [upper mutableCopy];
    expected[SGKeyShaderPort] = @NO;
    importSettings(mixed, store, upper);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:expected]);
    HARNESS_CHECK(([exportSettings(mixed) isEqual:@{SGKeyShaderPort:@NO}]));

    [store setObject:@123 forKey:@"spotifyglass.liveActivity.startedAt"];
    [store setObject:@"local" forKey:SGKeyShaderPortPlayer];
    importSettings(@{SGKeyLegacyGlass:@YES}, store, [store persistentDomainForName:suite]);
    HARNESS_CHECK(([[store persistentDomainForName:suite] isEqual:@{SGKeyLegacyGlass:@YES,
        @"spotifyglass.liveActivity.startedAt":@123, SGKeyShaderPortPlayer:@"local"}]));
    [store removePersistentDomainForName:suite];
    puts("backup: player preferences, look, style, app rotation, pinned row and lyrics clips round-trip; invalid entries skipped");
}

static void checkAppearanceBackups(NSUserDefaults *store, NSString *suite) {
    checkThemeBackup(store, suite);
    NSDictionary *tints = @{SGRKeyTabTint:@0, SGRKeyMiniTint:@0xFFFFFF, SGRKeyMiniTintMode:@2};
    NSData *json = [NSJSONSerialization dataWithJSONObject:exportSettings(tints) options:0 error:nil];
    importSettings([NSJSONSerialization JSONObjectWithData:json options:0 error:nil], store, @{});
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:tints]);
    for (id bad in @[@"1", @YES, @(-1), @1.5, @0x1000000]) {
        NSDictionary *rejected = @{SGRKeyTabTint:bad, SGRKeyMiniTint:bad, SGRKeyMiniTintMode:bad};
        importSettings(rejected, store, tints);
        HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:tints] && !exportSettings(rejected).count);
    }
    importSettings(@{SGRKeyMiniTintMode:@3}, store, tints);
    HARNESS_CHECK(([[store persistentDomainForName:suite] isEqual:@{SGRKeyMiniTintMode:@2}]));
    [store removePersistentDomainForName:suite];
    NSDictionary *unpinned = @{@"spotifyglass.likedSongs.artistSearchPinned":@0};
    importSettings(exportSettings(unpinned), store, @{});
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:unpinned]);
    NSDictionary *saved = @{@"spotifyglass.redesign.lyricsTextLook.translation.scale":@110,
        SGRKeyMotionMode:@2, SGRKeyHapticPolicy:@1,
        @"spotifyglass.redesign.pageAmbient":@YES, @"spotifyglass.redesign.pageAmbient.beat":@NO,
        @"spotifyglass.redesign.podcast":@NO,
        @"spotifyglass.redesign.pageAmbient.speed":@2, @"spotifyglass.redesign.library.likedStyle":@3,
        @"spotifyglass.likedSongs.pullSearch":@NO,
        @"spotifyglass.likedSongs.artistOrder":@3,
        @"spotifyglass.likedSongs.artistSearchPinned":@1,
        @"spotifyglass.album.pullSearch":@NO,
        @"spotifyglass.redesign.lyricsTextLook.pronunciation.brightness":@140,
        @"spotifyglass.redesign.lyricsTextLook.lyrics.weight":@2,
        @"spotifyglass.lyrics.pip.background.mode":@4, @"spotifyglass.lyrics.pip.background.color":@0xFFFFFF,
        @"spotifyglass.lockscreen.background.blur":@100, @"spotifyglass.lockscreen.background.darkness":@85};
    importSettings(exportSettings(saved), store, unpinned);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:saved]);
    NSDictionary *invalid = @{@"spotifyglass.redesign.lyricsTextLook.translation.scale":@111,
        SGRKeyMotionMode:@3, SGRKeyHapticPolicy:@YES,
        @"spotifyglass.redesign.pageAmbient":@2, @"spotifyglass.redesign.pageAmbient.beat":@"true",
        @"spotifyglass.redesign.podcast":@2,
        @"spotifyglass.redesign.pageAmbient.speed":@3, @"spotifyglass.redesign.library.likedStyle":@1.5,
        @"spotifyglass.likedSongs.pullSearch":@2,
        @"spotifyglass.likedSongs.artistOrder":@4,
        @"spotifyglass.likedSongs.artistSearchPinned":@2,
        @"spotifyglass.album.pullSearch":@2,
        @"spotifyglass.redesign.lyricsTextLook.pronunciation.brightness":@45,
        @"spotifyglass.redesign.lyricsTextLook.lyrics.weight":@YES,
        @"spotifyglass.redesign.lyricsTextLook.lyrics.brightness":@100,
        @"spotifyglass.redesign.lyricsTextLook.unknown.scale":@100,
        @"spotifyglass.lyrics.pip.background.mode":@1.5, @"spotifyglass.lyrics.pip.background.color":@0x1000000,
        @"spotifyglass.lockscreen.background.blur":@101, @"spotifyglass.lockscreen.background.darkness":@86,
        @"spotifyglass.lockscreen.background.other":@1, @"spotifyglass.lyrics.pip.background.other":@1};
    importSettings(invalid, store, saved);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:saved] && !exportSettings(invalid).count);
    NSDictionary *accent = @{@"spotifyglass.redesign.library.likedStyle":@9};
    importSettings(exportSettings(accent), store, saved);
    HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:accent]);
    HARNESS_CHECK(!exportSettings(@{@"spotifyglass.redesign.library.likedStyle":@10}).count);
    [store removePersistentDomainForName:suite];
    NSDictionary *pages = @{
        @"spotifyglass.redesign.album.disc":@YES,
        @"spotifyglass.redesign.playlist.glassAddButtons":@YES,
        @"spotifyglass.redesign.playlist.glassChips":@YES,
        @"spotifyglass.redesign.search.topCard":@NO,
        @"spotifyglass.redesign.search.completion":@NO,
    };
    json = [NSJSONSerialization dataWithJSONObject:exportSettings(pages) options:0 error:NULL];
    importSettings([NSJSONSerialization JSONObjectWithData:json options:0 error:NULL], store, @{});
    NSDictionary *restored = [store persistentDomainForName:suite];
    HARNESS_CHECK([restored isEqual:pages]);
    importSettings(@{}, store, restored);
    HARNESS_CHECK(![store persistentDomainForName:suite].count);
}

static void runChecks(UIWindowScene *scene) {
    @autoreleasepool {
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        NSString *domain = NSBundle.mainBundle.bundleIdentifier;
        NSDictionary *initialDomain = [defaults persistentDomainForName:domain];
        checkCaptureReports(scene);
        NSString *correctionsKey = @"spotifyglass.redesign.lyrics.lineCorrections";
        NSDictionary *corrections = @{@"spotify:track:private123": @{@"1000|source|0": @"private edited words"}};
        [defaults setObject:@{@"currentUID":@"private"} forKey:SGKeyDJQueueSession];
        [defaults setObject:corrections forKey:correctionsKey];
        [defaults setBool:YES forKey:SGKeyDJQueuePickButton];
        NSMutableString *dump = [NSMutableString string];
        appendModState(dump);
        HARNESS_CHECK([dump containsString:SGKeyDJQueuePickButton] && ![dump containsString:SGKeyDJQueueSession]);
        HARNESS_CHECK(![dump containsString:correctionsKey] && ![dump containsString:@"private123"] && ![dump containsString:@"private edited words"]);
        HARNESS_CHECK(([exportSettings(@{correctionsKey: corrections, SGKeySponsorBlock: @YES}) isEqual:@{SGKeySponsorBlock: @YES}]));
        [defaults setObject:@{@"global":@{@"title":@12}} forKey:SGKeyTrackColors];
        [defaults setBool:YES forKey:SGKeyOnboardingSeen];
        [defaults setObject:@"1.0.0" forKey:SGKeyWhatsNewSeen];
        NSDictionary *djHistory = @{@"accounts": @{@"first": @{@"forgot": @{@"spotify:artist:a": @123, @"sound:calm": @456}},
                                                   @"second": @{@"forgot": @{@"spotify:artist:b": @789}}}};
        [defaults setObject:djHistory forKey:SGKeyVitrineDJMemory];
        [defaults setBool:YES forKey:SGKeyVitrineDJ];
        id save = [NSNotificationCenter.defaultCenter addObserverForName:SGWillRestartNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
            [defaults setObject:@{@"track":@"pending"} forKey:@"spotifyglass.lastTrack"];
        }];
        resetAll();
        [NSNotificationCenter.defaultCenter removeObserver:save];
        HARNESS_CHECK(restartCount == 1 && ![defaults objectForKey:@"spotifyglass.lastTrack"]);
        HARNESS_CHECK([[defaults dictionaryForKey:SGKeyVitrineDJMemory] isEqual:djHistory] && ![defaults objectForKey:SGKeyVitrineDJ]);
        HARNESS_CHECK([defaults boolForKey:SGKeyStock] && [defaults boolForKey:SGKeyOnboardingSeen]);
        HARNESS_CHECK([[defaults stringForKey:SGKeyWhatsNewSeen] isEqual:@"1.0.0"]);
        HARNESS_CHECK(![defaults objectForKey:SGKeyTrackColors]);
        HARNESS_CHECK(![defaults objectForKey:SGKeyDJQueueSession] && ![defaults objectForKey:correctionsKey]);
        if (initialDomain) [defaults setPersistentDomain:initialDomain forName:domain];
        else [defaults removePersistentDomainForName:domain];
        restartCount = 0;
        for (oldOverride in @[@[], @{}]) {
            @try {
                HARNESS_CHECK(boolFor(@"bad", YES) && intFor(@"bad", 0, 10, 7) == 7);
            } @catch (NSException *exception) {
                HARNESS_FAIL(@"an invalid stored flag raised an exception");
            }
        }
        NSString *suite = [@"retrine.backup.check." stringByAppendingString:NSUUID.UUID.UUIDString];
        NSUserDefaults *store = [[NSUserDefaults alloc] initWithSuiteName:suite];
        NSString *radio = @"spotifyglass.redesign.radio.placement";
        for (NSNumber *choice in @[@0, @1, @2]) {
            NSDictionary *backup = exportSettings(@{radio:choice});
            [store removePersistentDomainForName:suite];
            importSettings(backup, store, @{});
            HARNESS_CHECK([[store objectForKey:radio] isEqual:choice]);
        }
        for (id invalid in @[@YES, @(-1), @3, @0.5, @"1"]) {
            importSettings(@{radio:invalid}, store, @{radio:@2});
            HARNESS_CHECK([[store objectForKey:radio] isEqual:@2]);
        }
        [store removePersistentDomainForName:suite];
        NSDictionary *optedIn = @{SGKeyRedesign:@YES, SGKeyRedesignUntested:@YES, SGKeyRedesignStarting:@"active", SGKeyLegacyGlass:@YES};
        NSDictionary *portableGlass = exportSettings(optedIn);
        HARNESS_CHECK(([portableGlass isEqual:@{SGKeyRedesign:@YES, SGKeyLegacyGlass:@YES}]));
        for (NSDictionary *settings in @[@{}, @{SGKeyRedesign:@NO}, @{SGKeyRedesign:@[]}]) {
            [store setPersistentDomain:optedIn forName:suite];
            importSettings(settings, store, optedIn);
            BOOL invalid = [settings[SGKeyRedesign] isKindOfClass:NSArray.class];
            HARNESS_CHECK([store boolForKey:SGKeyRedesign] == invalid && [store boolForKey:SGKeyRedesignUntested] == invalid);
            HARNESS_CHECK([[store objectForKey:SGKeyRedesignStarting] isEqual:@"active"]);
        }
        [store removePersistentDomainForName:suite];
        importSettings(portableGlass, store, @{});
        HARNESS_CHECK([store boolForKey:SGKeyRedesign] && [store boolForKey:SGKeyLegacyGlass] && ![store objectForKey:SGKeyRedesignUntested]);
        NSString *main = @"spotifyglass.redesign.navbar.layout", *apart = @"spotifyglass.redesign.navbar.apart";
        NSString *legacy = @"spotifyglass.redesign.navbar.split", *stock = @"spotifyglass.redesign.navbar.stock";
        NSDictionary *home = @{@"id":@"Home", @"hidden":@YES};
        NSDictionary *search = @{@"id":@"검색하기", @"title":@"Find music", @"icon":@"house", @"iconSet":@"symbols"};
        NSDictionary *own = @{@"id":@"7D66B003-742F-4DC3-A988-84EE985E946A", @"title":@"Queue",
                              @"uri":@"spotify:queue", @"icon":@"queue"};
        NSDictionary *old = @{main:@[home, search, own], legacy:@[@"Home", @"검색하기", @"Create"]};
        checkMovingCustomTab(own, main, apart, legacy);
        [store setPersistentDomain:old forName:suite];
        HARNESS_CHECK(([SGRReadNavbarGroups(store, @[]) isEqual:@[@[home, own], @[search, @{@"id":@"Create", @"title":@"Create"}]]]));
        HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:old]);
        [store setObject:@[] forKey:apart];
        HARNESS_CHECK(([SGRReadNavbarGroups(store, @[]) isEqual:@[old[main], @[]]]));
        [store setObject:@[search, search] forKey:apart];
        HARNESS_CHECK(([SGRReadNavbarGroups(store, @[@"Library"]) isEqual:@[@[home, own, @{@"id":@"Library", @"title":@"Library"}], @[search]]]));
        checkStockLanguages(store, suite, main, apart, legacy);
        checkPresetBackups(store, suite);
        checkHiddenReleaseBackups(store, suite);
        checkDJBackups(store, suite);
        checkReleaseOverrides(store, suite);
        checkSourceBackups(store, suite);
        checkCoverBackups(store, suite);
        checkSongBackups(store, suite);
        checkAIBackups(store, suite);
        checkTrackColors();
        checkAppearanceBackups(store, suite);
        checkPlayerPreferenceBackups(store, suite);
        NSDictionary *switches = @{@"spotifyglass.speed.remember":@NO, @"spotifyglass.redesign.player.litDevice":@NO,
                                   SGRKeyQueueSearchStyle:@1, SGRKeyLyricsOptionsStyle:@2, SGRKeyLyricsTimestampStyle:@0,
                                   @"spotifyglass.nowPlayingBar.hideListeningBanner":@YES,
                                   @"spotifyglass.redesign.player.landscape.cinema":@1, @"spotifyglass.redesign.player.landscape.right":@1,
                                   @"spotifyglass.redesign.player.landscape.clock":@YES, @"spotifyglass.redesign.player.landscape.progress":@YES,
                                   @"spotifyglass.redesign.player.landscape.lyricsFirst":@YES, @"spotifyglass.redesign.player.landscape.awake":@YES,
                                   @"spotifyglass.redesign.player.landscape.tapOnly":@YES,
                                   @"spotifyglass.redesign.player.landscape.button1":@1, @"spotifyglass.redesign.player.landscape.button2":@2,
                                   SGRKeyNavbarHaptics:@NO, SGRKeyNavbarKeyboard:@YES, SGRKeyNavbarBlur:@34,
                                   SGRKeyNavbarStrength:@65, SGRKeyNavbarRange:@109,
                                   SGKeyShaderPortHDR:@YES, SGKeyShaderPortAmbience:@YES, SGKeyShaderPortHeatOverride:@YES,
                                   SGKeyShaderPortTabBar:@"builtin:rail.tide",
                                   SGKeyDJQueue:@YES, SGKeyDJQueuePickButton:@NO, SGKeyDJQueueSetMode:@1};
        NSDictionary *sliders = @{@"spotifyglass.speed.savedRate":@1.75, @"spotifyglass.speed.savedPitch":@3,
                                  SGKeyDJQueueSession:@{@"currentUID":@"local-only"}};
        NSMutableDictionary *player = [switches mutableCopy];
        [player addEntriesFromDictionary:sliders];
        HARNESS_CHECK([exportSettings(player) isEqual:switches]);
        [store setPersistentDomain:sliders forName:suite];
        NSMutableDictionary *incoming = [switches mutableCopy];
        incoming[SGKeyDJQueueSession] = @{@"currentUID":@"foreign"};
        importSettings(incoming, store, sliders);
        HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:player]);
        HARNESS_CHECK(!exportSettings(@{SGRKeyQueueSearchStyle:@3, SGRKeyLyricsOptionsStyle:@(-1),
                                        SGRKeyLyricsTimestampStyle:@1.5}).count);
        for (NSNumber *pip in @[@YES, @NO]) {
            NSDictionary *portable = @{@"spotifyglass.pictureInPicture":pip, @"spotifyglass.sponsorblock.contribute":@(!pip.boolValue)};
            NSMutableDictionary *source = [portable mutableCopy];
            [source addEntriesFromDictionary:@{SGKeySponsorBlockServer:@"https://local.example",
                SGKeySponsorBlockUserIDServer:@"https://local.example:443", @"spotifyglass.sponsorblock.userID":@"local",
                SGKeySponsorBlockDrafts:@{@"episode":@[]}}];
            NSData *data = [NSJSONSerialization dataWithJSONObject:exportSettings(source) options:0 error:NULL];
            [store removePersistentDomainForName:suite];
            importSettings([NSJSONSerialization JSONObjectWithData:data options:0 error:NULL], store, @{});
            HARNESS_CHECK([[store persistentDomainForName:suite] isEqual:portable]);
        }
        NSString *wg = @"spotifyglass.wireguard", *server = SGKeySponsorBlockServer;
        NSString *ordinary = SGKeySponsorBlock;
        NSDictionary *local = @{wg: @{@"host": @"local.example"}, server: @"https://local.example", ordinary: @NO};
        [store setPersistentDomain:local forName:suite];
        NSDictionary *exported = exportSettings(local);
        importSettings(@{wg: @{@"host": @"import.example"}, server: @"https://import.example", ordinary: @YES}, store, local);
        NSDictionary *after = [store persistentDomainForName:suite];
        [store removePersistentDomainForName:suite];
        BOOL exportOK = [exported isEqual:@{ordinary: @NO}];
        BOOL importOK = [after isEqual:@{wg: local[wg], server: local[server], ordinary: @YES}];
        if (!exportOK || !importOK) HARNESS_FAIL(@"private settings: export %d, import %d", exportOK, importOK);
        NSString *base = @"spotifyglass.lyrics.openai.baseURL";
        NSDictionary *historyDefaults = @{SGKeySearchRecents:@[], SGKeySeenNew:@{}, @"spotifyglass.home.savedWithoutPreviews":@NO,
                                          @"spotifyglass.redesign.player.menuRows.glyphs":@{}, @"spotifyglass.lyricsProviders":@[],
                                          @"spotifyglass.lyrics.trackOffsets":@{}, @"spotifyglass.untypedList":@[]};
        [NSUserDefaults.standardUserDefaults registerDefaults:historyDefaults];
        [store registerDefaults:historyDefaults];
        NSDictionary *install = @{base:@"https://local.example", @"spotifyglass.font.files":@[@"old.ttf"],
                                  @"spotifyglass.home.savedWithoutPreviews":@YES, @"spotifyglass.redesign.player.menuRows.glyphs":@{},
                                  SGKeySponsorBlockDrafts:@{@"episode":@[]}, SGKeySponsorBlockUserIDServer:@"https://local.example:443",
                                  SGKeyLyricsRouteOffsets:@{@"local-output":@50}, SGKeySpeedPitchBaseline:@{@"speed":@1.25},
                                  @"spotifyglass.font.files.revision":@"installed",
                                  SGKeySearchRecents:@[@[@"page.mod"]], SGKeySeenNew:@{@"reportProblem":@YES},
                                  @"spotifyglass.localFiles.lrcLinks":@{@"track":@"kept.lrc"}};
        [store setPersistentDomain:install forName:suite];
        [store registerDefaults:@{@"spotifyglass.registered":@1}];
        NSData *json = [@"{\"settings\":{\"spotifyglass.flag.bad\":[],\"spotifyglass.amoled\":{},"
            "\"spotifyglass.unrecognized\":12,\"spotifyglass.registered\":\"no\","
            "\"spotifyglass.lyrics.openai.baseURL\":\"https://other.example\","
            "\"spotifyglass.sponsorblock.drafts\":{},\"spotifyglass.sponsorblock.userIDServer\":\"https://other.example:443\","
            "\"spotifyglass.sponsorblock.userID\":\"not-importable\","
            "\"spotifyglass.settings.seenNew\":{},"
            "\"spotifyglass.lyrics.routeOffsets\":{\"foreign\":25},\"spotifyglass.speedPitch.baseline\":{\"pitch\":2},"
            "\"spotifyglass.font.files\":[\"other.ttf\"],\"spotifyglass.font.files.revision\":\"other\",\"spotifyglass.localFiles.lrcLinks\":{},"
            "\"spotifyglass.dsp.convolver.file\":\"other.wav\",\"spotifyglass.redesign.untested\":true,"
            "\"spotifyglass.sponsorblock.enabled\":true}}" dataUsingEncoding:NSUTF8StringEncoding];
        importSettings([NSJSONSerialization JSONObjectWithData:json options:0 error:nil][@"settings"], store, install);
        NSMutableDictionary *expected = [install mutableCopy];
        expected[ordinary] = @YES;
        BOOL safe = [[store persistentDomainForName:suite] isEqual:expected] && !exportSettings(install).count;
        [store removePersistentDomainForName:suite];
        HARNESS_CHECK(safe);
        importSettings(@{@"spotifyglass.lyricsProviders":@[@[]], @"spotifyglass.lyrics.trackOffsets":@{@"song":@{}},
                         @"spotifyglass.untypedList":@[@"unknown"], @"spotifyglass.navbar.layout":@[@{@"id":@"home", @"customTitle":@[]}],
                         @"spotifyglass.home.savedWithoutPreviews":@NO}, store, @{});
        HARNESS_CHECK(![store persistentDomainForName:suite].count);
        importSettings(@{@"spotifyglass.registered":@2, @"spotifyglass.flag.bad":@YES,
                         @"spotifyglass.artistBlock.list":@[@{@"name":@"Artist",@"uri":@"spotify:artist:test"}],
                         @"spotifyglass.blockedSongs":@{@"spotify:track:0123456789012345678901":@[@"Song", @"Artist"]},
                         @"spotifyglass.motion.sources":@[@"canvas",@{}]}, store, @{});
        NSDictionary *portable = [store persistentDomainForName:suite];
        [store removePersistentDomainForName:suite];
        HARNESS_CHECK([portable[@"spotifyglass.registered"] isEqual:@2] && [portable[@"spotifyglass.flag.bad"] isEqual:@YES] &&
            [portable[@"spotifyglass.artistBlock.list"] count] == 1 && !portable[@"spotifyglass.motion.sources"]);
        HARNESS_CHECK(([portable[@"spotifyglass.blockedSongs"][@"spotify:track:0123456789012345678901"] isEqual:@[@"Song", @"Artist"]]));
        NSDictionary *choices = @{@"spotifyglass.homeGradientTint":@3, @"spotifyglass.homeGradientStrength":@2,
            SGKeyCaptureReport:@YES,
            main:@[own, search], apart:@[@{@"id":@"Create", @"title":@"New", @"icon":@"plus"}, home],
            @"spotifyglass.lockscreen.lyricsSize":@2, @"spotifyglass.lockscreen.keepWidgetCover":@YES,
            @"spotifyglass.homeGradientHeight":@1, @"spotifyglass.navbar.layout":@[@{@"id":@"home", @"hidden":@NO}],
            @"spotifyglass.navbar.split":@[@"home"], @"spotifyglass.redesign.fluid.speed":@125,
            @"spotifyglass.lyrics.pip.original.size":@64, @"spotifyglass.lyrics.pip.original.weight":@2,
            @"spotifyglass.lyrics.pip.verticalPosition":@2,
            @"spotifyglass.lyrics.pip.pronunciation.size":@16, @"spotifyglass.lyrics.pip.pronunciation.weight":@0,
            @"spotifyglass.lyrics.pip.translation.size":@48, @"spotifyglass.lyrics.pip.translation.weight":@3,
            @"spotifyglass.redesign.fluid.renderer":@1, @"spotifyglass.redesign.haptics.controls.strength":@2,
            @"spotifyglass.redesign.lyricsLook":@{@"size":@30.5, @"blur":@1}, @"spotifyglass.redesign.lyricsTextLook.translation.scale":@110,
            @"spotifyglass.redesign.lyrics.rhymes":@YES,
            @"spotifyglass.redesign.lyricsColors":@{@"mode":@2, @"solo":@0, @"lead":@0xFFFFFF, @"second":@0x55FFAA, @"backing":@0xAACCEE},
            @"spotifyglass.redesign.lyrics.study":@YES,
            @"spotifyglass.redesign.lyrics.behindMic":@YES,
            @"spotifyglass.redesign.lyrics.tapHighlight":@NO,
            @"spotifyglass.redesign.lyricsSize.player":@2, @"spotifyglass.redesign.lyricsStyle":@"neon", @"spotifyglass.lockscreen.background.blur":@40,
            @"spotifyglass.lyrics.pip.background.mode":@2, @"spotifyglass.redesign.lyrics.autoTranslationOrder":@[@1, @0],
            @"spotifyglass.redesign.playerMenuLayout":@{@"main":@[@"queue"], @"more":@[]},
            @"spotifyglass.redesign.albumMenuLayout":@{@"main":@[@"spotify"], @"more":@[@"spotify.id:9"]},
            @"spotifyglass.redesign.album.compactMetadata":@YES, @"spotifyglass.redesign.album.genre":@YES,
            @"spotifyglass.redesign.album.countdown":@NO,
            @"spotifyglass.redesign.playlist.motion":@NO,
            @"spotifyglass.redesign.playlistMenuLayout":@{@"main":@[@"spotify.title:Share"], @"more":@[@"spotify"]},
            @"spotifyglass.songMenu.album":@YES,
            @"spotifyglass.visualizer.params":@{@"builtin:poster":@{@"ink":@"#FFFFFF", @"halftone":@NO, @"backdrop":@0.5}},
            @"spotifyglass.visualizer.shader":@"builtin:poster",
            @"spotifyglass.planLabel.mode":@1, @"spotifyglass.planLabel.color":@0xFFD700, @"spotifyglass.planLabel.text":@"Spotify Ultra",
            @"spotifyglass.planLabel.backgroundColor":@0x1A1A2E,
            SGRKeyPlayerNoClipBackground:@(SGRPlayerBackgroundColours), SGRKeyPlayerHoldNoClip:@YES, @"spotifyglass.redesign.liveActivity":@YES, @"spotifyglass.flag.bad":@NO};
        NSMutableDictionary *snapshot = [choices mutableCopy];
        snapshot[stock] = @[@"Source install"];
        [snapshot addEntriesFromDictionary:install];
        snapshot[@"spotifyglass.unknown.unschematized"] = @[];
        snapshot[@"spotifyglass.redesign.album.menuCatalog"] = @[@{@"title":@"Share", @"key":@"spotify.id:9"}];
        snapshot[@"spotifyglass.redesign.playlist.menuCatalog"] = @[];
        NSDictionary *full = exportSettings(snapshot);
        NSData *document = [NSJSONSerialization dataWithJSONObject:full options:0 error:nil];
        [store setObject:@[@"Local install"] forKey:stock];
        importSettings([NSJSONSerialization JSONObjectWithData:document options:0 error:nil], store, @{stock:@[@"Local install"]});
        NSMutableDictionary *restored = [choices mutableCopy];
        restored[stock] = @[@"Local install"];
        HARNESS_CHECK([full isEqual:choices] && [[store persistentDomainForName:suite] isEqual:restored]);
        NSDictionary *coverColors = @{SGRKeyLyricsColors:@{@"mode":@3, @"solo":@0x123456, @"lead":@0xFFFFFF,
            @"second":@0xA8CCFF, @"backing":@0x99CCFF}};
        importSettings(exportSettings(coverColors), store, choices);
        HARNESS_CHECK([[store objectForKey:SGRKeyLyricsColors] isEqual:coverColors[SGRKeyLyricsColors]]);
        importSettings(@{SGRKeyLyricsColors:@{@"mode":@4}}, store, coverColors);
        HARNESS_CHECK([[store objectForKey:SGRKeyLyricsColors] isEqual:coverColors[SGRKeyLyricsColors]]);
        importSettings(@{SGRKeyLyricsColors:@{@"third":@0}}, store, coverColors);
        HARNESS_CHECK([[store objectForKey:SGRKeyLyricsColors] isEqual:coverColors[SGRKeyLyricsColors]]);
        NSDictionary *bulk = @{@"main":@[@"spotify"], @"more":@[@"bulkTranslate"]};
        NSDictionary *menus = @{SGRKeyAlbumMenuLayout:bulk, SGRKeyPlaylistMenuLayout:bulk};
        HARNESS_CHECK([exportSettings(menus) isEqual:menus]);
        NSDictionary *hidden = @{@"main":@[@"spotify.id:39", @"spotify"], @"more":@[], @"hidden":@[@"spotify.id:76"]};
        NSDictionary *sheets = @{SGKeyTrackMenuLayout:hidden, SGKeyNativeAlbumMenuLayout:hidden, SGKeyNativePlaylistMenuLayout:hidden};
        importSettings(exportSettings(sheets), store, choices);
        for (NSString *key in sheets) HARNESS_CHECK([[store objectForKey:key] isEqual:hidden]);
        NSMutableDictionary *customized = [sheets mutableCopy], *empty = [NSMutableDictionary dictionary];
        for (NSString *key in @[SGRKeyPlayerMenuLayout, SGRKeyAlbumMenuLayout, SGRKeyPlaylistMenuLayout]) customized[key] = choices[key];
        for (NSString *key in customized) empty[key] = @{};
        importSettings(customized, store, sheets);
        importSettings(empty, store, customized);
        for (NSString *key in customized) HARNESS_CHECK([[store objectForKey:key] isEqual:customized[key]]);
        importSettings(sheets, store, customized);
        for (id invalid in @[@"spotify.id:76", @[@7], @[@"spotify.id:"], @[@"bad"], @[@"spotify"], @[@"spotify.id:39"], @[@"spotify.id:76", @"spotify.id:76"]]) {
            NSDictionary *bad = @{@"main":@[@"spotify.id:39", @"spotify"], @"more":@[], @"hidden":invalid};
            importSettings(@{SGKeyTrackMenuLayout:bad}, store, sheets);
            HARNESS_CHECK([[store objectForKey:SGKeyTrackMenuLayout] isEqual:hidden]);
        }
        importSettings(choices, store, sheets);
        NSDictionary *oldPlayer = @{@"main":@[@"spotify"], @"more":@[@"queue"]};
        importSettings(@{SGRKeyPlayerMenuLayout:oldPlayer}, store, choices);
        HARNESS_CHECK([[store objectForKey:SGRKeyPlayerMenuLayout] isEqual:oldPlayer] &&
                      ![store objectForKey:SGRKeyAlbumMenuLayout] && ![store objectForKey:SGRKeyPlaylistMenuLayout]);
        importSettings(exportSettings(@{@"spotifyglass.songMenu.album":@YES}), store, [store persistentDomainForName:suite]);
        HARNESS_CHECK(![store objectForKey:SGRKeyPlayerMenuLayout]);
        NSDictionary *bar = @{@"spotifyglass.startPage":@"tab:search",
            @"spotifyglass.taps":@[@{@"place":@"tab:search", @"double":@101, @"hold":@8}]};
        importSettings(exportSettings(bar), store, choices);
        for (NSString *key in bar) HARNESS_CHECK([[store objectForKey:key] isEqual:bar[key]]);
        importSettings(@{@"spotifyglass.startPage":@3, @"spotifyglass.taps":@[@{@"place":@"tab:search", @"double":@"101"}]}, store, bar);
        for (NSString *key in bar) HARNESS_CHECK([[store objectForKey:key] isEqual:bar[key]]);
        importSettings(choices, store, bar);
        importSettings(@{@"spotifyglass.redesign.playerMenuLayout":@{@"main":@"queue"},
                         @"spotifyglass.visualizer.params":@{@"a":@1}}, store, choices);
        HARNESS_CHECK([[store objectForKey:@"spotifyglass.redesign.playerMenuLayout"] isEqual:choices[@"spotifyglass.redesign.playerMenuLayout"]] &&
            [[store objectForKey:@"spotifyglass.visualizer.params"] isEqual:choices[@"spotifyglass.visualizer.params"]] &&
            ![store objectForKey:@"spotifyglass.redesign.lyricsLook"]);
        importSettings(choices, store, @{});
        NSDictionary *boolWeights = [NSJSONSerialization JSONObjectWithData:
            [@"{\"spotifyglass.lyrics.pip.original.weight\":true,\"spotifyglass.lyrics.pip.translation.weight\":false}"
             dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil];
        NSMutableDictionary *changedWeights = [choices mutableCopy];
        [changedWeights addEntriesFromDictionary:boolWeights];
        importSettings(changedWeights, store, choices);
        for (NSString *key in boolWeights) HARNESS_CHECK([[store objectForKey:key] isEqual:choices[key]]);
        NSDictionary *invalidRoles = @{@"spotifyglass.lyrics.pip.original.size":@23, @"spotifyglass.lyrics.pip.translation.size":@49,
            @"spotifyglass.redesign.lyricsColors":@{@"mode":@2, @"solo":@0x1000000},
            @"spotifyglass.redesign.lyricsLook":@{@"size":@"big"}, @"spotifyglass.redesign.playerMenuLayout":@{@"main":@[@"spotify"], @"more":@[@"queue"], @"hidden":@[@"queue"]},
            @"spotifyglass.redesign.albumMenuLayout":@{@"main":@[@"spotify"], @"more":@[@"spotify.id:"]},
            @"spotifyglass.redesign.playlistMenuLayout":@{@"main":@[@"spotify"], @"more":@[@"spotify"]},
            @"spotifyglass.visualizer.params":@{@"builtin:poster":@{@"ink":@"#GGGGGG"}},
            @"spotifyglass.redesign.lyricsTextLook.translation.scale":@"110", @"spotifyglass.lockscreen.background.blur":@[],
            @"spotifyglass.lyrics.pip.background.mode":@{}, @"spotifyglass.redesign.lyrics.autoTranslationOrder":@[@1, @"0"],
            @"spotifyglass.redesign.lyrics.behindMic":@2,
            @"spotifyglass.redesign.lyrics.tapHighlight":@2,
            @"spotifyglass.lyrics.pip.pronunciation.size":@22.5, @"spotifyglass.lyrics.pip.translation.weight":@4,
            @"spotifyglass.lyrics.pip.original.weight":@"2",
            @"spotifyglass.planLabel.mode":@"custom", @"spotifyglass.planLabel.color":@"#FFD700", @"spotifyglass.planLabel.text":@123,
            @"spotifyglass.planLabel.backgroundColor":@"#1A1A2E"};
        importSettings(invalidRoles, store, choices);
        for (NSString *key in invalidRoles) HARNESS_CHECK([[store objectForKey:key] isEqual:choices[key]]);
        NSString *flag = @"spotifyglass.flag.bad", *background = @"spotifyglass.redesign.player.background";
        [store setObject:@NO forKey:flag];
        importSettings(@{flag:@2}, store, @{flag:@NO});
        HARNESS_CHECK([[store objectForKey:flag] isEqual:@NO]);
        for (id invalid in @[@"not numeric", @[], @2]) {
            [store setObject:@(SGRPlayerBackgroundAnimated) forKey:background];
            importSettings(@{@"spotifyglass.redesign.player.backdrop":invalid}, store, @{background:@(SGRPlayerBackgroundAnimated)});
            HARNESS_CHECK([store integerForKey:background] == SGRPlayerBackgroundAnimated);
        }
        [store removePersistentDomainForName:suite];
        owner = [ExportPresenter new];
        exportDirectory = [NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
        HARNESS_CHECK([NSFileManager.defaultManager createDirectoryAtPath:exportDirectory withIntermediateDirectories:NO attributes:nil error:nil]);
        passwordCanary = NSUUID.UUID.UUIDString;
        UITextField *passwordField = [UITextField new];
        passwordField.secureTextEntry = YES;
        passwordField.text = passwordCanary;
        passwordField.accessibilityLabel = passwordCanary;
        UILabel *child = [UILabel new];
        child.text = passwordCanary;
        [passwordField addSubview:child];
        NSMutableString *tree = [NSMutableString string];
        appendTree(passwordField, 0, tree, NO);
        HARNESS_CHECK([tree containsString:@"[redacted]"] && ![tree containsString:passwordCanary]);
        checkPlaybackExports();
        NSString *path = [exportDirectory stringByAppendingPathComponent:@"spotifyglass-settings.json"];
        SGExportSettings();
        NSString *settings = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
        HARNESS_CHECK([settings containsString:@"\"settings\""] && ![settings containsString:passwordCanary]);
        owner.last = nil;
        HARNESS_CHECK([@"stale" writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil]);
        HARNESS_CHECK(chmod(exportDirectory.fileSystemRepresentation, 0500) == 0);
        SGExportSettings();
        HARNESS_CHECK(chmod(exportDirectory.fileSystemRepresentation, 0700) == 0);
        HARNESS_CHECK([owner.last isKindOfClass:UIAlertController.class]);
        HARNESS_CHECK(owner.last.overrideUserInterfaceStyle == UIUserInterfaceStyleDark);
        HARNESS_CHECK([[(UIAlertController *)owner.last message] length] > 0);
        HARNESS_CHECK([[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil] isEqual:@"stale"]);
        checkImport(scene);
        HARNESS_CHECK([NSFileManager.defaultManager removeItemAtPath:exportDirectory error:nil]);
        puts("backup: ok");
    }
    exit(0);
}

@interface BackupScene : UIResponder <UIWindowSceneDelegate>
@end
@implementation BackupScene
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    UIApplication *app = UIApplication.sharedApplication;
    HARNESS_CHECK(app != nil);
    UIContentSizeCategory category = app.preferredContentSizeCategory;
    HARNESS_CHECK(category.length && ![category isEqualToString:UIContentSizeCategoryUnspecified]);
    runChecks((UIWindowScene *)scene);
}
@end

int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, nil); }
}
