// Library redesign: the rows of Your Library and of a folder inside it, and the cards of its grid.
//
// Tree (trees/clean/library/03.txt:30-73, 06.txt:28-40): every cell of the list is a
// YourLibrarySwipeableCollectionViewCellContainer holding either a 402x80 row -- id=Playlist.Row.Library,
// Album.Row.Library or Podcast.Row.Library, all three an AutoLayoutStackView {16, 8} 370x64 of
// id=Artwork.Row.Library 64x64 r=4 and, 12pt after it, the title over its kind and its owner -- or a
// 112.67x161.33 card, id=Components.UI.CardLibrary, over id=Components.UI.CardLibrary.Artwork r=4.
//
// The artwork takes the Kit's radius for its
// size with continuous corners, Spotify's 4pt being the square corner of its own look; an artist's picture
// already carries a radius half its side and is left the circle it is (r=32 in the trees, 2 of the 90 rows
// recorded). And a hairline runs between the rows from the text's leading edge, which is where a library list
// draws one -- a layer rather than a view, since the rows are reused as fast as the list scrolls, with its
// actions off so a reused row does not slide its line into place.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRModeFinish.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Kit/SGRFocus.h"
#import "Library.h"
#import "SGRLikedArtwork.h"
#import "Redesigned/Theme/SGRTheme.h"
#import "Redesigned/Kit/SGRAnimatedCovers.h"
#import "Shared/ArtworkManager/SGLibraryArtwork.h"

// What a row leaves between its artwork and its text (03.txt:36 and :39: the artwork ends at 64, the text
// starts at 76), and where the hairline starts with it.
static const CGFloat kTextGap = 12;

static char kLineKey;
static char kActionThumbKey, kActionGlassKey, kActionFillsKey;
static const CGFloat kActionSide = 64;

static BOOL actionRow(NSString *row) {
    return [row isEqual:@"AddArtist.Row.Library"] || [row isEqual:@"AddPodcast.Row.Library"] ||
           [row isEqual:@"AddEvent.Row.Library"] || [row isEqual:@"ImportMusic.Row.Library"];
}

// Clear only the fill, not its view: an Encore image view draws the action glyph in that same layer.
static void nativeFill(NSMapTable *saved, UIView *view, BOOL clear) {
    static UIColor *marker;
    if (!marker) {
        CGColorRef transparent = CGColorCreateGenericRGB(0, 0, 0, 0);
        marker = [UIColor colorWithCGColor:transparent];
        CGColorRelease(transparent);
    }
    UIColor *color = view.backgroundColor;
    CGColorRef layer = view.layer.backgroundColor;
    BOOL ours = layer == marker.CGColor && [color isEqual:marker];
    if (clear) {
        if (ours) return;
        if (!color && !layer) { [saved removeObjectForKey:view]; return; }
        [saved setObject:@[color ?: NSNull.null, (__bridge id)layer ?: NSNull.null] forKey:view];
        view.backgroundColor = marker;
        view.layer.backgroundColor = marker.CGColor;
    } else {
        NSArray *prior = [saved objectForKey:view];
        if (ours && prior) {
            view.backgroundColor = prior[0] == NSNull.null ? nil : prior[0];
            view.layer.backgroundColor = prior[1] == NSNull.null ? NULL : (__bridge CGColorRef)prior[1];
        }
        [saved removeObjectForKey:view];
    }
}

static void actionGlass(UIView *cell, UIView *thumb) {
    UIView *previous = objc_getAssociatedObject(cell, &kActionThumbKey);
    if (previous != thumb) {
        UIView *pane = objc_getAssociatedObject(previous, &kActionGlassKey);
        [pane removeFromSuperview];
        if (previous) {
            objc_setAssociatedObject(previous, &kActionGlassKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            NSMapTable *saved = objc_getAssociatedObject(previous, &kActionFillsKey);
            for (UIView *v in saved.keyEnumerator.allObjects) nativeFill(saved, v, NO);
            objc_setAssociatedObject(previous, &kActionFillsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        objc_setAssociatedObject(cell, &kActionThumbKey, thumb, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (!thumb) return;
    NSMapTable *saved = objc_getAssociatedObject(thumb, &kActionFillsKey);
    if (!saved) {
        saved = NSMapTable.weakToStrongObjectsMapTable;
        objc_setAssociatedObject(thumb, &kActionFillsKey, saved, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    for (UIView *v in saved.keyEnumerator.allObjects)
        if (v != thumb && (v.superview != thumb || !CGSizeEqualToSize(v.bounds.size, thumb.bounds.size))) nativeFill(saved, v, NO);
    nativeFill(saved, thumb, YES);
    UIView *pane = SGRGlassInside(thumb, &kActionGlassKey, kActionSide);
    if (pane.layer.cornerRadius != thumb.layer.cornerRadius) SGShapeGlass(pane, thumb.layer.cornerRadius, NO);
    for (UIView *v in thumb.subviews) {
        if (v != pane && CGSizeEqualToSize(v.bounds.size, thumb.bounds.size) &&
            ([v isMemberOfClass:UIView.class] || SGClassEndsWith(v.class, @"EncoreImageView"))) nativeFill(saved, v, YES);
    }
}

// Spotify gives a cover a square corner and an artist's picture a circle. Only the square becomes the Kit's.
static void roundCorners(UIView *artwork, CGFloat radius) {
    if (!artwork) return;
    CGFloat side = MIN(artwork.bounds.size.width, artwork.bounds.size.height);
    CALayer *layer = artwork.layer;
    if (side < 1 || layer.cornerRadius >= side / 2 - 0.5) return;
    if (layer.cornerRadius != radius) layer.cornerRadius = radius;
    if (layer.cornerCurve != kCACornerCurveContinuous) layer.cornerCurve = kCACornerCurveContinuous;
    if (!layer.masksToBounds) layer.masksToBounds = YES;
}

static char kDetailsKey, kGroupKey, kRowWatchKey, kPinWatchKey, kLikedImageKey;
static const CGFloat kStatusSide = 12;

@interface SGRLibraryDetail : NSObject
@property(nonatomic, strong) UIColor *color, *appliedColor;
@property(nonatomic, strong) UIFont *font, *appliedFont;
@property(nonatomic) CGAffineTransform scale;
@property(nonatomic, strong) UIImage *image, *appliedImage;
@end
@implementation SGRLibraryDetail
@end

static void restoreDetail(UIView *view, SGRLibraryDetail *detail) {
    if (detail.appliedFont) {
        UILabel *label = (UILabel *)view;
        if ([label.font isEqual:detail.appliedFont]) label.font = detail.font;
        if ([label.textColor isEqual:detail.appliedColor]) label.textColor = detail.color;
    } else {
        if ([view.tintColor isEqual:detail.appliedColor]) view.tintColor = detail.color;
        if (detail.appliedImage && ((UIImageView *)view).image == detail.appliedImage) ((UIImageView *)view).image = detail.image;
        if (CGAffineTransformEqualToTransform(view.transform, detail.scale)) view.transform = CGAffineTransformIdentity;
    }
}

static void themeRowWrapper(UIView *view, UIColor *content, BOOL leavingPlate) {
    CGColorRef fill = view.layer.backgroundColor;
    if (!fill) return;
    // Release a previous pin plate's clear fill before testing the native opacity.
    if (leavingPlate && CGColorGetAlpha(fill) == 0) SGRThemeStyle(view, nil, nil);
    if (view.layer.backgroundColor && CGColorGetAlpha(view.layer.backgroundColor) == 1)
        SGRThemeStyle(view, nil, content);
}

static void themeRowLabel(UIView *item, UILabel *label, UIColor *ink, UIColor *content, BOOL leavingPlate) {
    if (!label) return;
    SGRThemeStyle(label, ink, nil);
    for (UIView *v = label.superview; v && v != item; v = v.superview) themeRowWrapper(v, content, leavingPlate);
}

static void themeRow(UIView *cell, UIView *item, UILabel *title, UILabel *metadata, BOOL pinned) {
    if (!SGRThemeStyle || !item.window) return;
    SGRThemePalette *palette = SGRThemeForPage(@"library");
    SGRThemeStyle(item, nil, palette.canvas);
    for (UIView *v = item.superview; v && v != cell.superview; v = v.superview) {
        if (v.layer.backgroundColor && CGColorGetAlpha(v.layer.backgroundColor) == 1)
            SGRThemeStyle(v, nil, palette.canvas);
    }
    // Only wrappers above the inset pin plate must be transparent.
    UIColor *content = pinned ? UIColor.clearColor : palette.canvas;
    CALayer *group = objc_getAssociatedObject(cell, &kGroupKey);
    BOOL leavingPlate = !pinned && group.superlayer == item.layer;
    themeRowLabel(item, title, palette.primary, content, leavingPlate);
    themeRowLabel(item, metadata, palette.secondary, content, leavingPlate);
    for (UIView *v in item.subviews) {
        if ([v isMemberOfClass:UIView.class] && CGRectEqualToRect(v.frame, item.bounds))
            themeRowWrapper(v, content, leavingPlate);
    }
}

static void themeAction(UIView *cell, UIView *item, UIView *art) {
    if (!SGRThemeStyle || !item.window) return;
    __block BOOL first = YES;
    SGRThemePalette *palette = SGRThemeForPage(@"library");
    themeRow(cell, item, nil, nil, NO);
    SGForEachView(item, ^(UIView *view) {
        if (![view isKindOfClass:UILabel.class] || [view isDescendantOfView:art]) return;
        themeRowLabel(item, (UILabel *)view, first ? palette.primary : palette.secondary, palette.canvas, NO);
        first = NO;
    });
}

static BOOL libraryCard(UIView *item, UIView *art) {
    return gridArtwork(art) || [item.accessibilityIdentifier isEqual:@"Components.UI.CardLibrary"];
}

static BOOL pinnedListRow(UIView *item, UIView *pin, BOOL grid) {
    return !grid && pin.alpha > 0 && SGShownUnder(pin, item);
}

// The status stack carries the second Encore line, even when all its icons are hidden.
static UIView *styleDetails(UIView *cell, UIView *item, BOOL grid) {
    NSMapTable<UIView *, SGRLibraryDetail *> *saved = objc_getAssociatedObject(cell, &kDetailsKey);
    NSMutableArray<UIView *> *details = [NSMutableArray array];
    __block UIView *pinIcon = nil;
    __block UILabel *title = nil, *metadata = nil;
    if (item) SGForEachView(item, ^(UIView *v) {
        NSString *name = v.accessibilityIdentifier;
        if ([name isEqual:@"Encore.Label-internal"] && [v isKindOfClass:UILabel.class] && SGShownUnder(v, item)) {
            if (!title) title = (UILabel *)v;
            else if (!metadata) metadata = (UILabel *)v;
            return;
        }
        BOOL pin = [name isEqual:@"Components.UI.PinIcon"];
        if (pin) pinIcon = v;
        BOOL download = [name isEqual:@"Components.UI.DownloadIcon"];
        if (!pin && !download && !SGClassEndsWith(v.class, @"PlayingIndicatorView")) return;
        if (!SGShownUnder(v, item) || v.alpha == 0) return;
        if (download && [v.subviews.firstObject isKindOfClass:UIImageView.class] && !v.subviews.firstObject.hidden)
            v = v.subviews.firstObject;
        if (!CGRectIsEmpty(v.bounds)) [details addObject:v];
    });
    if (metadata) [details addObject:metadata];
    for (UIView *view in saved.keyEnumerator.allObjects) {
        if ([details containsObject:view]) continue;
        restoreDetail(view, [saved objectForKey:view]);
        [saved removeObjectForKey:view];
    }
    if (!details.count) {
        if (saved) objc_setAssociatedObject(cell, &kDetailsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (SGRThemeEnabled()) themeRow(cell, item, title, metadata, NO);
        return pinIcon;
    }
    if (!saved) {
        saved = NSMapTable.weakToStrongObjectsMapTable;
        objc_setAssociatedObject(cell, &kDetailsKey, saved, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    for (UIView *view in details) {
        SGRLibraryDetail *detail = [saved objectForKey:view];
        if (!detail) {
            detail = [SGRLibraryDetail new];
            [saved setObject:detail forKey:view];
        }
        if (view == metadata) {
            if (![metadata.font isEqual:detail.appliedFont]) detail.font = metadata.font;
            if (![metadata.textColor isEqual:detail.appliedColor]) detail.color = metadata.textColor;
            detail.appliedFont = SGCategoryCappedFont(UIFontTextStyleFootnote, UIFontWeightRegular, UIContentSizeCategoryExtraExtraExtraLarge);
            detail.appliedColor = SGRThemeEnabled() ? SGRThemeForPage(@"library").secondary : SGRSecondary();
            if (![metadata.font isEqual:detail.appliedFont]) metadata.font = detail.appliedFont;
            if (!SGRThemeEnabled() && ![metadata.textColor isEqual:detail.appliedColor]) metadata.textColor = detail.appliedColor;
        } else {
            if (![view.tintColor isEqual:detail.appliedColor]) detail.color = view.tintColor;
            detail.appliedColor = SGRAccent();
            if (![view.tintColor isEqual:detail.appliedColor]) view.tintColor = detail.appliedColor;
            BOOL playing = SGClassEndsWith(view.class, @"PlayingIndicatorView");
            if (playing && view.layer.animationKeys.count) continue;
            if ([view isKindOfClass:UIImageView.class]) {
                UIImageView *icon = (id)view;
                if (icon.image != detail.appliedImage && icon.image.renderingMode != UIImageRenderingModeAlwaysTemplate) {
                    detail.image = icon.image;
                    detail.appliedImage = [icon.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
                    icon.image = detail.appliedImage;
                }
            }
            if (CGAffineTransformIsIdentity(view.transform) || CGAffineTransformEqualToTransform(view.transform, detail.scale)) {
                CGFloat factor = kStatusSide / MAX(view.bounds.size.width, view.bounds.size.height);
                detail.scale = CGAffineTransformMakeScale(factor, factor);
                if (!CGAffineTransformEqualToTransform(view.transform, detail.scale)) view.transform = detail.scale;
            }
        }
    }
    if (SGRThemeEnabled()) themeRow(cell, item, title, metadata, pinnedListRow(item, pinIcon, grid));
    return pinIcon;
}

static void paintRowLayers(UIView *cell, CALayer *group, CALayer *line) {
    SGRThemePalette *palette = SGRThemeEnabled() && cell.window ? SGRThemeForPage(@"library") : nil;
    if (group) {
        CGColorRef fill = (palette.card ?: SGRStockElevated(UIColor.blackColor)).CGColor;
        if (!CGColorEqualToColor(group.backgroundColor, fill)) group.backgroundColor = fill;
    }
    if (line) {
        CGColorRef fill = (palette.hairline ?: SGRStockHairline()).CGColor;
        if (!CGColorEqualToColor(line.backgroundColor, fill)) line.backgroundColor = fill;
    }
}

static void pinnedGroup(UIView *cell, UIView *item) {
    CALayer *group = objc_getAssociatedObject(cell, &kGroupKey);
    CGRect frame = CGRectInset(item.bounds, SGRGrid, SGRGrid / 2);
    if (!item || CGRectIsEmpty(frame)) {
        if (!group.superlayer) return;
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        [group removeFromSuperlayer];
        [CATransaction commit];
        return;
    }
    if (!group) {
        group = [CALayer layer];
        group.cornerCurve = kCACornerCurveContinuous;
        group.cornerRadius = SGRRadiusArtwork;
        if (!SGRThemeEnabled()) paintRowLayers(cell, group, nil);
        objc_setAssociatedObject(cell, &kGroupKey, group, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    // Ride with the swipeable item, above its opaque paint but below its content stack.
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (SGRThemeEnabled()) paintRowLayers(cell, group, nil);
    if (item.layer.sublayers.firstObject != group) [item.layer insertSublayer:group atIndex:0];
    if (!CGRectEqualToRect(group.frame, frame)) group.frame = frame;
    [CATransaction commit];
}

// The line under a row, from its text's leading edge to the trailing edge of the page (mirrored right to left,
// where the artwork is on the right). A cell holding a card
// has none, and one reused from a row into a card loses the line it was left with.
static void hairline(UIView *cell, UIView *thumb) {
    CALayer *line = objc_getAssociatedObject(cell, &kLineKey);
    CGSize size = cell.bounds.size;
    CGRect artwork = thumb ? SGFrameIn(thumb, cell) : CGRectZero;
    BOOL wanted = thumb && size.width > 300 && size.height <= 120 && artwork.size.width > 1;
    if (!wanted) {
        if (line && !line.hidden) line.hidden = YES;
        return;
    }
    if (!line) {
        line = [CALayer layer];
        paintRowLayers(cell, nil, line);
        objc_setAssociatedObject(cell, &kLineKey, line, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else if (SGRThemeEnabled()) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        paintRowLayers(cell, nil, line);
        [CATransaction commit];
    }
    if (line.superlayer != cell.layer) [cell.layer addSublayer:line];

    CGFloat thickness = 1.0 / MAX(1, cell.window.screen.scale ?: UIScreen.mainScreen.scale);
    // The text starts after the artwork on the artwork's own side: left to right that is its right edge and the
    // line runs to the right edge of the cell; right to left the artwork is on the right, the text ends at its
    // left edge and the line runs from the left edge of the cell to it.
    BOOL rtl = cell.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    CGFloat left = rtl ? 0 : CGRectGetMaxX(artwork) + kTextGap;
    CGFloat right = rtl ? CGRectGetMinX(artwork) - kTextGap : size.width;
    CGRect frame = CGRectMake(left, size.height - thickness, MAX(0, right - left), thickness);
    if (line.hidden || !CGRectEqualToRect(line.frame, frame)) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        line.hidden = NO;
        line.frame = frame;
        [CATransaction commit];
    }
}

void SGRLibraryRefreshRowLayers(UIView *cell) {
    if (cell.window) {
        UIView *art = artworkIn(cell);
        UIView *item = itemAround(cell, art);
        BOOL grid = libraryCard(item, art);
        if (actionRow(item.accessibilityIdentifier)) themeAction(cell, item, art);
        else if (item) styleDetails(cell, item, grid);
        if (grid) {
            pinnedGroup(cell, nil);
            hairline(cell, nil);
        }
    }
    CALayer *group = objc_getAssociatedObject(cell, &kGroupKey);
    CALayer *line = objc_getAssociatedObject(cell, &kLineKey);
    if (!group && !line) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    paintRowLayers(cell, group, line);
    [CATransaction commit];
}

static BOOL likedArtwork(UIView *cell, UIView *art, BOOL grid);

@interface SGRLibraryRowWatch : NSObject
@property(nonatomic, weak) UIView *cell, *item, *pin;
@property(nonatomic, weak) UIImageView *nativeImage;
@property(nonatomic) CGFloat concealedAlpha;
@property(nonatomic) BOOL observingLayout, refreshing;
- (void)detach;
- (void)refreshWithArtwork:(UIView *)art;
@end

@implementation SGRLibraryRowWatch
- (void)revealImage {
    if (_concealedAlpha && _nativeImage.alpha == 0) _nativeImage.alpha = _concealedAlpha;
    _concealedAlpha = 0;
}
- (void)detach {
    [self revealImage];
    if (_nativeImage) SGRObserveImageForKey(_nativeImage, &kLikedImageKey, nil);
    _nativeImage = nil;
    if (_pin) SGRObserveVisibilityForKey(_pin, &kPinWatchKey, nil);
    if (_observingLayout && _item) SGRObserveLayout(_item, nil);
    _pin = nil;
    _item = nil;
}
- (void)dealloc { [self detach]; }
- (void)refreshWithArtwork:(UIView *)art {
    UIView *cell = _cell, *item = _item;
    if (_refreshing || !cell || objc_getAssociatedObject(cell, &kRowWatchKey) != self) return;
    _refreshing = YES;
    NSString *row = item.accessibilityIdentifier;
    BOOL action = actionRow(row);
    BOOL navigation = action || [row isEqual:@"Folder.Row.Library"] || [row isEqual:@"Category.Row.Library"];
    BOOL attached = [item isDescendantOfView:cell];
    if (attached && !art) art = artworkIn(item);
    BOOL grid = libraryCard(item, art);
    // The native image can arrive after both the cell and its row have finished layout.
    UIImageView *native = nil;
    if (attached && (grid || [row isEqual:@"Playlist.Row.Library"])) {
        native = (id)SGFirstView(art, ^BOOL(UIView *view) {
            return [view isKindOfClass:UIImageView.class] && SGClassEndsWith(view.class, @"EncoreImageView");
        });
    }
    if (_nativeImage != native) {
        [self revealImage];
        if (_nativeImage) SGRObserveImageForKey(_nativeImage, &kLikedImageKey, nil);
        _nativeImage = native;
        if (native) {
            __weak SGRLibraryRowWatch *weakSelf = self;
            SGRObserveImageForKey(native, &kLikedImageKey, ^(UIImageView *source) {
                SGRLibraryRowWatch *watch = weakSelf;
                if (watch.nativeImage == source) [watch.cell setNeedsLayout];
            });
        }
    }
    BOOL liked = likedArtwork(cell, attached && !navigation ? art : nil, grid);
    // A stock image can come to the front after layout. Keep its source intact for the next bind.
    if (liked && native != art) {
        if (native.alpha > 0) {
            _concealedAlpha = native.alpha;
            native.alpha = 0;
        }
    } else [self revealImage];
    UIView *pin = styleDetails(cell, attached && !navigation ? item : nil, grid);
    if (attached && action && SGRThemeStyle) themeAction(cell, item, art);
    if (pin != _pin) {
        if (_pin) SGRObserveVisibilityForKey(_pin, &kPinWatchKey, nil);
        _pin = pin;
        if (pin) {
            __weak SGRLibraryRowWatch *weakSelf = self;
            SGRObserveVisibilityForKey(pin, &kPinWatchKey, ^{ [weakSelf refreshWithArtwork:nil]; });
        }
    }
    BOOL pinned = pinnedListRow(item, pin, grid);
    pinnedGroup(cell, pinned ? item : nil);
    hairline(cell, attached && !pinned && !grid ? art : nil);
    _refreshing = NO;
}
@end

static void watchRow(UIView *cell, UIView *item, UIView *art) {
    SGRLibraryRowWatch *watch = objc_getAssociatedObject(cell, &kRowWatchKey);
    if (watch && (!item || watch.item != item)) {
        [watch detach];
        objc_setAssociatedObject(cell, &kRowWatchKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        watch = nil;
    }
    if (!item) {
        BOOL grid = gridArtwork(art);
        likedArtwork(cell, art, grid);
        styleDetails(cell, nil, grid);
        pinnedGroup(cell, nil);
        hairline(cell, grid ? nil : art);
        return;
    }
    if (!watch) {
        watch = [SGRLibraryRowWatch new];
        watch.cell = cell;
        watch.item = item;
        objc_setAssociatedObject(cell, &kRowWatchKey, watch, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (item != cell && item.class == UIView.class && ![NSStringFromClass(object_getClass(item)) hasPrefix:@"NSKVONotifying_"]) {
            __weak SGRLibraryRowWatch *weakWatch = watch;
            watch.observingLayout = SGRObserveLayout(item, ^(UIView *source) {
                SGRLibraryRowWatch *owner = weakWatch;
                if (owner.item == source) [owner refreshWithArtwork:nil];
            });
        }
    }
    [watch refreshWithArtwork:art];
}

@interface SPTLikedSongsPlaylistValidator : NSObject
+ (BOOL)isNewLikedSongsPlaylistWithUrl:(NSURL *)url;
@end

static BOOL likedArtwork(UIView *cell, UIView *art, BOOL grid) {
    static char key;
    UIImageView *badge = objc_getAssociatedObject(cell, &key);
    NSURL *uri = art ? [NSClassFromString(@"SGRLibraryItem") stockPlaylistIn:cell artwork:art grid:grid] : nil;
    Class validator = uri ? NSClassFromString(@"SPTLikedSongsPlaylistValidator") : Nil;
    if (![validator respondsToSelector:@selector(isNewLikedSongsPlaylistWithUrl:)] ||
        ![validator isNewLikedSongsPlaylistWithUrl:uri]) {
        [badge removeFromSuperview];
        return NO;
    }
    if (!badge) {
        badge = [UIImageView new];
        SGRFollowLikedStyle(badge);
        // The holder can still have zero bounds on the cell's last layout pass.
        badge.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        badge.layer.cornerCurve = kCACornerCurveContinuous;
        badge.clipsToBounds = YES;
        objc_setAssociatedObject(cell, &key, badge, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else if (badge.image != SGRLikedArtwork()) SGRPaintLikedTarget(badge);
    badge.hidden = NO;
    badge.alpha = 1;
    badge.layer.cornerRadius = SGCurrentVisualMode() ? 0 : grid ? SGRRadiusCover : SGRRadiusThumb;
    if (!CGRectEqualToRect(badge.frame, art.bounds)) badge.frame = art.bounds;
    if (badge.superview != art) [art addSubview:badge];
    else if (art.subviews.lastObject != badge) [art bringSubviewToFront:badge];
    return YES;
}

static void style(UIView *cell) {
    UIView *art = artworkIn(cell);
    UIView *thumb = gridArtwork(art) ? nil : art;
    UIView *item = itemAround(cell, art);
    BOOL action = actionRow(item.accessibilityIdentifier);
    if (SGCurrentVisualMode() && !action) SGRModeFinishCover(art);
    else {
        SGRModeRemoveReflection(art);
        roundCorners(art, SGRFocus() ? (thumb ? 5 : 8) : (thumb ? SGRRadiusThumb : SGRRadiusCover));
    }
    watchRow(cell, item, art);
    actionGlass(cell, action && CGSizeEqualToSize(thumb.bounds.size, CGSizeMake(kActionSide, kActionSide)) ? thumb : nil);
    [SGRExtraCovers() libraryRow:cell artwork:thumb];

    // The first cell that held an artwork, so the line says what was found rather than what had not loaded yet.
    static BOOL logged;
    if (!logged && thumb && thumb.bounds.size.width > 1) {
        logged = YES;
        SGLog(@"redesign library: rows styled, first cell %@, thumbnail %@ at r=%.1f",
              NSStringFromCGSize(cell.bounds.size), NSStringFromCGSize(thumb.bounds.size), thumb.layer.cornerRadius);
    }
}

%hook _TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer
- (void)prepareForReuse {
    if (SGCurrentVisualMode()) SGRModeRemoveReflection(artworkIn((UIView *)self));
    if (SGRThemeStyle) SGForEachView((UIView *)self, ^(UIView *v) { SGRThemeStyle(v, nil, nil); });
    watchRow((UIView *)self, nil, nil);
    actionGlass((UIView *)self, nil);
    [SGRExtraCovers() forget:(UIView *)self];
    %orig;
    [(UIView *)self setNeedsLayout];
}
- (void)didMoveToWindow {
    %orig;
    UIView *cell = (UIView *)self;
    if (!cell.window) [SGRExtraCovers() forget:cell];
    else [cell setNeedsLayout];
}
- (void)layoutSubviews {
    %orig;
    style((UIView *)self);
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    SGRequireClasses(@[@"_TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer"]);
}
