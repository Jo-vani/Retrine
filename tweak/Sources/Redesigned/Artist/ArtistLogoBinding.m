#import "ArtistLogoBinding.h"
#import "Artist.h"
#import "Core/SGCore.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/AnimatedArtwork/SGArtistLogoPresentation.h"
#import "Shared/AnimatedArtwork/SGArtistLogoMedia.h"
#import "Shared/AnimatedArtwork/SGFanart.h"
#import "Shared/ArtworkManager/SGArtworkStudio.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Redesigned/Kit/SGRLogoMotion.h"
#import "ArtistLogoEffect.h"

#import <objc/runtime.h>

static char ownerKey;
static void SGRFetchLogoSnapshot(NSString *uri, void (^done)(SGArtistLogoEdit *)) {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        SGArtistLogoEdit *edit = [SGArtistLogoEdit beginForArtist:uri error:nil];
        dispatch_async(dispatch_get_main_queue(), ^{ done(edit); });
    });
}

typedef NS_ENUM(NSUInteger, LogoState) { LogoDirty, LogoLoading, LogoSettled };
typedef NS_ENUM(NSUInteger, LogoSource) { LogoName, LogoApple, LogoFanart, LogoCustom };

@interface SGRPreparedLogo : NSObject
@property (nonatomic) SGArtistLogoEdit *edit;
@property (nonatomic) UIImage *image;
@property (nonatomic) CGRect ink;
@property (nonatomic) SGArtistLogoAdjustments adjustments;
@property (nonatomic) NSDictionary *record;
@property (nonatomic) UIColor *accent;
@property (nonatomic) SGRLogoLook *look;
@end
@implementation SGRPreparedLogo @end

static NSCache<NSString *, SGRPreparedLogo *> *preparedLogos(void) {
    static NSCache *cache;
    if (!cache) {
        cache = [NSCache new];
        // A centered 1200×400 master with a Studio halo occupies nearly 4 MiB.
        cache.totalCostLimit = 64 * 1024 * 1024;
        cache.countLimit = 64;
        [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidReceiveMemoryWarningNotification
            object:nil queue:nil usingBlock:^(NSNotification *note) { [cache removeAllObjects]; }];
    }
    return cache;
}

static UIColor *logoAccent(void) {
    return [SGRAccent() resolvedColorWithTraitCollection:UITraitCollection.currentTraitCollection];
}

static SGRPreparedLogo *preparedLogo(NSString *uri) {
    SGRPreparedLogo *logo = [preparedLogos() objectForKey:uri];
    if (!logo) return nil;
    if (logo.edit.canPresentReadImage && logo.record == SGArtworkRecord(SGArtworkArtistLogo, uri) &&
        (!logo.accent || [logo.accent isEqual:logoAccent()])) return logo;
    [preparedLogos() removeObjectForKey:uri];
    return nil;
}

static void prepareLogo(SGArtistLogoEdit *edit, void (^done)(SGRPreparedLogo *)) {
    SGArtistLogoRead(edit, ^(UIImage *image, NSError *why) {
        if (!image || edit.superseded) { done(nil); return; }
        SGRPreparedLogo *logo = [SGRPreparedLogo new];
        logo.edit = edit;
        logo.image = image;
        logo.ink = edit.trimRect;
        logo.adjustments = edit.adjustments;
        logo.record = SGArtworkRecord(SGArtworkArtistLogo, edit.artistURI);
        void (^finish)(void) = ^{
            if (logo.image && !edit.superseded) {
                CGImageRef pixels = logo.image.CGImage;
                [preparedLogos() setObject:logo forKey:edit.artistURI cost:CGImageGetBytesPerRow(pixels) * CGImageGetHeight(pixels)];
            }
            done(logo);
        };
        if (edit.adjustments.tint == SGArtistLogoTintAccent) logo.accent = logoAccent();
        SGArtistLogoPerformMedia(^{
            logo.look = [SGRLogoLook readAt:SGRLogoFolder(edit.revisionID)];
            SGArtworkDesign design = SGArtworkReadDesign(logo.record);
            SGArtistLogoAdjustments adjustments = edit.adjustments;
            if (logo.record) adjustments.scale = design.scale;
            CGRect ink = edit.trimRect;
            logo.image = SGRLogoRender(image, logo.look, design, &ink, &adjustments, logo.accent);
            logo.ink = ink;
            logo.adjustments = adjustments;
            dispatch_async(dispatch_get_main_queue(), finish);
        });
    });
}

static void preloadNext(NSEnumerator *artists, dispatch_block_t completion) {
    NSString *uri = artists.nextObject;
    if (!uri) { if (completion) completion(); return; }
    SGRFetchLogoSnapshot(uri, ^(SGArtistLogoEdit *edit) {
        if (!edit.revisionID || edit.superseded || preparedLogo(uri)) preloadNext(artists, completion);
        else prepareLogo(edit, ^(SGRPreparedLogo *logo) { preloadNext(artists, completion); });
    });
}

@implementation SGRArtistLogoBinding {
    __weak SGRHeaderInfo *_info;
    NSString *_uri, *_name;
    BOOL (^_current)(NSString *, NSString *);
    SGRLogoChoose _choose;
    id _observer, _studioObserver;
    NSUInteger _ticket, _choice;
    BOOL _confirmed;
    LogoSource _source;
    LogoState _state;
}
+ (void)preloadChoices:(dispatch_block_t)completion {
    SGRWatchLogoRemovals();
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSArray *uris = SGArtistLogoURIs(nil);
        dispatch_async(dispatch_get_main_queue(), ^{
            preloadNext([uris objectEnumerator], completion);
        });
    });
}
- (instancetype)initWithInfo:(SGRHeaderInfo *)info current:(BOOL (^)(NSString *, NSString *))current
                      choose:(SGRLogoChoose)choose {
    if (!(self = [super init])) return nil;
    _info = info;
    _current = [current copy];
    _choose = [choose copy];
    SGRArtistLogoBinding *previous = objc_getAssociatedObject(info, &ownerKey);
    [previous retire];
    objc_setAssociatedObject(info, &ownerKey, self, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak typeof(self) weak = self;
    void (^observe)(NSNotification *) = ^(NSNotification *note) {
            dispatch_block_t changed = ^{
                SGRArtistLogoBinding *me = weak;
                if (me && [me ownsInfo:me->_info] && (!note.object || [me->_uri isEqual:note.object])) [me changed];
            };
            if (NSThread.isMainThread) changed();
            else dispatch_async(dispatch_get_main_queue(), changed);
    };
    _observer = [NSNotificationCenter.defaultCenter addObserverForName:SGArtistLogosDidChangeNotification object:nil queue:nil usingBlock:observe];
    _studioObserver = [NSNotificationCenter.defaultCenter addObserverForName:SGArtworkStudioChanged object:nil queue:nil usingBlock:observe];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(fanartChanged:) name:SGFanartKeyDidChange object:nil];
    return self;
}
- (void)dealloc {
    [self stopObserving];
}
- (void)stopObserving {
    [NSNotificationCenter.defaultCenter removeObserver:self name:SGFanartKeyDidChange object:nil];
    [NSNotificationCenter.defaultCenter removeObserver:_observer];
    [NSNotificationCenter.defaultCenter removeObserver:_studioObserver];
}

- (BOOL)ownsInfo:(SGRHeaderInfo *)info {
    return info && info == _info && objc_getAssociatedObject(info, &ownerKey) == self;
}
- (void)detach {
    _ticket++;
    _confirmed = NO;
    _state = LogoDirty;
    if ([self ownsInfo:_info]) {
        _info.chooseLogo = nil;
        if (SGRLogoMoves(_info)) SGRStopLogo(_info);
    }
}
- (void)showName {
    _source = LogoName;
    SGRStopLogo(_info);
    [UIView performWithoutAnimation:^{ [self->_info showTitleImage:nil]; }];
}
- (void)retire {
    [self detach];
    if ([self ownsInfo:_info]) objc_setAssociatedObject(_info, &ownerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self stopObserving];
}
- (BOOL)currentTicket:(NSUInteger)ticket uri:(NSString *)uri name:(NSString *)name {
    return ticket == _ticket && _confirmed && [self ownsInfo:_info] && [_uri isEqual:uri] &&
        [_name isEqual:name] && _current(uri, name);
}

- (void)bindURI:(NSString *)uri name:(NSString *)name {
    if (![self ownsInfo:_info]) return;
    if ((uri && ![uri isEqual:_uri]) || (name.length && ![name isEqual:_name])) {
        [self detach];
        _uri = [uri copy]; _name = [name copy];
        _source = LogoName;
    }
    if (!uri || !name.length) {
        if (_source == LogoName) [self showName];
        if (_confirmed) {
            _confirmed = NO; _ticket++;
            _info.chooseLogo = nil;
            if (_state == LogoLoading) _state = LogoDirty;
        }
        return;
    }
    if (!_confirmed) {
        _confirmed = YES;
        NSUInteger ticket = _ticket;
        __weak typeof(self) weak = self;
        BOOL (^current)(void) = ^BOOL{ return [weak currentTicket:ticket uri:uri name:name]; };
        _info.chooseLogo = ^{
            SGRArtistLogoBinding *opener = weak;
            if (!opener || !current()) return;
            NSUInteger choice = opener->_choice;
            SGRFetchLogoSnapshot(uri, ^(SGArtistLogoEdit *edit) {
                SGRArtistLogoBinding *me = weak;
                if (!me || choice != me->_choice || !current() || edit.superseded) return;
                if (!edit) { me->_choice++; [me storeUnavailable]; }
                me->_choose(uri, name, edit, current);
            });
        };
    }
    [UIView performWithoutAnimation:^{ [self loadIfNeeded]; }];
    if (_source == LogoName && _state != LogoSettled) [self showName];
}

- (void)fanartChanged:(NSNotification *)note {
    if (_source == LogoCustom || _source == LogoApple) return;
    if (_source == LogoFanart) [self showName];
    // The client's observer must finish invalidating its cache before another lookup.
    _choice++;
    _state = LogoDirty;
    dispatch_async(dispatch_get_main_queue(), ^{ [self loadIfNeeded]; });
}

- (void)changed {
    _choice++;
    if (_source == LogoCustom) [self showName];
    _state = LogoDirty;
    [self loadIfNeeded];
}

- (void)storeUnavailable {
    _state = LogoSettled;
    if (_source != LogoName) [self showName];
}

- (void)loadIfNeeded {
    if (_state != LogoDirty || !_confirmed || !_current(_uri, _name)) return;
    _state = LogoLoading;
    NSUInteger ticket = _ticket, choice = _choice;
    NSString *uri = _uri, *name = _name;
    __weak typeof(self) weak = self;
    BOOL (^accept)(SGArtistLogoEdit *) = ^BOOL(SGArtistLogoEdit *edit) {
        SGRArtistLogoBinding *me = weak;
        if (!me || choice != me->_choice) return NO;
        if (![me currentTicket:ticket uri:uri name:name]) {
            if (ticket == me->_ticket) me->_state = LogoDirty;
            return NO;
        }
        if (edit.superseded) { [me changed]; return NO; }
        return YES;
    };
    SGRPreparedLogo *cached = preparedLogo(uri);
    void (^load)(SGArtistLogoEdit *) = ^(SGArtistLogoEdit *edit) {
        if (!accept(edit)) return;
        SGRArtistLogoBinding *me = weak;
        if (!edit) { [me storeUnavailable]; return; }
        if (edit.revisionID) {
            void (^present)(SGRPreparedLogo *) = ^(SGRPreparedLogo *logo) {
                if (!accept(edit)) return;
                SGRArtistLogoBinding *bound = weak;
                bound->_state = LogoSettled;
                if (!logo.image) { [bound showName]; return; }
                bound->_source = LogoCustom;
                SGRStopLogo(bound->_info);
                [bound->_info showTitleImage:logo.image trimRect:logo.ink adjustments:logo.adjustments];
                SGRPlayLogo(bound->_info, logo.look, SGArtworkReadDesign(logo.record), logo.edit.adjustments, logo.accent);
                SGRArtistLogoEffectApply(bound->_info);
            };
            if (cached) present(cached);
            else prepareLogo(edit, present);
            return;
        }
        void (^apply)(UIImage *, BOOL, LogoSource) = ^(UIImage *logo, BOOL definitive, LogoSource source) {
            if (!accept(edit)) return;
            SGRArtistLogoBinding *bound = weak;
            bound->_state = LogoSettled;
            if (!logo) {
                if (definitive || (bound->_source != LogoApple && bound->_source != LogoFanart)) [bound showName];
            } else {
                bound->_source = source;
                [bound->_info showTitleImage:logo];
            }
        };
        void (^fallback)(BOOL) = ^(BOOL appleDefinitive) {
            SGFanartLogo(uri, ^(UIImage *image, BOOL definitive) {
                apply(image, appleDefinitive && definitive, LogoFanart);
            });
        };
        if (me->_source == LogoCustom) [me showName];
        if (!SGEnabled(SGRKeyArtistLogo)) { fallback(YES); return; }
        SGMotionArtistLogoLookup(name, UIScreen.mainScreen.bounds.size.width * UIScreen.mainScreen.scale,
            ^(UIImage *logo, BOOL definitive) {
                if (!accept(edit)) return;
                SGRArtistLogoBinding *bound = weak;
                if (logo || (!definitive && bound->_source == LogoApple)) apply(logo, definitive, LogoApple);
                else fallback(definitive);
            });
    };
    SGArtistLogoEdit *known = cached.edit ?: [SGArtistLogoEdit knownAutomaticForArtist:uri];
    if (known) load(known);
    else SGRFetchLogoSnapshot(uri, load);
}
@end
