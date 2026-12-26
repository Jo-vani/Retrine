// Player redesign: the cover sits on the field with continuous corners and a soft shadow, and shrinks
// back while playback is paused, the way the Music app's does. Where Spotify's lyric preview under it is hidden
// (PlayerLyricLine.x, SGRPlayerHidesPreview), the cover keeps its whole square over the preview's room
// (SGRPlayerReserveCover); where it shows, the cover's size beside it is Spotify's.
//
// Tree (trees/clean/player/01.txt:36-43): CoverArtCellImpl > ... > CoverArtTiltView 354x354 > an
// ElementView the same size > ImageViewProxy > Encore.ImageView (clips) > UIImageView, with
// Lyrics_NPVContainerKit.LyricsContainerView under the tilt view. The ElementView is what gets the
// corners and the scale: the tilt view's own transform is left to the tilt Spotify gives it when the
// cover is inspected. The image clips, so the shadow is a plate of the Kit's behind it.
//
// A paused cover keeps its shrink while the player opens and closes: the morph flies the bar's cover to
// the frame the cover is drawn at, transform included (SGRPlayerCoverFrameIn), so it lands at the size it
// stays at. Holding it at full size through the transition made it land large and spring down after, or
// grow before a close.
//
// The cover has two holders besides Spotify: the morph hides it for the cover it flies (SGRPlayerSetCoverHidden), and
// AutoMix leases the cover slot above the pager during a mix. Native art shows once neither owner hides it.
#import "Core/SGCore.h"
#import "Core/SGPowerMode.h"
#import "Redesigned/Kit/SGRModeFinish.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Shared/Gestures/GestureHold.h"
#import "Shared/Haptics/Haptics.h"
#import "Shared/SGMediaClock.h"
#import "Shared/Player/SpeedPitch.h"
#import "Shared/AnimatedArtwork/SGAlbumCovers.h"
#import "Player.h"
#import "PlayerCoverCD.h"
#import "PlayerCoverSlot.h"
#import "PlayerMix.h"
#import "PlayerTrackMotion.h"
#import "Redesigned/Theme/PlayerSkin.h"
#if SG_CLOVER
#import "Redesigned/ShaderPort/SGRShaderPlayer.h"
#import "Shared/ShaderPort/SGShaderPort.h"
#endif
#import "PlayerLyricLine.h"

NSString *const SGRKeyPlayerShrinkOnPause = @"spotifyglass.redesign.player.shrinkOnPause";
extern BOOL SGRPlayerTransportPaused(void);

static const CGFloat kPausedScale = 0.73;
typedef struct { CGFloat mass, stiffness, damping; } SGRCoverSpring;
static const SGRCoverSpring kShrink = {1, 132, 23}, kGrow = {2, 300, 28};
// The bar's 40pt cover lives in a tilt view of its own; the player's is 354.
static const CGFloat kCoverMinWidth = 200;
// The Music app's cover top under the window's safe area (its player, iOS 26 at 3x: 95 pt under a 62 pt inset, 22 pt
// under the grabber). Its cover is as wide as Spotify's tilt view, 24 pt in from the sides.
static const CGFloat kCoverTopUnderSafeArea = 33;

static char kPlateKey;
static __weak UIView *sg_reservedTilt;
static CGFloat sg_reservedSide;
static BOOL sg_reservingCover;
static __weak UIView *sg_emptyStripHost;
static char kStripFillKey;
static NSHashTable<UIView *> *sg_tilts;
static BOOL sg_artworkInactive, sg_artworkForegrounding, sg_styleDeferred;
static BOOL coverActive(void) {
    return SGRArtworkAppCanPrepare(sg_artworkInactive, sg_artworkForegrounding) &&
        SGRArtworkSceneCanPrepare(SGRPlayerField().window);
}
// The cover of each tilt view once found. A frame Spotify sets on a scaled view becomes its scaled
// size, leaving bounds that no longer match the tilt view's, so the cover is not looked for by size again.
static NSMapTable<UIView *, UIView *> *sg_covers;
static _Atomic(BOOL) sg_cdEnabled;
static BOOL sg_coverKeptHidden;
static char kCDKey;
static NSMapTable<UIImageView *, SGRPlayerCoverCDView *> *sg_prints;

static SGRPlayerCoverCDView *cdIn(UIView *tilt) {
    return objc_getAssociatedObject(tilt, &kCDKey);
}
@interface SGStoredField : NSObject
+ (NSURL *)contentURLOn:(id)holder;
+ (id)field:(NSString *)name on:(id)object ofClass:(Class)expected;
@end

@interface SGRCoverConfiguration : NSObject
@property(nonatomic, copy) NSString *uri, *uid;
@property(nonatomic, copy) NSArray<NSURL *> *coverURLs;
@end
@implementation SGRCoverConfiguration
@end

static char kPageGeometry, kConfiguration, kReceipt;
@interface SGRMixPage ()
@property(nonatomic, weak, readwrite) UICollectionView *pager;
@property(nonatomic, weak, readwrite) UIView *cover;
@property(nonatomic, weak) UICollectionViewCell *cell;
@property(nonatomic, strong) SGRCoverConfiguration *configuration;
@property(nonatomic, weak) UIImageView *bitmap;
@property(nonatomic, weak) UIView *provider;
@property(nonatomic, weak) UIImage *image;
@property(nonatomic, copy) NSURL *writtenURL;
@end
@implementation SGRMixPage
- (NSIndexPath *)item { return [self.pager indexPathForCell:self.cell]; }
@end

@interface SGRPageGeometry : NSObject
@property(nonatomic, weak) UIView *cover;
@property(nonatomic) CGRect localRect;
@end
@implementation SGRPageGeometry
@end

@interface SGRArtworkLease : NSObject
@property(nonatomic, weak) UIView *originalCover;
@property(nonatomic, weak) UICollectionView *pager;
@property(nonatomic, strong) SGRShadowPlate *plate;
@property(nonatomic, strong) SGRPlayerCoverCDView *disc;
@property(nonatomic, copy) NSString *uri, *uid;
@property(nonatomic, strong) NSHashTable<UIView *> *concealed;
@property(nonatomic) NSUInteger mutationGeneration;
@property(nonatomic) BOOL releasing;
@end
@implementation SGRArtworkLease
@end
static SGRArtworkLease *sg_lease;

// A reused sleeve can still have its previous size on the first layout.
static Class imageProxyClass;
static UIView *coverIn(UIView *tilt) {
    UIView *cover = [sg_covers objectForKey:tilt];
    if (cover.superview == tilt) return cover;
    for (UIView *sub in tilt.subviews) {
        if (![sub isKindOfClass:SGRShadowPlate.class] && sub != cdIn(tilt) && CGSizeEqualToSize(sub.bounds.size, tilt.bounds.size)) {
            [sg_covers setObject:sub forKey:tilt];
            return sub;
        }
    }
    if (!imageProxyClass || !SGClassNamed(tilt.class, @"CoverArtTiltView")) return nil;
    for (UIView *sub in tilt.subviews) {
        for (UIView *child in sub.subviews) {
            if (![child isKindOfClass:imageProxyClass]) continue;
            [sg_covers setObject:sub forKey:tilt];
            return sub;
        }
    }
    return nil;
}

static UIView *coverCellOf(UIView *tilt) {
    static Class cell;
    if (!cell) cell = NSClassFromString(@"_TtC28NowPlaying_ContentLayersImpl16CoverArtCellImpl");
    for (UIView *v = tilt.superview; v; v = v.superview) {
        if ([v isKindOfClass:cell]) return v;
    }
    return nil;
}

static UIView *placeholderCoverCellOf(UIView *tilt) {
    static Class placeholder;
    if (!placeholder) placeholder = NSClassFromString(@"_TtC28NowPlaying_ContentLayersImpl39VideoFirstPlaceholderCellImplementation");
    if (!placeholder) return nil;
    for (UIView *v = tilt.superview; v; v = v.superview) {
        Class cls = object_getClass(v);
        if (SGClassNamed(cls, @"HorizontalVideoCellImpl") || SGClassNamed(cls, @"VerticalVideoCellImplementation")) return nil;
        if ([v isKindOfClass:placeholder]) return v;
    }
    return nil;
}

static BOOL placeholderLayoutEligible(UIView *placeholder) {
    if (!placeholder || !placeholder.window || SGRPlayerTwoColumns()) return NO;
    return placeholder.traitCollection.userInterfaceIdiom == UIUserInterfaceIdiomPhone
        && placeholder.bounds.size.height > placeholder.bounds.size.width;
}

static UIView *eligiblePlaceholderOf(UIView *tilt) {
    UIView *placeholder = placeholderCoverCellOf(tilt);
    return placeholderLayoutEligible(placeholder) ? placeholder : nil;
}

static UIView *audioCoverCellOf(UIView *tilt) {
    return coverCellOf(tilt) ?: eligiblePlaceholderOf(tilt);
}

// The header rows taking touches in a player (SGRPlayerCoverUnderRow): one showing where it plays from, Spotify's live
// arrow, the AI DJ's buttons.
static NSHashTable<UIView *> *sg_liveRows;
// Each live row's SGRCoverRowFollower, in the player the row was laid out in.
static char kFollowerKey;
// The players whose bottom stack the footer's rhythm holds without the volume row's room (SGRPlayerStackWithoutVolume).
static NSHashTable<UIView *> *sg_stacksWithoutVolume;
static NSHashTable<UIView *> *sg_placeholderTilts;

static NSArray<UIView *> *playerTilts(void) {
    return [sg_tilts.allObjects arrayByAddingObjectsFromArray:sg_placeholderTilts.allObjects];
}

CGFloat SGRPlayerLiveRowBottomIn(UIView *view) {
    CGFloat bottom = -CGFLOAT_MAX;
    for (UIView *row in sg_liveRows) {
        UIView *player = ((UIView *)objc_getAssociatedObject(row, &kFollowerKey)).superview;
        if (player && [view isDescendantOfView:player] && [row isDescendantOfView:player]) {
            bottom = MAX(bottom, CGRectGetMaxY([view convertRect:row.bounds fromView:row]));
        }
    }
    return bottom;
}

static CGFloat fullCoverSide(UIView *host) {
    return host.bounds.size.width - 6 * SGRGrid;
}

static CGFloat coverTop(UIView *view, BOOL preview) {
    CGFloat top = MAX(view.window.safeAreaInsets.top + kCoverTopUnderSafeArea, SGRPlayerLiveRowBottomIn(view));
    if (!preview) for (UIView *player in sg_stacksWithoutVolume) {
        if ([view isDescendantOfView:player]) return top + SGRPlayerVolumeToRow / 2;
    }
    return top;
}

CGFloat SGRPlayerPlayingSlotY(UIView *player) {
    return coverTop(player, NO) + fullCoverSide(player) / 2;
}

void SGRPlayerStackWithoutVolume(UIView *player, BOOL without) {
    if (!sg_stacksWithoutVolume) sg_stacksWithoutVolume = [NSHashTable weakObjectsHashTable];
    if (!player || [sg_stacksWithoutVolume containsObject:player] == without) return;
    if (without) [sg_stacksWithoutVolume addObject:player];
    else [sg_stacksWithoutVolume removeObject:player];
    for (UIView *tilt in playerTilts()) {
        if ([tilt isDescendantOfView:player]) [tilt setNeedsLayout];
    }
}

// How far up from the top of its tilt view the cover is drawn, so its top stands kCoverTopUnderSafeArea under the
// window's safe area as the Music app's does, where Spotify's tilt view stands lower (118 pt on a 402x874 iPhone, the
// Music app's 95), but never above the bottom of a live header row in the cover's own player where the row is now
// (followed as Spotify moves it, SGRCoverRowFollower), which it would draw over and take touches from; a row moved out
// of that player limits it no more. With the volume row off, the rhythm stands the title row SGRPlayerVolumeToRow lower
// (PlayerFooter.x) and the cover takes half of that room, so it opens as much over the cover as under it; not over
// Spotify's lyric preview, which keeps the cover's place. The cell is the whole player, its top the player's, from
// which the grabber is placed the same way (PlayerHeader.x). Positions without transforms, so the lyrics' moves and
// Spotify's tilt leave it be. Only ever up, away from the title row, and only in a phone's portrait player: Spotify's
// landscape and iPad layouts are its own.
static CGFloat coverLift(UIView *tilt, UIView *cell) {
    UIWindow *window = cell.window;
    if (!window || cell.traitCollection.userInterfaceIdiom != UIUserInterfaceIdiomPhone || cell.bounds.size.width >= cell.bounds.size.height) return 0;
    CGFloat top = 0;
    for (UIView *view = tilt; view && view != cell; view = view.superview) {
        top += view.center.y - view.bounds.size.height / 2 - view.superview.bounds.origin.y;
    }
    BOOL preview = NO;
    SGRPlayerPreviewLayers(tilt.superview, &preview);
    return MAX(0, top - coverTop(cell, preview));
}

static void layOutCoversIn(UIWindow *window) {
    for (UIView *tilt in playerTilts()) {
        if (tilt.window == window) [tilt setNeedsLayout];
    }
}

CGRect SGRPlayerNormalCover(UIView *host, UIView *tilt, CGFloat maxSide) {
    UIView *cell = audioCoverCellOf(tilt);
    UIView *column = tilt.superview;
    CGFloat side = CGRectGetWidth(column.bounds);
    if (!cell || ![tilt isDescendantOfView:host] || tilt.bounds.size.width < kCoverMinWidth ||
        host.traitCollection.userInterfaceIdiom != UIUserInterfaceIdiomPhone ||
        fabs(tilt.bounds.size.width - tilt.bounds.size.height) > 1 ||
        fabs(side - maxSide) > 1 || tilt.bounds.size.width > side + 1 ||
        fabs(tilt.center.x - CGRectGetMidX(column.bounds)) > 1) return CGRectNull;
    CGFloat y = CGRectGetMinY(tilt.bounds) - coverLift(tilt, cell);
    CGPoint top = [host convertPoint:CGPointMake(CGRectGetMidX(tilt.bounds), y) fromView:tilt];
    return CGRectMake(top.x - side / 2, top.y, side, side);
}

void SGRPlayerEmptyStripIn(UIView *host) {
    UIView *prior = sg_emptyStripHost;
    if (prior == host) return;
    sg_emptyStripHost = host;
    for (UIView *tilt in playerTilts()) {
        if ((prior && [tilt isDescendantOfView:prior]) || (host && [tilt isDescendantOfView:host]))
            [tilt setNeedsLayout];
    }
}

BOOL SGRPlayerPagerMoving(UIScrollView *pager) {
    if (pager.dragging || pager.decelerating) return YES;
    if (@available(iOS 17.4, *)) return pager.scrollAnimating;
    CALayer *visible = pager.layer.presentationLayer;
    return visible && visible.bounds.origin.x != pager.bounds.origin.x;
}

BOOL SGRPlayerReservingCover(void) { return sg_reservingCover; }

void SGRPlayerReserveCover(UIView *tilt, CGFloat side) {
    static NSString *track;
    NSString *playing = SGKaraokePlayingTrack();
    BOOL sameTrack = track == playing || [track isEqualToString:playing];
    if (!sameTrack) track = playing.copy;
    if (tilt == sg_reservedTilt && side == sg_reservedSide) return;
    // A centre crossing the screen edge is not a handover while the pager
    // is moving. Freeze the reservation, not Spotify's scrolling or the clock.
    if (sameTrack) for (UIView *v = sg_reservedTilt ?: tilt; v; v = v.superview) {
        if (![v isKindOfClass:UICollectionView.class]) continue;
        UICollectionView *pager = (UICollectionView *)v;
        if (SGRPlayerPagerMoving(pager)) return;
        break;
    }
    UIView *prior = sg_reservedTilt;
    sg_reservedTilt = tilt;
    sg_reservedSide = side;
    BOOL wasReserving = sg_reservingCover;
    sg_reservingCover = YES;
    SGRAnimate(SGRMotionLayout, ^{
        if (prior != tilt) { [prior setNeedsLayout]; [prior layoutIfNeeded]; }
        [tilt setNeedsLayout]; [tilt layoutIfNeeded];
    }, nil);
    sg_reservingCover = wasReserving;
}

// A view in a live row's player, from the player's top to the row's bottom. Spotify 9.2.0 moves the row by its top
// constraint with no layout of the row (PlayerHeader.x); the engine resizes this with it, and its layout lays the covers
// in its window out again under the row's new place. First in the player, it is laid out before the covers in the same
// pass. Taking the row out of the player takes the tie with it (removeFromSuperview's contract); this then leaves.
@interface SGRCoverRowFollower : UIView
@property (nonatomic, strong) NSLayoutConstraint *tie;
@end

@implementation SGRCoverRowFollower
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    // The height it falls to once the tie is gone.
    NSLayoutConstraint *untied = [self.heightAnchor constraintEqualToConstant:0];
    untied.priority = UILayoutPriorityFittingSizeLevel;
    [NSLayoutConstraint activateConstraints:@[[self.widthAnchor constraintEqualToConstant:0], untied]];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    layOutCoversIn(self.window);
    if (self.tie.active) return;
    __weak SGRCoverRowFollower *weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!weakSelf.tie.active) [weakSelf removeFromSuperview];
    });
}
@end

// Moving a page's artwork band does not lay out a same-sized tilt. Observe
// the model geometry coverLift reads, not the pager, presentation animations
// or the tilt transform. The observation belongs to the reusable tilt.
@interface SGRCoverLiftWatch : NSObject
@property (nonatomic, weak) UIView *tilt;
@property (nonatomic, copy) NSArray<CALayer *> *layers;
- (BOOL)stripOnlyIn:(UIView *)column;
- (void)stop;
@end

@implementation SGRCoverLiftWatch {
    CALayer *_column;
    NSArray<CALayer *> *_previews;
}
static char kPreviewChange;
- (BOOL)stripOnlyIn:(UIView *)column {
    if (!_column && !column) return NO;
    if (_column != column.layer) {
        [_column removeObserver:self forKeyPath:@"sublayers" context:&kPreviewChange];
        _column = column.layer;
        [_column addObserver:self forKeyPath:@"sublayers" options:0 context:&kPreviewChange];
    }
    BOOL showing = NO;
    NSArray *layers = column ? SGRPlayerPreviewLayers(column, &showing) : nil;
    for (CALayer *layer in _previews) if (![layers containsObject:layer])
        for (NSString *key in @[@"bounds", @"hidden", @"opacity"]) [layer removeObserver:self forKeyPath:key context:&kPreviewChange];
    for (CALayer *layer in layers) if (![_previews containsObject:layer])
        for (NSString *key in @[@"bounds", @"hidden", @"opacity"]) [layer addObserver:self forKeyPath:key options:0 context:&kPreviewChange];
    _previews = layers;
    return column && !showing;
}
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context != &kPreviewChange) {
        NSValue *old = change[NSKeyValueChangeOldKey], *now = change[NSKeyValueChangeNewKey];
        BOOL moved = [path isEqualToString:@"position"] ? old.CGPointValue.y != now.CGPointValue.y :
            old.CGRectValue.origin.y != now.CGRectValue.origin.y || old.CGRectValue.size.height != now.CGRectValue.size.height;
        if (!moved) return;
    }
    if (NSThread.isMainThread) [self.tilt setNeedsLayout];
    else dispatch_async(dispatch_get_main_queue(), ^{ [self.tilt setNeedsLayout]; });
}
- (void)stop {
    self.tilt = nil;
    [self stripOnlyIn:nil];
    for (CALayer *layer in _layers) {
        [layer removeObserver:self forKeyPath:@"position"];
        [layer removeObserver:self forKeyPath:@"bounds"];
    }
    _layers = nil;
}
@end

// Association destruction follows the thread of the last release. Keep both
// ends of each registration alive through removal, without retaining a view.
@interface SGRCoverLiftBinding : NSObject
@property (nonatomic, strong) SGRCoverLiftWatch *watch;
@end
@implementation SGRCoverLiftBinding
- (void)dealloc {
    SGRCoverLiftWatch *watch = _watch;
    if (NSThread.isMainThread) [watch stop];
    else dispatch_async(dispatch_get_main_queue(), ^{ [watch stop]; });
}
@end

static SGRCoverLiftWatch *followTilt(UIView *tilt, UIView *cell) {
    static char key;
    SGRCoverLiftBinding *binding = objc_getAssociatedObject(tilt, &key);
    if (!cell) {
        if (binding) objc_setAssociatedObject(tilt, &key, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return nil;
    }
    NSArray<CALayer *> *layers = binding.watch.layers;
    NSUInteger count = 0;
    for (UIView *v = tilt; v && v != cell; v = v.superview) {
        if (count == layers.count || layers[count++] != v.layer) break;
        if (v.superview == cell && count == layers.count) return binding.watch;
    }
    SGRCoverLiftWatch *watch = [SGRCoverLiftWatch new];
    watch.tilt = tilt;
    NSMutableArray *chain = [NSMutableArray array];
    for (UIView *v = tilt; v && v != cell; v = v.superview) {
        [chain addObject:v.layer];
        for (NSString *path in @[@"position", @"bounds"])
            [v.layer addObserver:watch forKeyPath:path options:NSKeyValueObservingOptionOld|NSKeyValueObservingOptionNew context:NULL];
    }
    watch.layers = chain;
    binding = [SGRCoverLiftBinding new];
    binding.watch = watch;
    objc_setAssociatedObject(tilt, &key, binding, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return watch;
}

void SGRPlayerCoverUnderRow(UIView *row, BOOL live, UIView *player) {
    if (!sg_liveRows) sg_liveRows = [NSHashTable weakObjectsHashTable];
    SGRCoverRowFollower *follower = objc_getAssociatedObject(row, &kFollowerKey);
    live = live && player;
    if (!live) {
        [follower removeFromSuperview];
    } else if (follower.superview != player || !follower.tie.active) {
        if (!follower) {
            follower = [SGRCoverRowFollower new];
            objc_setAssociatedObject(row, &kFollowerKey, follower, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        [follower removeFromSuperview];
        [player insertSubview:follower atIndex:0];
        follower.tie = [follower.bottomAnchor constraintEqualToAnchor:row.bottomAnchor];
        [NSLayoutConstraint activateConstraints:@[
            [follower.topAnchor constraintEqualToAnchor:player.topAnchor],
            [follower.leadingAnchor constraintEqualToAnchor:player.leadingAnchor], follower.tie,
        ]];
    }
    if ([sg_liveRows containsObject:row] == live) return;
    if (live) [sg_liveRows addObject:row];
    else [sg_liveRows removeObject:row];
    for (UIView *tilt in playerTilts()) [tilt setNeedsLayout];
    SGRPlayerMotionHeaderChanged();
}

BOOL SGRPlayerHeaderShowsIn(UIView *view) {
    UIWindow *window = view.window;
    for (UIView *row in sg_liveRows) {
        if (window && row.window == window) return YES;
    }
    return NO;
}

// The window's safe area can come after the cover's layout (a player laid out as its window is still being set up), and
// the cells' own safe areas do not follow it: a view of the window's size in each cover's window hears of a change and
// lays the covers in that window out again.
@interface SGRCoverInsetObserver : UIView
@end

@implementation SGRCoverInsetObserver
- (void)safeAreaInsetsDidChange {
    [super safeAreaInsetsDidChange];
    layOutCoversIn(self.window);
}
@end

static void watchInsets(UIWindow *window) {
    if (!window) return;
    for (UIView *view in window.subviews) {
        if ([view isKindOfClass:SGRCoverInsetObserver.class]) return;
    }
    SGRCoverInsetObserver *observer = [[SGRCoverInsetObserver alloc] initWithFrame:window.bounds];
    observer.userInteractionEnabled = NO;
    observer.accessibilityElementsHidden = YES;
    observer.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [window insertSubview:observer atIndex:0];
}

static void scaleCover(UIView *tilt, CGFloat scale) {
    UIView *cover = coverIn(tilt);
    if (!cover) return;
    SGRShadowPlate *plate = SGRShadowPlateIn(tilt, &kPlateKey);
    CGAffineTransform transform = CGAffineTransformMakeScale(scale, scale);
    SGRPlayerCoverCDView *cd = cdIn(tilt);
    if (cd) {
        CGPoint center = cd.groupCenter;
        CGAffineTransform spinGroup = transform;
        spinGroup.tx = (center.x - cd.center.x) * (1 - scale);
        spinGroup.ty = (center.y - cd.center.y) * (1 - scale);
        cd.transform = spinGroup;
        transform.tx = (center.x - cover.center.x) * (1 - scale);
        transform.ty = (center.y - cover.center.y) * (1 - scale);
    }
    cover.transform = transform;
    plate.transform = transform;
}

#pragma mark - where the cover is

// The tilt view of the cover on screen: the queue is a cover per cell and the cells out of view are
// kept hidden (player/02.txt:521), so the one showing is the one in a window with nothing hidden over it. On the first
// open the cells off to the side are not hidden yet, so it must also sit across the screen, not a page off it.
static UIScrollView *coverPagerOf(UIView *view);
static BOOL centeredCell(UIView *cell, UIScrollView *pager);

static UIView *showingTilt(void) {
    UIView *visible = nil;
    for (UIView *tilt in playerTilts()) {
        UIWindow *window = tilt.window;
        if (!window || tilt.bounds.size.width < kCoverMinWidth) continue;
        UIView *cell = audioCoverCellOf(tilt);
        if (!cell || !coverIn(tilt)) continue;
        if (!SGShownUnder(tilt, nil)) continue;
        CGFloat middle = CGRectGetMidX([tilt convertRect:tilt.bounds toView:nil]);
        if (middle < 0 || middle > CGRectGetWidth(window.bounds)) continue;
        if (!sg_cdEnabled || centeredCell(cell, coverPagerOf(tilt))) return tilt;
        if (!visible) visible = tilt;
    }
    return visible;
}

static UIScrollView *coverPagerOf(UIView *view) {
    for (UIView *v = view; v; v = v.superview) {
        if ([v isKindOfClass:UICollectionView.class]) return (UIScrollView *)v;
    }
    return nil;
}

UIView *SGRPlayerCoverList(void) { return coverPagerOf(showingTilt()); }

// A skip can re-page the closed player before the presentation animator attaches it to a window.
UIView *SGRPlayerOpeningCoverList(UIView *overlay) {
    UIView *list = SGRPlayerCoverList();
    if ([list isDescendantOfView:overlay]) return list;
    for (UIView *tilt in playerTilts()) {
        if (![tilt isDescendantOfView:overlay] || !audioCoverCellOf(tilt)) continue;
        UIScrollView *pager = coverPagerOf(tilt);
        if (pager) return pager;
    }
    return nil;
}

UIView *SGRPlayerShowingCover(void) {
    return coverIn(showingTilt());
}

static __weak UIImageView *settledHost;
static UIImageView *bitmapIn(UIView *element) {
    if ([element conformsToProtocol:@protocol(SGAlbumCoverPresentation)]) return nil;
    if ([element isKindOfClass:UIImageView.class]) return (UIImageView *)element;
    for (UIView *child in element.subviews) {
        UIImageView *image = bitmapIn(child);
        if (image) return image;
    }
    return nil;
}
static UIImageView *nativeHostIn(UIView *tilt) {
    static char holderKey;
    UIView *slot = coverIn(tilt);
    return SGRPlayerSlotBitmap(slot) ?: bitmapIn(SGRFindByIdentifier(slot, @"Encore.ImageView", &holderKey));
}
static BOOL centeredCell(UIView *cell, UIScrollView *pager) {
    if (!pager.window || ![cell isDescendantOfView:pager] || cell.hidden) return NO;
    CGRect frame = [pager convertRect:cell.bounds fromView:cell];
    return fabs(CGRectGetMidX(frame) - CGRectGetMidX(pager.bounds)) <= 1;
}

static BOOL settled(UIView *tilt) {
    UIScrollView *pager = coverPagerOf(tilt);
    return !CGRectIsEmpty(pager.bounds) && !SGRPlayerPagerMoving(pager) && centeredCell(coverCellOf(tilt), pager);
}

static void syncPrint(SGRPlayerCoverCDView *cd, UIImageView *host) {
    if (!cd || !coverActive()) return;
    UIView *tilt = cd.superview;
    if (!tilt || nativeHostIn(tilt) != host) return;
    for (UIImageView *overlay in host.subviews) {
        if ([overlay conformsToProtocol:@protocol(SGAlbumCoverPresentation)]) {
            cd.artwork = overlay.image;
            return;
        }
    }
    cd.artwork = host.image;
}

static void followPrint(SGRPlayerCoverCDView *cd, UIImageView *host) {
    if (!sg_prints) sg_prints = [NSMapTable weakToWeakObjectsMapTable];
    if (host && [sg_prints objectForKey:host] != cd) {
        [sg_prints setObject:cd forKey:host];
        __weak UIImageView *source = host;
        __weak SGRPlayerCoverCDView *disc = cd;
        SGAlbumCoverObserveOverlay(host, ^(UIImage *image) { syncPrint(disc, source); });
    }
    syncPrint(cd, host);
}

static void scaleEveryCover(BOOL animated);

void SGRPlayerRefreshCoverSpin(void) {
    UIApplication *app = UIApplication.sharedApplication;
    if (!sg_cdEnabled || sg_artworkInactive || (app && app.applicationState != UIApplicationStateActive)) return;
    SPTPlayerState *state = SGPlayerState();
    BOOL showing = !sg_coverKeptHidden && !SGRPlayerCoverHidden() && state.isPlaying && !state.isPaused && SGRPlayerIsVisible();
    sg_lease.disc.playbackVisible = showing;
    for (UIView *tilt in sg_tilts) {
        SGRPlayerCoverCDView *cd = cdIn(tilt);
        if (!cd) continue;
        cd.playbackVisible = showing && tilt.window && SGShownUnder(tilt, nil) && settled(tilt) &&
            !SGRPlayerReplacedCoverList(coverPagerOf(tilt)) && !SGRPlayerLandscapeCovers(tilt.window);
    }
}

void SGRPlayerCoverStyleChanged(void) {
    if (!coverActive()) { sg_styleDeferred = YES; return; }
    sg_styleDeferred = NO;
    static id visibility;
    BOOL enabled = SGFlag(SGRKeyPlayerCoverCD, NO);
    if (sg_lease && enabled != sg_cdEnabled) SGRPlayerMixStageLostCover();
    sg_cdEnabled = enabled;
    if (sg_cdEnabled && !visibility) {
        visibility = [NSNotificationCenter.defaultCenter addObserverForName:SGRPlayerVisibilityDidChangeNotification object:nil queue:nil
            usingBlock:^(NSNotification *note) { SGRPlayerRefreshCoverSpin(); }];
    } else if (!sg_cdEnabled && visibility) {
        [NSNotificationCenter.defaultCenter removeObserver:visibility];
        visibility = nil;
        for (UIImageView *host in sg_prints) SGAlbumCoverObserveOverlay(host, nil);
        sg_prints = nil;
    }
    for (UIView *tilt in sg_tilts) {
        SGRPlayerCoverCDView *cd = cdIn(tilt);
        SGRPlayerRefreshCoverSlot(coverIn(tilt), nil);
        if (cd && sg_cdEnabled) followPrint(cd, nativeHostIn(tilt));
        else cd.playbackVisible = NO;
        [tilt setNeedsLayout];
    }
    SGRPlayerLandscapeCoverStyleChanged();
}

@protocol SGRConfiguredCoverCell <NSObject>
@property(nonatomic, readonly) SPTPlayerTrack *currentTrack;
@property(nonatomic, readonly) UIView *coverArtView;
@end

static BOOL liveReceipt(SGRMixPage *page);
static SGRMixPage *cellReceipt(UICollectionViewCell *cell);

static NSString *pendingTrackMotion;
static SGRTrackChange *trackChange;

static BOOL playerDepth(UIScrollView *pager) {
    if (!pager.window || !SGEnabled(SGRKeyPlayerTrackDepth) || SGRReduceMotion() || !coverActive() ||
        sg_lease || sg_coverKeptHidden || sg_cdEnabled || SGRPlayerIsTransitioning() || !SGRPlayerTrackMetadata().window ||
        !SGRPlayerIsVisible() || SGRPlayerSkinShowing() || SGRPlayerLandscapeCovers(pager.window) ||
        SGRPlayerMotionShowing() || SGRPlayerCoverHidden() || SGRPlayerNativeVideoShowing() ||
        SGRPlayerVisualiserShowing() || SGRPlayerReplacedCoverList(pager)) return NO;
#if SG_CLOVER
    if (SGShaderPortReplacesCover(SGRPlayerField())) return NO;
#endif
    return YES;
}

static SPTPlayerTrack *trackOnTilt(UIView *tilt) {
    id<SGRConfiguredCoverCell> cell = (id)coverCellOf(tilt);
    return [cell respondsToSelector:@selector(currentTrack)] ? cell.currentTrack : nil;
}

static UILabel *trackLabel(UIView *metadata, NSString *identifier) {
    UIView *row = SGRFindByIdentifier(metadata, identifier, NULL);
    return (id)SGFirstView(row, ^BOOL(UIView *view) { return [view isKindOfClass:UILabel.class]; });
}

static BOOL showsTrack(UIView *metadata, SPTPlayerTrack *track) {
    if (!track.trackTitle.length) return NO;
    NSString *title = trackLabel(metadata, @"now-playing-title-label").text;
    NSString *artist = trackLabel(metadata, @"now-playing-subtitle-label").text;
    NSString *expected = track.trackTitle, *credit = track.artistName;
    if (![title isEqual:expected] || (credit.length && ![artist isEqual:credit])) {
        NSString *uri = SGURIString(track.URI), *prefix = @"spotify:track:";
        NSString *identifier = [uri hasPrefix:prefix] ? [uri substringFromIndex:prefix.length] : nil;
        expected = SGRShownTitle(identifier, expected, credit, &credit);
    }
    return [title isEqual:expected] && (!credit.length || [artist isEqual:credit] ||
        [artist hasPrefix:[credit stringByAppendingString:@", "]]);
}

@interface SGRPlayerCoverSwipe : NSObject
- (void)start:(UIScrollView *)pager;
- (BOOL)settlingOtherThan:(SPTPlayerTrack *)track;
- (void)cancel;
@end

static SGRPlayerCoverSwipe *coverSwipe;

@implementation SGRPlayerCoverSwipe {
    __weak UIScrollView *_pager;
    CADisplayLink *_link;
    SGRTrackFace *_current, *_incoming, *_title;
    CGFloat _startX, _width, _velocity;
    CFTimeInterval _released;
    SGRMotionTiming _timing;
}

- (void)cancel {
    [_link invalidate];
    [_current clear];
    [_incoming clear];
    [_title clear];
    coverSwipe = nil;
}

- (BOOL)settlingOtherThan:(SPTPlayerTrack *)track {
    return !SGRPlayerPagerMoving(_pager) && ![SGRTrackQueueID(trackOnTilt(showingTilt())) isEqual:SGRTrackQueueID(track)];
}

static SGRTrackFace *followFace(SGRTrackFace *face, UIView *view) {
    if (face.view == view) return face;
    [face clear];
    return view ? [[SGRTrackFace alloc] initWithView:view] : nil;
}

- (void)sample {
    UIScrollView *pager = _pager;
    if (!playerDepth(pager) || pager.bounds.size.width != _width || _title.view != SGRPlayerTrackMetadata()) {
        [self cancel];
        return;
    }
    CGFloat progress = (pager.contentOffset.x - _startX) / _width;
    CGFloat phase = 0;
    NSTimeInterval elapsed = 0;
    if (pager.dragging) {
        if (_released) {
            _released = 0;
            _startX += round(progress) * _width;
            progress -= round(progress);
        }
        _velocity = -[pager.panGestureRecognizer velocityInView:pager].x / _width;
    } else if (!SGRPlayerPagerMoving(pager)) {
        if (!_released) {
            _timing = SGRTrackSettle();
            _released = SG_MEDIA_CLOCK();
            _velocity *= copysign(1, progress);
        }
        elapsed = SG_MEDIA_CLOCK() - _released;
        phase = SGRTrackSpring(_timing, elapsed, _velocity);
    }
    UIView *current = nil, *incoming = nil;
    CGFloat side = copysign(1, progress);
    for (UIView *tilt in sg_tilts) {
        UIView *cell = coverCellOf(tilt);
        if (!cell || cell.hidden || ![cell isDescendantOfView:pager] || SGRPlayerMotionOwnsSlot(coverIn(tilt))) continue;
        CGFloat center = CGRectGetMidX([pager convertRect:cell.bounds fromView:cell]);
        NSInteger page = round((center - _startX) / _width - .5);
        if (page == 0) current = tilt;
        if (page == side) incoming = tilt;
    }
    _current = followFace(_current, current);
    _incoming = followFace(_incoming, incoming);
    SGRTrackDepth from = SGRTrackRestore(SGRTrackDrag(progress, NO), phase);
    SGRTrackDepth to = SGRTrackRestore(SGRTrackDrag(progress, YES), phase);
    [_current show:from shift:0];
    [_incoming show:to shift:0];
    // Cell configuration, the two labels and the state report advance independently.
    BOOL landed = _released && round(progress) != 0;
    BOOL departing = !landed && showsTrack(_title.view, trackOnTilt(current));
    BOOL arriving = !departing && (!_released || landed) && showsTrack(_title.view, trackOnTilt(incoming));
    if (_released && elapsed >= _timing.duration && (departing || arriving || elapsed >= SGRTrackHandoffSeconds)) {
        [self cancel];
        return;
    }
    CGFloat shift = (arriving ? side : 0) - progress;
    SGRTrackDepth title = arriving ? to : from;
    if (!departing && !arriving) title.alpha = 0;
    [_title show:title shift:shift * _width * (1-phase)];
}

- (void)start:(UIScrollView *)pager {
    _pager = pager;
    _width = pager.bounds.size.width;
    _startX = round(pager.contentOffset.x / _width) * _width;
    _title = [[SGRTrackFace alloc] initWithView:SGRPlayerTrackMetadata()];
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(sample)];
    [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    [self sample];
}
@end

static void cancelEntry(void) {
    pendingTrackMotion = nil;
    [trackChange cancel];
    trackChange = nil;
    SGRTrackMotion(nil, nil, NO);
}

void SGRPlayerCancelTrackMotion(void) {
    [coverSwipe cancel];
    cancelEntry();
}

static void showTrackMotion(SGRMixPage *page, UIScrollView *pager) {
    if (!pendingTrackMotion || ![page.configuration.uri isEqual:pendingTrackMotion] || !centeredCell(page.cell, pager)) return;
    pendingTrackMotion = nil;
    if (sg_lease || sg_coverKeptHidden || SGRPlayerIsTransitioning() || SGRPlayerPagerMoving(pager) || SGRPlayerMotionShowing()) return;
    if (!SGEnabled(SGRKeyPlayerTrackDepth)) SGRTrackMotion(page.cover.superview, SGRPlayerTrackMetadata(), YES);
}

static UIImage *trackPicture(SGRMixPage *page, SPTPlayerTrack *track) {
    if (!SGRPlayerPageMatches(page, SGURIString(track.URI), SGTrackUID(track))) return nil;
    return SGRTrackVisiblePicture(page.bitmap, track);
}

static void beginTrackChange(UIScrollView *pager, SPTPlayerTrack *old, SPTPlayerState *state) {
    UIView *tilt = showingTilt(), *title = SGRPlayerTrackMetadata();
    UICollectionViewCell *cell = (id)coverCellOf(tilt);
    SGRMixPage *page = cellReceipt(cell);
    UIImage *image = trackPicture(page, old);
    if (!image || page.cover.superview != tilt || !showsTrack(title, old) || !centeredCell(cell, pager) ||
        SGRPlayerMotionOwnsSlot(page.cover)) return;
    // Snapshot the verified model, not the last composited frame of an interrupted transition.
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = title.traitCollection.displayScale;
    if (CGRectIsEmpty(title.bounds)) return;
    UIImage *label = [[[UIGraphicsImageRenderer alloc] initWithSize:title.bounds.size format:format]
        imageWithActions:^(UIGraphicsImageRendererContext *context) { [title.layer renderInContext:context.CGContext]; }];
    UIImageView *picture = [[UIImageView alloc] initWithImage:image];
    picture.contentMode = UIViewContentModeScaleAspectFill;
    picture.clipsToBounds = YES;
    picture.layer.cornerRadius = page.cover.layer.cornerRadius * page.cover.transform.a;
    picture.layer.cornerCurve = page.cover.layer.cornerCurve;
    UIView *sleeve = [[UIView alloc] initWithFrame:tilt.bounds];
    picture.frame = page.cover.frame;
    [sleeve addSubview:picture];
    __weak UIScrollView *list = pager;
    __weak UICollectionViewCell *owner = cell;
    __weak UIView *metadata = title, *source = tilt;
    SPTPlayerTrack *track = state.track;
    trackChange = [[SGRTrackChange alloc] initWithCover:tilt metadata:title width:pager.bounds.size.width
        backwards:SGRTrackWentBack(SGRTrackQueueID(old), state) leavingCover:sleeve text:[[UIImageView alloc] initWithImage:label]
        whileValid:^BOOL {
        return playerDepth(list) && metadata == SGRPlayerTrackMetadata() && !SGRPlayerPagerMoving(list) &&
            centeredCell(owner, list) && !SGRPlayerMotionOwnsSlot(coverIn(source));
    } arriving:^SGRTrackContent {
        SGRMixPage *current = cellReceipt(owner);
        BOOL owned = current.cover.superview == source && trackPicture(current, track);
        return (SGRTrackContent){owned, showsTrack(metadata, track)};
    }];
}

static BOOL publishReceipt(SGRMixPage *receipt) {
    if (!coverActive() || !receipt || !receipt.bitmap.window || !liveReceipt(receipt)) return NO;
    UIScrollView *pager = coverPagerOf(receipt.cell);
    if (pager.dragging || pager.decelerating) return NO;
    NSString *playing = SGURIString(SGPlayerState().track.URI);
    if (!playing || ![receipt.configuration.uri isEqualToString:playing]) return NO;
    SGRSetNowPlayingVerifiedArtwork(receipt.image, receipt.configuration.uri, receipt.writtenURL, SGRArtworkQualityHigh);
    showTrackMotion(receipt, pager);
    return YES;
}

static BOOL publishVerifiedNativeCover(UIScrollView *preferredPager) {
    if (!coverActive()) return NO;
    NSString *playing = SGURIString(SGPlayerState().track.URI);
    if (!playing) return NO;
    SGRMixPage *fallback = nil;
    for (UIView *tilt in sg_tilts) {
        UICollectionViewCell *cell = (id)coverCellOf(tilt);
        if (!cell) continue;
        UIScrollView *pager = preferredPager && [cell isDescendantOfView:preferredPager] ? preferredPager : coverPagerOf(cell);
        if (preferredPager && pager != preferredPager) continue;
        if (!pager.window || pager.dragging || pager.decelerating) continue;
        SGRMixPage *receipt = cellReceipt(cell);
        if (!receipt || ![receipt.configuration.uri isEqualToString:playing]) continue;
        if (centeredCell(cell, pager)) {
            SGRSetNowPlayingVerifiedArtwork(receipt.image, receipt.configuration.uri, receipt.writtenURL, SGRArtworkQualityHigh);
            showTrackMotion(receipt, pager);
            return YES;
        }
        if (!fallback) fallback = receipt;
    }
    if (!fallback) return NO;
    SGRSetNowPlayingVerifiedArtwork(fallback.image, fallback.configuration.uri, fallback.writtenURL, SGRArtworkQualityHigh);
    return YES;
}

static void bindPlayerHost(void) {
    if (!coverActive()) return;
    UIScrollView *list = (UIScrollView *)SGRPlayerCoverList();
    UIScrollView *pager = list ?: coverPagerOf(settledHost);
    if (SGRPlayerPagerMoving(pager)) {
        cancelEntry();
        if (pager.dragging && !coverSwipe && pager.bounds.size.width > 0 && playerDepth(pager)) {
            coverSwipe = [SGRPlayerCoverSwipe new];
            [coverSwipe start:pager];
        }
    }
    if (pager.dragging || pager.decelerating) return;
    publishVerifiedNativeCover(pager);
    if (sg_cdEnabled && SGRPlayerPagerMoving(pager)) return;
    UIImageView *host = nil;
    id<SGRConfiguredCoverCell> configuredCell = nil;
    if (list.window) {
        for (UIView *tilt in playerTilts()) {
            UIView *cell = audioCoverCellOf(tilt);
            if (!centeredCell(cell, list)) continue;
            host = nativeHostIn(tilt);
            if (host) { configuredCell = (id)cell; break; }
        }
    }
    if (settledHost != host) {
        SGAlbumCoverBindHost(settledHost, nil, nil);
        settledHost = host;
    }
    SPTPlayerTrack *track = [configuredCell respondsToSelector:@selector(currentTrack)] ? [configuredCell currentTrack] : nil;
    SGAlbumCoverBindHost(host, SGURIString(track.URI), SGTrackAlbumURI(track));
    if (host) SGRSetNowPlayingArtwork(host.image, nil, SGRArtworkQualityHigh);
}

%hook _TtC35NowPlaying_ContentLayerPlatformImpl24AccessibleCollectionView
- (void)setContentOffset:(CGPoint)offset animated:(BOOL)animated {
    if (animated && [settledHost isDescendantOfView:(UIView *)self]) SGRPlayerCancelTrackMotion();
    %orig;
    SGRPlayerRefreshCoverSpin();
}
%end

CGRect SGRPlayerCoverFrameIn(UIView *host) {
    UIView *tilt = showingTilt();
    UIView *cover = coverIn(tilt);
    // The cover's own transform is the paused shrink, which is what the eye sees it at.
    return cover && host ? [host convertRect:cover.bounds fromView:cover] : CGRectNull;
}

SGRPlayerCoverCDView *SGRPlayerShowingDisc(void) {
    if (!sg_cdEnabled) return nil;
    SGRPlayerCoverCDView *cd = sg_lease.disc;
    if (!cd.superview || cd.hidden || SGRPlayerReplacedCoverList(sg_lease.pager)) {
        UIView *tilt = showingTilt();
        cd = cdIn(tilt);
        if (!cd.superview || cd.hidden || SGRPlayerReplacedCoverList(coverPagerOf(tilt))) return nil;
    }
    return cd;
}

CGRect SGRPlayerCoverCDFrameIn(UIView *host, CFTimeInterval *phase) {
    SGRPlayerCoverCDView *cd = host ? SGRPlayerShowingDisc() : nil;
    if (!cd) return CGRectNull;
    if (phase) *phase = cd.rotationPhase;
    return [host convertRect:cd.bounds fromView:cd];
}

NSInteger SGRPlayerCoverSize(void) {
    return MAX(SGRPlayerCoverSizeLeast, MIN(100, SGInt(SGRKeyPlayerCoverSize, 100)));
}

CGFloat SGRPlayerCoverRadius(void) {
    return SGInt(SGRKeyPlayerCoverShape, 0) == 1 ? 0 : SGRRadiusArtwork;
}

static BOOL shrunk(void) {
    return !SGRReduceMotion() && SGEnabled(SGRKeyPlayerShrinkOnPause) && SGRPlayerTransportPaused();
}

CGFloat SGRPlayerCoverScale(void) {
    return SGRPlayerCoverSize() / 100.0 * (shrunk() ? kPausedScale : 1);
}

static BOOL ordinaryOpening(void) {
    return !sg_cdEnabled && !SGRPlayerPageOpen() && !SGRPlayerCoverHidden() && !SGRPlayerNativeVideoShowing();
}

CGRect SGRPlayerOpeningCoverIn(UIView *host) {
    if (!ordinaryOpening()) return CGRectNull;
    CGFloat side = fullCoverSide(host) * SGRPlayerCoverScale();
    return CGRectMake(CGRectGetMidX(host.bounds) - side / 2, SGRPlayerPlayingSlotY(host) - side / 2, side, side);
}

// A laid-out slot may still show Encore's note. Keep the picture in the slot, not in the
// transition container, until the bitmap arrives. Never write it into Spotify's image view.
static __weak UIImageView *sg_landedCover;

static BOOL needsOpeningPicture(UIView *tilt) {
    UIView *slot = coverIn(tilt);
    return ordinaryOpening() && coverCellOf(tilt) && !SGRPlayerMotionOwnsSlot(slot) &&
        !nativeHostIn(tilt).image.CGImage;
}

void SGRPlayerLandOpeningCover(UIView *host) {
    UIView *tilt = showingTilt();
    UIView *slot = coverIn(tilt);
    if (![slot isDescendantOfView:host] || !needsOpeningPicture(tilt)) return;
    UIImage *image = SGRCurrentTrackArtwork(NULL);
    if (!image) return;
    [sg_landedCover removeFromSuperview];
    UIImageView *picture = [[UIImageView alloc] initWithFrame:slot.bounds];
    SGAlbumCoverMarkOwnedImageView(picture);
    picture.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    picture.contentMode = UIViewContentModeScaleAspectFill;
    picture.image = image;
    [slot addSubview:picture];
    sg_landedCover = picture;
}

CGRect SGRPlayerArtworkAreaIn(UIView *host) {
    UIView *tilt = showingTilt();
    if (!tilt || !host) return CGRectNull;
    UICollectionViewCell *cell = (id)audioCoverCellOf(tilt);
    if (![cell isKindOfClass:UICollectionViewCell.class]) return CGRectNull;
    UIView *content = cell.contentView;
    // The band is the child of the cell's content view containing the tilt, not the first ancestor as wide
    // as the host. During a resize the cell's width can lag behind the host's; width matching then
    // selected the full-height collection view and placed the lyric thumbnail over the header.
    for (UIView *v = tilt.superview; v; v = v.superview) {
        if (v == host) break;
        if (v.superview == content) return [host convertRect:v.bounds fromView:v];
    }
    return CGRectNull;
}

static __weak UIScrollView *sg_morphPager;
static NSMapTable<UIView *, NSNumber *> *sg_morphAlphas;

static void concealForMorph(UIView *view) {
    if (!view) return;
    if (![sg_morphAlphas objectForKey:view]) [sg_morphAlphas setObject:@(view.alpha) forKey:view];
    if (view.alpha != 0) view.alpha = 0;
}

static void setNativeAlpha(UIView *view, CGFloat alpha) {
    if ([sg_morphAlphas objectForKey:view]) [sg_morphAlphas setObject:@(alpha) forKey:view];
    else view.alpha = alpha;
}

static void concealMorphTilt(UIView *tilt) {
    if (!sg_coverKeptHidden || ![tilt isDescendantOfView:sg_morphPager]) return;
    concealForMorph(coverIn(tilt));
    concealForMorph(SGRShadowPlateIn(tilt, &kPlateKey));
    concealForMorph(cdIn(tilt));
}

// The alpha of a cover no one hides: dimmed while paused under Reduce Motion, which keeps it from shrinking.
static CGFloat restingAlpha(void) {
    return SGRReduceMotion() && SGEnabled(SGRKeyPlayerShrinkOnPause) && SGRPlayerTransportPaused() ? 0.75 : 1;
}

void SGRPlayerSetCoverHidden(BOOL hidden) {
    if (sg_coverKeptHidden == hidden) return;
    sg_coverKeptHidden = hidden;
    if (hidden) {
        SGRPlayerCancelTrackMotion();
        sg_morphPager = sg_lease.pager ?: coverPagerOf(showingTilt()) ?: coverPagerOf(settledHost);
        sg_morphAlphas = [NSMapTable weakToStrongObjectsMapTable];
        for (UIView *tilt in playerTilts()) {
            if (audioCoverCellOf(tilt)) concealMorphTilt(tilt);
        }
        SGRPlayerMixMorphChanged(YES);
        SGRPlayerReleaseArtwork(sg_lease);
    } else {
        sg_morphPager = nil;
        for (UIView *view in sg_morphAlphas) view.alpha = [sg_morphAlphas objectForKey:view].doubleValue;
        sg_morphAlphas = nil;
        SGRPlayerMixMorphChanged(NO);
    }
    SGRPlayerRefreshCoverSpin();
}

#pragma mark - AutoMix's stage

BOOL SGRPlayerMorphHoldsCover(void) {
    return sg_coverKeptHidden;
}

static BOOL matchesTrack(SGRCoverConfiguration *config, NSString *uri, NSString *uid) {
    return config && [config.uri isEqual:uri] && (config.uid == uid || [config.uid isEqual:uid]);
}

static void clearReceipt(id cell) {
    SGRMixPage *page = objc_getAssociatedObject(cell, &kReceipt);
    if (!page) return;
    for (UIView *view = page.bitmap; view && view != cell; view = view.superview) {
        if (objc_getAssociatedObject(view, &kReceipt) == page)
            objc_setAssociatedObject(view, &kReceipt, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    objc_setAssociatedObject(cell, &kReceipt, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static BOOL liveReceipt(SGRMixPage *page) {
    UIImageView *bitmap = page.bitmap;
    UIView *slot = page.cover;
    id<SGRConfiguredCoverCell> cell = (id)page.cell;
    if (![cell respondsToSelector:@selector(currentTrack)] || ![cell respondsToSelector:@selector(coverArtView)]) return NO;
    SPTPlayerTrack *configured = cell.currentTrack;
    return bitmap && page.image && bitmap.image == page.image &&
        objc_getAssociatedObject(bitmap, &kReceipt) == page &&
        objc_getAssociatedObject(page.cell, &kReceipt) == page &&
        objc_getAssociatedObject(page.cell, &kConfiguration) == page.configuration &&
        matchesTrack(page.configuration, SGURIString(configured.URI), SGTrackUID(configured)) &&
        coverCellOf(slot.superview) == page.cell && SGRPlayerSlotBitmap(slot) == bitmap &&
        page.provider == cell.coverArtView && [bitmap isDescendantOfView:page.provider] &&
        [page.writtenURL isEqual:[SGStoredField contentURLOn:bitmap.superview]];
}

static SGRMixPage *cellReceipt(UICollectionViewCell *cell) {
    SGRMixPage *page = objc_getAssociatedObject(cell, &kReceipt);
    if (!page.image || !page.bitmap.window) return nil;
    if (page && !liveReceipt(page)) { clearReceipt(cell); return nil; }
    return page;
}

BOOL SGRPlayerPageMatches(SGRMixPage *page, NSString *uri, NSString *uid) {
    return matchesTrack(page.configuration, uri, uid);
}

static SGRMixPage *imageWrite(UIImageView *bitmap, UIImage *image) {
    static Class encore;
    if (!encore) encore = NSClassFromString(@"_TtCE15Encore_MediaKitO16EncoreFoundation6Encore9ImageView");
    if (![bitmap.superview isKindOfClass:encore]) return nil;
    UIView *slot = bitmap.superview.superview.superview;
    UICollectionViewCell *cell = (id)coverCellOf(slot.superview);
    SGRCoverConfiguration *config = objc_getAssociatedObject(cell, &kConfiguration);
    if (!config || SGRPlayerSlotBitmap(slot) != bitmap) return nil;
    clearReceipt(cell);
    NSURL *writtenURL = [SGStoredField contentURLOn:bitmap.superview];
    if (!image || ![config.coverURLs containsObject:writtenURL] || ![cell respondsToSelector:@selector(coverArtView)]) return nil;
    UIView *provider = [(id<SGRConfiguredCoverCell>)cell coverArtView];
    if (![bitmap isDescendantOfView:provider]) return nil;
    SGRMixPage *page = [SGRMixPage new];
    page.configuration = config;
    page.cell = cell;
    page.cover = slot;
    page.bitmap = bitmap;
    page.provider = provider;
    page.writtenURL = writtenURL;
    for (UIView *view = bitmap; view; view = view.superview) {
        objc_setAssociatedObject(view, &kReceipt, page, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (view == cell) break;
    }
    return page;
}

static UIView *playerImageProxy(UIView *holder);

// Both Encore setters send bounds after storing unequal content and cancelling work, even with no task or zero bounds.
%hook _TtCE15Encore_MediaKitO16EncoreFoundation6Encore9ImageView
- (CGRect)bounds {
    SGRMixPage *page = objc_getAssociatedObject(self, &kReceipt);
    if (page && ![page.writtenURL isEqual:[SGStoredField contentURLOn:self]]) clearReceipt(page.cell);
    return %orig;
}
- (void)setFrame:(CGRect)frame {
    UIView *proxy = playerImageProxy((UIView *)self);
    %orig(proxy ? proxy.bounds : frame);
}
- (void)setBounds:(CGRect)bounds {
    UIView *proxy = playerImageProxy((UIView *)self);
    %orig(proxy ? (CGRect){bounds.origin, proxy.bounds.size} : bounds);
}
- (void)setCenter:(CGPoint)center {
    UIView *proxy = playerImageProxy((UIView *)self);
    %orig(proxy ? CGPointMake(CGRectGetMidX(proxy.bounds), CGRectGetMidY(proxy.bounds)) : center);
}
%end

static char kEditing, kBatches;

NSUInteger SGRPlayerMutationGeneration(SGRArtworkLease *lease) { return lease.mutationGeneration; }

static void pagerWillChange(id pager) {
    if (sg_lease.pager == pager) sg_lease.mutationGeneration++;
}

// UIKit can call back before the old visible cell has been reconfigured.
static void duringEdit(id pager, dispatch_block_t update) {
    pagerWillChange(pager);
    id enclosing = objc_getAssociatedObject(pager, &kEditing);
    objc_setAssociatedObject(pager, &kEditing, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    update();
    objc_setAssociatedObject(pager, &kEditing, enclosing, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SGRPlayerMixCoverLaidOut();
}

%hook _TtC35NowPlaying_ContentLayerPlatformImpl24AccessibleCollectionView
- (void)layoutSubviews {
    %orig;
    bindPlayerHost();
    SGRPlayerRefreshCoverSpin();
    SGRPlayerMixCoverLaidOut();
}
- (void)reloadData {
    duringEdit(self, ^{
        %orig;
    });
}
- (void)reloadItemsAtIndexPaths:(NSArray<NSIndexPath *> *)paths {
    duringEdit(self, ^{
        %orig;
    });
}
- (void)reloadSections:(NSIndexSet *)sections {
    duringEdit(self, ^{
        %orig;
    });
}
- (void)reconfigureItemsAtIndexPaths:(NSArray *)paths {
    duringEdit(self, ^{
        %orig;
    });
}
- (void)insertItemsAtIndexPaths:(NSArray *)paths {
    duringEdit(self, ^{
        %orig;
    });
}
- (void)deleteItemsAtIndexPaths:(NSArray *)paths {
    duringEdit(self, ^{
        %orig;
    });
}
- (void)moveItemAtIndexPath:(NSIndexPath *)from toIndexPath:(NSIndexPath *)to {
    duringEdit(self, ^{
        %orig;
    });
}
- (void)insertSections:(NSIndexSet *)sections {
    duringEdit(self, ^{
        %orig;
    });
}
- (void)deleteSections:(NSIndexSet *)sections {
    duringEdit(self, ^{
        %orig;
    });
}
- (void)moveSection:(NSInteger)from toSection:(NSInteger)to {
    duringEdit(self, ^{
        %orig;
    });
}
- (void)performBatchUpdates:(dispatch_block_t)updates completion:(void (^)(BOOL))completion {
    pagerWillChange(self);
    NSUInteger count = [objc_getAssociatedObject(self, &kBatches) unsignedIntegerValue];
    objc_setAssociatedObject(self, &kBatches, @(count + 1), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    void (^finished)(BOOL) = ^(BOOL ok) {
        NSUInteger active = [objc_getAssociatedObject(self, &kBatches) unsignedIntegerValue];
        objc_setAssociatedObject(self, &kBatches, @(active - 1), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (completion) completion(ok);
        SGRPlayerMixCoverLaidOut();
    };
    %orig(updates, finished);
}
%end

SGRMixPage *SGRPlayerCandidatePage(UICollectionView *pager) {
    if (!pager.window || objc_getAssociatedObject(pager, &kEditing) || SGRPlayerPagerMoving(pager)) return nil;
    if ([objc_getAssociatedObject(pager, &kBatches) unsignedIntegerValue]) return nil;
    CALayer *drawn = pager.layer.presentationLayer;
    if (drawn && drawn.bounds.origin.x != pager.bounds.origin.x) return nil;
    for (UIView *view in pager.subviews) {
        if ([view isKindOfClass:UICollectionViewCell.class] && view.layer.animationKeys.count) return nil;
    }
    for (UICollectionViewCell *cell in pager.visibleCells) {
        NSIndexPath *item = [pager indexPathForCell:cell];
        if (!item || cell.hidden || [pager cellForItemAtIndexPath:item] != cell) continue;
        UICollectionViewLayoutAttributes *attr = [pager layoutAttributesForItemAtIndexPath:item];
        CALayer *presented = cell.layer.presentationLayer;
        if (!attr || (presented && (presented.hidden || presented.opacity < 1 ||
            fabs(CGRectGetMidX(presented.frame) - attr.center.x) > 1)) ||
            fabs(attr.center.x - CGRectGetMidX(pager.bounds)) > 1 ||
            fabs(CGRectGetMidX(cell.frame) - attr.center.x) > 1) continue;
        SGRPageGeometry *geometry = objc_getAssociatedObject(cell, &kPageGeometry);
        if (![geometry.cover isDescendantOfView:cell] || CGRectIsEmpty(geometry.localRect)) continue;
        SGRMixPage *page = cellReceipt(cell);
        if (!page || page.cover != geometry.cover) continue;
        page.pager = pager;
        return page;
    }
    return nil;
}

SGRMixPage *SGRPlayerObservePage(UICollectionView *pager) {
    SGRMixPage *candidate = SGRPlayerCandidatePage(pager);
    return candidate.cell.layer.presentationLayer ? candidate : nil;
}

static void placeLease(SGRArtworkLease *lease, UICollectionViewCell *cell, SGRPageGeometry *geometry) {
    UICollectionView *pager = lease.pager;
    SGRMixPage *page = cellReceipt(cell);
    if (!page || page.cover != geometry.cover || !SGRPlayerPageMatches(page, lease.uri, lease.uid)) return;
    UIView *host = pager.superview;
    CGRect rect = [cell convertRect:geometry.localRect toView:host];
    rect.origin.x += CGRectGetMidX([pager convertRect:pager.bounds toView:host]) - CGRectGetMidX([cell convertRect:cell.bounds toView:host]);
    if (!CGRectEqualToRect(lease.plate.frame, rect)) lease.plate.frame = rect;
    CGFloat radius = geometry.cover.layer.cornerRadius * geometry.cover.transform.a;
    if (lease.plate.cornerRadius != radius) lease.plate.cornerRadius = radius;
    SGRPlayerCoverCDView *cd = cdIn(geometry.cover.superview);
    if (lease.disc && cd) {
        CGRect disc = [cd convertRect:cd.bounds toView:host];
        disc.origin.x += rect.origin.x - [cell convertRect:geometry.localRect toView:host].origin.x;
        if (!CGRectEqualToRect(lease.disc.frame, disc)) lease.disc.frame = disc;
    }
}

static void conceal(SGRArtworkLease *lease, UIView *view) {
    if (!view || view.hidden || lease != sg_lease || lease.releasing) return;
    [lease.concealed addObject:view];
    view.hidden = YES;
}

SGRArtworkLease *SGRPlayerAcquireArtwork(SGRMixPage *page, UIView *stage) {
    UICollectionView *pager = page.pager;
    if (!page || sg_coverKeptHidden || sg_lease || !stage || SGRPlayerObservePage(pager) != page) return nil;
    SGRPlayerCoverCDView *cd = cdIn(page.cover.superview);
    if (sg_cdEnabled && !cd.artwork) return nil;
    SGRArtworkLease *lease = [SGRArtworkLease new];
    SGRPlayerCancelTrackMotion();
    sg_lease = lease;
    lease.originalCover = page.cover;
    lease.pager = pager;
    lease.uri = page.configuration.uri;
    lease.uid = page.configuration.uid;
    lease.concealed = [NSHashTable weakObjectsHashTable];
    lease.plate = [SGRShadowPlate new];
    if (sg_lease != lease || SGRPlayerObservePage(pager) != page) {
        SGRPlayerReleaseArtwork(lease);
        return nil;
    }
    [pager.superview insertSubview:lease.plate aboveSubview:pager];
    if (sg_lease != lease) {
        [lease.plate removeFromSuperview];
        return nil;
    }
    if (sg_cdEnabled) {
        lease.disc = [SGRPlayerCoverCDView new];
        lease.disc.artwork = cd.artwork;
        [pager.superview insertSubview:lease.disc belowSubview:lease.plate];
        if (sg_lease != lease) {
            [lease.disc removeFromSuperview];
            return nil;
        }
        lease.disc.playbackVisible = YES;
    }
    placeLease(lease, page.cell, objc_getAssociatedObject(page.cell, &kPageGeometry));
    stage.frame = lease.plate.bounds;
    stage.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [lease.plate addSubview:stage];
    for (UIView *tilt in sg_tilts) {
        if (![tilt isDescendantOfView:pager]) continue;
        conceal(lease, coverIn(tilt));
        conceal(lease, SGRShadowPlateIn(tilt, &kPlateKey));
        conceal(lease, cdIn(tilt));
    }
    SGRPlayerCoverRolesChanged();
    return sg_lease == lease ? lease : nil;
}

void SGRPlayerUpdateArtwork(SGRArtworkLease *lease, NSString *uri, NSString *uid, UIImage *discPrint) {
    if (!lease || lease != sg_lease) return;
    lease.disc.artwork = discPrint;
    lease.uri = uri;
    lease.uid = uid;
    for (UICollectionViewCell *cell in lease.pager.visibleCells)
        placeLease(lease, cell, objc_getAssociatedObject(cell, &kPageGeometry));
}

void SGRPlayerReleaseArtwork(SGRArtworkLease *lease) {
    if (!lease || lease != sg_lease || lease.releasing) return;
    lease.releasing = YES;
    [lease.plate removeFromSuperview];
    [lease.disc removeFromSuperview];
    for (UIView *view in lease.concealed) view.hidden = NO;
    sg_lease = nil;
    SGRPlayerCoverRolesChanged();
}

#pragma mark - the paused shrink

static void shadeCover(CALayer *layer, CGFloat scale, const SGRCoverSpring *spring) {
    BOOL paused = shrunk();
    CGFloat opacity = paused ? 0.12 : 0.45;
    CGFloat radius = (paused ? 8 : 24) / scale;
    CGSize offset = CGSizeMake(0, (paused ? 4 : 12) / scale);
    if (layer.shadowOpacity == (float)opacity && layer.shadowRadius == radius && CGSizeEqualToSize(layer.shadowOffset, offset)) return;
    CALayer *seen = layer.presentationLayer ?: layer;
    NSDictionary *from = @{@"shadowOpacity": @(seen.shadowOpacity), @"shadowRadius": @(seen.shadowRadius),
                           @"shadowOffset": [NSValue valueWithCGSize:seen.shadowOffset]};
    layer.shadowOpacity = opacity;
    layer.shadowRadius = radius;
    layer.shadowOffset = offset;
    for (NSString *key in from) {
        [layer removeAnimationForKey:key];
        if (!spring) continue;
        CASpringAnimation *follow = [CASpringAnimation animationWithKeyPath:key];
        follow.mass = spring->mass;
        follow.stiffness = spring->stiffness;
        follow.damping = spring->damping;
        follow.duration = follow.settlingDuration;
        follow.fromValue = from[key];
        [layer addAnimation:follow forKey:key];
    }
}

static void shapeCover(UIView *cover, SGRShadowPlate *plate) {
    CGFloat radius = SGRPlayerCoverRadius();
    if (SGCurrentVisualMode() && !cdIn(cover.superview)) {
        SGRModeFinishCover(cover);
        radius = cover.layer.cornerRadius;
    } else if (SGCurrentVisualMode()) SGRModeRemoveReflection(cover);
    cover.layer.cornerRadius = radius;
    if (plate.cornerRadius != radius) plate.cornerRadius = radius;
}

static __weak UIImageView *sg_columnCover;

static void applyColumnAppearance(CGFloat scale) {
    UIImageView *cover = sg_columnCover;
    UIView *thumb = cover.superview;
    if (!thumb) return;
    thumb.transform = CGAffineTransformMakeScale(scale, scale);
    thumb.alpha = restingAlpha();
    shapeCover(cover, SGRShadowPlateIn(thumb, NULL));
}

void SGRPlayerBindColumnCover(UIImageView *cover) {
    if (!cover) {
        // This same view will fly as the narrow player's thumbnail.
        UIView *thumb = sg_columnCover.superview;
        [thumb.layer removeAnimationForKey:@"transform"];
        [thumb.layer removeAnimationForKey:@"opacity"];
        thumb.transform = CGAffineTransformIdentity;
        thumb.alpha = 1;
        SGRShadowPlateIn(thumb, NULL).cornerRadius = SGRRadiusArtwork;
    }
    sg_columnCover = cover;
    if (cover) applyColumnAppearance(SGRPlayerCoverScale());
}

static void applyCoverAppearance(UIView *tilt, CGFloat scale, const SGRCoverSpring *spring) {
    scaleCover(tilt, scale);
    UIView *cover = coverIn(tilt);
    if (!cover) return;
    SGRShadowPlate *plate = SGRShadowPlateIn(tilt, &kPlateKey);
    shapeCover(cover, plate);
    // Spotify's image already has slightly rounded corners in its pixels.
    static const CGFloat kSquareCrop = 1.01;
    CATransform3D crop = cover.layer.cornerRadius ? CATransform3DIdentity : CATransform3DMakeScale(kSquareCrop, kSquareCrop, 1);
    if (!CATransform3DEqualToTransform(cover.layer.sublayerTransform, crop)) cover.layer.sublayerTransform = crop;
    shadeCover(plate.layer, scale, spring);
    CGFloat alpha = restingAlpha();
    setNativeAlpha(cover, alpha);
    setNativeAlpha(cdIn(tilt), alpha);
}

static void scaleEveryCover(BOOL animated) {
    if (!coverActive()) return;
    CGFloat scale = SGRPlayerCoverScale();
    const SGRCoverSpring *spring = animated && !SGRReduceMotion() ? (shrunk() ? &kShrink : &kGrow) : NULL;
    NSArray<UIView *> *tilts = sg_tilts.allObjects;
    void (^apply)(void) = ^{
        applyColumnAppearance(scale);
        for (UIView *tilt in tilts) applyCoverAppearance(tilt, scale, spring);
    };
    if (spring) {
        UISpringTimingParameters *timing = [[UISpringTimingParameters alloc] initWithMass:spring->mass stiffness:spring->stiffness
            damping:spring->damping initialVelocity:CGVectorMake(0, 0)];
        UIViewPropertyAnimator *animator = [[UIViewPropertyAnimator alloc] initWithDuration:0 timingParameters:timing];
        [animator addAnimations:apply];
        [animator startAnimation];
    } else if (animated) SGRAnimate(SGRMotionRespond, apply, nil);
    else apply();
}

void SGRPlayerRefreshCoverScale(void) {
    if (!coverActive()) return;
    // A report can precede the first cell or follow a native transform reset without
    // changing playback identity. Compare the model target, not the last reported flag.
    CGFloat scale = SGRPlayerCoverScale(), alpha = restingAlpha();
    UIView *thumb = sg_columnCover.superview;
    if (thumb && (thumb.transform.a != scale || thumb.alpha != alpha)) {
        scaleEveryCover(YES);
        return;
    }
    for (UIView *tilt in sg_tilts) {
        UIView *cover = coverIn(tilt);
        NSNumber *held = [sg_morphAlphas objectForKey:cover];
        if (cover && (cover.transform.a != scale || (held ? held.doubleValue : cover.alpha) != alpha)) {
            scaleEveryCover(YES);
            break;
        }
    }
}

#pragma mark - hold to play faster

// Holding either side of the cover plays at the chosen hold speed (Shared/Gestures/GestureHold.h) until the finger
// lifts, and the speed set before comes back. The middle third is left alone, and a hold that starts to move is a
// swipe to the next track. With the hold switched off the recognizer is disabled, so a press does nothing.
// It is a speed like the menu's, so with Pitch follows speed on (until switched off) it also plays higher, the way
// a record does. The native look's copy is in Native/Player/PlayerGestures.x.
static char kHoldKey, kBadgeGlassKey;

@interface SGRCoverHold : UILongPressGestureRecognizer
@end

@implementation SGRCoverHold {
    BOOL _holdingSpeed;
    UIView *_badge;
    UILabel *_badgeLabel;
    BOOL _badgeShown;
}

- (void)sgr_held {
    UIView *cover = self.view;
    if (cdIn(cover)) cover = coverIn(cover);
    if (self.state == UIGestureRecognizerStateBegan) {
        CGFloat x = [self locationInView:cover].x, third = cover.bounds.size.width / 3;
        if ((x > third && x < 2 * third) || !SGPlayerSpeedAllowed()) {
            self.enabled = NO;
            self.enabled = YES;   // cancels this hold
            return;
        }
        double speed = SGGestureHoldSpeed();
        _holdingSpeed = SGPlayerBeginSpeedHold(speed);
        if (!_holdingSpeed) return;
        SGPlayFeedback(SGFeedbackGrab);
        [self showBadge:YES on:cover];
        UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, SGGestureHoldAnnouncement(speed));
    } else if (self.state == UIGestureRecognizerStateEnded || self.state == UIGestureRecognizerStateCancelled
               || self.state == UIGestureRecognizerStateFailed) {
        if (_holdingSpeed) SGPlayerEndSpeedHold();
        _holdingSpeed = NO;
        [self showBadge:NO on:cover];
    }
}

// "2×" and a forward glyph on the Kit's glass capsule at the top of the cover while it is held. What fades
// is the glass's effect (SGRShowGlass), never an alpha over it; the capsule grows in from 0.9 with the Kit's
// press spring and goes with its exit, quicker than it came: the finger is already off the cover.
- (NSAttributedString *)badgeText {
    UIFont *font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    NSTextAttachment *arrows = [NSTextAttachment textAttachmentWithImage:[[UIImage systemImageNamed:@"forward.fill"
        withConfiguration:[UIImageSymbolConfiguration configurationWithFont:font]] imageWithTintColor:UIColor.whiteColor
        renderingMode:UIImageRenderingModeAlwaysOriginal]];
    NSMutableAttributedString *text = [[NSMutableAttributedString alloc]
        initWithString:[SGGestureHoldSpeedLabel(SGGestureHoldSpeed()) stringByAppendingString:@"  "]
        attributes:@{NSFontAttributeName: font, NSForegroundColorAttributeName: UIColor.whiteColor}];
    [text appendAttributedString:[NSAttributedString attributedStringWithAttachment:arrows]];
    return text;
}

- (void)showBadge:(BOOL)shown on:(UIView *)cover {
    if (shown && !_badge) {
        _badgeLabel = [UILabel new];
        _badgeLabel.textAlignment = NSTextAlignmentCenter;
        _badge = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 92, 34)];
        _badge.userInteractionEnabled = NO;
        _badgeLabel.frame = _badge.bounds;
        _badgeLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [_badge addSubview:_badgeLabel];
    }
    if (shown) _badgeLabel.attributedText = [self badgeText];   // the speed may have changed since the last hold
    if (!_badge) return;
    _badgeShown = shown;
    UIView *badge = _badge, *label = _badgeLabel;
    // Made again by the Kit if Reduce Transparency changed: then it is a solid fill, which fades by alpha.
    UIView *shape = SGRGlassCapsuleInside(badge, &kBadgeGlassKey, badge.bounds.size, NO);
    void (^state)(BOOL) = ^(BOOL on) {
        SGRShowGlass(shape, on);
        label.alpha = on ? 1 : 0;
    };
    if (shown) {
        if (badge.superview != cover) {
            badge.center = CGPointMake(CGRectGetMidX(cover.bounds), 30);
            state(NO);
            badge.transform = SGRReduceMotion() ? CGAffineTransformIdentity : CGAffineTransformMakeScale(0.9, 0.9);
            [cover addSubview:badge];
        }
        // A fade alone under Reduce Motion, where the Kit's spring would be no animation at all.
        SGRAnimate(SGRReduceMotion() ? SGRMotionFade : SGRMotionPress, ^{
            state(YES);
            badge.transform = CGAffineTransformIdentity;
        }, nil);
    } else {
        SGRAnimate(SGRMotionExit, ^{ state(NO); }, ^(BOOL finished) {
            if (finished && !self->_badgeShown) [badge removeFromSuperview];
        });
    }
}

@end

static void watchHold(UIView *tilt) {
    SGRCoverHold *existing = objc_getAssociatedObject(tilt, &kHoldKey);
    SGRCoverHold *hold = existing.view == tilt ? existing : nil;
    for (SGRCoverHold *attached in tilt.gestureRecognizers) {
        if (![attached isKindOfClass:SGRCoverHold.class]) continue;
        if (!hold) hold = attached;
        else if (attached != hold) [tilt removeGestureRecognizer:attached];
    }
    if (!hold) {
        hold = [[SGRCoverHold alloc] initWithTarget:nil action:nil];
        [hold addTarget:hold action:@selector(sgr_held)];
        hold.minimumPressDuration = 0.35;
        [tilt addGestureRecognizer:hold];
    }
    hold.enabled = SGGestureHoldEnabled();
    if (existing != hold) objc_setAssociatedObject(tilt, &kHoldKey, hold, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@interface SGRPlaceholderStyle : NSObject
@property(nonatomic) CGFloat cornerRadius;
@property(nonatomic, copy) CALayerCornerCurve cornerCurve;
@property(nonatomic) BOOL clipsToBounds;
@property(nonatomic) CGSize appliedSize;
@property(nonatomic) CGPoint appliedCenter;
@property(nonatomic) BOOL resized;
@end
@implementation SGRPlaceholderStyle
@end

static char kPlaceholderStyleKey;

// Where the cover of a player's tilt view stands in it, its paused shrink left out; CGRectNull for any other tilt view.
static CGRect coverPlaceIn(UIView *tilt) {
    UIView *cover = ([sg_tilts containsObject:tilt] || [sg_placeholderTilts containsObject:tilt]) ? coverIn(tilt) : nil;
    if (!cover) return CGRectNull;
    CGSize size = cover.bounds.size;
    return CGRectMake(cover.center.x - size.width / 2, cover.center.y - size.height / 2, size.width, size.height);
}

static void fillParts(UIView *holder) {
    for (UIView *part in holder.subviews)
        if (!CGRectEqualToRect(part.frame, holder.bounds)) part.frame = holder.bounds;
}

static BOOL fillsPlayerImage(UIView *tilt) {
    return tilt && (tilt == sg_reservedTilt || objc_getAssociatedObject(tilt, &kStripFillKey) || cdIn(tilt) ||
                    (tilt.traitCollection.userInterfaceIdiom == UIUserInterfaceIdiomPad &&
                     tilt.bounds.size.width >= kCoverMinWidth && [sg_tilts containsObject:tilt] && coverCellOf(tilt)));
}

static void retirePlaceholderTilt(UIView *tilt) {
    if (![sg_placeholderTilts containsObject:tilt]) return;
    [sg_placeholderTilts removeObject:tilt];
    if (sg_reservedTilt == tilt) {
        sg_reservedTilt = nil;
        sg_reservedSide = 0;
    }
    if ([settledHost isDescendantOfView:tilt]) {
        SGAlbumCoverBindHost(settledHost, nil, nil);
        settledHost = nil;
    }
    objc_setAssociatedObject(tilt, &kStripFillKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    followTilt(tilt, nil);
    UIView *plate = objc_getAssociatedObject(tilt, &kPlateKey);
    if (plate) {
        [plate removeFromSuperview];
        objc_setAssociatedObject(tilt, &kPlateKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    UIView *cover = coverIn(tilt);
    if (!cover) return;
    NSNumber *alpha = [sg_morphAlphas objectForKey:cover];
    if (alpha) {
        if (cover.alpha == 0) cover.alpha = alpha.doubleValue;
        [sg_morphAlphas removeObjectForKey:cover];
    }
    SGRPlaceholderStyle *saved = objc_getAssociatedObject(cover, &kPlaceholderStyleKey);
    if (saved) {
        if (saved.resized && CGSizeEqualToSize(cover.bounds.size, saved.appliedSize) &&
            !CGSizeEqualToSize(cover.bounds.size, tilt.bounds.size)) {
            cover.bounds = (CGRect){cover.bounds.origin, tilt.bounds.size};
        }
        if (saved.resized && imageProxyClass && saved.appliedSize.width >= 1 && saved.appliedSize.height >= 1) {
            for (UIView *proxy in cover.subviews) {
                if ([proxy isKindOfClass:imageProxyClass] && CGSizeEqualToSize(proxy.frame.size, saved.appliedSize) &&
                    !CGRectEqualToRect(proxy.frame, cover.bounds)) {
                    proxy.frame = cover.bounds;
                    fillParts(proxy);
                    for (UIView *image in proxy.subviews)
                        if ([image.accessibilityIdentifier isEqualToString:@"Encore.ImageView"]) fillParts(image);
                }
            }
        }
        if (CGPointEqualToPoint(cover.center, saved.appliedCenter)) {
            CGPoint center = CGPointMake(CGRectGetMidX(tilt.bounds), CGRectGetMidY(tilt.bounds));
            if (!CGPointEqualToPoint(cover.center, center)) cover.center = center;
        }
        cover.layer.cornerRadius = saved.cornerRadius;
        cover.layer.cornerCurve = saved.cornerCurve;
        cover.clipsToBounds = saved.clipsToBounds;
        objc_setAssociatedObject(cover, &kPlaceholderStyleKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

%hook _TtC35CreativeWorkCommons_CoverArtTiltKit16CoverArtTiltView
- (void)didAddSubview:(UIView *)view {
    %orig;
    UIView *tilt = (id)self;
    if (view == coverIn(tilt)) {
        [tilt setNeedsLayout];
        if ([sg_tilts containsObject:tilt]) SGRPlayerRefreshCoverSlot(view, nil);
    }
}
- (void)willRemoveSubview:(UIView *)view {
    SGRPlayerRefreshCoverSlot(view, view);
    %orig;
}
- (void)didMoveToSuperview {
    %orig;
    UIView *tilt = (id)self;
    if (tilt.superview) [tilt setNeedsLayout];
    if ([sg_tilts containsObject:tilt]) SGRPlayerRefreshCoverSlot(coverIn(tilt), nil);
}
// A cover laid out out of a window had no safe area to be lifted under.
- (void)didMoveToWindow {
    %orig;
    if (((UIView *)self).window) [(UIView *)self setNeedsLayout];
    else {
        if (sg_landedCover.superview.superview == (UIView *)self) [sg_landedCover removeFromSuperview];
        followTilt((UIView *)self, nil);
        if ([settledHost isDescendantOfView:(UIView *)self]) {
            SGAlbumCoverBindHost(settledHost, nil, nil);
            settledHost = nil;
        }
    }
}

// The cover's touches (the hold, Spotify's own) are where it is drawn, lifted above the tilt view's top, not under it.
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    CGRect place = coverPlaceIn((UIView *)self);
    if (CGRectIsNull(place)) return %orig;
    return CGRectContainsPoint(place, point);
}

// VoiceOver's cover is the tilt view's (its label is Spotify's): its frame, and with it the activation point at its
// middle, is the cover as drawn, lifted and shrunk.
- (CGRect)accessibilityFrame {
    UIView *tilt = (UIView *)self;
    UIView *cover = ([sg_tilts containsObject:tilt] || [sg_placeholderTilts containsObject:tilt]) ? coverIn(tilt) : nil;
    UIWindow *window = cover.window;
    // Through the window: converting from the cover itself handed back its bounds untouched (iOS 26.5 simulator).
    return window ? UIAccessibilityConvertFrameToScreenCoordinates([cover convertRect:cover.bounds toView:nil], window) : %orig;
}

- (void)layoutSubviews {
    UIView *tilt = (UIView *)self;
    %orig;
    // UIKit can finish a reused cell's only layout before activation. Binding pixels still waits for coverActive.
    UIView *cell = coverCellOf(tilt);
#if SG_CLOVER
    if (cell) SGRShaderCoverLaidOut(cell);
#endif
    UIView *placeholder = cell ? nil : eligiblePlaceholderOf(tilt);
    if (placeholder) cell = placeholder;
    SGRPlayerCoverCDView *cd = cdIn(tilt);
    BOOL excluded = tilt.bounds.size.width < kCoverMinWidth || !cell;
    if (excluded || placeholder) {
        if (SGCurrentVisualMode()) SGRModeRemoveReflection(coverIn(tilt));
        SGRPlayerRefreshCoverSlot(coverIn(tilt), coverIn(tilt));
    }
    if (cd && !sg_cdEnabled) {
        [cd removeFromSuperview];
        objc_setAssociatedObject(tilt, &kCDKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (excluded) {
            UIView *sleeve = coverIn(tilt);
            // Stopping the blend rechecks eligible covers synchronously.
            [sg_tilts removeObject:tilt];
            retirePlaceholderTilt(tilt);
            if (sg_lease && sg_lease.originalCover == sleeve) SGRPlayerMixStageLostCover();
            setNativeAlpha(sleeve, 1);
            sleeve.transform = CGAffineTransformIdentity;
            sleeve.bounds = (CGRect){sleeve.bounds.origin, tilt.bounds.size};
            sleeve.center = CGPointMake(CGRectGetMidX(tilt.bounds), CGRectGetMidY(tilt.bounds));
            [(UIView *)objc_getAssociatedObject(tilt, &kPlateKey) removeFromSuperview];
            followTilt(tilt, nil);
            return;
        }
    }
    if (excluded) {
        retirePlaceholderTilt(tilt);
        return;
    }
    UIView *cover = coverIn(tilt);
    if (!cover) return;
    SGRPlaceholderStyle *saved = nil;
    if (placeholder) {
        [sg_tilts removeObject:tilt];
        [sg_placeholderTilts addObject:tilt];
        saved = objc_getAssociatedObject(cover, &kPlaceholderStyleKey);
        if (!saved) {
            saved = [SGRPlaceholderStyle new];
            saved.cornerRadius = cover.layer.cornerRadius;
            saved.cornerCurve = cover.layer.cornerCurve;
            saved.clipsToBounds = cover.clipsToBounds;
            objc_setAssociatedObject(cover, &kPlaceholderStyleKey, saved, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    } else {
        [sg_placeholderTilts removeObject:tilt];
        [sg_tilts addObject:tilt];
        watchHold(tilt);
        SGRPlayerRefreshCoverSlot(cover, nil);
    }
    watchInsets(tilt.window);
    SGRCoverLiftWatch *watch = followTilt(tilt, cell.window && cell.traitCollection.userInterfaceIdiom == UIUserInterfaceIdiomPhone
                                               && cell.bounds.size.height > cell.bounds.size.width ? cell : nil);
    if (sg_coverKeptHidden && !sg_morphPager) sg_morphPager = coverPagerOf(showingTilt() ?: tilt);
    UIImageView *native = nativeHostIn(tilt);
    if (sg_landedCover.superview == cover && !needsOpeningPicture(tilt)) [sg_landedCover removeFromSuperview];
    if (native != settledHost) SGAlbumCoverBindHost(native, nil, nil);
    bindPlayerHost();
    // The cover fills the tilt view (01.txt:37), lifted to the Music app's top; bounds and center, unlike a frame, hold
    // under the scale.
    CGRect bounds = CGRectMake(0, 0, tilt.bounds.size.width, tilt.bounds.size.height);
    CGPoint middle = CGPointMake(CGRectGetMidX(tilt.bounds), CGRectGetMidY(tilt.bounds) - coverLift(tilt, cell));
    CGFloat side = sg_reservedTilt == tilt ? sg_reservedSide : 0;
    UIView *host = sg_emptyStripHost;
    BOOL stripFill = NO;
    CGRect normal = CGRectNull;
    if (!side && host && tilt.bounds.size.width < tilt.superview.bounds.size.width)
        normal = SGRPlayerNormalCover(host, tilt, fullCoverSide(host));
    // Watched whatever the strip: the preview coming or going moves the cover too (coverLift).
    if ([watch stripOnlyIn:tilt.superview] && !CGRectIsNull(normal)) {
        side = normal.size.width;
        stripFill = YES;
    }
    if (!!objc_getAssociatedObject(tilt, &kStripFillKey) != stripFill)
        objc_setAssociatedObject(tilt, &kStripFillKey, stripFill ? @YES : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (side > 0) {
        middle.y += (side - bounds.size.height) / 2;
        bounds.size = CGSizeMake(side, side);
    }
    if (sg_cdEnabled && !placeholder) {
        if (!cd) {
            cd = [SGRPlayerCoverCDView new];
            [tilt insertSubview:cd belowSubview:cover];
            objc_setAssociatedObject(tilt, &kCDKey, cd, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        CGRect slot = CGRectOffset(bounds, middle.x - bounds.size.width / 2, middle.y - bounds.size.height / 2);
        [cd placeBehindSleeve:cover inSlot:slot];
        followPrint(cd, native);
    } else {
        if (!CGSizeEqualToSize(cover.bounds.size, bounds.size)) cover.bounds = (CGRect){cover.bounds.origin, bounds.size};
        if (!CGPointEqualToPoint(cover.center, middle)) cover.center = middle;
    }
    // A cell pass can reset just the bitmap. Matching outer frames do not
    // imply its descendants were laid out. Size all three in this transaction.
    for (UIView *proxy in cover.subviews) {
        if (placeholder && ![proxy isKindOfClass:imageProxyClass]) continue;
        if (!fillsPlayerImage(tilt)) {
            // The ordinary issue #21 layout: only re-place a proxy whose own frame is stale.
            if (!CGRectEqualToRect(proxy.frame, cover.bounds)) { proxy.bounds = proxy.bounds; proxy.center = proxy.center; }
            continue;
        }
        if (![proxy isKindOfClass:imageProxyClass]) continue;
        if (!CGRectEqualToRect(proxy.frame, cover.bounds)) proxy.frame = cover.bounds;
        fillParts(proxy);
        for (UIView *image in proxy.subviews)
            if ([image.accessibilityIdentifier isEqualToString:@"Encore.ImageView"]) fillParts(image);
    }
    SGRPlayerMotionCoverLaidOut(); // The square clip reads the final cover bounds.

    cover.layer.cornerCurve = kCACornerCurveContinuous;
    cover.clipsToBounds = YES;
    SGRShadowPlate *plate = SGRShadowPlateIn(tilt, &kPlateKey);
    plate.bounds = cover.bounds;
    plate.center = cover.center;
    if (sg_coverKeptHidden) [UIView performWithoutAnimation:^{ concealMorphTilt(tilt); }];
    // Spotify owns the placeholder's transform and gestures through the switch to video.
    if (placeholder) {
        cover.layer.cornerRadius = SGRRadiusArtwork;
        saved.appliedSize = cover.bounds.size;
        saved.appliedCenter = cover.center;
        saved.resized = side > 0;
        return;
    }
    // The same value an animation in flight is heading to, so a layout pass never cuts one short.
    applyCoverAppearance(tilt, SGRPlayerCoverScale(), NULL);
    SGRPageGeometry *geometry = objc_getAssociatedObject(cell, &kPageGeometry);
    if (!geometry) {
        geometry = [SGRPageGeometry new];
        objc_setAssociatedObject(cell, &kPageGeometry, geometry, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    geometry.cover = cover;
    geometry.localRect = [cover convertRect:cover.bounds toView:cell];
    if (sg_lease && [tilt isDescendantOfView:sg_lease.pager]) {
        conceal(sg_lease, cover);
        conceal(sg_lease, plate);
        conceal(sg_lease, cd);
        placeLease(sg_lease, (id)cell, geometry);
    }
    SGRPlayerMixCoverLaidOut();

    static dispatch_once_t once;
    dispatch_once(&once, ^{ SGLog(@"redesign player: cover %@ rounded %.0f with a shadow plate, scale %.2f", NSStringFromClass(cover.class), SGRPlayerCoverRadius(), SGRPlayerCoverScale()); });
}
%end

// The lifted cover's top stands above the views holding its tilt view, where hit testing never reaches the tilt view: a
// touch there that would land on one of those holders is the tilt view's, as anywhere else on the cover.
%hook _TtC28NowPlaying_ContentLayersImpl16CoverArtCellImpl
- (void)setCurrentTrack:(SPTPlayerTrack *)track {
    clearReceipt(self);
    SGRCoverConfiguration *config = [SGRCoverConfiguration new];
    config.uri = SGURIString(track.URI);
    config.uid = SGTrackUID(track);
    config.coverURLs = SGRPlayerNativeCoverURLs(track);
    objc_setAssociatedObject(self, &kConfiguration, config, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    %orig;
    if (coverActive() && ((UIView *)self).window && centeredCell((id)self, coverPagerOf((id)self))) bindPlayerHost();
    SGRPlayerMixCoverLaidOut();
}
- (void)prepareForReuse {
    clearReceipt(self);
    objc_setAssociatedObject(self, &kConfiguration, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    %orig;
    SGRPlayerMixCoverLaidOut();
}
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = %orig;
    UIView *cell = (UIView *)self;
    if (!hit) return nil;
    for (UIView *tilt in sg_tilts) {
        if (tilt != hit && [tilt isDescendantOfView:hit] && [tilt isDescendantOfView:cell] && SGShownUnder(tilt, cell)
            && [tilt pointInside:[cell convertPoint:point toView:tilt] withEvent:event]) {
            return tilt;
        }
    }
    return hit;
}
%end

// The cover's image (ImageViewProxy > Encore.ImageView) keeps the size Spotify gave it for a cell with the preview,
// 317 in a 345 box on a track with lyrics, at the box's top left: the image sat off center with a blank band right
// and under it (issue #21). In the player's cover it fills the box the cover now is, whatever size it is given.
// Auto Layout places it through its bounds and center, a frame set by hand through its frame.
static UIView *coverOfImage(UIView *image) {
    UIView *box = image.superview;
    if (!box || coverIn(box.superview) != box) return nil;
    UIView *placeholder = placeholderCoverCellOf(box.superview);
    return !placeholder || placeholderLayoutEligible(placeholder) ? box : nil;
}

%group SGRImageProxyHooks
%hook SGRImageProxy
- (void)willMoveToSuperview:(UIView *)parent {
    UIView *proxy = (id)self;
    if (parent != proxy.superview) SGRPlayerRefreshCoverSlot(SGRPlayerEncoreSlot(proxy, NULL), proxy);
    %orig;
}
- (void)didMoveToSuperview {
    %orig;
    UIView *slot = SGRPlayerEncoreSlot((id)self, NULL);
    [slot.superview setNeedsLayout];
    SGRPlayerRefreshCoverSlot(slot, nil);
}
- (void)setFrame:(CGRect)frame {
    UIView *box = coverOfImage((UIView *)self);
    %orig(box ? box.bounds : frame);
}
- (void)setBounds:(CGRect)bounds {
    UIView *box = coverOfImage((UIView *)self);
    %orig(box ? (CGRect){bounds.origin, box.bounds.size} : bounds);
}
- (void)setCenter:(CGPoint)center {
    UIView *box = coverOfImage((UIView *)self);
    %orig(box ? CGPointMake(CGRectGetMidX(box.bounds), CGRectGetMidY(box.bounds)) : center);
}
// What it holds keeps its own 317 unless it is laid out to this view's size again: the Encore image view here,
// and the image and placeholder in that (below).
- (void)layoutSubviews {
    %orig;
    UIView *proxy = (UIView *)self;
    if (!coverOfImage(proxy)) return;
    fillParts(proxy);
}
%end
%end

UIView *SGRPlayerEncoreSlot(UIView *proxy, BOOL *ordinary) {
    UIView *slot = [proxy isKindOfClass:imageProxyClass] ? coverOfImage(proxy) : nil;
    if (ordinary) {
        UIView *tilt = slot.superview;
        *ordinary = slot && [sg_tilts containsObject:tilt] && tilt.bounds.size.width >= kCoverMinWidth &&
            coverCellOf(tilt) && !sg_cdEnabled && !(sg_lease && [tilt isDescendantOfView:sg_lease.pager]) && !SGRPlayerMotionOwnsSlot(slot);
    }
    return slot;
}

void SGRPlayerCoverRolesChanged(void) {
    if (sg_landedCover && !needsOpeningPicture(sg_landedCover.superview.superview)) [sg_landedCover removeFromSuperview];
    for (UIView *tilt in sg_tilts) SGRPlayerRefreshCoverSlot(coverIn(tilt), nil);
}


@interface SGRPlayerArtworkWatcher : NSObject <SGPlayerStateObserver>
@end

// Encore may reset both the holder and the bitmap after the proxy's layout.
static UIView *playerImageProxy(UIView *holder) {
    UIView *proxy = holder.superview;
    if (![proxy isKindOfClass:imageProxyClass]) return nil;
    return fillsPlayerImage(proxy.superview.superview) && coverOfImage(proxy) ? proxy : nil;
}

static UIView *playerImageHolder(UIView *part) {
    UIView *holder = part.superview;
    static Class encore;
    if (!encore) encore = NSClassFromString(@"_TtCE15Encore_MediaKitO16EncoreFoundation6Encore9ImageView");
    return [holder isKindOfClass:encore] && playerImageProxy(holder) ? holder : nil;
}

static void checkSlotSelection(UIView *parent) {
    SGRMixPage *page = objc_getAssociatedObject(parent, &kReceipt);
    if (page && SGRPlayerSlotBitmap(page.cover) != page.bitmap && objc_getAssociatedObject(page.cell, &kReceipt) == page)
        clearReceipt(page.cell);
}

%hook UIView
- (void)didAddSubview:(UIView *)child {
    checkSlotSelection(self);
    %orig;
}
- (void)exchangeSubviewAtIndex:(NSInteger)first withSubviewAtIndex:(NSInteger)second {
    %orig;
    checkSlotSelection(self);
}
- (void)bringSubviewToFront:(UIView *)view {
    %orig;
    checkSlotSelection(self);
}
- (void)sendSubviewToBack:(UIView *)view {
    %orig;
    checkSlotSelection(self);
}
- (void)addSubview:(UIView *)view {
    %orig;
    checkSlotSelection(self);
}
- (void)insertSubview:(UIView *)view atIndex:(NSInteger)index {
    %orig;
    checkSlotSelection(self);
}
- (void)insertSubview:(UIView *)view aboveSubview:(UIView *)sibling {
    %orig;
    checkSlotSelection(self);
}
- (void)insertSubview:(UIView *)view belowSubview:(UIView *)sibling {
    %orig;
    checkSlotSelection(self);
}
- (void)willMoveToSuperview:(UIView *)parent {
    UIView *view = (id)self;
    if (view.superview && view.superview != parent) {
        SGRMixPage *page = objc_getAssociatedObject(view, &kReceipt);
        if (page && objc_getAssociatedObject(page.cell, &kReceipt) == page) clearReceipt(page.cell);
    }
    %orig;
}
%end

%hook UIImageView
- (void)setImage:(UIImage *)image {
    SGRMixPage *receipt = NSThread.isMainThread ? imageWrite(self, image) : nil;
    if (!NSThread.isMainThread) objc_setAssociatedObject(self, &kReceipt, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    %orig;
    if (receipt && objc_getAssociatedObject(receipt.cell, &kReceipt) == receipt) {
        if (self.image == image) {
            receipt.image = image;
            publishReceipt(receipt);
        } else clearReceipt(receipt.cell);
        SGRPlayerMixCoverLaidOut();
    }
    if (NSThread.isMainThread && coverActive()) SGRPlayerCoverSourceDelivered(self);
    if (NSThread.isMainThread && sg_landedCover && image.CGImage && self == nativeHostIn(sg_landedCover.superview.superview))
        [sg_landedCover removeFromSuperview];
    if (NSThread.isMainThread && self == settledHost) bindPlayerHost();
    if (!sg_cdEnabled) return;
    if (NSThread.isMainThread) syncPrint([sg_prints objectForKey:self], self);
    else {
        __weak UIImageView *source = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            UIImageView *host = source;
            if (host) syncPrint([sg_prints objectForKey:host], host);
        });
    }
}
- (void)setFrame:(CGRect)frame {
    UIView *holder = playerImageHolder(self);
    %orig(holder ? holder.bounds : frame);
}
- (void)setBounds:(CGRect)bounds {
    UIView *holder = playerImageHolder(self);
    %orig(holder ? (CGRect){bounds.origin, holder.bounds.size} : bounds);
}
- (void)setCenter:(CGPoint)center {
    UIView *holder = playerImageHolder(self);
    %orig(holder ? CGPointMake(CGRectGetMidX(holder.bounds), CGRectGetMidY(holder.bounds)) : center);
}
%end

@implementation SGRPlayerArtworkWatcher {
    SPTPlayerTrack *_track;
}

- (void)playerStateDidReport:(SPTPlayerState *)state {
    if (!coverActive()) return;
    bindPlayerHost();
    SGRPlayerRefreshCoverSpin();
    SGRPlayerRefreshCoverScale();
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    NSString *uri = SGURIString(state.track.URI);
    if (![uri isEqual:SGURIString(_track.URI)]) {
        [sg_landedCover removeFromSuperview];
        BOOL interrupted = trackChange.oldCover != nil;
        cancelEntry();
        UIScrollView *pager = coverPagerOf(settledHost);
        if ([coverSwipe settlingOtherThan:state.track]) [coverSwipe cancel];
        if (_track && uri && !coverSwipe && coverActive() && !sg_lease && !sg_coverKeptHidden && !SGRPlayerIsTransitioning() &&
            SGRPlayerTrackMetadata().window && !SGRPlayerPagerMoving(pager)) {
            if (!SGEnabled(SGRKeyPlayerTrackDepth)) pendingTrackMotion = uri;
            else if (!interrupted && playerDepth(pager)) beginTrackChange(pager, _track, state);
        }
    }
    _track = state.track;
    [self playerStateDidReport:state];
}

@end

static SGRPlayerArtworkWatcher *sg_artworkWatcher;

void SGRPlayerCoverLookChanged(void) {
    if (!coverActive()) { sg_styleDeferred = YES; return; }
    scaleEveryCover(YES);
    for (UIView *tilt in sg_tilts) [tilt setNeedsLayout];
    SGRPlayerLandscapeCoverStyleChanged();
}

%ctor {
    if (!SGRedesignedUI()) return;
    imageProxyClass = SGFileprivateViewClass("_TtC22NowPlaying_ElementsKitP33_1D6A1393FEB35D7207F503DA17E7748E14ImageViewProxy", UIView.class);
    if (imageProxyClass) %init(SGRImageProxyHooks, SGRImageProxy = imageProxyClass);
    %init;
    sg_tilts = [NSHashTable weakObjectsHashTable];
    sg_placeholderTilts = [NSHashTable weakObjectsHashTable];
    sg_covers = [NSMapTable weakToWeakObjectsMapTable];
    sg_artworkWatcher = [SGRPlayerArtworkWatcher new];
    for (NSNotificationName name in @[UIAccessibilityReduceMotionStatusDidChangeNotification, SGOptimizedModeDidChange])
    [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil
        usingBlock:^(NSNotification *note) {
            dispatch_async(dispatch_get_main_queue(), ^{ scaleEveryCover(YES); });
        }];
    for (NSString *name in @[UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification, SGRNowPlayingArtworkWillResumeNotification, UIApplicationDidBecomeActiveNotification])
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            BOOL foregrounding = [note.name isEqual:SGRNowPlayingArtworkWillResumeNotification];
            BOOL active = [note.name isEqual:UIApplicationDidBecomeActiveNotification];
            sg_artworkForegrounding = foregrounding && sg_artworkInactive;
            if (!foregrounding && !active) {
                SGRPlayerCancelTrackMotion();
                sg_artworkInactive = YES;
                return;
            }
            if (active) sg_artworkInactive = NO;
            if (sg_styleDeferred) SGRPlayerCoverStyleChanged();
            // A pre-activation layout may have used the window's provisional safe area.
            for (UIView *tilt in playerTilts()) {
                [tilt setNeedsLayout];
                if (tilt.window) [tilt layoutIfNeeded];
            }
            if (foregrounding) {
                bindPlayerHost();
                scaleEveryCover(NO);
            } else {
                [sg_artworkWatcher playerStateDidChange:SGPlayerState()];
            }
        }];
    SGRPlayerCoverStyleChanged();
    SGAddPlayerStateObserver(sg_artworkWatcher);
    SGRequireClasses(@[
        @"_TtC35CreativeWorkCommons_CoverArtTiltKit16CoverArtTiltView",
        @"_TtC28NowPlaying_ContentLayersImpl16CoverArtCellImpl",
    ]);
}
