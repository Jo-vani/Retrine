// Library redesign: the header of Your Library and of a folder inside it, the way Home and Search have theirs
// (Redesigned/Home/HomeHeader.x, Redesigned/Search/SearchPage.x). A large title at the leading edge, the avatar
// that opens the side drawer at the trailing edge. Neither the soft scroll edge nor the translucent scrim
// hides the sort row through gaps between the chips, so the root backs them with the page surface.
//
// The filter chips under the row stay Spotify's. They were taken out when the redesign was first
// built and the header closed up by the 49pt they left, and sorting a library turned out to be something the
// page cannot do without (issue #20). Spotify already draws them on the system's own glass
// (Reprise_LiquidGlassKit.LiquidGlass.ChipGlassView, trees/clean/library/03.txt:1210), so they belong here as
// they are. The list keeps Spotify's inset unless a late header pass leaves it short of the chips.
//
// Unless Compact library is on (Library.h). Then the root header has a menu button before its trailing controls
// (LibraryMenu.m), and while that menu can stand in for them the chips go and the header closes up by the band
// they leave: the header is shrunk to the bottom of its control row, which hangs off the safe area and so answers
// the same on every pass, and the list's top inset is lowered by the band, taken once from the live frames and
// then held against Spotify setting it again. Both the folded and full insets move by the safe-area delta,
// whether Spotify sets the full height, the already-folded height, or nothing. When the menu can no
// longer stand in -- a filter on with no clear chip, a control it fired gone -- the chips, the header's height and
// the inset come back. A
// filter can change in the chips or the list alone, on passes of their own that reach neither the header nor the
// page, so a change there, and the menu opening, have the page look again at once. A folder keeps its chips and
// its own controls either way.
//
// The row reads from its leading edge, so in a right-to-left language the title is at the right, the avatar at the
// left, and the menu button on the title's side of the controls.
//
// Tree (trees/clean/library/03.txt:1159-1247): YourLibraryView holds YourLibraryContentView, the size of the
// page, and after it -- so over it -- YourLibraryHeaderView 402x159.33: LiquidGlass.GradientView (the scrim), a
// 402x48 row at {0, 62} holding an AutoLayoutStackView {8, 0} 390x48 of
// ListeningActivity_ElementsKit.AdaptiveFaceContainer (the avatar, id=Components.UI.SideDrawerButton),
// id=YourLibraryHeader.title ("Your Library", 21pt), a spacer, a hidden id=YourLibraryHeader.recents,
// id=YourLibraryHeader.search and id=YourLibraryHeader.plus. In 9.2.2 an optional 40pt
// YourLibraryHeader.downloadCenter stands between Recents and Search; left in its native
// position it sits under the moved Search. Under the row is
// YourLibraryHeaderContentFiltersView {0, 110} 402x49.33, the chips. Recents is hidden on the account the tree
// is of; the header's model shows it where it says isRecentsAvailable, a clock between the spacer and Search
// (issue #21), and it goes to the trailing edge with the others. A folder (trees/continuous/1.txt:325-344)
// is the same header under YourLibrary_FolderImpl, with id=YourLibraryFolderHeader.back at the leading edge,
// its title, then contextMenu, plus and play or pause, and the chips at {0, 118}. Spotify 9.2.0 puts the root
// header, the same inside, in a plain UIStackView {0, 0} 402x157 that stands where the header stood
// (design/spotify-920/920-library-tree.txt:488-489). There Auto Layout gives the header its height: the row hangs
// off the safe area, the chips under it, and the chips' bottom is the header's (filters.bottom == header.bottom),
// with the stack pinned only at its top and sides so that it follows the header. A frame set on that header is
// undone on the next pass, so Compact library sizes it through that chain instead (pinToRow).
//
// The header neither moves nor shrinks as the list scrolls -- 03.txt, 05.txt and 06.txt hold it at
// {0, 0} 402x159.33 at three scroll positions -- so there is nothing here to follow: the row is laid out once a
// pass and stays where it is put.
//
// Each control moves by a transform rather than by a frame. Spotify's stack lays them out from constraints of
// its own on every pass, and Auto Layout sets a view's center and bounds and leaves its transform alone, so the
// move outlives the pass that made it (Search moves the Browse cells the same way). Nothing leaves the stack:
// an arranged view of Spotify's that hides traps its stack in updateConstraints (Kit/SGRRestyle.h), so what
// goes is alpha, touches and accessibility, and the title Spotify draws goes that way while ours is a subview
// of the header the stack does not arrange.
//
// A move is worked out from where the stack put the control, so it holds only until the stack puts it somewhere
// else, and the stack does that on passes of its own that reach neither the header nor the page: the header's
// model arriving after the page first laid out shows or hides a button, the title gets its text, the avatar
// its size. A button just shown stands where it stood hidden, at the row's leading edge (Recents in 03.txt),
// until the stack's next pass places it. Moves worked out on the page's pass alone were then off by however
// far each control went since -- over the title, off the screen -- until the page laid out again on the way
// back from a playlist (issue #21). So the row the controls stand in is watched too, and every pass of its own
// places them again. A header pass can move the whole row without laying the row or page out: the controls
// travel with it, but the frame-placed title and optional menu need placing on the header's pass.

#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Kit/SGRFocus.h"
#import "Redesigned/Kit/SGRHeaderLayout.h"
#import "Redesigned/Theme/AppLook.h"
#import "Redesigned/ContextMenu/ContextMenu.h"
#import "Library.h"
#import "Redesigned/Home/SGRPageAmbient.h"
#import "Core/SGPageWash.h"
#import "Redesigned/Kit/SGRPass.h"
#import "Redesigned/Theme/SGRTheme.h"
#import "Shared/AppBackground/SGAppBackgroundView.h"

// The trailing controls side by side on one glass capsule, as iOS 26 groups a bar's buttons and as Home's pill holds
// its own: as tall as Home's pill, reaching this far past the first and last control (the 48pt buttons hold their
// glyphs well inside).
static const CGFloat kGroupHeight = 44, kGroupPad = -2;
static CGFloat rowInset(void) { return SGRSideMargin + kGroupPad; }
static char kTitleKey, kRowWatchedKey, kListKey, kInsetKey, kHeightKey, kFoldedKey, kFoldPendingKey, kHoldKey, kChainKey;
static char kSlotKey, kHeaderTitleKey, kGroupKey;
static char kBackKey, kFolderTitleKey, kFolderGroupKey;

UIView *SGRLibraryRootHeaderIn(UIView *page) {
    Class cls = NSClassFromString(@"_TtC28YourLibrary_YourLibraryXImpl21YourLibraryHeaderView");
    UIView *header = SGRChildOfClass(page, cls);
    if (header) return header;
    for (UIView *sub in page.subviews) {
        if (![sub isMemberOfClass:UIStackView.class]) continue;
        header = SGRChildOfClass(sub, cls);
        if (header) return header;
    }
    return nil;
}

void SGRLibraryClearScrim(UIView *header) {
    SGRVanish(SGRChildOfClass(header, NSClassFromString(@"_TtCO22Reprise_LiquidGlassKit11LiquidGlass12GradientView")));
}

UIScrollView *SGRLibraryListIn(UIView *page) {
    UIView *found = SGRFindByIdentifier(page, SGRLibraryListIdentifier, &kListKey);
    return [found isKindOfClass:UIScrollView.class] ? (UIScrollView *)found : nil;
}

#pragma mark - the controls

static BOOL rightToLeft(UIView *header) {
    return header.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
}

// Auto Layout owns center in the parent's coordinates. Convert the target back to that
// space too: a flipped or scaled row does not translate one point per header point.
static void moveTo(UIView *control, UIView *header, CGFloat midX) {
    UIView *parent = control.superview;
    CGPoint center = [parent convertPoint:control.center toView:header];
    CGPoint target = [parent convertPoint:CGPointMake(midX, center.y) fromView:header];
    CGAffineTransform move = control.transform;
    move.tx = target.x - control.center.x;
    if (!CGAffineTransformEqualToTransform(control.transform, move)) control.transform = move;
}

static CGFloat placeTrailing(UIView *header, CGRect safe, NSArray<UIView *> *controls) {
    CGFloat end = safe.size.width - rowInset();
    for (UIView *control in controls.reverseObjectEnumerator) {
        CGFloat width = [control convertRect:control.bounds toView:header].size.width;
        end -= width;
        moveTo(control, header, SGRHeaderX(safe, rightToLeft(header), end, width) + width / 2);
    }
    return end;
}

// `place` again after every pass of the row the controls stand in (see the top of the file), for as long as it
// is in the header. The row is the stack's container, a plain UIView the Kit can watch; what `place` does not
// touch -- the header's height, the list under it -- stays the page's pass's.
static void watchRow(UIView *row, UIView *header, NSArray<UIView *> *(*place)(UIView *header)) {
    if (!row || objc_getAssociatedObject(row, &kRowWatchedKey)) return;
    objc_setAssociatedObject(row, &kRowWatchedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIView *weakHeader = header;
    SGRObserveLayout(row, ^(UIView *view) {
        UIView *owner = weakHeader;
        if (!owner || ![view isDescendantOfView:owner]) return;
        // Once, the first time the row's pass finds a control away from where the page's pass left it.
        static BOOL logged;
        NSMutableArray<NSNumber *> *before = logged ? nil : [NSMutableArray array];
        for (UIView *sub in before ? view.subviews : @[]) [before addObject:@(sub.transform.tx)];
        NSArray<UIView *> *placed = place(owner);
        if (!before || !owner.window) return;
        for (NSUInteger i = 0; i < before.count && i < view.subviews.count; i++) {
            if (fabs(view.subviews[i].transform.tx - before[i].doubleValue) < 0.5) continue;
            logged = YES;
            SGLog(@"redesign library: the header's row laid out on its own after the page, its %lu controls placed again",
                  (unsigned long)placed.count);
            break;
        }
    });
}

// Unhiding a button, finishing its fade or sizing it need not lay out its parent.
// Watch even the controls that do not yet have a slot. Our own moves only write transform.
@interface SGRLibrarySlot : NSObject
@property (nonatomic, weak) UIView *control;
@property (nonatomic, strong) CALayer *observedLayer;
@end

static NSArray<NSString *> *slotSignals(void) {
    return @[@"bounds", @"position", @"hidden", @"opacity"];
}

@implementation SGRLibrarySlot
- (void)dealloc {
    for (NSString *key in slotSignals()) [_observedLayer removeObserver:self forKeyPath:key];
}
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (![change[NSKeyValueChangeOldKey] isEqual:change[NSKeyValueChangeNewKey]]) [self.control.superview setNeedsLayout];
}
@end

static UIView *slotIn(UIView *header, NSString *identifier, NSArray<UIView *> *(*place)(UIView *)) {
    return SGFirstView(header, ^BOOL(UIView *view) {
        if (identifier ? ![view.accessibilityIdentifier isEqual:identifier] : !SGRIsAvatar(view)) return NO;
        watchRow(view.superview, header, place);
        if (!objc_getAssociatedObject(view, &kSlotKey)) {
            SGRLibrarySlot *slot = [SGRLibrarySlot new];
            slot.control = view;
            slot.observedLayer = view.layer;
            objc_setAssociatedObject(view, &kSlotKey, slot, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            for (NSString *key in slotSignals())
                [slot.observedLayer addObserver:slot forKeyPath:key options:NSKeyValueObservingOptionOld | NSKeyValueObservingOptionNew context:NULL];
        }
        return SGRGlassGroupPeerHasSlot(view) && SGShownUnder(view, header);
    });
}

static NSMutableArray<UIView *> *controlsIn(UIView *header, NSArray<NSString *> *identifiers, NSArray<UIView *> *(*place)(UIView *)) {
    NSMutableArray<UIView *> *found = [NSMutableArray array];
    for (NSString *identifier in identifiers) {
        UIView *control = slotIn(header, identifier, place);
        if (control) [found addObject:control];
    }
    return found;
}

static UIView *namedControl(NSArray<UIView *> *controls, NSString *identifier) {
    for (UIView *control in controls) if ([control.accessibilityIdentifier isEqual:identifier]) return control;
    return nil;
}

#pragma mark - the title

static NSString *textIn(UIView *label) {
    __block NSString *text = nil;
    SGFirstView(label, ^BOOL(UIView *view) {
        if ([view isKindOfClass:UILabel.class] && ((UILabel *)view).text.length) text = ((UILabel *)view).text;
        return text != nil;
    });
    return text;
}

// The title Spotify's own says, so it follows the app's language, in the Music app's size on the row's middle,
// from `leading` to `trailing`, both measured from the header's leading edge.
static void layoutTitle(UIView *header, CGRect safe, UIView *spotifyTitle, CGFloat leading, CGFloat trailing, CGFloat middle) {
    UILabel *title = SGRLargeTitleIn(header, &kTitleKey);
    NSString *text = textIn(spotifyTitle);
    if (text.length && ![title.text isEqualToString:text]) {
        title.text = text;
        title.accessibilityLabel = text;
    }
    UIFont *font = SGCategoryCappedFont(SGRFocus() ? UIFontTextStyleTitle2 : UIFontTextStyleLargeTitle, UIFontWeightBold, UIContentSizeCategoryLarge);
    if (![title.font isEqual:font]) title.font = font;

    CGFloat height = ceil(font.lineHeight);
    CGFloat width = MAX(0, trailing - SGRGrid - leading);
    CGRect frame = CGRectMake(SGRHeaderX(safe, rightToLeft(header), leading, width), round(middle - height / 2), width, height);
    if (!CGRectEqualToRect(title.frame, frame)) title.frame = frame;
}

#pragma mark - the two headers

// The row pinned below the safe area, not the shorter buttons centered inside it.
static UIView *controlRow(UIView *header, NSArray<UIView *> *controls) {
    UIView *row = controls.firstObject;
    while (row && row.superview != header) row = row.superview;
    return row;
}

// The root header's controls at its trailing edge, the avatar last, and the title before them. Answers what it
// placed in the order it reads, nothing while the header has no control laid out.
static NSArray<UIView *> *placeRoot(UIView *header) {
    UIView *spotifyTitle = SGRFindByIdentifier(header, @"YourLibraryHeader.title", &kHeaderTitleKey);
    SGRVanish(spotifyTitle);
    NSMutableArray<UIView *> *trailing = controlsIn(header, @[
        @"YourLibraryHeader.recents", @"YourLibraryHeader.downloadCenter", @"YourLibraryHeader.search", @"YourLibraryHeader.plus",
    ], placeRoot);
    UIView *face = slotIn(header, nil, placeRoot);
    if (face) [trailing addObject:face];
    if (!trailing.count) return trailing;

    CGRect safe = SGRHeaderBounds(header);
    CGFloat leading = placeTrailing(header, safe, trailing);
    // One capsule behind them, while they share the row Spotify arranges them in. The + opens Spotify's Create actions
    // as the system menu (ContextMenu.h), which takes the capsule and the other controls away while it is up.
    UIView *host = trailing.firstObject.superview;
    BOOL shared = trailing.count > 1;
    for (UIView *control in trailing) shared = shared && control.superview == host;
    SGRGlassGroupPill(host, shared ? trailing : @[], &kGroupKey, kGroupHeight, kGroupPad);
    UIView *plus = namedControl(trailing, @"YourLibraryHeader.plus");
    SGRSystemMenuWatchCreate(plus);
    if (SGBelowiOS26()) SGRWatchLegacyLibraryCreateDropdown(plus);
    CGRect row = controlRow(header, trailing).frame;
    if (SGRLibraryCompact() && header.superview) {
        UIButton *menu = SGRLibraryMenuButton(header);
        CGFloat side = row.size.height;
        CGRect frame = CGRectMake(SGRHeaderX(safe, rightToLeft(header), leading - side, side), CGRectGetMinY(row), side, side);
        if (!CGRectEqualToRect(menu.frame, frame)) menu.frame = frame;
        leading -= side;
    }
    layoutTitle(header, safe, spotifyTitle, SGRSideMargin, leading, CGRectGetMidY(row));
    SGRLookDressHeader(header);
    return trailing;
}

// The folder's back button keeps Spotify's position unless it would cross the safe leading margin.
static NSArray<UIView *> *placeFolder(UIView *header) {
    UIView *spotifyTitle = SGRFindByIdentifier(header, @"YourLibraryFolderHeader.title", &kFolderTitleKey);
    SGRVanish(spotifyTitle);
    UIView *back = SGRFindByIdentifier(header, @"YourLibraryFolderHeader.back", &kBackKey);
    NSMutableArray<UIView *> *placed = controlsIn(header, @[
        @"YourLibraryFolderHeader.contextMenu", @"YourLibraryFolderHeader.plus",
        @"YourLibraryFolderHeader.play", @"YourLibraryFolderHeader.pause",
    ], placeFolder);
    if (!placed.count && !back) return placed;

    CGRect safe = SGRHeaderBounds(header);
    CGFloat trailingEdge = placeTrailing(header, safe, placed);
    // ⋯ and + beside each other on one capsule, as on the root header; Play stays Spotify's.
    UIView *more = namedControl(placed, @"YourLibraryFolderHeader.contextMenu");
    UIView *plus = namedControl(placed, @"YourLibraryFolderHeader.plus");
    BOOL paired = more && plus && more.superview == plus.superview;
    SGRGlassGroupPill(more.superview ?: plus.superview, paired ? @[more, plus] : @[], &kFolderGroupKey, kGroupHeight, kGroupPad);
    BOOL rtl = rightToLeft(header);
    if (back) {
        watchRow(back.superview, header, placeFolder);
        CGFloat width = [back convertRect:back.bounds toView:header].size.width;
        CGFloat natural = [back.superview convertPoint:back.center toView:header].x;
        CGFloat edge = SGRHeaderX(safe, rtl, rowInset(), width) + width / 2;
        CGFloat midX = rtl ? MIN(natural, edge) : MAX(natural, edge);
        if (back.superview.effectiveUserInterfaceLayoutDirection != header.effectiveUserInterfaceLayoutDirection) midX = edge;
        moveTo(back, header, midX);
        [placed insertObject:back atIndex:0];
    }
    CGRect rowFrame = SGFrameIn(placed.firstObject, header);
    CGFloat leading = back ? (rtl ? CGRectGetMaxX(safe) - CGRectGetMinX(rowFrame) : CGRectGetMaxX(rowFrame) - CGRectGetMinX(safe)) + SGRGrid : SGRSideMargin;
    layoutTitle(header, safe, spotifyTitle, leading, trailingEdge, CGRectGetMidY(rowFrame));
    return placed;
}

#pragma mark - Compact library

// Whether Auto Layout sizes the header: 9.2.0's, arranged in a stack (see the top of the file).
static BOOL stacked(UIView *header) {
    return [header.superview isMemberOfClass:UIStackView.class];
}

// Spotify's link from the chips' bottom to the stacked header's, while it is active.
static NSLayoutConstraint *chipsToBottom(UIView *header, UIView *filters) {
    for (NSLayoutConstraint *link in header.constraints) {
        if (!link.active || link.relation != NSLayoutRelationEqual) continue;
        if (link.firstAttribute != NSLayoutAttributeBottom || link.secondAttribute != NSLayoutAttributeBottom) continue;
        if ((link.firstItem == filters && link.secondItem == header) || (link.firstItem == header && link.secondItem == filters)) {
            return link;
        }
    }
    return nil;
}

// End the stacked header at the row instead of the chips so a safe-area change moves both bottoms in
// the same layout pass. Keep Spotify's link for unfoldChips, including any replacement it installs.
static void pinToRow(UIView *header, UIView *filters, UIView *row) {
    NSLayoutConstraint *hold = objc_getAssociatedObject(header, &kHoldKey);
    NSLayoutConstraint *chain = chipsToBottom(header, filters);
    if (chain) {
        chain.active = NO;
        objc_setAssociatedObject(header, &kChainKey, chain, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (hold.secondItem != row) {
        hold.active = NO;
        hold = [header.bottomAnchor constraintEqualToAnchor:row.bottomAnchor];
        objc_setAssociatedObject(header, &kHoldKey, hold, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    hold.active = YES;
}

// The top of the safe area of the page `list` is in, which the header's row hangs off. The page's own: the list's is
// worked out after the page's pass, where Spotify sets the list's inset from the page's.
static CGFloat safeTop(UIView *list) {
    return SGRLibraryPageAbove(list).safeAreaInsets.top;
}

// Once folded, a top Spotify writes can include the chips or already exclude them. Only the movement
// of the safe area changes our two saved tops; a bottom-only write need not be distinguished.
static NSArray<NSNumber *> *heldInset(UIScrollView *list) {
    NSArray<NSNumber *> *held = objc_getAssociatedObject(list, &kInsetKey);   // folded, full, safe top
    if (!held) return nil;
    UIView *page = SGRLibraryPageAbove(list);
    // A detached tab can report zero even though its list will return to the same safe area.
    if (!page.window) return held;
    CGFloat safe = page.safeAreaInsets.top, delta = safe - held[2].doubleValue;
    if (delta != 0) {
        held = @[@(held[0].doubleValue + delta), @(held[1].doubleValue + delta), @(safe)];
        objc_setAssociatedObject(list, &kInsetKey, held, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return held;
}

// Keep the original band and list inset for unfoldChips.
static void foldChips(UIView *header, UIView *row, UIView *filters, UIScrollView *list) {
    if (stacked(header) && !objc_getAssociatedObject(header, &kHoldKey) && !chipsToBottom(header, filters)) {
        static BOOL logged;
        if (!logged) SGLog(@"redesign library: compact, the stacked header has no link from its chips to its bottom, chips kept");
        logged = YES;
        return;
    }
    CGFloat wanted = CGRectGetMaxY(row.frame);
    NSArray<NSNumber *> *spotify = objc_getAssociatedObject(header, &kHeightKey);   // its height, the band
    if (!spotify) {
        // Taken once, from a header laid out with its chips under its row.
        CGRect chips = SGFrameIn(filters, header);
        CGFloat height = header.bounds.size.height, band = CGRectGetMaxY(chips) - wanted;
        if (CGRectGetMinY(chips) < wanted - 0.5 || height < wanted + band - 0.5 || band < 1) {
            objc_setAssociatedObject(header, &kFoldPendingKey,
                                     @[@(height), @(wanted), @(CGRectGetMinY(chips)), @(CGRectGetMaxY(chips))],
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            return;
        }
        spotify = @[@(height), @(band)];
        objc_setAssociatedObject(header, &kHeightKey, spotify, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    objc_setAssociatedObject(header, &kFoldPendingKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!objc_getAssociatedObject(filters, &kFoldedKey)) {
        objc_setAssociatedObject(filters, &kFoldedKey, @(filters.alpha), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    SGRVanish(filters);
    if (stacked(header)) {
        pinToRow(header, filters, row);
    } else {
        CGRect frame = header.frame;
        if (fabs(frame.size.height - wanted) > 0.5) {
            frame.size.height = wanted;
            header.frame = frame;
        }
    }

    // The list rests under the header by an inset of its own, which counts the whole header Spotify made. It is
    // lowered by the band once and then held (the setter hook below), so Spotify setting it again from its own pass
    // does not undo it pass after pass.
    if (!list) return;
    NSArray<NSNumber *> *held = heldInset(list);
    CGFloat top = list.contentInset.top, band = spotify[1].doubleValue;
    CGFloat folded;
    if (held) {
        folded = held[0].doubleValue;
        if (top == folded) return;
    } else {
        if (top < spotify[0].doubleValue - 0.5) return;
        folded = top - band;
        objc_setAssociatedObject(list, &kInsetKey, @[@(folded), @(top), @(safeTop(list))], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        SGLog(@"redesign library: compact, the chips' %.0fpt taken off the header, the list rests at %.0f", band, folded);
    }
    BOOL atTop = list.contentOffset.y <= -top + 0.5;
    UIEdgeInsets inset = list.contentInset;
    inset.top = folded;
    list.contentInset = inset;
    // A list resting at its top rests that much higher; one scrolled into its rows does not move at all.
    if (atTop) list.contentOffset = CGPointMake(list.contentOffset.x, -inset.top);
}

// The chips, the header's height and the list's inset as Spotify had them, once the menu cannot stand in for them.
static void unfoldChips(UIView *header, UIView *filters, UIScrollView *list) {
    objc_setAssociatedObject(header, &kFoldPendingKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSNumber *alpha = objc_getAssociatedObject(filters, &kFoldedKey);
    if (alpha) {
        objc_setAssociatedObject(filters, &kFoldedKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        filters.alpha = alpha.doubleValue;
        filters.userInteractionEnabled = YES;
        filters.accessibilityElementsHidden = NO;
    }
    NSArray<NSNumber *> *spotify = objc_getAssociatedObject(header, &kHeightKey);
    NSLayoutConstraint *hold = objc_getAssociatedObject(header, &kHoldKey);
    if (hold) {
        objc_setAssociatedObject(header, &kHoldKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        hold.active = NO;
        ((NSLayoutConstraint *)objc_getAssociatedObject(header, &kChainKey)).active = YES;
        objc_setAssociatedObject(header, &kChainKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(header, &kHeightKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else if (spotify) {
        objc_setAssociatedObject(header, &kHeightKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        CGRect frame = header.frame;
        frame.size.height = spotify[0].doubleValue;
        header.frame = frame;
    }
    NSArray<NSNumber *> *held = heldInset(list);
    if (!held) return;
    objc_setAssociatedObject(list, &kInsetKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    BOOL atTop = list.contentOffset.y <= -list.contentInset.top + 0.5;
    UIEdgeInsets inset = list.contentInset;
    inset.top = held[1].doubleValue;
    list.contentInset = inset;
    if (atTop) list.contentOffset = CGPointMake(list.contentOffset.x, -inset.top);
    SGLog(@"redesign library: compact, the chips back, the list rests at %.0f", inset.top);
}

static UIView *filterRow(UIView *header) {
    return SGRChildOfClass(header, NSClassFromString(@"_TtC21YourLibrary_CommonKit35YourLibraryHeaderContentFiltersView"));
}

static UIView *folderHeader(UIView *page) {
    return SGRChildOfClass(page, NSClassFromString(@"_TtC22YourLibrary_FolderImpl16FolderHeaderView"));
}

static char kRaising, kReserve, kWritten, kFade, kBackingKey;
static void paintHeaderLayers(CAGradientLayer *fade, CALayer *backing, SGRThemePalette *palette, SGAppBackgroundView *host) {
    UIColor *canvas = palette.canvas ?: UIColor.blackColor;
    if (fade) {
        fade.hidden = host != nil;
        NSArray *colors = @[(id)[canvas colorWithAlphaComponent:0.90].CGColor,
            (id)[canvas colorWithAlphaComponent:0.86].CGColor, (id)UIColor.clearColor.CGColor];
        if (![fade.colors isEqual:colors]) fade.colors = colors;
    }
    if (backing) {
        backing.backgroundColor = host ? NULL : canvas.CGColor;
        [host coverBacking:backing];
        backing.sublayers.firstObject.backgroundColor = (palette.hairline ?: SGRStockHairline()).CGColor;
    }
}

// Only the header owns the snapshots. A native layout may replace either the layer or its stops.
static char kNativeFades;
static void paintScrim(UIView *header, CAGradientLayer *layer, UIColor *canvas) {
    NSMapTable *saved = objc_getAssociatedObject(header, &kNativeFades);
    NSArray *previous = [saved objectForKey:layer];
    NSArray *original = [layer.colors isEqual:previous.lastObject] ? previous.firstObject : layer.colors;
    if (!original.count) return;
    NSMutableArray *colors = [NSMutableArray arrayWithCapacity:original.count];
    for (id stop in original) {
        CGColorRef color = (__bridge CGColorRef)stop;
        CGFloat alpha = CGColorGetAlpha(color), white;
        if (alpha && (![[UIColor colorWithCGColor:color] getWhite:&white alpha:NULL] || white > 0.10)) return;
        [colors addObject:(id)[canvas colorWithAlphaComponent:alpha * CGColorGetAlpha(canvas.CGColor)].CGColor];
    }
    if ([layer.colors isEqual:colors]) return;
    if (!saved) {
        saved = NSMapTable.weakToStrongObjectsMapTable;
        objc_setAssociatedObject(header, &kNativeFades, saved, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [saved setObject:@[original, colors] forKey:layer];
    layer.colors = colors;
}

static void paintScrimTree(UIView *header, CALayer *layer, UIColor *canvas) {
    if ([layer isKindOfClass:CAGradientLayer.class]) paintScrim(header, (id)layer, canvas);
    for (CALayer *sub in layer.sublayers) paintScrimTree(header, sub, canvas);
}

void SGRLibraryRefreshHeaderLayers(UIView *header) {
    CAGradientLayer *fade = objc_getAssociatedObject(header, &kFade);
    CALayer *backing = objc_getAssociatedObject(header, &kBackingKey);
    NSMapTable *saved = objc_getAssociatedObject(header, &kNativeFades);
    SGRThemePalette *palette = SGRThemeEnabled() && header.window ? SGRThemeForPage(@"library") : nil;
    SGAppBackgroundView *host = backing && !backing.hidden ? SGBackgroundForRoot(SGRLibraryPageAbove(header)) : nil;
    UIColor *canvas = host ? UIColor.clearColor : palette.canvas;
    if (!fade && !backing && !canvas && !saved) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    paintHeaderLayers(fade, backing, palette, host);
    if (canvas) {
        for (CALayer *layer in header.layer.sublayers) {
            if (layer == fade) continue;
            if ([layer isKindOfClass:CAGradientLayer.class]) paintScrim(header, (id)layer, canvas);
            else if ([layer.delegate isKindOfClass:objc_lookUpClass("_TtCO22Reprise_LiquidGlassKit11LiquidGlass12GradientView")])
                paintScrimTree(header, layer, canvas);
        }
    } else if (saved) {
        for (CAGradientLayer *layer in saved) {
            NSArray *record = [saved objectForKey:layer];
            if ([layer.colors isEqual:record.lastObject]) layer.colors = record.firstObject;
        }
        objc_setAssociatedObject(header, &kNativeFades, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [CATransaction commit];
}

static CAGradientLayer *libraryFade(UIView *header) {
    CAGradientLayer *fade = objc_getAssociatedObject(header, &kFade);
    if (!fade) {
        fade = [CAGradientLayer layer];
        fade.locations = @[@0, @0.53, @1];
        [header.layer insertSublayer:fade atIndex:0];
        objc_setAssociatedObject(header, &kFade, fade, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        SGRLibraryRefreshHeaderLayers(header);
    } else if (SGRThemeStyle) SGRLibraryRefreshHeaderLayers(header);
    return fade;
}

static void reconcileLibraryInset(UIScrollView *list, UIView *page, UIView *header, UIView *filters);
static void raiseList(UIView *page, UIView *header) {
    UIView *content = SGRChildOfClass(page, NSClassFromString(@"_TtC21YourLibrary_CommonKit22YourLibraryContentView"));
    UIScrollView *list = content ? SGRLibraryListIn(content) : nil;
    if (!page.window || !header || !list || list.superview != content || CGRectIsEmpty(header.bounds) ||
        objc_getAssociatedObject(list, &kRaising)) return;
    objc_setAssociatedObject(list, &kRaising, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UIView *filters = filterRow(header);
    SGRHoldClear(header);
    for (UIView *v in filters ? @[filters, filters.subviews.firstObject ?: filters] : @[]) {
        SGRHoldClear(v);
    }
    CAGradientLayer *fade = libraryFade(header);
    CGRect band = header.bounds;
    if (filters) band.size.height = MIN(band.size.height, MAX(0, CGRectGetMinY(filters.frame)));
    if (!CGRectEqualToRect(band, fade.frame)) fade.frame = band;

    CGRect viewport = content.frame;
    CGFloat gap = CGRectGetHeight(page.bounds) - CGRectGetMaxY(viewport);
    viewport.size.height += viewport.origin.y;
    viewport.origin.y = 0;
    if (gap > 0 && gap <= 100) viewport.size.height += gap;
    if (!CGRectEqualToRect(content.frame, viewport)) content.frame = viewport;
    CGRect frame = list.frame;
    frame.size.height = content.bounds.size.height - frame.origin.y;
    if (!CGRectEqualToRect(list.frame, frame)) list.frame = frame;
    reconcileLibraryInset(list, page, header, filters);
    objc_setAssociatedObject(list, &kRaising, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void backRootChips(UIView *header, UIView *filters) {
    if (SGRThemeStyle) SGRLibraryThemeFilters(filters);
    CALayer *backing = objc_getAssociatedObject(header, &kBackingKey);
    if (!filters || filters.hidden || objc_getAssociatedObject(filters, &kFoldedKey)) {
        BOOL visible = backing && !backing.hidden;
        backing.hidden = YES;
        if (visible || SGRThemeStyle) SGRLibraryRefreshHeaderLayers(header);
        return;
    }
    BOOL created = !backing;
    if (!backing) {
        static dispatch_once_t once;
        dispatch_once(&once, ^{
            [NSNotificationCenter.defaultCenter addObserverForName:SGBackgroundHostDidChange object:nil queue:nil usingBlock:^(NSNotification *note) {
                if (![note.object isKindOfClass:objc_lookUpClass("_TtC28YourLibrary_YourLibraryXImpl15YourLibraryView")]) return;
                UIView *live = SGRLibraryRootHeaderIn(note.object);
                if (live) SGRLibraryRefreshHeaderLayers(live);
            }];
        });
        backing = [CALayer layer];
        backing.zPosition = -1;
        backing.masksToBounds = YES;
        CALayer *divider = [CALayer layer];
        [backing addSublayer:divider];
        [header.layer insertSublayer:backing atIndex:0];
        objc_setAssociatedObject(header, &kBackingKey, backing, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    CGRect frame = header.bounds;
    frame.size.height = CGRectGetMaxY(SGFrameIn(filters, header)) - CGRectGetMinY(frame);
    CALayer *divider = backing.sublayers.firstObject;
    CGFloat pixel = 1 / MAX(1, header.traitCollection.displayScale);
    CGRect edge = CGRectMake(SGRSideMargin, frame.size.height - pixel, MAX(0, frame.size.width - 2 * SGRSideMargin), pixel);
    BOOL changed = created || backing.hidden || !CGRectEqualToRect(backing.frame, frame) || !CGRectEqualToRect(divider.frame, edge);
    if (changed) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        backing.hidden = NO;
        backing.frame = frame;
        divider.frame = edge;
        [CATransaction commit];
    }
    if (changed || SGRThemeStyle || SGBackgroundForRoot(SGRLibraryPageAbove(header))) SGRLibraryRefreshHeaderLayers(header);
    SGRLibraryWatchFilterChanges(filters);
}

static void reconcileLibraryInset(UIScrollView *list, UIView *page, UIView *header, UIView *filters) {
    CGFloat reserve = CGRectGetMaxY([header convertRect:header.bounds toView:page]);
    CALayer *backing = objc_getAssociatedObject(header, &kBackingKey);
    if (filters && !filters.hidden && (filters.alpha > 0.01 || (backing && !backing.hidden)))
        reserve = MAX(reserve, CGRectGetMaxY([filters convertRect:filters.bounds toView:page]));
    CGFloat adjusted = list.adjustedContentInset.top;
    UIEdgeInsets inset = list.contentInset;
    CGFloat minimum = MAX(0, reserve - (adjusted - inset.top));
    if (!SGBelowiOS26()) {
        // Compact owns the inset only while the chips are folded or their constraints are changing.
        if (objc_getAssociatedObject(filters, &kFoldedKey) || objc_getAssociatedObject(header, &kHoldKey) ||
            objc_getAssociatedObject(list, &kInsetKey)) return;
        // The stacked header can gain the safe area after the list opened at its top. Spotify may
        // have updated the inset already, leaving just the offset at the old header bottom.
        NSNumber *previous = objc_getAssociatedObject(list, &kReserve);
        BOOL grew = previous && reserve > previous.doubleValue + 0.5;
        if (!previous || previous.doubleValue != reserve)
            objc_setAssociatedObject(list, &kReserve, @(reserve), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (list.tracking || list.dragging || list.decelerating) return;
        CGFloat y = list.contentOffset.y;
        BOOL rest = fabs(y + adjusted) <= 0.5 || (grew && fabs(y + previous.doubleValue) <= 0.5);
        if (minimum > inset.top + 0.5) {
            inset.top = minimum;
            list.contentInset = inset;
        }
        if (rest && y > -list.adjustedContentInset.top + 0.5)
            list.contentOffset = CGPointMake(list.contentOffset.x, -list.adjustedContentInset.top);
        return;
    }
    NSNumber *written = objc_getAssociatedObject(list, &kWritten);
    BOOL ours = written && fabs(inset.top - written.doubleValue) <= 0.5;
    BOOL rest = !list.dragging && !list.decelerating && list.contentOffset.y <= -adjusted + 1;
    CGFloat target = MAX(inset.top, minimum);
    if (ours && rest) target = MAX(minimum, inset.top + reserve - [objc_getAssociatedObject(list, &kReserve) doubleValue]);
    if (!objc_getAssociatedObject(list, &kInsetKey)) {
        if (!ours || rest || target != inset.top) {
            objc_setAssociatedObject(list, &kReserve, @(reserve), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(list, &kWritten, @(target), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if (fabs(target - inset.top) > 0.5) {
            inset.top = target;
            list.contentInset = inset;
            if (rest) list.contentOffset = CGPointMake(list.contentOffset.x, -list.adjustedContentInset.top);
        }
    }
    UIEdgeInsets indicator = list.verticalScrollIndicatorInsets;
    if (indicator.top < reserve) {
        indicator.top = reserve;
        list.verticalScrollIndicatorInsets = indicator;
    }
}

static void reconcileChildPass(UIScrollView *list, UIView *page, UIView *header) {
    if (!header || !list.window || list.superview.superview != page ||
        fabs(list.superview.frame.origin.y) > 0.5 || objc_getAssociatedObject(list, &kRaising)) return;
    objc_setAssociatedObject(list, &kRaising, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    reconcileLibraryInset(list, page, header, filterRow(header));
    objc_setAssociatedObject(list, &kRaising, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void layoutRoot(UIView *page) {
    if (SGRThemeStyle) SGRLibraryThemeList(SGRLibraryListIn(page));
    UIView *header = SGRLibraryRootHeaderIn(page);
    SGApplyPageWash(SGRLibraryListIn(page), header);
    if (!header) return;
    // 9.2.0's stack sizes the header on a pass of its own, after the page's, so it is laid out first here: the
    // controls are placed against the header's width.
    [(header.superview == page ? header : header.superview) layoutIfNeeded];
    if (SGBelowiOS26() || SGRLibraryCompact()) SGRLibraryClearScrim(header);

    NSArray<UIView *> *trailing = placeRoot(header);
    if (!trailing.count) return;

    UIView *filters = filterRow(header);
    if (SGRAppTurns() && !stacked(header)) {
        // Only 9.1.x puts the first chip under the notch.
        static char kChipRowKey;
        UIScrollView *row = (UIScrollView *)SGRFindByIdentifier(header, @"Layout.CollectionView", &kChipRowKey);
        row.contentInsetAdjustmentBehavior = SGRSideways(header) ? UIScrollViewContentInsetAdjustmentAlways : UIScrollViewContentInsetAdjustmentNever;
    }
    if (SGRLibraryCompact() && filters) {
        UIScrollView *list = SGRLibraryListIn(page);
        if (SGRLibraryMenuStandsIn(page, filters)) foldChips(header, controlRow(header, trailing), filters, list);
        else unfoldChips(header, filters, list);
    }
    backRootChips(header, filters);
    if (SGBelowiOS26()) raiseList(page, header);
    else reconcileChildPass(SGRLibraryListIn(page), page, header);

    // The first pass that laid the header out, not the first pass at all: a page appearing lays out before
    // its controls have a size, and a line off that pass would say the header was left as Spotify's.
    UIView *face = SGRIsAvatar(trailing.lastObject) ? trailing.lastObject : nil;
    static BOOL logged;
    if (!logged && header.window && face) {
        logged = YES;
        SGLog(@"redesign library: header %@, %lu controls at the trailing edge, avatar %@, chips %@",
              NSStringFromCGRect(header.frame), (unsigned long)trailing.count, face ? @"found" : @"not found",
              !filters ? @"not found" : objc_getAssociatedObject(filters, &kFoldedKey) ? @"folded" : @"Spotify's");
    }
}

static void layoutFolder(UIView *page) {
    UIView *header = folderHeader(page);
    SGApplyPageWash(SGRLibraryListIn(page), header);
    if (!header) return;
    if (SGRThemeStyle) SGRLibraryThemeFilters(filterRow(header));
    [header layoutIfNeeded];
    SGRLibraryClearScrim(header);
    if (SGBelowiOS26()) raiseList(page, header);

    NSArray<UIView *> *placed = placeFolder(header);
    if (!placed.count) return;

    UIView *back = SGRFindByIdentifier(header, @"YourLibraryFolderHeader.back", &kBackKey);
    NSUInteger trailing = placed.count - (back ? 1 : 0);
    static BOOL logged;
    if (!logged && header.window && trailing) {
        logged = YES;
        SGLog(@"redesign library: folder header %@, back %@, %lu controls at the trailing edge, chips %@",
              NSStringFromCGRect(header.frame), back ? @"found" : @"not found", (unsigned long)trailing,
              filterRow(header) ? @"Spotify's" : @"not found");
    }
}

%hook _TtC28YourLibrary_YourLibraryXImpl15YourLibraryView
- (void)layoutSubviews {
    %orig;
    layoutRoot((UIView *)self);
    UIView *page = (UIView *)self;
    if ([NSUserDefaults.standardUserDefaults boolForKey:SGRKeyPageAmbient])
        SGRLayoutPageAmbient(page, page, SGRLibraryListIn(page));
}
%end

%hook _TtC22YourLibrary_FolderImpl10FolderView
- (void)layoutSubviews {
    %orig;
    layoutFolder((UIView *)self);
}
%end

%hook _TtC28YourLibrary_YourLibraryXImpl21YourLibraryHeaderView
- (void)layoutSubviews {
    %orig;
    UIView *header = (UIView *)self;
    UIView *page = SGRLibraryPageAbove(header);
    if (!page) {
        if (SGRThemeStyle) SGRLibraryRefreshHeaderLayers(header);
        return;
    }
    if (SGRThemeStyle) SGRLibraryThemeList(SGRLibraryListIn(page));
    NSArray<UIView *> *trailing = placeRoot(header);
    backRootChips(header, filterRow(header));
    reconcileChildPass(SGRLibraryListIn(page), page, header);
    if (!SGRLibraryCompact()) return;
    NSArray<NSNumber *> *pending = objc_getAssociatedObject(header, &kFoldPendingKey);
    if (pending) {
        UIView *filters = filterRow(header);
        CGRect chips = filters ? SGFrameIn(filters, header) : CGRectZero;
        CGFloat wanted = CGRectGetMaxY(controlRow(header, trailing).frame);
        if (fabs(header.bounds.size.height - pending[0].doubleValue) > 0.5 ||
            fabs(wanted - pending[1].doubleValue) > 0.5 ||
            fabs(CGRectGetMinY(chips) - pending[2].doubleValue) > 0.5 ||
            fabs(CGRectGetMaxY(chips) - pending[3].doubleValue) > 0.5) {
            objc_setAssociatedObject(header, &kFoldPendingKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [page setNeedsLayout];
        }
    }
}
%end

%group CompactLibrary
%hook _TtC21YourLibrary_CommonKit25YourLibraryCollectionView
- (void)setContentInset:(UIEdgeInsets)inset {
    NSArray<NSNumber *> *held = heldInset((UIScrollView *)self);
    if (held) inset.top = held[0].doubleValue;
    %orig(inset);
}

// The list's rows, and its sort row with them, come in after the page first laid out, on passes of the list's own,
// and a filter changes them the same way. A list whose content changed has the page look again.
- (void)setContentSize:(CGSize)size {
    BOOL changed = !CGSizeEqualToSize(size, ((UIScrollView *)self).contentSize);
    %orig;
    if (changed) [SGRLibraryPageAbove((UIView *)self) setNeedsLayout];
}
%end

// The chips' collection and the list, after each pass of their own (LibraryMenu.m tells them from every other).
%hook UICollectionView
- (void)layoutSubviews {
    %orig;
    SGRLibraryCollectionLaidOut((UICollectionView *)self);
}
%end
%end

%group LibraryViewport
%hook _TtC21YourLibrary_CommonKit25YourLibraryCollectionView
- (void)layoutSubviews {
    %orig;
    UIScrollView *list = (id)self;
    if (SGRThemeStyle) SGRLibraryThemeList(list);
    UIView *page = list.superview.superview;
    if (!list.window || list.superview.frame.origin.y != 0 || objc_getAssociatedObject(list, &kRaising)) return;
    UIView *header = SGRLibraryRootHeaderIn(page);
    if (!header && SGBelowiOS26()) header = folderHeader(page);
    reconcileChildPass(list, page, header);
}
%end
%end

UIView *SGRLibraryPageAbove(UIView *view) {
    Class pageClass = objc_getClass("_TtC28YourLibrary_YourLibraryXImpl15YourLibraryView");
    for (UIView *up = view.superview; up; up = up.superview) {
        if ([up isKindOfClass:pageClass]) return up;
    }
    return nil;
}

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    if (SGRLibraryCompact()) %init(CompactLibrary);
    %init(LibraryViewport);
    SGRequireClasses(@[
        @"_TtC28YourLibrary_YourLibraryXImpl15YourLibraryView",
        @"_TtC22YourLibrary_FolderImpl10FolderView",
        @"_TtC21YourLibrary_CommonKit25YourLibraryCollectionView",
        @"_TtC21YourLibrary_CommonKit35YourLibraryHeaderContentFiltersView",
        @"_TtC29ListeningActivity_ElementsKit21AdaptiveFaceContainer",
    ]);
}
