// The Tab bar page (Redesigned/Navbar/NavbarSettings.m) over the harness's bar, `navsettings`: its fade switch starts
// on, its preview reads the fade, and flipping the switch takes the fade off the real bar under the page at once and
// out of the preview.
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import "../harness-fail.h"
#import "../harness-wait.h"
#import "Core/SGViewTree.h"
#import "Core/SGPrefs.h"
#import "Redesigned/Navbar/Navbar.h"
#import "Redesigned/Navbar/BarTint.h"
#import "Redesigned/NowPlayingBar/NowPlayingBar.h"
#import "tint-pixel.h"
#import "Shared/Navigation/TabIcons.h"
#import "Shared/Gestures/TapActions.h"
#import "touch.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGSettingsSearch.h"
#import "../../NativeDownloads/src/UI/PixiePageNavigation.h"
#import "Shared/ShaderPort/SGPortHost.h"
#import "Shared/Lyrics/KaraokeTiming.h"

static __weak UIView *ambientHost;
void SGShaderPortImport(BOOL forBar, dispatch_block_t refreshed) { HARNESS_FAIL(@"unexpected document picker"); }
void SGRShaderElements(UIView *host, SGPortFrame *frame, SGPortRenderer *renderer) {}
BOOL SGRShaderHostVisible(UIView *host, SGShaderPortSpot spot) { return YES; }
void SGRNeedSpectrumReader(BOOL need) {}
void SGRShaderDetailReader(BOOL need, BOOL power, BOOL waveform) {}
uint64_t SGRShaderSound(uint64_t previous, float bands[SGPortBands], float spectrum[128], float wave[256], float keys[12]) { return 0; }
AVPlayerItem *SGRShaderMotionItem(void) { return nil; }
void SGPortOwnField(UIView *shader, UIView *field) {}
void SGPortCoverChanged(UIView *field) {}
NSNotificationName const SGKaraokeLinesKeptNotification = @"fixture.lines";
NSString *SGKaraokePlayingTrack(void) { return nil; }
NSArray *SGKaraokeLinesForTrack(NSString *track) { return nil; }
BOOL SGKaraokeLooking(NSString *track) { return NO; }
void SGKaraokeRequestLyrics(NSString *track) {}
NSInteger SGKaraokePositionMs(void) { return -1; }
NSInteger SGKaraokeDelayMs(void) { return 0; }
SGKaraokeTiming SGKaraokePublishedTiming(NSArray *lines) { return SGKaraokeTimingNone; }
NSInteger SGKaraokePublishedLead(NSArray *lines, NSInteger position, NSInteger *next) { return -1; }
NSString *SGKaraokeLineText(SGKaraokeLine *line) { return nil; }

static UIView<SGPortRailHost> *plateIn(UIView *root, SGPortPlates plate) {
    return (id)SGFirstView(root, ^BOOL(UIView *view) {
        return [view conformsToProtocol:@protocol(SGPortRailHost)] && [(id<SGPortRailHost>)view plate] == plate;
    });
}

void SGHarnessCheckRail(UIView *root, BOOL minimized) {
    UIView<SGPortRailHost> *glass = plateIn(root,SGPlateGlass), *front = plateIn(root,SGPlateFront);
    HARNESS_CHECK(glass && front && glass.superview == front.superview && !front.userInteractionEnabled);
    UIView *platter = front.superview;
    HARNESS_CHECK(glass.clipsToBounds && front.alpha < .25 && !glass.userInteractionEnabled);
    HARNESS_AWAIT(glass.subviews.firstObject && front.subviews.firstObject &&
        !glass.subviews.firstObject.hidden && !front.subviews.firstObject.hidden &&
        SGShaderPortFieldCoverage(glass) && SGShaderPortFieldCoverage(front));
    HARNESS_AWAIT(fabs([glass railAt:CACurrentMediaTime()].fold-minimized) < .01);
    SGPortRail state = [glass railAt:CACurrentMediaTime()];
    HARNESS_CHECK(state.rect.z > 0 && glass.layer.cornerRadius > 0 && isfinite(glass.layer.cornerRadius));
    HARNESS_CHECK(state.corners.x > 0 && isfinite(state.corners.x));
    HARNESS_CHECK(platter.subviews.lastObject == front && [platter.subviews indexOfObject:glass] < [platter.subviews indexOfObject:front]);
    UIView *glyph = SGFirstView(platter, ^BOOL(UIView *view) {
        if (![view isKindOfClass:UIImageView.class] || !((UIImageView *)view).image) return NO;
        for (UIView *v=view; v && v!=platter; v=v.superview) if (v.hidden || v.alpha < .5) return NO;
        return CGRectIntersectsRect(platter.bounds,[platter convertRect:view.bounds fromView:view]);
    });
    HARNESS_CHECK(glyph && [platter hitTest:[platter convertPoint:glyph.center fromView:glyph.superview] withEvent:nil] != front);
}

@class SGHarnessChrome;

static UISwitch *switchNamed(UIView *root, NSString *title) {
    __block UISwitch *found = nil;
    for (UITableViewCell *cell in ((UITableView *)root).visibleCells) {
        __block BOOL named = NO;
        SGForEachView(cell, ^(UIView *view) {
            if ([view isKindOfClass:UILabel.class] && [((UILabel *)view).text isEqualToString:title]) named = YES;
        });
        if (named && [cell.accessoryView isKindOfClass:UISwitch.class]) found = (UISwitch *)cell.accessoryView;
    }
    return found;
}

static UIView *previewIn(UIView *root) {
    __block UIView *found = nil;
    SGForEachView(root, ^(UIView *view) {
        if (!found && [view.accessibilityLabel isEqualToString:@"Tab bar preview"]) found = view;
    });
    return found;
}

static void expectPreview(UIView *preview, BOOL on, NSString *moment) {
    if ([preview.accessibilityValue containsString:@"Fade under the bar"] != on) HARNESS_FAIL(@"%@: the preview reads \"%@\"", moment, preview.accessibilityValue);
    printf("PASS %s: the preview reads \"%s\"\n", moment.UTF8String, preview.accessibilityValue.UTF8String);
    fflush(stdout);
}

void SGHarnessToggleEditorRow(UITableView *table, NSIndexPath *path) {
    HARNESS_CHECK(path);
    [table scrollToRowAtIndexPath:path atScrollPosition:UITableViewScrollPositionMiddle animated:NO];
    [table layoutIfNeeded];
    UITableViewCell *cell = [table cellForRowAtIndexPath:path];
    __block UIButton *check;
    SGForEachView(cell.contentView, ^(UIView *view) {
        if ([view isKindOfClass:UIButton.class]) check = (UIButton *)view;
    });
    HARNESS_CHECK(check);
    [check sendActionsForControlEvents:UIControlEventTouchUpInside];
}

static UIView *backdrop(UIView *root) {
    __block UIView *found;
    SGForEachView(root, ^(UIView *view) {
        if ([view isKindOfClass:NSClassFromString(@"SGRBarBackdrop")]) found = view;
    });
    HARNESS_CHECK(found);
    return found;
}

static void checkBackdrop(UIView *view, CGFloat alpha, CGFloat blur) {
    CAGradientLayer *gradient = (id)view.layer.sublayers.lastObject;
    HARNESS_CHECK([gradient isKindOfClass:CAGradientLayer.class]);
    HARNESS_CHECK(fabs(CGColorGetAlpha((__bridge CGColorRef)gradient.colors.lastObject) - alpha) < 0.001);
    UIVisualEffectView *effect = (id)view.subviews.firstObject;
    if (blur == 0) {
        HARNESS_CHECK(!effect);
    } else {
        HARNESS_CHECK([effect isKindOfClass:UIVisualEffectView.class]);
        CAGradientLayer *mask = (id)effect.maskView.layer;
        HARNESS_CHECK(fabs(CGColorGetAlpha((__bridge CGColorRef)mask.colors.lastObject) - blur) < 0.001);
    }
}

static UIView *redTint(UIView *root) {
    return SGFirstView(root, ^BOOL(UIView *view) {
        if (![NSStringFromClass(view.superview.class) hasSuffix:@"PlatterView"]) return NO;
        BarPixel pixel = barPixel(view);
        return pixel.r == pixel.a && !pixel.g && !pixel.b && pixel.a > 0 && pixel.a < 128;
    });
}

static UITabBar *barIn(UIView *root);
extern NSInteger sgHarnessAccentRGB;

static UIButton *tintSwatch(UITableView *table, NSString *name) {
    NSIndexPath *path = [NSIndexPath indexPathForRow:0 inSection:table.numberOfSections - 1];
    [table scrollToRowAtIndexPath:path atScrollPosition:UITableViewScrollPositionBottom animated:NO];
    [table layoutIfNeeded];
    UITableViewCell *cell = [table cellForRowAtIndexPath:path];
    UIButton *pick = (id)SGFirstView(cell.contentView, ^BOOL(UIView *view) {
        return [view isKindOfClass:UIButton.class] && [view.accessibilityLabel isEqual:name];
    });
    HARNESS_CHECK(pick.window);
    return pick;
}

static void chooseTint(UITableView *table, NSString *name) {
    UIButton *pick = tintSwatch(table, name);
    [pick sendActionsForControlEvents:UIControlEventTouchUpInside];
    HARNESS_CHECK(pick.selected);
}

static void customTint(UITableView *table, UINavigationController *nav, NSInteger initial, NSInteger next) {
    [tintSwatch(table, @"Custom") sendActionsForControlEvents:UIControlEventTouchUpInside];
    HARNESS_AWAIT(nav.presentedViewController.view.window && !nav.presentedViewController.transitionCoordinator);
    UINavigationController *sheet = (id)nav.presentedViewController;
    UIColorPickerViewController *picker = (id)sheet.topViewController;
    HARNESS_CHECK([picker isKindOfClass:UIColorPickerViewController.class]);
    CGFloat r, g, b;
    HARNESS_CHECK([picker.selectedColor getRed:&r green:&g blue:&b alpha:NULL]);
    HARNESS_CHECK(((lround(r * 255) << 16) | (lround(g * 255) << 8) | lround(b * 255)) == initial);
    if (next >= 0) picker.selectedColor = SGColorRGB(next);
    UIBarButtonItem *button = next >= 0 ? picker.navigationItem.rightBarButtonItem : picker.navigationItem.leftBarButtonItem;
    HARNESS_CHECK([UIApplication.sharedApplication sendAction:button.action to:button.target from:button forEvent:nil]);
    HARNESS_AWAIT(!nav.presentedViewController && !nav.transitionCoordinator);
}

static void checkTints(UITableView *table, UIView *preview, UIView *root, UINavigationController *nav) {
    UIView *glass;
    SGRNowPlayingCardSource(&glass);
    HARNESS_CHECK(glass.window && !redTint(root) && !redTint(preview));
    SGSetInt(SGRKeyTabTint, 0xFF0000);
    SGSetInt(SGRKeyMiniTint, 0x0000FF);
    SGSetInt(SGRKeyMiniTintMode, 2);
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center postNotificationName:SGRKeyTabTint object:nil];
    [center postNotificationName:SGRKeyMiniTintMode object:nil];
    [root layoutIfNeeded];
    [preview layoutIfNeeded];
    UIView *live = redTint(root), *sample = redTint(preview);
    HARNESS_CHECK(live && sample && !live.userInteractionEnabled && !sample.userInteractionEnabled);
    HARNESS_CHECK(CGRectEqualToRect(live.frame, live.superview.bounds) && CGRectEqualToRect(sample.frame, sample.superview.bounds));
    UIView *blue = SGFirstView(glass, ^BOOL(UIView *view) {
        if (![view isKindOfClass:UIImageView.class]) return NO;
        BarPixel pixel = barPixel(view);
        return pixel.b == pixel.a && !pixel.r && !pixel.g && pixel.a > 0 && pixel.a < 128;
    });
    HARNESS_CHECK(blue && glass.overrideUserInterfaceStyle == UIUserInterfaceStyleDark);
    CGPoint before = table.contentOffset;
    [table reloadData];
    HARNESS_CHECK([tintSwatch(table, @"Custom").accessibilityValue isEqual:@"#FF0000"]);
    chooseTint(table, @"Red");
    HARNESS_CHECK([barIn(root).tintColor isEqual:UIColor.whiteColor] && [barIn(preview).tintColor isEqual:UIColor.whiteColor]);
    customTint(table, nav, 0xFF0000, 0x2255FF);
    HARNESS_CHECK(SGInt(SGRKeyTabTint, -1) == 0x2255FF && [tintSwatch(table, @"Custom").accessibilityValue isEqual:@"#2255FF"]);
    chooseTint(table, @"Accent color");
    HARNESS_CHECK(SGInt(SGRKeyTabTint, -1) == 0x1ED760);
    HARNESS_CHECK([barIn(root).tintColor isEqual:UIColor.blackColor] && [barIn(preview).tintColor isEqual:UIColor.blackColor]);
    sgHarnessAccentRGB = 0xFF0000;
    [center postNotificationName:SGRAccentDidChangeNotification object:nil];
    [root layoutIfNeeded];
    [preview layoutIfNeeded];
    HARNESS_CHECK(redTint(root) && redTint(preview) && [barIn(root).tintColor isEqual:UIColor.whiteColor]);
    sgHarnessAccentRGB = 0x1ED760;
    [center postNotificationName:SGRAccentDidChangeNotification object:nil];
    SGRSetTabBarMinimized(YES,NO);
    SGHarnessCheckRail(root,YES);
    HARNESS_CHECK(barIn(root).overrideUserInterfaceStyle == UIUserInterfaceStyleLight);
    SGRSetTabBarMinimized(NO,NO);
    SGHarnessCheckRail(root,NO);
    chooseTint(table, @"None");
    customTint(table, nav, 0x2255FF, -1);
    HARNESS_CHECK(tintSwatch(table, @"None").selected);
    [table setContentOffset:before animated:NO];
    [table layoutIfNeeded];
    [root layoutIfNeeded];
    [preview layoutIfNeeded];
    HARNESS_CHECK(!redTint(root) && !redTint(preview) && blue.window && ambientHost.window);
    HARNESS_CHECK(![NSUserDefaults.standardUserDefaults objectForKey:SGRKeyTabTint] &&
                  !SGHidden(SGRKeyTabTintAccent) && barIn(root).overrideUserInterfaceStyle == UIUserInterfaceStyleDark);
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyTabTintCustom];
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyMiniTint];
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyMiniTintMode];
    SGPrefsChanged();
    [center postNotificationName:SGRKeyMiniTintMode object:nil];
    HARNESS_CHECK(!blue.superview && glass.window);
    puts("PASS independent glass tints, preview and reset with shader");
}

static void adjustBackdrop(UITableView *table, UIView *preview, UIView *root, UINavigationController *nav) {
    UIView *live = backdrop(root), *sample = backdrop(preview);
    CGFloat liveHeight = live.bounds.size.height, sampleHeight = sample.bounds.size.height;
    checkBackdrop(live, 0.5, 0);
    checkBackdrop(sample, 0.5, 0);
    NSIndexPath *shaderPath = [NSIndexPath indexPathForRow:5 inSection:3];
    HARNESS_CHECK([table.dataSource tableView:table cellForRowAtIndexPath:shaderPath].accessoryType == UITableViewCellAccessoryDisclosureIndicator);
    HARNESS_CHECK(!plateIn(root,SGPlateBehind));
    HARNESS_AWAIT(!nav.transitionCoordinator);
    [table.delegate tableView:table didSelectRowAtIndexPath:shaderPath];
    HARNESS_AWAIT(!nav.transitionCoordinator && nav.topViewController.view.window);
    SGModPage *picker = (id)nav.topViewController;
    HARNESS_CHECK([picker isKindOfClass:SGModPage.class] && [picker.title isEqual:@"Tab bar shader"]);
    HARNESS_AWAIT(picker.sections.lastObject.rows.count >= 6);
    SGModRow *tide = picker.sections.lastObject.rows[2];
    HARNESS_CHECK([tide.title isEqual:@"Tidal rings"]);
    tide.action();
    HARNESS_CHECK(tide.checked());
    [nav popViewControllerAnimated:NO];
    HARNESS_AWAIT(!nav.transitionCoordinator && table.window);
    [root layoutIfNeeded];
    ambientHost = plateIn(root,SGPlateBehind);
    HARNESS_CHECK(ambientHost && ambientHost.superview == live && !ambientHost.userInteractionEnabled);
    SGHarnessCheckRail(root,NO);
    SGRSetTabBarMinimized(YES,NO);
    SGHarnessCheckRail(root,YES);
    SGRSetTabBarMinimized(NO,NO);
    SGHarnessCheckRail(root,NO);
    checkTints(table, preview, root, nav);
    NSArray *keys = @[SGRKeyNavbarBlur, SGRKeyNavbarStrength, SGRKeyNavbarRange];
    NSArray *bad = @[@999, @(-10), @"bad"], *bounded = @[@100, @0, @88], *changes = @[@42, @70, @60];
    for (NSInteger i = 0; i < 3; i++) {
        [NSUserDefaults.standardUserDefaults setObject:bad[i] forKey:keys[i]];
        NSIndexPath *path = [NSIndexPath indexPathForRow:i + 1 inSection:3];
        UITableViewCell *cell = [table.dataSource tableView:table cellForRowAtIndexPath:path];
        __block UISlider *slider;
        SGForEachView(cell, ^(UIView *v) {
            if ([v isKindOfClass:UISlider.class]) slider = (id)v;
        });
        HARNESS_CHECK(slider && slider.value == [bounded[i] floatValue]);
        slider.value = [changes[i] floatValue];
        [slider sendActionsForControlEvents:UIControlEventValueChanged];
    }
    [root layoutIfNeeded];
    [preview layoutIfNeeded];
    HARNESS_CHECK(ambientHost && CGRectEqualToRect(ambientHost.frame, live.bounds));
    HARNESS_CHECK([live.subviews.firstObject isKindOfClass:UIVisualEffectView.class]);
    SGSetEnabled(SGRKeyNavbarFade, NO);
    SGRRefreshBarFade();
    [root layoutIfNeeded];
    HARNESS_CHECK(ambientHost && live.subviews.count == 1 && live.layer.sublayers.firstObject.hidden);
    SGSetEnabled(SGRKeyNavbarFade, YES);
    SGRRefreshBarFade();
    picker.sections.lastObject.rows.firstObject.action();
    [root layoutIfNeeded];
    HARNESS_CHECK(!ambientHost.superview && !plateIn(root,SGPlateGlass) && !plateIn(root,SGPlateFront));
    checkBackdrop(live, 0.7, 0.42);
    checkBackdrop(sample, 0.7, 0.42);
    HARNESS_CHECK(liveHeight - live.bounds.size.height == 28 && sampleHeight - sample.bounds.size.height == 28);
    [table.delegate tableView:table didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:4 inSection:3]];
    [root layoutIfNeeded];
    [preview layoutIfNeeded];
    checkBackdrop(live, 0.5, 0);
    checkBackdrop(sample, 0.5, 0);
    HARNESS_CHECK(live.bounds.size.height == liveHeight && sample.bounds.size.height == sampleHeight);
}

static __weak UITableViewCell *layoutFocus;

void UIAccessibilityPostNotification(UIAccessibilityNotifications notification, id argument) {
    static void (*post)(UIAccessibilityNotifications, id);
    if (!post) post = (void (*)(UIAccessibilityNotifications, id))dlsym(RTLD_NEXT, "UIAccessibilityPostNotification");
    if (notification == UIAccessibilityLayoutChangedNotification && [argument isKindOfClass:UITableViewCell.class])
        layoutFocus = argument;
    post(notification, argument);
}

static void checkNavbarSearch(UIViewController *owner) {
    HARNESS_CHECK(SGAccessibilityTextSize());
    SGSearchForgetRecents();
    SGModRow *link = SGSearchIdentified(SGPageRow(@"Tab bar & mini player", ^{ return SGRNavbarSettingsPage(); }), @"page.tabbar.redesigned");
    SGModPage *root = [[SGModPage alloc] initWithTitle:@"Settings" intro:nil sections:@[SGSection(nil, @[link])] footer:nil];
    root.searchable = YES;
    UINavigationController *nav = SAPFallbackPageStack(root);
    nav.modalPresentationStyle = UIModalPresentationOverFullScreen;
    [owner presentViewController:nav animated:NO completion:nil];
    HARNESS_AWAIT(root.view.window && !nav.transitionCoordinator);
    SGSettingsResults *search = SGSettingsSearchField(root);
    for (NSInteger section = 1; section >= 0; section--) {
        search.active = YES;
        if (section == 1) {
            search.field.text = @"Start page";
            [search.field sendActionsForControlEvents:UIControlEventEditingChanged];
        }
        UITableView *results = search.tableView;
        HARNESS_AWAIT([results numberOfRowsInSection:section] > 0);
        layoutFocus = nil;
        [results.delegate tableView:results didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:section]];
        HARNESS_AWAIT(nav.topViewController != root && !nav.transitionCoordinator && layoutFocus.window);
        SGModPage *editor = (id)nav.topViewController;
        HARNESS_CHECK([editor.tableView.visibleCells containsObject:layoutFocus]);
        HARNESS_CHECK([((UIListContentConfiguration *)layoutFocus.contentConfiguration).text isEqual:@"Start page"]);
        UIButton *menu = (id)SGEndWithoutInfo(layoutFocus.accessoryView);
        HARNESS_CHECK([menu isKindOfClass:UIButton.class] && menu.showsMenuAsPrimaryAction && menu.menu.children.count > 1);
        if (section == 1) {
            HARNESS_CHECK(([SGSearchRecents().firstObject isEqual:@[@"page.tabbar.redesigned", @"page.startpage"]]));
            [nav popViewControllerAnimated:NO];
            HARNESS_AWAIT(root.view.window && !nav.transitionCoordinator);
        }
    }
    SGModPage *page = (id)nav.topViewController;
    UITableView *table = page.tableView;
    NSIndexPath *fade = [NSIndexPath indexPathForRow:0 inSection:3];
    [table scrollToRowAtIndexPath:fade atScrollPosition:UITableViewScrollPositionMiddle animated:NO];
    [table layoutIfNeeded];
    UIListContentConfiguration *before = (id)[table cellForRowAtIndexPath:fade].contentConfiguration;
    HARNESS_CHECK([before.text isEqual:@"Fade under the bar"] && before.secondaryText.length);
    NSString *subtitle = before.secondaryText;
    [page tick];
    UIListContentConfiguration *after = (id)[table cellForRowAtIndexPath:fade].contentConfiguration;
    HARNESS_CHECK([after.secondaryText isEqual:subtitle]);
    SGSearchForgetRecents();
    puts("PASS navbar search, recent and accessible fade");
    exit(0);
}

void SGHarnessRunNavbarPage(SGHarnessChrome *chrome, void (^barChecked)(BOOL on)) {
    UIViewController *owner = (UIViewController *)chrome;
    // What Navbar.x records off Spotify's bar, which the harness does not compile: the mock's tabs.
    SGRSetNavbarStock(@[@"Home", @"Search", @"Your Library", @"Create"]);
    SGRSetNavbarLayout(@[]);
    SGRSetNavbarSplit(@[]);
    SGSetEnabled(SGRKeyNavbar, YES);
    SGSetEnabled(SGRKeyNavbarHideLabels, NO);
    if ([NSProcessInfo.processInfo.arguments containsObject:@"search-rows"]) {
        checkNavbarSearch(owner);
        return;
    }
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:SGRNavbarSettingsPage()];
    nav.modalPresentationStyle = UIModalPresentationOverFullScreen;
    [owner presentViewController:nav animated:NO completion:nil];
    [nav.view layoutIfNeeded];
    UITableView *table = ((UITableViewController *)nav.topViewController).tableView;
    HARNESS_AWAIT(switchNamed(table, @"Fade under the bar") && previewIn(table.tableHeaderView).window);
    adjustBackdrop(table, previewIn(table.tableHeaderView), owner.view, nav);
    UISwitch *toggle = switchNamed(table, @"Fade under the bar");
    UIView *preview = previewIn(table.tableHeaderView);
    if (!toggle || !toggle.on || !preview) HARNESS_FAIL(@"the fade switch %@, the preview %@", toggle ? (toggle.on ? @"on" : @"off") : @"missing", preview);
    expectPreview(preview, YES, @"switch on");
    barChecked(YES);
    toggle.on = NO;
    [toggle sendActionsForControlEvents:UIControlEventValueChanged];
    if (SGEnabled(SGRKeyNavbarFade)) HARNESS_FAIL(@"the switch did not store %@", SGRKeyNavbarFade);
    [owner.view layoutIfNeeded];
    barChecked(NO);
    expectPreview(preview, NO, @"switch off");
    UIView *labels = [table cellForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:1]].contentView.subviews.firstObject;
    UIControl *iconsOnly = ((UIStackView *)labels).arrangedSubviews.lastObject;
    HARNESS_CHECK(iconsOnly);
    [iconsOnly sendActionsForControlEvents:UIControlEventTouchUpInside];
    HARNESS_CHECK(SGEnabled(SGRKeyNavbarHideLabels));
    UISwitch *custom = (UISwitch *)[table cellForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]].accessoryView;
    HARNESS_CHECK(custom);
    custom.on = NO;
    [custom sendActionsForControlEvents:UIControlEventValueChanged];
    HARNESS_CHECK(!SGEnabled(SGRKeyNavbar));
    custom.on = YES;
    [custom sendActionsForControlEvents:UIControlEventValueChanged];
    NSIndexPath *homePath = nil;
    for (NSInteger section = 0; section < table.numberOfSections; section++) {
        for (NSInteger row = 0; row < [table numberOfRowsInSection:section]; row++) {
            NSIndexPath *path = [NSIndexPath indexPathForRow:row inSection:section];
            UITableViewCell *cell = [table.dataSource tableView:table cellForRowAtIndexPath:path];
            if ([((UIListContentConfiguration *)cell.contentConfiguration).text isEqual:@"Home"]) homePath = path;
        }
    }
    SGHarnessToggleEditorRow(table, homePath);
    HARNESS_CHECK([SGRNavbarLayout().firstObject[SGRNavbarHidden] boolValue]);
    printf("PASS all navsettings\n");
    fflush(stdout);
    exit(0);
}

#pragma mark - Apple symbols (`symbols`)

// main.m: the tab of the mod's own on the bar after Spotify's, and the SF Symbol picked for it.
extern NSString *const SGHarnessOwnTabTitle;
NSString *SGHarnessOwnTabSymbol(void);

static NSArray<NSString *> *spotifyTabs(void) {
    return @[@"Home", @"Search", @"Your Library", @"Create"];
}

static NSData *png(UIImage *image) {
    return image ? UIImagePNGRepresentation(image) : NSData.data;
}

// The first bar with tabs under `root`: the glass bar over Spotify's, or the preview's main bar.
static UITabBar *barIn(UIView *root) {
    __block UITabBar *found = nil;
    SGForEachView(root, ^(UIView *view) {
        if (!found && [view isKindOfClass:UITabBar.class] && !view.hidden && ((UITabBar *)view).items.count) found = (UITabBar *)view;
    });
    return found;
}

// Each tab's picture by its name: a bar's glyphs, or its selected ones.
static NSDictionary<NSString *, NSData *> *barGlyphs(UITabBar *bar, BOOL selected) {
    NSMutableDictionary<NSString *, NSData *> *glyphs = [NSMutableDictionary dictionary];
    for (UITabBarItem *item in bar.items) if (item.title) glyphs[item.title] = png(selected ? item.selectedImage : item.image);
    return glyphs;
}

// The glyphs of the page's list as it shows them, from the rows on screen.
static NSDictionary<NSString *, NSData *> *listGlyphs(UITableView *table) {
    NSMutableDictionary<NSString *, NSData *> *glyphs = [NSMutableDictionary dictionary];
    NSArray<NSString *> *titles = [spotifyTabs() arrayByAddingObject:SGHarnessOwnTabTitle];
    for (UITableViewCell *cell in table.visibleCells) {
        UIListContentConfiguration *content = (UIListContentConfiguration *)cell.contentConfiguration;
        if (![content isKindOfClass:UIListContentConfiguration.class] || ![titles containsObject:content.text]) continue;
        glyphs[content.text] = png(content.image);
    }
    return glyphs;
}

// Off, Spotify's tabs show the mock's glyphs, the same ring for each one not selected, and as they were before the
// switch went on; on, each of Spotify's tabs has a symbol of its own, none of them its glyph from before. The tab of
// the mod's own keeps its picture throughout.
static void expectGlyphs(NSString *moment, NSString *where, NSDictionary<NSString *, NSData *> *glyphs, BOOL on, NSDictionary<NSString *, NSData *> *off) {
    NSArray<NSString *> *spotify = spotifyTabs();
    for (NSString *title in [spotify arrayByAddingObject:SGHarnessOwnTabTitle]) {
        if (!glyphs[title].length) HARNESS_FAIL(@"%@: the %@ has no glyph for %@", moment, where, title);
    }
    if (off && ![glyphs[SGHarnessOwnTabTitle] isEqual:off[SGHarnessOwnTabTitle]]) HARNESS_FAIL(@"%@: the %@ changed the icon of the tab of the mod's own", moment, where);
    if (on) {
        NSSet *distinct = [NSSet setWithArray:[glyphs objectsForKeys:spotify notFoundMarker:(id)NSNull.null]];
        if (distinct.count != spotify.count) HARNESS_FAIL(@"%@: the %@ gives %lu pictures to Spotify's %lu tabs", moment, where, (unsigned long)distinct.count, (unsigned long)spotify.count);
        for (NSString *title in spotify) if ([glyphs[title] isEqual:off[title]]) HARNESS_FAIL(@"%@: the %@ still has Spotify's glyph for %@", moment, where, title);
    } else {
        if (![glyphs[@"Search"] isEqual:glyphs[@"Your Library"]] || ![glyphs[@"Search"] isEqual:glyphs[@"Create"]]) HARNESS_FAIL(@"%@: the %@ does not show Spotify's glyphs", moment, where);
        for (NSString *title in spotify) if (off && ![glyphs[title] isEqual:off[title]]) HARNESS_FAIL(@"%@: the %@ did not get Spotify's glyph back for %@", moment, where, title);
    }
    printf("PASS %s: the %s\n", moment.UTF8String, where.UTF8String);
    fflush(stdout);
}

// What Navbar.x's SGRRefreshTabBar does, which stubs.m's does not: the bar it composed lays out again.
static void layOutBar(UIView *root) {
    SGForEachView(root, ^(UIView *view) {
        if ([view isKindOfClass:NSClassFromString(@"_TtC23NavigationUI_TabBarImpl10TabBarView")]) [view setNeedsLayout];
    });
    [root layoutIfNeeded];
}

// stubs.m's SGRRefreshTabBar: how often it was called, and whether once off the main thread.
extern NSUInteger sgHarnessTabBarRefreshes;
extern BOOL sgHarnessTabBarRefreshedOffMain;

// Spotify's list of tabs read twice at once off the main thread, as Navbar.x's hook hands it on (SGRSetNavbarStockURIs):
// nothing lays the bar out off the main thread, and on it the pages are kept and the bar laid out once. The scenario runs
// in a block on the main queue, which runs nothing else until it returns, so `then` comes on the main queue after
// whatever both reads put there.
static void readListOffMain(NSDictionary<NSString *, NSString *> *uris, NSString *moment, dispatch_block_t then) {
    sgHarnessTabBarRefreshes = 0;
    sgHarnessTabBarRefreshedOffMain = NO;
    dispatch_group_t reads = dispatch_group_create();
    for (int read = 0; read < 2; read++) {
        dispatch_group_async(reads, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ SGRSetNavbarStockURIs(uris); });
    }
    dispatch_group_wait(reads, DISPATCH_TIME_FOREVER);
    if (sgHarnessTabBarRefreshedOffMain) HARNESS_FAIL(@"%@: the list read off the main thread laid the bar out off it", moment);
    dispatch_async(dispatch_get_main_queue(), ^{
        if (sgHarnessTabBarRefreshes != 1) HARNESS_FAIL(@"%@: the list read twice off the main thread laid the bar out %lu times, not once", moment, (unsigned long)sgHarnessTabBarRefreshes);
        if (![SGRNavbarStockURIs() isEqualToDictionary:uris]) HARNESS_FAIL(@"%@: the pages kept are %@", moment, SGRNavbarStockURIs());
        then();
    });
}

// The glyph UIKit shows for the tab named `title` on `bar`: the image view in the tab's button, outside the copy UIKit
// draws lit under the selection's bubble.
static UIImageView *shownGlyph(UITabBar *bar, NSString *title) {
    __block UIImageView *found = nil;
    SGForEachView(bar, ^(UIView *view) {
        if (found || ![view isKindOfClass:UIControl.class]) return;
        for (UIView *up = view.superview; up && up != bar; up = up.superview) {
            if ([NSStringFromClass(up.class) containsString:@"SelectedContent"]) return;
        }
        __block BOOL named = NO;
        __block UIImageView *glyph = nil;
        SGForEachView(view, ^(UIView *sub) {
            if ([sub isKindOfClass:UILabel.class] && [((UILabel *)sub).text isEqualToString:title]) named = YES;
            if (!glyph && [sub isKindOfClass:UIImageView.class] && !sub.hidden && ((UIImageView *)sub).image) glyph = (UIImageView *)sub;
        });
        if (named) found = glyph;
    });
    return found;
}

// The tab of the mod's own wears an SF Symbol: on the bar and the preview UIKit is handed the symbol itself, heart and
// heart.fill selected, and shows it at the size a plain UITabBar shows a tab given that symbol.
static void expectOwnSymbol(NSString *moment, UITabBar *bar, UITabBar *preview) {
    NSData *plain = png([UIImage systemImageNamed:@"heart"]), *filled = png([UIImage systemImageNamed:@"heart.fill"]);
    for (UITabBar *each in @[bar, preview]) {
        NSString *where = each == bar ? @"bar" : @"preview";
        UITabBarItem *own = nil;
        for (UITabBarItem *item in each.items) if ([item.title isEqualToString:SGHarnessOwnTabTitle]) own = item;
        if (!own.image.isSymbolImage || !own.selectedImage.isSymbolImage) HARNESS_FAIL(@"%@: the %@ gives the tab of the mod's own a drawing, not its symbol: %@ / %@", moment, where, own.image, own.selectedImage);
        if (![png(own.image) isEqual:plain]) HARNESS_FAIL(@"%@: the %@'s tab of the mod's own is not heart", moment, where);
        if (![png(own.selectedImage) isEqual:filled]) HARNESS_FAIL(@"%@: the %@'s tab of the mod's own is not heart.fill when selected", moment, where);
    }
    UITabBar *stock = [[UITabBar alloc] initWithFrame:bar.frame];
    stock.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    NSMutableArray<UITabBarItem *> *items = [NSMutableArray array];
    for (UITabBarItem *item in bar.items) {
        BOOL own = [item.title isEqualToString:SGHarnessOwnTabTitle];
        [items addObject:[[UITabBarItem alloc] initWithTitle:item.title image:own ? [UIImage systemImageNamed:@"heart"] : item.image tag:items.count]];
    }
    stock.items = items;
    stock.alpha = 0;
    [bar.superview addSubview:stock];
    [stock layoutIfNeeded];
    UIImageView *shown = shownGlyph(bar, SGHarnessOwnTabTitle), *expected = shownGlyph(stock, SGHarnessOwnTabTitle);
    [stock removeFromSuperview];
    if (!shown || !expected) HARNESS_FAIL(@"%@: no glyph shown for the tab of the mod's own (%@) or on the plain bar (%@)", moment, shown, expected);
    if (!CGSizeEqualToSize(shown.bounds.size, expected.bounds.size)) HARNESS_FAIL(@"%@: the tab of the mod's own shows its symbol at %@, a plain UITabBar at %@", moment, NSStringFromCGSize(shown.bounds.size), NSStringFromCGSize(expected.bounds.size));
    printf("PASS %s: the tab of the mod's own is heart, heart.fill selected, at %s as on a plain UITabBar\n", moment.UTF8String, NSStringFromCGSize(shown.bounds.size).UTF8String);
    fflush(stdout);
}

// stubs.m's SGOpenModSettings: how often a hold opened Mod Settings.
extern NSUInteger sgHarnessModSettingsOpens;
extern NSString *sgHarnessHeldPlace;

// `symbols hold`: Apple symbols on, the names hidden (main.m) and the tab of the mod's own wearing house, as Home does,
// drawn as the Music house for Home and the SF Symbol for the custom tab. A finger held on the tab of the mod's own, the bar's last, opens nothing; held on Home,
// its first, Mod Settings once.
void SGHarnessOrganizerHold(UITabBar *bar, NSUInteger customIndex, NSUInteger homeIndex) {
    [bar.window layoutIfNeeded];
    // The tabs' buttons in reading order, outside the copy UIKit draws lit under the selection's bubble.
    NSMutableArray<UIView *> *buttons = [NSMutableArray array];
    SGForEachView(bar, ^(UIView *view) {
        if (![view isKindOfClass:UIControl.class] || view == bar) return;
        for (UIView *up = view.superview; up && up != bar; up = up.superview) {
            if ([NSStringFromClass(up.class) containsString:@"SelectedContent"]) return;
        }
        [buttons addObject:view];
    });
    [buttons sortUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        NSComparisonResult order = [@([a convertPoint:CGPointZero toView:nil].x) compare:@([b convertPoint:CGPointZero toView:nil].x)];
        return bar.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft ? -order : order;
    }];
    if (buttons.count != bar.items.count) HARNESS_FAIL(@"symbols hold: %lu buttons for %lu tabs", (unsigned long)buttons.count, (unsigned long)bar.items.count);
    UIWindow *window = bar.window;
    CGPoint (^middle)(UIView *) = ^CGPoint(UIView *button) {
        return [button convertPoint:CGPointMake(CGRectGetMidX(button.bounds), CGRectGetMidY(button.bounds)) toView:nil];
    };
    sgHarnessModSettingsOpens = 0;
    if ([NSProcessInfo.processInfo.arguments containsObject:@"organizer"]) {
        NSInteger prior = SGTapPickedOf(@"custom", SGTapHold);
        SGSetTapAction(@"custom", SGTapHold, SGTapQueue);
        HARNESS_AWAIT(SGTapActionOf(@"custom", SGTapHold) == SGTapQueue);
        CGPoint p = middle(buttons[customIndex]);
        UITouch *touch = SGHarnessTouchDown(window, p);
        HARNESS_AWAIT(sgHarnessHeldPlace || sgHarnessModSettingsOpens);
        SGHarnessTouchUp(touch, p);
        SGSetTapAction(@"custom", SGTapHold, prior);
        HARNESS_CHECK([sgHarnessHeldPlace isEqual:@"custom"] && sgHarnessModSettingsOpens == 0);
        HarnessWhen(@"release of duplicate tab", ^BOOL { return ![[bar valueForKey:@"holding"] boolValue]; }, ^{
            sgHarnessHeldPlace = nil;
            CGPoint home = middle(buttons[homeIndex]);
            UITouch *press = SGHarnessTouchDown(window, home);
            HARNESS_AWAIT(sgHarnessModSettingsOpens || sgHarnessHeldPlace);
            SGHarnessTouchUp(press, home);
            HARNESS_CHECK(!sgHarnessHeldPlace && sgHarnessModSettingsOpens == 1);
            puts("PASS hold on Home only");
            exit(0);
        });
        return;
    }
    SGHarnessHold(window, middle(buttons[customIndex]), 0.8);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (sgHarnessModSettingsOpens != 0) HARNESS_FAIL(@"symbols hold: a hold on the tab of the mod's own opened Mod Settings");
        SGHarnessHold(window, middle(buttons[homeIndex]), 0.8);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            if (sgHarnessModSettingsOpens != 1) HARNESS_FAIL(@"symbols hold: a hold on Home opened Mod Settings %lu times, not once", (unsigned long)sgHarnessModSettingsOpens);
            printf("PASS hold on Home only\n");
            fflush(stdout);
            exit(0);
        });
    });
}

static void holdForScreenshot(void) {
    printf("READY\n");
    fflush(stdout);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(8 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ exit(0); });
}

// `symbols`: the Tab bar page over the bar, with a tab of the mod's own on it. Apple symbols starts off, so the bar, the
// preview and the list show Spotify's glyphs; switched on from the page they show symbols at once, and switched off
// Spotify's glyphs again, the custom tab keeping its icon throughout. Home keeps the Music house when selected
// and Search keeps its magnifyingglass.
// `symbols show` holds the bar with the switch off (`on`: on), `symbols page` the page over it, switched on from the
// page with `on` and scrolled to the tabs with `list`, for a screenshot. Not `off`: that word switches the fade off.
void SGHarnessRunSymbols(SGHarnessChrome *chrome) {
    UIViewController *owner = (UIViewController *)chrome;
    NSArray<NSString *> *args = NSProcessInfo.processInfo.arguments;
    // What Navbar.x records off Spotify's bar and its list of tabs, which the harness does not compile: the mock's tabs
    // and the pages 9.1.90's list names for them. The list names the mod's own tab's name too, as it would a tab of
    // Spotify's the user's tab is named after, so only being the mod's own keeps its icon.
    SGRSetNavbarStock(spotifyTabs());
    NSDictionary<NSString *, NSString *> *stockURIs = @{@"Home": @"spotify:home", @"Search": @"spotify:find", @"Your Library": @"spotify:collection",
                                                        @"Create": @"spotify:internal:playlist-creation-container", SGHarnessOwnTabTitle: @"spotify:collection:tracks"};
    SGRSetNavbarStockURIs(@{});
    NSMutableArray<NSDictionary *> *layout = [NSMutableArray array];
    for (NSString *title in spotifyTabs()) [layout addObject:@{SGRNavbarID: title, SGRNavbarTitle: title}];
    [layout addObject:@{SGRNavbarID: @"own", SGRNavbarTitle: SGHarnessOwnTabTitle, SGRNavbarURI: @"spotify:collection:tracks",
                        SGRNavbarIcon: SGHarnessOwnTabSymbol(), SGRNavbarIconSet: SGTabIconSetSymbols}];
    SGRSetNavbarLayout(layout);
    SGRSetNavbarSplit(@[]);
    SGSetEnabled(SGRKeyNavbar, YES);
    if ([args containsObject:@"hold"]) {
        SGSetEnabled(SGRKeyNavbarSymbols, YES);
        layOutBar(owner.view);
        UITabBar *bar = barIn(owner.view);
        HARNESS_CHECK(bar && bar.items.count == spotifyTabs().count + 1);
        for (UITabBarItem *item in bar.items) if (item.title) HARNESS_FAIL(@"symbols hold: the bar names %@", item.title);
        HARNESS_CHECK(bar.items.firstObject.image && bar.items.lastObject.image);
        HARNESS_CHECK(![png(bar.items.firstObject.image) isEqual:png(bar.items.lastObject.image)]);
        NSArray *names = [bar.items valueForKey:@"accessibilityLabel"];
        NSUInteger custom = [names indexOfObject:SGHarnessOwnTabTitle], home = [names indexOfObject:@"Home"];
        HARNESS_CHECK(custom != NSNotFound && home != NSNotFound);
        SGHarnessOrganizerHold(bar, custom, home);
        return;
    }
    BOOL on = [args containsObject:@"on"];
    if ([args containsObject:@"show"]) {
        SGSetEnabled(SGRKeyNavbarSymbols, on);
        layOutBar(owner.view);
        holdForScreenshot();
        return;
    }
    if (SGFlag(SGRKeyNavbarSymbols, NO)) HARNESS_FAIL(@"Apple symbols is on before it was switched on");
    layOutBar(owner.view);

    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:SGRNavbarSettingsPage()];
    nav.modalPresentationStyle = UIModalPresentationOverFullScreen;
    [owner presentViewController:nav animated:NO completion:nil];
    [nav.view layoutIfNeeded];
    [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.5]];
    UITableView *table = ((UITableViewController *)nav.topViewController).tableView;
    UISwitch *toggle = switchNamed(table, @"Apple symbols");
    UITabBar *preview = barIn(previewIn(table.tableHeaderView));
    if (!toggle || toggle.on || !preview) HARNESS_FAIL(@"the Apple symbols switch %@, the preview's bar %@", toggle ? (toggle.on ? @"on" : @"off") : @"missing", preview);
    void (^flip)(BOOL) = ^(BOOL value) {
        toggle.on = value;
        [toggle sendActionsForControlEvents:UIControlEventValueChanged];
        if (SGFlag(SGRKeyNavbarSymbols, NO) != value) HARNESS_FAIL(@"the switch did not store %@", SGRKeyNavbarSymbols);
        layOutBar(owner.view);
        [table layoutIfNeeded];
    };
    // The tabs' rows, all on screen together, so the list is read as it shows them and not as rows made anew.
    NSIndexPath *first = nil;
    for (NSInteger section = 0; section < table.numberOfSections && !first; section++) {
        for (NSInteger row = 0; row < [table numberOfRowsInSection:section] && !first; row++) {
            NSIndexPath *path = [NSIndexPath indexPathForRow:row inSection:section];
            UIListContentConfiguration *content = (UIListContentConfiguration *)[table.dataSource tableView:table cellForRowAtIndexPath:path].contentConfiguration;
            if ([content isKindOfClass:UIListContentConfiguration.class] && [content.text isEqual:@"Home"]) first = path;
        }
    }
    HARNESS_CHECK(first);
    if ([args containsObject:@"page"]) {
        if (on) flip(YES);
        if ([args containsObject:@"list"]) [table scrollToRowAtIndexPath:first atScrollPosition:UITableViewScrollPositionTop animated:NO];
        holdForScreenshot();
        return;
    }
    [table scrollToRowAtIndexPath:first atScrollPosition:UITableViewScrollPositionTop animated:NO];
    [table layoutIfNeeded];

    UITabBar *bar = barIn(owner.view);
    HARNESS_CHECK(bar);
    NSDictionary *barOff = barGlyphs(bar, NO), *previewOff = barGlyphs(preview, NO), *listOff = listGlyphs(table);
    expectGlyphs(@"switch off", @"bar", barOff, NO, nil);
    expectGlyphs(@"switch off", @"preview", previewOff, NO, nil);
    expectGlyphs(@"switch off", @"list", listOff, NO, nil);
    expectOwnSymbol(@"switch off", bar, preview);

    flip(YES);
    expectGlyphs(@"switch on", @"bar", barGlyphs(bar, NO), YES, barOff);
    expectGlyphs(@"switch on", @"preview", barGlyphs(preview, NO), YES, previewOff);
    expectGlyphs(@"switch on", @"list", listGlyphs(table), YES, listOff);
    NSDictionary *barLit = barGlyphs(bar, YES), *barPlain = barGlyphs(bar, NO);
    if (![barLit[@"Home"] isEqual:barPlain[@"Home"]]) HARNESS_FAIL(@"switch on: Home lost the Music house when selected");
    if (![barLit[@"Search"] isEqual:barPlain[@"Search"]]) HARNESS_FAIL(@"switch on: Search's selected glyph is not magnifyingglass");
    printf("PASS switch on: Home keeps the Music house and Search keeps its magnifying glass\n");
    expectOwnSymbol(@"switch on", bar, preview);

    // The list read off the main thread naming Home's page for Search: once on it, the bar draws Search as Home.
    NSMutableDictionary<NSString *, NSString *> *moved = [stockURIs mutableCopy];
    moved[@"Search"] = stockURIs[@"Home"];
    readListOffMain(moved, @"Search moved to Home's page", ^{
        layOutBar(owner.view);
        if (![barGlyphs(bar, NO)[@"Search"] isEqual:barGlyphs(bar, NO)[@"Home"]]) HARNESS_FAIL(@"Search moved to Home's page: the bar does not draw Search as Home");
        readListOffMain(stockURIs, @"Search back on its page", ^{
            layOutBar(owner.view);
            if (![barGlyphs(bar, NO) isEqualToDictionary:barPlain]) HARNESS_FAIL(@"Search back on its page: the bar is not as it was");
            printf("PASS list read off the main thread: kept and laid out once on it\n");

            flip(NO);
            expectGlyphs(@"switch off again", @"bar", barGlyphs(bar, NO), NO, barOff);
            expectGlyphs(@"switch off again", @"preview", barGlyphs(preview, NO), NO, previewOff);
            expectGlyphs(@"switch off again", @"list", listGlyphs(table), NO, listOff);
            printf("PASS all symbols\n");
            fflush(stdout);
            exit(0);
        });
    });
}
