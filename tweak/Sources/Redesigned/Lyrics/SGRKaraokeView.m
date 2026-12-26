// The redesign's Apple Music style lyrics, always on: the line being sung lights up word by word, the
// rest dim and blur with distance. Lines two voices sing at once are lit together, an instrumental
// break holds three dots, and a line can show its pronunciation and its translation under it. The
// lines and the clock are Shared/Lyrics/Lyrics.h's.
//
// Only words the source timed are swept. A line timed by the line lights up whole as it starts, as
// Apple Music lights such a line, unless the Lyrics page's "Simulate word-by-word timing" asks for
// its estimated words to be swept; lyrics with no timing at all are shown as plain text, every line
// lit, nothing following the clock.
#import "SGRKaraokeViewPrivate.h"
#import "WordStudy.h"
#import "LyricsText.h"
#import "LyricsSourceControl.h"
#import "SGRSingButton.h"
#import "Shared/Sing/Sing.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/LyricsPiP/LyricsPiP.h"
#import "TranslationStatusView.h"
#import "Settings/SGPageStyle.h"
#import "Shared/Player/PlayerEvents.h"
#import "Shared/Player/SpeedPitch.h"
#import "Redesigned/Kit/SGRGlass.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Redesigned/Player/Player.h"
#if SG_CLOVER
#import "Shared/ShaderPort/SGPortHost.h"
#import "Shared/ShaderPort/SGPortLyricMotion.h"
#import "Redesigned/Kit/SGRField.h"
#import "Redesigned/ShaderPort/SGRShaderAtlas.inc"
@interface SGRKaraokeView () <SGPortLyricsHost>
@end
#endif

// The size of the words and the room between lines are the Lyrics page's (LyricsLook.h). The lines stand the Music
// app's 32 pt in from the sides, as the player's title and bar do (Redesigned/Player/Player.h, SGRPlayerSideMargin).
static const CGFloat kMargin = 32;
// In the player, the Music app's: its translation button and Sing's slider are 38 pt across and stand 32 pt over the
// bottom of its lyrics view, as measured on its player.
static const CGFloat kPlayerExtrasSide = 38, kPlayerExtrasBottom = 32;
static char kExtrasGlassKey;

@implementation SGRCreditLabel
- (BOOL)accessibilityActivate { return self.activate ? self.activate() : NO; }
@end

@implementation SGRKaraokeView

#import "SGRKaraokeFade.inc"

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.hidden = YES;
    _focus = _openBreak = -1;
    _progressiveBacking = SGFlag(SGRKeyLyricsProgressiveBacking, NO);
    _margin = kMargin;
    [self takeLook];
    _shown = [NSMutableDictionary dictionary];
    _staleSung = [NSMutableIndexSet indexSet];
    _sightArrangement = NSUIntegerMax;
    SGAddPlayerStateObserver(self);
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(sheetChanged:) name:SGKaraokeLinesKeptNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(correctionsChanged:) name:SGRLineCorrectionsDidChangeNotification object:nil];
    _correctedRuns = [NSMapTable weakToStrongObjectsMapTable];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(awakeSettingChanged) name:SGRKeyLyricsKeepAwake object:nil];
    for (NSNotificationName name in @[SGRKeyLyricsFullRate, SGOptimizedModeDidChange])
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(frameRateChanged) name:name object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(clearBottomRow) name:SGRKeyLyricsBehindMic object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(clearTapHighlights) name:SGRKeyLyricsTapHighlight object:nil];
    _fade = karaokeFade();
    _scroll = [[UIScrollView alloc] initWithFrame:self.bounds];
    _scroll.layer.mask = _fade;
    _scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    _scroll.showsVerticalScrollIndicator = NO;
    _scroll.alwaysBounceVertical = YES;
    _scroll.scrollsToTop = NO;
    _scroll.delegate = self;
    [self addSubview:_scroll];
    _credit = [[SGRCreditLabel alloc] initWithFrame:CGRectZero];
    [self refreshCreditStyle];
    _credit.adjustsFontForContentSizeCategory = YES;
    _credit.hidden = YES;
    _credit.numberOfLines = 2;
    _crediting = SGFlag(SGKeyLyricsCredit, NO);
    _sweepsEstimates = SGFlag(SGKeyLyricsSimulateWords, NO);
    [_scroll addSubview:_credit];
    __weak SGRKaraokeView *weakSelf = self;
    _credit.activate = ^BOOL {
        SGRKaraokeView *page = weakSelf;
        if (!page || !page->_creditLinks.count) return NO;
        SGLyricsOpenCreditLinks(page->_creditLinks, page->_credit);
        return YES;
    };
    for (NSNotificationName name in @[UIContentSizeCategoryDidChangeNotification, UIAccessibilityDarkerSystemColorsStatusDidChangeNotification])
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(creditStyleChanged) name:name object:nil];
    _sing = [SGRSingButton new];
    _sing.hidden = !SGSingButtonShown();
    [self addSubview:_sing];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(singButtonChanged) name:SGSingButtonDidChangeNotification object:nil];
    _statusBox = [[UIView alloc] initWithFrame:CGRectZero];
    _status = [[SGRTranslationStatusView alloc] initWithFrame:CGRectZero];
    _status.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    __weak SGRKaraokeView *weakStatusOwner = self;
    _status.retry = ^(NSString *track, NSString *language) { [weakStatusOwner retryTranslationOf:track language:language]; };
    [_statusBox addSubview:_status];
    [self updateStatusInteraction];
    [self addSubview:_statusBox];
    _loadFailure = [UIButton buttonWithType:UIButtonTypeSystem];
    [_loadFailure setTitle:SGL(@"settings.lyrics.load_failed", @"Couldn't load lyrics · Retry") forState:UIControlStateNormal];
    _loadFailure.titleLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    _loadFailure.titleLabel.adjustsFontForContentSizeCategory = YES;
    _loadFailure.titleLabel.numberOfLines = 0;
    _loadFailure.titleLabel.textAlignment = NSTextAlignmentCenter;
    _loadFailure.tintColor = UIColor.whiteColor;
    _loadFailure.hidden = YES;
    [_loadFailure addTarget:self action:@selector(retryLyrics) forControlEvents:UIControlEventTouchUpInside];
    _empty = [UIScrollView new];
    _empty.hidden = YES;
    _empty.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    _empty.scrollsToTop = NO;
    _emptyMessage = [UILabel new];
    _emptyMessage.font = [UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
    _emptyMessage.adjustsFontForContentSizeCategory = YES;
    _emptyMessage.textColor = UIColor.whiteColor;
    _emptyMessage.textAlignment = NSTextAlignmentCenter;
    _emptyMessage.numberOfLines = 0;
    _emptyActions = [[UIStackView alloc] initWithArrangedSubviews:@[_emptyMessage, _loadFailure]];
    _emptyActions.axis = UILayoutConstraintAxisVertical;
    _emptyActions.spacing = 8;
    [_loadFailure.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    [_emptyActions addArrangedSubview:[self recoveryButton:SGL(@"settings.lyricstools.import", @"Import LRC…")
                                                   symbol:@"doc.badge.plus" action:@selector(importLyrics)]];
    [_emptyActions addArrangedSubview:[self recoveryButton:SGL(@"settings.lyricstools.panel", @"Lyrics source & sync")
                                                   symbol:@"slider.horizontal.3" action:@selector(showTools)]];
    [_empty addSubview:_emptyActions];
    [self addSubview:_empty];
    // A snapshot changed: the note is drawn again, and nothing is asked of any translator from here.
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(translationProgressChanged:) name:SGRAutoTranslationProgressDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(wordTimingChanged) name:SGLyricsWordTimingDidChangeNotification object:nil];
    if (SGRedesignedUI() && SGLyricsPiPEnabled())
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(offerExtras) name:SGLyricsPiPDidChangeNotification object:nil];
    _tap = [[SGRLyricTap alloc] initWithTarget:self action:@selector(tapped:)];
    __weak SGRKaraokeView *tapOwner = self;
    _tap.press = ^(BOOL down) { [tapOwner showPress:down]; };
    _tap.delegate = self;
    [self addGestureRecognizer:_tap];
    [self addGestureRecognizer:[[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(held:)]];
    _editMenu = [[UIEditMenuInteraction alloc] initWithDelegate:self];
    [self addInteraction:_editMenu];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(playerTransitionChanged:) name:SGPlayerTransitionNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(playerTransitionChanged:) name:SGPlayerTransitionEndedNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(restyle) name:SGRLyricsTextDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(restyle) name:SGLyricsRomanisedDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(translationsChanged) name:SGLyricsTranslationsDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(autoTranslationSettingsChanged) name:SGRAutoTranslationDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(aiResultsChanged:) name:SGLyricsAIResultDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(translationDidChange:) name:SGRTranslationNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(sourceChosen:) name:SGLyricsSourceChosenNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(lookChanged) name:SGRLyricsLookDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(restyle) name:SGRLyricsStyleDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(playerPaletteChanged:) name:SGPageThemeDidChange object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(restyle) name:UIAccessibilityDarkerSystemColorsStatusDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(restyle) name:UIAccessibilityReduceTransparencyStatusDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(offerExtras) name:SGRPlayerElementChanged object:SGRKeyLyricsOptionsStyle];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(updateTimestampStyle) name:SGRPlayerElementChanged object:SGRKeyLyricsTimestampStyle];
    _timestampStyle = SGRPlayerElement(SGRKeyLyricsTimestampStyle);
    // The menu says the song's offsets and whether its lyrics were picked by hand.
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(offerExtras) name:SGLyricsOffsetsDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(stir) name:SGLyricsOffsetsDidChangeNotification object:nil];
    for (NSNotificationName name in @[SGPlayerSpeedDidChangeNotification, SGPlayerSilenceTrimmedNotification, SGSingChangedNotification])
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(playbackClockChanged:) name:name object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(stir) name:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(voiceOverChanged) name:UIAccessibilityVoiceOverStatusDidChangeNotification object:nil];
    // A translator switched on or off on the Lyrics page leaves or joins the menu.
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(offerExtras) name:SGLyricsTranslationServiceSettingsDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(pinChanged:) name:SGLyricsPinDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(pinChanged:) name:SGLyricsDidReloadNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(translationsChanged) name:SGLyricsLanguageDidChangeNotification object:nil];
    // A locked phone or inactive scene leaves the card in its window, so the link and layout gate
    // on the host view's own foreground-active scene and app activity.
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(sceneActivityChanged:) name:SGSceneActivityDidChangeNotification object:nil];
    return self;
}

// Lyrics picked by hand for the song shown, the pick taken off, or the song's lyrics asked for again: its lines
// go, and the ones kept for it next are built the way a new song's are.
- (void)pinChanged:(NSNotification *)note {
    if (_sample || ![note.object isEqual:_track]) return;
    [self dropLines];
}

// Karaoke's settings switched the mic off or on: hidden at once, Karaoke itself as it was.
- (void)singButtonChanged {
    _sing.hidden = !SGSingButtonShown();
    if (!SGViewForegroundActive(self)) {
        _pendingLayout = YES;
        return;
    }
    [self setNeedsLayout];   // the translation note takes the mic's room while it is gone
}

- (void)refreshCreditStyle {
    _credit.font = [[UIFontMetrics metricsForTextStyle:UIFontTextStyleCaption1]
        scaledFontForFont:[UIFont systemFontOfSize:kCreditSize weight:UIFontWeightSemibold] maximumPointSize:17];
    _credit.textColor = SGRSecondary();
}

- (void)creditStyleChanged {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!SGViewForegroundActive(self)) {
            self->_pendingCreditStyle = YES;
            self->_pendingLayout = YES;
            return;
        }
        [self refreshCreditStyle];
        if (self->_study) [self restyle];
        [self setNeedsLayout];
    });
}

- (instancetype)initWithSampleLines:(NSArray<SGKaraokeLine *> *)lines length:(NSInteger)length {
    if (!(self = [self initWithFrame:CGRectZero])) return nil;
    _sample = lines;
    _sampleLength = MAX(length, 1);
    _sampleEpoch = CACurrentMediaTime();
    _crediting = NO;
    [_sing removeFromSuperview];
    _sing = nil;
    [_statusBox removeFromSuperview];
    _statusBox = nil;
    _status = nil;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;   // a picture of the setting, with nothing to read or do
    return self;
}

- (void)setSampleStyleIdentifier:(NSString *)identifier {
    if (!_sample || [_sampleStyleIdentifier isEqualToString:identifier]) return;
    _sampleStyleIdentifier = [identifier copy];
    [self restyle];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [self stopWatchingTranslationCover];
    if (_holdingAwake) SGRLyricsHoldAwake(self, NO);
    free(_boundaries);
    free(_breaks);
}

- (void)takeLook {
    SGRLyricsLook look = SGRLyricsLookNow();
    // The size chosen for the place the view shows in, the look's own until one is.
    CGFloat share = SGRLyricsSizeShare(_sizePlace);
    _fontSize = share == 1 ? look.size : round(look.size * share);
    _lineGap = look.spacing;
    _blurScale = look.blur;
    _maxBlur = kMaxBlur * look.blur;
    _anchor = look.anchor;
    _contextRadius = look.context == SGRLyricsContextCompact ? 1 : look.context == SGRLyricsContextBalanced ? 3 : NSIntegerMax;
}

- (void)playerPaletteChanged:(NSNotification *)note {
    if (_sizePlace != SGRLyricsPlacePlayer) return;
    UIColor *ink = playerLyricsPalette(self).primary ?: UIColor.whiteColor;
    _browseTime.textColor = ink;
    [_dots setInk:ink];
    if (_pressPlate) [self applyPlateInk:_pressPlate];
    [self updateTimestampStyle];
    [self restyle];
}

// A view without lines yet takes the place's size into the font its first build makes.
- (void)setSizePlace:(SGRLyricsPlace)sizePlace {
    if (_sizePlace == sizePlace) return;
    _sizePlace = sizePlace;
    if (_lines) [self lookChanged];
    else [self takeLook];
}

- (void)applyPendingLook {
    if (!_pendingLook) return;
    _pendingLook = NO;
    [self takeLook];
    _font = [UIFont systemFontOfSize:_fontSize weight:UIFontWeightBold];
    [_dots removeFromSuperview];   // made again in the new font, at the next frame with a break open
    _dots = nil;
}

- (void)lookChanged {
    if (!SGViewForegroundActive(self)) {
        _pendingLook = YES;
        _pendingRestyle = YES;
        return;
    }
    _pendingLook = NO;
    [self takeLook];
    _font = [UIFont systemFontOfSize:_fontSize weight:UIFontWeightBold];
    [_dots removeFromSuperview];   // made again in the new font, at the next frame with a break open
    _dots = nil;
    [self restyle];
}

- (BOOL)untimed { return _plain; }

- (void)addRotationAction:(UIAction *)action {
    if (_sample || _rotate || _sizePlace != SGRLyricsPlacePlayer) return;
    _rotateBox = [UIView new];
    _rotateBox.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    _rotate = [UIButton buttonWithType:UIButtonTypeSystem primaryAction:action];
    [_rotate setImage:[UIImage systemImageNamed:@"arrow.up.left.and.arrow.down.right"
        withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightBold]]
        forState:UIControlStateNormal];
    _rotate.accessibilityLabel = SGL(@"player.video.rotate_landscape", @"Rotate to landscape");
    _rotate.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [_rotateBox addSubview:_rotate];
    [self addSubview:_rotateBox];
    _rotateBox.userInteractionEnabled = !_extrasHidden;
    _rotate.alpha = _extrasHidden ? 0 : 1;
    [self setNeedsLayout];
}

- (BOOL)gestureOverControls:(UIGestureRecognizer *)gesture {
    CGPoint point = [gesture locationInView:self];
    return (cornerControlShown(_extrasBox) && CGRectContainsPoint(_extrasBox.frame, point)) ||
        (cornerControlShown(_rotateBox) && CGRectContainsPoint(_rotateBox.frame, point)) ||
        (_statusBox.userInteractionEnabled && CGRectContainsPoint(_statusBox.frame, point)) ||
        (cornerControlShown(_sing) && [_sing pointInside:[gesture locationInView:_sing] withEvent:nil]);
}

- (CGFloat)bottomAboveControls:(CGFloat)bottom {
    if (cornerControlShown(_sing)) bottom = MIN(bottom, CGRectGetMinY(_sing.frame));
    if (cornerControlShown(_extrasBox)) bottom = MIN(bottom, CGRectGetMinY(_extrasBox.frame));
    if (cornerControlShown(_rotateBox)) bottom = MIN(bottom, CGRectGetMinY(_rotateBox.frame));
    if (_status.showsNote) bottom = MIN(bottom, CGRectGetMinY(_statusBox.frame));
    return bottom;
}

- (void)updateTimestampStyle {
    _timestampStyle = SGRPlayerElement(SGRKeyLyricsTimestampStyle);
    if (_timestampStyle == SGRPlayerElementSolid) {
        [_browsePlate removeFromSuperview];
        _browsePlate = nil;
    }
    _browseTimeLine = nil;
    [self updateBrowseTime];
}

- (void)updateGlassFor:(UIButton *)button inBox:(UIView *)box {
    SGRPlayerElementStyle style = SGRPlayerElement(SGRKeyLyricsOptionsStyle);
    UIColor *ink = style == SGRPlayerElementGlass ? UIColor.whiteColor : (playerLyricsPalette(self).primary ?: UIColor.whiteColor);
    UIButtonConfiguration *config = button.configuration;
    if (!config) button.tintColor = ink;
    else if (![config.baseForegroundColor isEqual:ink]) {
        config.baseForegroundColor = ink;
        button.configuration = config;
    }
    button.backgroundColor = UIColor.clearColor;
    if (style != SGRPlayerElementGlass) {
        [objc_getAssociatedObject(box, &kExtrasGlassKey) removeFromSuperview];
        objc_setAssociatedObject(box, &kExtrasGlassKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    CGFloat side = _sizePlace == SGRLyricsPlacePlayer ? kPlayerExtrasSide : kExtrasSide;
    UIView *shape = SGRGlassInside(box, &kExtrasGlassKey, side);
    SGRGlassBacks(shape, button);
    SGRShowGlass(shape, !_extrasHidden);
}

- (void)refreshGlass {
    if (_extrasBox && !_extrasHidden) SGRRefreshGlass(objc_getAssociatedObject(_extrasBox, &kExtrasGlassKey));
    if (_rotateBox && !_extrasHidden) SGRRefreshGlass(objc_getAssociatedObject(_rotateBox, &kExtrasGlassKey));
    [_sing refreshGlass];
}

// In the caller's animation: the glass dematerializes by its effect and the glyph fades by its alpha, the
// one view of the two with no glass in it.
- (void)setExtrasHidden:(BOOL)hidden {
    [self stir];
    _extrasHidden = hidden;
    if (_extrasBox) {
        [self updateGlassFor:_extras inBox:_extrasBox];
        _extras.alpha = hidden ? 0 : 1;
        _extrasBox.userInteractionEnabled = !hidden;
    }
    _statusBox.alpha = hidden ? 0 : 1;
    if (_rotateBox) {
        [self updateGlassFor:_rotate inBox:_rotateBox];
        _rotate.alpha = hidden ? 0 : 1;
        _rotateBox.userInteractionEnabled = !hidden;
    }
    [self updateStatusInteraction];
    _sing.tucked = hidden && !_keepsSing;
    [self clearBottomRow];
}

- (void)reconcilePresentation {
    if (!SGViewForegroundActive(self) || _renderingSuspended) return;
    BOOL hadPendingRestyle = _pendingRestyle;
    BOOL hadPendingTranslations = _pendingTranslations;
    BOOL hadPendingExtras = _pendingExtras;
    _pendingRestyle = NO;
    _pendingTranslations = NO;
    [self applyPendingLook];
    if (_pendingCreditStyle) {
        _pendingCreditStyle = NO;
        [self refreshCreditStyle];
    }
    BOOL detached = _detached;
    if (detached) {
        _detached = NO;
        _restoringRows = YES;
        if (_browsing && _detachedAnchor && _tops) {
            NSString *currentTrack = _sample ? @"sample" : SGKaraokePlayingTrack();
            BOOL sameTrack = (currentTrack == _track || [currentTrack isEqualToString:_track]);
            if (sameTrack) {
                NSUInteger index = [_lines indexOfObjectIdenticalTo:_detachedAnchor];
                if (index == NSNotFound) {
                    // A provider translation can replace the line objects without replacing the lyrics.
                    NSString *text = SGKaraokeLineText(_detachedAnchor);
                    index = [_lines indexOfObjectPassingTest:^BOOL(SGKaraokeLine *line, NSUInteger i, BOOL *stop) {
                        return line.start == self->_detachedAnchor.start && [SGKaraokeLineText(line) isEqual:text];
                    }];
                }
                if (index != NSNotFound) [self restoreAnchor:index viewportY:_detachedAnchorY];
            }
        }
        _detachedAnchor = nil;
    }
    BOOL widthChanged = _lines && _builtWidth > 0 && self.bounds.size.width > 0 && self.bounds.size.width != _builtWidth;
    if (widthChanged) [self dropMeasuredLines];
    NSArray<SGKaraokeLine *> *linesBefore = _lines;
    _clockTime = 0;
    [self tick];
    BOOL trackReloaded = (_lines != linesBefore);
    if (detached) {
        if (_tops && !hadPendingRestyle && !widthChanged) {
            if (_style.study) [self placeLinesWithBudget:0];
            [self showLinesInSight];
            for (SGRKaraokeLineView *row in _shown.allValues) [row.layer removeAnimationForKey:@"blur"];
        }
        _restoringRows = NO;
        _sightOffset = -CGFLOAT_MAX;
    }
    if (!trackReloaded) {
        if (hadPendingRestyle) {
            if (_lines) {
                if (hadPendingTranslations) [self timeLines];
                [self restyle];
            } else {
                [self offerExtras];
            }
        } else if (widthChanged && _lines) {
            [self rebuild];
        } else if (hadPendingExtras) {
            [self offerExtras];
        }
    }
    if (_pendingLayout) {
        _pendingLayout = NO;
        [self setNeedsLayout];
    }
    [self refreshTranslationStatus];
}

- (void)didMoveToSuperview {
    [super didMoveToSuperview];
    [self syncSiblings];
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self syncSiblings];
    if (!self.window) {
        NSNumber *anchor = [self browseAnchorAt:&_detachedAnchorY];
        _detachedAnchor = anchor ? _lines[anchor.unsignedIntegerValue] : nil;
        _detached = YES;
        [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(followSong) object:nil];
        [self leaveTranslationPage];
        [self dropLineViews];
        [self scheduleLink];
        [self refreshTranslationStatus];
        return;
    }
    if (!SGViewForegroundActive(self)) {
        [self scheduleLink];
        return;
    }
    [self reconcilePresentation];
    [self resumeBrowseReturn];
    [self scheduleLink];
}

- (void)setRenderingSuspended:(BOOL)suspended {
    if (_renderingSuspended == suspended) return;
    _renderingSuspended = suspended;
    if (suspended) [self showPress:NO];
    [self updateBrowseTime];
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(followSong) object:nil];
    if (!suspended && SGViewForegroundActive(self)) {
        // The next link may be delayed by the transition. Reconcile the current song position
        // and any deferred presentation work before the reveal.
        [self reconcilePresentation];
        [self resumeBrowseReturn];
    }
    [self scheduleLink];
}

// The mask and bounds share the return spring; sampling presentation here would lag by a frame.
- (void)alignFade {
    CGRect frame = CGRectMake(0, _scroll.bounds.origin.y, self.bounds.size.width, self.bounds.size.height);
    if (CGRectEqualToRect(frame, _fade.frame)) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _fade.frame = frame;
    [CATransaction commit];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (!SGViewForegroundActive(self)) {
        _pendingLayout = YES;
        return;
    }
    _pendingLayout = NO;
    [self applyPendingLook];
    if (_pendingCreditStyle) {
        _pendingCreditStyle = NO;
        [self refreshCreditStyle];
    }
    [self alignFade];
    _scroll.contentSize = self.bounds.size;
    BOOL player = _sizePlace == SGRLyricsPlacePlayer;
    CGFloat side = player ? kPlayerExtrasSide : kExtrasSide, bottom = player ? kPlayerExtrasBottom : kExtrasBottom;
    if (!_empty.hidden) {
        CGFloat inset = _rotate || (_sing && !_sing.hidden) || (_extrasBox && !_extrasBox.hidden) ? side + bottom : 0;
        CGFloat width = MAX(0, self.bounds.size.width - 2 * _margin);
        CGFloat height = MAX(0, self.bounds.size.height - inset);
        _empty.frame = CGRectMake(_margin, 0, width, height);
        CGSize size = [_emptyActions systemLayoutSizeFittingSize:CGSizeMake(width, 0)
            withHorizontalFittingPriority:UILayoutPriorityRequired verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
        _emptyActions.frame = CGRectMake(0, MAX(0, (height - size.height) / 2), width, size.height);
        _empty.contentSize = CGSizeMake(width, MAX(height, size.height));
    }
    _sing.frame = CGRectMake(self.bounds.size.width - _margin - side, self.bounds.size.height - side - bottom, side, side);
    if (_extrasBox && !_extrasBox.hidden) {
        _extrasBox.frame = CGRectMake(_margin, self.bounds.size.height - side - bottom, side, side);
        [self updateGlassFor:_extras inBox:_extrasBox];
    }
    if (_statusBox || _rotate) {
        CGFloat left = _margin + (_extrasBox && !_extrasBox.hidden ? side + 8 : 0);
        CGFloat right = _sing && !_sing.hidden ? CGRectGetMinX(_sing.frame) - 8 : self.bounds.size.width - _margin;
        if (_rotate) {
            BOOL rtl = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
            _rotateBox.frame = CGRectMake(rtl ? right - side : left, self.bounds.size.height - side - bottom, side, side);
            [self updateGlassFor:_rotate inBox:_rotateBox];
            if (rtl) right -= side + 8;
            else left += side + 8;
        }
        _statusBox.frame = CGRectMake(left, self.bounds.size.height - side - bottom, MAX(0, right - left), side);
    }
    [self clearBottomRow];
    if (_lines && self.bounds.size.width != _builtWidth) {
        BOOL hadTranslations = _pendingTranslations;
        BOOL hadRestyle = _pendingRestyle;
        _pendingTranslations = NO;
        _pendingRestyle = NO;
        if (hadTranslations) [self timeLines];
        if (hadRestyle) {
            _progressiveBacking = SGFlag(SGRKeyLyricsProgressiveBacking, NO);
            [self queueAutomaticTranslation];
            [self offerExtras];
        }
        [self rebuild];
    } else if (_pendingRestyle) {
        BOOL hadTranslations = _pendingTranslations;
        _pendingTranslations = NO;
        if (hadTranslations && _lines) [self timeLines];
        [self restyle];
    } else if (_tops && self.bounds.size.height != _placedHeight) {
        // A new height moves the anchor (the player's lines going alone and back): the stack is placed for it
        // here, inside whatever animation resized the page, so the sung line rides along with it rather than
        // springing to the new anchor at the next line, and the band the height opens is filled in.
        _sightOffset = -CGFLOAT_MAX;
        [self placeLinesWithBudget:0];
    }
    _placedHeight = self.bounds.size.height;
    _browseTimeLine = nil;
    [self updateBrowseTime];
#if SG_CLOVER
    if (!_sample && _sizePlace != SGRLyricsPlaceNone) {
        _shaderState.layout++;
        SGShaderPortAttach(self, SGShaderPortSpotLyrics, NO);
    }
#endif
}

- (UIView *)translationCover {
    for (UIView *view = self; view; view = view.superview) if (view.hidden || view.alpha < 0.01) return view;
    return nil;
}

- (BOOL)visibleForTranslationOf:(NSString *)track {
    if (!SGViewForegroundActive(self) || ![_track isEqual:track] || ![track isEqual:SGKaraokePlayingTrack()]) return NO;
    return ![self translationCover];
}

static char kTranslationCoverContext;

- (void)stopWatchingTranslationCover {
    if (_alertCover) [_alertCover removeObserver:self forKeyPath:_coverKey context:&kTranslationCoverContext];
    _alertCover = nil;
    _coverKey = nil;
}

- (void)leaveTranslationPage {
    ++_translationPage;
    _translationAlert = nil;
    [self stopWatchingTranslationCover];
}

- (void)presentPendingTranslationAlert {
    if (!_translationAlert) return;
    [self stopWatchingTranslationCover];
    if (!self.window || ![_track isEqual:SGKaraokePlayingTrack()]) {
        _translationAlert = nil;
        return;
    }
    if (!SGViewForegroundActive(self)) return;
    UIView *cover = [self translationCover];
    if (cover) {
        // Only an outstanding error watches visibility; no display tick or retry timer.
        _alertCover = cover;
        _coverKey = cover.hidden ? @"hidden" : @"alpha";
        [cover addObserver:self forKeyPath:_coverKey options:0 context:&kTranslationCoverContext];
        return;
    }
    UIAlertController *alert = _translationAlert;
    _translationAlert = nil;
    SGPresentDark(alert);
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &kTranslationCoverContext) [self presentPendingTranslationAlert];
    else [super observeValueForKeyPath:path ofObject:object change:change context:context];
}

// A source picked from the player's ⋯ replaces the lines of the song playing, which the page otherwise keeps
// through any later answer: they are dropped as on a change of track, and the next tick takes the new ones.
- (void)sourceChosen:(NSNotification *)note {
    if (_sample || ![note.object isEqual:_track]) return;
    [self dropLines];
}

- (void)dropLines {
    [self stir];
    _plain = NO;
    _lines = nil;
    _reconciled = nil;
    _builtWidth = 0;
    [self creditTo:nil];
    [self dropMeasuredLines];
    [self offerExtras];
}

- (void)voiceOverChanged {
    _placedHeight = 0;
    [self setNeedsLayout];
}

// The host supplies the default. User positions stay inside its lyrics viewport.
- (CGFloat)restingAnchor {
    if (!_plain && _anchor != SGRLyricsAnchorDefault) {
        CGFloat height = self.bounds.size.height;
        if (_anchor == SGRLyricsAnchorTop) return height * kEdgeFade;
        CGFloat center = _anchor == SGRLyricsAnchorCenter ? 0.5 : 1.0 / 3;
        return MAX(height * kEdgeFade, height * center - _font.lineHeight / 2);
    }
    return _anchorTop > 0 ? _anchorTop : SGRKaraokeAnchorIn(self.bounds.size.height);
}

#if SG_CLOVER
#import "Redesigned/ShaderPort/SGRShaderLines.inc"
#endif

- (CGFloat)lineAscent {
    return _font.ascender;
}

- (void)setAnchorTop:(CGFloat)anchorTop {
    if (_anchorTop == anchorTop) return;
    _anchorTop = anchorTop;
    _placedHeight = 0;
    if (!SGViewForegroundActive(self)) {
        _pendingLayout = YES;
        return;
    }
    [self setNeedsLayout];
}

- (void)placeStudy {
    if (!_study && !_plain && _sungCount && _focus >= 0 && !_detached && SGFlag(SGRKeyLyricsStudy, NO)) {
        SGKaraokeLine *line = [self shownLine:_focus];
        _study = [[SGRWordStudy alloc] initWithLine:line index:_focus style:_style width:_builtWidth - 2 * _margin
                                               size:_fontSize preview:_sample != nil];
        if (!_study) return;
        __weak typeof(self) weak = self;
        __weak SGRWordStudy *strip = _study;
        if ([self corrections][@(_focus)]) SGViewSetRedactsDiagnosticText(_study, YES);
        else [_study loadWithResize:^{
            SGRKaraokeView *page = weak;
            if (!strip.superview || page == nil || page->_study != strip) return;
            page->_arrangement++;
            [page placeLinesWithBudget:0];
        }];
        [_scroll addSubview:_study];
    }
    if (_study) {
        NSInteger index = _study.index;
        CGFloat height = self.bounds.size.height;
        CGFloat bottom = [self bottomAboveControls:height * [_fade.locations[2] doubleValue]];
        [self expandStudyLine];
        CGFloat top = height * kEdgeFade, viewport = bottom - top;
        CGFloat lineHeight = [self heightOfLine:index];
        CGFloat measured = [_study fitBelowLine:lineHeight viewport:viewport compact:NO];
        if (!_browsing && lineHeight + measured > viewport) {
            SGRKaraokeLineView *row = [self viewForLine:index];
            CGFloat compact = row.studyRowHeight;
            if (compact && compact < lineHeight && (_sweepsEstimates || row.line.timing == SGKaraokeTimingWords)) {
                CGFloat room = _backingRooms[index].doubleValue;
                if (room) [row setBackingRevealed:[[self activeBackings] containsIndex:index] room:room];
                _studyTrim = lineHeight - compact;
                lineHeight = compact;
                [row showStudyRowAt:_clock];
            }
            if (lineHeight < viewport) [_study fitBelowLine:lineHeight viewport:viewport compact:YES];
        }
        CGRect frame = _study.bounds;
        frame.origin = CGPointMake(_margin, [self topOfLine:index] + lineHeight);
        if (!_browsing) {
            CGFloat shift = MAX(0, CGRectGetMaxY(frame) - bottom);
            if (_studyTrim) shift = MIN(frame.origin.y - lineHeight - top, shift);
            _focusTop += shift;
            frame.origin.y -= shift;
        }
        _study.frame = frame;
    }
}

- (NSArray *)accessibilityElements {
    NSMutableArray *elements = [NSMutableArray array];
    if (!_empty.hidden) [elements addObject:_empty];
    for (NSNumber *key in [[_shown allKeys] sortedArrayUsingSelector:@selector(compare:)]) {
        [elements addObject:_shown[key]];
        if (_study && key.integerValue == _study.index) [elements addObject:_study];
    }
    if (cornerControlShown(_extrasBox)) [elements addObject:_extrasBox];
    if (cornerControlShown(_rotateBox)) [elements addObject:_rotateBox];
    if (_status.showsNote && _statusBox.alpha > 0) [elements addObject:_status];
    if (!_credit.hidden) [elements addObject:_credit];
    if (_sing && !_sing.hidden) [elements addObject:_sing];
    return elements;
}

- (void)syncSiblings {
    if (_sample) return;
    UIView *host = _showing && self.window ? self.superview : nil;
    for (UIView *sibling in _siblingAlphas.keyEnumerator.allObjects) {
        if (host && sibling.superview == host) continue;
        sibling.alpha = [_siblingAlphas objectForKey:sibling].doubleValue;
        [_siblingAlphas removeObjectForKey:sibling];
    }
    for (UIView *sibling in host.subviews) {
        if (sibling == self) continue;
        if (!_siblingAlphas) _siblingAlphas = [NSMapTable weakToStrongObjectsMapTable];
        if (![_siblingAlphas objectForKey:sibling]) [_siblingAlphas setObject:@(sibling.alpha) forKey:sibling];
        sibling.alpha = 0;
    }
}

- (void)setShowing:(BOOL)showing {
    if (showing == _showing) return;
    _showing = showing;
    self.hidden = !showing;
    if (showing) [self queueAutomaticTranslation];
    if (showing && !_browsing) _scroll.contentOffset = CGPointZero;
    _credit.hidden = !showing || !_credit.text.length;
    [self syncSiblings];
}

- (UIButton *)recoveryButton:(NSString *)title symbol:(NSString *)symbol action:(SEL)action {
    UIButtonConfiguration *config = [UIButtonConfiguration grayButtonConfiguration];
    config.title = title;
    config.image = [UIImage systemImageNamed:symbol];
    config.imagePadding = 6;
    config.baseForegroundColor = UIColor.whiteColor;
    UIButton *button = [UIButton buttonWithConfiguration:config primaryAction:nil];
    [button.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)updateRecoveryFor:(NSString *)track kept:(NSArray *)kept {
    BOOL eligible = !_sample && !_nativeLyricsFallback && track.length && !_lines.count;
    BOOL loading = eligible && SGKaraokeLooking(track);
    BOOL failed = eligible && !loading && SGLyricsLoadFailed(track);
    BOOL show = eligible && (loading || failed || kept || [SGRLyricsSourcesControlClass() missing:track]);
    NSString *message = !show || failed ? nil : loading ? SGL(@"settings.locallyrics.viewer.loading", @"Loading lyrics…")
                                                       : SGL(@"settings.lyricstools.search.empty", @"No lyrics found");
    if (_empty.hidden == !show && (_emptyMessage.text == message || [_emptyMessage.text isEqual:message])) return;
    _empty.hidden = !show;
    _emptyMessage.text = message;
    _emptyMessage.hidden = !message;
    _loadFailure.hidden = !show || loading;
    [_loadFailure setTitle:failed || !show ? SGL(@"settings.lyrics.load_failed", @"Couldn't load lyrics · Retry") :
        SGL(@"settings.lyrics.retry", @"Retry") forState:UIControlStateNormal];
    _empty.contentOffset = CGPointZero;
    [self setNeedsLayout];
}

- (void)showTools {
    if ([_track isEqual:SGKaraokePlayingTrack()]) SGRShowLyricsSync(_track);
}

- (void)importLyrics {
    if ([_track isEqual:SGKaraokePlayingTrack()]) [SGRLyricsSourcesControlClass() importForTrack:_track];
}

- (void)retryLyrics {
    if (![_track isEqual:SGKaraokePlayingTrack()] || SGKaraokeLooking(_track)) return;
    NSArray *kept = SGKaraokeLinesForTrack(_track);
    if (kept && !kept.count) SGLyricsReload(_track);
    else SGLyricsRetry(_track);
    [self tick];
}

@end
