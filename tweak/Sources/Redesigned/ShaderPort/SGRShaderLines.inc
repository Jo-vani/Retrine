// Portions adapted from SpyGdev/Clover, commit 3c1fc529d5a4b653ba562360229e7c3407057da1 (GPL-3.0).
static CGRect presentedLine(UIView *row, CALayer *scroll) {
    CALayer *layer = row.layer.presentationLayer ?: row.layer;
    return CGRectOffset(layer.frame, -scroll.bounds.origin.x, -scroll.bounds.origin.y);
}

- (void)setHidden:(BOOL)hidden {
    BOOL changed = self.hidden != hidden;
    [super setHidden:hidden];
    if (changed) SGPortLyricsChanged(self);
}

// The karaoke clock already follows springs and deceleration, then parks when they settle.
- (void)sg_syncShaderGeometry {
    SGRShaderLyricsState *state = _shaderState;
    if (!state.paused) return;
    if (state.shownCount == _shown.count && state.browsing == _browsing) {
        CALayer *scroll = _scroll.layer.presentationLayer ?: _scroll.layer;
        BOOL moved = NO;
        for (NSNumber *key in _shown) {
            UIView *row = _shown[key];
            SGRShaderAtlas *entry = [state.atlases objectForKey:row];
            CGRect rect = presentedLine(row, scroll);
            if (entry ? !CGRectEqualToRect(entry.presentedRect, rect) : CGRectIntersectsRect(self.bounds, rect)) {
                moved = YES;
                break;
            }
        }
        if (!moved) return;
    }
    SGPortLyricsChanged(self);
}

- (void)sg_restoreWords {
    for (UIView *glyphs in _shaderState.hidden) {
        if (glyphs.layer.mask == [_shaderState.hidden objectForKey:glyphs]) glyphs.layer.mask = nil;
    }
    _shaderState = nil;
}

- (UIView *)sg_shaderCanvas {
    return self.sizePlace == SGRLyricsPlacePlayer ? SGRPlayerField() : self.shaderCanvas;
}

- (CAGradientLayer *)sg_shaderFade {
    return _fade;
}

- (NSArray<SGPortLine *> *)sg_shaderLines:(SGPortShader *)shader device:(id<MTLDevice>)device frame:(SGPortFrame *)frame {
    SGRShaderLyricsState *state = _shaderState;
    if (state.shader != shader) {
        [self sg_restoreWords];
        _shaderState = state = [SGRShaderLyricsState new];
        state.shader = shader;
        state.page = self;
        state.atlases = [NSMapTable weakToStrongObjectsMapTable];
        state.hidden = [NSMapTable weakToStrongObjectsMapTable];
    }
    NSInteger ms = SGKaraokePositionMs();
    state.paused = !frame->playing;
    state.browsing = _browsing;
    state.shownCount = _shown.count;
    frame->lineCount = _lines.count;
    frame->focusLine = _focus;
    frame->inBreak = _openBreak >= 0;
    frame->em = _fontSize;
    frame->margin = _margin;
    frame->anchor = [self restingAnchor];
    frame->timing = _plain ? 0 : _lines.firstObject.timing == SGKaraokeTimingWords ? 2 : 1;
    BOOL live = shader.bundledLyricVisualiser && !frame->reduceMotion;
    BOOL moving = _scroll.dragging || _scroll.decelerating;
    if (!_plain && ms >= 0) {
        double position = ms - SGKaraokeDelayMs();
        if (live) position = SGPortLyricPosition(position, _clock, _clockTime, frame->displayTarget,
                                                frame->rate, _stillSince != 0, _seekAt != 0);
        frame->position = position * .001;
    }
    NSMutableArray<SGPortLine *> *result = [NSMutableArray array];
    CALayer *scrollLayer = _scroll.layer.presentationLayer ?: _scroll.layer;
    CGFloat height = self.bounds.size.height;
    NSArray<NSNumber *> *stops = _fade.locations;
    CGFloat top = height * stops[0].doubleValue, opaqueTop = height * stops[1].doubleValue;
    CGFloat bottom = height * stops[3].doubleValue, opaqueBottom = height * stops[2].doubleValue;
    for (NSNumber *key in [_shown.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
        NSUInteger index = key.unsignedIntegerValue;
        SGRKaraokeLineView *row = _shown[key];
        if (index >= _lines.count) continue;
        SGKaraokeLine *line = row.line;
        CGRect rect = presentedLine(row, scrollLayer);
        SGRShaderAtlas *entry = [state.atlases objectForKey:row];
        if (state.paused) entry.presentedRect = rect;
        if (!CGRectIntersectsRect(CGRectInset(self.bounds, 0, -height * .25), rect)) continue;
        if (entry && (entry.line != line || !CGSizeEqualToSize(entry.size, row.bounds.size) ||
                      entry.em != frame->em || entry.scale != frame->scale || entry.estimate != _sweepsEstimates ||
                      (entry.layout != state.layout && (entry.failed || !matchesLayout(entry, row.lyricWords, line))))) {
            [state.atlases removeObjectForKey:row];
            entry = nil;
        }
        entry.layout = state.layout;
        SGPortLine *atlas = entry.texture;
        if (!entry) {
            prepareAtlas(state, row, row.lyricWords, line, device, frame->em, frame->scale, _sweepsEstimates);
            [state.atlases objectForKey:row].presentedRect = rect;
        }
        for (UIView *glyphs in row.lyricGlyphs) {
            if (atlas && !glyphs.layer.mask) {
                CALayer *mask = [CALayer layer];
                [state.hidden setObject:mask forKey:glyphs];
                glyphs.layer.mask = mask;
            } else if (!atlas) {
                CALayer *mask = [state.hidden objectForKey:glyphs];
                if (mask && glyphs.layer.mask == mask) glyphs.layer.mask = nil;
                if (mask) [state.hidden removeObjectForKey:glyphs];
            }
        }
        if (!atlas) continue;
        SGPortLineRecord record = atlas.record;
        record.rect = (simd_float4){rect.origin.x, rect.origin.y, rect.size.width, rect.size.height};
        record.scale = rect.size.width / MAX(1, row.bounds.size.width);
        record.index = index;
        record.distance = _plain ? 0 : (NSInteger)index - frame->focusLine;
        record.singing = _plain || (frame->position * 1000 >= line.start && frame->position * 1000 < line.end);
        record.opacity = _plain || _browsing || record.singing ? 1 : .55;
        // Peak visibility across the row. Coincident stops are hard cuts, not ramps.
        CGFloat y = CGRectGetMinY(rect), endY = CGRectGetMaxY(rect);
        if (endY <= top || y >= bottom || bottom <= top) record.fade = 0;
        else if (endY < opaqueTop) record.fade = (endY - top) / (opaqueTop - top);
        else if (y > opaqueBottom) record.fade = (bottom - y) / (bottom - opaqueBottom);
        else record.fade = 1;
        record.start = line.start * .001;
        record.end = MAX(line.end, line.start + 1) * .001;
        record.sungEnd = SGKaraokeSungEnd(line) * .001;
        record.prevEnd = index > 0 ? _lines[index - 1].end * .001 : 0;
        record.nextStart = index + 1 < _lines.count ? _lines[index + 1].start * .001 : record.end;
        record.blur = row.blur;
        if (record.align != .5) record.align = row.right;
        record.side = line.align;
        record.lineTiming = line.timing == SGKaraokeTimingWords ? 2 : _plain ? 0 : 1;
        record.seed = ((line.start * 2654435761u + index) & 0xffff) / 65536.f;
        if (live && !_plain)
            moving |= SGPortLyricMoving(frame->position - record.start, record.end - record.start,
                line.timing == SGKaraokeTimingWords || (line.timing == SGKaraokeTimingLine && _sweepsEstimates));
        atlas.record = record;
        [atlas updateAt:_plain ? 0 : frame->position];
        [result addObject:atlas];
    }
    if (live && moving) frame->lyricHz = MIN(60.f, lyricsFrameRate().preferred);
    return result;
}
