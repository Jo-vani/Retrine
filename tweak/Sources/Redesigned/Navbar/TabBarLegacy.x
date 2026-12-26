#import "TabBarLegacy.h"
#import "Redesigned/Theme/AppLook.h"
#import "TabBarLens.h"
#import "TabBarGeometry.h"
#import "BarGeometry.h"
#import "Navbar.h"
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRGlass.h"
#import "BarTint.h"
#if SG_CLOVER
#import "Shared/ShaderPort/SGPortInput.h"
#endif
#import "Redesigned/Kit/SGRTokens.h"
#import <UIKit/UIGestureRecognizerSubclass.h>

@class SGRLegacyTabButton;
@interface SGRLegacyPlatterView ()
- (void)track:(CGPoint)point;
@end

@interface SGRLegacyTabButton : UIButton
@property(nonatomic,weak) SGRLegacyPlatterView *platter;
@end
@interface SGRLegacyTabDrag : UIGestureRecognizer
@property(nonatomic) CGPoint finger;
@end
@implementation SGRLegacyTabDrag {
    UITouch *_activeTouch;
}
- (void)reset {
    [super reset];
    _activeTouch = nil;
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesBegan:touches withEvent:event];
    UITouch *first = _activeTouch;
    if (!first) {
        for (UITouch *touch in touches) if (!first || touch.timestamp < first.timestamp) first = touch;
    }
    for (UITouch *touch in touches) if (touch != first) [self ignoreTouch:touch forEvent:event];
    if (_activeTouch) return;
    _activeTouch = first;
    self.finger = [first locationInView:self.view];
    self.state = UIGestureRecognizerStateBegan;
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (!_activeTouch || ![touches containsObject:_activeTouch]) return;
    [super touchesMoved:touches withEvent:event];
    self.finger = [_activeTouch locationInView:self.view];
    self.state = UIGestureRecognizerStateChanged;
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (!_activeTouch || ![touches containsObject:_activeTouch]) return;
    [super touchesEnded:touches withEvent:event];
    self.finger = [_activeTouch locationInView:self.view];
    self.state = UIGestureRecognizerStateEnded;
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (!_activeTouch || ![touches containsObject:_activeTouch]) return;
    [super touchesCancelled:touches withEvent:event];
    self.state = UIGestureRecognizerStateCancelled;
}
- (BOOL)canPreventGestureRecognizer:(UIGestureRecognizer *)other {
    return ![other isKindOfClass:UILongPressGestureRecognizer.class] && [super canPreventGestureRecognizer:other];
}
@end
@implementation SGRLegacyTabButton
- (BOOL)accessibilityActivate {
    [_platter track:[self convertPoint:CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds)) toView:_platter]];
    [_platter releaseTracking:YES];
    return YES;
}
@end

@interface SGRRollInk : NSObject
@property(nonatomic,strong) UIImageView *glyph;
@property(nonatomic,strong) UILabel *name;
@end
@implementation SGRRollInk
@end

@interface SGRModeTabSurface : UIView
@end
@implementation SGRModeTabSurface
+ (Class)layerClass { return CAGradientLayer.class; }
@end

@implementation SGRLegacyPlatterView {
    __weak UITabBar *_bar;
    UIView *_white, *_accent;
    SGRModeTabSurface *_surface;
    SGRLegacyLens *_lens;
    UIView *_roll;
    NSMapTable<UIView *,SGRRollInk *> *_ink;
    NSUInteger _generation;
    BOOL _tracking;
    CGFloat _finger;
    id _background;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    if (SGCurrentVisualMode()) {
        _surface = [SGRModeTabSurface new];
        _surface.userInteractionEnabled = NO;
        SGRModeGradient((CAGradientLayer *)_surface.layer, SGRModeBar);
        [self addSubview:_surface];
    }
    _lens = [SGRLegacyLens new];
    _white = [UIView new]; [self addSubview:_white];
    [self addGestureRecognizer:[[SGRLegacyTabDrag alloc] initWithTarget:self action:@selector(drag:)]];
    [self addSubview:_lens];
    _accent = [UIView new];
    UIView *clip = [UIView new];
    clip.userInteractionEnabled = NO;
    clip.accessibilityElementsHidden = YES;
    [self addSubview:clip];
    [clip addSubview:_accent];
    clip.layer.mask = _lens.accentMask;
    _lens.normalInk = _white;
    _lens.selectedInk = _accent;
    _accent.userInteractionEnabled = NO;
    _accent.accessibilityElementsHidden = YES;
    __weak typeof(self) weak = self;
    _background = [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidEnterBackgroundNotification object:nil queue:nil
        usingBlock:^(NSNotification *note) { [weak stop]; }];
    return self;
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:_background]; }
- (void)willMoveToWindow:(UIWindow *)window {
    if (!window) [self stop];
    [super willMoveToWindow:window];
}
- (void)stop {
    [self releaseTracking:NO];
    [_lens stop];
    [self finishRoll];
}
- (CGFloat)centerFor:(NSUInteger)i {
    NSUInteger count = _bar.items.count;
    if (self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft) i = count-1-i;
    CGFloat width = self.bounds.size.width;
    return count <= 4 ? SGRTabNativeSlotCenter(width,count,i) : (i+.5)*width/count;
}
- (UITabBarItem *)itemAt:(CGPoint)p {
    CGFloat best = CGFLOAT_MAX;
    UITabBarItem *item = nil;
    for (NSUInteger i=0; i<_bar.items.count; i++) {
        CGFloat distance = fabs(p.x - [self centerFor:i]);
        if (distance < best) { best = distance; item = _bar.items[i]; }
    }
    return item;
}
- (void)placeLens:(BOOL)animate {
    NSUInteger count = _bar.items.count;
    NSUInteger selected = [_bar.items indexOfObject:_bar.selectedItem];
    if (!count || (!_tracking && selected >= count)) { [_lens place:CGRectZero raised:NO animate:NO]; return; }
    CGFloat width = self.bounds.size.width;
    CGFloat pill = count <= 4 ? SGRTabNativeSlotWidth(width,count) : SGRTabAdaptivePillWidth(width,count);
    CGFloat x = _tracking ? MAX(pill/2, MIN(width-pill/2,_finger)) : [self centerFor:selected];
    CGRect rest = CGRectMake(x-pill/2,4,pill,self.bounds.size.height-8);
    [_lens place:_tracking ? CGRectInset(rest,-3,-8) : rest raised:_tracking animate:animate];
}
- (void)track:(CGPoint)p {
    _tracking = YES;
    _finger = p.x;
    [self placeLens:YES];
}
- (void)drag:(SGRLegacyTabDrag *)drag {
    switch (drag.state) {
        case UIGestureRecognizerStateBegan:
        case UIGestureRecognizerStateChanged:
        case UIGestureRecognizerStateEnded: {
            const CGFloat dragOutTolerance = 44;
            CGPoint point = [self convertPoint:drag.finger fromView:drag.view];
            [self track:point];
            if (drag.state == UIGestureRecognizerStateEnded)
                [self releaseTracking:CGRectContainsPoint(CGRectInset(self.bounds, -dragOutTolerance, -dragOutTolerance), point)];
            break;
        }
        default: [self releaseTracking:NO]; break;
    }
}
- (void)releaseTracking:(BOOL)pick {
    if (!_tracking) return;
    _tracking = NO;
    UITabBarItem *item = [self itemAt:CGPointMake(_finger,0)];
    if (pick && item) {
        _bar.selectedItem = item;
        [_bar.delegate tabBar:_bar didSelectItem:item];
    }
    [self placeLens:pick];
}
- (void)finishRoll {
    ++_generation;
    [self.subviews.firstObject.layer removeAnimationForKey:@"roll"];
#if SG_CLOVER
    for (UIView *plate in self.subviews) if ([plate conformsToProtocol:@protocol(SGPortRailHost)]) {
        [plate.layer removeAnimationForKey:@"roll"];
        [plate.subviews.firstObject.layer removeAnimationForKey:@"roll"];
    }
#endif
    [_roll removeFromSuperview];
    _roll = nil;
    _ink = nil;
    _white.layer.opacity = _accent.layer.opacity = _lens.layer.opacity = 1;
}
- (void)prepareRoll:(NSArray<UIView *> *)sources inHost:(UIView *)host {
    ++_generation;
    if (_roll) {
        for (UIView *view in _roll.subviews) {
            CALayer *shown = view.layer.presentationLayer;
            if (shown) { view.frame = shown.frame; view.alpha = shown.opacity; }
            [view.layer removeAllAnimations];
        }
        return;
    }
    _roll = [[UIView alloc] initWithFrame:host.bounds];
    _roll.userInteractionEnabled = NO;
    _roll.accessibilityElementsHidden = YES;
    [host insertSubview:_roll aboveSubview:self.superview];
    _ink = [NSMapTable strongToStrongObjectsMapTable];
    for (NSUInteger i=0; i<sources.count && i<_white.subviews.count; i++) {
        UIButton *button = (id)_white.subviews[i];
        [button layoutIfNeeded];
        SGRRollInk *ink = [self copyInk:button];
        if (_bar.selectedItem == _bar.items[i] && (_surface || SGHidden(SGRKeyNavbarLensAccent)))
            ink.glyph.tintColor = ink.name.textColor = _bar.tintColor;
        [_ink setObject:ink forKey:sources[i]];
    }
    _white.layer.opacity = _accent.layer.opacity = _lens.layer.opacity = 0;
}
- (SGRRollInk *)copyInk:(UIButton *)button {
    SGRRollInk *ink = [SGRRollInk new];
    ink.glyph = [[UIImageView alloc] initWithImage:button.configuration.image];
    ink.glyph.contentMode = UIViewContentModeScaleAspectFit;
    ink.glyph.tintColor = SGRBarTextInk(NO);
    ink.glyph.frame = [button.imageView convertRect:button.imageView.bounds toView:_roll];
    ink.name = [UILabel new];
    ink.name.attributedText = button.configuration.attributedTitle;
    ink.name.textColor = SGRBarTextInk(NO);
    ink.name.textAlignment = NSTextAlignmentCenter;
    ink.name.frame = [button.titleLabel convertRect:button.titleLabel.bounds toView:_roll];
    [_roll addSubview:ink.glyph];
    [_roll addSubview:ink.name];
    return ink;
}
- (void)rollFrom:(CGRect)previous sources:(NSArray<UIView *> *)sources inHost:(UIView *)host {
    if (!_roll) return;
    CGRect target = [host convertRect:self.bounds fromView:self];
    if (CGRectIsEmpty(previous) || CGRectEqualToRect(target,previous) || CGRectIsEmpty(target) || SGRReduceMotion()) { [self finishRoll]; return; }
    BOOL shrinking = previous.size.width > target.size.width;
    CGRect full = shrinking ? previous : target, circle = shrinking ? target : previous;
    CGFloat shift = SGRTabRollShift(full.origin.x, full.size.height, CGRectGetMidX(circle));
    UIView *pane = self.subviews.firstObject;
    CGFloat from = CGRectGetMidX(previous)-target.origin.x;
    CAKeyframeAnimation *slide = [CAKeyframeAnimation animationWithKeyPath:@"position.x"];
    slide.values = @[@(from), @(from+(shrinking ? shift : -shift)), @(CGRectGetMidX(self.bounds))];
    slide.keyTimes = @[@0,@.25,@1];
    CABasicAnimation *width = [CABasicAnimation animationWithKeyPath:@"bounds.size.width"];
    width.fromValue = @(previous.size.width);
    width.toValue = @(target.size.width);
    CAAnimationGroup *roll = [CAAnimationGroup animation];
    roll.duration = SGRTimingFor(SGRCurrentMotion(), .34, 0).duration;
    slide.duration = width.duration = roll.duration;
    roll.animations = @[slide,width];
    roll.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    [pane.layer addAnimation:roll forKey:@"roll"];
#if SG_CLOVER
    for (UIView *plate in self.subviews) if ([plate conformsToProtocol:@protocol(SGPortRailHost)]) {
        [plate.layer addAnimation:roll forKey:@"roll"];
        CABasicAnimation *center = [CABasicAnimation animationWithKeyPath:@"position.x"];
        center.fromValue = @(previous.size.width/2);
        center.toValue = @(target.size.width/2);
        center.duration = roll.duration;
        CAAnimationGroup *content = [roll copy];
        content.animations = @[center,width];
        [plate.subviews.firstObject.layer addAnimation:content forKey:@"roll"];
    }
#endif
    for (NSUInteger i=0; i<sources.count; i++) {
        UIButton *button = (id)_white.subviews[i];
        [button layoutIfNeeded];
        SGRRollInk *ink = [_ink objectForKey:sources[i]];
        if (!ink) {
            ink = [self copyInk:button];
            ink.glyph.alpha = ink.name.alpha = 0;
            [_ink setObject:ink forKey:sources[i]];
        }
        if (!ink.name.text.length) {
            ink.name.attributedText = button.configuration.attributedTitle;
            ink.name.alpha = 0;
            ink.name.frame = [button.titleLabel convertRect:button.titleLabel.bounds toView:_roll];
        }
    }
    UIView *clip = [[UIView alloc] initWithFrame:target];
    clip.backgroundColor = UIColor.blackColor;
    clip.layer.cornerRadius = previous.size.height/2;
    _roll.maskView = clip;
    CAKeyframeAnimation *clipSlide = [slide copy];
    clipSlide.values = @[@(CGRectGetMidX(previous)),@(CGRectGetMidX(previous)+(shrinking ? shift : -shift)),@(CGRectGetMidX(target))];
    CAAnimationGroup *clipRoll = [roll copy];
    clipRoll.animations = @[clipSlide,width];
    [clip.layer addAnimation:clipRoll forKey:@"roll"];
    NSUInteger generation = _generation;
    [UIView animateWithDuration:roll.duration delay:0 options:UIViewAnimationOptionCurveEaseOut|UIViewAnimationOptionAllowUserInteraction animations:^{
        for (UIView *source in self->_ink) {
            SGRRollInk *ink = [self->_ink objectForKey:source];
            NSUInteger i = [sources indexOfObjectIdenticalTo:source];
            if (i == NSNotFound) {
                ink.glyph.center = CGPointMake(ink.glyph.center.x+shift,ink.glyph.center.y);
                ink.glyph.alpha = ink.name.alpha = 0;
                continue;
            }
            UIButton *button = (id)self->_white.subviews[i];
            ink.glyph.frame = [button.imageView convertRect:button.imageView.bounds toView:self->_roll];
            ink.glyph.alpha = 1;
            if (button.configuration.attributedTitle.length)
                ink.name.frame = [button.titleLabel convertRect:button.titleLabel.bounds toView:self->_roll];
            ink.name.alpha = button.configuration.attributedTitle.length ? 1 : 0;
        }
    } completion:^(BOOL finished) { if (self->_generation == generation) [self finishRoll]; }];
}
- (void)layoutForBar:(UITabBar *)bar {
    _bar = bar;
    for (UIView *sub in bar.subviews) if (sub != self && !sub.hidden) sub.hidden = YES;
    NSUInteger count = bar.items.count;
    CGFloat available = bar.bounds.size.width;
    BOOL circle = count == 1 && available <= SGRBarApartItemWidthPt+2*SGRBarPlatterInsetPt;
    CGFloat width = circle ? MIN(available,SGRBarApartItemWidthPt) : SGRTabPlatterWidth(available,0,count);
    self.hidden = !isfinite(width) || width <= 8;
    if (self.hidden) { [self stop]; return; }
    CGRect frame = CGRectMake((available-width)/2,0,width,SGRBarApartItemWidthPt);
    if (!CGRectEqualToRect(self.frame,frame)) self.frame = frame;
    if (_surface) {
        _surface.frame = self.bounds;
        _surface.layer.cornerRadius = SGCurrentVisualMode() == SGModePixelCity ? 2 : SGAeroMode() ? 18 : self.bounds.size.height/2;
    } else {
        static char key;
        UIView *pane = SGRGlassCapsuleInside(self,&key,self.bounds.size,NO);
        if (SGRReduceTransparency()) pane.backgroundColor = [UIColor colorWithWhite:.16 alpha:1];
        SGRDarkenLegacyBarGlass(pane);
        SGRTintTabPane(pane, NO);
    }
    _accent.superview.frame = self.bounds;
    for (UIView *group in @[_white,_accent]) {
        UIColor *color = group == _accent && (_surface || SGHidden(SGRKeyNavbarLensAccent)) ? bar.tintColor : SGRBarTextInk(NO);
        group.frame = self.bounds;
        while (group.subviews.count > count) [group.subviews.lastObject removeFromSuperview];
        for (NSUInteger i=0; i<count; i++) {
            SGRLegacyTabButton *button = i < group.subviews.count ? (id)group.subviews[i] : nil;
            if (!button) {
                button = [SGRLegacyTabButton new];
                button.platter = self;
                [group addSubview:button];
            }
            UITabBarItem *item = bar.items[i];
            BOOL selected = item == bar.selectedItem;
            UIImage *image = selected ? item.selectedImage ?: item.image : item.image;
            UIButtonConfiguration *config = button.configuration;
            if (!config || config.image != image || ![config.baseForegroundColor isEqual:color] ||
                ![(config.attributedTitle.string ?: @"") isEqual:(item.title ?: @"")]) {
                config = [UIButtonConfiguration plainButtonConfiguration];
                config.image = image;
                config.imagePlacement = NSDirectionalRectEdgeTop;
                config.baseForegroundColor = color;
                if (item.title.length) {
                    UIFont *font = SGCurrentVisualMode() == SGModePixelCity ? [UIFont monospacedSystemFontOfSize:10 weight:UIFontWeightBold] :
                                   [UIFont systemFontOfSize:10 weight:UIFontWeightSemibold];
                    config.attributedTitle = [[NSAttributedString alloc] initWithString:item.title attributes:@{NSFontAttributeName:font}];
                }
                config.contentInsets = NSDirectionalEdgeInsetsZero;
                button.configuration = config;
            }
            CGFloat slot = circle ? width : count <= 4 ? SGRTabNativeSlotWidth(width,count) : width/count;
            button.frame = CGRectMake([self centerFor:i]-slot/2,0,slot,self.bounds.size.height);
            button.accessibilityLabel = item.accessibilityLabel;
            button.isAccessibilityElement = group == _white;
            button.accessibilityHint = item.accessibilityHint;
            button.accessibilityTraits = UIAccessibilityTraitButton | (selected ? UIAccessibilityTraitSelected : 0);
        }
    }
    [self placeLens:YES];
    SGRLookDressTabBar(bar, self, bar.selectedItem);
}
@end
