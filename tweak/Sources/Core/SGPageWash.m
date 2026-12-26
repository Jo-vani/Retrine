#import "SGPageWash.h"
#import "SGAccentWash.h"
#import <QuartzCore/QuartzCore.h>

// A collection background follows its viewport. Nothing is drawn over artwork,
// controls or text, and the original surface remains visible through the fade.
@interface SGPageWash : UIView
@property (nonatomic, weak) UICollectionView *list;
- (void)fitHeader;
@end

// Weak on both sides so a retained tab never holds an old header alive. The
// list itself stands for pages that only publish a reserved top inset.
static NSMapTable<UICollectionView *, UIView *> *pages;

@implementation SGPageWash
+ (Class)layerClass { return CAGradientLayer.class; }

- (void)layoutSubviews {
    [super layoutSubviews];
    [self fitHeader];
}

- (void)fitHeader {
    UICollectionView *list = self.list;
    CGFloat height = CGRectGetHeight(self.bounds);
    if (!list || height <= 0) return;

    // The first opaque section can cover the collection background exactly at
    // the bottom of the controls. Complete the fade inside that boundary even
    // when a compact header, a nested folder or a rotation changes its height.
    UIView *header = [pages objectForKey:list];
    CGFloat reserve = list.adjustedContentInset.top;
    if (header && header != list && header.superview && header.window == list.window && !CGRectIsEmpty(header.bounds)) {
        CGFloat bottom = CGRectGetMaxY([header convertRect:header.bounds toView:list]) - CGRectGetMinY(list.bounds);
        if (bottom > 0) reserve = bottom;
    }
    if (reserve <= 0) reserve = list.safeAreaInsets.top + 44;
    CGFloat end = MIN(MIN(420, height * 0.8), reserve * 0.96);
    CAGradientLayer *layer = (CAGradientLayer *)self.layer;
    CGPoint point = CGPointMake(0.5, end / height);
    if (!CGPointEqualToPoint(layer.endPoint, point)) layer.endPoint = point;
}
@end

static NSArray *colors;

static void paint(UICollectionView *list) {
    SGPageWash *wash = (SGPageWash *)list.backgroundView;
    if (wash && ![wash isKindOfClass:SGPageWash.class]) return;
    if (!colors) {
        if (wash) list.backgroundView = nil;
        return;
    }
    if (!wash) {
        wash = [[SGPageWash alloc] initWithFrame:list.bounds];
        wash.userInteractionEnabled = NO;
        wash.accessibilityElementsHidden = YES;
        wash.opaque = NO;
        wash.list = list;
        ((CAGradientLayer *)wash.layer).locations = @[@0, @0.22, @0.52, @0.80, @1];
    }
    CAGradientLayer *layer = (CAGradientLayer *)wash.layer;
    if (![colors isEqualToArray:layer.colors]) layer.colors = colors;
    if (!list.backgroundView) list.backgroundView = wash;
    [wash fitHeader];
}

// Build one ramp per selection, including accessibility changes. Retained tabs
// and offscreen feeds pick up the new selection without another layout pass.
static void refresh(void) {
    UIColor *top = SGAccentWash(0.14);
    CGFloat alpha = top ? CGColorGetAlpha(top.CGColor) : 0;
    colors = top ? @[(id)top.CGColor, (id)[top colorWithAlphaComponent:alpha * 0.93].CGColor,
                     (id)[top colorWithAlphaComponent:alpha * 0.53].CGColor,
                     (id)[top colorWithAlphaComponent:alpha * 0.10].CGColor,
                     (id)[top colorWithAlphaComponent:0].CGColor] : nil;
    for (UICollectionView *list in pages.keyEnumerator.allObjects) paint(list);
}

void SGApplyPageWash(UIScrollView *scroll, UIView *header) {
    if (![scroll isKindOfClass:UICollectionView.class]) return;
    UICollectionView *list = (UICollectionView *)scroll;
    if (!pages) {
        pages = NSMapTable.weakToWeakObjectsMapTable;
        refresh();
        [NSNotificationCenter.defaultCenter addObserverForName:SGAccentWashDidChangeNotification object:nil
            queue:nil usingBlock:^(NSNotification *note) { refresh(); }];
    }
    if ([pages objectForKey:list] != (header ?: list)) [pages setObject:header ?: list forKey:list];
    paint(list);
}
