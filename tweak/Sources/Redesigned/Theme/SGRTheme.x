#import "SGRTheme.h"
#import "Core/SGVisualMode.h"
#import "Redesigned/Kit/SGRAurora.h"
#import "Redesigned/Kit/SGRSundown.h"
#import "Redesigned/Kit/SGRNightCity.h"
#import "Redesigned/Kit/SGRPeriapsis.h"
#import "LookKit.h"
#import "AppLook.h"
#import "Shared/AppBackground/SGAppBackground.h"
#import "Shared/AppBackground/SGAppBackgroundStore.h"
#import "Core/SGCore.h"
#import "Core/SGTopController.h"
#import "Settings/SGModPage.h"
#import "Headers/SPTEncoreIconView.h"
#import "Redesigned/Navbar/Navbar.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Redesigned/Kit/SGRBridges.h"
#import "Redesigned/Kit/SGRGlass.h"
#import "Redesigned/Kit/SGRField.h"
#import "Redesigned/Kit/SGRHeaderInfo.h"
#import "Redesigned/Kit/SGRRestyle.h"
#import "Redesigned/Kit/SGRPalette.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Redesigned/Library/Library.h"
#import "Redesigned/Home/Home.h"
#import "Redesigned/Search/Search.h"
#import "Redesigned/Player/PlayerTheme.h"
#import <objc/runtime.h>

static NSDictionary *preset;
static UIImage *cover;
static NSString *picture;
static NSUInteger generation;
static UIColor *field;
static SGRThemePalette *darkPanel;
static BOOL applying, painting, pending;
static char sourceKey, inkRoleKey;
typedef UIColor *(^SGRInkRole)(SGRThemePalette *);

static NSDictionary *modePreset(void) {
    if (!SGCurrentVisualMode()) return nil;
    NSDictionary *lake = @{@"canvas":@0x061C36, @"card":@0x123659, @"glass":@0x123451,
                           @"primary":@0xF6FBFF, @"secondary":@0xBBDDF5, @"accent":@0x75DAFF};
    switch (SGCurrentVisualMode()) {
        case SGModeAeroDay:
            return @{@"base":SGRThemeLight, @"roles":@{@"canvas":@0xD4EBFF, @"card":@0xF1FAFF, @"glass":@0xD4E9FC,
                     @"primary":@0x092541, @"secondary":@0x25465F, @"accent":@0x005B90},
                     @"pages":@{@"player":lake}};
        case SGModeAeroNight:
            return @{@"base":SGRThemeDark, @"roles":lake};
        case SGModePixelCity:
            return @{@"base":SGRThemeDark, @"roles":@{@"canvas":@0x0E1220, @"card":@0x1D2943,
                     @"glass":@0x192039, @"primary":@0xFFFDF6, @"secondary":@0xCFD8E8, @"accent":@0xFFD048}};
        case SGModeBubbles:
            return @{@"base":SGRThemeDark, @"roles":@{@"canvas":@0x00141F, @"card":@0x12303C,
                     @"glass":@0x10303E, @"primary":@0xF3FEFF, @"secondary":@0xB2DBDF, @"accent":@0x8DEEDC}};
        case SGModeAurora:
            return @{@"base":SGRThemeDark, @"roles":SGRAuroraRoles()};
        case SGModeSundown:
            return @{@"base":SGRThemeDark, @"roles":SGRSundownRoles()};
        case SGModeNightCity:
            return @{@"base":SGRThemeDark, @"roles":SGRNightCityRoles()};
        case SGModePeriapsis:
            return @{@"base":SGRThemeDark, @"roles":SGRPeriapsisRoles()};
        case SGModeDigitalRain:
            return @{@"base":SGRThemeDark, @"roles":@{@"canvas":@0x010906, @"card":@0x062619,
                     @"glass":@0x041D13, @"primary":@0xF2FFF5, @"secondary":@0xB5E7CD, @"accent":@0x62FF91}};
        default: return nil;
    }
}

SGRThemePalette *SGRThemePreview(NSString *page) {
    return SGRThemeForPage(page) ?: SGRThemeResolve(SGRThemePreset(SGRThemeDocument()[@"active"]), page, field, SGRIncreaseContrast());
}

// Main-thread tree walks; a class absent on first use can still load later.
#define ThemeClass(key, name) static Class key(void) { \
    static Class cls; \
    if (!cls) cls = objc_lookUpClass(name); \
    return cls; \
}
ThemeClass(controlsClass, "_TtC20NowPlaying_ModesImpl28PlaybackControlsElementsUnit")
ThemeClass(folderHeaderClass, "_TtC22YourLibrary_FolderImpl16FolderHeaderView")
ThemeClass(styleCellClass, "SGRLyricsStyleCell")
ThemeClass(karaokeClass, "SGRKaraokeView")
ThemeClass(lyricsPageClass, "SGRLyricsPage")
ThemeClass(textStyleClass, "SGRLyricsTextStylePage")
ThemeClass(scrollClass, "_TtC21NowPlaying_ScrollImpl23NPVScrollViewController")
ThemeClass(tapScrollClass, "_TtC21NowPlaying_ScrollImpl28NPVTapToScrollViewController")
ThemeClass(playerBackgroundClass, "_TtC21NowPlaying_ScrollImpl27NPVBackgroundViewController")
ThemeClass(searchHeaderClass, "_TtC18Search_FeatureImpl20HeaderViewController")
ThemeClass(settingsClass, "_TtC21Settings_PlatformImpl26SettingsListViewController")
ThemeClass(appBackgroundClass, "SGAppBackgroundView")
ThemeClass(ambientClass, "SGRPageAmbient")
ThemeClass(glassClass, "SGRGlassShape")
ThemeClass(veilClass, "SGRHeroVeil")
ThemeClass(searchPlateClass, "SGRSearchCardPlate")
ThemeClass(surfaceClass, "SGRSurfacePlate")
ThemeClass(likedClass, "SGLikedMark")
ThemeClass(tabBarClass, "SGRSystemTabBar")
ThemeClass(barTextClass, "SGRBarText")
ThemeClass(fieldClass, "SGRArtworkField")
ThemeClass(overlayClass, "SGRPlayerLyricsOverlay")
ThemeClass(encoreIconClass, "SPTEncoreIconView")
ThemeClass(homeTintClass, "SGRHomeTintView")
ThemeClass(libraryRowClass, "_TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer")
ThemeClass(libraryHeaderClass, "_TtC28YourLibrary_YourLibraryXImpl21YourLibraryHeaderView")
ThemeClass(homeHeadingButtonClass, "_TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton")
ThemeClass(glyphClass, "SGRGlyphView")
ThemeClass(pageHostingClass, "_TtC33Navigation_PageAPIIntegrationImpl35IdentifiedPageHostingViewController")
#undef ThemeClass

// These anchors scope ink without giving a header, shelf or track row an opaque background.
static NSString *headerPage(UIView *view) {
    NSString *identifier = view.accessibilityIdentifier;
    if ([identifier isEqual:SGRPlayerTitleID] ||
        [view.nextResponder isKindOfClass:controlsClass()]) return @"player";
    if ([identifier isEqual:@"Components.UI.SectionHeadingHome"] || SGClassNamed(view.class, @"HomeHeaderView")) return @"home";
    if ([identifier isEqual:@"SearchToolBar.Header"] || SGClassEndsWith(view.class, @"SearchHeaderView") ||
        [identifier hasSuffix:@"RowSearch"] || [identifier hasPrefix:@"SearchBarSearch"]) return @"";
    if (SGClassNamed(view.class, @"YourLibraryHeaderView") ||
        [view isKindOfClass:folderHeaderClass()]) return @"library";
    if ([identifier hasPrefix:@"Components.UI.RetrievalRowElementUI"] || [identifier isEqual:@"Encore.ListRow"] ||
        SGClassIs(view.class, @"Encore.ListRow")) return @"detail";
    return nil;
}

static BOOL lyricsPreview(UIView *view) {
    if ([view isKindOfClass:styleCellClass()]) return YES;
    BOOL pill = [view isKindOfClass:UIButton.class];
    if (!pill && !([view isMemberOfClass:UIView.class] && view.isAccessibilityElement &&
                   [view.subviews.firstObject isKindOfClass:karaokeClass()])) return NO;
    for (UIResponder *owner = view.nextResponder; owner; owner = owner.nextResponder) {
        if (![owner isKindOfClass:UIViewController.class]) continue;
        if ([owner isKindOfClass:lyricsPageClass()])
            return !pill || [view isDescendantOfView:((UITableViewController *)owner).tableView.tableHeaderView];
        return !pill && [owner isKindOfClass:textStyleClass()];
    }
    return NO;
}

static UIColor *lyricsBackdrop(void) {
    static UIColor *color;
    if (!color) color = SGColorRGB(0x1C1C1E);
    return color;
}

static NSString *rootPage(UIView *view) {
    NSString *page = SGBrowsingPage(view);
    if (page) return page;
    if (lyricsPreview(view)) return @"";
    UIResponder *owner = view.nextResponder;
    if (![owner isKindOfClass:UIViewController.class]) return nil;
    if ([owner isKindOfClass:scrollClass()] || [owner isKindOfClass:tapScrollClass()] ||
        [owner isKindOfClass:playerBackgroundClass()]) return @"player";
    if ([owner isKindOfClass:searchHeaderClass()] || [owner isKindOfClass:settingsClass()]) return @"";
    return nil;
}

@interface SGRThemeShape : NSObject
@property (nonatomic, strong) id fill, stroke;
@property (nonatomic, strong) UIColor *ink;
@end
@implementation SGRThemeShape
@end

@interface SGRThemePaint : NSObject
@property (nonatomic, strong) SGRThemePalette *palette;
@property (nonatomic, strong) UIColor *background, *backgroundInk, *text, *tint;
@property (nonatomic, strong) UIColor *foreground, *fill;
@property (nonatomic, strong) UIColor *encore, *activeEncore;
@property (nonatomic, strong) id layerFill;
@property (nonatomic, copy) NSAttributedString *attributed, *shown, *placeholder;
@property (nonatomic, copy) NSDictionary<NSAttributedStringKey, id> *typing;
@property (nonatomic, copy) UIButtonConfiguration *configuration;
@property (nonatomic, strong) UIImage *image;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, UIImage *> *images;
@property (nonatomic, strong) NSMapTable<CAShapeLayer *, SGRThemeShape *> *shapes;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, id> *titles, *colors;
@property (nonatomic) BOOL root, preview, query, sheet;
@property (nonatomic) BOOL detached;
@property (nonatomic, weak) SGRThemePaint *parent;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic) UIUserInterfaceStyle style;
@property (nonatomic, weak) UIView *coverPlate;
@property (nonatomic) CGFloat opacity;
@end
@implementation SGRThemePaint
@end

static NSMapTable<UIView *, SGRThemePaint *> *bindings;

// A weak-key map can retain its value after the view dies, until the next resize.
static void setBinding(UIView *view, SGRThemePaint *paint) {
    if (paint) [bindings setObject:paint forKey:view];
    else [bindings removeObjectForKey:view];
    objc_setAssociatedObject(view, &bindings, paint, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static SGRThemePalette *themeForView(UIView *view) {
    for (UIView *v = view; v; v = v.superview) {
        if (darkPanel && [v.accessibilityIdentifier isEqual:@"sheet-view"]) return darkPanel;
        SGRThemePaint *paint = [bindings objectForKey:v];
        if (paint) return paint.palette;
        NSString *page = rootPage(v) ?: headerPage(v);
        if (page) return SGRThemeForPage(page);
    }
    return SGRThemeForPage(nil);
}

static UIColor *source(UIColor *color) {
    color = SGRLookSourceInk(color);
    return objc_getAssociatedObject((__bridge id)color.CGColor, &sourceKey) ?: color;
}

static BOOL neutral(UIColor *color, CGFloat *white, CGFloat *alpha) {
    CGFloat green, blue;
    if (![color getRed:white green:&green blue:&blue alpha:alpha] || !*alpha) return NO;
    return MAX(*white, MAX(green, blue)) - MIN(*white, MIN(green, blue)) < 0.02;
}

static BOOL neutralGlyph(CGColorRef color) {
    CGFloat white, alpha;
    return color && neutral([UIColor colorWithCGColor:color], &white, &alpha);
}

static void paintShapes(CALayer *layer, SGRThemePaint *paint) {
    if ([layer isKindOfClass:CAShapeLayer.class]) {
        CAShapeLayer *shape = (id)layer;
        SGRThemeShape *saved = [paint.shapes objectForKey:shape];
        BOOL fill = saved.fill && CGColorEqualToColor(shape.fillColor, saved.ink.CGColor);
        BOOL stroke = saved.stroke && CGColorEqualToColor(shape.strokeColor, saved.ink.CGColor);
        id originalFill = fill ? saved.fill : neutralGlyph(shape.fillColor) ? (__bridge id)shape.fillColor : nil;
        id originalStroke = stroke ? saved.stroke : neutralGlyph(shape.strokeColor) ? (__bridge id)shape.strokeColor : nil;
        if (originalFill || originalStroke) {
            if (!saved) {
                if (!paint.shapes) paint.shapes = NSMapTable.weakToStrongObjectsMapTable;
                saved = [SGRThemeShape new];
                [paint.shapes setObject:saved forKey:shape];
            }
            saved.fill = originalFill;
            saved.stroke = originalStroke;
            saved.ink = paint.foreground;
            if (originalFill && !CGColorEqualToColor(shape.fillColor, saved.ink.CGColor)) shape.fillColor = saved.ink.CGColor;
            if (originalStroke && !CGColorEqualToColor(shape.strokeColor, saved.ink.CGColor)) shape.strokeColor = saved.ink.CGColor;
        }
    }
    for (CALayer *sub in layer.sublayers)
        if (![sub.delegate isKindOfClass:UIView.class]) paintShapes(sub, paint);
}

static SGRInkRole inkRole(UIColor *color) {
    return objc_getAssociatedObject((__bridge id)color.CGColor, &inkRoleKey);
}

UIColor *SGRThemeStockInk(UIColor *color) {
    return inkRole(color) ? source(color) : color;
}

static BOOL usesSheetAccent(UIColor *color, NSAttributedString *text) {
    if (SGRAccentIsToken(color)) return YES;
    __block BOOL found = NO;
    [text enumerateAttribute:NSForegroundColorAttributeName inRange:NSMakeRange(0, text.length) options:0
        usingBlock:^(UIColor *run, NSRange range, BOOL *stop) {
            if ([run isKindOfClass:UIColor.class] && SGRAccentIsToken(run)) found = *stop = YES;
        }];
    return found;
}

static UIColor *ink(UIColor *color, SGRThemePaint *paint) {
    if (paint.foreground) return paint.foreground;
    SGRThemePalette *theme = paint.palette;
    if (paint.sheet) return SGRAccentIsToken(color) ? theme.accent : color;
    if (color == theme.primary || color == theme.secondary || color == theme.tertiary || color == theme.accent) return color;
    if (SGRAccentIsToken(color)) return theme.accent;
    CGFloat white, alpha;
    if (!neutral(color, &white, &alpha)) return color;
    if (white >= 0.95 && alpha >= 0.9) return theme.primary;
    return white * alpha >= 0.55 ? theme.secondary : theme.tertiary;
}

static UIColor *iconInk(UIColor *original, SGRThemePaint *paint, BOOL encore) {
    if (paint.query) return paint.palette.accent;
    // A semantic color already accounts for its surface, including the canvas glyph on a solid disc.
    if (source(original) != original) return original;
    if (!encore) return ink(original, paint);
    if (SGRAccentIsToken(original)) return paint.palette.accent;
    CGFloat white, alpha;
    return neutral(original, &white, &alpha) ? ink(original, paint) : original;
}

static void captureBackground(SGRThemePaint *paint, UIColor *color) {
    SGRInkRole role = inkRole(color);
    paint.backgroundInk = role ? role(paint.palette) : nil;
    paint.background = source(color);
}

static UIColor *background(SGRThemePaint *paint) {
    if (paint.sheet) return paint.background;
    if (paint.fill) return paint.fill;
    if (paint.backgroundInk) return paint.backgroundInk;
    if (paint.preview) return paint.root ? lyricsBackdrop() : paint.background;
    if (paint.root) return paint.palette.canvas;
    UIColor *color = paint.background;
    if (SGRAccentIsToken(color)) return paint.palette.accent;
    CGFloat white, alpha;
    if (!neutral(color, &white, &alpha)) return color;
    if (alpha < 1) return white >= 0.95 && alpha <= 0.2 ? [paint.palette.primary colorWithAlphaComponent:alpha] : color;
    if (white <= 0.10) return paint.palette.canvas;
    if (white <= 0.25) return paint.palette.card;
    return color;
}

static NSAttributedString *themedString(NSAttributedString *text, SGRThemePaint *paint, UIColor *fallback) {
    __block NSMutableAttributedString *updated;
    [text enumerateAttribute:NSForegroundColorAttributeName inRange:NSMakeRange(0, text.length) options:0
        usingBlock:^(UIColor *color, NSRange range, BOOL *stop) {
            if (color && ![color isKindOfClass:UIColor.class]) return;
            if (!color && paint.sheet) return;
            UIColor *mapped = color ? ink(source(color), paint) : fallback;
            if (!mapped || [mapped isEqual:color]) return;
            if (!updated) updated = text.mutableCopy;
            [updated addAttribute:NSForegroundColorAttributeName value:mapped range:range];
        }];
    if (paint.sheet) return updated ?: text;
    [text enumerateAttribute:NSAttachmentAttributeName inRange:NSMakeRange(0, text.length) options:0
        usingBlock:^(NSTextAttachment *attachment, NSRange range, BOOL *stop) {
            if (![attachment isKindOfClass:NSTextAttachment.class] || !attachment.image ||
                attachment.image.renderingMode == UIImageRenderingModeAlwaysTemplate) return;
            NSTextAttachment *icon = [[NSTextAttachment alloc] initWithData:attachment.contents ofType:attachment.fileType];
            icon.bounds = attachment.bounds;
            icon.image = [attachment.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
            if (!updated) updated = text.mutableCopy;
            [updated addAttribute:NSAttachmentAttributeName value:icon range:range];
        }];
    return updated ?: text;
}

static void paintLabel(UILabel *label, SGRThemePaint *paint, NSAttributedString *text) {
    UIColor *color = ink(paint.text, paint) ?: paint.palette.primary;
    NSAttributedString *styled = themedString(text, paint, color);
    if (![label.textColor isEqual:color]) label.textColor = color;
    if (styled && ![label.attributedText isEqual:styled]) label.attributedText = styled;
    paint.attributed = text;
    paint.shown = label.attributedText;
}

// A Look refresh changes the displayed text, not the app's source saved for reuse and restoration.
void SGRThemeApplyLook(UILabel *label, UIFont *font, UIColor *ink, NSAttributedString *text) {
    SGRThemePaint *paint = [bindings objectForKey:label];
    BOOL styled = [paint.shown isEqual:label.attributedText];
    BOOL outer = painting;
    painting = YES;
    if (font) label.font = font;
    if (ink) label.textColor = ink;
    if (text) label.attributedText = text;
    if (styled) paint.shown = label.attributedText;
    painting = outer;
}

static NSAttributedString *queryInk(NSAttributedString *text, UIColor *color) {
    if (!text.length) return text;
    NSMutableAttributedString *result = text.mutableCopy;
    [result addAttribute:NSForegroundColorAttributeName value:color range:NSMakeRange(0, text.length)];
    return result;
}

static NSDictionary *queryTyping(NSDictionary *attributes, UIColor *color) {
    NSMutableDictionary *typed = attributes.mutableCopy ?: [NSMutableDictionary dictionary];
    typed[NSForegroundColorAttributeName] = color;
    return typed;
}

static BOOL queryInput(UIView *view) {
    if (![view isKindOfClass:UITextField.class] && ![view isKindOfClass:UITextView.class]) return NO;
    for (UIView *host = view; host; host = host.superview)
        if ([host.accessibilityIdentifier hasPrefix:@"SearchBarSearch"]) return YES;
    return NO;
}

static void paintQuery(UIView *view, SGRThemePaint *paint) {
    id input = view;
    UITextView *editor = [view isKindOfClass:UITextView.class] ? (id)view : nil;
    if (!paint.query) {
        paint.query = YES;
        paint.text = source([input textColor]);
        paint.tint = view.tintColor;
        paint.attributed = [input attributedText];
        if (editor) paint.typing = editor.typingAttributes;
        else paint.placeholder = [input attributedPlaceholder];
    }
    [input setTextColor:paint.palette.primary];
    view.tintColor = paint.palette.accent;
    if (editor) {
        editor.typingAttributes = queryTyping(paint.typing, paint.palette.primary);
    } else {
        if (paint.attributed.length) [input setAttributedText:queryInk(paint.attributed, paint.palette.primary)];
        if (paint.placeholder) [input setAttributedPlaceholder:queryInk(paint.placeholder, paint.palette.secondary)];
    }
    paint.shown = [input attributedText];
}

static UIImage *templateIcon(UIImage *image) {
    return image.renderingMode == UIImageRenderingModeAlwaysTemplate ? image : [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

static UIImage *buttonIcon(UIImage *image, SGRThemePaint *paint, UIControlState state) {
    UIImage *icon = templateIcon(image);
    if (icon != image && !paint.images) paint.images = [NSMutableDictionary dictionary];
    paint.images[@(state)] = icon != image ? image : nil;
    return icon;
}

static UIButtonConfiguration *buttonLook(UIButtonConfiguration *original, SGRThemePaint *paint) {
    if (!original) return nil;
    UIButtonConfiguration *look = original.copy;
    if (paint.preview) {
        if (!original.baseBackgroundColor) {
            look.baseForegroundColor = UIColor.whiteColor;
            look.baseBackgroundColor = lyricsBackdrop();
            UIBackgroundConfiguration *background = look.background;
            background.backgroundColor = lyricsBackdrop();
            look.background = background;
        }
        return look;
    }
    UIColor *color = ink(source(original.baseForegroundColor), paint) ?: paint.palette.primary;
    look.baseForegroundColor = color;
    if (paint.foreground && original.image) {
        look.image = templateIcon(original.image);
        look.imageColorTransformer = ^UIColor *(UIColor *input) { return color; };
    }
    if (original.attributedTitle) look.attributedTitle = themedString(original.attributedTitle, paint, color);
    if (original.attributedSubtitle) look.attributedSubtitle = themedString(original.attributedSubtitle, paint, paint.foreground ?: paint.palette.secondary);
    if (paint.fill) look.baseBackgroundColor = paint.fill;
    return look;
}

static NSArray<NSNumber *> *buttonStates(void) {
    return @[@(UIControlStateNormal), @(UIControlStateHighlighted), @(UIControlStateSelected), @(UIControlStateDisabled)];
}

static void paintButton(UIButton *button, SGRThemePaint *paint) {
    if (paint.configuration) {
        button.configuration = buttonLook(paint.configuration, paint);
        return;
    }
    if (paint.foreground) {
        for (NSNumber *key in buttonStates()) {
            UIControlState state = key.unsignedIntegerValue;
            UIImage *image = [button imageForState:state];
            if (image && image.renderingMode != UIImageRenderingModeAlwaysTemplate)
                [button setImage:buttonIcon(image, paint, state) forState:state];
        }
    }
    for (NSNumber *state in paint.colors) {
        id original = paint.colors[state];
        UIColor *color = ink(original == NSNull.null ? nil : source(original), paint) ?: paint.palette.primary;
        [button setTitleColor:color forState:state.unsignedIntegerValue];
    }
    for (NSNumber *state in paint.titles) {
        id title = paint.titles[state];
        if (title == NSNull.null) continue;
        [button setAttributedTitle:themedString(title, paint, [button titleColorForState:state.unsignedIntegerValue])
                          forState:state.unsignedIntegerValue];
    }
}

static void restore(UIView *view, SGRThemePaint *paint, BOOL reapplying) {
    if (paint.root || paint.preview) view.overrideUserInterfaceStyle = paint.style;
    if (paint.root) objc_setAssociatedObject(view, SGBackgroundCanvasKey(), nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (paint.root || paint.background || paint.fill)
        view.backgroundColor = reapplying && paint.backgroundInk ? paint.backgroundInk : paint.background;
    if (paint.layerFill) view.layer.backgroundColor = (__bridge CGColorRef)paint.layerFill;
    if (paint.query) {
        id input = view;
        BOOL styled = [paint.shown isEqual:[input attributedText]];
        [input setTextColor:paint.text];
        if (styled && paint.attributed.length) [input setAttributedText:paint.attributed];
        if ([view isKindOfClass:UITextView.class]) [input setTypingAttributes:paint.typing];
        else [input setAttributedPlaceholder:paint.placeholder];
    } else if (paint.text) {
        UILabel *label = (id)view;
        BOOL styled = paint.shown && [paint.shown isEqual:label.attributedText];
        label.textColor = paint.text;
        if (styled) label.attributedText = paint.attributed;
    }
    if (paint.tint) view.tintColor = source(paint.tint);
    if ([view isKindOfClass:encoreIconClass()]) {
        SPTEncoreIconView *icon = (id)view;
        icon.foregroundColor = source(paint.encore);
        icon.activeForegroundColor = source(paint.activeEncore);
    }
    for (CAShapeLayer *shape in paint.shapes) {
        SGRThemeShape *saved = [paint.shapes objectForKey:shape];
        if (saved.fill && CGColorEqualToColor(shape.fillColor, saved.ink.CGColor)) shape.fillColor = (__bridge CGColorRef)saved.fill;
        if (saved.stroke && CGColorEqualToColor(shape.strokeColor, saved.ink.CGColor)) shape.strokeColor = (__bridge CGColorRef)saved.stroke;
    }
    if (paint.image) ((UIImageView *)view).image = paint.image;
    if (paint.colors || paint.configuration) {
        UIButton *button = (id)view;
        for (NSNumber *state in paint.images)
            [button setImage:paint.images[state] forState:state.unsignedIntegerValue];
        for (NSNumber *state in paint.colors) {
            id color = paint.colors[state];
            [button setTitleColor:color == NSNull.null ? nil : color forState:state.unsignedIntegerValue];
        }
        for (NSNumber *state in paint.titles) {
            id title = paint.titles[state];
            [button setAttributedTitle:title == NSNull.null ? nil : title forState:state.unsignedIntegerValue];
        }
        if (paint.configuration) button.configuration = paint.configuration;
    }
    if ([view isKindOfClass:homeTintClass()]) view.layer.opacity = paint.opacity;
    [paint.coverPlate removeFromSuperview];
    setBinding(view, nil);
}

static BOOL playerLyricsPanel(UIView *view) {
    return [view.superview.superview isKindOfClass:overlayClass()];
}

// A retained page or reusable cell leaves as a unit. Separately removed subtrees still need stock ink.
static BOOL detach(UIView *view, SGRThemePaint *paint) {
    if (paint.detached) return YES;
    if (!paint || view.window || paint.sheet || paint.preview) return NO;
    if (!paint.root) {
        UIView *parent = view.superview;
        SGRThemePaint *above = [bindings objectForKey:parent];
        if (![view isKindOfClass:UICollectionReusableView.class] && ![view isKindOfClass:UITableViewCell.class] &&
            !detach(parent, above)) return NO;
        if (above) paint.parent = above;
        if (!paint.parent) return NO;
    } else if (!SGBrowsingPage(view)) return NO;
    paint.detached = YES;
    return YES;
}

// UIKit delivers children first. Validate the entire path once, including off-window moves of a container.
static SGRThemePaint *resumePaint(UIView *view) {
    SGRThemePaint *paint = [bindings objectForKey:view];
    if (!paint.detached) return paint;
    paint.detached = NO;
    NSString *identifier = view.accessibilityIdentifier;
    BOOL valid = identifier == paint.identifier || [identifier isEqual:paint.identifier];
    if (paint.root) {
        NSString *page = SGBrowsingPage(view);
        valid = valid && page && SGRThemeForPage(page) == paint.palette;
    } else {
        UIView *parent = view.superview;
        SGRThemePaint *above = resumePaint(parent);
        valid = valid && above && above == paint.parent &&
                !([parent isKindOfClass:UIImageView.class] && ((UIImageView *)parent).image);
    }
    if (valid) return paint;
    restore(view, paint, NO);
    return nil;
}

// UIKit can notify children before their container. Resolve against actual ancestors, never callback order.
static SGRThemePalette *attachedPalette(UIView *view, NSString *page, BOOL *sheet) {
    BOOL candidate = darkPanel && [view isKindOfClass:UILabel.class];
    for (UIView *v = view; v; v = v.superview) {
        if (candidate && ([v.nextResponder isKindOfClass:SGPage.class] ||
            ([v isKindOfClass:UITableView.class] && [((UITableView *)v).delegate isKindOfClass:SGPage.class]))) return nil;
        if ([v isKindOfClass:appBackgroundClass()] ||
            [v isKindOfClass:ambientClass()] || [v isKindOfClass:glassClass()] ||
            [v isKindOfClass:veilClass()] || [v isKindOfClass:searchPlateClass()] ||
            [v isKindOfClass:surfaceClass()] || [v isKindOfClass:likedClass()] ||
            [v isKindOfClass:tabBarClass()] || [v isKindOfClass:barTextClass()]) return nil;
        if ([v isKindOfClass:karaokeClass()]) {
            if (!playerLyricsPanel(v)) return nil;
            SGRThemePalette *player = SGRThemeForPage(@"player");
            if (player.style != UIUserInterfaceStyleLight) {
                if ([view isKindOfClass:UILabel.class]) {
                    UILabel *label = (id)view;
                    UIColor *stock = SGRThemeStockInk(label.textColor);
                    if (stock != label.textColor) label.textColor = stock;
                }
                return nil;
            }
            return [view isKindOfClass:UILabel.class] || [view isKindOfClass:UIButton.class] ? player : nil;
        }
        if (v != view && ([v isKindOfClass:fieldClass()] ||
            ([v isKindOfClass:UIImageView.class] && ((UIImageView *)v).image))) return nil;
        SGRThemePaint *paint = resumePaint(v);
        if (v != view && (paint.preview || [v isKindOfClass:styleCellClass()])) return nil;
        if (paint) return paint.palette;
        NSString *root = (v == view ? page : rootPage(v)) ?: headerPage(v);
        if (root) return SGRThemeForPage(root);
        if (candidate && [v.accessibilityIdentifier isEqual:@"sheet-view"]) break;
    }
    // UIKit presentations such as Queue have no sheet-view. An explicitly excluded subtree never gets here.
    *sheet = candidate && view.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    return nil;
}

static SGRThemePaint *bindSheetLabel(UILabel *label) {
    SGRThemePaint *paint = [SGRThemePaint new];
    paint.sheet = YES;
    paint.palette = darkPanel;
    paint.text = source(label.textColor);
    setBinding(label, paint);
    return paint;
}

static SGRThemePaint *labelPaint(UILabel *label, UIColor *color, NSAttributedString *text) {
    SGRThemePaint *paint = [bindings objectForKey:label];
    if (paint || !darkPanel || !label.window || !usesSheetAccent(color, text)) return paint;
    if ([label.superview isKindOfClass:UIButton.class] && ((UIButton *)label.superview).titleLabel == label) return nil;
    BOOL sheet = NO;
    attachedPalette(label, rootPage(label), &sheet);
    return sheet ? bindSheetLabel(label) : nil;
}

static void refreshLibraryLayers(UIView *view) {
    if (SGRThemeStyle) SGRLibraryThemeControl(view);
    if ([view isKindOfClass:libraryRowClass()])
        SGRLibraryRefreshRowLayers(view);
    else if ([view isKindOfClass:libraryHeaderClass()] ||
             [view isKindOfClass:folderHeaderClass()])
        SGRLibraryRefreshHeaderLayers(view);
}

static void refreshComponents(UIView *view) {
    refreshLibraryLayers(view);
    SGRRefreshSearchResults(view);
    if ([view isKindOfClass:SGRHeaderInfo.class]) [(SGRHeaderInfo *)view sgr_refreshTheme];
    BOOL homeCard = [view.accessibilityIdentifier isEqual:@"Components.UI.HomeCard"];
    if (homeCard && !SGRThemeStyle) SGRHomeResetLargeCard(view);
    if (homeCard || [view.accessibilityIdentifier isEqual:@"Shortcut.Card.Home"] || headerPage(view) ||
        [view isKindOfClass:homeHeadingButtonClass()])
        [view setNeedsLayout];
}

static void bindView(UIView *view, SGRThemePalette *theme, BOOL root, UIColor *foreground, UIColor *fill) {
    SGRThemePaint *paint = [bindings objectForKey:view];
    BOOL first = !paint;
    if (first) paint = [SGRThemePaint new];
    paint.palette = theme;
    if (first) {
        paint.parent = [bindings objectForKey:view.superview];
        paint.identifier = view.accessibilityIdentifier;
        captureBackground(paint, view.backgroundColor);
        CGColorRef layer = SGBackgroundPaint ? SGBackgroundUnderlyingFill(view) : view.layer.backgroundColor;
        if (layer && (!view.backgroundColor || !CGColorEqualToColor(layer, view.backgroundColor.CGColor))) paint.layerFill = (__bridge id)layer;
        setBinding(view, paint);
    }
    paint.foreground = foreground;
    paint.fill = fill;
    if (root && first) {
        objc_setAssociatedObject(view, SGBackgroundCanvasKey(), theme, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (SGBackgroundPaint) SGBackgroundRefreshRoot(view);
        paint.root = YES;
        paint.preview = lyricsPreview(view);
        paint.style = view.overrideUserInterfaceStyle;
        view.overrideUserInterfaceStyle = paint.preview ? UIUserInterfaceStyleDark : theme.style;
        if (paint.preview && [view isKindOfClass:UIButton.class]) {
            UIButton *button = (id)view;
            paint.root = NO;
            paint.configuration = button.configuration;
            button.configuration = buttonLook(paint.configuration, paint);
            return;
        }
        if (paint.preview && [view.backgroundColor isEqual:theme.card]) paint.background = lyricsBackdrop();
    }
    if ([view isKindOfClass:homeTintClass()]) {
        paint.opacity = view.layer.opacity;
        view.layer.opacity = 0;
    }
    if ([view isKindOfClass:fieldClass()]) {
        UIView *plate = [[UIView alloc] initWithFrame:view.bounds];
        plate.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        plate.userInteractionEnabled = NO;
        plate.backgroundColor = theme.canvas;
        plate.layer.zPosition = 1;
        [view addSubview:plate];
        paint.coverPlate = plate;
        return;
    }
    UIColor *color = background(paint);
    if (color != view.backgroundColor && ![color isEqual:view.backgroundColor]) view.backgroundColor = color;
    if (fill && !CGColorEqualToColor(SGBackgroundPaint ? SGBackgroundUnderlyingFill(view) : view.layer.backgroundColor, fill.CGColor))
        view.layer.backgroundColor = fill.CGColor;
    if ([view isKindOfClass:encoreIconClass()]) {
        SPTEncoreIconView *icon = (id)view;
        if (first) {
            paint.encore = icon.foregroundColor;
            paint.activeEncore = icon.activeForegroundColor;
        }
        icon.foregroundColor = iconInk(paint.encore, paint, YES);
        icon.activeForegroundColor = iconInk(paint.activeEncore, paint, YES);
    }
    if (foreground && queryInput(view)) {
        paintQuery(view, paint);
    } else if ([view isKindOfClass:UILabel.class]) {
        UILabel *label = (id)view;
        if (first) paint.text = source(label.textColor);
        NSAttributedString *text = [paint.shown isEqual:label.attributedText] ? paint.attributed : label.attributedText;
        paintLabel(label, paint, text);
    } else if (foreground || [view isKindOfClass:UIImageView.class] || [view isKindOfClass:UIControl.class]) {
        if (!paint.tint) paint.tint = view.tintColor;
        UIColor *mapped = iconInk(paint.tint, paint, NO);
        if (mapped && ![mapped isEqual:view.tintColor]) view.tintColor = mapped;
        if (foreground && [view isKindOfClass:UIImageView.class]) {
            UIImageView *icon = (id)view;
            if (icon.image && icon.image.renderingMode != UIImageRenderingModeAlwaysTemplate) {
                paint.image = icon.image;
                icon.image = templateIcon(icon.image);
            }
        }
        if ([view isKindOfClass:UIButton.class]) {
            UIButton *button = (id)view;
            if (first) {
                paint.configuration = button.configuration;
                paint.colors = [NSMutableDictionary dictionary];
                paint.titles = [NSMutableDictionary dictionary];
                if (!paint.configuration) {
                    for (NSNumber *key in buttonStates()) {
                        UIColor *original = [button titleColorForState:key.unsignedIntegerValue];
                        if (original || !key.integerValue) paint.colors[key] = original ?: NSNull.null;
                        paint.titles[key] = [button attributedTitleForState:key.unsignedIntegerValue];
                    }
                }
            }
            if (first || foreground || fill) paintButton(button, paint);
        }
    }
}

// The source color is itself a playback signal on rows without bars or an indicator.
static void bindTrackTitle(UILabel *title) {
    SGRThemePalette *detail = SGRThemeForPage(@"detail");
    SGRThemePaint *paint = [bindings objectForKey:title];
    if (paint.palette == detail && !paint.foreground) return;
    BOOL outer = painting;
    painting = YES;
    bindView(title, detail, NO, nil, nil);
    painting = outer;
}

static UIView *listBackground(UIView *view) {
    if ([view isKindOfClass:UICollectionView.class]) return ((UICollectionView *)view).backgroundView;
    if ([view isKindOfClass:UITableView.class]) return ((UITableView *)view).backgroundView;
    return nil;
}

static void styleView(UIView *view, UIColor *foreground, UIColor *fill) {
    if (!view) return;
    BOOL outer = painting;
    painting = YES;
    SGRThemePaint *paint = [bindings objectForKey:view];
    if (!foreground && !fill) {
        if (paint) restore(view, paint, NO);
    } else if (paint.query && [view isKindOfClass:UITextView.class]) {
        UITextView *editor = (id)view;
        if (![editor.textColor isEqual:foreground]) editor.textColor = foreground;
        if (![editor.typingAttributes[NSForegroundColorAttributeName] isEqual:foreground])
            editor.typingAttributes = queryTyping(editor.typingAttributes, foreground);
        if (![editor.tintColor isEqual:paint.palette.accent]) editor.tintColor = paint.palette.accent;
    } else if (view.window && (paint.foreground != foreground || paint.fill != fill ||
                               (foreground && [view isKindOfClass:UILabel.class] && ![((UILabel *)view).textColor isEqual:foreground]) ||
                               (foreground && [view isKindOfClass:glyphClass()] && ![view.tintColor isEqual:foreground]) ||
                               (fill && !CGColorEqualToColor(SGBackgroundPaint ? SGBackgroundUnderlyingFill(view) : view.layer.backgroundColor, fill.CGColor)))) {
        bindView(view, themeForView(view), rootPage(view) != nil, foreground, fill);
    }
    if (fill && view.window) {
        UIView *back = listBackground(view);
        if (back) styleView(back, nil, fill);
    }
    if (foreground && view.window && ![view isKindOfClass:UILabel.class])
        paintShapes(view.layer, [bindings objectForKey:view]);
    painting = outer;
}

// The Mini-Player shares the full-screen Play identifier but owns its own glass ink.
static BOOL inPlayer(UIView *view) {
    for (UIView *host = view.superview; host; host = host.superview) {
        NSString *page = rootPage(host) ?: headerPage(host);
        if (page) return [page isEqual:@"player"];
    }
    return NO;
}

static void refreshPlayerOption(UIView *view) {
    if (SGRPlayerIsOption(view) && inPlayer(view)) SGRThemePlayerOption(view, SGPlayerState().options);
}

static BOOL lightPageStatus(UIViewController *owner) {
    if (!SGRThemeEnabled()) return NO;
    UIView *host = owner.viewIfLoaded;
    UIView *page = SGFirstView(host, ^BOOL(UIView *v) { return SGBrowsingPage(v) != nil; });
    NSString *key = SGBrowsingPage(page);
    if (SGRThemeForPage(key).style != UIUserInterfaceStyleLight) return NO;
    if (![key isEqual:@"detail"]) return YES;
    // The header's top scrim remains dark even when the lower dissolve is light.
    return !SGFirstView(page, ^BOOL(UIView *view) {
        return SGRHeroCoversStatusBar(view);
    });
}

static char pageStatusKey;

static void headerCoverageChanged(UIView *page) {
    Class hosting = pageHostingClass();
    for (UIResponder *r = page; r; r = r.nextResponder) {
        if (![r isKindOfClass:hosting]) continue;
        UIViewController *owner = (UIViewController *)r;
        NSNumber *previous = objc_getAssociatedObject(owner, &pageStatusKey);
        BOOL light = lightPageStatus(owner);
        if (previous && previous.boolValue != light) {
            objc_setAssociatedObject(owner, &pageStatusKey, @(light), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [owner setNeedsStatusBarAppearanceUpdate];
        }
        return;
    }
}

static UIColor *transportInk(NSString *identifier) {
    SGRThemePalette *player = SGRThemeForPage(@"player");
    return SGCurrentVisualMode() == SGModePixelCity && [identifier isEqual:SGRPlayerPlayID] ? player.canvas : player.primary;
}

static UIColor *componentInk(UIView *view, SGRThemePalette *palette) {
    if (queryInput(view)) return palette.primary;
    BOOL label = [view isKindOfClass:UILabel.class];
    BOOL icon = [view isKindOfClass:UIImageView.class] || [view isKindOfClass:UIButton.class] ||
                [view isKindOfClass:encoreIconClass()];
    if (!label && !icon) return nil;
    for (UIView *host = view; host; host = host.superview) {
        NSString *identifier = host.accessibilityIdentifier;
        if (label && [identifier isEqual:SGRPlayerTitleID]) return SGRThemeForPage(@"player").primary;
        if (icon && SGRPlayerIsTransport(identifier) && inPlayer(host)) return transportInk(identifier);
        if (icon && SGRLibraryHeaderAction(identifier)) return SGRThemeForPage(@"library").primary;
        if ([identifier hasPrefix:@"SearchBarSearch"]) return label ? nil : palette.primary;
        if (icon && ([identifier isEqual:@"Components.UI.AutocompleteRowSearch"] ||
                     [identifier isEqual:@"Components.UI.RecentItemRowSearch"])) return palette.primary;
        if ([identifier hasSuffix:@"RowSearch"]) break;
    }
    return nil;
}

static void attach(UIView *view) {
    if (!view.window) return;
    SGRThemePaint *old = [bindings objectForKey:view];
    if ([view.accessibilityIdentifier isEqual:SGRLargeTitleIdentifier]) {
        styleView(view, themeForView(view.superview).primary, nil);
        return;
    }
    if (old || [view isKindOfClass:UIVisualEffectView.class]) return;
    if (([view isKindOfClass:glyphClass()] || [view isKindOfClass:UIButton.class]) &&
        objc_getAssociatedObject(view, SGRPlayerGlyphKey())) {
        styleView(view, SGRThemeForPage(@"player").primary, nil);
        return;
    }
    if ([view isKindOfClass:karaokeClass()]) {
        // The lyrics and both tools leave the shared stage together when the Queue replaces them.
        SGRThemePalette *player = SGRThemeForPage(@"player");
        if (player.style == UIUserInterfaceStyleLight && playerLyricsPanel(view))
            bindView(view, player, NO, nil, player.canvas);
        return;
    }
    if (SGRPlayerIsTransport(view.accessibilityIdentifier)) {
        if (inPlayer(view)) SGRThemePlayerButton(view, transportInk(view.accessibilityIdentifier));
        return;
    }
    refreshPlayerOption(view);
    if ([bindings objectForKey:view]) return;
    if ([view isKindOfClass:UILabel.class] && [view.superview isKindOfClass:UIButton.class] &&
        ((UIButton *)view.superview).titleLabel == view) return;
    NSString *page = rootPage(view);
    BOOL sheet = NO;
    SGRThemePalette *theme = attachedPalette(view, page, &sheet);
    if (sheet) {
        UILabel *label = (id)view;
        if (usesSheetAccent(label.textColor, label.attributedText))
            paintLabel(label, bindSheetLabel(label), label.attributedText);
        return;
    }
    if (!theme) return;
    if (!page && ![bindings objectForKey:view.superview] && !headerPage(view)) {
        attach(view.superview);
        if ([bindings objectForKey:view]) return;
    }
    BOOL list = [view isKindOfClass:UICollectionView.class] || [view isKindOfClass:UITableView.class];
    bindView(view, theme, page != nil, componentInk(view, theme), list || listBackground(view.superview) == view ? theme.canvas : nil);
    if (list) styleView(listBackground(view), nil, theme.canvas);
}

void SGRThemeViewMoved(UIView *view) {
    if (!SGRThemeEnabled() || !NSThread.isMainThread || painting) return;
    painting = YES;
    if (view.window) {
        resumePaint(view);
        refreshLibraryLayers(view);
        attach(view);
    } else {
        SGRThemePaint *old = [bindings objectForKey:view];
        if (!detach(view, old)) {
            refreshLibraryLayers(view);
            if (old) restore(view, old, NO);
        }
    }
    painting = NO;
}

%group SGRThemePaintHooks
%hook _TtC19NowPlaying_ViewImpl37NowPlayingViewContainerViewController
- (UIStatusBarStyle)preferredStatusBarStyle {
    if (SGRThemeForPage(@"player").style == UIUserInterfaceStyleLight) return UIStatusBarStyleDarkContent;
    return %orig;
}
%end
%hook _TtC33Navigation_PageAPIIntegrationImpl35IdentifiedPageHostingViewController
- (UIStatusBarStyle)preferredStatusBarStyle {
    BOOL light = lightPageStatus((UIViewController *)self);
    objc_setAssociatedObject(self, &pageStatusKey, @(light), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (light) return UIStatusBarStyleDarkContent;
    return %orig;
}
%end
%hook UIView
- (void)didMoveToWindow {
    %orig;
    if ([self isKindOfClass:UILabel.class] && SGRLookNow()) return;
    SGRThemeViewMoved(self);
}
- (void)setBackgroundColor:(UIColor *)color {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = [bindings objectForKey:self];
        if (paint) {
            captureBackground(paint, color);
            paint.layerFill = nil;
            color = background(paint);
        }
    }
    %orig(color);
}
- (void)setTintColor:(UIColor *)color {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = [bindings objectForKey:self];
        if (paint && (paint.tint || [self isKindOfClass:UIImageView.class] || [self isKindOfClass:UIControl.class] || source(color) != color)) {
            paint.tint = color;
            color = iconInk(color, paint, NO);
        }
    }
    %orig(color);
}
%end
%hook UIControl
- (void)setSelected:(BOOL)selected {
    %orig;
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) refreshPlayerOption(self);
}
%end
%hook SPTEncoreIconView
- (void)setForegroundColor:(UIColor *)color {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = [bindings objectForKey:self];
        if (paint) {
            paint.encore = color;
            color = iconInk(color, paint, YES);
        }
    }
    %orig(color);
}
- (void)setActiveForegroundColor:(UIColor *)color {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = [bindings objectForKey:self];
        if (paint) {
            paint.activeEncore = color;
            color = iconInk(color, paint, YES);
        }
    }
    %orig(color);
}
%end
%hook UITextView
- (void)setTextColor:(UIColor *)color {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = [bindings objectForKey:self];
        if (paint.query) {
            painting = YES;
            paint.text = source(color);
            paint.attributed = paint.shown = nil;
            %orig(paint.palette.primary);
            painting = NO;
            return;
        }
    }
    %orig(color);
}
- (void)setAttributedText:(NSAttributedString *)text {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = [bindings objectForKey:self];
        if (paint.query) {
            painting = YES;
            paint.attributed = text;
            %orig(queryInk(text, paint.palette.primary));
            self.typingAttributes = queryTyping(self.typingAttributes, paint.palette.primary);
            paint.shown = self.attributedText;
            painting = NO;
            return;
        }
    }
    %orig(text);
}
- (void)setTypingAttributes:(NSDictionary<NSAttributedStringKey, id> *)attributes {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = [bindings objectForKey:self];
        if (paint.query) {
            painting = YES;
            paint.typing = attributes;
            %orig(queryTyping(attributes, paint.palette.primary));
            painting = NO;
            return;
        }
    }
    %orig(attributes);
}
%end
%hook UITextField
- (void)setTextColor:(UIColor *)color {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = [bindings objectForKey:self];
        if (paint.query) {
            paint.text = source(color);
            color = paint.palette.primary;
        }
    }
    %orig(color);
}
- (void)setAttributedText:(NSAttributedString *)text {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = [bindings objectForKey:self];
        if (paint.query) {
            painting = YES;
            paint.attributed = text;
            %orig(queryInk(text, paint.palette.primary));
            paint.shown = self.attributedText;
            painting = NO;
            return;
        }
    }
    %orig(text);
}
- (void)setAttributedPlaceholder:(NSAttributedString *)text {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = [bindings objectForKey:self];
        if (paint.query) {
            paint.placeholder = text;
            text = queryInk(text, paint.palette.secondary);
        }
    }
    %orig(text);
}
%end
%hook UILabel
- (void)setTextColor:(UIColor *)color {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = labelPaint(self, color, nil);
        if (paint) {
            paint.text = source(color);
            color = ink(paint.text, paint);
            paint.attributed = paint.shown = nil;
        }
    }
    %orig(color);
}
- (void)setAttributedText:(NSAttributedString *)text {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = labelPaint(self, nil, text);
        if (paint) {
            painting = YES;
            UIColor *color = ink(paint.text, paint) ?: paint.palette.primary;
            if (![self.textColor isEqual:color]) self.textColor = color;
            paint.attributed = text;
            %orig(themedString(text, paint, color));
            paint.shown = self.attributedText;
            painting = NO;
            return;
        }
    }
    %orig(text);
}
%end
%hook UIImageView
- (void)didMoveToWindow {
    %orig;
    if (!SGRThemeEnabled() || painting || !NSThread.isMainThread) return;
    // UIImageView can bypass UIView's window callback, including on a retained transport glyph.
    if (self.window && ![bindings objectForKey:self].detached && !objc_getAssociatedObject(self, SGRPlayerGlyphKey()) &&
        !SGRLibraryHeaderAction(self.superview.accessibilityIdentifier)) return;
    SGRThemeViewMoved(self);
}
- (void)setImage:(UIImage *)image {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = [bindings objectForKey:self];
        if (paint.foreground && image != self.image) {
            UIImage *icon = templateIcon(image);
            paint.image = icon != image ? image : nil;
            image = icon;
        }
    }
    %orig(image);
}
%end
%hook UIButton
- (void)setImage:(UIImage *)image forState:(UIControlState)state {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = [bindings objectForKey:self];
        if (paint.foreground && !paint.configuration && image != [self imageForState:state])
            image = buttonIcon(image, paint, state);
    }
    %orig(image, state);
}
- (void)setTitleColor:(UIColor *)color forState:(UIControlState)state {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = [bindings objectForKey:self];
        if (paint && !paint.configuration) {
            paint.colors[@(state)] = color ?: NSNull.null;
            color = ink(source(color), paint);
        }
    }
    %orig(color, state);
}
- (void)setAttributedTitle:(NSAttributedString *)title forState:(UIControlState)state {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = [bindings objectForKey:self];
        if (paint && !paint.configuration) {
            paint.titles[@(state)] = title ?: NSNull.null;
            title = themedString(title, paint, paint.foreground ?: [self titleColorForState:state] ?: paint.palette.primary);
        }
    }
    %orig(title, state);
}
- (void)setConfiguration:(UIButtonConfiguration *)configuration {
    if (SGRThemeEnabled() && NSThread.isMainThread && !painting) {
        SGRThemePaint *paint = [bindings objectForKey:self];
        if (paint) {
            UIButtonConfiguration *original = paint.configuration;
            if (original && configuration) {
                // Callers edit the displayed configuration in place. Keep only their changes, not our ink.
                UIButtonConfiguration *shown = self.configuration;
                configuration = configuration.copy;
                if (configuration.baseForegroundColor == shown.baseForegroundColor)
                    configuration.baseForegroundColor = original.baseForegroundColor;
                if (configuration.baseBackgroundColor == shown.baseBackgroundColor)
                    configuration.baseBackgroundColor = original.baseBackgroundColor;
                if (paint.preview && !original.baseBackgroundColor) {
                    UIBackgroundConfiguration *background = configuration.background;
                    if (background.backgroundColor == shown.background.backgroundColor) {
                        background.backgroundColor = original.background.backgroundColor;
                        configuration.background = background;
                    }
                }
                if ([configuration.attributedTitle isEqual:shown.attributedTitle])
                    configuration.attributedTitle = original.attributedTitle;
                if ([configuration.attributedSubtitle isEqual:shown.attributedSubtitle])
                    configuration.attributedSubtitle = original.attributedSubtitle;
                if (paint.foreground && original.image) {
                    if (configuration.image == shown.image) configuration.image = original.image;
                    if (configuration.imageColorTransformer == shown.imageColorTransformer)
                        configuration.imageColorTransformer = original.imageColorTransformer;
                }
            }
            paint.configuration = configuration;
            configuration = buttonLook(configuration, paint);
        }
    }
    %orig(configuration);
}
%end
%end

static void apply(void) {
    if (applying || painting) {
        if (!pending) {
            pending = YES;
            dispatch_async(dispatch_get_main_queue(), ^{ pending = NO; apply(); });
        }
        return;
    }
    BOOL stock = [preset[@"id"] isEqual:SGRThemeDark];
    if (stock && !SGRThemeEnabled()) return;
    applying = YES;
    painting = YES;
    [NSNotificationCenter.defaultCenter postNotificationName:SGBackgroundThemeWillChange object:nil];
    for (UIView *view in bindings.keyEnumerator.allObjects) {
        SGRThemePaint *paint = [bindings objectForKey:view];
        if (paint.detached) refreshLibraryLayers(view);
        restore(view, paint, !stock);
    }
    SGRSetTokenTheme(nil);
    darkPanel = nil;
    NSMutableDictionary *next = stock ? nil : [NSMutableDictionary dictionary];
    if (next) {
        BOOL increased = SGRIncreaseContrast();
        next[@""] = SGRThemeResolve(preset, nil, field, increased);
        for (NSString *page in preset[@"pages"]) next[page] = SGRThemeResolve(preset, page, field, increased);
        if (SGBackgroundEffectiveMode() != SGBackgroundDefault && !next[@"player"])
            next[@"player"] = SGRThemeResolve(preset, @"player", field, increased);
        SGRThemePalette *base = next[@""], *player = next[@"player"];
        if (base.style == UIUserInterfaceStyleLight || player.style == UIUserInterfaceStyleLight) {
            // Native sheet ink must survive its brightest gray card.
            NSDictionary *roles = @{@"card":@0x4E4F52, @"accent":base.requested[@"accent"]};
            darkPanel = SGRThemeResolve(@{@"base":SGRThemeDark, @"roles":roles}, nil, nil, increased);
        }
        NSArray<SGRInkRole> *roles = @[^UIColor *(SGRThemePalette *p) { return p.primary; },
                                       ^UIColor *(SGRThemePalette *p) { return p.secondary; },
                                       ^UIColor *(SGRThemePalette *p) { return p.tertiary; }];
        NSArray *stockInk = @[SGRPrimary(), SGRSecondary(), SGRTertiary()];
        NSArray *sources = @[SGRAccent(), SGRNeutralField(), SGRElevated(UIColor.blackColor), SGRSolidGlassFill(), SGRHairline()];
        for (SGRThemePalette *palette in next.objectEnumerator) {
            for (NSUInteger i = 0; i < roles.count; ++i) {
                id color = (__bridge id)roles[i](palette).CGColor;
                objc_setAssociatedObject(color, &inkRoleKey, roles[i], OBJC_ASSOCIATION_COPY_NONATOMIC);
                objc_setAssociatedObject(color, &sourceKey, stockInk[i], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            NSArray<UIColor *> *colors = @[palette.accent, palette.canvas, palette.card, palette.glass, palette.hairline];
            for (NSUInteger i = 0; i < colors.count; ++i)
                objc_setAssociatedObject((__bridge id)colors[i].CGColor, &sourceKey, sources[i], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
    SGRSetTokenTheme(next);
    SGRThemePalette *base = SGRThemeForPage(nil);
    SGPageColors = base;
    SGRThemeForView = base ? themeForView : NULL;
    SGRThemeStyle = base ? styleView : NULL;
    SGRBindThemeTrackTitle = base ? bindTrackTitle : NULL;
    SGRThemeHeaderCoverageChanged = base ? headerCoverageChanged : NULL;
    SGRSetThemeAccent(base ? @(base.accentRGB) : nil);
    UIWindow *app = SGAppWindow();
    UIWindowScene *scene = app.windowScene;
    if (!scene || scene.activationState != UISceneActivationStateForegroundActive) {
        for (UIScene *candidate in UIApplication.sharedApplication.connectedScenes) {
            if (candidate.activationState == UISceneActivationStateForegroundActive && [candidate isKindOfClass:UIWindowScene.class]) {
                scene = (UIWindowScene *)candidate;
                break;
            }
        }
    }
    NSArray<UIWindow *> *windows = scene.windows;
    if (!windows.count && app) windows = @[app];
    for (UIWindow *window in windows) SGForEachView(window, ^(UIView *view) {
        refreshComponents(view);
        if (SGRIsGlassShape(view)) [view.superview setNeedsLayout];
        else if (base) attach(view);
    });
    SGRRefreshLargeTitles();
    painting = NO;
    for (UIWindow *window in windows) [window.rootViewController setNeedsStatusBarAppearanceUpdate];
    SGRRefreshBackdropInk();
    [NSNotificationCenter.defaultCenter postNotificationName:SGRPlayingTrackInPageColourDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter postNotificationName:SGPageThemeDidChange object:base];
    applying = NO;
}

static void refreshArtwork(BOOL settingsChanged) {
    NSString *identity = nil;
    UIImage *image = [preset[@"base"] isEqual:SGRThemeArtwork] ? SGRCurrentTrackArtwork(&identity) : nil;
    if (image != cover || !(picture == identity || [picture isEqual:identity])) {
        cover = image;
        picture = [identity copy];
        NSUInteger expected = ++generation;
        if (image) [SGRPalette paletteForImage:image request:(SGRPaletteRequest){.mainColor = YES} completion:^(SGRPalette *result) {
            if (expected != generation || SGRCurrentTrackArtwork(NULL) != image) return;
            field = result.fieldColor;
            apply();
        }];
        else field = nil;
        if (image && !settingsChanged) return;
    } else if (!settingsChanged) return;
    apply();
}

@interface SGRThemeFollower : NSObject <SGPlayerStateObserver>
@end
@implementation SGRThemeFollower
- (void)playerStateDidChange:(SPTPlayerState *)state { refreshArtwork(NO); }
@end
static SGRThemeFollower *follower;

%ctor {
    if (!SGRedesignedUI()) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        __block BOOL customBackground = SGBackgroundEffectiveMode() != SGBackgroundDefault;
        [center addObserverForName:SGAppBackgroundChanged object:nil queue:nil usingBlock:^(NSNotification *note) {
            BOOL custom = SGBackgroundEffectiveMode() != SGBackgroundDefault;
            if (custom == customBackground) return;
            customBackground = custom;
            if (SGRThemeEnabled()) apply();
        }];
        [center addObserverForName:SGRThemeStored object:nil queue:nil usingBlock:^(NSNotification *note) {
            if (!bindings && (SGCurrentVisualMode() || ![SGRThemeDocument()[@"active"] isEqual:SGRThemeDark])) {
                bindings = [NSMapTable weakToWeakObjectsMapTable];
                %init(SGRThemePaintHooks);
                SGRInstallHomeThemeAppearance();
                [NSNotificationCenter.defaultCenter addObserverForName:SGPageThemeDidChange object:nil queue:nil usingBlock:^(NSNotification *change) {
                    SGRRefreshSearchField();
                }];
                [NSNotificationCenter.defaultCenter addObserverForName:SGRInheritedAccentDidChange object:nil queue:nil usingBlock:^(NSNotification *change) {
                    if (![preset[@"base"] isEqual:SGRThemeArtwork] && !preset[@"roles"][@"accent"]) apply();
                }];
                [NSNotificationCenter.defaultCenter addObserverForName:SGRNowPlayingArtworkDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *change) {
                    if (follower) refreshArtwork(NO);
                }];
                for (NSNotificationName name in @[UIAccessibilityDarkerSystemColorsStatusDidChangeNotification,
                                                  UIAccessibilityReduceTransparencyStatusDidChangeNotification])
                    [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *change) { apply(); }];
            }
            preset = modePreset() ?: SGRThemePreset(SGRThemeDocument()[@"active"]);
            if (![preset[@"base"] isEqual:SGRThemeArtwork]) follower = nil;
            else if (!follower) {
                follower = [SGRThemeFollower new];
                SGAddPlayerStateObserver(follower);
            }
            refreshArtwork(YES);
        }];
        if (SGCurrentVisualMode() || [NSUserDefaults.standardUserDefaults objectForKey:SGRKeyTheme])
            [center postNotificationName:SGRThemeStored object:nil];
    });
}
