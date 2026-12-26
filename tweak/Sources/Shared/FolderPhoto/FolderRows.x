#import "Core/SGCore.h"
#import "Shared/FolderPhoto/FolderPhoto.h"
#import "Shared/ArtworkManager/SGLibraryArtwork.h"
#import "Shared/ArtworkManager/SGFolderCovers.h"

static char kBinding, kFolder;

static NSString *folderURI(id value) {
    NSString *s = [value isKindOfClass:NSURL.class] ? [value absoluteString] :
                  [value isKindOfClass:NSString.class] ? value : nil;
    if (![s hasPrefix:@"spotify:"] || [s hasSuffix:@":"]) return nil;
    return [s hasPrefix:@"spotify:folder:"] || ([s hasPrefix:@"spotify:user:"] && [s containsString:@":folder:"]) ? s : nil;
}

static NSString *modelURI(UICollectionViewCell *cell) {
    UIView *view = cell.superview;
    while (view && ![view isKindOfClass:UICollectionView.class]) view = view.superview;
    UICollectionView *list = (id)view;
    id source = list.dataSource;
    if (![source isKindOfClass:UICollectionViewDiffableDataSource.class]) return nil;
    NSIndexPath *path = [list indexPathForCell:cell];
    if (!path) return nil;
    id item = [(UICollectionViewDiffableDataSource *)source itemIdentifierForIndexPath:path];
    NSString *uri = folderURI(item);
    if (uri) return uri;
    for (NSString *name in @[@"folderURI", @"URI", @"uri"]) {
        SEL getter = NSSelectorFromString(name);
        Method method = class_getInstanceMethod(object_getClass(item), getter);
        if (!method || method_getNumberOfArguments(method) != 2) continue;
        char result[2] = {0};
        method_getReturnType(method, result, sizeof(result));
        if (result[0] != '@') continue;
        uri = folderURI(((id (*)(id, SEL))method_getImplementation(method))(item, getter));
        if (uri) return uri;
    }
    return nil;
}

static NSString *firstTitle(UIView *view, UIView *art) {
    UILabel *label = (id)SGFirstView(view, ^BOOL(UIView *v) {
        return [v isKindOfClass:UILabel.class] && !v.hidden && (!art || ![v isDescendantOfView:art]) && ((UILabel *)v).text.length;
    });
    return [label.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
}

// Opaque diffable identifiers need a fallback independent of sort order and playlist count.
static NSString *localKey(UICollectionViewCell *cell, NSString *title) {
    NSString *uri = modelURI(cell);
    if (uri.length) return [@"local:" stringByAppendingString:uri];
    if (!title.length) return nil;
    NSString *parent = @"";
    for (UIView *v = cell.superview; v; v = v.superview) {
        if (!SGClassNamed(v.class, @"YourLibrary_FolderImpl") || !SGClassEndsWith(v.class, @"FolderView")) continue;
        UIView *heading = SGFirstView(v, ^BOOL(UIView *child) {
            return [child.accessibilityIdentifier isEqual:@"YourLibraryFolderHeader.title"];
        });
        parent = firstTitle(heading, nil) ?: heading.accessibilityLabel;
        if (!parent.length) return nil;
        break;
    }
    return [NSString stringWithFormat:@"name:%lu:%@%@", (unsigned long)parent.length, parent, title];
}

@interface SGFolderPhotoButton : UIButton
@property (nonatomic, weak) UICollectionViewCell *cell;
@property (nonatomic, strong) UIImageView *photo;
@property (nonatomic, copy) NSString *key, *folderTitle, *coverURI;
@property (nonatomic, strong) NSNumber *covered;
@end

static void bindFolder(UICollectionViewCell *cell);

@implementation SGFolderPhotoButton
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _photo = [UIImageView new];
    _photo.clipsToBounds = YES;
    _photo.contentMode = UIViewContentModeScaleAspectFill;
    _photo.accessibilityElementsHidden = YES;
    _photo.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:21 weight:UIImageSymbolWeightMedium];
    config = [config configurationByApplyingConfiguration:[UIImageSymbolConfiguration configurationWithPaletteColors:
        @[UIColor.whiteColor, [UIColor colorWithWhite:0.08 alpha:0.9]]]];
    [self setImage:[UIImage systemImageNamed:@"pencil.circle.fill" withConfiguration:config] forState:UIControlStateNormal];
    self.tintColor = UIColor.whiteColor;
    self.contentHorizontalAlignment = UIControlContentHorizontalAlignmentTrailing;
    self.contentVerticalAlignment = UIControlContentVerticalAlignmentBottom;
    self.accessibilityIdentifier = @"Retrine.FolderPhoto";
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = SGL(@"folderphoto.title", @"Folder photo");
    self.accessibilityHint = SGL(@"folderphoto.local", @"Only on this device. Folder photos don’t sync with Spotify.");
    [self addTarget:self action:@selector(edit) forControlEvents:UIControlEventTouchUpInside];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(changed:) name:SGFolderPhotoChanged object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(changed:) name:SGFolderCoverChanged object:nil];
    return self;
}
- (void)changed:(NSNotification *)note {
    if ([note.name isEqual:SGFolderCoverChanged]) self.coverURI = nil;
    else if (![self.key isEqual:note.object]) return;
    [self.cell setNeedsLayout];
}
- (void)edit {
    NSString *original = self.key;
    if (!self.cell || !original) return;
    bindFolder(self.cell);
    if (!self.window || ![self.key isEqual:original]) return;
    NSString *uri = self.photo.image ? nil : [SGRLibraryItem folderURIIn:self.cell];
    SGEditFolderPhoto(self, uri ?: original, self.folderTitle);
}
- (void)detach {
    [self.photo removeFromSuperview];
    self.photo.image = nil;
    self.coverURI = nil;
    self.key = nil;
    self.folderTitle = nil;
    [self removeFromSuperview];
}
- (NSNumber *)coverForURI:(NSString *)uri {
    if (!uri) { self.coverURI = nil; return @NO; }
    if (![uri isEqual:self.coverURI]) {
        self.coverURI = uri;
        self.covered = nil;
        __weak typeof(self) weak = self;
        [SGFolderCovers load:uri done:^(UIImage *image) {
            if (![weak.coverURI isEqual:uri]) return;
            weak.covered = @(image != nil);
            [weak.cell setNeedsLayout];
        }];
    }
    return self.covered;
}
@end

static BOOL folderMark(UIView *view) {
    NSString *name = view.accessibilityIdentifier;
    return [name isEqual:@"Shared.Library.UI.FolderIcon"] || [name isEqual:@"FolderArtwork.Container"] ||
           SGClassEndsWith(view.class, @"FolderArtworkView");
}

static BOOL artworkName(NSString *name) {
    return [name isEqual:@"Artwork.Row.Library"] || [name isEqual:@"Components.UI.RowLibrary.Artwork"] ||
           [name isEqual:@"Components.UI.CardLibrary.Artwork"];
}

static UIView *folderArtwork(UICollectionViewCell *cell, BOOL *concealed) {
    UIView *marker = SGFindRemembered(cell, &kFolder, ^BOOL(UIView *v) {
        return ([v.accessibilityIdentifier isEqual:@"Folder.Row.Library"] || folderMark(v)) && SGShownUnder(v, cell);
    });
    if ([marker.accessibilityIdentifier isEqual:@"Folder.Row.Library"]) {
        marker = SGFirstView(marker, ^BOOL(UIView *v) {
            return (artworkName(v.accessibilityIdentifier) || folderMark(v)) && SGShownUnder(v, cell);
        });
    }
    // SGFolderRows hides the stock glyph, not the grid artwork containing the saved cover.
    if (marker && marker.alpha == 0 && SGClassEndsWith(marker.class, @"FolderArtworkView")) {
        *concealed = YES;
        marker = marker.superview;
    }
    UIView *art = nil;
    for (UIView *v = marker; v; v = v.superview) {
        NSString *name = v.accessibilityIdentifier;
        if ([name hasSuffix:@".Row.Library"] && ![name isEqual:@"Folder.Row.Library"] && !artworkName(name)) return nil;
        if (v == cell) break;
        if (v.hidden || v.alpha <= 0.01) return nil;
        if (v == cell.contentView) continue;
        CGSize size = v.bounds.size;
        if (size.width >= 40 && fabs(size.width - size.height) < 2 && (!art || artworkName(name))) art = v;
    }
    return *concealed && !gridArtwork(art) ? nil : art;
}

static void bindFolder(UICollectionViewCell *cell) {
    SGFolderPhotoButton *button = objc_getAssociatedObject(cell, &kBinding);
    BOOL concealed = NO;
    UIView *art = folderArtwork(cell, &concealed);
    if (!art) {
        if (button.superview) [button detach];
        return;
    }
    UIView *host = [art isDescendantOfView:cell.contentView] ? cell.contentView : cell;
    CGRect frame = [art convertRect:art.bounds toView:host];
    CGFloat side = MIN(frame.size.width, frame.size.height);
    if (side < 40) { [button detach]; return; }
    UIView *scope = art.superview;
    while (scope && scope != host) {
        NSString *name = scope.accessibilityIdentifier;
        if ([name isEqual:@"Folder.Row.Library"] || [name isEqual:@"Components.UI.RowLibrary"] ||
            [name isEqual:@"Components.UI.CardLibrary"]) break;
        scope = scope.superview;
    }
    NSString *title = firstTitle(scope ?: host, art);
    NSString *uri = concealed && ![SGFolderCovers knownEmpty] ? [SGRLibraryItem folderURIIn:cell] : nil;
    NSString *key = concealed ? uri : localKey(cell, title);
    if (!key) { [button detach]; return; }
    if (!button) {
        button = [[SGFolderPhotoButton alloc] initWithFrame:CGRectZero];
        button.cell = cell;
        objc_setAssociatedObject(cell, &kBinding, button, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    button.key = key;
    if (![button.folderTitle isEqual:title]) {
        button.folderTitle = title;
        button.accessibilityValue = title;
    }
    UIImage *image = concealed ? nil : SGFolderPhoto(key);
    if (concealed && ![button coverForURI:uri].boolValue) {
        [button.photo removeFromSuperview];
        button.photo.image = nil;
        [button removeFromSuperview];
        return;
    }
    if (image) {
        NSString *folder = [SGFolderCovers knownEmpty] ? nil : [SGRLibraryItem folderURIIn:cell];
        NSNumber *cover = [button coverForURI:folder];
        if (!cover || cover.boolValue) image = nil;
    }
    UIImageView *photo = button.photo;
    if (photo.image != image) photo.image = image;
    if (image) {
        photo.frame = art.bounds;
        photo.layer.cornerRadius = art.layer.cornerRadius;
        photo.layer.cornerCurve = art.layer.cornerCurve;
        if (photo.superview != art) [art addSubview:photo];
    } else if (photo.superview) [photo removeFromSuperview];
    CGFloat hit = MIN(44, floor(side * 0.56));
    BOOL rtl = cell.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    CGRect target = CGRectMake(rtl ? CGRectGetMinX(frame) : CGRectGetMaxX(frame) - hit,
                               CGRectGetMaxY(frame) - hit, hit, hit);
    if (!CGRectEqualToRect(button.frame, target)) button.frame = target;
    if (button.superview != host) [host addSubview:button];
    else if (host.subviews.lastObject != button) [host bringSubviewToFront:button];
}

%hook _TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer
- (void)layoutSubviews {
    %orig;
    if ([(id)self isKindOfClass:UICollectionViewCell.class]) bindFolder((UICollectionViewCell *)self);
}
- (void)prepareForReuse {
    [(SGFolderPhotoButton *)objc_getAssociatedObject(self, &kBinding) detach];
    %orig;
}
%end

%ctor {
    %init;
}
