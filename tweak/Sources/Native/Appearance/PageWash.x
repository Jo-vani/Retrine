// Only page-level lists receive the wash. Collection views inside shelves,
// artwork and the native Home gradient keep their own backgrounds.
#import "Core/SGCore.h"
#import "Core/SGPageWash.h"
#import "Native/Home/Home.h"

%group SGNativeHomeWash
%hook _TtC16Home_EvoPageImpl33EvoLoadableResourceViewController
- (void)viewDidLayoutSubviews {
    %orig;
    for (UIView *view in ((UIViewController *)self).viewIfLoaded.subviews) {
        if (![view isKindOfClass:UICollectionView.class]) continue;
        SGApplyPageWash((UIScrollView *)view, nil);
        break;
    }
}
%end
%end

static void washLibrary(UIView *page) {
    static char listKey;
    UIView *list = SGFindRemembered(page, &listKey, ^BOOL(UIView *view) {
        return [view isKindOfClass:UICollectionView.class] &&
               [view.accessibilityIdentifier isEqualToString:@"YourLibraryContent.collectionView"];
    });
    if (list) SGApplyPageWash((UIScrollView *)list, nil);
}

%hook _TtC28YourLibrary_YourLibraryXImpl15YourLibraryView
- (void)layoutSubviews {
    %orig;
    washLibrary((UIView *)self);
}
%end

%hook _TtC22YourLibrary_FolderImpl10FolderView
- (void)layoutSubviews {
    %orig;
    washLibrary((UIView *)self);
}
%end

%hook _TtC21Browse_BrowsePageImpl24BrowsePageViewController
- (void)viewDidLayoutSubviews {
    %orig;
    for (UIView *view in ((UIViewController *)self).viewIfLoaded.subviews) {
        if ([view isKindOfClass:UICollectionView.class] &&
            [view.accessibilityIdentifier isEqualToString:@"BrowsePage.ContentScrollView"]) {
            SGApplyPageWash((UIScrollView *)view, nil);
            break;
        }
    }
}
%end

%ctor {
    if (!SGNativeUI()) return;
    if (!SGHidden(SGKeyHomeGradient)) { %init(SGNativeHomeWash); }
    %init;
}
