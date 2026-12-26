#pragma mark - the covers

// What a row shows until its cover is in, or for a track without one: the shape the cover takes, faintly.
static UIImage *coverPlaceholder(void) {
    static UIImage *placeholder;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        CGSize size = CGSizeMake(kCoverSide, kCoverSide);
        placeholder = [[[UIGraphicsImageRenderer alloc] initWithSize:size] imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [[UIColor colorWithWhite:1 alpha:0.12] setFill];
            UIRectFill((CGRect){CGPointZero, size});
        }];
    });
    return placeholder;
}

- (void)reconcileArtwork:(SPTPlayerState *)state repaint:(BOOL)repaint {
    if (_reordering || _finishingDrop) return;
    NSMutableDictionary *reported = [NSMutableDictionary dictionary];
    NSCountedSet *rowKeys = [NSCountedSet set];
    if (SGAlbumCoverHasStills()) {
        NSArray *tracks = [SGPlayerUpcomingTracks(state, NSUIntegerMax) arrayByAddingObjectsFromArray:queueTracks(statePast(state), NSUIntegerMax, YES)];
        if (state.track) tracks = [tracks arrayByAddingObject:state.track];
        NSCountedSet *counts = [NSCountedSet set];
        for (SPTPlayerTrack *track in tracks) {
            NSString *uri = SGURIString(track.URI);
            if (!uri.length) continue;
            for (NSString *key in @[uri, historyKey(track)]) {
                [counts addObject:key];
                if ([counts countForObject:key] == 1) reported[key] = track;
                else [reported removeObjectForKey:key];
            }
        }
        id<SGRQueueSnapshot> snapshot = _snapshot;
        NSArray *rows;
        if (snapshot) {
            rows = [queueTracks(snapshot.nextTracks, NSUIntegerMax, NO) arrayByAddingObjectsFromArray:queueTracks(snapshot.prevTracks, NSUIntegerMax, YES)];
            if (snapshot.track) rows = [rows arrayByAddingObject:snapshot.track];
        } else {
            NSMutableArray *shown = [NSMutableArray array];
            for (SGRQueueGroup *group in _groups) [shown addObjectsFromArray:group.tracks];
            rows = shown;
        }
        for (SPTPlayerTrack *track in rows) {
            NSString *uri = SGURIString(track.URI);
            if (uri.length) { [rowKeys addObject:uri]; [rowKeys addObject:historyKey(track)]; }
        }
    }
    NSMutableDictionary *next = [NSMutableDictionary dictionary];
    NSMutableSet *sources = [NSMutableSet set];
    [_groups enumerateObjectsUsingBlock:^(SGRQueueGroup *group, NSUInteger section, BOOL *stop) {
      [group.tracks enumerateObjectsUsingBlock:^(SPTPlayerTrack *track, NSUInteger row, BOOL *end) {
        NSIndexPath *path = [NSIndexPath indexPathForRow:row inSection:section];
        NSString *uid = queueValue(track, @"UID");
        NSString *key = [uid isKindOfClass:NSString.class] && uid.length ? historyKey(track) : SGURIString(track.URI);
        NSString *album = (key.length && [rowKeys countForObject:key] == 1 ? SGTrackAlbumURI(reported[key]) : nil) ?: SGTrackAlbumURI(track);
        NSURL *url = SGRPlayerTrackCoverURL(track, album, YES);
        NSArray *sourceSize = url ? @[url.absoluteString, @(self->_musicStyle ? kMusicCoverSide : kCoverSide)] : nil;
        SGRQueueArtwork *descriptor = self->_descriptors[path];
        if (descriptor.occurrence != track || !(descriptor.album == album || [album isEqual:descriptor.album]) ||
            !(descriptor.sourceSize == sourceSize || [sourceSize isEqual:descriptor.sourceSize])) {
            descriptor = [SGRQueueArtwork new];
            descriptor.path = path; descriptor.occurrence = track; descriptor.album = album; descriptor.sourceSize = sourceSize;
        }
        next[path] = descriptor;
        if (sourceSize) [sources addObject:sourceSize];
      }];
    }];
    _descriptors = next;
    [self stopCoversExcept:sources];
    if (!repaint) return;
    for (NSIndexPath *path in self.tableView.indexPathsForVisibleRows) {
        UITableViewCell *cell = [self.tableView cellForRowAtIndexPath:path];
        SGRQueueArtwork *old = objc_getAssociatedObject(cell, &kCellArtwork);
        if (old != next[path]) [self repaintCell:cell atPath:path];
    }
}

- (UIImage *)coverOf:(SGRQueueArtwork *)descriptor forCell:(UITableViewCell *)cell {
    NSArray *key = descriptor.sourceSize;
    if (!key) return nil;
    UIImage *cover = [_covers objectForKey:key];
    if (cover) return cover;
    if (![self queueIsVisible]) return nil;
    SGRQueueCoverRequest *request = _coming[key];
    if (request) { [request.cells setObject:descriptor forKey:cell]; return nil; }
    // Only the read retains a leased still URL, not a recycled cell's descriptor.
    NSURL *url = SGRPlayerTrackCoverURL(descriptor.occurrence, descriptor.album, YES);
    if (![url.absoluteString isEqual:key.firstObject]) return nil;
    request = [SGRQueueCoverRequest new];
    request.cells = [NSMapTable weakToStrongObjectsMapTable];
    [request.cells setObject:descriptor forKey:cell];
    _coming[key] = request;
    __weak SGRQueueCoverRequest *weakRequest = request;
    __weak typeof(self) weakSelf = self;
    request.progress = SGRLoadTrackCover(url, ^(UIImage *image) {
        typeof(self) self = weakSelf;
        SGRQueueCoverRequest *finished = weakRequest;
        if (!self || !finished || self->_coming[key] != finished) return;
        [self->_coming removeObjectForKey:key];
        if (!image) return;
        for (UITableViewCell *target in finished.cells) {
            SGRQueueArtwork *bound = [finished.cells objectForKey:target];
            if (objc_getAssociatedObject(target, &kCellArtwork) != bound ||
                self->_descriptors[bound.path] != bound) continue;
            [self->_covers setObject:image forKey:key];
            if (self->_reordering || ![self queueIsVisible]) continue;
            NSIndexPath *path = [self.tableView indexPathForCell:target];
            if ([path isEqual:bound.path] && [self trackAt:path] == bound.occurrence) [self repaintCell:target atPath:path];
        }
    });
    return nil;
}

// Cancels the covers on their way for every track but those in `kept` (all of them for nil).
- (void)stopCoversExcept:(NSSet *)kept {
    for (NSArray *uri in _coming.allKeys) {
        if ([kept containsObject:uri]) continue;
        [_coming[uri].progress cancel];
        [_coming removeObjectForKey:uri];
    }
}

static UIImageView *guideImage(UIView *view, UILayoutGuide *guide) {
    if ([view isKindOfClass:UIImageView.class] &&
        CGRectEqualToRect([view convertRect:view.bounds toView:guide.owningView], guide.layoutFrame)) return (id)view;
    for (UIView *child in view.subviews) {
        UIImageView *image = guideImage(child, guide);
        if (image) return image;
    }
    return nil;
}
- (void)bindMotionCell:(SGRQueueTrackCell *)cell {
    SGRQueueArtwork *descriptor = objc_getAssociatedObject(cell, &kCellArtwork);
    UILayoutGuide *guide = cell.artGuide;
    UIImageView *image = descriptor ? guideImage(guide.owningView, guide) : nil;
    NSString *trackURI = SGURIString(descriptor.occurrence.URI);
    __weak typeof(self) weakController = self;
    __weak SGRQueueTrackCell *weakCell = cell;
    __weak UIImageView *weakImage = image;
    CGFloat radius = SGCurrentVisualMode() ? SGRModeCoverRadius(image.bounds.size.width) : SGRRadiusThumb;
    [SGRExtraCovers() bind:cell parent:image frame:image.bounds radius:radius album:descriptor.album
        occurrence:trackURI.length ? @[descriptor, trackURI] : nil bar:NO valid:^BOOL {
            SGRPlayerQueueController *c = weakController;
            SGRQueueTrackCell *row = weakCell;
            NSIndexPath *path = descriptor.path;
            return c && row.motionSheet == c && [weakImage isDescendantOfView:row.contentView] &&
                [c queueIsVisible] &&
                c->_descriptors[path] == descriptor && objc_getAssociatedObject(row, &kCellArtwork) == descriptor &&
                [[c.tableView indexPathForCell:row] isEqual:path] && [c trackAt:path] == descriptor.occurrence &&
                [trackURI isEqual:SGURIString(descriptor.occurrence.URI)];
        }];
}
- (void)repaintCell:(UITableViewCell *)cell atPath:(NSIndexPath *)path {
    if (!cell) return;
    SGRQueueTrackCell *trackCell = (SGRQueueTrackCell *)cell;
    trackCell.currentOccurrence = [self groupAt:path.section].nowPlaying ? [self trackAt:path] : nil;
    if (trackCell.currentOccurrence) SGRWatchBarsRow(cell, SGRBarsQueue);
    else SGRForgetBarsRow(cell, SGRBarsQueue);
    [trackCell updateBars];
    UIListContentConfiguration *content = (id)cell.contentConfiguration;
    if (![content isKindOfClass:UIListContentConfiguration.class]) return;
    SGRQueueArtwork *descriptor = _descriptors[path];
    trackCell.motionSheet = _fromBar && !_embedded ? self : nil;
    UIImage *image;
    if (_reordering || _finishingDrop) {
        if (content.image) return;
        image = descriptor.occurrence == [self trackAt:path] && descriptor.sourceSize ? [_covers objectForKey:descriptor.sourceSize] : nil;
    } else {
        objc_setAssociatedObject(cell, &kCellArtwork, descriptor, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        image = [self coverOf:descriptor forCell:cell];
    }
    image = image ?: coverPlaceholder();
    if (content.image != image) {
        content.image = image;
        cell.contentConfiguration = content;
    }
    if (trackCell.motionSheet && [SGRExtraCovers() watch:cell]) [self bindMotionCell:trackCell];
}

- (void)repaintVisibleArtwork {
    for (NSIndexPath *path in self.tableView.indexPathsForVisibleRows) {
        [self repaintCell:[self.tableView cellForRowAtIndexPath:path] atPath:path];
    }
}

- (void)coversChanged:(NSNotification *)note {
    if ([note.userInfo[SGAlbumCoverChangeKindKey] isEqual:SGAlbumCoverChangeKeys]) return;
    if (![self queueIsVisible]) { _signature = nil; _needsSync = YES; return; }
    [self reconcileArtwork:SGPlayerState() repaint:YES];
}
