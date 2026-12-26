// The two native styles use Spotify's mixer. The local style disables both of its fades while the
// on-device decks own the overlap. All three write through the same Spotify preferences object.
//
// Turning the switch off puts Spotify's three settings back as they were when it was turned on. While it is on,
// both pages write the same object, so a change made in Spotify's Playback page counts as AutoMix's and goes too.
//
//     AutoMix.x           Spotify's product state, captured; the switch's writes, through Shared/SpotifyPrefs;
//                         the probe, one log line per track change while the switch is on
//     AutoMixSettings.m   its page
//     SGTransitionFacts   cached, read-only facts about the playing -> next transition
#import <UIKit/UIKit.h>
#import "SGTransitionFacts.h"

#define SGKeyAutoMix @"spotifyglass.automix"
// SGAutoMixStyle, applied as the switch goes on and kept while it is off.
#define SGKeyAutoMixStyle @"spotifyglass.automix.style"
// Suffixed with the account key: Spotify's [automix, crossfade, crossfade time] before the switch went on.
#define SGKeyAutoMixSaved @"spotifyglass.automix.saved"
#define SGKeyAutoMixImported SGKeyAutoMixSaved @".imported"

typedef NS_ENUM(NSInteger, SGAutoMixStyle) { SGAutoMixBeatMatched, SGAutoMixCrossfade, SGAutoMixLocal };

// Spotify's own playback settings, read and written through its preferences object.
typedef struct {
    BOOL automix;
    BOOL crossfade;
    NSInteger milliseconds;   // the crossfade's length; Spotify's slider moves in whole seconds
} SGTransitionSettings;

// NO until Spotify has read its user's settings, a few seconds into the launch (SGSpotifyPreferences).
BOOL SGTransitionSettingsRead(SGTransitionSettings *settings);
BOOL SGTransitionSettingsWrite(SGTransitionSettings settings);
// Main thread, object nil: one of the three settings was set, by either page or by Spotify itself.
FOUNDATION_EXPORT NSNotificationName const SGTransitionSettingsDidChangeNotification;

// The switch's work: saves Spotify's settings and applies the style, or puts them back.
void SGAutoMixApply(BOOL on);
// Main thread, once Spotify's settings are read: SGAutoMixApply for a switch flipped before they were.
void SGAutoMixReconcile(void);
// Native settings win while either is enabled; a stored local style requires both off.
SGAutoMixStyle SGAutoMixCurrentStyle(void);
void SGAutoMixSetStyle(SGAutoMixStyle style);
void SGAutoMixSetSeconds(NSInteger seconds);
// YES on a Premium account, or a Free one under Spoof Premium; YES too before the product state is known.
BOOL SGAutoMixAccountAllows(void);

UIViewController *SGAutoMixSettingsPage(void);
BOOL SGAutoMixEditorAvailable(void);
NSString *SGAutoMixEditorSubtitle(void);
void SGAutoMixShowEditor(void);
@class UIImage;
UIImage *SGAutoMixMark(void);
void SGAutoMixStartDriver(void);
NSString *SGAutoMixSummary(void);   // On or Off, beside the root page's row
