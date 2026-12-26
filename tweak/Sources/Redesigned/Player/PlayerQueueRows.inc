- (SGRQueueGroup *)groupAt:(NSInteger)section {
    return section >= 0 && section < (NSInteger)_groups.count ? _groups[(NSUInteger)section] : nil;
}

- (SPTPlayerTrack *)trackAt:(NSIndexPath *)path {
    NSArray<SPTPlayerTrack *> *tracks = [self groupAt:path.section].tracks;
    return path.row >= 0 && path.row < (NSInteger)tracks.count ? tracks[(NSUInteger)path.row] : nil;
}

#pragma mark - the list

- (NSInteger)numberOfSectionsInTableView:(UITableView *)table { return (NSInteger)_groups.count; }

// The Music app's heading for `group`, the blend under the first heading of the songs to come.
- (void)configureHeading:(SGRQueueMusicHeader *)header section:(NSInteger)section {
    SGRQueueGroup *group = [self groupAt:section];
    header.title.text = group.title;
    header.subtitle.text = group.subtitle;
    [header.blend setText:(NSUInteger)section == [self firstUpcomingSection] ? _blendText : nil];
    header.isAccessibilityElement = NO;
    header.title.accessibilityTraits = UIAccessibilityTraitHeader;
    [header setActionTitle:group.history && group.tracks.count ? SGL(@"settings.player.queue.clear", @"Clear") : nil];
    __weak typeof(self) weakSelf = self;
    __weak UIButton *button = header.action;
    header.onAction = group.history ? ^{ [weakSelf confirmClearHistoryFrom:button]; } : nil;
    [header setNeedsLayout];
}

- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    SGRQueueGroup *group = [self groupAt:section];
    if (_musicStyle && group.controls) {
        // Only the room: the page draws the toggles over the list where this stands, held at the top once the list has
        // carried them there.
        UITableViewHeaderFooterView *head = [table dequeueReusableHeaderFooterViewWithIdentifier:@"controls"];
        head.backgroundConfiguration = [UIBackgroundConfiguration clearConfiguration];
        return head;
    }
    if (_musicStyle) {
        if (!group.tracks.count) return nil;
        SGRQueueMusicHeader *header = [table dequeueReusableHeaderFooterViewWithIdentifier:@"heading"];
        [self configureHeading:header section:section];
        return header;
    }
    return group.upNext && group.tracks.count ? _upNext : nil;
}

- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section {
    SGRQueueGroup *group = [self groupAt:section];
    if (_musicStyle && group.controls) return self.headHeight + kMusicControlsHeight + kMusicControlsBelow;
    if (_musicStyle) {
        if (!group.tracks.count) return CGFLOAT_MIN;
        static SGRQueueMusicHeader *measure;
        if (!measure) measure = [[SGRQueueMusicHeader alloc] initWithReuseIdentifier:nil];
        [self configureHeading:measure section:section];
        return [measure heightForWidth:table.bounds.size.width];
    }
    return group.upNext && group.tracks.count ? [self upNextHeight] : UITableViewAutomaticDimension;
}

// The Music app's History ends clear of the playing song's thumbnail and title under it: 25 pt from the last cover's
// bottom to the thumbnail's top, measured on its player (iOS 26, 2026-11-26). The row's own kMusicRowPad under the cover is part of that.
static const CGFloat kMusicHistoryGap = 25;

- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section {
    SGRQueueGroup *group = [self groupAt:section];
    if (_musicStyle && group.history && group.tracks.count) return kMusicHistoryGap - kMusicRowPad;
    return table.sectionFooterHeight;
}

- (NSString *)tableView:(UITableView *)table titleForHeaderInSection:(NSInteger)section {
    SGRQueueGroup *group = [self groupAt:section];
    return _musicStyle || group.upNext ? nil : group.title;
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)[self groupAt:section].tracks.count;
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = [table dequeueReusableCellWithIdentifier:@"track"]
        ?: [[SGRQueueTrackCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"track"];
    clearCut(cell);
    cell.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
    SPTPlayerTrack *track = [self trackAt:path];
    NSString *title = track.trackTitle, *artist = track.artistName.length ? track.artistName : nil;
    UIListContentConfiguration *content = [UIListContentConfiguration subtitleCellConfiguration];
    content.secondaryText = artist;
    content.textProperties.color = self.embedded ? SGRPrimary() : UIColor.whiteColor;
    content.textProperties.font = SGCategoryCappedFont(UIFontTextStyleBody, UIFontWeightRegular, UIContentSizeCategoryAccessibilityMedium);
    content.textProperties.numberOfLines = 1;
    content.secondaryTextProperties.color = self.embedded ? SGRSecondary() : SGRStockSecondary();
    content.secondaryTextProperties.font = SGCategoryCappedFont(UIFontTextStyleSubheadline, UIFontWeightRegular, UIContentSizeCategoryAccessibilityMedium);
    content.secondaryTextProperties.numberOfLines = 1;
    content.imageProperties.reservedLayoutSize = CGSizeMake(kCoverSide, kCoverSide);
    content.imageProperties.maximumSize = CGSizeMake(kCoverSide, kCoverSide);
    content.imageProperties.cornerRadius = SGRRadiusThumb;
    if (_musicStyle) {
        // Rows on the player's own background at its margin, as the Music app lays its queue out.
        cell.backgroundColor = UIColor.clearColor;
        // Pressed, the Music app's row takes white at 0.05.
        UIView *pressed = [UIView new];
        pressed.backgroundColor = [UIColor colorWithWhite:1 alpha:SGRIncreaseContrast() ? 0.16 : 0.05];
        cell.selectedBackgroundView = pressed;
        content.imageProperties.reservedLayoutSize = CGSizeMake(kMusicCoverSide, kMusicCoverSide);
        content.imageProperties.maximumSize = CGSizeMake(kMusicCoverSide, kMusicCoverSide);
        content.imageProperties.cornerRadius = kMusicCoverRadius;
        content.imageToTextPadding = kMusicCoverGap;
        // The Music app's titles stand 2 pt apart (its cell's stack spacing, scaled with the text size).
        content.textToSecondaryTextVerticalPadding = [UIFontMetrics.defaultMetrics scaledValueForValue:2 compatibleWithTraitCollection:cell.traitCollection];
        content.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(kMusicRowPad, SGRPlayerSideMargin, kMusicRowPad, SGRPlayerSideMargin);
        // Its cell's title is Body and the artist under it Footnote, in the secondary label color, both with tight leading.
        content.textProperties.font = tightFont(UIFontTextStyleBody);
        content.secondaryTextProperties.font = tightFont(UIFontTextStyleFootnote);
        // The grip stands at the player's margin, under the toggles' trailing edge, as the Music app's does, rather
        // than at the table's own margin nearer the edge.
        cell.preservesSuperviewLayoutMargins = NO;
        cell.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(0, SGRPlayerSideMargin, 0, SGRPlayerSideMargin);
    }
    if (SGCurrentVisualMode()) content.imageProperties.cornerRadius = SGRModeCoverRadius(_musicStyle ? kMusicCoverSide : kCoverSide);
    cell.showsReorderControl = _musicStyle && !_query.length;
    [self setTitleIn:content cell:cell track:track shown:shownBadge(track)];
    cell.contentConfiguration = content;
    [self repaintCell:cell atPath:path];
    cell.isAccessibilityElement = YES;
    cell.accessibilityLabel = artist ? [NSString stringWithFormat:@"%@, %@", title, artist] : title;
    SGRQueueGroup *group = [self groupAt:path.section];
    BOOL playable = group.upcoming || ([self canReplay:group] && [self replayable:track back:NULL]);
    cell.accessibilityTraits = playable ? UIAccessibilityTraitButton : UIAccessibilityTraitStaticText;
    cell.selectionStyle = playable ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
    return cell;
}

- (void)tableView:(UITableView *)table willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)path {
    // A row coming on screen under what is held at the top is hidden from its first frame.
    if (cell != _lifted) cutUnder(cell, table, _cut);
    // A prepared cell can return without another cellForRow: (even after its download failed).
    SPTPlayerTrack *track = [self trackAt:path];
    UIListContentConfiguration *content = (id)cell.contentConfiguration;
    if (![content isKindOfClass:UIListContentConfiguration.class]) return;
    SGRExplicitBadgeStyle shown = shownBadge(track);
    BOOL titleChanged = ![objc_getAssociatedObject(cell, &kCellBadgeKey) isEqual:@(shown)];
    if (titleChanged) {
        [self setTitleIn:content cell:cell track:track shown:shown];
        cell.contentConfiguration = content;
    }
    [self repaintCell:cell atPath:path];
}
