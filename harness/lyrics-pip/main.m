// Asserts the lyrics PiP text decision offline: what current/next a frame shows for nil, empty,
// untimed and timed lines, at positions taken from SGKaraokeLeadLine's rule in KaraokeTiming.m.
// Exits 1 on any failure.
#import <Foundation/Foundation.h>
#import <CoreText/CoreText.h>
#import "Shared/LyricsPiP/LyricsPiPText.h"
#import "Shared/LyricsPiP/LyricsPiPFrame.h"
#import "tests.h"

static int failures, checks;

void SGTestAssert(BOOL ok, NSString *what) {
    checks++;
    if (!ok) { failures++; printf("FAIL %s\n", what.UTF8String); }
}

static SGKaraokeLine *line(NSString *text, NSInteger start, NSInteger end, SGKaraokeTiming timing) {
    SGKaraokeWord *word = [SGKaraokeWord new];
    word.text = text;
    word.start = start;
    word.end = end;
    SGKaraokeLine *line = [SGKaraokeLine new];
    line.words = @[word];
    line.start = start;
    line.end = end;
    line.timing = timing;
    return line;
}

static void check(NSString *what, NSArray<SGKaraokeLine *> *lines, NSInteger positionMs,
                  SGLyricsPiPTextKind kind, NSString *current, NSString *next) {
    NSString *gotCurrent = nil, *gotNext = nil;
    SGLyricsPiPTextKind got = SGLyricsPiPTextFor(lines, positionMs, &gotCurrent, &gotNext, NULL, NULL, NULL);
    checks++;
    BOOL ok = got == kind && [gotCurrent isEqualToString:current] && [gotNext isEqualToString:next];
    if (!ok) {
        failures++;
        printf("FAIL %s: kind %ld current \"%s\" next \"%s\", wanted kind %ld current \"%s\" next \"%s\"\n",
               what.UTF8String, (long)got, gotCurrent.UTF8String, gotNext.UTF8String,
               (long)kind, current.UTF8String, next.UTF8String);
    }
}

static void fitCheck(NSString *what, NSString *text, CGRect rect, CGFloat size, CGFloat minSize,
                     CGFloat wantSize, NSUInteger wantLines, BOOL wantTruncated) {
    SGLyricsPiPTextFit fit = SGLyricsPiPFitText(text, rect.size, size, minSize);
    checks++;
    BOOL ok = fit.size == wantSize && fit.lines == wantLines && fit.truncated == wantTruncated;
    if (!ok) {
        failures++;
        printf("FAIL %s: size %.1f lines %lu truncated %d, wanted size %.1f lines %lu truncated %d\n",
               what.UTF8String, fit.size, (unsigned long)fit.lines, fit.truncated,
               wantSize, (unsigned long)wantLines, wantTruncated);
    }
    printf("  %s: size %.1f, %lu lines, %s\n", what.UTF8String, fit.size,
           (unsigned long)fit.lines, fit.truncated ? "truncated" : "not truncated");
}

static NSString *words(NSUInteger count) {
    NSMutableArray<NSString *> *all = [NSMutableArray array];
    NSArray<NSString *> *pool = @[@"every", @"word", @"fits", @"inside", @"a", @"frame", @"that", @"the",
                                  @"phone", @"draws", @"while", @"lyrics", @"keep", @"coming"];
    for (NSUInteger i = 0; i < count; i++) [all addObject:pool[i % pool.count]];
    return [all componentsJoinedByString:@" "];
}

static void writeFrame(NSString *directory, NSString *name, NSArray<NSString *> *content) {
    NSData *png = SGLyricsPiPFramePNG(content);
    checks++;
    if (!png.length) {
        failures++;
        printf("FAIL %s: no PNG data\n", name.UTF8String);
        return;
    }
    NSString *path = [directory stringByAppendingPathComponent:[name stringByAppendingString:@".png"]];
    if (![png writeToFile:path atomically:YES]) {
        failures++;
        printf("FAIL %s: the PNG could not be written\n", path.UTF8String);
        return;
    }
    printf("  frame: %s (%lu bytes)\n", path.UTF8String, (unsigned long)png.length);
}

static NSData *ink(SGLyricsPiPSelection *selection, NSInteger ms, BOOL animate) {
    SGLyricsPiPStyle *style = SGLyricsPiPReadStyle();
    style.info = NO;
    style.font = @"system";
    SGLyricsPiPLyricLayer *layer = [[SGLyricsPiPLyricLayer alloc]
        initWithContent:@[selection.current, selection.next] voices:selection.voices style:style];
    NSMutableData *pixels = [NSMutableData dataWithLength:640 * 640 * 4];
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef c = CGBitmapContextCreate(pixels.mutableBytes, 640, 640, 8, 640 * 4, space,
        kCGBitmapByteOrder32Little | kCGImageAlphaPremultipliedFirst);
    CGColorSpaceRelease(space);
    [layer drawIn:c lyricsMs:ms animated:animate];
    CGContextRelease(c);
    return pixels;
}

static NSUInteger light(NSData *bitmap, CGRect area) {
    NSUInteger sum = 0;
    const uint8_t *bytes = bitmap.bytes;
    for (NSInteger y = CGRectGetMinY(area); y < CGRectGetMaxY(area); y++)
        for (NSInteger x = CGRectGetMinX(area); x < CGRectGetMaxX(area); x++)
            sum += bytes[((639 - y) * 640 + x) * 4];
    return sum;
}

static SGLyricsPiPTimeline *timeline(NSArray *lines, BOOL simulate) {
    return [[SGLyricsPiPTimeline alloc] initWithLines:lines simulate:simulate pronunciation:NO translation:NO];
}

static void checkVocalTimeline(void) {
    CGRect left = CGRectMake(0, 0, 320, 640), right = CGRectMake(320, 0, 320, 640);
    for (NSString *text in @[@"MUSIC", @"العربية"]) {
        SGKaraokeLine *lyric = line(text, 1000, 2000, SGKaraokeTimingWords);
        SGLyricsPiPSelection *s = [timeline(@[lyric], NO) selectionAt:1000];
        NSData *start = ink(s, 1000, YES), *mid = ink(s, 1500, YES), *end = ink(s, 2000, YES);
        CGRect first = [text isEqual:@"MUSIC"] ? left : right;
        CGRect last = [text isEqual:@"MUSIC"] ? right : left;
        SGTestAssert(s.animated && light(start, first) < light(mid, first) && light(mid, last) < light(end, last),
            @"the first half fills before the second in the script's direction");
        SGTestAssert(light(mid, first) - light(start, first) > light(mid, last) - light(start, last),
            @"sung pixels advance left-to-right or right-to-left rather than fading together");
        SGTestAssert([ink(s, 1000, NO) isEqual:ink(s, 1800, NO)], @"whole-line playback ignores sweep position");
        lyric.timing = SGKaraokeTimingLine;
        SGLyricsPiPSelection *still = [timeline(@[lyric], NO) selectionAt:1500];
        SGLyricsPiPSelection *simulated = [timeline(@[lyric], YES) selectionAt:1500];
        SGTestAssert(!still.animated && [ink(still, 1500, YES) isEqual:ink(s, 1000, NO)] &&
            simulated.animated && [ink(simulated, 1500, YES) isEqual:mid], @"line-only simulation uses estimated word times only by choice");
    }
    SGKaraokeLine *a = line(@"Lead", 1000, 4000, SGKaraokeTimingLine);
    SGKaraokeLine *b = line(@"Duet", 2000, 5000, SGKaraokeTimingWords);
    b.align = SGKaraokeAlignTrailing;
    a.backing = line(@"Echo", 1500, 3500, SGKaraokeTimingWords);
    SGKaraokeLine *mark = line(@"♪", 2000, 3000, SGKaraokeTimingLine);
    SGLyricsPiPTimeline *t = timeline(@[a, b, mark], NO);
    SGLyricsPiPSelection *single = [t selectionAt:1600], *duet = [t selectionAt:2000];
    SGTestAssert(single.animated && [single.next isEqual:@"Duet"] && [single.voices.firstObject.backing isEqual:@"Echo"],
        @"backing alone drives karaoke while the following lead is a hint");
    SGTestAssert(duet.voices.count == 2 && !duet.next.length && [duet.voices.lastObject.text isEqual:@"Duet"],
        @"both overlapping leads survive a simultaneous break marker");
    NSData *early = ink(duet, 2000, YES), *late = ink(duet, 3000, YES);
    CGRect top = CGRectMake(0, 347, 320, 269), bottom = CGRectMake(320, 78, 320, 269);
    SGTestAssert(light(late, top) > light(early, top) && light(late, bottom) > light(early, bottom) &&
        !light(late, CGRectOffset(top, 320, 0)) && !light(late, CGRectOffset(bottom, -320, 0)),
        @"echo and second singer sweep independently in separate, opposite bands");
    SGTestAssert(![t selectionAt:3500].voices.firstObject.backing && [t selectionAt:4000].voices.count == 1 &&
        ![t selectionAt:5000].animated, @"backing, lead, then duet exit at their own ends");
    NSArray *changes = [t changesFrom:1100 through:4000 limit:10];
    SGTestAssert([[changes valueForKey:@"positionMs"] isEqual:@[@1100,@1500,@2000,@3500,@4000]],
        @"only visible changes survive: backing and duet edges, but not a marker ending under both voices");
    SGTestAssert([t changesFrom:1100 through:5000 limit:2].count == 2 &&
        ![t changesFrom:1100 through:5000 limit:0].count, @"changes respect the caller's frame limit");
    NSArray *spaced = @[line(@"One", 10000, 14000, SGKaraokeTimingLine),
        line(@"Two", 14500, 18500, SGKaraokeTimingLine), line(@"Three", 19000, 23000, SGKaraokeTimingLine),
        line(@"Four", 23500, 27500, SGKaraokeTimingLine)];
    for (NSNumber *simulate in @[@NO, @YES]) {
        SGLyricsPiPTimeline *solo = timeline(spaced, simulate.boolValue);
        SGTestAssert([[[solo changesFrom:12000 through:30000 limit:4] valueForKey:@"positionMs"]
            isEqual:@[@12000,@14500,@19000,@23500]], @"held solo ends do not spend limited whole-line slots");
    }
    SGLyricsPiPTimeline *repeat = timeline(@[line(@"Again", 0, 1000, SGKaraokeTimingWords),
        line(@"Again", 1000, 2000, SGKaraokeTimingWords), line(@"Last", 3000, 4000, SGKaraokeTimingWords)], NO);
    SGTestAssert([[[repeat changesFrom:500 through:3000 limit:4] valueForKey:@"positionMs"]
        isEqual:@[@500,@1000,@2000,@3000]], @"different next hints and visible instrumental gaps retain their frames");
    SGKaraokeLine *joined = line(@"하", 0, 500, SGKaraokeTimingWords);
    SGKaraokeWord *second = line(@"늘", 500, 1000, SGKaraokeTimingWords).words.firstObject;
    second.joined = YES;
    joined.words = @[joined.words.firstObject, second];
    joined.end = 1000;
    SGLyricsPiPSelection *s = [timeline(@[joined], NO) selectionAt:250];
    SGTestAssert([s.current isEqual:@"하늘"] && light(ink(s, 500, YES), right) < light(ink(s, 1000, YES), right),
        @"joined syllables stay flush and keep distinct clocks");
}

int main(void) {
    @autoreleasepool {
        if ([NSProcessInfo.processInfo.arguments containsObject:@"--intent"]) {
            SGTestIntent();
            printf("lyrics-pip intent: %d checks, %d failures\n", checks, failures);
            return failures ? 1 : 0;
        }
        if ([NSProcessInfo.processInfo.arguments containsObject:@"--rtl-ellipsis"]) {
            SGTestRTLEllipsis(NSProcessInfo.processInfo.environment[@"SG_PIP_FRAMES"]);
            printf("lyrics-pip RTL ellipsis: %d checks, %d failures\n", checks, failures);
            return failures ? 1 : 0;
        }
        SGTestBackground();
        SGTestSettings();
        SGTestLifecycle();
        SGTestIntent();
        SGTestNativeMenu();
        SGTestRedesignMenu();
        // nil: the track has no lyrics yet.
        check(@"nil lines", nil, 0, SGLyricsPiPTextNoLyrics, @"", @"");

        // An empty array is the source saying the track is instrumental.
        check(@"empty lines", @[], 0, SGLyricsPiPTextInstrumental, @"", @"");

        // Plain text: no offset anywhere, so it is untimed whatever its timing says.
        NSArray *untimed = @[line(@"One", 0, 0, SGKaraokeTimingNone),
                             line(@"Two", 0, 0, SGKaraokeTimingNone)];
        check(@"untimed lines", untimed, 5000, SGLyricsPiPTextUntimed, @"One", @"");

        // Line-timed: lyrics [One 1000-2000], [Two 3000-4000].
        NSArray *timed = @[line(@"One", 1000, 2000, SGKaraokeTimingLine),
                           line(@"Two", 3000, 4000, SGKaraokeTimingLine)];
        // Before the first line. LeadLine is -1; the old image's "♪" fallback makes it Instrumental,
        // with the first line as next.
        check(@"before first line", timed, 500, SGLyricsPiPTextInstrumental, @"", @"One");
        check(@"at first line", timed, 1000, SGLyricsPiPTextLine, @"One", @"Two");
        check(@"middle of a line", timed, 1500, SGLyricsPiPTextLine, @"One", @"Two");
        // Between lines LeadLine keeps the last one begun: the previous line stays up.
        check(@"between two lines", timed, 2500, SGLyricsPiPTextLine, @"One", @"Two");
        // After the last line a line-timed line is not dropped: only word-timed ends cut it.
        check(@"after last line", timed, 5000, SGLyricsPiPTextLine, @"Two", @"");

        // Word-timed words [One 1000-2000], then [Two 3000-4000]. Past the last word's end the line
        // is finished: Instrumental, with the following line as next.
        NSArray *wordTimed = @[line(@"One", 1000, 2000, SGKaraokeTimingWords),
                               line(@"Two", 3000, 4000, SGKaraokeTimingWords)];
        check(@"word-timed line finished", wordTimed, 2500, SGLyricsPiPTextInstrumental, @"", @"Two");
        check(@"word-timed line singing", wordTimed, 1500, SGLyricsPiPTextLine, @"One", @"Two");

        // A timed line whose text is empty or the break glyph shows Instrumental.
        check(@"empty timed text", @[line(@"", 1000, 2000, SGKaraokeTimingLine)], 1500,
              SGLyricsPiPTextInstrumental, @"", @"");
        check(@"♪ timed text", @[line(@"♪", 1000, 2000, SGKaraokeTimingLine)], 1500,
              SGLyricsPiPTextInstrumental, @"", @"");

        // The last timed line finished with nothing after it: Instrumental, empty next.
        check(@"last word-timed line finished", @[line(@"One", 1000, 2000, SGKaraokeTimingWords)], 2500,
              SGLyricsPiPTextInstrumental, @"", @"");

        // Frame fitting, with the real rects and sizes of LyricsPiPFrame.m.
        CGRect current = CGRectMake(24, 156, 592, 180);
        CGRect credit = CGRectMake(24, 10, 592, 58);
        fitCheck(@"short current text fits at the start size", @"One short line", current, 40, 24, 40, 1, NO);
        // Enough for four lines at 40pt, but fewer at a smaller size: it shrinks, still in full.
        NSString *medium = @"We were dancing in the kitchen light and every word you said "
            @"hung in the air like smoke until the morning came and took it all away again";
        SGLyricsPiPTextFit mediumFit = SGLyricsPiPFitText(medium, current.size, 40, 24);
        printf("  medium: size %.1f, %lu lines, %s\n", mediumFit.size,
               (unsigned long)mediumFit.lines, mediumFit.truncated ? "truncated" : "not truncated");
        checks++;
        if (!(mediumFit.size > 24 && mediumFit.size < 40 && !mediumFit.truncated && mediumFit.lines >= 1)) {
            failures++;
            printf("FAIL medium: size %.1f is not inside (24, 40) or it truncated\n", mediumFit.size);
        }
        NSString *longCredit = words(110);
        SGLyricsPiPTextFit longFit = SGLyricsPiPFitText(longCredit, credit.size, 17, 12);
        CTFontRef font = CTFontCreateWithName(CFSTR("HelveticaNeue"), longFit.size, NULL);
        CGFloat lineHeight = CTFontGetAscent(font) + CTFontGetDescent(font) + CTFontGetLeading(font);
        CFRelease(font);
        checks++;
        BOOL longOk = longFit.size == 12 && longFit.truncated && longFit.lines >= 1 &&
            longFit.lines * lineHeight <= credit.size.height;
        if (!longOk) {
            failures++;
            printf("FAIL long credit: size %.1f lines %lu truncated %d, height %.1f > %.1f\n",
                   longFit.size, (unsigned long)longFit.lines, longFit.truncated,
                   longFit.lines * lineHeight, credit.size.height);
        }
        printf("  long credit: size %.1f, %lu lines, %s, %.1f pt of 58\n", longFit.size,
               (unsigned long)longFit.lines, longFit.truncated ? "truncated" : "not truncated",
               longFit.lines * lineHeight);
        fitCheck(@"empty text draws nothing", @"", current, 40, 24, 40, 0, NO);
        // Hard breaks past the box: as many 12pt lines as the long credit, still cut (the frame PNG shows the "…").
        NSMutableArray<NSString *> *rows = [NSMutableArray array];
        for (int i = 0; i < 12; i++) [rows addObject:@"A"];
        NSString *hardBreaks = [rows componentsJoinedByString:@"\n"];
        fitCheck(@"hard breaks past the box", hardBreaks, credit, 17, 12, 12, longFit.lines, YES);
        fitCheck(@"a box too short for one line", @"Too tall", CGRectMake(0, 0, 592, 5), 17, 12, 12, 0, NO);

        NSFileManager *files = NSFileManager.defaultManager;
        // The executable sits in build/, so the frames go beside it at build/frames whatever the cwd.
        NSString *frames = [[[NSProcessInfo processInfo].arguments[0] stringByDeletingLastPathComponent]
            stringByAppendingPathComponent:@"frames"];
        frames = NSProcessInfo.processInfo.environment[@"SG_PIP_FRAMES"] ?: frames;
        [files createDirectoryAtPath:frames withIntermediateDirectories:YES attributes:nil error:NULL];
        SGTestTypography(frames);
        checkVocalTimeline();
        SGTestRTLEllipsis(frames);
        writeFrame(frames, @"short", @[@"One short line", @"The next one", @"Lyrics by Someone"]);
        writeFrame(frames, @"long", @[medium, @"The next one", @"Lyrics by Someone"]);
        writeFrame(frames, @"long-credit", @[@"One short line", @"The next one", longCredit]);
        writeFrame(frames, @"hard-breaks", @[@"One short line", @"The next one", hardBreaks]);
        writeFrame(frames, @"instrumental",@[@"Instrumental", @"And the next line comes", @"Lyrics by Someone"]);
    }
    if (failures) {
        printf("lyrics-pip: %d of %d checks failed\n", failures, checks);
        return 1;
    }
    printf("lyrics-pip: all %d checks passed\n", checks);
    return 0;
}
