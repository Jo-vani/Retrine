#import "LibraryRows.gen.m"
#import "../harness-fail.h"
#import "Shared/FolderPhoto/FolderPhoto.h"

NSNotificationName const SGFolderPhotoChanged = @"SGFolderPhotoChanged";
static UIImage *savedPhoto;
static NSString *savedKey;
UIImage *SGFolderPhoto(NSString *key) {
    if (!savedKey) savedKey = [key copy];
    return [savedKey isEqual:key] ? savedPhoto : nil;
}
static NSString *editedFolder;
void SGEditFolderPhoto(UIView *anchor, NSString *key, NSString *title) {
    HARNESS_CHECK(anchor.window && [anchor.accessibilityIdentifier isEqual:@"Retrine.FolderPhoto"]);
    editedFolder = key;
}

@interface SGRLikedBackdrop : UIView
@end
@implementation SGRLikedBackdrop
+ (Class)layerClass { return CAGradientLayer.class; }
@end
UIView *SGRPlaylistPageOf(UIView *view) { return view.superview; }

static double linearChannel(uint8_t value) {
    double c = value / 255.0;
    return c < 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4);
}

static double light(const uint8_t *rgb) {
    return 0.2126 * linearChannel(rgb[0]) + 0.7152 * linearChannel(rgb[1]) + 0.0722 * linearChannel(rgb[2]);
}

static void checkLikedGlass(UIImageView *badge) {
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    id prior = [prefs objectForKey:SGRKeyLikedStyle];
    UIView *page = [UIView new], *layout = [UIView new], *backdrop = [SGRLikedBackdrop new];
    [page addSubview:backdrop];
    [page addSubview:layout];
    CAGradientLayer *wash = (id)backdrop.layer;
    NSArray *original = @[(id)UIColor.blueColor.CGColor, (id)UIColor.purpleColor.CGColor, (id)UIColor.blackColor.CGColor];
    wash.colors = original;
    void (^selectStyle)(NSInteger) = ^(NSInteger style) {
        [prefs setInteger:style forKey:SGRKeyLikedStyle];
        [NSNotificationCenter.defaultCenter postNotificationName:SGRLikedStyleChanged object:nil];
    };
    selectStyle(0);
    UIImage *standard = badge.image;
    CGRect frame = CGRectMake(36, 20, 60, 60);
    SGRPlaceLikedArtwork(layout, layout, frame, 8);
    CALayer *detail = layout.layer.sublayers.lastObject;
    HARNESS_CHECK(detail.contents == (__bridge id)standard.CGImage && [wash.colors isEqual:original] && !detail.borderWidth);
    double previous = 1;
    NSMutableSet *palettes = [NSMutableSet set];
    for (NSInteger style = 1; style <= 3; style++) {
        selectStyle(style);
        HARNESS_CHECK(detail.contents == (__bridge id)badge.image.CGImage && CGRectEqualToRect(detail.frame, frame));
        HARNESS_CHECK(badge.layer.borderWidth > 0 && detail.borderWidth > 0 && ![wash.colors isEqual:original]);
        [palettes addObject:wash.colors];
        NSArray *selected = wash.colors;
        [backdrop removeFromSuperview];
        SGRPlaceLikedArtwork(layout, layout, CGRectZero, 8);
        HARNESS_CHECK(!detail.superlayer);
        backdrop = [SGRLikedBackdrop new];
        [page addSubview:backdrop];
        wash = (id)backdrop.layer;
        wash.colors = original;
        SGRPlaceLikedArtwork(layout, layout, frame, 8);
        HARNESS_CHECK(detail.superlayer == layout.layer && detail.contents == (__bridge id)badge.image.CGImage &&
                      [wash.colors isEqual:selected]);
        uint8_t pixels[100][100][4];
        CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
        CGContextRef ctx = CGBitmapContextCreate(pixels, 100, 100, 8, 400, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
        CGContextDrawImage(ctx, CGRectMake(0, 0, 100, 100), badge.image.CGImage);
        CGContextRelease(ctx);
        CGColorSpaceRelease(space);
        double heart = light(pixels[50][50]), fill = light(pixels[50][17]);
        double contrast = (heart + 0.05) / (fill + 0.05);
        HARNESS_CHECK(heart > 0.98 && contrast >= 4.5 && fill < previous);
        HARNESS_CHECK(pixels[50][17][2] > pixels[50][17][1] && light(pixels[2][50]) > light(pixels[20][50]) + 0.12);
        previous = fill;
        printf("PASS glass %ld: heart contrast %.2f:1\n", (long)style, contrast);
    }
    HARNESS_CHECK(palettes.count == 3);
    SGRChooseLikedStyle(4);
    HARNESS_CHECK(badge.image && badge.image != standard && detail.contents == (__bridge id)badge.image.CGImage);
    HARNESS_CHECK(![wash.colors isEqual:original] && ![palettes containsObject:wash.colors]);
    UIImage *sunset = badge.image;
    SGRChooseLikedStyle(9);
    HARNESS_CHECK(badge.image && badge.image != sunset && detail.contents == (__bridge id)badge.image.CGImage);
    selectStyle(0);
    HARNESS_CHECK(badge.image == standard && !badge.layer.borderWidth && !detail.borderWidth && [wash.colors isEqual:original]);
    [prefs setObject:prior forKey:SGRKeyLikedStyle];
    [NSNotificationCenter.defaultCenter postNotificationName:SGRLikedStyleChanged object:nil];
}

static __weak UIView *extraArt, *extraCell;
@interface FixtureCovers : NSObject
@end
@implementation FixtureCovers
+ (instancetype)shared { static FixtureCovers *covers; return covers ?: (covers = [self new]); }
- (void)libraryRow:(UIView *)cell artwork:(UIView *)art { extraCell = cell; extraArt = art; }
- (void)forget:(UIView *)owner { extraCell = nil; extraArt = nil; }
@end
@interface _TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer : UICollectionViewCell
@end
static dispatch_block_t checkBeforeReuse;
@implementation _TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer
- (void)prepareForReuse {
    if (checkBeforeReuse) checkBeforeReuse();
    [super prepareForReuse];
}
@end
@interface _TtC21YourLibrary_CommonKit35YourLibraryAnchorCollectionViewCell : UICollectionViewCell
@end
@implementation _TtC21YourLibrary_CommonKit35YourLibraryAnchorCollectionViewCell
- (void)prepareForReuse {
    if (checkBeforeReuse) checkBeforeReuse();
    [super prepareForReuse];
}
@end
BOOL SGRedesignedUI(void) { return !strcmp(getenv("LIBRARY_NATIVE"), "0"); }
BOOL SGRedesignAvailable(void) { return YES; }
BOOL SGFlag(NSString *key, BOOL fallback) { return fallback; }
BOOL SGEnabled(NSString *key) { return YES; }
UIColor *SGRAccentColor(void) { return UIColor.orangeColor; }
NSNotificationName const SGRAccentDidChangeNotification = @"FixtureAccentChange";
static UIContentSizeCategory category;
UIFont *SGCategoryCappedFont(UIFontTextStyle style, UIFontWeight weight, UIContentSizeCategory largest) {
    // Catalyst fixes Dynamic Type at Large. Supply the iOS footnote at the requested cap.
    if ([style isEqual:UIFontTextStyleFootnote] && UIContentSizeCategoryIsAccessibilityCategory(category) &&
        [largest isEqual:UIContentSizeCategoryExtraExtraExtraLarge]) return [UIFont systemFontOfSize:19 weight:weight];
    return [UIFont preferredFontForTextStyle:style];
}
NSInteger SGInt(NSString *key, NSInteger fallback) { return fallback; }
UIFont *SGMonospacedDigitsFont(UIFont *font) { return font; }
BOOL SGRRollingDigitsWatched(UILabel *label) { return NO; }
void SGRRollingDigitsMovedToWindow(UILabel *label) {}
void SGRRollingDigitsTextChanged(UILabel *label, NSAttributedString *before) {}
static BOOL solid;
BOOL UIAccessibilityIsReduceTransparencyEnabled(void) { return solid; }

@interface LibraryFixture : UICollectionView
@property (nonatomic) NSInteger itemIndex;
@property (nonatomic) NSInteger sectionIndex;
@end
@implementation LibraryFixture
- (NSIndexPath *)indexPathForCell:(UICollectionViewCell *)cell {
    return self.itemIndex < 0 ? nil : [NSIndexPath indexPathForItem:self.itemIndex inSection:self.sectionIndex];
}
@end

#import "folder-check.h"

@interface LibraryTile : UIView
- (void)showStock:(BOOL)stock grid:(BOOL)grid;
- (void)loadRaster:(UIImage *)image grid:(BOOL)grid;
@end
@interface LibraryBinder : NSObject <UICollectionViewDataSource> @end

@implementation SPTLikedSongsPlaylistValidator
+ (BOOL)isNewLikedSongsPlaylistWithUrl:(NSURL *)url {
    return [url.absoluteString isEqual:@"spotify:playlist:0000000000000000000002"];
}
@end

static void checkLikedArtwork(UICollectionViewCell *cell) {
    LibraryFixture *list = [[LibraryFixture alloc] initWithFrame:cell.bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
    LibraryBinder *binder = [LibraryBinder new];
    [list registerClass:UICollectionViewCell.class forCellWithReuseIdentifier:@"binder"];
    list.dataSource = binder;
    [list addSubview:cell];
    cell.accessibilityLabel = @"Liked Songs";
    UIView *pin = [[UIView alloc] initWithFrame:CGRectMake(128, 0, 12, 12)];
    pin.accessibilityIdentifier = @"Components.UI.PinIcon";
    [cell.contentView addSubview:pin];
    for (NSString *identifier in @[@"Artwork.Row.Library", @"Components.UI.CardLibrary.Artwork"]) {
        BOOL grid = [identifier isEqual:@"Components.UI.CardLibrary.Artwork"];
        CGFloat side = grid ? 109 : 64;
        LibraryTile *tile = [[LibraryTile alloc] initWithFrame:CGRectZero];
        tile.accessibilityIdentifier = identifier;
        [cell.contentView addSubview:tile];
        [tile showStock:YES grid:grid];
        UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
        format.scale = 1;
        format.opaque = YES;
        UIImage *raster = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side, side) format:format]
            imageWithActions:^(UIGraphicsImageRendererContext *context) {
                [UIColor.redColor setFill];
                [context fillRect:CGRectMake(0, 0, side, side)];
            }];
        [tile loadRaster:raster grid:grid];
        UIImageView *original = (id)tile.subviews.firstObject;
        NSArray *native = tile.subviews;
        list.itemIndex = 9;
        [cell layoutSubviews];
        tile.frame = CGRectMake(0, 0, side, side);
        original.frame = tile.bounds;
        UIImageView *badge = (id)tile.subviews.lastObject;
        HARNESS_CHECK(badge.image && badge.image != raster && CGRectEqualToRect(badge.frame, tile.bounds));
        [cell layoutSubviews];
        HARNESS_CHECK(tile.subviews.count == native.count + 1 && tile.subviews.lastObject == badge);
        HARNESS_CHECK(!pin.hidden && pin.superview == cell.contentView && !pin.layer.sublayers.count);
        [tile showStock:NO grid:grid];
        [cell layoutSubviews];
        HARNESS_CHECK([tile.subviews isEqual:native] && original.image == raster);
        [tile showStock:YES grid:grid];
        for (NSInteger item = 1; item <= 8; item++) {
            list.itemIndex = item;
            [cell layoutSubviews];
            HARNESS_CHECK([tile.subviews isEqual:native]);
        }
        list.itemIndex = 9;
        [cell layoutSubviews];
        HARNESS_CHECK(tile.subviews.lastObject == badge && original.image == raster);
        [cell prepareForReuse];
        HARNESS_CHECK([tile.subviews isEqual:native]);
        [tile removeFromSuperview];
    }
    puts("PASS Liked Songs closed window, opaque list/grid, late sizing, pin, custom/unknown art, same title, artist exclusion and reuse");
}

@interface LibraryPlayingIndicatorView : UIView @end
@implementation LibraryPlayingIndicatorView @end

static void checkBackingPixel(UIView *item, BOOL grid) {
    uint8_t pixel[4] = {};
    CGColorSpaceRef rgb = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef context = CGBitmapContextCreate(pixel, 1, 1, 8, 4, rgb, kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(rgb);
    HARNESS_CHECK(context);
    CGContextScaleCTM(context, 2, 2);
    CGContextTranslateCTM(context, -CGRectGetMidX(item.bounds), -CGRectGetMaxY(item.bounds) + 12);
    [item.layer renderInContext:context];
    CGContextRelease(context);
    HARNESS_CHECK((grid ? pixel[0] == 0 : pixel[0] > 25) && pixel[0] == pixel[1] && pixel[1] == pixel[2] && pixel[3] == 255);
}

static void checkLikedReturn(UICollectionViewCell *cell, LibraryFixture *list, LibraryTile *tile) {
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    id saved = [prefs objectForKey:SGRKeyLikedStyle];
    UIImageView *native = (id)tile.subviews.firstObject;
    UIImageView *badge = (id)tile.subviews.lastObject;
    native.backgroundColor = UIColor.purpleColor;
    for (NSNumber *grid in @[@NO, @YES]) {
        tile.superview.accessibilityIdentifier = grid.boolValue ? @"Components.UI.CardLibrary" : @"Playlist.Row.Library";
        tile.accessibilityIdentifier = grid.boolValue ? @"Components.UI.CardLibrary.Artwork" : @"Artwork.Row.Library";
        [tile showStock:YES grid:grid.boolValue];
        for (NSInteger style = 1; style <= 3; style++) {
            [prefs setInteger:style forKey:SGRKeyLikedStyle];
            [NSNotificationCenter.defaultCenter postNotificationName:SGRLikedStyleChanged object:nil];
            UIImage *chosen = SGRLikedArtwork();
            [cell removeFromSuperview];
            [cell prepareForReuse];
            [tile showStock:NO grid:grid.boolValue];
            [list addSubview:cell];
            [cell layoutIfNeeded];
            HARNESS_CHECK(!badge.superview);
            [tile showStock:YES grid:grid.boolValue];
            native.image = nil;
            [cell layoutIfNeeded];
            HARNESS_CHECK(badge.superview == tile && badge.image == chosen && !badge.hidden && badge.alpha == 1);
            if (grid.boolValue) {
                HARNESS_CHECK(tile.superview.layer.sublayers.firstObject == tile.layer && badge.layer.cornerRadius == 8);
                checkBackingPixel(tile.superview, YES);
            }
            [tile bringSubviewToFront:native];
            uint8_t pixel[4] = {};
            CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
            CGContextRef ctx = CGBitmapContextCreate(pixel, 1, 1, 8, 4, space, kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
            CGColorSpaceRelease(space);
            HARNESS_CHECK(ctx);
            CGContextScaleCTM(ctx, 2, 2);
            CGContextTranslateCTM(ctx, -CGRectGetMidX(tile.bounds), -CGRectGetMidY(tile.bounds));
            [tile.layer renderInContext:ctx];
            CGContextRelease(ctx);
            if (pixel[0] <= 245 || pixel[1] <= 245 || pixel[2] <= 245)
                HARNESS_FAIL(@"heart covered in %@ style %ld: rgba %d %d %d %d; badge %@ z=%g image=%d, native %@ z=%g",
                             tile.accessibilityIdentifier, (long)style, pixel[0], pixel[1], pixel[2], pixel[3],
                             NSStringFromCGRect(badge.frame), badge.layer.zPosition, !!badge.layer.contents,
                             NSStringFromCGRect(native.frame), native.layer.zPosition);
            list.itemIndex = 2;
            native.image = [UIImage systemImageNamed:@"music.note"];
            [cell layoutIfNeeded];
            HARNESS_CHECK(!badge.superview && native.alpha == 1);
            list.itemIndex = 9;
            native.image = nil;
            [cell layoutIfNeeded];
            HARNESS_CHECK(badge.superview == tile && badge.image == chosen);
        }
    }
    [prefs setObject:saved forKey:SGRKeyLikedStyle];
    [NSNotificationCenter.defaultCenter postNotificationName:SGRLikedStyleChanged object:nil];
    HARNESS_CHECK(badge.image == SGRLikedArtwork());
    puts("PASS all three blue styles on row/grid return, late stock raster, foreground heart and binder rejection");
}

static void checkFilterReuse(UICollectionViewCell *cell, UIWindowScene *scene) {
    CGRect bounds = CGRectMake(0, 0, 402, 80);
    UIWindow *window = [[UIWindow alloc] initWithWindowScene:scene];
    window.traitOverrides.displayScale = 2;
    LibraryFixture *list = [[LibraryFixture alloc] initWithFrame:bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
    __attribute__((objc_precise_lifetime)) LibraryBinder *binder = [LibraryBinder new];
    [list registerClass:UICollectionViewCell.class forCellWithReuseIdentifier:@"binder"];
    list.dataSource = binder;
    list.itemIndex = 9;
    [window addSubview:list];
    cell.frame = bounds;
    UIView *item = [[UIView alloc] initWithFrame:bounds];
    item.backgroundColor = UIColor.blackColor;
    item.accessibilityIdentifier = @"Playlist.Row.Library";
    [cell.contentView addSubview:item];
    LibraryTile *tile = [[LibraryTile alloc] initWithFrame:CGRectMake(16, 8, 64, 64)];
    tile.accessibilityIdentifier = @"Artwork.Row.Library";
    [tile showStock:YES grid:NO];
    [tile loadRaster:[UIImage systemImageNamed:@"music.note"] grid:NO];
    [item addSubview:tile];
    NSArray *native = tile.subviews;
    UIView *pin = [[UIView alloc] initWithFrame:CGRectMake(92, 44, 12, 12)];
    pin.accessibilityIdentifier = @"Components.UI.PinIcon";
    [item addSubview:pin];
    [list addSubview:cell];
    void (^expectLiked)(void) = ^{
        [window layoutIfNeeded];
        HARNESS_CHECK(cell.window == window && CGRectEqualToRect(cell.bounds, bounds));
        UIImageView *badge = (id)tile.subviews.lastObject;
        HARNESS_CHECK(tile.subviews.count == native.count + 1 && badge.image == SGRLikedArtwork() &&
                      CGRectEqualToRect(badge.frame, tile.bounds) && !badge.hidden);
        checkBackingPixel(item, NO);
    };
    expectLiked();
    checkLikedGlass((id)tile.subviews.lastObject);
    [cell prepareForReuse];
    HARNESS_CHECK([tile.subviews isEqual:native] && item.layer.sublayers.firstObject == tile.layer);
    expectLiked();

    [tile showStock:NO grid:NO];
    [item setNeedsLayout];
    [window layoutIfNeeded];
    HARNESS_CHECK([tile.subviews isEqual:native]);
    [tile showStock:YES grid:NO];
    pin.hidden = YES;
    HARNESS_CHECK(tile.subviews.count == native.count + 1 && item.layer.sublayers.firstObject == tile.layer);
    pin.hidden = NO;
    expectLiked();

    [cell removeFromSuperview];
    [cell prepareForReuse];
    [cell layoutIfNeeded];
    HARNESS_CHECK(!cell.window && [tile.subviews isEqual:native]);
    [list addSubview:cell];
    expectLiked();
    checkLikedReturn(cell, list, tile);
    [cell prepareForReuse];
    [cell removeFromSuperview];
    [item removeFromSuperview];
    puts("PASS pinned Liked Songs 402x80 filter reuse, late item rebind, pin updates and window reattachment");
}

static void checkDetails(UICollectionViewCell *cell) {
    cell.traitOverrides.displayScale = 2;
    for (BOOL grid = NO; ; grid = YES) {
        cell.frame = grid ? CGRectMake(0, 0, 112, 161) : CGRectMake(0, 0, 402, 80);
        UIView *item = [[UIView alloc] initWithFrame:cell.bounds];
        item.accessibilityIdentifier = grid ? @"Components.UI.CardLibrary" : @"Artist.Row.Library";
        item.accessibilityLabel = @"Artist";
        item.backgroundColor = UIColor.blackColor;
        category = UIContentSizeCategoryLarge;
        [cell.contentView addSubview:item];
        UIView *art = [[UIView alloc] initWithFrame:grid ? CGRectMake(0,0,112,112) : CGRectMake(322,8,64,64)];
        art.accessibilityIdentifier = grid ? @"Components.UI.CardLibrary.Artwork" : @"Artwork.Row.Library";
        art.layer.cornerRadius = art.bounds.size.width / 2;
        [item addSubview:art];
        UILabel *title = [UILabel new], *metadata = [UILabel new];
        title.accessibilityIdentifier = metadata.accessibilityIdentifier = @"Encore.Label-internal";
        title.text = @"Artist";
        metadata.text = @"Album";
        metadata.textColor = UIColor.grayColor;
        metadata.font = [UIFont boldSystemFontOfSize:11];
        [item addSubview:title];
        [item addSubview:metadata];
        UIImageView *pin = [UIImageView new];
        UIImage *original = [[UIImage systemImageNamed:@"pin.fill"] imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
        pin.image = original;
        pin.accessibilityIdentifier = @"Components.UI.PinIcon";
        UIView *download = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 12)];
        download.accessibilityIdentifier = @"Components.UI.DownloadIcon";
        [item addSubview:download];
        UIImageView *glyph = [[UIImageView alloc] initWithImage:original];
        [download addSubview:glyph];
        UIView *playing = [LibraryPlayingIndicatorView new];
        NSArray<UIView *> *icons = @[pin, glyph, playing];
        for (UIView *icon in icons) {
            icon.bounds = CGRectMake(0, 0, 14, 14);
            icon.center = CGPointMake(20 + 16 * [icons indexOfObject:icon], 40);
            icon.tintColor = UIColor.redColor;
            if (icon != glyph) [item addSubview:icon];
        }
        pin.hidden = YES;
        [cell layoutSubviews];
        CALayer *line = cell.layer.sublayers.lastObject;
        HARNESS_CHECK(item.layer.sublayers.firstObject == art.layer && (grid || !line.hidden));
        pin.hidden = NO;
        CALayer *panel = grid ? nil : item.layer.sublayers.firstObject;
        HARNESS_CHECK(line.hidden);
        HARNESS_CHECK([item.backgroundColor isEqual:UIColor.blackColor] && CGColorGetAlpha(item.layer.backgroundColor) == 1);
        item.backgroundColor = UIColor.blackColor;
        checkBackingPixel(item, grid);
        if (grid) {
            HARNESS_CHECK(item.layer.sublayers.firstObject == art.layer);
        } else {
            HARNESS_CHECK(panel != art.layer && panel.superlayer == item.layer);
            HARNESS_CHECK(panel.borderWidth == 0 && CGColorEqualToColor(panel.backgroundColor, SGRElevated(UIColor.blackColor).CGColor));
            item.transform = CGAffineTransformMakeTranslation(-32, 0);
            HARNESS_CHECK(CGRectGetMinX([panel convertRect:panel.bounds toLayer:cell.layer]) == -24);
            item.transform = CGAffineTransformIdentity;
            CALayer *late = [CALayer layer];
            [item.layer insertSublayer:late atIndex:0];
            item.bounds = CGRectMake(0, 0, 96, 72);
            [item layoutSubviews];
            HARNESS_CHECK(item.layer.sublayers.firstObject == panel);
            HARNESS_CHECK(CGRectEqualToRect(panel.frame, CGRectMake(8, 4, 80, 64)));
            item.frame = cell.bounds;
            [item layoutSubviews];
            UICollectionViewCell *next = [[[cell class] alloc] initWithFrame:CGRectMake(0, 80, 402, 80)];
            next.traitOverrides.displayScale = 2;
            UIView *row = [UIView new];
            row.accessibilityIdentifier = @"Playlist.Row.Library";
            [next.contentView addSubview:row];
            UIView *cover = [[UIView alloc] initWithFrame:art.frame];
            cover.accessibilityIdentifier = art.accessibilityIdentifier;
            [row addSubview:cover];
            UIView *marker = [[UIView alloc] initWithFrame:CGRectMake(300, 40, 12, 12)];
            marker.accessibilityIdentifier = pin.accessibilityIdentifier;
            [next layoutSubviews];
            [row addSubview:marker];
            row.frame = next.bounds;
            [row layoutSubviews];
            CGRect below = row.layer.sublayers.firstObject.frame;
            HARNESS_CHECK(CGRectContainsRect(cell.bounds, panel.frame) && CGRectContainsRect(panel.frame, art.frame));
            HARNESS_CHECK(CGRectContainsRect(next.bounds, below) && CGRectContainsRect(below, cover.frame));
            HARNESS_CHECK(CGRectGetMinX(panel.frame) == 8 && CGRectGetMaxX(panel.frame) == 394);
            HARNESS_CHECK(CGRectGetMinX(below) == CGRectGetMinX(panel.frame) && CGRectGetMaxX(below) == CGRectGetMaxX(panel.frame));
            HARNESS_CHECK(CGRectGetMinY(next.frame) + CGRectGetMinY(below) - CGRectGetMaxY(panel.frame) == 8);
            CALayer *backing = row.layer.sublayers.firstObject;
            [row removeFromSuperview];
            UIView *replacement = [[UIView alloc] initWithFrame:next.bounds];
            replacement.accessibilityIdentifier = @"Album.Row.Library";
            [next.contentView addSubview:replacement];
            [replacement addSubview:cover];
            UIView *newPin = [[UIView alloc] initWithFrame:marker.frame];
            newPin.accessibilityIdentifier = marker.accessibilityIdentifier;
            [replacement addSubview:newPin];
            [next layoutSubviews];
            marker.hidden = YES;
            [row layoutSubviews];
            HARNESS_CHECK(replacement.layer.sublayers.firstObject == backing && [marker.tintColor isEqual:row.tintColor]);
            newPin.hidden = YES;
            HARNESS_CHECK(!backing.superlayer && !next.layer.sublayers.lastObject.hidden);
            newPin.hidden = NO;
            HARNESS_CHECK(backing.superlayer == replacement.layer);
            replacement.accessibilityIdentifier = @"Components.UI.CardLibrary";
            cover.accessibilityIdentifier = @"Components.UI.CardLibrary.Artwork";
            [next layoutSubviews];
            HARNESS_CHECK(!backing.superlayer && replacement.layer.sublayers.firstObject == cover.layer && next.layer.sublayers.lastObject.hidden);
        }
        HARNESS_CHECK([item.accessibilityLabel isEqual:@"Artist"] && art.layer.cornerRadius == art.bounds.size.width / 2);
        HARNESS_CHECK(metadata.font.pointSize == 13 && [metadata.textColor isEqual:SGRSecondary()]);
        HARNESS_CHECK(pin.image.renderingMode == UIImageRenderingModeAlwaysTemplate && glyph.image.renderingMode == UIImageRenderingModeAlwaysTemplate);
        for (UIView *icon in icons)
            HARNESS_CHECK(icon.frame.size.width == 12 && CGRectGetMidY(icon.frame) == 40 && [icon.tintColor isEqual:UIColor.orangeColor]);
        category = UIContentSizeCategoryAccessibilityExtraExtraExtraLarge;
        playing.transform = CGAffineTransformMakeTranslation(1, 0);
        [cell layoutSubviews];
        HARNESS_CHECK(metadata.font.pointSize > 13 && playing.transform.tx == 1);
        playing.transform = CGAffineTransformIdentity;
        pin.hidden = YES;
        HARNESS_CHECK(line.hidden == grid);
        HARNESS_CHECK(!panel.superlayer && [pin.tintColor isEqual:UIColor.redColor] && [item.backgroundColor isEqual:UIColor.blackColor]);
        pin.hidden = NO;
        HARNESS_CHECK(item.layer.sublayers.firstObject == (grid ? art.layer : panel) && line.hidden);
        if (!grid) {
            for (NSString *row in @[@"Folder.Row.Library", @"Category.Row.Library", @"AddArtist.Row.Library"]) {
                item.accessibilityIdentifier = row;
                [cell layoutSubviews];
                HARNESS_CHECK(!panel.superlayer && metadata.font.pointSize == 11 && pin.image == original);
            }
            item.accessibilityIdentifier = @"Artist.Row.Library";
        }
        [cell layoutSubviews];
        HARNESS_CHECK(item.layer.sublayers.firstObject == (grid ? art.layer : panel));
        [cell prepareForReuse];
        pin.hidden = YES;
        pin.hidden = NO;
        [item layoutSubviews];
        HARNESS_CHECK(!panel.superlayer && metadata.font.pointSize == 11 && [metadata.textColor isEqual:UIColor.grayColor]);
        HARNESS_CHECK(pin.image == original && glyph.image == original && [item.backgroundColor isEqual:UIColor.blackColor]);
        for (UIView *icon in icons) HARNESS_CHECK(icon.frame.size.width == 14 && [icon.tintColor isEqual:UIColor.redColor]);
        [item removeFromSuperview];
        if (grid) break;
    }
    puts("PASS Library rendered pin fill, visibility, late layout, swipe, 8pt gap, replacement, list/grid metadata, indicators, circle, RTL and reuse");
}

@interface LibraryActionDelegate : UIResponder <UIWindowSceneDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation LibraryActionDelegate
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window.traitOverrides.displayScale = 2;
    self.window.rootViewController = [UIViewController new];
    [self.window makeKeyAndVisible];
    dispatch_async(dispatch_get_main_queue(), ^{
        Class covers = objc_allocateClassPair(FixtureCovers.class, "SGRAnimatedCovers", 0);
        HARNESS_CHECK(covers);
        objc_registerClassPair(covers);
        if (!SGRedesignedUI()) {
            checkFolders((UIWindowScene *)scene);
            return;
        }
        UICollectionViewCell *cell = [[_TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer alloc]
            initWithFrame:CGRectMake(0,0,402,80)];
        cell.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
        UIView *row = [[UIView alloc] initWithFrame:cell.bounds];
        UIView *thumb = [[UIView alloc] initWithFrame:CGRectMake(322,8,64,64)];
        UIView *fill = [[UIView alloc] initWithFrame:thumb.bounds];
        fill.backgroundColor = UIColor.redColor;
        [cell.contentView addSubview:row];
        [row addSubview:thumb];
        [thumb addSubview:fill];
        for (NSString *identifier in @[@"AddArtist.Row.Library", @"AddPodcast.Row.Library", @"AddEvent.Row.Library", @"ImportMusic.Row.Library"]) {
            thumb.accessibilityIdentifier = @"Artwork.Row.Library";
            row.accessibilityIdentifier = identifier;
            solid = NO;
            [cell layoutSubviews];
            UIView *pane = thumb.subviews.firstObject;
            HARNESS_CHECK([pane isKindOfClass:UIVisualEffectView.class] && !pane.userInteractionEnabled &&
                          CGColorGetAlpha(fill.backgroundColor.CGColor) == 0);
            HARNESS_CHECK(extraArt == thumb && extraCell == cell);
            CALayer *line = cell.layer.sublayers.lastObject;
            HARNESS_CHECK(!line.hidden && CGRectGetMinX(line.frame) == 0 && CGRectGetMaxX(line.frame) == 310);
            solid = YES;
            [cell layoutSubviews];
            HARNESS_CHECK(!pane.superview);
            pane = thumb.subviews.firstObject;
            HARNESS_CHECK([pane.backgroundColor isEqual:SGRSolidGlassFill()] && pane != fill);
            [cell prepareForReuse];
            HARNESS_CHECK(!pane.superview && [fill.backgroundColor isEqual:UIColor.redColor] && !extraCell);
            row.accessibilityIdentifier = @"Album.Row.Library";
            [cell layoutSubviews];
            HARNESS_CHECK(thumb.subviews.count == 1 && extraArt == thumb);
            row.accessibilityIdentifier = identifier;
            [cell layoutSubviews];
            pane = thumb.subviews.firstObject;
            thumb.accessibilityIdentifier = @"Components.UI.CardLibrary.Artwork";
            [cell layoutSubviews];
            HARNESS_CHECK(!pane.superview && [fill.backgroundColor isEqual:UIColor.redColor] && line.hidden && !extraArt);
        }
        thumb.accessibilityIdentifier = @"Artwork.Row.Library";
        row.accessibilityIdentifier = @"AddArtist.Row.Library";
        [cell layoutSubviews];
        fill.backgroundColor = nil;
        row.accessibilityIdentifier = @"Album.Row.Library";
        [cell layoutSubviews];
        HARNESS_CHECK(thumb.subviews.count == 1 && !fill.backgroundColor && !fill.layer.backgroundColor);
        thumb.accessibilityIdentifier = @"Artwork.Row.Library";
        thumb.bounds = CGRectMake(0,0,48,48);
        [cell layoutSubviews];
        HARNESS_CHECK(thumb.subviews.count == 1 && extraArt == thumb);
        puts("PASS four Add thumbnails, Kit transparency, reuse and reconfiguration, RTL hairline and ExtraCovers");
        row.accessibilityIdentifier = @"Folder.Row.Library";
        thumb.bounds = CGRectMake(0,0,64,64);
        UILabel *title = [UILabel new];
        title.text = @"Focus";
        [row addSubview:title];
        [cell layoutSubviews];
        UIView *button = cell.contentView.subviews.lastObject;
        HARNESS_CHECK([button.accessibilityIdentifier isEqual:@"Retrine.FolderPhoto"] && savedKey.length);
        HARNESS_CHECK(thumb.subviews.count == 1 && CGRectContainsRect(thumb.frame, button.frame));
        savedPhoto = [UIImage systemImageNamed:@"photo"];
        [NSNotificationCenter.defaultCenter postNotificationName:SGFolderPhotoChanged object:savedKey];
        [cell layoutSubviews];
        UIImageView *overlay = (id)thumb.subviews.lastObject;
        HARNESS_CHECK(overlay.image == savedPhoto && !overlay.userInteractionEnabled);
        [cell layoutSubviews];
        HARNESS_CHECK(thumb.subviews.count == 2 && overlay == thumb.subviews.lastObject);
        title.text = @"Travel";
        [cell layoutSubviews];
        HARNESS_CHECK(!overlay.superview && button.superview);
        title.text = @"Focus";
        row.accessibilityIdentifier = @"Components.UI.CardLibrary";
        thumb.accessibilityIdentifier = @"FolderArtwork.Container";
        [cell layoutSubviews];
        HARNESS_CHECK(overlay.superview == thumb && overlay.image == savedPhoto);
        savedPhoto = nil;
        [cell layoutSubviews];
        HARNESS_CHECK(!overlay.superview && button.superview);
        row.accessibilityIdentifier = @"Playlist.Row.Library";
        thumb.accessibilityIdentifier = @"Artwork.Row.Library";
        [cell layoutSubviews];
        HARNESS_CHECK(!button.superview && !overlay.superview && fill.superview == thumb);
        puts("PASS local folder photo, async refresh, reuse, grid, removal and original artwork");
        row.accessibilityIdentifier = @"Components.UI.RowLibrary";
        thumb.accessibilityIdentifier = @"Components.UI.RowLibrary.Artwork";
        savedPhoto = [UIImage systemImageNamed:@"photo"];
        [cell layoutSubviews];
        HARNESS_CHECK(!button.superview && !overlay.superview);
        UIView *icon = [[UIView alloc] initWithFrame:CGRectMake(17,17,30,30)];
        icon.accessibilityIdentifier = @"Shared.Library.UI.FolderIcon";
        [thumb addSubview:icon];
        [cell layoutSubviews];
        HARNESS_CHECK(button.superview == cell.contentView && overlay.superview == thumb && overlay.image == savedPhoto);
        HARNESS_CHECK(CGRectEqualToRect(overlay.frame, thumb.bounds) && CGRectContainsRect(thumb.frame, button.frame));
        row.accessibilityIdentifier = @"Playlist.Row.Library";
        [cell layoutSubviews];
        HARNESS_CHECK(!button.superview && !overlay.superview);
        row.accessibilityIdentifier = @"Components.UI.RowLibrary";
        icon.hidden = YES;
        [cell layoutSubviews];
        HARNESS_CHECK(!button.superview && !overlay.superview);
        [icon removeFromSuperview];
        row.accessibilityIdentifier = @"Folder.Row.Library";
        [cell layoutSubviews];
        HARNESS_CHECK(button.superview == cell.contentView && overlay.superview == thumb);
        [cell prepareForReuse];
        HARNESS_CHECK(!button.superview && !overlay.superview);
        puts("PASS plain folder glyph, full thumbnail, hidden marker and conflicting playlist reuse");
        [row removeFromSuperview];
        checkDetails(cell);
        checkFilterReuse(cell, (UIWindowScene *)scene);
        checkLikedArtwork(cell);
        checkFolders((UIWindowScene *)scene);
    });
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, nil); }
}
