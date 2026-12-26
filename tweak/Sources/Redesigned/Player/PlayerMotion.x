#import "Shared/AnimatedArtwork/SGAlbumCovers.h"
// Player redesign: Animated artwork, the track's Canvas or Apple Music's animated cover behind the player,
// the way the Music app draws it. The clip runs edge to edge from the top, sharp to near its foot, where
// it dissolves into the colors of its last rows, a few of them from side to side, drawn on down to the bottom of
// the field, so it ends in its own colors rather than on the Fluid field. A blur comes in from the seam (from above the controls for a
// Canvas as tall as the screen) and lies under the controls; behind the lyrics the whole clip is blurred.
// The player's square cover goes while a clip plays, so a track without one keeps its cover over Fluid
// (PlayerField.x keeps the field Fluid for this choice). The player's ⋯ menu switches between Animated
// and Fluid at once (Shared/Player/SpeedPitch.h).
//
// The clip is a subview of the field, not of the background plane: the plane's layout brings the field to
// the front on every pass, and a sibling would end up under it. Each of the field's layout passes attaches
// it (SGRPlayerMotionFieldLaidOut), including a field Spotify built again.
// Only the visible, active player requests clips; its current and ahead tickets are released when it leaves.
//
// The clip holds still when the moving field does (SGRField.m): out of a window, with the app not in front,
// while the player opens or closes automatically, and while the song is paused. Under Reduce Motion, Low Power Mode or
// serious heat the clip goes away: the cover stays over Fluid until the clip can be looked up again.
// While a clip is showing, the Fluid field under it is held still too, and once the clip has faded in it is
// hidden (the field's covered): the field's color is what shows above the clip on the pull that dismisses.
//
// The clip is dimmed by how bright it is (SGRPlayerClipDim): three of its frames are measured as it comes in,
// so a white Canvas is drawn darker than a black one and the white text over it keeps its contrast. The dim
// lies only where text does, a band at the top and from above the title down, as the Music app's does:
// over the whole clip it took up to four fifths of its light (issue #101). The band is whole over the status bar,
// and over the header too while it shows something to read (where it plays from, Spotify's arrow, the AI DJ's
// buttons); a header with only the grabber leaves the clip's top to fade in right under the status bar (issue #39).
// Below the title a second black, on top of the dim, deepens toward the bottom of the screen as the Music app's
// player does, so the text there is never on anything lighter than the dim alone. Behind the lyrics it covers the clip.
//
// A track that changes while the player cannot be seen (out of a window, or with the app not in front, which a
// locked phone's player is while it stays in its window) takes the last clip away at once, without a fade, so
// the last track's clip does not greet the player as it opens.
//
// The clip and the cover cross over: the clip fades in from its first frame (the poster, under the video
// until the video has decoded one) as the cover fades out, and fades out as the cover comes back. A clip
// that has drawn no frame of its own after kGiveUp seconds on screen is given up, and the cover comes back.
// On a skip the last clip stays a moment (kHandOver), so a clip already in the store (the next track's is
// fetched ahead, SGMotionFollower) crosses over it with no cover between. During an AutoMix dissolve the stage
// owns the handover instead: only the poster is drawn until the playing song and the clock agree.
//
// A clip that has drawn a frame and then has its item or its looper fail is played again from the same local
// file, the poster and the foot staying as they are, so an AVFoundation failure does not leave it frozen until
// the track changes. At most kRebuildsMost rebuilds per clip (see SGRPlayerMotionRecovery): a file that will not
// play is then given up as one that never drew, and the cover or the Fluid field comes back. Only the item's and
// the looper's own failure is watched: a clip that plays but stands still, or one that never failed, is what
// the opening count is for, and there is no timer polling its clock.
//
// Spotify's music video (Switch to video) draws in one of three of its units, each told by its video surface
// as the video comes and goes: while one shows it, the clip goes and the cover comes back, as for Fluid.
//
// A square clip (Apple Music's square animated covers, no taller than kSquareAspect) plays in the cover itself
// by default, as the Music app plays one: a subview of the cover on screen, so it takes the cover's corners, its
// paused shrink, its swipe and its hiding for the open's flown cover and the lyrics' thumbnail. The field stays
// as it is under the player, and the cover is not hidden, so the rest of the player reads it as an ordinary
// cover (SGRPlayerMotionShowing stays NO). When the full-screen cover switch (SGRKeyPlayerAnimatedStill) is on,
// square clips play full-screen behind the player at least kStillLeastAspect tall instead.
//
// With the full-screen cover on (SGRKeyPlayerAnimatedStill, off until switched on), a track without a playable clip
// (lookup miss, poster/playback failure, or video motion held off by Reduce Motion, Low Power Mode or serious heat)
// shows its cover the way a clip is shown, as a still: the same view (its foot, the blur under the controls, the dim
// and the lyrics' blur), at least kStillLeastAspect tall, so a square cover fills the top of the screen cut at its
// sides, with a scrim of its own under the status bar and the header's controls (kStillScrimTop). The cover is the
// Kit's for the playing track, including the bar's picture while the full-size one and the clip are pending.
// AutoMix can also supply a prefetched cover during a blend.
//
// With the Visualizer without a clip on (SGRKeyPlayerAnimatedVisualiser, off until switched on, and off while the
// full-screen cover is on), the same walk's finding no clip puts the Visualizer on the field in the cover's place
// (SGRPlayerVisualiserFallbackWanted, taken up by PlayerVisualiser.m). Nothing shows while the lookup is out, and a
// clip found later or a skip takes it down.
#import <AVFoundation/AVFoundation.h>
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Kit/SGRMotionBudget.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#if SG_CLOVER
#import "Shared/ShaderPort/SGShaderPort.h"
#endif
#import "Shared/Player/PlayerEvents.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/PlayerVoice.h"
#import "Shared/Player/SGLastTrack.h"
#import "Shared/Player/SpeedPitch.h"
#import "Shared/CustomVideo/CustomVideo.h"
#import "Player.h"
#import "Core/SGPowerMode.h"
#import "Redesigned/Theme/PlayerSkin.h"
#import "PlayerMix.h"
#import "Shared/AutoMix/AutoMixPreview.h"
#import "PlayerCoverSlot.h"
#import "Redesigned/Kit/SGRAnimatedCovers.h"
#import "PlayerLyricLine.h"

extern UIView *SGRPlayerOpeningCoverList(UIView *overlay);

// Where the clip starts dissolving into its foot, as a share of its height.
static const CGFloat kFootFrom = 0.9;
// A cover shorter than the screen (the tall 3:4 one) keeps its own pixels down to near its bottom edge and dissolves
// only over the last of it, as the Music app's does: measured on its player, the cover's dark middle is still dark
// at the cover's bottom edge and only fades into its surroundings below it. Dissolving over the last tenth, into
// the foot's colors, washed the cover out above its own edge (a fog) where the Music app's stays sharp.
static const CGFloat kTallFootFrom = 0.965;
// The share of the poster's (and the playing clip's) height, at its bottom, whose colors the foot is, each column's
// own. The Music app carries what runs down a column of the cover's lower part on to the screen's foot: a lightning
// bolt down the left of a black cover ending a little above the cover's edge kept the left of its foot blue, where the
// last 3% of rows read black there and the foot went a flat gray. The lower quarter holds such a bolt in any frame.
static const CGFloat kFootRows = 0.25;
// Rows read across that band of each clip frame (liveRow).
static const size_t kFootRowSamples = 16;
// The foot's colors from side to side: that many means of the last rows, each over its share of the width, laid
// between by a gradient. A few, so the foot keeps the clip's left and right without columns: a row's own pixels
// stretched on down read as vertical streaks (issue #40).
static const size_t kFootSamples = 4;
// A clip this much taller than wide is a Canvas (9:16), drawn to the window's full height and centered, cut at its
// sides. Apple Music's tall cover (3:4) keeps its own height from the top, whole, as the Music app draws it
// (issues #40 and #57: drawn to the window's height it lost two fifths of its width).
static const CGFloat kCanvasAspect = 1.5;
// A clip no taller than this is square and plays inside the cover; anything taller plays behind the player.
static const CGFloat kSquareAspect = 1.05;
// The blur starts at the seam, or this share of the screen down where that is higher, so it is under the
// controls whatever the clip's shape; it is whole kBlurRamp points below its start.
static const CGFloat kBlurByControls = 0.6, kBlurRamp = 96;
// Seconds a clip may be on screen in front without drawing a frame before it is given up.
static const NSTimeInterval kGiveUp = 5;
// Seconds the last track's clip stays on a skip for the next one's to come in over it.
static const NSTimeInterval kHandOver = 0.4;
// The cover as a still: drawn at least this much taller than wide, and only from a picture this many pixels wide.
static const CGFloat kStillLeastAspect = 4.0 / 3, kStillLeastPixels = 300;
// A still's scrim over the status bar and the header's controls, which a cover's own bright text sits right behind
// (a clip keeps its look without it): this black at the top, gone this many points under the safe area's top, past
// the bottom of the controls. Increase Contrast deepens it by as much as it deepens the dim over a white picture.
static const CGFloat kStillScrimTop = 0.45, kStillScrimBelowSafeTop = 76;
// The dim's floor and ceiling, and what the lyrics add to it.
static const CGFloat kDimLeast = 0.10, kDimMost = 0.80, kDimLyrics = 0.15;
// The dim's band at the top: over the status bar, and down to this share of the screen while the header shows
// something to read, so its text gets it, then gone over kDimFade points (eased as the next constants say).
static const CGFloat kDimTop = 0.14, kDimFade = 108;
// The Music app's top is not a band with an edge: it is darkest at the very top (kDimTopShare of the dim) and
// lightens all the way down. The dim is this share of itself where the band ends (over the status bar), whole only at the top edge, and from there
// it fades out over kDimFade points along a curve (kDimCurve: 1 is a line, more lingers dark near the top and
// clears sooner). Measured on the Music app's player over a white cover (3x, 874 pt): the top is gone 167 pt down,
// and the lower half is untouched down to 23% of the screen, then darkens along x^1.75 (x the share of the way from
// there to the bottom) to the bottom's end, with no knee at the title. The dim and the black over it (kDeepenBottom)
// each follow that curve (kDimEase) from kBottomStart of the screen to its foot, so together they come to the
// measured 0.63 over a white cover.
static const CGFloat kDimTopShare = 0.9, kDimBandShare = 0.49, kDimCurve = 1.5, kDimEase = 1.75, kBottomStart = 0.23;
// How many steps the top's fade is drawn in, and the curve down the lower half.
enum { kDimSteps = 4, kRampSteps = 8 };
// The black over the dim at the bottom of the screen, from none where the lower half starts to darken: the Music
// app's player darkens toward its foot (issue #39).
static const CGFloat kDeepenBottom = 0.40;
// Under a cover shorter than the screen the veil carries the foot, and the Music app's colors there hold nearly their
// brightness to the bottom: over a pink animated cover (3x, 874 pt) they lost an eighth from the times to the foot,
// where the deepening above took two fifths. There the deepening is this much (the lyrics and Increase Contrast keep
// kDeepenBottom).
static const CGFloat kDeepenVeiled = 0.12;
// The Music app's player gets dark only a little at a time, down the whole lower half of the screen, and ends in the
// cover's own color rather than a gray one. The dim over the clip is eased to this share of what the rule
// (SGRPlayerClipDim) asks for, and it grows down the whole lower half (kBottomStart), not over kBlurRamp. Increase
// Contrast and the lyrics keep the full dim, so their contrast is not given up.
static const CGFloat kDimSoften = 0.7;
// A clip that is black or nearly so ends in a gray, not in black: the Music app's player, over a black cover, rises
// from the cover's own black at 27% of the screen to a gray of 17 of 255 at its foot, along x^1.5 (x the share of the
// way from there to the bottom; measured at 3x, 874 pt). It is white over the clip, kLiftFoot of it at the foot, and
// only as far as the clip is black: whole up to kLiftDark of linear luminance (the clip's bright end, as the dim
// reads it, so a black cover with a white sleeve's lettering is still one) and gone from kLiftNone up. A colored
// cover (measured over a dark blue and a dark pink one, bright end 0.15 to 0.25) ends in its own color on the Music
// app's player; the gray lift turned it gray and lighter. Not behind the lyrics.
static const CGFloat kLiftFrom = 0.27, kLiftEase = 1.5, kLiftFoot = 0.066, kLiftDark = 0.04, kLiftNone = 0.12;
// What the Music app's player draws below a cover that is shorter than the screen (its tall 3:4 cover): not the
// poster's last rows stretched down, which stand as a vertical streak, but the cover's foot blurred more the further
// down it goes, and darker. Measured on the Music app's player over an animated cover (3x, 874 pt) and fitted: the
// foot's colors smoothed along the width by a Gaussian of kVeilNear of the width, and from kVeilCrossFrom to
// kVeilCrossTo points below the cover's bottom taken over by the same smoothed by kVeilWide and pulled kVeilMean of
// the way to the foot's mean color, then brought row by row to the luma kVeilFootLuma says.
// It is a small picture (kVeilColumns by kVeilRows) the layer stretches smoothly, drawn once for a cover and a
// layout. It comes in over the clip's last tenth, as the clip dissolves into it.
// Fitted again against the Music app's center-to-side brightness below a dark blue cover (rms error 0.07 against
// 0.65 before): the edge's colors keep their own columns (kVeilNear) and are taken over from the cover's bottom
// edge (kVeilCrossFrom 0) down to kVeilCrossTo. The mean the far color is pulled to weighs each column by its
// brightness plus kVeilMeanFloor, so a dark middle does not pull a bright cover's sides down to it.
// The Music app keeps each column's own color down to the foot: over a black cover with a blue lightning bolt down its
// left side (3x, 874 pt) the left columns stayed blue (106 of 255) to the bottom while the right ones stayed black, where
// a far color pulled 0.67 of the way to the foot's mean cut the bolt off under the title (47). Fitted on that frame: a
// wide smoothing of 0.25 of the width, and 0.2 of the way to the mean (rms 0.020, against 0.030 before).
static const CGFloat kVeilNear = 0.03, kVeilWide = 0.25, kVeilMean = 0.2, kVeilMeanFloor = 0.5;
// Against the Music app's player over a pink animated cover, its colors had come to the mean 76 pt below the cover's
// bottom, where the cover's own dark and light columns still ran on down here: taken over by kVeilCrossTo 70, not 120.
static const CGFloat kVeilCrossFrom = 0, kVeilCrossTo = 70;
// How light the veil ends. Measured on the Music app's player over three animated covers (3x, 874 pt: a light blue and
// pink collage, a dark pink photo, a dark blue one), the foot ends at one luma, 44 to 50 of 255, in each cover's own
// hue, however light or dark the cover's foot was, and gets there in a straight line from the cover's bottom edge (the
// collage's sides: 117, 101, 80, 59 and 47 at 1, 76, 163, 250 and 316 pt below it). A fixed black over the dim and the
// deepening ended a dark cover a third too light and a light one too dark, and darkened late, so the controls stood on
// the cover's colors and the foot came in under them. So each row of the veil takes the luma that straight line puts
// there as it will be seen, the dim and the deepening over it included (veilShade), from what shows at the cover's
// edge to the foot's luma (kVeilFootShare) at the bottom of the screen, scaled by at most kVeilGainLeast to kVeilGainMost of its own.
// The line ends at the bottom of the screen (the ramp's end), not the view's: the view runs the field's bleed (600 pt)
// past it, and a line to there stood a third of the way at the screen's foot, a light cover's foot left gray at 125
// of 255 where the Music app's is 72. A light foot ends lighter than a dark one: kVeilFootShare of what shows at the
// cover's edge (the Music app's 72 under a beige wall at 184, 47 under a collage at 125), never under kVeilFootLuma
// (a dark pink and a dark blue cover end at 50 and 46), joined by a soft maximum of power kVeilFootSoft.
// A foot darker than that floor is not lifted to it: under the black and blue cover the Music app's foot ends about
// kVeilDarkLift of what shows at the cover's edge, so the floor is never more than that.
static const CGFloat kVeilFootLuma = 0.184, kVeilFootShare = 0.38, kVeilFootSoft = 4, kVeilGainLeast = 0.35, kVeilGainMost = 1.8;
static const CGFloat kVeilDarkLift = 1.3;
enum { kVeilColumns = 32, kVeilRows = 48, kVeilSamples = 16 };
// The foot follows the playing clip, not its poster: this often the clip's current frame is read for the colors of its
// last rows (AVPlayerItemVideoOutput), and the colors on screen close this share of the way to them each time, so they
// glide with the clip, as the Music app's lower part moves with its cover.
static const NSTimeInterval kLiveEvery = 1.0 / 5;
static const float kLiveFollow = 0.725375f; // 1 - (1 - 0.35)^3 preserves the 15 Hz easing.
// The material blur under the controls tints the bottom of the player gray, which the Music app's player does not
// have: its colors run on to the bottom untouched. NO leaves the blur's view in place with no effect on it.
static const BOOL kSeamBlur = NO;
// Under a cover shorter than the screen the Music app does not cut from the sharp cover to its colors at one line: the
// cover goes soft from well above its bottom edge (over the title), more the further down, and goes on below its edge
// as itself blurred and mirrored. Replicate the blurred surface rather than attaching another video layer per mirror.
static const CGFloat kSoftFrom = 0.81, kSoftWhole = 1, kSoftRadius = 50, kSoftScale = 0.25;
// Where the blurs come in is not a straight line on the Music app's player but a curve that dips in the middle: over A Sky
// Full of Stars' animated cover its blur starts about 5% of the screen higher at the sides than in the middle, under the
// title. Each copy's mask is a circle's edge through its start in the middle and higher at the screen's sides
// (a radial gradient whose center lies above), not a horizontal band; below where it is whole it is whole all across.
// Below such a cover, as on the Music app's player, the playing clip itself is drawn mirrored at the cover's bottom edge
// and stretched down by SGRHeroMirror, live, so a flash in the clip's foot runs on down to the bottom of the screen,
// under a blur of radius kSoftRadius. The mirror is whole from the cover's edge to the bottom and stands over the
// still veil, which shows only until the clip draws. The stretch keeps the mirror to the clip's last rows: under a
// 3:4 cover (533 of 874 pt) twice reached up a third of the cover, and Photograph's X legs and Rich Man's pick tip
// stood upside down under the controls (134 and 79 of 255 from side to side at the foot), where the Music app's lower
// part is one color across (within 5). Five times reads only the last 13% of the cover down to the foot, so a flash
// there still runs down as light, not as a shape.
// Over it a color adjustment chosen to match the Music app's: a gradient whose alpha takes each color toward kAdjustKeep
// of itself plus kAdjustLift of white,
// from none at kAdjustFrom of the screen to whole at its foot, along x^kAdjustEase (x the share of the way from there
// to the foot). Measured on the Music app's player over Wish You Were Here's animated cover, whose white margins show
// the adjustment alone (3x, 874 pt): white starts to darken at a quarter of the screen and goes on smoothly, 0.82 of
// itself at the title, 0.39 at the foot, which that curve meets within a hundredth all the way down. Started at
// the bottom 0.5675 of the screen and 0.2 into it, and drawn along a line, it left the screen white down to below the title, which vanished in it. Its saturation (2.4 in the same
// matrix) is left out, so the mirror keeps the clip's own colors.
static const CGFloat kAdjustKeep = 0.3, kAdjustLift = 0.0651, kAdjustFrom = 0.25, kAdjustEase = 1.52;
enum { kAdjustSteps = 10 };
// The frames measured for the dim besides the poster, in seconds into the clip (one past its end is skipped).
static const double kMeasuredAt[] = {1, 2};
// Behind the lyrics the clip itself is blurred, a plain Gaussian blur with no material's gray tint over it
// (issue #101), so it keeps its colors as the Fluid field does; the dim keeps the text's contrast.
static NSString *const kLyricsBlurPath = @"filters.gaussianBlur.inputRadius";
static const CGFloat kLyricsBlurRadius = 30;

// A clip that has drawn a frame and then has its item or its looper fail is played again from the same local
// file, at most this many times: a file AVFoundation will not play stops here and the poster or the Fluid
// field comes back, instead of a rebuild for every failure.
static const NSUInteger kRebuildsMost = 3;

typedef NS_ENUM(NSInteger, SGRPlayerMotionRecoveryStep) {
    SGRPlayerMotionRecoveryNothing,   // nothing to do: the clip may not play, never drew, or the failure was answered
    SGRPlayerMotionRecoveryRebuild,   // another player and looper, over the same file
    SGRPlayerMotionRecoveryGiveUp,   // out of rebuilds
};

// One clip's rebuilds: at most kRebuildsMost, over the same local file. A clip is a view of its own, made for
// one track's file, so a replaced track starts with its own count.
typedef struct {
    NSUInteger rebuilds;   // spent on this clip so far
    BOOL drew;   // this clip has drawn a frame of its own, now or before an item swap or a rebuild
    BOOL over;   // given up, or leaving: nothing more is rebuilt
} SGRPlayerMotionRecovery;

static void SGRPlayerMotionRecoveryBegin(SGRPlayerMotionRecovery *recovery) {
    *recovery = (SGRPlayerMotionRecovery){0};
}

// The clip drew a frame, on the player it has now or on one it had before: kept for the life of the clip. The
// layer's readiness goes back to NO for every item the looper swaps in, so readiness NO says nothing about a
// clip that has played: only YES latches, and a later item failing before its own first frame is still the
// failure of a clip that has drawn.
static void SGRPlayerMotionRecoverySaw(SGRPlayerMotionRecovery *recovery, BOOL readyNow) {
    if (readyNow) recovery->drew = YES;
}

// The clip leaves, or another track's replaces it: a pass already on its way does nothing.
static void SGRPlayerMotionRecoveryCancel(SGRPlayerMotionRecovery *recovery) {
    recovery->over = YES;
}

// Another track began while this clip plays (`same` NO: the clip is the last track's). It stays kHandOver for
// the next one's to cross over it, but it is not played again from behind it, so a failure during the handover
// is only the outgoing clip's, and the visual handover is untouched.
static void SGRPlayerMotionRecoveryTrack(SGRPlayerMotionRecovery *recovery, BOOL same) {
    if (!same) SGRPlayerMotionRecoveryCancel(recovery);
}

// A failure answered with the clip as it is: rebuilt while it has drawn a frame (`drew`: one that never did is
// the opening count's, kGiveUp, and a rebuild would only start that count over) and may play (in a window, the
// app in front, the song not paused), given up once the rebuilds are spent, and nothing where it may not play.
static SGRPlayerMotionRecoveryStep SGRPlayerMotionRecoveryRuns(SGRPlayerMotionRecovery *recovery, BOOL mayPlay) {
    if (recovery->over || !recovery->drew || !mayPlay) return SGRPlayerMotionRecoveryNothing;
    if (recovery->rebuilds >= kRebuildsMost) {
        recovery->over = YES;
        return SGRPlayerMotionRecoveryGiveUp;
    }
    recovery->rebuilds++;
    return SGRPlayerMotionRecoveryRebuild;
}

// What the clip's own observations tell it apart by: the player's item, that item failing, the looper failing,
// and the layer drawing its first frame. A value someone else observes on the same object has another context,
// so it is not taken for one of these.
static char SGRPlayerMotionPlayerContext, SGRPlayerMotionItemContext, SGRPlayerMotionLooperContext, SGRPlayerMotionDrewContext;

@interface CAFilter : NSObject
+ (instancetype)filterWithType:(NSString *)type;
@end

#import "Redesigned/Player/PlayerMotionSampling.inc"

@class SGRPlayerMotionView;
static SGRPlayerMotionView *sg_motion;
static BOOL sg_inactive;

static BOOL seen(UIView *view) {
    UIWindow *window = view.window;
    return window && !sg_inactive && UIApplication.sharedApplication.applicationState == UIApplicationStateActive
        && !SGRSceneBackgrounded(window) && !SGRPlayerLandscapeCovers(window);
}

#import "Redesigned/Player/PlayerMotionView.inc"

static SGRPlayerMotionView *sg_coverClip;   // a square clip, in the cover rather than behind the player
static __weak UIView *sg_customVideo;
static NSString *sg_track;   // the track playing
static NSString *sg_shown;   // the track sg_motion is the clip of
#if SG_CLOVER
AVPlayerItem *SGRShaderMotionItem(void) {
    if (![sg_shown isEqual:SGURIString(SGPlayerState().track.URI)]) return nil;
    SGRPlayerMotionView *view = sg_coverClip ?: sg_motion;
    return view.window && !view.hidden ? view.shaderItem : nil;
}
#endif
static NSUInteger sg_begun;   // counts the walks begun, so a poster read for an earlier one is dropped
static NSString *sg_noClip;   // the track whose walk found no clip, until another track's walk begins or its own finds one

BOOL SGRPlayerTrackHasNoClip(void) {
    return sg_noClip && [sg_noClip isEqualToString:SGURIString(SGPlayerState().track.URI)];
}
static NSString *sg_stillOf;   // the identity of the cover sg_motion shows as a still; nil while it is a clip or none
// The clip sg_motion plays and its poster, for the Player page's showcase (SGRPlayerMotionPreview).
static NSURL *sg_motionFile;
static UIImage *sg_motionPoster;
NSNotificationName const SGRPlayerMotionDidChangeNotification = @"SGRPlayerMotionDidChange";

static void setClip(NSURL *file, UIImage *poster) {
    if (sg_motionFile == file && sg_motionPoster == poster) return;
    sg_motionFile = file;
    sg_motionPoster = poster;
    [NSNotificationCenter.defaultCenter postNotificationName:SGRPlayerMotionDidChangeNotification object:nil];
}

NSURL *SGRPlayerMotionClip(UIImage **poster) {
    if (poster) *poster = sg_motionPoster;
    return sg_motionFile;
}
static NSDictionary *sg_shownChoice;
static NSString *sg_shownUID;

@interface SGRMixAnswer : NSObject
@property(nonatomic) SPTPlayerTrack *track;
@property(nonatomic) NSURL *file;
@property(nonatomic) UIImage *poster;
@end
@implementation SGRMixAnswer
@end

@interface SGRMixMotion ()
@property(nonatomic) SGTransitionFacts *plan;
@property(nonatomic) SGRMixAnswer *answer;
@property(nonatomic) SGRPlayerMotionView *outgoing, *picture;
@property(nonatomic) BOOL stillOn, reserved, superseded;
@end

static SGRMixAnswer *sg_ahead;
static SGRMixMotion *sg_mix;
// The clip is in and opaque, so the field under it is covered.
static BOOL sg_covering;
// The list the mask went on, so it comes off even while the player is closed and the list cannot be found,
// and the mask, told from any other.
static __weak CALayer *sg_maskedCovers, *sg_coverMask;

static void updateFieldCoverage(void) {
    SGRArtworkField *field = SGRPlayerField();
    BOOL covered = sg_covering;
#if SG_CLOVER
    covered |= SGShaderPortFieldCoverage(field) != SGShaderPortUncovered;
#endif
    field.covered = covered;
}

// The clip from the top of the field, as wide as it is, its foot down to the bottom of the field's bleed.
static void layOut(void) {
    updateFieldCoverage();
    SGRArtworkField *field = SGRPlayerField();
    if (!sg_motion || !field) return;
    if (sg_motion.superview != field) [field addSubview:sg_motion];
    CGSize size = field.bounds.size;
    CGFloat screen = field.window.bounds.size.height ?: size.height;
    CGRect frame = CGRectMake(0, 0, size.width, MAX(size.height, screen) + field.bleed.bottom);
    if (!CGRectEqualToRect(sg_motion.frame, frame)) sg_motion.frame = frame;
    sg_motion.screenHeight = screen;
    SGRPlayerMotionView *next = sg_mix.picture;
    if (next) {
        if (next.superview != field) [field insertSubview:next aboveSubview:sg_motion];
        if (!CGRectEqualToRect(next.frame, frame)) next.frame = frame;
        next.screenHeight = screen;
    }
}

static void cover(BOOL covering) {
    sg_covering = covering;
    updateFieldCoverage();
}

// The mask's opacity to `opacity`, from where it is drawn now, over the clip's own fade. The frame reaches a
// few covers past the list's bounds either way, which move as the list scrolls: it counts only during a fade,
// since at 0 the mask hides everything and at 1 it comes off.
static void fadeCoverMask(CALayer *covers, CALayer *mask, float opacity, BOOL animated, void (^done)(void)) {
    // A list out of a window, a closed player's, has nothing to fade.
    id list = covers.delegate;
    animated = animated && [list isKindOfClass:UIView.class] && ((UIView *)list).window;
    CGRect bounds = covers.bounds;
    float from = (mask.presentationLayer ?: mask).opacity;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    mask.frame = CGRectInset(bounds, -3 * bounds.size.width, -bounds.size.height);
    mask.opacity = opacity;
    if (animated) {
        CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath:@"opacity"];
        fade.fromValue = @(from);
        fade.toValue = @(opacity);
        fade.duration = SGRCrossfade;
        fade.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        [CATransaction setCompletionBlock:done];
        [mask addAnimation:fade forKey:@"opacity"];
    } else {
        [mask removeAnimationForKey:@"opacity"];
    }
    [CATransaction commit];
    if (!animated && done) done();
}

static __weak UIView *sg_openingOverlay;

// A mask rather than alpha: the covers still take the swipe that changes track, and the lyrics, which fade
// the list by its alpha as they come and go, cannot bring the cover back.
typedef NS_ENUM(NSInteger, SGRCoverMaskUpdate) {
    SGRCoverLayout, SGRCoverFade, SGRCoverImmediate
};

static void setCoverShown(BOOL shown, SGRCoverMaskUpdate update) {
    SGRPlayerRefreshCoverSpin();
    CALayer *covers = shown ? sg_maskedCovers :
        (sg_openingOverlay ? SGRPlayerOpeningCoverList(sg_openingOverlay) : SGRPlayerCoverList()).layer;
    if (!covers) return;
    CALayer *mask = covers.mask;
    BOOL ours = mask && mask == sg_coverMask;
    if (shown) {
        if (!ours) return;
        // Keep ownership through the fade: an opaque backdrop may need the cover back before it ends.
        if (update != SGRCoverImmediate && mask.opacity == 1 && SGRPlayerBackgroundFromArtwork(SGRPlayerBackground())) return;
        fadeCoverMask(covers, mask, 1, update == SGRCoverFade, ^{
            if (covers.mask == mask && mask.opacity == 1) {
                covers.mask = nil;
                if (sg_maskedCovers == covers) sg_maskedCovers = nil;
            }
        });
        return;
    }
    if ((ours && covers == sg_maskedCovers && mask.opacity == 0) || (mask && !ours)) return;
    if (sg_maskedCovers != covers && sg_coverMask && sg_maskedCovers.mask == sg_coverMask)
        sg_maskedCovers.mask = nil;
    if (!mask) {
        mask = [CALayer layer];
        mask.backgroundColor = UIColor.blackColor.CGColor;
        covers.mask = mask;
        sg_coverMask = mask;
    }
    sg_maskedCovers = covers;
    fadeCoverMask(covers, mask, 0, update == SGRCoverFade, nil);
}

BOOL SGRPlayerWantsStill(void);
static BOOL consumerVisible(void);

// The Visualizer's Poster or Cut is showing a line, whose type then owns the cover's place (PlayerVisualiser.m).
static BOOL sg_stageTakesCover;
static BOOL sg_coverClaimSuspended;

static BOOL coverWanted(void) {
    if (sg_motion || sg_stageTakesCover) return NO;
    if (sg_coverClaimSuspended || !SGRPlayerWantsStill()) return YES;
#if SG_CLOVER
    // A field-only shader retires the full-screen view, not its claim on the sleeve.
    if (SGShaderPortFieldCoverage(SGRPlayerField()) == SGShaderPortFieldOnly) return NO;
#endif
    return !sg_openingOverlay && !consumerVisible();
}

void SGRPlayerOpeningCoverChanged(UIView *overlay, BOOL opening) {
    if (!overlay) return;
    if (opening) {
        if (!SGRPlayerWantsStill()) return;
        if (sg_openingOverlay != overlay) sg_coverClaimSuspended = NO;
        sg_openingOverlay = overlay;
    } else {
        if (sg_openingOverlay != overlay) return;
        sg_openingOverlay = nil;
    }
    setCoverShown(coverWanted(), SGRCoverLayout);
}

BOOL SGRPlayerCoverHidden(void) {
    return !coverWanted();
}

BOOL SGRPlayerMotionOwnsSlot(UIView *slot) {
    return !coverWanted() || (sg_coverClip && sg_coverClip.superview == slot) || (sg_customVideo && sg_customVideo.superview == slot);
}

void SGRPlayerLyricStageTakesCover(BOOL takes) {
    if (takes == sg_stageTakesCover) return;
    sg_stageTakesCover = takes;
    [SGCustomVideos() refresh];
    SGRPlayerCoverRolesChanged();
    setCoverShown(coverWanted(), SGRPlayerBackgroundFromArtwork(SGRPlayerBackground()) ? SGRCoverFade : SGRCoverImmediate);
}

void SGRPlayerMotionFieldLaidOut(void) {
    layOut();
    setCoverShown(coverWanted(), SGRCoverLayout);
}

static void attachCoverClip(void);

// A clip that came in while the player opened can find no cover to hide at the field's first pass, the covers
// laying out after it (issue #19: the cover over the clip after a relaunch), so each cover's layout asks too.
void SGRPlayerMotionCoverLaidOut(void) {
    setCoverShown(coverWanted(), SGRCoverLayout);
    attachCoverClip();
    [SGCustomVideos() refresh];
}

// The square clip goes into the cover on screen when it has none to be in: Spotify is still laying out
// the covers, or built them again. A cover it is in that is still in a window keeps it, so a swipe
// that shows the next cover a moment does not carry the clip over to it.
static void attachCoverClip(void) {
    SGRPlayerMotionView *clip = sg_coverClip;
    if (!clip) return;
    UIView *holder = clip.superview;
    if (!holder.window) {
        UIView *cover = SGRPlayerShowingCover();
        if (!cover) return;
        [cover addSubview:clip];
        SGRPlayerRefreshCoverSlot(cover, nil);
        holder = cover;
    }
    if (!CGRectEqualToRect(clip.frame, holder.bounds)) clip.frame = holder.bounds;
}

BOOL SGRPlayerMotionShowing(void) {
    return sg_motion != nil;
}

BOOL SGRPlayerMotionMoving(void) {
    return sg_motion.inkMoving;
}

void SGRPlayerMotionLineMoved(void) { [sg_motion setNeedsLayout]; [sg_mix.picture setNeedsLayout]; }

void SGRPlayerMotionHeaderChanged(void) { [sg_motion setNeedsLayout]; [sg_mix.picture setNeedsLayout]; }

#import "Redesigned/Player/PlayerMotionPreview.inc"

static SGMotionFollower *sg_follower;

#if SG_CLOVER
// The thumbnail keeps the sleeve through page turns and the closing animation, even if Spotify rebuilds the list.
static BOOL sg_overlayOwnsCover;

void SGRPlayerMotionCoverReplaced(BOOL replaced) {
    if (sg_overlayOwnsCover == replaced) return;
    sg_overlayOwnsCover = replaced;
    if (!SGRPlayerStillOn() && SGShaderPortFieldCoverage(SGRPlayerField()) == SGShaderPortFieldOnly)
        [NSNotificationCenter.defaultCenter postNotificationName:SGShaderPortMotionChanged object:SGRPlayerField()];
}
#endif

static BOOL consumerVisible(void) {
#if SG_CLOVER
    SGShaderPortCoverage coverage = SGShaderPortFieldCoverage(SGRPlayerField());
    if (coverage == SGShaderPortFieldAndCover ||
        (coverage == SGShaderPortFieldOnly && (SGRPlayerStillOn() || sg_overlayOwnsCover))) return NO;
#endif
    UIWindow *window = SGRPlayerField().window;
    return SGRPlayerIsVisible() && (seen(SGRPlayerField()) || (SGRPlayerLandscapeCovers(window) && !sg_inactive &&
        !SGRSceneBackgrounded(window) && UIApplication.sharedApplication.applicationState == UIApplicationStateActive));
}

// An open player under landscape, Notification Center or another app, or a close the user may still cancel.
// Its view holds its frame (mayPlay); retaining the view does not require keeping the follower's tickets.
static BOOL brieflyUnseen(void) {
    if (!sg_motion && !sg_coverClip) return NO;
    UIWindow *window = SGRPlayerField().window;
    return SGRPlayerClosePending() || (SGRPlayerIsVisible() && (sg_inactive || SGRSceneBackgrounded(window) || SGRPlayerLandscapeCovers(window)));
}

// Spotify's units that are showing its music video, held weakly: one that goes without saying so lets go.
static NSMapTable *sg_videos;
static char kVideoDrewKey;

static BOOL drawsVideo(id surface) {
    if (![surface isKindOfClass:UIView.class]) return NO;
    for (CALayer *layer in ((UIView *)surface).layer.sublayers) {
        if (![layer.delegate isKindOfClass:UIView.class]) return YES;
    }
    return NO;
}

static BOOL videoVisible(void) {
    for (id unit in sg_videos.keyEnumerator.allObjects) {
        id surface = [sg_videos objectForKey:unit];
        if (drawsVideo(surface)) objc_setAssociatedObject(surface, &kVideoDrewKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        else if (surface && objc_getAssociatedObject(surface, &kVideoDrewKey)) continue;
        return YES;
    }
    return NO;
}

BOOL SGRPlayerNativeVideoShowing(void) {
    // The layer can disappear before detach, or without one. Compare with the last published state, not another live read.
    static BOOL showing;
    BOOL visible = videoVisible();
    if (visible != showing) {
        showing = visible;
        SGLog(@"redesign player: Spotify's video %@", visible ? @"showing, the clip away" : @"gone, the clip looked up again");
        // Never take a clip view down inside Spotify's callback.
        dispatch_async(dispatch_get_main_queue(), ^{
            [SGCustomVideos() refresh];
            [sg_follower restart];
            SGRPlayerSkinUpdate();
            SGRPlayerLandscapeVideoChanged();
        });
    }
    return visible;
}

BOOL SGRPlayerVideoShowing(void) {
    return sg_customVideo || SGCustomVideos().fullscreen || SGRPlayerNativeVideoShowing();
}

// Reduce Motion asks for no looping clip; low power or serious heat spares the video decoding.
static BOOL motionAllowed(void) {
    return !SGRReduceMotion() && !SGRMotionHeldForPowerOrHeat();
}

// The no-clip Visualizer has its own heat policy, independent of the field rendered beneath it.
static BOOL animatedBackground(void) {
    return SGRPlayerBackground() == SGRPlayerBackgroundAnimated && !SGRPlayerNativeVideoShowing() && !sg_customVideo && !SGPlayerVoice();
}

static BOOL clipWanted(void) {
    return animatedBackground() && motionAllowed();
}

BOOL SGRPlayerWantsStill(void) {
    if (!animatedBackground() || !SGRPlayerStillOn() || SGOptimizedModeActive()) return NO;
    NSString *uri = SGURIString(SGPlayerState().track.URI);
    return [uri hasPrefix:@"spotify:track:"] || [uri hasPrefix:@"spotify:local:"];
}

UIView *SGRPlayerOpeningStill(UIImage *image, CGRect bounds) {
    if (!image.CGImage || !SGRPlayerWantsStill() || sg_motion || sg_stageTakesCover) return nil;
#if SG_CLOVER
    if (SGShaderPortFieldCoverage(SGRPlayerField()) != SGShaderPortUncovered) return nil;
#endif
    SGRPlayerMotionView *still = [[SGRPlayerMotionView alloc] initWithFrame:bounds];
    [still showStill:image];
    [still appear:NO then:^{}];
    return still;
}

static BOOL showStill(void);
static void clipFailed(NSString *track);

// The clip fades out over the cover coming back where the player is seen, and goes at once where not.
static void clear(BOOL animated) {
    if (sg_mix) SGRPlayerMixStageLostCover();
    SGRPlayerMotionView *old = sg_motion, *inCover = sg_coverClip;
    sg_motion = nil;
    if (old) SGRPlayerLyricClipChanged();
    sg_coverClip = nil;
    if (old || inCover) SGRPlayerCoverRolesChanged();
    sg_shown = nil;
    sg_shownUID = nil;
    sg_stillOf = nil;
    setClip(nil, nil);
    // Neither plays again, whatever its item reported a moment ago: the track is replaced or the clip given up.
    [old stop];
    [inCover stop];
    if (animated && seen(inCover)) [inCover disappear:^{ [inCover removeFromSuperview]; }];
    else [inCover removeFromSuperview];
    // Uncovered before the clip starts to fade, so the field is there under it.
    cover(NO);
    // The Fluid field under a clip holds still, as it does for a paused song (PlayerField.x): the clip covers it.
    SGRPlayerHoldField();
    animated = animated && seen(old);
    if (old) SGRBackdropInkFollow(animated ? SGRCrossfade : 0);
    setCoverShown(coverWanted(), animated ? SGRCoverFade : SGRCoverImmediate);
    if (animated) [old disappear:^{ [old removeFromSuperview]; }];
    else [old removeFromSuperview];
}

static void ownMotion(SGRPlayerMotionView *view, NSString *track, NSString *name) {
    sg_shown = track;
    sg_shownUID = SGTrackUID(SGPlayerState().track);
    __weak SGRPlayerMotionView *weakView = view;
    view.gaveUp = ^(NSString *why) {
        if (!weakView || (sg_motion != weakView && sg_coverClip != weakView)) return;
        SGLog(@"redesign player: animated artwork %@ given up: %@", name, why);
        if (sg_mix) SGRPlayerMixStageLostCover();
        if (sg_motion == weakView || sg_coverClip == weakView) clipFailed(track);
    };
}

static void showInCover(NSString *track, NSURL *file, UIImage *poster) {
    if (sg_motion) clear(YES);
    SGRPlayerMotionView *previous = sg_coverClip;
    [previous stop];
    SGRPlayerMotionView *clip = [[SGRPlayerMotionView alloc] initWithFrame:CGRectZero];
    clip.inCover = YES;
    sg_coverClip = clip;
    ownMotion(clip, track, file.lastPathComponent);
    [clip playFile:file poster:poster];
    setClip(file, poster);
    attachCoverClip();
    if (previous && previous.superview != clip.superview) SGRPlayerCoverRolesChanged();
    [clip appear:seen(clip) then:^{ [previous removeFromSuperview]; }];
    SGLog(@"redesign player: animated artwork %@ in the cover, %.0fx%.0f", file.lastPathComponent, poster.size.width, poster.size.height);
}

// sg_motion made for `track` behind the player, drawn by `draw`, laid on the field and faded in over the cover where
// it is seen. `name` is what the log calls it.
static void showBehind(NSString *track, NSString *name, void (^draw)(SGRPlayerMotionView *motion)) {
    // Keep the outgoing picture opaque under the incoming fade. Clearing it
    // first would also unmask the native sleeve and restart the field.
    SGRPlayerMotionView *previous = sg_motion;
    if (sg_coverClip) clear(YES);
    sg_motion = [[SGRPlayerMotionView alloc] initWithFrame:CGRectZero];
    sg_stillOf = nil;
    setClip(nil, nil);
    [previous stop];
    SGRPlayerCoverRolesChanged();
    SGRPlayerMotionView *motion = sg_motion;
    ownMotion(motion, track, name);
    draw(motion);
    SGRPlayerLyricClipChanged();
    layOut();
    SGRPlayerHoldField();
    [motion setBlurred:SGRPlayerPageOpen() animated:NO];
    // The morph can relinquish its picture in this transaction. Fade only over an opaque predecessor.
    BOOL animated = seen(motion) && (previous || !SGRPlayerWantsStill());
    SGRBackdropInkFollow(animated ? SGRCrossfade : 0);
    __weak SGRPlayerMotionView *weakMotion = motion;
    [motion appear:animated then:^{
        [previous removeFromSuperview];
        if (weakMotion && sg_motion == weakMotion) cover(YES);
    }];
    setCoverShown(NO, animated ? SGRCoverFade : SGRCoverImmediate);
}

// The track's clip from this file is already on screen in the presentation matching SGRPlayerStillOn(): a walk begun
// again for it (the player seen again after a held moment, brieflyUnseen) finds the file it has, and leaves the clip
// playing instead of fading in a copy.
static BOOL alreadyShowing(NSString *track, NSURL *file) {
    if ((!sg_motion && !sg_coverClip) || sg_stillOf || ![track isEqualToString:sg_shown] || ![file isEqual:sg_motionFile]) return NO;
    if (sg_coverClip) return !SGRPlayerStillOn();
    if (!SGRPlayerStillOn() && sg_motionPoster && sg_motionPoster.size.width > 0 &&
        sg_motionPoster.size.height / sg_motionPoster.size.width <= kSquareAspect) return NO;
    return YES;
}

static void show(NSString *track, NSURL *file) {
    if (!consumerVisible() || !file || !clipWanted() || ![track isEqualToString:sg_track]) return;
    if (alreadyShowing(track, file)) {
        sg_shownUID = SGTrackUID(SGPlayerState().track);
        return;
    }
    NSUInteger begun = sg_begun;
    SGMotionPoster(file, ^(UIImage *poster) {
        // A walk begun while the poster was read (switched off, Spotify's video) has the say.
        if (!consumerVisible() || begun != sg_begun || ![track isEqualToString:sg_track]) return;
        if (!poster || poster.size.width <= 0) {
            SGLog(@"redesign player: animated artwork %@ poster failed", file.lastPathComponent);
            clipFailed(track);
            return;
        }
        BOOL inCover = !SGRPlayerStillOn() && poster.size.height / poster.size.width <= kSquareAspect;
        sg_shownChoice = SGAlbumCoverChoice(SGPlayerState().track.metadata[@"album_uri"], nil);
        if (inCover) {
            showInCover(track, file, poster);
            return;
        }
        showBehind(track, file.lastPathComponent, ^(SGRPlayerMotionView *motion) { [motion playFile:file poster:poster]; });
        setClip(file, poster);
        SGLog(@"redesign player: animated artwork %@, %.0fx%.0f", file.lastPathComponent, poster.size.width, poster.size.height);
    });
}

BOOL SGRPlayerStillOn(void) {
    return SGHidden(SGRKeyPlayerAnimatedStill);
}

static void clipFailed(NSString *track) {
    if (![track isEqualToString:sg_track]) {
        clear(YES);
        return;
    }
    sg_noClip = track;
    SGRPlayerHoldField();
    if (!showStill() && !(sg_motion && SGRPlayerWantsStill() && ![sg_shown isEqual:track])) clear(YES);
    SGRPlayerVisualiserUpdate();
}

// Artwork and clip discovery are independent. A late artwork publication must never replace a playing clip.
static BOOL showStill(void) {
    if (sg_mix) return NO;
    NSString *uri = nil, *identity = nil;
    UIImage *picture = SGRNowPlayingArtwork(&uri, &identity);
    BOOL showing = sg_stillOf && [sg_shown isEqualToString:sg_track];
    BOOL artworkValid = [uri isEqualToString:sg_track] && picture.CGImage;
    // AutoMix may have the full-size still before the Kit publishes it. A repeated miss isn't a withdrawal.
    if (showing && !artworkValid && SGRPlayerWantsStill()) {
        SPTPlayerTrack *current = SGPlayerState().track;
        if ([sg_stillOf isEqual:SGRPlayerTrackCoverURL(current, SGTrackAlbumURI(current), NO).absoluteString]) return YES;
    }
    if (!SGRPlayerWantsStill() || !artworkValid) {
        // Revoke immediately if the still mode turned off or the current track's artwork became invalid/removed;
        // never discard another track's outgoing still during handover.
        // The artwork observer can publish the next track before the motion follower sees the skip.
        if (sg_stillOf && (!SGRPlayerWantsStill() || (showing && !artworkValid &&
            [sg_track isEqualToString:SGURIString(SGPlayerState().track.URI)]))) clear(NO);
        return NO;
    }
    if (!consumerVisible()) return NO;
    sg_coverClaimSuspended = NO;
    if (sg_motionFile && [sg_shown isEqual:sg_track] && motionAllowed() && ![sg_noClip isEqual:sg_track]) return NO;
    if (showing) {
        sg_shownUID = SGTrackUID(SGPlayerState().track);
        if (![identity isEqualToString:sg_stillOf]) {
            [sg_motion showStill:picture];
            sg_stillOf = identity;
        }
        return YES;
    }
    if (sg_stillOf && [sg_stillOf isEqualToString:identity]) {
        sg_shown = sg_track;
        sg_shownUID = SGTrackUID(SGPlayerState().track);
        return YES;
    }
    showBehind(sg_track, @"the cover's still", ^(SGRPlayerMotionView *motion) { [motion showStill:picture]; });
    sg_stillOf = identity;
    SGLog(@"redesign player: cover as the still for %@, %.0f px wide", sg_track, picture.size.width * picture.scale);
    return YES;
}

void SGRPlayerStillChanged(void) {
    BOOL reserved = sg_mix.reserved;
    if (sg_mix) SGRPlayerMixStageLostCover();
#if SG_CLOVER
    if (SGShaderPortFieldCoverage(SGRPlayerField()) == SGShaderPortFieldOnly)
        [NSNotificationCenter.defaultCenter postNotificationName:SGShaderPortMotionChanged object:SGRPlayerField()];
#endif
    if (SGRPlayerStillOn()) {
        if (SGRPlayerAnimatedVisualiserOn()) SGSetEnabled(SGRKeyPlayerAnimatedVisualiser, NO);
        if (sg_coverClip && sg_shown && sg_motionFile && sg_motionPoster &&
            [sg_shown isEqualToString:sg_track] && consumerVisible() && clipWanted()) {
            NSString *track = sg_shown;
            NSURL *file = sg_motionFile;
            UIImage *poster = sg_motionPoster;
            showBehind(track, file.lastPathComponent, ^(SGRPlayerMotionView *motion) { [motion playFile:file poster:poster]; });
            setClip(file, poster);
        } else {
            showStill();
        }
    } else {
        if (sg_motion && !sg_motionFile) clear(YES);
        else if (sg_motion && sg_shown && sg_motionFile && sg_motionPoster &&
                 sg_motionPoster.size.width > 0 && sg_motionPoster.size.height / sg_motionPoster.size.width <= kSquareAspect &&
                 [sg_shown isEqualToString:sg_track] && consumerVisible() && clipWanted()) {
            NSString *track = sg_shown;
            NSURL *file = sg_motionFile;
            UIImage *poster = sg_motionPoster;
            showInCover(track, file, poster);
        }
    }
    if (reserved) [sg_follower restart];
    if (!sg_motion) setCoverShown(coverWanted(), SGRCoverLayout);
    SGRPlayerHoldField();
    SGRPlayerVisualiserUpdate();
}

BOOL SGRPlayerAnimatedVisualiserOn(void) {
    return SGHidden(SGRKeyPlayerAnimatedVisualiser);
}

// The still goes first, so the Visualizer finds the cover back and the field uncovered.
void SGRPlayerAnimatedVisualiserChanged(void) {
    if (SGRPlayerAnimatedVisualiserOn() && SGRPlayerStillOn()) {
        SGSetEnabled(SGRKeyPlayerAnimatedStill, NO);
        SGRPlayerStillChanged();
    }
    SGRPlayerVisualiserUpdate();
}

// Both switches saved on (an older build, or set from two places at once): the full-screen cover stays.
void SGRPlayerReconcileFallbackSwitches(void) {
    if (SGRPlayerStillOn() && SGRPlayerAnimatedVisualiserOn()) SGSetEnabled(SGRKeyPlayerAnimatedVisualiser, NO);
}

BOOL SGRPlayerVisualiserFallbackWanted(void) {
    // This stand-in has its own heat switch. It needs a confirmed miss, not a decoder.
    return SGRPlayerAnimatedVisualiserOn() && !SGRPlayerStillOn() && [sg_noClip isEqualToString:sg_track]
        && consumerVisible() && animatedBackground()
        && SGRResolveMotion(SGRMotionPreference(), UIAccessibilityIsReduceMotionEnabled(),
                            NSProcessInfo.processInfo.lowPowerModeEnabled) != SGRMotionReduced;
}

void SGRPlayerMotionLyricsChanged(void) {
    [SGCustomVideos() refresh];
    [sg_motion setBlurred:SGRPlayerPageOpen() animated:sg_motion.window != nil];
    if (sg_motion) [sg_mix.picture setBlurred:SGRPlayerPageOpen() animated:NO];
    SGRPlayerBackdropLyricsChanged();
    SGRPlayerRefreshControlsBlur();
}

@implementation SGRMixMotion
- (UIView *)field { return _outgoing.inCover ? nil : _outgoing; }
- (UIView *)incoming { return _picture; }
- (UIImage *)poster { return _answer.poster; }

- (BOOL)matchesIncoming {
    SPTPlayerTrack *current = SGPlayerState().track;
    return SGRMixTrackIs(current, _plan.toURI, _plan.toUID ?: SGTrackUID(_answer.track));
}

- (BOOL)validForIncoming:(BOOL)incoming {
    if (sg_mix != self || _outgoing != (sg_motion ?: sg_coverClip) || !clipWanted() ||
        _stillOn != SGRPlayerStillOn() || !consumerVisible() || sg_stageTakesCover) return NO;
    if (incoming) return [self matchesIncoming];
    return !_reserved && _answer == sg_ahead &&
        SGRMixTrackIs(SGPlayerState().track, _plan.fromURI, _plan.fromUID ?: sg_shownUID);
}

- (void)show:(CGFloat)opacity {
    if (self.field) [_picture setMixOpacity:opacity];
}

- (void)finish:(BOOL)incoming {
    if (sg_mix != self) return;
    sg_mix = nil;
    BOOL promote = !_superseded && (incoming || _reserved) && [self matchesIncoming] && clipWanted() &&
        _stillOn == SGRPlayerStillOn() && _outgoing == (sg_motion ?: sg_coverClip);
    static NSUInteger logged;
    if (logged++ < 6) SGLog(@"redesign player: AutoMix %@ %@", self.field ? @"field" : @"sleeve", promote ? @"promoted" : @"released");
    if (!promote) {
        [_picture removeFromSuperview];
        return;
    }
    sg_track = _plan.toURI;
    ++sg_begun;
    sg_noClip = _answer.file ? nil : sg_track;
    [_outgoing retireDecoder];
    [_outgoing removeFromSuperview];
    if (self.field) sg_motion = _picture;
    else sg_coverClip = _picture;
    setClip(_answer.file, _answer.poster);
    sg_shownChoice = SGAlbumCoverChoice(SGTrackAlbumURI(SGPlayerState().track), nil);
    sg_stillOf = nil;
    if (_picture) {
        ownMotion(_picture, sg_track, sg_motionFile.lastPathComponent);
        if (self.field) {
            [_picture setMixOpacity:1];
            [_picture setBlurred:SGRPlayerPageOpen() animated:NO];
            layOut();
            SGRPlayerLyricClipChanged();
            SGRBackdropInkFollow(0);
        } else {
            [_picture removeFromSuperview];
            _picture.alpha = 1;
            attachCoverClip();
        }
        if (sg_motionFile) [_picture startFile:sg_motionFile];
        else {
            NSString *uri = nil, *identity = nil;
            SGRNowPlayingArtwork(&uri, &identity);
            sg_stillOf = [uri isEqual:sg_track] && identity ? identity :
                SGRPlayerTrackCoverURL(_answer.track, SGTrackAlbumURI(_answer.track), NO).absoluteString;
        }
    } else {
        sg_shown = sg_shownUID = nil;
    }
    SGRPlayerCoverRolesChanged();
    SGRPlayerHoldField();
    SGRPlayerVisualiserUpdate();
}
@end

UIImage *SGRPlayerMixCoverPoster(UIView *cover) {
    return sg_coverClip && sg_coverClip.superview == cover ? sg_motionPoster : nil;
}

SGRMixMotion *SGRPlayerAcquireMixMotion(SGTransitionFacts *plan, UIImage *cover) {
    SGRMixAnswer *answer = sg_ahead;
    if (sg_mix || !answer || !consumerVisible() || !clipWanted() || sg_stageTakesCover ||
        !SGRMixTrackIs(answer.track, plan.toURI, plan.toUID) ||
        !SGRMixTrackIs(SGPlayerUpcomingTracks(SGPlayerState(), 1).firstObject, plan.toURI, SGTrackUID(answer.track))) return nil;
    if (answer.file && !answer.poster) return nil;
    BOOL behind = answer.file ? SGRPlayerStillOn() || answer.poster.size.height / answer.poster.size.width > kSquareAspect :
        SGRPlayerWantsStill() && cover.CGImage && cover.size.width * cover.scale >= kStillLeastPixels;
    if (behind != (sg_motion != nil) || (behind && !sg_covering) || (!behind && !answer.file && !sg_coverClip)) return nil;
    if ((sg_motion || sg_coverClip) && (![sg_shown isEqual:plan.fromURI] ||
        !SGRMixTrackIs(SGPlayerState().track, sg_shown, sg_shownUID))) return nil;
    SGRMixMotion *mix = [SGRMixMotion new];
    mix.plan = plan;
    mix.outgoing = sg_motion ?: sg_coverClip;
    mix.answer = answer;
    mix.stillOn = SGRPlayerStillOn();
    if (behind || answer.file) {
        SGRPlayerMotionView *picture = [[SGRPlayerMotionView alloc] initWithFrame:CGRectZero];
        picture.inCover = !behind;
        if (answer.file) [picture stagePoster:answer.poster];
        else [picture showStill:cover];
        mix.picture = picture;
    }
    ++sg_begun;
    sg_mix = mix;
    if (behind) {
        [mix show:0];
        layOut();
    }
    return mix;
}

static BOOL reserveMix(NSString *track) {
    if (!sg_mix) return NO;
    if (clipWanted() && consumerVisible() && [track isEqual:sg_mix.plan.toURI] && [sg_mix matchesIncoming]) {
        sg_mix.reserved = YES;
        return YES;
    }
    SGRPlayerMixStageLostCover();
    return NO;
}

static BOOL mixOwnsAnswer(NSURL *file) {
    if (!sg_mix) return NO;
    NSURL *expected = sg_mix.reserved ? sg_mix.answer.file : sg_motionFile;
    if (file == expected || [file isEqual:expected]) return YES;
    sg_mix.superseded = YES;
    SGRPlayerMixStageLostCover();
    return NO;
}

static void videoSurface(id unit, id surface, BOOL attached) {
    dispatch_block_t update = ^{
        if (attached) {
            objc_setAssociatedObject(surface, &kVideoDrewKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [sg_videos setObject:surface forKey:unit];
        } else [sg_videos removeObjectForKey:unit];
        SGRPlayerNativeVideoShowing();
    };
    if (NSThread.isMainThread) update(); else dispatch_async(dispatch_get_main_queue(), update);
}

// A skip on screen leaves the last clip a moment for the next one's to cross over, and the same track
// walked again (its Canvas came late) keeps its clip until the new one does. Otherwise the clip goes: at
// once where it cannot be seen, with a fade for Spotify's video, under Reduce Motion, Low Power Mode or serious heat, and
// when the background is not Animated.
static BOOL beginTrack(NSString *track) {
    sg_track = track;
    NSUInteger begun = ++sg_begun;
    if (reserveMix(track)) return YES;
    BOOL visible = consumerVisible();
    if (visible) sg_coverClaimSuspended = NO;
    BOOL held = [track isEqualToString:sg_shown] && brieflyUnseen() &&
        ((sg_motionFile && clipWanted()) || (sg_stillOf && SGRPlayerWantsStill()));
    if (!visible && held) return NO;
    BOOL wanted = visible && clipWanted();
    BOOL still = visible && SGRPlayerWantsStill();
    // The same track walked again (Notification Center, the player seen again, a setting) keeps its answer until the
    // walk gives a new one (`found`), so Still or Colors, the full-screen cover or the Visualizer stay up instead of
    // Fluid showing and the blur and palette being read again in between. Another track has no answer yet, and the
    // field is Fluid until its walk says.
    if (sg_noClip && ![sg_noClip isEqualToString:track]) {
        sg_noClip = nil;
        SGRPlayerHoldField();
    }
    // The Visualizer standing in for the last track's missing clip goes with the lookup this walk starts.
    SGRPlayerVisualiserUpdate();
    if (wanted && [track isEqualToString:sg_shown]) {
        if (sg_stillOf) showStill();
        return YES;
    }
    if (still && showStill()) return wanted;
    if (!sg_motion && !sg_coverClip) {
        setCoverShown(coverWanted(), SGRCoverLayout);
        return wanted;
    }
    // A pending full-screen handover has the same expiry even when video lookup is disabled.
    BOOL waiting = still && sg_motion && ![track isEqual:sg_shown];
    if (waiting && sg_motionFile) {
        [sg_motion retireDecoder];
        setClip(nil, nil);
        sg_shown = sg_shownUID = nil;
    }
    // The clip on screen is another track's: it waits kHandOver for the next one to cross over it, but its
    // recovery stops here, at once, so a failure during the handover is not played again behind the next track.
    [sg_motion handover];
    [sg_coverClip handover];
    if ((!wanted && !waiting) || !seen(sg_motion ?: sg_coverClip)) {
        clear(YES);
        return wanted;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kHandOver * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (begun == sg_begun && [track isEqualToString:sg_track] && (sg_motion || sg_coverClip) && ![track isEqualToString:sg_shown]) {
            if (!showStill()) clear(YES);
        }
    });
    return wanted;
}

static void startFollower(void);

void SGRPlayerBackgroundDidChange(void) {
    sg_begun++;
    sg_ahead = nil;
    if (sg_mix) SGRPlayerMixStageLostCover();
    sg_noClip = nil;
    if (sg_motion || sg_coverClip) clear(SGRPlayerBackgroundFromArtwork(SGRPlayerBackground()));
    if (SGRPlayerBackground() != SGRPlayerBackgroundAnimated) sg_follower = nil;
    else if (!sg_follower) startFollower();
    [sg_follower restart];
}

#pragma mark - the sound panel's artwork switch (Shared/Player/SpeedPitch.h)
BOOL SGPlayerMenuOffersAnimatedArtwork(void) {
    SGRPlayerBackgroundKind kind = SGRPlayerBackground();
    return SGRedesignedUI() && kind >= SGRPlayerBackgroundFluid && SGRPlayerBackgroundFromArtwork(kind);
}

BOOL SGPlayerMenuAnimatedArtwork(void) {
    return SGRPlayerBackground() == SGRPlayerBackgroundAnimated;
}

void SGPlayerMenuSetAnimatedArtwork(BOOL on) {
    if (!SGPlayerMenuOffersAnimatedArtwork()) return;
    SGRPlayerBackgroundKind current = SGRPlayerBackground();
    SGRPlayerBackgroundKind choice = on ? SGRPlayerBackgroundAnimated :
        (current == SGRPlayerBackgroundAnimated ? SGRPlayerBackgroundFluid : current);
    SGRSelectPlayerBackground(choice, nil, nil);
    if (choice != current) SGLog(@"redesign player: animated artwork switched %@ from the menu", on ? @"on" : @"off");
}

static void lifecycleChanged(NSNotificationName name) {
    static BOOL reconciledVisible;
    BOOL background = [name isEqualToString:UIApplicationDidEnterBackgroundNotification];
    if (background || [name isEqualToString:UIApplicationWillResignActiveNotification]) sg_inactive = YES;
    else if ([name isEqualToString:UIApplicationDidBecomeActiveNotification]) sg_inactive = NO;
    BOOL visible = consumerVisible();
#if SG_CLOVER
    if ([name isEqual:SGShaderPortMotionChanged]) {
        updateFieldCoverage();
        setCoverShown(coverWanted(), SGRCoverImmediate);
        if (visible && reconciledVisible) return;
    }
#endif
    if (visible && reconciledVisible && [name isEqualToString:SGRPlayerVisibilityDidChangeNotification]) return;
    BOOL memoryWarning = [name isEqualToString:UIApplicationDidReceiveMemoryWarningNotification];
    reconciledVisible = visible && !memoryWarning;
    sg_begun++;
    if (memoryWarning) {
        sg_coverClaimSuspended = YES;
        [sg_follower suspend];
        sg_ahead = nil;
        sg_mix.superseded = YES;
        if (sg_mix) SGRPlayerMixStageLostCover();
        clear(NO);
        // Outgoing pictures remain on the field until their fade completes, after sg_motion has moved on.
        for (UIView *view in SGRPlayerField().subviews)
            if ([view isKindOfClass:SGRPlayerMotionView.class]) [view removeFromSuperview];
        return;
    }
    if (sg_coverClaimSuspended && seen(SGRPlayerField()) && SGRPlayerIsVisible()) {
        sg_coverClaimSuspended = NO;
        setCoverShown(coverWanted(), SGRCoverImmediate);
    }
    if (!visible) {
        if (!brieflyUnseen()) clear(NO);
        else if (!background && ![name isEqual:UISceneDidEnterBackgroundNotification]) return;
    }
    // In the background, restart cancels both tickets; beginTrack keeps the current clip or still without lookup.
    [sg_follower restart];
}

%group SGRVideoSurfaces
%hook _TtC28NowPlaying_ContentLayersImpl24HorizontalVideoViewModel
- (void)videoSurfaceDidAttachVideo:(id)surface {
    %orig;
    videoSurface(self, surface, YES);
}
- (void)videoSurfaceDidDetachVideo:(id)surface {
    %orig;
    videoSurface(self, surface, NO);
}
%end

%hook _TtC28NowPlaying_ContentLayersImpl31VerticalVideoCellImplementation
- (void)videoSurfaceDidAttachVideo:(id)surface {
    %orig;
    videoSurface(self, surface, YES);
}
- (void)videoSurfaceDidDetachVideo:(id)surface {
    %orig;
    videoSurface(self, surface, NO);
}
%end

%hook _TtC22NowPlaying_ElementsKit14VideoElementUI
- (void)videoSurfaceDidAttachVideo:(id)surface {
    %orig;
    videoSurface(self, surface, YES);
}
- (void)videoSurfaceDidDetachVideo:(id)surface {
    %orig;
    videoSurface(self, surface, NO);
}
%end
%end

%ctor {
    if (!SGRedesignedUI()) return;
    SGRPlayerReconcileFallbackSwitches();
    sg_videos = [NSMapTable weakToWeakObjectsMapTable];
    [NSNotificationCenter.defaultCenter addObserverForName:SGPlayerVoiceDidChangeNotification object:nil queue:nil
        usingBlock:^(NSNotification *note) { [sg_follower restart]; }];
    dispatch_async(dispatch_get_main_queue(), ^{
        SGCustomVideo *videos = SGCustomVideos();
        [videos useCover:^UIView *{
            if (!seen(SGRPlayerField()) || !SGRPlayerIsVisible() || SGRPlayerNativeVideoShowing() || sg_stageTakesCover || SGRPlayerPageOpen()) return nil;
            return SGRPlayerShowingCover();
        } motionChanged:^(UIView *video) {
            sg_customVideo = video;
            SGRPlayerSkinUpdate();
            SGRPlayerLandscapeVideoChanged();
            if (video && (sg_motion || sg_coverClip)) clear(NO);
            SGRPlayerCoverRolesChanged();
            [sg_follower restart];
        }];
        [NSNotificationCenter.defaultCenter addObserverForName:SGRPlayerVisibilityDidChangeNotification object:nil queue:nil
            usingBlock:^(NSNotification *note) { [videos refresh]; }];
    });
    // Here rather than on the clip's view, which is gone while they hold it off: the track is walked again
    // as these conditions change. Power and thermal state can be reported off the main thread, which must not wait for main
    // (AGENTS.md), so the observer takes it where it is posted and hops.
    __block BOOL allowed = motionAllowed(), optimized = SGOptimizedModeActive();
    for (NSNotificationName name in @[NSProcessInfoPowerStateDidChangeNotification, NSProcessInfoThermalStateDidChangeNotification,
                                      UIAccessibilityReduceMotionStatusDidChangeNotification, SGOptimizedModeDidChange]) {
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            dispatch_async(dispatch_get_main_queue(), ^{
                BOOL nowAllowed = motionAllowed(), nowOptimized = SGOptimizedModeActive();
                BOOL fieldChanged = nowOptimized != optimized;
                if (nowAllowed != allowed || fieldChanged) {
                    optimized = nowOptimized;
                    allowed = nowAllowed;
                    SGLog(@"redesign player: animated artwork %@", allowed ? @"allowed again, the clip looked up" : @"held off by Reduce Motion, Low Power Mode or serious heat, Fluid shows");
                    [sg_follower restart];
                    if (fieldChanged) SGRPlayerHoldField();
                }
                // The stand-in can ignore heat, but not Low Power Mode or Reduce Motion.
                SGRPlayerVisualiserUpdate();
            });
        }];
    }
    if (SGRPlayerBackground() == SGRPlayerBackgroundAnimated) startFollower();
    for (NSNotificationName name in @[UIApplicationWillResignActiveNotification, UIApplicationDidBecomeActiveNotification,
                                      UIApplicationDidEnterBackgroundNotification, UIApplicationDidReceiveMemoryWarningNotification,
                                      UISceneDidEnterBackgroundNotification, UISceneWillEnterForegroundNotification, UISceneDidActivateNotification,
#if SG_CLOVER
                                      SGShaderPortMotionChanged,
#endif
                                      SGRPlayerVisibilityDidChangeNotification]) {
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
#if SG_CLOVER
            if ([name isEqual:SGShaderPortMotionChanged] && note.object != SGRPlayerField()) return;
#endif
            if ([note.object isKindOfClass:UIScene.class] && note.object != SGRPlayerField().window.windowScene) return;
            lifecycleChanged(note.name);
        }];
    }
    // A larger cover, or the track's own after the last one's, can make the still: the Kit posts on main.
    [NSNotificationCenter.defaultCenter addObserverForName:SGRNowPlayingArtworkDidChangeNotification object:nil queue:nil
                                                usingBlock:^(NSNotification *note) { showStill(); }];
    %init(SGRVideoSurfaces);
}

static void startFollower(void) {
    sg_follower = [[SGMotionFollower alloc] initWithBegin:^BOOL(NSString *uri, SPTPlayerState *state) {
        return beginTrack(uri);
    } found:^(NSString *uri, NSURL *file) {
        if (!consumerVisible()) return;
        if (file && SGFlag(SGRKeyAnimatedCoversEverywhere, NO))
            [SGRExtraCovers() resolved:file source:sg_follower.foundSource track:uri album:SGTrackAlbumURI(SGPlayerState().track)];
        if (mixOwnsAnswer(file)) return;
        if (!file) {
            clipFailed(uri);
            return;
        }
        sg_noClip = nil;
        SGRPlayerHoldField();
        SGRPlayerVisualiserUpdate();
        show(uri, file);
    }];
    sg_follower.prepareAhead = ^(SPTPlayerTrack *track) {
        sg_ahead = nil;
    };
    sg_follower.foundAhead = ^(SPTPlayerTrack *track, NSURL *file) {
        if (!consumerVisible() || !clipWanted() || !SGFlag(SGKeyAutoMixArtwork, NO)) return;
        SGRMixAnswer *answer = [SGRMixAnswer new];
        answer.track = track;
        answer.file = file;
        sg_ahead = answer;
        if (!file) {
            SGRPlayerMixCoverLaidOut();
            return;
        }
        SGMotionPoster(file, ^(UIImage *poster) {
            if (answer != sg_ahead || !poster.CGImage || poster.size.width <= 0) return;
            answer.poster = poster;
            SGRPlayerMixCoverLaidOut();
        });
    };
}
