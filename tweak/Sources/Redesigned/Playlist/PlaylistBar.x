#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRPass.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Kit/SGRAdaptiveLayout.h"
#import "Redesigned/Kit/SGRFocus.h"
#import "Redesigned/Album/Album.h"
#import "Redesigned/Artist/Artist.h"
#import "Redesigned/Kit/SGRChips.h"
#import "Playlist.h"

static void dressBar(UIView *bar) {
    if (!bar.window) return;
    UIView *page = SGRAlbumPageOf(bar) ?: SGRArtistPageOf(bar);
    if (!page) {
        Class profile = NSClassFromString(@"Profile_CommonImpl.ProfileView");
        for (UIView *v = bar.superview; v; v = v.superview)
            if ([v isKindOfClass:profile]) { page = v; break; }
    }
    if (!page) page = SGRPlaylistPageOf(bar);
    if (!page && ![bar.accessibilityIdentifier isEqual:@"PremiumDestinationPage.HeaderNavigationBar"]) return;
    static char back, title;
    SGRGlassBackButton(SGRFindByIdentifier(bar, @"Components.Header.UI.BackButton", &back));
    for (UIView *v in bar.subviews) {
        if ([v isKindOfClass:NSClassFromString(@"LegacyUI_ECMCoreKit.GradientView")]) SGRBlankView(v);
        if (![v isKindOfClass:NSClassFromString(@"SPTEncoreLabel")]) continue;
        UILabel *text = (id)SGRChildOfClass(v, UILabel.class);
        if (!text.text.length || CGRectIsEmpty(v.bounds)) continue;
        if (page) SGRLayoutPinnedTitle(page, v, text);
        CGFloat side = SGRGlassCircleSize;
        CGFloat width = MIN(v.bounds.size.width, ceil([text sizeThatFits:CGSizeMake(CGFLOAT_MAX, side)].width) + 24);
        if (SGRFocus()) width = MIN(width, SGRFitHorizontalSafeArea(v, v.bounds).size.width);
        if (width > 0) SGRGlassCapsuleInside(v, &title, CGSizeMake(width, side), NO);
    }
    bar.opaque = NO;
    bar.backgroundColor = UIColor.clearColor;
}

%ctor {
    if (!SGRedesignedUI()) return;
    if (!SGBelowiOS26()) return;
    SGRPassView(NSClassFromString(@"_TtC28EncoreConsumerMobile_BaseKit19HeaderNavigationBar"), ^(UIView *v) { dressBar(v); });
    for (NSString *name in @[@"_TtC28CreativeWorkPlatform_PageKit24CreativeWorkTemplateView",
                              @"_TtC19LegacyUI_ECMCoreKit12HeaderLayout"]) {
        SGRPassView(NSClassFromString(name), ^(UIView *v) {
            static char key;
            UIView *toolbar = SGRFindByIdentifier(v, @"Components.Header.UI.Toolbar.Content", &key);
            if (toolbar && !SGRPlaylistPageOf(toolbar)) SGRGlassIdentifiedControls(toolbar, @[@"Components.Header.UI.Toolbar.SearchField",
                                                               @"Components.Header.UI.Toolbar.ButtonContainer"]);
        });
    }
}
