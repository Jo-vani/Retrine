#pragma mark - the row

static UIView *connectGlyphIn(UIView *holder) {
    return SGFirstView(holder, ^BOOL(UIView *view) {
        return [view isKindOfClass:UIImageView.class] && ![view isKindOfClass:SGRGlyphView.class] &&
               view.bounds.size.width > 0 && view.bounds.size.width <= kGlyphMaxWidth;
    });
}

// Connect is Spotify's control as wide as the device's name, with the glyph near its leading edge. With the
// name hidden and the glyph in the middle, its touches would reach far past the glyph, over the queue, and
// hardly before it. So the row's view that holds it takes touches only in a square over the glyph, the size
// of the row's other two; Spotify's own views inside still handle them. The square is kept on that view, and
// its class answers from it, as it does for every other view of the class.
static char kConnectHitKey, kQueueHitKey, kFooterHitHook;

static void footerHitArea(UIView *view, const void *key, CGRect area) {
    Class cls = view.class;
    if (!objc_getAssociatedObject(cls, &kFooterHitHook)) {
        SEL selector = @selector(pointInside:withEvent:);
        __block IMP original = NULL;
        IMP hit = imp_implementationWithBlock(^BOOL(UIView *target, CGPoint point, UIEvent *event) {
            NSValue *connect = objc_getAssociatedObject(target, &kConnectHitKey);
            if (connect) return CGRectContainsPoint(connect.CGRectValue, point);
            NSValue *queue = objc_getAssociatedObject(target, &kQueueHitKey);
            if (queue && CGRectContainsPoint(queue.CGRectValue, point)) return YES;
            return ((BOOL (*)(UIView *, SEL, CGPoint, UIEvent *))original)(target, selector, point, event);
        });
        _logos_register_hook(cls, selector, hit, &original);
        objc_setAssociatedObject(cls, &kFooterHitHook, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    objc_setAssociatedObject(view, key, [NSValue valueWithCGRect:area], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static CGRect footerPlatterIn(UIView *view, UIView *glyph) {
    CGRect drawn = [glyph convertRect:glyph.bounds toView:view];
    return CGRectMake(CGRectGetMidX(drawn) - kFooterPlatter / 2, CGRectGetMidY(drawn) - kFooterPlatter / 2,
                      kFooterPlatter, kFooterPlatter);
}

void SGRPlayerCoverConnect(UIView *arranged, UIView *glyph) {
    if (!arranged || !glyph) return;
    footerHitArea(arranged, &kConnectHitKey, footerPlatterIn(arranged, glyph));
}

static void coverQueue(UIView *queue, UIView *glyph, UIView *arranged) {
    if (!arranged || ![queue isKindOfClass:UIControl.class]) return;
    reserveFooterTap(queue);
    // The native button is only 32pt high. Its ElementView must admit the same touches as the button.
    CGRect area = footerPlatterIn(queue, glyph ?: queue);
    for (UIView *view = queue; view; view = view.superview) {
        CGRect local = [queue convertRect:area toView:view];
        if (arranged.userInteractionEnabled && !CGRectContainsRect(view.bounds, local)) footerHitArea(view, &kQueueHitKey, local);
        else objc_setAssociatedObject(view, &kQueueHitKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (view == arranged) break;
    }
}

// Connect's glyph, ready to be moved: Connect laid out first, since the glyph is unsized until it is (the first time the
// player opens), and its device name hidden. The name is a MarqueeLabel on the phone's speaker and a plain Encore label
// on AirPods; Connect holds nothing else that draws text. With no glyph yet the caller leaves Connect where Spotify put
// it, and `host` looks again on the next turn of the run loop.
// Bluetooth headphones iOS does not identify to apps: AirPods 2 and older answer no Bluetooth LE read, and a renamed
// pair's name says nothing either (no other source names the model to a third-party app on iOS 27.2.1, checked on
// device). Held, the output button lists the models; the one the person picks is kept by the output's UID like a read
// one. The list shows only when no source found the device: a fresh read, the system's route, the name or the route's
// kind flags each draw their own glyph and are never second-guessed. Its glyph is then the port's, or a stored product
// (one named before, so it can be changed).
// Product names, the same in every language: not SGL strings.
static const struct { NSUInteger product; const char *name; } kModelChoices[] = {
    {0x2002, "AirPods"}, {0x200F, "AirPods 2"}, {0x2013, "AirPods 3"}, {0x2019, "AirPods 4"},
    {0x200E, "AirPods Pro"}, {0x2014, "AirPods Pro 2"}, {0x2027, "AirPods Pro 3"}, {0x200A, "AirPods Max"},
    {0x200B, "Powerbeats Pro"}, {0x2012, "Beats Fit Pro"}, {0x2011, "Beats Studio Buds"},
};

static AVAudioSessionPortDescription *eligibleModelOutput(void) {
    if (!routeActive() || !SGEnabled(SGRKeyPlayerMusicIcons) || !SGEnabled(SGRKeyPlayerDeviceSymbols) ||
        SGRConnectIsPlayingRemotely()) return nil;
    AVAudioSessionPortDescription *device = AVAudioSession.sharedInstance.currentRoute.outputs.firstObject;
    NSString *uid = device.UID;
    if (!bluetoothPort(device.portType) || !uid.length || SGRAppleProductSymbolForUID(uid) || ![sg_portID isEqual:uid] ||
        (sg_portSource != PortSource && sg_portSource != StoredSource)) return nil;
    return device;
}

static void chooseModel(NSString *uid, NSNumber *product) {
    NSUInteger epoch = SGRAppleProductsEpoch();
    if ([eligibleModelOutput().UID isEqual:uid]) SGRAppleProductChooseForEpoch(uid, product, epoch);
}

static UIMenu *modelMenu(void) {
    AVAudioSessionPortDescription *device = eligibleModelOutput();
    if (!device) return nil;
    NSString *uid = [device.UID copy];
    NSNumber *chosen = SGRAppleKnownProduct(uid);
    NSUInteger selected = chosen.unsignedIntegerValue;
    if (selected == 0x201B || selected == 0x201C) selected = 0x2019;
    NSMutableArray<UIMenuElement *> *items = [NSMutableArray array];
    for (size_t i = 0; i < sizeof kModelChoices / sizeof *kModelChoices; i++) {
        NSUInteger product = kModelChoices[i].product;
        NSString *symbol = SGRPlayerBluetoothProductSymbol(product);
        if (!symbol) continue;
        UIAction *action = [UIAction actionWithTitle:@(kModelChoices[i].name) image:SGSymbolImage(symbol) identifier:nil
                                             handler:^(__kindof UIAction *a) {
            chooseModel(uid, @(product));
        }];
        if (selected == product) action.state = UIMenuElementStateOn;
        [items addObject:action];
    }
    if (chosen) {
        UIAction *forget = [UIAction actionWithTitle:SGL(@"settings.player.model.forget", @"Don't Specify")
                                               image:SGSymbolImage(@"arrow.uturn.backward") identifier:nil
                                             handler:^(__kindof UIAction *a) {
            chooseModel(uid, nil);
        }];
        [items addObject:[UIMenu menuWithTitle:@"" image:nil identifier:nil options:UIMenuOptionsDisplayInline children:@[forget]]];
    }
    NSString *title = [NSString stringWithFormat:SGL(@"settings.player.model.title", @"Model of %@"), device.portName ?: @""];
    return [UIMenu menuWithTitle:title children:items];
}

@interface SGRModelMenu : NSObject <UIContextMenuInteractionDelegate>
@property (nonatomic, weak) UIView *footer;
@property (nonatomic) CGRect glyphLayout;
@end

@implementation SGRModelMenu
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)interaction
                         configurationForMenuAtLocation:(CGPoint)location {
    UIMenu *menu = modelMenu();
    if (!menu) return nil;
    return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil
        actionProvider:^UIMenu *(NSArray<UIMenuElement *> *suggested) { return menu; }];
}
@end

static void attachModelMenu(UIView *connect, UIView *host) {
    if (!connect) return;
    SGRModelMenu *menu = objc_getAssociatedObject(connect, &kModelMenuKey);
    if (menu) {
        menu.footer = host;
        return;
    }
    menu = [SGRModelMenu new];
    menu.footer = host;
    // The interaction holds its delegate weakly.
    objc_setAssociatedObject(connect, &kModelMenuKey, menu, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [connect addInteraction:[[UIContextMenuInteraction alloc] initWithDelegate:menu]];
}

UIView *SGRPlayerConnectGlyphIn(UIView *host, UIView *connect) {
    if (connect) sg_connect = connect;
    attachModelMenu(connect, host);
    // The enclosing element centers Connect only when it lays out.
    UIView *child = connect;
    while (child != host && child.superview && child.superview != host) child = child.superview;
    [child layoutIfNeeded];
    UIView *glyph = connectGlyphIn(connect);
    static NSUInteger lookedAgain;   // a Connect with no glyph at all is left alone after this many
    if (glyph) lookedAgain = 0;
    if (connect && !glyph && routeActive() && lookedAgain++ < 20) {
        __weak UIView *weakHost = host;
        dispatch_async(dispatch_get_main_queue(), ^{ if (routeActive()) [weakHost setNeedsLayout]; });
    }
    SGForEachView(connect, ^(UIView *view) {
        if ([view isKindOfClass:UILabel.class] || [NSStringFromClass(view.class) containsString:@"MarqueeLabel"]) {
            if ([view respondsToSelector:@selector(text)]) {
                NSString *text = ((UILabel *)view).text, *last = objc_getAssociatedObject(view, &kConnectNameKey);
                if (text != last && ![text isEqual:last]) {
                    sg_connectName = [text copy];
                    [NSNotificationCenter.defaultCenter postNotificationName:SGRPlayerRouteDidChangeNotification object:nil];
                    objc_setAssociatedObject(view, &kConnectNameKey, text, OBJC_ASSOCIATION_COPY_NONATOMIC);
                    dispatch_async(dispatch_get_main_queue(), ^{ updateRemote(); });
                }
            }
            SGRVanish(view);
        }
    });
    if (glyph) standInForConnect((UIImageView *)glyph);
    return glyph;
}
