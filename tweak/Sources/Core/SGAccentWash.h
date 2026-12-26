#pragma once
#import <UIKit/UIKit.h>

// Main thread. Use over an opaque surface, below artwork and text. Nil leaves the
// original surface alone. Only the saved pick can opt in, never a sampled cover.
UIColor *SGAccentWash(CGFloat opacity);
extern NSNotificationName const SGAccentWashDidChangeNotification;

// Appearance edits the stored look, which can differ from the running one until restart.
BOOL SGAccentWashEnabled(NSInteger rgb);
#define SGAccentWashKeyPrefix @"spotifyglass.accent.wash."
NSInteger SGAccentWashRGB(BOOL redesign);
void SGSetAccentWashEnabled(NSInteger rgb, BOOL enabled);
UIColor *SGAccentWashForRGB(NSInteger rgb, CGFloat opacity);
void SGRefreshAccentWash(void);
