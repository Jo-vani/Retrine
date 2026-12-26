#import "BarSwipe.h"
#import "Shared/AnimatedArtwork/SGAlbumCovers.h"
#import "Shared/SGMediaClock.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Redesigned/Kit/SGRBridges.h"
#import "Redesigned/Player/PlayerTrackMotion.h"
#import "Shared/Haptics/Haptics.h"
#import "Shared/Player/SGLastTrack.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/PlayerEvents.h"

static const CGFloat kPageMidpoint = 0.5;

typedef struct {
    UIImage *hostImage, *picture;
    NSString *albumURI;
} SGRBarPicture;

typedef struct {
    SGRBarPicture cover;
    SGRBarLabels labels;
} SGRBarPresentation;

static BOOL barDepth(void) {
    return SGEnabled(SGRKeyBarTrackDepth) && !SGRReduceMotion() && !SGPlayerTransitionEnds();
}

static BOOL singleBarCover(UIView *view, UIImageView **host) {
    if (view.hidden || view.alpha <= 0) return YES;
    if ([view isKindOfClass:UIImageView.class]) {
        if (*host) return NO;
        *host = (UIImageView *)view;
    } else {
        // The bridge's current still covers Encore as a sibling, not a custom poster inside the native image.
        UIView *front = view.subviews.lastObject;
        if ([front conformsToProtocol:@protocol(SGAlbumCoverPresentation)] && !front.hidden && front.alpha > 0)
            return singleBarCover(front, host);
    }
    for (UIView *child in view.subviews) {
        if ([child conformsToProtocol:@protocol(SGAlbumCoverPresentation)]) continue;
        if (!singleBarCover(child, host)) return NO;
    }
    return YES;
}

@implementation SGRBarSwipe {
    __weak UIScrollView *_pager;
    __weak UIView *_artwork;
    CADisplayLink *_link;
    CGFloat _startX, _pageWidth, _lastOffsetX, _lastDrag;
    NSInteger _armed;
    BOOL _released, _blocked, _coasting, _replaced;
    CFTimeInterval _settlingSince, _settleDuration, _handoffDeadline;
    CGFloat _progress, _target, _rendered;
    CGFloat _velocity;
    SGRMotionTiming _spring;
    SGRTrackChange *_change;
    NSString *_playing;
    SPTPlayerTrack *_shownTrack;
    SGRBarPresentation _accepted;
    SGRTrackContent _waiting;
    NSMutableArray<NSString *> *_expected;
    SPTPlayerTrack *_destination, *_current, *_next, *_previous;
    UIView *_clip, *_outgoing;
    UIImageView *_forward, *_back, *_pending;
    UIView *_textClip, *_outgoingText, *_forwardText, *_backText;
    CALayer *_mask, *_textMask;
    NSUInteger _generation;
}

- (UIView *)preview { return _clip ?: _change.oldCover; }
- (UIView *)metadataPreview { return _textClip ?: _change.oldText; }

- (UIImageView *)visibleCover {
    UIImageView *host = nil;
    return singleBarCover(_artwork, &host) ? host : nil;
}

- (UIImage *)ownedPicture:(SPTPlayerTrack *)track {
    UIImageView *host = [self visibleCover];
    if (!track || !host || [self ownershipOf:host forTrack:track] != SGRBarCoverOwned) return nil;
    return SGRTrackVisiblePicture(host, track);
}

- (SGRTrackContent)samplePresentationFrom:(SGRBarPresentation)old preview:(UIView *)preview {
    SPTPlayerTrack *track = _shownTrack;
    UIImageView *host = [self visibleCover];
    UIImage *picture = host ? SGRTrackVisiblePicture(host, track) : nil;
    BOOL cover = NO;
    if (picture) {
        SGRBarCoverOwnership ownership = [self ownershipOf:host forTrack:track];
        NSString *album = SGTrackAlbumURI(track);
        BOOL sameImage = host.image == old.cover.hostImage;
        BOOL verified = ownership == SGRBarCoverOwned ||
            (sameImage && old.cover.albumURI.length && [old.cover.albumURI isEqual:album]);
        cover = verified || (!sameImage && (ownership == SGRBarCoverUntagged || ownership == SGRBarCoverAwaitingKeys));
        if (verified || (cover && _waiting.cover)) {
            _accepted.cover = (SGRBarPicture){host.image, picture, verified ? [album copy] : nil};
            _waiting.cover = NO;
        }
    }
    SGRBarLabels live = SGRBarRenderedLabels(_pager);
    BOOL changed = old.labels.title && (![live.title isEqual:old.labels.title] ||
                                        ![live.artists isEqual:old.labels.artists]);
    BOOL text = live.title.length && (changed || (!preview && !old.labels.title) ||
                                      (preview && SGRBarShowsPreview(_pager, preview)));
    if (text && _waiting.text) {
        _accepted.labels = (SGRBarLabels){[live.title copy], [live.artists copy]};
        _waiting.text = NO;
    } else [self acceptCredits:live];
    return (SGRTrackContent){cover, text};
}

- (void)refreshCredits {
    [self acceptCredits:SGRBarRenderedLabels(_pager)];
}

- (void)acceptCredits:(SGRBarLabels)live {
    if (_waiting.text || !_accepted.labels.title || _expected || _pager.dragging || _pager.decelerating) return;
    if (![live.title isEqual:_accepted.labels.title] || [live.artists isEqual:_accepted.labels.artists]) return;
    // The pager may already show a different artist on a same-title successor.
    SGRBarLabels expected = SGRBarTrackLabels(_shownTrack);
    NSString *primary = _shownTrack.artistName;
    BOOL extended = primary.length && ([live.artists hasPrefix:[primary stringByAppendingString:@", "]] ||
                                       [live.artists hasPrefix:[primary stringByAppendingString:@" & "]]);
    if ([live.artists isEqual:expected.artists] || extended)
        _accepted.labels.artists = [live.artists copy];
}

- (void)remember:(SPTPlayerTrack *)track {
    if (![_playing isEqual:SGRTrackQueueID(track)]) return;
    if (![_playing isEqual:SGRTrackQueueID(_shownTrack)]) _waiting = (SGRTrackContent){YES, YES};
    _shownTrack = track;
    if (_change.oldCover || _pager.dragging || _pager.decelerating || (_expected && !_handoffDeadline)) return;
    UIView *preview = _waiting.text && _accepted.labels.title ?
        SGRBarPreviewText(track, _pager, _pager.contentOffset.x) : nil;
    [self samplePresentationFrom:_accepted preview:preview];
}

- (void)clearGesture {
    _handoffDeadline = 0;
    _released = _blocked = _coasting = _replaced = NO;
    _settlingSince = 0;
    _velocity = 0;
    _spring = (SGRMotionTiming){0};
    _progress = _target = _rendered = 0;
    _armed = 0;
}

- (void)stopFollowing {
    [_link invalidate];
    _link = nil;
    _current = _previous = _next = nil;
}

- (void)releaseMetadata {
    [_textClip removeFromSuperview];
    if (_textMask && _pager.layer.mask == _textMask) _pager.layer.mask = nil;
    _textClip = _outgoingText = _forwardText = _backText = nil;
    _textMask = nil;
}

- (void)reset {
    ++_generation;
    [self clearGesture];
    [_change cancel];
    _change = nil;
    SGRTrackMotion(nil, nil, NO);
    [self stopFollowing];
    [self releaseMetadata];
    [_clip removeFromSuperview];
    if (_mask && _artwork.layer.mask == _mask) _artwork.layer.mask = nil;
    _clip = _outgoing = nil;
    _forward = _back = _pending = nil;
    _mask = nil;
    _destination = nil;
    _expected = nil;
}

- (void)followPager:(UIScrollView *)pager artwork:(UIView *)artwork {
    if (_pager != pager) {
        [self reset];
        [_pager.panGestureRecognizer removeTarget:self action:@selector(panned:)];
        _pager = pager;
        _playing = SGRTrackQueueID(SGPlayerState().track);
        _shownTrack = nil;
        _accepted = (SGRBarPresentation){0};
        [pager.panGestureRecognizer addTarget:self action:@selector(panned:)];
    }
    if (_artwork != artwork || (_clip && _clip.superview != artwork.superview)) {
        [self reset];
        if (_artwork != artwork) {
            _accepted.cover = (SGRBarPicture){0};
            _waiting.cover = YES;
        }
        _artwork = artwork;
    }
    if (_clip) [self placePreview];
    [self refreshArtwork];
}

- (void)placePreview {
    _clip.frame = _artwork.frame;
    _clip.layer.cornerRadius = SGRBarDisplayedRadius(_artwork);
    _clip.layer.cornerCurve = _artwork.layer.cornerCurve;
    if (_handoffDeadline) {
        _outgoing.frame = _clip.bounds;
        _pending.frame = _clip.bounds;
    }
}

- (void)trackChanged:(SPTPlayerTrack *)track visible:(BOOL)visible {
    NSString *identity = SGRTrackQueueID(track);
    if (!visible) [_change cancel];
    if (_expected) {
        if (visible) [self reconcile:track];
        else {
            _playing = identity;
            [self reset];
        }
        [self remember:track];
        return;
    }
    if ([_playing isEqual:identity]) {
        [self remember:track];
        return;
    }
    BOOL changed = _playing && identity;
    NSString *origin = _playing;
    SPTPlayerTrack *old = _shownTrack;
    SGRBarPresentation frozen = _accepted;
    _playing = identity;
    [self reset];
    _shownTrack = track;
    _waiting = (SGRTrackContent){YES, YES};
    if (changed && visible && _pager.window && !_pager.dragging && !_pager.decelerating)
        [self animateFrom:origin track:old presentation:frozen];
    if (!_change) [self remember:track];
}

- (void)animateFrom:(NSString *)origin track:(SPTPlayerTrack *)old presentation:(SGRBarPresentation)frozen {
    if (@available(iOS 17.4, *)) if (_pager.scrollAnimating) return;
    if (!SGEnabled(SGRKeyBarTrackDepth)) {
        SGRTrackMotion(_artwork, _pager, NO);
        return;
    }
    if (!barDepth() || _artwork.layer.mask || _pager.layer.mask) return;
    UIImageView *leaving = [[UIImageView alloc] initWithImage:frozen.cover.picture];
    leaving.contentMode = UIViewContentModeScaleAspectFill;
    leaving.clipsToBounds = YES;
    leaving.layer.cornerRadius = SGRBarDisplayedRadius(_artwork);
    leaving.layer.cornerCurve = _artwork.layer.cornerCurve;
    UIView *newText = SGRBarPreviewText(_shownTrack, _pager, _pager.contentOffset.x);
    if (!newText) return;
    UIView *oldText = frozen.labels.title ? SGRBarLeavingText(_pager, frozen.labels) :
        SGRBarPreviewText(old, _pager, _pager.contentOffset.x);
    __weak UIScrollView *pager = _pager;
    __weak SGRBarSwipe *owner = self;
    CGFloat width = pager.bounds.size.width;
    _change = [[SGRTrackChange alloc] initWithCover:_artwork metadata:pager width:width
        backwards:SGRTrackWentBack(origin, SGPlayerState()) leavingCover:leaving text:oldText whileValid:^BOOL {
        return barDepth() && pager.bounds.size.width == width && !pager.dragging && !pager.decelerating;
    } arriving:^SGRTrackContent {
        SGRBarSwipe *bar = owner;
        if (!bar) return (SGRTrackContent){YES, YES};
        return [bar samplePresentationFrom:frozen preview:newText];
    }];
}

- (void)showPendingCover {
    if (!_pending.image) return;
    if (_outgoing != _pending) [_outgoing removeFromSuperview];
    _outgoing = _pending;
    _pending = nil;
}

- (UIImageView *)preview:(SPTPlayerTrack *)track {
    UIImageView *picture = [[UIImageView alloc] initWithFrame:_clip.bounds];
    picture.contentMode = UIViewContentModeScaleAspectFill;
    picture.clipsToBounds = YES;
    [_clip addSubview:picture];
    SGShownTrack *shown = SGShownTrackUpcoming(track);
    if (!shown) return picture;
    __weak UIImageView *target = picture;
    NSUInteger generation = _generation;
    SGShownTrackArtwork(shown, ^(UIImage *image) {
        if (generation != self->_generation || !image || target.image) return;
        target.image = image;
        if (target == self->_pending) {
            target.frame = self->_outgoing.frame;
            [self showPendingCover];
        }
    });
    return picture;
}

- (void)followFrames {
    if (_link) return;
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(sample:)];
    [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}

- (void)refreshArtwork {
    SPTPlayerTrack *track = SGPlayerState().track;
    if (_expected) [self reconcile:track];
    [self remember:track];
}

- (void)reconcile:(SPTPlayerTrack *)track {
    if (!_artwork.window || !_pager.window || (_clip && !_clip.window)) {
        [self reset];
        return;
    }
    NSString *identity = SGRTrackQueueID(track);
    if (identity && ![_playing isEqual:identity]) {
        NSUInteger index = [_expected indexOfObject:identity];
        if (index != NSNotFound) {
            [_expected removeObjectsInRange:NSMakeRange(0, index + 1)];
        } else {
            // The native skip may report before the pager has finished settling.
            NSInteger page = _settlingSince ? _target : _rendered > 0 ? 1 : _rendered < 0 ? -1 : 0;
            SPTPlayerTrack *candidate = page > 0 ? _next : _previous;
            if (!_clip) {
                _playing = identity;
                [self reset];
                return;
            }
            if (!_handoffDeadline && page && [SGRTrackQueueID(candidate) isEqual:identity]) {
                // The player has committed even if a layout change interrupts the remaining spring.
                if (barDepth()) {
                    [_expected removeAllObjects];
                    _playing = identity;
                    return;
                }
                [self keepPage:page];
            } else {
                ++_generation;
                _replaced = barDepth();
                if (!_replaced) {
                    [self keepPage:0];
                    [self releaseMetadata];
                }
                [_pending removeFromSuperview];
                _destination = track;
                _pending = [self preview:track];
                if (_replaced) {
                    // An external skip owns neither side of the swipe, even before the pager settles.
                    _outgoing = _pending;
                    _outgoingText = _textClip ? SGRBarPreviewText(track, _pager, _pager.contentOffset.x) : nil;
                    if (_outgoingText) {
                        _outgoingText.frame = _textClip.bounds;
                        [_textClip addSubview:_outgoingText];
                    } else [self releaseMetadata];
                    [self discardOtherPages];
                }
                [self showPendingCover];
            }
            [_expected removeAllObjects];
            _settlingSince = 0;
            _handoffDeadline = SG_MEDIA_CLOCK() + SGRTrackHandoffSeconds;
            [self followFrames];
        }
        _playing = identity;
    }
    if (!_handoffDeadline) return;
    BOOL expired = SG_MEDIA_CLOCK() >= _handoffDeadline;
    if (!identity || _expected.count) {
        if (!expired) return;
        if (![identity isEqual:SGRTrackQueueID(_destination)]) {
            _playing = identity;
            [self reset];
            return;
        }
        [_expected removeAllObjects];
    }
    BOOL awaitingText = !expired && _outgoingText && barDepth() && !SGRBarShowsPreview(_pager, _outgoingText);
    if (!awaitingText) [self releaseMetadata];
    UIImageView *host = nil;
    BOOL unique = singleBarCover(_artwork, &host);
    SGRBarCoverOwnership ownership = !unique ? SGRBarCoverMismatch :
        host ? [self ownershipOf:host forTrack:track] : SGRBarCoverUntagged;
    if (_pending && ownership != SGRBarCoverOwned && [identity isEqual:SGRTrackQueueID(_destination)]) {
        UIImage *current = SGRCurrentTrackArtwork(NULL);
        if (current) {
            _pending.image = current;
            [self showPendingCover];
        }
    }
    if (ownership == SGRBarCoverOwned && awaitingText) {
        _pending.image = [self ownedPicture:track];
        [self showPendingCover];
    } else if (ownership == SGRBarCoverOwned || (expired && (_pending || _replaced))) [self reset];
    else if (expired) [self stopFollowing];
}

static void placeFace(UIView *view, CGRect frame, SGRTrackDepth depth) {
    if (!view) return;
    view.bounds = (CGRect){CGPointZero, frame.size};
    view.center = CGPointMake(CGRectGetMidX(frame), CGRectGetMidY(frame));
    view.transform = CGAffineTransformMakeScale(depth.scale, depth.scale);
    view.alpha = depth.alpha;
    SGRTrackBlur(view.layer, depth.blur);
}

static void drawPair(UIView *clip, UIView *outgoing, UIView *incoming, CGFloat progress, BOOL fade, BOOL transitionOutgoing,
                     SGRTrackDepth currentDepth, SGRTrackDepth nextDepth) {
    CGFloat amount = MIN(1, fabs(progress));
    CGFloat distance = fade ? 0 : clip.bounds.size.width * (progress > 0 ? 1 : -1);
    if (fade && transitionOutgoing) currentDepth.alpha = 1 - amount;
    if (fade) nextDepth.alpha = amount;
    placeFace(outgoing, transitionOutgoing ? CGRectOffset(clip.bounds, -distance * amount, 0) : clip.bounds, currentDepth);
    placeFace(incoming, CGRectOffset(clip.bounds, distance * (1 - amount), 0), nextDepth);
}

- (void)drawProgress:(CGFloat)progress restoring:(CGFloat)phase {
    _rendered = progress;
    UIView *art = _artwork;
    if (!art.window || CGRectIsEmpty(art.bounds)) return;
    if (!_clip) {
        if (art.layer.mask || progress == 0) return;
        _outgoing = [art snapshotViewAfterScreenUpdates:NO];
        if (!_outgoing) return;
        _clip = [UIView new];
        _clip.userInteractionEnabled = NO;
        _clip.accessibilityElementsHidden = YES;
        _clip.clipsToBounds = YES;
        [self placePreview];
        [_clip addSubview:_outgoing];
        [art.superview insertSubview:_clip aboveSubview:art];
        _mask = [CALayer layer];
        art.layer.mask = _mask;
    }
    if (!_pager.layer.mask && !_textClip) {
        _outgoingText = SGRBarPreviewText(_current, _pager, _startX);
        if (_outgoingText) {
            CGRect textFrame = _pager.frame;
            CGRect cover = [art convertRect:art.bounds toView:_pager.superview];
            if (CGRectIntersectsRect(textFrame, cover)) {
                BOOL left = CGRectGetMidX(cover) < CGRectGetMidX(textFrame);
                CGFloat start = left ? CGRectGetMaxX(cover) : CGRectGetMinX(textFrame);
                CGFloat end = left ? CGRectGetMaxX(textFrame) : CGRectGetMinX(cover);
                textFrame.origin.x = start;
                textFrame.size.width = end - start;
            }
            _textClip = [[UIView alloc] initWithFrame:textFrame];
            _textClip.clipsToBounds = YES;
            _textClip.userInteractionEnabled = NO;
            _textClip.accessibilityElementsHidden = YES;
            [_textClip addSubview:_outgoingText];
            [_pager.superview insertSubview:_textClip aboveSubview:_pager];
            _textMask = [CALayer layer];
            _pager.layer.mask = _textMask;
        }
    }
    if (progress > 0 && _next && !_forward) _forward = [self preview:_next];
    if (progress < 0 && _previous && !_back) _back = [self preview:_previous];
    if (progress > 0 && _textClip && !_forwardText) {
        _forwardText = SGRBarPreviewText(_next, _pager, _startX + _pageWidth);
        if (_forwardText) [_textClip addSubview:_forwardText];
    }
    if (progress < 0 && _textClip && !_backText) {
        _backText = SGRBarPreviewText(_previous, _pager, _startX - _pageWidth);
        if (_backText) [_textClip addSubview:_backText];
    }
    _forwardText.hidden = _forward.hidden = progress <= 0;
    _backText.hidden = _back.hidden = progress >= 0;
    BOOL fade = SGRReduceMotion();
    BOOL depth = !fade && barDepth();
    SGRTrackDepth currentDepth = {1,1,0}, nextDepth = currentDepth;
    if (depth && phase != 1) {
        CGFloat pull = _settlingSince ? _progress : progress;
        currentDepth = SGRTrackDrag(pull, NO);
        nextDepth = SGRTrackDrag(pull, YES);
        if (_target) nextDepth = SGRTrackRestore(nextDepth, phase);
        else currentDepth = SGRTrackRestore(currentDepth, phase);
    }
    UIImageView *incoming = progress > 0 ? _forward : _back;
    SPTPlayerTrack *candidate = progress > 0 ? _next : _previous;
    if (depth && incoming && !incoming.image)
        incoming.image = [self ownedPicture:candidate] ?: ([SGRTrackQueueID(candidate) isEqual:SGRTrackQueueID(SGPlayerState().track)] ? SGRCurrentTrackArtwork(NULL) : nil);
    drawPair(_clip, _outgoing, incoming, progress, fade, !fade && (incoming.image || (depth && incoming)), currentDepth, nextDepth);
    UIView *text = progress > 0 ? _forwardText : _backText;
    drawPair(_textClip, _outgoingText, text, progress, fade, text || [self atEdgeForDrag:progress], currentDepth, nextDepth);
}

- (void)keepPage:(NSInteger)page {
    [self drawProgress:page restoring:1];
    if (page != 0) {
        _destination = page > 0 ? _next : _previous;
        NSString *identity = SGRTrackQueueID(_destination);
        if (_expected.count || ![_playing isEqual:identity]) [_expected addObject:identity];
        _pending = page > 0 ? _forward : _back;
        if (barDepth() && !_pending.image) {
            [_outgoing removeFromSuperview];
            _outgoing = _pending;
        }
        [self showPendingCover];
        _outgoingText = page > 0 ? _forwardText : _backText;
        if (!_outgoingText) [self releaseMetadata];
    }
    [self discardOtherPages];
}

- (void)discardOtherPages {
    for (UIView *view in _textClip.subviews) if (view != _outgoingText) [view removeFromSuperview];
    _forwardText = _backText = nil;
    for (UIView *view in _clip.subviews) if (view != _outgoing && view != _pending) [view removeFromSuperview];
    _forward = _back = nil;
}

- (void)finishSettle {
    _settlingSince = 0;
    if (!_clip || (!_target && !_destination)) {
        [self reset];
        return;
    }
    [self keepPage:_target];
    _handoffDeadline = SG_MEDIA_CLOCK() + SGRTrackHandoffSeconds;
    [self refreshArtwork];
}

- (void)settle:(CGFloat)target feedback:(SGFeedback)feedback {
    SGPlayFeedback(feedback);
    _target = target;
    _spring = barDepth() ? SGRTrackSettle() : (SGRMotionTiming){0};
    if (!_clip || (_progress == target && (!target || !_spring.duration)) || SGRReduceMotion()) {
        [self finishSettle];
        return;
    }
    CGFloat distance = _target - _progress;
    _velocity /= distance ?: target;
    _settleDuration = _spring.duration ?: SGRMotionToken(SGRMotionFade, SGRCurrentMotion()).duration * fabs(distance);
    _settlingSince = SG_MEDIA_CLOCK();
}

- (BOOL)atEdgeForDrag:(CGFloat)drag {
    UIEdgeInsets inset = _pager.adjustedContentInset;
    return drag > 0 ? _startX + _pageWidth >= _pager.contentSize.width + inset.right : _startX <= -inset.left;
}

// The native pager owns the detent and the skip. Follow its offset through deceleration.
- (void)sample:(CADisplayLink *)link {
    UIScrollView *pager = _pager;
    if (link != _link) return;
    if (!pager.window || !_artwork.window || pager.bounds.size.width != _pageWidth) {
        [self reset];
        return;
    }
    if (_handoffDeadline) {
        [self refreshArtwork];
        return;
    }
    if (_settlingSince) {
        NSTimeInterval elapsed = SG_MEDIA_CLOCK() - _settlingSince;
        if (elapsed >= _settleDuration || (_spring.duration && !barDepth())) [self finishSettle];
        else if (_spring.duration) {
            CGFloat phase = SGRTrackSpring(_spring, elapsed, _velocity);
            CGFloat progress = _progress + (_target - _progress) * phase;
            if (progress * _progress < 0) progress = 0;
            [self drawProgress:progress restoring:phase];
        } else {
            CGFloat remaining = 1 - elapsed / _settleDuration;
            [self drawProgress:_target + (_progress - _target) * remaining * remaining * remaining restoring:1];
        }
        return;
    }
    CGFloat drag = -[pager.panGestureRecognizer translationInView:pager].x / _pageWidth;
    CGFloat offsetX = pager.contentOffset.x;
    CGFloat step = (offsetX - _lastOffsetX) / _pageWidth;
    CGFloat fingerStep = drag - _lastDrag;
    _lastOffsetX = offsetX;
    _lastDrag = drag;
    _coasting |= pager.isDecelerating;
    // After release, a recycle jumps against the visible page, never toward its detent.
    CGFloat recycle = _released ? (_coasting && step * _progress < 0 ? step : 0) : step - fingerStep;
    if (fabs(recycle) > kPageMidpoint) _startX += round(recycle) * _pageWidth;
    CGFloat progress = (offsetX - _startX) / _pageWidth;
    BOOL edge = [self atEdgeForDrag:drag];
    if (edge && !progress && !_released) progress = drag / (1 + fabs(drag) / kPageMidpoint);
    NSInteger armed = fabs(progress) < kPageMidpoint ? 0 : progress > 0 ? 1 : -1;
    if (armed != _armed) {
        _armed = armed;
        SGPrepareFeedback(armed ? SGFeedbackSkip : SGFeedbackRelease);
    }
    if (_released && !pager.isDragging && !pager.isDecelerating) {
        BOOL committed = armed && !_blocked && SGRTrackQueueID(armed > 0 ? _next : _previous);
        CGFloat target = committed ? armed : 0;
        [self settle:target feedback:committed ? SGFeedbackSkip : _blocked ? SGFeedbackEdge : SGFeedbackRelease];
        return;
    }
    _progress = MAX(-1, MIN(1, progress));
    [self drawProgress:_progress restoring:0];
}

- (void)panned:(UIPanGestureRecognizer *)pan {
    UIScrollView *pager = _pager;
    if (pan != pager.panGestureRecognizer) return;
    if (pan.state == UIGestureRecognizerStateBegan) {
        CGPoint velocity = [pan velocityInView:pager];
        if (fabs(velocity.x) <= fabs(velocity.y) || pager.bounds.size.width <= 0) return;
        SGRBarMotionStop();
        SPTPlayerState *state = SGPlayerState();
        if (_handoffDeadline) [self refreshArtwork];
        if (_clip) {
            if (!_handoffDeadline) {
                NSInteger page = round(_rendered);
                [self keepPage:SGRTrackQueueID(page > 0 ? _next : _previous) ? page : 0];
            }
            [self clearGesture];
        } else {
            [self reset];
            _playing = SGRTrackQueueID(state.track);
            _expected = [NSMutableArray array];
        }
        _pageWidth = pager.bounds.size.width;
        _lastOffsetX = pager.contentOffset.x;
        _lastDrag = -[pan translationInView:pager].x / _pageWidth;
        _startX = round(_lastOffsetX / _pageWidth) * _pageWidth;
        _current = _destination ?: state.track;
        Class track = NSClassFromString(@"SPTPlayerTrack");
        NSString *origin = SGRTrackQueueID(_current);
        id before = state.reverse.lastObject, after = state.future.firstObject;
        if (![origin isEqual:SGRTrackQueueID(state.track)]) {
            NSMutableArray *queue = [NSMutableArray arrayWithArray:state.reverse];
            if (state.track) [queue addObject:state.track];
            [queue addObjectsFromArray:state.future];
            NSUInteger index = [queue indexOfObjectPassingTest:^BOOL(id item, NSUInteger i, BOOL *stop) {
                return [item isKindOfClass:track] && [SGRTrackQueueID(item) isEqual:origin];
            }];
            before = index != NSNotFound && index ? queue[index - 1] : nil;
            after = index != NSNotFound && index + 1 < queue.count ? queue[index + 1] : nil;
        }
        _next = [after isKindOfClass:track] ? after : nil;
        _previous = [before isKindOfClass:track] ? before : nil;
        if (pager.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft) {
            SPTPlayerTrack *swap = _next;
            _next = _previous;
            _previous = swap;
        }
        SGPrepareFeedback(SGFeedbackDetent);
        [self followFrames];
    }
    if (!_link || _handoffDeadline) return;
    _velocity = -[pan velocityInView:pager].x / _pageWidth;
    if (pan.state == UIGestureRecognizerStateEnded) {
        CGFloat drag = -[pan translationInView:pager].x;
        _blocked = fabs(drag) >= _pageWidth * kPageMidpoint && [self atEdgeForDrag:drag];
        _released = YES;
        _coasting = pager.isDecelerating;
    } else if (pan.state == UIGestureRecognizerStateCancelled || pan.state == UIGestureRecognizerStateFailed) {
        [self settle:0 feedback:SGFeedbackRelease];
    } else [self sample:_link];
}
@end
