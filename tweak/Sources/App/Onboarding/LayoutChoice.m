#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Onboarding.h"
#import "LayoutSamples.inc"
#import "LayoutChoice.inc"

NSArray<NSString *> *SGLayoutChoiceNames(void) {
    return @[SGL(@"settings.home.layout.classic", @"Classic"),
             SGL(@"settings.home.layout.showcase", @"Showcase"),
             SGL(@"settings.home.layout.focus", @"Focus"),
             SGL(@"settings.home.layout.gallery", @"Gallery")];
}

@implementation SGLayoutChoiceController {
    NSArray<SGLayoutSample *> *_samples;
    NSArray<UIButton *> *_options;
    UIImageView *_preview;
    UILabel *_note, *_hint;
    UIScrollView *_strip;
    UIButton *_confirm;
    NSInteger _choice;
    BOOL _reveal;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = SGPageBackground();
    self.view.accessibilityViewIsModal = self.firstLaunch;
    _choice = SGRStoredLayout();
    _samples = layoutSamples();
    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [self.view addSubview:scroll];
    UIStackView *column = [UIStackView new];
    column.axis = UILayoutConstraintAxisVertical;
    column.spacing = 14;
    column.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:column];
    if (self.firstLaunch) {
        UILabel *heading = [UILabel new];
        heading.text = SGL(@"settings.onboarding.look.heading", @"Pick your look.");
        heading.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle1];
        heading.adjustsFontForContentSizeCategory = YES;
        heading.numberOfLines = 0;
        heading.textAlignment = NSTextAlignmentCenter;
        heading.accessibilityTraits |= UIAccessibilityTraitHeader;
        [column addArrangedSubview:heading];
    }
    _preview = [UIImageView new];
    _preview.isAccessibilityElement = YES;
    _preview.accessibilityLabel = SGL(@"settings.home.preview.a11y", @"Preview of Home");
    _preview.accessibilityTraits = UIAccessibilityTraitImage;
    _preview.userInteractionEnabled = YES;
    _preview.layer.cornerRadius = SGCardRadius;
    _preview.clipsToBounds = YES;
    [_preview setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisVertical];
    [_preview setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    [column addArrangedSubview:_preview];
    for (NSNumber *direction in @[@(UISwipeGestureRecognizerDirectionLeft), @(UISwipeGestureRecognizerDirectionRight)]) {
        UISwipeGestureRecognizer *swipe = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(swiped:)];
        swipe.direction = direction.unsignedIntegerValue;
        [_preview addGestureRecognizer:swipe];
    }
    NSArray *names = SGLayoutChoiceNames();
    NSArray *notes = @[SGL(@"settings.home.layout.classic_note", @"Square Top picks and two columns of shortcuts."),
                       SGL(@"settings.home.layout.showcase_note", @"Wide record sleeves and four shortcuts per row."),
                       SGL(@"settings.home.layout.focus_note", @"Glass controls, quick filters and shelves you can pin or hide."),
                       SGL(@"settings.home.layout.gallery_note", @"Large covers with matching captions and quick filters.")];
    NSMutableArray *options = [NSMutableArray array];
    for (NSUInteger i = 0; i < names.count; i++) {
        UIButton *option = [UIButton buttonWithType:UIButtonTypeCustom];
        option.tag = i;
        [option setTitle:names[i] forState:UIControlStateNormal];
        option.accessibilityValue = notes[i];
        option.titleLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
        option.titleLabel.adjustsFontForContentSizeCategory = YES;
        [option setTitleColor:SGGrey() forState:UIControlStateNormal];
        [option setTitleColor:SGAccentMark() forState:UIControlStateSelected];
        [option setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        [option addTarget:self action:@selector(pick:) forControlEvents:UIControlEventTouchUpInside];
        [option.widthAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
        [options addObject:option];
    }
    _options = [options copy];
    _strip = [UIScrollView new];
    _strip.showsHorizontalScrollIndicator = NO;
    _strip.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [column addArrangedSubview:_strip];
    UIStackView *tabs = [[UIStackView alloc] initWithArrangedSubviews:_options];
    tabs.distribution = UIStackViewDistributionEqualSpacing;
    tabs.spacing = 14;
    tabs.translatesAutoresizingMaskIntoConstraints = NO;
    [_strip addSubview:tabs];
    UILayoutGuide *row = _strip.contentLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [tabs.leadingAnchor constraintEqualToAnchor:row.leadingAnchor],
        [tabs.trailingAnchor constraintEqualToAnchor:row.trailingAnchor],
        [tabs.topAnchor constraintEqualToAnchor:row.topAnchor],
        [tabs.bottomAnchor constraintEqualToAnchor:row.bottomAnchor],
        [tabs.widthAnchor constraintGreaterThanOrEqualToAnchor:_strip.frameLayoutGuide.widthAnchor],
        [tabs.heightAnchor constraintEqualToAnchor:_strip.frameLayoutGuide.heightAnchor],
        [tabs.heightAnchor constraintGreaterThanOrEqualToConstant:48],
    ]];
    _note = [UILabel new];
    _note.font = [UIFont preferredFontForTextStyle:UIFontTextStyleCallout];
    _hint = [UILabel new];
    _hint.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    _hint.textColor = SGGrey();
    for (UILabel *label in @[_note, _hint]) {
        label.adjustsFontForContentSizeCategory = YES;
        label.numberOfLines = 0;
        label.textAlignment = NSTextAlignmentCenter;
        [column addArrangedSubview:label];
    }
    _confirm = SGOnboardingButton(SGL(@"common.save", @"Save"));
    [_confirm addTarget:self action:@selector(commitChoice) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_confirm];
    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    UILayoutGuide *frame = scroll.frameLayoutGuide, *content = scroll.contentLayoutGuide;
    NSLayoutConstraint *width = [column.widthAnchor constraintEqualToAnchor:frame.widthAnchor constant:-32];
    width.priority = 999;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
        [scroll.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:_confirm.topAnchor],
        [content.widthAnchor constraintEqualToAnchor:frame.widthAnchor],
        [column.centerXAnchor constraintEqualToAnchor:content.centerXAnchor],
        [column.topAnchor constraintEqualToAnchor:content.topAnchor constant:12],
        [column.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-16],
        width, [column.widthAnchor constraintLessThanOrEqualToConstant:490],
        [_preview.heightAnchor constraintEqualToAnchor:_preview.widthAnchor multiplier:kPreviewHeight / kPreviewWidth],
        [_confirm.centerXAnchor constraintEqualToAnchor:safe.centerXAnchor],
        [_confirm.widthAnchor constraintEqualToAnchor:column.widthAnchor],
        [_confirm.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-12],
    ]];
    [self refresh];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (!_reveal || !_strip.bounds.size.width) return;
    _reveal = NO;
    UIButton *option = _options[_choice];
    [_strip scrollRectToVisible:[option convertRect:option.bounds toView:_strip] animated:NO];
}

- (void)swiped:(UISwipeGestureRecognizer *)swipe {
    BOOL forward = swipe.direction == UISwipeGestureRecognizerDirectionLeft;
    if (self.view.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft) forward = !forward;
    NSInteger next = _choice + (forward ? 1 : -1);
    if ((NSUInteger)next < _options.count) [self pick:_options[next]];
}

- (void)pick:(UIButton *)option {
    if (_choice == option.tag) return;
    _choice = option.tag;
    [self refresh];
}

- (void)refresh {
    _reveal = YES;
    [self.view setNeedsLayout];
    for (UIButton *button in _options) {
        button.selected = button.tag == _choice;
        button.accessibilityTraits = UIAccessibilityTraitButton | (button.selected ? UIAccessibilityTraitSelected : 0);
    }
    _note.text = _options[_choice].accessibilityValue;
    _preview.accessibilityValue = _options[_choice].currentTitle;
    UIImage *image = layoutPreview(_choice, _samples);
    if (!_preview.window || UIAccessibilityIsReduceMotionEnabled()) _preview.image = image;
    else [UIView transitionWithView:_preview duration:0.2 options:UIViewAnimationOptionTransitionCrossDissolve |
          UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
          animations:^{ self->_preview.image = image; } completion:nil];
    NSString *title = SGL(@"common.save", @"Save");
    if (!self.firstLaunch) _hint.text = SGRestartNote;
    else if (self.restartRequired || _choice != SGRLayoutClassic) {
        title = SGL(@"settings.onboarding.restart", @"Restart Spotify");
        _hint.text = SGL(@"settings.layout.reopen", @"Reopen Spotify after it closes to use this layout.");
    } else {
        title = SGL(@"settings.onboarding.start", @"Start listening");
        _hint.text = SGL(@"settings.layout.later", @"You can change this later in Retrine → App layout.");
    }
    UIButtonConfiguration *config = _confirm.configuration;
    config.titleLineBreakMode = NSLineBreakByWordWrapping;
    config.titleAlignment = UIButtonConfigurationTitleAlignmentCenter;
    config.attributedTitle = [[NSAttributedString alloc] initWithString:title attributes:@{
        NSFontAttributeName:SGCategoryCappedFont(UIFontTextStyleBody, UIFontWeightSemibold, UIContentSizeCategoryAccessibilityMedium)
    }];
    _confirm.configuration = config;
    _confirm.accessibilityHint = _hint.text;
}

- (void)commitChoice {
    if (!_confirm.enabled) return;
    _confirm.enabled = NO;
    if (!self.firstLaunch) SGRestartWillChange(SGRKeyHomeLayout, ^id { return @(SGRStoredLayout()); });
    SGSetInt(SGRKeyHomeLayout, _choice);
    if (self.finishTour) self.finishTour(self.restartRequired || _choice != SGRLayoutClassic);
    else if (self.navigationController.viewControllers.count > 1) [self.navigationController popViewControllerAnimated:YES];
    else [self dismissViewControllerAnimated:YES completion:nil];
}
@end

SGLayoutChoiceController *SGLayoutChoicePage(BOOL firstLaunch) {
    SGLayoutChoiceController *picker = [SGLayoutChoiceController new];
    picker.firstLaunch = firstLaunch;
    picker.title = SGL(@"settings.home.layout.title", @"App layout");
    return picker;
}
