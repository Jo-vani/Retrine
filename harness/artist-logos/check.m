#import "../harness-wait.h"
#import "../album-notes/catalog-boundary.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/AnimatedArtwork/SGCatalogStore.h"
#import "Shared/AnimatedArtwork/SGArtistLogos.h"
#import "Shared/AnimatedArtwork/SGFanart.h"
#import "Shared/AnimatedArtwork/SGArtistLogoMedia.h"
#import "Shared/ArtworkManager/SGArtworkStudio.h"
#import "Redesigned/Artist/ArtistLogoBinding.h"
#import "Redesigned/Kit/SGRLogoMotion.h"
#import <ImageIO/ImageIO.h>
#import <sys/stat.h>
#import <sys/time.h>
#import <sys/xattr.h>
#import <fcntl.h>
#import <unistd.h>
#import <zlib.h>
#import <arpa/inet.h>

static NSURL *base;
static NSString *const a = @"spotify:artist:0000000000000000000001", *const b = @"spotify:artist:0000000000000000000002";
static dispatch_semaphore_t entered, resume;
static BOOL failReplace, failInstalledStat;
static NSString *partialSuffix, *blockedUnlink;
static BOOL partialWritten, failSync;
static NSString *damage, *interruption, *candidatePath;
static BOOL rejectThumbnail, denyPending;
static BOOL matchingClock, checkingCopy;
static struct stat manifestClock;
static dispatch_semaphore_t decodeEntered, decodeResume, coordinateEntered, coordinateCancelled;
static dispatch_semaphore_t publishing, allowPublish;
static NSUInteger masterDecodes, extractions;
static UIImage *(^extract)(UIImage *, CGRect *);
static void awaitSignal(dispatch_semaphore_t signal);

static NSURL *file(NSString *name) { return [base URLByAppendingPathComponent:name]; }
static NSURL *library(void) { return file(@"home/ArtistLogos"); }
static NSURL *masterURL(SGArtistLogoEdit *edit) {
    return [library() URLByAppendingPathComponent:[edit.revisionID stringByAppendingPathExtension:@"png"]];
}
NSURL *SGDataRoot(NSSearchPathDirectory directory) {
    HARNESS_CHECK(directory == NSApplicationSupportDirectory);
    return file(@"home");
}
int fixtureStudioRenameat(int fromFD, const char *from, int toFD, const char *to) {
    BOOL publish = !strcmp(to, "choices.plist");
    if (publish && [interruption isEqual:@"album-before"]) _exit(77);
    if (publish && [interruption isEqual:@"album-fail"]) { errno = ENOSPC; return -1; }
    int result = renameat(fromFD, from, toFD, to);
    if (!result && publish && [interruption isEqual:@"album-after"]) _exit(78);
    return result;
}
int fixtureRenameat(int fromFD, const char *from, int toFD, const char *to) {
    if (publishing) { dispatch_semaphore_signal(publishing); awaitSignal(allowPublish); }
    if (failReplace) { errno = ENOSPC; return -1; }
    int result = renameat(fromFD, from, toFD, to);
    if (!result && [interruption isEqual:@"after-rename"]) _exit(78);
    if (!result && [interruption isEqual:@"initial-stat"]) failInstalledStat = YES;
    return result;
}
int fixtureFstatat(int dir, const char *name, struct stat *st, int flags) {
    if (failInstalledStat && !strcmp(name, "choices.plist")) {
        failInstalledStat = NO; errno = EIO; return -1;
    }
    return fstatat(dir,name,st,flags);
}
static BOOL descriptorEndsWith(int fd, NSString *suffix) {
    char path[MAXPATHLEN];
    HARNESS_CHECK(!fcntl(fd, F_GETPATH, path));
    return [@(path) hasSuffix:suffix];
}
ssize_t fixtureWrite(int fd, const void *buf, size_t len) {
    if (checkingCopy) HARNESS_CHECK((fcntl(fd, F_GETFD) & FD_CLOEXEC) != 0);
    if (partialSuffix && descriptorEndsWith(fd, partialSuffix)) {
        if (partialWritten) { errno = ENOSPC; return -1; }
        partialWritten = YES;
        return write(fd, buf, len/2);
    }
    return write(fd, buf, len);
}
int fixtureSync(int fd) {
    if (failSync && descriptorEndsWith(fd, @".pending")) { errno = EIO; return -1; }
    if (damage && descriptorEndsWith(fd, @".png")) {
        char path[MAXPATHLEN]; HARNESS_CHECK(!fcntl(fd, F_GETPATH, path));
        candidatePath = @(path);
        if ([damage isEqual:@"truncate"]) HARNESS_CHECK(!ftruncate(fd, 7));
        if ([damage isEqual:@"wrong-bytes"]) {
            struct stat st; HARNESS_CHECK(!fstat(fd, &st));
            NSData *blue = [NSData dataWithContentsOfURL:file(@"blue.png")];
            HARNESS_CHECK(blue && st.st_size >= blue.length + 12);
            NSMutableData *other = [blue subdataWithRange:NSMakeRange(0,blue.length-12)].mutableCopy;
            uint32_t length = (uint32_t)(st.st_size-blue.length-12), be = htonl(length);
            [other appendBytes:&be length:4];
            NSUInteger pos = other.length;
            [other appendBytes:"paDd" length:4];
            [other increaseLengthBy:length];
            be = htonl((uint32_t)crc32(0, (const uint8_t *)other.bytes + pos, length+4));
            [other appendBytes:&be length:4];
            [other appendData:[blue subdataWithRange:NSMakeRange(blue.length-12,12)]];
            HARNESS_CHECK([UIImage imageWithData:other].CGImage && pwrite(fd, other.bytes, other.length, 0) == st.st_size);
        }
    } else if ([damage isEqual:@"swap-name"] && descriptorEndsWith(fd, @".pending")) {
        HARNESS_CHECK([[NSData dataWithContentsOfURL:file(@"blue.png")] writeToFile:candidatePath atomically:YES]);
    }
    return fsync(fd);
}
int fixtureUnlinkat(int fd, const char *name, int flags) {
    if ([blockedUnlink isEqual:@(name)] || (denyPending && [@(name) hasSuffix:@".pending"])) { errno = EPERM; return -1; }
    return unlinkat(fd, name, flags);
}
static void awaitSignal(dispatch_semaphore_t signal) {
    HARNESS_CHECK(!dispatch_semaphore_wait(signal, dispatch_time(DISPATCH_TIME_NOW, 10*NSEC_PER_SEC)));
}
CGImageRef fixtureMasterDecode(CGImageSourceRef src, size_t index, CFDictionaryRef options) {
    masterDecodes++;
    if ([interruption isEqual:@"before-rename"]) _exit(77);
    if (decodeEntered) { dispatch_semaphore_signal(decodeEntered); awaitSignal(decodeResume); }
    return CGImageSourceCreateImageAtIndex(src, index, options);
}
UIImage *fixtureForeground(UIImage *image, CGRect *ink) {
    extractions++;
    return extract ? extract(image, ink) : SGArtistLogoForeground(image, ink);
}
CGImageRef fixtureThumbnail(CGImageSourceRef src, size_t index, CFDictionaryRef options) {
    HARNESS_CHECK(!NSThread.isMainThread && !rejectThumbnail);
    if (entered) {
        dispatch_semaphore_signal(entered);
        HARNESS_CHECK(!dispatch_semaphore_wait(resume, dispatch_time(DISPATCH_TIME_NOW, 10*NSEC_PER_SEC)));
    }
    return CGImageSourceCreateThumbnailAtIndex(src, index, options);
}
static SGArtistLogoEdit *begin(NSString *uri) {
    NSError *error;
    SGArtistLogoEdit *edit = [SGArtistLogoEdit beginForArtist:uri error:&error];
    if (!edit) HARNESS_FAIL(@"begin: %@", error);
    return edit;
}
static NSError *saveFile(SGArtistLogoEdit *edit, NSString *name) {
    __block BOOL finished = NO;
    __block NSError *result;
    [edit importFile:file(name) progress:nil done:^(NSError *error) {
        HARNESS_CHECK(NSThread.isMainThread);
        result = error; finished = YES;
    }];
    HARNESS_AWAIT(finished);
    return result;
}
static NSError *save(SGArtistLogoEdit *edit) { return saveFile(edit, @"mark.png"); }
#import "storage-fixture.h"
static void storageMessages(void) {
    HARNESS_CHECK(!save(begin(a)));
    SGModRow *row = storageLogoRow();
    HARNESS_CHECK([storageUsage(row) hasPrefix:@"Artists: 1 · "]);
    blockedUnlink = masterURL(begin(a)).lastPathComponent;
    HARNESS_CHECK([confirmClear(row) hasPrefix:@"Your logo choices were removed, but some files remain."]);
    blockedUnlink = nil;
    HARNESS_CHECK([confirmClear(row) isEqual:@"All custom artist logos were removed."]);
    HARNESS_CHECK([@"unreadable" writeToURL:[library() URLByAppendingPathComponent:@"choices.plist"] atomically:YES encoding:NSUTF8StringEncoding error:nil]);
    row = storageLogoRow();
    HARNESS_CHECK([storageUsage(row) isEqual:@"Custom logo storage is unavailable."]);
    HARNESS_CHECK([confirmClear(row) containsString:@"Your choices are unchanged."]);
}
static UIImage *readLogo(NSString *uri, BOOL available) {
    __block BOOL finished = NO;
    __block UIImage *result;
    SGArtistLogoRead(begin(uri), ^(UIImage *image, NSError *error) {
        HARNESS_CHECK(NSThread.isMainThread && (available ? image && !error : !image && error));
        result = image; finished = YES;
    });
    HARNESS_AWAIT(finished);
    return result;
}
static void race(void) {
    {
        entered = dispatch_semaphore_create(0); resume = dispatch_semaphore_create(0);
        __block BOOL finished = NO;
        SGArtistLogoEdit *pending = begin(b);
        HARNESS_CHECK(!pending.revisionID);
        [pending importFile:file(@"mark.png") progress:nil done:^(NSError *error) {
            if (error.code != NSUserCancelledError || begin(b).revisionID) HARNESS_FAIL(@"stale import resurrected");
            finished = YES;
        }];
        HARNESS_CHECK(!dispatch_semaphore_wait(entered, dispatch_time(DISPATCH_TIME_NOW, 10*NSEC_PER_SEC)));
        HARNESS_CHECK(SGArtistLogosRemoveAll(nil) == SGArtistLogoClearComplete);
        dispatch_semaphore_signal(resume);
        HARNESS_AWAIT(finished);
    }
    entered = nil;
}
static SGArtistLogoAdjustments const custom = {YES, 1.5, -7, SGArtistLogoTintAccent};
static BOOL appleOn;
static NSMutableArray *lookups;
static NSMutableArray<NSNotification *> *heldNotifications;
@implementation NSNotificationCenter (LogoDeliveryFixture)
- (void)fixturePostNotificationName:(NSString *)name object:(id)object {
    if (heldNotifications) [heldNotifications addObject:[NSNotification notificationWithName:name object:object]];
    else [self postNotificationName:name object:object];
}
@end
static void releaseNotes(void) {
    NSArray *notes = heldNotifications;
    heldNotifications = nil;
    for (NSNotification *note in notes) [NSNotificationCenter.defaultCenter postNotification:note];
}
static dispatch_semaphore_t snapshotQueued;
static BOOL snapshotDelivered;
static BOOL holdNextWorker;
static dispatch_block_t startWorker;
void fixtureBindingAsync(dispatch_queue_t queue, dispatch_block_t block) {
    if (queue != dispatch_get_main_queue() && holdNextWorker) {
        holdNextWorker = NO;
        startWorker = ^{ dispatch_async(queue, block); };
    } else if (queue == dispatch_get_main_queue() && snapshotQueued) {
        dispatch_semaphore_t signal = snapshotQueued;
        dispatch_async(queue, ^{ block(); snapshotDelivered = YES; });
        dispatch_semaphore_signal(signal);
    } else dispatch_async(queue, block);
}
static BOOL holdRead;
static dispatch_block_t deliverRead;
void fixtureBindingRead(SGArtistLogoEdit *edit, void (^done)(UIImage *, NSError *)) {
    SGArtistLogoRead(edit, ^(UIImage *image, NSError *error) {
        if (holdRead) { HARNESS_CHECK(image && !error); holdRead = NO; deliverRead = ^{ done(image,error); }; }
        else done(image,error);
    });
}
@implementation SGArtistLogoEdit (LogoSnapshotFixture)
+ (instancetype)offMainBeginForArtist:(NSString *)uri error:(NSError **)error {
    HARNESS_CHECK(!NSThread.isMainThread);
    return [self beginForArtist:uri error:error];
}
@end
BOOL SGEnabled(NSString *key) { return appleOn; }
static UIColor *accent;
UIColor *SGRAccent(void) { return accent ?: UIColor.greenColor; }
typedef void (^LogoAnswer)(UIImage *, BOOL);
void fixtureBindingLookup(NSString *name, CGFloat pixels, LogoAnswer done) {
    if (CatalogRoot) SGMotionArtistLogoLookup(name, pixels, done);
    else [lookups addObject:[done copy]];
}
@implementation NSDictionary (LogoCatalogFixture)
+ (instancetype)fixtureCatalogDictionaryWithContentsOfURL:(NSURL *)url {
    if ([url isEqual:SGMotionTestAlbumAnswersFile()]) HARNESS_CHECK(!NSThread.isMainThread);
    return [self dictionaryWithContentsOfURL:url];
}
@end

@interface LogoDisplay : NSObject
@property (copy) dispatch_block_t chooseLogo;
@property (strong) UIImage *image;
@property SGArtistLogoAdjustments draft;
@property NSUInteger completions;
@property BOOL animated;
@end
void SGRArtistLogoEffectApply(SGRHeaderInfo *info) {}
void SGRStopLogo(SGRHeaderInfo *info) {}
void SGRPlayLogo(SGRHeaderInfo *info, SGRLogoLook *look, SGArtworkDesign design, SGArtistLogoAdjustments adjustments, UIColor *accent) {}
@implementation LogoDisplay
- (void)showTitleImage:(UIImage *)image {
    self.image = image; self.completions++;
    self.animated = UIView.areAnimationsEnabled;
}
- (void)showTitleImage:(UIImage *)image trimRect:(CGRect)rect adjustments:(SGArtistLogoAdjustments)a {
    self.image = image; self.draft = a;
    self.animated = UIView.areAnimationsEnabled;
}
@end

static SGRArtistLogoBinding *openArtist(LogoDisplay *display, NSString *uri) {
    SGRArtistLogoBinding *binding = [[SGRArtistLogoBinding alloc] initWithInfo:(id)display
        current:^BOOL(NSString *artist, NSString *text) { return [uri isEqual:artist]; }
        choose:^(NSString *artist, NSString *text, SGArtistLogoEdit *edit, BOOL (^current)(void)) {}];
    [binding bindURI:uri name:@"Echo"];
    return binding;
}
static void preload(void) {
    __block BOOL ready = NO;
    [SGRArtistLogoBinding preloadChoices:^{ ready = YES; }];
    HARNESS_AWAIT(ready);
}
static void coldCatalog(void) {
    appleOn = YES;
    CatalogStart(file(@"catalog.json").path);
    NSDictionary *stored = @{@"album\n9\nus\nfixture\necho":@{@"url":@"", @"at":NSDate.date}};
    HARNESS_CHECK([stored writeToURL:SGMotionTestAlbumAnswersFile() atomically:YES]);
    preload();
    LogoDisplay *cold = [LogoDisplay new];
    SGRArtistLogoBinding *binding = openArtist(cold, a);
    HARNESS_CHECK(!cold.image && cold.completions);
    HARNESS_AWAIT(cold.image);
    HARNESS_CHECK(cold.animated);
    [binding retire];
    LogoDisplay *warm = [LogoDisplay new];
    binding = openArtist(warm, a);
    if (warm.image != cold.image || warm.animated || warm.completions != 1)
        HARNESS_FAIL(@"warm logo %@, expected %@, animated=%d, presentations=%lu",warm.image,cold.image,warm.animated,(unsigned long)warm.completions);
    [binding retire];
    __block BOOL logoStored = NO;
    SGCatalogArtworkFiles(NO, ^(uint64_t bytes, BOOL ok) { logoStored = ok && bytes > 0; });
    HARNESS_AWAIT(logoStored);
    CatalogFinish();
}
static void checkAccent(UIImage *logo, BOOL red) {
    uint8_t pixel[4] = {};
    CGColorSpaceRef rgb = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef ctx = CGBitmapContextCreate(pixel, 1, 1, 8, 4, rgb, kCGBitmapByteOrder32Big | (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGContextDrawImage(ctx, CGRectMake(0,0,1,1), logo.CGImage);
    CGContextRelease(ctx);
    CGColorSpaceRelease(rgb);
    HARNESS_CHECK(red ? pixel[0] > pixel[1] : pixel[1] > pixel[0]);
}
static void accentChange(void) {
    __block BOOL red = NO;
    accent = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traits) {
        return red ? UIColor.redColor : UIColor.greenColor;
    }];
    HARNESS_CHECK(!saveFile(begin(a), @"blue.png") && [begin(a) saveAdjustments:custom error:nil]);
    SGArtworkDesign design = SGArtworkDefault;
    design.effect = SGArtworkShadow;
    HARNESS_CHECK(SGArtworkSave(SGArtworkArtistLogo, a, @"Echo", @"Echo", design, nil, nil));
    preload();
    LogoDisplay *first = [LogoDisplay new];
    SGRArtistLogoBinding *binding = openArtist(first, a);
    HARNESS_CHECK(first.image);
    checkAccent(first.image, NO);
    [binding retire];
    red = YES;
    LogoDisplay *second = [LogoDisplay new];
    binding = openArtist(second, a);
    HARNESS_AWAIT(second.image);
    checkAccent(second.image, YES);
    [binding retire];
}
static void fullSizeChoices(void) {
    NSMutableArray *artists = [NSMutableArray array];
    for (int i = 1; i <= 12; i++) {
        NSString *uri = [NSString stringWithFormat:@"spotify:artist:%022d", i];
        [artists addObject:uri];
        HARNESS_CHECK(!saveFile(begin(uri), @"full.png"));
        SGArtworkDesign design = SGArtworkDefault;
        design.effect = i % 2 ? SGArtworkShadow : SGArtworkGlow;
        HARNESS_CHECK(SGArtworkSave(SGArtworkArtistLogo, uri, @"Echo", @"Echo", design, nil, nil));
    }
    preload();
    for (NSString *uri in artists) {
        LogoDisplay *display = [LogoDisplay new];
        SGRArtistLogoBinding *binding = openArtist(display, uri);
        HARNESS_CHECK(display.image.size.width > 1200 && !display.completions && !display.animated);
        [binding retire];
    }
}
static void initialLayout(void) {
    appleOn = YES;
    lookups = [NSMutableArray array];
    extract = ^UIImage *(UIImage *image, CGRect *ink) {
        HARNESS_CHECK(!NSThread.isMainThread);
        *ink = CGRectMake(0,0,1,1);
        return image;
    };
    preload();
    LogoDisplay *first = [LogoDisplay new];
    SGRArtistLogoBinding *binding = openArtist(first, a);
    HARNESS_CHECK(first.image && !first.completions && !first.animated && first.draft.scale == 1.5 && !first.draft.trim);
    [binding retire];
    LogoDisplay *repeat = [LogoDisplay new];
    binding = openArtist(repeat, a);
    HARNESS_CHECK(repeat.image && !repeat.completions && !repeat.animated && !lookups.count);
    SGArtworkDesign changed = SGArtworkDefault;
    changed.scale = 0.75;
    HARNESS_CHECK(SGArtworkSave(SGArtworkArtistLogo, a, @"Echo", @"Echo", changed, nil, nil));
    LogoDisplay *updated = [LogoDisplay new];
    SGRArtistLogoBinding *other = openArtist(updated, a);
    HARNESS_CHECK(!updated.image || updated.draft.scale == 0.75);
    HARNESS_AWAIT(updated.image && repeat.image && updated.draft.scale == 0.75 && repeat.draft.scale == 0.75);
    [other retire]; [binding retire];
    HARNESS_CHECK(SGArtworkForget(SGArtworkArtistLogo, @[a], nil));
    HARNESS_CHECK([begin(a) saveAdjustments:custom error:nil]);
    LogoDisplay *adjusted = [LogoDisplay new];
    binding = openArtist(adjusted, a);
    HARNESS_CHECK(!adjusted.image);
    HARNESS_AWAIT(adjusted.image && adjusted.draft.trim && adjusted.draft.offsetY == -7);
    [binding retire];
    HARNESS_CHECK(!saveFile(begin(a), @"blue.png"));
    LogoDisplay *replacement = [LogoDisplay new];
    binding = openArtist(replacement, a);
    HARNESS_CHECK(!replacement.image);
    HARNESS_AWAIT(replacement.image.size.width == 3);
    [binding retire];
    HARNESS_CHECK([begin(a) remove:nil]);
    LogoDisplay *automatic = [LogoDisplay new];
    binding = openArtist(automatic, a);
    HARNESS_CHECK(!automatic.image && automatic.completions);
    HARNESS_AWAIT(lookups.count);
    UIImage *keptApple = [UIImage imageWithContentsOfFile:file(@"mark.png").path];
    ((LogoAnswer)lookups.lastObject)(keptApple, YES);
    HARNESS_CHECK(automatic.image == keptApple && automatic.animated);
    [binding retire];
    [lookups removeAllObjects];
    LogoDisplay *empty = [LogoDisplay new];
    binding = openArtist(empty, b);
    HARNESS_CHECK(!empty.image && empty.completions);
    HARNESS_AWAIT(lookups.count);
    ((LogoAnswer)lookups.lastObject)(nil, YES);
    HARNESS_CHECK(!empty.image && empty.chooseLogo);
}
#import "fanart-check.h"

static void bindings(void) {
    appleOn = YES; lookups = [NSMutableArray array];
    LogoDisplay *display = [LogoDisplay new];
    __block NSString *uri = a;
    __block SGArtistLogoEdit *captured;
    NSString *name = @"Echo";
    SGRArtistLogoBinding *binding = [[SGRArtistLogoBinding alloc] initWithInfo:(id)display
        current:^BOOL(NSString *artist, NSString *text){
            return [uri isEqual:artist] && [name isEqual:text];
        }
        choose:^(NSString *artist, NSString *text, SGArtistLogoEdit *edit, BOOL (^current)(void)){ captured = edit; }];
    [binding bindURI:a name:name];
    display.chooseLogo();
    HARNESS_AWAIT(captured && lookups.count == 1);
    LogoAnswer lateA = lookups.lastObject;
    LogoDisplay *mirror = [LogoDisplay new];
    SGRArtistLogoBinding *second = [[SGRArtistLogoBinding alloc] initWithInfo:(id)mirror
        current:^BOOL(NSString *artist, NSString *text){ return [artist isEqual:a] && [text isEqual:name]; }
        choose:^(NSString *artist, NSString *text, SGArtistLogoEdit *edit, BOOL (^current)(void)){}];
    [second bindURI:a name:name];
    HARNESS_AWAIT(lookups.count == 2);
    LogoAnswer lateMirror = lookups.lastObject;
    uri = b;
    [binding bindURI:b name:name];
    HARNESS_AWAIT(lookups.count == 3);
    LogoAnswer lateB = lookups.lastObject;
    UIImage *apple = [UIImage imageWithContentsOfFile:file(@"blue.png").path];
    lateA(apple, YES);
    HARNESS_CHECK(!display.image);
    heldNotifications = [NSMutableArray array];
    __block BOOL saved = NO;
    [captured importFile:file(@"mark.png") adjustments:custom progress:nil done:^(NSError *error){
        HARNESS_CHECK(!error); saved = YES;
    }];
    HARNESS_AWAIT(saved && heldNotifications.count);
    lateMirror(apple, YES);
    HARNESS_AWAIT(mirror.image);
    if (mirror.image == apple) HARNESS_FAIL(@"late Apple replaced saved logo");
    releaseNotes();
    HARNESS_CHECK(!display.image && !begin(b).revisionID && [begin(a).revisionID length] && SGArtistLogoChoiceGeneration(nil) == 1);
    uri = a;
    [binding bindURI:a name:name];
    HARNESS_AWAIT(display.image && mirror.image);
    HARNESS_CHECK(display.draft.trim && display.draft.scale == 1.5 && display.draft.offsetY == -7 && display.draft.tint == SGArtistLogoTintAccent);
    lateB(apple, YES); lateA(apple, YES);
    if (display.image == apple) HARNESS_FAIL(@"late Apple replaced saved logo");
    [binding bindURI:nil name:name];
    HARNESS_CHECK(!display.chooseLogo && display.image);
    [binding bindURI:a name:name];
    HARNESS_CHECK(display.chooseLogo && display.image);
    SGArtistLogoEdit *edit = begin(a);
    NSURL *url = masterURL(edit);
    struct timeval times[2] = {{100000,0},{100000,0}};
    HARNESS_CHECK(!utimes(url.fileSystemRepresentation, times));
    SGArtistLogoAdjustments next = {NO, 0.5, 32, SGArtistLogoTintWhite};
    [binding detach]; holdRead = YES;
    [binding bindURI:a name:name]; HARNESS_AWAIT(deliverRead != nil);
    heldNotifications = [NSMutableArray array];
    HARNESS_CHECK([edit saveAdjustments:next error:nil]);
    deliverRead(); deliverRead = nil;
    HARNESS_CHECK(!display.image);
    HARNESS_AWAIT(display.draft.tint == SGArtistLogoTintWhite && heldNotifications.count);
    releaseNotes();
    HARNESS_AWAIT(display.draft.tint == SGArtistLogoTintWhite && mirror.draft.tint == SGArtistLogoTintWhite);
    struct stat st;
    HARNESS_CHECK(display.draft.scale == 0.5 && display.draft.offsetY == 32 && [masterURL(begin(a)) isEqual:url] &&
        !stat(url.fileSystemRepresentation,&st) && st.st_mtime == 100000);
    HARNESS_CHECK([@"broken" writeToURL:url atomically:YES encoding:NSUTF8StringEncoding error:nil]);
    HARNESS_CHECK([begin(a) saveAdjustments:custom error:nil]);
    HARNESS_AWAIT(!display.image);
    captured = nil;
    display.chooseLogo();
    HARNESS_AWAIT(captured.revisionID);
    appleOn = NO;
    NSUInteger previous = display.completions;
    HARNESS_CHECK([captured remove:nil]);
    HARNESS_AWAIT(display.completions > previous);
    HARNESS_CHECK(!display.image && !begin(a).revisionID);
    uri = b;
    [binding bindURI:b name:name];
    HARNESS_CHECK(!save(begin(a)) && !save(begin(b)));
    HARNESS_AWAIT(display.image && mirror.image);
    [binding detach];
    HARNESS_CHECK([begin(b) remove:nil]);
    HARNESS_AWAIT(!display.image);
    [binding bindURI:b name:name];
    HARNESS_AWAIT(!display.image);
    HARNESS_CHECK(!save(begin(b)));
    HARNESS_AWAIT(display.image);
    HARNESS_CHECK(SGArtistLogosRemoveAll(nil) == SGArtistLogoClearComplete);
    HARNESS_AWAIT(!display.image && !mirror.image);
    HARNESS_CHECK(!save(begin(b)));
    HARNESS_AWAIT(display.image);
    [binding detach];
    [binding bindURI:b name:name];
    HARNESS_AWAIT(display.image);
    HARNESS_CHECK([@"damaged" writeToURL:[library() URLByAppendingPathComponent:@"choices.plist"] atomically:YES encoding:NSUTF8StringEncoding error:nil]);
    appleOn = YES;
    NSUInteger asks = lookups.count;
    display.chooseLogo();
    HARNESS_AWAIT(!captured);
    HARNESS_CHECK(!display.image && lookups.count == asks);
    [binding detach];
    snapshotDelivered = NO; snapshotQueued = dispatch_semaphore_create(0);
    [binding bindURI:b name:name];
    awaitSignal(snapshotQueued); snapshotQueued = nil;
    HARNESS_AWAIT(snapshotDelivered);
    if (lookups.count != asks) HARNESS_FAIL(@"unavailable store requested Apple");
    lateB(apple, YES);
    HARNESS_CHECK(!display.image);
    [second bindURI:nil name:nil];
    [binding bindURI:nil name:nil];
    HARNESS_CHECK(!display.chooseLogo);
}
static void freshness(void) {
    SGArtistLogoEdit *token = begin(a);
    HARNESS_CHECK(!token.superseded && !save(begin(b)) && !token.superseded);
    HARNESS_CHECK(!save(token) && token.superseded);
    token = begin(a);
    publishing = dispatch_semaphore_create(0); allowPublish = dispatch_semaphore_create(0);
    __block BOOL written = NO;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0), ^{
        HARNESS_CHECK([token saveAdjustments:custom error:nil]);
        dispatch_async(dispatch_get_main_queue(), ^{ written = YES; });
    });
    awaitSignal(publishing);
    HARNESS_CHECK(!token.superseded);
    dispatch_semaphore_signal(allowPublish);
    HARNESS_AWAIT(written);
    publishing = nil;
    HARNESS_CHECK(token.superseded);
    token = begin(a);
    HARNESS_CHECK([token remove:nil] && token.superseded);
    token = begin(a);
    HARNESS_CHECK(SGArtistLogosRemoveAll(nil) == SGArtistLogoClearComplete && token.superseded);
}

static void lifecycle(void) {
    appleOn = YES; lookups = [NSMutableArray array];
    LogoDisplay *display = [LogoDisplay new];
    __block SGArtistLogoEdit *menu;
    __block BOOL (^opener)(void);
    SGRLogoChoose choose = ^(NSString *uri, NSString *name, SGArtistLogoEdit *edit, BOOL (^current)(void)){ menu = edit; opener = current; };
    BOOL (^current)(NSString *,NSString *) = ^BOOL(NSString *uri, NSString *name){ return YES; };
    SGRArtistLogoBinding *binding = [[SGRArtistLogoBinding alloc] initWithInfo:(id)display current:current choose:choose];
    [binding bindURI:a name:@"Echo"]; HARNESS_AWAIT(lookups.count == 1);
    UIImage *apple = [UIImage imageWithContentsOfFile:file(@"blue.png").path];
    ((LogoAnswer)lookups.lastObject)(apple, YES);
    HARNESS_CHECK(display.image == apple);
    display.chooseLogo(); HARNESS_AWAIT(menu);
    heldNotifications = [NSMutableArray array];
    HARNESS_CHECK(SGArtistLogosRemoveAll(nil) == SGArtistLogoClearComplete);
    HARNESS_AWAIT(heldNotifications.count); releaseNotes();
    HARNESS_AWAIT(lookups.count == 2);
    if (display.image != apple) HARNESS_FAIL(@"Apple blinked while its refresh was held");
    ((LogoAnswer)lookups.lastObject)(nil, NO);
    if (display.image != apple) HARNESS_FAIL(@"transient lookup erased the same artist’s Apple logo");
    HARNESS_CHECK([begin(a) remove:nil]);
    HARNESS_AWAIT(lookups.count == 3);
    LogoAnswer old = lookups.lastObject;
    [binding detach]; [binding bindURI:a name:@"Echo"];
    HARNESS_AWAIT(lookups.count == 4);
    old(nil, YES);
    if (display.image != apple) HARNESS_FAIL(@"detached Apple completion painted the reattached artist");
    HARNESS_CHECK(!opener());
    ((LogoAnswer)lookups.lastObject)(nil, YES);
    HARNESS_AWAIT(!display.image);
    for (NSNumber *bulk in @[@NO,@YES]) {
        HARNESS_CHECK(!save(begin(a))); HARNESS_AWAIT(display.image && display.image != apple);
        UIImage *customImage = display.image;
        HARNESS_CHECK(!save(begin(b)) && display.image == customImage);
        [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidReceiveMemoryWarningNotification object:nil];
        holdRead = YES; deliverRead = nil;
        [binding detach]; [binding bindURI:a name:@"Echo"]; HARNESS_AWAIT(deliverRead != nil);
        [binding bindURI:nil name:@"Echo"];
        HARNESS_CHECK(!display.chooseLogo && display.image == customImage);
        heldNotifications = [NSMutableArray array];
        HARNESS_CHECK(bulk.boolValue ? SGArtistLogosRemoveAll(nil) == SGArtistLogoClearComplete : [begin(a) remove:nil]);
        HARNESS_AWAIT(heldNotifications.count); releaseNotes();
        if (display.image) HARNESS_FAIL(@"deleted custom still visible without a URI");
        deliverRead(); HARNESS_CHECK(!display.image && !display.chooseLogo);
        NSUInteger asks = lookups.count;
        [binding bindURI:a name:@"Echo"]; HARNESS_AWAIT(lookups.count > asks);
        HARNESS_CHECK(!display.image);
        menu = nil; display.chooseLogo(); HARNESS_AWAIT(menu); HARNESS_CHECK(!menu.revisionID);
        ((LogoAnswer)lookups.lastObject)(apple, YES);
        HARNESS_CHECK(display.image == apple);
    }
    old = lookups.lastObject;
    SGRArtistLogoBinding *replacement = [[SGRArtistLogoBinding alloc] initWithInfo:(id)display current:current choose:choose];
    [replacement bindURI:b name:@"Echo"];
    [binding retire]; old(apple, YES);
    HARNESS_CHECK(!display.image && display.chooseLogo && !opener());
    [replacement retire];
}

static void menuOrder(void) {
    HARNESS_CHECK(!save(begin(a)));
    LogoDisplay *display = [LogoDisplay new];
    __block BOOL opened;
    SGRArtistLogoBinding *binding = [[SGRArtistLogoBinding alloc] initWithInfo:(id)display current:^BOOL(NSString *uri,NSString *name){ return YES; }
        choose:^(NSString *uri,NSString *name,SGArtistLogoEdit *edit,BOOL (^current)(void)){ opened = YES; }];
    [binding bindURI:a name:@"Echo"]; HARNESS_AWAIT(display.image);
    for (NSString *change in @[@"unrelated",@"bulk",@"metadata"]) {
        opened = NO; snapshotDelivered = NO; snapshotQueued = dispatch_semaphore_create(0);
        display.chooseLogo();
        awaitSignal(snapshotQueued); snapshotQueued = nil;
        heldNotifications = [NSMutableArray array];
        if ([change isEqual:@"bulk"]) HARNESS_CHECK(SGArtistLogosRemoveAll(nil) == SGArtistLogoClearComplete);
        else if ([change isEqual:@"metadata"]) HARNESS_CHECK([begin(a) saveAdjustments:custom error:nil]);
        else HARNESS_CHECK([begin(b) remove:nil]);
        HARNESS_AWAIT(snapshotDelivered && heldNotifications.count);
        if ([change isEqual:@"unrelated"] && !opened) HARNESS_FAIL(@"unrelated artist retired the queued menu");
        if (![change isEqual:@"unrelated"] && opened) HARNESS_FAIL(@"%@-retired queued menu opened", change);
        releaseNotes();
        if ([change isEqual:@"bulk"]) {
            HARNESS_CHECK(!save(begin(a)));
            HARNESS_AWAIT(display.image);
        }
    }
    HARNESS_AWAIT(display.image);
    opened = NO; holdNextWorker = YES;
    display.chooseLogo();
    HARNESS_CHECK(startWorker);
    heldNotifications = [NSMutableArray array];
    HARNESS_CHECK([begin(a) saveAdjustments:custom error:nil]);
    HARNESS_AWAIT(heldNotifications.count); releaseNotes();
    HARNESS_AWAIT(display.image);
    snapshotQueued = dispatch_semaphore_create(0); snapshotDelivered = NO;
    startWorker(); startWorker = nil;
    awaitSignal(snapshotQueued); snapshotQueued = nil;
    HARNESS_AWAIT(snapshotDelivered);
    if (opened) HARNESS_FAIL(@"pre-commit tap opened a post-commit menu");
    [binding retire];
}
static void choices(void) {
    uint64_t start = SGArtistLogoChoiceGeneration(nil);
    NSMutableArray *events = [NSMutableArray array];
    id observer = [NSNotificationCenter.defaultCenter addObserverForName:SGArtistLogosDidChangeNotification object:nil
        queue:nil usingBlock:^(NSNotification *note) {
            HARNESS_CHECK(NSThread.isMainThread);
            [events addObject:note.object ?: NSNull.null];
        }];
    for (NSString *uri in @[@"spotify:artist:", @"spotify:artist:000000000000000000000K",
            @"spotify:artist:000000000000000000000/", @"spotify:track:0000000000000000000001"]) {
        NSError *error;
        HARNESS_CHECK(![SGArtistLogoEdit beginForArtist:uri error:&error] && error);
    }
    SGArtistLogoEdit *old = begin(a);
    HARNESS_CHECK(!save(old));
    HARNESS_CHECK(![old remove:nil]);
    SGArtistLogoEdit *edit = begin(a);
    SGArtistLogoAdjustments d = edit.adjustments;
    HARNESS_CHECK(!d.trim && d.scale == 1 && !d.offsetY && d.tint == SGArtistLogoTintOriginal);
    struct timeval times[2] = {{100000,0},{100000,0}};
    HARNESS_CHECK([edit saveAdjustments:custom error:nil]);
    HARNESS_CHECK(![edit remove:nil]);
    HARNESS_CHECK(!save(begin(b)));
    HARNESS_CHECK([begin(b) remove:nil]);
    HARNESS_CHECK(SGArtistLogosRemoveAll(nil));
    HARNESS_AWAIT(events.count >= 5);
    HARNESS_CHECK(([events isEqual:@[a,a,b,b,NSNull.null]]));
    HARNESS_CHECK(SGArtistLogoChoiceGeneration(nil) == start + 5);
    [NSNotificationCenter.defaultCenter removeObserver:observer];
    HARNESS_CHECK(!save(begin(b)) && !save(begin(a)));
    edit = begin(a);
    NSURL *url = masterURL(edit);
    NSData *original = [NSData dataWithContentsOfURL:url];
    HARNESS_CHECK(!utimes(url.fileSystemRepresentation, times));
    HARNESS_CHECK([edit saveAdjustments:custom error:nil]);
    HARNESS_CHECK([begin(a).revisionID isEqual:edit.revisionID] && [[NSData dataWithContentsOfURL:url] isEqual:original]);
    SGArtistLogoAdjustments invalid = custom; invalid.scale = INFINITY;
    HARNESS_CHECK(![begin(a) saveAdjustments:invalid error:nil]);
    failReplace = YES;
    NSError *failure = save(begin(a));
    HARNESS_CHECK([failure.domain isEqual:NSPOSIXErrorDomain] && failure.code == ENOSPC);
    HARNESS_CHECK([masterURL(begin(a)) isEqual:url] && readLogo(a, YES));
}
static void restart(void) {
    SGArtistLogoEdit *edit = begin(a);
    SGArtistLogoAdjustments v = edit.adjustments;
    HARNESS_CHECK(v.trim && v.scale == 1.5 && v.offsetY == -7 && v.tint == SGArtistLogoTintAccent);
    HARNESS_CHECK(CGRectEqualToRect(edit.trimRect, CGRectMake(0.25,0.25,0.5,0.25)));
    HARNESS_CHECK(readLogo(a, YES));
    struct stat st;
    HARNESS_CHECK(!stat(masterURL(edit).fileSystemRepresentation, &st) && st.st_mtime == 100000);
    NSUInteger count; uint64_t bytes;
    HARNESS_CHECK(SGArtistLogosUsage(&count, &bytes, nil) && count == 2 && bytes > st.st_size);
    NSNumber *excluded = nil;
    HARNESS_CHECK([library() getResourceValue:&excluded forKey:NSURLIsExcludedFromBackupKey error:nil] && excluded.boolValue);
}
static void broken(void) {
    NSUInteger count = 123; uint64_t bytes = 456;
    NSError *error;
    HARNESS_CHECK(!SGArtistLogosUsage(&count, &bytes, &error) && count == 123 && bytes == 456 && error);
    HARNESS_CHECK(![SGArtistLogoEdit beginForArtist:a error:&error] && error);
    HARNESS_CHECK(!SGArtistLogosRemoveAll(&error) && error);
}
static void fallback(void) {
    HARNESS_CHECK(begin(a).revisionID && !readLogo(a, NO));
    NSString *other = begin(b).revisionID;
    HARNESS_CHECK(!save(begin(a)) && readLogo(a, YES));
    HARNESS_CHECK([begin(a) remove:nil] && [begin(b).revisionID isEqual:other] && readLogo(b, YES));
}
static void writes(void) {
    HARNESS_CHECK(!save(begin(a)));
    SGArtistLogoEdit *edit = begin(a);
    uint64_t generation = SGArtistLogoChoiceGeneration(nil);
    NSUInteger count; uint64_t bytes, before;
    HARNESS_CHECK(SGArtistLogosUsage(&count, &before, nil));
    for (NSString *suffix in @[@".png", @".pending"]) {
        partialSuffix = suffix; partialWritten = NO;
        NSError *error = save(edit);
        partialSuffix = nil;
        HARNESS_CHECK(error.code == ENOSPC && [begin(a).revisionID isEqual:edit.revisionID] && readLogo(a, YES));
        HARNESS_CHECK(SGArtistLogosUsage(&count, &bytes, nil) && count == 1 && bytes == before);
    }
    for (NSString *attack in @[@"truncate", @"wrong-bytes", @"swap-name"]) {
        damage = attack;
        HARNESS_CHECK(save(edit));
        damage = nil;
        HARNESS_CHECK([begin(a).revisionID isEqual:edit.revisionID] && CGImageGetWidth(readLogo(a, YES).CGImage) == 8 &&
            SGArtistLogoChoiceGeneration(nil) == generation);
        if ([attack isEqual:@"swap-name"]) HARNESS_CHECK([[NSData dataWithContentsOfFile:candidatePath] isEqual:[NSData dataWithContentsOfURL:file(@"blue.png")]]);
    }
    failSync = YES; denyPending = YES;
    NSError *error;
    HARNESS_CHECK(![edit saveAdjustments:custom error:&error] && error.code == EIO);
    failSync = NO; denyPending = NO;
    HARNESS_CHECK([[NSFileManager.defaultManager contentsOfDirectoryAtPath:library().path error:nil] pathsMatchingExtensions:@[@"pending"]].count == 1);
    HARNESS_CHECK([edit saveAdjustments:custom error:&error] && begin(a).adjustments.trim);
}
static void readFails(SGArtistLogoEdit *edit) {
    __block BOOL finished = NO;
    SGArtistLogoRead(edit, ^(UIImage *image, NSError *error) {
        HARNESS_CHECK(!image && error && NSThread.isMainThread); finished = YES;
    });
    HARNESS_AWAIT(finished);
}
static NSDictionary *contents(void) {
    NSMutableDictionary *snapshot = [NSMutableDictionary dictionary];
    for (NSString *name in [NSFileManager.defaultManager contentsOfDirectoryAtPath:library().path error:nil])
        snapshot[name] = [NSData dataWithContentsOfURL:[library() URLByAppendingPathComponent:name]];
    return snapshot;
}
int fixtureFstat(int fd, struct stat *st) {
    int result = fstat(fd, st);
    if (!result && matchingClock && st->st_dev == manifestClock.st_dev && st->st_ino == manifestClock.st_ino)
        st->st_ctimespec = manifestClock.st_ctimespec;
    return result;
}
static void corruption(NSString *mode) {
    HARNESS_CHECK(!save(begin(a)));
    NSURL *manifest = [library() URLByAppendingPathComponent:@"choices.plist"];
    NSData *older = [NSData dataWithContentsOfURL:manifest];
    NSURL *oldURL = masterURL(begin(a));
    NSData *oldPNG = [NSData dataWithContentsOfURL:oldURL];
    HARNESS_CHECK(!saveFile(begin(a), @"blue.png"));
    SGArtistLogoEdit *edit = begin(a);
    HARNESS_CHECK([oldPNG writeToURL:oldURL options:NSDataWritingWithoutOverwriting error:nil]);
    HARNESS_CHECK([oldPNG writeToURL:[library() URLByAppendingPathComponent:@"AAAAAAAA-BBBB-CCCC-DDDD-000000000000.png"] atomically:YES]);
    if ([mode isEqual:@"missing-manifest"]) HARNESS_CHECK(!unlink(manifest.fileSystemRepresentation));
    else if ([mode isEqual:@"rollback"]) HARNESS_CHECK([older writeToURL:manifest atomically:YES]);
    else if ([mode isEqual:@"corruption"]) HARNESS_CHECK([[@"broken" dataUsingEncoding:NSUTF8StringEncoding] writeToURL:manifest atomically:NO]);
    else if ([mode isEqual:@"restored-mtime"] || [mode isEqual:@"matching-clock"]) {
        NSData *data = [NSData dataWithContentsOfURL:manifest];
        NSRange uri = [data rangeOfData:[a dataUsingEncoding:NSUTF8StringEncoding] options:0 range:NSMakeRange(0,data.length)];
        HARNESS_CHECK(uri.location != NSNotFound);
        int fd = open(manifest.fileSystemRepresentation,O_RDWR);
        HARNESS_CHECK(fd >= 0 && !fstat(fd,&manifestClock) && pwrite(fd,"2",1,NSMaxRange(uri)-1) == 1);
        struct timespec times[] = {manifestClock.st_atimespec,manifestClock.st_mtimespec};
        struct stat after;
        HARNESS_CHECK(!futimens(fd,times) && !fstat(fd,&after) && !close(fd));
        HARNESS_CHECK(after.st_size == manifestClock.st_size && after.st_mtimespec.tv_sec == times[1].tv_sec &&
            after.st_mtimespec.tv_nsec == times[1].tv_nsec);
        matchingClock = [mode isEqual:@"matching-clock"];
    }
    else {
        NSMutableDictionary *external = [[NSPropertyListSerialization propertyListWithData:older options:0 format:NULL error:nil] mutableCopy];
        external[@"generation"] = @(SGArtistLogoChoiceGeneration(nil) + ([mode isEqual:@"higher"] ? 1 : 0));
        HARNESS_CHECK([external writeToURL:manifest error:nil]);
    }
    NSDictionary *before = contents();
    id observer = [NSNotificationCenter.defaultCenter addObserverForName:SGArtistLogosDidChangeNotification object:nil
        queue:nil usingBlock:^(NSNotification *note) { HARNESS_FAIL(@"unavailable store notified"); }];
    NSError *error;
    NSUInteger count = 7; uint64_t bytes = 9;
    if (SGArtistLogosUsage(&count, &bytes, &error) || !error) HARNESS_FAIL(@"reported usage from stale manifest");
    HARNESS_CHECK(count == 7 && bytes == 9 && !SGArtistLogoChoiceGeneration(&error) && error);
    HARNESS_CHECK(![SGArtistLogoEdit beginForArtist:a error:&error] && error);
    HARNESS_CHECK(![edit saveAdjustments:custom error:&error] && error && save(edit));
    HARNESS_CHECK(![edit remove:&error] && error && SGArtistLogosRemoveAll(&error) == SGArtistLogoClearNotCommitted && error);
    readFails(edit);
    HARNESS_CHECK([before isEqual:contents()]);
    [NSNotificationCenter.defaultCenter removeObserver:observer];
}
static void directorySwap(BOOL symlink) {
    HARNESS_CHECK(!save(begin(a)));
    SGArtistLogoEdit *edit = begin(a);
    NSFileManager *fm = NSFileManager.defaultManager;
    NSURL *outside = file(@"outside"), *original = file(@"original");
    HARNESS_CHECK([fm createDirectoryAtURL:outside withIntermediateDirectories:NO attributes:nil error:nil]);
    HARNESS_CHECK([fm moveItemAtURL:library() toURL:original error:nil]);
    NSURL *outsideManifest = [outside URLByAppendingPathComponent:@"choices.plist"];
    HARNESS_CHECK([fm linkItemAtURL:[original URLByAppendingPathComponent:@"choices.plist"] toURL:outsideManifest error:nil]);
    if (symlink) HARNESS_CHECK([fm createSymbolicLinkAtURL:library() withDestinationURL:outside error:nil]);
    else {
        HARNESS_CHECK([fm moveItemAtURL:outside toURL:library() error:nil]);
        outside = library(); outsideManifest = [outside URLByAppendingPathComponent:@"choices.plist"];
    }
    NSData *prior = [NSData dataWithContentsOfURL:outsideManifest];
    NSError *error;
    HARNESS_CHECK(![edit remove:&error] && error && save(edit) && !SGArtistLogosRemoveAll(&error) && error);
    readFails(edit);
    HARNESS_CHECK([fm contentsOfDirectoryAtPath:outside.path error:nil].count == 1 &&
        [[NSData dataWithContentsOfURL:outsideManifest] isEqual:prior]);
}
static void retireRetry(void) {
    HARNESS_CHECK(!save(begin(a)));
    NSString *name = [begin(a).revisionID stringByAppendingPathExtension:@"png"];
    NSURL *target = file(@"protected"), *directory = [library() URLByAppendingPathComponent:@"00000000-1111-2222-3333-444444444444.png"];
    NSURL *link = [library() URLByAppendingPathComponent:@"11111111-1111-2222-3333-444444444444.png"];
    NSURL *orphan = [library() URLByAppendingPathComponent:@"22222222-1111-2222-3333-444444444444.png"];
    NSURL *temp = [library() URLByAppendingPathComponent:@"choices.33333333-1111-2222-3333-444444444444.pending"];
    NSURL *foreign = [library() URLByAppendingPathComponent:@"choices.foreign.pending"];
    NSData *keep = [@"keep" dataUsingEncoding:NSUTF8StringEncoding];
    for (NSURL *url in @[target, orphan, temp, foreign]) HARNESS_CHECK([keep writeToURL:url atomically:YES]);
    HARNESS_CHECK(!mkdir(directory.fileSystemRepresentation, 0700) && !symlink(target.fileSystemRepresentation, link.fileSystemRepresentation));
    __block NSUInteger clears = 0;
    id observer = [NSNotificationCenter.defaultCenter addObserverForName:SGArtistLogosDidChangeNotification object:nil queue:nil
        usingBlock:^(NSNotification *note) { HARNESS_CHECK(NSThread.isMainThread && !note.object); clears++; }];
    blockedUnlink = name;
    NSError *error;
    HARNESS_CHECK(SGArtistLogosRemoveAll(&error) == SGArtistLogoClearCleanupIncomplete && error.code == EPERM);
    HARNESS_AWAIT(clears == 1);
    HARNESS_CHECK(!begin(a).revisionID && [NSFileManager.defaultManager fileExistsAtPath:[library() URLByAppendingPathComponent:name].path]);
    blockedUnlink = nil;
    HARNESS_CHECK(SGArtistLogosRemoveAll(nil) == SGArtistLogoClearComplete && ![NSFileManager.defaultManager fileExistsAtPath:[library() URLByAppendingPathComponent:name].path]);
    HARNESS_AWAIT(clears == 2);
    [NSNotificationCenter.defaultCenter removeObserver:observer];
    struct stat st;
    HARNESS_CHECK(!lstat(link.fileSystemRepresentation,&st) && S_ISLNK(st.st_mode) &&
        !lstat(directory.fileSystemRepresentation,&st) && S_ISDIR(st.st_mode));
    HARNESS_CHECK([[NSData dataWithContentsOfURL:target] isEqual:keep] && [[NSData dataWithContentsOfURL:foreign] isEqual:keep]);
    HARNESS_CHECK(access(temp.fileSystemRepresentation,F_OK) && access(orphan.fileSystemRepresentation,F_OK));
}
static NSUInteger masterFDs(struct stat target) {
    NSUInteger count = 0;
    for (int fd = 0; fd < getdtablesize(); fd++) {
        struct stat st;
        if (!fstat(fd,&st) && st.st_dev == target.st_dev && st.st_ino == target.st_ino) count++;
    }
    return count;
}
static BOOL measuring;
ssize_t fixtureRead(int fd, void *bytes, size_t length) {
    if (checkingCopy) HARNESS_CHECK((fcntl(fd, F_GETFD) & FD_CLOEXEC) != 0);
    if (measuring) {
        struct stat st; HARNESS_CHECK(!fstat(fd,&st) && masterFDs(st) == 1);
    }
    return read(fd, bytes, length);
}
// Main does not pump deliveries until every preceding media job has enqueued its callback.
static void finishMedia(void) {
    dispatch_semaphore_t finished = dispatch_semaphore_create(0);
    SGArtistLogoPerformMedia(^{ dispatch_semaphore_signal(finished); });
    awaitSignal(finished);
}
static void finishDeliveries(void) {
    __block BOOL finished = NO;
    dispatch_async(dispatch_get_main_queue(), ^{ finished = YES; });
    HARNESS_AWAIT(finished);
}
static SGArtistLogoEdit *backgroundEdit(void) {
    SGArtistLogoEdit *edit = begin(a);
    SGArtistLogoAdjustments choice = edit.adjustments;
    choice.removeBackground = YES;
    HARNESS_CHECK([edit saveAdjustments:choice error:nil]);
    return begin(a);
}
static void admittedOriginal(void) {
    HARNESS_CHECK(!save(begin(a)));
    SGArtistLogoEdit *edit = backgroundEdit();
    CGRect cutInk = CGRectMake(.5,.25,.25,.25);
    extract = ^UIImage *(UIImage *image, CGRect *ink) { *ink = cutInk; return image; };
    SGArtistLogoRead(edit, ^(UIImage *image, NSError *error) {
        HARNESS_CHECK(image && !error && CGRectEqualToRect(edit.trimRect, cutInk));
    });
    finishMedia(); finishDeliveries();
    decodeEntered = dispatch_semaphore_create(0); decodeResume = dispatch_semaphore_create(0);
    __block NSUInteger calls = 0;
    SGArtistLogoReadOriginal(edit, ^(UIImage *image, CGRect ink, NSError *error) {
        HARNESS_CHECK(NSThread.isMainThread);
        if (!image || error) HARNESS_FAIL(@"admitted original lost its master");
        HARNESS_CHECK(CGImageGetWidth(image.CGImage) == 8 && CGRectEqualToRect(ink, CGRectMake(.25,.25,.5,.25)));
        calls++;
    });
    awaitSignal(decodeEntered);
    HARNESS_CHECK([edit remove:nil]);
    dispatch_semaphore_signal(decodeResume);
    finishMedia(); finishDeliveries();
    HARNESS_CHECK(calls == 1 && extractions == 1);
}
static void admittedEmptyResults(void) {
    HARNESS_CHECK(!save(begin(a)));
    SGArtistLogoEdit *damaged = begin(a), *automatic = begin(b);
    HARNESS_CHECK([@"broken" writeToURL:masterURL(damaged) atomically:YES encoding:NSUTF8StringEncoding error:nil]);
    __block NSUInteger errors = 0, empty = 0;
    SGArtistLogoRead(damaged, ^(UIImage *image, NSError *error) {
        HARNESS_CHECK(NSThread.isMainThread && !image && [error.domain isEqual:NSCocoaErrorDomain] &&
                      error.code == NSFileReadCorruptFileError); errors++;
    });
    SGArtistLogoRead(automatic, ^(UIImage *image, NSError *error) {
        HARNESS_CHECK(NSThread.isMainThread && !image && !error); empty++;
    });
    finishMedia();
    HARNESS_CHECK(SGArtistLogosRemoveAll(nil) == SGArtistLogoClearComplete);
    finishDeliveries();
    HARNESS_CHECK(errors == 1 && empty == 1);
}
static void queuedReads(void) {
    HARNESS_CHECK(!save(begin(a)) && !save(begin(b)));
    SGArtistLogoEdit *foreground = backgroundEdit(), *plain = begin(b);
    for (NSNumber *bulk in @[@NO, @YES]) {
        dispatch_semaphore_t release = dispatch_semaphore_create(0);
        SGArtistLogoPerformMedia(^{ awaitSignal(release); });
        NSUInteger before = masterDecodes;
        __block NSUInteger plainCalls = 0, foregroundCalls = 0, originals = 0;
        SGArtistLogoRead(plain, ^(UIImage *image, NSError *error) {
            HARNESS_CHECK(NSThread.isMainThread && (bulk.boolValue ? !image && error.code == NSUserCancelledError : image && !error));
            plainCalls++;
        });
        SGArtistLogoRead(foreground, ^(UIImage *image, NSError *error) {
            HARNESS_CHECK(NSThread.isMainThread && !image && error.code == NSUserCancelledError); foregroundCalls++;
        });
        SGArtistLogoReadOriginal(foreground, ^(UIImage *image, CGRect ink, NSError *error) {
            HARNESS_CHECK(NSThread.isMainThread && !image && error.code == NSUserCancelledError); originals++;
        });
        if (bulk.boolValue) HARNESS_CHECK(SGArtistLogosRemoveAll(nil) == SGArtistLogoClearComplete);
        else HARNESS_CHECK([foreground saveAdjustments:foreground.adjustments error:nil]);
        dispatch_semaphore_signal(release);
        finishMedia(); finishDeliveries();
        HARNESS_CHECK(plainCalls == 1 && foregroundCalls == 1 && originals == 1);
        HARNESS_CHECK(masterDecodes - before == (bulk.boolValue ? 0 : 1) && !extractions);
        foreground = begin(a);
    }
}
static void queuedReadsAfterStatFailure(void) {
    HARNESS_CHECK(!save(begin(a)));
    SGArtistLogoEdit *retired = begin(a), *current = begin(b);
    dispatch_semaphore_t release = dispatch_semaphore_create(0);
    SGArtistLogoPerformMedia(^{ awaitSignal(release); });
    NSUInteger before = masterDecodes;
    __block NSUInteger plain = 0, original = 0, unaffected = 0;
    void (^cancelled)(UIImage *, NSError *) = ^(UIImage *image, NSError *error) {
        HARNESS_CHECK(NSThread.isMainThread && !image);
        if (![error.domain isEqual:NSCocoaErrorDomain] || error.code != NSUserCancelledError)
            HARNESS_FAIL(@"retired queued read did not cancel after post-rename stat failure: %@", error);
    };
    SGArtistLogoRead(retired, ^(UIImage *image, NSError *error) { cancelled(image, error); plain++; });
    SGArtistLogoReadOriginal(retired, ^(UIImage *image, CGRect ink, NSError *error) { cancelled(image, error); original++; });
    SGArtistLogoRead(current, ^(UIImage *image, NSError *error) {
        HARNESS_CHECK(NSThread.isMainThread && !image && [error.domain isEqual:NSPOSIXErrorDomain] && error.code == EIO);
        unaffected++;
    });
    interruption = @"initial-stat";
    HARNESS_CHECK([retired saveAdjustments:custom error:nil]);
    interruption = nil;
    dispatch_semaphore_signal(release);
    finishMedia(); finishDeliveries();
    HARNESS_CHECK(plain == 1 && original == 1 && unaffected == 1 && masterDecodes == before && !extractions);
}
static void foregroundOrdering(BOOL beforeVision) {
    HARNESS_CHECK(!save(begin(a)));
    SGArtistLogoEdit *edit = backgroundEdit();
    CGRect originalInk = CGRectMake(.25,.25,.5,.25), cutInk = CGRectMake(.5,.25,.25,.25);
    UIImage *cut = [UIImage imageWithContentsOfFile:file(@"blue.png").path];
    for (NSNumber *retire in @[@NO,@YES]) {
        extract = ^UIImage *(UIImage *image, CGRect *ink) {
            if (beforeVision) return image;
            *ink = cutInk; return cut;
        };
        if (retire.boolValue && beforeVision) {
            decodeEntered = dispatch_semaphore_create(0); decodeResume = dispatch_semaphore_create(0);
        }
        __block NSUInteger calls = 0;
        SGArtistLogoRead(edit, ^(UIImage *image, NSError *error) {
            HARNESS_CHECK(NSThread.isMainThread);
            if (retire.boolValue) {
                if (!beforeVision && !CGRectEqualToRect(edit.trimRect, originalInk))
                    HARNESS_FAIL(@"retired foreground changed trimRect");
                if (image || error.code != NSUserCancelledError) HARNESS_FAIL(@"retired foreground delivered pixels");
                HARNESS_CHECK(CGRectEqualToRect(edit.trimRect, originalInk));
            } else {
                HARNESS_CHECK(image && !error && (beforeVision ? CGImageGetWidth(image.CGImage) == 8 : image == cut));
                HARNESS_CHECK(CGRectEqualToRect(edit.trimRect, beforeVision ? originalInk : cutInk));
            }
            calls++;
        });
        if (decodeEntered) awaitSignal(decodeEntered); else finishMedia();
        if (retire.boolValue) HARNESS_CHECK([edit saveAdjustments:edit.adjustments error:nil]);
        if (decodeEntered) { dispatch_semaphore_signal(decodeResume); finishMedia(); }
        finishDeliveries();
        HARNESS_CHECK(calls == 1 && extractions == (retire.boolValue && !beforeVision ? 2 : 1));
        edit = begin(a);
    }
}
static void decodeIsolation(void) {
    HARNESS_CHECK(!save(begin(a)));
    for (NSString *change in @[@"unrelated", @"same", @"bulk", @"read"]) {
        if (!begin(a).revisionID) HARNESS_CHECK(!save(begin(a)));
        decodeEntered = dispatch_semaphore_create(0); decodeResume = dispatch_semaphore_create(0);
        __block NSInteger finished = 0;
        SGArtistLogoEdit *edit = begin(a);
        BOOL reading = [change isEqual:@"read"], unrelated = [change isEqual:@"unrelated"];
        struct stat st; HARNESS_CHECK(!stat(masterURL(edit).fileSystemRepresentation,&st));
        measuring = reading;
        if (reading) SGArtistLogoRead(edit, ^(UIImage *image, NSError *error) {
            HARNESS_CHECK(NSThread.isMainThread);
            if (error || !image) HARNESS_FAIL(@"admitted plain read lost its master");
            HARNESS_CHECK(CGImageGetWidth(image.CGImage) == 8);
            uint8_t rgba[8*4*4] = {};
            CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
            CGContextRef ctx = CGBitmapContextCreate(rgba,8,4,8,32,rgb,kCGBitmapByteOrder32Big|(CGBitmapInfo)kCGImageAlphaPremultipliedLast);
            CGContextDrawImage(ctx,CGRectMake(0,0,8,4),image.CGImage);
            HARNESS_CHECK(rgba[52] == 255 && rgba[55] == 255);
            CGContextRelease(ctx); CGColorSpaceRelease(rgb); finished++;
        });
        else [edit importFile:file(@"blue.png") progress:nil done:^(NSError *error) {
            HARNESS_CHECK(NSThread.isMainThread && (unrelated ? !error : error.code == NSUserCancelledError)); finished++;
        }];
        awaitSignal(decodeEntered);
        HARNESS_CHECK(!edit.superseded);
        NSUInteger beforeBacklog = reading ? masterFDs(st) : 0;
        HARNESS_CHECK(beforeBacklog <= 1);
        enum { backlog = 64 };
        NSMutableIndexSet *delivered = [NSMutableIndexSet indexSet];
        if (reading) for (NSUInteger i = 0; i < backlog; i++) SGArtistLogoRead(edit, ^(UIImage *image, NSError *error) {
            HARNESS_CHECK(NSThread.isMainThread && !image && error.code == NSUserCancelledError && ![delivered containsIndex:i]);
            [delivered addIndex:i]; finished++;
        });
        HARNESS_CHECK(begin(a).revisionID && SGArtistLogosUsage(NULL, NULL, nil) && SGArtistLogoChoiceGeneration(nil));
        if (reading) HARNESS_CHECK(masterFDs(st) == beforeBacklog);
        if (unrelated) HARNESS_CHECK([begin(b) remove:nil]);
        else if ([change isEqual:@"same"]) HARNESS_CHECK([edit saveAdjustments:custom error:nil]);
        else HARNESS_CHECK(SGArtistLogosRemoveAll(nil) == SGArtistLogoClearComplete && access(masterURL(edit).fileSystemRepresentation,F_OK));
        if ([change isEqual:@"bulk"]) HARNESS_CHECK([[NSFileManager.defaultManager contentsOfDirectoryAtPath:library().path error:nil] pathsMatchingExtensions:@[@"png"]].count == 1);
        dispatch_semaphore_signal(decodeResume);
        HARNESS_AWAIT(finished == (reading ? backlog+1 : 1));
        decodeEntered = nil; measuring = NO;
        if (unrelated) HARNESS_CHECK(CGImageGetWidth(readLogo(a,YES).CGImage) == 3);
        if ([change isEqual:@"same"]) HARNESS_CHECK([begin(a).revisionID isEqual:edit.revisionID] && begin(a).adjustments.trim);
    }
}
@implementation NSFileCoordinator (LogoHarness)
- (void)fixtureCoordinateReadingItemAtURL:(NSURL *)url options:(NSFileCoordinatorReadingOptions)options
    error:(NSError **)error byAccessor:(void (^)(NSURL *))accessor {
    HARNESS_CHECK(options == NSFileCoordinatorReadingWithoutChanges);
    if (coordinateEntered) {
        dispatch_semaphore_signal(coordinateEntered);
        awaitSignal(coordinateCancelled);
        if (error) *error = [NSError errorWithDomain:NSCocoaErrorDomain code:NSUserCancelledError userInfo:nil];
    } else {
        // Model the Files provider resolving the selected URL to a different local URL.
        [self coordinateReadingItemAtURL:file(@"mark.png") options:options error:error byAccessor:accessor];
    }
}
- (void)fixtureCancel {
    [self cancel];
    dispatch_semaphore_signal(coordinateCancelled);
}
@end
static void coordinatedCopy(void) {
    checkingCopy = YES;
    NSURL *selected = file(@"selected");
    __block BOOL copied = NO;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSURL *copy = SGArtistLogoCopyScopedFile(selected, nil, nil);
        HARNESS_CHECK(copy && [[NSData dataWithContentsOfURL:copy] isEqual:[NSData dataWithContentsOfURL:file(@"mark.png")]]);
        HARNESS_CHECK([NSFileManager.defaultManager removeItemAtURL:copy error:nil]);
        dispatch_async(dispatch_get_main_queue(), ^{ copied = YES; });
    });
    HARNESS_AWAIT(copied);
    coordinateEntered = dispatch_semaphore_create(0); coordinateCancelled = dispatch_semaphore_create(0);
    NSProgress *progress = [NSProgress progressWithTotalUnitCount:1];
    __block BOOL finished = NO;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSError *why;
        NSURL *result = SGArtistLogoCopyScopedFile(selected, progress, &why);
        dispatch_async(dispatch_get_main_queue(), ^{ HARNESS_CHECK(!result && why.code == NSUserCancelledError); finished = YES; });
    });
    awaitSignal(coordinateEntered); [progress cancel];
    HARNESS_AWAIT(finished);
    coordinateEntered = nil;
}
static NSData *normalize(NSURL *url, NSProgress *progress, CGRect *rect, NSError **reason) {
    __block BOOL finished = NO;
    __block NSData *result;
    __block CGRect bounds;
    __block NSError *failure;
    SGArtistLogoNormalize(url, progress, ^(NSData *png, CGRect trim, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ result = png; bounds = trim; failure = error; finished = YES; });
    });
    HARNESS_AWAIT(finished);
    if (rect) *rect = bounds;
    if (reason) *reason = failure;
    return result;
}
static void writeFrames(NSString *name, CFStringRef type, BOOL sequence) {
    CGImageSourceRef src = CGImageSourceCreateWithURL((__bridge CFURLRef)file(@"animation.png"), NULL);
    CGImageDestinationRef dst = CGImageDestinationCreateWithURL((__bridge CFURLRef)file(name), type, sequence ? 2 : 1, NULL);
    HARNESS_CHECK(src && dst);
    for (int i = 0; i < (sequence ? 2 : 1); i++) {
        CGImageRef frame = CGImageSourceCreateImageAtIndex(src, i, NULL);
        HARNESS_CHECK(frame);
        NSDictionary *props = !sequence ? @{(id)kCGImagePropertyOrientation:@6} :
            CFEqual(type, CFSTR("com.compuserve.gif")) ?
            @{(id)kCGImagePropertyGIFDictionary:@{(id)kCGImagePropertyGIFUnclampedDelayTime:@0.1}} :
            @{(id)kCGImagePropertyHEICSDictionary:@{(id)kCGImagePropertyHEICSUnclampedDelayTime:@0.1}};
        CGImageDestinationAddImage(dst, frame, (__bridge CFDictionaryRef)props);
        CGImageRelease(frame);
    }
    HARNESS_CHECK(CGImageDestinationFinalize(dst));
    CFRelease(src); CFRelease(dst);
}
static void albumPair(NSString *mode) {
    NSString *uri = @"spotify:album:0000000000000000000001";
    NSString *master = SGAlbumLogoRevisions(nil)[uri];
    if ([mode isEqual:@"album-old"] || [mode isEqual:@"album-new"]) {
        BOOL old = [mode isEqual:@"album-old"];
        NSString *lookID = SGRAlbumLogoLookID(uri, master);
        SGRLogoLook *look = [SGRLogoLook readAt:SGRLogoFolder(lookID)];
        HARNESS_CHECK(look && look.place == (old ? -1 : 1));
        __block UIImage *image;
        SGAlbumLogoRead(uri, ^(UIImage *poster) { image = poster; });
        HARNESS_AWAIT(image);
        HARNESS_CHECK(CGImageGetWidth(image.CGImage) == (old ? 8 : 3));
        SGRWatchLogoRemovals();
        HARNESS_CHECK(SGArtworkForget(SGArtworkAlbumLogo, @[uri], nil));
        NSURL *folder = SGRLogoFolder(lookID).URLByDeletingLastPathComponent;
        HARNESS_AWAIT(([NSFileManager.defaultManager contentsOfDirectoryAtPath:folder.path error:nil].count == 1 &&
                       ![NSFileManager.defaultManager fileExistsAtPath:SGRLogoFolder(lookID).path]));
        return;
    }
    BOOL seed = [mode isEqual:@"album-seed"];
    SGRLogoLook *look = [SGRLogoLook new];
    look.place = seed ? -1 : 1;
    NSString *lookID = NSUUID.UUID.UUIDString;
    HARNESS_CHECK([look writeTo:SGRLogoFolder(lookID) error:nil]);
    NSData *png = [NSData dataWithContentsOfURL:file(seed ? @"mark.png" : @"blue.png")];
    NSError *error = nil;
    interruption = mode;
    BOOL saved = SGRSaveAlbumLogo(uri, [mode isEqual:@"album-stale"] ? nil : master,
                                  @"Title", @"Artist", SGArtworkDefault, png, lookID, &error);
    SGRFinishLogoRevision(lookID, saved);
    if (seed) HARNESS_CHECK(saved && !error);
    else if ([mode isEqual:@"album-fail"]) HARNESS_CHECK(!saved && error.code == ENOSPC);
    else if ([mode isEqual:@"album-stale"]) HARNESS_CHECK(!saved && error.code == NSUserCancelledError);
    else HARNESS_FAIL(@"missed album publication interruption: %@", mode);
}
static void movingLogos(void) {
    writeFrames(@"motion.gif", CFSTR("com.compuserve.gif"), YES);
    for (NSString *name in @[@"motion.gif", @"animation.png", @"animation.webp", @"sequence"]) {
        NSError *error = nil;
        SGRLogoFrames *frames = [SGRLogoFrames readPick:file(name) progress:nil error:&error];
        HARNESS_CHECK(frames.delays.count == 2 && !error);
        double delay = [name isEqual:@"animation.png"] ? 0.2 : 0.1;
        HARNESS_CHECK(fabs(frames.delays.firstObject.doubleValue - delay) < 0.01);
        uint8_t color[4] = {};
        CGColorSpaceRef rgb = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
        CGContextRef ctx = CGBitmapContextCreate(color, 1, 1, 8, 4, rgb, kCGBitmapByteOrder32Big | (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
        UIImage *second = [frames frameAt:1];
        HARNESS_CHECK(second && ctx);
        CGContextDrawImage(ctx, CGRectMake(0,0,1,1), second.CGImage);
        HARNESS_CHECK(color[0] < 30 && color[2] > 220);
        CGContextRelease(ctx);
        CGColorSpaceRelease(rgb);
    }
    NSProgress *cancel = [NSProgress progressWithTotalUnitCount:1];
    [cancel cancel];
    NSError *error = nil;
    @autoreleasepool {
        HARNESS_CHECK(![SGRLogoFrames readPick:file(@"motion.gif") progress:cancel error:&error]);
    }
    HARNESS_CHECK([error.domain isEqual:NSCocoaErrorDomain] && error.code == NSUserCancelledError);
}
static void media(void) {
    NSError *error;
    NSURL *copy = SGArtistLogoCopyProviderFile(file(@"mark.png"), nil, &error);
    HARNESS_CHECK(copy && [NSFileManager.defaultManager removeItemAtURL:file(@"mark.png") error:nil]);
    CGRect rect;
    NSData *png = normalize(copy, nil, &rect, &error);
    HARNESS_CHECK(png && !error && CGRectEqualToRect(rect, CGRectMake(0.25,0.25,0.5,0.25)));
    HARNESS_CHECK([NSFileManager.defaultManager removeItemAtURL:copy error:nil]);
    HARNESS_CHECK([png rangeOfData:[@"private" dataUsingEncoding:NSUTF8StringEncoding] options:0 range:NSMakeRange(0,png.length)].location == NSNotFound);
    UIImage *mark = [UIImage imageWithData:png];
    uint8_t pixels[4*8*4] = {};
    CGColorSpaceRef rgb = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef ctx = CGBitmapContextCreate(pixels, 8, 4, 8, 32, rgb, kCGBitmapByteOrder32Big | (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    HARNESS_CHECK(CGImageGetWidth(mark.CGImage) == 8 && CGImageGetHeight(mark.CGImage) == 4);
    CGContextDrawImage(ctx, CGRectMake(0,0,8,4), mark.CGImage);
    HARNESS_CHECK(!pixels[3] && pixels[43] == 1 && pixels[55] == 255);
    CGContextRelease(ctx);
    writeFrames(@"rotated", CFSTR("public.jpeg"), NO);
    writeFrames(@"sequence", CFSTR("public.heics"), YES);
    movingLogos();
    HARNESS_CHECK(SGRLogoHasTransparency(mark));
    UIImage *cut = SGRLogoCrop(mark, CGRectMake(0.5,0.25,0.25,0.25), UIColor.greenColor);
    HARNESS_CHECK(CGImageGetWidth(cut.CGImage) == 2 && CGImageGetHeight(cut.CGImage) == 1);
    uint8_t crop[8] = {};
    ctx = CGBitmapContextCreate(crop, 2, 1, 8, sizeof(crop), rgb, kCGBitmapByteOrder32Big | (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    HARNESS_CHECK(ctx);
    CGContextDrawImage(ctx, CGRectMake(0,0,2,1), cut.CGImage);
    CGContextRelease(ctx);
    if (crop[3] || crop[4] || crop[5] != 255 || crop[6] || crop[7] != 255)
        HARNESS_FAIL(@"expected transparent then green, got alpha %u and RGBA %u %u %u %u", crop[3], crop[4], crop[5], crop[6], crop[7]);
    for (NSString *name in @[@"animation.png", @"animation.webp", @"sequence", @"rotated", @"large"]) {
        UIImage *image = [UIImage imageWithData:normalize(file(name), nil, NULL, &error)];
        HARNESS_CHECK(image.CGImage && !error);
        BOOL rotated = [name isEqual:@"rotated"], large = [name isEqual:@"large"];
        HARNESS_CHECK(CGImageGetWidth(image.CGImage) == (large ? 1200 : rotated ? 32 : 64));
        HARNESS_CHECK(CGImageGetHeight(image.CGImage) == (large ? 400 : rotated ? 64 : 32));
        if (large) continue;
        uint8_t color[4] = {};
        ctx = CGBitmapContextCreate(color, 1, 1, 8, 4, rgb, kCGBitmapByteOrder32Big | (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
        CGContextDrawImage(ctx, CGRectMake(0,0,1,1), image.CGImage);
        HARNESS_CHECK(color[0] > 220 && color[1] < 30 && color[2] < 30);
        CGContextRelease(ctx);
    }
    CGColorSpaceRelease(rgb);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef large = CGBitmapContextCreate(NULL,4096,4100,8,0,space,(CGBitmapInfo)kCGImageAlphaNoneSkipLast);
    CGImageRef oversized = CGBitmapContextCreateImage(large);
    CGImageDestinationRef dest = CGImageDestinationCreateWithURL((__bridge CFURLRef)file(@"over.heic"),CFSTR("public.heic"),1,NULL);
    HARNESS_CHECK(oversized && dest);
    CGImageDestinationAddImage(dest,oversized,NULL);
    HARNESS_CHECK(CGImageDestinationFinalize(dest));
    CFRelease(dest); CGImageRelease(oversized); CGContextRelease(large); CGColorSpaceRelease(space);
    rejectThumbnail = YES;
    HARNESS_CHECK(!normalize(file(@"over.heic"),nil,NULL,&error) && error.code == NSFileReadTooLargeError);
    rejectThumbnail = NO;
    for (NSString *name in @[@"empty", @"area", @"side", @"bytes", @"home/ArtistLogos/choices.plist"]) {
        HARNESS_CHECK(!normalize(file(name), nil, NULL, &error) && error);
        if ([@[@"area",@"side",@"bytes"] containsObject:name]) HARNESS_CHECK(error.code == NSFileReadTooLargeError);
    }
    HARNESS_CHECK(!SGArtistLogoCopyProviderFile(file(@"bytes"), nil, &error) && error.code == NSFileReadTooLargeError);
    NSProgress *cancel = [NSProgress progressWithTotalUnitCount:1]; [cancel cancel];
    HARNESS_CHECK(!SGArtistLogoCopyProviderFile(file(@"large"), cancel, &error) && error.code == NSUserCancelledError);
    HARNESS_CHECK(!normalize(file(@"large"), cancel, NULL, &error) && error.code == NSUserCancelledError);
}
int main(int argc, const char **argv) {
    @autoreleasepool {
        HARNESS_CHECK(argc == 3);
        base = [NSURL fileURLWithPath:@(argv[1]) isDirectory:YES];
        NSString *mode = @(argv[2]);
        if ([mode hasPrefix:@"album-"]) albumPair(mode);
        else if ([mode isEqual:@"binding"]) bindings();
        else if ([mode isEqual:@"fanart"]) fanart();
        else if ([mode isEqual:@"cold-catalog"]) coldCatalog();
        else if ([mode isEqual:@"accent"]) accentChange();
        else if ([mode isEqual:@"full-size"]) fullSizeChoices();
        else if ([mode isEqual:@"seed-layout"]) {
            HARNESS_CHECK(!save(begin(a)));
            SGArtistLogoAdjustments cut = custom;
            cut.removeBackground = YES;
            HARNESS_CHECK([begin(a) saveAdjustments:cut error:nil]);
            SGArtworkDesign design = SGArtworkDefault;
            design.effect = SGArtworkShadow;
            design.scale = 1.5;
            HARNESS_CHECK(SGArtworkSave(SGArtworkArtistLogo,a,@"Echo",@"Echo",design,nil,nil));
        }
        else if ([mode isEqual:@"layout"]) initialLayout();
        else if ([mode isEqual:@"freshness"]) freshness();
        else if ([mode isEqual:@"lifecycle"]) lifecycle();
        else if ([mode isEqual:@"menu-order"]) menuOrder();
        else if ([mode isEqual:@"storage"]) storageMessages();
        else if ([mode isEqual:@"race"]) race();
        else if ([mode isEqual:@"writes"]) writes();
        else if ([mode isEqual:@"initial-stat"]) {
            interruption = mode;
            NSError *error = save(begin(a));
            HARNESS_CHECK([error.domain isEqual:NSPOSIXErrorDomain] && error.code == EIO);
            NSDictionary *empty = [NSDictionary dictionaryWithContentsOfURL:[library() URLByAppendingPathComponent:@"choices.plist"] error:nil];
            HARNESS_CHECK(([empty isEqual:@{@"artists":@{}, @"generation":@0}]));
            NSArray *files = [NSFileManager.defaultManager contentsOfDirectoryAtPath:library().path error:nil];
            HARNESS_CHECK(files);
            if ([files pathsMatchingExtensions:@[@"png"]].count) HARNESS_FAIL(@"candidate staged after loss of authority");
        } else if ([mode isEqual:@"xattr"]) {
            HARNESS_CHECK(!save(begin(a)));
            NSURL *manifest = [library() URLByAppendingPathComponent:@"choices.plist"];
            SGArtistLogoEdit *edit = begin(a);
            uint64_t generation = SGArtistLogoChoiceGeneration(nil);
            HARNESS_CHECK(!setxattr(manifest.fileSystemRepresentation,"app.retrine.harness", "1",1,0,0));
            HARNESS_CHECK(SGArtistLogoChoiceGeneration(nil) == generation && readLogo(a,YES));
            HARNESS_CHECK([edit saveAdjustments:custom error:nil] && begin(a).adjustments.trim);
        }
        else if ([@[@"corruption",@"rollback",@"equal",@"higher",@"missing-manifest",@"restored-mtime",@"matching-clock"] containsObject:mode]) corruption(mode);
        else if ([mode isEqual:@"directory-swap"] || [mode isEqual:@"directory-rename"]) directorySwap([mode isEqual:@"directory-swap"]);
        else if ([mode isEqual:@"retire-retry"]) retireRetry();
        else if ([mode isEqual:@"decode-isolation"]) decodeIsolation();
        else if ([mode isEqual:@"admitted-original"]) admittedOriginal();
        else if ([mode isEqual:@"admitted-empty"]) admittedEmptyResults();
        else if ([mode isEqual:@"queued-reads"]) queuedReads();
        else if ([mode isEqual:@"queued-stat-failure"]) queuedReadsAfterStatFailure();
        else if ([mode isEqual:@"before-vision"] || [mode isEqual:@"after-vision"]) foregroundOrdering([mode isEqual:@"before-vision"]);
        else if ([mode isEqual:@"coordinated-copy"]) coordinatedCopy();
        else if ([mode isEqual:@"save"]) choices();
        else if ([mode isEqual:@"restart"]) restart();
        else if ([mode isEqual:@"fallback"]) fallback();
        else if ([mode isEqual:@"broken"]) broken();
        else if ([mode isEqual:@"unaccounted"]) {
            HARNESS_CHECK(!begin(a).revisionID);
            NSURL *orphan = [library() URLByAppendingPathComponent:@"AAAAAAAA-BBBB-CCCC-DDDD-000000000000.png"];
            NSData *original = [NSData dataWithContentsOfURL:file(@"mark.png")];
            HARNESS_CHECK([original writeToURL:orphan atomically:YES]);
            broken();
            HARNESS_CHECK([[NSData dataWithContentsOfURL:orphan] isEqual:original]);
        }
        else if ([mode isEqual:@"media"]) media();
        else if ([mode isEqual:@"seed"]) HARNESS_CHECK(!save(begin(a)));
        else if ([mode isEqual:@"before-rename"] || [mode isEqual:@"after-rename"]) {
            interruption = mode;
            saveFile(begin(a), @"blue.png");
            HARNESS_FAIL(@"missed interruption: %@", mode);
        } else if ([mode isEqual:@"cold-old"] || [mode isEqual:@"cold-new"]) {
            BOOL old = [mode isEqual:@"cold-old"];
            NSUInteger count; uint64_t bytes;
            HARNESS_CHECK(SGArtistLogosUsage(&count,&bytes,nil) && count == 1 && bytes);
            HARNESS_CHECK(CGImageGetWidth(readLogo(a,YES).CGImage) == (old ? 8 : 3) && SGArtistLogoChoiceGeneration(nil) == (old ? 1 : 2));
        } else if ([mode isEqual:@"clear"]) {
            HARNESS_CHECK(SGArtistLogosRemoveAll(nil) == SGArtistLogoClearComplete);
            __block BOOL automatic = NO;
            SGArtistLogoRead(begin(a), ^(UIImage *image, NSError *error) { HARNESS_CHECK(!image && !error && NSThread.isMainThread); automatic = YES; });
            HARNESS_AWAIT(automatic);
        } else if ([mode isEqual:@"legacy"]) {
            SGArtistLogoEdit *edit = begin(a);
            HARNESS_CHECK([edit.revisionID isEqual:@"AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA"] && edit.adjustments.trim &&
                edit.adjustments.scale == 1.25 && edit.adjustments.offsetY == 8 && edit.adjustments.tint == SGArtistLogoTintWhite &&
                SGArtistLogoChoiceGeneration(nil) == 42 && readLogo(a, YES));
        } else if ([mode isEqual:@"exhausted"]) {
            NSError *error;
            HARNESS_CHECK(SGArtistLogoChoiceGeneration(nil) == UINT64_MAX && ![begin(a) remove:&error] && error &&
                SGArtistLogoChoiceGeneration(nil) == UINT64_MAX);
        }
        else HARNESS_FAIL(@"unknown mode: %@", mode);
    }
    return 0;
}
