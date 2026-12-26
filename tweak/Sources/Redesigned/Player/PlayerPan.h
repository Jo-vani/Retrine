#pragma once
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#include <string.h>

// The NPV list pan feeds scrollPanAction: (handleCollapsePan: on regular), but the overlay
// also has a standalone dismiss/collapse pan. Present/expand belongs to the same delegate.
static inline BOOL SGRPlayerAncestorPan(UIView *view, UIGestureRecognizer *other) {
    if (![other isKindOfClass:UIPanGestureRecognizer.class] || !other.view ||
        ![view.superview isDescendantOfView:other.view]) return NO;
    UIScrollView *list = (UIScrollView *)other.view;
    if ([list isKindOfClass:UICollectionView.class] && other == list.panGestureRecognizer &&
        [list.accessibilityIdentifier isEqualToString:@"scrolling_npv_collection_view_accessibility_identifier"]) return YES;

    id coordinator = other.delegate;
    Class cls = object_getClass(coordinator);
    if (!cls) return NO;
    const char *slot;
    if (cls == objc_getClass("_TtC19MainUI_TabBarUIImpl25CompactGestureCoordinator") ||
        cls == objc_getClass("_TtC19MainUI_TabBarUIImpl28DuoDismissGestureCoordinator"))
        slot = "$__lazy_storage_$_dismissPanGesture";
    else if (cls == objc_getClass("_TtC19MainUI_TabBarUIImpl18GestureCoordinator"))
        slot = "$__lazy_storage_$_collapsePanGesture";
    else return NO;
    Ivar pan = class_getInstanceVariable(cls, slot);
    const char *type = pan ? ivar_getTypeEncoding(pan) : NULL;
    if (!type) return NO;
    if (*type == '@') return object_getIvar(coordinator, pan) == other;
    if (*type) return NO;

    // Swift's untyped slot can be compared by identity, not retained as an Objective-C object.
    const void *value;
    ptrdiff_t offset = ivar_getOffset(pan);
    size_t size = class_getInstanceSize(cls);
    if (offset < 0 || size < sizeof(value) || (size_t)offset > size - sizeof(value)) return NO;
    memcpy(&value, (const uint8_t *)(__bridge const void *)coordinator + offset, sizeof(value));
    return value == (__bridge const void *)other;
}
