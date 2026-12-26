// The header's text and controls, the redesign's own. Laid out top down from where the content has to start
// for its bottom to sit SGRHeaderInfoBottom above the view's.
#import "Core/SGCore.h"
#import "SGRHeaderInfo.h"
#import "SGRHeroVeil.h"
#import "SGRBarTitle.h"
#import "SGRActionRow.h"
#import "SGRRestyle.h"
#import "SGRStretchHero.h"
#import "SGRTokens.h"
#import "Redesigned/Theme/SGRTheme.h"
#import "Redesigned/Album/SGRCoverBeside.h"

const CGFloat SGRHeaderInfoBottom = 14;
const CGFloat SGRHeaderInfoTitleRise = 56;

UIControl *SGRHeaderDownloadControl(UIView *header) {
    static char granularKey, plainKey;
    UIView *button = SGRFindByIdentifier(header, @"DownloadButton.Granular*", &granularKey);
    if (![button isKindOfClass:UIControl.class])
        button = SGRFindByIdentifier(header, @"Components.UI.DownloadButton", &plainKey);
    return [button isKindOfClass:UIControl.class] ? (UIControl *)button : nil;
}

BOOL SGRPageFullCover(NSString *key) {
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    id legacy = [prefs objectForKey:SGRKeyFullBleedCovers];
    if (![prefs boolForKey:SGRKeyFullCoverMigrated]) {
        if (legacy) {
            for (NSString *destination in @[SGRKeyAlbumFullCover, SGRKeyPlaylistFullCover]) {
                if (![prefs objectForKey:destination]) [prefs setObject:legacy forKey:destination];
            }
        }
        // Older builds still own this key. Keep it unchanged for rollback, but never consult it again.
        [prefs setBool:YES forKey:SGRKeyFullCoverMigrated];
        SGPrefsChanged();
    }
    // Unset, an album's static cover is the Music app's centred card (its animated cover fills the hero either way);
    // a playlist's picture is full screen.
    return SGFlag(key, ![key isEqualToString:SGRKeyAlbumFullCover]);
}

static BOOL playInPageColour(void) {
    static BOOL on;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ on = SGEnabled(SGRKeyPlayInPageColour); });
    return on;
}

static BOOL cutOutPlay(void) {
    static BOOL on;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ on = SGFlag(SGRKeyArtistCutOutPlay, NO); });
    return on;
}

static BOOL accentPlay(void) {
    static BOOL on;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ on = SGFlag(SGRKeyAccentPlay, NO); });
    return on;
}

// The text kSide in from the edges; Play at least kPlayWidth wide, the Music app's; the gaps between.
static const CGFloat kSide = 20, kPlayWidth = 148, kRowSpacing = 16, kRowAbove = 16, kAboutAbove = 14;
static const CGFloat kCenteredPlayWidth = 160;
// The songs under a header stand in a column this wide in the middle of an iPad's page, wider than any phone.
const CGFloat SGRHeaderColumn = 672;
static CGFloat insetOf(CGFloat width) { return kSide + MAX(0, round((width - SGRHeaderColumn) / 2)); }
CGFloat SGRHeaderTextWidth(CGFloat width) { return MAX(0, width - 2 * insetOf(width)); }
// Round Play: the row as tall as the circle, the Music app's artist Play, and the round buttons either side this far off it.
static const CGFloat kRoundRow = 72, kRoundSpacing = 20;
// The pinned top bar under the top safe area, how far past its line the content goes before it is clipped, and how
// far under the line the clip fades in, clear at the line and opaque from there.
static const CGFloat kTopBar = 44, kUnderBar = 0.5, kBarFade = 14;
static void *kClipScrollContext = &kClipScrollContext;

// The title, the creator, the length and the description, in the Music app's sizes (iOS 26.4): the title Title2 bold,
// the creator about the title's size (Title3) regular, the metadata Footnote semibold, the description Footnote.
typedef NS_ENUM(NSUInteger, SGRInfoLine) { SGRInfoTitle, SGRInfoCreator, SGRInfoLength, SGRInfoAbout };
static UIFontTextStyle infoStyle(SGRInfoLine line) {
    return @[UIFontTextStyleTitle2, UIFontTextStyleTitle3, UIFontTextStyleFootnote, UIFontTextStyleFootnote][line];
}
static UIFontWeight infoWeight(SGRInfoLine line) {
    return line == SGRInfoTitle ? UIFontWeightBold : line == SGRInfoLength ? UIFontWeightSemibold : UIFontWeightRegular;
}
static UIFont *infoFont(SGRInfoLine line) {
    return SGCategoryCappedFont(infoStyle(line), infoWeight(line),
        line == SGRInfoTitle ? UIContentSizeCategoryAccessibilityExtraLarge : UIContentSizeCategoryAccessibilityMedium);
}

static UILabel *infoLabel(UIView *parent, UIFont *font, UIColor *color, NSInteger lines, NSTextAlignment alignment) {
    UILabel *label = [UILabel new];
    label.font = font;
    label.textColor = color;
    label.numberOfLines = lines;
    label.textAlignment = alignment;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    label.hidden = YES;
    [parent addSubview:label];
    return label;
}

static BOOL setText(UILabel *label, NSString *text) {
    if ([label.text ?: @"" isEqualToString:text ?: @""]) return NO;
    label.text = text;
    label.hidden = text.length == 0;
    return YES;
}

// The most a title picture takes: a share of the text's width, and a height near two and a half lines of the artist's
// Large Title, the wordmark's weight on the Music app's hero.
static const CGFloat kLogoWidthShare = 0.9, kLogoMaxHeight = 100, kLogoMostScale = 1.75;
static const NSUInteger kMeasuredWidths = 3;
typedef struct { CGSize slot; CGRect pixels, visible; } LogoLayout;
static LogoLayout logoLayout(CGSize master, CGRect ink, SGArtistLogoAdjustments a, CGFloat text, CGFloat maximum, CGFloat scale) {
    CGRect crop = a.trim ? ink : CGRectMake(0, 0, 1, 1);
    CGFloat w = master.width * crop.size.width, h = master.height * crop.size.height;
    CGFloat cap = floor(text * MIN(1, kLogoWidthShare * scale));
    maximum *= scale;
    if (w <= 0 || h <= 0 || cap <= 0) return (LogoLayout){};
    CGFloat fit = MIN(cap / w, maximum / h) * a.scale;
    CGSize slot = CGSizeMake(MIN(cap, ceil(w * fit)), MIN(maximum, ceil(h * fit + 2 * fabs(a.offsetY))));
    CGRect pixels = CGRectMake((slot.width - w * fit) / 2 - crop.origin.x * master.width * fit,
        (slot.height - h * fit) / 2 + a.offsetY - crop.origin.y * master.height * fit,
        master.width * fit, master.height * fit);
    CGRect marked = CGRectMake(pixels.origin.x + ink.origin.x * pixels.size.width,
        pixels.origin.y + ink.origin.y * pixels.size.height, ink.size.width * pixels.size.width, ink.size.height * pixels.size.height);
    return (LogoLayout){slot, pixels, CGRectIntersection((CGRect){CGPointZero,slot}, marked)};
}

// Normalization gives even an opaque JPEG an alpha channel. Compare premultiplied ink with its own alpha.
static BOOL whiteCutout(UIImage *image) {
    if (!image.CGImage) return NO;
    enum { side = 64, fringeAlpha = 32 };
    const CGFloat whiteFloor = 0.90, neutralSpread = 0.05;
    uint8_t pixels[side * side][4] = {};
    CGColorSpaceRef rgb = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef ctx = CGBitmapContextCreate(pixels, side, side, 8, side * 4, rgb,
        kCGBitmapByteOrder32Big | (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(rgb);
    if (!ctx) return NO;
    CGContextDrawImage(ctx, CGRectMake(0, 0, side, side), image.CGImage);
    CGContextRelease(ctx);
    BOOL clear = NO, ink = NO;
    for (NSUInteger i = 0; i < side * side; i++) {
        const uint8_t *p = pixels[i];
        if (!p[3]) clear = YES;
        if (p[3] < fringeAlpha) continue;
        int low = MIN(p[0], MIN(p[1], p[2])), high = MAX(p[0], MAX(p[1], p[2]));
        if (low < p[3] * whiteFloor || high - low > p[3] * neutralSpread) return NO;
        ink = YES;
    }
    return clear && ink;
}

static BOOL visibleInk(UIImage *image, LogoLayout layout, CGFloat scale) {
    if (CGRectIsEmpty(layout.visible)) return NO;
    size_t w = ceil(layout.slot.width * scale), h = ceil(layout.slot.height * scale);
    CGContextRef ctx = CGBitmapContextCreate(NULL, w, h, 8, w, NULL, (CGBitmapInfo)kCGImageAlphaOnly);
    if (!ctx) return NO;
    CGContextClearRect(ctx, CGRectMake(0,0,w,h));
    CGContextScaleCTM(ctx, scale, scale);
    CGContextClipToRect(ctx, (CGRect){CGPointZero,layout.slot});
    CGRect r = layout.pixels;
    r.origin.y = layout.slot.height - CGRectGetMaxY(r);
    CGContextDrawImage(ctx, r, image.CGImage);
    uint8_t *bytes = CGBitmapContextGetData(ctx);
    BOOL ink = NO;
    for (size_t i = 0; i < w*h && !ink; i++) ink = bytes[i] != 0;
    CGContextRelease(ctx);
    return ink;
}
// Between the creator's picture and the name.
static const CGFloat kPictureGap = 8;

// A face is at least this wide, and square give or take a point.
static const CGFloat kMinFace = 16;
// The creator's faces (-showCreatorFaces:from:): how many at most, the most a circle is across, how far on each next one
// starts as a share of that, and the clear ring cut around the one before out of it.
static const NSUInteger kMaxFaces = 3;
static const CGFloat kMaxFaceSide = 22, kFaceStep = 0.85, kFaceRing = 1.5;

static BOOL squareFace(UIView *v) {
    CGSize size = v.bounds.size;
    return size.width >= kMinFace && fabs(size.width - size.height) <= 1;
}

static BOOL faceSized(UIView *v) {
    return [v isKindOfClass:UIImageView.class] && squareFace(v);
}

// The avatar an image view on Spotify's creator line draws a face in: the outermost of the square views running up from
// it, short of `root`. Spotify's avatar is a square that clips the picture (which may be wider than it, a portrait
// filled across it) and holds the artist's initial under it; the image view counts as its own avatar only when it is
// square itself. nil when neither it nor the view it sits in is a face's square.
static UIView *avatarOf(UIImageView *image, UIView *root) {
    UIView *avatar = squareFace(image) ? image : nil;
    for (UIView *up = image.superview; up && up != root && squareFace(up); up = up.superview) avatar = up;
    return avatar;
}

// Where `v` starts in `root`, on the side a line in its direction starts from.
static CGFloat leadingEdge(UIView *v, UIView *root, BOOL rtl) {
    return [v convertPoint:CGPointMake(rtl ? v.bounds.size.width : 0, 0) toView:root].x;
}

UIImageView *SGRCreatorPicture(UIView *root) {
    if (!root) return nil;
    // The faces of a facepile overlap, the leading one first to the eye.
    BOOL rtl = root.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    __block UIImageView *found = nil;
    __block CGFloat edge = 0;
    SGForEachView(root, ^(UIView *v) {
        if (!faceSized(v)) return;
        CGFloat x = leadingEdge(v, root, rtl);
        if (!found || (rtl ? x > edge : x < edge)) found = (UIImageView *)v, edge = x;
    });
    return found;
}

static BOOL shownIn(UIView *v, UIView *root) {
    for (UIView *up = v; up; up = up.superview) {
        if (up.hidden || up.alpha < 0.01) return NO;
        if (up == root) return YES;
    }
    return NO;
}

NSArray<UIImageView *> *SGRCreatorFaces(UIView *root, NSString **creator) {
    *creator = nil;
    if (!root) return @[];
    BOOL rtl = root.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    // Every avatar, its picture shown or not, so its initial is never the name; and each one with a shown image view,
    // the first of them, its face.
    NSHashTable<UIView *> *avatars = [NSHashTable hashTableWithOptions:NSPointerFunctionsObjectPointerPersonality];
    NSMapTable<UIView *, UIImageView *> *shownFaces = [NSMapTable strongToStrongObjectsMapTable];
    NSMutableArray<UIView *> *found = [NSMutableArray array];
    SGForEachView(root, ^(UIView *v) {
        if (![v isKindOfClass:UIImageView.class]) return;
        UIView *avatar = avatarOf((UIImageView *)v, root);
        if (!avatar) return;
        [avatars addObject:avatar];
        if (!shownIn(v, root) || [shownFaces objectForKey:avatar]) return;
        [shownFaces setObject:(UIImageView *)v forKey:avatar];
        [found addObject:avatar];
    });
    // The name: the first label shown with text that is not an avatar's initial.
    __block UILabel *name = nil;
    SGForEachView(root, ^(UIView *v) {
        if (name || ![v isKindOfClass:UILabel.class] || !shownIn(v, root)) return;
        for (UIView *up = v.superview; up && up != root; up = up.superview) {
            if ([avatars containsObject:up] || SGClassNamed(up.class, @"AvatarView")) return;
        }
        if ([((UILabel *)v).text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length) name = (UILabel *)v;
    });
    // With no name shown there is nothing to tell a face from a badge after it by: none.
    if (!name) return @[];
    *creator = [name.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    CGFloat nameEdge = leadingEdge(name, root, rtl);
    NSMutableArray<UIImageView *> *faces = [NSMutableArray array];
    NSMapTable<UIView *, NSNumber *> *edges = [NSMapTable strongToStrongObjectsMapTable];
    for (UIView *avatar in found) {
        CGFloat x = leadingEdge(avatar, root, rtl);
        if (rtl ? x <= nameEdge : x >= nameEdge) continue;
        UIImageView *face = [shownFaces objectForKey:avatar];
        [faces addObject:face];
        [edges setObject:@(x) forKey:face];
    }
    return [faces sortedArrayWithOptions:NSSortStable usingComparator:^NSComparisonResult(UIView *one, UIView *other) {
        NSComparisonResult order = [[edges objectForKey:one] compare:[edges objectForKey:other]];
        return rtl ? -order : order;
    }];
}

@interface SGRPlaylistHero : UIView
@property (nonatomic, readonly) BOOL squareOnly;
@property (nonatomic, readonly) CGFloat dissolveHeight;
@end

static BOOL fullBleed(UIView *hero) {
    if ([hero isKindOfClass:objc_lookUpClass("SGRPlaylistHero")]) return !((SGRPlaylistHero *)hero).squareOnly;
    return [hero isKindOfClass:objc_lookUpClass("SGRStretchHero")] && ((SGRStretchHero *)hero).dissolves;
}

BOOL SGRHeroCoversStatusBar(UIView *hero) {
    UIWindow *window = hero.window;
    if (!window || hero.hidden || hero.alpha <= 0 || !fullBleed(hero)) return NO;
    CGRect frame = [hero convertRect:hero.bounds toView:window];
    // Converting through the playlist's fractional header offsets can leave a positive residue at y=0.
    CGFloat scale = hero.traitCollection.displayScale;
    return !CGRectIsEmpty(frame) && round(CGRectGetMinY(frame) * scale) <= 0 &&
        CGRectGetMaxY(frame) >= window.safeAreaInsets.top;
}

static UIView *fullBleedBehind(UIView *info) {
    for (UIView *host = info.superview; host && host != info.window; host = host.superview) {
        if ([host isKindOfClass:UIImageView.class] && ((UIImageView *)host).image) return host;
        for (UIView *child in host.subviews) {
            UIView *hero = child;
            if ([child.accessibilityIdentifier isEqual:@"_backgroundViewContainer"])
                hero = child.subviews.firstObject.subviews.firstObject;
            if (fullBleed(hero)) return hero;
        }
    }
    return nil;
}

@interface SGRHeaderInfo () <UIGestureRecognizerDelegate, UIContextMenuInteractionDelegate>
@end

@implementation SGRHeaderInfo {
    UILabel *_title, *_creator, *_length, *_about;
    UIView *_logo, *_titleTarget;
    UIContextMenuInteraction *_logoMenu;
    UIImageView *_logoPixels;
    __weak UIImage *_styledLogo;
    NSMutableDictionary<NSNumber *, NSNumber *> *_inkAtWidth;
    BOOL _showingLogo;
    CGRect _ink;
    SGArtistLogoAdjustments _adjustments;
    UIImageView *_picture;   // the creator's, round, before the name
    __weak UIImageView *_pictureSource;
    // The creator's faces (-showCreatorFaces:from:), made with the first of them: the circles in a view of their own
    // before the name, Spotify's image views they are read from (weakly), the line and the name they belong to, and the
    // pictures they show. A rebuild is pending while facesPending is set.
    UIView *_faces;
    NSPointerArray *_faceSources;
    __weak UIView *_faceParent;
    NSString *_faceName;
    NSArray<UIImage *> *_faceImages;
    BOOL _facesPending;
    // What the faces' circles and cut rings were last made for (-sgr_placeFaces:rtl:).
    CGFloat _placedSide, _placedStep;
    BOOL _placedRTL;
    NSUInteger _placedCount;
    UIImage *_titleImage;   // what the title's place is laid out for; the logo keeps its picture while it fades out
    NSNumber *_whiteCutout;
    SGRMirrorButton *_shuffle, *_trailing, *_download;
    BOOL _centerActions;
    // Shuffle's place holds the page's own button (-showLeadingSymbol:label:action:).
    BOOL _leadingOwn;
    SGRPlayCapsule *_play;
    __weak UIView *_creatorLink;
    // The lines measured at each text width a pass asks at (-sgr_linesAt:). Emptied when what they are measured from
    // changes: the text, the fonts, the title picture, the creator's picture or faces.
    NSMutableDictionary<NSNumber *, NSArray<NSValue *> *> *_lines;
    // Where the content starts, as last laid out; and the mask that clips it under the top bar (-clipUnderTopBar).
    CGFloat _contentTop;
    CAGradientLayer *_barClip;
    BOOL _clipsUnderBar;
    __weak UIScrollView *_clipScroll;
    __weak UIView *_clipPage;
    __weak UIView *_clipHero;
    BOOL _coversStatusBar;
    CGFloat _collapsed;
    BOOL _beside, _besideFonts, _coverRTL;
    CGRect _leadingArt;
    BOOL _themed;
    // Laid out once at a size: until then every pass runs outside any animation (-layoutSubviews).
    BOOL _laidOut;
    __weak UIView *_besideMore, *_besideDownload;
    __weak UIView *_morePage, *_downloadPage;
    dispatch_block_t _besideRefresh;
    id _besideDefaultsObserver, _besideTextObserver;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _lines = [NSMutableDictionary dictionary];
    _titleImageMaxHeight = kLogoMaxHeight;
    _titleImageScale = 1;
    _title = infoLabel(self, infoFont(SGRInfoTitle), UIColor.whiteColor, 2, NSTextAlignmentCenter);
    _title.accessibilityTraits = UIAccessibilityTraitHeader;
    UIColor *secondary = SGRStockPageSecondary();
    _creator = infoLabel(self, infoFont(SGRInfoCreator), secondary, 1, NSTextAlignmentCenter);
    _length = infoLabel(self, infoFont(SGRInfoLength), secondary, 1, NSTextAlignmentCenter);
    _about = infoLabel(self, infoFont(SGRInfoAbout), secondary, 2, NSTextAlignmentCenter);
    [self sgr_besideTypography:NO traits:self.traitCollection];
    _picture = [UIImageView new];
    _picture.contentMode = UIViewContentModeScaleAspectFill;
    _picture.clipsToBounds = YES;
    _picture.hidden = YES;
    [self addSubview:_picture];

    _shuffle = [[SGRMirrorButton alloc] initWithFrame:CGRectZero];
    _shuffle.fallbackGlyph = [UIImage systemImageNamed:@"shuffle"];
    // White like the buttons beside it while off -- Spotify's off gray read as a disabled button next to the
    // white download (issue #65) -- and the accent while on, so its state still shows.
    _shuffle.glyphColor = SGRPrimary();
    _shuffle.onGlyphColor = SGRAccent();
    _play = [[SGRPlayCapsule alloc] initWithFrame:CGRectZero];
    [self sgr_fillPlay];
    _trailing = [[SGRMirrorButton alloc] initWithFrame:CGRectZero];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(sgr_refreshButtons:)
                                              name:SGRHeaderButtonsDidChangeNotification object:nil];
    [self sgr_refreshButtons:nil];
    for (UIView *button in @[_shuffle, _play, _trailing]) {
        button.hidden = YES;
        [self addSubview:button];
    }
    return self;
}

- (void)sgr_refreshButtons:(NSNotification *)note {
    BOOL flat = SGFlag(SGRKeyFlatHeaderButtons, NO);
    [_shuffle setFlat:flat];
    [_trailing setFlat:flat];
    [_download setFlat:flat];
}

- (void)sgr_styleLogo:(SGRThemePalette *)palette {
    if (!_titleImage) return;
    BOOL original = _adjustments.tint == SGArtistLogoTintOriginal;
    BOOL adapt = original && palette.style == UIUserInterfaceStyleLight;
    if (adapt && !_whiteCutout) _whiteCutout = @(whiteCutout(_titleImage));
    BOOL darkInk = adapt && _whiteCutout.boolValue;
    UIImageRenderingMode mode = original && !darkInk
        ? UIImageRenderingModeAlwaysOriginal : UIImageRenderingModeAlwaysTemplate;
    UIColor *ink = _adjustments.tint == SGArtistLogoTintAccent ? (palette.accent ?: SGRAccent())
                                                             : (darkInk ? palette.primary : UIColor.whiteColor);
    if (SGRThemeStyle && self.window) SGRThemeStyle(_logoPixels, mode == UIImageRenderingModeAlwaysTemplate ? ink : nil, nil);
    if (![_logoPixels.tintColor isEqual:ink]) _logoPixels.tintColor = ink;
    if (_styledLogo != _titleImage || !_logoPixels.image || _logoPixels.image.renderingMode != mode) {
        _logoPixels.image = [_titleImage imageWithRenderingMode:mode];
        _styledLogo = _titleImage;
    }
    if (_titleImagePlaced) _titleImagePlaced(_logo, _logoPixels);
}

- (void)sgr_refreshTheme {
    if (!self.window) return;
    SGRThemePalette *palette = SGRThemeForPage(@"detail");
    if (palette) {
        UIView *hero = _beside || self.artistControls ? nil : fullBleedBehind(self);
        CGRect cover = hero && !hero.hidden && hero.alpha > 0 ? [hero convertRect:hero.bounds toView:self] : CGRectNull;
        if (palette.style == UIUserInterfaceStyleLight && !CGRectIsNull(cover) && fullBleed(hero)) {
            // The page field dominates below the midpoint of the playlist's symmetric dissolve.
            CGFloat fade = [hero isKindOfClass:objc_lookUpClass("SGRPlaylistHero")]
                ? MIN(cover.size.height, ((SGRPlaylistHero *)hero).dissolveHeight) / 2 : SGRHeaderInfoTitleRise;
            cover.size.height = MAX(0, cover.size.height - fade);
        }
        for (UILabel *line in @[_title, _creator, _length, _about]) {
            BOOL overArt = CGRectContainsPoint(cover, line.center);
            UIColor *ink = line == _title ? (overArt ? UIColor.whiteColor : palette.primary)
                                         : (overArt ? SGRStockSecondary() : palette.secondary);
            SGRThemeStyle(line, ink, nil);
        }
    } else if (_themed) {
        _title.textColor = UIColor.whiteColor;
        _creator.textColor = _length.textColor = _about.textColor = SGRStockPageSecondary();
    }
    if (!_themed && palette) [self sgr_updateHeroStatus];
    _themed = palette != nil;
    [self sgr_styleLogo:palette];
    if (self.artistControls) {
        _trailing.onGlyphColor = palette.accent;
        [_trailing refreshSymbolTint];
        if (_leadingOwn) [_shuffle refreshSymbolTint];
        return;
    }
    UIColor *primary = palette.primary ?: SGRPrimary();
    UIColor *accent = palette.accent ?: SGRAccent();
    if (![_shuffle.glyphColor isEqual:primary] || ![_shuffle.onGlyphColor isEqual:accent]) {
        _shuffle.glyphColor = primary;
        _shuffle.onGlyphColor = accent;
        if (_shuffle.source) [_shuffle feedFrom:_shuffle.source];
    }
}

- (BOOL)sgr_coverBeside { return _beside; }

BOOL SGRCoverBesideEligible(UIView *space) {
    return space.traitCollection.userInterfaceIdiom == UIUserInterfaceIdiomPad &&
        space.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassRegular && SGEnabled(SGRKeyCoverBeside);
}

- (void)dealloc {
    [_clipScroll removeObserver:self forKeyPath:@"contentOffset" context:kClipScrollContext];
    if (_besideDefaultsObserver) [NSNotificationCenter.defaultCenter removeObserver:_besideDefaultsObserver];
    if (_besideTextObserver) [NSNotificationCenter.defaultCenter removeObserver:_besideTextObserver];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    BOOL scaleChanged = _titleImage && previous.displayScale != self.traitCollection.displayScale;
    if (scaleChanged) {
        [_inkAtWidth removeAllObjects];
        [_lines removeAllObjects];
    }
    BOOL textSize = ![previous.preferredContentSizeCategory isEqual:self.traitCollection.preferredContentSizeCategory]
        || previous.legibilityWeight != self.traitCollection.legibilityWeight;
    if (previous.accessibilityContrast != self.traitCollection.accessibilityContrast && !SGRThemeEnabled())
        _creator.textColor = _length.textColor = _about.textColor = SGRStockPageSecondary();
    // The fonts are made at the text size they were made at, beside the cover or stacked: made again at the new one.
    if (textSize) [self sgr_besideTypography:_besideFonts traits:self.traitCollection];
    if (textSize || scaleChanged) {
        [self setNeedsLayout];
        [self.superview setNeedsLayout];
        if (_titleGeometryChanged) _titleGeometryChanged();
    }
    if (_besideRefresh && (textSize || previous.horizontalSizeClass != self.traitCollection.horizontalSizeClass)) _besideRefresh();
}

// The stacked title's: the artist's Large Title (largeTitle) or Title 2, capped with the rest.
- (UIFont *)sgr_stackedTitleFont {
    if (!_largeTitle) return infoFont(SGRInfoTitle);
    UIFont *base = SGCategoryCappedFont(UIFontTextStyleLargeTitle, UIFontWeightBold, UIContentSizeCategoryAccessibilityExtraLarge);
    if (!_title.text.length) return base;
    UIFontDescriptor *serif = [base.fontDescriptor fontDescriptorWithDesign:UIFontDescriptorSystemDesignSerif];
    if (!serif) return base;
    UIFontDescriptor *italic = [serif fontDescriptorWithSymbolicTraits:UIFontDescriptorTraitBold | UIFontDescriptorTraitItalic];
    UIFont *face = [UIFont fontWithDescriptor:italic ?: serif size:base.pointSize] ?: base;
    CGFloat width = [_title.text sizeWithAttributes:@{NSFontAttributeName:face}].width;
    CGFloat target = 5 * face.pointSize;
    if (width <= 0 || width >= target) return face;
    return [face fontWithSize:round(face.pointSize * MIN(1.35, target / width))];
}

- (void)sgr_besideTypography:(BOOL)beside traits:(UITraitCollection *)traits {
    NSArray<UILabel *> *labels = @[_title, _creator, _length, _about];
    BOOL huge = UIContentSizeCategoryIsAccessibilityCategory(traits.preferredContentSizeCategory);
    BOOL changed = NO;
    for (SGRInfoLine i = SGRInfoTitle; i < labels.count; i++) {
        UILabel *label = labels[i];
        UIFont *font;
        NSInteger lines;
        if (beside) {
            UIFont *preferred = [UIFont preferredFontForTextStyle:infoStyle(i) compatibleWithTraitCollection:traits];
            font = [UIFont systemFontOfSize:preferred.pointSize weight:infoWeight(i)];
            lines = 0;
        } else {
            font = i == SGRInfoTitle ? [self sgr_stackedTitleFont] : infoFont(i);
            lines = i == SGRInfoTitle ? (huge ? 3 : 2) : i == SGRInfoAbout ? (huge ? 4 : 2) : (huge ? 2 : 1);
        }
        if ([label.font isEqual:font] && label.numberOfLines == lines) continue;
        label.font = font;
        label.numberOfLines = lines;
        changed = YES;
    }
    _besideFonts = beside;
    // A page hands the same fonts over on every pass beside the cover: measured again only for ones that changed.
    if (changed) [_lines removeAllObjects];
}

- (CGRect)sgr_coverBesideIn:(UIView *)space available:(CGRect)available fitHeight:(BOOL)fitHeight
                 direction:(UIUserInterfaceLayoutDirection)direction
             stackedParent:(UIView *)parent stackedFrame:(CGRect)frame
                      more:(UIView *)more download:(UIView *)download
                   refresh:(dispatch_block_t)refresh {
    _besideRefresh = [refresh copy];
    _coverRTL = direction == UIUserInterfaceLayoutDirectionRightToLeft;
    if (!_besideDefaultsObserver) {
        __weak SGRHeaderInfo *weakSelf = self;
        __block BOOL enabled = SGEnabled(SGRKeyCoverBeside);
        _besideDefaultsObserver = [NSNotificationCenter.defaultCenter
            addObserverForName:NSUserDefaultsDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    SGPrefsChanged();
                    BOOL on = SGEnabled(SGRKeyCoverBeside);
                    if (on == enabled) return;
                    enabled = on;
                    SGRHeaderInfo *info = weakSelf;
                    if (info && info->_besideRefresh) info->_besideRefresh();
                });
            }];
        _besideTextObserver = [NSNotificationCenter.defaultCenter
            addObserverForName:UIContentSizeCategoryDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    SGRHeaderInfo *info = weakSelf;
                    if (info && info->_besideRefresh) info->_besideRefresh();
                });
            }];
    }
    BOOL eligible = SGRCoverBesideEligible(space);
    if (eligible || _besideFonts) [self sgr_besideTypography:eligible traits:space.traitCollection];
    // Fit the whole row, including the existing download/More capsule, before committing either column.
    const CGFloat gap = 28, maximumCover = 320, coverShare = 0.4;
    CGFloat side = MIN(maximumCover, available.size.width * coverShare);
    if (fitHeight) side = MIN(side, available.size.height);
    CGFloat column = available.size.width - side - gap;
    CGFloat extra = ((!more.hidden && more) ? SGRGlassCircleSize : 0) +
                    ((!download.hidden && download) ? SGRGlassCircleSize : 0);
    CGFloat rowWidth = MAX(kPlayWidth, [_play sgr_width]) + 2 * (SGRActionHeight + kRowSpacing);
    if (_download && !_download.hidden) rowWidth += SGRActionHeight + kRowSpacing;
    if (extra) rowWidth += kRowSpacing + extra;
    CGFloat content = [self sgr_contentHeightForTextWidth:MAX(0, column)];
    BOOL beside = eligible && side > 0 && column >= rowWidth &&
        content <= side && side <= available.size.height;
    if (!beside && _besideFonts) [self sgr_besideTypography:NO traits:space.traitCollection];
    _beside = beside;
    if (beside) {
        if (more && more.superview != self) {
            _morePage = more.superview;
            [self addSubview:more];
        }
        if (download && download.superview != self) {
            _downloadPage = download.superview;
            if (more.superview == self) [self insertSubview:download belowSubview:more];
            else [self addSubview:download];
        }
    } else {
        if (_besideDownload.superview == self && _downloadPage) {
            [_downloadPage addSubview:_besideDownload];
            [_downloadPage setNeedsLayout];
        }
        if (_besideMore.superview == self && _morePage) {
            [_morePage addSubview:_besideMore];
            [_morePage setNeedsLayout];
        }
    }
    _besideMore = beside ? more : nil;
    _besideDownload = beside ? download : nil;
    CGRect cover = CGRectZero;
    if (beside) {
        BOOL rtl = _coverRTL;
        self.semanticContentAttribute = rtl ? UISemanticContentAttributeForceRightToLeft : UISemanticContentAttributeForceLeftToRight;
        CGFloat top = CGRectGetMinY(available) + (available.size.height - side) / 2;
        cover = CGRectMake(rtl ? CGRectGetMaxX(available) - side : CGRectGetMinX(available), top, side, side);
        CGRect text = CGRectMake(rtl ? CGRectGetMinX(available) : CGRectGetMaxX(cover) + gap, top, column, side);
        if (self.superview != space) [space addSubview:self];
        if (!CGRectEqualToRect(self.frame, text)) self.frame = text;
        NSMutableArray *order = [NSMutableArray array];
        for (UIView *view in @[_title, _creator, _length, _shuffle, _play, _trailing]) {
            if (!view.hidden) [order addObject:view];
        }
        if (_download && !_download.hidden) [order addObject:_download];
        if (download && !download.hidden) [order addObject:download];
        if (more && !more.hidden) [order addObject:more];
        if (!_about.hidden) [order addObject:_about];
        self.accessibilityElements = order;
    } else {
        self.semanticContentAttribute = UISemanticContentAttributeUnspecified;
        if (self.superview != parent) [parent addSubview:self];
        if (!CGRectEqualToRect(self.frame, frame)) self.frame = frame;
        self.accessibilityElements = nil;
    }
    [self setNeedsLayout];
    return cover;
}

// Touches only for the buttons and, where there is one, the creator line: the rest of the text lets a
// pull or a tap through to the page under it.
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    if (_titleTarget && hit == _titleTarget && self.layer.mask && self.layer.mask == _barClip &&
        point.y < CGRectGetMinY(_barClip.frame)) return nil;
    // The creator label is the width of the view, so the label itself answers a touch well away from the
    // name; both it and the view answer only where the name is drawn.
    if (hit == self || hit == _creator) return [self sgr_creatorHit:point];
    return hit;
}

// The picture often arrives from the network with the page already on screen. There the picture and the
// title cross over, and the block makes room for the picture in one move rather than in a frame, the picture
// growing out of the title's place; out of a window it all happens at once.
- (void)showTitleImage:(UIImage *)image {
    [self showTitleImage:image trimRect:CGRectMake(0,0,1,1) adjustments:(SGArtistLogoAdjustments){NO,1,0,SGArtistLogoTintOriginal}];
}

- (NSString *)titleText { return _title.text; }
- (UIView *)titleView { return _showingLogo ? _logoPixels : _title; }
- (UIImageView *)titleImageView { return _logoPixels; }

- (CGFloat)titleBottomIn:(UIView *)view {
    UIView *shown = _showingLogo ? _logo : _title;
    return CGRectIsEmpty(shown.frame) ? NAN : CGRectGetMaxY([self convertRect:shown.frame toView:view]);
}

- (CGFloat)titleImageMostScale {
    return _leading || _titleImageMaxHeight < kLogoMaxHeight ? 1 : kLogoMostScale;
}

- (LogoLayout)sgr_logoLayoutAt:(CGFloat)text {
    return logoLayout(_titleImage.size, _ink, _adjustments, text, _titleImageMaxHeight, MIN(_titleImageScale, self.titleImageMostScale));
}

- (void)sgr_logoSizeChanged {
    [_lines removeAllObjects];
    [_inkAtWidth removeAllObjects];
    [self setNeedsLayout];
    [self.superview setNeedsLayout];
    if (_titleImageScaled) _titleImageScaled();
    if (_titleGeometryChanged) _titleGeometryChanged();
}

- (void)setTitleImageMaxHeight:(CGFloat)height {
    if (height == _titleImageMaxHeight) return;
    _titleImageMaxHeight = height;
    [self sgr_logoSizeChanged];
}

- (void)setTitleImageScale:(CGFloat)scale {
    if (scale == _titleImageScale) return;
    _titleImageScale = scale;
    [self sgr_logoSizeChanged];
}

- (void)setTitleImagePlace:(CGFloat)place {
    if (place == _titleImagePlace) return;
    _titleImagePlace = place;
    [self setNeedsLayout];
}

- (void)setChooseLogo:(dispatch_block_t)choose {
    _chooseLogo = [choose copy];
    [self sgr_updateTitleTarget];
    [self sgr_logoActions];
}

- (void)setTitleMenu:(UIMenu *(^)(void))menu {
    _titleMenu = [menu copy];
    [self sgr_updateTitleTarget];
}

- (void)sgr_updateTitleTarget {
    if (!_titleTarget && (_chooseLogo || _titleMenu)) {
        _titleTarget = [UIView new];
        _titleTarget.isAccessibilityElement = NO;
        UILongPressGestureRecognizer *hold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(sgr_logoHold:)];
        hold.delegate = self;
        hold.cancelsTouchesInView = NO;
        [_titleTarget addGestureRecognizer:hold];
        [self addSubview:_titleTarget];
    }
    _titleTarget.hidden = !_chooseLogo && !_titleMenu;
    _titleTarget.gestureRecognizers.firstObject.enabled = _chooseLogo && !_titleMenu;
    if (_titleMenu && !_logoMenu) {
        _logoMenu = [[UIContextMenuInteraction alloc] initWithDelegate:self];
        [_titleTarget addInteraction:_logoMenu];
    } else if (!_titleMenu && _logoMenu) {
        [_titleTarget removeInteraction:_logoMenu];
        _logoMenu = nil;
    }
    [self setNeedsLayout];
}

- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)interaction configurationForMenuAtLocation:(CGPoint)location {
    UIMenu *menu = _titleMenu ? _titleMenu() : nil;
    if (!menu) return nil;
    return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil actionProvider:^UIMenu *(NSArray<UIMenuElement *> *suggested) { return menu; }];
}

- (UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)interaction previewForHighlightingMenuWithConfiguration:(UIContextMenuConfiguration *)configuration {
    UIPreviewParameters *parameters = [UIPreviewParameters new];
    parameters.backgroundColor = UIColor.clearColor;
    return [[UITargetedPreview alloc] initWithView:_showingLogo ? _logo : _title parameters:parameters];
}

- (void)sgr_logoHold:(UILongPressGestureRecognizer *)hold {
    if (hold.state == UIGestureRecognizerStateBegan && _chooseLogo) _chooseLogo();
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)hold shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return hold.view == _titleTarget && [other.view isKindOfClass:UIScrollView.class] &&
        other == ((UIScrollView *)other.view).panGestureRecognizer;
}

- (BOOL)sgr_chooseLogo:(UIAccessibilityCustomAction *)action {
    if (!_chooseLogo) return NO;
    _chooseLogo();
    return YES;
}

- (void)sgr_logoActions {
    if (_chooseLogo) _title.isAccessibilityElement = !_showingLogo;
    NSArray *actions = _chooseLogo ? @[[[UIAccessibilityCustomAction alloc] initWithName:SGL(@"settings.artist.logo.choose", @"Choose Logo")
        target:self selector:@selector(sgr_chooseLogo:)]] : nil;
    _title.accessibilityCustomActions = _showingLogo ? nil : actions;
    _logo.accessibilityCustomActions = _showingLogo ? actions : nil;
}

- (BOOL)sgr_logoAt:(CGFloat)text {
    if (!_titleImage || text <= 0) return NO;
    NSNumber *cached = _inkAtWidth[@(text)];
    if (cached) return cached.boolValue;
    BOOL ink = visibleInk(_titleImage, [self sgr_logoLayoutAt:text], self.traitCollection.displayScale ?: 1);
    if (_inkAtWidth.count >= kMeasuredWidths) [_inkAtWidth removeAllObjects];
    _inkAtWidth[@(text)] = @(ink);
    return ink;
}

- (void)showTitleImage:(UIImage *)image trimRect:(CGRect)rect adjustments:(SGArtistLogoAdjustments)a {
    if (_titleImage == image && (!image || (CGRectEqualToRect(rect, _ink) && a.trim == _adjustments.trim &&
        a.scale == _adjustments.scale && a.offsetY == _adjustments.offsetY && a.tint == _adjustments.tint))) return;
    if (!_logo) {
        _logo = [UIView new];
        _logo.clipsToBounds = YES;
        _logo.userInteractionEnabled = NO;
        _logoPixels = [UIImageView new];
        _logoPixels.tintAdjustmentMode = UIViewTintAdjustmentModeNormal;
        [_logo addSubview:_logoPixels];
        _logo.accessibilityTraits = UIAccessibilityTraitHeader;
        _logo.alpha = 0;
        _logo.hidden = YES;
        _inkAtWidth = [NSMutableDictionary dictionary];
        [self addSubview:_logo];
    }
    if (_titleImage != image) _whiteCutout = nil;
    _titleImage = image;
    _ink = rect;
    _adjustments = a;
    [_lines removeAllObjects];
    [_inkAtWidth removeAllObjects];
    if (image) {
        if (!_logoPixels.image) [UIView performWithoutAnimation:^{ self->_logo.frame = self->_title.frame; }];
        [self sgr_styleLogo:SGRThemeForPage(@"detail")];
    } else if (!_showingLogo) _logoPixels.image = nil;
    [self setNeedsLayout];
    if (_titleGeometryChanged) _titleGeometryChanged();
    [self sgr_presentLogo:[self sgr_logoAt:[self sgr_textWidth:self.bounds.size.width]] animated:YES];
}

- (void)sgr_presentLogo:(BOOL)show animated:(BOOL)animated {
    if (_showingLogo == show) return;
    _showingLogo = show;
    _title.accessibilityElementsHidden = show;
    _title.isAccessibilityElement = !show;
    _logo.isAccessibilityElement = show;
    _logo.accessibilityElementsHidden = !show;
    _logo.accessibilityLabel = _title.text;
    [self sgr_logoActions];
    if (show) _logo.hidden = NO;
    void (^fade)(void) = ^{
        self->_logo.alpha = show ? 1 - self->_collapsed : 0;
        self->_title.alpha = show ? 0 : 1 - self->_collapsed;
    };
    void (^faded)(BOOL) = ^(BOOL finished) {
        if (self->_showingLogo) return;
        if (!self->_titleImage) self->_logoPixels.image = nil;
        self->_logo.hidden = YES;
        if (self->_titleImagePlaced) self->_titleImagePlaced(self->_logo, self->_logoPixels);
    };
    if (!self.window || !UIView.areAnimationsEnabled || !animated) {
        fade();
        faded(YES);
        return;
    }
    SGRAnimate(SGRMotionFade, fade, faded);
    SGRAnimateLayout(self, ^{ [self layoutIfNeeded]; }, nil);
}

// The space under a line: a picture needs more room under it than a line of text does.
- (CGFloat)sgr_gapAfter:(UILabel *)label text:(CGFloat)text {
    if (label == _title && [self sgr_logoAt:text]) return 8;
    return label == _creator ? 4 : 2;
}

// The lines at the text width `text`, in SGRInfoLine order, then the creator's picture: measured once for the width, so
// a pass that changes none of what they are measured from (a scroll collapsing the header) measures no text. A hidden
// line is CGSizeZero. The title's line is the picture's fitted size where there is a picture; the creator's name is
// measured at the width its faces or picture leave it; the picture is as high and wide as the name is across all of
// `text`, zero without one.
- (NSArray<NSValue *> *)sgr_linesAt:(CGFloat)text {
    NSNumber *key = @(text);
    NSArray<NSValue *> *lines = _lines[key];
    if (lines) return lines;
    CGFloat picture = _picture.image && !_creator.hidden ? ceil(MIN(_creator.font.lineHeight, [_creator sizeThatFits:CGSizeMake(text, CGFLOAT_MAX)].height)) : 0;
    CGFloat lead = _faceImages.count ? [self sgr_facesWidth] : picture;
    NSMutableArray<NSValue *> *measured = [NSMutableArray array];
    for (UILabel *label in @[_title, _creator, _length, _about]) {
        CGSize size = CGSizeZero;
        if (label.hidden) {
        } else if (label == _title && [self sgr_logoAt:text]) {
            size = [self sgr_logoLayoutAt:text].slot;
        } else {
            CGFloat reserved = _creator.numberOfLines == 2 ? MAX(lead, ceil(_creator.font.lineHeight)) : lead;
            CGFloat across = label == _creator && reserved ? MAX(0, text - reserved - kPictureGap) : text;
            size = [label sizeThatFits:CGSizeMake(across, CGFLOAT_MAX)];
        }
        [measured addObject:[NSValue valueWithCGSize:size]];
    }
    [measured addObject:[NSValue valueWithCGSize:CGSizeMake(picture, picture)]];
    if (_lines.count >= kMeasuredWidths) [_lines removeAllObjects];
    _lines[key] = measured;
    return measured;
}

// How wide what stands before the creator's name is: the faces, or the picture; 0 with neither.
- (CGFloat)sgr_creatorLeadAt:(CGFloat)text {
    if (_faceImages.count) return [self sgr_facesWidth];
    return [self sgr_linesAt:text][SGRInfoAbout + 1].CGSizeValue.width;
}

- (CGSize)sgr_sizeOf:(UILabel *)label width:(CGFloat)text {
    SGRInfoLine line = label == _title ? SGRInfoTitle : label == _creator ? SGRInfoCreator : label == _length ? SGRInfoLength : SGRInfoAbout;
    return [self sgr_linesAt:text][line].CGSizeValue;
}

- (BOOL)showTitle:(NSString *)title creator:(NSString *)creator length:(NSString *)length about:(NSString *)about {
    BOOL changed = NO;
    changed |= setText(_title, title);
    if (changed && _largeTitle && !_besideFonts) _title.font = [self sgr_stackedTitleFont];
    changed |= setText(_creator, creator);
    changed |= setText(_length, length);
    if (changed) {
        [_lines removeAllObjects];
        [self setNeedsLayout];
    }
    return [self showAbout:about] || changed;
}

- (BOOL)showAbout:(NSString *)about {
    if (!setText(_about, about)) return NO;
    [_lines removeAllObjects];
    [self setNeedsLayout];
    return YES;
}

// The creator line, tappable. The label is as wide as the view and centered, so the target is narrowed to
// the text itself -- a tap either side of a short name belongs to the page under it, which a pull down
// starts on. Spotify's own control stays concealed where it is and only fires.
- (void)showCreatorLink:(UIView *)control {
    _creatorLink = control;
    BOOL live = control != nil;
    if (_creator.userInteractionEnabled == live) return;
    _creator.userInteractionEnabled = live;
    _creator.accessibilityTraits = live ? UIAccessibilityTraitButton : UIAccessibilityTraitStaticText;
    if (!live || _creator.gestureRecognizers.count) return;
    [_creator addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(sgr_creatorTapped)]];
}

- (void)sgr_creatorTapped {
    SGRActivate(_creatorLink);
}

- (void)showCreatorPicture:(UIImageView *)source {
    if (source != _pictureSource) {
        _pictureSource = source;
        __weak SGRHeaderInfo *weakSelf = self;
        if (source) SGRObserveImage(source, ^(UIImageView *view) {
            SGRHeaderInfo *info = weakSelf;
            if (info && view == info->_pictureSource) [info sgr_takePicture:view.image];
        });
    }
    [self sgr_takePicture:source.image];
}

// The picture fades in where it lands with the page on screen; the name makes room for it in the same move.
- (void)sgr_takePicture:(UIImage *)image {
    if (image == _picture.image) return;
    BOOL appears = image && !_picture.image;
    // The name is measured at the width the picture leaves it.
    if (!image != !_picture.image) [_lines removeAllObjects];
    _picture.image = image;
    _picture.hidden = image == nil;
    [self setNeedsLayout];
    if (!appears || !self.window) return;
    _picture.alpha = 0;
    SGRAnimate(SGRMotionFade, ^{ self->_picture.alpha = 1; }, nil);
    SGRAnimateLayout(self, ^{ [self layoutIfNeeded]; }, nil);
}

- (void)showCreatorFaces:(NSArray<UIImageView *> *)sources from:(UIView *)parent {
    NSString *name = _creator.text ?: @"";
    if (parent != _faceParent || ![name isEqualToString:_faceName]) {
        // Another album's line, or the header reused for one: what was drawn is not its faces.
        _faceParent = parent;
        _faceName = name;
        [self sgr_setFaces:@[]];
    }
    if (![_faceSources.allObjects isEqualToArray:sources ?: @[]]) {
        _faceSources = [NSPointerArray weakObjectsPointerArray];
        __weak SGRHeaderInfo *weakSelf = self;
        for (UIImageView *source in sources) {
            [_faceSources addPointer:(__bridge void *)source];
            SGRObserveImage(source, ^(UIImageView *view) { [weakSelf sgr_faceChanged:view]; });
        }
    }
    [self sgr_updateFaces];
}

// A picture set on one of the faces' image views, Spotify's: the faces are drawn again once for all that land together.
- (void)sgr_faceChanged:(UIImageView *)view {
    if (_facesPending || ![_faceSources.allObjects containsObject:view]) return;
    _facesPending = YES;
    __weak SGRHeaderInfo *weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        SGRHeaderInfo *info = weakSelf;
        if (!info) return;
        info->_facesPending = NO;
        [info sgr_updateFaces];
    });
}

- (void)sgr_updateFaces {
    // Shown as they are now, not as they were at the header's pass: a picture can land in a view hidden since.
    UIView *parent = _faceParent;
    NSMutableArray<UIImage *> *images = [NSMutableArray array];
    NSUInteger shown = 0;
    for (UIImageView *source in _faceSources.allObjects) {
        if (!parent || !shownIn(source, parent)) continue;
        shown++;
        if (source.image && images.count < kMaxFaces) [images addObject:source.image];
    }
    // Spotify empties its image views before it fills them again: the faces drawn stay while shown ones wait for theirs.
    if (!images.count && shown) return;
    [self sgr_setFaces:images];
}

// The faces fade in where they land with the page on screen, the name making room for them in the same move.
- (void)sgr_setFaces:(NSArray<UIImage *> *)images {
    if ([_faceImages ?: @[] isEqualToArray:images]) return;
    BOOL appears = images.count && !_faceImages.count;
    // The name is measured at the width the faces leave it.
    if (images.count != _faceImages.count) [_lines removeAllObjects];
    _faceImages = images.count ? images : nil;
    if (!_faces && images.count) {
        _faces = [UIView new];
        _faces.userInteractionEnabled = NO;
        _faces.accessibilityElementsHidden = YES;
        [self addSubview:_faces];
    }
    while (_faces.subviews.count < images.count) {
        UIImageView *face = [UIImageView new];
        face.contentMode = UIViewContentModeScaleAspectFill;
        face.clipsToBounds = YES;
        [_faces addSubview:face];
    }
    [_faces.subviews enumerateObjectsUsingBlock:^(UIView *view, NSUInteger i, BOOL *stop) {
        UIImageView *face = (UIImageView *)view;
        face.image = i < images.count ? images[i] : nil;
        face.hidden = face.image == nil;
    }];
    _faces.hidden = !images.count;
    [self setNeedsLayout];
    if (!appears || !self.window) return;
    _faces.alpha = 0;
    SGRAnimate(SGRMotionFade, ^{ self->_faces.alpha = 1; }, nil);
    SGRAnimateLayout(self, ^{ [self layoutIfNeeded]; }, nil);
}

// The circles a line's height and a point across, at most kMaxFaceSide.
- (CGFloat)sgr_faceSide {
    return MIN(ceil(_creator.font.lineHeight) + 1, kMaxFaceSide);
}

- (CGFloat)sgr_facesWidth {
    CGFloat side = [self sgr_faceSide];
    return side + (_faceImages.count - 1) * round(side * kFaceStep);
}

// The faces in `frame`, the leading one at the leading edge; each next one has the ring around the one before cut out.
- (void)sgr_placeFaces:(CGRect)frame rtl:(BOOL)rtl {
    _faces.frame = frame;
    CGFloat side = frame.size.height, step = round(side * kFaceStep);
    NSUInteger count = _faceImages.count;
    for (NSUInteger i = 0; i < count; i++) {
        UIImageView *face = _faces.subviews[i];
        CGFloat x = rtl ? frame.size.width - side - i * step : i * step;
        face.frame = CGRectMake(x, 0, side, side);
    }
    // The circles and their cut rings follow from these alone (kFaceRing is fixed): made again only when one changes.
    if (side == _placedSide && step == _placedStep && rtl == _placedRTL && count == _placedCount) return;
    _placedSide = side;
    _placedStep = step;
    _placedRTL = rtl;
    _placedCount = count;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (NSUInteger i = 0; i < count; i++) {
        UIImageView *face = _faces.subviews[i];
        face.layer.cornerRadius = side / 2;
        if (i == 0) {
            face.layer.mask = nil;
            continue;
        }
        // The one before, its centre in this one's bounds, rtl to the right of it.
        CGPoint before = CGPointMake(side / 2 + (rtl ? step : -step), side / 2);
        UIBezierPath *cut = [UIBezierPath bezierPathWithRect:CGRectMake(0, 0, side, side)];
        CGFloat ring = side / 2 + kFaceRing;
        [cut appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(before.x - ring, before.y - ring, 2 * ring, 2 * ring)]];
        CAShapeLayer *mask = [face.layer.mask isKindOfClass:CAShapeLayer.class] ? (CAShapeLayer *)face.layer.mask : nil;
        if (!mask) {
            mask = [CAShapeLayer layer];
            mask.fillRule = kCAFillRuleEvenOdd;
            face.layer.mask = mask;
        }
        mask.frame = CGRectMake(0, 0, side, side);
        mask.path = cut.CGPath;
    }
    [CATransaction commit];
}

// The creator line takes a touch only where its text and its picture are; everything else of the view is the
// page's. The label is laid out at the text's own width (-layoutSubviews).
- (UIView *)sgr_creatorHit:(CGPoint)point {
    if (!_creator.userInteractionEnabled || _creator.hidden) return nil;
    CGRect line = _picture.hidden ? _creator.frame : CGRectUnion(_creator.frame, _picture.frame);
    if (_faces && !_faces.hidden) line = CGRectUnion(line, _faces.frame);
    return CGRectContainsPoint(CGRectInset(line, -8, -6), point) ? _creator : nil;
}

- (void)setShowActions:(BOOL)showActions {
    if (_showActions == showActions) return;
    _showActions = showActions;
    [_shuffle feedFrom:nil];
    [_trailing feedFrom:nil];
    _play.wordOnly = showActions;
    _shuffle.fallbackGlyph = [UIImage systemImageNamed:showActions ? @"gearshape" : @"shuffle"];
    [self setNeedsLayout];
}

- (void)showLeadingSymbol:(NSString *)symbol label:(NSString *)label action:(dispatch_block_t)action {
    BOOL own = action != nil;
    [_shuffle showSymbol:symbol label:label action:action];
    if (own == _leadingOwn) return;
    _leadingOwn = own;
    if (_shuffle.hidden == own) _shuffle.hidden = !own;
    [self setNeedsLayout];
}

- (void)setArtistControls:(BOOL)artistControls {
    _artistControls = artistControls;
    _shuffle.muted = _trailing.muted = artistControls;
    _play.systemGlyph = artistControls;
}

- (void)showShuffle:(UIView *)shuffle play:(UIView *)play trailing:(UIView *)trailing
   trailingFallback:(UIImage *)trailingFallback playColor:(UIColor *)playColor {
    [self sgr_showShuffle:shuffle play:play trailing:trailing trailingFallback:trailingFallback download:nil centered:NO playColor:playColor];
}

- (void)showShuffle:(UIView *)shuffle play:(UIView *)play add:(UIView *)add
           download:(UIControl *)download playColor:(UIColor *)playColor {
    [self sgr_showShuffle:shuffle play:play trailing:add trailingFallback:[UIImage systemImageNamed:@"plus"]
                 download:download.enabled || !add ? download : nil centered:YES playColor:playColor];
}

- (void)setFillsRow:(BOOL)fillsRow {
    if (_fillsRow == fillsRow) return;
    _fillsRow = fillsRow;
    [self setNeedsLayout];
}

- (void)sgr_showShuffle:(UIView *)shuffle play:(UIView *)play trailing:(UIView *)trailing
       trailingFallback:(UIImage *)trailingFallback download:(UIControl *)download centered:(BOOL)centered playColor:(UIColor *)playColor {
    BOOL changed = _centerActions != centered;
    _centerActions = centered;
    if (download && !_download) {
        _download = [SGRMirrorButton new];
        _download.hidden = YES;
        _download.accessibilityIdentifier = @"Retrine.Header.Download";
        _download.fallbackGlyph = [UIImage systemImageNamed:@"arrow.down"];
        [_download setFlat:SGFlag(SGRKeyFlatHeaderButtons, NO)];
        [self addSubview:_download];
    }
    if (download || _download.source) [_download feedFrom:download];
    _trailing.fallbackGlyph = trailingFallback;
    if (_trailing.readState != self.trailingState) {
        _trailing.readState = self.trailingState;
        _trailing.stateOffSymbol = self.trailingOffSymbol;
        _trailing.stateOnSymbol = self.trailingOnSymbol;
    }
    if (_leadingOwn) shuffle = nil;
    else if (shuffle) [_shuffle feedFrom:shuffle];
    if (play) {
        if (playColor && playInPageColour()) _play.contentColor = playColor;
        // The accent as it is now: Automatic moves it with the page.
        if (_play.cutOut) [self sgr_fillPlay];
        [_play feedFrom:play];
    }
    // Another of Spotify's buttons in the trailing place (save becoming download once the playlist is saved) is
    // a crossfade, a change of what the button is rather than a move.
    if (trailing && _trailing.source && trailing != _trailing.source && !_trailing.hidden && self.window) {
        [UIView transitionWithView:_trailing duration:SGRCrossfade options:UIViewAnimationOptionTransitionCrossDissolve
                        animations:^{ [self->_trailing feedFrom:trailing]; } completion:nil];
    }
    else if (trailing) [_trailing feedFrom:trailing];

    BOOL seen = centered && self.window && !_play.hidden && !CGRectIsEmpty(_play.frame);
    NSArray<UIView *> *buttons = _download ? @[_shuffle, _play, _trailing, _download] : @[_shuffle, _play, _trailing];
    NSArray<NSNumber *> *shown = @[@(_leadingOwn || shuffle != nil), @(play != nil), @(trailing != nil), @(download != nil)];
    for (NSUInteger i = 0; i < buttons.count; i++) {
        UIView *button = buttons[i];
        BOOL hide = !shown[i].boolValue;
        if (button.hidden == hide) continue;
        if (seen && !changed) [UIView performWithoutAnimation:^{ [self layoutIfNeeded]; }];
        button.hidden = hide;
        changed = YES;
        if (hide) button.frame = CGRectZero;
        else if (seen) {
            button.alpha = 0;
            SGRAnimate(SGRMotionFade, ^{ button.alpha = 1; }, nil);
        }
    }
    if (!changed) return;
    [self setNeedsLayout];
    if (seen) SGRAnimateLayout(self, ^{ [self layoutIfNeeded]; }, nil);
}

- (void)trailingStateChanged {
    if (_trailing.source) [_trailing feedFrom:_trailing.source];
}

- (void)setLargeTitle:(BOOL)largeTitle {
    if (_largeTitle == largeTitle) return;
    _largeTitle = largeTitle;
    _title.font = [self sgr_stackedTitleFont];
    [_lines removeAllObjects];
    [self setNeedsLayout];
}

- (void)setRoundPlay:(BOOL)roundPlay {
    if (_roundPlay == roundPlay) return;
    _roundPlay = roundPlay;
    _play.cutOut = roundPlay && cutOutPlay();
    [self sgr_fillPlay];
    [self setNeedsLayout];
}

// Play's fill: white, or the accent for a cut-out Play while SGRKeyAccentPlay is on.
- (void)sgr_fillPlay {
    _play.fillColor = _play.cutOut && accentPlay() ? SGRAccent() : UIColor.whiteColor;
}

- (CGFloat)sgr_rowHeight {
    return _roundPlay ? kRoundRow : SGRActionHeight;
}

- (void)sgr_updateHeroStatus {
    if (!SGRThemeHeaderCoverageChanged || !self.window) return;
    BOOL covered = SGRHeroCoversStatusBar(_clipHero);
    if (_coversStatusBar == covered) return;
    _coversStatusBar = covered;
    SGRThemeHeaderCoverageChanged(_clipPage);
}

- (void)clipUnderTopBarFollowing:(UIScrollView *)scroll onPage:(UIView *)page hero:(UIView *)hero {
    if (_clipHero != hero) {
        Class stretch = objc_lookUpClass("SGRStretchHero");
        SGRStretchHero *old = [_clipHero isKindOfClass:stretch] ? (id)_clipHero : nil;
        if (old.statusInfo == self) old.statusInfo = nil;
        _clipHero = hero;
        if ([hero isKindOfClass:stretch]) ((SGRStretchHero *)hero).statusInfo = self;
    }
    if (_clipPage != page) _coversStatusBar = NO;
    _clipPage = page;
    if (scroll != _clipScroll) {
        [_clipScroll removeObserver:self forKeyPath:@"contentOffset" context:kClipScrollContext];
        _clipScroll = scroll;
        [scroll addObserver:self forKeyPath:@"contentOffset" options:0 context:kClipScrollContext];
    }
    _clipsUnderBar = scroll != nil;
    [self clipUnderTopBar];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context != kClipScrollContext) {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
        return;
    }
    [self clipUnderTopBar];
}

- (void)fadeUnderBarOf:(UIView *)page {
    static const CGFloat kBarMiddle = 36, kSpan = 24;
    for (UIView *sub in self.subviews) {
        if (sub == (_showingLogo ? _title : _logo) || !CGRectIntersectsRect(sub.frame, self.bounds)) continue;
        CGFloat top = CGRectGetMinY([self convertRect:sub.frame toView:page]);
        CGFloat alpha = page ? MAX(0, MIN(1, (top - kBarMiddle) / kSpan)) : 1;
        if (sub == _title || sub == _logo) alpha = MIN(alpha, 1 - _collapsed);
        if (fabs(sub.alpha - alpha) > 0.01) sub.alpha = alpha;
    }
}

- (void)clipUnderTopBar {
    [self sgr_updateHeroStatus];
    CALayer *mask = self.layer.mask;
    if (mask && mask != _barClip) return;
    UIWindow *window = self.window;
    UILabel *compact = _compactTitle;
    // UIKit notifies contentOffset during push teardown, before window geometry is usable again.
    if (compact && _clipsUnderBar && !window) return;
    CGFloat bottom = compact ? [compact convertPoint:CGPointMake(0, CGRectGetMaxY(compact.bounds)) toView:nil].y
                             : window.safeAreaInsets.top + kTopBar;
    CGFloat line = [self convertPoint:CGPointMake(0, bottom) fromView:nil].y;
    BOOL active = window && _clipsUnderBar && _laidOut;
    CGFloat scrolled = _clipScroll.contentOffset.y + _clipScroll.adjustedContentInset.top - _reservedTopInset;
    // A two-line playlist title can start between the corner buttons before any scroll.
    if (_leading && scrolled <= 0) active = NO;
    CGFloat remaining = _contentTop - line;
    BOOL enabled = !compact || SGEnabled(SGRKeyPageTitleWhenScrolled);
    BOOL under = active && (enabled ? -remaining >= kUnderBar : remaining < kBarFade);
    CGFloat collapsed = 0;
    if (active && enabled) {
        // A short header has less than a bar's height to travel before its title reaches the clip.
        CGFloat span = compact ? MIN(kTopBar, remaining + scrolled) : kTopBar;
        if (!compact || scrolled > 0) collapsed = SGRBarTitleAlpha(remaining, span);
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (_collapsed != collapsed || (compact && compact.alpha != collapsed)) {
        _collapsed = collapsed;
        [UIView performWithoutAnimation:^{
            self->_title.alpha = self->_showingLogo ? 0 : 1 - collapsed;
            self->_logo.alpha = self->_showingLogo ? 1 - collapsed : 0;
            compact.alpha = collapsed;
            compact.accessibilityElementsHidden = collapsed == 0;
            compact.isAccessibilityElement = collapsed > 0;
            self->_titleTarget.userInteractionEnabled = collapsed < 1;
        }];
    }
    SGRSetPinnedTitleProgress(_clipPage, collapsed);
    if (_leading) [self fadeUnderBarOf:active ? _clipPage : nil];
    if (!under) {
        if (mask) self.layer.mask = nil;
    } else {
        if (!_barClip) {
            _barClip = [CAGradientLayer layer];
            _barClip.colors = @[(id)UIColor.clearColor.CGColor, (id)UIColor.blackColor.CGColor];
        }
        // Sized and graded once per header size: as tall as the header, and at least the fade, so it covers all of
        // the header under any line in it and the fade keeps its length. A scroll only moves its top edge to the line.
        CGSize size = self.bounds.size;
        CGRect bounds = CGRectMake(0, 0, size.width, MAX(kBarFade, size.height));
        if (!CGRectEqualToRect(_barClip.bounds, bounds)) {
            _barClip.bounds = bounds;
            _barClip.locations = @[@0, @(kBarFade / bounds.size.height)];
        }
        CGPoint position = CGPointMake(CGRectGetMidX(bounds), line + CGRectGetMidY(bounds));
        if (!CGPointEqualToPoint(_barClip.position, position)) _barClip.position = position;
        if (!mask) self.layer.mask = _barClip;
    }
    [CATransaction commit];
    if (_barCutMoved) _barCutMoved();
}

- (BOOL)barCutsAway:(CGRect)rect {
    return _barClip && self.layer.mask == _barClip && CGRectGetMaxY(rect) <= CGRectGetMinY(_barClip.frame);
}

- (CGFloat)sgr_textAboveRow:(CGFloat)text {
    CGFloat height = 0;
    UILabel *previous = nil;
    for (UILabel *label in @[_title, _creator, _length]) {
        if (label.hidden) continue;
        if (previous) height += [self sgr_gapAfter:previous text:text];
        height += ceil([self sgr_sizeOf:label width:text].height);
        previous = label;
    }
    if (previous) height += kRowAbove;
    return height;
}

- (CGFloat)sgr_heightFromRow:(CGFloat)text {
    return [self sgr_rowHeight] + (_about.hidden ? 0 : kAboutAbove + ceil([self sgr_sizeOf:_about width:text].height));
}

- (CGFloat)sgr_contentHeightForTextWidth:(CGFloat)text {
    return [self sgr_textAboveRow:text] + [self sgr_heightFromRow:text];
}

- (void)setLeading:(BOOL)leading {
    if (_leading == leading) return;
    _leading = leading;
    if (_titleImage && _titleImageScale > 1) [self sgr_logoSizeChanged];
    if (!leading) [self fadeUnderBarOf:nil];
    [self setNeedsLayout];
}

- (CGFloat)sgr_textWidth:(CGFloat)width {
    if (_beside || _leading) return MAX(0, width);
    CGFloat leading = CGRectIsEmpty(_leadingArt) ? 0 : _leadingArt.size.width + kRowSpacing;
    return MAX(0, SGRHeaderTextWidth(width) - leading);
}

- (CGRect)sgr_styleCover:(SGRPageStyle)style top:(CGFloat)top {
    _leadingArt = CGRectZero;
    if (!style || _beside || _leading) return CGRectZero;
    CGSize size = self.bounds.size;
    CGFloat width = SGRHeaderTextWidth(size.width);
    CGFloat bottom = size.height - SGRHeaderInfoBottom - [self sgr_heightFromRow:width] - kRowAbove;
    if (style == SGRPageRound) {
        bottom -= [self sgr_textAboveRow:width];
        CGFloat side = MAX(0, MIN(width * 0.75, bottom - top));
        return CGRectMake((size.width - side) / 2, bottom - side, side, side);
    }
    CGFloat available = MAX(0, bottom - top);
    CGFloat side = MIN(width * 0.42, available);
    CGFloat inset = insetOf(size.width);
    _leadingArt = CGRectMake(_coverRTL ? size.width - inset - side : inset, top + (available - side) / 2, side, side);
    return _leadingArt;
}

- (SGRHeaderPlacement)stackedPlacementForSize:(CGSize)size pinnedTop:(CGFloat)pinnedTop {
    CGFloat text = SGRHeaderTextWidth(size.width);
    CGFloat above = [self sgr_textAboveRow:text];
    CGFloat play = round(size.height - SGRHeaderInfoBottom - [self sgr_heightFromRow:text]);
    CGFloat top = play - above;
    // A native card can leave less than the usual gap after the metadata. Keep one grid unit before moving the title.
    CGFloat pin = round(pinnedTop);
    if (pinnedTop > 0 && pin <= top + (above ? kRowAbove - SGRGrid : 0)) {
        top = pin;
        play = MIN(play, pin + above);
    }
    return (SGRHeaderPlacement){top, play};
}

- (CGFloat)contentHeightForWidth:(CGFloat)width {
    return [self sgr_contentHeightForTextWidth:[self sgr_textWidth:width]];
}

- (CGFloat)stackedContentHeightForWidth:(CGFloat)width {
    return [self sgr_contentHeightForTextWidth:SGRHeaderTextWidth(width)];
}

- (CGFloat)titleHeightForWidth:(CGFloat)width {
    return ceil([self sgr_sizeOf:_title width:[self sgr_textWidth:width]].height);
}

// The first placement, from the zero frame the info is made with, and the first layout of what is in it join no
// animation running around them: a page laid out inside one as it opens would slide the row in from the corner.
- (void)setFrame:(CGRect)frame {
    if (!CGRectIsEmpty(self.frame) || CGRectIsEmpty(frame)) {
        [super setFrame:frame];
        return;
    }
    [UIView performWithoutAnimation:^{ [super setFrame:frame]; }];
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (self.window && _compactTitle && _clipsUnderBar) [self clipUnderTopBar];
    else if (self.window) [self sgr_updateHeroStatus];
    else _coversStatusBar = NO;
    if (SGRThemeEnabled() || _themed) [self sgr_refreshTheme];
    UIView *page = _compactTitle.superview;
    if (page && ![self isDescendantOfView:page]) SGRDetachCompactTitle(page, self);
    if (_titleOwnerMoved) _titleOwnerMoved();
}
- (void)didMoveToSuperview {
    [super didMoveToSuperview];
    if (_titleOwnerMoved) _titleOwnerMoved();
}
- (void)layoutSubviews {
    [super layoutSubviews];
    if (_laidOut) {
        [self sgr_layout];
        return;
    }
    // Any pass before it, at the zero size, is outside any animation as well: what it places would start from there.
    _laidOut = !CGRectIsEmpty(self.bounds);
    // The buttons are laid out here too, from this pass, rather than later in the same pass and inside the animation.
    [UIView performWithoutAnimation:^{
        [self sgr_layout];
        for (UIView *button in @[self->_shuffle, self->_play, self->_trailing]) [button layoutIfNeeded];
        [self->_download layoutIfNeeded];
    }];
}

- (void)sgr_layout {
    BOOL column = _beside || _leading;
    CGFloat width = self.bounds.size.width, inset = column ? 0 : insetOf(width), text = [self sgr_textWidth:width];
    [self sgr_presentLogo:[self sgr_logoAt:text] animated:NO];
    BOOL paired = !column && !CGRectIsEmpty(_leadingArt);
    BOOL rtl = paired ? _coverRTL : self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    NSTextAlignment leading = rtl ? NSTextAlignmentRight : NSTextAlignmentLeft;
    // Only the column beside the cover is laid out from the leading edge; stacked, the artist's large name is centred too.
    BOOL atLeading = column || paired;
    if (paired && !rtl) inset += _leadingArt.size.width + kRowSpacing;
    SGRHeaderPlacement placement = {0};
    CGFloat y;
    if (paired) y = round(CGRectGetMidY(_leadingArt) - ([self sgr_textAboveRow:text] - kRowAbove) / 2);
    else if (_leading) y = round(self.bounds.size.height - SGRHeaderInfoBottom - [self contentHeightForWidth:width]);
    else if (_beside) y = round((self.bounds.size.height - [self contentHeightForWidth:width]) / 2);
    else {
        placement = [self stackedPlacementForSize:self.bounds.size pinnedTop:_pinnedTop];
        y = placement.titleTop;
    }
    _contentTop = y;
    // No name, no picture: it belongs to the line.
    _picture.hidden = !_picture.image || _creator.hidden;
    BOOL faces = _faceImages.count && !_creator.hidden;
    _faces.hidden = !faces;
    _titleTarget.frame = CGRectZero;

    UILabel *previous = nil;
    for (UILabel *label in @[_title, _creator, _length]) {
        if (label.hidden) continue;
        if (previous) y += [self sgr_gapAfter:previous text:text];
        CGSize size = [self sgr_sizeOf:label width:text];
        CGFloat height = ceil(size.height);
        label.textAlignment = atLeading ? leading : NSTextAlignmentCenter;
        label.frame = CGRectMake(inset, y, text, height);
        // The name at its own width, so a tap beside it is the page's (-sgr_creatorHit:), and before it the
        // picture, a line high so the line keeps its height, the two centered together. The picture leads, so it
        // is on the right in a right-to-left language.
        // The faces, where the creator has them, take the picture's place: centred on the line, which keeps its height.
        if (label == _creator) {
            CGFloat lead = [self sgr_creatorLeadAt:text];
            CGFloat picture = faces || !_picture.hidden ? lead + kPictureGap : 0;
            CGFloat named = MIN(ceil(size.width), MAX(0, text - picture));
            CGFloat x = round((width - picture - named) / 2);
            if (atLeading) x = rtl ? inset + text - picture - named : inset;
            CGFloat leadX = rtl ? x + named + kPictureGap : x;
            if (faces) {
                CGFloat side = [self sgr_faceSide], scale = self.traitCollection.displayScale ?: UIScreen.mainScreen.scale;
                [self sgr_placeFaces:CGRectMake(leadX, y + round((height - side) / 2 * scale) / scale, lead, side) rtl:rtl];
            } else {
                _picture.frame = CGRectMake(leadX, y + round((height - lead) / 2), lead, lead);
                _picture.layer.cornerRadius = lead / 2;
            }
            label.frame = CGRectMake(rtl ? x : x + picture, y, named, height);
        }
        CGRect visible = CGRectMake((width - size.width) / 2, y, size.width, height);
        if (paired || _leading) visible.origin.x = rtl ? inset + text - size.width : inset;
        if (label == _title && _showingLogo) {
            CGFloat x = atLeading ? (rtl ? inset + text - size.width : inset) : round((width - size.width) / 2);
            if (!atLeading) x += round(_titleImagePlace * MAX(0, text - size.width) / 2);
            _logo.frame = CGRectMake(x, y, size.width, height);
            LogoLayout logo = [self sgr_logoLayoutAt:text];
            _logoPixels.frame = logo.pixels;
            if (_titleImagePlaced) _titleImagePlaced(_logo, _logoPixels);
            _logo.accessibilityLabel = _title.text;
            visible = [_logo convertRect:logo.visible toView:self];
        }
        if (label == _title && (_chooseLogo || _titleMenu) && !CGRectIsEmpty(visible)) {
            CGRect target = CGRectInset(visible, MIN(0, (visible.size.width - 44) / 2),
                MIN(0, (visible.size.height - 44) / 2));
            target.origin.y = MIN(target.origin.y, y + height - target.size.height);
            _titleTarget.frame = target;
        }
        y += height;
        previous = label;
    }
    if (paired) {
        inset = insetOf(width);
        text = SGRHeaderTextWidth(width);
        y = self.bounds.size.height - SGRHeaderInfoBottom - [self sgr_heightFromRow:text];
    } else if (!column) y = placement.playTop;
    else if (previous) y += kRowAbove;

    CGFloat row = [self sgr_rowHeight];
    CGFloat gap = _roundPlay ? kRoundSpacing : _centerActions && !_beside ? SGRActionSpacing : kRowSpacing;
    NSMutableArray<UIView *> *buttons = [NSMutableArray array];
    BOOL hasDownload = _download && !_download.hidden;
    if (!column || !_shuffle.hidden) [buttons addObject:_shuffle];
    if (!column || !_play.hidden) [buttons addObject:_play];
    if ((!column && !hasDownload) || !_trailing.hidden) [buttons addObject:_trailing];
    if (hasDownload) [buttons addObject:_download];
    if (_besideDownload && !_besideDownload.hidden) [buttons addObject:_besideDownload];
    if (_besideMore && !_besideMore.hidden) [buttons addObject:_besideMore];
    CGFloat others = 0;
    for (UIView *button in buttons) {
        if (button == _play) continue;
        BOOL pinned = button == _besideDownload || button == _besideMore;
        others += (pinned ? SGRGlassCircleSize : SGRActionHeight) + gap;
    }
    if (_besideDownload && !_besideDownload.hidden && _besideMore && !_besideMore.hidden) others -= gap;
    CGFloat room = MAX(row, text - others);
    CGFloat playWidth = MAX(_centerActions ? kCenteredPlayWidth : kPlayWidth, [_play sgr_width]);
    BOOL roundPlay = _roundPlay || (!_showActions && !_centerActions && !_fillsRow && playWidth > room);
    if (_play.round != roundPlay) _play.round = roundPlay;
    playWidth = roundPlay ? row : _fillsRow ? room : MIN(playWidth, room);
    CGFloat x = 0;
    if (!column) x = round((width - playWidth - others) / 2);
    for (NSUInteger i = 0; i < buttons.count; i++) {
        UIView *button = buttons[i];
        CGFloat height = button == _besideDownload || button == _besideMore ? SGRGlassCircleSize :
                         button == _play ? row : SGRActionHeight;
        CGFloat w = button == _play ? playWidth : height;
        CGRect place = CGRectMake(rtl ? width - x - w : x, y + (row - height) / 2, w, height);
        if (CGRectIsEmpty(button.frame) && _centerActions)
            [UIView performWithoutAnimation:^{ button.frame = place; [button layoutIfNeeded]; }];
        else if (!CGRectEqualToRect(button.frame, place)) button.frame = place;
        x += w;
        if (i + 1 < buttons.count && !(button == _besideDownload && buttons[i + 1] == _besideMore)) x += gap;
    }
    y += row;

    if (!_about.hidden) {
        y += kAboutAbove;
        _about.textAlignment = column ? leading : NSTextAlignmentCenter;
        _about.frame = CGRectMake(inset, y, text, ceil([self sgr_sizeOf:_about width:text].height));
    }
    if (_clipsUnderBar) [self clipUnderTopBar];
    if (SGRThemeEnabled() || _themed) [self sgr_refreshTheme];
}

@end
