// The album's hero (Redesigned/Album/AlbumHeader.x) on a page with its field (AlbumField.x), drawing covers from
// cover-fixtures.h. The first argument says what is checked:
//
//   on    (-spotifyglass.redesign.album.adaptiveCover YES) each cover drawn picture-aware: the page's field in the
//         cover's read colour, the cover itself shown down to where the spec lets it stop being sharp and drawn over
//         from there, the drawing's first row the cover's own, no jump from row to row below, the colour the page shows
//         under the hero along the bottom and no seam where the two meet (the field painted under the redesign's AMOLED
//         rule, SGRAmoled.x, as on the phone: a dark portrait's low grey goes black), and the title's area no lighter
//         than L 0.58 over 90% of it, scrim and all
//   dark-portrait  (the same) the last of those alone: Adele's 21 as the phone showed it (cover-check.sh's field-asked
//         mutant runs it)
//   swap  (the same) a cover replaced by another while it is read: the first one's colour never reaches the page and
//         its picture is never drawn
//   off   <png> the setting off: no drawn picture, and the hero as drawn written to <png> for cover-check.sh to compare
//         with an earlier revision's
//   dissolve  (with the setting off or on) flat bright, dark, neutral and vibrant covers dissolving into the page: no
//         step, crease (dissolve-profile.h) or seam, and with it off the title's area mostly the page's colour
//   pulled  (the setting on) a light cover with its title scrim pulled down into the field's shade and let go:
//         no seam at the hero's foot, the title's area held to L 0.58, drawn as before once let go
//
// Logs PASS or FAIL lines and exits 1 on the first failure (../harness-fail.h).
#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <CommonCrypto/CommonDigest.h>
#import <objc/runtime.h>
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#if !SGR_COVER_BASELINE
#import "Shared/AnimatedArtwork/SGAlbumCovers.h"
#endif
#import "cover-seams.h"
#import "Redesigned/Kit/SGRField.h"
#import "Redesigned/Kit/SGRPalette.h"
#import "Redesigned/Kit/SGRHeaderInfo.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "../harness-fail.h"
#import "cover-fixtures.h"
#import "dissolve-profile.h"
#import "hero-edges.h"

// All catalog answers and downloaded files belong to this run, not the Mac's Retrine cache.
NSURL *SGDataRoot(NSSearchPathDirectory directory) {
    return [NSURL fileURLWithPath:NSProcessInfo.processInfo.environment[@"SGR_COVER_ROOT"] isDirectory:YES];
}
#if __has_include("Redesigned/Kit/SGRCoverRead.h")
#import "Redesigned/Kit/SGRCoverRead.h"
#endif

@interface _TtC28CreativeWorkPlatform_PageKit24CreativeWorkTemplateView : UIView @end
@implementation _TtC28CreativeWorkPlatform_PageKit24CreativeWorkTemplateView @end
@interface _TtC32CreativeWorkPlatform_TemplateKit28CreativeWorkTemplateListView : UIView @end
@implementation _TtC32CreativeWorkPlatform_TemplateKit28CreativeWorkTemplateListView @end
@interface _TtC28EncoreConsumerMobile_BaseKit14PlayButtonView : UIView @end
@implementation _TtC28EncoreConsumerMobile_BaseKit14PlayButtonView @end
@interface _TtC12Element_List18CollectionViewCell : UICollectionViewCell @end
@implementation _TtC12Element_List18CollectionViewCell @end
#if !SGR_COVER_BASELINE
@interface FixturePresentation : UIImageView <SGAlbumCoverPresentation>
@end
@implementation FixturePresentation
@end
#endif

static const CGFloat kWidth = 402, kHeroHeight = 430, kRenderScale = 2;

// Detached offscreen heroes inherit host screen scale (1x on headless runners or minimal bundles), while iOS devices
// are always >= 2x (capped at 2x by AlbumHeader.x) and checkCover's per-row step limits assume 2x.
static void pinHeroDisplayScale(Class heroClass) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        if (!heroClass) return;
        SEL sel = @selector(traitCollection);
        Method m = class_getInstanceMethod(heroClass, sel);
        if (!m) return;
        IMP orig = method_getImplementation(m);
        IMP replacement = imp_implementationWithBlock(^UITraitCollection *(UIView *self) {
            UITraitCollection *base = ((UITraitCollection *(*)(id, SEL))orig)(self, sel);
            if (base.displayScale >= kRenderScale) return base;
            return [base traitCollectionByModifyingTraits:^(id<UIMutableTraits> traits) {
                traits.displayScale = kRenderScale;
            }];
        });
        if (!class_addMethod(heroClass, sel, replacement, method_getTypeEncoding(m)))
            method_setImplementation(m, replacement);
    });
}

@interface UIView (SGRAlbumHero)
- (void)followCover:(UIImageView *)source;
- (void)playMotionForArtist:(NSString *)artist album:(NSString *)album;
- (void)showMotion:(NSURL *)file;
- (void)sgr_installMotion:(NSURL *)file background:(UIColor *)background;
- (void)sgr_dropMotion;
- (void)setBesideFrame:(CGRect)frame;
- (CGRect)sgr_coverArea;
@end

#import "../harness-wait.h"

typedef struct {
    UIView *page, *hero;
    UIImageView *source;
} Page;

// A page with its field, and the hero over its top following an image view the way the header's pass has it follow
// Spotify's cover.
static Page makePage(UIImage *cover) {
    Page p;
    p.page = [[_TtC28CreativeWorkPlatform_PageKit24CreativeWorkTemplateView alloc] initWithFrame:CGRectMake(0, 0, kWidth, 874)];
    p.page.accessibilityIdentifier = @"CreativeWorkPlatform.CreativeWorkTemplateView";
    [p.page layoutIfNeeded];
    HARNESS_CHECK([p.page.subviews.firstObject isKindOfClass:SGRArtworkField.class]);
    Class heroClass = NSClassFromString(@"SGRAlbumHero");
    pinHeroDisplayScale(heroClass);
    p.hero = [[heroClass alloc] initWithFrame:CGRectMake(0, 0, kWidth, kHeroHeight)];
    HARNESS_CHECK(p.hero);
    [p.page addSubview:p.hero];
    p.source = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, 248, 248)];
    p.source.image = cover;
    [p.hero followCover:p.source];
    [p.hero layoutIfNeeded];
    return p;
}

static SGRArtworkField *fieldOf(Page p) {
    return (SGRArtworkField *)p.page.subviews.firstObject;
}

static CALayer *albumRenderIn(CALayer *layer) {
    if ([layer.name isEqualToString:@"SGRAlbumHero.render"]) return layer;
    for (CALayer *child in layer.sublayers) {
        CALayer *render = albumRenderIn(child);
        if (render) return render;
    }
    return nil;
}

static CALayer *renderOf(UIView *hero) {
    UIView *content = [hero valueForKey:@"content"];
    return albumRenderIn(content.layer);
}

static CGColorSpaceRef sRGB(void) {
    static CGColorSpaceRef space;
    if (!space) space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    return space;
}

// RGBA8 rows from the top, `wide` x `high`, drawn by `draw` in points from the top left at `scale`.
static NSMutableData *pixels(size_t wide, size_t high, CGFloat scale, void (^draw)(CGContextRef c)) {
    NSMutableData *data = [NSMutableData dataWithLength:wide * high * 4];
    CGContextRef c = CGBitmapContextCreate(data.mutableBytes, wide, high, 8, wide * 4, sRGB(), (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGContextTranslateCTM(c, 0, high);
    CGContextScaleCTM(c, scale, -scale);
    UIGraphicsPushContext(c);
    draw(c);
    UIGraphicsPopContext();
    CGContextRelease(c);
    return data;
}

static NSMutableData *pixelsOfImage(CGImageRef image) {
    size_t wide = CGImageGetWidth(image), high = CGImageGetHeight(image);
    NSMutableData *data = [NSMutableData dataWithLength:wide * high * 4];
    CGContextRef c = CGBitmapContextCreate(data.mutableBytes, wide, high, 8, wide * 4, sRGB(), (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGContextDrawImage(c, CGRectMake(0, 0, wide, high), image);
    CGContextRelease(c);
    return data;
}

// The most any channel of row `row` differs between the two.
static int rowDifference(NSData *one, NSData *other, size_t wide, size_t row) {
    const uint8_t *a = (const uint8_t *)one.bytes + row * wide * 4, *b = (const uint8_t *)other.bytes + row * wide * 4;
    int most = 0;
    for (size_t i = 0; i < wide * 4; i++) {
        if (i % 4 == 3) continue;
        most = MAX(most, abs((int)a[i] - (int)b[i]));
    }
    return most;
}

// The mean channel difference between two rows of the same picture.
static double rowStep(NSData *data, size_t wide, size_t row) {
    const uint8_t *a = (const uint8_t *)data.bytes + (row - 1) * wide * 4, *b = (const uint8_t *)data.bytes + row * wide * 4;
    double sum = 0;
    for (size_t i = 0; i < wide * 4; i++) {
        if (i % 4 != 3) sum += abs((int)a[i] - (int)b[i]);
    }
    return sum / (wide * 3);
}

// Linear sRGB luminance, independent of the renderer's OKLab implementation.
static double luminance(const uint8_t *rgb) {
    double c[3];
    for (int i = 0; i < 3; i++) {
        double v = rgb[i] / 255.0;
        c[i] = v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4);
    }
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
}

static double luminanceStep(NSData *data, size_t wide, size_t row) {
    const uint8_t *a = (const uint8_t *)data.bytes + (row - 1) * wide * 4, *b = a + wide * 4;
    double step = 0;
    for (size_t x = 0; x < wide; x++) step += fabs(luminance(a + x * 4) - luminance(b + x * 4));
    return step / wide;
}

static UIColor *fieldColorOf(Page p) {
    return fieldOf(p).fieldColor;
}

// `colour` as a layer paints it here, the redesign's paint rules (SGRAmoled.x) applied as it is set.
static UIColor *paintedColour(UIColor *colour) {
    CALayer *layer = [CALayer layer];
    layer.backgroundColor = colour.CGColor;
    return [UIColor colorWithCGColor:layer.backgroundColor];
}

// A top-to-bottom gradient layer over the pixels, its colours between its stops straight, blended in sRGB.
static void compositeGradient(CAGradientLayer *layer, NSMutableData *data, size_t wide, size_t high, CGFloat scale) {
    NSArray *colors = layer.colors;
    NSArray<NSNumber *> *stops = layer.locations;
    if (!stops) {
        NSMutableArray *even = [NSMutableArray array];
        for (NSUInteger i = 0; i < colors.count; i++) [even addObject:@((CGFloat)i / MAX(1, colors.count - 1))];
        stops = even;
    }
    HARNESS_CHECK(colors.count >= 2 && stops.count == colors.count && layer.opacity == 1);
    CGRect frame = layer.frame;
    uint8_t *bytes = data.mutableBytes;
    for (size_t row = 0; row < high; row++) {
        CGFloat y = (row + 0.5) / scale;
        if (y < CGRectGetMinY(frame) || y >= CGRectGetMaxY(frame)) continue;
        CGFloat at = (y - CGRectGetMinY(frame)) / frame.size.height;
        NSUInteger next = 1;
        while (next < stops.count - 1 && stops[next].doubleValue < at) next++;
        CGFloat from = stops[next - 1].doubleValue, to = stops[next].doubleValue;
        CGFloat t = to > from ? MIN(MAX((at - from) / (to - from), 0), 1) : 1;
        const CGFloat *a = CGColorGetComponents((__bridge CGColorRef)colors[next - 1]), *b = CGColorGetComponents((__bridge CGColorRef)colors[next]);
        CGFloat colour[4];
        for (int c = 0; c < 4; c++) colour[c] = a[c] + (b[c] - a[c]) * t;
        uint8_t *pixel = bytes + row * wide * 4;
        for (size_t x = 0; x < wide; x++, pixel += 4) {
            for (int c = 0; c < 3; c++) pixel[c] = (uint8_t)lround(pixel[c] * (1 - colour[3]) + colour[c] * 255 * colour[3]);
        }
    }
}

#if __has_include("Redesigned/Kit/SGRCoverRead.h")
static SGRCoverReading *readingOf(UIImage *cover) {
    __block SGRCoverReading *final = nil;
    SGRCoverRead(cover, ^(SGRCoverReading *reading) {
        if (reading.final) final = reading;
    });
    HARNESS_AWAIT(final != nil);
    return final;
}

// Only the still test controls these boundaries. Normal hero checks continue through the real providers.
static BOOL stillTest(void) {
    return [NSProcessInfo.processInfo.arguments containsObject:@"still-swap"];
}
static NSMutableArray *posters, *stillReplies;
static BOOL holdStillReading;
static NSURL *clipFile;
static UIImage *redPoster;
static SGRCoverReading *redReading;
static NSMutableArray *headerRequests, *rowRequests;
static void (^headerResult)(NSURL *);
static void (^rowResult)(NSURL *);
#if !SGR_COVER_BASELINE
static void (^identifierResult)(NSURL *, SGMotionIdentifierOutcome);
static BOOL holdPageIdentifiers;
static BOOL controlledOpening;
static void (^openingPoster)(UIImage *);
#endif
static NSURL *stillEditionFile;
static void (^pageStillResult)(UIImage *, UIColor *);
static NSString *const fixtureURI = @"spotify:album:0000000000000000000021";

@interface SGAlbumQueuePage : NSObject @end
void SGAlbumQueueMarkSource(UIView *view) {}
BOOL SGAlbumDownloadMoves(UIView *more, UIView *download) { return NO; }
@implementation SGAlbumQueuePage
+ (NSString *)albumURI:(UIViewController *)controller { return controller.restorationIdentifier; }
@end

void SGRAlbumTestStillEditionCover(NSString *uri, NSString *artist, NSString *album, CGFloat pixels, void (^done)(NSURL *)) {
    HARNESS_CHECK([uri isEqual:fixtureURI] && [artist isEqual:@"Artist"] && [album isEqual:@"Fixture Album"]);
    done(stillEditionFile);
}

void SGRAlbumTestPageStill(NSString *artist, NSString *album, NSString *uri, SGMotionIdentifierOutcome outcome, CGFloat pixels, void (^done)(UIImage *, UIColor *)) {
    pageStillResult = [done copy];
}

#if !SGR_COVER_BASELINE
void SGRAlbumTestIdentifierCover(NSString *uri, NSString *artist, NSString *album, CGFloat pixels, void (^done)(NSURL *, SGMotionIdentifierOutcome)) {
    HARNESS_CHECK((controlledOpening || [uri isEqual:fixtureURI]) && [album isEqual:@"Fixture Album"]);
    if (!holdPageIdentifiers && [NSProcessInfo.processInfo.arguments containsObject:@"motion-verified"]) {
        SGMotionPageIdentifierCover(uri, artist, album, pixels, done);
        return;
    }
    identifierResult = [done copy];
}
#endif

@interface CoverReadyPlayerLayer : AVPlayerLayer @end
@implementation CoverReadyPlayerLayer
- (BOOL)isReadyForDisplay { return YES; }
@end

#if __has_include("Redesigned/Kit/SGRHeaderClip.h")
#import "Redesigned/Kit/SGRHeaderClip.h"
// This headless check owns adaptive colour delivery, not AVFoundation or a
// window. Deliver the clip's appearance event as if its first frame landed.
@interface CoverReadyClip : SGRHeaderClip
@property (nonatomic, copy) void (^ready)(BOOL, BOOL);
@end
@implementation CoverReadyClip
- (instancetype)initWithFile:(NSURL *)file appearance:(void (^)(BOOL, BOOL))appearance {
    if ((self = [super initWithFile:file appearance:appearance])) self.ready = appearance;
    return self;
}
- (void)updateVisible:(BOOL)visible active:(BOOL)active mayPlay:(BOOL)mayPlay {
    if (self.layer.opacity == 1) return;
    self.layer.opacity = 1;
    self.ready(YES, YES);
}
@end
#if !SGR_COVER_BASELINE
@interface OpeningClip : CoverReadyClip
@property (nonatomic) BOOL started;
@property (nonatomic, copy) dispatch_block_t onPlay;
@end
@implementation OpeningClip
- (void)updateVisible:(BOOL)visible active:(BOOL)active mayPlay:(BOOL)mayPlay {
    if (!visible || !active || !mayPlay || self.started) return;
    self.started = YES;
    if (self.onPlay) self.onPlay();
    self.onPlay = nil;
}
@end
static BOOL tallPageTest(void) { return [NSProcessInfo.processInfo.arguments containsObject:@"tall-page"]; }
@interface WindowedTallClip : CoverReadyClip @end
@implementation WindowedTallClip
- (CGSize)videoSize { return CGSizeMake(96, 128); }
- (void)updateVisible:(BOOL)visible active:(BOOL)active mayPlay:(BOOL)mayPlay {
    if (visible) [super updateVisible:visible active:active mayPlay:mayPlay];
}
@end
@interface PageClip : SGRHeaderClip
- (void)playInFixture;
- (void)pauseInFixture;
- (void)leaveFixture;
@end
@implementation PageClip
// The command-line page has no scene. Its viewport and foreground events come from the fixture.
- (void)updateVisible:(BOOL)visible active:(BOOL)active mayPlay:(BOOL)mayPlay {}
- (void)playInFixture {
    [super updateVisible:YES active:YES mayPlay:YES];
    HARNESS_AWAIT(((AVPlayerLayer *)[self valueForKey:@"video"]).opacity == 1 && [self valueForKey:@"video"]);
}
- (void)pauseInFixture { [super updateVisible:YES active:YES mayPlay:NO]; }
- (void)leaveFixture { [super updateVisible:NO active:NO mayPlay:NO]; }
@end
#endif
Class SGRAlbumTestClipClass(void) {
#if !SGR_COVER_BASELINE
    if (controlledOpening) return OpeningClip.class;
    if ([NSProcessInfo.processInfo.arguments containsObject:@"tall-window"]) return WindowedTallClip.class;
    if (tallPageTest()) return PageClip.class;
#endif
    return stillTest() ? CoverReadyClip.class : SGRHeaderClip.class;
}
#endif

AVPlayerLayer *SGRAlbumTestPlayerLayer(AVPlayer *player) {
    if (!stillTest()) return [AVPlayerLayer playerLayerWithPlayer:player];
    CoverReadyPlayerLayer *layer = [CoverReadyPlayerLayer layer];
    layer.player = player;
    return layer;
}

void SGRAlbumTestAlbumCover(NSString *artist, NSString *album, CGFloat pixels, void (^done)(NSURL *)) {
    if (headerRequests) { [headerRequests addObject:album]; headerResult = [done copy]; return; }
    if (!stillTest()) { SGMotionAlbumCover(artist, album, pixels, done); return; }
    HARNESS_CHECK([album isEqualToString:@"A"] || [album isEqualToString:@"B"]);
    done([album isEqualToString:@"A"] ? clipFile : nil);
}

static NSUInteger rowSearches;
#if SGR_COVER_BASELINE
void SGRAlbumTestPageCover(NSString *artist, NSString *album, NSString *uri, CGFloat pixels, void (^done)(NSURL *, BOOL)) {
    SGRAlbumTestAlbumCover(artist, album, pixels, ^(NSURL *file) { done(file, file != nil || [album isEqual:@"Known Still"]); });
}
#else
static NSNumber *lastPageCoverPersist;
void SGRAlbumTestPageCover(NSString *artist, NSString *album, NSString *uri, BOOL persist, CGFloat pixels, void (^done)(NSURL *, BOOL)) {
    lastPageCoverPersist = @(persist);
    if ([NSProcessInfo.processInfo.arguments containsObject:@"motion-verified"]) {
        SGMotionPageAlbumCover(artist, album, uri, persist, pixels, done);
        return;
    }
    SGRAlbumTestAlbumCover(artist, album, pixels, ^(NSURL *file) { done(file, file != nil || [album isEqual:@"Known Still"]); });
}
#endif
void SGRAlbumTestRowMatcher(NSString *albumArtist, NSString *album, NSString *uri, CGFloat pixels, void (^ready)(BOOL (^)(NSString *, NSString *)), void (^done)(NSURL *)) {
    HARNESS_CHECK(rowRequests);
    rowSearches++;
    ready(^BOOL(NSString *artist, NSString *song) {
        [rowRequests addObject:@[artist, album, song]];
        if ([artist isEqual:@"현지화된 이름"] || [artist hasPrefix:@"Outgoing "]) return NO;
        rowResult = [done copy];
        return YES;
    });
}

@interface FixtureRetrievalListStructuredData : UIView @end
@implementation FixtureRetrievalListStructuredData @end
@interface _TtC32CreativeWorkPlatform_TemplateKitP33_5F894CA2C02A3F3767683E90D6AA015014CollectionView : UICollectionView @end
@implementation _TtC32CreativeWorkPlatform_TemplateKitP33_5F894CA2C02A3F3767683E90D6AA015014CollectionView @end
@interface _TtCC36CreativeWorkPlatform_RetrievalRowKit21RetrievalRowElementUI9TitleView : UIView @end
@implementation _TtCC36CreativeWorkPlatform_RetrievalRowKit21RetrievalRowElementUI9TitleView @end
@interface _TtCC36CreativeWorkPlatform_RetrievalRowKit21RetrievalRowElementUI12SubtitleView : UIView @end
@implementation _TtCC36CreativeWorkPlatform_RetrievalRowKit21RetrievalRowElementUI12SubtitleView @end
@interface MotionRows : NSObject <UICollectionViewDataSource> @end
@implementation MotionRows
- (NSInteger)collectionView:(UICollectionView *)list numberOfItemsInSection:(NSInteger)section { return 1; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)list cellForItemAtIndexPath:(NSIndexPath *)path {
    UICollectionViewCell *cell = [list dequeueReusableCellWithReuseIdentifier:@"track" forIndexPath:path];
    UIView *content = [FixtureRetrievalListStructuredData new], *row = [UIView new];
    [cell.contentView addSubview:content]; [content addSubview:row];
    row.accessibilityIdentifier = @"Components.UI.RetrievalRowElementUI_Loaded";
    for (NSArray *part in @[@[_TtCC36CreativeWorkPlatform_RetrievalRowKit21RetrievalRowElementUI9TitleView.class, @"Lose My Mind (feat. Doja Cat)"],
                            @[_TtCC36CreativeWorkPlatform_RetrievalRowKit21RetrievalRowElementUI12SubtitleView.class, @"Don Toliver 및 Doja Cat"]]) {
        UIView *wrapper = [part[0] new]; [row addSubview:wrapper];
        UILabel *label = [UILabel new]; label.text = part[1]; [wrapper addSubview:label];
    }
    return cell;
}
@end

static UICollectionViewCell *mountTrack(Page p, id<UICollectionViewDataSource> rows) {
    UIView *wrapper = [[_TtC32CreativeWorkPlatform_TemplateKit28CreativeWorkTemplateListView alloc] initWithFrame:p.page.bounds];
    [p.page addSubview:wrapper];
    UICollectionView *list = [[_TtC32CreativeWorkPlatform_TemplateKitP33_5F894CA2C02A3F3767683E90D6AA015014CollectionView alloc]
        initWithFrame:wrapper.bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
    [wrapper addSubview:list];
    [list registerClass:_TtC12Element_List18CollectionViewCell.class forCellWithReuseIdentifier:@"track"];
    list.dataSource = rows;
    [list layoutIfNeeded];
    UICollectionViewCell *cell = list.visibleCells.firstObject;
    HARNESS_CHECK(cell);
    return cell;
}

#if !SGR_COVER_BASELINE
#import "Redesigned/Album/Album.h"
#import "Redesigned/Album/AlbumNotes.h"
#import "Redesigned/Kit/SGRDiscView.h"
#import "header-style-check.h"
#import "Redesigned/Kit/SGRDrawnCover.h"

// A navigation item that counts what is written to its four appearances.
@interface CountingItem : UINavigationItem
@property (nonatomic) NSUInteger writes;
@end
@implementation CountingItem
- (void)setStandardAppearance:(UINavigationBarAppearance *)appearance { self.writes++; [super setStandardAppearance:appearance]; }
- (void)setScrollEdgeAppearance:(UINavigationBarAppearance *)appearance { self.writes++; [super setScrollEdgeAppearance:appearance]; }
- (void)setCompactAppearance:(UINavigationBarAppearance *)appearance { self.writes++; [super setCompactAppearance:appearance]; }
- (void)setCompactScrollEdgeAppearance:(UINavigationBarAppearance *)appearance { self.writes++; [super setCompactScrollEdgeAppearance:appearance]; }
@end
@interface CountingPage : UIViewController
@end
@implementation CountingPage {
    CountingItem *_item;
}
- (UINavigationItem *)navigationItem { return _item ?: (_item = [[CountingItem alloc] initWithTitle:@"Album"]); }
@end

static BOOL paintsBar(UINavigationBarAppearance *appearance) {
    return appearance.backgroundEffect || (appearance.backgroundColor && CGColorGetAlpha(appearance.backgroundColor.CGColor) > 0);
}

// The page's bar is cleared once, left alone on the passes after, and cleared once again after Spotify sets its own.
static void checkNavigationAppearance(void) {
    CountingPage *page = [CountingPage new];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    CountingItem *item = (CountingItem *)page.navigationItem;
    SGRClearPageNavigationBar(page.view);
    HARNESS_CHECK(item.writes > 0 && !paintsBar(item.standardAppearance) && !paintsBar(item.scrollEdgeAppearance));
    item.writes = 0;
    SGRClearPageNavigationBar(page.view);
    if (item.writes) HARNESS_FAIL(@"an untouched bar's appearances were written %lu times on the next pass", (unsigned long)item.writes);
    // Spotify's opaque black bar.
    UINavigationBarAppearance *spotify = [UINavigationBarAppearance new];
    [spotify configureWithOpaqueBackground];
    spotify.backgroundColor = UIColor.blackColor;
    item.standardAppearance = spotify;
    HARNESS_CHECK(paintsBar(item.standardAppearance));
    item.writes = 0;
    SGRClearPageNavigationBar(page.view);
    if (!item.writes || paintsBar(item.standardAppearance)) HARNESS_FAIL(@"Spotify's own appearance was left on the bar");
    item.writes = 0;
    SGRClearPageNavigationBar(page.view);
    if (item.writes) HARNESS_FAIL(@"the bar cleared again was written %lu times on the next pass", (unsigned long)item.writes);
    HARNESS_CHECK(nav.topViewController == page);
    NSLog(@"[harness] PASS page bar cleared once, again only after Spotify replaced an appearance");
}

// A row that only reaches its settled height once the content around it lays out: 150pt as the cell's pass begins,
// 60pt after, as an album's first row on the phone. Held by constraints, as Spotify's content is.
static const CGFloat kUnsettledRow = 150, kSettledRow = 60;
@interface SettlingRetrievalListStructuredData : UIView @end
@implementation SettlingRetrievalListStructuredData @end
// Encore's row, a plain UIView subclass on the phone: nothing of its own beyond what UIView has.
@interface _TtCE16Encore_LayoutKitO16EncoreFoundation6Encore7ListRow : UIView @end
@implementation _TtCE16Encore_LayoutKitO16EncoreFoundation6Encore7ListRow @end
@interface SettlingRows : NSObject <UICollectionViewDataSource> @end
@implementation SettlingRows
- (NSInteger)collectionView:(UICollectionView *)list numberOfItemsInSection:(NSInteger)section { return 1; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)list cellForItemAtIndexPath:(NSIndexPath *)path {
    UICollectionViewCell *cell = [list dequeueReusableCellWithReuseIdentifier:@"track" forIndexPath:path];
    UIView *content = [SettlingRetrievalListStructuredData new];
    UIView *row = [[_TtCE16Encore_LayoutKitO16EncoreFoundation6Encore7ListRow alloc] initWithFrame:CGRectMake(0, 0, kWidth, kUnsettledRow)];
    row.accessibilityIdentifier = @"Components.UI.RetrievalRowElementUI_Loaded";
    [cell.contentView addSubview:content];
    [content addSubview:row];
    content.translatesAutoresizingMaskIntoConstraints = NO;
    row.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [content.topAnchor constraintEqualToAnchor:cell.contentView.topAnchor],
        [content.leadingAnchor constraintEqualToAnchor:cell.contentView.leadingAnchor],
        [content.widthAnchor constraintEqualToConstant:kWidth],
        [row.topAnchor constraintEqualToAnchor:content.topAnchor],
        [row.leadingAnchor constraintEqualToAnchor:content.leadingAnchor],
        [row.trailingAnchor constraintEqualToAnchor:content.trailingAnchor],
        [row.bottomAnchor constraintEqualToAnchor:content.bottomAnchor],
        [row.heightAnchor constraintEqualToConstant:kSettledRow],
    ]];
    return cell;
}
@end

@interface FixtureAlbum_PageImpl20FooterStructuredData : UIView @end
@implementation FixtureAlbum_PageImpl20FooterStructuredData @end

static void checkConcertPaint(void) {
    Page p = makePage(colourfulCover());
    p.page.traitOverrides.displayScale = kRenderScale;
    MotionRows *rows = [MotionRows new];
    UICollectionViewCell *cell = mountTrack(p, rows);
    UICollectionView *list = (id)cell.superview;
    UICollectionViewFlowLayout *layout = (id)list.collectionViewLayout;
    layout.itemSize = CGSizeMake(list.bounds.size.width, 64);
    [list layoutIfNeeded];
    cell = list.visibleCells.firstObject;
    [cell prepareForReuse];
    [cell.contentView.subviews.firstObject removeFromSuperview];
    UIView *footer = [[FixtureAlbum_PageImpl20FooterStructuredData alloc] initWithFrame:cell.bounds];
    [cell.contentView addSubview:footer];
    [cell layoutIfNeeded];
    UIView *wrapper = [[UIView alloc] initWithFrame:footer.bounds];
    UIView *card = [[UIView alloc] initWithFrame:CGRectInset(wrapper.bounds, 16, 0)];
    card.layer.cornerRadius = 8;
    UIColor *surface = [UIColor colorWithWhite:31.0/255 alpha:1];
    card.backgroundColor = surface;
    [wrapper addSubview:card];
    wrapper.layer.backgroundColor = UIColor.blackColor.CGColor;
    [footer addSubview:wrapper];
    list.contentOffset = CGPointMake(0, 4);
    [list layoutSubviews];
    HARNESS_CHECK(!wrapper.layer.backgroundColor || CGColorGetAlpha(wrapper.layer.backgroundColor) == 0);
    HARNESS_CHECK(CGColorEqualToColor(card.layer.backgroundColor, surface.CGColor));
    NSLog(@"[harness] PASS late Concerts wrapper clear after scroll, inset card retained");
}

// The separator is drawn on the row's settled bottom edge, not where the row was before its content laid out, once the
// list has laid out again as the run loop's next pass would.
static void checkRowSettle(void) {
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:SGRKeyAlbumHideTrackArtists];
    SettlingRows *rows = [SettlingRows new];
    UICollectionViewCell *cell = mountTrack(makePage(colourfulCover()), rows);
    [cell.superview layoutIfNeeded];
    UIView *row = cell.contentView.subviews.firstObject.subviews.firstObject;
    HARNESS_CHECK(row.bounds.size.height == kSettledRow);
    CALayer *line = nil;
    for (CALayer *layer in row.layer.sublayers) if (layer.frame.size.height == 0.5) line = layer;
    if (!line) HARNESS_FAIL(@"the row has no separator");
    if (CGRectGetMaxY(line.frame) != kSettledRow) HARNESS_FAIL(@"separator ends at %.1f in a row %.0f tall", CGRectGetMaxY(line.frame), kSettledRow);
    NSLog(@"[harness] PASS separator on the settled row's bottom");
}

static void setAlbumLaunchFlag(NSString *key, NSInteger value, BOOL notify);

static void checkOpeningPixel(Page p, BOOL hidden, BOOL moving) {
    [p.page layoutIfNeeded];
    NSData *image = pixels(kWidth, 874, 1, ^(CGContextRef c) { [p.page.layer renderInContext:c]; });
    const uint8_t *pixel = (const uint8_t *)image.bytes + (170 * (NSUInteger)kWidth + (NSUInteger)kWidth / 2) * 4;
    BOOL matches = hidden ? !(pixel[0] || pixel[1] || pixel[2]) : moving ? pixel[1] > pixel[0] : pixel[0] > pixel[1];
    if (!matches) HARNESS_FAIL(@"Opening expected %@ but displayed RGB %d,%d,%d",
        hidden ? @"black" : moving ? @"first frame" : @"square", pixel[0], pixel[1], pixel[2]);
}

static void checkOpening(NSString *uri, BOOL full, BOOL beside, NSString *result, NSURL *local) {
    setAlbumLaunchFlag(SGRKeyAlbumFullCover, full, NO);
    Page p = makePage(nil);
    __attribute__((objc_precise_lifetime)) UIViewController *owner = [UIViewController new];
    owner.restorationIdentifier = uri;
    owner.view = p.page;
    if (beside) [p.hero setBesideFrame:CGRectMake(0, 0, kWidth, kWidth)];
    [fieldOf(p) holdPage:p.page];
    identifierResult = nil;
    [p.hero playMotionForArtist:@"Artist" album:@"Fixture Album"];
    HARNESS_CHECK(identifierResult);
    BOOL beforeColor = [result isEqual:@"missBeforeColor"];
    if (beforeColor) {
        identifierResult(local, SGMotionIdentifierClip);
        HARNESS_CHECK(openingPoster);
        openingPoster(nil);
        openingPoster = nil;
        HARNESS_CHECK(!fieldOf(p).awaitingArtwork && !fieldOf(p).sgr_readyForPageZoom);
    }
    p.source.image = fixture(^(CGContextRef c, CGFloat side) { fill(c, CGRectMake(0, 0, side, side), 1, 0, 0); });
    HARNESS_AWAIT(fieldOf(p).paletteColor);
    if (beforeColor) {
        checkOpeningPixel(p, NO, NO);
        return;
    }
    BOOL portrait = [result isEqual:@"portrait"];
    checkOpeningPixel(p, !portrait, NO);
    if (portrait) return;
    if ([result isEqual:@"zoom"]) {
        [fieldOf(p) sgr_revealImmediately];
        checkOpeningPixel(p, NO, NO);
    } else if ([result isEqual:@"failure"]) {
        identifierResult(nil, SGMotionIdentifierUnavailable);
        checkOpeningPixel(p, NO, NO);
    } else if ([result isEqual:@"timeout"]) {
        HARNESS_AWAIT(!fieldOf(p).awaitingArtwork);
        checkOpeningPixel(p, NO, NO);
    } else {
        identifierResult(local, SGMotionIdentifierClip);
        OpeningClip *clip = [p.hero valueForKey:@"clip"];
        HARNESS_CHECK(clip && clip.ready);
        checkOpeningPixel(p, YES, NO);
        if ([result isEqual:@"poster"]) {
            HARNESS_CHECK(openingPoster);
            openingPoster(fixture(^(CGContextRef c, CGFloat side) { fill(c, CGRectMake(0, 0, side, side), 0, 1, 0); }));
            openingPoster = nil;
            [fieldOf(p) sgr_revealImmediately];
            checkOpeningPixel(p, NO, YES);
            return;
        }
        HARNESS_CHECK(openingPoster);
        openingPoster(nil);
        openingPoster = nil;
        checkOpeningPixel(p, NO, NO);
        clip.layer.backgroundColor = UIColor.greenColor.CGColor;
        clip.layer.opacity = 1;
        clip.ready(YES, YES);
        checkOpeningPixel(p, NO, YES);
    }
}

static void checkVerifiedEdition(void) {
    NSURL *folder = [SGDataRoot(NSCachesDirectory) URLByAppendingPathComponent:@"Motion"];
    HARNESS_CHECK([NSFileManager.defaultManager createDirectoryAtURL:folder withIntermediateDirectories:YES attributes:nil error:nil]);
    NSString *address = @"https://fixture.invalid/edition-b.mp4";
    NSString *portrait = @"spotify:album:0000000000000000000022";
    NSString *scoped = @"spotify:album:0000000000000000000023";
    NSString *store = NSLocale.currentLocale.countryCode.lowercaseString ?: @"us";
    NSString *portraitKey = [NSString stringWithFormat:@"page-still\n2\n%@\n%@\nartist\nfixture album", store, portrait];
    NSString *scopedKey = [NSString stringWithFormat:@"album\n8\n%@\nartist\nfixture album\nyear\n2024\ntracks\n12", store];
    NSString *detailKey = [NSString stringWithFormat:@"page-detail\n%@\nfixture album\n%g\n%@", store, SGMotionPixels(), address];
    NSDictionary *answers = @{[@"album\nverified4\n" stringByAppendingString:fixtureURI]: @{@"url":address, @"at":NSDate.date},
                              detailKey: @{@"records":@[@{@"url":address, @"bgColor":@"070823"}], @"at":NSDate.date},
                              portraitKey: @{@"records":@[@{@"facts":@{@"artists":@[@"Artist"], @"tracks":@8, @"year":@2021},
                                                             @"identified":@YES}], @"at":NSDate.date},
                              scopedKey: @{@"url":address, @"at":NSDate.date, @"scopeURI":scoped},
                              @"album\n6\nartist\nfixture album": @{@"url":@"", @"identified":@YES, @"at":NSDate.date}};
    HARNESS_CHECK([answers writeToURL:[folder URLByAppendingPathComponent:@"album answers.plist"] atomically:YES]);
    unsigned char digest[CC_SHA1_DIGEST_LENGTH];
    NSData *bytes = [address dataUsingEncoding:NSUTF8StringEncoding];
    CC_SHA1(bytes.bytes, (CC_LONG)bytes.length, digest);
    NSMutableString *name = [NSMutableString string];
    for (size_t i = 0; i < sizeof digest; i++) [name appendFormat:@"%02x", digest[i]];
    NSURL *local = [folder URLByAppendingPathComponent:[name stringByAppendingPathExtension:@"mp4"]];
    HARNESS_CHECK([bytes writeToURL:local atomically:YES]);
    holdPageIdentifiers = controlledOpening = YES;
    checkOpening(portrait, NO, NO, @"portrait", local);
    checkOpening(portrait, YES, YES, @"portrait", local);
    checkOpening(fixtureURI, YES, NO, @"failure", local);
    checkOpening(fixtureURI, YES, NO, @"zoom", local);
    checkOpening(fixtureURI, YES, NO, @"timeout", local);
    checkOpening(fixtureURI, YES, NO, @"poster", local);
    checkOpening(fixtureURI, YES, NO, @"frame", local);
    checkOpening(fixtureURI, YES, NO, @"missBeforeColor", local);
    checkOpening(scoped, NO, NO, @"frame", local);
    controlledOpening = NO;
    Page waiting = makePage(solidDarkCover());
    __attribute__((objc_precise_lifetime)) UIViewController *first = [UIViewController new];
    first.restorationIdentifier = fixtureURI;
    first.view = waiting.page;
    [waiting.hero playMotionForArtist:@"Artist" album:@"Fixture Album"];
    HARNESS_CHECK(identifierResult);
    holdPageIdentifiers = NO;
    Page p = makePage(solidDarkCover());
    __attribute__((objc_precise_lifetime)) UIViewController *owner = [UIViewController new];
    owner.restorationIdentifier = fixtureURI;
    owner.view = p.page;
    [p.hero playMotionForArtist:@"Artist" album:@"Fixture Album"];
    HARNESS_AWAIT([[p.hero valueForKeyPath:@"clip.file"] isEqual:local]);
    // Even a delayed miss from the first page cannot replace the now-known URI with a title.
    identifierResult(nil, SGMotionIdentifierMiss);
    HARNESS_AWAIT([[waiting.hero valueForKeyPath:@"clip.file"] isEqual:local]);
    puts("album motion: both the direct lookup and the delayed title fallback open verified edition B");
}

static void checkMotionIdentifiers(SGMotionIdentifierOutcome outcome, BOOL moves) {
    headerRequests = [NSMutableArray array]; rowRequests = [NSMutableArray array];
    identifierResult = nil; rowResult = nil; headerResult = nil; lastPageCoverPersist = nil;
    Page p = makePage(solidDarkCover());
    __attribute__((objc_precise_lifetime)) UIViewController *owner = [UIViewController new];
    owner.restorationIdentifier = fixtureURI;
    owner.view = p.page;
    __attribute__((objc_precise_lifetime)) MotionRows *rows = [MotionRows new];
    UICollectionViewCell *cell = mountTrack(p, rows);
    NSString *credit = moves ? @"IU" : @"현지화된 이름";
    UIView *row = cell.contentView.subviews.firstObject.subviews.firstObject;
    ((UILabel *)row.subviews.lastObject.subviews.firstObject).text = credit;
    [p.hero playMotionForArtist:@"Artist" album:@"Fixture Album"];
    // The identifiers are asked first; naming no release, they leave the album to the title and the rows.
    if (!identifierResult) HARNESS_FAIL(@"No identifier lookup before the title search");
    void (^firstIdentifiers)(NSURL *, SGMotionIdentifierOutcome) = identifierResult;
    identifierResult = nil;
    HARNESS_CHECK(!headerResult);
    NSURL *clip = [NSURL fileURLWithPath:@"/fixture-identifiers.mov"];
    stillEditionFile = moves ? clip : nil;
    firstIdentifiers(outcome == SGMotionIdentifierClip ? clip : nil, outcome);
    if (!SGMotionIdentifierPermitsTitleFallback(outcome)) {
        NSURL *selected = [p.hero valueForKeyPath:@"clip.file"];
        HARNESS_CHECK(!headerResult && (moves ? [clip isEqual:selected] : !selected));
        NSLog(@"[harness] PASS identifier outcome %ld, motion %d", (long)outcome, moves);
        return;
    }
    HARNESS_CHECK(headerResult);
    HARNESS_CHECK(lastPageCoverPersist != nil && lastPageCoverPersist.boolValue == (outcome != SGMotionIdentifierMetadataUnavailable));
    headerResult(nil);
    [cell layoutSubviews]; [cell layoutIfNeeded];
    HARNESS_CHECK([rowRequests.lastObject[0] isEqual:credit] && (rowResult != nil) == moves);
    if (moves) rowResult(clip);
    NSURL *selected = [p.hero valueForKeyPath:@"clip.file"];
    HARNESS_CHECK(moves ? [clip isEqual:selected] : !selected);
}

static void checkLateURIWithoutClip(void) {
    headerRequests = [NSMutableArray array]; rowRequests = [NSMutableArray array];
    identifierResult = nil; rowResult = nil; headerResult = nil;
    Page p = makePage(solidDarkCover());
    NSURL *clip = [NSURL fileURLWithPath:@"/fixture-late-uri.mov"];
    // First pass has no albumURI and yields no clip.
    [p.hero playMotionForArtist:@"Artist" album:@"Fixture Album"];
    HARNESS_CHECK(!identifierResult && headerResult);
    headerResult(nil); headerResult = nil;
    HARNESS_CHECK(![p.hero valueForKeyPath:@"clip.file"]);
    // Late albumURI arrives on the same page with no clip shown: identifiers run once.
    __attribute__((objc_precise_lifetime)) UIViewController *lateOwner = [UIViewController new];
    lateOwner.restorationIdentifier = fixtureURI;
    lateOwner.view = p.page;
    [p.hero playMotionForArtist:@"Artist" album:@"Fixture Album"];
    if (!identifierResult) HARNESS_FAIL(@"Late albumURI with no displayed clip must trigger identifier lookup");
    void (^lateIdentifiers)(NSURL *, SGMotionIdentifierOutcome) = identifierResult;
    identifierResult = nil;
    // Repeating with the same URI while still having no clip must not re-trigger identifiers.
    [p.hero playMotionForArtist:@"Artist" album:@"Fixture Album"];
    HARNESS_CHECK(!identifierResult);
    lateIdentifiers(clip, SGMotionIdentifierClip);
    HARNESS_CHECK([[p.hero valueForKeyPath:@"clip.file"] isEqual:clip]);
    NSLog(@"[harness] PASS late albumURI without clip triggers identifier lookup once");
}
#endif

static void checkMotionRow(void) {
    headerRequests = [NSMutableArray array]; rowRequests = [NSMutableArray array];
    __attribute__((objc_precise_lifetime)) MotionRows *rows = [MotionRows new];
    Page p = makePage(solidDarkCover()), other = makePage(solidDarkCover());
    NSString *f1 = @"F1 The Album";
    NSURL *file = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"fixture.mov"]];
    [p.hero playMotionForArtist:f1 album:f1];
    headerResult(nil);
    UICollectionViewCell *foreign = mountTrack(other, rows);
    [foreign layoutSubviews];
    HARNESS_CHECK(!rowRequests.count);
    UICollectionViewCell *cell = mountTrack(p, rows);
    [cell layoutSubviews];
    [cell layoutIfNeeded];
    HARNESS_CHECK(([rowRequests isEqual:@[@[@"Don Toliver, Doja Cat", f1, @"Lose My Mind (feat. Doja Cat)"]]]));
    rowResult(file);
    __attribute__((objc_precise_lifetime)) UIViewController *lateOwner = [UIViewController new];
    lateOwner.view = p.page;
    lateOwner.restorationIdentifier = fixtureURI;
    [p.hero playMotionForArtist:f1 album:f1]; [cell layoutSubviews];
    HARNESS_CHECK([[p.hero valueForKeyPath:@"clip.file"] isEqual:file] && rowRequests.count == 1);
    // A separate page whose list (including its one and only cell) settled before the header.
    Page first = makePage(solidDarkCover());
    cell = mountTrack(first, rows);
    UICollectionView *list = (id)cell.superview;
    UILabel *creditLabel = nil;
    UIView *row = cell.contentView.subviews.firstObject.subviews.firstObject;
    creditLabel = (id)row.subviews.lastObject.subviews.firstObject;
    __block BOOL committed = NO;
    [list performBatchUpdates:^{
        [first.hero playMotionForArtist:f1 album:f1]; headerResult(nil);
        [cell layoutSubviews]; // the index path is valid but this is still the prior batch's content
        HARNESS_CHECK(rowRequests.count == 1);
        creditLabel.text = @"현지화된 이름";
        [cell layoutSubviews];
        HARNESS_CHECK(rowRequests.count == 1);
    } completion:^(BOOL finished) { committed = YES; }];
    HARNESS_AWAIT(committed);
    [cell layoutSubviews]; [cell layoutIfNeeded];
    HARNESS_CHECK([rowRequests.lastObject[0] isEqual:@"현지화된 이름"]);
    creditLabel.text = @"Ed Sheeran";
    ((UILabel *)row.subviews.firstObject.subviews.firstObject).text = @"Drive";
    [cell layoutSubviews]; [cell layoutIfNeeded];
    HARNESS_CHECK(([rowRequests.lastObject isEqual:@[@"Ed Sheeran", f1, @"Drive"]]));
    HARNESS_CHECK(rowSearches == 2); // one for each missed header, not one per row
    [first.hero playMotionForArtist:@"Singer" album:@"Last"]; headerResult(nil);
    rowResult(file); // the F1 reply is now stale
    HARNESS_CHECK(![first.hero valueForKeyPath:@"clip.file"]);

    Page hits = makePage(solidDarkCover());
    cell = mountTrack(hits, rows);
    [hits.hero playMotionForArtist:@"A" album:@"Greatest Hits"]; headerResult(file);
    [cell layoutSubviews]; // A's header hit; its track list still belongs to this page
    NSUInteger searches = rowSearches;
    [hits.hero playMotionForArtist:@"B" album:@"Greatest Hits"]; headerResult(nil);
    [cell layoutSubviews]; [cell layoutIfNeeded];
    if (rowSearches != searches) rowResult(file); // the outgoing row would select A
    HARNESS_CHECK(![hits.hero valueForKeyPath:@"clip.file"] && rowSearches == searches);

    Page moved = makePage(solidDarkCover());
    [moved.page addSubview:cell.superview.superview]; // a new header with the outgoing track collection
    [moved.hero playMotionForArtist:f1 album:f1]; headerResult(nil);
    [cell layoutSubviews]; [cell layoutIfNeeded];
    HARNESS_CHECK(rowSearches == searches && ![moved.hero valueForKeyPath:@"clip.file"]);

    Page listFirst = makePage(solidDarkCover());
    cell = mountTrack(listFirst, rows);
    [cell layoutSubviews];
    [listFirst.hero playMotionForArtist:f1 album:f1]; headerResult(nil);
    [cell layoutSubviews]; [cell layoutIfNeeded]; rowResult(file);
    HARNESS_CHECK([[listFirst.hero valueForKeyPath:@"clip.file"] isEqual:file]);

    Page limit = makePage(solidDarkCover());
    cell = mountTrack(limit, rows);
    creditLabel = (id)cell.contentView.subviews.firstObject.subviews.firstObject.subviews.lastObject.subviews.firstObject;
    NSUInteger before = rowRequests.count;
    [limit.hero playMotionForArtist:f1 album:f1]; headerResult(nil);
    for (NSUInteger i = 0; i < 8; i++) {
        creditLabel.text = [NSString stringWithFormat:@"Outgoing %lu", (unsigned long)i];
        [cell layoutSubviews]; [cell layoutIfNeeded]; [cell layoutSubviews];
    }
    creditLabel.text = @"Ed Sheeran"; [cell layoutSubviews]; [cell layoutIfNeeded];
    HARNESS_CHECK(rowRequests.count == before + 8 && ![limit.hero valueForKeyPath:@"clip.file"]);
    searches = rowSearches;
    Page still = makePage(solidDarkCover());
    [still.hero playMotionForArtist:@"Artist" album:@"Known Still"]; headerResult(nil);
    cell = mountTrack(still, rows);
    [cell layoutSubviews]; [cell layoutIfNeeded];
    HARNESS_CHECK(![still.hero valueForKeyPath:@"clip.file"] && rowSearches == searches);
    puts("album motion: header hit, one owned row after miss, both arrival orders and stale reply passed");
}

void SGRAlbumTestPoster(NSURL *file, void (^done)(UIImage *)) {
#if !SGR_COVER_BASELINE
    if (controlledOpening) { openingPoster = [done copy]; return; }
    if ([NSProcessInfo.processInfo.arguments containsObject:@"tall-window"]) {
        done([[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(96, 128)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
            fill(context.CGContext, CGRectMake(0, 0, 96, 128), 0, 1, 0);
        }]);
        return;
    }
    if (tallPageTest()) { done(solidRedCover()); return; }
#endif
    // Each real showMotion: asks for its clip's poster when adaptive cover is on.
    if (!stillTest()) { SGMotionPoster(file, done); return; }
    [posters addObject:[done copy]];
}

BOOL SGRAlbumTestStillRead(UIImage *image, void (^done)(SGRCoverReading *)) {
    if (!stillTest()) return SGRCoverRead(image, done);
    // A real reading of the red fixture, delivered now or held across an album change.
    SGRCoverReading *reading = redReading;
    void (^reply)(void) = ^{ done(reading); };
    if (holdStillReading) [stillReplies addObject:[reply copy]];
    else reply();
    return YES;
}

// Model address reuse without relying on malloc: discard only the address prefix, keep every other draw-key input.
@interface CoverReusedAddressCache : NSCache @end
@implementation CoverReusedAddressCache
- (id)reusedKey:(NSString *)key {
    if (![NSProcessInfo.processInfo.arguments containsObject:@"cache-reuse"]) return key;
    NSRange space = [key rangeOfString:@" "];
    HARNESS_CHECK(space.location != NSNotFound);
    return [key substringFromIndex:space.location];
}
- (id)objectForKey:(id)key { return [super objectForKey:[self reusedKey:key]]; }
- (void)setObject:(id)object forKey:(id)key cost:(NSUInteger)cost {
    [super setObject:object forKey:[self reusedKey:key] cost:cost];
}
@end

static NSCache *installedCache;
NSCache *SGRAlbumTestRenderCache(void) { return installedCache = [CoverReusedAddressCache new]; }

static BOOL fieldIsBlue(Page p) {
    CGFloat r, g, b, a;
    [fieldColorOf(p) getRed:&r green:&g blue:&b alpha:&a];
    return b > r + 0.15 && b > g + 0.15;
}

static BOOL fieldIsRed(Page p) {
    CGFloat r, g, b, a;
    [fieldColorOf(p) getRed:&r green:&g blue:&b alpha:&a];
    return r > b + 0.15 && r > g + 0.15;
}

static void startAlbumA(Page p) {
    [p.hero playMotionForArtist:@"Fixture" album:@"A"];
    HARNESS_CHECK(HarnessRunUntil(^BOOL {
        return ((CALayer *)[p.hero valueForKeyPath:@"clip.layer"]).opacity == 1;
    }));
}

static void startAlbumB(Page p) {
    p.source.image = flatSleeve(0.10, 0.20, 0.85, 0.6);
    [p.hero playMotionForArtist:@"Fixture" album:@"B"];
    if (!HarnessRunUntil(^BOOL { return fieldIsBlue(p); }))
        HARNESS_FAIL(@"still ownership: B without a clip did not receive its blue cover colour");
}

static id takeReply(NSMutableArray *pending) {
    HARNESS_CHECK(pending.count > 0);
    id reply = pending.firstObject;
    [pending removeObjectAtIndex:0];
    return reply;
}

static void checkStillOwnership(void) {
    clipFile = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"album-cover-test-A.mov"]];
    redPoster = solidRedCover();
    redReading = readingOf(redPoster);
    posters = [NSMutableArray new];
    stillReplies = [NSMutableArray new];
    // Already-installed A still must stop colouring the page when B has no replacement clip.
    Page p = makePage(solidDarkCover());
    startAlbumA(p);
    void (^poster)(UIImage *) = takeReply(posters);
    poster(redPoster);
    HARNESS_AWAIT(fieldIsRed(p));
    startAlbumB(p);

    // Each async boundary, first A -> B (no clip), then A -> B -> A with the very same URL object.
    // The latter distinguishes album ownership from URL identity.
    for (NSNumber *readStage in @[@NO, @YES]) {
        for (NSNumber *returnToA in @[@NO, @YES]) {
            [posters removeAllObjects];
            [stillReplies removeAllObjects];
            holdStillReading = readStage.boolValue;
            p = makePage(solidDarkCover());
            startAlbumA(p);
            poster = takeReply(posters);
            void (^oldReply)(void);
            if (holdStillReading) {
                poster(redPoster);
                oldReply = takeReply(stillReplies);
            } else {
                oldReply = ^{ poster(redPoster); };
            }
            startAlbumB(p);
            if (returnToA.boolValue) startAlbumA(p);
            oldReply();
            if (!fieldIsBlue(p))
                HARNESS_FAIL(@"still ownership: late %@ from A recoloured %@ red",
                             readStage.boolValue ? @"reading" : @"poster", returnToA.boolValue ? @"a later A lifetime" : @"B without a clip");
            if (returnToA.boolValue) {
                // The current request is still accepted; rejecting all stills would not pass.
                holdStillReading = NO;
                void (^current)(UIImage *) = takeReply(posters);
                current(redPoster);
                HARNESS_AWAIT(fieldIsRed(p));
            }
        }
    }
    NSLog(@"[harness] PASS still ownership: installed and late A stills cannot colour B without a clip; both async stages reject a prior A lifetime and accept the current one");
}

static void checkRenderCacheReuse(void) {
    UIImage *second = fixture(^(CGContextRef c, CGFloat side) {
        CGContextTranslateCTM(c, side, 0);
        CGContextScaleCTM(c, -1, 1);
        [colourfulCover() drawInRect:CGRectMake(0, 0, side, side)];
    });
    __weak UIImage *expired;
    Page p;
    @autoreleasepool {
        UIImage *first = colourfulCover();
        expired = first;
        p = makePage(first);
        (void)readingOf(first);
        HARNESS_AWAIT(renderOf(p.hero).contents != nil);
        // Same dimensions, page colour and geometry, different pixels at the sharp boundary.
        HARNESS_CHECK([readingOf(first).pageColor isEqual:readingOf(second).pageColor]);
        p.source.image = second;
    }
    (void)readingOf(second);
    HARNESS_AWAIT(!expired && renderOf(p.hero).contents != nil);
    NSData *drawn = pixelsOfImage((__bridge CGImageRef)renderOf(p.hero).contents);
    const uint8_t *corner = drawn.bytes;
    // The mirrored fixture starts blue (0.15, 0.20, 0.85), not the expired fixture's magenta.
    if (corner[0] > 80 || corner[1] > 80 || corner[2] < 180)
        HARNESS_FAIL(@"render cache reuse: new cover received expired magenta pixels %d,%d,%d", corner[0], corner[1], corner[2]);
    NSLog(@"[harness] PASS render cache reuse: expired source address and identical draw inputs cannot return its transition to a different cover");
}

static BOOL matchesReading(UIColor *field, UIColor *read) {
    return [field isEqual:read] || [field isEqual:SGRFieldColorFor(read)];
}

// The hero's picture drawn for the cover's final reading, the page's field in the read colour.
static void awaitDrawn(NSString *name, Page p, UIImage *cover) {
    UIColor *page = readingOf(cover).pageColor;
    if (!HarnessRunUntil(^BOOL { return renderOf(p.hero).contents && matchesReading(fieldOf(p).overrideColor, page); }))
        HARNESS_FAIL(@"%@: no picture drawn (%@) or the field not given the read colour (%@, read %@)", name,
                     renderOf(p.hero).contents ? @"drawn" : @"none", fieldOf(p).overrideColor, page);
    // The last of the pixel reading's and the final reading's pictures.
    HARNESS_AWAIT([(SGRCoverReading *)[p.hero valueForKey:@"coverReading"] final] &&
        [[installedCache objectForKey:[p.hero valueForKey:@"renderKey"]] valueForKey:@"image"] != nil &&
        renderOf(p.hero).contents == (__bridge id)[(UIImage *)[[installedCache objectForKey:[p.hero valueForKey:@"renderKey"]] valueForKey:@"image"] CGImage]);
}

// The hero's picture checked against the cover drawn where the hero lays it out, the top square of the hero.
static void checkCover(NSString *name, UIImage *cover, CGFloat sharpFrom, CGFloat sharpTo, CGFloat edgeFraction) {
    Page p = makePage(cover);
    // The field asked for the read colour; what it paints for it is measured off the page below.
    awaitDrawn(name, p, cover);
    CALayer *render = renderOf(p.hero);
    CGImageRef drawn = (__bridge CGImageRef)render.contents;
    size_t wide = CGImageGetWidth(drawn), minWide = (size_t)lround(kWidth * kRenderScale);
    if (wide < minWide)
        HARNESS_FAIL(@"%@: rendered %zu px wide (expected at least %zu px at %.0fx)", name, wide, minWide, kRenderScale);
    CGFloat scale = wide / kWidth, top = CGRectGetMinY(render.frame), side = MIN(kWidth, kHeroHeight);
    size_t high = (size_t)lround(kHeroHeight * scale), topRow = (size_t)lround(top * scale);
    if (fabs(CGRectGetMaxY(render.frame) - kHeroHeight) > 0.01 || CGImageGetHeight(drawn) != high - topRow)
        HARNESS_FAIL(@"%@: drawn %zux%zu over %@ of a %.0fx%.0f hero", name, wide, CGImageGetHeight(drawn), NSStringFromCGRect(render.frame), kWidth, kHeroHeight);
    // Above the drawing the hero shows the cover itself: the drawing begins where the spec lets the cover stop being sharp.
    if (top < sharpFrom * side - 0.5 || top > sharpTo * side + 0.5)
        HARNESS_FAIL(@"%@: the cover is drawn over from %.1fpt, not from %.1f to %.1f", name, top, sharpFrom * side, sharpTo * side);
    // The hero as it shows, from the top: the cover where the hero lays it out, the top square, then the drawing.
    NSMutableData *source = pixels(wide, high, scale, ^(CGContextRef c) {
        CGContextClipToRect(c, CGRectMake(0, 0, kWidth, side));
        [cover drawInRect:CGRectMake(0, 0, side, side)];
    });
    NSMutableData *shown = [source mutableCopy];
    NSData *drawing = pixelsOfImage(drawn);
    memcpy((uint8_t *)shown.mutableBytes + topRow * wide * 4, drawing.bytes, drawing.length);
    // At the drawing's top the cover's own pixels, and below no step from row to row of more than 10 levels on average,
    // and the page's colour along the bottom.
    if (rowDifference(shown, source, wide, topRow) > 2) HARNESS_FAIL(@"%@: the drawing's first row is not the cover's", name);
    double steepest = 0;
    for (size_t row = MAX(topRow, 1); row < high; row++) steepest = MAX(steepest, rowStep(shown, wide, row));
    // Opaque everywhere, so nothing under it (the system's extension of the cover, the field) shows through a gap, and
    // across the cover's bottom edge, kEdgeSpan either side of it, no step over kEdgeStep: no line where it ends.
    const uint8_t *drawnPixels = drawing.bytes;
    for (size_t i = 3; i < drawing.length; i += 4)
        if (drawnPixels[i] != 255) HARNESS_FAIL(@"%@: the drawing is not opaque at row %zu", name, topRow + i / 4 / wide);
    static const CGFloat kEdgeSpan = 24, kEdgeStep = 0.02;
    size_t edgeRow = (size_t)lround(side * scale), edgeFrom = MAX(topRow + 1, (size_t)lround((side - kEdgeSpan) * scale));
    double edgeSteepest = 0;
    for (size_t row = edgeFrom; row < MIN(high, edgeRow + (size_t)lround(kEdgeSpan * scale)); row++)
        edgeSteepest = MAX(edgeSteepest, luminanceStep(shown, wide, row));
    if (edgeSteepest > kEdgeStep) HARNESS_FAIL(@"%@: luminance step %.4f across the cover's bottom edge (limit 0.02)", name, edgeSteepest);
    // Measure the actual layer composition around the fixture's edge through the square's extension.
    // The scanned sleeve's hard edge is at 94%, not at the square's bottom; include its blurred lead-in too.
    // Other fixtures test the square bottom. The earlier title scrim is not a cover-edge discontinuity.
    NSData *composite = pixels(wide, high, scale, ^(CGContextRef c) { [p.hero.layer renderInContext:c]; });
    double compositeStep = 0;
    for (size_t row = MAX(topRow + 1, (size_t)lround((side * edgeFraction - kEdgeSpan) * scale)); row < high; row++)
        compositeStep = MAX(compositeStep, luminanceStep(composite, wide, row));
    if (compositeStep > kEdgeStep) HARNESS_FAIL(@"%@: composited edge luminance step %.4f (limit 0.02)", name, compositeStep);
    if (steepest > 10) HARNESS_FAIL(@"%@: a step of %.1f levels between rows under the sharp end", name, steepest);
    // The page under the hero's foot, its field painted as the redesign paints it: the drawing's bottom row is the colour
    // the field shows just under the hero, and the hero with its gradients over it meets that with no seam (on the phone
    // Adele's 21 ended in #0D0D0D on a #000000 page). The field alone is rendered: on the Mac a rendered gradient's
    // colours go through another colour space, so the hero's are composited below as Core Animation blends them.
    static const CGFloat kUnderHero = 4, kSeamLevels = 2;
    size_t under = (size_t)lround(kUnderHero * scale);
    NSData *onPage = pixels(wide, high + under, scale, ^(CGContextRef c) { [fieldOf(p).layer renderInContext:c]; });
    const uint8_t *field = (const uint8_t *)onPage.bytes + (high + under - 1) * wide * 4;
    const uint8_t *bar = (const uint8_t *)onPage.bytes + (size_t)(44 * scale) * wide * 4;
#if SGR_COVER_BASELINE
    CGFloat alpha = CGColorGetAlpha(SGRSecondary().CGColor);
#else
    CGFloat alpha = CGColorGetAlpha(SGRPageSecondary().CGColor);
#endif
    uint8_t secondary[3];
    for (int i = 0; i < 3; i++) secondary[i] = lround(field[i] + alpha * (255 - field[i]));
    double navContrast = 1.05 / (luminance(bar) + .05);
    double trackContrast = (luminance(secondary) + .05) / (luminance(field) + .05);
    if (bar[3] != 255 || field[3] != 255 || navContrast < 8 || trackContrast < 4.5)
        HARNESS_FAIL(@"%@: field contrast under navigation %.2f, secondary track ink %.2f", name, navContrast, trackContrast);
    const uint8_t *bottom = (const uint8_t *)shown.bytes + (high - 1) * wide * 4;
    for (size_t x = 0; x < wide; x += 7) {
        for (int c = 0; c < 3; c++) {
            if (abs(bottom[x * 4 + c] - field[x * 4 + c]) > kSeamLevels)
                HARNESS_FAIL(@"%@: the bottom row at %zu is %d,%d,%d, not the page's colour %d,%d,%d under it", name, x, bottom[x * 4],
                             bottom[x * 4 + 1], bottom[x * 4 + 2], field[x * 4], field[x * 4 + 1], field[x * 4 + 2]);
        }
    }
    // The title's area as the hero draws it: the picture with every gradient over it composited in sRGB as Core
    // Animation blends a layer's alpha (a snapshot on the Mac draws a gradient's colours through another colour space).
    // The title scrim lies on the dissolving surface, in the hero's coordinates at rest.
    size_t titleRow = (size_t)lround((kHeroHeight - SGRHeaderInfoTitleRise) * scale), count = 0, light = 0;
    UIView *surface = [p.hero valueForKey:@"content"];
    for (CALayer *layer in [p.hero.layer.sublayers arrayByAddingObjectsFromArray:surface.layer.sublayers]) {
        if (![layer isKindOfClass:CAGradientLayer.class] || layer.hidden || layer.zPosition < renderOf(p.hero).zPosition) continue;
        compositeGradient((CAGradientLayer *)layer, shown, wide, high, scale);
    }
    double seam = 0;
    for (size_t x = 0; x < wide; x++) {
        for (int c = 0; c < 3; c++) seam += abs(bottom[x * 4 + c] - field[x * 4 + c]);
    }
    seam /= wide * 3;
    if (seam > kSeamLevels)
        HARNESS_FAIL(@"%@: a seam of %.1f levels where the hero meets the page under it (%d,%d,%d over %d,%d,%d mid-row)", name, seam,
                     bottom[wide / 2 * 4], bottom[wide / 2 * 4 + 1], bottom[wide / 2 * 4 + 2], field[wide / 2 * 4], field[wide / 2 * 4 + 1],
                     field[wide / 2 * 4 + 2]);
    for (size_t row = titleRow; row < high; row++) {
        const uint8_t *pixel = (const uint8_t *)shown.bytes + row * wide * 4;
        for (size_t x = 0; x < wide; x++, pixel += 4, count++) light += SGRLabFromRGB8(pixel).L > 0.58;
    }
    if (light > count / 10) HARNESS_FAIL(@"%@: %.0f%% of the title's area over L 0.58", name, 100.0 * light / count);
    NSLog(@"[harness] %@: sharp to %.1fpt (%.0f%%), row step %.1f/255; edge luminance step %.4f, composited %.4f (limit 0.02); "
          @"%.1f%% of title over L 0.58; page %d,%d,%d under the hero, seam %.1f/255",
          name, top, 100 * top / side, steepest, edgeSteepest, compositeStep, 100.0 * light / count, field[0], field[1], field[2], seam);
}

// Adele's 21 on the phone: a black-and-white portrait whose page colour, a low grey, the AMOLED rule paints black. The
// fixture is that case only if it reads such a grey and a layer shows it black.
static void checkDarkPortrait(void) {
    UIImage *portrait = darkPortraitCover();
    UIColor *read = readingOf(portrait).pageColor;
    CGFloat r, g, b, a;
    [read getRed:&r green:&g blue:&b alpha:&a];
    if (r <= 0.01 || r > 0.10 || fabs(r - g) > 0.01 || fabs(g - b) > 0.01)
        HARNESS_FAIL(@"dark portrait: read %.3f %.3f %.3f, not a low grey like Adele's 21 (#0D0C0C)", r, g, b);
    if (CGColorGetComponents(paintedColour(read).CGColor)[0] != 0)
        HARNESS_FAIL(@"dark portrait: a layer keeps the low grey; the AMOLED rule (SGRAmoled.x) is not in the build");
    checkCover(@"dark portrait", portrait, 0.60, 0.90, 1);
}

// A cover dissolving into the page under it as the page draws the two (the field, the hero and its gradients), at
// kRenderScale, from `from` points (under the status bar's scrim, the cover above it flat) to kUnder points below the
// hero: every channel smooth (dissolve-profile.h), the hero's last row the field's first. The hero is the cover's
// square, as a full-bleed page lays it out: under a taller one the system's extension of the cover
// (UIBackgroundExtensionView) draws nothing on the Mac. Given `page` (the setting off), the page is that colour, far
// from the cover, as a cover whose foot is not its body gets, and the title's area shows at most kTitleCover of the
// cover; without (on), the page has the cover's read colour. YES when a channel changed enough to be checked for a crease.
static BOOL checkSmoothDissolve(NSString *name, UIImage *cover, CGFloat from, UIColor *page) {
    static const CGFloat kUnder = 24, kSeamLevels = 2, kTitleCover = 0.18;
    BOOL adaptive = !page;
    Page p = makePage(cover);
    CGFloat side = kWidth;
    [p.hero setValue:@(side) forKey:@"restHeight"];
    p.hero.frame = CGRectMake(0, 0, kWidth, side);
    [p.hero layoutIfNeeded];
    if (adaptive) {
        awaitDrawn(name, p, cover);
    } else {
        HARNESS_AWAIT(![fieldColorOf(p) isEqual:SGRNeutralField()]);
        fieldOf(p).overrideColor = page;
        [p.page layoutIfNeeded];
        HARNESS_CHECK(!renderOf(p.hero));
    }
    size_t wide = (size_t)lround(kWidth * kRenderScale), high = (size_t)lround((side + kUnder) * kRenderScale);
    size_t top = (size_t)lround(from * kRenderScale), foot = (size_t)lround(side * kRenderScale) - top;
    size_t title = (size_t)lround((side - SGRHeaderInfoTitleRise) * kRenderScale) - top, n = high - top;
    NSData *drawn = pixels(wide, high, kRenderScale, ^(CGContextRef c) { [p.page.layer renderInContext:c]; });
    const uint8_t *bytes = drawn.bytes;
    NSMutableData *levels = [NSMutableData dataWithLength:n * sizeof(double)];
    double *v = levels.mutableBytes, widest = 0, titleCover = 0;
    BOOL creased = NO;
    NSMutableString *measured = [NSMutableString string];
    for (int c = 0; c < 3; c++) {
        for (size_t row = 0; row < n; row++) {
            double sum = 0;
            for (size_t x = 0; x < wide; x++) sum += bytes[((row + top) * wide + x) * 4 + c];
            v[row] = sum / wide;
        }
        DissolveProfile m;
        NSString *defect = dissolveDefect(v, n, kRenderScale, &m);
        if (defect) HARNESS_FAIL(@"%@ (%@): %c %@", name, adaptive ? @"on" : @"off", "RGB"[c], defect);
        double seam = fabs(v[foot] - v[foot - 1]);
        if (seam > kSeamLevels)
            HARNESS_FAIL(@"%@ (%@): %c steps %.1f levels where the hero meets the page", name, adaptive ? @"on" : @"off", "RGB"[c], seam);
        creased |= fabs(m.total) >= kDissolveCreaseLevels;
        if (fabs(m.total) > widest) {
            widest = fabs(m.total);
            titleCover = fabs(v[title] - v[n - 1]) / widest;
        }
        [measured appendFormat:@" %c %+.0f levels, steepest %.2f a row, turn %.0f%%;", "RGB"[c], m.total, m.steepest, 100 * m.crease];
    }
    if (!adaptive && titleCover > kTitleCover)
        HARNESS_FAIL(@"%@ (off): the title's area shows %.0f%% of the cover (limit %.0f%%)", name, 100 * titleCover, 100 * kTitleCover);
    NSLog(@"[harness] dissolve %@ (%@):%@ title's top %.0f%% cover", name, adaptive ? @"on" : @"off", measured, 100 * titleCover);
    return creased;
}

// The plain full-bleed hero on the page color its field reads off each cover, scrolled in the page's own list.
static void checkEdges(UIWindow *window) {
    [edgeCovers() enumerateKeysAndObjectsUsingBlock:^(NSString *name, UIColor *color, BOOL *stop) {
        Page p = makePage(edgeCover(color));
        p.page.traitOverrides.displayScale = kEdgeScale;
        HARNESS_AWAIT(fieldOf(p).paletteColor);
        UIScrollView *list = [[UIScrollView alloc] initWithFrame:p.page.bounds];
        list.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
        list.contentSize = CGSizeMake(kWidth, 2 * p.page.bounds.size.height);
        [p.page addSubview:list];
        [list addSubview:p.hero];
        [window addSubview:p.page];
        [p.hero layoutIfNeeded];
        for (size_t i = 0; i < sizeof kEdgeScrolls / sizeof *kEdgeScrolls; i++) {
            list.contentOffset = CGPointMake(0, kEdgeScrolls[i]);
            checkHeroEdges([@"album " stringByAppendingString:name], p.hero, color, fieldColorOf(p), kEdgeScrolls[i]);
        }
        [p.page removeFromSuperview];
    }];
}

// The light sleeve drawn picture-aware, its title scrim on, its square hero pulled down until the foot is well inside
// the field's lower shade, then let go. Pulled, the page's rows just
// above and just below the foot are the same colour, the field under the foot darker than at rest (so the foot is in
// the fade), and at most 10% of the title's area (the hero's last SGRHeaderInfoTitleRise) over L 0.58; let go, the
// page is drawn as before the pull.
static void checkPulledFoot(void) {
    static const CGFloat kUnder = 24, kSeamLevels = 2, kTitleL = 0.58, kTitleShare = 0.9;
    static const CGFloat kPulls[] = {0, 160, 300, 0};
    UIImage *cover = solidLightCover();
    Page p = makePage(cover);
    CGFloat side = kWidth;
    [p.hero setValue:@(side) forKey:@"restHeight"];
    p.hero.frame = CGRectMake(0, 0, kWidth, side);
    [p.hero layoutIfNeeded];
    awaitDrawn(@"pulled", p, cover);
    double scrim = [[p.hero valueForKey:@"scrimAlpha"] doubleValue];
    if (scrim <= 0) HARNESS_FAIL(@"pulled: the light sleeve's title needs no scrim (alpha %.2f); nothing to check", scrim);
    size_t wide = (size_t)lround(kWidth * kRenderScale);
    NSData *rest = nil;
    double restBelow = 0;
    NSMutableString *measured = [NSMutableString string];
    for (size_t i = 0; i < sizeof kPulls / sizeof *kPulls; i++) {
        CGFloat pull = kPulls[i], foot = side + pull;
        p.hero.frame = CGRectMake(0, 0, kWidth, foot);
        [p.hero layoutIfNeeded];
        size_t footRow = (size_t)lround(foot * kRenderScale), high = (size_t)lround((foot + kUnder) * kRenderScale);
        NSData *drawn = pixels(wide, high, kRenderScale, ^(CGContextRef c) { [p.page.layer renderInContext:c]; });
        const uint8_t *bytes = drawn.bytes;
        double above[3] = {0}, below[3] = {0}, seam = 0;
        for (size_t x = 0; x < wide; x++) {
            for (int c = 0; c < 3; c++) {
                above[c] += bytes[((footRow - 1) * wide + x) * 4 + c] / (double)wide;
                below[c] += bytes[(footRow * wide + x) * 4 + c] / (double)wide;
            }
        }
        for (int c = 0; c < 3; c++) seam = MAX(seam, fabs(above[c] - below[c]));
        size_t light = 0, count = 0;
        for (size_t row = footRow - (size_t)lround(SGRHeaderInfoTitleRise * kRenderScale); row < footRow; row++) {
            const uint8_t *pixel = bytes + row * wide * 4;
            for (size_t x = 0; x < wide; x++, pixel += 4, count++) light += SGRLabFromRGB8(pixel).L > kTitleL;
        }
        double brightest = MAX(below[0], MAX(below[1], below[2]));
        [measured appendFormat:@" pull %.0f: above %.1f,%.1f,%.1f below %.1f,%.1f,%.1f, title %.1f%% over L %.2f;", pull, above[0], above[1],
                               above[2], below[0], below[1], below[2], 100.0 * light / count, kTitleL];
        if (seam > kSeamLevels)
            HARNESS_FAIL(@"pulled %.0fpt: the hero's foot is %.1f levels from the field under it (%.1f,%.1f,%.1f over %.1f,%.1f,%.1f)", pull, seam,
                         above[0], above[1], above[2], below[0], below[1], below[2]);
        if (light > count * (1 - kTitleShare))
            HARNESS_FAIL(@"pulled %.0fpt: %.1f%% of the title's area over L %.2f", pull, 100.0 * light / count, kTitleL);
        if (!rest) {
            rest = drawn;
            restBelow = brightest;
        } else if (pull == 0) {
            for (size_t row = 0; row < high; row++) {
                int difference = rowDifference(drawn, rest, wide, row);
                if (difference > 1) HARNESS_FAIL(@"let go: row %zu is drawn %d levels from before the pull", row, difference);
            }
        } else if (pull == kPulls[2] && !(brightest < restBelow && brightest >= 0.79 * restBelow)) {
            HARNESS_FAIL(@"pulled %.0fpt: expected shade retaining the cover color (%.1f, %.1f at rest)", pull, brightest, restBelow);
        }
    }
    NSLog(@"[harness] PASS pulled foot, scrim %.2f:%@ let go, drawn as before", scrim, measured);
}
#endif

@interface _TtC11LiquidGlass12GradientView : UIView @end
@implementation _TtC11LiquidGlass12GradientView @end

@interface FixtureHeaderNavigationBar : UIView
@property (nonatomic, strong) UIView *pendingWash;
@end
@implementation FixtureHeaderNavigationBar
- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.pendingWash) {
        [self insertSubview:self.pendingWash atIndex:0];
        self.pendingWash = nil;
    }
}
@end

static void checkBarWash(UIView *page) {
    UIView *host = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 390, 121)];
    host.traitOverrides.displayScale = kRenderScale;
    [page addSubview:host];
    FixtureHeaderNavigationBar *bar = [[FixtureHeaderNavigationBar alloc] initWithFrame:host.bounds];
    bar.accessibilityIdentifier = @"CreativeWorkPlatform.HeaderNavigationBar";
    [host addSubview:bar];
    UIView *direct = [[_TtC11LiquidGlass12GradientView alloc] initWithFrame:bar.bounds];
    direct.backgroundColor = UIColor.redColor;
    [bar addSubview:direct];
    UIView *wrapper = [[UIView alloc] initWithFrame:bar.bounds];
    [bar addSubview:wrapper];
    UILabel *title = [UILabel new];
    title.text = @"After Hours";
    [bar addSubview:title];
    UIButton *back = [UIButton new];
    [bar addSubview:back];
    [page setNeedsLayout];
    [page layoutIfNeeded];
    HARNESS_CHECK(direct.layer.mask && CGRectIsEmpty(direct.layer.mask.bounds));
    [direct removeFromSuperview];
    UIView *late = [[_TtC11LiquidGlass12GradientView alloc] initWithFrame:bar.bounds];
    [wrapper addSubview:late];
    [wrapper setNeedsLayout];
    [wrapper layoutIfNeeded];
    HARNESS_CHECK(late.layer.mask && CGRectIsEmpty(late.layer.mask.bounds));
    UIView *replacement = [[_TtC11LiquidGlass12GradientView alloc] initWithFrame:bar.bounds];
    bar.pendingWash = replacement;
    [bar setNeedsLayout];
    [bar layoutIfNeeded];
    HARNESS_CHECK(replacement.superview == bar && replacement.layer.mask && CGRectIsEmpty(replacement.layer.mask.bounds));
    UIView *container = [[UIView alloc] initWithFrame:bar.bounds];
    container.accessibilityIdentifier = @"LiquidGlass.gradientContainer";
    bar.pendingWash = container;
    [bar setNeedsLayout];
    [bar layoutIfNeeded];
    HARNESS_CHECK(container.superview == bar && container.layer.mask && CGRectIsEmpty(container.layer.mask.bounds));
    FixtureHeaderNavigationBar *other = [[FixtureHeaderNavigationBar alloc] initWithFrame:bar.bounds];
    other.accessibilityIdentifier = bar.accessibilityIdentifier;
    UIView *foreign = [[_TtC11LiquidGlass12GradientView alloc] initWithFrame:other.bounds];
    other.pendingWash = foreign;
    [other setNeedsLayout];
    [other layoutIfNeeded];
    HARNESS_CHECK(foreign.superview == other && !foreign.layer.mask && !foreign.hidden && foreign.alpha == 1);
    for (UIView *v in @[host, bar, back, title])
        HARNESS_CHECK(!v.hidden && v.alpha == 1 && !v.layer.mask && !v.accessibilityElementsHidden);
    [host removeFromSuperview];
    NSLog(@"[harness] PASS sticky album gradient: bar-only direct and container rebuilds, nested replacement concealed, title, back and foreign bar intact");
}

// Spotify's header rebuilt, through the page's own header pass (AlbumHeader.x's applyHeader): the cover element gone for
// one pass, then back with a replacement artwork view still under the lookup's 80pt on that pass. A picture landing in
// the retired view after either is not the hero's; the replacement's is once it has its size and its picture, on passes
// of its own that reach neither the header nor the page.
static void checkRebuiltUndersized(void) {
    UIView *page = [[_TtC28CreativeWorkPlatform_PageKit24CreativeWorkTemplateView alloc] initWithFrame:CGRectMake(0, 0, kWidth, 874)];
    page.accessibilityIdentifier = @"CreativeWorkPlatform.CreativeWorkTemplateView";
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kWidth, 486)];
    header.accessibilityIdentifier = @"CreativeWorkPlatform.Components.UI.CreativeWorkHeader";
    [page addSubview:header];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(16, 334, 300, 25)];
    title.text = @"Hurry Up Tomorrow";
    title.accessibilityIdentifier = @"CreativeWorkPlatform.Components.UI.TitleRow";
    [header addSubview:title];
    UIView *element = [[UIView alloc] initWithFrame:CGRectMake((kWidth - 248) / 2, 78, 248, 248)];
    element.accessibilityIdentifier = @"CreativeWorkPlatform.Components.UI.ArtWorkElement.WithCoverArt";
    [header addSubview:element];
    UIImageView *retired = [[UIImageView alloc] initWithFrame:element.bounds];
    retired.image = solidDarkCover();
    [element addSubview:retired];
    [page layoutIfNeeded];
    UIView *hero = nil;
    for (UIView *sub in header.subviews) {
        if ([NSStringFromClass(sub.class) isEqualToString:@"SGRAlbumHero"]) hero = sub;
    }
    HARNESS_CHECK(hero);
    UIImageView *picture = [hero valueForKey:@"picture"];
    HARNESS_CHECK(picture.image == retired.image);
    checkBarWash(page);

    // The element gone for one of the header's passes.
    [element removeFromSuperview];
    [page setNeedsLayout];
    [page layoutIfNeeded];
    UIImage *shown = picture.image;
    retired.image = solidLightCover();
    if (picture.image != shown) HARNESS_FAIL(@"a picture landing in the artwork view of a cover element gone for a pass replaced the hero's");

    // Back, rebuilt, its artwork view undersized on the header's pass.
    [retired removeFromSuperview];
    [header addSubview:element];
    UIImageView *replacement = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, 40, 40)];
    [element addSubview:replacement];
    [page setNeedsLayout];
    [page layoutIfNeeded];
    retired.image = solidRedCover();
    if (picture.image != shown) HARNESS_FAIL(@"a picture landing in the retired artwork view replaced the hero's");

    // Sized and filled on its own passes.
    replacement.frame = element.bounds;
    [replacement layoutIfNeeded];
    replacement.image = colourfulCover();
    if (picture.image != replacement.image)
        HARNESS_FAIL(@"the replacement artwork view, sized and filled after the header's pass, did not reach the hero");
    replacement.image = flatSleeve(0.10, 0.20, 0.85, 0.6);
    HARNESS_CHECK(picture.image == replacement.image);
    [page setNeedsLayout];
    [page layoutIfNeeded];
    HARNESS_CHECK(picture.image == replacement.image);
    NSLog(@"[harness] PASS rebuilt header: the retired artwork view's late pictures ignored, with the cover element gone for a "
          "pass and back undersized; the replacement followed once sized and filled on its own passes");
#if !SGR_COVER_BASELINE
    extern NSString *SGFixtureAlbum;
    extern NSURL *SGFixtureStill;
    __attribute__((objc_precise_lifetime)) UIViewController *owner = [UIViewController new];
    owner.restorationIdentifier = fixtureURI;
    owner.view = page;
    SGFixtureAlbum = fixtureURI;
    SGFixtureStill = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString]];
    UIImage *custom = solidRedCover();
    HARNESS_CHECK([UIImagePNGRepresentation(custom) writeToURL:SGFixtureStill atomically:YES]);
    [page setNeedsLayout]; [page layoutIfNeeded];
    UIImage *original = replacement.image;
    replacement.image = nil;
    FixturePresentation *overlay = [[FixturePresentation alloc] initWithFrame:replacement.bounds];
    overlay.image = custom;
    [replacement addSubview:overlay];
    [page setNeedsLayout]; [page layoutIfNeeded];
    [overlay removeFromSuperview];
    HARNESS_CHECK([NSFileManager.defaultManager removeItemAtURL:SGFixtureStill error:nil]);
    SGFixtureStill = nil;
    [NSNotificationCenter.defaultCenter postNotificationName:SGAlbumCoverChanged object:fixtureURI userInfo:@{SGAlbumCoverChangeKindKey:SGAlbumCoverChangeStill}];
    HARNESS_CHECK(picture.image == original && [hero valueForKey:@"shownPicture"] == original);
    SGFixtureAlbum = nil;
#endif
}

#if !SGR_COVER_BASELINE
static NSURL *writeBandedMovie(NSURL *url, size_t width, size_t height, CGAffineTransform transform, BOOL sideways, BOOL changing) {
    [NSFileManager.defaultManager removeItemAtURL:url error:nil];
    NSError *error = nil;
    AVAssetWriter *writer = [AVAssetWriter assetWriterWithURL:url fileType:AVFileTypeMPEG4 error:&error];
    HARNESS_CHECK(writer && !error);
    AVAssetWriterInput *input = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeVideo outputSettings:@{
        AVVideoCodecKey: AVVideoCodecTypeH264,
        AVVideoWidthKey: @(width),
        AVVideoHeightKey: @(height),
    }];
    input.transform = transform;
    AVAssetWriterInputPixelBufferAdaptor *adaptor = [AVAssetWriterInputPixelBufferAdaptor
        assetWriterInputPixelBufferAdaptorWithAssetWriterInput:input sourcePixelBufferAttributes:@{
            (id)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA),
            (id)kCVPixelBufferWidthKey: @(width),
            (id)kCVPixelBufferHeightKey: @(height),
        }];
    [writer addInput:input];
    HARNESS_CHECK([writer startWriting]);
    [writer startSessionAtSourceTime:kCMTimeZero];
    for (int f = 0; f < 6; f++) {
        CVPixelBufferRef buf = NULL;
        HARNESS_CHECK(CVPixelBufferCreate(kCFAllocatorDefault, width, height, kCVPixelFormatType_32BGRA, NULL, &buf) == kCVReturnSuccess);
        HARNESS_CHECK(CVPixelBufferLockBaseAddress(buf, 0) == kCVReturnSuccess);
        uint8_t *base = CVPixelBufferGetBaseAddress(buf);
        size_t stride = CVPixelBufferGetBytesPerRow(buf);
        for (size_t y = 0; y < height; y++) {
            uint8_t *row = base + y * stride;
            for (size_t x = 0; x < width; x++) {
                // In display coordinates: top 3/16 red, middle green, bottom 1/4 blue (96x128: 24/72/32; 96x96: 18/54/24).
                // When rotated 90° clockwise (b=1, c=-1), display y maps to stored x.
                size_t dh = sideways ? width : height;
                size_t topBand = dh * 3 / 16, bottomBand = dh * 3 / 4;
                size_t dy = sideways ? x : y;
                uint8_t b = dy >= bottomBand ? 230 : 20;
                uint8_t g = (dy >= topBand && dy < bottomBand) ? 210 : 20;
                uint8_t r = dy < topBand ? 230 : 20;
                if (changing && f >= 3 && dy >= topBand && dy < bottomBand) { b = 230; g = 20; }
                row[x * 4 + 0] = b; row[x * 4 + 1] = g; row[x * 4 + 2] = r; row[x * 4 + 3] = 255;
            }
        }
        CVPixelBufferUnlockBaseAddress(buf, 0);
        HARNESS_CHECK(HarnessRunUntil(^BOOL { return input.readyForMoreMediaData; }));
        HARNESS_CHECK([adaptor appendPixelBuffer:buf withPresentationTime:CMTimeMake(f, 12)]);
        CVPixelBufferRelease(buf);
    }
    [input markAsFinished];
    __block BOOL done = NO;
    [writer finishWritingWithCompletionHandler:^{ done = YES; }];
    HARNESS_CHECK(HarnessRunUntil(^BOOL { return done; }));
    HARNESS_CHECK(writer.status == AVAssetWriterStatusCompleted);
    return url;
}

static void checkMotionAlign(void) {
    NSURL *dir = [SGDataRoot(NSCachesDirectory) URLByAppendingPathComponent:@"align-movies" isDirectory:YES];
    HARNESS_CHECK([NSFileManager.defaultManager createDirectoryAtURL:dir withIntermediateDirectories:YES attributes:nil error:nil]);
    NSURL *tall = writeBandedMovie([dir URLByAppendingPathComponent:@"tall.mp4"], 96, 128, CGAffineTransformIdentity, NO, NO);
    NSURL *rotated = writeBandedMovie([dir URLByAppendingPathComponent:@"rotated.mp4"], 128, 96, CGAffineTransformMakeRotation(M_PI_2), YES, NO);

    // 1. SGRAlbumHero enables top-alignment for 3:4 tall animated covers instead of center-cropping their top off.
    Page p = makePage(solidDarkCover());
    p.hero.frame = CGRectMake(0, 0, 360, 360);
    [p.hero setValue:@(360) forKey:@"restHeight"];
    [p.hero layoutIfNeeded];
    [p.hero showMotion:tall];
    SGRHeaderClip *clip = [p.hero valueForKey:@"clip"];
    HARNESS_CHECK(clip && clip.alignTop);
    [clip updateVisible:YES active:YES mayPlay:YES];
    HARNESS_AWAIT([clip valueForKey:@"video"] && ((AVPlayerLayer *)[clip valueForKey:@"video"]).readyForDisplay && clip.layer.opacity == 1);
    AVPlayerLayer *video = [clip valueForKey:@"video"];
    // 96x128 (3:4) in 360x360 must fill 360x480 anchored at y=0, not centered 360x360 (-60pt top crop).
    if (fabs(video.frame.origin.y) > 0.5 || fabs(video.frame.size.width - 360) > 0.5 || fabs(video.frame.size.height - 480) > 0.5)
        HARNESS_FAIL(@"album tall clip video frame %@ (expected {0, 0, 360, 480})", NSStringFromCGRect(video.frame));

    // Freeze while visible -> offscreen: frozen backing still must keep the exact same top-aligned crop.
    HARNESS_AWAIT([((AVPlayerItemVideoOutput *)[clip valueForKey:@"output"]) hasNewPixelBufferForItemTime:((AVPlayer *)[clip valueForKey:@"player"]).currentItem.currentTime]);
    [clip updateVisible:NO active:YES mayPlay:NO];
    HARNESS_CHECK(clip.layer.contents != nil);
    CGRect cr = clip.layer.contentsRect;
    if (fabs(cr.origin.y) > 0.001 || fabs(cr.size.height - 0.75) > 0.001)
        HARNESS_FAIL(@"album tall frozen contentsRect %@ (expected {0, 0, 1, 0.75})", NSStringFromCGRect(cr));

    // Render the frozen layer and verify the top red band reaches y=80pt (not shifted up to y=20pt by center-crop)
    // and the bottom blue band (y>=360pt) is clipped off below the hero.
    NSMutableData *rendered = pixels(360, 360, 1, ^(CGContextRef c) { [clip.layer renderInContext:c]; });
    const uint8_t *px = rendered.bytes;
    const uint8_t *topRed = px + (70 * 360 + 180) * 4;
    const uint8_t *midGreen = px + (200 * 360 + 180) * 4;
    const uint8_t *botGreen = px + (350 * 360 + 180) * 4;
    if (!(topRed[0] > 150 && topRed[1] < 80))
        HARNESS_FAIL(@"top band at y=70pt was cropped upward: rgb=%u,%u,%u", topRed[0], topRed[1], topRed[2]);
    if (!(midGreen[1] > 140 && midGreen[0] < 80))
        HARNESS_FAIL(@"middle band at y=200pt not green: rgb=%u,%u,%u", midGreen[0], midGreen[1], midGreen[2]);
    if (!(botGreen[1] > 140 && botGreen[2] < 80))
        HARNESS_FAIL(@"bottom edge at y=350pt leaked blue bottom band: rgb=%u,%u,%u", botGreen[0], botGreen[1], botGreen[2]);

    // Resizing while frozen updates contentsRect; growing taller than 3:4 resets to full height.
    [clip setFrame:CGRectMake(0, 0, 360, 420)];
    HARNESS_CHECK(fabs(clip.layer.contentsRect.size.height - 420.0 / 480.0) < 0.001);
    [clip setFrame:CGRectMake(0, 0, 360, 520)];
    HARNESS_CHECK(fabs(clip.layer.contentsRect.size.height - 1.0) < 0.001);
    [clip setFrame:CGRectMake(0, 0, 360, 360)];
    HARNESS_CHECK(fabs(clip.layer.contentsRect.size.height - 0.75) < 0.001);

    // Restoring live playback preserves top-aligned video frame immediately.
    [clip updateVisible:YES active:YES mayPlay:YES];
    HARNESS_AWAIT([clip valueForKey:@"video"] && ((AVPlayerLayer *)[clip valueForKey:@"video"]).readyForDisplay);
    video = [clip valueForKey:@"video"];
    HARNESS_CHECK(fabs(video.frame.origin.y) < 0.5 && fabs(video.frame.size.height - 480) < 0.5);

    // 2. Rotated 3:4 video (stored 128x96 with 90° preferredTransform -> display 96x128) aligns using display size.
    [p.hero showMotion:rotated];
    SGRHeaderClip *rotClip = [p.hero valueForKey:@"clip"];
    HARNESS_CHECK(rotClip && rotClip.alignTop);
    [rotClip updateVisible:YES active:YES mayPlay:YES];
    HARNESS_AWAIT([rotClip valueForKey:@"video"] && ((AVPlayerLayer *)[rotClip valueForKey:@"video"]).readyForDisplay && rotClip.layer.opacity == 1);
    AVPlayerLayer *rotVideo = [rotClip valueForKey:@"video"];
    if (fabs(rotVideo.frame.origin.y) > 0.5 || fabs(rotVideo.frame.size.height - 480) > 0.5)
        HARNESS_FAIL(@"rotated tall clip video frame %@ (expected {0, 0, 360, 480})", NSStringFromCGRect(rotVideo.frame));
    [rotClip invalidate];

    // 3. Default SGRHeaderClip (alignTop == NO, e.g. artist header) keeps standard centered bounds.
    SGRHeaderClip *centered = [[SGRHeaderClip alloc] initWithFile:tall appearance:^(BOOL shown, BOOL entrance) {}];
    [centered setFrame:CGRectMake(0, 0, 360, 360)];
    [centered updateVisible:YES active:YES mayPlay:YES];
    HARNESS_AWAIT([centered valueForKey:@"video"] && ((AVPlayerLayer *)[centered valueForKey:@"video"]).readyForDisplay);
    AVPlayerLayer *centeredVideo = [centered valueForKey:@"video"];
    HARNESS_CHECK(!centered.alignTop && CGRectEqualToRect(centeredVideo.frame, CGRectMake(0, 0, 360, 360)) &&
                  CGRectEqualToRect(centered.layer.contentsRect, CGRectMake(0, 0, 1, 1)));
    [centered invalidate];

    // 4. HR-5: Failed-seek fresh recovery must NOT reveal frame zero over a held saved frame if playback
    // permission drops before readiness; once playback is allowed again, it reveals and plays without hide/show.
    SGRHeaderClip *held = [[SGRHeaderClip alloc] initWithFile:tall appearance:^(BOOL shown, BOOL entrance) {}];
    [held setFrame:CGRectMake(0, 0, 360, 360)];
    [held updateVisible:YES active:YES mayPlay:YES];
    HARNESS_AWAIT([held valueForKey:@"video"] && ((AVPlayerLayer *)[held valueForKey:@"video"]).readyForDisplay && held.layer.opacity == 1);
    HARNESS_AWAIT([((AVPlayerItemVideoOutput *)[held valueForKey:@"output"]) hasNewPixelBufferForItemTime:((AVPlayer *)[held valueForKey:@"player"]).currentItem.currentTime]);
    [held updateVisible:NO active:YES mayPlay:NO];
    HARNESS_CHECK(held.layer.contents != nil && ![held valueForKey:@"video"]);
    // Simulate failed restore seeking recovery: start fresh graph, then drop playback permission before readiness.
    [held setValue:@YES forKey:@"restoreFailed"];
    [held updateVisible:YES active:YES mayPlay:YES];
    [held updateVisible:YES active:YES mayPlay:NO];
    HARNESS_AWAIT([held valueForKey:@"video"] && ((AVPlayerLayer *)[held valueForKey:@"video"]).readyForDisplay);
    [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
    AVPlayerLayer *heldVideo = [held valueForKey:@"video"];
    AVPlayer *heldPlayer = [held valueForKey:@"player"];
    if (heldVideo.opacity != 0 || held.layer.contents == nil || heldPlayer.rate != 0)
        HARNESS_FAIL(@"recovery revealed frame zero during hold (videoOpacity=%g contents=%@ rate=%g)",
                     heldVideo.opacity, held.layer.contents ? @"yes" : @"no", heldPlayer.rate);
    // Lifting the hold reveals and starts playback immediately without another hide/show cycle.
    [held updateVisible:YES active:YES mayPlay:YES];
    if (heldVideo.opacity != 1 || held.layer.opacity != 1 || heldPlayer.rate <= 0)
        HARNESS_FAIL(@"lifting hold did not reveal/play recovery (videoOpacity=%g layerOpacity=%g rate=%g)",
                     heldVideo.opacity, held.layer.opacity, heldPlayer.rate);
    [held invalidate];

    NSLog(@"[harness] PASS album animated cover top-aligned framing (live, frozen, resized, rotated, default centered, held recovery)");
}
#endif

static void finishCheck(int status) {
    if (!status) printf("PASS album %s\n", NSProcessInfo.processInfo.arguments[1].UTF8String);
    exit(status);
}

#if !SGR_COVER_BASELINE
static void checkOpeningPlayback(UIWindow *window, NSURL *file, dispatch_block_t done);
static void checkEdges(UIWindow *window);
static void checkTemplatePages(UIWindow *window);
static void checkDisc(UIWindow *window, dispatch_block_t done);
#define exit(status) finishCheck(status)
#import "tall-page-check.h"
#undef exit

static UIView *fixturePart(UIView *parent, Class cls, CGRect frame, NSString *identifier) {
    UIView *part = [[cls alloc] initWithFrame:frame];
    part.accessibilityIdentifier = identifier;
    [parent addSubview:part];
    return part;
}

static void checkMovieCapture(SGRHeaderClip *clip, UIView *view, CGFloat x, NSString *name, dispatch_block_t done) {
    UIWindow *window = view.window;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 2;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithBounds:window.bounds format:format];
    __block BOOL green = NO, blue = NO;
    __block AVPlayerItem *pausing = nil;
    const CMTime colorChange = CMTimeMake(3, 12);
    NSMutableString *observation = [name mutableCopy];
    HarnessWhen(observation, ^BOOL {
        AVPlayerLayer *video = [clip valueForKey:@"video"];
        AVPlayer *player = video.player;
        AVPlayerItem *item = player.currentItem;
        AVPlayerItemVideoOutput *output = [clip valueForKey:@"output"];
        CMTime sampleTime = item ? item.currentTime : kCMTimeInvalid;
        BOOL current = item && item == [clip valueForKey:@"replica"] && output && [item.outputs containsObject:output];
        BOOL available = current && CMTIME_IS_NUMERIC(sampleTime) && [output hasNewPixelBufferForItemTime:sampleTime];
        BOOL firstHalf = available && CMTimeCompare(sampleTime, colorChange) < 0;
        [observation setString:[NSString stringWithFormat:@"%@ %@ phase=%@ time=%.4f rate=%g status=%ld ready=%d opacity=%g replica=%d output=%d seen=%d/%d",
            name, pausing ? @"hold" : @"play", !available ? @"-" : firstHalf ? @"green" : @"blue",
            CMTimeGetSeconds(sampleTime), player.rate, (long)player.timeControlStatus, video.readyForDisplay,
            video.opacity, current, available, green, blue]];
        BOOL wanted = available && video.readyForDisplay && video.opacity == 1 && !(firstHalf ? green : blue);
        if (!pausing) {
            if (!wanted || player.rate <= 0) return NO;
            // The hierarchy draw can outlast a color phase. Hold the live graph before sampling either surface.
            pausing = item;
            [clip updateVisible:YES active:YES mayPlay:NO];
            return NO;
        }
        BOOL sameItem = pausing == item;
        pausing = nil;
        if (!sameItem || !wanted || player.rate || player.timeControlStatus != AVPlayerTimeControlStatusPaused) {
            [clip updateVisible:YES active:YES mayPlay:YES];
            return NO;
        }
        CGPoint sample = [view convertPoint:CGPointMake(x * view.bounds.size.width, CGRectGetMidY(view.bounds)) toView:window];
        UIImage *shot = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [window drawViewHierarchyInRect:window.frame afterScreenUpdates:NO];
        }];
        NSData *live = pixels(1, 1, 2, ^(CGContextRef c) { [shot drawAtPoint:CGPointMake(-sample.x, -sample.y)]; });
        // UIKit can snapshot the same AV surface throughout a loop. Composite the player's actual held frame instead.
        if (player.currentItem != item || [clip valueForKey:@"replica"] != item || [clip valueForKey:@"output"] != output ||
            player.rate || CMTimeCompare(sampleTime, item.currentTime) != 0)
            HARNESS_FAIL(@"%@ changed during snapshot: time=%.4f rate=%g", observation, CMTimeGetSeconds(item.currentTime), player.rate);
        [clip updateVisible:NO active:YES mayPlay:NO];
        CMTime heldTime = kCMTimeInvalid;
        [[clip valueForKey:@"savedTime"] getValue:&heldTime size:sizeof heldTime];
        if (!clip.layer.contents || !CMTIME_IS_NUMERIC(heldTime)) HARNESS_FAIL(@"%@ did not freeze a frame", observation);
        NSData *held = pixels(1, 1, 2, ^(CGContextRef c) {
            CGContextTranslateCTM(c, -sample.x, -sample.y);
            [window.layer renderInContext:c];
        });
        const uint8_t *shotRGB = live.bytes, *rgb = held.bytes;
        NSLog(@"[harness] %@ hierarchy %d,%d,%d held PTS=%.4f RGB=%d,%d,%d", observation,
              shotRGB[0], shotRGB[1], shotRGB[2], CMTimeGetSeconds(heldTime), rgb[0], rgb[1], rgb[2]);
        if (CMTimeCompare(heldTime, colorChange) < 0) {
            HARNESS_CHECK(rgb[1] > rgb[2] + 60 && rgb[1] > rgb[0] + 60);
            green = YES;
        } else {
            HARNESS_CHECK(rgb[2] > rgb[1] + 60 && rgb[2] > rgb[0] + 60);
            blue = YES;
        }
        [clip updateVisible:YES active:YES mayPlay:YES];
        return green && blue;
    }, ^{
        HarnessWhen(@"movie resumed after captures", ^BOOL {
            AVPlayerLayer *video = [clip valueForKey:@"video"];
            return video.readyForDisplay && video.player.rate > 0;
        }, done);
    });
}

static void checkDisc(UIWindow *window, dispatch_block_t done) {
    setAlbumLaunchFlag(SGRKeyAlbumDisc, YES, NO);
    setAlbumLaunchFlag(SGRKeyAlbumDiscVideo, YES, NO);
    AlbumPageFixture f = makeAlbumPageFixture(solidRedCover());
    FixtureAlbumController *owner = [FixtureAlbumController new];
    owner.view = f.page;
    window.rootViewController = owner;
    f.page.traitOverrides.displayScale = 2;
    layoutAlbumFixture(f);
    layoutAlbumFixture(f);
    SGRHeaderInfo *info = nil;
    SGRStretchHero *hero = nil;
    findHeaderOverlays(f.header, &info, &hero);
    [SGRAlbumField(hero) sgr_revealImmediately];
    SGRDiscView *disc = (id)hero.content.subviews.firstObject;
    HARNESS_CHECK([disc isKindOfClass:SGRDiscView.class] && disc.isAccessibilityElement && disc.accessibilityLabel.length);
    CABasicAnimation *slide = (id)[disc.layer animationForKey:@"slide"];
    if (!SGRReduceMotion()) {
        CATransform3D start = [slide.fromValue CATransform3DValue];
        UIView *picture = [hero valueForKey:@"picture"];
        CGRect sleeve = [picture convertRect:picture.bounds toView:hero.content];
        HARNESS_CHECK(slide && start.m12 && fabs(CGRectGetMidX(sleeve) - disc.center.x - start.m41) < 0.5);
        HARNESS_CHECK(disc.subviews.lastObject.motionEffects.count);
    }
    [disc.layer removeAnimationForKey:@"slide"];
    f.cover.image = solidLightCover();
    layoutAlbumFixture(f);
    HARNESS_CHECK(![disc.layer animationForKey:@"slide"] && CATransform3DIsIdentity(disc.layer.transform));
    HARNESS_CHECK(fabs(SGRDiscTurn(CGPointMake(100, 0), CGPointMake(0, 100)) - M_PI_2) < 0.001);
    HARNESS_CHECK(SGRDiscAngularVelocity(CGPointMake(0, 100), CGPointMake(200, 0), 100) == -2);
    HARNESS_CHECK(SGRDiscAngularVelocity(CGPointZero, CGPointMake(200, 0), 100) == 0);
    NSURL *directory = SGDataRoot(NSCachesDirectory);
    HARNESS_CHECK([NSFileManager.defaultManager createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:nil]);
    NSURL *file = writeBandedMovie([directory URLByAppendingPathComponent:@"disc.mp4"],
                                    96, 128, CGAffineTransformIdentity, NO, YES);
    UIImage *print = disc.artwork;
    disc.artwork = nil;
    [hero showMotion:file];
    SGRHeaderClip *clip = [hero valueForKey:@"clip"];
    HARNESS_CHECK(clip && ![clip valueForKey:@"player"]);
    [clip showOpeningFrame:solidRedCover()];
    disc.artwork = print;
    [hero setNeedsLayout];
    [hero layoutIfNeeded];
    dispatch_block_t checkViewer = ^{
        layoutAlbumFixture(f);
        AVPlayer *player = [clip valueForKey:@"player"];
        HARNESS_CHECK(!hero.dissolves && clip.layer.superlayer == disc.printLayer && !disc.hidden &&
                      !clip.layer.hidden && disc.printLayer.mask && CGRectEqualToRect(clip.layer.frame, disc.bounds));
        HARNESS_CHECK([disc accessibilityActivate]);
        HarnessWhen(@"disc viewer appeared", ^BOOL {
            return [owner.presentedViewController isKindOfClass:SGRDiscViewer.class] && ((SGRDiscViewer *)owner.presentedViewController).visible;
        }, ^{
            SGRDiscViewer *viewer = (id)owner.presentedViewController;
            HARNESS_CHECK(viewer.disc.bounds.size.width > disc.bounds.size.width && clip.layer.superlayer == viewer.disc.printLayer);
            HARNESS_CHECK([clip valueForKey:@"player"] == player && !disc.subviews.lastObject.motionEffects.count);
            HARNESS_CHECK([viewer accessibilityPerformEscape]);
            HarnessWhen(@"disc viewer dismissed", ^BOOL { return !owner.presentedViewController; }, ^{
                HARNESS_CHECK(disc.alpha == 1 && clip.layer.superlayer == disc.printLayer);
                setAlbumLaunchFlag(SGRKeyAlbumDiscPrint, 3, NO);
                layoutAlbumFixture(f);
                HARNESS_CHECK(!disc.hidden && disc.print == SGRDiscNone);
                CGRect slot = [disc convertRect:disc.bounds toView:f.scroll];
                f.scroll.contentOffset = CGPointMake(0, CGRectGetMaxY(slot) + 1);
                HARNESS_CHECK(!CGRectIntersectsRect(slot, f.scroll.bounds) &&
                              CGRectIntersectsRect([hero convertRect:hero.bounds toView:f.scroll], f.scroll.bounds));
                for (int pass = 0; pass < 3; pass++) {
                    [hero setNeedsLayout];
                    [hero layoutIfNeeded];
                    HARNESS_CHECK(disc.hidden && ![clip valueForKey:@"player"]);
                }
                f.scroll.contentOffset = CGPointZero;
                AVPlayer *resumed = [clip valueForKey:@"player"];
                HARNESS_CHECK(resumed);
                [hero setNeedsLayout];
                [hero layoutIfNeeded];
                HARNESS_CHECK(resumed == [clip valueForKey:@"player"]);
                NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
                [center postNotificationName:UIApplicationDidEnterBackgroundNotification object:nil];
                HARNESS_CHECK(![clip valueForKey:@"player"] && !disc.subviews.lastObject.motionEffects.count);
                [center postNotificationName:UIApplicationDidBecomeActiveNotification object:nil];
                HARNESS_CHECK(![disc.layer animationForKey:@"slide"] && [clip valueForKey:@"player"]);
                [f.page removeFromSuperview];
                HARNESS_CHECK(![clip valueForKey:@"player"] && !disc.subviews.lastObject.motionEffects.count);
                done();
            });
        });
    };
    HarnessWhen(@"animated disc ready", ^BOOL {
        AVPlayerLayer *video = [clip valueForKey:@"video"];
        return video.readyForDisplay && video.opacity == 1 && video.player.rate > 0;
    }, ^{
        checkMovieCapture(clip, disc, 0.86, @"animated disc", ^{
            setAlbumLaunchFlag(SGRKeyAlbumDiscVideo, NO, NO);
            layoutAlbumFixture(f);
            // Start this surface at green on the already attached output. The disc resumes at blue,
            // and a loop replica can start playing before its video output has attached.
            AVPlayer *player = [clip valueForKey:@"player"];
            HARNESS_CHECK(player);
            [clip updateVisible:YES active:YES mayPlay:NO];
            [player seekToTime:kCMTimeZero toleranceBefore:kCMTimeZero toleranceAfter:kCMTimeZero completionHandler:^(BOOL finished) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    HARNESS_CHECK(finished);
                    [clip updateVisible:YES active:YES mayPlay:YES];
                    checkMovieCapture(clip, hero, 0.5, @"animated full-width cover", ^{
                        HARNESS_CHECK(disc.hidden && hero.dissolves);
                        setAlbumLaunchFlag(SGRKeyAlbumDiscVideo, YES, NO);
                        layoutAlbumFixture(f);
                        checkViewer();
                    });
                });
            }];
        });
    });
}

static void checkTemplatePages(UIWindow *window) {
    setAlbumLaunchFlag(SGRKeyAlbumDisc, YES, NO);
    pinHeroDisplayScale(NSClassFromString(@"SGRAlbumHero"));
    AlbumPageFixture f = makeAlbumPageFixture(solidRedCover());
    __attribute__((objc_precise_lifetime)) FixtureAlbumController *owner = [FixtureAlbumController new];
    owner.view = f.page;
    f.page.traitOverrides.displayScale = 2;
    [window addSubview:f.page];
    layoutAlbumFixture(f); layoutAlbumFixture(f);
    SGRHeaderInfo *info = nil;
    SGRStretchHero *hero = nil;
    findHeaderOverlays(f.header, &info, &hero);
    SGRDiscView *disc = (id)hero.content.subviews.firstObject;
    HARNESS_CHECK([disc isKindOfClass:SGRDiscView.class] && !disc.hidden && disc.artwork == f.cover.image);
    HARNESS_CHECK(!hero.dissolves && !renderOf(hero) && CGRectGetMaxX(disc.frame) > 330 && CGRectGetMaxX(disc.frame) <= 374);
    setAlbumLaunchFlag(SGRKeyDiscVinyl, YES, NO);
    layoutAlbumFixture(f);
    HARNESS_CHECK(disc.print == SGRDiscVinyl && !disc.hidden && !hero.dissolves);
    UIView *songs = [UIView new];
    songs.accessibilityIdentifier = @"CreativeWorkPlatform.Tab";
    songs.translatesAutoresizingMaskIntoConstraints = NO;
    [f.page addSubview:songs];
    [NSLayoutConstraint activateConstraints:@[[songs.leadingAnchor constraintEqualToAnchor:f.page.leadingAnchor],
        [songs.topAnchor constraintEqualToAnchor:f.page.topAnchor], [songs.widthAnchor constraintEqualToConstant:1],
        [songs.heightAnchor constraintEqualToConstant:1]]];
    CGRect portrait = f.page.frame;
    f.page.frame = CGRectMake(0, 0, 1024, 768);
    layoutAlbumFixture(f); layoutAlbumFixture(f);
    HARNESS_CHECK([SGRWidePane on:f.page] && hero.superview == [SGRWidePane on:f.page] && info.leading);
    HARNESS_CHECK(!disc.superview && ![hero valueForKey:@"disc"] && SGHidden(SGRKeyDiscVinyl));
    f.page.frame = portrait;
    layoutAlbumFixture(f); layoutAlbumFixture(f);
    disc = [hero valueForKey:@"disc"];
    HARNESS_CHECK(![SGRWidePane on:f.page] && hero.superview == f.header && disc.print == SGRDiscVinyl && !disc.hidden);
    setAlbumLaunchFlag(SGRKeyCoverBeside, YES, NO);
    f.header.regularPad = YES;
    f.page.frame = CGRectMake(0, 0, 820, 1000);
    layoutAlbumFixture(f); layoutAlbumFixture(f);
    HARNESS_CHECK(info.sgr_coverBeside && !disc.superview && ![hero valueForKey:@"disc"]);
    f.header.regularPad = NO;
    f.page.frame = portrait;
    layoutAlbumFixture(f); layoutAlbumFixture(f);
    disc = [hero valueForKey:@"disc"];
    HARNESS_CHECK(!info.sgr_coverBeside && disc.print == SGRDiscVinyl && !disc.hidden);
    setAlbumLaunchFlag(SGRKeyCoverBeside, NO, NO);
    setAlbumLaunchFlag(SGRKeyDiscVinyl, NO, NO);
    f.page.frame = CGRectMake(0, 0, 1024, 768);
    layoutAlbumFixture(f); layoutAlbumFixture(f);
    HARNESS_CHECK([SGRWidePane on:f.page] && disc.superview == hero.content && !disc.hidden && disc.print == SGRDiscArtwork);
    f.page.frame = portrait;
    layoutAlbumFixture(f); layoutAlbumFixture(f);
    HARNESS_CHECK(hero.superview == f.header && disc.superview == hero.content && !disc.hidden);
    f.cover.image = solidLightCover();
    HARNESS_CHECK(disc.artwork == f.cover.image);
    f.title.text = [@"Title" stringByPaddingToLength:160 withString:@" and more" startingAtIndex:0];
    f.artHeight.constant = 114;
    info.traitOverrides.preferredContentSizeCategory = UIContentSizeCategoryAccessibilityExtraExtraExtraLarge;
    [info updateTraitsIfNeeded];
    setAlbumLaunchFlag(SGRKeyAlbumHeaderStyle, 1, NO);
    layoutAlbumFixture(f); layoutAlbumFixture(f);
    UIView *picture = [hero valueForKey:@"picture"];
    UIView *holder = [hero valueForKey:@"extension"] ?: picture;
    HARNESS_CHECK(!disc.superview && !hero.dissolves && holder.bounds.size.width > 0 &&
                  holder.layer.cornerRadius == holder.bounds.size.width / 2);
    checkStyledHeader(info, holder);
    setAlbumLaunchFlag(SGRKeyAlbumHeaderStyle, 2, NO);
    for (NSNumber *rtl in @[@NO, @YES]) {
        f.page.semanticContentAttribute = rtl.boolValue ? UISemanticContentAttributeForceRightToLeft : UISemanticContentAttributeForceLeftToRight;
        layoutAlbumFixture(f);
        checkStyledHeader(info, holder);
        CGRect art = [holder convertRect:holder.bounds toView:info];
        UIView *name = [info valueForKey:@"title"];
        if (!(rtl.boolValue ? CGRectGetMinX(art) > CGRectGetMaxX(name.frame) : CGRectGetMaxX(art) < CGRectGetMinX(name.frame)))
            HARNESS_FAIL(@"Beside RTL %@: artwork %@, title %@", rtl, NSStringFromCGRect(art), NSStringFromCGRect(name.frame));
    }
    setAlbumLaunchFlag(SGRKeyAlbumHeaderStyle, 0, NO);
    setAlbumLaunchFlag(SGRKeyAlbumDisc, NO, YES);
    layoutAlbumFixture(f); layoutAlbumFixture(f);
    HARNESS_CHECK(!disc.superview && hero.dissolves);
    [f.page removeFromSuperview];

    AlbumPageFixture local = makeAlbumPageFixture(nil);
    __attribute__((objc_precise_lifetime)) FixtureLocalController *localOwner = [FixtureLocalController new];
    localOwner.view = local.page;
    local.page.traitOverrides.displayScale = 2;
    [local.cover removeFromSuperview];
    local.artHeight.constant = 0;
    ((FixturePageScroll *)local.scroll).local = YES;
    local.scroll.contentOffset = CGPointMake(0, -64);
    [window addSubview:local.page];
    layoutAlbumFixture(local); layoutAlbumFixture(local);
    SGRStretchHero *folder = nil;
    findHeaderOverlays(local.header, &info, &folder);
    HARNESS_CHECK(SGRLocalFilesCover() && ((UIImageView *)folder.content.subviews.firstObject).image == SGRLocalFilesCover());

    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 390, 64)];
    row.traitOverrides.displayScale = 2;
    UIView *title = fixturePart(row, UIView.class, CGRectMake(76, 8, 160, 22), nil);
    UIView *line = fixturePart(row, UIView.class, CGRectMake(76, 36, 200, 18), nil);
    UIView *device = fixturePart(line, UIView.class, CGRectMake(0, 0, 80, 18), nil);
    UIView *stack = fixturePart(line, UIView.class, CGRectMake(80, 0, 120, 18), nil);
    UIView *badge = fixturePart(stack, UIView.class, CGRectMake(0, 0, 14, 18), nil);
    UIView *artist = fixturePart(stack, UILabel.class, CGRectMake(18, 0, 102, 18), nil);
    fixturePart(row, UIImageView.class, CGRectMake(16, 8, 48, 48), @"Encore.ImageView");
    HARNESS_CHECK(SGRAlbumPlaceLocalRow(row, title, artist) == 60);
    HARNESS_CHECK(title.frame.origin.y == 12 && line.frame.origin.y == 34);
    HARNESS_CHECK([badge convertRect:badge.bounds toView:line].origin.x == 0 && device.frame.origin.x == 18);

    UIView *heading = fixturePart(local.scroll, UIView.class, CGRectMake(0, 0, 390, 44), @"Components.UI.TabsSectionHeading");
    __block BOOL fired = NO;
    for (NSString *name in @[@"Episodes", @"About"]) {
        UIView *tab = fixturePart(heading, FixtureTabButton.class, heading.bounds, nil);
        UIButton *button = (id)fixturePart(tab, UIButton.class, tab.bounds, nil);
        button.accessibilityLabel = name;
        if ([name isEqual:@"About"]) [button addAction:[UIAction actionWithHandler:^(UIAction *action) { fired = YES; }]
                                       forControlEvents:UIControlEventTouchUpInside];
        fixturePart(tab, UIView.class, CGRectMake(0, 42, 80, 2), nil).alpha = [name isEqual:@"Episodes"];
    }
    SGRShowDressPage(local.page);
    [heading setNeedsLayout]; [heading layoutIfNeeded];
    UISegmentedControl *tabs = (id)heading.subviews.lastObject;
    HARNESS_CHECK([tabs isKindOfClass:UISegmentedControl.class] && tabs.selectedSegmentIndex == 0);
    tabs.selectedSegmentIndex = 1;
    [tabs sendActionsForControlEvents:UIControlEventValueChanged];
    HARNESS_CHECK(fired);

    UICollectionViewCell *cell = [[UICollectionViewCell alloc] initWithFrame:CGRectMake(0, 0, 390, 206)];
    [window addSubview:cell];
    cell.traitOverrides.displayScale = 2;
    UIView *episode = cell.contentView;
    fixturePart(episode, UIView.class, CGRectMake(16, 8, 114, 64), @"Encore.ImageView");
    UIView *box = fixturePart(episode, UIView.class, CGRectMake(144, 8, 230, 24), nil);
    fixturePart(box, UILabel.class, box.bounds, @"EncoreConsumerMobile.View.Granular.Title");
    UIView *meta = fixturePart(episode, FixtureContentSizeCategoryDynamicLayout.class, CGRectMake(16, 100, 358, 18), nil);
    UILabel *label = (id)fixturePart(meta, UILabel.class, meta.bounds, @"EncoreConsumerMobile.View.Granular.Metadata-internal");
    label.text = @"12K • Mon • 38 min";
    UIView *strip = fixturePart(episode, UIView.class, CGRectMake(16, 158, 358, 48), nil);
    UIView *buttons = fixturePart(strip, UIStackView.class, strip.bounds, nil);
    fixturePart(buttons, UIButton.class, CGRectMake(262, 0, 48, 48), @"Components.UI.ContextMenuButton-abc");
    UIButton *play = (id)fixturePart(buttons, UIButton.class, CGRectMake(310, 0, 48, 48), @"header-play-button");
    __block BOOL played = NO;
    [play addAction:[UIAction actionWithHandler:^(UIAction *action) { played = YES; }] forControlEvents:UIControlEventTouchUpInside];
    HARNESS_CHECK(SGRShowDressRow(cell, episode));
    UIButton *pill = (id)strip.subviews.lastObject;
    HARNESS_CHECK([pill isKindOfClass:UIButton.class] && [pill.configuration.title isEqual:@"38 min"]);
    HARNESS_CHECK([label.text isEqual:@"12K • Mon"] && CGRectGetMinY(meta.frame) < CGRectGetMinY(box.frame));
    [pill sendActionsForControlEvents:UIControlEventTouchUpInside];
    HARNESS_CHECK(played);
    SGRShowRestoreRow(cell);
    HARNESS_CHECK(!pill.superview && play.alpha == 1 && [label.text isEqual:@"12K • Mon • 38 min"]);
}

static void checkOpeningPlayback(UIWindow *window, NSURL *file, dispatch_block_t done) {
    controlledOpening = YES;
    AlbumPageFixture f = makeAlbumPageFixture(bottomBandedStaticCover());
    f.title.text = @"Fixture Album";
    ((UILabel *)f.group.subviews.lastObject).text = @"Artist";
    UIViewController *owner = [UIViewController new];
    owner.restorationIdentifier = fixtureURI;
    owner.view = f.page;
    [window addSubview:f.page];
    layoutAlbumFixture(f); layoutAlbumFixture(f);
    SGRHeaderInfo *info = nil;
    SGRStretchHero *hero = nil;
    findHeaderOverlays(f.header, &info, &hero);
    SGRArtworkField *field = fieldOf((Page){.page = f.page, .hero = hero});
    field.awaitingArtwork = YES;
    field.overrideColor = UIColor.blueColor;
    UIView *veil = nil;
    for (UIView *view in f.page.subviews)
        if ([view isKindOfClass:NSClassFromString(@"SGRFieldVeil")]) veil = view;
    HARNESS_CHECK(veil && field.awaitingArtwork && identifierResult);
    identifierResult(file, SGMotionIdentifierClip);
    identifierResult = nil;
    OpeningClip *clip = [hero valueForKey:@"clip"];
    HARNESS_CHECK(openingPoster && clip && !clip.started);
    static NSUInteger scenario;
    BOOL cached = scenario == 0, switchToCard = scenario == 2;
    __block BOOL returned = NO;
    __block BOOL played = NO;
    clip.onPlay = ^{
        HARNESS_CHECK(returned && !veil.superview && field.sgr_readyForPageZoom && !field.awaitingArtwork);
        played = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            [owner.view removeFromSuperview];
            if (switchToCard) setAlbumLaunchFlag(SGRKeyAlbumFullCover, YES, YES);
            if (++scenario < 3) checkOpeningPlayback(window, file, done);
            else {
                controlledOpening = NO;
                done();
            }
        });
    };
    if (switchToCard) {
        setAlbumLaunchFlag(SGRKeyAlbumFullCover, NO, YES);
        layoutAlbumFixture(f);
    }
    openingPoster(cached || switchToCard ? solidRedCover() : nil);
    openingPoster = nil;
    if (cached) {
        HARNESS_CHECK(field.awaitingArtwork && !clip.started);
        layoutAlbumFixture(f); layoutAlbumFixture(f);
        [field sgr_revealImmediately];
    } else {
        HARNESS_CHECK(!field.awaitingArtwork && veil.superview);
    }
    HARNESS_CHECK(!clip.started);
    returned = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        if (!played) HARNESS_FAIL(@"Album did not start autoplay after reveal, scenario %lu", (unsigned long)scenario);
    });
}
#endif

static int runCheck(int argc, char *argv[]) {
    @autoreleasepool {
        NSString *mode = argc > 1 ? @(argv[1]) : @"";
        if ([mode isEqual:@"rebuilt"]) {
            Page p = makePage(solidDarkCover());
            UIImageView *current = [[UIImageView alloc] initWithFrame:p.source.frame];
            current.image = colourfulCover();
            [p.hero followCover:current];
            UIImageView *picture = [p.hero valueForKey:@"picture"];
            HARNESS_CHECK(picture.image == current.image);
            current.image = solidRedCover();
            HARNESS_CHECK(picture.image == current.image);
            p.source.image = solidLightCover();
            if (picture.image != current.image) HARNESS_FAIL(@"Retired header cover replaced the hero");
#if !SGR_COVER_BASELINE
            extern NSString *SGFixtureAlbum;
            extern NSURL *SGFixtureStill;
            __attribute__((objc_precise_lifetime)) UIViewController *owner = [UIViewController new];
            owner.restorationIdentifier = fixtureURI;
            owner.view = p.page;
            SGFixtureAlbum = fixtureURI;
            SGFixtureStill = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString]];
            HARNESS_CHECK([UIImageJPEGRepresentation(solidLightCover(), 1) writeToURL:SGFixtureStill atomically:YES]);
            UIImage *original = current.image;
            [p.hero followCover:current];
            HARNESS_CHECK(picture.image == original && [p.hero valueForKey:@"shownPicture"] != original);
            current.image = nil;
            HARNESS_CHECK([NSFileManager.defaultManager removeItemAtURL:SGFixtureStill error:nil]);
            SGFixtureStill = nil;
            [NSNotificationCenter.defaultCenter postNotificationName:SGAlbumCoverChanged object:nil userInfo:@{SGAlbumCoverChangeKindKey:SGAlbumCoverChangeStill}];
            HARNESS_CHECK([p.hero valueForKey:@"shownPicture"] == original);
            Page empty = makePage(nil);
            owner.view = empty.page;
            SGFixtureStill = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString]];
            HARNESS_CHECK([UIImageJPEGRepresentation(solidRedCover(), 1) writeToURL:SGFixtureStill atomically:YES]);
            [empty.hero followCover:empty.source];
            HARNESS_AWAIT(fieldOf(empty).paletteColor != nil);
            HARNESS_CHECK([NSFileManager.defaultManager removeItemAtURL:SGFixtureStill error:nil]);
            SGFixtureStill = nil;
            [NSNotificationCenter.defaultCenter postNotificationName:SGAlbumCoverChanged object:fixtureURI userInfo:@{SGAlbumCoverChangeKindKey:SGAlbumCoverChangeStill}];
            HARNESS_CHECK(!fieldOf(empty).paletteColor && ![empty.hero valueForKey:@"shownPicture"]);
#endif
            checkRebuiltUndersized();
            return 0;
        }
        if ([mode isEqualToString:@"off"]) {
            HARNESS_CHECK(argc > 2);
            Page p = makePage(colourfulCover());
            // The field's palette, and nothing else, landing.
            HARNESS_AWAIT(![fieldColorOf(p) isEqual:SGRNeutralField()]);
            HARNESS_CHECK(!renderOf(p.hero));
            size_t wide = (size_t)(kWidth * 2), high = (size_t)(kHeroHeight * 2);
            NSMutableData *hero = pixels(wide, high, 2, ^(CGContextRef c) { [p.hero.layer renderInContext:c]; });
            CGDataProviderRef provider = CGDataProviderCreateWithCFData((__bridge CFDataRef)hero);
            CGImageRef image = CGImageCreate(wide, high, 8, 32, wide * 4, sRGB(), (CGBitmapInfo)kCGImageAlphaPremultipliedLast, provider, NULL, NO,
                                             kCGRenderingIntentDefault);
            CGDataProviderRelease(provider);
            HARNESS_CHECK([UIImagePNGRepresentation([UIImage imageWithCGImage:image]) writeToFile:@(argv[2]) atomically:YES]);
            CGImageRelease(image);
            NSLog(@"[harness] PASS setting off: no picture drawn over the cover; the hero, in %@, written to %s", fieldColorOf(p), argv[2]);
            return 0;
        }
#if __has_include("Redesigned/Kit/SGRCoverRead.h")
        if ([mode isEqualToString:@"still-swap"]) { checkStillOwnership(); return 0; }
        if ([mode isEqualToString:@"motion-row"]) { checkMotionRow(); return 0; }
#if !SGR_COVER_BASELINE
        if ([mode isEqual:@"motion-align"]) { checkMotionAlign(); return 0; }
        if ([mode isEqual:@"template-pages"]) return UIApplicationMain(argc, argv, nil, nil);
        if ([mode isEqual:@"tall-page"]) { checkTallPage(nil, NO); return 0; }
        if ([mode isEqual:@"tall-window"] || [mode isEqual:@"countdown"] || [mode isEqual:@"edges"]) return UIApplicationMain(argc, argv, nil, nil);
        if ([mode isEqual:@"motion-verified"]) { checkVerifiedEdition(); return 0; }
        if ([mode isEqual:@"nav-appearance"]) { checkNavigationAppearance(); return 0; }
        if ([mode isEqual:@"row-settle"]) { checkRowSettle(); checkConcertPaint(); return 0; }
        if ([mode isEqual:@"motion-identifiers"]) {
            checkMotionIdentifiers(SGMotionIdentifierMiss, NO);
            checkMotionIdentifiers(SGMotionIdentifierMiss, YES);
            checkMotionIdentifiers(SGMotionIdentifierMetadataUnavailable, NO);
            checkMotionIdentifiers(SGMotionIdentifierMetadataUnavailable, YES);
            checkMotionIdentifiers(SGMotionIdentifierClip, YES);
            checkMotionIdentifiers(SGMotionIdentifierUnavailable, NO);
            checkMotionIdentifiers(SGMotionIdentifierAmbiguous, NO);
            checkMotionIdentifiers(SGMotionIdentifierStill, NO);
            checkMotionIdentifiers(SGMotionIdentifierStill, YES);
            checkLateURIWithoutClip();
            return 0;
        }
#endif
        if ([mode isEqualToString:@"cache-reuse"]) { checkRenderCacheReuse(); return 0; }
        if ([mode isEqualToString:@"on"]) {
            // Sharp from and to, as shares of the cover's side: any picture that is not solid between 60% and 90%; a
            // solid one from its art's bottom (80%) to 86%, and a solid dark one, mixed into its own colour, over the
            // last 120pt at most.
            checkCover(@"colourful", colourfulCover(), 0.60, 0.90, 1);
            checkCover(@"neon magenta", flatSleeve(1, 0, 1, 0.6), 0.80, 0.86, 1);
            checkCover(@"dark accent", darkAccentCover(), 0.60, 0.90, 1);
            // A hard pale edge 6% above the cover's bottom, under the sharp end where the blur has hardly begun.
            checkCover(@"scanned sleeve", scannedSleeveCover(), 0.60, 0.90, 0.94);
            checkCover(@"drawn face", faceCover(), 0.60, 0.90, 1);
            checkCover(@"solid light", solidLightCover(), 0.80, 0.86, 1);
            checkCover(@"solid red", solidRedCover(), 0.80, 0.86, 1);
            checkCover(@"solid dark", solidDarkCover(), 0.80, 0.86, 1);
            checkDarkPortrait();
            NSLog(@"[harness] PASS picture-aware hero: colourful, dark accent, a scanned sleeve, a drawn face, solid light, red and dark, "
                  @"a dark portrait");
            return 0;
        }
        if ([mode isEqualToString:@"dissolve"]) {
            BOOL adaptive = [NSUserDefaults.standardUserDefaults boolForKey:@"spotifyglass.redesign.album.adaptiveCover"];
            // Off, a flat cover dissolves from 54% down, into a page far from it. On, a flat sleeve with its art over the
            // middle 40% is sharp to at least the art's bottom (70%), above the title scrim's lead, and from there drawn
            // into its read colour: read from the first row wholly under the art.
            static const CGFloat kArtShare = 0.4;
            CGFloat from = adaptive ? ceil((1 + kArtShare) / 2 * kWidth * kRenderScale) / kRenderScale : 160;
            BOOL (^check)(NSString *, CGFloat, CGFloat, CGFloat, UIColor *) = ^BOOL(NSString *name, CGFloat r, CGFloat g, CGFloat b, UIColor *page) {
                UIImage *cover = adaptive ? flatSleeve(r, g, b, kArtShare) : fixture(^(CGContextRef c, CGFloat side) {
                    fill(c, CGRectMake(0, 0, side, side), r, g, b);
                });
                return checkSmoothDissolve(name, cover, from, adaptive ? nil : page);
            };
            BOOL bright = check(@"bright", 0.96, 0.95, 0.92, [UIColor colorWithRed:0.10 green:0.10 blue:0.12 alpha:1]);
            BOOL dark = check(@"dark", 0.12, 0.10, 0.42, [UIColor colorWithRed:0 green:0 blue:0 alpha:1]);
            BOOL neutral = check(@"neutral", 0.62, 0.62, 0.62, [UIColor colorWithRed:0.20 green:0.20 blue:0.20 alpha:1]);
            BOOL vibrant = check(@"vibrant", 0.95, 0.15, 0.55, [UIColor colorWithRed:0.05 green:0.35 blue:0.45 alpha:1]);
            // Off, each page is far from its cover; on, the light sleeve's read colour is.
            if (!bright || (!adaptive && !(dark && neutral && vibrant)))
                HARNESS_FAIL(@"a dissolve changed too little to be checked for a crease");
            NSLog(@"[harness] PASS smooth dissolve (%@): bright, dark, neutral and vibrant covers into the page, no step, crease or seam",
                  adaptive ? @"picture-aware" : @"plain");
            return 0;
        }
        if ([mode isEqualToString:@"pulled"]) { checkPulledFoot(); return 0; }
        if ([mode isEqualToString:@"dark-portrait"]) {
            checkDarkPortrait();
            NSLog(@"[harness] PASS picture-aware hero: a dark portrait");
            return 0;
        }
        if ([mode isEqualToString:@"swap"]) {
            UIImage *first = colourfulCover(), *second = solidRedCover();
            NSMutableArray<UIColor *> *shown = [NSMutableArray array];
            [NSNotificationCenter.defaultCenter addObserverForName:SGRFieldColorDidChangeNotification object:nil queue:nil
                                                        usingBlock:^(NSNotification *note) { [shown addObject:note.userInfo[@"color"]]; }];
            Page p = makePage(first);
            // Replaced before its read is back: the album changed.
            p.source.image = second;
            UIColor *secondColor = readingOf(second).pageColor;
            HARNESS_AWAIT(renderOf(p.hero).contents && matchesReading(fieldOf(p).overrideColor, secondColor));
            // Every read of the first cover back by now, pixel and final.
            UIColor *firstColor = readingOf(first).pageColor;
            for (UIColor *color in shown) {
                if (matchesReading(color, firstColor)) HARNESS_FAIL(@"the replaced cover's colour %@ reached the page", firstColor);
            }
            // The picture drawn is the second cover's: its red border at the top left.
            NSMutableData *drawn = pixelsOfImage((__bridge CGImageRef)renderOf(p.hero).contents);
            const uint8_t *corner = drawn.bytes;
            if (corner[0] < 150 || corner[1] > 60 || corner[2] > 60) HARNESS_FAIL(@"the picture drawn is not the second cover's: %d,%d,%d", corner[0], corner[1], corner[2]);
            NSLog(@"[harness] PASS cover swapped mid read: %lu colours reached the page, none the replaced cover's; the picture is the new cover's",
                  (unsigned long)shown.count);
            return 0;
        }
#endif
        HARNESS_FAIL(@"no such check: %@", mode);
    }
}

int main(int argc, char *argv[]) {
    @autoreleasepool {
        finishCheck(runCheck(argc, argv));
    }
}

// Before every %ctor, so the redesign's gate reads on.
__attribute__((constructor(101))) static void harnessDefaults(void) {
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:@"spotifyglass.redesign"];
    [NSUserDefaults.standardUserDefaults setInteger:SGRAlbumNotesOff forKey:SGRKeyAlbumNotesPlace];
#if !SGR_COVER_BASELINE
    setAlbumLaunchFlag(SGRKeyAlbumHeaderStyle, 0, NO);
    if ([NSProcessInfo.processInfo.arguments containsObject:@"countdown"])
        setAlbumLaunchFlag(SGRKeyAlbumTrackNumbers, YES, NO);
#endif
    // The picture-aware cover is the Full screen layout's, which an album no longer has unset.
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:@"spotifyglass.redesign.album.fullCover"];
}
