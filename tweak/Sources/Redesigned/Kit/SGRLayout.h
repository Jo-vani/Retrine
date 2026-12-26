#pragma once
#import <Foundation/Foundation.h>

#define SGRKeyHomeLayout @"spotifyglass.redesign.home.layout"
enum { SGRLayoutClassic = 0, SGRLayoutShowcase, SGRLayoutFocus, SGRLayoutGallery };

static inline BOOL SGRLayoutWithFilters(NSInteger layout) {
    return layout == SGRLayoutFocus || layout == SGRLayoutGallery;
}

static inline NSInteger SGRStoredLayout(void) {
    NSInteger layout = [NSUserDefaults.standardUserDefaults integerForKey:SGRKeyHomeLayout];
    return layout >= SGRLayoutClassic && layout <= SGRLayoutGallery ? layout : SGRLayoutClassic;
}
