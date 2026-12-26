// Player redesign: previous, play and next as bare glyphs, the way the Music app draws them, shuffle and
// repeat left out on request, and the timestamps under the slider in digits of one width, so they stop
// twitching every second, their changed characters rolling into place unless Rolling time digits is off
// (SGRRefinements.h).
//
// The glyphs are drawn over Spotify's controls rather than instead of them: each button keeps its
// action, its enabled state, its accessibility and the Gestures zones around it, and the glyph takes no
// touches. Previous and next get theirs inside the button's content view, so the button's own press
// and disabled look carry over; Spotify's icon under it goes transparent on every pass (SPTEncoreIconView
// is a Swift class, which SGRSuppress cannot keep). Play loses its white disc, a plain UIImageView the
// size of the button, which SGRSuppress keeps transparent, and the glyph over it follows the player's state.
//
// Tree (trees/clean/player/01.txt): PlaybackControlsElementsUnit's view holds
// id=SPTNowPlayingPreviousTrackButton 56x56 > UIView > StackView > StackView > SPTEncoreIconView (:257),
// id=SPTNowPlayingPlayButton (PlayButtonView 64x64, :266) > CondensedButton (a UIButton,
// objc-meta-Spotify.txt:207312) > UIImageView 64x64 and a hidden SpinnerView, next to a hidden UIView
// holding a UIImageView (:277), and id=SPTNowPlayingNextTrackButton. DurationElementUnit's view holds
// id=now-playing-time-take-label and id=now-playing-time-remaning-label, SPTEncoreLabels whose UILabel
// is id=...-internal (:227). The sticky header has a play button of its own (:492), which a search
// inside the unit's view never reaches.
#import <UIKit/UIGestureRecognizerSubclass.h>
#import <stdatomic.h>
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "PlayerTheme.h"
#import "Redesigned/Kit/SGRModeFinish.h"
#import "Redesigned/Kit/SGRPress.h"
#import "Redesigned/Kit/SGRRefinements.h"
#import "Shared/Haptics/Haptics.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/Player/AudioQuality.h"
#import "Shared/Player/SpeedPitch.h"
#import "Shared/AutoMix/SGTransitionGlow.h"
#import "Shared/Player/PlayerSettings.h"
#import "Shared/SGMediaClock.h"
#import "Shared/SponsorBlock/SponsorBlock.h"
#import "Player.h"
#import "PlayerChorus.h"
#import "PlayerMix.h"
#import "Shared/AutoMix/AutoMixPreview.h"

// The Music app's transport glyphs measured at 3x: previous and next 39 pt wide, pause 29 pt wide and 40 tall, where
// 32 and 44 drew 42 and 26 by 35.
static const CGFloat kSkipGlyphSize = 29.5, kPlayGlyphSize = 50;
// The platter the Music app fades in behind a pressed transport glyph (SGRPress.h), about twice the glyph.
static const CGFloat kSkipPlatter = 59, kPlayPlatter = 86;
// A spinner that is still up this long after a state change is buffering, not a track starting.
static const NSTimeInterval kSpinnerCheck = 0.6;

extern void SGRPlayerRefreshCoverScale(void);

// The glyph and sleeve trust a tap until Spotify catches up or this window ends.
static const NSTimeInterval kTapTrust = 1.2;

static char kPreviousKey, kNextKey, kPlayKey, kGlyphKey, kTakeKey, kRemainingKey, kRowKey, kShuffleKey, kRepeatKey;
static __weak UIView *sg_playView;
static __weak UIButton *sg_playButton;
static __weak SGRGlyphView *sg_playGlyph;
static __weak UIView *sg_controlsHost;
static BOOL sg_controlsInactive;
static BOOL controlsActive(void) {
    return !sg_controlsInactive && UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
}
static NSHashTable<UIView *> *sg_deferredLayouts;
static BOOL deferLayout(UIView *view) {
    if (controlsActive()) return NO;
    if (!sg_deferredLayouts) sg_deferredLayouts = [NSHashTable weakObjectsHashTable];
    [sg_deferredLayouts addObject:view];
    return YES;
}

static NSMutableSet<NSString *> *sg_loggedMessages;
#define kLogFormat @"redesign player: %@ not found, left as Spotify's"

SGRGlyphView *SGRPlayerGlyphFor(UIView *owner, const void *key, NSString *symbol, CGFloat size) {
    SGRGlyphView *glyph = objc_getAssociatedObject(owner, key);
    if (!glyph) {
        glyph = [[SGRGlyphView alloc] initWithSymbol:symbol pointSize:size weight:UIImageSymbolWeightRegular];
        objc_setAssociatedObject(owner, key, glyph, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return glyph;
}

// Centered by the autoresizing mask as well as here: the unit lays out before the buttons in its row
// have a size, so a center set then is the middle of nothing, (0, 0), and no later pass of the unit's
// comes to move it (trees/continuous/1.txt, 2026-09-17: glyphs at {-23.7, -14.7} in 56pt buttons).
void SGRPlayerPlaceGlyph(UIView *view, UIView *host, CGFloat dy) {
    if (view.superview != host) {
        view.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin
                              | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
        [host addSubview:view];
    } else if (host.subviews.lastObject != view) {
        [host bringSubviewToFront:view];
    }
    view.center = CGPointMake(CGRectGetMidX(host.bounds), CGRectGetMidY(host.bounds) + dy);
    SGRBindPlayerGlyph(view);
}

#pragma mark - previous and next

static void skipGlyph(UIView *host, NSString *identifier, const void *findKey, NSString *symbol, SGRPressOptions nudge) {
    UIView *button = SGRFindByIdentifier(host, identifier, findKey);
    UIView *content = button.subviews.firstObject;
    if (!content) {
        SGLogOnce(&sg_loggedMessages, identifier, kLogFormat);
        return;
    }
    static Class icon;
    if (!icon) icon = NSClassFromString(@"SPTEncoreIconView");
    SGRGlyphView *glyph = SGRPlayerGlyphFor(button, &kGlyphKey, symbol, kSkipGlyphSize);
    SGForEachView(content, ^(UIView *view) {
        if (view != glyph && [view isKindOfClass:icon]) SGRVanish(view);
    });
    SGRPlayerPlaceGlyph(glyph, content, 0);
    // The touches are the button's; the platter goes in with the glyph, under it.
    SGRModeControl(content, SGRModeSkip, 48);
    SGRPressGlyph(button, glyph, content, kSkipPlatter, SGRPressScale | nudge);
}

#pragma mark - shuffle and repeat

// Each switched on under Hide on the player (SGRKeyPlayerHideShuffle, SGRKeyPlayerHideRepeat), read at launch. By
// alpha in their slots: the row is Spotify's stack of five, and setting `hidden` in an Encore stack crashes. Kept by
// SGRSuppress, since Spotify's state render sets a button's alpha back to 1 when shuffle or repeat changes.
static BOOL sg_hideShuffle, sg_hideRepeat;
// The ordinary player's controls, apart from sg_controlsHost, which the DJ's set too.
static __weak UIView *sg_buttonsHost;
static BOOL isHiddenButton(UIView *view) {
    NSString *identifier = view.accessibilityIdentifier;
    return (sg_hideShuffle && [identifier isEqualToString:SGRPlayerShuffleID])
        || (sg_hideRepeat && [identifier isEqualToString:SGRPlayerRepeatID]);
}

// Spotify also swaps in a new button a moment after the controls lay out (seen for repeat on 9.1.90: the instance
// found leaves the window 40 ms later and another arrives at alpha 1), with no layout pass after it. The new one is
// caught as it arrives, hidden if its switch says so, and the controls are asked to lay out again, so previous and
// next are placed for the row as it is now (spreadSkips): a shown one ends the spread its empty end allowed. The class
// is an Encore button's, taken from the first shuffle or repeat found (`class`, not a KVO class it may be observed
// through), since its name carries a build hash. It is the class of every Encore button, the playlist, album and
// artist headers' shuffle among them, so only one inside the player's controls counts; any other pays a window check
// and an identifier compare as it moves.
%group SGRPlayerButtonArrival
%hook SGRPlayerButton
- (void)didMoveToWindow {
    %orig;
    UIView *view = (UIView *)self;
    UIView *host = sg_buttonsHost;
    if (!view.window || !SGRPlayerIsOption(view) || !host || ![view isDescendantOfView:host]) return;
    if (isHiddenButton(view)) SGRSuppress(view);
    [host setNeedsLayout];
}
%end
%end

static void watchArrivals(UIView *button) {
    static BOOL hooked;
    if (!button || hooked) return;
    hooked = YES;
    %init(SGRPlayerButtonArrival, SGRPlayerButton = button.class);
}

// Whether an end of the row is empty for previous and next to spread over: it holds the hidden button, or no control
// at all. Not whether the button is there at this pass: between taking repeat out and putting the new one in
// (SGRPlayerButtonArrival) Spotify can lay the controls out, in the same holder or a bare placeholder in its place (the
// ends Spotify leaves where an account has no shuffle or repeat look the same), and a pass that went by the button
// would put previous and next back with nothing to spread them again. An end holding another control (a podcast's)
// is not empty.
static BOOL emptyEnd(UIView *end, UIView *hiddenButton) {
    if (!end) return NO;
    if (hiddenButton) return YES;
    __block BOOL control = NO;
    SGForEachView(end, ^(UIView *view) {
        if (!control && ([view isKindOfClass:UIControl.class] || view.accessibilityIdentifier.length)) control = YES;
    });
    return !control;
}

// Each is looked for only in its own end of the row, so a row without it (a podcast's) costs a walk of one
// element, not the unit; one switched off is hidden. YES when both ends of the row are empty (emptyEnd): both
// switched off, or Spotify built the row without them (a Free account's).
static BOOL shuffleAndRepeatGone(UIView *host, UIStackView *row) {
    sg_buttonsHost = host;
    NSArray<UIView *> *arranged = row.arrangedSubviews;
    UIView *first = arranged.firstObject, *last = arranged.lastObject;
    UIView *shuffle = SGRFindByIdentifier(first, SGRPlayerShuffleID, &kShuffleKey);
    UIView *repeat = SGRFindByIdentifier(last, SGRPlayerRepeatID, &kRepeatKey);
    if (SGRThemeStyle) {
        SPTPlayerOptions *options = SGPlayerState().options;
        SGRThemePlayerOption(shuffle, options);
        SGRThemePlayerOption(repeat, options);
    }
    watchArrivals(shuffle ?: repeat);
    if (!sg_hideShuffle) shuffle = nil;
    if (!sg_hideRepeat) repeat = nil;
    if (shuffle) SGRSuppress(shuffle);
    if (repeat) SGRSuppress(repeat);
    return first != last && emptyEnd(first, shuffle) && emptyEnd(last, repeat);
}

#pragma mark - previous and next, with shuffle and repeat gone

// The Music app's three transport glyphs stand well apart; Spotify's previous and next stay next to play with the
// empty slots of shuffle and repeat outside them. With both slots empty, each moves out to kSpreadReach from play's
// center, between a quarter and a third of the room inside the margins, less where that
// would take either past the row's edge; one already farther out stays. Play keeps its place and every button its
// size. A translation on the row's slot, set in the unit's own layout pass: the stack places its slots by center and
// bounds, which a transform leaves alone, so Spotify's layout stays underneath and identity puts it back exactly. In
// landscape, with either shown, or on a row whose ends hold other controls (a podcast's 15 s skips), the slots are
// Spotify's.
// The emptied ends stay where the stack put them, and next's moves under repeat's (the last of the row is on top):
// an empty view that takes touches swallows them, so the ends take none while the two are spread (quietEnds).
static const CGFloat kSpreadReach = 106;
static char kSpreadSlotsKey, kSpreadShiftKey, kQuietEndsKey;

// The row's own slot that holds `view`, or nil.
static UIView *slotOf(UIStackView *row, UIView *view) {
    for (UIView *v = view; v; v = v.superview) {
        if (v.superview == row) return v;
    }
    return nil;
}

// Moves `slot` by `dx` across, only over a transform this file set (or none), and remembers it on the row to undo.
static void shiftSlot(UIStackView *row, UIView *slot, CGFloat dx) {
    NSValue *mine = objc_getAssociatedObject(slot, &kSpreadShiftKey);
    CGAffineTransform expected = mine ? mine.CGAffineTransformValue : CGAffineTransformIdentity;
    if (!CGAffineTransformEqualToTransform(slot.transform, expected)) return;
    CGAffineTransform shift = CGAffineTransformMakeTranslation(dx, 0);
    if (!CGAffineTransformEqualToTransform(slot.transform, shift)) slot.transform = shift;
    objc_setAssociatedObject(slot, &kSpreadShiftKey, dx ? [NSValue valueWithCGAffineTransform:shift] : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSHashTable<UIView *> *shifted = objc_getAssociatedObject(row, &kSpreadSlotsKey);
    if (!shifted) {
        shifted = [NSHashTable weakObjectsHashTable];
        objc_setAssociatedObject(row, &kSpreadSlotsKey, shifted, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (dx) [shifted addObject:slot];
    else [shifted removeObject:slot];
}

// The row's two ends take no touches while `quiet`, and get them back otherwise, as does an end turned off here that is
// no longer one (Spotify may reuse it for another button). Only what this file turned off is turned on again.
static void quietEnds(UIStackView *row, BOOL quiet) {
    NSHashTable<UIView *> *quieted = objc_getAssociatedObject(row, &kQuietEndsKey);
    NSArray<UIView *> *arranged = row.arrangedSubviews;
    NSArray<UIView *> *ends = quiet && arranged.count > 1 ? @[arranged.firstObject, arranged.lastObject] : @[];
    for (UIView *end in quieted.allObjects) {
        if ([ends containsObject:end]) continue;
        end.userInteractionEnabled = YES;
        [quieted removeObject:end];
    }
    for (UIView *end in ends) {
        BOOL mine = [quieted containsObject:end];
        if (!mine && !end.userInteractionEnabled) continue;
        if (end.userInteractionEnabled) end.userInteractionEnabled = NO;
        if (mine) continue;
        if (!quieted) {
            quieted = [NSHashTable weakObjectsHashTable];
            objc_setAssociatedObject(row, &kQuietEndsKey, quieted, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        [quieted addObject:end];
    }
}

static void spreadSkips(UIView *host, UIStackView *row, BOOL endsEmpty) {
    UIView *play = slotOf(row, SGRFindByIdentifier(host, SGRPlayerPlayID, &kPlayKey));
    UIView *previous = slotOf(row, SGRFindByIdentifier(host, SGRPlayerPreviousID, &kPreviousKey));
    UIView *next = slotOf(row, SGRFindByIdentifier(host, SGRPlayerNextID, &kNextKey));
    // An iPhone in landscape is compact in height.
    BOOL portrait = row.traitCollection.verticalSizeClass != UIUserInterfaceSizeClassCompact;
    CGFloat previousShift = 0, nextShift = 0;
    BOOL spread = endsEmpty && portrait && play && previous && next && previous != play && next != play && previous != next;
    if (spread) {
        CGFloat width = row.bounds.size.width, playX = play.center.x;
        // From play's center to the farthest a button's center can go on its side with the button still in the row.
        CGFloat (^room)(UIView *) = ^CGFloat(UIView *slot) {
            return (slot.center.x < playX ? playX : width - playX) - slot.bounds.size.width / 2;
        };
        CGFloat inside = MIN(width, host.bounds.size.width - 2 * SGRPlayerSideMargin);
        CGFloat reach = MIN(MAX(inside / 4, MIN(kSpreadReach, inside / 3)), MIN(room(previous), room(next)));
        CGFloat (^outward)(UIView *) = ^CGFloat(UIView *slot) {
            CGFloat offset = slot.center.x - playX;
            CGFloat more = MAX(0, reach - fabs(offset));
            return offset < 0 ? -more : more;
        };
        previousShift = outward(previous);
        nextShift = outward(next);
    }
    // A slot shifted before that is no longer previous or next (the row was rebuilt) goes back first.
    NSHashTable<UIView *> *shifted = objc_getAssociatedObject(row, &kSpreadSlotsKey);
    for (UIView *slot in shifted.allObjects) {
        if (slot != previous && slot != next) shiftSlot(row, slot, 0);
    }
    if (previous) shiftSlot(row, previous, previousShift);
    if (next) shiftSlot(row, next, nextShift);
    quietEnds(row, spread);
    if (previousShift || nextShift) {
        static dispatch_once_t once;
        dispatch_once(&once, ^{ SGLog(@"redesign player: shuffle and repeat gone, previous and next moved %.1f and %.1fpt out in a %.0fpt row", previousShift, nextShift, row.bounds.size.width); });
    }
}

#pragma mark - play

static BOOL spinnerShowing(UIButton *button) {
    for (UIView *sub in button.subviews) {
        if (!sub.hidden && sub.alpha > 0.01 && SGClassNamed(sub.class, @"SpinnerView")) return YES;
    }
    return NO;
}

static NSString *sg_tappedTrack;
static BOOL sg_tappedPaused, sg_waitForOpposite;
static NSUInteger sg_tapGeneration;

BOOL SGRPlayerTransportPaused(void) {
    if (SGKeepPausedHolding()) {
        sg_tappedTrack = nil;
        return YES;
    }
    SPTPlayerState *state = SGPlayerState();
    if (sg_tappedTrack) {
        if (![sg_tappedTrack isEqualToString:SGURIString(state.track.URI) ?: @""]) sg_tappedTrack = nil;
        else if (state.isPaused != sg_tappedPaused) {
            sg_waitForOpposite = NO;
            return sg_tappedPaused;
        } else if (!sg_waitForOpposite) sg_tappedTrack = nil;
    }
    return state.isPaused;
}

static NSString *symbolFor(BOOL paused) {
    return paused ? @"play.fill" : @"pause.fill";
}

static void refreshPlayGlyph(BOOL animated) {
    if (!controlsActive()) return;
    SGRGlyphView *glyph = sg_playGlyph;
    SPTPlayerState *state = SGPlayerState();
    if (!glyph || !state) return;
    glyph.alpha = !SGKeepPausedHolding() && spinnerShowing(sg_playButton) ? 0 : 1;
    [glyph setSymbol:symbolFor(SGRPlayerTransportPaused()) animated:animated];
}

// The player's state reaches the glyph a beat after the tap (the request goes through the player core
// and comes back as a state), which read as a slow button; Spotify's own disc turns at the touch. So the
// glyph turns at the touch too, to the opposite of what it shows, and the state settles it after.
static void playTapped(void) {
    SGRGlyphView *glyph = sg_playGlyph;
    if (!glyph || glyph.alpha == 0 || SGKeepPausedHolding()) return;
    SPTPlayerState *state = SGPlayerState();
    sg_tappedPaused = ![glyph.symbol isEqualToString:@"play.fill"];
    // A second tap can target the pre-tap state before the first report has even arrived.
    sg_waitForOpposite = state.isPaused == sg_tappedPaused;
    sg_tappedTrack = [SGURIString(state.track.URI) copy] ?: @"";
    NSUInteger generation = ++sg_tapGeneration;
    [glyph setSymbol:symbolFor(sg_tappedPaused) animated:YES];
    SGRPlayerRefreshCoverScale();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kTapTrust * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (generation != sg_tapGeneration || !sg_tappedTrack) return;
        sg_tappedTrack = nil;
        refreshPlayGlyph(YES);
        SGRPlayerRefreshCoverScale();
    });
}

void SGRPlayerPlayGlyphIn(UIView *host) {
    // A state that lands after the layout asks this unit to lay out again (the watcher below).
    sg_controlsHost = host;
    UIView *play = SGRFindByIdentifier(host, SGRPlayerPlayID, &kPlayKey);
    SGRPlayerNoteRhythmLeaf(host, SGRRhythmPlay, play);
    if (!play) {
        SGLogOnce(&sg_loggedMessages, SGRPlayerPlayID, kLogFormat);
        return;
    }
    // Before the player has reported a state the glyph could only guess, so the disc stays.
    SPTPlayerState *state = SGPlayerState();
    if (!state) return;
    UIButton *button = nil;
    for (UIView *sub in play.subviews) {
        if ([sub isKindOfClass:UIButton.class]) button = (UIButton *)sub;
    }
    UIImageView *disc = nil;
    for (UIView *sub in button.subviews) {
        if ([sub isKindOfClass:UIImageView.class] && CGSizeEqualToSize(sub.bounds.size, button.bounds.size)) disc = (UIImageView *)sub;
    }
    if (!disc) {
        SGLogOnce(&sg_loggedMessages, @"the play button's disc", kLogFormat);
        return;
    }
    SGRSuppress(disc);
    // The holder Spotify crossfades a snapshot of the disc in when play turns to pause.
    for (UIView *sub in play.subviews) {
        if (object_getClass(sub) != UIView.class) continue;
        for (UIView *image in sub.subviews) {
            if ([image isKindOfClass:UIImageView.class]) SGRSuppress(image);
        }
    }

    // Inside the button, over the disc it replaces, so it follows the button's own press.
    CGFloat points = SGCurrentVisualMode() ? round(kPlayGlyphSize * 0.68) : kPlayGlyphSize;
    SGRGlyphView *glyph = SGRPlayerGlyphFor(play, &kGlyphKey, symbolFor(SGRPlayerTransportPaused()), points);
    SGRPlayerPlaceGlyph(glyph, button, 0);
    SGRModeControl(button, SGRModePlay, 64);
    if (SGCurrentVisualMode() == SGModePixelCity && SGRThemeStyle)
        SGRThemeStyle(glyph, SGRThemeForPage(@"player").canvas, nil);
    SGRPressGlyph(play, glyph, button, SGCurrentVisualMode() ? 64 : kPlayPlatter, SGRPressScale);
    sg_playView = play;
    sg_playButton = button;
    sg_playGlyph = glyph;
    refreshPlayGlyph(NO);

    static dispatch_once_t once;
    dispatch_once(&once, ^{ SGLog(@"redesign player: play glyph over %@ (disc %@ suppressed), spinner %@", NSStringFromClass(play.class), NSStringFromClass(disc.class), spinnerShowing(button) ? @"showing" : @"hidden"); });
}

%hook _TtC20NowPlaying_ModesImpl28PlaybackControlsElementsUnit
- (void)viewDidLayoutSubviews {
    %orig;
    UIView *host = ((UIViewController *)self).viewIfLoaded;
    if (!host) return;
    // The unit lays out before its row does, and the glyphs are centered on the buttons in it.
    UIStackView *row = (UIStackView *)SGFindRemembered(host, &kRowKey, ^BOOL(UIView *v) { return SGIsRow(v); });
    [row layoutIfNeeded];
    skipGlyph(host, SGRPlayerPreviousID, &kPreviousKey, @"backward.fill", SGRPressNudgeBack);
    skipGlyph(host, SGRPlayerNextID, &kNextKey, @"forward.fill", SGRPressNudgeForward);
    SGRPlayerPlayGlyphIn(host);
    BOOL endsEmpty = shuffleAndRepeatGone(host, row);
    if (row) spreadSkips(host, row, endsEmpty);
    SGRPlayerFitSpeedLabel(host);
}
%end

@interface SGRPlayerControlsWatcher : NSObject <SGPlayerStateObserver>
@end

static void updateSeek(SPTPlayerState *state);

@implementation SGRPlayerControlsWatcher

- (void)playerStateDidReport:(SPTPlayerState *)state {
    updateSeek(state);
    if (!controlsActive()) return;
    SGRProgressPlaybackChanged(state.duration, state.playbackSpeed);
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    if (!controlsActive()) return;
    if (SGRThemeStyle && sg_buttonsHost.window) [sg_buttonsHost setNeedsLayout];
    // The first state can land after the controls laid out, which left the disc for want of one.
    if (!sg_playGlyph) [sg_controlsHost setNeedsLayout];
    refreshPlayGlyph(YES);
    // Spotify raises its spinner a moment after a state says loading, and drops it a moment after.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kSpinnerCheck * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ refreshPlayGlyph(YES); });
}

@end

static SGRPlayerControlsWatcher *sg_controlsWatcher;

#pragma mark - times

// Rolling time digits (SGRRefinements.h), read at launch.
static BOOL sg_rollingDigits;

static UILabel *monospaced(UIView *host, NSString *identifier, const void *findKey) {
    UILabel *label = (UILabel *)SGRFindByIdentifier(host, identifier, findKey);
    if (![label isKindOfClass:UILabel.class]) {
        SGLogOnce(&sg_loggedMessages, identifier, kLogFormat);
        return nil;
    }
    if (sg_rollingDigits) SGRRollDigits(label);
    else SGRMonospacedDigits(label);
    // The Music app's type for the times (SGRTimeLabelStyle), over Spotify's.
    SGRTimeLabelStyle(label);
    return label;
}

// The action the play button's own UIButton sends (objc-methods.txt: -[PlayButtonView uiButtonTapped]).
// Only the player's button turns the glyph: the sticky header and every page with a play button of
// its own use the same class.
%hook _TtC28EncoreConsumerMobile_BaseKit14PlayButtonView
- (void)uiButtonTapped {
    if ((UIView *)self == sg_playView) playTapped();
    %orig;
    if ((UIView *)self != sg_playView) return;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ SGLog(@"redesign player: play glyph turned at the tap"); });
}
%end

#pragma mark - tap to seek

// Spotify's slider only drags. A tap in the band around it seeks: anywhere across the duration unit's height,
// up to kSeekReach past either end of the bar, moving at most kSeekSlop and lifting within kSeekLongest. A tap
// on the thumb is the thumb's, and a tap on a time is Spotify's, which turns the remaining time into the length.
static const CGFloat kSeekReach = 12, kSeekSlop = 10, kThumbSlop = 6;
static const NSTimeInterval kSeekLongest = 0.5;
// The tap is played to the slider as a short drag, so Spotify's unit seeks the way it does at the end of one.
// Meanwhile the slider says it is still tracking, until the player's position is this near the place tapped or
// for this long at most, so the unit does not put the thumb back to the old place first. A drag that did not
// seek by kSeekCheck is seeked directly.
static const NSInteger kSeekNear = 1500;
static const NSTimeInterval kSeekHold = 2, kSeekCheck = 1;

static char kSliderKey, kChapterSliderKey, kSeekTapKey, kTakeTimeKey, kRemainingTimeKey, kSegmentTitleKey, kStepKey;
static __weak UISlider *sg_seekSlider;
static NSInteger sg_seekTarget;
static CFTimeInterval sg_seekHeldUntil;
static CFAbsoluteTime sg_seekBeganAt;
static NSString *sg_seekTrack;
static BOOL sg_sendingSeekEvents;
// Commands can arrive off main; only their generation crosses threads. The slider and hold stay on main.
static atomic_uint_fast64_t sg_seekGeneration;
static NSNotificationName const SGRSeekGenerationChanged = @"SGRSeekGenerationChanged";

void SGRSeekTapForget(void) {
    atomic_fetch_add(&sg_seekGeneration, 1);
    sg_seekHeldUntil = 0;
    UISlider *slider = sg_seekSlider;
    sg_seekSlider = nil;
    if (slider && !deferLayout(slider)) SGRProgressRailChanged(slider, slider.isTracking);
    sg_seekTrack = nil;
    [NSNotificationCenter.defaultCenter postNotificationName:SGRSeekGenerationChanged object:nil];
}

// An arrival is remembered by canceling the check, not judged again against a target playback has passed.
// Every report is watched, even when Spotify does not ask the slider whether it is tracking.
static void updateSeek(SPTPlayerState *state) {
    if (!sg_seekHeldUntil) return;
    if (![sg_seekTrack isEqualToString:SGURIString(state.track.URI)]) {
        SGRSeekTapForget();
        return;
    }
    // A queued report keeps its anchor even if main resumes after playback has passed the target.
    // Reject reports from before this seek. Sing's positionAsOfTimestamp hook already applies the same
    // lead correction karaoke uses; subtracting it again here would count it twice.
    NSDate *timestamp = state.timestamp;
    if (!timestamp || timestamp.timeIntervalSinceReferenceDate < sg_seekBeganAt) return;
    NSInteger at = (NSInteger)(state.positionAsOfTimestamp * 1000);
    if (at >= 0 && labs(at - sg_seekTarget) < kSeekNear) SGRSeekTapForget();
}

static CGFloat thumbCentre(UISlider *slider, float value) {
    CGRect bounds = slider.bounds;
    return CGRectGetMidX([slider thumbRectForBounds:bounds trackRect:[slider trackRectForBounds:bounds] value:value]);
}

// Where along the song a point on the slider is, over the thumb's travel rather than the slider's width, so
// either end of the bar is the song's start or end exactly.
CGFloat SGRSeekShareAt(UISlider *slider, CGPoint point) {
    CGFloat start = thumbCentre(slider, slider.minimumValue), end = thumbCentre(slider, slider.maximumValue);
    if (fabs(end - start) < 1) return NAN;
    return MIN(1, MAX(0, (point.x - start) / (end - start)));
}

// Whether a tap at `point` in the duration unit's view seeks.
BOOL SGRSeekTapLands(UIView *unit, UISlider *slider, CGPoint point) {
    // The AI DJ's unit keeps a slider in a hidden element on a live stream: nothing to seek there.
    if (!slider.window || !slider.enabled || ![slider isDescendantOfView:unit] || !SGShownUnder(slider, unit) || !CGRectContainsPoint(unit.bounds, point)) return NO;
    CGRect bar = [unit convertRect:slider.bounds fromView:slider];
    if (point.x < CGRectGetMinX(bar) - kSeekReach || point.x > CGRectGetMaxX(bar) + kSeekReach) return NO;
    CGRect bounds = slider.bounds;
    CGRect thumb = [slider thumbRectForBounds:bounds trackRect:[slider trackRectForBounds:bounds] value:slider.value];
    if (CGRectContainsPoint(CGRectInset([unit convertRect:thumb fromView:slider], -kThumbSlop, -kThumbSlop), point)) return NO;
    // The audio quality badge between the times opens its details.
    UIView *badge = SGAudioQualityShownBadge(unit);
    if (badge && [badge pointInside:[unit convertPoint:point toView:badge] withEvent:nil]) return NO;
    if (SGRChorusTakes(unit, point)) return NO;
    for (UIView *time in @[SGRFindByIdentifier(unit, @"now-playing-time-take-label", &kTakeTimeKey) ?: NSNull.null,
                           SGRFindByIdentifier(unit, @"now-playing-time-remaning-label", &kRemainingTimeKey) ?: NSNull.null]) {
        if ([time isKindOfClass:UIView.class] && !time.hidden && CGRectContainsPoint([unit convertRect:time.bounds fromView:time], point)) return NO;
    }
    return YES;
}

static BOOL seekHeld(void) {
    if (!sg_seekHeldUntil) return NO;
    updateSeek(SGPlayerState());
    if (sg_seekHeldUntil && CACurrentMediaTime() >= sg_seekHeldUntil) SGRSeekTapForget();
    return sg_seekHeldUntil != 0;
}

// Whether Spotify listens to the slider's control events, which is how a played drag reaches it.
static BOOL listensToSlider(UISlider *slider) {
    __block BOOL listens = NO;
    [slider enumerateEventHandlers:^(UIAction *action, id target, SEL selector, UIControlEvents events, BOOL *stop) {
        if (events & (UIControlEventTouchUpInside | UIControlEventValueChanged)) listens = *stop = YES;
    }];
    return listens;
}

static void holdSeek(UISlider *slider, SPTPlayerState *state, NSInteger ms) {
    sg_seekSlider = slider;
    sg_seekTarget = ms;
    sg_seekTrack = [SGURIString(state.track.URI) copy];
    sg_seekHeldUntil = CACurrentMediaTime() + kSeekHold;
    sg_seekBeganAt = CFAbsoluteTimeGetCurrent();
    SGRProgressRailChanged(slider, YES);
}

static void seekTo(UISlider *slider, CGFloat share) {
    SPTPlayerState *state = SGPlayerState();
    if (!state || state.duration <= 0 || isnan(share)) return;
    SGRSeekTapForget();
    NSInteger ms = (NSInteger)(share * state.duration * 1000);
    SGPlayFeedback(SGFeedbackSkip);
    BOOL played = listensToSlider(slider);
    static NSUInteger logged;
    if (logged++ < 3) SGLog(@"redesign player: a tap seeks to %.3f of the song, %@", share, played ? @"played to the slider as a drag" : @"directly (nothing listens to the slider)");
    if (!played) {
        SGKaraokeSeek(ms);
        return;
    }
    // The value-changed target reads this exact seek, even within the last playback pixel.
    objc_setAssociatedObject(slider, &kStepKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [slider setValue:slider.minimumValue + share * (slider.maximumValue - slider.minimumValue) animated:NO];
    holdSeek(slider, state, ms);
    NSString *track = sg_seekTrack;
    uint64_t generation = atomic_load(&sg_seekGeneration);
    NSInteger before = SGKaraokePositionMs();
    CFTimeInterval tapped = CACurrentMediaTime();
    sg_sendingSeekEvents = YES;
    [slider sendActionsForControlEvents:UIControlEventTouchDown];
    [slider sendActionsForControlEvents:UIControlEventValueChanged];
    [slider sendActionsForControlEvents:UIControlEventTouchUpInside];
    sg_sendingSeekEvents = NO;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kSeekCheck * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (generation != atomic_load(&sg_seekGeneration)) return;
        updateSeek(SGPlayerState());
        if (generation != atomic_load(&sg_seekGeneration) || ![track isEqualToString:SGURIString(SGPlayerState().track.URI)]) return;
        NSInteger at = SGKaraokePositionMs();
        if (at < 0) return;
        // Another device can seek without sending a local command. Retry only on the old playback timeline.
        double speed = MAX(1, MAX(state.playbackSpeed, SGPlayerSpeed()));
        if (labs(at - ms) < kSeekNear * speed ||
            (before >= 0 && (at < before - kSeekNear / 2 || at > before + ((CACurrentMediaTime() - tapped) * 1000 + kSeekNear) * speed))) {
            SGRSeekTapForget();
            return;
        }
        SGLog(@"redesign player: the played drag did not seek (at %ld ms, not %ld), seeking directly", (long)at, (long)ms);
        SGRSeekTapForget();
        SGKaraokeSeek(ms);
    });
}

// All of Spotify's shorter seek selectors forward here (Shared/Sing/Sing.x). A later seek elsewhere
// supersedes this check. The command sent by our own control events still waits for arrival; dispatch
// alone is not an acknowledgment. The hold also waits, so the thumb cannot jump to its old position.
%hook SPTEsperantoPlayer
- (id)seekTo:(double)position relative:(long long)relative options:(id)options creatorTimestampPositionMs:(double)creator {
    if (!NSThread.isMainThread || !sg_sendingSeekEvents) {
        uint64_t generation = atomic_fetch_add(&sg_seekGeneration, 1) + 1;
        void (^releaseHold)(void) = ^{
            if (generation == atomic_load(&sg_seekGeneration)) SGRSeekTapForget();
        };
        if (NSThread.isMainThread) releaseHold();
        else dispatch_async(dispatch_get_main_queue(), releaseHold);
    }
    return %orig;
}
%end

// A recognizer of its own rather than a tap: UIKit lets a slider keep a single tap from a tap recognizer
// over it, and the band reaches past the slider.
@interface SGRSeekTap : UIGestureRecognizer
@property (nonatomic, weak) UISlider *slider;
@end

@implementation SGRSeekTap {
    CGPoint _start;
    CFTimeInterval _began;
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    UIView *unit = self.view;
    UITouch *touch = touches.anyObject;
    CGPoint point = [touch locationInView:unit];
    if (touches.count > 1 || [event touchesForGestureRecognizer:self].count > 1 || !SGRSeekTapLands(unit, self.slider, point)) {
        self.state = UIGestureRecognizerStateFailed;
        return;
    }
    _start = point;
    _began = CACurrentMediaTime();
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    CGPoint point = [touches.anyObject locationInView:self.view];
    if (hypot(point.x - _start.x, point.y - _start.y) > kSeekSlop) self.state = UIGestureRecognizerStateFailed;
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    BOOL tap = CACurrentMediaTime() - _began <= kSeekLongest;
    self.state = tap ? UIGestureRecognizerStateEnded : UIGestureRecognizerStateFailed;
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    self.state = UIGestureRecognizerStateFailed;
}

- (void)sgr_seek {
    UISlider *slider = self.slider;
    if (slider) seekTo(slider, SGRSeekShareAt(slider, [self.view convertPoint:_start toView:slider]));
}
@end

// The progress bar's slider in the duration unit (01.txt:224).
static NSString *const kSliderID = @"SPTNowPlayingSliderV2";
static NSString *const kChapterSliderID = @"ProgressBar.AudioScrubberView.Slider";

static void watchSlider(UIView *host) {
    UISlider *slider = (UISlider *)SGRFindByIdentifier(host, kSliderID, &kSliderKey);
    if (![slider isKindOfClass:UISlider.class]) return;
    SGRSeekTap *existing = objc_getAssociatedObject(host, &kSeekTapKey);
    SGRSeekTap *tap = existing.view == host ? existing : nil;
    for (SGRSeekTap *attached in host.gestureRecognizers) {
        if (![attached isKindOfClass:SGRSeekTap.class]) continue;
        if (!tap) tap = attached;
        else if (attached != tap) [host removeGestureRecognizer:attached];
    }
    if (!tap) {
        tap = [[SGRSeekTap alloc] initWithTarget:nil action:nil];
        [tap addTarget:tap action:@selector(sgr_seek)];
        [host addGestureRecognizer:tap];
        SGLog(@"redesign player: a tap around the progress bar seeks");
    }
    if (existing != tap) objc_setAssociatedObject(host, &kSeekTapKey, tap, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    tap.slider = slider;
}

#pragma mark - scrubbing

// While a finger scrubs, the Music app's bar grows thicker, its fill turns whole white, and the times under it turn
// white and step down with it, and all of it goes back when the finger lifts. The track grows through the slider's
// own track rect, about its middle, so the thumb and the place a tap seeks to stay where they were; only a real drag
// does it, never the drag a tap to seek plays to the slider (seekTo sends events, it does not track).
// The Music app keeps its time row clear of the bar: the times, and the audio quality badge between them, stand this
// much lower than Spotify lays them out, by a translation of theirs, so Spotify's layout stays underneath.
// 6, measured against the Music app's player at 3x: the digits stood 2 pt lower than its own at 8. Against it again over
// two animated covers (402 by 874 pt), the digits and the badge stood 1.3 pt higher than its own at 6: 7.3.
static const CGFloat kTimesDrop = 7.3;
static const NSUInteger kScrubUnitReach = 6;
static char kScrubTakeKey, kScrubTakeLabelKey, kScrubRemainingKey, kScrubRemainingLabelKey, kScrubSegmentTitleKey, kScrubColorKey;
static __weak UISlider *sg_scrubSlider;
static NSString *sg_scrubTrack;

// The view a few levels up the slider that holds the times: the ordinary duration unit's or the AI DJ's.
static UIView *timesAround(UISlider *slider) {
    NSUInteger levels = 0;
    for (UIView *v = slider.superview; v && levels < kScrubUnitReach; v = v.superview, levels++) {
        if (SGRFindByIdentifier(v, @"now-playing-time-take-label", &kScrubTakeKey)) return v;
    }
    return nil;
}

// Spotify's color is kept on the label to go back to; a pass of Spotify's that paints its own over the white
// meanwhile is painted over again (`animated` NO).
static void brighten(UIView *view, BOOL on, BOOL animated) {
    if (![view isKindOfClass:UILabel.class]) return;
    UILabel *label = (UILabel *)view;
    // The times' dim ink (SGRTimeLabelStyle) is left alone while they are white.
    SGRTimeLabelLit(label, on);
    UIColor *kept = objc_getAssociatedObject(label, &kScrubColorKey);
    UIColor *to = on ? SGRPrimary() : kept;
    if (on && !kept && label.textColor) objc_setAssociatedObject(label, &kScrubColorKey, label.textColor, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!on) objc_setAssociatedObject(label, &kScrubColorKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!to || [label.textColor isEqual:to]) return;
    if (!animated || !label.window) {
        label.textColor = to;
        return;
    }
    [UIView transitionWithView:label duration:on ? 0.2 : SGRCrossfade
        options:UIViewAnimationOptionTransitionCrossDissolve | UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionBeginFromCurrentState
        animations:^{ label.textColor = to; } completion:nil];
}

// Reserve the thumb's whole travel so the row doesn't bob as it crosses either time.
static CGAffineTransform timesDrop(UIView *host) {
    UISlider *slider = sg_scrubSlider;
    CGFloat drop = kTimesDrop;
    if (slider && [slider isDescendantOfView:host] && !SGRReduceMotion()) {
        CGRect bounds = slider.bounds, track = [slider trackRectForBounds:bounds];
        CGRect thumb = [slider thumbRectForBounds:bounds trackRect:track value:slider.value];
        CGFloat bottom = [slider convertPoint:CGPointMake(0, MAX(CGRectGetMaxY(track), CGRectGetMaxY(thumb))) toView:host].y;
        UIView *badge = SGAudioQualityShownBadge(host);
        CGFloat clearance = badge ? MAX(0, CGRectGetMinY(badge.frame) - CGRectGetMaxY([slider convertRect:track toView:host])) : 0;
        drop += CGRectGetHeight(track) / 2;
        for (UIView *time in @[SGRFindByIdentifier(host, @"now-playing-time-take-label", &kScrubTakeKey) ?: NSNull.null,
                               SGRFindByIdentifier(host, @"now-playing-time-remaning-label", &kScrubRemainingKey) ?: NSNull.null,
                               SGRFindByIdentifier(host, @"now-playing-segment-title-label", &kScrubSegmentTitleKey) ?: NSNull.null]) {
            if (![time isKindOfClass:UIView.class] || time.hidden || CGRectIsEmpty(time.bounds)) continue;
            CGFloat top = CGRectGetMinY([time convertRect:time.bounds toView:host]) - time.transform.ty;
            drop = MAX(drop, bottom + clearance - top);
        }
    }
    return CGAffineTransformMakeTranslation(0, drop);
}

#pragma mark - the bar's colors

// The Music app's bars are translucent (PlayerVolume.m takes the same colors): the fill a light white the background
// shows through, the track dimmer, both more opaque under Increase Contrast; a scrub lights the fill whole.
static const CGFloat kBarFillAlpha = 0.6, kBarTrackAlpha = 0.2, kBarFillContrastAlpha = 0.85, kBarTrackContrastAlpha = 0.35;

UIColor *SGRPlayerBarFill(BOOL lit) {
    if (SGRThemeEnabled()) return lit ? SGRThemeForPage(@"player").accent : SGRThemeForPage(@"player").primary;
    return [UIColor colorWithWhite:1 alpha:lit ? 1 : SGRIncreaseContrast() ? kBarFillContrastAlpha : kBarFillAlpha];
}

UIColor *SGRPlayerBarTrack(void) {
    if (SGRThemeEnabled()) return SGRThemeForPage(@"player").hairline;
    return [UIColor colorWithWhite:1 alpha:SGRIncreaseContrast() ? kBarTrackContrastAlpha : kBarTrackAlpha];
}

// The Music app's bars are white ADDED to what is behind them: measured on its player over a dark blue, a dark pink
// and a white cover, the progress fill stands 112 of 255 above the backdrop (0.44), the volume fill 140 (0.55) and
// either track 45 (0.175), saturating at white over a light one. The bars here are plain translucent white, which is
// the same thing over a dark backdrop (kBarFillAlpha, kBarTrackAlpha) and over a lighter one only at the alpha
// SGRInkPlainAlpha works out: a white cover's fill was 228 of 255 and its track 201 against the Music app's 255 and
// 237, which left the bar pale on it. Over a colored backdrop the Music app's bars keep its hue (over Coldplay's blue
// sky the fill stood +108/+115/+106 above it, sky blue, where plain white stood gray), so they are drawn in the color
// that lands there (SGRInkPlainColor), in steps that leave the bar's images alone while the field drifts.
static const CGFloat kBarFillAdd = 0.44, kVolumeFillAdd = 0.55, kBarTrackAdd = 0.175;

UIColor *SGRPlayerBarFillOver(UIView *view, BOOL lit, BOOL volume) {
    if (lit || SGRThemeEnabled()) return SGRPlayerBarFill(lit);
    CGFloat floorAlpha = CGColorGetAlpha(SGRPlayerBarFill(NO).CGColor);
    return SGRInkPlainColor(view, floorAlpha, volume ? kVolumeFillAdd : kBarFillAdd);
}

UIColor *SGRPlayerBarTrackOver(UIView *view) {
    if (SGRThemeEnabled()) return SGRPlayerBarTrack();
    CGFloat floorAlpha = CGColorGetAlpha(SGRPlayerBarTrack().CGColor);
    return SGRInkPlainColor(view, floorAlpha, kBarTrackAdd);
}

// How much a finger dragging a bar thickens its track; the stretched middle the caps leave a track image.
static const CGFloat kBarDragGrow = 1.75, kBarStretch = 1;

UIImage *SGRPlayerBarImage(UIColor *color, CGFloat height) {
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(height, height)];
    UIImage *drawn = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [color setFill];
        [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, height, height) cornerRadius:height / 2] fill];
    }];
    CGFloat cap = floor((height - kBarStretch) / 2);
    return [drawn resizableImageWithCapInsets:UIEdgeInsetsMake(0, cap, 0, cap)];
}

CGFloat SGRPlayerBarDragHeight(CGFloat height) {
    return round(height * kBarDragGrow);
}

static char kBarKey, kHeldKey, kMinimumStatesKey, kMaximumStatesKey, kDurationHostKey, kMountedRailKey;
static char kLayoutKey;
static BOOL sg_mixProgress;
static NSUInteger sg_mixRevision = 1;
@interface SGRSliderLayout : NSObject {
@public
    BOOL colored, contrast;
    NSUInteger mixRevision, idleRevision;
}
@end
@implementation SGRSliderLayout
@end

static void invalidateColor(UISlider *slider) {
    SGRSliderLayout *layout = objc_getAssociatedObject(slider, &kLayoutKey);
    if (layout) {
        layout->colored = NO;
        layout->idleRevision = 0;
    }
}
static CGFloat sg_scrubHeight;
// Where the scrubbed track's middle stands, from the middle of the slider's bounds: the resting track's, taken before
// the scrub begins. Spotify places the track of its highlighted state elsewhere, and a finger dragged up or down past
// the slider's touch area and back takes the highlight off and on: the held bar, which followed the track's middle,
// went up and down a few points with it (issue #82).
static CGFloat sg_scrubMiddle;

typedef NS_ENUM(NSUInteger, SGRModelUpdate) { SGRNativeValue, SGRApplyingModel, SGRRestingModel };

// NowPlaying_ECMKit.ProgressBar.Slider.model is an inline Swift Model?, not an Objective-C object.
// 9.2.0's field descriptor and loads at 0x10838f0dc agree on this layout; nil has no segments storage. 9.2.6's
// descriptors for Model and Slider (0x10c513160, 0x10c51322c) list the same fields in the same order.
typedef struct {
    uint8_t disallowSeeking;
    double position, duration;
    float animationSpeed, accessibilityIncrementStep;
    uintptr_t activeColor, thumbImage;
    uint8_t configuration, isBuffering;
    uintptr_t segments;
} SGRSliderModel920;

@class SGRBarRail;
static void placeRestingRail(UISlider *slider, SGRBarRail *rail);
static BOOL mountedRail(UISlider *slider, SGRBarRail *rail);
static void tailVisibilityChanged(SGRBarRail *rail);
static void tailItemReported(SGRBarRail *rail, SPTPlayerState *state);
static void colorBar(UISlider *slider);

@interface SGRBarRail : UIView <SGPlayerStateObserver>
@property (nonatomic, readonly) CALayer *fill, *remaining;
@property (nonatomic, strong) SGRChorusMarks *marks;
@property (nonatomic, weak) UIView *host;
@property (nonatomic) NSUInteger mount;
@property (nonatomic) BOOL pending;
@property (nonatomic) SGRModelUpdate modelUpdate;
@property (nonatomic) ptrdiff_t modelOffset, speedOffset;
@property (nonatomic) BOOL sampleRetired;
@property (nonatomic, strong) NSHashTable<UIScrollView *> *tailScrolls;
@property (nonatomic) CFTimeInterval sampleTime;
@property (nonatomic) SGRSliderModel920 sample;
@property (nonatomic) uint64_t inputGeneration;
@property (nonatomic, copy) NSString *sampleURI, *samplePlaybackID;
@property (nonatomic) BOOL visibleForTail, appBackground, sceneBackground, finalSample;
@property (nonatomic, strong) CADisplayLink *tailLink;
- (void)stopTail;
@property (nonatomic) CGFloat paintedScale;
@property (nonatomic) long paintedPixel;
@property (nonatomic) BOOL paintedRTL;
@property (nonatomic) NSInteger paintedEnd;
@property (nonatomic) NSUInteger paintedRevision, paintedSource;
- (void)split:(CGFloat)share reversed:(BOOL)rtl size:(CGSize)size;
@end
static BOOL tailAppActive(SGRBarRail *rail) {
    return !rail.appBackground && UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
}
@implementation SGRBarRail
- (void)markChoruses {
    _marks = [SGRChorusMarks layer];
    _remaining.masksToBounds = YES;
    [_remaining addSublayer:_marks];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(chorusChanged) name:SGRChorusDidChangeNotification object:nil];
}
- (void)chorusChanged { [self.host setNeedsLayout]; }
- (void)themeChanged:(NSNotification *)note {
    UISlider *slider = (id)self.superview;
    if (![slider isKindOfClass:UISlider.class]) return;
    colorBar(slider);
    SGRPlayerRepaintHeldVolumeBar(slider);
}
- (void)forgetTailScrolls {
    for (UIScrollView *scroll in _tailScrolls)
        [scroll removeObserver:self forKeyPath:@"contentOffset" context:&_tailScrolls];
    _tailScrolls = nil;
}
- (void)dealloc { [self forgetTailScrolls]; }
- (void)bindTailScrolls {
    SGRBindViewportScrolls(self, _tailScrolls, self, &_tailScrolls);
}
- (void)observeValueForKeyPath:(NSString *)key ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &_tailScrolls) tailVisibilityChanged(self);
    else [super observeValueForKeyPath:key ofObject:object change:change context:context];
}
- (void)playerStateDidReport:(SPTPlayerState *)state { tailItemReported(self, state); }
- (void)playerStateDidChange:(SPTPlayerState *)state { tailItemReported(self, state); }
- (void)stopTail {
    [_tailLink invalidate];
    _tailLink = nil;
}
- (void)tailFrame:(CADisplayLink *)link {
    if (link != _tailLink) return;
    UISlider *slider = (UISlider *)self.superview;
    if (!mountedRail(slider, self) || objc_getAssociatedObject(slider, &kBarKey) != self) { [self stopTail]; return; }
    placeRestingRail(slider, self);
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (_modelOffset) _sceneBackground = self.window.windowScene.activationState == UISceneActivationStateBackground;
}
- (void)tailVisibility:(NSNotification *)note {
    if ([note.name isEqual:UIApplicationWillResignActiveNotification] || [note.name isEqual:UIApplicationDidEnterBackgroundNotification]) _appBackground = YES;
    else if ([note.name isEqual:UIApplicationDidBecomeActiveNotification]) {
        _appBackground = NO;
        UISlider *slider = (UISlider *)self.superview;
        if (!self.hidden && !objc_getAssociatedObject(slider, &kHeldKey) && mountedRail(slider, self)) {
            if (_tailScrolls) [self bindTailScrolls];
            placeRestingRail(slider, self);
        }
        return;
    }
    else if ([note.name isEqual:UISceneDidEnterBackgroundNotification] || [note.name isEqual:UISceneWillEnterForegroundNotification]) {
        if (note.object != self.window.windowScene) return;
        _sceneBackground = [note.name isEqual:UISceneDidEnterBackgroundNotification];
    }
    tailVisibilityChanged(self);
}
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;
    self.clipsToBounds = YES;
    _fill = [CALayer layer];
    _remaining = [CALayer layer];
    [self.layer addSublayer:_fill];
    [self.layer addSublayer:_remaining];
    return self;
}
- (void)split:(CGFloat)share reversed:(BOOL)rtl size:(CGSize)size {
    CGFloat width = size.width * share, remaining = size.width - width;
    _fill.frame = CGRectMake(rtl ? remaining : 0, 0, width, size.height);
    _remaining.frame = CGRectMake(rtl ? 0 : width, 0, remaining, size.height);
    if (_marks) {
        _marks.affineTransform = rtl ? CGAffineTransformMakeScale(-1, 1) : CGAffineTransformIdentity;
        [_marks placeOn:CGRectMake(rtl ? 0 : -width, 0, size.width, size.height)];
    }
}
@end

static CGFloat sliderShare(UISlider *slider) {
    CGFloat range = slider.maximumValue - slider.minimumValue;
    return range > 0 ? (slider.value - slider.minimumValue) / range : 0;
}

static BOOL holdScrubRelease(UISlider *slider) {
    SPTPlayerState *state = SGPlayerState();
    if (slider != sg_scrubSlider || slider.maximumValue <= slider.minimumValue || state.duration <= 0 ||
        ![sg_scrubTrack isEqualToString:SGURIString(state.track.URI)]) return NO;
    holdSeek(slider, state, (NSInteger)(sliderShare(slider) * state.duration * 1000));
    return YES;
}

BOOL SGRPlayerScrubOwns(UIView *output) {
    UISlider *slider = sg_scrubSlider;
    if (!slider && sg_seekSlider && seekHeld()) slider = sg_seekSlider;
    if (!slider || !slider.window) return NO;
    if (output == slider) return YES;
    UIView *unit = timesAround(slider);
    return unit && [output isDescendantOfView:unit];
}

static BOOL reversedRail(UISlider *slider) {
    return thumbCentre(slider, slider.minimumValue) > thumbCentre(slider, slider.maximumValue);
}

static BOOL mountedRail(UISlider *slider, SGRBarRail *rail) {
    UIView *host = rail.host;
    return slider.window && rail.superview == slider && host && objc_getAssociatedObject(host, &kMountedRailKey) == rail &&
        [slider isDescendantOfView:host];
}

static void bindSliderModel(UISlider *slider, SGRBarRail *rail) {
    [NSNotificationCenter.defaultCenter addObserver:rail selector:@selector(themeChanged:) name:SGPageThemeDidChange object:nil];
    NSBundle *app = NSBundle.mainBundle;
    NSString *version = [app objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    NSString *build = [app objectForInfoDictionaryKey:@"CFBundleVersion"];
    NSDictionary *verified = @{@"9.1.90": @"919002269", @"9.2.0": @"920002054",
                               @"9.2.2": @"920202587", @"9.2.4": @"920402656", @"9.2.6": @"920602785"};
    if (!version || ![verified[version] isEqual:build]) return;
    Class cls = NSClassFromString(@"_TtCO17NowPlaying_ECMKit11ProgressBar6Slider");
    if (![slider isKindOfClass:cls]) return;
    Ivar field = class_getInstanceVariable(cls, "model"), next = class_getInstanceVariable(cls, "seekHandler");
    Ivar speed = class_getInstanceVariable(cls, "animationSpeed");
    if (!field || !next || !speed) return;
    ptrdiff_t offset = ivar_getOffset(field);
    ptrdiff_t speedOffset = ivar_getOffset(speed);
    if (speedOffset <= 0 || offset < speedOffset + (ptrdiff_t)sizeof(float) + 1 ||
        ivar_getOffset(next) - offset != sizeof(SGRSliderModel920)) return;
    rail.modelOffset = offset;
    rail.speedOffset = speedOffset;
    SGAddPlayerStateObserver(rail);
    rail.inputGeneration = atomic_load(&sg_seekGeneration);
    rail.appBackground = !controlsActive();
    for (NSString *event in @[UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification, UIApplicationDidBecomeActiveNotification,
                              UISceneDidEnterBackgroundNotification, UISceneWillEnterForegroundNotification, SGRPlayerVisibilityDidChangeNotification, SGRSeekGenerationChanged])
        [NSNotificationCenter.defaultCenter addObserver:rail selector:@selector(tailVisibility:) name:event object:nil];
    __weak SGRBarRail *weak = rail;
    SGRObserveVisibilityForKey(rail, &kMountedRailKey, ^{
        if (weak.tailScrolls && tailAppActive(weak)) [weak bindTailScrolls];
        tailVisibilityChanged(weak);
    });
}

static SGRSliderModel920 receiverModel(UISlider *slider, SGRBarRail *rail) {
    SGRSliderModel920 model;
    memcpy(&model, (const uint8_t *)(__bridge const void *)slider + rail.modelOffset, sizeof(model));
    return model;
}

static NSString *tailPlaybackID(SPTPlayerState *state) {
    if (![state respondsToSelector:NSSelectorFromString(@"playbackId")]) return nil;
    id play = [state valueForKey:@"playbackId"];
    return [play isKindOfClass:NSString.class] ? play : nil;
}

static BOOL sameTailSample(SGRBarRail *rail, SGRSliderModel920 model) {
    SGRSliderModel920 previous = rail.sample;
    return previous.position == model.position && previous.duration == model.duration &&
        previous.animationSpeed == model.animationSpeed && previous.isBuffering == model.isBuffering &&
        !!previous.segments == !!model.segments;
}

static void anchorTail(SGRBarRail *rail, SGRSliderModel920 model) {
    [rail stopTail];
    if (rail.finalSample && (model.isBuffering || !(model.animationSpeed > 0))) rail.paintedScale = 0;
    rail.sample = model;
    rail.sampleRetired = NO;
    rail.sampleTime = tailAppActive(rail) ? SG_MEDIA_CLOCK() : NAN;
    SPTPlayerState *state = SGPlayerState();
    rail.sampleURI = SGURIString(state.track.URI);
    rail.samplePlaybackID = tailPlaybackID(state);
}

static BOOL retireTailSample(SGRBarRail *rail) {
    BOOL repaint = rail.tailLink || rail.finalSample;
    [rail stopTail];
    [rail forgetTailScrolls];
    rail.finalSample = NO;
    rail.sampleRetired = YES;
    rail.modelUpdate = SGRNativeValue;
    return repaint;
}

static BOOL nativeSplitSupersedes(UISlider *slider, SGRBarRail *rail) {
    if (!rail.modelOffset) return NO;
    rail.sample = receiverModel(slider, rail);
    return retireTailSample(rail);
}

static BOOL retireTailAfterSeek(UISlider *slider, SGRBarRail *rail) {
    uint64_t generation = atomic_load(&sg_seekGeneration);
    if (rail.inputGeneration == generation) return NO;
    nativeSplitSupersedes(slider, rail);
    rail.inputGeneration = generation;
    return YES;
}

// A report can retire a receiver sample, never supply its position or authorize the next clock.
static void tailItemReported(SGRBarRail *rail, SPTPlayerState *state) {
    if (rail.modelUpdate == SGRNativeValue) return;
    BOOL active = tailAppActive(rail);
    UISlider *slider = active ? (UISlider *)rail.superview : nil;
    if (active && !mountedRail(slider, rail)) return;
    NSString *uri = SGURIString(state.track.URI), *play = tailPlaybackID(state);
    if ((!uri.length && !play.length) ||
        (uri.length && rail.sampleURI.length && ![uri isEqual:rail.sampleURI]) ||
        (play.length && rail.samplePlaybackID.length && ![play isEqual:rail.samplePlaybackID])) {
        if (retireTailSample(rail) && active && !rail.hidden) placeRestingRail(slider, rail);
    } else {
        if (!rail.sampleURI.length) rail.sampleURI = uri;
        if (!rail.samplePlaybackID.length) rail.samplePlaybackID = play;
    }
}

typedef NS_ENUM(NSUInteger, SGRSplitSource) { SGRNativeSplit, SGRInputSplit, SGRReleaseSplit, SGRModelSplit };
typedef struct { CGFloat share; SGRSplitSource source; NSUInteger revision; } SGRRailSplit;

static BOOL visibleForTail(UISlider *slider, SGRBarRail *rail) {
    return tailAppActive(rail) && !rail.sceneBackground && !rail.hidden && rail.alpha > 0 && mountedRail(slider, rail) &&
        !SGRPlayerLandscapeCovers(slider.window) && !CGRectIsEmpty(SGRVisibleRectInWindow(slider));
}

static void tailVisibilityChanged(SGRBarRail *rail) {
    if (!tailAppActive(rail)) {
        [rail stopTail];
        rail.visibleForTail = NO;
        rail.sampleTime = NAN;
        return;
    }
    UISlider *slider = (UISlider *)rail.superview;
    if (!rail.modelOffset || ![slider isKindOfClass:UISlider.class]) { [rail stopTail]; return; }
    if (retireTailAfterSeek(slider, rail)) {
        if (!rail.hidden && !objc_getAssociatedObject(slider, &kHeldKey) && mountedRail(slider, rail)) placeRestingRail(slider, rail);
        return;
    }
    if (rail.modelUpdate == SGRNativeValue) return;
    BOOL visible = visibleForTail(slider, rail);
    if (rail.visibleForTail == visible) return;
    rail.visibleForTail = visible;
    [rail stopTail];
    rail.sampleTime = NAN;
    if (!rail.hidden && !objc_getAssociatedObject(slider, &kHeldKey) && mountedRail(slider, rail)) placeRestingRail(slider, rail);
}

static SGRRailSplit restingShare(UISlider *slider, SGRBarRail *rail) {
    SGRRailSplit split = {sliderShare(slider), SGRNativeSplit, rail.mount};
    if (objc_getAssociatedObject(slider, &kHeldKey)) split.source = SGRReleaseSplit;
    else if (slider == sg_scrubSlider || (slider == sg_seekSlider && sg_seekHeldUntil > CACurrentMediaTime()))
        split.source = SGRInputSplit;
    else if (rail.modelUpdate == SGRRestingModel && rail.modelOffset && mountedRail(slider, rail)) {
        SGRSliderModel920 model = rail.sample;
        const uint8_t *speed = (const uint8_t *)(__bridge const void *)slider + rail.speedOffset;
        float appliedSpeed;
        memcpy(&appliedSpeed, speed, sizeof(appliedSpeed));
        float maximum = slider.maximumValue, width = slider.frame.size.width;
        BOOL advancing = !model.isBuffering && isfinite(model.animationSpeed) && model.animationSpeed > 0;
        if (model.segments &&
            isfinite(model.position) && model.position >= 0 && isfinite(model.duration) && model.duration > 0 &&
            maximum == (float)model.duration && maximum > 0 && width > 0 &&
            fabsf((float)model.duration - (float)model.position) / maximum * width <= 2 &&
            ((!advancing && rail.finalSample) || (advancing && !speed[sizeof(appliedSpeed)] && appliedSpeed == model.animationSpeed))) {
            if (!rail.tailScrolls) {
                rail.tailScrolls = [NSHashTable weakObjectsHashTable];
                [rail bindTailScrolls];
            }
            if (!visibleForTail(slider, rail)) {
                rail.visibleForTail = NO;
                rail.sampleTime = NAN;
                [rail stopTail];
                return split;
            }
            rail.visibleForTail = YES;
            if (!isfinite(rail.sampleTime)) rail.sampleTime = SG_MEDIA_CLOCK();
            double elapsed = MAX(0., SG_MEDIA_CLOCK() - rail.sampleTime);
            double position = model.position + (advancing ? elapsed * model.animationSpeed : 0.);
            split.share = MIN(position, model.duration) / model.duration;
            split.source = SGRModelSplit;
            rail.finalSample = YES;
            if (advancing && position < model.duration) {
                if (!rail.tailLink) {
                    rail.tailLink = [CADisplayLink displayLinkWithTarget:rail selector:@selector(tailFrame:)];
                    [rail.tailLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
                }
                return split;
            }
        }
    }
    [rail stopTail];
    if (split.source != SGRModelSplit) [rail forgetTailScrolls];
    if (split.source != SGRModelSplit && rail.modelUpdate != SGRApplyingModel) rail.finalSample = NO;
    return split;
}

static void shapeRestingRail(SGRBarRail *rail, CGSize size, BOOL wave) {
    if (size.width < 4 || size.height < 1) return;
    if (rail.layer.mask && CGSizeEqualToSize(rail.layer.mask.bounds.size, size)) return;
    CAShapeLayer *mask = [CAShapeLayer layer];
    mask.frame = (CGRect){CGPointZero, size};
    UIBezierPath *path = [UIBezierPath bezierPath];
    NSInteger count = MAX(1, lround(size.width / (wave ? 23 : 14)));
    CGFloat step = size.width / count, mid = size.height/2;
    if (wave) {
        mask.lineWidth = 4;
        mask.strokeColor = UIColor.blackColor.CGColor;
        mask.fillColor = nil;
        [path moveToPoint:CGPointMake(0, mid)];
        for (NSInteger i = 0; i < count; ++i) {
            CGFloat y = mid + (i % 2 ? 1 : -1) * (mid - 2) * 4/3;
            [path addCurveToPoint:CGPointMake((i+1)*step, mid)
                     controlPoint1:CGPointMake((i+0.36)*step, y) controlPoint2:CGPointMake((i+0.64)*step, y)];
        }
    } else {
        for (NSInteger i = 0; i < count; ++i)
            [path appendPath:[UIBezierPath bezierPathWithRect:CGRectMake(i*step + 1, 0, step - 2, size.height)]];
    }
    mask.path = path.CGPath;
    rail.layer.mask = mask;
}

static void placeRestingRail(UISlider *slider, SGRBarRail *rail) {
    if (rail.modelOffset && !tailAppActive(rail)) return;
    if (rail.modelOffset) retireTailAfterSeek(slider, rail);
    if (rail.modelUpdate == SGRApplyingModel) return;
    CGRect track = [slider trackRectForBounds:slider.bounds];
    BOOL wave = SGCurrentVisualMode() == SGModeBubbles;
    BOOL pixelated = SGCurrentVisualMode() == SGModePixelCity;
    if ((wave || pixelated) && track.size.width >= 4 && track.size.height > 0) {
        CGFloat height = wave ? 14 : 10;
        track.origin.y = CGRectGetMidY(track) - height/2;
        track.size.height = height;
    }
    SGRRailSplit split = restingShare(slider, rail);
    CGFloat share = split.share, scale = slider.window.screen.scale;
    BOOL rtl = reversedRail(slider);
    long pixel = lround((CGRectGetMinX(track) + track.size.width * (rtl ? 1 - share : share)) * scale);
    NSInteger end = share == 0 ? -1 : share == 1 ? 1 : 0;
    if (scale > 0 && rail.paintedScale == scale && rail.paintedPixel == pixel && rail.paintedRTL == rtl &&
        rail.paintedRevision == split.revision && rail.paintedSource == split.source &&
        rail.paintedEnd == end && CGRectEqualToRect(track, rail.frame)) return;
    rail.paintedRevision = split.revision;
    rail.paintedSource = split.source;
    rail.paintedScale = scale;
    rail.paintedPixel = pixel;
    rail.paintedRTL = rtl;
    rail.paintedEnd = end;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    rail.frame = track;
    rail.layer.cornerRadius = wave || pixelated ? 0 : track.size.height / 2;
    if (wave || pixelated) shapeRestingRail(rail, track.size, wave);
    [rail split:share reversed:rtl size:track.size];
    [CATransaction commit];
}

static void invalidateRailMount(SGRBarRail *rail) {
    SGTransitionGlowRemove((UISlider *)rail.superview);
    [rail stopTail];
    [rail forgetTailScrolls];
    rail.visibleForTail = NO;
    rail.sampleTime = NAN;
    rail.finalSample = NO;
    rail.sampleRetired = NO;
    rail.inputGeneration = atomic_load(&sg_seekGeneration);
    rail.mount++;
    rail.pending = NO;
    rail.modelUpdate = SGRNativeValue;
    rail.paintedScale = 0;
}

static void scheduleRestingRail(UISlider *slider) {
    SGRBarRail *rail = objc_getAssociatedObject(slider, &kBarKey);
    if (!rail.modelOffset || !mountedRail(slider, rail)) return;
    if (retireTailAfterSeek(slider, rail)) {
        if (!rail.hidden) placeRestingRail(slider, rail);
        return;
    }
    SGRSliderModel920 model = receiverModel(slider, rail);
    if (rail.sampleRetired && sameTailSample(rail, model)) return;
    if (rail.modelUpdate == SGRNativeValue || !isfinite(rail.sampleTime) || !sameTailSample(rail, model))
        anchorTail(rail, model);
    else [rail stopTail];
    rail.modelUpdate = SGRApplyingModel;
    if (rail.pending) return;
    NSUInteger mount = rail.mount;
    rail.pending = YES;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (rail.mount != mount) return;
        rail.pending = NO;
        if (rail.modelUpdate == SGRApplyingModel) rail.modelUpdate = SGRRestingModel;
        if (!tailAppActive(rail)) { rail.sampleTime = NAN; return; }
        if (!rail.hidden && objc_getAssociatedObject(slider, &kBarKey) == rail && mountedRail(slider, rail))
            placeRestingRail(slider, rail);
    });
}

// Only the held/releasing rail escapes the slider's highlighted opacity.
@interface SGRHeldBar : UIView
@property (nonatomic, strong) SGRBarRail *rail;
@property (nonatomic, strong) NSHashTable<UIImageView *> *tracks;
@property (nonatomic) CGFloat restHeight, heldHeight;
// The middle of the rail from the middle of the slider's bounds, kept from when it was made.
@property (nonatomic) CGFloat middle;
// The volume row's (PlayerVolume.m), whose fill at rest is its own, brighter one.
@property (nonatomic) BOOL volume;
// A finger holds it; NO from the moment it lets go, while the rail shrinks back.
@property (nonatomic) BOOL held;
@property (nonatomic) NSUInteger generation;
@end
@implementation SGRHeldBar
@end

// The top, in the bar's superview, of the rail `height` tall about the place kept when it was made. Core Animation
// draws a rounded layer's straight edges on whole device pixels (a half pixel goes up) and its round ends where
// they fall: grown 2.5pt a side from a track on whole pixels, the held rail stood half a pixel off at 3x, its round
// ends below its top edge, cut flat there, and above its bottom one. So its top goes where that edge is drawn.
static CGFloat heldRailTop(UISlider *slider, SGRHeldBar *bar, CGFloat height) {
    UIView *parent = bar.superview;
    CGFloat top = [slider convertPoint:CGPointMake(0, CGRectGetMidY(slider.bounds) + bar.middle - height / 2) toView:parent].y;
    CGFloat scale = parent.traitCollection.displayScale;
    if (!(scale > 0) || !parent.window) return top;
    CGFloat drawn = [parent convertPoint:CGPointMake(0, top) toView:nil].y;
    return top + ceil(drawn * scale - 0.5) / scale - drawn;
}

static CGRect heldRailFrame(UISlider *slider, SGRHeldBar *bar, CGFloat height) {
    return CGRectMake(0, heldRailTop(slider, bar, height) - CGRectGetMinY(bar.frame), bar.bounds.size.width, height);
}

static void updateHeldBar(UISlider *slider) {
    SGRHeldBar *bar = objc_getAssociatedObject(slider, &kHeldKey);
    // A slider MPVolumeView has just let go, before the row's layout drops its rail: nothing to place it against.
    if (!bar || !slider.superview) return;
    CGRect bounds = slider.bounds, rect = [slider trackRectForBounds:bounds];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    // Across, the track's ends; up and down, the place kept when the rail was made, whatever the track's is now.
    rect = [slider convertRect:rect toView:slider.superview];
    bar.frame = CGRectMake(rect.origin.x, heldRailTop(slider, bar, bar.heldHeight), rect.size.width, bar.heldHeight);
    [bar.rail split:sliderShare(slider) reversed:reversedRail(slider) size:bar.bounds.size];
    [CATransaction commit];
}

static void hideTrackImages(UISlider *slider, SGRHeldBar *bar) {
    UIImage *min = slider.currentMinimumTrackImage, *max = slider.currentMaximumTrackImage;
    SGForEachView(slider, ^(UIView *v) {
        if (![v isKindOfClass:UIImageView.class] || v.hidden) return;
        UIImageView *image = (UIImageView *)v;
        // UIKit clips each full-width track in a separate container on iOS 26/27. Match the
        // assigned image as well for sliders that fit it directly into the played segment.
        if (!(image.image && (image.image == min || image.image == max)) &&
            !(v.superview.clipsToBounds && [v.superview.superview isKindOfClass:NSClassFromString(@"_UISlideriOSVisualElement")])) return;
        [bar.tracks addObject:image];
        image.hidden = YES;
    });
}

static void removeHeldBar(UISlider *slider) {
    SGRHeldBar *bar = objc_getAssociatedObject(slider, &kHeldKey);
    if (!bar) return;
    for (UIImageView *image in bar.tracks) image.hidden = NO;
    SGRBarRail *rest = objc_getAssociatedObject(slider, &kBarKey);
    if (rest) {
        nativeSplitSupersedes(slider, rest);
        placeRestingRail(slider, rest);
        rest.hidden = NO;
    }
    [bar removeFromSuperview];
    objc_setAssociatedObject(slider, &kHeldKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (rest && sg_mixProgress) colorBar(slider);
}

// The rail's fill in `color`: opaque in its hue, at its alpha through the layer's opacity, which animates with the rail.
static void paintHeldFill(SGRHeldBar *bar, UIColor *color) {
    bar.rail.fill.backgroundColor = [color colorWithAlphaComponent:1].CGColor;
    bar.rail.fill.opacity = CGColorGetAlpha(color.CGColor);
}

static void setHeldBar(UISlider *slider, BOOL on, BOOL volume) {
    SGRHeldBar *bar = objc_getAssociatedObject(slider, &kHeldKey);
    if (!bar) {
        if (!on || !slider.superview) return;
        bar = [SGRHeldBar new];
        bar.userInteractionEnabled = NO;
        bar.accessibilityElementsHidden = YES;
        bar.volume = volume;
        bar.restHeight = [slider maximumTrackImageForState:UIControlStateNormal].size.height ?: SGRPlayerBarHeight;
        bar.heldHeight = volume ? SGRPlayerBarDragHeight(bar.restHeight) : sg_scrubHeight;
        bar.middle = CGRectGetMidY([slider trackRectForBounds:slider.bounds]) - CGRectGetMidY(slider.bounds);
        bar.rail = [SGRBarRail new];
        if (!volume) [bar.rail markChoruses];
        bar.rail.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        [bar addSubview:bar.rail];
        bar.rail.remaining.backgroundColor = SGRPlayerBarTrackOver(slider).CGColor;
        [slider.superview insertSubview:bar aboveSubview:slider];
        objc_setAssociatedObject(slider, &kHeldKey, bar, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        updateHeldBar(slider);
        bar.rail.frame = heldRailFrame(slider, bar, bar.restHeight);
        bar.rail.layer.cornerRadius = bar.restHeight/2;
        paintHeldFill(bar, SGRPlayerBarFillOver(slider, NO, volume));
        if (volume) {
            bar.tracks = [NSHashTable weakObjectsHashTable];
            hideTrackImages(slider, bar);
        } else {
            SGRBarRail *rest = objc_getAssociatedObject(slider, &kBarKey);
            SGTransitionGlowRemove(slider);
            rest.hidden = YES;
        }
    } else if (!volume) {
        updateHeldBar(slider);
    }
    NSUInteger generation = ++bar.generation;
    bar.held = on;
    void (^geometry)(void) = ^{
        CGFloat height = on ? bar.heldHeight : bar.restHeight;
        bar.rail.frame = heldRailFrame(slider, bar, height);
        bar.rail.layer.cornerRadius = height/2;
        paintHeldFill(bar, SGRPlayerBarFillOver(slider, on, bar.volume));
    };
    SGRAnimateLayout(bar, ^{
        // The transition snapshots the rail. Don't also interpolate its bounds during the dissolve.
        if (SGRReduceMotion()) {
            [UIView performWithoutAnimation:^{
                [CATransaction begin];
                [CATransaction setDisableActions:YES];
                geometry();
                [CATransaction commit];
            }];
        } else {
            geometry();
        }
    }, ^(BOOL finished) {
        if (!on && generation == bar.generation && bar == objc_getAssociatedObject(slider, &kHeldKey))
            removeHeldBar(slider);
    });
}

// The volume row's sliders (PlayerVolume.m) held the same way: a drag of either draws this rail over it rather than
// taller track images, which UIKit lays out in containers of their own: a container clipped its image while the two
// grew at different paces, and the round ends came out cut flat (issue #82).
void SGRPlayerHoldVolumeBar(UISlider *slider, BOOL held) {
    setHeldBar(slider, held, YES);
}

void SGRPlayerHeldVolumeBarMoved(UISlider *slider) {
    SGRHeldBar *bar = objc_getAssociatedObject(slider, &kHeldKey);
    if (!bar) return;
    bar.hidden = slider.hidden;
    updateHeldBar(slider);
    hideTrackImages(slider, bar);
}

void SGRPlayerDropVolumeBar(UISlider *slider) {
    removeHeldBar(slider);
}

// The row drew its tracks again in the backdrop's new colors while a rail is over them: the rail takes the colors (the
// fill only while held; letting go animates it to the rest fill), and the slider's new track images, laid out now, give
// way to it rather than show through around it.
void SGRPlayerRepaintHeldVolumeBar(UISlider *slider) {
    SGRHeldBar *bar = objc_getAssociatedObject(slider, &kHeldKey);
    if (!bar) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    bar.rail.remaining.backgroundColor = SGRPlayerBarTrackOver(slider).CGColor;
    if (bar.held) paintHeldFill(bar, SGRPlayerBarFillOver(slider, YES, bar.volume));
    [CATransaction commit];
    [slider layoutIfNeeded];
    SGRPlayerHeldVolumeBarMoved(slider);
}

static void colorBar(UISlider *slider) {
    SGRBarRail *rail = objc_getAssociatedObject(slider, &kBarKey);
    if (!rail) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    SGVisualMode mode = SGCurrentVisualMode();
    UIColor *ink = SGRPlayerBarFillOver(slider, mode != SGModeNormal && mode != SGModeBubbles, NO);
    rail.fill.backgroundColor = ink.CGColor;
    rail.remaining.backgroundColor = SGRPlayerBarTrackOver(slider).CGColor;
    if (sg_mixProgress && !rail.hidden && mountedRail(slider, rail))
        SGTransitionGlowPlace(slider, rail, SGRThemeEnabled() ? SGRPlayerBarFill(YES) : ink);
    [CATransaction commit];
}

static void brightenTimes(UIView *unit, BOOL on, BOOL animated) {
    brighten(SGRFindByIdentifier(unit, @"now-playing-time-take-label-internal", &kScrubTakeLabelKey), on, animated);
    brighten(SGRFindByIdentifier(unit, @"now-playing-time-remaning-label-internal", &kScrubRemainingLabelKey), on, animated);
}

static void scrubLook(UISlider *slider, BOOL on) {
    if (on) {
        if (sg_scrubSlider && sg_scrubSlider != slider) scrubLook(sg_scrubSlider, NO);
        sg_scrubSlider = slider;
    } else {
        if (sg_scrubSlider != slider) return;
        sg_scrubSlider = nil;
    }
    if (!on || objc_getAssociatedObject(slider, &kBarKey)) setHeldBar(slider, on, NO);
    invalidateColor(slider);
    SGRAnimateLayout(slider, ^{
        [slider setNeedsLayout];
        [slider layoutIfNeeded];
    }, nil);
    colorBar(slider);
    UIView *unit = timesAround(slider);
    if (!unit) return;
    brightenTimes(unit, on, YES);
    UIView *take = SGRFindByIdentifier(unit, @"now-playing-time-take-label", &kScrubTakeKey);
    UIView *remaining = SGRFindByIdentifier(unit, @"now-playing-time-remaning-label", &kScrubRemainingKey);
    UIView *segmentTitle = SGRFindByIdentifier(unit, @"now-playing-segment-title-label", &kScrubSegmentTitleKey);
    UIView *host = unit;
    for (UIView *v = unit; v; v = v.superview) {
        if (objc_getAssociatedObject(v, &kDurationHostKey)) { host = v; break; }
    }
    CGAffineTransform drop = timesDrop(host);
    BOOL takeNeeds = take && !CGAffineTransformEqualToTransform(take.transform, drop);
    BOOL remainingNeeds = remaining && !CGAffineTransformEqualToTransform(remaining.transform, drop);
    BOOL segmentNeeds = segmentTitle && !CGAffineTransformEqualToTransform(segmentTitle.transform, drop);
    if (takeNeeds || remainingNeeds || segmentNeeds) {
        if (!deferLayout(host)) {
            SGRAnimate(SGRMotionPress, ^{
                if (takeNeeds) take.transform = drop;
                if (remainingNeeds) remaining.transform = drop;
                if (segmentNeeds) segmentTitle.transform = drop;
            }, nil);
        }
    }
    static dispatch_once_t once;
    dispatch_once(&once, ^{ SGLog(@"redesign player: a scrub thickens the bar, times %@", take ? @"brightened and lowered" : @"not found"); });
}

// Spotify writes the times as the thumb moves, which can bring its own color back.
static void keepScrubLook(UIView *host) {
    UISlider *slider = sg_scrubSlider;
    if (!slider || (host && ![slider isDescendantOfView:host])) return;
    UIView *unit = timesAround(slider);
    if (unit) brightenTimes(unit, YES, NO);
}

// Spotify sets its progress bars on every frame it plays, the player's and the bar's over the tabs alike. A bar
// moves a pixel in about a fifth of a second, so nearly all of those set a place that draws the same pixels, and
// each one still lays the slider out and commits, which redraws the glass around it at the display's rate for as
// long as music plays. A set that lands on the pixel the bar is drawn at is dropped; the next pixel is taken.
@interface SGRBarStep : NSObject {
@public
    float minimum, maximum;
    CGFloat width, scale;
}
@end
@implementation SGRBarStep
@end

static BOOL sameBarPixel(UISlider *slider, float value) {
    CGFloat width = slider.bounds.size.width;
    float minimum = slider.minimumValue, maximum = slider.maximumValue;
    CGFloat scale = slider.window.screen.scale;
    SGRBarStep *step = objc_getAssociatedObject(slider, &kStepKey);
    if (!(scale > 0 && width > 0 && maximum > minimum && isfinite(value))) {
        if (step) step->width = 0;
        return NO;
    }
    if (step && step->width == width && step->scale == scale && step->minimum == minimum && step->maximum == maximum) {
        // Compare with the actual control, not a cached request: UIKit can move it during a scrub.
        double drawn = slider.value;
        if (value <= minimum || value >= maximum) return drawn == value;
        double pixels = width * scale / ((double)maximum - minimum);
        return lround((drawn - minimum) * pixels) == lround(((double)value - minimum) * pixels);
    }
    if (!step) {
        step = [SGRBarStep new];
        objc_setAssociatedObject(slider, &kStepKey, step, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    step->scale = scale;
    step->minimum = minimum;
    step->maximum = maximum;
    step->width = width;
    return NO;
}

// The state getters resolve fallbacks. Only setters tell us which non-normal states Spotify actually configured.
static UIImage *progressTrackImage(UISlider *slider, UIImage *image, UIControlState state, const void *key) {
    if (objc_getAssociatedObject(slider, &kBarKey))
        return [image imageWithTintColor:UIColor.clearColor renderingMode:UIImageRenderingModeAlwaysOriginal];
    if (state != UIControlStateNormal) {
        NSMutableIndexSet *states = objc_getAssociatedObject(slider, key);
        if (image) {
            if (!states) {
                states = [NSMutableIndexSet indexSet];
                objc_setAssociatedObject(slider, key, states, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            [states addIndex:state];
        } else {
            [states removeIndex:state];
        }
    }
    return image;
}

static void silenceConfiguredTrack(UISlider *slider, BOOL minimum) {
    const void *key = minimum ? &kMinimumStatesKey : &kMaximumStatesKey;
    NSMutableIndexSet *states = objc_getAssociatedObject(slider, key) ?: [NSMutableIndexSet indexSet];
    [states addIndex:UIControlStateNormal];
    [states enumerateIndexesUsingBlock:^(NSUInteger state, BOOL *stop) {
        if (minimum) [slider setMinimumTrackImage:[slider minimumTrackImageForState:state] forState:state];
        else [slider setMaximumTrackImage:[slider maximumTrackImageForState:state] forState:state];
    }];
    objc_setAssociatedObject(slider, key, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

// The mini player's slider in Spotify's duration slot (NowPlayingBar.x), drawn by UIKit with no thumb shown.
static BOOL miniBarSlider(UIView *slider) {
    for (UIView *v = slider.superview; v; v = v.superview) {
        if ([v.accessibilityIdentifier isEqualToString:@"now-playing-bar-duration"]) return YES;
    }
    return NO;
}

%hook _TtCO17NowPlaying_ECMKit11ProgressBar6Slider
- (void)setValue:(float)value {
    UISlider *slider = (UISlider *)self;
    if (SGRWritingProgress && SGRPlayerScrubOwns(slider)) return;
    SGRBarRail *rail = objc_getAssociatedObject(self, &kBarKey);
    BOOL repaint = nativeSplitSupersedes(slider, rail);
    %orig;
    if (repaint && !rail.hidden && mountedRail(slider, rail)) placeRestingRail(slider, rail);
}
- (void)setMaximumValue:(float)value {
    scheduleRestingRail((UISlider *)self);
    %orig;
}
- (void)setMinimumTrackImage:(UIImage *)image forState:(UIControlState)state {
    %orig(progressTrackImage((UISlider *)self, image, state, &kMinimumStatesKey), state);
    if (!image && state == UIControlStateNormal && objc_getAssociatedObject(self, &kBarKey))
        ((UISlider *)self).minimumTrackTintColor = UIColor.clearColor;
}
- (void)setMaximumTrackImage:(UIImage *)image forState:(UIControlState)state {
    %orig(progressTrackImage((UISlider *)self, image, state, &kMaximumStatesKey), state);
    if (!image && state == UIControlStateNormal && objc_getAssociatedObject(self, &kBarKey))
        ((UISlider *)self).maximumTrackTintColor = UIColor.clearColor;
}
- (void)setMinimumTrackTintColor:(UIColor *)color {
    if (objc_getAssociatedObject(self, &kBarKey)) color = UIColor.clearColor;
    %orig;
}
- (void)setMaximumTrackTintColor:(UIColor *)color {
    if (objc_getAssociatedObject(self, &kBarKey)) color = UIColor.clearColor;
    %orig;
}
- (void)setAccessibilityIdentifier:(NSString *)identifier {
    %orig;
    SGRSliderLayout *layout = objc_getAssociatedObject(self, &kLayoutKey);
    if (layout) layout->idleRevision = layout->mixRevision = 0;
}
- (void)setValue:(float)value animated:(BOOL)animated {
    if (SGRWritingProgress) {
        SGRProgressSliderWrote((UISlider *)self);
        if (SGRPlayerScrubOwns((UISlider *)self)) return;
    }
    SGRBarRail *rail = objc_getAssociatedObject(self, &kBarKey);
    BOOL repaint = nativeSplitSupersedes((UISlider *)self, rail);
    UISlider *slider = (UISlider *)self;
    if (animated || slider.isTracking) {
        SGRBarStep *step = objc_getAssociatedObject(slider, &kStepKey);
        if (step) step->width = 0;
    } else if (sameBarPixel(slider, value)) {
        if (repaint && !rail.hidden && mountedRail(slider, rail)) placeRestingRail(slider, rail);
        return;
    }
    %orig;
    if (repaint && !rail.hidden && mountedRail(slider, rail)) placeRestingRail(slider, rail);
    if (objc_getAssociatedObject(slider, &kBarKey)) [slider setNeedsLayout];
}

- (BOOL)isTracking {
    return ((UISlider *)self == sg_seekSlider && seekHeld()) || %orig;
}

- (CGRect)thumbRectForBounds:(CGRect)bounds trackRect:(CGRect)track value:(float)value {
    CGRect thumb = %orig;
    UISlider *slider = (UISlider *)self;
    BOOL rail = !thumb.size.width && objc_getAssociatedObject(slider, &kBarKey);
    if (!rail && !miniBarSlider(slider)) return thumb;
    float minimum = slider.minimumValue, maximum = slider.maximumValue;
    if (maximum <= minimum) return thumb;
    // The 9.2.0 rail images span x=3..343 on a 346pt slider: UIKit's track, not the 5..341 thumb travel. UIKit ends
    // the mini player's fill at the thumb's middle, 2pt short of the track's end with the whole song played.
    CGRect start = %orig(bounds, track, minimum);
    CGFloat share = MIN(1, MAX(0, (value - minimum) / (maximum - minimum)));
    if (CGRectGetMidX(start) > CGRectGetMidX(track)) share = 1 - share;
    thumb.origin.x = CGRectGetMinX(track) + share * track.size.width - thumb.size.width / 2;
    return thumb;
}

- (CGRect)trackRectForBounds:(CGRect)bounds {
    CGRect track = %orig;
    if ((UISlider *)self != sg_scrubSlider || track.size.height <= 0) return track;
    CGFloat height = sg_scrubHeight;
    return CGRectMake(track.origin.x, CGRectGetMidY(bounds) + sg_scrubMiddle - height / 2, track.size.width, height);
}

// PlayerScroll.x and Shared/Haptics/ControlHaptics.x hook the same tracking; all call through.
- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    SGRSeekTapForget();
    UISlider *slider = (UISlider *)self;
    // Spotify can select a taller image on touch down. Grow from the normal track, not from that image.
    CGRect bounds = slider.bounds, track = [slider trackRectForBounds:bounds];
    CGFloat rest = [slider maximumTrackImageForState:UIControlStateNormal].size.height ?: track.size.height;
    BOOL tracking = %orig;
    if (tracking) {
        sg_scrubTrack = [SGURIString(SGPlayerState().track.URI) copy];
        sg_scrubHeight = SGRPlayerBarDragHeight(rest);
        sg_scrubMiddle = CGRectGetMidY(track) - CGRectGetMidY(bounds);
        SGRProgressRailChanged(slider, YES);
        scrubLook(slider, YES);
    }
    return tracking;
}

- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    BOOL tracking = %orig;
    if ((UISlider *)self == sg_scrubSlider) {
        updateHeldBar((UISlider *)self);
        keepScrubLook(nil);
    }
    return tracking;
}

- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    objc_setAssociatedObject(self, &kStepKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UISlider *slider = (UISlider *)self;
    BOOL sending = sg_sendingSeekEvents;
    if (holdScrubRelease(slider)) sg_sendingSeekEvents = YES;
    %orig;
    sg_sendingSeekEvents = sending;
    scrubLook(slider, NO);
    SGRProgressRailChanged(slider, slider == sg_seekSlider && seekHeld());
}

- (void)cancelTrackingWithEvent:(UIEvent *)event {
    objc_setAssociatedObject(self, &kStepKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    %orig;
    scrubLook((UISlider *)self, NO);
    SGRProgressRailChanged((UISlider *)self, NO);
}

- (void)didMoveToWindow {
    %orig;
    SGRBarRail *rail = objc_getAssociatedObject(self, &kBarKey);
    invalidateRailMount(rail);
    if (mountedRail((UISlider *)self, rail)) placeRestingRail((UISlider *)self, rail);
    SGRProgressOutputMounted((UIView *)self);
    objc_setAssociatedObject(self, &kStepKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!((UIView *)self).window) {
        scrubLook((UISlider *)self, NO);
        removeHeldBar((UISlider *)self);
    }
}

- (void)willMoveToSuperview:(UIView *)parent {
    if (parent != ((UISlider *)self).superview) {
        invalidateRailMount(objc_getAssociatedObject(self, &kBarKey));
        scrubLook((UISlider *)self, NO);
        removeHeldBar((UISlider *)self);
    }
    %orig;
}

// The player's bar in its translucent colors, before it lays its tracks out; AutoMix's transition bands behind the knob
// (PlayerMix.x), on the player's own bar only.
- (void)layoutSubviews {
    UISlider *slider = (UISlider *)self;
    SGRSliderLayout *layout = objc_getAssociatedObject(self, &kLayoutKey);
    if (!layout) {
        layout = [SGRSliderLayout new];
        objc_setAssociatedObject(self, &kLayoutKey, layout, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (layout->idleRevision != sg_mixRevision) {
        BOOL contrast = SGRIncreaseContrast();
        if (!layout->colored || layout->contrast != contrast) {
            colorBar(slider);
            layout->contrast = contrast;
            layout->colored = YES;
        }
    }
    %orig;
    SGRProgressRailChanged(slider, slider.isTracking || slider == sg_scrubSlider);
    SGRBarRail *rest = objc_getAssociatedObject(slider, &kBarKey);
    if (rest && !rest.hidden) placeRestingRail(slider, rest);
    // At rest neither track color nor a disabled band depends on the value
    // or bounds. UIKit and the tracker still get every layout, including resizes.
    if (layout->idleRevision == sg_mixRevision) return;
    // Register once even when off. When enabled the band's owner also reads its
    // private transition generation, which can change without the slider moving.
    if (sg_mixProgress || layout->mixRevision != sg_mixRevision) {
        if ([slider.accessibilityIdentifier isEqualToString:kSliderID])
            SGRPlayerMixSliderLaidOut(slider, objc_getAssociatedObject(slider, &kBarKey) != nil);
        layout->mixRevision = sg_mixRevision;
    }
    SGRHeldBar *bar = objc_getAssociatedObject(slider, &kHeldKey);
    if (rest && !bar && sg_mixProgress && mountedRail(slider, rest))
        SGTransitionGlowPlace(slider, rest, SGRThemeEnabled() ? SGRPlayerBarFill(YES) : [UIColor colorWithCGColor:rest.fill.backgroundColor]);
    if (bar) {
        updateHeldBar(slider);
    } else if (layout->colored && !sg_mixProgress) {
        layout->idleRevision = sg_mixRevision;
    }
}
%end

// The ordinary player's duration unit and the AI DJ's (DJMDurationElementsUnit) hold the same progress bar and times.


// The badge's text, glyph and fill inked as the times are (SGRBackdropInk.h): each stands the same step above the
// backdrop whatever it is. Measured beside the Music app over a 184 of 255 gray, its box stood at 203 to 205 (+19) where
// a fixed 17/255 fill stood at 189 (+5) and the box all but vanished. Taken again at each new reading of the backdrop.
static const CGFloat kBadgeLightInk = 0.6;
static void inkBadge(UIView *host) {
    if (deferLayout(host)) return;
    UIView *badge = SGAudioQualityShownBadge(host);
    if (!badge) return;
    // In the backdrop's hue (SGRBackdropInk.h), as the Music app's badge is over a colored cover.
    BOOL plusL = YES;
    UIColor *ink = SGRInkFor(badge, SGAudioQualityStandardInk(), kBadgeLightInk, &plusL);
    UIColor *fill = SGRThemeEnabled() ? SGRThemeForPage(@"player").card : SGRInkFor(badge, SGAudioQualityStandardFill(), 0, &plusL);
    SGAudioQualitySetRedesignedInk(host, ink, fill, plusL);
    SGAudioQualitySetRedesignedBackdrop(host, SGRBackdropLightnessBehind(badge));
}

// The badge placed between the times and inked for what is behind it.
static char kBadgeInkKey;
static void placeBadge(UIView *host) {
    SGAudioQualityPlaceRedesignedBadge(host, kTimesDrop);
    UILabel *taken = (UILabel *)SGRFindByIdentifier(host, @"now-playing-time-take-label-internal", &kTakeKey);
    UILabel *remaining = (UILabel *)SGRFindByIdentifier(host, @"now-playing-time-remaning-label-internal", &kRemainingKey);
    SGRChorusPlaceBetween(host, [taken isKindOfClass:UILabel.class] ? taken : nil,
                          [remaining isKindOfClass:UILabel.class] ? remaining : nil, SGAudioQualityShownBadge(host), kTimesDrop);
    inkBadge(host);
    if (objc_getAssociatedObject(host, &kBadgeInkKey)) return;
    objc_setAssociatedObject(host, &kBadgeInkKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIView *weak = host;
    SGRBackdropInkObserve(host, ^{ if (weak) inkBadge(weak); });
}

static UIView *ownedSliderIn(UIView *host, NSString *identifier, const void *key) {
    UIView *slider = SGRFindByIdentifier(host, identifier, key);
    UIView *owner = slider.superview;
    while (owner && !objc_getAssociatedObject(owner, &kDurationHostKey)) owner = owner.superview;
    return owner == host ? slider : nil;
}

static BOOL sliderBranchVisibleInHost(UIView *view, UIView *host) {
    if (!view) return NO;
    for (UIView *v = view; v && v != host; v = v.superview) {
        if (v.hidden || v.alpha <= 0.01) return NO;
    }
    return [view isDescendantOfView:host];
}

static void durationLaidOut(UIViewController *unit) {
    UIView *host = unit.viewIfLoaded;
    if (!host || deferLayout(host)) return;
    if (!objc_getAssociatedObject(host, &kDurationHostKey)) objc_setAssociatedObject(host, &kDurationHostKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // The bar's element, its times at its edges, inset to the player's margin.
    UIView *bar = ownedSliderIn(host, kSliderID, &kSliderKey);
    BOOL barBranchVisible = sliderBranchVisibleInHost(bar, host);
    UIView *chapter = ownedSliderIn(host, kChapterSliderID, &kChapterSliderKey);
    BOOL chapterBranchVisible = sliderBranchVisibleInHost(chapter, host);
    UIView *rhythmSlider = (barBranchVisible && bar.bounds.size.height >= 1) ? bar : nil;
    if (!rhythmSlider && chapterBranchVisible && chapter.bounds.size.height >= 1) rhythmSlider = chapter;
    if (!rhythmSlider) rhythmSlider = barBranchVisible ? bar : (chapterBranchVisible ? chapter : nil);
    SGRPlayerNoteRhythmLeaf(host, SGRRhythmSlider, rhythmSlider);
    // The bar the player shows (the mini player's has the same identifier and no times), drawn translucent.
    // Ignore host.alpha (lyrics fadeControls) so a fading duration unit keeps its standard rail mounted.
    UIView *railBar = (chapterBranchVisible && !barBranchVisible) ? nil : (barBranchVisible ? bar : nil);
    if ([railBar isKindOfClass:UISlider.class] && !objc_getAssociatedObject(railBar, &kBarKey)) {
        UISlider *slider = (UISlider *)railBar;
        SGRBarRail *rail = [SGRBarRail new];
        [rail markChoruses];
        bindSliderModel(slider, rail);
        objc_setAssociatedObject(slider, &kBarKey, rail, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        SGRPlayerInsertRestingRail(slider, rail);
        silenceConfiguredTrack(slider, YES);
        silenceConfiguredTrack(slider, NO);
        __weak UISlider *weak = slider;
        SGRBackdropInkObserve(slider, ^{ colorBar(weak); });
        invalidateColor(slider);
        [railBar setNeedsLayout];
    }
    SGRBarRail *rest = objc_getAssociatedObject(railBar, &kBarKey);
    SGRBarRail *previous = objc_getAssociatedObject(host, &kMountedRailKey);
    if (previous != rest || (rest && rest.host != host)) {
        if (previous.host == host) {
            invalidateRailMount(previous);
            previous.host = nil;
        }
        invalidateRailMount(rest);
        rest.host = host;
        objc_setAssociatedObject(host, &kMountedRailKey, rest, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (rest) placeRestingRail((UISlider *)railBar, rest);
    }
    UIView *marginBar = railBar;
    while (marginBar && marginBar.superview != host) marginBar = marginBar.superview;
    if (marginBar) SGRPlayerHoldMargin(marginBar, 0);
    watchSlider(host);
    UILabel *taken = monospaced(host, @"now-playing-time-take-label-internal", &kTakeKey);
    monospaced(host, @"now-playing-time-remaning-label-internal", &kRemainingKey);
    keepScrubLook(host);
    // The times (and a podcast chapter title between them) lowered, by a scrub's step more while one goes on here.
    placeBadge(host);
    CGAffineTransform drop = timesDrop(host);
    for (UIView *time in @[SGRFindByIdentifier(host, @"now-playing-time-take-label", &kTakeTimeKey) ?: NSNull.null,
                           SGRFindByIdentifier(host, @"now-playing-time-remaning-label", &kRemainingTimeKey) ?: NSNull.null,
                           SGRFindByIdentifier(host, @"now-playing-segment-title-label", &kSegmentTitleKey) ?: NSNull.null]) {
        if ([time isKindOfClass:UIView.class] && !CGAffineTransformEqualToTransform(time.transform, drop)) time.transform = drop;
    }
    // Whether Spotify's font has digits of one width shows in the descriptor's feature settings.
    if (!taken) return;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ SGLog(@"redesign player: monospaced times in %@ %.0fpt, features %@", taken.font.fontName, taken.font.pointSize, taken.font.fontDescriptor.fontAttributes[UIFontDescriptorFeatureSettingsAttribute]); });
}

%hook _TtC20NowPlaying_ModesImpl19DurationElementUnit
- (void)viewDidLayoutSubviews {
    %orig;
    durationLaidOut((UIViewController *)self);
}
%end

// On a change of text size the unit is laid out before its times take their new size, and is not laid out again
// (9.2.0 simulator, 2026-11-18): the elapsed time's own layout places the badge on its baseline again. A podcast
// chapter title mounted or laid out after the unit keeps the same drop as the times beside it.
%hook SPTEncoreLabel
- (void)layoutSubviews {
    %orig;
    UIView *time = (UIView *)self;
    NSString *identifier = time.accessibilityIdentifier;
    BOOL elapsed = [identifier isEqualToString:@"now-playing-time-take-label"];
    BOOL segment = !elapsed && [identifier isEqualToString:@"now-playing-segment-title-label"];
    if ((!elapsed && !segment) || deferLayout(time)) return;
    for (UIView *view = time.superview; view; view = view.superview) {
        if (!objc_getAssociatedObject(view, &kDurationHostKey)) continue;
        if (elapsed) {
            placeBadge(view);
        } else {
            CGAffineTransform drop = timesDrop(view);
            if (!CGAffineTransformEqualToTransform(time.transform, drop)) time.transform = drop;
        }
        return;
    }
}
%end

#pragma mark - SponsorBlock marks

// SponsorBlock's segments on the bar (Shared/SponsorBlock/SponsorBlockMarkers.m), installed only with the progress
// bar switch on. Without an episode bar they lie under the translucent rail as AutoMix's bands do (PlayerMix.x), the
// played part's light white over them as over the background, and take the track's height when a scrub thickens it
// (trackRectForBounds: above).
static const double kSponsorBlockMarksOpacity = 0.8;

%group SGRSponsorBlockMarks
%hook _TtCO17NowPlaying_ECMKit11ProgressBar6Slider
- (void)layoutSubviews {
    %orig;
    SGSponsorBlockMarksLaidOut((UISlider *)self);
}

- (void)didMoveToWindow {
    %orig;
    if (((UIView *)self).window) SGSponsorBlockMarksShown((UISlider *)self, kSponsorBlockMarksOpacity);
}
%end
%end

%ctor {
    if (!SGRedesignedUI() || !SGSponsorBlockMarkersEnabled() || !NSClassFromString(@"_TtCO17NowPlaying_ECMKit11ProgressBar6Slider")) return;
    %init(SGRSponsorBlockMarks);
}

#pragma mark - Podcast buffering

static Class sg_episodeSlider, sg_episodeAudio;

%group SGRBufferingHooks
%hook SGRSliderBufferingView
- (void)setFrame:(CGRect)frame {
    UIView *band = (UIView *)self;
    UIView *slider = band.superview;
    if ([slider isKindOfClass:sg_episodeSlider]) {
        // Spotify follows UIKit's track rect, but the chapters draw in a sibling below it.
        for (UIView *audio in slider.subviews) {
            if (![audio isKindOfClass:sg_episodeAudio]) continue;
            CGRect track = audio.frame;
            BOOL rtl = slider.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
            CGFloat left = CGRectGetMinX(frame), right = CGRectGetMaxX(frame);
            if (rtl) left = MIN(right, MAX(left, CGRectGetMinX(track)));
            else right = MAX(left, MIN(right, CGRectGetMaxX(track)));
            frame = CGRectMake(left, track.origin.y, right - left, track.size.height);
            band.layer.maskedCorners = rtl ? kCALayerMinXMinYCorner | kCALayerMinXMaxYCorner
                                           : kCALayerMaxXMinYCorner | kCALayerMaxXMaxYCorner;
            band.layer.cornerRadius = audio.layer.cornerRadius;
            band.clipsToBounds = YES;
            break;
        }
    }
    %orig(frame);
}
%end
%end

%ctor {
    if (!SGRedesignedUI()) return;
    sg_episodeSlider = NSClassFromString(@"_TtCO17NowPlaying_ECMKit11ProgressBar6Slider");
    sg_episodeAudio = NSClassFromString(@"_TtCO17NowPlaying_ECMKit11ProgressBar9AudioView");
    Class band = NSClassFromString(@"NowPlaying_ECMKit.SliderBufferingAnimationView");
    if (band && sg_episodeSlider && sg_episodeAudio) { %init(SGRBufferingHooks, SGRSliderBufferingView = band); }
}

#pragma mark - Duration hooks

// The DJ unit is another class, hooked only when the build has it (see %ctor).
%group SGRDJControlsDurationHooks
%hook SGRDJControlsDurationUnit
- (void)viewDidLayoutSubviews {
    %orig;
    durationLaidOut((UIViewController *)self);
}
%end
%end

%ctor {
    if (!SGRedesignedUI()) return;
    SGAudioQualitySetRedesignedGlass(SGRGlassEffect, SGRStoredGlassMaterial() == SGRGlassMaterialClear);
    SGRChorusStart();
    sg_mixProgress = SGFlag(SGKeyAutoMixShowProgress, NO);
    [NSNotificationCenter.defaultCenter addObserverForName:UIAccessibilityDarkerSystemColorsStatusDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        sg_mixRevision++;
    }];
    [NSNotificationCenter.defaultCenter addObserverForName:SGAutoMixPlayerOptionsDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        sg_mixProgress = SGFlag(SGKeyAutoMixShowProgress, NO);
        sg_mixRevision++;
    }];
    %init;
    sg_hideShuffle = SGHidden(SGRKeyPlayerHideShuffle);
    sg_hideRepeat = SGHidden(SGRKeyPlayerHideRepeat);
    sg_rollingDigits = SGEnabled(SGRKeyPlayerRollingDigits);
    Class djDuration = SGRDJClass(@"DJMDurationElementsUnit");
    if (djDuration) { %init(SGRDJControlsDurationHooks, SGRDJControlsDurationUnit = djDuration); }
    sg_controlsWatcher = [SGRPlayerControlsWatcher new];
    for (NSString *name in @[UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification, UIApplicationDidBecomeActiveNotification])
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            sg_controlsInactive = ![note.name isEqual:UIApplicationDidBecomeActiveNotification];
            if (sg_controlsInactive) return;
            for (UIView *view in sg_deferredLayouts) [view setNeedsLayout];
            sg_deferredLayouts = nil;
            SPTPlayerState *state = SGPlayerState();
            [sg_controlsWatcher playerStateDidReport:state];
            [sg_controlsWatcher playerStateDidChange:state];
        }];
    [NSNotificationCenter.defaultCenter addObserverForName:SGKeepPausedDidChangeNotification object:nil queue:nil
        usingBlock:^(NSNotification *note) {
            sg_tappedTrack = nil;
            refreshPlayGlyph(NO);
            SGRPlayerRefreshCoverScale();
        }];
    SGAddPlayerStateObserver(sg_controlsWatcher);
    SGRequireClasses(@[
        @"_TtC20NowPlaying_ModesImpl28PlaybackControlsElementsUnit",
        @"_TtC20NowPlaying_ModesImpl19DurationElementUnit",
        @"_TtC28EncoreConsumerMobile_BaseKit14PlayButtonView",
        @"SPTEncoreIconView",
        @"_TtCO17NowPlaying_ECMKit11ProgressBar6Slider",
    ]);
}
