// Portions adapted from SpyGdev/Clover, commit c259ed9d9b3ccd7a41011f5e074bc5ec5693838c (GPL-3.0).
// The library loads bundled shaders and local imports.
// Plain Foundation; no Metal here, so the settings page can list files the engine never compiled.
#import "SGShaderPort.h"
#import "SGPortContract.h"
#import "Core/SGCore.h"
#import "Core/SGFileHash.h"
#import "Core/SGFileName.h"
#import <stdatomic.h>
#import "Headers/SPTPlayer.h"

@implementation SGPortShaderParam
@end
@implementation SGPortShader
- (BOOL)pairedBar {
    return self.spot == SGShaderPortSpotTabBar && (self.bundledTabEffect || self.builtInPrism);
}

- (BOOL)usesSceneVideo {
    return self.spot == SGShaderPortSpotPlayer && self.workshop && [self.manifest[@"sceneClip"] isEqual:@YES];
}

- (NSString *)source {
    return _workshop ? SGPortContractSource(_source, NO) : _source;
}

- (BOOL)drawsBackground {
    return !self.linePass || self.backgroundPass;
}
@end
@implementation SGShaderPortFeed
+ (NSArray<NSString *> *)labelsForTrack:(SPTPlayerTrack *)track {
    return @[track.trackTitle ?: @"", track.artistName ?: @"", [track.metadata[@"album_title"] description] ?: @""];
}

- (SGShaderPortFeed *)movieSnapshotForURI:(NSString *)uri labels:(NSArray<NSString *> *)labels
                                replacing:(SGShaderPortFeed *)previous {
    BOOL matches = [self.trackURI isEqual:uri];
    BOOL newCover = self.artwork && (!previous.artwork ||
        (self.artworkID.length ? ![self.artworkID isEqual:previous.artworkID] : self.artwork != previous.artwork));
    if ([previous.trackURI isEqual:uri] && !(matches && (newCover || (!previous.color0 && self.color0)))) return nil;
    SGShaderPortFeed *snapshot = [SGShaderPortFeed new];
    snapshot.trackURI = uri;
    snapshot.labels = labels;
    snapshot.accent = self.accent;
    if (matches) {
        snapshot.artwork = self.artwork;
        snapshot.artworkID = self.artworkID;
        snapshot.color0 = self.color0;
        snapshot.color1 = self.color1;
        snapshot.color2 = self.color2;
    }
    return snapshot;
}
@end

static NSArray<SGPortShader *> *sg_library;
static NSUInteger sg_generation;
static atomic_ulong sg_imports;
static NSMutableArray<dispatch_block_t> *sg_waiters;
NSNotificationName const SGShaderPortDidChangeNotification = @"SGShaderPortDidChange";
NSNotificationName const SGShaderPortPaletteReadyNotification = @"SGShaderPortPaletteReady";

BOOL SGShaderPortOn(void) {
    return SGFlag(SGKeyShaderPort, NO);
}

NSUInteger SGShaderPortImports(void) { return atomic_load(&sg_imports); }

NSString *SGShaderPortFileName(SGPortShader *shader, NSString *original) {
    if (![shader.identifier hasPrefix:@"workshop:"] && !shader.lockStyle) return original;
    NSString *digest = SGDataSHA256([shader.identifier dataUsingEncoding:NSUTF8StringEncoding]);
    return [NSString stringWithFormat:@"%ld-%@.%@", (long)shader.spot, [digest substringToIndex:32], original.pathExtension.lowercaseString];
}

SGPortShader *SGShaderPortLockPick(void) {
    if (@available(iOS 26.0, *)) {
        SGPortShader *pick = SGShaderPortOn() ? SGShaderPortPick(SGShaderPortSpotLockScreen) : nil;
        if (![pick.identifier isEqual:@"builtin:match"]) return pick;
        SGPortShader *player = SGShaderPortPick(SGShaderPortSpotPlayer);
        NSArray *cards = SGShaderPortShadersForSpot(SGShaderPortSpotLockScreen);
        for (SGPortShader *card in cards)
            if (!card.problem && ([card.identifier isEqual:player.identifier] ||
                (card.lockStyle && [card.name isEqual:player.name]))) return card;
        for (SGPortShader *card in cards)
            if ([card.identifier isEqual:@"builtin:lyrics"]) return card;
    }
    return nil;
}

void SGShaderPortChanged(void) {
    [NSNotificationCenter.defaultCenter postNotificationName:SGShaderPortDidChangeNotification object:nil];
}

static NSString *const currentFolder = @"CloverShaders";
static NSString *const legacyFolder = @"ChromaShaders";

static NSURL *localRoot(NSString *name) {
    static NSURL *documents;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSArray *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
        documents = [NSURL fileURLWithPath:paths.firstObject isDirectory:YES];
    });
    return [documents URLByAppendingPathComponent:name isDirectory:YES];
}

NSString *SGShaderPortImportDir(void) {
    NSString *dir = localRoot(currentFolder).path;
    NSError *error = nil;
    if (![NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:&error])
        SGLog(@"shader port: cannot create import folder: %@ %ld", error.domain, (long)error.code);
    return dir;
}

static NSArray<NSURL *> *shaderRoots(NSURL *resources) {
    NSMutableOrderedSet *roots = [NSMutableOrderedSet orderedSet];
    NSURL *app = NSBundle.mainBundle.resourceURL;
    NSArray *names = @[legacyFolder, currentFolder];
    for (NSString *name in names) {
        if (resources) [roots addObject:[resources URLByAppendingPathComponent:name isDirectory:YES].URLByResolvingSymlinksInPath];
        if (app) [roots addObject:[app URLByAppendingPathComponent:name isDirectory:YES].URLByResolvingSymlinksInPath];
    }
    for (NSString *name in names) [roots addObject:localRoot(name)];
    return roots.array;
}

NSArray<NSURL *> *SGShaderPortFontFolders(void) {
    NSMutableArray *folders = [NSMutableArray array];
    for (NSURL *root in shaderRoots(SGResourceBundle().resourceURL).reverseObjectEnumerator)
        [folders addObject:[root URLByAppendingPathComponent:@"Fonts" isDirectory:YES]];
    return folders;
}

NSArray<NSURL *> *SGShaderPortFontFiles(void) {
    NSMutableDictionary *files = [NSMutableDictionary dictionary];
    for (NSURL *fonts in SGShaderPortFontFolders().reverseObjectEnumerator) {
        for (NSURL *url in [NSFileManager.defaultManager enumeratorAtURL:fonts includingPropertiesForKeys:nil
            options:NSDirectoryEnumerationSkipsHiddenFiles errorHandler:nil]) {
            if ([@[@"ttf", @"otf"] containsObject:url.pathExtension.lowercaseString])
                files[url.lastPathComponent.lowercaseString] = url;
        }
    }
    return files.allValues;
}

static SGShaderPortSpot spotOfFolder(NSString *folder) {
    if ([folder isEqualToString:@"Player"]) return SGShaderPortSpotPlayer;
    if ([folder isEqual:@"TabBar"] || [folder isEqual:SGPortBarMetal] || [folder isEqual:SGPortBarPackages])
        return SGShaderPortSpotTabBar;
    if ([folder isEqualToString:@"Lyrics"]) return SGShaderPortSpotLyrics;
    if ([folder isEqualToString:@"LockScreen"]) return SGShaderPortSpotLockScreen;
    return SGShaderPortSpotPlayer;
}

// A number out of the sidecar's dict, tolerating NSNumbers and strings alike.
static float sidecarFloat(NSDictionary *dict, NSString *key, float fallback) {
    id value = dict[key];
    return [value respondsToSelector:@selector(doubleValue)] ? (float)[value doubleValue] : fallback;
}

static void loadParameter(SGPortShaderParam *param) {
    NSNumber *saved = [NSUserDefaults.standardUserDefaults objectForKey:param.preference];
    param.value = [saved isKindOfClass:NSNumber.class] ? fminf(param.maximum, fmaxf(param.minimum, saved.floatValue)) : param.initial;
}

// The sidecar's params, read tolerantly: anything that is not a dict with an id is skipped.
static NSArray<SGPortShaderParam *> *paramsFromArray(NSArray *array, SGPortShader *shader) {
    NSMutableArray<SGPortShaderParam *> *params = [NSMutableArray array];
    NSUInteger next = 0;
    for (NSDictionary *dict in array) {
        if (![dict isKindOfClass:[NSDictionary class]]) continue;
        NSString *identifier = [dict[@"id"] ?: dict[@"identifier"] description];
        if (identifier.length == 0) continue;
        SGPortShaderParam *param = [[SGPortShaderParam alloc] init];
        param.identifier = identifier;
        param.label = [dict[@"label"] description] ?: identifier;
        param.slot = [dict[@"slot"] respondsToSelector:@selector(integerValue)] ? [dict[@"slot"] integerValue] : next;
        param.color = [dict[@"type"] isEqual:@"color"];
        param.toggle = [dict[@"type"] isEqual:@"toggle"];
        if (param.slot > (param.color ? 29 : 31)) continue;
        next = param.slot + (param.color ? 3 : 1);
        param.minimum = sidecarFloat(dict, @"min", sidecarFloat(dict, @"minimum", 0));
        param.maximum = sidecarFloat(dict, @"max", sidecarFloat(dict, @"maximum", 1));
        param.step = sidecarFloat(dict, @"step", 0.01);
        param.value = sidecarFloat(dict, @"default", sidecarFloat(dict, @"defaultValue", (param.minimum + param.maximum) / 2));
        if (param.color) {
            unsigned rgb = 0;
            NSString *hex = [[dict[@"default"] description] stringByReplacingOccurrencesOfString:@"#" withString:@""];
            if (hex.length == 6) [[NSScanner scannerWithString:hex] scanHexInt:&rgb];
            param.value = rgb;
            param.maximum = 0xffffff;
        }
        NSArray *options = dict[@"options"];
        if ([options isKindOfClass:[NSArray class]]) {
            NSMutableArray<NSString *> *names = [NSMutableArray array];
            for (id option in options) [names addObject:[option description]];
            param.options = names;
            if (names.count) param.maximum = names.count-1;
            if ([dict[@"default"] isKindOfClass:NSString.class] && [names containsObject:dict[@"default"]])
                param.value = [names indexOfObject:dict[@"default"]];
            if (!dict[@"default"] && !dict[@"defaultValue"]) param.value = param.minimum;
        }
        param.initial = param.value;
        param.preference = [NSString stringWithFormat:@"spotifyglass.shaderport.param.%ld.%@.%@", (long)shader.spot, shader.identifier, param.identifier];
        if ([shader.identifier hasPrefix:@"builtin:"]) loadParameter(param);
        [params addObject:param];
    }
    return params;
}

static BOOL imageFolder(NSURL *url) {
    return [[NSFileManager.defaultManager attributesOfItemAtPath:url.path error:nil].fileType isEqual:NSFileTypeDirectory];
}

static void addImageFolders(NSMutableOrderedSet<NSURL *> *folders, NSURL *base, NSArray<NSString *> *names) {
    if (!imageFolder(base)) return;
    for (NSString *name in names) {
        if (!SGIsFileName(name) || [name hasPrefix:@"."]) continue;
        NSURL *dir = [base URLByAppendingPathComponent:name.precomposedStringWithCanonicalMapping isDirectory:YES];
        if (![folders containsObject:dir] && imageFolder(dir)) [folders addObject:dir];
    }
    [folders addObject:base];
}

static SGPortShader *readShader(NSURL *url, SGShaderPortSpot folderSpot, NSString *visualiser, NSString *tabHeader) {
    NSError *error = nil;
    BOOL package = !visualiser && [url.pathExtension.lowercaseString isEqual:@"json"];
    NSString *source = visualiser ?: (package ? nil : [NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:&error]);
    NSString *stem = url.lastPathComponent.stringByDeletingPathExtension;
    if (tabHeader && source.length) source = [tabHeader stringByAppendingString:source];
    if (!package && source.length == 0) {
        SGPortShader *broken = [[SGPortShader alloc] init];
        broken.identifier = stem;
        broken.name = stem;
        broken.spot = folderSpot;
        broken.problem = error.localizedDescription ?: SGL(@"clover.library.read", @"The file could not be read.");
        return broken;
    }

    SGPortShader *shader = [[SGPortShader alloc] init];
    shader.identifier = visualiser ? [@"retrine.lyrics." stringByAppendingString:stem.lowercaseString] : stem;
    shader.name = stem;
    shader.spot = folderSpot;
    shader.source = source;
    shader.bundledLyricVisualiser = visualiser != nil;
    shader.bundledTabEffect = tabHeader != nil;

    // The sidecar, next to the file: <stem>.json. It is JSON, so it has to go through
    // NSJSONSerialization — dictionaryWithContentsOfURL: is a property-list reader and returns nil.
    NSURL *sidecar = [url.URLByDeletingLastPathComponent URLByAppendingPathComponent:[stem stringByAppendingString:@".json"]];
    NSDictionary *meta = nil;
    NSData *metaData = [NSData dataWithContentsOfURL:package ? url : sidecar];
    if (metaData) {
        id parsed = [NSJSONSerialization JSONObjectWithData:metaData options:0 error:NULL];
        if ([parsed isKindOfClass:[NSDictionary class]]) meta = parsed;
        else shader.problem = SGL(@"clover.library.sidecar", @"Invalid JSON sidecar.");
    }
    NSDictionary *body = [meta[@"shader"] isKindOfClass:NSDictionary.class] ? meta[@"shader"] : meta;
    NSString *assetStem = meta[@"cloverAssetStem"];
    if (package) {
        NSDictionary *style = meta[@"style"];
        if ([style isKindOfClass:NSDictionary.class]) {
            shader.spot = SGShaderPortSpotLockScreen;
            if (![style[@"engine"] isEqual:@1] || ![style[@"id"] isKindOfClass:NSString.class] || ![style[@"id"] length] ||
                ![style[@"css"] isKindOfClass:NSString.class] || ![style[@"css"] length] ||
                [style[@"css"] containsString:@"<"] || [style[@"css"] length] > 131072 ||
                ([style[@"template"] isKindOfClass:NSString.class] && [style[@"template"] length] > 32768)) {
                shader.problem = SGL(@"clover.library.style", @"Invalid or unsupported Lock Screen style.");
                return shader;
            }
            shader.identifier = [@"style:" stringByAppendingString:style[@"id"]];
            shader.name = [style[@"name"] description] ?: stem;
            shader.lockStyle = style;
            return shader;
        }
        if (![body[@"msl"] isKindOfClass:NSString.class]) {
            if (!meta || meta[@"shader"] || body[@"msl"] || body[@"manifest"]) {
                shader.problem = SGL(@"clover.library.package", @"Invalid package or missing generated Metal source.");
                return shader;
            }
            return nil; // ordinary .metal sidecar
        }
        source = shader.source = body[@"msl"];
        shader.workshop = YES;
        if ([body[@"id"] isKindOfClass:NSString.class] && [body[@"id"] length])
            shader.identifier = [@"workshop:" stringByAppendingString:body[@"id"]];
        meta = [body[@"manifest"] isKindOfClass:NSDictionary.class] ? body[@"manifest"] : body;
        if ([body[@"name"] isKindOfClass:NSString.class]) shader.name = body[@"name"];
    }
    shader.manifest = meta;
    shader.scale = fminf(1, fmaxf(.2, sidecarFloat(meta, @"scale", 1)));
    shader.fps = fminf(120, fmaxf(1, sidecarFloat(meta, @"fps", 60)));
    shader.backgroundScale = fminf(1, fmaxf(.125, sidecarFloat(meta, @"backgroundScale", 1)));
    // Only line shaders need normalized entry points during the library scan.
    if (package && [source containsString:@"LineVertex"]) source = shader.source;
    shader.linePass = [source containsString:@"cloverLineVertex"] && [source containsString:@"cloverLineFragment"];
    NSDictionary *passes = [body[@"passes"] isKindOfClass:NSDictionary.class] ? body[@"passes"] : nil;
    shader.backgroundPass = shader.linePass && sidecarFloat(passes, @"background", [source containsString:@"cloverBackgroundVertex"]) != 0;
    if (meta) {
        NSString *name = [meta[@"name"] description];
        if (name.length) shader.name = name;
        NSString *kind = [[meta[@"kind"] description] lowercaseString];
        if ([kind isEqualToString:@"player"]) shader.spot = package && folderSpot == SGShaderPortSpotTabBar ? folderSpot : SGShaderPortSpotPlayer;
        else if ([kind isEqual:@"bar"] || [kind isEqualToString:@"tabbar"] || [kind isEqualToString:@"tab_bar"]) shader.spot = SGShaderPortSpotTabBar;
        else if ([kind isEqualToString:@"lyrics"] || [kind isEqualToString:@"lyric"]) shader.spot = SGShaderPortSpotLyrics;
        else if ([kind isEqualToString:@"lockscreen"] || [kind isEqualToString:@"lock_screen"]) shader.spot = SGShaderPortSpotLockScreen;
        else if (kind.length) shader.problem = SGL(@"clover.library.kind", @"Unknown shader kind.");
    }
    if (shader.linePass) shader.spot = SGShaderPortSpotLyrics;
    if ([meta[@"params"] isKindOfClass:NSArray.class]) shader.params = paramsFromArray(meta[@"params"], shader);
    if (visualiser || tabHeader) {
        NSDictionary *labels = @{
            @"Accent":SGL(@"settings.appearance.accent.header", @"Accent"),
            @"Brightness":SGL(@"settings.player.fluid.brightness", @"Brightness"),
            @"Response":SGL(@"settings.audioeffects.response.title", @"Response"),
            @"Visualizer":SGL(@"settings.player.background.visualizer", @"Visualizer"),
            @"Glow":SGL(@"settings.lyricslook.glow.title", @"Glow"),
            @"Cover tint":SGL(@"settings.clover.cover_tint", @"Cover tint"),
            @"Drift speed":SGL(@"settings.clover.drift", @"Drift speed"),
            @"Orbit color":SGL(@"settings.clover.orbit", @"Orbit color"),
            @"Bounce":SGL(@"settings.clover.bounce", @"Bounce"),
            @"Ripple tint":SGL(@"settings.clover.ripple", @"Ripple tint"),
            @"Beat response":SGL(@"settings.clover.beat", @"Beat response"),
            @"Highlight":SGL(@"settings.clover.highlight", @"Highlight"),
            @"Beam width":SGL(@"settings.clover.width", @"Beam width"),
            @"Line color":SGL(@"settings.clover.line", @"Line color"),
            @"Wave height":SGL(@"settings.clover.height", @"Wave height")
        };
        for (SGPortShaderParam *param in shader.params) param.label = labels[param.label] ?: param.label;
    }
    if (shader.spot == SGShaderPortSpotTabBar) {
        NSString *code = [source stringByReplacingOccurrencesOfString:@"//[^\\n]*|/\\*(?s:.*?)\\*/" withString:@" "
            options:NSRegularExpressionSearch range:NSMakeRange(0,source.length)];
        shader.usesPress = [code rangeOfString:@"(?:\\.|->)\\s*railPress\\b" options:NSRegularExpressionSearch].length != 0;
        NSArray *layers = meta[@"layers"] ?: @[@"behind"];
        if ([layers isKindOfClass:NSArray.class]) {
            for (id layer in layers) {
                if ([layer isEqual:@"behind"]) shader.plates |= SGPlateBehind;
                else if ([layer isEqual:@"glass"]) shader.plates |= SGPlateGlass;
                else if ([layer isEqual:@"front"]) shader.plates |= SGPlateFront;
                else { shader.plates = 0; break; }
            }
        }
        if (!shader.plates) shader.problem = SGL(@"clover.library.layers", @"Choose at least one valid layer: behind, glass or front.");
    }
    if (sidecarFloat(meta, @"contract", 1) != 1) shader.problem = SGL(@"clover.library.contract", @"Unsupported shader contract.");
    if ([meta[@"images"] isKindOfClass:NSArray.class] && [meta[@"images"] count]) {
        NSMutableDictionary *files = [NSMutableDictionary dictionary];
        NSMutableArray *missing = [NSMutableArray array];
        NSURL *folder = url.URLByDeletingLastPathComponent;
        if ((![folder.lastPathComponent isEqual:@"CloverPackages"] && ![folder.lastPathComponent isEqual:SGPortBarPackages]) ||
            !SGIsFileName(assetStem) || [assetStem hasPrefix:@"."]) assetStem = stem;
        NSString *packageID = body[@"id"];
        if (!SGIsFileName(packageID) || [packageID hasPrefix:@"."]) packageID = assetStem;
        NSArray *names = @[stem, packageID, assetStem];
        NSMutableOrderedSet<NSURL *> *folders = [NSMutableOrderedSet orderedSet];
        addImageFolders(folders, folder, names);
        if ([shader.identifier hasPrefix:@"workshop:"]) {
            NSString *target = SGShaderPortFileName(shader, url.lastPathComponent).stringByDeletingPathExtension;
            NSString *home = folderSpot == SGShaderPortSpotTabBar ? SGPortBarPackages : @"CloverPackages";
            NSURL *root = localRoot(currentFolder);
            NSURL *packages = [root URLByAppendingPathComponent:home isDirectory:YES];
            NSURL *installed = [packages URLByAppendingPathComponent:target isDirectory:YES];
            if (imageFolder(root) && imageFolder(packages) && imageFolder(installed)) [folders addObject:installed];
        }
#if TARGET_OS_IOS || TARGET_OS_MACCATALYST
        for (NSString *name in @[currentFolder, legacyFolder]) {
            NSURL *root = localRoot(name);
            if (imageFolder(root)) addImageFolders(folders, [root URLByAppendingPathComponent:@"Player" isDirectory:YES], names);
        }
#endif
        for (NSDictionary *image in meta[@"images"]) {
            if (![image isKindOfClass:NSDictionary.class]) continue;
            NSString *file = image[@"file"];
            NSNumber *slot = image[@"slot"];
            if (!SGIsFileName(file) ||
                [file hasPrefix:@"."] || ![slot isKindOfClass:NSNumber.class] || slot.unsignedIntegerValue >= 4) {
                shader.problem = SGL(@"clover.library.image", @"Invalid image slot or filename.");
                break;
            }
            file = file.precomposedStringWithCanonicalMapping;
            for (NSURL *dir in folders) {
                NSURL *candidate = [dir URLByAppendingPathComponent:file isDirectory:NO];
                if (![[NSFileManager.defaultManager attributesOfItemAtPath:candidate.path error:nil].fileType isEqual:NSFileTypeRegular]) continue;
                files[slot] = candidate.absoluteURL;
                break;
            }
            if (!files[slot]) [missing addObject:file];
        }
        shader.imageFiles = files;
        if (missing.count) shader.problem = [NSString stringWithFormat:SGL(@"clover.library.images", @"Missing images: %@"), [missing componentsJoinedByString:@", "]];
    }
    // A shader with no entry point is kept but marked, so the picker can say why it will not run.
    if (![source containsString:@"fragment"]) shader.problem = SGL(@"clover.library.fragment", @"No fragment function in the file.");
    else if (![source containsString:@"vertex"]) shader.problem = SGL(@"clover.library.vertex", @"No vertex function in the file (the shader must bring its own).");
    return shader;
}

SGPortShader *SGShaderPortRead(NSURL *url, SGShaderPortSpot folderSpot) {
    return readShader(url, folderSpot, nil, nil);
}

// A visible, six-second loop in each picker, even on a fresh install with no Documents yet.
// The same source tests the clock and reflected aspect on a phone, bar or 3:4 movie.
static SGPortShader *prism(SGShaderPortSpot spot) {
    SGPortShader *shader = [SGPortShader new];
    shader.name = SGL(@"clover.library.prism", @"Prism (built-in)");
    shader.builtInPrism = YES;
    shader.fps = 30;
    shader.scale = .75;
    shader.identifier = @"builtin:prism";
    shader.spot = spot;
    shader.source =
        @"#include <metal_stdlib>\n"
         "using namespace metal;\n"
         "struct Uniforms { float time, aspect, bass; float4 miniUV, barViewport; };\n"
         "struct Out { float4 position [[position]]; float2 uv; };\n"
         "vertex Out port_vertex(uint i [[vertex_id]]) {\n"
         "    float2 p = float2((i << 1) & 2, i & 2);\n"
         "    return { float4(p * 2 - 1, 0, 1), p };\n"
         "}\n"
         "fragment float4 port_fragment(Out in [[stage_in]], constant Uniforms &u [[buffer(0)]]) {\n"
         "    float t = u.time * 1.04719755;\n"
         "    float2 uv = u.barViewport.z == 1 ? u.miniUV.xy + in.uv * u.miniUV.zw : in.uv;\n"
         "    float x = uv.x * clamp(u.aspect, 0.8, 2.0);\n"
         "    float wave = 0.5 + 0.25 * sin(4*x + t) + 0.12 * cos(7*x - t);\n"
         "    float glow = exp(-5.0 * abs(uv.y - wave));\n"
         "    float3 ink = mix(float3(0.06,0.82,1), float3(0.92,0.12,0.85), 0.5 + 0.5*cos(3*x-t));\n"
         "    return float4(ink * (0.12 + glow * (0.42 + u.bass * 0.12)), 0.72);\n"
         "}\n";
    return shader;
}

SGPortShader *SGShaderPortTabAmbience(void) {
    static SGPortShader *ambient;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        ambient = prism(SGShaderPortSpotTabBar);
        ambient.plates = SGPlateBehind;
        ambient.fps = 24;
        ambient.scale = .5;
    });
    return ambient;
}

static SGPortShader *barEffect(NSString *identifier, NSString *name, SGPortPlates plates, NSString *inputs, NSString *effect) {
    SGPortShader *shader = [SGPortShader new];
    shader.identifier = [@"builtin:rail." stringByAppendingString:identifier];
    shader.name = name;
    shader.spot = SGShaderPortSpotTabBar;
    shader.plates = plates;
    shader.usesPress = [inputs containsString:@"railPress"];
    shader.fps = 30;
    shader.scale = .65;
    shader.params = paramsFromArray(@[@{@"id":@"light", @"label":SGL(@"clover.library.intensity", @"Intensity"),
                                        @"default":@.78, @"step":@.02}], shader);
    shader.source = [NSString stringWithFormat:
        @"#include <metal_stdlib>\nusing namespace metal;\n"
         "struct U { float2 viewSize; float4 railRect, railSelection; float railPlane, railFold; "
         "float4 paramSlots[4]; %@ };\n"
         "struct V { float4 position [[position]]; float2 uv; };\n"
         "vertex V port_vertex(uint i [[vertex_id]]) { float2 p=float2((i<<1)&2,i&2); return {float4(2*p-1,0,1),p}; }\n"
         "fragment float4 port_fragment(V v [[stage_in]],constant U& u [[buffer(0)]]) {"
         "float2 p=v.uv*u.viewSize; float2 q=(p-u.railRect.xy)/max(u.railRect.zw,float2(1));"
         "float4 s=u.railSelection;"
         "float3 ink=mix(float3(.12,.85,1),float3(.97,.34,.76),saturate(q.x));"
         "%@ float alpha=saturate(light)*u.paramSlots[0].x; return float4(ink*alpha,alpha); }\n",inputs,effect];
    return shader;
}

static NSArray<NSURL *> *contents(NSURL *folder) {
    NSError *error = nil;
    NSArray *items = [NSFileManager.defaultManager contentsOfDirectoryAtURL:folder includingPropertiesForKeys:nil
        options:NSDirectoryEnumerationSkipsHiddenFiles error:&error];
    if (!items) SGLog(@"shader port: cannot scan a shader folder: %@ %ld", error.domain, (long)error.code);
    return items;
}

static void collect(NSURL *folder, BOOL root, NSMutableDictionary *byID) {
    if (!folder || ![NSFileManager.defaultManager fileExistsAtPath:folder.path]) return;
    for (NSURL *entry in [contents(folder) sortedArrayUsingComparator:^NSComparisonResult(NSURL *a, NSURL *b) {
        return [a.lastPathComponent compare:b.lastPathComponent];
    }]) @autoreleasepool {
        // Enumeration resolves /var to /private/var. Keep the same root URL as direct imports.
        NSURL *item = [folder URLByAppendingPathComponent:entry.lastPathComponent isDirectory:entry.hasDirectoryPath];
        if (item.hasDirectoryPath) {
            if (root && ![item.lastPathComponent isEqual:@"Fonts"]) collect(item, NO, byID);
            continue;
        }
        NSString *ext = item.pathExtension.lowercaseString;
        if (![ext isEqual:@"metal"] && ![ext isEqual:@"json"]) continue;
        if ([ext isEqual:@"json"] && [NSFileManager.defaultManager fileExistsAtPath:
            [item.URLByDeletingPathExtension URLByAppendingPathExtension:@"metal"].path]) continue;
        SGPortShader *shader = SGShaderPortRead(item, root ? SGShaderPortSpotPlayer : spotOfFolder(folder.lastPathComponent));
        if (shader) byID[[NSString stringWithFormat:@"%ld:%@", (long)shader.spot, shader.identifier]] = shader;
    }
}

static SGPortShader *nativeCard(NSString *identifier, NSString *title) {
    SGPortShader *card = [SGPortShader new];
    card.name = title;
    card.identifier = [@"builtin:" stringByAppendingString:identifier];
    card.spot = SGShaderPortSpotLockScreen;
    card.lockStyle = @{@"edition":identifier};
    return card;
}

static NSArray<SGPortShader *> *builtins(void) {
    static NSArray *shaders;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        SGPortShader *card = [SGPortShader new];
        card.name = SGL(@"clover.library.lyrics", @"Synced lyrics (built-in)");
        card.identifier = @"builtin:lyrics";
        card.spot = SGShaderPortSpotLockScreen;
        card.lockStyle = @{};
        shaders = @[prism(SGShaderPortSpotPlayer), SGShaderPortTabAmbience(),
                    barEffect(@"tide", SGL(@"clover.library.tide", @"Tidal rings"), SGPlateBehind | SGPlateGlass | SGPlateFront, @"float4 railPress;",
                        @"float4 h=u.railPress; float d=distance(p,h.xy); float radius=14+min(h.w,1.f)*160;"
                         "float ring=exp(-abs(d-radius)/6)*(1-smoothstep(.25f,1.f,h.w));"
                         "float light=ring*(u.railPlane==1?.55:1.)+h.z*exp(-d/32);"),
                    barEffect(@"signal", SGL(@"clover.library.signal", @"Sound ribbon"), SGPlateGlass, @"float bass, mid, treble, time;",
                        @"float k=q.x*40; float y=.5+(.04+u.bass*.27)*sin(k+u.time*4)+u.mid*.19*cos(k*2)+u.treble*.09*sin(k*5);"
                         "float light=exp(-abs(q.y-y)*18)*(.2+u.bass+u.mid);"),
                    barEffect(@"beads", SGL(@"clover.library.beads", @"Liquid beads"), SGPlateGlass, @"float railOrigin;",
                        @"float2 delta=(q-float2(mix(u.railOrigin,s.w,smoothstep(0.f,.46f,s.z)),.5))*float2(u.railRect.z/u.railRect.w,1);"
                         "float a=length(delta), b=length(delta-float2(.32*cos(s.z*11),.16*sin(s.z*11))*(1-smoothstep(0.f,.7f,s.z)));"
                         "float light=smoothstep(1.5f,2.7f,1/(a*a+.04)+.48/(b*b+.03));"),
                    barEffect(@"glint", SGL(@"clover.library.glint", @"Silver glint"), SGPlateFront, @"",
                        @"float sweep=mix(-.3f,1.3f,smoothstep(0.f,.8f,s.z));"
                         "float d=q.x+.16*(q.y-.5); ink=float3(1);"
                         "float light=exp(-abs(d-sweep)*18)+exp(-abs(d-u.railFold)*10)*4*u.railFold*(1-u.railFold);"),
                    prism(SGShaderPortSpotLyrics), prism(SGShaderPortSpotLockScreen), card,
                    nativeCard(@"match", SGL(@"settings.clover.match", @"Match Player")),
                    nativeCard(@"Messages", SGL(@"settings.lockscreen.lyrics_layout.choice.messages", @"Messages")),
                    nativeCard(@"Duotone", SGL(@"settings.clover.duotone", @"Duotone")),
                    nativeCard(@"Newspaper", SGL(@"settings.clover.newspaper", @"Newspaper"))];
    });
    return shaders;
}

NSString *SGShaderPortLogName(SGPortShader *shader) {
    return shader && [builtins() containsObject:shader] ? shader.identifier : @"an imported shader";
}

static NSArray<SGPortShader *> *scan(void) {
    NSMutableDictionary *byID = [NSMutableDictionary dictionary];
    SGShaderPortImportDir();
    NSURL *resources = SGResourceBundle().resourceURL;
    for (NSURL *folder in shaderRoots(resources)) collect(folder, YES, byID);
    NSURL *lyrics = [resources URLByAppendingPathComponent:@"CloverLyrics"];
    NSString *source = lyrics ? [NSString stringWithContentsOfURL:[lyrics URLByAppendingPathComponent:@"Visualiser.metal"]
        encoding:NSUTF8StringEncoding error:nil] : nil;
    if (source.length) for (NSString *name in @[@"Trace", @"Levels", @"Iris"]) {
        NSURL *url = [lyrics URLByAppendingPathComponent:[name stringByAppendingPathExtension:@"json"]];
        NSString *msl = [NSString stringWithFormat:@"#define %@ 1\n%@", name, source];
        SGPortShader *shader = readShader(url, SGShaderPortSpotLyrics, msl, nil);
        byID[[NSString stringWithFormat:@"%ld:%@", (long)shader.spot, shader.identifier]] = shader;
    }
    NSURL *tabs = [resources URLByAppendingPathComponent:@"TabBarEffects"];
    NSString *header = tabs ? [NSString stringWithContentsOfURL:[tabs URLByAppendingPathComponent:@"Rail.metalh"]
        encoding:NSUTF8StringEncoding error:nil] : nil;
    if (header.length) for (NSString *effect in @[@"metaballs", @"orbit", @"ripple", @"sheen", @"waveform"]) {
        NSURL *url = [tabs URLByAppendingPathComponent:[NSString stringWithFormat:@"retrine.tab.%@.metal",effect]];
        SGPortShader *shader = readShader(url, SGShaderPortSpotTabBar, nil, header);
        byID[[NSString stringWithFormat:@"%ld:%@", (long)shader.spot, shader.identifier]] = shader;
    }
    NSMutableArray<SGPortShader *> *library = [byID.allValues mutableCopy];
    [library sortUsingComparator:^NSComparisonResult(SGPortShader *a, SGPortShader *b) {
        return [a.name localizedStandardCompare:b.name];
    }];
    SGLog(@"shader port: %lu shaders", (unsigned long)library.count);
    return [builtins() arrayByAddingObjectsFromArray:library];
}

// Under the store lock. A rescan supersedes pending work, including its delivery, but not its clients.
static void startScan(void) {
    static dispatch_queue_t queue;
    if (!queue) queue = dispatch_queue_create("app.retrine.shader-library", DISPATCH_QUEUE_SERIAL);
    NSUInteger generation = ++sg_generation;
    sg_library = nil;
    if (!sg_waiters) sg_waiters = [NSMutableArray array];
    dispatch_async(queue, ^{ @autoreleasepool {
        @synchronized (SGPortShader.class) {
            if (generation != sg_generation) return;
        }
        NSArray *library = scan();
        dispatch_async(dispatch_get_main_queue(), ^{
            NSArray<dispatch_block_t> *waiters;
            @synchronized (SGPortShader.class) {
                if (generation != sg_generation) return;
                // The slider may have moved after the worker parsed its shader.
                for (SGPortShader *shader in library) for (SGPortShaderParam *p in shader.params) loadParameter(p);
                sg_library = library;
                atomic_fetch_add(&sg_imports, 1);
                waiters = sg_waiters;
                sg_waiters = nil;
            }
            SGShaderPortChanged();
            for (dispatch_block_t ready in waiters) ready();
        });
    }});
}

void SGShaderPortReloadLibrary(void) {
    @synchronized (SGPortShader.class) {
        startScan();
    }
}

static NSArray<SGPortShader *> *loadedLibrary(void) {
    @synchronized (SGPortShader.class) {
        if (!sg_library && !sg_waiters) startScan();
        return sg_library;
    }
}

NSArray<SGPortShader *> *SGShaderPortLibrary(void) {
    return loadedLibrary() ?: builtins();
}

BOOL SGShaderPortLibraryLoading(void) {
    @synchronized (SGPortShader.class) {
        return sg_waiters != nil;
    }
}

void SGShaderPortWhenReady(dispatch_block_t ready) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ SGShaderPortWhenReady(ready); });
        return;
    }
    @synchronized (SGPortShader.class) {
        if (!sg_library) {
            if (!sg_waiters) startScan();
            [sg_waiters addObject:ready];
            return;
        }
    }
    ready();
}

NSArray<SGPortShader *> *SGShaderPortShadersForSpot(SGShaderPortSpot spot) {
    return [SGShaderPortLibrary() filteredArrayUsingPredicate:
        [NSPredicate predicateWithFormat:@"spot == %ld AND problem == NIL", (long)spot]];
}

// The picks are read straight from the defaults each time: the settings page writes them live.
static NSString *pickKey(SGShaderPortSpot spot) {
    switch (spot) {
        case SGShaderPortSpotPlayer: return SGKeyShaderPortPlayer;
        case SGShaderPortSpotTabBar: return SGKeyShaderPortTabBar;
        case SGShaderPortSpotLyrics: return SGKeyShaderPortLyrics;
        case SGShaderPortSpotLockScreen: return SGKeyShaderPortLockScreen;
    }
}

NSString *SGShaderPortPickIdentifier(SGShaderPortSpot spot) {
    NSString *picked = [NSUserDefaults.standardUserDefaults stringForKey:pickKey(spot)];
    if (spot == SGShaderPortSpotTabBar) {
        if (![NSUserDefaults.standardUserDefaults boolForKey:SGKeyShaderPortAmbience]) return @"off";
        if (!picked.length) return SGShaderPortTabAmbience().identifier;
    }
    return picked.length ? picked : @"off";
}

static SGPortShader *lookup(SGShaderPortSpot spot, NSString *picked, BOOL *pending) {
    if ([picked isEqualToString:@"off"]) return nil;
    for (SGPortShader *shader in builtins())
        if (shader.spot == spot && [shader.identifier isEqual:picked]) return shader;
    NSArray *library = loadedLibrary();
    if (pending) *pending = !library;
    for (SGPortShader *shader in library)
        if (shader.spot == spot && [shader.identifier isEqual:picked]) return shader;
    return nil;
}

SGPortShader *SGShaderPortPick(SGShaderPortSpot spot) {
    SGPortShader *shader = lookup(spot, SGShaderPortPickIdentifier(spot), NULL);
    return shader.problem ? nil : shader;
}

NSString *SGShaderPortPickName(SGShaderPortSpot spot) {
    NSString *picked = SGShaderPortPickIdentifier(spot);
    if ([picked isEqualToString:@"off"]) return SGL(@"common.off", @"Off");
    BOOL pending = NO;
    SGPortShader *shader = lookup(spot, picked, &pending);
    if (shader) return shader.name;
    if (pending) return @"…";
    return [NSString stringWithFormat:SGL(@"clover.library.missing", @"%@ (missing)"), picked];
}

void SGShaderPortSetPick(SGShaderPortSpot spot, NSString *identifier) {
    if (![SGShaderPortPickIdentifier(spot) isEqual:(identifier.length ? identifier : @"off")]) {
        NSString *key = pickKey(spot);
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        if (spot == SGShaderPortSpotTabBar) [defaults setBool:identifier.length && ![identifier isEqual:@"off"] forKey:SGKeyShaderPortAmbience];
        if (identifier.length) [defaults setObject:identifier forKey:key];
        else [defaults removeObjectForKey:key];
        SGPrefsChanged();
    }
    // Retapping a selection can also repair a host that missed a previous layout.
    [NSNotificationCenter.defaultCenter postNotificationName:SGShaderPortDidChangeNotification object:@(spot)];
}
