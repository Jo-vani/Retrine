// The line over the first row: the merge glyph and the blend's name, read out as the name.
@interface SGRQueueBlendView : UIView
@property (nonatomic, readonly) UILabel *label;
- (void)setInk:(UIColor *)ink;
@end

@implementation SGRQueueBlendView {
    UIImageView *_glyph;
}

- (instancetype)init {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _glyph = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"arrow.triangle.merge"]];
    _glyph.contentMode = UIViewContentModeScaleAspectFit;
    _label = [UILabel new];
    _label.numberOfLines = 0;
    [self addSubview:_glyph];
    [self addSubview:_label];
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitStaticText;
    [self takeFont];
    return self;
}

- (void)setInk:(UIColor *)ink {
    _glyph.tintColor = _label.textColor = ink;
}

- (void)takeFont {
    _label.font = SGCategoryCappedFont(UIFontTextStyleFootnote, UIFontWeightRegular, UIContentSizeCategoryAccessibilityMedium);
    _glyph.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithFont:_label.font];
}

- (void)setText:(NSString *)text {
    _label.text = text;
    self.accessibilityLabel = text;
    [self setNeedsLayout];
}

- (CGFloat)glyphWidth {
    return ceil(_glyph.intrinsicContentSize.width);
}

- (CGFloat)heightForWidth:(CGFloat)width {
    CGFloat text = width - self.layoutMargins.left - self.layoutMargins.right - [self glyphWidth] - kBlendGap;
    return ceil([_label sizeThatFits:CGSizeMake(text, CGFLOAT_MAX)].height) + 2 * kBlendPadding;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat x = self.layoutMargins.left, glyph = [self glyphWidth];
    CGFloat width = self.bounds.size.width - x - self.layoutMargins.right - glyph - kBlendGap;
    CGFloat height = ceil([_label sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height);
    _glyph.frame = CGRectMake(x, kBlendPadding, glyph, _label.font.lineHeight);
    _label.frame = CGRectMake(x + glyph + kBlendGap, kBlendPadding, width, height);
}

- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    [self takeFont];
}

@end

// The Up Next heading and, under it, the blend into the first song. A header view of the table's own kind, so the
// table gives it the margins it gives its own headers (History, Now Playing): the heading and the blend stand where
// their headings do, over the rows' covers.
@interface SGRQueueUpNextHeader : UITableViewHeaderFooterView
@property (nonatomic, readonly) UILabel *title;
@property (nonatomic, readonly) SGRQueueBlendView *blend;
@end

@implementation SGRQueueUpNextHeader

- (instancetype)initWithReuseIdentifier:(NSString *)identifier {
    if (!(self = [super initWithReuseIdentifier:identifier])) return nil;
    _title = [UILabel new];
    _title.text = SGL(@"settings.player.queue.up_next", @"Up Next");
    _title.textColor = SGRSecondary();
    _blend = [SGRQueueBlendView new];
    [self.contentView addSubview:_title];
    [self.contentView addSubview:_blend];
    return self;
}

- (CGFloat)headingHeight {
    return ceil(_title.font.lineHeight) + 2 * kBlendPadding;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    UIView *content = self.contentView;
    UIEdgeInsets margins = content.layoutMargins;
    CGFloat width = content.bounds.size.width;
    _title.frame = CGRectMake(margins.left, kBlendPadding, MAX(0, width - margins.left - margins.right), ceil(_title.font.lineHeight));
    _blend.layoutMargins = UIEdgeInsetsMake(0, margins.left, 0, margins.right);
    _blend.frame = CGRectMake(0, [self headingHeight], width, _blend.hidden ? 0 : [_blend heightForWidth:width]);
}

@end

// A heading of the Music app's queue: its title, the line under it, and the blend into the first song under the first
// heading of the songs to come. Laid out by hand at the player's margin, the heading not pinned (the list is grouped).
@interface SGRQueueMusicHeader : UITableViewHeaderFooterView
@property (nonatomic, readonly) UILabel *title, *subtitle;
@property (nonatomic, readonly) SGRQueueBlendView *blend;
// History's Clear, at the heading's trailing end; hidden on the other headings.
@property (nonatomic, readonly) UIButton *action;
@property (nonatomic, copy) void (^onAction)(void);
- (void)setActionTitle:(NSString *)title;
- (CGFloat)heightForWidth:(CGFloat)width;
@end

@implementation SGRQueueMusicHeader

- (instancetype)initWithReuseIdentifier:(NSString *)identifier {
    if (!(self = [super initWithReuseIdentifier:identifier])) return nil;
    self.backgroundConfiguration = [UIBackgroundConfiguration clearConfiguration];
    _title = [UILabel new];
    _title.textColor = SGRPrimary();
    _subtitle = [UILabel new];
    _subtitle.textColor = SGRSecondary();
    _blend = [SGRQueueBlendView new];
    [_blend setInk:_subtitle.textColor];
    _blend.layoutMargins = UIEdgeInsetsMake(0, SGRPlayerSideMargin, 0, SGRPlayerSideMargin);
    // Its Clear is a plain button with its title only.
    UIButtonConfiguration *clear = [UIButtonConfiguration plainButtonConfiguration];
    clear.baseForegroundColor = SGRPrimary();
    _action = [UIButton buttonWithConfiguration:clear primaryAction:nil];
    _action.hidden = YES;
    [_action addTarget:self action:@selector(acted) forControlEvents:UIControlEventTouchUpInside];
    for (UIView *view in @[_title, _subtitle, _blend, _action]) [self.contentView addSubview:view];
    [self takeFonts];
    return self;
}

- (void)acted {
    if (self.onAction) self.onAction();
}

- (void)setActionTitle:(NSString *)title {
    _action.hidden = !title.length;
    if (!title.length) return;
    UIButtonConfiguration *config = _action.configuration;
    config.title = title;
    _action.configuration = config;
    [self setNeedsLayout];
}

- (void)takeFonts {
    // Its title is Headline and the line under it Footnote, both capped at XXXL.
    _title.font = SGCategoryCappedFont(UIFontTextStyleHeadline, UIFontWeightSemibold, UIContentSizeCategoryExtraExtraExtraLarge);
    _subtitle.font = SGCategoryCappedFont(UIFontTextStyleFootnote, UIFontWeightRegular, UIContentSizeCategoryExtraExtraExtraLarge);
    [self setNeedsLayout];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    [self takeFonts];
}

- (CGFloat)heightForWidth:(CGFloat)width {
    BOOL line = _subtitle.text.length > 0;
    CGFloat height = (line ? kMusicHeadTopWithLine : kMusicHeadTop) + ceil(_title.font.lineHeight) + (line ? kMusicHeadBottomWithLine : kMusicHeadBottom);
    if (line) height += kMusicHeadGap + ceil(_subtitle.font.lineHeight);
    if (_blend.label.text.length) height += [_blend heightForWidth:width];
    return height;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width, inner = MAX(0, width - 2 * SGRPlayerSideMargin);
    CGFloat y = _subtitle.text.length ? kMusicHeadTopWithLine : kMusicHeadTop;
    BOOL rtlAction = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    CGFloat actionWidth = 0;
    if (!_action.hidden) {
        CGSize size = [_action sizeThatFits:CGSizeMake(inner / 2, CGFLOAT_MAX)];
        actionWidth = ceil(size.width);
        CGFloat middle = y + ceil(_title.font.lineHeight) / 2;
        _action.frame = CGRectMake(rtlAction ? SGRPlayerSideMargin : width - SGRPlayerSideMargin - actionWidth,
                                   round(middle - size.height / 2), actionWidth, ceil(size.height));
        actionWidth += kMusicHeadActionGap;
    }
    _title.frame = CGRectMake(SGRPlayerSideMargin + (rtlAction ? actionWidth : 0), y, MAX(0, inner - actionWidth), ceil(_title.font.lineHeight));
    y = CGRectGetMaxY(_title.frame);
    _subtitle.hidden = !_subtitle.text.length;
    if (!_subtitle.hidden) {
        _subtitle.frame = CGRectMake(SGRPlayerSideMargin, y + kMusicHeadGap, inner, ceil(_subtitle.font.lineHeight));
        y = CGRectGetMaxY(_subtitle.frame);
    }
    _blend.hidden = !_blend.label.text.length;
    _blend.layoutMargins = UIEdgeInsetsMake(0, SGRPlayerSideMargin, 0, SGRPlayerSideMargin);
    _blend.frame = CGRectMake(0, y, width, _blend.hidden ? 0 : [_blend heightForWidth:width]);
    BOOL rtl = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    NSTextAlignment alignment = rtl ? NSTextAlignmentRight : NSTextAlignmentLeft;
    _title.textAlignment = _subtitle.textAlignment = alignment;
}

@end

// What a row shows, so a report that changed nothing in the list leaves it alone.
static NSArray<NSString *> *signatureOf(NSArray<SPTPlayerTrack *> *tracks) {
    NSMutableArray<NSString *> *signature = [NSMutableArray arrayWithCapacity:tracks.count];
    for (SPTPlayerTrack *track in tracks) {
        [signature addObject:[NSString stringWithFormat:@"%@\t%@\t%@\t%@\t%ld", trackIdentity(track), SGURIString(track.URI), track.trackTitle, track.artistName ?: @"", (long)trackBadge(track)]];
    }
    return signature;
}

#ifndef __IPHONE_17_0
// UIKit calls it from iOS 13 on (back-deployed); the iOS 16.5 SDK the tweak builds with does not declare it.
@interface UIViewController (SGRIsAppearing)
- (void)viewIsAppearing:(BOOL)animated;
@end
#endif

@interface SGRQueueCutMask : CAGradientLayer
@property (nonatomic) BOOL hasCut;
@property (nonatomic) CGFloat cutStart, cutEnd;
@end
@implementation SGRQueueCutMask
@end

@class SGRQueueToggle;

@interface SGRQueueAttachedTable : UITableView <SGLyricsPiPPinchExcluded>
@property (nonatomic, copy) void (^visibilityChanged)(void);
@end

@implementation SGRQueueAttachedTable
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (self.visibilityChanged) self.visibilityChanged();
}

- (void)setHidden:(BOOL)hidden {
    BOOL changed = self.hidden != hidden;
    [super setHidden:hidden];
    if (changed && self.visibilityChanged) self.visibilityChanged();
}
@end

static BOOL queueViewIsVisible(UIView *view) {
    if (!view.window || !SGRArtworkAppIsActive()) return NO;
    for (; view; view = view.superview) {
        if (view.hidden) return NO;
    }
    return YES;
}

// A queue report can replace the touched cell before UIKit begins reordering it. Decide who owns the
// pull at touch-down, while the original grip is still known; UIKit still receives the grip's touches.
@interface SGRQueueGripTouch : UIGestureRecognizer
@end

@implementation SGRQueueGripTouch
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    for (UIView *v = touches.anyObject.view; v && v != self.view; v = v.superview) {
        if ([NSStringFromClass(v.class) containsString:@"Reorder"]) {
            self.state = UIGestureRecognizerStateRecognized;
            return;
        }
    }
    self.state = UIGestureRecognizerStateFailed;
}

- (BOOL)shouldBeRequiredToFailByGestureRecognizer:(UIGestureRecognizer *)other {
    if (other == ((UITableView *)self.view).panGestureRecognizer) return YES;
    return [other isKindOfClass:UIPanGestureRecognizer.class] && other.view &&
        [self.view.superview isDescendantOfView:other.view];
}

- (BOOL)canPreventGestureRecognizer:(UIGestureRecognizer *)other { return NO; }
@end

// The NPV list pan feeds scrollPanAction: (handleCollapsePan: on regular), but the overlay
// also has a standalone dismiss/collapse pan. Present/expand belongs to the same delegate.
@interface SGRQueuePlayerPanBoundary : UIGestureRecognizer
@end
@implementation SGRQueuePlayerPanBoundary
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    self.state = UIGestureRecognizerStateRecognized;
}

- (BOOL)shouldBeRequiredToFailByGestureRecognizer:(UIGestureRecognizer *)other {
    if (![other isKindOfClass:UIPanGestureRecognizer.class] || !other.view ||
        ![self.view.superview isDescendantOfView:other.view]) return NO;
    UIScrollView *list = (UIScrollView *)other.view;
    if ([list isKindOfClass:UICollectionView.class] && other == list.panGestureRecognizer &&
        [list.accessibilityIdentifier isEqualToString:@"scrolling_npv_collection_view_accessibility_identifier"]) return YES;

    id coordinator = other.delegate;
    Class cls = object_getClass(coordinator);
    if (!cls) return NO;
    const char *slot;
    if (cls == objc_getClass("_TtC19MainUI_TabBarUIImpl25CompactGestureCoordinator") ||
        cls == objc_getClass("_TtC19MainUI_TabBarUIImpl28DuoDismissGestureCoordinator"))
        slot = "$__lazy_storage_$_dismissPanGesture";
    else if (cls == objc_getClass("_TtC19MainUI_TabBarUIImpl18GestureCoordinator"))
        slot = "$__lazy_storage_$_collapsePanGesture";
    else return NO;
    Ivar pan = class_getInstanceVariable(cls, slot);
    const char *type = pan ? ivar_getTypeEncoding(pan) : NULL;
    if (!type) return NO;
    if (*type == '@') return object_getIvar(coordinator, pan) == other;
    if (*type) return NO;

    // Swift's untyped slot can be compared by identity, not retained as an Objective-C object.
    const void *value;
    ptrdiff_t offset = ivar_getOffset(pan);
    size_t size = class_getInstanceSize(cls);
    if (offset < 0 || size < sizeof(value) || (size_t)offset > size - sizeof(value)) return NO;
    memcpy(&value, (const uint8_t *)(__bridge const void *)coordinator + offset, sizeof(value));
    return value == (__bridge const void *)other;
}

- (BOOL)canPreventGestureRecognizer:(UIGestureRecognizer *)other { return NO; }
@end

// The Music app's queue table: gripping a song's reorder control starts a drag at once rather than waiting through
// UIScrollView's 150 ms touch delay (where a quick drag on iPad or inside Spotify's outer player scroll view turned
// into scrolling instead of moving the row), while drags starting on the toggles or Clear still scroll the list.
@interface SGRQueueTableView : SGRQueueAttachedTable
@end

@implementation SGRQueueTableView {
    NSHashTable<UIScrollView *> *_outerDelays;
}

- (instancetype)initWithFrame:(CGRect)frame style:(UITableViewStyle)style {
    if (!(self = [super initWithFrame:frame style:style])) return nil;
    self.delaysContentTouches = NO;
    self.alwaysBounceVertical = YES;
    self.dragInteractionEnabled = NO;
    SGRQueueGripTouch *grip = [[SGRQueueGripTouch alloc] initWithTarget:nil action:nil];
    grip.cancelsTouchesInView = NO;
    grip.delaysTouchesEnded = NO;
    [self addGestureRecognizer:grip];
    SGRQueuePlayerPanBoundary *boundary = [[SGRQueuePlayerPanBoundary alloc] initWithTarget:nil action:nil];
    boundary.cancelsTouchesInView = NO;
    boundary.delaysTouchesEnded = NO;
    [self addGestureRecognizer:boundary];
    return self;
}

- (void)dealloc {
    [self restoreOuterDelays];
}

- (BOOL)touchesShouldCancelInContentView:(UIView *)view {
    if ([view isKindOfClass:UIButton.class] || [view isKindOfClass:NSClassFromString(@"SGRQueueToggle")]) return YES;
    return [super touchesShouldCancelInContentView:view];
}

- (void)restoreOuterDelays {
    for (UIScrollView *scroll in _outerDelays) scroll.delaysContentTouches = YES;
    [_outerDelays removeAllObjects];
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self restoreOuterDelays];
    if (!self.window) return;
    if (!_outerDelays) _outerDelays = [NSHashTable weakObjectsHashTable];
    for (UIView *v = self.superview; v; v = v.superview) {
        if (![v isKindOfClass:UIScrollView.class]) continue;
        UIScrollView *scroll = (UIScrollView *)v;
        if (!scroll.delaysContentTouches) continue;
        scroll.delaysContentTouches = NO;
        [_outerDelays addObject:scroll];
    }
}

@end
