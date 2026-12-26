#import <UIKit/UIKit.h>

// Main thread. A cold lookup returns nil until the thumbnail loads.
extern NSNotificationName const SGFolderPhotoChanged;
UIImage *SGFolderPhoto(NSString *key);
void SGEditFolderPhoto(UIView *anchor, NSString *key, NSString *title);
