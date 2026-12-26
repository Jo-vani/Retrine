// Portions adapted from SpyGdev/Clover, commit c259ed9d9b3ccd7a41011f5e074bc5ec5693838c (GPL-3.0).
#import "SGPortCardDrawing.h"
#import <ImageIO/ImageIO.h>

static void check(BOOL condition, NSString *message) {
    if (condition) return;
    NSLog(@"FAIL: %@", message);
    exit(1);
}

static CGContextRef bitmap(size_t w, size_t h) {
    // Device-independent: one bitmap pixel per point, no screen or backing scale.
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef g = CGBitmapContextCreate(NULL,w,h,8,0,space,kCGBitmapByteOrder32Big | kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    return g;
}

static id sampleCover(void) {
    CGContextRef g = bitmap(512,512);
    CGContextSetRGBFillColor(g,.98,.15,.32,1);
    CGContextFillRect(g,CGRectMake(0,256,512,256));
    CGContextSetRGBFillColor(g,.095,.58,.82,1);
    CGContextFillRect(g,CGRectMake(0,0,512,256));
    CGContextSetRGBFillColor(g,1,.75,.22,1);
    CGContextFillEllipseInRect(g,CGRectMake(58,149,366,244));
    CGContextSetRGBFillColor(g,.14,.20,.27,1);
    CGContextFillEllipseInRect(g,CGRectMake(173,184,147,165));
    id image = CFBridgingRelease(CGBitmapContextCreateImage(g));
    CGContextRelease(g);
    return image;
}

static void waitFor(dispatch_semaphore_t done) {
    check(dispatch_semaphore_wait(done,dispatch_time(DISPATCH_TIME_NOW,5*NSEC_PER_SEC)) == 0,@"request completed");
}

static id render(SGPortCardDrawing *drawing, NSString *key, SGPortCardCueText *cue, BOOL (^current)(void)) {
    __block id result;
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    [drawing requestCue:cue identifier:key current:current reply:^(CGImageRef image) {
        check(!NSThread.isMainThread,@"render off main");
        result = (__bridge id)image;
        dispatch_semaphore_signal(done);
    }];
    waitFor(done);
    return result;
}

static NSData *pixels(id image) {
    CGImageRef ref = (__bridge CGImageRef)image;
    check(ref && CGImageGetWidth(ref) == 480 && CGImageGetHeight(ref) == 640,@"native card is 480×640");
    check(CGImageGetBytesPerRow(ref) == 480*4,@"RGBA card stride");
    return CFBridgingRelease(CGDataProviderCopyData(CGImageGetDataProvider(ref)));
}

static NSUInteger pixel(NSData *bytes, NSUInteger x, NSUInteger y) {
    const unsigned char *p = (const unsigned char *)bytes.bytes + (y*480+x)*4;
    check(p[3] == 255,@"opaque artwork");
    return (p[0] << 16) | (p[1] << 8) | p[2];
}

static SGPortCardCueText *cue(NSString *line, NSString *translation, NSString *next) {
    return [[SGPortCardCueText alloc] initWithLine:line translation:translation next:next
                                       previous:@"Before we started" index:4 count:15 timeMs:65000 nextTimeMs:69000];
}

@interface DecliningFontCache : NSCache
@end
@implementation DecliningFontCache
- (void)setObject:(id)object forKey:(id)key {}
@end

static void cacheTests(SGPortCardDrawing *drawing, SGPortCardCueText *text) {
    // Queue two requests before either has completed. They must return the
    // same image object, not simply two rasterizations with identical pixels.
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    __block id first, second;
    [drawing requestCue:text identifier:@"shared" current:nil reply:^(CGImageRef image) {
        first = (__bridge id)image;
        dispatch_semaphore_signal(done);
    }];
    [drawing requestCue:text identifier:@"shared" current:nil reply:^(CGImageRef image) {
        second = (__bridge id)image;
        dispatch_semaphore_signal(done);
    }];
    waitFor(done);
    waitFor(done);
    check(first && first == second, @"simultaneous consumers share the raster");
    check(!render(drawing,@"shared",text,^BOOL { return NO; }),@"stale requests do not receive cached images");
    [drawing setValue:[DecliningFontCache new] forKey:@"sizedFonts"];
    check([pixels(first) isEqual:pixels(render(drawing,@"other",text,nil))], @"fallback fonts survive refused cache inserts");
    check(render(drawing,@"shared",text,nil) == first,@"previous cue still hits the cache");
    check([pixels(first) isEqual:pixels(render(drawing,@"third",text,nil))], @"repeated sizes render without a cache");
    render(drawing,@"fourth",text,nil);
    check(render(drawing,@"shared",text,nil) != first,@"two-image bound evicts old cues");
    __block BOOL current = YES;
    SGPortCardDrawing *interrupted = [[SGPortCardDrawing alloc] initWithStyle:@{} dimArtwork:NO
        cover:^CGImageRef { current = NO; return NULL; } title:@"Stopped" artist:nil album:nil fontFolders:nil];
    check(!render(interrupted,@"interrupted",text,^BOOL { return current; }),
          @"a cue invalidated before completion returns no image");
    check(render(interrupted,@"interrupted",text,nil) != nil,@"stale work does not poison retry");
}

static CGRect changes(NSData *a, NSData *b) {
    CGRect bounds = CGRectNull;
    const uint32_t *left = a.bytes, *right = b.bytes;
    for (NSUInteger i = 0; i < 480*640; i++)
        if (left[i] != right[i]) bounds = CGRectUnion(bounds,CGRectMake(i%480,i/480,1,1));
    check(!CGRectIsNull(bounds),@"visible ink");
    return bounds;
}

static void direction(NSString *name, SGPortCardDrawing *drawing) {
    if ([@[@"Receipt",@"Matrix",@"Instagram Style",@"Truetone",@"Print"] containsObject:name]) {
        NSData *blank = pixels(render(drawing,@"blank",cue(nil,nil,nil),nil));
        CGRect left = changes(blank,pixels(render(drawing,@"en",cue(@"Hi",nil,nil),nil)));
        NSData *arabic = pixels(render(drawing,@"ar",cue(@"يا!",nil,nil),nil));
        CGRect right = changes(blank,arabic);
        check(CGRectGetMidX(left)<240 && CGRectGetMidX(right)>240, [name stringByAppendingString:@" directional ink"]);
        if ([name isEqual:@"Print"])
            check(CGRectGetMaxX(right)==444 && CGRectGetMinX(right)>240 && pixel(arabic,443,530)==0x111111,@"Print right highlight");
    } else if ([name isEqual:@"Stickers"]) {
        NSData *badges = pixels(render(drawing,@"badges",cue(@"שלום עולם",nil,nil),nil));
        NSUInteger whiteLeft = 0, whiteRight = 0;
        for (NSUInteger y=295;y<346;y++) for (NSUInteger x=50;x<430;x++)
            if (pixel(badges,x,y)==0xffffff) { if (x<240) whiteLeft++; else whiteRight++; }
        check(whiteLeft>100 && whiteLeft>whiteRight,@"second white badge flows left");
    } else if ([name hasPrefix:@"Cyberpunk"] || [name isEqual:@"Messages"]) {
        BOOL cyber = [name hasPrefix:@"Cyberpunk"];
        unsigned fill = cyber ? 0x1d735f : 0x0861bf;
        NSData *left = pixels(render(drawing,@"ltr",cue(@"Hi",nil,nil),nil));
        NSData *right = pixels(render(drawing,@"rtl",cue(@"שלום",nil,nil),nil));
        check(pixel(left,405,400)==fill && pixel(left,74,400)!=fill &&
              pixel(right,405,400)!=fill && pixel(right,74,400)==fill,@"mirrored message bubble");
        NSUInteger x = cyber ? 95 : 437, y = cyber ? 547 : 538;
        check(pixel(left,x,y)==fill && pixel(right,479-x,y)==fill,@"mirrored tail");
    }
}

static SGPortCardDrawing *custom(NSDictionary *style, id cover, BOOL dim) {
    return [[SGPortCardDrawing alloc] initWithStyle:style dimArtwork:dim
        cover:^CGImageRef { return cover ? CGImageRetain((__bridge CGImageRef)cover) : NULL; }
        title:@"Song" artist:@"Artist" album:nil fontFolders:nil];
}

static void customTests(NSURL *root, id cover, NSMutableSet *distinct) {
    for (NSString *file in @[@"solid.json",@"cover.json"]) {
        NSData *json = [NSData dataWithContentsOfURL:[root URLByAppendingPathComponent:file]];
        NSDictionary *style = [NSJSONSerialization JSONObjectWithData:json options:0 error:nil][@"style"];
        SGPortCardDrawing *drawing = custom(style,cover,NO);
        SGPortCardCueText *words = cue(@"HELLO",nil,nil);
        NSData *base = pixels(render(drawing,@"words",words,nil));
        [distinct addObject:base];
        CGRect ink = changes(base,pixels(render(drawing,@"empty",cue(nil,nil,nil),nil)));
        if ([file isEqual:@"solid.json"]) {
            check(pixel(base,10,10)==0x000080 && ink.size.height>23,@"navy, 36px");
        } else {
            check(pixel(base,10,10)!=pixel(base,10,630) && ink.size.height<24,@"cover, 28px");
            NSData *dim = pixels(render(custom(style,cover,YES),@"dim",words,nil));
            check((pixel(dim,10,10)>>16)<(pixel(base,10,10)>>16) && pixel(dim,10,630)<pixel(base,10,630),
                  @"dimming darkens both ends of the artwork");
        }
    }
    SGPortCardCueText *sample = cue(@"High contrast",nil,nil);
    NSDictionary *paperStyle = @{@"id":@"paper", @"css":@".card{background-color:#efe7da}body{background:black}"};
    check(pixel(pixels(render(custom(paperStyle,cover,NO),@"paper",sample,nil)),0,0)==0xefe7da,
          @"card background-color overrides body regardless of declaration order");
    NSDictionary *coverStyle = @{@"id":@"art", @"css":@".bg{background:var(--cover) center / cover}.card{background:white}"};
    NSData *art = pixels(render(custom(coverStyle,cover,NO),@"art",sample,nil));
    check(pixel(art,10,10)!=pixel(art,10,630),@"explicit cover overrides solid card");
    for (NSString *unit in @[@"8cqw",@"2em",@"2rem",@"6cqh",@"38px"]) {
        NSString *css = [NSString stringWithFormat:@".bg{background:#f2efe8}.card{background:black;color:#111}body{color:white}.line{font-size:%@}",unit];
        SGPortCardDrawing *paper = custom(@{@"id":@"paper",@"css":css},cover,NO);
        NSData *words = pixels(render(paper,@"words",sample,nil));
        CGRect ink = changes(words,pixels(render(paper,@"empty",cue(nil,nil,nil),nil)));
        check(pixel(words,0,0)==0xf2efe8 && [words rangeOfData:[NSData dataWithBytes:"\x11\x11\x11\xff" length:4]
             options:0 range:NSMakeRange(0,words.length)].location!=NSNotFound,@"inherited dark ink on light paper");
        check(ink.size.height>=30 && ink.size.height<40,[@"readable size: " stringByAppendingString:unit]);
    }
    NSData *plain = pixels(render(custom(@{},cover,NO),@"plain",sample,nil));
    for (NSString *size in @[@"calc(8cqw * 2)",@"var(--size)",@"8vh"]) {
        NSString *css = [NSString stringWithFormat:@".line{font-size:%@}",size];
        check([plain isEqual:pixels(render(custom(@{@"css":css},cover,NO),@"words",sample,nil))],@"unsupported size uses default");
    }
    NSDictionary *style = @{@"css":@".bg{background:#000}.line{color:#f00;text-align:left;text-transform:uppercase;font-family:monospace}.card{color:white}"};
    SGPortCardDrawing *drawing = custom(style,cover,NO);
    NSData *blank = pixels(render(drawing,@"blank",cue(nil,nil,nil),nil));
    NSData *lower = pixels(render(drawing,@"lower",cue(@"hello",nil,nil),nil));
    check([lower isEqual:pixels(render(drawing,@"upper",cue(@"HELLO",nil,nil),nil))],@"uppercase");
    check(CGRectGetMaxX(changes(blank,lower))<240 &&
          CGRectGetMinX(changes(blank,pixels(render(drawing,@"short",cue(@"A: א",nil,nil),nil))))>240,@"Latin prefix and short RTL");
    check([lower rangeOfData:[NSData dataWithBytes:"\xff\x00\x00\xff" length:4] options:0 range:NSMakeRange(0,lower.length)].location!=NSNotFound,@"red ink");
    for (NSString *unit in @[@"Wide lyrics ",@"내가 제일 좋아하는 노래 ",@"日本語漢字 ",@"مرحبا بالعالم ",@"👩🏽‍🎤🎵"]) {
        NSMutableString *longText = [NSMutableString string];
        for (int i=0;i<100;i++) [longText appendString:unit];
        SGPortCardCueText *text = cue(longText,@"pronunciation",nil);
        CGRect ink = changes(blank,pixels(render(drawing,unit,text,nil)));
        check(CGRectContainsRect(CGRectMake(36,148,408,340),ink) && ink.size.height>100,@"wrapped and clipped within card");
        check([text.line hasSuffix:@"…"] && [longText hasPrefix:[text.line substringToIndex:text.line.length-1]],@"bounded original prefix");
    }
    __weak SGPortCardDrawing *prior;
    for (NSUInteger track=0;track<24;track++) @autoreleasepool {
        SGPortCardDrawing *current = custom(@{},cover,NO);
        for (NSUInteger i=0;i<5;i++) {
            NSString *key = @(i).stringValue;
            check(render(current,key,cue(key,@"reading",nil),nil)!=nil,@"track cue");
        }
        check(!prior,@"retired track released by serial worker");
        prior = current;
    }
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc < 3 || argc > 4) {
            fprintf(stderr,"usage: native-cards LOCK_SCREEN_FIXTURES CUSTOM_FIXTURES [contact-sheet.png]\n");
            return 2;
        }
        NSURL *root = [NSURL fileURLWithPath:@(argv[1]) isDirectory:YES];
        NSURL *fonts = [root.URLByDeletingLastPathComponent URLByAppendingPathComponent:@"Fonts" isDirectory:YES];
        NSArray *files = [[NSFileManager.defaultManager contentsOfDirectoryAtPath:root.path error:nil]
                           sortedArrayUsingSelector:@selector(compare:)];
        NSMutableSet *distinct = [NSMutableSet set];
        NSMutableSet *distinctNoCover = [NSMutableSet set];
        id cover = sampleCover();
        NSString *line = @"When the lights go down";
        NSString *translation = @"Quand les lumières s’éteignent";
        NSString *next = @"We keep singing";
        SGPortCardCueText *standard = cue(line,translation,next);
        SGPortCardCueText *changedTranslation = cue(line,@"明かりが消えるとき",next);
        SGPortCardCueText *changedNext = cue(line,translation,@"الأغنية التالية");
        SGPortCardCueText *rest = cue(nil,nil,next);
        SGPortCardCueText *empty = cue(nil,nil,nil);
        NSMutableString *longLine = [NSMutableString string];
        for (NSUInteger i = 0; i < 80; i++) [longLine appendString:@"🎙️The sound goes on — مرحبا — こんにちは — "];
        SGPortCardCueText *longCue = cue(longLine,translation,next);
        check(longCue.line.length <= 384 && [longCue.line hasSuffix:@"…"],@"bounded Unicode cue");
        CGContextRef sheet = argc == 4 ? bitmap(6*144,5*192) : NULL;
        double coldTime = 0, warmTime = 0, cacheTime = 0;
        NSUInteger count = 0, coverOnly = 0;
        for (NSString *file in files) @autoreleasepool {
            if (![file.pathExtension isEqual:@"json"]) continue;
            NSData *data = [NSData dataWithContentsOfURL:[root URLByAppendingPathComponent:file]];
            NSDictionary *style = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil][@"style"];
            NSString *name = style[@"name"];
            __block NSUInteger coverLoads = 0;
            SGPortCardDrawing *drawing = [[SGPortCardDrawing alloc] initWithStyle:style dimArtwork:NO
                cover:^CGImageRef{ coverLoads++; return CGImageRetain((__bridge CGImageRef)cover); }
                title:@"After Hours" artist:@"Test & Co." album:@"Volume One" fontFolders:@[fonts]];
            check(drawing.hasNativeStyle, [@"mapped fixture: " stringByAppendingString:name]);
            check(coverLoads == 0,@"no artwork decode before the first request");
            double start = NSProcessInfo.processInfo.systemUptime;
            id image = render(drawing,@"line",standard,nil);
            coldTime += NSProcessInfo.processInfo.systemUptime-start;
            NSData *base = pixels(image);
            [distinct addObject:base];
            if (sheet)
                CGContextDrawImage(sheet,CGRectMake((count%6)*144,(4-count/6)*192,144,192),(__bridge CGImageRef)image);
            count++;

            if (drawing.coverOnly) {
                coverOnly++;
                check([name isEqual:@"Fullscreen Cover"] && image == render(drawing,@"rest",rest,nil),
                      @"Fullscreen Cover ignores lyric cues");
                check(pixel(base,10,10) == 0xfa2652 && pixel(base,10,630) == 0x1894d1,
                      @"Fullscreen Cover is upright and not dimmed");
                check([base isEqual:pixels(render(custom(style,cover,YES),@"dim",standard,nil))],
                      @"Fullscreen Cover ignores whole-artwork dimming");
            } else {
                start = NSProcessInfo.processInfo.systemUptime;
                id other = render(drawing,@"translation",changedTranslation,nil);
                warmTime += NSProcessInfo.processInfo.systemUptime-start;
                check(![base isEqual:pixels(other)], [name stringByAppendingString:@" renders changed translations"]);
                check(![base isEqual:pixels(render(drawing,@"next",changedNext,nil))], [name stringByAppendingString:@" renders changed next lines"]);
                check(![pixels(render(drawing,@"rest",rest,nil)) isEqual:pixels(render(drawing,@"empty",empty,nil))],
                      [name stringByAppendingString:@" renders next line during a rest"]);
                check(![base isEqual:pixels(render(drawing,@"long",longCue,nil))], [name stringByAppendingString:@" fits long multilingual lines"]);
            }
            id repeat = render(drawing,@"line",standard,nil);
            start = NSProcessInfo.processInfo.systemUptime;
            for (NSUInteger i = 0; i < 40; i++)
                check(render(drawing,@"line",standard,nil) == repeat,@"cache-hit identity");
            cacheTime += NSProcessInfo.processInfo.systemUptime-start;
            check(coverLoads == 1,@"artwork prepared once despite several cues");

            direction(name,drawing);
            SGPortCardDrawing *noCover = [[SGPortCardDrawing alloc] initWithStyle:style dimArtwork:NO cover:nil
                title:@"After Hours" artist:@"Test & Co." album:@"Volume One" fontFolders:@[fonts]];
            [distinctNoCover addObject:pixels(render(noCover,@"no-cover",standard,nil))];
            // Fixtures with recognizable chrome must preserve it independently
            // of text. Coordinates are well inside the flat portions.
            if ([name isEqual:@"Receipt"]) check(pixel(base,61,154) == 0xf3efe6,@"Receipt paper");
            if ([name isEqual:@"Subtitles"]) check(pixel(base,50,100) == 0 && pixel(base,50,585) == 0,@"letterbox bars");
            if ([name isEqual:@"Tiles"]) check(pixel(base,134,151) == 0x0b0b0d && pixel(base,60,151) != 0x0b0b0d,@"Tiles crop and gutters");
            if ([name isEqual:@"Polaroid"]) check(pixel(base,100,488) == 0xf6f3ec,@"Polaroid border");
            if ([name isEqual:@"Window"]) {
                check(pixel(base,127,116) == 0xefe7da && pixel(base,234,116) != 0xefe7da,@"Window arch artwork");
                NSMutableDictionary *import = [style mutableCopy];
                import[@"id"] = @"imported-window";
                for (NSUInteger i=0;i<2;i++) {
                    NSData *paper = pixels(render(custom(import,i ? cover : nil,NO),@"window",cue(@"High contrast",nil,nil),nil));
                    check(pixel(paper,0,0)==0xefe7da && [paper rangeOfData:[NSData dataWithBytes:"\x1d\x1a\x2e\xff" length:4]
                          options:0 range:NSMakeRange(0,paper.length)].location!=NSNotFound,
                          i ? @"imported Window contrast with cover" : @"imported Window contrast without cover");
                }
            }
            if ([name isEqual:@"Cover in letters"])
                check(pixel(base,40,315) != 0xffffff && ![base isEqual:pixels(render(drawing,@"no-line",cue(nil,translation,next),nil))],
                      @"art-filled lettering changes with the cue");
        }
        check(count == 27 && distinct.count == count && distinctNoCover.count == count && coverOnly == 1,
              @"27 distinct native fixtures, with and without artwork");
        SGPortCardDrawing *fallback = [[SGPortCardDrawing alloc] initWithStyle:@{} dimArtwork:NO cover:nil
            title:@"Unknown import" artist:nil album:nil fontFolders:nil];
        check(!fallback.hasNativeStyle && !fallback.coverOnly,@"unknown fixture uses the plain fallback");
        check(![pixels(render(fallback,@"with-text",standard,nil)) isEqual:pixels(render(fallback,@"without-text",empty,nil))],@"fallback draws lyrics");
        cacheTests(fallback,standard);
        [distinct addObject:pixels(render(custom(@{},cover,NO),@"plain",cue(@"HELLO",nil,nil),nil))];
        customTests([NSURL fileURLWithPath:@(argv[2]) isDirectory:YES],cover,distinct);
        check(distinct.count==30,@"bundled cards, Plain and two imported styles");
        for (NSString *edition in @[@"Newspaper",@"Messages",@"Duotone"]) {
            SGPortCardDrawing *drawing = custom(@{@"edition":edition},cover,NO);
            NSData *base = pixels(render(drawing,@"edition",standard,nil));
            check(![distinct containsObject:base],@"distinct built-in edition");
            [distinct addObject:base];
            check(![base isEqual:pixels(render(drawing,@"changed",changedTranslation,nil))],@"edition follows translations");
            check(![base isEqual:pixels(render(drawing,@"blank",nil,nil))],@"text-free edition for timed words");
        }
        if (sheet) {
            CGImageRef sheetImage = CGBitmapContextCreateImage(sheet);
            CGImageDestinationRef dest = CGImageDestinationCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:@(argv[3])],
                                                                         CFSTR("public.png"),1,NULL);
            check(dest != NULL,@"contact sheet output");
            CGImageDestinationAddImage(dest,sheetImage,NULL);
            check(CGImageDestinationFinalize(dest),@"contact sheet saved");
            CFRelease(dest);
            CGImageRelease(sheetImage);
            CGContextRelease(sheet);
        }
        printf("%lu styles; distinct with/without cover; lyric/rest/Unicode, fallback, cancellation and cache checks passed\n",
               (unsigned long)count);
        printf("Mac, 480×640: %.2f ms first render, %.2f ms new cue with cached artwork, %.3f ms cache hit (means)\n",
               1000*coldTime/count,1000*warmTime/(count-coverOnly),1000*cacheTime/(count*40));
    }
}
