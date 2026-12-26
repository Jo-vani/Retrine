// Core Text draws into a bottom-left-origin bitmap. Credits are fitted in full, including the
// maker/uploader text Spicy Lyrics supplies; they are never governed by the Show source switch.
#import "LyricsPiPFrame.h"
#import "LyricsPiPText.h"
#import "Shared/LyricsBackground/LyricsBackground.h"
#if SG_DRIVER
#import "Diagnostics/Diagnostics.h" // declares SGLyricsPiPFramePNG for the phone driver's pip.frame
#endif
#import <CoreText/CoreText.h>
#import <ImageIO/ImageIO.h>
#import <math.h>

static NSArray<NSString *> *sg_frame_content(NSArray<NSString *> *content) {
    NSMutableArray<NSString *> *three = [NSMutableArray arrayWithCapacity:7];
    for (NSUInteger i = 0; i < 7; i++) {
        id text = i < content.count ? content[i] : @"";
        [three addObject:[text isKindOfClass:NSString.class] ? text : @""];
    }
    return three;
}

static NSAttributedString *sg_attributed(NSString *text, CGFloat size, CTParagraphStyleRef paragraph, CGColorRef color,
    SGLyricsPiPStyle *style, NSUInteger role) {
    CTFontRef font = style ? SGLyricsPiPCreateFont(style, role, size) : CTFontCreateWithName(CFSTR("HelveticaNeue"), size, NULL);
    NSDictionary *attributes = @{(__bridge NSString *)kCTFontAttributeName: (__bridge id)font,
        (__bridge NSString *)kCTForegroundColorAttributeName: (__bridge id)color,
        (__bridge NSString *)kCTParagraphStyleAttributeName: (__bridge id)paragraph};
    NSAttributedString *string = [[NSAttributedString alloc] initWithString:text attributes:attributes];
    CFRelease(font);
    return string;
}

static CTFramesetterRef sg_setter(NSString *text, CGFloat size, CTParagraphStyleRef paragraph, CGColorRef color,
    SGLyricsPiPStyle *style, NSUInteger role) {
    NSAttributedString *string = sg_attributed(text, size, paragraph, color, style, role);
    return CTFramesetterCreateWithAttributedString((__bridge CFAttributedStringRef)string);
}

static CGFloat sg_height(NSString *text, CGFloat width, CGFloat size, CTParagraphStyleRef paragraph, CGColorRef color,
    SGLyricsPiPStyle *style, NSUInteger role) {
    CTFramesetterRef setter = sg_setter(text, size, paragraph, color, style, role);
    CGSize needed = CTFramesetterSuggestFrameSizeWithConstraints(setter, CFRangeMake(0, 0), NULL,
                                                                 CGSizeMake(width, CGFLOAT_MAX), NULL);
    CFRelease(setter);
    return needed.height;
}

@interface SGPiPSweep : NSObject
@property (nonatomic) CGRect box;
@property (nonatomic) NSInteger start, end;
@property (nonatomic) BOOL rtl;
@end
@implementation SGPiPSweep
@end

@interface SGPiPInk : NSObject
@property (nonatomic, strong) id line;
@property (nonatomic) CGPoint origin;
@property (nonatomic) CGRect clip;
@property (nonatomic, strong) NSMutableArray<SGPiPSweep *> *sweeps;
@end

@implementation SGPiPInk
- (void)draw:(CGContextRef)c ms:(NSInteger)ms animated:(BOOL)animated {
    CGContextSaveGState(c);
    CGContextClipToRect(c, _clip);
    CGContextSetTextMatrix(c, CGAffineTransformIdentity);
    CGContextSetTextPosition(c, _origin.x, _origin.y);
    CTLineRef line = (__bridge CTLineRef)_line;
    if (animated && _sweeps.count) {
        CGContextSetAlpha(c, .44);
        CTLineDraw(line, c);
        CGContextSetAlpha(c, 1);
        CGContextBeginPath(c);
        for (SGPiPSweep *span in _sweeps) {
            if (ms < span.start) continue;
            CGRect box = span.box;
            if (ms < span.end) {
                CGFloat width = box.size.width * (ms - span.start) / (span.end - span.start);
                if (span.rtl) box.origin.x = CGRectGetMaxX(box) - width;
                box.size.width = width;
            }
            CGContextAddRect(c, box);
        }
        CGContextClip(c);
        CGContextSetTextPosition(c, _origin.x, _origin.y);
    }
    CTLineDraw(line, c);
    CGContextRestoreGState(c);
}
@end

static void addInk(NSMutableArray *ink, CTLineRef line, CGPoint origin, CGRect clip,
                   NSArray<SGKaraokeWord *> *words, NSUInteger base) {
    SGPiPInk *item = [SGPiPInk new];
    item.line = (__bridge id)line;
    item.origin = origin;
    item.clip = clip;
    [ink addObject:item];
    if (!words.count) return;
    item.sweeps = [NSMutableArray array];
    NSUInteger offset = 0;
    for (SGKaraokeWord *word in words) {
        if (offset && !word.joined) offset++;
        NSRange range = NSMakeRange(offset, word.text.length);
        offset = NSMaxRange(range);
        for (id value in (__bridge NSArray *)CTLineGetGlyphRuns(line)) {
            CTRunRef run = (__bridge CTRunRef)value;
            CFRange indices = CTRunGetStringRange(run);
            NSRange part = NSIntersectionRange(range, NSMakeRange(base + indices.location, indices.length));
            if (!part.length) continue;
            BOOL rtl = CTRunGetStatus(run) & kCTRunStatusRightToLeft;
            CGPoint first;
            CTRunGetPositions(run, CFRangeMake(0, 1), &first);
            CGFloat right = first.x + CTRunGetTypographicBounds(run, CFRangeMake(0, 0), NULL, NULL, NULL);
            // A bidi boundary has two caret positions. Use this run's physical edge there.
            CGFloat a = part.location == base + indices.location ? (rtl ? right : first.x) :
                CTLineGetOffsetForStringIndex(line, part.location - base, NULL);
            CGFloat b = NSMaxRange(part) == base + indices.location + indices.length ? (rtl ? first.x : right) :
                CTLineGetOffsetForStringIndex(line, NSMaxRange(part) - base, NULL);
            SGPiPSweep *span = [SGPiPSweep new];
            span.rtl = rtl;
            span.box = CGRectMake(origin.x + MIN(a, b), clip.origin.y, fabs(b - a), clip.size.height);
            NSInteger duration = word.end - word.start;
            span.start = word.start + duration * (NSInteger)(part.location - range.location) / (NSInteger)range.length;
            span.end = word.start + duration * (NSInteger)(NSMaxRange(part) - range.location) / (NSInteger)range.length;
            [item.sweeps addObject:span];
        }
    }
}

static SGLyricsPiPTextFit sg_layout(NSString *text, CGRect rect, CGFloat startSize, CGFloat minSize,
                                    CGFloat white, NSMutableArray *ink, SGLyricsPiPStyle *style, NSUInteger role,
                                    CGFloat *fittedHeight, NSInteger align, NSArray<SGKaraokeWord *> *words) {
    if (!text.length) return (SGLyricsPiPTextFit){startSize, 0, NO};

    CTTextAlignment alignment = align == 1 ? kCTTextAlignmentCenter :
        align == 0 ? kCTTextAlignmentLeft : kCTTextAlignmentRight;
    CTParagraphStyleSetting setting = {kCTParagraphStyleSpecifierAlignment, sizeof(alignment), &alignment};
    CTParagraphStyleRef paragraph = CTParagraphStyleCreate(&setting, 1);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceGray();
    CGFloat components[] = {white, 1};
    CGColorRef color = CGColorCreate(space, components);
    CGColorSpaceRelease(space);

    // A handful of framesetters, not one per point: the largest whole-point size that fits height.
    NSInteger low = (NSInteger)ceil(minSize), high = (NSInteger)floor(startSize);
    NSInteger best = low - 1;
    CGFloat needed = 0;
    while (low <= high) {
        NSInteger middle = low + (high - low) / 2;
        CGFloat height = sg_height(text, rect.size.width, middle, paragraph, color, style, role);
        if (height <= rect.size.height + 0.01) {
            best = middle;
            needed = height;
            low = middle + 1;
        } else {
            high = middle - 1;
        }
    }
    BOOL truncated = best < (NSInteger)ceil(minSize);
    CGFloat size = truncated ? minSize : (CGFloat)best;

    NSAttributedString *string = sg_attributed(text, size, paragraph, color, style, role);
    CTFramesetterRef setter = CTFramesetterCreateWithAttributedString((__bridge CFAttributedStringRef)string);
    CGPathRef path = CGPathCreateWithRect(rect, NULL);
    CTFrameRef frame = CTFramesetterCreateFrame(setter, CFRangeMake(0, 0), path, NULL);
    CFArrayRef lines = CTFrameGetLines(frame);
    CFIndex count = CFArrayGetCount(lines);
    CFRange visible = CTFrameGetVisibleStringRange(frame);
    truncated |= visible.location + visible.length < (CFIndex)text.length;
    if (fittedHeight && count) {
        CGPoint last;
        CGFloat descent;
        CTFrameGetLineOrigins(frame, CFRangeMake(count - 1, 1), &last);
        CTLineGetTypographicBounds(CFArrayGetValueAtIndex(lines, count - 1), NULL, &descent, NULL);
        // Keep the final baseline and the framesetter's fit threshold when the box is measured again.
        CGFloat used = rect.size.height - last.y + descent;
        *fittedHeight = MIN(rect.size.height, ceil(MAX(used, needed)));
    }

    if (count && ink) {
        CGPoint *origins = calloc((size_t)count, sizeof(CGPoint));
        CTFrameGetLineOrigins(frame, CFRangeMake(0, count), origins);
        for (CFIndex i = 0; i < count - truncated; i++) {
            CGPoint origin = CGPointMake(rect.origin.x + origins[i].x, rect.origin.y + origins[i].y);
            addInk(ink, CFArrayGetValueAtIndex(lines, i), origin, rect, words, 0);
        }
        if (truncated) {
            // The last line that fits, its own text trimmed and "…" after it, cut again at the box width
            // when that overflows. Its own text, not the rest of the string: a hard break in what follows
            // would keep a rebuilt remainder narrow enough to dodge the cut, and the ellipsis with it.
            CFRange range = CTLineGetStringRange((CTLineRef)CFArrayGetValueAtIndex(lines, count - 1));
            NSString *tail = [[text substringWithRange:NSMakeRange((NSUInteger)range.location, (NSUInteger)range.length)]
                stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
            NSAttributedString *tailText = sg_attributed([tail stringByAppendingString:@"…"], size, paragraph, color, style, role);
            NSAttributedString *tokenText = sg_attributed(@"…", size, paragraph, color, style, role);
            CTLineRef line = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)tailText);
            CTLineRef token = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)tokenText);
            CTLineRef cut = CTLineCreateTruncatedLine(line, rect.size.width, kCTLineTruncationEnd, token);
            CTLineRef drawn = cut ?: line;
            // A truncated line carries no paragraph alignment: centre it on the original baseline.
            double width = CTLineGetTypographicBounds(drawn, NULL, NULL, NULL);
            CGFloat flush = alignment == kCTTextAlignmentLeft ? 0 : alignment == kCTTextAlignmentRight ? 1 : .5;
            CGPoint origin = CGPointMake(rect.origin.x + MAX(0, rect.size.width - width) * flush,
                rect.origin.y + origins[count - 1].y);
            addInk(ink, drawn, origin, rect, words, range.location);
            if (cut) CFRelease(cut);
            CFRelease(line);
            CFRelease(token);
        }
        free(origins);
    }

    CFRelease(frame);
    CGPathRelease(path);
    CFRelease(setter);
    CGColorRelease(color);
    CFRelease(paragraph);
    // A box too short for a single line at the minimum draws nothing, so nothing was cut with "…".
    return (SGLyricsPiPTextFit){size, (NSUInteger)count, truncated && count > 0};
}

SGLyricsPiPTextFit SGLyricsPiPFitText(NSString *text, CGSize box, CGFloat size, CGFloat minSize) {
    return sg_layout(text, CGRectMake(0, 0, box.width, box.height), size, minSize, 1, nil, nil, 0, NULL, 1, nil);
}

static NSUInteger roleFor(NSUInteger slot) { return slot == 0 || slot == 8 ? 0 : slot == 3 ? 1 : slot == 4 ? 2 : slot == 5 ? 4 : 3; }
static CGFloat sizeFor(SGLyricsPiPStyle *s, NSUInteger slot) {
    return slot == 0 ? s.sizes[0].doubleValue : slot == 3 ? s.sizes[1].doubleValue :
        slot == 4 ? s.sizes[2].doubleValue : slot == 1 ? 26 : slot == 2 ? 17 : slot == 5 ? 24 : 18;
}
static CGFloat minFor(NSUInteger slot) { return slot == 0 ? 22 : slot == 2 ? 12 : 16; }

static NSMutableArray<NSValue *> *frameGeometry(SGLyricsPiPStyle *style, CGRect *lyricArea) {
    CGSize size = style.raster;
    CGFloat margin = 24, gap = 10, credit = 44;
    CGRect area = CGRectMake(margin, margin + credit + gap, size.width - margin * 2, size.height - margin * 2 - credit - gap);
    CGRect title = CGRectZero, artist = CGRectZero, cover = CGRectZero;
    if (style.info) {
        CGFloat titleHeight = 32, artistHeight = 24, textHeight = titleHeight + 4 + artistHeight;
        CGFloat x, width, y;
        if (style.layout == 1) {
            CGFloat side = 150, artworkGap = 14;
            x = margin;
            width = 220;
            y = CGRectGetMidY(area) - (side + artworkGap + textHeight) / 2;
            cover = CGRectMake(x, y + textHeight + artworkGap, side, side);
            area.origin.x += width + margin;
            area.size.width -= width + margin;
        } else {
            CGFloat side = style.layout == 2 ? 112 : 96;
            cover = CGRectMake(margin, size.height - margin - side, side, side);
            x = CGRectGetMaxX(cover) + 16;
            width = size.width - margin - x;
            y = CGRectGetMidY(cover) - textHeight / 2;
            area.size.height -= side + margin;
        }
        title = CGRectMake(x, y + textHeight - titleHeight, width, titleHeight);
        artist = CGRectMake(x, y, width, artistHeight);
    }
    NSMutableArray *rects = [NSMutableArray array];
    for (NSUInteger i = 0; i < 8; i++) [rects addObject:[NSValue valueWithCGRect:CGRectZero]];
    rects[2] = [NSValue valueWithCGRect:CGRectMake(margin, margin, size.width - margin * 2, credit)];
    rects[5] = [NSValue valueWithCGRect:title]; rects[6] = [NSValue valueWithCGRect:artist];
    rects[7] = [NSValue valueWithCGRect:cover];
    if (lyricArea) *lyricArea = area;
    return rects;
}

static void lyricRects(NSMutableArray *rects, NSArray *texts, CGRect area, SGLyricsPiPStyle *style,
                       NSInteger align, SGLyricsPiPVoice *voice, NSMutableArray *ink) {
    NSArray *order = texts.count > 8 ? @[@0, @8, @3, @4, @1] : @[@0, @3, @4, @1];
    CGFloat total = 0; NSUInteger count = 0;
    CGFloat weights[] = {2.6, 1.4, 0, 1.6, 2, 0, 0, 0, 1.8};
    for (NSNumber *index in order) if ([texts[index.unsignedIntegerValue] length]) {
        total += weights[index.unsignedIntegerValue]; count++;
    }
    CGFloat gap = MIN(10, floor(area.size.height / (4 * MAX(1, count))));
    CGFloat available = area.size.height - gap * MAX(0, (NSInteger)count - 1);
    CGFloat heights[9] = {0}, minimum[9] = {0}, sizes[9] = {0}, slack = available;
    for (NSNumber *index in order) {
        NSUInteger i = index.unsignedIntegerValue;
        if (![texts[i] length]) continue;
        CGFloat cap = floor(available * weights[i] / total);
        CGFloat size = i == 8 ? MAX(1, floor(sizes[0] * .7)) : sizeFor(style, i);
        minimum[i] = MIN(size, MIN(minFor(i), MAX(1, floor(cap / 2))));
        sizes[i] = sg_layout(texts[i], CGRectMake(0, 0, area.size.width, cap), size, minimum[i],
            1, nil, style, roleFor(i), &heights[i], align, nil).size;
        slack -= heights[i];
    }
    CGFloat top = CGRectGetMaxY(area) - floor(slack * style.verticalPosition / 2);
    for (NSNumber *index in order) {
        NSUInteger i = index.unsignedIntegerValue;
        CGFloat height = heights[i];
        if (!height) continue;
        CGRect box = CGRectMake(area.origin.x, top - height, area.size.width, height);
        if (rects) rects[i] = [NSValue valueWithCGRect:box];
        if (ink) {
            CGFloat white = i == 0 ? 1 : i == 1 ? .58 : i == 3 ? .82 : .72;
            NSArray *words = i == 0 ? voice.words : i == 8 ? voice.backingWords : nil;
            sg_layout(texts[i], box, sizes[i], minimum[i], white, ink, style, roleFor(i), NULL, align, words);
        }
        top -= height + gap;
    }
}

NSArray<NSValue *> *SGLyricsPiPFrameRects(NSArray<NSString *> *content, SGLyricsPiPStyle *style) {
    CGRect area;
    NSMutableArray *rects = frameGeometry(style, &area);
    lyricRects(rects, sg_frame_content(content), area, style, style.alignment, nil, nil);
    return rects;
}

@implementation SGLyricsPiPLyricLayer {
    NSMutableArray<SGPiPInk *> *_ink;
}
- (instancetype)initWithContent:(NSArray<NSString *> *)content voices:(NSArray<SGLyricsPiPVoice *> *)voices
    style:(SGLyricsPiPStyle *)style {
    if (!(self = [super init])) return nil;
    _ink = [NSMutableArray array];
    CGRect area;
    frameGeometry(style, &area);
    if (!voices.count) lyricRects(nil, content, area, style, style.alignment, nil, _ink);
    CGFloat height = area.size.height / MAX(1, voices.count);
    for (NSUInteger i = 0; i < voices.count; i++) {
        SGLyricsPiPVoice *voice = voices[i];
        CGRect band = CGRectMake(area.origin.x, CGRectGetMaxY(area) - (i + 1) * height, area.size.width, height);
        BOOL duet = voices.count > 1;
        NSInteger align = duet ? (voice.align == SGKaraokeAlignTrailing ? 2 : 0) : style.alignment;
        BOOL supplements = height >= (voice.backing.length ? 150 : 112);
        NSArray *texts = @[voice.text, duet ? @"" : content[1], @"", supplements ? voice.pronunciation : @"",
            supplements ? voice.translation : @"", @"", @"", @"", voice.backing ?: @""];
        lyricRects(nil, texts, band, style, align, voice, _ink);
    }
    return self;
}
- (void)drawIn:(CGContextRef)context lyricsMs:(NSInteger)ms animated:(BOOL)animated {
    for (SGPiPInk *item in _ink) [item draw:context ms:ms animated:animated];
}
@end

static SGLyricsPiPTextFit metadataLine(NSString *text, CGRect box, SGLyricsPiPStyle *style, NSUInteger slot, CGContextRef c) {
    CGFloat size = sizeFor(style, slot);
    if (!text.length) return (SGLyricsPiPTextFit){size, 0, NO};
    CTParagraphStyleRef paragraph = CTParagraphStyleCreate(NULL, 0);
    CGColorRef color = CGColorCreateGenericGray(slot == 5 ? 1 : .8, 1);
    NSString *single = [[text componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet] componentsJoinedByString:@" "];
    NSAttributedString *string = sg_attributed(single, size, paragraph, color, style, roleFor(slot));
    CTLineRef line = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)string);
    BOOL truncated = CTLineGetTypographicBounds(line, NULL, NULL, NULL) > box.size.width;
    if (truncated) {
        NSAttributedString *dots = sg_attributed(@"…", size, paragraph, color, style, roleFor(slot));
        CTLineRef token = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)dots);
        CTLineRef cut = CTLineCreateTruncatedLine(line, box.size.width, kCTLineTruncationEnd, token);
        if (cut) { CFRelease(line); line = cut; }
        CFRelease(token);
    }
    if (c) {
        CGFloat ascent, descent;
        CTLineGetTypographicBounds(line, &ascent, &descent, NULL);
        CGContextSaveGState(c);
        CGContextClipToRect(c, box);
        CGContextSetTextMatrix(c, CGAffineTransformIdentity);
        CGContextSetTextPosition(c, box.origin.x, CGRectGetMidY(box) - (ascent - descent) / 2);
        CGColorRef shadow = CGColorCreateGenericGray(0, .48);
        CGContextSetShadowWithColor(c, CGSizeMake(0, -1), 3, shadow);
        CGColorRelease(shadow);
        CTLineDraw(line, c);
        CGContextRestoreGState(c);
    }
    CFRelease(line);
    CFRelease(paragraph);
    CGColorRelease(color);
    return (SGLyricsPiPTextFit){size, 1, truncated};
}

SGLyricsPiPTextFit SGLyricsPiPFitRole(NSString *text, CGSize box, SGLyricsPiPStyle *style, NSUInteger slot) {
    if (slot == 5 || slot == 6) return metadataLine(text, (CGRect){CGPointZero, box}, style, slot, NULL);
    return sg_layout(text, (CGRect){CGPointZero, box}, sizeFor(style, slot), minFor(slot), 1, nil, style, roleFor(slot), NULL, style.alignment, nil);
}
void SGLyricsPiPDrawStaticFrame(CGContextRef context, NSArray<NSString *> *texts,
    SGLyricsPiPStyle *style, CGImageRef background, CGImageRef cover) {
    if (!context) return;
    CGRect rect = (CGRect){CGPointZero, style.raster};
    if (background) CGContextDrawImage(context, rect, background);
    else { // allocation failure only; normal no-cover styling comes from the shared renderer
        CGContextSetRGBFillColor(context, 24 / 255.0, 24 / 255.0, 27 / 255.0, 1);
        CGContextFillRect(context, rect);
    }
    // A separate quiet reading surface keeps text legible even over a bright clear cover.
    CGContextSetRGBFillColor(context, 0, 0, 0, .30);
    CGContextFillRect(context, rect);
    NSArray *rects = frameGeometry(style, NULL);
    CGRect artwork = [rects[7] CGRectValue];
    if (style.info) {
        CGContextSaveGState(context);
        CGFloat radius = style.layout == 0 ? 10 : 12;
        CGPathRef rounded = CGPathCreateWithRoundedRect(artwork, radius, radius, NULL);
        CGContextAddPath(context, rounded); CGContextClip(context); CGPathRelease(rounded);
        CGContextSetRGBFillColor(context, .08, .08, .1, 1);
        CGContextFillRect(context, artwork);
        if (cover) {
            CGFloat scale = MAX(artwork.size.width / CGImageGetWidth(cover), artwork.size.height / CGImageGetHeight(cover));
            CGSize scaled = CGSizeMake(CGImageGetWidth(cover) * scale, CGImageGetHeight(cover) * scale);
            CGContextDrawImage(context, CGRectMake(CGRectGetMidX(artwork) - scaled.width / 2,
                CGRectGetMidY(artwork) - scaled.height / 2, scaled.width, scaled.height), cover);
        } else {
            UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:artwork.size.width * .34
                weight:UIImageSymbolWeightSemibold];
            UIImage *symbol = [[UIImage systemImageNamed:@"music.note" withConfiguration:config]
                imageWithTintColor:[UIColor colorWithWhite:1 alpha:.72] renderingMode:UIImageRenderingModeAlwaysOriginal];
            UIGraphicsPushContext(context);
            CGContextTranslateCTM(context, CGRectGetMidX(artwork), CGRectGetMidY(artwork));
            CGContextScaleCTM(context, 1, -1);
            [symbol drawAtPoint:CGPointMake(-symbol.size.width / 2, -symbol.size.height / 2)];
            UIGraphicsPopContext();
        }
        CGContextRestoreGState(context);
        CGContextSaveGState(context);
        CGPathRef border = CGPathCreateWithRoundedRect(CGRectInset(artwork, .5, .5), radius, radius, NULL);
        CGContextSetRGBStrokeColor(context, 1, 1, 1, .12);
        CGContextSetLineWidth(context, 1);
        CGContextAddPath(context, border);
        CGContextStrokePath(context);
        CGPathRelease(border);
        CGContextRestoreGState(context);
        for (NSUInteger i = 5; i <= 6; i++) metadataLine(texts[i], [rects[i] CGRectValue], style, i, context);
    }
    NSMutableArray *ink = [NSMutableArray array];
    sg_layout(texts[2], [rects[2] CGRectValue], sizeFor(style, 2), minFor(2), .72, ink, style, roleFor(2), NULL, style.alignment, nil);
    for (SGPiPInk *item in ink) [item draw:context ms:0 animated:NO];
}

void SGLyricsPiPDrawStyledFrame(CGContextRef context, NSArray<NSString *> *content,
    SGLyricsPiPStyle *style, CGImageRef background, CGImageRef cover) {
    if (!context) return;
    NSArray *texts = sg_frame_content(content);
    SGLyricsPiPDrawStaticFrame(context, texts, style, background, cover);
    SGLyricsPiPLyricLayer *layer = [[SGLyricsPiPLyricLayer alloc] initWithContent:texts voices:nil style:style];
    [layer drawIn:context lyricsMs:0 animated:NO];
}

NSData *SGLyricsPiPFramePNG(NSArray<NSString *> *content) {
    return SGLyricsPiPStyledPNG(content, SGLyricsPiPReadStyle(), NULL);
}
SGLyricsBackgroundStyle SGLyricsPiPReadBackground(void) {
    return SGLyricsBackgroundRead(@"spotifyglass.lyrics.pip.background");
}
CGImageRef SGLyricsPiPCreateStyledImage(NSArray<NSString *> *content, SGLyricsPiPStyle *style, CGImageRef cover,
    SGLyricsBackgroundStyle backgroundStyle) {
    size_t width = style.raster.width, height = style.raster.height;
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(NULL, width, height, 8, width * 4, space,
                                                 kCGBitmapByteOrder32Little | kCGImageAlphaPremultipliedFirst);
    CGColorSpaceRelease(space);
    if (!context) return NULL;
    CGImageRef background = SGLyricsBackgroundCreate(cover, style.raster, backgroundStyle);
    SGLyricsPiPDrawStyledFrame(context, content, style, background, cover);
    if (background) CGImageRelease(background);
    CGImageRef image = CGBitmapContextCreateImage(context);
    CGContextRelease(context);
    return image;
}
NSData *SGLyricsPiPStyledPNG(NSArray<NSString *> *content, SGLyricsPiPStyle *style, CGImageRef cover) {
    CGImageRef image = SGLyricsPiPCreateStyledImage(content, style, cover, SGLyricsPiPReadBackground());
    if (!image) return nil;
    NSMutableData *data = [NSMutableData data];
    CGImageDestinationRef destination = CGImageDestinationCreateWithData((__bridge CFMutableDataRef)data, CFSTR("public.png"), 1, NULL);
    if (!destination) { CGImageRelease(image); return nil; }
    CGImageDestinationAddImage(destination, image, NULL);
    BOOL ok = CGImageDestinationFinalize(destination);
    CFRelease(destination);
    CGImageRelease(image);
    return ok ? data : nil;
}
