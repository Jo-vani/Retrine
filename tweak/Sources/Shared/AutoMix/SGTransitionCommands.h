#import <Foundation/Foundation.h>

@class SPTPlayerState;

#ifdef SG_WALL_CLOCK
extern CFAbsoluteTime SG_WALL_CLOCK(void);
#else
#define SG_WALL_CLOCK CFAbsoluteTimeGetCurrent
#endif

static inline BOOL SGTransitionSeekMatches(double target, double position, double allowance) {
    // Spotify transports seek targets in milliseconds.
    const double epsilon = 0.001;
    return position >= target - epsilon && position <= target + allowance + epsilon;
}

// Main-thread consumers also check the latest intent before accepting an in-flight report.
uint64_t SGTransitionLatestCommand(void);
BOOL SGTransitionCommandConfirmed(uint64_t serial, SPTPlayerState *state, double reportedPosition, double before);
void SGTransitionObserveActivityClock(SPTPlayerState *state);
void SGTransitionWatchCommands(dispatch_block_t handler);
void SGTransitionTrackLocalCommands(void (*handler)(void));

// Artwork consumes its own restart authorization independently of the activity indicator.
void SGTransitionWatchArtworkCommands(void (*handler)(uint64_t epoch, uint64_t serial));
uint64_t SGTransitionUpdateCommandClock(SPTPlayerState *state, BOOL changedOccurrence, BOOL report,
                                        double rate, double position, BOOL *distinct);
void SGTransitionSetRestartBoundary(double position);
BOOL SGTransitionConsumeRestart(uint64_t epoch, uint64_t serial, double outStart);
