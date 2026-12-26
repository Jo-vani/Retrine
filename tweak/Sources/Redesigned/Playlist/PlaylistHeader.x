// Playlist redesign: the header the Music app gives a playlist (iOS 26.4). The cover runs full bleed across
// the top of the page and dissolves into the page's color; the title, the creator and the length are centered
// on the bottom of that dissolve; under them one row -- shuffle, a white Play capsule, and save (someone
// else's playlist) or download (one's own, Liked Songs) -- and the description last.
//
// Tree (trees/clean/playlist/01.txt:640-869). Spotify's header is id=PL.Header, and at rest its
// HeaderContentLayout starts at the very top of the page. It holds exactly two things:
//
//     Components.Header.UI.ArtworkImage   a ShadowContainer, the cover square, centered at {80, 68} 243x243
//     the block                           a plain UIView at {0, 327} 386x178: a column of title, description,
//                                         creator row and length, and under it the action row
//
// A mix Spotify makes (Indie Rock Mix, Discover Weekly) is laid out the same way but draws its cover
// differently: there is no artwork square, and in its place a HeaderFullbleedCentralView holds the picture
// full bleed with Spotify's own big title over the bottom of it (trees/continuous/4.txt:1066). So the cover
// is whichever of the two the layout has, and the block is the one thing that is neither.
//
// Nothing is measured from what the header shows: -[SPTFreeTierPlaylistEncoreHeaderViewController update]
// counts a stored fullHeaderHeight and pins headerViewHeightConstraint to it. So the redesign changes no
// height: the cover's square is where the full bleed picture goes, and the block keeps its place, its size
// and its fading as the header collapses.
//
// What is in the block is the redesign's own (the Kit's SGRHeaderInfo), not Spotify's rearranged. Moving Spotify's
// column and controls meant answering every layout pass of theirs -- stacks re-arranging, Auto Layout putting
// frames back, buttons flashing where Spotify wanted them -- so Spotify's contents of the block are concealed
// whole and one view of the redesign's own is drawn in their place, which nothing of Spotify's lays out. It
// reads what it shows from the page's view model (FTPViewModelImplementation: the name, the description,
// whose playlist it is; device 2026-09-18) and from Spotify's concealed labels where the model has no getter
// (the creator, and the length line, already in the app's language). Its buttons draw Spotify's glyphs and
// fire Spotify's own concealed controls, so every action, state and language stays Spotify's.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRModeFinish.h"
#import "Redesigned/Kit/SGRKit.h"
#import "PlaylistFocus.h"
#import "Redesigned/NowPlayingBar/NowPlayingBar.h"
#import "Redesigned/Kit/SGRDiscView.h"
#import "Shared/ContextMenu/MenuLayout.h"
#import "Redesigned/ContextMenu/PageURI.h"
#import "Shared/AlbumQueue/AlbumQueue.h"
#import "Redesigned/Kit/SGRCoverViewer.h"
#import "Redesigned/Kit/SGRHeroVeil.h"
#import "Redesigned/Kit/SGRHeaderClip.h"
#import "Redesigned/Kit/SGRMotionBudget.h"
#import "Redesigned/Theme/SGRTheme.h"
#import "Redesigned/Player/Player.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/AnimatedArtwork/SGMotionClip.h"
#import "PlaylistCover.h"
#import "Playlist.h"
#import "Redesigned/Library/SGRLikedArtwork.h"
#import "Redesigned/Album/SGRCoverBeside.h"
#import "Redesigned/Album/SGREditorial.h"
#import <objc/message.h>

// A header whose cover square is smaller than this is one mid collapse or mid load, not one to measure
// the hero from.
static const CGFloat kMinHero = 120, kSquareFadeEnd = 90;

// Whether a tap on the picture opens the cover full screen (SGRKeyPlaylistCoverViewer), read at launch.
static BOOL sg_coverViewer;

static char kCoverKey, kMetaKey, kPlayKey, kLayoutKey, kToolbarKey, kScrimKey, kBarScrimKey;
static char kShuffleKey, kAddKey, kInfoKey, kBlockHeightKey, kBlockWatchedKey;
static char kHeroKey, kHeroHeightKey, kRestPlaneKey, kRowKey, kRowWatchedKey, kMoreKey, kCreatorKey, kPinnedMoreKey, kSortKey, kTitleKey;
static char kLiftKey, kListKey, kListContext;

#pragma mark - finding things

// The page the header is on: FTPViewController's own view -- or, for the songs the user liked by one artist,
// CollectionArtistViewController's, the same header kit with no cover -- which holds the field, the list and the
// header and does not scroll. Walked from the header rather than taken off sgr_playlistRoot, so a playlist under
// another one on the stack pins its own ⋯ and not the one on top.
UIView *SGRPlaylistPageOf(UIView *view) {
    for (UIResponder *r = view; r; r = r.nextResponder) {
        if (![r isKindOfClass:UIViewController.class]) continue;
        // The page of the songs liked by one artist is the cover-less case of the same header kit.
        if (SGClassNamed(r.class, @"FTPViewController") || SGClassEndsWith(r.class, @"CollectionArtistViewController")) return ((UIViewController *)r).viewIfLoaded;
    }
    return nil;
}

UIViewController *SGRPlaylistHeaderOf(UIView *view) {
    for (UIResponder *r = view; r; r = r.nextResponder) {
        if (![r isKindOfClass:UIViewController.class]) continue;
        return SGClassNamed(r.class, @"FreeTierPlaylist") || SGClassEndsWith(r.class, @"CollectionArtistHeaderViewController") ? (UIViewController *)r : nil;
    }
    return nil;
}

static UIView *firstOfClass(UIView *root, Class wanted) {
    return SGFirstView(root, ^BOOL(UIView *v) {
        return [v isKindOfClass:wanted];
    });
}

// The bar is a sibling of the page. Bind its navigation item to the playlist or artist collection child, not to
// whichever playlist happens to be foremost during a transition.
static Class sg_barPlayContent;
static char kBarPlayKey;

@interface SGRPlaylistBarPlay : NSObject
@property (nonatomic, weak) UIViewController *page;
@end
@implementation SGRPlaylistBarPlay
@end

static UINavigationItem *playlistItem(UIViewController *controller) {
    while (controller.parentViewController && ![controller.parentViewController isKindOfClass:UINavigationController.class])
        controller = controller.parentViewController;
    return controller.navigationItem;
}

static BOOL ownsPlaylistItem(UINavigationItem *item) {
    SGRPlaylistBarPlay *binding = objc_getAssociatedObject(item, &kBarPlayKey);
    return binding && playlistItem(binding.page) == item;
}

static void concealBarPlay(NSArray<UIBarButtonItem *> *buttons) {
    for (UIBarButtonItem *button in buttons) {
        UIView *custom = button.customView;
        if (!firstOfClass(custom, sg_barPlayContent)) continue;
        if (!button.hidden) button.hidden = YES;
        SGRConcealView(custom);
    }
}

static void bindBarPlay(UIView *page) {
    UIViewController *owner = (UIViewController *)page.nextResponder;
    if (!sg_barPlayContent || ![owner isKindOfClass:UIViewController.class]) return;
    UINavigationItem *item = playlistItem(owner);
    SGRPlaylistBarPlay *binding = objc_getAssociatedObject(item, &kBarPlayKey);
    if (!binding) {
        binding = [SGRPlaylistBarPlay new];
        objc_setAssociatedObject(item, &kBarPlayKey, binding, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    binding.page = owner;
    concealBarPlay(item.rightBarButtonItems);
}

// Animated insertion need not notify KVO or lay out a reused Play again. Hide the
// item before UIKit builds its glass platter, not just the contents of the platter.
%hook UINavigationItem
- (void)setRightBarButtonItems:(NSArray<UIBarButtonItem *> *)items animated:(BOOL)animated {
    if (items.count && ownsPlaylistItem(self)) concealBarPlay(items);
    %orig;
}
%end

#pragma mark - the cover, full bleed

@interface SGRPlaylistBesideCover : NSObject
@property (nonatomic, weak, readonly) UIView *cover;
- (instancetype)initWithCover:(UIView *)cover;
- (void)restore;
@end

@class SGRPlaylistDescription;
@interface SGRPlaylistHeaderInfo : SGRHeaderInfo
@property(nonatomic, copy) NSString *rawDescription;
@property(nonatomic, copy) NSString *plainDescription;
@property(nonatomic, copy) NSString *playlistURI;
@property(nonatomic, weak) UILabel *descriptionLabel;
@property(nonatomic, strong) SGRPlaylistDescription *descriptionTarget;
@property(nonatomic) BOOL playlistCard;
@property(nonatomic, weak) CALayer *likedBadge;
@end

// The picture across the top of the page, a scrim over its top for the status bar, and its bottom masked
// away so the field shows through whatever color it is at that height: pulled down, the hero ends where
// the field is already fading to black, and a fade to the field's flat color showed as an edge.
//
// A tap on the picture, above where the title starts, opens the cover full screen (Kit/SGRCoverViewer.h), as on
// an album (Album/AlbumHeader.x). The hero is drawn on the plane under Spotify's header layout, which takes the
// touches over it, so the tap is the layout's and the hero only says which touches are the picture's: inside it,
// above the title, and on none of Spotify's controls or the block's buttons. A drag still scrolls the page.
@interface SGRPlaylistHero : UIView <UIGestureRecognizerDelegate>
@property(nonatomic, weak) SGRPlaylistHeaderInfo *info;
@property (nonatomic, readonly) BOOL squareOnly;
@property (nonatomic, copy) NSString *playlistURI;
@property(nonatomic, weak) UIScrollView *list;
@property (nonatomic, readonly) UIImageView *picture;
// The cover in Spotify's artwork view, and every cover it puts there afterward: the hero keeps itself
// right, rather than being handed a picture on each of the header's passes and staying empty between them.
- (void)followCover:(UIImageView *)source;
// The tap that opens the cover goes on `layout`, the header's content layout over the hero. The same layout
// again is a no-op; nothing while the switch is off.
- (void)openFrom:(UIView *)layout;
- (void)sgr_pinTopScrim;
- (void)bindContainer:(UIView *)container requestedCard:(BOOL)card playlistURI:(NSString *)uri;
@property (nonatomic) CGFloat restHeight;
@property (nonatomic) BOOL drawn, drawnSquare;
@property (nonatomic, weak) UIView *findHolder;
- (void)placeDrawn;
- (void)takeImage:(UIImage *)image;
@property (nonatomic, readonly) CGFloat dissolveHeight;
@property (nonatomic) CGRect besideFrame;
@property (nonatomic) SGRPageStyle pageStyle;
// The scroll veil over the picture (Kit/SGRHeroVeil.h); nil while it is off. The plane already stretches the hero
// with a pull, so the veil adds no zoom. Over Spotify's own square (squareOnly) it blurs and dims that square's
// picture, and moves nothing.
@property (nonatomic, readonly) SGRHeroVeil *veil;
// The page's color (SGRPlaylistFieldColor), which the status bar's scrim, the title's and the veil are drawn in.
@property (nonatomic, copy) UIColor *fieldColor;
@end

static void applyHeader(UIView *layout);

@implementation SGRPlaylistHero {
    __weak UIView *_layoutOwner;
    SGRPageStyle _style;
    SGRMotionMode _mode;
    BOOL _motion;
    CAGradientLayer *_scrim, *_titleShade, *_dissolve;
    __weak UIImageView *_cover;
    CGFloat _coverWidth;
    CGSize _coverPageSize;
    BOOL _needsField;
    UIView *_surface;
    SGRDiscView *_disc;
    SGRPlaylistDisc _discLook;
    BOOL _discOn;
    __weak UIView *_container;
    SGRPlaylistBesideCover *_concealed;
    BOOL _requestedCard;
    UITapGestureRecognizer *_tap;
    UILongPressGestureRecognizer *_hold;
    SGRHeaderClip *_clip;
    SGRHeaderPage *_page;
    NSHashTable *_scrolls;
    UIImage *_poster;
    BOOL _inactive;
}

@synthesize squareOnly = _squareOnly;
- (BOOL)squareOnly { return _squareOnly || _drawnSquare || _pageStyle || _discOn; }

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = !sg_coverViewer;
    self.accessibilityTraits = UIAccessibilityTraitButton | UIAccessibilityTraitImage;
    self.accessibilityLabel = SGL(@"settings.playlist.cover_viewer.cover", @"Playlist cover");
    self.clipsToBounds = YES;

    _surface = [[UIView alloc] initWithFrame:self.bounds];
    _surface.userInteractionEnabled = NO;
    [self addSubview:_surface];
    _picture = [[UIImageView alloc] initWithFrame:_surface.bounds];
    _picture.contentMode = UIViewContentModeScaleAspectFill;
    _picture.clipsToBounds = YES;
    [_surface addSubview:_picture];

    // Above the picture's own layer whatever else is added to the view later.
    _scrim = [CAGradientLayer layer];
    _scrim.zPosition = 1;
    [self.layer addSublayer:_scrim];
    _titleShade = [CAGradientLayer layer];
    _titleShade.zPosition = 2;
    [self.layer addSublayer:_titleShade];

    _dissolve = [CAGradientLayer layer];
    self.layer.mask = _dissolve;
    if (SGRHeroScrollVeilOn()) {
        _veil = [[SGRHeroVeil alloc] initWithHero:self];
        _veil.art = @[_picture.layer];
        _veil.stretchesItself = YES;
    }
    self.fieldColor = SGRNeutralField();
    // Play and the hero can both be laid out before the palette arrives.
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(sgr_fieldColorDidChange:)
                                               name:SGRFieldColorDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(setNeedsLayout) name:SGPageThemeDidChange object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(sgr_coverChanged:) name:SGRPlaylistCoverChanged object:nil];
    _style = SGRPageStyleFor(SGRKeyPlaylistHeaderStyle);
    _mode = SGRMotionPreference();
    _motion = SGEnabled(SGRKeyPlaylistMotion);
    return self;
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center removeObserver:self name:NSUserDefaultsDidChangeNotification object:nil];
    if (!self.window) return;
    [center addObserver:self selector:@selector(sgr_preferences:) name:NSUserDefaultsDidChangeNotification object:nil];
    [self sgr_preferences:nil];
}

- (void)sgr_preferences:(NSNotification *)note {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!self.window) return;
        SGPrefsChanged();
        SGRPageStyle style = SGRPageStyleFor(SGRKeyPlaylistHeaderStyle);
        SGRMotionMode mode = SGRMotionPreference();
        BOOL motion = SGEnabled(SGRKeyPlaylistMotion);
        SGRPlaylistDisc look = SGInt(SGRKeyPlaylistDisc, SGRPlaylistDiscOff);
        if (style == self->_style && mode == self->_mode && motion == self->_motion && look == self->_discLook) return;
        self->_style = style;
        self->_mode = mode;
        self->_motion = motion;
        if (self->_layoutOwner) applyHeader(self->_layoutOwner);
    });
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    // The layout outlives the hero it was given; its tap must not call one that is gone.
    [_tap.view removeGestureRecognizer:_tap];
    [_hold.view removeGestureRecognizer:_hold];
    [_list removeObserver:self forKeyPath:@"contentOffset" context:&kListContext];
    SGRBindViewportScrolls(nil, _scrolls, self, &_scrolls);
    [_clip invalidate];
}

- (void)setList:(UIScrollView *)list {
    if (_list == list) return;
    [_list removeObserver:self forKeyPath:@"contentOffset" context:&kListContext];
    _list = list;
    [list addObserver:self forKeyPath:@"contentOffset" options:0 context:&kListContext];
}

- (void)observeValueForKeyPath:(NSString *)key ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &kListContext) {
        if (_drawn) [self placeDrawn];
        if (_squareOnly) [self sgr_fadeSquare];
        if (_discOn) [_disc turnForScroll:_list.contentOffset.y + _list.adjustedContentInset.top];
        [self sgr_pinTopScrim];
    }
    if (context == &_scrolls || context == &kListContext) [self sgr_refreshMotion];
    else [super observeValueForKeyPath:key ofObject:object change:change context:context];
}

// The header's pass can run a step behind the scroll. A drawn cover follows the list directly,
// including the artist page whose header doesn't lay out on every step.
- (void)placeDrawn {
    static const CGFloat kSquareFindClear = 28, kSquareShrink = 0.42 / 250;
    static const CGFloat kDrawnFadeStart = 24, kDrawnFadeEnd = 167;
    CGFloat bar = _findHolder.bounds.size.height;
    CGFloat scrolled = _list ? _list.contentOffset.y + _list.adjustedContentInset.top - bar : 0;
    CGRect across = SGRCoverAcross(self.superview), room = SGRHeaderRoom(self.superview);
    CGFloat width = room.size.width, pull = MAX(0, -scrolled);
    if (bar > 0) {
        CGFloat alpha = round(MIN(1, pull / bar) * 50) / 50;
        if (_findHolder.alpha != alpha) _findHolder.alpha = alpha;
    }
    if (_pageStyle) {
        self.alpha = MIN(1, MAX(0, (kDrawnFadeEnd - scrolled) / (kDrawnFadeEnd - kDrawnFadeStart)));
        return;
    }
    if (!CGRectIsEmpty(_besideFrame)) return;
    CGFloat top = SGRSquareCoverTop(width);
    CGFloat cleared = bar > 0 ? MAX(0, kSquareFindClear - (top - 68)) * MIN(1, pull / bar) : 0;
    CGFloat start = _drawnSquare ? 0 : kDrawnFadeStart, end = _drawnSquare ? kSquareFadeEnd : kDrawnFadeEnd;
    scrolled = MAX(0, MIN(end, scrolled));
    CGFloat alpha = MIN(1, (end - scrolled) / (end - start));
    CGFloat side = SGRSquareCoverSide(width) * (1 - scrolled * kSquareShrink) - cleared;
    CGRect frame = _drawnSquare ? CGRectMake(CGRectGetMidX(room) - side / 2, top + pull + cleared, side, side)
                                : CGRectMake(across.origin.x, -scrolled, across.size.width, _restHeight + pull);
    if (self.alpha != alpha) self.alpha = alpha;
    if (!CGRectEqualToRect(self.frame, frame)) self.frame = frame;
}

- (void)sgr_pinTopScrim {
    SGRHeroPinTopScrim(_scrim, self);
}

- (void)sgr_refreshMotion {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self sgr_refreshMotion]; });
        return;
    }
    if (!_clip) return;
    UIWindow *window = self.window;
    BOOL active = window && !_inactive && UIApplication.sharedApplication.applicationState == UIApplicationStateActive &&
        !SGRSceneBackgrounded(window);
    BOOL inView = SGRViewInViewport(_surface, SGRSettledPlayerRect(window));
    if (_list && !_pageStyle && ![_info.superview isKindOfClass:SGRWidePane.class]) {
        CGFloat rest = SGRPlaylistRestingOffset(_list);
        CGFloat travel = _list.contentOffset.y - (isfinite(rest) ? rest : -_list.adjustedContentInset.top);
        if (travel >= self.bounds.size.height) inView = NO;
    }
    BOOL visible = !SGRCoverViewerCovers(self) && [_page visibleInViewport:inView];
    BOOL play = SGMotionHeaderMayPlay(visible, active, SGRReduceMotion(),
        SGRMotionHeldForPowerOrHeat(), UIAccessibilityIsVideoAutoplayEnabled());
    // A paused graph still owns a decoder. Keep only its frozen backing until eligible again.
    [_clip updateVisible:play active:active mayPlay:play];
}

- (void)sgr_hierarchyChanged {
    [_page bindHeader:self];
    SGRBindViewportScrolls(_surface, _scrolls, self, &_scrolls);
    [self sgr_refreshMotion];
}

- (void)sgr_appChanged:(NSNotification *)note {
    _inactive = ![note.name isEqual:UIApplicationDidBecomeActiveNotification];
    [self sgr_refreshMotion];
}

- (void)sgr_coverChanged:(NSNotification *)note {
    if ([_playlistURI isEqual:note.object]) [self sgr_loadClip];
}

- (void)sgr_loadClip {
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [_clip invalidate];
    _clip = nil;
    _poster = nil;
    NSURL *file = SGRPlaylistCoverFile(_playlistURI);
    if (file) {
        __weak SGRPlaylistHero *weakHero = self;
        if (!_page) {
            _page = [[SGRHeaderPage alloc] initWithRefresh:^{ [weakHero sgr_refreshMotion]; }];
            _scrolls = NSHashTable.weakObjectsHashTable;
            NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
            for (NSNotificationName name in @[UIApplicationDidBecomeActiveNotification, UIApplicationWillResignActiveNotification,
                                              UIApplicationDidEnterBackgroundNotification])
                [center addObserver:self selector:@selector(sgr_appChanged:) name:name object:nil];
            for (NSNotificationName name in @[SGRPlayerVisibilityDidChangeNotification, SGRCoverViewerChanged, UIApplicationDidReceiveMemoryWarningNotification,
                    NSProcessInfoPowerStateDidChangeNotification, NSProcessInfoThermalStateDidChangeNotification,
                    UIAccessibilityReduceMotionStatusDidChangeNotification, UIAccessibilityVideoAutoplayStatusDidChangeNotification])
                [center addObserver:self selector:@selector(sgr_refreshMotion) name:name object:nil];
            SGRObserveSceneChanges(self, @selector(sgr_refreshMotion));
        }
        _clip = [[SGRHeaderClip alloc] initWithFile:file appearance:^(BOOL shown, BOOL entrance) {
            SGRPlaylistHero *hero = weakHero;
            if (hero && !shown) [hero->_clip showOpeningFrame:hero->_poster];
            [hero sgr_updatePresentation];
        }];
        [_surface.layer insertSublayer:_clip.layer above:_picture.layer];
        NSURL *still = SGRPlaylistCoverStill(file);
        if (still) _poster = [UIImage imageWithContentsOfFile:still.path];
        if (_poster.CGImage) [_clip showOpeningFrame:_poster];
        else {
            __weak SGRHeaderClip *requested = _clip;
            SGMotionPoster(file, ^(UIImage *poster) {
                SGRPlaylistHero *hero = weakHero;
                if (!hero || !requested || hero->_clip != requested || !poster.CGImage) return;
                hero->_poster = poster;
                [requested showOpeningFrame:poster];
                hero->_needsField = YES;
                [hero sgr_publishCoverIfNeeded];
            });
        }
        SGRObserveVisibility(_surface, ^{ [weakHero sgr_hierarchyChanged]; });
    } else {
        SGRObserveVisibility(_surface, nil);
        SGRBindViewportScrolls(nil, _scrolls, self, &_scrolls);
    }
    [self sgr_updatePresentation];
    _needsField = YES;
    [self sgr_publishCoverIfNeeded];
    [CATransaction commit];
}

- (void)setPlaylistURI:(NSString *)uri {
    if (!SGEnabled(SGRKeyPlaylistMotion)) uri = nil;
    if (_playlistURI == uri || [_playlistURI isEqual:uri]) return;
    _playlistURI = [uri copy];
    self.accessibilityElementsHidden = !sg_coverViewer && !uri;
    self.accessibilityCustomActions = uri ? @[[[UIAccessibilityCustomAction alloc]
        initWithName:SGL(@"settings.album.cover_choice.action", @"Choose cover") target:self selector:@selector(sgr_chooseCover)]] : nil;
    if (!uri) [_hold.view removeGestureRecognizer:_hold];
    [self sgr_loadClip];
}

- (BOOL)sgr_chooseCover {
    return SGRPlaylistCoverMenu(_squareOnly ? _cover : self, _playlistURI);
}

- (void)sgr_hold:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) [self sgr_chooseCover];
}

- (void)sgr_fieldColorDidChange:(NSNotification *)note {
    SGRArtworkField *field = note.object;
    if (!field.accentPage || ![self isDescendantOfView:field.accentPage]) return;
    self.fieldColor = field.fieldColor;
    if (SGEnabled(SGRKeyPlayInPageColour)) [SGRPlaylistHeaderOf(self).viewIfLoaded setNeedsLayout];
}

- (void)openFrom:(UIView *)layout {
    _layoutOwner = layout;
    if ([self.superview isKindOfClass:SGRWidePane.class]) layout = self.superview;
    if (_playlistURI && layout && _hold.view != layout) {
        if (!_hold) {
            _hold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(sgr_hold:)];
            _hold.delegate = self;
        }
        [_hold.view removeGestureRecognizer:_hold];
        [layout addGestureRecognizer:_hold];
    }
    if (!sg_coverViewer || !layout || _tap.view == layout) return;
    if (!_tap) {
        _tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(sgr_openCover)];
        _tap.delegate = self;
    }
    [_tap.view removeGestureRecognizer:_tap];
    [layout addGestureRecognizer:_tap];
}

// The part of the picture over no text: the title and the creator start SGRHeaderInfoTitleRise above its bottom.
- (CGRect)sgr_coverArea {
    if (_discOn) return CGRectUnion(_surface.frame, _disc.frame);
    if (_drawnSquare || !CGRectIsEmpty(_besideFrame)) return self.bounds;
    if (_squareOnly && _cover) return [_cover convertRect:_cover.bounds toView:self];
    return CGRectMake(0, 0, self.bounds.size.width, MAX(0, self.bounds.size.height - SGRHeaderInfoTitleRise));
}

- (void)bindContainer:(UIView *)container requestedCard:(BOOL)card playlistURI:(NSString *)uri {
    _container = container;
    _requestedCard = card;
    self.playlistURI = uri;
    [self sgr_updatePresentation];
}

- (void)sgr_fadeSquare {
    CGFloat travel = _list.contentOffset.y + _list.adjustedContentInset.top - _info.reservedTopInset;
    CGFloat alpha = _squareOnly ? MAX(0, MIN(1, 1 - travel / kSquareFadeEnd)) : 1;
    for (UIView *part in _container.subviews) if (part.alpha != alpha) part.alpha = alpha;
}

- (void)sgr_updatePresentation {
    BOOL displaysMotion = _clip.layer.opacity == 1;
    _discLook = SGInt(SGRKeyPlaylistDisc, SGRPlaylistDiscOff);
    _discOn = _discLook && (_container || _drawn) && !_pageStyle && CGRectIsEmpty(_besideFrame) && !displaysMotion;
    if (_discOn && !_disc) {
        _disc = [SGRDiscView new];
        [self insertSubview:_disc belowSubview:_surface];
    }
    _disc.covered = !_discOn;
    BOOL wasSquare = _squareOnly;
    _squareOnly = _requestedCard && !_discOn && !displaysMotion;
    if (wasSquare || _squareOnly) [self sgr_fadeSquare];
    UIView *conceal = _squareOnly ? nil : _container;
    if (_concealed.cover != conceal) {
        [_concealed restore];
        _concealed = conceal ? [[SGRPlaylistBesideCover alloc] initWithCover:conceal] : nil;
    }
    if (conceal) SGRConcealView(conceal);
    _picture.hidden = _squareOnly;
    _veil.art = _squareOnly ? @[] : _clip ? @[_picture.layer, _clip.layer] : @[_picture.layer];
    _veil.surface = _squareOnly ? _cover : _surface;
    [_info sgr_updateHeroStatus];
    [self setNeedsLayout];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldReceiveTouch:(UITouch *)touch {
    if (![self sgr_displayedCover] || !self.window || self.layer.hidden || self.alpha <= 0.01) return NO;
    if (!CGRectContainsPoint([self sgr_coverArea], [touch locationInView:self])) return NO;
    for (UIView *v = touch.view; v && v != gesture.view; v = v.superview) {
        if ([v isKindOfClass:UIControl.class] || [v isKindOfClass:SGRHeaderInfo.class]) return NO;
    }
    return YES;
}

- (UIImage *)sgr_displayedCover {
    return _poster ?: _picture.image;
}

- (void)sgr_openCover {
    SGRShowCover([self sgr_displayedCover], SGL(@"settings.playlist.cover_viewer.cover", @"Playlist cover"));
}

- (BOOL)isAccessibilityElement {
    return (sg_coverViewer || _playlistURI) && [self sgr_displayedCover] != nil;
}

- (CGRect)accessibilityFrame {
    return UIAccessibilityConvertFrameToScreenCoordinates([self sgr_coverArea], self);
}

- (BOOL)accessibilityActivate {
    if (!sg_coverViewer) return [self sgr_chooseCover];
    [self sgr_openCover];
    return YES;
}

- (void)sgr_publishCoverIfNeeded {
    if (!_needsField) return;
    _needsField = !SGRPlaylistSetArtwork(self, [self sgr_displayedCover]);
    self.fieldColor = SGRPlaylistFieldColor(self);
}

- (void)setFieldColor:(UIColor *)color {
    if ([_fieldColor isEqual:color]) return;
    _fieldColor = [color copy];
    _veil.color = color;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    SGRHeroTopScrimColor(_scrim, color);
    [CATransaction commit];
    [self setNeedsLayout];
}

- (CGFloat)dissolveHeight {
    return round(_restHeight * SGRStretchHeroDissolve);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self sgr_publishCoverIfNeeded];
    CGRect bounds = self.bounds;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [_veil artWillLayOut];
    if (_discOn) {
        _disc.artwork = [self sgr_displayedCover];
        _disc.print = _discLook == SGRPlaylistVinyl ? SGRDiscVinyl : SGRDiscSilver;
        _disc.tilt = !SGRReduceMotion();
        CGFloat top = self.window.safeAreaInsets.top + SGRGlassCircleSize + SGRGrid;
        SGRHeaderPlacement placement = [_info stackedPlacementForSize:_info.bounds.size pinnedTop:_info.pinnedTop];
        CGFloat bottom = [_info convertPoint:CGPointMake(0, placement.titleTop) toView:self].y - SGRGrid;
        CGFloat side = MAX(0, MIN(SGRSpotifyCoverSide(bounds.size.width), bottom - top));
        CGRect square = CGRectMake((bounds.size.width - side) / 2, bottom - side, side, side);
        _surface.frame = SGRDiscPair(_disc, square, bounds.size.width, SGRSideMargin, SGRRightToLeft(self));
        [_disc slideOutFrom:CGRectGetMidX(_surface.frame)];
        [_disc turnForScroll:_list.contentOffset.y + _list.adjustedContentInset.top];
    } else _surface.frame = bounds;
    SGRFadeUnderPlayer(_surface, self.squareOnly || !CGRectIsEmpty(_besideFrame) ? nil : self.superview);
    BOOL round = _pageStyle == SGRPageRound;
    _surface.layer.cornerRadius = round ? bounds.size.width / 2 : _pageStyle || _discOn ? SGRRadiusCover : 0;
    if (SGCurrentVisualMode()) {
        if (_discOn || (CGRectIsEmpty(_besideFrame) && !_drawnSquare)) SGRModeRemoveReflection(_surface);
        else SGRModeFinishCover(_surface);
    }
    _surface.clipsToBounds = _pageStyle != SGRPageClassic || _discOn;
    self.clipsToBounds = !round;
    self.layer.shadowOpacity = round ? 0.35 : 0;
    if (round) {
        self.layer.shadowOffset = CGSizeMake(0, 6);
        self.layer.shadowRadius = 10;
        self.layer.shadowPath = [UIBezierPath bezierPathWithOvalInRect:bounds].CGPath;
    } else self.layer.shadowPath = nil;
    _picture.frame = _surface.bounds;
    [_clip setFrame:_picture.frame];
    SGRHeroTopScrim(_scrim, bounds);
    [self sgr_pinTopScrim];
    SGRHeroDissolve(_dissolve, bounds, self.dissolveHeight);
    self.layer.mask = !_drawnSquare && !_discOn && CGRectIsEmpty(_besideFrame) ? _dissolve : nil;
    _scrim.hidden = _squareOnly || _drawnSquare || _discOn || !CGRectIsEmpty(_besideFrame);
    // Over the whole dissolve and in the page's own color, so the two ease the picture out as one.
    SGRHeroTitleScrim(_titleShade, bounds, SGRHeaderInfoTitleRise, MAX(SGRHeroScrimLead, self.dissolveHeight - SGRHeaderInfoTitleRise),
                      SGRThemeForPage(@"detail").canvas ?: _fieldColor, _scrim.hidden ? 0 : SGRHeroTitleShade);
    [_veil artDidLayOut];
    [CATransaction commit];
    if (_clip) [self sgr_hierarchyChanged];
}

- (void)takeImage:(UIImage *)image {
    if (_picture.image != image) {
        _picture.image = image;
        if (_discOn) [self setNeedsLayout];
        _needsField = YES;
    }
    [self sgr_publishCoverIfNeeded];
}

- (void)followCover:(UIImageView *)source {
    [self sgr_publishCoverIfNeeded];
    if (!source) return;
    [self takeCover:source late:NO];
    if (_cover == source) return;
    _cover = source;
    __weak SGRPlaylistHero *weakSelf = self;
    SGRObserveImage(source, ^(UIImageView *view) { [weakSelf takeCover:view late:YES]; });
}

// Spotify regenerates a mosaic as the square shrinks. Even above kMinHero a smaller rendition can
// pick a different dominant color. Keep the largest square's copy until the page itself resizes.
//
// `late` is a cover that arrived after the header had laid out -- a playlist opened for the first time,
// whose artwork is still being fetched while the page is already on screen. The log line says once that the
// watch, and not one of the header's passes, is what filled the hero.
- (void)takeCover:(UIImageView *)source late:(BOOL)late {
    UIImage *image = source.image;
    CGFloat width = source.bounds.size.width;
    if (!image || width < kMinHero) return;
    if (_picture.image == image && _coverPageSize.width > 0) return;
    CGSize pageSize = SGRPlaylistPageOf(self).bounds.size;
    if (pageSize.width > 0 && pageSize.height > 0) {
        if (_coverPageSize.width > 0 && !CGSizeEqualToSize(pageSize, _coverPageSize)) _coverWidth = 0;
        _coverPageSize = pageSize;
    }
    if (_picture.image == image || width < _coverWidth) return;
    _coverWidth = width;

    [self takeImage:image];
    static BOOL logged;
    if (late && !logged) {
        logged = YES;
        SGLog(@"redesign playlist: the cover landed after the header had laid out; the hero took it");
    }
}

@end

// Card hands rendering back to Spotify's square when motion and beside mode end. Keep every property
// SGRConcealView changes, including a mask Spotify may already own, for that handoff.
@implementation SGRPlaylistBesideCover {
    CALayer *_mask;
    BOOL _hidden, _interactive, _accessibilityHidden;
}
- (instancetype)initWithCover:(UIView *)cover {
    if (!(self = [super init])) return nil;
    _cover = cover;
    _mask = cover.layer.mask;
    _hidden = cover.layer.hidden;
    _interactive = cover.userInteractionEnabled;
    _accessibilityHidden = cover.accessibilityElementsHidden;
    return self;
}
- (void)restore {
    _cover.layer.hidden = _hidden;
    _cover.layer.mask = _mask;
    _cover.userInteractionEnabled = _interactive;
    _cover.accessibilityElementsHidden = _accessibilityHidden;
    _cover = nil;
}
- (void)dealloc { [self restore]; }
@end

@interface SGRPlaylistFootprint : NSObject
@property (nonatomic) CGRect available;
@property (nonatomic) CGSize pageSize;
@property (nonatomic) CGFloat layoutWidth, containerWidth, planeTop;
@property (nonatomic, weak) UIWindowScene *scene;
@end
@implementation SGRPlaylistFootprint
@end

static CGRect besideAvailable(UIView *layout, UIView *page, UIView *plane, CGRect available, CGFloat scrolled) {
    static char key;
    SGRPlaylistFootprint *rest = objc_getAssociatedObject(layout, &key);
    UIView *container = plane.superview;
    BOOL sameViewport = rest && rest.scene == layout.window.windowScene &&
        rest.layoutWidth == layout.bounds.size.width &&
        CGSizeEqualToSize(rest.pageSize, page.bounds.size) &&
        rest.containerWidth == container.bounds.size.width;
    // Within one viewport a scroll can collapse both header heights. Neither
    // the smaller heights nor the translated origins are a new resting size.
    BOOL hasRest = rest && !CGRectIsEmpty(rest.available);
    // The layout can shrink in place while the artwork plane slides out.
    // Keep the resting fit, but carry both columns with that plane.
    CGFloat planeTop = [plane convertPoint:plane.bounds.origin toView:layout].y;
    CGFloat travel = scrolled > 0.5 ? planeTop - rest.planeTop : 0;
    if (hasRest && sameViewport && fabs(scrolled) > 0.5) return CGRectOffset(rest.available, 0, travel);

    BOOL refit = hasRest && scrolled > 0.5;
    if (refit) {
        // The plane keeps the new orientation's full height. The collapsing
        // layout still gives us the gap from the block to the header bottom.
        // A collapsed block can end above the artwork's top (negative height).
        CGFloat bottomGap = CGRectGetMaxY(layout.bounds) - (available.origin.y + available.size.height);
        available.origin.y = rest.available.origin.y;
        available.size.height = plane.bounds.size.height + rest.planeTop - bottomGap - available.origin.y;
        if (page) available.size.height = MIN(available.size.height, MAX(0, page.bounds.size.height - available.origin.y));
    }
    UIView *limits[] = {layout, plane, container, page};
    CGRect footprint = available;
    for (NSUInteger i = 0; i < sizeof(limits) / sizeof(*limits); i++) {
        UIView *view = limits[i];
        if (!view) continue;
        CGRect limit = [view convertRect:view.bounds toView:layout];
        if (refit) {
            limit.origin.y = available.origin.y;
            limit.size.height = available.size.height;
        } else if (view.bounds.size.width < 1 || view.bounds.size.height < 1) {
            return CGRectZero;
        }
        footprint = CGRectIntersection(footprint, limit);
    }
    if (CGRectIsEmpty(footprint)) footprint = CGRectZero;
    if (fabs(scrolled) <= 0.5) {
        if (!rest) {
            rest = [SGRPlaylistFootprint new];
            objc_setAssociatedObject(layout, &key, rest, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        rest.scene = layout.window.windowScene;
        rest.layoutWidth = layout.bounds.size.width;
        rest.pageSize = page.bounds.size;
        rest.containerWidth = container.bounds.size.width;
        rest.planeTop = planeTop;
        rest.available = footprint;
    }
    return refit ? CGRectOffset(footprint, 0, travel) : footprint;
}

// The hero sits in the plane Spotify's color wash is drawn on, which slides away as the header collapses, so
// Core Animation carries it and its frame is only measured at rest: reading the header per frame flickers.
// Pulled down past the top the plane grows and the hero stretches with it, bottom kept in place.
static void applyHero(UIView *layout, UIView *cover, UIImage *art, UIView *plane, UIView *block, CGFloat reach, CGFloat stretch,
                      CGRect beside, SGRPageStyle style, SGRPlaylistHeaderInfo *info, UIScrollView *list, UIView *bar) {
    if (!plane) return;
    SGRPlaylistHero *hero = objc_getAssociatedObject(plane, &kHeroKey);
    if (hero.drawn && !art) {
        hero.findHolder.alpha = 1;
        hero.findHolder = nil;
        hero.drawn = NO;
        [hero takeImage:nil];
    }
    if ((!cover && !art) || !block) {
        hero.hidden = YES;
        [hero bindContainer:nil requestedCard:YES playlistURI:nil];
        return;
    }
    if (!hero) {
        hero = [[SGRPlaylistHero alloc] initWithFrame:CGRectZero];
        objc_setAssociatedObject(plane, &kHeroKey, hero, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    // The plane keeps its upright height sideways. Use the header layout, outside the text's clipping mask.
    SGRWidePane *pane = [SGRWidePane on:SGRPlaylistPageOf(layout)];
    UIView *host = pane ?: (info.leading ? layout : plane);
    if (hero.superview != host) [host insertSubview:hero atIndex:0];
    else if (host.subviews.firstObject != hero) [host sendSubviewToBack:hero];

    hero.info = info;
    hero.pageStyle = style;
    hero.list = list;
    hero.drawn = art != nil;
    hero.findHolder = art ? bar : nil;
    hero.besideFrame = pane ? pane.cover : (CGRectIsEmpty(beside) ? CGRectZero : [layout convertRect:beside toView:host]);
    CGRect frame = hero.besideFrame;
    BOOL disc = SGInt(SGRKeyPlaylistDisc, SGRPlaylistDiscOff) != SGRPlaylistDiscOff;
    hero.drawnSquare = art && !disc && CGRectIsEmpty(frame) && !SGRPlaylistFullCover();
    hero.layer.cornerRadius = hero.drawnSquare ? SGRRadiusHeaderCover : info.leading ? SGRRadiusCover : 0;
    BOOL requestedCard = CGRectIsEmpty(frame) && !SGRPlaylistFullCover() &&
        [cover.accessibilityIdentifier isEqualToString:@"Components.Header.UI.ArtworkImage"];
    if (requestedCard) SGRModeFinishCover(cover);
    else SGRModeRemoveReflection(cover);
    hero.autoresizingMask = !art && CGRectIsEmpty(frame) ? UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight
                                                  : UIViewAutoresizingNone;
    if (style && CGRectIsEmpty(frame)) {
        hero.hidden = YES;
        [hero sgr_refreshMotion];
        return;
    }
    if (CGRectIsEmpty(frame)) {
        // Grow-only: a stacked header still loading puts the block higher than it ends up.
        CGFloat height = [objc_getAssociatedObject(hero, &kHeroHeightKey) doubleValue];
        CGFloat top = CGRectGetMinY(block.frame);
        CGFloat scrolled = art && list ? list.contentOffset.y + list.adjustedContentInset.top - bar.bounds.size.height : 0;
        CGFloat above = art && height < kMinHero ? MAX(0, scrolled) : 0;
        if (stretch < 0.5 && (cover ? top > height + 0.5 : scrolled - above < 0.5 && fabs(top + above - height) > 0.5)) {
            height = top + above;
            objc_setAssociatedObject(hero, &kHeroHeightKey, @(height), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            SGLog(@"redesign playlist: hero %.0fpt across the top of the plane", height);
        }
        if (height < kMinHero && !requestedCard) {
            hero.hidden = YES;
            [hero bindContainer:nil requestedCard:YES playlistURI:info.playlistURI];
            return;
        }
        // Reach into the block so the title sits on the bottom of the dissolve.
        hero.restHeight = MAX(kMinHero, round(height + reach));
        CGRect across = SGRCoverAcross(plane);
        frame = CGRectMake(across.origin.x, 0, across.size.width, hero.restHeight + stretch);
    }
    if (!art || !CGRectIsEmpty(beside)) {
        if (!CGRectEqualToRect(hero.frame, frame)) hero.frame = frame;
        hero.alpha = 1;
    }
    if (art) {
        [hero placeDrawn];
        [hero takeImage:art];
    } else [hero followCover:SGRHeaderArtworkIn(cover)];
    hero.fieldColor = SGRPlaylistFieldColor(layout);
    [hero bindContainer:cover requestedCard:requestedCard playlistURI:info.playlistURI];
    hero.hidden = NO;
    [hero sgr_refreshMotion];
}

#pragma mark - the block, the redesign's own

// The page's view model: the header controller's defaultHeaderViewModel, FTPViewModelImplementation on every
// playlist, Liked Songs and a shared playlist alike (device, 2026-09-18). Its getters are plain ObjC --
// playlistName and playlistDescription @, isOwnedBySelf B, formatListType @ (Spotify 9.1.78) -- and each is
// checked before it is called, so a Spotify without one shows Spotify's text for it rather than crashing.
static id headerControllerOf(UIViewController *headerVC) {
    SEL controllerSel = NSSelectorFromString(@"headerController");
    if (![headerVC respondsToSelector:controllerSel]) return nil;
    return ((id (*)(id, SEL))objc_msgSend)(headerVC, controllerSel);
}

static id viewModelOf(UIViewController *headerVC) {
    SEL modelSel = NSSelectorFromString(@"defaultHeaderViewModel");
    id controller = headerControllerOf(headerVC);
    if (![controller respondsToSelector:modelSel]) return nil;
    return ((id (*)(id, SEL))objc_msgSend)(controller, modelSel);
}

static NSString *modelString(id model, NSString *name) {
    SEL sel = NSSelectorFromString(name);
    if (![model respondsToSelector:sel]) return nil;
    id value = ((id (*)(id, SEL))objc_msgSend)(model, sel);
    return [value isKindOfClass:NSString.class] ? value : nil;
}

static BOOL modelFlag(id model, NSString *name, BOOL fallback) {
    SEL sel = NSSelectorFromString(name);
    if (![model respondsToSelector:sel]) return fallback;
    return ((BOOL (*)(id, SEL))objc_msgSend)(model, sel);
}

// A description is HTML: links to other playlists as <a> and entities for quotes and ampersands.
static NSString *plainText(NSString *html) {
    if (!html.length) return nil;
    static NSRegularExpression *tags, *references;
    static NSDictionary<NSString *, NSString *> *entities;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        tags = [NSRegularExpression regularExpressionWithPattern:@"<[^>]+>" options:0 error:nil];
        references = [NSRegularExpression regularExpressionWithPattern:@"&(?:#([0-9]+)|#[xX]([a-fA-F0-9]+)|[a-z]+);" options:0 error:nil];
        entities = @{@"&amp;": @"&", @"&quot;": @"\"", @"&apos;": @"'", @"&lt;": @"<", @"&gt;": @">", @"&nbsp;": @" "};
    });
    NSMutableString *text = [[tags stringByReplacingMatchesInString:html options:0 range:NSMakeRange(0, html.length)
                                                       withTemplate:@""] mutableCopy];
    for (NSTextCheckingResult *match in [references matchesInString:text options:0 range:NSMakeRange(0, text.length)].reverseObjectEnumerator) {
        BOOL hex = [match rangeAtIndex:2].location != NSNotFound;
        NSRange digits = [match rangeAtIndex:hex ? 2 : 1];
        NSString *value;
        if (digits.location == NSNotFound) value = entities[[text substringWithRange:match.range]];
        else {
            unsigned long code = strtoul([text substringWithRange:digits].UTF8String, NULL, hex ? 16 : 10);
            if (!code || code > 0x10ffff || (code >= 0xd800 && code <= 0xdfff)) continue;
            UTF32Char scalar = (UTF32Char)code;
            value = [[NSString alloc] initWithBytes:&scalar length:sizeof(scalar) encoding:NSUTF32LittleEndianStringEncoding];
        }
        if (value) [text replaceCharactersInRange:match.range withString:value];
    }
    NSString *trimmed = [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    return trimmed.length ? trimmed : nil;
}

// The first label under `root` outside `skip` with at least `minLength` characters. A line that is only a name
// takes 1, since a creator or title can be one character ("X", "林"); metadata skips a single initial.
static NSString *firstText(UIView *root, UIView *skip, NSUInteger minLength) {
    __block NSString *found = nil;
    SGFirstView(root, ^BOOL(UIView *v) {
        if (![v isKindOfClass:UILabel.class] || (skip && [v isDescendantOfView:skip])) return NO;
        NSString *text = [((UILabel *)v).text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (text.length >= minLength) found = text;
        return found != nil;
    });
    return found;
}

// The creator is on no getter of the page's model; Spotify's own creator row has the name beside the facepile
// (its avatars, whose initial is a one-letter label of its own: "D | Darkk" on the device, 2026-09-18). A
// shared playlist's reads "Darkk" as well, with the others in the facepile. Looked for no further up than the
// facepile's own row, where the title would be the next label found.
static NSString *creatorIn(UIView *block) {
    UIView *facepile = SGFirstView(block, ^BOOL(UIView *v) {
        return SGClassNamed(v.class, @"FacepileView");
    });
    UIView *row = facepile.superview;
    for (NSUInteger level = 0; row && row != block && level < 3; level++, row = row.superview) {
        NSString *name = firstText(row, facepile, 1);
        if (name) return name;
    }
    return nil;
}

// The length line, as Spotify words it in the app's language: "8 saves • 41h 14m", "1 038 songs".
static NSString *lengthIn(UIView *block) {
    return firstText(SGRFindByIdentifier(block, @"Components.Header.UI.Metadata", &kMetaKey), nil, 2);
}

// The header of the songs the user liked by one artist: the playlist page's kit with no playlist behind it.
static BOOL isCollectionArtist(UIView *root) {
    return SGClassEndsWith(SGRPlaylistHeaderOf(root).class, @"CollectionArtistHeaderViewController") ||
        SGClassEndsWith(SGRPlaylistPageOf(root).nextResponder.class, @"CollectionArtistViewController");
}

static NSString *playlistURI(UIView *page, UIView *root, id model, UIView *more) {
    for (id owner in @[model ?: NSNull.null, SGRPlaylistHeaderOf(root) ?: NSNull.null, page.nextResponder ?: NSNull.null]) {
        for (NSString *key in @[@"playlistURL", @"playlistURI", @"spt_pageURI", @"URI"]) {
            NSString *uri = SGRPageURI(owner, key);
            if (SGSpotifyValidURI(uri, @"playlist")) return uri;
        }
    }
    NSString *identifier = more.accessibilityIdentifier;
    if (![identifier hasPrefix:SGAlbumQueueButtonPrefix]) return nil;
    NSString *uri = [@"spotify:playlist:" stringByAppendingString:[identifier substringFromIndex:SGAlbumQueueButtonPrefix.length]];
    return SGSpotifyValidURI(uri, @"playlist") ? uri : nil;
}

// The name on the songs liked by one artist: the page's big label. Not the first text of the block, which is the
// word on Spotify's Follow button for as long as the name has not been filled in.
static NSString *artistTitle(UIView *block) {
    UIView *label = SGRFindByIdentifier(block, @"Encore.Label-internal", &kTitleKey);
    NSString *text = [label isKindOfClass:UILabel.class] ? ((UILabel *)label).text : nil;
    text = [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    return text.length ? text : nil;
}

// What the playlist's header shows: the name and the description from the page's model, the creator and the
// length from Spotify's concealed labels. Save and download each keep their own button when both exist.
// One's own playlists and Liked Songs keep their existing row with download alone.
@interface SGRPlaylistDescription : UIControl
@property(nonatomic, copy) NSString *body;
@property(nonatomic, strong) NSAttributedString *preview;
@property(nonatomic) CGFloat width;
@property(nonatomic, strong) UIFont *font;
@property(nonatomic) UIAccessibilityContrast contrast;
@end

@implementation SGRPlaylistDescription {
    NSMutableDictionary<NSArray *, NSAttributedString *> *_previews;   // by font and width: a stacked iPad header asks for several a pass
}
- (void)open {
    SGRPresentEditorial(SGL(@"settings.playlist.description", @"Description"), self.body);
}
- (BOOL)accessibilityActivate {
    [self open];
    return YES;
}
- (void)update:(NSString *)body width:(CGFloat)width font:(UIFont *)font {
    BOOL same = [_body isEqual:body] && _contrast == self.traitCollection.accessibilityContrast;
    if (same && width == _width && [_font isEqual:font]) return;
    if (!same || !_previews) _previews = [NSMutableDictionary dictionary];
    _width = width;
    _body = [body copy];
    _font = font;
    _contrast = self.traitCollection.accessibilityContrast;
    NSArray *key = @[font, @(width)];
    _preview = _previews[key] ?: [self previewAt:width];
    _previews[key] = _preview;
    self.hidden = [_preview.string isEqualToString:_body];
    if (!self.hidden) self.accessibilityLabel = _preview.string;
}
// The whole body where two lines hold it, else what they hold and "More".
- (NSAttributedString *)previewAt:(CGFloat)width {
    NSString *body = _body;
    UIFont *font = _font;
    // Unlimited lines beside the cover need natural font metrics.
    BOOL compact = self.traitCollection.userInterfaceIdiom != UIUserInterfaceIdiomPad;
    NSAttributedString *whole = SGREditorialPreview(body, font, NO, compact);
    UILabel *measure = [UILabel new];
    measure.attributedText = whole;
    CGSize limit = CGSizeMake(width, CGFLOAT_MAX);
    measure.numberOfLines = 2;
    CGFloat height = [measure sizeThatFits:limit].height;
    measure.numberOfLines = 0;
    if ([measure sizeThatFits:limit].height <= height) return whole;
    NSUInteger low = 0, high = body.length;
    while (low < high) {
        NSUInteger mid = low + (high - low) / 2;
        NSRange cluster = [body rangeOfComposedCharacterSequenceAtIndex:mid];
        NSString *prefix = [body substringToIndex:NSMaxRange(cluster)];
        measure.attributedText = SGREditorialPreview([prefix stringByAppendingString:@"…"], font, YES, compact);
        if ([measure sizeThatFits:limit].height <= height) low = NSMaxRange(cluster);
        else high = cluster.location;
    }
    NSString *shortText = [[body substringToIndex:low] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    return SGREditorialPreview([shortText stringByAppendingString:@"…"], font, YES, compact);
}
@end

@implementation SGRPlaylistHeaderInfo
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    // Bind before Cover Beside switches every label to unlimited lines, even if metadata is still loading.
    _descriptionLabel = (id)SGFirstView(self, ^BOOL(UIView *view) {
        return [view isKindOfClass:UILabel.class] && ((UILabel *)view).numberOfLines == 2 &&
            !(view.accessibilityTraits & UIAccessibilityTraitHeader);
    });
    _descriptionLabel.userInteractionEnabled = NO;
    _descriptionTarget = [SGRPlaylistDescription new];
    _descriptionTarget.hidden = YES;
    _descriptionTarget.accessibilityTraits = UIAccessibilityTraitButton;
    [_descriptionTarget addTarget:_descriptionTarget action:@selector(open) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_descriptionTarget];
    return self;
}
- (void)displayDescriptionPreview {
    if (![_descriptionTarget.preview isEqual:_descriptionLabel.attributedText])
        _descriptionLabel.attributedText = _descriptionTarget.preview;
    _descriptionTarget.isAccessibilityElement = !_descriptionTarget.hidden;
    _descriptionLabel.isAccessibilityElement = _descriptionTarget.hidden;
}
- (void)sgr_besideTypography:(BOOL)beside traits:(UITraitCollection *)traits {
    [super sgr_besideTypography:beside traits:traits];
    // The fit decision and its stacked fallback both measure the preview before layoutSubviews.
    if (!_descriptionTarget.body.length || [_descriptionTarget.font isEqual:_descriptionLabel.font]) return;
    [_descriptionTarget update:_descriptionTarget.body width:_descriptionTarget.width font:_descriptionLabel.font];
    [self displayDescriptionPreview];
}
- (void)clipUnderTopBar {
    [super clipUnderTopBar];
    if (!_likedBadge) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _likedBadge.hidden = !self.leading && self.compactTitle.alpha > 0;
    [CATransaction commit];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    UILabel *label = _descriptionLabel;
    if (_descriptionTarget.hidden) return;
    CGRect frame = label.frame;
    CGFloat height = MIN(CGRectGetHeight(self.bounds), MAX(44, CGRectGetHeight(frame)));
    frame.origin.y = MAX(CGRectGetMinY(self.bounds), MIN(CGRectGetMidY(frame) - height / 2, CGRectGetMaxY(self.bounds) - height));
    frame.size.height = height;
    _descriptionTarget.frame = frame;
    if (self.sgr_coverBeside && self.accessibilityElements.lastObject == label) {
        NSMutableArray *order = [self.accessibilityElements mutableCopy];
        order[order.count - 1] = _descriptionTarget;
        self.accessibilityElements = order;
    }
}
@end

static void showDetails(SGRPlaylistHeaderInfo *info, NSString *title, NSString *name, NSString *length, NSString *body, CGFloat width) {
    SGRPlaylistDescription *target = info.descriptionTarget;
    if (!body.length || width <= 0) {
        target.body = nil;
        target.hidden = YES;
        target.isAccessibilityElement = NO;
        [info showTitle:title creator:name length:length about:nil];
        return;
    }
    [target update:body width:width font:info.descriptionLabel.font];
    [info showTitle:title creator:name length:length about:target.preview.string];
    [info displayDescriptionPreview];
}

static void fitDescription(SGRPlaylistHeaderInfo *info, CGFloat width) {
    SGRPlaylistDescription *target = info.descriptionTarget;
    if (!target.body || width <= 0) return;
    [target update:target.body width:width font:info.descriptionLabel.font];
    [info showAbout:target.preview.string];
    [info displayDescriptionPreview];
}

static void concealHeaderPlay(UIView *play) {
    SGRConcealView(play);
    // Play shares its host with a hidden Encore.Button.Primary. Only the foreground slot owns both.
    for (UIView *slot = play; slot.superview; slot = slot.superview) {
        if (SGClassEndsWith(slot.superview.class, @"HeaderForegroundView")) {
            slot.userInteractionEnabled = NO;
            break;
        }
    }
}

static BOOL sg_creatorLine, sg_creatorPicture, sg_description;
static void showPlaylist(SGRPlaylistHeaderInfo *info, UIView *block, UIView *root, id model, BOOL artistPage, BOOL liked, CGFloat textWidth) {
    info.playlistCard = !artistPage && !liked;
    NSString *title = modelString(model, @"playlistName") ?: (artistPage ? artistTitle(block) : firstText(block, nil, 1));
    BOOL line = artistPage || sg_creatorLine;
    NSString *name = line && !liked ? creatorIn(block) : nil, *length = line ? lengthIn(block) : nil;
    if (artistPage) {
        static char kArtistList;
        UITableView *list = (id)SGRFindByIdentifier(SGRPlaylistPageOf(root), SGRCollectionArtistListIdentifier, &kArtistList);
        length = SGRPlaylistArtistCount(list) ?: length;
    }
    NSString *body = nil;
    if (!liked && (artistPage || sg_description)) {
        NSString *raw = modelString(model, @"playlistDescription");
        if (raw != info.rawDescription && ![raw isEqualToString:info.rawDescription]) {
            info.rawDescription = raw;
            info.plainDescription = plainText(info.rawDescription);
        }
        body = info.plainDescription;
    }
    if (artistPage) [info showTitle:title creator:name length:length about:body];
    else showDetails(info, title, name, length, body, textWidth);

    BOOL own = modelFlag(model, @"isOwnedBySelf", YES) || liked;
    UIView *shuffle = SGRFindByIdentifier(block, @"Components.UI.ShuffleButton", &kShuffleKey);
    UIView *play = SGRFindByIdentifier(root, @"header-play-button", &kPlayKey);
    UIView *save = own ? nil : SGRFindByIdentifier(block, @"Components.UI.AddToButton", &kAddKey);
    UIControl *download = SGRHeaderDownloadControl(block);
    [info showShuffle:shuffle play:play add:save download:download playColor:SGRPlaylistFieldColor(info)];
    concealHeaderPlay(play);

    // Whoever made the playlist, opened from the line that names them. Spotify's own button carries the
    // facepile and the name and takes the tap to a profile -- or, for a playlist several people are on, to
    // the picker it opens itself (issue #56).
    UIView *creator = name.length ? SGRFindByIdentifier(block, @"Components.PlaylistHeader.collaboratorsButton", &kCreatorKey) : nil;
    [info showCreatorLink:creator];
    // And their picture before their name, the first face of the facepile that button carries.
    [info showCreatorPicture:(creator && (artistPage || sg_creatorPicture)) ? SGRCreatorPicture(creator) : nil];

    // More, pinned over the page rather than left in the block, which is concealed and scrolls away; and
    // Spotify's own Sort, from the find-on-page toolbar this header conceals, for the ⋯ sheet to fire.
    UIView *page = SGRPlaylistPageOf(root);
    UIView *more = SGRFindByIdentifier(block, @"Components.UI.ContextMenuButton*", &kMoreKey);
    SGRMirrorButton *pinned = SGRPinnedMore(page, &kPinnedMoreKey, more);
    pinned.menuLayoutKey = artistPage ? nil : SGRKeyPlaylistMenuLayout;
    info.playlistURI = artistPage || liked ? nil : playlistURI(page, root, model, more);
    pinned.menuURI = info.playlistURI;
    pinned.followsHeaderMaterial = !artistPage;
    SGRLayoutCompactTitle(page, info, info.fillsRow ? nil : title, nil);
    bindBarPlay(page);
    SGRPlaylistTakeSort(page, SGRFindByIdentifier(root, @"Components.Header.UI.Toolbar.Button", &kSortKey));

    static BOOL logged;
    if (!logged && info.window && (title || play)) {
        logged = YES;
        SGLog(@"redesign playlist: own block \"%@\" by %@, \"%@\"; shuffle %@, play %@, %@; model %@",
              title, name ?: @"nobody", length ?: @"no length", shuffle ? @"found" : @"missing",
              play ? @"found" : @"missing", save ? @"save" : (download ? @"download" : @"nothing on the right"),
              model ? NSStringFromClass([model class]) : @"missing");
    }
}

static SGRPlaylistHeaderInfo *applyInfo(UIView *block, UIView *headerRoot, UIViewController *headerVC, CGFloat textWidth, CGRect *stacked, BOOL *liked, BOOL styled);
static UIView *fullbleedIn(UIView *layout);

// `view`'s own pass puts the block together again, installed once under `key`.
static void reapplyOnPass(UIView *view, const void *key, UIView *block, UIView *headerRoot, UIViewController *headerVC) {
    if (!view || objc_getAssociatedObject(view, key)) return;
    objc_setAssociatedObject(view, key, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIView *weakBlock = block;
    __weak UIView *weakRoot = headerRoot;
    __weak UIViewController *weakVC = headerVC;
    SGRObserveLayout(view, ^(UIView *laidOut) {
        // A block the view has since left is Spotify's to lay out alone.
        SGRHeaderInfo *info = objc_getAssociatedObject(weakRoot, &kInfoKey);
        if (!weakBlock || !weakRoot || !weakVC) return;
        if (info.fillsRow || info.sgr_coverBeside || info.superview == weakBlock.superview) {
            applyHeader(weakBlock.superview);
            return;
        }
        if (info.superview != weakBlock) return;
        applyInfo(weakBlock, weakRoot, weakVC, SGRHeaderTextWidth(SGRHeaderRoom(weakRoot).size.width), NULL, NULL, NO);
    });
}

static CGFloat liftOverBar(UIView *block, UIView *root, UIViewController *controller, SGRHeaderInfo *info, CGFloat width) {
    if (info.leading || isCollectionArtist(root) || !root.window) return 0;
    CGRect bar = SGRNowPlayingCardFrameIn(root.window, NULL);
    if (CGRectIsNull(bar)) return 0;
    CGFloat shift = 0;
    SGRInlineGlassSource(&shift);
    NSNumber *previous = objc_getAssociatedObject(root, &kLiftKey);
    if (previous && shift != 0) return previous.doubleValue;
    id<SGPlaylistHeaderHeights> header = (id)controller;
    static const CGFloat kOverBar = 12;
    CGFloat end = header.fullHeaderHeight - header.topAccessoryViewHeight - SGRHeaderInfoBottom;
    CGFloat lift = MAX(0, ceil(end + kOverBar - (CGRectGetMinY(bar) - shift)));
    if ((!SGRPlaylistFullCover() || SGInt(SGRKeyPlaylistDisc, SGRPlaylistDiscOff)) && !fullbleedIn(block.superview)) {
        CGFloat rest = MAX(block.bounds.size.height, [objc_getAssociatedObject(block, &kBlockHeightKey) doubleValue]);
        lift = MIN(lift, MAX(0, floor(rest - SGRHeaderInfoBottom - [info contentHeightForWidth:width])));
    }
    if (shift == 0) objc_setAssociatedObject(root, &kLiftKey, @(lift), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return lift;
}

static CGFloat stackedHeight(SGRHeaderInfo *info, UIView *block, CGFloat height, CGFloat width) {
    if ((!sg_creatorLine || !sg_description) && block.traitCollection.userInterfaceIdiom == UIUserInterfaceIdiomPhone &&
        !SGRPlaylistFullCover() &&
        SGRFindByIdentifier(block.superview, @"Components.Header.UI.ArtworkImage", &kCoverKey))
        return MIN(height, [info stackedContentHeightForWidth:width] + SGRHeaderInfoBottom);
    return height;
}

// The block's own content goes, whole, and the redesign's takes its place. Spotify adds to the block as the page
// loads and shows parts of it again when Play is pressed, so everything of Spotify's in it is concealed on every
// pass and again from the block's own pass; concealing is idempotent and costs nothing once done.
static SGRPlaylistHeaderInfo *applyInfo(UIView *block, UIView *headerRoot, UIViewController *headerVC, CGFloat textWidth, CGRect *stacked, BOOL *liked, BOOL styled) {
    // One per page, kept on the header's root: if Spotify ever hands over another block, the same view moves
    // into it rather than a second one being drawn beside the first.
    SGRPlaylistHeaderInfo *info = objc_getAssociatedObject(headerRoot, &kInfoKey);
    if (!info) {
        info = [[SGRPlaylistHeaderInfo alloc] initWithFrame:CGRectZero];
        objc_setAssociatedObject(headerRoot, &kInfoKey, info, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    id model = viewModelOf(headerVC);
    BOOL artistPage = isCollectionArtist(headerRoot);
    BOOL isLiked = !artistPage && SGRPlaylistModelIsLiked(model);
    if (liked) *liked = isLiked;
    // The native block can still sit above its icon during loading. Keep both
    // drawing and touch delivery in the layout that already spans the header.
    SGRWidePane *pane = [SGRWidePane on:SGRPlaylistPageOf(headerRoot)];
    info.leading = pane || SGRSideways(headerRoot);
    info.fillsRow = pane != nil;
    UIView *parent = pane ?: (info.leading || styled || (isLiked && !SGRFindByIdentifier(block.superview, @"Components.Header.UI.ArtworkImage", &kCoverKey) &&
        !fullbleedIn(block.superview)) ? block.superview : block);
    if (!info.sgr_coverBeside && info.superview != parent) {
        if (info.superview) SGLog(@"redesign playlist: the block moved, %@ -> %@", NSStringFromCGRect(info.superview.frame), NSStringFromCGRect(parent.frame));
        [parent addSubview:info];
    }
    else if (info.superview == parent && parent.subviews.lastObject != info) [parent bringSubviewToFront:info];
    for (UIView *sub in block.subviews) {
        if (sub != info) SGRConcealView(sub);
    }
    // The page's width, centered on the screen: Spotify's block is 16pt narrower than the page (386 of 402).
    CGFloat x = -[parent convertPoint:CGPointZero toView:headerRoot].x;
    CGRect room = SGRHeaderRoom(headerRoot);
    CGRect frame = CGRectMake(round(x + room.origin.x), 0, room.size.width, parent.bounds.size.height);
    if (pane) {
        frame = info.frame;
        if (frame.size.width > 0) textWidth = frame.size.width;
    } else if (info.leading) {
        CGFloat findBar = artistPage ? 0 : ((id<SGPlaylistHeaderHeights>)headerVC).topAccessoryViewHeight;
        frame = [parent convertRect:CGRectOffset(SGRSidewaysHeaderIn(headerRoot).text, 0, findBar) fromView:headerRoot];
        textWidth = frame.size.width;
    }
    showPlaylist(info, block, headerRoot, model, artistPage, isLiked, textWidth);
    // Spotify's block still reserves the hidden metadata. Fit the stacked Card to the
    // remaining lines without moving its top away from the square or enlarging a collapsed header.
    if (styled) {
        if (!isLiked) frame.size.height = MAX(0, MIN(frame.size.height, CGRectGetMaxY(block.frame)));
    } else if (!info.leading) frame.size.height = stackedHeight(info, block, frame.size.height, frame.size.width);
    frame.size.height = MAX(0, frame.size.height - liftOverBar(block, headerRoot, headerVC, info, frame.size.width));
    if (stacked) *stacked = frame;
    if (!info.sgr_coverBeside && !CGRectEqualToRect(info.frame, frame)) info.frame = frame;

    reapplyOnPass(block, &kBlockWatchedKey, block, headerRoot, headerVC);
    // Save arrives after the header has laid out on a playlist opened for the first time, in a row that lays
    // nothing else out: Play's right drew download, or nothing, until the page was opened again (issue #19). The
    // row's own pass is watched too, a plain UIStackView, as the album's and the artist's are.
    reapplyOnPass(SGRFindByIdentifier(block, @"HeaderActionsRow", &kRowKey), &kRowWatchedKey, block, headerRoot, headerVC);
    return info;
}

#pragma mark - the header's pass

// Find on this page and Sort sit above the cover, shown as the page is pulled down. They stay Spotify's own
// controls, so the tap opens Spotify's find page; only the gray box becomes glass.
@interface SGRFindPill : NSObject
@property(nonatomic, weak) UIView *box;
@property(nonatomic, strong) UIView *fieldHost;
@end
@implementation SGRFindPill
- (instancetype)initWithBox:(UIView *)box {
    if ((self = [super init])) {
        _box = box;
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(refresh:)
            name:SGRHeaderButtonsDidChangeNotification object:nil];
    }
    return self;
}
- (void)refresh:(NSNotification *)note {
    static char glassKey;
    UIView *box = self.box;
    CGSize size = box.bounds.size;
    BOOL flat = SGFlag(SGRKeyFlatHeaderButtons, NO);
    if (!flat && (size.width < 1 || size.height < 1)) return;
    UIColor *fill = flat ? SGRFlatControlFill() : UIColor.clearColor;
    if (![box.backgroundColor isEqual:fill]) box.backgroundColor = fill;
    CGFloat radius = MIN(size.width, size.height) / 2;
    if (box.layer.cornerRadius != radius) box.layer.cornerRadius = radius;
    if (flat) {
        UIView *host = _fieldHost ?: box;
        UIView *glass = objc_getAssociatedObject(host, &glassKey);
        SGGlassDetachTouch(glass);
        [glass removeFromSuperview];
        objc_setAssociatedObject(host, &glassKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [_fieldHost removeFromSuperview];
        _fieldHost = nil;
    } else if ([box isKindOfClass:UITextField.class]) {
        // Interactive glass on the field itself competes with Encore's editing gesture.
        if (!_fieldHost) {
            _fieldHost = [UIView new];
            _fieldHost.userInteractionEnabled = NO;
            _fieldHost.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        }
        if (box.subviews.firstObject != _fieldHost) [box insertSubview:_fieldHost atIndex:0];
        if (!CGRectEqualToRect(_fieldHost.frame, box.bounds)) _fieldHost.frame = box.bounds;
        SGRGlassCapsuleInside(_fieldHost, &glassKey, size, NO);
    } else {
        UIView *glass = SGRGlassCapsuleInside(box, &glassKey, size, NO);
        UIControl *button = (id)SGFirstView(box, ^BOOL(UIView *view) {
            return [view isKindOfClass:UIControl.class];
        });
        if (button) SGRGlassBacks(glass, button);
    }
}
@end

static void glassUp(UIView *box, const void *key) {
    if (!box) return;
    SGRFindPill *pill = objc_getAssociatedObject(box, key);
    if (!pill) {
        pill = [[SGRFindPill alloc] initWithBox:box];
        objc_setAssociatedObject(box, key, pill, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [pill refresh:nil];
}

CGFloat SGRPlaylistRestingOffset(UIScrollView *list) {
    static char headerKey, contentKey;
    UIView *header = SGRFindByIdentifier(SGRPlaylistPageOf(list), @"PL.Header", &headerKey);
    UIView *content = SGRFindByIdentifier(header, @"_contentViewContainer", &contentKey);
    if (![content.superview.accessibilityIdentifier isEqual:@"_headerContentContainer"]) return NAN;
    CGFloat full = CGRectGetHeight(header.bounds), reserved = CGRectGetMinY(content.frame);
    if (!isfinite(full) || !isfinite(reserved) || full <= reserved || reserved < 0 ||
        fabs(full - list.adjustedContentInset.top) > 2 || reserved > 200) return NAN;
    return reserved - full;
}

static UIView *applyToolbar(UIView *headerRoot, UIScrollView *scroll) {
    static char kFieldKey, kSortBoxKey, kFieldGlassKey, kSortGlassKey;
    UIView *toolbar = SGRFindByIdentifier(headerRoot, @"Components.Header.UI.Toolbar.Content", &kToolbarKey);
    UIView *field = SGRFindByIdentifier(toolbar, @"Components.Header.UI.Toolbar.SearchField", &kFieldKey);
    SGRPlaylistBindFind(scroll, field);
    if (!toolbar) return nil;
    glassUp(field, &kFieldGlassKey);
    glassUp(SGRFindByIdentifier(toolbar, @"Components.Header.UI.Toolbar.ButtonContainer", &kSortBoxKey), &kSortGlassKey);
    static BOOL logged;
    if (!logged && field.window) {
        logged = YES;
        SGLog(@"redesign playlist: find field %@ in glass, %.0fx%.0f", field.accessibilityLabel,
              field.bounds.size.width, field.bounds.size.height);
    }
    return toolbar;
}

// Two scrims Spotify fades in under the navigation bar as the page scrolls, each tinted with its own color
// for the page rather than the field's: LiquidGlass.gradientContainer (124pt, a child of HeaderLayout) and
// the HeaderNavigationBar's GradientView. On Liked Songs the first is Spotify's blue, a band across the top
// of a black page (trees/continuous/2.txt, 2026-09-18). UIKit's own scroll edge effect is still there under
// the bar and keeps the back button legible, as on Home, Search and Library. Concealed rather than faded:
// Spotify writes their alpha on every step of the scroll, and the navigation bar's with -setHidden:.
static void applyScrims(UIView *headerRoot) {
    SGRConcealView(SGRFindByIdentifier(headerRoot, @"LiquidGlass.gradientContainer", &kScrimKey));
    // A concealed view stays concealed, so the bar is looked for until it is found and then never again:
    // the header lays out on every step of its collapse.
    if (objc_getAssociatedObject(headerRoot, &kBarScrimKey)) return;
    static Class bar;
    if (!bar) bar = NSClassFromString(@"_TtC28EncoreConsumerMobile_BaseKit19HeaderNavigationBar");
    UIView *navigation = firstOfClass(headerRoot, bar);
    for (UIView *sub in navigation.subviews) {
        if (!SGClassNamed(sub.class, @"GradientView")) continue;
        SGRConcealView(sub);
        objc_setAssociatedObject(headerRoot, &kBarScrimKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

// Spotify's color wash goes, so the page's field shows through, and the plane it was drawn on is handed
// back: it is where the hero belongs (applyHero).
//
// The wash is a gradient on a plain view of its own, and that view is painted the base surface. Spotify
// keeps it at alpha 0 on an ordinary playlist, so concealing the gradient was enough; with the Mix feature
// turned on it raises the alpha and the view -- opaque black, drawn after the hero -- covered the picture
// whole (device, trees/continuous/1.txt 2026-09-20, issue #53). So the paint comes off everything on the
// plane as well, which is the same thing the field does to the rest of the page. The hero is left alone:
// the picture is drawn in it.
static void clearBackgroundTree(UIView *view, UIView *hero) {
    if (view == hero) return;
    if (SGClassNamed(view.class, @"GradientView")) {
        SGRConcealView(view);
    } else {
        CGColorRef color = view.layer.backgroundColor;
        if (color && SGIsBaseSurface(color)) view.backgroundColor = UIColor.clearColor;
    }
    for (UIView *child in view.subviews) clearBackgroundTree(child, hero);
}

static UIView *applyBackground(UIView *layout) {
    UIView *container = nil;
    for (UIView *v = layout.superview; v && !container; v = v.superview) {
        for (UIView *sub in v.subviews) {
            if ([sub.accessibilityIdentifier isEqualToString:@"_backgroundViewContainer"]) container = sub;
        }
    }
    UIView *plane = container.subviews.firstObject;
    SGRPlaylistHero *hero = objc_getAssociatedObject(plane, &kHeroKey);
    clearBackgroundTree(container, hero);
    return plane;
}

// The full bleed picture a mix is given instead of the artwork square: a child of the layout, as wide as the
// page and at the top of it.
static UIView *fullbleedIn(UIView *layout) {
    static Class fullbleed;
    if (!fullbleed) fullbleed = NSClassFromString(@"_TtC28EncoreConsumerMobile_BaseKit26HeaderFullbleedCentralView");
    for (UIView *sub in layout.subviews) {
        if ([sub isKindOfClass:fullbleed]) return sub;
    }
    return nil;
}

// The layout holds the cover square and, under it, the block of text and controls: the one child nearly as
// wide as the page. Taken by width, not by being lowest: Liked Songs' layout also holds a 45pt slot for its
// icon, which while the page loads sits below the block, and taken for it the header was drawn twice, once
// in the slot and once in the block (device, 2026-09-18).
//
// A mix's full bleed picture is as wide as the page too, and while the block is still unmeasured it is the
// only child wide enough to be taken for it -- which drew the redesign inside it and concealed the picture
// along with the rest of what it holds, leaving a black hero for good, since concealing does not come undone
// (trees/continuous/3.txt against 4.txt, 2026-09-20). It is never the block, so it is skipped like the cover.
static UIView *blockIn(UIView *layout, UIView *cover, UIView *fullbleed) {
    // On iPad the native content can be constrained to its readable guide: not
    // necessarily 60% of the header, nor centered underneath the artwork.
    if (layout.traitCollection.userInterfaceIdiom == UIUserInterfaceIdiomPad) {
        UIView *owner = SGRFindByIdentifier(layout, @"HeaderActionsRow", &kRowKey);
        while (owner && owner.superview != layout) owner = owner.superview;
        if (owner && owner != cover && owner != fullbleed && !CGRectIsEmpty(owner.bounds)) return owner;
    }
    UIView *block = nil;
    CGFloat wide = layout.bounds.size.width * 0.6;
    for (UIView *sub in layout.subviews) {
        if (sub == cover || sub == fullbleed || [sub isKindOfClass:SGRPlaylistHero.class] ||
            [sub isKindOfClass:SGRHeaderInfo.class] || sub.bounds.size.width < wide) continue;
        if (!block || CGRectGetMinY(sub.frame) > CGRectGetMinY(block.frame)) block = sub;
    }
    return block;
}

@interface SGRLikedBackdrop : UIView
@end

@implementation SGRLikedBackdrop
+ (Class)layerClass { return CAGradientLayer.class; }
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.userInteractionEnabled = NO;
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        CAGradientLayer *wash = (CAGradientLayer *)self.layer;
        wash.colors = @[
            (__bridge id)[UIColor colorWithRed:0.08 green:0.28 blue:0.58 alpha:1].CGColor,
            (__bridge id)[UIColor colorWithRed:0.21 green:0.13 blue:0.44 alpha:1].CGColor,
            (__bridge id)UIColor.blackColor.CGColor
        ];
        wash.locations = @[@0, @0.38, @1];
        wash.startPoint = CGPointMake(0.2, 0);
        wash.endPoint = CGPointMake(0.5, 0.92);
    }
    return self;
}
@end

static void likedBackdrop(UIView *page, BOOL enabled) {
    static char key;
    SGRLikedBackdrop *backdrop = objc_getAssociatedObject(page, &key);
    if (!enabled) {
        if (backdrop) {
            [backdrop removeFromSuperview];
            objc_setAssociatedObject(page, &key, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return;
    }
    if (!page || backdrop) return;
    backdrop = [[SGRLikedBackdrop alloc] initWithFrame:page.bounds];
    // The field may be installed after the header. It always takes index zero.
    UIView *first = page.subviews.firstObject;
    [page insertSubview:backdrop atIndex:[first isKindOfClass:SGRArtworkField.class] ? 1 : 0];
    objc_setAssociatedObject(page, &key, backdrop, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void applyHeader(UIView *layout) {
    UIViewController *headerVC = SGRPlaylistHeaderOf(layout);
    UIView *headerRoot = headerVC.viewIfLoaded;
    if (!headerRoot) return;

    // A playlist's artwork square, or a mix's full bleed picture where there is no square. Either way it is
    // the view the picture is read from and the view that is concealed once the hero is drawing it.
    UIView *fullbleed = fullbleedIn(layout);
    UIView *cover = SGRFindByIdentifier(layout, @"Components.Header.UI.ArtworkImage", &kCoverKey) ?: fullbleed;
    UIView *block = blockIn(layout, cover, fullbleed);
    UIView *plane = applyBackground(layout);
    UIView *page = SGRPlaylistPageOf(layout);
    UIScrollView *scroll = (UIScrollView *)SGFindRemembered(page, &kListKey, ^BOOL(UIView *v) {
        return [v isKindOfClass:UIScrollView.class] &&
            ([v.accessibilityIdentifier isEqualToString:SGRPlaylistListIdentifier] ||
             [v.accessibilityIdentifier isEqualToString:SGRCollectionArtistListIdentifier]);
    });
    SGRWidePane *pane = [SGRWidePane on:page];
    if (pane || (SGRIsWide(page) && [scroll.accessibilityIdentifier isEqual:SGRPlaylistListIdentifier])) {
        static char kFind;
        UIView *find = SGRFindByIdentifier(headerRoot, @"_topAccessoryViewContainer", &kFind);
        pane = [SGRWidePane fit:page songs:!scroll ? @[] : find ? @[scroll, find] : @[scroll] list:scroll];
        SGRPlaylistWideMargins(scroll);
    }
    SGRForgetSideways(headerRoot, ^{
        objc_setAssociatedObject(headerRoot, &kLiftKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(plane, &kRestPlaneKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(block, &kBlockHeightKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(objc_getAssociatedObject(plane, &kHeroKey), &kHeroHeightKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    });
    if (!block) {
        applyHero(layout, nil, nil, plane, nil, 0, 0, CGRectZero, SGRPageClassic, nil, nil, nil);
        return;
    }

    applyScrims(headerRoot);
    CGRect stacked;
    BOOL liked;
    UIView *toolbar = applyToolbar(headerRoot, scroll);
    id model = viewModelOf(headerVC);
    BOOL local = SGRPlaylistModelIsLocalFiles(model);
    UIImage *art = nil;
    UIView *bar = nil;
    if (!cover && plane && isCollectionArtist(headerRoot)) {
        if (SGRPlaylistArtistFit(headerRoot, layout, scroll)) {
            SGRPlaylistArtistTighten((UITableView *)scroll, layout);
            SGRPlaylistArtistSettle(scroll, headerRoot);
            art = SGRPlaylistArtistPhoto(headerRoot, layout);
        } else SGRPlaylistShowPage(layout);
    } else if (!cover && plane && (local || SGRPlaylistModelIsLiked(model))) {
        static char kAccessory;
        bar = SGRFindByIdentifier(page, @"_topAccessoryViewContainer", &kAccessory);
        if (SGRPlaylistLikedFit(headerControllerOf(headerVC), layout, bar.bounds.size.height))
            art = SGRPlaylistDrawnCover(model, layout);
    }
    // Beside the cover a description is cut for the page, not for the column: what the fit measures.
    CGRect room = SGRHeaderRoom(headerRoot);
    CGFloat pageWidth = room.size.width, column = SGRHeaderTextWidth(pageWidth);
    BOOL mayStandBeside = !pane && (cover || art) && SGRCoverBesideEligible(layout);
    SGRPageStyle style = !pane && !SGRSideways(headerRoot) && !local && (cover || art) && plane ? SGRPageStyleFor(SGRKeyPlaylistHeaderStyle) : SGRPageClassic;
    SGRPlaylistHeaderInfo *info = applyInfo(block, headerRoot, headerVC, mayStandBeside ? pageWidth - 2 * 20 : column, &stacked, &liked, style != SGRPageClassic);
    BOOL tabletCover = !pane && (cover || art) && plane && layout.traitCollection.userInterfaceIdiom == UIUserInterfaceIdiomPad;

    // How far the page is pulled down past the top: the plane grows by that much and the block moves with it,
    // so nothing is measured then. Rest is the smallest the plane has been.
    CGFloat planeHeight = plane.bounds.size.height;
    CGFloat restPlane = [objc_getAssociatedObject(plane, &kRestPlaneKey) doubleValue];
    if (planeHeight > 0 && (restPlane <= 0 || planeHeight < restPlane - 0.5)) {
        restPlane = planeHeight;
        objc_setAssociatedObject(plane, &kRestPlaneKey, @(restPlane), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(objc_getAssociatedObject(plane, &kHeroKey), &kHeroHeightKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(block, &kBlockHeightKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    CGFloat stretch = MAX(0, planeHeight - restPlane);
    if (art) stretch = scroll ? MAX(0, -scroll.contentOffset.y - scroll.adjustedContentInset.top + bar.bounds.size.height) : 0;

    // How far into the block the picture reaches: past the block's top by the title and the creator. The
    // block's height only grows (loading the description grows it, collapsing shrinks it).
    CGFloat rest = [objc_getAssociatedObject(block, &kBlockHeightKey) doubleValue];
    if (stretch < 0.5 && block.bounds.size.height > rest) {
        rest = block.bounds.size.height;
        objc_setAssociatedObject(block, &kBlockHeightKey, @(rest), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    CGFloat top = cover ? CGRectGetMinY(cover.frame) : 0;
    CGRect available = CGRectMake(20 + room.origin.x, top, pageWidth - 40,
        CGRectGetMaxY(block.frame) - top - SGRHeaderInfoBottom);
    CGFloat restOffset = SGRPlaylistRestingOffset(scroll);
    info.reservedTopInset = isfinite(restOffset) ? restOffset + scroll.adjustedContentInset.top : 0;
    if (tabletCover) available = besideAvailable(layout, page, plane, available,
        scroll.contentOffset.y + scroll.adjustedContentInset.top - info.reservedTopInset);
    __weak UIView *weakLayout = layout;
    SGRMirrorButton *more = objc_getAssociatedObject(page, &kPinnedMoreKey);
    BOOL wasBeside = info.sgr_coverBeside;
    BOOL needsFallback = liked && !cover && !art;
    BOOL overlay = style || (liked && !cover);
    CGRect beside = [info sgr_coverBesideIn:layout available:!info.leading && (cover || art) ? available : CGRectZero fitHeight:YES
        direction:page.effectiveUserInterfaceLayoutDirection
        stackedParent:pane ?: (overlay || info.leading ? layout : block) stackedFrame:stacked
        more:more download:nil
        refresh:^{ if (weakLayout) applyHeader(weakLayout); }];
    if (pane) {
        [pane layOut:info];
        fitDescription(info, info.bounds.size.width);
        beside = pane.cover;
    } else if (info.leading) {
        SGRSidewaysHeader at = SGRSidewaysHeaderIn(headerRoot);
        beside = CGRectOffset(at.cover, CGRectGetMinX(stacked) - CGRectGetMinX(at.text), CGRectGetMinY(stacked) - CGRectGetMinY(at.text));
    }
    if (info.sgr_coverBeside) style = SGRPageClassic;
    CGRect styled = [info sgr_styleCover:style top:layout.window.safeAreaInsets.top + SGRGlassCircleSize + SGRGrid];
    if (style) beside = [info convertRect:styled toView:layout];
    if (mayStandBeside && !info.sgr_coverBeside) fitDescription(info, column);
    if (wasBeside && !info.sgr_coverBeside) {
        SGRPinnedMore(page, &kPinnedMoreKey, more.hidden ? nil : more.source);
    }
    // A late header inserts the compact title and can move ⋯ into the row between page passes.
    [SGRPlaylistField(page) sgr_layoutPageVeil:page];
    CGSize resting = CGSizeMake(stacked.size.width, stackedHeight(info, block, rest, stacked.size.width) -
        [objc_getAssociatedObject(headerRoot, &kLiftKey) doubleValue]);
    CGFloat reach = [info stackedPlacementForSize:resting pinnedTop:info.pinnedTop].titleTop + SGRHeaderInfoTitleRise;
    likedBackdrop(page, needsFallback);
    CGRect badge = CGRectZero;
    if (info.leading && !cover && !art && (liked || isCollectionArtist(headerRoot))) {
        badge = beside;
    } else if (needsFallback) {
        // The native stack changes its bounds independently during collapse. Anchor to the title instead.
        SGRHeaderPlacement position = [info stackedPlacementForSize:info.bounds.size pinnedTop:info.pinnedTop];
        CGFloat bottom = [info convertPoint:CGPointMake(0, position.titleTop) toView:layout].y - SGRGrid;
        CGFloat side = SGRGlassCircleSize;
        CGFloat x = CGRectGetMidX(layout.bounds) - side / 2;
        CGRect search = SGRVisibleRectInWindow(toolbar);
        // Elastic stretch doesn't create a permanent artwork row between Find and the title.
        if (CGRectIsEmpty(search) ||
            bottom - side - stretch >= CGRectGetMaxY([layout convertRect:search fromView:toolbar.window]) + SGRGrid)
            badge = CGRectMake(x, bottom - side, side, side);
    }
    info.likedBadge = SGRPlaceLikedArtwork(layout, pane ?: layout, badge, info.leading ? SGRRadiusCover : SGRRadiusThumb);
    applyHero(layout, cover, art, plane, block, reach, stretch, beside, style, info, scroll, bar);
    if (!cover && !art && info.window && modelString(model, @"playlistName")) SGRPlaylistShowPage(layout);

    // The header sits over the page's list, which is what scrolls; it moves and collapses as the list does.
    SGRPlaylistHero *hero = objc_getAssociatedObject(plane, &kHeroKey);
    [hero sgr_pinTopScrim];
    if (cover || art) [hero openFrom:layout];
    layout.accessibilityElements = hero && info.sgr_coverBeside ? @[hero, info] : nil;
    if (info.sgr_coverBeside || wasBeside) info.alpha = info.sgr_coverBeside ? plane.superview.alpha : 1;
    [info clipUnderTopBarFollowing:pane ? nil : scroll onPage:page hero:hero];
    SGRHeroVeil *veil = hero.veil;
    if (veil) {
        [veil followScroll:pane ? nil : scroll];
        [veil update];
    }
}

// The content layout of the page `root` belongs to, kept weakly on it: the header lays out on every step of
// its collapse and a walk of its tree each time would be the redesign's own cost.
static UIView *layoutIn(UIView *root) {
    if (!root) return nil;
    static Class content;
    if (!content) content = NSClassFromString(@"_TtC28EncoreConsumerMobile_BaseKit19HeaderContentLayout");
    return SGFindRemembered(root, &kLayoutKey, ^BOOL(UIView *view) {
        return [view isKindOfClass:content];
    });
}

%hook _TtC28EncoreConsumerMobile_BaseKit19HeaderContentLayout
- (void)layoutSubviews {
    %orig;
    if (SGRPlaylistHeaderOf((UIView *)self)) applyHeader((UIView *)self);
}
%end

// The header's own pass catches the parts that fade in rather than being laid out: the find bar, and the
// action buttons as they arrive. The scroll's is where what Spotify fades back in is taken again.
// The play button arrives in the header's foreground plane after the row that replaces it has been laid
// out, so a page opening showed Spotify's green disc in the corner until something else laid the header out
// (device, 2026-09-17). Its own pass is where it goes, and the class is Spotify's own so nothing else pays
// for the check.
%hook _TtC28EncoreConsumerMobile_BaseKit14PlayButtonView
- (void)layoutSubviews {
    %orig;
    UIView *button = (UIView *)self;
    if (![button.accessibilityIdentifier isEqualToString:@"header-play-button"]) return;
    if (SGRPlaylistHeaderOf(button)) {
        concealHeaderPlay(button);
        return;
    }
    // Element can populate the custom view after insertion.
    for (UIView *v = button.superview; v; v = v.superview) {
        if (![v isKindOfClass:UINavigationBar.class]) continue;
        UINavigationItem *item = ((UINavigationBar *)v).topItem;
        if (ownsPlaylistItem(item)) concealBarPlay(item.rightBarButtonItems);
        break;
    }
}
%end

static char kWideHeight, kSquareFitKey;

@interface SGRPlaylistSquareFit : NSObject
@property(nonatomic, weak) UIView *block, *cover;
@property(nonatomic) CGFloat width, blockHeight, over;
@property(nonatomic, strong) id shadowPath;
@end
@implementation SGRPlaylistSquareFit @end

static CGFloat squareOver(SGRPlaylistHeaderInfo *info, CGFloat height) {
    if (height <= 0 || info.bounds.size.width <= 0) return 0;
    return MAX(0, ceil([info stackedContentHeightForWidth:info.bounds.size.width] + SGRHeaderInfoBottom - height));
}

static BOOL wantsSquare(SGRPlaylistHeaderInfo *info) {
    return info.playlistCard && !info.leading && !info.sgr_coverBeside &&
        !SGRPageStyleFor(SGRKeyPlaylistHeaderStyle) &&
        (!SGRPlaylistFullCover() || SGInt(SGRKeyPlaylistDisc, SGRPlaylistDiscOff));
}

static UIView *squareAnchors(UIView *cover, NSLayoutConstraint **cap, NSLayoutConstraint **pin) {
    UIView *block = nil;
    for (NSLayoutConstraint *c in cover.superview.constraints) {
        if (c.firstItem != cover || !c.secondItem) continue;
        if (c.firstAttribute == NSLayoutAttributeWidth && c.relation == NSLayoutRelationLessThanOrEqual) *cap = c;
        if (c.firstAttribute == NSLayoutAttributeTop && c.relation == NSLayoutRelationGreaterThanOrEqual) *pin = c;
        if (c.firstAttribute == NSLayoutAttributeBottom && c.secondAttribute == NSLayoutAttributeTop) block = c.secondItem;
    }
    return *cap ? block : nil;
}

static BOOL squareMisfits(UIViewController *header) {
    UIView *root = header.viewIfLoaded;
    SGRPlaylistSquareFit *fit = objc_getAssociatedObject(header, &kSquareFitKey);
    SGRPlaylistHeaderInfo *info = objc_getAssociatedObject(root, &kInfoKey);
    if (!wantsSquare(info)) return fit != nil;
    UIView *cover = SGRFindByIdentifier(root, @"Components.Header.UI.ArtworkImage", &kCoverKey);
    if (!cover) return fit != nil;
    if (fit.cover != cover) return YES;
    if (!fit.block) {
        NSLayoutConstraint *cap = nil, *pin = nil;
        return squareAnchors(cover, &cap, &pin) != nil;
    }
    return fabs(fit.width - SGRHeaderRoom(root).size.width) > 0.5 ||
        [objc_getAssociatedObject(fit.block, &kBlockHeightKey) doubleValue] > fit.blockHeight + 0.5 ||
        fabs(squareOver(info, fit.blockHeight) - fit.over) > 0.5;
}

// Spotify counts the guide and header again on update. Its square stands on the block, whose
// native height excludes the description. Move the stop by the same amount as the extra text.
static void fitSquare(UIViewController<SGPlaylistHeaderHeights> *header) {
    static char kOriginal, kLimit;
    static const CGFloat kSpotifyTop = 68, kGap = 16;
    UIView *root = header.viewIfLoaded;
    SGRPlaylistHeaderInfo *info = objc_getAssociatedObject(root, &kInfoKey);
    SGRPlaylistSquareFit *last = objc_getAssociatedObject(header, &kSquareFitKey);
    BOOL fits = wantsSquare(info);
    if (!fits && !last) return;
    UIView *cover = fits ? SGRFindByIdentifier(root, @"Components.Header.UI.ArtworkImage", &kCoverKey) : last.cover;
    SGRPlaylistSquareFit *fit = fits && cover ? [SGRPlaylistSquareFit new] : nil;
    fit.cover = cover;
    fit.width = SGRHeaderRoom(root).size.width;
    objc_setAssociatedObject(header, &kSquareFitKey, fit, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSLayoutConstraint *cap = nil, *pin = nil;
    fit.block = squareAnchors(cover, &cap, &pin);
    if (!cap) return;
    NSNumber *own = objc_getAssociatedObject(cap, &kOriginal);
    if (!own) objc_setAssociatedObject(cap, &kOriginal, own = @(cap.constant), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSNumber *stop = objc_getAssociatedObject(pin, &kOriginal);
    if (pin && !stop) objc_setAssociatedObject(pin, &kOriginal, stop = @(pin.constant), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (fit && !fit.block) return;
    fit.blockHeight = [objc_getAssociatedObject(fit.block, &kBlockHeightKey) doubleValue];
    fit.over = squareOver(info, fit.blockHeight);
    CGAffineTransform up = CGAffineTransformMakeTranslation(0, -fit.over);
    if (!CGAffineTransformEqualToTransform(cover.transform, up)) cover.transform = up;
    if (pin.constant != stop.doubleValue + fit.over) pin.constant = stop.doubleValue + fit.over;
    CGFloat inset = fits ? SGRSquareCoverSide(0) : own.doubleValue;
    if (cap.constant != inset) cap.constant = inset;
    NSLayoutConstraint *limit = objc_getAssociatedObject(cover, &kLimit);
    if (fits && !limit) {
        limit = [cover.widthAnchor constraintLessThanOrEqualToConstant:SGRSquareCoverSide(CGFLOAT_MAX)];
        objc_setAssociatedObject(cover, &kLimit, limit, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (limit.active != fits) limit.active = fits;
    CGFloat bar = header.topAccessoryViewHeight, height = header.fullHeaderHeight - bar;
    if (!fits) {
        if (!cover.layer.shadowPath) cover.layer.shadowPath = (__bridge CGPathRef)last.shadowPath;
        SGRPlaylistRaiseFixed(cover.superview, height, bar, 0);
        return;
    }
    fit.shadowPath = (__bridge id)cover.layer.shadowPath ?: (last.cover == cover ? last.shadowPath : nil);
    if (cover.layer.shadowPath) cover.layer.shadowPath = nil;
    CGFloat blockTop = fit.blockHeight > 0 ? height - fit.blockHeight - fit.over : kSpotifyTop + fit.width + own.doubleValue + kGap;
    CGFloat extra = MAX(0, SGRSquareCoverTop(fit.width) + SGRSquareCoverSide(fit.width) + kGap - blockTop);
    SGRPlaylistRaiseFixed(cover.superview, height, bar, extra);
    if (extra > 0) {
        header.fullHeaderHeight += extra;
        header.layoutGuideHeightConstraint.constant += extra;
    }
    UIView *art = cover.subviews.lastObject;
    art.layer.cornerRadius = SGRRadiusHeaderCover;
    art.layer.cornerCurve = kCACornerCurveContinuous;
    art.clipsToBounds = YES;
}

static CGFloat wideHeight(UIViewController<SGPlaylistHeaderHeights> *header) {
    UIView *page = SGRPlaylistPageOf(header.viewIfLoaded);
    if (![SGRWidePane on:page]) return 0;
    static const CGFloat kAboveFirst = 16;
    return MAX(1, SGRWideSongsTop(page) - kAboveFirst + header.topAccessoryViewHeight);
}

%hook SPTFreeTierPlaylistEncoreHeaderViewController
- (void)viewDidLayoutSubviews {
    %orig;
    UIView *layout = layoutIn(((UIViewController *)self).viewIfLoaded);
    if (layout) applyHeader(layout);
    UIViewController<SGPlaylistHeaderHeights> *header = (id)self;
    if (fabs(wideHeight(header) - [objc_getAssociatedObject(header, &kWideHeight) doubleValue]) <= 0.5) {
        if (squareMisfits(header)) [header update];
        return;
    }
    [header update];
    dispatch_async(dispatch_get_main_queue(), ^{
        UIScrollView *list = header.parentScrollView;
        if ([list isKindOfClass:UICollectionView.class]) [((UICollectionView *)list).collectionViewLayout invalidateLayout];
    });
}

// What the page's model says changes without a layout pass of the header's: the saves count comes in after the
// page opens (0, then 4647, device 2026-09-18), and a Save or an edit to the name updates it again.
- (void)update {
    UIViewController<SGPlaylistHeaderHeights> *header = (id)self;
    CGFloat height = wideHeight(header);
    if (height > 0 || objc_getAssociatedObject(header, &kWideHeight)) {
        NSNumber *wide = height > 0 ? @(height) : nil;
        objc_setAssociatedObject(header, &kWideHeight, wide, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(header.headerController, &kWideHeight, wide, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [header.headerController headerHeightDidChange:header.headerController.minimumHeaderHeight];
    }
    %orig;
    if (height > 0) {
        header.fullHeaderHeight = height;
        header.layoutGuideHeightConstraint.constant = height;
    }
    UIView *layout = layoutIn(((UIViewController *)self).viewIfLoaded);
    if (layout) applyHeader(layout);
    fitSquare(header);
}

%end

%hook SPTFreeTierPlaylistEncoreBaseHeaderControllerImplementation
- (double)minimumHeaderHeight {
    double least = %orig;
    NSNumber *wide = objc_getAssociatedObject(self, &kWideHeight);
    return wide ? MIN(least, wide.doubleValue - SGRGrid) : least;
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    sg_barPlayContent = SGFileprivateViewClass("_TtC35NavigationUI_PlayButtonAnchoringKitP33_40EB37F091A87E4BD2B6ABB8A1ED66A520BarButtonContentView", UIView.class);
    sg_coverViewer = SGEnabled(SGRKeyPlaylistCoverViewer);
    sg_creatorLine = SGEnabled(SGRKeyPlaylistCreatorLine);
    sg_creatorPicture = SGEnabled(SGRKeyPlaylistCreatorPicture);
    sg_description = SGEnabled(SGRKeyPlaylistDescription);
    %init;
    SGRequireClasses(@[
        @"_TtC28EncoreConsumerMobile_BaseKit19HeaderContentLayout",
        @"SPTFreeTierPlaylistEncoreHeaderViewController",
        @"_TtC28EncoreConsumerMobile_BaseKit14PlayButtonView",
    ]);
}
