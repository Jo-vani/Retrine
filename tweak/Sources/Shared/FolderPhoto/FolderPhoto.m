#import "FolderPhoto.h"
#import "Core/SGFileHash.h"
#import "Core/SGGlass.h"
#import "Core/SGLocalize.h"
#import "Core/SGTopController.h"
#import "Shared/ArtworkManager/SGFolderCovers.h"
#import <ImageIO/ImageIO.h>
#import <PhotosUI/PhotosUI.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <objc/runtime.h>

NSNotificationName const SGFolderPhotoChanged = @"SGFolderPhotoChanged";
static const CGFloat kSide = 384;
static char kPickerDelegate;
static NSMutableDictionary<NSString *, NSObject *> *imports;

static dispatch_queue_t photoQueue(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ queue = dispatch_queue_create("retrine.folder-photo", DISPATCH_QUEUE_SERIAL); });
    return queue;
}

static NSURL *photoURL(NSString *key) {
    NSURL *root = [NSFileManager.defaultManager URLsForDirectory:NSApplicationSupportDirectory inDomains:NSUserDomainMask].firstObject;
    NSURL *folder = [root URLByAppendingPathComponent:@"RetrineFolderPhotos" isDirectory:YES];
    NSData *bytes = [key dataUsingEncoding:NSUTF8StringEncoding];
    return bytes ? [folder URLByAppendingPathComponent:[SGDataSHA256(bytes) stringByAppendingString:@".jpg"]] : nil;
}

static NSCache<NSString *, id> *cache(void) {
    static NSCache *images;
    if (!images) {
        images = [NSCache new];
        images.countLimit = 512;
        images.totalCostLimit = 16 * 1024 * 1024;
    }
    return images;
}

static void publish(NSString *key, UIImage *image, BOOL changed) {
    [cache() setObject:image ?: NSNull.null forKey:key cost:image ? kSide * kSide * 4 : 1];
    if (image || changed) [NSNotificationCenter.defaultCenter postNotificationName:SGFolderPhotoChanged object:key];
}

UIImage *SGFolderPhoto(NSString *key) {
    if (!key.length) return nil;
    id saved = [cache() objectForKey:key];
    if (saved) return saved == NSNull.null ? nil : saved;
    static NSMutableSet *loading;
    if (!loading) loading = [NSMutableSet set];
    if (![loading containsObject:key]) {
        key = [key copy];
        [loading addObject:key];
        dispatch_async(photoQueue(), ^{
            NSURL *url = photoURL(key);
            UIImage *image = url ? [[UIImage imageWithContentsOfFile:url.path] imageByPreparingForDisplay] : nil;
            dispatch_async(dispatch_get_main_queue(), ^{
                [loading removeObject:key];
                publish(key, image, NO);
            });
        });
    }
    return nil;
}

// Draw a bounded square into a fresh bitmap without the original metadata.
static UIImage *squarePhoto(NSURL *url) {
    CGImageSourceRef source = CGImageSourceCreateWithURL((__bridge CFURLRef)url, NULL);
    if (!source) return nil;
    NSDictionary *options = @{(id)kCGImageSourceCreateThumbnailFromImageAlways:@YES,
                              (id)kCGImageSourceCreateThumbnailWithTransform:@YES,
                              (id)kCGImageSourceThumbnailMaxPixelSize:@(kSide * 2)};
    CGImageRef preview = CGImageSourceCreateThumbnailAtIndex(source, 0, (__bridge CFDictionaryRef)options);
    CFRelease(source);
    if (!preview) return nil;
    UIImage *photo = [UIImage imageWithCGImage:preview];
    CGImageRelease(preview);
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1;
    format.opaque = YES;
    format.preferredRange = UIGraphicsImageRendererFormatRangeStandard;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(kSide, kSide) format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        [UIColor.blackColor setFill];
        [ctx fillRect:CGRectMake(0, 0, kSide, kSide)];
        CGFloat scale = kSide / MIN(photo.size.width, photo.size.height);
        CGFloat w = scale * photo.size.width, h = scale * photo.size.height;
        [photo drawInRect:CGRectMake((kSide - w) / 2, (kSide - h) / 2, w, h)];
    }];
}

static NSString *folderTitle(void) { return SGL(@"folderphoto.title", @"Folder photo"); }

static void failure(UIWindow *window) {
    UIViewController *host = SGTopControllerInWindow(window, nil, nil);
    if (!host || host.isBeingDismissed) return;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:folderTitle()
        message:SGL(@"folderphoto.error", @"Couldn’t update the folder photo. Please try again.") preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"folderphoto.ok", @"OK") style:UIAlertActionStyleDefault handler:nil]];
    SGPresentDark(alert);
    [host presentViewController:alert animated:YES completion:nil];
}

static void update(NSString *key, UIImage *image, UIWindow *window) {
    dispatch_async(photoQueue(), ^{
        NSURL *url = photoURL(key);
        NSFileManager *files = NSFileManager.defaultManager;
        BOOL ok = NO;
        if (image) {
            NSURL *folder = url.URLByDeletingLastPathComponent;
            NSData *data = UIImageJPEGRepresentation(image, 0.9);
            ok = folder && [files createDirectoryAtURL:folder withIntermediateDirectories:YES attributes:nil error:nil]
                && [folder setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:nil]
                && [data writeToURL:url options:NSDataWritingAtomic | NSDataWritingFileProtectionCompleteUntilFirstUserAuthentication error:nil];
        } else if (url) {
            NSError *error = nil;
            ok = [files removeItemAtURL:url error:&error] || error.code == NSFileNoSuchFileError;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (ok) publish(key, image, YES);
            else failure(window);
        });
    });
}

@interface SGFolderPhotoPicker : NSObject <PHPickerViewControllerDelegate>
@property (nonatomic, copy) NSString *key, *title;
@property (nonatomic, weak) UIWindow *window;
@end

@implementation SGFolderPhotoPicker
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    NSItemProvider *provider = results.firstObject.itemProvider;
    SGFolderEdit *edit = provider ? [SGFolderEdit begin:self.key] : nil;
    if (!imports) imports = [NSMutableDictionary dictionary];
    if (provider) imports[self.key] = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        if (!provider) return;
        [provider loadFileRepresentationForTypeIdentifier:UTTypeImage.identifier completionHandler:^(NSURL *url, NSError *error) {
            // The temporary file is valid only inside this callback.
            SGFolderEditResult result = edit ? [edit save:url title:self.title] : SGFolderEditFailed;
            UIImage *photo = !edit && url ? squarePhoto(url) : nil;
            dispatch_async(dispatch_get_main_queue(), ^{
                if (imports[self.key] != self) return;
                [imports removeObjectForKey:self.key];
                if (photo) update(self.key, photo, self.window);
                else if (result == SGFolderEditFailed) failure(self.window);
            });
        }];
    }];
}
@end

static void choose(UIViewController *host, NSString *key, NSString *title) {
    PHPickerConfiguration *config = [PHPickerConfiguration new];
    config.filter = PHPickerFilter.imagesFilter;
    config.selectionLimit = 1;
    PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:config];
    SGFolderPhotoPicker *delegate = [SGFolderPhotoPicker new];
    delegate.key = key;
    delegate.title = title;
    delegate.window = host.view.window;
    picker.delegate = delegate;
    objc_setAssociatedObject(picker, &kPickerDelegate, delegate, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SGPresentDark(picker);
    [host presentViewController:picker animated:YES completion:nil];
}

static void showEditor(UIView *anchor, NSString *key, NSString *title, BOOL current) {
    if (!anchor.window) return;
    UIViewController *host = SGTopControllerInWindow(anchor.window, nil, nil);
    if (!host || host.isBeingDismissed || [host isKindOfClass:UIAlertController.class]) return;
    NSString *notice = [key hasPrefix:@"name:"]
        ? SGL(@"folderphoto.named", @"Photos stay on this device and don’t sync with Spotify. This folder is matched by name and parent. Renaming it can hide the photo, and matching folders can share it.")
        : SGL(@"folderphoto.local", @"Only on this device. Folder photos don’t sync with Spotify.");
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:title.length ? title : folderTitle()
        message:notice preferredStyle:UIAlertControllerStyleActionSheet];
    NSString *action = current ? SGL(@"folderphoto.replace", @"Replace photo") : SGL(@"folderphoto.choose", @"Choose photo");
    __weak UIViewController *weakHost = host;
    [sheet addAction:[UIAlertAction actionWithTitle:action style:UIAlertActionStyleDefault handler:^(UIAlertAction *item) {
        choose(weakHost, key, title);
    }]];
    if (current) {
        [sheet addAction:[UIAlertAction actionWithTitle:SGL(@"folderphoto.remove", @"Remove photo") style:UIAlertActionStyleDestructive handler:^(UIAlertAction *item) {
            [imports removeObjectForKey:key];
            SGFolderEdit *edit = [SGFolderEdit begin:key];
            UIWindow *window = weakHost.view.window;
            if (!edit) update(key, nil, window);
            else dispatch_async(photoQueue(), ^{
                if ([edit remove] == SGFolderEditFailed) dispatch_async(dispatch_get_main_queue(), ^{ failure(window); });
            });
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:SGL(@"folderphoto.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = anchor;
    sheet.popoverPresentationController.sourceRect = anchor.bounds;
    SGPresentDark(sheet);
    [host presentViewController:sheet animated:YES completion:nil];
}

void SGEditFolderPhoto(UIView *anchor, NSString *key, NSString *title) {
    if (!anchor.window || !key.length) return;
    key = [key copy];
    __weak UIView *source = anchor;
    dispatch_async(photoQueue(), ^{
        BOOL current = SGValidFolderURI(key) ? [SGFolderCovers revisionForURI:key] != nil
            : [NSFileManager.defaultManager fileExistsAtPath:photoURL(key).path];
        dispatch_async(dispatch_get_main_queue(), ^{ showEditor(source, key, title, current); });
    });
}
