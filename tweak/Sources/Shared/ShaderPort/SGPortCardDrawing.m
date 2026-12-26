// Portions adapted from SpyGdev/Clover, commit c259ed9d9b3ccd7a41011f5e074bc5ec5693838c (GPL-3.0).
#import "SGPortCardDrawing.h"
#import "SGPortEditions.h"
#import "SGPortMotionPaint.h"
#import "../LockScreenLyrics/SGLyricsWrapping.h"
#import "Core/SGCore.h"
#import <CoreText/CoreText.h>

typedef NS_ENUM(NSUInteger, CardStyle) {
    Plain, Receipt, Holo, LineNumber, Collage, Stickers, CoverLetters, Matrix,
    Newspaper, Truetone, Cyberpunk, Messages, Starburst, Subtitles, Polaroid, Twitter,
    Window, Duotone, OldTV, Poster, Magazine, FullCover, Tiles, Record, Kinetic,
    RGBSplit, Instagram, Print, StyleCount
};
typedef NS_ENUM(NSUInteger, Face) {
    Sans, Bold, Mono, MonoBold, Serif, SerifItalic, Display, Condensed, Hand, Syne, Playfair, GeistMono, JetBrains
};
typedef NS_ENUM(NSUInteger, Anchor) { Top, Middle, Bottom };

typedef struct {
    __unsafe_unretained NSString *id;
    CGRect text;
    Face face;
    CGFloat size;
    CTTextAlignment alignment;
    Anchor anchor;
    unsigned ink;
    BOOL uppercase;
} Look;

// Coordinates in the fixed 480×640 artwork. Rectangles leave space for the
// distinct furniture in each fixture, and cap fitting work on long lines.
static const Look looks[StyleCount] = {
    [Plain]        = {nil,                                    {{36,148},{408,340}}, Bold,        37, kCTTextAlignmentCenter, Middle, 0xffffff, NO},
    [Receipt]      = {@"07fd17e2-580b-4719-98d8-6cb6341c73f0", {{73,191},{334,309}}, MonoBold,    25, kCTTextAlignmentLeft,   Top,    0x1d1b18, YES},
    [Holo]         = {@"3811e5bb-b9f1-4476-bef7-bbf13f0a19ec", {{106,340},{290,191}}, Bold,       29, kCTTextAlignmentLeft,   Middle, 0x1b1a1f, NO},
    [LineNumber]   = {@"3d88e21d-f815-4de8-a845-caee65a425a4", {{38,301},{402,221}}, Bold,        36, kCTTextAlignmentLeft,   Top,    0x151515, NO},
    [Collage]      = {@"4a5457e7-c199-4b4f-b7c9-cdc966cc32f9", {{29,205},{422,244}}, Bold,        39, kCTTextAlignmentLeft,   Middle, 0xffffff, YES},
    [Stickers]     = {@"4a54c402-57a8-4f76-8f8d-f13221c35275", {{30,156},{420,355}}, Syne,        40, kCTTextAlignmentCenter, Middle, 0x141414, NO},
    [CoverLetters] = {@"4e51ec44-29cc-4dec-b261-1b0b592290ed", {{28,153},{424,345}}, Condensed,   78, kCTTextAlignmentLeft,   Middle, 0xffffff, YES},
    [Matrix]       = {@"5a7bb4ae-9956-4d11-b324-6f707df7eeec", {{34,233},{412,265}}, MonoBold,    41, kCTTextAlignmentLeft,   Middle, 0x64ff83, NO},
    [Newspaper]    = {@"5e0ffadb-2c4b-43d5-a92a-5cfe6ad1ddc9", {{38,245},{404,265}}, Serif,       43, kCTTextAlignmentLeft,   Middle, 0x1c1a18, NO},
    [Truetone]     = {@"5e61c82d-6b97-4567-9eda-507356396e74", {{34,257},{412,284}}, Bold,        44, kCTTextAlignmentLeft,   Bottom, 0xffffff, NO},
    [Cyberpunk]    = {@"635b322d-46a9-4d78-a8d9-4c9da16dbe1b", {{106,227},{304,315}}, Condensed,  32, kCTTextAlignmentLeft,   Bottom, 0xf2fbff, NO},
    [Messages]     = {@"69827894-03c5-4af2-86d0-7c79f7122762", {{106,276},{328,256}}, Sans,       29, kCTTextAlignmentLeft,   Bottom, 0xffffff, NO},
    [Starburst]    = {@"6d96a00e-b680-4556-a47f-472bea10b54a", {{36,357},{408,210}}, Bold,        34, kCTTextAlignmentCenter, Top,    0xffffff, NO},
    [Subtitles]    = {@"7a0e4c0e-aac5-4855-a577-77840746201d", {{40,289},{400,249}}, GeistMono,   29, kCTTextAlignmentCenter, Bottom, 0xffd60a, NO},
    [Polaroid]     = {@"921d66b2-ef6b-4e0e-bbe4-037b47afb899", {{115,384},{250,119}}, Hand,       34, kCTTextAlignmentCenter, Top,    0x2b2a33, NO},
    [Twitter]      = {@"a0397630-90a1-4d2b-a16e-cb556caa97d7", {{101,258},{346,247}}, Bold,        35, kCTTextAlignmentLeft,   Top,    0xffffff, NO},
    [Window]       = {@"a1f57698-821f-41e4-8652-beaa333837c9", {{44,365},{392,198}}, SerifItalic, 39, kCTTextAlignmentCenter, Top,    0x1d1a2e, NO},
    [Duotone]      = {@"abe69273-ce93-42c6-8856-c5f1ff1fcad1", {{34,257},{412,284}}, Bold,        44, kCTTextAlignmentLeft,   Bottom, 0xffffff, NO},
    [OldTV]        = {@"b73d48ae-b7ec-439e-9b2c-6bd35a91e255", {{103,268},{274,173}}, MonoBold,   28, kCTTextAlignmentCenter, Middle, 0xf6fff9, NO},
    [Poster]       = {@"c15246bf-aac0-4d0c-9980-f586f11b6558", {{29,159},{422,391}}, Condensed,   84, kCTTextAlignmentLeft,   Bottom, 0x16110d, YES},
    [Magazine]     = {@"c1590edd-6c4e-42ff-8156-b880e13926f4", {{29,243},{422,297}}, Serif,       73, kCTTextAlignmentLeft,   Middle, 0xfff9ec, NO},
    [FullCover]    = {@"c255bff2-336b-47e6-829b-839c5933e9db", {{0,0},{0,0}},        Sans,         0, kCTTextAlignmentCenter, Middle, 0xffffff, NO},
    [Tiles]        = {@"cb421806-9c45-483c-a3b6-37218541e8b0", {{29,353},{422,211}}, Bold,        34, kCTTextAlignmentLeft,   Top,    0xffffff, NO},
    [Record]       = {@"cdb4cea1-1fd7-47ed-8286-657c5293aca3", {{47,367},{386,196}}, SerifItalic, 40, kCTTextAlignmentCenter, Top,    0xffffff, NO},
    [Kinetic]      = {@"d2dafe63-4583-4a54-9e1f-5656f5ed4cfd", {{47,217},{386,270}}, Bold,        50, kCTTextAlignmentCenter, Middle, 0xf5f5f5, YES},
    [RGBSplit]     = {@"e7f2a25b-b582-44c6-8345-89e8bc4bf108", {{34,280},{412,260}}, MonoBold,    37, kCTTextAlignmentLeft,   Bottom, 0xffffff, YES},
    [Instagram]    = {@"eb1b8466-80c8-4f37-85dd-14ac760467b1", {{29,405},{422,157}}, Sans,        27, kCTTextAlignmentLeft,   Top,    0xf5f5f5, NO},
    [Print]        = {@"f4ff51eb-fa92-495e-b287-f2a885567e23", {{36,252},{408,295}}, Playfair,    43, kCTTextAlignmentLeft,   Bottom, 0xf1e9db, NO},
};

static NSString *bounded(NSString *text) {
    if (text.length <= 384) return [text copy] ?: @"";
    NSRange last = [text rangeOfComposedCharacterSequenceAtIndex:383];
    return [[text substringToIndex:last.location] stringByAppendingString:@"…"];
}

@implementation SGPortCardCueText
- (instancetype)initWithLine:(NSString *)line translation:(NSString *)translation
                        next:(NSString *)next previous:(NSString *)previous
                       index:(NSInteger)index count:(NSInteger)count
                      timeMs:(NSInteger)timeMs nextTimeMs:(NSInteger)nextTimeMs {
    if ((self = [super init])) {
        _line = bounded(line);
        _translation = bounded(translation);
        _next = bounded(next);
        _previous = bounded(previous);
        _index = index;
        _count = count;
        _timeMs = timeMs;
        _nextTimeMs = nextTimeMs;
    }
    return self;
}
@end

static const CGRect canvas = {{0,0},{480,640}};
CGSize SGPortCardCanvas(void) { return canvas.size; }

static CGFloat component(unsigned rgb, unsigned shift) { return ((rgb >> shift) & 255) / 255.; }
static unsigned mix(unsigned a, unsigned b, CGFloat t) {
    unsigned rgb = 0;
    for (unsigned shift = 0; shift < 24; shift += 8)
        rgb |= (unsigned)round(255 * (component(a, shift) * (1-t) + component(b, shift) * t)) << shift;
    return rgb;
}

static CGColorSpaceRef rgbSpace(void) {
    static CGColorSpaceRef space;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB); });
    return space;
}

static CGContextRef bitmap(size_t w, size_t h) CF_RETURNS_RETAINED {
    return CGBitmapContextCreate(NULL, w, h, 8, 0, rgbSpace(),
                                 kCGBitmapByteOrder32Big | kCGImageAlphaPremultipliedLast);
}

static CGContextRef cardContext(void) CF_RETURNS_RETAINED {
    CGContextRef g = bitmap(canvas.size.width, canvas.size.height);
    if (g) {
        CGContextTranslateCTM(g, 0, canvas.size.height);
        CGContextScaleCTM(g, 1, -1);
        CGContextSetInterpolationQuality(g, kCGInterpolationHigh);
    }
    return g;
}

static void ink(CGContextRef g, unsigned rgb, CGFloat alpha) {
    CGContextSetRGBFillColor(g, component(rgb,16), component(rgb,8), component(rgb,0), alpha);
}

static void fill(CGContextRef g, CGRect r, unsigned rgb, CGFloat alpha) {
    ink(g, rgb, alpha);
    CGContextFillRect(g, r);
}

static void shape(CGContextRef g, CGRect r, CGFloat radius, BOOL ellipse, unsigned rgb, CGFloat alpha) {
    CGPathRef path = ellipse ? CGPathCreateWithEllipseInRect(r, NULL) : CGPathCreateWithRoundedRect(r, radius, radius, NULL);
    ink(g, rgb, alpha);
    CGContextAddPath(g, path);
    CGContextFillPath(g);
    CGPathRelease(path);
}

static void rule(CGContextRef g, CGFloat x, CGFloat y, CGFloat x2, CGFloat y2, CGFloat width, unsigned rgb, CGFloat alpha) {
    CGContextSetRGBStrokeColor(g, component(rgb,16), component(rgb,8), component(rgb,0), alpha);
    CGContextSetLineWidth(g, width);
    CGContextMoveToPoint(g, x, y);
    CGContextAddLineToPoint(g, x2, y2);
    CGContextStrokePath(g);
}

static void gradient(CGContextRef g, CGRect r, unsigned a, CGFloat alphaA, unsigned b, CGFloat alphaB, BOOL horizontal) {
    CGFloat colors[] = {component(a,16), component(a,8), component(a,0), alphaA,
                        component(b,16), component(b,8), component(b,0), alphaB};
    CGGradientRef gradient = CGGradientCreateWithColorComponents(rgbSpace(), colors, NULL, 2);
    CGContextSaveGState(g);
    CGContextClipToRect(g, r);
    CGContextDrawLinearGradient(g, gradient, r.origin,
        horizontal ? CGPointMake(CGRectGetMaxX(r), r.origin.y) : CGPointMake(r.origin.x, CGRectGetMaxY(r)), 0);
    CGContextRestoreGState(g);
    CGGradientRelease(gradient);
}

static void blit(CGContextRef g, CGRect r, CGImageRef image) {
    CGContextSaveGState(g);
    CGContextTranslateCTM(g, r.origin.x, CGRectGetMaxY(r));
    CGContextScaleCTM(g, 1, -1);
    CGContextDrawImage(g, CGRectMake(0,0,r.size.width,r.size.height), image);
    CGContextRestoreGState(g);
}

static void art(CGContextRef g, CGRect r, CGImageRef image, CGFloat radius, unsigned fallback) {
    CGContextSaveGState(g);
    if (radius) {
        CGPathRef clip = CGPathCreateWithRoundedRect(r, radius, radius, NULL);
        CGContextAddPath(g, clip);
        CGContextClip(g);
        CGPathRelease(clip);
    } else CGContextClipToRect(g, r);
    fill(g, r, fallback, 1);
    if (image) {
        CGSize size = CGSizeMake(CGImageGetWidth(image), CGImageGetHeight(image));
        CGFloat scale = MAX(r.size.width/size.width, r.size.height/size.height);
        CGFloat w = size.width*scale, h = size.height*scale;
        blit(g, CGRectMake(CGRectGetMidX(r)-w/2, CGRectGetMidY(r)-h/2, w, h), image);
    }
    CGContextRestoreGState(g);
}

static void rotation(CGContextRef g, CGFloat x, CGFloat y, CGFloat radians) {
    CGContextTranslateCTM(g, x, y);
    CGContextRotateCTM(g, radians);
    CGContextTranslateCTM(g, -x, -y);
}

static void scanlines(CGContextRef g, CGRect r, NSUInteger spacing, CGFloat alpha) {
    ink(g, 0, alpha);
    for (CGFloat y = r.origin.y; y < CGRectGetMaxY(r); y += spacing)
        CGContextAddRect(g, CGRectMake(r.origin.x, y, r.size.width, 1));
    CGContextFillPath(g);
}

static void tinted(CGContextRef g, CGRect r, CGImageRef image, unsigned color) {
    fill(g, r, color, 1);
    if (!image) return;
    CGContextSaveGState(g);
    CGContextSetBlendMode(g, kCGBlendModeLuminosity);
    // Clip/fill outside the luminosity operation so the image contributes only luminance.
    CGContextClipToRect(g, r);
    CGSize size = CGSizeMake(CGImageGetWidth(image), CGImageGetHeight(image));
    CGFloat scale = MAX(r.size.width/size.width, r.size.height/size.height);
    CGFloat w = size.width*scale, h = size.height*scale;
    blit(g, CGRectMake(CGRectGetMidX(r)-w/2, CGRectGetMidY(r)-h/2, w, h), image);
    CGContextRestoreGState(g);
}

static void artEllipse(CGContextRef g, CGRect r, CGImageRef image, unsigned fallback) {
    CGContextSaveGState(g);
    CGPathRef path = CGPathCreateWithEllipseInRect(r, NULL);
    CGContextAddPath(g, path);
    CGContextClip(g);
    CGPathRelease(path);
    art(g, r, image, 0, fallback);
    CGContextRestoreGState(g);
}

static void rgbArtwork(CGContextRef g, CGImageRef image, unsigned base) {
    // Shift real color channels, rather than overlaying flat colored copies.
    const unsigned channels[] = {0xff0000, 0x00ff00, 0x0000ff};
    const CGFloat shifts[] = {0, 11, -11};
    fill(g, canvas, 0, 1);
    for (NSUInteger i = 0; i < 3; i++) {
        CGContextSaveGState(g);
        CGContextSetBlendMode(g, kCGBlendModeScreen);
        CGContextBeginTransparencyLayer(g, NULL);
        CGRect shifted = CGRectOffset(canvas, shifts[i], 0);
        art(g, shifted, image, 0, base);
        CGContextSetBlendMode(g, kCGBlendModeMultiply);
        fill(g, shifted, channels[i], 1);
        CGContextEndTransparencyLayer(g);
        CGContextRestoreGState(g);
    }
}

static NSString *stamp(NSInteger ms) {
    if (ms < 0) return @"";
    NSInteger seconds = ms / 1000;
    return [NSString stringWithFormat:@"%ld:%02ld", (long)(seconds/60), (long)(seconds%60)];
}

static BOOL rtl(NSString *text) {
    static NSRegularExpression *strong;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        strong = [NSRegularExpression regularExpressionWithPattern:@"[\\p{bc=R}\\p{bc=AL}]" options:0 error:nil];
    });
    NSUInteger start = [text hasPrefix:@"\u2068"] ? NSMaxRange([text rangeOfString:@"\u2069"]) : 0;
    if (start == NSNotFound) start = 0;
    return [strong firstMatchInString:text options:0 range:NSMakeRange(start,text.length-start)] != nil;
}

static NSNumber *cssColor(NSString *value) {
    if (!value.length) return nil;
    if (![value hasPrefix:@"#"])
        return @{@"white":@0xffffff, @"black":@0, @"navy":@0x000080, @"red":@0xff0000, @"blue":@0x0000ff,
                 @"green":@0x008000, @"yellow":@0xffff00, @"gray":@0x808080, @"orange":@0xffa500,
                 @"purple":@0x800080, @"pink":@0xffc0cb, @"teal":@0x008080}[value];
    unsigned rgb;
    NSScanner *scanner = [NSScanner scannerWithString:[value substringFromIndex:1]];
    if (![scanner scanHexInt:&rgb] || !scanner.isAtEnd) return nil;
    if (value.length == 4) return @(((rgb & 0xf00) << 8 | (rgb & 0xf0) << 4 | (rgb & 15)) * 17);
    return value.length == 7 ? @(rgb) : nil;
}

static CGFloat cssFontSize(NSString *value) {
    if (!value.length) return 0;
    CGFloat cqw = canvas.size.width / 100;
    NSDictionary *units = @{@"px":@1, @"cqw":@(cqw), @"cqh":@(canvas.size.height / 100),
                            @"em":@(4*cqw), @"rem":@(4*cqw)};
    NSScanner *scanner = [NSScanner scannerWithString:value.lowercaseString];
    NSString *number;
    if (![scanner scanCharactersFromSet:[NSCharacterSet characterSetWithCharactersInString:@"0123456789."] intoString:&number]) return 0;
    NSScanner *numeric = [NSScanner scannerWithString:number];
    double size;
    if (![numeric scanDouble:&size] || !numeric.isAtEnd) return 0;
    NSString *unit = [scanner.string substringFromIndex:scanner.scanLocation];
    return size * [units[unit] doubleValue];
}

static dispatch_queue_t cardQueue(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        queue = dispatch_queue_create("spotifyglass.clover.card",
            dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_UTILITY, 0));
    });
    return queue;
}

@implementation SGPortCardDrawing {
    CardStyle _style;
    Look _look;
    NSDictionary *_custom;
    NSString *_edition;
    NSNumber *_background;
    NSString *_family;
    BOOL _dimArtwork;
    NSString *_title, *_artist, *_album, *_meta;
    NSArray<NSURL *> *_fontFolders;
    CGImageRef _cover, _soft, _staticArt;
    SGPortCardCoverProvider _coverProvider;
    unsigned _base, _accent;
    NSMutableDictionary<NSNumber *, id> *_fontMasters;
    NSCache<NSNumber *, id> *_sizedFonts;
    NSString *_recentKey, *_priorKey;
    id _recentImage, _priorImage;
}

- (instancetype)initWithStyle:(NSDictionary *)package dimArtwork:(BOOL)dimArtwork cover:(SGPortCardCoverProvider)cover
                          title:(NSString *)title artist:(NSString *)artist album:(NSString *)album
                    fontFolders:(NSArray<NSURL *> *)fontFolders {
    if ((self = [super init])) {
        for (CardStyle style = Receipt; style < StyleCount; style++) {
            if ([looks[style].id isEqual:package[@"id"]]) { _style = style; break; }
        }
        _look = looks[_style];
        if (_style == Plain && SGPortIsEdition(package[@"edition"])) {
            _edition = [package[@"edition"] copy];
            _look.text = CGRectMake(29,405,422,176);
            if ([_edition isEqual:@"Newspaper"]) {
                _look.face = Playfair;
                _look.ink = 0x231d19;
            } else if ([_edition isEqual:@"Messages"]) {
                _look.alignment = kCTTextAlignmentLeft;
                _look.text = CGRectMake(78,423,359,169);
            }
        } else if (_style == Plain) _custom = [package copy];
        _dimArtwork = dimArtwork;
        _coverProvider = [cover copy];
        _title = bounded(title);
        _artist = bounded(artist);
        _album = bounded(album);
        _meta = _artist.length ? [_title stringByAppendingFormat:@"  ·  %@", _artist] : _title;
        _fontFolders = [fontFolders copy];
    }
    return self;
}

- (BOOL)hasNativeStyle { return _style != Plain || _edition != nil; }
- (BOOL)coverOnly { return _style == FullCover; }

- (void)dealloc {
    if (_cover) CGImageRelease(_cover);
    if (_soft) CGImageRelease(_soft);
    if (_staticArt) CGImageRelease(_staticArt);
}

- (void)applyStyleHints {
    NSMutableDictionary *body = [NSMutableDictionary dictionary], *card = [NSMutableDictionary dictionary], *line = [NSMutableDictionary dictionary];
    NSMutableDictionary *background = [NSMutableDictionary dictionary];
    NSDictionary<NSString *, NSMutableDictionary *> *rules = @{@"body":body, @".card":card, @".bg":background, @".line":line};
    NSCharacterSet *spaces = NSCharacterSet.whitespaceAndNewlineCharacterSet;
    for (NSString *rule in [_custom[@"css"] componentsSeparatedByString:@"}"]) {
        NSRange brace = [rule rangeOfString:@"{"];
        if (brace.location == NSNotFound) continue;
        NSString *selector = [[rule substringToIndex:brace.location] stringByTrimmingCharactersInSet:spaces];
        NSMutableDictionary *properties = rules[selector];
        if (!properties) continue;
        for (NSString *pair in [[rule substringFromIndex:NSMaxRange(brace)] componentsSeparatedByString:@";"]) {
            NSRange colon = [pair rangeOfString:@":"];
            if (colon.location == NSNotFound) continue;
            NSString *key = [[pair substringToIndex:colon.location] stringByTrimmingCharactersInSet:spaces].lowercaseString;
            NSString *value = [[pair substringFromIndex:NSMaxRange(colon)] stringByTrimmingCharactersInSet:spaces];
            if ([key isEqual:@"background"]) {
                properties[@"background-color"] = value;
                properties[@"background-image"] = value;
            } else properties[key] = value;
        }
    }
    for (NSDictionary *layer in @[body,card,background]) {
        if ([layer[@"display"] isEqual:@"none"]) continue;
        if ([layer[@"background-image"] containsString:@"var(--cover)"]) _background = nil;
        else _background = cssColor([layer[@"background-color"] lowercaseString]) ?: _background;
    }
    [body addEntriesFromDictionary:card];
    [body addEntriesFromDictionary:line];
    NSNumber *color = cssColor([body[@"color"] lowercaseString]);
    if (color) _look.ink = color.unsignedIntValue;
    CGFloat size = cssFontSize(body[@"font-size"]);
    if (size > 0 && size <= _look.text.size.height) _look.size = size;
    NSString *align = [body[@"text-align"] lowercaseString];
    if ([align isEqual:@"left"]) _look.alignment = kCTTextAlignmentLeft;
    if ([align isEqual:@"right"]) _look.alignment = kCTTextAlignmentRight;
    _look.uppercase = [[body[@"text-transform"] lowercaseString] isEqual:@"uppercase"];
    NSString *family = [body[@"font-family"] componentsSeparatedByString:@","].firstObject;
    if (!family && [_custom[@"fonts"] isKindOfClass:NSArray.class]) family = [_custom[@"fonts"] firstObject];
    if (![family isKindOfClass:NSString.class]) return;
    family = [family stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@" '\"\t\n"]];
    NSNumber *face = @{@"space mono":@(Mono), @"monospace":@(Mono), @"serif":@(Serif), @"instrument serif":@(Serif),
                       @"geist":@(Sans), @"sans-serif":@(Sans), @"geist mono":@(GeistMono), @"oswald":@(Condensed),
                       @"caveat":@(Hand), @"syne":@(Syne), @"playfair display":@(Playfair), @"jetbrains mono":@(JetBrains)}[family.lowercaseString];
    if (face) _look.face = face.unsignedIntegerValue;
    else if (family.length) _family = family;
}

- (id)font:(Face)face size:(CGFloat)size {
    static NSString *const file[] = {
        [Sans] = @"geist/Geist.ttf", [Bold] = @"geist/Geist.ttf",
        [Mono] = @"space-mono/SpaceMono-Regular.ttf", [MonoBold] = @"space-mono/SpaceMono-Bold.ttf",
        [Serif] = @"instrument-serif/InstrumentSerif-Regular.ttf", [SerifItalic] = @"instrument-serif/InstrumentSerif-Italic.ttf",
        [Condensed] = @"oswald/Oswald.ttf", [Hand] = @"caveat/Caveat.ttf", [Syne] = @"syne/Syne.ttf",
        [Playfair] = @"playfair-display/PlayfairDisplay.ttf", [GeistMono] = @"geist-mono/GeistMono.ttf",
        [JetBrains] = @"jetbrains-mono/JetBrainsMono.ttf",
    };
    static NSString *const fallback[] = {
        @"HelveticaNeue", @"HelveticaNeue-Bold", @"Menlo-Regular", @"Menlo-Bold", @"Georgia", @"Georgia-Italic",
        @"Didot", @"HelveticaNeue-CondensedBlack", @"Noteworthy-Bold", @"AvenirNext-Heavy", @"Georgia-Bold",
        @"Menlo-Regular", @"Menlo-Bold"
    };
    static const NSInteger weights[JetBrains + 1] = {
        [Bold] = 780, [Condensed] = 700, [Hand] = 580, [Syne] = 780, [Playfair] = 830, [GeistMono] = 650,
    };
    size = MAX(9, round(size));
    NSNumber *key = @((face << 16) | (NSUInteger)size);
    id cached = [_sizedFonts objectForKey:key];
    if (cached) return cached;
    id master = _fontMasters[@(face)];
    if (!master) {
        CTFontRef font = NULL;
        if (_family && face == _look.face) font = CTFontCreateWithName((__bridge CFStringRef)_family, 32, NULL);
        for (NSURL *folder in _fontFolders) {
            if (font || !file[face]) break;
            NSURL *url = [folder URLByAppendingPathComponent:file[face]];
            CFArrayRef descriptors = CTFontManagerCreateFontDescriptorsFromURL((__bridge CFURLRef)url);
            if (descriptors && CFArrayGetCount(descriptors)) {
                CTFontDescriptorRef descriptor = CFArrayGetValueAtIndex(descriptors, 0);
                CTFontDescriptorRef variation = NULL;
                if (weights[face])
                    variation = CTFontDescriptorCreateCopyWithVariation(descriptor, (__bridge CFNumberRef)@(0x77676874),
                                                                        weights[face]); // 'wght'
                font = CTFontCreateWithFontDescriptor(variation ?: descriptor, 32, NULL);
                if (variation) CFRelease(variation);
            }
            if (descriptors) CFRelease(descriptors);
        }
        if (!font) font = CTFontCreateWithName((__bridge CFStringRef)fallback[face], 32, NULL);
        master = _fontMasters[@(face)] = CFBridgingRelease(font);
    }
    cached = CFBridgingRelease(CTFontCreateCopyWithAttributes((__bridge CTFontRef)master, size, NULL, NULL));
    [_sizedFonts setObject:cached forKey:key];
    return cached;
}

- (NSAttributedString *)label:(NSString *)text face:(Face)face size:(CGFloat)size alignment:(CTTextAlignment)alignment
                        color:(unsigned)color alpha:(CGFloat)alpha stroke:(CGFloat)stroke {
    CTWritingDirection direction = rtl(text) ? kCTWritingDirectionRightToLeft : kCTWritingDirectionLeftToRight;
    if (alignment == kCTTextAlignmentLeft && direction == kCTWritingDirectionRightToLeft) alignment = kCTTextAlignmentRight;
    CTParagraphStyleSetting settings[] = {
        {kCTParagraphStyleSpecifierAlignment, sizeof(alignment), &alignment},
        {kCTParagraphStyleSpecifierBaseWritingDirection, sizeof(direction), &direction}
    };
    id paragraph = CFBridgingRelease(CTParagraphStyleCreate(settings, 2));
    CGFloat rgba[] = {component(color,16), component(color,8), component(color,0), alpha};
    id paint = CFBridgingRelease(CGColorCreate(rgbSpace(), rgba));
    NSMutableAttributedString *label = [[NSMutableAttributedString alloc] initWithString:text attributes:@{
        (__bridge NSString *)kCTFontAttributeName: [self font:face size:size],
        (__bridge NSString *)kCTForegroundColorAttributeName: paint,
        (__bridge NSString *)kCTParagraphStyleAttributeName: paragraph,
        (__bridge NSString *)kCTStrokeWidthAttributeName: @(stroke),
    }];
    if (_style == Poster && face == Condensed && color == 0x16110d) {
        __block NSUInteger word = 0;
        id white = CFBridgingRelease(CGColorCreate(rgbSpace(), (CGFloat[]){1,1,1,1}));
        [text enumerateSubstringsInRange:NSMakeRange(0,text.length) options:NSStringEnumerationByWords | NSStringEnumerationSubstringNotRequired
                              usingBlock:^(NSString *part, NSRange range, NSRange enclosing, BOOL *stop) {
            if (word++ % 2) [label addAttribute:(__bridge NSString *)kCTForegroundColorAttributeName value:white range:range];
        }];
    }
    return label;
}

static CTFrameRef frameIn(CTFramesetterRef setter, CGSize size) {
    CGPathRef path = CGPathCreateWithRect((CGRect){CGPointZero,size}, NULL);
    CTFrameRef frame = CTFramesetterCreateFrame(setter, CFRangeMake(0,0), path, NULL);
    CGPathRelease(path);
    return frame;
}

- (CGRect)text:(NSString *)text in:(CGRect)box face:(Face)face size:(CGFloat)size
          align:(CTTextAlignment)align anchor:(Anchor)anchor color:(unsigned)color alpha:(CGFloat)alpha
         stroke:(CGFloat)stroke context:(CGContextRef)g {
    if (!text.length || box.size.height < 12 || box.size.width < 10) return CGRectZero;
    text = SGLyricsKeptWhole(text);
    NSAttributedString *label;
    CTFramesetterRef setter = NULL;
    CGSize fit = CGSizeZero;
    CGFloat scaled = size;
    for (NSUInteger attempt = 0; attempt < 4; attempt++) {
        scaled = size * (1 - .16 * attempt);
        if (setter) CFRelease(setter);
        label = [self label:text face:face size:scaled alignment:align color:color alpha:alpha stroke:stroke];
        setter = CTFramesetterCreateWithAttributedString((__bridge CFAttributedStringRef)label);
        fit = CTFramesetterSuggestFrameSizeWithConstraints(setter, CFRangeMake(0,0), NULL,
                                                           CGSizeMake(box.size.width, CGFLOAT_MAX), NULL);
        if (fit.height + 2 <= box.size.height) break;
    }
    CGFloat height = MIN(box.size.height, ceil(fit.height) + 2);
    CGFloat offset = box.size.height - height;
    if (anchor == Middle) box.origin.y += floor(offset/2);
    if (anchor == Bottom) box.origin.y += offset;
    box.size.height = height;
    CTFrameRef frame = frameIn(setter, box.size);
    CFIndex visible = CTFrameGetVisibleStringRange(frame).length;
    while (visible > 0 && (NSUInteger)visible < label.length) {
        NSUInteger end = [text rangeOfComposedCharacterSequenceAtIndex:visible-1].location;
        NSMutableAttributedString *trimmed = [[label attributedSubstringFromRange:NSMakeRange(0,end)] mutableCopy];
        [trimmed appendAttributedString:[[NSAttributedString alloc] initWithString:@"…" attributes:[label attributesAtIndex:end effectiveRange:NULL]]];
        label = trimmed;
        CFRelease(frame);
        CFRelease(setter);
        setter = CTFramesetterCreateWithAttributedString((__bridge CFAttributedStringRef)label);
        frame = frameIn(setter, box.size);
        visible = CTFrameGetVisibleStringRange(frame).length;
    }
    CGContextSaveGState(g);
    CGContextClipToRect(g, box);
    CGContextTranslateCTM(g, box.origin.x, CGRectGetMaxY(box));
    CGContextScaleCTM(g, 1, -1);
    CGContextSetTextMatrix(g, CGAffineTransformIdentity);
    if (_style == Print && face == Playfair && color == 0xf1e9db) {
        CFArrayRef lines = CTFrameGetLines(frame);
        CFIndex count = CFArrayGetCount(lines);
        for (CFIndex i = 0; i < count; i++) {
            CTLineRef line = CFArrayGetValueAtIndex(lines, i);
            CGPoint point;
            CTFrameGetLineOrigins(frame,CFRangeMake(i,1),&point);
            CGFloat ascent, descent;
            CGFloat width = CTLineGetTypographicBounds(line,&ascent,&descent,NULL);
            CGRect highlight = CGRectMake(point.x-3,point.y-descent,width+6,ascent+descent);
            fill(g,CGRectIntersection(highlight,(CGRect){CGPointZero,box.size}),0x111111,1);
        }
    }
    CTFrameDraw(frame, g);
    CGContextRestoreGState(g);
    CFRelease(frame);
    CFRelease(setter);
    return box;
}

- (void)caption:(NSString *)text at:(CGRect)r face:(Face)face size:(CGFloat)size
           align:(CTTextAlignment)align color:(unsigned)color context:(CGContextRef)g {
    [self text:text in:r face:face size:size align:align anchor:Middle color:color alpha:1 stroke:0 context:g];
}

- (void)prepareArtwork {
    _fontMasters = [NSMutableDictionary dictionary];
    _sizedFonts = [NSCache new];
    _sizedFonts.countLimit = 36;
    _base = 0x2e4149;
    _accent = 0x83cdb7;
    if (_custom) {
        [self applyStyleHints];
        _custom = nil;
        if (_background) { _coverProvider = nil; return; }
    }
    if (_coverProvider) {
        _cover = _coverProvider();
        _coverProvider = nil;
    }
    if (!_cover) return;
    // At most 640 px per side is kept for repeated artwork composites; the tiny
    // sample doubles as soft focus and a cheap per-track color estimate.
    size_t width = CGImageGetWidth(_cover), height = CGImageGetHeight(_cover);
    if (MAX(width,height) > 640) {
        CGFloat scale = 640. / MAX(width,height);
        CGContextRef reduced = bitmap(MAX(1,round(width*scale)), MAX(1,round(height*scale)));
        if (reduced) {
            CGContextSetInterpolationQuality(reduced, kCGInterpolationHigh);
            CGContextDrawImage(reduced, CGRectMake(0,0,CGBitmapContextGetWidth(reduced),CGBitmapContextGetHeight(reduced)), _cover);
            CGImageRef image = CGBitmapContextCreateImage(reduced);
            CGContextRelease(reduced);
            if (image) { CGImageRelease(_cover); _cover = image; }
        }
    }
    if (_style == FullCover || _style == Plain) return;
    CGContextRef sample = bitmap(14, 14);
    if (!sample) return;
    CGContextSetInterpolationQuality(sample, kCGInterpolationHigh);
    CGContextDrawImage(sample, CGRectMake(0,0,14,14), _cover);
    const unsigned char *pixels = CGBitmapContextGetData(sample);
    NSUInteger stride = CGBitmapContextGetBytesPerRow(sample);
    unsigned totals[3] = {0}, vivid = 0, best = 0;
    for (NSUInteger y = 0; y < 14; y++) {
        for (NSUInteger x = 0; x < 14; x++) {
            const unsigned char *p = pixels + y*stride + x*4;
            for (NSUInteger i = 0; i < 3; i++) totals[i] += p[i];
            unsigned hi = MAX(p[0],MAX(p[1],p[2])), lo = MIN(p[0],MIN(p[1],p[2]));
            unsigned score = (hi-lo) * (hi+96);
            if (score > best) { best = score; vivid = p[0]<<16 | p[1]<<8 | p[2]; }
        }
    }
    _base = mix(totals[0]/196<<16 | totals[1]/196<<8 | totals[2]/196, 0x192129, .35);
    _accent = mix(best > 2400 ? vivid : _base, 0xffffff, .32);
    _soft = CGBitmapContextCreateImage(sample);
    CGContextRelease(sample);
}

- (void)drawEdition:(CGContextRef)g {
    if ([_edition isEqual:@"Messages"]) {
        fill(g,canvas,0x070a11,1);
        art(g,CGRectMake(23,39,276,276),_cover,32,_base);
        shape(g,CGRectMake(23,325,229,62),31,NO,0x242936,1);
        shape(g,CGRectMake(368,245,88,52),26,NO,0x182944,1);
        for (int i=0; i<3; ++i) shape(g,CGRectMake(388+19*i,269,10,10),0,YES,0xaacbff,.28);
        for (int i=0; i<31; ++i) {
            CGFloat h = 3 + 11 * SGPortScatter(i+101);
            fill(g,CGRectMake(77+5*i,356-h,3,2*h),0xaad9ff,.35);
        }
        ink(g,0xe9f2ff,1);
        CGContextMoveToPoint(g,48,346);
        CGContextAddLineToPoint(g,64,356);
        CGContextAddLineToPoint(g,48,366);
        CGContextFillPath(g);
        shape(g,CGRectMake(58,405,399,205),31,NO,0x1657a7,1);
        return;
    }
    BOOL news = [_edition isEqual:@"Newspaper"];
    CGImageRef print = SGPortPrintSleeve(_cover,news);
    if (news) {
        unsigned color = 0x231d19;
        fill(g,canvas,0xf2e8d5,1);
        NSString *masthead = @"Retrine";
        [self caption:masthead at:CGRectMake(100,20,280,75) face:Playfair size:57 align:kCTTextAlignmentCenter color:color context:g];
        rule(g,24,102,456,102,3,color,1);
        art(g,CGRectMake(100,111,280,280),print,0,_base);
        for (int i=0; i<2; ++i) {
            CGFloat x = i ? 389 : 24;
            rule(g,x,64,x+67,64,1,color,1);
            rule(g,x,68,x+67,68,1,color,1);
            CGContextSaveGState(g);
            CGRect strip = CGRectMake(x,111,67,280);
            CGContextClipToRect(g,strip);
            art(g,CGRectMake(i ? x : x-213,111,280,280),print,0,_base);
            fill(g,strip,0x7c2414,.52);
            CGContextRestoreGState(g);
        }
        rule(g,24,397,456,397,1,color,1);
        rule(g,24,589,456,589,2,color,1);
        rule(g,24,594,456,594,1,color,1);
        for (int i=-1; i<=1; ++i) {
            CGContextSaveGState(g);
            rotation(g,240+13*i,611,M_PI_4);
            fill(g,CGRectMake(237+13*i,608,6,6),color,.9);
            CGContextRestoreGState(g);
        }
    } else {
        fill(g,canvas,0x171039,1);
        art(g,CGRectMake(62,32,356,356),print,0,_base);
        for (int i=0; i<4; ++i) for (int side=0; side<2; ++side) {
            CGFloat x=i*16, y=32+(4-i)*19, edge=side ? 468-x : x;
            CGContextSaveGState(g);
            CGContextClipToRect(g,CGRectMake(edge,y,12,420-2*y));
            CGContextSetAlpha(g,.28+.19*i);
            art(g,CGRectMake(edge-(side ? 306-x : 38+x),32,356,356),print,0,_base);
            CGContextRestoreGState(g);
        }
        for (int i=0; i<7; ++i) fill(g,CGRectMake(28+i*14,592,3+i*1.35,13),0xff774d,.98);
        rule(g,137,598,452,598,1,0xff774d,.6);
    }
    CGImageRelease(print);
}

- (CGImageRef)newStaticArtwork CF_RETURNS_RETAINED {
    CGContextRef g = cardContext();
    if (!g) return NULL;
    fill(g, canvas, 0x111217, 1);
    CGContextSaveGState(g);
    switch (_style) {
        case Plain:
            if (_edition) { [self drawEdition:g]; break; }
            if (_background) { fill(g, canvas, _background.unsignedIntValue, 1); break; }
            art(g, canvas, _cover, 0, _base);
            fill(g, canvas, 0, .66);
            break;
        case Receipt:
            fill(g, canvas, 0x26241f, 1);
            fill(g, CGRectMake(393,118,54,465), 0x131210, 1);
            fill(g, CGRectMake(40,109,400,462), 0xf3efe6, 1);
            for (NSUInteger i = 0; i < 22; i++) {
                fill(g, CGRectMake(45 + i*18,566,8,7), 0x26241f, 1);
                fill(g, CGRectMake(73+i*15,171,8,2), 0x564f42, 1);
            }
            [self caption:_meta.uppercaseString at:CGRectMake(73,119,334,47) face:Mono size:17 align:kCTTextAlignmentLeft color:0x39352d context:g];
            break;
        case Holo: {
            art(g, canvas, _soft, 0, _base);
            fill(g, canvas, 0, .5);
            CGRect bezel = CGRectMake(22,76,436,493);
            CGContextSaveGState(g);
            CGPathRef frame = CGPathCreateWithRoundedRect(bezel, 32, 32, NULL);
            CGContextAddPath(g, frame);
            CGContextClip(g);
            CGPathRelease(frame);
            gradient(g, bezel, 0xfbc9e9, 1, 0x8ddde8, 1, YES);
            for (NSUInteger i = 0; i < 20; i++)
                rule(g, i*38, 76, i*38-330, 569, 15, i%2 ? 0xf9ffdc : 0x9996c7, .55);
            CGContextRestoreGState(g);
            shape(g, CGRectInset(bezel,12,12), 22, NO, 0xf0e9db, 1);
            [self caption:_title at:CGRectMake(108,96,272,46) face:Bold size:29 align:kCTTextAlignmentLeft color:0x1b1a1f context:g];
            [self caption:@"♪" at:CGRectMake(389,97,35,43) face:Bold size:28 align:kCTTextAlignmentCenter color:0xb22355 context:g];
            art(g, CGRectMake(53,150,374,143), _cover, 6, _base);
            gradient(g, CGRectMake(53,150,374,143), 0x7dffe7, .27, 0xefa8ff, .16, YES);
            for (NSUInteger i = 0; i < 18; i++)
                shape(g, CGRectMake(61+i*20,157+(i*47)%126,3,3), 0, YES, 0xffffff, .83);
            gradient(g, CGRectMake(71,300,338,28), 0xbec1cb, 1, 0xf6f0ed, 1, YES);
            [self caption:_album.length ? [_album stringByAppendingFormat:@"  ·  %@", _artist] : _artist
                       at:CGRectMake(76,301,328,25) face:SerifItalic size:18 align:kCTTextAlignmentCenter color:0x36333d context:g];
            shape(g, CGRectMake(53,382,18,18), 0, YES, 0xb33264, 1);
            shape(g, CGRectMake(77,382,18,18), 0, YES, 0x418fa2, 1);
            break;
        }
        case LineNumber:
            fill(g, canvas, 0xf2efe8, 1);
            fill(g, CGRectMake(38,536,402,4), 0xd7d3ca, 1);
            break;
        case Collage:
            fill(g, canvas, 0x070709, 1);
            break;
        case Stickers:
            art(g, canvas, _cover, 0, _base);
            fill(g, canvas, 0, .15);
            break;
        case CoverLetters:
            art(g, canvas, _soft, 0, _base);
            fill(g, canvas, 0, .77);
            [self caption:_meta.uppercaseString at:CGRectMake(29,526,422,51) face:Bold size:16 align:kCTTextAlignmentLeft color:0xd9d3ca context:g];
            break;
        case Matrix:
            tinted(g, canvas, _soft, 0x006820);
            fill(g, canvas, 0, .84);
            for (NSUInteger i = 0; i < 15; i++) {
                [self caption:i%2 ? @"ｱ\nﾐ\nﾌ\n0\nｻ\n1\nｦ\nﾊ\nｶ\nｵ\n1\nﾑ\nｿ\n0\nｯ" : @"ﾖ\n0\nｸ\nｲ\n1\nﾇ\nｵ\nﾃ\nﾝ\n0\nﾕ\nｱ\nｻ\nﾜ\nｾ"
                           at:CGRectMake(1+i*32,(i*71)%230,31,420) face:Mono size:21 align:kCTTextAlignmentCenter
                        color:i%3 ? 0x167631 : 0x268740 context:g];
            }
            gradient(g, CGRectMake(0,148,480,408), 0x000b05, .72, 0, .96, NO);
            [self caption:[@"> " stringByAppendingString:_title.uppercaseString] at:CGRectMake(32,109,414,39)
                       face:MonoBold size:21 align:kCTTextAlignmentLeft color:0x9cffaa context:g];
            [self caption:[@"// " stringByAppendingString:_artist.uppercaseString] at:CGRectMake(32,149,414,38)
                       face:Mono size:17 align:kCTTextAlignmentLeft color:0x62ba78 context:g];
            rule(g, 33,191,447,191,2,0x52ff72,.45);
            scanlines(g, canvas, 4, .24);
            break;
        case Newspaper: {
            fill(g, canvas, 0xcfc7b6, 1);
            rotation(g, 240, 320, -.032);
            gradient(g, CGRectInset(canvas,-18,-20), 0xf3e9d4, 1, 0xc9bca1, 1, YES);
            [self caption:_title at:CGRectMake(32,104,414,84)
                       face:Display size:56 align:kCTTextAlignmentCenter color:0x201e1a context:g];
            rule(g, 31,192,449,192,4,0x312c24,1);
            rule(g, 31,198,449,198,1,0x312c24,1);
            [self caption:_artist.uppercaseString
                        at:CGRectMake(34,200,412,29) face:Serif size:17 align:kCTTextAlignmentCenter color:0x403930 context:g];
            [self caption:_meta at:CGRectMake(32,509,152,91) face:Serif size:16 align:kCTTextAlignmentLeft color:0x6a5e4d context:g];
            [self caption:_album at:CGRectMake(192,509,122,91) face:Serif size:16 align:kCTTextAlignmentLeft color:0x6a5e4d context:g];
            tinted(g, CGRectMake(326,513,122,81), _cover, 0x86755b);
            fill(g, CGRectMake(326,513,122,81), 0x9b8669, .34);
            break;
        }
        case Truetone:
        case Duotone:
            if (_style == Truetone) art(g, canvas, _cover, 0, _base);
            else {
                tinted(g, canvas, _cover, mix(_accent,0x151b58,.56));
                CGContextSetBlendMode(g, kCGBlendModeMultiply);
                fill(g, canvas, mix(_accent,0x526bd4,.57), 1);
                CGContextSetBlendMode(g, kCGBlendModeNormal);
            }
            gradient(g, canvas, 0, 0, 0, .86, NO);
            break;
        case Cyberpunk:
            art(g, canvas, _soft, 0, _base);
            gradient(g, canvas, 0x022633, .84, 0x03080c, .97, NO);
            [self caption:@"TRN_TCLAS_8000                 VER_M6A6T6I" at:CGRectMake(22,107,434,30)
                       face:JetBrains size:15 align:kCTTextAlignmentLeft color:0x8fb3c4 context:g];
            [self caption:[@"⌑  " stringByAppendingString:_meta.uppercaseString] at:CGRectMake(22,143,434,45)
                       face:Condensed size:26 align:kCTTextAlignmentLeft color:0xeffbff context:g];
            rule(g,22,187,317,187,4,0x5fd8ff,1);
            fill(g,CGRectMake(22,200,421,344),0x071920,.82);
            rule(g,451,202,451,547,4,0xff4a3d,1);
            rule(g,22,552,451,552,2,0xff4a3d,1);
            scanlines(g, canvas, 4, .19);
            break;
        case Messages:
            art(g, canvas, _soft, 0, _base);
            fill(g, canvas, 0, .79);
            artEllipse(g, CGRectMake(189,111,102,102), _cover, _base);
            shape(g, CGRectMake(72,226,336,43), 20, NO, 0x2b2b2e, 1);
            [self caption:_meta at:CGRectMake(87,229,306,37) face:Bold size:19 align:kCTTextAlignmentCenter color:0xffffff context:g];
            shape(g, CGRectMake(28,114,58,43), 21, NO, 0x2b2b2e, 1);
            [self caption:@"‹" at:CGRectMake(30,114,54,42) face:Bold size:31 align:kCTTextAlignmentCenter color:0xffffff context:g];
            break;
        case Starburst: {
            art(g, canvas, _soft, 0, _base);
            fill(g, canvas, 0, .57);
            CGContextSaveGState(g);
            for (NSUInteger i = 0; i < 24; i++) {
                CGFloat angle = i*M_PI/12 + .14;
                CGFloat radius = i%2 ? 105 : 125;
                CGPoint p = CGPointMake(240+cos(angle)*radius, 225+sin(angle)*radius);
                if (i == 0) CGContextMoveToPoint(g,p.x,p.y);
                else CGContextAddLineToPoint(g,p.x,p.y);
            }
            CGContextClosePath(g);
            CGContextClip(g);
            art(g, CGRectMake(115,100,250,250), _cover, 0, _accent);
            CGContextRestoreGState(g);
            break;
        }
        case Subtitles:
            tinted(g, canvas, _cover, 0x858585);
            gradient(g, CGRectMake(0,307,480,276), 0, 0, 0, .85, NO);
            fill(g, CGRectMake(0,0,480,132), 0, 1);
            fill(g, CGRectMake(0,560,480,80), 0, 1);
            break;
        case Polaroid:
            fill(g, canvas, 0x2a2420, 1);
            CGContextSaveGState(g);
            rotation(g, 240, 310, -.07);
            fill(g, CGRectMake(85,109,322,421), 0, .36);
            fill(g, CGRectMake(79,101,322,421), 0xf6f3ec, 1);
            art(g, CGRectMake(104,126,272,244), _cover, 0, _base);
            fill(g, CGRectMake(104,126,272,244), 0xd3a267, .14);
            CGContextRestoreGState(g);
            rotation(g, 240, 106, .052);
            fill(g, CGRectMake(185,91,110,30), 0xfff8e1, .63);
            break;
        case Twitter:
            art(g, canvas, _soft, 0, _base);
            fill(g, canvas, 0, .77);
            [self caption:SGL(@"clover.card.post", @"←   Post") at:CGRectMake(29,128,386,48) face:Bold size:26 align:kCTTextAlignmentLeft color:0xffffff context:g];
            rule(g, 28,187,452,187,1,0xffffff,.25);
            artEllipse(g, CGRectMake(29,204,59,59), _cover, _base);
            [self caption:_artist at:CGRectMake(102,211,284,37) face:Bold size:24 align:kCTTextAlignmentLeft color:0xffffff context:g];
            shape(g, CGRectMake(416,219,24,24), 0, YES, 0x1d9bf0, 1);
            [self caption:@"✓" at:CGRectMake(416,219,24,24) face:Bold size:14 align:kCTTextAlignmentCenter color:0xffffff context:g];
            rule(g, 102,515,448,515,1,0xffffff,.25);
            [self caption:@"○             ⇄             ♥" at:CGRectMake(102,526,315,38) face:Bold size:22 align:kCTTextAlignmentLeft color:0x9ca3ad context:g];
            break;
        case Window: {
            fill(g, canvas, 0xefe7da, 1);
            for (NSUInteger i = 0; i < 2; i++) {
                CGRect r = CGRectInset(CGRectMake(111,98,258,251), i*5, i*5);
                CGFloat radius = r.size.width/2;
                CGContextSaveGState(g);
                CGContextMoveToPoint(g, r.origin.x, CGRectGetMaxY(r));
                CGContextAddArc(g, CGRectGetMidX(r), r.origin.y+radius, radius, M_PI, 0, 0);
                CGContextAddLineToPoint(g, CGRectGetMaxX(r), CGRectGetMaxY(r));
                CGContextClosePath(g);
                CGContextClip(g);
                if (i) art(g,r,_cover,0,_base);
                else fill(g,r,0x1d1a2e,1);
                CGContextRestoreGState(g);
            }
            break;
        }
        case OldTV:
            gradient(g, canvas, mix(_base,0x07070b,.6), 1, 0x050403, 1, NO);
            rule(g, 240,164,203,103,4,0x9a948c,1);
            rule(g, 240,164,275,103,4,0x9a948c,1);
            shape(g,CGRectMake(199,99,8,8),0,YES,0x959085,1);
            shape(g,CGRectMake(271,99,8,8),0,YES,0x959085,1);
            fill(g,CGRectMake(72,479,23,85),0x36251a,1);
            fill(g,CGRectMake(383,479,23,85),0x36251a,1);
            shape(g,CGRectMake(24,480,432,18),7,NO,0x523924,1);
            shape(g,CGRectMake(34,152,412,330),24,NO,0x30271f,1);
            shape(g,CGRectMake(61,173,358,258),23,NO,0x080605,1);
            art(g, CGRectMake(73,186,334,229), _soft, 19, _base);
            shape(g,CGRectMake(73,186,334,229),19,NO,0x09151b,.75);
            scanlines(g,CGRectMake(84,203,312,194),4,.31);
            for (NSUInteger i = 0; i < 12; i++) rule(g,58+i*7,443,58+i*7,467,4,0x100c09,1);
            for (NSUInteger i = 0; i < 2; i++) {
                shape(g,CGRectMake(357+i*36,440,27,27),0,YES,0x0d0b08,1);
                rule(g,369+i*36,445,374+i*36,453,2,0xa99d90,1);
            }
            [self caption:_meta.uppercaseString at:CGRectMake(151,440,195,32) face:Mono size:13 align:kCTTextAlignmentCenter color:0xc2b0a1 context:g];
            break;
        case Poster:
            fill(g, canvas, mix(_accent,0xf4a17d,.38), 1);
            break;
        case Magazine:
            tinted(g, canvas, _cover, mix(_accent,0x515261,.55));
            gradient(g, canvas, 0x070503, .39, 0x111012, .94, NO);
            [self caption:(_artist.length ? _artist : _title).uppercaseString at:CGRectMake(24,108,432,105)
                       face:Display size:83 align:kCTTextAlignmentCenter color:0xfff1de context:g];
            rule(g, 29,223,451,223,2,0xfff9ec,.68);
            [self caption:_title.uppercaseString at:CGRectMake(29,550,422,36) face:Serif size:19 align:kCTTextAlignmentLeft color:0xdfd5c9 context:g];
            break;
        case FullCover:
            art(g, canvas, _cover, 0, _base);
            break;
        case Tiles: {
            fill(g, canvas, 0x0b0b0d, 1);
            CGRect frame = CGRectMake(29,105,422,234);
            art(g, frame, _cover, 0, _base);
            for (NSUInteger i = 1; i < 4; i++) fill(g,CGRectMake(29+i*105-6,105,12,234),0x0b0b0d,1);
            for (NSUInteger i = 1; i < 3; i++) fill(g,CGRectMake(29,105+i*78-6,422,12),0x0b0b0d,1);
            break;
        }
        case Record:
            fill(g,canvas,0x0e0e0e,1);
            for (NSInteger radius = 121; radius >= 46; radius -= 4)
                shape(g,CGRectMake(240-radius,222-radius,2*radius,2*radius),0,YES,radius%8 == 1 ? 0x292929 : 0x19191c,1);
            artEllipse(g,CGRectMake(194,176,92,92),_cover,_accent);
            shape(g,CGRectMake(236,218,8,8),0,YES,0x0e0e0e,1);
            break;
        case Kinetic:
            art(g, canvas, _soft, 0, _base);
            fill(g, canvas, 0, .71);
            ink(g, 0, .56);
            for (NSUInteger y = 0; y < 640; y += 8)
                for (NSUInteger x = 0; x < 480; x += 8) CGContextAddEllipseInRect(g, CGRectMake(x,y,5,5));
            CGContextFillPath(g);
            rule(g,36,535,444,169,2,_accent,.73);
            for (NSUInteger i = 0; i < 4; i++) {
                CGFloat x = i%2 ? 444 : 36, y = i/2 ? 535 : 169;
                rule(g,x,y,x+(i%2 ? -27 : 27),y,3,0xffffff,.88);
                rule(g,x,y,x,y+(i/2 ? -27 : 27),3,0xffffff,.88);
            }
            [self caption:_meta.uppercaseString at:CGRectMake(35,120,350,36) face:JetBrains size:17 align:kCTTextAlignmentLeft color:0xe9e9e9 context:g];
            break;
        case RGBSplit:
            rgbArtwork(g,_cover,_base);
            gradient(g,canvas,0,0,0,.91,NO);
            break;
        case Instagram:
            art(g,CGRectMake(0,0,480,349),_cover,0,_base);
            gradient(g,CGRectMake(0,64,480,172),0,.78,0,0,NO);
            shape(g,CGRectMake(24,111,62,62),0,YES,0xd62976,1);
            artEllipse(g,CGRectMake(28,115,54,54),_cover,_base);
            [self caption:_artist at:CGRectMake(101,107,339,41) face:Bold size:25 align:kCTTextAlignmentLeft color:0xffffff context:g];
            [self caption:[@"♪  " stringByAppendingString:_title] at:CGRectMake(101,149,339,32) face:Sans size:19 align:kCTTextAlignmentLeft color:0xf5f5f5 context:g];
            fill(g,CGRectMake(0,349,480,291),mix(_base,0x0a0a0a,.8),1);
            [self caption:@"♥" at:CGRectMake(29,358,38,38) face:Bold size:32 align:kCTTextAlignmentLeft color:0xff3040 context:g];
            [self caption:@"○       ⇄       ➤                       ◇" at:CGRectMake(79,356,371,45) face:Bold size:26 align:kCTTextAlignmentLeft color:0xffffff context:g];
            break;
        case Print: {
            fill(g, canvas, 0xf1e9db, 1);
            if (_cover) {
                CGContextSaveGState(g);
                for (NSUInteger y = 0; y < 640; y += 10)
                    for (NSUInteger x = 0; x < 480; x += 10) CGContextAddEllipseInRect(g,CGRectMake(x,y,7.6,7.6));
                CGContextClip(g);
                tinted(g,canvas,_cover,0x858585);
                CGContextRestoreGState(g);
            }
            fill(g,CGRectMake(30,110,392,42),0xe24b4a,1);
            [self caption:_title.uppercaseString at:CGRectMake(41,111,370,40) face:Bold size:19 align:kCTTextAlignmentLeft color:0xffffff context:g];
            break;
        }
        case StyleCount:
            break;
    }
    CGContextRestoreGState(g);
    if (_dimArtwork && !self.coverOnly) fill(g, canvas, 0, .35);
    CGImageRef image = CGBitmapContextCreateImage(g);
    CGContextRelease(g);
    return image;
}

- (BOOL)stickers:(NSString *)line in:(CGRect)box context:(CGContextRef)g {
    NSArray *parts = [line.lowercaseString componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSMutableArray<NSString *> *words = [NSMutableArray array];
    for (NSString *part in parts) if (part.length) [words addObject:part];
    if (!words.count || words.count > 16) return NO;
    CGRect badges[16];
    CGFloat rowWidths[16] = {0};
    NSUInteger rows = 1;
    CGFloat x = 0, tile = 53, gap = 9;
    for (NSUInteger i = 0; i < words.count; i++) {
        NSAttributedString *label = [self label:words[i] face:Syne size:36 alignment:kCTTextAlignmentCenter color:0x111111 alpha:1 stroke:0];
        CTLineRef measure = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)label);
        CGFloat w = ceil(CTLineGetTypographicBounds(measure, NULL, NULL, NULL))+21;
        CFRelease(measure);
        if (w > box.size.width) return NO;
        if (x + w > box.size.width) { rows++; x = 0; }
        badges[i] = CGRectMake(x,(rows-1)*(tile+gap),w,tile);
        rowWidths[rows-1] = x + w;
        x += w + gap;
    }
    if (rows*(tile+gap) > box.size.height) return NO;
    BOOL reverse = rtl(line);
    for (NSUInteger i = 0; i < words.count; i++) {
        CGRect r = badges[i];
        NSUInteger row = (NSUInteger)(r.origin.y/(tile+gap));
        if (reverse) r.origin.x = rowWidths[row]-CGRectGetMaxX(r);
        r.origin.x += CGRectGetMidX(box)-rowWidths[row]/2;
        r.origin.y += CGRectGetMidY(box)-(rows*(tile+gap)-gap)/2;
        CGContextSaveGState(g);
        rotation(g,CGRectGetMidX(r),CGRectGetMidY(r),i%3 == 0 ? -.084 : i%3 == 1 ? .052 : -.035);
        unsigned paper = i%3 == 0 ? _accent : i%3 == 1 ? 0xffffff : 0x111111;
        fill(g,r,paper,1);
        [self caption:words[i] at:CGRectInset(r,4,0) face:Syne size:36 align:kCTTextAlignmentCenter
                 color:i%3 == 2 ? 0xffffff : 0x111111 context:g];
        CGContextRestoreGState(g);
    }
    return YES;
}

static CGRect bubble(CGContextRef g, CGRect r, unsigned color, BOOL trailing, BOOL angular, BOOL flipped) {
    CGContextSaveGState(g);
    if (flipped) {
        CGContextTranslateCTM(g,canvas.size.width,0);
        CGContextScaleCTM(g,-1,1);
    }
    if (angular) {
        CGFloat x = r.origin.x, y = r.origin.y, right = CGRectGetMaxX(r), bottom = CGRectGetMaxY(r);
        CGContextMoveToPoint(g,x+13,y);
        CGContextAddLineToPoint(g,right-10,y);
        CGContextAddLineToPoint(g,right,y+10);
        CGContextAddLineToPoint(g,right,bottom-12);
        CGContextAddLineToPoint(g,right-14,bottom-5);
        CGContextAddLineToPoint(g,x+12,bottom-5);
        CGContextAddLineToPoint(g,x,bottom);
        CGContextAddLineToPoint(g,x,y+13);
        CGContextClosePath(g);
        ink(g,color,1);
        CGContextFillPath(g);
    } else {
        shape(g,r,20,NO,color,1);
        CGFloat edge = trailing ? CGRectGetMaxX(r)-14 : r.origin.x+14;
        CGFloat tip = edge + (trailing ? 20 : -20);
        CGContextMoveToPoint(g,edge,CGRectGetMaxY(r)-23);
        CGContextAddQuadCurveToPoint(g,(edge+tip)/2,CGRectGetMaxY(r)-2,tip,CGRectGetMaxY(r));
        CGContextAddLineToPoint(g,edge,CGRectGetMaxY(r));
        CGContextClosePath(g);
        ink(g,color,1);
        CGContextFillPath(g);
    }
    CGContextRestoreGState(g);
    if (flipped) r.origin.x = canvas.size.width-CGRectGetMaxX(r);
    return r;
}

- (void)drawCue:(SGPortCardCueText *)cue context:(CGContextRef)g {
    Look look = _look;
    NSString *line = look.uppercase ? cue.line.uppercaseString : cue.line;
    CGRect text = look.text;
    BOOL resting = !line.length;
    BOOL odd = cue.index % 2 != 0;
    unsigned mainInk = look.ink;
    unsigned asideInk = look.ink;
    NSString *next = cue.next;
    NSString *translation = cue.translation;
    switch (_style) {
        case Receipt: {
            NSString *when = stamp(cue.timeMs);
            if (line.length && when.length) line = [NSString stringWithFormat:@"\u2068%@\u2069  %@", when, line];
            if (next.length && cue.nextTimeMs >= 0)
                next = [NSString stringWithFormat:@"\u2068%@\u2069  %@", stamp(cue.nextTimeMs), next.uppercaseString];
            [self caption:[NSString stringWithFormat:@"#%ld / %ld",(long)cue.index,(long)cue.count]
                       at:CGRectMake(73,513,334,30) face:Mono size:15 align:kCTTextAlignmentCenter color:0x776a57 context:g];
            break;
        }
        case Holo: {
            [self caption:resting ? SGL(@"clover.card.rest", @"REST") : SGL(@"clover.card.line", @"LINE")
                       at:CGRectMake(58,107,48,30) face:Bold size:12 align:kCTTextAlignmentLeft color:0x3c3942 context:g];
            rule(g,60,534,420,534,1,0x413b4a,.5);
            [self caption:[NSString stringWithFormat:@"♫   %@                       %ld / %ld",stamp(cue.timeMs),(long)cue.index,(long)cue.count]
                       at:CGRectMake(62,536,353,25) face:Mono size:13 align:kCTTextAlignmentLeft color:0x433d48 context:g];
            break;
        }
        case LineNumber: {
            [self caption:[NSString stringWithFormat:@"%02ld",(long)cue.index] at:CGRectMake(25,94,429,208)
                       face:Bold size:175 align:kCTTextAlignmentLeft color:mix(_accent,0x151515,.19) context:g];
            if (cue.count > 0) fill(g, CGRectMake(38,536,402*MIN(1,MAX(0,(CGFloat)cue.index/cue.count)),4), 0x151515, 1);
            break;
        }
        case Collage: {
            const unsigned palette[] = {0x302ed8,0x202027,0xe83920,0x12858c,0x6a2a3a,0x9b2b1d,0xc04916,0x5d5918,0x303035,0x4f287c};
            NSUInteger variant = (NSUInteger)MAX(0,cue.index)%10;
            NSString *texture = bounded([NSString stringWithFormat:@"%@     %@     %@     %@     %@     %@",
                cue.previous.uppercaseString, cue.next.uppercaseString, cue.line.uppercaseString,
                _artist.uppercaseString, _title.uppercaseString, cue.line.uppercaseString]);
            for (NSUInteger i = 0; i < 7; i++) {
                CGRect row = CGRectMake(7+(i*61)%61,54+i*83,470,69);
                fill(g,CGRectInset(row,1+(i*31)%108,8),palette[(variant+i*3)%10],.8);
                [self caption:texture at:row face:i%2 ? Sans : Bold size:25 align:kCTTextAlignmentLeft color:0xe9e9e9 context:g];
            }
            fill(g,CGRectMake(0,195,480,264),palette[variant],1);
            if (variant == 2 || variant == 3 || variant == 4) line = line.lowercaseString;
            break;
        }
        case Stickers:
            if ([self stickers:line in:CGRectMake(30,178,420,286) context:g]) {
                line = @"";
                text = CGRectMake(30,450,420,116);
                look.anchor = Bottom;
                asideInk = 0xffffff;
                if (translation.length || next.length)
                    gradient(g,CGRectMake(0,447,480,193),0,0,0,.92,NO);
            } else {
                shape(g, CGRectInset(text,-3,21), 9, NO, 0xf8f7f5, .95);
                line = line.lowercaseString;
            }
            break;
        case Matrix:
            if (line.length) line = [NSString stringWithFormat:@"\u2068>\u2069 %@ ▪",line];
            if (next.length) next = [@"\u2068[..]\u2069 " stringByAppendingString:next];
            rule(g,34,521,446,521,3,0x1d582e,1);
            if (cue.count > 0) rule(g,34,521,34+412*MIN(1,MAX(0,(CGFloat)cue.index/cue.count)),521,3,0x54f779,1);
            break;
        case Newspaper:
            rotation(g,240,320,-.032);
            if (cue.previous.length)
                [self caption:cue.previous at:CGRectMake(39,233,400,44) face:Serif size:22 align:kCTTextAlignmentLeft color:0x82735e context:g];
            text = CGRectMake(39,279,402,224);
            if (resting && !next.length) line = @"*  *  *";
            break;
        case Cyberpunk:
        case Messages: {
            BOOL angled = _style == Cyberpunk;
            BOOL flipped = rtl(line.length ? line : cue.previous.length ? cue.previous : next);
            if (!angled && odd) text.origin.x = 45;
            if (cue.previous.length) {
                CGRect prior = CGRectMake(35,CGRectGetMinY(text)+5,314,63);
                prior = bubble(g,prior,angled ? 0x153f51 : 0x2b2b2e,NO,angled,flipped);
                [self caption:cue.previous at:CGRectInset(prior,14,7) face:Sans size:19 align:kCTTextAlignmentLeft color:0xd9e4ed context:g];
                text.origin.y += 68;
                text.size.height -= 68;
            }
            if (line.length) {
                CGFloat reserve = (translation.length ? 35 : 0) + (next.length ? 47 : 0);
                CGRect r = CGRectMake(text.origin.x-13,text.origin.y+8,text.size.width+20,text.size.height-reserve);
                r = bubble(g,r,angled ? 0x1d735f : odd ? 0x2b2b2e : 0x0861bf,!odd,angled,flipped);
                text = CGRectInset(r,15,12);
                text.size.height += reserve;
            }
            break;
        }
        case Polaroid:
            rotation(g,240,310,-.07);
            break;
        case Twitter:
            if (cue.timeMs >= 0) [self caption:stamp(cue.timeMs) at:CGRectMake(348,216,62,27) face:Sans size:16
                                             align:kCTTextAlignmentRight color:0xadb4bd context:g];
            break;
        case OldTV:
            [self caption:SGL(@"clover.card.play", @"▶ PLAY") at:CGRectMake(95,197,105,24) face:MonoBold size:14 align:kCTTextAlignmentLeft color:0x8dffa8 context:g];
            [self caption:stamp(cue.timeMs) at:CGRectMake(302,197,82,24) face:MonoBold size:14 align:kCTTextAlignmentRight color:0x8dffa8 context:g];
            asideInk = 0xacebff;
            text = CGRectMake(100,226,280,178);
            if (resting) {
                art(g,CGRectMake(119,225,242,173),_cover,9,_base);
                if (next.length) shape(g,CGRectMake(111,326,258,76),9,NO,0x09151b,.91);
            }
            break;
        case Magazine:
            if (cue.previous.length)
                [self caption:cue.previous at:CGRectMake(29,226,345,46) face:SerifItalic size:21
                       align:kCTTextAlignmentLeft color:0xded7cb context:g];
            text.origin.y += 19;
            text.size.height -= 19;
            if (resting && !next.length) line = SGL(@"clover.card.interlude", @"Interlude");
            break;
        case Kinetic: {
            [self caption:[NSString stringWithFormat:@"%ld/%ld",(long)cue.index,(long)cue.count]
                       at:CGRectMake(378,120,67,36) face:JetBrains size:15 align:kCTTextAlignmentRight color:_accent context:g];
            CGFloat progress = cue.count > 0 ? MIN(1,MAX(0,(CGFloat)cue.index/cue.count)) : 0;
            shape(g,CGRectMake(30+408*progress,529-366*progress,12,12),0,YES,0xffffff,1);
            if (line.length && line.length <= 31) {
                [self text:line in:CGRectOffset(text,0,-68) face:look.face size:look.size*.8 align:look.alignment
                    anchor:Middle color:0xffffff alpha:.31 stroke:2 context:g];
            } else if (resting) {
                art(g,CGRectMake(123,185,234,216),_cover,6,_base);
                text = CGRectMake(47,411,386,102);
            }
            if (next.length) next = [NSString stringWithFormat:SGL(@"clover.card.next", @"NEXT  %@"),
                [NSString stringWithFormat:@"\u2068%@\u2069",next]];
            break;
        }
        case Instagram:
            if (_artist.length && line.length) line = [NSString stringWithFormat:@"\u2068%@\u2069  %@", _artist, line];
            break;
        default:
            break;
    }

    // Keep timed translations and the upcoming line in the same still even
    // when the original CSS omitted them. Space is reserved before fitting.
    Face secondary = look.face == MonoBold ? Mono :
        look.face == GeistMono ? GeistMono :
        (look.face == Serif || look.face == SerifItalic || look.face == Playfair) ? SerifItalic : Sans;
    CGFloat translationHeight = translation.length ? 43 : 0;
    CGFloat nextHeight = next.length ? 47 : 0;
    if (text.size.height < 155) {
        translationHeight = translation.length ? 29 : 0;
        nextHeight = next.length ? 32 : 0;
    }
    CGFloat asideHeight = translationHeight + nextHeight;
    CGFloat gap = asideHeight && line.length ? 6 : 0;
    CGRect content = text;
    content.size.height -= asideHeight + gap;
    CGRect main = CGRectZero;
    if (line.length) {
        if (_style == CoverLetters && _cover) {
            [self text:line in:content face:look.face size:look.size align:look.alignment anchor:look.anchor
                  color:0xfff8eb alpha:.59 stroke:2 context:g];
            CGContextSaveGState(g);
            CGContextBeginTransparencyLayer(g,NULL);
        }
        if (_style == RGBSplit || _style == OldTV) {
            [self text:line in:CGRectOffset(content,2,0) face:look.face size:look.size align:look.alignment anchor:look.anchor
                  color:0xff1851 alpha:.87 stroke:0 context:g];
            [self text:line in:CGRectOffset(content,-2,0) face:look.face size:look.size align:look.alignment anchor:look.anchor
                  color:0x2bf7ff alpha:.87 stroke:0 context:g];
        }
        main = [self text:line in:content face:look.face size:look.size align:look.alignment anchor:look.anchor
                    color:mainInk alpha:1 stroke:0 context:g];
        if (_style == CoverLetters && _cover) {
            CGContextSetBlendMode(g,kCGBlendModeSourceIn);
            CGContextBeginTransparencyLayer(g,NULL);
            art(g, content, _cover, 0, _base);
            fill(g, content, 0xffffff, .19);
            CGContextEndTransparencyLayer(g);
            CGContextEndTransparencyLayer(g);
            CGContextRestoreGState(g);
        }
    }
    CGFloat y = CGRectIsEmpty(main) ? (look.anchor == Bottom ? CGRectGetMaxY(text)-asideHeight :
                                       look.anchor == Middle ? CGRectGetMidY(text)-asideHeight/2 : CGRectGetMinY(text)) :
                                      CGRectGetMaxY(main)+gap;
    if (translationHeight)
        [self text:translation in:CGRectMake(text.origin.x,y,text.size.width,translationHeight) face:secondary
              size:translationHeight == 29 ? 15 : 21 align:look.alignment anchor:Top color:asideInk alpha:.88 stroke:0 context:g];
    if (nextHeight)
        [self text:next in:CGRectMake(text.origin.x,y+translationHeight,text.size.width,nextHeight) face:secondary
              size:nextHeight == 32 ? 16 : 22 align:look.alignment anchor:Top color:asideInk alpha:.72 stroke:0 context:g];
}

- (CGImageRef)newImageForCue:(SGPortCardCueText *)cue current:(BOOL (^)(void))current CF_RETURNS_RETAINED {
    if (!_staticArt) {
        if (!_fontMasters) [self prepareArtwork];
        _staticArt = [self newStaticArtwork];
        if (_staticArt) {
            if (_soft) { CGImageRelease(_soft); _soft = NULL; }
            if (_cover && _style != CoverLetters && _style != Kinetic && _style != OldTV) {
                CGImageRelease(_cover);
                _cover = NULL;
            }
        }
    }
    if (!_staticArt || (current && !current())) return NULL;
    if (_style == FullCover || !cue) return CGImageRetain(_staticArt);
    CGContextRef g = cardContext();
    if (!g) return NULL;
    blit(g, canvas, _staticArt);
    [self drawCue:cue context:g];
    CGImageRef image = CGBitmapContextCreateImage(g);
    CGContextRelease(g);
    return image;
}

- (void)requestCue:(SGPortCardCueText *)cue identifier:(NSString *)identifier
           current:(BOOL (^)(void))current reply:(void (^)(CGImageRef))reply {
    dispatch_async(cardQueue(), ^{
        @autoreleasepool {
            if (current && !current()) { reply(NULL); return; }
            id image = [identifier isEqualToString:self->_recentKey] ? self->_recentImage :
                       [identifier isEqualToString:self->_priorKey] ? self->_priorImage : nil;
            if (!image) image = CFBridgingRelease([self newImageForCue:cue current:current]);
            if (current && !current()) { reply(NULL); return; }
            if (image && ![identifier isEqualToString:self->_recentKey]) {
                self->_priorKey = self->_recentKey;
                self->_priorImage = self->_recentImage;
                self->_recentKey = [identifier copy];
                self->_recentImage = image;
            }
            reply((__bridge CGImageRef)image);
        }
    });
}
@end
