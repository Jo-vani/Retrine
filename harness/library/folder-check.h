#import "../harness-wait.h"
#import "Redesigned/ContextMenu/PageURI.h"
#import "Shared/ArtworkManager/SGFolderCovers.h"
#import <PhotosUI/PhotosUI.h>
#import <objc/runtime.h>
#import "folder-probe.h"
#undef NSCache
#undef fstatat

static NSUInteger mainStats;
int folderStat(int directory, const char *path, struct stat *info, int flags) {
    if (NSThread.isMainThread) mainStats++;
    return fstatat(directory, path, info, flags);
}

static FolderImageCache *cache;
@implementation FolderImageCache
- (void)setObject:(UIImage *)image forKey:(id)key cost:(NSUInteger)cost {
    HARNESS_CHECK(self.totalCostLimit == 16 * 1024 * 1024 && self.countLimit == 64);
    HARNESS_CHECK(cost > 0 && cost == CGImageGetBytesPerRow(image.CGImage) * CGImageGetHeight(image.CGImage));
    cache = self;
    [super setObject:image forKey:key cost:cost];
}
@end

@interface FolderFixture : UIViewController
- (void)setRows:(NSInteger)mode;
- (id<UICollectionViewDataSource>)source:(NSInteger)mode;
@end

@interface FolderArtworkView : UIView @end
@implementation FolderArtworkView @end

static NSString *const firstFolder = @"spotify:user:alice:folder:0123456789abcdef";
static NSString *const secondFolder = @"spotify:user:bob:folder:0123456789abcdef";
static NSURL *photoURL, *replacementURL;
static UIViewController *shown;

@interface _TtC22YourLibrary_FolderImpl20FolderViewController : UIViewController
@property (nonatomic, copy) NSString *spt_pageURI;
@property (nonatomic, strong) UIViewController *sheet;
@end
@implementation _TtC22YourLibrary_FolderImpl20FolderViewController
- (void)dismissViewControllerAnimated:(BOOL)animated completion:(dispatch_block_t)completion {
    if (completion) completion();
}
- (void)open:(UIControl *)button {
    HARNESS_CHECK(SGRFolderMenuButton(_sheet) == button);
    SGFolderMenuInstall(_sheet);
}
- (void)presentViewController:(UIViewController *)controller animated:(BOOL)animated completion:(dispatch_block_t)completion {
    shown = controller;
    if (completion) completion();
}
@end

static _TtC22YourLibrary_FolderImpl20FolderViewController *presenter;
UIViewController *SGTopController(void) { return presenter; }
NSString *SGL(NSString *key, NSString *english) { return english; }
void SGPresentInformation(UIViewController *over, NSString *title, NSString *message) { HARNESS_FAIL(@"%@", message); }
NSURL *SGDataRoot(NSSearchPathDirectory directory) {
    return [NSURL fileURLWithPath:@(getenv("FOLDER_FIXTURE_ROOT")) isDirectory:YES];
}

static void chooseAction(NSString *title) {
    HARNESS_CHECK([shown isKindOfClass:UIAlertController.class]);
    for (UIAlertAction *action in ((UIAlertController *)shown).actions) {
        if (![action.title isEqual:title]) continue;
        void (^handler)(UIAlertAction *) = [action valueForKey:@"handler"];
        HARNESS_CHECK(handler != nil);
        handler(action);
        return;
    }
    HARNESS_FAIL(@"Missing action %@", title);
}

static UITableView *sheetTable(UIViewController *sheet) {
    UITableView *table = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, 360, 500)];
    sheet.view = table;
    return table;
}

@interface PendingFolderPhoto : NSItemProvider
@property (nonatomic, copy) void (^deliver)(NSURL *, NSError *);
@end
@implementation PendingFolderPhoto
- (NSItemProvider *)itemProvider { return self; }
- (NSProgress *)loadFileRepresentationForTypeIdentifier:(NSString *)type
                                      completionHandler:(void (^)(NSURL *, NSError *))completion {
    self.deliver = completion;
    return [NSProgress progressWithTotalUnitCount:1];
}
@end

static PendingFolderPhoto *startImport(UITableView *table) {
    [(UIControl *)table.tableFooterView sendActionsForControlEvents:UIControlEventTouchUpInside];
    chooseAction(@"Choose from Photos");
    PendingFolderPhoto *pending = [PendingFolderPhoto new];
    [((PHPickerViewController *)shown).delegate picker:(id)presenter didFinishPicking:@[(id)pending]];
    HARNESS_CHECK(pending.deliver);
    return pending;
}

static void checkFolderMenus(void) {
    presenter = [_TtC22YourLibrary_FolderImpl20FolderViewController new];
    for (NSInteger mode = 1; mode <= 3; mode++) {
        FolderFixture *sheet = [FolderFixture new];
        [sheet setRows:mode];
        UITableView *table = sheetTable(sheet);
        SGFolderMenuInstall(sheet);
        if (mode == 1) {
            [(UIControl *)table.tableFooterView sendActionsForControlEvents:UIControlEventTouchUpInside];
            HARNESS_CHECK([((UIAlertController *)shown).message isEqual:@"Road trips"]);
            chooseAction(@"Choose from Photos");
            HARNESS_CHECK([shown isKindOfClass:PHPickerViewController.class] && ((PHPickerViewController *)shown).delegate);
        } else HARNESS_CHECK(!table.tableFooterView);
    }
    FolderFixture *sheet = [FolderFixture new];
    UITableView *table = sheetTable(sheet);
    [sheet setRows:0];
    SGFolderMenuInstall(sheet);
    [sheet setRows:1];
    SGFolderMenuInstall(sheet);
    NSString *before = [SGFolderCovers revisionForURI:firstFolder];
    PendingFolderPhoto *oldPhoto = startImport(table);
    [(UIControl *)table.tableFooterView sendActionsForControlEvents:UIControlEventTouchUpInside];
    chooseAction(@"Choose from Files");
    HARNESS_CHECK([shown isKindOfClass:UIDocumentPickerViewController.class]);
    UIDocumentPickerViewController *picker = (id)shown;
    [picker.delegate documentPicker:picker didPickDocumentsAtURLs:@[replacementURL]];
    HarnessWhen(@"captured row receives photo", ^BOOL {
        return ![before isEqual:[SGFolderCovers revisionForURI:firstFolder]];
    }, ^{
        HARNESS_CHECK(![SGFolderCovers revisionForURI:secondFolder]);
        NSString *replacement = [SGFolderCovers revisionForURI:firstFolder];
        oldPhoto.deliver(photoURL, nil);
        HARNESS_CHECK([replacement isEqual:[SGFolderCovers revisionForURI:firstFolder]]);
        PendingFolderPhoto *removedPhoto = startImport(table);
        UIControl *button = [UIControl new];
        button.accessibilityIdentifier = SGFolderHeaderIdentifier;
        [presenter.view addSubview:button];
        presenter.spt_pageURI = firstFolder;
        presenter.sheet = [UIViewController new];
        UITableView *header = sheetTable(presenter.sheet);
        [button sendAction:@selector(open:) to:presenter forEvent:nil];
        presenter.spt_pageURI = secondFolder;
        [(UIControl *)header.tableFooterView sendActionsForControlEvents:UIControlEventTouchUpInside];
        chooseAction(@"Remove");
        HarnessWhen(@"captured header cover removed", ^BOOL { return [SGFolderCovers titles].count == 0; }, ^{
            removedPhoto.deliver(photoURL, nil);
            dispatch_async(dispatch_get_main_queue(), ^{
                HARNESS_CHECK([SGFolderCovers titles].count == 0);
                puts("PASS folder menu subjects, Files replacement and header removal supersede delayed Photos without alerts");
                printf("PASS Library checks: %s\n", SGRedesignedUI() ? "Redesigned" : "Native");
                exit(0);
            });
        });
    });
}

static BOOL folderPixel(UIView *art, NSUInteger channel);

static void replaceFolderJPEG(NSURL *source) {
    NSURL *root = [SGDataRoot(NSApplicationSupportDirectory) URLByAppendingPathComponent:@"FolderCovers"];
    NSDictionary *manifest = [NSDictionary dictionaryWithContentsOfURL:[root URLByAppendingPathComponent:@"choices.plist"] error:nil];
    NSString *file = manifest[@"choices"][firstFolder][@"file"];
    HARNESS_CHECK(file.length);
    NSURL *target = [root URLByAppendingPathComponent:file];
    NSData *jpeg = UIImageJPEGRepresentation([UIImage imageWithContentsOfFile:source.path], 1);
    HARNESS_CHECK([jpeg writeToURL:target atomically:YES]);
    HARNESS_CHECK(!chmod(target.fileSystemRepresentation, 0600));
}

static void checkFolderCell(UIWindow *window, NSInteger mode) {
    NSUInteger before = mainStats;
    Class cls = mode == 2 ? _TtC21YourLibrary_CommonKit35YourLibraryAnchorCollectionViewCell.class :
        _TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer.class;
    UICollectionViewCell *cell = [[cls alloc] initWithFrame:CGRectMake(0,0,320,80)];
    LibraryFixture *list = [[LibraryFixture alloc] initWithFrame:cell.bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
    FolderFixture *fixture = [FolderFixture new];
    id<UICollectionViewDataSource> binder = [fixture source:0];
    list.dataSource = binder;
    list.itemIndex = 2;
    list.sectionIndex = 2 - mode;
    [window addSubview:list];
    [list addSubview:cell];
    UIView *row = [[UIView alloc] initWithFrame:cell.bounds];
    row.accessibilityIdentifier = mode ? @"Components.UI.CardLibrary" : @"Folder.Row.Library";
    [cell.contentView addSubview:row];
    UIView *art = [[UIView alloc] initWithFrame:CGRectMake(0,0,64,64)];
    art.accessibilityIdentifier = mode ? @"Components.UI.CardLibrary.Artwork" : @"Artwork.Row.Library";
    [row addSubview:art];
    UIView *native = [[FolderArtworkView alloc] initWithFrame:art.bounds];
    [art addSubview:native];
    dispatch_block_t stock = ^{
        HARNESS_CHECK(art.subviews.count == 1 && native.alpha == 1);
    };
    [cell layoutSubviews];
    [cell prepareForReuse];
    [SGFolderCovers load:firstFolder done:^(UIImage *image) {
        HARNESS_CHECK(image && binder == list.dataSource);
        stock();
        [cell layoutSubviews];
        list.itemIndex = 3;
        [SGFolderCovers load:firstFolder done:^(UIImage *second) {
            stock();
            HARNESS_CHECK([secondFolder isEqual:[SGRLibraryItem folderURIIn:cell]]);
            for (int i = 0; i < 10; i++) [cell layoutSubviews];
            stock();
            list.itemIndex = 2;
            [cell layoutSubviews];
            HarnessWhen(@"custom folder thumbnail", ^BOOL { return art.subviews.count == 2; }, ^{
                for (int i = 0; i < 10; i++) [cell layoutSubviews];
                HARNESS_CHECK(mainStats == before);
                HARNESS_CHECK(binder == list.dataSource && native.alpha == 0 && [(UIImageView *)art.subviews.lastObject image]);
                if (!mode) {
                    NSString *key = [SGFolderCovers revisionForURI:firstFolder];
                    HARNESS_CHECK(mainStats > before && [cache objectForKey:key]);
                    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidReceiveMemoryWarningNotification object:nil];
                    HARNESS_CHECK(![cache objectForKey:key]);
                    puts("PASS decoded bitmap costs, cache bounds and memory warning eviction");
                }
                if (mode == 1) {
                    HARNESS_CHECK(folderPixel(art, 1));
                    replaceFolderJPEG(replacementURL);
                    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationWillEnterForegroundNotification object:nil];
                } else {
                    checkBeforeReuse = stock;
                    [cell prepareForReuse];
                    checkBeforeReuse = nil;
                }
                stock();
                [cell layoutSubviews];
                HarnessWhen(@"rebound cover", ^BOOL {
                    [cell layoutIfNeeded];
                    return art.subviews.count == 2 && (mode != 1 || folderPixel(art, 0));
                }, ^{
                    if (!mode) row.accessibilityIdentifier = @"Playlist.Row.Library";
                    else if (mode == 1) cell.hidden = YES;
                    else [cell removeFromSuperview];
                    if (mode != 2) [cell layoutSubviews];
                    stock();
                    HARNESS_CHECK(list.dataSource == binder);
                    [list removeFromSuperview];
                    if (mode == 1) {
                        replaceFolderJPEG(photoURL);
                        [SGFolderCovers load:firstFolder done:^(UIImage *restored) {
                            HARNESS_CHECK(restored && folderPixel([[UIImageView alloc] initWithImage:restored], 1));
                            HARNESS_CHECK(mainStats == before);
                            puts("PASS foreground JPEG replacement and direct external restoration without main-thread folder stats");
                            checkFolderCell(window, mode + 1);
                        }];
                    } else if (!mode) checkFolderCell(window, mode + 1);
                    else {
                        puts("PASS covered and uncovered repeated layouts and loads without main-thread folder stats");
                        puts("PASS list, grid, pinned anchor, synchronous reuse, row guard, hidden, detach and stale decode");
                        checkFolderMenus();
                    }
                });
            });
        }];
    }];
}

static NSURL *folderPhoto(NSString *name, UIColor *color) {
    NSURL *url = [SGDataRoot(NSApplicationSupportDirectory) URLByAppendingPathComponent:name];
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1;
    UIImage *image = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(80,80) format:format]
        imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
            [color setFill];
            [ctx fillRect:CGRectMake(0,0,80,80)];
        }];
    HARNESS_CHECK([UIImagePNGRepresentation(image) writeToURL:url atomically:YES]);
    return url;
}

static BOOL folderPixel(UIView *art, NSUInteger channel) {
    uint8_t pixel[4] = {};
    CGColorSpaceRef rgb = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef context = CGBitmapContextCreate(pixel, 1, 1, 8, 4, rgb, kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(rgb);
    HARNESS_CHECK(context);
    CGContextScaleCTM(context, 2, 2);
    CGContextTranslateCTM(context, -CGRectGetMidX(art.bounds), -CGRectGetMidY(art.bounds));
    [art.layer renderInContext:context];
    CGContextRelease(context);
    return pixel[channel] > 240 && pixel[3] == 255;
}

static void checkLiveFolderEdits(UIWindow *window, FolderFixture *fixture) {
    Method resolver = class_getClassMethod(SGRLibraryItem.class, @selector(folderURIIn:));
    IMP original = method_getImplementation(resolver);
    __block NSUInteger reflections = 0;
    IMP probe = imp_implementationWithBlock(^NSString *(id cls, UIView *cell) {
        reflections++;
        return ((NSString *(*)(id, SEL, UIView *))original)(cls, @selector(folderURIIn:), cell);
    });
    method_setImplementation(resolver, probe);
    NSUInteger before = mainStats;
    NSMutableArray *sources = [NSMutableArray array];
    NSMutableArray<UICollectionViewCell *> *cells = [NSMutableArray array];
    NSMutableArray<UIView *> *hosts = [NSMutableArray array];
    NSArray *modes = @[@0, @0, @0, @1, @3, @4, @0];
    for (NSUInteger i = 0; i < modes.count; i++) {
        BOOL pinned = i == 2 || i == 6, grid = i == 1 || pinned;
        NSInteger mode = [modes[i] integerValue];
        Class cls = i == 2 ? _TtC21YourLibrary_CommonKit35YourLibraryAnchorCollectionViewCell.class :
            _TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer.class;
        UICollectionViewCell *cell = [[cls alloc] initWithFrame:CGRectMake(0,0,320,80)];
        [cells addObject:cell];
        LibraryFixture *list = [[LibraryFixture alloc] initWithFrame:cell.bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
        [sources addObject:[fixture source:mode]];
        list.dataSource = sources.lastObject;
        list.itemIndex = mode == 4 ? 0 : 2;
        list.sectionIndex = mode || pinned ? 0 : grid ? 2 : 1;
        [window addSubview:list];
        [list addSubview:cell];
        UIView *row = [[UIView alloc] initWithFrame:cell.bounds];
        row.accessibilityIdentifier = grid ? @"Components.UI.CardLibrary" : @"Folder.Row.Library";
        [cell.contentView addSubview:row];
        UIView *art = [[UIView alloc] initWithFrame:CGRectMake(0,0,64,64)];
        art.accessibilityIdentifier = grid ? @"Components.UI.CardLibrary.Artwork" : @"Artwork.Row.Library";
        [row addSubview:art];
        UIView *icon = [[FolderArtworkView alloc] initWithFrame:art.bounds];
        icon.backgroundColor = UIColor.blueColor;
        [art addSubview:icon];
        if (i == 1) {
            UILabel *title = [UILabel new];
            title.text = @"Alice";
            [row addSubview:title];
        }
        [hosts addObject:art];
        NSArray *stockLayers = cell.layer.sublayers.copy;
        [cell layoutSubviews];
        HARNESS_CHECK(folderPixel(art, 2));
        if (!SGRedesignedUI()) {
            HARNESS_CHECK(!art.layer.cornerRadius && !art.clipsToBounds && [cell.layer.sublayers isEqual:stockLayers]);
            HARNESS_CHECK(!extraCell && !extraArt);
        } else if (!pinned) HARNESS_CHECK(art.layer.cornerRadius > 0);
    }
    UICollectionViewCell *gridCell = cells[1];
    UIView *gridArt = hosts[1];
    UIButton *(^gridEditor)(void) = ^UIButton *{
        [gridCell layoutSubviews];
        return (id)SGFirstView(gridCell.contentView, ^BOOL(UIView *v) {
            return [v.accessibilityIdentifier isEqual:@"Retrine.FolderPhoto"];
        });
    };
    void (^editGrid)(void) = ^{
        UIButton *editor = gridEditor();
        HARNESS_CHECK(gridArt.subviews.firstObject.alpha == 0);
        HARNESS_CHECK(editor.isAccessibilityElement);
        HARNESS_CHECK(editor.enabled);
        HARNESS_CHECK([gridCell hitTest:[editor.superview convertPoint:editor.center toView:gridCell] withEvent:nil] == editor);
        editedFolder = nil;
        [editor sendActionsForControlEvents:UIControlEventTouchUpInside];
        HARNESS_CHECK([editedFolder isEqual:firstFolder]);
    };
    BOOL (^rendered)(NSUInteger) = ^BOOL(NSUInteger channel) {
        [window layoutIfNeeded];
        for (UIView *host in hosts) {
            if (!SGRedesignedUI()) HARNESS_CHECK(!host.layer.cornerRadius && !host.clipsToBounds);
            if (!folderPixel(host, channel)) return NO;
        }
        return gridEditor() != nil;
    };
    dispatch_block_t checkEmpty = ^{
        HARNESS_CHECK([SGFolderCovers knownEmpty]);
        NSUInteger stats = mainStats;
        reflections = 0;
        [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationWillEnterForegroundNotification object:nil];
        for (UICollectionViewCell *cell in cells)
            for (int i = 0; i < 10; i++) [cell layoutSubviews];
        HARNESS_CHECK(!reflections && mainStats == stats);
    };
    checkEmpty();
    HARNESS_CHECK(mainStats == before);
    NSArray *uris = @[firstFolder, secondFolder];
    for (NSString *uri in uris)
        HARNESS_CHECK([[SGFolderEdit begin:uri] save:photoURL title:@"Alice"] == SGFolderEditCommitted);
    HarnessWhen(@"live green folder covers", ^BOOL { return rendered(1); }, ^{
        HARNESS_CHECK(reflections && ![SGFolderCovers knownEmpty]);
        editGrid();
        gridArt.hidden = YES;
        HARNESS_CHECK(!gridEditor());
        gridArt.hidden = NO;
        reflections = 0;
        for (NSString *uri in @[editedFolder, secondFolder])
            HARNESS_CHECK([[SGFolderEdit begin:uri] save:replacementURL title:@"Updated"] == SGFolderEditCommitted);
        HarnessWhen(@"live red replacements", ^BOOL { return rendered(0); }, ^{
            HARNESS_CHECK(reflections);
            editGrid();
            HARNESS_CHECK(([SGFolderCovers remove:[NSSet setWithObjects:editedFolder, secondFolder, nil] error:nil]));
            HarnessWhen(@"live blue stock icons", ^BOOL { return rendered(2); }, ^{
                checkEmpty();
                puts("PASS accessible grid photo editor routes saved cover replacement and removal");
                method_setImplementation(resolver, original);
                imp_removeBlock(probe);
                HARNESS_CHECK(sources.count == hosts.count && fixture);
                for (UIView *art in hosts) HARNESS_CHECK(art.subviews.count == 1 && art.subviews.firstObject.alpha == 1);
                printf("PASS %s live save, replace, remove pixels: pinned list, grid, pinned grid, nested, search and recent\n",
                    SGRedesignedUI() ? "Redesigned" : "Native (stock geometry)");
                for (UIView *list in window.subviews.copy) [list removeFromSuperview];
                HARNESS_CHECK([[SGFolderEdit begin:firstFolder] save:photoURL title:@"Alice"] == SGFolderEditCommitted);
                dispatch_async(dispatch_get_main_queue(), ^{ checkFolderCell(window, 0); });
            });
        });
    });
}

static void checkFolders(UIWindowScene *scene) {
    UIWindow *window = [[UIWindow alloc] initWithWindowScene:scene];
    window.traitOverrides.displayScale = 2;
    LibraryFixture *list = [[LibraryFixture alloc] initWithFrame:window.bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
    UICollectionViewCell *cell = [UICollectionViewCell new];
    [list addSubview:cell];
    FolderFixture *fixture = [FolderFixture new];
    for (NSInteger mode = 0; mode < 5; mode++) {
        __attribute__((objc_precise_lifetime)) id<UICollectionViewDataSource> source = [fixture source:mode];
        list.dataSource = source;
        list.itemIndex = mode == 4 ? 0 : 2;
        for (NSInteger section = 0; section < (mode ? 1 : 3); section++) {
            list.sectionIndex = section;
            NSString *uri = [SGRLibraryItem folderURIIn:cell];
            HARNESS_CHECK(mode == 2 ? !uri : [uri isEqual:mode == 4 ? secondFolder : firstFolder]);
        }
        list.sectionIndex = 0;
        for (NSNumber *index in @[@-1, @1, @4, @5, @6, @7]) {
            list.itemIndex = index.integerValue;
            HARNESS_CHECK(![SGRLibraryItem folderURIIn:cell]);
        }
    }
    puts("PASS root pinned/content, weak nested binder, search/recent and missing, non-folder, malformed or out-of-window items");
    photoURL = folderPhoto(@"test.png", UIColor.greenColor);
    replacementURL = folderPhoto(@"replacement.png", UIColor.redColor);
    HarnessWhen(@"empty folder store validated off main", ^BOOL { return [SGFolderCovers knownEmpty]; }, ^{
        checkLiveFolderEdits(window, fixture);
    });
}
