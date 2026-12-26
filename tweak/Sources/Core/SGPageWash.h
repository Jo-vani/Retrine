#pragma once
#import <UIKit/UIKit.h>

// Main thread, on layout of a known page's collection. The wash stays behind
// scrolling cells and leaves any background view supplied by Spotify alone.
// Pass the overlay header when available. Otherwise use the list's top inset.
void SGApplyPageWash(UIScrollView *list, UIView *header);
