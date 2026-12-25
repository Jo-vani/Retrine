#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "App/Onboarding/Onboarding.h"
#import "Core/SGLocalize.h"
#import "../harness-wait.h"

// The caption in the order of the Language row's choices, which `-spotifyglass.language` picks from.
static NSString *expectedCaption(void) {
    return @[@"Questions, setup help, and beta news",
             @"질문, 설치 도움 및 베타 소식",
             @"Preguntas, ayuda con la instalación y novedades de la beta",
             @"Hỏi đáp, hỗ trợ cài đặt và tin về bản beta",
             @"Вопросы, помощь с установкой и новости о бета-версиях",
             @"提问、安装帮助和测试版动态",
             @"Dotazy, pomoc s instalací a novinky o betaverzích",
             @"Запитання, допомога з установленням і новини про бета-версії",
             @"Pytania, pomoc w konfiguracji i nowości beta",
             @"Domande, aiuto per la configurazione e novità sulle beta"][(NSUInteger)[NSUserDefaults.standardUserDefaults integerForKey:SGKeyLanguage] - 1];
}

static id onlyView(UIView *root, NSString *what, BOOL (^matches)(UIView *)) {
    NSMutableArray<UIView *> *queue = [NSMutableArray arrayWithObject:root], *found = [NSMutableArray array];
    for (NSUInteger i = 0; i < queue.count; i++) {
        if (matches(queue[i])) [found addObject:queue[i]];
        [queue addObjectsFromArray:queue[i].subviews];
    }
    if (found.count != 1) HARNESS_FAIL(@"%lu views for %@", (unsigned long)found.count, what);
    return found.firstObject;
}

static UIButton *linkButton(UIView *root, NSString *name) {
    return onlyView(root, name, ^BOOL(UIView *v) { return [v isKindOfClass:UIButton.class] && [v.accessibilityLabel isEqualToString:name]; });
}

static CGRect frameIn(UIView *view, UIView *root) {
    return [view convertRect:view.bounds toView:root];
}

static void checkLink(UIButton *button, NSString *name, NSString *symbol, BOOL rtl) {
    HARNESS_CHECK(button.accessibilityTraits & UIAccessibilityTraitButton);
    // Drawn at one size, as two lookups of a symbol are not equal objects.
    UIImageSymbolConfiguration *drawn = [UIImageSymbolConfiguration configurationWithPointSize:40];
    UIImage *shown = [button.configuration.image imageByApplyingSymbolConfiguration:drawn];
    UIImage *expected = [UIImage systemImageNamed:symbol withConfiguration:drawn];
    HARNESS_CHECK(expected && [UIImagePNGRepresentation(shown) isEqualToData:UIImagePNGRepresentation(expected)]);
    HARNESS_CHECK(button.bounds.size.height >= 44 && button.bounds.size.width >= 44);
    UILabel *title = button.titleLabel;
    HARNESS_CHECK([title.text isEqualToString:name]);
    CGSize whole = [title sizeThatFits:CGSizeMake(CGFLOAT_MAX, CGFLOAT_MAX)];
    if (whole.width > title.bounds.size.width + 0.5 || whole.height > title.bounds.size.height + 0.5)
        HARNESS_FAIL(@"%@ is cut: needs %@, has %@", name, NSStringFromCGSize(whole), NSStringFromCGSize(title.bounds.size));
    CGRect words = frameIn(title, button), icon = frameIn(button.imageView, button);
    HARNESS_CHECK(!CGRectIsEmpty(icon));
    HARNESS_CHECK(CGRectContainsRect(button.bounds, words) && CGRectContainsRect(button.bounds, icon));
    HARNESS_CHECK(rtl ? CGRectGetMaxX(words) <= CGRectGetMinX(icon) : CGRectGetMaxX(icon) <= CGRectGetMinX(words));
}

// Returns the caption's point size, which has to follow Dynamic Type.
static CGFloat checkSheet(UIView *root, BOOL sideBySide) {
    BOOL rtl = [NSProcessInfo.processInfo.arguments containsObject:@"rtl"];
    HARNESS_CHECK((root.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft) == rtl);
    UIScrollView *scroll = onlyView(root, @"the changelog", ^BOOL(UIView *v) { return [v isKindOfClass:UIScrollView.class]; });
    NSString *text = expectedCaption(), *proceed = SGL(@"settings.whatsnew.continue", @"Continue");
    UILabel *caption = onlyView(root, @"the caption", ^BOOL(UIView *v) { return [v isKindOfClass:UILabel.class] && [((UILabel *)v).text isEqualToString:text]; });
    UIButton *done = onlyView(root, @"Continue", ^BOOL(UIView *v) {
        return [v isKindOfClass:UIButton.class] && [((UIButton *)v).configuration.attributedTitle.string isEqualToString:proceed];
    });
    UIButton *discord = linkButton(root, @"Discord"), *telegram = linkButton(root, @"Telegram");
    checkLink(discord, @"Discord", @"bubble.left.and.bubble.right", rtl);
    checkLink(telegram, @"Telegram", @"paperplane", rtl);

    HARNESS_CHECK(caption.numberOfLines == 0);
    CGFloat needed = [caption sizeThatFits:CGSizeMake(caption.bounds.size.width, CGFLOAT_MAX)].height;
    if (needed > caption.bounds.size.height + 0.5)
        HARNESS_FAIL(@"the caption is cut: needs %.1f, has %.1f", needed, caption.bounds.size.height);

    CGRect page = frameIn(scroll, root), words = frameIn(caption, root), first = frameIn(discord, root), second = frameIn(telegram, root), end = frameIn(done, root);
    CGRect links = CGRectUnion(first, second), safe = CGRectInset(root.safeAreaLayoutGuide.layoutFrame, -0.5, -0.5);
    NSLog(@"[harness] whatsnew %@: changelog %@, caption %@, Discord %@, Telegram %@, Continue %@", caption.traitCollection.preferredContentSizeCategory,
          NSStringFromCGRect(page), NSStringFromCGRect(words), NSStringFromCGRect(first), NSStringFromCGRect(second), NSStringFromCGRect(end));
    HARNESS_CHECK(CGRectGetMaxY(page) <= CGRectGetMinY(words));
    HARNESS_CHECK(CGRectGetMaxY(words) <= CGRectGetMinY(links));
    HARNESS_CHECK(CGRectGetMaxY(links) <= CGRectGetMinY(end));
    HARNESS_CHECK(CGRectContainsRect(safe, words) && CGRectContainsRect(safe, links) && CGRectContainsRect(safe, end));
    HARNESS_CHECK(!CGRectIntersectsRect(first, second));
    // The changelog keeps a third of the sheet, however large the text under it.
    HARNESS_CHECK(page.size.height > root.bounds.size.height / 3);
    BOOL across = CGRectGetMinY(first) == CGRectGetMinY(second);
    HARNESS_CHECK(across || !sideBySide);
    if (across) HARNESS_CHECK(rtl ? CGRectGetMaxX(second) < CGRectGetMinX(first) : CGRectGetMaxX(first) < CGRectGetMinX(second));
    else HARNESS_CHECK(CGRectGetMaxY(first) < CGRectGetMinY(second));
    return caption.font.pointSize;
}

// The sheet as wide and tall as on an iPhone SE, at a text size.
static CGFloat checkNarrow(UIViewController *host, UIContentSizeCategory size, BOOL sideBySide) {
    UIViewController *sheet = [NSClassFromString(@"SGWhatsNewController") new];
    [host addChildViewController:sheet];
    sheet.traitOverrides.preferredContentSizeCategory = size;
    sheet.view.frame = CGRectMake(0, 0, 375, 647);
    [host.view addSubview:sheet.view];
    [sheet didMoveToParentViewController:host];
    [host.view layoutIfNeeded];
    CGFloat points = checkSheet(sheet.view, sideBySide);
    [sheet willMoveToParentViewController:nil];
    [sheet.view removeFromSuperview];
    [sheet removeFromParentViewController];
    return points;
}

void CheckWhatsNew(UIWindow *window) {
    UIViewController *host = window.rootViewController;
    HARNESS_CHECK(SGWhatsNewChanges().count > 0);
    checkNarrow(host, UIContentSizeCategoryExtraSmall, YES);
    CGFloat standard = checkNarrow(host, UIContentSizeCategoryLarge, YES);
    checkNarrow(host, UIContentSizeCategoryExtraExtraExtraLarge, NO);
    checkNarrow(host, UIContentSizeCategoryAccessibilityMedium, NO);
    HARNESS_CHECK(checkNarrow(host, UIContentSizeCategoryAccessibilityExtraExtraExtraLarge, NO) > standard);

    NSMutableArray<NSString *> *opened = [NSMutableArray array];
    method_setImplementation(class_getInstanceMethod(UIApplication.class, @selector(openURL:options:completionHandler:)),
        imp_implementationWithBlock(^(UIApplication *app, NSURL *url, NSDictionary *options, void (^completion)(BOOL)) {
            [opened addObject:url.absoluteString];
        }));
    SGShowWhatsNew();
    HarnessWhen(@"the What's New sheet on screen", ^BOOL {
        UIViewController *sheet = host.presentedViewController;
        return sheet.viewIfLoaded.window && !sheet.isBeingPresented;
    }, ^{
        UIView *root = host.presentedViewController.view;
        checkSheet(root, YES);
        [linkButton(root, @"Discord") sendActionsForControlEvents:UIControlEventTouchUpInside];
        [linkButton(root, @"Telegram") sendActionsForControlEvents:UIControlEventTouchUpInside];
        HarnessWhen(@"both community links", ^BOOL { return opened.count == 2; }, ^{
            HARNESS_CHECK(([opened isEqual:@[@"https://discord.gg/mWHvvFhBrz", @"https://t.me/RetrineChat"]]));
            HARNESS_CHECK(SGWhatsNewShowing());
            fputs("PASS What's New layout and community links\n", stderr);
            exit(0);
        });
    });
}
