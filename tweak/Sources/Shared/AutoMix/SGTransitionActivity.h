#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, SGTransitionPhase) {
    SGTransitionIdle,
    SGTransitionCrossfading,
    SGTransitionMixing,
};

@interface SGTransitionActivity : NSObject
@property (nonatomic, readonly) SGTransitionPhase phase;
@property (nonatomic, copy, readonly) NSString *fromURI, *fromUID, *toURI, *toUID;
@property (nonatomic, readonly) NSUInteger generation;
@property (nonatomic, readonly) BOOL hasProgress;
@property (nonatomic, readonly) double progress;
@end

// Main thread. Progress is sampled on read; only changes of activity are announced.
FOUNDATION_EXPORT NSNotificationName const SGAutoMixActivityDidChangeNotification;
SGTransitionActivity *SGAutoMixCurrentActivity(void);
void SGAutoMixStartActivity(void);
@class SGTransitionFacts;
void SGAutoMixSetLocalActivity(SGTransitionFacts *plan, double (*progress)(void));

#if SG_DRIVER
void SGAutoMixAddActivityDiagnostics(NSMutableDictionary *activity);
#endif
