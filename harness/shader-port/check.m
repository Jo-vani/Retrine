// Portions adapted from SpyGdev/Clover, commit c259ed9d9b3ccd7a41011f5e074bc5ec5693838c (GPL-3.0).
// Exercise the parser, line atlas builder and Metal pipelines on the host.
#import "Shared/ShaderPort/SGShaderPortStore.m"
#import "Shared/ShaderPort/SGPortLine.m"
#import "Shared/ShaderPort/SGPortRenderer.m"
#import "metal-failure.h"
#import "Redesigned/ShaderPort/SGRShaderSound.m"
#include "clover_wgsl.h"

static void checkSpectrum(void) {
    float samples[4096], bins[128], wave[256], bands[SGPortBands];
    for (int i=0; i<4096; i++) samples[i] = .7*sin(2*M_PI*440*i/48000.);
    SGRSpectrumPrepare();
    SGRShaderDetailReader(YES,YES,YES);
    SGRSpectrumFeed(samples,4096,48000);
    uint64_t generation = SGRShaderSound(0,bands,bins,wave,NULL);
    CHECK(generation);
    CHECK(wave[0] == samples[3840] && wave[255] == samples[4095]);
    int peak = 0;
    for (int i=1; i<128; i++) if (bins[i]>bins[peak]) peak = i;
    CHECK(peak >= 47 && peak <= 51 && bins[peak] > .5);
    bins[peak] = .125;
    wave[0] = 0;
    CHECK(SGRShaderSound(generation,bands,bins,wave,NULL) == generation && bins[peak] == .125 && wave[0] == 0);
    SGRShaderDetailReader(NO,YES,YES);
}

static SGPortLine *fixture(id<MTLDevice> device, NSDictionary *manifest) {
    SGPortWord *a = [SGPortWord new], *b = [SGPortWord new];
    a.text = @"Say"; a.bounds = CGRectMake(0,0,50,32); a.end = .7;
    b.text = @"hello"; b.bounds = CGRectMake(56,0,60,32); b.start = .7; b.end = 2;
    SGPortLine *line = [[SGPortLine alloc] initWithDevice:device words:@[a,b] size:CGSizeMake(122,32) em:24 scale:1 manifest:manifest];
    SGPortLineRecord record = line.record;
    record.rect = (simd_float4){17,78,122,32};
    record.index = 1; record.singing = 1; record.end = record.sungEnd = 2;
    line.record = record;
    CHECK(line && line.words.pixelFormat == MTLPixelFormatR8Uint && line.data.height == 4);
    uint8_t ids[2];
    for (int i=0; i<2; i++)
        [line.words getBytes:ids+i bytesPerRow:1 fromRegion:MTLRegionMake2D(25+60*i-record.texRect.x,16-record.texRect.y,1,1) mipmapLevel:0];
    CHECK(ids[0] == 0 && ids[1] == 1);
    return line;
}

// Motion Edit reconstructs the glyph pivot with row.top + row.baseline.
// Check the actual GPU table and rendered rows for a two-line timed lyric.
static SGPortLine *checkWrappedLyrics(SGPortRenderer *r, NSDictionary *manifest) {
    SGPortWord *a = [SGPortWord new], *b = [SGPortWord new];
    a.text = b.text = @"Clover";
    a.bounds = CGRectMake(0, 0, 84, 32);
    b.bounds = CGRectMake(32, 38, 84, 32);
    a.end = b.start = 1;
    b.end = 2;
    SGPortLine *line = [[SGPortLine alloc] initWithDevice:r.device words:@[a,b] size:CGSizeMake(122,70)
                                                    em:24 scale:2 manifest:manifest];
    CHECK(line && line.record.rowCount == 2);
    simd_float4 rows[2], spans[2];
    [line.data getBytes:rows bytesPerRow:sizeof(rows) fromRegion:MTLRegionMake2D(0,2,2,1) mipmapLevel:0];
    [line.data getBytes:spans bytesPerRow:sizeof(spans) fromRegion:MTLRegionMake2D(0,3,2,1) mipmapLevel:0];
    for (int i = 0; i < 2; i++) {
        CHECK(rows[i].z > 0 && rows[i].z <= rows[i].y);
        CHECK(fabsf(rows[i].x + rows[i].z - (i * 38 + rows[0].z)) < .01f);
        if ([manifest[@"layout"][@"align"] isEqual:@"center"])
            CHECK(fabsf((spans[i].x + spans[i].y) * .5f - 61) < .01f);
        uint8_t pixels[64][244][4];
        int x = roundf(-line.record.texRect.x * 2), y = roundf((rows[i].x - line.record.texRect.y) * 2);
        [line.glyphs getBytes:pixels bytesPerRow:sizeof(pixels[0]) fromRegion:MTLRegionMake2D(x,y,244,64) mipmapLevel:0];
        int ink = 0;
        for (int j=0; j<64; j++) for (int k=0; k<244; k++) ink += pixels[j][k][0] > 128;
        CHECK(ink > 100);
    }
    return line;
}

static NSData *render(SGPortRenderer *r, float time, BOOL lines) {
    MTLTextureDescriptor *d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm width:160 height:224 mipmapped:NO];
    d.storageMode = MTLStorageModeShared;
    d.usage = MTLTextureUsageRenderTarget;
    id<MTLTexture> tex = [r.device newTextureWithDescriptor:d];
    SGPortFrame f = {.size={160,224},.scale=1,.time=time,.sinceTrackChange=time,.delta=1.f/60,.index=(uint32_t)(time*60),
        .position=time,.duration=120,.rate=1,.playing=YES,.lineCount=3,.focusLine=1,.em=24,.anchor=78,.margin=17,
        .bass=.5*time,.mid=.3*time,.treble=.6,.beat=.7*time,.beatCount=floor(time*2),.bpm=110,
        .motion=time,.trackSeed=.34,.tiltX=.3*time,.tiltY=-.1*time};
    [r.lines.firstObject updateAt:time];
    NSArray *saved = r.lines;
    if (!lines) r.lines = nil;
    id<MTLCommandBuffer> cmd = [r draw:f into:tex opaque:NO];
    r.lines = saved;
    [cmd commit]; [cmd waitUntilCompleted];
    if (cmd.status != MTLCommandBufferStatusCompleted) { NSLog(@"GPU error %@",cmd.error); return nil; }
    NSMutableData *data = [NSMutableData dataWithLength:160*d.height*4];
    [tex getBytes:data.mutableBytes bytesPerRow:160*4 fromRegion:MTLRegionMake2D(0,0,160,d.height) mipmapLevel:0];
    return data;
}

// A changing frame alone cannot prove parameter packing, texture rows or feedback.
static void checkBindings(void) {
    SGPortShader *s = [SGPortShader new];
    s.source = @"#include <metal_stdlib>\nusing namespace metal;\n"
        "struct Bank { float4 inner[4]; }; struct Frame { Bank paramSlots; };"
        "vertex float4 cloverVertex(uint i [[vertex_id]]) {return float4(float2((i<<1)&2u,i&2u)*2-1,0,1);}"
        "fragment float4 other() {return float4(0);}"
        "fragment float4 cloverFragment(constant Frame& f [[buffer(0)]],"
        "texture2d<float> cloverPreviousTexture [[texture(4)]],texture2d<float> cloverSoundTexture [[texture(2)]]) {"
        "float4 p=f.paramSlots.inner[3];"
        "float last=cloverPreviousTexture.read(uint2(0)).r;"
        "return float4(last+p.x,p.y+cloverSoundTexture.read(uint2(127,0)).x,"
        "p.z+p.w+cloverSoundTexture.read(uint2(255,1)).x,1);}";
    s.params = paramsFromArray(@[@{@"id":@"tint",@"type":@"color",@"default":@"#204010",@"slot":@12},
                                 @{@"id":@"gain",@"default":@.25,@"slot":@15}],s);
    withoutCommandQueue(^{
        SGPortRenderer *failed = [[SGPortRenderer alloc] initWithShader:s];
        CHECK(failed.problem && failed.failure == SGPortFailureRetryable);
    });
    withLibraryError(MTLLibraryErrorCompileFailure, ^{
        SGPortRenderer *failed = [[SGPortRenderer alloc] initWithShader:s];
        CHECK(failed.problem && failed.failure == SGPortFailurePermanent);
    });
    SGPortRenderer *r = [[SGPortRenderer alloc] initWithShader:s];
    CHECK(!r.problem && r.failure == SGPortFailureNone && r.feedback && r.wantsAudio && r.wantsSound);
    id<MTLTexture> sdr = [r reuse:nil width:8 height:8 format:MTLPixelFormatBGRA8Unorm];
    CHECK(sdr && [r reuse:sdr width:8 height:8 format:MTLPixelFormatBGRA8Unorm] == sdr);
    CHECK([r reuse:sdr width:16 height:8 format:MTLPixelFormatBGRA8Unorm].width == 16);
    CHECK([r reuse:sdr width:8 height:16 format:MTLPixelFormatBGRA8Unorm].height == 16);
    id<MTLTexture> hdr = [r reuse:sdr width:8 height:8 format:MTLPixelFormatRGBA16Float];
    CHECK(hdr.pixelFormat == MTLPixelFormatRGBA16Float);
    CHECK([r reuse:hdr width:8 height:8 format:MTLPixelFormatBGRA8Unorm].pixelFormat == MTLPixelFormatBGRA8Unorm);
    float spectrum[128] = {}, wave[256] = {};
    spectrum[127] = .25;
    wave[255] = -.125;
    [r takeSound:spectrum wave:wave];
    NSData *first = render(r,0,NO), *second = render(r,0,NO);
    const uint8_t *a = first.bytes, *b = second.bytes;
    CHECK(a && b && a[0]==48 && a[1]==128 && a[2]==32 && b[2]==64);
    SGShaderPortFeed *feed = [SGShaderPortFeed new];
    feed.trackURI = @"another";
    [r takeFeed:feed];
    CHECK([first isEqual:render(r,0,NO)]);
    MTLTextureDescriptor *desc = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm
        width:1 height:1 mipmapped:NO];
    desc.usage = MTLTextureUsageRenderTarget;
    desc.storageMode = MTLStorageModeShared;
    id<MTLTexture> targets[3];
    id<MTLCommandBuffer> commands[3];
    SGPortFrame f = {.size={1,1},.scale=1};
    for (int i=0; i<3; i++) {
        CHECK([r beginFrame]);
        spectrum[127] = i * .125;
        [r takeSound:spectrum wave:wave];
        targets[i] = [r.device newTextureWithDescriptor:desc];
        commands[i] = [r draw:f into:targets[i] opaque:YES];
        CHECK(commands[i]);
    }
    [r purgeLiveTextures];
    CHECK(![r beginFrame]);
    for (int i=0; i<3; i++) {
        [commands[i] commit]; [commands[i] waitUntilCompleted];
        CHECK(commands[i].status == MTLCommandBufferStatusCompleted);
        uint8_t pixel[4];
        [targets[i] getBytes:pixel bytesPerRow:4 fromRegion:MTLRegionMake2D(0,0,1,1) mipmapLevel:0];
        CHECK(pixel[1] == 64+i*32 && pixel[2] == (i+1)*32);
        CHECK([r beginFrame]);
        [r cancelFrame];
        CHECK(![r draw:f into:nil opaque:NO]);
    }
    CHECK(![r valueForKey:@"previous"]);
    spectrum[127] = .25;
    [r takeSound:spectrum wave:wave];
    CHECK([first isEqual:render(r,0,NO)]);
    s.source = [[s.source stringByReplacingOccurrencesOfString:@"cloverSoundTexture" withString:@"artwork"]
        stringByReplacingOccurrencesOfString:@"texture(2)" withString:@"texture(3)"];
    SGPortRenderer *silent = [[SGPortRenderer alloc] initWithShader:s];
    CHECK(!silent.problem && !silent.wantsAudio);
}

static void checkState(NSString *path) {
    NSString *wgsl = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
    CHECK(wgsl.length);
    char *error = NULL;
    char *source = clover_msl(wgsl.UTF8String, &error);
    if (!source) HARNESS_FAIL(@"WGSL: %s", error);
    SGPortShader *shader = [SGPortShader new];
    shader.identifier = @"smoke.wgsl";
    shader.source = @(source);
    clover_free(source);
    shader.params = paramsFromArray(@[@{@"id":@"increment", @"slot":@4, @"default":@0.6}],shader);
    SGPortRenderer *renderer = [[SGPortRenderer alloc] initWithShader:shader];
    if (renderer.problem) HARNESS_FAIL(@"state pipeline: %@", renderer.problem);
    NSData *first = render(renderer, 0, NO), *second = render(renderer, 0, NO);
    CHECK(first.length && second.length);
    // The fixture adds 0.6 to state, then averages state and the preceding frame with four blank inputs.
    int initial = ((const uint8_t *)first.bytes)[2], next = ((const uint8_t *)second.bytes)[2];
    CHECK((initial == 25 || initial == 26) && next == 55);
    SGPortRenderer *other = [[SGPortRenderer alloc] initWithShader:shader];
    CHECK([first isEqual:render(other, 0, NO)]);
    NSLog(@"Stateful WGSL red: %d -> %d", initial, next);
}

static void checkLineOverlay(SGPortShader *player, SGPortShader *line) {
    CHECK(player.drawsBackground && line.linePass && !line.drawsBackground);
    SGPortRenderer *field = [[SGPortRenderer alloc] initWithShader:player];
    SGPortRenderer *words = [[SGPortRenderer alloc] initWithShader:line];
    words.lines = @[fixture(words.device, line.manifest)];
    NSData *before = render(field, 0, NO), *overlay = render(words, .5, YES);
    NSData *beneath = render(field, .5, NO), *after = render(field, 1, NO);
    CHECK(before && overlay && beneath && after);
    const uint8_t *pixels = overlay.bytes;
    BOOL ink = NO;
    for (int y = 78; y < 78+32; y++) for (int x = 17; x < 17+122; x++)
        if (pixels[(y*160+x)*4+3] == 255) ink = YES;
    CHECK(pixels[3] == 0 && ink);
    CHECK(((const uint8_t *)beneath.bytes)[3] && ![before isEqual:beneath] && ![beneath isEqual:after]);
    line.source = [line.source stringByReplacingOccurrencesOfString:@"uint i [[vertex_id]]"
        withString:@"texture2d<float> cloverSoundTexture [[texture(3)]], uint i [[vertex_id]]"];
    line.source = [line.source stringByReplacingOccurrencesOfString:@"float2 uv = float2(i"
        withString:@"float2 uv = cloverSoundTexture.read(uint2(0)).xy + float2(i"];
    SGPortRenderer *invalid = [[SGPortRenderer alloc] initWithShader:line];
    CHECK(invalid.problem && invalid.failure == SGPortFailurePermanent);
}

int main(int argc, char **argv) { @autoreleasepool {
    if (argc != 3) return 2;
    checkSpectrum();
    checkBindings();
    checkState(@(argv[2]));
    NSMutableDictionary *library = [NSMutableDictionary dictionary];
    collect([NSURL fileURLWithPath:@(argv[1])], YES, library);
    CHECK(library.count);
    library[@"player"] = prism(SGShaderPortSpotPlayer);
    NSURL *lineFile = [[NSURL fileURLWithPath:@(__FILE__)] URLByDeletingLastPathComponent];
    checkLineOverlay(library[@"player"], SGShaderPortRead([lineFile URLByAppendingPathComponent:@"fixtures/lyrics/line.metal"], SGShaderPortSpotLyrics));
    NSUInteger player=0, lyrics=0, failed=0, changed=0, feedback=0, backgrounds=0, maps=0, atlases=0;
    SGShaderPortFeed *feed = [SGShaderPortFeed new];
    feed.labels = @[@"Title",@"Artist",@"Album"];
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1;
    feed.artwork = [[UIGraphicsImageRenderer.alloc initWithSize:CGSizeMake(64,64) format:format] imageWithActions:^(id ctx){
        [NSColor.orangeColor setFill]; NSRectFill(NSMakeRect(0,0,64,64));
        [NSColor.blueColor setFill]; NSRectFill(NSMakeRect(0,0,32,32));
    }];
    float spectrum[128], wave[256];
    for (int i=0;i<256;i++) { wave[i]=sinf(i*.125); spectrum[i%128]=.5+.4*sinf(i*.33); }
    for (SGPortShader *s in library.allValues) @autoreleasepool {
        if (s.lockStyle) continue; // Covered by native-cards.sh, not Metal.
        SGPortRenderer *r = s.problem ? nil : [[SGPortRenderer alloc] initWithShader:s];
        if (!r || r.problem) { NSLog(@"FAIL %@: %@",s.name,s.problem ?: r.problem); failed++; continue; }
        [r takeFeed:feed];
        [r takeSound:spectrum wave:wave];
        if (r.wantsWordAtlas) {
            atlases++;
            NSMutableArray *rows = [NSMutableArray array];
            for (int i=0;i<4;i++) {
                SGPortWord *a = [SGPortWord new], *b = [SGPortWord new];
                a.text = @"Say"; b.text = @"hello";
                a.start = (i-1)*2; a.end = b.start = a.start+.7; b.end = a.start+2;
                [rows addObject:@[a,b]];
            }
            [r takeLyricRows:rows timing:2];
            if ([s.name hasPrefix:@"Depth"]) {
                NSData *sung = render(r,1.2,YES);
                for (NSArray *row in rows) for (SGPortWord *word in row) word.text = @"XXXX";
                [r takeLyricRows:rows timing:2];
                NSData *other = render(r,1.2,YES);
                CHECK(sung && other && ![sung isEqual:other]);
                NSLog(@"%@ responds to changed lyrics at fixed time",s.name);
            }
        }
        if (s.linePass) {
            SGPortLine *wrap = checkWrappedLyrics(r, s.manifest);
            if ([s.name isEqual:@"Motion Edit"]) {
                SGPortLineRecord record = wrap.record;
                record.rect = (simd_float4){17,78,122,70};
                record.index = record.singing = 1;
                record.end = record.sungEnd = 2;
                record.lineTiming = 2;
                wrap.record = record;
                r.lines = @[wrap];
                MTLTextureDescriptor *bg = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm
                    width:160 height:224 mipmapped:NO];
                bg.usage = MTLTextureUsageRenderTarget;
                r.backdrop = [r.device newTextureWithDescriptor:bg];
                r.stagePixels = CGRectMake(0,64,160,100);
                for (NSNumber *cue in @[@1.15, @1.35, @1.7]) {
                    NSData *frame = render(r, cue.floatValue, YES);
                    CHECK(frame.length == 160*224*4);
                    const uint8_t *pixels = frame.bytes;
                    int upper = 0, lower = 0;
                    for (int y=78; y<148; y++) for (int x=0; x<160; x++) {
                        if (pixels[(y*160+x)*4+3] < 32) continue;
                        if (y < 113) upper++; else lower++;
                    }
                    NSLog(@"Motion Edit %@s: %d / %d visible pixels", cue, upper, lower);
                    CHECK(upper > 50 && lower > 50 && upper < 5600 && lower < 5600);
                }
                r.backdrop = nil;
            }
            lyrics++;
            r.lines = @[fixture(r.device,s.manifest)];
        }
        else player++;
        if (r.feedback) feedback++;
        if (s.backgroundPass) {
            backgrounds++;
            MTLTextureDescriptor *d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm
                width:160 height:224 mipmapped:NO];
            d.storageMode = MTLStorageModeShared;
            d.usage = MTLTextureUsageRenderTarget;
            r.backdrop = [r.device newTextureWithDescriptor:d];
            r.stagePixels = CGRectMake(0,64,160,96);
            NSData *stage = render(r,1.2,YES);
            NSMutableData *bg = [NSMutableData dataWithLength:160*224*4];
            [r.backdrop getBytes:bg.mutableBytes bytesPerRow:640 fromRegion:MTLRegionMake2D(0,0,160,224) mipmapLevel:0];
            NSData *blank = [NSMutableData dataWithLength:stage.length];
            CHECK(stage && [render(r,1.2,NO) isEqual:blank]);
            CHECK(!memcmp(stage.bytes,blank.bytes,64*640) && !memcmp(stage.bytes+160*640,blank.bytes,64*640));
            // Some styles paint the glyphs exclusively through the line map.
            if ([stage isEqual:blank]) {
                NSMutableData *empty = bg.mutableCopy;
                [r.backdrop getBytes:empty.mutableBytes bytesPerRow:640 fromRegion:MTLRegionMake2D(0,0,160,224) mipmapLevel:0];
                CHECK(![bg isEqual:empty]);
            }
            r.backdrop = nil;
        }
        if ([s.manifest[@"uses"] containsObject:@"lineMap"]) maps++;
        NSData *a = render(r,.3,YES), *b = render(r,1.2,YES);
        if ([s.identifier isEqual:@"workshop:feedback"]) CHECK(a && b && ![a isEqual:b]);
        if (a && b && ![a isEqual:b]) changed++;
        else NSLog(@"STATIC %@",s.name);
        if (!a || !b || [b isEqual:[NSMutableData dataWithLength:b.length]] ||
            (s.linePass && [b isEqual:render(r,1.2,NO)])) {
            NSLog(@"FAIL %@: blank, missing line or GPU error",s.name);
            failed++;
        }
    }
    NSLog(@"Word atlases %lu",atlases);
    NSLog(@"Packages %lu, player %lu, lyrics %lu, feedback %lu, backgrounds %lu, maps %lu, changed %lu, failures %lu",
        library.count,player,lyrics,feedback,backgrounds,maps,changed,failed);
    return failed || !lyrics || !changed;
} }
