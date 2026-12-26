#pragma once
#import <UIKit/UIKit.h>

static inline BOOL SGRRegularPhoneCanvas(UITraitCollection *traits) {
    return traits.userInterfaceIdiom == UIUserInterfaceIdiomPhone &&
        traits.horizontalSizeClass == UIUserInterfaceSizeClassRegular &&
        traits.verticalSizeClass == UIUserInterfaceSizeClassRegular;
}

static inline BOOL SGRRegularCanvas(UITraitCollection *traits) {
    return SGRRegularPhoneCanvas(traits) || (traits.userInterfaceIdiom == UIUserInterfaceIdiomPad &&
        traits.horizontalSizeClass == UIUserInterfaceSizeClassRegular);
}

static inline CGRect SGRFitHorizontalSafeArea(UIView *view, CGRect frame) {
    UIEdgeInsets edges = view.safeAreaInsets;
    CGFloat left = MAX(CGRectGetMinX(frame), CGRectGetMinX(view.bounds) + edges.left);
    CGFloat right = MIN(CGRectGetMaxX(frame), CGRectGetMaxX(view.bounds) - edges.right);
    return CGRectMake(left, frame.origin.y, MAX(0, right - left), frame.size.height);
}
