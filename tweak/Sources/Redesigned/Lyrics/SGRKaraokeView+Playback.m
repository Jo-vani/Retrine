#import "SGRKaraokeViewPrivate.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/Player/PlayerEvents.h"
#import "Shared/Player/SpeedPitch.h"
#import "Shared/Sing/Sing.h"

static const NSTimeInterval kAwakeAfterPause = 5;   // Keep screen on lets the screen lock this long into a pause
static const double kClockSnapMs = 250;
static const CFTimeInterval kClockEaseSeconds = 0.2;
// After a tap seeks to a line, the clock holds at it until the player reports a position this near it,
// or for this long at the most: the player takes a few frames to report a seek.
static const double kSeekNearMs = 500;
static const CFTimeInterval kSeekWait = 1.5;
static const NSTimeInterval kTransitionSlack = 0.05;   // after the player's animation, before the link is back

// A pause in the singing this long is an instrumental break, and three dots hold its place: from the
// end of the last line sung before it to the start of the next, or from the top of the song to the
// first line. BiniLyrics' web player, which copies Apple Music's, draws them from seven seconds.
static const NSInteger kBreakMinMs = 7000;
// A position that has not moved for this long is a paused player, not two frames between readings.
static const CFTimeInterval kStillFor = 0.1;
// How long after the last thing set moving the page's link drops its rate: past the longest placement
// (0.6 s of delay and a 0.9 s spring) and a sung line's 0.9 s sink.
static const CFTimeInterval kCalmAfter = 1.5;

typedef struct {
    NSInteger ms, line;
    BOOL start, audible;
} SGRVoiceEvent;

static NSInteger leadingVoice(const SGRVoiceBoundary *at) {
    return at->count ? at->sung[0] : at->last;
}

static int compareVoiceEvents(const void *a, const void *b) {
    NSInteger x = ((const SGRVoiceEvent *)a)->ms, y = ((const SGRVoiceEvent *)b)->ms;
    return (x > y) - (x < y);
}

@implementation SGRKaraokeView (Playback)

// The player opens and closes in animations that run at 120 Hz, and while a display link asked
// for 30 to 60, the range Apple's ProMotion guide says Core Animation gives priority to, those
// animations ran rough; the player and the lyrics themselves were smooth throughout. The card's
// link now asks for 60 but takes 120, and is put down for as long as the player animates, which
// NowPlayingBar.x announces as each animation starts and again as it ends. The timer is for an end
// that is never announced.
//
// The link is also put down whenever the app is not in front. Spotify keeps playing there, and a
// phone locked on the player kept the card ticking at 120 Hz against a screen that was off: 117 of
// the 137 wake ups a second the mod cost over stock Spotify were this one link, measured with
// scripts/battery-probe.sh. Nothing of the card is seen from the background, so nothing is drawn.
- (void)stopLink {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(startLink) object:nil];
    [_boundaryWake invalidate];
    _boundaryWake = nil;
    [self cancelAwakeDeadline];
    [_link invalidate];
    _link = nil;
    [self holdAwake:NO];   // held again by the next frame, while the song plays
}

- (void)tellLink:(NSString *)state {
    if (_sample || [state isEqual:_linkState]) return;
    _linkState = state;
    SGLog(@"lyrics: the page's clock %@ (in %@)", state, self.window ? NSStringFromClass(self.window.class) : @"no window");
}

- (void)scheduleLink {
    [self stopLink];
    if (_renderingSuspended || !self.window) {
        [self tellLink:self.window ? @"stops: suspended" : @"stops: no window"];
        return;
    }
    NSTimeInterval wait = SGPlayerRenderHoldEnds() - CACurrentMediaTime();
    if (wait <= 0) [self startLink];
    else {
        [self tellLink:@"waits: the player moves"];
        [self performSelector:@selector(startLink) withObject:nil afterDelay:wait + kTransitionSlack inModes:@[NSRunLoopCommonModes]];
    }
}

- (void)sceneActivityChanged:(NSNotification *)note {
    if (note.object && (!self.window || self.window.windowScene != note.object)) return;
    if (SGViewForegroundActive(self)) [self becomeActive];
    else [self resignActive];
}

- (void)resignActive {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(followSong) object:nil];
    [self stopLink];
    [self tellLink:@"stops: inactive"];
}

- (void)becomeActive {
    [self reconcilePresentation];
    [self resumeBrowseReturn];
    [self scheduleLink];
    [self presentPendingTranslationAlert];
}

- (void)frameRateChanged {
    for (SGRKaraokeLineView *row in _shown.allValues) [row refreshPowerMode];
    if (_link) _link.preferredFrameRateRange = lyricsFrameRate();
    // Reinstall an open break's animations on the same timeline with the new range.
    _dotsLine = -1;
    if (_dots.superview && SGViewForegroundActive(self)) [self placeBreak];
    [self scheduleLink];
}

static void setLyricsFrameRate(CADisplayLink *link, CAFrameRateRange range) {
    if (!CAFrameRateRangeIsEqualToRange(link.preferredFrameRateRange, range))
        link.preferredFrameRateRange = range;
}

- (void)startLink {
    if (_renderingSuspended || _link) return;
    if (!SGViewForegroundActive(self)) {
        [self tellLink:@"stops: inactive"];
        return;
    }
    [self tellLink:@"runs"];
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(displayTick:)];
    _link.preferredFrameRateRange = lyricsFrameRate();
    _stirredAt = CACurrentMediaTime();
    [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    [self queueAutomaticTranslation];
}

// An unpaused link can still have no target or the previous frame's target between callbacks.
- (void)displayTick:(CADisplayLink *)link {
    _displayTarget = link.targetTimestamp;
    [self tick];
#if SG_CLOVER
    [self sg_syncShaderGeometry];
#endif
    _displayTarget = 0;
}

- (CFTimeInterval)frameTime {
    return _displayTarget ?: CACurrentMediaTime();
}

// Something is about to move: the link back at the display's rate before its next frame.
- (void)stir {
    _stirredAt = CACurrentMediaTime();
    [self resumeFrames];
}

- (void)resumeFrames {
    if (!_link) return;
    setLyricsFrameRate(_link, lyricsFrameRate());
    if (!_link.paused) return;
    [_boundaryWake invalidate];
    _boundaryWake = nil;
    _link.paused = NO;
}

// Play, pause, a new track: the clock is about to move, or the page to change.
- (void)playerStateDidChange:(SPTPlayerState *)state {
    [self renewAwakeForPlayback:state];
    [self stir];
}

- (void)sheetChanged:(NSNotification *)note {
    if ([_track isEqual:note.object]) [self stir];
}

- (void)playbackClockChanged:(NSNotification *)note {
    if (!_sample && !_plain) [self resumeFrames];
}

- (void)awakeSettingChanged {
    // The row has applied its setting. Each view releases or reacquires its own
    // hold synchronously, including a plain page whose display link is paused.
    if (!_link || _sample) return;
    if (_plain) [self plainAwake];
    else if (!SGRLyricsKeepAwakeOn()) [self holdAwake:NO];
    else [self tick];
}

// A rate-only report can stop the clock without pausing Spotify (SpeedProbe.x).
static NSInteger plainRestPosition(SPTPlayerState *state) {
    if (state.isPaused) return (NSInteger)(state.positionAsOfTimestamp * 1000);
    if (!state.isPlaying || state.playbackSpeed == 0) return (NSInteger)(state.position * 1000);
    return NSNotFound;
}

- (void)renewAwakeForPlayback:(SPTPlayerState *)state {
    if (_holdingAwake && plainRestPosition(state) == NSNotFound)
        SGRLyricsHoldAwake(self, YES);
}

// A seek while paused, from Spotify's own scrubber: a report that moves the position. A report that
// leaves it where it was lets the link stay calm.
- (void)playerStateDidReport:(SPTPlayerState *)state {
    [self renewAwakeForPlayback:state];
    if (_plain) {
        if (_sample || !_link) return;
        NSInteger rest = plainRestPosition(state);
        if (rest == NSNotFound ? _stillSince != 0 : !_stillSince || rest != _reported) [self plainAwake];
        return;
    }
    // The player's position less the Delay, as positionMs reads it, from the state reported.
    NSInteger ms = _sample ? [self positionMs]
                           : (NSInteger)((state.isPaused ? state.positionAsOfTimestamp : state.position) * 1000) - SGKaraokeDelayMs();
    if (!_link.paused) return;
    if (_stillSince) {
        if (ms != _reported || plainRestPosition(state) == NSNotFound) [self stir];
    } else {
        // A normal advancing report confirms the deadline rather than buying a display callback.
        // Both samples were truncated to milliseconds. A correction, stall or seek rechecks it.
        double expected = _clock + (CACurrentMediaTime() - _clockTime) * 1000 * _clockRate;
        if (state.isPaused || !state.isPlaying || state.playbackSpeed != _clockRate || fabs(ms - expected) > 2)
            [self resumeFrames];
    }
}

- (void)playerTransitionChanged:(NSNotification *)note {
    if (_link && !SGPlayerRenderHoldEnds()) return;
    [self scheduleLink];
}

// The preview's lines on its own clock, round and round; everything else the player's, less the
// Lyrics page's Delay (below 0 for the first moments of a song with one).
- (NSInteger)positionMs {
    if (!_sample) {
        NSInteger ms = SGKaraokePositionMs();
        return ms < 0 ? ms : ms - SGKaraokeDelayMs();
    }
    return (NSInteger)fmod((CACurrentMediaTime() - _sampleEpoch) * 1000, _sampleLength);
}

- (NSArray<SGKaraokeLine *> *)linesFor:(NSString *)track {
    return _sample ?: SGKaraokeLinesForTrack(track);
}

// When each line is sung and where the breaks are, worked out once per song for the frames to read.
- (void)timeLines {
    free(_boundaries);
    free(_breaks);
    NSUInteger count = _lines.count;
    _boundaries = calloc(2 * count + 2, sizeof(SGRVoiceBoundary));
    _boundaries[0] = (SGRVoiceBoundary){.ms = -INFINITY, .last = -1};
    _boundaryCount = 1;
    _cursor = 0;
    _breaks = calloc(count + 1, sizeof(SGRKaraokeBreak));
    _hasSpoken = _hasTranslation = _untranslated = _hasNotes = NO;
    BOOL plain = _lines.count && SGKaraokeLinesTiming(_lines) == SGKaraokeTimingNone;
    [self cancelAwakeDeadline];
    if (_plain && !plain) [self stir];
    _plain = plain;
    if (!_sample) {
        NSMutableArray<NSString *> *before = [NSMutableArray arrayWithCapacity:count];
        for (SGKaraokeLine *line in _lines) [before addObject:[line.translation copy] ?: @""];
        __block BOOL timing = YES;
        [self loadSavedTranslationThen:^{
            BOOL made = self->_madeTranslation, has = self->_hasTranslation, missing = self->_untranslated;
            [self countTranslations];
            if (timing) return;
            for (NSUInteger i = 0; i < count; i++) {
                if (![before[i] isEqualToString:self->_lines[i].translation ?: @""]) {
                    [self restyle];
                    return;
                }
            }
            if (made != self->_madeTranslation || has != self->_hasTranslation || missing != self->_untranslated)
                [self offerExtras];
            [self queueAutomaticTranslation];
        }];
        timing = NO;
    }
    [self analyzeLanguage];
    if (!_sample) [self takeSavedAI];
    NSInteger sungTo = 0;   // the top of the song counts as where the singing before the first line ends
    SGRVoiceEvent *events = calloc(2 * count + 1, sizeof(SGRVoiceEvent));
    NSUInteger used = 0;
    for (NSUInteger i = 0; i < count; i++) {
        SGKaraokeLine *line = _lines[i];
        NSInteger end = SGKaraokeSungEnd(line);
        events[used++] = (SGRVoiceEvent){line.start, (NSInteger)i, YES, end > line.start};
        if (end > line.start) events[used++] = (SGRVoiceEvent){end, (NSInteger)i, NO, NO};
        if (!_plain && line.start - sungTo >= kBreakMinMs) _breaks[i] = (SGRKaraokeBreak){sungTo, line.start};
        sungTo = MAX(sungTo, end);
        _hasSpoken = _hasSpoken || line.pronunciation || line.backing.pronunciation;
        _hasNotes = _hasNotes || line.note.length;
    }
    qsort(events, used, sizeof(*events), compareVoiceEvents);
    NSMutableIndexSet *active = [NSMutableIndexSet indexSet];
    NSInteger last = -1;
    for (NSUInteger i = 0; i < used;) {
        SGRVoiceBoundary *b = &_boundaries[_boundaryCount++];
        b->ms = events[i].ms;
        do {
            SGRVoiceEvent event = events[i++];
            if (event.start) last = MAX(last, event.line);
            if (event.audible) [active addIndex:event.line];
            else [active removeIndex:event.line];
        } while (i < used && events[i].ms == b->ms);
        b->last = last;
        for (NSUInteger j = active.firstIndex; j != NSNotFound && b->count < kMostSung; j = [active indexGreaterThanIndex:j])
            b->sung[b->count++] = (NSInteger)j;
        if (b->count < kMostSung && last >= 0 && ![active containsIndex:last]) b->sung[b->count++] = last;
    }
    _boundaries[_boundaryCount].ms = INFINITY;
    free(events);
    [self countTranslations];
    [self offerExtras];
    if (_languageReady) [self askMeanings];
    [self queueAutomaticTranslation];
}

static SPTPlayerState *lyricsPlayerState(void) {
    SPTPlayerState *state = SGPlayerState();
    if (state) return state;
    id player = SGKaraokePlayer();
    return [player respondsToSelector:@selector(state)] ? [(id<SPTPlayer>)player state] : nil;
}

// The player's position run on by the frame times the display will show and eased toward each new
// reading, so the sweep follows neither the callback's jitter nor the small jumps of the core's
// corrections. A seek or a new track is too far off to ease and is taken at once.
- (double)clockMs {
    NSInteger raw = [self positionMs];
    CFTimeInterval shown = [self frameTime], read = _displayTarget ? CACurrentMediaTime() : shown;
    SPTPlayerState *state = _sample ? nil : lyricsPlayerState();
    double rate = _sample ? 1 : (state.isPlaying && !state.isPaused ? state.playbackSpeed : 0);
    if (_seekAt) {
        // Adjacent fast lines can be closer than the reporting tolerance even before a seek lands.
        BOOL reported = raw == _seekTo || (raw > _seekTo && raw - _seekTo <= kSeekNearMs &&
                                           (_reported < _seekTo || raw < _reported));
        if (!reported && read - _seekAt < kSeekWait) {
            _clock = _seekTo;
            _reported = raw;
            _clockTime = shown;
            _clockRate = 0;
            return _clock;
        }
        _seekAt = 0;
        _clockTime = 0;
    }
    if (rate > 0 && (!_clockTime || raw != _reported)) {
        _stillSince = 0;
    } else if (!_stillSince || raw != _reported) _stillSince = shown;
    if (raw < 0 || rate <= 0 || (_stillSince && shown - _stillSince >= kStillFor)) rate = 0;
    double reported = raw + (shown - read) * 1000 * rate;
    CFTimeInterval elapsed = shown - _clockTime;
    double predicted = _clock + elapsed * 1000 * rate;
    double error = reported - predicted;
    if (!_clockTime || !rate || _clockRate != rate || fabs(error) > kClockSnapMs) {
        _clock = reported;
    } else {
        // A layout read between callbacks can precede the last display target.
        if (elapsed <= 0) return _clock;
        _clock = predicted - error * expm1(-elapsed / kClockEaseSeconds);
    }
    _reported = raw;
    _clockRate = rate;
    _clockTime = shown;
    return _clock;
}

- (void)holdAwake:(BOOL)wanted {
    if (_holdingAwake == wanted) return;
    _holdingAwake = wanted;
    SGRLyricsHoldAwake(self, wanted);
}

- (void)plainAwake {
    if (_sample || !_link) return;
    SPTPlayerState *state = lyricsPlayerState();
    CFTimeInterval now = CACurrentMediaTime();
    CFTimeInterval previousPause = _stillSince;
    NSInteger rest = plainRestPosition(state);
    if (rest != NSNotFound) {
        if (!_stillSince || rest != _reported) _stillSince = now;
        _reported = rest;
    } else _stillSince = 0;
    [self updateAwakeDeadline:previousPause];
}

- (void)cancelAwakeDeadline {
    [_plainRelease invalidate];
    _plainRelease = nil;
}

- (void)updateAwakeDeadline:(CFTimeInterval)previousPause {
    double left = _stillSince ? _stillSince + kAwakeAfterPause - CACurrentMediaTime() : kAwakeAfterPause;
    BOOL hold = _link && _showing && _tops.count && _lines.count && SGRLyricsKeepAwakeOn() && left > 0;
    [self holdAwake:hold];
    if (hold && _stillSince == previousPause && _plainRelease.valid) return;
    // A seek, resume, or a change of visibility replaces the pending release, not the pause epoch.
    [self cancelAwakeDeadline];
    if (hold && _stillSince) {
        __weak typeof(self) weakSelf = self;
        _plainRelease = [NSTimer timerWithTimeInterval:left repeats:NO block:^(NSTimer *timer) {
            SGRKaraokeView *view = weakSelf;
            if (!view || view->_plainRelease != timer) return;
            view->_plainRelease = nil;
            if (view->_plain && view->_link && view->_tops.count) [view plainAwake];
            else [view holdAwake:NO];
        }];
        [NSRunLoop.mainRunLoop addTimer:_plainRelease forMode:NSRunLoopCommonModes];
    }
}

// The keeper owns selection and merges annotations. The page can reuse the same verse positions
// when a slower source supplies finer clocks for exactly the displayed words.
static BOOL finerTiming(NSArray<SGKaraokeLine *> *shown, NSArray<SGKaraokeLine *> *kept) {
    if (shown.count != kept.count || SGKaraokeLinesTiming(kept) >= SGKaraokeLinesTiming(shown)) return NO;
    for (NSUInteger i = 0; i < kept.count; i++) {
        if (![SGKaraokeLineText(kept[i]) isEqual:SGKaraokeLineText(shown[i])]) return NO;
    }
    return YES;
}

- (void)tick {
    if (_seekAt || _scroll.isTracking || _scroll.isDragging || _scroll.isDecelerating) [self stir];
    NSString *track = _sample ? @"sample" : SGKaraokePlayingTrack();
    if (!(track == _track || [track isEqualToString:_track])) {
        SGLog(@"karaoke: page shows track %@, lyrics %@", track, [self linesFor:track] ? @"captured" : @"not captured yet");
        _track = track;
        [self leaveTranslationPage];
        _seekAt = 0;
        _seekTo = 0;
        _clockTime = 0;
        _stillSince = 0;   // the last song's pause says nothing of this one's
        [self stir];   // a new song is drawn at full rate, paused or not
        [self dropLines];
    }
    NSArray<SGKaraokeLine *> *kept = track ? [self linesFor:track] : nil;
    if (kept && !kept.count && _lines) [self dropLines];
    if (_lines && kept && kept != _lines && kept != _reconciled) {
        _reconciled = nil;
        BOOL finer = !_plain && finerTiming(_lines, kept);
        if (SGRKaraokeSamePresentedLines(_lines, kept)) {
            // Pending analysis, prepared extras and row actions belong to this snapshot's object identities.
            _reconciled = kept;
            [self creditTo:SGLyricsCreditFor(track)];
        } else if (finer || (SGRKaraokeSameSourceLines(_lines, kept) && SGRKaraokeTranslationsDiffer(_lines, kept))) {
            SGLog(@"karaoke: %@ of %@ changed", finer ? @"timing" : @"translations", track);
            if (finer) {
                [self creditTo:nil];
                _dotsLine = -1;
                _backingUntil = -INFINITY;
            }
            if (_tops) {
                _lines = kept;
                [self timeLines];
                [self restyle];
            } else {
                // Nothing placed yet, and a measure may be in flight in the old style: it is dropped, and
                // the translated lines are built below as new ones.
                _lines = nil;
                _builtWidth = 0;
                [self dropMeasuredLines];
            }
        } else {
            // Selection and deferred replacements belong to the keeper, not the view.
            SGLog(@"karaoke: authoritative lines of %@ replaced what was shown", track);
            _lines = nil;
            _builtWidth = 0;
            [self creditTo:nil];
            [self dropMeasuredLines];
        }
    }
    if (!_lines && kept.count) {
        _lines = kept;
        SGLog(@"karaoke: showing %lu lines of %@", (unsigned long)_lines.count, track);
        [self timeLines];
        [self setNeedsLayout];
    }
    if (!_lines || !_empty.hidden) [self updateRecoveryFor:track kept:kept];
    [self setShowing:_tops != nil || !_empty.hidden];
    // Keep screen on: held while lines are shown and the song moves, let go a few seconds into a pause.
    if (_plain && _lines.count) [self plainAwake];
    else if (!_sample && !_tops.count) {
        [self cancelAwakeDeadline];
        [self holdAwake:NO];
    }
    // The source is settled a moment after the lines are, so it is asked for until it answers.
    if (!_sample && _lines && !_creditSource) [self creditTo:SGLyricsCreditFor(track)];
    if (_plain && _lines.count) {
        [self alignFade];
        [self showLinesInSight];
        if (!_tops || _sightOffset == _scroll.contentOffset.y) {
            _link.paused = YES;
        }
        return;
    }
    if (!_tops.count) {
        if ([self frameTime] - _stirredAt > kCalmAfter) _link.paused = YES;
        return;
    }
    [self alignFade];

    CFTimeInterval previousPause = _stillSince;
    double now = [self clockMs];
    if (!_sample) [self updateAwakeDeadline:previousPause];
    _syncingSung = YES;
    [self arrangeAt:now glide:_sample != nil];   // the preview coming round glides back to its first line
    [self syncSungRowsAt:now];
    _syncingSung = NO;
    CFTimeInterval frame = [self frameTime];
    if (_dots.superview) [_dots showTime:now running:_clockRate == 1 at:frame];
    if (!_link || _link.paused) return;
    if (frame - _stirredAt <= kCalmAfter || _sightOffset != _scroll.contentOffset.y) {
        setLyricsFrameRate(_link, lyricsFrameRate());
        return;
    }
    if (_stillSince) {
        if (frame - _stillSince > kCalmAfter) _link.paused = YES;
        return;
    }
    [self parkUntilMotionAt:now frame:frame];
}

// Called after drawing so the decision includes the presented pronunciation and backing, not just
// the source's timing category.
- (void)parkUntilMotionAt:(double)now frame:(CFTimeInterval)frame {
    double next = _sample ? _sampleLength : INFINITY;
    for (NSUInteger i = 0; i < _sungCount; i++) {
        SGRKaraokeLineView *row = _shown[@(_sung[i])];
        if (!row) return;
        next = MIN(next, [row nextMotionAt:now]);
        if (next <= now) {
            setLyricsFrameRate(_link, lyricsSteadyFrameRate());
            return;
        }
    }
    // Only the 1x break runs autonomously on the layer clock.
    if (_clockRate <= 0 || (_openBreak >= 0 && _clockRate != 1)) return;
    // Sing can acquire lead while on, and retain it after switch-off. An output flush can
    // then advance this same state without a report; no wall-clock deadline is safe.
    if (!_sample && (SGSingOn() || SGSingHeldLead() > 0)) {
        setLyricsFrameRate(_link, lyricsSingIdleFrameRate());
        return;
    }
    if (fabs(now - (_reported + (frame - CACurrentMediaTime()) * 1000 * _clockRate)) > 2) return;
    next = MIN(next, _boundaries[_cursor + 1].ms);
    if (_backingRooms) next = MIN(next, _backingUntil);
    SGRKaraokeBreak b = _breaks[_boundaries[_cursor].last + 1];
    if (b.end > b.start && b.start > now) next = MIN(next, b.start);
    double collapse = b.end - kBreakCollapse * 1000;
    if (b.end > b.start && collapse > now) next = MIN(next, collapse);
    // Resume in time to receive the display callback targeting the boundary, not one frame later.
    double lead = _link.targetTimestamp - _link.timestamp;
    double wait = frame - CACurrentMediaTime() + (next - now) / (1000 * _clockRate) - lead;
    if (wait <= lead) return;
    _link.paused = YES;
    if (!isfinite(next)) return;   // last line: reports and UI events still wake the page
    __weak typeof(self) weakSelf = self;
    _boundaryWake = [NSTimer timerWithTimeInterval:wait repeats:NO block:^(NSTimer *timer) {
        [weakSelf resumeFrames];
    }];
    [NSRunLoop.mainRunLoop addTimer:_boundaryWake forMode:NSRunLoopCommonModes];
}

// Overlapping voices can start and finish without moving the anchor.
- (double)nextFocusAfter:(double)now {
    if (_openBreak >= 0) return _breaks[_openBreak].end - kBreakCollapse * 1000;
    for (NSUInteger i = _cursor; i < _boundaryCount; ++i) {
        SGRVoiceBoundary *at = &_boundaries[i];
        if (i != _cursor && leadingVoice(at) != _focus) return at->ms;
        SGRKaraokeBreak pause = _breaks[at->last + 1];
        if (pause.end > pause.start && pause.start > now && pause.start <= _boundaries[i + 1].ms)
            return pause.start;
    }
    return _sample ? _sampleLength : INFINITY;
}

- (NSTimeInterval)placementBudgetAt:(double)now {
    return _clockRate > 0 ? ([self nextFocusAfter:now] - now) / (1000 * _clockRate) : INFINITY;
}

// What is sung at `now`: each line from its start until it is sung out, so two voices over each
// other are both lit, and the last line begun on through the pause after it, as Apple Music keeps a
// line lit until the next one comes. A pause that is a break is the dots' instead, until the moment
// before its end when the line after it moves up to the anchor, sharp but not yet lit.
- (NSUInteger)sungAt:(double)now into:(NSInteger *)sung focus:(NSInteger *)focus openBreak:(NSInteger *)openBreak {
    if (_boundaries[_cursor + 1].ms <= now) ++_cursor;
    if (_boundaries[_cursor].ms > now || _boundaries[_cursor + 1].ms <= now) {
        NSUInteger lo = 0, hi = _boundaryCount;
        while (lo + 1 < hi) {
            NSUInteger mid = lo + (hi - lo) / 2;
            if (_boundaries[mid].ms <= now) lo = mid;
            else hi = mid;
        }
        _cursor = lo;
    }
    SGRVoiceBoundary *at = &_boundaries[_cursor];
    NSInteger nextLine = at->last + 1;
    SGRKaraokeBreak pause = _breaks[nextLine];
    *openBreak = -1;
    if (now >= pause.start && now < pause.end) {
        *focus = nextLine;
        if (now < pause.end - kBreakCollapse * 1000) *openBreak = nextLine;
        return 0;
    }
    memcpy(sung, at->sung, at->count * sizeof(*sung));
    *focus = leadingVoice(at);
    return at->count;
}

@end
