// Portions adapted from SpyGdev/Clover, commit c259ed9d9b3ccd7a41011f5e074bc5ec5693838c (GPL-3.0).
#import "Core/SGCore.h"
#import "Core/SGFileHash.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/LockScreenLyrics/SGLyricsClip.h"
#import "Shared/Lyrics/KaraokeTiming.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SpeedPitch.h"
#import "Shared/Player/NowPlayingExtras.h"
#import "SGShaderPort.h"
#import "Shared/LockScreenLyrics/LockScreenLyrics.h"
#import "SGPortNativeCard.h"
#import "SGPortEditions.h"
#import "SGPortTrace.h"
#import "SGPortCue.h"
#import "SGPortPerformance.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"
#import <MediaPlayer/MediaPlayer.h>

static NSString *const owner = @"clover";
static SGPortShader *selected;
static NSString *trackURI, *published;
static SGPortNativeCard *nativeCards;
static SGPortCueClock cueClock;
static NSUInteger timeline;
static NSString *cardNamespace;
static NSArray *nativeKey;
static NSString *readingTag, *translatedTrack, *translatedLanguage;
static __weak NSArray *translatedLines;
static NSUInteger translatedRevision;
static BOOL automaticTranslation;
static UIImage *fallbackCover;
static SGShaderPortFeed *movieFeed;
static BOOL waitingForMovie, readingPoster, resigned;
static NSUInteger generation;
static NSUInteger artworkChecks;
static dispatch_source_t cue;
static dispatch_queue_t previewQueue;

@interface SGPortArtworkDelivery : NSObject
@property (nonatomic, copy) SGPortCardImageRequest request;
@property (nonatomic, copy) BOOL (^current)(void);
@property (nonatomic) NSURL *movie;
@property (nonatomic) UIImage *preview;
@property (nonatomic) CGSize previewSize;
@property (nonatomic) SGPortTrace *trace;
@property (nonatomic) BOOL darkInk;
@property (nonatomic, copy) SGPortCardImageRequest background;
@end
@implementation SGPortArtworkDelivery
@end
static SGPortArtworkDelivery *delivery;
static NSProgress *offerToken;

static void update(void) API_AVAILABLE(ios(26.0));

BOOL SGShaderPortNeedsLockLyrics(void) {
    if (!nativeCards || nativeCards.coverOnly || SGCloverPaused() ||
        selected != SGShaderPortLockPick()) return NO;
    SPTPlayerState *state = SGPlayerState();
    return state.isPlaying && !state.isPaused;
}

static void stopCue(void) {
    if (cue) dispatch_source_cancel(cue);
    cue = nil;
}

static void wakeAfter(NSTimeInterval seconds) API_AVAILABLE(ios(26.0)) {
    if (!cue) {
        cue = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
        dispatch_source_set_event_handler(cue, ^{ update(); });
        dispatch_activate(cue);
    }
    dispatch_source_set_timer(cue, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)),
                              DISPATCH_TIME_FOREVER, NSEC_PER_MSEC * 25);
}

static void retireOffer(void) {
    [offerToken cancel];
    offerToken = nil;
    delivery = nil;
    nativeKey = nil;
    published = nil;
}

static void clearOffer(void) {
    SGNowPlayingSetExtras(owner, nil, nil);
#if SG_DRIVER
    if (published) SGLog(@"shader port: cleared 3:4 artwork offer");
#endif
    retireOffer();
    SGShaderPortSetLockOverride(NO);
}

static UIImage *previewImage(UIImage *image, CGSize size) {
    if (!isfinite(size.width) || !isfinite(size.height) ||
        size.width < 1 || size.height < 1 || size.width > 2048 || size.height > 2048 ||
        CGSizeEqualToSize(image.size, size)) return image;
    CGFloat scale = MAX(size.width / image.size.width, size.height / image.size.height);
    CGSize filled = CGSizeMake(image.size.width * scale, image.size.height * scale);
    CGRect rect = CGRectMake((size.width - filled.width) * .5, (size.height - filled.height) * .5, filled.width, filled.height);
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:size format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) { [image drawInRect:rect]; }];
}

static void requestPreview(SGPortArtworkDelivery *job, CGSize size, void (^done)(UIImage *)) {
    if (!job || !job.current()) { done(nil); return; }
    dispatch_async(previewQueue, ^{
        if (!job.current()) { done(nil); return; }
        if (job.preview && CGSizeEqualToSize(job.previewSize, size)) { done(job.preview); return; }
        job.request(job.current, ^(UIImage *image) {
            if (!image || !job.current()) { done(nil); return; }
            dispatch_async(previewQueue, ^{
                if (!job.current()) { done(nil); return; }
                UIImage *preview = CGSizeEqualToSize(job.previewSize, size) ? job.preview : nil;
                if (!preview) {
                    preview = previewImage(image, size);
                    if (size.width >= 1 && size.height >= 1 && size.width * size.height <= 1024 * 1024) {
                        job.preview = preview;
                        job.previewSize = size;
                    }
                }
                done(job.current() ? preview : nil);
            });
        });
    });
}

static void encodeCard(SGPortArtworkDelivery *job, UIImage *image, UIImage *background, void (^done)(NSURL *)) {
    if (!image.CGImage || !job.current()) { done(nil); return; }
    SGMotionMakeFile(job.movie, NO, ^BOOL(NSURL *stage) {
        if ([job.trace writeFile:stage artwork:background.CGImage dark:job.darkInk current:job.current]) return YES;
        return job.current() && SGLyricsClipWriteWithLayout(stage, image.CGImage, NULL, nil, nil, nil, nil,
            SGPortCardCanvas(), SGLyricsClipStill, SGLyricsClipLeft, job.current);
    }, ^(BOOL ready) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (job.current()) selected.clipStatus = ready ? SGL(@"clover.lock.card", @"Card ready")
                : SGL(@"clover.lock.encoding", @"Card encoding failed");
        });
        done(ready && job.current() ? job.movie : nil);
    });
}

static void requestCardMovie(SGPortArtworkDelivery *job, void (^done)(NSURL *)) {
    if (!job || !job.current()) { done(nil); return; }
    job.request(job.current, ^(UIImage *image) {
        if (!job.background || !image || !job.current()) { encodeCard(job,image,nil,done); return; }
        job.background(job.current, ^(UIImage *background) { encodeCard(job,image,background,done); });
    });
}

static SGPortCardImageRequest readyImage(UIImage *image) {
    return ^(BOOL (^current)(void), void (^reply)(UIImage *)) { reply(current() ? image : nil); };
}

static void offer(NSURL *file, SGPortCardImageRequest request, NSString *identifier, NSUInteger round, SGPortTrace *trace) API_AVAILABLE(ios(26.0)) {
    if (SGCloverPaused() || !request || round != generation || selected != SGShaderPortLockPick() ||
        [published isEqualToString:identifier] || ![trackURI isEqual:SGURIString(SGPlayerState().track.URI)]) return;
    NSString *title = SGPlayerState().track.trackTitle;
    if (!title.length) return;
    retireOffer();
    NSProgress *token = offerToken = [NSProgress discreteProgressWithTotalUnitCount:1];
    SGPortArtworkDelivery *job = delivery = [SGPortArtworkDelivery new];
    job.current = ^BOOL{ return !token.cancelled && !SGCloverPaused(); };
    job.request = request;
    if (trace) {
        job.trace = trace;
        job.darkInk = [selected.lockStyle[@"edition"] isEqual:@"Newspaper"];
        job.background = [nativeCards requestForIdentifier:cardNamespace cue:nil];
    }
    job.movie = file ?: SGMotionCardFile(identifier);
    __weak SGPortArtworkDelivery *weak = job;
    BOOL card = selected.lockStyle != nil;
    SGShaderPortSetLockOverride(YES);
    MPMediaItemAnimatedArtwork *art = [[MPMediaItemAnimatedArtwork alloc] initWithArtworkID:identifier
        previewImageRequestHandler:^(CGSize size, void (^done)(UIImage *)) {
            requestPreview(weak, size, done);
        } videoAssetFileURLRequestHandler:^(CGSize size, void (^done)(NSURL *)) {
            SGPortArtworkDelivery *active = weak;
            if (card) requestCardMovie(active, done);
            else done(active && active.current() ? active.movie : nil);
        }];
    SGNowPlayingSetExtras(owner, @{MPNowPlayingInfoProperty3x4AnimatedArtwork: art}, title);
    published = identifier;
#if SG_DRIVER
    SGLog(@"shader port: offered 3:4 artwork for %@", SGShaderPortLogName(selected));
#endif
    selected.clipStatus = selected.lockStyle ? SGL(@"clover.lock.card", @"Card ready") : SGL(@"clover.lock.clip", @"Clip ready");
}

static void cancelWork(void) {
    generation++;
    stopCue();
    SGShaderPortCancelLockClip();
    if (waitingForMovie) movieFeed = nil;
    waitingForMovie = readingPoster = NO;
}

static void resetTrack(SGPortShader *pick, NSString *uri) {
    cancelWork();
    nativeCards = nil;
    cueClock = (SGPortCueClock){0};
    cardNamespace = nil;
    translatedLines = nil;
    translatedTrack = translatedLanguage = readingTag = nil;
    if (pick && SGShaderPortLockOverride()) {
        retireOffer();
        SGNowPlayingClearExtrasForTrack(owner, SGPlayerState().track.trackTitle);
    } else clearOffer();
    selected.clipStatus = nil;
    selected = pick;
    trackURI = uri;
    artworkChecks = 0;
    fallbackCover = nil;
    movieFeed = nil;
}

static void updateMovie(SPTPlayerTrack *track, BOOL foreground) API_AVAILABLE(ios(26.0)) {
    if (selected.builtInPrism && movieFeed) return;
    SGShaderPortFeed *snapshot = selected.builtInPrism ? [SGShaderPortFeed new] :
        [SGShaderPortCurrentFeed() movieSnapshotForURI:trackURI
        labels:[SGShaderPortFeed labelsForTrack:track] replacing:movieFeed];
    if (!snapshot) return;
    movieFeed = snapshot;
    waitingForMovie = YES;
    NSUInteger round = ++generation;
    SGShaderPortLockClip(selected, snapshot, foreground, ^(NSURL *file) {
        if (round != generation) return;
        if (!file) {
            waitingForMovie = NO;
            clearOffer();
            return;
        }
        readingPoster = YES;
        selected.clipStatus = SGL(@"clover.lock.preview", @"Preparing preview…");
        SGMotionPoster(file, ^(UIImage *image) {
            if (round != generation) return;
            waitingForMovie = readingPoster = NO;
            if (!image) {
                selected.clipStatus = SGL(@"clover.lock.preview_failed", @"Preview failed");
                clearOffer();
                return;
            }
            offer(file, readyImage(image), [@"shaders-" stringByAppendingString:file.lastPathComponent], round, nil);
        });
    });
}

static UIImage *coverFor(SPTPlayerTrack *track) {
    SGShaderPortFeed *feed = SGShaderPortCurrentFeed();
    UIImage *cover = [trackURI isEqual:feed.trackURI] ? feed.artwork : nil;
    if (cover) return cover;
    if (fallbackCover) return fallbackCover;
    NSDictionary *info = MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo;
    MPMediaItemArtwork *art = info[MPMediaItemPropertyArtwork];
    if ([track.trackTitle isEqual:info[MPMediaItemPropertyTitle]] &&
        [track.artistName isEqual:info[MPMediaItemPropertyArtist]] && [art isKindOfClass:MPMediaItemArtwork.class])
        fallbackCover = [art imageWithSize:CGSizeMake(480, 480)];
    return fallbackCover;
}

static void syncTranslation(NSString *track, NSArray *lines, BOOL reload) API_AVAILABLE(ios(26.0)) {
    if (!lines.count) {
        translatedLines = nil;
        return;
    }
    NSString *language = SGLyricsGeminiLanguage();
    BOOL automatic = SGRAutoTranslationEnabled();
    BOOL fresh = translatedLines != lines || ![translatedLanguage isEqual:language] || ![translatedTrack isEqual:track] ||
                 automatic != automaticTranslation;
    if (!fresh && !reload) return;
    NSUInteger revision = SGRAutoTranslationRevision();
    fresh = fresh || translatedRevision != revision;
    translatedRevision = revision;
    automaticTranslation = automatic;
    translatedTrack = track;
    translatedLanguage = language;
    translatedLines = lines;
    NSUInteger round = generation;
    BOOL (^current)(void) = ^BOOL{
        return round == generation && translatedLines == lines && [track isEqual:SGKaraokePlayingTrack()] &&
            lines == SGKaraokeLinesForTrack(track) && [language isEqual:SGLyricsGeminiLanguage()] &&
            revision == translatedRevision && automatic == SGRAutoTranslationEnabled() &&
            selected == SGShaderPortLockPick() && !SGCloverPaused();
    };
    void (^loaded)(void) = ^{ if (current()) update(); };
    if (fresh && automatic) SGRAutoTranslateWithoutView(track, lines, current, loaded);
    else SGLyricsLoadTranslation(track, language, lines, current, loaded);
}

static void offerNativeCard(SPTPlayerTrack *track, NSString *song, NSArray<SGKaraokeLine *> *lines,
                            NSInteger index, BOOL resting, SGPortTrace *trace) API_AVAILABLE(ios(26.0)) {
    SGKaraokeLine *under = nil;
    SGKaraokeLine *line = resting ? nil : SGLyricsShownLine(song, lines, index, &under);
    SGKaraokeLine *next = SGLyricsShownLine(song, lines, index + 1, NULL);
    SGKaraokeLine *previous = SGLyricsShownLine(song, lines, resting ? index : index - 1, NULL);
    NSString *words = line ? SGKaraokeLineText(line) : nil;
    NSString *translation = line ? SGLyricsShownTranslation(lines[index]) : nil;
    if (!translation.length && under) translation = SGKaraokeLineText(under);
    NSString *following = next ? SGKaraokeLineText(next) : nil;
    if (!words.length && !following.length) {
        words = track.trackTitle;
        translation = track.artistName;
    }
    SGPortCardCueText *text = [[SGPortCardCueText alloc] initWithLine:words translation:translation next:following
        previous:previous ? SGKaraokeLineText(previous) : nil index:index + 1 count:lines.count
        timeMs:line ? lines[index].start : -1 nextTimeMs:next ? lines[index + 1].start : -1];
    NSArray *key = nativeCards.coverOnly ? @[cardNamespace] :
        @[cardNamespace, readingTag, text.line, text.translation, text.next, text.previous, @(text.index), @(text.count), @(text.timeMs), @(text.nextTimeMs)];
    if (trace && line == lines[index] && !translation.length)
        key = [key arrayByAddingObjectsFromArray:@[trace.identity,@(timeline)]];
    else trace = nil;
    if ([nativeKey isEqualToArray:key]) return;
    NSData *bytes = [NSJSONSerialization dataWithJSONObject:key options:0 error:nil];
    if (!bytes) return;
    NSString *identifier = [@"clover-native-" stringByAppendingString:SGDataSHA256(bytes)];
    if ([published isEqual:identifier]) return;
    offer(nil, [nativeCards requestForIdentifier:identifier cue:text], identifier, generation, trace);
    if ([published isEqual:identifier]) nativeKey = key;
}

static void updateCard(SPTPlayerState *state) API_AVAILABLE(ios(26.0)) {
    BOOL playing = state.isPlaying && !state.isPaused;
    BOOL foreground = !resigned && UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
    UIImage *cover = coverFor(state.track);
    BOOL dim = SGFlag(SGKeyLockScreenDimArtwork, NO);
    if (!nativeCards || nativeCards.cover != cover || nativeCards.dimArtwork != dim) {
        nativeCards = [[SGPortNativeCard alloc] initWithStyle:selected.lockStyle cover:cover dimArtwork:dim
            title:state.track.trackTitle artist:state.track.artistName album:[state.track.metadata[@"album_title"] description]];
        cardNamespace = NSUUID.UUID.UUIDString;
    }
    if (nativeCards.coverOnly) {
        stopCue();
        offerNativeCard(state.track, nil, nil, -1, YES, nil);
        return;
    }
    readingTag = SGLyricsShownLineTag();
    NSString *track = SGKaraokePlayingTrack();
    NSArray<SGKaraokeLine *> *lines = track ? SGKaraokeLinesForTrack(track) : nil;
    if (track && !lines && !SGKaraokeLooking(track)) {
        if (foreground) SGKaraokeRequestLyrics(track);
        else if (playing) {
            // All player observers must finish changing the lyric visit before it owns a request.
            dispatch_async(dispatch_get_main_queue(), ^{
                if (SGShaderPortNeedsLockLyrics() && [track isEqual:SGKaraokePlayingTrack()] &&
                    !SGKaraokeLooking(track) && !SGKaraokeLinesForTrack(track)) SGKaraokeRequestLyrics(track);
            });
        }
    }
    if (SGKaraokePublishedTiming(lines) == SGKaraokeTimingNone) {
        translatedLines = nil;
        stopCue();
        offerNativeCard(state.track, nil, nil, -1, YES, nil);
        return;
    }
    syncTranslation(track, lines, NO);
    NSInteger position = SGKaraokePositionMs() - SGKaraokeDelayMs();
    NSInteger index = SGKaraokeLeadLine(lines, position);
    SGKaraokeLine *line = index >= 0 ? lines[index] : nil;
    SGKaraokeLine *next = index + 1 < (NSInteger)lines.count ? lines[index + 1] : nil;
    SGPortCue timing = SGPortCueAt(position, line != nil, line ? SGKaraokeSungEnd(line) : 0, next != nil, next.start, SGKaraokeBreakMs);
    double rate = state.playbackSpeed > 0 ? state.playbackSpeed : 1;
    SGPortTrace *trace = nil;
    if (playing && line && !timing.resting && SGPortIsEdition(selected.lockStyle[@"edition"]) &&
        SGFlag(SGKeyShaderPortCardTrace, NO) && !UIAccessibilityIsReduceMotionEnabled() &&
        SGShaderHeat() == NSProcessInfoThermalStateNominal) {
        double now = CACurrentMediaTime();
        if (rate != cueClock.rate || SGPortCueMoved(cueClock,now,position)) timeline++;
        cueClock = (SGPortCueClock){position,now,rate};
        trace = [[SGPortTrace alloc] initWithLine:line nextLead:next ? MAX(next.start,SGKaraokeSungEnd(line)) : -1
            clock:cueClock estimates:SGFlag(SGKeyLyricsSimulateWords,NO)];
        if (trace && (timing.delayMs <= 0 || trace.sliceEndMs < position + timing.delayMs))
            timing.delayMs = trace.sliceEndMs - position;
    } else cueClock = (SGPortCueClock){0};
    if (playing && timing.delayMs > 0)
        wakeAfter(MAX(.05, (timing.delayMs + 5.) / (1000. * rate)));
    else stopCue();
    offerNativeCard(state.track, track, lines, index, timing.resting, trace);
}

static void update(void) {
    SGPortShader *pick = SGShaderPortLockPick();
    SPTPlayerState *state = SGPlayerState();
    NSString *uri = SGURIString(state.track.URI);
    if (!pick || SGCloverPaused() || !uri.length || !state.track.trackTitle.length) {
        if (selected) resetTrack(nil, nil);
        return;
    }
    if (pick != selected || ![uri isEqual:trackURI]) resetTrack(pick, uri);
    BOOL foreground = !resigned && UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
    if (!foreground && !pick.lockStyle && !pick.builtInPrism) {
        if (!published) clearOffer();
        return;
    }
    if (![MPNowPlayingInfoCenter.supportedAnimatedArtworkKeys containsObject:MPNowPlayingInfoProperty3x4AnimatedArtwork]) {
        if (waitingForMovie || nativeCards || published || SGShaderPortLockOverride()) {
            resetTrack(pick, uri);
            clearOffer();
        }
        pick.clipStatus = SGL(@"clover.lock.support", @"Waiting for 3:4 artwork support");
        if (foreground && artworkChecks++ < 6) wakeAfter(1);
        else stopCue();
        return;
    }
    if (pick.lockStyle) updateCard(state);
    else {
        stopCue();
        if (!state.isPlaying || state.isPaused) {
            if (waitingForMovie && !readingPoster) cancelWork();
            if (!published && !waitingForMovie) {
                clearOffer();
                pick.clipStatus = SGL(@"clover.lock.playback", @"Waiting for playback");
            }
            return;
        }
        updateMovie(state.track, foreground);
    }
}

API_AVAILABLE(ios(26.0))
@interface SGShaderLockObserver : NSObject <SGPlayerStateObserver>
@end
@implementation SGShaderLockObserver {
    NSString *_track;
    NSTimeInterval _position, _reported;
}
- (void)playerStateDidReport:(SPTPlayerState *)state {
    if (!selected.lockStyle) return;
    NSString *uri = SGURIString(state.track.URI);
    NSTimeInterval now = CACurrentMediaTime();
    NSTimeInterval position = state.position;
    BOOL playing = state.isPlaying && !state.isPaused;
    NSTimeInterval expected = _position + (playing ? (now - _reported) * state.playbackSpeed : 0);
    BOOL seek = [uri isEqual:_track] && (playing ? fabs(position - expected) > .05 : position != _position);
    _track = uri;
    _position = position;
    _reported = now;
    if (seek) update();
}
- (void)playerStateDidChange:(SPTPlayerState *)state {
    if (selected || SGShaderPortOn()) {
        update();
    }
}
@end


__attribute__((constructor)) static void installLockScreen(void) {
    if (SGShaderPortOn()) dispatch_async(dispatch_get_main_queue(), ^{ SGShaderPortLibrary(); });
    if (@available(iOS 26.0, *)) {
        previewQueue = dispatch_queue_create("spotifyglass.clover.preview",
            dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_UTILITY, 0));
        static SGShaderLockObserver *observer;
        observer = [SGShaderLockObserver new];
        SGAddPlayerStateObserver(observer);
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        for (NSString *name in @[UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification]) {
            [center addObserverForName:name object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
                if (resigned) return;
                resigned = YES;
                if (!selected || selected.lockStyle) return;
                cancelWork();
                if (selected.builtInPrism && !published) { update(); return; }
                if (!published) {
                    clearOffer();
                    selected.clipStatus = SGL(@"clover.lock.foreground", @"Waiting for foreground");
                }
            }];
        }
        for (NSString *name in @[NSUserDefaultsDidChangeNotification, SGLyricsReadingsDidChangeNotification,
                                 SGLyricsAIResultDidChangeNotification, SGLyricsLanguageDidChangeNotification,
                                 SGLyricsTranslationSavedNotification, SGLyricsTranslationsDidChangeNotification,
                                 SGRAutoTranslationDidChangeNotification]) {
            [center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (!nativeCards) return;
                    if ([name isEqual:NSUserDefaultsDidChangeNotification]) {
                        SGPrefsChanged();
                        if (nativeCards.dimArtwork == SGFlag(SGKeyLockScreenDimArtwork, NO) &&
                            (nativeCards.coverOnly || ([readingTag isEqual:SGLyricsShownLineTag()] &&
                             (!translatedLines || (automaticTranslation == SGRAutoTranslationEnabled() &&
                              [translatedLanguage isEqual:SGLyricsGeminiLanguage()]))))) return;
                    } else if (nativeCards.coverOnly) return;
                    if ([name isEqual:SGRAutoTranslationDidChangeNotification] &&
                        translatedRevision != SGRAutoTranslationRevision()) translatedLines = nil;
                    BOOL saved = [name isEqual:SGLyricsTranslationSavedNotification];
                    if (saved || [name isEqual:SGLyricsTranslationsDidChangeNotification]) {
                        NSString *track = SGKaraokePlayingTrack();
                        if (!track ||
                            (saved && (![note.object isEqual:track] || ![note.userInfo[@"language"] isEqual:SGLyricsGeminiLanguage()]))) return;
                        syncTranslation(track, SGKaraokeLinesForTrack(track), YES);
                    }
                    update();
                });
            }];
        }
        for (NSString *name in @[SGShaderPortDidChangeNotification, SGShaderPortPaletteReadyNotification,
                                 SGKaraokeLinesKeptNotification, SGPlayerSpeedDidChangeNotification, UIApplicationDidBecomeActiveNotification,
                                 SGLyricsOffsetsDidChangeNotification, NSProcessInfoThermalStateDidChangeNotification, SGPerformanceChanged,
                                 UIAccessibilityReduceMotionStatusDidChangeNotification, NSProcessInfoPowerStateDidChangeNotification]) {
            [center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
                if (NSThread.isMainThread && ![name isEqual:UIApplicationDidBecomeActiveNotification] && !SGShaderPortOn()) {
                    if (selected) resetTrack(nil, nil);
                    return;
                }
                dispatch_async(dispatch_get_main_queue(), ^{
                    if ([name isEqual:UIApplicationDidBecomeActiveNotification]) {
                        if (resigned && selected.builtInPrism && waitingForMovie && !readingPoster) cancelWork();
                        resigned = NO;
                    }
                    if ([name isEqual:UIApplicationDidBecomeActiveNotification] ||
                        ([name isEqual:SGShaderPortDidChangeNotification] &&
                         [note.object isEqual:@(SGShaderPortSpotLockScreen)])) {
                        artworkChecks = 0;
                        if (!waitingForMovie && !published) movieFeed = nil;
                    }
                    update();
                });
            }];
        }
        [center addObserverForName:SGNowPlayingInfoDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
            if (!SGShaderPortOn()) return;
            dispatch_async(dispatch_get_main_queue(), ^{
                if (SGShaderPortLockPick()) update();
            });
        }];
        if (SGShaderPortOn()) dispatch_async(dispatch_get_main_queue(), ^{ update(); });
    }
}
