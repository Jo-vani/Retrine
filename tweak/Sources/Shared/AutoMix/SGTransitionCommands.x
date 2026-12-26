#import "SGTransitionCommands.h"
#import "Headers/SPTPlayer.h"
#import "Shared/SGMediaClock.h"
#import <os/lock.h>
#import <stdatomic.h>

typedef struct {
    uint64_t epoch, sequence;
    BOOL positionValid, durationValid;
    double position, mediaTime, rate, duration, restartBefore;
} SGCommandClock;

typedef struct {
    uint64_t epoch, serial, watermark;
    double issueMediaTime, issueWallTime, target, rate, restartBefore;
    BOOL restartable, delivered;
    uint64_t evidenceSequence;
    double evidencePosition;
} SGCommandIntent;

static os_unfair_lock sg_clockLock = OS_UNFAIR_LOCK_INIT;
static SGCommandClock sg_clock = {.restartBefore = NAN};
static SGCommandIntent sg_latest;
static dispatch_block_t sg_activity;
static void (*sg_artwork)(uint64_t, uint64_t);
static atomic_bool sg_enabled;
static void (*sg_local)(void);

void SGTransitionTrackLocalCommands(void (*handler)(void)) {
    sg_local = handler;
    atomic_store(&sg_enabled, sg_local || sg_activity || sg_artwork);
}

void SGTransitionWatchCommands(dispatch_block_t handler) {
    sg_activity = handler;
    SGTransitionTrackLocalCommands(sg_local);
}

void SGTransitionWatchArtworkCommands(void (*handler)(uint64_t, uint64_t)) {
    sg_artwork = handler;
    SGTransitionTrackLocalCommands(sg_local);
}

uint64_t SGTransitionLatestCommand(void) {
    os_unfair_lock_lock(&sg_clockLock);
    uint64_t serial = sg_latest.serial;
    os_unfair_lock_unlock(&sg_clockLock);
    return serial;
}

static BOOL confirmsTarget(SGCommandIntent intent, double position, double wall, double rate) {
    double allowance = rate > 0 && isfinite(intent.rate) ? MAX(0., wall - intent.issueWallTime) * intent.rate : 0;
    return SGTransitionSeekMatches(intent.target, position, allowance);
}

BOOL SGTransitionCommandConfirmed(uint64_t serial, SPTPlayerState *state, double reportedPosition, double before) {
    os_unfair_lock_lock(&sg_clockLock);
    SGCommandIntent intent = sg_latest;
    os_unfair_lock_unlock(&sg_clockLock);
    double wall = state.timestamp.timeIntervalSinceReferenceDate;
    return intent.serial == serial && intent.target < before && reportedPosition < before &&
        state.timestamp && wall > intent.issueWallTime && confirmsTarget(intent, reportedPosition, wall, state.playbackSpeed);
}

void SGTransitionObserveActivityClock(SPTPlayerState *state) {
    // When artwork is watching it already samples the clock, including its own hold conditions.
    if (sg_artwork) return;
    BOOL distinct;
    double rate = state.isPaused || !state.isPlaying || state.playbackSpeed <= 0 ? 0 : state.playbackSpeed;
    SGTransitionUpdateCommandClock(state, NO, YES, rate, state.isPaused ? state.positionAsOfTimestamp : state.position, &distinct);
}

uint64_t SGTransitionUpdateCommandClock(SPTPlayerState *state, BOOL changedOccurrence, BOOL report,
                                        double rate, double position, BOOL *distinct) {
    static NSDate *reportTime;
    static double reportPosition, latestWall = -INFINITY;
    if (changedOccurrence) {
        reportTime = nil;
        latestWall = -INFINITY;
    }
    double wall = state.timestamp ? state.timestamp.timeIntervalSinceReferenceDate : NAN;
    *distinct = report && state && (![state.timestamp isEqual:reportTime] || state.positionAsOfTimestamp != reportPosition);
    BOOL rollback = *distinct && isfinite(wall) && isfinite(latestWall) && wall < latestWall;
    BOOL fresh = *distinct && isfinite(wall) && wall > latestWall;
    if (*distinct) {
        if (isfinite(wall)) latestWall = wall;
        reportTime = state.timestamp;
        reportPosition = state.positionAsOfTimestamp;
    }
    double duration = state.duration, media = SG_MEDIA_CLOCK();
    BOOL validDuration = state && isfinite(duration) && duration > 0;
    os_unfair_lock_lock(&sg_clockLock);
    if (changedOccurrence) {
        ++sg_clock.epoch;
        sg_clock.positionValid = sg_clock.durationValid = NO;
        sg_clock.restartBefore = NAN;
    }
    uint64_t epoch = sg_clock.epoch;
    BOOL currentIntent = sg_latest.serial && sg_latest.epoch == epoch;
    if (rollback && currentIntent) {
        sg_latest.restartable = NO;
        sg_latest.evidenceSequence = 0;
    }
    if (changedOccurrence || report || rate != sg_clock.rate || validDuration != sg_clock.durationValid ||
        (validDuration && duration != sg_clock.duration)) {
        sg_clock.durationValid = validDuration;
        if (validDuration) sg_clock.duration = duration;
        sg_clock.position = position;
        sg_clock.mediaTime = media;
        sg_clock.rate = rate;
        if (changedOccurrence || report)
            sg_clock.positionValid = state && isfinite(rate) && isfinite(position) && position >= 0;
    }
    if (*distinct) ++sg_clock.sequence;
    if (currentIntent && sg_latest.restartable && !sg_latest.evidenceSequence &&
        sg_clock.sequence > sg_latest.watermark && fresh && wall > sg_latest.issueWallTime) {
        if (confirmsTarget(sg_latest, reportPosition, wall, rate) && reportPosition < sg_latest.restartBefore) {
            sg_latest.evidenceSequence = sg_clock.sequence;
            sg_latest.evidencePosition = reportPosition;
        }
    }
    os_unfair_lock_unlock(&sg_clockLock);
    return epoch;
}

void SGTransitionSetRestartBoundary(double position) {
    os_unfair_lock_lock(&sg_clockLock);
    sg_clock.restartBefore = position;
    os_unfair_lock_unlock(&sg_clockLock);
}

BOOL SGTransitionConsumeRestart(uint64_t epoch, uint64_t serial, double outStart) {
    os_unfair_lock_lock(&sg_clockLock);
    BOOL authorized = sg_latest.epoch == sg_clock.epoch && sg_latest.epoch == epoch &&
        sg_latest.serial == serial && sg_latest.delivered && sg_clock.restartBefore == outStart &&
        sg_latest.restartable && sg_latest.evidenceSequence > sg_latest.watermark && sg_latest.evidencePosition < outStart &&
        sg_latest.target < outStart;
    if (authorized) sg_latest.restartable = NO;
    os_unfair_lock_unlock(&sg_clockLock);
    return authorized;
}

static void command(double position, long long relative) {
    if (!atomic_load(&sg_enabled)) return;
    os_unfair_lock_lock(&sg_clockLock);
    SGCommandIntent issued = {.epoch = sg_clock.epoch, .serial = sg_latest.serial + 1, .watermark = sg_clock.sequence,
        .issueMediaTime = SG_MEDIA_CLOCK(), .issueWallTime = SG_WALL_CLOCK(), .rate = sg_clock.rate,
        .restartBefore = sg_clock.restartBefore, .target = NAN};
    if (isfinite(position)) {
        if (relative == 0) issued.target = position;
        if (relative == 1 && sg_clock.durationValid) issued.target = sg_clock.duration + position;
        if (relative == 2 && sg_clock.positionValid)
            issued.target = sg_clock.position + issued.rate * MAX(0., issued.issueMediaTime - sg_clock.mediaTime) + position;
    }
    issued.restartable = isfinite(issued.target) && issued.target < issued.restartBefore;
    sg_latest = issued;
    sg_clock.positionValid = NO;
    os_unfair_lock_unlock(&sg_clockLock);
    dispatch_block_t apply = ^{
        os_unfair_lock_lock(&sg_clockLock);
        BOOL current = issued.serial == sg_latest.serial && !sg_latest.delivered;
        BOOL deliverArtwork = current && issued.epoch == sg_clock.epoch && sg_artwork;
        if (deliverArtwork) sg_latest.delivered = YES;
        os_unfair_lock_unlock(&sg_clockLock);
        if (deliverArtwork) sg_artwork(issued.epoch, issued.serial);
        if (current && sg_activity) sg_activity();
        if (current && sg_local) sg_local();
    };
    if (NSThread.isMainThread) apply();
    else dispatch_async(dispatch_get_main_queue(), apply);
}

%hook SPTEsperantoPlayer
- (id)seekTo:(double)position relative:(long long)relative options:(id)options creatorTimestampPositionMs:(double)creator {
    command(position, relative);
    return %orig;
}
- (id)skipToNextTrackWithOptions:(id)options track:(id)track loggingParams:(id)params {
    command(NAN, 0);
    return %orig;
}
- (id)skipToPreviousTrackWithOptions:(id)options track:(id)track loggingParams:(id)params {
    command(0, 0);
    return %orig;
}
%end
