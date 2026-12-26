#import "SGRSurface.h"
#import "Core/SGPowerMode.h"
#import "Redesigned/Theme/SGRTheme.h"
#import "Core/SGCore.h"
#import <objc/message.h>

static char kPlate, kPane;

@interface SGRSurfacePlate : UIView
@property CGFloat radius;
@property (nonatomic, strong) UIVisualEffectView *themedPane;
@property (nonatomic, strong) SGRThemePalette *palette;
@end
@implementation SGRSurfacePlate
- (instancetype)init {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.layer.zPosition = -1;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(transparencyChanged:)
        name:UIAccessibilityReduceTransparencyStatusDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(transparencyChanged:)
        name:SGOptimizedModeDidChange object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(transparencyChanged:)
        name:SGPageThemeDidChange object:nil];
    return self;
}
- (void)transparencyChanged:(NSNotification *)notification {
    if (NSThread.isMainThread) [self setNeedsLayout];
    else dispatch_async(dispatch_get_main_queue(), ^{ [self setNeedsLayout]; });
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
- (void)layoutSubviews {
    [super layoutSubviews];
    SGRThemePalette *palette = SGRThemeForView ? SGRThemeForView(self) : nil;
    if (palette) {
        if (!self.themedPane) {
            UIView *stock = objc_getAssociatedObject(self, &kPane);
            [stock removeFromSuperview];
            objc_setAssociatedObject(self, &kPane, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            self.themedPane = [UIVisualEffectView new];
            [self addSubview:self.themedPane];
        }
        BOOL solid = UIAccessibilityIsReduceTransparencyEnabled() || SGOptimizedModeActive();
        if (palette != self.palette || solid != (self.themedPane.effect == nil)) {
            self.palette = palette;
            self.superview.overrideUserInterfaceStyle = self.overrideUserInterfaceStyle = palette.style;
            self.backgroundColor = solid ? palette.glass : UIColor.clearColor;
            if (solid && !UIAccessibilityIsReduceTransparencyEnabled()) {
                self.themedPane.effect = nil;
                self.themedPane.contentView.backgroundColor = palette.glass;
            }
            else SGRThemeGlass(self.themedPane, palette);
        }
        self.themedPane.frame = self.bounds;
        return;
    }
    if (self.themedPane) {
        [self.themedPane removeFromSuperview];
        self.themedPane = nil;
        self.palette = nil;
        self.superview.overrideUserInterfaceStyle = self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    }
    UIView *pane = SGGlassFor(self, &kPane);
    if (!CGRectEqualToRect(pane.frame, self.bounds)) pane.frame = self.bounds;
    SGShapeGlass(pane, self.radius, NO);
    BOOL solid = UIAccessibilityIsReduceTransparencyEnabled() || SGOptimizedModeActive();
    pane.hidden = solid;
    self.backgroundColor = solid ? [UIColor colorWithWhite:0.16 alpha:1] : UIColor.clearColor;
}
@end

void SGRSurfaceIn(UIView *card, CGFloat radius) {
    if (!card || CGRectIsEmpty(card.bounds)) return;
    SGRSurfacePlate *plate = objc_getAssociatedObject(card, &kPlate);
    if (!plate) {
        plate = [SGRSurfacePlate new];
        objc_setAssociatedObject(card, &kPlate, plate, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [card insertSubview:plate atIndex:0];
        if ([card isKindOfClass:UIScrollView.class]) {
            UILayoutGuide *viewport = ((UIScrollView *)card).frameLayoutGuide;
            plate.translatesAutoresizingMaskIntoConstraints = NO;
            [NSLayoutConstraint activateConstraints:@[[plate.leadingAnchor constraintEqualToAnchor:viewport.leadingAnchor],
                [plate.trailingAnchor constraintEqualToAnchor:viewport.trailingAnchor],
                [plate.topAnchor constraintEqualToAnchor:viewport.topAnchor], [plate.bottomAnchor constraintEqualToAnchor:viewport.bottomAnchor]]];
        } else {
            plate.frame = card.bounds;
            plate.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        }
    }
    if (plate.radius != radius) { plate.radius = radius; [plate setNeedsLayout]; }
    if (![card.backgroundColor isEqual:UIColor.clearColor]) card.backgroundColor = UIColor.clearColor;
    UIUserInterfaceStyle style = SGRThemeForView ? SGRThemeForView(card).style : UIUserInterfaceStyleDark;
    if (card.overrideUserInterfaceStyle != style) card.overrideUserInterfaceStyle = style;
    if (card.layer.cornerRadius != radius) card.layer.cornerRadius = radius;
    if (![card.layer.cornerCurve isEqual:kCACornerCurveContinuous]) card.layer.cornerCurve = kCACornerCurveContinuous;
    if (!card.clipsToBounds) card.clipsToBounds = YES;
}

void SGRRemoveSurface(UIView *card) {
    UIView *plate = objc_getAssociatedObject(card, &kPlate);
    if (!plate) return;
    [plate removeFromSuperview];
    objc_setAssociatedObject(card, &kPlate, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

void SGRClearSheetBands(UIView *view, CGFloat sheetWidth) {
    if (sheetWidth <= 0 || SGIsGlassSurface(view) || [view isKindOfClass:SGRSurfacePlate.class] || SGKeepsColor(view)) return;
    CGFloat white, alpha;
    if (view.bounds.size.width >= sheetWidth * 0.85 && ![view isKindOfClass:UIControl.class] &&
        [view.backgroundColor getWhite:&white alpha:&alpha] && alpha == 1 && white <= 32.0 / 255.0) {
        view.backgroundColor = UIColor.clearColor;
        view.opaque = NO;
    }
    for (UIView *child in view.subviews) SGRClearSheetBands(child, sheetWidth);
}

UIView *SGRSheetAround(UIView *content) {
    for (UIView *sheet = content; sheet; sheet = sheet.superview) {
        if ([sheet.accessibilityIdentifier isEqual:@"sheet-view"]) return sheet;
    }
    return nil;
}

void SGRSheetSurface(UIViewController *controller) {
    SGRSheetPaneSurface(SGRSheetAround(controller.viewIfLoaded));
}

void SGRSheetPaneSurface(UIView *sheet) {
    if (!sheet) return;
    SGRClearSheetBands(sheet, CGRectGetWidth(sheet.bounds));
    SGRSurfaceIn(sheet, sheet.layer.cornerRadius ?: 28);
    sheet.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
}

@interface SGRInkSample : NSObject
- (instancetype)initWithLeaf:(UIView *)leaf;
- (void)refreshForRedraw:(BOOL)redraw;
@end

static char kInk;

@implementation SGRInkSample {
    __weak UIView *_leaf;
    CALayer *_layer;
    id _contents, _invert;
    CGRect _bounds;
    BOOL _sampling;
}
- (instancetype)initWithLeaf:(UIView *)leaf {
    if (!(self = [super init])) return nil;
    _leaf = leaf;
    _layer = leaf.layer;
    [_layer addObserver:self forKeyPath:@"contents" options:0 context:&kInk];
    return self;
}
- (void)dealloc {
    [_layer removeObserver:self forKeyPath:@"contents" context:&kInk];
}
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context != &kInk) { [super observeValueForKeyPath:path ofObject:object change:change context:context]; return; }
    if (NSThread.isMainThread) [self refreshForRedraw:YES];
    else {
        __weak SGRInkSample *weak = self;
        dispatch_async(dispatch_get_main_queue(), ^{ [weak refreshForRedraw:YES]; });
    }
}
- (void)refreshForRedraw:(BOOL)redraw {
    UIView *view = _leaf;
    if (!view.window || _sampling) return;
    _sampling = YES;
    if (redraw) _contents = nil;
    [self sample:view];
    _sampling = NO;
}
- (void)sample:(UIView *)view {
    NSArray *filters = _layer.filters;
    BOOL ours = _invert && filters.count && [filters indexOfObjectIdenticalTo:_invert] != NSNotFound;
    id contents = _layer.contents;
    if (contents && _contents == contents && CGRectEqualToRect(_bounds, view.bounds) &&
        filters.count == (ours ? 1u : 0u) && ours == (_invert != nil)) return;
    if (ours) {
        NSMutableArray *other = filters.mutableCopy;
        [other removeObjectIdenticalTo:_invert];
        _layer.filters = other.count ? other : nil;
    }
    _contents = nil;
    _invert = nil;
    if (_layer.filters.count) return;
    CGSize size = view.bounds.size;
    if (size.width < 1 || size.height < 1 || size.width > 800 || size.height > 400) return;
    size_t w = ceil(size.width), h = ceil(size.height);
    CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(NULL, w, h, 8, 4*w, rgb, kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(rgb);
    if (!ctx) return;
    [view.layer renderInContext:ctx];
    const UInt8 *p = CGBitmapContextGetData(ctx);
    double r = 0, g = 0, b = 0, a = 0;
    for (size_t i = 0; i < w*h; ++i, p += 4) { r += p[0]; g += p[1]; b += p[2]; a += p[3]; }
    CGContextRelease(ctx);
    if (a < 255) return;
    _contents = contents;
    _bounds = view.bounds;
    double max = MAX(r, MAX(g,b));
    if (max < 0.3*a && max-MIN(r, MIN(g,b)) < 0.1*a && a < 255*w*h) {
        Class filters = NSClassFromString(@"CAFilter");
        SEL make = NSSelectorFromString(@"filterWithType:");
        id filter = [filters respondsToSelector:make] ? ((id(*)(id,SEL,id))objc_msgSend)(filters, make, @"colorInvert") : nil;
        if (filter) {
            _layer.filters = @[filter];
            _invert = _layer.filters.firstObject;
        }
    }
}
@end

void SGRSurfaceForeground(UIView *view) {
    if (SGIsGlassSurface(view) || [view isKindOfClass:SGRSurfacePlate.class]) return;
    SGRThemePalette *theme = SGRThemeForView ? SGRThemeForView(view) : nil;
    if ([view isKindOfClass:UILabel.class]) {
        UILabel *label = (UILabel *)view;
        CGFloat white, alpha;
        if (theme && [label.textColor getWhite:&white alpha:&alpha]) label.textColor = theme.primary;
        else if ([label.textColor getWhite:&white alpha:&alpha] && white < 0.3) label.textColor = [UIColor colorWithWhite:1 alpha:alpha];
    } else if (!theme && ![view isKindOfClass:UIImageView.class] && ![view isKindOfClass:UIControl.class]) {
        if (SGIsLightColor(view.layer.backgroundColor)) view.backgroundColor = UIColor.clearColor;
        if (!view.subviews.count) {
            const char *image = class_getImageName(object_getClass(view));
            if (image && (strstr(image, "/SwiftUI.framework/") || strstr(image, "/SwiftUICore.framework/"))) {
                SGRInkSample *sample = objc_getAssociatedObject(view, &kInk);
                if (!sample) {
                    sample = [[SGRInkSample alloc] initWithLeaf:view];
                    objc_setAssociatedObject(view, &kInk, sample, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                }
                [sample refreshForRedraw:NO];
            }
        }
    }
    for (UIView *child in view.subviews) SGRSurfaceForeground(child);
}
