// Player redesign: the player turns sideways with the phone onto a landscape screen of its own, laid out as the Music
// app's is and in the shares of michaelmelita1's design (PR 199). The cover, or its clip, fills the screen's leading
// side from edge to edge and fades into the field (PlayerLandscapeCover.m). The trailing side has the title and the
// artist with the add button and the ⋯, then the progress bar, the controls and the volume, or the lyrics in their
// place, and the lyrics, Connect and queue buttons along the bottom.
//
// It is a second face of the portrait player, which goes on under it: whether the lyrics are open is the portrait
// player's to say (SGRPlayerLyricsOpen), and what only Spotify's buttons do, this screen's fire there. Once it is
// opaque the portrait player's field, clip, visualizer and lines hold still (SGRPlayerLandscapeCovers).
//
// Over the lyrics the buttons fade after a few seconds without a touch, by the portrait player's rules: a tap or a
// scroll back brings them, a tap on a timed line seeks. "Exit Full Screen" at the top of the ⋯ menu turns the screen
// back to portrait, as VoiceOver's escape does, for a phone held flat or on its side; the screen stays shut then until
// the phone has stood upright again. Anything Spotify presents turns it back too, since Spotify lays its screens out
// upright.
//
// Spotify's iPhone Info.plist allows portrait only, and UIKit asks the app delegate's
// -application:supportedInterfaceOrientationsForWindow: in its place where there is one. So the delegate
// answers landscape for this screen's own window and portrait for every other, and the scene is asked to
// turn while the window is up. With Landscape app on the answers are those of Pages/AppLandscape.x.
#import <objc/runtime.h>
#import <objc/message.h>
#import "Core/SGCore.h"
#import "Shared/AnimatedArtwork/SGAlbumCovers.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Lyrics/SGRKaraokeView.h"
#import "Redesigned/Lyrics/LyricsTools.h"
#if SG_CLOVER
#import "Redesigned/ShaderPort/SGRShaderPlayer.h"
#endif
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsPiP/LyricsPiPOverlay.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"
#import "Shared/Player/PlayerEvents.h"
#import "Shared/CustomVideo/CustomVideo.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/PlayerVoice.h"
#import "Shared/VitrineDJ/VitrineDJ.h"
#import "Shared/Player/TrackArtists.h"
#import "Player.h"
#import "PlayerCoverCD.h"
#import "PlayerQueue.h"
#import "Redesigned/ContextMenu/ContextMenu.h"
#import "Redesigned/Kit/SGROrientation.h"
#import "Redesigned/Kit/SGRSideways.h"
#import "Redesigned/Kit/SGRRefinements.h"
#import "Shared/SpotifyControls/SGControlActivation.h"
#import "Shared/Navigation/Links.h"
#import "Shared/TrackColors/TrackColors.h"
#import "Settings/SGModPage.h"
#import "Redesigned/Lyrics/SGRSingButton.h"
#import "Shared/Haptics/Haptics.h"
#import "Shared/Sing/Sing.h"
#import "PlayerLandscape.h"
#import "PlayerSides.h"
#import "PlayerLyricLine.h"
#import "SGRLyricLine.h"
#import "PlayerChorus.h"

// The trailing column, as shares of the screen's width, and the rows on it, as shares of its height. A screen taller
// than an iPhone's keeps the rows this close together in its middle, the last one at its bottom.
static const CGFloat kColumnLeft = 0.495, kColumnRight = 0.944, kTallest = 480;
static const CGFloat kHeadRow = 0.222, kBarRow = 0.372, kPlayRow = 0.524, kPlayRowAlone = 0.6, kVolumeRow = 0.675, kFootRow = 0.862;
static const CGFloat kLinesHeadRow = 0.135, kLinesTop = 0.235, kLinesBottom = 0.815, kAloneTop = 0.06, kAloneBottom = 0.95;
static const CGFloat kSidesAnchor = 0.36, kLyricsButtons = 34, kVolumeInset = 7, kLineGap = 4;
static const CGFloat kCoverShare = 0.93;   // of the column's left: the picture is no wider than this
static const CGFloat kButton = 44, kBarTouch = 52, kVolumeHeight = 32, kHeadGap = 46, kCloseDrag = 60;
static const CGFloat kPlaySize = 38, kSkipSize = 28, kJumpSize = 26, kModeSize = 18, kFootSize = 20, kMoreSize = 20, kAddSize = 22;
static const NSTimeInterval kLandscapeRest = 4, kProgressTick = 0.5;
static const double kJump = 15;   // seconds, an episode's two buttons
static char kAddKey, kShuffleKey, kRepeatKey, kCloseKey, kQueueKey;

static UIWindow *sg_window;
static __weak UIWindow *sg_opaqueWindow;

BOOL SGRPlayerLandscapeCovers(UIWindow *window) {
    return sg_opaqueWindow && window && sg_opaqueWindow.windowScene == window.windowScene && window.windowLevel < sg_opaqueWindow.windowLevel;
}

static void didReveal(UIWindow *window) {
    if (!window || window != sg_window || window == sg_opaqueWindow) return;
    sg_opaqueWindow = window;
    [NSNotificationCenter.defaultCenter postNotificationName:SGRPlayerVisibilityDidChangeNotification object:nil];
}
// Shut from the screen: turning the phone again does not reopen it until it has stood upright.
static BOOL sg_shut;
static BOOL sg_manual, sg_waitingForTilt, sg_generatingOrientation, sg_active;
static void syncOrientationWatch(void);
// Spotify's player (NowPlayingViewController) once laid out in a window, until it goes: the screen goes up in its
// scene, and only while it is on screen.
static __weak UIViewController *sg_player;
static __weak UIViewController *sg_dismissingPlayer;

BOOL SGRIsLandscapePlayer(UIWindow *window) {
    return window && window == sg_window;
}

static BOOL isPad(void) {
    return UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPad;
}

static BOOL spotifyTurns(void) {
    UIWindow *window = sg_window ?: sg_player.viewIfLoaded.window;
    return isPad() || (window.traitCollection.userInterfaceIdiom == UIUserInterfaceIdiomPhone && SGRWideBothWays(window.bounds.size));
}

static CGRect divisionIn(UIView *view) {
    SEL regions = NSSelectorFromString(@"reservedRegionsOfKind:options:");
    if (![view respondsToSelector:regions]) return CGRectZero;
    id kind = ((id (*)(id, SEL))objc_msgSend)(NSClassFromString(@"UIViewReservedRegionKind"), NSSelectorFromString(@"divisionRegionKind"));
    const NSUInteger includeInactive = 1;
    for (id region in ((NSArray *(*)(id, SEL, id, NSUInteger))objc_msgSend)(view, regions, kind, includeInactive)) {
        CGRect frame = [[region valueForKey:@"frame"] CGRectValue];
        if (frame.size.height > frame.size.width) return frame;
    }
    return CGRectZero;
}

static SGRPlayerSides playerSides(UIView *view) {
    CGSize size = view.bounds.size;
    UIEdgeInsets safe = view.safeAreaInsets;
    CGRect fold = SGRWideBothWays(size) ? divisionIn(view) : CGRectZero;
    return SGRPlayerSidesFor(size.width, size.height, safe.top, safe.left, safe.right, CGRectGetMinX(fold), CGRectGetMaxX(fold));
}

static BOOL needsSeparateSides(void) {
    // Expanded iPad players already have live, resizable lyrics/queue columns in PlayerLyrics.x.
    UIView *host = sg_player.viewIfLoaded;
    return SGRPlayerLyricsOpen() && !SGRPlayerTwoColumns() && playerSides(host.window).two;
}

static void followPlayer(void);

// Whether the player has closed onto an app that turns with the phone, which is on its side already (Pages/AppLandscape.x).
static BOOL closedOntoTurningApp(void) {
    return SGRAppTurns() && !SGPlayerIsOpen();
}

// What the scene goes back to. An iPad's Spotify turns by itself.
static UIInterfaceOrientationMask wayBack(void) {
    if (closedOntoTurningApp()) return UIInterfaceOrientationMaskAllButUpsideDown;
    return spotifyTurns() ? UIInterfaceOrientationMaskAll : UIInterfaceOrientationMaskPortrait;
}

static UIControl *spotifyControl(NSString *identifier, const void *key) {
    UIView *view = SGRFindByIdentifier(SGRPlayerSpotifyView(), identifier, key);
    return [view isKindOfClass:UIControl.class] ? (UIControl *)view : nil;
}

static UIControl *addControl(void) { return spotifyControl(@"Components.UI.AddToButton", &kAddKey); }
static NSString *addSymbol(BOOL saved) {
    return SGRPlainCheckOn() ? (saved ? @"checkmark" : @"plus") : (saved ? @"checkmark.circle.fill" : @"plus.circle");
}
static UIControl *shuffleControl(void) { return spotifyControl(@"Components.UI.ShuffleButton", &kShuffleKey); }
static UIControl *closeControl(void) { return spotifyControl(@"now-playing-minimize-button", &kCloseKey); }
static UIControl *repeatControl(void) { return spotifyControl(@"Nowplaying-RepeatButton", &kRepeatKey); }

static id<SPTPlayer> player(void) {
    id player = SGKaraokePlayer();
    return [player respondsToSelector:@selector(pause:)] ? player : nil;
}

#pragma mark - the screen

@interface SGRLandscapeLyricsController : UIViewController <SGPlayerStateObserver, UIGestureRecognizerDelegate>
@end

@implementation SGRLandscapeLyricsController {
    SGRArtworkField *_field;
    UIView *_backdrop;
    SGRPlayerBackgroundKind _background;
    CGSize _laidOutSize;
    UIView *_scrim;
    BOOL _visible, _closing, _cinema, _right, _lyricsFirst, _tapOnly, _awake;
    SGRPlayerCoverCDView *_cd;
    UIButton *_close, *_more;
    UILabel *_clock;
    NSTimer *_clockTimer;
    NSArray<UIButton *> *_actions;
    UITapGestureRecognizer *_hide;   // only while the controls are up
    BOOL _inactive, _sceneBackgrounded;
    SGRLandscapeCover *_cover;
    SGMarqueeLabel *_title, *_artist;
    SGRGlyphButton *_add, *_refuse;
    UIView *_controls;               // everything the lyrics take the place of
    UIView *_transport;
    SGRPlayerScrubber *_scrubber;
    SGRChorusButton *_chorus;
    SGRProgressLyricLine *_line;
    SGRPlayerSides _sides;
    SGRGlyphButton *_shuffle, *_previous, *_play, *_next, *_repeat;
    UIView *_volume;
    SGRGlyphButton *_lyricsButton, *_route, *_queue;
    UILabel *_routeName;
    UIView *_stage;                  // the lines' own view: the karaoke view dims every sibling it has
    SGRKaraokeView *_lyrics;         // made the first time they are open, and kept
    BOOL _lines, _skipFirst;
    BOOL _alone;                     // and the buttons are away
    BOOL _touching, _episode;
    NSString *_uri;                  // the track _artist is of
    NSTimer *_rest, *_progress;
    UITapGestureRecognizer *_wake;
}

// Portrait once the screen is on its way out, or the scene could not turn back while it fades.
- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    if (spotifyTurns()) return UIInterfaceOrientationMaskAll;
    return sg_window.rootViewController == self ? UIInterfaceOrientationMaskLandscape : wayBack();
}

- (BOOL)prefersStatusBarHidden {
    return YES;
}

- (BOOL)prefersHomeIndicatorAutoHidden {
    return YES;
}

// A glyph in a 44pt square, so the touch is as large as the default control whatever the glyph's size.
static UIButton *controlButton(NSString *symbol, CGFloat size, NSString *label, SEL action, id target) {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setImage:[UIImage systemImageNamed:symbol withConfiguration:
        [UIImageSymbolConfiguration configurationWithPointSize:size weight:UIImageSymbolWeightBold]] forState:UIControlStateNormal];
    button.tintColor = UIColor.whiteColor;
    button.accessibilityLabel = label;
    [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)applyFonts {
    _title.font = SGRPlayerTitleFont(UIContentSizeCategoryExtraExtraExtraLarge);
    _artist.font = SGRPlayerArtistFont(UIContentSizeCategoryExtraExtraExtraLarge);
    _routeName.font = SGCategoryCappedFont(UIFontTextStyleCaption1, UIFontWeightSemibold, UIContentSizeCategoryExtraLarge);
    _routeName.textColor = SGRSecondary();
}

- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    [self applyFonts];
    [self updateTitleForState:SGPlayerState()];
    [self.view setNeedsLayout];
}

- (SGRGlyphButton *)button:(NSString *)symbol size:(CGFloat)size label:(NSString *)label in:(UIView *)host tap:(void (^)(SGRLandscapeLyricsController *screen))tap {
    SGRGlyphButton *button = [SGRGlyphButton buttonWithSymbol:symbol pointSize:size title:label];
    __weak SGRLandscapeLyricsController *weakSelf = self;
    button.onTap = ^{
        SGRLandscapeLyricsController *screen = weakSelf;
        if (screen) tap(screen);
    };
    [host addSubview:button];
    return button;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    UIView *view = self.view;
    view.backgroundColor = UIColor.blackColor;
    // Spotify's player is still there under the screen.
    view.accessibilityViewIsModal = YES;

    // The player's own field behind the screen, so the colors carry over from the portrait player.
    _field = [[SGRArtworkField alloc] initWithFrame:view.bounds];
    _field.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _field.showsBackdrop = YES;
    [view addSubview:_field];
    _cover = [SGRLandscapeCover new];
    [view addSubview:_cover];
    _scrim = [[UIView alloc] initWithFrame:view.bounds];
    _scrim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _scrim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.62];
    _scrim.userInteractionEnabled = NO;
    [view addSubview:_scrim];
    [self artworkChanged];

    _stage = [UIView new];
    _stage.alpha = 0;
    _controls = [[UIView alloc] initWithFrame:view.bounds];
    _controls.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [view addSubview:_controls];

    _title = [SGMarqueeLabel new];
    _title.textColor = UIColor.whiteColor;
    _artist = [SGMarqueeLabel new];
    [view addSubview:_title];
    [view addSubview:_artist];
    _add = [self button:addSymbol(NO) size:kAddSize label:SGL(@"settings.player.hide.add_to_playlist.title", @"Add to playlist") in:view tap:^(SGRLandscapeLyricsController *screen) {
        SGRActivate(addControl());
        [screen readButtonsLater];
    }];
    _refuse = [self button:@"xmark" size:kAddSize label:SGL(@"settings.dj.retrine.refuse", @"Not this song") in:view tap:^(SGRLandscapeLyricsController *screen) {
        SGVitrineDJRefuse();
    }];
    _refuse.hidden = YES;
    _close = controlButton(@"arrow.down.right.and.arrow.up.left", 17, SGL(@"player.landscape.exit", @"Exit Full Screen"), @selector(turnBack), self);
    [self.view addSubview:_close];

    _clock = [UILabel new];
    _clock.font = [UIFont monospacedDigitSystemFontOfSize:21 weight:UIFontWeightMedium];
    _clock.textColor = UIColor.whiteColor;
    _clock.adjustsFontSizeToFitWidth = YES;
    [view addSubview:_clock];
    _hide = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(rest)];
    _hide.delegate = self;
    [self.view addGestureRecognizer:_hide];
    _scrubber = [SGRPlayerScrubber new];
    _scrubber.seeked = ^(double seconds) { SGKaraokeSeek(lround(seconds * 1000)); };
    [_controls addSubview:_scrubber];
    _chorus = [SGRChorusButton new];
    [_chorus addTarget:_scrubber action:@selector(forgetSeek) forControlEvents:UIControlEventTouchUpInside];
    [_controls addSubview:_chorus];
    if (SGRPlayerLyricLineOn()) {
        _line = [SGRProgressLyricLine new];
        [_controls addSubview:_line];
    }
    _transport = [UIView new];
    [_controls addSubview:_transport];
    _shuffle = [self button:@"shuffle" size:kModeSize label:SGL(@"settings.player.ipad.shuffle", @"Shuffle") in:_transport tap:^(SGRLandscapeLyricsController *screen) {
        SGRActivate(shuffleControl());
    }];
    _repeat = [self button:@"repeat" size:kModeSize label:SGL(@"settings.player.ipad.repeat", @"Repeat") in:_transport tap:^(SGRLandscapeLyricsController *screen) {
        SGRActivate(repeatControl());
    }];
    _previous = [self button:@"backward.fill" size:kSkipSize label:SGL(@"settings.gestures.action.previous", @"Previous track") in:_transport tap:^(SGRLandscapeLyricsController *screen) { [screen skip:-1]; }];
    _play = [self button:@"pause.fill" size:kPlaySize label:SGL(@"settings.player.landscape.pause", @"Pause") in:_transport tap:^(SGRLandscapeLyricsController *screen) { [screen togglePlay]; }];
    _next = [self button:@"forward.fill" size:kSkipSize label:SGL(@"settings.gestures.action.next", @"Next track") in:_transport tap:^(SGRLandscapeLyricsController *screen) { [screen skip:1]; }];
    if (SGRPlayerVolumeOn()) {
        _volume = SGRPlayerMakeVolumeRow();
        [_controls addSubview:_volume];
    }

    _lyricsButton = SGRPlayerLyricsGlyphIn(view);
    dispatch_block_t tapped = _lyricsButton.onTap;
    __weak SGRLandscapeLyricsController *weakSelf = self;
    _lyricsButton.onTap = ^{
        SGRLandscapeLyricsController *screen = weakSelf;
        if (!screen) return;
        if (screen->_lines && !SGRPlayerLyricsOpen()) {
            screen->_skipFirst = YES;
            [screen showLyrics];
        } else {
            screen->_skipFirst = SGRPlayerLyricsOpen();
            tapped();
        }
    };
    _route = [self button:@"airplayaudio" size:kFootSize label:SGL(@"settings.home.pill.devices", @"Devices") in:view tap:^(SGRLandscapeLyricsController *screen) { SGRPlayerOpenConnect(); }];
    _routeName = [UILabel new];
    _routeName.textAlignment = NSTextAlignmentCenter;
    _routeName.isAccessibilityElement = NO;
    [view addSubview:_routeName];
    _queue = [self button:@"list.bullet" size:kFootSize label:SGL(@"settings.player.ipad.queue", @"Queue") in:view tap:^(SGRLandscapeLyricsController *screen) {
        UIControl *queue = spotifyControl(@"QueueButtonNowPlaying", &kQueueKey);
        if (queue) SGRActivate(queue);
        else SGOpenSpotifyURI([NSURL URLWithString:@"spotify:now-playing:queue"]);   // the AI DJ's player has no button of Spotify's
    }];
    _queue.glyph.tintColor = SGRSecondary();
    SGRPlayerFooterGlyph(_queue, @"queue");
    [self applyFonts];
    _more = SGRPlayerMenuIn(view, ^{ [weakSelf turnBack]; });

    _wake = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(wake)];
    _wake.delegate = self;
    _wake.cancelsTouchesInView = NO;
    _wake.delaysTouchesEnded = NO;
    _wake.enabled = NO;
    [view addGestureRecognizer:_wake];
    if (SGRAppTurns()) {
        // Not a swipe recognizer, which gives up on a finger that takes half a second.
        UIPanGestureRecognizer *down = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(draggedDown:)];
        down.delegate = self;
        [view addGestureRecognizer:down];
    }

    [self landscapeSettingsChanged];
    SGAddPlayerStateObserver(self);
    [self playerStateDidChange:SGPlayerState()];
    [self showRoute];
    [self showLyrics];
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserver:self selector:@selector(artworkChanged) name:SGRNowPlayingArtworkDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(holdField) name:SGRPlayerMotionDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(voiceChanged:) name:SGPlayerVoiceDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(showRoute) name:SGRPlayerRouteDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(titleSettingsChanged:) name:SGTrackColorsChanged object:nil];
    [center addObserver:self selector:@selector(titleSettingsChanged:) name:SGRFieldColorDidChangeNotification object:_field];
    [center addObserver:self selector:@selector(updateLine) name:SGRPlayerLyricLineDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(wake) name:UIAccessibilityVoiceOverStatusDidChangeNotification object:nil];
    for (NSString *event in @[UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification, UIApplicationDidBecomeActiveNotification,
                              UISceneDidEnterBackgroundNotification, UISceneWillDeactivateNotification, UISceneDidActivateNotification])
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(restActivity:) name:event object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(translatedTitleChanged:)
                                               name:SGTranslatedTitleDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(titleSettingsChanged:)
                                               name:SGTitleTranslationSettingsDidChangeNotification object:nil];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [_rest invalidate];
    [_clockTimer invalidate];
    [_progress invalidate];
    SGRLyricsHoldAwake(self, NO);
}

- (void)syncBackground:(SPTPlayerState *)state {
    SGRPlayerBackgroundKind kind = SGRPlayerRenderedBackground();
    if (kind != _background) {
        _background = kind;
        [_backdrop removeFromSuperview];
        _backdrop = SGRPlayerBackdropPreview();
        if (_backdrop) {
            _backdrop.frame = _field.bounds;
            _backdrop.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            [_field addSubview:_backdrop];
        }
        _field.backdropCovered = _backdrop != nil;
    }
    BOOL withoutClip = SGRPlayerTrackHasNoClip();
    SGRPlayerConfigureField(_field, withoutClip);
    _field.motionHeld = state.isPaused || _backdrop || SGRPlayerMotionClip(NULL) || (withoutClip && SGRPlayerNoClipHoldEnabled());
}

- (void)holdField {
    [self syncBackground:SGPlayerState()];
}

- (void)updateActions:(SPTPlayerState *)state {
    for (UIButton *button in _actions) {
        NSString *symbol = nil;
        BOOL on = NO;
        if (button.tag == SGRLandscapeSave) {
            UIControl *save = SGRPlayerSaveControl();
            button.enabled = state.track && save.enabled;
            on = save.selected;
            symbol = addSymbol(on);
            button.accessibilityLabel = on ? SGL(@"player.menu.add.saved", @"Change Where It's Saved") : SGL(@"player.menu.add.save", @"Save to Your Library");
        } else if (button.tag == SGRLandscapeShuffle) {
            button.enabled = SGRPlayerCanShuffle(state);
            on = state.options.shufflingContext;
            button.accessibilityValue = on ? SGL(@"common.on", @"On") : SGL(@"common.off", @"Off");
        } else if (button.tag == SGRLandscapeRepeat) {
            button.enabled = SGRPlayerCanRepeat(state);
            BOOL one = state.options.repeatingTrack;
            on = one || state.options.repeatingContext;
            symbol = one ? @"repeat.1" : @"repeat";
            button.accessibilityValue = one ? SGL(@"settings.player.ipad.repeat.one", @"One") :
                on ? SGL(@"settings.player.ipad.repeat.all", @"All") : SGL(@"common.off", @"Off");
        }
        if (symbol && ![button.accessibilityIdentifier isEqual:symbol]) {
            button.accessibilityIdentifier = symbol;
            [button setImage:[UIImage systemImageNamed:symbol withConfiguration:
                [UIImageSymbolConfiguration configurationWithPointSize:18 weight:UIImageSymbolWeightBold]] forState:UIControlStateNormal];
        }
        button.tintColor = on ? (button.tag == SGRLandscapeSave ? SGRAccent() : UIColor.systemGreenColor) : UIColor.whiteColor;
        button.accessibilityTraits = on ? button.accessibilityTraits | UIAccessibilityTraitSelected :
                                         button.accessibilityTraits & ~UIAccessibilityTraitSelected;
    }
}

- (void)configureActions {
    NSMutableArray<NSNumber *> *choices = [NSMutableArray array];
    for (NSString *key in @[SGRKeyLandscapeButton1, SGRKeyLandscapeButton2]) {
        NSInteger pick = SGInt(key, SGRLandscapeNone);
        if (pick > SGRLandscapeNone && pick <= SGRLandscapeRepeat && ![choices containsObject:@(pick)]) [choices addObject:@(pick)];
    }
    if ([choices isEqual:[_actions valueForKey:@"tag"]]) return;
    for (UIButton *button in _actions) [button removeFromSuperview];
    NSArray *symbols = @[@"", @"list.bullet", addSymbol(NO), @"shuffle", @"repeat"];
    NSMutableArray *buttons = [NSMutableArray array];
    for (NSNumber *choice in choices) {
        NSInteger pick = choice.integerValue;
        UIButton *button = controlButton(symbols[pick], 18, SGRLandscapeActionNames()[pick], @selector(performAction:), self);
        button.tag = pick;
        button.alpha = _alone ? 0 : 1;
        [self.view addSubview:button];
        [buttons addObject:button];
    }
    _actions = buttons;
    [self updateActions:SGPlayerState()];
}

- (void)landscapeSettingsChanged {
    [self configureActions];
    [self syncBackground:SGPlayerState()];
    _cinema = SGFlag(SGRKeyLandscapeCinema, NO);
    _right = SGFlag(SGRKeyLandscapeRight, NO);
    _awake = SGFlag(SGRKeyLandscapeAwake, NO);
    BOOL tapOnly = SGFlag(SGRKeyLandscapeTapOnly, NO);
    BOOL first = SGFlag(SGRKeyLandscapeLyricsFirst, NO);
    _clock.hidden = !SGFlag(SGRKeyLandscapeClock, NO);
    [self updateBar];
    if (_tapOnly != tapOnly) {
        _tapOnly = tapOnly;
        [self wake];
    }
    if (_lyricsFirst != first) _skipFirst = NO;
    _lyricsFirst = first;
    [self showLyrics];
    [self syncActivity];
    [self.view setNeedsLayout];
}

- (void)beginClosing {
    _closing = YES;
    _visible = NO;
    _scrubber.enabled = NO;
    [_rest invalidate];
    _rest = nil;
    [self syncActivity];
}

- (void)retireLyrics {
    _lyrics.renderingSuspended = YES;
}

- (BOOL)hasLandscapeLayout {
    [self.viewIfLoaded layoutIfNeeded];
    return _laidOutSize.height > 0 && _laidOutSize.width > _laidOutSize.height &&
        CGSizeEqualToSize(_laidOutSize, self.viewIfLoaded.bounds.size);
}

- (BOOL)upright {
    return !isPad() && self.view.bounds.size.height > self.view.bounds.size.width;
}

- (BOOL)linesOverControls {
    return _lines && !_sides.two;
}

- (void)updateLine {
    if (!_line) return;
    BOOL hidden = _lines || !SGRPlayerLyricLineWanted();
    if (_line.hidden != hidden) {
        _line.hidden = hidden;
        [self.view setNeedsLayout];
    }
    _line.held = hidden || !_visible || _alone || ![self restHostActive];
}

- (void)updateBar {
    BOOL over = [self linesOverControls];
    UIView *parent = over ? self.view : _controls;
    if (_scrubber.superview != parent) {
        if (_line && !over) [parent insertSubview:_scrubber belowSubview:_line];
        else [parent addSubview:_scrubber];
        [parent addSubview:_chorus];
    }
    _scrubber.hidden = !_sides.two && !SGFlag(SGRKeyLandscapeProgress, NO);
    _chorus.hidden = _scrubber.hidden;
    _scrim.hidden = _sides.two || !_cinema;
    [self updateLine];
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    BOOL two = _sides.two;
    _sides = spotifyTurns() ? playerSides(self.view) : (SGRPlayerSides){0};
    if (_sides.two == two) return;
    _cover.framed = _sides.two;
    if (_alone) [self setAlone:NO];
    [self updateBar];
    [self showButtons:YES];
    [self showModes];
    [self runProgress];
    [self restartRest];
}

- (CGFloat)columnLeft {
    CGFloat width = self.view.bounds.size.width;
    return round(_right && !_cinema ? MAX(width * (1 - kColumnRight), self.view.safeAreaInsets.left) : width * kColumnLeft);
}

- (CGFloat)columnRight {
    CGFloat width = self.view.bounds.size.width;
    if (_right && !_cinema) return round(width * (1 - kColumnLeft));
    return round(MIN(width * kColumnRight, width - self.view.safeAreaInsets.right));
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = self.view.bounds.size.width, height = self.view.bounds.size.height, rows = MIN(height, kTallest);
    CGFloat left = _sides.two ? _sides.column : [self columnLeft];
    CGFloat right = _sides.two ? left + _sides.cover : [self columnRight], column = right - left;
    CGFloat coverFoot = _sides.coverTop + _sides.cover;
    CGFloat (^row)(CGFloat) = ^CGFloat(CGFloat share) { return round(height / 2 + (share - 0.5) * rows); };
    void (^put)(UIView *, CGFloat, CGFloat) = ^(UIView *button, CGFloat x, CGFloat y) {
        button.bounds = CGRectMake(0, 0, kButton, kButton);
        button.center = CGPointMake(round(x), y);
    };

    // A phone always ends up on its side: the picture is laid out for that from the first pass, upright still, so it does
    // not change size as the screen turns.
    BOOL upright = [self upright];
    CGFloat tall = upright ? width : height, picture = MIN(tall, round((upright ? height : width) * kColumnLeft * kCoverShare));
    BOOL decorate = !_lines && !_cinema && !_sides.two && SGFlag(SGRKeyPlayerCoverCD, NO);
    CGFloat scale = _cinema && !_sides.two ? 1 : SGRPlayerCoverScale();
    CGFloat side = picture;
    CGFloat x = _right ? width - picture : 0;
    CGRect slot = CGRectMake(x + (picture - side * scale) / 2, (tall - side * scale) / 2, side * scale, side * scale);
    if (_sides.two) {
        CGFloat inset = column * (1 - scale) / 2;
        _cover.frame = CGRectInset(CGRectMake(left, _sides.coverTop, column, column), inset, inset);
    } else _cover.frame = _cinema ? self.view.bounds : decorate ? slot : CGRectMake(x + picture * (1 - scale) / 2, tall * (1 - scale) / 2, picture * scale, tall * scale);
    [_cover fadeFromRight:_right enabled:!_sides.two && !_cinema && !decorate];
    if (decorate) {
        if (!_cd) {
            _cd = [SGRPlayerCoverCDView new];
            [self.view insertSubview:_cd belowSubview:_cover];
            _cd.artwork = SGRNowPlayingArtwork(NULL, NULL);
        }
        [_cd placeBehindSleeve:_cover inSlot:slot];
        _cd.playbackVisible = _visible && [self restHostActive] && !SGPlayerState().isPaused;
    } else if (_cd) {
        [_cd removeFromSuperview];
        _cd = nil;
    }
    BOOL artworkRight = !_sides.two && _right && !_cinema;
    CGFloat start = artworkRight ? right + kButton : self.view.safeAreaInsets.left;
    CGFloat end = artworkRight ? width - self.view.safeAreaInsets.right : left - kButton;
    CGFloat top = self.view.safeAreaInsets.top + kButton / 2;
    put(_close, start + kButton / 2, top);
    _clock.frame = CGRectMake(start + kButton, top - kButton / 2, MAX(0, end - start - kButton), kButton);
    for (NSUInteger i = 0; i < _actions.count; i++)
        put(_actions[i], start + kButton * (i + 0.5), height - self.view.safeAreaInsets.bottom - kButton / 2);
    _laidOutSize = self.view.bounds.size;

    // The glyphs stand on the column's two edges, the 44pt squares they are touched in past them.
    CGFloat headMiddle = _sides.two ? coverFoot + SGRSideHead : _lines ? round(kLinesHeadRow * rows) : row(kHeadRow);
    CGFloat bar = _sides.two ? coverFoot + SGRSideBar : row(kBarRow);
    CGFloat titleHeight = ceil(_title.font.lineHeight), artistHeight = ceil(_artist.font.lineHeight);
    CGFloat sung = [SGRProgressLyricLine rowHeight];
    if (_line && !_line.hidden)
        headMiddle = MIN(headMiddle, floor(bar - sung - 2 * kLineGap - (titleHeight + artistHeight) / 2));
    put(_more, right - kMoreSize / 2, headMiddle);
    put(_add, right - kMoreSize / 2 - kHeadGap, headMiddle);
    UIView *last = _add.hidden ? _more : _add;
    put(_refuse, last.center.x - kHeadGap, headMiddle);
    CGFloat textWidth = CGRectGetMinX(_refuse.hidden ? last.frame : _refuse.frame) - left, textTop = round(headMiddle - (titleHeight + artistHeight) / 2);
    _title.frame = CGRectMake(left, textTop, textWidth, titleHeight);
    _artist.frame = CGRectMake(left, textTop + titleHeight, textWidth, artistHeight);

    _scrubber.frame = [self linesOverControls] ? CGRectMake(start, height - self.view.safeAreaInsets.bottom - kBarTouch - (_actions.count ? kButton : 0), end - start, kBarTouch)
                             : CGRectMake(left, bar - kBarTouch / 4, column, kBarTouch);
    _line.frame = CGRectMake(left, round((CGRectGetMaxY(_artist.frame) + bar - sung) / 2), column, sung);
    [_scrubber layoutIfNeeded];
    CGRect played = [_scrubber.played convertRect:_scrubber.played.bounds toView:_chorus.superview];
    [_chorus placeAt:CGPointMake(CGRectGetMidX(_scrubber.frame), CGRectGetMidY(played)) like:_scrubber.played];
    CGFloat play = _sides.two ? coverFoot + (_volume ? SGRSidePlay : SGRSidePlayAlone) : row(_volume ? kPlayRow : kPlayRowAlone);
    put(_shuffle, left + kModeSize / 2, play);
    put(_previous, left + column * 0.25, play);
    put(_play, left + column * 0.5, play);
    put(_next, left + column * 0.75, play);
    put(_repeat, right - kModeSize / 2, play);
    // Keep the buttons in column coordinates while the shader samples only their row.
    CGRect transport = CGRectUnion(_shuffle.frame, _repeat.frame);
    _transport.bounds = transport;
    _transport.center = CGPointMake(CGRectGetMidX(transport), CGRectGetMidY(transport));
    CGFloat volume = _sides.two ? coverFoot + SGRSideVolume : row(kVolumeRow);
    _volume.frame = CGRectInset(CGRectMake(left, volume - kVolumeHeight / 2, column, kVolumeHeight), _sides.two ? -kVolumeInset : 0, 0);

    CGFloat foot = _sides.two ? coverFoot + SGRSideFoot : round(height - (1 - kFootRow) * rows);
    put(_lyricsButton, left + kFootSize / 2, foot);
    put(_route, left + column / 2, foot);
    put(_queue, right - kFootSize / 2, foot);
    _routeName.frame = CGRectMake(left + kButton, foot + kFootSize / 2 + 4, column - 2 * kButton, ceil(_routeName.font.lineHeight));

    [self placeStage];
#if SG_CLOVER
    NSMutableDictionary *views = [@{@0:_cover, @1:_title, @2:_artist, @4:_close, @5:_more,
        @6:_scrubber, @8:_scrubber.played, @9:_scrubber.left, @10:_play, @11:_previous, @12:_next,
        @13:_shuffle, @14:_repeat, @15:_add, @16:_lyricsButton, @17:_queue, @18:_route, @20:_transport} mutableCopy];
    for (UIButton *button in _actions) {
        switch (button.tag) {
            case SGRLandscapeQueue: views[@17] = button; break;
            case SGRLandscapeSave: views[@15] = button; break;
            case SGRLandscapeShuffle: views[@13] = button; break;
            case SGRLandscapeRepeat: views[@14] = button; break;
        }
    }
    SGRShaderLandscape(_field, views, !_lines);
#endif
}
- (void)placeStage {
    // The lines are measured anew for each width, and the upright one is only passed through on a turn.
    if ([self upright]) return;
    if (_sides.two) {
        CGFloat foot = _sides.coverTop + _sides.cover + SGRSideFoot + kLyricsButtons;
        _stage.frame = CGRectMake(_sides.lines - SGRPlayerSideMargin, 0, _sides.linesWidth + 2 * SGRPlayerSideMargin, foot);
        _lyrics.frame = _stage.bounds;
        _lyrics.anchorTop = round(foot * kSidesAnchor);
        [_lyrics layoutIfNeeded];
        return;
    }
    CGFloat height = self.view.bounds.size.height, rows = MIN(height, kTallest);
    CGFloat left = [self columnLeft], column = [self columnRight] - left;
    // The lines have a margin of their own inside their view, so their text starts at the column's edge. On their own
    // they take the screen's height, the sung line staying where it is.
    CGFloat top = round(kLinesTop * rows), bottom = round(height - (1 - kLinesBottom) * rows);
    CGFloat stageTop = _alone && SGRLyricsHideMode() != SGRLyricsHideControls ? round(kAloneTop * height) : top;
    CGFloat stageBottom = _alone ? round(kAloneBottom * height) : bottom;
    _stage.frame = CGRectMake(left - SGRPlayerSideMargin, stageTop, column + 2 * SGRPlayerSideMargin, stageBottom - stageTop);
    _lyrics.frame = _stage.bounds;
    _lyrics.anchorTop = top + (bottom - top) * SGRKaraokeAnchor - stageTop;
    [_lyrics layoutIfNeeded];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    _visible = YES;
    [self readButtonsLater];
    [self syncActivity];
    [self restartRest];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    _visible = NO;
    [self syncActivity];
}

// The window comes up clear and fades in as the scene turns, so the screen is never seen laid out upright.
- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    [super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];
    UIWindow *window = self.view.window;
    if (!window || window != sg_window) return;
    if (spotifyTurns() || SGRWideBothWays(size)) {
        [coordinator animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> context) {
            if (window == sg_window) followPlayer();
        }];
        return;
    }
    if (size.width <= size.height) return;
    [coordinator animateAlongsideTransition:^(id<UIViewControllerTransitionCoordinatorContext> context) {
        window.alpha = 1;
    } completion:^(id<UIViewControllerTransitionCoordinatorContext> context) {
        if (!context.isCancelled) didReveal(window);
    }];
}

#pragma mark - what is shown

- (void)syncArtworkAnimated:(BOOL)animated {
    if (SGPlayerVoice()) {
        UIImage *art = SGPlayerVoiceArtwork();
        _cd.artwork = art;
        [_field setArtwork:art identity:SGPlayerVoiceArtworkIdentity animated:animated];
        return;
    }
    NSString *owner = nil, *identity = nil;
    UIImage *art = SGRNowPlayingArtwork(&owner, &identity);
    SPTPlayerTrack *track = SGPlayerState().track;
    NSString *playing = SGURIString(track.URI);
    if (![owner isEqualToString:playing]) {
        if (art && playing && SGRTrackArtworkSource(track, NULL)) return;
        art = nil;
    }
    _cd.artwork = art;
    if (!art) {
        [_field clearArtwork];
        return;
    }
    [_field setArtwork:art identity:identity animated:animated];
}

- (void)artworkChanged {
    [self syncArtworkAnimated:YES];
    [self showModes];
}

// A late title must not wake the controls, restart the idle timer, or alter playback state.
- (void)updateTitleForState:(SPTPlayerState *)state {
    if (!state) return;
    if (SGPlayerVoice()) {
        _title.text = SGL(@"settings.dj.section", @"DJ");
        _artist.text = nil;
        return;
    }
    // The title and artist as the player shows them, simplified or translated (PlayerTitle.x).
    NSString *artist = nil, *uri = SGURIString(state.track.URI);
    NSString *track = [uri hasPrefix:@"spotify:track:"] ? [uri substringFromIndex:@"spotify:track:".length] : nil;
    NSString *credits = SGTrackArtists(state.track, state.track.metadata);
    NSNumber *titleInk = SGTrackColorRGB(SGTrackColorTitle, uri, state.track.metadata[@"album_uri"]);
    NSNumber *artistInk = SGTrackColorRGB(SGTrackColorArtist, uri, state.track.metadata[@"album_uri"]);
    _title.textColor = titleInk ? SGColorRGB(titleInk.integerValue) : UIColor.whiteColor;
    _artist.textColor = artistInk ? SGColorRGB(artistInk.integerValue) : SGRPlayerArtistColor(_field);
    _title.text = SGRShownTitle(track, state.track.trackTitle, credits, &artist);
    _artist.text = artist.length ? artist : state.track.metadata[@"album_title"];
}
- (void)translatedTitleChanged:(NSNotification *)note {
    SPTPlayerState *state = SGPlayerState();
    NSString *uri = SGURIString(state.track.URI);
    NSString *track = [uri hasPrefix:@"spotify:track:"] ? [uri substringFromIndex:@"spotify:track:".length] : nil;
    if (track && [note.object isEqual:track]) [self updateTitleForState:state];
}
- (void)titleSettingsChanged:(NSNotification *)note { [self updateTitleForState:SGPlayerState()]; }

- (void)voiceChanged:(NSNotification *)note {
    [self syncArtworkAnimated:YES];
    [self playerStateDidChange:SGPlayerState()];
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    _refuse.hidden = !state || !SGVitrineDJCanRefuse();
    [self updateActions:state];
    [self syncActivity];
    if (!state) {
        _uri = nil;
        [self syncArtworkAnimated:NO];
        return;
    }
    [self updateTitleForState:state];
    [self.view setNeedsLayout];
    NSString *uri = SGURIString(state.track.URI);
    if (![uri isEqualToString:_uri]) {
        _uri = uri;
        _skipFirst = NO;
        [_scrubber cancelTrackingWithEvent:nil];
        [_scrubber forgetSeek];
        [self syncArtworkAnimated:YES];
        [self readButtonsLater];
    }
    // A state report may beat the lyrics watcher's new grace period. Let its verdict retire the lines.
    if (SGPlayerVoice() || !SGRPlayerLyricsOpen() || SGRPlayerLyricsAvailable()) [self showLyrics];
    [_play.glyph setSymbol:state.isPaused ? @"play.fill" : @"pause.fill" animated:YES];
    _play.accessibilityLabel = _play.largeContentTitle = state.isPaused ? SGL(@"settings.player.landscape.play", @"Play") : SGL(@"settings.player.landscape.pause", @"Pause");
    BOOL episode = [uri hasPrefix:@"spotify:episode:"];
    if (episode != _episode) {
        _episode = episode;
        [self showJump:_previous symbol:episode ? @"gobackward.15" : @"backward.fill" label:episode ? SGL(@"podcast.back", @"Back 15 seconds") : SGL(@"settings.gestures.action.previous", @"Previous track")];
        [self showJump:_next symbol:episode ? @"goforward.15" : @"forward.fill" label:episode ? SGL(@"podcast.forward", @"Forward 15 seconds") : SGL(@"settings.gestures.action.next", @"Next track")];
    }
    _scrubber.userInteractionEnabled = !SGPlayerVoice() && ![uri hasPrefix:@"spotify:ad:"];
    [self holdField];
    [self showModes];
    [self readAdd];
    // A pause brings the buttons back and keeps them; playing again, from here or anywhere, starts the clock.
    if (state.isPaused) [self wake];
    else if (!_rest && !_alone) [self restartRest];
    [self runProgress];
}

// Every report: a seek, repeat, and playback moved to another device, which the change above says nothing of.
- (void)playerStateDidReport:(SPTPlayerState *)state {
    if (![self restHostActive]) return;
    [self updateActions:state];
    [self showProgress];
    [self showModes];
    [self showRoute];
}

- (void)showJump:(SGRGlyphButton *)button symbol:(NSString *)symbol label:(NSString *)label {
    button.glyph.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:_episode ? kJumpSize : kSkipSize];
    [button.glyph setSymbol:symbol animated:NO];
    button.accessibilityLabel = button.largeContentTitle = label;
    [button setNeedsLayout];
}

// Shuffle and repeat are there where Spotify's own are, and under the switches that hide those.
- (void)showModes {
    if ([self linesOverControls]) return;
    SPTPlayerOptions *options = SGPlayerState().options;
    [self showMode:_shuffle on:options.shufflingContext symbol:@"shuffle"
              from:SGHidden(SGRKeyPlayerHideShuffle) ? nil : shuffleControl()];
    [self showMode:_repeat on:options.repeatingContext || options.repeatingTrack symbol:options.repeatingTrack ? @"repeat.1" : @"repeat"
              from:SGHidden(SGRKeyPlayerHideRepeat) ? nil : repeatControl()];
}

- (void)showMode:(SGRGlyphButton *)button on:(BOOL)on symbol:(NSString *)symbol from:(UIControl *)control {
    button.hidden = !control;
    if (!control) return;
    if (button.enabled != control.enabled) button.enabled = control.enabled;
    [button.glyph setSymbol:symbol animated:YES];
    UIColor *color = on ? SGRPlayerLitColor() : SGRSecondary();
    if (![button.glyph.tintColor isEqual:color]) button.glyph.tintColor = color;
    // Spotify's words for the state it is in ("Shuffle", "Smart Shuffle"), in the app's language.
    if (control.accessibilityLabel.length) button.accessibilityLabel = control.accessibilityLabel;
    button.accessibilityValue = control.accessibilityValue;
    button.selected = on;
}

// The add button shows what Spotify's shows. Its view changes a while after the track does or a tap, and says nothing
// of it, so it is read again then.
- (void)readAdd {
    UIControl *add = addControl();
    if (_add.hidden != !add) {
        _add.hidden = !add;
        [self.view setNeedsLayout];
    }
    if (!add) return;
    BOOL saved = add.selected;
    _add.selected = saved;
    [_add.glyph setSymbol:addSymbol(saved) animated:YES];
    _add.glyph.tintColor = saved && !SGRPlainCheckOn() ? SGRPlayerLitColor() : SGRPrimary();
    if (add.accessibilityLabel.length) _add.accessibilityLabel = add.accessibilityLabel;
}

- (void)readButtonsLater {
    [self readAdd];
    __weak SGRLandscapeLyricsController *weakSelf = self;
    // Shuffle and repeat too: a player opened from an app on its side has Spotify's own only then, and a paused song reports nothing.
    for (NSNumber *delay in @[@0.4, @1.2, @2.5]) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, delay.doubleValue * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            if (![weakSelf restHostActive]) return;
            [weakSelf readAdd];
            [weakSelf showModes];
        });
    }
}

- (void)showRoute {
    SGRPlayerShowRoute(_route.glyph);
    [_route setNeedsLayout];
    NSString *name = SGRPlayerRouteName();
    _routeName.text = name;
    _route.accessibilityValue = name;
}

#pragma mark - progress

- (void)showProgress {
    if (_closing || _scrubber.hidden) return;
    SPTPlayerState *state = SGPlayerVoice() ? nil : SGPlayerState();
    [_scrubber showPosition:state.isPaused ? state.positionAsOfTimestamp : state.position duration:state.duration];
}

- (void)stopProgress {
    [_progress invalidate];
    _progress = nil;
}

// Only while the bar is there to be seen and the song moves it.
- (void)runProgress {
    [self showProgress];
    BOOL run = !_alone && !_scrubber.hidden && _visible && self.view.window && !SGPlayerState().isPaused && [self restHostActive];
    if (run == (_progress != nil)) return;
    [self stopProgress];
    if (!run) return;
    __weak SGRLandscapeLyricsController *weakSelf = self;
    _progress = [NSTimer timerWithTimeInterval:kProgressTick repeats:YES block:^(NSTimer *timer) { [weakSelf showProgress]; }];
    _progress.tolerance = kProgressTick / 10;
    [NSRunLoop.mainRunLoop addTimer:_progress forMode:NSRunLoopCommonModes];
}

- (void)updateClock {
    _clock.text = [NSDateFormatter localizedStringFromDate:NSDate.date dateStyle:NSDateFormatterNoStyle timeStyle:NSDateFormatterShortStyle];
}

- (void)syncActivity {
    SPTPlayerState *state = SGPlayerState();
    UIWindow *window = self.viewIfLoaded.window;
    BOOL active = _visible && window && window == sg_window && !window.hidden && [self restHostActive] &&
        window.windowScene && window.windowScene.activationState == UISceneActivationStateForegroundActive;
    BOOL playing = active && state.isPlaying && !state.isPaused;
    SGRLyricsHoldAwake(self, playing && _awake);
    [self updateLine];
    _cd.playbackVisible = playing;
    [self runProgress];
    __weak SGRLandscapeLyricsController *weakSelf = self;
    if (!active || _clock.hidden) {
        [_clockTimer invalidate];
        _clockTimer = nil;
    } else if (!_clockTimer) {
        [self updateClock];
        _clockTimer = [NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer *timer) {
            [weakSelf updateClock];
        }];
    }
}

#pragma mark - controls

// These buttons carry no identifier of Spotify's for ControlHaptics.x to know them by, so they play their own tap. The
// ones that fire a button of Spotify's leave it to that one.
- (void)togglePlay {
    BOOL paused = SGPlayerState().isPaused;
    SGPlayFeedback(paused ? SGFeedbackPlay : SGFeedbackPause);
    // At the touch: the state that says so arrives a beat later.
    [_play.glyph setSymbol:paused ? @"pause.fill" : @"play.fill" animated:YES];
    if (paused) [player() resume:nil];
    else [player() pause:nil];
}

- (void)skip:(NSInteger)way {
    SGPlayFeedback(SGFeedbackSkip);
    [_scrubber forgetSeek];
    if (_episode) SGKaraokeSeek(MIN(SGKaraokePositionMs() + way * kJump * 1000, SGPlayerState().duration * 1000));
    else if (way < 0) [player() skipToPreviousTrackWithOptions:nil];
    else [player() skipToNextTrackWithOptions:nil];
}

- (void)performAction:(UIButton *)button {
    [self restartRest];
    switch ((SGRLandscapeAction)button.tag) {
        case SGRLandscapeQueue: SGRPlayerShowQueue(button, NO); break;
        case SGRLandscapeSave: {
            UIControl *save = SGRPlayerSaveControl();
            if (!save.enabled) return;
            // A saved song opens Spotify's playlist picker in the player's portrait window.
            if (save.selected) {
                [self turnBack];
                [save.window makeKeyWindow];
            }
            SGRFireControl(save);
            if (!_closing) [self updateActions:SGPlayerState()];
            break;
        }
        case SGRLandscapeShuffle: SGRPlayerToggleShuffle(); break;
        case SGRLandscapeRepeat: SGPlayerAdvanceRepeat(SGPlayer(), SGPlayerState().options); break;
        case SGRLandscapeNone: break;
    }
}

- (void)turnBack {
    sg_shut = spotifyTurns() || UIDevice.currentDevice.orientation != UIDeviceOrientationPortrait;
    SGRPlayerShowLandscape(NO);
}

// VoiceOver's two-finger scrub.
- (BOOL)accessibilityPerformEscape {
    [self turnBack];
    return YES;
}

// A swipe down closes the player onto an app on its side: Spotify's own arrow, under this screen, which goes once the player
// has (followPlayer).
- (void)draggedDown:(UIPanGestureRecognizer *)pan {
    if (pan.state != UIGestureRecognizerStateEnded || [pan velocityInView:self.view].y < 0) return;
    if ([pan translationInView:self.view].y > kCloseDrag) [closeControl() sendActionsForControlEvents:UIControlEventTouchUpInside];
}

#pragma mark - the lyrics

// The lyrics or the controls on the column, as the portrait player has them open or not: one crossfade, the title and
// its buttons moving to their row in it.
- (void)showLyrics {
    BOOL lines = !SGPlayerVoice() && (SGRPlayerLyricsOpen() ? !SGRPlayerLyricsNone() :
        !_skipFirst && _lyricsFirst && SGRPlayerLyricsAvailable() && SGKaraokeLinesForTrack(SGKaraokePlayingTrack()).count);
    if (lines == _lines) return;
    _lines = lines;
    _alone = NO;
    _wake.enabled = NO;
    _hide.enabled = YES;
    UIView *view = self.view, *stage = _stage;
    [self updateBar];
    if (lines) {
        if (!_lyrics) [self makeLyrics];
        // Out of the window while they are away, so their display link stops with them.
        [view insertSubview:stage aboveSubview:_controls];
        // In its place before it fades in, or it would grow into it.
        [UIView performWithoutAnimation:^{ [self placeStage]; }];
    }
    [self runProgress];
    [self showModes];
    void (^change)(void) = ^{
        stage.alpha = lines ? 1 : 0;
        [self showButtons:YES];
        [view setNeedsLayout];
        [view layoutIfNeeded];
    };
    void (^done)(BOOL) = ^(BOOL finished) {
        if (!self->_lines) [stage removeFromSuperview];
    };
    if (view.window) SGRAnimateLayout(view, change, done);
    else {
        change();
        done(YES);
    }
    [self restartRest];
    SGLog(@"redesign player: landscape %@", lines ? @"with the lyrics" : @"with the controls");
}

- (void)makeLyrics {
    _lyrics = [[SGRKaraokeView alloc] initWithFrame:_stage.bounds];
    _lyrics.sizePlace = SGRLyricsPlaceFullScreen;
#if SG_CLOVER
    _lyrics.shaderCanvas = _field;
#endif
    _lyrics.keepsSing = YES;
    __weak SGRLandscapeLyricsController *weakSelf = self;
    _lyrics.browsingBegan = ^{
        SGRLandscapeLyricsController *screen = weakSelf;
        if (screen && !screen->_tapOnly) [screen rest];
    };
    _lyrics.browsingFlicked = ^(CGFloat velocity) { if (velocity < 0) [weakSelf wake]; };
    _lyrics.tapYieldsToHost = ^BOOL(UITouch *touch) {
        SGRLandscapeLyricsController *screen = weakSelf;
        return screen && screen->_alone && screen->_tapOnly;
    };
    [_stage addSubview:_lyrics];
}

- (void)showButtons:(BOOL)shown {
    // Keeping the title (Player.h), the title and the artist stay over the lines.
    NSArray<UIView *> *fading = [@[_refuse, _add, _more, _lyricsButton, _route, _routeName, _queue, _close, _scrubber, _chorus] arrayByAddingObjectsFromArray:_actions];
    _controls.alpha = shown && ![self linesOverControls] ? 1 : 0;
    if (SGRLyricsHideMode() != SGRLyricsHideControls) fading = [fading arrayByAddingObjectsFromArray:@[_title, _artist]];
    for (UIView *view in fading) view.alpha = shown ? 1 : 0;
    // Its own mark of whether there are lyrics to open, over the alpha just written.
    if (shown && !_lyricsButton.enabled) _lyricsButton.enabled = NO;
    _lyrics.extrasHidden = !shown;
}

- (void)setAlone:(BOOL)alone {
    if (alone == _alone || (alone && (_sides.two || (!_lines && !_tapOnly) || UIAccessibilityIsVoiceOverRunning()))) return;
    _alone = alone;
    _wake.enabled = alone;
    _hide.enabled = !alone;
    [self updateLine];
    [self runProgress];
    // Back at a touch, away on their own time, each from where the other had got to, as in the portrait player.
    SGRAnimateLayout(_stage, ^{
        [self.view setNeedsLayout];
        [self.view layoutIfNeeded];
    }, nil);
    SGRAnimate(alone ? SGRMotionFade : SGRMotionRespond, ^{ [self showButtons:!alone]; }, nil);
    [self restartRest];
}

- (void)rest {
    if (!self.presentedViewController && !SGPlayerState().isPaused) [self setAlone:YES];
}

- (void)wake {
    [self setAlone:NO];
    [self restartRest];
}

- (void)restartRest {
    [_rest invalidate];
    _rest = nil;
    if (_tapOnly || ![self restHostActive] || ![self linesOverControls] || _alone || _touching || SGRLyricsHideMode() == SGRLyricsHideOff || SGPlayerState().isPaused || UIAccessibilityIsVoiceOverRunning()) return;
    __weak SGRLandscapeLyricsController *weakSelf = self;
    _rest = [NSTimer scheduledTimerWithTimeInterval:kLandscapeRest repeats:NO block:^(NSTimer *timer) {
        SGRLandscapeLyricsController *screen = weakSelf;
        if (!screen || ![screen restHostActive]) return;
        // A menu or a sheet over the lines keeps the buttons up, and so does Sing getting ready: the clock runs again.
        if (SGSingCurrentState() != SGSingStatePreparing) [screen rest];
        if (!screen->_alone) [screen restartRest];
    }];
}

// From the window, of every touch on the screen.
- (void)touching:(BOOL)touching {
    if (touching == _touching) return;
    _touching = touching;
    if (touching) {
        SGRPlayerLyricsStayAway();
        if (SGPlayerVoice()) _skipFirst = YES;
    }
    if (!_alone) [self restartRest];
}

// Across, a finger is on the progress bar or the volume.
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)recognizer {
    if (recognizer == _wake || recognizer == _hide) return YES;
    CGPoint velocity = [(UIPanGestureRecognizer *)recognizer velocityInView:self.view];
    return velocity.y > fabs(velocity.x);
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)recognizer shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return recognizer == _wake;
}

- (BOOL)restHostActive {
    if (_closing || _inactive || _sceneBackgrounded || UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return NO;
    UIWindow *window = self.viewIfLoaded.window;
    id scene = [window respondsToSelector:@selector(windowScene)] ? window.windowScene : nil;
    return !([scene respondsToSelector:@selector(activationState)] &&
             [(UIWindowScene *)scene activationState] == UISceneActivationStateBackground);
}

- (void)restActivity:(NSNotification *)note {
    NSString *name = note.name;
    if ([name isEqual:UISceneDidEnterBackgroundNotification] || [name isEqual:UISceneWillDeactivateNotification] ||
        [name isEqual:UISceneDidActivateNotification]) {
        UIWindow *window = self.viewIfLoaded.window;
        id scene = [window respondsToSelector:@selector(windowScene)] ? window.windowScene : nil;
        if (!scene || note.object != scene) return;
        _sceneBackgrounded = ![name isEqual:UISceneDidActivateNotification];
    } else {
        _inactive = ![name isEqual:UIApplicationDidBecomeActiveNotification];
    }
    if (![self restHostActive]) [self setAlone:NO];
    [self syncActivity];
    [self restartRest];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)recognizer shouldReceiveTouch:(UITouch *)touch {
    // The swipe down: on the lines a finger scrolls.
    if (recognizer != _wake && recognizer != _hide) return ![touch.view isDescendantOfView:_stage];
    for (UIView *view = touch.view; view; view = view.superview) {
        if ([view isKindOfClass:UIControl.class] || view == _volume || view == _line) return NO;
        if (view == _lyrics) return recognizer == _wake && (_tapOnly || _lyrics.untimed);
    }
    return YES;
}

@end

@interface SGRLandscapeWindow : UIWindow <SGLyricsPiPOverlay>
@property (nonatomic, weak) UIWindow *lyricsPiPWindow;
@end

@implementation SGRLandscapeWindow
- (void)sendEvent:(UIEvent *)event {
    [super sendEvent:event];
    if (event.type != UIEventTypeTouches || self != sg_window) return;
    BOOL touching = NO;
    for (UITouch *touch in [event touchesForWindow:self]) {
        if (touch.phase != UITouchPhaseEnded && touch.phase != UITouchPhaseCancelled) touching = YES;
    }
    [(SGRLandscapeLyricsController *)self.rootViewController touching:touching];
}
@end

#pragma mark - turning

static void answerForOrientations(void) {
    static dispatch_once_t once;
    if (SGRAppTurns()) return;   // every window may turn by then
    dispatch_once(&once, ^{
        SGRAnswerOrientations(^UIInterfaceOrientationMask(UIWindow *window) { return SGRIsLandscapePlayer(window) ? UIInterfaceOrientationMaskLandscape : 0; });
    });
}

// A landscape window still clear when no turn is coming to fade it in.
static void reveal(UIWindow *window) {
    if (window && window == sg_window && window.alpha < 1)
        SGRAnimate(SGRMotionFade, ^{ window.alpha = 1; }, ^(BOOL finished) { if (finished) didReveal(window); });
}

// Over an app on its side the screen comes up in front of a picture of it: Spotify's window turns upright for its player at
// once, which would show through the fade.
static void riseOverApp(UIWindow *window, UIWindowScene *scene) {
    UIView *picture = [scene.screen snapshotViewAfterScreenUpdates:NO], *screen = window.rootViewController.view;
    [window insertSubview:picture atIndex:0];
    window.alpha = 1;
    screen.alpha = 0;
    SGRAnimate(SGRMotionFade, ^{ screen.alpha = 1; }, ^(BOOL finished) {
        [picture removeFromSuperview];
        didReveal(window);
    });
}

static void requestOrientations(UIWindowScene *scene, UIInterfaceOrientationMask mask) {
    __weak UIWindow *window = sg_window;
    UIWindowSceneGeometryPreferencesIOS *preferences = [[UIWindowSceneGeometryPreferencesIOS alloc] initWithInterfaceOrientations:mask];
    [scene requestGeometryUpdateWithPreferences:preferences errorHandler:^(NSError *error) {
        SGLog(@"redesign player: the scene did not turn: %@", SGErrorCode(error));
        if (mask != UIInterfaceOrientationMaskLandscape) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            UIWindow *requested = window;
            if (!requested || requested != sg_window || requested.windowScene != scene) return;
            if (UIInterfaceOrientationIsLandscape(scene.interfaceOrientation) &&
                [(SGRLandscapeLyricsController *)requested.rootViewController hasLandscapeLayout])
                reveal(requested);
            else {
                sg_shut = YES;
                SGRPlayerShowLandscape(NO);
            }
        });
    }];
}

static SGRLandscapeLyricsController *shownScreen(void) {
    return (SGRLandscapeLyricsController *)sg_window.rootViewController;
}

void SGRPlayerLandscapeLinesChanged(void) {
    [shownScreen() showLyrics];
    if (SGRPlayerLyricLineOn()) {
        [NSNotificationCenter.defaultCenter postNotificationName:SGRPlayerLyricLineDidChangeNotification object:nil];
    }
    if (spotifyTurns() && !SGRPlayerLyricsOpen()) sg_shut = NO;
    followPlayer();
}

void SGRPlayerLandscapeVideoChanged(void) {
    followPlayer();
}

void SGRPlayerLandscapeBackgroundChanged(void) {
    [shownScreen() holdField];
}

static UIWindow *giveKeyBack(UIWindowScene *scene, UIWindow *from) {
    for (UIWindow *other in scene.windows) {
        if (other == from || other.hidden || other.windowLevel != UIWindowLevelNormal) continue;
        [other makeKeyWindow];
        return other;
    }
    return nil;
}

void SGRPlayerLandscapeCoverStyleChanged(void) {
    UIView *screen = sg_window.rootViewController.viewIfLoaded;
    [screen setNeedsLayout];
    [screen layoutIfNeeded];
}

// The window of the player on screen; nil while it is closed, or opening or closing.
static UIWindow *playerWindow(void) {
    UIWindow *window = sg_player.viewIfLoaded.window;
    // An interactive gesture can outlive the shared animation-duration estimate.
    if (SGRAppTurns() && SGPlayerIsOpen()) return window ?: SGRPlayerSpotifyView().window ?: SGTopController().viewIfLoaded.window;
    return window && !sg_player.transitionCoordinator && !SGRPlayerIsTransitioning() ? window : nil;
}

void SGRPlayerShowLandscape(BOOL show) {
    BOOL nativeTurn = spotifyTurns();
    if (show && nativeTurn && !needsSeparateSides()) return;
    // The scene the screen went up in, or for a new one the player's, in front.
    UIWindow *player = show && !sg_window ? playerWindow() : nil;
    UIWindowScene *scene = sg_window.windowScene ?: player.windowScene;
    if (show && !scene) return;
    if (show && !sg_window) {
        if (scene.activationState != UISceneActivationStateForegroundActive) return;
        if (!nativeTurn) answerForOrientations();
        SGRLandscapeWindow *overlay = [[SGRLandscapeWindow alloc] initWithWindowScene:scene];
        overlay.lyricsPiPWindow = player;
        sg_window = overlay;
        sg_window.windowLevel = UIWindowLevelNormal + 1;
        // The window is the mod's own, so what it presents (Sing's alerts, a line's meanings) is dark too.
        sg_window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        sg_window.alpha = 0;
        sg_window.rootViewController = [SGRLandscapeLyricsController new];
        [sg_window makeKeyAndVisible];
        if (nativeTurn) {
            reveal(sg_window);
            return;
        }
        requestOrientations(scene, UIInterfaceOrientationMaskLandscape);
        if (UIInterfaceOrientationIsLandscape(scene.interfaceOrientation)) {
            if (SGRAppTurns()) riseOverApp(sg_window, scene);
            else reveal(sg_window);
        }
        SGLog(@"redesign player: turned sideways");
    } else if (!show && sg_window) {
        UIWindow *window = sg_window;
        BOOL revealed = window.alpha > 0;
        sg_window = nil;
        sg_manual = sg_waitingForTilt = NO;
        syncOrientationWatch();
        [(SGRLandscapeLyricsController *)window.rootViewController beginClosing];
        sg_opaqueWindow = nil;
        // The portrait field and progress clocks are seen through the fade, and a scene that never turned has no
        // layout to wake them: they resume now, the landscape page only once its fade is done.
        [NSNotificationCenter.defaultCenter postNotificationName:SGRPlayerVisibilityDidChangeNotification object:nil];
        SGRPlayerPreparePortraitLyricsForReveal();
        window.userInteractionEnabled = NO;
        // A sheet up over the lines (a line's meanings) goes with them, or it would be left on a hidden window.
        [window.rootViewController dismissViewControllerAnimated:NO completion:nil];
        [window.rootViewController setNeedsUpdateOfSupportedInterfaceOrientations];
        if (scene && !nativeTurn) requestOrientations(scene, wayBack());
        // Spotify's window turns as it becomes key. Onto an app on its side that has to be under this one, not after it.
        if (closedOntoTurningApp()) {
            [giveKeyBack(scene, window) layoutIfNeeded];
            SGRAppPlaceUnderPlayer();
        }
        // Faded out as the scene turns back; the player is key again once it is gone, unless the screen
        // came back meanwhile.
        SGRAnimate(SGRMotionFade, ^{ window.alpha = 0; }, ^(BOOL finished) {
            [(SGRLandscapeLyricsController *)window.rootViewController retireLyrics];
            window.hidden = YES;
            // The screen goes with the window, and its lines' display link with it.
            window.rootViewController = nil;
            [NSNotificationCenter.defaultCenter postNotificationName:SGRPlayerVisibilityDidChangeNotification object:nil];
            if (sg_window) return;
            giveKeyBack(scene, window);
            // The app's safe area follows only now, and UIKit moves an album by the difference.
            if (closedOntoTurningApp()) dispatch_async(dispatch_get_main_queue(), ^{ SGRAppPlaceUnderPlayer(); });
            // A refused geometry request must not immediately request the same turn again.
            if (revealed) followPlayer();
        });
        SGLog(@"redesign player: turned back");
    }
}
// The lyrics open as Landscape lyrics has it, or the player with them closed as Landscape player has it.
void SGRPlayerRotateLyrics(void) {
    if (sg_window || !SGRPlayerLyricsOpen() || SGCustomVideos().fullscreen) return;
    SGRPlayerShowLandscape(YES);
    if (!sg_window) return;
    sg_shut = NO;
    sg_manual = YES;
    sg_waitingForTilt = !UIDeviceOrientationIsLandscape(UIDevice.currentDevice.orientation);
    syncOrientationWatch();
}

// What the player shows has a place on the screen: a music video stays in Spotify's player, and an iPad's Spotify turns by
// itself, so there the screen is only the lyrics'.
static BOOL belongs(void) {
    if (SGCustomVideos().fullscreen) return NO;
    return spotifyTurns() ? needsSeparateSides() : SGRPlayerLyricsOpen() || !SGRPlayerVideoShowing();
}

// A phone lying flat or upside down keeps the app the way it was, and so its player.
static BOOL onItsSide(void) {
    UIDeviceOrientation orientation = UIDevice.currentDevice.orientation;
    if (UIDeviceOrientationIsLandscape(orientation)) return YES;
    if (!SGRAppTurns() || orientation == UIDeviceOrientationPortrait) return NO;
    return UIInterfaceOrientationIsLandscape(playerWindow().windowScene.interfaceOrientation);
}

// The screen goes with what it has no place for, and comes on a phone already on its side once the player is open and
// still with nothing over it.
static void followPlayer(void) {
    if (!sg_active) return;
    if (sg_window) {
        if (!belongs() || closedOntoTurningApp()) SGRPlayerShowLandscape(NO);
    } else if ((spotifyTurns() || (sg_generatingOrientation && onItsSide())) && !sg_shut && belongs() && SGPlayerIsOpen()
               && (SGFlag(SGRKeyPlayerLandscape, NO) || (SGRPlayerLyricsOpen() && SGEnabled(SGRKeyLyricsLandscape)))
               && (SGRAppTurns() || !SGRPlayerIsTransitioning()) && !SGRPlayerCoveredBySheet()) {
        SGRPlayerShowLandscape(YES);
    }
}

static void orientationChanged(BOOL active) {
    if (!active) return;
    if (spotifyTurns()) {
        followPlayer();
        return;
    }
    UIDeviceOrientation orientation = UIDevice.currentDevice.orientation;
    if (sg_generatingOrientation && onItsSide()) {
        sg_waitingForTilt = NO;
        followPlayer();
    } else if (orientation == UIDeviceOrientationPortrait && !sg_waitingForTilt) {
        sg_shut = NO;
        SGRPlayerShowLandscape(NO);
    }
}

static void syncOrientationWatch(void) {
    BOOL needed = !isPad() && sg_active && (sg_manual || SGEnabled(SGRKeyLyricsLandscape) || SGFlag(SGRKeyPlayerLandscape, NO));
    if (needed != sg_generatingOrientation) {
        sg_generatingOrientation = needed;
        if (needed) [UIDevice.currentDevice beginGeneratingDeviceOrientationNotifications];
        else [UIDevice.currentDevice endGeneratingDeviceOrientationNotifications];
    }
}

// Something of Spotify's came up in a window under the screen: a device picker, the queue, an alert.
%hook UIViewController
- (void)presentViewController:(UIViewController *)presented animated:(BOOL)animated completion:(void (^)(void))completion {
    %orig;
    if (!sg_window || SGRSystemMenuHolds(presented)) return;
    // Where it came up, not where it was asked for: the ⋯ menu takes Spotify's sheet into an unseen window of its own.
    UIWindow *window = presented.presentingViewController.viewIfLoaded.window;
    if (window && window != sg_window && window.windowLevel == UIWindowLevelNormal) SGRPlayerShowLandscape(NO);
}

// And went, by a swipe as well: a phone still on its side has the player back on its side.
- (void)viewDidDisappear:(BOOL)animated {
    %orig;
    if (!sg_window && self.isBeingDismissed && SGPlayerIsOpen()) dispatch_async(dispatch_get_main_queue(), ^{ followPlayer(); });
}
%end

%hook _TtC19NowPlaying_ViewImpl24NowPlayingViewController
- (void)viewDidLayoutSubviews {
    %orig;
    UIViewController *player = (UIViewController *)self;
    if (player.viewIfLoaded.window && player != sg_dismissingPlayer) {
        sg_dismissingPlayer = nil;
        sg_player = player;
        if (spotifyTurns() && !sg_window && !sg_shut && needsSeparateSides()) followPlayer();
    }
}

- (void)viewWillDisappear:(BOOL)animated {
    UIViewController *player = (UIViewController *)self;
    if (sg_player == player) {
        sg_player = nil;
        id<UIViewControllerTransitionCoordinator> coordinator = player.transitionCoordinator;
        if (coordinator.isInteractive) {
            sg_dismissingPlayer = player;
            __weak UIViewController *weakPlayer = player;
            BOOL registered = [coordinator animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> context) {
                BOOL cancelled = context.isCancelled;
                dispatch_async(dispatch_get_main_queue(), ^{
                    UIViewController *owner = weakPlayer;
                    if (!owner || sg_dismissingPlayer != owner) return;
                    sg_dismissingPlayer = nil;
                    if (!cancelled || !owner.viewIfLoaded.window) return;
                    sg_player = owner;
                    orientationChanged(sg_active);
                });
            }];
            if (!registered) sg_dismissingPlayer = nil;
        }
    }
    %orig;
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    if (!isPad() && UIDevice.currentDevice.userInterfaceIdiom != UIUserInterfaceIdiomPhone) return;
    %init;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIApplication *app = UIApplication.sharedApplication;
        sg_active = app && app.applicationState == UIApplicationStateActive;
        __block BOOL lyrics = SGEnabled(SGRKeyLyricsLandscape), player = SGFlag(SGRKeyPlayerLandscape, NO);
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        NSOperationQueue *main = NSOperationQueue.mainQueue;
        for (NSNotificationName name in @[UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification,
                                           UIApplicationDidBecomeActiveNotification]) {
            [center addObserverForName:name object:nil queue:main usingBlock:^(NSNotification *note) {
                sg_active = [note.name isEqual:UIApplicationDidBecomeActiveNotification];
                syncOrientationWatch();
                orientationChanged(sg_active);
            }];
        }
        [center addObserverForName:NSUserDefaultsDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
            dispatch_block_t changed = ^{
                SGPrefsChanged();
                [(SGRLandscapeLyricsController *)sg_window.rootViewController landscapeSettingsChanged];
                BOOL newLyrics = SGEnabled(SGRKeyLyricsLandscape), newPlayer = SGFlag(SGRKeyPlayerLandscape, NO);
                if (newLyrics == lyrics && newPlayer == player) return;
                lyrics = newLyrics;
                player = newPlayer;
                syncOrientationWatch();
                orientationChanged(sg_active);
                if (!lyrics && !player && !sg_manual && sg_window) SGRPlayerShowLandscape(NO);
            };
            if (NSThread.isMainThread) changed();
            else dispatch_async(dispatch_get_main_queue(), changed);
        }];
        [center addObserverForName:UIDeviceOrientationDidChangeNotification object:nil queue:main
                                                    usingBlock:^(NSNotification *note) { orientationChanged(sg_active); }];
        [center addObserverForName:SGCustomVideoClosedNotification object:nil queue:main
                                                    usingBlock:^(NSNotification *note) { orientationChanged(sg_active); }];
        // A player opened on a phone already on its side turns once it is up.
        [NSNotificationCenter.defaultCenter addObserverForName:SGPlayerTransitionEndedNotification object:nil queue:nil
                                                    usingBlock:^(NSNotification *note) {
            if (closedOntoTurningApp()) sg_shut = NO;
            dispatch_async(dispatch_get_main_queue(), ^{ followPlayer(); });
        }];
        // From an app on its side it comes up at once, over Spotify's opening of an upright player.
        if (SGRAppTurns()) [center addObserverForName:SGPlayerTransitionNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
            if (SGPlayerIsOpen()) followPlayer();
        }];
        syncOrientationWatch();
        orientationChanged(sg_active);
    });
    SGRequireClasses(@[@"_TtC19NowPlaying_ViewImpl24NowPlayingViewController"]);
}
