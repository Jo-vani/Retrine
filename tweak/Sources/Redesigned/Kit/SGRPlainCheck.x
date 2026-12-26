// The add button's glyph: Saved mark (Appearance), Spotify's circled tick on a saved song swapped for a plain
// checkmark, filled dot or filled heart in the accent, and Add button (the Player page), the player's button as a star or a heart,
// outlined until the song is saved and filled in the accent once it is, or as Spotify's own whatever Saved mark is. In
// the player the add style wins (SGRAddGlyphFor, SGRRefinements.h).
//
// The Add button (id=Components.UI.AddToButton, a UIButton) draws its state with a Lottie animation in a
// StateMicroInteractionView<AddToButtonState> (trees: player 1434-1436, the rows' buttons the same): a plus when the
// song is not saved, an accent circle with a tick when it is. Spotify marks a saved song's button selected ("Added to
// playlist"), so the button's own selected state tells which. Where a glyph of the Kit's stands in, the animation
// goes transparent; Plain checkmark also replaces the unsaved circle with a plus. The button stays Spotify's: its action, its
// selected state, its size and its accessibility; the glyph takes no touches and is no element. A disabled player's
// button goes back to Spotify's own glyph, which shows it disabled, and gets the star or the heart again once enabled.
//
// The player's button is the one inside the information unit's view, which answers to the unit as its next
// responder (PlayerLyrics.x finds the units the same way).
#import <dlfcn.h>
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "SGRKit.h"
#import "SGRAddChoice.h"

static const CGFloat kRowSize = 16, kCardSize = 22, kPlayerSize = 24;
static const CGFloat kDotSize = 10, kSavedHeartSize = 18, kStarSize = 22;
static const CGFloat kSearchHeartOpticalDrop = 1;
static char kGlyphKey, kAnimationKey, kIconKey, kSavedKey, kSymbolKey, kSizeKey, kTouchedKey;
static const CFTimeInterval kAnswerTime = 2;

SGRSavedMark SGRSavedMarkChosen(void) {
    static SGRSavedMark mark;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ mark = SGRSavedMarkFrom(SGInt(SGRKeySavedMark, -1), SGHidden(SGRKeyPlainCheck)); });
    return mark;
}

BOOL SGRPlainCheckOn(void) {
    return SGRSavedMarkChosen() == SGRSavedMarkPlainCheck;
}

SGRPlayerAddStyle SGRPlayerAddStyleChosen(void) {
    static SGRPlayerAddStyle style;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ style = SGRPreferredAddStyle(); });
    return style;
}

BOOL SGRStarAddOn(void) {
    return SGRPlayerAddStyleChosen() != SGRPlayerAddStyleOff;
}

static BOOL inPlayer(UIView *button) {
    for (UIView *view = button; view; view = view.superview) {
        UIResponder *next = view.nextResponder;
        if (![next isKindOfClass:UIViewController.class]) continue;
        NSString *name = NSStringFromClass(next.class);
        if ([name hasSuffix:@"InformationElementsUnit"] || [name hasSuffix:@"DJMInformationUnitViewController"]) return YES;
    }
    return NO;
}

static UIImage *imageOf(SGRAddGlyph glyph) {
    BOOL dot = glyph == SGRAddGlyphDot;
    BOOL savedHeart = glyph == SGRAddGlyphSavedHeart;
    UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:dot ? kDotSize : savedHeart ? kSavedHeartSize : kStarSize
                                                                                                 weight:UIImageSymbolWeightMedium];
    NSString *name = dot ? @"circle.fill"
                   : glyph == SGRAddGlyphStarFilled ? @"star.fill" : glyph == SGRAddGlyphStarOutline ? @"star"
                   : (savedHeart || glyph == SGRAddGlyphHeartFilled) ? @"heart.fill" : @"heart";
    return [UIImage systemImageNamed:name withConfiguration:configuration];
}

static UIView *animationIn(UIView *button) {
    static Class lottie;
    if (!lottie) lottie = NSClassFromString(@"Lottie.LottieAnimationView");
    if (!lottie) return nil;
    return SGFindRemembered(button, &kAnimationKey, ^BOOL(UIView *view) {
        return [view isKindOfClass:lottie];
    });
}

// Spotify's animation is 42 pt in a row, 56 on a card and 75 in the player.
static CGFloat sizeForAnimation(CGFloat width) {
    return width < 50 ? kRowSize : width < 65 ? kCardSize : kPlayerSize;
}

static UIColor *restColor(CGFloat size) {
    return size <= kRowSize ? SGRSecondary() : SGRPrimary();
}

static UIImageView *glyphOver(UIView *button, NSString *symbol, CGFloat size) {
    UIImageView *glyph = objc_getAssociatedObject(button, &kGlyphKey);
    if (!glyph) {
        glyph = [[UIImageView alloc] initWithFrame:button.bounds];
        glyph.tintColor = restColor(size);
        glyph.contentMode = UIViewContentModeCenter;
        glyph.userInteractionEnabled = NO;
        glyph.isAccessibilityElement = NO;
        objc_setAssociatedObject(button, &kGlyphKey, glyph, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (objc_getAssociatedObject(glyph, &kSymbolKey) != symbol || [objc_getAssociatedObject(glyph, &kSizeKey) doubleValue] != size || !glyph.image) {
        UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:size weight:UIImageSymbolWeightBold];
        glyph.image = [UIImage systemImageNamed:symbol withConfiguration:configuration];
        objc_setAssociatedObject(glyph, &kSymbolKey, symbol, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(glyph, &kSizeKey, @(size), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (glyph.superview != button) [button addSubview:glyph];
    if (!CGRectEqualToRect(glyph.frame, button.bounds)) glyph.frame = button.bounds;
    glyph.alpha = 1;
    return glyph;
}

void SGRBounceCheck(UIImageView *check) {
    if (SGRReduceMotion() || !check.window) return;
    if (@available(iOS 17.0, *)) {
        [check addSymbolEffect:[NSSymbolBounceEffect bounceUpEffect]];
        return;
    }
    check.transform = CGAffineTransformMakeScale(0.7, 0.7);
    [UIView animateWithDuration:0.45 delay:0 usingSpringWithDamping:0.45 initialSpringVelocity:0
                        options:UIViewAnimationOptionAllowUserInteraction animations:^{ check.transform = CGAffineTransformIdentity; } completion:nil];
}

// Changing songs and reusing a row also change selected state, without a tap.
static void noteTouches(UIControl *button) {
    if (objc_getAssociatedObject(button, &kTouchedKey)) return;
    objc_setAssociatedObject(button, &kTouchedKey, @0, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIControl *weakButton = button;
    [button addAction:[UIAction actionWithHandler:^(UIAction *action) {
        UIControl *touched = weakButton;
        if (touched) objc_setAssociatedObject(touched, &kTouchedKey, @(CACurrentMediaTime()), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }] forControlEvents:UIControlEventTouchDown];
}

static UIImageView *showCheck(UIControl *button, UIView *host, BOOL saved, CGFloat size) {
    UIImageView *check = glyphOver(host, saved ? @"checkmark" : @"plus", size);
    NSNumber *shown = objc_getAssociatedObject(host, &kSavedKey);
    if (shown && shown.boolValue == saved) {
        if (!saved && check.tintColor != restColor(size)) check.tintColor = restColor(size);
        return check;
    }
    objc_setAssociatedObject(host, &kSavedKey, @(saved), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    noteTouches(button);
    check.tintColor = saved ? SGRAccent() : restColor(size);
    if (saved && shown && CACurrentMediaTime() - [objc_getAssociatedObject(button, &kTouchedKey) doubleValue] < kAnswerTime) SGRBounceCheck(check);
    check.accessibilityIdentifier = saved ? SGRPlainCheckIdentifier : nil;
    [button setNeedsLayout];
    return check;
}

static void showState(UIButton *button) {
    if ([button.accessibilityIdentifier isEqualToString:@"Components.UI.CurateUndoButton"] && SGRPlainCheckOn()) {
        UIImageView *tick = button.imageView;
        if (!tick.image) return;
        tick.alpha = 0;
        showCheck(button, button, YES, kRowSize);
        return;
    }
    if (![button.accessibilityIdentifier isEqualToString:@"Components.UI.AddToButton"]) return;
    UIView *animation = animationIn(button);
    if (!animation) return;
    UIImageView *view = objc_getAssociatedObject(button, &kGlyphKey);
    SGRPlayerAddStyle style = SGRPlayerAddStyleChosen();
    SGRAddGlyph glyph = SGRAddGlyphFor(button.isSelected, button.isEnabled, style != SGRPlayerAddStyleOff && inPlayer(button), style, SGRSavedMarkChosen());
    if (glyph == SGRAddGlyphPlainCheck || glyph == SGRAddGlyphPlainPlus) {
        CGFloat width = animation.superview.bounds.size.width;
        if (width <= 0) return;
        animation.alpha = 0;
        showCheck(button, button, button.isSelected, sizeForAnimation(width));
        return;
    }
    if (objc_getAssociatedObject(button, &kSavedKey)) {
        objc_setAssociatedObject(button, &kSavedKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(view, &kSymbolKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    BOOL drawn = glyph != SGRAddGlyphSpotify;
    // A button that never had a glyph of the Kit's is left to Spotify.
    if (!drawn && !view) return;
    if (!view) {
        view = [UIImageView new];
        view.contentMode = UIViewContentModeCenter;
        view.userInteractionEnabled = NO;
        view.isAccessibilityElement = NO;
        objc_setAssociatedObject(button, &kGlyphKey, view, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (drawn) {
        view.image = imageOf(glyph);
        // The accent glyphs carry the identifier Follow the cover paints by, and are given the accent as they come in;
        // the outlines are drawn in the primary color, as Spotify's plus is.
        BOOL accent = glyph != SGRAddGlyphStarOutline && glyph != SGRAddGlyphHeartOutline;
        BOOL wasAccent = [view.accessibilityIdentifier isEqualToString:SGRPlainCheckIdentifier];
        if (accent && !wasAccent) view.tintColor = SGRAccent();
        if (!accent) view.tintColor = SGRPrimary();
        view.accessibilityIdentifier = accent ? SGRPlainCheckIdentifier : nil;
    } else {
        // UIImageView exposes its symbol name when its own identifier is nil.
        view.image = nil;
        view.accessibilityIdentifier = nil;
    }
    if (view && view.superview != button) [button addSubview:view];
    CGRect frame = button.bounds;
    // The filled heart carries more ink above center inside Search's circular plate.
    if (glyph == SGRAddGlyphSavedHeart) {
        for (UIView *v = button.superview; v && ![v isKindOfClass:UICollectionViewCell.class]; v = v.superview) {
            if ([v.accessibilityIdentifier isEqual:@"Components.TrackRowSearch.SaveButton"]) {
                frame.origin.y += kSearchHeartOpticalDrop;
                break;
            }
        }
    }
    view.frame = frame;
    view.alpha = drawn ? 1 : 0;
    // Alpha, not hidden: Lottie's own state keeps running under it.
    animation.alpha = drawn ? 0 : 1;
}

%hook UIButton
- (void)layoutSubviews {
    %orig;
    showState(self);
}

- (void)setSelected:(BOOL)selected {
    %orig;
    showState(self);
}

- (void)setEnabled:(BOOL)enabled {
    %orig;
    showState(self);
}
%end

@interface SPTEncoreIconView : UIView @end
@interface SGRCurationIconState : NSObject
@property (nonatomic, strong) UIImageView *glyph;
@property (nonatomic, strong) id savedContents;
@property (nonatomic) BOOL suppressing;
@end
@implementation SGRCurationIconState @end

static Class iconViewClass;
static ptrdiff_t iconOffset;
static void *checkAltFill;
static BOOL sgr_settingCurationContents;
static char kCurationState;

static UIControl *curationButtonFor(UIView *iconView) {
    for (UIView *v = iconView.superview; v; v = v.superview) {
        if ([v.accessibilityIdentifier isEqualToString:@"Components.UI.CurationButton"])
            return [v isKindOfClass:UIControl.class] ? (UIControl *)v : nil;
        if ([v isKindOfClass:UIControl.class]) break;
    }
    return nil;
}

static id curationContents(UIView *view, id nativeContents, BOOL fromSetter) {
    SGRCurationIconState *state = objc_getAssociatedObject(view, &kCurationState);
    if (!fromSetter && state.suppressing) nativeContents = state.savedContents;
    void *icon = *(void **)((char *)(__bridge void *)view + iconOffset);
    BOOL saved = icon == checkAltFill;
    UIControl *button = icon && (saved || SGRPlainCheckOn()) ? curationButtonFor(view) : nil;
    if (!button) {
        if (state.suppressing) {
            state.suppressing = NO;
            state.savedContents = nil;
            state.glyph.alpha = 0;
            state.glyph.image = nil;
            state.glyph.accessibilityIdentifier = nil;
            objc_setAssociatedObject(view, &kSavedKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return nativeContents;
    }
    if (!state) {
        state = [SGRCurationIconState new];
        objc_setAssociatedObject(view, &kCurationState, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    state.savedContents = nativeContents;
    if (SGRPlainCheckOn()) {
        state.glyph = showCheck(button, view, saved, MAX(view.bounds.size.width, kRowSize));
    } else if (!state.suppressing) {
        if (!state.glyph) {
            state.glyph = [UIImageView new];
            state.glyph.contentMode = UIViewContentModeCenter;
            state.glyph.userInteractionEnabled = NO;
            state.glyph.isAccessibilityElement = NO;
            state.glyph.clipsToBounds = NO;
            [view addSubview:state.glyph];
        }
        state.glyph.image = imageOf(SGRAddGlyphFor(YES, YES, NO, SGRPlayerAddStyleOff, SGRSavedMarkChosen()));
        state.glyph.tintColor = SGRAccent();
        state.glyph.accessibilityIdentifier = SGRPlainCheckIdentifier;
        state.glyph.alpha = 1;
    }
    state.suppressing = YES;
    state.glyph.frame = view.bounds;
    return nil;
}

static void layoutCurationIcon(UIView *view) {
    CALayer *layer = view.layer;
    id contents = curationContents(view, layer.contents, NO);
    if (layer.contents != contents) {
        sgr_settingCurationContents = YES;
        layer.contents = contents;
        sgr_settingCurationContents = NO;
    }
}

%group SGRCurationMark
%hook SPTEncoreIconView
- (void)layoutSubviews {
    %orig;
    layoutCurationIcon(self);
}
- (void)didMoveToWindow {
    %orig;
    layoutCurationIcon(self);
}
- (void)didMoveToSuperview {
    %orig;
    layoutCurationIcon(self);
}
%end

%hook CALayer
- (void)setContents:(id)contents {
    if (NSThread.isMainThread && !sgr_settingCurationContents && iconViewClass) {
        id delegate = self.delegate;
        if (object_getClass(delegate) == iconViewClass && ((UIView *)delegate).layer == self)
            contents = curationContents(delegate, contents, YES);
    }
    %orig(contents);
}
%end
%end

%group SGRPlainEncore
%hook _TtCCE16Encore_ButtonKitO16EncoreFoundation6Encore6Button8Tertiary
- (void)layoutSubviews {
    %orig;
    UIView *button = (UIView *)self;
    if ([button.accessibilityIdentifier isEqualToString:@"Components.UI.CurationButton"]) {
        animationIn(button).alpha = 0;
    } else if ([button.accessibilityIdentifier isEqualToString:@"feedback_headunit_right_ban_button_accessibility_identifier"]) {
        UIView *drawn = SGFindRemembered(button, &kIconKey, ^BOOL(UIView *v) { return [v isKindOfClass:iconViewClass]; });
        if (!drawn) return;
        drawn.alpha = 0;
        glyphOver(button, @"xmark", kPlayerSize);
    }
}
%end
%end

%ctor {
    SGRPlayerAddStyle style = SGRPlayerAddStyleChosen();
    if (!SGRedesignedUI() || !(SGRSavedMarkChosen() != SGRSavedMarkSpotify || style == SGRPlayerAddStyleStar || style == SGRPlayerAddStyleHeart)) return;
    %init;
    if (SGRSavedMarkChosen() == SGRSavedMarkSpotify) return;
    iconViewClass = objc_getClass("SPTEncoreIconView");
    if (!iconViewClass) return;
    Ivar ivar = class_getInstanceVariable(iconViewClass, "icon");
    void **(*addressor)(void) = dlsym(RTLD_DEFAULT, "$s16EncoreFoundation0A0O4IconC12checkAltFillAEvau");
    if (!ivar || !addressor) return;
    iconOffset = ivar_getOffset(ivar);
    checkAltFill = *addressor();
    if (!checkAltFill) return;
    %init(SGRCurationMark, SPTEncoreIconView=iconViewClass);
    if (SGRPlainCheckOn()) {
        %init(SGRPlainEncore);
    }
}
