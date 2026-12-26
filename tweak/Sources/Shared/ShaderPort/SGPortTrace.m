#import "SGPortTrace.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LockScreenLyrics/SGLyricsClip.h"
#import "Core/SGFileHash.h"

typedef struct {
    CGRect box;
    double start, end;
    BOOL rtl;
} TraceSpan;

static BOOL collectSpans(NSLayoutManager *layout, NSTextContainer *container, NSRange chars,
                         SGKaraokeWord *word, NSMutableData *spans) {
    NSRange glyphs = [layout glyphRangeForCharacterRange:chars actualCharacterRange:NULL];
    NSUInteger first = spans.length / sizeof(TraceSpan);
    CGFloat width = 0;
    while (glyphs.length) {
        NSRange row;
        [layout lineFragmentRectForGlyphAtIndex:glyphs.location effectiveRange:&row];
        NSRange part = NSIntersectionRange(row, glyphs);
        if (!part.length) return NO;
        CGRect box = [layout boundingRectForGlyphRange:part inTextContainer:container];
        unsigned char level = 0;
        [layout getGlyphsInRange:NSMakeRange(part.location, 1) glyphs:NULL properties:NULL
                characterIndexes:NULL bidiLevels:&level];
        if (!CGRectIsEmpty(box)) {
            TraceSpan span = {box, 0, 0, (level & 1) != 0};
            [spans appendBytes:&span length:sizeof span];
            width += box.size.width;
        }
        glyphs.location += part.length;
        glyphs.length -= part.length;
    }
    if (!width) return NO;
    TraceSpan *parts = spans.mutableBytes;
    double cursor = word.start;
    for (NSUInteger i = first; i < spans.length / sizeof(TraceSpan); ++i) {
        parts[i].start = cursor;
        cursor += (word.end - word.start) * parts[i].box.size.width / width;
        parts[i].end = cursor;
    }
    return YES;
}

static UIImage *traceMask(NSString *text, NSArray<SGKaraokeWord *> *words, NSMutableData *spans) {
    const CGFloat width = 378;
    NSTextStorage *storage = [[NSTextStorage alloc] initWithString:text];
    NSLayoutManager *layout = [NSLayoutManager new];
    NSTextContainer *container = [[NSTextContainer alloc] initWithSize:CGSizeMake(width, CGFLOAT_MAX)];
    container.lineFragmentPadding = 0;
    [layout addTextContainer:container];
    [storage addLayoutManager:layout];
    NSMutableParagraphStyle *style = [NSMutableParagraphStyle new];
    style.alignment = NSTextAlignmentCenter;
    CGRect used;
    for (NSInteger em = 44; ; em -= 2) {
        [storage setAttributes:@{NSFontAttributeName:[UIFont systemFontOfSize:em weight:UIFontWeightBold],
                                NSParagraphStyleAttributeName:style, NSForegroundColorAttributeName:UIColor.whiteColor}
                         range:NSMakeRange(0, text.length)];
        [layout ensureLayoutForTextContainer:container];
        used = [layout usedRectForTextContainer:container];
        if (!CGRectIsEmpty(used) && CGRectGetMaxY(used) <= 142 && used.size.width <= width + 1) break;
        if (em <= 26) return nil;
    }
    NSUInteger cursor = 0;
    for (SGKaraokeWord *word in words) {
        if (cursor && !word.joined) cursor++;
        NSRange range = NSMakeRange(cursor, word.text.length);
        if (NSMaxRange(range) > text.length || !collectSpans(layout, container, range, word, spans)) return nil;
        cursor = NSMaxRange(range);
    }
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1;
    CGSize size = CGSizeMake(width, ceil(CGRectGetMaxY(used)) + 2);
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:size format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [layout drawGlyphsForGlyphRange:[layout glyphRangeForTextContainer:container] atPoint:CGPointZero];
    }];
}

@implementation SGPortTrace {
    NSArray<SGKaraokeWord *> *_words;
    NSString *_text;
    SGPortCueClock _clock;
    NSInteger _endMs;
}

- (instancetype)initWithLine:(SGKaraokeLine *)line nextLead:(NSInteger)next clock:(SGPortCueClock)clock
                    estimates:(BOOL)estimates {
    if (!(self = [super init])) return nil;
    if (!isfinite(clock.rate) || clock.rate <= 0 || !line.words.count || line.words.count > 160 ||
        !(line.timing == SGKaraokeTimingWords || (estimates && line.timing == SGKaraokeTimingLine))) return nil;
    _text = SGKaraokeLineText(line);
    if (!_text.length || _text.length > 512 ||
        [_text rangeOfCharacterFromSet:NSCharacterSet.alphanumericCharacterSet].location == NSNotFound) return nil;
    _words = [line.words copy];
    NSMutableArray *signature = [NSMutableArray arrayWithObjects:_text, @(clock.rate), nil];
    NSInteger previous = -1;
    for (SGKaraokeWord *word in _words) {
        if (!word.text.length || word.start < 0 || word.start < previous || word.end <= word.start ||
            word.end > SGKaraokeMaxTimeMs) return nil;
        previous = word.start;
        [signature addObject:@[@(word.text.length), @(word.joined), @(word.start), @(word.end)]];
    }
    _clock = clock;
    _endMs = SGPortTraceEnd(_words.lastObject.end, next);
    _sliceEndMs = SGPortTraceSliceEnd(MIN(line.start, _words.firstObject.start), _endMs, clock.positionMs, clock.rate);
    if (_sliceEndMs <= clock.positionMs) return nil;
    [signature addObject:@(_endMs)];
    [signature addObject:@(_sliceEndMs)];
    _identity = SGDataSHA256([NSJSONSerialization dataWithJSONObject:signature options:0 error:nil]);
    return self;
}

- (BOOL)writeFile:(NSURL *)file artwork:(CGImageRef)artwork dark:(BOOL)dark current:(BOOL (^)(void))current {
    long endMs = MIN(_sliceEndMs, _words.lastObject.end);
    SGPortCueClock clock = _clock;
    BOOL (^fresh)(void) = ^BOOL{
        return current() && SGPortTraceFresh(clock, CACurrentMediaTime(), endMs);
    };
    if (!artwork || !fresh()) return NO;
    NSMutableData *spans = [NSMutableData data];
    UIImage *mask = traceMask(_text, _words, spans);
    if (!mask || !fresh()) return NO;
    double rate = clock.rate;
    double from = clock.positionMs + (CACurrentMediaTime() - clock.sampledAt) * rate * 1000.;
    int32_t seconds = MIN(8., ceil((_sliceEndMs - from) / (rate * 1000.) + .5));
    double start = _words.firstObject.start, end = _endMs;
    return SGLyricsClipWriteTimedCard(file, artwork, seconds, ^(CGContextRef c, CGFloat phase) {
        double ms = from + phase * seconds * rate * 1000.;
        CGFloat enter = SGPortTraceProgress(ms,start-65*rate,start+145*rate);
        CGFloat leave = 1-SGPortTraceProgress(ms,end-165*rate,end);
        if (enter * leave <= 0) return;
        CGRect bounds = (CGRect){CGPointZero,mask.size};
        CGContextTranslateCTM(c,51,round(493+mask.size.height*.5));
        CGContextScaleCTM(c,1,-1);
        CGContextClipToMask(c,bounds,mask.CGImage);
        CGContextScaleCTM(c,1,-1);
        CGContextTranslateCTM(c,0,-mask.size.height);
        CGContextSetAlpha(c,enter*leave);
        CGContextSetGrayFillColor(c,dark ? 0 : 1,.31);
        CGContextFillRect(c,bounds);
        CGContextSetGrayFillColor(c,dark ? 0 : 1,1);
        const TraceSpan *parts = spans.bytes;
        for (NSUInteger i=0; i<spans.length/sizeof(TraceSpan); ++i) {
            TraceSpan part = parts[i];
            CGFloat fill = SGPortTraceProgress(ms,part.start,part.end);
            if (fill <= 0) continue;
            CGRect box = CGRectInset(part.box,-.5,0);
            if (part.rtl) box.origin.x += box.size.width*(1-fill);
            box.size.width *= fill;
            CGContextFillRect(c,box);
        }
    }, fresh);
}
@end
