// Portions adapted from SpyGdev/Clover, commit 3c1fc529d5a4b653ba562360229e7c3407057da1 (GPL-3.0).
#import "SGRShaderPlayer.h"
#import "SGRShaderElements.h"
#import "Redesigned/Player/PlayerCoverCD.h"
#import "Shared/ShaderPort/SGPortHost.h"
#import "Shared/ShaderPort/SGPortBarPalette.h"
#import "Shared/Player/PlayerState.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Redesigned/Player/Player.h"
#import "Redesigned/Theme/PlayerSkin.h"
#import "Core/SGCore.h"

static NSMapTable<UIView *, UIView *> *landscapeCovers;
static __weak UICollectionView *maskedList;
static CALayer *listMask;
static NSHashTable<UIView *> *disabledCells;
static NSHashTable<UITapGestureRecognizer *> *disabledTaps;
static BOOL restoreSelection;
static NSMapTable<UIView *, CALayer *> *coverMasks;
static NSMapTable<UIView *, UIView *> *fieldOwners;
static char fieldMasksKey;
static NSHashTable<UIView *> *bareFields;

// Only the artwork plane belongs to us. Keep the host's motion and spectrum
// sources available to shaders, without drawing their original effects too.
static void reconcileField(UIView *field) {
    NSMapTable<CALayer *, CALayer *> *masks = objc_getAssociatedObject(field, &fieldMasksKey);
    BOOL active = NO;
    for (UIView *owner in fieldOwners) {
        if ([fieldOwners objectForKey:owner] == field) { active = YES; break; }
    }
    for (CALayer *layer in masks.keyEnumerator.allObjects) {
        CALayer *mask = [masks objectForKey:layer];
        if (active && layer.superlayer == field.layer && layer.mask == mask) continue;
        if (layer.mask == mask) layer.mask = nil;
        [masks removeObjectForKey:layer];
    }
    if (!active) return;
    if (!masks) {
        masks = [NSMapTable weakToStrongObjectsMapTable];
        objc_setAssociatedObject(field, &fieldMasksKey, masks, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    // The player and lyric backdrop use z=1 and z=2 respectively.
    for (CALayer *layer in field.layer.sublayers) {
        if (layer.zPosition > 0 || layer.mask) continue;
        CALayer *mask = [CALayer layer];
        [masks setObject:mask forKey:layer];
        layer.mask = mask;
    }
}

void SGPortOwnField(UIView *shader, UIView *field) {
    UIView *old = [fieldOwners objectForKey:shader];
    if (field && ![field isKindOfClass:SGRArtworkField.class]) field = nil;
    if (old == field) return;
    [fieldOwners removeObjectForKey:shader];
    if (old) {
        reconcileField(old);
#if SG_DRIVER
        NSMapTable *masks = objc_getAssociatedObject(old, &fieldMasksKey);
        SGLog(@"shader port: field released, %lu masks remaining", (unsigned long)masks.count);
#endif
    }
    if (field) {
        [fieldOwners setObject:field forKey:shader];
        reconcileField(field);
    }
}

static char layoutKey;

static SGRShaderLayout *playerLayout(UIView *field) {
    SGRShaderLayout *layout = [SGRShaderLayout new];
    UIView *player = field;
    while (player && !SGClassNamed(player.class, @"SPTNowPlayingView")) player = player.superview;
    if (player) [layout collect:player];
    objc_setAssociatedObject(field, &layoutKey, layout, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return layout;
}

void SGRShaderElements(UIView *view, SGPortFrame *frame, SGPortRenderer *renderer) {
    UIView *field = view.superview;
    SGRShaderLayout *layout = objc_getAssociatedObject(field, &layoutKey) ?: playerLayout(field);
    if (field == SGRPlayerField()) [layout bind:SGRPlayerShowingCover() slot:0];
    [layout sample:view frame:frame];
    SPTPlayerOptions *options = SGPlayerState().options;
    if (options && frame->states[13].x) frame->states[13].z = options.shufflingContext;
    if (options && frame->states[14].x) frame->states[14].z = options.repeatingContext || options.repeatingTrack;
    SGRPlayerCoverCDView *disc = field == SGRPlayerField() ? SGRPlayerShowingDisc() : (id)layout.disc;
    [renderer takeDisc:!frame->states[0].x || CGRectIsNull(SGRShaderVisibleRect(disc,view)) ? nil : disc.artwork
                  logo:CGRectIsNull(SGRShaderVisibleRect(layout.logo,view)) ? nil : layout.logo.image];
}

BOOL SGRShaderHostVisible(UIView *host, SGShaderPortSpot spot) {
    if (spot == SGShaderPortSpotTabBar && SGRPlayerIsVisible()) return NO;
    return !SGRPlayerLandscapeCovers(host.window) && (host != SGRPlayerField() || (SGRPlayerIsVisible() && !SGRPlayerSkinShowing()));
}

static UIImage *artwork(NSString *track, NSString **identity) {
    NSString *owner = nil;
    UIImage *image = SGRNowPlayingArtwork(&owner, identity);
    return track && [track isEqualToString:owner] ? image : nil;
}


static void maskCover(UIView *view, BOOL hide) {
    CALayer *mask = [coverMasks objectForKey:view];
    if (!hide) {
        if (mask && view.layer.mask == mask) view.layer.mask = nil;
        [coverMasks removeObjectForKey:view];
    } else if (!view.layer.mask) {
        mask = [SGRShaderCoverMask layer];
        [coverMasks setObject:mask forKey:view];
        view.layer.mask = mask;
    }
}

static void restoreCarousel(void) {
    UICollectionView *list = maskedList;
    maskedList = nil;
    if (listMask && list.layer.mask == listMask) list.layer.mask = nil;
    listMask = nil;
    if (restoreSelection) list.allowsSelection = YES;
    restoreSelection = NO;
    for (UIView *cell in disabledCells) cell.userInteractionEnabled = YES;
    for (UITapGestureRecognizer *tap in disabledTaps) tap.enabled = YES;
    [disabledCells removeAllObjects];
    [disabledTaps removeAllObjects];
    for (UIView *view in coverMasks.keyEnumerator.allObjects)
        if ([view isKindOfClass:UICollectionViewCell.class]) maskCover(view, NO);
}

// Keep the scroll view's pan recognizer and Clover's window taps alive. An
// empty layer mask alone does not remove Spotify's artwork from hit testing.
static void suppressCell(UICollectionView *list, UIView *cell) {
    if (!list.layer.mask) {
        listMask = [SGRShaderCoverMask layer];
        list.layer.mask = listMask;
    }
    // The host may already own the list mask during a motion transition.
    maskCover(cell, YES);
    if (cell.userInteractionEnabled) {
        [disabledCells addObject:cell];
        cell.userInteractionEnabled = NO;
    }
    if (list.allowsSelection) {
        restoreSelection = YES;
        list.allowsSelection = NO;
    }
    for (UIGestureRecognizer *gesture in list.gestureRecognizers) {
        if (gesture.enabled && [gesture isKindOfClass:UITapGestureRecognizer.class]) {
            [disabledTaps addObject:(UITapGestureRecognizer *)gesture];
            gesture.enabled = NO;
        }
    }
}

void SGPortCoverChanged(UIView *field) {
    BOOL hide = SGShaderPortReplacesCover(field);
    UIView *landscapeCover = [landscapeCovers objectForKey:field];
    if (landscapeCover) {
        maskCover(landscapeCover, hide);
        return;
    }
    if (field != SGRPlayerField() && hide) return;
    if (!hide) { restoreCarousel(); return; }
    UICollectionView *list = (id)SGRPlayerCoverList();
    // The host can't find the centered tilt view midway through paging.
    if (![list isKindOfClass:UICollectionView.class]) return;
    if (list != maskedList) {
        restoreCarousel();
        maskedList = list;
    }
    Class cellClass = NSClassFromString(@"_TtC28NowPlaying_ContentLayersImpl16CoverArtCellImpl");
    for (UIView *cell in list.visibleCells)
        if ([cell isKindOfClass:cellClass]) suppressCell(list, cell);
}


void SGRShaderCoverLaidOut(UIView *cell) {
    UIView *field = SGRPlayerField();
    if (!field || !SGShaderPortReplacesCover(field)) return;
    if (maskedList && [cell isDescendantOfView:maskedList]) suppressCell(maskedList, cell);
    else SGPortCoverChanged(field);
}

void SGRShaderFieldLayout(UIView *field) {
    if (fieldOwners.count || objc_getAssociatedObject(field, &fieldMasksKey)) reconcileField(field);
    if (field != SGRPlayerField() && ![landscapeCovers objectForKey:field]) return;
    BOOL lyrics = field == SGRPlayerField() ? SGRPlayerLyricsOpen() : ![bareFields containsObject:field];
    SGPortShader *pick = SGShaderPortOn() && lyrics ? SGShaderPortPick(SGShaderPortSpotLyrics) : nil;
    if (field == SGRPlayerField() && SGShaderPortOn() && SGShaderPortPick(SGShaderPortSpotPlayer))
        playerLayout(field);
    SGShaderPortAttach(field, pick && !pick.linePass ? SGShaderPortSpotLyrics : SGShaderPortSpotPlayer, YES);
    if (SGShaderPortReplacesCover(field)) SGPortCoverChanged(field);
}

void SGRShaderLandscape(UIView *field, NSDictionary<NSNumber *, UIView *> *views, BOOL bare) {
    [landscapeCovers setObject:views[@0] forKey:field];
    SGRShaderLayout *layout = [SGRShaderLayout new];
    for (NSNumber *slot in views) [layout bind:views[slot] slot:slot.unsignedIntegerValue];
    for (UIView *view in field.superview.subviews)
        if ([view isKindOfClass:SGRPlayerCoverCDView.class]) layout.disc = view;
    objc_setAssociatedObject(field, &layoutKey, layout, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (bare) [bareFields addObject:field];
    else [bareFields removeObject:field];
    SGRShaderFieldLayout(field);
}

static void updatePalette(SGShaderPortFeed *feed, UIImage *image) {
    feed.color0 = feed.color1 = feed.color2 = nil;
    feed.barPrimary = feed.barSecondary = nil;
    if (!image.CGImage) return;
    uint8_t pixels[16] = {0};
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(pixels, 2, 2, 8, 8, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if (!ctx) return;
    CGContextSetInterpolationQuality(ctx, kCGInterpolationHigh);
    CGContextDrawImage(ctx, CGRectMake(0, 0, 2, 2), image.CGImage);
    CGContextRelease(ctx);
    feed.color0 = [UIColor colorWithRed:pixels[0] / 255.0 green:pixels[1] / 255.0 blue:pixels[2] / 255.0 alpha:1];
    feed.color1 = [UIColor colorWithRed:pixels[4] / 255.0 green:pixels[5] / 255.0 blue:pixels[6] / 255.0 alpha:1];
    feed.color2 = [UIColor colorWithRed:pixels[8] / 255.0 green:pixels[9] / 255.0 blue:pixels[10] / 255.0 alpha:1];
    enum { side = 24 };
    uint8_t thumbnail[side*side*4];
    space = CGColorSpaceCreateDeviceRGB();
    ctx = CGBitmapContextCreate(thumbnail,side,side,8,4*side,space,kCGImageAlphaPremultipliedLast | (CGBitmapInfo)kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(space);
    if (!ctx) return;
    CGContextSetBlendMode(ctx,kCGBlendModeCopy);
    CGContextDrawImage(ctx,CGRectMake(0,0,side,side),image.CGImage);
    CGContextRelease(ctx);
    SGBarPalette bar = SGBarCoverPalette(thumbnail,side*side);
    feed.barPrimary = [UIColor colorWithRed:bar.primary.r green:bar.primary.g blue:bar.primary.b alpha:1];
    feed.barSecondary = [UIColor colorWithRed:bar.secondary.r green:bar.secondary.g blue:bar.secondary.b alpha:1];
}

static void refreshFeed(void) {
    SGShaderPortFeed *feed = SGShaderPortCurrentFeed();
    if (!SGShaderPortOn() && !(SGRedesignedUI() && SGShaderPortPick(SGShaderPortSpotTabBar).bundledTabEffect)) {
        feed.artwork = nil;
        feed.artworkID = nil;
        feed.color0 = feed.color1 = feed.color2 = nil;
        feed.barPrimary = feed.barSecondary = nil;
        feed.trackURI = nil;
        feed.labels = nil;
        return;
    }
    SPTPlayerTrack *song = SGPlayerState().track;
    feed.labels = [SGShaderPortFeed labelsForTrack:song];
    NSInteger rgb = SGRAccentRGB();
    feed.accent = [UIColor colorWithRed:((rgb >> 16) & 255) / 255.0 green:((rgb >> 8) & 255) / 255.0
                                 blue:(rgb & 255) / 255.0 alpha:1];
    NSString *track = SGURIString(song.URI), *identity = nil;
    UIImage *image = artwork(track, &identity);
    BOOL sameTrack = [feed.trackURI isEqual:track];
    BOOL sameCover = feed.artworkID == identity || [feed.artworkID isEqual:identity];
    feed.trackURI = track;
    feed.artworkID = image ? identity : nil;
    if (sameTrack && sameCover && feed.artwork == image) return;
    feed.artwork = image;
    updatePalette(feed, image);
    [NSNotificationCenter.defaultCenter postNotificationName:SGShaderPortPaletteReadyNotification object:track];
}


@interface SGRShaderFeedObserver : NSObject <SGPlayerStateObserver>
@end
@implementation SGRShaderFeedObserver
- (void)playerStateDidChange:(SPTPlayerState *)state {
    if (SGShaderPortOn() || [NSUserDefaults.standardUserDefaults boolForKey:SGKeyShaderPortAmbience]) refreshFeed();
}
@end

__attribute__((constructor)) static void installShaderFeed(void) {
    static SGRShaderFeedObserver *observer;
    observer = [SGRShaderFeedObserver new];
    SGAddPlayerStateObserver(observer);
    for (NSString *name in @[SGRNowPlayingArtworkDidChangeNotification, SGShaderPortDidChangeNotification,
                             UIApplicationDidBecomeActiveNotification]) {
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            if (NSThread.isMainThread) refreshFeed();
            else dispatch_async(dispatch_get_main_queue(), ^{ refreshFeed(); });
        }];
    }
    if (!SGRedesignedUI()) return;
    bareFields = [NSHashTable weakObjectsHashTable];
    coverMasks = [NSMapTable weakToStrongObjectsMapTable];
    disabledCells = [NSHashTable weakObjectsHashTable];
    disabledTaps = [NSHashTable weakObjectsHashTable];
    fieldOwners = [NSMapTable weakToWeakObjectsMapTable];
    landscapeCovers = [NSMapTable weakToWeakObjectsMapTable];
}
