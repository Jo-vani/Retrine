#import "LyricsPiPText.h"
#import "Shared/Lyrics/KaraokeTiming.h"

SGLyricsPiPTextKind SGLyricsPiPTextFor(NSArray<SGKaraokeLine *> *lines, NSInteger positionMs,
                                       NSString **current, NSString **next, SGKaraokeLine **selected,
                                       NSInteger *intervalStartMs, NSInteger *nextBoundaryMs) {
    SGLyricsPiPTextKind kind = SGLyricsPiPTextNoLyrics;
    SGKaraokeLine *source = nil;
    NSInteger startBoundary = NSIntegerMin;
    NSInteger boundary = NSIntegerMax;
    NSString *shown = @"", *following = @"";
    if (lines && !lines.count) {
        kind = SGLyricsPiPTextInstrumental;
    } else if (lines.count) {
        BOOL timed = SGKaraokePublishedTiming(lines) != SGKaraokeTimingNone;
        if (timed && !lines.lastObject.start) {
            timed = NO;
            for (SGKaraokeLine *line in lines) if (line.end > 0 || line.start > 0) { timed = YES; break; }
        }
        if (!timed) {
            kind = SGLyricsPiPTextUntimed;
            source = lines.firstObject;
            shown = SGKaraokeLineText(lines.firstObject);
        } else {
            NSInteger index = SGKaraokeLeadLine(lines, positionMs);
            SGKaraokeLine *line = index >= 0 ? lines[index] : nil;
            if (index >= 0) {
                startBoundary = line.start;
                for (NSInteger j = 0; j < index; j++) {
                    NSInteger prevStart = lines[j].start;
                    if (prevStart > startBoundary) startBoundary = prevStart;
                    NSInteger prevEnd = SGKaraokeSungEnd(lines[j]);
                    if (prevEnd > startBoundary) startBoundary = prevEnd;
                }
            }
            // LeadLine keeps the last line between verses and after the song's final lyric. Only a word-timed
            // line's end is the source's; a line-timed one's is an estimate (KaraokeTiming.m timedLine) that
            // can run out mid-note, and its breaks come as their own empty or ♪ lines.
            NSString *rawText = line ? SGKaraokeLineText(line) : nil;
            BOOL hasLineText = rawText.length && ![rawText isEqualToString:@"♪"];
            NSInteger end = line ? MAX(line.end, line.words.lastObject.end) : 0;
            BOOL over = line != nil && line.timing == SGKaraokeTimingWords && positionMs > end;
            if (over && hasLineText && end < NSIntegerMax && end + 1 > startBoundary) startBoundary = end + 1;
            NSString *text = line && !over ? rawText : @"♪";
            if (index + 1 < (NSInteger)lines.count) {
                SGKaraokeLine *nextLine = lines[index + 1];
                following = SGKaraokeLineText(nextLine);
                boundary = line ? MAX(nextLine.start, SGKaraokeSungEnd(line)) : nextLine.start;
            }
            if (!text.length || [text isEqualToString:@"♪"]) {
                kind = SGLyricsPiPTextInstrumental;
            } else {
                kind = SGLyricsPiPTextLine;
                shown = text;
                source = line;
                if (line.timing == SGKaraokeTimingWords && end < NSIntegerMax) boundary = MIN(boundary, end + 1);
            }
        }
    }
    if (current) *current = shown ?: @"";
    if (next) *next = following ?: @"";
    if (selected) *selected = source;
    if (intervalStartMs) *intervalStartMs = startBoundary;
    if (nextBoundaryMs) *nextBoundaryMs = boundary;
    return kind;
}

@implementation SGLyricsPiPVoice
@end
@implementation SGLyricsPiPSelection
- (NSArray *)renderIdentityAnimated:(BOOL)animated {
    NSMutableArray *key = [NSMutableArray arrayWithObjects:@(_kind), _current, _next, nil];
    for (SGLyricsPiPVoice *row in _voices) {
        [key addObject:@[row.text, row.backing ?: @"", row.translation, row.pronunciation,
            @(_voices.count > 1 ? row.align : SGKaraokeAlignLeading)]];
        if (animated) [key addObject:@[row.words ?: @[], row.backingWords ?: @[]]];
    }
    return key;
}
@end

static NSInteger vocalEnd(SGKaraokeLine *line) {
    return MAX(line.end, line.words.lastObject.end);
}

static void boundaryAt(SGLyricsPiPSelection *selection, NSInteger ms) {
    if (ms <= selection.positionMs) selection.startMs = MAX(selection.startMs, ms);
    else selection.boundaryMs = MIN(selection.boundaryMs, ms);
}

@implementation SGLyricsPiPTimeline {
    NSArray<SGKaraokeLine *> *_lines;
    BOOL _simulate, _pronunciation, _translation;
}

- (instancetype)initWithLines:(NSArray<SGKaraokeLine *> *)lines simulate:(BOOL)simulate
    pronunciation:(BOOL)pronunciation translation:(BOOL)translation {
    if ((self = [super init])) {
        _lines = lines;
        _simulate = simulate;
        _pronunciation = pronunciation;
        _translation = translation;
    }
    return self;
}

- (SGLyricsPiPVoice *)voice:(SGKaraokeLine *)line text:(NSString *)text at:(NSInteger)ms {
    SGLyricsPiPVoice *voice = [SGLyricsPiPVoice new];
    voice.text = text;
    voice.align = line.align;
    voice.pronunciation = _pronunciation ? SGKaraokeLineText(line.pronunciation) : @"";
    voice.translation = _translation ? SGLyricsShownTranslationFor(line.translation, text) ?: @"" : @"";
    if (line.start <= ms && ms < vocalEnd(line) &&
        (line.timing == SGKaraokeTimingWords || (_simulate && line.timing == SGKaraokeTimingLine)))
        voice.words = line.words;
    SGKaraokeLine *backing = line.backing;
    if (backing && (backing.timing == SGKaraokeTimingNone || (backing.start <= ms && ms < vocalEnd(backing)))) {
        NSString *back = SGKaraokeLineText(backing);
        if (!SGKaraokeIsBreak(back)) {
            voice.backing = back;
            if (backing.timing == SGKaraokeTimingWords || (_simulate && backing.timing == SGKaraokeTimingLine))
                voice.backingWords = backing.words;
        }
    }
    return voice;
}

- (SGLyricsPiPSelection *)selectionAt:(NSInteger)ms {
    SGLyricsPiPSelection *s = [SGLyricsPiPSelection new];
    s.positionMs = ms;
    NSString *current, *next;
    SGKaraokeLine *lead;
    s.kind = SGLyricsPiPTextFor(_lines, ms, &current, &next, &lead, NULL, NULL);
    s.current = current;
    s.next = next;
    s.startMs = NSIntegerMin;
    s.boundaryMs = NSIntegerMax;
    NSMutableArray *voices = [NSMutableArray array];
    if (s.kind == SGLyricsPiPTextUntimed) {
        [voices addObject:[self voice:lead text:current at:ms]];
    } else {
        SGKaraokeLine *following = nil;
        for (NSUInteger i = 0; i < _lines.count; i++) {
            SGKaraokeLine *line = _lines[i];
            if (line.timing == SGKaraokeTimingNone) continue;
            boundaryAt(s, line.start);
            if (line.start > ms) {
                if (!following || following.start > line.start) following = line;
                continue;
            }
            NSInteger stop = vocalEnd(line);
            SGKaraokeLine *back = line.backing;
            NSInteger sungEnd = back ? MAX(stop, vocalEnd(back)) : stop;
            // Estimated solo ends do not remove the last lyric between verses.
            if (_simulate || line.timing == SGKaraokeTimingWords || back ||
                (i && SGKaraokeSungEnd(_lines[i - 1]) > line.start) ||
                (i + 1 < _lines.count && _lines[i + 1].start < sungEnd))
                boundaryAt(s, stop);
            if (back) {
                boundaryAt(s, back.start);
                boundaryAt(s, vocalEnd(back));
            }
            if (ms >= sungEnd) continue;
            NSString *text = line == lead ? current : SGKaraokeLineText(line);
            if (SGKaraokeIsBreak(text)) continue;
            SGLyricsPiPVoice *voice = [self voice:line text:text at:ms];
            [voices addObject:voice];
            s.animated |= voice.words.count || voice.backingWords.count;
        }
        if (voices.count) {
            s.kind = SGLyricsPiPTextLine;
            s.current = [voices.firstObject text];
            s.next = voices.count == 1 ? SGKaraokeLineText(following) : @"";
            if (SGKaraokeIsBreak(s.next)) s.next = @"";
        } else if (lead && lead.timing == SGKaraokeTimingLine && !SGKaraokeIsBreak(current)) {
            [voices addObject:[self voice:lead text:current at:ms]];
        } else if (lead) {
            s.kind = SGLyricsPiPTextInstrumental;
            s.current = @"";
        }
    }
    s.voices = voices;
    return s;
}

- (NSArray<SGLyricsPiPSelection *> *)changesFrom:(NSInteger)ms through:(NSInteger)end limit:(NSUInteger)limit {
    if (!limit) return @[];
    SGLyricsPiPSelection *current = [self selectionAt:ms];
    NSMutableArray *changes = [NSMutableArray arrayWithObject:current];
    NSArray *previous = [current renderIdentityAnimated:NO];
    NSMutableIndexSet *times = [NSMutableIndexSet indexSet];
    for (SGKaraokeLine *line in _lines) {
        if (line.timing == SGKaraokeTimingNone) continue;
        NSInteger edges[] = {line.start, vocalEnd(line), line.backing.start, vocalEnd(line.backing)};
        for (NSUInteger i = 0; i < (line.backing ? 4 : 2); i++)
            if (edges[i] >= 0 && edges[i] > ms && edges[i] <= end) [times addIndex:edges[i]];
    }
    for (NSUInteger t = times.firstIndex; t != NSNotFound && changes.count < limit; t = [times indexGreaterThanIndex:t]) {
        SGLyricsPiPSelection *selection = [self selectionAt:t];
        NSArray *key = [selection renderIdentityAnimated:NO];
        if ([key isEqual:previous]) continue;
        [changes addObject:selection];
        previous = key;
    }
    return changes;
}
@end
