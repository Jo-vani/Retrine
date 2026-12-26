#import <AVFoundation/AVFoundation.h>
#import <UIKit/UIKit.h>
#import <CoreBluetooth/CoreBluetooth.h>
#import <mach/mach.h>
#import <sched.h>
#import "../harness-fail.h"
#import "Shared/Navigation/TabIcons.h"
#import "PlayerConnectVolume.h"

@interface FixturePrivateImage : UIImage
@end
@implementation FixturePrivateImage
- (UIImage *)imageByApplyingSymbolConfiguration:(UIImageSymbolConfiguration *)configuration { return nil; }
- (UIImage *)imageWithRenderingMode:(UIImageRenderingMode)mode {
    return [[UIImage systemImageNamed:@"headphones"] imageWithRenderingMode:mode];
}
@end
static BOOL noCarPlayGlyph;
static UIImage *fixtureImage(NSString *name) {
    if (noCarPlayGlyph && [name isEqual:@"carplay"]) return nil;
    return [name isEqual:@"fixture.private.device"] ? [FixturePrivateImage new] : SGSymbolImage(name);
}

static NSMutableArray<void (^)(id)> *replies;
static NSString *port, *outputUID, *outputName = @"Renamed";
static _Atomic NSUInteger sessionQueries, aggregatorQueries;
@interface FixtureSession : NSObject
@property NSString *portType, *UID, *portName;
@end
@implementation FixtureSession
+ (instancetype)sharedInstance {
    ++sessionQueries;
    FixtureSession *device = [self new];
    device.portType = port;
    device.UID = outputUID;
    device.portName = outputName;
    return device;
}
- (instancetype)currentRoute { return self; }
- (NSArray<AVAudioSessionPortDescription *> *)outputs { return @[(id)self]; }
@end
@interface FixtureRoute : NSObject
@property BOOL isSplitRoute, isDeviceSpeakerRoute;
@property NSString *productIdentifier, *modelID, *routeGlyph;
@property FixtureRoute *outputDevice;
@end
@implementation FixtureRoute @end
static FixtureRoute *systemOutput;
static FixtureRoute *contextOutput;
@interface FixtureOutputContext : NSObject @end
@implementation FixtureOutputContext
+ (id)sharedSystemAudioContext { return self; }
+ (NSArray *)outputDevices { return contextOutput ? @[contextOutput] : @[]; }
@end
@interface FixtureRouting : NSObject
@end
@implementation FixtureRouting
+ (void)getActiveRouteWithCompletion:(void (^)(id))reply { [replies addObject:[reply copy]]; }
+ (id)systemRoute { return systemOutput; }
+ (NSString *)_symbolNameForRoute:(id)route { return [route isKindOfClass:NSString.class] ? route : [route routeGlyph]; }
+ (NSString *)_symbolNameForModelID:(NSString *)model {
    return @{@"iMac21,1": @"desktopcomputer", @"Macmini9,1": @"macmini"}[model];
}
@end
static Class fixtureClass(NSString *name) {
    if ([name isEqual:@"AVOutputContext"]) return FixtureOutputContext.class;
    if ([name isEqual:@"MRAVOutputDeviceSymbolProvider"]) return Nil;
    return [name isEqual:@"MPAVRoutingController"] ? FixtureRouting.class : NSClassFromString(name);
}
static dispatch_block_t heldWorker;
static void fixtureAsync(dispatch_queue_t queue, dispatch_block_t block) {
    if (queue == dispatch_get_main_queue()) dispatch_async(queue, block);
    else {
        HARNESS_CHECK(!heldWorker);
        heldWorker = ^{ dispatch_sync(queue, block); };
    }
}
#define dispatch_async fixtureAsync
static BOOL runningRedesign = YES;
static UIUserInterfaceIdiom fixtureIdiom = UIUserInterfaceIdiomPhone;
@interface FixtureDevice : NSObject
@end
@implementation FixtureDevice
+ (instancetype)currentDevice { return [self new]; }
- (UIUserInterfaceIdiom)userInterfaceIdiom { return fixtureIdiom; }
@end
static BOOL fixtureMode(void) { return runningRedesign; }
#define UIDevice FixtureDevice
#define SGRedesignedUI fixtureMode
#define AVAudioSession FixtureSession
#define NSClassFromString fixtureClass
#define SGSymbolImage fixtureImage
#import "PlayerFooter.gen.m"
#undef UIDevice
#undef SGRedesignedUI
#undef dispatch_async
#undef SGSymbolImage
#undef NSClassFromString
#undef AVAudioSession
#define SGR_ROUTE_CHECK 1
#define SGRPlayerVolumeOn discFixtureVolumeOn
#import "footer-disc-check.m"
#undef SGRPlayerVolumeOn
BOOL SGRPlayerVolumeOn(void) { return YES; }

static char kRouteImageObserverKey;
static void checkSpeakerToggle(SGRGlyphView *footer, NSString *enabled, NSString *disabled) {
    SGRGlyphView *landscape = [[SGRGlyphView alloc] initWithSymbol:@"speaker.fill" pointSize:18 weight:UIImageSymbolWeightRegular];
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    id observer = [center addObserverForName:SGRPlayerRouteDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        SGRPlayerShowRoute(landscape);
    }];
    for (NSNumber *on in @[@YES, @NO]) {
        speakerIcon = on;
        SGRPlayerRefreshConnect();
        NSString *expected = on.boolValue ? enabled : disabled;
        HARNESS_CHECK([footer.symbol isEqual:expected] && footer.image && [landscape.symbol isEqual:expected]);
        if ([disabled isEqual:@"airplayaudio"]) {
            HARNESS_CHECK(!SGRPlayerLocalProductSymbol());
            if (on.boolValue) {
                sg_deviceSymbols = NO;
                SGRPlayerRefreshConnect();
                HARNESS_CHECK([footer.symbol isEqual:@"airplayaudio"] && [landscape.symbol isEqual:@"airplayaudio"]);
                sg_deviceSymbols = YES;
                SGRPlayerRefreshConnect();
                HARNESS_CHECK([footer.symbol isEqual:enabled]);
            }
        }
    }
    speakerIcon = nil;
    [center removeObserver:observer];
}
static NSUInteger imageInkReads;
static UIColor *imageInkOverride;
static void (*origSetImage)(UIImageView *, SEL, UIImage *);
static void observedSetImage(UIImageView *self, SEL _cmd, UIImage *image) {
    origSetImage(self, _cmd, image);
    void (^observer)(UIImageView *) = objc_getAssociatedObject(self, &kRouteImageObserverKey);
    if (observer) observer(self);
}
BOOL SGRObserveImage(UIImageView *view, void (^changed)(UIImageView *view)) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Method m = class_getInstanceMethod(UIImageView.class, @selector(setImage:));
        origSetImage = (void (*)(UIImageView *, SEL, UIImage *))method_getImplementation(m);
        method_setImplementation(m, (IMP)observedSetImage);
    });
    objc_setAssociatedObject(view, &kRouteImageObserverKey, [changed copy], OBJC_ASSOCIATION_COPY_NONATOMIC);
    return YES;
}
UIColor *SGRPlayerImageInk(UIImage *image) {
    imageInkReads++;
    return imageInkOverride ?: UIColor.greenColor;
}

#import "connect-volume-drag.inc"

@protocol SPTConnectVolumeObserver
- (void)connectVolumeDidChangeToValue:(double)value;
- (void)remoteMediaSessionVolumeDidChangeToValue:(double)value;
- (void)groupedDeviceVolumeDidChangeToValue:(double)value groupDeviceIdentifier:(NSString *)identifier;
@end
@interface _TtC18Connect_VolumeImpl10VolumeImpl : NSObject
@property double connectVolume;
@property NSUInteger writes;
@end
@implementation _TtC18Connect_VolumeImpl10VolumeImpl
- (void)add:(id)observer {}
- (void)setVolume:(double)value reason:(NSString *)reason { self.writes++; }
@end
@interface _TtC18Connect_VolumeImpl17VolumeServiceImpl : NSObject @end
@implementation _TtC18Connect_VolumeImpl17VolumeServiceImpl
- (id)provideVolumeImpl { return nil; }
@end

@interface FixtureService : NSObject
@property BOOL remote;
@property BOOL missingRemoteEntity;
@property NSUInteger deviceType;
@property (copy) dispatch_block_t duringLocality;
@end
@implementation FixtureService
+ (void)load { (void)NSStringFromProtocol(@protocol(SPTConnectVolumeObserver)); }
- (BOOL)isPlayingRemotely {
    aggregatorQueries++;
    if (self.duringLocality) self.duringLocality();
    return self.remote;
}
- (id)activeConnectEntity { return self.remote && self.missingRemoteEntity ? nil : self; }
@end
@interface FixtureLocalService : FixtureService @end
@implementation FixtureLocalService
- (BOOL)isSelf { return YES; }
@end
@interface FixtureVolumePeer : FixtureService @end
@implementation FixtureVolumePeer
- (BOOL)isSelf { return NO; }
- (BOOL)isVolumeSupported { return YES; }
- (NSString *)connectStateIdentifier { return @"fixture-speaker"; }
@end
@interface _TtC22Connect_AggregatorImpl24ConnectAggregatorService : NSObject
@property id service;
@property (copy) dispatch_block_t insideLookup;
@end
@implementation _TtC22Connect_AggregatorImpl24ConnectAggregatorService
- (id)provideConnectAggregatorLegacyAPI {
    id service = self.service;
    if (self.insideLookup) self.insideLookup();
    return service;
}
@end
@interface _TtC18Connect_VolumeImpl21AggregatorEventSource : NSObject
@property (copy) dispatch_block_t insideUpdate;
@end
@implementation _TtC18Connect_VolumeImpl21AggregatorEventSource
- (void)aggregator:(id)aggregator didUpdateActiveConnectEntity:(id)entity { if (self.insideUpdate) self.insideUpdate(); }
@end

static void drain(void) {
    __block BOOL done = NO;
    dispatch_async(dispatch_get_main_queue(), ^{ done = YES; });
    NSDate *end = [NSDate dateWithTimeIntervalSinceNow:2];
    while (!done && end.timeIntervalSinceNow > 0) [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:end];
    HARNESS_CHECK(done);
}

// Runs the main queue for a while, for the Connect sheet's timed passes (a fade re-check, kRedrawWait).
static void spin(NSTimeInterval seconds) {
    NSDate *end = [NSDate dateWithTimeIntervalSinceNow:seconds];
    while (end.timeIntervalSinceNow > 0) [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:end];
    drain();
}
// PlayerConnectSheet.x's kRedrawWait, plus its timer's margin.
static const NSTimeInterval kSheetRedrawWait = 5.3;
static void changed(NSString *notification) {
    [NSNotificationCenter.defaultCenter postNotificationName:notification object:nil];
    drain();
}

static void entityHandoff(FixtureService *sender, dispatch_block_t queued) {
    _TtC18Connect_VolumeImpl21AggregatorEventSource *events = [_TtC18Connect_VolumeImpl21AggregatorEventSource new];
    dispatch_semaphore_t entered = dispatch_semaphore_create(0), release = dispatch_semaphore_create(0);
    events.insideUpdate = ^{
        dispatch_semaphore_signal(entered);
        HARNESS_CHECK(!dispatch_semaphore_wait(release, dispatch_time(DISPATCH_TIME_NOW, 2*NSEC_PER_SEC)));
    };
    dispatch_async(dispatch_get_main_queue(), queued);
    dispatch_group_t posting = dispatch_group_create();
    dispatch_group_async(posting, dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
        [events aggregator:sender didUpdateActiveConnectEntity:sender];
    });
    HARNESS_CHECK(!dispatch_semaphore_wait(entered, dispatch_time(DISPATCH_TIME_NOW, 2*NSEC_PER_SEC)));
    drain();
    dispatch_semaphore_signal(release);
    HARNESS_CHECK(!dispatch_group_wait(posting, dispatch_time(DISPATCH_TIME_NOW, 2*NSEC_PER_SEC)));
    drain();
}

static void finishWorker(void) {
    HARNESS_CHECK(heldWorker);
    dispatch_group_t group = dispatch_group_create();
    dispatch_group_async(group, dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), heldWorker);
    heldWorker = nil;
    HARNESS_CHECK(!dispatch_group_wait(group, dispatch_time(DISPATCH_TIME_NOW, 2*NSEC_PER_SEC)));
    drain();
}

static void answer(NSUInteger index, id route) {
    replies[index](route);
    drain();
    finishWorker();
}

extern CBManagerAuthorization fixturePermission;
extern NSUInteger centralInits, cancellations, connections;
extern dispatch_block_t radioTimer;
extern dispatch_block_t fixtureValidatedCommit;
void installBluetooth(void);
extern uint16_t fixtureVendor;
void useNewPeripherals(void);
void namePeripherals(NSString *a, NSString *b);
BOOL power(CBManagerState state, NSUInteger count);
dispatch_block_t deliverProduct(uint16_t product, BOOL disconnect);
void missingPnP(void);
void failPnPRead(NSError *error);

@interface FixtureWatchedLayer : CALayer
@property (nonatomic) NSUInteger adds, removes;
@end
@implementation FixtureWatchedLayer
- (void)addObserver:(NSObject *)observer forKeyPath:(NSString *)key options:(NSKeyValueObservingOptions)options context:(void *)context {
    [super addObserver:observer forKeyPath:key options:options context:context];
    if ([observer isKindOfClass:NSClassFromString(@"SGRSheetMark")]) self.adds++;
}
- (void)removeObserver:(NSObject *)observer forKeyPath:(NSString *)key {
    [super removeObserver:observer forKeyPath:key];
    if ([observer isKindOfClass:NSClassFromString(@"SGRSheetMark")]) self.removes++;
}
@end
@interface FixtureImageLayer : FixtureWatchedLayer @end
@implementation FixtureImageLayer @end
@interface FixturePlayIndicator : UIView @end
@implementation FixturePlayIndicator @end
@interface _TtC26Connect_DevicePickerUIImpl26DevicePickerViewController : UIViewController @end
@implementation _TtC26Connect_DevicePickerUIImpl26DevicePickerViewController @end

static NSUInteger sheetWalks;
BOOL SGClassNamed(Class cls, NSString *marker) {
    if ([marker isEqual:@"PlayIndicator"] || [marker isEqual:@"ImageLayer"]) sheetWalks++;
    return [NSStringFromClass(cls) containsString:marker];
}
BOOL SGIsVisibleColor(CGColorRef color) { return color && CGColorGetAlpha(color) > 0; }

static CALayer *addCard(UIView *root, CGFloat y) {
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(0, y, 190, 85)];
    card.backgroundColor = UIColor.blackColor;
    [root addSubview:card];
    CALayer *glyph = [FixtureImageLayer layer];
    glyph.frame = CGRectMake(130, 10, 40, 40);
    glyph.contents = (__bridge id)[[[UIGraphicsImageRenderer alloc] initWithSize:glyph.bounds.size]
        imageWithActions:^(UIGraphicsImageRendererContext *context) { [context fillRect:glyph.bounds]; }].CGImage;
    [card.layer addSublayer:glyph];
    return glyph;
}

static void postConfiguration(FixtureSession *previous) {
    dispatch_group_t posting = dispatch_group_create();
    dispatch_group_async(posting, dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
        [NSNotificationCenter.defaultCenter postNotificationName:AVAudioSessionRouteChangeNotification object:nil userInfo:@{
            AVAudioSessionRouteChangeReasonKey: @(AVAudioSessionRouteChangeReasonRouteConfigurationChange),
            AVAudioSessionRouteChangePreviousRouteKey: previous
        }];
    });
    HARNESS_CHECK(!dispatch_group_wait(posting, dispatch_time(DISPATCH_TIME_NOW, 2*NSEC_PER_SEC)));
}

static void checkProduct(SGRGlyphView *button, NSString *symbol) {
    HARNESS_CHECK([button.symbol isEqual:symbol] && [SGRPlayerLocalProductSymbol() isEqual:symbol]);
}

static void sheetOwnershipChecks(UIWindow *window) {
    outputUID = @"paused sheet";
    port = AVAudioSessionPortBluetoothA2DP;
    UIViewController *sheet = [_TtC26Connect_DevicePickerUIImpl26DevicePickerViewController new];
    [window addSubview:sheet.view];
    CALayer *lower = addCard(sheet.view, 90);
    CALayer *upper = addCard(sheet.view, 0);
    CALayer *card = upper.superlayer;
    CALayer *wrapper = [CALayer layer];
    wrapper.frame = card.bounds;
    [card addSublayer:wrapper];
    [wrapper addSublayer:upper];
    SGRAppleProductChoose(outputUID, @0x2002);
    [sheet viewWillAppear:NO];
    UIImageView *overlay = (id)sheet.view.subviews.lastObject;
    HARNESS_CHECK([overlay isKindOfClass:UIImageView.class] && upper.mask && !lower.mask);
    SGRAppleProductChoose(outputUID, nil);
    drain();
    HARNESS_CHECK(!SGRPlayerLocalProductSymbol() && overlay.superview && upper.mask);
    [wrapper removeFromSuperlayer];
    drain();
    HARNESS_CHECK(!overlay.superview && !upper.mask);
    [card addSublayer:wrapper];
    SGRAppleProductChoose(outputUID, @0x2002);
    HARNESS_CHECK(overlay.superview && upper.mask);
    SGRAppleProductChoose(outputUID, nil);
    CALayer *foreign = [CALayer layer];
    upper.mask = foreign;
    drain();
    HARNESS_CHECK(!overlay.superview && upper.mask == foreign);
    [sheet viewDidDisappear:NO];
    [sheet.view removeFromSuperview];
}

static void invoke(UIAction *action) {
    HARNESS_CHECK(action);
    UIControl *control = [UIControl new];
    [control addAction:action forControlEvents:UIControlEventPrimaryActionTriggered];
    [control sendActionsForControlEvents:UIControlEventPrimaryActionTriggered];
}

static id storedEntry(NSString *uid) {
    return [NSUserDefaults.standardUserDefaults dictionaryForKey:SGRKeyPlayerBluetoothProducts][uid];
}

static void invalidateValidatedCommit(dispatch_block_t reply) {
    NSUInteger epoch = SGRAppleProductsEpoch();
    dispatch_group_t invalidation = dispatch_group_create();
    dispatch_semaphore_t entered = dispatch_semaphore_create(0);
    __block thread_t worker = MACH_PORT_NULL;
    fixtureValidatedCommit = ^{
        dispatch_group_async(invalidation, dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
            worker = mach_thread_self();
            dispatch_semaphore_signal(entered);
            SGRAppleProductsInvalidate();
        });
        HARNESS_CHECK(!dispatch_semaphore_wait(entered, dispatch_time(DISPATCH_TIME_NOW, 2*NSEC_PER_SEC)));
        // Don't release the writer until the invalidator is actually blocked or has advanced the epoch.
        // A timeout alone would also pass if the worker simply hadn't been scheduled.
        CFTimeInterval deadline = CACurrentMediaTime() + 2;
        while (SGRAppleProductsEpoch() == epoch) {
            thread_basic_info_data_t info;
            mach_msg_type_number_t size = THREAD_BASIC_INFO_COUNT;
            HARNESS_CHECK(thread_info(worker, THREAD_BASIC_INFO, (thread_info_t)&info, &size) == KERN_SUCCESS);
            if (info.run_state == TH_STATE_WAITING) break;
            HARNESS_CHECK(CACurrentMediaTime() < deadline);
            sched_yield();
        }
        HARNESS_CHECK(SGRAppleProductsEpoch() == epoch);
    };
    reply();
    fixtureValidatedCommit = nil;
    HARNESS_CHECK(!dispatch_group_wait(invalidation, dispatch_time(DISPATCH_TIME_NOW, 2*NSEC_PER_SEC)));
    HARNESS_CHECK(worker != MACH_PORT_NULL && SGRAppleProductsEpoch() == epoch + 1);
    mach_port_deallocate(mach_task_self(), worker);
}

static void cacheMenuChecks(FixtureService *service, SGRGlyphView *button) {
    outputUID = @"unresolvable";
    changed(AVAudioSessionRouteChangeNotification);
    HARNESS_CHECK([button.symbol isEqual:@"airplayaudio"] && SGRAppleProductHold(outputUID) > 0 &&
                  [SGRAppleKnownProduct(outputUID) isEqual:@0xffff] && !SGRAppleKnownProduct(@"malformed"));
    for (NSString *uid in @[@"fraction", @"boolean", @"negative", @"overflow"]) {
        outputUID = uid;
        changed(AVAudioSessionRouteChangeNotification);
        HARNESS_CHECK(!SGRAppleKnownProduct(uid) && !SGRPlayerLocalProductSymbol() &&
                      [button.symbol isEqual:@"airplayaudio"] && SGRAppleProductHold(uid) > 0);
    }
    outputUID = @"manual";
    changed(AVAudioSessionRouteChangeNotification);
    for (NSNumber *alias in @[@0x201B, @0x201C, @0x2014]) {
        SGRAppleProductChoose(outputUID, alias);
        NSUInteger checked = 0;
        for (UIAction *item in modelMenu().children) {
            if (![item isKindOfClass:UIAction.class] || item.state != UIMenuElementStateOn) continue;
            checked++;
            HARNESS_CHECK([item.title isEqual:[alias isEqual:@0x2014] ? @"AirPods Pro 2" : @"AirPods 4"]);
        }
        HARNESS_CHECK(checked == 1);
    }
    UIMenu *menu = modelMenu();
    UIAction *choose = (id)menu.children.firstObject;
    UIAction *forget = (UIAction *)[(UIMenu *)menu.children.lastObject children].firstObject;
    outputUID = @"other menu output";
    invoke(choose);
    invoke(forget);
    HARNESS_CHECK([SGRAppleKnownProduct(@"manual") isEqual:@0x2014] && !SGRAppleKnownProduct(outputUID));
    outputUID = @"manual";
    invoke(choose);
    HARNESS_CHECK([SGRAppleKnownProduct(outputUID) isEqual:@0x2002]);
    fixtureVendor = 0x1234;
    HARNESS_CHECK(power(CBManagerStatePoweredOn, 1));
    deliverProduct(0x2002, NO)();
    HARNESS_CHECK([SGRAppleKnownProduct(outputUID) isEqual:@0x2002]);
    invoke(forget);
    HARNESS_CHECK(!SGRAppleKnownProduct(outputUID) && !storedEntry(outputUID));
    fixtureVendor = 0x004c;
    SGRAppleProductChoose(outputUID, @0x2014);
    changed(AVAudioSessionRouteChangeNotification);
    HARNESS_CHECK(power(CBManagerStatePoweredOn, 1));
    deliverProduct(0x2014, NO)();
    invoke(choose);
    invoke(forget);
    HARNESS_CHECK([SGRAppleKnownProduct(outputUID) isEqual:@0x2014] && [storedEntry(outputUID) isEqual:@0x2014]);

    for (NSNumber *vendor in @[@0x004c, @0x1234]) {
        fixtureVendor = vendor.unsignedShortValue;
        changed(AVAudioSessionRouteChangeNotification);
        HARNESS_CHECK(power(CBManagerStatePoweredOn, 1));
        dispatch_block_t reply = deliverProduct(0x2002, NO);
        NSUInteger epoch = SGRAppleProductsEpoch();
        service.duringLocality = ^{
            dispatch_group_t group = dispatch_group_create();
            dispatch_group_async(group, dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{ SGRAppleProductsInvalidate(); });
            HARNESS_CHECK(!dispatch_group_wait(group, dispatch_time(DISPATCH_TIME_NOW, 2*NSEC_PER_SEC)));
        };
        reply();
        service.duringLocality = nil;
        HARNESS_CHECK(SGRAppleProductsEpoch() > epoch && !SGRAppleProductSymbolForUID(outputUID));
        HARNESS_CHECK([SGRAppleKnownProduct(outputUID) isEqual:@0x2014] && [storedEntry(outputUID) isEqual:@0x2014]);
    }
    for (NSNumber *vendor in @[@0x004c, @0x1234]) {
        fixtureVendor = vendor.unsignedShortValue;
        changed(AVAudioSessionRouteChangeNotification);
        HARNESS_CHECK(power(CBManagerStatePoweredOn, 1));
        invalidateValidatedCommit(deliverProduct(0x2002, NO));
        HARNESS_CHECK(!SGRAppleProductSymbolForUID(outputUID));
        if (fixtureVendor == 0x004c)
            HARNESS_CHECK([SGRAppleKnownProduct(outputUID) isEqual:@0x2002] && [storedEntry(outputUID) isEqual:@0x2002]);
        else HARNESS_CHECK(!SGRAppleKnownProduct(outputUID) && !storedEntry(outputUID));
    }
    fixtureVendor = 0x004c;
}

static void workerReturns(_TtC22Connect_AggregatorImpl24ConnectAggregatorService *provider, NSUInteger count) {
    dispatch_group_t group = dispatch_group_create();
    dispatch_group_async(group, dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
        for (NSUInteger i = 0; i < count; ++i) [provider provideConnectAggregatorLegacyAPI];
    });
    HARNESS_CHECK(!dispatch_group_wait(group, dispatch_time(DISPATCH_TIME_NOW, 2*NSEC_PER_SEC)));
}

static void menuHandoffChecks(_TtC22Connect_AggregatorImpl24ConnectAggregatorService *provider, FixtureService *local) {
    FixtureService *remote = [FixtureService new];
    remote.remote = remote.missingRemoteEntity = YES;
    for (NSNumber *forget in @[@NO, @YES]) {
        outputUID = forget.boolValue ? @"forget handoff" : @"choose handoff";
        changed(AVAudioSessionRouteChangeNotification);
        SGRAppleProductChoose(outputUID, @0x200F);
        UIMenu *menu = modelMenu();
        UIAction *action = (UIAction *)(forget.boolValue ? [(UIMenu *)menu.children.lastObject children].firstObject
                                                         : menu.children.firstObject);
        HARNESS_CHECK(power(CBManagerStatePoweredOn, 1));
        deliverProduct(0x2014, NO)();
        HARNESS_CHECK(SGRAppleProductSymbolForUID(outputUID) && [storedEntry(outputUID) isEqual:@0x2014]);
        NSUInteger epoch = SGRAppleProductsEpoch();
        local.duringLocality = ^{
            provider.service = remote;
            workerReturns(provider, 1);
            // Process B's route refresh before the getter returns A's local answer.
            drain();
        };
        __block NSUInteger changes = 0;
        id observer = [NSNotificationCenter.defaultCenter addObserverForName:SGRAppleProductChangedNotification
            object:nil queue:nil usingBlock:^(NSNotification *note) { changes++; }];
        invoke(action);
        [NSNotificationCenter.defaultCenter removeObserver:observer];
        local.duringLocality = nil;
        HARNESS_CHECK(SGRAppleProductsEpoch() == epoch + 1 && !changes &&
                      [SGRAppleKnownProduct(outputUID) isEqual:@0x2014] && [storedEntry(outputUID) isEqual:@0x2014]);
        provider.service = local;
        [provider provideConnectAggregatorLegacyAPI];
        drain();
    }
}

static void rejectedProviderCheck(_TtC22Connect_AggregatorImpl24ConnectAggregatorService *provider) {
    FixtureVolumePeer *peer = [FixtureVolumePeer new];
    peer.remote = YES;
    provider.service = peer;
    [provider provideConnectAggregatorLegacyAPI];
    _TtC18Connect_VolumeImpl10VolumeImpl *volume = [_TtC18Connect_VolumeImpl10VolumeImpl new];
    volume.connectVolume = 0.25;
    [volume add:nil];
    double level;
    HARNESS_CHECK(SGRConnectReadVolume(&level) && level == 0.25);
    provider.service = [NSObject new];
    workerReturns(provider, 1);
    FixtureVolumePeer *successor = [FixtureVolumePeer new];
    successor.remote = YES;
    provider.service = successor;
    workerReturns(provider, 1);
    BOOL readableBeforeDrain = SGRConnectReadVolume(NULL);
    drain();
    HARNESS_CHECK(SGRRemoteConnectEntity() == successor);
    HARNESS_CHECK(!SGRConnectSetVolume(0.75) && volume.writes == 0 && !readableBeforeDrain);
}

static void bindingChecks(_TtC22Connect_AggregatorImpl24ConnectAggregatorService *provider, FixtureService *local,
                          SGRGlyphView *button) {
    outputUID = @"binding";
    SGRAppleProductChoose(outputUID, @0x2002);
    changed(AVAudioSessionRouteChangeNotification);
    checkProduct(button, @"airpods");
    FixtureService *remote = [FixtureService new];
    remote.remote = remote.missingRemoteEntity = YES;
    provider.service = remote;
    NSUInteger epoch = SGRAppleProductsEpoch();
    workerReturns(provider, 2);
    __block BOOL observed = NO;
    remote.duringLocality = ^{ observed = YES; };
    requestRoute(YES);
    HARNESS_CHECK(observed && !SGRPlayerLocalProductSymbol() && SGRAppleProductsEpoch() == epoch + 1);
    remote.duringLocality = nil;
    drain();
    provider.service = local;
    [provider provideConnectAggregatorLegacyAPI];
    checkProduct(button, @"airpods");
    epoch = SGRAppleProductsEpoch();
    _TtC18Connect_VolumeImpl21AggregatorEventSource *events = [_TtC18Connect_VolumeImpl21AggregatorEventSource new];
    __weak FixtureService *weakLocal = local;
    local.duringLocality = ^{
        weakLocal.duringLocality = nil;
        workerReturns(provider, 1);
        weakLocal.remote = YES;
    };
    events.insideUpdate = ^{ HARNESS_CHECK(SGRAppleProductsEpoch() == epoch + 1); };
    NSUInteger queries = sessionQueries;
    [events aggregator:local didUpdateActiveConnectEntity:local];
    HARNESS_CHECK(sessionQueries > queries && !SGRPlayerLocalProductSymbol());
    local.remote = NO;
    events.insideUpdate = nil;
    [events aggregator:local didUpdateActiveConnectEntity:local];
}

static void stableLocalChecks(FixtureService *service, SGRGlyphView *button, CALayer *glyph) {
    _TtC18Connect_VolumeImpl21AggregatorEventSource *events = [_TtC18Connect_VolumeImpl21AggregatorEventSource new];
    [events aggregator:service didUpdateActiveConnectEntity:service];
    // A UID never read before: a known one draws its stored product at once, before the name (issue #131).
    outputUID = @"stable";
    outputName = @"AirPods";
    namePeripherals(outputName, outputName);
    changed(AVAudioSessionRouteChangeNotification);
    checkProduct(button, @"airpods");
    power(CBManagerStatePoweredOn, 1);
    deliverProduct(0x201B, NO)();
    checkProduct(button, @"airpods.gen4");
    drain();
    __block NSUInteger volumeEvents = 0, sheetChanges = 0;
    NSNotificationCenter *nc = NSNotificationCenter.defaultCenter;
    id volume = [nc addObserverForName:SGRConnectVolumeChangedNotification object:nil queue:nil
                            usingBlock:^(NSNotification *note) { volumeEvents++; }];
    id sheet = [nc addObserverForName:SGRLocalProductChanged object:nil queue:nil
                          usingBlock:^(NSNotification *note) { sheetChanges++; }];
    NSUInteger epoch = SGRAppleProductsEpoch(), starts = centralInits, queries = replies.count;
    [events aggregator:service didUpdateActiveConnectEntity:service];
    HARNESS_CHECK(SGRAppleProductsEpoch() == epoch && volumeEvents == 1 && queries == replies.count);
    postConfiguration(FixtureSession.sharedInstance);
    HARNESS_CHECK(SGRAppleProductsEpoch() == epoch);
    drain();
    checkProduct(button, @"airpods.gen4");
    HARNESS_CHECK(glyph.mask && !sheetChanges && centralInits == starts);
    [nc removeObserver:volume];
    [nc removeObserver:sheet];

    answer(replies.count - 1, @"airpods");
    changed(UIApplicationDidBecomeActiveNotification);
    checkProduct(button, @"airpods");
    answer(replies.count - 1, [FixtureRoute new]);
    checkProduct(button, @"airpods");
    // A shared route: Spotify redraws its card's glyph for it, and only that drops the held mask (kRedrawWait otherwise).
    id nativeContents = glyph.contents;
    id redrawnContents = (__bridge id)[[[UIGraphicsImageRenderer alloc] initWithSize:glyph.bounds.size]
        imageWithActions:^(UIGraphicsImageRendererContext *context) { [context fillRect:CGRectInset(glyph.bounds, 4, 4)]; }].CGImage;
    changed(UIApplicationDidBecomeActiveNotification);
    answer(replies.count - 1, @"airpods");
    changed(UIApplicationDidBecomeActiveNotification);
    FixtureRoute *split = [FixtureRoute new];
    split.isSplitRoute = YES;
    answer(replies.count - 1, split);
    HARNESS_CHECK([button.symbol isEqual:@"person.2.fill"] && !SGRPlayerLocalProductSymbol());
    glyph.contents = redrawnContents;
    postConfiguration(FixtureSession.sharedInstance);
    drain();
    HARNESS_CHECK([button.symbol isEqual:@"person.2.fill"] && !SGRPlayerLocalProductSymbol() && !glyph.mask);
    answer(replies.count - 1, nil);
    HARNESS_CHECK([button.symbol isEqual:@"person.2.fill"] && !SGRPlayerLocalProductSymbol() && !glyph.mask);
    glyph.contents = nativeContents;
    postConfiguration(FixtureSession.sharedInstance);
    drain();
    answer(replies.count - 1, @"airpods");
    checkProduct(button, @"airpods");
    HARNESS_CHECK(glyph.mask);
    // The iPhone's speaker route answered while the session plays to Bluetooth is stale (AirPods back from their case,
    // issue #131): it draws nothing, and the AirPods stay.
    FixtureRoute *speaker = [FixtureRoute new];
    speaker.isDeviceSpeakerRoute = YES;
    answer(replies.count - 1, speaker);
    checkProduct(button, @"airpods");
    HARNESS_CHECK(glyph.mask);

    entityHandoff(service, ^{
        service.remote = YES;
        events.insideUpdate = ^{ HARNESS_CHECK(SGRAppleProductsEpoch() > epoch); };
        [events aggregator:service didUpdateActiveConnectEntity:service];
        events.insideUpdate = nil;
        service.remote = NO;
    });
    epoch = SGRAppleProductsEpoch();
    [events aggregator:service didUpdateActiveConnectEntity:service];
    HARNESS_CHECK(SGRAppleProductsEpoch() > epoch);
    // Another output: the one before keeps its stored product by its UID (issue #131).
    outputUID = @"renamed";
    outputName = @"Renamed";
    useNewPeripherals();
    changed(AVAudioSessionRouteChangeNotification);
    HARNESS_CHECK(power(CBManagerStatePoweredOn, 1));
    dispatch_block_t lateBLE = deliverProduct(0x201B, NO);
    // The read outlasts the first sight's neutral glyph (SGRAppleProductHold): the speaker is drawn, and asked again.
    spin(1.6);
    replies.lastObject(@"airpods");
    epoch = SGRAppleProductsEpoch();
    events.insideUpdate = ^{
        HARNESS_CHECK(SGRAppleProductsEpoch() == epoch);
        service.remote = YES;
        service.missingRemoteEntity = YES;
        finishWorker();
        HARNESS_CHECK([button.symbol isEqual:@"hifispeaker.fill"] && !SGRPlayerLocalProductSymbol());
        __block NSUInteger publications = 0;
        id observer = [nc addObserverForName:SGRAppleProductChangedNotification object:nil queue:nil
                                 usingBlock:^(NSNotification *note) { if (note.object) publications++; }];
        lateBLE();
        [nc removeObserver:observer];
        HARNESS_CHECK(publications == 0);
        HARNESS_CHECK([button.symbol isEqual:@"hifispeaker.fill"] && !SGRPlayerLocalProductSymbol() &&
                      !SGRAppleProductSymbolForUID(outputUID));
        outputName = @"AirPods";
        NSUInteger starts = centralInits, pending = replies.count;
        postConfiguration(FixtureSession.sharedInstance);
        drain();
        HARNESS_CHECK(centralInits == starts && replies.count == pending && !SGRPlayerLocalProductSymbol() &&
                      [button.symbol isEqual:@"hifispeaker.fill"]);
        outputName = @"Renamed";
    };
    [events aggregator:service didUpdateActiveConnectEntity:service];
    HARNESS_CHECK(SGRAppleProductsEpoch() > epoch);
    events.insideUpdate = nil;
    service.missingRemoteEntity = NO;
    service.remote = NO;
    for (id uncertain in @[[FixtureService new], NSNull.null]) {
        [events aggregator:service didUpdateActiveConnectEntity:service];
        epoch = SGRAppleProductsEpoch();
        events.insideUpdate = ^{ HARNESS_CHECK(SGRAppleProductsEpoch() > epoch); };
        [events aggregator:service didUpdateActiveConnectEntity:uncertain == NSNull.null ? nil : uncertain];
        events.insideUpdate = nil;
    }
}

static void configurationHandoffChecks(SGRGlyphView *button) {
    for (id successor in @[@"B", @"", NSNull.null]) {
        outputUID = @"A";
        changed(AVAudioSessionRouteChangeNotification);
        answer(replies.count - 1, @"airpods");
        checkProduct(button, @"airpods");
        changed(UIApplicationDidBecomeActiveNotification);
        answer(replies.count - 1, @"speaker.fill");
        checkProduct(button, @"airpods");
        changed(UIApplicationDidBecomeActiveNotification);
        replies.lastObject(@"airpods");
        power(CBManagerStatePoweredOn, 1);
        dispatch_block_t late = deliverProduct(0x201B, NO);
        FixtureSession *previous = FixtureSession.sharedInstance;
        outputUID = successor == NSNull.null ? nil : successor;
        NSUInteger epoch = SGRAppleProductsEpoch();
        postConfiguration(previous);
        HARNESS_CHECK(SGRAppleProductsEpoch() > epoch && !SGRPlayerLocalProductSymbol());
        late();
        HARNESS_CHECK(!SGRAppleProductSymbolForUID(@"A"));
        finishWorker();
        // An output seen for the first time draws the neutral glyph until its read answers or the hold runs out (issue #131).
        if (outputUID.length) spin(1.6);
        HARNESS_CHECK([button.symbol isEqual:@"hifispeaker.fill"] && !SGRPlayerLocalProductSymbol());
        if (!outputUID.length) {
            answer(replies.count - 1, @"airpods");
            changed(UIApplicationDidBecomeActiveNotification);
            HARNESS_CHECK([button.symbol isEqual:@"hifispeaker.fill"] && !SGRPlayerLocalProductSymbol());
        }
    }
}

static void radioStateChecks(SGRGlyphView *button) {
    for (NSNumber *state in @[@(CBManagerStateResetting), @(CBManagerStateUnknown)]) {
        for (NSNumber *published in @[@NO, @YES]) {
            // Each pass its own output: a product read before stays stored by its UID (issue #131).
            outputUID = [NSString stringWithFormat:@"reset %@ %@", state, published];
            changed(AVAudioSessionRouteChangeNotification);
            NSUInteger epoch = SGRAppleProductsEpoch(), starts = centralInits;
            power(CBManagerStateUnknown, 0);
            power(CBManagerStateResetting, 0);
            HARNESS_CHECK(power(CBManagerStatePoweredOn, 1) && starts == centralInits && epoch == SGRAppleProductsEpoch());
            dispatch_block_t old = deliverProduct(0x201B, YES), deadline = radioTimer;
            if (published.boolValue) { old(); checkProduct(button, @"airpods.gen4"); }
            // Decided before the reset, so a reset that wrongly drops the stored product fails here.
            NSString *known = published.boolValue ? @"airpods.gen4" : nil;
            power(state.integerValue, 0);
            HARNESS_CHECK(SGRAppleProductsEpoch() > epoch && starts + 1 == centralInits);
            // The radio reset drops this epoch's read: a stored product still draws, an output never read the neutral glyph.
            HARNESS_CHECK(known ? [SGRAppleKnownProductSymbol(outputUID) isEqual:known] : !SGRAppleKnownProductSymbol(outputUID));
            HARNESS_CHECK([button.symbol isEqual:known ?: @"airplayaudio"] && (known ? [SGRPlayerLocalProductSymbol() isEqual:known] : !SGRPlayerLocalProductSymbol()));
            HARNESS_CHECK(power(CBManagerStatePoweredOn, 1));
            old();
            deadline();
            HARNESS_CHECK(known ? [SGRPlayerLocalProductSymbol() isEqual:known] : !SGRPlayerLocalProductSymbol());
            deliverProduct(0x2002, NO)();
            checkProduct(button, @"airpods");
        }
    }
    outputName = @"AirPods";
    namePeripherals(outputName, outputName);
    for (NSNumber *terminal in @[@(CBManagerStateUnauthorized), @(CBManagerStateUnsupported)]) {
        changed(AVAudioSessionRouteChangeNotification);
        power(CBManagerStatePoweredOn, 1);
        deliverProduct(0x2002, NO)();
        NSUInteger starts = centralInits;
        power(terminal.integerValue, 0);
        drain();
        // Bluetooth no longer answers: nothing is read, but the product read before still draws the AirPods.
        HARNESS_CHECK(centralInits == starts && [button.symbol isEqual:@"airpods"] && [SGRPlayerLocalProductSymbol() isEqual:@"airpods"]);
        NSUInteger terminalEpoch = SGRAppleProductsEpoch();
        postConfiguration(FixtureSession.sharedInstance);
        drain();
        HARNESS_CHECK(SGRAppleProductsEpoch() == terminalEpoch && centralInits == starts &&
                      [button.symbol isEqual:@"airpods"] && [SGRPlayerLocalProductSymbol() isEqual:@"airpods"]);
        changed(AVAudioSessionRouteChangeNotification);
        HARNESS_CHECK(centralInits == starts + 1 && power(CBManagerStatePoweredOn, 1));
        deliverProduct(0x201B, NO)();
        checkProduct(button, @"airpods.gen4");
    }
    outputName = @"Renamed";
    useNewPeripherals();
}

static void retryChecks(SGRGlyphView *button, UIView *footer, UIViewController *sheet) {
    UIWindow *window = footer.window;
    // Each case below gets its own output: a product read in one stays stored by its UID (issue #131).
    outputUID = @"retry";
    changed(AVAudioSessionRouteChangeNotification);
    NSUInteger starts = centralInits;
    radioTimer = nil;
    power(CBManagerStatePoweredOn, 0);
    HARNESS_CHECK(radioTimer);
    dispatch_block_t retry = radioTimer;
    changed(UIApplicationDidBecomeActiveNotification);
    changed(UIApplicationDidBecomeActiveNotification);
    HARNESS_CHECK(centralInits == starts);
    retry();
    HARNESS_CHECK(centralInits == starts + 1 && power(CBManagerStatePoweredOn, 1));
    dispatch_block_t deadline = radioTimer;
    radioTimer = nil;
    deadline();
    retry();
    changed(UIApplicationDidBecomeActiveNotification);
    HARNESS_CHECK(!radioTimer && centralInits == starts + 1 && !SGRPlayerLocalProductSymbol());
    NSUInteger epoch = SGRAppleProductsEpoch();
    [footer removeFromSuperview];
    [sheet viewDidDisappear:NO];
    [sheet viewWillAppear:NO];
    [window addSubview:footer];
    drain();
    HARNESS_CHECK(epoch == SGRAppleProductsEpoch() && centralInits == starts + 2);
    power(CBManagerStatePoweredOn, 0);
    HARNESS_CHECK(!radioTimer);

    outputUID = @"retry timeout";
    changed(AVAudioSessionRouteChangeNotification);
    HARNESS_CHECK(power(CBManagerStatePoweredOn, 1));
    radioTimer = nil;
    failPnPRead([NSError errorWithDomain:CBErrorDomain code:CBErrorConnectionTimeout userInfo:nil]);
    HARNESS_CHECK(radioTimer);
    starts = centralInits;
    radioTimer();
    HARNESS_CHECK(centralInits == starts + 1 && power(CBManagerStatePoweredOn, 1));
    deliverProduct(0x2002, NO)();
    checkProduct(button, @"airpods");

    outputUID = @"retry denied";
    changed(AVAudioSessionRouteChangeNotification);
    HARNESS_CHECK(power(CBManagerStatePoweredOn, 1));
    radioTimer = nil;
    failPnPRead([NSError errorWithDomain:CBATTErrorDomain code:CBATTErrorReadNotPermitted userInfo:nil]);
    HARNESS_CHECK(!radioTimer && !SGRPlayerLocalProductSymbol());

    outputUID = @"retry missing";
    changed(AVAudioSessionRouteChangeNotification);
    HARNESS_CHECK(power(CBManagerStatePoweredOn, 1));
    radioTimer = nil;
    missingPnP();
    starts = centralInits;
    postConfiguration(FixtureSession.sharedInstance);
    drain();
    HARNESS_CHECK(centralInits == starts && !radioTimer && !SGRPlayerLocalProductSymbol());

    outputName = @"  Café’s Buds\n";
    namePeripherals(@"Cafe\u0301's Buds", @"Café‘s Buds ");
    for (NSNumber *last in @[@0x201C, @0x2002, @0xFFFF]) {
        outputUID = [NSString stringWithFormat:@"retry %@", last];
        changed(AVAudioSessionRouteChangeNotification);
        power(CBManagerStatePoweredOn, 2);
        deliverProduct(0x201B, NO)();
        HARNESS_CHECK(!SGRPlayerLocalProductSymbol());
        radioTimer = nil;
        deliverProduct(last.unsignedShortValue, NO)();
        starts = centralInits;
        changed(UIApplicationDidBecomeActiveNotification);
        HARNESS_CHECK(centralInits == starts && !radioTimer);
        if (last.unsignedShortValue == 0x201C) checkProduct(button, @"airpods.gen4");
        else HARNESS_CHECK(!SGRPlayerLocalProductSymbol() && [button.symbol isEqual:@"hifispeaker.fill"]);
    }
    outputName = @"Renamed";
    useNewPeripherals();
    changed(AVAudioSessionRouteChangeNotification);
    HARNESS_CHECK(power(CBManagerStatePoweredOn, 1));
    deliverProduct(0x201B, NO)();
    checkProduct(button, @"airpods.gen4");
    epoch = SGRAppleProductsEpoch();
    [sheet viewDidDisappear:NO];
    [footer removeFromSuperview];
    HARNESS_CHECK(!SGRPlayerLocalProductSymbol());
    outputUID = @"retry reopened";
    [window addSubview:footer];
    [sheet viewWillAppear:NO];
    drain();
    HARNESS_CHECK(epoch == SGRAppleProductsEpoch() && power(CBManagerStatePoweredOn, 2));
    deliverProduct(0x201B, NO)();
    deliverProduct(0x2002, NO)();
    // The read that gave up asks the route again (SGRAppleProductChangedNotification): the answer is to that request.
    drain();
    answer(replies.count - 1, @"speaker.fill");
    HARNESS_CHECK([button.symbol isEqual:@"speaker.fill"] && !SGRPlayerLocalProductSymbol());
}

static void productChecks(UIWindow *window, UIView *footer, FixtureService *service, FixtureService *retiredService,
                          _TtC22Connect_AggregatorImpl24ConnectAggregatorService *provider, SGRGlyphView *button) {
    installBluetooth();
    port = AVAudioSessionPortBluetoothA2DP;
    outputUID = @"A";
    UIViewController *sheet = [_TtC26Connect_DevicePickerUIImpl26DevicePickerViewController new];
    [window addSubview:sheet.view];
    CALayer *glyph = addCard(sheet.view, 0);
    UIView *playing = sheet.view.subviews.lastObject;
    const float nativeOpacity = 0.625f;
    glyph.opacity = nativeOpacity;
    CALayer *original = [FixtureImageLayer layer];
    original.frame = glyph.frame;
    original.contents = glyph.contents;
    original.hidden = YES;
    [playing.layer addSublayer:original];
    FixturePlayIndicator *indicator = [[FixturePlayIndicator alloc] initWithFrame:CGRectMake(10,10,10,10)];
    CAShapeLayer *ink = [CAShapeLayer layer];
    ink.fillColor = UIColor.greenColor.CGColor;
    [indicator.layer addSublayer:ink];
    // Spotify's indicator is several nested views named for it: they count as one.
    [indicator addSubview:[[FixturePlayIndicator alloc] initWithFrame:indicator.bounds]];
    [indicator.subviews.lastObject addSubview:[[FixturePlayIndicator alloc] initWithFrame:indicator.bounds]];
    [playing addSubview:indicator];
    for (NSNumber *permission in @[@(CBManagerAuthorizationNotDetermined), @(CBManagerAuthorizationDenied),
                                   @(CBManagerAuthorizationRestricted)]) {
        fixturePermission = permission.integerValue;
        changed(AVAudioSessionRouteChangeNotification);
        [sheet viewWillAppear:NO];
        HARNESS_CHECK(centralInits == 0 && !glyph.hidden && [button.symbol isEqual:@"hifispeaker.fill"]);
        [sheet viewDidDisappear:NO];
    }
    fixturePermission = CBManagerAuthorizationAllowedAlways;
    runningRedesign = NO;
    NSUInteger beforeNative = sessionQueries;
    SGRPlayerMusicIconsChanged();
    HARNESS_CHECK(sessionQueries == beforeNative && centralInits == 0);
    runningRedesign = YES;
    fixturePermission = CBManagerAuthorizationRestricted;
    [sheet viewWillAppear:NO];
    answer(replies.count - 1, @"speaker.fill");
    HARNESS_CHECK([button.symbol isEqual:@"speaker.fill"] && !SGRPlayerLocalProductSymbol() && glyph.opacity == nativeOpacity);
    systemOutput = [FixtureRoute new];
    systemOutput.outputDevice = [FixtureRoute new];
    systemOutput.outputDevice.modelID = @"76,8194";
    changed(AVAudioSessionRouteChangeNotification);
    answer(replies.count - 1, [FixtureRoute new]);
    HARNESS_CHECK([button.symbol isEqual:@"airpods"]);
    FixtureRoute *active = [FixtureRoute new];
    active.productIdentifier = @"76,8212";
    changed(AVAudioSessionRouteChangeNotification);
    answer(replies.count - 1, active);
    HARNESS_CHECK(([@[@"airpods.pro", @"airpodspro"] containsObject:button.symbol]));
    fixturePermission = CBManagerAuthorizationDenied;
    changed(AVAudioSessionRouteChangeNotification);
    answer(replies.count - 1, [FixtureRoute new]);
    checkProduct(button, @"airpods");
    HARNESS_CHECK(centralInits == 0);
    NSUInteger deniedEpoch = SGRAppleProductsEpoch();
    fixturePermission = CBManagerAuthorizationAllowedAlways;
    useNewPeripherals();
    postConfiguration(FixtureSession.sharedInstance);
    drain();
    HARNESS_CHECK(SGRAppleProductsEpoch() == deniedEpoch && centralInits == 1 && power(CBManagerStatePoweredOn, 1));
    deliverProduct(0x2014, NO)();
    HARNESS_CHECK(([@[@"airpods.pro", @"airpodspro"] containsObject:button.symbol]));
    answer(replies.count - 1, [FixtureRoute new]);
    HARNESS_CHECK(([@[@"airpods.pro", @"airpodspro"] containsObject:button.symbol] &&
                   [SGRPlayerLocalProductSymbol() isEqual:button.symbol]));
    systemOutput = nil;
    [sheet viewDidDisappear:NO];
    outputUID = @"headset-tacl";
    changed(AVAudioSessionRouteChangeNotification);
    [sheet viewWillAppear:NO];
    contextOutput = [FixtureRoute new];
    contextOutput.modelID = @"76,8194";
    answer(replies.count - 1, [FixtureRoute new]);
    HARNESS_CHECK([button.symbol isEqual:@"airpods"]);
    power(CBManagerStatePoweredOn, 2);
    deliverProduct(0x201B, NO)();
    HARNESS_CHECK(!SGRAppleProductSymbolForUID(outputUID));
    deliverProduct(0x201C, NO)();
    checkProduct(button, @"airpods.gen4");
    drain();
    HARNESS_CHECK([SGRAppleProductSymbolForUID(outputUID) isEqual:@"airpods.gen4"]);
    answer(replies.count - 1, [FixtureRoute new]);
    HARNESS_CHECK([button.symbol isEqual:@"airpods.gen4"] && [SGRPlayerLocalProductSymbol() isEqual:@"airpods.gen4"] && glyph.mask);
    checkSpeakerToggle(button, @"airpods.gen4", @"airpods.gen4");
    HARNESS_CHECK([SGRPlayerLocalProductSymbol() isEqual:@"airpods.gen4"]);
    contextOutput = nil;
    stableLocalChecks(service, button, glyph);
    configurationHandoffChecks(button);
    radioStateChecks(button);
    retryChecks(button, footer, sheet);
    outputUID = @"headset-tsco";
    port = AVAudioSessionPortBluetoothHFP;
    changed(AVAudioSessionRouteChangeNotification);
    HARNESS_CHECK(!SGRAppleProductSymbolForUID(@"headset-tacl") && !SGRAppleProductSymbolForUID(outputUID));
    power(CBManagerStatePoweredOn, 1);
    deliverProduct(0x201B, NO)();
    drain();
    HARNESS_CHECK([SGRAppleProductSymbolForUID(outputUID) isEqual:@"airpods.gen4"]);
    NSUInteger cachedEpoch = SGRAppleProductsEpoch(), starts = centralInits;
    power(CBManagerStatePoweredOff, 1);
    drain();
    // Bluetooth off reads nothing more, but the product read before still draws the output.
    HARNESS_CHECK(SGRAppleProductsEpoch() > cachedEpoch && !SGRAppleProductSymbolForUID(outputUID) &&
                  [SGRPlayerLocalProductSymbol() isEqual:@"airpods.gen4"] && [button.symbol isEqual:@"airpods.gen4"]);
    SGRAppleProductChoose(outputUID, nil);
    drain();
    HARNESS_CHECK(!SGRPlayerLocalProductSymbol());
    // The product gone, Spotify's old glyph stays masked until it draws the next device: a hidden sibling in the same
    // place (original) is not that drawing.
    HARNESS_CHECK([button.symbol isEqual:@"hifispeaker.fill"] && glyph.mask && centralInits == starts);
    CALayer *next = [FixtureImageLayer layer];
    next.frame = glyph.frame;
    next.contents = glyph.contents;
    [glyph.superlayer addSublayer:next];
    drain();
    HARNESS_CHECK(glyph.mask && ![sheet.view.subviews.lastObject isKindOfClass:UIImageView.class]);
    glyph.opacity = 0;
    spin(0.5);
    HARNESS_CHECK(!glyph.mask);
    [next removeFromSuperlayer];
    glyph.opacity = nativeOpacity;
    [sheet viewDidDisappear:NO];
    outputUID = @"same-name successor";
    changed(AVAudioSessionRouteChangeNotification);
    power(CBManagerStatePoweredOn, 1);
    deliverProduct(0x2002, NO)();
    drain();
    HARNESS_CHECK([button.symbol isEqual:@"airpods"]);
    // The successor is another accessory, so another UID (its address): never read, it draws the neutral glyph while read.
    outputUID = @"same-name successor 2";
    useNewPeripherals();
    changed(AVAudioSessionRouteChangeNotification);
    HARNESS_CHECK(!SGRAppleProductSymbolForUID(outputUID) && [button.symbol isEqual:@"airplayaudio"]);
    power(CBManagerStatePoweredOn, 1);
    deliverProduct(0x2014, NO)();
    drain();
    HARNESS_CHECK(([@[@"airpods.pro", @"airpodspro"] containsObject:SGRAppleProductSymbolForUID(outputUID)]));
    outputUID = @"third-party";
    useNewPeripherals();
    changed(AVAudioSessionRouteChangeNotification);
    power(CBManagerStatePoweredOn, 1);
    fixtureVendor = 0x1234;
    radioTimer = nil;
    deliverProduct(0x2002, NO)();
    HARNESS_CHECK(!radioTimer);
    fixtureVendor = 0x004c;
    NSUInteger completed = centralInits;
    changed(UIApplicationDidBecomeActiveNotification);
    HARNESS_CHECK(centralInits == completed && !SGRAppleProductSymbolForUID(outputUID));
    changed(AVAudioSessionRouteChangeNotification);
    HARNESS_CHECK(centralInits == completed + 1);
    useNewPeripherals();
    __block NSUInteger publications = 0;
    id observer = [NSNotificationCenter.defaultCenter addObserverForName:SGRAppleProductChangedNotification object:nil
        queue:nil usingBlock:^(NSNotification *note) { if (note.object) ++publications; }];

    for (NSString *transition in @[@"ingress", @"connect ingress", @"speaker", @"remote", @"other UID", @"off", @"power"]) {
        service.remote = NO;
        sg_musicIcons = YES;
        outputUID = @"A";
        port = AVAudioSessionPortBluetoothA2DP;
        [window addSubview:footer];
        changed(AVAudioSessionRouteChangeNotification);
        power(CBManagerStatePoweredOn, 2);
        deliverProduct(0x2002, NO)();
        dispatch_block_t late = deliverProduct(0x2002, YES);
        replies.lastObject([transition isEqual:@"power"] ? @"airpods" : @"headphones");
        // Decided before the transition, so one that wrongly drops the stored product fails below.
        NSString *known = SGRAppleKnownProductSymbol(outputUID);
        if ([transition isEqual:@"ingress"]) {
            port = AVAudioSessionPortBuiltInSpeaker;
            dispatch_async(dispatch_get_main_queue(), late);
            dispatch_group_t posting = dispatch_group_create();
            dispatch_group_async(posting, dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
                [NSNotificationCenter.defaultCenter postNotificationName:AVAudioSessionRouteChangeNotification object:nil];
            });
            HARNESS_CHECK(!dispatch_group_wait(posting, dispatch_time(DISPATCH_TIME_NOW, 2*NSEC_PER_SEC)));
            drain();
        } else if ([transition isEqual:@"connect ingress"]) {
            service.remote = YES;
            entityHandoff(service, late);
        } else if ([transition isEqual:@"off"]) { sg_musicIcons = NO; SGRPlayerMusicIconsChanged(); }
        else if ([transition isEqual:@"power"]) power(CBManagerStatePoweredOff, 2);
        else {
            if ([transition isEqual:@"speaker"]) port = AVAudioSessionPortBuiltInSpeaker;
            if ([transition isEqual:@"remote"]) service.remote = YES;
            if ([transition isEqual:@"other UID"]) outputUID = @"B";
            changed([transition isEqual:@"remote"] ? SGRConnectEntityChanged : AVAudioSessionRouteChangeNotification);
        }
        NSUInteger retired = centralInits, ended = cancellations;
        if (![transition hasSuffix:@"ingress"]) late();
        finishWorker();
        // Bluetooth off reads nothing more, but the product read before still draws the output.
        if ([transition isEqual:@"power"]) {
            HARNESS_CHECK(known ? [SGRAppleKnownProductSymbol(outputUID) isEqual:known] : !SGRAppleKnownProductSymbol(outputUID));
            HARNESS_CHECK([button.symbol isEqual:known ?: @"hifispeaker.fill"] &&
                          (known ? [SGRPlayerLocalProductSymbol() isEqual:known] : !SGRPlayerLocalProductSymbol()));
        }
        HARNESS_CHECK(centralInits == retired && cancellations == ended && !SGRAppleProductSymbolForUID(@"A") &&
                      publications == 0 && !SGRAppleProductSymbolForUID(@"B"));
        [footer removeFromSuperview];
    }
    [sheet viewWillAppear:NO];
    NSUInteger idleConnections = connections;
    power(CBManagerStatePoweredOff, 1);
    power(CBManagerStatePoweredOn, 1);
    HARNESS_CHECK(connections == idleConnections);
    changed(AVAudioSessionRouteChangeNotification);
    power(CBManagerStatePoweredOn, 1);
    entityHandoff(retiredService, deliverProduct(0x2002, NO));
    HARNESS_CHECK(!SGRRemoteConnectEntity() && [SGRAppleProductSymbolForUID(outputUID) isEqual:@"airpods"] && publications == 1);
    provider.service = nil;
    [provider provideConnectAggregatorLegacyAPI];
    power(CBManagerStatePoweredOn, 1);
    NSUInteger localEpoch = SGRAppleProductsEpoch();
    entityHandoff(service, deliverProduct(0x2002, NO));
    HARNESS_CHECK(SGRAppleProductsEpoch() == localEpoch && [SGRAppleProductSymbolForUID(outputUID) isEqual:@"airpods"] && publications == 2);
    provider.service = service;
    [provider provideConnectAggregatorLegacyAPI];
    changed(AVAudioSessionRouteChangeNotification);
    publications = 0;
    power(CBManagerStatePoweredOn, 1);
    dispatch_block_t old = deliverProduct(0x2014, YES);
    radioTimer();
    changed(AVAudioSessionRouteChangeNotification);
    power(CBManagerStatePoweredOn, 1);
    dispatch_block_t current = deliverProduct(0x2002, NO);
    NSUInteger ended = cancellations;
    old();
    HARNESS_CHECK(cancellations == ended && publications == 0 && !glyph.hidden);
    current();
    drain();
    UIImageView *overlay = (id)sheet.view.subviews.lastObject;
    HARNESS_CHECK(publications == 1 && [SGRAppleProductSymbolForUID(@"A") isEqual:@"airpods"] &&
                  [overlay isKindOfClass:UIImageView.class] && overlay.image && glyph.mask &&
                  !glyph.hidden && glyph.opacity == nativeOpacity && original.hidden && !original.mask);
    [sheet.view layoutIfNeeded];
    [CATransaction flush];
    drain();
    NSUInteger sessions = sessionQueries, lookups = aggregatorQueries, walks = sheetWalks;
    for (int i = 0; i < 5; ++i) drain();
    if (sessionQueries != sessions || aggregatorQueries != lookups || sheetWalks != walks)
        HARNESS_FAIL(@"idle commits: %lu session, %lu aggregator, %lu layer/view visits",
                     sessionQueries - sessions, aggregatorQueries - lookups, sheetWalks - walks);
    FixtureImageLayer *watched = (id)glyph;
    NSUInteger adds = watched.adds, removes = watched.removes;
    HARNESS_CHECK(adds > removes);
    CGRect initial = overlay.frame;
    for (int step = 1; step <= 4; step++) {
        playing.bounds = CGRectMake(0, step, 190, 85);
        drain();
        HARNESS_CHECK(CGRectEqualToRect(overlay.frame, CGRectOffset(initial, 0, -step)));
        HARNESS_CHECK(watched.adds == adds && watched.removes == removes);
    }
    playing.bounds = CGRectMake(0, 0, 190, 85);
    FixtureWatchedLayer *branch = [FixtureWatchedLayer layer];
    branch.frame = playing.bounds;
    [playing.layer addSublayer:branch];
    [branch addSublayer:glyph];
    drain();
    HARNESS_CHECK(branch.adds && !branch.removes && glyph.mask && CGRectEqualToRect(overlay.frame, initial));
    NSUInteger branchAdds = branch.adds;
    branch.bounds = CGRectOffset(branch.bounds, 3, 0);
    drain();
    HARNESS_CHECK(CGRectEqualToRect(overlay.frame, CGRectOffset(initial, -3, 0)));
    HARNESS_CHECK(branch.adds == branchAdds && !branch.removes);
    [playing.layer addSublayer:glyph];
    [branch removeFromSuperlayer];
    drain();
    HARNESS_CHECK(branch.removes == branchAdds && watched.adds == adds && watched.removes == removes);
    HARNESS_CHECK(glyph.mask && CGRectEqualToRect(overlay.frame, initial));
    ink.fillColor = UIColor.redColor.CGColor;
    drain();
    HARNESS_CHECK(CGColorEqualToColor(overlay.tintColor.CGColor, UIColor.redColor.CGColor));
    glyph.contents = nil;
    drain();
    HARNESS_CHECK(!overlay.superview && !glyph.mask && glyph.opacity == nativeOpacity && !glyph.hidden && original.hidden);
    glyph.contents = original.contents;
    drain();
    HARNESS_CHECK(overlay.superview && glyph.mask);

    adds = watched.adds;
    removes = watched.removes;
    CALayer *competing = [FixtureImageLayer layer];
    competing.frame = CGRectOffset(glyph.frame, -20, 0);
    competing.contents = glyph.contents;
    CALayer *wrapper = [CALayer layer];
    wrapper.frame = playing.bounds;
    [playing.layer addSublayer:wrapper];
    [wrapper addSublayer:competing];
    drain();
    // Two glyphs: nothing new is masked, and the held one stays until Spotify redraws or kRedrawWait passes.
    HARNESS_CHECK(overlay.superview && glyph.mask && !competing.mask && glyph.opacity == nativeOpacity && competing.opacity == 1 &&
                  !glyph.hidden && !competing.hidden);
    competing.frame = glyph.frame;
    drain();
    HARNESS_CHECK(overlay.superview && glyph.mask && competing.mask && glyph.mask != competing.mask);
    CALayer *foreign = [CALayer layer];
    competing.mask = foreign;
    drain();
    HARNESS_CHECK(!overlay.superview && glyph.mask && competing.mask == foreign);
    HARNESS_CHECK(watched.adds == adds && watched.removes == removes);
    [competing removeFromSuperlayer];
    spin(0.2);
    HARNESS_CHECK(overlay.superview && glyph.mask && competing.mask == foreign);
    HARNESS_CHECK([(FixtureImageLayer *)competing adds] > 0 &&
                  [(FixtureImageLayer *)competing adds] == [(FixtureImageLayer *)competing removes]);
    glyph.opacity = 0;
    drain();
    HARNESS_CHECK(overlay.superview && glyph.mask && glyph.opacity == 0);
    glyph.position = CGPointMake(glyph.position.x - 1, glyph.position.y);
    [sheet viewDidDisappear:NO];
    drain();
    HARNESS_CHECK(watched.removes == watched.adds && !overlay.superview);
    glyph.position = CGPointMake(glyph.position.x + 1, glyph.position.y);
    HARNESS_CHECK(!glyph.mask && glyph.opacity == 0 && competing.mask == foreign);
    glyph.opacity = nativeOpacity;
    [sheet viewWillAppear:NO];
    power(CBManagerStatePoweredOn, 1);
    deliverProduct(0x2002, NO)();
    drain();
    overlay = (id)sheet.view.subviews.lastObject;
    HARNESS_CHECK([overlay isKindOfClass:UIImageView.class] && glyph.mask);
    glyph.hidden = YES;
    drain();
    HARNESS_CHECK(overlay.superview && glyph.mask && glyph.hidden && glyph.opacity == nativeOpacity);
    [sheet viewDidDisappear:NO];
    HARNESS_CHECK(!glyph.mask && glyph.hidden && original.hidden);
    glyph.hidden = NO;
    [sheet viewWillAppear:NO];
    power(CBManagerStatePoweredOn, 1);
    deliverProduct(0x2002, NO)();
    drain();
    overlay = (id)sheet.view.subviews.lastObject;
    HARNESS_CHECK([overlay isKindOfClass:UIImageView.class] && glyph.mask);
    CALayer *other = addCard(sheet.view, 90);
    drain();
    HARNESS_CHECK(overlay.superview && glyph.mask && !other.mask && original.hidden && !other.hidden);
    playing.backgroundColor = nil;
    CALayer *siblingCard = [CALayer layer];
    siblingCard.frame = playing.bounds;
    siblingCard.backgroundColor = UIColor.blackColor.CGColor;
    [playing.layer insertSublayer:siblingCard atIndex:0];
    drain();
    HARNESS_CHECK(overlay.superview && glyph.mask && !other.mask);
    CALayer *rootWrapper = [CALayer layer];
    rootWrapper.frame = playing.frame;
    CALayer *crossBranchGlyph = [FixtureImageLayer layer];
    crossBranchGlyph.contents = glyph.contents;
    crossBranchGlyph.frame = CGRectOffset(glyph.frame, -20, 0);
    [rootWrapper addSublayer:crossBranchGlyph];
    [sheet.view.layer addSublayer:rootWrapper];
    drain();
    HARNESS_CHECK(overlay.superview && glyph.mask && !crossBranchGlyph.mask);
    [rootWrapper removeFromSuperlayer];
    drain();
    HARNESS_CHECK(overlay.superview && glyph.mask);
    CALayer *overlapping = [CALayer layer];
    overlapping.frame = siblingCard.frame;
    overlapping.backgroundColor = UIColor.blackColor.CGColor;
    [playing.layer insertSublayer:overlapping atIndex:0];
    drain();
    HARNESS_CHECK(overlay.superview && glyph.mask && !other.mask);
    [overlapping removeFromSuperlayer];
    drain();
    HARNESS_CHECK(overlay.superview && glyph.mask);
    service.remote = YES;
    HARNESS_CHECK([SGRPlayerLocalProductSymbol() isEqual:@"airpods"]);
    entityHandoff(service, ^{
        HARNESS_CHECK(!SGRPlayerLocalProductSymbol());
    });
    HARNESS_CHECK(overlay.superview && glyph.mask && original.hidden);
    // Spotify never redraws: given back after kRedrawWait.
    spin(kSheetRedrawWait);
    HARNESS_CHECK(!overlay.superview && !glyph.mask && glyph.opacity == nativeOpacity && original.hidden);
    [sheet viewDidDisappear:NO];
    [window addSubview:footer];
    UIImageView *source = (id)button.superview;
    source.tintColor = UIColor.whiteColor;
    // Drawn before the route is asked: the Bluetooth output's stored product, not the generic speaker (issue #131).
    HARNESS_CHECK([button.symbol isEqual:@"airpods"] && [SGRAppleKnownProductSymbol(outputUID) isEqual:@"airpods"]);
    port = AVAudioSessionPortBuiltInSpeaker;
    outputUID = @"phone";
    changed(AVAudioSessionRouteChangeNotification);
    HARNESS_CHECK([button.symbol isEqual:@"airplayaudio"]);
    HARNESS_CHECK(!SGRPlayerLocalProductSymbol());
    [footer removeFromSuperview];
    service.remote = NO;
    port = AVAudioSessionPortBluetoothA2DP;
    outputUID = @"offscreen";
    NSUInteger closed = centralInits;
    changed(AVAudioSessionRouteChangeNotification);
    HARNESS_CHECK(centralInits == closed);
    [sheet viewWillAppear:NO];
    HARNESS_CHECK(centralInits == closed + 1);
    power(CBManagerStatePoweredOn, 1);
    dispatch_block_t late = deliverProduct(0x2002, NO);
    NSUInteger priorCancels = cancellations, priorConnections = connections;
    changed(UIApplicationDidEnterBackgroundNotification);
    HARNESS_CHECK(cancellations == priorCancels + 1);
    late();
    changed(AVAudioSessionRouteChangeNotification);
    power(CBManagerStatePoweredOn, 1);
    HARNESS_CHECK(connections == priorConnections && centralInits == closed + 1 && !SGRAppleProductSymbolForUID(outputUID));
    changed(UIApplicationWillEnterForegroundNotification);
    HARNESS_CHECK(centralInits == closed + 1);
    changed(UIApplicationDidBecomeActiveNotification);
    HARNESS_CHECK(centralInits == closed + 2);
    [sheet viewDidDisappear:NO];
    NSUInteger stopped = connections;
    power(CBManagerStatePoweredOn, 1);
    HARNESS_CHECK(connections == stopped);
    for (NSNumber *background in @[@NO, @YES]) {
        changed(AVAudioSessionRouteChangeNotification);
        [sheet viewWillAppear:NO];
        power(CBManagerStatePoweredOn, 1);
        dispatch_block_t completion = deliverProduct(0x2002, NO), deadline = radioTimer;
        radioTimer = nil;
        deadline();
        dispatch_block_t retry = radioTimer;
        HARNESS_CHECK(retry);
        NSUInteger starts = centralInits, connected = connections;
        if (background.boolValue) changed(UIApplicationDidEnterBackgroundNotification);
        else [sheet viewDidDisappear:NO];
        retry();
        deadline();
        completion();
        if (background.boolValue) [sheet viewDidDisappear:NO];
        changed(UIApplicationDidBecomeActiveNotification);
        HARNESS_CHECK(centralInits == starts && connections == connected && !SGRPlayerLocalProductSymbol());
    }
    [sheet.view removeFromSuperview];
    [NSNotificationCenter.defaultCenter removeObserver:observer];
    sheetOwnershipChecks(window);
    [window addSubview:footer];
    drain();
    bindingChecks(provider, service, button);
    menuHandoffChecks(provider, service);
    cacheMenuChecks(service, button);
    systemOutput = [FixtureRoute new];
    systemOutput.routeGlyph = @"iphone";
    systemOutput.isDeviceSpeakerRoute = YES;
    SGRAppleProductChoose(outputUID, @0x2002);
    changed(AVAudioSessionRouteChangeNotification);
    answer(replies.count - 1, nil);
    checkProduct(button, @"airpods");
    port = AVAudioSessionPortAirPlay;
    changed(AVAudioSessionRouteChangeNotification);
    answer(replies.count - 1, nil);
    HARNESS_CHECK([button.symbol isEqual:@"airplayaudio"] && !SGRPlayerLocalProductSymbol());
    systemOutput = nil;
    contextOutput = [FixtureRoute new];
    for (NSString *model in @[@"Macmini9,1", @"iMac21,1"]) {
        contextOutput.modelID = model;
        changed(AVAudioSessionRouteChangeNotification);
        answer(replies.count - 1, nil);
        checkProduct(button, [model isEqual:@"iMac21,1"] ? @"desktopcomputer" : @"macmini");
    }
    contextOutput = nil;
    changed(AVAudioSessionRouteChangeNotification);
    answer(replies.count - 1, @"desktopcomputer");
    HARNESS_CHECK(!SGRPlayerLocalProductSymbol());
    port = AVAudioSessionPortCarAudio;
    noCarPlayGlyph = YES;
    changed(AVAudioSessionRouteChangeNotification);
    checkProduct(button, @"car.fill");
    answer(replies.count - 1, nil);
    checkProduct(button, @"car.fill");
    noCarPlayGlyph = NO;
    [footer removeFromSuperview];
}

static void runChecks(UIWindow *window) {
    @autoreleasepool {
        dragChecks();
        drain();
        replies = [NSMutableArray array];
        FixtureService *service = [FixtureService new];
        service.deviceType = 1;
        _TtC22Connect_AggregatorImpl24ConnectAggregatorService *provider = [_TtC22Connect_AggregatorImpl24ConnectAggregatorService new];
        provider.service = service;
        [provider provideConnectAggregatorLegacyAPI];
        _TtC18Connect_VolumeImpl21AggregatorEventSource *events = [_TtC18Connect_VolumeImpl21AggregatorEventSource new];
        UIView *routeHost = [UIView new];
        SGRPlayerLyricsGlyphIn(routeHost);
        port = AVAudioSessionPortAirPlay;
        [window addSubview:routeHost];
        drain();
        HARNESS_CHECK(replies.count == 1);
        UIImageView *source = [[UIImageView alloc] initWithFrame:CGRectMake(0,0,19,19)];
        source.tintColor = UIColor.greenColor;
        source.image = [[UIImage systemImageNamed:@"speaker.fill"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        UIView *host = [UIView new];
        [window addSubview:host];
        [host addSubview:source];
        for (int i = 0; i < 4; ++i) SGRPlayerConnectGlyphIn(host, host);
        drain();
        HARNESS_CHECK(replies.count == 1);
        SGRGlyphView *glyph = shownStandIn(source);
        HARNESS_CHECK([glyph.symbol isEqual:@"airplayaudio"] && glyph.image);
        CGRect bounds = source.bounds, frame = source.frame;
        UIImage *placeholder = source.image;
        void (^checkGeometry)(void) = ^{
            HARNESS_CHECK(CGRectEqualToRect(source.bounds, bounds) && CGRectEqualToRect(source.frame, frame) && source.image == placeholder);
            HARNESS_CHECK(CGSizeEqualToSize(glyph.bounds.size, glyph.image.size));
            HARNESS_CHECK(CGPointEqualToPoint(glyph.center, CGPointMake(CGRectGetMidX(bounds), CGRectGetMidY(bounds))));
        };
        checkGeometry();
        CGSize airplaySize = glyph.bounds.size;
        changed(UIApplicationWillResignActiveNotification);
        NSUInteger reads = aggregatorQueries, sessions = sessionQueries;
        requestRoute(YES);
        changed(UIApplicationWillEnterForegroundNotification);
        HARNESS_CHECK(aggregatorQueries == reads && sessionQueries == sessions && replies.count == 1);
        changed(UIApplicationDidBecomeActiveNotification);
        HARNESS_CHECK(replies.count == 2);
        answer(1, @"homepod.fill");
        HARNESS_CHECK([glyph.symbol isEqual:@"homepod.fill"]);
        answer(0, @"headphones");
        HARNESS_CHECK([glyph.symbol isEqual:@"homepod.fill"]);
        [routeHost removeFromSuperview];
        [window addSubview:routeHost];
        drain();
        HARNESS_CHECK([glyph.symbol isEqual:@"homepod.fill"]);
        service.remote = YES;
        changed(SGPlayerPlaybackLocationDidChangeNotification);
        HARNESS_CHECK([glyph.symbol isEqual:@"laptopcomputer"] && glyph.image.renderingMode == UIImageRenderingModeAlwaysOriginal);
        checkSpeakerToggle(glyph, @"laptopcomputer", @"laptopcomputer");
        port = AVAudioSessionPortBuiltInSpeaker;
        service.missingRemoteEntity = YES;
        changed(AVAudioSessionRouteChangeNotification);
        checkSpeakerToggle(glyph, @"airplayaudio", @"airplayaudio");
        port = AVAudioSessionPortBuiltInReceiver;
        service.missingRemoteEntity = NO;
        changed(AVAudioSessionRouteChangeNotification);
        source.tintColor = UIColor.whiteColor;
        speakerIcon = @YES;
        SGRPlayerRefreshConnect();
        HARNESS_CHECK([glyph.symbol isEqual:@"airplayaudio"]);
        source.tintColor = UIColor.greenColor;
        HARNESS_CHECK([glyph.symbol isEqual:@"laptopcomputer"]);
        speakerIcon = nil;
        port = AVAudioSessionPortAirPlay;
        changed(AVAudioSessionRouteChangeNotification);
        service.deviceType = 3;
        [events aggregator:service didUpdateActiveConnectEntity:service];
        HARNESS_CHECK([glyph.symbol isEqual:@"iphone"]);
        service.deviceType = 6;
        [events aggregator:service didUpdateActiveConnectEntity:service];
        HARNESS_CHECK([glyph.symbol isEqual:@"tv.and.hifispeaker.fill"]);
        checkGeometry();
        HARNESS_CHECK(glyph.bounds.size.width > airplaySize.width);
        service.deviceType = 5;
        [events aggregator:service didUpdateActiveConnectEntity:service];
        HARNESS_CHECK([glyph.symbol isEqual:@"tv"]);
        source.tintColor = UIColor.whiteColor;
        HARNESS_CHECK([glyph.symbol isEqual:@"airplayaudio"] && glyph.image.renderingMode == UIImageRenderingModeAlwaysTemplate);
        source.tintColor = UIColor.greenColor;
        HARNESS_CHECK([glyph.symbol isEqual:@"tv"] && glyph.image.renderingMode == UIImageRenderingModeAlwaysOriginal);
        sg_litDevice = NO;
        SGRPlayerRefreshConnect();
        HARNESS_CHECK([glyph.symbol isEqual:@"tv"] && glyph.image.renderingMode == UIImageRenderingModeAlwaysTemplate &&
                      [glyph.tintColor isEqual:footerRest(glyph)]);
        sg_litDevice = YES;
        SGRPlayerRefreshConnect();
        HARNESS_CHECK([glyph.symbol isEqual:@"tv"] && glyph.image.renderingMode == UIImageRenderingModeAlwaysOriginal);
        sg_deviceSymbols = NO;
        SGRPlayerRefreshConnect();
        HARNESS_CHECK([glyph.symbol isEqual:@"airplayaudio"] && glyph.image.renderingMode == UIImageRenderingModeAlwaysOriginal);
        checkGeometry();
        sg_deviceSymbols = YES;
        SGRPlayerRefreshConnect();
        HARNESS_CHECK([glyph.symbol isEqual:@"tv"]);
        dispatch_group_t posted = dispatch_group_create();
        dispatch_semaphore_t entered = dispatch_semaphore_create(0), release = dispatch_semaphore_create(0);
        _TtC22Connect_AggregatorImpl24ConnectAggregatorService *older = [_TtC22Connect_AggregatorImpl24ConnectAggregatorService new];
        older.service = [FixtureService new];
        older.insideLookup = ^{
            dispatch_semaphore_signal(entered);
            HARNESS_CHECK(!dispatch_semaphore_wait(release, dispatch_time(DISPATCH_TIME_NOW, 2*NSEC_PER_SEC)));
        };
        dispatch_group_async(posted, dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
            [older provideConnectAggregatorLegacyAPI];
        });
        HARNESS_CHECK(!dispatch_semaphore_wait(entered, dispatch_time(DISPATCH_TIME_NOW, 2*NSEC_PER_SEC)));
        FixtureService *replacement = [FixtureLocalService new];
        replacement.remote = YES;
        replacement.deviceType = 2;
        provider.service = replacement;
        NSUInteger before = SGRAppleProductsEpoch();
        dispatch_group_t newer = dispatch_group_create();
        dispatch_group_async(newer, dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
            [provider provideConnectAggregatorLegacyAPI];
            [provider provideConnectAggregatorLegacyAPI];
        });
        HARNESS_CHECK(!dispatch_group_wait(newer, dispatch_time(DISPATCH_TIME_NOW, 2*NSEC_PER_SEC)));
        HARNESS_CHECK(SGRAppleProductsEpoch() == before + 1);
        [events aggregator:service didUpdateActiveConnectEntity:service];
        HARNESS_CHECK(SGRAppleProductsEpoch() == before + 1);
        dispatch_semaphore_signal(release);
        HARNESS_CHECK(!dispatch_group_wait(posted, dispatch_time(DISPATCH_TIME_NOW, 2*NSEC_PER_SEC)));
        HARNESS_CHECK(SGRAppleProductsEpoch() == before + 1);
        drain();
        HARNESS_CHECK(SGRRemoteConnectEntity() == replacement && [glyph.symbol isEqual:@"ipad"]);
        [routeHost removeFromSuperview];
        NSUInteger closedQueries = sessionQueries, pending = replies.count;
        changed(UIApplicationDidBecomeActiveNotification);
        HARNESS_CHECK(sessionQueries == closedQueries && replies.count == pending);
        replacement.remote = NO;
        port = AVAudioSessionPortBuiltInSpeaker;
        [window addSubview:routeHost];
        drain();
        HARNESS_CHECK([glyph.symbol isEqual:@"airplayaudio"] && glyph.image);
        checkSpeakerToggle(glyph, @"iphone", @"airplayaudio");
        fixtureIdiom = UIUserInterfaceIdiomPad;
        checkSpeakerToggle(glyph, @"ipad", @"airplayaudio");
        port = AVAudioSessionPortBuiltInReceiver;
        changed(AVAudioSessionRouteChangeNotification);
        HARNESS_CHECK([glyph.symbol isEqual:@"airplayaudio"] && !SGRPlayerLocalProductSymbol());
        checkSpeakerToggle(glyph, @"iphone", @"airplayaudio");
        fixtureIdiom = UIUserInterfaceIdiomPhone;
        checkGeometry();
        port = AVAudioSessionPortHeadphones;
        changed(UIApplicationDidBecomeActiveNotification);
        HARNESS_CHECK(replies.count == pending + 1);
        answer(replies.count - 1, @"airplay.audio");
        HARNESS_CHECK([glyph.symbol isEqual:@"headphones"] && glyph.image);
        sg_deviceSymbols = NO;
        SGRPlayerRefreshConnect();
        HARNESS_CHECK([glyph.symbol isEqual:@"airplayaudio"] && glyph.image);
        sg_deviceSymbols = YES;
        SGRPlayerRefreshConnect();
        HARNESS_CHECK([glyph.symbol isEqual:@"headphones"] && !SGRPlayerLocalProductSymbol());
        changed(AVAudioSessionRouteChangeNotification);
        answer(replies.count - 1, @"no.such.route.symbol");
        HARNESS_CHECK([glyph.symbol isEqual:@"headphones"] && glyph.image);
        changed(AVAudioSessionRouteChangeNotification);
        answer(replies.count - 1, @"fixture.private.device");
        HARNESS_CHECK([glyph.symbol isEqual:@"fixture.private.device"] && glyph.image);
        checkSpeakerToggle(glyph, @"fixture.private.device", @"fixture.private.device");
        // Inactive drawing, route config changes and Connect updates must make zero currentRoute queries; activation resolves once.
        port = AVAudioSessionPortBluetoothA2DP;
        outputUID = @"AA:BB:CC:DD:EE:01-tacl";
        SGRAppleProductChoose(outputUID, @0x2014);
        changed(AVAudioSessionRouteChangeNotification);
        drain();
        NSUInteger queriesBeforeResign = sessionQueries, repliesBeforeResign = replies.count;
        changed(UIApplicationWillResignActiveNotification);
        SGRPlayerRefreshConnect();
        [NSNotificationCenter.defaultCenter postNotificationName:AVAudioSessionRouteChangeNotification object:nil userInfo:@{
            AVAudioSessionRouteChangeReasonKey: @(AVAudioSessionRouteChangeReasonRouteConfigurationChange),
        }];
        [NSNotificationCenter.defaultCenter postNotificationName:SGRConnectEntityChanged object:nil];
        drain();
        HARNESS_CHECK(sessionQueries == queriesBeforeResign && replies.count == repliesBeforeResign);
        port = AVAudioSessionPortHeadphones;
        changed(UIApplicationDidBecomeActiveNotification);
        HARNESS_CHECK(sessionQueries > queriesBeforeResign && replies.count == repliesBeforeResign + 1);
        answer(replies.count - 1, @"headphones");
        HARNESS_CHECK([glyph.symbol isEqual:@"headphones"]);

        // B3-1: Spotify glyph assignments while inactive preserve the latest image for handback, defer ink sampling and clear replacement until active.
        UIGraphicsImageRendererFormat *imgFmt = [UIGraphicsImageRendererFormat defaultFormat];
        imgFmt.scale = 2;
        UIImage *inactiveBitmap1 = [[[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(23, 23) format:imgFmt]
            imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
                [UIColor.greenColor setFill];
                [ctx fillRect:CGRectMake(2, 2, 19, 19)];
            }] imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
        UIImage *inactiveBitmap2 = [[[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(25, 25) format:imgFmt]
            imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
                [UIColor.greenColor setFill];
                [ctx fillRect:CGRectMake(2, 2, 21, 21)];
            }] imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
        UIImage *clearBefore = objc_getAssociatedObject(source, &kClearKey);
        NSUInteger inkBefore = imageInkReads;
        changed(UIApplicationWillResignActiveNotification);
        source.image = inactiveBitmap1;
        HARNESS_CHECK(imageInkReads == inkBefore && source.image == inactiveBitmap1 &&
                      objc_getAssociatedObject(source, &kSpotifyImageKey) == inactiveBitmap1 &&
                      objc_getAssociatedObject(source, &kClearKey) == clearBefore);
        source.image = inactiveBitmap2;
        HARNESS_CHECK(imageInkReads == inkBefore && source.image == inactiveBitmap2 &&
                      objc_getAssociatedObject(source, &kSpotifyImageKey) == inactiveBitmap2 &&
                      objc_getAssociatedObject(source, &kClearKey) == clearBefore);
        changed(UIApplicationDidBecomeActiveNotification);
        drain();
        UIImage *clearAfter = objc_getAssociatedObject(source, &kClearKey);
        HARNESS_CHECK(imageInkReads == inkBefore + 1 && clearAfter && clearAfter != clearBefore &&
                      CGSizeEqualToSize(clearAfter.size, inactiveBitmap2.size) && source.image == clearAfter &&
                      objc_getAssociatedObject(source, &kSpotifyImageKey) == inactiveBitmap2);
        // Handback after an inactive Spotify assignment restores the latest Spotify image.
        changed(UIApplicationWillResignActiveNotification);
        source.image = inactiveBitmap1;
        HARNESS_CHECK(imageInkReads == inkBefore + 1 && objc_getAssociatedObject(source, &kSpotifyImageKey) == inactiveBitmap1);
        sg_musicIcons = NO;
        standInForConnect(source);
        HARNESS_CHECK(!shownStandIn(source) && source.image == inactiveBitmap1);
        sg_musicIcons = YES;
        changed(UIApplicationDidBecomeActiveNotification);
        source.image = [[UIImage systemImageNamed:@"speaker.fill"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        standInForConnect(source);
        drain();
        HARNESS_CHECK(shownStandIn(source) == glyph);

        // B3-2: route-configuration notification while inactive without a prior resign latch makes zero currentRoute queries, then resolves on activation.
        Method appStateM = class_getInstanceMethod(UIApplication.class, @selector(applicationState));
        IMP origAppState = method_getImplementation(appStateM);
        IMP inactiveAppState = imp_implementationWithBlock(^UIApplicationState(UIApplication *app) { return UIApplicationStateInactive; });
        FixtureSession *inactivePrev = [FixtureSession new];
        inactivePrev.portType = AVAudioSessionPortBluetoothA2DP;
        inactivePrev.UID = @"cold-attached-prev";
        port = AVAudioSessionPortBuiltInSpeaker;
        outputUID = @"cold-attached-next";
        atomic_store(&sg_backgrounded, NO);
        atomic_store(&sg_routeActive, NO);
        method_setImplementation(appStateM, inactiveAppState);
        NSUInteger coldAttachedQueries = sessionQueries, coldAttachedReplies = replies.count;
        postConfiguration(inactivePrev);
        [NSNotificationCenter.defaultCenter postNotificationName:AVAudioSessionRouteChangeNotification object:nil userInfo:@{
            AVAudioSessionRouteChangeReasonKey: @(AVAudioSessionRouteChangeReasonRouteConfigurationChange),
            AVAudioSessionRouteChangePreviousRouteKey: inactivePrev,
        }];
        drain();
        HARNESS_CHECK(sessionQueries == coldAttachedQueries && replies.count == coldAttachedReplies);
        port = AVAudioSessionPortHeadphones;
        method_setImplementation(appStateM, origAppState);
        imp_removeBlock(inactiveAppState);
        changed(UIApplicationDidBecomeActiveNotification);
        HARNESS_CHECK(sessionQueries > coldAttachedQueries && replies.count == coldAttachedReplies + 1);
        answer(replies.count - 1, @"headphones");
        HARNESS_CHECK([glyph.symbol isEqual:@"headphones"]);

        productChecks(window, routeHost, replacement, service, provider, glyph);

        sg_musicIcons = NO;
        SGRGlyphButton *lyrics = SGRPlayerLyricsGlyphIn(host);
        SGRPlayerLyricsChanged();
        SPTEncoreIconView *encore = (id)lyrics.subviews.lastObject;
        HARNESS_CHECK([[encore valueForKey:@"icon"] isEqual:@"quote"]);
        sg_lyricsOpen = YES;
        SGRPlayerLyricsChanged();
        HARNESS_CHECK([[encore valueForKey:@"icon"] isEqual:@"quoteActive"]);
        UIView *djHost = [UIView new];
        [window addSubview:djHost];
        SGRGlyphButton *dj = SGRPlayerLyricsGlyphIn(djHost);
        SGRPlayerLyricsChanged();
        HARNESS_CHECK([[dj.subviews.lastObject valueForKey:@"icon"] isEqual:@"quoteActive"]);
        [djHost removeFromSuperview];
        sg_lyricsOpen = NO;
        SGRPlayerLyricsChanged();
        HARNESS_CHECK([[encore valueForKey:@"icon"] isEqual:@"quote"]);
        HARNESS_CHECK(lyrics.subviews.firstObject.alpha == 0);
        sg_quoteAvailable = NO;
        UIView *missingHost = [UIView new];
        [window addSubview:missingHost];
        SGRGlyphButton *missing = SGRPlayerLyricsGlyphIn(missingHost);
        HARNESS_CHECK(!missing.glyph.hidden && [missing.glyph.symbol isEqual:@"quote.bubble"]);
        sg_lyricsOpen = YES;
        SGRPlayerLyricsChanged();
        HARNESS_CHECK(!lyrics.glyph.hidden && [lyrics.glyph.symbol isEqual:@"quote.bubble.fill"] && !encore.superview);
        sg_lyricsOpen = NO;
        SGRPlayerLyricsChanged();
        HARNESS_CHECK(!lyrics.glyph.hidden && [lyrics.glyph.symbol isEqual:@"quote.bubble"]);
        rejectedProviderCheck(provider);
        puts("PASS route ordering, footer glyphs, Bluetooth authorization, batch invalidation, retry isolation and Connect sheet redraws");
        exit(0);
    }
}

@interface RouteApp : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation RouteApp
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    replies = [NSMutableArray array];
    // B3-2 cold-inactive launch: before any resign or activation, route-configuration changes must not read currentRoute.
    HARNESS_CHECK(!atomic_load(&sg_backgrounded));
    FixtureSession *coldPrev = [FixtureSession new];
    coldPrev.portType = AVAudioSessionPortBluetoothA2DP;
    coldPrev.UID = @"cold-launch-prev";
    port = AVAudioSessionPortHeadphones;
    outputUID = @"cold-launch-next";
    NSUInteger coldQueries = sessionQueries;
    postConfiguration(coldPrev);
    [NSNotificationCenter.defaultCenter postNotificationName:AVAudioSessionRouteChangeNotification object:nil userInfo:@{
        AVAudioSessionRouteChangeReasonKey: @(AVAudioSessionRouteChangeReasonRouteConfigurationChange),
        AVAudioSessionRouteChangePreviousRouteKey: coldPrev,
    }];
    HARNESS_CHECK(sessionQueries == coldQueries && replies.count == 0);
    port = nil;
    outputUID = nil;
    self.window = [[UIWindow alloc] initWithFrame:CGRectMake(0,0,200,200)];
    self.window.traitOverrides.displayScale = 2;
    self.window.rootViewController = [UIViewController new];
    [self.window makeKeyAndVisible];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(startChecks:)
                                              name:UIApplicationDidBecomeActiveNotification object:nil];
    return YES;
}
- (void)startChecks:(NSNotification *)note {
    [NSNotificationCenter.defaultCenter removeObserver:self name:note.name object:nil];
    [NSTimer scheduledTimerWithTimeInterval:0 repeats:NO block:^(NSTimer *timer) { runChecks(self.window); }];
}
@end
int main(int argc, char **argv) {
    // Products stored by an earlier run would answer before the reads every check drives.
    [NSUserDefaults.standardUserDefaults setObject:@{@"unresolvable": @0xffff, @"malformed": @{@"manual": @YES, @"id": @"bad"},
        @"fraction": @8194.5, @"boolean": @{@"manual": @YES, @"id": @YES}, @"negative": @(-1), @"overflow": @65536}
                                           forKey:SGRKeyPlayerBluetoothProducts];
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(RouteApp.class)); }
}
