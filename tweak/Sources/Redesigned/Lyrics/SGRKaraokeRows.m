#import "SGRKaraokeInternal.h"
#import "MeaningSheet.h"
#import "Redesigned/Kit/SGRPalette.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Redesigned/Theme/SGRTheme.h"

static const CGFloat kFillEdge = 22, kBackingAlpha = 0.8;
static const CGFloat kWaitingCeiling = 0.95;
// The mark of a line Genius explains: a bubble after it for the artist's own word, a dotted underline
// for anyone else's.
static const CGFloat kBubbleSide = 22, kBubbleGap = 8, kBubbleGlyph = 11, kBubbleAlpha = 0.75, kBubbleReach = 14;
static const CGFloat kUnderlineDrop = 1, kUnderlineWidth = 2, kUnderlineAlpha = 0.35;
static const double kFloatMinMs = 700, kFloatLeadMs = 80;   // a short word still floats up this slowly
static const double kOpenCadenceMs = 480, kFastRiseMs = 120, kHeldRiseMs = 540, kFastSettleMs = 135;
static const double kDenseShare = 0.35, kShortShare = 0.4;
static const CGFloat kBackingMotion = 0.6, kEstimatedMotion = 0.35;
static const CGFloat kPeakGrowth = 0.045, kMaxEdgeGrowth = 2;
// A word held this long starts to glow, and one held kGlowFullMs glows fully. The glow grows over the
// word and fades over kGlowFadeMs after it.
static const double kGlowFromMs = 900, kGlowFullMs = 2400, kGlowFadeMs = 450;
static const CGFloat kGlowOpacity = 0.85;
// A word held long enough to glow lifts its letters one after another as the sweep reaches each, a wave
// running through it, as high as this share of the font for the word held longest: a letter starts up a
// little before the sweep's edge reaches its middle and is up over this share of the word's time. They come
// down with the glow once the word is sung, and the wave is left out under Reduce Motion.
static const CGFloat kWaveShare = 0.1;
static const double kWaveLead = 0.08, kWaveSpan = 0.3;
// A line lit whole: how long its words take to come up to full white, and to float up together.
static const NSTimeInterval kWholeFade = 0.35;
static const double kWholeRiseMs = 900;
static NSString *const kBlurPath = @"filters.gaussianBlur.inputRadius";
// The dots' size and the room between them, as shares of the font, which is Apple Music's proportion.
static const CGFloat kDotShare = 0.5, kDotGapShare = 0.27;
// The break's name beside them, at a little under half the words' size.
static const CGFloat kBreakLabelShare = 0.42;
// Their timeline, Apple Music's as that player reads it off: in over 0.4 s, breathing between 85 % and
// 112 % of their size in eight second cycles, filling one after another, then swelling to 120 % and
// shrinking away in 0.35 s, which ends half a second before the next line starts so it has that long
// to move up into their place. A cycle is timed to end small, so the swell starts from the bottom.
// They wait a quarter of a second before they come, for the line before them to move up out of the way.
static const double kBreakWait = 0.25, kBreakIn = 0.4, kBreakFadeIn = 0.16, kBreathHalf = 4, kBreathLow = 0.85, kBreathHigh = 1.12;
static const double kBreakOut = 0.35, kBreakSwell = 1.2, kBreakSwellShare = 0.35;
static const double kCueSpacing = 0.6, kCueFade = 0.09;
// Only the autonomous 1x clock can coast through small differences.
static const double kBreakSlack = 0.03;

@interface CAFilter : NSObject
+ (instancetype)filterWithType:(NSString *)type;
@end

static UILabel *wordLabel(NSString *text, UIFont *font, UIColor *color, CGRect frame, BOOL rightToLeft) {
    UILabel *label = [[UILabel alloc] initWithFrame:frame];
    label.text = text;
    label.font = font;
    label.textColor = color;
    if (!rightToLeft) return label;
    // Keep punctuation on the correct side of the word.
    NSMutableParagraphStyle *paragraph = [NSMutableParagraphStyle new];
    paragraph.baseWritingDirection = NSWritingDirectionRightToLeft;
    label.attributedText = [[NSAttributedString alloc] initWithString:text attributes:@{
        NSFontAttributeName: font, NSForegroundColorAttributeName: color, NSParagraphStyleAttributeName: paragraph}];
    return label;
}

#pragma mark - a word

static double smoothstep(double p) {
    p = MAX(0, MIN(1, p));
    return p * p * (3 - 2 * p);
}

// The word twice: dim underneath, white on top behind a mask whose feathered edge slides across it,
// from the edge its script starts at.
@interface SGRKaraokeWordView : UIView
@property (nonatomic, readonly) SGKaraokeWord *word;
@property (nonatomic, readonly) UIView *dim;
@property (nonatomic, readonly) UIView *lit;   // a label, or for a word that waves a view of its letters
@property (nonatomic) CGFloat offset;   // where the word starts along its line, rows laid end to end
// Lit with the rest of its line at once rather than swept, and floated up with it over riseStart to
// riseEnd, which are the word's own times until the sweep says otherwise.
@property (nonatomic) BOOL whole;
@property (nonatomic) double riseStart, riseEnd;
@property (nonatomic, readonly) CGFloat shareFrom;
@property (nonatomic, readonly) CGFloat fillEdge;
@property (nonatomic, readonly) CGFloat litReach;
- (void)fillTo:(CGFloat)cursor;
// Lit for good, as plain lyrics are: no sweep will move, so the mask goes too.
- (void)showWhole;
- (void)prepareMotion:(SGRLyricsMotion)motion cadence:(double)cadence backing:(BOOL)backing estimated:(BOOL)estimated;
- (void)floatAt:(double)ms reduced:(BOOL)reduced;
- (double)nextMotionAt:(double)ms;
@property (nonatomic, readonly) UIFont *font;
- (void)settle;   // land and unglow at once
- (void)land;     // back down from its float
- (void)unglow;   // the glow off
- (void)applyDrawingStyle:(SGRLyricsDrawingStyle)style voice:(UIColor *)voice palette:(SGRThemePalette *)palette tuned:(BOOL)tuned;
- (void)underlineRhyme:(NSRange)range contrast:(BOOL)contrast;
@end

@implementation SGRKaraokeWordView {
    CAGradientLayer *_fill;
    CGFloat _glowReach, _glowScale, _waveScale, _spread, _rise;
    CGFloat _filled, _lift, _glow, _peakLift, _growth;
    double _attackMs, _settleMs;
    double _heldStart, _heldEnd;
    BOOL _rightToLeft;
    // A word that waves: its letters, dim and lit, each letter's middle as a share of the word's width,
    // and how high each is lifted now.
    NSArray<UILabel *> *_dimLetters, *_litLetters;
    CGFloat *_letterAt, *_letterLift;
    CGFloat _waveHeight;
    SGRLyricsDrawingStyle _drawingStyle;
    UIColor *_styleAccent;
    CAGradientLayer *_ink;
    UIView *_inkMask;   // retains the glyph views whose layers mask the color field
}

// The word set letter by letter, each where the whole word would put it, in a view the word's size.
static UIView *lettersOf(NSArray<NSString *> *letters, NSArray<NSNumber *> *xs, UIFont *font, UIColor *color, CGSize size,
                         NSMutableArray<UILabel *> *made) {
    UIView *run = [[UIView alloc] initWithFrame:(CGRect){CGPointZero, size}];
    for (NSUInteger i = 0; i < letters.count; i++) {
        CGFloat x = xs[i].doubleValue, next = i + 1 < xs.count ? xs[i + 1].doubleValue : size.width;
        UILabel *label = wordLabel(letters[i], font, color, CGRectMake(x, 0, ceil(next - x) + 2, size.height), NO);
        [run addSubview:label];
        [made addObject:label];
    }
    return run;
}

// `waiting` and `sung`: how bright the word is before and as it is sung, kDimAlpha and 1 for the lyrics' own.
- (instancetype)initWithWord:(SGKaraokeWord *)word font:(UIFont *)font waiting:(CGFloat)waiting sung:(CGFloat)sung
                 rightToLeft:(BOOL)rightToLeft palette:(SGRThemePalette *)palette span:(SGRKaraokeWordSpan)span look:(SGRLyricsLook)look {
    CGSize size = [word.text sizeWithAttributes:@{NSFontAttributeName: font}];
    self = [super initWithFrame:CGRectMake(0, 0, ceil(size.width), ceil(font.lineHeight))];
    if (!self) return nil;
    _word = word;
    _glowScale = look.glow;
    _waveScale = look.wave;
    _spread = look.haloReach;
    _rise = look.rise;
    _fillEdge = kFillEdge * look.sweepEdge;
    _glowReach = kGlowReach * MAX(1, _spread);
    _font = font;
    _heldStart = span.start;
    _heldEnd = span.end;
    _shareFrom = span.from;
    _riseStart = _heldStart;
    _riseEnd = _heldEnd;
    int direction = SGRKaraokeTextDirection(word.text);
    _rightToLeft = direction ? direction > 0 : rightToLeft;
    // Only a word held long enough to glow waves, and only one written left to right: a script that joins
    // its letters, as Arabic does, cannot be set a letter at a time.
    NSMutableArray<NSString *> *letters = [NSMutableArray array];
    NSMutableArray<NSNumber *> *xs = [NSMutableArray array];
    if (_heldEnd - _heldStart >= kGlowFromMs && !rightToLeft && !_rightToLeft && !SGRReduceMotion()) {
        NSDictionary *attributes = @{NSFontAttributeName: font};
        [word.text enumerateSubstringsInRange:NSMakeRange(0, word.text.length) options:NSStringEnumerationByComposedCharacterSequences
                                   usingBlock:^(NSString *letter, NSRange range, NSRange enclosing, BOOL *stop) {
            [letters addObject:letter];
            [xs addObject:@([[word.text substringToIndex:range.location] sizeWithAttributes:attributes].width)];
        }];
    }
    // The sung word is drawn over the waiting one, which stays under it: over `waiting` it reads as
    // over + waiting × (1 - over), so it is set to whatever makes that `sung`.
    CGFloat over = sung >= 1 || waiting >= 1 ? 1 : MAX(0, (sung - waiting) / (1 - waiting));
    UIColor *waitingInk = palette.secondary ?: [UIColor colorWithWhite:1 alpha:waiting];
    UIColor *sungInk = palette.primary ?: [UIColor colorWithWhite:1 alpha:over];
    if (palette && look.waitingInk < 1) waitingInk = [waitingInk colorWithAlphaComponent:look.waitingInk];
    if (palette && look.waitingInk > 1) {
        CGFloat r, g, b, sr, sg, sb, mix = look.waitingInk - 1;
        [waitingInk getRed:&r green:&g blue:&b alpha:nil];
        [sungInk getRed:&sr green:&sg blue:&sb alpha:nil];
        waitingInk = SGRNonTokenRGB(r + (sr - r) * mix, g + (sg - g) * mix, b + (sb - b) * mix);
    }
    BOOL splitFragment = span.from > 0 || span.to < 1;
    if (letters.count > 1 || (letters.count == 1 && splitFragment)) {
        NSMutableArray<UILabel *> *dim = [NSMutableArray array], *lit = [NSMutableArray array];
        _dim = lettersOf(letters, xs, font, waitingInk, self.bounds.size, dim);
        _lit = lettersOf(letters, xs, font, sungInk, self.bounds.size, lit);
        _dimLetters = dim;
        _litLetters = lit;
        _letterAt = calloc(letters.count, sizeof(CGFloat));
        _letterLift = calloc(letters.count, sizeof(CGFloat));
        for (NSUInteger i = 0; i < letters.count; i++) {
            CGFloat next = i + 1 < xs.count ? xs[i + 1].doubleValue : size.width;
            CGFloat local = (xs[i].doubleValue + next) / 2 / MAX(size.width, 1);
            _letterAt[i] = span.from + local * (span.to - span.from);
            _litReach = MAX(_litReach, CGRectGetMaxX(lit[i].frame) - self.bounds.size.width);
        }
        _waveHeight = font.pointSize * kWaveShare;
    } else {
        _dim = wordLabel(word.text, font, waitingInk, self.bounds, _rightToLeft);
        _lit = wordLabel(word.text, font, sungInk, self.bounds, _rightToLeft);
    }
    [self addSubview:_dim];
    [self addSubview:_lit];

    CGFloat width = self.bounds.size.width + 2 * _glowReach + _fillEdge;
    _fill = [CAGradientLayer layer];
    _fill.colors = @[(id)UIColor.whiteColor.CGColor, (id)UIColor.whiteColor.CGColor, (id)UIColor.clearColor.CGColor];
    _fill.locations = @[@0, @((width - _fillEdge) / width), @1];
    _fill.startPoint = CGPointMake(_rightToLeft ? 1 : 0, 0.5);
    _fill.endPoint = CGPointMake(_rightToLeft ? 0 : 1, 0.5);
    _fill.actions = @{@"position": NSNull.null, @"bounds": NSNull.null};
    _filled = NAN;
    [self fillTo:-CGFLOAT_MAX];
    return self;
}

- (void)dealloc {
    free(_letterAt);
    free(_letterLift);
}

// Preserve shaped text and writing direction, including the individual glyphs of a held word.
static void colorGlyphs(UIView *view, UIColor *color, BOOL outline) {
    if ([view isKindOfClass:UILabel.class]) {
        UILabel *label = (UILabel *)view;
        NSMutableAttributedString *text = label.attributedText
            ? [label.attributedText mutableCopy]
            : [[NSMutableAttributedString alloc] initWithString:label.text ?: @"" attributes:@{NSFontAttributeName: label.font}];
        NSRange range = NSMakeRange(0, text.length);
        if (outline) {
            [text addAttributes:@{NSStrokeWidthAttributeName: @3, NSStrokeColorAttributeName: label.textColor} range:range];
        } else if (!color) {
            [text removeAttribute:NSStrokeWidthAttributeName range:range];
            [text removeAttribute:NSStrokeColorAttributeName range:range];
        } else {
            // The accent over each run keeps the run's own alpha, so a word waiting at half brightness
            // stays half lit when the style is applied. The runs are read from a copy: the string is
            // written as they are walked.
            CGFloat accent = CGColorGetAlpha(color.CGColor);
            NSAttributedString *before = [text copy];
            [before enumerateAttribute:NSForegroundColorAttributeName inRange:range options:0
                            usingBlock:^(id value, NSRange run, BOOL *stop) {
                UIColor *existing = [value isKindOfClass:UIColor.class] ? value : label.textColor;
                CGFloat alpha = existing ? CGColorGetAlpha(existing.CGColor) : 1;
                [text addAttribute:NSForegroundColorAttributeName value:[color colorWithAlphaComponent:alpha * accent] range:run];
            }];
        }
        label.attributedText = text;
    }
    for (UIView *child in view.subviews) colorGlyphs(child, color, outline);
}

- (void)underlineRhyme:(NSRange)range contrast:(BOOL)contrast {
    NSDictionary *font = @{NSFontAttributeName:_font};
    CGFloat x = [[_word.text substringToIndex:range.location] sizeWithAttributes:font].width;
    CGFloat end = [[_word.text substringToIndex:NSMaxRange(range)] sizeWithAttributes:font].width;
    CALayer *mark = [CALayer layer];
    mark.frame = CGRectMake(x, CGRectGetHeight(self.bounds) - kUnderlineWidth, end - x, kUnderlineWidth);
    mark.cornerRadius = kUnderlineWidth / 2;
    mark.backgroundColor = [UIColor colorWithRed:1 green:0.86 blue:0.47 alpha:contrast ? 1 : 0.72].CGColor;
    [self.layer addSublayer:mark];
}

static CGFloat inkStrength(CGFloat r, CGFloat g, CGFloat b, BOOL light) {
    CGFloat luma = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    return light ? 1 - luma : luma;
}

// A black accent on dark glass would otherwise require invisible waiting words.
static UIColor *sungStop(UIColor *color, BOOL light, CGFloat *weakest) {
    CGFloat r, g, b;
    [color getRed:&r green:&g blue:&b alpha:NULL];
    CGFloat strength = inkStrength(r, g, b, light);
    *weakest = MIN(*weakest, MAX(kDimAlpha, strength));
    if (strength >= kDimAlpha) return color;
    CGFloat mix = (kDimAlpha - strength) / (1 - strength), target = light ? 0 : 1;
    return SGRNonTokenRGB(r + (target - r) * mix, g + (target - g) * mix, b + (target - b) * mix);
}

- (void)limitWaitingInk:(CGFloat)weakest light:(BOOL)light {
    UILabel *glyph = _dimLetters.firstObject ?: (UILabel *)_dim;
    CGFloat r, g, b, alpha;
    [glyph.textColor getRed:&r green:&g blue:&b alpha:&alpha];
    CGFloat strength = inkStrength(r, g, b, light) * alpha;
    CGFloat limit = kWaitingCeiling * weakest;
    if (strength > limit) colorGlyphs(_dim, [glyph.textColor colorWithAlphaComponent:limit / strength], NO);
}

- (void)applyDrawingStyle:(SGRLyricsDrawingStyle)style voice:(UIColor *)voice palette:(SGRThemePalette *)palette tuned:(BOOL)tuned {
    if (voice && !palette) {
        colorGlyphs(_dim, voice, NO);
        if (style == SGRLyricsDrawingAppleMusic || style == SGRLyricsDrawingOutline) colorGlyphs(_lit, voice, NO);
    }
    BOOL lightPalette = palette != nil;
    CGFloat weakest = 1;
    if (tuned && palette && (style == SGRLyricsDrawingAppleMusic || style == SGRLyricsDrawingOutline)) {
        UIColor *primary = sungStop(palette.primary, YES, &weakest);
        if (primary != palette.primary) colorGlyphs(_lit, primary, NO);
        [self limitWaitingInk:weakest light:YES];
    }
    if (style == SGRLyricsDrawingAppleMusic) return;
    _drawingStyle = style;
    _styleAccent = palette.accent ?: voice ?: SGRAccent();
    if (style == SGRLyricsDrawingOutline) {
        colorGlyphs(_dim, nil, YES);
        return;
    }
    if (style == SGRLyricsDrawingNeon) {
        if (tuned) {
            _styleAccent = sungStop(_styleAccent, lightPalette, &weakest);
            [self limitWaitingInk:weakest light:lightPalette];
        }
        colorGlyphs(_lit, _styleAccent, NO);
        return;
    }
    // Keep the original glyph views (and their letter-wave transforms) as a mask. The existing
    // feathered karaoke sweep still masks the outer view, independently of the ink inside it.
    UIView *glyphs = _lit;
    [glyphs removeFromSuperview];
    glyphs.layer.mask = nil;
    glyphs.hidden = NO;
    _lit = [[UIView alloc] initWithFrame:self.bounds];
    [self trim];
    [self addSubview:_lit];
    CGFloat pad = _font.pointSize * 0.3;
    _ink = [CAGradientLayer layer];
    _ink.frame = CGRectInset(self.bounds, -pad, -pad);
    _inkMask = [[UIView alloc] initWithFrame:_ink.bounds];
    glyphs.frame = CGRectOffset(self.bounds, pad, pad);
    [_inkMask addSubview:glyphs];
    _ink.mask = _inkMask.layer;
    UIColor *light = [_styleAccent colorWithAlphaComponent:1];
    BOOL white = !palette && [voice isEqual:UIColor.whiteColor];
    UIColor *shine = palette.primary ?: UIColor.whiteColor;
    if (white) light = [UIColor colorWithWhite:0.9 alpha:1];
    UIColor *end = light;
    if (style == SGRLyricsDrawingAurora) {
        CGFloat hue = 0, saturation = 0, brightness = 0, alpha = 0;
        [light getHue:&hue saturation:&saturation brightness:&brightness alpha:&alpha];
        UIColor *other = [UIColor colorWithHue:fmod(hue + 0.18, 1) saturation:MAX(0.45, saturation)
                                   brightness:MAX(0.85, brightness) alpha:1];
        end = palette.secondary ?: (white ? light : other);
        _ink.startPoint = CGPointMake(0, 0);
        _ink.endPoint = CGPointMake(1, 1);
    } else {
        _ink.locations = @[@0, @0.5, @1];
        _ink.startPoint = CGPointMake(0, 0.5);
        _ink.endPoint = CGPointMake(1, 0.5);
    }
    if (tuned) {
        light = sungStop(light, lightPalette, &weakest);
        shine = sungStop(shine, lightPalette, &weakest);
        end = sungStop(end, lightPalette, &weakest);
        [self limitWaitingInk:weakest light:lightPalette];
    }
    _ink.colors = @[(id)light.CGColor, (id)shine.CGColor, (id)end.CGColor];
    [_lit.layer addSublayer:_ink];
}

// The cursor is in line units and the feathered edge is centered on it, so the edge runs on through
// the space into the next word instead of starting over at each one. Right to left, the mask is the
// same one turned around: white from the word's right edge, the feather `local` in from it. The white
// runs kGlowReach past the word on each side, and the edge follows the cursor that far past it, so a
// word's glow is cut only where the sweep has not reached yet.
- (void)fillTo:(CGFloat)cursor {
    CGFloat width = self.bounds.size.width, height = self.bounds.size.height;
    CGFloat full = width + _glowReach + _fillEdge / 2;
    CGFloat local = MAX(-_fillEdge / 2, MIN(full, cursor - _offset));
    if (local == _filled) return;
    _filled = local;
    CGFloat lit = width + 2 * _glowReach;
    CGFloat left = _rightToLeft ? width - local - _fillEdge / 2 : local - _fillEdge / 2 - lit;
    _fill.frame = CGRectMake(left, -_glowReach, lit + _fillEdge, height + 2 * _glowReach);
    [self trim];
}

// Even a fully transparent mask costs a compositor pass. Keep only the partially lit words masked.
- (void)trim {
    BOOL glowing = _glow > 0;
    _lit.hidden = !glowing && _filled <= -_fillEdge / 2;
    CGFloat reach = glowing ? _glowReach : _litReach;
    BOOL clear = _filled >= self.bounds.size.width + reach + _fillEdge / 2 - 0.01;
    CALayer *mask = clear ? nil : _fill;
    if (_lit.layer.mask != mask) _lit.layer.mask = mask;
}

// Filled to the end, the mask is white over the word and kGlowReach past it on every side, so the word is drawn the
// same without it, and without the offscreen pass a mask costs every frame for every word of a plain page in sight.
- (void)showWhole {
    _lit.hidden = NO;
    _lit.alpha = 1;
    [self fillTo:CGFLOAT_MAX];
}

- (void)prepareMotion:(SGRLyricsMotion)motion cadence:(double)cadence backing:(BOOL)backing estimated:(BOOL)estimated {
    double duration = MAX(0, _riseEnd - _riseStart);
    double space = smoothstep(cadence / kOpenCadenceMs);
    double held = smoothstep(duration / kGlowFullMs);
    double emphasis = (kDenseShare + (1 - kDenseShare) * space)
                    * (kShortShare + (1 - kShortShare) * smoothstep(duration / kGlowFromMs));
    if (backing) emphasis *= kBackingMotion;
    if (estimated) emphasis *= kEstimatedMotion;
    _attackMs = MIN(duration + kFloatLeadMs, kFastRiseMs + (kHeldRiseMs - kFastRiseMs) * emphasis);
    _waveHeight *= emphasis;
    if (motion == SGRLyricsMotionExpressive && !estimated) emphasis *= 1 + held;
    _settleMs = kFastSettleMs + (kGlowFadeMs - kFastSettleMs) * emphasis;
    _peakLift = kLift * emphasis;
    _growth = estimated ? 0 : MIN(kPeakGrowth * emphasis, 2 * kMaxEdgeGrowth / MAX(1, self.bounds.size.width));
}

- (void)floatAt:(double)ms reduced:(BOOL)reduced {
    // One clock for the whole sung run, including a paused song and a looping preview. No extra
    // display link, animation objects, colors or arrays are made on a frame.
    if (_drawingStyle == SGRLyricsDrawingShimmer && !reduced) {
        // The band runs on one clock at 0.5 pt/ms, its position the word's place along the run taken off:
        // `across` is already the band's offset within the word, so every word sees it pass and a band
        // crossing into the next word lines up with it.
        CGFloat across = fmod(MAX(0, ms) * 0.5 - _offset, 1200) - 300;
        CGFloat width = MAX(1, _ink.bounds.size.width);
        CGFloat start = (across + _font.pointSize * 0.3) / width;
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        _ink.startPoint = CGPointMake(_rightToLeft ? 1 - start : start, 0.5);
        _ink.endPoint = CGPointMake(_rightToLeft ? 1 - start - 300 / width : start + 300 / width, 0.5);
        [CATransaction commit];
    }
    [self glowAt:ms];
    if (reduced) {
        if (_lift || _litLetters) [self land];
        return;
    }
    [self waveAt:ms];
    double elapsed = MAX(0, ms - _riseStart + kFloatLeadMs);
    CGFloat lift, scale = 1;
    if (_attackMs) {
        double envelope = smoothstep(elapsed / _attackMs) * (1 - smoothstep((ms - _riseEnd) / _settleMs));
        lift = _peakLift * envelope;
        scale += _growth * envelope;
    } else {
        double x = elapsed / MAX(_riseEnd - _riseStart, kFloatMinMs) * 5;
        lift = round(kLift * (1 - (1 + x) * exp(-x)) * 8) / 8;
    }
    if (lift == _lift) return;
    _lift = lift;
    self.transform = CGAffineTransformMake(scale, 0, 0, scale, 0, -lift * _rise);
}

- (double)nextMotionAt:(double)ms {
    if (_drawingStyle == SGRLyricsDrawingShimmer && !SGRReduceMotion()) return ms;
    double begin = _riseStart - kFloatLeadMs;
    if (_litLetters && !_whole) begin = MIN(begin, _heldStart - kWaveLead * (_heldEnd - _heldStart));
    if (ms < begin) return begin;
    if (!_whole && ms < _heldEnd + MAX(kGlowFadeMs, _settleMs)) return ms;
    // Only the original spring is asymptotic.
    if (!_attackMs && _lift != kLift && !SGRReduceMotion()) return ms;
    return INFINITY;
}

// How strongly a held word glows and waves: from a quarter for the shortest that does, to all of it.
static double heldStrength(double held) {
    return MIN(1, (held - kGlowFromMs) / (kGlowFullMs - kGlowFromMs) + 0.25);
}

// A held word glows, the more the longer it is held: white light around the lit part of it, since the
// sweep's mask cuts the shadow too, kGlowReach out from the lit part. Most words are too short to glow,
// and theirs is never drawn.
- (void)glowAt:(double)ms {
    double held = _heldEnd - _heldStart;
    CGFloat glow = 0;
    if (held >= kGlowFromMs && !_whole && _glowScale > 0) {
        double strength = heldStrength(held);
        double envelope = ms < _heldStart ? 0
                        : ms <= _heldEnd ? (ms - _heldStart) / held
                        : MAX(0, 1 - (ms - _heldEnd) / kGlowFadeMs);
        glow = round(strength * envelope * 50) / 50;   // steps of 2 %, so most frames change nothing
    }
    BOOL neon = _drawingStyle == SGRLyricsDrawingNeon;
    if (neon && ms >= _riseStart) glow = MAX(glow, 0.65);
    if (glow == _glow) return;
    _glow = glow;
    CALayer *layer = _lit.layer;
    layer.shadowColor = (neon ? _styleAccent : UIColor.whiteColor).CGColor;
    layer.shadowOffset = CGSizeZero;
    layer.shadowRadius = kGlowRadius * (0.5 + glow / 2) * (0.75 + _glowScale / 4) * _spread;
    layer.shadowOpacity = MIN(1, kGlowOpacity * glow * _glowScale);
    [self trim];
}

// Each letter comes up on a smoothstep as the sweep nears it and stays up while the word is held, so a
// crest runs through the word with the sweep; once it is sung they all come down as the glow fades.
- (void)waveAt:(double)ms {
    if (!_litLetters || _whole) return;
    double held = _heldEnd - _heldStart, along = (ms - _heldStart) / held;
    double fade = ms <= _heldEnd ? 1 : MAX(0, 1 - (ms - _heldEnd) / kGlowFadeMs);
    CGFloat height = _waveHeight * heldStrength(held) * fade * _waveScale;
    for (NSUInteger i = 0; i < _litLetters.count; i++) {
        double p = MAX(0, MIN(1, (along - _letterAt[i] + kWaveLead) / kWaveSpan));
        CGFloat lift = round(height * p * p * (3 - 2 * p) * 4) / 4;   // quarter points, so most frames change nothing
        if (lift == _letterLift[i]) continue;
        _letterLift[i] = lift;
        CGAffineTransform up = CGAffineTransformMakeTranslation(0, -lift);
        _litLetters[i].transform = up;
        _dimLetters[i].transform = up;
    }
}

- (void)settle {
    [self land];
    [self unglow];
}

- (void)land {
    if (_lift) {
        _lift = 0;
        self.transform = CGAffineTransformIdentity;
    }
    for (NSUInteger i = 0; i < _litLetters.count; i++) {
        if (!_letterLift[i]) continue;
        _letterLift[i] = 0;
        _litLetters[i].transform = CGAffineTransformIdentity;
        _dimLetters[i].transform = CGAffineTransformIdentity;
    }
}

- (void)unglow {
    _glow = 0;
    _lit.layer.shadowOpacity = 0;
    [self trim];
}

@end

#pragma mark - a sweep

typedef struct {
    double ms, x, slope;
} SGSweepKnot;

// One run of words lit by one sweep: a line's own, or its pronunciation's, each timed by its own words.
// A whole one lights every word of the run at once from `start`, for a run whose words are not timed.
@interface SGRKaraokeSweep : NSObject
@property (nonatomic, readonly) NSArray<SGRKaraokeWordView *> *words;
- (instancetype)initWithWords:(NSArray<SGRKaraokeWordView *> *)words wholeFrom:(double)start;
- (void)showTime:(double)ms;
@end

@implementation SGRKaraokeSweep {
    SGSweepKnot *_knots;
    NSUInteger _knotCount;
    BOOL _whole;
}

// start: NAN to sweep the words by their own times.
- (instancetype)initWithWords:(NSArray<SGRKaraokeWordView *> *)words wholeFrom:(double)start {
    if (!(self = [super init])) return nil;
    _words = words;
    _whole = !isnan(start);
    if (_whole) {
        for (SGRKaraokeWordView *word in words) {
            word.whole = YES;
            word.riseStart = start;
            word.riseEnd = start + kWholeRiseMs;
        }
        return self;
    }
    [self buildSweep];
    return self;
}

- (void)dealloc {
    free(_knots);
}

static double secant(SGSweepKnot *knots, NSUInteger i) {
    return (knots[i + 1].x - knots[i].x) / (knots[i + 1].ms - knots[i].ms);
}

// The fill cursor reaches each word's left edge as the word starts and clears the last word as it
// ends, on a monotone cubic through those points, so the pace changes between words without a kink.
- (void)buildSweep {
    _knots = calloc(_words.count + 1, sizeof(SGSweepKnot));
    if (!_words.count) return;
    for (NSUInteger i = 0; i <= _words.count; i++) {
        SGRKaraokeWordView *word = _words[MIN(i, _words.count - 1)];
        double ms = i < _words.count ? word.word.start : word.word.end;
        double x = i == 0 ? -word.fillEdge / 2 : i < _words.count ? word.offset : word.offset + word.bounds.size.width + word.litReach + word.fillEdge / 2;
        if (_knotCount && ms <= _knots[_knotCount - 1].ms) {
            _knots[_knotCount - 1].x = x;
            continue;
        }
        _knots[_knotCount++] = (SGSweepKnot){ms, x, 0};
    }
    // Fritsch-Carlson slopes: capped so the cursor never runs backwards or overshoots a word.
    for (NSUInteger k = 0; k < _knotCount; k++) {
        BOOL first = k == 0, last = k + 1 == _knotCount;
        if (first && last) break;
        if (first || last) {
            _knots[k].slope = secant(_knots, first ? 0 : k - 1);
            continue;
        }
        double before = secant(_knots, k - 1), after = secant(_knots, k);
        double h0 = _knots[k].ms - _knots[k - 1].ms, h1 = _knots[k + 1].ms - _knots[k].ms;
        _knots[k].slope = MIN(MIN(2 * before, 2 * after), (before * h1 + after * h0) / (h0 + h1));
    }
}

- (CGFloat)cursorAt:(double)ms {
    if (!_knotCount) return -CGFLOAT_MAX;
    if (ms <= _knots[0].ms) return _knots[0].x;
    if (_knotCount == 1 || ms >= _knots[_knotCount - 1].ms) return _knots[_knotCount - 1].x;
    NSUInteger k = 0;
    while (ms >= _knots[k + 1].ms) k++;
    SGSweepKnot a = _knots[k], b = _knots[k + 1];
    double h = b.ms - a.ms, u = (ms - a.ms) / h, u2 = u * u, u3 = u2 * u;
    return (2 * u3 - 3 * u2 + 1) * a.x + (u3 - 2 * u2 + u) * h * a.slope
         + (3 * u2 - 2 * u3) * b.x + (u3 - u2) * h * b.slope;
}

- (void)showTime:(double)ms {
    // A whole run is only ever shown while its line is sung, so it is lit throughout.
    CGFloat cursor = _whole ? CGFLOAT_MAX : [self cursorAt:ms];
    BOOL reduced = SGRReduceMotion();
    for (SGRKaraokeWordView *word in _words) {
        [word fillTo:cursor];
        [word floatAt:ms reduced:reduced];
    }
}

- (double)nextMotionAt:(double)ms {
    double next = INFINITY;
    if (_knotCount > 1 && ms < _knots[_knotCount - 1].ms) {
        next = MAX(ms, _knots[0].ms);   // the cubic also moves *between* word clocks
    }
    for (SGRKaraokeWordView *word in _words) {
        if (next == ms) break;
        next = MIN(next, [word nextMotionAt:ms]);
        if (_whole) break;   // same float, drawing style and start for the whole run
    }
    return next;
}

@end

#pragma mark - a line

@implementation SGRKaraokeLineView {
    SGRLyricsLook _look;
    CGFloat _backingAlpha;
    SGRThemePalette *_playerPalette;
    NSArray<SGRKaraokeSweep *> *_sweeps;   // the line's words, then their pronunciation's where shown
    NSArray<SGRKaraokeWordView *> *_words;   // every word of both
    NSArray<SGRKaraokeWordView *> *_lyricWords;
    NSArray<NSArray<UIView *> *> *_departing;
    UIImageView *_bubble;
    CAShapeLayer *_underline;
    UILabel *_translation, *_note;
    NSArray<UILabel *> *_furigana;   // the readings over the line's kanji, lit with the line
    NSUInteger _generation;
    SGRKaraokeLineView *_backing;
    double _backingStart, _backingEnd;
    NSArray<UIView *> *_afterBacking;
    NSString *_withoutBacking, *_withBacking;
    BOOL _backingCollapsed, _backingFinished, _outlineCompleted;
    BOOL _contrast;
    NSArray<UIAccessibilityCustomAction *> *_meaningActions;   // VoiceOver's Meaning, while the line has one
    // How bright the texts set apart are, waiting and sung, from the style.
    CGFloat _translationDim, _translationLit, _spokenDim, _spokenLit, _noteDim, _noteLit;
    BOOL _blurs;              // made to blur with its distance from what is sung
    NSUInteger _blurTurn;     // only the last ease may retire the filter or cache its output
}

#if SG_CLOVER
@synthesize lyricGlyphs = _lyricGlyphs;
- (NSArray<UIView *> *)lyricWords { return _lyricWords; }

// The lit run owns its sweep mask; ruby labels ride the word, outside both glyph runs.
- (NSArray<UIView *> *)lyricGlyphs {
    if (!_lyricGlyphs) {
        NSMutableArray *runs = [NSMutableArray arrayWithCapacity:_lyricWords.count];
        for (SGRKaraokeWordView *word in _lyricWords) {
            UIView *glyphs = [[UIView alloc] initWithFrame:word.bounds];
            [word insertSubview:glyphs atIndex:0];
            [glyphs addSubview:word.dim];
            [glyphs addSubview:word.lit];
            [runs addObject:glyphs];
        }
        _lyricGlyphs = runs;
    }
    return _lyricGlyphs;
}
#endif

// VoiceOver's actions on the line: Meaning first where it has one, then Copy line, Share line, Share as card and Edit
// line, each the menu's own item. A line with nothing to copy, and a backing row, offer none.
- (CGFloat)studyRowHeight {
    return _lyricWords.count ? _lyricWords.firstObject.bounds.size.height + ceil(kLift * 2 * _look.rise + kMaxEdgeGrowth) : 0;
}

- (void)showStudyRowAt:(double)ms {
    SGRKaraokeWordView *current = _lyricWords.firstObject;
    for (SGRKaraokeWordView *word in _lyricWords) {
        if (word.word.start > ms) break;
        current = word;
    }
    CGRect bounds = self.bounds;
    bounds.size.height = self.studyRowHeight;
    bounds.origin.y = current.center.y + current.bounds.size.height / 2 - bounds.size.height;
    if (CGRectEqualToRect(self.bounds, bounds)) return;
    self.bounds = bounds;
    self.clipsToBounds = YES;
    // Adjacent rows share leading; don't let the preceding row's descenders show above this one.
    for (UIView *child in self.subviews) child.hidden = child.center.y != current.center.y;
}

- (void)restoreStudyRows:(CGFloat)trim {
    CGRect bounds = self.bounds;
    bounds.origin.y = 0;
    bounds.size.height += trim;
    self.bounds = bounds;
    self.clipsToBounds = NO;
    for (UIView *child in self.subviews) child.hidden = NO;
}

- (NSUInteger)sourceOffsetAt:(CGPoint)point {
    NSUInteger offset = 0;
    for (NSUInteger i = 0; i < _lyricWords.count; i++) {
        SGKaraokeWord *word = _lyricWords[i].word;
        if (offset && !word.joined) offset++;
        UIView *glyph = _lyricWords[i];
        CGRect frame = (glyph.layer.presentationLayer ?: glyph.layer).frame;
        if (CGRectContainsPoint(frame, point) && word.text.length) {
            CGFloat fraction = (point.x - CGRectGetMinX(frame)) / CGRectGetWidth(frame);
            if (SGRKaraokeReadsRightToLeft(word.text)) fraction = 1 - fraction;
            return offset + MIN(word.text.length - 1, (NSUInteger)(fraction * word.text.length));
        }
        offset += word.text.length;
    }
    return NSNotFound;
}

- (void)buildActions {
    NSString *text = heldLineText(self.line);
    if (!text.length || !self.copyText || !self.isAccessibilityElement) {
        self.accessibilityCustomActions = nil;
        return;
    }
    NSMutableArray<UIAccessibilityCustomAction *> *actions = [NSMutableArray array];
    [actions addObjectsFromArray:_meaningActions];
    __weak SGRKaraokeLineView *weakSelf = self;
    if (self.studyText) [actions addObject:[[UIAccessibilityCustomAction alloc]
        initWithName:SGL(@"settings.lyrics.study.title", @"Word study") actionHandler:^BOOL(UIAccessibilityCustomAction *action) {
            SGRKaraokeLineView *line = weakSelf;
            return line.studyText ? line.studyText() : NO;
        }]];
    [actions addObject:[[UIAccessibilityCustomAction alloc]
        initWithName:SGL(@"settings.lyrics.hold.copy.line", @"Copy line") actionHandler:^BOOL(UIAccessibilityCustomAction *action) {
            SGRKaraokeLineView *line = weakSelf;
            return line.copyText ? line.copyText() : NO;
        }]];
    [actions addObject:[[UIAccessibilityCustomAction alloc]
        initWithName:SGL(@"settings.lyrics.hold.share.line", @"Share line") actionHandler:^BOOL(UIAccessibilityCustomAction *action) {
            SGRKaraokeLineView *line = weakSelf;
            return line.shareText ? line.shareText() : NO;
        }]];
    [actions addObject:[[UIAccessibilityCustomAction alloc]
        initWithName:SGL(@"settings.lyrics.hold.card.line", @"Share as card") actionHandler:^BOOL(UIAccessibilityCustomAction *action) {
            SGRKaraokeLineView *line = weakSelf;
            return line.shareCard ? line.shareCard() : NO;
        }]];
    [actions addObject:[[UIAccessibilityCustomAction alloc]
        initWithName:SGL(@"settings.lyrics.hold.edit.line", @"Edit line") actionHandler:^BOOL(UIAccessibilityCustomAction *action) {
            SGRKaraokeLineView *line = weakSelf;
            return line.editText ? line.editText() : NO;
        }]];
    self.accessibilityCustomActions = actions;
}

// A sweep's word views, each put where the layout has it and told where it sits along the sweep.
// start: NAN for words timed one by one, else when the run lights up whole. waiting: the words' brightness until sung.
- (SGRKaraokeSweep *)sweepOf:(NSArray<SGKaraokeWord *> *)words font:(UIFont *)font waiting:(CGFloat)waiting sung:(CGFloat)sung
                      frames:(NSArray<NSValue *> *)frames offsets:(NSArray<NSNumber *> *)offsets spans:(NSArray<NSValue *> *)spans
                   wholeFrom:(double)start drawingStyle:(SGRLyricsDrawingStyle)drawingStyle voice:(UIColor *)voice rhyme:(NSRange)rhyme {
    if (!words.count || frames.count != words.count) return nil;
    BOOL rightToLeft = SGRKaraokeReadsRightToLeft([[words valueForKey:@"text"] componentsJoinedByString:@""]);
    NSMutableArray<SGRKaraokeWordView *> *views = [NSMutableArray arrayWithCapacity:words.count];
    NSUInteger offset = 0;
    for (NSUInteger i = 0; i < words.count; i++) {
        SGRKaraokeWordSpan span = {words[i].start, words[i].end, 0, 1};
        if (i < spans.count) [spans[i] getValue:&span];
        SGRKaraokeWordView *view = [[SGRKaraokeWordView alloc] initWithWord:words[i] font:font waiting:waiting sung:sung rightToLeft:rightToLeft palette:_playerPalette span:span look:_look];
        [view applyDrawingStyle:drawingStyle voice:voice palette:_playerPalette tuned:_look.waitingInk != 1];
        if (rhyme.length) {
            if (offset && !words[i].joined) ++offset;
            NSRange span = NSMakeRange(offset, words[i].text.length);
            NSRange part = NSIntersectionRange(rhyme, span);
            if (part.length) [view underlineRhyme:NSMakeRange(part.location - offset, part.length) contrast:_contrast];
            offset = NSMaxRange(span);
        }
        CGRect frame = frames[i].CGRectValue;
        view.center = CGPointMake(CGRectGetMidX(frame), CGRectGetMidY(frame));
        view.offset = offsets[i].doubleValue;
        [self addSubview:view];
        [views addObject:view];
    }
    return [[SGRKaraokeSweep alloc] initWithWords:views wholeFrom:start];
}

// When a run of the line lights up whole, or NAN to sweep it: only words the source timed are swept,
// unless the estimate is asked for.
static double wholeFrom(SGKaraokeLine *run, BOOL sweepsEstimates) {
    if (run.timing == SGKaraokeTimingWords || (run.timing == SGKaraokeTimingLine && sweepsEstimates)) return NAN;
    return run.start;
}

- (instancetype)initWithLine:(SGKaraokeLine *)line width:(CGFloat)width style:(SGRKaraokeStyle *)style under:(SGRKaraokeLineView *)under
                     blurred:(BOOL)blurred sweepsEstimates:(BOOL)sweepsEstimates {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;
    _line = line;
    self.isAccessibilityElement = under == nil;
    self.accessibilityLabel = SGKaraokeLineText(line);
    self.accessibilityTraits = UIAccessibilityTraitButton;
    BOOL backing = under != nil;
    SGRKaraokeLayout *layout = SGRKaraokeLayoutForLine(line, width, style, backing ? under.right : -1);
    _lyricBounds = layout.lyricFrames.count
        ? CGRectUnion(layout.lyricFrames.firstObject.CGRectValue, layout.lyricFrames.lastObject.CGRectValue)
        : CGRectMake(0, 0, width, layout.height);
    _right = layout.right;
    _playerPalette = style.playerPalette;
    _translationDim = style.translationDim;
    _look = style.look;
    _translationLit = style.translationLit;
    _spokenDim = style.spokenDim;
    _spokenLit = style.spokenLit;
    _noteDim = style.noteDim;
    _noteLit = style.noteLit;
    NSMutableArray<SGRKaraokeSweep *> *sweeps = [NSMutableArray array];
    _contrast = UIAccessibilityIsReduceTransparencyEnabled() || UIAccessibilityDarkerSystemColorsEnabled();
    SGRLyricsColorMode mode = SGRLyricsColorModeNow();
    UIColor *voice = SGRLyricsLineColor(line, backing, style.duet, mode, _contrast);
    BOOL tinted = voice && ![voice isEqual:UIColor.whiteColor];
    CGFloat waiting = _contrast ? 0.7 : tinted ? 0.49 : kDimAlpha;
    if (mode == SGRLyricsColorCover && tinted) waiting = _contrast ? 0.88 : 0.78;
    waiting = MIN(kWaitingCeiling, waiting * _look.waitingInk);
    NSRange rhyme = line.words.count ? style.rhymeRanges[line.words].rangeValue : NSMakeRange(0, 0);
    SGRKaraokeSweep *sung = [self sweepOf:layout.lyricWords font:style.lyrics waiting:waiting sung:1 frames:layout.lyricFrames
                                  offsets:layout.lyricOffsets spans:layout.lyricSpans wholeFrom:wholeFrom(line, sweepsEstimates)
                             drawingStyle:style.drawingStyle voice:voice rhyme:rhyme];
    SGLyricsPreparedExtras *extras = line.words.count ? style.extras[line.words] : nil;
    SGKaraokeLine *pronunciation = line.pronunciation ?: extras.pronunciation;
    SGRKaraokeSweep *spoken = [self sweepOf:layout.spokenWords font:style.pronunciation waiting:_spokenDim sung:style.spokenSung
                                     frames:layout.spokenFrames offsets:layout.spokenOffsets spans:layout.spokenSpans
                                  wholeFrom:wholeFrom(pronunciation, sweepsEstimates) drawingStyle:style.drawingStyle
                                      voice:mode == SGRLyricsColorWhite ? UIColor.whiteColor : nil rhyme:NSMakeRange(0, 0)];
    if (sung) [sweeps addObject:sung];
    if (spoken) [sweeps addObject:spoken];
    _sweeps = sweeps;
    SGRLyricsMotion motion = _look.motion;
    for (SGRKaraokeSweep *sweep in sweeps) {
        NSArray<SGRKaraokeWordView *> *words = sweep.words;
        if (motion == SGRLyricsMotionDefault || words.firstObject.whole) continue;
        SGKaraokeLine *run = sweep == sung ? line : pronunciation;
        for (NSUInteger i = 0; i < words.count; i++) {
            SGRKaraokeWordView *word = words[i];
            NSUInteger first = i, last = i;
            while (first > 0 && words[first].shareFrom > 0) first--;
            while (last + 1 < words.count && words[last + 1].shareFrom > 0) last++;
            double cadence = kOpenCadenceMs;
            if (first > 0) cadence = MIN(cadence, word.riseStart - words[first - 1].riseStart);
            if (last + 1 < words.count) cadence = MIN(cadence, words[last + 1].riseStart - word.riseStart);
            [word prepareMotion:motion cadence:cadence backing:backing estimated:run.timing != SGKaraokeTimingWords];
        }
    }
    _words = [sung.words ?: @[] arrayByAddingObjectsFromArray:spoken.words ?: @[]];
    _lyricWords = sung.words;

    if (!CGRectIsNull(layout.translation)) _translation = [self asideAt:layout.translation font:style.translation text:layout.translationRows alpha:_translationDim];
    if (!CGRectIsNull(layout.note)) _note = [self asideAt:layout.note font:style.note text:line.note alpha:_noteDim];
    if (style.furigana && !backing) _furigana = [self furiganaOver:sung.words font:style.furigana readings:extras.ruby width:width];
    if (layout.backingTop > 0) {
        _backing = [[SGRKaraokeLineView alloc] initWithLine:line.backing width:width style:style.backing under:self blurred:NO
                                            sweepsEstimates:sweepsEstimates];
        SGKaraokeLine *child = line.backing;
        _backingStart = child.start;
        _backingEnd = child.end > child.start ? child.end : INFINITY;
        // A container can outlast its last timed syllable. Untimed echoes follow the lead.
        if (child.timing == SGKaraokeTimingWords && child.words.lastObject.end > child.start && child.end > child.start) {
            _backingStart = MAX(child.start, child.words.firstObject.start);
            _backingEnd = MIN(child.end, child.words.lastObject.end);
        }
        _backingAlpha = MIN(1, (_contrast || _playerPalette ? 1 : kBackingAlpha) * _look.harmonyInk);
        _backing.alpha = _backingAlpha;
        _backing.frame = CGRectMake(0, layout.backingTop, width, _backing.bounds.size.height);
        NSMutableArray *after = [NSMutableArray array];
        for (UIView *child in self.subviews)
            if (child.center.y >= layout.backingTop) [after addObject:child];
        _afterBacking = after;
        [self addSubview:_backing];
    }
    NSMutableArray<NSString *> *asides = [NSMutableArray array];
    if (_translation.text.length) [asides addObject:line.translation];
    if (_note.text.length) [asides addObject:_note.text];
    if (layout.spokenFrames.count && pronunciation) [asides addObject:SGKaraokeLineText(pronunciation) ?: @""];
    if (line.backing) {
        _withoutBacking = [asides componentsJoinedByString:@". "];
        [asides addObject:SGKaraokeLineText(line.backing) ?: @""];
    }
    self.accessibilityValue = [asides componentsJoinedByString:@". "];
    if (line.backing) _withBacking = self.accessibilityValue;
    for (UIView *child in self.subviews) child.accessibilityElementsHidden = YES;
    self.frame = CGRectMake(0, 0, width, layout.height);

    // Scales toward the edge its text is aligned to, and a backing row rides its line's blur.
    if (backing) return self;
    self.layer.anchorPoint = CGPointMake(_right ? 1 : 0, 0.5);
    _blurs = blurred;
    return self;
}

static NSString *const kReflow = @"lyricReflow";
static NSString *const kReveal = @"lyricReveal";

static void restyleSpring(UIView *view, NSString *key, CGFloat from, CGFloat to) {
    if (from == to) return;
    BOOL move = key == kReflow;
    CASpringAnimation *spring = [CASpringAnimation animationWithKeyPath:move ? @"position.y" : @"opacity"];
    spring.additive = move;
    spring.fromValue = @(from);
    spring.toValue = @(to);
    spring.stiffness = 225;
    spring.damping = 26;
    spring.duration = spring.settlingDuration;
    [view.layer addAnimation:spring forKey:key];
}

- (CGFloat)displayedBaseline:(CGFloat)baseline projecting:(CGRect)rect frame:(CGRect *)frame {
    CALayer *layer = self.layer.presentationLayer;
    CGFloat pending = 0;
    if (!layer) {
        // A second publication can precede the first commit of the additive position spring.
        layer = self.layer;
        CABasicAnimation *move = (id)[layer animationForKey:kReflow];
        pending = [move.fromValue doubleValue];
    }
    *frame = CGRectOffset([layer convertRect:rect toLayer:layer.superlayer], 0, pending);
    return [layer convertPoint:CGPointMake(0, baseline) toLayer:layer.superlayer].y + pending;
}

- (void)removeDepartures {
    for (NSArray *group in _departing) {
        for (UIView *child in group) if (child.superview == self) [child removeFromSuperview];
    }
    _departing = nil;
}

- (void)finishRestyle {
    [self.layer removeAnimationForKey:kReflow];
    [self removeDepartures];
    for (UIView *child in self.subviews) {
        [child.layer removeAnimationForKey:kReflow];
        [child.layer removeAnimationForKey:kReveal];
    }
}

- (NSArray<NSArray<UIView *> *> *)restyleGroups {
    NSArray *spoken = [_words subarrayWithRange:NSMakeRange(_lyricWords.count, _words.count - _lyricWords.count)];
    return @[_translation ? @[_translation] : _departing[0] ?: @[],
             spoken.count ? spoken : _departing[1] ?: @[], _note ? @[_note] : _departing[2] ?: @[]];
}

- (void)transitionFromRow:(SGRKaraokeLineView *)old displacement:(CGFloat)dy baselineChange:(CGFloat)change {
    restyleSpring(self, kReflow, dy, 0);
    NSArray *previous = old.restyleGroups;
    NSArray *current = self.restyleGroups;
    NSMutableArray *departures = [NSMutableArray array];
    BOOL removing = NO;
    [CATransaction begin];
    __weak SGRKaraokeLineView *weakRow = self;
    [CATransaction setCompletionBlock:^{ [weakRow removeDepartures]; }];
    for (NSUInteger i = 0; i < current.count; ++i) {
        NSArray<UIView *> *before = previous[i], *after = current[i];
        [departures addObject:after.count ? @[] : before ?: @[]];
        NSArray<UIView *> *children = after.count ? after : before;
        for (NSUInteger j = 0; j < children.count; ++j) {
            UIView *child = children[j];
            UIView *source = j < before.count ? before[j] : nil;
            CALayer *shown = source.layer.presentationLayer;
            CGFloat y = source.center.y, alpha = source.alpha;
            if (shown) {
                y = shown.position.y;
                alpha = shown.opacity;
            } else if (source) {
                CABasicAnimation *move = (id)[source.layer animationForKey:kReflow];
                CABasicAnimation *fade = (id)[source.layer animationForKey:kReveal];
                y += [move.fromValue doubleValue];
                if (fade) alpha = [fade.fromValue doubleValue];
            }
            CGFloat lift = child.bounds.size.height / 2;
            if (!after.count) {
                removing = YES;
                [child.layer removeAnimationForKey:kReflow];
                [child.layer removeAnimationForKey:kReveal];
                [self insertSubview:child atIndex:0];
                child.center = CGPointMake(child.center.x, child.center.y + change - (child.alpha ? lift : 0));
                child.alpha = 0;
            }
            restyleSpring(child, kReflow, source ? y + change - child.center.y : -lift, 0);
            restyleSpring(child, kReveal, alpha, child.alpha);
        }
    }
    if (removing) _departing = departures;
    [CATransaction commit];
}

- (CGFloat)backingShiftForReveal:(BOOL)revealed room:(CGFloat)room {
    return _backingCollapsed == !revealed ? 0 : (revealed ? room : -room);
}

- (void)setBackingRevealed:(BOOL)revealed room:(CGFloat)room {
    _backing.accessibilityElementsHidden = !revealed;
    CGFloat delta = [self backingShiftForReveal:revealed room:room];
    if (!delta) return;
    _backingCollapsed = !revealed;
    CGRect bounds = self.bounds;
    bounds.size.height += delta;
    self.bounds = bounds;
    for (UIView *child in _afterBacking) child.center = CGPointMake(child.center.x, child.center.y + delta);
    _backing.alpha = revealed ? _backingAlpha : 0;
    _backing.transform = revealed ? CGAffineTransformIdentity : CGAffineTransformScale(CGAffineTransformMakeTranslation(0, -kBackingGap), 0.94, 0.94);
    self.accessibilityValue = revealed ? _withBacking : _withoutBacking;
}

- (BOOL)accessibilityActivate {
    return self.activate ? self.activate() : NO;
}

// The line's kanji with their readings set over them, each centered on the kanji it reads and no narrower than
// they are: furigana wider than their kanji spill to either side within the line's bounds. The readings are
// taken from the whole line, since a source timed by the line hands its words over a character or two at a time
// and a kanji read alone is read wrongly (夜 alone is よる, in 夜明け it is よ). A reading rides on the first
// word view of each row fragment, so it rises and waves with it, and dims and lights with the line.
- (NSArray<UILabel *> *)furiganaOver:(NSArray<SGRKaraokeWordView *> *)words font:(UIFont *)font readings:(NSArray<SGLyricsRuby *> *)readings width:(CGFloat)lineWidth {
    if (!words.count) return nil;
    // Where each word's text starts in the line's, as SGKaraokeLineText joins them.
    NSMutableString *text = [NSMutableString string];
    NSUInteger *starts = calloc(words.count, sizeof(NSUInteger));
    for (NSUInteger i = 0; i < words.count; i++) {
        SGKaraokeWord *word = words[i].word;
        if (text.length && !word.joined) [text appendString:@" "];
        starts[i] = text.length;
        [text appendString:word.text ?: @""];
    }
    NSMutableArray<UILabel *> *labels = [NSMutableArray array];
    for (SGLyricsRuby *ruby in readings) {
        if (NSMaxRange(ruby.range) > text.length || !ruby.reading.length) continue;
        // Finish each row independently instead of discarding everything after the first row.
        __block CGRect under = CGRectNull;
        __block SGRKaraokeWordView *first = nil;
        __block NSRange fragment = NSMakeRange(0, 0);
        void (^finish)(void) = ^{
            if (!first) return;
            NSString *reading = SGRKaraokeReadingFragment(ruby.reading, [text substringWithRange:ruby.range],
                NSMakeRange(fragment.location - ruby.range.location, fragment.length));
            if (!reading.length) return;
            CGFloat width = MIN(lineWidth, MAX(ceil([reading sizeWithAttributes:@{NSFontAttributeName: font}].width), ceil(under.size.width)));
            CGFloat x = MAX(0, MIN(CGRectGetMidX(under) - width / 2, lineWidth - width));
            CGRect frame = CGRectMake(x, CGRectGetMinY(under) - ceil(font.lineHeight), width, ceil(font.lineHeight));
            UILabel *label = [[UILabel alloc] initWithFrame:[self convertRect:frame toView:first]];
            label.text = reading;
            label.font = font;
            label.adjustsFontSizeToFitWidth = YES;
            label.textColor = _playerPalette.secondary ?: UIColor.whiteColor;
            label.textAlignment = NSTextAlignmentCenter;
            label.alpha = _playerPalette ? 1 : kDimAlpha;
            [first addSubview:label];
            [labels addObject:label];
        };
        for (NSUInteger i = 0; i < words.count; i++) {
            SGRKaraokeWordView *view = words[i];
            NSString *piece = view.word.text ?: @"";
            NSRange inWord = NSIntersectionRange(ruby.range, NSMakeRange(starts[i], piece.length));
            if (!inWord.length) continue;
            if (first && fabs(CGRectGetMinY(view.frame) - CGRectGetMinY(first.frame)) > 1) {
                finish();
                first = nil;
                under = CGRectNull;
            }
            fragment = first ? NSUnionRange(fragment, inWord) : inWord;
            if (!first) first = view;
            NSDictionary *attributes = @{NSFontAttributeName: view.font};
            CGFloat from = [[piece substringToIndex:inWord.location - starts[i]] sizeWithAttributes:attributes].width;
            CGFloat wide = [[piece substringWithRange:NSMakeRange(inWord.location - starts[i], inWord.length)] sizeWithAttributes:attributes].width;
            under = CGRectUnion(under, CGRectMake(CGRectGetMinX(view.frame) + from, CGRectGetMinY(view.frame), wide, 1));
        }
        finish();
    }
    free(starts);
    return labels;
}

// A text of the line set apart from its words, dim until the line is sung.
- (UILabel *)asideAt:(CGRect)frame font:(UIFont *)font text:(NSString *)text alpha:(CGFloat)alpha {
    UILabel *label = [[UILabel alloc] initWithFrame:frame];
    label.numberOfLines = 0;
    label.font = font;
    label.textColor = _playerPalette.secondary ?: UIColor.whiteColor;
    label.alpha = _playerPalette ? 1 : alpha;
    label.textAlignment = _right ? NSTextAlignmentRight : NSTextAlignmentLeft;
    label.text = text;
    [self addSubview:label];
    return label;
}

// Eases from wherever the blur is on screen, so a line coming into focus sharpens instead of snapping. The filter is on
// the line only while it blurs: at a radius of 0 it drew the line offscreen for nothing on every frame, as it did for
// the lines around what is sung and for every line while the page is browsed. It comes off once a sharpening ends.
- (void)refreshPowerMode {
    if (SGOptimizedModeActive()) {
        _blurTurn++;
        _blur = 0;
        [self.layer removeAnimationForKey:@"blur"];
        self.layer.filters = nil;
        self.layer.shouldRasterize = NO;
    }
    [_backing refreshPowerMode];
}

- (void)setBlur:(CGFloat)blur {
    if (SGOptimizedModeActive()) return;
    if (blur == _blur) return;
    id shown = [self.layer.presentationLayer valueForKeyPath:kBlurPath];
    CGFloat from = [shown isKindOfClass:NSNumber.class] ? [shown doubleValue] : _blur;
    _blur = blur;
    if (!_blurs) return;
    if (!self.layer.filters) {
        CAFilter *filter = [NSClassFromString(@"CAFilter") filterWithType:@"gaussianBlur"];
        if (!filter) return;
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        [filter setValue:@(from) forKey:@"inputRadius"];
        self.layer.filters = @[filter];
        [CATransaction commit];
    }
    NSUInteger turn = ++_blurTurn;
    [CATransaction begin];
    // A dim row moves over the backdrop without changing its pixels. Reuse the filtered
    // surface between eases, but never rasterize the sweep or a sharpening line.
    self.layer.shouldRasterize = NO;
    __weak SGRKaraokeLineView *weakSelf = self;
    [CATransaction setCompletionBlock:^{
        SGRKaraokeLineView *line = weakSelf;
        if (!line || line->_blurTurn != turn) return;
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        if (blur == 0) line.layer.filters = nil;
        else {
            line.layer.rasterizationScale = line.traitCollection.displayScale;
            line.layer.shouldRasterize = YES;
        }
        [CATransaction commit];
    }];
    [self.layer setValue:@(blur) forKeyPath:kBlurPath];
    CABasicAnimation *ease = [CABasicAnimation animationWithKeyPath:kBlurPath];
    ease.fromValue = @(from);
    ease.toValue = @(blur);
    ease.duration = 0.6;
    ease.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [self.layer addAnimation:ease forKey:@"blur"];
    [CATransaction commit];
}

- (void)setOutlineCompleted:(BOOL)completed {
    if (_outlineCompleted == completed) return;
    _outlineCompleted = completed;
    for (SGRKaraokeWordView *word in _words) colorGlyphs(word.dim, nil, !completed);
    [_backing setOutlineCompleted:completed];
}

- (void)setActive:(BOOL)active {
    if (active == _active) return;
    _active = active;
    self.accessibilityTraits = (self.accessibilityTraits & ~UIAccessibilityTraitSelected) | (active ? UIAccessibilityTraitSelected : 0);
    if (!active) {
        _backing.active = NO;
        _backingFinished = NO;
    }
    NSUInteger generation = ++_generation;
    if (_playerPalette) {
        UIColor *ink = active ? _playerPalette.primary : _playerPalette.secondary;
        _translation.textColor = _note.textColor = ink;
        for (UILabel *reading in _furigana) reading.textColor = ink;
    } else if (_translation || _note || _furigana.count) {
        [UIView animateWithDuration:active ? 0.3 : 0.5 delay:0 options:UIViewAnimationOptionBeginFromCurrentState animations:^{
            self->_translation.alpha = active ? self->_translationLit : self->_translationDim;
            self->_note.alpha = active ? self->_noteLit : self->_noteDim;
            for (UILabel *reading in self->_furigana) reading.alpha = active ? kTranslationLit : kDimAlpha;
        } completion:nil];
    }
    if (active) {
        NSMutableArray<SGRKaraokeWordView *> *whole = [NSMutableArray array];
        for (SGRKaraokeWordView *word in _words) {
            // Stop the landing without interrupting the row's spring on the word's position.
            [word.layer removeAnimationForKey:@"transform"];
            [word.lit.layer removeAllAnimations];
            word.lit.alpha = 1;
            [word fillTo:word.whole ? CGFLOAT_MAX : -CGFLOAT_MAX];
            [word settle];
            if (word.whole) [whole addObject:word];
        }
        // A line lit whole comes up to white together rather than popping on, as Apple Music's do.
        if (!whole.count) return;
        for (SGRKaraokeWordView *word in whole) word.lit.alpha = 0;
        [UIView animateWithDuration:kWholeFade delay:0 options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionAllowUserInteraction
                         animations:^{ for (SGRKaraokeWordView *word in whole) word.lit.alpha = 1; } completion:nil];
        return;
    }
    // A sung line fades back to dim rather than dropping its fill at once, and its words sink back
    // on a spring slow enough to still be seen doing it. A held word's glow is left on: the spring would
    // drop it in the first frame, and the lit word fading out takes it out with it.
    [UIView animateWithDuration:SGRReduceMotion() ? 0 : 0.9 delay:0 usingSpringWithDamping:1 initialSpringVelocity:0
                        options:UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        for (SGRKaraokeWordView *word in self->_words) [word land];
    } completion:nil];
    [UIView animateWithDuration:0.5 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        for (SGRKaraokeWordView *word in self->_words) word.lit.alpha = 0;
    } completion:^(BOOL finished) {
        if (generation != self->_generation) return;
        for (SGRKaraokeWordView *word in self->_words) {
            [word fillTo:-CGFLOAT_MAX];
            [word unglow];
            word.lit.hidden = YES;
            word.lit.alpha = 1;
        }
    }];
}

- (void)showTime:(double)ms {
    for (SGRKaraokeSweep *sweep in _sweeps) [sweep showTime:ms];
    if (!_backing) return;
    // Collapse fades the container; its completed ink must stay intact beneath that fade.
    BOOL lit = _active && ms >= _backingStart && (!_backingCollapsed || ms >= _backingEnd);
    if (_backing.active != lit) {
        [UIView performWithoutAnimation:^{ self->_backing.active = lit; }];
    }
    BOOL finished = lit && ms >= _backingEnd;
    if (finished && !_backingFinished) {
        for (SGRKaraokeWordView *word in _backing->_words) {
            [word settle];
            [word showWhole];
        }
    }
    _backingFinished = finished;
    if (lit && !finished) [_backing showTime:ms];
}

- (double)nextMotionAt:(double)ms {
    double next = INFINITY;
    for (SGRKaraokeSweep *sweep in _sweeps) {
        next = MIN(next, [sweep nextMotionAt:ms]);
        if (next == ms) return next;
    }
    if (!_backing || _backingCollapsed || ms >= _backingEnd) return next;
    if (ms < _backingStart) return MIN(next, _backingStart);
    return MIN(next, MIN(_backingEnd, [_backing nextMotionAt:ms]));
}

- (void)showPlain {
    self.accessibilityTraits = UIAccessibilityTraitStaticText;
    for (SGRKaraokeWordView *word in _words) [word showWhole];
    _translation.alpha = _playerPalette ? 1 : _translationLit;
    _note.alpha = _playerPalette ? 1 : _noteLit;
    for (UILabel *reading in _furigana) reading.alpha = _playerPalette ? 1 : kTranslationLit;
    [_backing showPlain];
}

- (CGRect)bubbleTarget {
    return _bubble ? CGRectInset(_bubble.frame, -kBubbleReach, -kBubbleReach) : CGRectNull;
}

- (void)markMeaning:(NSArray<SGLyricsMeaning *> *)meanings {
    // VoiceOver's Meaning comes before Copy and Share, as it does in the menu; without one the line offers the two.
    NSString *text = heldLineText(self.line);
    BOOL redact = self.corrected;
    _meaningActions = meanings.count && text.length ? @[[[UIAccessibilityCustomAction alloc]
        initWithName:SGL(@"settings.lyrics.hold.meaning", @"Meaning") actionHandler:^BOOL(UIAccessibilityCustomAction *action) {
            SGRShowMeaningsRedactingQuote(text, meanings, redact);
            return YES;
        }]] : nil;
    [self buildActions];
    [_bubble removeFromSuperview];
    _bubble = nil;
    [_underline removeFromSuperlayer];
    _underline = nil;
    if (!meanings.count || !_lyricWords.count) return;
    if (meanings.firstObject.author == SGLyricsMeaningByArtist) {
        // Beside the line's last row, on the side that faces into the page: after it for a line against the left
        // edge, before it, the quote mirrored, for one against the right (a second voice, or right to left), whose
        // far end is the screen's edge.
        SGRKaraokeWordView *last = _lyricWords.lastObject;
        CGFloat rowLeft = CGFLOAT_MAX, rowRight = -CGFLOAT_MAX;
        for (SGRKaraokeWordView *word in _lyricWords) {
            if (fabs(word.center.y - last.center.y) > 1) continue;
            rowLeft = MIN(rowLeft, word.center.x - word.bounds.size.width / 2);
            rowRight = MAX(rowRight, word.center.x + word.bounds.size.width / 2);
        }
        BOOL before = alignsRight(_line);
        CGFloat x = before ? rowLeft - kBubbleGap - kBubbleSide : rowRight + kBubbleGap;
        UIImage *glyph = [UIImage systemImageNamed:@"quote.opening" withConfiguration:
                          [UIImageSymbolConfiguration configurationWithPointSize:kBubbleGlyph weight:UIImageSymbolWeightBold]];
        if (before) glyph = glyph.imageWithHorizontallyFlippedOrientation;
        _bubble = [[UIImageView alloc] initWithImage:glyph];
        _bubble.contentMode = UIViewContentModeCenter;
        _bubble.tintColor = UIColor.blackColor;
        _bubble.backgroundColor = UIColor.whiteColor;
        _bubble.layer.cornerRadius = kBubbleSide / 2;
        _bubble.alpha = kBubbleAlpha;
        _bubble.frame = CGRectMake(x, last.center.y - kBubbleSide / 2, kBubbleSide, kBubbleSide);
        _bubble.isAccessibilityElement = YES;
        _bubble.accessibilityLabel = SGL(@"settings.lyricstools.meaning.artist", @"Meaning from the artist");
        [self addSubview:_bubble];
        return;
    }
    // One dotted stroke under each row the line's words wrap onto.
    UIBezierPath *path = [UIBezierPath bezierPath];
    CGFloat rowY = NAN, from = 0, to = 0;
    for (SGRKaraokeWordView *word in _lyricWords) {
        CGFloat bottom = word.center.y + word.bounds.size.height / 2 + kUnderlineDrop;
        CGFloat left = word.center.x - word.bounds.size.width / 2, right = left + word.bounds.size.width;
        if (bottom != rowY) {
            if (!isnan(rowY)) {
                [path moveToPoint:CGPointMake(from, rowY)];
                [path addLineToPoint:CGPointMake(to, rowY)];
            }
            rowY = bottom;
            from = left;
            to = right;
            continue;
        }
        from = MIN(from, left);
        to = MAX(to, right);
    }
    [path moveToPoint:CGPointMake(from, rowY)];
    [path addLineToPoint:CGPointMake(to, rowY)];
    _underline = [CAShapeLayer layer];
    _underline.path = path.CGPath;
    _underline.strokeColor = [(_playerPalette.primary ?: UIColor.whiteColor) colorWithAlphaComponent:kUnderlineAlpha].CGColor;
    _underline.lineWidth = kUnderlineWidth;
    _underline.lineCap = kCALineCapRound;
    _underline.lineDashPattern = @[@0, @5];
    [self.layer insertSublayer:_underline atIndex:0];
}

@end

#pragma mark - a break

// Local time on the dots' clock is this far into the break plus this, so no animation begins at 0,
// which Core Animation reads as "now".
static const CFTimeInterval kBreakEpoch = 1;

static double easeOutExpo(double p) {
    return p <= 0 ? 0 : p >= 1 ? 1 : 1 - pow(2, -10 * p);
}

@implementation SGRKaraokeBreakView {
    CALayer *_clock, *_group;
    CATextLayer *_word;
    NSArray<CALayer *> *_dots;
    NSInteger _start, _end;
    BOOL _reduced;
    CGFloat _side, _gap;
}

- (instancetype)initWithFont:(UIFont *)font {
    self = [super initWithFrame:CGRectMake(0, 0, 0, ceil(font.lineHeight))];
    if (!self) return nil;
    self.userInteractionEnabled = NO;
    _side = round(font.pointSize * kDotShare);
    _gap = round(font.pointSize * kDotGapShare);
    _clock = [CALayer layer];
    _group = [CALayer layer];
    _group.bounds = CGRectMake(0, 0, 3 * _side + 2 * _gap, _side);
    NSMutableArray<CALayer *> *dots = [NSMutableArray array];
    for (NSUInteger i = 0; i < 3; i++) {
        CALayer *dot = [CALayer layer];
        dot.frame = CGRectMake(i * (_side + _gap), 0, _side, _side);
        dot.cornerRadius = _side / 2;
        dot.opacity = kDimAlpha;
        [_group addSublayer:dot];
        [dots addObject:dot];
    }
    _dots = dots;
    // The name rides in the dots' group, so it breathes, swells and fades with them on their timeline.
    _word = [CATextLayer layer];
    // The system font by the font object itself: a CATextLayer handed the name of the system font finds no font
    // by that name and draws in Times.
    UIFont *labelFont = [UIFont systemFontOfSize:round(font.pointSize * kBreakLabelShare) weight:UIFontWeightSemibold];
    _word.font = (__bridge CFTypeRef)labelFont;
    _word.fontSize = labelFont.pointSize;
    _word.opacity = kDimAlpha;
    _word.contentsScale = UIScreen.mainScreen.scale;
    _word.hidden = YES;
    [_group addSublayer:_word];
    _group.opacity = 0;
    [_clock addSublayer:_group];
    [self.layer addSublayer:_clock];
    return self;
}

- (void)setInk:(UIColor *)ink {
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (CALayer *dot in _dots) dot.backgroundColor = ink.CGColor;
    _word.foregroundColor = ink.CGColor;
    [CATransaction commit];
}

- (void)setLabel:(NSString *)label {
    _label = [label copy];
    _word.hidden = !label.length;
    _word.string = label;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    // The name follows the dots, on the side the line after them reads toward, its baseline on their middle.
    CGFloat dots = 3 * _side + 2 * _gap, wide = 0;
    if (_label.length) {
        UIFont *font = [UIFont systemFontOfSize:_word.fontSize weight:UIFontWeightSemibold];
        CGSize text = [_label sizeWithAttributes:@{NSFontAttributeName: font}];
        wide = ceil(text.width) + _gap * 2;
        _word.alignmentMode = _rightToLeft ? kCAAlignmentRight : kCAAlignmentLeft;
        _word.frame = CGRectMake(_rightToLeft ? 0 : dots + _gap * 2, (_side - ceil(font.lineHeight)) / 2, ceil(text.width), ceil(font.lineHeight));
        for (NSUInteger i = 0; i < _dots.count; i++)
            _dots[i].frame = CGRectMake((_rightToLeft ? wide : 0) + i * (_side + _gap), 0, _side, _side);
    }
    _group.bounds = CGRectMake(0, 0, dots + wide, _side);
    CGSize size = self.bounds.size, group = _group.bounds.size;
    _clock.frame = self.bounds;
    _group.position = CGPointMake(_right ? size.width - group.width / 2 : group.width / 2, size.height / 2);
    [CATransaction commit];
}

- (void)setRight:(BOOL)right {
    if (right == _right) return;
    _right = right;
    [self setNeedsLayout];
}

// The break's whole run, sampled the way the numbers above describe it: densely where the dots come
// and go, every fifth of a second through the slow breath between.
- (void)playFrom:(NSInteger)start to:(NSInteger)end {
    _start = start;
    _end = end;
    [_group removeAllAnimations];
    for (CALayer *dot in _dots) [dot removeAllAnimations];
    double length = (end - start) / 1000.0;
    double exitAt = MAX(kBreakWait + kBreakIn, length - kBreakCollapse - kBreakOut), over = exitAt + kBreakOut;
    _reduced = SGRReduceMotion();
    NSMutableArray<NSNumber *> *times = [NSMutableArray array], *scales = [NSMutableArray array], *alphas = [NSMutableArray array];
    void (^sample)(double) = ^(double t) {
        double cycle = 2 * kBreathHalf, phase = fmod(t + kBreathHalf - fmod(exitAt, cycle) + cycle, cycle);
        double low = (1 - cos(M_PI * phase / kBreathHalf)) / 2;
        double scale = (kBreathHigh + (kBreathLow - kBreathHigh) * low) * easeOutExpo((t - kBreakWait) / kBreakIn);
        double alpha = MAX(0, MIN(1, (t - kBreakWait) / kBreakFadeIn));
        if (t >= exitAt) {
            double p = (t - exitAt) / kBreakOut;
            BOOL swelling = p <= kBreakSwellShare;
            double eased = smoothstep(swelling ? p / kBreakSwellShare : (p - kBreakSwellShare) / (1 - kBreakSwellShare));
            scale = swelling ? kBreathLow + (kBreakSwell - kBreathLow) * eased : kBreakSwell * (1 - eased);
            alpha = swelling ? 1 : 1 - eased;
        }
        [times addObject:@(t / over)];
        [scales addObject:@(MAX(scale, 0.001))];
        [alphas addObject:@(alpha)];
    };
    for (double t = 0; t < kBreakWait + kBreakIn; t += 0.025) sample(t);
    for (double t = kBreakWait + kBreakIn; t < exitAt; t += 0.2) sample(t);
    for (double t = exitAt; t < over; t += 0.02) sample(t);
    sample(over);

    CAKeyframeAnimation *scale = [CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
    CAKeyframeAnimation *alpha = [CAKeyframeAnimation animationWithKeyPath:@"opacity"];
    scale.values = scales;
    alpha.values = alphas;
    for (CAKeyframeAnimation *run in @[scale, alpha]) {
        if (_reduced && run == scale) continue;
        run.keyTimes = times;
        run.duration = over;
        run.beginTime = kBreakEpoch;
        run.fillMode = kCAFillModeBoth;
        run.removedOnCompletion = NO;
        run.preferredFrameRateRange = lyricsFrameRate();
        [_group addAnimation:run forKey:run.keyPath];
    }
    // Count back from the exit so even the last cue has a full beat before the handoff.
    for (NSUInteger i = 0; i < _dots.count; i++) {
        CABasicAnimation *fill = [CABasicAnimation animationWithKeyPath:@"opacity"];
        fill.fromValue = @(kDimAlpha);
        fill.toValue = @1;
        NSUInteger beats = _rightToLeft ? i + 1 : _dots.count - i;
        fill.beginTime = kBreakEpoch + exitAt - beats * kCueSpacing;
        fill.duration = kCueFade;
        fill.fillMode = kCAFillModeBoth;
        fill.removedOnCompletion = NO;
        fill.preferredFrameRateRange = lyricsFrameRate();
        [_dots[i] addAnimation:fill forKey:@"fill"];
    }
}

- (void)showTime:(double)ms running:(BOOL)running at:(CFTimeInterval)shown {
    if (_reduced != SGRReduceMotion()) [self playFrom:_start to:_end];
    double local = kBreakEpoch + (ms - _start) / 1000.0;
    BOOL stopped = _clock.speed == 0;
    if (stopped && !running && _clock.timeOffset == local) return;
    CFTimeInterval parent = running ? [self.layer convertTime:shown fromLayer:nil] : 0;
    if (!stopped && running && fabs(parent - _clock.beginTime - local) < kBreakSlack) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (running) {
        _clock.speed = 1;
        _clock.timeOffset = 0;
        _clock.beginTime = parent - local;
    } else {
        _clock.speed = 0;
        _clock.beginTime = 0;
        _clock.timeOffset = local;
    }
    [CATransaction commit];
}

@end
