// The player redesign (screen key "player"): Spotify's full screen player kept, with its controller,
// units, controls and card list, and restyled from the Kit. Every control stays Spotify's own, so its
// action, state and accessibility do too; the redesign adds the artwork field behind it, glass behind
// the header buttons, bare glyphs for previous, play and next, a lyrics glyph in the footer, and one
// screen with nothing under it: every card is collapsed and the player does not scroll. The lyrics
// come to the player itself, the way the Music app shows them, when the lyrics glyph is tapped.
//
//     PlayerField.x      the switch's flags and rows, the field in the background plane, the cover it reads
//     PlayerArtwork.x    the cover's corners, shadow and paused shrink; the lyric preview as Spotify's setting has it
//     PlayerHeader.x     the header's close and more buttons put away for the Music app's grabber (the AI DJ's keep
//                        their glass)
//     PlayerControls.x   previous, play and next as bare glyphs, shuffle and repeat hidden on request, monospaced times
//     PlayerFooter.x     share gone, lyrics, Connect and queue as one row of three glyphs
//     DJPlayer.x         the AI DJ's player (its own units): skip glyphs, a four glyph footer row, over the shared
//                        play glyph, lowered row and Connect of PlayerControls.x and PlayerFooter.x
//     PlayerCards.x      every card under the player collapsed, so the list closes up
//     PlayerScroll.x     the list held at its top, so the player is one screen and cannot be scrolled up,
//                        and its pull held off while the progress bar is scrubbed
//     PlayerLyrics.x     the lyrics in the player: the cover as a thumbnail, the title up beside it
//     PlayerGestures.x   the gestures' hookup
//     PlayerMorph.x      the open and close grown out of the now playing bar's card, the cover flown
//     PlayerMotion.x     Animated artwork: the Canvas or Apple Music's animated cover behind the player
//     PlayerVisualiser.m the Visualizer background: a calm spectrum of the song in the cover's colors, read
//                        through SGRSpectrum.m from the audio effects' tap on Spotify's output
//     PlayerLyricStages.m the Visualizer's Poster and Cut lyric styles and their parameters
//     PlayerMenu.m       the ⋯ beside the title and its system menu: Share, Add to playlist and Add to queue on top,
//                        the title row's add button and X, Spotify's other rows, then speed, pitch and reverb, the
//                        live player customization and the rest of the player's own (Redesigned/ContextMenu)
//     PlayerSettings.m   the Player page in Mod Settings, led by a showcase of the player
//     PlayerFree.x       a Spotify Free account given the player mode these units belong to
//     PlayerTitle.x      the title and the artist shown simplified or translated, over Spotify's own labels
//
// Speed and pitch, once the redesign's own, are Shared/Player/SpeedPitch.h's; PlayerHeader.x still hands
// the more button over, so a menu opened from it is taken for the player's, and hands it to PlayerMenu.m,
// which opens it as the system menu.
//
// Every hook installs only while Redesigned UI is on (SGRedesignedUI); the native look's do not then.
// Threading: main thread only.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "Core/SGLocalize.h"

@class SGRArtworkField;

// What is behind the player, chosen on the Player page (PlayerSettings.m).
// SGRKeyPlayerMotion is the switch the choice replaced: until a choice is stored, it picks Still or Colors.
#define SGRKeyPlayerBackground @"spotifyglass.redesign.player.background"
#define SGRKeyPlayerMotion @"spotifyglass.redesign.player.movingBackground"
typedef NS_ENUM(NSInteger, SGRPlayerBackgroundKind) {
    SGRPlayerBackgroundStill,      // the artwork blurred and held still
    SGRPlayerBackgroundColours,    // the artwork's colors drifting (SGRFlow.h)
    SGRPlayerBackgroundFluid,      // the artwork itself blurred and turning (SGRFluid.h)
    SGRPlayerBackgroundAnimated,   // the track's Canvas or Apple Music's animated cover, over Fluid (PlayerMotion.x)
    SGRPlayerBackgroundVisualiser, // a spectrum of the song over Fluid held still (PlayerVisualiser.m)
    SGRPlayerBackgroundBlack,      // pure black, nothing of the artwork (PlayerBackdrop.m)
    SGRPlayerBackgroundPhoto,      // a photo of the user's own, darkened for the text over it (PlayerBackdrop.m)
    SGRPlayerBackgroundScene,
};
SGRPlayerBackgroundKind SGRPlayerBackground(void);
SGRPlayerBackgroundKind SGRPlayerRenderedBackground(void);
#define SGRKeyPlayerControlsBlur @"spotifyglass.redesign.player.controlsBlur"
void SGRPlayerRefreshControlsBlur(void);
void SGRPlayerPlaceControlsBlur(UIView *background, CGFloat titleTop, CGFloat bottom);
void SGRSelectPlayerBackground(SGRPlayerBackgroundKind kind, UIViewController *host, dispatch_block_t changed);
// Whether the kind is drawn from the artwork (Still to Visualizer), not black or a photo.
static inline BOOL SGRPlayerBackgroundFromArtwork(SGRPlayerBackgroundKind kind) {
    return kind <= SGRPlayerBackgroundVisualiser;
}
// The artwork's choice last picked, Still to Visualizer: what the field is made as under black or a photo, and what
// "Artwork" goes back to when an opaque background is taken away.
#define SGRKeyPlayerArtworkBackground @"spotifyglass.redesign.player.background.artwork"
SGRPlayerBackgroundKind SGRPlayerArtworkBackground(void);
#define SGRKeyPlayerNoClipBackground @"spotifyglass.redesign.player.noClipBackground"
SGRPlayerBackgroundKind SGRPlayerNoClipBackground(void);
void SGRSetPlayerNoClipBackground(SGRPlayerBackgroundKind kind);
// The preview can simulate a missing clip independently of the playing track.
void SGRPlayerConfigureField(SGRArtworkField *field, BOOL withoutClip);
// Entering or leaving Animated invalidates the current walk and its pending poster.
void SGRPlayerBackgroundDidChange(void);
// The names of the artwork's choices, Still to Visualizer, in order: the Player page's segments.
NSArray<NSString *> *SGRPlayerBackgroundNames(void);
// A small drawing of one, filling `size`, into the current context.
void SGRPlayerBackgroundDraw(SGRPlayerBackgroundKind kind, CGSize size);
// The Player page's row of them, a swatch for each; `picked` runs once a new one is in effect (BackgroundPictures.m).
@class SGModRow;
SGModRow *SGRPlayerBackgroundRow(void (^picked)(void));

#pragma mark - black or a photo behind the player (PlayerBackdrop.m)

// Posted on the main thread when a prepared photo is ready, from disk or a successful import.
extern NSNotificationName const SGRPlayerPhotoDidChangeNotification;
// Lays black or the photo over the field while the background is one of them, and takes it away otherwise; the
// field's layout calls it before the clip's (PlayerField.x).
void SGRPlayerBackdropLaidOut(SGRArtworkField *field);
// Whether black or a photo lies over the field.
BOOL SGRPlayerBackdropShowing(void);
// The lyrics came or went: the photo takes a little more dim and a blur behind them.
void SGRPlayerBackdropLyricsChanged(void);
// A view drawing the chosen black or photo, for the Player page's card; nil for the artwork's choices.
UIView *SGRPlayerBackdropPreview(void);
// Loads and prepares the stored photo off main, once. The optional completion runs on main (immediately
// when already prepared) with whether a photo is available; callers keep their current look meanwhile.
void SGRPlayerLoadPhoto(void (^done)(BOOL available));
// The photo library over `from`, one image: a picked one is stored, and `done` runs on the main thread with
// whether it was (NO when canceled).
void SGRPlayerPickPhoto(UIViewController *from, void (^done)(BOOL stored));

// The field behind the player, nil until the player has laid out once (PlayerField.x).
SGRArtworkField *SGRPlayerField(void);
UIColor *SGRPlayerOpeningColor(void);
// Sync the live field with the current clip lookup and hold its motion when paused or covered.
void SGRPlayerHoldField(void);
// Reconcile the live field's artwork with the playing track when lyrics or wide layout opens.
void SGRPlayerRefreshFieldArtwork(void);

#pragma mark - the player's margins and rhythm

// The Music app's side margin: the title row and the progress bar (SGRPlayerHoldMargin) and
// the volume row (PlayerFooter.x) start this far in from the player's edges, where Spotify's own sit nearer.
static const CGFloat SGRPlayerSideMargin = 32;
// Insets `view`, which Spotify's constraints lay out in its superview (a unit's view), on both sides so that its content,
// starting `contentX` in from the view's own leading edge, starts SGRPlayerSideMargin in from the superview's. Called
// after each of Spotify's layout passes; the inset is measured from the native leading pin and the `contentX` of the pass
// that inset the view (later ones are of the inset view's own layout and are not used) and added to the constants of Spotify's side
// constraints (each one's own constant kept), so it never compounds, the content inside lays out for the new width, and
// a view Spotify already insets as far is left alone.
void SGRPlayerHoldMargin(UIView *view, CGFloat contentX);
typedef NS_ENUM(NSUInteger, SGRRhythmLeaf) { SGRRhythmArtist, SGRRhythmSlider, SGRRhythmPlay };
@protocol SGRRhythmReporter
- (void)sgr_noteRhythmLeaf:(UIView *)leaf role:(SGRRhythmLeaf)role inStack:(UIStackView *)stack;
@end
static inline void SGRPlayerNoteRhythmLeaf(UIView *unit, SGRRhythmLeaf role, UIView *leaf) {
    for (UIView *view = unit; view; view = view.superview) {
        id<SGRRhythmReporter> pending = objc_getAssociatedObject(view, @selector(sgr_noteRhythmLeaf:role:inStack:));
        if (!pending) continue;
        [pending sgr_noteRhythmLeaf:leaf role:role inStack:(UIStackView *)view];
        return;
    }
}
// The Music app's gap from the volume row's middle to the footer row's middle: the footer's rhythm makes the room for it
// (PlayerFooter.x) and the volume row stands this far over the footer where the room allows (PlayerVolume.m).
static const CGFloat SGRPlayerVolumeToRow = 50;

CGFloat SGRPlayerPlayingSlotY(UIView *player);

#pragma mark - the cover (PlayerArtwork.x)

#define SGRKeyPlayerCoverCD @"spotifyglass.redesign.player.coverCD"
void SGRPlayerCoverStyleChanged(void);
void SGRPlayerRefreshCoverSpin(void);
BOOL SGRPlayerReplacedCoverList(UIView *list);
// Whether `view`'s alpha is currently zeroed by the lyrics overlay (cover list or floating unit).
BOOL SGRPlayerOverlayFaded(UIView *view);

// The sideways list of covers behind the player, nil until one has laid out.
UIView *SGRPlayerCoverList(void);
// The cover on screen itself (its corners clip, its transform is the paused shrink), nil when none has laid out:
// a square clip plays inside it (PlayerMotion.x).
UIView *SGRPlayerShowingCover(void);
UIView *SGRPlayerTrackMetadata(void);
void SGRPlayerCancelTrackMotion(void);
// The cover on screen as it is drawn, its paused shrink included, in `host`'s coordinates; CGRectNull
// when no cover has laid out.
CGRect SGRPlayerCoverFrameIn(UIView *host);
CGRect SGRPlayerOpeningCoverIn(UIView *host);
void SGRPlayerLandOpeningCover(UIView *host);
CGRect SGRPlayerCoverCDFrameIn(UIView *host, CFTimeInterval *phase);
@class SGRPlayerCoverCDView;
SGRPlayerCoverCDView *SGRPlayerShowingDisc(void);

// An attachment to the transitioning view, so detaching it retires the visual in the same turn.
@interface SGRMorphAttachment : UIView
@property(nonatomic,copy) dispatch_block_t retired;
- (void)retireOnStop:(UIViewPropertyAnimator *)animator;
- (void)retire;
@end
BOOL SGRCompactMorphSupported(Class compact);
void SGRPlayerMorphLeavingPage(UIView *player);
// The scale the cover is drawn at: the chosen size while playing, its shrink while paused, so a stand-in can draw its
// corners the size the cover's are.
#define SGRKeyPlayerCoverShape @"spotifyglass.redesign.player.coverShape"
#define SGRKeyPlayerCoverSize @"spotifyglass.redesign.player.coverSize"
static const NSInteger SGRPlayerCoverSizeLeast = 70;
NSInteger SGRPlayerCoverSize(void);
CGFloat SGRPlayerCoverRadius(void);
void SGRPlayerCoverLookChanged(void);
CGFloat SGRPlayerCoverScale(void);
void SGRPlayerBindColumnCover(UIImageView *cover);
// The band that cover sits in -- the room the player gives its artwork, between the header row and the
// title -- in `host`'s coordinates; CGRectNull when no cover has laid out.
CGRect SGRPlayerArtworkAreaIn(UIView *host);
// Hides the cover on screen and its shadow, or shows them again, for a stand-in to fly in its place
// (PlayerMorph.x). Until NO, every cover laid out on screen is hidden too, the first open's included.
void SGRPlayerSetCoverHidden(BOOL hidden);
// A header row taking touches (`live`) or letting them go (PlayerHeader.x, on each of its layouts), in `player`, the
// player's own view holding it, or nil: the cover, lifted to the Music app's top, stays under every live row in its own
// player, wherever the row is moved in it.
void SGRPlayerCoverUnderRow(UIView *row, BOOL live, UIView *player);
// The lowest bottom, in `view`'s coordinates, of those live rows in the player holding `view`, where each is now;
// -CGFLOAT_MAX when there is none. The cover stays under it, and so does the lyrics' thumbnail (PlayerLyrics.x).
CGFloat SGRPlayerLiveRowBottomIn(UIView *view);
// The footer's rhythm holds `player`'s bottom stack without the volume row's room, the title row SGRPlayerVolumeToRow
// lower (`without`), or no longer (PlayerFooter.x): the covers in `player` lay out again, taking half of that room.
void SGRPlayerStackWithoutVolume(UIView *player, BOOL without);
// A header row in `view`'s window shows something to read besides the grabber: where it plays from, Spotify's live
// arrow, the AI DJ's buttons (the rows SGRPlayerCoverUnderRow is told are live). The clip's dim covers it
// (PlayerMotion.x), which hears of each change through SGRPlayerMotionHeaderChanged.
BOOL SGRPlayerHeaderShowsIn(UIView *view);
void SGRPlayerMotionHeaderChanged(void);

#pragma mark - the title (PlayerTitle.x)

UIFont *SGRPlayerTitleFont(UIContentSizeCategory largest);
UIFont *SGRPlayerArtistFont(UIContentSizeCategory largest);
UIColor *SGRPlayerArtistColor(SGRArtworkField *field);

// The title the redesign shows for a track, simplified or translated as the Lyrics page sets, and in
// \`shownArtist\` the artist; the title as given while neither is on or nothing is in. Main thread.
NSString *SGRShownTitle(NSString *trackID, NSString *title, NSString *artist, NSString **shownArtist);
// Finds Spotify's title and artist labels in the information unit's view and has them show the title above, in the
// Music app's type.
void SGRShownTitleWatch(UIView *unit);
// The lyrics came or went (SGRPlayerLyricsChanged): the two labels take the type for it, 17 over 15 beside the
// lyrics' thumbnail, 20 over 20 otherwise.
void SGRShownTitleRestyle(void);
// The lyrics slide the title's arranged view `slide` points toward the row's trailing controls, 0 when they do not
// (PlayerLyrics.x): the title, and its explicit mark, then end that much and a gap sooner.
void SGRShownTitleSlide(CGFloat slide);

// Auxiliary title-row action slot (PlayerTitle.x): one slot immediately leading Add/More (mirrored in RTL),
// consumed exclusively by either the relocated AI DJ button (DJPlayer.x) or the icon-only video/audio switch
// (PlayerLyricLine.x).
#define SGRPlayerTitleMenuDidUpdateNotification @"SGRPlayerTitleMenuDidUpdateNotification"
#define SGRTitleVideoSwitchIdentifier @"retrine.player.titleVideoSwitch"
// PlayerTitle.x: register/update the live video/audio switch control from FloatingElementsUnit.
// Returns YES only when the title-row icon button is mounted in the auxiliary slot.
BOOL SGRPlayerTitleSetVideoSwitch(UIControl *control, BOOL videoActive, BOOL (^onTap)(void));
// PlayerTitle.x: observe title-row layout/visibility/page-open changes so FloatingElementsUnit can reconcile.
void SGRPlayerTitleSetFloatingObserver(void (^observer)(void));
// PlayerTitle.x: bind the AI DJ footer holder for title-row relocation. `place` is called whenever the auxiliary slot
// comes, goes or moves, possibly from inside a layout pass: it may only position the footer's glyphs and the DJ holder.
void SGRPlayerTitleBindDJ(UIView *footerHost, UIView *djHolder, void (^place)(void));
void SGRPlayerTitleSetDJRefuse(UIControl *button);
// PlayerTitle.x: the reserved DJ auxiliary slot converted into `host`'s coordinates (call after SGRPlayerLowerRow).
// Returns NO and sets *rectOut = CGRectNull when DJ is not currently relocated.
BOOL SGRPlayerTitleDJSlotRectIn(UIView *host, CGRect *rectOut);

#pragma mark - iPad (PlayerLyrics.x, Redesigned/NowPlayingBar/NowPlayingBar.x)

// The iPad layouts, the two column player and the capsule mini player, run in an iPad window of regular width; an
// iPhone and an iPad window of compact width (a narrow Split View or Slide Over) keep the ordinary ones. No switch.
static inline BOOL SGRPlayerIPadRegular(UIView *view) {
    UITraitCollection *traits = view.window.traitCollection;
    return traits.userInterfaceIdiom == UIUserInterfaceIdiomPad && traits.horizontalSizeClass == UIUserInterfaceSizeClassRegular;
}

// A player can extend beyond its window while Spotify's scroll container is inset or translated.
// Both columns use the visible safe rectangle, in the player's coordinates, not just its own bounds.
static inline CGRect SGRPlayerVisibleSafeArea(UIView *view) {
    UIWindow *window = view.window;
    CGRect safe = window.safeAreaLayoutGuide.layoutFrame;
    if (@available(iOS 26.0, *)) {
        if (window.traitCollection.userInterfaceIdiom == UIUserInterfaceIdiomPad) {
            // The ordinary safe area excludes bars, not the window controls in a corner.
            // Keep the columns below that system-owned region, including full-screen windows.
            UIViewLayoutRegion *region = [UIViewLayoutRegion safeAreaLayoutRegionWithCornerAdaptation:UIViewLayoutRegionAdaptivityAxisVertical];
            safe = UIEdgeInsetsInsetRect(window.bounds, [window edgeInsetsForLayoutRegion:region]);
        }
    }
    CGRect windowSafe = [view convertRect:safe fromView:window];
    return CGRectIntersection(UIEdgeInsetsInsetRect(view.bounds, view.safeAreaInsets), windowSafe);
}

#pragma mark - the lyrics in the player (PlayerLyrics.x)

// The two column player: on an iPad of regular width a player wide enough for both columns (Spotify's expanded player,
// not its side panel) keeps the cover and Spotify's bottom stack in a column on the leading side and shows the lyrics,
// or the queue (PlayerQueue.m's list), in a column beside it. Whether the open player is laid out so.
BOOL SGRPlayerTwoColumns(void);
// Which the side column shows: the lyrics while SGRPlayerLyricsOpen, else the queue. The lyrics show by default when
// the track has them; the footer's lyrics and queue glyphs pick one, for as long as the player stays open.
BOOL SGRPlayerQueueSideShown(void);
// The footer's queue glyph selects the queue in the side column.
void SGRPlayerToggleQueueSide(void);
// How the footer's queue button shows the queue (Player > Controls > Queue): 0, Spotify's own queue screen; 1, the
// Music app's, in the player itself, the cover a thumbnail over it as for the lyrics (PlayerLyrics.x, PlayerQueue.m).
// Read at launch. In two columns either choice selects the side column's queue.
#define SGRKeyPlayerQueueHistory @"spotifyglass.redesign.player.queueHistory"
#define SGRKeyPlayerQueueStyle @"spotifyglass.redesign.player.queueStyle"
typedef NS_ENUM(NSInteger, SGRPlayerQueueStyleKind) { SGRPlayerQueueStyleSpotify, SGRPlayerQueueStyleMusic };
SGRPlayerQueueStyleKind SGRPlayerQueueStyle(void);
// The one column's queue page: opens it, turns the page from the lines to it, or puts the cover back while it shows.
// In the two columns it picks the side column's queue.
void SGRPlayerToggleQueuePage(void);
// Whether the player shows the queue: the side column's, or the one column's page.
BOOL SGRPlayerQueueShown(void);
// Whether the page over the cover is up in the one column, with the lines or the queue: what the cover's thumbnail and
// the title beside it follow. In the two columns, whether the side column shows the lines.
BOOL SGRPlayerPageOpen(void);
// The mini player's lyrics button: the player, opened next, shows the lyrics once it is up (both layouts; nothing for
// a track without lyrics). Called before the player is asked to open.
void SGRPlayerShowLyricsOnOpen(void);

// Whether the playing track has lyrics the player can show.
BOOL SGRPlayerLyricsAvailable(void);
// Whether the playing track has none: its grace is over and nothing is looking for them any more.
BOOL SGRPlayerLyricsNone(void);
// Whether the player is showing them (not the queue page in their place).
BOOL SGRPlayerLyricsOpen(void);
void SGRPlayerLyricsStayAway(void);
// Hides a control without room or while lyrics are alone; only fitting controls return when they wake.
BOOL SGRPlayerLyricsFadeView(UIView *view, BOOL fits);
// Shows them, or puts the cover back; does nothing when there are none to show.
void SGRPlayerToggleLyrics(void);
void SGRPlayerOpenPreviewLyrics(UIView *preview);
// Opens the transcript of the podcast episode playing, which stands in for lyrics. NO for anything else (PlayerFooter.x).
BOOL SGRPlayerOpenTranscript(void);
// Called by PlayerLyrics.x whenever either of those two changed, so the footer's lyrics glyph follows
// (PlayerFooter.x). It returns at once when nothing changed.
void SGRPlayerLyricsChanged(void);
// The lyrics glyph of the footer, made on first ask in `host` and kept there; the ordinary player's footer
// (PlayerFooter.x) and the AI DJ's (DJPlayer.x) share it. Only the one asked for last is followed by
// SGRPlayerLyricsChanged, which is the footer on screen: each layout of a footer asks again.
@class SGRGlyphButton;
SGRGlyphButton *SGRPlayerLyricsGlyphIn(UIView *host);
SGRGlyphButton *SGRPlayerLyricsGlyphInWindow(UIWindow *window);
SGRGlyphButton *SGRPlayerQueueGlyphIn(UIView *host, BOOL djFooter);
// An Endless_DJMusicImpl class of the AI DJ's player by its Swift name, under the mangled spelling or the
// dotted one the trees print; nil when the app has neither.
static inline Class SGRDJClass(NSString *name) {
    NSString *module = @"Endless_DJMusicImpl";
    NSString *mangled = [NSString stringWithFormat:@"_TtC%lu%@%lu%@", (unsigned long)module.length, module, (unsigned long)name.length, name];
    return NSClassFromString(mangled) ?: NSClassFromString([NSString stringWithFormat:@"%@.%@", module, name]);
}
// What fades a few seconds after the last touch while the lyrics play, as the lines grow into the room
// (PlayerLyrics.x): nothing, everything but the lines, or the controls under the title row alone. A scroll
// through the lines hides the same views, everything when the choice is Off. The key was a switch first: its
// NO and YES are the first two indexes, and unset reads as the switch did.
#define SGRKeyLyricsAutoHide @"spotifyglass.redesign.lyrics.autoHide"
typedef NS_ENUM(NSInteger, SGRLyricsHide) { SGRLyricsHideOff, SGRLyricsHideAll, SGRLyricsHideControls };
SGRLyricsHide SGRLyricsHideMode(void);
@class SGModRow;
// The Lyrics page's choice of it (PlayerSettings.m).
SGModRow *SGRLyricsHideRow(void);
// Whether Sing's mic stays while the lyrics are on their own under either Hide the controls choice; off, it goes with
// the controls, as the Music app's does (it always stays while Sing is on). On until switched off, as before the
// switch existed; applies at once.
#define SGRKeyLyricsKeepMic @"spotifyglass.redesign.lyrics.keepMic"
SGModRow *SGRLyricsKeepMicRow(void);
#define SGRKeyLyricsBehindMic @"spotifyglass.redesign.lyrics.behindMic"
SGModRow *SGRLyricsBehindMicRow(void);

// A volume slider under the controls (PlayerVolume.m), the system's: this iPhone's, or the Connect device's.
// On until switched off. Placed by the footer's layout, between the controls (`controls`) and the footer row
// (`row`), both arranged in Spotify's bottom stack, `margin` in from each side: SGRPlayerVolumeToRow over the footer row
// where the room allows while the footer keeps the Music app's rhythm (`rhythm`: taller than wide, one column), else
// halfway between the play button and the footer's glyphs.
#define SGRKeyPlayerVolume @"spotifyglass.redesign.player.volume"
BOOL SGRPlayerVolumeOn(void);
// The colors of the progress bar (PlayerControls.x) and the volume row, translucent as the Music app's: the fill a light
// white the background shows through, whole white while `lit` (a finger scrubs), and the track dimmer; both more opaque
// under Increase Contrast.
UIColor *SGRPlayerBarFill(BOOL lit);
UIColor *SGRPlayerBarTrack(void);
// The same over `view`'s backdrop: the alpha that lands where the Music app's white, added to it, does (PlayerControls.x);
// `volume` for the volume row's fill, which the Music app draws brighter than the progress bar's.
UIColor *SGRPlayerBarFillOver(UIView *view, BOOL lit, BOOL volume);
UIColor *SGRPlayerBarTrackOver(UIView *view);
// The resting volume slider uses capsule track images. The progress slider instead clips two adjoining fills to
// one capsule so even a sub-cap segment paints proportionally. Both grow about their middle while held.
static const CGFloat SGRPlayerBarHeight = 7;
UIImage *SGRPlayerBarImage(UIColor *color, CGFloat height);
CGFloat SGRPlayerBarDragHeight(CGFloat height);
// The progress bar's held capsule rail reused by PlayerVolume.m while a volume slider is dragged.
void SGRPlayerHoldVolumeBar(UISlider *slider, BOOL held);
void SGRPlayerHeldVolumeBarMoved(UISlider *slider);
void SGRPlayerDropVolumeBar(UISlider *slider);
// After the row painted its sliders' tracks again (a new backdrop reading): the rail, held or shrinking back, in the new
// colors over the new track images. Nothing for a slider without one.
void SGRPlayerRepaintHeldVolumeBar(UISlider *slider);
// YES when the row shows; NO when it is off, has no controls to sit under or no room between them and the footer.
BOOL SGRPlayerPlaceVolume(UIView *stack, UIView *controls, UIView *row, CGFloat margin, BOOL rhythm);

// Follow the cover (PlayerCoverAccent.x): the player's lit controls painted in the cover's color instead of the accent.
// Off until switched on, read at launch. The cover's color (a gray one gives the accent back), and a paint of Spotify's
// bottom stack, which the footer's layout asks for. The switch's key is the Kit's (SGRAccent.h): it keeps the accent's
// provenance hooks installed under Spotify's green.
BOOL SGRPlayerFollowsCover(void);
void SGRPlayerSetCoverAccent(UIColor *cover);
void SGRPlayerPaintCover(UIView *stack);

// Glass circles behind the AI DJ's header down arrow and ⋯ (PlayerHeader.x; the ordinary player's header has only the
// grabber). On until switched off; off, the buttons are Spotify's as drawn, with their actions, touches and
// accessibility, and the grabber stays. Followed at once (SGRPlayerLookChanged).
#define SGRKeyPlayerHeaderGlass @"spotifyglass.redesign.player.headerGlass"
#define SGRKeyPlayerHideContext @"spotifyglass.redesign.player.hideContext"
#define SGRKeyPlayerHideDislike @"spotifyglass.redesign.player.hideDislike"
#define SGRKeyPlayerHideAIChat @"spotifyglass.redesign.player.hideAIChat"
#define SGRPlayerDislikeIdentifier @"feedback_headunit_right_ban_button_accessibility_identifier"
#define SGRPlayerContextChangedNotification @"SGRPlayerContextChanged"
// The Music app's glyphs in the footer row (PlayerFooter.x) and the AI DJ's (DJPlayer.x): AirPlay audio for Connect and a
// bulleted list for the queue over Spotify's own, a quote bubble for Lyrics, and the DJ button as a waveform. On until
// switched off; off, Spotify's Connect and queue glyphs show again in the colors and state Spotify gives them, Lyrics and
// the AI DJ's Queue draw Spotify's Encore glyphs (SGRPlayerFooterGlyph), and the DJ button its blue disc. Followed at
// once (SGRPlayerLookChanged).
#define SGRKeyPlayerMusicIcons @"spotifyglass.redesign.player.musicIcons"
#define SGRKeyPlayerDeviceSymbols @"spotifyglass.redesign.player.deviceSymbols"
#define SGRKeyPlayerDeviceSpeakerIcon @"spotifyglass.redesign.player.deviceSpeakerIcon"
#define SGRKeyPlayerLitDevice @"spotifyglass.redesign.player.litDevice"
// Not a setting: each Bluetooth output's Apple product ID read over Bluetooth LE, by port UID (PlayerRouteModel.m). Left
// out of exported settings, since it describes this phone's accessories.
#define SGRKeyPlayerBluetoothProducts @"spotifyglass.redesign.player.bluetoothProducts"
void SGRPlayerRefreshConnect(void);
// The footer's Connect glyph while it names the product this iPhone plays through (AirPods, Beats, a HomePod), for
// Spotify's Connect sheet (PlayerConnectSheet.x); nil while a Connect device plays, the output has only a generic glyph,
// it changed since the player last looked, or the switch above is off.
NSString *SGRPlayerLocalProductSymbol(void);
BOOL SGRConnectIsPlayingRemotely(void);
NSString *SGRPlayerBluetoothProductSymbol(NSUInteger product);
void SGRPlayerWatchProduct(UIViewController *sheet, BOOL visible);
extern NSNotificationName const SGRLocalProductChanged;
// What one of the redesign's footer buttons draws (PlayerFooter.x): its own symbol while the switch above is on; while
// it is off, Spotify's Encore glyph `encoreName` ("quote", "quoteActive" or "queue") in its place, in the
// symbol's color, the symbol hidden. Asked on every pass of the footer, so the switch reaches it live; hands back the
// view that draws, for the press. A build without that glyph keeps the symbol.
@class SGRGlyphButton;
UIView *SGRPlayerFooterGlyph(SGRGlyphButton *button, NSString *encoreName);
// The unit views that draw what those two switches change, each made to lay out again when one is flipped on the
// Player page (PlayerSettings.m), so the open player follows without a restart. Watching a view again changes nothing.
void SGRPlayerWatchLook(UIView *unitView);
void SGRPlayerLookChanged(void);
// Music app icons flipped: the Connect glyph is looked up again, the connected device's own with them on (PlayerFooter.x).
void SGRPlayerMusicIconsChanged(void);

// Shuffle and repeat left out of the controls (PlayerControls.x), each on its own switch under Hide on the player, the
// way the Music app keeps them off its main controls. Off until switched on, read at launch. The buttons go by alpha
// and keep their slots, so previous, play and next stay centered; with neither shown (both hidden, or a row Spotify
// builds without them), in portrait, previous and next move out from play (PlayerControls.x, spreadSkips).
#define SGRKeyPlayerHideShuffle @"spotifyglass.redesign.player.hideShuffle"
#define SGRKeyPlayerHideRepeat @"spotifyglass.redesign.player.hideRepeat"

// The lyrics turn sideways with the phone onto a landscape screen of their own (PlayerLandscape.x). On
// until switched off. Shown or put away by hand for the harness.
#define SGRKeyLyricsLandscape @"spotifyglass.redesign.lyrics.landscape"
// The player turns onto it too with its lyrics closed, laid out as for a track without lines. Off until switched on
// (PlayerSettings.m), read at each turn. Either switch on turns a player whose lyrics are open.
#define SGRKeyPlayerLandscape @"spotifyglass.redesign.player.landscape"
#define SGRKeyLandscapeCinema SGRKeyPlayerLandscape @".cinema"
#define SGRKeyLandscapeRight SGRKeyPlayerLandscape @".right"
#define SGRKeyLandscapeClock SGRKeyPlayerLandscape @".clock"
#define SGRKeyLandscapeProgress SGRKeyPlayerLandscape @".progress"
#define SGRKeyLandscapeLyricsFirst SGRKeyPlayerLandscape @".lyricsFirst"
#define SGRKeyLandscapeAwake SGRKeyPlayerLandscape @".awake"
#define SGRKeyLandscapeTapOnly SGRKeyPlayerLandscape @".tapOnly"
#define SGRKeyLandscapeButton1 SGRKeyPlayerLandscape @".button1"
#define SGRKeyLandscapeButton2 SGRKeyPlayerLandscape @".button2"
typedef NS_ENUM(NSInteger, SGRLandscapeAction) {
    SGRLandscapeNone, SGRLandscapeQueue, SGRLandscapeSave, SGRLandscapeShuffle, SGRLandscapeRepeat
};
static inline NSArray<NSString *> *SGRLandscapeActionNames(void) {
    return @[SGL(@"settings.appearance.glass_tint.none", @"None"), SGL(@"settings.player.ipad.queue", @"Queue"),
             SGL(@"player.menu.add.save", @"Save to Your Library"), SGL(@"settings.player.ipad.shuffle", @"Shuffle"),
             SGL(@"settings.player.ipad.repeat", @"Repeat")];
}
void SGRPlayerRotateLyrics(void);
// Goes up only over the player on screen, in its scene.
void SGRPlayerShowLandscape(BOOL show);
BOOL SGRPlayerLandscapeCovers(UIWindow *window);
void SGRPlayerPreparePortraitLyricsForReveal(void);
BOOL SGRPlayerInteractiveMorph(void);
// The playing track's lines came in, or turned out to be none: the landscape screen lays out for it.
void SGRPlayerLandscapeLinesChanged(void);
void SGRPlayerLandscapeCoverStyleChanged(void);
void SGRPlayerLandscapeVideoChanged(void);
void SGRPlayerLandscapeBackgroundChanged(void);
UIView *SGRPlayerSpotifyView(void);
BOOL SGRPlayerCoveredBySheet(void);
BOOL SGRPlayerVideoShowing(void);
NSURL *SGRPlayerMotionClip(UIImage **poster);
extern NSNotificationName const SGRPlayerMotionDidChangeNotification;
UIView *SGRPlayerMakeVolumeRow(void);
UIView *SGRPlayerVolumeRowInked(UIColor *ink, UIColor *empty);
UIColor *SGRPlayerLitColor(void);
UIButton *SGRPlayerMenuIn(UIView *host, dispatch_block_t turnBack);
void SGRPlayerOpenConnect(void);
NSString *SGRPlayerRouteName(void);
extern NSNotificationName const SGRPlayerRouteDidChangeNotification;

// Animated's full-screen cover (PlayerMotion.x): a track with no clip shows its cover behind the player the way a clip
// is shown, as a still, in place of the ordinary cover. Off until switched on; the open player follows the switch at
// once (SGRPlayerStillChanged, from the Player page).
#define SGRKeyPlayerAnimatedStill @"spotifyglass.redesign.player.animatedStill"
BOOL SGRPlayerStillOn(void);
// The Player page switched the full-screen cover on or off: the open player follows at once. Switching it on
// switches the Visualizer without a clip off.
void SGRPlayerStillChanged(void);
// Animated's Visualizer for a track with no clip (PlayerMotion.x, PlayerVisualiser.m): off until switched on. Switching
// it on switches the full-screen cover off (the last one switched on wins); the open player follows at once.
#define SGRKeyPlayerAnimatedVisualiser @"spotifyglass.redesign.player.animatedVisualizer"
BOOL SGRPlayerAnimatedVisualiserOn(void);
#define SGRKeyPlayerHoldNoClip @"spotifyglass.redesign.player.holdNoClip"
BOOL SGRPlayerNoClipHoldEnabled(void);
BOOL SGRPlayerTrackHasNoClip(void);
void SGRPlayerAnimatedVisualiserChanged(void);
// With both switches saved on, the full-screen cover stays and the Visualizer switch goes off. Called at start and on
// every pass of SGRPlayerVisualiserUpdate; the fallback is never wanted while the cover is on.
void SGRPlayerReconcileFallbackSwitches(void);
// The Visualizer is wanted in place of the cover: the switch is on, the playing track's lookup finished with no clip,
// and a clip would be wanted (Animated, Spotify's video not showing, Reduce Motion and Low Power Mode off). NO while
// the lookup is out.
BOOL SGRPlayerVisualiserFallbackWanted(void);
// The animated artwork follows the lyrics: blurred behind them (PlayerMotion.x).
void SGRPlayerMotionLyricsChanged(void);
#if SG_CLOVER
void SGRPlayerMotionCoverReplaced(BOOL replaced);
#endif
// The field was laid out (PlayerField.x): the clip goes onto it, and the cover is hidden or shown again.
void SGRPlayerMotionFieldLaidOut(void);
// The player's field is on screen and its controller has not disappeared. Main-thread changes only.
BOOL SGRPlayerIsVisible(void);
// An interactive close has begun (viewWillDisappear) and has not finished yet, while the field is still in its window.
BOOL SGRPlayerClosePending(void);
void SGRPlayerFieldMorphChanged(id morph, BOOL active);
// The settled field in window coordinates, or CGRectNull. Coverage requires didAppear and a finished
// opening morph, and ends at willDisappear. Moving or resizing a settled field also notifies.
CGRect SGRSettledPlayerRect(UIWindow *window);
FOUNDATION_EXPORT NSNotificationName const SGRPlayerVisibilityDidChangeNotification;
@class SGRProgressClock;
extern __thread __unsafe_unretained SGRProgressClock *SGRWritingProgress;
BOOL SGRPlayerScrubOwns(UIView *output);
void SGRProgressSliderWrote(UISlider *slider);
void SGRProgressOutputMounted(UIView *view);
void SGRProgressRailChanged(UISlider *slider, BOOL tracking);
void SGRProgressPlaybackChanged(double seconds, double rate);
void SGRProgressVisibilityChanged(void);
void SGRProgressControlsFaded(BOOL finished);
void SGRPlayerInkHidden(BOOL hidden);
// A cover in the player laid out: hides it while a clip plays.
void SGRPlayerMotionCoverLaidOut(void);
// A clip is playing in place of the cover, which is then hidden.
BOOL SGRPlayerMotionShowing(void);
BOOL SGRPlayerNativeVideoShowing(void);
BOOL SGRPlayerMotionMoving(void);
// The Visualizer's Poster or Cut shows a line (PlayerVisualiser.m): the cover fades away by the clip's own mask so the
// type owns its place, and fades back when `takes` is NO, unless a clip holds it.
void SGRPlayerLyricStageTakesCover(BOOL takes);
// The player's cover card is hidden by a clip or a lyric stage's line; there is no sleeve to fly.
BOOL SGRPlayerCoverHidden(void);
// A view of its own playing that clip, drawn as the player draws it (its foot, the blur under the controls),
// for the Player page's showcase. It plays only in a window, like the player's. While the player has no clip
// it is the playing track's, which the page looks up itself, by the player's sources and Low Data Mode, into
// the store the player reads too: nil until it is in, and with `arrived` given the lookup starts, and
// `arrived` reports a ready clip or a confirmed miss on main, never for a superseded request.
// Without it the preview only answers with a clip already in.
UIView *SGRPlayerMotionPreview(void (^arrived)(BOOL found));
// End the page's preview only: cancel its lookup, invalidate late posters, and release its decoder.
// Shared transfers still needed by the real player are not cancelled.
void SGRPlayerMotionPreviewStop(void);
// How dark the clip is drawn (the dim's opacity, where its gradient is whole) for white text over it to keep
// 4.5:1, or 7:1 with `contrast` (Increase Contrast), when `luminance` is the clip's bright end, its 75th
// percentile of linear luminance; between 0.10 and 0.80, 0.15 more while the lyrics are up.
CGFloat SGRPlayerClipDim(CGFloat luminance, BOOL contrast, BOOL lyrics);
// The bright end of an image's linear luminance (its 75th percentile, read 16 points square), what
// SGRPlayerClipDim takes. Any thread.
CGFloat SGRPlayerImageBrightEnd(CGImageRef image);

#pragma mark - the Visualizer (PlayerVisualiser.m)

// Compatibility exception to the redesign-only prefix: 0.51.0 stores these exact string IDs here.
#define SGRKeyVisualiserStyle @"spotifyglass.visualizer.shader"
#define SGRVisualiserNebulaID @"builtin:nebula"
// The two lyric styles after Lyrics, drawn by PlayerLyricStages.m.
#define SGRVisualiserPosterID @"builtin:poster"
#define SGRVisualiserCutID @"builtin:cut"
extern NSNotificationName const SGRVisualiserStyleDidChangeNotification;
NSArray<NSString *> *SGRVisualiserStyleNames(void);
NSArray<NSString *> *SGRVisualiserStyleIDs(void);
// Invalid or missing storage reads as builtin:hills without rewriting the original value.
NSString *SGRVisualiserStyle(void);
void SGRSetVisualiserStyle(NSString *identifier);
// The user's own pick: the style, and the one shuffle goes back to when it is turned off.
void SGRPickVisualiserStyle(NSString *identifier);
// Shuffle styles: with each new song, while the Visualizer is on screen, a style other than the current one is
// picked at random and made the current style. Off until switched on. Switching it on remembers the current
// style as the user's own; switching it off restores that one.
#define SGRKeyVisualiserShuffle @"spotifyglass.visualizer.shuffle"
#define SGRKeyVisualiserShuffleHome @"spotifyglass.visualizer.shuffle.home"
void SGRVisualiserShuffleChanged(void);
// Ignore heat warnings: the Visualizer keeps moving at a serious or critical thermal state (Low Power Mode and
// Reduce Motion still stop it). Off until switched on. Whether `state` stands the Visualizer down.
#define SGRKeyVisualiserIgnoreHeat @"spotifyglass.visualizer.ignoreHeat"
BOOL SGRVisualiserStandsDownFor(NSProcessInfoThermalState state);
// The switch changed: the Visualizer on screen takes it up now rather than at its next check.
void SGRVisualiserIgnoreHeatChanged(void);
// Per-style parameters (PlayerLyricStages.m), in one dictionary: style id -> { parameter id -> value }.
// A switch is stored as a boolean, a color as "#RRGGBB", a number as itself. A missing or malformed entry reads
// as its default and a number out of range is clamped; storing a parameter's default removes it, and a style left
// with none is removed, so no empty dictionary stays behind.
#define SGRKeyVisualiserParams @"spotifyglass.visualizer.params"
#define SGRVisualiserIntensity @"intensity"
#define SGRVisualiserHalftone @"halftone"   // Poster: switch, on
#define SGRVisualiserInk @"ink"             // Poster: #F4EFE6, Cut: #FFFFFF
#define SGRVisualiserBackdrop @"backdrop"   // Poster's print strength: 0 to 1, 0.6
#define SGRVisualiserGhost @"ghost"         // Poster's words ahead: 0 to 0.5, 0.35
#define SGRVisualiserShade @"shade"         // Cut's background darkening: 0 to 1, 0.75
#define SGRVisualiserMotion @"motion"       // Cut: 0 to 1.5, 1
#define SGRVisualiserSubtitle @"subtitle"   // Cut's whole line: switch, on
// Posted on main when a parameter is stored; the views on screen take it up at once.
extern NSNotificationName const SGRVisualiserParamsDidChangeNotification;
typedef struct { double least, most, step; } SGRVisualiserParamLimits;
// A number's range and step; a switch's 0 to 1, a color's 0 to 0xFFFFFF.
SGRVisualiserParamLimits SGRVisualiserParamLimitsOf(NSString *style, NSString *param);
// A number as itself, a switch as 0 or 1, a color as 0xRRGGBB.
double SGRVisualiserParam(NSString *style, NSString *param);
void SGRSetVisualiserParam(NSString *style, NSString *param, double value);

@class SGModRow;
SGModRow *SGRVisualiserStyleRow(void);
// Local styles only; never changes the player's background kind or creates a player visualizer.
UIViewController *SGRVisualiserSettingsPage(void);

// The background is the Visualizer, or it stands in for a track's missing clip (SGRPlayerVisualiserFallbackWanted)
// and the thermal state does not stand it down.
BOOL SGRPlayerVisualiserShowing(void);
BOOL SGRPlayerVisualiserMoving(void);
// Puts the hills on the field or takes them off as the background says, lays them out, and blurs them while the
// lyrics are open. Called on every layout pass of the field (PlayerField.x), when the lyrics come or go
// (PlayerFooter.x), and when the ⋯ menu switches the background (PlayerMotion.x and here); cheap when nothing
// changed.
void SGRPlayerVisualiserUpdate(void);
// A view of its own drawing the same hills, for the Player page's showcase. It moves only in a window.
UIView *SGRPlayerVisualiserPreview(void);
// Release only the page's cached visualizer and stop its observers, timers and pending palette application.
void SGRPlayerVisualiserPreviewStop(void);
#pragma mark - Mod Settings (PlayerSettings.m)

// The redesign's Player page: a card of the player over the background chosen and the control that picks
// it, the background's rows and the Mini player section under it, then `more`, the sections either look
// shares (App/Pages.m).
UIViewController *SGRPlayerSettingsPage(NSArray *more);
// The redesign's Buttons card for the Player page's shared sections (App/Pages.m): Shuffle, Repeat and Video as toggle
// chips, each selected while its hide key (SGRKeyPlayerHideShuffle, SGRKeyPlayerHideRepeat, SGKeyHideVideoSwitch) is
// effectively off. Shuffle and Repeat start selected, Video unselected. Only SGRPlayerSettingsPage draws the chips.
@class SGModSection;
SGModSection *SGRPlayerButtonsSection(void);

// The play glyph over the play button in `host`, a controls unit's view: the ordinary player's
// (PlayerControls.x) and the AI DJ's (DJPlayer.x) share it, with its state, spinner and tap handling.
void SGRPlayerPlayGlyphIn(UIView *host);

// Transport glyph creation and placement shared by the ordinary and DJ controls (PlayerControls.x).
// Each caller keeps its own association key; the symbol and size apply only when first created.
@class SGRGlyphView;
void SGRPlayerShowRoute(SGRGlyphView *glyph);
SGRGlyphView *SGRPlayerGlyphFor(UIView *owner, const void *key, NSString *symbol, CGFloat size);
void SGRPlayerPlaceGlyph(UIView *view, UIView *host, CGFloat dy);

// A podcast's speed button in the controls unit `host`, its words on one line inside the button, where it takes its
// tap and VoiceOver frames it (PlayerSpeedLabel.m); kept so as Spotify lays the words out again.
void SGRPlayerFitSpeedLabel(UIView *host);

// The footer's shared parts (PlayerFooter.x), for the AI DJ's footer (DJPlayer.x). `row` is the footer unit's view:
// moved down over the home indicator with the controls following, the volume row and Follow the cover placed.
void SGRPlayerLowerRow(UIView *row);
// Connect's glyph in `connect`, laid out and with the device name hidden; nil while it has no size yet, and `host`
// then lays out again on the next turn of the run loop. Leave Connect where it is while it is nil.
UIView *SGRPlayerConnectGlyphIn(UIView *host, UIView *connect);
// Connect's touches only in a 44pt square over its glyph: `holder` is the view of the footer that holds Connect, whose
// own view reaches far past the glyph (over Queue and the DJ button once the glyph is moved).
void SGRPlayerCoverConnect(UIView *holder, UIView *glyph);
// Whether a control is drawn lit: in the accent, judged as Follow the cover judges what it repaints.
BOOL SGRPlayerAccentLike(UIColor *color);
// The color an image is drawn in: the average of its opaque pixels, read once at 16 by 16 and kept on the image; nil
// for one with too few.
UIColor *SGRPlayerImageInk(UIImage *image);

// The tap to seek around the progress bar (PlayerControls.x), apart for the harness: whether a tap at `point`
// in the duration unit's view seeks, and the share of the song a point on the slider stands for, measured
// over the thumb's travel (NAN while the slider has no width).
BOOL SGRSeekTapLands(UIView *unit, UISlider *slider, CGPoint point);
CGFloat SGRSeekShareAt(UISlider *slider, CGPoint point);
void SGRSeekTapForget(void);

// The player's ⋯ (PlayerMenu.m): a button of the mod's beside the title, where the Music app has it, opening the system
// menu: the song's actions first (the title row's add button and Spotify's X among them), the player's own items after.
// PlayerHeader.x hands over Spotify's own ⋯, which it hides, on every pass of the header: its action brings up the
// sheet whose rows the menu shows. Watching it again changes nothing.
void SGRPlayerMenuWatch(UIView *button);
UIMenu *SGRPlayerLyricsHoldMenu(UIView *glyph);
// Called on every pass of the ordinary player's title row (PlayerLyrics.x) with the title's arranged view: the add
// button and Spotify's X go (alpha, and out of VoiceOver's reach) and the ⋯ takes the add button's slot, or the row's
// trailing one where there is none.
void SGRPlayerMenuInTitleRow(UIView *title);
UIControl *SGRPlayerSaveControl(void);
// Whether the redesigned title-row ⋯ button is currently live and mounted in `window` (PlayerMenu.m).
BOOL SGRPlayerMenuAvailableIn(UIWindow *window);
// Register live-control query and selection-time fire callbacks for the hidden podcast Chapters control (PlayerMenu.m).
void SGRPlayerMenuSetChaptersProvider(UIControl *(^live)(void), BOOL (^fire)(void));
