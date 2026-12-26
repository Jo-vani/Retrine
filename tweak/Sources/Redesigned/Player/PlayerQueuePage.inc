#pragma mark - the Music app's toggles

// The toggles over the Music app's queue, the way it draws its buttons: equal widths 13 pt
// apart, each a capsule. Off, the capsule is the label color at 0.08 with the glyph in the label color; on, the capsule is
// the label color at 0.45 with the glyph cut out of it, so the backdrop shows through.
// One the player cannot change (its state unknown to it) keeps the faint capsule and its glyph goes to 0.08, 0.15 under
// Increase Contrast. The glyph is the Callout font's, regular, at the medium scale, its text size capped at XXXL.
static const CGFloat kToggleGap = 13;
static const CGFloat kToggleOnAlpha = 0.45, kToggleOffAlpha = 0.08;
static const CGFloat kToggleDisabledGlyph = 0.08, kToggleDisabledGlyphContrast = 0.15;
// The list fades toward the progress bar under it. Not at its top: the toggles are held there, unfaded, and the rows go
// out of sight under them (placePins). Measured on the Music app's player (402 pt wide, 2026-11-26): its last row is still
// seen down to the bar, fading over about the last 16 pt; 24 here took the rows out of sight well over the bar.
static const CGFloat kListFadeTop = 0, kListFadeBottom = 16;

// AutoMix's glyph, drawn here in the Music app's way (its transitions button: two strokes crossing as one song blends
// into the next, the one coming in over the one going out, which is fainter). No SF Symbol draws it; a template image,
// so it takes the toggle's color and is cut out of the lit capsule like a symbol.
static const CGFloat kMixGlyphWidth = 17, kMixGlyphHeight = 12, kMixStroke = 2.2, kMixGoingAlpha = 0.55;

static UIImage *mixGlyph(void) {
    CGSize size = CGSizeMake(kMixGlyphWidth, kMixGlyphHeight);
    UIImage *image = [[[UIGraphicsImageRenderer alloc] initWithSize:size] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGFloat inset = kMixStroke / 2, left = inset, right = size.width - inset, top = inset, bottom = size.height - inset;
        CGFloat mid = size.width / 2;
        // Each stroke leaves its end level and turns through the middle, an S on its side.
        UIBezierPath *going = [UIBezierPath bezierPath];
        [going moveToPoint:CGPointMake(left, top)];
        [going addCurveToPoint:CGPointMake(right, bottom) controlPoint1:CGPointMake(mid, top) controlPoint2:CGPointMake(mid, bottom)];
        UIBezierPath *coming = [UIBezierPath bezierPath];
        [coming moveToPoint:CGPointMake(left, bottom)];
        [coming addCurveToPoint:CGPointMake(right, top) controlPoint1:CGPointMake(mid, bottom) controlPoint2:CGPointMake(mid, top)];
        for (UIBezierPath *path in @[going, coming]) {
            path.lineWidth = kMixStroke;
            path.lineCapStyle = kCGLineCapRound;
        }
        [[UIColor colorWithWhite:0 alpha:kMixGoingAlpha] setStroke];
        [going stroke];
        // The one coming in is drawn over a gap cut in the one going out, so the two read apart where they cross.
        CGContextSetBlendMode(context.CGContext, kCGBlendModeClear);
        UIBezierPath *gap = [coming copy];
        gap.lineWidth = kMixStroke * 2;
        [gap stroke];
        CGContextSetBlendMode(context.CGContext, kCGBlendModeNormal);
        [UIColor.blackColor setStroke];
        [coming stroke];
    }];
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

@interface SGRQueueToggle : UIControl
@property (nonatomic, copy) NSString *symbol;
// Drawn in place of a symbol (AutoMix's glyph); the symbol is then only a name for the drawing.
@property (nonatomic, strong) UIImage *drawnGlyph;
// A tap opens this menu instead of calling onTap (the sleep timer's).
@property (nonatomic, copy) UIMenu *(^menu)(void);
@property (nonatomic) BOOL on;
@property (nonatomic, copy) void (^onTap)(void);
- (void)setOn:(BOOL)on animated:(BOOL)animated;
@end

@implementation SGRQueueToggle {
    UIImageView *_plate;
    SGRGlyphView *_glyph;
    NSArray *_drawn;
}

- (instancetype)initWithSymbol:(NSString *)symbol title:(NSString *)title {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _symbol = [symbol copy];
    _plate = [UIImageView new];
    _plate.userInteractionEnabled = NO;
    UIFont *font = SGCategoryCappedFont(UIFontTextStyleCallout, UIFontWeightRegular, UIContentSizeCategoryExtraExtraExtraLarge);
    _glyph = [[SGRGlyphView alloc] initWithSymbol:symbol pointSize:font.pointSize weight:UIImageSymbolWeightRegular];
    _glyph.tintColor = SGRPrimary();
    [self addSubview:_plate];
    [self addSubview:_glyph];
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = title;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    self.showsLargeContentViewer = YES;
    self.largeContentTitle = title;
    self.largeContentImage = _glyph.image;
    [self addInteraction:[UILargeContentViewerInteraction new]];
    [self addTarget:self action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
    return self;
}

- (void)tapped {
    if (self.onTap) self.onTap();
}

- (void)setSymbol:(NSString *)symbol {
    if ([symbol isEqualToString:_symbol]) return;
    _symbol = [symbol copy];
    [_glyph setSymbol:symbol animated:self.window != nil];
    self.largeContentImage = _glyph.image;
    [self setNeedsLayout];
}

- (void)setMenu:(UIMenu *(^)(void))menu {
    _menu = [menu copy];
    self.contextMenuInteractionEnabled = menu != nil;
    self.showsMenuAsPrimaryAction = menu != nil;
}

- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)interaction
                        configurationForMenuAtLocation:(CGPoint)location {
    UIMenu *(^menu)(void) = self.menu;
    if (!menu) return nil;
    return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil
                                                    actionProvider:^UIMenu *(NSArray<UIMenuElement *> *suggested) { return menu(); }];
}

- (void)setDrawnGlyph:(UIImage *)drawnGlyph {
    _drawnGlyph = drawnGlyph;
    _glyph.image = drawnGlyph;
    self.largeContentImage = drawnGlyph;
    _drawn = nil;
    [self setNeedsLayout];
}

- (void)setOn:(BOOL)on {
    [self setOn:on animated:NO];
}

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    if (on == _on) return;
    _on = on;
    self.accessibilityTraits = UIAccessibilityTraitButton | (on ? UIAccessibilityTraitSelected : 0) | (self.enabled ? 0 : UIAccessibilityTraitNotEnabled);
    if (!animated || SGRReduceMotion() || !self.window) {
        [self setNeedsLayout];
        return;
    }
    [UIView transitionWithView:self duration:SGRCrossfade options:UIViewAnimationOptionTransitionCrossDissolve | UIViewAnimationOptionAllowUserInteraction
                    animations:^{ [self setNeedsLayout]; [self layoutIfNeeded]; } completion:nil];
}

// Pressed, the toggle dims to 0.6 as the Music app's buttons do.
- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    CGFloat alpha = highlighted && self.enabled ? 0.6 : 1;
    SGRAnimate(highlighted ? SGRMotionRespond : SGRMotionFade, ^{ self.alpha = alpha; }, nil);
}

- (void)setEnabled:(BOOL)enabled {
    BOOL changed = enabled != self.enabled;
    [super setEnabled:enabled];
    self.accessibilityTraits = (self.accessibilityTraits & ~UIAccessibilityTraitNotEnabled) | (enabled ? 0 : UIAccessibilityTraitNotEnabled);
    if (!changed) return;
    if (!self.window || SGRReduceMotion()) {
        [self setNeedsLayout];
        return;
    }
    [UIView transitionWithView:self duration:SGRCrossfade options:UIViewAnimationOptionTransitionCrossDissolve | UIViewAnimationOptionAllowUserInteraction
                    animations:^{ [self setNeedsLayout]; [self layoutIfNeeded]; } completion:nil];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    [self setNeedsLayout];
}

// The capsule as an image: its fill, and while on, the glyph's shape out of it.
- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect bounds = self.bounds;
    _plate.frame = bounds;
    [_glyph sizeToFit];
    _glyph.center = CGPointMake(CGRectGetMidX(bounds), CGRectGetMidY(bounds));
    BOOL on = _on && self.enabled;
    UIColor *label = SGRPrimary();
    _glyph.tintColor = on ? UIColor.clearColor
                     : self.enabled ? label
                     : [label colorWithAlphaComponent:SGRIncreaseContrast() ? kToggleDisabledGlyphContrast : kToggleDisabledGlyph];
    CGFloat alpha = on ? kToggleOnAlpha : kToggleOffAlpha;
    NSArray *drawn = @[NSStringFromCGSize(bounds.size), _symbol ?: @"", @(on), @(alpha), @(self.traitCollection.displayScale)];
    if ([drawn isEqual:_drawn] || bounds.size.width < 1 || bounds.size.height < 1) return;
    _drawn = drawn;
    UIImage *glyph = on ? [_glyph.image imageWithTintColor:UIColor.blackColor renderingMode:UIImageRenderingModeAlwaysOriginal] : nil;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat formatForTraitCollection:self.traitCollection];
    _plate.image = [[[UIGraphicsImageRenderer alloc] initWithSize:bounds.size format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [[label colorWithAlphaComponent:alpha] setFill];
        [[UIBezierPath bezierPathWithRoundedRect:(CGRect){CGPointZero, bounds.size} cornerRadius:bounds.size.height / 2] fill];
        if (!glyph) return;
        // drawInRect:blendMode:alpha:, not drawInRect:, which draws in the normal mode whatever the context's is.
        CGSize size = glyph.size;
        [glyph drawInRect:CGRectMake((bounds.size.width - size.width) / 2, (bounds.size.height - size.height) / 2, size.width, size.height)
                blendMode:kCGBlendModeDestinationOut alpha:1];
    }];
}

@end

#pragma mark - the Music app's page

@interface SGRPlayerQueuePageController : UIViewController <SGPlayerStateObserver>
- (void)setHeadHeight:(CGFloat)height scrolled:(void (^)(CGFloat shift))scrolled;
- (void)pageVisibilityChanged;
@end

// Global AutoMix toggle state: reflects Spotify's own Playback transitions once read, so turning both Automix and
// Crossfade off in Spotify's Playback settings turns the queue's toggle off too.
static BOOL mixToggleActive(void) {
    if (!SGFlag(SGKeyAutoMix, NO)) return NO;
    SGTransitionSettings settings;
    if (!SGTransitionSettingsRead(&settings)) return YES;
    return settings.automix || (settings.crossfade && settings.milliseconds > 0);
}

@interface SGRQueuePageView : UIView <SGLyricsPiPPinchExcluded>
@property (nonatomic, copy) void (^visibilityChanged)(void);
@end

@implementation SGRQueuePageView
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

@implementation SGRPlayerQueuePageController {
    CGFloat _headHeight;
    void (^_scrolled)(CGFloat shift);
    SGRQueueToggle *_shuffle, *_repeat, *_sleep, *_mix;
    UIStackView *_toggles;
    UIView *_holder;
    CAGradientLayer *_fade;
    SGRPlayerQueueController *_list;
    CGRect _keyboardScreenFrame;
    BOOL _needsOptionsSync;
}

- (void)loadView {
    SGRQueuePageView *view = [SGRQueuePageView new];
    __weak typeof(self) weakSelf = self;
    view.visibilityChanged = ^{ [weakSelf pageVisibilityChanged]; };
    self.view = view;
}

- (void)pageVisibilityChanged {
    [_list updateQueueVisibility];
    if (queueViewIsVisible(self.viewIfLoaded)) [self syncOptionsIfNeeded];
    else {
        _needsOptionsSync = YES;
        _keyboardScreenFrame = CGRectZero;
        [self.viewIfLoaded setNeedsLayout];
    }
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.clearColor;
    self.view.accessibilityIdentifier = @"retrine.player.queue.page";
    _shuffle = [[SGRQueueToggle alloc] initWithSymbol:@"shuffle" title:SGL(@"settings.player.ipad.shuffle", @"Shuffle")];
    _shuffle.onTap = ^{ SGRPlayerToggleShuffle(); };
    _repeat = [[SGRQueueToggle alloc] initWithSymbol:@"repeat" title:SGL(@"settings.player.ipad.repeat", @"Repeat")];
    _repeat.onTap = ^{
        SGPlayerAdvanceRepeat((id<SPTPlayer>)SGPlayer(), SGPlayerState().options);
    };
    __weak typeof(self) weakSelf = self;
    // The Music app's third is Autoplay, which Spotify keeps in its core settings with no call an app's code can make
    // (player.autoplay, read and written only inside its Swift settings). In its place Retrine's own control of what plays
    // on: the sleep timer (Shared/Player/SleepTimer.h), on while one is set, its choices in a menu.
    _sleep = [[SGRQueueToggle alloc] initWithSymbol:@"moon.zzz" title:SGL(@"settings.player.queue.sleep", @"Sleep Timer")];
    _sleep.menu = ^UIMenu *{ return [weakSelf sleepMenu]; };
    // The Music app's fourth, its transitions button: AutoMix, the switch Mod Settings > AutoMix has.
    _mix = [[SGRQueueToggle alloc] initWithSymbol:@"automix" title:SGL(@"settings.automix.title", @"AutoMix")];
    _mix.drawnGlyph = mixGlyph();
    _mix.onTap = ^{
        BOOL on = !mixToggleActive();
        SGSetEnabled(SGKeyAutoMix, on);
        SGAutoMixApply(on);
        [weakSelf showOptions:YES];
    };
    _toggles = [[UIStackView alloc] initWithArrangedSubviews:@[_shuffle, _repeat, _sleep, _mix]];
    _toggles.axis = UILayoutConstraintAxisHorizontal;
    _toggles.distribution = UIStackViewDistributionFillEqually;
    _toggles.spacing = kToggleGap;
    _holder = [UIView new];
    _fade = [CAGradientLayer layer];
    _fade.colors = @[(id)UIColor.clearColor.CGColor, (id)UIColor.blackColor.CGColor, (id)UIColor.blackColor.CGColor, (id)UIColor.clearColor.CGColor];
    _holder.layer.mask = _fade;
    _list = [[SGRPlayerQueueController alloc] initMusicStyle];
    // The toggles ride in the list, under the room the player's thumbnail and title stand in.
    _list.controls = _toggles;
    _list.visibilityChanged = ^{ [weakSelf syncOptionsIfNeeded]; };
    _list.headHeight = _headHeight;
    _list.scrolled = _scrolled;
    [self addChildViewController:_list];
    [_holder addSubview:_list.view];
    [_list didMoveToParentViewController:self];
    [self.view addSubview:_holder];
    [self.view addSubview:_list.searchBar];
    [self showOptions:NO];
    SGAddPlayerStateObserver(self);
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserver:self selector:@selector(transitionsChanged) name:SGTransitionSettingsDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(resumeOptions) name:UIApplicationDidBecomeActiveNotification object:nil];
    [center addObserver:self selector:@selector(keyboardChanged:) name:UIKeyboardWillChangeFrameNotification object:nil];
    [center addObserver:self selector:@selector(keyboardChanged:) name:UIKeyboardWillHideNotification object:nil];
}

- (void)keyboardChanged:(NSNotification *)note {
    UIView *view = self.viewIfLoaded;
    if (!view.window || ([note.object isKindOfClass:UIScreen.class] && note.object != view.window.screen)) return;
    NSDictionary *info = note.userInfo;
    _keyboardScreenFrame = [note.name isEqual:UIKeyboardWillHideNotification] ? CGRectZero :
        [info[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    [view setNeedsLayout];
    UIViewAnimationOptions curve = [info[UIKeyboardAnimationCurveUserInfoKey] unsignedIntegerValue] << 16;
    [UIView animateWithDuration:[info[UIKeyboardAnimationDurationUserInfoKey] doubleValue] delay:0
                        options:curve | UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                     animations:^{ [view layoutIfNeeded]; } completion:nil];
}

- (void)resumeOptions {
    [self showOptions:NO];
}

- (void)syncOptionsIfNeeded {
    if (_needsOptionsSync) [self showOptions:NO];
}

- (void)viewIsAppearing:(BOOL)animated {
    [super viewIsAppearing:animated];
    [self syncOptionsIfNeeded];
}

- (void)transitionsChanged {
    [self showOptions:YES];
}

// The sleep timer's choices, the one set checked: the Live Activity's (Shared/LiveActivity), Off while one is set.
- (UIMenu *)sleepMenu {
    SGSleepTimerMode mode = SGSleepTimerCurrentMode();
    NSUInteger revision = SGSleepTimerRevision();
    NSDate *end = SGSleepTimerEnd();
    __weak typeof(self) weakSelf = self;
    UIAction *(^choice)(NSString *, BOOL, dispatch_block_t) = ^UIAction *(NSString *title, BOOL on, dispatch_block_t apply) {
        UIAction *action = [UIAction actionWithTitle:title image:nil identifier:nil handler:^(UIAction *a) {
            if (revision == SGSleepTimerRevision() && (mode != SGSleepTimerAtTime || SGSleepTimerEnd().timeIntervalSinceNow > 0))
                apply();
            [weakSelf showOptions:YES];
        }];
        action.state = on ? UIMenuElementStateOn : UIMenuElementStateOff;
        return action;
    };
    NSMutableArray<UIMenuElement *> *times = [NSMutableArray array];
    for (NSNumber *minutes in @[@15, @30, @45, @60]) {
        NSString *title = [NSString stringWithFormat:SGL(@"settings.player.queue.sleep.minutes", @"%ld min"), (long)minutes.integerValue];
        [times addObject:choice(title, NO, ^{ SGSetSleepTimer(SGSleepTimerAtTime, minutes.integerValue * 60); })];
    }
    NSArray<UIMenuElement *> *ends = @[
        choice(SGL(@"settings.player.queue.sleep.track", @"End of Song"), mode == SGSleepTimerEndOfTrack, ^{ SGSetSleepTimer(SGSleepTimerEndOfTrack, 0); }),
        choice(SGL(@"settings.player.queue.sleep.album", @"End of Album or Playlist"), mode == SGSleepTimerEndOfAlbum, ^{ SGSetSleepTimer(SGSleepTimerEndOfAlbum, 0); }),
    ];
    NSMutableArray<UIMenuElement *> *children = [NSMutableArray array];
    if (mode != SGSleepTimerOff) {
        UIAction *off = choice(SGL(@"common.off", @"Off"), NO, ^{ SGSetSleepTimer(SGSleepTimerOff, 0); });
        off.attributes = UIMenuElementAttributesDestructive;
        NSMutableArray *active = [NSMutableArray array];
        if (end.timeIntervalSinceNow > 0) {
            NSInteger minutes = 15;
            NSString *label = [NSString stringWithFormat:SGL(@"settings.player.queue.sleep.extend", @"+%ld min"), (long)minutes];
            UIAction *extend = choice(label, NO, ^{ SGSleepTimerAdd(minutes * 60); });
            NSString *time = [NSDateFormatter localizedStringFromDate:end dateStyle:NSDateFormatterNoStyle timeStyle:NSDateFormatterShortStyle];
            extend.subtitle = [NSString stringWithFormat:SGL(@"settings.player.queue.sleep.deadline", @"Stops at %@"), time];
            [active addObject:extend];
        }
        [active addObject:off];
        [children addObject:[UIMenu menuWithTitle:@"" image:nil identifier:nil options:UIMenuOptionsDisplayInline children:active]];
    }
    [children addObject:[UIMenu menuWithTitle:@"" image:nil identifier:nil options:UIMenuOptionsDisplayInline children:ends]];
    [children addObject:[UIMenu menuWithTitle:@"" image:nil identifier:nil options:UIMenuOptionsDisplayInline children:times]];
    NSString *title = SGL(@"settings.player.queue.sleep", @"Sleep Timer");
    if (mode == SGSleepTimerAtTime && end) {
        NSDateComponentsFormatter *left = [NSDateComponentsFormatter new];
        left.allowedUnits = NSCalendarUnitHour | NSCalendarUnitMinute;
        left.unitsStyle = NSDateComponentsFormatterUnitsStyleAbbreviated;
        NSString *remaining = [left stringFromTimeInterval:MAX(60, end.timeIntervalSinceNow)];
        if (remaining) title = [NSString stringWithFormat:SGL(@"settings.player.queue.sleep.left", @"Sleep Timer, %@ left"), remaining];
    }
    return [UIMenu menuWithTitle:title children:children];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self syncOptionsIfNeeded];
    CGRect bounds = self.view.bounds;
    CGRect list = bounds;
    CGFloat bottom = CGRectGetMaxY(bounds);
    if (self.view.window && !CGRectIsEmpty(_keyboardScreenFrame)) {
        CGRect keyboard = [self.view convertRect:_keyboardScreenFrame fromCoordinateSpace:self.view.window.screen.coordinateSpace];
        if (CGRectIntersectsRect(bounds, keyboard)) bottom = CGRectGetMinY(keyboard);
    }
    CGFloat searchHeight = _list.searchBar.hidden ? 0 : kQueueSearchHeight;
    list.size.height = MAX(0, bottom - CGRectGetMinY(bounds) - searchHeight);
    _list.searchBar.frame = CGRectMake(CGRectGetMinX(bounds), CGRectGetMaxY(list), bounds.size.width, searchHeight);
    if (!CGRectEqualToRect(_holder.frame, list)) _holder.frame = list;
    _list.view.frame = _holder.bounds;
    CGFloat height = MAX(1, list.size.height);
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _fade.frame = _holder.bounds;
    _fade.locations = @[@0, @(MIN(0.5, kListFadeTop / height)), @(MAX(0.5, 1 - kListFadeBottom / height)), @1];
    [CATransaction commit];
}

void SGRPlayerToggleShuffle(void) {
    id<SPTPlayer> player = (id<SPTPlayer>)SGPlayer();
    if ([player respondsToSelector:@selector(setShufflingContext:)]) [player setShufflingContext:!SGPlayerState().options.shufflingContext];
}

BOOL SGRPlayerCanShuffle(SPTPlayerState *state) {
    return state.track && !SGPlayerRestricted(state, @"disallowTogglingShuffle");
}

BOOL SGRPlayerCanRepeat(SPTPlayerState *state) {
    // Repeat goes off, then the context, then the song: usable while any step of it is.
    return state.track && !(SGPlayerRestricted(state, @"disallowTogglingRepeatContext") && SGPlayerRestricted(state, @"disallowTogglingRepeatTrack"));
}

// Shuffle and repeat as the player reports them, repeat with its 1 while it repeats the song; AutoMix as its switch is,
// only for an account that has it. Dimmed with nothing to play, or where Spotify does not allow the change, the way the
// Music app dims a toggle it cannot use.
- (void)showOptions:(BOOL)animated {
    if (!queueViewIsVisible(self.viewIfLoaded)) {
        _needsOptionsSync = YES;
        return;
    }
    _needsOptionsSync = NO;
    SPTPlayerState *state = SGPlayerState();
    SPTPlayerOptions *options = state.options;
    BOOL track = options.repeatingTrack, context = options.repeatingContext;
    animated = animated && self.view.window;
    [_shuffle setOn:options.shufflingContext animated:animated];
    [_repeat setOn:track || context animated:animated];
    _repeat.symbol = track ? @"repeat.1" : @"repeat";
    NSString *on = SGL(@"common.on", @"On"), *off = SGL(@"common.off", @"Off");
    _shuffle.accessibilityValue = options.shufflingContext ? on : off;
    _repeat.accessibilityValue = track ? SGL(@"settings.player.ipad.repeat.one", @"One") : context ? SGL(@"settings.player.ipad.repeat.all", @"All") : off;
    BOOL sleeping = SGSleepTimerCurrentMode() != SGSleepTimerOff;
    [_sleep setOn:sleeping animated:animated];
    _sleep.accessibilityValue = sleeping ? on : off;
    BOOL mix = mixToggleActive();
    [_mix setOn:mix animated:animated];
    _mix.accessibilityValue = mix ? on : off;
    BOOL mixShown = SGAutoMixAccountAllows();
    if (_mix.hidden == mixShown) _mix.hidden = !mixShown;
    BOOL shuffles = SGRPlayerCanShuffle(state), repeats = SGRPlayerCanRepeat(state);
    if (_shuffle.enabled != shuffles) _shuffle.enabled = shuffles;
    if (_repeat.enabled != repeats) _repeat.enabled = repeats;
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    [self showOptions:YES];
}

// Repeat is not among what a change is reported for: every report is looked at.
- (void)playerStateDidReport:(SPTPlayerState *)state {
    [self showOptions:YES];
}

- (void)setHeadHeight:(CGFloat)height scrolled:(void (^)(CGFloat shift))scrolled {
    _headHeight = height;
    _scrolled = [scrolled copy];
    if (!self.isViewLoaded) return;
    _list.scrolled = _scrolled;
    _list.headHeight = height;
    // The page opens, or turns from the lines, at rest: the thumbnail and title over the toggles where they were placed.
    [_list goToRest];
}

@end
