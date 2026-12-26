// Real settings actions, with only UIKit presentation and icon-changing replaced.
#import <objc/runtime.h>
#import "Core/SGPrefs.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Shared/AppIcon/AppIcon.h"
#import "Shared/ArtistBlock/ArtistBlock.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "../harness-fail.h"

static UIAlertController *shown;
static UIViewController *expectedPresenter;

static void checkAlert(NSString *title, NSString *message) {
    if (![shown.title isEqualToString:title]) HARNESS_FAIL(@"alert title: expected %@, got %@", title, shown.title);
    HARNESS_CHECK([shown.message isEqualToString:message]);
    HARNESS_CHECK(shown.preferredStyle == UIAlertControllerStyleAlert);
    HARNESS_CHECK(shown.actions.count == 1 && [shown.actions.firstObject.title isEqualToString:@"OK"] &&
                  shown.actions.firstObject.style == UIAlertActionStyleCancel);
    shown = nil;
}

static void checkInformationAlerts(void) {
    Method presentation = class_getInstanceMethod(UIViewController.class, @selector(presentViewController:animated:completion:));
    IMP originalPresentation = method_setImplementation(presentation, imp_implementationWithBlock(
        ^(UIViewController *presenter, UIViewController *controller, BOOL animated, void (^completion)(void)) {
            HARNESS_CHECK(NSThread.isMainThread && presenter == expectedPresenter && animated && !completion);
            HARNESS_CHECK([controller isKindOfClass:UIAlertController.class]);
            shown = (UIAlertController *)controller;
        }));

    UITableViewController *artists = (UITableViewController *)SGArtistBlockSettingsPage();
    expectedPresenter = artists;
    NSIndexPath *add = [NSIndexPath indexPathForRow:0 inSection:2];
    SGSetEnabled(SGKeyArtistBlock, NO);
    [artists tableView:artists.tableView didSelectRowAtIndexPath:add];
    HARNESS_CHECK(!shown && ![artists tableView:artists.tableView cellForRowAtIndexPath:add].userInteractionEnabled);
    SGSetEnabled(SGKeyArtistBlock, YES);
    [artists tableView:artists.tableView didSelectRowAtIndexPath:add];
    checkAlert(@"Nothing playing", @"Play a track by the artist first, then come back here.");

    expectedPresenter = SGTopController();
    HARNESS_CHECK(expectedPresenter != nil);
    SGLockScreenArtworkNeedsRow().action();
    checkAlert(@"Needs iOS 26", [NSString stringWithFormat:
        @"This iPhone has iOS %@. The lock screen takes moving artwork from apps from iOS 26 on, so the Canvas and Apple Music's animated covers can show there once the iPhone is updated.",
        UIDevice.currentDevice.systemVersion]);

    Method supports = class_getInstanceMethod(UIApplication.class, @selector(supportsAlternateIcons));
    IMP originalSupports = method_setImplementation(supports, imp_implementationWithBlock(^BOOL(id application) { return YES; }));
    Method change = class_getInstanceMethod(UIApplication.class, @selector(setAlternateIconName:completionHandler:));
    IMP originalChange = method_getImplementation(change);
    __block NSString *active = @"Moon_Café";
    __block BOOL refuse = NO;
    Method current = class_getInstanceMethod(UIApplication.class, @selector(alternateIconName));
    IMP originalCurrent = method_setImplementation(current, imp_implementationWithBlock(^NSString *(id application) { return active; }));
    method_setImplementation(change, imp_implementationWithBlock(^(id application, NSString *name, void (^completion)(NSError *)) {
        if (!refuse) {
            active = name;
            completion(nil);
            return;
        }
        HARNESS_CHECK([name isEqualToString:@"Fixture"]);
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
            completion([NSError errorWithDomain:@"Harness" code:1 userInfo:@{NSLocalizedDescriptionKey: @"Icon change refused"}]);
            // The product queues presentation on main before this assertion is queued.
            dispatch_async(dispatch_get_main_queue(), ^{
                checkAlert(@"The icon did not change", @"Icon change refused");
                method_setImplementation(current, originalCurrent);
                method_setImplementation(change, originalChange);
                method_setImplementation(supports, originalSupports);
                method_setImplementation(presentation, originalPresentation);
                NSLog(@"[harness] information alerts PASS");
                exit(0);
            });
        });
    }));
    // Existing iOS alternate IDs stay in their collections alongside the new art.
    NSArray<NSArray<NSString *> *> *collections = SGAppIconCollections(@[
        @"SGIcon_Retrine_Ribbon", @"Retrine_Twilight", @"Retrine_Cobalt", @"SGIcon_Finishes_Chrome",
        @"Chrome", @"Custom_My_Icon", @"Disco_Gold", @"SGIcon_Anniversary_Prism", @"Fixture"
    ]);
    HARNESS_CHECK(collections.count == 5);
    HARNESS_CHECK([SGAppIconCollectionTitle(collections.firstObject) isEqual:@"Retrine"]);
    HARNESS_CHECK(([collections.firstObject isEqual:@[@"Retrine_Cobalt", @"Retrine_Twilight", @"SGIcon_Retrine_Ribbon"]]));
    HARNESS_CHECK([collections[1].firstObject isEqual:@"Custom_My_Icon"]);
    HARNESS_CHECK(collections[2].count == 2 && collections[3].count == 2);
    HARNESS_CHECK([collections.lastObject.firstObject isEqual:@"Fixture"]);
    HARNESS_CHECK([SGAppIconLabel(@"SGIcon_Anniversary_Prism") isEqual:@"Prism"]);
    HARNESS_CHECK(![SGAppIconLabel(@"Chrome") isEqual:SGAppIconLabel(@"SGIcon_Finishes_Chrome")]);
    SGModRow *row = SGAppIconRow();
    HARNESS_CHECK(row.page != nil);
    UITableViewController *icons = (UITableViewController *)row.page();
    UISearchBar *bar = (UISearchBar *)icons.tableView.tableHeaderView;
    HARNESS_CHECK([bar isKindOfClass:UISearchBar.class]);
    [bar.delegate searchBar:bar textDidChange:@"no_such_icon"];
    HARNESS_CHECK([icons numberOfSectionsInTableView:icons.tableView] == 0 && icons.tableView.tableFooterView);
    [bar.delegate searchBar:bar textDidChange:@"  "];
    HARNESS_CHECK([icons tableView:icons.tableView numberOfRowsInSection:0] == 4 && !icons.tableView.tableFooterView);
    UITableViewController *hidden = (UITableViewController *)SGAppIconSearchPage([NSSet setWithObject:@"Fixture"]);
    UISearchBar *filtered = (UISearchBar *)hidden.tableView.tableHeaderView;
    HARNESS_CHECK([hidden tableView:hidden.tableView numberOfRowsInSection:0] == 3);
    [filtered.delegate searchBar:filtered textDidChange:@"Fixture"];
    HARNESS_CHECK([hidden numberOfSectionsInTableView:hidden.tableView] == 0);
    NSString *group = SGAppIconCollectionTitle(collections.lastObject);
    [bar.delegate searchBar:bar textDidChange:[@"FIXture_" stringByAppendingString:group]];
    HARNESS_CHECK([icons tableView:icons.tableView numberOfRowsInSection:0] == 1);
    refuse = YES;
    // Row zero must now point at Fixture instead of Default.
    [icons tableView:icons.tableView didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]];
}

void SGCheckInformationAlerts(void) {
    // A cold launch can reach the main queue before the scene attaches the presenter's window.
    if (UIApplication.sharedApplication.applicationState == UIApplicationStateActive) {
        checkInformationAlerts();
        return;
    }
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    __weak __block id observer = [center addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        [NSNotificationCenter.defaultCenter removeObserver:observer];
        checkInformationAlerts();
    }];
}
