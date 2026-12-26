#pragma once
#import "Core/SGPrefs.h"
#import "SGRFocus.h"
#import "SGRRefinements.h"

static inline SGRPlayerAddStyle SGRPreferredAddStyle(void) {
    NSInteger stored = SGInt(SGRKeyPlayerAddStyle, -1);
    if (stored == -1 && SGRFocus() && !SGHidden(SGKeyStock) &&
        ![NSUserDefaults.standardUserDefaults objectForKey:SGRKeyPlayerStarAdd]) return SGRPlayerAddStyleHeart;
    return SGRPlayerAddStyleFrom(stored, SGHidden(SGRKeyPlayerStarAdd));
}
