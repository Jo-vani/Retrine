@interface _TtC16Home_CarouselKit29TouchCancellingCollectionView : UICollectionView @end
@implementation _TtC16Home_CarouselKit29TouchCancellingCollectionView @end
@interface _TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton : UIButton @end
@implementation _TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton @end
@interface FixtureHome_EvoPageImpl13HomeStructure : UIView @end
@implementation FixtureHome_EvoPageImpl13HomeStructure @end

@interface FixtureTopCard : NSObject <UICollectionViewDataSource>
@end
@implementation FixtureTopCard
- (NSInteger)collectionView:(UICollectionView *)list numberOfItemsInSection:(NSInteger)section { return 1; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)list cellForItemAtIndexPath:(NSIndexPath *)path {
    return [list dequeueReusableCellWithReuseIdentifier:@"card" forIndexPath:path];
}
@end

static SGModRow *settingsRow(NSString *name) {
#include "shelves.inc"
    if (!name) return from;
    for (SGModRow *row in rows) if ([row.title isEqual:name]) return row;
    return nil;
}

static NSIndexPath *slot(NSInteger section) {
    return [NSIndexPath indexPathForItem:0 inSection:section];
}

static UIView *headingButton(UICollectionView *list, NSInteger section) {
    return SGFirstView([list cellForItemAtIndexPath:slot(section)], ^BOOL(UIView *v) {
        return SGClassNamed(v.class, @"NoIntrinsicContentSizeButton");
    });
}

static UIContextMenuConfiguration *menuAt(UIView *button, CGPoint point) {
    for (id interaction in button.interactions) {
        if (![interaction isKindOfClass:UIContextMenuInteraction.class]) continue;
        UIContextMenuInteraction *menu = interaction;
        UIContextMenuConfiguration *config = [menu.delegate contextMenuInteraction:menu configurationForMenuAtLocation:point];
        if (config) return config;
    }
    return nil;
}

static UIAccessibilityCustomAction *choice(UIView *button, NSString *name) {
    [button layoutIfNeeded];
    for (UIAccessibilityCustomAction *action in button.accessibilityCustomActions) if ([action.name isEqual:name]) return action;
    return nil;
}

static void perform(UIView *button, NSString *name) {
    UIAccessibilityCustomAction *action = choice(button, name);
    if (!action || !action.actionHandler(action)) HARNESS_FAIL(@"%@ unavailable on %@: %@, hidden %@", name,
        ((UILabel *)[button viewWithTag:2]).text, [button.accessibilityCustomActions valueForKey:@"name"], SGRHomeHiddenShelves());
}

static void checkShortcuts(_TtC19Home_FunkisPageImpl20FunkisViewController *home, UIControl *music, UIControl *following) {
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    BOOL top = SGRHomeLook() && SGEnabled(SGRKeyHomeTopPicks);
    BOOL focus = [prefs integerForKey:SGRKeyHomeLayout] == 2;
    BOOL aside = top && !focus && !SGHidden(SGRKeyHomeTopPicksHeading);
    NSString *use = @"Use for Top Picks", *reset = @"Reset to First shelf", *hide = @"Hide shelf", *restore = @"Restore hidden shelves";
    NSString *group = @"More like …";
    [prefs removeObjectForKey:SGRKeyHomeTopPicksFrom];
    [prefs removeObjectForKey:SGRHomeShelfHideKey(@"First")];
    [prefs removeObjectForKey:SGRHomeShelfHideKey(group)];
    SGPrefsChanged();
    selectChip(following, NO);
    feed = @[@[@"shortcuts"], @[@"shelf", @[@"", @"First"]], @[@"shelf", @[@"More like", @"Artist"]]];
    UICollectionViewLayout *layout = [[UICollectionViewCompositionalLayout alloc]
        initWithSectionProvider:^NSCollectionLayoutSection *(NSInteger section, id<NSCollectionLayoutEnvironment> env) {
            NSCollectionLayoutSize *size = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1]
                heightDimension:[NSCollectionLayoutDimension estimatedDimension:84]];
            return [NSCollectionLayoutSection sectionWithGroup:[NSCollectionLayoutGroup verticalGroupWithLayoutSize:size
                subitems:@[[NSCollectionLayoutItem itemWithLayoutSize:size]]]];
        }];
    UICollectionView *list = addFeed(home, layout);
    list.traitOverrides.displayScale = 2;
    list.traitOverrides.preferredContentSizeCategory = UIContentSizeCategoryAccessibilityLarge;
    list.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
    [list registerClass:_TtC12Element_List18CollectionViewCell.class forCellWithReuseIdentifier:@"shelf"];
    __block BOOL opened = NO;
    FixtureTopCard *cards = [FixtureTopCard new];
    UICollectionViewDiffableDataSource *source = [[UICollectionViewDiffableDataSource alloc] initWithCollectionView:list
        cellProvider:^UICollectionViewCell *(UICollectionView *collection, NSIndexPath *path, id item) {
            UICollectionViewCell *cell = [collection dequeueReusableCellWithReuseIdentifier:@"shelf" forIndexPath:path];
            [cell.contentView.subviews.firstObject removeFromSuperview];
            UIView *element = [[FixtureHome_EvoPageImpl13HomeStructure alloc] initWithFrame:CGRectMake(0, 0, 320, 84)];
            [cell.contentView addSubview:element];
            Class cls = path.section ? _TtC16Home_CarouselKit29TouchCancellingCollectionView.class : UICollectionView.class;
            BOOL carousel = path.section == 1 && feed.count > 3;
            UICollectionViewLayout *inner = carousel ? [[UICollectionViewCompositionalLayout alloc]
                initWithSectionProvider:^NSCollectionLayoutSection *(NSInteger section, id<NSCollectionLayoutEnvironment> env) {
                    NSCollectionLayoutSize *size = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension absoluteDimension:100]
                        heightDimension:[NSCollectionLayoutDimension absoluteDimension:84]];
                    return [NSCollectionLayoutSection sectionWithGroup:[NSCollectionLayoutGroup horizontalGroupWithLayoutSize:size
                        subitems:@[[NSCollectionLayoutItem itemWithLayoutSize:size]]]];
                }] : [UICollectionViewFlowLayout new];
            UICollectionView *shelf = [[cls alloc] initWithFrame:element.bounds collectionViewLayout:inner];
            shelf.backgroundColor = UIColor.blackColor;
            if (!path.section && feed.firstObject == NSNull.null) {
                UIView *tile = [[UIView alloc] initWithFrame:shelf.bounds];
                tile.accessibilityIdentifier = @"Shortcut.Card.Home";
                [shelf addSubview:tile];
            }
            if (carousel) {
                [shelf registerClass:UICollectionViewCell.class forCellWithReuseIdentifier:@"card"];
                shelf.dataSource = cards;
            }
            [element addSubview:shelf];
            if (!path.section) return cell;
            UIView *heading = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 64)];
            heading.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
            heading.accessibilityIdentifier = @"Components.UI.SectionHeadingHome";
            [shelf addSubview:heading];
            UIButton *button = [[_TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton alloc] initWithFrame:heading.bounds];
            [heading addSubview:button];
            for (NSInteger i = 0; i < 2; i++) {
                UILabel *line = [[UILabel alloc] initWithFrame:CGRectMake(50, i ? 20 : 0, 270, i ? 36 : 18)];
                line.accessibilityIdentifier = @"Encore.Label-internal";
                line.font = [UIFont systemFontOfSize:i ? 22 : 12];
                line.text = feed[path.section][1][i];
                line.tag = i + 1;
                [button addSubview:line];
            }
            if (path.section == 2) {
                UIButton *info = [[UIButton alloc] initWithFrame:CGRectMake(0, 20, 44, 44)];
                info.accessibilityIdentifier = @"Encore.Button.Tertiary";
                [heading addSubview:info];
                UIControl *all = [[UIControl alloc] initWithFrame:info.frame];
                all.accessibilityIdentifier = @"Components.UI.NavigationButtonHome";
                all.accessibilityLabel = @"Show all";
                [all addAction:[UIAction actionWithHandler:^(UIAction *a) { opened = YES; }] forControlEvents:UIControlEventPrimaryActionTriggered];
                [heading addSubview:all];
            }
            return cell;
        }];
    void (^apply)(NSInteger) = ^(NSInteger start) {
        NSDiffableDataSourceSnapshot *snapshot = [NSDiffableDataSourceSnapshot new];
        for (NSInteger i = 0; i < (NSInteger)feed.count; i++) {
            [snapshot appendSectionsWithIdentifiers:@[@(start+i)]];
            [snapshot appendItemsWithIdentifiers:@[@(start+i)]];
        }
        __block BOOL applied = NO;
        [source applySnapshot:snapshot animatingDifferences:NO completion:^{ applied = YES; }];
        waitFor(@"shelf snapshot", ^BOOL{ [list layoutIfNeeded]; return applied && headingButton(list, 2) != nil; });
    };
    void (^expectTop)(NSInteger) = ^(NSInteger section) {
        waitFor([NSString stringWithFormat:@"live Top Picks at %ld", (long)section], ^BOOL{
            [list layoutIfNeeded];
            for (NSInteger i = 1; i <= 2; i++) {
                UIView *button = headingButton(list, i);
                if (!button || SGRHomeInTopPicks(button) != (i == section)) return NO;
                if (SGRHomeSectionCollapsed([list cellForItemAtIndexPath:slot(i)]) ||
                    [layout layoutAttributesForItemAtIndexPath:slot(i)].size.height <= 0) return NO;
                if ((button.superview.alpha == 0) != (aside && i == section)) return NO;
            }
            if (section && !SGHidden(SGRKeyHomeHideShortcuts)) {
                CGRect grid = [layout layoutAttributesForItemAtIndexPath:slot(0)].frame;
                CGRect large = [layout layoutAttributesForItemAtIndexPath:slot(section)].frame;
                if (CGRectGetMaxY(large) > CGRectGetMinY(grid)) return NO;
            }
            return YES;
        });
    };
    apply(0);
    [home viewDidLayoutSubviews];
    expectTop(top ? 1 : 0);
    HARNESS_CHECK(([layout layoutAttributesForItemAtIndexPath:slot(0)].size.height == 0) == SGHidden(SGRKeyHomeHideShortcuts));
    if (focus) {
        UIButton *(^options)(void) = ^UIButton *{
            UIView *button = headingButton(list, 1);
            [button layoutIfNeeded];
            return (id)SGFirstView(button.superview, ^BOOL(UIView *view) {
                return [view isKindOfClass:UIButton.class] && ((UIButton *)view).showsMenuAsPrimaryAction && !view.hidden;
            });
        };
        UIButton *menu = options();
        UIAction *pin = (UIAction *)menu.menu.children.firstObject;
        HARNESS_CHECK([pin.title isEqual:@"Keep at the top"]);
        [pin performWithSender:menu target:nil];
        waitFor(@"the selected shelf offers to unpin", ^BOOL {
            return [options().menu.children.firstObject.title isEqual:@"Use Spotify’s order"];
        });
        HARNESS_CHECK([SGRHomeTopPicksFrom() isEqual:@"First"]);
        UIAction *hideShelf = (UIAction *)options().menu.children.lastObject;
        HARNESS_CHECK([hideShelf.title isEqual:@"Hide shelf"]);
        [hideShelf performWithSender:menu target:nil];
        waitFor(@"pinned shelf collapsed", ^BOOL{
            [list layoutIfNeeded];
            return [layout layoutAttributesForItemAtIndexPath:slot(1)].size.height == 0;
        });
        HARNESS_CHECK(!SGRHomeTopPicksFrom());
        UIMenu *restoreMenu = (UIMenu *)SGRHomeOptionsMenu(list).children.lastObject;
        HARNESS_CHECK([restoreMenu.title isEqual:@"Restore shelf"]);
        UIAction *restoreShelf = (UIAction *)restoreMenu.children.firstObject;
        HARNESS_CHECK([restoreShelf.title isEqual:@"First"]);
        [restoreShelf performWithSender:list target:nil];
        expectTop(1);
        return;
    }
    UIView *button = headingButton(list, 2);
    CGPoint titlePoint = CGPointMake(180, 32);
    if (!SGRHomeLook()) {
        HARNESS_CHECK(!menuAt(button, titlePoint) && !choice(button, use) && !choice(button, reset));
        return;
    }
    [prefs setBool:YES forKey:SGRKeyHomeFollowingButton];
    [prefs setBool:YES forKey:SGRKeyFeaturedReleases];
    SGPrefsChanged();
    following.accessibilityLabel = @"Following";
    selectChip(music, YES);
    [home viewDidLayoutSubviews];
    UIButton *toggle = (id)SGFirstView(home.view, ^BOOL(UIView *view) {
        return [view isKindOfClass:UIButton.class] && [view.accessibilityLabel isEqual:@"Following"];
    });
    HARNESS_CHECK(toggle && !toggle.selected);
    __weak UIControl *target = following;
    UIAction *choose = [UIAction actionWithHandler:^(UIAction *action) { selectChip(target, YES); }];
    [following addAction:choose forControlEvents:UIControlEventPrimaryActionTriggered];
    [toggle sendActionsForControlEvents:UIControlEventPrimaryActionTriggered];
    [toggle sendActionsForControlEvents:UIControlEventPrimaryActionTriggered];
    [home viewDidLayoutSubviews];
    BOOL (^mounted)(void) = ^BOOL {
        return SGFirstView(list, ^BOOL(UIView *v) {
            return [v isKindOfClass:NSClassFromString(@"SGRFollowingShelf")];
        }) != nil;
    };
    HARNESS_CHECK(!toggle.selected && !mounted());
    HARNESS_CHECK(SGRHomeShelfList(button.superview.superview) == list);
    NSArray *mainFeed = feed;
    NSArray *followingFeed = @[@[@"recents", @[]], feed[1], feed[2]];
    NSArray *partial = @[NSNull.null, feed[1], feed[2], @[@"shelf", @[@"", @"Third"]], @[@"shelf", @[@"", @"Fourth"]],
                         @[@"shelf", @[@"", @"Fifth"]], @[@"shelf", @[@"", @"Sixth"]], @[@"shelf", @[@"", @"Seventh"]]];
    for (NSArray *homeFeed in SGHidden(SGRKeyHomeHideShortcuts) ? @[mainFeed] : @[mainFeed, partial]) {
        feed = followingFeed;
        apply(30);
        waitFor(@"Following replaces shortcuts in the same feed", ^BOOL {
            [list layoutIfNeeded];
            return toggle.selected && mounted() && !SGRHomeShelfList(headingButton(list, 2).superview.superview);
        });
        feed = homeFeed;
        apply(40);
        waitFor(@"late shortcuts restore transparent Home without the Following shelf", ^BOOL {
            [list layoutIfNeeded];
            if (toggle.selected || mounted() || SGRHomeShelfList(headingButton(list, 2).superview.superview) != list) return NO;
            for (NSInteger i = SGHidden(SGRKeyHomeHideShortcuts) ? 1 : 0; i <= 2; i++) {
                UIView *section = [list cellForItemAtIndexPath:slot(i)].contentView.subviews.firstObject.subviews.firstObject;
                if (![section.backgroundColor isEqual:UIColor.clearColor]) return NO;
            }
            return YES;
        });
    }
    if (feed == partial) {
        NSIndexPath *last = slot(partial.count - 1);
        [list scrollToItemAtIndexPath:last atScrollPosition:UICollectionViewScrollPositionBottom animated:NO];
        waitFor(@"partial shortcuts grid scrolled away", ^BOOL {
            [list layoutIfNeeded];
            return ![list.indexPathsForVisibleItems containsObject:slot(0)] && [list.indexPathsForVisibleItems containsObject:last];
        });
        __block BOOL resolved = NO;
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        id observer = [center addObserverForName:SGRHomeFilterResolved object:home.view queue:nil usingBlock:^(NSNotification *note) {
            resolved = YES;
        }];
        UICollectionViewCell *cell = [list cellForItemAtIndexPath:last];
        [cell setNeedsLayout];
        [cell layoutIfNeeded];
        waitFor(@"filter resolved with shortcuts offscreen", ^BOOL { return resolved; });
        [center removeObserver:observer];
        UIView *section = cell.contentView.subviews.firstObject.subviews.firstObject;
        HARNESS_CHECK(!toggle.selected && !mounted() && SGRHomeShelfList(section) == list);
        HARNESS_CHECK([section.backgroundColor isEqual:UIColor.clearColor]);
        feed = followingFeed;
        apply(50);
        waitFor(@"Following replaces the scrolled partial snapshot", ^BOOL { return toggle.selected && mounted(); });
        list.contentOffset = CGPointMake(0, -list.adjustedContentInset.top);
    }
    [following removeAction:choose forControlEvents:UIControlEventPrimaryActionTriggered];
    [prefs removeObjectForKey:SGRKeyHomeFollowingButton];
    [prefs removeObjectForKey:SGRKeyFeaturedReleases];
    SGPrefsChanged();
    selectChip(following, NO);
    feed = followingFeed;
    apply(3);
    [home viewDidLayoutSubviews];
    expectTop(top ? 1 : 0);
    button = headingButton(list, 2);
    UIView *info = SGFirstView(button.superview, ^BOOL(UIView *v) { return [v.accessibilityIdentifier isEqual:@"Encore.Button.Tertiary"]; });
    HARNESS_CHECK(info && !menuAt(button, [info convertPoint:CGPointMake(22, 22) toView:button]));
    UIContextMenuConfiguration *config = menuAt(button, titlePoint);
    HARNESS_CHECK(config);
    UIContextMenuActionProvider provider = [config valueForKey:@"actionProvider"];
    NSArray *titles = [provider(@[]).children valueForKey:@"title"];
    HARNESS_CHECK(([titles isEqual:top ? @[use, hide] : @[hide]]));
    HARNESS_CHECK([[button.accessibilityCustomActions valueForKey:@"name"] isEqual:[@[@"Show all"] arrayByAddingObjectsFromArray:titles]]);
    perform(button, @"Show all");
    HARNESS_CHECK(opened);
    UIAccessibilityCustomAction *stale = choice(button, hide);
    CGPoint offset = list.contentOffset;
    list.contentOffset = CGPointMake(0, CGRectGetMaxY([layout layoutAttributesForItemAtIndexPath:slot(2)].frame));
    HARNESS_CHECK(!stale.actionHandler(stale));
    list.contentOffset = offset;
    UILabel *over = (id)[button viewWithTag:1];
    over.text = @"For fans of";
    HARNESS_CHECK(!stale.actionHandler(stale) && !provider(@[]));
    over.hidden = YES;
    HARNESS_CHECK([SGRHomeShelfIdentity(button.superview.superview) isEqual:@"Artist"]);
    over.hidden = NO;
    over.text = @"More like";
    button.superview.accessibilityElementsHidden = YES;
    HARNESS_CHECK(!menuAt(button, titlePoint) && !stale.actionHandler(stale));
    button.superview.accessibilityElementsHidden = NO;
    button.superview.alpha = 0;
    HARNESS_CHECK(!SGRHomeShelfIdentity(button.superview.superview) && !stale.actionHandler(stale));
    button.superview.alpha = 1;
    button.superview.hidden = YES;
    HARNESS_CHECK(!stale.actionHandler(stale));
    button.superview.hidden = NO;
    [button setNeedsLayout];
    selectChip(music, YES);
    selectChip(following, YES);
    [home viewDidLayoutSubviews];
    HARNESS_CHECK(!menuAt(button, titlePoint) && !stale.actionHandler(stale));
    selectChip(following, NO);
    feed = mainFeed;
    apply(6);
    [home viewDidLayoutSubviews];
    expectTop(top ? 1 : 0);
    button = headingButton(list, 2);
    if (top) {
        perform(button, use);
        expectTop(2);
        HARNESS_CHECK([settingsRow(nil).value() isEqual:group] && [[prefs stringForKey:SGRKeyHomeTopPicksFrom] isEqual:group]);
        HARNESS_CHECK([settingsRow(nil).menu containsObject:group] && [prefs dictionaryForKey:SGRKeyHomeShelvesSeen][group]);
        UIMenu *pin = (UIMenu *)SGRHomeOptionsMenu(list).children.firstObject;
        HARNESS_CHECK([pin.title isEqual:@"Choose first shelf"]);
        HARNESS_CHECK([pin.children.lastObject.title isEqual:group] && ((UIAction *)pin.children.lastObject).state == UIMenuElementStateOn);
        SGRHomePinShelf(list, nil);
        expectTop(1);
        SGRHomePinShelf(list, group);
        expectTop(2);
        if (aside) HARNESS_CHECK(!menuAt(headingButton(list, 2), titlePoint));
        else HARNESS_CHECK(!choice(headingButton(list, 2), use) && choice(headingButton(list, 2), reset));
        perform(headingButton(list, 1), reset);
        expectTop(1);
        HARNESS_CHECK([settingsRow(nil).value() isEqual:@"First shelf"] && ![prefs objectForKey:SGRKeyHomeTopPicksFrom]);
        perform(headingButton(list, 2), use);
        expectTop(2);
        feed = @[@[@"shortcuts"], @[@"shelf", @[@"", @"First"]], @[@"shelf", @[@"", @"Today"]]];
        apply(10);
        expectTop(0);
        HARNESS_CHECK(!stale.actionHandler(stale));
        perform(headingButton(list, 2), reset);
        expectTop(1);
    }
    if (!aside) {
        perform(headingButton(list, 2), hide);
        waitFor(@"live hide", ^BOOL{ [list layoutIfNeeded]; return [layout layoutAttributesForItemAtIndexPath:slot(2)].size.height == 0; });
        NSString *name = top ? @"Today" : group;
        SGModRow *row = settingsRow(name);
        HARNESS_CHECK(row.inverted && [prefs boolForKey:row.key]);
        perform(headingButton(list, 1), restore);
        expectTop(top ? 1 : 0);
        HARNESS_CHECK(![prefs boolForKey:row.key]);
        perform(headingButton(list, 2), hide);
        perform(headingButton(list, 1), hide);
        waitFor(@"last shelf hidden", ^BOOL{
            [list layoutIfNeeded];
            return [layout layoutAttributesForItemAtIndexPath:slot(1)].size.height == 0 &&
                [layout layoutAttributesForItemAtIndexPath:slot(2)].size.height == 0;
        });
        SGModRow *bulk = settingsRow(restore);
        HARNESS_CHECK(bulk.visible());
        bulk.action();
        expectTop(top ? 1 : 0);
        HARNESS_CHECK(!bulk.visible() && ![prefs boolForKey:row.key]);
        settingsRow(@"First").storeSwitch(NO);
        waitFor(@"Settings hide", ^BOOL{ [list layoutIfNeeded]; return [layout layoutAttributesForItemAtIndexPath:slot(1)].size.height == 0; });
        settingsRow(@"First").storeSwitch(YES);
        waitFor(@"Settings restore", ^BOOL{
            [list layoutIfNeeded];
            return [layout layoutAttributesForItemAtIndexPath:slot(1)].size.height > 0 && choice(headingButton(list, 1), hide) != nil;
        });
        expectTop(top ? 1 : 0);
    }
    if (aside && !SGHidden(SGRKeyHomeHideShortcuts)) {
        NSMutableArray *longFeed = [feed mutableCopy];
        for (NSInteger i = 3; i < 24; i++)
            [longFeed addObject:@[@"shelf", @[@"", [NSString stringWithFormat:@"Shelf %ld", (long)i]]]];
        feed = longFeed;
        __block NSDictionary *firstHistory;
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        id observer = [center addObserverForName:NSUserDefaultsDidChangeNotification object:prefs queue:nil usingBlock:^(NSNotification *note) {
            if (!NSThread.isMainThread || firstHistory) return;
            NSDictionary *history = [prefs dictionaryForKey:SGRKeyHomeShelvesSeen];
            if (history[@"Shelf 22"] || history[@"Shelf 23"]) firstHistory = history;
        }];
        apply(20);
        expectTop(1);
        [center removeObserver:observer];
        HARNESS_CHECK(firstHistory[@"Shelf 22"] && firstHistory[@"Shelf 23"]);
        HARNESS_CHECK([layout layoutAttributesForItemAtIndexPath:slot(1)].size.height == 268);
        for (NSNumber *offset in @[@720, @256, @0]) {
            list.contentOffset = CGPointMake(0, offset.doubleValue);
            if (offset.integerValue == 720) [layout invalidateLayout];
            [list layoutIfNeeded];
            HARNESS_CHECK(list.contentOffset.y == offset.doubleValue);
            HARNESS_CHECK(list.contentSize.height == 2200);
            HARNESS_CHECK([layout layoutAttributesForItemAtIndexPath:slot(1)].size.height == 268);
        }
        // At zero the inset feed is already scrolled, so UIKit anchors a shelf through the swap.
        CGFloat rest = -list.adjustedContentInset.top;
        list.contentOffset = CGPointMake(0, rest);
        expectTop(1);
        perform(headingButton(list, 2), use);
        expectTop(2);
        HARNESS_CHECK(list.contentOffset.y == rest);
        BOOL (^offscreen)(NSInteger) = ^BOOL(NSInteger section) {
            NSIndexPath *path = slot(section);
            if ([list.indexPathsForVisibleItems containsObject:path]) return NO;
            for (UICollectionViewCell *cell in list.visibleCells)
                if ([[list indexPathForCell:cell] isEqual:path]) return NO;
            return YES;
        };
        __block BOOL scrolled = NO;
        waitFor(@"offscreen first shelf", ^BOOL{
            [list layoutIfNeeded];
            if (!scrolled) {
                // The swap publishes new attributes before UIKit moves the old top cell.
                // Scrolling mid-placement can leave that cell in visibleCells far outside the viewport.
                UICollectionViewCell *first = [list cellForItemAtIndexPath:slot(1)];
                UICollectionViewLayoutAttributes *position = [layout layoutAttributesForItemAtIndexPath:slot(1)];
                if (!first || !position || !CGRectEqualToRect(first.frame, position.frame)) return NO;
                HARNESS_CHECK(list.contentOffset.y == rest);
                scrolled = YES;
                [list scrollToItemAtIndexPath:slot(13) atScrollPosition:UICollectionViewScrollPositionCenteredVertically animated:NO];
                [list layoutIfNeeded];
            }
            return offscreen(1) && choice(headingButton(list, 13), reset) != nil;
        });
        void (^expectOffscreen)(NSInteger, BOOL, NSString *) = ^(NSInteger first, BOOL hidden, NSString *event) {
            waitFor(event, ^BOOL{
                [list layoutIfNeeded];
                CGRect grid = [layout layoutAttributesForItemAtIndexPath:slot(0)].frame;
                CGRect topFrame = [layout layoutAttributesForItemAtIndexPath:slot(first)].frame;
                CGRect unrelated = [layout layoutAttributesForItemAtIndexPath:slot(14)].frame;
                if (topFrame.size.height <= 0 || CGRectGetMaxY(topFrame) > CGRectGetMinY(grid) ||
                    (unrelated.size.height == 0) != hidden) return NO;
                if (![list.indexPathsForVisibleItems containsObject:slot(13)] || !offscreen(first)) return NO;
                for (NSIndexPath *path in list.indexPathsForVisibleItems) {
                    UIView *visible = headingButton(list, path.section);
                    if (!visible || SGRHomeInTopPicks(visible) || visible.superview.alpha != 1 ||
                        [layout layoutAttributesForItemAtIndexPath:path].size.height != 84) return NO;
                }
                return YES;
            });
        };
        perform(headingButton(list, 13), reset);
        expectOffscreen(1, NO, @"reset from deep in the feed");
        perform(headingButton(list, 14), hide);
        expectOffscreen(1, YES, @"unrelated hide preserves offscreen first shelf");
        perform(headingButton(list, 13), restore);
        expectOffscreen(1, NO, @"unrelated restore preserves offscreen first shelf");
        settingsRow(@"First").storeSwitch(NO);
        expectOffscreen(2, NO, @"first eligible shelf advances when hidden");
        settingsRow(@"First").storeSwitch(YES);
        expectOffscreen(1, NO, @"restored first shelf wins without scrolling");
        puts("PASS offscreen first shelf after reset, hide and restore");
    }
    puts("PASS shelf shortcuts");
}
