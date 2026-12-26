#import "SGModPage.h"
#import "SGPageStyle.h"
#import "SGPictureCell.h"
#import "SGGlowSwitch.h"
#import "SGRestartBar.h"
#import "SGSettingsSearch.h"
#import "Core/SGCore.h"

#ifndef __IPHONE_17_0
// UIKit calls it from iOS 13 on (back-deployed); the iOS 16.5 SDK the tweak builds with does not declare it.
@interface UIViewController (SGModPageIsAppearing)
- (void)viewIsAppearing:(BOOL)animated;
@end
#endif

NSString *SGRestartNoteText(void) {
    return SGL(@"settings.page.restart_note", @"Changes apply after you restart Spotify.");
}

@implementation SGModRow {
    NSMutableDictionary<NSString *, UIImage *> *_drawn;
}
- (NSMutableDictionary<NSString *, UIImage *> *)drawn { return _drawn ?: (_drawn = [NSMutableDictionary dictionary]); }
@end

@implementation SGModSection
@end

SGModRow *SGSwitchRow(NSString *title, NSString *subtitle, NSString *key) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.key = key;
    row.defaultOn = YES;
    return row;
}

SGModRow *SGHideRow(NSString *title, NSString *subtitle, NSString *key) {
    SGModRow *row = SGSwitchRow(title, subtitle, key);
    row.defaultOn = NO;
    return row;
}

SGModRow *SGShownRow(NSString *title, NSString *subtitle, NSString *hideKey) {
    SGModRow *row = SGHideRow(title, subtitle, hideKey);
    row.inverted = YES;
    row.searchKeywords = SGL(@"common.hide", @"Hide");
    return row;
}

SGModRow *SGHiddenAtFirstRow(NSString *title, NSString *subtitle, NSString *hideKey) {
    SGModRow *row = SGShownRow(title, subtitle, hideKey);
    row.defaultOn = YES;
    return row;
}

SGModRow *SGFormerly(SGModRow *row, NSString *name) {
    row.searchKeywords = row.searchKeywords.length ? [row.searchKeywords stringByAppendingFormat:@"\n%@", name] : name;
    return row;
}

// A switch for something the mod adds rather than takes away: off until it is asked for.
SGModRow *SGOptionRow(NSString *title, NSString *subtitle, NSString *key) {
    SGModRow *row = SGSwitchRow(title, subtitle, key);
    row.defaultOn = NO;
    return row;
}

SGModRow *SGBlockSwitchRow(NSString *title, NSString *subtitle, BOOL (^get)(void), void (^set)(BOOL on)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.readSwitch = get;
    row.storeSwitch = set;
    return row;
}

SGModRow *SGFlagRow(NSString *title, NSString *key) {
    SGModRow *row = SGHideRow(title, nil, key);
    row.flag = YES;
    return row;
}

// A flag Spotify ships on: the switch forces it off.
SGModRow *SGKillRow(NSString *title, NSString *key) {
    SGModRow *row = SGFlagRow(title, key);
    row.forceOff = YES;
    return row;
}

SGModRow *SGShownFlagRow(NSString *title, NSString *key) {
    SGModRow *row = SGKillRow(title, key);
    row.inverted = YES;
    return SGFormerly(row, SGL(@"common.hide", @"Hide"));
}

SGModRow *SGStatRow(NSString *title, NSString *(^value)(void)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.value = value;
    return row;
}

SGModRow *SGActionRow(NSString *title, NSString *subtitle, void (^action)(void)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.action = action;
    return row;
}

SGModRow *SGWithStyle(SGModRow *row, SGActionStyle style) {
    row.actionStyle = style;
    return row;
}

SGModRow *SGEraseRow(NSString *title, NSString *subtitle, void (^action)(void)) {
    return SGWithStyle(SGActionRow(title, subtitle, action), SGActionStyleErase);
}

// Red, with a warning symbol. SGFillCell tints the title and the symbol; the cell below takes the
// color down to the subtitle too, so the whole row reads as the warning it is.
SGModRow *SGWarningRow(NSString *title, NSString *subtitle, void (^action)(void)) {
    SGModRow *row = SGActionRow(title, subtitle, action);
    row.color = SGRed();
    row.symbol = @"exclamationmark.triangle.fill";
    return row;
}

// No subtitle: a list of pages reads as a list, not as a wall of explanations.
SGModRow *SGPageRow(NSString *title, UIViewController *(^page)(void)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.page = page;
    return row;
}

static NSUInteger selectedChoiceIndex(NSString *key, NSUInteger count, NSInteger fallback) {
    if (!count) return NSNotFound;
    NSInteger index = SGInt(key, fallback);
    if (index >= 0 && (NSUInteger)index < count) return (NSUInteger)index;
    return fallback >= 0 && (NSUInteger)fallback < count ? (NSUInteger)fallback : 0;
}

// The list a choice row opens: the names it was given, each over its note where it has one, a green
// checkmark against the one set. Picking one writes the index, tells the row, and goes back, where the row
// it came from reads the new name out and the page it sits on rebuilds around it.
@interface SGChoicePage : SGPage
- (instancetype)initWithTitle:(NSString *)title key:(NSString *)key choices:(NSArray<NSString *> *)choices notes:(NSArray<NSString *> *)notes
                       footer:(NSString *)footer fallback:(NSInteger)fallback chosen:(void (^)(NSInteger index))chosen;
@property (nonatomic) BOOL needsRestart;
@property (nonatomic, copy) void (^willChange)(void);
@property (nonatomic, copy) UIImage *(^thumbnail)(NSUInteger index);
@end

@implementation SGChoicePage {
    NSString *_key;
    NSArray<NSString *> *_choices, *_notes;
    NSInteger _fallback;
    void (^_chosen)(NSInteger index);
    UIView *_footer;
}

- (instancetype)initWithTitle:(NSString *)title key:(NSString *)key choices:(NSArray<NSString *> *)choices notes:(NSArray<NSString *> *)notes
                       footer:(NSString *)footer fallback:(NSInteger)fallback chosen:(void (^)(NSInteger index))chosen {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = title;
    _key = key;
    _choices = choices;
    _notes = notes;
    _fallback = fallback;
    _chosen = chosen;
    _footer = footer ? SGNote(footer) : nil;
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.tableFooterView = _footer;
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    if (_footer) SGFitNote(self.tableView, _footer, 8, 24);
}


- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    SGInsetForBars(self.tableView);
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)_choices.count;
}

- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section {
    return CGFLOAT_MIN;
}

- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section {
    return CGFLOAT_MIN;
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = SGDequeueCell(table, @"choice");
    NSUInteger index = (NSUInteger)path.row;
    SGFillCell(cell, _choices[index], index < _notes.count ? _notes[index] : nil, nil, nil);
    if (_thumbnail) {
        UIListContentConfiguration *content = (id)cell.contentConfiguration;
        content.image = _thumbnail(index);
        content.imageProperties.maximumSize = CGSizeMake(36, 60);
        content.imageProperties.reservedLayoutSize = CGSizeMake(36, 60);
        content.imageProperties.cornerRadius = 6;
        content.imageProperties.tintColor = SGGrey();
        cell.contentConfiguration = content;
    }
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    if (index == selectedChoiceIndex(_key, _choices.count, _fallback)) {
        UIImageView *tick = SGSymbolView(@"checkmark", 13, UIImageSymbolWeightSemibold, 16);
        tick.tintColor = SGGreen();
        cell.accessoryView = tick;
    }
    return cell;
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:NO];
    NSString *key = _key;
    NSInteger fallback = _fallback;
    if (self.needsRestart) SGRestartWillChange(key, ^id { return @(SGInt(key, fallback)); });
    if (self.willChange) self.willChange();
    SGSetInt(_key, path.row);
    if (_chosen) _chosen(path.row);
    [table reloadData];
    [self.navigationController popViewControllerAnimated:YES];
}

@end

// No key on the row: the key lives in the blocks, so the page draws the row as the link it is
// rather than as a switch. The notes and the callback are read off the row when its list opens, so they
// can be set after this returns.
SGModRow *SGChoiceRow(NSString *title, NSString *subtitle, NSString *key, NSArray<NSString *> *choices, NSInteger fallback) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.choice = YES;
    row.searchIdentifier = key;
    row.value = ^NSString *{
        NSUInteger index = selectedChoiceIndex(key, choices.count, fallback);
        return index == NSNotFound ? nil : choices[index];
    };
    __weak SGModRow *weakRow = row;
    row.page = ^UIViewController *{
        SGChoicePage *page = [[SGChoicePage alloc] initWithTitle:title key:key choices:choices notes:weakRow.choiceNotes footer:weakRow.choiceFooter fallback:fallback chosen:weakRow.chosen];
        page.needsRestart = weakRow.needsRestart;
        page.thumbnail = weakRow.choiceThumbnail;
        page.willChange = weakRow.willChange;
        return page;
    };
    return row;
}

SGModRow *SGNeedsRestart(SGModRow *row) {
    row.needsRestart = YES;
    return row;
}

SGModRow *SGAppliesAtOnce(SGModRow *row) {
    row.appliesAtOnce = YES;
    return row;
}

SGModRow *SGSliderRow(NSString *title, NSString *subtitle, double minimum, double maximum, double step,
                      double (^get)(void), void (^set)(double value), NSString *(^format)(double value)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.minimum = minimum;
    row.maximum = maximum;
    row.step = step;
    row.number = get;
    row.setNumber = set;
    row.format = format;
    return row;
}

// The page builds the button and its menu (-menuButtonFor:), since it is the page that reads the rows again.
SGModRow *SGMenuRow(NSString *title, NSArray<NSString *> *choices, NSString *(^value)(void), void (^chosen)(NSInteger index)) {
    SGModRow *row = SGStatRow(title, value);
    row.menu = choices;
    row.chosen = chosen;
    return row;
}

SGModRow *SGPickRow(NSString *title, NSString *subtitle, NSString *key, NSArray<NSString *> *choices, NSInteger fallback) {
    SGModRow *row = SGMenuRow(title, choices, ^NSString *{
        NSUInteger index = selectedChoiceIndex(key, choices.count, fallback);
        return index == NSNotFound ? nil : choices[index];
    }, nil);
    row.subtitle = subtitle;
    row.menuKey = row.searchIdentifier = key;
    row.menuFallback = fallback;
    return row;
}

#pragma mark - the color sheet

static char colorSheetKey;

@interface SGColorSheet : UINavigationController <UIAdaptivePresentationControllerDelegate>
@property (nonatomic, weak) UIViewController *owner;
@property (nonatomic, weak) UIColorPickerViewController *picker;
@property (nonatomic, copy) void (^picked)(NSInteger rgb);
@end

@implementation SGColorSheet

- (void)detach {
    UIViewController *owner = self.owner;
    if (objc_getAssociatedObject(owner, &colorSheetKey) == self)
        objc_setAssociatedObject(owner, &colorSheetKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)presentationControllerDidDismiss:(UIPresentationController *)presentationController {
    [self detach];
}

- (void)cancel {
    [self dismissViewControllerAnimated:YES completion:nil];
    [self detach];
}

- (void)choose:(NSInteger)rgb {
    void (^picked)(NSInteger rgb) = self.picked;
    [self cancel];
    if (picked) picked(rgb);
}

- (void)confirm {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    [self.picker.selectedColor getRed:&r green:&g blue:&b alpha:&a];
    NSInteger rgb = (lround(MIN(1, MAX(0, r)) * 255) << 16) | (lround(MIN(1, MAX(0, g)) * 255) << 8) | lround(MIN(1, MAX(0, b)) * 255);
    [self choose:rgb];
}

@end

// Made from a CGColor: either look's accent hooks swap Spotify's green as UIColor makes it from components, and
// this color has to stay the one asked for, Spotify's green included, to show what a preset is.
UIColor *SGColorRGB(NSInteger rgb) {
    CGColorRef cg = CGColorCreateSRGB(((rgb >> 16) & 0xFF) / 255.0, ((rgb >> 8) & 0xFF) / 255.0, (rgb & 0xFF) / 255.0, 1);
    UIColor *color = [UIColor colorWithCGColor:cg];
    CGColorRelease(cg);
    return color;
}

void SGPickColor(NSString *title, NSInteger initial, void (^picked)(NSInteger rgb)) {
    UIColorPickerViewController *picker = [UIColorPickerViewController new];
    picker.navigationItem.title = title;
    picker.supportsAlpha = NO;
    picker.selectedColor = SGColorRGB(initial);
    SGPresentColorSheet(picker, picker, picked);
}

void SGChooseSheetColor(UIViewController *content, NSInteger rgb) {
    [(SGColorSheet *)content.navigationController choose:rgb];
}

void SGPresentColorSheet(UIViewController *content, UIColorPickerViewController *picker, void (^picked)(NSInteger rgb)) {
    SGColorSheet *sheet = [[SGColorSheet alloc] initWithRootViewController:content];
    sheet.picker = picker;
    sheet.picked = picked;
    UIBarButtonItem *done = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"checkmark"] style:UIBarButtonItemStyleDone target:sheet action:@selector(confirm)];
    done.accessibilityLabel = SGL(@"common.done", @"Done");
    done.tintColor = SGAccentMark();
    content.navigationItem.rightBarButtonItem = done;
    // Inside a navigation controller the picker drops its own close button, so the bar carries one.
    content.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose target:sheet action:@selector(cancel)];
    sheet.modalPresentationStyle = UIModalPresentationPageSheet;
    SGPresentDark(sheet);
    SGGlassSheet(sheet);
    if (@available(iOS 16, *)) {
        sheet.sheetPresentationController.detents = @[[UISheetPresentationControllerDetent customDetentWithIdentifier:@"color"
            resolver:^CGFloat(id<UISheetPresentationControllerDetentResolutionContext> context) { return MIN(620, context.maximumDetentValue); }]];
    }
    sheet.presentationController.delegate = sheet;
    UIViewController *owner = SGTopController();
    sheet.owner = owner;
    // UIKit dismisses the whole sheet while sampling, but keeps only the picker alive for re-presentation.
    [owner presentViewController:sheet animated:YES completion:^{
        objc_setAssociatedObject(owner, &colorSheetKey, sheet, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }];
}

SGModRow *SGLinkRow(NSString *title, NSString *subtitle, NSString *url) {
    return SGWithStyle(SGActionRow(title, subtitle, ^{ SGOpenURL(url); }), SGActionStyleLeave);
}

// A value on the right and a tap: the Updates row reads its status out of About/Update.m every tick,
// and a tap asks the site again instead of waiting for the six hour cache to lapse.
SGModRow *SGStatActionRow(NSString *title, NSString *subtitle, NSString *(^value)(void), void (^action)(void)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.value = value;
    row.action = action;
    return row;
}

SGModSection *SGSection(NSString *title, NSArray<SGModRow *> *rows) {
    SGModSection *s = [SGModSection new];
    s.title = title;
    s.rows = rows;
    return s;
}

SGModSection *SGNotedSection(NSString *title, NSArray<SGModRow *> *rows, NSString *footer) {
    SGModSection *s = SGSection(title, rows);
    s.footer = footer;
    return s;
}

SGModRow *SGWithSymbol(SGModRow *row, NSString *symbol) {
    row.symbol = symbol;
    return row;
}

SGModRow *SGWithPartSymbol(SGModRow *row, NSString *symbol) {
    row.showsSymbol = YES;
    return SGWithSymbol(row, symbol);
}

SGModRow *SGWithTile(SGModRow *row, NSString *symbol, UIColor *color) {
    row.tint = color;
    return SGWithSymbol(row, symbol);
}

static char kPageNewIdentifier;

SGModRow *SGWithNew(SGModRow *row, NSString *identifier) {
    row.markedNewAs = identifier;
    UIViewController *(^build)(void) = row.page;
    if (build && !row.choice) row.page = ^UIViewController *{
        UIViewController *page = build();
        if (page) objc_setAssociatedObject(page, &kPageNewIdentifier, identifier, OBJC_ASSOCIATION_COPY_NONATOMIC);
        return page;
    };
    return row;
}

SGModRow *SGSearchKeywords(SGModRow *row, NSString *keywords) {
    return SGFormerly(row, keywords);
}

SGModRow *SGSearchIdentified(SGModRow *row, NSString *identifier) {
    row.searchIdentifier = identifier;
    return row;
}

#pragma mark - the New mark

static BOOL isNew(NSString *identifier) {
    if (!identifier.length) return NO;
    NSDictionary *seen = [NSUserDefaults.standardUserDefaults dictionaryForKey:SGKeySeenNew];
    return ![seen[identifier] boolValue];
}

// Remembers the row as seen; answers whether it was new until now.
static BOOL markSeen(NSString *identifier) {
    if (!isNew(identifier)) return NO;
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    NSMutableDictionary *seen = [NSMutableDictionary dictionaryWithDictionary:[store dictionaryForKey:SGKeySeenNew] ?: @{}];
    seen[identifier] = @YES;
    [store setObject:seen forKey:SGKeySeenNew];
    return YES;
}

void SGMarkVisitedPageSeen(UIViewController *page) {
    markSeen(objc_getAssociatedObject(page, &kPageNewIdentifier));
}

// A caption on the accent, drawn into an image with 3pt of clear room before it, which the
// no-break space ahead of it in the title widens to the gap between the two and keeps it on the title's last word.
static UIImage *newBadge(void) {
    NSDictionary *attributes = @{NSFontAttributeName: [UIFont systemFontOfSize:SGSubtitleFont().pointSize weight:UIFontWeightSemibold], NSForegroundColorAttributeName: SGOnAccent()};
    NSString *text = SGL(@"settings.common.new", @"New");
    CGSize size = [text sizeWithAttributes:attributes];
    CGFloat lead = 3, height = ceil(size.height + 3), width = MAX(height, ceil(size.width + 12));
    UIColor *fill = SGGreen();
    UIImage *badge = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(lead + width, height)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [fill setFill];
        [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(lead, 0, width, height) cornerRadius:height / 2] fill];
        [text drawAtPoint:CGPointMake(lead + (width - size.width) / 2, (height - size.height) / 2) withAttributes:attributes];
    }];
    return [badge imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

// The title as VoiceOver reads it.
static NSString *spokenTitle(SGModRow *row) {
    return isNew(row.markedNewAs) ? [NSString stringWithFormat:@"%@, %@", row.title, SGL(@"settings.common.new", @"New")] : row.title;
}

// The cell's own label is what VoiceOver reads instead of the title with an image in it: the title, New, and
// the line under it. A row that is not new reads its text as the cell does.
static void speakNew(UITableViewCell *cell, SGModRow *row, UIListContentConfiguration *content) {
    if (!isNew(row.markedNewAs)) {
        cell.accessibilityLabel = nil;
        return;
    }
    cell.accessibilityLabel = content.secondaryText.length ? [NSString stringWithFormat:@"%@, %@", spokenTitle(row), content.secondaryText] : spokenTitle(row);
}

// The mark after the title, in the title's own font and color, centered on its capitals.
static void showNew(UITableViewCell *cell, SGModRow *row, UIListContentConfiguration *content) {
    speakNew(cell, row, content);
    if (!isNew(row.markedNewAs) || SGAccessibilityTextSize()) return;
    UIFont *font = content.textProperties.font;
    NSMutableAttributedString *title = [[NSMutableAttributedString alloc] initWithString:[row.title stringByAppendingString:@"\u00A0"]
                                                                              attributes:@{NSFontAttributeName: font, NSForegroundColorAttributeName: content.textProperties.color}];
    NSTextAttachment *badge = [NSTextAttachment new];
    badge.image = newBadge();
    CGSize size = badge.image.size;
    badge.bounds = CGRectMake(0, round((font.capHeight - size.height) / 2), size.width, size.height);
    [title appendAttributedString:[NSAttributedString attributedStringWithAttachment:badge]];
    content.attributedText = title;
}

// A row just seen loses its mark where it is, before anything the use of it reloads.
static void dropNew(UITableViewCell *cell, SGModRow *row) {
    UIListContentConfiguration *content = (UIListContentConfiguration *)cell.contentConfiguration;
    if (![content isKindOfClass:UIListContentConfiguration.class] || !content.attributedText) return;
    content.attributedText = nil;
    content.text = row.title;
    cell.contentConfiguration = content;
    speakNew(cell, row, content);
}

// What a page row carrying a value shows on the right: the value, then the chevron, the same
// distance apart as Spotify's own rows keep them.
// A value never takes more than this much of the row, so a long one ends in "…" and leaves the title its room.
static UIColor *titleColor(SGModRow *row) {
    if (row.color || !row.action || row.page || row.checked) return row.color;
    switch (row.actionStyle) {
        case SGActionStyleDo: case SGActionStyleLeave: return SGAccentMark();
        case SGActionStyleErase: return SGRed();
        default: return nil;
    }
}

// At the accessibility sizes a row's value goes under its title (stackedValue), and the accessories that
// would carry it beside the title show none.
static NSString *stackedValue(SGModRow *row) {
    NSString *value = row.value() ?: @"";
    return row.subtitle.length ? [NSString stringWithFormat:@"%@\n%@", row.subtitle, value] : value;
}

// What a row with a value and no page shows on the right: the value, after a swatch of the row's color
// when it has one, rounded like the cards and edged with a hairline so a dark color still shows on them.
// The swatch is drawn into an image, past the accent hooks on layer backgrounds (see SGColorRGB).
static UIView *valueView(SGModRow *row) {
    UILabel *label = SGValueLabel(row.value());
    if (!row.swatch) return label;
    CGFloat side = 16;
    UIColor *fill = row.swatch();
    UIImage *image = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side, side)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [fill setFill];
        [context fillRect:CGRectMake(0, 0, side, side)];
    }];
    UIImageView *swatch = [[UIImageView alloc] initWithImage:image];
    swatch.clipsToBounds = YES;
    swatch.layer.cornerRadius = 4;
    swatch.layer.cornerCurve = kCACornerCurveContinuous;
    swatch.layer.borderWidth = 1 / UIScreen.mainScreen.scale;
    swatch.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.3].CGColor;
    return SGReadingPair(swatch, label, 8);
}

// On means the row's own override is in place; anything else, including the opposite override
// somebody set from the All flags page, reads as off.
static BOOL flagRowOn(SGModRow *row) {
    id value = SGFlagOverride(row.key);
    return value && [value boolValue] != row.forceOff;
}

// A flag something of the mod's forces (Core/SGFlagForce.h: the redesign, the ad blocking): its row
// shows what is forced and takes no touch, so the flag has one place to change.
static BOOL flagRowLocked(SGModRow *row) {
    return row.flag && SGLockedFlagValue(row.key, NULL) != nil;
}

// What a locked row shows: the forced value, read the row's way, so a Disable Canvas row reads on
// while Canvas is forced off.
static BOOL lockedRowOn(SGModRow *row) {
    id value = SGLockedFlagValue(row.key, NULL);
    return value ? [value boolValue] != row.forceOff : YES;
}

#pragma mark - the slider row

// On the row's step, counted from its minimum, without the float noise of getting there.
static double snapped(SGModRow *row, double value) {
    if (row.step > 0) value = row.minimum + round(round((value - row.minimum) / row.step) * row.step * 1e6) / 1e6;
    return MAX(row.minimum, MIN(row.maximum, value));
}

// A step at a time for VoiceOver, or a twentieth of the range where the steps are too fine to swipe through.
@interface SGModSlider : UISlider
@property (nonatomic) float spokenStep;
@end

@implementation SGModSlider

- (void)accessibilityIncrement {
    self.value += self.spokenStep;
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (void)accessibilityDecrement {
    self.value -= self.spokenStep;
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

@end

// The Audio effects page's slider row (Shared/AudioEffects/AudioEffectsPage.m), for any page: the title and the
// value over a slider in the accent color, a subtitle between them when there is one, each step stored
// as the thumb reaches it.
@interface SGModSliderCell : UITableViewCell
+ (CGFloat)heightFor:(SGModRow *)row width:(CGFloat)width;
- (void)showRow:(SGModRow *)row;
// The number again, after something else on the page changed it (a Reset row); never under a finger.
- (void)readNumber;
@end

@implementation SGModSliderCell {
    SGModRow *_row;
    UILabel *_title, *_subtitle, *_value;
    SGModSlider *_slider;
    double _shown;
    BOOL _detents;   // few enough steps that the thumb jumps between them as it is dragged
    UIView *_dot;
    UISelectionFeedbackGenerator *_tick;
}

static const CGFloat kSliderTop = 12, kSliderGap = 6, kSliderHeight = 28, kSliderBottom = 10, kNeutralDot = 4;

// The text is as tall as Dynamic Type makes it at the cell's width, less its 16pt sides.
+ (CGFloat)heightFor:(SGModRow *)row width:(CGFloat)width {
    return kSliderTop + SGSliderTextHeight(row.title, row.subtitle, width - 32) + kSliderGap + kSliderHeight + kSliderBottom;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)identifier {
    if (!(self = [super initWithStyle:style reuseIdentifier:identifier])) return nil;
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    _title = [UILabel new];
    _title.isAccessibilityElement = NO;
    _subtitle = [UILabel new];
    _subtitle.isAccessibilityElement = NO;
    _value = [UILabel new];
    _value.textAlignment = NSTextAlignmentRight;
    _value.isAccessibilityElement = NO;
    _slider = [SGModSlider new];
    [_slider addTarget:self action:@selector(moved) forControlEvents:UIControlEventValueChanged];
    [_slider addTarget:self action:@selector(released) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [_slider addTarget:self action:@selector(touched) forControlEvents:UIControlEventTouchDown];
    _dot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kNeutralDot, kNeutralDot)];
    _dot.backgroundColor = SGGrey();
    _dot.layer.cornerRadius = kNeutralDot / 2;
    for (UIView *view in @[_title, _subtitle, _value, _slider, _dot]) [self.contentView addSubview:view];
    return self;
}

- (void)showRow:(SGModRow *)row {
    _row = row;
    _dot.hidden = !row.neutral;
    _title.textColor = SGPagePrimary();
    _subtitle.textColor = _value.textColor = SGGrey();
    _slider.maximumTrackTintColor = SGPageTrack();
    _slider.enabled = YES;   // a row waiting on a switch turns it off again (showWaiting)
    _slider.userInteractionEnabled = YES;
    NSInteger count = row.step > 0 ? (NSInteger)lround((row.maximum - row.minimum) / row.step) : 0;
    _detents = count > 0 && count <= 24;
    _title.font = SGTitleFont();
    _subtitle.font = SGSubtitleFont();
    _value.font = SGMonospacedDigitsFont(SGTitleFont());
    _title.text = row.title;
    _subtitle.text = row.subtitle;
    _subtitle.hidden = !row.subtitle;
    _slider.minimumTrackTintColor = SGAccentFill();
    _slider.minimumValue = (float)row.minimum;
    _slider.maximumValue = (float)row.maximum;
    _slider.spokenStep = (float)(count > 0 && count <= 40 ? row.step : snapped(row, row.minimum + (row.maximum - row.minimum) / 20) - row.minimum);
    _shown = snapped(row, row.number());
    _slider.value = (float)_shown;
    _slider.accessibilityLabel = row.title;
    _slider.accessibilityHint = row.subtitle;
    [self showValue];
}

- (void)showValue {
    _value.text = _row.format ? _row.format(_shown) : [NSString stringWithFormat:@"%g", _shown];
    _slider.accessibilityValue = _value.text;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width, side = 16;
    CGFloat y = SGLayOutSliderText(_title, _value, _subtitle, side, kSliderTop, width - 2 * side);
    _slider.frame = CGRectMake(side, y + kSliderGap, width - 2 * side, kSliderHeight);
    if (!_row.neutral) return;
    CGRect bounds = _slider.bounds;
    CGRect thumb = [_slider thumbRectForBounds:bounds trackRect:[_slider trackRectForBounds:bounds] value:_row.neutral.floatValue];
    _dot.center = CGPointMake(side + CGRectGetMidX(thumb), CGRectGetMaxY(_slider.frame) + kNeutralDot / 2);
}

- (void)touched {
    if (!_row.neutral) return;
    _tick = [UISelectionFeedbackGenerator new];
    [_tick prepare];
}

- (void)moved {
    double value = snapped(_row, _slider.value), neutral = _row.neutral.doubleValue;
    // Three quarters of a step to either side, so the numbers next to it are still in reach.
    BOOL caught = _row.neutral && _slider.isTracking && fabs(_slider.value - neutral) < _row.step * 0.75;
    if (caught) value = neutral;
    if (_detents || caught) _slider.value = (float)value;
    if (value == _shown) return;
    _shown = value;
    if (caught) [_tick selectionChanged];
    if (_row.needsRestart && _row.searchIdentifier) {
        double (^read)(void) = _row.number;
        SGRestartWillChange(_row.searchIdentifier, ^id { return @(read()); });
    }
    if (_row.setNumber) _row.setNumber(value);
    [self showValue];
}

- (void)released {
    [_slider setValue:(float)_shown animated:YES];
}

- (void)readNumber {
    if (!_row.number || _slider.isTracking) return;
    double value = snapped(_row, _row.number());
    if (value == _shown) return;
    _shown = value;
    [_slider setValue:(float)value animated:YES];
    [self showValue];
}

@end

#pragma mark - rows waiting on a switch

// What a disabled control fades to, about the strength of the system's tertiary label.
static void showDim(UITableViewCell *cell, BOOL dim) {
    cell.contentView.alpha = dim ? SGWaitingAlpha : 1;
    SGSetEndAlpha(cell, cell.contentView.alpha);
}

static NSArray<UIView *> *controlsIn(UITableViewCell *cell) {
    NSMutableArray<UIView *> *views = [NSMutableArray arrayWithArray:cell.contentView.subviews];
    if (cell.accessoryView) {
        [views addObject:cell.accessoryView];
        [views addObjectsFromArray:cell.accessoryView.subviews];
    }
    return [views filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(UIView *view, NSDictionary *bindings) {
        return [view isKindOfClass:UIControl.class];
    }]];
}

// A row waiting on a switch reads dimmed, the way a control that is off does, and its own switch, slider or
// button takes no touch, so a tap lands on the row and nudges the switch it waits on instead (-nudgeAt:).
static void showWaiting(UITableViewCell *cell, BOOL waiting, NSString *switchTitle) {
    showDim(cell, waiting);
    cell.accessibilityHint = waiting && switchTitle ? [NSString stringWithFormat:SGL(@"settings.page.waiting.a11y", @"Turn on %@ first."), switchTitle] : nil;
    if (!waiting) return;
    for (UIControl *control in controlsIn(cell)) {
        control.enabled = NO;
        control.userInteractionEnabled = NO;
    }
}

// The row's card turns the gray of a pressed row and fades back to its own over `fade`, after `hold`: how a
// switch to turn on first shows under Reduce Motion, and how a row found by searching shows where it is.
static void light(UITableViewCell *cell, NSTimeInterval hold, NSTimeInterval fade) {
    UIColor *card = cell.backgroundColor;
    cell.backgroundColor = UIColor.systemGray4Color;
    [UIView animateWithDuration:fade delay:hold options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionAllowUserInteraction animations:^{
        cell.backgroundColor = card;
    } completion:nil];
}

#pragma mark - a page that leads with a preview

static const CGFloat kLeadFade = 24;
// The most of the room between the bars a preview may keep: the tallest, Live Activity's, stays on a 6.1-inch iPhone.
static const CGFloat kLeadMost = 0.56;

// The header of such a page. Its lead, the part that stays, goes past the header's foot as the rows scroll, and takes
// the touches there: none reach a row that is under it.
@interface SGLeadHeader : UIView
@property (nonatomic, strong) UIView *lead;
@end

@implementation SGLeadHeader
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    return point.y < MAX(CGRectGetMaxY(self.bounds), CGRectGetMaxY(self.lead.frame));
}
@end

static const CGSize kThumbnail = {34, 46};

#pragma mark - the page

// The rows whose page or section is marked as waiting for a restart. The mark is not shown: the restart bar says it.
static void markRestartRows(NSArray<SGModSection *> *sections, BOOL page) {
    for (SGModSection *section in sections) {
        if (!page && ![section.footer isEqualToString:SGRestartNote]) continue;
        for (SGModRow *row in section.rows) if (!row.appliesAtOnce) row.needsRestart = YES;
        if ([section.footer isEqualToString:SGRestartNote]) section.footer = nil;
    }
}

@implementation SGModPage {
    SGModRow *_picking;   // the picture row a card was tapped on, while the rows that follow come in
    NSArray<SGModSection *> *_sections;
    NSArray<NSArray<SGModRow *> *> *_shown;   // each section's rows that show now (SGModRow.visible)
    UIView *_intro;
    UIView *_footer;
    BOOL _live;
    NSIndexPath *_nudgeAfterScroll;   // the switch a waiting row's tap is scrolling to
    BOOL (^_reveal)(SGModRow *row);
    NSIndexPath *_revealed;           // that row, scrolled to as the page appeared, lit once it has
    BOOL _appeared;
    SGLeadHeader *_header;
    UIView *_preview, *_cover;
    CAGradientLayer *_fade;
    BOOL _pinned;
    UIView *_ring;
    CGFloat _leadY;   // how far the lead has moved down the header to stay in sight
}

- (NSArray<SGModSection *> *)sections {
    return _sections;
}

- (instancetype)initWithTitle:(NSString *)title intro:(NSString *)intro sections:(NSArray<SGModSection *> *)sections footer:(NSString *)footer {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = title;
    _footer = footer ? SGNote(footer) : nil;
    [self updateIntro:intro sections:sections];
    return self;
}

- (void)updateIntro:(NSString *)intro sections:(NSArray<SGModSection *> *)sections {
    _sections = sections;
    BOOL marked = [intro isEqualToString:SGRestartNote];
    markRestartRows(sections, marked);
    _shown = [self rowsToShow];
    _intro = intro && !marked ? SGNote(intro) : nil;
    // Any row with a value, a test of when it shows, a number or a menu keeps a ticker running: a page row's
    // value can move while the page shows (a download's percentage beside the chevron), a row can come or go
    // by itself (a download that finished brings its Remove row), and a Reset row can move a slider.
    _live = NO;
    for (SGModSection *s in sections) for (SGModRow *row in s.rows) _live |= row.value || row.visible || row.number || row.picture;
    if (self.isViewLoaded) {
        if (!self.searchable) self.tableView.tableHeaderView = _intro;
        self.refreshSelector = _live ? @selector(tick) : NULL;
        [self.tableView reloadData];
    }
}

- (NSArray<NSArray<SGModRow *> *> *)rowsToShow {
    NSMutableArray<NSArray<SGModRow *> *> *shown = [NSMutableArray arrayWithCapacity:_sections.count];
    for (SGModSection *s in _sections) {
        NSMutableArray<SGModRow *> *rows = [NSMutableArray arrayWithCapacity:s.rows.count];
        for (SGModRow *row in s.rows) if (!row.visible || row.visible()) [rows addObject:row];
        [shown addObject:rows];
    }
    return shown;
}

// The rows that are to show now fade in where they sit and the others fade out, and whatever came in is
// scrolled toward, by half a screen at most: it opens under the switch that brought it, which may be the page's
// last row, and a long run of rows does not carry the page far from that switch. A section whose rows all go takes its heading and note with it, and
// they come back with its first row, so the whole section is faded rather than its rows. Answers whether
// anything moved; `done` runs once it has, and only then. Scrolling happens only when `scroll`: rows that
// come by themselves do not move the page under the eye.
- (BOOL)showRows:(BOOL)scroll waiting:(NSArray<NSIndexPath *> *)waiting then:(void (^)(void))done {
    NSArray<NSArray<SGModRow *> *> *next = [self rowsToShow];
    if ([next isEqualToArray:_shown]) return NO;
    NSMutableArray<NSIndexPath *> *gone = [NSMutableArray array], *coming = [NSMutableArray array];
    NSMutableIndexSet *flipped = [NSMutableIndexSet indexSet];
    [_sections enumerateObjectsUsingBlock:^(SGModSection *s, NSUInteger section, BOOL *stop) {
        NSArray<SGModRow *> *before = self->_shown[section], *after = next[section];
        if ((before.count == 0) != (after.count == 0)) {
            [flipped addIndex:section];
            for (NSUInteger i = 0; i < after.count; i++) [coming addObject:[NSIndexPath indexPathForRow:(NSInteger)i inSection:(NSInteger)section]];
            return;
        }
        [before enumerateObjectsUsingBlock:^(SGModRow *row, NSUInteger i, BOOL *stop) {
            if (![after containsObject:row]) [gone addObject:[NSIndexPath indexPathForRow:(NSInteger)i inSection:(NSInteger)section]];
        }];
        [after enumerateObjectsUsingBlock:^(SGModRow *row, NSUInteger i, BOOL *stop) {
            if (![before containsObject:row]) [coming addObject:[NSIndexPath indexPathForRow:(NSInteger)i inSection:(NSInteger)section]];
        }];
    }];
    NSPredicate *notFlipped = [NSPredicate predicateWithBlock:^BOOL(NSIndexPath *path, NSDictionary *bindings) {
        return ![flipped containsIndex:(NSUInteger)path.section];
    }];
    UITableView *table = self.tableView;
    [table performBatchUpdates:^{
        self->_shown = next;
        // A section is reloaded whole, or its rows moved, never both in one batch.
        [table reloadSections:flipped withRowAnimation:UITableViewRowAnimationFade];
        // Reload surviving dependents in the same pre-update coordinates as the deletions.
        NSMutableArray *survivors = [waiting mutableCopy];
        [survivors removeObjectsInArray:gone];
        if (survivors.count) [table reloadRowsAtIndexPaths:[survivors filteredArrayUsingPredicate:notFlipped] withRowAnimation:UITableViewRowAnimationFade];
        [table deleteRowsAtIndexPaths:[gone filteredArrayUsingPredicate:notFlipped] withRowAnimation:UITableViewRowAnimationFade];
        [table insertRowsAtIndexPaths:[coming filteredArrayUsingPredicate:notFlipped] withRowAnimation:UITableViewRowAnimationFade];
    } completion:^(BOOL finished) {
        if (scroll && coming.count) {
            CGRect rows = CGRectNull;
            for (NSIndexPath *path in coming) rows = CGRectUnion(rows, [table rectForRowAtIndexPath:path]);
            [self scrollToward:rows];
        }
        self->_picking = nil;
        if (done) done();
    }];
    return YES;
}

// What covers the table: the bars, and the preview with its fade while it is pinned.
- (UIEdgeInsets)rowInsets {
    UIEdgeInsets inset = self.tableView.adjustedContentInset;
    if (_pinned) inset.top += _header.lead.bounds.size.height + kLeadFade;
    return inset;
}

// The nearest offset to `y` the content reaches.
- (CGFloat)offsetWithin:(CGFloat)y {
    UITableView *table = self.tableView;
    UIEdgeInsets inset = table.adjustedContentInset;
    CGFloat most = MAX(-inset.top, table.contentSize.height + inset.bottom - table.bounds.size.height);
    return MAX(-inset.top, MIN(y, most));
}

// By as much as brings `rows` into view, but half the room at most either way, and never past the content or past the
// picture row whose pick they came with: the next pick is on it.
- (void)scrollToward:(CGRect)rows {
    UIEdgeInsets inset = self.rowInsets;
    CGFloat limit = (self.tableView.bounds.size.height - inset.top - inset.bottom) / 2;
    NSIndexPath *picking = _picking ? [self pathOfRow:_picking] : nil;
    if (picking) {
        CGFloat above = CGRectGetMinY([self.tableView rectForRowAtIndexPath:picking]) - (self.tableView.contentOffset.y + inset.top);
        limit = MAX(0, MIN(limit, above));
    }
    [self bring:rows within:limit];
}

// Answers whether the table scrolls.
- (BOOL)bring:(CGRect)rows within:(CGFloat)limit {
    UITableView *table = self.tableView;
    UIEdgeInsets inset = self.rowInsets;
    CGFloat room = table.bounds.size.height - inset.top - inset.bottom;
    CGFloat top = table.contentOffset.y + inset.top, bottom = top + room, move = 0;
    if (CGRectGetMaxY(rows) > bottom) move = MIN(CGRectGetMaxY(rows) - bottom, CGRectGetMinY(rows) - top);
    else if (CGRectGetMinY(rows) < top) move = CGRectGetMinY(rows) - top;
    CGFloat y = [self offsetWithin:table.contentOffset.y + MAX(-limit, MIN(move, limit))];
    if (fabs(y - table.contentOffset.y) < 1) return NO;
    [table setContentOffset:CGPointMake(table.contentOffset.x, y) animated:YES];
    return YES;
}

- (void)refreshVisibility {
    [self showRows:YES waiting:nil then:nil];
}

// The switch row a row waits on, among this page's rows.
- (SGModRow *)switchFor:(SGModRow *)row {
    if (!row.waitsOn) return nil;
    for (SGModSection *s in _sections) for (SGModRow *other in s.rows) {
        if (other != row && [other.key isEqualToString:row.waitsOn]) return other;
    }
    return nil;
}

// Up the chain of switches a row waits on: the link (the row itself or a switch above it) whose own switch
// is off, the highest one when several are, or nil when every switch above is on.
- (SGModRow *)waitingLinkFor:(SGModRow *)row {
    NSMutableSet<NSString *> *seen = [NSMutableSet set];
    SGModRow *link = nil;
    while (row.waitsOn && ![seen containsObject:row.waitsOn]) {
        [seen addObject:row.waitsOn];
        SGModRow *parent = [self switchFor:row];
        if (SGFlag(row.waitsOn, parent.defaultOn) == parent.inverted) link = row;
        row = parent;
    }
    return link;
}

- (BOOL)isWaiting:(SGModRow *)row {
    return (row.lacks && row.lacks()) || [self waitingLinkFor:row] != nil;
}

- (BOOL)isDimmed:(SGModRow *)row {
    if (!row.dimsWithout) return NO;
    for (SGModSection *section in _sections) for (SGModRow *on in section.rows) {
        if ([on.key isEqualToString:row.dimsWithout]) return SGFlag(on.key, on.defaultOn) == on.inverted;
    }
    return NO;
}

// The switch to turn on first: the off one highest up the chain the row waits on.
- (SGModRow *)blockingSwitchFor:(SGModRow *)row {
    return [self switchFor:[self waitingLinkFor:row]];
}

// Whether a row waits on the switch with this key, directly or through switches that wait on it.
- (BOOL)row:(SGModRow *)row waitsOnKey:(NSString *)key {
    NSMutableSet<NSString *> *seen = [NSMutableSet set];
    while (row.waitsOn && ![seen containsObject:row.waitsOn]) {
        if ([row.waitsOn isEqualToString:key]) return YES;
        [seen addObject:row.waitsOn];
        row = [self switchFor:row];
    }
    return NO;
}

- (NSIndexPath *)pathOfRow:(SGModRow *)row {
    for (NSUInteger section = 0; section < _shown.count; section++) {
        NSUInteger index = [_shown[section] indexOfObjectIdenticalTo:row];
        if (index != NSNotFound) return [NSIndexPath indexPathForRow:(NSInteger)index inSection:(NSInteger)section];
    }
    return nil;
}

// A tap on a row waiting on a switch: the switch is brought into view if it is not, then nudged.
- (void)nudgeSwitchFor:(SGModRow *)row {
    NSIndexPath *path = [self pathOfRow:[self blockingSwitchFor:row]];
    if (!path) return;
    UITableView *table = self.tableView;
    if ([self bring:[table rectForRowAtIndexPath:path] within:CGFLOAT_MAX]) _nudgeAfterScroll = path;
    else [self nudgeAt:path];
}

- (void)scrollViewDidEndScrollingAnimation:(UIScrollView *)scrollView {
    NSIndexPath *path = _nudgeAfterScroll;
    _nudgeAfterScroll = nil;
    if (path) [self nudgeAt:path];
}

// The switch leans 6pt toward on and settles back, with a light tap, so the eye and the finger find what to
// turn on first. Each nudge starts from wherever the last one has the switch, so taps in a row never jump it.
// With Reduce Motion nothing moves: the switch's row lights up for a moment instead.
- (void)nudgeAt:(NSIndexPath *)path {
    UITableViewCell *cell = [self.tableView cellForRowAtIndexPath:path];
    UIView *toggle = controlsIn(cell).lastObject;
    if (!toggle) return;
    [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
    UIAccessibilityPostNotification(UIAccessibilityLayoutChangedNotification, toggle);
    if (UIAccessibilityIsReduceMotionEnabled()) {
        light(cell, 0.1, 0.4);
        return;
    }
    BOOL rtl = [UIView userInterfaceLayoutDirectionForSemanticContentAttribute:toggle.semanticContentAttribute] == UIUserInterfaceLayoutDirectionRightToLeft;
    UIViewPropertyAnimator *lean = [[UIViewPropertyAnimator alloc] initWithDuration:0.12 controlPoint1:CGPointMake(0.23, 1) controlPoint2:CGPointMake(0.32, 1) animations:^{
        toggle.transform = CGAffineTransformMakeTranslation(rtl ? -6 : 6, 0);
    }];
    [lean addCompletion:^(UIViewAnimatingPosition position) {
        UIViewPropertyAnimator *back = [[UIViewPropertyAnimator alloc] initWithDuration:0.4 dampingRatio:0.6 animations:^{
            toggle.transform = CGAffineTransformIdentity;
        }];
        [back startAnimation];
    }];
    [lean startAnimation];
}

// The row a switch or an ⓘ belongs to, by the cell it sits in: rows coming and going move the rows under
// them, so a position remembered when the cell was made may be stale.
- (NSIndexPath *)pathOf:(UIView *)control {
    UIView *view = control;
    while (view && ![view isKindOfClass:UITableViewCell.class]) view = view.superview;
    return view ? [self.tableView indexPathForCell:(UITableViewCell *)view] : nil;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.tableHeaderView = _intro;
    self.tableView.tableFooterView = _footer;
    if (self.searchable) {
        _intro = nil;
        SGSettingsSearchAttach(self);
    }
}

- (void)revealRowTitled:(NSString *)title {
    [self revealRowTitled:title identifier:nil];
}

- (void)revealRowTitled:(NSString *)title identifier:(NSString *)identifier {
    _reveal = ^BOOL(SGModRow *row) {
        return identifier ? [identifier isEqualToString:row.searchIdentifier ?: row.key] : [title isEqualToString:row.title];
    };
    if (!_appeared || !self.viewIfLoaded.window) return;
    [self scrollToReveal];
    [self lightRevealed];
}

// The row is put in the middle of the page before the page shows, so the push does not end on a jump.
- (void)scrollToReveal {
    BOOL (^matches)(SGModRow *) = _reveal;
    _reveal = nil;
    _revealed = nil;
    if (!matches) return;
    for (NSUInteger section = 0; section < _shown.count && !_revealed; section++) {
        [_shown[section] enumerateObjectsUsingBlock:^(SGModRow *row, NSUInteger i, BOOL *stop) {
            if (!matches(row)) return;
            self->_revealed = [NSIndexPath indexPathForRow:(NSInteger)i inSection:(NSInteger)section];
            *stop = YES;
        }];
    }
    if (!_revealed) return;
    [self.tableView layoutIfNeeded];
    [self.tableView scrollToRowAtIndexPath:_revealed atScrollPosition:UITableViewScrollPositionMiddle animated:NO];
    if (_pinned) {
        UITableView *table = self.tableView;
        CGRect shown = UIEdgeInsetsInsetRect(table.bounds, self.rowInsets);
        CGFloat y = table.contentOffset.y + CGRectGetMidY([table rectForRowAtIndexPath:_revealed]) - CGRectGetMidY(shown);
        table.contentOffset = CGPointMake(table.contentOffset.x, [self offsetWithin:y]);
    }
}

- (void)lightRevealed {
    NSIndexPath *path = _revealed;
    _revealed = nil;
    if (!path) return;
    [self.tableView layoutIfNeeded];
    UITableViewCell *cell = [self.tableView cellForRowAtIndexPath:path];
    if (!cell) return;
    UIView *mark = [[UIView alloc] initWithFrame:cell.bounds];
    mark.backgroundColor = [SGAccentMark() colorWithAlphaComponent:0.14];
    mark.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    mark.userInteractionEnabled = NO;
    [cell addSubview:mark];
    [UIView animateWithDuration:0.30 delay:0.55 options:UIViewAnimationOptionAllowUserInteraction animations:^{
        mark.alpha = 0;
    } completion:^(BOOL finished) { [mark removeFromSuperview]; }];
    UIAccessibilityPostNotification(UIAccessibilityLayoutChangedNotification, cell);
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (_reveal) [self scrollToReveal];
    [self lightRevealed];
}

- (void)viewIsAppearing:(BOOL)animated {
    [super viewIsAppearing:animated];
    _appeared = YES;
    if (self.searchable) [SGSettingsSearchField(self) showBar:YES];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    if (!self.searchable) return;
    SGSettingsResults *results = SGSettingsSearchField(self);
    results.active = NO;
    [results showBar:NO];
}

- (void)leadWithPreview:(UIView *)preview below:(NSArray<UIView *> *)below {
    _preview = preview;
    _header = [SGLeadHeader new];
    for (UIView *view in below) [_header addSubview:view];
    _header.lead = [UIView new];
    [_header addSubview:_header.lead];
    // Behind the preview, and on up over what the bar leaves clear.
    _cover = [UIView new];
    _cover.backgroundColor = SGPageBackground();
    [_header.lead addSubview:_cover];
    _fade = [CAGradientLayer layer];
    _fade.colors = @[(id)SGPageBackground().CGColor, (id)[SGPageBackground() colorWithAlphaComponent:0].CGColor];
    _fade.opacity = 0;
    _fade.actions = @{@"position": NSNull.null, @"bounds": NSNull.null, @"opacity": NSNull.null};
    [_header.lead.layer addSublayer:_fade];
    [_header.lead addSubview:preview];
    self.tableView.tableHeaderView = _header;
}

- (CGFloat)layOutHeaderForWidth:(CGFloat)width {
    UIEdgeInsets margins = self.tableView.layoutMargins, sides = SGPageColumnSides(self.tableView);
    _preview.layoutMargins = UIEdgeInsetsMake(0, margins.left - sides.left, 0, margins.right - sides.right);
    CGFloat height = [_preview sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height;
    _preview.frame = CGRectMake(0, 0, width, height);
    return height;
}

// The header keeps the height it is given, so it is sized here and handed back to the table only when that changes: a
// table header set on every pass lays the table out again forever.
- (void)fitHeader {
    UITableView *table = self.tableView;
    CGFloat width = table.bounds.size.width;
    if (width <= table.layoutMargins.left + table.layoutMargins.right) return;
    CGSize size = CGSizeMake(width, [self layOutHeaderForWidth:width]);
    CGSize lead = CGSizeMake(width, CGRectGetMaxY(_preview.frame));
    if (!CGSizeEqualToSize(_header.lead.bounds.size, lead)) {
        _header.lead.frame = CGRectMake(0, _leadY, lead.width, lead.height);
        _cover.frame = CGRectMake(0, -table.bounds.size.height, lead.width, table.bounds.size.height + lead.height);
        _fade.frame = CGRectMake(0, lead.height, lead.width, kLeadFade);
    }
    if (CGSizeEqualToSize(_header.bounds.size, size)) return;
    _header.frame = (CGRect){CGPointZero, size};
    table.tableHeaderView = _header;
}

- (void)ringInPreview:(UIView *(^)(void))part {
    [_ring removeFromSuperview];
    UIView *ring = _ring = [UIView new];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SGModPage *page = weakSelf;
        if (!page || page->_ring != ring) return;
        UIView *lead = page->_header.lead, *view = part();
        if (!view.window || ![view isDescendantOfView:lead]) return;
        ring.frame = CGRectInset([lead convertRect:view.bounds fromView:view], -5, -5);
        ring.userInteractionEnabled = NO;
        ring.layer.borderWidth = 2;
        ring.layer.borderColor = SGAccentMark().CGColor;
        ring.layer.cornerRadius = MIN(MAX(view.layer.cornerRadius, 3) + 5, ring.bounds.size.height / 2);
        ring.layer.cornerCurve = kCACornerCurveContinuous;
        ring.alpha = 0;
        [lead addSubview:ring];
        [UIView animateWithDuration:0.15 animations:^{ ring.alpha = 1; } completion:^(BOOL shown) {
            [UIView animateWithDuration:0.15 delay:0.6 options:UIViewAnimationOptionCurveEaseOut animations:^{ ring.alpha = 0; }
                             completion:^(BOOL gone) { [ring removeFromSuperview]; }];
        }];
    });
}

- (BOOL)previewStays {
    if (UIAccessibilityIsVoiceOverRunning() || UIAccessibilityIsSwitchControlRunning()) return NO;
    // The restart bar's room counts as the rows', so its coming and going never lets the preview go.
    UITableView *table = self.tableView;
    CGFloat room = table.bounds.size.height - table.adjustedContentInset.top - table.adjustedContentInset.bottom + SGRestartBarRoom(table);
    return _header.lead.bounds.size.height <= room * kLeadMost;
}

// Runs on every layout pass, so on every frame the table scrolls: moves the lead down the header by as much as the
// header has gone up.
- (void)placeLead {
    UITableView *table = self.tableView;
    CGFloat y = _pinned ? MAX(0, table.contentOffset.y + table.adjustedContentInset.top) : 0;
    if (y != _leadY) {
        _leadY = y;
        CGRect frame = _header.lead.frame;
        frame.origin.y = y;
        _header.lead.frame = frame;
        _fade.opacity = (float)MIN(1, y / kLeadFade);
    }
    if (y == 0) return;
    // The table adds the rows and their headers wherever it likes among its views; the pinned Back and the scroll
    // indicators stay over the header.
    for (UIView *view in table.subviews.reverseObjectEnumerator) {
        if (view == _header) return;
        if (![view isKindOfClass:UITableViewCell.class] && view.class != UIView.class) continue;
        [table bringSubviewToFront:_header];
        if (SGSettingsBarLayout) SGSettingsBarLayout(self);
        return;
    }
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    if (_intro) SGFitNote(self.tableView, _intro, 24, 0);
    if (_footer) SGFitNote(self.tableView, _footer, 8, 24);
    if (_header) [self fitHeader];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (self.searchable) [SGSettingsSearchField(self) layoutSearch];
    else SGInsetForBars(self.tableView);
    if (!_header) return;
    _pinned = [self previewStays];
    UITableView *table = self.tableView;
    UIEdgeInsets indicator = table.verticalScrollIndicatorInsets;
    CGFloat top = _pinned ? _header.lead.bounds.size.height : 0;
    if (indicator.top != top) {
        indicator.top = top;
        table.verticalScrollIndicatorInsets = indicator;
    }
    // The system's blur under the bar would take the top of the pinned preview with it.
    if (@available(iOS 26.0, *)) {
        if (table.topEdgeEffect.hidden != _pinned) table.topEdgeEffect.hidden = _pinned;
    }
    [self placeLead];
}

- (void)viewWillAppear:(BOOL)animated {
    NSIndexPath *left = self.tableView.indexPathForSelectedRow;
    [super viewWillAppear:animated];
    if (self.searchable && _appeared) {
        // Reloading the root replaces measured offscreen heights with estimates, moving the end of the list.
        [self tick];
        // Search can visit a page without tapping its row, even one prefetched just outside the screen.
        for (NSArray *rows in _shown) for (SGModRow *row in rows) {
            if (row.markedNewAs && !isNew(row.markedNewAs))
                dropNew([self.tableView cellForRowAtIndexPath:[self pathOfRow:row]], row);
        }
    } else {
        _shown = [self rowsToShow];
        [self.tableView reloadData];
    }
    [self scrollToReveal];
    // The row the page left through stays lit under the slide back and fades with it.
    if (left && left.section < self.tableView.numberOfSections && left.row < [self.tableView numberOfRowsInSection:left.section]) {
        [self.tableView selectRowAtIndexPath:left animated:NO scrollPosition:UITableViewScrollPositionNone];
        void (^fade)(id) = ^(id context) { [self.tableView deselectRowAtIndexPath:left animated:YES]; };
        if (![self.transitionCoordinator animateAlongsideTransition:fade completion:^(id<UIViewControllerTransitionCoordinatorContext> context) {
            if (context.isCancelled) [self.tableView selectRowAtIndexPath:left animated:NO scrollPosition:UITableViewScrollPositionNone];
        }]) fade(nil);
    }
    // The counters climb while the page is open; the labels are written straight into the cells so
    // that a reload never lands under a switch being dragged. SGPage owns their foreground clock.
    self.refreshSelector = _live ? @selector(tick) : NULL;
}

// Each second: the rows that come and go by themselves, then every value, slider and menu in view.
- (void)tick {
    [self showRows:NO waiting:nil then:nil];
    [self readValues];
    for (UITableViewCell *cell in self.tableView.visibleCells) {
        NSIndexPath *path = [self.tableView indexPathForCell:cell];
        if (!path) continue;
        SGModRow *row = [self rowAt:path];
        if ([cell isKindOfClass:SGModSliderCell.class]) [(SGModSliderCell *)cell readNumber];
        UIButton *menu = (UIButton *)SGEndWithoutInfo(cell.accessoryView);
        if (row.menu && [menu isKindOfClass:UIButton.class] && ![menu.accessibilityValue isEqualToString:row.value()] && !menu.isTracking) {
            [self setEnd:[self menuButtonFor:row] of:cell row:row];
        }
    }
}

static BOOL sameText(NSString *a, NSString *b) {
    return a == b || [a isEqualToString:b];
}

- (void)readValues {
    for (UITableViewCell *cell in self.tableView.visibleCells) {
        NSIndexPath *path = [self.tableView indexPathForCell:cell];
        if (!path) continue;   // a row fading out
        SGModRow *row = [self rowAt:path];
        if ([cell isKindOfClass:SGPictureCell.class]) {
            [(SGPictureCell *)cell readSegment];
            continue;
        }
        if (SGAccessibilityTextSize() && row.value && !row.number
            && [cell.contentConfiguration isKindOfClass:UIListContentConfiguration.class]) {
            UIListContentConfiguration *content = (UIListContentConfiguration *)cell.contentConfiguration;
            NSString *text = stackedValue(row);
            if (sameText(content.secondaryText, text)) continue;
            content.secondaryText = text;
            cell.contentConfiguration = content;
            speakNew(cell, row, content);
            continue;
        }
        UIView *end = SGEndWithoutInfo(cell.accessoryView);
        if (row.readSwitch && [end isKindOfClass:UISwitch.class]) {
            UISwitch *toggle = (UISwitch *)end;
            if (!toggle.tracking) toggle.on = row.readSwitch();
            continue;
        }
        if ((row.page || (row.action && row.actionStyle == SGActionStyleEdit)) && row.value) {
            NSString *text = row.value();
            UILabel *shown = (UILabel *)end.subviews.firstObject;
            if (![shown isKindOfClass:UILabel.class] || sameText(shown.text, text)) continue;
            [self setEnd:SGValueAndChevron(text) of:cell row:row];
            continue;
        }
        if (row.swatch) {
            UILabel *shown = (UILabel *)end.subviews.lastObject;
            NSString *text = row.value ? row.value() : nil;
            if ([shown isKindOfClass:UILabel.class] && !sameText(shown.text, text)) [self setEnd:valueView(row) of:cell row:row];
            continue;
        }
        UILabel *label = (UILabel *)end;
        if (!row.value || row.page || ![label isKindOfClass:UILabel.class]) continue;
        NSString *text = row.value();
        if (sameText(label.text, text)) continue;
        [self setEnd:SGValueLabel(text) of:cell row:row];
    }
}

- (SGModRow *)rowAt:(NSIndexPath *)path {
    NSArray<SGModRow *> *rows = _shown[(NSUInteger)path.section];
    return (NSUInteger)path.row < rows.count ? rows[(NSUInteger)path.row] : nil;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)table {
    return (NSInteger)_sections.count;
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)_shown[(NSUInteger)section].count;
}

// Sliders and picture rows are laid out by hand.
- (CGFloat)tableView:(UITableView *)table heightForRowAtIndexPath:(NSIndexPath *)path {
    SGModRow *row = [self rowAt:path];
    CGFloat width = table.bounds.size.width - table.layoutMargins.left - table.layoutMargins.right;
    if (row.number) return [SGModSliderCell heightFor:row width:width];
    if (row.picture) return [SGPictureCell heightFor:row width:width];
    return UITableViewAutomaticDimension;
}

// A section with no row showing has no heading, note or gap: they would sit over no card.
- (BOOL)isEmpty:(NSInteger)section {
    return _shown[(NSUInteger)section].count == 0;
}

- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    NSString *title = _sections[(NSUInteger)section].title;
    return title && ![self isEmpty:section] ? SGSectionHeader(table, title) : nil;
}

- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section {
    if ([self isEmpty:section]) return CGFLOAT_MIN;
    return _sections[(NSUInteger)section].title ? SGSectionHeaderHeight() : SGSectionGap;
}

- (UIView *)tableView:(UITableView *)table viewForFooterInSection:(NSInteger)section {
    NSString *footer = _sections[(NSUInteger)section].footer;
    return footer && ![self isEmpty:section] ? SGSectionFooter(table, footer) : nil;
}

- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section {
    NSString *footer = _sections[(NSUInteger)section].footer;
    return footer && ![self isEmpty:section] ? SGSectionFooterHeight(table, footer) : CGFLOAT_MIN;
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    SGModRow *row = [self rowAt:path];
    if (row.cell) {
        UITableViewCell *cell = row.cell(table);
        if (row.dimsWithout || row.lacks) {
            BOOL unavailable = row.lacks && row.lacks();
            showDim(cell, unavailable || [self isDimmed:row]);
            if (row.lacks) cell.userInteractionEnabled = !unavailable;
        }
        return cell;
    }
    if (row.number) {
        SGModSliderCell *cell = [table dequeueReusableCellWithIdentifier:@"slider"] ?: [[SGModSliderCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"slider"];
        cell.backgroundColor = SGCardBackground();
        [cell showRow:row];
        showWaiting(cell, [self isWaiting:row], [self blockingSwitchFor:row].title);
        if ([self isDimmed:row]) showDim(cell, YES);
        return cell;
    }
    if (row.picture) {
        SGPictureCell *cell = [table dequeueReusableCellWithIdentifier:@"picture"] ?: [[SGPictureCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"picture"];
        cell.backgroundColor = SGCardBackground();
        BOOL waiting = [self isWaiting:row];
        [cell showRow:row waiting:waiting];
        showWaiting(cell, waiting, [self blockingSwitchFor:row].title);
        if ([self isDimmed:row]) showDim(cell, YES);
        __weak typeof(self) weakSelf = self;
        cell.picked = ^{
            [weakSelf readValues];   // another row's pictures may follow this one
            [weakSelf showRowsPickedOn:row];
        };
        return cell;
    }
    // A checked row's cells set their own accessory and traits, which no other row resets.
    UITableViewCell *cell = SGDequeueCell(table, row.checked ? @"checked" : @"row");
    SGFillCell(cell, row.title, row.subtitle, titleColor(row), row.symbol);
    UIListContentConfiguration *content = (UIListContentConfiguration *)cell.contentConfiguration;
    if (SGAccessibilityTextSize() && row.value) content.secondaryText = stackedValue(row);
    if (row.color) content.secondaryTextProperties.color = row.color;
    BOOL tile = row.symbol && !row.color && self.tiles;
    if (tile) content.image = row.tileImage ?: (row.tint ? SGTileImageTinted(row.symbol, row.tint) : SGTileImage(row.symbol));
    else if (row.showsSymbol) {
        content.image = [UIImage systemImageNamed:row.symbol withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:15 weight:UIImageSymbolWeightRegular]];
        content.imageProperties.tintColor = [SGPagePrimary() colorWithAlphaComponent:0.85];
        content.imageProperties.reservedLayoutSize = CGSizeMake(22, 0);
        content.imageToTextPadding = 12;
    } else if (!row.color) content.image = nil;
    CGFloat inset = tile ? SGTileRowInset : row.showsSymbol ? 50 : row.symbol && row.color ? 48 : 16;
    if (row.thumbnail) {
        UIImage *thumbnail = row.drawn[@"thumbnail"];
        if (!thumbnail) row.drawn[@"thumbnail"] = thumbnail = row.thumbnail(kThumbnail);
        content.image = thumbnail;
        content.imageToTextPadding = 13;
        inset = 16 + kThumbnail.width + 13;
    }
    showNew(cell, row, content);
    cell.contentConfiguration = content;
    SGSeparatorFrom(cell, inset);

    if (row.key || row.readSwitch) {
        BOOL locked = flagRowLocked(row);
        // A lock that beats an override shows over one; the others give way to it.
        BOOL beats = NO;
        if (locked) SGLockedFlagValue(row.key, &beats);
        BOOL showsLock = locked && (beats || !SGFlagOverride(row.key));
        BOOL on = row.readSwitch ? row.readSwitch()
            : (row.flag ? (showsLock ? lockedRowOn(row) : flagRowOn(row)) : SGFlag(row.key, row.defaultOn)) != row.inverted;
        UIControl *toggle;
        if (row.glows) {
            SGGlowSwitch *glow = [SGGlowSwitch new];
            glow.on = on;
            glow.accessibilityLabel = spokenTitle(row);
            toggle = glow;
        } else {
            UISwitch *plain = [UISwitch new];
            plain.onTintColor = SGAccentFill();
            plain.on = on;
            toggle = plain;
        }
        toggle.enabled = !locked;
        // A disabled switch would swallow the tap; letting it through is what gets the row asked.
        toggle.userInteractionEnabled = !locked;
        [toggle addTarget:self action:@selector(toggled:) forControlEvents:UIControlEventValueChanged];
        [self setEnd:toggle of:cell row:row];
        cell.selectionStyle = locked ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
    } else if (row.page || (row.action && row.actionStyle == SGActionStyleEdit)) {
        [self setEnd:row.value && !SGAccessibilityTextSize() ? SGValueAndChevron(row.value()) : SGChevronView() of:cell row:row];
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    } else if (row.menu) {
        [self setEnd:[self menuButtonFor:row] of:cell row:row];
    } else if (row.value) {
        [self setEnd:SGAccessibilityTextSize() ? nil : valueView(row) of:cell row:row];
        cell.selectionStyle = row.action ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
    } else if (row.action) {
        [self setEnd:row.actionStyle == SGActionStyleLeave ? SGOutsideArrow() : nil of:cell row:row];
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    }
    if (row.checked) {
        BOOL checked = row.checked();
        // SGChoicePage's checkmark.
        UIImageView *tick = checked ? SGSymbolView(@"checkmark", 13, UIImageSymbolWeightSemibold, 16) : nil;
        tick.tintColor = SGAccentMark();
        cell.accessoryView = tick;
        cell.accessibilityTraits = UIAccessibilityTraitButton | (checked ? UIAccessibilityTraitSelected : 0);
    }
    BOOL waiting = [self isWaiting:row];
    showWaiting(cell, waiting, [self blockingSwitchFor:row].title);
    if (waiting) cell.selectionStyle = UITableViewCellSelectionStyleNone;
    else if (flagRowLocked(row) || [self isDimmed:row]) showDim(cell, YES);
    return cell;
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    SGModRow *row = [self rowAt:path];
    if ([self isWaiting:row]) {
        [table deselectRowAtIndexPath:path animated:NO];
        if (row.waitsOn) [self nudgeSwitchFor:row];
        return;
    }
    if (flagRowLocked(row)) {
        [table deselectRowAtIndexPath:path animated:YES];
        [self explainLock];
        return;
    }
    // A switch is seen when it is flipped and a menu when it is picked from, not when their row is touched.
    if (!row.key && !row.readSwitch && !row.menu && markSeen(row.markedNewAs)) dropNew([table cellForRowAtIndexPath:path], row);
    if (row.page) SGShowPage(self,row.page());
    if (!row.action) return;
    row.action();
    [table deselectRowAtIndexPath:path animated:YES];
    [self readValues];
}

- (void)showRowsPickedOn:(SGModRow *)row {
    _picking = row;
    if (![self showRows:YES waiting:nil then:nil]) _picking = nil;
}

// A menu row's value as a pop-up button, the way Settings draws one: the name in gray over the up and down
// chevrons, the menu opening on the first touch and anchored to the button, so it points at the row on iPad.
// A pick runs the row's block and every row is read again, the ones that follow from it with it.
- (UIButton *)menuButtonFor:(SGModRow *)row {
    NSString *current = row.value();
    NSMutableArray<UIAction *> *items = [NSMutableArray array];
    __weak typeof(self) weakSelf = self;
    [row.menu enumerateObjectsUsingBlock:^(NSString *name, NSUInteger i, BOOL *stop) {
        UIAction *item = [UIAction actionWithTitle:name image:nil identifier:nil handler:^(UIAction *action) {
            markSeen(row.markedNewAs);
            NSString *key = row.menuKey;
            NSInteger fallback = row.menuFallback;
            if (key && row.needsRestart) SGRestartWillChange(key, ^id { return @(SGInt(key, fallback)); });
            else if (row.needsRestart && row.searchIdentifier) SGRestartWillChange(row.searchIdentifier, row.value);
            if (row.willChange) row.willChange();
            if (key) SGSetInt(key, (NSInteger)i);
            if (row.chosen) row.chosen((NSInteger)i);
            void (^reload)(void) = ^{ [weakSelf.tableView reloadData]; };
            if (![weakSelf showRows:YES waiting:nil then:reload]) reload();
        }];
        if (i < row.choiceNotes.count) item.subtitle = row.choiceNotes[i];
        item.state = [name isEqualToString:current] ? UIMenuElementStateOn : UIMenuElementStateOff;
        [items addObject:item];
    }];
    return SGMenuButton(spokenTitle(row), current, items);
}

- (void)setEnd:(UIView *)end of:(UITableViewCell *)cell row:(SGModRow *)row {
    if (row.info || row.looks || row.help) {
        __weak typeof(self) weakSelf = self;
        __weak UITableViewCell *weakCell = cell;
        end = SGWithInfo(end, ^{ [weakSelf infoTapped:(UIButton *)weakCell.accessoryView.subviews.firstObject]; });
    }
    cell.accessoryView = end;
    SGSetEndAlpha(cell, cell.contentView.alpha);
    [cell setNeedsLayout];
}

- (void)infoTapped:(UIButton *)button {
    NSIndexPath *path = [self pathOf:button];
    if (!path) return;
    SGModRow *row = [self rowAt:path];
    if (row.help) {
        row.help();
        return;
    }
    if (row.looks) {
        [self showLooksOf:row from:button];
        return;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:row.title message:row.info preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.ok", @"OK") style:UIAlertActionStyleCancel handler:nil]];
    SGPresentDark(alert);
    [self presentViewController:alert animated:YES completion:nil];
}

// A pick closes the popover and flips the row's own switch, so it is stored, counted and followed as a flip by hand is.
- (void)showLooksOf:(SGModRow *)row from:(UIButton *)button {
    __block NSInteger picked = [self switchOf:row].isOn;
    UIImage *(^looks)(BOOL, CGSize) = row.looks;
    SGModRow *pictures = SGPictureRow(nil, @[SGL(@"common.off", @"Off"), SGL(@"common.on", @"On")], ^NSInteger { return picked; }, ^(NSInteger index) { picked = index; },
                                      ^UIImage *(NSInteger index, CGSize size) { return looks(index == 1, size); });
    SGPictureCell *cell = [[SGPictureCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.backgroundColor = UIColor.clearColor;
    [cell showRow:pictures waiting:NO];
    cell.accessibilityHint = row.title;   // seen, the arrow says which row this is
    UIViewController *panel = [UIViewController new];
    CGFloat width = [SGPictureCell widthFor:pictures];
    panel.preferredContentSize = CGSizeMake(width, [SGPictureCell heightFor:pictures width:width]);
    cell.translatesAutoresizingMaskIntoConstraints = NO;
    [panel.view addSubview:cell];
    UILayoutGuide *room = panel.view.safeAreaLayoutGuide;   // leaves out the arrow
    [NSLayoutConstraint activateConstraints:@[
        [cell.topAnchor constraintEqualToAnchor:room.topAnchor], [cell.bottomAnchor constraintEqualToAnchor:room.bottomAnchor],
        [cell.leadingAnchor constraintEqualToAnchor:room.leadingAnchor], [cell.trailingAnchor constraintEqualToAnchor:room.trailingAnchor],
    ]];
    __weak typeof(self) weakSelf = self;
    __weak UIViewController *weakPanel = panel;
    cell.picked = ^{
        weakPanel.view.userInteractionEnabled = NO;   // a second tap while it closes
        [weakPanel.presentingViewController dismissViewControllerAnimated:YES completion:^{
            UISwitch *toggle = [weakSelf switchOf:row];
            if (toggle.isOn == picked) return;
            [toggle setOn:picked animated:YES];
            [toggle sendActionsForControlEvents:UIControlEventValueChanged];
        }];
    };
    SGPresentPopover(panel, button);
}

// The switch of a row on screen.
- (UISwitch *)switchOf:(SGModRow *)row {
    NSIndexPath *path = [self pathOfRow:row];
    UITableViewCell *cell = path ? [self.tableView cellForRowAtIndexPath:path] : nil;
    return cell ? (UISwitch *)controlsIn(cell).lastObject : nil;
}

// A UISwitch or an SGGlowSwitch, both answering isOn.
- (void)toggled:(UIControl *)toggle {
    BOOL on = [(UISwitch *)toggle isOn];
    NSIndexPath *path = [self pathOf:toggle];
    if (!path) return;
    SGModRow *row = [self rowAt:path];
    if (markSeen(row.markedNewAs)) dropNew([self.tableView cellForRowAtIndexPath:path], row);
    NSString *key = row.key;
    BOOL fallback = row.defaultOn;
    if (row.needsRestart && row.readSwitch && (key || row.searchIdentifier)) {
        BOOL (^read)(void) = row.readSwitch;
        SGRestartWillChange(key ?: row.searchIdentifier, ^id { return @(read()); });
    } else if (row.needsRestart && !row.flag && key) SGRestartWillChange(key, ^id { return @(SGFlag(key, fallback)); });
    if (row.willChange) row.willChange();
    if (row.storeSwitch) row.storeSwitch(on);
    else if (row.flag) SGSetFlagOverride(row.key, on != row.inverted ? @(!row.forceOff) : nil);
    else SGSetEnabled(row.key, on != row.inverted);
    if (row.changed) row.changed(on);
    // A glowing switch is let finish its slide before the reload puts a new one in its place; rows coming
    // or going are let finish first too.
    NSTimeInterval wait = [toggle isKindOfClass:SGGlowSwitch.class] ? 0.45 : 0;
    void (^reload)(void) = ^{
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(wait * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [self.tableView reloadData]; });
    };
    NSMutableArray<NSIndexPath *> *waiting = [NSMutableArray array];
    for (NSIndexPath *visible in self.tableView.indexPathsForVisibleRows) {
        SGModRow *other = [self rowAt:visible];
        if ([self row:other waitsOnKey:row.key] || [other.dimsWithout isEqualToString:row.key]) [waiting addObject:visible];
    }
    if (![self showRows:YES waiting:waiting then:row.changed ? reload : nil]) {
        if (waiting.count) [self.tableView reloadRowsAtIndexPaths:waiting withRowAnimation:UITableViewRowAnimationFade];
        if (row.changed) reload();
    }
    if (on && row.warning) [self warn:row];
}

// A locked row will not move, and nothing on it says why.
- (void)explainLock {
    UIAlertController *alert = [UIAlertController
        alertControllerWithTitle:SGL(@"settings.page.locked.alert.title", @"Overridden by another setting")
                         message:SGL(@"settings.page.locked.alert.message", @"Another switch is forcing this flag, so the row shows what it forces instead of taking a value of its own.")
                  preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.ok", @"OK") style:UIAlertActionStyleCancel handler:nil]];
    SGPresentDark(alert);
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)warn:(SGModRow *)row {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:[row.title stringByAppendingString:SGL(@"settings.page.unstable.alert.title", @" is unstable")]
                                                                  message:row.warning
                                                           preferredStyle:UIAlertControllerStyleAlert];
    if (SGRepoURL) [alert addAction:[UIAlertAction actionWithTitle:SGL(@"settings.page.unstable.action.open_github", @"Open GitHub") style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        SGOpenURL(SGRepoURL);
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.ok", @"OK") style:UIAlertActionStyleCancel handler:nil]];
    SGPresentDark(alert);
    [self presentViewController:alert animated:YES completion:nil];
}

@end
