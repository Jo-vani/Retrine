// The lock screen's artwork moves: the track's Canvas, else Apple Music's animated album cover, and with
// Every song chosen, failing both, the selected fallback background (SGFluidClip.h). iOS 26 takes a
// local video through MPMediaItemAnimatedArtwork under one of two now playing keys, 1:1 or 3:4, of those
// the system lists. It rides on Spotify's now playing info as an extra (Shared/Player/NowPlayingExtras.h).
//
// The system turns down a clip of another shape than its key's, and a preview still of another shape with
// it, so a clip that does not fit (a Canvas is mostly 9:16) is cut to the key's shape about its middle, and
// the still is filled to the size the system asks for. Cuts wait for a video request outside active demand.
// Files are kept:
// the cut by the clip and shape, the cover's clip by the picture
// the track names, so an album's songs share one.
//
// The choice is read on every track, and a change applies at once: Off takes the clip away, Moving artwork
// and Every song look the playing track up. Lyrics is LyricsArtwork.x's, which reads it the same way, so the
// lock screen widget's star (LockScreenStar.x) can swap the two without a restart. Moving artwork with
// lyrics looks the track up too and hands its clip to LyricsArtwork.x, which draws the lines over it.
#import <MediaPlayer/MediaPlayer.h>
#import <objc/runtime.h>
#import <os/lock.h>
#import <stdatomic.h>
#import "Core/SGCore.h"
#import "Core/SGPowerMode.h"
#import "Core/SGOptionalWork.h"
#import "AnimatedArtwork.h"
#import "SGLockArtworkStart.h"
#import "SGFluidClip.h"
#import "SGMotionClip.h"
#import "SGAlbumCovers.h"
#import "Shared/LockScreenLyrics/LockScreenLyrics.h"
#import "Shared/LockScreenLyrics/SGLyricsClip.h"
#import "Shared/Player/NowPlayingExtras.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SGLastTrack.h"
#import "Shared/LyricsBackground/LyricsBackground.h"

// How far a clip's width over height may be from its key's and still be taken as it is.
static const CGFloat kSameShape = 0.02;
// A request also primes the next offer during a run of skips.
static const NSTimeInterval kMotionDemandWindow = 15;

// Shared lazy backdrop state for a single Every Song offer.
@interface SGLockCoverOffer : NSObject {
@public
    os_unfair_lock lock;
    UIImage *backdrop;
    BOOL attempted;
}
@end
@implementation SGLockCoverOffer
@end

// The URLs pin their files in the store. MediaPlayer handlers and IDs still belong to one track only.
@interface SGLockNextVideo : NSObject
@property (nonatomic, copy) NSString *uri;
@property (nonatomic) NSURL *source, *file;
@property (nonatomic) UIImage *poster;
@property (nonatomic) NSProgress *token;
@property (nonatomic) CGFloat ratio;
@end
@implementation SGLockNextVideo
@end

static SGLockNextVideo *sg_nextVideo;
static NSURL *sg_earlyFile;
static CFAbsoluteTime sg_changedAt;
static NSString *sg_title;
static NSString *sg_trackURI;
static NSArray *sg_coverSource;
static NSUInteger sg_coverRequest;
static MPMediaItemArtwork *sg_nativeArtwork;
static BOOL sg_authoritativeCover;
static NSUInteger sg_coverRevision;
static NSString *sg_coverPublishedID;
static NSURL *sg_coverFile;
static NSString *sg_picture;   // the picture the track names, for the cover's clip
static NSUInteger sg_walk;   // presentation generation: track, choice and plain/lyrics ownership
static _Atomic(SGLockArtwork) sg_choice; // applied on main, sampled by defaults posters
static _Atomic(CFAbsoluteTime) sg_demandAt;
static dispatch_queue_t sg_queue;   // cuts clips and makes the cover's, one at a time
static SGMotionFollower *sg_follower;
// A source is fetched once. Only its presentation waits for MediaPlayer's capabilities/cover.
static NSURL *sg_pendingFile;
static NSString *sg_pendingPicture;
static UIImage *sg_poster;
static BOOL sg_loadingPoster;
static NSString *sg_fallbackPicture;
static UIImage *sg_fallbackCover;
static BOOL sg_loadingCover, sg_coverLoading, sg_settingsPending;
static NSProgress *sg_presentation;
static NSProgress *sg_offered;
static NSProgress *sg_encodeToken;
static NSDictionary *sg_publishedExtras;
static SGLyricsBackgroundStyle sg_background;
static char sg_posterStillKey;
static SGShownTrack *sg_nextCover, *sg_currentCover;

static BOOL recentDemand(void) {
    CFAbsoluteTime asked = atomic_load(&sg_demandAt);
    return asked > 0 && CFAbsoluteTimeGetCurrent() - asked <= kMotionDemandWindow;
}

static BOOL mayPrimeVideo(void) {
    return recentDemand() && SGOptionalWorkMayRun(NO);
}

static void dropNextVideo(void) {
    [sg_nextVideo.token cancel];
    sg_nextVideo = nil;
}

static void clearLivePresentation(void) {
    [sg_encodeToken cancel];
    sg_encodeToken = nil;
    [sg_offered cancel];
    sg_offered = nil;
    sg_publishedExtras = nil;
}

// Cancel heavy work immediately on track skip while keeping already-ready preview/disk assets
// answerable until NowPlayingExtras strips or supersedes the outgoing track's live artwork.
static void retireLivePresentationForTrack(NSString *nextTitle) {
    [sg_encodeToken cancel];
    sg_encodeToken = nil;
    NSProgress *outgoing = sg_offered;
    sg_offered = nil;
    sg_publishedExtras = nil;
    SGNowPlayingClearExtrasForTrackWithRetire(@"motion", nextTitle, outgoing ? ^{ [outgoing cancel]; } : nil);
}

static void cancelPresentation(BOOL keepLive) {
    [sg_presentation cancel];
    sg_presentation = [NSProgress progressWithTotalUnitCount:1];
    sg_walk++;
    sg_pendingFile = nil;
    sg_pendingPicture = nil;
    sg_poster = nil;
    sg_loadingPoster = NO;
    sg_loadingCover = NO;
    sg_coverPublishedID = nil;
    if (!keepLive) clearLivePresentation();
}

static void publishExtras(NSDictionary *extras) {
    sg_publishedExtras = extras;
    if (extras.count && sg_title.length) SGNowPlayingSetExtras(@"motion", extras, sg_title);
}

// Album tracks share the disk clip, but not the lifetime of its MediaPlayer request handlers.
static NSString *motionArtworkID(NSURL *clip) {
    return [NSString stringWithFormat:@"%@/%@", sg_trackURI, clip.lastPathComponent];
}

API_AVAILABLE(ios(26.0))
static void retryPresentation(void);
API_AVAILABLE(ios(26.0))
static void showCover(NSString *picture);

// Moving artwork with lyrics walks the sources too, and hands the clip to LyricsArtwork.x.
static BOOL motionConfigured(SGLockArtwork choice) {
    return choice == SGLockArtworkMotion || choice == SGLockArtworkEverySong || choice == SGLockArtworkMotionLyrics;
}

static BOOL motionOn(SGLockArtwork choice) {
    return motionConfigured(choice) && !SGOptimizedModeActive();
}

void SGLockMotionNoteDemand(void) {
    if (!motionOn(atomic_load(&sg_choice))) return;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    CFAbsoluteTime previous = atomic_exchange(&sg_demandAt, now);
    if (previous <= 0 || now - previous > kMotionDemandWindow) {
        dispatch_async(dispatch_get_main_queue(), ^{ [sg_follower refreshAhead]; });
    }
}

// The key a clip shown at `shown` goes under, and the shape it is cut to (width over height): 3:4 under
// Every song when the system lists it, otherwise 1:1 for a square clip and 3:4 for others, each where the
// system lists it, else the other. nil while it lists neither, before MediaPlayer has started: a later
// now-playing update retries the pending presentation.
API_AVAILABLE(ios(26.0))
static NSString *keyFor(CGSize shown, CGFloat *ratio) {
    NSArray<NSString *> *keys = MPNowPlayingInfoCenter.supportedAnimatedArtworkKeys;
    BOOL square = shown.height > 0 && fabs(shown.width / shown.height - 1) <= kSameShape;
    BOOL tall = [keys containsObject:MPNowPlayingInfoProperty3x4AnimatedArtwork];
    BOOL wantSquare = square && sg_choice != SGLockArtworkEverySong;
    if ([keys containsObject:MPNowPlayingInfoProperty1x1AnimatedArtwork] && (wantSquare || !tall)) {
        *ratio = 1;
        return MPNowPlayingInfoProperty1x1AnimatedArtwork;
    }
    *ratio = 0.75;
    return tall ? MPNowPlayingInfoProperty3x4AnimatedArtwork : nil;
}

// `image` filled into `size` about its middle, at scale 1 and opaque, as the preview the system asked for.
static UIImage *filled(UIImage *image, CGSize size) {
    size = CGSizeMake(round(size.width), round(size.height));
    if (!image || size.width < 1 || size.height < 1 || image.size.width <= 0 || image.size.height <= 0) return image;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 1;
    format.opaque = YES;
    CGFloat scale = MAX(size.width / image.size.width, size.height / image.size.height);
    CGSize drawn = CGSizeMake(image.size.width * scale, image.size.height * scale);
    return [[[UIGraphicsImageRenderer alloc] initWithSize:size format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [image drawInRect:CGRectMake((size.width - drawn.width) / 2, (size.height - drawn.height) / 2, drawn.width, drawn.height)];
    }];
}

static MPMediaItemArtwork *attachStill(id owner, UIImage *image) {
    // Square slots use the bounds' aspect ratio; keep the long edge for portrait transition requests.
    CGFloat edge = MAX(image.size.width, image.size.height) * image.scale;
    MPMediaItemArtwork *still = [[MPMediaItemArtwork alloc] initWithBoundsSize:CGSizeMake(edge, edge) requestHandler:^UIImage *(CGSize size) {
        if (!isfinite(size.width) || !isfinite(size.height) || size.width <= 0 || size.height <= 0) return image;
        // Subpixel differences can straddle a rounding boundary in filled().
        if (fabs(size.width - size.height) < 1) size.width = size.height = MAX(size.width, size.height);
        return filled(image, size);
    }];
    objc_setAssociatedObject(owner, &sg_posterStillKey, still, OBJC_ASSOCIATION_RETAIN);
    return still;
}

static BOOL matchesInfo(SGShownTrack *track, NSDictionary *info) {
    if (![track.title isEqual:info[MPMediaItemPropertyTitle]]) return NO;
    NSString *uri = info[MPNowPlayingInfoPropertyExternalContentIdentifier];
    return ![uri isKindOfClass:NSString.class] || ![uri hasPrefix:@"spotify:"] || [track.uri isEqual:uri];
}

static MPMediaItemArtwork *standaloneStill(NSDictionary *info) {
    @synchronized (SGLockCoverOffer.class) {
        BOOL current = matchesInfo(sg_currentCover, info), next = matchesInfo(sg_nextCover, info);
        if (current == next) return nil;
        return objc_getAssociatedObject(current ? sg_currentCover : sg_nextCover, &sg_posterStillKey);
    }
}

// The system reads ordinary artwork between animated offers, including on a setter ahead of the player report.
MPMediaItemArtwork *SGLockMotionStillForInfo(NSDictionary *info) {
    SGLockArtwork choice = atomic_load(&sg_choice);
    if (!motionOn(choice) || SGFlag(SGKeyLockScreenKeepWidgetCover, NO)) return nil;
    id animated = info[MPNowPlayingInfoProperty3x4AnimatedArtwork] ?: info[MPNowPlayingInfoProperty1x1AnimatedArtwork];
    if (animated) return objc_getAssociatedObject(animated, &sg_posterStillKey);
    return choice == SGLockArtworkMotion ? standaloneStill(info) : nil;
}

API_AVAILABLE(ios(26.0))
static void applyChoice(SGLockArtwork choice) {
    if (sg_choice == choice) return;
    dropNextVideo();
    sg_coverFile = nil;
    BOOL restore = NO;
    if (sg_choice == SGLockArtworkMotion) {
        NSDictionary *info = MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo;
        // Clearing an animated extra resends its own dictionary. A standalone still has no extra to clear.
        restore = !info[MPNowPlayingInfoProperty3x4AnimatedArtwork] && !info[MPNowPlayingInfoProperty1x1AnimatedArtwork]
            && standaloneStill(info);
        @synchronized (SGLockCoverOffer.class) { sg_currentCover = sg_nextCover = nil; }
    }
    sg_choice = choice;
    if (restore) SGNowPlayingResend(nil, nil);
}

static NSURL *stillSource(SGShownTrack *track) {
    return SGAlbumCoverStillURL(track.albumURI) ?: track.artworkURL;
}

API_AVAILABLE(ios(26.0))
static void loadStill(SGShownTrack *track) {
    SGShownTrackArtwork(track, ^(UIImage *image) {
        if (!image || (track != sg_nextCover && track != sg_currentCover)) return;
        MPMediaItemArtwork *still = attachStill(track, image);
        // A paused skip may have had its only setter while the download was still in flight.
        if (SGLockMotionStillForInfo(MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo) == still)
            SGNowPlayingResend(nil, nil);
    });
}

API_AVAILABLE(ios(26.0))
static void resolveMissingStill(void) {
    if (sg_choice != SGLockArtworkMotion || sg_publishedExtras.count) return;
    NSDictionary *info = MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo;
    if (info[MPMediaItemPropertyArtwork] || ![sg_title isEqual:info[MPMediaItemPropertyTitle]]) return;
    SGShownTrack *track = SGShownTrackNow();
    if (!track.current || ![track.uri isEqual:sg_trackURI] || !matchesInfo(track, info)) return;
    NSURL *source = stillSource(track);
    if (!source || (matchesInfo(sg_currentCover, info) && [source isEqual:stillSource(sg_currentCover)])) return;
    @synchronized (SGLockCoverOffer.class) { sg_currentCover = track; }
    loadStill(track);
}

API_AVAILABLE(ios(26.0))
static void show(NSURL *file, UIImage *poster) {
    cancelPresentation(YES);
    sg_fallbackPicture = nil;
    sg_fallbackCover = nil;
    sg_coverFile = nil;
    sg_pendingFile = file;
    sg_poster = poster;
    retryPresentation();
}

API_AVAILABLE(ios(26.0))
static void failedVideo(void) {
    sg_pendingFile = nil;
    sg_poster = nil;
    if (sg_choice == SGLockArtworkEverySong && sg_picture.length) showCover(sg_picture);
    else {
        clearLivePresentation();
        if (sg_title.length) SGNowPlayingSetExtras(@"motion", nil, sg_title);
    }
}

static NSURL *cutURL(NSURL *file, CGFloat ratio, NSURL *crop) {
    return crop ?: SGMotionMadeFile([NSString stringWithFormat:@"cut 2\n%@\n%g", file.lastPathComponent, ratio]);
}

static void makeCut(NSURL *file, CGFloat ratio, NSURL *crop, NSURL *shaped, NSProgress *token, void (^done)(NSURL *)) {
    if (crop) {
        if (token.cancelled && ![NSFileManager.defaultManager fileExistsAtPath:crop.path]) { done(nil); return; }
        SGAlbumCoverMakeCrop(file, crop, ratio, done);
    } else {
        SGMotionMakeFile(shaped, YES, ^BOOL(NSURL *stage) { return SGMotionClipShapeWithProgress(file, ratio, stage, token); },
                         ^(BOOL ok) { done(ok ? shaped : nil); });
    }
}

static void prepareCut(NSURL *file, CGFloat ratio, UIImage *poster, NSProgress *token, void (^done)(NSURL *, UIImage *)) {
    NSURL *crop = SGAlbumCoverCropURL(file, ratio);
    makeCut(file, ratio, crop, cutURL(file, ratio, crop), token, ^(NSURL *made) {
        if (token.cancelled) return;
        UIImage *cutPoster = made ? filled(poster, CGSizeMake(round(poster.size.height * ratio), poster.size.height)) : nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!token.cancelled) done(made, cutPoster);
        });
    });
}

static void cutNextVideo(SGLockNextVideo *next) {
    next.token = [NSProgress progressWithTotalUnitCount:1];
    prepareCut(next.source, next.ratio, next.poster, next.token, ^(NSURL *made, UIImage *cutPoster) {
        next.token = nil;
        next.file = made;
        next.poster = cutPoster;
    });
}

// Both writers share the store's serial encoder. Requeue a speculative cut behind an actual request.
static void prioritizeRequest(NSURL *file) {
    dispatch_async(dispatch_get_main_queue(), ^{
        SGLockNextVideo *next = sg_nextVideo;
        if (!next.token || [next.source isEqual:file]) return;
        [next.token cancel];
        if (mayPrimeVideo()) cutNextVideo(next);
        else dropNextVideo();
    });
}

API_AVAILABLE(ios(26.0))
static void prepareNextVideo(NSString *uri, NSURL *file) {
    if (!file || !mayPrimeVideo()) return;
    CGFloat ratio;
    if (!keyFor(CGSizeZero, &ratio)) return;
    SGLockNextVideo *next = [SGLockNextVideo new];
    next.uri = uri;
    next.source = file;
    sg_nextVideo = next;
    SGMotionPoster(file, ^(UIImage *poster) {
        if (next != sg_nextVideo || !mayPrimeVideo() || poster.size.width <= 0 || poster.size.height <= 0) return;
        CGFloat target;
        if (!keyFor(poster.size, &target)) return;
        next.poster = poster;
        next.ratio = target;
        if (sg_choice == SGLockArtworkMotionLyrics || fabs(poster.size.width / poster.size.height - target) <= kSameShape)
            next.file = file;
        else cutNextVideo(next);
    });
}

API_AVAILABLE(ios(26.0))
static BOOL showReadyVideo(NSString *uri, NSURL *confirmed) {
    SGLockNextVideo *next = sg_nextVideo;
    if (!next.poster || ![next.uri isEqual:uri] || (confirmed && ![next.source isEqual:confirmed])) return NO;
    sg_nextVideo = nil;
    if (!confirmed) sg_earlyFile = next.source;
    show(next.file ?: next.source, next.poster);
    return YES;
}

API_AVAILABLE(ios(26.0))
static void offerVideo(void) {
    NSURL *file = sg_pendingFile;
    NSUInteger walk = sg_walk;
    if (!sg_poster) {
        if (sg_loadingPoster) return;
        sg_loadingPoster = YES;
        SGMotionPoster(file, ^(UIImage *poster) {
            if (walk != sg_walk) return;
            sg_loadingPoster = NO;
            // A bad file is not retried on every info update.
            if (!poster || poster.size.width <= 0 || poster.size.height <= 0) {
                failedVideo();
                return;
            }
            sg_poster = poster;
            retryPresentation();
        });
        return;
    }
    UIImage *poster = sg_poster;
    CGFloat ratio;
    NSString *key = keyFor(poster.size, &ratio);
    if (!key) return;
    BOOL fits = fabs(poster.size.width / poster.size.height - ratio) <= kSameShape;
    if (sg_loadingPoster) return;
    if (!fits && mayPrimeVideo()) {
        sg_loadingPoster = YES;
        prepareCut(file, ratio, poster, sg_presentation, ^(NSURL *made, UIImage *cutPoster) {
            if (walk != sg_walk || SGLockScreenArtwork() != sg_choice) return;
            sg_loadingPoster = NO;
            if (!cutPoster) { failedVideo(); return; }
            sg_pendingFile = made;
            sg_poster = cutPoster;
            retryPresentation();
        });
        prioritizeRequest(file);
        return;
    }
    NSURL *crop = fits ? nil : SGAlbumCoverCropURL(file, ratio);
    NSURL *shaped = fits ? file : cutURL(file, ratio, crop);
    [sg_encodeToken cancel];
    [sg_offered cancel];
    NSProgress *offered = [NSProgress progressWithTotalUnitCount:1];
    NSProgress *encodeToken = [NSProgress progressWithTotalUnitCount:1];
    sg_offered = offered;
    sg_encodeToken = encodeToken;
    MPMediaItemAnimatedArtwork *artwork = [[MPMediaItemAnimatedArtwork alloc] initWithArtworkID:motionArtworkID(shaped)
        previewImageRequestHandler:^(CGSize wanted, void (^completion)(UIImage *)) {
            if (offered.cancelled) { completion(nil); return; }
            if (!encodeToken.cancelled) SGLockMotionNoteDemand();
            UIImage *resized = filled(poster, wanted);
            completion(offered.cancelled ? nil : resized);
        }
        videoAssetFileURLRequestHandler:^(CGSize wanted, void (^completion)(NSURL *)) {
            if (offered.cancelled) { completion(nil); return; }
            if (!encodeToken.cancelled) SGLockMotionNoteDemand();
            if (fits) { completion(file); return; }
            makeCut(file, ratio, crop, shaped, encodeToken, ^(NSURL *made) {
                completion(offered.cancelled ? nil : made);
                if (!made) dispatch_async(dispatch_get_main_queue(), ^{
                    if (walk != sg_walk || offered.cancelled || encodeToken.cancelled || SGLockScreenArtwork() != sg_choice) return;
                    failedVideo();
                });
            });
            prioritizeRequest(file);
        }];
    attachStill(artwork, poster);
    publishExtras(@{key: artwork});
    sg_pendingFile = nil;
    sg_poster = nil;
    SGLog(@"lock motion: %@, %.0fx%.0f, as %@ after %.0f ms", file.lastPathComponent, poster.size.width, poster.size.height,
          ratio == 1 ? @"1:1" : @"3:4", (CFAbsoluteTimeGetCurrent() - sg_changedAt) * 1000);
}

// Under Moving artwork with lyrics: the clip found for the track, and whether LyricsArtwork.x asked for it
// plain (the track has no synced lines) and it shows so.
static NSURL *sg_lyricsFile;
static BOOL sg_plain, sg_plainShown;

void SGLockMotionShowPlain(BOOL plain) {
    if (@available(iOS 26.0, *)) {
        sg_plain = plain;
        BOOL want = plain && sg_choice == SGLockArtworkMotionLyrics && sg_lyricsFile;
        BOOL retireRetained = !plain && sg_choice == SGLockArtworkMotionLyrics && (sg_offered || sg_publishedExtras.count);
        if (want == sg_plainShown && !retireRetained) return;
        if (want) {
            cancelPresentation(YES);
            sg_plainShown = YES;
            if (!showReadyVideo(sg_trackURI, sg_lyricsFile)) show(sg_lyricsFile, nil);
        } else {
            SPTPlayerState *state = SGPlayerState();
            NSString *uri = SGURIString(state.track.URI);
            sg_plainShown = NO;
            if (!sg_trackURI.length || [uri isEqualToString:sg_trackURI]) {
                cancelPresentation(NO);
                if (sg_title.length) SGNowPlayingSetExtras(@"motion", nil, sg_title);
            } else {
                cancelPresentation(YES);
                retireLivePresentationForTrack(state.track.trackTitle);
            }
        }
        SGLog(@"lock motion: %@", want ? [NSString stringWithFormat:@"%@ shown plain, the track has no synced lines", sg_lyricsFile.lastPathComponent]
                                       : @"the plain clip taken off for the lyrics");
    }
}

// The picture the track names, so the songs of an album share a clip; the track itself when it names none.
static NSString *pictureOf(SPTPlayerTrack *track) {
    NSDictionary *metadata = track.metadata;
    if ([metadata isKindOfClass:NSDictionary.class]) {
        for (NSString *field in @[@"image_xlarge_url", @"image_large_url", @"image_url"]) {
            id value = metadata[field];
            if ([value isKindOfClass:NSString.class] && [value length]) return value;
        }
    }
    return SGURIString(track.URI);
}

// The cover's clip is 3:4 (SGLyricsClipSize), so it goes only where the system lists that key.
API_AVAILABLE(ios(26.0))
static void showCover(NSString *picture) {
    cancelPresentation(YES);
    sg_fallbackPicture = picture;
    sg_pendingPicture = picture;
    retryPresentation();
}

static BOOL currentCoverRequest(NSUInteger request, SGShownTrack *track) {
    SGShownTrack *now = SGShownTrackNow();
    return request == sg_coverRequest && sg_fallbackPicture && SGLockScreenArtwork() == SGLockArtworkEverySong
        && now.current && [now.uri isEqual:sg_trackURI] && [now.uri isEqual:track.uri]
        && [(SGAlbumCoverStillURL(now.albumURI) ?: now.artworkURL).absoluteString isEqual:sg_coverSource.lastObject];
}

static void setFallbackCover(UIImage *cover) {
    if (sg_fallbackCover.CGImage != cover.CGImage) {
        sg_coverRevision++;
        sg_coverFile = nil;
    }
    sg_fallbackCover = cover;
    sg_pendingPicture = sg_fallbackPicture;
}

// Native pixels are provisional, not proof of ownership. Keep observing new objects until
// the URI loader succeeds, including when a paused fallback has already been published.
static void refreshNativeCover(void) {
    if (sg_authoritativeCover || ![SGURIString(SGPlayerState().track.URI) isEqual:sg_trackURI]) return;
    NSDictionary *info = MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo;
    MPMediaItemArtwork *native = info[MPMediaItemPropertyArtwork];
    if (![info[MPMediaItemPropertyTitle] isEqual:sg_title] || ![native isKindOfClass:MPMediaItemArtwork.class]
        || native == sg_nativeArtwork) return;
    sg_nativeArtwork = native;
    CGSize size = SGFluidClipSize(UIScreen.mainScreen.nativeBounds.size.width);
    UIImage *cover = [native imageWithSize:CGSizeMake(size.height, size.height)];
    if (cover.CGImage) setFallbackCover(cover);
}

// Loading is independent of native rendering. Neither missing metadata nor a failure
// removes available pixels. Install source state before the possibly synchronous cache hit.
API_AVAILABLE(ios(26.0))
static void refreshCover(void) {
    SGShownTrack *track = SGShownTrackNow();
    NSURL *url = track.current && [track.uri isEqual:sg_trackURI] ? SGAlbumCoverStillURL(track.albumURI) ?: track.artworkURL : nil;
    NSArray *source = @[sg_trackURI ?: @"", url.absoluteString ?: @""];
    if ([sg_coverSource isEqual:source]) return;
    sg_coverSource = source;
    sg_authoritativeCover = NO;
    sg_nativeArtwork = nil;
    sg_coverLoading = NO;
    NSUInteger request = ++sg_coverRequest;
    if (!url) return;
    sg_coverLoading = YES;
    SGShownTrackArtworkBounded(track, ^BOOL {
        return currentCoverRequest(request, track);
    }, ^(UIImage *cover) {
        if (!currentCoverRequest(request, track)) return;
        sg_coverLoading = NO;
        if (cover) {
            sg_authoritativeCover = YES;
            setFallbackCover(cover);
        }
        retryPresentation();
    });
}

// Fingerprint canonical pixels, not a native wrapper or the track that supplied it.
// The worker retains only the last revision's digest, never an encoded full-size cover.
static NSString *coverSource(CGImageRef cover, NSUInteger revision) {
    if (!cover) return @"no-cover";
    static NSUInteger lastRevision;
    static NSString *digest;
    if (digest && lastRevision == revision) return digest;
    NSString *fresh = SGLyricsBackgroundCoverDigest(cover);
    if (!fresh) return nil;
    digest = fresh;
    lastRevision = revision;
    return digest;
}

API_AVAILABLE(ios(26.0))
static void offerCover(void) {
    if (![MPNowPlayingInfoCenter.supportedAnimatedArtworkKeys containsObject:MPNowPlayingInfoProperty3x4AnimatedArtwork]) return;
    if (sg_loadingCover) return;
    UIImage *cover = sg_fallbackCover;
    // Wait for an in-flight cover download (or native cover arrival) instead of flashing a blank no-cover offer.
    if (!cover && sg_coverLoading && sg_background.mode != SGLyricsBackgroundSolid) return;
    CGSize size = SGFluidClipSize(UIScreen.mainScreen.nativeBounds.size.width);
    sg_loadingCover = YES;
    NSUInteger walk = sg_walk;
    NSUInteger revision = sg_coverRevision;
    NSProgress *token = sg_presentation;
    NSString *publishedID = sg_coverPublishedID;
    SGLyricsBackgroundStyle background = sg_background;
    NSString *picture = sg_pendingPicture;
    void (^publish)(NSURL *) = ^(NSURL *file) {
            if (token.cancelled || walk != sg_walk || SGLockScreenArtwork() != sg_choice) return;
            sg_loadingCover = NO;
            if (revision != sg_coverRevision) {
                retryPresentation();
                return;
            }
            if (![MPNowPlayingInfoCenter.supportedAnimatedArtworkKeys containsObject:MPNowPlayingInfoProperty3x4AnimatedArtwork]) return;
            if ([file.lastPathComponent isEqual:publishedID]) {
                sg_pendingPicture = nil;
                return;
            }
            if (!file) return;
            // Retire lazy work only for a different content identity, not for another
            // native wrapper of the same pixels. One worker coalesces intervening changes.
            [sg_encodeToken cancel];
            [sg_offered cancel];
            NSProgress *offered = [NSProgress progressWithTotalUnitCount:1];
            NSProgress *encodeToken = [NSProgress progressWithTotalUnitCount:1];
            sg_offered = offered;
            sg_encodeToken = encodeToken;
            sg_coverPublishedID = file.lastPathComponent;
            sg_coverFile = cover ? file : nil;
            sg_pendingPicture = nil;
            SGLockCoverOffer *offer = [SGLockCoverOffer new];
            offer->lock = OS_UNFAIR_LOCK_INIT;
            UIImage *(^renderBackdropOnQueue)(void) = ^UIImage *{
                if (offered.cancelled) return nil;
                os_unfair_lock_lock(&offer->lock);
                BOOL have = offer->attempted;
                UIImage *image = offer->backdrop;
                os_unfair_lock_unlock(&offer->lock);
                if (!have) {
                    if (encodeToken.cancelled) return nil;
                    CGImageRef rendered = SGLyricsBackgroundCreate(cover.CGImage, size, background);
                    image = rendered ? [UIImage imageWithCGImage:rendered] : nil;
                    CGImageRelease(rendered);
                    os_unfair_lock_lock(&offer->lock);
                    offer->backdrop = image;
                    offer->attempted = YES;
                    os_unfair_lock_unlock(&offer->lock);
                }
                return offered.cancelled ? nil : image;
            };
            UIImage *(^resolveBackdrop)(void) = ^UIImage *{
                os_unfair_lock_lock(&offer->lock);
                BOOL ready = offer->attempted;
                UIImage *cached = offer->backdrop;
                os_unfair_lock_unlock(&offer->lock);
                if (ready) return offered.cancelled ? nil : cached;
                if (encodeToken.cancelled) return nil;
                __block UIImage *image = nil;
                dispatch_sync(sg_queue, ^{ image = renderBackdropOnQueue(); });
                return image;
            };
            BOOL (^write)(NSURL *) = ^BOOL(NSURL *stage) {
                if (offered.cancelled || encodeToken.cancelled) return NO;
                UIImage *image = resolveBackdrop();
                return image && !offered.cancelled && !encodeToken.cancelled && SGFluidClipWrite(stage, image.CGImage, size, ^BOOL {
                    return !offered.cancelled && !encodeToken.cancelled;
                });
            };
            // The store serializes the warm write and subsequent requests, including cache hits.
            if (cover && mayPrimeVideo()) SGMotionMakeFile(file, YES, write, ^(BOOL ok) {});
            MPMediaItemAnimatedArtwork *artwork = [[MPMediaItemAnimatedArtwork alloc] initWithArtworkID:motionArtworkID(file)
                previewImageRequestHandler:^(CGSize wanted, void (^completion)(UIImage *)) {
                    if (offered.cancelled) { completion(nil); return; }
                    if (!encodeToken.cancelled) SGLockMotionNoteDemand();
                    os_unfair_lock_lock(&offer->lock);
                    BOOL ready = offer->attempted;
                    UIImage *cached = offer->backdrop;
                    os_unfair_lock_unlock(&offer->lock);
                    if (ready) {
                        completion(offered.cancelled ? nil : cached);
                        return;
                    }
                    if (encodeToken.cancelled) { completion(nil); return; }
                    dispatch_async(sg_queue, ^{
                        // Already rendered at the clip's exact 3:4 raster; never reshape it to an arbitrary request.
                        completion(renderBackdropOnQueue());
                    });
                }
                videoAssetFileURLRequestHandler:^(CGSize wanted, void (^completion)(NSURL *)) {
                    if (offered.cancelled) { completion(nil); return; }
                    if (!encodeToken.cancelled) SGLockMotionNoteDemand();
                    SGMotionMakeFile(file, YES, write, ^(BOOL ok) {
                        completion(ok && !offered.cancelled ? file : nil);
                    });
                    prioritizeRequest(file);
                }];
            publishExtras(@{MPNowPlayingInfoProperty3x4AnimatedArtwork: artwork});
    };
    if (sg_coverFile) {
        publish(sg_coverFile);
        return;
    }
    dispatch_async(sg_queue, ^{
        if (token.cancelled) return;
        NSString *source = coverSource(cover.CGImage, revision);
        NSURL *file = source ? SGMotionMadeFile([NSString stringWithFormat:@"background\n%@\n%@\n%gx%g\n%@\n%d",
                                      picture, SGLyricsBackgroundIdentity(background), size.width, size.height, source, SGFluidClipFPS]) : nil;
        dispatch_async(dispatch_get_main_queue(), ^{ publish(file); });
    });
}

API_AVAILABLE(ios(26.0))
static void retryPresentation(void) {
    // No polling and no decoding while unsupported. Repeated native updates only check capability.
    // A queued notification from before a setting change must not revive the old presentation.
    if (sg_settingsPending || SGLockScreenArtwork() != sg_choice) return;
    if (sg_fallbackPicture) {
        if (![SGURIString(SGPlayerState().track.URI) isEqual:sg_trackURI]) return;
        refreshCover();
        if ([MPNowPlayingInfoCenter.supportedAnimatedArtworkKeys containsObject:MPNowPlayingInfoProperty3x4AnimatedArtwork])
            refreshNativeCover();
    }
    if (sg_pendingPicture) offerCover();
    else if (sg_pendingFile) {
        CGFloat ratio;
        if (keyFor(sg_poster ? sg_poster.size : CGSizeZero, &ratio)) offerVideo();
    }
}

@interface SGLockMotionPresentation : NSObject <SGPlayerStateObserver>
@end
@implementation SGLockMotionPresentation
- (void)playerStateDidChange:(SPTPlayerState *)state {
    [self playerStateDidReport:state];
}
- (void)playerStateDidReport:(SPTPlayerState *)state {
    if (@available(iOS 26.0, *)) {
        BOOL titleChanged = NO;
        NSString *uri = SGURIString(state.track.URI);
        if (sg_trackURI.length && [uri isEqualToString:sg_trackURI]) {
            if (motionOn(sg_choice) && [sg_picture isEqualToString:sg_trackURI]) {
                NSString *freshPicture = pictureOf(state.track);
                if (![freshPicture isEqualToString:sg_trackURI]) sg_picture = freshPicture;
            }
            NSString *title = state.track.trackTitle;
            if (title.length && ![title isEqualToString:sg_title]) {
                sg_title = title;
                titleChanged = YES;
                if (sg_publishedExtras.count && !sg_settingsPending && SGLockScreenArtwork() == sg_choice && motionOn(sg_choice)) {
                    SGNowPlayingSetExtras(@"motion", sg_publishedExtras, sg_title);
                }
            }
        }
        // Cover metadata or a late title can arrive on a paused report without a now-playing setter.
        resolveMissingStill();
        if (sg_fallbackPicture || titleChanged) retryPresentation();
    }
}
@end

static void startLockMotion(void) {
    if (@available(iOS 26.0, *)) {
        sg_choice = SGLockScreenArtwork();
        if (sg_choice != SGLockArtworkOff) sg_background = SGLyricsBackgroundRead(@"spotifyglass.lockscreen.background");
        sg_queue = dispatch_queue_create("spotifyglass.lockscreen.motion", DISPATCH_QUEUE_SERIAL);
        static SGLockMotionPresentation *presentationObserver;
        presentationObserver = [SGLockMotionPresentation new];
        SGAddPlayerStateObserver(presentationObserver);
        // Turning motion off or switching modes on the same track clears in place; track changes defer
        // stripping until Spotify publishes the next track; same-track unchanged-mode re-walks keep live
        // artwork attached until the replacement publishes or clears.
        sg_follower = [[SGMotionFollower alloc] initWithBegin:^BOOL(NSString *uri, SPTPlayerState *state) {
            SGLockArtwork nextChoice = SGLockScreenArtwork();
            BOOL sameTrack = [uri isEqualToString:sg_trackURI];
            BOOL changedChoice = nextChoice != sg_choice;
            if (!sameTrack) sg_changedAt = CFAbsoluteTimeGetCurrent();
            sg_earlyFile = nil;
            if (!sameTrack && ![uri isEqual:sg_nextVideo.uri]) dropNextVideo();
            applyChoice(nextChoice);
            if (!motionOn(nextChoice)) {
                cancelPresentation(NO);
                SGNowPlayingSetExtras(@"motion", nil, nil);
            } else if (sameTrack && changedChoice) {
                cancelPresentation(NO);
                SGNowPlayingSetExtras(@"motion", nil, state.track.trackTitle.length ? state.track.trackTitle : sg_title);
            } else if (!sameTrack) {
                cancelPresentation(YES);
                retireLivePresentationForTrack(state.track.trackTitle);
            } else {
                cancelPresentation(YES);
            }
            sg_lyricsFile = nil;
            sg_plainShown = NO;
            NSString *picture = motionOn(nextChoice) ? pictureOf(state.track) : nil;
            if (sg_coverFile && [picture isEqual:sg_fallbackPicture]) {
                NSString *source = stillSource(SGShownTrackNow()).absoluteString ?: @"";
                if (![source isEqual:sg_coverSource.lastObject]) sg_coverFile = nil;
            } else sg_coverFile = nil;
            sg_fallbackPicture = nil;
            if (!sg_coverFile) sg_fallbackCover = nil;
            sg_coverSource = nil;
            sg_coverLoading = NO;
            sg_coverRequest++;
            sg_nativeArtwork = nil;
            sg_authoritativeCover = NO;
            sg_settingsPending = NO;
            NSString *title = state.track.trackTitle;
            sg_title = (sameTrack && !title.length) ? sg_title : title;
            sg_trackURI = uri;
            if (nextChoice == SGLockArtworkMotion && !sameTrack) {
                @synchronized (SGLockCoverOffer.class) {
                    sg_currentCover = [sg_nextCover.uri isEqual:uri] ? sg_nextCover : nil;
                    sg_nextCover = nil;
                }
            }
            sg_picture = picture;
            resolveMissingStill();
            if (!motionOn(sg_choice)) atomic_store(&sg_demandAt, 0);
            return motionOn(sg_choice);
        } found:^(NSString *uri, NSURL *file) {
            // Under the lyrics instead, and never as this file's extra too: both would fill the same 3:4 key.
            if (sg_choice == SGLockArtworkMotionLyrics) {
                if (file || sg_follower.foundChosenCover) SGLyricsArtworkSetMotion(uri, file);
                // A track with no synced lines shows it plain, as Moving artwork would; LyricsArtwork.x says which.
                sg_lyricsFile = file;
                SGLockMotionShowPlain(sg_plain);
                if (!sg_plainShown) {
                    clearLivePresentation();
                    if (sg_title.length) SGNowPlayingSetExtras(@"motion", nil, sg_title);
                }
                SGLog(@"lock motion: %@ for the lyrics of %@", file ? file.lastPathComponent : @"no clip", uri);
            } else if (file) {
                if (![sg_earlyFile isEqual:file] && !showReadyVideo(uri, file)) show(file, nil);
            } else if (sg_choice == SGLockArtworkEverySong) {
                if (!sg_fallbackPicture) showCover(sg_picture);
            } else {
                if (sg_earlyFile) cancelPresentation(YES);
                clearLivePresentation();
                if (sg_title.length) SGNowPlayingSetExtras(@"motion", nil, sg_title);
            }
            sg_earlyFile = nil;
        }];
        sg_follower.waiting = ^(NSString *uri) {
            if (sg_choice == SGLockArtworkMotionLyrics) return;
            if (!showReadyVideo(uri, nil) && sg_choice == SGLockArtworkEverySong && sg_coverFile) showCover(sg_picture);
        };
        sg_follower.fetchedAhead = ^(NSString *uri, NSURL *file) { prepareNextVideo(uri, file); };
        sg_follower.allowFetchAhead = ^BOOL { return recentDemand(); };
        sg_follower.prepareAhead = ^(SPTPlayerTrack *next) {
            dropNextVideo();
            if (sg_choice != SGLockArtworkMotion) return;
            SGShownTrack *track = next ? SGShownTrackUpcoming(next) : nil;
            if (!track.title.length || ![track.uri hasPrefix:@"spotify:track:"] || !stillSource(track)) track = nil;
            @synchronized (SGLockCoverOffer.class) { sg_nextCover = track; }
            if (track) loadStill(track);
        };
        [NSNotificationCenter.defaultCenter addObserverForName:SGOptimizedModeDidChange object:nil queue:nil usingBlock:^(NSNotification *note) {
            if (!motionConfigured(sg_choice) && !motionConfigured(SGLockScreenArtwork())) return;
            if (SGOptimizedModeActive()) {
                sg_lyricsFile = nil;
                sg_plainShown = NO;
                if (sg_choice == SGLockArtworkMotionLyrics) SGLyricsArtworkSetMotion(nil, nil);
                atomic_store(&sg_demandAt, 0);
                cancelPresentation(NO);
                SGNowPlayingSetExtras(@"motion", nil, nil);
            }
            [sg_follower restart];
        }];
        // Observer registration does not replay a track that was already playing.
        [sg_follower restart];
        [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidReceiveMemoryWarningNotification object:nil queue:nil
                                                    usingBlock:^(NSNotification *note) {
            atomic_store(&sg_demandAt, 0);
            dispatch_async(dispatch_get_main_queue(), ^{ [sg_follower refreshAhead]; });
        }];
        [NSNotificationCenter.defaultCenter addObserverForName:SGAlbumCoverChanged object:nil queue:nil usingBlock:^(NSNotification *note) {
            if ([note.userInfo[SGAlbumCoverChangeKindKey] isEqual:SGAlbumCoverChangeKeys]) return;
            dispatch_async(dispatch_get_main_queue(), ^{
                if (sg_fallbackPicture && (!note.object || [note.object isEqual:SGShownTrackNow().albumURI])) retryPresentation();
            });
        }];
        [NSNotificationCenter.defaultCenter addObserverForName:SGNowPlayingInfoDidChangeNotification object:nil queue:nil
                                                    usingBlock:^(NSNotification *note) {
            resolveMissingStill();
            retryPresentation();
        }];
        __block BOOL keepWidgetCover = SGFlag(SGKeyLockScreenKeepWidgetCover, NO);
        // Heard on the writing thread and handed to main without waiting: a main-queue observer makes every
        // background defaults write wait for main, which deadlocks launch while main waits on Spotify's CoreThread.
        SGLockArtworkObserve(^(NSNotification *note) {
            SGPrefsChanged();
            if (SGLockScreenArtwork() == SGLockArtworkOff && atomic_load(&sg_choice) == SGLockArtworkOff) return;
            dispatch_block_t reconcile = ^{
                SGLockArtwork choice = SGLockScreenArtwork();
                if (choice == SGLockArtworkOff && sg_choice == SGLockArtworkOff) return;
                SGLyricsBackgroundStyle background = SGLyricsBackgroundRead(@"spotifyglass.lockscreen.background");
                BOOL changed = ![SGLyricsBackgroundIdentity(background) isEqual:SGLyricsBackgroundIdentity(sg_background)];
                sg_background = background;
                BOOL nowKeep = SGFlag(SGKeyLockScreenKeepWidgetCover, NO);
                BOOL widgetChanged = nowKeep != keepWidgetCover;
                keepWidgetCover = nowKeep;
                if (choice == sg_choice) {
                    if (widgetChanged && !SGLockArtworkShowsLyrics(choice)) SGNowPlayingResend(nil, nil);
                    if (!changed || !sg_fallbackPicture) return;
                    sg_coverFile = nil;
                    cancelPresentation(NO);
                    if (sg_title.length) SGNowPlayingSetExtras(@"motion", nil, sg_title);
                    sg_pendingPicture = sg_fallbackPicture;
                    sg_settingsPending = YES;
                    NSUInteger walk = sg_walk;
                    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 120 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
                        if (walk != sg_walk) return;
                        sg_settingsPending = NO;
                        retryPresentation();
                    });
                    return;
                }
                SGLog(@"lock motion: the choice changed to %ld, the playing track looked up again", (long)choice);
                [sg_follower restart];
                if (sg_choice != choice) {
                    applyChoice(choice);
                    if (!motionOn(choice)) {
                        cancelPresentation(NO);
                        atomic_store(&sg_demandAt, 0);
                        SGNowPlayingSetExtras(@"motion", nil, nil);
                    }
                }
            };
#if SG_CLOVER
            // Revoke tickets and outstanding video handlers before the shader publishes its own offer.
            if ([note.name isEqual:SGLockArtworkOverrideChanged] && NSThread.isMainThread) { reconcile(); return; }
#endif
            dispatch_async(dispatch_get_main_queue(), reconcile);
        });
    }
}

%ctor {
    if (@available(iOS 26.0, *)) {
        SGLockArtworkStartWhen(^BOOL { return motionConfigured(SGLockScreenArtwork()); }, ^(BOOL replay) { startLockMotion(); });
    }
}
