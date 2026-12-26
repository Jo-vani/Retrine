// The home screen icon, picked from the alternate icons the IPA carries: Retrine's, which
// scripts/pipeline.sh adds from icons/, and any other mod's. iOS keeps the choice, so the row
// reads it back from iOS rather than from the settings.
#import <UIKit/UIKit.h>

@class SGModRow;

#define SGKeyHiddenAppIcons @"spotifyglass.appicon.hidden"

// The Appearance card's row, or nil when the IPA carries no alternate icon.
SGModRow *SGAppIconRow(void);
// Search the visible gallery from Appearance, including the current icon and Default.
UIViewController *SGAppIconSearchPage(NSSet<NSString *> *hidden);

// One registered ID per design, sorted. nil is the app's own icon.
NSArray<NSString *> *SGAppIconNames(void);
// Map previously hidden IDs to the same names as the gallery before editing.
NSMutableSet<NSString *> *SGAppIconHiddenNames(void);
// Non-empty groups of alternate IDs. The first collection also hosts Default.
NSArray<NSArray<NSString *> *> *SGAppIconCollections(NSArray<NSString *> *names);
NSString *SGAppIconCollectionTitle(NSArray<NSString *> *collection);
NSString *SGAppIconLabel(NSString *name);    // "Rose Gold" for Rose_Gold, "Default" for nil
UIImage *SGAppIconImage(NSString *name);     // the icon's picture from the app's bundle, nil when there is none
NSString *SGAppIconCurrent(void);            // gallery ID for iOS's choice
void SGAppIconSet(NSString *name, void (^done)(BOOL ok));   // done on main; an alert says why when iOS refuses
