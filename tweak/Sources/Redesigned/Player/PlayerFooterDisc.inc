#pragma mark - the disc of the control that is on

// The Music app marks the footer control that is on (its lyrics, its queue) with a disc behind the glyph and the glyph
// cut out of it, so the backdrop shows through the glyph's shape (a white disc behind the label with the label taken
// out of it; under Increase Contrast a white disc with the label in black). Here the disc is a white view masked by a
// picture of the button's glyph at its place and size, so the hole has the glyph's very shape, and the glyph itself is
// drawn clear over it, leaving the hole to show whatever is behind the button. Under Increase Contrast nothing is cut:
// the mask is the whole round and the glyph itself turns black on the disc. The disc's white lands where the Music
// app's does: measured on its player 115 of 255 over the backdrop, the footer's rest ink (kFooterInkAdd), and 38 pt
// across (its footer frame). It comes and goes with a fade, as the Music app animates it on the value.
// (Cutting it live instead, the glyph's layer drawn with the destOut filter in a button whose private allowsGroupBlending
// was off, took the backdrop out with it: the hole stood black over gray and blue backdrops on an iPhone 17 on iOS 27.2.1
// and in the iOS 26.5 Simulator, issue #83.)
static const CGFloat kActiveDisc = 38;
// The Music app's press on its footer's lyrics and queue buttons, as its player shows it: the label alone goes to 0.6
// while a finger is on it, at once, with no platter and no sink. The label is what is taken out of the disc, so with the
// disc up the hole fills back to 0.4 of it: the disc's pressed mask cuts the glyph at this alpha (footerPress).
static const CGFloat kFooterPressedAlpha = 0.6;
static char kDiscKey, kDiscDrawnKey, kDiscMasksKey, kDiscDrawnViewKey;

// `drawn`'s shape in opaque black and where it lies in `drawn`'s bounds, as it is drawn now.
static UIImage *glyphShape(UIView *drawn, CGRect *rect) {
    *rect = drawn.bounds;
    if ([drawn isKindOfClass:SGRGlyphView.class]) {
        // The symbol it shows, in its configuration: setSymbol:animated: hands the image over through the symbol
        // transition (iOS 17), so the image view's own may still be the last one. Laid out as the image view lays it out
        // (filled to its bounds, or at its size in the middle), in opaque black: the view's own drawing follows its tint,
        // which is clear while the disc shows.
        SGRGlyphView *view = (SGRGlyphView *)drawn;
        // In the view's traits too (Bold Text), as the image view resolves its own.
        UIImageSymbolConfiguration *configuration = [view.preferredSymbolConfiguration ?: UIImageSymbolConfiguration.unspecifiedConfiguration
                                                     configurationWithTraitCollection:view.traitCollection];
        UIImage *symbol = view.symbol ? [UIImage systemImageNamed:view.symbol withConfiguration:configuration] : nil;
        UIImage *image = [symbol ?: view.image imageWithTintColor:UIColor.blackColor renderingMode:UIImageRenderingModeAlwaysOriginal];
        if (!image) return nil;
        if (view.contentMode != UIViewContentModeScaleToFill) {
            CGRect bounds = view.bounds;
            CGSize size = image.size;
            *rect = CGRectMake(CGRectGetMidX(bounds) - size.width / 2, CGRectGetMidY(bounds) - size.height / 2, size.width, size.height);
        }
        return image;
    }
    if (![drawn isKindOfClass:SGRFooterEncoreClass] || drawn.bounds.size.width < 1 || drawn.bounds.size.height < 1) return nil;
    // Spotify's glyph draws its color in: drawn in black into a picture of its own, opaque (a press holds it at
    // kFooterPressedAlpha, and the layer's opacity goes into the picture), its color and alpha put back after, with no
    // animation of either.
    SPTEncoreIconView *encore = (SPTEncoreIconView *)drawn;
    UIColor *color = encore.foregroundColor;
    CGFloat alpha = encore.alpha;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat formatForTraitCollection:encore.traitCollection];
    format.opaque = NO;
    format.preferredRange = UIGraphicsImageRendererFormatRangeStandard;
    __block UIImage *shape;
    [UIView performWithoutAnimation:^{
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        encore.foregroundColor = UIColor.blackColor;
        encore.alpha = 1;
        [encore layoutIfNeeded];
        shape = [[[UIGraphicsImageRenderer alloc] initWithSize:encore.bounds.size format:format]
                 imageWithActions:^(UIGraphicsImageRendererContext *inner) { [encore.layer renderInContext:inner.CGContext]; }];
        encore.foregroundColor = color;
        encore.alpha = alpha;
        [CATransaction commit];
    }];
    return shape;
}

// What the shape is, for telling a new glyph from the one drawn: the symbol's name, or for Spotify's glyph its pixels,
// so a new icon in the same view is never cut with the last one's mask.
static id shapeIdentity(UIView *drawn, UIImage *shape) {
    if ([drawn isKindOfClass:SGRGlyphView.class]) return ((SGRGlyphView *)drawn).symbol ?: @"";
    CGDataProviderRef provider = shape.CGImage ? CGImageGetDataProvider(shape.CGImage) : NULL;
    CFDataRef pixels = provider ? CGDataProviderCopyData(provider) : NULL;
    return pixels ? (__bridge_transfer NSData *)pixels : @"";
}

// The disc's mask: opaque round, the glyph's shape taken out at `punch` (1 at rest; pressed, kFooterPressedAlpha, which
// leaves 1 - punch of the disc in the hole).
static UIImage *discMask(UIView *drawn, UIView *disc, UIImage *shape, CGRect rect, CGFloat punch) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat formatForTraitCollection:drawn.traitCollection];
    format.opaque = NO;
    format.preferredRange = UIGraphicsImageRendererFormatRangeStandard;
    CGRect round = disc.bounds;
    CGRect cut = [disc convertRect:rect fromView:drawn];
    __block UIImage *mask;
    [drawn.traitCollection performAsCurrentTraitCollection:^{
        mask = [[[UIGraphicsImageRenderer alloc] initWithSize:round.size format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [UIColor.blackColor setFill];
            [[UIBezierPath bezierPathWithOvalInRect:round] fill];
            // drawInRect: alone draws in the normal blend mode, whatever the context was set to, which filled the hole
            // back in: the glyph is taken out of the disc with the blend given here.
            [shape drawInRect:cut blendMode:kCGBlendModeDestinationOut alpha:punch];
        }];
    }];
    return mask;
}

// The disc's mask at rest or pressed; under Increase Contrast there is no hole to fill back in.
static void pressDisc(SGRGlyphButton *button, BOOL pressed) {
    UIView *disc = objc_getAssociatedObject(button, &kDiscKey);
    NSArray<UIImage *> *masks = objc_getAssociatedObject(disc, &kDiscMasksKey);
    CALayer *mask = disc.layer.mask;
    if (!mask || masks.count != 2 || SGRIncreaseContrast()) return;
    id contents = (id)masks[pressed ? 1 : 0].CGImage;
    if (mask.contents == contents) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [mask removeAnimationForKey:@"contents"];
    mask.contents = contents;
    [CATransaction commit];
}

// The disc behind `button`'s glyph while `on`; gone again while off. Called on every change of the glyph's state and of
// the backdrop's reading; the masks are drawn again only when the glyph, its traits or the contrast changed. `inkOnly`
// for a new reading of the backdrop, which changes only the disc's fill: Spotify's glyph, whose shape is known only by
// drawing it, is not drawn again while the view, its place, its traits and the contrast are those its masks were made
// for (a reading comes several times a second). Everything else that may change the glyph passes NO.
static void markActive(SGRGlyphButton *button, UIView *drawn, BOOL on, BOOL animated, BOOL inkOnly) {
    if (!button || !drawn) return;
    // A button made a moment ago has not laid its glyph out yet (it stands at the button's corner): the disc and its cut
    // are placed by where the glyph is drawn, in the button's middle.
    [button layoutIfNeeded];
    UIView *disc = objc_getAssociatedObject(button, &kDiscKey);
    if (!disc && !on) return;
    if (!disc) {
        disc = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kActiveDisc, kActiveDisc)];
        disc.userInteractionEnabled = NO;
        disc.isAccessibilityElement = NO;
        disc.alpha = 0;
        disc.layer.mask = [CALayer layer];
        objc_setAssociatedObject(button, &kDiscKey, disc, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (disc.superview != button) [button insertSubview:disc atIndex:0];
    else if (button.subviews.firstObject != disc) [button sendSubviewToBack:disc];
    // Placed by the glyph's middle while it stands still (a press sinks the glyph, not the disc).
    if (CGAffineTransformIsIdentity(drawn.transform)) {
        CGPoint middle = [button convertPoint:CGPointMake(CGRectGetMidX(drawn.bounds), CGRectGetMidY(drawn.bounds)) fromView:drawn];
        if (!CGPointEqualToPoint(disc.center, middle)) disc.center = middle;
    }
    if (on) {
        BOOL contrast = SGRIncreaseContrast();
        UIColor *fill = contrast && !SGRThemeEnabled() ? UIColor.whiteColor : SGRInkPlainColor(button, kFooterInkAdd, kFooterInkAdd);
        if (![disc.backgroundColor isEqual:fill]) disc.backgroundColor = fill;
        CALayer *mask = disc.layer.mask;
        if (mask && CGAffineTransformIsIdentity(drawn.transform)) {
            NSArray *drawnKey = objc_getAssociatedObject(disc, &kDiscDrawnKey);
            NSArray<UIImage *> *masks = objc_getAssociatedObject(disc, &kDiscMasksKey);
            UIView *(^maskedFor)(void) = objc_getAssociatedObject(disc, &kDiscDrawnViewKey);
            NSArray *(^keyFor)(id) = ^NSArray *(id identity) {
                return @[identity, @(contrast), @(drawn.traitCollection.displayScale), @(drawn.traitCollection.legibilityWeight),
                         NSStringFromCGRect([disc convertRect:drawn.bounds fromView:drawn])];
            };
            CGRect rect = CGRectZero;
            UIImage *shape = nil;
            NSArray *key;
            if (inkOnly && !contrast && [drawn isKindOfClass:SGRFooterEncoreClass] && maskedFor && maskedFor() == drawn &&
                drawnKey.count == 5 && masks.count == 2 && [drawnKey isEqual:keyFor(drawnKey.firstObject)]) {
                key = drawnKey;
            } else {
                shape = contrast ? nil : glyphShape(drawn, &rect);
                key = keyFor(contrast || !shape ? @"" : shapeIdentity(drawn, shape));
            }
            BOOL stale = ![drawnKey isEqual:key] || (!contrast && masks.count != 2);
            if (stale) {
                __weak UIView *weakDrawn = drawn;
                objc_setAssociatedObject(disc, &kDiscDrawnViewKey, ^UIView *{ return weakDrawn; }, OBJC_ASSOCIATION_COPY_NONATOMIC);
                masks = shape ? @[discMask(drawn, disc, shape, rect, 1), discMask(drawn, disc, shape, rect, kFooterPressedAlpha)] : nil;
                objc_setAssociatedObject(disc, &kDiscMasksKey, masks, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                objc_setAssociatedObject(disc, &kDiscDrawnKey, key, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            // A press in progress keeps its mask through a new reading of the backdrop.
            BOOL pressed = button.highlighted && button.pressedAlpha > 0;
            id contents = contrast || masks.count != 2 ? nil : (id)masks[pressed ? 1 : 0].CGImage;
            if (stale || mask.contents != contents) {
                // A new symbol on a disc that shows (Lyrics' bubble filling as it opens) crossfades, as the glyph would.
                BOOL newSymbol = drawnKey && ![drawnKey.firstObject isEqual:key.firstObject] && [drawnKey[1] isEqual:key[1]];
                [CATransaction begin];
                [CATransaction setDisableActions:YES];
                mask.frame = disc.bounds;
                mask.contentsScale = drawn.traitCollection.displayScale ?: UIScreen.mainScreen.scale;
                // A crossfade still running from the last change would otherwise end on the picture it started for.
                [mask removeAnimationForKey:@"contents"];
                mask.contents = contents;
                // Under Increase Contrast the disc is whole and the glyph itself provides the contrast.
                mask.backgroundColor = contrast ? UIColor.blackColor.CGColor : nil;
                mask.cornerRadius = contrast ? kActiveDisc / 2 : 0;
                if (newSymbol && animated && disc.alpha > 0.5 && !SGRReduceMotion()) {
                    CATransition *fade = [CATransition animation];
                    fade.type = kCATransitionFade;
                    fade.duration = SGRCrossfade;
                    [mask addAnimation:fade forKey:@"contents"];
                }
                [CATransaction commit];
            }
        }
    }
    CGFloat alpha = on ? 1 : 0;
    if (disc.alpha == alpha) return;
    if (animated) SGRAnimate(SGRMotionFade, ^{ disc.alpha = alpha; }, nil);
    else disc.alpha = alpha;
}

// The mask's hole is the glyph except under Increase Contrast, where the canvas contrasts with the solid disc.
static void tintFooterGlyph(SGRGlyphButton *button, BOOL on, BOOL animated) {
    BOOL solid = on && SGRIncreaseContrast();
    UIColor *tint = solid ? (SGRThemeForPage(@"player").canvas ?: UIColor.blackColor) : on ? UIColor.clearColor : footerRest(button);
    if ([button.glyph.tintColor isEqual:tint]) return;
    void (^paint)(void) = ^{
        if (SGRThemeStyle) SGRThemeStyle(button.glyph, tint, nil);
        button.glyph.tintColor = tint;
        paintEncore(button);
    };
    if (animated && !SGRReduceMotion()) {
        [UIView transitionWithView:button duration:SGRCrossfade options:UIViewAnimationOptionTransitionCrossDissolve | UIViewAnimationOptionAllowUserInteraction
                        animations:paint completion:nil];
    } else {
        paint();
    }
}

#pragma mark - the press

// The label goes to kFooterPressedAlpha (SGRGlyphButton's pressedAlpha), Spotify's Encore glyph, drawn instead with Music
// app icons off, with it. While the disc is up the label is clear and the hole is what fills back in: the disc's mask
// is swapped for its pressed one at once and back on release. Under Increase Contrast the black label dims instead.
static void footerPress(SGRGlyphButton *button) {
    reserveFooterTap(button);
    button.pressedAlpha = kFooterPressedAlpha;
    __weak SGRGlyphButton *weakButton = button;
    button.onPress = ^(BOOL pressed) {
        SGRGlyphButton *strong = weakButton;
        if (!strong) return;
        pressDisc(strong, pressed);
        SPTEncoreIconView *encore = objc_getAssociatedObject(strong, &kEncoreGlyphKey);
        if (!encore) return;
        [encore.layer removeAnimationForKey:@"opacity"];
        encore.alpha = pressed ? kFooterPressedAlpha : 1;
    };
}
