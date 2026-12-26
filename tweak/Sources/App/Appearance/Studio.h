// Appearance as a studio (Studio.m): a live preview of the look on top, the accent as a row of swatches, the app
// icon as a gallery of the icons themselves, and the given sections below. The accent written is the stored look's
// (Redesigned/Kit/SGRAccent.h or Native/Appearance/Appearance.h), so a page opened after flipping Redesigned UI sets
// the colour the restart brings.
#import <UIKit/UIKit.h>

@class SGModSection, SGModRow;

UIViewController *SGStudioAppearancePage(NSArray<SGModSection *> *sections, NSString *note, SGModRow *wash);
