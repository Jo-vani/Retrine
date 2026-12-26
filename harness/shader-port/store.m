#import "Shared/ShaderPort/SGPortRenderer.h"
#import "metal-failure.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Settings/SGSettingsIndex.h"
#import "Redesigned/ShaderPort/SGRShaderElements.h"
#import "../harness-wait.h"
#include <stdatomic.h>

static NSURL *root;
static NSBundle *resources, *app;
static atomic_uint rootReads;
static dispatch_semaphore_t holdScan;
NSBundle *SGResourceBundle(void) {
    atomic_fetch_add(&rootReads, 1);
    if (holdScan) {
        HARNESS_CHECK(!NSThread.isMainThread);
        HARNESS_CHECK(!dispatch_semaphore_wait(holdScan, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * NSEC_PER_SEC)));
    }
    return resources;
}
@interface NSBundle (ShaderFixture)
+ (NSBundle *)fixtureBundle;
@end
@implementation NSBundle (ShaderFixture)
+ (NSBundle *)fixtureBundle { return app; }
@end
#define mainBundle fixtureBundle
#define NSSearchPathForDirectoriesInDomains(directory, domain, expand) @[root.path]
#import "Shared/ShaderPort/SGShaderPortStore.m"
#undef NSSearchPathForDirectoriesInDomains
#undef mainBundle
#import "Settings/SGPageStyle.h"
@interface FixtureFiles : UIViewController
@property(nonatomic, weak) id<UIDocumentPickerDelegate> delegate;
@property(nonatomic) BOOL allowsMultipleSelection;
@end
static FixtureFiles *filesPicker;
@implementation FixtureFiles
- (instancetype)initForOpeningContentTypes:(NSArray *)types asCopy:(BOOL)copy {
    filesPicker = self = [super initWithNibName:nil bundle:nil];
    return self;
}
@end
#define UIDocumentPickerViewController FixtureFiles
#define SGTopController() ((UIViewController *)nil)
#import "Shared/ShaderPort/SGPortImport.m"
#undef UIDocumentPickerViewController
#import "Shared/ShaderPort/SGSceneVideo.m"
#undef SGTopController
NSData *CloverDraftPackage(NSData *zip, NSString **problem) { HARNESS_FAIL(@"unexpected draft"); }
NSURL *SGDataRoot(NSSearchPathDirectory directory) { return root; }
NSString *SGL(NSString *key, NSString *english) { return english; }
SGPortFrame SGPortSnapshot(CGSize size, CGFloat scale) {
    return (SGPortFrame){.size = size, .scale = scale};
}

static NSURL *makeFolder(NSURL *base, NSString *name) {
    NSURL *url = [base URLByAppendingPathComponent:name isDirectory:YES];
    HARNESS_CHECK([NSFileManager.defaultManager createDirectoryAtURL:url withIntermediateDirectories:YES attributes:nil error:nil]);
    return url;
}

static void checkPendingSettings(void) {
    SGModPage *settings = [[SGModPage alloc] initWithTitle:@"Clover" intro:nil sections:SGShaderPortSections() footer:nil];
    SGSettingsIndex *index = [SGSettingsIndex new];
    __block BOOL found = NO;
    __weak SGSettingsIndex *search = index;
    index.grew = ^{
        found = [[[search hitsForQuery:@"Siri Cut"] firstObject].title isEqual:@"Siri Cut"];
    };
    [index startWithRoot:settings];
    while ([index step]) {}
    HARNESS_CHECK(!found && index.running && [index hitsForQuery:@"Performance"].count);
    SGModRow *player = settings.sections[1].rows.firstObject;
    SGModPage *picker = (SGModPage *)player.page();
    SGModRow *adjust = picker.sections.firstObject.rows.firstObject;
    HARNESS_CHECK([adjust.title isEqual:@"Adjust selected shader"]);
    SGModPage *parameters = (SGModPage *)adjust.page();
    HARNESS_CHECK(!parameters.sections.count);
    dispatch_semaphore_signal(holdScan);
    HARNESS_AWAIT(found && !index.running);
    HARNESS_CHECK([index hitsForQuery:@"Ignore heat"].count);
    HARNESS_CHECK([parameters.title isEqual:@"Siri Cut"]);
    SGModRow *sensitivity = parameters.sections.firstObject.rows.firstObject;
    HARNESS_CHECK([sensitivity.title isEqual:@"Lobe sensitivity"] && sensitivity.number && sensitivity.number() == 1.5);
    NSLog(@"Cold Settings: active search found Siri Cut; open adjustment page loaded Lobe sensitivity 1.5");
}

static void checkColdPicks(void) {
    SGShaderPortSpot player = SGShaderPortSpotPlayer, lock = SGShaderPortSpotLockScreen;
    SGShaderPortSetPick(player, @"builtin:prism");
    SGShaderPortSetPick(lock, @"builtin:lyrics");
    SGPortShader *loop = SGShaderPortPick(player);
    SGPortShader *card = SGShaderPortPick(lock);
    HARNESS_CHECK(loop.builtInPrism && loop == SGShaderPortPick(player));
    HARNESS_CHECK(card.lockStyle && card == SGShaderPortPick(lock));
    HARNESS_CHECK([SGShaderPortPickName(player) isEqual:@"Prism (built-in)"]);
    HARNESS_CHECK([SGShaderPortPickName(lock) isEqual:@"Synced lyrics (built-in)"]);
    HARNESS_CHECK(!SGShaderPortLibraryLoading() && !atomic_load(&rootReads));
    card.clipStatus = @"ready";

    NSString *identifier = @"workshop:f6c17912-e44c-4b7e-91ba-6520f9c5df41";
    SGShaderPortSetPick(player, identifier);
    NSString *key = @"spotifyglass.shaderport.param.0.workshop:f6c17912-e44c-4b7e-91ba-6520f9c5df41.sensitivity";
    [NSUserDefaults.standardUserDefaults setDouble:1.5 forKey:key];
    __block NSUInteger changes = 0;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    id observer = [center addObserverForName:SGShaderPortDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        HARNESS_CHECK(NSThread.isMainThread && [SGShaderPortPickName(player) isEqual:@"Siri Cut"]);
        changes++;
    }];
    holdScan = dispatch_semaphore_create(0);
    NSTimeInterval start = NSProcessInfo.processInfo.systemUptime;
    HARNESS_CHECK(!SGShaderPortPick(player));
    HARNESS_CHECK([SGShaderPortPickName(player) isEqual:@"…"]);
    HARNESS_CHECK([SGShaderPortLibrary() containsObject:loop]);
    NSTimeInterval elapsed = NSProcessInfo.processInfo.systemUptime - start;
    HARNESS_AWAIT(atomic_load(&rootReads));
    HARNESS_CHECK(SGShaderPortLibraryLoading() && !changes);
    checkPendingSettings();
    HARNESS_AWAIT(changes);
    holdScan = nil;
    [center removeObserver:observer];
    HARNESS_CHECK(atomic_load(&rootReads) == 1 && changes == 1);
    SGModRow *lockRow = SGShaderPortSections()[1].rows.lastObject;
    SGModPage *lockPicker = (SGModPage *)lockRow.page();
    SGModRow *dim = lockPicker.sections.firstObject.rows.firstObject;
    HARNESS_CHECK([dim.key isEqual:SGKeyLockScreenDimArtwork] && dim.changed);
    __block BOOL notified = NO;
    id listener = [center addObserverForName:SGShaderPortDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        notified = YES;
    }];
    dim.changed(YES);
    [center removeObserver:listener];
    HARNESS_CHECK(notified);
    NSArray *library = SGShaderPortLibrary();
    HARNESS_CHECK([library containsObject:loop] && [library containsObject:card]);
    HARNESS_CHECK(card == SGShaderPortPick(lock) && [card.clipStatus isEqual:@"ready"]);
    SGPortShader *shader = SGShaderPortPick(player);
    HARNESS_CHECK([shader.identifier isEqual:identifier] && [library containsObject:shader]);
    HARNESS_CHECK(shader.params.firstObject.value == 1.5);
    dispatch_apply(8, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^(size_t index) {
        HARNESS_CHECK(SGShaderPortPick(player) == shader);
    });
    [NSUserDefaults.standardUserDefaults removeObjectForKey:key];
    card.clipStatus = nil;
    SGShaderPortSetPick(player, nil);
    SGShaderPortSetPick(lock, nil);
    NSLog(@"Cold picks: built-ins 0 scans, installed %.3f ms before releasing 1 background scan", elapsed * 1000);
}

static void checkPack(NSString *path) {
    resources = [NSBundle bundleWithURL:makeFolder(root, @"Retrine.bundle")];
    NSURL *pack = [resources.resourceURL URLByAppendingPathComponent:@"CloverShaders"];
    HARNESS_CHECK(pack && [NSFileManager.defaultManager createSymbolicLinkAtURL:pack
        withDestinationURL:[NSURL fileURLWithPath:path] error:nil]);
    checkColdPicks();
    NSMutableSet *images = [NSMutableSet set];
    NSUInteger visualisers = 0, bars = 0;
    for (SGPortShader *shader in SGShaderPortLibrary()) {
        if (shader.problem) HARNESS_FAIL(@"%@: %@", shader.name, shader.problem);
        if (shader.builtInPrism) continue;
        if (shader.spot == SGShaderPortSpotTabBar) {
            HARNESS_CHECK(shader.plates && shader.params.count);
            if (shader.bundledTabEffect) bars++;
            continue;
        }
        if (shader.bundledLyricVisualiser) {
            SGPortRenderer *renderer = [[SGPortRenderer alloc] initWithShader:shader];
            if (renderer.problem) HARNESS_FAIL(@"%@ pipeline: %@",shader.name,renderer.problem);
            HARNESS_CHECK(shader.backgroundPass && shader.linePass && renderer.wantsSound);
            HARNESS_CHECK(renderer.wantsWave == [shader.name isEqual:@"Trace"]);
            HARNESS_CHECK(renderer.wantsSpectrum != renderer.wantsWave);
            visualisers++;
        }
        if ([shader.identifier hasPrefix:@"builtin:"] && shader.spot == SGShaderPortSpotLockScreen) {
            HARNESS_CHECK(shader.lockStyle);
            continue;
        }
        if (shader.spot == SGShaderPortSpotLockScreen) {
            HARNESS_CHECK([shader.lockStyle[@"css"] length]);
        } else {
            BOOL line = shader.spot == SGShaderPortSpotLyrics;
            HARNESS_CHECK(shader.linePass == line);
            HARNESS_CHECK([shader.source containsString:line ? @"cloverLineVertex(" : @"cloverVertex("]);
            HARNESS_CHECK([shader.source containsString:line ? @"cloverLineFragment(" : @"cloverFragment("]);
        }
        for (NSURL *url in shader.imageFiles.allValues) {
            HARNESS_CHECK([url checkResourceIsReachableAndReturnError:nil]);
            [images addObject:url];
        }
    }
    HARNESS_CHECK(SGShaderPortShadersForSpot(SGShaderPortSpotPlayer).count == 164);
    HARNESS_CHECK(visualisers == 3 && bars == 5);
    HARNESS_CHECK(SGShaderPortShadersForSpot(SGShaderPortSpotLyrics).count == 40);
    HARNESS_CHECK(SGShaderPortShadersForSpot(SGShaderPortSpotLockScreen).count == 33);
    HARNESS_CHECK(images.count == 12 && SGShaderPortFontFiles().count == 46);
    NSLog(@"Bundled pack: 163 Player, 36 Lyrics, 27 Lock Screen, 12 images, 46 fonts");
    HARNESS_CHECK([NSFileManager.defaultManager removeItemAtURL:pack error:nil]);
}

static void checkRoots(void) {
    SGShaderPortSpot player = SGShaderPortSpotPlayer;
    SGShaderPortSetPick(player, @"Same");
    HARNESS_CHECK(!SGShaderPortPick(player) && [SGShaderPortPickName(player) isEqual:@"Same (missing)"]);
    NSString *legacy = legacyFolder, *current = @"CloverShaders";
    HARNESS_CHECK(![NSFileManager.defaultManager fileExistsAtPath:[root URLByAppendingPathComponent:legacy].path]);
    HARNESS_CHECK([SGShaderPortImportDir() isEqual:[root URLByAppendingPathComponent:current].path]);
    app = [NSBundle bundleWithURL:makeFolder(root, @"Host.bundle")];
    NSArray *bases = @[resources.resourceURL, app.resourceURL, resources.resourceURL, app.resourceURL, root, root];
    NSArray *names = @[legacy, legacy, current, current, legacy, current];
    NSMutableSet *expected = [NSMutableSet set];
    for (NSUInteger i = 0; i < bases.count; i++) {
        NSURL *dir = makeFolder(bases[i], names[i]);
        NSString *title = [NSString stringWithFormat:@"Source%lu", (unsigned long)i];
        NSURL *shader = [makeFolder(dir, @"Player") URLByAppendingPathComponent:@"Same.metal"];
        HARNESS_CHECK([@"vertex fragment" writeToURL:shader atomically:YES encoding:NSUTF8StringEncoding error:nil]);
        NSData *sidecar = [NSJSONSerialization dataWithJSONObject:@{@"name":title} options:0 error:nil];
        HARNESS_CHECK([sidecar writeToURL:[shader.URLByDeletingPathExtension URLByAppendingPathExtension:@"json"] atomically:YES]);
        NSURL *fonts = makeFolder(dir, @"Fonts/Family");
        NSURL *unique = [fonts URLByAppendingPathComponent:[title stringByAppendingPathExtension:@"otf"]];
        NSURL *shared = [fonts URLByAppendingPathComponent:@"Family.ttf"];
        HARNESS_CHECK([sidecar writeToURL:unique atomically:YES] && [sidecar writeToURL:shared atomically:YES]);
        [expected addObject:unique.URLByResolvingSymlinksInPath];
        [expected addObject:shared.URLByResolvingSymlinksInPath];
        SGShaderPortReloadLibrary();
        HARNESS_AWAIT(!SGShaderPortLibraryLoading());
        NSArray<SGPortShader *> *players = SGShaderPortShadersForSpot(SGShaderPortSpotPlayer);
        HARNESS_CHECK(players.count == 2 && [players.lastObject.name isEqual:title]);
        HARNESS_CHECK(SGShaderPortPick(player) == players.lastObject);
        NSArray *files = SGShaderPortFontFiles();
        HARNESS_CHECK(files.count == expected.count && [expected isEqual:[NSSet setWithArray:[files valueForKey:@"URLByResolvingSymlinksInPath"]]]);
        [expected removeObject:shared.URLByResolvingSymlinksInPath];
    }
    NSURL *broken = [root URLByAppendingPathComponent:@"CloverShaders/Player/Same.metal"];
    HARNESS_CHECK([@"vertex" writeToURL:broken atomically:YES encoding:NSUTF8StringEncoding error:nil]);
    unsigned before = atomic_load(&rootReads);
    SGShaderPortSetPick(SGShaderPortSpotLockScreen, @"builtin:lyrics");
    holdScan = dispatch_semaphore_create(0);
    SGShaderPortReloadLibrary();
    HARNESS_AWAIT(atomic_load(&rootReads) > before);
    __block BOOL delivered = NO;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    __block NSUInteger changes = 0;
    id observer = [center addObserverForName:SGShaderPortDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        HARNESS_CHECK(NSThread.isMainThread);
        changes++;
    }];
    SGShaderPortWhenReady(^{
        HARNESS_CHECK(NSThread.isMainThread && !SGShaderPortPick(player));
        HARNESS_CHECK([SGShaderPortPickName(player) isEqual:@"Source5"]);
        delivered = YES;
    });
    dispatch_group_t group = dispatch_group_create();
    dispatch_queue_t queue = dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0);
    dispatch_group_async(group, queue, ^{ SGShaderPortReloadLibrary(); });
    dispatch_group_async(group, queue, ^{
        HARNESS_CHECK(!SGShaderPortPick(player) && SGShaderPortPick(SGShaderPortSpotLockScreen).lockStyle);
    });
    HARNESS_AWAIT(!dispatch_group_wait(group, DISPATCH_TIME_NOW));
    dispatch_semaphore_signal(holdScan);
    HARNESS_AWAIT(atomic_load(&rootReads) == before + 2);
    HARNESS_CHECK(!delivered && SGShaderPortLibraryLoading());
    dispatch_semaphore_signal(holdScan);
    HARNESS_AWAIT(delivered && !SGShaderPortLibraryLoading());
    [center removeObserver:observer];
    HARNESS_CHECK(changes == 1);
    holdScan = nil;
    HARNESS_CHECK(SGShaderPortShadersForSpot(player).count == 1);
    SGShaderPortSetPick(player, nil);
    SGShaderPortSetPick(SGShaderPortSpotLockScreen, nil);
    HARNESS_CHECK([@"vertex fragment" writeToURL:broken atomically:YES encoding:NSUTF8StringEncoding error:nil]);
    NSLog(@"Shader and font precedence passed across six roots; broken override and concurrent reload passed");
}

static void checkCardImport(void) {
    NSURL *file = [root URLByAppendingPathComponent:@"Card.json"];
    NSMutableDictionary *style = [@{@"id":@"sample", @"engine":@1, @"css":@"body{color:white;}"} mutableCopy];
    SGPortShader *(^readCard)(void) = ^{
        NSData *data = [NSJSONSerialization dataWithJSONObject:@{@"style":style} options:NSJSONWritingSortedKeys error:nil];
        HARNESS_CHECK([data writeToURL:file atomically:YES]);
        SGPortShader *card = SGShaderPortRead(file, SGShaderPortSpotLockScreen);
        HARNESS_CHECK(card.lockStyle && !card.problem);
        return card;
    };
    HARNESS_CHECK([readCard().identifier isEqual:@"style:sample"]);
    style[@"css"] = @"body{color:blue;}";
    HARNESS_CHECK([readCard().lockStyle[@"css"] isEqual:@"body{color:blue;}"]);
}

static id failPipeline(id device, SEL sel, MTLRenderPipelineDescriptor *descriptor, MTLPipelineOption options,
                       MTLRenderPipelineReflection **reflection, NSError **error) {
    if (error) *error = [NSError errorWithDomain:MTLLibraryErrorDomain code:MTLLibraryErrorInternal userInfo:nil];
    return nil;
}

static NSURL *clipFor(SGPortShader *shader, SGShaderPortFeed *feed, BOOL allowRender) {
    __block BOOL finished = NO;
    __block NSURL *result;
    SGShaderPortLockClip(shader, feed, allowRender, ^(NSURL *file) { result = file; finished = YES; });
    HARNESS_AWAIT(finished);
    if (allowRender || result) HARNESS_CHECK(result && [NSFileManager.defaultManager fileExistsAtPath:result.path]);
    return result;
}

@interface MovieFixture : SGScenePicker
@property (atomic) NSNumber *saved;
@end
@implementation MovieFixture
- (void)finish:(BOOL)ok { self.saved = @(ok); }
@end

static BOOL pickSceneCopy(SGPortShader *scene, NSURL *file) {
    MovieFixture *picker = [MovieFixture new];
    picker.shader = scene;
    FixtureFiles *files = [FixtureFiles new];
    [picker documentPicker:(id)files didPickDocumentsAtURLs:@[file]];
    HARNESS_AWAIT(picker.saved);
    HARNESS_CHECK(![NSFileManager.defaultManager fileExistsAtPath:file.path]);
    return picker.saved.boolValue;
}

static void checkSceneMovie(NSURL *source) {
    SGPortShader *scene = [SGPortShader new];
    scene.spot = SGShaderPortSpotPlayer;
    scene.manifest = @{@"sceneClip":@YES};
    scene.identifier = @"workshop:local";
    HARNESS_CHECK(!scene.usesSceneVideo);
    scene.workshop = YES;
    HARNESS_CHECK(scene.usesSceneVideo && !SGPortSceneVideoURL(scene));
    NSURL *file = [root URLByAppendingPathComponent:@"replacement.mp4"];
    HARNESS_CHECK([NSFileManager.defaultManager copyItemAtURL:source toURL:file error:nil]);
    HARNESS_CHECK(pickSceneCopy(scene,file));
    NSURL *movie = SGPortSceneVideoURL(scene);
    HARNESS_CHECK(movie && [movie.path hasPrefix:root.path]);
    AVURLAsset *exported = [AVURLAsset URLAssetWithURL:movie options:nil];
    HARNESS_CHECK(![exported tracksWithMediaType:AVMediaTypeAudio].count);
    HARNESS_CHECK([exported tracksWithMediaType:AVMediaTypeVideo].count == 1 && exported.playable);
    AVMutableComposition *rotated = [AVMutableComposition composition];
    AVMutableCompositionTrack *track = [rotated addMutableTrackWithMediaType:AVMediaTypeVideo preferredTrackID:kCMPersistentTrackID_Invalid];
    AVAssetTrack *video = [exported tracksWithMediaType:AVMediaTypeVideo].firstObject;
    CMTimeRange excerpt = CMTimeRangeMake(video.timeRange.start, CMTimeMake(2,1));
    HARNESS_CHECK([track insertTimeRange:excerpt ofTrack:video atTime:kCMTimeZero error:nil]);
    track.preferredTransform = CGAffineTransformMake(0,1,-1,0,video.naturalSize.height,0);
    AVAssetExportSession *session = [[AVAssetExportSession alloc] initWithAsset:rotated presetName:AVAssetExportPresetPassthrough];
    file = [root URLByAppendingPathComponent:@"rotated.mp4"];
    session.outputURL = file;
    session.outputFileType = AVFileTypeMPEG4;
    __block BOOL ready = NO;
    [session exportAsynchronouslyWithCompletionHandler:^{ dispatch_async(dispatch_get_main_queue(), ^{ ready = YES; }); }];
    HARNESS_AWAIT(ready);
    HARNESS_CHECK(session.status == AVAssetExportSessionStatusCompleted);
    AVAssetTrack *input = [[AVURLAsset URLAssetWithURL:file options:nil] tracksWithMediaType:AVMediaTypeVideo].firstObject;
    HARNESS_CHECK(!CGAffineTransformIsIdentity(input.preferredTransform));
    HARNESS_CHECK(pickSceneCopy(scene,file));
    AVURLAsset *replacement = [AVURLAsset URLAssetWithURL:movie options:nil];
    AVAssetTrack *result = [replacement tracksWithMediaType:AVMediaTypeVideo].firstObject;
    HARNESS_CHECK(replacement.playable && CMTimeGetSeconds(replacement.duration) == 2);
    HARNESS_CHECK(result && CGAffineTransformIsIdentity(result.preferredTransform));
    NSData *original = [NSData dataWithContentsOfURL:movie];
    HARNESS_CHECK([NSData.data writeToURL:file atomically:YES]);
    HARNESS_CHECK(!pickSceneCopy(scene,file));
    HARNESS_CHECK([@"broken" writeToURL:file atomically:YES encoding:NSUTF8StringEncoding error:nil]);
    HARNESS_CHECK(!pickSceneCopy(scene,file));
    HARNESS_CHECK([original isEqual:[NSData dataWithContentsOfURL:movie]]);
    SGPortRemoveSceneVideo(scene);
    HARNESS_CHECK(!SGPortSceneVideoURL(scene));
}

static void checkRailImport(void) {
    SGShaderPortSpot spot = SGShaderPortSpotTabBar;
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    HARNESS_CHECK(!SGShaderPortPick(spot));
    [defaults setBool:YES forKey:SGKeyShaderPortAmbience];
    SGPortShader *prism = SGShaderPortPick(spot);
    HARNESS_CHECK(prism.builtInPrism && prism.plates == SGPlateBehind);
    NSURL *dir = makeFolder(root,@"CloverShaders/TabBar");
    NSURL *file = [dir URLByAppendingPathComponent:@"Side.metal"];
    NSURL *sidecar = [dir URLByAppendingPathComponent:@"Side.json"];
    HARNESS_CHECK([prism.source writeToURL:file atomically:YES encoding:NSUTF8StringEncoding error:nil]);
    HARNESS_CHECK(SGShaderPortRead(file,spot).plates == SGPlateBehind);
    HARNESS_CHECK([@"{\"layers\":[\"glass\",\"front\"]}" writeToURL:sidecar atomically:YES encoding:NSUTF8StringEncoding error:nil]);
    HARNESS_CHECK(SGShaderPortRead(file,spot).plates == (SGPlateGlass|SGPlateFront));
    HARNESS_CHECK([@"{\"layers\":[\"bad\"]}" writeToURL:sidecar atomically:YES encoding:NSUTF8StringEncoding error:nil]);
    HARNESS_CHECK(SGShaderPortRead(file,spot).problem.length);
    NSURL *package = [root URLByAppendingPathComponent:@"Workshop.json"];
    NSData *data = [NSJSONSerialization dataWithJSONObject:@{@"shader":@{@"id":@"sample", @"msl":prism.source,
        @"manifest":@{@"kind":@"tabbar",@"layers":@[@"glass"]}}} options:0 error:nil];
    HARNESS_CHECK([data writeToURL:package atomically:YES]);
    NSString *problem = nil;
    SGPortShader *imported = installFile(package, NO, &problem);
    if (!imported) HARNESS_FAIL(@"Workshop bar import: %@",problem);
    SGShaderPortReloadLibrary();
    HARNESS_AWAIT(!SGShaderPortLibraryLoading());
    SGShaderPortSetPick(spot, imported.identifier);
    HARNESS_CHECK(SGShaderPortPick(spot).plates == SGPlateGlass);
    SGShaderPortSetPick(spot, nil);
    HARNESS_CHECK(!SGShaderPortPick(spot) && ![defaults boolForKey:SGKeyShaderPortAmbience]);
    NSURL *standalone = [root URLByAppendingPathComponent:@"Window.metal"];
    HARNESS_CHECK([prism.source writeToURL:standalone atomically:YES encoding:NSUTF8StringEncoding error:nil]);
    SGModPage *picker = (SGModPage *)SGShaderPortBarRow().page();
    SGModRow *action = picker.sections.firstObject.rows.lastObject;
    HARNESS_CHECK([action.title isEqual:@"Import shader from Files"]);
    action.action();
    HARNESS_CHECK(filesPicker.delegate);
    [filesPicker.delegate documentPicker:(id)filesPicker didPickDocumentsAtURLs:@[standalone]];
    HARNESS_AWAIT([[picker.sections.lastObject.rows valueForKey:@"title"] containsObject:@"Window"]);
    filesPicker = nil;
    SGShaderPortReloadLibrary();
    HARNESS_AWAIT(!SGShaderPortLibraryLoading());
    SGShaderPortSetPick(spot, @"Window");
    HARNESS_CHECK(SGShaderPortPick(spot).plates == SGPlateBehind);
    HARNESS_CHECK(![[SGShaderPortShadersForSpot(SGShaderPortSpotPlayer) valueForKey:@"identifier"] containsObject:@"Window"]);
    SGShaderPortSetPick(spot,nil);
    for (SGPortShader *shader in SGShaderPortShadersForSpot(spot)) {
        if (![shader.identifier hasPrefix:@"builtin:rail."] && !shader.bundledTabEffect) continue;
        SGPortRenderer *r = [[SGPortRenderer alloc] initWithShader:shader];
        if (r.problem) HARNESS_FAIL(@"%@ pipeline: %@",shader.name,r.problem);
        MTLTextureDescriptor *d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm width:128 height:32 mipmapped:NO];
        d.storageMode = MTLStorageModeShared;
        d.usage = MTLTextureUsageRenderTarget;
        id<MTLTexture> target = [r.device newTextureWithDescriptor:d];
        for (int i=0;i<3;i++) if (shader.plates & (1<<i)) {
            SGPortFrame frame = {.size={128,32},.scale=1,.bass=.8,
                .rail={.rect={0,0,128,32},.plane=i,.fold=.5,.selection={1,2,.4,.6},.press={64,16,1,.1}}};
            if (shader.bundledTabEffect) {
                SGShaderPortFeed *palette = [SGShaderPortFeed new];
                palette.barPrimary = UIColor.redColor;
                palette.barSecondary = UIColor.blueColor;
                [r takeFeed:palette];
                r.backdrop = [r.device newTextureWithDescriptor:d];
                frame.miniRect = (simd_float4){0,40,128,32};
                frame.barHits = (simd_float4){.75,.6,.45,0};
                frame.rail.corners.x = frame.miniRadius = 16;
                frame.beat = .8;
            }
            id<MTLCommandBuffer> cmd = [r draw:frame into:target opaque:NO];
            [cmd commit]; [cmd waitUntilCompleted];
            HARNESS_CHECK(cmd.status == MTLCommandBufferStatusCompleted);
            uint32_t pixels[128*32];
            [target getBytes:pixels bytesPerRow:128*4 fromRegion:MTLRegionMake2D(0,0,128,32) mipmapLevel:0];
            BOOL lit = NO;
            for (int p=0;p<128*32;p++) lit |= pixels[p] != 0;
            HARNESS_CHECK(lit);
            if (shader.bundledTabEffect) {
                uint32_t mini[128*32];
                [r.backdrop getBytes:mini bytesPerRow:128*4 fromRegion:MTLRegionMake2D(0,0,128,32) mipmapLevel:0];
                if (!memcmp(mini,pixels,sizeof mini))
                    HARNESS_FAIL(@"%@ drew identical glass viewports (center 0x%08x)", shader.name, mini[16*128+64]);
                BOOL visible = NO;
                for (int p=0;p<128*32;p++) visible |= mini[p] != 0;
                HARNESS_CHECK(visible);
                r.backdrop = nil;
                frame.miniRect = (simd_float4){0};
                cmd = [r draw:frame into:target opaque:NO];
                [cmd commit]; [cmd waitUntilCompleted];
                HARNESS_CHECK(cmd.status == MTLCommandBufferStatusCompleted);
            }
            if ([shader.identifier isEqual:@"builtin:rail.beads"]) {
                // The native selection lens punches out the middle 52 pixels of this 32-pixel-high glass.
                frame.rail.selection = (simd_float4){0,1,2,.5};
                cmd = [r draw:frame into:target opaque:NO];
                [cmd commit]; [cmd waitUntilCompleted];
                HARNESS_CHECK(cmd.status == MTLCommandBufferStatusCompleted);
                uint32_t outside;
                [target getBytes:&outside bytesPerRow:4 fromRegion:MTLRegionMake2D(91,16,1,1) mipmapLevel:0];
                HARNESS_CHECK(outside >> 24);
            }
        }
    }
}

static void checkInputs(void) {
    SGPortContacts *contacts = [SGPortContacts new];
    CGSize size = CGSizeMake(100,200);
    [contacts update:@1 phase:UITouchPhaseBegan point:CGPointMake(10,40) at:1];
    HARNESS_CHECK([contacts frameAt:1 size:size].newDowns == 1);
    [contacts submitted];
    HARNESS_CHECK(![contacts frameAt:1.5 size:size].newDowns);
    [contacts update:@2 phase:UITouchPhaseBegan point:CGPointMake(30,40) at:2];
    [contacts update:@2 phase:UITouchPhaseMoved point:CGPointMake(50,40) at:3];
    SGPortContactFrame down = [contacts frameAt:4 size:size];
    HARNESS_CHECK(down.downCount == 2 && down.newDowns == 1);
    HARNESS_CHECK(down.count == 2 && down.pinch == 2 && down.times[0].x == 3 && down.times[1].x == 2);
    HARNESS_CHECK(down.touches[1].x == .5 && down.touches[1].z == 2 && down.touches[1].w > 0);
    [contacts update:@1 phase:UITouchPhaseEnded point:CGPointMake(10,40) at:5];
    SGPortContactFrame single = [contacts frameAt:6 size:size];
    HARNESS_CHECK(single.count == 1 && single.pinch == 1 && single.touches[1].x == .5);
    [contacts update:@2 phase:UITouchPhaseCancelled point:CGPointMake(50,40) at:7];
    HARNESS_CHECK([contacts frameAt:8 size:size].count == 0);
    [contacts update:@3 phase:UITouchPhaseBegan point:CGPointMake(25,40) at:9];
    HARNESS_CHECK([contacts frameAt:10 size:size].touches[0].x == .25);
    UIView *host = [[UIView alloc] initWithFrame:(CGRect){CGPointZero,size}];
    UIButton *play = [[UIButton alloc] initWithFrame:CGRectMake(25,100,50,50)];
    play.accessibilityIdentifier = @"SPTNowPlayingPlayButton";
    [host addSubview:play];
    SGRShaderLayout *layout = [SGRShaderLayout new];
    [layout collect:host];
    SGPortFrame frame = {.size=size,.scale=1,.playing=YES};
    [layout sample:host frame:&frame];
    HARNESS_CHECK(frame.rects[10].x == .25 && frame.rects[10].y == .25 && frame.rects[10].z == .5 && frame.states[10].z == 1);
    HARNESS_CHECK(!frame.rects[1].z && !frame.states[6].x);
    play.hidden = YES;
    frame = (SGPortFrame){.size=size,.scale=1};
    [layout sample:host frame:&frame];
    HARNESS_CHECK(!frame.rects[10].z && !frame.states[10].x);
    UIView *cell = [[UIView alloc] initWithFrame:host.bounds];
    UIView *cover = [[UIView alloc] initWithFrame:CGRectMake(25,50,50,50)];
    UIView *disc = [[UIView alloc] initWithFrame:CGRectMake(40,50,50,50)];
    [host addSubview:cell];
    [cell addSubview:disc];
    [cell addSubview:cover];
    [layout bind:cover slot:0];
    for (UIView *replacement in @[cell, cover]) {
        replacement.layer.mask = [SGRShaderCoverMask layer];
        frame = (SGPortFrame){.size=size,.scale=1};
        [layout sample:host frame:&frame];
        HARNESS_CHECK(frame.states[0].x && frame.rects[0].z == .5 && frame.focusX == .5 &&
                      frame.focusY == .625 && frame.focusRadius == .5 && !CGRectIsNull(SGRShaderVisibleRect(disc,host)));
        replacement.layer.mask = nil;
    }
    cell.layer.mask = [CALayer layer];
    HARNESS_CHECK(CGRectIsNull(SGRShaderVisibleRect(cover,host)));
    cell.layer.mask = [SGRShaderCoverMask layer];
    cell.alpha = 0;
    HARNESS_CHECK(CGRectIsNull(SGRShaderVisibleRect(cover,host)));
    cell.alpha = 1;
    cell.clipsToBounds = YES;
    cell.frame = CGRectMake(0,0,100,25);
    HARNESS_CHECK(CGRectIsNull(SGRShaderVisibleRect(cover,host)));
}

static void checkUniforms(void) {
    SGPortShader *shader = [SGPortShader new];
    shader.source = @"#include <metal_stdlib>\nusing namespace metal;\n"
        "struct U { float4 railPress, railSelection; float railFold, railPlane, discReady, logoReady, downCount, newDowns;"
        "float4 elementRects[32], elementStates[32], touches[4], touchTimes[4]; int tapElement; float pinch; };"
        "vertex float4 port_vertex(uint i [[vertex_id]]) { return float4(float2((i<<1)&2u,i&2u)*2-1,0,1); }"
        "fragment float4 port_fragment(constant U& u [[buffer(0)]], float4 p [[position]],"
        "texture2d<float> cloverDiscTexture [[texture(8)]],texture2d<float> cloverLogoTexture [[texture(10)]]) {"
        "if(p.x<1) return float4(u.railPress.z*u.newDowns,u.railSelection.y/4,u.railFold,u.railPlane*u.downCount/4);"
        "if(p.x<2) return float4(u.discReady,u.logoReady,cloverDiscTexture.read(uint2(0)).r,cloverLogoTexture.read(uint2(0)).r);"
        "if(p.x<3) return float4(u.elementRects[10].x,u.elementStates[10].x,u.tapElement==10?1.f:0.f,u.elementStates[10].y);"
        "return float4(u.touches[1].x,u.touchTimes[1].x,u.pinch/2,u.railPress.x/100); }";
    SGPortRenderer *r = [[SGPortRenderer alloc] initWithShader:shader];
    if (r.problem) HARNESS_FAIL(@"Input probe: %@",r.problem);
    MTLTextureDescriptor *d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm width:4 height:1 mipmapped:NO];
    d.storageMode = MTLStorageModeShared;
    d.usage = MTLTextureUsageRenderTarget;
    id<MTLTexture> target = [r.device newTextureWithDescriptor:d];
    SGPortFrame frame = {.size={4,1},.scale=1,.tapCount=1,.tapX=.5,.tapY=.5,
        .rail={.plane=2,.fold=.5,.press={25,0,1,.1},.selection={1,3,.25,.8}}};
    frame.rects[10] = (simd_float4){.25,.25,.5,.5};
    frame.states[10].x = 1;
    frame.contacts.count = 2;
    frame.contacts.downCount = 2;
    frame.contacts.newDowns = 1;
    frame.contacts.pinch = 1.5;
    frame.contacts.touches[1] = (simd_float4){.5,.5,2,0};
    frame.contacts.times[1].x = .25;
    UIGraphicsImageRendererFormat *format = UIGraphicsImageRendererFormat.defaultFormat;
    format.scale = 1;
    UIImage *image = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(4,4) format:format]
        imageWithActions:^(UIGraphicsImageRendererContext *ctx) { [UIColor.whiteColor setFill]; UIRectFill(CGRectMake(0,0,4,4)); }];
    for (int i=0; i<2; i++) {
        [r takeDisc:i ? nil : image logo:i ? nil : image];
        id<MTLCommandBuffer> cmd = [r draw:frame into:target opaque:NO];
        [cmd commit]; [cmd waitUntilCompleted];
        HARNESS_CHECK(cmd.status == MTLCommandBufferStatusCompleted);
        uint32_t pixels[4];
        [target getBytes:pixels bytesPerRow:16 fromRegion:MTLRegionMake2D(0,0,4,1) mipmapLevel:0];
        HARNESS_CHECK(pixels[0] == 0xffffbf80 && pixels[1] == (i ? 0 : 0xffffffff));
        HARNESS_CHECK(pixels[2] == 0xff40ffff && pixels[3] == 0x408040bf);
    }
}

static void checkZip(void) {
    NSData *(^archive)(NSString *) = ^NSData *(NSString *name) {
        return [NSData dataWithContentsOfURL:[root URLByAppendingPathComponent:name]];
    };
    NSString *problem = nil;
    HARNESS_CHECK(!CloverInstallPack(archive(@"draft.zip"), &problem) && !problem);
    NSData *whole = archive(@"whole.zip");
    HARNESS_CHECK(!CloverInstallPack([whole subdataWithRange:NSMakeRange(0, whole.length/2)], &problem) && problem.length);
    HARNESS_CHECK(!CloverInstallPack(archive(@"heavy.zip"), &problem) && [problem containsString:@"64 MB"]);
    SGShaderPortSpot spot = SGShaderPortSpotPlayer;
    SGModPage *picker = (SGModPage *)SGShaderPortSections()[1].rows.firstObject.page();
    NSUInteger generation = SGShaderPortImports();
    SGShaderPortSections()[2].rows.firstObject.action();
    HARNESS_CHECK(filesPicker.delegate);
    NSURL *url = [root URLByAppendingPathComponent:@"whole.zip"];
    [filesPicker.delegate documentPicker:(id)filesPicker didPickDocumentsAtURLs:@[url]];
    HARNESS_AWAIT([[picker.sections.lastObject.rows valueForKey:@"title"] containsObject:@"Pack one"]);
    HARNESS_CHECK(SGShaderPortImports() > generation && ![url checkResourceIsReachableAndReturnError:nil]);
    filesPicker = nil;
    SGShaderPortSetPick(spot, @"workshop:pack");
    SGPortShader *player = SGShaderPortPick(spot);
    SGModPage *params = (SGModPage *)picker.sections.firstObject.rows.firstObject.page();
    SGModRow *gain = params.sections.firstObject.rows.firstObject;
    HARNESS_CHECK(gain.number && gain.number() == .5);
    HARNESS_CHECK([[[NSString alloc] initWithContentsOfURL:player.imageFiles[@0] encoding:NSUTF8StringEncoding error:nil] isEqual:@"image"]);
    SGShaderPortSetPick(SGShaderPortSpotLyrics, @"workshop:pack");
    HARNESS_CHECK([[[NSString alloc] initWithContentsOfURL:SGShaderPortPick(SGShaderPortSpotLyrics).imageFiles[@0] encoding:NSUTF8StringEncoding error:nil] isEqual:@"lyrics"]);
    NSURL *newer = [root URLByAppendingPathComponent:@"newer.json"];
    HARNESS_CHECK([@"{\"shader\":{\"id\":\"pack\",\"msl\":\"vertex x fragment y\",\"manifest\":{\"images\":[{\"file\":\"cafe\\u0301.webp\",\"slot\":0}]}}}"
        writeToURL:newer atomically:YES encoding:NSUTF8StringEncoding error:nil]);
    HARNESS_CHECK([SGShaderPortRead(newer,spot).imageFiles[@0] isEqual:player.imageFiles[@0]]);
    NSURL *link = [[player.imageFiles[@0] URLByDeletingLastPathComponent] URLByAppendingPathComponent:@"outside.webp"];
    HARNESS_CHECK([NSFileManager.defaultManager createSymbolicLinkAtURL:link withDestinationURL:newer error:nil]);
    HARNESS_CHECK([@"{\"shader\":{\"id\":\"pack\",\"msl\":\"vertex x fragment y\",\"manifest\":{\"images\":[{\"file\":\"outside.webp\",\"slot\":0}]}}}"
        writeToURL:newer atomically:YES encoding:NSUTF8StringEncoding error:nil]);
    SGPortShader *unsafe = SGShaderPortRead(newer, spot);
    HARNESS_CHECK(unsafe.problem.length && !unsafe.imageFiles.count);
    NSURL *fonts = SGShaderPortFontFolders().firstObject;
    HARNESS_CHECK([[fonts URLByAppendingPathComponent:@"space-mono/OFL.txt"] checkResourceIsReachableAndReturnError:nil]);
    HARNESS_CHECK([[fonts URLByAppendingPathComponent:@"space-mono/SpaceMono-Regular.ttf"] checkResourceIsReachableAndReturnError:nil]);
    NSUInteger before = SGShaderPortLibrary().count;
    CloverPack *pack = CloverInstallPack(whole, &problem);
    HARNESS_CHECK(pack.player == 1 && pack.lyrics == 2 && pack.lockScreen == 1 && pack.tabBar == 1 && !pack.failed && !pack.problem);
    SGShaderPortReloadLibrary();
    HARNESS_AWAIT(!SGShaderPortLibraryLoading());
    HARNESS_CHECK(SGShaderPortLibrary().count == before);
    gain.setNumber(.75);
    HARNESS_CHECK(SGShaderPortPick(spot).params.firstObject.value == .75);
    params.sections.firstObject.rows.lastObject.action();
    HARNESS_CHECK(SGShaderPortPick(spot).params.firstObject.value == .5);
    problem = nil;
    HARNESS_CHECK(!CloverInstallPack(archive(@"incomplete.zip"), &problem) && [problem containsString:@"grain.webp"]);
    SGShaderPortReloadLibrary();
    HARNESS_AWAIT(!SGShaderPortLibraryLoading());
    SGPortShader *preserved = SGShaderPortPick(spot);
    HARNESS_CHECK([preserved.name isEqual:@"Pack one"] && preserved.imageFiles.count == 2);
    HARNESS_CHECK([[[NSString alloc] initWithContentsOfURL:preserved.imageFiles[@0] encoding:NSUTF8StringEncoding error:nil] isEqual:@"image"]);
    HARNESS_CHECK([[[NSString alloc] initWithContentsOfURL:preserved.imageFiles[@1] encoding:NSUTF8StringEncoding error:nil] isEqual:@"grain"]);
    NSFileManager *files = NSFileManager.defaultManager;
    HARNESS_CHECK([files createSymbolicLinkAtURL:[fonts URLByAppendingPathComponent:@"link"] withDestinationURL:root error:nil]);
    pack = CloverInstallPack(archive(@"stored.zip"), &problem);
    HARNESS_CHECK(pack.player == 5 && pack.failed == 5 && pack.problem.length);
    HARNESS_CHECK(![[fonts URLByAppendingPathComponent:@"invalid.ttf"] checkResourceIsReachableAndReturnError:nil]);
    HARNESS_CHECK(![[fonts.URLByDeletingLastPathComponent URLByAppendingPathComponent:@"danger.txt"] checkResourceIsReachableAndReturnError:nil]);
    HARNESS_CHECK(![[root URLByAppendingPathComponent:@"outside.txt"] checkResourceIsReachableAndReturnError:nil]);
    HARNESS_CHECK([[fonts URLByAppendingPathComponent:@"ok/OFL.txt"] checkResourceIsReachableAndReturnError:nil]);
    SGShaderPortReloadLibrary();
    HARNESS_AWAIT(!SGShaderPortLibraryLoading());
    HARNESS_CHECK([SGShaderPortPick(spot).name isEqual:@"Updated"] && SGShaderPortLibrary().count == before + 4);
    SGShaderPortSetPick(spot, nil);
    SGShaderPortSetPick(SGShaderPortSpotLyrics, nil);
    pack = CloverInstallPack(archive(@"many.zip"), &problem);
    HARNESS_CHECK(pack.player == 300 && !pack.failed);
}

int main(int argc, char **argv) { @autoreleasepool {
    if (argc != 6) return 2;
    root = [NSURL fileURLWithPath:@(argv[1]) isDirectory:YES];
    @autoreleasepool {
        NSURL *bundle = makeFolder(root, @"Retrine.bundle");
        for (int i=4; i<argc; i++) {
            NSURL *source = [NSURL fileURLWithPath:@(argv[i]) isDirectory:YES];
            HARNESS_CHECK([NSFileManager.defaultManager createSymbolicLinkAtURL:[bundle URLByAppendingPathComponent:source.lastPathComponent]
                withDestinationURL:source error:nil]);
        }
        checkPack(@(argv[3]));
        checkRoots();
        checkCardImport();
        checkRailImport();
        checkInputs();
        checkUniforms();
        checkZip();
    }
    NSFileManager *manager = NSFileManager.defaultManager;
    NSURL *folder = [[NSURL fileURLWithPath:SGShaderPortImportDir()] URLByAppendingPathComponent:@"Player/Companion" isDirectory:YES];
    HARNESS_CHECK([manager createDirectoryAtURL:folder withIntermediateDirectories:YES attributes:nil error:nil]);
    SGShaderPortFeed *feed = [SGShaderPortFeed new];
    feed.trackURI = @"fresh";
    NSURL *asset = [folder URLByAppendingPathComponent:@"image.png"];
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1;
    UIGraphicsImageRenderer *image = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(4, 4) format:format];
    feed.artwork = [image imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        [UIColor.redColor setFill]; UIRectFill(CGRectMake(0, 0, 4, 4));
    }];
    HARNESS_CHECK([UIImagePNGRepresentation(feed.artwork) writeToURL:asset atomically:YES]);
    feed.artworkID = @"old";
    feed.color0 = UIColor.redColor;
    NSMutableDictionary *package = [NSJSONSerialization JSONObjectWithData:[NSData dataWithContentsOfFile:@(argv[2])]
        options:NSJSONReadingMutableContainers error:nil];
    package[@"shader"][@"manifest"][@"kind"] = @"lock_screen";
    package[@"shader"][@"manifest"][@"images"] = @[@{@"slot":@0, @"file":@"image.png"}];
    NSURL *source = [root URLByAppendingPathComponent:@"Companion.json"];
    HARNESS_CHECK([[NSJSONSerialization dataWithJSONObject:package options:0 error:nil] writeToURL:source atomically:YES]);
    NSURL *oldAsset = [makeFolder(root, [legacyFolder stringByAppendingPathComponent:@"Player/Companion"]) URLByAppendingPathComponent:@"image.png"];
    HARNESS_CHECK([manager moveItemAtURL:asset toURL:oldAsset error:nil]);
    HARNESS_CHECK([SGShaderPortRead(source, SGShaderPortSpotPlayer).imageFiles[@0] isEqual:oldAsset]);
    HARNESS_CHECK([manager copyItemAtURL:oldAsset toURL:asset error:nil]);
    NSString *problem = nil;
    SGPortShader *installed = installFile(source, NO, &problem);
    if (!installed) HARNESS_FAIL(@"install: %@", problem);
    SGShaderPortReloadLibrary();
    HARNESS_AWAIT(!SGShaderPortLibraryLoading());
    SGShaderPortSetPick(SGShaderPortSpotLockScreen, installed.identifier);
    SGPortShader *shader = SGShaderPortPick(SGShaderPortSpotLockScreen);
    HARNESS_CHECK([shader.imageFiles[@0] isEqual:asset]);
    HARNESS_CHECK(![manager fileExistsAtPath:SGMotionMadeFile(@"fresh").URLByDeletingLastPathComponent.path]);
    NSURL *leased = clipFor(shader, feed, YES);
    checkSceneMovie(leased);
    SGShaderPortSetPick(SGShaderPortSpotLockScreen, @"builtin:prism");
    SGPortShader *loop = SGShaderPortPick(SGShaderPortSpotLockScreen);
    dispatch_block_t checkTransient = ^{
        __block BOOL finished = NO;
        SGShaderPortLockClip(loop, feed, YES, ^(NSURL *file) {
            HARNESS_CHECK(!file);
            finished = YES;
        });
        HARNESS_AWAIT(finished);
        HARNESS_CHECK(!loop.problem && SGShaderPortPick(SGShaderPortSpotLockScreen) == loop);
    };
    withoutCommandQueue(checkTransient);
    withMetalMethod(@selector(newRenderPipelineStateWithDescriptor:options:reflection:error:), (IMP)failPipeline, checkTransient);
    SGPortCompileMetrics before = SGPortCompilation();
    HARNESS_CHECK(!clipFor(loop, nil, NO));
    HARNESS_CHECK(SGPortCompilation().preparations == before.preparations && SGPortCompilation().skipped == before.skipped + 1);
    NSURL *prismFile = clipFor(loop, feed, YES);
    SGPortCompileMetrics rendered = SGPortCompilation();
    HARNESS_CHECK(rendered.mainCompiles == before.mainCompiles && rendered.libraries == before.libraries + 1);
    feed.trackURI = @"other";
    HARNESS_CHECK([clipFor(loop, feed, YES) isEqual:prismFile]);
    HARNESS_CHECK([clipFor(loop, nil, NO) isEqual:prismFile]);
    HARNESS_CHECK(SGPortCompilation().preparations == rendered.preparations);
    HARNESS_CHECK(![clipFor(shader, feed, YES) isEqual:leased]);
    HARNESS_CHECK(SGPortCompilation().hits == rendered.hits + 1 && SGPortCompilation().pipelines == rendered.pipelines);
    feed.trackURI = @"fresh";
    SGShaderPortFeed *snapshot = [feed movieSnapshotForURI:@"fresh" labels:@[] replacing:nil];
    HARNESS_CHECK(![feed movieSnapshotForURI:@"fresh" labels:@[] replacing:snapshot]);
    UIImage *replacement = [image imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        [UIColor.blueColor setFill]; UIRectFill(CGRectMake(0, 0, 4, 4));
    }];
    HARNESS_CHECK([UIImagePNGRepresentation(replacement) writeToURL:asset atomically:YES]);
    HARNESS_CHECK(![clipFor(shader, feed, YES) isEqual:leased]);
    feed.artwork = replacement;
    feed.artworkID = @"new";
    HARNESS_CHECK([feed movieSnapshotForURI:@"fresh" labels:@[] replacing:snapshot].artwork == replacement);

    NSURL *late = SGMotionMadeFile(@"in-flight");
    dispatch_semaphore_t resume = dispatch_semaphore_create(0);
    __block BOOL cleared = NO, started = NO, finished = NO;
    SGMotionMakeFile(late, NO, ^BOOL(NSURL *stage) {
        dispatch_async(dispatch_get_main_queue(), ^{ started = YES; });
        HARNESS_CHECK(!dispatch_semaphore_wait(resume, dispatch_time(DISPATCH_TIME_NOW, HarnessWaitSeconds * NSEC_PER_SEC)));
        return [@"movie" writeToURL:stage atomically:YES encoding:NSUTF8StringEncoding error:nil];
    }, ^(BOOL ok) { HARNESS_CHECK(!ok); dispatch_async(dispatch_get_main_queue(), ^{ finished = YES; }); });
    HARNESS_AWAIT(started);
    SGMotionStoreClear(^(BOOL ok) { HARNESS_CHECK(ok); cleared = YES; });
    HARNESS_AWAIT(cleared);
    dispatch_semaphore_signal(resume);
    HARNESS_AWAIT(finished);
    HARNESS_CHECK([manager fileExistsAtPath:leased.path] && ![manager fileExistsAtPath:late.path]);
    NSLog(@"Fresh motion store, active lease and clear during encode passed");
    return 0;
} }
