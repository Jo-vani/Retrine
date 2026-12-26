#import <UIKit/UIKit.h>
#import "SGPortCue.h"

@class SGKaraokeLine;
@interface SGPortTrace : NSObject
@property(nonatomic, readonly) NSInteger sliceEndMs;
@property(nonatomic, readonly) NSString *identity;
- (instancetype)initWithLine:(SGKaraokeLine *)line nextLead:(NSInteger)next clock:(SGPortCueClock)clock
                    estimates:(BOOL)estimates;
- (BOOL)writeFile:(NSURL *)file artwork:(CGImageRef)artwork dark:(BOOL)dark current:(BOOL (^)(void))current;
@end
