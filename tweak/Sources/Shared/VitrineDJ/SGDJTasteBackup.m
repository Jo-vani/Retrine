#import "SGDJTasteBackup.h"
#import "SGDJTasteFile.h"
#import "SGDJLearning.h"
#import "Shared/Account/SGAccountScope.h"
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <stdatomic.h>

static NSString *title(void) { return SGL(@"settings.dj.retrine.backup", @"DJ taste backup"); }
static NSString *failed(void) { return SGL(@"settings.dj.retrine.backup_error", @"Backup paused. Check folder access and choose a folder again."); }
static atomic_ulong generation;
static NSUInteger changes;
static dispatch_block_t pending;
static dispatch_queue_t files;
static SGAccountScope *scope;

static NSDictionary *destination(void) {
    return scope ? [NSUserDefaults.standardUserDefaults dictionaryForKey:SGKeyVitrineDJTasteFiles][scope.key] : nil;
}

static void keep(NSDictionary *state) {
    NSMutableDictionary *folders = [NSMutableDictionary dictionaryWithDictionary:[NSUserDefaults.standardUserDefaults dictionaryForKey:SGKeyVitrineDJTasteFiles]];
    folders[scope.key] = state;
    [NSUserDefaults.standardUserDefaults setObject:folders forKey:SGKeyVitrineDJTasteFiles];
}

static void cancel(void) {
    ++generation;
    pending = nil;
}

static NSData *writeBackup(NSURL *selection, NSDictionary *state, NSUUID *identity, NSDictionary *memory, BOOL (^current)(void)) {
    NSData *bookmark = state[@"bookmark"];
    BOOL stale = NO;
    NSURL *folder = selection;
    if (!folder && bookmark) folder = [NSURL URLByResolvingBookmarkData:bookmark options:NSURLBookmarkResolutionWithoutUI relativeToURL:nil bookmarkDataIsStale:&stale error:nil];
    if (!folder.isFileURL || ![folder startAccessingSecurityScopedResource]) return nil;
    @try {
        if (selection || stale) bookmark = [folder bookmarkDataWithOptions:NSURLBookmarkCreationMinimalBookmark includingResourceValuesForKeys:nil relativeToURL:nil error:nil];
        return bookmark.length && current() && SGDJTasteFileWrite(folder, identity, memory, selection != nil, current) ? bookmark : nil;
    } @finally {
        [folder stopAccessingSecurityScopedResource];
    }
}

static void changed(void);

static void save(NSURL *selection, void (^done)(BOOL)) {
    NSDictionary *state = destination();
    NSUUID *identity = selection ? NSUUID.UUID : [[NSUUID alloc] initWithUUIDString:state[@"id"]];
    if (!identity || scope != SGAccountScope.current) return;
    cancel();
    NSUInteger before = changes;
    unsigned long ticket = generation;
    BOOL (^current)(void) = ^BOOL { return ticket == generation; };
    SGDJLearningSnapshot(^(NSDictionary *memory) {
        if (!current()) return;
        dispatch_async(files, ^{
            NSData *bookmark = memory && current() ? writeBackup(selection, state, identity, memory, current) : nil;
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!current() || scope != SGAccountScope.current) return;
                if (bookmark) {
                    keep(@{@"bookmark":bookmark, @"id":identity.UUIDString, @"saved":NSDate.date});
                    if (changes != before) changed();
                } else if (!selection) {
                    NSMutableDictionary *paused = [state mutableCopy];
                    paused[@"paused"] = @YES;
                    keep(paused);
                }
                if (done) done(bookmark != nil);
            });
        });
    });
}

static void changed(void) {
    changes++;
    NSDictionary *state = destination();
    if (!state || state[@"paused"] || pending || scope != SGAccountScope.current) return;
    unsigned long ticket = generation;
    pending = ^{ if (ticket == generation) save(nil, nil); };
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 20 * NSEC_PER_SEC), dispatch_get_main_queue(), pending);
}

void SGDJBackupResume(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        files = dispatch_queue_create("retrine.dj.backup", DISPATCH_QUEUE_SERIAL);
        [NSNotificationCenter.defaultCenter addObserverForName:SGDJLearningChanged object:nil queue:nil usingBlock:^(NSNotification *note) { changed(); }];
    });
    if (scope == SGAccountScope.current) return;
    cancel();
    scope = SGAccountScope.current;
    changed();
}

void SGDJBackupFlush(void) {
    if (pending) pending();
}

@interface SGDJFiles : UIDocumentPickerViewController <UIDocumentPickerDelegate>
@property (nonatomic, weak) UIViewController *owner;
@property (nonatomic, copy) dispatch_block_t reload;
@property (nonatomic) BOOL restore;
@property (nonatomic) uint64_t learning;
@end

@implementation SGDJFiles
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url || !SGDJLearningCurrent(self.learning)) return;
    if (!self.restore) {
        save(url, ^(BOOL ok) {
            self.reload();
            if (!ok && self.owner) SGPresentInformation(self.owner, title(), failed());
        });
        return;
    }
    NSString *account = scope.key;
    dispatch_async(files, ^{
        BOOL access = [url startAccessingSecurityScopedResource];
        NSDictionary *memory = access ? SGDJTasteFileRead(url, account) : nil;
        if (access) [url stopAccessingSecurityScopedResource];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!SGDJLearningCurrent(self.learning)) return;
            SGDJLearningMerge(memory, ^(BOOL restored) {
                if (!SGDJLearningCurrent(self.learning)) return;
                self.reload();
                if (self.owner) SGPresentInformation(self.owner, title(), restored ?
                    SGL(@"settings.dj.retrine.restored", @"Merged the backup with what the DJ learned here.") :
                    SGL(@"settings.dj.retrine.restore_failed", @"Could not restore. Choose a Retrine DJ backup for this Spotify account."));
            });
        });
    });
}
@end

SGModRow *SGDJBackupRow(UIViewController *owner, dispatch_block_t reload) {
    SGDJBackupResume();
    __weak UIViewController *page = owner;
    return SGStatActionRow(title(), SGL(@"settings.dj.retrine.backup_detail", @"Automatically save learned preferences and DJ listening records to iCloud Drive or Files, or merge a backup."),
        ^NSString *{
            NSDictionary *state = destination();
            if (state[@"paused"]) return failed();
            return state ? [NSDateFormatter localizedStringFromDate:state[@"saved"] dateStyle:NSDateFormatterShortStyle timeStyle:NSDateFormatterShortStyle] : SGL(@"common.off", @"Off");
        }, ^{
            uint64_t learning = SGDJLearningGeneration();
            if (!SGDJLearningCurrent(learning)) return;
            NSDictionary *state = destination();
            NSString *name = state ? SGDJTasteFileName([[NSUUID alloc] initWithUUIDString:state[@"id"]]) : nil;
            UIAlertController *menu = [UIAlertController alertControllerWithTitle:title() message:name preferredStyle:UIAlertControllerStyleAlert];
            void (^choose)(BOOL) = ^(BOOL restore) {
                if (!SGDJLearningCurrent(learning)) return;
                SGDJFiles *picker = [[SGDJFiles alloc] initForOpeningContentTypes:@[restore ? UTTypeJSON : UTTypeFolder] asCopy:NO];
                picker.owner = page;
                picker.reload = reload;
                picker.learning = learning;
                picker.restore = restore;
                picker.delegate = picker;
                SGPresentDark(picker);
                [page presentViewController:picker animated:YES completion:nil];
            };
            [menu addAction:[UIAlertAction actionWithTitle:SGL(@"settings.dj.retrine.choose_folder", @"Choose backup folder") style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { choose(NO); }]];
            [menu addAction:[UIAlertAction actionWithTitle:SGL(@"settings.dj.retrine.restore", @"Restore and merge") style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { choose(YES); }]];
            if (state) [menu addAction:[UIAlertAction actionWithTitle:SGL(@"settings.dj.retrine.stop_backup", @"Stop automatic backups") style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
                if (!SGDJLearningCurrent(learning)) return;
                cancel();
                keep(nil);
                reload();
            }]];
            [menu addAction:[UIAlertAction actionWithTitle:SGL(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
            SGPresentDark(menu);
            [page presentViewController:menu animated:YES completion:nil];
        });
}
