#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "App/Pages.h"
#import "App/SGFontPreview.h"
#import "Core/SGPrefs.h"
#import "Native/Appearance/Appearance.h"
#import "Native/Player/NowPlaying.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Redesigned/Kit/SGRField.h"
#import "Redesigned/Kit/SGRGlass.h"
#import "Redesigned/Kit/SGRMotionPolicy.h"
#import "Redesigned/Theme/SGRTheme.h"
SGRThemePalette *(*SGRThemeForView)(UIView *);
UIViewController *SGRThemeSettingsPage(void) { return nil; }
SGModRow *SGRLookRow(void) { return [SGModRow new]; }
#import "Redesigned/Kit/SGRHeaderInfo.h"
#import "Redesigned/Kit/SGRRefinements.h"
#import "Shared/TrackColors/TrackColorSettings.h"
#import "../harness-fail.h"

static NSUInteger trackColorTicks;
@implementation SGModRow @end
@implementation SGModSection @end
@implementation SGPage @end
@implementation SGModPage
- (instancetype)initWithTitle:(NSString *)title intro:(NSString *)intro sections:(NSArray *)sections footer:(NSString *)footer {
    if ((self = [super initWithStyle:UITableViewStyleInsetGrouped])) _sections = sections;
    return self;
}
- (void)refreshVisibility {}
- (void)tick { trackColorTicks++; }
- (void)revealRowTitled:(NSString *)title {}
@end
@implementation SGFontPreview
@synthesize refreshFonts;
- (void)showFont:(UIFont *(^)(CGFloat, BOOL))make {}
@end
SGModSection *SGAppFontSection(UIView<SGFontPreview> *preview) {
    SGModRow *font = [SGModRow new];
    font.title = @"Font";
    font.preview = preview;
    return SGSection(nil, @[font]);
}
SGModRow *SGAppBackgroundRow(void) { return [SGModRow new]; }
NSBundle *SGResourceBundle(void) { return NSBundle.mainBundle; }
SGModRow *SGBlockSwitchRow(NSString *title, NSString *subtitle, BOOL (^get)(void), void (^set)(BOOL)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.readSwitch = get;
    row.storeSwitch = set;
    return row;
}
SGModRow *SGChoiceRow(NSString *title, NSString *subtitle, NSString *key, NSArray *choices, NSInteger fallback) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.searchIdentifier = key;
    row.value = ^NSString *{ return choices[SGInt(key, fallback)]; };
    return row;
}
UIViewController *SGRArtworkManager(void) { return nil; }
NSString *SGArtworkCount(void) { return @"0"; }
SGModRow *SGPlanLabelRow(void) { return [SGModRow new]; }
SGModRow *SGSearchKeywords(SGModRow *row, NSString *keywords) { row.searchKeywords = keywords; return row; }
UIViewController *SGRMenuSettingsPage(NSString *layoutKey, NSString *title) { return nil; }
SGModRow *SGPageRow(NSString *title, UIViewController *(^page)(void)) {
    SGModRow *row = [SGModRow new]; row.title = title; row.page = page; return row;
}
SGModSection *SGSection(NSString *title, NSArray *rows) {
    SGModSection *section = [SGModSection new]; section.title = title; section.rows = rows; return section;
}
static BOOL glassAvailable = YES;
static BOOL redesignRunning = YES;
extern NSUInteger legacyBackdrops;
BOOL SGRedesignAvailable(void) { return glassAvailable; }
// In-memory settings boundary: row callbacks are real, no shared preferences domain is written.
static NSMutableDictionary *values;
NSInteger SGInt(NSString *key, NSInteger fallback) { return values[key] ? [values[key] integerValue] : fallback; }
BOOL SGFlag(NSString *key, BOOL fallback) { return values[key] ? [values[key] boolValue] : fallback; }
BOOL SGEnabled(NSString *key) { return SGFlag(key, YES); }
BOOL SGHidden(NSString *key) { return SGFlag(key, NO); }
SGModRow *SGSearchIdentified(SGModRow *row, NSString *identifier) { row.searchIdentifier = identifier; return row; }
// What SGRGlass.m draws with; the rows only read and store the choices.
void SGRestartWillChange(NSString *setting, id (^value)(void)) {}
SGModRow *SGNeedsRestart(SGModRow *row) { row.needsRestart = YES; return row; }
SGModRow *SGAppliesAtOnce(SGModRow *row) { row.appliesAtOnce = YES; return row; }
SGModRow *SGNativeVideoSwitchRow(void) { return [SGModRow new]; }
SGModRow *SGFlagRow(NSString *title, NSString *key) { return SGOptionRow(title, nil, key); }
SGModRow *SGShownRow(NSString *title, NSString *subtitle, NSString *key) {
    SGModRow *row = SGOptionRow(title, subtitle, key);
    row.inverted = YES;
    return row;
}
SGModRow *SGShownFlagRow(NSString *title, NSString *key) { return SGShownRow(title, nil, key); }
SGModRow *SGWithPartSymbol(SGModRow *row, NSString *symbol) { row.showsSymbol = YES; return SGWithSymbol(row, symbol); }
NSString *SGRestartNoteText(void) { return @"restart"; }
SGModSection *SGNotedSection(NSString *title, NSArray *rows, NSString *footer) {
    SGModSection *section = SGSection(title, rows);
    section.footer = footer;
    return section;
}
UIFont *SGTitleFont(void) { return [UIFont systemFontOfSize:13]; }
UIFont *SGBoldTitleFont(void) { return [UIFont boldSystemFontOfSize:17]; }
UIFont *SGSubtitleFont(void) { return [UIFont systemFontOfSize:11]; }
UIFont *SGCappedFont(UIFont *font, CGFloat largest) { return font; }
UIColor *SGGrey(void) { return UIColor.grayColor; }
UIColor *SGGreen(void) { return UIColor.greenColor; }
UIColor *SGAccentMark(void) { return UIColor.greenColor; }
UIColor *SGCardBackground(void) { return UIColor.blackColor; }
UITableViewCell *SGDequeueCell(UITableView *table, NSString *identifier) { return [UITableViewCell new]; }
void SGFillCell(UITableViewCell *cell, NSString *title, NSString *subtitle, UIColor *color, NSString *symbolName) {}
UIImageView *SGSymbolView(NSString *name, CGFloat size, UIImageSymbolWeight weight, CGFloat box) { return nil; }
void SGInsetForBars(UITableView *table) {}
void SGShowPage(UIViewController *owner, UIViewController *page) {}
void SGLog(NSString *format, ...) {}
NSString *SGErrorCode(NSError *error) { return error.localizedDescription ?: @""; }
BOOL SGAccessibilityTextSize(void) { return NO; }
id<SGPageTheme> SGPageColors;
BOOL SGRReduceTransparency(void) { return NO; }
BOOL SGRReduceMotion(void) { return NO; }
BOOL SGRedesignedUI(void) { return redesignRunning; }
BOOL SGRedesignedUIStored(void) { return redesignRunning; }
UIColor *SGRSolidGlassFill(void) { return UIColor.clearColor; }
UIColor *SGRFlatControlFill(void) { return UIColor.clearColor; }
UIColor *SGRAccent(void) { return UIColor.cyanColor; }
void SGSetInt(NSString *key, NSInteger value) { values[key] = @(value); }
void SGSetEnabled(NSString *key, BOOL on) { values[key] = @(on); }
void SGPrefsChanged(void) {}
NSString *SGL(NSString *key, NSString *english) { return english; }
SGModRow *SGMenuRow(NSString *title, NSArray *choices, NSString *(^value)(void), void (^chosen)(NSInteger)) {
    SGModRow *row = [SGModRow new]; row.title = title; row.menu = choices; row.value = value; row.chosen = chosen; return row;
}
SGModRow *SGPictureRow(NSString *title, NSArray *choices, NSInteger (^get)(void), void (^set)(NSInteger), UIImage *(^picture)(NSInteger, CGSize)) {
    SGModRow *row = [SGModRow new]; row.title = title; row.segments = choices; row.segmentIndex = get; row.setSegmentIndex = set; row.picture = picture;
    return row;
}
SGModRow *SGStatActionRow(NSString *title, NSString *subtitle, NSString *(^value)(void), void (^action)(void)) {
    SGModRow *row = [SGModRow new]; row.title = title; row.subtitle = subtitle; row.value = value; row.action = action; return row;
}
SGModRow *SGSwitchRow(NSString *title, NSString *subtitle, NSString *key) {
    SGModRow *row = [SGModRow new]; row.title = title; row.subtitle = subtitle; row.key = key; row.defaultOn = YES; return row;
}
SGModRow *SGOptionRow(NSString *title, NSString *subtitle, NSString *key) {
    SGModRow *row = [SGModRow new]; row.title = title; row.subtitle = subtitle; row.key = key; return row;
}
SGModRow *SGWithSymbol(SGModRow *row, NSString *symbol) { row.symbol = symbol; return row; }
UIColor *SGColorRGB(NSInteger rgb) { return UIColor.blackColor; }
void SGPickColor(NSString *title, NSInteger initial, void (^picked)(NSInteger)) { picked(0x112233); }
UIViewController *SGTopController(void) { return nil; }
void SGPresentInformation(UIViewController *presenter, NSString *title, NSString *message) { HARNESS_FAIL(@"%@", message); }
NSInteger SGAccentRGB(void) { return SGInt(SGKeyAccent, SGSpotifyGreen); }
NSInteger SGRAccentRGB(void) { return 0x00FFFF; } // a temporary automatic color must never enter picked history
NSInteger SGRPickedAccentRGB(void) { return SGInt(SGRKeyAccent, SGRDefaultAccent); }
void SGRAccentPreferencesChanged(void) { SGPrefsChanged(); }
void SGRefreshExplicitBadges(void) {}
static NSUInteger badgeRefreshes;
void SGRRefreshExplicitBadges(void) { badgeRefreshes++; }
static NSString *lastPickLook;
static NSArray<NSNumber *> *lastPickRecent;
static NSInteger nextPickRGB = -1;
void SGPickAccent(NSString *title, NSInteger current, NSArray *recent, void (^chosen)(NSInteger)) {
    lastPickLook = @"native";
    lastPickRecent = [recent copy];
    if (nextPickRGB >= 0 && chosen) chosen(nextPickRGB);
}
void SGRPickAccent(NSString *title, NSInteger current, NSArray *recent, void (^chosen)(NSInteger)) {
    lastPickLook = @"redesigned";
    lastPickRecent = [recent copy];
    if (nextPickRGB >= 0 && chosen) chosen(nextPickRGB);
}

static void tapStudioSwatch(UIView *header, UIControl *swatch) {
    NSString *action = [swatch actionsForTarget:header forControlEvent:UIControlEventTouchUpInside].firstObject;
    SEL sel = NSSelectorFromString(action);
    ((void (*)(id, SEL, id))[header methodForSelector:sel])(header, sel, swatch);
}

static NSArray<UIControl *> *studioSwatches(UIView *header) {
    for (UIView *sub in header.subviews) {
        if ([sub isKindOfClass:UIScrollView.class]) {
            NSMutableArray<UIControl *> *found = [NSMutableArray array];
            for (UIView *child in sub.subviews)
                if ([child isKindOfClass:UIControl.class]) [found addObject:(UIControl *)child];
            if (found.count >= 10) return found;
        }
    }
    return @[];
}

static SGModRow *named(NSArray *rows, NSString *title) {
    for (SGModRow *row in rows) if ([row.title isEqualToString:title]) return row;
    return nil;
}
static NSUInteger checks;
static void expect(BOOL ok, NSString *name) { checks++; if (!ok) HARNESS_FAIL(@"%@", name); }
static void checkRecents(NSArray<NSNumber *> *(*from)(id),
                         NSArray<NSNumber *> *(*adding)(NSArray<NSNumber *> *, NSInteger, NSInteger),
                         NSInteger own) {
    expect([from(nil) isEqual:@[]], @"no saved colors");
    expect([from(@"#123456") isEqual:@[]], @"non-list history ignored");
    expect([from(@[@0x123456, @"#ABCDEF", @YES, @1.5, @(-1), @0x1000000, @(own), @{}, @0x123456, @0xABCDEF])
            isEqual:@[@0x123456, @0xABCDEF]], @"invalid, default and duplicate colors ignored");
    expect([from(@[@1, @2, @3, @4, @5, @6, @7, @8, @9, @10]) isEqual:@[@1, @2, @3, @4, @5, @6, @7, @8]], @"eight recent colors");
    expect([adding(@[], 0x112233, own) isEqual:@[@0x112233]], @"first color");
    expect([adding(@[@0xA, @0xB], 0xC, 0xA) isEqual:@[@0xC, @0xA, @0xB]], @"new color first");
    expect([adding(@[@0xA, @0xB, @0xC], 0xC, 0xA) isEqual:@[@0xC, @0xA, @0xB]], @"existing color moved first");
    expect([adding(@[@1, @2, @3, @4, @5, @6, @7, @8], 9, 1) isEqual:@[@9, @1, @2, @3, @4, @5, @6, @7]], @"oldest color evicted");
    expect([adding(@[@0xA, @0xB], 0xB, 0xB) isEqual:@[@0xA, @0xB]], @"same color leaves history alone");
    expect([adding(@[@0xA], own, 0xA) isEqual:@[@0xA]], @"default not saved");
    expect([adding(@[@0xA], -1, 0xA) isEqual:@[@0xA]], @"negative color not saved");
    expect([adding(@[@0xA], 0x1000000, 0xA) isEqual:@[@0xA]], @"out of range color not saved");
}
// The glass's three choices: nothing stored is Regular, None and On; a stored value that is none of the choices reads
// as Regular and None, on the rows and in what SGRGlass.m builds the launch's glass from.
static void checkGlassRows(void) {
    values = [NSMutableDictionary dictionary];
    values[@"spotifyglass.redesign.legacyglass"] = @YES;
    expect(!named(SGRAppearanceSections()[1].rows, @"Legacy Liquid Glass") && !legacyBackdrops, @"system glass never probes Legacy");
    glassAvailable = NO;
    redesignRunning = NO;
    SGModRow *pending = named(SGRAppearanceSections()[1].rows, @"Legacy Liquid Glass");
    expect([pending.key isEqual:@"spotifyglass.redesign.legacyglass"] && !legacyBackdrops && !pending.defaultOn, @"pre-restart opt-in without probing in Native");
    expect(pending.needsRestart, @"changing Legacy glass counts toward the restart bar");
    redesignRunning = YES;
    [NSUserDefaults.standardUserDefaults registerDefaults:@{@"harness.failMesh":@YES}];
    SGModRow *unavailable = named(SGRAppearanceSections()[1].rows, @"Legacy Liquid Glass");
    expect(!named(SGRAppearanceSections().lastObject.rows, @"Open pages from their artwork"), @"no page zoom below iOS 26");
    expect(unavailable && !unavailable.key && unavailable.subtitle.length && legacyBackdrops == 1, @"unsupported device explains the blur instead of offering a switch");
    glassAvailable = YES;
    expect(named(SGRAppearanceSections().lastObject.rows, @"Open pages from their artwork") != nil, @"page zoom on iOS 26");
    NSArray *rows = SGRAppearanceSections()[1].rows;
    SGModRow *material = named(rows, @"Glass material"), *tint = named(rows, @"Glass tint"), *touch = named(rows, @"Glass touch response");
    expect([material.menu isEqual:@[@"Regular", @"Clear"]] && [tint.menu isEqual:@[@"None", @"Light", @"Dark", @"Accent"]], @"system glass choices preserve stored tint order");
    expect([material.value() isEqualToString:@"Regular"] && SGRStoredGlassMaterial() == SGRGlassMaterialRegular, @"unset material is Regular");
    expect([tint.value() isEqualToString:@"None"] && SGRStoredGlassTint() == SGRGlassTintNone, @"unset tint is None");
    expect([touch.key isEqualToString:@"spotifyglass.redesign.glass.interactive"] && touch.defaultOn, @"touch response key, on unless switched off");
    values[@"spotifyglass.redesign.glass.material"] = @7;
    values[@"spotifyglass.redesign.glass.tint"] = @(-3);
    // The readers first: the rows index their names by them.
    expect(SGRStoredGlassMaterial() == SGRGlassMaterialRegular, @"out of range material reads Regular");
    expect(SGRStoredGlassTint() == SGRGlassTintNone, @"out of range tint reads None");
    expect([material.value() isEqualToString:@"Regular"] && [tint.value() isEqualToString:@"None"], @"out of range shown as Regular and None");
    values[@"spotifyglass.redesign.glass.tint"] = @4;
    expect(SGRStoredGlassTint() == SGRGlassTintNone && [tint.value() isEqualToString:@"None"], @"tint past Accent is None");
    tint.chosen([tint.menu indexOfObject:@"Accent"]);
    expect([values[@"spotifyglass.redesign.glass.tint"] isEqual:@3] && [tint.value() isEqual:@"Accent"], @"choosing Accent stores 3 and shows Accent");
    material.chosen(1);
    tint.chosen(2);
    expect([values[@"spotifyglass.redesign.glass.material"] isEqual:@1] && [material.value() isEqualToString:@"Clear"]
           && SGRStoredGlassMaterial() == SGRGlassMaterialClear, @"Clear stored and shown");
    expect([values[@"spotifyglass.redesign.glass.tint"] isEqual:@2] && [tint.value() isEqualToString:@"Dark"]
           && SGRStoredGlassTint() == SGRGlassTintDark, @"Dark stored and shown");
    tint.chosen(1);
    expect([tint.value() isEqualToString:@"Light"] && SGRStoredGlassTint() == SGRGlassTintLight, @"Light stored and shown");
    expect([material.searchIdentifier isEqualToString:@"spotifyglass.redesign.glass.material"]
           && [tint.searchIdentifier isEqualToString:@"spotifyglass.redesign.glass.tint"], @"glass menus remembered by their keys");
}

// Saved mark in Plain checkmark's place: with nothing stored it reads the old switch, and a pick writes only its own key.
static void checkSavedMark(void) {
    NSString *const oldKey = @"spotifyglass.redesign.plainCheck", *const newKey = @"spotifyglass.redesign.savedMark";
    // The decoder first: the row indexes its names by it.
    expect(SGRSavedMarkFrom(-1, NO) == SGRSavedMarkSpotify && SGRSavedMarkFrom(-1, YES) == SGRSavedMarkPlainCheck
           && SGRSavedMarkFrom(2, NO) == SGRSavedMarkDot && SGRSavedMarkFrom(1, NO) == SGRSavedMarkPlainCheck
           && SGRSavedMarkFrom(0, YES) == SGRSavedMarkSpotify && SGRSavedMarkFrom(3, YES) == SGRSavedMarkHeart
           && SGRSavedMarkFrom(4, YES) == SGRSavedMarkPlainCheck && SGRSavedMarkFrom(4, NO) == SGRSavedMarkSpotify,
           @"what the launch reads (SGRSavedMarkFrom)");
    values = [NSMutableDictionary dictionary];
    NSArray *rows = SGRAppearanceSections().lastObject.rows;
    expect(named(rows, @"Plain checkmark") == nil, @"no Plain checkmark switch beside Saved mark");
    SGModRow *mark = named(rows, @"Saved mark");
    expect([mark.menu isEqual:@[@"Spotify's", @"Plain checkmark", @"Dot", @"Heart"]], @"exact saved mark choices");
    expect([mark.value() isEqualToString:@"Spotify's"], @"nothing stored is Spotify's");
    values[oldKey] = @YES;
    expect([mark.value() isEqualToString:@"Plain checkmark"], @"Plain checkmark switched on carries over");
    values[newKey] = @4;
    expect([mark.value() isEqualToString:@"Plain checkmark"], @"an unknown mark keeps the old switch's choice");
    mark.chosen(2);
    expect([values[newKey] isEqual:@2] && [mark.value() isEqualToString:@"Dot"], @"Dot stored and shown");
    mark.chosen(3);
    expect([values[newKey] isEqual:@3] && [mark.value() isEqualToString:@"Heart"], @"Heart stored and shown");
    expect([values[oldKey] isEqual:@YES], @"the old switch is left as it was");
    mark.chosen(0);
    expect([mark.value() isEqualToString:@"Spotify's"], @"Spotify's chosen wins over the old switch");
    [values removeObjectForKey:oldKey];
    values[newKey] = @(-1);
    expect([mark.value() isEqualToString:@"Spotify's"], @"an unknown mark with the old switch off is Spotify's");
    expect([mark.searchIdentifier isEqualToString:newKey], @"saved mark remembered by its key");
}

int main(void) {
    @autoreleasepool {
        checkRecents(SGAccentRecentFrom, SGAccentRecentAdding, 0x1ED760);
        checkRecents(SGRAccentRecentFrom, SGRAccentRecentAdding, 0x37F200);
        expect([SGRAccentRecentFrom(@[@0x1ED760, @0x37F200, @0xFA2D48]) isEqual:@[@0xFA2D48]], @"redesign omits both preset greens");
        expect([SGRAccentRecentAdding(@[], 0x1ED760, 0x37F200) isEqual:@[]], @"Spotify preset not saved");
        expect([SGAccentRecentAdding(@[], 0x37F200, 0x1ED760) isEqual:@[@0x37F200]], @"native history owns its colors");
        values = [@{SGRKeyAccent: @0x123456} mutableCopy];
        NSArray *player = [SGNativePlayerScreenSections() valueForKeyPath:@"@unionOfArrays.rows"];
        expect(named(player, @"Artwork background").appliesAtOnce, @"the native background repaints live");
        expect(named(player, @"Glass header buttons").appliesAtOnce, @"header buttons follow live changes");
        SGModRow *lyrics = named(player, @"Lyrics preview");
        expect([lyrics.key isEqual:SGHideLyricsInline] && lyrics.inverted && !lyrics.appliesAtOnce, @"Lyrics preview shows visibility and inherits the player restart marker");
        NSArray *nativeSections = SGNativeAppearanceSections(), *redesignSections = SGRAppearanceSections();
        expect([[redesignSections valueForKey:@"title"] isEqual:@[@"Accent", @"Glass", @"Menus", @"Motion & haptics", @"Theme", @"Song text colors", @"Pages & badges"]], @"redesigned look groups");
        SGModRow *timing = named([redesignSections[3] rows], @"Motion");
        SGModRow *feedback = named([redesignSections[3] rows], @"Haptic feedback");
        expect([timing.searchIdentifier isEqual:SGRKeyMotionMode] && [feedback.searchIdentifier isEqual:SGRKeyHapticPolicy],
               @"motion and feedback have distinct search destinations");
        expect([timing.value() isEqual:@"Standard"] && [feedback.value() isEqual:@"Standard"], @"stock choices");
        timing.chosen(1);
        feedback.chosen(2);
        expect([timing.value() isEqual:@"Snappy"] && [feedback.value() isEqual:@"Off"], @"choices take effect independently");
        NSArray *menus = [redesignSections[2] rows];
        expect([[menus valueForKey:@"title"] isEqual:@[@"Player menu", @"Track menu", @"Album menu", @"Playlist menu", @"Show menu icons"]],
               @"Redesign menu editors share the icon switch");
        NSArray *sheets = [nativeSections[2] rows];
        expect([[sheets valueForKey:@"title"] isEqual:@[@"Track menu", @"Album menu", @"Playlist menu"]],
               @"native look offers the three sheet editors");
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyAccentRecent];
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyAccentRecent];
        for (NSNumber *look in @[@NO, @YES]) {
            @autoreleasepool {
            redesignRunning = look.boolValue;
            SGModPage *page = (SGModPage *)SGAppearancePage();
            expect([page isKindOfClass:SGTrackColorPage.class] && [NSStringFromClass(page.class) isEqualToString:@"SGStudioPage"],
                   @"production SGStudioPage inherits SGTrackColorPage");
            [page loadViewIfNeeded];
            NSUInteger beforeTicks = trackColorTicks;
            [NSNotificationCenter.defaultCenter postNotificationName:SGTrackColorsChanged object:nil];
            expect(trackColorTicks == beforeTicks + 1, @"production SGStudioPage reacts live to SGTrackColorsChanged");
            UIView *header = page.tableView.tableHeaderView;
            NSArray<UIControl *> *swatches = studioSwatches(header);
            expect(swatches.count >= 13, @"Studio header exposes presets plus Custom swatch");
            UIControl *blue = nil, *orange = nil, *custom = nil;
            for (UIControl *s in swatches) {
                if ([s.accessibilityLabel isEqualToString:@"Blue"]) blue = s;
                if ([s.accessibilityLabel isEqualToString:@"Orange"]) orange = s;
                if ([s.accessibilityLabel isEqualToString:@"Custom color"]) custom = s;
            }
            expect(blue != nil && orange != nil, @"Studio preserves Blue and Orange presets");
            if (redesignRunning) {
                tapStudioSwatch(header, blue);
                expect(SGInt(SGRKeyAccent, -1) == 0x0091FF, @"Blue preset stores 0x0091FF");
                tapStudioSwatch(header, orange);
                expect(SGInt(SGRKeyAccent, -1) == 0xFF9F0A, @"Orange preset stores 0xFF9F0A");
            }
            expect(custom != nil, @"Studio header exposes Custom swatch");
            // Pick two custom colors and reopen picker to verify per-look 8-color history.
            NSInteger first = redesignRunning ? 0x112233 : 0xAABBCC;
            NSInteger second = redesignRunning ? 0x445566 : 0xDDEEFF;
            [values removeObjectForKey:redesignRunning ? SGRKeyAccentCustom : SGKeyAccentCustom];
            nextPickRGB = first;
            tapStudioSwatch(header, custom);
            nextPickRGB = second;
            tapStudioSwatch(header, custom);
            nextPickRGB = -1;
            tapStudioSwatch(header, custom);
            expect([lastPickLook isEqualToString:redesignRunning ? @"redesigned" : @"native"],
                   @"Studio opens the look-appropriate accent history sheet");
            expect([lastPickRecent isEqual:@[@(second), @(first)]],
                   @"reopening accent sheet preserves this look's custom color history");
            if (redesignRunning) {
                expect([SGAccentRecentFrom([NSUserDefaults.standardUserDefaults objectForKey:SGKeyAccentRecent])
                        isEqual:@[@0xDDEEFF, @0xAABBCC]], @"Redesigned history does not overwrite Native history");
            } else {
                expect(SGRAccentRecentFrom([NSUserDefaults.standardUserDefaults objectForKey:SGRKeyAccentRecent]).count == 0,
                       @"Native history does not touch Redesigned history");
            }
            NSArray *rows = [page.sections valueForKeyPath:@"@unionOfArrays.rows"];
            NSCountedSet *places = [NSCountedSet setWithArray:[rows valueForKey:@"searchIdentifier"]];
            expect([places countForObject:@"appearance.tint"] == 1 &&
                   [places countForObject:@"spotifyglass.redesign.visualMode"] == (redesignRunning ? 1 : 0),
                   @"only visible tint and mode rows have a unique search place");
            SGModRow *visual = named(rows, @"Visual mode");
            expect(redesignRunning ? visual.needsRestart && [visual.value() isEqual:@"Normal"] &&
                   [visual.searchKeywords containsString:@"Route 66"] : !visual, @"visual modes require the redesigned look");
            SGModRow *wash = named(rows, @"Tint backgrounds");
            expect(wash.appliesAtOnce && !wash.readSwitch(), @"tint is off for a new color");
            wash.storeSwitch(YES);
            wash.changed(YES);
            expect(wash.readSwitch(), @"tint follows the selected color");
            tapStudioSwatch(header, blue);
            expect(!wash.readSwitch(), @"switching to a preset restores its own tint setting");
            tapStudioSwatch(header, custom);
            expect(wash.readSwitch(), @"returning to the custom swatch restores its tint");
            expect([named(rows, @"Font").preview isKindOfClass:SGFontPreview.class], @"both looks include the font preview");
            expect(named(rows, @"Album in song menus") != nil && named(rows, @"Cover & Logo Studio") != nil,
                   @"both looks keep song menu album and artwork studio rows");
            expect(named(rows, @"Accent color") == nil && named(rows, @"Accent color preset") == nil,
                   @"Studio swatches replace duplicate accent rows");
            SGModRow *title = named(rows, @"Song title color"), *artist = named(rows, @"Artist name color");
            expect([title.menu isEqual:@[@"Default", @"Custom"]] && [artist.menu isEqual:@[@"Default", @"Custom"]] &&
                   [title.value() isEqual:@"Default"] && [artist.value() isEqual:@"Default"], @"both text colors inherit initially");
            for (SGModRow *editor in redesignRunning ? menus : sheets) {
                if (!editor.page) continue;
                NSString *keywords = named(rows, editor.title).searchKeywords;
                expect([keywords containsString:@"hide"] && [keywords containsString:@"reorder"] &&
                       [keywords containsString:@"Spotify options"] && [keywords containsString:@"accent"],
                       @"Appearance keeps both menu-specific and look-wide search terms");
            }
            }
        }
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyAccentRecent];
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyAccentRecent];
        values = [@{SGRKeyAccent: @0x123456} mutableCopy];
        [NSUserDefaults.standardUserDefaults registerDefaults:@{
            @"spotifyglass.trackMenuLayout": @{@"main":@[@"spotify"], @"more":@[], @"hidden":@[@"spotify.id:76"]}
        }];
        expect([named(menus, @"Track menu").value() isEqual:@"1 hidden"] &&
               [named(sheets, @"Track menu").value() isEqual:@"1 hidden"], @"track customization is shared across looks");
        [NSUserDefaults.standardUserDefaults registerDefaults:@{
            @"spotifyglass.redesign.albumMenuLayout": @{@"main":@[], @"more":@[@"spotify"]},
            @"spotifyglass.redesign.playlistMenuLayout": @{@"main":@[@"spotify"], @"more":@[@"spotify.id:19", @"spotify.title:Share"]}
        }];
        expect([named(menus, @"Player menu").value() isEqual:@"Default"] &&
               [named(menus, @"Album menu").value() isEqual:@"1 in More"] &&
               [named(menus, @"Playlist menu").value() isEqual:@"2 in More"], @"independent live menu summaries");
        [NSUserDefaults.standardUserDefaults registerDefaults:@{
            @"spotifyglass.redesign.album.menuCatalog":@[@{@"key":@"spotify.id:9", @"title":@"Share"},
                                                        @{@"key":@"spotify.id:40", @"title":@"Download"}]
        }];
        expect([named(menus, @"Album menu").value() isEqual:@"3 in More"],
               @"More includes newly discovered rows and the remaining Spotify options");
        NSArray *native = [nativeSections valueForKeyPath:@"@unionOfArrays.rows"], *redesign = [redesignSections valueForKeyPath:@"@unionOfArrays.rows"];
        SGModRow *mode = named(redesign, @"Accent source");
        SGModRow *bars = named([redesignSections.lastObject rows], @"Playing bars in lists");
        SGModRow *motion = named([redesignSections.lastObject rows], @"Animate covers in the bar and lists");
        expect(motion && !motion.defaultOn && !named(native, motion.title), @"cover motion is opt-in on redesigned pages only");
        expect([bars.key isEqual:@"spotifyglass.redesign.playingBars"] && !bars.defaultOn, @"playing bars are opt-in under Pages & badges");
        __block BOOL refreshed = NO;
        id token = [NSNotificationCenter.defaultCenter addObserverForName:@"SGRPlayingBarsDidChange" object:nil queue:nil
            usingBlock:^(NSNotification *note) { refreshed = NSThread.isMainThread; }];
        bars.changed(YES);
        expect(refreshed, @"playing bars switch refreshes visible lists immediately");
        [NSNotificationCenter.defaultCenter removeObserver:token];
        SGModRow *track = named([redesignSections.lastObject rows], @"Playing track in the page's color");
        expect([track.key isEqual:SGRKeyPlayingTrackInPageColour] && track.defaultOn && SGEnabled(track.key),
               @"playing tracks use the page color by default under Pages & badges");
        NSMutableArray *observed = [NSMutableArray array];
        token = [NSNotificationCenter.defaultCenter addObserverForName:SGRPlayingTrackInPageColourDidChangeNotification object:nil queue:nil
            usingBlock:^(NSNotification *note) {
                if (NSThread.isMainThread) [observed addObject:@(SGEnabled(SGRKeyPlayingTrackInPageColour))];
            }];
        for (NSNumber *on in @[@NO,@YES]) {
            SGSetEnabled(track.key, on.boolValue != track.inverted);
            track.changed(on.boolValue);
        }
        [NSNotificationCenter.defaultCenter removeObserver:token];
        expect([observed isEqual:@[@NO,@YES]], @"playing track notifications immediately expose the saved off and on states");
        SGModRow *buttons = named([redesignSections.lastObject rows], @"Header action buttons");
        expect(!named(native, buttons.title) && [buttons.menu isEqual:@[@"Glass", @"Flat"]] && [buttons.value() isEqual:@"Glass"],
               @"redesigned header buttons default to Glass");
        [observed removeAllObjects];
        token = [NSNotificationCenter.defaultCenter addObserverForName:SGRHeaderButtonsDidChangeNotification object:nil queue:nil
            usingBlock:^(NSNotification *note) { [observed addObject:buttons.value()]; }];
        buttons.chosen(1);
        buttons.chosen(0);
        [NSNotificationCenter.defaultCenter removeObserver:token];
        expect([observed isEqual:@[@"Flat", @"Glass"]], @"visible headers can read the new style immediately");
        expect([mode.menu isEqual:@[@"Picked", @"Automatic"]], @"exact automatic choices");
        expect([mode.value() isEqualToString:@"Picked"], @"Picked is the default");
        mode.chosen(1);
        expect(SGFlag(SGRKeyAccentAuto, NO), @"Automatic writes its redesign-only key");
        UITableViewCell *swatches = named(redesign, @"Accent color").cell([UITableView new]);
        UIStackView *all = (UIStackView *)swatches.contentView.subviews.firstObject;
        UIStackView *buttonsRow = (UIStackView *)all.arrangedSubviews.lastObject;
        UIButton *custom = (UIButton *)buttonsRow.arrangedSubviews.lastObject;
        expect([custom.accessibilityValue isEqual:@"#123456"], @"color row shows saved pick, not automatic tint");
        UIButton *preset = (UIButton *)buttonsRow.arrangedSubviews[1];
        // No UIApplication in this host fixture to relay UIControl events.
        NSString *tap = [preset actionsForTarget:swatches forControlEvent:UIControlEventTouchUpInside].firstObject;
        expect(tap.length > 0, @"preset responds to a tap");
        SEL selector = NSSelectorFromString(tap);
        ((void (*)(id, SEL, id))[swatches methodForSelector:selector])(swatches, selector, preset);
        expect(SGInt(SGRKeyAccentCustom, -1) == 0x123456, @"preset change keeps saved custom color, not automatic tint");
        mode.chosen(0);
        expect(!SGFlag(SGRKeyAccentAuto, YES), @"Picked disables automatic");
        expect(named(native, @"Accent source") == nil, @"Native has no automatic row");
        SGModRow *palette = named(native, @"Accent color preset");
        SGSetInt(SGKeyAccent, 0x234567);
        expect(palette.segmentIndex() == 2, @"existing custom accent selected");
        palette.setSegmentIndex(1);
        expect(SGAccentRGB() == SGAppleMusicRed, @"Apple Music preset picked");
        palette.setSegmentIndex(2);
        expect(SGAccentRGB() == 0x234567, @"custom accent survives a preset");
        SGModRow *nativeBadge = named(native, @"Explicit badge"), *redesignBadge = named(redesign, @"Explicit badge");
        expect([nativeBadge.key isEqualToString:@"spotifyglass.hideExplicit"] && !nativeBadge.defaultOn && nativeBadge.inverted, @"Native shows the badge unless hidden");
        expect([redesignBadge.searchIdentifier isEqual:SGRKeyExplicitBadgeStyle] &&
               [redesignBadge.menu isEqual:@[@"Spotify's", @"E", @"19", @"Hidden"]] &&
               [redesignBadge.value() isEqual:@"Spotify's"], @"four styles, Spotify by default");
        values[SGRKeyHideExplicit] = @YES;
        expect([redesignBadge.value() isEqual:@"Hidden"], @"legacy hide still applies");
        for (NSNumber *invalid in @[@(-2), @4]) {
            values[SGRKeyExplicitBadgeStyle] = invalid;
            expect([redesignBadge.value() isEqual:@"Hidden"], @"invalid style falls back to the legacy setting");
        }
        for (NSInteger index = 0; index < 4; ++index) {
            redesignBadge.chosen(index);
            expect([redesignBadge.value() isEqual:redesignBadge.menu[index]] && [values[SGRKeyHideExplicit] isEqual:@YES] &&
                   badgeRefreshes == (NSUInteger)index + 1, @"each pick wins over legacy and refreshes once");
        }
        checkGlassRows();
        checkSavedMark();
        printf("appearance rows: %lu checks passed\n", (unsigned long)checks);
    }
    return 0;
}
