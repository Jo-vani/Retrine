// Studio.h says what this is.
#import <QuartzCore/QuartzCore.h>
#import "Core/SGCore.h"
#import "Core/SGAccentWash.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Native/Appearance/Appearance.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Shared/AppIcon/AppIcon.h"
#import "Shared/TrackColors/TrackColorSettings.h"
#import "Studio.h"

#pragma mark - the accent

typedef struct {
    NSInteger rgb;       // -1 is Spotify's own green, kept as it is
} SGStudioAccent;

// Retrine's lime leads: it is the accent the redesign starts with (SGRDefaultAccent),
// followed by Spotify green and the Redesigned + Studio presets.
static const SGStudioAccent kAccents[] = {
    {SGRDefaultAccent},
    {-1},
    {0x0091FF},
    {SGAppleMusicRed},
    {0xFF9F0A},
    {0xBF5AF2},
    {0x3AA0FF},
    {0x2EE6D6},
    {0xFF8A3D},
    {0xFF5C8A},
    {0xFFC94A},
    {0xBFE3FF},
};
static const NSInteger kAccentCount = sizeof(kAccents) / sizeof(kAccents[0]);

static NSString *accentName(NSInteger index) {
    switch (index) {
        case 0: return @"Retrine";
        case 1: return @"Spotify";
        case 2: return SGL(@"settings.home.gradient.tint.blue", @"Blue");
        case 3: return @"Apple Music";
        case 4: return SGL(@"settings.appearance.accent.orange", @"Orange");
        case 5: return SGL(@"settings.home.gradient.tint.purple", @"Purple");
        case 6: return SGL(@"settings.appearance.swatch.ocean", @"Ocean");
        case 7: return SGL(@"settings.appearance.swatch.aqua", @"Aqua");
        case 8: return SGL(@"settings.appearance.swatch.sunset", @"Sunset");
        case 9: return SGL(@"settings.appearance.swatch.rose", @"Rose");
        case 10: return SGL(@"settings.appearance.swatch.gold", @"Gold");
        case 11: return SGL(@"settings.appearance.swatch.ice", @"Ice");
        default: return @"";
    }
}

static NSString *accentSpoken(NSInteger index) {
    switch (index) {
        case 0: return SGL(@"settings.appearance.swatch.retrine.spoken", @"Retrine lime");
        case 1: return SGL(@"settings.appearance.swatch.spotify.spoken", @"Spotify green");
        case 2: return SGL(@"settings.home.gradient.tint.blue", @"Blue");
        case 3: return SGL(@"settings.appearance.swatch.apple_music.spoken", @"Apple Music red");
        case 4: return SGL(@"settings.appearance.accent.orange", @"Orange");
        case 5: return SGL(@"settings.home.gradient.tint.purple", @"Purple");
        case 6: return SGL(@"settings.appearance.swatch.ocean.spoken", @"Ocean blue");
        case 7: return SGL(@"settings.appearance.swatch.aqua.spoken", @"Aqua");
        case 8: return SGL(@"settings.appearance.swatch.sunset.spoken", @"Sunset orange");
        case 9: return SGL(@"settings.appearance.swatch.rose.spoken", @"Rose pink");
        case 10: return SGL(@"settings.appearance.swatch.gold", @"Gold");
        case 11: return SGL(@"settings.appearance.swatch.ice.spoken", @"Ice blue");
        default: return @"";
    }
}

static BOOL redesign(void) { return SGRedesignedUIStored(); }
static NSString *accentKey(void) { return redesign() ? SGRKeyAccent : SGKeyAccent; }
static NSString *customKey(void) { return redesign() ? SGRKeyAccentCustom : SGKeyAccentCustom; }

// What is stored for the stored look, -1 for Spotify's green: the redesign's own colour while nothing is.
static NSInteger storedAccent(void) {
    NSInteger rgb = SGInt(accentKey(), redesign() ? SGRDefaultAccent : -1);
    return rgb < 0 || rgb > 0xFFFFFF ? -1 : rgb;
}

static NSInteger shownRGB(void) {
    return SGAccentWashRGB(redesign());
}

static NSInteger presetIndex(void) {
    NSInteger rgb = storedAccent();
    for (NSInteger i = 0; i < kAccentCount; i++) if (kAccents[i].rgb == rgb) return i;
    return -1;
}

static NSInteger customRGB(void) {
    NSInteger rgb = SGInt(customKey(), -1);
    return rgb < 0 || rgb > 0xFFFFFF ? -1 : rgb;
}

// A custom colour is put aside before a preset takes its place, so Custom brings it back, as the old menu did.
static void storeAccent(NSInteger rgb, BOOL custom) {
    if (presetIndex() < 0 && storedAccent() >= 0) SGSetInt(customKey(), storedAccent());
    if (redesign()) {
        SGRestartWillChange(SGRKeyAccent, ^id { return @(SGInt(SGRKeyAccent, SGRDefaultAccent)); });
        SGSetInt(SGRKeyAccent, rgb);
        if (custom) SGSetInt(SGRKeyAccentCustom, rgb);
        SGRAccentPreferencesChanged();
    } else {
        SGRestartWillChange(SGKeyAccent, ^id { return @(SGInt(SGKeyAccent, -1)); });
        SGSetInt(SGKeyAccent, rgb);
        if (custom) SGSetInt(SGKeyAccentCustom, rgb);
    }
    SGRefreshAccentWash();
}

static void pickCustomAccent(void (^after)(void)) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    NSInteger current = shownRGB();
    if (redesign()) {
        NSArray<NSNumber *> *recent = SGRAccentRecentFrom([store objectForKey:SGRKeyAccentRecent]);
        SGRPickAccent(SGL(@"settings.appearance.accent_picker.title", @"Accent color"), current, recent, ^(NSInteger rgb) {
            [store setObject:SGRAccentRecentAdding(recent, rgb, current) forKey:SGRKeyAccentRecent];
            storeAccent(rgb, YES);
            if (after) after();
        });
    } else {
        NSArray<NSNumber *> *recent = SGAccentRecentFrom([store objectForKey:SGKeyAccentRecent]);
        SGPickAccent(SGL(@"settings.appearance.accent_color.title", @"Accent color"), current, recent, ^(NSInteger rgb) {
            [store setObject:SGAccentRecentAdding(recent, rgb, current) forKey:SGKeyAccentRecent];
            storeAccent(rgb, YES);
            if (after) after();
        });
    }
}

static UIColor *inkOn(UIColor *color) {
    CGFloat r = 0, g = 0, b = 0, a = 1;
    if (![color getRed:&r green:&g blue:&b alpha:&a]) return UIColor.whiteColor;
    return (0.299 * r + 0.587 * g + 0.114 * b) > 0.55 ? UIColor.blackColor : UIColor.whiteColor;
}

// SGColorRGB preserves the original components, but both looks also recolour green
// layer backgrounds. Render the sample once and let its view clip it to shape.
static UIImage *colorSample(UIColor *color) {
    if (!color) return nil;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(1, 1)];
    UIImage *sample = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGContextSetFillColorWithColor(context.CGContext, color.CGColor);
        CGContextFillRect(context.CGContext, CGRectMake(0, 0, 1, 1));
    }];
    return [sample imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

static void tick(void) {
    UISelectionFeedbackGenerator *feedback = [UISelectionFeedbackGenerator new];
    [feedback selectionChanged];
}

static UIImage *symbol(NSString *name, CGFloat size, UIImageSymbolWeight weight) {
    return [UIImage systemImageNamed:name withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:size weight:weight]];
}

// What a row of swatches or icons is, over its leading end: sentence case, in the face and color of the headers of
// the sections under it (Settings/SGPageStyle.h). The header is laid out at fixed sizes, so the font stops at 15pt.
static UILabel *caption(NSString *text) {
    UILabel *label = [UILabel new];
    label.text = text;
    label.font = SGCappedFont(SGSubtitleFont(), 15);
    label.textColor = SGGrey();
    return label;
}

#pragma mark - a swatch

@interface SGStudioSwatch : UIControl
@property (nonatomic) NSInteger index;   // into kAccents, or -1 for Custom
@property (nonatomic, strong) UIColor *color;
@property (nonatomic) BOOL chosen;
- (void)makeCustom;   // a colour wheel with a plus, for a colour of one's own
@end

@implementation SGStudioSwatch {
    UIImageView *_dot;
    CAGradientLayer *_wheel;
    UIImageView *_plus;
    CAShapeLayer *_ring;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _dot = [UIImageView new];
    _dot.userInteractionEnabled = NO;
    [self addSubview:_dot];
    _ring = [CAShapeLayer layer];
    _ring.fillColor = UIColor.clearColor.CGColor;
    _ring.lineWidth = 2.5;
    [self.layer addSublayer:_ring];
    // A bare control is not something VoiceOver stops on; the header names each one by its color.
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    return self;
}

- (void)makeCustom {
    _wheel = [CAGradientLayer layer];
    _wheel.type = kCAGradientLayerConic;
    _wheel.startPoint = CGPointMake(0.5, 0.5);
    _wheel.endPoint = CGPointMake(0.5, 0);
    NSMutableArray *colors = [NSMutableArray array];
    for (NSInteger i = 0; i <= 6; i++) [colors addObject:(id)[UIColor colorWithHue:i / 6.0 saturation:0.85 brightness:1 alpha:1].CGColor];
    _wheel.colors = colors;
    [_dot.layer addSublayer:_wheel];
    _plus = [[UIImageView alloc] initWithImage:symbol(@"plus", 15, UIImageSymbolWeightBold)];
    _plus.tintColor = UIColor.whiteColor;
    _plus.layer.shadowColor = UIColor.blackColor.CGColor;
    _plus.layer.shadowOpacity = 0.45;
    _plus.layer.shadowRadius = 2;
    _plus.layer.shadowOffset = CGSizeZero;
    [self addSubview:_plus];
}

- (void)setColor:(UIColor *)color {
    _color = color;
    _dot.image = colorSample(color);
    if (_plus) _wheel.hidden = color != nil;
    _plus.tintColor = color ? inkOn(color) : UIColor.whiteColor;
    [self setNeedsLayout];
}

- (void)setChosen:(BOOL)chosen {
    _chosen = chosen;
    _ring.strokeColor = chosen ? UIColor.whiteColor.CGColor : UIColor.clearColor.CGColor;
    self.accessibilityTraits = chosen ? UIAccessibilityTraitButton | UIAccessibilityTraitSelected : UIAccessibilityTraitButton;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect bounds = self.bounds;
    CGFloat inner = 6;
    _dot.frame = CGRectInset(bounds, inner, inner);
    _dot.layer.cornerRadius = _dot.bounds.size.width / 2;
    _dot.clipsToBounds = YES;
    _wheel.frame = _dot.bounds;
    _plus.center = CGPointMake(CGRectGetMidX(bounds), CGRectGetMidY(bounds));
    _ring.frame = bounds;
    _ring.path = [UIBezierPath bezierPathWithOvalInRect:CGRectInset(bounds, 1.5, 1.5)].CGPath;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.15 animations:^{ self.transform = highlighted ? CGAffineTransformMakeScale(0.9, 0.9) : CGAffineTransformIdentity; }];
}
@end

#pragma mark - an icon in the gallery

@interface SGStudioIconTile : UIControl
@property (nonatomic, copy) NSString *name;   // nil for the app's own icon
@property (nonatomic) BOOL chosen;
@end

@implementation SGStudioIconTile {
    UIImageView *_image;
    UILabel *_label;
    UIView *_ring;
    UIImageView *_check;
}

- (instancetype)initWithName:(NSString *)name {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _name = [name copy];
    _ring = [UIView new];
    _ring.userInteractionEnabled = NO;
    _ring.layer.cornerCurve = kCACornerCurveContinuous;
    _ring.layer.borderWidth = 2.5;
    [self addSubview:_ring];
    _image = [UIImageView new];
    _image.userInteractionEnabled = NO;
    _image.contentMode = UIViewContentModeScaleAspectFill;
    _image.clipsToBounds = YES;
    _image.layer.cornerCurve = kCACornerCurveContinuous;
    _image.backgroundColor = SGCardBackground();
    UIImage *picture = SGAppIconImage(name);
    if (picture) {
        _image.image = picture;
    } else {
        _image.image = symbol(@"app.dashed", 26, UIImageSymbolWeightRegular);
        _image.contentMode = UIViewContentModeCenter;
        _image.tintColor = SGGrey();
    }
    [self addSubview:_image];
    _label = [UILabel new];
    _label.text = SGAppIconLabel(name);
    _label.numberOfLines = 2;
    _label.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    _label.textAlignment = NSTextAlignmentCenter;
    _label.adjustsFontSizeToFitWidth = YES;
    _label.minimumScaleFactor = 0.8;
    [self addSubview:_label];
    _check = [[UIImageView alloc] initWithImage:symbol(@"checkmark.circle.fill", 18, UIImageSymbolWeightBold)];
    _check.userInteractionEnabled = NO;
    _check.clipsToBounds = YES;   // its black backing is a circle under the tick, not a square
    [self addSubview:_check];
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = [NSString stringWithFormat:SGL(@"settings.appicon.tile_label", @"%@ icon"), SGAppIconLabel(name)];
    return self;
}

- (void)setChosen:(BOOL)chosen {
    _chosen = chosen;
    UIColor *accent = SGColorRGB(shownRGB());
    _ring.layer.borderColor = chosen ? accent.CGColor : UIColor.clearColor.CGColor;
    _check.hidden = !chosen;
    _check.tintColor = accent;
    _check.backgroundColor = UIColor.blackColor;
    _label.textColor = chosen ? UIColor.whiteColor : SGGrey();
    self.accessibilityTraits = chosen ? UIAccessibilityTraitButton | UIAccessibilityTraitSelected : UIAccessibilityTraitButton;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat side = 62, top = 5;
    CGFloat x = (self.bounds.size.width - side) / 2;
    _image.frame = CGRectMake(x, top, side, side);
    _image.layer.cornerRadius = side * 0.225;
    _ring.frame = CGRectInset(_image.frame, -4.5, -4.5);
    _ring.layer.cornerRadius = _image.layer.cornerRadius + 4.5;
    CGFloat labelWidth = self.bounds.size.width - 4;
    CGFloat height = MIN(28, ceil([_label sizeThatFits:CGSizeMake(labelWidth, CGFLOAT_MAX)].height));
    _label.frame = CGRectMake(2, CGRectGetMaxY(_ring.frame) + 4, labelWidth, height);
    CGSize check = _check.image.size;
    _check.frame = CGRectMake(CGRectGetMaxX(_image.frame) - check.width + 4, top - 4, check.width, check.height);
    _check.layer.cornerRadius = check.width / 2;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.15 animations:^{ self->_image.transform = highlighted ? CGAffineTransformMakeScale(0.92, 0.92) : CGAffineTransformIdentity; }];
}
@end

#pragma mark - the preview

// A small player in the accent: the active Retrine icon, a progress bar, the play button and a tab bar, so a pick is
// seen on what it changes before any screen of Spotify's draws again.
@interface SGStudioPreview : UIView
- (void)showAccent:(UIColor *)accent;
@end

@implementation SGStudioPreview {
    CAGradientLayer *_wash;
    UIImageView *_cover;
    UILabel *_title, *_subtitle;
    UIView *_track;
    UIImageView *_fill, *_back, *_forward, *_heart, *_play, *_playGlyph;
    UIVisualEffectView *_tabs;
    NSArray<UIImageView *> *_tabIcons;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.backgroundColor = SGCardBackground();
    self.layer.cornerRadius = 26;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.clipsToBounds = YES;
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = SGL(@"settings.appearance.accent_preview", @"Preview of the accent color");

    _wash = [CAGradientLayer layer];
    [self.layer addSublayer:_wash];

    _cover = [UIImageView new];
    _cover.contentMode = UIViewContentModeScaleAspectFill;
    _cover.clipsToBounds = YES;
    _cover.layer.cornerRadius = 16;
    _cover.layer.cornerCurve = kCACornerCurveContinuous;
    _cover.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
    [self addSubview:_cover];

    _title = [UILabel new];
    _title.text = @"Retrine";
    _title.font = SGCappedFont(SGBoldTitleFont(), 20);
    _title.adjustsFontSizeToFitWidth = YES;
    _title.minimumScaleFactor = 0.6;
    _title.textColor = UIColor.whiteColor;
    [self addSubview:_title];
    _subtitle = [UILabel new];
    _subtitle.text = SGL(@"settings.appearance.preview_note", @"Changes show here as you make them.");
    _subtitle.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    _subtitle.textColor = SGGrey();
    _subtitle.numberOfLines = 2;
    [self addSubview:_subtitle];
    _heart = [[UIImageView alloc] initWithImage:symbol(@"checkmark.circle.fill", 22, UIImageSymbolWeightSemibold)];
    [self addSubview:_heart];

    _track = [UIView new];
    _track.backgroundColor = [UIColor colorWithWhite:1 alpha:0.18];
    _track.layer.cornerRadius = 2;
    [self addSubview:_track];
    _fill = [UIImageView new];
    _fill.layer.cornerRadius = 2;
    _fill.clipsToBounds = YES;
    [_track addSubview:_fill];

    _back = [[UIImageView alloc] initWithImage:symbol(@"backward.fill", 22, UIImageSymbolWeightSemibold)];
    _forward = [[UIImageView alloc] initWithImage:symbol(@"forward.fill", 22, UIImageSymbolWeightSemibold)];
    _back.tintColor = _forward.tintColor = UIColor.whiteColor;
    [self addSubview:_back];
    [self addSubview:_forward];
    _play = [UIImageView new];
    _play.layer.cornerRadius = 27;
    _play.clipsToBounds = YES;
    [self addSubview:_play];
    _playGlyph = [[UIImageView alloc] initWithImage:symbol(@"play.fill", redesign() ? 32 : 22, UIImageSymbolWeightBold)];
    [_play addSubview:_playGlyph];

    _tabs = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark]];
    _tabs.clipsToBounds = YES;
    [self addSubview:_tabs];
    NSMutableArray<UIImageView *> *icons = [NSMutableArray array];
    for (NSString *name in @[@"house.fill", @"magnifyingglass", @"books.vertical.fill"]) {
        UIImageView *icon = [[UIImageView alloc] initWithImage:symbol(name, 19, UIImageSymbolWeightSemibold)];
        icon.contentMode = UIViewContentModeCenter;
        [_tabs.contentView addSubview:icon];
        [icons addObject:icon];
    }
    _tabIcons = icons;
    return self;
}

- (void)showAccent:(UIColor *)accent {
    UIImage *art = SGAppIconImage(SGAppIconCurrent()) ?: SGAppIconImage(nil);
    if (art) {
        _cover.image = art;
        _cover.contentMode = UIViewContentModeScaleAspectFill;
    } else {
        _cover.image = symbol(@"music.note", 28, UIImageSymbolWeightSemibold);
        _cover.contentMode = UIViewContentModeCenter;
        _cover.tintColor = accent;
    }
    UIColor *wash = SGAccentWashForRGB(shownRGB(), 0.14);
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _wash.colors = wash ? @[(id)wash.CGColor, (id)[wash colorWithAlphaComponent:0].CGColor] : nil;
    [CATransaction commit];
    UIImage *sample = colorSample(accent);
    _fill.image = sample;
    _play.image = redesign() ? nil : sample;
    [UIView animateWithDuration:UIAccessibilityIsReduceMotionEnabled() ? 0 : 0.22 animations:^{
        self.backgroundColor = SGCardBackground();
        self->_playGlyph.tintColor = redesign() ? UIColor.whiteColor : inkOn(accent);
        self->_heart.tintColor = accent;
        for (NSUInteger i = 0; i < self->_tabIcons.count; i++) self->_tabIcons[i].tintColor = i == 0 ? accent : [UIColor colorWithWhite:1 alpha:0.7];
    }];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width, pad = 18;
    _wash.frame = self.bounds;
    CGFloat art = w < 330 ? 60 : 76;
    _cover.frame = CGRectMake(pad, pad + (76 - art) / 2, art, art);
    CGFloat textX = CGRectGetMaxX(_cover.frame) + 14;
    _heart.frame = CGRectMake(w - pad - 24, pad + 26, 24, 24);
    // The name over its line, the pair centered beside the cover whatever the text size makes the name.
    CGFloat textWidth = MAX(0, CGRectGetMinX(_heart.frame) - textX - 8);
    CGFloat titleHeight = ceil(_title.font.lineHeight);
    CGFloat lineHeight = ceil([_subtitle sizeThatFits:CGSizeMake(textWidth, CGFLOAT_MAX)].height);
    CGFloat textY = pad + MAX(0, floor((76 - titleHeight - 2 - lineHeight) / 2));
    _title.frame = CGRectMake(textX, textY, textWidth, titleHeight);
    _subtitle.frame = CGRectMake(textX, textY + titleHeight + 2, textWidth, lineHeight);
    _track.frame = CGRectMake(pad, 116, w - 2 * pad, 4);
    _fill.frame = CGRectMake(0, 0, round(_track.bounds.size.width * 0.62), 4);
    CGFloat mid = w / 2, row = 158;
    _play.frame = CGRectMake(mid - 27, row - 27, 54, 54);
    _playGlyph.center = CGPointMake(29, 27);
    _back.center = CGPointMake(mid - 78, row);
    _forward.center = CGPointMake(mid + 78, row);
    CGFloat tabsWidth = MIN(w - 2 * pad, 300);
    _tabs.frame = CGRectMake((w - tabsWidth) / 2, 202, tabsWidth, 42);
    _tabs.layer.cornerRadius = 21;
    CGFloat slot = _tabs.bounds.size.width / _tabIcons.count;
    for (NSUInteger i = 0; i < _tabIcons.count; i++) _tabIcons[i].frame = CGRectMake(i * slot, 0, slot, 42);
}
@end

static const CGFloat kPreviewHeight = 262;

#pragma mark - the header

// Let swipes start on a thumbnail, including while editing the collection.
@interface SGStudioIconScroll : UIScrollView
@end

@implementation SGStudioIconScroll
- (BOOL)touchesShouldCancelInContentView:(UIView *)view {
    return [view isKindOfClass:SGStudioIconTile.class] || [super touchesShouldCancelInContentView:view];
}
@end

@interface SGStudioHeader : UIView
@property (nonatomic, copy) void (^changed)(void);
@property (nonatomic, weak) UIViewController *owner;
- (CGFloat)layoutForWidth:(CGFloat)width inset:(CGFloat)inset;
- (void)refresh;
@end

@implementation SGStudioHeader {
    SGStudioPreview *_preview;
    UILabel *_accentCaption, *_accentName, *_iconCaption;
    UIButton *_editIcons, *_collectionButton;
    NSArray<NSArray<NSString *> *> *_collections;
    NSUInteger _collectionIndex;
    BOOL _revealIcon;
    NSString *_lastActiveIcon;
    NSMutableSet<NSString *> *_hiddenIcons;
    BOOL _editingIcons;
    UIScrollView *_swatches, *_icons;
    NSArray<SGStudioSwatch *> *_swatchViews;
    NSArray<SGStudioIconTile *> *_tiles;
    BOOL _hasIcons;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _preview = [SGStudioPreview new];
    [self addSubview:_preview];

    _accentCaption = caption(SGL(@"settings.appearance.accent.header", @"Accent"));
    [self addSubview:_accentCaption];
    _accentName = [UILabel new];
    _accentName.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    _accentName.textAlignment = NSTextAlignmentRight;
    [self addSubview:_accentName];
    _swatches = [UIScrollView new];
    _swatches.showsHorizontalScrollIndicator = NO;
    _swatches.alwaysBounceHorizontal = YES;
    _swatches.clipsToBounds = NO;
    [self addSubview:_swatches];
    NSMutableArray<SGStudioSwatch *> *swatches = [NSMutableArray array];
    for (NSInteger i = -1; i < kAccentCount; i++) {
        SGStudioSwatch *swatch = [SGStudioSwatch new];
        swatch.index = i;
        if (i < 0) {
            [swatch makeCustom];
            swatch.accessibilityLabel = SGL(@"settings.appearance.custom_color", @"Custom color");
        } else {
            swatch.color = SGColorRGB(kAccents[i].rgb < 0 ? SGSpotifyGreen : kAccents[i].rgb);
            swatch.accessibilityLabel = accentSpoken(i);
        }
        [swatch addTarget:self action:@selector(swatchTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_swatches addSubview:swatch];
        [swatches addObject:swatch];
    }
    // Custom goes last, after the presets.
    SGStudioSwatch *custom = swatches.firstObject;
    [swatches removeObjectAtIndex:0];
    [swatches addObject:custom];
    _swatchViews = swatches;

    NSArray<NSString *> *names = SGAppIconNames();
    _hasIcons = names.count && UIApplication.sharedApplication.supportsAlternateIcons;
    if (_hasIcons) {
        _iconCaption = caption(SGL(@"settings.appicon.title", @"App icon"));
        [self addSubview:_iconCaption];
        _hiddenIcons = SGAppIconHiddenNames();
        _editIcons = [UIButton buttonWithType:UIButtonTypeSystem];
        _editIcons.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
        _editIcons.contentHorizontalAlignment = UIControlContentHorizontalAlignmentTrailing;
        [_editIcons addTarget:self action:@selector(editIcons) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_editIcons];
        _collections = SGAppIconCollections(names);
        UIButtonConfiguration *style = UIButtonConfiguration.grayButtonConfiguration;
        style.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
        style.background.backgroundInsets = NSDirectionalEdgeInsetsMake(7, 0, 7, 0);
        style.baseForegroundColor = UIColor.whiteColor;
        style.image = symbol(@"chevron.down", 10, UIImageSymbolWeightBold);
        style.imagePlacement = NSDirectionalRectEdgeTrailing;
        style.imagePadding = 6;
        style.contentInsets = NSDirectionalEdgeInsetsMake(0, 12, 0, 12);
        style.titleTextAttributesTransformer = ^NSDictionary *(NSDictionary *attrs) {
            NSMutableDictionary *text = [attrs mutableCopy];
            text[NSFontAttributeName] = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
            return text;
        };
        _collectionButton = [UIButton buttonWithConfiguration:style primaryAction:nil];
        _collectionButton.showsMenuAsPrimaryAction = YES;
        _collectionButton.titleLabel.adjustsFontSizeToFitWidth = YES;
        _collectionButton.titleLabel.minimumScaleFactor = 0.8;
        [self addSubview:_collectionButton];
        _icons = [SGStudioIconScroll new];
        _icons.showsHorizontalScrollIndicator = NO;
        _icons.alwaysBounceHorizontal = YES;
        _icons.clipsToBounds = NO;
        [self addSubview:_icons];
        NSString *current = SGAppIconCurrent();
        NSUInteger selected = 0;
        for (NSUInteger i = 0; current && i < _collections.count; i++) {
            if ([_collections[i] containsObject:current]) selected = i;
        }
        _lastActiveIcon = [current copy];
        [self loadCollection:selected];
    }
    [self refresh];
    return self;
}

// Only instantiate the selected collection. A large icon pack should not
// decode every thumbnail when the Appearance page opens.
- (void)loadCollection:(NSUInteger)index {
    _collectionIndex = index;
    _revealIcon = YES;
    for (SGStudioIconTile *tile in _tiles) [tile removeFromSuperview];
    NSMutableArray *tiles = [NSMutableArray array];
    NSArray *names = _collections[index];
    if (index == 0) names = [@[NSNull.null] arrayByAddingObjectsFromArray:names];
    for (id name in names) {
        SGStudioIconTile *tile = [[SGStudioIconTile alloc] initWithName:name == NSNull.null ? nil : name];
        [tile addTarget:self action:@selector(tileTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_icons addSubview:tile];
        [tiles addObject:tile];
    }
    _tiles = tiles;
    [_icons setContentOffset:CGPointZero animated:NO];
}

- (void)chooseCollection:(NSUInteger)index {
    if (index == _collectionIndex) return;
    tick();
    [self loadCollection:index];
    [self refresh];
    [self layoutForWidth:self.bounds.size.width inset:CGRectGetMinX(_preview.frame)];
}

- (void)updateCollections:(NSString *)current {
    NSMutableArray<UIAction *> *actions = [NSMutableArray array];
    UIAction *selected = nil;
    __weak typeof(self) weakSelf = self;
    for (NSUInteger i = 0; i < _collections.count; i++) {
        NSArray *group = _collections[i];
        NSUInteger count = i == 0 ? 1 : 0;  // Default is always available.
        for (NSString *name in group) {
            if (_editingIcons || [name isEqual:current] || ![_hiddenIcons containsObject:name]) count++;
        }
        if (!count) {
            if (_collectionIndex == i) [self loadCollection:0];
            continue;
        }
        NSString *title = [NSString stringWithFormat:@"%@ (%lu)", SGAppIconCollectionTitle(group), (unsigned long)count];
        UIAction *action = [UIAction actionWithTitle:title image:nil identifier:nil handler:^(__unused UIAction *sender) {
            [weakSelf chooseCollection:i];
        }];
        if (_collectionIndex == i) selected = action;
        [actions addObject:action];
    }
    // The first collection is never filtered out. A fully hidden collection
    // comes back in Edit so the listener can restore any of its icons.
    (selected ?: actions.firstObject).state = UIMenuElementStateOn;
    // Keep Edit about visibility only. Search uses the same visible set as the gallery.
    UIMenu *menu;
    if (_editingIcons) menu = [UIMenu menuWithChildren:actions];
    else {
        UIAction *find = [UIAction actionWithTitle:SGL(@"settings.appicon.find", @"Search icons")
            image:[UIImage systemImageNamed:@"magnifyingglass"] identifier:nil handler:^(__unused UIAction *sender) {
                SGStudioHeader *header = weakSelf;
                if (header.owner && !header->_editingIcons) SGShowPage(header.owner, SGAppIconSearchPage(header->_hiddenIcons));
            }];
        UIMenu *collections = [UIMenu menuWithTitle:@"" image:nil identifier:nil options:UIMenuOptionsDisplayInline children:actions];
        menu = [UIMenu menuWithChildren:@[find, collections]];
    }
    _collectionButton.menu = menu;
    _collectionButton.hidden = actions.count < 2 && _editingIcons;
    UIButtonConfiguration *style = _collectionButton.configuration;
    style.title = SGAppIconCollectionTitle(_collections[_collectionIndex]);
    _collectionButton.configuration = style;
}

- (void)refresh {
    NSInteger preset = presetIndex();
    UIColor *accent = SGColorRGB(shownRGB());
    for (SGStudioSwatch *swatch in _swatchViews) {
        if (swatch.index < 0) {
            NSInteger custom = preset < 0 ? storedAccent() : customRGB();
            swatch.color = custom >= 0 && preset < 0 ? SGColorRGB(custom) : nil;
            swatch.chosen = preset < 0;
        } else {
            swatch.chosen = swatch.index == preset;
        }
    }
    _accentName.text = preset >= 0 ? accentName(preset)
        : [NSString stringWithFormat:SGL(@"settings.appearance.accent.custom_hex", @"Custom #%06lX"), (long)shownRGB()];
    _accentName.textColor = accent;
    [_preview showAccent:accent];
    NSString *current = SGAppIconCurrent();
    if (!_hasIcons) return;
    // A selection made on the search page can belong to a different collection.
    if (_lastActiveIcon != current && ![_lastActiveIcon isEqualToString:current]) {
        _lastActiveIcon = [current copy];
        NSUInteger target = 0;
        for (NSUInteger i = 0; current && i < _collections.count; i++)
            if ([_collections[i] containsObject:current]) { target = i; break; }
        if (target != _collectionIndex) [self loadCollection:target];
        _revealIcon = YES;
    }
    [self updateCollections:current];
    NSUInteger visible = 0;
    for (SGStudioIconTile *tile in _tiles) {
        BOOL active = tile.name ? [tile.name isEqualToString:current] : current == nil;
        BOOL required = !tile.name || active;
        BOOL included = required || ![_hiddenIcons containsObject:tile.name];
        tile.hidden = !_editingIcons && !included;
        tile.enabled = !_editingIcons || !required;
        tile.alpha = included ? 1 : 0.38;
        tile.chosen = _editingIcons ? included : active;
        if (_editingIcons && !required) {
            tile.accessibilityHint = included ? SGL(@"settings.appicon.hide", @"Hide")
                                              : SGL(@"settings.appicon.restore", @"Restore");
        } else {
            tile.accessibilityHint = nil;
        }
        if (!tile.enabled) tile.accessibilityTraits |= UIAccessibilityTraitNotEnabled;
        if (included) visible++;
    }
    _iconCaption.text = _editingIcons ? SGL(@"settings.appicon.visible", @"Choose visible icons") :
        [NSString stringWithFormat:@"%@ (%ld)", SGL(@"settings.appicon.title", @"App icon"), (long)visible];
    _editIcons.tintColor = SGAccentMark();
    [_editIcons setTitle:_editingIcons ? SGL(@"common.done", @"Done") : SGL(@"settings.appicon.edit", @"Edit")
               forState:UIControlStateNormal];
}

- (CGFloat)layoutForWidth:(CGFloat)width inset:(CGFloat)inset {
    CGFloat y = 12, inner = width - 2 * inset;
    _preview.frame = CGRectMake(inset, y, inner, kPreviewHeight);
    y += kPreviewHeight + 24;

    _accentCaption.frame = CGRectMake(inset + 4, y - 3, inner / 2, 20);
    _accentName.frame = CGRectMake(inset + inner / 2, y, inner / 2 - 4, 16);
    y += 22;
    CGFloat side = 46, gap = 8;
    _swatches.frame = CGRectMake(0, y, width, side);
    for (NSUInteger i = 0; i < _swatchViews.count; i++) _swatchViews[i].frame = CGRectMake(inset + i * (side + gap), 0, side, side);
    _swatches.contentSize = CGSizeMake(2 * inset + _swatchViews.count * (side + gap) - gap, side);
    y += side + 22;

    if (_hasIcons) {
        CGFloat editWidth = MIN(inner * 0.4, MAX(56, _editIcons.intrinsicContentSize.width + 8));
        CGFloat available = inner - editWidth - 12;
        CGFloat menuWidth = _collectionButton.hidden ? 0 : MIN(available * 0.6, _collectionButton.intrinsicContentSize.width + 4);
        CGFloat captionWidth = MIN(available - menuWidth - 8, _iconCaption.intrinsicContentSize.width + 1);
        _iconCaption.frame = CGRectMake(inset + 4, y, captionWidth, 32);
        _iconCaption.adjustsFontSizeToFitWidth = YES;
        _collectionButton.frame = CGRectMake(inset + captionWidth + 12, y - 6, menuWidth, 44);
        _editIcons.frame = CGRectMake(inset + inner - editWidth, y - 6, editWidth, 44);
        y += 44;
        CGFloat tileWidth = 84, tileHeight = 108;
        _icons.frame = CGRectMake(0, y, width, tileHeight);
        CGRect selected = CGRectZero;
        NSUInteger count = 0;
        for (SGStudioIconTile *tile in _tiles) {
            if (tile.hidden) continue;
            tile.frame = CGRectMake(inset - 11 + count * tileWidth, 0, tileWidth, tileHeight);
            if (tile.chosen && !_editingIcons) selected = tile.frame;
            count++;
        }
        _icons.contentSize = CGSizeMake(2 * inset - 22 + count * tileWidth, tileHeight);
        if (_revealIcon && width > 0) {
            _revealIcon = NO;
            if (!CGRectIsEmpty(selected)) [_icons scrollRectToVisible:CGRectInset(selected, -5, 0) animated:NO];
        }
        y += tileHeight + 6;
    }
    return y;
}

- (void)swatchTapped:(SGStudioSwatch *)swatch {
    tick();
    if (swatch.index >= 0) {
        storeAccent(kAccents[swatch.index].rgb, NO);
        [self refresh];
        if (self.changed) self.changed();
        return;
    }
    // Custom: the colour kept from before when another preset is on, else the picker.
    NSInteger custom = customRGB();
    if (presetIndex() >= 0 && custom >= 0) {
        storeAccent(custom, YES);
        [self refresh];
        if (self.changed) self.changed();
        return;
    }
    __weak SGStudioHeader *weakSelf = self;
    pickCustomAccent(^{
        SGStudioHeader *strongSelf = weakSelf;
        [strongSelf refresh];
        if (strongSelf.changed) strongSelf.changed();
    });
}

- (void)editIcons {
    _editingIcons = !_editingIcons;
    _revealIcon = !_editingIcons;
    [self refresh];
    [self layoutForWidth:self.bounds.size.width inset:CGRectGetMinX(_preview.frame)];
}

- (void)tileTapped:(SGStudioIconTile *)tile {
    NSString *current = SGAppIconCurrent();
    if (_editingIcons) {
        if (!tile.name || [tile.name isEqualToString:current]) return;
        tick();
        if ([_hiddenIcons containsObject:tile.name]) [_hiddenIcons removeObject:tile.name];
        else [_hiddenIcons addObject:tile.name];
        [NSUserDefaults.standardUserDefaults setObject:_hiddenIcons.allObjects forKey:SGKeyHiddenAppIcons];
        [self refresh];
        return;
    }
    if (tile.name ? [tile.name isEqualToString:current] : current == nil) return;
    tick();
    __weak SGStudioHeader *weakSelf = self;
    SGAppIconSet(tile.name, ^(BOOL ok) { [weakSelf refresh]; });
}

// Long press on Custom always opens the picker, even while a kept colour would be applied by a tap.
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (!self.window) return;
    SGStudioSwatch *custom = _swatchViews.lastObject;
    if (custom.gestureRecognizers.count) return;
    UILongPressGestureRecognizer *hold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(customHeld:)];
    [custom addGestureRecognizer:hold];
}

- (void)customHeld:(UILongPressGestureRecognizer *)hold {
    if (hold.state != UIGestureRecognizerStateBegan) return;
    tick();
    __weak SGStudioHeader *weakSelf = self;
    pickCustomAccent(^{
        SGStudioHeader *strongSelf = weakSelf;
        [strongSelf refresh];
        if (strongSelf.changed) strongSelf.changed();
    });
}
@end

#pragma mark - the page

@interface SGStudioPage : SGTrackColorPage
- (void)refreshPreview;
@end

@implementation SGStudioPage {
    SGStudioHeader *_header;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    _header = [SGStudioHeader new];
    _header.owner = self;
    __weak SGStudioPage *weakSelf = self;
    _header.changed = ^{ [weakSelf.tableView reloadData]; };
    self.tableView.tableHeaderView = _header;
}

- (void)refreshPreview { [_header refresh]; }

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    UITableView *table = self.tableView;
    CGFloat width = table.bounds.size.width;
    if (width <= 0) return;
    CGFloat height = [_header layoutForWidth:width inset:MAX(16, table.layoutMargins.left)];
    if (CGSizeEqualToSize(_header.bounds.size, CGSizeMake(width, height))) return;
    _header.frame = CGRectMake(0, 0, width, height);
    table.tableHeaderView = _header;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [_header refresh];
}
@end

UIViewController *SGStudioAppearancePage(NSArray<SGModSection *> *sections, NSString *note, SGModRow *wash) {
    SGStudioPage *page = [[SGStudioPage alloc] initWithTitle:SGL(@"settings.appearance.title", @"Appearance")
        intro:nil sections:sections footer:note];
    // The stored look may differ from the running look, which owns the global wash notification.
    __weak SGStudioPage *weakPage = page;
    wash.changed = ^(BOOL on) { [weakPage refreshPreview]; };
    return page;
}
