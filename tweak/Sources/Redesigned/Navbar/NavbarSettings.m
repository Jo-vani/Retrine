#import "Core/SGCore.h"
#import "Settings/SGPage.h"
#import "Settings/SGPageStyle.h"
#import "Navbar.h"
#import "NavbarRadio.h"
#import "BarBackdrop.h"
#import "BarTint.h"
#import "BarGeometry.h"
#import "TabBarLegacy.h"
#import "Settings/SGSettingsIndex.h"
#import "Shared/Gestures/TapActions.h"
#import "Shared/Navigation/AddTabSheet.h"
#import "Shared/Navigation/BarTabs.h"
#import "Shared/Navigation/StartPage.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Redesigned/Kit/SGRPagePreview.h"
#import "Redesigned/Theme/AppLook.h"
#import "Redesigned/NowPlayingBar/NowPlayingBar.h"

// What "Add a tab" offers: URIs Spotify's own router resolves to a page of its own, each with the
// name of the SPTEncoreIcon class method that draws its glyph. Playlists was spotify:collection:playlists
// until 0.20, which 9.1.78 knows only from its old iPad sidebar table and has no handler for (#66);
// spotify:playlists is the form its collection URI parser lists, next to spotify:playlists:by-you.
// The picker still asks the dispatcher about each one and leaves out what it has nowhere to send.
static NSArray<NSDictionary *> *tabPresets(void) {
    return @[
        @{SGTabTitle: SGL(@"settings.tabbar.tab.home", @"Home"), SGTabURI: @"spotify:home", SGTabIcon: @"home"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.search", @"Search"), SGTabURI: @"spotify:search", SGTabIcon: @"search"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.library", @"Your Library"), SGTabURI: @"spotify:collection", SGTabIcon: @"collection"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.liked_songs", @"Liked Songs"), SGTabURI: @"spotify:collection:tracks", SGTabIcon: @"heart"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.playlists", @"Playlists"), SGTabURI: @"spotify:playlists", SGTabIcon: @"playlist"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.albums", @"Albums"), SGTabURI: @"spotify:collection:albums", SGTabIcon: @"album"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.artists", @"Artists"), SGTabURI: @"spotify:collection:artists", SGTabIcon: @"artist"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.podcasts", @"Podcasts"), SGTabURI: @"spotify:collection:podcasts", SGTabIcon: @"podcasts"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.audiobooks", @"Audiobooks"), SGTabURI: @"spotify:collection:audiobooks", SGTabIcon: @"audiobook"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.downloads", @"Downloads"), SGTabURI: @"spotify:collection:downloads", SGTabIcon: @"downloaded"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.your_episodes", @"Your Episodes"), SGTabURI: @"spotify:collection:your-episodes", SGTabIcon: @"bookmark"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.browse", @"Browse"), SGTabURI: @"spotify:browse", SGTabIcon: @"browse"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.new_releases", @"New Releases"), SGTabURI: @"spotify:new-releases", SGTabIcon: @"star"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.made_for_you", @"Made For You"), SGTabURI: @"spotify:made-for-you", SGTabIcon: @"user"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.concerts", @"Concerts"), SGTabURI: @"spotify:concerts", SGTabIcon: @"events"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.queue", @"Queue"), SGTabURI: @"spotify:now-playing:queue", SGTabIcon: @"queue"},
        @{SGTabTitle: SGL(@"settings.tabbar.tab.create", @"Create"), SGTabURI: @"spotify:create-menu", SGTabIcon: @"plus"},
    ];
}

NSArray<NSDictionary *> *SGRNavbarShownTabs(void) {
    NSArray *stock = SGRCurrentNavbarStock(NO);
    NSArray *visible = SGRVisibleNavbarGroups(SGRReadNavbarGroups(NSUserDefaults.standardUserDefaults, stock), stock, SGEnabled(SGRKeyNavbar), NULL);
    if (SGRSystemTabBarOn()) visible = SGRSystemTabGroups(visible);
    NSMutableArray<NSDictionary *> *tabs = [NSMutableArray array];
    for (NSArray<NSDictionary *> *group in visible) for (NSDictionary *entry in group) {
        NSString *ident = entry[SGRNavbarID], *uri = entry[SGRNavbarURI];
        NSMutableDictionary *tab = [@{SGBarTabKeyID: uri ? ident : SGBarStockTabID(ident, SGRNavbarStockPage(ident)),
                                      SGBarTabKeyTitle: SGRNavbarEntryTitle(entry) ?: ident} mutableCopy];
        tab[SGBarTabKeyURI] = uri;
        [tabs addObject:tab];
    }
    return tabs;
}

#pragma mark - the preview

// Drawn for a tab neither its own glyph nor a preset's draws.
static NSString *const kUnknownTabSymbol = @"music.note";

// A tab whose glyph is not to be had (Spotify's item not built, or gone since the layout was saved) is drawn with the
// preset for the same page (SGRNavbarSamePage), else for the same name: Spotify's and the mod's languages can differ.
// A tab of Spotify's opens the page its item on the bar opens, else the one its saved label names.
static UIImage *glyphFor(NSDictionary *entry, BOOL active) {
    UIImage *image = SGRNavbarGlyph(entry, active);
    if (image) return image;
    NSString *uri = entry[SGRNavbarURI] ?: SGRNavbarStockPage(entry[SGRNavbarID]);
    NSString *title = SGRNavbarEntryTitle(entry);
    NSDictionary *match = nil;
    for (NSDictionary *preset in tabPresets()) {
        if (!SGRNavbarSamePage(preset[SGTabURI], uri)) continue;
        match = preset;
        break;
    }
    for (NSDictionary *preset in match ? @[] : tabPresets()) {
        if (![preset[SGTabTitle] isEqual:title]) continue;
        match = preset;
        break;
    }
    if (match) {
        NSMutableDictionary *sample = [@{SGRNavbarIcon: match[SGTabIcon]} mutableCopy];
        sample[SGRNavbarIconSet] = match[SGTabIconSet];
        image = SGRNavbarGlyph(sample, active);
        if (image) return image;
    }
    return [UIImage systemImageNamed:kUnknownTabSymbol];
}

@interface SGRTabPreviewControl : UITabBar
@end
@implementation SGRTabPreviewControl {
    SGRLegacyPlatterView *_platter;
}
- (void)refreshTint:(NSNotification *)note {
    if ([note.name isEqual:SGRAccentDidChangeNotification] && !SGHidden(SGRKeyTabTintAccent)) return;
    SGRStyleTabBar(self);
    [self setNeedsLayout];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    if (!SGRUsesLegacyPlatter()) {
        for (UIView *sub in self.subviews)
            if ([NSStringFromClass(sub.class) hasSuffix:@"PlatterView"]) SGRStyleTabPlatter(sub);
        return;
    }
    if (!_platter) { _platter = [SGRLegacyPlatterView new]; [self addSubview:_platter]; }
    [_platter layoutForBar:self];
}
@end

static UITabBar *previewBar(void) {
    UITabBar *bar = [SGRTabPreviewControl new];
    for (NSString *name in @[SGRKeyTabTint, SGRAccentDidChangeNotification, UIAccessibilityReduceTransparencyStatusDidChangeNotification, SGPageThemeDidChange])
        [NSNotificationCenter.defaultCenter addObserver:bar selector:@selector(refreshTint:) name:name object:nil];
    SGRStyleTabBar(bar);
    bar.userInteractionEnabled = NO;
    return bar;
}

// A page's rows behind the preview's bars, so the fade under them has something to darken: a cover and two lines of
// text each, from the top of the preview to its foot.
static const CGFloat kPreviewRow = 44, kPreviewCover = 32, kPreviewTitleBar = 8, kPreviewDetailBar = 6, kPreviewTextGap = 6;
static const CGFloat kPreviewTitleShare = 0.45, kPreviewDetailShare = 0.3;   // of the room beside the cover

@interface SGRBlurMask : UIView
@end

@implementation SGRBlurMask
+ (Class)layerClass {
    return CAGradientLayer.class;
}
@end

@implementation SGRBarBackdrop {
    UIVisualEffectView *_blur;
    CAGradientLayer *_shade;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _shade = [CAGradientLayer layer];
    [self.layer addSublayer:_shade];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(transparencyChanged:)
        name:UIAccessibilityReduceTransparencyStatusDidChangeNotification object:nil];
    [self refresh];
    return self;
}

- (void)transparencyChanged:(NSNotification *)note {
    [self refresh];
}

- (void)refresh {
    BOOL fade = SGEnabled(SGRKeyNavbarFade);
    CGFloat intensity = !fade || UIAccessibilityIsReduceTransparencyEnabled() ? 0 : SGRBackdropValue(SGRKeyNavbarBlur) / 100.0;
    if (intensity && !_blur) {
        _blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark]];
        _blur.maskView = [SGRBlurMask new];
        [self insertSubview:_blur atIndex:0];
        [self.layer addSublayer:_shade];
        [self setNeedsLayout];
    } else if (!intensity) {
        [_blur removeFromSuperview];
        _blur = nil;
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _shade.hidden = !fade;
    SGRStyleBarFade(_shade);
    if (_blur) {
        UIView *view = _blur.maskView;
        CAGradientLayer *mask = (id)view.layer;
        mask.colors = @[(id)UIColor.clearColor.CGColor, (id)[UIColor colorWithWhite:1 alpha:intensity].CGColor];
        _blur.maskView = view;
    }
    [CATransaction commit];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _shade.frame = self.bounds;
    _blur.frame = self.bounds;
    UIView *mask = _blur.maskView;
    mask.frame = _blur.bounds;
    _blur.maskView = mask;
}
@end

// The glass bar as it will look, drawn by the same system UITabBar TabBar.x puts over Spotify's bar, from the
// list as it stands on the page: the shown tabs in order, the first selected, the split tabs on a bar of
// their own, names under the glyphs unless Icons only is picked, over a page's rows darkened by the fade under the
// bars while it is on. It takes no touches.
@interface SGRTabBarPreview : UIView
- (void)showGroups:(NSArray<NSArray<NSDictionary *> *> *)groups;
@end

@implementation SGRTabBarPreview {
    UITabBar *_main, *_apart;
    UIView *_rows;
    SGRBarBackdrop *_fade;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _rows = [UIView new];
    _rows.backgroundColor = UIColor.blackColor;
    _rows.clipsToBounds = YES;
    [self addSubview:_rows];
    _fade = [SGRBarBackdrop new];
    [self addSubview:_fade];
    _main = previewBar();
    _apart = previewBar();
    [self addSubview:_main];
    [self addSubview:_apart];
    self.userInteractionEnabled = NO;
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = SGL(@"settings.tabbar.preview.a11y", @"Tab bar preview");
    return self;
}

// As many rows as the height takes, made once each and kept.
- (void)layoutRows {
    CGFloat width = _rows.bounds.size.width, height = _rows.bounds.size.height;
    NSUInteger count = (NSUInteger)ceil(height / kPreviewRow);
    while (_rows.subviews.count < count) {
        NSUInteger index = _rows.subviews.count;
        UIView *row = [UIView new];
        UIImageView *cover = SGRPreviewCover(index);
        cover.layer.cornerRadius = SGRRadiusThumb;
        [row addSubview:cover];
        [row addSubview:SGRPreviewBar(SGRPrimary())];
        [row addSubview:SGRPreviewBar(SGRSecondary())];
        [_rows addSubview:row];
    }
    BOOL rtl = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    [_rows.subviews enumerateObjectsUsingBlock:^(UIView *row, NSUInteger i, BOOL *stop) {
        row.frame = CGRectMake(0, i * kPreviewRow, width, kPreviewRow);
        CGFloat margin = SGRSideMargin, middle = kPreviewRow / 2;
        CGFloat room = width - 2 * margin - kPreviewCover - SGRGrid;
        CGFloat textX = margin + kPreviewCover + SGRGrid;
        CGRect cover = CGRectMake(margin, middle - kPreviewCover / 2, kPreviewCover, kPreviewCover);
        CGRect title = CGRectMake(textX, middle - kPreviewTextGap / 2 - kPreviewTitleBar, room * kPreviewTitleShare, kPreviewTitleBar);
        CGRect detail = CGRectMake(textX, middle + kPreviewTextGap / 2, room * kPreviewDetailShare, kPreviewDetailBar);
        NSArray<NSValue *> *frames = @[[NSValue valueWithCGRect:cover], [NSValue valueWithCGRect:title], [NSValue valueWithCGRect:detail]];
        for (NSUInteger part = 0; part < frames.count; part++) {
            CGRect frame = frames[part].CGRectValue;
            if (rtl) frame.origin.x = width - CGRectGetMaxX(frame);
            row.subviews[part].frame = frame;
        }
    }];
}

static NSArray<UITabBarItem *> *itemsFor(NSArray<NSDictionary *> *entries, BOOL names) {
    NSMutableArray<UITabBarItem *> *items = [NSMutableArray array];
    for (NSDictionary *entry in entries) {
        NSString *title = SGRNavbarEntryTitle(entry);
        UITabBarItem *item = [[UITabBarItem alloc] initWithTitle:names ? title : nil image:glyphFor(entry, NO) tag:(NSInteger)items.count];
        item.accessibilityLabel = title;
        item.selectedImage = glyphFor(entry, YES);
        [items addObject:item];
    }
    return items;
}

// What Navbar.x composes from the same list: with nothing left shown, Spotify's own tabs come back.
- (void)showGroups:(NSArray<NSArray<NSDictionary *> *> *)groups {
    BOOL names = !SGHidden(SGRKeyNavbarHideLabels);
    NSArray *main = groups[0], *apart = groups[1];
    if (SGBelowiOS26()) {
        NSMutableArray *row = [main mutableCopy], *split = [apart mutableCopy];
        SGRLimitDetachedPresentation(row,split);
        main = row;
        apart = split;
    }
    if (!main.count) {
        main = apart;
        apart = @[];
    }
    [_main setItems:itemsFor(main, names) animated:NO];
    _main.selectedItem = _main.items.firstObject;
    [_apart setItems:itemsFor(apart, names && !SGRSystemTabBarOn()) animated:NO];
    _apart.selectedItem = nil;
    _apart.hidden = !apart.count;
    [self refreshBackdrop];
    NSMutableArray<NSString *> *read = [NSMutableArray array];
    for (NSDictionary *entry in [main arrayByAddingObjectsFromArray:apart]) {
        NSString *name = SGRNavbarEntryTitle(entry);
        if (name) [read addObject:name];
    }
    if (!_fade.hidden) [read addObject:SGL(@"settings.tabbar.fade.title", @"Fade under the bar")];
    self.accessibilityValue = [read componentsJoinedByString:@", "];
    [self setNeedsLayout];
}

- (void)refreshBackdrop {
    _fade.hidden = SGRSystemTabBarOn() || !SGEnabled(SGRKeyNavbarFade);
    [_fade refresh];
    [self setNeedsLayout];
}

- (CGFloat)barHeight:(CGFloat)width {
    if (SGBelowiOS26()) return SGRBarApartItemWidthPt;
    return [_main sizeThatFits:CGSizeMake(width, 49)].height;
}

// The bars at the foot, with the room the fade takes above them.
- (CGSize)sizeThatFits:(CGSize)size {
    return CGSizeMake(size.width, MAX(SGRBarFadeAbovePt, SGRBackdropValue(SGRKeyNavbarRange)) + [self barHeight:size.width]);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect bounds = self.bounds;
    CGFloat barHeight = [self barHeight:bounds.size.width];
    CGRect bars = CGRectMake(0, CGRectGetMaxY(bounds) - barHeight, bounds.size.width, barHeight);
    _rows.frame = bounds;
    [self layoutRows];
    CGFloat range = SGRBackdropValue(SGRKeyNavbarRange);
    _fade.frame = CGRectMake(0, CGRectGetMinY(bars) - range, bounds.size.width, barHeight + range);
    CGRect main, apart;
    SGRExpandedBarFrames(bars, _apart.hidden ? 0 : _apart.items.count, &main, &apart);
    _main.frame = main;
    _apart.frame = apart;
    for (UITabBar *bar in @[_main, _apart]) {
        [bar layoutIfNeeded];
        SGRShrinkTabTitles(bar);
    }
    if (_apart.hidden || !SGRSystemTabBarOn()) return;
    CGRect plates[2] = {};
    NSUInteger i = 0;
    for (UITabBar *bar in @[_main, _apart]) {
        UIView *plate = SGFirstView(bar, ^BOOL(UIView *v) { return !v.hidden && SGClassNamed(v.class, @"PlatterView"); });
        if (!plate) return;
        plates[i++] = SGFrameIn(plate, self);
    }
    if (CGRectGetMinX(plates[1]) - CGRectGetMaxX(plates[0]) <= SGRBarPlatterGapPt) return;
    CGFloat x = floor((bounds.size.width - plates[0].size.width - SGRBarPlatterGapPt - plates[1].size.width) / 2);
    _main.frame = CGRectOffset(main, x - CGRectGetMinX(plates[0]), 0);
    _apart.frame = CGRectOffset(apart, x + plates[0].size.width + SGRBarPlatterGapPt - CGRectGetMinX(plates[1]), 0);
}

@end

#pragma mark - the labels' cards

// One of the two ways the bar can label its tabs, as a picture of the bar's first three tabs with or without
// their names, the choice's name under it.
@interface SGRLabelCard : UIControl
@property (nonatomic, readonly) BOOL names;
- (instancetype)initWithTitle:(NSString *)title names:(BOOL)names;
- (void)showEntries:(NSArray<NSDictionary *> *)entries;
@end

@implementation SGRLabelCard {
    UIView *_picture;
    NSMutableArray<UIImageView *> *_glyphs;
    NSMutableArray<UIView *> *_bars;   // a gray bar under each glyph stands for its name
    UILabel *_title;
    UIView *_ring;
}

static const CGFloat kPictureHeight = 76, kPictureRing = 5, kPictureGap = 4;

- (instancetype)initWithTitle:(NSString *)title names:(BOOL)names {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _names = names;
    _picture = [UIView new];
    _picture.layer.cornerRadius = 18;
    _picture.layer.cornerCurve = kCACornerCurveContinuous;
    _picture.userInteractionEnabled = NO;
    [self addSubview:_picture];
    _glyphs = [NSMutableArray array];
    _bars = [NSMutableArray array];
    for (NSUInteger i = 0; i < 3; i++) {
        UIImageView *glyph = [UIImageView new];
        glyph.contentMode = UIViewContentModeScaleAspectFit;
        [_picture addSubview:glyph];
        [_glyphs addObject:glyph];
        UIView *bar = [UIView new];
        bar.layer.cornerRadius = 2;
        bar.hidden = !names;
        [_picture addSubview:bar];
        [_bars addObject:bar];
    }
    _title = [UILabel new];
    _title.text = title;
    _title.font = SGSubtitleFont();
    _title.textAlignment = NSTextAlignmentCenter;
    _title.adjustsFontSizeToFitWidth = YES;
    _title.minimumScaleFactor = 0.8;
    [self addSubview:_title];
    _ring = [UIView new];
    _ring.layer.borderWidth = 2.5;
    _ring.layer.cornerRadius = _picture.layer.cornerRadius + kPictureRing;
    _ring.layer.cornerCurve = kCACornerCurveContinuous;
    _ring.userInteractionEnabled = NO;
    [self addSubview:_ring];
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = title;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(pictureThemeChanged:) name:SGPageThemeDidChange object:nil];
    [self pictureThemeChanged:nil];
    return self;
}

- (void)pictureThemeChanged:(NSNotification *)note {
    _picture.backgroundColor = SGCardBackground();
    for (UIImageView *glyph in _glyphs) glyph.tintColor = SGPagePrimary();
    for (UIView *bar in _bars) bar.backgroundColor = SGGrey();
    _title.textColor = SGPagePrimary();
    if (note) [self setSelected:self.selected];
}

- (void)showEntries:(NSArray<NSDictionary *> *)entries {
    for (NSUInteger i = 0; i < 3; i++) {
        NSDictionary *entry = i < entries.count ? entries[i] : nil;
        _glyphs[i].image = entry ? [glyphFor(entry, NO) imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] : nil;
        _bars[i].alpha = entry ? 1 : 0;
    }
}

- (void)setSelected:(BOOL)selected {
    [super setSelected:selected];
    _ring.layer.borderColor = SGAccentMark().CGColor;
    _ring.alpha = selected ? 1 : 0;
    _title.textColor = selected ? SGPagePrimary() : SGGrey();
    self.accessibilityTraits = UIAccessibilityTraitButton | (selected ? UIAccessibilityTraitSelected : 0);
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    _picture.alpha = highlighted ? 0.6 : 1;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width;
    _picture.frame = CGRectMake(kPictureRing, kPictureRing, width - 2 * kPictureRing, kPictureHeight);
    _ring.frame = CGRectInset(_picture.frame, -kPictureRing, -kPictureRing);
    CGFloat slot = (_picture.bounds.size.width - 16) / 3, glyphTop = _names ? 18 : 26;
    for (NSUInteger i = 0; i < 3; i++) {
        CGFloat x = 8 + i * slot;
        _glyphs[i].frame = CGRectMake(x + (slot - 24) / 2, glyphTop, 24, 24);
        _bars[i].frame = CGRectMake(x + (slot - 20) / 2, glyphTop + 32, 20, 4);
    }
    _title.font = SGTitleFont();
    _title.numberOfLines = [SGRLabelCard titleLines];
    CGFloat titleHeight = _title.numberOfLines * ceil(_title.font.lineHeight);
    _title.frame = CGRectMake(0, CGRectGetMaxY(_ring.frame) + kPictureGap, width, titleHeight);
}

// The name takes a second line at the accessibility sizes, where half the row is too narrow for it.
+ (NSInteger)titleLines {
    return SGAccessibilityTextSize() ? 2 : 1;
}

+ (CGFloat)height {
    return kPictureHeight + 2 * kPictureRing + kPictureGap + [self titleLines] * ceil(SGTitleFont().lineHeight);
}

@end

#pragma mark - the page

typedef NS_ENUM(NSInteger, SGRNavbarSection) {
    SGRNavbarSectionSwitch,
    SGRNavbarSectionLabels,
    SGRNavbarSectionSymbols,
    SGRNavbarSectionFade,
    SGRNavbarSectionTabs,
    SGRNavbarSectionApart,
    SGRNavbarSectionLinks,   // Add a tab, Use Spotify's tabs
    SGRNavbarSectionActions,
    SGRNavbarSectionMiniPlayer,
    SGRNavbarSectionTint,
    SGRNavbarSectionCount,
};

// A tab of the list: a check circle that shows or hides it, its glyph, its name, and the table's drag handle.
@interface SGRTabCell : UITableViewCell
@property (nonatomic, strong) UIButton *check;
@end

@implementation SGRTabCell
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat height = self.contentView.bounds.size.height;
    BOOL rtl = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    self.check.frame = CGRectMake(rtl ? self.contentView.bounds.size.width - 48 : 4, (height - 44) / 2, 44, 44);
}
@end

// The labels' cell: clear, so it drops the inset-grouped corner mask that clipped the cards' outer corners.
@interface SGRUnclippedCell : UITableViewCell
@property (nonatomic, strong) UIStackView *row;
@end

@implementation SGRUnclippedCell

- (void)layoutSubviews {
    [super layoutSubviews];
    self.layer.cornerRadius = 0;
    self.layer.masksToBounds = NO;
    self.contentView.clipsToBounds = NO;
}

@end

static BOOL tabSection(NSInteger section) {
    return section == SGRNavbarSectionTabs || section == SGRNavbarSectionApart;
}

enum {
    SGRActionHaptics, SGRActionKeyboard, SGRActionStartPage, SGRActionTaps, SGRActionCount
};

enum {
    SGRFadeSwitch, SGRFadeBlur, SGRFadeStrength, SGRFadeRange, SGRFadeReset,
#if SG_CLOVER
    SGRFadeShader,
#endif
    SGRFadeCount
};

// SGModPage addresses rows by their table coordinates even when the editor draws the cells itself.
static NSMutableArray<SGModRow *> *editorRows(NSInteger count) {
    NSMutableArray *rows = [NSMutableArray arrayWithCapacity:count];
    for (NSInteger i = 0; i < count; i++) [rows addObject:[SGModRow new]];
    return rows;
}

@interface SGRNavbarPage : SGModPage
@end

@implementation SGRNavbarPage {
    SGRNavbarGroups *_groups;
    BOOL _fallback, _reordering, _reloadPending;
    SGRTabBarPreview *_preview;
    UIView *_header;
    SGRLabelCard *_withNames, *_iconsOnly;
    SGModRow *_tint;
    BOOL _slim, _compact;
}

- (instancetype)init {
    NSMutableArray *sections = [NSMutableArray array];
    for (NSInteger i = 0; i < SGRNavbarSectionCount; i++) [sections addObject:SGSection(nil, @[])];
    NSMutableArray *actions = editorRows(SGRActionCount);
    actions[SGRActionStartPage] = SGStartPageRow(SGRNavbarShownTabs());
    sections[SGRNavbarSectionActions] = SGSection(nil, actions);
    NSMutableArray<SGModRow *> *fade = editorRows(SGRFadeCount);
#if SG_CLOVER
    fade[SGRFadeShader] = SGShaderPortBarRow();
#endif
    for (SGModRow *row in fade) row.visible = ^BOOL { return !SGRSystemTabBarOn(); };
    sections[SGRNavbarSectionFade] = SGSection(nil, fade);
    sections[SGRNavbarSectionMiniPlayer] = SGSection(SGL(@"settings.player.mini_player.header", @"Mini player"), SGRNowPlayingBarRows(nil));
    if (!(self = [super initWithTitle:SGL(@"settings.tabbar.combined", @"Tab bar & mini player") intro:nil sections:sections footer:nil])) return nil;
    _slim = SGRBarSlim(nil);
    _compact = SGRBarCompactByDefault(nil);
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.allowsSelectionDuringEditing = YES;
    self.tableView.editing = YES;
    _preview = [SGRTabBarPreview new];
    _header = [UIView new];
    [_header addSubview:_preview];
    self.tableView.tableHeaderView = _header;
    _withNames = [[SGRLabelCard alloc] initWithTitle:SGL(@"settings.tabbar.labels.icons_and_names", @"Icons and names") names:YES];
    _iconsOnly = [[SGRLabelCard alloc] initWithTitle:SGL(@"settings.tabbar.labels.icons_only", @"Icons only") names:NO];
    _tint = SGRGlassColorRow(SGRBarTintTitle(), SGRKeyTabTint, SGRKeyTabTintAccent, SGRKeyTabTintCustom, ^{
        [NSNotificationCenter.defaultCenter postNotificationName:SGRKeyTabTint object:nil];
    });
    for (SGRLabelCard *card in @[_withNames, _iconsOnly]) [card addTarget:self action:@selector(labelsPicked:) forControlEvents:UIControlEventTouchUpInside];
    for (NSNotificationName name in @[SGRNavbarStockDidChange, SGRRadioPlacementChanged])
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(compositionDidChange:) name:name object:nil];
}

- (void)compositionDidChange:(NSNotification *)note {
    [self reload];
}

- (void)viewWillAppear:(BOOL)animated {
    [self reload];
    [super viewWillAppear:animated];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    [self finishReordering];
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    UITableView *table = self.tableView;
    CGFloat width = table.bounds.size.width;
    UIEdgeInsets sides = SGPageColumnSides(table);
    CGFloat column = width - sides.left - sides.right;
    CGFloat height = [_preview sizeThatFits:CGSizeMake(column, CGFLOAT_MAX)].height;
    _preview.frame = CGRectMake(sides.left, 8, column, height);
    CGSize size = CGSizeMake(width, CGRectGetMaxY(_preview.frame) + 8);
    if (table.tableHeaderView == _header && CGSizeEqualToSize(_header.bounds.size, size)) return;
    _header.frame = (CGRect){CGPointZero, size};
    table.tableHeaderView = _header;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    UIWindow *window = self.view.window;
    if (!window) return;
    BOOL slim = SGRBarSlim(window), compact = SGRBarCompactByDefault(window);
    if (_slim == slim && _compact == compact) return;
    _slim = slim;
    _compact = compact;
    self.sections[SGRNavbarSectionMiniPlayer].rows = SGRNowPlayingBarRows(window);
    [self updateIntro:nil sections:self.sections];
}

// The preview and the cards, from the list as it stands.
- (void)showChoices {
    NSArray *stock = SGRCurrentNavbarStock(YES);
    NSArray *visible = SGRVisibleNavbarGroups(SGRReadNavbarGroups(NSUserDefaults.standardUserDefaults, stock), stock, SGEnabled(SGRKeyNavbar), &_fallback);
    visible = SGRNavbarWithRadio(visible, NULL);
    if (SGRSystemTabBarOn()) visible = SGRSystemTabGroups(visible);
    [_preview showGroups:visible];
    NSArray *shown = [visible[0] arrayByAddingObjectsFromArray:visible[1]];
    BOOL names = !SGHidden(SGRKeyNavbarHideLabels);
    for (SGRLabelCard *card in @[_withNames, _iconsOnly]) {
        [card showEntries:shown];
        card.selected = card.names == names;
    }
    [self.view setNeedsLayout];
}

- (void)reload {
    if (_reordering) {
        _reloadPending = YES;
        return;
    }
    _reloadPending = NO;
    _groups = SGRReadNavbarGroups(NSUserDefaults.standardUserDefaults, SGRCurrentNavbarStock(NO));
    [self showChoices];
    [self.tableView reloadData];
}

- (NSMutableArray *)group:(NSInteger)section {
    return _groups[section - SGRNavbarSectionTabs];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)table {
    return SGRNavbarSectionCount;
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    if (section == SGRNavbarSectionMiniPlayer || section == SGRNavbarSectionFade || section == SGRNavbarSectionActions)
        return [super tableView:table numberOfRowsInSection:section];
    if (tabSection(section)) return [self group:section].count + 1;
    if (section == SGRNavbarSectionSymbols && SGBelowiOS26()) return 2;
    if (section == SGRNavbarSectionTint && SGRLookNow() && !SGRSystemTabBarOn()) return 0;
    return section == SGRNavbarSectionLinks ? 2 : 1;
}

- (NSString *)headerFor:(NSInteger)section {
    if (section == SGRNavbarSectionMiniPlayer) return self.sections[section].title;
    if (section == SGRNavbarSectionTabs) return SGL(@"settings.tabbar.placement.main", @"Main bar");
    return section == SGRNavbarSectionApart ? SGL(@"settings.tabbar.placement.apart", @"Apart, on the right") : nil;
}

- (NSString *)footerFor:(NSInteger)section {
    if (section == SGRNavbarSectionSwitch && !SGEnabled(SGRKeyNavbar))
        return SGL(@"settings.tabbar.custom_off.footer", @"Off, the bar shows Spotify's own tabs in Spotify's order. Your list is kept for when it is on again.");
    if (section == SGRNavbarSectionApart && _fallback)
        return SGL(@"settings.tabbar.fallback", @"No tabs are visible. The bar shows the available stock tabs until you show a tab.");
    if (section == SGRNavbarSectionLabels && SGRSystemTabBarOn())
        return SGL(@"settings.tabbar.system.labels", @"Names show when the tab bar stands at the bottom of the screen.");
    if (section == SGRNavbarSectionApart && (SGBelowiOS26() || SGRSystemTabBarOn()))
        return SGL(@"settings.tabbar.legacy.apart", @"Only the last visible tab is shown apart. The others stay on the main bar; your saved order is kept.");
    if (section == SGRNavbarSectionApart)
        return SGL(@"settings.tabbar.organize", @"Drag to move a tab. Tap its name to edit, or its check button to show or hide it.");
    return nil;
}

- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    NSString *title = [self headerFor:section];
    return title ? SGSectionHeader(table, title) : nil;
}

- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section {
    if (![self tableView:table numberOfRowsInSection:section]) return CGFLOAT_MIN;
    return [self headerFor:section] ? SGSectionHeaderHeight() : SGSectionGap;
}

- (UIView *)tableView:(UITableView *)table viewForFooterInSection:(NSInteger)section {
    NSString *text = [self footerFor:section];
    return text ? SGSectionFooter(table, text) : nil;
}

- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section {
    NSString *text = [self footerFor:section];
    return text ? SGSectionFooterHeight(table, text) : CGFLOAT_MIN;
}

- (CGFloat)tableView:(UITableView *)table heightForRowAtIndexPath:(NSIndexPath *)path {
    return path.section == SGRNavbarSectionLabels ? [SGRLabelCard height] : UITableViewAutomaticDimension;
}

- (UITableViewCell *)labelsCell:(UITableView *)table {
    SGRUnclippedCell *cell = [table dequeueReusableCellWithIdentifier:@"labels"] ?: [[SGRUnclippedCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"labels"];
    cell.contentConfiguration = nil;
    cell.backgroundColor = UIColor.clearColor;
    cell.backgroundConfiguration = [UIBackgroundConfiguration clearConfiguration];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    if (!cell.row) {
        UIStackView *row = [UIStackView new];
        cell.row = row;
        row.distribution = UIStackViewDistributionFillEqually;
        row.spacing = 12;
        row.translatesAutoresizingMaskIntoConstraints = NO;
        [cell.contentView addSubview:row];
        [NSLayoutConstraint activateConstraints:@[
            [row.leadingAnchor constraintEqualToAnchor:cell.contentView.leadingAnchor],
            [row.trailingAnchor constraintEqualToAnchor:cell.contentView.trailingAnchor],
            [row.topAnchor constraintEqualToAnchor:cell.contentView.topAnchor],
            [row.bottomAnchor constraintEqualToAnchor:cell.contentView.bottomAnchor],
        ]];
    }
    for (SGRLabelCard *card in @[_withNames, _iconsOnly]) {
        if (card.superview != cell.row) [cell.row addArrangedSubview:card];
    }
    return cell;
}

- (UITableViewCell *)tabCell:(UITableView *)table at:(NSIndexPath *)path {
    SGRTabCell *cell = [table dequeueReusableCellWithIdentifier:@"tab"] ?: [[SGRTabCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"tab"];
    NSDictionary *entry = [self group:path.section][path.row];
    BOOL hidden = [entry[SGRNavbarHidden] boolValue];
    NSString *title = SGRNavbarEntryTitle(entry);
    SGFillCell(cell, title, nil, hidden ? SGGrey() : nil, nil);
    UIListContentConfiguration *content = (UIListContentConfiguration *)cell.contentConfiguration;
    content.image = glyphFor(entry, NO);
    content.imageProperties.tintColor = hidden ? SGGrey() : SGPagePrimary();
    content.imageProperties.maximumSize = CGSizeMake(24, 24);
    content.imageProperties.reservedLayoutSize = CGSizeMake(28, 28);
    content.imageToTextPadding = 12;
    NSDirectionalEdgeInsets margins = content.directionalLayoutMargins;
    margins.leading = 52;
    content.directionalLayoutMargins = margins;
    cell.contentConfiguration = content;
    SGSeparatorFrom(cell, margins.leading + content.imageProperties.reservedLayoutSize.width + content.imageToTextPadding);
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    cell.accessibilityValue = hidden ? SGL(@"settings.tabbar.item.hidden.a11y", @"Hidden") : SGL(@"settings.tabbar.item.shown.a11y", @"Shown");
    cell.accessibilityLabel = title;
    cell.accessibilityHint = SGL(@"settings.tabbar.item.hint_edit", @"Opens the tab to edit it");

    if (!cell.check) {
        cell.check = [UIButton buttonWithType:UIButtonTypeSystem];
        [cell.check addTarget:self action:@selector(checkTapped:) forControlEvents:UIControlEventTouchUpInside];
        [cell.contentView addSubview:cell.check];
    }
    UIImageSymbolConfiguration *size = [UIImageSymbolConfiguration configurationWithPointSize:22 weight:UIImageSymbolWeightRegular];
    [cell.check setImage:[UIImage systemImageNamed:hidden ? @"circle" : @"checkmark.circle.fill" withConfiguration:size] forState:UIControlStateNormal];
    cell.check.tintColor = hidden ? SGGrey() : SGAccentMark();
    cell.check.accessibilityLabel = [NSString stringWithFormat:SGL(@"settings.tabbar.item.show_format.a11y", @"Show %@ on the bar"), title];
    cell.check.accessibilityValue = hidden ? SGL(@"common.off", @"Off") : SGL(@"common.on", @"On");
    __weak UIButton *button = cell.check;
    cell.accessibilityCustomActions = @[[[UIAccessibilityCustomAction alloc] initWithName:SGL(@"settings.tabbar.item.hint_toggle", @"Shows or hides the tab")
        actionHandler:^BOOL(UIAccessibilityCustomAction *action) {
            [button sendActionsForControlEvents:UIControlEventTouchUpInside];
            return YES;
        }]];
    return cell;
}

- (UITableViewCell *)sliderCellForKey:(NSString *)key title:(NSString *)title {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.backgroundColor = SGCardBackground();
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    UILabel *label = [UILabel new];
    label.font = SGTitleFont();
    label.numberOfLines = 0;
    UILabel *value = [UILabel new];
    value.textColor = SGGrey();
    value.font = SGMonospacedDigitsFont(SGTitleFont());
    [value setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    label.text = title;
    UIStackView *line = [[UIStackView alloc] initWithArrangedSubviews:@[label, value]];
    line.spacing = 8;
    UISlider *slider = [UISlider new];
    slider.tintColor = SGRAccent();
    slider.accessibilityLabel = title;
    slider.maximumValue = SGRBackdropMaximum(key);
    slider.value = SGRBackdropValue(key);
    slider.enabled = SGEnabled(SGRKeyNavbarFade);
    NSString *unit = [key isEqual:SGRKeyNavbarRange] ? @" pt" : @"%";
    slider.accessibilityValue = value.text = [NSString stringWithFormat:@"%.0f%@", slider.value, unit];
    __weak typeof(self) page = self;
    [slider addAction:[UIAction actionWithHandler:^(UIAction *action) {
        UISlider *sender = action.sender;
        NSInteger number = lroundf(sender.value);
        sender.accessibilityValue = value.text = [NSString stringWithFormat:@"%ld%@", (long)number, unit];
        SGSetInt(key, number);
        SGRRefreshBarFade();
        typeof(self) owner = page;
        if (owner) [owner->_preview refreshBackdrop];
        [owner.view setNeedsLayout];
    }] forControlEvents:UIControlEventValueChanged];
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[line, slider]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [cell.contentView addSubview:stack];
    UILayoutGuide *guide = cell.contentView.layoutMarginsGuide;
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:guide.topAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:guide.bottomAnchor],
    ]];
    return cell;
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    if (path.section == SGRNavbarSectionMiniPlayer) return [super tableView:table cellForRowAtIndexPath:path];
    if (path.section == SGRNavbarSectionLabels) return [self labelsCell:table];
    if (path.section == SGRNavbarSectionTint) return _tint.cell(table);
    if (tabSection(path.section)) {
        if (path.row < (NSInteger)[self group:path.section].count) return [self tabCell:table at:path];
        // A permanent insertion slot lets UIKit target an empty section during interactive reordering.
        UITableViewCell *slot = SGDequeueCell(table, @"drop");
        SGFillCell(slot, SGL(@"settings.tabbar.drop", @"Drop a tab here"), nil, SGGrey(), @"arrow.down.to.line");
        return slot;
    }
    if (path.section == SGRNavbarSectionFade) {
        if (path.row == SGRFadeBlur) return [self sliderCellForKey:SGRKeyNavbarBlur title:SGL(@"settings.tabbar.blur", @"Backdrop blur")];
        if (path.row == SGRFadeStrength) return [self sliderCellForKey:SGRKeyNavbarStrength title:SGL(@"settings.tabbar.strength", @"Fade strength")];
        if (path.row == SGRFadeRange) return [self sliderCellForKey:SGRKeyNavbarRange title:SGL(@"settings.tabbar.range", @"Height above the bar")];
    }
    UITableViewCell *cell = SGDequeueCell(table, @"navbar");
    switch (path.section) {
        case SGRNavbarSectionSwitch: {
            SGFillCell(cell, SGL(@"settings.tabbar.custom_bar.title", @"Custom tab bar"), SGL(@"settings.tabbar.custom_bar.subtitle", @"Your order, hidden tabs and tabs you add"), nil, nil);
            UISwitch *toggle = [UISwitch new];
            toggle.onTintColor = SGAccentFill();
            toggle.on = SGEnabled(SGRKeyNavbar);
            [toggle addTarget:self action:@selector(customToggled:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = toggle;
            break;
        }
        case SGRNavbarSectionSymbols: {
            if (path.row == 1) {
                SGFillCell(cell, SGL(@"settings.tabbar.lens_accent.title", @"Tabs in the accent"),
                           SGL(@"settings.tabbar.lens_accent.subtitle", @"Icons and names glow only inside the tab lens; white outside"), nil, nil);
                UISwitch *toggle = [UISwitch new];
                toggle.onTintColor = SGAccentFill();
                toggle.on = SGHidden(SGRKeyNavbarLensAccent);
                [toggle addTarget:self action:@selector(lensToggled:) forControlEvents:UIControlEventValueChanged];
                cell.accessoryView = toggle;
                break;
            }
            SGFillCell(cell, SGL(@"settings.tabbar.symbols.title", @"Apple symbols"),
                       SGL(@"settings.tabbar.symbols.subtitle", @"Spotify's tabs drawn with SF Symbols; tabs you added keep their icons"), nil, nil);
            UISwitch *toggle = [UISwitch new];
            toggle.onTintColor = SGAccentFill();
            toggle.on = SGEnabled(SGRKeyNavbarSymbols);
            [toggle addTarget:self action:@selector(symbolsToggled:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = toggle;
            break;
        }
        case SGRNavbarSectionActions: {
            if (path.row == SGRActionStartPage) {
                SGFillStartPageCell(cell, SGRNavbarShownTabs);
                break;
            }
            if (path.row == SGRActionTaps) {
                SGFillCell(cell, SGL(@"settings.taps.title", @"Double tap and hold"), SGL(@"settings.taps.subtitle", @"On the tabs and the mini player"), nil, nil);
                cell.accessoryView = SGChevronView();
                cell.selectionStyle = UITableViewCellSelectionStyleDefault;
                cell.accessibilityTraits = UIAccessibilityTraitButton;
                break;
            }
            BOOL haptics = path.row == SGRActionHaptics;
            NSString *key = haptics ? SGRKeyNavbarHaptics : SGRKeyNavbarKeyboard;
            SGFillCell(cell, haptics ? SGL(@"settings.tabbar.haptics", @"Vibrate when switching tabs") :
                       SGL(@"settings.tabbar.keyboard", @"Open keyboard on Search"),
                       haptics ? SGL(@"settings.sponsorblock.haptic_note", @"Uses Vibrations > Controls.") : nil, nil, nil);
            UISwitch *toggle = [UISwitch new];
            toggle.onTintColor = SGAccentFill();
            toggle.on = SGFlag(key, haptics);
            [toggle addAction:[UIAction actionWithHandler:^(UIAction *action) {
                SGSetEnabled(key, ((UISwitch *)action.sender).on);
            }] forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = toggle;
            break;
        }
        case SGRNavbarSectionFade: {
            if (path.row == SGRFadeReset) {
                SGFillCell(cell, SGL(@"settings.tabbar.reset_backdrop", @"Reset blur and fade"), nil, SGRAccent(), nil);
                cell.selectionStyle = UITableViewCellSelectionStyleDefault;
                cell.accessibilityTraits = UIAccessibilityTraitButton;
                break;
            }
#if SG_CLOVER
            if (path.row == SGRFadeShader) {
                SGModRow *row = self.sections[path.section].rows[path.row];
                SGFillCell(cell, row.title, row.value(), nil, row.symbol);
                cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
                cell.selectionStyle = UITableViewCellSelectionStyleDefault;
                cell.accessibilityTraits = UIAccessibilityTraitButton;
                break;
            }
#endif
            UISwitch *toggle = [UISwitch new];
            toggle.onTintColor = SGAccentFill();
            SGFillCell(cell, SGL(@"settings.tabbar.fade.title", @"Fade under the bar"),
                       SGL(@"settings.tabbar.fade.subtitle", @"The page darkens toward the foot of the screen, behind the tab bar and the now playing bar"), nil, nil);
            toggle.on = SGEnabled(SGRKeyNavbarFade);
            [toggle addTarget:self action:@selector(fadeToggled:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = toggle;
            break;
        }
        case SGRNavbarSectionLinks:
            SGFillCell(cell, path.row == 0 ? SGL(@"settings.tabbar.add_tab.title", @"Add a tab") : SGL(@"settings.tabbar.use_spotify_tabs.title", @"Use Spotify's tabs"), nil, path.row == 0 ? SGAccentMark() : SGRed(), nil);
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            cell.accessibilityTraits = UIAccessibilityTraitButton;
            break;
    }
    return cell;
}

- (BOOL)tableView:(UITableView *)table canMoveRowAtIndexPath:(NSIndexPath *)path {
    return tabSection(path.section) && path.row < (NSInteger)[self group:path.section].count;
}

- (BOOL)tableView:(UITableView *)table canEditRowAtIndexPath:(NSIndexPath *)path {
    return [self tableView:table canMoveRowAtIndexPath:path];
}

// The circle stands where the delete control would; a tab of the mod's own is removed from its sheet.
- (UITableViewCellEditingStyle)tableView:(UITableView *)table editingStyleForRowAtIndexPath:(NSIndexPath *)path {
    return UITableViewCellEditingStyleNone;
}

- (BOOL)tableView:(UITableView *)table shouldIndentWhileEditingRowAtIndexPath:(NSIndexPath *)path {
    return NO;
}

- (NSIndexPath *)tableView:(UITableView *)table targetIndexPathForMoveFromRowAtIndexPath:(NSIndexPath *)from toProposedIndexPath:(NSIndexPath *)to {
    if (!tabSection(to.section)) return from;
    NSInteger last = (NSInteger)[self group:to.section].count - (to.section == from.section);
    return [NSIndexPath indexPathForRow:MIN(to.row, last) inSection:to.section];
}

- (void)changeID:(NSString *)ident group:(NSUInteger)target index:(NSUInteger)index
          update:(NSDictionary *(^)(NSDictionary *))update {
    SGRNavbarGroups *groups = SGRReadNavbarGroups(NSUserDefaults.standardUserDefaults, SGRCurrentNavbarStock(NO));
    for (NSUInteger group = 0; group < groups.count; group++) {
        NSUInteger row = [groups[group] indexOfObjectPassingTest:^BOOL(NSDictionary *entry, NSUInteger i, BOOL *stop) {
            return [entry[SGRNavbarID] isEqual:ident];
        }];
        if (row == NSNotFound) continue;
        NSDictionary *entry = groups[group][row];
        [groups[group] removeObjectAtIndex:row];
        if (update) entry = update(entry);
        if (entry) {
            if (index == NSNotFound) {
                index = group == target ? row : groups[target].count;
            } else {
                // UIKit gives the final position in its displayed rows, not in the newly observed stock list.
                NSMutableArray *displayed = [[_groups[target] valueForKey:SGRNavbarID] mutableCopy];
                [displayed removeObject:ident];
                NSArray *current = [groups[target] valueForKey:SGRNavbarID];
                NSUInteger position = MIN(index, current.count);
                for (NSUInteger i = index; i < displayed.count; i++) {
                    NSUInteger next = [current indexOfObject:displayed[i]];
                    if (next == NSNotFound) continue;
                    position = next;
                    break;
                }
                index = position;
            }
            [groups[target] insertObject:entry atIndex:index];
        }
        SGRSaveNavbarGroups(groups);
        _groups = groups;
        [self showChoices];
        return;
    }
}

- (void)queueReload {
    _reloadPending = YES;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self->_reloadPending && !self->_reordering) [self reload];
    });
}

- (void)tableView:(UITableView *)table willBeginReorderingRowAtIndexPath:(NSIndexPath *)path {
    _reordering = YES;
}

- (void)finishReordering {
    _reordering = NO;
    if (_reloadPending) [self queueReload];
}

- (void)tableView:(UITableView *)table didEndReorderingRowAtIndexPath:(NSIndexPath *)path {
    [self finishReordering];
}

- (void)tableView:(UITableView *)table didCancelReorderingRowAtIndexPath:(NSIndexPath *)path {
    [self finishReordering];
}

- (void)tableView:(UITableView *)table moveRowAtIndexPath:(NSIndexPath *)from toIndexPath:(NSIndexPath *)to {
    [self changeID:[self group:from.section][from.row][SGRNavbarID] group:to.section - SGRNavbarSectionTabs index:to.row update:nil];
    [self queueReload];
}

- (void)checkTapped:(UIButton *)check {
    UIView *view = check;
    while (view && ![view isKindOfClass:UITableViewCell.class]) view = view.superview;
    NSIndexPath *path = view ? [self.tableView indexPathForCell:(UITableViewCell *)view] : nil;
    if (!path || !tabSection(path.section)) return;
    [self changeID:[self group:path.section][path.row][SGRNavbarID] group:path.section - SGRNavbarSectionTabs index:NSNotFound update:^NSDictionary *(NSDictionary *entry) {
        NSMutableDictionary *now = [entry mutableCopy];
        now[SGRNavbarHidden] = [entry[SGRNavbarHidden] boolValue] ? nil : @YES;
        return now;
    }];
    [self.tableView reloadData];
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    if (path.section == SGRNavbarSectionMiniPlayer) {
        [super tableView:table didSelectRowAtIndexPath:path];
        return;
    }
    [table deselectRowAtIndexPath:path animated:YES];
    __weak typeof(self) weakSelf = self;
    switch (path.section) {
        case SGRNavbarSectionFade:
#if SG_CLOVER
            if (path.row == SGRFadeShader) [self.navigationController pushViewController:self.sections[path.section].rows[path.row].page() animated:YES];
#endif
            if (path.row == SGRFadeReset) {
                for (NSString *key in @[SGRKeyNavbarBlur, SGRKeyNavbarStrength, SGRKeyNavbarRange, SGRKeyNavbarFade])
                    [NSUserDefaults.standardUserDefaults removeObjectForKey:key];
                SGPrefsChanged();
                [self refreshFade];
            }
            break;
        case SGRNavbarSectionActions:
            if (path.row == SGRActionTaps) [self.navigationController pushViewController:SGTapActionsSettingsPage(SGRNavbarShownTabs(), ^{ SGRRefreshTabBar(); }) animated:YES];
            break;
        case SGRNavbarSectionTabs:
        case SGRNavbarSectionApart:
            if ([self tableView:table canMoveRowAtIndexPath:path]) [self editRow:path];
            break;
        case SGRNavbarSectionLinks: {
            if (path.row == 1) {
                [self reset];
                break;
            }
            SGPresentAddTabSheet(self, tabPresets(), ^(NSDictionary *tab) {
                SGRNavbarGroups *groups = SGRReadNavbarGroups(NSUserDefaults.standardUserDefaults, SGRCurrentNavbarStock(NO));
                NSMutableDictionary *entry = [tab mutableCopy];
                entry[SGRNavbarID] = NSUUID.UUID.UUIDString;
                [groups[0] addObject:entry];
                SGRSaveNavbarGroups(groups);
                [weakSelf reload];
            });
            break;
        }
    }
}

- (void)editRow:(NSIndexPath *)path {
    NSDictionary *entry = [self group:path.section][path.row];
    NSString *ident = entry[SGRNavbarID];
    BOOL custom = entry[SGRNavbarURI] != nil;
    NSMutableDictionary *draft = [NSMutableDictionary dictionary];
    draft[SGTabTitle] = !custom && [ident isEqual:entry[SGRNavbarTitle]] ? nil : entry[SGRNavbarTitle];
    draft[SGTabIcon] = entry[SGRNavbarIcon];
    draft[SGTabIconSet] = entry[SGRNavbarIconSet];
    draft[SGTabURI] = entry[SGRNavbarURI];
    __weak typeof(self) weakSelf = self;
    void (^remove)(void) = ^{
        [weakSelf changeID:ident group:0 index:NSNotFound update:^NSDictionary *(NSDictionary *now) { return nil; }];
        [weakSelf.tableView reloadData];
    };
    SGPresentOrganizeTabSheet(self, custom ? SGTabEditorCustom : SGTabEditorStock, custom ? tabPresets() : @[], draft,
        custom ? nil : SGRStockTabTitle(ident), ![entry[SGRNavbarHidden] boolValue], path.section == SGRNavbarSectionApart,
        ^(NSDictionary *edited, BOOL visible, BOOL apart) {
            [weakSelf changeID:ident group:apart index:NSNotFound update:^NSDictionary *(NSDictionary *entryNow) {
                NSMutableDictionary *now = [entryNow mutableCopy];
                now[SGRNavbarTitle] = edited[SGTabTitle] ?: ident;
                now[SGRNavbarIcon] = edited[SGTabIcon];
                now[SGRNavbarIconSet] = edited[SGTabIconSet];
                now[SGRNavbarURI] = edited[SGTabURI];
                now[SGRNavbarHidden] = visible ? nil : @YES;
                return now;
            }];
            [weakSelf.tableView reloadData];
        }, custom ? remove : nil);
}

- (void)labelsPicked:(SGRLabelCard *)card {
    if (card.selected) return;
    SGSetEnabled(SGRKeyNavbarHideLabels, !card.names);
    SGRPlayHaptic(SGRHapticSelection);
    SGRRefreshTabBar();
    [self showChoices];
}

// The bar, the preview and the cards, and the list's glyphs, all at once.
- (void)symbolsToggled:(UISwitch *)toggle {
    SGSetEnabled(SGRKeyNavbarSymbols, toggle.on);
    SGRRefreshTabBar();
    [self showChoices];
    [UIView performWithoutAnimation:^{
        [self.tableView reloadSections:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(SGRNavbarSectionTabs, 2)] withRowAnimation:UITableViewRowAnimationNone];
    }];
}

- (void)lensToggled:(UISwitch *)toggle {
    SGSetEnabled(SGRKeyNavbarLensAccent, toggle.on);
    SGRRefreshTabBar();
    [self showChoices];
}

- (void)fadeToggled:(UISwitch *)toggle {
    SGSetEnabled(SGRKeyNavbarFade, toggle.on);
    [self refreshFade];
}

- (void)refreshFade {
    SGRRefreshBarFade();
    [self showChoices];
    [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:SGRNavbarSectionFade] withRowAnimation:UITableViewRowAnimationNone];
}

- (void)customToggled:(UISwitch *)toggle {
    SGSetEnabled(SGRKeyNavbar, toggle.on);
    SGRRefreshTabBar();
    [self showChoices];
    [UIView performWithoutAnimation:^{
        [self.tableView reloadData];
    }];
}

- (void)reset {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:SGL(@"settings.tabbar.reset_alert.title", @"Use Spotify's tabs")
                                                                  message:SGL(@"settings.tabbar.reset_alert.message", @"Every tab of Spotify's comes back where Spotify put it, the tabs you added go, and no tab is split apart.")
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.reset", @"Reset") style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        SGRSaveNavbarGroups(@[[NSMutableArray array], [NSMutableArray array]]);
        [self reload];
    }]];
    SGPresentDark(alert);
    [self presentViewController:alert animated:YES completion:nil];
}

@end

UIViewController *SGRNavbarSettingsPage(void) {
    return [SGRNavbarPage new];
}
