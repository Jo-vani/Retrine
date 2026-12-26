// Portions adapted from SpyGdev/Clover, commit 3c1fc529d5a4b653ba562360229e7c3407057da1 (GPL-3.0).
#import "SGPortRenderer.h"
#import "Draft.h"
#import "Settings/SGPageStyle.h"
#import "Core/SGCore.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import "Pack.h"

@interface SGCloverImporter : NSObject <UIDocumentPickerDelegate>
@property (nonatomic) BOOL busy;
@property (nonatomic) BOOL forBar;
@property (nonatomic, copy) dispatch_block_t refreshed;
@end

// Only commit after the same parser and GPU pipeline used by the player accept it.
static SGPortShader *installFile(NSURL *url, BOOL forBar, NSString **problem) {
    NSString *ext = url.pathExtension.lowercaseString;
    NSNumber *size = nil;
    if (![url getResourceValue:&size forKey:NSURLFileSizeKey error:nil] || !size.unsignedLongLongValue ||
        size.unsignedLongLongValue > CloverShaderBytes) {
        *problem = SGL(@"clover.import.size", @"Choose a readable, non-empty file up to 8 MB."); return nil;
    }
    NSError *error = nil;
    NSData *data = [NSData dataWithContentsOfURL:url options:0 error:&error];
    if (!data) { *problem = error.localizedDescription; return nil; }
    NSString *stem = url.lastPathComponent.stringByDeletingPathExtension;
    if ([ext isEqual:@"zip"]) {
        data = CloverDraftPackage(data, problem);
        if (!data) return nil;
        stem = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil][@"shader"][@"id"];
        ext = @"json";
    }
    if (!([ext isEqual:@"json"] || [ext isEqual:@"metal"]) || !stem.length || [stem hasPrefix:@"."]) {
        *problem = SGL(@"clover.import.unsupported", @"Unsupported file. For WGSL, select the entire draft ZIP rather than one file from inside it."); return nil;
    }
    NSFileManager *manager = NSFileManager.defaultManager;
    NSURL *stage = [manager.temporaryDirectory URLByAppendingPathComponent:NSUUID.UUID.UUIDString isDirectory:YES];
    NSString *name = [stem stringByAppendingPathExtension:ext];
    NSURL *file = [stage URLByAppendingPathComponent:name];
    if (![manager createDirectoryAtURL:stage withIntermediateDirectories:NO attributes:nil error:&error]) {
        *problem = error.localizedDescription; return nil;
    }
    @try {
        if (![data writeToURL:file options:NSDataWritingAtomic error:&error]) { *problem = error.localizedDescription; return nil; }
        SGPortShader *shader = SGShaderPortRead(file, forBar ? SGShaderPortSpotTabBar : SGShaderPortSpotPlayer);
        if (!shader || shader.problem) {
            *problem = shader.problem ?: SGL(@"clover.import.manifest", @"A manifest alone cannot run. Select a WGSL draft ZIP or a Workshop JSON containing generated Metal.");
            return nil;
        }
        if (forBar && shader.spot != SGShaderPortSpotTabBar) {
            *problem = SGL(@"clover.library.kind", @"Unknown shader kind.");
            return nil;
        }
        if (!shader.lockStyle) {
            SGPortRenderer *renderer = [[SGPortRenderer alloc] initWithShader:shader];
            if (!renderer || renderer.problem) { *problem = renderer.problem ?: SGL(@"clover.import.metal", @"Metal is unavailable."); return nil; }
            if (shader.usesSceneVideo && !renderer.wantsClip) {
                *problem = SGL(@"clover.library.package", @"Invalid package or missing generated Metal source.");
                return nil;
            }
        }
        // Keep imported sources separate so a JSON package can never become a
        // sidecar for a same-named .metal file or overwrite a manual import.
        NSString *folder = [ext isEqual:@"json"] ? (forBar ? SGPortBarPackages : @"CloverPackages")
                                                  : (forBar ? SGPortBarMetal : @"CloverMetal");
        NSURL *dir = [[NSURL fileURLWithPath:SGShaderPortImportDir() isDirectory:YES] URLByAppendingPathComponent:folder isDirectory:YES];
        name = SGShaderPortFileName(shader, name);
        if (shader.imageFiles.count && [shader.identifier hasPrefix:@"workshop:"]) {
            NSMutableDictionary *package = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableContainers error:&error];
            if (![package isKindOfClass:NSDictionary.class]) {
                *problem = error.localizedDescription ?: SGL(@"clover.library.package", @"Invalid package or missing generated Metal source.");
                return nil;
            }
            package[@"cloverAssetStem"] = stem;
            data = [NSJSONSerialization dataWithJSONObject:package options:0 error:&error];
            if (!data) { *problem = error.localizedDescription; return nil; }
        }
        if (![manager createDirectoryAtURL:dir withIntermediateDirectories:YES attributes:nil error:&error] ||
            ![data writeToURL:[dir URLByAppendingPathComponent:name] options:NSDataWritingAtomic error:&error]) {
            *problem = error.localizedDescription; return nil;
        }
        return shader;
    } @finally {
        [manager removeItemAtURL:stage error:nil];
    }
}

static NSString *packSummary(CloverPack *pack) {
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    if (pack.player) [lines addObject:[NSString stringWithFormat:@"%@: %lu", SGL(@"clover.settings.player", @"Player shader"), (unsigned long)pack.player]];
    if (pack.lyrics) [lines addObject:[NSString stringWithFormat:@"%@: %lu", SGL(@"clover.settings.lyrics", @"Lyrics shader"), (unsigned long)pack.lyrics]];
    if (pack.lockScreen) [lines addObject:[NSString stringWithFormat:@"%@: %lu", SGL(@"clover.settings.lock", @"Lock Screen shader"), (unsigned long)pack.lockScreen]];
    if (pack.tabBar) [lines addObject:[NSString stringWithFormat:@"%@: %lu", SGL(@"settings.tabbar.shader.title", @"Tab bar shader"), (unsigned long)pack.tabBar]];
    if (pack.failed) [lines addObject:[NSString stringWithFormat:SGL(@"clover.pack.failed", @"Not imported: %lu"), (unsigned long)pack.failed]];
    if (pack.problem) [lines addObject:pack.problem];
    if ((pack.player || pack.lyrics || pack.lockScreen) && !SGShaderPortOn()) [lines addObject:SGL(@"clover.pack.enable", @"Enable Clover to use these shaders.")];
    return [lines componentsJoinedByString:@"\n"];
}

@implementation SGCloverImporter
- (void)documentPicker:(UIDocumentPickerViewController *)picker didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url || self.busy) return;
    self.busy = YES;
    BOOL forBar = self.forBar;
    dispatch_block_t refreshed = self.refreshed;
    self.refreshed = nil;
    NSThread *worker = [[NSThread alloc] initWithBlock:^{ @autoreleasepool {
        NSString *problem = nil;
        CloverPack *pack = nil;
        if (!forBar && [url.pathExtension.lowercaseString isEqual:@"zip"]) {
            NSData *zip = [NSData dataWithContentsOfURL:url options:NSDataReadingMappedAlways error:nil];
            pack = CloverInstallPack(zip, &problem);
        }
        SGPortShader *shader = pack || problem ? nil : installFile(url, forBar, &problem);
        [NSFileManager.defaultManager removeItemAtURL:url error:nil];
        dispatch_block_t showResult = ^{
            self.busy = NO;
            if (shader && refreshed) refreshed();
            BOOL enabled = shader.spot == SGShaderPortSpotTabBar || SGShaderPortOn();
            NSString *spot = shader.spot == SGShaderPortSpotTabBar ? SGL(@"settings.tabbar.shader.title", @"Tab bar shader") :
                shader.spot == SGShaderPortSpotLyrics ? SGL(@"clover.settings.lyrics", @"Lyrics shader") :
                shader.spot == SGShaderPortSpotLockScreen ? SGL(@"clover.settings.lock", @"Lock Screen shader") : SGL(@"clover.settings.player", @"Player shader");
            NSString *message = pack ? packSummary(pack) : shader ? [NSString stringWithFormat:enabled
                ? SGL(@"clover.import.added", @"Added %@ to %@.")
                : SGL(@"clover.import.disabled", @"Added %@ to %@. Enable Clover to use it."), shader.name, spot] : problem;
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:pack ? SGL(@"clover.pack.success", @"Shader pack imported") :
                shader ? SGL(@"clover.import.success", @"Imported") : SGL(@"clover.import.failure", @"Import failed")
                message:message preferredStyle:UIAlertControllerStyleAlert];
            if (shader && enabled) {
                [alert addAction:[UIAlertAction actionWithTitle:SGL(@"clover.import.use", @"Use now") style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
                    SGShaderPortSetPick(shader.spot,shader.identifier);
                }]];
            }
            [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.done", @"Done") style:UIAlertActionStyleCancel handler:nil]];
            SGPresentDark(alert);
            void (^present)(void) = ^{ [SGTopController() presentViewController:alert animated:YES completion:nil]; };
            if (picker.presentingViewController) {
                if (picker.isBeingDismissed && [picker.transitionCoordinator
                    animateAlongsideTransition:nil completion:^(id context) { present(); }]) return;
                [picker dismissViewControllerAnimated:YES completion:present];
                return;
            }
            present();
        };
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!shader && !pack) return showResult();
            SGShaderPortReloadLibrary();
            SGShaderPortWhenReady(showResult);
        });
    }}];
    // Leave room for nested expressions in Naga's recursive WGSL parser.
    worker.stackSize = 4*1024*1024;
    worker.qualityOfService = NSQualityOfServiceUserInitiated;
    [worker start];
}
@end

void SGShaderPortImport(BOOL forBar, dispatch_block_t refreshed) {
    static SGCloverImporter *delegate;
    if (!delegate) delegate = [SGCloverImporter new];
    if (delegate.busy) return;
    delegate.forBar = forBar;
    delegate.refreshed = refreshed;
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc]
        initForOpeningContentTypes:@[UTTypeData] asCopy:YES];
    picker.delegate = delegate;
    picker.allowsMultipleSelection = NO;
    SGPresentDark(picker);
    [SGTopController() presentViewController:picker animated:YES completion:nil];
}
