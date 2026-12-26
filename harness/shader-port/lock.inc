#import "Shared/Player/SpeedPitch.h"
#import "Redesigned/Lyrics/AutoTranslation.h"

extern BOOL (^harnessMayTranslate)(void);
NSNotificationName const SGRAutoTranslationDidChangeNotification = @"harness.autoTranslationChanged";
static NSUInteger autoRevision = 1;
NSUInteger SGRAutoTranslationRevision(void) { return autoRevision; }
BOOL SGRAutoTranslationEnabled(void) { return [NSUserDefaults.standardUserDefaults boolForKey:SGRKeyLyricsAutoTranslation]; }
static void setAutomaticTranslation(BOOL enabled) {
    [NSUserDefaults.standardUserDefaults setBool:enabled forKey:SGRKeyLyricsAutoTranslation];
    autoRevision++;
    [NSNotificationCenter.defaultCenter postNotificationName:SGRAutoTranslationDidChangeNotification object:nil];
    drainMain();
}

extern BOOL harnessPlaying;
extern double harnessRate;
extern int64_t cardDeadline;
extern __weak dispatch_source_t cardTimer;

static SGShaderPortFeed *liveFeed, *encoding;
static NSURL *cachedPrism;
static void (^finishMovie)(NSURL *);
void checkSurfaces(void);
void SGShaderPortCancelLockClip(void) { finishMovie = nil; }
void SGShaderPortLockClip(SGPortShader *shader, SGShaderPortFeed *feed, BOOL allowRender, void (^done)(NSURL *)) {
    if (!allowRender) {
        HARNESS_CHECK(shader.builtInPrism);
        done(cachedPrism);
        return;
    }
    encoding = feed;
    finishMovie = done;
}
BOOL SGKaraokeLooking(NSString *trackID) { return NO; }
static UIImage *preview(id art);
static NSURL *video(id art);
BOOL SGLyricsClipWriteTimedCard(NSURL *file, CGImageRef card, int32_t seconds, SGLyricsCardOverlay draw,
                                BOOL (^current)(void)) {
    return NO;
}
BOOL SGLyricsClipWriteWithLayout(NSURL *file, CGImageRef backdrop, CGImageRef cover, NSString *previous, NSString *line,
                                 NSString *translation, NSString *next, CGSize size, SGLyricsClipStyle style,
                                 SGLyricsClipLayout layout, BOOL (^current)(void)) {
    HARNESS_CHECK(style == SGLyricsClipStill && CGSizeEqualToSize(size, CGSizeMake(480, 640)));
    return recordClip(file, @"card", nil, current) && writeFrame(file, backdrop);
}

static void publishMovie(NSString *file) {
    HARNESS_CHECK(finishMovie);
    void (^done)(NSURL *) = finishMovie;
    finishMovie = nil;
    done([cacheRoot URLByAppendingPathComponent:file]);
    finishPoster();
    drainMain();
}

static void palette(NSString *uri) {
    liveFeed.trackURI = uri;
    liveFeed.artwork = blue;
    liveFeed.color0 = UIColor.blueColor;
    [NSNotificationCenter.defaultCenter postNotificationName:SGShaderPortPaletteReadyNotification object:uri];
    drainMain();
}

static void checkLockedPrism(void) {
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center postNotificationName:UIApplicationDidEnterBackgroundNotification object:nil];
    harnessPlaying = YES;
    report();
    HARNESS_CHECK(!finishMovie && !artwork());
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    drainMain();
    publishMovie(@"prism.mp4");
    id previous = artwork();
    cachedPrism = video(previous);
    HARNESS_CHECK([cachedPrism.lastPathComponent isEqual:@"prism.mp4"]);
    [center postNotificationName:UIApplicationWillResignActiveNotification object:nil];
    state = harnessState(@"locked-next", @"Locked song");
    report();
    [center postNotificationName:UIApplicationDidEnterBackgroundNotification object:nil];
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = @{MPMediaItemPropertyTitle:@"Locked song", MPMediaItemPropertyArtist:@"Artist"};
    HARNESS_CHECK(!finishMovie && !SGShaderPortNeedsLockLyrics());
    finishPoster();
    drainMain();
    id current = artwork();
    HARNESS_CHECK(current && current != previous && !video(previous));
    HARNESS_CHECK([video(current) isEqual:cachedPrism] && preview(current) && !finishMovie);
    [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    drainMain();
    cachedPrism = nil;
    NSLog(@"Cached Prism reused across a locked track change without rendering");
}

static void checkLockedLyrics(void) {
    extern void (^harnessLyricsRequested)(NSString *);
    __block NSString *requested;
    harnessLyricsRequested = ^(NSString *trackID) { requested = trackID; };
    harnessLines(nil);
    state = harnessState(@"locked-lyrics", @"Song");
    report();
    id title = artwork();
    HARNESS_CHECK(title && SGShaderPortNeedsLockLyrics());
    HARNESS_AWAIT([requested isEqual:@"locked-lyrics"]);
    harnessLyricsRequested = nil;
    harnessLines(@[lineOf(@"First", 0, 10000), lineOf(@"Second", 10000, 20000)]);
    [NSNotificationCenter.defaultCenter postNotificationName:SGKaraokeLinesKeptNotification object:requested];
    HARNESS_AWAIT(artwork() && artwork() != title);
    id first = artwork();
    HARNESS_CHECK(cardTimer && cardDeadline > 0 && preview(first));
    position = 10000;
    reportOnly();
    HARNESS_CHECK(artwork() && artwork() != first && preview(artwork()));
    position = 0;
    reportOnly();
    NSLog(@"Uncached background card acquired timed lyrics and changed cues");
}

// Bare Catalyst tools share the now-playing defaults domain even with CFFIXED_USER_HOME.
__attribute__((constructor)) static void clearCloverPreferences(void) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    for (NSString *key in defaults.dictionaryRepresentation) {
        if ([key isEqual:SGKeyShaderPort] || [key hasPrefix:SGKeyShaderPort @"."]
            || [key hasPrefix:@"spotifyglass.lockscreen."] || [key isEqual:SGRKeyLyricsAutoTranslation])
            [defaults removeObjectForKey:key];
    }
    HARNESS_CHECK([defaults synchronize]);
}

void cloverChecks(void) {
    supported = @[MPNowPlayingInfoProperty3x4AnimatedArtwork];
    blue = image(UIColor.blueColor);
    checkLockMotionCoverage();
    liveFeed = SGShaderPortCurrentFeed();
    liveFeed.trackURI = @"prior";
    liveFeed.labels = @[@"Wrong", @"Old Artist"];
    liveFeed.artwork = image(UIColor.redColor);
    track(@"current", SGLockArtworkOff, nil, @[lineOf(@"Hello", 0, 4000)]);
    nativeInfo(nil);
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setBool:YES forKey:SGKeyShaderPort];
    checkSurfaces();
    SGShaderPortSetPick(SGShaderPortSpotLockScreen, @"builtin:match");
    SGShaderPortSetPick(SGShaderPortSpotPlayer, @"builtin:prism");
    HARNESS_CHECK(SGShaderPortLockPick().builtInPrism);
    SGShaderPortSetPick(SGShaderPortSpotPlayer, nil);
    HARNESS_CHECK([SGShaderPortLockPick().identifier isEqual:@"builtin:lyrics"]);
    HARNESS_CHECK([SGShaderPortPickIdentifier(SGShaderPortSpotLockScreen) isEqual:@"builtin:match"]);
    SGShaderPortSetPick(SGShaderPortSpotLockScreen, @"builtin:prism");
    drainMain();
    HARNESS_CHECK(!finishMovie);
    harnessPlaying = YES;
    report();
    HARNESS_CHECK(finishMovie);
    harnessPlaying = NO;
    report();
    HARNESS_CHECK(!finishMovie);
    checkLockedPrism();
    // Model an imported shader that consumes track-specific feed inputs.
    SGShaderPortLockPick().builtInPrism = NO;
    state = harnessState(@"current", @"Song");
    nativeInfo(nil);
    report();
    HARNESS_CHECK([encoding.labels.firstObject isEqual:@"Song"] && [encoding.labels[1] isEqual:@"Artist"]);
    HARNESS_CHECK(!encoding.artwork && finishMovie);
    void (^stale)(NSURL *) = finishMovie;
    palette(@"current");
    HARNESS_CHECK(encoding.artwork == blue && encoding.color0);
    stale([cacheRoot URLByAppendingPathComponent:@"stale.mp4"]);
    publishMovie(@"current.mp4");
    HARNESS_CHECK(artwork() && [harnessSystem()[MPMediaItemPropertyArtist] isEqual:@"Artist"]);
    state = harnessState(@"intermediate", @"Song");
    report();
    HARNESS_CHECK(!artwork() && SGShaderPortLockOverride() && finishMovie);
    finishMovie(nil);
    HARNESS_CHECK(!SGShaderPortLockOverride());
    state = harnessState(@"current", @"Song");
    report();
    publishMovie(@"again.mp4");

    MPNowPlayingInfoCenter *center = MPNowPlayingInfoCenter.defaultCenter;
    center.nowPlayingInfo = @{MPMediaItemPropertyTitle:@"Next", MPMediaItemPropertyArtist:@"Artist",
        MPNowPlayingInfoPropertyElapsedPlaybackTime:@0, MPNowPlayingInfoPropertyPlaybackRate:@0};
    [defaults setBool:NO forKey:SGKeyShaderPort];
    SGShaderPortChanged();
    HARNESS_CHECK([harnessSystem()[MPMediaItemPropertyArtist] isEqual:@"Artist"] && !artwork());
    state = harnessState(@"next", @"Next");
    report();
    HARNESS_CHECK([harnessSystem()[MPMediaItemPropertyArtist] isEqual:@"Hello"]);

    [defaults setBool:YES forKey:SGKeyShaderPort];
    SGShaderPortChanged();
    drainMain();
    HARNESS_CHECK([encoding.labels.firstObject isEqual:@"Next"] && !encoding.artwork);
    publishMovie(@"empty.mp4");
    id initial = artwork();
    HARNESS_CHECK(initial);
    palette(@"next");
    HARNESS_CHECK(encoding.artwork == blue);
    publishMovie(@"with-cover.mp4");
    HARNESS_CHECK(artwork() && artwork() != initial);
    palette(@"next");
    HARNESS_CHECK(!finishMovie);
    SGPortShader *imported = SGShaderPortLockPick();
    imported.lockStyle = @{@"css":@"body{color:white;}", @"fonts":@[@"Space Mono"]};
    SGKaraokeLine *spoken = lineOf(@"First", 0, 10000);
    spoken.pronunciation = lineOf(@"Reading", 0, 10000);
    [defaults setBool:YES forKey:SGKeyLockScreenKeepWidgetCover];
    track(@"card", SGLockArtworkOff, nil, @[spoken, lineOf(@"Second", 10000, 20000)]);
    nativeInfo(blue);
    drainMain();
    id original = artwork();
    id widget = harnessSystem()[MPMediaItemPropertyArtwork];
    HARNESS_CHECK(original && widget && SGShaderPortLockOverride());
    NSNotificationCenter *notes = NSNotificationCenter.defaultCenter;
    harnessReading(SGRLyricsReadingSource, YES);
    [notes postNotificationName:NSUserDefaultsDidChangeNotification object:nil];
    HARNESS_AWAIT(artwork() && artwork() != original);
    id reading = artwork();
    NSData *lead = UIImagePNGRepresentation(preview(reading));
    harnessReading(SGRLyricsReadingSource, NO);
    [notes postNotificationName:SGLyricsReadingsDidChangeNotification object:@"card"];
    HARNESS_AWAIT(artwork() && artwork() != reading);
    HARNESS_CHECK(lead && ![lead isEqual:UIImagePNGRepresentation(preview(artwork()))] && !preview(reading));
    id under = artwork();
    NSUInteger attempts = harnessAutomaticTranslations;
    setAutomaticTranslation(YES);
    HARNESS_CHECK(harnessAutomaticTranslations == attempts + 1 && harnessMayTranslate && harnessMayTranslate());
    BOOL (^activeJob)(void) = harnessMayTranslate;
    setAutomaticTranslation(NO);
    HARNESS_CHECK(!activeJob() && harnessAutomaticTranslations == attempts + 1);
    harnessMayTranslate = nil;
    [defaults removeObjectForKey:SGRKeyLyricsAutoTranslation];
    harnessTranslations = @{@"en":@{@"First":@"Translated"}};
    HARNESS_CHECK(![defaults boolForKey:SGKeyLockScreenTranslation]);
    [notes postNotificationName:SGLyricsTranslationsDidChangeNotification object:nil];
    HARNESS_AWAIT([spoken.translation isEqual:@"Translated"] && artwork() != under);
    id translated = artwork();
    harnessTranslations = @{@"en":@{@"First":@"Saved"}};
    [notes postNotificationName:SGLyricsTranslationSavedNotification object:@"card" userInfo:@{@"language":@"en"}];
    HARNESS_AWAIT([spoken.translation isEqual:@"Saved"] && artwork() != translated);
    id saved = artwork();
    NSData *bright = UIImagePNGRepresentation(preview(saved));
    [defaults setBool:YES forKey:SGKeyLockScreenDimArtwork];
    HARNESS_AWAIT(artwork() && artwork() != saved);
    HARNESS_CHECK(!preview(saved) && ![bright isEqual:UIImagePNGRepresentation(preview(artwork()))]);
    HARNESS_CHECK(harnessSystem()[MPMediaItemPropertyArtwork] == widget && SGShaderPortLockOverride());
    harnessReading(SGRLyricsReadingNone, NO);
    harnessTranslations = nil;
    [defaults removeObjectForKey:SGKeyLockScreenDimArtwork];
    [defaults removeObjectForKey:SGKeyLockScreenKeepWidgetCover];
    drainMain();
    int64_t normal = cardDeadline;
    harnessRate = 2;
    [NSNotificationCenter.defaultCenter postNotificationName:SGPlayerSpeedDidChangeNotification object:nil];
    drainMain();
    HARNESS_CHECK(normal > 0 && cardDeadline == normal/2);
    id first = artwork();
    position = 10000;
    report();
    HARNESS_AWAIT(artwork() && artwork() != first && SGShaderPortLockOverride());
    HARNESS_CHECK(!preview(first) && !video(first));
    [notes postNotificationName:UIApplicationDidEnterBackgroundNotification object:nil];
    HARNESS_CHECK(preview(artwork()) && SGShaderPortNeedsLockLyrics());
    [notes postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    NSUInteger writes = makeFileCalls;
    SGShaderPortSetPick(SGShaderPortSpotLockScreen, @"builtin:lyrics");
    drainMain();
    id second = artwork();
    HARNESS_CHECK(second && SGShaderPortLockOverride());
    UIImage *still = preview(second);
    HARNESS_CHECK(still && preview(second) == still && makeFileCalls == writes);
    heldClip = @"card";
    clipEntered = dispatch_semaphore_create(0);
    clipRelease = dispatch_semaphore_create(0);
    Video request = objc_getAssociatedObject(second, &videoKey);
    __block BOOL cancelled = NO;
    request(CGSizeMake(24, 32), ^(NSURL *url) {
        HARNESS_CHECK(!url);
        dispatch_async(dispatch_get_main_queue(), ^{ cancelled = YES; });
    });
    HARNESS_AWAIT(!dispatch_semaphore_wait(clipEntered, DISPATCH_TIME_NOW));
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidEnterBackgroundNotification object:nil];
    position = 0;
    reportOnly();
    dispatch_semaphore_signal(clipRelease);
    HARNESS_AWAIT(cancelled);
    HARNESS_CHECK([stoppedLines containsObject:@"card"] && !clipGateTimedOut);
    id currentCard = artwork();
    HARNESS_CHECK(currentCard && currentCard != second && !preview(second) && !video(second));
    NSURL *movie = video(currentCard);
    NSUInteger encoded = encodedLines.count;
    HARNESS_CHECK(movie && [video(currentCard) isEqual:movie] && encodedLines.count == encoded);
    checkLockedLyrics();
    harnessPlaying = NO;
    harnessRate = 1;
    report();
    HARNESS_CHECK(!cardTimer || dispatch_source_testcancel(cardTimer));
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    [defaults setBool:NO forKey:SGKeyShaderPort];
    SGShaderPortChanged();
    HARNESS_CHECK(!video(currentCard) && [NSData dataWithContentsOfURL:movie].length);
    HARNESS_CHECK(!SGShaderPortNeedsLockLyrics() && !artwork() && [harnessSystem()[MPMediaItemPropertyArtist] isEqual:@"First"]);
    clearCloverPreferences();
    [NSFileManager.defaultManager removeItemAtURL:cacheRoot error:nil];
    NSLog(@"Delayed artwork during and after encoding, same-artist handoff and native lyric restoration passed");
}
