#import <UIKit/UIKit.h>

// A temporary player window cannot own the sample layer or present alerts after it closes.
@protocol SGLyricsPiPOverlay <NSObject>
@property (nonatomic, readonly) UIWindow *lyricsPiPWindow;
@end

@protocol SGLyricsPiPPinchExcluded <NSObject>
@end
