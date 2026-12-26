#import "SGAppBackground.h"
#import "SGAppBackgroundStore.h"
#import "SGAppBackgroundView.h"
#import "Shared/Player/SGPlayingArtwork.h"
#import "Core/SGCore.h"
#import "Core/SGTopController.h"

static char drawerBackgroundKey;

CGColorRef (*SGBackgroundPaint)(CALayer *, CGColorRef);
static NSMapTable<UIView *, SGAppBackgroundView *> *hosts;
static NSMapTable<UIView *, id> *fills;
static NSHashTable<UIView *> *decorations;
static NSMapTable<UIView *, NSNumber *> *returning;
static BOOL updating;

@interface SGBackgroundSizing : NSObject
@end
static SGBackgroundSizing *sizing;
static NSHashTable<CALayer *> *awaitingSize;

static void stopSizing(CALayer *layer) {
    if (![awaitingSize containsObject:layer]) return;
    [awaitingSize removeObject:layer];
    [layer removeObserver:sizing forKeyPath:@"bounds"];
}

CGColorRef SGBackgroundUnderlyingFill(UIView *view) {
    return view.layer.backgroundColor ?: (__bridge CGColorRef)[fills objectForKey:view];
}

@protocol SGPageField <NSObject>
@property (nonatomic, readonly) UIView *accentPage;
@end

static BOOL decoration(UIView *view) {
    return [view isKindOfClass:objc_lookUpClass("SGHomeGradientView")] ||
        [view isKindOfClass:objc_lookUpClass("SGRHomeTintView")] ||
        [view isKindOfClass:objc_lookUpClass("SGRPageAmbient")] ||
        ([view isKindOfClass:objc_lookUpClass("SGRArtworkField")] && [(id<SGPageField>)view accentPage]);
}

static BOOL pageVeil(UIView *view) {
    return [view isKindOfClass:objc_lookUpClass("SGRFieldVeil")];
}

static BOOL libraryCard(NSString *identifier) {
    return [identifier isEqual:@"Components.UI.CardLibrary"] ||
        [identifier isEqual:@"Components.UI.AddArtistCardLibrary"] ||
        [identifier isEqual:@"Components.UI.AddPodcastCardLibrary"] ||
        [identifier isEqual:@"Components.UI.AddEventCardLibrary"] ||
        [identifier isEqual:@"Components.UI.ImportMusicCardLibrary"];
}

static BOOL excluded(UIView *view) {
    if (SGIsGlassSurface(view) || [view isKindOfClass:UIImageView.class] ||
        [view isKindOfClass:UILabel.class] || [view isKindOfClass:UITextView.class] ||
        [view isKindOfClass:objc_lookUpClass("SGRPlayerBackground")] ||
        [view isKindOfClass:objc_lookUpClass("SGRKaraokeView")] ||
        [view isKindOfClass:objc_lookUpClass("SGRSurfacePlate")] ||
        [view isKindOfClass:objc_lookUpClass("SGRSearchCardPlate")] ||
        [view isKindOfClass:SGAppBackgroundView.class] || [view isKindOfClass:UINavigationBar.class] ||
        [view isKindOfClass:UITabBar.class] || [view isKindOfClass:UISearchBar.class]) return YES;
    NSString *identifier = view.accessibilityIdentifier;
    if (([view isKindOfClass:UIControl.class] && !libraryCard(identifier)) ||
        [identifier isEqual:@"Components.UI.CardLibrary.Artwork"] || [identifier isEqual:@"Artwork.Row.Library"]) return YES;
    if ([identifier isEqual:@"sheet-view"] || [identifier isEqual:@"SPTNowPlayingBar"] ||
        [identifier isEqual:@"SearchToolBar.Header"] || [identifier hasPrefix:@"NPV"]) return YES;
    UIResponder *owner = view.nextResponder;
    if (![owner isKindOfClass:UIViewController.class]) return NO;
    if ([owner isKindOfClass:objc_lookUpClass("SGPage")] || [owner isKindOfClass:UIAlertController.class] ||
        [owner isKindOfClass:objc_lookUpClass("_TtC18Search_FeatureImpl20HeaderViewController")]) return YES;
    Class cls = owner.class;
    if (SGDrawerContentController(cls)) return NO;
    if (SGClassNamed(cls, @"NowPlaying") || SGClassNamed(cls, @"NPV") || SGClassNamed(cls, @"Lyrics") ||
        SGClassNamed(cls, @"Settings") || SGClassNamed(cls, @"Sheet") || SGClassNamed(cls, @"Menu")) return YES;
    return [(UIViewController *)owner presentingViewController] != nil;
}

static BOOL searchSwitcher(UIView *view) {
    return [view.accessibilityIdentifier isEqual:@"SearchViewSwitcherViewController"];
}

static BOOL searchContent(UIView *view) {
    for (UIView *v = view; v; v = v.superview) {
        if ([v isKindOfClass:UICollectionReusableView.class] || [v isKindOfClass:UITableViewCell.class]) return NO;
        if (searchSwitcher(v)) return YES;
    }
    return NO;
}

static BOOL candidate(UIView *view, CGColorRef color) {
    if (!color || view.layer.cornerRadius > 0) return NO;
    if (objc_getAssociatedObject((__bridge id)color, SGBackgroundCanvasKey())) return YES;
    if (!SGIsBaseSurface(color)) return NO;
    UIResponder *owner = view.nextResponder;
    if ([owner isKindOfClass:UIViewController.class] && SGAlbumPageHost(((UIViewController *)owner).parentViewController)) return YES;
    NSString *identifier = view.accessibilityIdentifier;
    return [view isMemberOfClass:UIView.class] || [view isKindOfClass:UIScrollView.class] ||
        [view isKindOfClass:UICollectionReusableView.class] || [view isKindOfClass:UITableViewCell.class] ||
        SGBrowsingPage(view) || SGClassNamed(view.class, @"CellContentView") ||
        [view isKindOfClass:objc_lookUpClass("_TtC21YourLibrary_CommonKit22YourLibraryContentView")] ||
        [view isKindOfClass:objc_lookUpClass("_TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer")] ||
        libraryCard(identifier) || [identifier hasSuffix:@".Row.Library"] ||
        SGClassNamed(view.class, @"ListRow") || SGClassNamed(view.class, @"Shelf") ||
        [identifier hasPrefix:@"Components.UI.RetrievalRowElementUI"] || [identifier isEqual:@"Encore.ListRow"] ||
        searchContent(view);
}

static BOOL participating(UIView *view) {
    if (!view) return NO;
    // Siblings arriving before their parent can share its path only until the parent's own callback.
    NSNumber *checked = updating ? [returning objectForKey:view] : nil;
    if (checked.boolValue) return YES;
    // Before a page's first attachment, there is no host. Don't ask every ancestor
    // for its accessibility metadata for each surface painted during construction.
    if (![hosts objectForKey:view] && !participating(view.superview)) return NO;
    if (excluded(view) || decoration(view)) return NO;
    if (checked) [returning setObject:@YES forKey:view];
    return YES;
}

// Auto Layout can attach a painted list or wrapper before it has a height. A hairline
// can start the same way, so wait for real bounds rather than stripping both.
static BOOL readyToClear(UIView *view) {
    if (!SGKeepsColor(view)) return YES;
    if (!view.bounds.size.height && ![awaitingSize containsObject:view.layer]) {
        [awaitingSize addObject:view.layer];
        [view.layer addObserver:sizing forKeyPath:@"bounds" options:0 context:NULL];
    }
    return NO;
}

static void saveFill(UIView *view, CGColorRef color) {
    if (color) [fills setObject:(__bridge id)color forKey:view];
    else [fills removeObjectForKey:view];
    objc_setAssociatedObject(view, &fills, (__bridge id)color, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static CGColorRef repaint(CALayer *layer, CGColorRef color) {
    if (updating) return color;
    UIView *view = (id)layer.delegate;
    if (![view isKindOfClass:UIView.class] || view.layer != layer) return color;
    if (candidate(view, color) && participating(view) && readyToClear(view)) {
        saveFill(view, color);
        return NULL;
    }
    if ([fills objectForKey:view]) saveFill(view, NULL);
    return color;
}

static void bind(UIView *view) {
    if (decoration(view)) {
        if (!view.hidden) {
            [decorations addObject:view];
            view.hidden = YES;
        }
    } else {
        CGColorRef color = view.layer.backgroundColor;
        if (candidate(view, color) && readyToClear(view)) {
            saveFill(view, color);
            view.layer.backgroundColor = NULL;
        }
    }
}

@implementation SGBackgroundSizing
- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(CALayer *)layer change:(NSDictionary *)change context:(void *)context {
    if (!layer.bounds.size.height) return;
    stopSizing(layer);
    UIView *view = (id)layer.delegate;
    if (![view isKindOfClass:UIView.class] || view.layer != layer || !view.window || !participating(view)) return;
    BOOL outer = updating;
    updating = YES;
    bind(view);
    updating = outer;
}
@end

static void restore(UIView *view) {
    stopSizing(view.layer);
    id fill = [fills objectForKey:view];
    if (fill) {
        saveFill(view, NULL);
        if (!view.layer.backgroundColor) view.layer.backgroundColor = (__bridge CGColorRef)fill;
    }
    if ([decorations containsObject:view]) {
        [decorations removeObject:view];
        view.hidden = NO;
    }
    SGAppBackgroundView *host = [hosts objectForKey:view];
    if (host) {
        [hosts removeObjectForKey:view];
        if ([view isKindOfClass:UICollectionView.class]) {
            UICollectionView *list = (id)view;
            if (list.backgroundView == host) list.backgroundView = objc_getAssociatedObject(host, &drawerBackgroundKey);
        }
        [host removeFromSuperview];
        [NSNotificationCenter.defaultCenter postNotificationName:SGBackgroundHostDidChange object:view];
    }
}

SGAppBackgroundView *SGBackgroundForRoot(UIView *root) {
    return [hosts objectForKey:root];
}

void SGBackgroundRefreshRoot(UIView *root) {
    UIView *page = pageVeil(root) ? root.superview : root;
    [[hosts objectForKey:root] refresh:objc_getAssociatedObject(page, SGBackgroundCanvasKey()) ?: SGPageColors];
}

static BOOL isPageRoot(UIView *view) {
    NSString *page = SGBrowsingPage(view);
    return page && (![view isKindOfClass:UIScrollView.class] ||
                    ([page isEqual:@"drawer"] && [view isKindOfClass:UICollectionView.class]));
}

static void scan(UIView *view, BOOL inside) {
    if (excluded(view)) return;
    // The artwork hold covers the page with a separate opaque layer until its first reveal.
    BOOL veil = inside && pageVeil(view);
    if (veil || (!inside && isPageRoot(view))) {
        inside = YES;
        if (![hosts objectForKey:view]) {
            SGAppBackgroundView *back = [[SGAppBackgroundView alloc] initWithFrame:view.bounds];
            [hosts setObject:back forKey:view];
            if (veil) [view addSubview:back];
            else if ([view isKindOfClass:UICollectionView.class]) {
                UICollectionView *list = (id)view;
                objc_setAssociatedObject(back, &drawerBackgroundKey, list.backgroundView, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                list.backgroundView = back;
            }
            else [view insertSubview:back atIndex:0];
            SGBackgroundRefreshRoot(view);
            [NSNotificationCenter.defaultCenter postNotificationName:SGBackgroundHostDidChange object:view];
        }
    }
    if (inside) bind(view);
    if (decoration(view)) return;
    for (UIView *child in view.subviews) scan(child, inside);
}

static BOOL canHost(UIView *view) {
    BOOL drawer = [SGBrowsingPage(view) isEqual:@"drawer"];
    for (UIView *v = view.superview; v; v = v.superview) {
        if (drawer) {
            if ([SGBrowsingPage(v) isEqual:@"drawer"] && isPageRoot(v)) return NO;
        } else if (excluded(v) || SGBrowsingPage(v)) return NO;
    }
    return YES;
}

static void moved(UIView *view) {
    if (updating || !NSThread.isMainThread || [view isKindOfClass:UILabel.class] || [view isKindOfClass:UIImageView.class]) return;
    updating = YES;
    if (!view.window) {
        if (SGNativeUI()) restore(view);
        else {
            stopSizing(view.layer);
            [returning setObject:@NO forKey:view];
        }
    } else {
        BOOL returningPage = [returning objectForKey:view] != nil;
        [returning removeObjectForKey:view];
        BOOL hosted = [hosts objectForKey:view] != nil;
        BOOL allowed = !excluded(view);
        BOOL page = allowed && isPageRoot(view);
        BOOL root = page && canHost(view);
        BOOL veil = allowed && pageVeil(view) && participating(view.superview);
        if (hosted && !root && !veil) {
            // Children may already have seen the old host before it moved into an excluded subtree.
            SGForEachView(view, ^(UIView *child) { restore(child); });
        }
        // A switcher child arrives with its list already painted, without a fresh UIView callback for every descendant.
        if (root || veil) {
            if (hosted) bind(view);
            else scan(view, veil);
        } else if (allowed && (searchSwitcher(view.superview) || (page && (!returningPage || hosted))) && participating(view.superview)) scan(view, YES);
        else if (allowed && (decoration(view) || candidate(view, SGBackgroundUnderlyingFill(view))) && participating(view.superview)) {
            if ([fills objectForKey:view] && SGKeepsColor(view)) restore(view);
            bind(view);
        } else if ([fills objectForKey:view] || [decorations containsObject:view]) restore(view);
    }
    updating = NO;
}

%group SGBackgroundAttachments
%hook UIView
- (void)didMoveToWindow {
    %orig;
    if (SGBackgroundPaint) moved(self);
}
%end
%end

static void stop(void) {
    SGBackgroundPaint = NULL;
    [returning removeAllObjects];
    for (CALayer *layer in awaitingSize.allObjects) stopSizing(layer);
    for (UIView *view in fills.keyEnumerator.allObjects) restore(view);
    for (UIView *view in decorations.allObjects) restore(view);
    for (UIView *root in hosts.keyEnumerator.allObjects) restore(root);
}

static void refreshAll(void) {
    for (UIView *root in hosts) SGBackgroundRefreshRoot(root);
}

static void reconcile(void) {
    SGBackgroundMode mode = SGBackgroundEffectiveMode();
    if (SGNativeUI()) SGEnablePlayingArtwork(mode == SGBackgroundArtwork);
    if (mode == SGBackgroundDefault) {
        if (SGBackgroundPaint) stop();
        return;
    }
    if (SGBackgroundPaint) { refreshAll(); return; }
    if (!hosts) {
        hosts = [NSMapTable weakToWeakObjectsMapTable];
        fills = [NSMapTable weakToWeakObjectsMapTable];
        decorations = [NSHashTable weakObjectsHashTable];
        returning = [NSMapTable weakToStrongObjectsMapTable];
        awaitingSize = [NSHashTable weakObjectsHashTable];
        sizing = [SGBackgroundSizing new];
        %init(SGBackgroundAttachments);
    }
    updating = YES;
    SGBackgroundPaint = repaint;
    UIWindow *window = SGAppWindow();
    if (window) scan(window, NO);
    updating = NO;
}

%ctor {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        [center addObserverForName:NSUserDefaultsDidChangeNotification object:NSUserDefaults.standardUserDefaults
            queue:nil usingBlock:^(NSNotification *note) {
                if (NSThread.isMainThread) SGBackgroundReload();
                else dispatch_async(dispatch_get_main_queue(), ^{ SGBackgroundReload(); });
            }];
        [center addObserverForName:SGBackgroundThemeWillChange object:nil queue:nil usingBlock:^(NSNotification *note) {
            if (SGBackgroundPaint) stop();
        }];
        for (NSString *name in @[SGAppBackgroundChanged, SGPageThemeDidChange])
            [center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) { reconcile(); }];
        [center addObserverForName:SGCurrentArtworkDidChange object:nil queue:nil usingBlock:^(NSNotification *note) {
            if (SGBackgroundEffectiveMode() == SGBackgroundArtwork) refreshAll();
        }];
        [center addObserverForName:UIAccessibilityDarkerSystemColorsStatusDidChangeNotification object:nil
            queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) { refreshAll(); }];
        SGBackgroundReload();
        if (!SGBackgroundPaint && SGBackgroundEffectiveMode() == SGBackgroundScene) reconcile();
    });
}
