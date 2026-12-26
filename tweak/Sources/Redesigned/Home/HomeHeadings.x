// Home redesign: a shelf's heading at the Music app's size, the title 3 style in bold (20pt at the default
// text size) over Spotify's 17pt. The title is a label of the Kit's own on the same center line, drawn over
// Spotify's, which goes transparent: Spotify's label measures the heading, so the shelf keeps its layout,
// and the heading button keeps its accessibility label. Where Spotify offers "Show all", it goes and a chevron
// after the title stands for it, as the Music app's "Recently Played ›": a tap anywhere on the heading fires
// Spotify's concealed "Show all", so it opens the same page. A small line over the title ("For fans of") and the
// artist's picture beside it keep Spotify's placement.
//
// The label is held on Spotify's by constraints, not by a frame worked out here: a heading with a picture lays
// its labels out in a stack of its own, which is positioned after this hook has run, so a frame taken here put
// the title over the artist's picture at the leading edge, and a cell reused for a plain heading kept the
// place the picture had left (trees/continuous/1.txt:2533 and :2291, 2026-09-17). Spotify's label can also have
// no text yet when the button lays out, which left three of that tree's headings at Spotify's own size, so a
// heading with nothing to draw on is looked at again on the next turn of the run loop, a few times at most.
//
// Tree (trees/continuous/1.txt:2289-2312, 2026-09-17): Element_List.SupplementaryItemView 370x48 >
// ... > UIView id=Components.UI.SectionHeadingHome > AutoLayoutStackView > UIView > NoIntrinsicContentSizeButton
// (a11y "For fans of  Yzomandias"), under which an ImageViewHolder 48x48 and a stack of SPTEncoreLabels:
// "For fans of " 11pt #B3B3B3, "Yzomandias" 17pt #FFFFFF at {0, 19.3} 91x20.7, and a hidden one. A heading
// of a title alone is 20.7 tall (10.txt:2363). "Show all" is Components.UI.NavigationButtonHome, a sibling
// of the button's stack, 0 wide while it is not offered.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Theme/SGRTheme.h"
#import "Home.h"
#import "HomeCaptions.inc"
#import "Redesigned/Kit/SGRFocus.h"

static char kShelfMenuKey, kTitleKey, kShowAllKey, kHeldKey, kTriesKey, kAskedKey, kChevronKey, kTapKey, kInfoKey, kSubtitleKey;

// How often a heading with no title yet is looked at again.
static const NSUInteger kTries = 3;
// Between the title and its chevron, the Music app's "Recently Played ›".
static const CGFloat kChevronGap = 4;

// The chevron after the title, in the heading (so a tap on it is the heading's), sized from the title's font.
static UIImageView *chevronIn(UIView *heading, UIFont *font) {
    UIImageView *chevron = objc_getAssociatedObject(heading, &kChevronKey);
    if (!chevron) {
        chevron = [UIImageView new];
        chevron.translatesAutoresizingMaskIntoConstraints = NO;
        chevron.userInteractionEnabled = NO;
        chevron.isAccessibilityElement = NO;
        chevron.tintColor = SGRStockSecondary();
        chevron.contentMode = UIViewContentModeCenter;
        [chevron setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        objc_setAssociatedObject(heading, &kChevronKey, chevron, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (chevron.superview != heading) [heading addSubview:chevron];
    UIImageSymbolConfiguration *size = [UIImageSymbolConfiguration configurationWithFont:font scale:UIImageSymbolScaleSmall];
    if (![chevron.preferredSymbolConfiguration isEqual:size]) {
        chevron.preferredSymbolConfiguration = size;
        chevron.image = [UIImage systemImageNamed:@"chevron.forward"];
    }
    return chevron;
}

// The heading's tap fires Spotify's own "Show all", concealed in the heading, so it opens what that opens; the
// title button's own touch is cancelled as the tap is recognized.
@interface SGRHeadingTapTarget : NSObject <UIGestureRecognizerDelegate>
@end

@implementation SGRHeadingTapTarget
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldReceiveTouch:(UITouch *)touch {
    UIView *info = SGRFindByIdentifier(gesture.view, @"Encore.Button.Tertiary", &kInfoKey);
    UIView *menu = objc_getAssociatedObject(gesture.view, &kShelfMenuKey);
    return (!info || ![touch.view isDescendantOfView:info]) && (!menu || ![touch.view isDescendantOfView:menu]);
}
+ (void)showAllTapped:(UITapGestureRecognizer *)tap {
    UIView *heading = tap.view;
    UIView *showAll = SGRFindByIdentifier(heading, @"Components.UI.NavigationButtonHome", &kShowAllKey);
    if (showAll && SGShownUnder(showAll, heading)) SGRActivate(showAll);
}
@end

static UITapGestureRecognizer *headingTap(UIView *heading) {
    UITapGestureRecognizer *tap = objc_getAssociatedObject(heading, &kTapKey);
    if (tap) return tap;
    tap = [[UITapGestureRecognizer alloc] initWithTarget:SGRHeadingTapTarget.class action:@selector(showAllTapped:)];
    static SGRHeadingTapTarget *delegate;
    if (!delegate) delegate = [SGRHeadingTapTarget new];
    tap.delegate = delegate;
    [heading addGestureRecognizer:tap];
    objc_setAssociatedObject(heading, &kTapKey, tap, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return tap;
}

// What the title is held on, so the constraints are made again only when it changes.
@interface SGRHeadingHold : NSObject
@property (nonatomic, weak) UILabel *label;
@property (nonatomic, weak) UILabel *subtitle;
@property (nonatomic, weak) UIView *info;
@property (nonatomic) CGFloat shift;
@property (nonatomic) BOOL beside, before, rtl;
@property (nonatomic, weak) UIView *limit, *menu;
@property (nonatomic, copy) NSArray<NSLayoutConstraint *> *constraints;
@end

@implementation SGRHeadingHold
@end

static UIView *headingAround(UIView *button) {
    NSUInteger depth = 0;
    for (UIView *v = button.superview; v && depth < 4; v = v.superview, depth++) {
        if ([v.accessibilityIdentifier isEqualToString:@"Components.UI.SectionHeadingHome"]) return v;
    }
    return nil;
}

static char kShortcutsKey;

static NSString *shortcutIdentity(UIView *button, BOOL presenting) {
    UIView *heading = headingAround(button);
    if (!heading.window || !button.userInteractionEnabled) return nil;
    UIView *shelf = heading.superview;
    while (shelf && ![shelf isKindOfClass:UICollectionView.class]) shelf = shelf.superview;
    UICollectionView *list = SGRHomeShelfList(shelf);
    if (!list) return nil;
    for (UIView *v = button; v; v = v.superview) {
        if (v.hidden || v.alpha <= 0 || v.accessibilityElementsHidden) return nil;
    }
    if (presenting && !CGRectIntersectsRect(list.bounds, [button convertRect:button.bounds toView:list])) return nil;
    NSString *identity = SGRHomeShelfIdentity(shelf);
    return identity.length && !SGRHomeShelfHidden(identity) ? identity : nil;
}

@interface SGRShelfShortcuts : NSObject <UIContextMenuInteractionDelegate>
@property (nonatomic, weak) UIView *button;
@property (nonatomic, strong) UIContextMenuInteraction *interaction;
@property (nonatomic, copy) NSString *identity, *showAllName;
@property (nonatomic, weak) UIView *heading;
@property (nonatomic, copy) NSArray<UIAccessibilityCustomAction *> *actions;
@property (nonatomic, strong) UIMenu *menu;
@end

@implementation SGRShelfShortcuts
- (void)refresh:(NSNotification *)note {
    if (note.object && ![_button isDescendantOfView:note.object]) return;
    _actions = nil;
    [_button setNeedsLayout];
}
- (NSArray<UIAccessibilityCustomAction *> *)choices:(NSString *)identity {
    NSMutableArray *choices = [NSMutableArray array];
    __weak UIView *weakButton = _button;
    void (^add)(NSString *, dispatch_block_t) = ^(NSString *name, dispatch_block_t run) {
        [choices addObject:[[UIAccessibilityCustomAction alloc] initWithName:name actionHandler:^BOOL(UIAccessibilityCustomAction *action) {
            if (![identity isEqual:shortcutIdentity(weakButton, YES)]) return NO;
            run();
            return YES;
        }]];
    };
    if (SGRHomeTopPicksActive()) {
        NSString *from = SGRHomeTopPicksFrom();
        if (![identity isEqual:from]) add(SGRFocus() ? SGL(@"settings.home.layout.pin", @"Keep at the top") : SGL(@"settings.home.shelf.use", @"Use for Top Picks"), ^{
            if (SGRHomeTopPicksActive()) SGRHomeSelectShelf(identity);
        });
        if (from && (!SGRFocus() || [from isEqual:identity])) add(SGRFocus() ? SGL(@"settings.home.layout.unpin", @"Use Spotify’s order") : SGL(@"settings.home.shelf.reset", @"Reset to First shelf"), ^{
            if (SGRHomeTopPicksActive() && [from isEqual:SGRHomeTopPicksFrom()]) SGRHomeSelectShelf(nil);
        });
    }
    add(SGL(@"settings.home.shelf.hide", @"Hide shelf"), ^{ SGRHomeSetShelfShown(identity, NO); });
    if (SGRHomeHiddenShelves().count)
        add(SGL(@"settings.home.shelf.restore", @"Restore hidden shelves"), ^{ SGRHomeSetShelfShown(nil, YES); });
    return choices;
}
static NSArray *menuActions(NSArray<UIAccessibilityCustomAction *> *choices) {
    NSMutableArray *items = [NSMutableArray array];
    for (UIAccessibilityCustomAction *choice in choices) {
        [items addObject:[UIAction actionWithTitle:choice.name image:nil identifier:nil handler:^(UIAction *action) {
            choice.actionHandler(choice);
        }]];
    }
    return items;
}
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)interaction configurationForMenuAtLocation:(CGPoint)point {
    UIView *button = interaction.view;
    UIView *info = SGRFindByIdentifier(headingAround(button), @"Encore.Button.Tertiary", &kInfoKey);
    if (info && !info.hidden && CGRectContainsPoint([info convertRect:info.bounds toView:button], point)) return nil;
    NSString *identity = shortcutIdentity(button, YES);
    if (!identity) return nil;
    __weak typeof(self) weak = self;
    return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil actionProvider:^UIMenu *(NSArray *suggested) {
        if (![identity isEqual:shortcutIdentity(weak.button, YES)]) return nil;
        return [UIMenu menuWithChildren:menuActions([weak choices:identity])];
    }];
}
@end

static void updateShortcuts(UIView *button, UIView *heading, NSString *showAllName) {
    SGRShelfShortcuts *owner = objc_getAssociatedObject(button, &kShortcutsKey);
    NSString *identity = heading ? shortcutIdentity(button, NO) : nil;
    if (!owner && !heading) return;
    if (!owner) {
        owner = [SGRShelfShortcuts new];
        owner.button = button;
        objc_setAssociatedObject(button, &kShortcutsKey, owner, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        for (NSString *name in @[SGRHomeShelvesChanged, SGRHomeHeadingVisibilityChanged])
            [NSNotificationCenter.defaultCenter addObserver:owner selector:@selector(refresh:) name:name object:nil];
    }
    if (owner.actions && owner.heading == heading && [owner.identity ?: @"" isEqual:identity ?: @""] &&
        [owner.showAllName ?: @"" isEqual:showAllName ?: @""] && [owner.actions isEqual:button.accessibilityCustomActions]) return;
    owner.heading = heading;
    owner.identity = identity;
    owner.showAllName = showAllName;
    NSMutableArray *actions = [NSMutableArray array];
    if (showAllName.length) {
        __weak UIView *weakHeading = heading;
        [actions addObject:[[UIAccessibilityCustomAction alloc] initWithName:showAllName actionHandler:^BOOL(UIAccessibilityCustomAction *action) {
            UIView *source = SGRFindByIdentifier(weakHeading, @"Components.UI.NavigationButtonHome", &kShowAllKey);
            return source && SGShownUnder(source, weakHeading) && SGRActivate(source);
        }]];
    }
    if (identity) {
        if (!owner.interaction) {
            owner.interaction = [[UIContextMenuInteraction alloc] initWithDelegate:owner];
            [button addInteraction:owner.interaction];
        }
        [actions addObjectsFromArray:[owner choices:identity]];
    } else if (owner.interaction) {
        [button removeInteraction:owner.interaction];
        owner.interaction = nil;
    }
    owner.actions = actions;
    if (SGRFocus()) owner.menu = identity ? [UIMenu menuWithChildren:menuActions(actions)] : nil;
    button.accessibilityCustomActions = actions.count ? actions : nil;
}

// The label that is the title: the largest text showing under the button, its own label aside. A label the stack
// has not sized yet counts, since the constraints take its place from the layout rather than from its bounds.
static UILabel *titleLabelIn(UIView *button, UILabel *mine, UILabel *secondary, UILabel **subtitle) {
    __block UILabel *title = nil, *small = nil;
    SGForEachView(button, ^(UIView *v) {
        if (v == mine || v == secondary || ![v isKindOfClass:UILabel.class]) return;
        UILabel *label = (UILabel *)v;
        if (!label.text.length || !SGShownUnder(label, button)) return;
        if (!title || label.font.pointSize > title.font.pointSize) {
            small = title;
            title = label;
        } else small = label;
    });
    *subtitle = small;
    return title;
}

static UILabel *headingLine(UIView *button, const void *key, UILabel *source, NSString *title, UIFont *font, UIColor *color) {
    UILabel *line = objc_getAssociatedObject(button, key);
    if (!line) {
        line = [UILabel new];
        line.textColor = color;
        line.userInteractionEnabled = NO;
        line.accessibilityElementsHidden = YES;
        line.lineBreakMode = NSLineBreakByTruncatingTail;
        line.translatesAutoresizingMaskIntoConstraints = NO;
        [line setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
        objc_setAssociatedObject(button, key, line, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (line.superview != button) [button addSubview:line];
    line.hidden = NO;
    if (![line.font isEqual:font]) line.font = font;
    if (![line.text isEqualToString:title]) line.text = title;
    if (!SGRThemeStyle && ![line.textColor isEqual:color]) line.textColor = color;
    if (source.alpha != 0) source.alpha = 0;
    return line;
}

// The shelf owns its height. Scale Title 3 into the line space left by the overline.
static UIFont *headingFont(UIView *heading, UILabel *subtitle, BOOL beside) {
    UIFont *font = SGCategoryCappedFont(UIFontTextStyleTitle3, UIFontWeightBold, heading.traitCollection.preferredContentSizeCategory);
    CGFloat space = heading.bounds.size.height;
    if (subtitle && !beside) space -= ceil(subtitle.font.lineHeight);
    if (space > 0 && font.lineHeight > space) {
        CGFloat normal = SGCategoryCappedFont(UIFontTextStyleTitle3, UIFontWeightBold, UIContentSizeCategoryLarge).pointSize;
        font = [font fontWithSize:MAX(normal, floor(font.pointSize * space / font.lineHeight))];
    }
    return font;
}

// Move an inline control only as far as the new title needs. A trailing one has no room to move.
static CGFloat alignInfo(UIView *heading, UIView *info, UILabel *first, CGFloat width, BOOL rtl) {
    if (!info) return 0;
    CGRect start = SGFrameIn(first, heading);
    CGPoint center = [info.superview convertPoint:info.center toView:heading];
    CGFloat side = info.bounds.size.width;
    CGFloat leading = rtl ? CGRectGetMaxX(heading.bounds) - CGRectGetMaxX(start) : CGRectGetMinX(start);
    CGFloat natural = (rtl ? CGRectGetMaxX(heading.bounds) - center.x : center.x) - side / 2;
    CGFloat shift = MAX(0, MIN(leading + width + kChevronGap, heading.bounds.size.width - side) - natural);
    CGAffineTransform move = info.transform;
    move.tx = rtl ? -shift : shift;
    if (!CGAffineTransformEqualToTransform(move, info.transform)) info.transform = move;
    return shift;
}

// The button and its nested label stack can have different semantic directions.
static NSLayoutConstraint *startLine(UIView *line, UIView *source, BOOL rtl, CGFloat inset) {
    return rtl ? [line.rightAnchor constraintEqualToAnchor:source.rightAnchor constant:-inset]
               : [line.leftAnchor constraintEqualToAnchor:source.leftAnchor constant:inset];
}

static NSLayoutConstraint *afterLine(UIView *next, UIView *previous, BOOL rtl) {
    return rtl ? [next.rightAnchor constraintEqualToAnchor:previous.leftAnchor constant:-kChevronGap]
               : [next.leftAnchor constraintEqualToAnchor:previous.rightAnchor constant:kChevronGap];
}

static NSLayoutConstraint *endLine(UIView *line, UIView *heading, UIView *info, CGFloat shift, BOOL rtl) {
    CGFloat inset = info ? shift - kChevronGap : 0;
    return rtl ? [line.leftAnchor constraintGreaterThanOrEqualToAnchor:info ? info.rightAnchor : heading.leftAnchor constant:-inset]
               : [line.rightAnchor constraintLessThanOrEqualToAnchor:info ? info.leftAnchor : heading.rightAnchor constant:inset];
}

static UIButton *focusMenu(UIView *heading, UIView *button, NSString *identity) {
    UIButton *menu = objc_getAssociatedObject(heading, &kShelfMenuKey);
    if (!identity.length) {
        menu.hidden = YES;
        return nil;
    }
    if (!menu) {
        menu = [UIButton buttonWithType:UIButtonTypeSystem];
        menu.translatesAutoresizingMaskIntoConstraints = NO;
        menu.showsMenuAsPrimaryAction = YES;
        [menu setImage:[UIImage systemImageNamed:@"ellipsis"] forState:UIControlStateNormal];
        menu.tintColor = SGRSecondary();
        [heading addSubview:menu];
        [NSLayoutConstraint activateConstraints:@[
            [menu.trailingAnchor constraintEqualToAnchor:heading.trailingAnchor],
            [menu.centerYAnchor constraintEqualToAnchor:heading.centerYAnchor],
            [menu.widthAnchor constraintEqualToConstant:44],
            [menu.heightAnchor constraintEqualToConstant:44],
        ]];
        objc_setAssociatedObject(heading, &kShelfMenuKey, menu, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    SGRShelfShortcuts *owner = objc_getAssociatedObject(button, &kShortcutsKey);
    if (menu.menu != owner.menu) menu.menu = owner.menu;
    menu.hidden = NO;
    menu.accessibilityLabel = [NSString stringWithFormat:SGL(@"settings.home.layout.shelf_menu", @"Options for %@"), identity];
    return menu;
}

static char kPendingGeometryKey;
static void restyle(UIView *button);

// Encore already observes its label wrappers. Watch geometry on their layers, not the wrappers' layout methods.
@interface SGRPendingHeading : NSObject
@property (nonatomic, weak) UIView *button;
@property (nonatomic, copy) NSSet<CALayer *> *layers;
@property (nonatomic) BOOL queued;
@end

@implementation SGRPendingHeading
- (void)dealloc {
    for (CALayer *layer in _layers) {
        [layer removeObserver:self forKeyPath:@"bounds"];
        [layer removeObserver:self forKeyPath:@"position"];
    }
}
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (_queued) return;
    _queued = YES;
    __weak SGRPendingHeading *weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        SGRPendingHeading *pending = weakSelf;
        UIView *button = pending.button;
        if (!button || objc_getAssociatedObject(button, &kPendingGeometryKey) != pending) return;
        pending.queued = NO;
        restyle(button);
    });
}
@end

static void awaitGeometry(UIView *button, UILabel *title, UILabel *subtitle) {
    NSMutableSet<CALayer *> *layers = [NSMutableSet set];
    for (UIView *line in @[title, subtitle])
        for (UIView *v = line; v && v != button; v = v.superview) [layers addObject:v.layer];
    SGRPendingHeading *pending = objc_getAssociatedObject(button, &kPendingGeometryKey);
    if ([pending.layers isEqualToSet:layers]) return;
    pending = [SGRPendingHeading new];
    pending.button = button;
    pending.layers = layers;
    for (CALayer *layer in layers) {
        [layer addObserver:pending forKeyPath:@"bounds" options:0 context:NULL];
        [layer addObserver:pending forKeyPath:@"position" options:0 context:NULL];
    }
    objc_setAssociatedObject(button, &kPendingGeometryKey, pending, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void restyle(UIView *button) {
    UIView *heading = headingAround(button);
    if (!heading) {
        updateShortcuts(button, nil, nil);
        objc_setAssociatedObject(button, &kPendingGeometryKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    // What the heading names may have changed over the shelf's cards, the cell kept where it is (HomeHeader.x).
    SGRHomeContentChanged(heading);
    // The heading names the shelf (HomeShelves.m). The page's list may have sized the shelf before the heading
    // was in; one switched off, or the one Top picks is to draw, is then measured again now that it is known. The
    // large shelf's heading goes with the band above its cards, unless Show Top picks heading is on (HomeTopPicks.x).
    UIView *shelf = heading.superview;
    while (shelf && ![shelf isKindOfClass:UICollectionView.class]) shelf = shelf.superview;
    NSString *identity = SGRHomeShelfList(shelf) ? SGRHomeShelfIdentity(shelf) : nil;
    if (identity && ![objc_getAssociatedObject(shelf, &kAskedKey) isEqualToString:identity]) {
        SGRHomeNoteShelf(identity);
        BOOL wanted = !SGRHomeInTopPicks(heading) && SGRHomeTopPicksActive() && [identity isEqualToString:SGRHomeTopPicksFrom()];
        if (SGRHomeShelfHidden(identity) || wanted) SGRHomeMeasureAgain(heading);
        objc_setAssociatedObject(shelf, &kAskedKey, identity, OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
    UILabel *mine = objc_getAssociatedObject(button, &kTitleKey);
    UILabel *secondary = objc_getAssociatedObject(button, &kSubtitleKey);
    UILabel *subtitle = nil;
    UILabel *theirs = titleLabelIn(button, mine, secondary, &subtitle);
    SGRHeadingHold *held = objc_getAssociatedObject(button, &kHeldKey);
    CGRect main = theirs ? SGFrameIn(theirs, button) : CGRectZero, sub = subtitle ? SGFrameIn(subtitle, button) : CGRectZero;
    if (subtitle && (CGRectIsEmpty(main) || CGRectIsEmpty(sub) || CGPointEqualToPoint(main.origin, sub.origin))) {
        awaitGeometry(button, theirs, subtitle);
        theirs = subtitle = nil;
    } else if (objc_getAssociatedObject(button, &kPendingGeometryKey)) {
        objc_setAssociatedObject(button, &kPendingGeometryKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    UIView *info = SGRFindByIdentifier(heading, @"Encore.Button.Tertiary", &kInfoKey);
    if (!theirs || !SGShownUnder(info, heading)) info = nil;
    if (held.info && held.info != info && held.shift) {
        CGAffineTransform original = held.info.transform;
        original.tx = 0;
        held.info.transform = original;
    }
    if (held.label != theirs && held.label.alpha == 0) held.label.alpha = 1;
    if (held.subtitle != subtitle && held.subtitle.alpha == 0) held.subtitle.alpha = 1;
    if (!subtitle) secondary.hidden = YES;
    if (!theirs) {
        // A heading between two shelves: nothing to hold the title on until its label has text again.
        mine.hidden = YES;
        ((UIView *)objc_getAssociatedObject(heading, &kShelfMenuKey)).hidden = YES;
        ((UIView *)objc_getAssociatedObject(heading, &kChevronKey)).hidden = YES;
        ((UIGestureRecognizer *)objc_getAssociatedObject(heading, &kTapKey)).enabled = NO;
        if (held.constraints) [NSLayoutConstraint deactivateConstraints:held.constraints];
        objc_setAssociatedObject(button, &kHeldKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        updateShortcuts(button, nil, nil);
        return;
    }
    BOOL added = mine.superview != button || (subtitle && secondary.superview != button);
    BOOL rtl = heading.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    BOOL beside = subtitle && CGRectGetMinY(sub) < CGRectGetMaxY(main) && CGRectGetMaxY(sub) > CGRectGetMinY(main);
    BOOL before = beside ? (CGRectGetMidX(sub) < CGRectGetMidX(main)) != rtl : CGRectGetMidY(sub) < CGRectGetMidY(main);
    BOOL headline = SGRFocus() && SGRHomeInTopPicks(heading) && !subtitle && ![identity hasSuffix:@" …"];
    UIFont *font = SGRFocus() && !subtitle ? SGCategoryCappedFont(headline ? UIFontTextStyleTitle1 : UIFontTextStyleHeadline,
        UIFontWeightBold, UIContentSizeCategoryLarge) : headingFont(heading, subtitle, beside);
    NSString *title = headline && [theirs.text caseInsensitiveCompare:@"Jump back in"] == NSOrderedSame ? SGRHomeGreeting() : theirs.text;
    mine = headingLine(button, &kTitleKey, theirs, title, font, theirs.textColor);
    if (subtitle) secondary = headingLine(button, &kSubtitleKey, subtitle, subtitle.text, subtitle.font, SGRStockSecondary());

    // Whether "Show all" is offered is read off the hidden flags, not off its width: it has none to go by until
    // the layout resolves. Offered, it goes and a chevron after the title stands for it, the whole heading opening
    // what it opens by firing it (showAllTapped), so the destination stays Spotify's own.
    UIView *showAll = SGRFindByIdentifier(heading, @"Components.UI.NavigationButtonHome", &kShowAllKey);
    BOOL offered = showAll && SGShownUnder(showAll, heading);
    BOOL pinned = SGRFocus() && SGRHomeTopPicksActive() && [identity isEqual:SGRHomeTopPicksFrom()];
    BOOL showGlyph = offered || pinned;
    UIImageView *chevron = chevronIn(heading, font);
    if (SGRFocus()) {
        chevron.image = [UIImage systemImageNamed:pinned ? @"pin.fill" : @"chevron.forward"];
        chevron.tintColor = pinned ? SGRAccent() : SGRSecondary();
    }
    if (SGRThemeStyle && button.window) {
        SGRThemePalette *palette = SGRThemeForPage(@"home");
        SGRThemeStyle(mine, palette.primary, nil);
        if (subtitle) SGRThemeStyle(secondary, palette.secondary, nil);
        SGRThemeStyle(chevron, palette.secondary, nil);
    }
    chevron.hidden = !showGlyph;
    if (offered) SGRSuppress(showAll);
    headingTap(heading).enabled = offered;
    // VoiceOver keeps "Show all" as an action of the heading, under Spotify's own name for it.
    NSString *showAllName = offered ? showAll.accessibilityLabel : nil;
    updateShortcuts(button, heading, showAllName);

    UIButton *menu = SGRFocus() ? focusMenu(heading, button, info ? nil : identity) : nil;
    UIView *limit = showGlyph ? chevron : mine;
    // With several intrinsic widths sharing the row, UIKit rounds origin and width separately.
    CGFloat inset = showGlyph || subtitle ? 1 / MAX(1, heading.traitCollection.displayScale) : 0;
    CGFloat width = mine.intrinsicContentSize.width + inset;
    if (showGlyph) width += kChevronGap + chevron.intrinsicContentSize.width;
    if (beside) width += kChevronGap + secondary.intrinsicContentSize.width;
    CGFloat shift = alignInfo(heading, info, beside && before ? subtitle : theirs, width, rtl);
    if (added || held.menu != menu || held.label != theirs || held.limit != limit || held.info != info || held.shift != shift ||
        held.subtitle != subtitle || held.beside != beside || held.before != before || held.rtl != rtl) {
        if (held.constraints) [NSLayoutConstraint deactivateConstraints:held.constraints];
        NSLayoutConstraint *center = [mine.centerYAnchor constraintEqualToAnchor:theirs.centerYAnchor];
        NSMutableArray<NSLayoutConstraint *> *constraints = [NSMutableArray arrayWithArray:@[
            center,
            endLine(limit, heading, info, shift, rtl),
        ]];
        if (!beside || !before) [constraints addObject:startLine(mine, theirs, rtl, inset)];
        if (menu) {
            [constraints addObject:endLine(limit, heading, menu, 0, rtl)];
            if (subtitle) [constraints addObject:endLine(secondary, heading, menu, 0, rtl)];
        }
        if (showGlyph) [constraints addObjectsFromArray:@[
            afterLine(chevron, mine, rtl),
            [chevron.centerYAnchor constraintEqualToAnchor:mine.centerYAnchor],
        ]];
        if (subtitle) {
            // A plain native line is shorter than Title 3. Only a pair needs to share a bounded height.
            center.priority = UILayoutPriorityDefaultHigh - 1;
            [constraints addObjectsFromArray:@[
                [mine.topAnchor constraintGreaterThanOrEqualToAnchor:heading.topAnchor],
                [mine.bottomAnchor constraintLessThanOrEqualToAnchor:heading.bottomAnchor],
            ]];
            if (!beside || before) [constraints addObject:startLine(secondary, subtitle, rtl, inset)];
            [constraints addObject:endLine(secondary, heading, info, shift, rtl)];
            if (beside) {
                [constraints addObject:[secondary.centerYAnchor constraintEqualToAnchor:mine.centerYAnchor]];
                [constraints addObject:before ? afterLine(mine, secondary, rtl) : afterLine(secondary, limit, rtl)];
                NSLayoutConstraint *share = [secondary.widthAnchor constraintEqualToAnchor:mine.widthAnchor];
                share.priority = UILayoutPriorityDefaultLow - 1;
                [constraints addObject:share];
            } else {
                NSLayoutConstraint *captionCenter = [secondary.centerYAnchor constraintEqualToAnchor:subtitle.centerYAnchor];
                captionCenter.priority = UILayoutPriorityDefaultHigh - 2;
                [constraints addObjectsFromArray:@[
                    captionCenter,
                    [secondary.topAnchor constraintGreaterThanOrEqualToAnchor:heading.topAnchor],
                    [secondary.bottomAnchor constraintLessThanOrEqualToAnchor:heading.bottomAnchor],
                    [(before ? secondary : mine).bottomAnchor constraintLessThanOrEqualToAnchor:(before ? mine : secondary).topAnchor],
                ]];
            }
        }
        [NSLayoutConstraint activateConstraints:constraints];
        held = [SGRHeadingHold new];
        held.label = theirs;
        held.limit = limit;
        held.menu = menu;
        held.info = info;
        held.shift = shift;
        held.subtitle = subtitle;
        held.beside = beside;
        held.before = before;
        held.rtl = rtl;
        held.constraints = constraints;
        objc_setAssociatedObject(button, &kHeldKey, held, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(button, &kTriesKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        static dispatch_once_t once;
        dispatch_once(&once, ^{ SGLog(@"redesign home: heading \"%@\" %.0fpt drawn at %.0fpt, held on Spotify's label", theirs.text, theirs.font.pointSize, font.pointSize); });
    }
}

// Looks again once the layout has settled, while the heading has no label with text to hold the title on.
static void restyleWhenReady(UIView *button) {
    if (objc_getAssociatedObject(button, &kHeldKey)) return;
    NSUInteger tries = [objc_getAssociatedObject(button, &kTriesKey) unsignedIntegerValue];
    if (tries >= kTries) return;
    objc_setAssociatedObject(button, &kTriesKey, @(tries + 1), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    dispatch_async(dispatch_get_main_queue(), ^{
        if (button.window) restyle(button);
    });
}

%hook _TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton
- (void)layoutSubviews {
    %orig;
    CFTimeInterval began = SGRHomeProbeBegin();
    restyle((UIView *)self);
    restyleWhenReady((UIView *)self);
    SGRHomeProbeEnd(SGRHomeProbeHeadings, began);
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    SGRequireClasses(@[@"_TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton"]);
}
