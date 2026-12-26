#import <UIKit/UIKit.h>

#define SGKeyAppBackgroundMode @"spotifyglass.background.mode"
#define SGKeyAppBackgroundRGB @"spotifyglass.background.rgb"

typedef NS_ENUM(NSInteger, SGBackgroundMode) {
    SGBackgroundDefault, SGBackgroundSolid, SGBackgroundPhoto, SGBackgroundArtwork,
    SGBackgroundScene,
};

static inline BOOL SGBackgroundValidNumber(id value, NSInteger maximum) {
    return [value isKindOfClass:NSNumber.class] && CFGetTypeID((__bridge CFTypeRef)value) != CFBooleanGetTypeID() &&
        [value doubleValue] >= 0 && [value doubleValue] <= maximum && [value doubleValue] == [value integerValue];
}

extern NSNotificationName const SGAppBackgroundChanged;
SGBackgroundMode SGBackgroundEffectiveMode(void);
SGBackgroundMode SGBackgroundSelection(void);
NSInteger SGBackgroundRGB(void);
void SGBackgroundSelect(SGBackgroundMode mode);
void SGBackgroundReload(void);
