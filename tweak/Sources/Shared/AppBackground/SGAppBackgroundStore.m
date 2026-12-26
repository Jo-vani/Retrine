#import "SGAppBackgroundStore.h"
#import "SGAppBackgroundPhoto.h"
#import "Core/SGPrefs.h"
#import "Core/SGVisualMode.h"

NSNotificationName const SGAppBackgroundChanged = @"SGAppBackgroundChanged";
static SGBackgroundMode requested;
static NSInteger rgb;
static UIImage *lastPhoto;

SGBackgroundMode SGBackgroundSelection(void) {
    return requested == SGBackgroundPhoto && !SGBackgroundPhotoImage() ? SGBackgroundDefault : requested;
}

SGBackgroundMode SGBackgroundEffectiveMode(void) {
    SGBackgroundMode mode = SGBackgroundSelection();
    return mode == SGBackgroundDefault && SGCurrentVisualMode() ? SGBackgroundScene : mode;
}

NSInteger SGBackgroundRGB(void) {
    return rgb;
}

void SGBackgroundReload(void) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    id mode = [defaults objectForKey:SGKeyAppBackgroundMode];
    id color = [defaults objectForKey:SGKeyAppBackgroundRGB];
    SGBackgroundMode next = SGBackgroundValidNumber(mode, SGBackgroundArtwork) ? [mode integerValue] : SGBackgroundDefault;
    NSInteger nextRGB = SGBackgroundValidNumber(color, 0xFFFFFF) ? [color integerValue] : 0x283448;
    if (next == SGBackgroundPhoto) SGBackgroundLoadPhoto();
    UIImage *photo = SGBackgroundPhotoImage();
    if (requested == next && rgb == nextRGB && photo == lastPhoto) return;
    if (next != requested) SGBackgroundCancelImport();
    requested = next;
    rgb = nextRGB;
    lastPhoto = photo;
    [NSNotificationCenter.defaultCenter postNotificationName:SGAppBackgroundChanged object:nil];
}

void SGBackgroundSelect(SGBackgroundMode mode) {
    SGBackgroundCancelImport();
    SGSetInt(SGKeyAppBackgroundMode, mode);
    SGBackgroundReload();
}
