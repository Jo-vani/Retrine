#pragma once
#import "SGRLayout.h"

// Another unit's hook installer may ask before this unit's constructor runs.
static inline NSInteger SGRLaunchLayout(void) {
    static dispatch_once_t once;
    static NSInteger layout;
    dispatch_once(&once, ^{ layout = SGRStoredLayout(); });
    return layout;
}

// Freeze the choice even for screens first opened after a settings edit.
__attribute__((constructor)) static void sgr_captureFocusLayout(void) {
    SGRLaunchLayout();
}

static inline BOOL SGRGallery(void) { return SGRLaunchLayout() == SGRLayoutGallery; }
static inline BOOL SGRFocus(void) { return SGRLayoutWithFilters(SGRLaunchLayout()); }
