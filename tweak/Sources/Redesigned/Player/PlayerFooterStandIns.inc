#pragma mark - the Music app's glyphs

// Switched off on the Player page (SGRKeyPlayerMusicIcons), the stand-ins come out of Spotify's glyph views and what
// Spotify drew is given back: Connect's last image, the queue's two colors. Each is kept on its view while a stand-in
// covers it. Switched on again, the next pass of the footer puts the stand-ins back over whatever Spotify draws then.
static char kStandInKey, kClearKey, kSpotifyImageKey, kQueueRestColorKey, kQueueActiveColorKey;
static char kConnectLitKey, kConnectInkKey, kConnectNameKey, kConnectImageDeferredKey;

// The stand-in over `drawn`, while one is shown there; nil once the Music app's glyphs are switched off.
static SGRGlyphView *shownStandIn(UIView *drawn) {
    SGRGlyphView *glyph = objc_getAssociatedObject(drawn, &kStandInKey);
    return glyph.superview == drawn ? glyph : nil;
}

// The Kit's glyph centered inside `drawn`: it takes `drawn`'s hidden, alpha and animations with it.
static SGRGlyphView *standIn(UIView *drawn, NSString *symbol) {
    if (!drawn) return nil;
    SGRGlyphView *glyph = objc_getAssociatedObject(drawn, &kStandInKey);
    if (!glyph) {
        glyph = [[SGRGlyphView alloc] initWithSymbol:symbol pointSize:kLyricsGlyphSize weight:kFooterGlyphWeight];
        glyph.userInteractionEnabled = NO;
        glyph.isAccessibilityElement = NO;
        glyph.tintColor = footerRest(glyph);   // at rest, as the Lyrics glyph while it is off
        if (!sg_standIns) sg_standIns = [NSHashTable weakObjectsHashTable];
        [sg_standIns addObject:glyph];
        // Kept centered when Spotify resizes the view between the footer's passes (a new Connect image of another size).
        glyph.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin
                               | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
        objc_setAssociatedObject(drawn, &kStandInKey, glyph, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (glyph.superview != drawn) [drawn addSubview:glyph];
    CGPoint middle = CGPointMake(CGRectGetMidX(drawn.bounds), CGRectGetMidY(drawn.bounds));
    if (!CGPointEqualToPoint(glyph.center, middle)) glyph.center = middle;
    return glyph;
}

static BOOL connectUsesTint(UIImage *image) {
    return image.renderingMode == UIImageRenderingModeAlwaysTemplate ||
           (image.isSymbolImage && image.renderingMode == UIImageRenderingModeAutomatic);
}

// UIKit's complete tint keeps the symbol as the base and records a token if the input owns one.
static void setStandInInk(SGRGlyphView *glyph, UIImage *symbol, UIColor *lit) {
    if (lit) {
        glyph.image = [symbol imageWithTintColor:lit renderingMode:UIImageRenderingModeAlwaysOriginal];
        SGRPlayerPaintCover(glyph);
    } else {
        glyph.tintColor = footerRest(glyph);
        glyph.image = symbol;
    }
}

// What the footer draws before the route is asked: the player opening after a hidden route check (which clears the
// port's symbol) drew the generic speaker for a frame (issue #131). A Bluetooth output draws its stored product, or the
// neutral glyph while it is read for the first time.
static BOOL bluetoothPort(NSString *port);
static NSString *restingSymbol(void) {
    if (!bluetoothPort(sg_portType) || !SGEnabled(SGRKeyPlayerMusicIcons)) return portSymbol(sg_portType);
    if (!routeActive() || (!sg_routeOwner.window && !sg_sheet))
        return (sg_lastBluetoothUID ? SGRAppleKnownProductSymbol(sg_lastBluetoothUID) : nil) ?: kConnectSymbol;
    AVAudioSessionPortDescription *device = AVAudioSession.sharedInstance.currentRoute.outputs.firstObject;
    return (bluetoothPort(device.portType) ? SGRAppleKnownProductSymbol(device.UID) : nil) ?: kConnectSymbol;
}

static NSString *connectSymbol(BOOL showRemoteSymbol) {
    if (!SGEnabled(SGRKeyPlayerDeviceSymbols)) return kConnectSymbol;
    if (showRemoteSymbol && sg_remoteSymbol) return sg_remoteSymbol;
    if ([sg_portType isEqual:AVAudioSessionPortBuiltInSpeaker] || [sg_portType isEqual:AVAudioSessionPortBuiltInReceiver]) {
        if (!SGFlag(SGRKeyPlayerDeviceSpeakerIcon, NO) || SGRConnectIsPlayingRemotely()) return kConnectSymbol;
        return [sg_portType isEqual:AVAudioSessionPortBuiltInSpeaker] &&
            UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPad ? @"ipad" : @"iphone";
    }
    return sg_portSymbol ?: restingSymbol();
}

static void drawConnect(UIImageView *drawn) {
    if (!routeActive()) {
        sg_connectDrawDeferred = YES;
        return;
    }
    sg_connectDrawDeferred = NO;
    SGRGlyphView *glyph = shownStandIn(drawn);
    NSNumber *lit = objc_getAssociatedObject(drawn, &kConnectLitKey);
    if (!glyph || !lit) return;
    NSString *target = connectSymbol(lit.boolValue);
    UIImage *image = SGSymbolImage(target);
    if (!image) {
        target = kConnectSymbol;
        image = [UIImage systemImageNamed:target];
    }
    [glyph setSymbol:target animated:NO];
    image = [image imageByApplyingSymbolConfiguration:glyph.preferredSymbolConfiguration] ?: image;
    image = [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    UIColor *ink = lit.boolValue && SGEnabled(SGRKeyPlayerLitDevice) ? objc_getAssociatedObject(drawn, &kConnectInkKey) : nil;
    setStandInInk(glyph, image, ink);
    if (glyph.image) {
        [glyph sizeToFit];
        glyph.center = CGPointMake(CGRectGetMidX(drawn.bounds), CGRectGetMidY(drawn.bounds));
    }
}

static void takeConnectImage(UIImageView *drawn);

void SGRPlayerRefreshConnect(void) {
    if (!routeActive()) {
        sg_connectDrawDeferred = YES;
        return;
    }
    sg_connectDrawDeferred = NO;
    for (UIImageView *drawn in sg_connectViews.allObjects) {
        if (objc_getAssociatedObject(drawn, &kConnectImageDeferredKey)) takeConnectImage(drawn);
        else drawConnect(drawn);
    }
    [NSNotificationCenter.defaultCenter postNotificationName:SGRPlayerRouteDidChangeNotification object:nil];
}

static void setConnectInk(UIImageView *drawn, UIColor *ink) {
    objc_setAssociatedObject(drawn, &kConnectLitKey, @(SGRPlayerAccentLike(ink)), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(drawn, &kConnectInkKey, ink, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    drawConnect(drawn);
}
