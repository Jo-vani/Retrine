// Player redesign: the footer as the Music app's row of three glyphs, lyrics, devices and queue, spread
// evenly across the player, and no share button.
//
// Spotify's footer is Connect with the device's name at the leading edge, share, and the queue at the
// trailing edge. Connect and the queue stay Spotify's controls (the device sheet, the remote device
// tint, the Jam avatars) and are only moved, by a translation of the arranged view that holds each: a
// transform survives the stack view laying them out again, and moving the holder keeps its touches
// inside its own bounds. The device name goes transparent, since the glyph alone sits in the middle, and
// Connect's holder takes touches only in a square over the glyph (SGRPlayerCoverConnect).
// Both draw the Music app's glyphs, AirPlay audio and a bulleted list (issue #109): a stand-in inside each of
// Spotify's glyph views, so it is hidden, faded and pulsed with Spotify's own, while Spotify's drawing goes
// clear at its source. Connect's glyph is an image Spotify draws the color into: each new one is read once for
// that color, so a device in use still lights it in the accent (or the cover's, PlayerCoverAccent.x), and is
// swapped for a clear image of its size. The queue's is an SPTEncoreIconView: its foreground colors are kept
// for the stand-in and Spotify's drawn clear. Music app icons on the Player page (SGRKeyPlayerMusicIcons) switches the
// stand-ins off and on while the player is open; the row's places, the hidden device name and the touch square stay.
// Spotify has no lyrics control down here, so that one is the Kit's glyph button, and it turns the
// lyrics in the player on and off (PlayerLyrics.x): on its disc while they are up, dimmed and dead for a
// song that has none. For an episode it opens the transcript. With Music app icons off it draws Spotify's Encore quote pair instead
// (SGRPlayerFooterGlyph), lit and dimmed the same way. In the iPad two column player (PlayerLyrics.x) Lyrics picks the
// side column's lines and a queue glyph of the Kit's, where the row puts Spotify's queue button, picks its queue; each
// is on while its side shows. The same glyph stands in a row Spotify builds without a queue button (a Free account's)
// and opens Playing Next (PlayerQueue.m), as the Music app's row always has its queue, and in place of Spotify's with the
// Music app's queue style (SGRKeyPlayerQueueStyle), where it opens the queue page in the player and is on while it shows.
//
// The bottom stack keeps the Music app's rhythm (keepRhythm): its gaps from the title row down to the footer row are
// Apple's, set as the stack's own spacing, which raises the title row into the cover's band.
//
// The row sits lower than Spotify puts it, just over the home indicator the way the Music app's does
// (issue #54): the footer unit's view is translated down, the controls follow it part of the way, and a
// band of the redesign's hands the touches below the bottom stack's bounds back to the row.
//
// Tree (trees/clean/player/01.txt:295-320): FooterElementsUnit's view 402x44 > UIStackView 382x44 >
// ElementView > ConnectButtonOutputSwitcherViewHolder id=Components.ConnectButtonOutputSwitcher 153x36
// (a 19x19 UIImageView glyph and a MarqueeLabel with the device name), a spacer, a hidden media trimmer,
// ElementView > EncoreButton id=ShareButtonNowPlayingView 44x44, ElementView > Queue control
// id=QueueButtonNowPlaying 47x32 (an 18x18 SPTEncoreIconView id=Encore.IconView glyph, out/rep/ptree.txt:1228-1279).
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Theme/SGRTheme.h"
#import "Redesigned/Kit/SGRPress.h"
#import "Headers/SPTEncoreIconView.h"
#import "Player.h"
#import "Diagnostics/SGPlayerLayout.h"
#import "Redesigned/Theme/PlayerSkin.h"
#import "Shared/Navigation/TabItems.h"
#import "Shared/SpotifyControls/SGControlActivation.h"
#import "PlayerQueue.h"
#import "PlayerPan.h"
#import <UIKit/UIGestureRecognizerSubclass.h>
#import "PlayerConnectVolume.h"
#import "PlayerRouteModel.h"
#import "Shared/Navigation/TabIcons.h"
#import "Shared/Navigation/Links.h"
#import "Shared/Player/PlayerState.h"
#import <AVFoundation/AVFoundation.h>
#import <stdatomic.h>
#import <objc/message.h>

static const CGFloat kLyricsGlyphSize = 20;
// The weight of the row's glyphs. Measured against the Music app's footer at 3x (its lyrics, AirPlay and queue glyphs),
// its strokes stand 2.25 pt thick where regular's stood 1.74 pt, with the glyphs a pixel larger each way: semibold's.
static const UIImageSymbolWeight kFooterGlyphWeight = UIImageSymbolWeightSemibold;
// The platter a pressed glyph of the row sinks into (SGRPress.h), the row's touch square.
static const CGFloat kFooterPlatter = 44;
// Filled while the lyrics are up, and cut out of the disc the Music app marks the control that is on with (markActive).
static NSString *const kLyricsSymbol = @"quote.bubble", *const kLyricsSymbolOpen = @"quote.bubble.fill";
static NSString *lyricsEncore(BOOL open) { return open ? @"quoteActive" : @"quote"; }
static const CGFloat kQuoteScale = 0.875;
// Spotify's glyphs in the footer are drawn this size: the queue's SPTEncoreIconView is 18x18 (out/rep/ptree.txt:1228-1279).
static const CGFloat kEncoreGlyphSide = 18;
// Where the three glyphs sit, as parts of the footer's width.
// (The Music app's lyrics and queue glyphs stand 114 pt either side of the middle on a 402 pt screen.)
static const CGFloat kLeading = 0.216, kMiddle = 0.5, kTrailing = 0.784;
static const CGFloat kGlyphMaxWidth = 30;

// Issue #54: Spotify ends its bottom stack 61pt above the screen's bottom (01.txt:127, 576.67 + 236 of
// 874), so the row's middle sat 83pt up, well clear of the home indicator, and the controls crowded it.
// The Music app keeps that row just over the home indicator: its middle this far above the safe area's
// bottom, and never less than kRowMinBottom above the screen's on a phone without a home indicator.
// (32: measured on the Music app's player at 3x, the glyphs' middle 66 pt over the screen's bottom with a 34 pt
// home indicator, where Spotify's 20 stood 12 pt lower.)
static const CGFloat kRowAboveSafeArea = 32, kRowMinBottom = 34;
// The controls follow a share of the row's move when nothing stands between them, so the gaps above
// and below them even out instead of all the room opening under them. Not while the rhythm below holds them.
static const CGFloat kControlsShare = 0.3;
// The Music app's gaps down its player (iOS 26, design/applemusic-gap item 4), each from the middle of what is above
// unless named: from the artist's last line to the progress bar, from the bar to the play button, and from the play
// button to the volume row (SGRPlayerVolumeToRow goes on to the footer row). Spotify's own were 27, 71 and 55.
// Re-measured against the Music app's player at 3x: 35, 90 and 92 (with SGRPlayerVolumeToRow 50 on to the footer row).
// Against the Music app's player over two animated covers (402 by 874 pt, both titles and artists the same text), the
// artist's line ended 2 pt lower over the bar than its own, with the bar, the controls and the rows below in place: 37.
static const CGFloat kArtistToBar = 37, kBarToPlay = 90, kPlayToVolume = 92;

// "airplayaudio" is the name iOS 16 knows; iOS 18 calls it airplay.audio and keeps this one as its alias.
static NSString *const kConnectSymbol = @"airplayaudio", *const kQueueSymbol = @"list.bullet";

static char kConnectKey, kShareKey, kTrimmerKey, kSharedByKey, kQueueKey, kQueueIconKey, kLyricsGlyphKey, kReachKey, kRowKey;
static char kQueueGlyphKey, kModelMenuKey;
static __weak SGRGlyphButton *sg_queueGlyph;

// StoredSource is a product read before or named by the person (SGRAppleKnownProductSymbol): above the name, which a
// renamed accessory's says nothing about, and below every source that identifies the device now.
typedef NS_ENUM(NSUInteger, ProductSource) {
    PortSource, FlagSource, NameSource, StoredSource, SystemRouteSource, AVOutputSource, BLESource, DirectSource, RouteKindSource
};
static NSHashTable<SGRGlyphButton *> *sg_routeButtons;
static NSHashTable<UIImageView *> *sg_connectViews;
static __weak UIView *sg_connect;
static NSString *sg_connectName;
NSNotificationName const SGRPlayerRouteDidChangeNotification = @"SGRPlayerRouteDidChange";
static __weak UIView *sg_routeOwner;
static __weak UIViewController *sg_sheet;
static NSString *sg_portID;
static NSString *sg_lastBluetoothUID;
static NSUInteger sg_routeGeneration, sg_holdTicket;
static BOOL sg_connectDrawDeferred;
static NSString *sg_portSymbol, *sg_remoteSymbol;
static NSString *sg_portType;
static ProductSource sg_portSource;
static NSString *sg_sheetSymbol;
static NSUInteger sg_sheetSymbolEpoch;
static _Atomic BOOL sg_backgrounded;
static _Atomic BOOL sg_routeActive;
NSNotificationName const SGRLocalProductChanged = @"SGRLocalProductChanged";

// The glyphs at rest are white ADDED to the backdrop in the Music app's footer (measured 0.46 over a dark blue, a dark
// pink and a white cover: 115 to 122 of 255 above it, saturating at white over a light one). Under Increase Contrast
// they are drawn plain, at least the secondary color, rising over a lighter backdrop to what SGRInkPlainAlpha works
// out. Taken again at each new reading of the backdrop (refreshFooterInk).
static const CGFloat kFooterInkAdd = 0.46;
static NSHashTable<SGRGlyphView *> *sg_standIns;

// Drawn plain at the alpha that lands where the Music app's 0.46 added would (SGRInkFor: plusL does not reach the
// backdrop in Spotify's player), in the backdrop's hue (SGRInkPlainColor): over Coldplay's blue sky the Music app's
// glyphs stood +117/+123/+123 above it, sky blue, where plain white stood gray. White of the secondary color's alpha
// under Increase Contrast.
static UIColor *footerRest(UIView *view) {
    CGFloat floorAlpha = SGRIncreaseContrast() ? CGColorGetAlpha(SGRSecondary().CGColor) : kFooterInkAdd;
    return SGRInkPlainColor(view, floorAlpha, kFooterInkAdd);
}

// The row's own glyph buttons in the row's weight (the Kit's are regular).
static void footerWeight(SGRGlyphButton *button) {
    button.glyph.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:kLyricsGlyphSize
                                                                                                weight:kFooterGlyphWeight];
    [button.glyph sizeToFit];
    [button invalidateIntrinsicContentSize];
    [button setNeedsLayout];
}
// Spotify's queue button, taken off the row while the two columns' queue glyph (placeQueueGlyph) stands in its place.
static NSHashTable<UIView *> *sg_queueStoodIn;

// The view the footer's stack view arranges around `view`.
static UIView *arrangedAround(UIView *view, UIView *host) {
    for (UIView *v = view; v && v != host; v = v.superview) {
        if ([v.superview isKindOfClass:UIStackView.class]) return v;
    }
    return nil;
}

// The footer arranges the chip's ElementView before Campfire supplies its content. Swift's lazy
// optional can hold a sentinel, so compare identity with live arranged views, never message the slot.
static UIView *sharedBySlot(id unit, UIStackView *row) {
    Ivar slot = class_getInstanceVariable(object_getClass(unit), "$__lazy_storage_$_sharedByChip");
    if (!slot) return nil;
    const void *value;
    ptrdiff_t offset = ivar_getOffset(slot);
    if (offset < 0 || (size_t)offset + sizeof(value) > class_getInstanceSize(object_getClass(unit))) return nil;
    memcpy(&value, (const uint8_t *)(__bridge const void *)unit + offset, sizeof(value));
    for (UIView *view in row.arrangedSubviews)
        if ((__bridge const void *)view == value) return view;
    return nil;
}

// Where `point` of `view` is in the host with the arranged view's own transform left out.
static CGFloat untransformedX(UIView *arranged, UIView *view, CGPoint point, UIView *host) {
    CGPoint local = [view convertPoint:point toView:arranged];
    CGPoint inRow = CGPointMake(arranged.center.x + local.x - CGRectGetMidX(arranged.bounds), arranged.center.y);
    return [arranged.superview convertPoint:inRow toView:host].x;
}

static CGFloat moveTo(UIView *arranged, UIView *view, CGPoint point, UIView *host, CGFloat x) {
    if (!arranged) return -1;
    CGFloat from = untransformedX(arranged, view, point, host);
    CGAffineTransform transform = CGAffineTransformMakeTranslation(round(x - from), 0);
    if (!CGAffineTransformEqualToTransform(arranged.transform, transform)) arranged.transform = transform;
    return from;
}

#import "Redesigned/Player/PlayerFooterGlyphs.inc"

// The list can take a delayed touch; once the button tracks, the overlay pan can take it instead.
// Keep both waiting through thumb drift, but release a deliberate pull while the finger is down.
static const CGFloat kFooterTapDriftPt = 32;

@interface SGRFooterTapBoundary : UIGestureRecognizer
@end

@implementation SGRFooterTapBoundary {
    CGPoint _start;
}
- (BOOL)shouldBeRequiredToFailByGestureRecognizer:(UIGestureRecognizer *)other {
    return SGRPlayerAncestorPan(self.view, other);
}
- (BOOL)canPreventGestureRecognizer:(UIGestureRecognizer *)other { return NO; }
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (!((UIControl *)self.view).enabled || [event touchesForGestureRecognizer:self].count != 1) {
        self.state = UIGestureRecognizerStateFailed;
        return;
    }
    _start = [touches.anyObject locationInView:nil];
}
- (BOOL)withinTapDrift:(UITouch *)touch {
    CGPoint point = [touch locationInView:nil];
    return hypot(point.x - _start.x, point.y - _start.y) <= kFooterTapDriftPt;
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (![self withinTapDrift:touches.anyObject]) self.state = UIGestureRecognizerStateFailed;
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    self.state = [self withinTapDrift:touches.anyObject] ? UIGestureRecognizerStateRecognized : UIGestureRecognizerStateFailed;
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    self.state = UIGestureRecognizerStateFailed;
}
@end

static void reserveFooterTap(UIView *button) {
    for (UIGestureRecognizer *gesture in button.gestureRecognizers)
        if ([gesture isKindOfClass:SGRFooterTapBoundary.class]) return;
    SGRFooterTapBoundary *boundary = [[SGRFooterTapBoundary alloc] initWithTarget:nil action:nil];
    boundary.cancelsTouchesInView = NO;
    boundary.delaysTouchesBegan = NO;
    boundary.delaysTouchesEnded = NO;
    [button addGestureRecognizer:boundary];
}

#define SGRFooterEncoreClass %c(SPTEncoreIconView)
#import "Redesigned/Player/PlayerFooterDisc.inc"
#undef SGRFooterEncoreClass

#import "Redesigned/Player/PlayerFooterLyrics.inc"

static BOOL routeActive(void) {
    BOOL active = !atomic_load(&sg_backgrounded) && UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
    atomic_store(&sg_routeActive, active);
    return active;
}

static BOOL routeNotificationActive(void) {
    if (atomic_load(&sg_backgrounded)) return NO;
    return NSThread.isMainThread ? routeActive() : atomic_load(&sg_routeActive);
}

static NSString *portSymbol(NSString *port);

#import "Redesigned/Player/PlayerFooterStandIns.inc"

#import "Redesigned/Player/PlayerFooterProducts.inc"

NSString *SGRPlayerLocalProductSymbol(void) {
    return sg_sheetSymbolEpoch == SGRAppleProductsEpoch() ? sg_sheetSymbol : nil;
}

// CarPlay's glyph goes to the sheet too: Spotify's card draws a car there.
static BOOL carPlayPort(NSString *port) {
    return [port isEqual:AVAudioSessionPortCarAudio];
}

static void publishSymbol(NSString *symbol, NSString *port, NSUInteger epoch) {
    if (epoch != SGRAppleProductsEpoch()) return;
    if (([symbol isEqual:portSymbol(port)] && !carPlayPort(port)) || [symbol isEqual:@"headphones"] || [symbol isEqual:kConnectSymbol] ||
        [symbol isEqual:@"person.2.fill"]) symbol = nil;
    BOOL sameEpoch = sg_sheetSymbolEpoch == epoch;
    sg_sheetSymbolEpoch = epoch;
    if ((!symbol || sameEpoch) && (symbol == sg_sheetSymbol || [symbol isEqual:sg_sheetSymbol])) return;
    sg_sheetSymbol = [symbol copy];
    [NSNotificationCenter.defaultCenter postNotificationName:SGRLocalProductChanged object:nil];
}

static void clearPort(NSUInteger epoch) {
    sg_portID = nil;
    sg_portSymbol = nil;
    sg_portSource = PortSource;
    publishSymbol(nil, nil, epoch);
    SGRPlayerRefreshConnect();
}

static void stopHiddenProducts(NSUInteger epoch) {
    SGRAppleProductsStop();
    if (bluetoothPort(sg_portType)) clearPort(epoch);
}

static NSString *sheetProduct(void) {
    // CarPlay's glyph goes to the sheet too: Spotify's card draws a car there.
    return (sg_portSource != PortSource && sg_portSource != RouteKindSource) || carPlayPort(sg_portType) ? sg_portSymbol : nil;
}

static void requestRoute(BOOL resolveProduct);

// An output read for the first time draws the neutral glyph, not the generic speaker, until the read answers or the hold
// (SGRAppleProductHold) runs out: then the route is asked again and the speaker drawn if nothing named the device.
static BOOL holdFirstSight(AVAudioSessionPortDescription *device) {
    NSTimeInterval hold = bluetoothPort(device.portType) ? SGRAppleProductHold(device.UID) : 0;
    if (hold <= 0) return NO;
    NSUInteger ticket = ++sg_holdTicket;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(hold * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (ticket == sg_holdTicket) requestRoute(YES);
    });
    return YES;
}

static void requestRoute(BOOL resolveProduct) {
    if (!routeActive()) return;
    NSUInteger generation = ++sg_routeGeneration;
    NSUInteger epoch = SGRAppleProductsEpoch();
    id remote;
    BOOL elsewhere = SGRConnectObserve(&remote);
    if (epoch != SGRAppleProductsEpoch() || generation != sg_routeGeneration) return;
    sg_remoteSymbol = remoteSymbol(remote);
    if (!SGEnabled(SGRKeyPlayerMusicIcons)) {
        SGRAppleProductsStop();
        sg_portType = nil;
        sg_lastBluetoothUID = nil;
        clearPort(epoch);
        return;
    }
    AVAudioSessionPortDescription *device = AVAudioSession.sharedInstance.currentRoute.outputs.firstObject;
    NSString *port = device.portType;
    sg_portType = port;
    BOOL bluetooth = bluetoothPort(port);
    sg_lastBluetoothUID = bluetooth ? [device.UID copy] : nil;
    NSString *currentUID = bluetooth ? (device.UID.length ? device.UID : nil) : (device.UID ?: port);
    BOOL visible = sg_routeOwner.window || sg_sheet;
    if (bluetooth && !visible) { stopHiddenProducts(epoch); return; }
    // Bluetooth no longer answers (access denied or off): nothing is read, but the stored product (read before or named
    // by the person) and the name still draw the device.
    BOOL terminal = !elsewhere && resolveProduct && bluetooth && SGRAppleProductsTerminal(epoch);
    if (elsewhere || terminal) resolveProduct = NO;
    if (resolveProduct && bluetooth) SGRAppleProductsSelect(device.portName, device.UID, epoch, visible);
    else SGRAppleProductsStop();
    BOOL local = [port isEqual:AVAudioSessionPortBuiltInSpeaker] || [port isEqual:AVAudioSessionPortBuiltInReceiver];
    ProductSource quickSource = PortSource;
    NSString *specific = resolveProduct || terminal ? quickProduct(device, &quickSource) : nil;
    if (!resolveProduct || epoch != sg_sheetSymbolEpoch || !sg_portSymbol || !currentUID ||
        ![sg_portID isEqual:currentUID] || quickSource > sg_portSource ||
        // A fresh read that names another product than the stored one replaces it (issue #131), and a product forgotten
        // or changed in the model menu goes at once.
        ((sg_portSource == BLESource || sg_portSource == StoredSource) &&
         (quickSource != sg_portSource || ![specific isEqual:sg_portSymbol])) ||
        // The first sight's neutral glyph is never kept: past its hold the port's glyph replaces it.
        (bluetooth && [sg_portSymbol isEqual:kConnectSymbol])) {
        sg_portSource = quickSource;
        sg_portSymbol = specific ?: (resolveProduct && holdFirstSight(device) ? kConnectSymbol : portSymbol(port));
    }
    sg_portID = [currentUID copy];
    publishSymbol(elsewhere ? nil : sheetProduct(), port, epoch);
    SGRPlayerRefreshConnect();
    if (!resolveProduct || !visible || local) return;
    Class controller = NSClassFromString(@"MPAVRoutingController");
    SEL get = NSSelectorFromString(@"getActiveRouteWithCompletion:");
    if (![controller respondsToSelector:get]) return;
    void (^reply)(id) = ^(id route) {
        // The completion's own queue: the system's routes and output devices may wait on the media server.
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            // Switched off since it was asked: no device is looked up, its Bluetooth product included.
            if (atomic_load(&sg_backgrounded) || !SGEnabled(SGRKeyPlayerMusicIcons)) return;
            NSString *name;
            ProductSource source = PortSource;
            BOOL split = askFlag(route, @"isSplitRoute");
            if (split || askFlag(route, @"isDeviceSpeakerRoute")) {
                source = RouteKindSource;
                name = split ? @"person.2.fill" : portSymbol(port);
            }
            // CarPlay's glyph is its port's: the route's devices sometimes name a Bluetooth speaker for a moment.
            else if (carPlayPort(port)) name = portSymbol(port);
            else name = deviceSymbol(route, device, &source);
            NSString *line = [NSString stringWithFormat:@"%@ %@ product %@ -> %@ from %lu", NSStringFromClass([route class]),
                              port, sendTo(route, @"productIdentifier", nil), name, (unsigned long)source];
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!routeActive() || generation != sg_routeGeneration || SGRConnectIsPlayingRemotely() ||
                    epoch != SGRAppleProductsEpoch() || (!sg_routeOwner.window && !sg_sheet)) return;
                if (sg_portSource == RouteKindSource ? !route : (currentUID && source < sg_portSource)) return;
                // AirPods coming back from their case: the session already plays to Bluetooth while the system still
                // hands back the iPhone's speaker route, which drew it over the AirPods for 3.5 s on an iPhone 17
                // until the next route notice (issue #131). The next notice asks again.
                if (source == RouteKindSource && !split && bluetoothPort(port)) return;
                if (source == PortSource && holdFirstSight(device)) return;
                static NSString *logged;
                if (![logged isEqual:line]) SGLog(@"redesign player: route %@", logged = line);
                sg_portSymbol = [name copy];
                sg_portSource = source;
                publishSymbol(sheetProduct(), port, epoch);
                SGRPlayerRefreshConnect();
            });
        });
    };
    ((void (*)(id, SEL, id))objc_msgSend)(controller, get, reply);
}

void SGRPlayerWatchProduct(UIViewController *sheet, BOOL visible) {
    if (visible) { sg_sheet = sheet; requestRoute(YES); }
    else if (sg_sheet == sheet) {
        sg_sheet = nil;
        if (!sg_routeOwner.window) stopHiddenProducts(SGRAppleProductsEpoch());
    }
}

static void updateRemote(void) {
    if (!routeActive()) return;
    NSString *remote = remoteSymbol(SGRRemoteConnectEntity());
    if (remote != sg_remoteSymbol && ![remote isEqual:sg_remoteSymbol]) requestRoute(YES);
}

void SGRPlayerMusicIconsChanged(void) {
    if (!SGRedesignedUI()) return;
    SGRAppleProductsInvalidate();
    requestRoute(YES);
}

static void routeWindowChanged(SGRGlyphButton *button) {
    if (button.window) {
        if (!sg_routeButtons) sg_routeButtons = NSHashTable.weakObjectsHashTable;
        [sg_routeButtons addObject:button];
        sg_routeOwner = button;
    } else {
        [sg_routeButtons removeObject:button];
        if (button != sg_routeOwner) return;
        sg_routeOwner = sg_routeButtons.anyObject;
    }
    NSUInteger generation = ++sg_routeGeneration;
    if (!sg_routeOwner.window && !sg_sheet) stopHiddenProducts(SGRAppleProductsEpoch());
    else dispatch_async(dispatch_get_main_queue(), ^{
        if (generation == sg_routeGeneration) requestRoute(YES);
    });
}

#import "Redesigned/Player/PlayerFooterConnect.inc"

void SGRPlayerShowRoute(SGRGlyphView *glyph) {
    BOOL remote = SGRConnectIsPlayingRemotely();
    BOOL lit = remote || (sg_portType && ![sg_portType isEqual:AVAudioSessionPortBuiltInSpeaker]);
    [glyph setSymbol:connectSymbol(remote) animated:NO];
    glyph.tintColor = lit && SGEnabled(SGRKeyPlayerLitDevice) ? SGRPlayerLitColor() : SGRSecondary();
}

NSString *SGRPlayerRouteName(void) {
    if (SGRConnectIsPlayingRemotely()) return sg_connectName ?: sg_connect.accessibilityLabel;
    AVAudioSessionPortDescription *output = AVAudioSession.sharedInstance.currentRoute.outputs.firstObject;
    return [output.portType isEqual:AVAudioSessionPortBuiltInSpeaker] ? nil : output.portName;
}

// Spotify's Connect holder listens to a tap recognizer; its nested control ignores activation.
static BOOL fireTapRecognizers(UIView *view) {
    Ivar targetsIvar = class_getInstanceVariable(UIGestureRecognizer.class, "_targets");
    if (!targetsIvar || *ivar_getTypeEncoding(targetsIvar) != '@') return NO;
    for (UITapGestureRecognizer *recognizer in view.gestureRecognizers) {
        if (![recognizer isKindOfClass:UITapGestureRecognizer.class] || !recognizer.enabled ||
            recognizer.numberOfTapsRequired != 1 || recognizer.numberOfTouchesRequired != 1) continue;
        id pairs = object_getIvar(recognizer, targetsIvar);
        if (![pairs isKindOfClass:NSArray.class]) continue;
        for (id pair in pairs) {
            Ivar targetIvar = class_getInstanceVariable([pair class], "_target");
            Ivar actionIvar = class_getInstanceVariable([pair class], "_action");
            if (!targetIvar || !actionIvar || *ivar_getTypeEncoding(targetIvar) != '@' ||
                strcmp(ivar_getTypeEncoding(actionIvar), @encode(SEL)) || !SGIvarFitsWord(pair, actionIvar)) continue;
            id target = object_getIvar(pair, targetIvar);
            SEL action;
            memcpy(&action, (char *)(__bridge void *)pair + ivar_getOffset(actionIvar), sizeof(action));
            if (!target || !action || ![target respondsToSelector:action]) continue;
            NSMethodSignature *signature = [target methodSignatureForSelector:action];
            if (signature.numberOfArguments == 2) ((void (*)(id, SEL))objc_msgSend)(target, action);
            else if (signature.numberOfArguments == 3 && *[signature getArgumentTypeAtIndex:2] == '@')
                ((void (*)(id, SEL, id))objc_msgSend)(target, action, recognizer);
            else continue;
            return YES;
        }
    }
    return NO;
}

void SGRPlayerOpenConnect(void) {
    if (!fireTapRecognizers(sg_connect)) SGRActivate(sg_connect);
}

// The queue's state as Spotify sets it, for the stand-in; Spotify's own glyph is drawn in clear.
static void tintQueueStandIn(SPTEncoreIconView *icon) {
    SGRGlyphView *glyph = shownStandIn(icon);
    if (!glyph) return;
    UIColor *active = objc_getAssociatedObject(icon, &kQueueActiveColorKey);
    setStandInInk(glyph, [UIImage systemImageNamed:glyph.symbol withConfiguration:glyph.preferredSymbolConfiguration], icon.isActive ? active : nil);
}

static void standInForQueue(SPTEncoreIconView *icon) {
    if (![icon isKindOfClass:%c(SPTEncoreIconView)]) return;
    BOOL on = SGEnabled(SGRKeyPlayerMusicIcons);
    SGRGlyphView *shown = shownStandIn(icon);
    if (on == (shown != nil)) return;
    // Spotify's colors: read while Spotify's drawing is its own, before the stand-in goes in; kept from then on by the
    // setters below, and handed back through them once it is out again.
    UIColor *color, *active;
    if (on) {
        color = icon.foregroundColor;
        active = icon.activeForegroundColor;
        standIn(icon, kQueueSymbol);
    } else {
        color = objc_getAssociatedObject(icon, &kQueueRestColorKey);
        active = objc_getAssociatedObject(icon, &kQueueActiveColorKey);
        [shown removeFromSuperview];
    }
    // Both always, nil included: going in, so each is recorded afresh (a record from an earlier time on would otherwise
    // come back); going out, so a color Spotify reset to nil meanwhile is nil again, not the clear put in its place.
    icon.foregroundColor = color;
    icon.activeForegroundColor = active;
    tintQueueStandIn(icon);
}

%hook SPTEncoreIconView
// The stand-in does not take the color at rest, only the active one; both are kept to give back.
- (void)setForegroundColor:(UIColor *)color {
    BOOL ours = shownStandIn(self) != nil;
    if (ours) objc_setAssociatedObject(self, &kQueueRestColorKey, color, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    %orig(ours ? UIColor.clearColor : color);
}
- (void)setActiveForegroundColor:(UIColor *)color {
    BOOL ours = shownStandIn(self) != nil;
    if (ours) objc_setAssociatedObject(self, &kQueueActiveColorKey, color, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    %orig(ours ? UIColor.clearColor : color);
    if (ours) tintQueueStandIn(self);
}
- (void)setIsActive:(BOOL)active {
    %orig;
    tintQueueStandIn(self);
}
%end

#import "Redesigned/Player/PlayerFooterRow.inc"

#pragma mark - lower down

// Moved down, the row is drawn partly below the bottom stack it is arranged in, and UIKit does not look
// into a view for a touch outside its bounds. This band over the part that hangs out hands such a touch
// to the row itself, and lets every other one through.
@interface SGRFooterReach : UIView
@property (nonatomic, weak) UIView *row;
@end

@implementation SGRFooterReach
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *row = self.row;
    // Its own band only: lifted back on top (placeReach), it is over views that take the touches elsewhere.
    if (![self pointInside:point withEvent:event] || !row.window || row.alpha < 0.01 || row.hidden) return nil;
    UIView *hit = [row hitTest:[row convertPoint:point fromView:self] withEvent:event];
    return hit == row ? nil : hit;
}
@end

// The band of `row`, in `stack`, over `band` of `player`. Spotify holds a podcast episode's player and a track's in units
// of their own, each row in a bottom stack of its own, and on every switch between them takes its views out of the player
// and puts the new kind's back on top: the bottom stack and, after it, a plain view over the strip under it, the band's
// strip (Spotify 9.2.0, music, an episode, music again). A band put in before stays under them, its touches taken by that
// view, and the band of a row that has left stays in the player. So a band whose row is no longer in the player goes,
// a row that does not hang out of its stack by a pixel has none, and a band its stack has come over goes back on top.
static void placeReach(UIView *row, UIView *stack, UIView *player, CGRect band, CGFloat scale) {
    SGRFooterReach *reach = objc_getAssociatedObject(row, &kReachKey);
    for (UIView *view in player.subviews) {
        if ([view isKindOfClass:SGRFooterReach.class] && view != reach && ![((SGRFooterReach *)view).row isDescendantOfView:player])
            [view removeFromSuperview];
    }
    if (band.size.height * scale < 1) {
        [reach removeFromSuperview];
        return;
    }
    if (!reach) {
        reach = [SGRFooterReach new];
        reach.row = row;
        objc_setAssociatedObject(row, &kReachKey, reach, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSArray<UIView *> *siblings = player.subviews;
    if (reach.superview != player) [player addSubview:reach];
    else if ([siblings indexOfObject:reach] < [siblings indexOfObject:stack]) [player bringSubviewToFront:reach];
    if (!CGRectEqualToRect(reach.frame, band)) reach.frame = band;
}

static UIViewController *unitOf(UIView *view) {
    UIResponder *next = view.nextResponder;
    return [next isKindOfClass:UIViewController.class] && ((UIViewController *)next).viewIfLoaded == view ? (UIViewController *)next : nil;
}

// The arranged view drawn right above `row` in its stack, by where the stack put them.
static UIView *rowAbove(UIView *row) {
    UIView *best = nil;
    CGFloat top = row.center.y - row.bounds.size.height / 2, bestBottom = -CGFLOAT_MAX;
    // The volume row lives in the same stack, between the controls and the footer: it is not what is above, or the
    // controls would be taken for something else whenever it ends within a point of the footer (the AI DJ's gap does).
    static Class volumeRow;
    if (!volumeRow) volumeRow = NSClassFromString(@"SGRVolumeRow");
    for (UIView *sibling in row.superview.subviews) {
        if (sibling == row || sibling.hidden || sibling.alpha < 0.01 || sibling.bounds.size.height < 1) continue;
        if (volumeRow && [sibling isKindOfClass:volumeRow]) continue;
        CGFloat bottom = sibling.center.y + sibling.bounds.size.height / 2;
        if (bottom <= top + 1 && bottom > bestBottom) {
            best = sibling;
            bestBottom = bottom;
        }
    }
    return best;
}

#pragma mark - margins and rhythm

static char kMarginInsetKey, kMarginOriginalsKey, kMarginContentKey;

// +1 for a constraint on the leading side of `view` that moves it in as its constant grows, -1 for one that moves it
// out, and on the trailing side the other way round; 0 for any other.
static CGFloat insetSign(NSLayoutConstraint *constraint, UIView *view) {
    BOOL first = constraint.firstItem == view;
    if (!first && constraint.secondItem != view) return 0;
    NSLayoutAttribute attribute = first ? constraint.firstAttribute : constraint.secondAttribute;
    CGFloat side = attribute == NSLayoutAttributeLeading || attribute == NSLayoutAttributeLeft ? 1
                 : attribute == NSLayoutAttributeTrailing || attribute == NSLayoutAttributeRight ? -1 : 0;
    return first ? side : -side;
}

// The inset goes into the constants of Spotify's constraints that hold the view's sides in its superview, so the
// constraints inside it lay its content out for the new width. Each constraint's own constant is kept to add to, and a
// constraint Spotify makes anew is taken up on the next pass. For a row pinned to the unit, its native margin is
// in the pin, not in the frame (which can still be the reused row's last adjusted frame). Where the content starts in
// the view is Spotify's only until the view is inset: the narrowed title row lays its content out anew (the title 8 pt
// in for 12 on the next pass, 9.2.0), and an inset measured from that changed pass by pass, the row left 24, 32 or
// 36 pt in by where the passes stopped (issue #35). So it is read once the view is inset and kept for as long as it is.
// A view not inset still shows Spotify's own layout and is read on every pass: a title row first read while it held
// a video podcast's thumbnail (the title 60 pt in, so no inset) is read again without it.
void SGRPlayerHoldMargin(UIView *view, CGFloat contentX) {
    UIView *unit = view.superview;
    if (!unit) return;
    NSNumber *content = objc_getAssociatedObject(view, &kMarginContentKey);
    if (!content || [objc_getAssociatedObject(view, &kMarginInsetKey) doubleValue] <= 0)
        objc_setAssociatedObject(view, &kMarginContentKey, content = @(contentX), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    contentX = content.doubleValue;
    NSMapTable<NSLayoutConstraint *, NSNumber *> *originals = objc_getAssociatedObject(view, &kMarginOriginalsKey);
    BOOL rtl = unit.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    NSNumber *inset = nil;
    for (NSLayoutConstraint *pin in unit.constraints) {
        if (!pin.active || pin.relation != NSLayoutRelationEqual || pin.multiplier != 1 ||
            pin.firstAttribute != pin.secondAttribute ||
            (pin.firstAttribute != NSLayoutAttributeLeading && pin.firstAttribute != (rtl ? NSLayoutAttributeRight : NSLayoutAttributeLeft))) continue;
        id edge = pin.firstItem == view ? pin.secondItem : pin.secondItem == view ? pin.firstItem : nil;
        CGRect anchor = unit.bounds;
        if ([edge isKindOfClass:UILayoutGuide.class] && [(UILayoutGuide *)edge owningView] == unit)
            anchor = [(UILayoutGuide *)edge layoutFrame];
        else if (edge != unit) continue;
        NSNumber *original = [originals objectForKey:pin] ?: @(pin.constant);
        CGFloat from = original.doubleValue * insetSign(pin, view)
            + (rtl ? CGRectGetMaxX(unit.bounds) - CGRectGetMaxX(anchor) : CGRectGetMinX(anchor) - CGRectGetMinX(unit.bounds));
        CGFloat wanted = SGRPlayerSideMargin - from - contentX;
        inset = @(wanted > 0 && view.bounds.size.width > 2 * wanted ? round(wanted) : 0);
        break;
    }
    // Unknown pin arrangements keep the previously measured native margin.
    NSNumber *lastInset = objc_getAssociatedObject(view, &kMarginInsetKey);
    if (!inset) inset = lastInset;
    else if (![inset isEqual:lastInset])
        objc_setAssociatedObject(view, &kMarginInsetKey, inset, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!inset) {
        CGRect frame = view.frame;
        CGFloat from = rtl ? CGRectGetMaxX(unit.bounds) - CGRectGetMaxX(frame) : CGRectGetMinX(frame) - CGRectGetMinX(unit.bounds);
        CGFloat wanted = SGRPlayerSideMargin - (from + contentX);
        inset = @(wanted > 0 && frame.size.width > 2 * wanted ? round(wanted) : 0);
        objc_setAssociatedObject(view, &kMarginInsetKey, inset, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        NSUInteger sides = 0;
        for (NSLayoutConstraint *constraint in unit.constraints) sides += insetSign(constraint, view) != 0;
        SGLog(@"redesign player: %@ inset %@ pt to the player's margin through %lu constraints", NSStringFromClass(view.class), inset, (unsigned long)sides);
    }
    if (!originals) {
        originals = [NSMapTable weakToStrongObjectsMapTable];
        objc_setAssociatedObject(view, &kMarginOriginalsKey, originals, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    BOOL changed = NO;
    for (NSLayoutConstraint *constraint in unit.constraints) {
        CGFloat sign = insetSign(constraint, view);
        if (!sign || !constraint.active) continue;
        NSNumber *original = [originals objectForKey:constraint];
        if (!original) [originals setObject:(original = @(constraint.constant)) forKey:constraint];
        CGFloat constant = original.doubleValue + sign * inset.doubleValue;
        CGFloat before = constraint.constant;
        if (before != constant) {
            constraint.constant = constant;
            changed = YES;
        }
        SGLayoutRecord(SGLayoutPin, (SGLayoutDetail){.row = view, .container = unit, .before = before,
            .after = constant, .inset = sign * inset.doubleValue, .changed = before != constant});
    }
    SGLayoutRecord(SGLayoutMargin, (SGLayoutDetail){.row = view, .container = unit,
        .before = lastInset.doubleValue, .after = inset.doubleValue, .inset = contentX, .changed = changed});
}

// The Music app's rhythm in Spotify's bottom stack, by the stack's own spacing after the title row, the progress bar
// and the controls: Spotify pins the stack's bottom, so room added there raises everything over it, the title row into
// the cover's band, and the room inside the stack opens as the Music app's. Measured from where Spotify's layout puts
// each, the moves this file and PlayerLyrics.x add left out, so a pass that finds the gaps right changes nothing.
// Only in a player taller than wide with one column, and only the ordinary player's units (found by Spotify's ids);
// elsewhere, or when one is missing, Spotify's own spacing comes back.
static char kArtistKey, kSliderKey, kChapterSliderKey, kPlayKey, kRhythmKey;

static UIView *arrangedIn(UIStackView *stack, UIView *view, BOOL visibleOnly) {
    for (UIView *v = view; v; v = v.superview) {
        if (visibleOnly && v.hidden) return nil;
        if (v.superview == stack) return [stack.arrangedSubviews containsObject:v] ? v : nil;
    }
    return nil;
}

static BOOL sliderInnerBranchVisible(UIView *slider, UIView *arranged) {
    if (!slider || !arranged || arranged.hidden) return NO;
    // Check inner wrappers strictly below the arranged unit so lyrics fadeControls (arranged.alpha = 0) keeps rhythm.
    for (UIView *v = slider; v && v != arranged; v = v.superview) {
        if (v.hidden || v.alpha <= 0.01) return NO;
    }
    return YES;
}

static UIView *rhythmSliderIn(UIStackView *stack) {
    UIView *standard = SGRFindByIdentifier(stack, @"SPTNowPlayingSliderV2", &kSliderKey);
    BOOL standardVisible = sliderInnerBranchVisible(standard, arrangedIn(stack, standard, YES));
    if (standardVisible && standard.bounds.size.height >= 1) return standard;
    UIView *chapter = SGRFindByIdentifier(stack, @"ProgressBar.AudioScrubberView.Slider", &kChapterSliderKey);
    BOOL chapterVisible = sliderInnerBranchVisible(chapter, arrangedIn(stack, chapter, YES));
    if (chapterVisible && chapter.bounds.size.height >= 1) return chapter;
    // Retain a mounted slider from a visible branch before its first non-zero frame so pending.slider discovers it;
    // rhythmReady enforces bounds.size.height >= 1 for measurement.
    if (standardVisible) return standard;
    if (chapterVisible) return chapter;
    return nil;
}

static BOOL isDJPlayer(UIView *row, UIView *controls) {
    NSString *rowClass = NSStringFromClass(row.class);
    if ([rowClass containsString:@"DJMFooterUnitView"]) return YES;
    NSString *rowUnit = NSStringFromClass(unitOf(row).class);
    if ([rowUnit containsString:@"DJMFooterUnitViewController"]) return YES;
    NSString *controlsUnit = NSStringFromClass(unitOf(controls).class);
    return [controlsUnit containsString:@"DJMHeadUnitViewController"];
}

static BOOL videoSurfaceActive(UIView *view) {
    SEL sel = @selector(isAttached);
    if (![view respondsToSelector:sel]) return NO;
    IMP imp = [view methodForSelector:sel];
    return imp ? ((BOOL (*)(id, SEL))imp)(view, sel) : NO;
}

static void refreshVideoRhythmForSurface(UIView *surface);

@interface SGRInlinePlacement : NSObject
@property(nonatomic, weak) UIView *container;
@property(nonatomic, strong) CALayer *layer;
@property(nonatomic) CGAffineTransform native, applied;
@end
@implementation SGRInlinePlacement
- (void)setContainer:(UIView *)container {
    if (_layer == container.layer) return;
    [_layer removeObserver:self forKeyPath:@"position"];
    _container = container;
    _layer = container.layer;
    [_layer addObserver:self forKeyPath:@"position" options:0 context:NULL];
}
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    SGLayoutScope(SGLayoutPositionKVO, _container);
    refreshVideoRhythmForSurface(_container);
}
- (void)dealloc {
    [_layer removeObserver:self forKeyPath:@"position"];
}
@end
static char kInlinePlacement;

static void placeInlineContainer(UIView *player, UIView *container, CGFloat delta) {
    SGRInlinePlacement *placement = objc_getAssociatedObject(player, &kInlinePlacement);
    UIView *old = placement.container;
    BOOL owns = old && CGAffineTransformEqualToTransform(old.transform, placement.applied);
    if (old != container && owns) old.transform = placement.native;
    if (!container) {
        if (placement) objc_setAssociatedObject(player, &kInlinePlacement, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    if (!placement) {
        placement = [SGRInlinePlacement new];
        objc_setAssociatedObject(player, &kInlinePlacement, placement, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (old != container || !owns) placement.native = container.transform;
    placement.container = container;
    CGAffineTransform target = container.transform;
    target.ty += delta;
    placement.applied = target;
    if (!CGAffineTransformEqualToTransform(container.transform, target)) container.transform = target;
}

typedef struct {
    __unsafe_unretained UIView *surface, *cell;
    CGFloat otherBottom;
    BOOL horizontalPage, ordinaryPage;
} SGRVideoGeometry;

static void scanVideoBottom(UIView *root, UIView *player, UIView *skip, UIView *cell, CGFloat stackTop, SGRVideoGeometry *video) {
    if (!root || root == skip || root.hidden || root.alpha <= 0.01) return;
    Class cls = root.class;
    if (SGClassNamed(cls, @"VerticalVideoCellImplementation")) return;
    BOOL horizontal = SGClassNamed(cls, @"HorizontalVideoCellImpl");
    if (horizontal) cell = root;
    if (horizontal || SGClassNamed(cls, @"CoverArtCellImpl") || SGClassNamed(cls, @"VideoFirstPlaceholderCellImplementation")) {
        CGRect visible = CGRectIntersection([root convertRect:root.bounds toView:player], player.bounds);
        if (!CGRectIsEmpty(visible) && CGRectContainsPoint(visible, CGPointMake(CGRectGetMidX(player.bounds), CGRectGetMidY(visible)))) {
            if (horizontal) video->horizontalPage = YES;
            else video->ordinaryPage = YES;
        }
    }
    if (SGClassNamed(cls, @"SPTVideoSurfaceImpl")) {
        if (videoSurfaceActive(root)) {
            CGRect rect = [root convertRect:root.bounds toView:player];
            CGRect visible = CGRectIntersection(rect, player.bounds);
            if (!CGRectIsNull(visible) && visible.size.width >= 1 && visible.size.height >= 1) {
                CGFloat top = CGRectGetMinY(visible);
                CGFloat bottom = CGRectGetMaxY(visible);
                // Full-bleed background/vertical surfaces sit behind the stack and cannot be cleared by removing spacing.
                if (!(top <= 1 && bottom > stackTop)) {
                    if (!video->surface && cell && rect.size.width > rect.size.height &&
                        player.window.traitCollection.userInterfaceIdiom == UIUserInterfaceIdiomPhone &&
                        CGRectContainsPoint(visible, CGPointMake(CGRectGetMidX(player.bounds), CGRectGetMidY(visible)))) {
                        video->surface = root;
                        video->cell = cell;
                    } else video->otherBottom = MAX(video->otherBottom, bottom);
                }
            }
        }
        return;
    }
    for (UIView *child in root.subviews) {
        scanVideoBottom(child, player, skip, cell, stackTop, video);
    }
}

static CGFloat placeInlineVideo(UIView *player, SGRVideoGeometry video, CGFloat baseStackTop, CGFloat controlsExtra) {
    UIView *surface = video.surface, *cell = video.cell;
    CGFloat surfaceBottom = video.otherBottom;
    if (cell) {
        // The page is inside a clipped collection. Move its enclosing player layer, including Spotify's overlays.
        UIView *container = cell;
        while (container.superview != player) container = container.superview;
        CGRect rect = [surface convertRect:surface.bounds toView:player];
        CGFloat top = MAX(player.window.safeAreaInsets.top, SGRPlayerLiveRowBottomIn(player));
        CGFloat mid = MAX(top + rect.size.height / 2, MIN(SGRPlayerPlayingSlotY(player),
                          baseStackTop - controlsExtra - rect.size.height / 2));
        if (container.bounds.size.width > container.bounds.size.height)
            placeInlineContainer(player, container, mid - CGRectGetMidY(rect));
        else placeInlineContainer(player, nil, 0);
        surfaceBottom = MAX(surfaceBottom, CGRectGetMaxY([surface convertRect:surface.bounds toView:player]));
    } else placeInlineContainer(player, nil, 0);
    return surfaceBottom;
}

// Where `y` of `view` is in `player`, its arranged view's transform left out.
static CGFloat untransformedY(UIStackView *stack, UIView *arranged, UIView *view, CGFloat y, UIView *player) {
    CGFloat local = [view convertPoint:CGPointMake(0, y) toView:arranged].y - CGRectGetMinY(arranged.bounds);
    CGFloat top = arranged.center.y - arranged.bounds.size.height / 2;
    return [stack convertPoint:CGPointMake(0, top + local) toView:player].y;
}

// YES when the spacing changed.
static BOOL spaceAfter(UIStackView *stack, UIView *view, CGFloat spacing) {
    CGFloat before = [stack customSpacingAfterView:view];
    if (fabs(before - spacing) < 0.5) return NO;
    [stack setCustomSpacing:spacing afterView:view];
    SGLayoutRecord(SGLayoutSpacing, (SGLayoutDetail){.row = stack, .container = view,
        .before = before, .after = spacing, .changed = YES});
    NSHashTable<UIView *> *spaced = objc_getAssociatedObject(stack, &kRhythmKey);
    if (!spaced) {
        spaced = [NSHashTable weakObjectsHashTable];
        objc_setAssociatedObject(stack, &kRhythmKey, spaced, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [spaced addObject:view];
    return YES;
}

typedef struct {
    __unsafe_unretained UIView *view;
    CGFloat laidOut, extra;
    BOOL valid;
} SGRRhythmGap;

// From `gap` to `target`, by the spacing after `view`. The spacing the measured frames were laid out with is read from
// the frames themselves (the room between `view` and the arranged view after it), not from the stack's setting, which
// may be ahead of a layout still to come: a pass before it would add the same room again. Never under Spotify's own
// spacing, and never more than the target over it.
static SGRRhythmGap measureGap(UIStackView *stack, UIView *view, CGFloat gap, CGFloat target) {
    NSArray<UIView *> *arranged = stack.arrangedSubviews;
    NSUInteger index = [arranged indexOfObject:view];
    UIView *next = nil;
    for (NSUInteger i = index + 1; index != NSNotFound && i < arranged.count && !next; i++) {
        if (!arranged[i].hidden) next = arranged[i];
    }
    if (!next) return (SGRRhythmGap){0};
    CGFloat laidOut = (next.center.y - next.bounds.size.height / 2) - (view.center.y + view.bounds.size.height / 2);
    CGFloat desired = round(MIN(MAX(stack.spacing, laidOut + target - gap), stack.spacing + target));
    return (SGRRhythmGap){ view, laidOut, MAX(0, desired - stack.spacing), YES };
}

static void clampGapsForVideo(UIStackView *stack, UIView *player, SGRRhythmGap *gaps, NSUInteger count, SGRVideoGeometry video) {
    CGFloat currentStackTop = CGRectGetMinY([stack convertRect:stack.bounds toView:player]);
    CGFloat baseStackTop = currentStackTop;
    CGFloat idealTotal = 0;
    for (NSUInteger i = 0; i < count; i++) {
        if (!gaps[i].valid) continue;
        baseStackTop += gaps[i].laidOut - stack.spacing;
        idealTotal += gaps[i].extra;
    }
    CGFloat videoBottom = placeInlineVideo(player, video, baseStackTop, gaps[count - 1].extra);
    if (videoBottom == -CGFLOAT_MAX) return;
    CGFloat maxExtra = MAX(0, floor(baseStackTop - videoBottom));
    if (idealTotal <= maxExtra) return;
    if (maxExtra <= 0) {
        for (NSUInteger i = 0; i < count; i++) gaps[i].extra = 0;
        return;
    }
    // Spend clearance above transport first; volume and transport share the footer's audio anchor.
    NSUInteger controls = count - 1;
    CGFloat upper = idealTotal - gaps[controls].extra;
    gaps[controls].extra = MIN(gaps[controls].extra, maxExtra);
    CGFloat scale = upper > 0 ? (maxExtra - gaps[controls].extra) / upper : 0;
    for (NSUInteger i = 0; i < controls; i++) {
        if (gaps[i].valid) gaps[i].extra = floor(gaps[i].extra * scale);
    }
}

static BOOL applyGap(UIStackView *stack, SGRRhythmGap gap) {
    if (!gap.valid) return NO;
    CGFloat spacing = stack.spacing + gap.extra;
    if (gap.extra == 0 && [stack customSpacingAfterView:gap.view] == UIStackViewSpacingUseDefault) return NO;
    return spaceAfter(stack, gap.view, spacing);
}

static BOOL dropSpacingExcept(UIStackView *stack, UIView *keep) {
    NSHashTable<UIView *> *spaced = objc_getAssociatedObject(stack, &kRhythmKey);
    BOOL changed = NO;
    for (UIView *view in spaced.allObjects) {
        if (view == keep) continue;
        if ([stack customSpacingAfterView:view] != UIStackViewSpacingUseDefault) {
            [stack setCustomSpacing:UIStackViewSpacingUseDefault afterView:view];
            changed = YES;
        }
        [spaced removeObject:view];
    }
    return changed;
}

static BOOL dropRhythm(UIStackView *stack) {
    return dropSpacingExcept(stack, nil);
}

typedef struct {
    __unsafe_unretained UIView *artist, *slider, *play, *info, *duration, *controls;
} SGRRhythmUnits;

typedef NS_ENUM(NSUInteger, SGRRhythmState) {
    SGRRhythmNone,
    SGRRhythmControls,
    SGRRhythmFull,
};

static BOOL rhythmReady(UIStackView *stack, SGRRhythmUnits *u) {
    if (stack.hidden || u->artist.bounds.size.height < 1 || u->slider.bounds.size.height < 1 || u->play.bounds.size.height < 1) return NO;
    u->info = arrangedIn(stack, u->artist, YES);
    u->duration = arrangedIn(stack, u->slider, YES);
    u->controls = arrangedIn(stack, u->play, YES);
    if (!sliderInnerBranchVisible(u->slider, u->duration)) return NO;
    NSArray<UIView *> *arranged = stack.arrangedSubviews;
    return u->info && u->duration && u->controls && [arranged indexOfObject:u->info] < [arranged indexOfObject:u->duration]
        && [arranged indexOfObject:u->duration] < [arranged indexOfObject:u->controls];
}

static BOOL controlsRhythmReady(UIStackView *stack, UIView *row, SGRRhythmUnits *u) {
    if (stack.hidden || u->play.bounds.size.height < 1) return NO;
    u->controls = arrangedIn(stack, u->play, YES);
    UIView *footer = arrangedIn(stack, row, YES);
    if (!u->controls || !footer) return NO;
    NSArray<UIView *> *arranged = stack.arrangedSubviews;
    return [arranged indexOfObject:u->controls] < [arranged indexOfObject:footer] && isDJPlayer(row, u->controls);
}

// Which rhythm holds the stack: `rowMiddle` is where the footer row's middle ends up in `player`. `respaced`
// says whether a spacing changed, which moves the stack's views only once the player lays the stack out again.
static SGRRhythmState keepRhythm(UIStackView *stack, UIView *player, UIView *row, CGFloat rowMiddle, BOOL wanted, SGRRhythmUnits u, SGRVideoGeometry video, BOOL *respaced) {
    *respaced = NO;
    BOOL full = wanted && rhythmReady(stack, &u);
    SGRPlayerStackWithoutVolume(player, full && !SGRPlayerVolumeOn());
    if (!wanted) {
        *respaced = dropRhythm(stack);
        return SGRRhythmNone;
    }
    CGFloat toRow = kPlayToVolume + (SGRPlayerVolumeOn() ? SGRPlayerVolumeToRow : 0);
    if (full) {
        CGFloat artistBottom = untransformedY(stack, u.info, u.artist, CGRectGetMaxY(u.artist.bounds), player);
        CGFloat bar = untransformedY(stack, u.duration, u.slider, CGRectGetMidY(u.slider.bounds), player);
        CGFloat playMiddle = untransformedY(stack, u.controls, u.play, CGRectGetMidY(u.play.bounds), player);
        SGRRhythmGap gaps[3] = {
            measureGap(stack, u.info, bar - artistBottom, kArtistToBar),
            measureGap(stack, u.duration, playMiddle - bar, kBarToPlay),
            measureGap(stack, u.controls, rowMiddle - playMiddle, toRow),
        };
        clampGapsForVideo(stack, player, gaps, 3, video);
        BOOL afterInfo = applyGap(stack, gaps[0]);
        BOOL afterBar = applyGap(stack, gaps[1]);
        BOOL afterControls = applyGap(stack, gaps[2]);
        *respaced = afterInfo || afterBar || afterControls;
        static dispatch_once_t once;
        dispatch_once(&once, ^{
            SGLog(@"redesign player: rhythm from gaps %.0f, %.0f and %.0f to the Music app's %.0f, %.0f and %.0f", bar - artistBottom,
                  playMiddle - bar, rowMiddle - playMiddle, kArtistToBar, kBarToPlay, toRow);
        });
        return SGRRhythmFull;
    }
    if (controlsRhythmReady(stack, row, &u)) {
        BOOL cleared = dropSpacingExcept(stack, u.controls);
        CGFloat playMiddle = untransformedY(stack, u.controls, u.play, CGRectGetMidY(u.play.bounds), player);
        SGRRhythmGap gap = measureGap(stack, u.controls, rowMiddle - playMiddle, toRow);
        clampGapsForVideo(stack, player, &gap, 1, video);
        BOOL afterControls = applyGap(stack, gap);
        *respaced = cleared || afterControls;
        return SGRRhythmControls;
    }
    *respaced = dropRhythm(stack);
    return SGRRhythmNone;
}

// The stack moves its views for new spacing only when the player lays it out, a pass the footer's own is part of and
// must not run again from inside: measured before it, the volume row stood against the controls' old place, over them,
// and nothing laid the footer out again (its size had not changed). So one pass of the player's, out of every layout, on
// the next turn of the run loop. A native mode switch can also move the bottom pin during that pass. Measure again
// outside layout so newly changed spacing is applied; callbacks during layout cannot start a competing pass.
static char kRhythmPendingKey, kVideoRefreshPendingKey;
static BOOL sg_rhythmSettling;
static NSMapTable<UIView *, UIView *> *sg_playerRows;

static void settleRhythm(UIView *player, UIView *row) {
    if (sg_rhythmSettling || objc_getAssociatedObject(player, &kRhythmPendingKey)) return;
    objc_setAssociatedObject(player, &kRhythmPendingKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIView *weakPlayer = player, *weakRow = row;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIView *settledPlayer = weakPlayer, *settledRow = weakRow;
        if (!settledPlayer) return;
        objc_setAssociatedObject(settledPlayer, &kRhythmPendingKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!settledPlayer.window || settledRow.superview.superview != settledPlayer) return;
        sg_rhythmSettling = YES;
        [settledPlayer setNeedsLayout];
        [settledPlayer layoutIfNeeded];
        sg_rhythmSettling = NO;
        SGRPlayerLowerRow(settledRow);
    });
}

static BOOL hasAttachedVideoSurface(UIView *view) {
    if (SGClassNamed(view.class, @"SPTVideoSurfaceImpl")) return videoSurfaceActive(view);
    for (UIView *child in view.subviews) {
        if (hasAttachedVideoSurface(child)) return YES;
    }
    return NO;
}

static void refreshVideoRhythmForSurface(UIView *surface) {
    if (!surface) return;
    if (!NSThread.isMainThread) {
        __weak UIView *weakSurface = surface;
        dispatch_async(dispatch_get_main_queue(), ^{
            UIView *liveSurface = weakSurface;
            if (liveSurface) refreshVideoRhythmForSurface(liveSurface);
        });
        return;
    }
    if (sg_rhythmSettling || !sg_playerRows) return;
    UIView *player = nil, *row = nil;
    for (UIView *v = surface; v; v = v.superview) {
        UIView *candidate = [sg_playerRows objectForKey:v];
        if (candidate) {
            player = v;
            row = candidate;
            break;
        }
    }
    if (!player || !row || !player.window || row.superview.superview != player) return;
    if (objc_getAssociatedObject(player, &kVideoRefreshPendingKey)) return;
    objc_setAssociatedObject(player, &kVideoRefreshPendingKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIView *weakPlayer = player, *weakRow = row;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIView *livePlayer = weakPlayer, *liveRow = weakRow;
        if (!livePlayer) return;
        objc_setAssociatedObject(livePlayer, &kVideoRefreshPendingKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!livePlayer.window || liveRow.superview.superview != livePlayer) return;
        SGRPlayerLowerRow(liveRow);
    });
}

@interface SGRPendingRhythm : NSObject <SGRRhythmReporter>
@property(nonatomic, weak) UIView *row;
@property(nonatomic, weak) UIView *artist, *slider, *play;
@property(nonatomic) BOOL checkQueued, controlsSettled;
- (void)queueCheckIn:(UIStackView *)stack;
@end

static BOOL wantsRhythm(UIView *player, BOOL columns) {
    return !columns && player.bounds.size.height > player.bounds.size.width;
}

@implementation SGRPendingRhythm
- (UIView *)mountedRowIn:(UIStackView *)stack {
    UIView *row = self.row;
    if (row.window && row.superview == stack && stack.superview && wantsRhythm(stack.superview, SGRPlayerTwoColumns())) return row;
    objc_setAssociatedObject(stack, @selector(sgr_noteRhythmLeaf:role:inStack:), nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return nil;
}

- (void)sgr_noteRhythmLeaf:(UIView *)leaf role:(SGRRhythmLeaf)role inStack:(UIStackView *)stack {
    if (![self mountedRowIn:stack]) return;
    switch (role) {
        case SGRRhythmArtist: self.artist = leaf; break;
        case SGRRhythmSlider: self.slider = leaf; break;
        case SGRRhythmPlay:
            if (self.play != leaf) self.controlsSettled = NO;
            self.play = leaf;
            break;
    }
    [self queueCheckIn:stack];
}

- (BOOL)hasMountedLeavesIn:(UIStackView *)stack {
    if (!arrangedIn(stack, self.artist, NO)) self.artist = nil;
    if (!arrangedIn(stack, self.slider, NO)) self.slider = nil;
    if (!arrangedIn(stack, self.play, NO)) self.play = nil;
    return self.artist && self.slider && self.play;
}

- (BOOL)hasDJControlsLeafIn:(UIStackView *)stack row:(UIView *)row {
    if (!arrangedIn(stack, self.play, NO)) self.play = nil;
    UIView *controls = arrangedIn(stack, self.play, NO);
    return controls && isDJPlayer(row, controls);
}

- (void)queueCheckIn:(UIStackView *)stack {
    UIView *row = [self mountedRowIn:stack];
    if (!row || self.checkQueued) return;
    BOOL full = [self hasMountedLeavesIn:stack];
    BOOL djControls = !full && !self.controlsSettled && [self hasDJControlsLeafIn:stack row:row];
    if (!full && !djControls) return;
    self.checkQueued = YES;
    __weak UIStackView *weakStack = stack;
    dispatch_async(dispatch_get_main_queue(), ^{
        self.checkQueued = NO;
        UIStackView *live = weakStack;
        if (objc_getAssociatedObject(live, @selector(sgr_noteRhythmLeaf:role:inStack:)) != self) return;
        UIView *liveRow = [self mountedRowIn:live];
        if (!liveRow) return;
        SGRRhythmUnits u = {self.artist, self.slider, self.play};
        if ([self hasMountedLeavesIn:live] && rhythmReady(live, &u)) {
            objc_setAssociatedObject(live, @selector(sgr_noteRhythmLeaf:role:inStack:), nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            SGRPlayerLowerRow(liveRow);
            return;
        }
        if (!self.controlsSettled && [self hasDJControlsLeafIn:live row:liveRow] && controlsRhythmReady(live, liveRow, &u)) {
            self.controlsSettled = YES;
            SGRPlayerLowerRow(liveRow);
        }
    });
}
@end

@interface SGRRowReference : NSObject
@property(nonatomic) CGFloat fromBottom;
@property(nonatomic) CGSize viewport;
@property(nonatomic) UIEdgeInsets insets;
@end
@implementation SGRRowReference
@end
static char kRowReference;

void SGRPlayerLowerRow(UIView *row) {
    UIView *stack = row.superview, *player = stack.superview;
    UIWindow *window = row.window;
    if (![stack isKindOfClass:UIStackView.class] || !player || !window) return;
    if (!sg_playerRows) sg_playerRows = [NSMapTable weakToWeakObjectsMapTable];
    [sg_playerRows setObject:row forKey:player];
    // Where the stack put the row, the row's own transform left out, and where it belongs.
    CGFloat middle = [stack convertPoint:row.center toView:player].y;
    CGFloat height = player.bounds.size.height;
    CGFloat target = height - MAX(window.safeAreaInsets.bottom + kRowAboveSafeArea, kRowMinBottom);
    BOOL columns = SGRPlayerTwoColumns();
    BOOL wanted = wantsRhythm(player, columns);
    CGFloat stackTop = CGRectGetMinY([stack convertRect:stack.bounds toView:player]);
    SGRVideoGeometry video = {nil, nil, -CGFLOAT_MAX};
    if (wanted) scanVideoBottom(player, player, stack, nil, stackTop, &video);
    BOOL portrait = wanted && window.traitCollection.userInterfaceIdiom == UIUserInterfaceIdiomPhone;
    BOOL alternate = portrait && (video.horizontalPage || video.cell || isDJPlayer(row, rowAbove(row)));
    BOOL anchored = alternate;
    if (portrait) {
        CGRect viewport = player.bounds;
        SGRRowReference *ref = objc_getAssociatedObject(player, &kRowReference);
        if (ref && CGSizeEqualToSize(ref.viewport, viewport.size) && UIEdgeInsetsEqualToEdgeInsets(ref.insets, window.safeAreaInsets)) {
            target = CGRectGetMaxY(viewport) - ref.fromBottom;
            anchored = YES;
        } else if (!alternate && (video.ordinaryPage || middle <= target) && !CGRectIsEmpty(row.bounds) && !CGRectIsEmpty(stack.bounds)) {
            if (!ref) {
                ref = [SGRRowReference new];
                objc_setAssociatedObject(player, &kRowReference, ref, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            ref.viewport = viewport.size;
            ref.insets = window.safeAreaInsets;
            ref.fromBottom = CGRectGetMaxY(viewport) - MAX(middle, target);
        }
    }
    if (columns) target = CGRectGetMaxY(SGRPlayerVisibleSafeArea(player)) - row.bounds.size.height / 2 - kRowAboveSafeArea;
    CGFloat move = round(target - middle);
    if (!columns && !anchored) move = MAX(0, move);
    CGAffineTransform down = CGAffineTransformMakeTranslation(0, move);
    if (!CGAffineTransformEqualToTransform(row.transform, down)) row.transform = down;
    BOOL respaced;
    SGRPendingRhythm *pending = objc_getAssociatedObject(stack, @selector(sgr_noteRhythmLeaf:role:inStack:));
    SGRRhythmUnits u = {};
    if (wanted) {
        u.artist = SGRFindByIdentifier(stack, @"now-playing-subtitle-label", &kArtistKey);
        u.slider = rhythmSliderIn((UIStackView *)stack);
        u.play = SGRFindByIdentifier(stack, @"SPTNowPlayingPlayButton", &kPlayKey);
    }
    SGRRhythmState state = keepRhythm((UIStackView *)stack, player, row, middle + move, wanted, u, video, &respaced);
    BOOL rhythm = state != SGRRhythmNone;
    if (!rhythm) placeInlineVideo(player, video, stackTop, 0);
    if (wanted && state != SGRRhythmFull) {
        if (pending.row != row) {
            pending = [SGRPendingRhythm new];
            pending.row = row;
            objc_setAssociatedObject(stack, @selector(sgr_noteRhythmLeaf:role:inStack:), pending, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        pending.controlsSettled = (state == SGRRhythmControls);
        if (u.artist) pending.artist = u.artist;
        if (u.slider) pending.slider = u.slider;
        if (u.play) pending.play = u.play;
        [pending queueCheckIn:(UIStackView *)stack];
    } else if (pending) {
        objc_setAssociatedObject(stack, @selector(sgr_noteRhythmLeaf:role:inStack:), nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (respaced) settleRhythm(player, row);

    // Only the controls, and only straight above: a volume row between them keeps its place and theirs.
    UIView *above = rowAbove(row);
    // The ordinary player's controls unit, or the AI DJ's head unit (DJPlayer.x), which holds the same buttons.
    NSString *unit = NSStringFromClass(unitOf(above).class);
    BOOL controls = [unit containsString:@"PlaybackControlsElementsUnit"] || [unit containsString:@"DJMHeadUnitViewController"];
    // With the volume row, the controls stay where Spotify put them and the row takes the room the footer leaves.
    // The volume row is placed against the controls where they would stand for it; one that does not show leaves them
    // following the footer as they do without it. The rhythm has placed them already.
    BOOL volume = SGRPlayerVolumeOn() && controls;
    CGFloat share = volume || rhythm ? 0 : kControlsShare;
    CGAffineTransform follow = CGAffineTransformMakeTranslation(0, controls ? round(move * share) : 0);
    if (above && controls && !CGAffineTransformEqualToTransform(above.transform, follow)) above.transform = follow;
    SGRPlayerPaintCover(stack);
    if (volume && !SGRPlayerPlaceVolume(stack, above, row, SGRPlayerSideMargin, rhythm) && !rhythm) {
        share = kControlsShare;
        follow = CGAffineTransformMakeTranslation(0, round(move * share));
        if (!CGAffineTransformEqualToTransform(above.transform, follow)) above.transform = follow;
    } else if (!volume) {
        SGRPlayerPlaceVolume(stack, nil, row, SGRPlayerSideMargin, rhythm);
    }

    CGRect stackFrame = [stack convertRect:stack.bounds toView:player];
    CGRect drawn = [row convertRect:row.bounds toView:player];
    CGFloat from = CGRectGetMaxY(stackFrame);
    CGRect band = CGRectMake(CGRectGetMinX(drawn), from, drawn.size.width, MAX(0, CGRectGetMaxY(drawn) - from));
    placeReach(row, stack, player, band, window.traitCollection.displayScale);

    static dispatch_once_t once;
    dispatch_once(&once, ^{
        SGLog(@"redesign player: footer row from %.0f to %.0f of %.0f (safe area %.0f), controls %@ %.0f, volume %@", middle, middle + move, height,
              window.safeAreaInsets.bottom, controls ? @"follow" : @"stay", controls ? round(move * share) : 0, SGRPlayerVolumeOn() ? @"on" : @"off");
    });
}

// The queue glyph of the redesign's own, where the row puts Spotify's queue button. In the two columns (PlayerLyrics.x)
// it picks the side column's queue rather than a sheet of its own: 9.1.90's iPad player has no queue button in its row,
// and one that a row does have is taken off it for as long as the glyph stands there, and given back with the one
// column. In the one column it stands only in a row Spotify gives no queue button (a Free account's, 9.1.90), the
// Music app's row having one always, and opens Playing Next (PlayerQueue.m); a row with Spotify's keeps Spotify's.
static void placeQueueGlyph(UIView *host, UIView *spotifyQueue, CGPoint center) {
    if (!sg_queueStoodIn) sg_queueStoodIn = [NSHashTable weakObjectsHashTable];
    BOOL columns = SGRPlayerTwoColumns();
    // The Music app's queue (SGRKeyPlayerQueueStyle) is the player's own page, which Spotify's button cannot open: the
    // redesign's glyph stands in its place as in the two columns.
    BOOL ours = columns || SGRPlayerQueueStyle() == SGRPlayerQueueStyleMusic;
    if (!ours) {
        for (UIView *view in sg_queueStoodIn) {
            view.alpha = 1;
            view.userInteractionEnabled = YES;
            view.accessibilityElementsHidden = NO;
        }
        [sg_queueStoodIn removeAllObjects];
    }
    if (!ours && spotifyQueue) {
        SGRGlyphButton *glyph = objc_getAssociatedObject(host, &kQueueGlyphKey);
        [glyph removeFromSuperview];
        return;
    }
    SGRGlyphButton *glyph = SGRPlayerQueueGlyphIn(host, NO);
    glyph.center = center;
    if (ours && spotifyQueue) {
        SGRVanish(spotifyQueue);
        [sg_queueStoodIn addObject:spotifyQueue];
    }
}

%hook _TtC23Connect_EntryPointsImpl37ConnectButtonOutputSwitcherViewHolder
- (void)layoutSubviews {
    %orig;
    UIView *connect = (UIView *)self;
    SGRModelMenu *menu = objc_getAssociatedObject(connect, &kModelMenuKey);
    UIView *footer = menu.footer;
    if (!footer) return;
    UIView *glyph = connectGlyphIn(connect);
    if (!glyph) return;
    CGRect layout = { [glyph convertPoint:CGPointMake(CGRectGetMidX(glyph.bounds), CGRectGetMidY(glyph.bounds)) toView:connect],
                      connect.bounds.size };
    if (CGRectEqualToRect(menu.glyphLayout, layout)) return;
    menu.glyphLayout = layout;
    [footer setNeedsLayout];
}
%end

%hook _TtC20NowPlaying_ModesImpl18FooterElementsUnit
- (void)viewDidLayoutSubviews {
    SGLayoutScope(SGLayoutFooter, ((UIViewController *)self).viewIfLoaded);
    %orig;
    UIView *host = ((UIViewController *)self).viewIfLoaded;
    if (!host) return;
    SGRPlayerWatchLook(host);
    // The unit lays out before its row does, and the moves are measured from where the row put things.
    UIStackView *row = (UIStackView *)SGFindRemembered(host, &kRowKey, ^BOOL(UIView *v) { return SGIsRow(v); });
    [row layoutIfNeeded];
    CGFloat width = host.bounds.size.width, middleY = CGRectGetMidY(host.bounds);
    BOOL rtl = host.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;

    UIView *share = SGRFindByIdentifier(host, @"ShareButtonNowPlayingView", &kShareKey);
    // The arranged view goes too: a view that takes touches swallows them even with nothing on it.
    SGRVanish(share);
    SGRVanish(arrangedAround(share, host));
    // Spotify's clip button, hidden in every clean tree, would turn up where the queue moves to.
    UIView *trimmer = SGRFindByIdentifier(host, @"nowplaying-npv-media-trimmer-navigation-button", &kTrimmerKey);
    SGRVanish(trimmer);
    SGRVanish(arrangedAround(trimmer, host));
    // "From <friend>" on a track a friend shared sits in the middle of the row, over Connect, which the
    // row moves there; the Music app has no such chip.
    UIView *sharedBy = sharedBySlot(self, row) ?: SGRFindByIdentifier(host, @"Components.UI.SharedByChip", &kSharedByKey);
    SGRVanish(sharedBy);
    if (sharedBy.superview != row) SGRVanish(arrangedAround(sharedBy, host));

    UIView *queue = SGRFindByIdentifier(host, @"QueueButtonNowPlaying", &kQueueKey);
    CGPoint queueMiddle = CGPointMake(CGRectGetMidX(queue.bounds), CGRectGetMidY(queue.bounds));
    // The Agent prompt adds height below the row. The queue only moves sideways, so its y stays on the row.
    CGFloat rowY = queue.window ? round([queue convertPoint:queueMiddle toView:host].y) : middleY;
    SGRGlyphButton *lyrics = SGRPlayerLyricsGlyphIn(host);
    lyrics.bounds = CGRectMake(0, 0, 44, 44);
    lyrics.center = CGPointMake(round(width * (rtl ? kTrailing : kLeading)), rowY);
    SGRPlayerLyricsChanged();

    UIView *connect = SGRFindByIdentifier(host, @"Components.ConnectButtonOutputSwitcher", &kConnectKey);
    UIView *glyph = SGRPlayerConnectGlyphIn(host, connect);
    CGFloat connectFrom = glyph ? moveTo(arrangedAround(connect, host), glyph, CGPointMake(CGRectGetMidX(glyph.bounds), CGRectGetMidY(glyph.bounds)), host, round(width * kMiddle)) : -1;

    UIView *queueIcon = SGRFindByIdentifier(queue, @"Encore.IconView", &kQueueIconKey);
    standInForQueue((SPTEncoreIconView *)queueIcon);
    CGFloat queueX = round(width * (rtl ? kLeading : kTrailing));
    UIView *queueHolder = arrangedAround(queue, host);
    CGFloat queueFrom = moveTo(queueHolder, queue, queueMiddle, host, queueX);
    placeQueueGlyph(host, queueHolder, CGPointMake(queueX, rowY));
    UIView *queueGlyph = queueIcon ?: connectGlyphIn(queue);
    if (CGRectIsEmpty(queueGlyph.bounds)) queueGlyph = nil;
    coverQueue(queue, queueGlyph, queueHolder);

    SGRPlayerLowerRow(host);
    SGRPlayerCoverConnect(arrangedAround(connect, host), glyph);

    // Lyrics and the redesign's queue glyph dim as the Music app's footer buttons do (footerPress). Connect and Spotify's
    // own queue button keep the platter under the row in the unit's view; their glyphs are Spotify's image views.
    if (connect && glyph) SGRPressGlyph(connect, glyph, host, kFooterPlatter, SGRPressScale);
    // Under Spotify's glyph, not the middle of its control: the control is wider and taller than the glyph, which it does
    // not center, so a platter at its middle stood off the glyph, down and toward the leading side.
    if (queue) SGRPressGlyph(queue, queueGlyph ?: queue, host, kFooterPlatter, queueGlyph ? SGRPressScale : 0);

    static dispatch_once_t once;
    dispatch_once(&once, ^{
        SGLog(@"redesign player: footer lyrics at %.0f,%.0f (unit middle %.0f), connect %.0f (%@) to %.0f, queue %.0f to %.0f, share %@", lyrics.center.x, lyrics.center.y, middleY,
              connectFrom, glyph ? @"glyph" : @"button", round(width * kMiddle), queueFrom, queueX, share ? @"gone" : @"not found");
    });
}
%end

%group SGRFooterVideoHooks
%hook SPTVideoSurfaceImpl
- (void)willMoveToSuperview:(UIView *)newSuperview {
    if (!newSuperview) refreshVideoRhythmForSurface((UIView *)self);
    %orig;
}

- (void)didMoveToSuperview {
    %orig;
    refreshVideoRhythmForSurface((UIView *)self);
}

- (void)willMoveToWindow:(UIWindow *)newWindow {
    if (!newWindow) refreshVideoRhythmForSurface((UIView *)self);
    %orig;
}

- (void)didMoveToWindow {
    %orig;
    refreshVideoRhythmForSurface((UIView *)self);
}

- (void)setHidden:(BOOL)hidden {
    BOOL was = ((UIView *)self).hidden;
    %orig;
    if (was != hidden) refreshVideoRhythmForSurface((UIView *)self);
}

- (void)setAlpha:(CGFloat)alpha {
    CGFloat was = ((UIView *)self).alpha;
    %orig;
    if ((was <= 0.01) != (alpha <= 0.01)) refreshVideoRhythmForSurface((UIView *)self);
}

- (void)layoutSubviews {
    %orig;
    refreshVideoRhythmForSurface((UIView *)self);
}
%end

%hook _TtC28NowPlaying_ContentLayersImpl23HorizontalVideoCellImpl
- (void)setHidden:(BOOL)hidden {
    BOOL was = ((UIView *)self).hidden;
    %orig;
    if (was != hidden && hasAttachedVideoSurface((UIView *)self)) refreshVideoRhythmForSurface((UIView *)self);
}

- (void)setAlpha:(CGFloat)alpha {
    CGFloat was = ((UIView *)self).alpha;
    %orig;
    if ((was <= 0.01) != (alpha <= 0.01) && hasAttachedVideoSurface((UIView *)self)) refreshVideoRhythmForSurface((UIView *)self);
}

- (void)layoutSubviews {
    %orig;
    if (hasAttachedVideoSurface((UIView *)self)) refreshVideoRhythmForSurface((UIView *)self);
}
%end

%hook _TtC28NowPlaying_ContentLayersImpl24HorizontalVideoViewModel
- (void)videoSurfaceDidAttachVideo:(id)surface {
    %orig;
    if ([surface isKindOfClass:UIView.class]) refreshVideoRhythmForSurface((UIView *)surface);
}
- (void)videoSurfaceDidDetachVideo:(id)surface {
    %orig;
    if ([surface isKindOfClass:UIView.class]) refreshVideoRhythmForSurface((UIView *)surface);
}
%end

%hook _TtC22NowPlaying_ElementsKit14VideoElementUI
- (void)videoSurfaceDidAttachVideo:(id)surface {
    %orig;
    if ([surface isKindOfClass:UIView.class]) refreshVideoRhythmForSurface((UIView *)surface);
}
- (void)videoSurfaceDidDetachVideo:(id)surface {
    %orig;
    if ([surface isKindOfClass:UIView.class]) refreshVideoRhythmForSurface((UIView *)surface);
}
%end
%end

%group SGRFooterVideoAttachedHook
%hook SPTVideoSurfaceImpl
- (void)setIsAttached:(BOOL)attached {
    %orig;
    refreshVideoRhythmForSurface((UIView *)self);
}
%end
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    %init(SGRFooterVideoHooks);
    Class surfaceClass = NSClassFromString(@"SPTVideoSurfaceImpl");
    if (surfaceClass && class_getInstanceMethod(surfaceClass, @selector(setIsAttached:))) %init(SGRFooterVideoAttachedHook);
    [NSNotificationCenter.defaultCenter addObserverForName:SGRConnectEntityChanged object:nil queue:nil usingBlock:^(NSNotification *note) {
        if (!routeNotificationActive()) return;
        if (NSThread.isMainThread) requestRoute(YES);
        else dispatch_async(dispatch_get_main_queue(), ^{ requestRoute(YES); });
    }];
    [NSNotificationCenter.defaultCenter addObserverForName:SGRAppleProductChangedNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        if (!routeNotificationActive()) return;
        requestRoute(YES);
    }];
    [NSNotificationCenter.defaultCenter addObserverForName:SGRAppleProductResetNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        if (!routeNotificationActive()) return;
        if (sg_routeOwner.window || sg_sheet) requestRoute(YES);
    }];
    for (NSString *name in @[UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification])
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            atomic_store(&sg_routeActive, NO);
            if (atomic_exchange(&sg_backgrounded, YES)) return;
            void (^stop)(void) = ^{
                ++sg_routeGeneration;
                ++sg_holdTicket;
                SGRAppleProductsInvalidate();
                SGRAppleProductsStop();
            };
            if (NSThread.isMainThread) stop();
            else dispatch_async(dispatch_get_main_queue(), stop);
        }];
    [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationWillEnterForegroundNotification object:nil
        queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            if (!atomic_load(&sg_backgrounded)) return;
            for (SGRGlyphButton *button in sg_routeButtons.allObjects) [button.superview setNeedsLayout];
        }];
    for (NSString *name in @[AVAudioSessionRouteChangeNotification, SGPlayerPlaybackLocationDidChangeNotification,
                             UIApplicationDidBecomeActiveNotification, @"MPAVRoutingControllerActiveSystemRouteDidChangeNotification"])
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            BOOL foreground = [note.name isEqual:UIApplicationDidBecomeActiveNotification];
            if (foreground) {
                atomic_store(&sg_backgrounded, NO);
                if (NSThread.isMainThread) routeActive();
                else atomic_store(&sg_routeActive, YES);
            } else {
                if (!routeNotificationActive()) return;
                BOOL unchanged = NO;
                if ([note.name isEqual:AVAudioSessionRouteChangeNotification] &&
                    [note.userInfo[AVAudioSessionRouteChangeReasonKey] unsignedIntegerValue] == AVAudioSessionRouteChangeReasonRouteConfigurationChange) {
                    AVAudioSessionRouteDescription *previous = note.userInfo[AVAudioSessionRouteChangePreviousRouteKey];
                    AVAudioSessionPortDescription *before = previous.outputs.firstObject;
                    AVAudioSessionPortDescription *now = AVAudioSession.sharedInstance.currentRoute.outputs.firstObject;
                    unchanged = before.portType.length && [before.portType isEqual:now.portType] &&
                                before.UID.length && [before.UID isEqual:now.UID];
                }
                if (!unchanged) SGRAppleProductsInvalidate();
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                if (foreground) for (SGRGlyphButton *button in sg_routeButtons.allObjects) [button.superview setNeedsLayout];
                if (!foreground || sg_routeOwner.window || sg_sheet) requestRoute(YES);
                else if (sg_connectDrawDeferred) SGRPlayerRefreshConnect();
            });
        }];
    SGRequireClasses(@[@"_TtC20NowPlaying_ModesImpl18FooterElementsUnit", @"SPTEncoreIconView"]);
}
