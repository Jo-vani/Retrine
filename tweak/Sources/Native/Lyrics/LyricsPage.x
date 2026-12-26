// The full screen lyrics page on glass ("Glass lyrics" on the Lyrics page): the card under the player
// reads as having grown to the screen (Native/Player/LyricsCard.x).
//
// Page (trees/lyrics.txt): a page of its own, presented over the player by a
// _UIOverFullscreenPresentationController, which is why the card's glass stops at the card's edge.
// Tome_PageTemplateImpl paints the template view #121212 and FullscreenView paints itself the
// album color on top, both opaque; clearing them lets the player's blurred artwork through.
//
// The album color is the stubborn one: it arrives per track, after the page has laid out, and it
// comes back through a path Native/Appearance/Repaint.x never sees, so a sweep at layout time loses the race.
// FullscreenView is asked not to keep it at all instead. The pane goes inside FullscreenView, in
// front of whatever that view still fills itself with, rather than behind the whole page.
//
// And under either kind of page, with glass or without, the footer's credit opens the pages it links to.
#import "Core/SGCore.h"
#import "Native/Player/NowPlaying.h"
#import "Native/Appearance/Repaint.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/LyricsPiP/LyricsPiP.h"
#import "Shared/Player/PlayerState.h"
#import <objc/runtime.h>

static char kPageGlassKey, kPageRefreshKey, kFailureRefreshKey, kPiPRefreshKey;

@interface SGLyricsFailureButton : UIButton <SGPlayerStateObserver>
@end
@implementation SGLyricsFailureButton
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    [self setTitle:SGL(@"settings.lyrics.load_failed", @"Couldn't load lyrics · Retry") forState:UIControlStateNormal];
    self.titleLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    self.titleLabel.adjustsFontForContentSizeCategory = YES;
    self.titleLabel.numberOfLines = 0;
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    [self setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    self.backgroundColor = [UIColor.blackColor colorWithAlphaComponent:0.85];
    self.layer.cornerRadius = 16;
    [self addTarget:self action:@selector(retryLyrics) forControlEvents:UIControlEventTouchUpInside];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(refresh) name:SGKaraokeLinesKeptNotification object:nil];
    SGAddPlayerStateObserver(self);
    [self applyRefresh];
    return self;
}
- (void)applyRefresh {
    NSString *track = SGKaraokePlayingTrack();
    self.hidden = !SGLyricsLoadFailed(track);
    self.enabled = !SGKaraokeLooking(track);
}
- (void)refresh {
    if (!SGViewForegroundActive(self)) {
        SGViewDeferRefresh(self, &kFailureRefreshKey, ^(UIView *host) {
            [(SGLyricsFailureButton *)host applyRefresh];
        });
        return;
    }
    SGViewClearPendingRefresh(self, &kFailureRefreshKey);
    [self applyRefresh];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    SGViewFlushPendingRefresh(self, &kFailureRefreshKey);
}
- (void)retryLyrics { SGLyricsRetry(SGKaraokePlayingTrack()); [self refresh]; }
- (void)playerStateDidChange:(SPTPlayerState *)state { [self refresh]; }
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
@end

static char kFailureButtonKey;
static void addFailureButton(UIView *page) {
    if (!page.window) return;
    SGLyricsFailureButton *button = objc_getAssociatedObject(page, &kFailureButtonKey);
    if (!button) {
        button = [[SGLyricsFailureButton alloc] initWithFrame:CGRectZero];
        button.translatesAutoresizingMaskIntoConstraints = NO;
        [page addSubview:button];
        [NSLayoutConstraint activateConstraints:@[
            [button.centerYAnchor constraintEqualToAnchor:page.centerYAnchor],
            [button.leadingAnchor constraintEqualToAnchor:page.safeAreaLayoutGuide.leadingAnchor constant:24],
            [button.trailingAnchor constraintEqualToAnchor:page.safeAreaLayoutGuide.trailingAnchor constant:-24],
            [button.heightAnchor constraintGreaterThanOrEqualToConstant:64]
        ]];
        objc_setAssociatedObject(page, &kFailureButtonKey, button, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

// Our own control, below Spotify's header controls, not an arranged subview of an Encore stack.
@interface SGLyricsPiPButton : UIButton
@end
@implementation SGLyricsPiPButton
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.backgroundColor = [UIColor.blackColor colorWithAlphaComponent:0.65];
    self.tintColor = UIColor.whiteColor;
    self.layer.cornerRadius = 22;
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    [self addTarget:self action:@selector(togglePiP) forControlEvents:UIControlEventTouchUpInside];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(updatePiP) name:SGLyricsPiPDidChangeNotification object:nil];
    [self applyPiP];
    return self;
}
- (void)applyPiP {
    BOOL close = SGLyricsPiPActive() || SGLyricsPiPStarting();
    [self setImage:[UIImage systemImageNamed:close ? @"pip.exit" : @"pip.enter"] forState:UIControlStateNormal];
    self.accessibilityLabel = close ? SGL(@"settings.lyrics.pip.close", @"Close Picture in Picture")
                                   : SGL(@"settings.lyrics.pip.show", @"Show in Picture in Picture");
}
- (void)updatePiP {
    if (!SGViewForegroundActive(self)) {
        SGViewDeferRefresh(self, &kPiPRefreshKey, ^(UIView *host) {
            [(SGLyricsPiPButton *)host applyPiP];
        });
        return;
    }
    SGViewClearPendingRefresh(self, &kPiPRefreshKey);
    [self applyPiP];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    SGViewFlushPendingRefresh(self, &kPiPRefreshKey);
}
- (void)togglePiP { SGLyricsPiPToggle(self); }
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
@end

static char kPiPButtonKey;
static void addPiPButton(UIView *page) {
    if (!SGLyricsPiPEnabled() || !page.window) return;
    SGLyricsPiPButton *button = objc_getAssociatedObject(page, &kPiPButtonKey);
    if (!button) {
        button = [[SGLyricsPiPButton alloc] initWithFrame:CGRectZero];
        button.translatesAutoresizingMaskIntoConstraints = NO;
        [page addSubview:button];
        [NSLayoutConstraint activateConstraints:@[
            [button.trailingAnchor constraintEqualToAnchor:page.safeAreaLayoutGuide.trailingAnchor constant:-16],
            [button.topAnchor constraintEqualToAnchor:page.safeAreaLayoutGuide.topAnchor constant:64],
            [button.widthAnchor constraintEqualToConstant:44], [button.heightAnchor constraintEqualToConstant:44]
        ]];
        objc_setAssociatedObject(page, &kPiPButtonKey, button, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

// Up to the presentation: the template views in between paint themselves opaque once, at setup.
// Only the chain is cleared, not the subtree -- nothing else on the page is painted.
static UIView *clearAncestors(UIView *view) {
    UIView *top = view;
    for (UIView *v = view; v && ![v isKindOfClass:UIWindow.class]
            && !SGClassStartsWith(v.class, @"UITransition"); v = v.superview) {
        if (v.layer.backgroundColor) v.layer.backgroundColor = NULL;
        top = v;
    }
    return top;
}

static void applyNativeLyricsPage(UIView *host) {
    addPiPButton(host);
    addFailureButton(host);
    UIView *retry = objc_getAssociatedObject(host, &kFailureButtonKey);
    UIView *pip = objc_getAssociatedObject(host, &kPiPButtonKey);
    NSArray *children = host.subviews;
    if (pip && (!retry ? children.lastObject != pip :
        (children.count < 2 || children[children.count - 2] != pip || children.lastObject != retry))) {
        [host bringSubviewToFront:pip];
    }
    if (retry && host.subviews.lastObject != retry) [host bringSubviewToFront:retry];
    if (!SGFlag(SGKeyLyricsCard, NO)) return;
    if (host.bounds.size.height < 200) return;

    sg_lyricsPageRoot = clearAncestors(host);

    UIView *glass = SGGlassFor(host, &kPageGlassKey);
    // Dark whatever the system is set to, as the player's header panes are (Native/Player/Player.x):
    // light glass under white lyrics otherwise, on a phone in light mode.
    if (glass.overrideUserInterfaceStyle != UIUserInterfaceStyleDark) glass.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    glass.frame = host.bounds;
    glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    // Full bleed, so the shape is spelled out: a fresh pane does not promise square corners.
    SGShapeGlass(glass, 0, NO);
}

%hook _TtC32Lyrics_FullscreenElementPageImpl14FullscreenView
// A color kept here is re-applied whenever UIKit feels like it, so it is refused outright.
- (void)setBackgroundColor:(UIColor *)color {
    static dispatch_once_t once;
    dispatch_once(&once, ^{ SGLog(@"lyrics page paints itself %@ through UIView", color); });
    %orig(SGFlag(SGKeyLyricsCard, NO) ? nil : color);
}

- (void)didMoveToWindow {
    %orig;
    SGLyricsPiPLyricsPageMoved((UIView *)self);
    SGViewFlushPendingRefresh((UIView *)self, &kPageRefreshKey);
}

- (void)layoutSubviews {
    %orig;
    UIView *host = (UIView *)self;
    if (!SGViewForegroundActive(host)) {
        SGViewDeferRefresh(host, &kPageRefreshKey, ^(UIView *page) {
            applyNativeLyricsPage(page);
        });
        return;
    }
    SGViewClearPendingRefresh(host, &kPageRefreshKey);
    applyNativeLyricsPage(host);
}
%end

#pragma mark - the credit

// The footer under the page's lines ("Lyrics provided by ..."), which names the source of the page's text
// (Shared/LyricsSources/LyricsHook.x). A credit that links to the people who made the lines (SpicyLyrics.m)
// opens their pages from a tap on it; any other footer's tap never begins, and passes on to Spotify.
static NSString *footerText(UIView *view) {
    if ([view isKindOfClass:UILabel.class] && ((UILabel *)view).text.length) return ((UILabel *)view).text;
    for (UIView *child in view.subviews) {
        NSString *text = footerText(child);
        if (text) return text;
    }
    return nil;
}

@interface SGFooterCreditTap : UITapGestureRecognizer <UIGestureRecognizerDelegate>
@end

@implementation SGFooterCreditTap

- (instancetype)init {
    if (!(self = [super initWithTarget:nil action:NULL])) return nil;
    [self addTarget:self action:@selector(open)];
    self.delegate = self;
    return self;
}

- (NSArray<SGLyricsLink *> *)links {
    NSString *text = footerText(self.view) ?: self.view.accessibilityLabel;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ SGLog(@"lyrics page: its footer reads \"%@\"", text); });
    return SGLyricsCreditLinks(text);
}

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)recognizer {
    return [self links].count > 0;
}

- (void)open {
    SGLyricsOpenCreditLinks([self links], self.view);
}

@end

static char kCreditTapKey;

static void tapForCredit(UIView *footer) {
    if (!footer.window || objc_getAssociatedObject(footer, &kCreditTapKey)) return;
    SGFooterCreditTap *tap = [SGFooterCreditTap new];
    [footer addGestureRecognizer:tap];
    footer.userInteractionEnabled = YES;
    objc_setAssociatedObject(footer, &kCreditTapKey, tap, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

// The footer as the lyrics page draws it, under the card's text, and under the sing-along page's.
%hook _TtC22Lyrics_TextElementImpl16LyricsFooterView
- (void)didMoveToWindow {
    %orig;
    tapForCredit((UIView *)self);
}
%end

%hook _TtC24Lyrics_TextComponentImpl16LyricsFooterView
- (void)didMoveToWindow {
    %orig;
    tapForCredit((UIView *)self);
}
%end

%hook _TtC31Lyrics_TextElementSingalongImpl16LyricsFooterView
- (void)didMoveToWindow {
    %orig;
    tapForCredit((UIView *)self);
}
%end

%ctor {
    if (!SGNativeUI()) return;
    %init;
    SGRequireClasses(@[@"_TtC32Lyrics_FullscreenElementPageImpl14FullscreenView", @"_TtC22Lyrics_TextElementImpl16LyricsFooterView",
                       @"_TtC24Lyrics_TextComponentImpl16LyricsFooterView"]);
}
