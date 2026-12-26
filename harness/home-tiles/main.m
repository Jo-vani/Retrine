// Real tile styling, image observation, tint cache, glass and Home preferences (HomeShelves.m); the palette is a test
// double answering one color per strength, and a theme is the Kit's tokens given a palette as Theme/SGRTheme.x gives
// them one. Launched as it is, with -spotifyglass.redesign.glass.tint 3 (Accent), with
// -spotifyglass.redesign.home.shortcutGlass NO, and with -harness.below26 YES (with or without
// -spotifyglass.redesign.legacyglass YES).
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Core/SGLegacyGlass.h"
#import "Redesigned/Home/Home.h"
#import "Redesigned/Home/HomeSizing.h"
#import "Redesigned/Home/HomeArtwork.h"
@class SGRLook;
SGRLook *SGRLookNow(void) { return nil; }
#import "Redesigned/Kit/SGRGlass.h"
#import "Redesigned/Kit/SGRPalette.h"
#import "Redesigned/Theme/SGRTheme.h"
#import "../harness-fail.h"
#import "Shared/AppBackground/SGAppBackgroundStore.h"

static SGBackgroundMode backgroundMode;
SGBackgroundMode SGBackgroundEffectiveMode(void) { return backgroundMode; }
NSNotificationName const SGAppBackgroundChanged = @"SGAppBackgroundChanged";

@interface SGRThemePalette ()
@property (nonatomic) UIUserInterfaceStyle style;
@property (nonatomic, strong) UIColor *canvas, *card, *primary, *secondary, *accent, *hairline;
@end
@implementation SGRThemePalette
@end

CFTimeInterval SGRHomeProbeBegin(void) { return 0; }
void SGRHomeProbeEnd(SGRHomeProbe probe, CFTimeInterval began) {}
UIColor *SGRAccentColor(void) { return nil; }
// Kit/SGRRestyle.m rolls the player's digits, which no tile has.
void SGRRollingDigitsMovedToWindow(UILabel *label) {}
void SGRRollingDigitsTextChanged(UILabel *label, NSAttributedString *before) {}
BOOL SGRRollingDigitsWatched(UILabel *label) { return NO; }
BOOL SGRedesignedUI(void) { return YES; }
BOOL SGRedesignAvailable(void) { return ![NSUserDefaults.standardUserDefaults boolForKey:@"harness.below26"]; }

static UIColor *strongTint(void) { return UIColor.redColor; }
static UIColor *weakTint(void) { return UIColor.blueColor; }

// The tiles only ask for a tint.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wincomplete-implementation"
@implementation SGRPalette
+ (void)tintForImage:(UIImage *)image surface:(UIColor *)surface strong:(BOOL)strong completion:(void (^)(UIColor *))completion {
    completion(strong ? strongTint() : weakTint());
}
@end
#pragma clang diagnostic pop

static void setPreference(NSString *key, NSNumber *on) {
    if (on) [NSUserDefaults.standardUserDefaults setBool:on.boolValue forKey:key];
    else [NSUserDefaults.standardUserDefaults removeObjectForKey:key];
    SGPrefsChanged();
}

// Glass shortcuts: unset, it is what the Home look is, on or off; set, its own whatever the look.
static void checkShortcutGlassPreference(void) {
    setPreference(SGRKeyHomeShortcutGlass, nil);
    setPreference(SGRKeyHomeLook, @NO);
    HARNESS_CHECK(!SGRHomeShortcutGlassStored());
    setPreference(SGRKeyHomeLook, @YES);
    HARNESS_CHECK(SGRHomeShortcutGlassStored());
    setPreference(SGRKeyHomeShortcutGlass, @NO);
    HARNESS_CHECK(!SGRHomeShortcutGlassStored());
    setPreference(SGRKeyHomeLook, @NO);
    setPreference(SGRKeyHomeShortcutGlass, @YES);
    HARNESS_CHECK(SGRHomeShortcutGlassStored());
    // As an existing user has it, neither key written: the launch read is glass, which the tiles below are styled with.
    setPreference(SGRKeyHomeShortcutGlass, nil);
    setPreference(SGRKeyHomeLook, nil);
    HARNESS_CHECK(SGRHomeShortcutGlass());
    NSLog(@"[harness] PASS Glass shortcuts follows the Home look until set");
}

static UIColor *tintFor(UIImage *image, BOOL strong) {
    __block UIColor *answer;
    SGRHomeTintForCover(image, strong, ^(UIColor *color) { answer = color; });
    return answer;
}

// One cover asked for at both strengths: Top picks' strong tint is not the shortcuts' weak one cached first, nor the
// other way round.
static UIImage *greenCover(void);
static void checkTintStrengths(void) {
    UIImage *cover = greenCover();
    HARNESS_CHECK([tintFor(cover, NO) isEqual:weakTint()]);
    HARNESS_CHECK([tintFor(cover, YES) isEqual:strongTint()]);
    HARNESS_CHECK([tintFor(cover, NO) isEqual:weakTint()]);
    NSLog(@"[harness] PASS a cover's tint is kept apart per strength");
}

typedef struct {
    UIView *tile, *fill, *row, *square;
    UIImageView *cover;
    UILabel *title;
} Tile;

// A tile as Spotify lays one out (HomeTiles.m's tree): the fill, then the row with the cover's square and the title.
static Tile makeTile(UIView *tile) {
    Tile parts = {.tile = tile};
    tile.accessibilityIdentifier = @"Shortcut.Card.Home";
    parts.fill = [[UIView alloc] initWithFrame:tile.bounds];
    [tile addSubview:parts.fill];
    parts.row = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 181, 48)];
    [tile addSubview:parts.row];
    parts.square = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 48, 48)];
    [parts.row addSubview:parts.square];
    UIView *holder = [[UIView alloc] initWithFrame:parts.square.bounds];
    holder.accessibilityIdentifier = @"Encore.ImageView";
    [parts.square addSubview:holder];
    parts.cover = [[UIImageView alloc] initWithFrame:holder.bounds];
    [holder addSubview:parts.cover];
    parts.title = [[UILabel alloc] initWithFrame:CGRectMake(56, 0, 100, 48)];
    parts.title.accessibilityIdentifier = @"Shortcut.Card.Home.Content.title-internal";
    parts.title.text = @"Shortcut";
    [parts.row addSubview:parts.title];
    return parts;
}

static void checkReuse(BOOL measured) {
    Tile parts = makeTile([[UIView alloc] initWithFrame:CGRectMake(0, 0, measured ? 181 : 0, 48)]);
    UIView *tile = parts.tile, *fill = parts.fill, *square = parts.square;
    UILabel *title = parts.title;

    SGRHomeStyleTile(tile);
    if (measured) HARNESS_CHECK(!CGAffineTransformIsIdentity(square.transform));
    tile.accessibilityIdentifier = @"Components.UI.HomeCard";
    SGRHomeUnstyleTile(tile);
    tile.bounds = CGRectMake(0, 0, 181, 48);
    fill.frame = tile.bounds;
    parts.cover.image = [UIImage systemImageNamed:@"music.note"];
    HARNESS_CHECK(tile.subviews.count == 2);
    HARNESS_CHECK(CGAffineTransformIsIdentity(square.transform));
    HARNESS_CHECK(CGAffineTransformIsIdentity(title.transform));
    HARNESS_CHECK(title.alpha == 1);
    NSLog(@"[harness] PASS image update leaves %@ reused card unstyled", measured ? @"measured" : @"not-yet-measured");

    tile.accessibilityIdentifier = @"Shortcut.Card.Home";
    SGRHomeStyleTile(tile);
    HARNESS_CHECK(!CGAffineTransformIsIdentity(square.transform));
    NSLog(@"[harness] PASS reused card can become a shortcut again");
}

// The view the styling put between Spotify's fill and its row.
static UIView *surfaceOf(Tile parts) {
    NSArray<UIView *> *subviews = parts.tile.subviews;
    NSUInteger fill = [subviews indexOfObject:parts.fill], row = [subviews indexOfObject:parts.row];
    HARNESS_CHECK(fill != NSNotFound && row == fill + 2);
    return subviews[fill + 1];
}

static UIColor *colorIn(UIColor *color, UITraitCollection *traits) {
    return [color resolvedColorWithTraitCollection:traits];
}

// Which glass the tile should wear in this launch: none with the shortcuts' glass off or before iOS 26 without Legacy
// glass, the Legacy pane when it is chosen and can draw, else the system's.
typedef NS_ENUM(NSInteger, Expected) { ExpectedNone, ExpectedSystem, ExpectedLegacy };

static Expected expectedGlass(void) {
    if (!SGRHomeShortcutGlass()) return ExpectedNone;
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    if (![defaults boolForKey:@"harness.below26"]) return UIAccessibilityIsReduceTransparencyEnabled() ? ExpectedNone : ExpectedSystem;
    return [defaults boolForKey:SGKeyLegacyGlass] && SGLegacyGlassAvailable() ? ExpectedLegacy : ExpectedNone;
}

static UIImage *greenCover(void) {
    UIGraphicsImageRendererFormat *format = UIGraphicsImageRendererFormat.defaultFormat;
    format.scale = 1;
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(8, 8) format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [UIColor.greenColor setFill];
        [context fillRect:CGRectMake(0, 0, 8, 8)];
    }];
}

static uint8_t artworkAlpha(UIView *square, CGFloat point) {
    uint8_t pixel[4] = {};
    CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(pixel, 1, 1, 8, 4, rgb, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGContextTranslateCTM(context, -point, -point);
    [square.layer renderInContext:context];
    CGContextRelease(context);
    CGColorSpaceRelease(rgb);
    return pixel[3];
}

static void checkArtworkReuse(void) {
    Tile parts = makeTile([[UIView alloc] initWithFrame:CGRectMake(0, 0, 181, 48)]);
    UIView *square = parts.square;
    UIColor *backing = [UIColor.blackColor colorWithAlphaComponent:0.9];
    square.backgroundColor = backing;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1;
    UIImage *portrait = [[[UIGraphicsImageRenderer alloc] initWithSize:square.bounds.size format:format]
        imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [[UIBezierPath bezierPathWithOvalInRect:square.bounds] fill];
        }];
    parts.tile.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    SGRHomeStyleTile(parts.tile);
    parts.cover.image = portrait;
    HARNESS_CHECK(artworkAlpha(square, 6) == 0 && artworkAlpha(square, 24) == 255);
    parts.tile.overrideUserInterfaceStyle = UIUserInterfaceStyleLight;
    square.backgroundColor = backing;
    SGRHomeStyleTile(parts.tile);
    HARNESS_CHECK(artworkAlpha(square, 6) == 0);
    parts.cover.image = nil;
    HARNESS_CHECK([square.backgroundColor isEqual:backing]);
    parts.cover.image = greenCover();
    HARNESS_CHECK(artworkAlpha(square, 6) == 255 && square.clipsToBounds);
    HARNESS_CHECK(CGRectEqualToRect(square.frame, CGRectMake(5, 5, 38, 38)));
    HARNESS_CHECK(fabs(square.layer.cornerRadius * square.transform.a - (SGRHomeShortcutGlass() ? 6 : 4)) < 0.01);
    parts.cover.image = portrait;
    HARNESS_CHECK(artworkAlpha(square, 6) == 0);
    SGRHomeUnstyleTile(parts.tile);
    HARNESS_CHECK([square.backgroundColor isEqual:backing]);
    NSLog(@"[harness] PASS transparent artist corners, square cover reuse and backing restoration");
}

static Tile styledButtonTile(UIView *host) {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.frame = CGRectMake(16, 120, 181, 48);
    [host addSubview:button];
    Tile parts = makeTile(button);
    parts.cover.image = greenCover();
    SGRHomeStyleTile(button);
    return parts;
}

// The tile's edge is the glass's own light, never a drawn outline: the surface carries the cover's tint under the
// listener's glass in the tile's bounds, behind Spotify's row, and the glass leaves with the surface when Spotify
// reuses the button for a shelf card.
static void checkGlass(UIView *host) {
    Tile parts = styledButtonTile(host);
    UIView *button = parts.tile;
    SGRHomeStyleTile(button);
    UIView *surface = surfaceOf(parts);

    BOOL glass = SGRHomeShortcutGlass();
    UIColor *tint = glass ? [strongTint() colorWithAlphaComponent:0.72] : weakTint();
    HARNESS_CHECK([colorIn(surface.backgroundColor, button.traitCollection) isEqual:tint]);
    backgroundMode = SGBackgroundSolid;
    [NSNotificationCenter.defaultCenter postNotificationName:SGAppBackgroundChanged object:nil];
    CGFloat opacity = CGColorGetAlpha(surface.backgroundColor.CGColor);
    HARNESS_CHECK(opacity > 0 && opacity < 0.5);
    parts.cover.image = greenCover();
    HARNESS_CHECK(CGColorGetAlpha(surface.backgroundColor.CGColor) < 0.5);
    backgroundMode = SGBackgroundDefault;
    [NSNotificationCenter.defaultCenter postNotificationName:SGAppBackgroundChanged object:nil];
    HARNESS_CHECK([colorIn(surface.backgroundColor, button.traitCollection) isEqual:tint]);
    for (CALayer *layer in surface.layer.sublayers) HARNESS_CHECK(layer.borderWidth == 0);
    HARNESS_CHECK(surface.layer.borderWidth == 0);

    Expected expected = expectedGlass();
    if (expected == ExpectedNone) {
        HARNESS_CHECK(surface.subviews.count == 0);
        NSLog(@"[harness] PASS a tile without glass is its tinted surface, no outline");
    } else {
        HARNESS_CHECK(surface.subviews.count == 1);
        UIView *pane = surface.subviews.firstObject;
        if (expected == ExpectedLegacy) {
            HARNESS_CHECK([pane isKindOfClass:SGLegacyGlassView.class]);
        } else if (@available(iOS 26.0, *)) {
            HARNESS_CHECK([pane isKindOfClass:UIVisualEffectView.class]);
            HARNESS_CHECK([((UIVisualEffectView *)pane).effect isKindOfClass:UIGlassEffect.class]);
        } else {
            HARNESS_FAIL(@"system glass expected before iOS 26");
        }
        HARNESS_CHECK(CGRectEqualToRect([pane convertRect:pane.bounds toView:button], button.bounds));
        HARNESS_CHECK(!pane.hidden && !pane.userInteractionEnabled);
        HARNESS_CHECK(pane.overrideUserInterfaceStyle == UIUserInterfaceStyleDark);

        // Reused for a shelf card, the button keeps none of it; back as a tile, it has one glass again.
        button.accessibilityIdentifier = @"Components.UI.HomeCard";
        SGRHomeUnstyleTile(button);
        HARNESS_CHECK(!pane.superview && !surface.superview);
        HARNESS_CHECK(button.subviews.count == 2);
        button.accessibilityIdentifier = @"Shortcut.Card.Home";
        SGRHomeStyleTile(button);
        UIView *again = surfaceOf(parts);
        HARNESS_CHECK(again.subviews.count == 1 && again.subviews.firstObject != pane);
        NSLog(@"[harness] PASS a tile wears the %@ glass over its tint, and gives it up on reuse",
              expected == ExpectedLegacy ? @"Legacy" : @"system");
    }
    [button removeFromSuperview];
}

static SGRThemePalette *themeWithAccent(UIColor *accent) {
    SGRThemePalette *palette = [SGRThemePalette new];
    palette.style = UIUserInterfaceStyleDark;
    palette.accent = accent;
    return palette;
}

static void applyTheme(SGRThemePalette *palette) {
    SGRSetTokenTheme(palette ? @{@"": palette} : nil);
    [NSNotificationCenter.defaultCenter postNotificationName:SGPageThemeDidChange object:palette];
}

static UIColor *glassTint(Tile parts) API_AVAILABLE(ios(26.0)) {
    UIVisualEffectView *pane = (UIVisualEffectView *)surfaceOf(parts).subviews.firstObject;
    HARNESS_CHECK([pane.effect isKindOfClass:UIGlassEffect.class]);
    return ((UIGlassEffect *)pane.effect).tintColor;
}

static BOOL sameColor(UIColor *a, UIColor *b) {
    return a == b || [a isEqual:b];
}

// A tile that stands through a change of theme, off screen in Spotify's reuse pool, wears the glass a tile made after
// the change does: under the Accent glass tint, the new theme's accent, then the stock one once no theme is on.
static void checkThemeAccent(UIView *host) {
    if (expectedGlass() != ExpectedSystem) return;
    if (@available(iOS 26.0, *)) {
        BOOL accent = SGRStoredGlassTint() == SGRGlassTintAccent;
        applyTheme(themeWithAccent(UIColor.orangeColor));
        Tile kept = styledButtonTile(host);
        [kept.tile removeFromSuperview];
        UIColor *before = glassTint(kept);
        for (id next in @[themeWithAccent(UIColor.purpleColor), NSNull.null]) {
            applyTheme(next == NSNull.null ? nil : next);
            Tile made = styledButtonTile(host);
            UIColor *now = glassTint(made);
            HARNESS_CHECK(sameColor(glassTint(kept), now));
            if (accent) HARNESS_CHECK(!sameColor(now, before));
            before = now;
            [made.tile removeFromSuperview];
        }
        NSLog(@"[harness] PASS a standing tile's glass follows the theme's accent like a new one%@", accent ? @" (Accent tint)" : @"");
    }
}

static UIImage *storedCover;
@interface SGStoredField : NSObject
@end
@implementation SGStoredField
+ (id)field:(NSString *)name on:(id)object ofClass:(Class)expected {
    return [name isEqual:@"image"] && expected == UIImage.class ? storedCover : nil;
}
@end

static void checkPoster(void) {
    Tile parts = makeTile([[UIView alloc] initWithFrame:CGRectMake(0, 0, 82, 104)]);
    UIImage *square = greenCover();
    parts.cover.image = greenCover();
    storedCover = square;
    HARNESS_CHECK(SGRHomeSquareCover(parts.cover) == square);
    SGRHomeStyleTile(parts.tile);
    UIImageView *poster = (id)SGFirstView(parts.tile, ^BOOL(UIView *v) {
        return [v isKindOfClass:UIImageView.class] && ((UIImageView *)v).image == square;
    });
    HARNESS_CHECK(poster && poster.frame.size.width == poster.frame.size.height && parts.title.alpha == 0);
    parts.cover.accessibilityIdentifier = @"SGR.DJArtwork.custom";
    HARNESS_CHECK(SGRHomeSquareCover(parts.cover) == parts.cover.image);
    parts.cover.accessibilityIdentifier = nil;
    parts.cover.image = nil;
    HARNESS_CHECK(!SGRHomeSquareCover(parts.cover) && !poster.image);
    SGRHomeUnstyleTile(parts.tile);
    HARNESS_CHECK(parts.title.alpha == 1 && !poster.superview && parts.square.alpha == 1);
}

@interface HomeTilesController : UIViewController
@end
@implementation HomeTilesController
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if ([NSUserDefaults.standardUserDefaults integerForKey:SGRKeyHomeLayout] == 1) {
        checkPoster();
        puts("PASS Home tiles poster");
        exit(0);
    }
    HARNESS_CHECK(SGRStoredLayout() == 0);
    HARNESS_CHECK(SGRHomeCoverWidth(390, 0) == 140 && SGRHomeCoverHeight(390, 0) == 194);
    HARNESS_CHECK(SGRHomeCoverWidth(390, 1) == 257 && SGRHomeCoverHeight(390, 1) == 321);
    HARNESS_CHECK(SGRHomeShelfHeight(320, 305, 194, 202) == 202);
    HARNESS_CHECK(SGRHomeShelfHeight(240, 275.5, 194, 0) == 276);
    // Launched with the shortcuts' glass set off, the preference's own checks would read that launch argument.
    if (![NSUserDefaults.standardUserDefaults objectForKey:SGRKeyHomeShortcutGlass]) checkShortcutGlassPreference();
    checkTintStrengths();
    checkReuse(YES);
    checkReuse(NO);
    checkArtworkReuse();
    checkThemeAccent(self.view);
    checkGlass(self.view);
    puts("PASS Home tiles");
    exit(0);
}
@end

@interface HomeTilesDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation HomeTilesDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.traitOverrides.displayScale = 1;
    self.window.rootViewController = [HomeTilesController new];
    [self.window makeKeyAndVisible];
    return YES;
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HomeTilesDelegate.class));
    }
}
