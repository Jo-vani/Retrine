// Production Logos control flow and follower; only sources, rendering and the OS boundary are stubs.
#import <MediaPlayer/MediaPlayer.h>
#import <objc/runtime.h>
#import <stdatomic.h>
#import <CommonCrypto/CommonDigest.h>
#import "Core/SGCore.h"
#import "Core/SGOptionalWork.h"
#import "artwork.h"
#import "Shared/Fonts/Fonts.h"
#import "../sha256-fixture.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "../album-covers/automatic-stills.h"
static NSString *const unavailableAlbum = @"spotify:album:0000000000000000000099";
NSDictionary *SGAlbumCoverChoice(NSString *uri, NSError **error) {
    return [uri isEqual:unavailableAlbum] ? @{@"kind":@"edition", @"id":@"42", @"storefront":@"us"} : nil;
}
static NSURL *harnessCropSource;
static NSURL *harnessCropOutput;
static BOOL harnessFailCrop;
static CGFloat harnessLastCropRatio;
NSURL *SGAlbumCoverCropURL(NSURL *master, CGFloat ratio) {
    if (harnessCropSource && [master isEqual:harnessCropSource]) return harnessCropOutput;
    return nil;
}
void SGAlbumCoverMakeCrop(NSURL *master, NSURL *crop, CGFloat ratio, void (^done)(NSURL *)) {
    if (!harnessCropSource || ![master isEqual:harnessCropSource]) {
        HARNESS_FAIL(@"unexpected custom cover crop");
        return;
    }
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        @synchronized (harnessCropSource) { harnessLastCropRatio = ratio; }
        done(harnessFailCrop ? nil : crop);
    });
}
#import "Shared/AnimatedArtwork/SGFluidClip.h"
#import "Shared/AnimatedArtwork/SGMotionClip.h"
#import "Shared/LockScreenLyrics/LockScreenLyrics.h"
#import "Shared/LockScreenLyrics/SGLyricsClip.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/NowPlayingExtras.h"
#import "Shared/Player/SGLastTrack.h"

typedef void (^Preview)(CGSize, void (^)(UIImage *));
typedef void (^Video)(CGSize, void (^)(NSURL *));
static char idKey, previewKey, videoKey;
static NSArray *supported;
static NSURL *cacheRoot;
static BOOL holdLyricsCleanup, cleanupGateTimedOut;
static dispatch_semaphore_t cleanupEntered, cleanupRelease;
static NSUInteger completedLyricsCleanups;
NSNotificationName const SGLyricsAIResultDidChangeNotification = @"spotifyglass.lyricsAIResultDidChange";
static CGSize lastCoverRequest;
static NSUInteger nativeAcquisitions;
static CGRect screenBounds(id self, SEL cmd) { return CGRectMake(0, 0, 32, 48); }

// Exercise the real metadata -> SGShownTrack -> URL loader -> decode boundary, not an
// SGShownTrackArtwork stub. Only the transport is controlled; no network leaves this process.
static NSMutableDictionary<NSString *, NSURLProtocol *> *coverRequests;
static NSUInteger coverLoads;
static NSMutableDictionary<NSString *, NSNumber *> *coverCompletions;
@interface CoverProtocol : NSURLProtocol
@end
@implementation CoverProtocol
+ (BOOL)canInitWithRequest:(NSURLRequest *)request { return [request.URL.host isEqual:@"cover.invalid"]; }
+ (NSURLRequest *)canonicalRequestForRequest:(NSURLRequest *)request { return request; }
- (void)startLoading {
    dispatch_async(dispatch_get_main_queue(), ^{
        coverLoads++;
        coverRequests[self.request.URL.absoluteString] = self;
    });
}
- (void)stopLoading {}
@end

// Keep Apple's real object and initializer, but retain the supplied handlers so tests can act as the OS.
static NSUInteger constructedArtworks;
static __weak MPMediaItemAnimatedArtwork *lastConstructedArtwork;
@interface MPMediaItemAnimatedArtwork (Harness)
- (instancetype)initHarnessWithArtworkID:(NSString *)name previewImageRequestHandler:(Preview)preview
        videoAssetFileURLRequestHandler:(Video)video;
@end
@implementation MPMediaItemAnimatedArtwork (Harness)
- (instancetype)initHarnessWithArtworkID:(NSString *)name previewImageRequestHandler:(Preview)preview
        videoAssetFileURLRequestHandler:(Video)video {
    self = [self initHarnessWithArtworkID:name previewImageRequestHandler:preview videoAssetFileURLRequestHandler:video];
    if (self) {
        objc_setAssociatedObject(self, &idKey, name, OBJC_ASSOCIATION_COPY_NONATOMIC);
        objc_setAssociatedObject(self, &previewKey, preview, OBJC_ASSOCIATION_COPY_NONATOMIC);
        objc_setAssociatedObject(self, &videoKey, video, OBJC_ASSOCIATION_COPY_NONATOMIC);
        @synchronized (cacheRoot) {
            constructedArtworks++;
            lastConstructedArtwork = self;
        }
    }
    return self;
}
@end

@interface NSFileManager (Harness)
- (NSArray *)harnessURLsForDirectory:(NSSearchPathDirectory)directory inDomains:(NSSearchPathDomainMask)domains;
- (BOOL)harnessRemoveItemAtURL:(NSURL *)url error:(NSError **)error;
@end
@implementation NSFileManager (Harness)
- (NSArray *)harnessURLsForDirectory:(NSSearchPathDirectory)directory inDomains:(NSSearchPathDomainMask)domains {
    if (directory == NSCachesDirectory) return @[cacheRoot];
    return [self harnessURLsForDirectory:directory inDomains:domains];
}
- (BOOL)harnessRemoveItemAtURL:(NSURL *)url error:(NSError **)error {
    BOOL lyrics = [url.path isEqual:[cacheRoot.path stringByAppendingPathComponent:@"Retrine/Lyrics"]];
    BOOL hold = NO;
    if (lyrics) {
        @synchronized (cacheRoot) {
            hold = holdLyricsCleanup;
            holdLyricsCleanup = NO;
        }
    }
    if (hold) {
        dispatch_semaphore_signal(cleanupEntered);
        BOOL timedOut = dispatch_semaphore_wait(cleanupRelease, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) != 0;
        @synchronized (cacheRoot) { cleanupGateTimedOut = timedOut; }
    }
    BOOL removed = [self harnessRemoveItemAtURL:url error:error];
    if (lyrics) {
        @synchronized (cacheRoot) { completedLyricsCleanups++; }
    }
    return removed;
}
@end

static NSArray *keys(id self, SEL cmd) { return supported ?: @[]; }
static void alreadyPlaying(void);
__attribute__((constructor)) static void artworkBoundary(void) {
    coverRequests = [NSMutableDictionary dictionary];
    [NSURLProtocol registerClass:CoverProtocol.class];
    coverCompletions = [NSMutableDictionary dictionary];
    // NSURLProtocol finishing the transport is not SGShownTrackArtwork finishing
    // decode. Its URLSession completion enqueues the decoded reply on main.
    Method load = class_getInstanceMethod(NSURLSession.sharedSession.class, @selector(dataTaskWithURL:completionHandler:));
    IMP loadIMP = method_getImplementation(load);
    method_setImplementation(load, imp_implementationWithBlock(^NSURLSessionDataTask *(NSURLSession *session, NSURL *url,
            void (^completion)(NSData *, NSURLResponse *, NSError *)) {
        if ([url.host isEqual:@"cover.invalid"]) {
            void (^consume)(NSData *, NSURLResponse *, NSError *) = completion;
            completion = ^(NSData *data, NSURLResponse *response, NSError *error) {
                consume(data, response, error);
                dispatch_async(dispatch_get_main_queue(), ^{
                    coverCompletions[url.absoluteString] = @([coverCompletions[url.absoluteString] unsignedIntegerValue] + 1);
                });
            };
        }
        return ((NSURLSessionDataTask *(*)(id, SEL, NSURL *, id))loadIMP)(session, @selector(dataTaskWithURL:completionHandler:), url, completion);
    }));
    char *path = strdup([[NSTemporaryDirectory() stringByAppendingPathComponent:@"retrine-artwork.XXXXXX"] fileSystemRepresentation]);
    if (!mkdtemp(path)) { perror("mkdtemp artwork cache"); exit(1); }
    cacheRoot = [NSURL fileURLWithPath:@(path) isDirectory:YES];
    free(path);
    method_exchangeImplementations(class_getInstanceMethod(NSFileManager.class, @selector(URLsForDirectory:inDomains:)),
                                   class_getInstanceMethod(NSFileManager.class, @selector(harnessURLsForDirectory:inDomains:)));
    method_exchangeImplementations(class_getInstanceMethod(NSFileManager.class, @selector(removeItemAtURL:error:)),
                                   class_getInstanceMethod(NSFileManager.class, @selector(harnessRemoveItemAtURL:error:)));
    class_replaceMethod(object_getClass(MPNowPlayingInfoCenter.class), @selector(supportedAnimatedArtworkKeys), (IMP)keys, "@@:");
    Method bounds = class_getInstanceMethod(UIScreen.class, @selector(nativeBounds));
    class_replaceMethod(UIScreen.class, @selector(nativeBounds), (IMP)screenBounds, method_getTypeEncoding(bounds));
    method_exchangeImplementations(class_getInstanceMethod(MPMediaItemAnimatedArtwork.class,
                                       @selector(initWithArtworkID:previewImageRequestHandler:videoAssetFileURLRequestHandler:)),
                                   class_getInstanceMethod(MPMediaItemAnimatedArtwork.class,
                                       @selector(initHarnessWithArtworkID:previewImageRequestHandler:videoAssetFileURLRequestHandler:)));
    alreadyPlaying();
}

static SGLockArtwork choice;
static NSHashTable *observers;
static SPTPlayerState *state;
static NSInteger position;
static NSUInteger lookups, currentLookups, aheadLookups, posters, diskJobs;
static NSURL *sourceFile, *aheadSourceFile;
static NSMutableArray *posterCallbacks;
static UIImage *red, *blue;
static BOOL harnessOptionalWorkAllowed = YES;
#ifndef HARNESS_USES_REAL_OPTIONAL_WORK
NSNotificationName const SGOptionalWorkPathChanged = @"spotifyglass.optional-work.pathChanged";
BOOL SGOptionalWorkMayRun(BOOL allowsExpensive) { return harnessOptionalWorkAllowed && SGEnabled(SGKeyLoadAhead); }
#endif
static void alreadyPlaying(void) {
    // This boundary constructor runs before LockScreenMotion's, with no observer replay.
    state = harnessState(@"spotify:track:already-playing", @"Song");
    choice = SGLockArtworkMotion;
    sourceFile = [cacheRoot URLByAppendingPathComponent:@"already-playing.mp4"];
}
// Hold one production background worker before it renders, without replacing the renderer or
// changing delivery order on main. Guard the gate and preparation counter across both threads.
static NSString *heldPicture;
static dispatch_semaphore_t renderEntered, renderRelease;
static NSUInteger backgroundPreparations;
static BOOL renderGateTimedOut;

static NSUInteger preparations(void) {
    @synchronized (cacheRoot) { return backgroundPreparations; }
}

// Pause the defaults poster after it sampled Off, or after its work was handed to main.
static _Thread_local BOOL stalePoster;
static BOOL readOnPoster;
static dispatch_semaphore_t sampledMode, resumePoster;
SGLockArtwork SGLockScreenArtwork(void) {
#if SG_CLOVER
    if (SGShaderPortLockOverride()) return SGLockArtworkOff;
#endif
    if (stalePoster) {
        if (!readOnPoster) {
            readOnPoster = YES;
            dispatch_semaphore_signal(sampledMode);
            dispatch_semaphore_wait(resumePoster, DISPATCH_TIME_FOREVER);
        }
        return SGLockArtworkOff; // this writer's sample before the main-queue enable
    }
    return choice;
}
CGFloat SGMotionPixels(void) { return 32; }
NSString *SGURIString(id uri) { return [uri isKindOfClass:NSString.class] ? uri : [uri absoluteString]; }
SPTPlayerState *SGPlayerState(void) { return state; }
NSInteger SGKaraokePositionMs(void) { return position; }
void harnessPosition(NSInteger value) { position = value; }
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) {
    if (!observers) observers = [NSHashTable weakObjectsHashTable];
    [observers addObject:observer];
}
extern BOOL harnessMotionSourcesOff;
NSArray *SGMotionSourceOrder(void) { return harnessMotionSourcesOff ? @[] : @[@"canvas"]; }
NSURL *SGMotionCanvasIn(NSDictionary *metadata) {
    NSString *url = [metadata isKindOfClass:NSDictionary.class] ? metadata[@"canvas.url"] : nil;
    return [url isKindOfClass:NSString.class] && url.length ? [NSURL URLWithString:url] : nil;
}
NSString *SGLocalFileCoverInURL(NSString *url) { return nil; }
BOOL SGMotionCanvasOutranks(NSArray *order, NSString *source) { return YES; }
static BOOL harnessHoldLookup;
static NSMutableArray<dispatch_block_t> *heldLookupCallbacks;
static void finishHeldLookup(void) {
    check(heldLookupCallbacks.count > 0, @"a controlled lookup callback is pending");
    if (!heldLookupCallbacks.count) return;
    dispatch_block_t complete = heldLookupCallbacks.firstObject;
    [heldLookupCallbacks removeObjectAtIndex:0];
    complete();
}
void SGMotionClipFor(NSString *uri, NSURL *canvas, NSString *artist, NSString *album,
                     CGFloat pixels, void (^done)(NSURL *, NSString *)) {
    lookups++;
    BOOL current = [uri isEqualToString:SGURIString(state.track.URI)];
    if (current) currentLookups++;
    else aheadLookups++;
    if (current && harnessHoldLookup) {
        if (!heldLookupCallbacks) heldLookupCallbacks = [NSMutableArray array];
        NSURL *captured = sourceFile;
        void (^copied)(NSURL *, NSString *) = [done copy];
        [heldLookupCallbacks addObject:^{ copied(captured, captured ? @"canvas" : nil); }];
        return;
    }
    NSURL *file = current ? sourceFile : aheadSourceFile;
    done(file, file ? @"canvas" : nil);
}
// The follower's ticketed lookup: the stub source answers at once, so the ticket has nothing to cancel.
SGMotionTicket *SGMotionRequestSongClip(NSString *uri, NSURL *canvas, NSString *artist, NSString *album, NSString *song,
                                   CGFloat pixels, void (^done)(NSURL *, NSString *)) {
    SGMotionClipFor(uri, canvas, artist, album, pixels, done);
    return [SGMotionTicket new];
}
SGMotionTicket *SGMotionRequestAlbumSongClip(NSString *uri, NSURL *canvas, NSString *artist, NSString *album, NSString *song,
                                           NSString *albumURI, CGFloat pixels, void (^done)(NSURL *, NSString *)) {
    if ([albumURI isEqual:unavailableAlbum]) { done(nil, SGAlbumCoverSource); return [SGMotionTicket new]; }
    return SGMotionRequestSongClip(uri, canvas, artist, album, song, pixels, done);
}
// Shared/Player/PlayerState.x's first future track, other than the one playing.
SPTPlayerTrack *SGPlayerUpNextIn(SPTPlayerState *state) {
    id future = [state respondsToSelector:@selector(future)] ? state.future : nil;
    id next = [future isKindOfClass:NSArray.class] ? [future firstObject] : nil;
    if (![next isKindOfClass:objc_getClass("SPTPlayerTrack")]) return nil;
    NSString *uri = SGURIString([next URI]);
    return uri.length && ![uri isEqualToString:SGURIString(state.track.URI)] ? next : nil;
}
void SGMotionPoster(NSURL *file, void (^done)(UIImage *)) {
    posters++;
    if (!posterCallbacks) posterCallbacks = [NSMutableArray array];
    [posterCallbacks addObject:[done copy]];
}
NSURL *SGMotionMadeFile(NSString *key) {
    dispatch_semaphore_t entered = nil, release = nil;
    @synchronized (cacheRoot) {
        if ([key hasPrefix:@"background\n"]) backgroundPreparations++;
        if (heldPicture && [key hasPrefix:[NSString stringWithFormat:@"background\n%@\n", heldPicture]]) {
            entered = renderEntered;
            release = renderRelease;
            heldPicture = nil;
        }
    }
    if (entered) {
        dispatch_semaphore_signal(entered);
        BOOL timedOut = dispatch_semaphore_wait(release, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) != 0;
        @synchronized (cacheRoot) { renderGateTimedOut = timedOut; }
    }
    NSData *data = [key dataUsingEncoding:NSUTF8StringEncoding];
    unsigned char hash[CC_SHA1_DIGEST_LENGTH];
    CC_SHA1(data.bytes, (CC_LONG)data.length, hash);
    NSMutableString *name = [NSMutableString string];
    for (NSUInteger i = 0; i < sizeof(hash); i++) [name appendFormat:@"%02x", hash[i]];
    return [cacheRoot URLByAppendingPathComponent:[name stringByAppendingPathExtension:@"mp4"]];
}

NSURL *SGMotionCardFile(NSString *key) {
    return SGMotionMadeFile([@"card\n" stringByAppendingString:key]);
}

static UIImage *image(UIColor *color) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1;
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(24, 32) format:format] imageWithActions:^(UIGraphicsImageRendererContext *c) {
        [color setFill];
        UIRectFill(CGRectMake(0, 0, 24, 32));
    }];
}
@interface HarnessHeldPosterImage : UIImage
@property (nonatomic) dispatch_semaphore_t entered;
@property (nonatomic) dispatch_semaphore_t resume;
@property (nonatomic) BOOL timedOut;
@end
@implementation HarnessHeldPosterImage
- (void)drawInRect:(CGRect)rect {
    if (self.entered) dispatch_semaphore_signal(self.entered);
    if (self.resume) {
        self.timedOut = dispatch_semaphore_wait(self.resume,
            dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) != 0;
    }
    [super drawInRect:rect];
}
@end
static NSUInteger makeFileCalls;
static dispatch_queue_t store;
void SGMotionMakeFile(NSURL *file, BOOL warm, BOOL (^write)(NSURL *), void (^done)(BOOL)) {
    @synchronized (cacheRoot) { makeFileCalls++; }
    static dispatch_once_t once;
    dispatch_once(&once, ^{ store = dispatch_queue_create("harness.motion.store", DISPATCH_QUEUE_SERIAL); });
    dispatch_async(store, ^{
        NSFileManager *fm = NSFileManager.defaultManager;
        NSURL *stage = [file URLByAppendingPathExtension:@"stage"];
        done([fm fileExistsAtPath:file.path] || (write(stage) && [fm moveItemAtURL:stage toURL:file error:nil]));
    });
}
SGAppFont SGAppFontDrawn(void) { return SGAppFontSystem; }
NSString *SGAppFontFamilyDrawn(void) { return nil; }
NSString *SGAppFontImportRevisionDrawn(void) { return nil; }
CGSize SGLyricsClipSize(CGFloat pixels) { return CGSizeMake(24, 32); }
CGImageRef SGLyricsClipBackdrop(CGImageRef cover, CGSize size) {
    return CGImageRetain(cover ?: blue.CGImage);
}
CGImageRef harnessPublicationFrame(NSString *, CGImageRef);
CGImageRef SGLyricsClipFrameWithFont(CGImageRef backdrop, CGImageRef cover, NSString *previous, NSString *line,
                                       NSString *translation, NSString *next, CGSize size, SGLyricsClipStyle style, SGLyricsClipLayout layout, SGLyricsClipTextSize textSize, SGLyricsClipFont face) {
    return harnessPublicationFrame(line, backdrop);
}
CGImageRef SGLyricsClipDimmedArtwork(CGImageRef cover, CGSize size) {
    return CGImageRetain(cover ?: blue.CGImage);
}
NSString *SGLyricsClipLookWithFont(NSURL *motion, SGLyricsClipStyle style, SGLyricsClipLayout layout, BOOL dimmed, SGLyricsClipTextSize textSize, SGLyricsClipFont face) {
    return [NSString stringWithFormat:@"style%ldl%ldz%ld%@%@", (long)style, (long)layout, (long)textSize, dimmed ? @"d" : @"", motion ? motion.lastPathComponent : @""];
}
static BOOL writeFrame(NSURL *file, CGImageRef frame) {
    NSData *data = UIImagePNGRepresentation([UIImage imageWithCGImage:frame]);
    return [data writeToURL:file atomically:YES];
}
static NSMutableArray<NSString *> *encodedLines, *stoppedLines;
static NSMutableDictionary<NSString *, NSString *> *encodedTranslations;
static NSString *heldClip;
static dispatch_semaphore_t clipEntered, clipRelease;
static dispatch_semaphore_t clipTurnDone;
static _Thread_local BOOL markNextClipTurn;
static BOOL clipGateTimedOut;
// NO, as the real writers return, when `current` says no more once the clip is under way: they ask it each frame.
static BOOL recordClip(NSURL *file, NSString *line, NSString *translation, BOOL (^current)(void)) {
    BOOL hold;
    @synchronized (cacheRoot) {
        if (!encodedLines) encodedLines = [NSMutableArray array];
        if (!encodedTranslations) encodedTranslations = [NSMutableDictionary dictionary];
        [encodedLines addObject:line ?: @""];
        encodedTranslations[file.path] = translation ?: @"";
        hold = [line isEqual:heldClip];
        if (hold) heldClip = nil;
    }
    if (hold) {
        dispatch_semaphore_signal(clipEntered);
        clipGateTimedOut = dispatch_semaphore_wait(clipRelease, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) != 0;
        markNextClipTurn = clipTurnDone != nil;
    }
    if (current && !current()) {
        @synchronized (cacheRoot) {
            if (!stoppedLines) stoppedLines = [NSMutableArray array];
            [stoppedLines addObject:line ?: @""];
        }
        return NO;
    }
    return YES;
}
BOOL SGLyricsClipWriteWithFont(NSURL *file, CGImageRef backdrop, CGImageRef cover, NSString *previous, NSString *line,
                                 NSString *translation, NSString *next, CGSize size, SGLyricsClipStyle style,
                                 SGLyricsClipLayout layout, SGLyricsClipTextSize textSize, SGLyricsClipFont face, BOOL (^current)(void)) {
    @synchronized (cacheRoot) { diskJobs++; }
    return recordClip(file, line, translation, current) && writeFrame(file, backdrop);
}
BOOL SGLyricsClipWriteOverMotionWithFont(NSURL *file, NSURL *motion, NSString *previous, NSString *line, NSString *translation,
                                 NSString *next, double from, double seconds, SGLyricsClipLayout layout, SGLyricsClipTextSize textSize, SGLyricsClipFont face, BOOL (^current)(void)) {
    @synchronized (cacheRoot) { diskJobs++; }
    return recordClip(file, line, translation, current) && writeFrame(file, blue.CGImage);
}
static NSString *lastMotionPreview;
static dispatch_semaphore_t previewEntered, previewRelease;
static BOOL previewTimedOut;
CGImageRef SGLyricsClipMotionFrameWithFont(NSURL *motion, NSString *previous, NSString *line, NSString *translation,
                                   NSString *next, double from, double seconds, SGLyricsClipLayout layout, SGLyricsClipTextSize textSize, SGLyricsClipFont face) {
    @synchronized (cacheRoot) { lastMotionPreview = line ?: @""; }
    if ([line isEqual:@"Held seek"] && !NSThread.isMainThread) {
        dispatch_semaphore_signal(previewEntered);
        previewTimedOut = dispatch_semaphore_wait(previewRelease, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) != 0;
    }
    return CGImageRetain(blue.CGImage);
}
static BOOL harnessFailShape;
static CGFloat harnessLastShapeRatio;
BOOL SGMotionClipShapeWithProgress(NSURL *file, CGFloat ratio, NSURL *out, NSProgress *progress) {
    if (progress.cancelled) return NO;
    return SGMotionClipShape(file, ratio, out);
}
BOOL SGMotionClipShape(NSURL *file, CGFloat ratio, NSURL *out) {
    @synchronized (cacheRoot) {
        diskJobs++;
        harnessLastShapeRatio = ratio;
        if (harnessFailShape) return NO;
    }
    return writeFrame(out, blue.CGImage);
}
static dispatch_semaphore_t fluidWriteEntered, fluidWriteRelease;
static BOOL holdFluidWrite, fluidWriteGateTimedOut, fluidWriteCancelled;

CGSize SGFluidClipSize(CGFloat pixels) { return SGLyricsClipSize(MIN(pixels, SGFluidClipMaxWidthPixels)); }
CGImageRef SGFluidClipFrame(CGImageRef cover, CGSize size) { return CGImageRetain(cover); }
BOOL SGFluidClipWrite(NSURL *file, CGImageRef cover, CGSize size, BOOL (^current)(void)) {
    BOOL hold;
    @synchronized (cacheRoot) {
        diskJobs++;
        hold = holdFluidWrite;
        if (hold) holdFluidWrite = NO;
    }
    if (hold) {
        dispatch_semaphore_signal(fluidWriteEntered);
        fluidWriteGateTimedOut = dispatch_semaphore_wait(fluidWriteRelease, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) != 0;
    }
    if (current && !current()) {
        @synchronized (cacheRoot) { fluidWriteCancelled = YES; }
        return NO;
    }
    return writeFrame(file, cover);
}

// PlayerState.publish sends this callback on every accepted report, even when
// its URI/context/playback key is unchanged and it suppresses DidChange.
__weak id<SGPlayerStateObserver> harnessFirstReportObserver;
static void reportSnapshot(SPTPlayerState *snapshot) {
    [harnessFirstReportObserver playerStateDidReport:snapshot];
    for (id<SGPlayerStateObserver> observer in observers.allObjects) {
        if ([observer respondsToSelector:@selector(playerStateDidReport:)]) [observer playerStateDidReport:snapshot];
    }
}
static void reportOnly(void) { reportSnapshot(state); }
void harnessAcceptState(SPTPlayerState *snapshot) {
    state = snapshot;
    reportSnapshot(snapshot);
}
void harnessReport(NSString *uri, NSString *title) {
    harnessReportState(SGPlayerInstance(), harnessState(uri, title));
}
// Other lifecycle cases explicitly force a change (including simulated lyric seeks).
static void report(void) {
    reportOnly();
    for (id<SGPlayerStateObserver> observer in observers.allObjects) [observer playerStateDidChange:state];
}
static void choose(SGLockArtwork value) {
    choice = value;
    [NSNotificationCenter.defaultCenter postNotificationName:NSUserDefaultsDidChangeNotification object:nil];
    drainMain();
}
static void track(NSString *uri, SGLockArtwork mode, NSURL *file, NSArray *lines) {
    choose(SGLockArtworkOff);
    sourceFile = file;
    state = harnessState(uri, @"Song");
    position = 0;
    harnessLines(lines);
    report();
    choose(mode);
}
static void nativeArtworkInfo(MPMediaItemArtwork *cover) {
    NSMutableDictionary *info = [@{MPMediaItemPropertyTitle: @"Song", MPMediaItemPropertyArtist: @"Artist",
        MPNowPlayingInfoPropertyElapsedPlaybackTime: @0, MPNowPlayingInfoPropertyPlaybackRate: @0} mutableCopy];
    if (cover) info[MPMediaItemPropertyArtwork] = cover;
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = info;
}
static void nativeInfo(UIImage *cover) {
    // MediaPlayer clamps requests to these bounds; model a full-resolution source.
    nativeArtworkInfo(cover ? [[MPMediaItemArtwork alloc] initWithBoundsSize:CGSizeMake(2048, 2048)
        requestHandler:^UIImage *(CGSize size) { nativeAcquisitions++; lastCoverRequest = size; return cover; }] : nil);
}
static id artwork(void) { return harnessSystem()[MPNowPlayingInfoProperty3x4AnimatedArtwork]; }
static id artwork1x1(void) { return harnessSystem()[MPNowPlayingInfoProperty1x1AnimatedArtwork]; }
static NSString *name(id art) { return objc_getAssociatedObject(art, &idKey); }
static void finishPosterWith(UIImage *poster) {
    check(posterCallbacks.count > 0, @"a controlled poster callback is pending");
    if (!posterCallbacks.count) return;
    void (^done)(UIImage *) = posterCallbacks.firstObject;
    [posterCallbacks removeObjectAtIndex:0];
    done(poster);
}
static void finishPoster(void) { finishPosterWith(blue); }
#if SG_CLOVER
#import "Shared/ShaderPort/SGShaderPort.h"
static UIView *lyricsField;
static UIView *SGRPlayerField(void) { return lyricsField; }
static BOOL SGRPlayerStillOn(void) { return NO; }
static BOOL SGRPlayerIsVisible(void) { return YES; }
static BOOL seen(UIView *field) { return field == lyricsField; }
static BOOL sg_inactive;
static BOOL SGRPlayerLandscapeCovers(UIWindow *window) { return NO; }
static BOOL SGRSceneBackgrounded(UIWindow *window) { return NO; }
#include "player-motion-visible.inc"

void checkLyricsMotionDemand(UIView *field, dispatch_block_t removeBackdrop) {
    extern BOOL harnessPlaying;
    extern NSArray *harnessFutureTracks;
    extern SPTPlayerTrack *harnessTrack(NSString *uri, NSString *title);
    lyricsField = field;
    SGRPlayerMotionCoverReplaced(YES);
    harnessPlaying = YES;
    harnessFutureTracks = @[harnessTrack(@"spotify:track:lyrics-next", @"Lyrics next")];
    SGMotionFollower *player = [[SGMotionFollower alloc] initWithBegin:^BOOL(NSString *uri, SPTPlayerState *song) {
        return consumerVisible();
    } found:^(NSString *uri, NSURL *url) {}];
    NSUInteger current = currentLookups, next = aheadLookups;
    [player restart];
    [player refreshAhead];
    HARNESS_CHECK(currentLookups == current && aheadLookups == next);
    id observer = [NSNotificationCenter.defaultCenter addObserverForName:SGShaderPortMotionChanged object:field queue:nil
        usingBlock:^(NSNotification *note) { [player restart]; }];
    SGRPlayerMotionCoverReplaced(YES);
    [player refreshAhead];
    HARNESS_CHECK(currentLookups == current && aheadLookups == next);
    SGRPlayerMotionCoverReplaced(NO);
    HARNESS_CHECK(currentLookups == current + 1 && aheadLookups == next + 1);
    SGRPlayerMotionCoverReplaced(YES);
    removeBackdrop();
    [NSNotificationCenter.defaultCenter removeObserver:observer];
    HARNESS_CHECK(currentLookups == current + 2 && aheadLookups == next + 2);
    SGRPlayerMotionCoverReplaced(NO);
    lyricsField = nil;
    harnessPlaying = NO;
    harnessFutureTracks = nil;
    NSLog(@"Overlay: current/ahead 0/0 while covered, +1/+1 on sleeve restoration and +1/+1 on backdrop release");
}

static void checkLockMotionCoverage(void) {
    extern BOOL harnessPlaying;
    extern NSArray *harnessFutureTracks;
    extern SPTPlayerTrack *harnessTrack(NSString *uri, NSString *title);
    harnessPlaying = YES;
    harnessFutureTracks = @[harnessTrack(@"spotify:track:before", @"Before")];
    NSURL *file = [cacheRoot URLByAppendingPathComponent:@"covered.mp4"];
    track(@"spotify:track:visible", SGLockArtworkMotion, file, @[]);
    nativeInfo(blue);
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1;
    UIImage *tall = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(18, 32) format:format]
        imageWithActions:^(UIGraphicsImageRendererContext *c) { [blue drawAtPoint:CGPointZero]; }];
    finishPosterWith(tall);
    id old = artwork();
    HARNESS_CHECK(old);
    NSUInteger current = currentLookups, next = aheadLookups;
    NSUInteger writes = makeFileCalls;
    SGShaderPortSetLockOverride(YES);
    Video retired = objc_getAssociatedObject(old, &videoKey);
    __block BOOL replied = NO;
    retired(CGSizeMake(24,32), ^(NSURL *url) { HARNESS_CHECK(!url); replied = YES; });
    HARNESS_CHECK(replied && !artwork());
    state = harnessState(@"spotify:track:under-shader", @"Song");
    harnessFutureTracks = @[harnessTrack(@"spotify:track:after", @"After")];
    report();
    SGLockMotionNoteDemand();
    drainMain();
    HARNESS_CHECK(currentLookups == current && aheadLookups == next && makeFileCalls == writes && !posterCallbacks.count);
    SGShaderPortSetLockOverride(NO);
    HARNESS_CHECK(currentLookups == current + 1 && posterCallbacks.count);
    finishPoster();
    HARNESS_CHECK(artwork() && artwork() != old);
    SGLockMotionNoteDemand();
    HARNESS_AWAIT(aheadLookups == next + 1);
    harnessFutureTracks = nil;
    harnessPlaying = NO;
    choose(SGLockArtworkOff);
    NSLog(@"Lock shader: suppressed current, ahead and crop; restored current and next on demand");
}
#import "../shader-port/lock.inc"
#endif
#define await HarnessRunUntil
static NSString *coverURL(NSString *key) {
    return [@"https://cover.invalid/" stringByAppendingString:key];
}
static void coverMetadata(NSString *key) {
    harnessMetadata(key ? @{@"image_xlarge_url": coverURL(key)} : @{});
    // Only metadata changed: production does not deliver DidChange, and there
    // need not be a native now-playing notification to wake the paused lyrics.
    reportOnly();
}
static void finishCover(NSString *key, UIImage *image) {
    NSString *url = coverURL(key);
    check(await(^BOOL { return coverRequests[url] != nil; }), @"metadata artwork reaches the real URL loader");
    NSURLProtocol *request = coverRequests[url];
    if (!request) return;
    NSUInteger before = [coverCompletions[url] unsignedIntegerValue];
    [coverRequests removeObjectForKey:url];
    NSHTTPURLResponse *response = [[NSHTTPURLResponse alloc] initWithURL:request.request.URL
        statusCode:image ? 200 : 404 HTTPVersion:@"HTTP/1.1" headerFields:nil];
    [request.client URLProtocol:request didReceiveResponse:response cacheStoragePolicy:NSURLCacheStorageNotAllowed];
    if (image) [request.client URLProtocol:request didLoadData:UIImagePNGRepresentation(image)];
    [request.client URLProtocolDidFinishLoading:request];
    if (!await(^BOOL { return [coverCompletions[url] unsignedIntegerValue] > before; }))
        HARNESS_FAIL(@"URLSession did not finish delivering cover %@", key);
}
static UIImage *preview(id art) {
    Preview block = objc_getAssociatedObject(art, &previewKey);
    __block UIImage *result;
    __block BOOL done = NO;
    if (block) block(CGSizeMake(24, 32), ^(UIImage *value) {
        dispatch_async(dispatch_get_main_queue(), ^{ result = value; done = YES; });
    });
    check(await(^BOOL { return done; }), @"preview request completes");
    return result;
}
static NSURL *video(id art) {
    Video block = objc_getAssociatedObject(art, &videoKey);
    __block NSURL *result;
    __block BOOL done = NO;
    if (block) block(CGSizeMake(24, 32), ^(NSURL *value) {
        dispatch_async(dispatch_get_main_queue(), ^{ result = value; done = YES; });
    });
    check(await(^BOOL { return done; }), @"video request completes");
    return result;
}
// PNG encoders can attach different scale/color metadata to the same pixels. The stand-ins are solid
// colors, so compare their decoded center in one fixed RGB space, not their container bytes.
static uint32_t pixel(UIImage *image) {
    uint32_t value = 0;
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(&value, 1, 1, 8, 4, space,
                                                 kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGContextDrawImage(context, CGRectMake(0, 0, 1, 1), image.CGImage);
    CGContextRelease(context);
    CGColorSpaceRelease(space);
    return value;
}
static BOOL sameImage(UIImage *a, UIImage *b) { return a.CGImage && b.CGImage && pixel(a) == pixel(b); }

static void background(NSDictionary *values) {
    NSMutableDictionary *domain = [NSMutableDictionary dictionary];
    for (NSString *key in values) domain[[@"spotifyglass.lockscreen.background." stringByAppendingString:key]] = values[key];
    [NSUserDefaults.standardUserDefaults setVolatileDomain:domain forName:NSArgumentDomain];
    [NSNotificationCenter.defaultCenter postNotificationName:NSUserDefaultsDidChangeNotification object:nil];
}

extern void harnessEvictPreviews(void);
#include "publication-check.inc"

NSNotificationName const SGPlayerSpeedDidChangeNotification = @"spotifyglass.player.speedChanged";
int64_t harnessArtDelay;
int64_t harnessArtDue;
__weak dispatch_source_t harnessArmedArt;
CFAbsoluteTime harnessExtrasNow;
static _Thread_local BOOL countingPoster;
static NSUInteger posterHandoffs;
void HarnessArtDispatch(dispatch_queue_t queue, dispatch_block_t block) {
    if (countingPoster && queue == dispatch_get_main_queue()) posterHandoffs++;
    dispatch_async(queue, block);
    if (markNextClipTurn) {
        markNextClipTurn = NO;
        dispatch_async(queue, ^{ dispatch_semaphore_signal(clipTurnDone); });
    }
}
extern void harnessAfterClipRequests(dispatch_block_t marker);
extern int64_t harnessRowDelay;
extern BOOL harnessPlaying;
extern double harnessRate;
NSUInteger harnessRowFires, harnessArtFires;
extern BOOL HarnessRowArmed(void);
static BOOL synchronousMotionPreview(void) {
    Preview request = objc_getAssociatedObject(artwork(), &previewKey);
    __block BOOL ready = NO;
    if (request) request(CGSizeMake(24, 32), ^(UIImage *frame) {
        if (NSThread.isMainThread) ready = sameImage(frame, blue);
    });
    return ready;
}

static void movingPreviewChecks(NSURL *file) {
    choose(SGLockArtworkOff);
    nativeInfo(red);
    id native = harnessSystem()[MPMediaItemPropertyArtwork];
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    NSDictionary *original = [prefs volatileDomainForName:NSArgumentDomain];
    [prefs setVolatileDomain:@{SGKeyLockScreenKeepWidgetCover: @YES} forName:NSArgumentDomain];
    harnessPlaying = YES;
    harnessExtrasNow += 30;
    track(@"motion-widget", SGLockArtworkMotionLyrics, file,
          @[lineOf(@"Start", 0, 9000), lineOf(@"Advance", 10000, 19000), lineOf(@"Following", 50000, 59000),
            lineOf(@"Skipped", 60000, 69000), lineOf(@"Held seek", 70000, 79000), lineOf(@"Latest", 80000, 89000)]);
    HARNESS_AWAIT([name(artwork()) containsString:file.lastPathComponent]);
    harnessEvictPreviews();
    @synchronized (cacheRoot) { lastMotionPreview = nil; }
    id start = artwork();
    position = 10000;
    report();
    harnessEvictPreviews();
    check(artwork() != start && !lastMotionPreview, @"without preview demand a line publishes immediately without drawing");
    position = 0;
    report();
    check(sameImage(preview(artwork()), blue), @"the Lock Screen starts following motion previews");
    harnessEvictPreviews();
    start = artwork();
    position = 10000;
    report();
    check(artwork() != start && synchronousMotionPreview() && harnessSystem()[MPMediaItemPropertyArtwork] == native,
          @"the next line answers synchronously after eviction without changing the widget cover");
    harnessEvictPreviews();
    id advance = artwork();
    position = 24000;
    report();
    check(artwork() != advance && synchronousMotionPreview() && harnessSystem()[MPMediaItemPropertyArtwork] == native,
          @"a prefetched lyric break answers synchronously after eviction with native widget identity");
    harnessEvictPreviews();
    check(synchronousMotionPreview(), @"the active rest preview survives cache eviction");

    id rest = artwork();
    harnessExtrasNow += 22;
    harnessEvictPreviews();
    position = 46000;
    report();
    check(artwork() != rest && [name(artwork()) isEqual:name(advance)] && synchronousMotionPreview(),
          @"the previous line resumes synchronously after a long break outlasts preview demand");
    harnessEvictPreviews();
    position = 50000;
    report();
    id outgoing = artwork();
    check(outgoing != rest && ![name(outgoing) isEqual:name(advance)] && synchronousMotionPreview(),
          @"resuming the previous line primes the following line for synchronous delivery");

    NSURL *cached = video(outgoing);
    Video ask = objc_getAssociatedObject(outgoing, &videoKey);
    __block NSUInteger completions = 0, expiredURLs = 0;
    void (^delivered)(NSURL *) = ^(NSURL *url) {
        dispatch_async(dispatch_get_main_queue(), ^{ completions++; if (url) expiredURLs++; });
    };
    // Queue a cache-hit delivery on main, then force the second request through the encoder.
    ask(CGSizeMake(24, 32), delivered);
    check(cached && [NSFileManager.defaultManager removeItemAtURL:cached error:nil], @"evict the outgoing clip after its cache hit");
    clipEntered = dispatch_semaphore_create(0);
    clipRelease = dispatch_semaphore_create(0);
    @synchronized (cacheRoot) {
        [stoppedLines removeAllObjects];
        heldClip = @"Following";
    }
    ask(CGSizeMake(24, 32), delivered);
    check(dispatch_semaphore_wait(clipEntered, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          @"the outgoing clip is encoding before the seek");
    previewEntered = dispatch_semaphore_create(0);
    previewRelease = dispatch_semaphore_create(0);
    startForwardedCapture();
    position = 70000;
    report();
    check(dispatch_semaphore_wait(previewEntered, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0 &&
          artwork() == outgoing, @"the outgoing animation stays live while a cold seek renders off main");
    dispatch_semaphore_signal(clipRelease);
    HARNESS_AWAIT(completions == 2);
    @synchronized (cacheRoot) {
        check(!clipGateTimedOut && [stoppedLines containsObject:@"Following"] && !expiredURLs && artwork() == outgoing,
              @"the held handoff cancels the outgoing encode and rejects both it and the queued cache hit");
    }
    position = 80000;
    report();
    check(artwork() == outgoing, @"a newer cold seek also waits for its preview");
    dispatch_semaphore_signal(previewRelease);
    HARNESS_AWAIT(artwork() != outgoing);
    id latest = artwork();
    BOOL stale = NO;
    for (NSDictionary *info in snapshotForwarded()) {
        id offer = info[MPNowPlayingInfoProperty3x4AnimatedArtwork];
        if (offer != outgoing && offer != latest) stale = YES;
    }
    stopForwardedCapture();
    check(!previewTimedOut && !stale && synchronousMotionPreview() && harnessSystem()[MPMediaItemPropertyArtwork] == native,
          @"only the latest seek publishes and its preview is immediately available");
    choose(SGLockArtworkOff);
    [prefs setVolatileDomain:original forName:NSArgumentDomain];
    harnessPlaying = NO;
}
static void failedLookup(void) {
    extern BOOL harnessLookupFailed;
    extern void (^harnessLyricsRequested)(NSString *);
    extern NSNotificationName const SGKaraokeLookupReadyNotification;
    // Model the keeper's admitted network starts separately from its callers.
    __block BOOL eligible = NO;
    __block NSUInteger starts = 0;
    harnessLyricsRequested = ^(NSString *trackID) {
        if (eligible && [trackID isEqual:@"lookup"]) { starts++; eligible = NO; }
    };
    harnessPlaying = YES;
    harnessLookupFailed = YES;
    track(@"lookup", SGLockArtworkLyrics, nil, nil);
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = @{MPMediaItemPropertyTitle:@"Song",
        MPMediaItemPropertyArtist:@"Artist", MPNowPlayingInfoPropertyElapsedPlaybackTime:@0, MPNowPlayingInfoPropertyPlaybackRate:@1};
    drainMain();
    NSUInteger row = harnessRowFires, art = harnessArtFires, sets = harnessSets();
    check(!HarnessRowArmed() && (!harnessArmedArt || dispatch_source_testcancel(harnessArmedArt)) &&
          harnessRowFires == row && harnessArtFires == art, @"failed lookup: neither reader fires again");
    check(starts == 0 && harnessSets() == sets, @"failed lookup: no network starts or metadata setters");
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    eligible = YES;
    [center postNotificationName:SGKaraokeLookupReadyNotification object:@"lookup"];
    check(starts == 1, @"headers arriving wake a reader and admit one lookup");
    [center postNotificationName:SGKaraokeLinesKeptNotification object:@"lookup"]; // still no sheet; budget spent
    harnessPlaying = NO; reportOnly();
    harnessPlaying = YES; reportOnly();
    sets = harnessSets();
    drainMain();
    check(!HarnessRowArmed() && (!harnessArmedArt || dispatch_source_testcancel(harnessArmedArt)) &&
          harnessRowFires == row && harnessArtFires == art && starts == 1 && harnessSets() == sets,
          @"pause/resume with exhausted retries does not restart a display clock, request or setter");
    eligible = YES;
    [center postNotificationName:SGKaraokeLookupReadyNotification object:@"lookup"];
    harnessLookupFailed = NO;
    harnessLines(@[lineOf(@"Recovered", 0, 20000)]);
    [center postNotificationName:SGKaraokeLinesKeptNotification object:@"lookup"];
    check(starts == 2 && artwork() && (!getenv("LSL") || [harnessSystem()[MPMediaItemPropertyArtist] isEqual:@"Recovered"]),
          @"renewal and lookup completion publish the current line and artwork without waiting for a timer");
    harnessLyricsRequested = nil;
    harnessPlaying = NO;
    choose(SGLockArtworkOff);
}
static void playerDeadlines(void) {
    harnessPlaying = YES;
    // Artwork also wakes at the current line's sung end and 4 s before the next.
    track(@"clock-report", SGLockArtworkLyrics, nil, @[lineOf(@"first", 0, 24000), lineOf(@"second", 24000, 40000)]);
    harnessExtrasNow = 1000;
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = @{MPMediaItemPropertyTitle:@"Song",
        MPMediaItemPropertyArtist:@"Artist", MPNowPlayingInfoPropertyElapsedPlaybackTime:@0, MPNowPlayingInfoPropertyPlaybackRate:@1};
    harnessRate = 2;
    [NSNotificationCenter.defaultCenter postNotificationName:SGPlayerSpeedDidChangeNotification object:nil];
    check([harnessSystem()[MPNowPlayingInfoPropertyPlaybackRate] doubleValue] == 2,
          @"a speed edit updates the system bar before any metadata change");
    NSUInteger rateSets = harnessSets();
    [NSNotificationCenter.defaultCenter postNotificationName:SGPlayerSpeedDidChangeNotification object:nil];
    check(harnessSets() == rateSets, @"an unchanged rate does not republish the system bar");
    if (getenv("LSL")) check(harnessRowDelay == (int64_t)(12.0005 * NSEC_PER_SEC), @"speed alone halves the row deadline");
    check(harnessArtDelay == (int64_t)(10.0005 * NSEC_PER_SEC), @"speed alone halves the artwork deadline");
    harnessExtrasNow += 2;
    position = 4000;
    SGNowPlayingSetExtras(@"late-cover", @{@"late": @YES}, @"Song");
    NSDictionary *resent = harnessSystem();
    check([resent[@"late"] boolValue] && [resent[MPNowPlayingInfoPropertyPlaybackRate] doubleValue] == 2 &&
          [resent[MPNowPlayingInfoPropertyElapsedPlaybackTime] doubleValue] == 4,
          @"metadata resend after two seconds at 2x publishes position four and rate two");
    if (getenv("LSL")) check(harnessRowDelay == (int64_t)(10.0005 * NSEC_PER_SEC),
                              @"resent metadata preserves the row deadline at wall second twelve");
    check(harnessArmedArt && !dispatch_source_testcancel(harnessArmedArt) &&
          harnessArtDue - (int64_t)(harnessExtrasNow * NSEC_PER_SEC) == (int64_t)(8.0005 * NSEC_PER_SEC),
          @"the artwork's armed 2x one-shot has eight seconds left after the resend");
    SGNowPlayingSetExtras(@"late-cover", nil, nil);
    harnessExtrasNow = 0;
    position = 0;
    reportOnly(); // settle the rate, so the next report changes only position
    position = 250; // position-only report; smaller than the old artwork drift threshold
    reportOnly();
    if (getenv("LSL")) check(harnessRowDelay == (int64_t)(11.8755 * NSEC_PER_SEC), @"player-first seek advances the row deadline");
    check(harnessArtDelay == (int64_t)(9.8755 * NSEC_PER_SEC), @"player-first seek advances the artwork deadline");
    NSUInteger timing = harnessTimingReads;
    for (unsigned i=0;i<10;i++) { position++; reportOnly(); }
    check(harnessTimingReads == timing, @"small advancing reports do not reclassify the artwork sheet");
    // Controlled-clock periodic playback reports must not re-arm row or artwork timers; small seeks and rate/pause changes must.
    extern NSUInteger harnessRowArms, harnessArtArms;
    harnessRate = 1;
    harnessExtrasNow = 2000;
    position = 0;
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = @{MPMediaItemPropertyTitle:@"Song",
        MPMediaItemPropertyArtist:@"Artist", MPNowPlayingInfoPropertyElapsedPlaybackTime:@0, MPNowPlayingInfoPropertyPlaybackRate:@1};
    reportOnly();
    NSUInteger rowArms = harnessRowArms, artArms = harnessArtArms;
    for (int s = 1; s <= 5; s++) {
        harnessExtrasNow = 2000 + s;
        position = s * 1000;
        reportOnly();
    }
    check(harnessArtArms == artArms && (!getenv("LSL") || harnessRowArms == rowArms),
          @"ordinary periodic playback reports do not re-arm row or artwork timers");
    position = 5150; // +150 ms small forward seek
    reportOnly();
    check(harnessArtArms == artArms + 1 && (!getenv("LSL") || harnessRowArms == rowArms + 1),
          @"small forward seek re-arms row and artwork deadlines");
    rowArms = harnessRowArms; artArms = harnessArtArms;
    position = 5000; // -150 ms small backward seek
    reportOnly();
    check(harnessArtArms == artArms + 1 && (!getenv("LSL") || harnessRowArms == rowArms + 1),
          @"small backward seek re-arms row and artwork deadlines");
    rowArms = harnessRowArms; artArms = harnessArtArms;
    harnessRate = 2;
    reportOnly();
    check(harnessArtArms == artArms + 1 && (!getenv("LSL") || harnessRowArms == rowArms + 1),
          @"rate change re-arms row and artwork deadlines");
    harnessPlaying = NO;
    reportOnly();
    check((!harnessArmedArt || dispatch_source_testcancel(harnessArmedArt)) && (!getenv("LSL") || !HarnessRowArmed()),
          @"pause disarms both row and artwork timers");
    harnessPlaying = YES;
    reportOnly();
    check(harnessArmedArt && !dispatch_source_testcancel(harnessArmedArt) && (!getenv("LSL") || HarnessRowArmed()),
          @"resume re-arms both row and artwork timers");
    if (getenv("LSL")) {
        // B2/B5: <=50 ms jitter (including exact +/-50 ms) inside the displayed interval stays quiet,
        // while >50 ms drift, any boundary crossing, or an expired deadline updates immediately.
        harnessRate = 1;
        harnessExtrasNow = 2000;
        position = 10000;
        MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = @{MPMediaItemPropertyTitle:@"Song",
            MPMediaItemPropertyArtist:@"Artist", MPNowPlayingInfoPropertyElapsedPlaybackTime:@10, MPNowPlayingInfoPropertyPlaybackRate:@1};
        reportOnly();
        check([harnessSystem()[MPMediaItemPropertyArtist] isEqual:@"first"], @"B5 setup displays first line before boundary");
        rowArms = harnessRowArms;
        position = 10050; // exact +50 ms jitter well inside [0, 24000)
        reportOnly();
        position = 9950; // exact -50 ms jitter well inside [0, 24000)
        reportOnly();
        check(harnessRowArms == rowArms && [harnessSystem()[MPMediaItemPropertyArtist] isEqual:@"first"],
              @"B2/B5: exact +/-50 ms jitter inside displayed interval causes no row rearm or republish");
        position = 10051; // +51 ms drift exceeds 50 ms tolerance
        reportOnly();
        check(harnessRowArms == rowArms + 1, @"B2: 51 ms drift rearms lock screen row deadline");
        position = 23980;
        MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = @{MPMediaItemPropertyTitle:@"Song",
            MPMediaItemPropertyArtist:@"Artist", MPNowPlayingInfoPropertyElapsedPlaybackTime:@23.98, MPNowPlayingInfoPropertyPlaybackRate:@1};
        reportOnly();
        rowArms = harnessRowArms;
        position = 24020; // +40 ms forward crossing past 24000 ms while old timer is not due
        reportOnly();
        check(harnessRowArms == rowArms + 1 && [harnessSystem()[MPMediaItemPropertyArtist] isEqual:@"second"],
              @"B5: forward boundary crossing within 50 ms updates lock screen line immediately");
        rowArms = harnessRowArms;
        position = 23980; // -40 ms backward crossing back below 24000 ms
        reportOnly();
        check(harnessRowArms == rowArms + 1 && [harnessSystem()[MPMediaItemPropertyArtist] isEqual:@"first"],
              @"B5: backward boundary crossing within 50 ms reverts lock screen line immediately");
        rowArms = harnessRowArms;
        harnessExtrasNow = 2000.05; // past armed deadline (24001 ms at 2000.021)
        position = 23990; // still inside [0, 24000) and within 50 ms of elapsedAt (24030), but deadline expired
        reportOnly();
        check(harnessRowArms == rowArms + 1,
              @"B5: expired row deadline still rearms even for an in-interval report within 50 ms");
    }
    harnessExtrasNow = 0;
    position = 25000;
    reportOnly();
    if (getenv("LSL")) check([harnessSystem()[MPMediaItemPropertyArtist] isEqual:@"second"], @"seek publishes the new row before MediaPlayer reports it");
    harnessRate = 1;
    harnessPlaying = NO;
    position = 0;
    choose(SGLockArtworkOff);
}

static void interleavedMode(void) {
    track(@"interleaved", SGLockArtworkOff, nil, @[lineOf(@"first", 0, 20000)]);
    nativeInfo(nil);
    sampledMode = dispatch_semaphore_create(0);
    resumePoster = dispatch_semaphore_create(0);
    dispatch_group_t posted = dispatch_group_create();
    dispatch_group_async(posted, dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
        stalePoster = YES;
        [NSNotificationCenter.defaultCenter postNotificationName:NSUserDefaultsDidChangeNotification object:nil];
        stalePoster = NO;
        dispatch_semaphore_signal(sampledMode);
    });
    check(dispatch_semaphore_wait(sampledMode, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0, @"background defaults poster reached the handoff");
    choose(SGLockArtworkLyrics);
    check(artwork() != nil, @"main applied the new artwork while the old defaults notification was pending");
    dispatch_semaphore_signal(resumePoster);
    dispatch_group_wait(posted, DISPATCH_TIME_FOREVER);
    check(readOnPoster, @"the background writer sampled Off before main enabled artwork");
    drainMain();
    choose(SGLockArtworkOff);
    check(artwork() == nil, @"final Off clears the applied artwork despite an interleaved background write");
}

static void nativeInfoForTrack(NSString *uri, NSString *title, UIImage *cover, NSNumber *explicitFlag) {
    NSMutableDictionary *info = [@{MPMediaItemPropertyTitle: title, MPMediaItemPropertyArtist: @"Artist",
        MPNowPlayingInfoPropertyElapsedPlaybackTime: @0, MPNowPlayingInfoPropertyPlaybackRate: @0} mutableCopy];
    if (uri) info[MPNowPlayingInfoPropertyExternalContentIdentifier] = uri;
    if (explicitFlag) info[MPMediaItemPropertyIsExplicit] = explicitFlag;
    if (cover) info[MPMediaItemPropertyArtwork] = [[MPMediaItemArtwork alloc] initWithBoundsSize:CGSizeMake(2048, 2048)
        requestHandler:^UIImage *(CGSize size) { nativeAcquisitions++; lastCoverRequest = size; return cover; }];
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = info;
}

static void publishOffMainWhileMainBlocked(NSDictionary *info, NSString *label) {
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = info;
        dispatch_semaphore_signal(done);
    });
    check(dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          label);
}

static void checkWidgetCoverToggle(void) {
    NSDictionary *info = MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo;
    id native = info[MPMediaItemPropertyArtwork];
    id still = harnessSystem()[MPMediaItemPropertyArtwork];
    id animated = artwork() ?: artwork1x1();
    check(still && still != native && SGLockMotionStillForInfo(info) == still,
          @"motion supplies the ordinary still by default");
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    NSDictionary *original = [prefs volatileDomainForName:NSArgumentDomain];
    NSMutableDictionary *keep = original.mutableCopy;
    keep[SGKeyLockScreenKeepWidgetCover] = @YES;
    [prefs setVolatileDomain:keep forName:NSArgumentDomain];
    choose(choice);
    check(!SGLockMotionStillForInfo(info) && harnessSystem()[MPMediaItemPropertyArtwork] == native &&
          (artwork() ?: artwork1x1()) == animated,
          @"keeping the widget cover restores native or absent artwork without replacing the animated offer");
    [prefs setVolatileDomain:original forName:NSArgumentDomain];
    choose(choice);
    check(harnessSystem()[MPMediaItemPropertyArtwork] == still && (artwork() ?: artwork1x1()) == animated,
          @"turning the switch off restores the still on the same paused offer");
}

static void skipRaceChecks(void) {
    supported = @[MPNowPlayingInfoProperty3x4AnimatedArtwork];
    NSURL *fileA = [cacheRoot URLByAppendingPathComponent:@"skip-race-a.mp4"];
    NSURL *fileB = [cacheRoot URLByAppendingPathComponent:@"skip-race-b.mp4"];
    [NSData.data writeToURL:fileA atomically:YES];
    [NSData.data writeToURL:fileB atomically:YES];
    NSString *animKey = MPNowPlayingInfoProperty3x4AnimatedArtwork;

    // 1. Gate 1 + Gate 2 + R2: A animated -> B state and late Canvas rewalk/offer while A is live -> B setter:
    // zero outgoing A resends; first forwarded B dictionary immediately carries B's offer.
    choose(SGLockArtworkOff);
    nativeInfoForTrack(@"spotify:track:case1-a", @"Track A", red, nil);
    sourceFile = fileA;
    state = harnessState(@"spotify:track:case1-a", @"Track A");
    position = 0;
    harnessLines(@[]);
    report();
    choose(SGLockArtworkMotion);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPoster();
    id artA = artwork();
    check(artA != nil && [harnessSystem()[MPMediaItemPropertyTitle] isEqual:@"Track A"],
          @"case 1 setup attaches Track A's animated artwork");
    CGSize request = CGSizeMake(24, 32);
    check(sameImage([harnessSystem()[MPMediaItemPropertyArtwork] imageWithSize:request], blue) &&
          sameImage([MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo[MPMediaItemPropertyArtwork] imageWithSize:request], red),
          @"the system's interim still is the motion poster, not the native cover returned to Spotify");

    startForwardedCapture();
    NSUInteger lookupsBefore = lookups;
    sourceFile = nil;
    state = harnessState(@"spotify:track:case1-b", @"Track B");
    report();
    check(lookups == lookupsBefore + 1 && snapshotForwarded().count == 0 && artwork() == artA,
          @"case 1: B state before Spotify publishes sends zero resends and preserves Track A");
    sourceFile = fileB;
    harnessMetadata(@{@"canvas.url": @"https://canvas.invalid/late-b.mp4"});
    reportOnly();
    check(lookups == lookupsBefore + 2 && snapshotForwarded().count == 0 && artwork() == artA,
          @"case 1 (R2): late Canvas rewalk for B before publish sends zero resends and preserves Track A");
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPoster();
    check(snapshotForwarded().count == 0 && artwork() == artA,
          @"case 1: B's late-Canvas offer ready while A is live sends zero resends and preserves Track A");

    NSMutableDictionary *copiedB = [MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo mutableCopy];
    copiedB[MPMediaItemPropertyTitle] = @"Track B";
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = copiedB;
    NSArray<NSDictionary *> *forwarded = snapshotForwarded();
    stopForwardedCapture();
    check(forwarded.count == 1
          && [forwarded[0][MPMediaItemPropertyTitle] isEqual:@"Track B"]
          && forwarded[0][animKey] != nil && forwarded[0][animKey] != artA
          && [video(forwarded[0][animKey]) isEqual:fileB],
          @"case 1: zero A resends and first forwarded B dictionary immediately carries B's offer");

    // 1b. Gate 1 + Gate 2: player-first skip to no-Canvas Track B: A playback update retains A; copied B strips A.
    choose(SGLockArtworkOff);
    nativeInfoForTrack(@"spotify:track:case1b-a", @"Track A", red, nil);
    sourceFile = fileA;
    state = harnessState(@"spotify:track:case1b-a", @"Track A");
    report();
    choose(SGLockArtworkMotion);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPoster();
    id art1b = artwork();
    startForwardedCapture();
    sourceFile = nil;
    state = harnessState(@"spotify:track:case1b-b", @"Track B");
    report();
    check(snapshotForwarded().count == 0 && artwork() == art1b,
          @"case 1b: skip to no-Canvas Track B sends zero resends while Track A is live");
    check(preview(art1b) != nil && [video(art1b) isEqual:fileA],
          @"case 1b: live outgoing Track A artwork still answers preview and ready clip before Track B publishes");
    NSMutableDictionary *copiedAUpdate = [MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo mutableCopy];
    copiedAUpdate[MPNowPlayingInfoPropertyElapsedPlaybackTime] = @12;
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = copiedAUpdate;
    NSMutableDictionary *copiedNoCanvasB = [copiedAUpdate mutableCopy];
    copiedNoCanvasB[MPMediaItemPropertyTitle] = @"Track B";
    copiedNoCanvasB[MPNowPlayingInfoPropertyElapsedPlaybackTime] = @0;
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = copiedNoCanvasB;
    forwarded = snapshotForwarded();
    stopForwardedCapture();
    check(forwarded.count == 2
          && [forwarded[0][MPMediaItemPropertyTitle] isEqual:@"Track A"] && forwarded[0][animKey] == art1b
          && [forwarded[1][MPMediaItemPropertyTitle] isEqual:@"Track B"] && !forwarded[1][animKey],
          @"case 1b: copied A update retains A and copied no-Canvas B strips A on publish");
    check(preview(art1b) == nil && video(art1b) == nil,
          @"case 1b: outgoing Track A artwork retires once Track B strips it");

    // 2. Gate 1 + Gate 2: Spotify-first different-title skip (paused, no further setter):
    // Track B carrying copied A is stripped on the first setter, before B's player report.
    choose(SGLockArtworkOff);
    nativeInfoForTrack(@"spotify:track:case2-a", @"Track A", red, nil);
    sourceFile = fileA;
    state = harnessState(@"spotify:track:case2-a", @"Track A");
    report();
    choose(SGLockArtworkMotion);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPoster();
    id art2a = artwork();
    check(art2a != nil, @"case 2 setup attaches Track A's animated artwork");

    startForwardedCapture();
    NSMutableDictionary *spotifyFirstB = [MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo mutableCopy];
    spotifyFirstB[MPMediaItemPropertyTitle] = @"Track B";
    spotifyFirstB[MPNowPlayingInfoPropertyPlaybackRate] = @0;
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = spotifyFirstB;
    sourceFile = nil;
    state = harnessState(@"spotify:track:case2-b", @"Track B");
    report();
    forwarded = snapshotForwarded();
    stopForwardedCapture();
    BOOL sawResentA = NO;
    for (NSDictionary *dict in forwarded) {
        if ([dict[MPMediaItemPropertyTitle] isEqual:@"Track A"]) sawResentA = YES;
    }
    check(!sawResentA && forwarded.count == 1 && [forwarded[0][MPMediaItemPropertyTitle] isEqual:@"Track B"]
          && !forwarded[0][animKey] && !artwork(),
          @"case 2: Spotify-first paused Track B never receives A's animation, even before B's player report");

    // 2b. Clean Track B published before B's player report must retire A immediately without resending B.
    choose(SGLockArtworkOff);
    nativeInfoForTrack(@"spotify:track:case2b-a", @"Track A", red, nil);
    sourceFile = fileA;
    state = harnessState(@"spotify:track:case2b-a", @"Track A");
    report();
    choose(SGLockArtworkMotion);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPoster();
    id art2b = artwork();
    check(art2b != nil, @"case 2b setup attaches Track A's animated artwork");
    startForwardedCapture();
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = @{
        MPMediaItemPropertyTitle: @"Track B",
        MPNowPlayingInfoPropertyPlaybackRate: @0,
    };
    sourceFile = nil;
    state = harnessState(@"spotify:track:case2b-b", @"Track B");
    report();
    forwarded = snapshotForwarded();
    stopForwardedCapture();
    check(forwarded.count == 1
          && [forwarded[0][MPMediaItemPropertyTitle] isEqual:@"Track B"]
          && !forwarded[0][animKey]
          && preview(art2b) == nil && video(art2b) == nil,
          @"case 2b: clean Track B before report retires Track A immediately without resending B");

    startForwardedCapture();
    NSMutableDictionary *spotifyFirstC = [spotifyFirstB mutableCopy];
    spotifyFirstC[MPMediaItemPropertyTitle] = @"Track C";
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = spotifyFirstC;
    sourceFile = fileB;
    state = harnessState(@"spotify:track:case2-c", @"Track C");
    report();
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPoster();
    forwarded = snapshotForwarded();
    stopForwardedCapture();
    check(forwarded.count >= 2
          && [forwarded.lastObject[MPMediaItemPropertyTitle] isEqual:@"Track C"]
          && forwarded.lastObject[animKey] != nil && [video(forwarded.lastObject[animKey]) isEqual:fileB],
          @"case 2b: Spotify-first paused Track C receives its Canvas offer immediately without another setter");

    sourceFile = nil;
    nativeInfoForTrack(@"spotify:track:late-static", @"Late Static", nil, nil);
    state = harnessState(@"spotify:track:late-static", @"Late Static");
    harnessMetadata(@{@"image_url": coverURL(@"late-static")});
    report();
    finishCover(@"late-static", red);
    HARNESS_AWAIT(harnessSystem()[MPMediaItemPropertyArtwork] != nil);
    check(sameImage([harnessSystem()[MPMediaItemPropertyArtwork] imageWithSize:request], red) &&
          !MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo[MPMediaItemPropertyArtwork],
          @"a paused Motion skip without native or prefetched artwork recovers without another Spotify setter");
    checkWidgetCoverToggle();

    // 3. Gate 2 + R4: paused Every Song fluid cover -> Motion (no Canvas) -> Off, and direct Every Song -> Off.
    choose(SGLockArtworkOff);
    check(!harnessSystem()[MPMediaItemPropertyArtwork], @"Off clears a standalone still with no native artwork");
    nativeInfoForTrack(@"spotify:track:r4-still", @"Still Track", red, nil);
    sourceFile = nil;
    state = harnessState(@"spotify:track:r4-still", @"Still Track");
    report();
    choose(SGLockArtworkEverySong);
    HARNESS_AWAIT(artwork() != nil);
    id fluidOffer = artwork();
    check(fluidOffer != nil, @"case 3 (R4) setup attaches paused Every Song fluid cover");

    startForwardedCapture();
    choose(SGLockArtworkMotion);
    forwarded = snapshotForwarded();
    check(forwarded.count == 1 && !forwarded[0][animKey] && !artwork() && !preview(fluidOffer),
          @"case 3 (R4): Every Song -> Motion with no Canvas drops cancelled fluid offer immediately without a setter");
    choose(SGLockArtworkOff);
    forwarded = snapshotForwarded();
    stopForwardedCapture();
    check(forwarded.count == 1 && !artwork(),
          @"case 3 (R4): Motion -> Off leaves artwork clear without spurious resends");

    choose(SGLockArtworkEverySong);
    HARNESS_AWAIT(artwork() != nil);
    id fluidOffer2 = artwork();
    startForwardedCapture();
    choose(SGLockArtworkOff);
    forwarded = snapshotForwarded();
    stopForwardedCapture();
    check(forwarded.count == 1 && !forwarded[0][animKey] && !artwork() && !preview(fluidOffer2),
          @"case 3b (R4): direct Every Song -> Off drops fluid offer immediately without a setter");

    // 4. Gate 1 + Gate 2 + R5: Lyrics track-change skip preserves A until B publishes;
    // same-track lyric loss (instrumental/untimed on current URI) and Off clear in place immediately.
    nativeInfoForTrack(@"spotify:track:lyrics-a", @"Lyrics A", red, nil);
    state = harnessState(@"spotify:track:lyrics-a", @"Lyrics A");
    harnessLines(@[lineOf(@"Line one", 0, 10000)]);
    report();
    choose(SGLockArtworkLyrics);
    id lyricA = artwork();
    check(lyricA != nil && [harnessSystem()[MPMediaItemPropertyTitle] isEqual:@"Lyrics A"],
          @"case 4 setup attaches Lyrics A's artwork");
    startForwardedCapture();
    state = harnessState(@"spotify:track:lyrics-b", @"Lyrics B");
    harnessLines(@[]);
    report();
    check((getenv("LSL") || snapshotForwarded().count == 0)
          && artwork() == lyricA && [harnessSystem()[MPMediaItemPropertyTitle] isEqual:@"Lyrics A"],
          @"case 4: skipping from Lyrics A to unsynced Lyrics B before Spotify updates does not strip Lyrics A");
    NSMutableDictionary *copiedLyricsB = [MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo mutableCopy];
    copiedLyricsB[MPMediaItemPropertyTitle] = @"Lyrics B";
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = copiedLyricsB;
    forwarded = snapshotForwarded();
    stopForwardedCapture();
    check(forwarded.count >= 1 && [forwarded.lastObject[MPMediaItemPropertyTitle] isEqual:@"Lyrics B"]
          && !forwarded.lastObject[animKey],
          @"case 4: copied lyric artwork on Lyrics B is stripped on publish");

    // R5: same-track lyric loss clears immediately in place without waiting for a Spotify setter.
    nativeInfoForTrack(@"spotify:track:lyrics-c", @"Lyrics C", red, nil);
    state = harnessState(@"spotify:track:lyrics-c", @"Lyrics C");
    harnessLines(@[lineOf(@"Line C", 0, 10000)]);
    report();
    id lyricC = artwork();
    check(lyricC != nil && [harnessSystem()[MPMediaItemPropertyTitle] isEqual:@"Lyrics C"],
          @"case 4 (R5) setup attaches Lyrics C's artwork");
    startForwardedCapture();
    harnessLines(@[]);
    report();
    forwarded = snapshotForwarded();
    stopForwardedCapture();
    check(forwarded.count >= 1 && [forwarded.lastObject[MPMediaItemPropertyTitle] isEqual:@"Lyrics C"]
          && !forwarded.lastObject[animKey] && !artwork(),
          @"case 4 (R5): same-track lyric loss removes lyric artwork immediately without a Spotify setter");

    // Same-track Off clears immediately.
    harnessLines(@[lineOf(@"Line C2", 0, 10000)]);
    report();
    check(artwork() != nil, @"case 4 (R5) re-attaches Lyrics C artwork");
    startForwardedCapture();
    choose(SGLockArtworkOff);
    forwarded = snapshotForwarded();
    stopForwardedCapture();
    check(forwarded.count >= 1 && !forwarded.lastObject[animKey] && !artwork(),
          @"case 4 (R5): turning Lyrics Off removes lyric artwork immediately");

    // 4b (R5): Skip from synced A to unsynced B, then turn artwork Off before Spotify publishes B:
    // transition keeps A live, and Off immediately removes A's deferred lyric artwork.
    nativeInfoForTrack(@"spotify:track:r5-off-a", @"Lyrics Off A", red, nil);
    state = harnessState(@"spotify:track:r5-off-a", @"Lyrics Off A");
    harnessLines(@[lineOf(@"Off A", 0, 10000)]);
    report();
    choose(SGLockArtworkLyrics);
    id lyricOffA = artwork();
    check(lyricOffA != nil && [harnessSystem()[MPMediaItemPropertyTitle] isEqual:@"Lyrics Off A"],
          @"case 4b (R5) setup attaches Lyrics Off A's artwork");
    startForwardedCapture();
    state = harnessState(@"spotify:track:r5-off-b", @"Lyrics Off B");
    harnessLines(@[]);
    report();
    report(); // second unsynced report for B before Off must still keep A live
    check((getenv("LSL") || snapshotForwarded().count == 0)
          && artwork() == lyricOffA && [harnessSystem()[MPMediaItemPropertyTitle] isEqual:@"Lyrics Off A"],
          @"case 4b (R5): synced A -> unsynced B keeps A's live artwork before B publishes");
    choose(SGLockArtworkOff);
    forwarded = snapshotForwarded();
    stopForwardedCapture();
    check(forwarded.count >= 1 && !forwarded.lastObject[animKey] && !artwork(),
          @"case 4b (R5): turning artwork Off before B publishes immediately strips A's deferred lyric artwork");

    // 4c (R10): Skip from synced song to differently titled podcast episode (valid URI, nil karaoke trackID)
    // before Spotify updates Now Playing: keeps outgoing song intact, strips copied artwork on episode publish.
    nativeInfoForTrack(@"spotify:track:r10-song", @"Lyric Song", red, nil);
    state = harnessState(@"spotify:track:r10-song", @"Lyric Song");
    harnessLines(@[lineOf(@"Song line", 0, 10000)]);
    report();
    choose(SGLockArtworkLyrics);
    id lyricSongA = artwork();
    check(lyricSongA != nil && [harnessSystem()[MPMediaItemPropertyTitle] isEqual:@"Lyric Song"],
          @"case 4c (R10) setup attaches Lyric Song's artwork");
    startForwardedCapture();
    state = harnessState(@"spotify:episode:r10-ep", @"Podcast Ep");
    harnessLines(@[]);
    report();
    check((getenv("LSL") || snapshotForwarded().count == 0)
          && artwork() == lyricSongA && [harnessSystem()[MPMediaItemPropertyTitle] isEqual:@"Lyric Song"],
          @"case 4c (R10): skipping from synced song to podcast episode before publish preserves outgoing song");
    NSMutableDictionary *copiedEpisode = [MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo mutableCopy];
    copiedEpisode[MPMediaItemPropertyTitle] = @"Podcast Ep";
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = copiedEpisode;
    forwarded = snapshotForwarded();
    stopForwardedCapture();
    check(forwarded.count >= 1 && [forwarded.lastObject[MPMediaItemPropertyTitle] isEqual:@"Podcast Ep"]
          && !forwarded.lastObject[animKey] && !artwork(),
          @"case 4c (R10): copied lyric artwork is stripped when podcast episode publishes");

    // 4d (R9): MotionLyrics skip from A's plain animated cover to B; B's clip becomes ready before B's synced
    // lyrics while A is still live; B's lyrics then replace B's pending plain clip without stripping A.
    choose(SGLockArtworkOff);
    nativeInfoForTrack(@"spotify:track:r9-a", @"MotionLyrics A", red, nil);
    sourceFile = fileA;
    state = harnessState(@"spotify:track:r9-a", @"MotionLyrics A");
    harnessLines(@[]);
    report();
    choose(SGLockArtworkMotionLyrics);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPoster();
    id artR9A = artwork();
    check(artR9A != nil && [harnessSystem()[MPMediaItemPropertyTitle] isEqual:@"MotionLyrics A"],
          @"case 4d (R9) setup attaches A's plain animated artwork under MotionLyrics");
    startForwardedCapture();
    sourceFile = fileB;
    state = harnessState(@"spotify:track:r9-b", @"MotionLyrics B");
    harnessLines(@[]);
    report();
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPoster();
    check((getenv("LSL") || snapshotForwarded().count == 0)
          && artwork() == artR9A && [harnessSystem()[MPMediaItemPropertyTitle] isEqual:@"MotionLyrics A"],
          @"case 4d (R9): B's pending plain clip ready while A is live preserves A without resending");
    harnessLines(@[lineOf(@"R9 Lyric", 0, 10000)]);
    report();
    check((getenv("LSL") || snapshotForwarded().count == 0)
          && artwork() == artR9A && [harnessSystem()[MPMediaItemPropertyTitle] isEqual:@"MotionLyrics A"],
          @"case 4d (R9): B's synced lyrics replacing B's pending plain clip while A is live does not strip A");
    NSMutableDictionary *copiedR9B = [MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo mutableCopy];
    copiedR9B[MPMediaItemPropertyTitle] = @"MotionLyrics B";
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = copiedR9B;
    forwarded = snapshotForwarded();
    stopForwardedCapture();
    check(forwarded.count >= 1 && [forwarded.lastObject[MPMediaItemPropertyTitle] isEqual:@"MotionLyrics B"]
          && forwarded.lastObject[animKey] != nil && forwarded.lastObject[animKey] != artR9A
          && [name(forwarded.lastObject[animKey]) containsString:@"r9-b"],
          @"case 4d (R9): publishing B strips A's plain clip and immediately attaches B's lyric artwork");
    choose(SGLockArtworkOff);

    // 5. Gate 4 + Gate 5 + R8: Hidden omits E on off-main copied setter while main is blocked;
    // toggle-off restores E from current player state, never adds E on a clean track, no-op toggles do nothing.
    SGNowPlayingSetHideExplicit(NO);
    state = harnessState(@"spotify:track:exp-a", @"Explicit Track");
    harnessMetadata(@{@"is_explicit": @"true"});
    report();
    nativeInfoForTrack(@"spotify:track:exp-a", @"Explicit Track", nil, @YES);
    check([harnessSystem()[MPMediaItemPropertyIsExplicit] boolValue],
          @"case 5 setup keeps explicit flag when Hidden is off");

    startForwardedCapture();
    SGNowPlayingSetHideExplicit(YES);
    NSMutableDictionary *copiedHidden = [MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo mutableCopy];
    copiedHidden[MPMediaItemPropertyIsExplicit] = @YES;
    copiedHidden[MPNowPlayingInfoPropertyElapsedPlaybackTime] = @10;
    publishOffMainWhileMainBlocked(copiedHidden, @"case 5: off-main setter with Hidden on completes while main is blocked");
    NSUInteger countBeforeNoOp = snapshotForwarded().count;
    SGNowPlayingSetHideExplicit(YES);
    check(snapshotForwarded().count == countBeforeNoOp,
          @"case 5 (R8): no-op Hidden=YES toggle emits zero resends");
    SGNowPlayingSetHideExplicit(NO);
    countBeforeNoOp = snapshotForwarded().count;
    SGNowPlayingSetHideExplicit(NO);
    forwarded = snapshotForwarded();
    stopForwardedCapture();
    check(forwarded.count == countBeforeNoOp && forwarded.count == 3
          && !forwarded[0][MPMediaItemPropertyIsExplicit]
          && !forwarded[1][MPMediaItemPropertyIsExplicit]
          && [forwarded[2][MPMediaItemPropertyIsExplicit] boolValue],
          @"case 5: Hidden strips on toggle and off-main setter, toggle-off restores @YES, no-op toggle does nothing");

    // Clean track never receives E on toggle-off.
    state = harnessState(@"spotify:track:clean-b", @"Clean Track");
    harnessMetadata(@{});
    report();
    nativeInfoForTrack(@"spotify:track:clean-b", @"Clean Track", nil, nil);
    startForwardedCapture();
    SGNowPlayingSetHideExplicit(YES);
    SGNowPlayingSetHideExplicit(NO);
    forwarded = snapshotForwarded();
    stopForwardedCapture();
    check(forwarded.count == 0 && !harnessSystem()[MPMediaItemPropertyIsExplicit],
          @"case 5b: clean track neither resends nor acquires E across Hidden toggles");

    // 6. Gate 3: Mid-encode fluid clip cancellation on track skip stops promptly and delivers nil.
    choose(SGLockArtworkOff);
    background(@{@"darkness": @0});
    nativeInfoForTrack(@"spotify:track:fluid-a", @"Fluid A", red, nil);
    sourceFile = nil;
    state = harnessState(@"spotify:track:fluid-a", @"Fluid A");
    report();
    choose(SGLockArtworkEverySong);
    HARNESS_AWAIT(artwork() != nil);
    id fluidOfferA = artwork();
    fluidWriteEntered = dispatch_semaphore_create(0);
    fluidWriteRelease = dispatch_semaphore_create(0);
    @synchronized (cacheRoot) {
        holdFluidWrite = YES;
        fluidWriteGateTimedOut = NO;
        fluidWriteCancelled = NO;
    }
    __block NSUInteger fluidDone = 0;
    __block NSURL *fluidResult = fileA;
    Video fluidVideo = objc_getAssociatedObject(fluidOfferA, &videoKey);
    fluidVideo(CGSizeMake(24, 32), ^(NSURL *url) {
        dispatch_async(dispatch_get_main_queue(), ^{ fluidDone++; fluidResult = url; });
    });
    check(dispatch_semaphore_wait(fluidWriteEntered, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          @"fluid clip write reaches encoder gate");
    state = harnessState(@"spotify:track:fluid-b", @"Fluid B");
    report();
    dispatch_semaphore_signal(fluidWriteRelease);
    HARNESS_AWAIT(fluidDone == 1);
    BOOL cancelled = NO;
    @synchronized (cacheRoot) { cancelled = fluidWriteCancelled; }
    check(cancelled && !fluidWriteGateTimedOut && !fluidResult,
          @"skipping during a fluid clip encode cancels it via current() and delivers nil");
    nativeInfoForTrack(@"spotify:track:fluid-b", @"Fluid B", blue, nil);
    HARNESS_AWAIT(artwork() && artwork() != fluidOfferA && sameImage(preview(artwork()), blue));
    NSURL *warm = [cacheRoot URLByAppendingPathComponent:name(artwork()).lastPathComponent];
    HARNESS_AWAIT([NSFileManager.defaultManager fileExistsAtPath:warm.path]);
    check(sameImage([UIImage imageWithContentsOfFile:warm.path], blue),
          @"after active lock-screen demand the new cover is encoded before the first video request");

    // 7. Cached cover clip must still route through SGMotionMakeFile (preserving store lease/recency)
    // and remain servable without re-encoding even after encodeToken cancellation on a skip.
    choose(SGLockArtworkOff);
    sourceFile = nil;
    state = harnessState(@"spotify:track:fluid-cached-a", @"Cached A");
    harnessMetadata(@{@"image_url": @"spotify:image:cached-album-cover"});
    nativeInfoForTrack(@"spotify:track:fluid-cached-a", @"Cached A", red, nil);
    report();
    choose(SGLockArtworkEverySong);
    HARNESS_AWAIT(artwork() != nil);
    NSURL *cachedClip = video(artwork());
    check(cachedClip != nil && [NSFileManager.defaultManager fileExistsAtPath:cachedClip.path],
          @"case 7 setup creates cached cover clip on disk");
    NSUInteger makeBefore = 0, jobsBefore = 0;
    @synchronized (cacheRoot) { jobsBefore = diskJobs; }
    state = harnessState(@"spotify:track:fluid-cached-b", @"Cached B");
    harnessMetadata(@{@"image_url": @"spotify:image:cached-album-cover"});
    report();
    nativeInfoForTrack(@"spotify:track:fluid-cached-b", @"Cached B", red, nil);
    check(artwork() != nil, @"a same-picture skip carries the fallback clip on the first new dictionary");
    id cachedOfferB = artwork();
    @synchronized (cacheRoot) { makeBefore = makeFileCalls; }
    NSURL *reusedClip = video(cachedOfferB);
    NSUInteger makeAfter = 0, jobsAfter = 0;
    @synchronized (cacheRoot) { makeAfter = makeFileCalls; jobsAfter = diskJobs; }
    check([reusedClip isEqual:cachedClip] && makeAfter == makeBefore + 1 && jobsAfter == jobsBefore,
          @"case 7: already-cached cover clip routes through SGMotionMakeFile without re-encoding");
    state = harnessState(@"spotify:track:fluid-cached-c", @"Cached C");
    harnessMetadata(@{@"image_url": @"spotify:image:other-album-cover"});
    report();
    NSURL *retiredCached = video(cachedOfferB);
    NSUInteger makeRetired = 0, jobsRetired = 0;
    @synchronized (cacheRoot) { makeRetired = makeFileCalls; jobsRetired = diskJobs; }
    check([retiredCached isEqual:cachedClip] && makeRetired == makeAfter + 1 && jobsRetired == jobsAfter,
          @"case 7: outgoing offer still serves cached clip through SGMotionMakeFile without encoding");

    choose(SGLockArtworkOff);
    nativeInfo(nil);
}

static void sameAlbumChecks(NSURL *source) {
    supported = @[MPNowPlayingInfoProperty1x1AnimatedArtwork, MPNowPlayingInfoProperty3x4AnimatedArtwork];
    sourceFile = source;
    harnessLines(@[]);
    NSMutableSet *ids = [NSMutableSet set];
    NSURL *sharedClip = nil;
    for (NSString *title in @[@"First", @"Second", @"Third", @"Fourth"]) {
        NSString *uri = [@"spotify:track:album-" stringByAppendingString:title];
        state = harnessState(uri, title);
        harnessMetadata(@{@"album_uri": @"spotify:album:0000000000000000000336", @"image_url": @"spotify:image:shared"});
        nativeInfoForTrack(uri, title, red, nil);
        report();
        if (!ids.count) choose(source ? SGLockArtworkMotion : SGLockArtworkEverySong);
        if (source) {
            HARNESS_AWAIT(posterCallbacks.count);
            finishPoster();
        }
        HARNESS_AWAIT(artwork());
        id current = artwork();
        check(!artwork1x1() && CGSizeEqualToSize(preview(current).size, CGSizeMake(24, 32)),
              @"each album track presents only a tall animated preview");
        check(![ids containsObject:name(current)], @"new album track cannot resolve to retired artwork handlers");
        [ids addObject:name(current)];
        NSURL *clip = video(current);
        if (!sharedClip) sharedClip = clip;
        check([clip isEqual:sharedClip], @"album tracks still serve the same video file");
    }
    choose(SGLockArtworkOff);
}

static BOOL rowMatches(UIImage *image, CGFloat y, UIImage *color) {
    if (!image.CGImage) return NO;
    CGImageRef row = CGImageCreateWithImageInRect(image.CGImage, CGRectMake(0, y, CGImageGetWidth(image.CGImage), 1));
    BOOL matches = row && sameImage([UIImage imageWithCGImage:row], color);
    CGImageRelease(row);
    return matches;
}

static UIImage *bandedPoster(CGFloat width, CGFloat band) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1;
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(width, 32) format:format]
        imageWithActions:^(UIGraphicsImageRendererContext *c) {
            [UIColor.redColor setFill];
            UIRectFill(CGRectMake(0, 0, width, 32));
            [UIColor.blueColor setFill];
            UIRectFill(CGRectMake(0, band, width, 32 - 2 * band));
        }];
}

static void checkFractionalStill(MPMediaItemArtwork *still) {
    for (NSValue *request in @[[NSValue valueWithCGSize:CGSizeMake(23.99, 24)],
                               [NSValue valueWithCGSize:CGSizeMake(23.49, 23.51)]]) {
        UIImage *widget = [still imageWithSize:request.CGSizeValue];
        check(CGSizeEqualToSize(widget.size, CGSizeMake(24, 24)) &&
              rowMatches(widget, 1, blue) && rowMatches(widget, 22, blue),
              @"fractional widget requests crop both red bands to an exact square");
    }
    UIImage *transition = [still imageWithSize:CGSizeMake(24, 32)];
    check(CGSizeEqualToSize(transition.size, CGSizeMake(24, 32)) &&
          rowMatches(transition, 1, red) && rowMatches(transition, 30, red),
          @"the transition still retains both portrait bands");
}

static void checkPortraitPoster(void) {
    MPMediaItemArtwork *still = harnessSystem()[MPMediaItemPropertyArtwork];
    checkFractionalStill(still);
    CGSize square = CGSizeMake(32, 32);
    UIImage *thumbnail = [still imageWithSize:square];
    check(CGSizeEqualToSize(still.bounds.size, square) && CGSizeEqualToSize(thumbnail.size, square) &&
          rowMatches(thumbnail, 1, blue) && rowMatches(thumbnail, 30, blue),
          @"portrait poster fills a square to both edges without squeezing the red bands into the widget");
    UIImage *portrait = preview(artwork());
    check(CGSizeEqualToSize(portrait.size, CGSizeMake(24, 32)) && rowMatches(portrait, 1, red) && rowMatches(portrait, 16, blue),
          @"the full-screen 3:4 preview retains the band outside the square crop");
}

static void lockMotionSkips(void) {
    extern NSArray *harnessFutureTracks;
    extern SPTPlayerTrack *harnessTrack(NSString *uri, NSString *title);
    harnessPlaying = YES;
    supported = @[MPNowPlayingInfoProperty3x4AnimatedArtwork];
    NSURL *a = [cacheRoot URLByAppendingPathComponent:@"ahead-a.mp4"];
    NSURL *b = [cacheRoot URLByAppendingPathComponent:@"ahead-b.mp4"];
    [NSData.data writeToURL:a atomically:YES];
    [NSData.data writeToURL:b atomically:YES];
    NSString *uriA = @"spotify:track:ahead-a", *uriB = @"spotify:track:ahead-b";
    for (NSNumber *order in @[@NO, @YES]) {
        BOOL infoFirst = order.boolValue;
        nativeInfo(red);
        aheadSourceFile = b;
        harnessFutureTracks = @[harnessTrack(uriB, @"Next")];
        track(uriA, SGLockArtworkMotion, a, @[]);
        HARNESS_AWAIT(posterCallbacks.count);
        finishPoster();
        id outgoing = artwork();
        check([video(outgoing) isEqual:a], @"current motion request starts preparation of the next clip");
        HARNESS_AWAIT(posterCallbacks.count);
        finishPosterWith(bandedPoster(18, 6));
        dispatch_sync(store, ^{});
        drainMain();
        harnessFutureTracks = nil;
        if (infoFirst) nativeInfoForTrack(uriB, @"Next", red, nil);
        sourceFile = b;
        harnessHoldLookup = !infoFirst;
        state = harnessState(uriB, @"Next");
        report();
        if (!infoFirst) {
            nativeInfoForTrack(uriA, @"Song", red, nil);
            check(artwork() == outgoing && [video(outgoing) isEqual:a], @"Spotify rewriting the outgoing song retains its live handlers");
            nativeInfoForTrack(uriB, @"Next", red, nil);
        }
        id promoted = artwork();
        NSURL *cut = video(promoted);
        check(promoted && ![cut isEqual:b] && [NSFileManager.defaultManager fileExistsAtPath:cut.path],
              @"a prepared cut is handed over on the skip, without waiting for another poster");
        checkPortraitPoster();
        if (!infoFirst) {
            harnessHoldLookup = NO;
            finishHeldLookup();
            check(artwork() == promoted, @"a matching late lookup leaves the promoted handlers live");
        }
        check(!preview(outgoing), @"the previous handlers retire once the next song is published");
        choose(SGLockArtworkOff);
    }
    aheadSourceFile = nil;
    harnessPlaying = NO;
    nativeInfo(nil);
}

static void lockScreenMotionIssue160Checks(void) {
    background(@{@"darkness": @0});
    drainMain();
    NSURL *squareFile = [cacheRoot URLByAppendingPathComponent:@"issue160-square.mp4"];
    NSURL *videoFileA = [cacheRoot URLByAppendingPathComponent:@"issue160-a.mp4"];
    NSURL *videoFileB = [cacheRoot URLByAppendingPathComponent:@"issue160-b.mp4"];
    [NSData.data writeToURL:squareFile atomically:YES];
    [NSData.data writeToURL:videoFileA atomically:YES];
    [NSData.data writeToURL:videoFileB atomically:YES];
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1;
    UIImage *squarePoster = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(32, 32) format:format]
        imageWithActions:^(UIGraphicsImageRendererContext *c) {
            [UIColor.blueColor setFill];
            UIRectFill(CGRectMake(0, 0, 32, 32));
        }];

    supported = @[MPNowPlayingInfoProperty3x4AnimatedArtwork];
    nativeInfo(red);
    UIImage *canvas = bandedPoster(18, 6);
    track(@"spotify:track:lazy-canvas", SGLockArtworkMotion, videoFileA, @[]);
    HARNESS_AWAIT(posterCallbacks.count);
    NSUInteger jobs;
    @synchronized (cacheRoot) { jobs = diskJobs; }
    finishPosterWith(canvas);
    HARNESS_AWAIT(artwork());
    checkPortraitPoster();
    @synchronized (cacheRoot) { check(diskJobs == jobs, @"idle Canvas preview does not encode a cut"); }
    NSURL *requested = video(artwork());
    check(requested && ![requested isEqual:videoFileA] && [NSFileManager.defaultManager fileExistsAtPath:requested.path],
          @"the first video request makes the idle Canvas cut");

    track(@"spotify:track:active-canvas", SGLockArtworkMotion, videoFileB, @[]);
    HARNESS_AWAIT(posterCallbacks.count);
    SGLockMotionNoteDemand();
    finishPosterWith(canvas);
    HARNESS_AWAIT(artwork());
    NSURL *prepared = [cacheRoot URLByAppendingPathComponent:name(artwork()).lastPathComponent];
    checkPortraitPoster();
    check(![prepared isEqual:videoFileB] && [NSFileManager.defaultManager fileExistsAtPath:prepared.path] &&
          [video(artwork()) isEqual:prepared], @"recent demand publishes a finished Canvas cut, not the original video");

    harnessOptionalWorkAllowed = NO;
    harnessCropSource = videoFileA;
    harnessCropOutput = requested;
    track(@"spotify:track:limited-canvas", SGLockArtworkMotion, videoFileA, @[]);
    HARNESS_AWAIT(posterCallbacks.count);
    SGLockMotionNoteDemand();
    finishPosterWith(canvas);
    HARNESS_AWAIT(artwork());
    @synchronized (harnessCropSource) { check(harnessLastCropRatio == 0, @"blocked optional work defers a custom crop even with demand"); }
    check([video(artwork()) isEqual:requested], @"a real video request may resolve the deferred custom crop");
    harnessCropSource = nil;
    harnessCropOutput = nil;
    harnessOptionalWorkAllowed = YES;

    // Gate 1: 1:1 square clip publishes under 3:4 (cropped to 0.75) in EverySong when 3:4 is supported,
    // while Motion and MotionLyrics plain continue to publish 1:1 under 1x1 uncropped.
    supported = @[MPNowPlayingInfoProperty1x1AnimatedArtwork, MPNowPlayingInfoProperty3x4AnimatedArtwork];
    nativeInfo(red);
    @synchronized (cacheRoot) { harnessLastShapeRatio = 0; harnessFailShape = NO; }
    track(@"spotify:track:issue160-square-every", SGLockArtworkEverySong, squareFile, @[]);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPosterWith(squarePoster);
    HARNESS_AWAIT(artwork());
    check(artwork() != nil && !artwork1x1(),
          @"issue 160 gate 1: EverySong routes 1:1 square clip to 3x4 animated artwork when 3x4 is supported");
    checkWidgetCoverToggle();
    NSURL *shapedEvery = video(artwork());
    CGFloat shapedRatio = 0;
    @synchronized (cacheRoot) { shapedRatio = harnessLastShapeRatio; }
    check(shapedEvery && ![shapedEvery isEqual:squareFile] && fabs(shapedRatio - 0.75) < 0.001,
          @"issue 160 gate 1: EverySong shapes 1:1 clip to 3:4 (ratio 0.75)");

    track(@"spotify:track:issue160-square-motion", SGLockArtworkMotion, squareFile, @[]);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPosterWith(squarePoster);
    check(artwork1x1() != nil && !artwork(),
          @"issue 160 gate 1: Motion keeps 1:1 square clip under 1x1 animated artwork");
    checkWidgetCoverToggle();
    check([video(artwork1x1()) isEqual:squareFile],
          @"issue 160 gate 1: Motion delivers 1:1 square clip directly without cropping");

    track(@"spotify:track:issue160-square-ml", SGLockArtworkMotionLyrics, squareFile, @[]);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPosterWith(squarePoster);
    check(artwork1x1() != nil && !artwork(),
          @"issue 160 gate 1: MotionLyrics plain keeps 1:1 square clip under 1x1 animated artwork");
    checkWidgetCoverToggle();
    check([video(artwork1x1()) isEqual:squareFile],
          @"issue 160 gate 1: MotionLyrics plain delivers 1:1 square clip directly without cropping");
    check(sameImage([harnessSystem()[MPMediaItemPropertyArtwork] imageWithSize:CGSizeMake(24, 24)], blue),
          @"changing widget ownership restores the plain motion poster without a new setter");

    // Gate 2: Under EverySong, poster failure, shape failure, and custom crop failure fall back to 3:4 cover.
    nativeInfo(red);
    track(@"spotify:track:issue160-poster-fail", SGLockArtworkEverySong, videoFileA, @[]);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPosterWith(nil);
    check(await(^BOOL { return artwork() != nil && sameImage(preview(artwork()), red); }),
          @"issue 160 gate 2: EverySong falls back to 3:4 cover when SGMotionPoster fails");
    check(sameImage([UIImage imageWithContentsOfFile:video(artwork()).path], red),
          @"issue 160 gate 2: poster-failure cover fallback produces the 3:4 cover video");

    NSURL *shapeFailFile = [cacheRoot URLByAppendingPathComponent:@"issue160-shape-fail.mp4"];
    [NSData.data writeToURL:shapeFailFile atomically:YES];
    @synchronized (cacheRoot) { harnessFailShape = YES; }
    track(@"spotify:track:issue160-shape-fail", SGLockArtworkEverySong, shapeFailFile, @[]);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    SGLockMotionNoteDemand();
    finishPosterWith(squarePoster);
    HARNESS_AWAIT(artwork());
    check(sameImage(preview(artwork()), red) && sameImage([UIImage imageWithContentsOfFile:video(artwork()).path], red),
          @"issue 160 gate 2: the first offer after a failed cut has a matching fallback preview and video");
    @synchronized (cacheRoot) { harnessFailShape = NO; }

    NSURL *cropFailFile = [cacheRoot URLByAppendingPathComponent:@"issue160-crop-fail.mp4"];
    [NSData.data writeToURL:cropFailFile atomically:YES];
    harnessCropSource = cropFailFile;
    harnessCropOutput = [cacheRoot URLByAppendingPathComponent:@"issue160-crop-out.mp4"];
    harnessFailCrop = YES;
    track(@"spotify:track:issue160-crop-fail", SGLockArtworkEverySong, cropFailFile, @[]);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    SGLockMotionNoteDemand();
    finishPosterWith(squarePoster);
    HARNESS_AWAIT(artwork());
    check(sameImage(preview(artwork()), red) && sameImage([UIImage imageWithContentsOfFile:video(artwork()).path], red),
          @"issue 160 gate 2: the first offer after a failed custom crop already serves the fallback clip");
    harnessCropSource = nil;
    harnessCropOutput = nil;
    harnessFailCrop = NO;

    // Gate 3: Late-arriving trackTitle after nil/empty begin publishes for already-offered and pending presentations.
    supported = @[MPNowPlayingInfoProperty3x4AnimatedArtwork];
    choose(SGLockArtworkOff);
    nativeInfoForTrack(@"spotify:track:issue160-late-vid", @"Late Video Title", red, nil);
    sourceFile = videoFileA;
    state = harnessState(@"spotify:track:issue160-late-vid", nil);
    harnessLines(@[]);
    report();
    NSUInteger beforeConstruct = constructedArtworks;
    choose(SGLockArtworkMotion);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPoster();
    id builtLateVideo = lastConstructedArtwork;
    NSUInteger afterConstruct = constructedArtworks;
    check(afterConstruct == beforeConstruct + 1 && builtLateVideo && !artwork(),
          @"issue 160 gate 3: already-offered video stays unattached while trackTitle is nil");
    state = harnessState(@"spotify:track:issue160-late-vid", @"Late Video Title");
    reportOnly();
    check(artwork() == builtLateVideo && constructedArtworks == afterConstruct && [video(artwork()) isEqual:videoFileA],
          @"issue 160 gate 3: late-arriving trackTitle replays already-offered video without re-walking");

    choose(SGLockArtworkOff);
    nativeInfoForTrack(@"spotify:track:issue160-late-pending", @"Pending Video Title", red, nil);
    sourceFile = videoFileB;
    state = harnessState(@"spotify:track:issue160-late-pending", @"");
    report();
    choose(SGLockArtworkMotion);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    state = harnessState(@"spotify:track:issue160-late-pending", @"Pending Video Title");
    reportOnly();
    finishPoster();
    check(artwork() != nil && [video(artwork()) isEqual:videoFileB],
          @"issue 160 gate 3: late-arriving trackTitle publishes pending video once poster finishes");

    choose(SGLockArtworkOff);
    // Keep cover pixels unchanged (no native or URL cover) across the title report so only replaying
    // the already-constructed titleless offer can publish.
    nativeInfoForTrack(@"spotify:track:issue160-late-cover", @"Late Cover Title", nil, nil);
    sourceFile = nil;
    state = harnessState(@"spotify:track:issue160-late-cover", nil);
    report();
    beforeConstruct = constructedArtworks;
    choose(SGLockArtworkEverySong);
    HARNESS_AWAIT(constructedArtworks > beforeConstruct);
    id builtLateCover = lastConstructedArtwork;
    afterConstruct = constructedArtworks;
    check(builtLateCover && !artwork(),
          @"issue 160 gate 3: already-offered EverySong cover stays unattached while trackTitle is nil");
    state = harnessState(@"spotify:track:issue160-late-cover", @"Late Cover Title");
    reportOnly();
    check(artwork() == builtLateCover && constructedArtworks == afterConstruct && preview(artwork()) != nil,
          @"issue 160 gate 3: late-arriving trackTitle replays already-offered EverySong cover with unchanged pixels");

    // Gate 4: Same-track unchanged-mode re-walk preserves live artwork until replacement publishes,
    // or clears when found yields nil outside EverySong.
    choose(SGLockArtworkOff);
    nativeInfoForTrack(@"spotify:track:issue160-rewalk-every", @"Rewalk Every", red, nil);
    sourceFile = nil;
    state = harnessState(@"spotify:track:issue160-rewalk-every", @"Rewalk Every");
    report();
    choose(SGLockArtworkEverySong);
    HARNESS_AWAIT(artwork() != nil && sameImage(preview(artwork()), red));
    id liveCover = artwork();
    startForwardedCapture();
    sourceFile = videoFileA;
    harnessMetadata(@{@"canvas.url": @"https://canvas.invalid/rewalk-every.mp4"});
    reportOnly();
    HARNESS_AWAIT(posterCallbacks.count > 0);
    check(snapshotForwarded().count == 0 && artwork() == liveCover && sameImage(preview(liveCover), red),
          @"issue 160 gate 4: same-track EverySong late-Canvas re-walk keeps live cover attached while poster decodes");
    finishPoster();
    NSArray<NSDictionary *> *rewalkForwarded = snapshotForwarded();
    stopForwardedCapture();
    check(rewalkForwarded.count == 1 && artwork() != nil && artwork() != liveCover
          && [video(artwork()) isEqual:videoFileA] && preview(liveCover) == nil,
          @"issue 160 gate 4: replacement video publishes once and retires the prior cover");

    choose(SGLockArtworkOff);
    nativeInfoForTrack(@"spotify:track:issue160-rewalk-motion", @"Rewalk Motion", red, nil);
    sourceFile = videoFileA;
    state = harnessState(@"spotify:track:issue160-rewalk-motion", @"Rewalk Motion");
    report();
    choose(SGLockArtworkMotion);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPoster();
    id liveMotion = artwork();
    check(liveMotion != nil, @"issue 160 gate 4 setup attaches Motion clip");
    startForwardedCapture();
    sourceFile = videoFileB;
    harnessMetadata(@{@"canvas.url": @"https://canvas.invalid/rewalk-motion.mp4"});
    reportOnly();
    HARNESS_AWAIT(posterCallbacks.count > 0);
    check(snapshotForwarded().count == 0 && artwork() == liveMotion && [video(liveMotion) isEqual:videoFileA],
          @"issue 160 gate 4: same-track Motion re-walk keeps live clip attached until replacement finishes");
    finishPoster();
    stopForwardedCapture();
    id replacedMotion = artwork();
    check(replacedMotion != nil && replacedMotion != liveMotion && [video(replacedMotion) isEqual:videoFileB],
          @"issue 160 gate 4: same-track Motion re-walk replaces live clip when replacement is ready");
    // Re-walk yielding nil under Motion clears the stale live clip.
    harnessMetadata(@{@"album_uri": unavailableAlbum});
    reportOnly();
    check(!artwork() && video(replacedMotion) == nil,
          @"issue 160 gate 4: same-track Motion re-walk yielding nil clears stale live clip");

    choose(SGLockArtworkOff);
    nativeInfoForTrack(@"spotify:track:issue160-rewalk-ml", @"Rewalk ML", red, nil);
    sourceFile = videoFileA;
    state = harnessState(@"spotify:track:issue160-rewalk-ml", @"Rewalk ML");
    harnessLines(@[]);
    report();
    choose(SGLockArtworkMotionLyrics);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPoster();
    id liveML = artwork();
    check(liveML != nil, @"issue 160 gate 4 setup attaches MotionLyrics plain clip");
    startForwardedCapture();
    sourceFile = videoFileB;
    harnessMetadata(@{@"canvas.url": @"https://canvas.invalid/rewalk-ml.mp4"});
    reportOnly();
    HARNESS_AWAIT(posterCallbacks.count > 0);
    check(snapshotForwarded().count == 0 && artwork() == liveML && [video(liveML) isEqual:videoFileA],
          @"issue 160 gate 4: same-track MotionLyrics plain re-walk keeps live clip while replacement decodes");
    finishPoster();
    stopForwardedCapture();
    id replacedML = artwork();
    check(replacedML != nil && replacedML != liveML && [video(replacedML) isEqual:videoFileB],
          @"issue 160 gate 4: same-track MotionLyrics plain re-walk replaces clip when ready");
    harnessMetadata(@{@"album_uri": unavailableAlbum});
    reportOnly();
    check(!artwork() && video(replacedML) == nil,
          @"issue 160 gate 4: same-track MotionLyrics plain re-walk yielding nil clears stale live clip");

    // B1 regression: same-track MotionLyrics re-walk holds the lookup (before found);
    // synced lyrics claiming ownership must immediately retire the retained plain offer and clear motion.
    choose(SGLockArtworkOff);
    nativeInfoForTrack(@"spotify:track:issue160-rewalk-ml-handoff", @"Rewalk ML Handoff", red, nil);
    sourceFile = videoFileA;
    state = harnessState(@"spotify:track:issue160-rewalk-ml-handoff", @"Rewalk ML Handoff");
    harnessLines(@[]);
    report();
    choose(SGLockArtworkMotionLyrics);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPoster();
    id liveHandoff = artwork();
    check(liveHandoff != nil && [video(liveHandoff) isEqual:videoFileA],
          @"issue 160 B1 setup attaches plain MotionLyrics clip");
    harnessHoldLookup = YES;
    sourceFile = videoFileB;
    harnessMetadata(@{@"canvas.url": @"https://canvas.invalid/rewalk-ml-handoff.mp4"});
    reportOnly();
    check(heldLookupCallbacks.count == 1 && posterCallbacks.count == 0
          && artwork() == liveHandoff && [video(liveHandoff) isEqual:videoFileA],
          @"issue 160 B1: held same-track MotionLyrics lookup keeps plain clip live before handoff");
    SGLockMotionShowPlain(YES);
    check(artwork() == liveHandoff && [video(liveHandoff) isEqual:videoFileA],
          @"issue 160 B1: repeated plain demand during held lookup preserves retained plain clip");
    harnessLines(@[lineOf(@"Claimed", 0, 10000)]);
    report();
    check(heldLookupCallbacks.count == 1 && artwork() != nil && artwork() != liveHandoff
          && preview(liveHandoff) == nil && video(liveHandoff) == nil,
          @"issue 160 B1: synced lyrics claiming ownership during held lookup retire retained plain handlers before found");
    SGNowPlayingSetExtras(@"lyrics", nil, nil);
    check(!artwork(),
          @"issue 160 B1: lyrics handoff during held lookup leaves no hidden competing motion owner");
    harnessHoldLookup = NO;
    finishHeldLookup();
    HARNESS_AWAIT(artwork() != nil && [name(artwork()) containsString:videoFileB.lastPathComponent]);
    check(posterCallbacks.count == 0,
          @"issue 160 B1: held lookup completing after lyrics handoff feeds lyrics without reviving plain motion");

    choose(SGLockArtworkOff);
    [NSUserDefaults.standardUserDefaults setVolatileDomain:@{} forName:NSArgumentDomain];
    nativeInfo(nil);
}

static NSUInteger metadataReads;
@interface HarnessCountingTrack : SPTPlayerTrack
@end
@implementation HarnessCountingTrack
- (NSDictionary<NSString *, NSString *> *)metadata {
    metadataReads++;
    return [super metadata];
}
@end

static NSUInteger metadataReadsDuring(void (^work)(void)) {
    Class plain = object_getClass(state.track);
    object_setClass(state.track, HarnessCountingTrack.class);
    metadataReads = 0;
    work();
    object_setClass(state.track, plain);
    return metadataReads;
}

static NSUInteger presentationMetadataReads(void) {
    id<SGPlayerStateObserver> presentation = nil;
    for (id<SGPlayerStateObserver> observer in observers.allObjects) {
        if ([observer isKindOfClass:NSClassFromString(@"SGLockMotionPresentation")]) presentation = observer;
    }
    if (!presentation) HARNESS_FAIL(@"the lock motion presentation observes the player");
    return metadataReadsDuring(^{ [presentation playerStateDidReport:state]; });
}

static void inactiveMotionMetadataChecks(void) {
    // Undarkened, so the published preview's pixels are the late cover's own.
    background(@{@"darkness": @0});
    supported = @[MPNowPlayingInfoProperty3x4AnimatedArtwork];
    nativeInfo(nil);
    track(@"inactive-motion-metadata", SGLockArtworkOff, nil, @[]);
    harnessMetadata(@{@"album_title": @"Inactive"});
    check(presentationMetadataReads() == 0, @"Off: a same-track report does not read track metadata for motion");
    choose(SGLockArtworkLyrics);
    check(presentationMetadataReads() == 0, @"Lyrics: a same-track report does not read track metadata for motion");

    choose(SGLockArtworkOff);
    harnessMetadata(@{});
    // With the lookup held no fallback cover is pending, so only picture resolution reads metadata.
    harnessHoldLookup = YES;
    choose(SGLockArtworkEverySong);
    check(heldLookupCallbacks.count == 1, @"Every song: the same-track motion lookup is held");
    harnessMetadata(@{@"image_xlarge_url": coverURL(@"inactive-motion-late")});
    check(presentationMetadataReads() == 1, @"Every song: a paused report with a late picture reads track metadata once");
    check(presentationMetadataReads() == 0, @"Every song: once the track names its picture, later reports do not read it again");
    harnessHoldLookup = NO;
    finishHeldLookup();
    coverMetadata(@"inactive-motion-late");
    finishCover(@"inactive-motion-late", red);
    check(await(^BOOL { return artwork() && sameImage(preview(artwork()), red); }),
          @"Every song enabled on the same track after Off and Lyrics recovers the late metadata cover");

    choose(SGLockArtworkOff);
    check(!artwork(), @"switching Every song off takes its published motion away");
    [NSUserDefaults.standardUserDefaults setVolatileDomain:@{} forName:NSArgumentDomain];
    nativeInfo(nil);
}

void artworkChecks(void) {
    red = image(UIColor.redColor);
    blue = image(UIColor.blueColor);
    extern BOOL harnessCoverRevisions(UIImage *, UIImage *);
    check(harnessCoverRevisions(red, blue), @"stable cover reuses its digest; the pixels identify it across revisions");
    check(lookups == 1, @"lock-screen startup looks up the already-playing track");
    report();
    check(lookups == 1, @"the first ordinary report does not repeat the startup lookup");
    supported = @[MPNowPlayingInfoProperty3x4AnimatedArtwork];
    nativeInfo(nil);
    check(await(^BOOL { return posterCallbacks.count > 0; }), @"startup clip reaches presentation when capabilities arrive");
    finishPoster();
    check([video(artwork()) isEqual:sourceFile], @"the already-playing track supplies the lock-screen video");
    choose(SGLockArtworkOff);
    // A defaults write while both presenters remain off must not enumerate preferences.
    Method dictionary = class_getInstanceMethod(NSUserDefaults.standardUserDefaults.class, @selector(dictionaryRepresentation));
    IMP original = method_getImplementation(dictionary);
    __block NSUInteger snapshots = 0;
    IMP counted = imp_implementationWithBlock(^NSDictionary *(id store) {
        snapshots++;
        return ((id (*)(id, SEL))original)(store, @selector(dictionaryRepresentation));
    });
    method_setImplementation(dictionary, counted);
    dispatch_group_t idleWrite = dispatch_group_create();
    dispatch_group_async(idleWrite, dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
        countingPoster = YES;
        [NSNotificationCenter.defaultCenter postNotificationName:NSUserDefaultsDidChangeNotification object:nil];
        countingPoster = NO;
    });
    dispatch_group_wait(idleWrite, DISPATCH_TIME_FOREVER);
    check(posterHandoffs == 0, @"Off-to-Off background write queues no artwork work on main");
    drainMain();
    method_setImplementation(dictionary, original);
    imp_removeBlock(counted);
    check(!snapshots, @"unrelated defaults change with artwork Off reads no defaults dictionary");
    UIImage *safe = image([UIColor colorWithRed:24 / 255. green:24 / 255. blue:27 / 255. alpha:1]);
    background(@{@"darkness": @0});
    runFor(.2);
    NSURL *file = [cacheRoot URLByAppendingPathComponent:@"source.mp4"];
    NSArray *lines = @[lineOf(@"First", 0, 10000), lineOf(@"Second", 12000, 20000)];
    supported = @[MPNowPlayingInfoProperty3x4AnimatedArtwork];
    nativeInfo(nil);
    drainMain();

    // A whole burst on a posting thread must return without waiting for main, and emit just once.
    __block NSUInteger notifications = 0;
    id token = [NSNotificationCenter.defaultCenter addObserverForName:SGNowPlayingInfoDidChangeNotification object:nil queue:nil
        usingBlock:^(NSNotification *note) {
            check(NSThread.isMainThread, @"now-playing notification is delivered on main");
            notifications++;
        }];
    dispatch_semaphore_t posted = dispatch_semaphore_create(0);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
        for (NSUInteger i = 0; i < 20; i++) nativeInfo(nil);
        dispatch_semaphore_signal(posted);
    });
    check(dispatch_semaphore_wait(posted, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          @"background now-playing setters never wait for main");
    HARNESS_AWAIT(notifications != 0);
    check(notifications == 1, @"native now-playing notification burst is coalesced");
    SGNowPlayingSetExtras(@"test", @{@"test": @YES}, @"Song");
    SGNowPlayingSetExtras(@"test", nil, nil);
    drainMain();
    check(notifications == 1, @"extras resends do not generate notifications");
    [NSNotificationCenter.defaultCenter removeObserver:token];

    track(@"poster-race", SGLockArtworkMotionLyrics, file, @[]);
    SGLockMotionShowPlain(YES);
    harnessLines(lines);
    report();
    id lyric = artwork();
    check(lyric != nil, @"lyrics take ownership while the plain poster is pending");
    finishPoster();
    check(artwork() == lyric, @"late plain poster cannot replace lyric artwork");
    SGNowPlayingSetExtras(@"lyrics", nil, nil);
    check(!artwork(), @"late plain poster did not leave a hidden competing motion owner");

    track(@"poster-toggle", SGLockArtworkMotionLyrics, file, @[]);
    SGLockMotionShowPlain(YES);
    SGLockMotionShowPlain(NO);
    SGLockMotionShowPlain(YES);
    finishPoster();
    check(!artwork(), @"plain-to-lyrics-to-plain rejects the first poster generation");
    finishPoster();
    check(artwork() != nil, @"plain-to-lyrics-to-plain accepts the current poster");

    track(@"poster-old-track", SGLockArtworkMotion, file, @[]);
    choose(SGLockArtworkOff);
    finishPoster();
    check(!artwork(), @"a choice change invalidates an in-flight poster");
    track(@"poster-track-a", SGLockArtworkMotion, file, @[]);
    state = harnessState(@"poster-track-b", @"Song");
    report();
    finishPoster();
    check(!artwork(), @"a same-title track change invalidates the old poster");
    finishPoster();
    check(artwork() != nil, @"the new track's poster still publishes");

    supported = @[];
    track(@"late-capability", SGLockArtworkMotion, file, @[]);
    NSUInteger fetched = lookups, decoded = posters, sets = harnessSets();
    for (NSUInteger i = 0; i < 5; i++) { nativeInfo(nil); drainMain(); }
    check(lookups == fetched && posters == decoded && !artwork(),
          @"unsupported capability does not refetch, decode or publish on repeated updates");
    runFor(0.1);
    check(harnessSets() == sets + 5, @"unsupported capability creates no polling/resend loop");
    supported = @[MPNowPlayingInfoProperty3x4AnimatedArtwork];
    nativeInfo(nil);
    HARNESS_AWAIT(posterCallbacks.count);
    finishPoster();
    check(artwork() && lookups == fetched, @"late capability publishes the same track without downloading again");
    sets = harnessSets();
    runFor(0.1);
    check(harnessSets() == sets, @"recovered publication does not recursively resend");

    supported = @[];
    track(@"cancel-pending", SGLockArtworkMotion, file, @[]);
    decoded = posters;
    choose(SGLockArtworkOff);
    supported = @[MPNowPlayingInfoProperty3x4AnimatedArtwork];
    nativeInfo(nil);
    drainMain();
    check(!artwork() && posters == decoded, @"disabled artwork cannot revive a capability-waiting offer");

    supported = @[];
    track(@"plain-capability", SGLockArtworkMotionLyrics, file, @[]);
    SGLockMotionShowPlain(YES);
    decoded = posters;
    harnessLines(lines);
    report();
    lyric = artwork();
    supported = @[MPNowPlayingInfoProperty3x4AnimatedArtwork];
    nativeInfo(nil);
    drainMain();
    check(artwork() == lyric && posters == decoded, @"lyrics ownership cancels a capability-waiting plain offer");

    supported = @[];
    track(@"plain-late-capability", SGLockArtworkMotionLyrics, file, @[]);
    SGLockMotionShowPlain(YES);
    fetched = lookups;
    supported = @[MPNowPlayingInfoProperty3x4AnimatedArtwork];
    nativeInfo(nil);
    HARNESS_AWAIT(posterCallbacks.count);
    finishPoster();
    check(artwork() && lookups == fetched, @"plain motion recovers late capability without a new lookup");

    nativeInfo(nil);
    drainMain();
    NSUInteger prepared = preparations();
    dispatch_semaphore_t entered = dispatch_semaphore_create(0), release = dispatch_semaphore_create(0);
    @synchronized (cacheRoot) {
        heldPicture = @"cover-during-render";
        renderEntered = entered;
        renderRelease = release;
        renderGateTimedOut = NO;
    }
    track(@"cover-during-render", SGLockArtworkEverySong, nil, @[]);
    check(dispatch_semaphore_wait(entered, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          @"coverless background worker is held before rendering");
    fetched = lookups;
    __block BOOL coverInfoDelivered = NO;
    id coverInfoToken = [NSNotificationCenter.defaultCenter addObserverForName:SGNowPlayingInfoDidChangeNotification object:nil queue:nil
        usingBlock:^(NSNotification *note) { coverInfoDelivered = YES; }];
    // While the authoritative URL is loading, even a new native object is only a fallback.
    coverMetadata(@"cover-during-render");
    nativeInfo(blue);
    check(await(^BOOL { return coverInfoDelivered; }), @"late-cover info is delivered while the worker is held");
    [NSNotificationCenter.defaultCenter removeObserver:coverInfoToken];
    finishCover(@"cover-during-render", red);
    sets = harnessSets();
    dispatch_semaphore_signal(release);
    // Either cancelling the safe render or publishing it before recovery is valid.
    check(await(^BOOL { return artwork() && sameImage(preview(artwork()), red); }),
          @"cover arriving during rendering recovers the paused track without another native event");
    check(sameImage(preview(artwork()), red), @"recovered in-flight cover is the real album image");
    check(sameImage([UIImage imageWithContentsOfFile:video(artwork()).path], red),
          @"in-flight correction reaches the lazy video without another event");
    runFor(.1);
    check(preparations() <= prepared + 2 && harnessSets() <= sets + 2 && lookups == fetched,
          [NSString stringWithFormat:@"in-flight recovery stays bounded with no source re-download (renders +%lu, sets +%lu, lookups +%lu)",
              (unsigned long)(preparations() - prepared), (unsigned long)(harnessSets() - sets), (unsigned long)(lookups - fetched)]);
    @synchronized (cacheRoot) { check(!renderGateTimedOut, @"held render was explicitly released, not timed out"); }

    nativeInfo(nil);
    drainMain();
    prepared = preparations();
    // Issue #179: when metadata already supplies a cover URL, wait for the in-flight download
    // instead of prematurely publishing a blank no-cover offer.
    choose(SGLockArtworkOff);
    nativeInfo(nil);
    state = harnessState(@"cover-in-flight-url", @"Song");
    harnessMetadata(@{@"image_xlarge_url": coverURL(@"cover-in-flight-url")});
    report();
    choose(SGLockArtworkEverySong);
    check(await(^BOOL { return coverRequests[coverURL(@"cover-in-flight-url")] != nil; }),
          @"in-flight cover URL request starts for Every song");
    runFor(0.08);
    check(artwork() == nil, @"Every song does not publish a blank no-cover offer while cover URL is in flight");
    finishCover(@"cover-in-flight-url", red);
    check(await(^BOOL { return artwork() && sameImage(preview(artwork()), red); }),
          @"Every song publishes real cover directly once in-flight URL completes");
    // If an in-flight cover URL fails, fall back to the safe no-cover offer.
    choose(SGLockArtworkOff);
    nativeInfo(nil);
    state = harnessState(@"cover-in-flight-fail", @"Song");
    harnessMetadata(@{@"image_xlarge_url": coverURL(@"cover-in-flight-fail")});
    report();
    choose(SGLockArtworkEverySong);
    check(await(^BOOL { return coverRequests[coverURL(@"cover-in-flight-fail")] != nil; }),
          @"failing cover URL request starts");
    finishCover(@"cover-in-flight-fail", nil);
    finishCover(@"cover-in-flight-fail", nil);
    check(await(^BOOL { return artwork() != nil; }),
          @"failed cover URL falls back to safe no-cover offer");

    nativeInfo(nil);
    drainMain();
    prepared = preparations();
    track(@"cover-never-arrives", SGLockArtworkEverySong, nil, @[]);
    check(await(^BOOL { return artwork() != nil; }), @"permanently coverless track publishes its safe fallback");
    fetched = lookups;
    sets = harnessSets();
    for (NSUInteger i = 0; i < 5; i++) nativeInfo(nil);
    runFor(.1);
    check(preparations() == prepared + 1 && harnessSets() == sets + 5 && lookups == fetched,
          @"a cover that never arrives stays bounded across completion and later native updates");

    nativeInfo(red);
    track(@"native-first", SGLockArtworkEverySong, nil, @[]);
    check(await(^BOOL { return artwork() != nil; }), @"native-first track publishes without another event");
    check(sameImage(preview(artwork()), red), @"cover installed before the player observer is accepted");
    state = harnessState(@"player-first-same-title", @"Song");
    report();
    check(await(^BOOL { return artwork() != nil; }), @"same-title player-first switch offers provisional pixels");
    check(sameImage(preview(artwork()), red), @"predecessor pixels may be provisional until a corrective signal");
    id provisional = artwork();
    lastCoverRequest = CGSizeZero;
    nativeInfo(blue);
    check(await(^BOOL { return artwork() && sameImage(preview(artwork()), blue); }),
          @"paused same-title track replaces predecessor pixels on a new native object");
    check(lastCoverRequest.width == 32 && lastCoverRequest.height == 32,
          @"native fallback requests the full cover raster");
    check(sameImage([UIImage imageWithContentsOfFile:video(artwork()).path], blue),
          @"native-only current cover reaches the lazy video");
    check(preview(provisional) == nil && video(provisional) == nil,
          @"native replacement retires stale preview and lazy video work");

    MPMediaItemArtwork *sameNative = MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo[MPMediaItemPropertyArtwork];
    id sameOffer = artwork();
    NSUInteger acquired = nativeAcquisitions, loaded = coverLoads;
    prepared = preparations(); sets = harnessSets(); fetched = lookups;
    for (NSUInteger i = 0; i < 5; i++) { nativeArtworkInfo(sameNative); drainMain(); }
    check(nativeAcquisitions == acquired && preparations() == prepared && harnessSets() == sets + 5
          && lookups == fetched && coverLoads == loaded,
          @"same-object elapsed updates do not reacquire, render, publish or download");
    for (NSUInteger i = 0; i < 5; i++) nativeInfo(blue);
    runFor(.1);
    check(artwork() == sameOffer && sameImage(preview(sameOffer), blue) && preparations() <= prepared + 2
          && lookups == fetched && coverLoads == loaded,
          @"identical-pixel wrappers coalesce without republishing or retiring lazy work");

    supported = @[];
    nativeInfo(red);
    drainMain();
    prepared = preparations(); acquired = nativeAcquisitions;
    for (NSUInteger i = 0; i < 5; i++) { reportOnly(); drainMain(); }
    check(preparations() == prepared && nativeAcquisitions == acquired,
          @"lost cover capability does not acquire or prepare repeatedly");
    supported = @[MPNowPlayingInfoProperty3x4AnimatedArtwork];
    reportOnly();
    check(await(^BOOL { return artwork() && sameImage(preview(artwork()), red); }),
          @"restored cover capability consumes the latest native object");

    track(@"spotify:local:Artist:Album:Native-only:123", SGLockArtworkEverySong, nil, @[]);
    harnessMetadata(@{@"image_url": @"spotify:localfileimage:%2Fvar%2Fmobile%2FMedia%2Foriginal-album.jpg"});
    reportOnly();
    nativeInfo(blue);
    check(await(^BOOL { return artwork() && sameImage(preview(artwork()), blue); }),
          @"original local asset URI metadata keeps the native cover");

    nativeInfo(red);
    track(@"offline-native-cover", SGLockArtworkEverySong, nil, @[]);
    coverMetadata(@"offline-unavailable");
    nativeInfo(blue);
    check(await(^BOOL { return artwork() && sameImage(preview(artwork()), blue); }),
          @"native cover publishes while the URL request is deliberately unresolved");
    finishCover(@"offline-unavailable", nil);
    finishCover(@"offline-unavailable", nil);
    check(await(^BOOL { return artwork() && sameImage(preview(artwork()), blue); }),
          @"exhausted offline URL load preserves the available native cover");
    nativeInfo(red);
    check(await(^BOOL { return artwork() && sameImage(preview(artwork()), red); }),
          @"new native artwork still replaces the cover after URL failure");
    choose(SGLockArtworkOff);
    choose(SGLockArtworkEverySong);
    finishCover(@"offline-unavailable", nil);
    finishCover(@"offline-unavailable", nil);
    check(await(^BOOL { return artwork() && sameImage(preview(artwork()), red); }),
          @"same-track restart reacquires available native cover");

    coverMetadata(@"stale-native-track");
    check(await(^BOOL { return coverRequests[coverURL(@"stale-native-track")] != nil; }),
          @"prior-track URL request is held");
    track(@"current-native-track", SGLockArtworkEverySong, nil, @[]);
    nativeInfo(blue);
    check(await(^BOOL { return artwork() && sameImage(preview(artwork()), blue); }),
          @"new track publishes native pixels without waiting for the prior request");
    finishCover(@"stale-native-track", red);
    check(sameImage(preview(artwork()), blue), @"stale prior-track URL completion cannot replace current native pixels");
    coverMetadata(@"disabled-native-track");
    check(await(^BOOL { return coverRequests[coverURL(@"disabled-native-track")] != nil; }),
          @"current URL request starts before disabling");
    choose(SGLockArtworkOff);
    prepared = preparations(); loaded = coverLoads;
    finishCover(@"disabled-native-track", red);
    for (NSUInteger i = 0; i < 5; i++) nativeArtworkInfo(sameNative);
    drainMain();
    check(!artwork() && preparations() == prepared && coverLoads == loaded,
          @"disabled fallback cannot acquire, prepare or revive from late native or URL events");

    nativeInfo(blue);
    track(@"revised-url-native-fallback", SGLockArtworkEverySong, nil, @[]);
    check(await(^BOOL { return artwork() != nil; }), @"native B publishes before URL A completes");
    id nativeB = artwork();
    check(sameImage(preview(nativeB), blue), @"the provisional native B cover has blue pixels");
    coverMetadata(@"revised-url-A");
    finishCover(@"revised-url-A", red);
    check(await(^BOOL { return artwork() && ![name(artwork()) isEqual:name(nativeB)]; }),
          @"URL A replaces provisional native B");
    check(sameImage(preview(artwork()), red), @"successful URL A supplies red pixels");
    // No new native object or notification: changing only the URI source must make the
    // still-available B object eligible again, even after it was superseded by URL A.
    coverMetadata(@"revised-url-B");
    finishCover(@"revised-url-B", nil);
    finishCover(@"revised-url-B", nil);
    check(await(^BOOL { return [name(artwork()) isEqual:name(nativeB)]; }),
          @"failed revised URL B restores the unchanged native B object");
    check(sameImage(preview(artwork()), blue), @"revised-source failure keeps native B in the preview");
    check(sameImage([UIImage imageWithContentsOfFile:video(artwork()).path], blue),
          @"revised-source failure keeps native B in the lazy video");

    supported = @[];
    nativeInfo(nil);
    track(@"fluid-late", SGLockArtworkEverySong, nil, @[]);
    fetched = lookups;
    supported = @[MPNowPlayingInfoProperty3x4AnimatedArtwork];
    nativeInfo(nil);
    HARNESS_AWAIT(artwork() != nil);
    id safeFallback = artwork();
    check(safeFallback != nil, @"Every song offers a safe selected fallback before the cover arrives");
    lastCoverRequest = CGSizeZero;
    coverMetadata(@"fluid-late");
    nativeInfo(blue); // the URL load remains primary even when a new native object is available
    finishCover(@"fluid-late", red);
    check(await(^BOOL { return artwork() && sameImage(preview(artwork()), red); }),
          @"paused metadata cover changes Every song's identity without another native event");
    id fluid = artwork();
    check(fluid && lookups == fetched, @"paused late cover recovers Every song without a new lookup");
    check(![name(fluid) isEqual:name(safeFallback)], @"late cover does not reuse the no-cover fallback's disk identity");
    // Native is immediate, but the completed URI result owns the final pixels.
    UIImage *fluidPreview = preview(fluid);
    Preview fluidRequest = objc_getAssociatedObject(fluid, &previewKey);
    __block UIImage *unalignedPreview;
    fluidRequest(CGSizeMake(25, 33), ^(UIImage *value) { unalignedPreview = value; });
    check(unalignedPreview && sameImage(unalignedPreview, fluidPreview)
          && CGImageGetWidth(unalignedPreview.CGImage) * 4 == CGImageGetHeight(unalignedPreview.CGImage) * 3,
          @"Every song returns its ready exact-ratio raster even for an unaligned request");
    check(CGSizeEqualToSize(lastCoverRequest, CGSizeMake(32, 32))
          && CGImageGetWidth(fluidPreview.CGImage) == 24 && CGImageGetHeight(fluidPreview.CGImage) == 32,
          @"native acquisition and authoritative rendering use the intended full raster");
    nativeInfo(blue);
    drainMain();
    check(artwork() == fluid, @"later native notifications cannot downgrade a successful URI cover");
    check(sameImage(preview(fluid), red), @"lazy fluid preview retains the offered cover");
    NSURL *fluidFile = video(fluid);
    check(sameImage(red, [UIImage imageWithContentsOfFile:fluidFile.path]),
          @"lazy fluid video uses the offered cover");

    fetched = lookups;
    entered = dispatch_semaphore_create(0);
    release = dispatch_semaphore_create(0);
    @synchronized (cacheRoot) {
        heldPicture = @"fluid-late";
        renderEntered = entered;
        renderRelease = release;
        renderGateTimedOut = NO;
    }
    background(@{@"mode": @4, @"darkness": @0, @"color": @0x0000FF});
    // Defaults delivery hops to main, debounces, then renders on the worker.
    // Clearing the old offer is observable before the replacement is ready.
    check(await(^BOOL { @synchronized (cacheRoot) { return heldPicture == nil; } }),
          @"paused Every song settings render reaches the controlled worker gate");
    check(!artwork(), @"settings change clears the old offer while its replacement is still rendering");
    dispatch_semaphore_signal(release);
    check(await(^BOOL { return artwork() && ![name(artwork()) isEqual:name(fluid)]; }),
          @"paused Every song publishes the replacement after the settings render completes");
    id solid = artwork();
    check(solid && ![name(solid) isEqual:name(fluid)] && lookups == fetched,
          @"paused Every song background changes identity without a source lookup");
    @synchronized (cacheRoot) { check(!renderGateTimedOut, @"settings render was explicitly released, not timed out"); }
    check(sameImage(preview(solid), blue), @"Every song uses the selected solid color");
    check(preview(fluid) == nil, @"old fallback request cannot return a stale preview after settings change");
    background(@{@"mode": @0, @"darkness": @0});
    check(await(^BOOL { return artwork() && ![name(artwork()) isEqual:name(solid)]; }),
          @"Every song restores the cover background before the next case");

    nativeInfo(nil);
    track(@"lyrics-late-cover", SGLockArtworkLyrics, nil, lines);
    id empty = artwork();
    check(sameImage(preview(empty), safe), @"coverless lyric preview uses the shared safe backdrop");
    NSURL *emptyFile = video(empty);
    check(emptyFile != nil, @"coverless lyric video is cached on disk");
    NSData *legacyRows = [NSJSONSerialization dataWithJSONObject:@[@[@"First", @0, @10000, @10000],
        @[@"Second", @12000, @20000, @20000]] options:0 error:nil];
    check([name(empty) containsString:[NSString stringWithFormat:@"-%@-", HarnessLegacySHA256(legacyRows)]],
          @"lyric timing fingerprint preserves its original SHA-256 identity");
    NSString *legacyClip = [HarnessLegacySHA256([name(empty) dataUsingEncoding:NSUTF8StringEncoding]) stringByAppendingPathExtension:@"mp4"];
    check([emptyFile.lastPathComponent isEqual:legacyClip], @"lyric clip filename preserves its original SHA-256 identity");
    // A fresh report draws the next line ahead while requests are recent.
    position = 12000;
    report();
    position = 0;
    report();
    UIImage *lyricPoster = bandedPoster(24, 4);
    nativeInfo(lyricPoster);
    coverMetadata(@"lyrics-late-cover");
    finishCover(@"lyrics-late-cover", lyricPoster);
    HARNESS_AWAIT(artwork() && ![name(artwork()) isEqual:name(empty)]);
    id covered = artwork();
    check(covered && ![name(covered) isEqual:name(empty)], @"paused late cover changes the current render identity");
    check(sameImage(preview(covered), lyricPoster), @"late cover replaces the cached current preview");
    NSURL *coveredFile = video(covered);
    check(coveredFile && ![coveredFile isEqual:emptyFile]
          && [NSFileManager.defaultManager fileExistsAtPath:emptyFile.path],
          @"late cover uses a distinct disk file while the coverless file still exists");
    check(sameImage(lyricPoster, [UIImage imageWithContentsOfFile:coveredFile.path]),
          @"the new disk file contains the real cover");
    MPMediaItemArtwork *nativeCoverObject = MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo[MPMediaItemPropertyArtwork];
    MPMediaItemArtwork *lyricCover = harnessSystem()[MPMediaItemPropertyArtwork];
    check(nativeCoverObject && nativeCoverObject != lyricCover, @"lyrics supply the ordinary artwork by default");
    checkFractionalStill(lyricCover);
    UIImage *widget = [lyricCover imageWithSize:CGSizeMake(24, 24)];
    check(CGSizeEqualToSize(lyricCover.bounds.size, CGSizeMake(32, 32)) &&
          CGSizeEqualToSize(widget.size, CGSizeMake(24, 24)) && sameImage(widget, blue),
          @"the lyric still supplies square artwork to the widget");
    check(CGSizeEqualToSize(preview(covered).size, CGSizeMake(24, 32)),
          @"a square widget request leaves the animated lyric preview in portrait");
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    NSDictionary *originalDomain = [prefs volatileDomainForName:NSArgumentDomain];
    NSMutableDictionary *keepDomain = [originalDomain mutableCopy];
    keepDomain[SGKeyLockScreenKeepWidgetCover] = @YES;
    [prefs setVolatileDomain:keepDomain forName:NSArgumentDomain];
    [NSNotificationCenter.defaultCenter postNotificationName:NSUserDefaultsDidChangeNotification object:nil];
    HARNESS_AWAIT(harnessSystem()[MPMediaItemPropertyArtwork] == nativeCoverObject);
    check([name(artwork()) isEqual:name(covered)] && [video(artwork()) isEqual:coveredFile],
          @"keeping the widget cover preserves the paused line's animated offer and video");
    [prefs setVolatileDomain:originalDomain forName:NSArgumentDomain];
    [NSNotificationCenter.defaultCenter postNotificationName:NSUserDefaultsDidChangeNotification object:nil];
    HARNESS_AWAIT(harnessSystem()[MPMediaItemPropertyArtwork] != nativeCoverObject && harnessSystem()[MPMediaItemPropertyArtwork]);
    check([name(artwork()) isEqual:name(covered)] && MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo[MPMediaItemPropertyArtwork] == nativeCoverObject,
          @"switching back restores the lyric still and retains the native source cover");
    position = 12000;
    report();
    id next = artwork();
    check(sameImage(preview(next), lyricPoster), @"prefetched next preview uses the real-cover identity");
    NSURL *nextFile = video(next);
    check(sameImage(lyricPoster, [UIImage imageWithContentsOfFile:nextFile.path]),
          @"prefetched next disk clip uses the real-cover identity");
    sets = harnessSets();
    nativeInfo(lyricPoster);
    drainMain();
    check(harnessSets() == sets + 1, @"unchanged cover/line does not republish or loop");
    position = 0;
    report();
    id previousStyle = artwork();
    sets = harnessSets();
    fetched = lookups;
    for (NSUInteger i = 0; i < 20; i++) background(@{@"mode": @4, @"darkness": @0, @"color": @(0x0000FF + i)});
    HARNESS_AWAIT(artwork() && ![name(artwork()) isEqual:name(previousStyle)]);
    id changedStyle = artwork();
    check(changedStyle && ![name(changedStyle) isEqual:name(previousStyle)] && lookups == fetched,
          @"paused lyric background changes current render identity without downloading");
    check(harnessSets() <= sets + 2, @"slider burst coalesces to one clear and one publication");
    check(preview(previousStyle) == nil && video(previousStyle) == nil, @"stale lyric requests are cancelled after a style change");
    NSURL *styleFile = video(changedStyle);
    check(styleFile && ![styleFile isEqual:coveredFile], @"style change creates a distinct current disk clip");
    position = 12000;
    report();
    NSURL *styleNext = video(artwork());
    check(styleNext && ![styleNext isEqual:nextFile], @"style change creates a distinct prefetched disk clip");
    id beforeResize = artwork();
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSDictionary *savedDomain = [defaults volatileDomainForName:NSArgumentDomain];
    NSMutableDictionary *resized = [savedDomain mutableCopy];
    resized[SGKeyLockScreenLyricsSize] = @(SGLyricsClipTextLarge);
    [defaults setVolatileDomain:resized forName:NSArgumentDomain];
    [NSNotificationCenter.defaultCenter postNotificationName:NSUserDefaultsDidChangeNotification object:nil];
    HARNESS_AWAIT(artwork() && [name(artwork()) containsString:@"z2"]);
    NSURL *largerFile = video(artwork());
    check(state.isPaused && largerFile && ![largerFile isEqual:styleNext] && !preview(beforeResize),
          @"changing text size while paused replaces the current clip and retires its old preview");
    choose(SGLockArtworkOff);
    [defaults setVolatileDomain:savedDomain forName:NSArgumentDomain];
    nativeInfo(nil);
    drainMain();
    check(!artwork(), @"late now-playing info cannot revive disabled lyrics");

    SGKaraokeLine *spoken = lineOf(@"原文", 0, 10000);
    spoken.pronunciation = lineOf(@"first reading", 0, 10000);
    harnessReading(SGRLyricsReadingSource, YES);
    extern atomic_uint harnessReadingHashes;
    unsigned beforeReading = atomic_load(&harnessReadingHashes);
    track(@"reading-revision", SGLockArtworkLyrics, nil, @[spoken]);
    id firstReading = artwork();
    video(firstReading);
    unsigned hashes = atomic_load(&harnessReadingHashes);
    check(hashes > beforeReading, @"the initial song reading computes its digest");
    for (NSUInteger i = 0; i < 10; i++) report();
    check(atomic_load(&harnessReadingHashes) == hashes, @"position reports reuse the unchanged song reading digest");
    // The view's observer may apply the saved reading after the artwork observer is called.
    [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsAIResultDidChangeNotification object:@"reading-revision"];
    spoken.pronunciation = lineOf(@"replacement reading", 0, 10000);
    check(await(^BOOL { return artwork() != firstReading; }), @"AI pronunciation edit refreshes the paused artwork");
    id replacementReading = artwork();
    video(replacementReading);
    check([encodedLines containsObject:@"replacement reading"] && video(firstReading) == nil,
          @"source pronunciation replacement renders new words and cancels the old clip");
    harnessSongLanguage = @"ja";
    [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsLanguageDidChangeNotification object:@"reading-revision"];
    check(video(replacementReading) == nil && video(artwork()) != nil,
          @"song language change retires pending pronunciation clips while paused");
    harnessSongLanguage = nil;
    harnessReading(SGRLyricsReadingNone, NO);
    choose(SGLockArtworkOff);

    background(@{@"darkness": @0});
    runFor(.2);
    // A non-nil native placeholder is not a missing image. The old test supplied nil,
    // so it never exposed the first-image-wins latch or the title-only identity.
    UIImage *placeholder = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(24, 32)]
        imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [UIColor.blackColor setFill];
            UIRectFill(CGRectMake(0, 0, 24, 32));
            [[[UIImage systemImageNamed:@"photo"] imageWithTintColor:UIColor.grayColor
                renderingMode:UIImageRenderingModeAlwaysOriginal] drawInRect:CGRectMake(0, 4, 24, 24)];
        }];
    nativeInfo(placeholder);
    track(@"source-placeholder", SGLockArtworkLyrics, nil, lines);
    check(state.isPaused, @"metadata-only artwork regression runs with the lyric timer stopped");
    coverMetadata(@"source-real");
    check(await(^BOOL { return coverRequests[coverURL(@"source-real")] != nil; }),
          @"paused report-only late metadata starts a cover load without a native info update");
    HARNESS_AWAIT(artwork() != nil);
    id pending = artwork();
    check(sameImage(preview(pending), safe), @"native placeholder never enters the lyric preview while metadata cover loads");
    NSURL *pendingFile = video(pending);
    check(sameImage([UIImage imageWithContentsOfFile:pendingFile.path], safe),
          @"native placeholder never enters the lyric disk clip");
    finishCover(@"source-real", red);
    HARNESS_AWAIT(artwork() && ![name(artwork()) isEqual:name(pending)]);
    id resolved = artwork();
    check(![name(resolved) isEqual:name(pending)] && sameImage(preview(resolved), red),
          @"metadata real cover replaces fallback even while native artwork remains a placeholder");
    check(sameImage([UIImage imageWithContentsOfFile:video(resolved).path], red),
          @"metadata real cover reaches the disk clip");
    position = 12000;
    report();
    check(sameImage(preview(artwork()), red), @"metadata real cover reaches the prefetched next line");

    nativeInfo(red); // Previous track's real cover, same title as the next track.
    track(@"source-old", SGLockArtworkLyrics, nil, lines);
    coverMetadata(@"source-old");
    check(await(^BOOL { return coverRequests[coverURL(@"source-old")] != nil; }), @"old track cover request is held");
    state = harnessState(@"source-new", @"Song");
    report();
    coverMetadata(@"source-new");
    check(sameImage(preview(artwork()), safe), @"same-title track never inherits native artwork from the previous URI");
    finishCover(@"source-new", blue);
    HARNESS_AWAIT(artwork() && sameImage(preview(artwork()), blue));
    finishCover(@"source-old", red);
    check(sameImage(preview(artwork()), blue), @"late old-URI completion cannot replace the current cover");

    coverMetadata(@"source-revised-old");
    check(await(^BOOL { return coverRequests[coverURL(@"source-revised-old")] != nil; }),
          @"paused report-only revised metadata starts a cover load without a native info update");
    coverMetadata(@"source-revised-new");
    finishCover(@"source-revised-new", red);
    HARNESS_AWAIT(artwork() && sameImage(preview(artwork()), red));
    finishCover(@"source-revised-old", blue);
    check(sameImage(preview(artwork()), red), @"late old-URL completion cannot replace revised metadata for the same URI");
    coverMetadata(@"source-unavailable");
    finishCover(@"source-unavailable", nil);
    check(sameImage(preview(artwork()), safe), @"failed authoritative artwork uses dark fallback, not native placeholder or stale cover");
    // The approved retry contract: that first failure asks once more for the same source.
    check(await(^BOOL { return coverRequests[coverURL(@"source-unavailable")] != nil; }),
          @"a failed authoritative load makes exactly one retry");
    check(sameImage(preview(artwork()), safe), @"the solid fallback stays while the retry loads");
    finishCover(@"source-unavailable", nil);
    NSUInteger loads = coverLoads;
    for (NSUInteger i = 0; i < 5; i++) { report(); nativeInfo(placeholder); }
    runFor(.2);
    check(coverLoads == loads && coverRequests.count == 0,
          @"an exhausted retry budget keeps the solid fallback without further requests");

    // A transient failure recovers on the retry, while the player is paused.
    coverMetadata(@"source-transient");
    finishCover(@"source-transient", nil);
    check(await(^BOOL { return coverRequests[coverURL(@"source-transient")] != nil; }),
          @"a paused transient cover failure is retried once");
    id transientFallback = artwork();
    check(sameImage(preview(transientFallback), safe), @"the paused line keeps the solid fallback during the retry");
    finishCover(@"source-transient", red);
    // The recovered cover is decoded and republished off the main queue; a slow runner can take past
    // finishCover's short settle, so wait for the new artwork rather than a fixed delay.
    check(await(^BOOL { return ![name(artwork()) isEqual:name(transientFallback)]; }) && sameImage(preview(artwork()), red),
          @"a paused line recovers its cover when the retry succeeds");
    check(sameImage([UIImage imageWithContentsOfFile:video(artwork()).path], red),
          @"the recovered retry cover reaches the paused disk clip");

    // A new source URL during the old retry retires that retry, which cannot paint over the new cover.
    coverMetadata(@"source-retry-old");
    finishCover(@"source-retry-old", nil);
    check(await(^BOOL { return coverRequests[coverURL(@"source-retry-old")] != nil; }),
          @"the old source's retry is in flight");
    coverMetadata(@"source-retry-new");
    finishCover(@"source-retry-new", blue);
    HARNESS_AWAIT(artwork() && sameImage(preview(artwork()), blue));
    check(sameImage(preview(artwork()), blue), @"the revised source URL shows its own cover while the old retry is pending");
    finishCover(@"source-retry-old", red);
    check(sameImage(preview(artwork()), blue), @"a late old-URL retry cannot replace the new source's cover");

    // Disabling during a retry retires it.
    coverMetadata(@"source-retry-disabled");
    finishCover(@"source-retry-disabled", nil);
    check(await(^BOOL { return coverRequests[coverURL(@"source-retry-disabled")] != nil; }),
          @"a retry is in flight before disabling");
    choose(SGLockArtworkOff);
    finishCover(@"source-retry-disabled", red);
    check(!artwork(), @"a retry completing after disabling cannot revive lyrics");
    choose(SGLockArtworkLyrics);
    coverMetadata(@"source-retry-restored");
    finishCover(@"source-retry-restored", red);
    HARNESS_AWAIT(artwork() && sameImage(preview(artwork()), red));
    check(sameImage(preview(artwork()), red), @"re-enabling starts a fresh source rather than reusing the retired retry");
    coverMetadata(@"source-disabled");
    check(await(^BOOL { return coverRequests[coverURL(@"source-disabled")] != nil; }), @"cover request starts before disabling");
    choose(SGLockArtworkOff);
    finishCover(@"source-disabled", red);
    check(!artwork(), @"late metadata cover cannot revive disabled lyrics");

    [NSUserDefaults.standardUserDefaults setVolatileDomain:@{SGKeyLockScreenTranslation: @YES} forName:NSArgumentDomain];
    harnessTranslations = @{@"en": @{@"Hola": @"Hello saved"}};
    SGKaraokeLine *hola = lineOf(@"Hola", 0, 10000);
    track(@"translation-delete", SGLockArtworkLyrics, nil, @[hola]);
    HARNESS_AWAIT([hola.translation isEqual:@"Hello saved"] && artwork());
    drainMain();
    id translatedArt = artwork();
    NSURL *translatedFile = video(artwork());
    check([encodedTranslations[translatedFile.path] isEqual:@"Hello saved"],
          @"paused artwork restores saved translation without a lyrics view");
    harnessTranslations = nil;
    [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsTranslationsDidChangeNotification object:nil];
    HARNESS_AWAIT(!hola.translation.length && artwork() && artwork() != translatedArt);
    NSURL *deletedFile = video(artwork());
    check([encodedTranslations[deletedFile.path] isEqual:@""],
          @"paused artwork removes deleted translation without a lyrics view");
    [NSUserDefaults.standardUserDefaults setVolatileDomain:@{} forName:NSArgumentDomain];

    // Low Power Mode coming on while paused puts the paused line Still under a new ID, and its going off brings
    // the chosen style back, with no player report in between.
    [NSUserDefaults.standardUserDefaults setVolatileDomain:@{SGKeyLockScreenLyricsStyle: @(SGLyricsClipAnimated)} forName:NSArgumentDomain];
    track(@"power-paused", SGLockArtworkLyrics, nil, @[lineOf(@"Breath", 0, 10000)]);
    NSString *animatedLook = [NSString stringWithFormat:@"style%ldl", (long)SGLyricsClipAnimated];
    NSString *stillLook = [NSString stringWithFormat:@"style%ldl", (long)SGLyricsClipStill];
    HARNESS_AWAIT([name(artwork()) containsString:animatedLook]);
    check(state.isPaused && [name(artwork()) containsString:animatedLook], @"a paused line shows the chosen breathing style");
    // On the process info's own class, under both names, as harness/player swaps it.
    __block BOOL lowPowerOn = YES;
    Class processClass = object_getClass(NSProcessInfo.processInfo);
    NSMutableArray<NSValue *> *swapped = [NSMutableArray array];
    for (NSString *selector in @[@"isLowPowerModeEnabled", @"lowPowerModeEnabled"]) {
        Method method = class_getInstanceMethod(processClass, NSSelectorFromString(selector));
        if (!method) continue;
        [swapped addObject:[NSValue valueWithPointer:method]];
        [swapped addObject:[NSValue valueWithPointer:method_getImplementation(method)]];
        method_setImplementation(method, imp_implementationWithBlock(^BOOL(id process) { return lowPowerOn; }));
    }
    [NSNotificationCenter.defaultCenter postNotificationName:NSProcessInfoPowerStateDidChangeNotification object:nil];
    HARNESS_AWAIT([name(artwork()) containsString:stillLook]);
    check([name(artwork()) containsString:stillLook], @"Low Power Mode while paused puts the line Still");
    lowPowerOn = NO;
    for (NSUInteger i = 0; i + 1 < swapped.count; i += 2)
        method_setImplementation((Method)swapped[i].pointerValue, (IMP)swapped[i + 1].pointerValue);
    [NSNotificationCenter.defaultCenter postNotificationName:NSProcessInfoPowerStateDidChangeNotification object:nil];
    HARNESS_AWAIT([name(artwork()) containsString:animatedLook]);
    check([name(artwork()) containsString:animatedLook], @"Low Power Mode going off while paused brings the chosen style back");
    [NSUserDefaults.standardUserDefaults setVolatileDomain:@{} forName:NSArgumentDomain];

    track(@"late-motion", SGLockArtworkMotionLyrics, file,
          @[lineOf(@"Late", 0, 900), lineOf(@"Now", 1000, 1900)]);
    SGLyricsArtworkSetMotion(SGURIString(state.track.URI), file);
    HARNESS_AWAIT([name(artwork()) containsString:file.lastPathComponent]);
    id late = artwork();
    SGFixtureAlbum = @"spotify:album:0000000000000000000003";
    harnessMetadata(@{@"album_uri":SGFixtureAlbum});
    reportOnly();
    SGFixtureStill = [NSURL URLWithString:coverURL(@"migrated-motion")];
    [NSNotificationCenter.defaultCenter postNotificationName:SGAlbumCoverChanged object:SGFixtureAlbum userInfo:@{SGAlbumCoverChangeKindKey:SGAlbumCoverChangeStill}];
    reportOnly();
    finishCover(@"migrated-motion", red);
    HARNESS_CHECK(artwork() == late);
    SGFixtureStill = nil;
    clipEntered = dispatch_semaphore_create(0);
    clipRelease = dispatch_semaphore_create(0);
    @synchronized (cacheRoot) { heldClip = @"Late"; }
    __block NSUInteger deliveries = 0, expiredURLs = 0;
    Video lateVideo = objc_getAssociatedObject(late, &videoKey);
    void (^delivered)(NSURL *) = ^(NSURL *url) {
        dispatch_async(dispatch_get_main_queue(), ^{ deliveries++; if (url) expiredURLs++; });
    };
    lateVideo(CGSizeMake(24, 32), delivered);
    check(dispatch_semaphore_wait(clipEntered, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          @"on-demand moving artwork is encoding the first line");
    lateVideo(CGSizeMake(24, 32), delivered);
    dispatch_semaphore_t drained = dispatch_semaphore_create(0);
    harnessAfterClipRequests(^{ dispatch_semaphore_signal(drained); });
    position = 1100; // No report or timer callback while the encode was running.
    dispatch_semaphore_signal(clipRelease);
    check(dispatch_semaphore_wait(drained, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          @"both clip requests finished their serial work before main could refresh the clock");
    HARNESS_AWAIT(deliveries == 2);
    check(!expiredURLs && ![name(artwork()) isEqual:name(late)] && video(artwork()) != nil,
          @"overlapping encode and cache-hit requests both discard the expired motion URL");
    harnessMetadata(@{@"album_uri":unavailableAlbum});
    reportOnly();
    HARNESS_AWAIT(artwork() && ![name(artwork()) containsString:file.lastPathComponent]);
    check([[[NSUserDefaults.standardUserDefaults dictionaryForKey:SGKeyLastTrack] objectForKey:@"albumURI"] isEqual:unavailableAlbum],
          @"album-only report persists the last track's album");
    check(metadataReadsDuring(^{ SGLyricsArtworkSetMotion(SGURIString(state.track.URI), file); }) > 0,
          @"installing moving lyrics artwork reads the current track for its album");
    HARNESS_AWAIT([name(artwork()) containsString:file.lastPathComponent]);
    check(metadataReadsDuring(^{ SGLyricsArtworkSetMotion(nil, nil); }) == 0,
          @"clearing moving lyrics artwork reads no track metadata");
    HARNESS_AWAIT(artwork() && ![name(artwork()) containsString:file.lastPathComponent]);

    NSArray *seekLines = @[lineOf(@"Held", 0, 900), lineOf(@"Passed", 1000, 1900),
        lineOf(@"Obsolete", 2000, 2900), lineOf(@"Demand", 3000, 3900), lineOf(@"Wanted", 4000, 4900)];
    track(@"prefetch-seek", SGLockArtworkLyrics, nil, seekLines);
    clipEntered = dispatch_semaphore_create(0);
    clipRelease = dispatch_semaphore_create(0);
    @synchronized (cacheRoot) { heldClip = @"Held"; }
    Video heldVideo = objc_getAssociatedObject(artwork(), &videoKey);
    __block BOOL heldDone = NO, demandDone = NO;
    heldVideo(CGSizeMake(24, 32), ^(NSURL *url) {
        dispatch_async(dispatch_get_main_queue(), ^{ heldDone = YES; });
    });
    check(dispatch_semaphore_wait(clipEntered, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          @"current clip holds the real serial artwork worker");
    @synchronized (cacheRoot) { [encodedLines removeAllObjects]; }
    position = 1000; report(); // queues Obsolete
    position = 3000; report(); // replaces it with Wanted
    Video demandVideo = objc_getAssociatedObject(artwork(), &videoKey);
    demandVideo(CGSizeMake(24, 32), ^(NSURL *url) {
        dispatch_async(dispatch_get_main_queue(), ^{ demandDone = url != nil; });
    });
    dispatch_semaphore_signal(clipRelease);
    check(await(^BOOL {
        @synchronized (cacheRoot) { return heldDone && demandDone && [encodedLines containsObject:@"Wanted"]; }
    }), @"current and latest next-line clips finish after releasing worker");
    @synchronized (cacheRoot) {
        check([encodedLines isEqual:@[@"Demand", @"Wanted"]],
              @"same-track seeks drop superseded prefetches before encoding and current demand goes first");
        check([stoppedLines containsObject:@"Held"], @"a clip whose line was seeked past stops encoding instead of finishing for nobody");
    }
    check(!clipGateTimedOut, @"held clip is released without a timeout");

    check(video(artwork()) != nil, @"the system is requesting clips before the cleanup interleaving");
    cleanupEntered = dispatch_semaphore_create(0);
    cleanupRelease = dispatch_semaphore_create(0);
    NSUInteger cleaned;
    @synchronized (cacheRoot) {
        cleaned = completedLyricsCleanups;
        holdLyricsCleanup = YES;
        cleanupGateTimedOut = NO;
    }
    // Hold A's filesystem cleanup while its next-line worker is queued. B's cleanup
    // and video request then arrive before that queued worker gets to select a job.
    track(@"cleanup-held", SGLockArtworkLyrics, nil,
          @[lineOf(@"Old", 0, 900), lineOf(@"Old next", 1000, 1900)]);
    check(dispatch_semaphore_wait(cleanupEntered, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          @"old-track cache cleanup holds the serial worker");
    state = harnessState(@"cleanup-new", @"Song");
    harnessLines(@[lineOf(@"New current", 0, 10000)]);
    report();
    Video newTrackVideo = objc_getAssociatedObject(artwork(), &videoKey);
    __block NSURL *newTrackFile;
    __block BOOL newTrackDone = NO;
    newTrackVideo(CGSizeMake(24, 32), ^(NSURL *url) {
        dispatch_async(dispatch_get_main_queue(), ^{ newTrackFile = url; newTrackDone = YES; });
    });
    dispatch_semaphore_signal(cleanupRelease);
    check(await(^BOOL {
        @synchronized (cacheRoot) { return newTrackDone && completedLyricsCleanups >= cleaned + 1; }
    }), @"new-track delivery and queued old-track cache cleanup finish");
    check(newTrackFile && [NSData dataWithContentsOfURL:newTrackFile].length > 0,
          @"new-track clip URL remains readable after queued cache cleanup");
    @synchronized (cacheRoot) {
        check(!cleanupGateTimedOut, @"held cleanup is explicitly released without a timeout");
    }
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidReceiveMemoryWarningNotification object:nil];
    track(@"still-handoff", SGLockArtworkLyrics, nil,
          @[lineOf(@"Still current", 0, 1900), lineOf(@"Still ahead", 2000, 3900)]);
    clipEntered = dispatch_semaphore_create(0);
    clipRelease = dispatch_semaphore_create(0);
    clipTurnDone = dispatch_semaphore_create(0);
    @synchronized (cacheRoot) { heldClip = @"Still ahead"; }
    NSURL *stillFile = video(artwork());
    check(dispatch_semaphore_wait(clipEntered, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          @"Still prefetch holds the writer during a second system request");
    dispatch_semaphore_t handoffEntered = dispatch_semaphore_create(0);
    dispatch_semaphore_t handoffRelease = dispatch_semaphore_create(0);
    Video cachedStill = objc_getAssociatedObject(artwork(), &videoKey);
    __block BOOL oldReadable = NO, handoffDone = NO;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        cachedStill(CGSizeMake(24, 32), ^(NSURL *url) {
            dispatch_semaphore_signal(handoffEntered);
            BOOL released = dispatch_semaphore_wait(handoffRelease, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0;
            BOOL readable = released && [url isEqual:stillFile] && [NSData dataWithContentsOfURL:url].length;
            dispatch_async(dispatch_get_main_queue(), ^{ oldReadable = readable; handoffDone = YES; });
        });
    });
    check(dispatch_semaphore_wait(handoffEntered, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          @"cached Still completion bypasses the held prefetch off-main");
    track(@"still-successor", SGLockArtworkLyrics, nil, @[lineOf(@"Successor", 0, 10000)]);
    Video successor = objc_getAssociatedObject(artwork(), &videoKey);
    __block NSURL *successorURL;
    successor(CGSizeMake(24, 32), ^(NSURL *url) {
        dispatch_async(dispatch_get_main_queue(), ^{ successorURL = url; });
    });
    // Give the writer its turn with the successor request pending before consuming the old URL.
    dispatch_semaphore_signal(clipRelease);
    check(dispatch_semaphore_wait(clipTurnDone, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          @"writer processes the track change while the cached Still completion is held");
    clipTurnDone = nil;
    dispatch_semaphore_signal(handoffRelease);
    HARNESS_AWAIT(handoffDone && successorURL);
    check(!clipGateTimedOut && oldReadable && [NSData dataWithContentsOfURL:successorURL].length,
          @"cleanup preserves the cached Still through handoff and then serves the new track");
    choose(SGLockArtworkOff);
    background(@{@"mode": @0, @"darkness": @0});
    drainMain();
    // D7: no directory churn on tracks with no disk work; zero PNG encodes in coverKey; same-URL changed pixels distinct.
    extern atomic_uint harnessArtworkPNGEncodes;
    check(atomic_load(&harnessArtworkPNGEncodes) == 0, @"lyric coverKey hashes decoded pixels without PNG encoding");
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidReceiveMemoryWarningNotification object:nil];
    NSUInteger cleanBefore, diskBefore;
    @synchronized (cacheRoot) { cleanBefore = completedLyricsCleanups; diskBefore = diskJobs; }
    for (int i = 0; i < 3; i++) {
        track([NSString stringWithFormat:@"no-disk-%d", i], SGLockArtworkLyrics, nil,
              @[lineOf(@"Quiet", 0, 10000), lineOf(@"Next", 11000, 20000)]);
        drainMain();
    }
    runFor(0.1);
    @synchronized (cacheRoot) {
        check(completedLyricsCleanups == cleanBefore && diskJobs == diskBefore,
              @"tracks with no disk work cause zero Lyrics directory cleanups or clip writes");
    }
    // Same track and same URL returning changed pixels across revisions remains distinguishable in preview and disk caches.
    track(@"same-url-track", SGLockArtworkLyrics, nil, @[lineOf(@"SameURL", 0, 10000)]);
    coverMetadata(@"shared-cover-url");
    finishCover(@"shared-cover-url", red);
    HARNESS_AWAIT(artwork() && sameImage(preview(artwork()), red));
    id revA = artwork();
    NSURL *revAFile = video(revA);
    // Load another URL in between so SGLastTrack's single-URL memo refetches shared-cover-url.
    track(@"same-url-evict", SGLockArtworkLyrics, nil, @[lineOf(@"SameURL", 0, 10000)]);
    coverMetadata(@"evict-cover-url");
    finishCover(@"evict-cover-url", red);
    HARNESS_AWAIT(artwork() && sameImage(preview(artwork()), red));
    track(@"same-url-track", SGLockArtworkLyrics, nil, @[lineOf(@"SameURL", 0, 10000)]);
    coverMetadata(@"shared-cover-url");
    finishCover(@"shared-cover-url", blue);
    HARNESS_AWAIT(artwork() && sameImage(preview(artwork()), blue));
    id revB = artwork();
    NSURL *revBFile = video(revB);
    check(![name(revA) isEqual:name(revB)] && ![revAFile isEqual:revBFile] &&
          sameImage([UIImage imageWithContentsOfFile:revBFile.path], blue),
          @"same-track same-URL changed pixels remain distinguishable in preview and disk caches");
    check(atomic_load(&harnessArtworkPNGEncodes) == 0, @"same-URL cover revision uses pixel digest without PNG encoding");
    choose(SGLockArtworkOff);

    // D2: separate current vs ahead lookups, poster decodes, backdrop renders, and disk jobs across demand patterns.
    extern CFAbsoluteTime harnessMotionNow;
    extern atomic_uint harnessMotionBackdropRenders;
    extern BOOL harnessHoldMotionBackdrop;
    extern dispatch_semaphore_t harnessMotionBackdropEntered, harnessMotionBackdropRelease;
    extern NSArray *harnessFutureTracks;
    extern SPTPlayerTrack *harnessTrack(NSString *uri, NSString *title);

    harnessPlaying = YES;
    harnessMotionNow = 5000;
    harnessExtrasNow = 5000;
    harnessFutureTracks = @[harnessTrack(@"spotify:track:d2-next-1", @"Next")];
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidReceiveMemoryWarningNotification object:nil];
    nativeInfo(red);
    NSUInteger cur0 = currentLookups, ahead0 = aheadLookups, bg0 = atomic_load(&harnessMotionBackdropRenders);
    @synchronized (cacheRoot) { diskBefore = diskJobs; }
    // Every Song with no asks after idle: current lookup = 1, ahead = 0, backdrop = 0, disk = 0.
    track(@"d2-every-idle", SGLockArtworkEverySong, nil, @[]);
    HARNESS_AWAIT(artwork() != nil);
    runFor(0.05);
    check(currentLookups == cur0 + 1 && aheadLookups == ahead0 &&
          atomic_load(&harnessMotionBackdropRenders) == bg0,
          @"Every song with no asks keeps current lookup, skips ahead fetch and defers backdrop composition");
    @synchronized (cacheRoot) { check(diskJobs == diskBefore, @"Every song with no asks runs zero disk jobs"); }

    // Preview-first after idle: 1 backdrop render shared with subsequent video, wakes ahead fetch once.
    id everyIdle = artwork();
    check(sameImage(preview(everyIdle), red), @"Every song preview-first renders on demand");
    HARNESS_AWAIT(aheadLookups == ahead0 + 1);
    check(atomic_load(&harnessMotionBackdropRenders) == bg0 + 1 && aheadLookups == ahead0 + 1,
          @"Every song preview-first renders backdrop once and wakes next-track fetch");
    @synchronized (cacheRoot) { check(diskJobs == diskBefore, @"Every song preview-first writes zero disk clips before video ask"); }
    NSURL *everyIdleFile = video(everyIdle);
    check(everyIdleFile && sameImage([UIImage imageWithContentsOfFile:everyIdleFile.path], red),
          @"Every song video after preview delivers the composed clip");
    check(atomic_load(&harnessMotionBackdropRenders) == bg0 + 1,
          @"Every song video reuses the preview's backdrop without re-rendering");
    @synchronized (cacheRoot) { check(diskJobs == diskBefore + 1, @"Every song video writes one disk job"); }

    // Video-first after a long idle (> 15 s): 0 backdrop before ask, 1 backdrop + 1 disk on video, 0 extra on later preview.
    harnessMotionNow += 30;
    harnessExtrasNow += 30;
    harnessFutureTracks = @[harnessTrack(@"spotify:track:d2-next-2", @"Next 2")];
    cur0 = currentLookups; ahead0 = aheadLookups; bg0 = atomic_load(&harnessMotionBackdropRenders);
    @synchronized (cacheRoot) { diskBefore = diskJobs; }
    track(@"d2-every-video-first", SGLockArtworkEverySong, nil, @[]);
    HARNESS_AWAIT(artwork() != nil);
    runFor(0.05);
    check(currentLookups == cur0 + 1 && aheadLookups == ahead0 &&
          atomic_load(&harnessMotionBackdropRenders) == bg0,
          @"Every song after long idle skips ahead fetch and defers backdrop until first ask");
    id everyVideoFirst = artwork();
    NSURL *vfFile = video(everyVideoFirst);
    HARNESS_AWAIT(aheadLookups == ahead0 + 1);
    check(vfFile && sameImage([UIImage imageWithContentsOfFile:vfFile.path], red) &&
          atomic_load(&harnessMotionBackdropRenders) == bg0 + 1 && aheadLookups == ahead0 + 1,
          @"Every song video-first after long idle renders backdrop once, writes clip and wakes ahead fetch");
    @synchronized (cacheRoot) { check(diskJobs == diskBefore + 1, @"Every song video-first writes one disk job"); }
    check(sameImage(preview(everyVideoFirst), red) && atomic_load(&harnessMotionBackdropRenders) == bg0 + 1,
          @"Every song preview after video-first reuses the shared backdrop");

    // Warm disk cache + cold image cache: video-first Every Song reuses the cached clip without composing a backdrop.
    choose(SGLockArtworkOff);
    bg0 = atomic_load(&harnessMotionBackdropRenders);
    @synchronized (cacheRoot) { diskBefore = diskJobs; }
    track(@"d2-every-video-first", SGLockArtworkEverySong, nil, @[]);
    HARNESS_AWAIT(artwork() != nil);
    NSURL *warmFile = video(artwork());
    check([warmFile isEqual:vfFile] && atomic_load(&harnessMotionBackdropRenders) == bg0,
          @"Every song video-first on warm disk cache skips backdrop composition");
    @synchronized (cacheRoot) { check(diskJobs == diskBefore, @"Every song warm disk hit runs zero disk jobs"); }

    // Superseded Every Song request during held backdrop render completes once with nil and no stale disk write.
    harnessMotionNow += 30;
    harnessExtrasNow += 30;
    harnessMotionBackdropEntered = dispatch_semaphore_create(0);
    harnessMotionBackdropRelease = dispatch_semaphore_create(0);
    @synchronized (cacheRoot) { diskBefore = diskJobs; }
    track(@"d2-supersede-a", SGLockArtworkEverySong, nil, @[]);
    HARNESS_AWAIT(artwork() != nil);
    id oldOffer = artwork();
    harnessHoldMotionBackdrop = YES;
    __block NSUInteger oldPreviewCalls = 0, oldVideoCalls = 0;
    __block UIImage *oldPreviewImg = red;
    __block NSURL *oldVideoURL = file;
    Preview oldPreview = objc_getAssociatedObject(oldOffer, &previewKey);
    Video oldVideo = objc_getAssociatedObject(oldOffer, &videoKey);
    oldPreview(CGSizeMake(24, 32), ^(UIImage *img) {
        dispatch_async(dispatch_get_main_queue(), ^{ oldPreviewCalls++; oldPreviewImg = img; });
    });
    oldVideo(CGSizeMake(24, 32), ^(NSURL *url) {
        dispatch_async(dispatch_get_main_queue(), ^{ oldVideoCalls++; oldVideoURL = url; });
    });
    check(dispatch_semaphore_wait(harnessMotionBackdropEntered, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          @"superseded Every song backdrop render reaches worker gate");
    harnessMotionNow += 30;
    harnessExtrasNow += 30;
    state = harnessState(@"d2-supersede-b", @"Song");
    report();
    dispatch_semaphore_signal(harnessMotionBackdropRelease);
    HARNESS_AWAIT(oldPreviewCalls == 1 && oldVideoCalls == 1 && artwork() && artwork() != oldOffer);
    check(oldPreviewCalls == 1 && !oldPreviewImg && oldVideoCalls == 1 && !oldVideoURL,
          @"superseded Every song preview and video each complete once with nil");
    @synchronized (cacheRoot) { check(diskJobs == diskBefore, @"superseded Every song never starts a wasted disk encode"); }
    check(![NSFileManager.defaultManager fileExistsAtPath:[cacheRoot URLByAppendingPathComponent:name(oldOffer).lastPathComponent].path],
          @"superseded Every song video writes no stale clip");
    check(sameImage(preview(artwork()), red), @"replacement Every song offer still renders after superseding");

    // Motion mode after long idle: current lookup = 1, ahead = 0, poster decode = 1; first ask wakes ahead fetch.
    harnessMotionNow += 30;
    harnessExtrasNow += 30;
    SPTPlayerTrack *nextMotionTrack = harnessTrack(@"spotify:track:d2-next-3", @"Next 3");
    [nextMotionTrack setValue:@{@"image_url": coverURL(@"motion-ahead")} forKey:@"metadata"];
    harnessFutureTracks = @[nextMotionTrack];
    cur0 = currentLookups; ahead0 = aheadLookups; NSUInteger posters0 = posters;
    track(@"d2-motion-idle", SGLockArtworkMotion, file, @[]);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    finishPoster();
    HARNESS_AWAIT(artwork() != nil);
    runFor(0.05);
    check(currentLookups == cur0 + 1 && aheadLookups == ahead0 && posters == posters0 + 1,
          @"Motion after long idle keeps one current lookup and one poster decode with zero ahead fetch");
    Method sharedApp = class_getClassMethod(UIApplication.class, @selector(sharedApplication));
    id backgroundApp = [NSClassFromString(@"HarnessActivityApp") new];
    [backgroundApp setValue:@(UIApplicationStateBackground) forKey:@"applicationState"];
    IMP backgroundOnly = imp_implementationWithBlock(^id(id cls) { return backgroundApp; });
    IMP originalApp = method_setImplementation(sharedApp, backgroundOnly);
    NSUInteger stillLoads = coverLoads;
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidEnterBackgroundNotification object:nil];
    SPTPlayerTrack *idleFuture = harnessTrack(@"spotify:track:idle-next", @"Idle Next");
    [idleFuture setValue:@{@"image_url": coverURL(@"idle-next")} forKey:@"metadata"];
    harnessFutureTracks = @[idleFuture];
    report();
    drainMain();
    check(aheadLookups == ahead0 && coverLoads == stillLoads, @"background entry and queue changes without demand fetch neither clip nor still");
    harnessFutureTracks = @[nextMotionTrack];
    check([video(artwork()) isEqual:file], @"Motion video-first after long idle delivers clip");
    HARNESS_AWAIT(aheadLookups == ahead0 + 1);
    check(aheadLookups == ahead0 + 1, @"Motion first ask wakes next-track fetch");
    finishCover(@"motion-ahead", red);
    method_setImplementation(sharedApp, originalApp);
    imp_removeBlock(backgroundOnly);
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationWillEnterForegroundNotification object:nil];
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
    nativeInfoForTrack(@"spotify:track:d2-next-3", @"Next 3", blue, nil);
    check(sameImage([harnessSystem()[MPMediaItemPropertyArtwork] imageWithSize:CGSizeMake(24, 32)], red),
          @"a Spotify-first skip gets the prefetched current picture instead of a native placeholder");
    checkWidgetCoverToggle();
    choose(SGLockArtworkOff);
    check(!artwork() && sameImage([harnessSystem()[MPMediaItemPropertyArtwork] imageWithSize:CGSizeMake(24, 32)], blue),
          @"Off restores native artwork even when only a prefetched still was installed");

    nativeInfo(red);
    track(@"d2-motion-active", SGLockArtworkMotion, file, @[]);
    HARNESS_AWAIT(posterCallbacks.count);
    finishPoster();
    check([video(artwork()) isEqual:file], @"renewed Motion demand prepares the next track");
    HARNESS_AWAIT(aheadLookups == ahead0 + 2);
    nativeInfoForTrack(@"spotify:track:d2-next-3", @"Next 3", blue, nil);
    state = harnessState(@"spotify:track:d2-next-3", @"Next 3");
    report();
    HARNESS_AWAIT(posterCallbacks.count);
    finishPosterWith(red);
    check(artwork() && sameImage([harnessSystem()[MPMediaItemPropertyArtwork] imageWithSize:CGSizeMake(24, 32)], red),
          @"a promoted prefetched cover and animation are installed together");
    choose(SGLockArtworkOff);
    check(!artwork() && sameImage([harnessSystem()[MPMediaItemPropertyArtwork] imageWithSize:CGSizeMake(24, 32)], blue),
          @"Off cannot reinstall a promoted prefetched cover while clearing animation");

    nativeInfo(red);
    harnessFutureTracks = @[harnessTrack(@"spotify:track:uri-only", nil)];
    track(@"d2-motion-uri-only", SGLockArtworkMotion, file, @[]);
    HARNESS_AWAIT(posterCallbacks.count);
    finishPoster();
    NSUInteger beforeURI = aheadLookups;
    check([video(artwork()) isEqual:file], @"Motion receives demand before the URI-only queue advance");
    HARNESS_AWAIT(aheadLookups == beforeURI + 1);
    sourceFile = nil;
    harnessPlaying = NO;
    state = harnessState(@"spotify:track:uri-only", @"Late Metadata");
    nativeInfoForTrack(@"spotify:track:uri-only", @"Late Metadata", nil, nil);
    report();
    drainMain();
    coverMetadata(@"uri-only-upgrade");
    finishCover(@"uri-only-upgrade", red);
    HARNESS_AWAIT(harnessSystem()[MPMediaItemPropertyArtwork]);
    check(sameImage([harnessSystem()[MPMediaItemPropertyArtwork] imageWithSize:CGSizeMake(24, 32)], red),
          @"report-only cover metadata repairs a paused skip to a URI-only future track");
    harnessPlaying = YES;
    nativeInfo(red);

    // D2-1: superseding a track while offerVideo's preview handler is resizing the poster delivers nil once.
    track(@"d2-poster-supersede-a", SGLockArtworkMotion, file, @[]);
    HARNESS_AWAIT(posterCallbacks.count > 0);
    HarnessHeldPosterImage *heldPoster = [[HarnessHeldPosterImage alloc] initWithCGImage:blue.CGImage];
    heldPoster.entered = dispatch_semaphore_create(0);
    heldPoster.resume = dispatch_semaphore_create(0);
    void (^heldPosterDone)(UIImage *) = posterCallbacks.firstObject;
    [posterCallbacks removeObjectAtIndex:0];
    heldPosterDone(heldPoster);
    HARNESS_AWAIT(artwork() != nil);
    id supersededMotion = artwork();
    Preview supersededPosterPreview = objc_getAssociatedObject(supersededMotion, &previewKey);
    __block NSUInteger posterPreviewCalls = 0;
    __block UIImage *posterPreviewImg = red;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        supersededPosterPreview(CGSizeMake(24, 32), ^(UIImage *img) {
            dispatch_async(dispatch_get_main_queue(), ^{ posterPreviewCalls++; posterPreviewImg = img; });
        });
    });
    check(dispatch_semaphore_wait(heldPoster.entered, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          @"offerVideo preview enters poster resize on request thread");
    state = harnessState(@"d2-poster-supersede-b", @"Song");
    report();
    dispatch_semaphore_signal(heldPoster.resume);
    HARNESS_AWAIT(posterPreviewCalls == 1 && posterCallbacks.count > 0);
    check(posterPreviewCalls == 1 && !posterPreviewImg && !heldPoster.timedOut,
          @"superseded offerVideo poster resize completes once with nil");
    finishPoster();
    HARNESS_AWAIT(artwork() != nil && artwork() != supersededMotion);

    // MotionLyrics after long idle: ordinary-only request does not wake ahead fetch; animated preview handoff does.
    harnessMotionNow += 30;
    harnessExtrasNow += 30;
    harnessFutureTracks = @[harnessTrack(@"spotify:track:d2-next-4", @"Next 4")];
    cur0 = currentLookups; ahead0 = aheadLookups;
    @synchronized (cacheRoot) { diskBefore = diskJobs; }
    Method thermal = class_getInstanceMethod(processClass, @selector(thermalState));
    IMP nominal = imp_implementationWithBlock(^NSProcessInfoThermalState(id process) { return NSProcessInfoThermalStateNominal; });
    IMP originalThermal = method_setImplementation(thermal, nominal);
    track(@"d2-motion-lyrics-idle", SGLockArtworkMotionLyrics, file,
          @[lineOf(@"HandOff", 0, 1900), lineOf(@"Following", 2000, 3900), lineOf(@"After warning", 4000, 5900)]);
    HARNESS_AWAIT(artwork() && [name(artwork()) containsString:file.lastPathComponent]);
    MPMediaItemArtwork *mlStill = harnessSystem()[MPMediaItemPropertyArtwork];
    [mlStill imageWithSize:CGSizeMake(24, 32)];
    runFor(0.05);
    check(currentLookups == cur0 + 1 && aheadLookups == ahead0,
          @"Motion-with-lyrics ordinary-only request keeps current lookup and skips ahead motion fetch");
    @synchronized (cacheRoot) { check(diskJobs == diskBefore, @"Motion-with-lyrics ordinary-only request runs zero disk jobs"); }
    check(preview(artwork()) != nil, @"Motion-with-lyrics animated preview works after long idle");
    HARNESS_AWAIT(aheadLookups == ahead0 + 1);
    check(aheadLookups == ahead0 + 1, @"Motion-with-lyrics animated preview wakes ahead motion fetch");
    check(await(^BOOL {
        @synchronized (cacheRoot) { return [lastMotionPreview isEqual:@"Following"]; }
    }), @"first preview after idle draws the following lyric before its own ask");

    clipEntered = dispatch_semaphore_create(0);
    clipRelease = dispatch_semaphore_create(0);
    @synchronized (cacheRoot) {
        check(diskJobs == diskBefore, @"preview demand alone never writes a lyric clip");
        [encodedLines removeAllObjects];
        heldClip = @"Following";
    }
    NSURL *currentFile = video(artwork());
    check(dispatch_semaphore_wait(clipEntered, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          @"first video demand after idle starts the following lyric encode");
    check([video(artwork()) isEqual:currentFile] && [NSData dataWithContentsOfURL:currentFile].length,
          @"cached motion is readable while the following encode is held");

    check([NSFileManager.defaultManager removeItemAtURL:currentFile error:nil], @"purge the current clip before another ask");
    Video cold = objc_getAssociatedObject(artwork(), &videoKey);
    __block NSURL *rewritten;
    cold(CGSizeMake(24, 32), ^(NSURL *url) {
        dispatch_async(dispatch_get_main_queue(), ^{ rewritten = url; });
    });
    dispatch_semaphore_signal(clipRelease);
    check(await(^BOOL {
        @synchronized (cacheRoot) { return rewritten && encodedLines.count >= 4; }
    }), @"a purged clip is rewritten and the interrupted prefetch resumes");
    @synchronized (cacheRoot) {
        check(!clipGateTimedOut && [stoppedLines containsObject:@"Following"] &&
              [encodedLines isEqual:@[@"HandOff", @"Following", @"HandOff", @"Following"]],
              @"a current miss preempts the held encode at its next frame and runs first");
    }
    check(sameImage([UIImage imageWithContentsOfFile:rewritten.path], blue) && [name(artwork()) containsString:file.lastPathComponent],
          @"yielding an encode does not blacklist motion or substitute the cover");
    clipEntered = dispatch_semaphore_create(0);
    clipRelease = dispatch_semaphore_create(0);
    @synchronized (cacheRoot) { heldClip = @"After warning"; }
    harnessPlaying = NO;
    position = 2000; report();
    check(sameImage([UIImage imageWithContentsOfFile:video(artwork()).path], blue),
          @"the resumed clip plays over motion on the next line");
    check(dispatch_semaphore_wait(clipEntered, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * (int64_t)NSEC_PER_SEC)) == 0,
          @"paused line has an in-flight speculative encode");
    check(await(^BOOL {
        @synchronized (cacheRoot) { return [lastMotionPreview isEqual:@"After warning"]; }
    }), @"the speculative preview was drawn before cancellation");
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidReceiveMemoryWarningNotification object:nil];
    @synchronized (cacheRoot) {
        lastMotionPreview = nil;
        diskBefore = diskJobs;
    }
    dispatch_semaphore_signal(clipRelease);
    check(await(^BOOL {
        @synchronized (cacheRoot) { return [stoppedLines containsObject:@"After warning"]; }
    }), @"memory pressure cancels the speculative encode without advancing the paused line");
    check(preview(artwork()) != nil && await(^BOOL {
        @synchronized (cacheRoot) { return [lastMotionPreview isEqual:@"After warning"]; }
    }), @"fresh preview demand redraws the discarded next preview on the same paused line");
    @synchronized (cacheRoot) {
        check(!clipGateTimedOut && diskJobs == diskBefore, @"the warning retires prior video demand until another ask");
    }
    check(video(artwork()) != nil && await(^BOOL {
        @synchronized (cacheRoot) { return diskJobs == diskBefore + 1 && [encodedLines.lastObject isEqual:@"After warning"]; }
    }), @"fresh video demand primes the discarded clip again on the same paused line");
    movingPreviewChecks(file);
    method_setImplementation(thermal, originalThermal);
    imp_removeBlock(nominal);

    harnessFutureTracks = nil;
    harnessPlaying = NO;
    harnessMotionNow = 0;
    harnessExtrasNow = 0;
    [NSUserDefaults.standardUserDefaults setVolatileDomain:@{} forName:NSArgumentDomain];
    choose(SGLockArtworkOff);
    skipRaceChecks();
    lockMotionSkips();
    sameAlbumChecks(file);
    sameAlbumChecks(nil);
    lockScreenMotionIssue160Checks();
    inactiveMotionMetadataChecks();
    interleavedMode();
    playerDeadlines();
    failedLookup();
}
