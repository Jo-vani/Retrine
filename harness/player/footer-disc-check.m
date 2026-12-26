// The player footer's disc of the control that is on (PlayerFooter.x, issue #83), the real PlayerFooter.x on Mac Catalyst:
//  - the disc is masked (disc.layer.mask), nothing is drawn with a compositing filter, and the button is no group of
//    its own: cut live with destOut the hole took the backdrop out with it and stood black;
//  - drawn over a blue and a gray backdrop, the glyph's hole shows the backdrop, never black;
//  - pressed, the hole fills back in to 0.4 of the disc, through a new reading of the backdrop too, and is clear again
//    on release;
//  - under Increase Contrast the disc is whole with the glyph black on it, and the hole comes back without it;
//  - off, the disc is gone and the glyph is in the rest ink;
//  - Spotify's Encore glyph (Music app icons off) cuts the same hole, a new icon in the same view a new hole, a press
//    through a new reading the same 0.4, the switch between the two glyphs the other's hole, and an unsized one none.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Headers/SPTEncoreIconView.h"
#import "Redesigned/Kit/SGRPress.h"
#import "Redesigned/Player/Player.h"
#import "Redesigned/Player/PlayerQueue.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Navigation/Links.h"
#import "../harness-fail.h"
#import "../tabbar/touch.h"

#pragma mark - what the footer reaches outside the file

static BOOL sg_contrast, sg_lyricsOpen, sg_musicIcons = YES;
static BOOL sg_litDevice = YES, sg_quoteAvailable = YES, sg_deviceSymbols = YES;
static BOOL sg_lyricsAvailable = YES;
static NSURL *openedURI;
BOOL SGOpenSpotifyURI(NSURL *uri) { openedURI = uri; return YES; }
#ifndef SGR_PLAYER_ACCENT_CHECK
@implementation SPTPlayerTrack
@end
@implementation SPTPlayerState
@end
static SPTPlayerState *footerState;
SPTPlayerState *SGPlayerState(void) { return footerState; }
NSString *SGURIString(id uri) { return [uri isKindOfClass:NSURL.class] ? [uri absoluteString] : uri; }
#endif
#ifndef SGR_PLAYER_ACCENT_CHECK
static int checked, failed;
#endif

BOOL UIAccessibilityDarkerSystemColorsEnabled(void) { return sg_contrast; }
BOOL UIAccessibilityIsReduceMotionEnabled(void) { return YES; }

#ifndef SGR_PLAYER_ACCENT_CHECK
BOOL SGRedesignedUI(void) { return YES; }
BOOL SGEnabled(NSString *key) {
    if ([key isEqual:SGRKeyPlayerDeviceSymbols]) return sg_deviceSymbols;
    return [key isEqualToString:SGRKeyPlayerMusicIcons] ? sg_musicIcons : [key isEqual:SGRKeyPlayerLitDevice] && sg_litDevice;
}
static NSNumber *speakerIcon;
BOOL SGFlag(NSString *key, BOOL fallback) {
    return [key isEqual:SGRKeyPlayerDeviceSpeakerIcon] && speakerIcon ? speakerIcon.boolValue : fallback;
}
NSInteger SGInt(NSString *key, NSInteger fallback) { return fallback; }
void SGRequireClasses(NSArray<NSString *> *names) {}
#endif
NSString *SGL(NSString *key, NSString *english) { return english; }
#ifndef SGR_ROUTE_CHECK
id SGRRemoteConnectEntity(void) { return nil; }
BOOL SGRConnectObserve(id *entity) { if (entity) *entity = nil; return NO; }
BOOL SGRConnectIsPlayingRemotely(void) { return NO; }
#endif
NSNotificationName const SGPlayerPlaybackLocationDidChangeNotification = @"fixture.playbackLocation";

// The backdrop's reading: none, so the inks are the plain whites they are with no reading.
NSNotificationName const SGRBackdropInkDidChangeNotification = @"spotifyglass.redesign.backdropInkDidChange";
UIColor *SGRInkPlainColor(UIView *view, CGFloat floorAlpha, CGFloat add) { return [UIColor colorWithWhite:1 alpha:floorAlpha]; }

void SGRPlayerMotionLyricsChanged(void) {}
void SGRPlayerSkinUpdate(void) {}
void SGRPlayerLandscapeLinesChanged(void) {}
#ifndef SGR_PLAYER_ACCENT_CHECK
UIColor *SGRPlayerLitColor(void) { return SGRAccent(); }
#endif
void SGRPlayerVisualiserUpdate(void) {}
void SGRShownTitleRestyle(void) {}
BOOL SGRPlayerLyricsAvailable(void) { return sg_lyricsAvailable; }
BOOL SGRPlayerLyricsOpen(void) { return sg_lyricsOpen; }
BOOL SGRPlayerIsTransitioning(void) { return YES; }
static BOOL queuePage, queueSide, twoColumns;
static SGRPlayerQueueStyleKind queueStyle;
BOOL SGRPlayerQueueShown(void) { return queuePage || queueSide; }
void SGRPlayerToggleLyrics(void) { sg_lyricsOpen = !sg_lyricsOpen; }
UIMenu *SGRPlayerLyricsHoldMenu(UIView *glyph) { return [UIMenu menuWithChildren:@[]]; }
void SGRPlayerWatchLook(UIView *host) {}
// The row's other parts.
#ifndef SGR_PLAYER_ACCENT_CHECK
UIColor *SGRAccentColor(void) { return nil; }
UIView *SGFirstView(UIView *view, BOOL (^match)(UIView *)) {
    if (!view || match(view)) return view;
    for (UIView *child in view.subviews) {
        UIView *found = SGFirstView(child, match);
        if (found) return found;
    }
    return nil;
}
void SGForEachView(UIView *view, void (^fn)(UIView *)) {
    SGFirstView(view, ^BOOL(UIView *child) { fn(child); return NO; });
}
BOOL SGIsRow(UIView *view) { return [view isKindOfClass:UIStackView.class]; }
UIView *SGFindRemembered(UIView *root, const void *key, BOOL (^match)(UIView *view)) { return SGFirstView(root, match); }
BOOL SGLogFirst(NSMutableSet<NSString *> *__strong *logged, NSString *key) { return NO; }
#endif
#if defined(SGR_PLAYER_ACCENT_CHECK) || defined(SGR_ROUTE_CHECK)
void SGRPressGlyph(UIView *control, UIView *glyph, UIView *platterHost, CGFloat diameter, SGRPressOptions options) {}
#else
UIScrollView *SGRHeroVeilScrollAbove(UIView *view) { return nil; }
#endif
void SGRVanish(UIView *view) { view.alpha = 0; view.userInteractionEnabled = NO; view.accessibilityElementsHidden = YES; }
#if !defined(SGR_PLAYER_ACCENT_CHECK) && !defined(SGR_ROUTE_CHECK)
BOOL SGClassNamed(Class cls, NSString *marker) { return [NSStringFromClass(cls) containsString:marker]; }
BOOL SGRObserveImage(UIImageView *view, void (^changed)(UIImageView *view)) { return NO; }
#endif
UIView *SGRFindByIdentifier(UIView *root, NSString *identifier, const void *cacheKey) {
    return SGFirstView(root, ^BOOL(UIView *view) { return [view.accessibilityIdentifier isEqual:identifier]; });
}
void SGRPlayerStackWithoutVolume(UIView *player, BOOL without) {}
CGFloat SGRPlayerLiveRowBottomIn(UIView *view) { return -CGFLOAT_MAX; }
CGFloat SGRPlayerPlayingSlotY(UIView *player) { return CGRectGetMidY(player.bounds); }
BOOL SGRPlayerTwoColumns(void) { return twoColumns; }
void SGRPlayerToggleQueueSide(void) { queueSide = !queueSide; }
SGRPlayerQueueStyleKind SGRPlayerQueueStyle(void) { return queueStyle; }
void SGRPlayerToggleQueuePage(void) { queuePage = !queuePage; }
BOOL SGRPlayerVolumeOn(void) { return NO; }
BOOL SGRPlayerPlaceVolume(UIView *stack, UIView *controls, UIView *row, CGFloat margin, BOOL rhythm) { return NO; }
#ifndef SGR_PLAYER_ACCENT_CHECK
void SGRPlayerPaintCover(UIView *stack) {}
BOOL SGRPlayerAccentLike(UIColor *color) { return [color isEqual:UIColor.greenColor]; }
UIImage *SGRAccentTintedImage(UIImage *image, UIColor *override) { return image; }
SGRAccentToken *SGRAccentImageSource(UIImage *image) { return nil; }
#ifndef SGR_ROUTE_CHECK
UIColor *SGRPlayerImageInk(UIImage *image) { return nil; }
#endif
#endif
void SGRPlayerShowQueue(UIView *from, BOOL fromBar) {}

#pragma mark - Spotify's glyph view, a stand-in

// Draws a filled shape in its foreground color, as Spotify's draws its icon: a tall bar for the active quote, a wide one
// for any other icon, switched in place by -harnessSetIcon:.
@interface SPTEncoreIcon : NSObject
@end
@implementation SPTEncoreIcon
+ (id)quote { return @"quote"; }
+ (id)quoteActive { return sg_quoteAvailable ? @"quoteActive" : nil; }
+ (id)queue { return @"queue"; }
@end

// How many times the footer drew a picture of Spotify's glyph (glyphShape renders its layer).
static int sg_encoreRenders;
@interface HarnessEncoreLayer : CALayer
@end
@implementation HarnessEncoreLayer
- (void)renderInContext:(CGContextRef)context {
    sg_encoreRenders++;
    [super renderInContext:context];
}
@end

@implementation SPTEncoreIconView {
    CAShapeLayer *_shape;
    NSString *_icon;
    BOOL _active;
}
+ (Class)layerClass {
    return HarnessEncoreLayer.class;
}
- (instancetype)initWithIcon:(id)icon {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _shape = [CAShapeLayer layer];
    [self.layer addSublayer:_shape];
    _icon = icon;
    self.foregroundColor = UIColor.whiteColor;
    return self;
}
- (void)harnessSetIcon:(NSString *)icon {
    _icon = icon;
    [self setNeedsLayout];
    [self layoutIfNeeded];
}
- (void)setIcon:(id)icon { [self harnessSetIcon:icon]; }
- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _shape.frame = self.bounds;
    CGRect bounds = self.bounds;
    CGRect bar = [_icon isEqualToString:@"quoteActive"] ? CGRectInset(bounds, 5, 1) : CGRectInset(bounds, 1, 5);
    _shape.path = [UIBezierPath bezierPathWithRect:bar].CGPath;
    [CATransaction commit];
}
- (void)setForegroundColor:(UIColor *)color {
    _foregroundColor = color;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _shape.fillColor = color.CGColor;
    [CATransaction commit];
}
- (void)setIsActive:(BOOL)active { _active = active; }
- (BOOL)isActive { return _active; }
@end

@interface _TtC20NowPlaying_ModesImpl18FooterElementsUnit : UIViewController {
@public
    void *$__lazy_storage_$_sharedByChip;
}
@end
@implementation _TtC20NowPlaying_ModesImpl18FooterElementsUnit
@end

#if !defined(SGR_PLAYER_ACCENT_CHECK) && !defined(SGR_ROUTE_CHECK)
#pragma mark - pixels

static const CGFloat kScale = 2;

typedef struct {
    int width, height;
    uint8_t *bytes;   // RGBA, premultiplied, opaque where it matters
} Pixels;

static Pixels pixelsOf(CGSize size, void (^draw)(CGContextRef context)) {
    Pixels p = {(int)(size.width * kScale), (int)(size.height * kScale), NULL};
    p.bytes = calloc((size_t)p.width * p.height * 4, 1);
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef context = CGBitmapContextCreate(p.bytes, p.width, p.height, 8, p.width * 4, space,
                                                 kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(space);
    CGContextTranslateCTM(context, 0, p.height);
    CGContextScaleCTM(context, kScale, -kScale);
    UIGraphicsPushContext(context);
    draw(context);
    UIGraphicsPopContext();
    CGContextRelease(context);
    return p;
}

static const uint8_t *at(Pixels p, CGPoint point) {
    int x = (int)floor(point.x * kScale), y = (int)floor(point.y * kScale);
    if (x < 0 || y < 0 || x >= p.width || y >= p.height) HARNESS_FAIL(@"pixel %@ outside %dx%d", NSStringFromCGPoint(point), p.width, p.height);
    return p.bytes + ((size_t)y * p.width + x) * 4;
}

// The whole scene as it is drawn: the backdrop, the host and the button over it, the disc's mask included.
static Pixels scene(UIView *root) {
    [root layoutIfNeeded];
    return pixelsOf(root.bounds.size, ^(CGContextRef context) { [root.layer renderInContext:context]; });
}

// Where `drawn` covers in `root`, drawn alone in opaque black: the glyph's shape.
static Pixels shapeOf(UIView *drawn, UIView *root) {
    UIColor *tint = drawn.tintColor;
    CGFloat alpha = drawn.alpha;
    BOOL encore = [drawn isKindOfClass:SPTEncoreIconView.class];
    UIColor *foreground = encore ? ((SPTEncoreIconView *)drawn).foregroundColor : nil;
    if (encore) ((SPTEncoreIconView *)drawn).foregroundColor = UIColor.blackColor;
    else drawn.tintColor = UIColor.blackColor;
    drawn.alpha = 1;
    CGPoint origin = [root convertPoint:drawn.bounds.origin fromView:drawn];
    Pixels p = pixelsOf(root.bounds.size, ^(CGContextRef context) {
        CGContextTranslateCTM(context, origin.x, origin.y);
        [drawn.layer renderInContext:context];
    });
    if (encore) ((SPTEncoreIconView *)drawn).foregroundColor = foreground;
    else drawn.tintColor = tint;
    drawn.alpha = alpha;
    return p;
}

static BOOL covered(Pixels shape, int x, int y) {
    return x >= 0 && y >= 0 && x < shape.width && y < shape.height && shape.bytes[((size_t)y * shape.width + x) * 4 + 3] == 255;
}

// Any of the shape there, its antialiased edge included.
static BOOL touched(Pixels shape, int x, int y) {
    return x >= 0 && y >= 0 && x < shape.width && y < shape.height && shape.bytes[((size_t)y * shape.width + x) * 4 + 3] > 0;
}

// The middle of the hole: of the glyph's pixels, the one deepest inside its shape (every pixel within `depth` of it the
// glyph's too), nearest the glyph's middle; `outside`, when given, must not touch any of them.
static CGPoint holeMiddle(Pixels shape, Pixels *outside, CGPoint middle, int minDepth) {
    CGPoint best = CGPointZero;
    for (int depth = minDepth; depth < 12; depth++) {
        CGFloat bestDistance = CGFLOAT_MAX;
        BOOL found = NO;
        for (int y = 0; y < shape.height; y++) {
            for (int x = 0; x < shape.width; x++) {
                BOOL deep = YES;
                for (int dy = -depth; dy <= depth && deep; dy++)
                    for (int dx = -depth; dx <= depth && deep; dx++) {
                        if (!covered(shape, x + dx, y + dy)) deep = NO;
                        if (outside && touched(*outside, x + dx, y + dy)) deep = NO;
                    }
                if (!deep) continue;
                CGPoint point = CGPointMake((x + 0.5) / kScale, (y + 0.5) / kScale);
                CGFloat distance = hypot(point.x - middle.x, point.y - middle.y);
                if (distance < bestDistance) {
                    bestDistance = distance;
                    best = point;
                    found = YES;
                }
            }
        }
        if (!found) {
            if (depth == minDepth) HARNESS_FAIL(@"the glyph has no inside to sample");
            return best;
        }
    }
    return best;
}

// A point of the disc the glyph does not cover, for the disc's own color.
static CGPoint discPoint(Pixels shape, Pixels *otherShape, UIView *disc, UIView *root) {
    CGPoint middle = [root convertPoint:CGPointMake(CGRectGetMidX(disc.bounds), CGRectGetMidY(disc.bounds)) fromView:disc];
    for (CGFloat r = 10; r < 17; r += 0.5) {
        for (int step = 0; step < 32; step++) {
            CGFloat angle = step * M_PI / 16;
            CGPoint point = CGPointMake(middle.x + r * cos(angle), middle.y + r * sin(angle));
            BOOL clear = YES;
            int x = (int)floor(point.x * kScale), y = (int)floor(point.y * kScale);
            for (int dy = -3; dy <= 3 && clear; dy++)
                for (int dx = -3; dx <= 3 && clear; dx++)
                    clear = !touched(shape, x + dx, y + dy) && !(otherShape && touched(*otherShape, x + dx, y + dy));
            if (clear) return point;
        }
    }
    HARNESS_FAIL(@"no point of the disc clear of the glyph");
}

static void rgbOf(UIColor *color, CGFloat out[3]) {
    CGFloat r, g, b, a;
    [color getRed:&r green:&g blue:&b alpha:&a];
    out[0] = r * 255; out[1] = g * 255; out[2] = b * 255;
}

static NSString *described(const uint8_t *pixel) {
    return [NSString stringWithFormat:@"(%d, %d, %d)", pixel[0], pixel[1], pixel[2]];
}

static BOOL near(const uint8_t *pixel, const CGFloat want[3], CGFloat tolerance) {
    for (int c = 0; c < 3; c++) if (fabs(pixel[c] - want[c]) > tolerance) return NO;
    return YES;
}

static BOOL isBlack(const uint8_t *pixel) {
    return pixel[0] < 8 && pixel[1] < 8 && pixel[2] < 8;
}

// `ink` at `alpha` over `bg`.
static void over(const CGFloat bg[3], CGFloat ink, CGFloat alpha, CGFloat out[3]) {
    for (int c = 0; c < 3; c++) out[c] = (1 - alpha) * bg[c] + alpha * ink;
}

// Pixels of the disc's round, a point in from its edge, the backdrop's color must show at least this much (the glyph's
// shape); none of them black.
static void countDisc(Pixels p, UIView *disc, UIView *root, const CGFloat bg[3], int *black, int *backdrop, int *total) {
    CGPoint middle = [root convertPoint:CGPointMake(CGRectGetMidX(disc.bounds), CGRectGetMidY(disc.bounds)) fromView:disc];
    *black = *backdrop = *total = 0;
    for (int y = 0; y < p.height; y++) {
        for (int x = 0; x < p.width; x++) {
            CGFloat px = (x + 0.5) / kScale, py = (y + 0.5) / kScale;
            if (hypot(px - middle.x, py - middle.y) > disc.bounds.size.width / 2 - 1) continue;
            const uint8_t *pixel = p.bytes + ((size_t)y * p.width + x) * 4;
            (*total)++;
            if (isBlack(pixel)) (*black)++;
            if (near(pixel, bg, 3)) (*backdrop)++;
        }
    }
}

static void check(BOOL ok, NSString *what) {
    checked++;
    if (!ok) failed++;
    printf("%s %s\n", ok ? "PASS" : "FAIL", what.UTF8String);
    fflush(stdout);
}

#pragma mark - the checks

// The scene's pixel at `point` within `tolerance` of `want`.
static void pixelIs(UIView *root, CGPoint point, const CGFloat want[3], CGFloat tolerance, NSString *what) {
    Pixels p = scene(root);
    const uint8_t *pixel = at(p, point);
    check(near(pixel, want, tolerance), [NSString stringWithFormat:@"%@: %@ against (%.0f, %.0f, %.0f)", what, described(pixel), want[0], want[1], want[2]]);
    free(p.bytes);
}


static UIView *discOf(SGRGlyphButton *button) {
    for (UIView *view in button.subviews) {
        if (view != button.glyph && ![view isKindOfClass:SPTEncoreIconView.class] && view.bounds.size.width == 38) return view;
    }
    return nil;
}

static SPTEncoreIconView *encoreOf(SGRGlyphButton *button) {
    for (UIView *view in button.subviews) if ([view isKindOfClass:SPTEncoreIconView.class]) return (SPTEncoreIconView *)view;
    return nil;
}

// A new reading of the backdrop, which the footer takes on the next turn of the main queue (refreshFooterInk).
static void newReading(void) {
    [NSNotificationCenter.defaultCenter postNotificationName:SGRBackdropInkDidChangeNotification object:nil];
    [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
}

static BOOL holeShowsBackdrop(UIView *root, UIView *drawn, UIView *disc, CGPoint hole, UIColor *backdrop, NSString *label) {
    root.backgroundColor = backdrop;
    CGFloat bg[3], discWant[3];
    rgbOf(backdrop, bg);
    over(bg, 255, 0.46, discWant);
    Pixels p = scene(root), shape = shapeOf(drawn, root);
    CGPoint inDisc = discPoint(shape, NULL, disc, root);
    const uint8_t *pixel = at(p, hole), *discPixel = at(p, inDisc);
    int black, shown, total;
    countDisc(p, disc, root, bg, &black, &shown, &total);
    BOOL ok = near(pixel, bg, 3) && !isBlack(pixel);
    check(ok, [NSString stringWithFormat:@"%@: the hole's middle %@ is the backdrop %@, not black", label, described(pixel),
                                         described((uint8_t[3]){(uint8_t)bg[0], (uint8_t)bg[1], (uint8_t)bg[2]})]);
    check(near(discPixel, discWant, 4), [NSString stringWithFormat:@"%@: the disc %@ is the rest ink over the backdrop (%.0f, %.0f, %.0f)",
                                                                   label, described(discPixel), discWant[0], discWant[1], discWant[2]]);
    check(black == 0 && shown > total / 20, [NSString stringWithFormat:@"%@: of the disc's %d pixels %d show the backdrop, %d black",
                                                                       label, total, shown, black]);
    free(p.bytes);
    free(shape.bytes);
    return ok;
}

@interface _TtC23Connect_EntryPointsImpl37ConnectButtonOutputSwitcherViewHolder : UIControl
@end
@implementation _TtC23Connect_EntryPointsImpl37ConnectButtonOutputSwitcherViewHolder
@end

@interface ConnectElement : UIView
@end
@implementation ConnectElement
- (void)layoutSubviews {
    [super layoutSubviews];
    self.subviews.firstObject.center = CGPointMake(80, 22);
}
@end

static void checkConnectLayout(UIWindow *window) {
    UIView *footer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 400, 44)];
    [window.rootViewController.view addSubview:footer];
    UIView *element = [[ConnectElement alloc] initWithFrame:CGRectMake(0, 0, 160, 44)];
    [footer addSubview:element];
    UIView *connect = [_TtC23Connect_EntryPointsImpl37ConnectButtonOutputSwitcherViewHolder new];
    [element addSubview:connect];
    UIImageView *glyph = [[UIImageView alloc] initWithFrame:CGRectMake(0, 12, 20, 20)];
    [connect addSubview:glyph];
    [footer layoutIfNeeded];
    for (NSNumber *width in @[@120, @60, @160]) {
        connect.frame = CGRectMake(0, 0, width.doubleValue, 44);
        [element setNeedsLayout];
        UIView *measured = SGRPlayerConnectGlyphIn(footer, connect);
        HARNESS_CHECK(measured == glyph && [measured convertPoint:CGPointMake(10, 10) toView:footer].x == 90 - width.doubleValue / 2);
        HARNESS_CHECK(footer.layer.needsLayout);
        [footer layoutIfNeeded];
        [connect setNeedsLayout];
        [connect layoutIfNeeded];
        HARNESS_CHECK(!footer.layer.needsLayout);
    }
    [footer removeFromSuperview];
}

static void checkSharedBy(UIWindow *window) {
    _TtC20NowPlaying_ModesImpl18FooterElementsUnit *unit = [_TtC20NowPlaying_ModesImpl18FooterElementsUnit new];
    UIView *host = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 400, 44)];
    unit.view = host;
    [window.rootViewController.view addSubview:host];
    UIControl *connect = [UIControl new];
    connect.accessibilityIdentifier = @"Components.ConnectButtonOutputSwitcher";
    UIImageView *glyph = [[UIImageView alloc] initWithFrame:CGRectMake(30, 12, 20, 20)];
    [connect addSubview:glyph];
    UIView *jam = [[UIView alloc] initWithFrame:CGRectMake(52, 12, 20, 20)];
    [connect addSubview:jam];
    UIView *chip = [UIView new];
    unit->$__lazy_storage_$_sharedByChip = (__bridge void *)chip;
    UIControl *queue = [UIControl new];
    queue.accessibilityIdentifier = @"QueueButtonNowPlaying";
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[connect, [UIView new], chip, [UIView new], queue]];
    row.distribution = UIStackViewDistributionFillEqually;
    row.frame = host.bounds;
    [host addSubview:row];
    chip.hidden = YES;
    [unit viewDidLayoutSubviews];
    UIControl *pill = [[UIControl alloc] initWithFrame:CGRectMake(0, 0, 80, 44)];
    pill.accessibilityIdentifier = @"Components.UI.SharedByChip";
    [chip addSubview:pill];
    chip.hidden = NO;
    [row layoutIfNeeded];
    HARNESS_CHECK(chip.alpha == 0 && !chip.userInteractionEnabled && chip.accessibilityElementsHidden);
    [unit viewDidLayoutSubviews];
    HARNESS_CHECK([host hitTest:CGPointMake(200, 22) withEvent:nil] == connect);
    HARNESS_CHECK(!jam.hidden && jam.alpha == 1 && jam.window == window);
    CGPoint queuePoint = [queue convertPoint:CGPointMake(CGRectGetMidX(queue.bounds), CGRectGetMidY(queue.bounds)) toView:host];
    HARNESS_CHECK([host hitTest:queuePoint withEvent:nil] == queue);
    SGRGlyphButton *lyrics = SGRPlayerLyricsGlyphIn(host);
    HARNESS_CHECK([[host hitTest:lyrics.center withEvent:nil] isDescendantOfView:lyrics]);
    [host removeFromSuperview];
}

@interface QueueElement : UIView @end
@implementation QueueElement @end

@interface _TtC19MainUI_TabBarUIImpl25CompactGestureCoordinator : NSObject <UIGestureRecognizerDelegate> {
    UIPanGestureRecognizer *$__lazy_storage_$_dismissPanGesture;
}
@property(nonatomic) NSUInteger pans, taps;
@end

@implementation _TtC19MainUI_TabBarUIImpl25CompactGestureCoordinator
- (void)attachTo:(UIView *)player list:(UICollectionView *)list {
    UIPanGestureRecognizer *dismiss = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(panned:)];
    $__lazy_storage_$_dismissPanGesture = dismiss;
    dismiss.delegate = self;
    [player addGestureRecognizer:dismiss];
    [dismiss requireGestureRecognizerToFail:list.panGestureRecognizer];
    [list.panGestureRecognizer addTarget:self action:@selector(panned:)];
}
- (void)panned:(UIPanGestureRecognizer *)pan {
    if (pan.state == UIGestureRecognizerStateBegan) self.pans++;
}
- (void)tapped { self.taps++; }
@end

static void footerDrag(UIControl *button, CGPoint start, CGPoint delta, BOOL delivered) {
    UIWindow *window = button.window;
    UITouch *touch = SGHarnessTouchDown(window, start);
    HARNESS_CHECK(touch.view == button);
    if (delivered) {
        NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:2];
        while (!button.tracking && deadline.timeIntervalSinceNow > 0)
            [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:deadline];
    }
    HARNESS_CHECK(button.tracking == delivered);
    CGPoint end = CGPointMake(start.x + delta.x, start.y + delta.y);
    if (!CGPointEqualToPoint(delta, CGPointZero)) {
        SGHarnessTouchMove(touch, CGPointMake(start.x + delta.x / 2, start.y + delta.y / 2));
        SGHarnessTouchMove(touch, end);
    }
    SGHarnessTouchUp(touch, end);
}

static void checkQueueTouches(UIWindow *window) {
    _TtC20NowPlaying_ModesImpl18FooterElementsUnit *unit = [_TtC20NowPlaying_ModesImpl18FooterElementsUnit new];
    UIView *player = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 400, 320)];
    [window.rootViewController.view addSubview:player];
    UICollectionView *list = [[UICollectionView alloc] initWithFrame:player.bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
    list.accessibilityIdentifier = @"scrolling_npv_collection_view_accessibility_identifier";
    list.delaysContentTouches = YES;
    list.alwaysBounceVertical = YES;
    [player addSubview:list];
    _TtC19MainUI_TabBarUIImpl25CompactGestureCoordinator *coordinator = [_TtC19MainUI_TabBarUIImpl25CompactGestureCoordinator new];
    [coordinator attachTo:player list:list];
    UIView *host = [[UIView alloc] initWithFrame:CGRectMake(0, 140, 400, 44)];
    unit.view = host;
    [list addSubview:host];
    [player layoutIfNeeded];
    UIStackView *row = [[UIStackView alloc] initWithFrame:host.bounds];
    [host addSubview:row];
    UIView *holder = [[QueueElement alloc] initWithFrame:CGRectMake(353, 6, 47, 32)];
    [row addSubview:holder];
    UIControl *queue = [[UIControl alloc] initWithFrame:holder.bounds];
    queue.accessibilityIdentifier = @"QueueButtonNowPlaying";
    [queue addTarget:coordinator action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
    [holder addSubview:queue];
    UIView *content = queue;
    for (int depth = 0; depth < 5; depth++) {
        UIView *wrapper = [[UIView alloc] initWithFrame:content.bounds];
        wrapper.userInteractionEnabled = NO;
        [content addSubview:wrapper];
        content = wrapper;
    }
    SPTEncoreIconView *icon = [[SPTEncoreIconView alloc] initWithIcon:@"queue"];
    icon.accessibilityIdentifier = @"Encore.IconView";
    icon.frame = CGRectMake(20.5, 7, 18, 18);
    icon.userInteractionEnabled = NO;
    [content addSubview:icon];
    for (NSNumber *style in @[@(SGRPlayerQueueStyleSpotify), @(SGRPlayerQueueStyleMusic), @(SGRPlayerQueueStyleSpotify)]) {
        queueStyle = style.integerValue;
        [unit viewDidLayoutSubviews];
        [unit viewDidLayoutSubviews];
        UIControl *button = queueStyle == SGRPlayerQueueStyleMusic
            ? (UIControl *)SGRFindByIdentifier(host, @"retrine.player.queue", NULL) : queue;
        CGPoint center = button == queue ? [icon convertPoint:CGPointMake(9, 9) toView:host] : button.center;
        const CGPoint offsets[] = {{0, 0}, {0, -21}, {0, 21}, {-21, 0}, {21, 0}};
        for (size_t i = 0; i < sizeof(offsets) / sizeof(*offsets); i++) {
            CGPoint point = CGPointMake(center.x + offsets[i].x, center.y + offsets[i].y);
            HARNESS_CHECK(button && [host hitTest:point withEvent:nil] == button);
            HARNESS_CHECK([button pointInside:[host convertPoint:point toView:button] withEvent:nil]);
        }
        CGPoint start = [host convertPoint:center toView:window];
        if (button == queue) {
            for (NSNumber *dx in @[@-25, @25]) {
                CGPoint outside = CGPointMake(center.x + dx.doubleValue, center.y + 20);
                HARNESS_CHECK([host hitTest:outside withEvent:nil] != queue);
                HARNESS_CHECK(![queue pointInside:[host convertPoint:outside toView:queue] withEvent:nil]);
            }
            NSUInteger taps = coordinator.taps;
            footerDrag(button, CGPointMake(start.x, start.y + 21), CGPointZero, NO);
            HARNESS_CHECK(coordinator.taps == taps + 1);
            for (NSNumber *delivered in @[@NO, @YES]) {
                for (NSNumber *dy in @[@-15, @15]) {
                    taps = coordinator.taps;
                    footerDrag(button, start, CGPointMake(0, dy.doubleValue), delivered.boolValue);
                    HARNESS_CHECK(coordinator.taps == taps + 1 && !coordinator.pans);
                }
            }
        } else {
            // Catalyst's UIControl has no lift tolerance outside bounds; keep both ends on the button.
            footerDrag(button, CGPointMake(start.x, start.y - 12), CGPointMake(12, 24), NO);
            HARNESS_CHECK(queuePage && !coordinator.pans);
            queuePage = NO;
        }
    }
    NSUInteger taps = coordinator.taps;
    for (NSNumber *delivered in @[@YES, @NO]) {
        NSUInteger pans = coordinator.pans;
        CGPoint start = [icon convertPoint:CGPointMake(9, 9) toView:window];
        footerDrag(queue, start, CGPointMake(0, 52), delivered.boolValue);
        HARNESS_CHECK(coordinator.pans == pans + 1 && coordinator.taps == taps);
    }
    [player removeFromSuperview];
}

static void runChecks(UIWindow *window) {
    checkConnectLayout(window);
    checkSharedBy(window);
    checkQueueTouches(window);
    UIColor *blue = [UIColor colorWithRed:0 green:44 / 255.0 blue:69 / 255.0 alpha:1];
    UIColor *gray = [UIColor colorWithRed:53 / 255.0 green:53 / 255.0 blue:53 / 255.0 alpha:1];
    UIView *root = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 200, 100)];
    root.backgroundColor = blue;
    [window.rootViewController.view addSubview:root];
    UIView *host = [[UIView alloc] initWithFrame:root.bounds];
    [root addSubview:host];

    SGRGlyphButton *queue = SGRPlayerQueueGlyphIn(host, YES);
    [queue sendActionsForControlEvents:UIControlEventTouchUpInside];
    HARNESS_CHECK([openedURI.absoluteString isEqual:@"spotify:now-playing:queue"]);
    openedURI = nil;
    queueStyle = SGRPlayerQueueStyleMusic;
    [queue sendActionsForControlEvents:UIControlEventTouchUpInside];
    SGRPlayerLyricsChanged();
    HARNESS_CHECK(queuePage && (queue.accessibilityTraits & UIAccessibilityTraitSelected) && discOf(queue).alpha == 1);
    [queue sendActionsForControlEvents:UIControlEventTouchUpInside];
    SGRPlayerLyricsChanged();
    HARNESS_CHECK(!queuePage && !(queue.accessibilityTraits & UIAccessibilityTraitSelected));
    twoColumns = YES;
    queueStyle = SGRPlayerQueueStyleSpotify;
    [queue sendActionsForControlEvents:UIControlEventTouchUpInside];
    HARNESS_CHECK(queueSide && !openedURI);
    queueSide = twoColumns = NO;
    [queue removeFromSuperview];

    footerState = [SPTPlayerState new];
    SPTPlayerTrack *item = [SPTPlayerTrack new];
    [footerState setValue:item forKey:@"track"];
    [item setValue:@"spotify:track:song" forKey:@"URI"];
    SGRGlyphButton *lyrics = SGRPlayerLyricsGlyphIn(host);
    HARNESS_CHECK(lyrics.contextMenuInteraction != nil);
    HARNESS_CHECK([lyrics contextMenuInteraction:lyrics.contextMenuInteraction configurationForMenuAtLocation:CGPointZero] != nil);
    [lyrics sendActionsForControlEvents:UIControlEventTouchUpInside];
    HARNESS_CHECK(sg_lyricsOpen);
    [lyrics sendActionsForControlEvents:UIControlEventTouchUpInside];
    HARNESS_CHECK(!sg_lyricsOpen);
    [item setValue:@"spotify:episode:first" forKey:@"URI"];
    sg_lyricsAvailable = NO;
    SGRPlayerLyricsChanged();
    HARNESS_CHECK(lyrics.enabled && [lyrics.accessibilityLabel isEqual:@"Transcript"] && [lyrics.largeContentTitle isEqual:@"Transcript"]);
    [lyrics sendActionsForControlEvents:UIControlEventTouchDown];
    [item setValue:[NSURL URLWithString:@"spotify:episode:second"] forKey:@"URI"];
    [lyrics sendActionsForControlEvents:UIControlEventTouchUpInside];
    HARNESS_CHECK([openedURI.absoluteString isEqual:@"spotify:readalong:second"] && !sg_lyricsOpen);
    openedURI = nil;
    sg_lyricsOpen = YES;
    SGRPlayerLyricsChanged();
    [lyrics sendActionsForControlEvents:UIControlEventTouchUpInside];
    HARNESS_CHECK(!sg_lyricsOpen && !openedURI);
    SGRPlayerLyricsChanged();
    [item setValue:@"spotify:track:song" forKey:@"URI"];
    sg_lyricsAvailable = YES;
    SGRPlayerLyricsChanged();
    HARNESS_CHECK(lyrics.enabled && [lyrics.accessibilityLabel isEqual:@"Lyrics"] && [lyrics.largeContentTitle isEqual:@"Lyrics"]);
    [lyrics sendActionsForControlEvents:UIControlEventTouchUpInside];
    HARNESS_CHECK(sg_lyricsOpen && !openedURI);
    lyrics.bounds = CGRectMake(0, 0, 44, 44);
    lyrics.center = CGPointMake(100, 50);
    [root layoutIfNeeded];
    UIColor *rest = [UIColor colorWithWhite:1 alpha:0.46];

    // 1. On: masked, no filter, no group.
    sg_lyricsOpen = YES;
    SGRPlayerLyricsChanged();
    [root layoutIfNeeded];
    newReading();
    UIView *disc = discOf(lyrics);
    HARNESS_CHECK(disc != nil);
    check(disc.alpha == 1, [NSString stringWithFormat:@"on: the disc shows (alpha %.2f)", disc.alpha]);
    check(lyrics.glyph.layer.compositingFilter == nil && lyrics.layer.compositingFilter == nil && disc.layer.compositingFilter == nil,
          @"on: nothing is drawn with a compositing filter");
    check(disc.layer.mask != nil && disc.layer.mask.contents != nil, @"on: the disc is masked by a picture of the glyph");
    SEL group = NSSelectorFromString(@"allowsGroupBlending");
    BOOL grouped = [lyrics.layer respondsToSelector:group] && !((BOOL (*)(id, SEL))objc_msgSend)(lyrics.layer, group);
    check(!grouped, @"on: the button's layer keeps group blending");
    check([lyrics.glyph.tintColor isEqual:UIColor.clearColor], @"on: the glyph is clear over the disc");
    check([lyrics.largeContentImage isEqual:lyrics.glyph.image], @"large content viewer follows the open lyrics glyph");

    // 2. Over the blue and the gray backdrop.
    CGPoint middle = [root convertPoint:CGPointMake(CGRectGetMidX(lyrics.glyph.bounds), CGRectGetMidY(lyrics.glyph.bounds)) fromView:lyrics.glyph];
    Pixels shape = shapeOf(lyrics.glyph, root);
    CGPoint hole = holeMiddle(shape, NULL, middle, 1);
    holeShowsBackdrop(root, lyrics.glyph, disc, hole, blue, @"blue");
    holeShowsBackdrop(root, lyrics.glyph, disc, hole, gray, @"gray");

    // 3. Pressed: the hole fills back in to 0.4 of the disc, through a new reading, and clears on release.
    for (UIColor *backdrop in @[blue, gray]) {
        root.backgroundColor = backdrop;
        CGFloat bg[3], pressedWant[3];
        rgbOf(backdrop, bg);
        over(bg, 255, 0.46 * (1 - 0.6), pressedWant);
        NSString *name = backdrop == blue ? @"blue" : @"gray";
        lyrics.highlighted = YES;
        Pixels p = scene(root);
        const uint8_t *pixel = at(p, hole);
        check(near(pixel, pressedWant, 4), [NSString stringWithFormat:@"%@ pressed: the hole %@ holds 0.4 of the disc (%.0f, %.0f, %.0f)",
                                                                      name, described(pixel), pressedWant[0], pressedWant[1], pressedWant[2]]);
        free(p.bytes);
        newReading();
        p = scene(root);
        pixel = at(p, hole);
        check(near(pixel, pressedWant, 4), [NSString stringWithFormat:@"%@ pressed, a new reading: the hole stays %@", name, described(pixel)]);
        free(p.bytes);
        lyrics.highlighted = NO;
        p = scene(root);
        pixel = at(p, hole);
        check(near(pixel, bg, 3), [NSString stringWithFormat:@"%@ released: the hole %@ is the backdrop again", name, described(pixel)]);
        free(p.bytes);
    }

    // 4. Increase Contrast: the disc whole, the glyph black on it; off again, the hole back.
    root.backgroundColor = blue;
    sg_contrast = YES;
    newReading();
    {
        Pixels p = scene(root);
        const uint8_t *pixel = at(p, hole);
        check(isBlack(pixel) && [lyrics.glyph.tintColor isEqual:UIColor.blackColor],
              [NSString stringWithFormat:@"contrast: the glyph is black on the disc %@", described(pixel)]);
        check(disc.layer.mask.contents == nil && disc.layer.mask.cornerRadius == 19, @"contrast: the mask is the whole round");
        Pixels s = shapeOf(lyrics.glyph, root);
        const uint8_t *white = at(p, discPoint(s, NULL, disc, root));
        check(white[0] > 250 && white[1] > 250 && white[2] > 250, [NSString stringWithFormat:@"contrast: the disc is white %@", described(white)]);
        free(s.bytes);
        free(p.bytes);
        lyrics.highlighted = YES;
        p = scene(root);
        pixel = at(p, hole);
        check(pixel[0] > 100 && pixel[0] < 160 && pixel[1] > 100 && pixel[1] < 160,
              [NSString stringWithFormat:@"contrast pressed: the black glyph dims to %@", described(pixel)]);
        free(p.bytes);
        lyrics.highlighted = NO;
    }
    sg_contrast = NO;
    newReading();
    check(disc.layer.mask.contents != nil && [lyrics.glyph.tintColor isEqual:UIColor.clearColor], @"contrast off: the cut mask is back");
    holeShowsBackdrop(root, lyrics.glyph, disc, hole, blue, @"contrast off, blue");

    // 5. Off: the disc gone, the glyph in the rest ink.
    Pixels on = scene(root);
    sg_lyricsOpen = NO;
    SGRPlayerLyricsChanged();
    check(disc.alpha == 0, [NSString stringWithFormat:@"off: the disc is gone (alpha %.2f)", disc.alpha]);
    check([lyrics.glyph.tintColor isEqual:rest], [NSString stringWithFormat:@"off: the glyph is in the rest ink %@", lyrics.glyph.tintColor]);
    {
        CGFloat bg[3], ink[3];
        rgbOf(blue, bg);
        over(bg, 255, 0.46, ink);
        Pixels p = scene(root);
        Pixels outline = shapeOf(lyrics.glyph, root);
        CGPoint point = discPoint(outline, &shape, disc, root);
        const uint8_t *onPixel = at(on, point);
        check(near(onPixel, ink, 4), [NSString stringWithFormat:@"on: the off-state sample %@ carried disc ink (%.0f, %.0f, %.0f)",
                                      described(onPixel), ink[0], ink[1], ink[2]]);
        const uint8_t *pixel = at(p, point);
        check(near(pixel, bg, 3), [NSString stringWithFormat:@"off: no disc over the backdrop %@", described(pixel)]);
        free(outline.bytes);
        free(shape.bytes);
        free(on.bytes);
        free(p.bytes);
    }

    // 6. Spotify's Encore glyph, Music app icons off.
    sg_musicIcons = NO;
    newReading();
    SPTEncoreIconView *encore = encoreOf(lyrics);
    HARNESS_CHECK(encore != nil);
    check(lyrics.glyph.hidden, @"encore: the symbol gives way to Spotify's glyph");
    check([encore.foregroundColor isEqual:rest], @"encore off: Spotify's glyph is in the rest ink");
    sg_lyricsOpen = YES;
    SGRPlayerLyricsChanged();
    newReading();
    check(disc.alpha == 1 && [encore.foregroundColor isEqual:UIColor.clearColor] && encore.layer.compositingFilter == nil,
          @"encore on: the disc shows, Spotify's glyph clear with no filter");
    CGPoint encoreMiddle = [root convertPoint:CGPointMake(CGRectGetMidX(encore.bounds), CGRectGetMidY(encore.bounds)) fromView:encore];
    Pixels tall = shapeOf(encore, root);
    CGPoint tallHole = holeMiddle(tall, NULL, encoreMiddle, 1);
    holeShowsBackdrop(root, encore, disc, tallHole, blue, @"encore, blue");
    holeShowsBackdrop(root, encore, disc, tallHole, gray, @"encore, gray");
    // New readings of the backdrop change only the disc's fill: Spotify's glyph is not drawn again each time.
    sg_encoreRenders = 0;
    for (int i = 0; i < 5; i++) newReading();
    check(sg_encoreRenders == 0 && disc.layer.mask.contents != nil,
          [NSString stringWithFormat:@"encore, new readings: Spotify's glyph is drawn %d times for 5 readings, its mask kept", sg_encoreRenders]);
    // A new icon in the same view, taken at the next lyrics change: the new shape is the hole, the old one's place
    // filled with the disc.
    [encore harnessSetIcon:@"queue"];
    sg_encoreRenders = 0;
    SGRPlayerLyricsChanged();
    check(sg_encoreRenders > 0, @"encore, new icon: the lyrics change draws Spotify's glyph again");
    Pixels wide = shapeOf(encore, root);
    CGPoint wideHole = holeMiddle(wide, &tall, CGPointMake(encoreMiddle.x + 7, encoreMiddle.y), 1);
    {
        root.backgroundColor = blue;
        CGFloat bg[3], discWant[3];
        rgbOf(blue, bg);
        over(bg, 255, 0.46, discWant);
        Pixels p = scene(root);
        const uint8_t *newHole = at(p, wideHole);
        check(near(newHole, bg, 3), [NSString stringWithFormat:@"encore, new icon: its hole %@ is the backdrop", described(newHole)]);
        CGPoint oldOnly = CGPointMake(encoreMiddle.x, encoreMiddle.y - 6.5);
        const uint8_t *oldHole = at(p, oldOnly);
        check(near(oldHole, discWant, 4), [NSString stringWithFormat:@"encore, new icon: the last icon's place %@ is the disc again", described(oldHole)]);
        free(p.bytes);
    }
    free(tall.bytes);
    root.backgroundColor = blue;
    CGFloat blueBg[3], bluePressed[3], blueDisc[3];
    rgbOf(blue, blueBg);
    over(blueBg, 255, 0.46 * (1 - 0.6), bluePressed);
    over(blueBg, 255, 0.46, blueDisc);

    // Pressed, Spotify's glyph is at kFooterPressedAlpha: a new reading then draws its shape opaque all the same, so
    // neither mask is cut at 0.6 and the hole clears fully on release.
    lyrics.highlighted = YES;
    pixelIs(root, wideHole, bluePressed, 4, @"encore pressed: the hole holds 0.4 of the disc");
    newReading();
    pixelIs(root, wideHole, bluePressed, 4, @"encore pressed, a new reading: the hole stays");
    check(fabs(encore.alpha - 0.6) < 0.01 && [encore.foregroundColor isEqual:UIColor.clearColor],
          [NSString stringWithFormat:@"encore pressed, a new reading: Spotify's glyph keeps its alpha %.2f and its clear", encore.alpha]);
    lyrics.highlighted = NO;
    pixelIs(root, wideHole, blueBg, 3, @"encore released: the hole is the backdrop again");
    newReading();
    pixelIs(root, wideHole, blueBg, 3, @"encore released, a new reading: the hole is still the backdrop");

    // Increase Contrast on and off with Spotify's glyph up.
    sg_contrast = YES;
    newReading();
    check([encore.foregroundColor isEqual:UIColor.blackColor] && disc.layer.mask.contents == nil, @"encore contrast: Spotify's glyph black on the whole disc");
    {
        Pixels p = scene(root);
        const uint8_t *pixel = at(p, wideHole);
        check(isBlack(pixel), [NSString stringWithFormat:@"encore contrast: the glyph %@ is black", described(pixel)]);
        free(p.bytes);
    }
    sg_contrast = NO;
    sg_encoreRenders = 0;
    newReading();
    check([encore.foregroundColor isEqual:UIColor.clearColor] && disc.layer.mask.contents != nil && sg_encoreRenders > 0,
          @"encore contrast off: a new reading draws Spotify's glyph again, clear, the cut mask back");
    pixelIs(root, wideHole, blueBg, 3, @"encore contrast off: the hole is the backdrop");

    // Music app icons on and off again with the lyrics up: each glyph's own hole, the other's place the disc.
    sg_musicIcons = YES;
    newReading();
    check(!lyrics.glyph.hidden && encore.superview == nil, @"music icons on: the symbol is back, Spotify's glyph out");
    Pixels symbolShape = shapeOf(lyrics.glyph, root);
    CGPoint symbolOnly = holeMiddle(symbolShape, &wide, middle, 1);
    CGPoint encoreOnly = holeMiddle(wide, &symbolShape, encoreMiddle, 0);
    holeShowsBackdrop(root, lyrics.glyph, disc, symbolOnly, blue, @"music icons on again");
    pixelIs(root, encoreOnly, blueDisc, 4, @"music icons on: the Encore-only pixel is filled with disc ink");
    sg_musicIcons = NO;
    newReading();
    check(lyrics.glyph.hidden && encore.superview == lyrics, @"music icons off: Spotify's glyph is back");
    pixelIs(root, wideHole, blueBg, 3, @"music icons off: Spotify's glyph's hole is the backdrop");
    pixelIs(root, encoreOnly, blueBg, 3, @"music icons off: the scaled Encore-only cutout returns");
    pixelIs(root, symbolOnly, blueDisc, 4, @"music icons off: the symbol's place is the disc");
    free(symbolShape.bytes);
    free(wide.bytes);

    // Spotify's glyph not sized yet: nothing drawn, no crash; sized, the hole again.
    CGRect encoreBounds = encore.bounds;
    encore.bounds = CGRectZero;
    newReading();
    check(disc.layer.mask.contents == nil, @"encore unsized: no mask drawn for an empty glyph");
    encore.bounds = encoreBounds;
    [encore layoutIfNeeded];
    newReading();
    check(disc.layer.mask.contents != nil, @"encore sized again: the mask is drawn");
    pixelIs(root, wideHole, blueBg, 3, @"encore sized again: the hole is the backdrop");

    sg_lyricsOpen = NO;
    SGRPlayerLyricsChanged();
    check(disc.alpha == 0 && [encore.foregroundColor isEqual:rest], @"encore off again: the disc gone, Spotify's glyph in the rest ink");

    // A button made with the lyrics up gets its disc before it has ever been laid out: in its middle, not at the
    // corner its glyph stands in until the button's first layout.
    sg_musicIcons = YES;
    sg_lyricsOpen = YES;
    UIView *fresh = [[UIView alloc] initWithFrame:root.bounds];
    [root addSubview:fresh];
    SGRGlyphButton *made = SGRPlayerLyricsGlyphIn(fresh);
    SGRPlayerLyricsChanged();
    UIView *madeDisc = discOf(made);
    CGPoint madeMiddle = CGPointMake(CGRectGetMidX(made.bounds), CGRectGetMidY(made.bounds));
    check(madeDisc && madeDisc.alpha == 1 && CGPointEqualToPoint(madeDisc.center, madeMiddle) &&
          CGPointEqualToPoint(made.glyph.center, madeMiddle),
          [NSString stringWithFormat:@"new button: the disc %@ stands in the button's middle %@ before any layout of the footer",
                                     NSStringFromCGPoint(madeDisc.center), NSStringFromCGPoint(madeMiddle)]);
    [fresh removeFromSuperview];

    [root removeFromSuperview];
    printf("%d checks, %d failed\n", checked, failed);
    fflush(stdout);
    if (failed) HARNESS_FAIL(@"%d footer disc checks failed", failed);
    exit(0);
}

@interface FooterDiscApp : UIResponder <UIWindowSceneDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation FooterDiscApp
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window.frame = CGRectMake(0, 0, 402, 874);
    self.window.rootViewController = [UIViewController new];
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    // Pin displayScale to pixelsOf's kScale so headless 1x runners do not downsample the mask.
    self.window.traitOverrides.displayScale = kScale;
    [self.window makeKeyAndVisible];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(30 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        HARNESS_FAIL(@"footer disc checks did not finish");
    });
}
- (void)sceneDidBecomeActive:(UIScene *)scene {
    runChecks(self.window);
}
@end

int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, nil); }
}
#endif
