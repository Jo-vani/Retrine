#import "Core/SGCore.h"
#import "Shared/AppBackground/SGAppBackgroundSettings.h"
#import "Shared/AppBackground/SGAppBackgroundView.h"
#import "Redesigned/Theme/SGRTheme.h"
#import "Redesigned/Theme/AppLook.h"
#import "Redesigned/Theme/PlayerSkin.h"
#import "Redesigned/Player/Player.h"
#import "Settings/SGPictureCell.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Redesigned/Kit/SGRGlass.h"
#import "Redesigned/Kit/SGRGlyph.h"
#import "Redesigned/Kit/SGRSurface.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "../shared/plain-check-stubs.h"
#import "Native/Appearance/Appearance.h"
#import "Redesigned/Kit/SGRBridges.h"
#import "Settings/SGModPage.h"
#import "../harness-wait.h"
#import "../album/motion-player-double.h"
#import "App/About/Backup.m"
#import "../backup/theme-check.inc"
#import "Shared/LikedSongs/LikedMarks.h"
#import "Settings/SGLikedColor.h"
#import "Redesigned/Kit/SGRPalette.h"
#import "Redesigned/Kit/SGRBackdropInk.h"
#import "Redesigned/Kit/SGRRestyle.h"
#import "Redesigned/Kit/SGRPress.h"
#import "Redesigned/Kit/SGRPass.h"
#import "Redesigned/Kit/SGRField.h"
#import "Redesigned/Kit/SGRPlayingColour.h"
#import "Redesigned/Navbar/BarTint.h"
#import "Redesigned/Player/PlayerTheme.h"
#import <objc/message.h>
#import "Core/SGAccentWash.h"
#import "bar-colors.inc"
#import "Redesigned/Library/Library.h"
#import "Redesigned/Home/Home.h"
#import "Redesigned/Search/Search.h"
#import "Redesigned/Kit/SGRHeaderInfo.h"
#import "Redesigned/Kit/SGRStretchHero.h"
#import "Redesigned/Artist/Artist.h"
#import "Redesigned/Kit/SGRActionRow.h"

@interface HomeHeaderView : UIView @end
@implementation HomeHeaderView @end
@interface _TtC11Home_UIImpl14HomeHeaderView : UIView @end
@implementation _TtC11Home_UIImpl14HomeHeaderView @end
@interface _TtCC36CreativeWorkPlatform_RetrievalRowKit21RetrievalRowElementUI9TitleView : UIView @end
@implementation _TtCC36CreativeWorkPlatform_RetrievalRowKit21RetrievalRowElementUI9TitleView @end
@interface _TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton : UIButton @end
@implementation _TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton @end
@interface SGRPlaylistHero : UIView
@property (nonatomic) BOOL squareOnly;
@property (nonatomic) CGFloat dissolveHeight;
@end
@implementation SGRPlaylistHero @end
@interface SPTEncoreIconView : UIView
@property (nonatomic, strong) UIColor *foregroundColor, *activeForegroundColor;
@end
@implementation SPTEncoreIconView @end
@interface _TtCCE16Encore_ButtonKitO16EncoreFoundation6Encore6Button8Tertiary : UIView @end
@implementation _TtCCE16Encore_ButtonKitO16EncoreFoundation6Encore6Button8Tertiary @end
@interface _TtC18Search_FeatureImplP33_559EC12468D116245D704246CB34AE0722TransitionProxyControl : UIControl @end
@implementation _TtC18Search_FeatureImplP33_559EC12468D116245D704246CB34AE0722TransitionProxyControl @end
@interface _TtC18Search_FeatureImplP33_559EC12468D116245D704246CB34AE0729BrowseToSearchBarPushAnimator : NSObject
@property(nonatomic, strong) UIView *containerView;
@property(nonatomic, strong) UIViewController *destination;
@property(nonatomic, strong) UIView *backing;
@property(nonatomic, strong) UIViewPropertyAnimator *animation;
@end
@implementation _TtC18Search_FeatureImplP33_559EC12468D116245D704246CB34AE0729BrowseToSearchBarPushAnimator
- (UIViewController *)viewControllerForKey:(UITransitionContextViewControllerKey)key {
    return [key isEqual:UITransitionContextToViewControllerKey] ? self.destination : nil;
}
- (UIViewPropertyAnimator *)buildAnimation {
    if (!_animation) {
        UIView *backing = self.backing;
        UIView *snapshot = [[UIView alloc] initWithFrame:backing.frame];
        snapshot.clipsToBounds = YES;
        [self.containerView addSubview:backing];
        [self.containerView addSubview:snapshot];
        _animation = [[UIViewPropertyAnimator alloc] initWithDuration:0.3 curve:UIViewAnimationCurveEaseInOut animations:^{
            backing.frame = snapshot.frame = CGRectMake(16, 49, 310, 37);
        }];
        [_animation addCompletion:^(UIViewAnimatingPosition position) {
            [snapshot removeFromSuperview];
        }];
    }
    return _animation;
}
- (void)animateTransition:(id)context { [[self buildAnimation] startAnimation]; }
- (id)interruptibleAnimatorForTransition:(id)context { return [self buildAnimation]; }
@end
@interface _TtC28YourLibrary_YourLibraryXImpl15YourLibraryView : UIView @end
@implementation _TtC28YourLibrary_YourLibraryXImpl15YourLibraryView @end
@interface _TtC28CreativeWorkPlatform_PageKit24CreativeWorkTemplateView : UIView @end
@implementation _TtC28CreativeWorkPlatform_PageKit24CreativeWorkTemplateView @end
@interface _TtC21YourLibrary_CommonKit22YourLibraryContentView : UIView @end
@implementation _TtC21YourLibrary_CommonKit22YourLibraryContentView @end
@interface _TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer : UICollectionViewCell @end
@implementation _TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer @end
@interface _TtC28YourLibrary_YourLibraryXImpl21YourLibraryHeaderView : UIView @end
@implementation _TtC28YourLibrary_YourLibraryXImpl21YourLibraryHeaderView @end
@interface _TtCO22Reprise_LiquidGlassKit11LiquidGlass12GradientView : UIView @end
@implementation _TtCO22Reprise_LiquidGlassKit11LiquidGlass12GradientView @end
@interface _TtC6Encore12MarqueeLabel : UIView @end
@implementation _TtC6Encore12MarqueeLabel @end
@interface _TtC21YourLibrary_CommonKit35YourLibraryHeaderContentFiltersView : UIView @end
@implementation _TtC21YourLibrary_CommonKit35YourLibraryHeaderContentFiltersView @end
@interface SGRSearchCardPlate : UIView @end
@implementation SGRSearchCardPlate @end
@interface _TtC18Search_FeatureImpl20HeaderViewController : UIViewController @end
@implementation _TtC18Search_FeatureImpl20HeaderViewController @end
@interface _TtC18Search_FeatureImpl29TouchCancellingCollectionView : UICollectionView
@property (nonatomic, strong) UICollectionViewCell *result;
@end
@implementation _TtC18Search_FeatureImpl29TouchCancellingCollectionView
- (void)layoutSubviews {}
- (NSInteger)numberOfSections { return self.result ? 1 : 0; }
- (NSInteger)numberOfItemsInSection:(NSInteger)section { return self.result ? 1 : 0; }
- (UICollectionViewCell *)cellForItemAtIndexPath:(NSIndexPath *)path { return self.result; }
- (NSArray<UICollectionViewCell *> *)visibleCells { return self.result ? @[self.result] : @[]; }
@end
@interface _TtC12Element_List18CollectionViewCell : UICollectionViewCell @end
@implementation _TtC12Element_List18CollectionViewCell @end
@interface SGRLyricsStyleCell : UITableViewCell @end
@implementation SGRLyricsStyleCell @end
@interface SGRLyricsPage : UITableViewController @end
@implementation SGRLyricsPage @end
@interface SGRLyricsTextStylePage : UITableViewController @end
@implementation SGRLyricsTextStylePage @end
@interface SGRKaraokeView : UIView @end
@implementation SGRKaraokeView @end
@interface SGRPlayerLyricsOverlay : UIView @end
@implementation SGRPlayerLyricsOverlay @end
@interface _TtC21Browse_BrowsePageImpl24BrowsePageViewController : UIViewController @end
@implementation _TtC21Browse_BrowsePageImpl24BrowsePageViewController @end
@interface SGRGlassShape : UIVisualEffectView
@property (nonatomic, readonly) SGRThemePalette *palette;
@end
@interface _TtC21NowPlaying_ScrollImpl23NPVScrollViewController : UIViewController @end
@implementation _TtC21NowPlaying_ScrollImpl23NPVScrollViewController @end
@interface _TtC19NowPlaying_ViewImpl37NowPlayingViewContainerViewController : UIViewController @end
@implementation _TtC19NowPlaying_ViewImpl37NowPlayingViewContainerViewController
- (UIStatusBarStyle)preferredStatusBarStyle { return UIStatusBarStyleLightContent; }
@end
@interface _TtC33Navigation_PageAPIIntegrationImpl35IdentifiedPageHostingViewController : UIViewController
@property (nonatomic) NSUInteger statusUpdates;
@property (nonatomic, strong) NSURL *URI;
@end
@implementation _TtC33Navigation_PageAPIIntegrationImpl35IdentifiedPageHostingViewController
- (UIStatusBarStyle)preferredStatusBarStyle { return UIStatusBarStyleLightContent; }
- (void)setNeedsStatusBarAppearanceUpdate { self.statusUpdates++; }
@end
@interface _TtC32CreativeWorkPlatform_TemplateKit12TemplateView : UIView @end
@implementation _TtC32CreativeWorkPlatform_TemplateKit12TemplateView @end

// Only instrument Library layer creation and its token provider, not UIKit's notifications or other themes.
static NSUInteger layerAssociations, layerObservers;
static void recordLayerAssociation(id owner, const void *key, id value, objc_AssociationPolicy policy) {
    if (value && [owner isKindOfClass:CALayer.class]) layerAssociations++;
    objc_setAssociatedObject(owner, key, value, policy);
}
@interface LayerCenter : NSNotificationCenter @end
@implementation LayerCenter
+ (instancetype)defaultCenter {
    static LayerCenter *center;
    if (!center) center = [self new];
    return center;
}
- (void)addObserver:(id)observer selector:(SEL)selector name:(NSNotificationName)name object:(id)object {
    if ([name isEqual:SGPageThemeDidChange]) layerObservers++;
    [NSNotificationCenter.defaultCenter addObserver:observer selector:selector name:name object:object];
}
- (id)addObserverForName:(NSNotificationName)name object:(id)object queue:(NSOperationQueue *)queue usingBlock:(void (^)(NSNotification *))block {
    if ([name isEqual:SGPageThemeDidChange]) layerObservers++;
    return [NSNotificationCenter.defaultCenter addObserverForName:name object:object queue:queue usingBlock:block];
}
@end

void SGRLibraryWatchFilterChanges(UIView *filters) {}
static char kChipsKey, kFade, kBackingKey, kFoldedKey;
#define NSNotificationCenter LayerCenter
#define objc_setAssociatedObject recordLayerAssociation
#import "Redesigned/Kit/SGRTokens.m"
#import "LibraryRows.gen.m"
#import "library-layers.inc"
#undef objc_setAssociatedObject
#undef NSNotificationCenter
#import "home-labels.inc"
#import "Shared/TrackColors/TrackInk.h"
#import "Shared/TrackColors/TrackColorSettings.h"
#import "track-ink.inc"

SGFlagCatalog SGGetFlagCatalog(void) { return (SGFlagCatalog){0}; }
BOOL SGArtworkValidDesigns(id designs) { return NO; }
NSDictionary *SGArtworkDesigns(NSError **error) { return @{}; }
BOOL SGArtworkRestore(NSDictionary *designs, NSError **error) { return NO; }

static BOOL solid, contrast;
static UIImage *cover;
static NSString *playing = @"track-a", *coverOwner = @"track-a";
static __weak id<SGPlayerStateObserver> follower;

@interface ThemeTrack : NSObject
@property (nonatomic, copy) NSString *URI;
@end
@implementation ThemeTrack @end
@interface ThemeState : NSObject
@property (nonatomic, strong) ThemeTrack *track;
@property (nonatomic, strong) SPTPlayerOptions *options;
@end
@implementation ThemeState @end

static BOOL themedLaunch(void) { return [NSProcessInfo.processInfo.arguments containsObject:@"themed-launch"]; }
static BOOL lookLaunch(void) { return [NSProcessInfo.processInfo.arguments containsObject:@"look"]; }
@interface ThemeLaunchDefaults : NSObject @end
@implementation ThemeLaunchDefaults
+ (void)load {
    if (lookLaunch()) {
        [NSUserDefaults.standardUserDefaults setVolatileDomain:@{SGRKeyLook:@(SGRLookGlossyDay)} forName:NSArgumentDomain];
        SGPrefsChanged();
    }
    if (themedLaunch()) {
        [NSUserDefaults.standardUserDefaults setVolatileDomain:@{SGRKeyAccent:@(-1), SGRKeyAccentAuto:@NO,
            SGRKeyTheme:@{@"active":@"light", @"custom":@[]}} forName:NSArgumentDomain];
        SGPrefsChanged();
    }
}
@end

void SGAddPlayerStateObserver(id<SGPlayerStateObserver> value) { follower = value; }
NSString *SGURIString(id uri) { return uri; }
SPTPlayerState *SGPlayerState(void) {
    if (!playing) return nil;
    ThemeState *state = [ThemeState new];
    state.track = [ThemeTrack new];
    state.track.URI = playing;
    return (id)state;
}
BOOL FixtureSolid(void) { return solid; }
BOOL FixtureContrast(void) { return contrast; }
BOOL SGIsDebugBuild(void) { return NO; }
void SGAlbumQueueMarkSource(UIView *view) {}
CFTimeInterval SGRHomeProbeBegin(void) { return 0; }
void SGRHomeProbeEnd(SGRHomeProbe probe, CFTimeInterval began) {}
void SGRHomeContentChanged(UIView *view) {}
NSString *SGRHomeShelfIdentity(UIView *shelf) { return nil; }
void SGRHomeNoteShelf(NSString *identity) {}
void SGRInstallHomeThemeAppearance(void) {}
CGFloat SGRHomeTileRadius;
static __weak UIView *featuredCard;
BOOL SGRHomeInTopPicks(UIView *view) { return view == featuredCard; }
SGRHomePageTint *SGRHomeTintForList(UICollectionView *list) { return nil; }
void SGRHomeTintForCover(UIImage *image, BOOL strong, void (^completion)(UIColor *color)) {
    completion(SGColorRGB(0x372334));
}
NSString *const SGRSearchListIdentifier = @"BrowsePage.ContentScrollView";
void SGRSearchCloseGap(UICollectionView *list) {}
BOOL SGRHomeShelfHidden(NSString *identity) { return NO; }
NSString *SGRHomeTopPicksFrom(void) { return nil; }
void SGRHomeMeasureAgain(UIView *view) {}
BOOL SGRHomeTopPicksActive(void) { return NO; }
BOOL SGRHomeShowcase(void) { return NO; }
UICollectionView *SGRHomeShelfList(UIView *shelf) { return nil; }
NSArray *SGRHomeHiddenShelves(void) { return @[]; }
void SGRHomeSelectShelf(NSString *identity) {}
void SGRHomeSetShelfShown(NSString *identity, BOOL shown) {}
BOOL SGRedesignedUI(void) { return YES; }
BOOL SGNativeUI(void) { return NO; }
NSNotificationName const SGCurrentArtworkDidChange = @"theme.currentArtwork";
UIImage *SGCurrentArtwork(void) { return cover; }
void SGEnablePlayingArtwork(BOOL enabled) {}
BOOL SGRedesignAvailable(void) { return YES; }
NSNotificationName const SGRNowPlayingArtworkDidChangeNotification = @"theme.artwork";
NSNotificationName const SGRFieldColorDidChangeNotification = @"theme.field";
UIImage *SGRNowPlayingArtwork(NSString **uri, NSString **identity) {
    if (uri) *uri = coverOwner;
    if (identity) *identity = coverOwner;
    return cover;
}

static NSInteger rgb(UIColor *color) {
    CGFloat r, g, b;
    HARNESS_CHECK([color getRed:&r green:&g blue:&b alpha:NULL]);
    return (lround(r*255) << 16) | (lround(g*255) << 8) | lround(b*255);
}

static double linear(double c) { return c > .04045 ? pow((c+.055)/1.055,2.4) : c/12.92; }
static double brightness(UIColor *color) {
    CGFloat r, g, b, a;
    HARNESS_CHECK([color getRed:&r green:&g blue:&b alpha:&a] && a == 1);
    return .2126*linear(r) + .7152*linear(g) + .0722*linear(b) + .05;
}

static void checkContrast(SGRThemePalette *palette) {
    for (UIColor *fill in @[palette.canvas, palette.card, palette.glass]) {
        double y = brightness(fill);
        for (UIColor *ink in @[palette.primary, palette.secondary, palette.tertiary, palette.accent, palette.hairline]) {
            double z = brightness(ink);
            double target = ink == palette.hairline ? (contrast ? 4.5 : 3) : (contrast ? 7 : 4.5);
            if (MAX(y,z)/MIN(y,z) < target) HARNESS_FAIL(@"%@ on %@ fails %.1f", ink, fill, target);
        }
    }
}

static void checkRails(void) {
    SGRThemePalette *player = SGRThemeForPage(@"player");
    for (UIColor *rail in @[SGRPlayerBarFillOver(nil, NO, NO), SGRPlayerBarFillOver(nil, YES, NO),
                            SGRPlayerBarFillOver(nil, NO, YES), SGRPlayerBarFillOver(nil, YES, YES),
                            SGRPlayerBarTrackOver(nil)]) {
        double y = brightness(player.canvas), z = brightness(rail);
        HARNESS_CHECK(MAX(y,z) / MIN(y,z) >= (contrast ? 4.5 : 3));
    }
}

static void checkBar(BOOL opaque) {
    UIColor *film = SGRBarFilmColor(UIColor.blackColor);
    CGFloat r, g, b, a;
    HARNESS_CHECK([film getRed:&r green:&g blue:&b alpha:&a] && MIN(r, MIN(g,b)) > .85);
    HARNESS_CHECK((a == 1) == opaque);
    double worst = brightness([UIColor colorWithRed:r*a green:g*a blue:b*a alpha:1]);
    for (UIColor *color in @[SGRBarTextInk(NO), SGRBarTextInk(YES), SGRBarSelectedInk()])
        HARNESS_CHECK(worst / brightness(color) >= 4.5);
}

static UIColor *filmOnBlack(UIView *host) {
    UIImageView *film = (id)host.subviews.firstObject;
    HARNESS_CHECK([film isKindOfClass:UIImageView.class] && film.image);
    uint8_t pixel[4] = {};
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef ctx = CGBitmapContextCreate(pixel, 1, 1, 8, 4, space, kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGContextDrawImage(ctx, CGRectMake(0,0,1,1), film.image.CGImage);
    CGContextRelease(ctx);
    CGColorSpaceRelease(space);
    return [UIColor colorWithRed:pixel[0]/255.0 green:pixel[1]/255.0 blue:pixel[2]/255.0 alpha:1];
}

static void checkAutomaticBars(UIView *page) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    id saved = [defaults objectForKey:SGRKeyAccentAuto];
    [defaults setBool:YES forKey:SGRKeyAccentAuto];
    SGRAccentPreferencesChanged();
    UITabBar *bar = [UITabBar new];
    UIView *platter = [[UIView alloc] initWithFrame:CGRectMake(0,0,240,60)];
    UIVisualEffectView *mini = [[UIVisualEffectView alloc] initWithFrame:platter.bounds];
    platter.traitOverrides.displayScale = mini.traitOverrides.displayScale = 2;
    sg_cardGlass = mini;
    for (NSNumber *hue in @[@0.93, @0.76]) {
        SGRAccentPublishPageColor(page, [UIColor colorWithHue:hue.doubleValue saturation:.90 brightness:.35 alpha:1]);
        HARNESS_CHECK(SGRThemeSelect(@"light"));
        SGRStyleTabBar(bar);
        SGRTintTabPane(platter, YES);
        refreshMiniTint();
        HARNESS_CHECK(bar.overrideUserInterfaceStyle == UIUserInterfaceStyleLight && mini.overrideUserInterfaceStyle == UIUserInterfaceStyleLight);
        CGFloat h, s;
        HARNESS_CHECK([bar.tintColor getHue:&h saturation:&s brightness:NULL alpha:NULL]);
        HARNESS_CHECK(fabs(h-hue.doubleValue) < .02 && s > .8);
        UIColor *tab = filmOnBlack(platter), *card = filmOnBlack(mini.contentView);
        HARNESS_CHECK(brightness(tab) > .7 && brightness(card) > .7);
        HARNESS_CHECK(brightness(tab)/brightness(bar.tintColor) >= 4.5 && brightness(tab)/brightness(bar.unselectedItemTintColor) >= 4.5);
        HARNESS_CHECK(brightness(card)/brightness(SGRBarTextInk(YES)) >= 4.5);
        HARNESS_CHECK(SGRThemeSelect(@"dark"));
        SGRStyleTabBar(bar);
        SGRTintTabPane(platter, YES);
        refreshMiniTint();
        HARNESS_CHECK(bar.overrideUserInterfaceStyle == UIUserInterfaceStyleDark && mini.overrideUserInterfaceStyle == UIUserInterfaceStyleDark);
        HARNESS_CHECK(!platter.subviews.count && !mini.contentView.subviews.count);
        HARNESS_CHECK([bar.tintColor getHue:&h saturation:&s brightness:NULL alpha:NULL]);
        HARNESS_CHECK(fabs(h-hue.doubleValue) < .02 && s > .25 && brightness(bar.tintColor)/.12 >= 4.5);
    }
    SGRAccentPublishPageColor(page, nil);
    [defaults setObject:saved forKey:SGRKeyAccentAuto];
    SGRAccentPreferencesChanged();
    puts("theme: vivid pink and purple Auto tab contrast, Light card and tab films, Dark restoration passed");
}

@interface ReuseTable : UITableView
@property (nonatomic, strong) UITableViewCell *cell;
@end
@implementation ReuseTable
- (UITableViewCell *)dequeueReusableCellWithIdentifier:(NSString *)identifier { return self.cell; }
@end

static void checkSlider(void) {
    SGModRow *row = SGSliderRow(@"Gain", @"Level", 0, 10, 1, ^double { return 3; }, ^(double value) {}, nil);
    SGModPage *settings = [[SGModPage alloc] initWithTitle:@"Audio" intro:nil sections:@[SGSection(nil, @[row])] footer:nil];
    [settings loadViewIfNeeded];
    ReuseTable *table = [ReuseTable new];
    NSIndexPath *path = [NSIndexPath indexPathForRow:0 inSection:0];
    for (NSString *name in @[@"dark", @"light", @"dark"]) {
        BOOL light = [name isEqual:@"light"];
        HARNESS_CHECK(SGRThemeSelect(name));
        table.cell = [settings tableView:table cellForRowAtIndexPath:path];
        UILabel *title = (id)SGFirstView(table.cell.contentView, ^BOOL(UIView *view) {
            return [view isKindOfClass:UILabel.class] && [((UILabel *)view).text isEqual:@"Gain"];
        });
        UISlider *slider = (id)SGFirstView(table.cell.contentView, ^BOOL(UIView *v) { return [v isKindOfClass:UISlider.class]; });
        HARNESS_CHECK(rgb(title.textColor) == (light ? 0x15171A : 0xFFFFFF));
        HARNESS_CHECK(CGColorGetAlpha(slider.maximumTrackTintColor.CGColor) == (light ? 1 : 0.16));
    }
}

static NSAttributedString *colored(NSString *text, UIColor *color) {
    return [[NSAttributedString alloc] initWithString:text attributes:color ? @{NSForegroundColorAttributeName:color} : @{}];
}

static NSInteger runColor(NSAttributedString *text, NSUInteger index) {
    return rgb([text attribute:NSForegroundColorAttributeName atIndex:index effectiveRange:NULL]);
}

static NSData *drawTitle(UILabel *label) {
    UIGraphicsImageRendererFormat *format = UIGraphicsImageRendererFormat.defaultFormat;
    format.scale = 1;
    format.preferredRange = UIGraphicsImageRendererFormatRangeStandard;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:label.bounds.size format:format];
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [label drawTextInRect:label.bounds];
    }];
    return CFBridgingRelease(CGDataProviderCopyData(CGImageGetDataProvider(image.CGImage)));
}

static void checkControls(UIView *home) {
    UIVisualEffectView *blur = [UIVisualEffectView new];
    blur.backgroundColor = [UIColor colorWithWhite:0 alpha:0.12];
    UILabel *label = [UILabel new];
    label.textColor = UIColor.whiteColor;
    label.attributedText = colored(@"Title", nil);
    [blur.contentView addSubview:label];
    [home addSubview:blur];
    HARNESS_CHECK(rgb(label.textColor) == 0x15171A);
    NSMutableAttributedString *mixed = [colored(@"abc", nil) mutableCopy];
    [mixed addAttribute:NSForegroundColorAttributeName value:UIColor.whiteColor range:NSMakeRange(1,1)];
    [mixed addAttribute:NSForegroundColorAttributeName value:UIColor.blueColor range:NSMakeRange(2,1)];
    label.attributedText = mixed;
    HARNESS_CHECK(runColor(label.attributedText, 0) == 0x15171A && runColor(label.attributedText, 1) == 0x15171A);
    HARNESS_CHECK(runColor(label.attributedText, 2) == 0x0000FF);
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    [button setTitle:@"Title" forState:UIControlStateNormal];
    [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    [home addSubview:button];
    HARNESS_CHECK(rgb(button.currentTitleColor) == 0x15171A);
    [button setTitleColor:UIColor.whiteColor forState:UIControlStateSelected];
    HARNESS_CHECK(rgb([button titleColorForState:UIControlStateSelected]) == 0x15171A);
    [button setAttributedTitle:colored(@"Again", UIColor.whiteColor) forState:UIControlStateNormal];
    HARNESS_CHECK(runColor(button.currentAttributedTitle, 0) == 0x15171A);
    UIButtonConfiguration *configuration = [UIButtonConfiguration plainButtonConfiguration];
    configuration.attributedTitle = colored(@"Configure", UIColor.whiteColor);
    configuration.baseForegroundColor = UIColor.whiteColor;
    UIButton *configured = [UIButton buttonWithConfiguration:configuration primaryAction:nil];
    [home addSubview:configured];
    HARNESS_CHECK(rgb(configured.configuration.baseForegroundColor) == 0x15171A);
    configured.configuration = configuration;
    HARNESS_CHECK(runColor(configured.configuration.attributedTitle, 0) == 0x15171A);
    [blur removeFromSuperview];
    [button removeFromSuperview];
    [configured removeFromSuperview];
    HARNESS_CHECK(rgb(button.currentTitleColor) == 0xFFFFFF && runColor(button.currentAttributedTitle, 0) == 0xFFFFFF);
    HARNESS_CHECK(rgb(configured.configuration.baseForegroundColor) == 0xFFFFFF);
    HARNESS_CHECK(runColor(label.attributedText, 1) == 0xFFFFFF && runColor(label.attributedText, 2) == 0x0000FF);
}

static void checkSubtree(UIView *home) {
    UIView *container = [UIView new];
    UILabel *child = [UILabel new];
    child.textColor = UIColor.whiteColor;
    [container addSubview:child];
    [home addSubview:container];
    HARNESS_CHECK(rgb(child.textColor) == 0x15171A);
    [container removeFromSuperview];
    HARNESS_CHECK(rgb(child.textColor) == 0xFFFFFF);
    [home addSubview:container];
    HARNESS_CHECK(rgb(child.textColor) == 0x15171A);
    child.textColor = UIColor.blueColor;
    HARNESS_CHECK(rgb(child.textColor) == 0x0000FF);
    container.backgroundColor = [UIColor colorWithWhite:1 alpha:0.15];
    HARNESS_CHECK(CGColorGetAlpha(container.backgroundColor.CGColor) == 0.15);
    UIView *scrim = [UIView new];
    scrim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.65];
    UILabel *caption = [UILabel new];
    caption.textColor = UIColor.whiteColor;
    [scrim addSubview:caption];
    UIImageView *artwork = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"music.note"]];
    [artwork addSubview:scrim];
    [home addSubview:artwork];
    HARNESS_CHECK(rgb(caption.textColor) == 0xFFFFFF);
    UIView *shelf = [UIView new];
    [home addSubview:shelf];
    UILabel *name = [UILabel new], *description = [UILabel new];
    name.accessibilityIdentifier = description.accessibilityIdentifier = @"Encore.Label-internal";
    [shelf addSubview:name];
    [shelf addSubview:description];
    themeShelfLabels(shelf);
    name.attributedText = colored(@"Rebound", UIColor.whiteColor);
    description.attributedText = colored(@"Description", nil);
    HARNESS_CHECK(runColor(name.attributedText, 0) == 0x15171A && runColor(description.attributedText, 0) == 0x515865);
    SGRSearchCardPlate *gradient = [SGRSearchCardPlate new];
    UILabel *genre = [UILabel new];
    genre.textColor = UIColor.whiteColor;
    [gradient addSubview:genre];
    [home addSubview:gradient];
    HARNESS_CHECK(rgb(genre.textColor) == 0xFFFFFF);
    SGSetInt(SGKeyLikedColor, 0xFFFF00);
    SGLikedMark *mark = [SGLikedMark new];
    [home addSubview:mark];
    [mark bind:@"spotify:track:1" selected:YES];
    HARNESS_CHECK(rgb(mark.indicator.backgroundColor) == 0 && rgb(mark.indicator.tintColor) == 0xFFFF00);
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyLikedColor];
    UIView *results = [UIView new];
    results.accessibilityIdentifier = @"AutocompleteSERPViewController";
    [home.window addSubview:results];
    HARNESS_CHECK(rgb(results.backgroundColor) == 0xF2F4F8);
    [results removeFromSuperview];
}

@interface ClearChipView : UICollectionViewCell @end
@implementation ClearChipView @end
@interface LibraryChips : UICollectionView
@property (nonatomic, copy) NSArray<UICollectionViewCell *> *chips;
@end
@implementation LibraryChips
- (NSArray<UICollectionViewCell *> *)visibleCells { return self.chips; }
@end

static UIImage *solidImage(UIColor *color, CGSize size) {
    UIGraphicsImageRendererFormat *format = UIGraphicsImageRendererFormat.defaultFormat;
    format.scale = 1;
    format.preferredRange = UIGraphicsImageRendererFormatRangeStandard;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:size format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [color setFill];
        [context fillRect:(CGRect){CGPointZero, size}];
    }];
}

static UIImage *whiteIcon(CGFloat width) {
    return [solidImage(UIColor.whiteColor, CGSizeMake(width, 12)) imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

static void checkLibraryReuse(UIWindow *window) {
    UICollectionViewCell *cell = [[_TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer alloc]
        initWithFrame:CGRectMake(0,0,390,80)];
    UIView *item = [[UIView alloc] initWithFrame:cell.bounds];
    UIView *wrapper = [[UIView alloc] initWithFrame:item.bounds];
    UIView *art = [[UIView alloc] initWithFrame:CGRectMake(0,8,64,64)];
    art.accessibilityIdentifier = @"Artwork.Row.Library";
    [cell.contentView addSubview:item];
    [item addSubview:wrapper];
    [item addSubview:art];
    UILabel *title = [UILabel new], *metadata = [UILabel new];
    for (UILabel *label in @[title, metadata]) {
        label.textColor = UIColor.whiteColor;
        label.text = @"Library";
        label.accessibilityIdentifier = @"Encore.Label-internal";
        [wrapper addSubview:label];
    }
    cell.contentView.backgroundColor = item.backgroundColor = wrapper.backgroundColor = UIColor.blackColor;
    item.accessibilityIdentifier = @"Playlist.Row.Library";
    [window addSubview:cell];
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    for (NSString *name in @[@"Playlist.Row.Library", @"ImportMusic.Row.Library"]) {
        [cell prepareForReuse];
        item.accessibilityIdentifier = name;
        BOOL action = [name isEqual:@"ImportMusic.Row.Library"];
        if (action) title.accessibilityIdentifier = metadata.accessibilityIdentifier = nil;
        title.textColor = metadata.textColor = UIColor.whiteColor;
        [cell layoutIfNeeded];
        HARNESS_CHECK(cell.window == window && rgb(item.backgroundColor) == 0xF2F4F8);
        HARNESS_CHECK(rgb(wrapper.backgroundColor) == 0xF2F4F8 && rgb(cell.contentView.backgroundColor) == 0xF2F4F8);
        HARNESS_CHECK(rgb(title.textColor) == 0x15171A && rgb(metadata.textColor) == 0x515865);
        if (action) {
            UIView *pane = art.subviews.firstObject;
            HARNESS_CHECK([pane isKindOfClass:UIVisualEffectView.class] && ((UIVisualEffectView *)pane).effect);
            HARNESS_CHECK(CGRectEqualToRect(pane.frame, art.bounds) && art.clipsToBounds && art.layer.cornerRadius == 6);
        }
        HARNESS_CHECK(SGRThemeSelect(@"dark"));
        HARNESS_CHECK(rgb(item.backgroundColor) == 0 && rgb(wrapper.backgroundColor) == 0 && rgb(cell.contentView.backgroundColor) == 0);
        HARNESS_CHECK(rgb(title.textColor) == 0xFFFFFF);
        if (!action) HARNESS_CHECK(SGRThemeSelect(@"light"));
    }
    [cell removeFromSuperview];
    puts("theme: in-window Library reuse, ImportMusic glass and titles, Dark restoration passed");
}

@interface SortBranch : UIView
@property(nonatomic) NSUInteger visits;
@end
@implementation SortBranch
- (NSArray<UIView *> *)subviews {
    self.visits++;
    return super.subviews;
}
@end

static UILabel *sortLabel(UIView *parent, NSString *identifier) {
    UILabel *label = [UILabel new];
    label.textColor = UIColor.whiteColor;
    [parent addSubview:label];
    label.accessibilityIdentifier = identifier;
    return label;
}

static void checkSearchTransition(UIView *page, UIView *field) {
    UIView *container = page.superview;
    UIControl *proxy = [_TtC18Search_FeatureImplP33_559EC12468D116245D704246CB34AE0722TransitionProxyControl new];
    field.alpha = 0;
    UIView *backing = [[UIView alloc] initWithFrame:field.frame];
    backing.backgroundColor = UIColor.whiteColor;
    backing.clipsToBounds = YES;
    backing.userInteractionEnabled = NO;
    _TtC18Search_FeatureImplP33_559EC12468D116245D704246CB34AE0729BrowseToSearchBarPushAnimator *push =
        [_TtC18Search_FeatureImplP33_559EC12468D116245D704246CB34AE0729BrowseToSearchBarPushAnimator new];
    push.containerView = container;
    push.destination = [UIViewController new];
    push.backing = backing;
    [push animateTransition:push];
    UIView *pane = backing.subviews.firstObject;
    HARNESS_CHECK(!SGIsVisibleColor(backing.layer.backgroundColor) && [pane isKindOfClass:UIVisualEffectView.class] &&
                  [pane.layer animationForKey:@"bounds.size"]);
    [push.animation stopAnimation:NO];
    [push.animation finishAnimationAtPosition:UIViewAnimatingPositionEnd];
    [backing removeFromSuperview];

    UIView *overlay = [[UIView alloc] initWithFrame:page.bounds];
    UIImage *content = [UIImage systemImageNamed:@"magnifyingglass"];
    UIImageView *bitmap = [[UIImageView alloc] initWithImage:content];
    bitmap.frame = field.frame;
    bitmap.clipsToBounds = YES;
    [page addSubview:overlay];
    [overlay addSubview:[UIImageView new]];
    [overlay addSubview:bitmap];
    [overlay addSubview:[UIView new]];
    [container addSubview:proxy];
    UIVisualEffectView *glass = (id)bitmap.subviews.firstObject;
    UIImageView *ink = (id)bitmap.subviews.lastObject;
    HARNESS_CHECK([glass isKindOfClass:UIVisualEffectView.class] && glass.effect &&
                  CGRectEqualToRect(glass.frame, bitmap.bounds) && [ink isKindOfClass:UIImageView.class] &&
                  ink.image == content && field.alpha == 0);
    [proxy removeFromSuperview];
    [overlay removeFromSuperview];
    field.alpha = 1;
}

static void checkListCanvasAndSearch(UIWindow *window) {
    UIWindow *other = [[UIWindow alloc] initWithWindowScene:window.windowScene];
    UIViewController *browse = [_TtC21Browse_BrowsePageImpl24BrowsePageViewController new];
    other.rootViewController = browse;
    UICollectionView *browseList = [[UICollectionView alloc] initWithFrame:window.bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
    browseList.accessibilityIdentifier = @"BrowsePage.ContentScrollView";
    browse.view.backgroundColor = browseList.backgroundColor = UIColor.blackColor;
    [browse.view addSubview:browseList];
    [other addSubview:browse.view];
    UIView *page = [[_TtC28YourLibrary_YourLibraryXImpl15YourLibraryView alloc] initWithFrame:window.bounds];
    UIView *content = [[_TtC21YourLibrary_CommonKit22YourLibraryContentView alloc] initWithFrame:page.bounds];
    UICollectionView *list = [[UICollectionView alloc] initWithFrame:content.bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
    list.accessibilityIdentifier = @"YourLibraryContent.collectionView";
    list.backgroundView = [UIView new];
    page.backgroundColor = content.backgroundColor = list.backgroundColor = list.backgroundView.backgroundColor = UIColor.blackColor;
    [content addSubview:list];
    [page addSubview:content];
    [window addSubview:page];
    UIView *search = [[UIView alloc] initWithFrame:window.bounds];
    search.accessibilityIdentifier = @"search.results";
    UITableView *results = [[UITableView alloc] initWithFrame:search.bounds];
    results.backgroundColor = UIColor.clearColor;
    results.backgroundView = [UIView new];
    results.backgroundView.backgroundColor = UIColor.blackColor;
    [search addSubview:results];
    UIView *field = [[_TtCCE16Encore_ButtonKitO16EncoreFoundation6Encore6Button8Tertiary alloc] initWithFrame:CGRectMake(0,0,370,48)];
    field.accessibilityIdentifier = @"SearchHeaderFind.SearchBar";
    UILabel *label = [UILabel new];
    SPTEncoreIconView *glassIcon = [SPTEncoreIconView new];
    [field addSubview:label];
    [field addSubview:glassIcon];
    [search addSubview:field];
    [window addSubview:search];
    HARNESS_CHECK(rgb(label.textColor) == 0xFFFFFF && rgb(glassIcon.foregroundColor) == 0xFFFFFF);
    checkSearchTransition(search, field);
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    HARNESS_CHECK(browseList.window == other && rgb(browseList.backgroundColor) == 0xF2F4F8 && rgb(browse.view.backgroundColor) == 0xF2F4F8);
    browseList.layer.backgroundColor = browse.view.layer.backgroundColor = UIColor.blackColor.CGColor;
    [browse viewDidLayoutSubviews];
    for (UIView *view in @[browse.view, browseList])
        HARNESS_CHECK(rgb([UIColor colorWithCGColor:view.layer.backgroundColor]) == 0xF2F4F8);
    for (UIView *view in @[page, content, list, list.backgroundView, results, results.backgroundView])
        HARNESS_CHECK(rgb([UIColor colorWithCGColor:view.layer.backgroundColor]) == 0xF2F4F8);
    HARNESS_CHECK(rgb(label.textColor) == 0x15171A && rgb(glassIcon.foregroundColor) == 0x15171A);
    label.textColor = glassIcon.foregroundColor = UIColor.blackColor;
    HARNESS_CHECK(rgb(label.textColor) == 0x15171A && rgb(glassIcon.foregroundColor) == 0x15171A);
    list.backgroundView = [UIView new];
    list.backgroundView.backgroundColor = list.backgroundColor = UIColor.blackColor;
    list.layer.backgroundColor = UIColor.blackColor.CGColor;
    SortBranch *branch = [SortBranch new];
    [list addSubview:branch];
    branch.visits = 0;
    SGRLibraryThemeList(list);
    NSLog(@"Absent Library controls: %lu subtree visits", (unsigned long)branch.visits);
    HARNESS_CHECK(branch.visits == 1);
    HARNESS_CHECK(rgb(list.backgroundView.backgroundColor) == 0xF2F4F8 && rgb([UIColor colorWithCGColor:list.layer.backgroundColor]) == 0xF2F4F8);
    SortBranch *offscreen = [SortBranch new];
    [branch addSubview:offscreen];
    UILabel *sort = sortLabel(offscreen, @"YourLibraryContent.sort");
    UILabel *grid = sortLabel(branch, @"YourLibraryContent.gridToggle");
    SortBranch *tail = [SortBranch new];
    [branch addSubview:tail];
    tail.visits = 0;
    SGRLibraryThemeList(list);
    HARNESS_CHECK(rgb(sort.textColor) == 0x15171A && rgb(grid.textColor) == 0x15171A && !tail.visits);
    offscreen.hidden = YES;
    UILabel *replacement = sortLabel(branch, @"YourLibraryContent.sort");
    offscreen.visits = 0;
    SGRLibraryThemeList(list);
    HARNESS_CHECK(!offscreen.visits && rgb(replacement.textColor) == 0x15171A);
    [replacement removeFromSuperview];
    offscreen.hidden = NO;
    offscreen.visits = 0;
    SGRLibraryThemeList(list);
    HARNESS_CHECK(offscreen.visits == 1 && rgb(sort.textColor) == 0x15171A);
    NSString *key = SGRThemeDuplicate(@"light", @"Viewport");
    HARNESS_CHECK(SGRThemeSetColor(key, @"library", @"primary", @0x123456));
    HARNESS_CHECK(rgb(sort.textColor) == 0x123456 && rgb(grid.textColor) == 0x123456);
    HARNESS_CHECK(SGRThemeSetColor(key, @"library", @"canvas", @0xCDEFFF));
    for (UIView *view in @[page, content, list, list.backgroundView])
        HARNESS_CHECK(rgb(view.backgroundColor) == 0xCDEFFF);
    HARNESS_CHECK(rgb(results.backgroundColor) == 0xF2F4F8);
    HARNESS_CHECK(SGRThemeSelect(@"dark"));
    HARNESS_CHECK(rgb(browseList.backgroundColor) == 0 && rgb(browse.view.backgroundColor) == 0);
    HARNESS_CHECK(rgb(sort.textColor) == 0xFFFFFF && rgb(grid.textColor) == 0xFFFFFF);
    other.rootViewController = nil;
    other.windowScene = nil;
    puts("theme: Browse canvas in secondary scene window, layout repaint and black reset passed");
    for (UIView *view in @[page, content, list, list.backgroundView, results.backgroundView])
        HARNESS_CHECK(rgb(view.backgroundColor) == 0);
    HARNESS_CHECK(CGColorGetAlpha(results.backgroundColor.CGColor) == 0);
    HARNESS_CHECK(rgb(label.textColor) == 0xFFFFFF && rgb(glassIcon.foregroundColor) == 0xFFFFFF);
    [search removeFromSuperview];
    [page removeFromSuperview];
    HARNESS_CHECK(SGRThemeDelete(key));
    puts("theme: Library viewport, replacement background, Search table and live Search field passed");
}

static void checkSearchInk(UIWindow *window) {
    UIViewController *pushed = [UIViewController new];
    UIViewController *header = [_TtC18Search_FeatureImpl20HeaderViewController new];
    [pushed addChildViewController:header];
    [pushed.view addSubview:header.view];
    [header didMoveToParentViewController:pushed];
    UIView *results = [[UIView alloc] initWithFrame:window.bounds];
    results.accessibilityIdentifier = @"AutocompleteSERPViewController";
    [pushed.view addSubview:results];
    UICollectionView *list = [[_TtC18Search_FeatureImpl29TouchCancellingCollectionView alloc]
        initWithFrame:results.bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
    list.backgroundColor = UIColor.blackColor;
    [results addSubview:list];
    [window addSubview:pushed.view];
    NSMutableArray<UICollectionViewCell *> *cells = [NSMutableArray array];
    NSMutableArray<UILabel *> *titles = [NSMutableArray array], *metadata = [NSMutableArray array];
    for (NSString *identifier in @[@"Components.AlbumRowSearch", @"Components.UI.TrackRowSearch"]) {
        UICollectionViewCell *cell = [[_TtC12Element_List18CollectionViewCell alloc] initWithFrame:CGRectMake(0,0,320,72)];
        cell.backgroundColor = UIColor.blackColor;
        [list addSubview:cell];
        [cells addObject:cell];
        UIView *row = [[UIView alloc] initWithFrame:cell.bounds];
        row.accessibilityIdentifier = identifier;
        [cell.contentView addSubview:row];
        UILabel *title = [UILabel new], *artist = [UILabel new];
        artist.frame = CGRectMake(0,24,180,16);
        title.accessibilityIdentifier = artist.accessibilityIdentifier = @"Encore.Label-internal";
        title.textColor = UIColor.whiteColor;
        title.text = @"Record";
        artist.attributedText = colored(@"Artist", SGColorRGB(0xB3B3B3));
        [row addSubview:title];
        [row addSubview:artist];
        [titles addObject:title];
        [metadata addObject:artist];
    }
    UIView *bar = [UIView new];
    bar.accessibilityIdentifier = @"SearchBarSearch";
    UITextField *field = [[UITextField alloc] initWithFrame:CGRectMake(0,0,320,44)];
    field.textColor = field.tintColor = UIColor.whiteColor;
    field.attributedText = colored(@"Bladee", UIColor.whiteColor);
    field.attributedPlaceholder = colored(@"Search", UIColor.whiteColor);
    [bar addSubview:field];
    UITextView *query = [[UITextView alloc] initWithFrame:CGRectMake(0,44,320,44)];
    query.attributedText = colored(@"Bladee", UIColor.whiteColor);
    query.textColor = query.tintColor = UIColor.whiteColor;
    query.typingAttributes = @{NSForegroundColorAttributeName: UIColor.whiteColor};
    [header.view addSubview:query];
    [header.view addSubview:bar];
    UICollectionViewCell *hint = [[_TtC12Element_List18CollectionViewCell alloc] initWithFrame:CGRectMake(0,0,320,48)];
    hint.backgroundColor = UIColor.blackColor;
    [list addSubview:hint];
    [cells addObject:hint];
    UIView *suggestion = [UIView new];
    suggestion.accessibilityIdentifier = @"Components.UI.AutocompleteRowSearch";
    SPTEncoreIconView *icon = [SPTEncoreIconView new];
    icon.foregroundColor = UIColor.whiteColor;
    [suggestion addSubview:icon];
    UIImage *image = whiteIcon(12);
    UIImageView *arrow = [[UIImageView alloc] initWithImage:image];
    arrow.tintColor = UIColor.whiteColor;
    [suggestion addSubview:arrow];
    [hint.contentView addSubview:suggestion];
    UIButton *clear = [UIButton buttonWithType:UIButtonTypeCustom];
    clear.tintColor = UIColor.whiteColor;
    [clear setImage:image forState:UIControlStateNormal];
    [bar addSubview:clear];
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    query.accessibilityIdentifier = @"SearchBarSearch.TextField";
    [list layoutSubviews];
    HARNESS_CHECK(rgb(list.backgroundColor) == 0xF2F4F8);
    for (UICollectionViewCell *cell in cells) {
        [cell prepareForReuse];
        HARNESS_CHECK(rgb(cell.backgroundColor) == 0);
        [cell layoutSubviews];
        HARNESS_CHECK(rgb(cell.backgroundColor) == 0xF2F4F8);
    }
    for (UILabel *title in titles) HARNESS_CHECK(rgb(title.textColor) == 0x15171A);
    for (UILabel *artist in metadata) HARNESS_CHECK(runColor(artist.attributedText, 0) == 0x515865);
    HARNESS_CHECK(rgb(icon.foregroundColor) == 0x15171A && rgb(arrow.tintColor) == 0x15171A);
    HARNESS_CHECK(arrow.image.renderingMode == UIImageRenderingModeAlwaysTemplate);
    HARNESS_CHECK(rgb(clear.tintColor) == 0x15171A && clear.currentImage.renderingMode == UIImageRenderingModeAlwaysTemplate);
    HARNESS_CHECK(runColor(field.attributedText, 0) == 0x15171A && runColor(field.attributedPlaceholder, 0) == 0x515865);
    HARNESS_CHECK(rgb(field.tintColor) == SGRAccentRGB());
    HARNESS_CHECK(rgb(query.textColor) == 0x15171A && runColor(query.attributedText, 0) == 0x15171A);
    HARNESS_CHECK(rgb(query.typingAttributes[NSForegroundColorAttributeName]) == 0x15171A && rgb(query.tintColor) == SGRAccentRGB());
    query.textColor = query.tintColor = UIColor.whiteColor;
    query.selectedRange = NSMakeRange(query.text.length, 0);
    query.typingAttributes = @{NSForegroundColorAttributeName: UIColor.whiteColor, NSKernAttributeName: @2};
    [query insertText:@"!"];
    HARNESS_CHECK([query.text isEqual:@"Bladee!"] && runColor(query.attributedText, 6) == 0x15171A);
    NSAttributedString *edited = [[NSAttributedString alloc] initWithString:@"Edited query"
        attributes:@{NSForegroundColorAttributeName: UIColor.whiteColor, NSKernAttributeName: @1}];
    query.attributedText = edited;
    NSDictionary *typing = @{NSForegroundColorAttributeName: UIColor.whiteColor, NSKernAttributeName: @3};
    query.typingAttributes = typing;
    HARNESS_CHECK(runColor(query.attributedText, 0) == 0x15171A && rgb(query.tintColor) == SGRAccentRGB());
    HARNESS_CHECK(rgb(query.typingAttributes[NSForegroundColorAttributeName]) == 0x15171A && [query.typingAttributes[NSKernAttributeName] isEqual:@3]);
    field.textColor = UIColor.whiteColor;
    HARNESS_CHECK(rgb(field.textColor) == 0x15171A);
    field.attributedText = colored(@"New query", UIColor.whiteColor);
    field.attributedPlaceholder = colored(@"Find", UIColor.whiteColor);
    HARNESS_CHECK(runColor(field.attributedText, 0) == 0x15171A && runColor(field.attributedPlaceholder, 0) == 0x515865);
    field.text = @"Latest input";
    [query removeFromSuperview];
    [clear removeFromSuperview];
    UITextView *late = [[UITextView alloc] initWithFrame:query.frame];
    late.attributedText = colored(@"Late", UIColor.whiteColor);
    late.tintColor = UIColor.whiteColor;
    late.typingAttributes = typing;
    [header.view addSubview:late];
    late.accessibilityIdentifier = @"SearchBarSearch.TextField";
    UIImageView *lateIcon = [[UIImageView alloc] initWithImage:image];
    lateIcon.tintColor = UIColor.whiteColor;
    [bar addSubview:lateIcon];
    [list layoutSubviews];
    HARNESS_CHECK(runColor(late.attributedText, 0) == 0x15171A && rgb(lateIcon.tintColor) == 0x15171A);
    NSString *key = SGRThemeDuplicate(@"light", @"Query");
    HARNESS_CHECK(SGRThemeSetColor(key, nil, @"primary", @0x123456));
    [list layoutSubviews];
    HARNESS_CHECK(rgb(late.typingAttributes[NSForegroundColorAttributeName]) == 0x123456 && rgb(lateIcon.tintColor) == 0x123456);
    HARNESS_CHECK(SGRThemeSelect(@"dark"));
    HARNESS_CHECK([late.typingAttributes isEqual:typing] && runColor(late.attributedText, 0) == 0xFFFFFF);
    HARNESS_CHECK(lateIcon.image == image && rgb(lateIcon.tintColor) == 0xFFFFFF);
    HARNESS_CHECK(SGRThemeDelete(key));
    HARNESS_CHECK([field.text isEqual:@"Latest input"] && rgb(field.textColor) == 0xFFFFFF && rgb(field.tintColor) == 0xFFFFFF);
    HARNESS_CHECK([field.placeholder isEqual:@"Find"] && runColor(field.attributedPlaceholder, 0) == 0xFFFFFF);
    HARNESS_CHECK([query.attributedText isEqual:edited] && [query.typingAttributes isEqual:typing]);
    HARNESS_CHECK(rgb(query.textColor) == 0xFFFFFF && rgb(query.tintColor) == 0xFFFFFF);
    puts("theme: pushed Search UITextView query, typed and attributed edits, typing attributes, cursor and Dark restoration passed");
    HARNESS_CHECK(arrow.image == image && clear.currentImage == image && rgb(icon.foregroundColor) == 0xFFFFFF);
    for (UILabel *title in titles) HARNESS_CHECK(rgb(title.textColor) == 0xFFFFFF);
    for (UILabel *artist in metadata) HARNESS_CHECK(runColor(artist.attributedText, 0) == 0xB3B3B3);
    HARNESS_CHECK(rgb(list.backgroundColor) == 0 && rgb(cells.firstObject.backgroundColor) == 0);
    [pushed.view removeFromSuperview];
    puts("theme: pushed Search list and reused Album/Track rows, metadata, suggestions and header ink passed");
}

static void checkHeaderScrim(UIWindow *window) {
    UIView *header = [_TtC28YourLibrary_YourLibraryXImpl21YourLibraryHeaderView new];
    UIButton *search = [UIButton buttonWithType:UIButtonTypeCustom];
    search.accessibilityIdentifier = @"YourLibraryHeader.search";
    UIImage *original = whiteIcon(20);
    [search setImage:original forState:UIControlStateNormal];
    UIView *plus = [UIControl new];
    plus.accessibilityIdentifier = @"YourLibraryHeader.plus";
    UIImageView *add = [[UIImageView alloc] initWithImage:original];
    search.tintColor = add.tintColor = UIColor.whiteColor;
    [header addSubview:search];
    [header addSubview:plus];
    CAGradientLayer *fade = libraryFade(header);
    NSArray *stock = fade.colors;
    UIView *scrim = [_TtCO22Reprise_LiquidGlassKit11LiquidGlass12GradientView new];
    [header addSubview:scrim];
    CAGradientLayer *native = [CAGradientLayer layer];
    NSArray *stops = @[(id)[UIColor.blackColor colorWithAlphaComponent:0.75].CGColor, (id)UIColor.clearColor.CGColor];
    native.colors = stops;
    [scrim.layer addSublayer:native];
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    [window addSubview:header];
    [plus addSubview:add];
    HARNESS_CHECK(search.currentImage.renderingMode == UIImageRenderingModeAlwaysTemplate && rgb(search.tintColor) == 0x15171A);
    HARNESS_CHECK(add.image.renderingMode == UIImageRenderingModeAlwaysTemplate && rgb(add.tintColor) == 0x15171A);
    for (CAGradientLayer *layer in @[fade, native]) {
        HARNESS_CHECK(rgb([UIColor colorWithCGColor:(__bridge CGColorRef)layer.colors.firstObject]) == 0xF2F4F8);
        HARNESS_CHECK(CGColorGetAlpha((__bridge CGColorRef)layer.colors.lastObject) == 0);
    }
    HARNESS_CHECK(CGColorGetAlpha((__bridge CGColorRef)native.colors.firstObject) == 0.75);
    fade.colors = stock;
    native.colors = stops;
    backRootChips(header, nil);
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:(__bridge CGColorRef)fade.colors.firstObject]) == 0xF2F4F8);
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:(__bridge CGColorRef)native.colors.firstObject]) == 0xF2F4F8);
    HARNESS_CHECK(SGRThemeSelect(@"dark"));
    HARNESS_CHECK([fade.colors isEqual:stock] && [native.colors isEqual:stops]);
    HARNESS_CHECK(search.currentImage == original && add.image == original);
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    HARNESS_CHECK(rgb(search.tintColor) == 0x15171A && rgb(add.tintColor) == 0x15171A);
    HARNESS_CHECK(search.currentImage.renderingMode == UIImageRenderingModeAlwaysTemplate && add.image.renderingMode == UIImageRenderingModeAlwaysTemplate);
    HARNESS_CHECK(SGRThemeSelect(@"dark"));
    puts("theme: Library Search and Add template ink on attachment and live switch passed");
    [header removeFromSuperview];
    puts("theme: detached Library header, native scrim and owned fade, layout repaint and exact Dark reset passed");
}

static UICollectionView *darkSearchResults(UIWindow *window) {
    HARNESS_CHECK(!SGRThemeEnabled());
    SEL add = @selector(addObserver:selector:name:object:);
    Method method = class_getInstanceMethod(NSNotificationCenter.class, add);
    IMP original = method_getImplementation(method);
    __block NSUInteger observers = 0;
    IMP probe = imp_implementationWithBlock(^(NSNotificationCenter *center, id observer, SEL selector, NSString *name, id object) {
        if ([name isEqual:SGPageThemeDidChange]) ++observers;
        ((void (*)(id, SEL, id, SEL, NSString *, id))original)(center, add, observer, selector, name, object);
    });
    method_setImplementation(method, probe);
    _TtC18Search_FeatureImpl29TouchCancellingCollectionView *list =
        [[_TtC18Search_FeatureImpl29TouchCancellingCollectionView alloc] initWithFrame:window.bounds
                                                             collectionViewLayout:[UICollectionViewFlowLayout new]];
    list.accessibilityIdentifier = @"search.results";
    list.result = [[_TtC12Element_List18CollectionViewCell alloc] initWithFrame:CGRectMake(0,0,320,72)];
    UIImageView *art = [[UIImageView alloc] initWithImage:solidImage(UIColor.blueColor, CGSizeMake(48,48))];
    [list.result.contentView addSubview:art];
    [list addSubview:list.result];
    [window addSubview:list];
    [list layoutIfNeeded];
    method_setImplementation(method, original);
    imp_removeBlock(probe);
    HARNESS_CHECK(!observers);
    return list;
}

static NSArray *washStops(UICollectionView *list) {
    [list layoutIfNeeded];
    CAGradientLayer *wash = (id)list.backgroundView.layer.sublayers.firstObject;
    HARNESS_CHECK([wash isKindOfClass:CAGradientLayer.class]);
    return wash.colors;
}

static void checkDarkFirstLists(UIWindow *window, UICollectionView *search) {
    NSArray *stockWash = washStops(search);
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:(__bridge CGColorRef)stockWash.firstObject]) != 0xFFFFFF);
    UICollectionViewCell *result = search.visibleCells.firstObject;
    UIView *card = result.subviews.firstObject;
    UIColor *stockCard = card.backgroundColor;
    UILabel *name = [[UILabel alloc] initWithFrame:CGRectMake(64,8,180,24)];
    UILabel *kind = [[UILabel alloc] initWithFrame:CGRectMake(64,36,180,20)];
    name.text = @"TV Girl";
    kind.text = @"Artist";
    name.textColor = UIColor.whiteColor;
    SPTEncoreIconView *badge = [SPTEncoreIconView new];
    badge.foregroundColor = UIColor.whiteColor;
    for (UIView *view in @[name, kind, badge]) [result.contentView addSubview:view];
    SGBackgroundSelect(SGBackgroundSolid);
    [search layoutIfNeeded];
    HARNESS_CHECK(!search.backgroundView && CGColorGetAlpha(card.layer.backgroundColor) < 1);
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    [search layoutIfNeeded];
    HARNESS_CHECK(rgb(name.textColor) == 0x15171A && rgb(badge.foregroundColor) == 0x15171A);
    HARNESS_CHECK(rgb(card.backgroundColor) == 0xFFFFFF && CGColorGetAlpha(card.layer.backgroundColor) < 1);
    HARNESS_CHECK(rgb(kind.textColor) != rgb(name.textColor) && (0.35 + 0.05) / brightness(kind.textColor) >= 4.5);
    NSString *tinted = SGRThemeDuplicate(@"dark", @"Search");
    HARNESS_CHECK(SGRThemeSetColor(tinted, nil, @"primary", @0xFFEEDD));
    HARNESS_CHECK(SGRThemeSetColor(tinted, nil, @"secondary", @0xCCEEFF));
    [search layoutIfNeeded];
    HARNESS_CHECK(rgb(name.textColor) == 0xFFEEDD && rgb(badge.foregroundColor) == 0xFFEEDD);
    HARNESS_CHECK(rgb(kind.textColor) == 0xCCEEFF);
    HARNESS_CHECK(SGRThemeDelete(tinted));
    SGBackgroundSelect(SGBackgroundDefault);
    HARNESS_CHECK([washStops(search) isEqual:stockWash] && [card.backgroundColor isEqual:stockCard]);
    UIView *cell = [[_TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer alloc]
        initWithFrame:CGRectMake(0,0,390,80)];
    UIView *header = [[_TtC28YourLibrary_YourLibraryXImpl21YourLibraryHeaderView alloc] initWithFrame:CGRectMake(0,0,390,142)];
    UIView *filters = [[_TtC21YourLibrary_CommonKit35YourLibraryHeaderContentFiltersView alloc]
        initWithFrame:CGRectMake(0,70,390,44)];
    LibraryChips *chips = [[LibraryChips alloc] initWithFrame:filters.bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
    chips.accessibilityIdentifier = @"Layout.CollectionView";
    UICollectionViewCell *outer = [[UICollectionViewCell alloc] initWithFrame:CGRectMake(0,0,96,36)];
    ClearChipView *clear = [[ClearChipView alloc] initWithFrame:CGRectMake(96,0,32,32)];
    clear.contentView.layer.cornerRadius = 16;
    clear.contentView.backgroundColor = UIColor.blackColor;
    clear.selected = YES;
    UIView *dismiss = [UIView new];
    dismiss.tintColor = UIColor.whiteColor;
    CAShapeLayer *cross = [CAShapeLayer layer];
    cross.fillColor = UIColor.whiteColor.CGColor;
    cross.strokeColor = UIColor.lightGrayColor.CGColor;
    [dismiss.layer addSublayer:cross];
    [clear.contentView addSubview:dismiss];
    SPTEncoreIconView *close = [SPTEncoreIconView new];
    close.accessibilityIdentifier = @"Encore.IconView";
    close.foregroundColor = close.activeForegroundColor = UIColor.whiteColor;
    [dismiss addSubview:close];
    UICollectionViewCell *flat = [[UICollectionViewCell alloc] initWithFrame:CGRectMake(128,0,60,32)];
    flat.selected = YES;
    UILabel *flatTitle = [UILabel new];
    flatTitle.textColor = UIColor.whiteColor;
    [flat.contentView addSubview:flatTitle];
    chips.chips = @[outer, clear, flat];
    for (UICollectionViewCell *visible in chips.chips) [chips addSubview:visible];
    [filters addSubview:chips];
    UIView *pill = [[UIView alloc] initWithFrame:CGRectMake(2,2,92,32)];
    pill.layer.cornerRadius = 16;
    pill.clipsToBounds = YES;
    outer.backgroundColor = outer.contentView.backgroundColor = pill.backgroundColor = UIColor.blackColor;
    [outer.contentView addSubview:pill];
    UIButton *chip = [UIButton buttonWithType:UIButtonTypeCustom], *sort = [UIButton buttonWithType:UIButtonTypeCustom];
    UIView *sortRow = [UIView new];
    sortRow.accessibilityIdentifier = @"YourLibraryContent.sort";
    SPTEncoreIconView *sortIcon = [SPTEncoreIconView new];
    sortIcon.accessibilityIdentifier = @"Components.UI.SortArrowsIcon";
    sortIcon.foregroundColor = sortIcon.activeForegroundColor = UIColor.whiteColor;
    [sortRow addSubview:sortIcon];
    UIImage *original = whiteIcon(12), *replacement = whiteIcon(8);
    UIImageView *arrows = [[UIImageView alloc] initWithImage:original];
    [sort setImage:original forState:UIControlStateNormal];
    [sort setImage:replacement forState:UIControlStateSelected];
    UIButtonConfiguration *look = [UIButtonConfiguration plainButtonConfiguration];
    look.image = original;
    look.baseForegroundColor = UIColor.whiteColor;
    look.imageColorTransformer = ^UIColor *(UIColor *input) { return UIColor.whiteColor; };
    UIButton *order = [UIButton buttonWithConfiguration:look primaryAction:nil];
    [sortRow addSubview:order];
    NSTextAttachment *attachment = [NSTextAttachment new];
    attachment.image = original;
    attachment.bounds = CGRectMake(1,2,12,12);
    UILabel *inlineIcon = [UILabel new];
    inlineIcon.attributedText = [NSAttributedString attributedStringWithAttachment:attachment];
    [sortRow addSubview:inlineIcon];
    UIButton *grid = [UIButton buttonWithConfiguration:look primaryAction:nil];
    grid.accessibilityIdentifier = @"YourLibraryContent.gridToggle";
    grid.tintColor = sort.tintColor = arrows.tintColor = UIColor.whiteColor;
    for (UIButton *button in @[chip, sort]) {
        [button setTitle:@"Order" forState:UIControlStateNormal];
        [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    }
    [pill addSubview:chip];
    [sortRow addSubview:arrows];
    [sortRow addSubview:sort];
    [header addSubview:sortRow];
    [header addSubview:grid];
    [window addSubview:header];
    [header addSubview:filters];
    [window addSubview:cell];
    CAGradientLayer *fade = libraryFade(header);
    backRootChips(header, filters);
    CALayer *backing = header.layer.sublayers.firstObject;
    CALayer *edge = backing.sublayers.firstObject;
    UIView *item = [[UIView alloc] initWithFrame:cell.bounds];
    UIView *art = [[UIView alloc] initWithFrame:CGRectMake(0,0,48,48)];
    item.accessibilityIdentifier = @"Playlist.Row.Library";
    art.accessibilityIdentifier = @"Artwork.Row.Library";
    UIView *content = [[UIView alloc] initWithFrame:item.bounds];
    content.backgroundColor = item.backgroundColor = UIColor.blackColor;
    UILabel *title = [UILabel new], *metadata = [UILabel new];
    for (UILabel *label in @[title, metadata]) {
        label.accessibilityIdentifier = @"Encore.Label-internal";
        label.textColor = UIColor.whiteColor;
        label.attributedText = colored(@"Library", UIColor.whiteColor);
        [content addSubview:label];
    }
    UIView *pin = [[UIView alloc] initWithFrame:CGRectMake(0,0,12,12)];
    pin.accessibilityIdentifier = @"Components.UI.PinIcon";
    pin.hidden = YES;
    [content addSubview:pin];
    [cell addSubview:item];
    [item addSubview:art];
    [item addSubview:content];
    styleDetails(cell, item, NO);
    pinnedGroup(cell, item);
    hairline(cell, art);
    CALayer *panel = item.layer.sublayers.firstObject, *divider = cell.layer.sublayers.lastObject;
    HARNESS_CHECK(!SGRThemeEnabled() && !layerAssociations && !layerObservers);
    HARNESS_CHECK(CGColorEqualToColor(panel.backgroundColor, SGRElevated(UIColor.blackColor).CGColor));
    HARNESS_CHECK(CGColorEqualToColor(backing.backgroundColor, UIColor.blackColor.CGColor));
    HARNESS_CHECK(CGColorEqualToColor(divider.backgroundColor, SGRHairline().CGColor));
    HARNESS_CHECK(CGColorEqualToColor(edge.backgroundColor, SGRHairline().CGColor));
    NSArray *stockFade = fade.colors;
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:(__bridge CGColorRef)washStops(search).firstObject]) == 0xFFFFFF);
    HARNESS_CHECK(runColor(title.attributedText, 0) == 0x15171A && rgb(metadata.textColor) == 0x515865);
    HARNESS_CHECK(rgb(chip.currentTitleColor) == 0x15171A && rgb(sort.currentTitleColor) == 0x15171A);
    HARNESS_CHECK(rgb(clear.contentView.backgroundColor) == 0xFFFFFF && rgb(dismiss.tintColor) == 0x15171A);
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:cross.fillColor]) == 0x15171A && rgb([UIColor colorWithCGColor:cross.strokeColor]) == 0x15171A);
    HARNESS_CHECK(rgb(flatTitle.textColor) == 0x15171A);
    HARNESS_CHECK(rgb(order.configuration.imageColorTransformer(UIColor.whiteColor)) == 0x15171A);
    UIButtonConfiguration *edited = order.configuration;
    edited.title = @"Order";
    order.configuration = edited;
    for (SPTEncoreIconView *icon in @[close, sortIcon]) {
        HARNESS_CHECK(rgb(icon.foregroundColor) == 0x15171A && rgb(icon.activeForegroundColor) == 0x15171A);
        icon.foregroundColor = icon.activeForegroundColor = UIColor.whiteColor;
        HARNESS_CHECK(rgb(icon.foregroundColor) == 0x15171A && rgb(icon.activeForegroundColor) == 0x15171A);
    }
    sortIcon.foregroundColor = UIColor.greenColor;
    HARNESS_CHECK([sortIcon.foregroundColor isEqual:UIColor.greenColor]);
    close.activeForegroundColor = UIColor.lightGrayColor;
    HARNESS_CHECK(rgb(close.activeForegroundColor) == 0x15171A);
    NSTextAttachment *shown = [inlineIcon.attributedText attribute:NSAttachmentAttributeName atIndex:0 effectiveRange:NULL];
    HARNESS_CHECK(shown.image.renderingMode == UIImageRenderingModeAlwaysTemplate && CGRectEqualToRect(shown.bounds, attachment.bounds));
    HARNESS_CHECK(runColor(inlineIcon.attributedText, 0) == 0x15171A);
    HARNESS_CHECK(CGColorGetAlpha(outer.layer.backgroundColor) == 0 && CGColorGetAlpha(outer.contentView.layer.backgroundColor) == 0);
    HARNESS_CHECK(rgb(pill.backgroundColor) == 0xFFFFFF && pill.layer.cornerRadius == 16 && pill.clipsToBounds);
    HARNESS_CHECK(arrows.image.renderingMode == UIImageRenderingModeAlwaysTemplate && rgb(arrows.tintColor) == 0x15171A);
    HARNESS_CHECK(sort.currentImage.renderingMode == UIImageRenderingModeAlwaysTemplate && rgb(sort.tintColor) == 0x15171A);
    HARNESS_CHECK([sort imageForState:UIControlStateSelected].renderingMode == UIImageRenderingModeAlwaysTemplate);
    HARNESS_CHECK(grid.configuration.image.renderingMode == UIImageRenderingModeAlwaysTemplate && rgb(grid.tintColor) == 0x15171A);
    arrows.image = replacement;
    [sort setImage:replacement forState:UIControlStateNormal];
    look.image = replacement;
    grid.configuration = look;
    for (UIImage *image in @[arrows.image, sort.currentImage, grid.configuration.image])
        HARNESS_CHECK(image.renderingMode == UIImageRenderingModeAlwaysTemplate && image.size.width == 8);
    outer.selected = YES;
    SGRLibraryThemeFilters(filters);
    HARNESS_CHECK(rgb(chip.currentTitleColor) == 0xFFFFFF && rgb(pill.backgroundColor) == rgb(SGRAccent()));
    HARNESS_CHECK(pill.layer.cornerRadius == 16 && pill.clipsToBounds && CGColorGetAlpha(outer.layer.backgroundColor) == 0);
    pin.hidden = NO;
    styleDetails(cell, item, NO);
    HARNESS_CHECK(CGColorGetAlpha(content.layer.backgroundColor) == 0 && rgb(item.backgroundColor) == 0xF2F4F8);
    HARNESS_CHECK(CGRectEqualToRect(panel.frame, CGRectMake(8,4,374,72)) && panel.cornerRadius > 0);
    HARNESS_CHECK(rgb(title.textColor) == 0x15171A && runColor(metadata.attributedText, 0) == 0x515865);
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:panel.backgroundColor]) == 0xFFFFFF);
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:backing.backgroundColor]) == 0xF2F4F8);
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:(__bridge CGColorRef)fade.colors.firstObject]) == 0xF2F4F8);
    HARNESS_CHECK(CGColorGetAlpha(divider.backgroundColor) == 1 && CGColorGetAlpha(edge.backgroundColor) == 1);
    NSString *key = SGRThemeDuplicate(@"light", @"Library");
    HARNESS_CHECK(SGRThemeSetColor(key, @"library", @"canvas", @0xCDEFFF));
    HARNESS_CHECK(SGRThemeSetColor(key, @"library", @"card", @0xDDEEFF));
    HARNESS_CHECK(SGRThemeSetColor(key, @"library", @"primary", @0x123456));
    HARNESS_CHECK(rgb(title.textColor) == 0x123456 && rgb(sort.currentTitleColor) == 0x123456);
    HARNESS_CHECK(rgb(item.backgroundColor) == 0xCDEFFF && rgb(arrows.tintColor) == 0x123456 && rgb(grid.tintColor) == 0x123456);
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:cross.fillColor]) == 0x123456);
    HARNESS_CHECK(rgb(chip.currentTitleColor) == 0xDDEEFF);
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:backing.backgroundColor]) == 0xCDEFFF);
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:(__bridge CGColorRef)fade.colors.firstObject]) == 0xCDEFFF);
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:panel.backgroundColor]) == 0xDDEEFF);
    item.accessibilityIdentifier = @"Components.UI.CardLibrary";
    art.accessibilityIdentifier = @"Components.UI.CardLibrary.Artwork";
    SGRLibraryRefreshRowLayers(cell);
    HARNESS_CHECK(!panel.superlayer && divider.hidden && item.layer.sublayers.firstObject == art.layer);
    HARNESS_CHECK(rgb(item.backgroundColor) == 0xCDEFFF && rgb(content.backgroundColor) == 0xCDEFFF);
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    HARNESS_CHECK(!panel.superlayer && rgb(item.backgroundColor) == 0xF2F4F8 && rgb(content.backgroundColor) == 0xF2F4F8);
    item.accessibilityIdentifier = @"Playlist.Row.Library";
    art.accessibilityIdentifier = @"Artwork.Row.Library";
    HARNESS_CHECK(SGRThemeSelect(key));
    hairline(cell, nil);
    [cell removeFromSuperview];
    UIView *detached = [[UIView alloc] initWithFrame:cell.bounds];
    UIView *row = [[UIView alloc] initWithFrame:cell.bounds];
    [detached addSubview:row];
    pinnedGroup(detached, row);
    CALayer *cached = row.layer.sublayers.firstObject;
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:cached.backgroundColor]) != 0xDDEEFF);
    [window addSubview:detached];
    pinnedGroup(detached, row);
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:cached.backgroundColor]) == 0xDDEEFF);
    [detached removeFromSuperview];
    [window addSubview:cell];
    pinnedGroup(cell, item);
    hairline(cell, art);
    HARNESS_CHECK(panel == item.layer.sublayers.firstObject && rgb([UIColor colorWithCGColor:panel.backgroundColor]) == 0xDDEEFF);
    HARNESS_CHECK(SGRThemeSelect(@"dark"));
    HARNESS_CHECK([washStops(search) isEqual:stockWash]);
    [search removeFromSuperview];
    puts("theme: Dark-first Search wash, zero theme observers, Light repaint and exact Dark restoration passed");
    HARNESS_CHECK(!SGRThemeEnabled() && !layerAssociations && !layerObservers);
    HARNESS_CHECK(CGColorEqualToColor(panel.backgroundColor, SGRElevated(UIColor.blackColor).CGColor));
    HARNESS_CHECK(CGColorEqualToColor(divider.backgroundColor, SGRHairline().CGColor));
    HARNESS_CHECK(CGColorEqualToColor(edge.backgroundColor, SGRHairline().CGColor));
    HARNESS_CHECK(CGColorEqualToColor(backing.backgroundColor, UIColor.blackColor.CGColor));
    HARNESS_CHECK([fade.colors isEqual:stockFade]);
    HARNESS_CHECK(rgb(title.textColor) == 0xFFFFFF && [metadata.textColor isEqual:SGRSecondary()]);
    HARNESS_CHECK(rgb(content.backgroundColor) == 0 && rgb(item.backgroundColor) == 0);
    HARNESS_CHECK(rgb(chip.currentTitleColor) == 0xFFFFFF && rgb(sort.currentTitleColor) == 0xFFFFFF);
    HARNESS_CHECK(rgb(outer.backgroundColor) == 0 && rgb(outer.contentView.backgroundColor) == 0 && rgb(pill.backgroundColor) == 0);
    HARNESS_CHECK(arrows.image == replacement && sort.currentImage == replacement && grid.configuration.image == replacement);
    HARNESS_CHECK([sort imageForState:UIControlStateSelected] == replacement && replacement.renderingMode == UIImageRenderingModeAlwaysOriginal);
    HARNESS_CHECK(rgb(arrows.tintColor) == 0xFFFFFF && rgb(sort.tintColor) == 0xFFFFFF && rgb(grid.tintColor) == 0xFFFFFF);
    HARNESS_CHECK(rgb(clear.contentView.backgroundColor) == 0 && rgb(dismiss.tintColor) == 0xFFFFFF);
    HARNESS_CHECK(CGColorEqualToColor(cross.fillColor, UIColor.whiteColor.CGColor) && CGColorEqualToColor(cross.strokeColor, UIColor.lightGrayColor.CGColor));
    HARNESS_CHECK(rgb(order.configuration.imageColorTransformer(UIColor.blackColor)) == 0xFFFFFF);
    HARNESS_CHECK([order.configuration.title isEqual:@"Order"]);
    HARNESS_CHECK([close.foregroundColor isEqual:UIColor.whiteColor] && [close.activeForegroundColor isEqual:UIColor.lightGrayColor]);
    HARNESS_CHECK([sortIcon.foregroundColor isEqual:UIColor.greenColor] && [sortIcon.activeForegroundColor isEqual:UIColor.whiteColor]);
    HARNESS_CHECK([inlineIcon.attributedText attribute:NSAttachmentAttributeName atIndex:0 effectiveRange:NULL] == attachment);
    HARNESS_CHECK(attachment.image == original && original.renderingMode == UIImageRenderingModeAlwaysOriginal);
    [cell removeFromSuperview];
    [header removeFromSuperview];
    HARNESS_CHECK(SGRThemeDelete(key));
    puts("theme: Dark-first Library layers, live override, reuse, exact restoration; zero layer associations and observers");
    puts("theme: Library rounded pills, canvas pin surround, template icons, live replacements and Dark originals passed");
    puts("theme: ClearChip, missing pill, shape glyphs, sort attachment and transformer restoration passed");
    puts("theme: baked Encore inks, late assignments, chromatic preservation and exact Dark reset passed");
}

static void checkEditing(UIView *home, UILabel *title) {
    HARNESS_CHECK(!SGRThemeRename(@"light", @"Changed") && !SGRThemeDelete(@"artwork"));
    NSString *key = SGRThemeDuplicate(@"light", @"Sea");
    HARNESS_CHECK(key && SGRThemeRename(key, @"Ocean"));
    HARNESS_CHECK(!SGRThemeRename(key, @"\n") && !SGRThemeSetColor(key, nil, @"card", @YES));
    HARNESS_CHECK(SGRThemeSetColor(key, nil, @"primary", @0x152535));
    HARNESS_CHECK(SGRThemeSetColor(key, nil, @"card", @0xFFEEFF));
    for (NSString *page in @[@"home", @"library", @"detail", @"player"]) {
        HARNESS_CHECK(SGRThemeSetColor(key, page, @"primary", @0x123456));
        HARNESS_CHECK(rgb(SGRThemeForPage(page).primary) == 0x123456);
        HARNESS_CHECK(rgb(SGRThemeForPage(page).card) == 0xFFEEFF);
    }
    HARNESS_CHECK(rgb(title.textColor) == 0x123456);
    HARNESS_CHECK(SGRThemeSetColor(key, @"home", @"canvas", @0xEBF0FF));
    HARNESS_CHECK(SGRThemeSetColor(key, @"player", @"canvas", @0x101010));
    checkRails();
    HARNESS_CHECK(SGRThemeSetColor(key, @"player", @"canvas", nil));
    HARNESS_CHECK(rgb(home.backgroundColor) == 0xEBF0FF);
    HARNESS_CHECK(SGRThemeSetColor(key, @"home", @"primary", nil));
    HARNESS_CHECK(rgb(title.textColor) == 0x152535 && rgb(home.backgroundColor) == 0xEBF0FF);
    NSDictionary *stored = [NSUserDefaults.standardUserDefaults persistentDomainForName:NSBundle.mainBundle.bundleIdentifier];
    NSDictionary *custom = [stored[@"spotifyglass.redesign.theme"][@"custom"] firstObject];
    HARNESS_CHECK([custom[@"name"] isEqual:@"Ocean"] && [custom[@"pages"][@"detail"][@"primary"] isEqual:@0x123456]);
    NSString *copy = SGRThemeDuplicate(key, @"Copy");
    HARNESS_CHECK(![key isEqual:copy] && [SGRThemePreset(copy)[@"pages"] isEqual:custom[@"pages"]]);
    HARNESS_CHECK(SGRThemeReset(copy, @"home") && rgb(home.backgroundColor) == 0xF2F4F8);
    HARNESS_CHECK(rgb(SGRThemeForPage(@"player").primary) == 0x123456);
    HARNESS_CHECK(SGRThemeReset(copy, nil) && rgb(SGRThemeForPage(@"player").primary) == 0x15171A);
    HARNESS_CHECK(SGRThemeDelete(copy) && !SGPageColors && !SGRThemePreset(copy));
    HARNESS_CHECK(SGRThemeSelect(key) && rgb(home.backgroundColor) == 0xEBF0FF);
    HARNESS_CHECK(SGRThemeSetColor(key, @"home", @"canvas", @0x1ED760));
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:home.layer.backgroundColor]) == 0x1ED760);
    HARNESS_CHECK(SGRThemeSetColor(key, @"home", @"canvas", @0x121212));
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:home.layer.backgroundColor]) == 0x121212);
    for (NSString *role in @[@"primary", @"secondary", @"glass", @"accent", @"card", @"canvas"])
        HARNESS_CHECK(SGRThemeSetColor(key, @"library", role, @0x777777));
    checkContrast(SGRThemeForPage(@"library"));
    HARNESS_CHECK(SGRThemeSelect(@"dark") && !SGRThemeForPage(nil));
    HARNESS_CHECK([title.textColor isEqual:UIColor.whiteColor] && [home.backgroundColor isEqual:UIColor.blackColor]);
    HARNESS_CHECK(!SGRThemeSelect(@"deleted"));
    [NSUserDefaults.standardUserDefaults setObject:@{@"active":@"light", @"custom":@[@42]} forKey:SGRKeyTheme];
    HARNESS_CHECK([SGRThemeDocument()[@"active"] isEqual:@"dark"] && ![SGRThemeDocument()[@"custom"] count]);
}

static void changed(NSNotificationName name) {
    [NSNotificationCenter.defaultCenter postNotificationName:name object:nil];
}

@interface SGRPressWatcher : UIGestureRecognizer
@property (nonatomic, copy) BOOL (^begins)(UITouch *);
- (void)press:(BOOL)pressed tapped:(BOOL)tapped;
@end

static void checkPressInk(UIView *home) {
    UIView *cell = [[UIView alloc] initWithFrame:CGRectMake(0,0,300,48)];
    UIView *host = [UIView new], *glyph = [UIView new];
    [host addSubview:glyph];
    [home addSubview:cell];
    [home addSubview:host];
    SGRPressRow(cell, YES);
    SGRPressGlyph(host, glyph, host, 44, 0);
    CALayer *wash = cell.layer.sublayers.firstObject;
    UIView *platter = host.subviews.firstObject;
    SGRPressWatcher *row = (id)cell.gestureRecognizers.firstObject, *button = (id)host.gestureRecognizers.firstObject;
    HARNESS_CHECK(row && button && row.begins(nil) && platter != glyph);
    void (^check)(NSInteger, NSInteger, CGFloat, CGFloat) = ^(NSInteger detail, NSInteger player, CGFloat rowAlpha, CGFloat glyphAlpha) {
        [row press:YES tapped:NO];
        [button press:YES tapped:NO];
        HARNESS_CHECK(wash.opacity == 1);
        if (rgb([UIColor colorWithCGColor:wash.backgroundColor]) != detail)
            HARNESS_FAIL(@"row ink %@, expected #%06lX", [UIColor colorWithCGColor:wash.backgroundColor], (long)detail);
        HARNESS_CHECK(fabs(CGColorGetAlpha(wash.backgroundColor) - rowAlpha) < .001);
        HARNESS_CHECK(rgb(platter.backgroundColor) == player && fabs(CGColorGetAlpha(platter.backgroundColor.CGColor) - glyphAlpha) < .001);
        HARNESS_CHECK(rgb([UIColor colorWithCGColor:platter.layer.backgroundColor]) == player);
        HARNESS_CHECK(fabs(CGColorGetAlpha(platter.layer.backgroundColor) - glyphAlpha) < .001);
        [row press:NO tapped:NO];
        [button press:NO tapped:NO];
    };
    contrast = NO;
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    check(0x15171A, 0x15171A, .09, .14);
    contrast = YES;
    changed(UIAccessibilityDarkerSystemColorsStatusDidChangeNotification);
    check(0x15171A, 0x15171A, .14, .22);
    contrast = NO;
    NSString *key = SGRThemeDuplicate(@"light", @"Press");
    HARNESS_CHECK(SGRThemeSetColor(key, @"detail", @"primary", @0x123456));
    HARNESS_CHECK(SGRThemeSetColor(key, @"player", @"primary", @0x203040));
    check(0x123456, 0x203040, .09, .14);
    HARNESS_CHECK(SGRThemeDelete(key));
    SGBackgroundMode savedMode = SGBackgroundEffectiveMode();
    SGBackgroundSelect(SGBackgroundDefault);
    key = SGRThemeDuplicate(@"dark", @"Green press");
    HARNESS_CHECK(SGRThemeSetColor(key, nil, @"accent", @0xFFCCFF));
    HARNESS_CHECK(SGRThemeSetColor(key, @"detail", @"primary", @0x1ED760));
    HARNESS_CHECK(SGRThemeSetColor(key, @"player", @"primary", @0x1DB954));
    HARNESS_CHECK(SGRAccentRGB() == 0xFFCCFF);
    check(0x1ED760, 0x1DB954, .09, .14);
    SGBackgroundSelect(savedMode);
    HARNESS_CHECK(SGRThemeDelete(key) && SGRThemeSelect(@"dark"));
    check(0xFFFFFF, 0xFFFFFF, .09, .14);
    [row press:YES tapped:NO];
    SGRPressRow(cell, NO);
    HARNESS_CHECK(!row.begins(nil) && wash.opacity == 0);
    SGRPressRow(cell, YES);
    HARNESS_CHECK(row.begins(nil) && cell.gestureRecognizers.count == 1 && cell.layer.sublayers.firstObject == wash);
    [cell removeFromSuperview];
    [host removeFromSuperview];
    puts("theme: row and glyph press ink, contrast, page overrides, stock and reuse passed");
}

@interface _TtFixtureImage : UIImageView @end
@implementation _TtFixtureImage @end

static void checkObservers(void) {
    static char first, second;
    UIImage *image = [UIImage systemImageNamed:@"music.note"];
    for (NSNumber *layoutFirst in @[@NO, @YES]) {
        __weak UIImageView *released;
        @autoreleasepool {
            UIImageView *view = [UIImageView new], *other = [UIImageView new];
            released = view;
            Class base = object_getClass(view);
            __block NSInteger layouts = 0, original = 0, removed = 0, replacement = 0;
            void (^layout)(UIView *) = ^(UIView *v) {
                HARNESS_CHECK(++layouts == 1);
                [v layoutSubviews];
            };
            void (^change)(UIImageView *) = ^(UIImageView *v) {
                original++;
                SGRObserveImageForKey(v, &first, ^(UIImageView *next) { replacement++; });
                SGRObserveImageForKey(v, &second, nil);
            };
            if (layoutFirst.boolValue) HARNESS_CHECK(SGRObserveLayout(view, layout));
            HARNESS_CHECK(SGRObserveImageForKey(view, &first, change));
            HARNESS_CHECK(SGRObserveLayout(view, layout));
            HARNESS_CHECK(SGRObserveImageForKey(view, &second, ^(UIImageView *v) { removed++; }));
            HARNESS_CHECK(SGRObserveLayout(view, layout));
            Class top = object_getClass(view);
            HARNESS_CHECK(class_getSuperclass(class_getSuperclass(top)) == base && object_getClass(other) == base);
            other.image = image;
            [other layoutSubviews];
            HARNESS_CHECK(!original && !removed && !layouts);
            view.image = image;
            HARNESS_CHECK(view.image == image && original == 1 && removed == 1 && !replacement);
            view.image = nil;
            [view layoutSubviews];
            HARNESS_CHECK(original == 1 && removed == 1 && replacement == 1 && layouts == 1 && object_getClass(view) == top);
        }
        HARNESS_CHECK(!released);
    }
    UIImageView *swift = [_TtFixtureImage new], *peer = [_TtFixtureImage new];
    __block NSInteger calls = 0;
    HARNESS_CHECK(SGRObserveImage(swift, ^(UIImageView *v) { calls++; }));
    HARNESS_CHECK(!SGRObserveLayout(swift, ^(UIView *v) { calls++; }));
    peer.image = image;
    HARNESS_CHECK(!calls && object_getClass(swift) == _TtFixtureImage.class);
    swift.image = image;
    HARNESS_CHECK(calls == 1 && swift.image == image);
    puts("theme: mixed observer order, snapshot replacement, layout, lifetime and class fallback passed");
}

static void checkLateExclusion(UIView *home) {
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    UIView *outer = [UIView new], *inner = [UIView new];
    [home addSubview:outer];
    [outer addSubview:inner];
    UILabel *title = [UILabel new];
    title.textColor = UIColor.whiteColor;
    [inner addSubview:title];
    HARNESS_CHECK(rgb(title.textColor) == 0x15171A);
    Class late = objc_allocateClassPair(UIView.class, "SGRSystemTabBar", 0);
    HARNESS_CHECK(late);
    objc_registerClassPair(late);
    UIView *excluded = [late new];
    [inner addSubview:excluded];
    for (UIView *parent in @[excluded, inner, excluded]) {
        [title removeFromSuperview];
        [parent addSubview:title];
        title.textColor = UIColor.whiteColor;
        HARNESS_CHECK(rgb(title.textColor) == (parent == inner ? 0x15171A : 0xFFFFFF));
        HARNESS_CHECK(SGRThemeSelect(@"dark") && rgb(title.textColor) == 0xFFFFFF);
        HARNESS_CHECK(SGRThemeSelect(@"light") && rgb(title.textColor) == (parent == inner ? 0x15171A : 0xFFFFFF));
    }
    [outer removeFromSuperview];
    puts("theme: late optional exclusion and nested reattachment passed");
}

@interface ThemeCapsule : SGRPlayCapsule
@property (nonatomic) NSInteger invalidations, writes;
@end
@implementation ThemeCapsule
- (void)setNeedsLayout {
    _invalidations++;
    [super setNeedsLayout];
}
- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    _writes++;
}
@end

static void checkLiveAccent(void) {
    UIColor *live = SGRAccent();
    HARNESS_CHECK(live == SGRAccent() && [live isEqual:SGRAccent()]);
    SGRAccentToken *token = SGRAccentSource(live);
    HARNESS_CHECK(token.originalRGB == SGSpotifyGreen && token.alpha == 1 && token.shade == 1);
    UIColor *derived = [SGRAccentTokenColor(1, .5) colorWithAlphaComponent:.25];
    SGRAccentToken *source = SGRAccentSource(derived);
    HARNESS_CHECK(source.alpha == .25 && source.shade == .5 && source.originalRGB == SGSpotifyGreen);
    ThemeCapsule *play = [[ThemeCapsule alloc] initWithFrame:CGRectMake(0,0,120,48)];
    UILabel *word = [UILabel new];
    word.text = @"Play";
    play.cutOut = YES;
    play.fillColor = live;
    [play feedFrom:word];
    [play layoutIfNeeded];
    UILabel *title = [play valueForKey:@"title"];
    UIImageView *glyph = [play valueForKey:@"glyph"];
    HARNESS_CHECK([title.textColor isEqual:live] && [glyph.tintColor isEqual:live]);
    [title addObserver:play forKeyPath:@"textColor" options:0 context:NULL];
    [glyph addObserver:play forKeyPath:@"tintColor" options:0 context:NULL];
    play.invalidations = 0;
    for (int i = 0; i < 3; ++i) {
        [play feedFrom:word];
        play.fillColor = SGRAccent();
    }
    HARNESS_CHECK(!play.invalidations && !play.writes);
    [title removeObserver:play forKeyPath:@"textColor"];
    [glyph removeObserver:play forKeyPath:@"tintColor"];
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    id saved = [defaults objectForKey:SGRKeyAccent];
    [defaults setInteger:0xCA3478 forKey:SGRKeyAccent];
    SGRAccentPreferencesChanged();
    HARNESS_CHECK(SGRAccent() == live && rgb(live) == 0xCA3478 && rgb(derived) == 0x651A3C);
    HARNESS_CHECK(SGRThemeSelect(@"light") && SGRAccent() != live && SGRAccent() == SGRThemeForPage(nil).accent);
    HARNESS_CHECK(SGRThemeSelect(@"dark") && SGRAccent() == live);
    [defaults setInteger:-1 forKey:SGRKeyAccent];
    SGRAccentPreferencesChanged();
    HARNESS_CHECK(!SGRAccentColor() && rgb(live) == SGSpotifyGreen);
    [defaults setObject:saved forKey:SGRKeyAccent];
    SGRAccentPreferencesChanged();
    puts("theme: shared live accent, derived provenance, three feeds/fills without color notifications or capsule invalidations passed");
}

SGRPlayerBackgroundKind SGRPlayerBackground(void) { return SGRPlayerBackgroundStill; }
void SGRPlayerBackgroundDraw(SGRPlayerBackgroundKind kind, CGSize size) {}

void SGRPlayerSkinFollowStyle(void) {}

static void checkStyleRestart(UIUserInterfaceIdiom idiom) {
    Method method = class_getInstanceMethod(UIDevice.class, @selector(userInterfaceIdiom));
    IMP device = imp_implementationWithBlock(^UIUserInterfaceIdiom(id self) { return idiom; });
    IMP original = method_setImplementation(method, device);
    SGModRow *row = SGRPlayerStyleRow();
    method_setImplementation(method, original);
    imp_removeBlock(device);

    SGPictureCell *cell = [[SGPictureCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    [cell showRow:row waiting:NO];
    NSArray<UIControl *> *cards = [cell valueForKey:@"_cards"];
    HARNESS_CHECK(cards.count > 1 && row.segmentIndex() == 0 && SGRestartCount() == 0);
    [cards[1] sendActionsForControlEvents:UIControlEventTouchUpInside];
    HARNESS_CHECK(row.segmentIndex() == 1 && SGRestartCount() == 0);
    [cards[0] sendActionsForControlEvents:UIControlEventTouchUpInside];
    HARNESS_CHECK(row.segmentIndex() == 0 && SGRestartCount() == 0);
}

static void checkPlayerControls(UIWindow *window) {
    UIView *retained = [UIView new];
    UIButton *more = [UIButton buttonWithType:UIButtonTypeCustom];
    [retained addSubview:more];
    configureMoreGlyph(more);
    for (NSString *name in @[@"backward.fill", @"forward.fill"]) {
        SGRGlyphView *glyph = [[SGRGlyphView alloc] initWithSymbol:name pointSize:30 weight:UIImageSymbolWeightRegular];
        SGRPlayerPlaceGlyph(glyph, retained, 0);
    }
    UIVisualEffectView *bar = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
    UIButton *play = [UIButton buttonWithType:UIButtonTypeCustom], *next = [UIButton buttonWithType:UIButtonTypeCustom];
    play.accessibilityIdentifier = @"SPTNowPlayingPlayButton";
    next.accessibilityIdentifier = @"retrine.nowplayingbar.next";
    next.tintColor = UIColor.whiteColor;
    [next setImage:[UIImage systemImageNamed:@"forward.fill"] forState:UIControlStateNormal];
    SGRGlyphView *mini = [[SGRGlyphView alloc] initWithSymbol:@"play.fill" pointSize:20 weight:UIImageSymbolWeightRegular];
    [play addSubview:mini];
    [bar.contentView addSubview:play];
    [bar.contentView addSubview:next];
    [window addSubview:bar];
    UIViewController *player = [_TtC21NowPlaying_ScrollImpl23NPVScrollViewController new];
    UIView *marquee = [_TtC6Encore12MarqueeLabel new];
    marquee.accessibilityIdentifier = @"now-playing-title-label";
    UILabel *title = [UILabel new], *copy = [UILabel new];
    title.textColor = copy.textColor = UIColor.whiteColor;
    title.text = copy.text = @"Now playing";
    [marquee addSubview:title];
    [player.view addSubview:marquee];
    UIButton *shuffle = [UIButton buttonWithType:UIButtonTypeCustom], *repeat = [UIButton buttonWithType:UIButtonTypeCustom];
    shuffle.accessibilityIdentifier = @"Components.UI.ShuffleButton";
    repeat.accessibilityIdentifier = @"Nowplaying-RepeatButton";
    UIImage *image = whiteIcon(14);
    [shuffle setImage:image forState:UIControlStateNormal];
    shuffle.tintColor = repeat.tintColor = UIColor.whiteColor;
    SPTEncoreIconView *icon = [SPTEncoreIconView new];
    icon.foregroundColor = icon.activeForegroundColor = UIColor.whiteColor;
    [shuffle addSubview:icon];
    SGRGlyphView *repeatGlyph = [[SGRGlyphView alloc] initWithSymbol:@"repeat" pointSize:20 weight:UIImageSymbolWeightRegular];
    [repeat addSubview:repeatGlyph];
    [player.view addSubview:shuffle];
    [player.view addSubview:repeat];
    [window addSubview:player.view];
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    [window addSubview:retained];
    for (UIView *control in retained.subviews) HARNESS_CHECK(rgb(control.tintColor) == 0x15171A);
    HARNESS_CHECK(rgb(mini.tintColor) == 0xFFFFFF && rgb(next.tintColor) == 0xFFFFFF);
    [marquee addSubview:copy];
    copy.attributedText = colored(@"Copy", UIColor.whiteColor);
    HARNESS_CHECK(rgb(title.textColor) == 0x15171A && runColor(copy.attributedText, 0) == 0x15171A);
    NSMutableArray<SGRGlyphView *> *transport = [NSMutableArray array];
    NSArray *ids = @[@"SPTNowPlayingPreviousTrackButton", @"SPTNowPlayingPlayButton", @"SPTNowPlayingNextTrackButton"];
    SPTEncoreIconView *native = [SPTEncoreIconView new];
    native.foregroundColor = UIColor.whiteColor;
    for (NSString *symbol in @[@"backward.fill", @"play.fill", @"forward.fill"]) {
        UIView *host = [[UIView alloc] initWithFrame:CGRectMake(0,0,56,56)];
        host.accessibilityIdentifier = ids[transport.count];
        [player.view addSubview:host];
        if (!transport.count) [host addSubview:native];
        SGRGlyphView *glyph = [[SGRGlyphView alloc] initWithSymbol:symbol pointSize:30 weight:UIImageSymbolWeightRegular];
        SGRPlayerPlaceGlyph(glyph, host, 0);
        glyph.tintColor = UIColor.whiteColor;
        HARNESS_CHECK(rgb(glyph.tintColor) == 0x15171A);
        [transport addObject:glyph];
    }
    HARNESS_CHECK(rgb(native.foregroundColor) == 0x15171A);
    HARNESS_CHECK(rgb(icon.foregroundColor) == 0x15171A && rgb(repeatGlyph.tintColor) == 0x15171A);
    HARNESS_CHECK(rgb(shuffle.tintColor) == 0x15171A && shuffle.currentImage.renderingMode == UIImageRenderingModeAlwaysTemplate);
    shuffle.selected = repeat.selected = YES;
    HARNESS_CHECK(rgb(icon.foregroundColor) == SGRAccentRGB() && rgb(repeatGlyph.tintColor) == SGRAccentRGB());
    HARNESS_CHECK(rgb(shuffle.tintColor) == SGRAccentRGB());
    NSString *key = SGRThemeDuplicate(@"light", @"Player controls");
    HARNESS_CHECK(SGRThemeSetColor(key, @"player", @"accent", @0x405060));
    HARNESS_CHECK(SGRThemeSetColor(key, @"player", @"primary", @0x203040));
    HARNESS_CHECK(rgb(title.textColor) == 0x203040 && rgb(copy.textColor) == 0x203040);
    for (UIView *control in retained.subviews) HARNESS_CHECK(rgb(control.tintColor) == 0x203040);
    for (SGRGlyphView *glyph in transport) HARNESS_CHECK(rgb(glyph.tintColor) == 0x203040);
    HARNESS_CHECK(rgb(mini.tintColor) == 0xFFFFFF && rgb(next.tintColor) == 0xFFFFFF);
    HARNESS_CHECK(rgb(native.foregroundColor) == 0x203040);
    HARNESS_CHECK(rgb(icon.activeForegroundColor) == 0x405060 && rgb(repeatGlyph.tintColor) == 0x405060);
    shuffle.selected = repeat.selected = NO;
    HARNESS_CHECK(rgb(icon.foregroundColor) == 0x203040 && rgb(repeatGlyph.tintColor) == 0x203040);
    [transport.firstObject removeFromSuperview];
    HARNESS_CHECK(SGRThemeSelect(@"dark"));
    [player.view addSubview:transport.firstObject];
    for (UIView *control in retained.subviews) HARNESS_CHECK(rgb(control.tintColor) == 0xFFFFFF);
    [retained removeFromSuperview];
    puts("theme: retained More, Previous and Next after live Light switch, player override and Dark reset passed");
    for (SGRGlyphView *glyph in transport) HARNESS_CHECK([glyph.tintColor isEqual:UIColor.whiteColor]);
    HARNESS_CHECK(rgb(mini.tintColor) == 0xFFFFFF && rgb(next.tintColor) == 0xFFFFFF);
    [bar removeFromSuperview];
    puts("theme: full-screen transport styling leaves unrelated Play and Next controls alone");
    HARNESS_CHECK([native.foregroundColor isEqual:UIColor.whiteColor]);
    HARNESS_CHECK(rgb(title.textColor) == 0xFFFFFF && runColor(copy.attributedText, 0) == 0xFFFFFF);
    HARNESS_CHECK(shuffle.currentImage == image && rgb(shuffle.tintColor) == 0xFFFFFF && rgb(icon.foregroundColor) == 0xFFFFFF);
    HARNESS_CHECK(rgb(repeatGlyph.tintColor) == 0xFFFFFF);
    [player.view removeFromSuperview];
    HARNESS_CHECK(SGRThemeDelete(key));
    puts("theme: Player transport mounted/detached, marquee copies, Shuffle/Repeat states and Dark reset passed");
}

static void checkPlayerBackgroundInk(UIWindow *window) {
    UIViewController *player = [_TtC21NowPlaying_ScrollImpl23NPVScrollViewController new];
    [window addSubview:player.view];
    UIView *pill = [UIView new], *disc = [UIView new], *plain = [UIView new];
    for (UIView *view in @[pill, disc, plain]) [player.view addSubview:view];
    UIImageView *glyph = [UIImageView new];
    SPTEncoreIconView *encore = [SPTEncoreIconView new];
    [disc addSubview:glyph];
    [disc addSubview:encore];
    for (NSNumber *increased in @[@NO, @YES]) {
        contrast = increased.boolValue;
        HARNESS_CHECK(SGRThemeSelect(@"light"));
        pill.backgroundColor = SGRPrimary();
        disc.backgroundColor = SGRInkPlainColor(disc, 0.46, 0.46);
        if (contrast) {
            glyph.tintColor = SGRThemeForPage(@"player").canvas;
            encore.foregroundColor = glyph.tintColor;
            HARNESS_CHECK(rgb(glyph.tintColor) == 0xF2F4F8 && rgb(encore.foregroundColor) == 0xF2F4F8);
            HARNESS_CHECK(brightness(encore.foregroundColor) / brightness(disc.backgroundColor) >= 7);
        }
        plain.backgroundColor = UIColor.whiteColor;
        for (UIView *view in @[pill, disc]) {
            UIColor *fill = [UIColor colorWithCGColor:view.layer.backgroundColor];
            if (rgb(fill) != 0x15171A) HARNESS_FAIL(@"%@ ink: %@ (Increase Contrast %d)", view == pill ? @"pill" : @"disc", fill, contrast);
            HARNESS_CHECK(brightness(player.view.backgroundColor) / brightness(fill) >= (contrast ? 7 : 4.5));
        }
        HARNESS_CHECK([plain.backgroundColor isEqual:UIColor.whiteColor]);
        plain.backgroundColor = SGRSecondary();
        HARNESS_CHECK([plain.backgroundColor isEqual:SGRSecondary()]);
        plain.backgroundColor = SGRTertiary();
        HARNESS_CHECK([plain.backgroundColor isEqual:SGRTertiary()]);
        plain.backgroundColor = UIColor.whiteColor;
        NSString *key = SGRThemeDuplicate(@"light", @"Player ink");
        HARNESS_CHECK(SGRThemeSetColor(key, @"player", @"primary", @0x123456));
        if (rgb(pill.backgroundColor) != 0x123456)
            HARNESS_FAIL(@"Player override: pill %@, page %@", pill.backgroundColor, SGRThemeForView(pill).primary);
        HARNESS_CHECK([plain.backgroundColor isEqual:UIColor.whiteColor]);
        disc.backgroundColor = SGRThemeForPage(@"player").primary;
        HARNESS_CHECK(rgb(disc.backgroundColor) == 0x123456);
        if (contrast) {
            glyph.tintColor = SGRThemeForPage(@"player").canvas;
            encore.foregroundColor = encore.activeForegroundColor = glyph.tintColor;
            HARNESS_CHECK(rgb(encore.foregroundColor) == 0xF2F4F8 && rgb(encore.activeForegroundColor) == 0xF2F4F8);
        }
        HARNESS_CHECK(SGRThemeSelect(@"dark"));
        HARNESS_CHECK([pill.backgroundColor isEqual:UIColor.whiteColor] && [disc.backgroundColor isEqual:UIColor.whiteColor]);
        if (contrast) {
            HARNESS_CHECK(rgb(glyph.tintColor) == 0x121212 && rgb(encore.foregroundColor) == 0x121212 &&
                          rgb(encore.activeForegroundColor) == 0x121212);
            puts("theme: Player canvas tint and Encore glyph pass 7:1 on the active disc and restore stock ink");
        }
        HARNESS_CHECK(SGRThemeDelete(key));
    }
    contrast = NO;
    [player.view removeFromSuperview];
    puts("theme: Player ink backgrounds, Increase Contrast, page override, plain white and Dark restoration passed");
}

static UILabel *headingText(UIView *host, NSString *text) {
    return (id)SGFirstView(host, ^BOOL(UIView *view) {
        return [view isKindOfClass:UILabel.class] && !view.hidden && view.alpha > 0 && [((UILabel *)view).text isEqual:text];
    });
}

static UIView *addHeading(UIWindow *window) {
    UIView *heading = [[UIView alloc] initWithFrame:CGRectMake(0,50,320,56)];
    heading.accessibilityIdentifier = @"Components.UI.SectionHeadingHome";
    heading.traitOverrides.displayScale = 2;
    heading.traitOverrides.preferredContentSizeCategory = UIContentSizeCategoryLarge;
    UIView *stack = [[UIView alloc] initWithFrame:heading.bounds];
    [heading addSubview:stack];
    UIButton *button = [[_TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton alloc]
        initWithFrame:stack.bounds];
    [stack addSubview:button];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0,20,180,24)];
    title.text = @"최근";
    title.font = [UIFont systemFontOfSize:17];
    UILabel *caption = [[UILabel alloc] initWithFrame:CGRectMake(0,0,180,14)];
    caption.text = @"Mixes";
    caption.font = [UIFont systemFontOfSize:11];
    for (UILabel *line in @[title, caption]) {
        line.accessibilityIdentifier = @"Encore.Label-internal";
        line.textColor = UIColor.whiteColor;
        [button addSubview:line];
    }
    UIButton *more = [UIButton new];
    more.accessibilityIdentifier = @"Components.UI.NavigationButtonHome";
    [heading addSubview:more];
    [window addSubview:heading];
    [button layoutSubviews];
    [heading layoutIfNeeded];
    HARNESS_CHECK(title.alpha == 0 && caption.alpha == 0);
    return heading;
}

static void checkHeading(UIView *heading, NSInteger primary, UIColor *secondary) {
    [heading layoutIfNeeded];
    UILabel *title = headingText(heading, @"최근"), *caption = headingText(heading, @"Mixes");
    UIImageView *chevron = (id)SGFirstView(heading, ^BOOL(UIView *v) {
        return [v isKindOfClass:UIImageView.class] && v.superview == heading && !v.hidden;
    });
    HARNESS_CHECK(title.font.pointSize >= 20 && rgb(title.textColor) == primary);
    HARNESS_CHECK([caption.textColor isEqual:secondary] && [chevron.tintColor isEqual:secondary]);
}

@interface ColorPresenter : UIViewController
@property (nonatomic, strong) UINavigationController *sheet;
@end
@implementation ColorPresenter
- (void)presentViewController:(UIViewController *)page animated:(BOOL)animated completion:(void (^)(void))completion {
    self.sheet = (id)page;
    if (completion) completion();
}
@end

static void checkColorChoice(SGModPage *page, NSInteger index, NSUInteger chosen) {
    NSIndexPath *path = [NSIndexPath indexPathForRow:index inSection:0];
    UIButton *button = (id)[page.tableView cellForRowAtIndexPath:path].accessoryView;
    HARNESS_CHECK(button.menu.children.count == 2);
    HARNESS_CHECK([button.accessibilityValue isEqual:chosen ? @"Custom" : @"Default"]);
    HARNESS_CHECK(((UIAction *)button.menu.children[chosen]).state == UIMenuElementStateOn);
    HARNESS_CHECK(((UIAction *)button.menu.children[1-chosen]).state == UIMenuElementStateOff);
}

static void checkThemePicker(ColorPresenter *host) {
    NSString *previous = SGRThemeDocument()[@"active"];
    NSString *key = SGRThemeDuplicate(@"light", @"Picker");
    HARNESS_CHECK(key);
    UITableViewController *editor = (id)SGRThemeSettingsPage();
    NSIndexPath *canvas = [NSIndexPath indexPathForRow:0 inSection:2];
    for (NSNumber *confirm in @[@NO, @YES]) {
        UIColorPickerViewController *picker;
        __weak UINavigationController *presentation;
        @autoreleasepool {
            [editor.tableView.delegate tableView:editor.tableView didSelectRowAtIndexPath:canvas];
            presentation = host.sheet;
            picker = (id)host.sheet.topViewController;
            // During eyedropper sampling UIKit retains the picker, not its presented container.
            host.sheet = nil;
        }
        HARNESS_CHECK(presentation && presentation.topViewController == picker);
        HARNESS_CHECK([picker isKindOfClass:UIColorPickerViewController.class]);
        HARNESS_CHECK(!picker.supportsAlpha && rgb(picker.selectedColor) == 0xF2F4F8);
        picker.selectedColor = SGColorRGB(0xABCDEF);
        HARNESS_CHECK(!SGRThemePreset(key)[@"roles"][@"canvas"]);
        @autoreleasepool {
            UIBarButtonItem *button = confirm.boolValue ? picker.navigationItem.rightBarButtonItem : picker.navigationItem.leftBarButtonItem;
            HARNESS_CHECK([UIApplication.sharedApplication sendAction:button.action to:button.target from:button forEvent:nil]);
        }
        HARNESS_CHECK(!presentation);
        HARNESS_CHECK([SGRThemePreset(key)[@"roles"][@"canvas"] integerValue] == (confirm.boolValue ? 0xABCDEF : 0));
    }
    __weak UINavigationController *swiped;
    @autoreleasepool {
        [editor.tableView.delegate tableView:editor.tableView didSelectRowAtIndexPath:canvas];
        swiped = host.sheet;
        UIPresentationController *presentation = host.sheet.presentationController;
        [presentation.delegate presentationControllerDidDismiss:presentation];
        host.sheet = nil;
    }
    HARNESS_CHECK(!swiped);
    HARNESS_CHECK(SGRThemeDelete(key) && SGRThemeSelect(previous));
}

static void checkAccentPicker(ColorPresenter *host) {
    for (NSNumber *redesign in @[@NO, @YES]) {
        __block NSInteger picked = -1;
        (redesign.boolValue ? SGRPickAccent : SGPickAccent)(@"Accent", 0x345678, @[@0x112233], ^(NSInteger color) { picked = color; });
        UIViewController *sheet = host.sheet.topViewController;
        [host addChildViewController:host.sheet];
        host.sheet.view.frame = host.view.bounds;
        [host.view addSubview:host.sheet.view];
        [host.sheet didMoveToParentViewController:host];
        [host.sheet.view layoutIfNeeded];
        [sheet.view layoutIfNeeded];
        UIColorPickerViewController *picker = (id)sheet.childViewControllers.firstObject;
        HARNESS_CHECK([picker isKindOfClass:UIColorPickerViewController.class]);
        HARNESS_CHECK(CGRectEqualToRect(picker.view.bounds, sheet.view.bounds));
        UIButton *recent = (id)[sheet.view viewWithTag:0x112233];
        HARNESS_CHECK([recent isKindOfClass:UIButton.class]);
        CGRect frame = [recent convertRect:recent.bounds toView:picker.view];
        HARNESS_CHECK(!CGRectIsEmpty(frame) && CGRectGetMaxY(frame) <= CGRectGetMinY(picker.view.safeAreaLayoutGuide.layoutFrame));
        [recent sendActionsForControlEvents:UIControlEventTouchUpInside];
        HARNESS_CHECK(picked == 0x112233);
        [host.sheet willMoveToParentViewController:nil];
        [host.sheet.view removeFromSuperview];
        [host.sheet removeFromParentViewController];
    }
}

static void checkColorPages(UIWindow *main) {
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    id previous = [prefs objectForKey:SGKeyTrackColors];
    [prefs removeObjectForKey:SGKeyTrackColors];
    SGReloadTrackColors();
    ColorPresenter *host = [ColorPresenter new];
    UIWindow *window = [[UIWindow alloc] initWithWindowScene:main.windowScene];
    window.rootViewController = host;
    [window makeKeyAndVisible];
    checkThemePicker(host);
    checkAccentPicker(host);
    for (NSNumber *item in @[@NO, @YES]) {
        SGModPage *page;
        if (item.boolValue) {
            SGShowTrackColors(host, @"spotify:album:0000000000000000000001");
            page = (id)host.sheet.topViewController;
        } else page = [[SGTrackColorPage alloc] initWithTitle:@"Appearance" intro:nil sections:@[SGTrackColorSection()] footer:nil];
        UIViewController *container = page.navigationController ?: page;
        [host addChildViewController:container];
        container.view.frame = window.bounds;
        [host.view addSubview:container.view];
        [container didMoveToParentViewController:host];
        [container.view layoutIfNeeded];
        [page.tableView layoutIfNeeded];
        checkColorChoice(page, 0, 0);
        for (NSNumber *confirm in @[@NO, @YES]) {
            page.sections.firstObject.rows.firstObject.chosen(1);
            [page.tableView reloadData];
            [page.tableView layoutIfNeeded];
            UIViewController *picker = host.sheet.topViewController;
            HARNESS_CHECK([picker isKindOfClass:UIColorPickerViewController.class]);
            UIBarButtonItem *button = confirm.boolValue ? picker.navigationItem.rightBarButtonItem : picker.navigationItem.leftBarButtonItem;
            HARNESS_CHECK([UIApplication.sharedApplication sendAction:button.action to:button.target from:button forEvent:nil]);
            checkColorChoice(page, 0, confirm.unsignedIntegerValue);
        }
        if (item.boolValue) {
            SGSetTrackColor(@"spotify:album:0000000000000000000001", @"artist", @0);
            checkColorChoice(page, 1, 1);
            [page tableView:page.tableView didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:1]];
            checkColorChoice(page, 1, 0);
        } else page.sections.firstObject.rows.firstObject.chosen(0);
        checkColorChoice(page, 0, 0);
        [container willMoveToParentViewController:nil];
        [container.view removeFromSuperview];
        [container removeFromParentViewController];
    }
    window.hidden = YES;
    [main makeKeyAndVisible];
    if (previous) [prefs setObject:previous forKey:SGKeyTrackColors];
    SGReloadTrackColors();
    puts("theme: picker cancel, confirm, Default and Reset both update menu values and checkmarks immediately");
}

static void checkTrackTitles(UIWindow *window) {
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    UIView *cell = [UIView new], *row = [UIView new];
    row.accessibilityIdentifier = @"Encore.ListRow";
    UIView *box = [_TtCC36CreativeWorkPlatform_RetrievalRowKit21RetrievalRowElementUI9TitleView new];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0,0,160,30)];
    title.accessibilityIdentifier = @"Encore.Label-internal";
    title.text = @"Track";
    title.font = [UIFont systemFontOfSize:16];
    title.textColor = UIColor.whiteColor;
    UILabel *number = [UILabel new];
    number.text = @"1";
    number.textColor = UIColor.whiteColor;
    [box addSubview:title];
    [row addSubview:box];
    [row addSubview:number];
    [cell addSubview:row];
    [window addSubview:cell];
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    id oldSetting = [prefs objectForKey:SGRKeyPlayingTrackInPageColour];
    SGSetEnabled(SGRKeyPlayingTrackInPageColour, NO);
    SGRFieldStyleTrack(cell, title, nil, nil, row, UIColor.yellowColor);
    HARNESS_CHECK(rgb(title.textColor) == 0x15171A && rgb(number.textColor) == 0x15171A);
    UIColor *playing = SGRAccentTokenColor(1, 1);
    title.textColor = playing;
    HARNESS_CHECK(rgb(title.textColor) == SGRAccentRGB());
    SGRFieldStyleTrack(cell, title, nil, nil, row, UIColor.yellowColor);
    HARNESS_CHECK(rgb(title.textColor) == SGRAccentRGB());
    title.textColor = UIColor.whiteColor;
    HARNESS_CHECK(rgb(title.textColor) == 0x15171A);
    title.attributedText = colored(@"Track", UIColor.whiteColor);
    HARNESS_CHECK(runColor(title.attributedText, 0) == 0x15171A);
    row.accessibilityIdentifier = @"Components.UI.RetrievalRowElementUI_Loaded";
    NSString *key = SGRThemeDuplicate(@"light", @"Tracks");
    HARNESS_CHECK(SGRThemeSetColor(key, @"detail", @"primary", @0x203040));
    HARNESS_CHECK(SGRThemeSetColor(key, @"detail", @"accent", @0x405060));
    HARNESS_CHECK(rgb(title.textColor) == 0x203040 && rgb(number.textColor) == 0x203040);
    SGSetEnabled(SGRKeyPlayingTrackInPageColour, YES);
    UILabel *reference = [[UILabel alloc] initWithFrame:title.bounds];
    reference.font = title.font;
    reference.attributedText = colored(@"Track", SGColorRGB(0x405060));
    NSData *expected = drawTitle(reference);
    HARNESS_CHECK(![expected isEqual:drawTitle(title)]);
    SGRFieldStyleTrack(cell, title, nil, [UIView new], row, UIColor.yellowColor);
    HARNESS_CHECK([expected isEqual:drawTitle(title)]);
    UILabel *artist = [[UILabel alloc] initWithFrame:title.bounds];
    artist.font = title.font;
    artist.attributedText = colored(@"Artist", [UIColor.grayColor colorWithAlphaComponent:0.4]);
    NSData *plainArtist = drawTitle(artist);
    SGSetTrackInk(cell, title, UIColor.redColor, artist, UIColor.blueColor);
    reference.attributedText = colored(@"Track", UIColor.redColor);
    HARNESS_CHECK([drawTitle(reference) isEqual:drawTitle(title)] && runColor(title.attributedText, 0) == 0x203040);
    reference.attributedText = colored(@"Artist", UIColor.blueColor);
    HARNESS_CHECK([drawTitle(reference) isEqual:drawTitle(artist)]);
    artist.accessibilityTraits |= UIAccessibilityTraitNotEnabled;
    HARNESS_CHECK([plainArtist isEqual:drawTitle(artist)]);
    artist.accessibilityTraits &= ~UIAccessibilityTraitNotEnabled;
    artist.highlighted = YES;
    HARNESS_CHECK(![drawTitle(reference) isEqual:drawTitle(artist)]);
    artist.highlighted = NO;
    SGSetTrackInk(cell, nil, nil, artist, UIColor.blueColor);
    HARNESS_CHECK([expected isEqual:drawTitle(title)]);
    SGClearTrackInk(cell);
    HARNESS_CHECK([plainArtist isEqual:drawTitle(artist)]);
    SGRFieldStyleTrack(cell, title, nil, nil, row, UIColor.yellowColor);
    HARNESS_CHECK(runColor(title.attributedText, 0) == 0x203040 && ![expected isEqual:drawTitle(title)]);
    SGSetEnabled(SGRKeyPlayingTrackInPageColour, NO);
    [box removeFromSuperview];
    [cell addSubview:box];
    SGRFieldStyleTrack(cell, title, nil, nil, cell, UIColor.yellowColor);
    title.attributedText = colored(@"Track", playing);
    HARNESS_CHECK(runColor(title.attributedText, 0) == 0x405060);
    title.attributedText = colored(@"Track", UIColor.blueColor);
    HARNESS_CHECK(runColor(title.attributedText, 0) == 0x0000FF);
    title.attributedText = colored(@"Track", UIColor.whiteColor);
    HARNESS_CHECK(runColor(title.attributedText, 0) == 0x203040);
    HARNESS_CHECK(SGRThemeSelect(@"dark"));
    HARNESS_CHECK(rgb(title.textColor) == 0xFFFFFF && runColor(title.attributedText, 0) == 0xFFFFFF && rgb(number.textColor) == 0xFFFFFF);
    SGRFieldForgetTrack(cell);
    [prefs setObject:oldSetting forKey:SGRKeyPlayingTrackInPageColour];
    SGPrefsChanged();
    [cell removeFromSuperview];
    HARNESS_CHECK(SGRThemeDelete(key));
    puts("theme: color-only track reuse with page color disabled, plain and attributed accent changes and Dark restoration passed");
    puts("theme: ordinary Detail rows, page override, playing accent, return to ordinary and Dark reset passed");
}

static void checkHomeReset(UIView *home) {
    static char key;
    UIView *control = [[UIView alloc] initWithFrame:CGRectMake(0,0,44,44)];
    [home addSubview:control];
    SGRGlassInside(control, &key, 44);
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    SGRGlassShape *glass = (id)SGRGlassInside(control, &key, 44);
    HARNESS_CHECK(glass.palette && glass.overrideUserInterfaceStyle == UIUserInterfaceStyleLight);
    HARNESS_CHECK(CGColorGetAlpha(glass.contentView.backgroundColor.CGColor) > 0);
    [control removeFromSuperview];
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(0,0,192,268)];
    card.traitOverrides.displayScale = 2;
    featuredCard = card;
    card.accessibilityIdentifier = @"Components.UI.HomeCard";
    UIView *holder = [UIView new];
    holder.accessibilityIdentifier = @"Encore.ImageView";
    [holder addSubview:[[UIImageView alloc] initWithImage:whiteIcon(12)]];
    [card addSubview:holder];
    NSInteger index = 0;
    for (NSString *text in @[@"Featured", @"Radio", @"Station"]) {
        UILabel *line = [[UILabel alloc] initWithFrame:CGRectMake(0,192 + 20 * index++,192,20)];
        line.text = text;
        if ([text isEqual:@"Station"]) line.accessibilityIdentifier = @"Card.Description";
        [card addSubview:line];
    }
    [home addSubview:card];
    HARNESS_CHECK(SGRHomeStyleLargeCard(card));
    UIView *surface = card.subviews.firstObject;
    UILabel *title = headingText(card, @"Radio"), *eyebrow = headingText(card, @"Featured"), *detail = headingText(card, @"Station");
    HARNESS_CHECK(rgb(surface.backgroundColor) == 0xFFFFFF && rgb(title.textColor) == 0x15171A);
    HARNESS_CHECK(rgb(eyebrow.textColor) == 0x515865 && rgb(detail.textColor) == 0x515865);
    HARNESS_CHECK(SGRThemeSelect(@"dark"));
    HARNESS_CHECK(!glass.window && !glass.palette && glass.overrideUserInterfaceStyle == UIUserInterfaceStyleDark);
    HARNESS_CHECK([glass.contentView.backgroundColor isEqual:UIColor.clearColor] && [glass.effect isKindOfClass:SGRGlassEffect().class]);
    [home addSubview:control];
    HARNESS_CHECK(!glass.palette && glass.effect && !CGColorGetAlpha(glass.contentView.backgroundColor.CGColor));
    HARNESS_CHECK(rgb(surface.backgroundColor) == 0x372334 && [title.textColor isEqual:UIColor.whiteColor]);
    HARNESS_CHECK([eyebrow.textColor isEqual:[UIColor colorWithWhite:1 alpha:0.65]] && [detail.textColor isEqual:eyebrow.textColor]);
    [control removeFromSuperview];
    [card removeFromSuperview];
    featuredCard = nil;
    puts("theme: detached glass reset and Light-created radio card stock captions and artwork tint passed");
}

static UIImage *logoImage(UIColor *secondInk) {
    UIGraphicsImageRendererFormat *format = UIGraphicsImageRendererFormat.defaultFormat;
    format.scale = 2;
    format.opaque = NO;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(120,32) format:format];
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [UIColor.whiteColor setFill];
        [context fillRect:CGRectMake(8, 4, 48, 24)];
        [secondInk setFill];
        [context fillRect:CGRectMake(64, 4, 48, 24)];
    }];
    return [UIImage imageWithData:UIImagePNGRepresentation(image)];
}

static void checkArtistControls(UIWindow *window) {
    SGRHeaderInfo *info = [[SGRHeaderInfo alloc] initWithFrame:CGRectMake(0, 0, 390, 340)];
    info.traitOverrides.displayScale = 2;
    info.artistControls = YES;
    [info showTitle:@"Conan Gray" creator:nil length:@"Monthly listeners" about:nil];
    __block BOOL following = YES;
    info.trailingState = ^BOOL(BOOL *on) { *on = following; return YES; };
    info.trailingOffSymbol = @"star";
    info.trailingOnSymbol = @"star.fill";
    __attribute__((objc_precise_lifetime)) UIControl *source = [UIControl new];
    [info showLeadingSymbol:@"info" label:@"About" action:^{}];
    [info showShuffle:nil play:nil trailing:source trailingFallback:nil playColor:nil];
    UIImageView *art = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"music.note"]];
    art.frame = info.frame;
    [art addSubview:info];
    [window addSubview:art];
    [info layoutIfNeeded];
    UIImageView *about = nil, *follow = nil;
    for (UIView *button in info.subviews) {
        if (![button isKindOfClass:SGRMirrorButton.class]) continue;
        for (UIView *glyph in button.subviews) {
            if (![glyph isKindOfClass:UIImageView.class] || glyph.hidden) continue;
            if ([button.accessibilityLabel isEqual:@"About"]) about = (id)glyph;
            else follow = (id)glyph;
        }
    }
    HARNESS_CHECK([follow.image isEqual:[UIImage systemImageNamed:@"star.fill"]]);
    HARNESS_CHECK(rgb(follow.tintColor) == rgb(SGRAccent()) && [about.tintColor isEqual:SGRSecondary()]);
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    id saved = [defaults objectForKey:SGRKeyAccent];
    [defaults setInteger:0xCA3478 forKey:SGRKeyAccent];
    SGRAccentPreferencesChanged();
    HARNESS_CHECK(rgb(follow.tintColor) == 0xCA3478 && [about.tintColor isEqual:SGRSecondary()]);
    NSString *key = SGRThemeDuplicate(@"light", @"Artist");
    HARNESS_CHECK(rgb(headingText(info, @"Conan Gray").textColor) == 0x15171A);
    HARNESS_CHECK(rgb(headingText(info, @"Monthly listeners").textColor) == 0x515865);
    UIImage *logo = logoImage(UIColor.whiteColor);
    [info showTitleImage:logo];
    [info layoutIfNeeded];
    UIImageView *pixels = [info valueForKey:@"logoPixels"];
    HARNESS_CHECK(pixels.image.renderingMode == UIImageRenderingModeAlwaysTemplate && rgb(pixels.tintColor) == 0x15171A);
    UIImage *jpeg = [UIImage imageWithData:UIImageJPEGRepresentation(solidImage(UIColor.whiteColor, CGSizeMake(120,32)), 1)];
    for (UIImage *original in @[jpeg, solidImage(UIColor.whiteColor, jpeg.size), logoImage(UIColor.redColor), logoImage(UIColor.blackColor)]) {
        [info showTitleImage:original];
        HARNESS_CHECK(pixels.image.renderingMode == UIImageRenderingModeAlwaysOriginal && pixels.image.CGImage == original.CGImage);
    }
    [info showTitleImage:logo trimRect:CGRectMake(0,0,1,1) adjustments:(SGArtistLogoAdjustments){NO,1,0,SGArtistLogoTintWhite}];
    HARNESS_CHECK(rgb(pixels.tintColor) == 0xFFFFFF && pixels.image.renderingMode == UIImageRenderingModeAlwaysTemplate);
    [info showTitleImage:logo];
    SGRHeaderInfo *album = [[SGRHeaderInfo alloc] initWithFrame:info.bounds];
    album.traitOverrides.displayScale = 2;
    [window addSubview:album];
    [album showTitleImage:logo];
    [album layoutIfNeeded];
    UIImageView *albumLogo = [album valueForKey:@"logoPixels"];
    HARNESS_CHECK(albumLogo.image.renderingMode == UIImageRenderingModeAlwaysTemplate && rgb(albumLogo.tintColor) == 0x15171A);
    UIView *row = [UIView new], *leading = [UIView new];
    leading.accessibilityIdentifier = @"Rank.LeadingView";
    UILabel *rank = [UILabel new], *song = [UILabel new];
    rank.text = @"1";
    rank.textColor = UIColor.whiteColor;
    song.accessibilityIdentifier = @"EncoreConsumerMobile.View.Granular.Title";
    song.attributedText = colored(@"LEMONADE", UIColor.whiteColor);
    [leading addSubview:rank];
    [row addSubview:leading];
    [row addSubview:song];
    [art addSubview:row];
    SGRThemeArtistPopularRow(row);
    HARNESS_CHECK(rgb(rank.textColor) == 0x15171A && runColor(song.attributedText, 0) == 0x15171A);
    HARNESS_CHECK(SGRThemeSetColor(key, @"detail", @"accent", @0x405060));
    HARNESS_CHECK(rgb(follow.tintColor) == 0x405060 && [about.tintColor isEqual:SGRSecondary()]);
    following = NO;
    [info trailingStateChanged];
    HARNESS_CHECK([follow.image isEqual:[UIImage systemImageNamed:@"star"]]);
    HARNESS_CHECK([follow.tintColor isEqual:SGRSecondary()]);
    HARNESS_CHECK(SGRThemeSetColor(key, @"detail", @"accent", @0x203040));
    HARNESS_CHECK([follow.tintColor isEqual:SGRSecondary()] && [about.tintColor isEqual:SGRSecondary()]);
    following = YES;
    [info trailingStateChanged];
    HARNESS_CHECK(rgb(follow.tintColor) == 0x203040);
    HARNESS_CHECK(SGRThemeDelete(key));
    HARNESS_CHECK(rgb(rank.textColor) == 0xFFFFFF && runColor(song.attributedText, 0) == 0xFFFFFF);
    HARNESS_CHECK(pixels.image.renderingMode == UIImageRenderingModeAlwaysOriginal);
    HARNESS_CHECK(albumLogo.image.renderingMode == UIImageRenderingModeAlwaysOriginal && albumLogo.image.CGImage == logo.CGImage);
    [album removeFromSuperview];
    HARNESS_CHECK(rgb(follow.tintColor) == 0xCA3478 && [about.tintColor isEqual:SGRSecondary()]);
    [defaults setObject:saved forKey:SGRKeyAccent];
    SGRAccentPreferencesChanged();
    [art removeFromSuperview];
    puts("theme: artist Follow tracks user and Detail accents; About and unfollowed star stay muted");
}

static void checkHeaders(UIWindow *window) {
    static char titleKey;
    UIView *header = [HomeHeaderView new], *search = [UIStackView new];
    search.accessibilityIdentifier = @"SearchToolBar.Header";
    [window addSubview:header];
    [window addSubview:search];
    UILabel *homeTitle = SGRLargeTitleIn(header, &titleKey);
    UILabel *searchTitle = SGRLargeTitleIn(search, &titleKey);
    UIView *detached = [_TtC11Home_UIImpl14HomeHeaderView new];
    UILabel *returning = SGRLargeTitleIn(detached, &titleKey);
    returning.text = @"홈";
    returning.font = [UIFont boldSystemFontOfSize:34];
    HARNESS_CHECK(!returning.window && rgb(returning.textColor) == 0xFFFFFF);
    homeTitle.text = @"홈";
    searchTitle.text = @"Search";
    homeTitle.font = searchTitle.font = [UIFont boldSystemFontOfSize:34];
    HARNESS_CHECK(rgb(homeTitle.textColor) == 0xFFFFFF && rgb(searchTitle.textColor) == 0xFFFFFF);
    UIView *first = addHeading(window);
    UIView *detail = [[UIView alloc] initWithFrame:CGRectMake(0,0,390,340)];
    detail.traitOverrides.displayScale = 2;
    UIView *back = [[UIView alloc] initWithFrame:detail.bounds], *plane = [[UIView alloc] initWithFrame:detail.bounds];
    back.accessibilityIdentifier = @"_backgroundViewContainer";
    SGRPlaylistHero *hero = [[SGRPlaylistHero alloc] initWithFrame:detail.bounds];
    hero.squareOnly = YES;
    hero.backgroundColor = UIColor.blackColor;
    [plane addSubview:hero];
    [back addSubview:plane];
    [detail addSubview:back];
    SGRHeaderInfo *info = [[SGRHeaderInfo alloc] initWithFrame:detail.bounds];
    [info showTitle:@"Record" creator:@"Owner" length:@"42 min" about:@"Description"];
    [detail addSubview:info];
    [window addSubview:detail];
    [info layoutIfNeeded];
    UILabel *name = headingText(info, @"Record"), *creator = headingText(info, @"Owner");
    SGRMirrorButton *shuffle = (id)SGFirstView(info, ^BOOL(UIView *view) { return [view isKindOfClass:SGRMirrorButton.class]; });
    NSInteger stockAccent = rgb(shuffle.onGlyphColor);
    BOOL stockToken = SGRAccentIsToken(shuffle.onGlyphColor);
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    HARNESS_CHECK(!returning.window && rgb(returning.textColor) == 0x15171A);
    [window addSubview:detached];
    HARNESS_CHECK(returning.window == window && rgb(returning.textColor) == 0x15171A);
    HARNESS_CHECK(rgb(homeTitle.textColor) == 0x15171A && rgb(searchTitle.textColor) == 0x15171A);
    UIView *late = addHeading(window);
    for (UIView *heading in @[first, late]) checkHeading(heading, 0x15171A, SGColorRGB(0x515865));
    HARNESS_CHECK(rgb(name.textColor) == 0x15171A && rgb(creator.textColor) == 0x515865);
    HARNESS_CHECK(rgb(headingText(info, @"42 min").textColor) == 0x515865 && rgb(headingText(info, @"Description").textColor) == 0x515865);
    HARNESS_CHECK(rgb(shuffle.glyphColor) == 0x15171A);
    NSString *key = SGRThemeDuplicate(@"light", @"Headings");
    [detached removeFromSuperview];
    HARNESS_CHECK(SGRThemeSetColor(key, @"home", @"primary", @0x123456));
    HARNESS_CHECK(SGRThemeSetColor(key, @"home", @"secondary", @0x234567));
    HARNESS_CHECK(SGRThemeSetColor(key, @"detail", @"primary", @0x203040));
    HARNESS_CHECK(SGRThemeSetColor(key, @"detail", @"accent", @0x405060));
    HARNESS_CHECK(rgb(homeTitle.textColor) == 0x123456 && rgb(searchTitle.textColor) == 0x15171A);
    HARNESS_CHECK(rgb(returning.textColor) == 0x123456);
    for (UIView *heading in @[first, late]) checkHeading(heading, 0x123456, SGColorRGB(0x234567));
    HARNESS_CHECK(rgb(name.textColor) == 0x203040 && rgb(shuffle.glyphColor) == 0x203040 && rgb(shuffle.onGlyphColor) == 0x405060);
    hero.squareOnly = NO;
    [info setNeedsLayout];
    [info layoutIfNeeded];
    HARNESS_CHECK(rgb(name.textColor) == 0xFFFFFF && [creator.textColor isEqual:[UIColor colorWithWhite:1 alpha:0.65]]);
    hero.frame = CGRectMake(0, 0, 390, 335 + 2.0 / 3);
    hero.dissolveHeight = 147;
    info.frame = CGRectMake(0, 278.5 - CGRectGetMidY(name.frame), 390, 340);
    [info sgr_refreshTheme];
    HARNESS_CHECK(rgb(name.textColor) == 0x203040 && rgb(creator.textColor) == 0x515865);
    info.frame = CGRectOffset(info.frame, 0, -100);
    [info sgr_refreshTheme];
    HARNESS_CHECK(rgb(name.textColor) == 0xFFFFFF);
    HARNESS_CHECK(SGRThemeSelect(@"dark"));
    HARNESS_CHECK(rgb(homeTitle.textColor) == 0xFFFFFF && rgb(searchTitle.textColor) == 0xFFFFFF);
    HARNESS_CHECK(!returning.window && rgb(returning.textColor) == 0xFFFFFF);
    puts("theme: detached Swift Home title repainted before attachment, on override and on detached Dark reset");
    for (UIView *heading in @[first, late]) checkHeading(heading, 0xFFFFFF, [UIColor colorWithWhite:1 alpha:0.65]);
    HARNESS_CHECK(rgb(name.textColor) == 0xFFFFFF && rgb(shuffle.glyphColor) == 0xFFFFFF);
    hero.squareOnly = YES;
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    HARNESS_CHECK(rgb(shuffle.glyphColor) == 0x15171A && rgb(shuffle.onGlyphColor) == SGRAccentRGB());
    [detail removeFromSuperview];
    SGRHeaderInfo *waiting = [[SGRHeaderInfo alloc] initWithFrame:detail.bounds];
    [waiting showTitle:@"Next" creator:@"New owner" length:nil about:nil];
    HARNESS_CHECK(!info.window && SGRThemeSelect(@"dark"));
    [window addSubview:detail];
    [window addSubview:waiting];
    UIColor *pageInk = [UIColor colorWithWhite:1 alpha:0.70];
    HARNESS_CHECK([headingText(waiting, @"New owner").textColor isEqual:pageInk]);
    [waiting removeFromSuperview];
    HARNESS_CHECK(info.window == window && [shuffle.glyphColor isEqual:UIColor.whiteColor]);
    HARNESS_CHECK(rgb(shuffle.onGlyphColor) == stockAccent && SGRAccentIsToken(shuffle.onGlyphColor) == stockToken);
    HARNESS_CHECK([name.textColor isEqual:UIColor.whiteColor]);
    for (UILabel *line in @[creator, headingText(info, @"42 min"), headingText(info, @"Description")])
        HARNESS_CHECK([line.textColor isEqual:pageInk]);
    puts("theme: detached Detail restores stock shuffle off/on and all labels on reattachment after Dark reset");
    for (UIView *view in @[first, late, header, search, detail]) [view removeFromSuperview];
    HARNESS_CHECK(SGRThemeDelete(key));
    puts("theme: mounted Home/Search titles, existing and late Home headings, Detail canvas and full-bleed ink passed");
}

static void checkHeroStatus(_TtC33Navigation_PageAPIIntegrationImpl35IdentifiedPageHostingViewController *host) {
    host.view.accessibilityIdentifier = nil;
    UIView *detail = [[_TtC32CreativeWorkPlatform_TemplateKit12TemplateView alloc] initWithFrame:host.view.bounds];
    detail.traitOverrides.displayScale = 2;
    [host.view addSubview:detail];
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:detail.bounds];
    scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    scroll.contentSize = CGSizeMake(390, 1600);
    [detail addSubview:scroll];
    SGRHeaderInfo *info = [[SGRHeaderInfo alloc] initWithFrame:CGRectMake(0, 0, 390, 480)];
    info.layer.mask = [CALayer layer];
    [scroll addSubview:info];
    SGRStretchHero *hero = [[SGRStretchHero alloc] initWithFrame:CGRectMake(0, 0, 390, 330)];
    [info clipUnderTopBarFollowing:scroll onPage:detail hero:hero];
    HARNESS_CHECK(host.preferredStatusBarStyle == UIStatusBarStyleDarkContent);
    host.statusUpdates = 0;
    [scroll insertSubview:hero atIndex:0];
    HARNESS_CHECK(host.statusUpdates == 1 && host.preferredStatusBarStyle == UIStatusBarStyleLightContent);
    scroll.contentOffset = CGPointMake(0, 40);
    scroll.contentOffset = CGPointMake(0, 80);
    HARNESS_CHECK(host.statusUpdates == 1);
    scroll.contentOffset = CGPointMake(0, 360);
    scroll.contentOffset = CGPointMake(0, 380);
    HARNESS_CHECK(host.statusUpdates == 2 && host.preferredStatusBarStyle == UIStatusBarStyleDarkContent);
    scroll.contentOffset = CGPointZero;
    HARNESS_CHECK(host.statusUpdates == 3);
    hero.dissolves = NO;
    HARNESS_CHECK(host.statusUpdates == 4 && host.preferredStatusBarStyle == UIStatusBarStyleDarkContent);
    hero.dissolves = YES;
    HARNESS_CHECK(host.statusUpdates == 5 && host.preferredStatusBarStyle == UIStatusBarStyleLightContent);
    CGRect entry = CGRectMake(0, 8.526512829121202e-14, 390, 335 + 2.0 / 3);
    SGRPlaylistHero *artwork = [[SGRPlaylistHero alloc] initWithFrame:entry];
    [scroll addSubview:artwork];
    [info clipUnderTopBarFollowing:scroll onPage:detail hero:artwork];
    [hero removeFromSuperview];
    HARNESS_CHECK(host.statusUpdates == 5 && host.preferredStatusBarStyle == UIStatusBarStyleLightContent);
    scroll.contentOffset = CGPointMake(0, 358);
    HARNESS_CHECK(host.statusUpdates == 6 && host.preferredStatusBarStyle == UIStatusBarStyleDarkContent);
    scroll.contentOffset = CGPointZero;
    HARNESS_CHECK(host.statusUpdates == 7 && host.preferredStatusBarStyle == UIStatusBarStyleLightContent);
    artwork.frame = CGRectOffset(entry, 0, 0.5);
    [info sgr_updateHeroStatus];
    HARNESS_CHECK(host.preferredStatusBarStyle == UIStatusBarStyleDarkContent);
    artwork.frame = entry;
    [info sgr_updateHeroStatus];
    artwork.squareOnly = YES;
    [info sgr_updateHeroStatus];
    HARNESS_CHECK(host.statusUpdates == 10 && host.preferredStatusBarStyle == UIStatusBarStyleDarkContent);
    [detail removeFromSuperview];
    puts("theme: late hero, scroll, dissolve and playlist card status transitions passed");
}

static void checkPlayerLyricsPanel(UIWindow *window) {
    UIViewController *container = [_TtC19NowPlaying_ViewImpl37NowPlayingViewContainerViewController new];
    _TtC33Navigation_PageAPIIntegrationImpl35IdentifiedPageHostingViewController *host = [_TtC33Navigation_PageAPIIntegrationImpl35IdentifiedPageHostingViewController new];
    host.view.accessibilityIdentifier = @"HomePageView";
    [window addSubview:host.view];
    UIViewController *player = [_TtC21NowPlaying_ScrollImpl23NPVScrollViewController new];
    player.view.backgroundColor = UIColor.blackColor;
    SGRPlayerLyricsOverlay *overlay = [[SGRPlayerLyricsOverlay alloc] initWithFrame:window.bounds];
    UIView *stage = [[UIView alloc] initWithFrame:CGRectMake(0,80,320,390)];
    SGRKaraokeView *lines = [[SGRKaraokeView alloc] initWithFrame:stage.bounds];
    lines.backgroundColor = UIColor.clearColor;
    UILabel *word = [UILabel new];
    word.text = @"Sing along";
    word.textColor = UIColor.whiteColor;
    [lines addSubview:word];
    UILabel *waiting = [UILabel new];
    waiting.attributedText = colored(@"Next", [UIColor colorWithWhite:1 alpha:0.3]);
    [lines addSubview:waiting];
    UIButtonConfiguration *config = [UIButtonConfiguration plainButtonConfiguration];
    config.image = [UIImage systemImageNamed:@"translate"];
    config.baseForegroundColor = UIColor.whiteColor;
    UIButton *translate = [UIButton buttonWithConfiguration:config primaryAction:nil];
    [lines addSubview:translate];
    UIView *tools = [[UIView alloc] initWithFrame:CGRectMake(16,328,38,38)];
    UIButton *mic = [UIButton buttonWithType:UIButtonTypeCustom];
    mic.tintColor = UIColor.whiteColor;
    [mic setImage:[UIImage systemImageNamed:@"mic.fill"] forState:UIControlStateNormal];
    [tools addSubview:mic];
    [lines addSubview:tools];
    [stage addSubview:lines];
    [overlay addSubview:stage];
    [player.view addSubview:overlay];
    [container addChildViewController:player];
    [container.view addSubview:player.view];
    [player didMoveToParentViewController:container];
    [window addSubview:container.view];
    HARNESS_CHECK(CGColorGetAlpha(lines.backgroundColor.CGColor) == 0);
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    double panel = brightness(lines.backgroundColor);
    HARNESS_CHECK(container.preferredStatusBarStyle == UIStatusBarStyleDarkContent && host.preferredStatusBarStyle == UIStatusBarStyleDarkContent);
    HARNESS_CHECK(rgb(lines.backgroundColor) == 0xF2F4F8 && panel / brightness(word.textColor) >= 15);
    UIColor *dim = [waiting.attributedText attribute:NSForegroundColorAttributeName atIndex:0 effectiveRange:NULL];
    HARNESS_CHECK(panel / brightness(dim) >= 4.5 && brightness(dim) > brightness(word.textColor));
    static char glassKey;
    SGRGlassShape *glass = (id)SGRGlassInside(tools, &glassKey, 38);
    SGRGlassBacks(glass, mic);
    HARNESS_CHECK(glass.overrideUserInterfaceStyle == UIUserInterfaceStyleLight);
    HARNESS_CHECK(brightness(glass.palette.glass) / brightness(mic.tintColor) >= 4.5);
    HARNESS_CHECK(brightness(glass.palette.glass) / brightness(translate.configuration.baseForegroundColor) >= 4.5);
    HARNESS_CHECK(rgb(player.view.backgroundColor) == 0xF2F4F8 && rgb(word.textColor) == 0x15171A);
    for (NSNumber *width in @[@38, @76]) {
        SGRGlassCapsuleInside(tools, &glassKey, CGSizeMake(width.doubleValue, 38), NO);
        [glass layoutIfNeeded];
        uint8_t pixels[76*38*4] = {};
        CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
        CGContextRef ctx = CGBitmapContextCreate(pixels, 76, 38, 8, 76*4, space, kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
        [glass.layer renderInContext:ctx];
        CGContextRelease(ctx);
        CGColorSpaceRelease(space);
        HARNESS_CHECK(!pixels[3] && pixels[(76*19+19)*4+3] > 0);
    }
    [lines removeFromSuperview];
    HARNESS_CHECK(CGColorGetAlpha(lines.backgroundColor.CGColor) == 0 && !stage.subviews.count);
    HARNESS_CHECK(!stage.backgroundColor || CGColorGetAlpha(stage.backgroundColor.CGColor) == 0);
    [stage addSubview:lines];
    HARNESS_CHECK(brightness(lines.backgroundColor) == panel);
    NSString *key = SGRThemeDuplicate(@"light", @"Lyrics panel");
    HARNESS_CHECK(SGRThemeSetColor(key, @"player", @"canvas", @0x101010));
    HARNESS_CHECK(container.preferredStatusBarStyle == UIStatusBarStyleLightContent && host.preferredStatusBarStyle == UIStatusBarStyleDarkContent);
    HARNESS_CHECK(CGColorGetAlpha(lines.backgroundColor.CGColor) == 0);
    HARNESS_CHECK(SGRThemeSelect(@"light") && brightness(lines.backgroundColor) == panel);
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:lines.bounds];
    UILabel *credit = [UILabel new];
    credit.textColor = SGRSecondary();
    credit.text = @"Lyrics from Source";
    [scroll addSubview:credit];
    [lines addSubview:scroll];
    double normal = panel / brightness(credit.textColor);
    HARNESS_CHECK(normal >= 4.5);
    credit.textColor = SGRTertiary();
    HARNESS_CHECK(panel / brightness(credit.textColor) >= 4.5);
    credit.textColor = SGRPrimary();
    HARNESS_CHECK(rgb(credit.textColor) == 0x15171A);
    credit.textColor = SGRSecondary();
    contrast = YES;
    changed(UIAccessibilityDarkerSystemColorsStatusDidChangeNotification);
    double increased = panel / brightness(credit.textColor);
    HARNESS_CHECK(increased >= 7 && rgb(word.textColor) == 0x15171A);
    contrast = NO;
    changed(UIAccessibilityDarkerSystemColorsStatusDidChangeNotification);
    credit.textColor = SGRSecondary();
    HARNESS_CHECK(panel / brightness(credit.textColor) == normal);
    UIButtonConfiguration *update = translate.configuration;
    update.showsActivityIndicator = YES;
    UIImage *more = [UIImage systemImageNamed:@"ellipsis"];
    update.image = more;
    translate.configuration = update;
    HARNESS_CHECK(rgb(translate.configuration.baseForegroundColor) == 0x15171A);
    [container.view removeFromSuperview];
    HARNESS_CHECK(host.preferredStatusBarStyle == UIStatusBarStyleDarkContent);
    checkHeroStatus(host);
    [window addSubview:container.view];
    HARNESS_CHECK(SGRThemeSelect(@"dark"));
    HARNESS_CHECK(rgb(translate.configuration.baseForegroundColor) == 0xFFFFFF);
    HARNESS_CHECK(translate.configuration.showsActivityIndicator && [translate.configuration.image isEqual:more]);
    HARNESS_CHECK([credit.textColor isEqual:[UIColor colorWithWhite:1 alpha:0.65]]);
    printf("theme: Lyrics source credit %.2f:1 normal, %.2f:1 Increase Contrast, live roles and Dark reset passed\n",
           normal, increased);
    HARNESS_CHECK(CGColorGetAlpha(lines.backgroundColor.CGColor) == 0 && !glass.palette);
    HARNESS_CHECK(SGRThemeDelete(key));
    HARNESS_CHECK(container.preferredStatusBarStyle == UIStatusBarStyleLightContent && [word.textColor isEqual:UIColor.whiteColor]);
    HARNESS_CHECK(host.preferredStatusBarStyle == UIStatusBarStyleLightContent);
    [host.view removeFromSuperview];
    [container.view removeFromSuperview];
    puts("theme: light Lyrics panel, rounded tools, close/reopen, Player status, override and Dark reset passed");
}

static void checkQueueAccent(UIWindow *window) {
    UIView *sheet = [[UIView alloc] initWithFrame:window.bounds];
    sheet.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    UIColor *gray = SGColorRGB(0x4E4F52);
    sheet.backgroundColor = gray;
    [window addSubview:sheet];
    UIView *row = [UIView new];
    [sheet addSubview:row];
    UILabel *title = [UILabel new], *ordinary = [UILabel new];
    title.accessibilityIdentifier = @"Track.Row.Content.Title-internal";
    title.text = @"Playing";
    title.textColor = SGRAccentTokenColor(1, 1);
    NSInteger stock = rgb(title.textColor);
    ordinary.textColor = UIColor.whiteColor;
    [row addSubview:title];
    [row addSubview:ordinary];
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    HARNESS_CHECK(brightness(title.textColor) / brightness(gray) >= 4.5);
    NSString *key = SGRThemeDuplicate(@"light", @"Queue accent");
    HARNESS_CHECK(SGRThemeSetColor(key, nil, @"accent", @0x000000));
    UIView *surface = [[UIView alloc] initWithFrame:window.bounds];
    surface.traitOverrides.userInterfaceStyle = UIUserInterfaceStyleLight;
    surface.backgroundColor = UIColor.whiteColor;
    UILabel *plain = [UILabel new], *picked = [UILabel new];
    plain.textColor = UIColor.blackColor;
    [surface addSubview:plain];
    [surface addSubview:picked];
    [window addSubview:surface];
    picked.textColor = SGRAccentTokenColor(1, 1);
    HARNESS_CHECK(plain.traitCollection.userInterfaceStyle == UIUserInterfaceStyleLight);
    HARNESS_CHECK(rgb(plain.textColor) == 0x000000 && !SGRAccentIsToken(plain.textColor));
    HARNESS_CHECK(rgb(picked.textColor) == 0x000000 && SGRAccentIsToken(picked.textColor));
    [surface removeFromSuperview];
    HARNESS_CHECK(SGRThemeSetColor(key, nil, @"accent", @0x1A7500));
    UIColor *token = SGRAccentTokenColor(1, 1);
    HARNESS_CHECK(SGRAccentIsToken(token) && rgb(token) == 0x1A7500);
    UIColor *lifted = title.textColor;
    HARNESS_CHECK(rgb(lifted) == 0xA7CA9D && rgb(ordinary.textColor) == 0xFFFFFF);
    double ratio = brightness(lifted) / brightness(gray);
    HARNESS_CHECK(ratio >= 4.5 && brightness(lifted) / brightness(SGColorRGB(0x2C2C2E)) >= 4.5);
    UILabel *playing = [UILabel new];
    playing.accessibilityIdentifier = title.accessibilityIdentifier;
    playing.textColor = UIColor.whiteColor;
    [row addSubview:playing];
    playing.textColor = token;
    HARNESS_CHECK(rgb(playing.textColor) == 0xA7CA9D);
    playing.textColor = UIColor.whiteColor;
    HARNESS_CHECK(rgb(playing.textColor) == 0xFFFFFF);
    UILabel *late = [UILabel new];
    [row addSubview:late];
    late.attributedText = colored(@"Playing", token);
    HARNESS_CHECK(runColor(late.attributedText, 0) == 0xA7CA9D);
    UILabel *resolved = [UILabel new];
    resolved.attributedText = colored(@"Playing", SGColorRGB(0x1A7500));
    [row addSubview:resolved];
    HARNESS_CHECK(runColor(resolved.attributedText, 0) == 0x1A7500);
    puts("theme: inherited Light keeps plain and token black; dark Queue leaves matching untagged RGB unchanged");
    SGModPage *settings = [[SGModPage alloc] initWithTitle:@"Settings" intro:nil sections:@[] footer:nil];
    UILabel *setting = [[UILabel alloc] initWithFrame:CGRectMake(0,0,320,44)];
    setting.textColor = token;
    settings.tableView.tableHeaderView = setting;
    [window addSubview:settings.view];
    HARNESS_CHECK(setting.window == window && rgb(setting.textColor) == 0x1A7500);
    setting.attributedText = colored(@"Accent", token);
    HARNESS_CHECK(runColor(setting.attributedText, 0) == 0x1A7500);
    HARNESS_CHECK(SGRThemeSelect(@"dark"));
    HARNESS_CHECK(SGRAccentIsToken(title.textColor) && rgb(title.textColor) == stock);
    HARNESS_CHECK(runColor(late.attributedText, 0) == stock && rgb(ordinary.textColor) == 0xFFFFFF);
    HARNESS_CHECK(SGRThemeDelete(key));
    [settings.view removeFromSuperview];
    [sheet removeFromSuperview];
    printf("theme: unmarked Queue #1A7500 -> #%06lX, %.2f:1 on #4E4F52, initial/late plain and attributed, SGPage and Dark reset passed\n",
           (unsigned long)rgb(lifted), ratio);
}

static void checkLyricsPreviews(UIWindow *window) {
    UITableViewController *look = [SGRLyricsPage new], *text = [SGRLyricsTextStylePage new];
    NSMutableArray<UIView *> *cards = [NSMutableArray array];
    SGRLyricsStyleCell *cell = [[SGRLyricsStyleCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"style"];
    cell.backgroundColor = SGCardBackground();
    UILabel *name = [UILabel new];
    name.textColor = UIColor.whiteColor;
    [cell.contentView addSubview:name];
    [window addSubview:cell];
    [cards addObject:cell];
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    for (UITableViewController *owner in @[look, text]) {
        UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0,0,320,300)];
        UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16,8,288,230)];
        card.backgroundColor = SGCardBackground();
        card.isAccessibilityElement = YES;
        UIView *preview = [[SGRKaraokeView alloc] initWithFrame:card.bounds];
        UILabel *line = [UILabel new];
        line.text = owner == look ? @"Lyrics" : @"Pronunciation";
        line.textColor = UIColor.whiteColor;
        [preview addSubview:line];
        [card addSubview:preview];
        [header addSubview:card];
        if (owner == look) owner.tableView.tableHeaderView = header;
        else [owner.tableView addSubview:header];
        [window addSubview:owner.view];
        [cards addObject:card];
        HARNESS_CHECK(rgb(line.textColor) == 0xFFFFFF);
    }
    UIScrollView *strip = [UIScrollView new];
    [look.tableView.tableHeaderView addSubview:strip];
    UIButtonConfiguration *style = [UIButtonConfiguration grayButtonConfiguration];
    style.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
    style.baseForegroundColor = UIColor.whiteColor;
    style.title = @"Default";
    UIButton *pill = [UIButton buttonWithConfiguration:style primaryAction:nil];
    [strip addSubview:pill];
    for (UIView *card in cards)
        HARNESS_CHECK(rgb(card.backgroundColor) == 0x1C1C1E && card.overrideUserInterfaceStyle == UIUserInterfaceStyleDark);
    HARNESS_CHECK(rgb(name.textColor) == 0xFFFFFF && rgb(pill.configuration.baseForegroundColor) == 0xFFFFFF);
    HARNESS_CHECK(rgb(pill.configuration.baseBackgroundColor) == 0x1C1C1E);
    HARNESS_CHECK(SGRThemeSelect(@"dark"));
    for (UIView *card in cards)
        HARNESS_CHECK(rgb(card.backgroundColor) == 0x1C1C1E && card.overrideUserInterfaceStyle == UIUserInterfaceStyleUnspecified);
    HARNESS_CHECK(!pill.configuration.baseBackgroundColor && pill.overrideUserInterfaceStyle == UIUserInterfaceStyleUnspecified);
    [cell removeFromSuperview];
    [look.view removeFromSuperview];
    [text.view removeFromSuperview];
    puts("theme: lyrics style cell, Look and Text preview backdrops, unselected pill and Dark restoration passed");
}

static NSInteger pagePixel(UIView *page, CGFloat y) {
    uint8_t pixel[4] = {};
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef context = CGBitmapContextCreate(pixel, 1, 1, 8, 4, space, kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGContextTranslateCTM(context, -100, -y);
    [page.layer renderInContext:context];
    CGContextRelease(context);
    CGColorSpaceRelease(space);
    HARNESS_CHECK(pixel[3] == 255);
    return (pixel[0] << 16) | (pixel[1] << 8) | pixel[2];
}

@interface LibraryItemStack : UIView @end
@implementation LibraryItemStack @end
@interface InteractableLayoutBackingButton : UIButton @end
@implementation InteractableLayoutBackingButton @end

static void checkLibraryItemBackground(UIView *page) {
    UICollectionViewCell *cell = [[_TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer alloc]
        initWithFrame:CGRectMake(0, 200, 120, 170)];
    UIView *art = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 64, 64)];
    UIView *pin = [[UIView alloc] initWithFrame:CGRectMake(0, 64, 12, 12)];
    pin.accessibilityIdentifier = @"Components.UI.PinIcon";
    UILabel *title = [UILabel new];
    title.accessibilityIdentifier = @"Encore.Label-internal";
    title.text = @"Library";
    title.textColor = UIColor.whiteColor;
    for (NSString *name in @[@"Components.UI.CardLibrary", @"Playlist.Row.Library"]) {
        BOOL grid = [name isEqual:@"Components.UI.CardLibrary"];
        cell.frame = grid ? CGRectMake(0, 200, 120, 170) : CGRectMake(0, 200, 390, 80);
        Class backing = grid ? InteractableLayoutBackingButton.class : LibraryItemStack.class;
        UIView *item = [[backing alloc] initWithFrame:cell.bounds];
        UIView *wrapper = [[UIView alloc] initWithFrame:item.bounds];
        wrapper.backgroundColor = UIColor.blackColor;
        [item addSubview:wrapper];
        [item addSubview:art];
        [item addSubview:pin];
        [item addSubview:title];
        [cell.contentView addSubview:item];
        item.accessibilityIdentifier = name;
        art.accessibilityIdentifier = grid ? @"Components.UI.CardLibrary.Artwork" : @"Artwork.Row.Library";
        cell.contentView.backgroundColor = item.backgroundColor = art.backgroundColor = UIColor.blackColor;
        [page addSubview:cell];
        for (NSNumber *hidden in @[@NO, @YES]) {
            pin.hidden = hidden.boolValue;
            [cell setNeedsLayout];
            [cell layoutIfNeeded];
            HARNESS_CHECK(!item.layer.backgroundColor && !cell.contentView.layer.backgroundColor);
            item.layer.backgroundColor = wrapper.layer.backgroundColor = UIColor.blackColor.CGColor;
            HARNESS_CHECK(!item.layer.backgroundColor && !wrapper.layer.backgroundColor && art.layer.backgroundColor);
            HARNESS_CHECK(pagePixel(page, 201) == 0x0E3B43);
        }
        HARNESS_CHECK(SGRThemeSelect(@"light"));
        HARNESS_CHECK(!item.layer.backgroundColor && rgb(title.textColor) == 0x15171A);
        HARNESS_CHECK(SGRThemeSelect(@"dark"));
        HARNESS_CHECK(!item.layer.backgroundColor && rgb(title.textColor) == 0xFFFFFF);
        SGBackgroundSelect(SGBackgroundDefault);
        HARNESS_CHECK(CGColorEqualToColor(item.layer.backgroundColor, UIColor.blackColor.CGColor));
        [cell removeFromSuperview];
        [cell prepareForReuse];
        [item removeFromSuperview];
        SGBackgroundSelect(SGBackgroundSolid);
    }
    puts("background: Library grid/list, pin changes, repaint, theme and Original restoration passed");
}

@interface AlbumLoaderView : UIView @end
@implementation AlbumLoaderView @end

static void checkAlbumPush(UIWindow *window) {
    UIViewController *home = [UIViewController new];
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:home];
    navigation.traitOverrides.displayScale = 1;
    navigation.view.frame = CGRectMake(0, 0, 390, 844);
    [window addSubview:navigation.view];
    [navigation.view layoutIfNeeded];
    _TtC33Navigation_PageAPIIntegrationImpl35IdentifiedPageHostingViewController *host = [_TtC33Navigation_PageAPIIntegrationImpl35IdentifiedPageHostingViewController new];
    host.URI = [NSURL URLWithString:@"spotify:album:0000000000000000000001"];
    host.view.backgroundColor = UIColor.blackColor;
    UIViewController *loader = [UIViewController new];
    [host addChildViewController:loader];
    loader.view = [[AlbumLoaderView alloc] initWithFrame:host.view.bounds];
    loader.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    loader.view.backgroundColor = UIColor.blackColor;
    [host.view addSubview:loader.view];
    [loader didMoveToParentViewController:host];
    UIView *loading = [[UIView alloc] initWithFrame:loader.view.bounds];
    loading.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    loading.backgroundColor = UIColor.blackColor;
    [loader.view addSubview:loading];
    [navigation pushViewController:host animated:NO];
    [navigation.view layoutIfNeeded];
    HARNESS_CHECK(host.view.window);
    HARNESS_CHECK(pagePixel(host.view, 300) == 0x0E3B43);
    [loading removeFromSuperview];
    loader.view.layer.backgroundColor = UIColor.blackColor.CGColor;
    HARNESS_CHECK(pagePixel(host.view, 300) == 0x0E3B43);

    UIView *page = [_TtC28CreativeWorkPlatform_PageKit24CreativeWorkTemplateView new];
    SGRFieldVeil *veil = [SGRFieldVeil new];
    [page addSubview:veil];
    [loader.view addSubview:page];
    page.frame = loader.view.bounds;
    veil.frame = page.bounds;
    [page layoutIfNeeded];
    for (NSNumber *alpha in @[@0, @0.5, @1]) {
        page.alpha = alpha.doubleValue;
        HARNESS_CHECK(pagePixel(host.view, 300) == 0x0E3B43);
    }
    SGSetInt(SGKeyAppBackgroundRGB, 0xFF00FF);
    SGBackgroundReload();
    NSInteger held = pagePixel(host.view, 300);
    [veil removeFromSuperview];
    NSInteger field = pagePixel(host.view, 300);
    HARNESS_CHECK(held == field);
    HARNESS_CHECK((field & 0xFF) && (field >> 16) && !(field & 0xFF00));
    HARNESS_CHECK(1.05 / brightness(SGColorRGB(pagePixel(host.view, 44))) >= 8);
    CGFloat alpha = CGColorGetAlpha(SGRSecondary().CGColor);
    CGFloat secondary = (field & 255) / 255.0 * (1 - alpha) + alpha;
    HARNESS_CHECK((.2848 * linear(secondary) + .7152 * linear(alpha) + .05) / brightness(SGColorRGB(field)) >= 4.5);
    SGSetInt(SGKeyAppBackgroundRGB, 0x0E3B43);
    SGBackgroundReload();
    HARNESS_CHECK(pagePixel(host.view, 300) == 0x0E3B43);
    [page removeFromSuperview];
    SGBackgroundSelect(SGBackgroundDefault);
    HARNESS_CHECK(pagePixel(host.view, 300) == 0);
    SGBackgroundSelect(SGBackgroundSolid);
    HARNESS_CHECK(pagePixel(host.view, 300) == 0x0E3B43);
    _TtC33Navigation_PageAPIIntegrationImpl35IdentifiedPageHostingViewController *other = [_TtC33Navigation_PageAPIIntegrationImpl35IdentifiedPageHostingViewController new];
    other.URI = [NSURL URLWithString:@"spotify:settings"];
    other.view.backgroundColor = UIColor.blackColor;
    [navigation pushViewController:other animated:NO];
    [navigation.view layoutIfNeeded];
    HARNESS_CHECK(pagePixel(other.view, 300) == 0);
    [navigation.view removeFromSuperview];
}

static void checkAlbumOpening(UIWindow *window) {
    UIView *page = [[_TtC28CreativeWorkPlatform_PageKit24CreativeWorkTemplateView alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
    page.traitOverrides.displayScale = 1;
    [window addSubview:page];
    SGRFieldVeil *veil = [[SGRFieldVeil alloc] initWithFrame:page.bounds];
    [page addSubview:veil];
    [page layoutIfNeeded];
    HARNESS_CHECK(pagePixel(page, 300) == 0x0E3B43 && !veil.userInteractionEnabled);
    cover = solidImage(UIColor.blueColor, CGSizeMake(16, 16));
    SGBackgroundSelect(SGBackgroundArtwork);
    [page layoutIfNeeded];
    HARNESS_CHECK(pagePixel(page, 300) == 0x0000FF);
    [veil removeFromSuperview];
    HARNESS_CHECK(pagePixel(page, 300) == 0x0000FF);
    [page removeFromSuperview];
    cover = nil;
    SGBackgroundSelect(SGBackgroundSolid);
}

static void checkLibraryBackground(UIWindow *window) {
    SGSetInt(SGKeyAppBackgroundRGB, 0x0E3B43);
    SGBackgroundReload();
    checkAlbumPush(window);
    checkAlbumOpening(window);
    UIView *page = [_TtC28YourLibrary_YourLibraryXImpl15YourLibraryView new];
    page.traitOverrides.displayScale = 1;
    UIView *content = [_TtC21YourLibrary_CommonKit22YourLibraryContentView new];
    UICollectionView *list = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:[UICollectionViewFlowLayout new]];
    list.backgroundView = [UIView new];
    page.backgroundColor = content.backgroundColor = list.backgroundColor = list.backgroundView.backgroundColor = UIColor.blackColor;
    [content addSubview:list];
    [page addSubview:content];
    [window addSubview:page];
    page.frame = CGRectMake(0, 0, 390, 844);
    content.frame = page.bounds;
    list.frame = content.bounds;
    [page layoutIfNeeded];
    HARNESS_CHECK(pagePixel(page, 300) == 0x0E3B43);
    checkLibraryItemBackground(page);

    UIView *underlap = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 390, 180)];
    underlap.backgroundColor = UIColor.redColor;
    [content addSubview:underlap];
    UIView *header = [[_TtC28YourLibrary_YourLibraryXImpl21YourLibraryHeaderView alloc] initWithFrame:CGRectMake(0, 0, 390, 142)];
    UIView *filters = [[_TtC21YourLibrary_CommonKit35YourLibraryHeaderContentFiltersView alloc] initWithFrame:CGRectMake(0, 98, 390, 44)];
    [page addSubview:header];
    [header addSubview:filters];
    CAGradientLayer *scrim = [CAGradientLayer layer];
    scrim.frame = header.bounds;
    NSArray *stops = @[(id)UIColor.blackColor.CGColor, (id)UIColor.clearColor.CGColor];
    scrim.colors = stops;
    [header.layer insertSublayer:scrim atIndex:0];
    backRootChips(header, filters);
    HARNESS_CHECK(pagePixel(page, 45) == 0x0E3B43 && pagePixel(page, 112) == 0x0E3B43);
    HARNESS_CHECK(pagePixel(page, 150) == 0xFF0000);
    cover = solidImage(UIColor.blueColor, CGSizeMake(16, 16));
    SGBackgroundSelect(SGBackgroundArtwork);
    HARNESS_CHECK(pagePixel(page, 112) == 0x0000FF && pagePixel(page, 300) == 0x0000FF);
    cover = solidImage(UIColor.whiteColor, CGSizeMake(16, 16));
    changed(SGCurrentArtworkDidChange);
    HARNESS_CHECK(pagePixel(page, 112) == 0x767676 && pagePixel(page, 300) == 0x767676);
    cover = solidImage(UIColor.greenColor, CGSizeMake(16, 16));
    changed(SGCurrentArtworkDidChange);
    HARNESS_CHECK(pagePixel(page, 112) == pagePixel(page, 300) && (pagePixel(page, 112) & 0x00FF00));
    cover = nil;
    SGBackgroundSelect(SGBackgroundDefault);
    HARNESS_CHECK([scrim.colors isEqual:stops] && pagePixel(page, 112) == 0);
    SGBackgroundSelect(SGBackgroundSolid);
    HARNESS_CHECK(pagePixel(page, 112) == 0x0E3B43);
    [page removeFromSuperview];
    SGSetInt(SGKeyAppBackgroundRGB, 0x121212);
    SGBackgroundReload();
    puts("background: first Library visit, opaque page-matched chip backing, live artwork and Default restoration passed");
}

static void checkPictureCrop(BOOL light) {
    UIGraphicsImageRendererFormat *format = UIGraphicsImageRendererFormat.defaultFormat;
    format.scale = 1;
    format.preferredRange = UIGraphicsImageRendererFormatRangeStandard;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(160, 90) format:format];
    cover = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [(light ? UIColor.whiteColor : UIColor.blackColor) setFill];
        [context fillRect:CGRectMake(0, 0, 160, 90)];
        [(light ? UIColor.blackColor : UIColor.whiteColor) setFill];
        [context fillRect:CGRectMake(64, 0, 32, 90)];
    }];
    SGAppBackgroundView *view = [SGAppBackgroundView new];
    [view refresh:SGRThemeForPage(light ? nil : @"library")];
    UIView *header = [UIView new];
    [view addSubview:header];
    [view coverBacking:header.layer];
    NSInteger constrained = light ? (contrast ? 0xB3B3B3 : 0xA0A0A0) : (contrast ? 0x4D4D4D : 0x595959);
    for (NSNumber *height in @[@433, @112, @433]) {
        view.frame = CGRectMake(0, 0, 200, height.doubleValue);
        header.frame = CGRectMake(0, 0, 200, 60);
        [view layoutIfNeeded];
        NSInteger expected = height.intValue == 112 ? (light ? 0 : 0xFFFFFF) : constrained;
        NSInteger pageRGB = pagePixel(view, 80), headerRGB = pagePixel(header, 30);
        if (pageRGB != expected || headerRGB != expected)
            HARNESS_FAIL(@"crop height %@ light %d contrast %d: page #%06lX header #%06lX expected #%06lX",
                         height, light, contrast, (long)pageRGB, (long)headerRGB, (long)expected);
    }
}

static void checkPictureContrast(UIView *home, UIView *library) {
    SGBackgroundSelect(SGBackgroundArtwork);
    for (NSNumber *increased in @[@NO, @YES]) {
        contrast = increased.boolValue;
        changed(UIAccessibilityDarkerSystemColorsStatusDidChangeNotification);
        UIView *dark = library.subviews.firstObject, *light = home.subviews.firstObject;
        [dark layoutIfNeeded];
        [light layoutIfNeeded];
        cover = solidImage(UIColor.blackColor, CGSizeMake(16, 16));
        changed(SGCurrentArtworkDidChange);
        HARNESS_CHECK(pagePixel(dark, 100) == 0 && pagePixel(light, 100) == (contrast ? 0xB3B3B3 : 0xA0A0A0));
        cover = solidImage(UIColor.whiteColor, CGSizeMake(16, 16));
        changed(SGCurrentArtworkDidChange);
        HARNESS_CHECK(pagePixel(light, 100) == 0xFFFFFF && pagePixel(dark, 100) == (contrast ? 0x4D4D4D : 0x595959));
        cover = solidImage(UIColor.redColor, CGSizeMake(16, 16));
        changed(SGCurrentArtworkDidChange);
        HARNESS_CHECK(pagePixel(dark, 100) == (contrast ? 0xA00000 : 0xB60000));
        HARNESS_CHECK(pagePixel(light, 100) == (contrast ? 0xFF9696 : 0xFF7474));
        checkPictureCrop(NO);
        checkPictureCrop(YES);
    }
    cover = nil;
    contrast = NO;
    changed(UIAccessibilityDarkerSystemColorsStatusDidChangeNotification);
    SGBackgroundSelect(SGBackgroundSolid);
}

static void checkLive(UIView *home, UICollectionView *search) {
    HARNESS_CHECK(!SGPageColors && !SGRThemeForView && [SGRPrimary() isEqual:UIColor.whiteColor]);
    HARNESS_CHECK([SGRPlayerBarFill(YES) isEqual:UIColor.whiteColor] && !SGRThemeEnabled());
    HARNESS_CHECK([SGRSecondary() isEqual:[UIColor colorWithWhite:1 alpha:.65]]);
    CALayer *base = [CALayer layer];
    base.backgroundColor = SGRNeutralField().CGColor;
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:base.backgroundColor]) == 0);
    SGModRow *background = SGAppBackgroundRow();
    SGModPage *options = (id)background.page();
    [options loadViewIfNeeded];
    SGSetInt(SGKeyAppBackgroundRGB, 0x121212);
    options.sections.firstObject.rows[1].action();
    HARNESS_CHECK([home.subviews.firstObject isKindOfClass:SGAppBackgroundView.class]);
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:home.subviews.firstObject.layer.backgroundColor]) == 0x121212);
    checkLibraryBackground(home.window);
    NSString *mixed = SGRThemeDuplicate(@"light", @"Dark Library");
    HARNESS_CHECK(mixed && SGRThemeSetColor(mixed, @"library", @"canvas", @0));
    HARNESS_CHECK(SGRThemeSetColor(mixed, @"library", @"glass", @0x292929));
    UIView *library = [[_TtC28YourLibrary_YourLibraryXImpl15YourLibraryView alloc] initWithFrame:home.bounds];
    [home.window addSubview:library];
    HARNESS_CHECK(SGPageColors.style == UIUserInterfaceStyleLight && library.overrideUserInterfaceStyle == UIUserInterfaceStyleDark);
    UIView *libraryBack = library.subviews.firstObject;
    HARNESS_CHECK([libraryBack isKindOfClass:SGAppBackgroundView.class]);
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:libraryBack.layer.backgroundColor]) == 0x121212);
    checkPictureContrast(home, library);
    [library removeFromSuperview];
    HARNESS_CHECK(SGRThemeDelete(mixed));
    puts("background: fresh dark Library uses its page contrast under a Light preset");
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    HARNESS_CHECK(!home.layer.backgroundColor && rgb(SGRPrimary()) == 0x15171A);
    UIColor *lightFill = [UIColor colorWithCGColor:home.subviews.firstObject.layer.backgroundColor];
    HARNESS_CHECK(brightness(lightFill) >= 0.40 && brightness(lightFill) < 0.45);
    HARNESS_CHECK(brightness(lightFill) / brightness(SGRSecondary()) >= 4.5);
    contrast = YES;
    changed(UIAccessibilityDarkerSystemColorsStatusDidChangeNotification);
    UIColor *highFill = [UIColor colorWithCGColor:home.subviews.firstObject.layer.backgroundColor];
    HARNESS_CHECK(brightness(highFill) > brightness(lightFill) && brightness(highFill) / brightness(SGRSecondary()) >= 7);
    contrast = NO;
    changed(UIAccessibilityDarkerSystemColorsStatusDidChangeNotification);
    options.sections.firstObject.rows[0].action();
    HARNESS_CHECK(rgb([UIColor colorWithCGColor:home.layer.backgroundColor]) == 0xF2F4F8);
    HARNESS_CHECK(SGRThemeSelect(@"dark"));
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyAppBackgroundMode];
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyAppBackgroundRGB];
    puts("background: Appearance selection, Light canvas, AMOLED and theme restoration passed");
    checkDarkFirstLists(home.window, search);
    checkHeaderScrim(home.window);
    checkLibraryReuse(home.window);
    checkHeaders(home.window);
    checkArtistControls(home.window);
    checkHomeReset(home);
    checkColorPages(home.window);
    checkTrackTitles(home.window);
    checkListCanvasAndSearch(home.window);
    checkSearchInk(home.window);
    checkLyricsPreviews(home.window);
    checkPlayerLyricsPanel(home.window);
    checkQueueAccent(home.window);
    checkPlayerControls(home.window);
    checkAutomaticBars(home);
    checkPlayerBackgroundInk(home.window);
    UILabel *title = [UILabel new];
    title.text = @"Example";
    title.textColor = UIColor.whiteColor;
    [home addSubview:title];
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(0,0,100,100)];
    [home addSubview:card];
    SGRSurfaceIn(card, 12);
    [card layoutIfNeeded];
    HARNESS_CHECK(card.overrideUserInterfaceStyle == UIUserInterfaceStyleDark);
    UITableViewController *editor = (id)SGRThemeSettingsPage();
    UINavigationBarAppearance *stock = [UINavigationBarAppearance new];
    stock.titleTextAttributes = @{NSForegroundColorAttributeName:UIColor.orangeColor};
    editor.navigationItem.standardAppearance = stock;
    UILabel *time = [UILabel new];
    time.text = @"1:25";
    [home.window addSubview:time];
    SGRTimeLabelStyle(time);
    UIColor *stockTime = time.textColor;
    HARNESS_CHECK([stockTime isEqual:[UIColor colorWithWhite:1 alpha:0.265]]);
    [editor loadViewIfNeeded];
    HARNESS_CHECK([editor.tableView numberOfRowsInSection:0] == 3);
    checkSlider();
    id token = [NSNotificationCenter.defaultCenter addObserverForName:SGRAccentDidChangeNotification object:nil queue:nil
        usingBlock:^(NSNotification *note) { changed(SGRInheritedAccentDidChange); }];
    HARNESS_CHECK(SGRThemeSelect(@"light"));
    [NSNotificationCenter.defaultCenter removeObserver:token];
    [card layoutIfNeeded];
    HARNESS_CHECK(home.overrideUserInterfaceStyle == UIUserInterfaceStyleLight && card.overrideUserInterfaceStyle == UIUserInterfaceStyleLight);
    HARNESS_CHECK(rgb(SGPageBackground()) == 0xF2F4F8 && rgb(SGCardBackground()) == 0xFFFFFF);
    HARNESS_CHECK(editor.overrideUserInterfaceStyle == UIUserInterfaceStyleLight && rgb(editor.tableView.backgroundColor) == 0xF2F4F8);
    UINavigationItem *item = editor.navigationItem;
    for (UINavigationBarAppearance *bar in @[item.standardAppearance, item.scrollEdgeAppearance, item.compactAppearance]) {
        HARNESS_CHECK(rgb(bar.titleTextAttributes[NSForegroundColorAttributeName]) == 0x15171A);
        HARNESS_CHECK(rgb(bar.largeTitleTextAttributes[NSForegroundColorAttributeName]) == 0x15171A);
        HARNESS_CHECK(rgb(bar.backgroundColor) == 0xF2F4F8);
        HARNESS_CHECK(rgb(bar.backButtonAppearance.normal.titleTextAttributes[NSForegroundColorAttributeName]) == rgb(SGGreen()));
    }
    HARNESS_CHECK(rgb(time.textColor) == 0x515865);
    checkControls(home);
    HARNESS_CHECK(rgb(title.textColor) == 0x15171A && rgb(SGRPrimary()) == 0x15171A);
    HARNESS_CHECK(rgb(SGRSecondary()) == 0x515865 && rgb(SGGreen()) == SGRAccentRGB());
    checkContrast(SGRThemeForPage(nil));
    checkSubtree(home);
    checkRails();
    checkBar(NO);
    UILabel *late = [UILabel new];
    [home addSubview:late];
    late.textColor = UIColor.whiteColor;
    HARNESS_CHECK(rgb(late.textColor) == 0x15171A);
    static char glassKey;
    UIView *control = [[UIView alloc] initWithFrame:CGRectMake(0,0,44,44)];
    [home addSubview:control];
    UIVisualEffectView *glass = (id)SGRGlassInside(control, &glassKey, 44);
    HARNESS_CHECK(glass.effect && glass.overrideUserInterfaceStyle == UIUserInterfaceStyleLight);
    SGRShowGlass(glass, NO);
    HARNESS_CHECK(!glass.effect && CGColorGetAlpha(glass.contentView.backgroundColor.CGColor) == 0);
    solid = YES;
    changed(UIAccessibilityReduceTransparencyStatusDidChangeNotification);
    SGRRefreshGlass(glass);
    HARNESS_CHECK(!glass.effect && CGColorGetAlpha(glass.contentView.backgroundColor.CGColor) == 0);
    SGRShowGlass(glass, YES);
    HARNESS_CHECK(!glass.effect && CGColorGetAlpha(glass.contentView.backgroundColor.CGColor) == 1);
    checkBar(YES);
    [card layoutIfNeeded];
    glass = (id)SGRGlassInside(control, &glassKey, 44);
    HARNESS_CHECK(!glass.effect && CGColorGetAlpha(glass.contentView.backgroundColor.CGColor) == 1);
    HARNESS_CHECK(rgb(card.subviews.firstObject.backgroundColor) == 0xE8EEF6);
    solid = NO;
    changed(UIAccessibilityReduceTransparencyStatusDidChangeNotification);
    HARNESS_CHECK(glass.effect && CGColorGetAlpha(glass.contentView.backgroundColor.CGColor) < 1);
    contrast = YES;
    changed(UIAccessibilityDarkerSystemColorsStatusDidChangeNotification);
    checkRails();
    checkContrast(SGRThemeForPage(nil));
    checkEditing(home, title);
    HARNESS_CHECK([item.standardAppearance.titleTextAttributes[NSForegroundColorAttributeName] isEqual:UIColor.orangeColor]);
    HARNESS_CHECK(!item.compactAppearance && !item.scrollEdgeAppearance && !item.compactScrollEdgeAppearance);
    HARNESS_CHECK([time.textColor isEqual:[UIColor colorWithWhite:1 alpha:0.7]]);
    puts("theme: stock AMOLED, Light, live views, settings, accessibility and custom presets passed");
}

static void artwork(NSArray<UIColor *> *samples, NSUInteger index, NSInteger empty, NSString *key) {
    __block NSInteger changes = 0;
    id observer = [NSNotificationCenter.defaultCenter addObserverForName:SGPageThemeDidChange object:nil queue:nil
        usingBlock:^(NSNotification *note) { changes++; }];
    if (index == samples.count) {
        playing = @"coverless";
        [follower playerStateDidChange:SGPlayerState()];
        HARNESS_CHECK(changes == 1 && rgb(SGRNeutralField()) == empty);
        playing = coverOwner;
        [follower playerStateDidChange:SGPlayerState()];
        playing = nil;
        [follower playerStateDidChange:nil];
        HARNESS_CHECK(changes == 2 && rgb(SGRNeutralField()) == empty);
        // The real palette queue is serial: this completion follows the invalidated request.
        [SGRPalette paletteForImage:cover request:(SGRPaletteRequest){.mainColor=YES} completion:^(SGRPalette *result) {
            HARNESS_CHECK(changes == 2 && rgb(SGRNeutralField()) == empty);
            playing = coverOwner;
            changed(SGRNowPlayingArtworkDidChangeNotification);
            HARNESS_CHECK(SGRThemeSelect(@"dark") && [SGRPrimary() isEqual:UIColor.whiteColor]);
            HARNESS_CHECK(changes == 3);
            [SGRPalette paletteForImage:cover request:(SGRPaletteRequest){.mainColor=YES} completion:^(SGRPalette *unused) {
                HARNESS_CHECK(changes == 3 && !SGRThemeEnabled());
                [NSNotificationCenter.defaultCenter removeObserver:observer];
                [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyTheme];
                puts("theme: bright, dark, saturated, coverless, cleared and stale artwork passed");
                exit(0);
            }];
        }];
        return;
    }
    NSInteger previous = rgb(SGRNeutralField());
    if (index == 2) {
        cover = solidImage(UIColor.greenColor, CGSizeMake(32,32));
        changed(SGRNowPlayingArtworkDidChangeNotification);
    }
    cover = solidImage(samples[index], CGSizeMake(32,32));
    changed(SGRNowPlayingArtworkDidChangeNotification);
    [follower playerStateDidChange:SGPlayerState()];
    HARNESS_CHECK(!changes && rgb(SGRNeutralField()) == previous);
    if (index == 3) {
        HARNESS_CHECK(SGRThemeSetColor(key, @"detail", @"primary", @0xFFFFEE));
        HARNESS_CHECK(changes == 1 && rgb(SGRNeutralField()) == previous && rgb(SGRThemeForPage(@"detail").primary) == 0xFFFFEE);
    }
    [SGRPalette paletteForImage:cover request:(SGRPaletteRequest){.mainColor=YES} completion:^(SGRPalette *result) {
        [NSNotificationCenter.defaultCenter removeObserver:observer];
        if (changes != (index == 3 ? 2 : 1))
            HARNESS_FAIL(@"artwork sample %lu: %ld theme notifications", (unsigned long)index, (long)changes);
        HARNESS_CHECK(rgb(SGRNeutralField()) != previous && rgb(SGRNeutralField()) != empty);
        SGRThemePalette *palette = SGRThemeForPage(nil);
        checkContrast(palette);
        checkRails();
        if (index == 2) {
            CGFloat r, g, b;
            for (UIColor *role in @[palette.canvas, palette.card, palette.accent, palette.glass]) {
                [role getRed:&r green:&g blue:&b alpha:NULL];
                HARNESS_CHECK(r > b && r > g);
            }
        }
        artwork(samples, index+1, empty, key);
    }];
}

#import "navigation.inc"

@interface ThemeScene : UIResponder <UIWindowSceneDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation ThemeScene
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window.rootViewController = [UIViewController new];
    UIView *home = self.window.rootViewController.view;
    home.accessibilityIdentifier = @"HomePageView";
    home.backgroundColor = UIColor.blackColor;
    [self.window makeKeyAndVisible];
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([NSProcessInfo.processInfo.arguments containsObject:@"navigation"]) {
            startNavigation(self.window);
            return;
        }
        if (themedLaunch()) {
            HARNESS_CHECK(SGRAccentSubstitutionEnabled() && SGRAccentRGB() != SGSpotifyGreen);
            HARNESS_CHECK(rgb(SGRAccentColor()) == rgb(SGRThemeForPage(nil).accent));
            puts("theme: Spotify pick plus Light launch uses the clamped accent");
            exit(0);
        }
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyPlayerStyle];
        SGPrefsChanged();
        checkStyleRestart(UIUserInterfaceIdiomPad);
        checkStyleRestart(UIUserInterfaceIdiomPhone);
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyPlayerStyle];
        puts("PASS live player style without restart on iPad and iPhone");
        NSString *suite = [@"retrine.theme.check." stringByAppendingString:NSUUID.UUID.UUIDString];
        checkThemeBackup([[NSUserDefaults alloc] initWithSuiteName:suite], suite);
        UICollectionView *search = darkSearchResults(home.window);
        HarnessWhen(@"Dark Search artwork wash", ^BOOL { return search.backgroundView != nil; }, ^{
            checkLive(home, search);
            checkObservers();
            checkLateExclusion(home);
            checkPressInk(home);
            checkLiveAccent();
            // Let checkLive's deliberate reentrant theme application drain before counting artwork changes.
            dispatch_async(dispatch_get_main_queue(), ^{
                contrast = YES;
                NSString *key = SGRThemeDuplicate(@"artwork", @"Live cover");
                HARNESS_CHECK(key);
                checkContrast(SGRThemeForPage(nil));
                artwork(@[UIColor.whiteColor, UIColor.blackColor, UIColor.redColor, UIColor.blueColor], 0, rgb(SGRNeutralField()), key);
            });
        });
    });
}
@end
@interface ThemeApp : UIResponder <UIApplicationDelegate> @end
@implementation ThemeApp @end
int main(int argc, char **argv) {
    @autoreleasepool {
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyTheme];
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyAppBackgroundMode];
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(ThemeApp.class));
    }
}
