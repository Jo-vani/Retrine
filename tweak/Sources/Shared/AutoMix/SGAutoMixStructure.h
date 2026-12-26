#import <Foundation/Foundation.h>
#import "SGAutoMixPlan.h"

@interface SGAutoMixSongMap : NSObject
+ (instancetype)read:(id)analysis;
- (SGAutoMixStructure)structureForExit:(BOOL)exit seconds:(double)seconds;
- (double)snap:(double)time minimum:(double)minimum maximum:(double)maximum;
@property (nonatomic, readonly) double duration;
@end

void SGAutoMixAskStructure(NSString *from, NSString *to);
SGAutoMixSongMap *SGAutoMixMap(NSString *uri);
