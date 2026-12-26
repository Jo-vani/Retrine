// The redesign's Artists page: Apple Music's logo in place of the name on an artist's page and the effect on it, its
// animated artwork, its photo and how the header sets it, and what the redesign takes off the page. It leads with a
// preview of an artist's page (Kit/SGRPagePreview.h) that follows them.
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPage.h"
#import "Settings/SGPageStyle.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/AnimatedArtwork/SGFanart.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Redesigned/Kit/SGRPagePreview.h"
#import "Redesigned/Kit/SGRActionRow.h"
#import "Redesigned/Kit/SGRHeaderInfo.h"
#import "Redesigned/Kit/SGRMiniatures.h"
#import "Redesigned/Kit/SGRRestyle.h"
#import "Artist.h"
#import "ArtistDiscography.h"
#import "ArtistLogoEffect.h"
#import "ArtistPhotoShape.h"
#import "ArtistHiddenReleases.h"
#import "Shared/SongStats/PopularSettings.inc"

// The releases hidden from an artist's page (ArtistSections.x), by artist and title; swiped to show one again.
@interface SGRHiddenReleasesPage : SGPage
@end

@implementation SGRHiddenReleasesPage {
    NSArray<NSArray<NSString *> *> *_rows;   // artist URI, album URI, title, artist name
}

- (instancetype)init {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = SGL(@"settings.artist.hidden_releases.title", @"Hidden releases");
    return self;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reload];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    SGInsetForBars(self.tableView);
}

- (void)reload {
    NSMutableArray<NSArray<NSString *> *> *rows = [NSMutableArray array];
    [SGRArtistHiddenReleases() enumerateKeysAndObjectsUsingBlock:^(NSString *artist, NSDictionary<NSString *, NSArray<NSString *> *> *releases, BOOL *stop) {
        [releases enumerateKeysAndObjectsUsingBlock:^(NSString *album, NSArray<NSString *> *names, BOOL *stop) {
            [rows addObject:@[artist, album, names[0].length ? names[0] : album, names[1]]];
        }];
    }];
    [rows sortUsingComparator:^NSComparisonResult(NSArray<NSString *> *a, NSArray<NSString *> *b) {
        NSComparisonResult byArtist = [a[3] localizedCaseInsensitiveCompare:b[3]];
        return byArtist != NSOrderedSame ? byArtist : [a[2] localizedCaseInsensitiveCompare:b[2]];
    }];
    _rows = rows;
    [self.tableView reloadData];
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return MAX((NSInteger)_rows.count, 1);
}

- (NSString *)tableView:(UITableView *)table titleForFooterInSection:(NSInteger)section {
    return SGL(@"settings.artist.hidden_releases.footer", @"Touch and hold a release on an artist’s page or its Show all list to hide it there. Swipe one here to show it again.");
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = SGDequeueCell(table, @"release");
    if (!_rows.count) {
        SGFillCell(cell, SGL(@"settings.artist.hidden_releases.empty", @"No hidden releases"), nil, SGGrey(), nil);
    } else {
        NSArray<NSString *> *row = _rows[(NSUInteger)path.row];
        SGFillCell(cell, row[2], row[3], nil, nil);
    }
    return cell;
}

- (BOOL)tableView:(UITableView *)table canEditRowAtIndexPath:(NSIndexPath *)path {
    return _rows.count > 0;
}

- (NSString *)tableView:(UITableView *)table titleForDeleteConfirmationButtonForRowAtIndexPath:(NSIndexPath *)path {
    return SGL(@"settings.artist.hidden_releases.show", @"Show");
}

- (void)tableView:(UITableView *)table commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath *)path {
    if (style != UITableViewCellEditingStyleDelete || !_rows.count) return;
    NSArray<NSString *> *row = _rows[(NSUInteger)path.row];
    SGRArtistSetReleaseHidden(row[0], row[1], nil, nil, NO);
    [self reload];
}
@end

// The mock artist's photo, Spotify's and Apple Music's, and the popular tracks under the header.
static const NSUInteger kPhoto = 6, kApplePhoto = 2, kPopularTracks = 3, kAboutLines = 3;
// The Music, Video and Merch strip: a capsule each, the first lit.
static const NSUInteger kTabs = 3;
static const CGFloat kTab = 24, kTabWidth = 64, kTabGap = 8, kTabBar = 6, kTabBarShare = 0.6;
// The Artist pick and the Release countdown: a card with a cover or a glyph at its leading end and two lines.
static const CGFloat kCardRow = 48, kCardRadius = 10, kCardPad = 8, kCardGlyph = 18, kCardLine = 7, kCardLineGap = 6;
static const CGFloat kCardTitleShare = 0.5, kCardDetailShare = 0.32;   // of the room for text

// A card of the Music list: `leading` (a cover, or a glyph on glass) and a title over a line of detail.
static UIView *addCardRow(SGRPagePreview *card, UIView *leading) {
    UIView *body = [UIView new];
    body.clipsToBounds = YES;
    body.layer.cornerCurve = kCACornerCurveContinuous;
    UIView *title = SGRPreviewBar(SGRPrimary()), *detail = SGRPreviewBar(SGRSecondary());
    for (UIView *view in @[leading, title, detail]) [body addSubview:view];
    __weak SGRPagePreview *weakCard = card;
    UIView *part = [card addPartWithLayout:^CGFloat(UIView *view, CGFloat width, CGFloat unit) {
        // On the field of the photo shown.
        body.backgroundColor = SGRElevated(weakCard.fieldColor);
        CGFloat height = kCardRow * unit, pad = kCardPad * unit, side = height - 2 * pad, line = kCardLine * unit;
        body.frame = CGRectMake(SGRPagePreviewMargin, 0, width - 2 * SGRPagePreviewMargin, height);
        body.layer.cornerRadius = kCardRadius * unit;
        leading.frame = CGRectMake(pad, pad, side, side);
        leading.layer.cornerRadius = kCardRadius / 2 * unit;
        if (leading.subviews.count) SGRPreviewCenter(leading.subviews[0], leading.bounds, kCardGlyph * unit);
        CGFloat x = CGRectGetMaxX(leading.frame) + pad, room = body.bounds.size.width - x - pad, middle = height / 2;
        title.frame = CGRectMake(x, middle - line - kCardLineGap * unit / 2, room * kCardTitleShare, line);
        detail.frame = CGRectMake(x, middle + kCardLineGap * unit / 2, room * kCardDetailShare, line);
        return height;
    }];
    [part addSubview:body];
    return part;
}

// The cut-out round Play over the card's white Play: a circle the row's height in the fill, with the card's play glyph
// cut out of it the way the page's is (SGRCutOutMask), so the field shows through. The white under it is put back as it
// goes.
@interface SGRArtistPreviewCutOut : UIView
@property (nonatomic, weak) UIImageView *glyph;
@property (nonatomic, strong) UIColor *covered;
@end

@implementation SGRArtistPreviewCutOut {
    CALayer *_cut;
    CGSize _cutFor;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize size = self.bounds.size;
    if (_cut && CGSizeEqualToSize(size, _cutFor)) return;
    _cutFor = size;
    UIImage *mask = SGRCutOutMask(self, CGRectMake((size.width - size.height) / 2, 0, size.height, size.height), self.glyph, nil);
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (!_cut) _cut = [CALayer layer];
    _cut.frame = self.bounds;
    _cut.contents = (__bridge id)mask.CGImage;
    _cut.contentsScale = mask.scale;
    self.layer.mask = _cut;
    [CATransaction commit];
}
@end

// The card's white Play: the middle of the header's three controls, in the order Kit/SGRPagePreview.h gives them.
static UIView *previewPlay(UIView *header) {
    __block UIView *controls = nil;
    SGForEachView(header, ^(UIView *view) {
        if (!controls && [view.accessibilityIdentifier isEqualToString:@"retrine.preview.header.controls"]) controls = view;
    });
    return controls.subviews.count == 3 ? controls.subviews[1] : nil;
}

static SGRArtistPreviewCutOut *cutIn(UIView *play) {
    for (UIView *view in play.subviews) if ([view isKindOfClass:SGRArtistPreviewCutOut.class]) return (SGRArtistPreviewCutOut *)view;
    return nil;
}

// The card's Play cut out in `fill`, or nil for its own white Play.
static void showCutOut(UIView *play, UIColor *fill) {
    SGRArtistPreviewCutOut *cut = cutIn(play);
    UIImageView *glyph = nil;
    for (UIView *view in play.subviews) if ([view isKindOfClass:UIImageView.class]) glyph = (UIImageView *)view;
    if (!fill) {
        if (!cut) return;
        play.backgroundColor = cut.covered;
        [cut removeFromSuperview];
        glyph.alpha = 1;
        return;
    }
    if (!cut) {
        cut = [[SGRArtistPreviewCutOut alloc] initWithFrame:play.bounds];
        cut.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        cut.glyph = glyph;
        cut.covered = play.backgroundColor;
        [play insertSubview:cut atIndex:0];
        play.backgroundColor = UIColor.clearColor;
        glyph.alpha = 0;
    }
    cut.backgroundColor = fill;
}

// The logo's effect over the card's wordmark, one still frame of it, drawn while the wordmark is in sight: the card runs
// no clock.
@interface SGRArtistPreviewEffect : SGRLogoEffectView
@end

@implementation SGRArtistPreviewEffect
- (void)layoutSubviews {
    [super layoutSubviews];
    UIImageView *mark = (UIImageView *)self.superview;
    CGSize size = mark.image.size;
    if (size.width <= 0 || size.height <= 0) return;
    CGFloat margin = SGRLogoEffectMargin(self.effect);
    CGRect room = CGRectInset(self.bounds, margin, margin);
    // As the wordmark's own view fits it.
    CGFloat fit = MIN(room.size.width / size.width, room.size.height / size.height);
    CGRect frame = CGRectMake(CGRectGetMidX(room) - size.width * fit / 2, CGRectGetMidY(room) - size.height * fit / 2, size.width * fit, size.height * fit);
    CGFloat white = 1;
    [SGRPrimary() getWhite:&white alpha:NULL];
    [self showImage:mark.image frame:frame room:room ink:SGRPrimary() paper:white < 0.5];
}
@end

static void showEffect(UIImageView *mark, SGRLogoEffect effect) {
    SGRArtistPreviewEffect *view = mark.subviews.firstObject;
    if (effect == SGRLogoEffectOff) {
        [view removeFromSuperview];
        mark.tintColor = SGRPrimary();
        return;
    }
    if (!view) {
        view = [SGRArtistPreviewEffect new];
        view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        __weak UIImageView *weakMark = mark;
        view.drawn = ^{ if (weakMark.subviews.count) weakMark.tintColor = UIColor.clearColor; };
        [mark addSubview:view];
    }
    view.effect = effect;
    CGFloat margin = SGRLogoEffectMargin(effect);
    [UIView performWithoutAnimation:^{ view.frame = CGRectInset(mark.bounds, -margin, -margin); }];
    [view setNeedsLayout];
}

// An artist as the redesign lays it out, from the top: the photo (Apple Music's while asked for, a badge on it while
// its animated artwork is) with the name, or the logo, the listeners and the controls, Play cut out while round Play
// is (Kit/SGRHeaderInfo.h); the Music, Video and Merch strip, the Release countdown and the Artist pick while they are
// kept; the popular tracks; the videos while kept; the discography; About while kept; over them the back button and
// the ⋯.
static SGRPagePreview *artistPreview(NSDictionary<NSString *, NSString *> *names) {
    SGRPagePreview *card = [[SGRPagePreview alloc] initWithLabel:SGL(@"settings.artist.preview.a11y", @"Preview of an artist")];
    SGRPreviewHeader *header = SGRPreviewAddHeader(card, kPhoto, @"livephoto", @"info", SGArtistFollowSymbol(NO, NO));
    UIView *trailing = previewPlay(header.part).superview.subviews.lastObject;
    UIImageView *follow = (UIImageView *)trailing.subviews.lastObject;

    NSMutableArray<UIView *> *tabViews = [NSMutableArray array];
    for (NSUInteger i = 0; i < kTabs; i++) {
        UIView *tab = i == 0 ? SGRPreviewBar(SGRPrimary()) : SGRPreviewGlass();
        [tab addSubview:SGRPreviewBar(i == 0 ? UIColor.blackColor : SGRSecondary())];
        [tabViews addObject:tab];
    }
    UIView *tabs = [card addPartWithLayout:^CGFloat(UIView *view, CGFloat width, CGFloat unit) {
        CGFloat height = kTab * unit, tabWidth = kTabWidth * unit, bar = kTabBar * unit;
        [tabViews enumerateObjectsUsingBlock:^(UIView *tab, NSUInteger i, BOOL *stop) {
            tab.frame = CGRectMake(SGRPagePreviewMargin + i * (tabWidth + kTabGap * unit), 0, tabWidth, height);
            tab.layer.cornerRadius = height / 2;
            tab.subviews[0].frame = CGRectMake(tabWidth * (1 - kTabBarShare) / 2, (height - bar) / 2, tabWidth * kTabBarShare, bar);
        }];
        return height;
    }];
    for (UIView *tab in tabViews) [tabs addSubview:tab];
    tabs.accessibilityLabel = names[SGRKeyArtistHideTabs];

    UIView *calendar = SGRPreviewGlass();
    SGRPreviewAddSymbol(calendar, @"calendar", SGRPrimary());
    UIView *countdown = addCardRow(card, calendar);
    countdown.accessibilityLabel = names[SGRKeyArtistHideCountdown];
    UIView *pick = addCardRow(card, SGRPreviewCover(kPhoto + 1));
    pick.accessibilityLabel = names[SGRKeyArtistHidePick];
    SGRPreviewAddTracks(card, kPopularTracks, YES, kPhoto + 2);
    UIView *videos = SGRPreviewAddShelf(card, names[SGRKeyArtistHideVideos], kPhoto + 3, SGRPreviewTilesWide);
    videos.accessibilityLabel = names[SGRKeyArtistHideVideos];
    SGRPreviewAddShelf(card, nil, kPhoto + 4, SGRPreviewTilesSquare);
    UIView *about = SGRPreviewAddParagraph(card, kAboutLines);
    about.accessibilityLabel = names[SGRKeyArtistHideAbout];
    SGRPreviewAddTopBar(card);

    card.state = ^id<NSObject> {
        NSMutableDictionary *state = [NSMutableDictionary dictionary];
        state[SGRKeyArtistLogo] = @(SGEnabled(SGRKeyArtistLogo));
        state[SGRKeyArtistLogoEffect] = @(SGRArtistLogoEffect());
        state[SGRKeyArtistPhotoStyle] = @(SGRArtistPhotoStyleNow());
        NSArray *sources = SGArtistSourceOrder();
        state[SGRKeyArtistMotion] = @(SGEnabled(SGRKeyArtistMotion));
        state[SGRKeyArtistApplePhoto] = @([sources.firstObject isEqual:SGArtworkApple]);
        state[SGRKeyArtistHideVideos] = @(SGEnabled(SGRKeyArtistHideVideos));
        state[SGRKeyArtistHideTabs] = @(SGEnabled(SGRKeyArtistHideTabs));
        state[SGRKeyArtistHidePick] = @(SGHidden(SGRKeyArtistHidePick));
        state[SGRKeyArtistHideCountdown] = @(SGHidden(SGRKeyArtistHideCountdown));
        state[SGRKeyArtistHideAbout] = @(SGHidden(SGRKeyArtistHideAbout));
        // As SGRHeaderInfo.m asks: cut out only round.
        state[SGRKeyArtistCutOutPlay] = @(SGFlag(SGRKeyArtistRoundPlay, NO) && SGFlag(SGRKeyArtistCutOutPlay, NO));
        state[SGRKeyAccentPlay] = @(SGFlag(SGRKeyAccentPlay, NO));
        state[SGKeyArtistFollowHeart] = @(SGFlag(SGKeyArtistFollowHeart, NO));
        return state;
    };
    card.moved = ^{
        SGRArtistPreviewEffect *view = header.logoView.subviews.firstObject;
        view.shown = SGRViewInViewport(header.logoView, CGRectNull);
    };
    card.apply = ^(SGRPagePreview *preview, NSDictionary *state) {
        BOOL (^on)(NSString *) = ^BOOL(NSString *key) { return [state[key] boolValue]; };
        BOOL logo = on(SGRKeyArtistLogo), motion = on(SGRKeyArtistMotion), applePhoto = on(SGRKeyArtistApplePhoto);
        SGRLogoEffect effect = logo ? (SGRLogoEffect)[state[SGRKeyArtistLogoEffect] integerValue] : SGRLogoEffectOff;
        SGRArtistPhotoStyle style = (SGRArtistPhotoStyle)[state[SGRKeyArtistPhotoStyle] integerValue];
        CGFloat aspect = SGRArtistPhotoAspect(style), rounding = SGRArtistPhotoRounding(style);
        SGRArtistPreviewEffect *shownEffect = header.logoView.subviews.firstObject;
        // The photo shown, and the page's field and the header's dissolve in its color, as ArtistHeader.x takes it.
        NSUInteger photo = applePhoto ? kApplePhoto : kPhoto;
        UIView *play = previewPlay(header.part);
        UIColor *fill = !on(SGRKeyArtistCutOutPlay) ? nil : on(SGRKeyAccentPlay) ? SGRAccent() : UIColor.whiteColor;
        BOOL cutShown = cutIn(play) != nil;
        NSString *symbol = SGArtistFollowSymbol(on(SGKeyArtistFollowHeart), NO);
        UIImage *icon = [UIImage systemImageNamed:symbol withConfiguration:follow.image.configuration];
        if (shownEffect.effect != effect || header.coverAspect != aspect || header.coverRounding != rounding || header.showsLogo != logo || header.badge.alpha != motion || header.cover != photo || cutShown != (fill != nil) || ![follow.image isEqual:icon]) {
            [preview revealPart:header.part];
        }
        follow.image = icon;
        header.showsLogo = logo;
        showEffect(header.logoView, effect);
        header.fullCover = style == SGRArtistPhotoClassic;
        header.coverAspect = aspect;
        header.coverRounding = rounding;
        header.badge.alpha = motion;
        header.cover = photo;
        showCutOut(play, fill);
        NSMutableArray<NSString *> *headerNames = [NSMutableArray array];
        if (style != SGRArtistPhotoClassic) [headerNames addObject:names[SGRKeyArtistPhotoStyle]];
        if (logo) [headerNames addObject:SGL(@"settings.artist.preview.logos", @"Artist logos")];
        if (effect != SGRLogoEffectOff) [headerNames addObject:names[SGRKeyArtistLogoEffect]];
        for (NSString *key in @[SGRKeyArtistMotion, SGRKeyArtistApplePhoto, SGRKeyArtistCutOutPlay, SGKeyArtistFollowHeart]) if (on(key)) [headerNames addObject:names[key]];
        header.part.accessibilityLabel = SGRPreviewList(headerNames);
        [preview setPart:tabs shown:!on(SGRKeyArtistHideTabs)];
        [preview setPart:countdown shown:!on(SGRKeyArtistHideCountdown)];
        [preview setPart:pick shown:!on(SGRKeyArtistHidePick)];
        [preview setPart:videos shown:!on(SGRKeyArtistHideVideos)];
        [preview setPart:about shown:!on(SGRKeyArtistHideAbout)];
    };
    return card;
}

static void fanartPrompt(void) {
    NSString *title = SGL(@"settings.artist.fanart.title", @"Fanart.tv logos");
    NSString *message = SGFanartProjectKey()
        ? SGL(@"settings.artist.fanart.project_message", @"Retrine includes a project key. You can add your own personal key here. Remove it to go back to the project key.")
        : SGL(@"settings.artist.fanart.message", @"Add your personal key to check MusicBrainz for the artist’s Spotify link and fanart.tv for a logo. Remove the key to turn this off.");
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    __weak UIAlertController *weak = alert;
    NSString *(^input)(void) = ^{ return [weak.textFields.firstObject.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]; };
    UIViewController *presenter = SGTopController();
    void (^store)(NSString *) = ^(NSString *key) {
        if (!SGFanartSaveKey(key)) {
            SGPresentInformation(presenter, title, SGL(@"settings.artist.fanart.error", @"Couldn’t update the key in Keychain. Try again."));
        }
    };
    UIAlertAction *save = [UIAlertAction actionWithTitle:SGL(@"common.save", @"Save") style:UIAlertActionStyleDefault
        handler:^(UIAlertAction *action) { store(input()); }];
    save.enabled = NO;
    __weak UIAlertAction *weakSave = save;
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = SGL(@"settings.artist.fanart.placeholder", @"Personal API key");
        field.secureTextEntry = YES;
        field.autocapitalizationType = UITextAutocapitalizationTypeNone;
        field.autocorrectionType = UITextAutocorrectionTypeNo;
        [field addAction:[UIAction actionWithHandler:^(UIAction *action) {
            weakSave.enabled = SGFanartValidKey(input());
        }] forControlEvents:UIControlEventEditingChanged];
    }];
    [alert addAction:save];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"settings.artist.fanart.get", @"Get a personal key")
        style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) { SGOpenURL(@"https://fanart.tv/get-an-api-key/"); }]];
    if (SGFanartHasPersonalKey()) [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.remove", @"Remove")
        style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) { store(nil); }]];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
    SGPresentDark(alert);
    [presenter presentViewController:alert animated:YES completion:nil];
}

UIViewController *SGRArtistSettingsPage(void) {
    NSArray<SGModRow *> *appleMusic = @[
        SGRWithLooks(SGAppliesAtOnce(SGSwitchRow(SGL(@"settings.artist.logos.title", @"Use Apple Music logos"), SGL(@"settings.artist.logos.subtitle", @"Touch and hold an artist’s name or logo to choose your own."), SGRKeyArtistLogo)), SGRMiniatureArtistName, SGRMiniatureArtistLogo),
        SGAppliesAtOnce(SGSwitchRow(SGL(@"settings.artist.motion.title", @"Animated artist artwork"), nil, SGRKeyArtistMotion)),
    ];
    NSArray<SGModRow *> *hide = @[
        SGHiddenAtFirstRow(SGL(@"settings.artist.hide.videos.title", @"Videos"), SGL(@"settings.artist.hide.videos.subtitle", @"In the Music list, and in the Video tab"), SGRKeyArtistHideVideos),
        SGHiddenAtFirstRow(SGL(@"settings.artist.hide.tabs.title", @"Music, Video and Merch tabs"), SGL(@"settings.artist.hide.tabs.subtitle", @"Without them the Music list is the page"), SGRKeyArtistHideTabs),
        SGShownRow(SGL(@"settings.artist.hide.pick.title", @"Artist pick"), nil, SGRKeyArtistHidePick),
        SGShownRow(SGL(@"settings.artist.hide.countdown.title", @"Release countdown"), SGL(@"settings.artist.hide.countdown.subtitle", @"The pre-save of an upcoming release"), SGRKeyArtistHideCountdown),
        SGShownRow(SGL(@"settings.artist.hide.about.title", @"About"), nil, SGRKeyArtistHideAbout),
    ];
    // Round Play's only row; the cut-out waits on it.
    SGModRow *roundPlay = SGOptionRow(SGL(@"settings.appearance.round_artist_play.title", @"Round artist Play"),
        SGL(@"settings.appearance.round_artist_play.subtitle", @"On artist pages, Play is a round button with its symbol alone"),
        SGRKeyArtistRoundPlay);
    SGModRow *cutOut = SGOptionRow(SGL(@"settings.artist.cut_out_play.title", @"Cut-out Play"), nil, SGRKeyArtistCutOutPlay);
    cutOut.waitsOn = SGRKeyArtistRoundPlay;
    SGModRow *accentPlay = SGOptionRow(SGL(@"settings.artist.accent_play.title", @"Accent Play button"), nil, SGRKeyAccentPlay);
    accentPlay.waitsOn = SGRKeyArtistCutOutPlay;
    accentPlay.visible = ^BOOL { return SGFlag(SGRKeyArtistRoundPlay, NO) && SGFlag(SGRKeyArtistCutOutPlay, NO); };
    NSArray<SGModRow *> *play = @[roundPlay, cutOut, accentPlay];
    SGModRow *follow = SGOptionRow(SGL(@"settings.artist.follow_heart.title", @"Heart icon for Follow"), nil, SGKeyArtistFollowHeart);
    void (^applyLook)(NSInteger) = ^(NSInteger index) {
        [NSNotificationCenter.defaultCenter postNotificationName:SGRArtistLookDidChange object:nil];
    };
    SGModRow *style = SGSearchIdentified(SGChoiceRow(SGL(@"settings.artist.header_style.title", @"Header style"), nil, SGRKeyArtistPhotoStyle,
        @[SGL(@"settings.artist.header_style.classic", @"Classic"), SGL(@"settings.artist.header_style.portrait", @"Portrait"),
          SGL(@"settings.artist.header_style.circle", @"Circle")], SGRArtistPhotoClassic), SGRKeyArtistPhotoStyle);
    style.choiceNotes = @[SGL(@"settings.artist.header_style.classic.note", @"The photo across the top of the page"),
                          SGL(@"settings.artist.header_style.portrait.note", @"The photo as a tall card over a blur of itself"),
                          SGL(@"settings.artist.header_style.circle.note", @"The photo in a circle over a blur of itself")];
    style.chosen = applyLook;
    // In SGRLogoEffect's order.
    SGModRow *effect = SGSearchIdentified(SGChoiceRow(SGL(@"settings.artist.logo_effect.title", @"Logo effect"),
        SGL(@"settings.artist.logo_effect.subtitle", @"On artist logos, yours too"), SGRKeyArtistLogoEffect, @[
        SGL(@"common.off", @"Off"),
        SGL(@"settings.artist.logo_effect.sheen", @"Sheen"),
        SGL(@"settings.artist.logo_effect.chrome", @"Chrome"),
        SGL(@"settings.artist.logo_effect.gold", @"Gold foil"),
        SGL(@"settings.artist.logo_effect.holographic", @"Holographic"),
        SGL(@"settings.artist.logo_effect.neon", @"Neon glow"),
        SGL(@"settings.artist.logo_effect.glass", @"Frosted glass"),
        SGL(@"settings.artist.logo_effect.emboss", @"Emboss"),
        SGL(@"settings.artist.logo_effect.rainbow", @"Rainbow"),
        SGL(@"settings.artist.logo_effect.sparkle", @"Sparkle"),
        SGL(@"settings.artist.logo_effect.pearl", @"Mother-of-pearl"),
    ], SGRLogoEffectOff), SGRKeyArtistLogoEffect);
    effect.chosen = applyLook;
    SGModRow *tilt = SGSwitchRow(SGL(@"settings.artist.logo_tilt.title", @"Reacts to tilt"),
        SGL(@"settings.artist.logo_tilt.subtitle", @"The logo effect’s light moves as you tilt the phone"), SGRKeyArtistLogoTilt);
    tilt.visible = ^BOOL { return SGRArtistLogoEffect() != SGRLogoEffectOff; };
    tilt.changed = ^(BOOL on) { applyLook(on); };
    SGModRow *logos = SGAppliesAtOnce(SGSwitchRow(SGL(@"settings.artist.fanart.title", @"Fanart.tv logos"),
        SGL(@"settings.artist.fanart.lookup", @"Find missing logos using the artist’s public Spotify link, MusicBrainz and fanart.tv."), SGKeyFanartLogos));
    logos.changed = ^(BOOL on) { [NSNotificationCenter.defaultCenter postNotificationName:SGFanartKeyDidChange object:nil]; };
    SGModRow *keyRow = SGStatActionRow(SGL(@"settings.artist.fanart.placeholder", @"Personal API key"),
        SGL(@"settings.artist.fanart.subtitle", @"Find a logo when there’s no custom or Apple Music logo."),
        ^NSString *{
            if (SGFanartHasPersonalKey()) return SGL(@"common.on", @"On");
            return SGFanartProjectKey() ? SGL(@"settings.artist.fanart.optional", @"Optional") : SGL(@"common.off", @"Off");
        }, ^{ fanartPrompt(); });
    keyRow.waitsOn = SGKeyFanartLogos;
    NSArray<SGModRow *> *header = @[
        SGAppliesAtOnce(style), SGAppliesAtOnce(effect), SGAppliesAtOnce(tilt),
        logos, keyRow,
        SGSearchIdentified(SGArtistSourcesRow(), SGKeyArtistPhotoSources),
        SGOptionRow(SGL(@"settings.artist.adaptive_photo.title", @"Picture-aware photo"),
            SGL(@"settings.artist.adaptive_photo.subtitle", @"Picks the page colour from the photo, leaving faces out"), SGRKeyArtistAdaptivePhoto),
        SGOptionRow(SGL(@"settings.artist.listeners_in_about.title", @"Monthly listeners in About"),
            SGL(@"settings.artist.listeners_in_about.subtitle", @"Spotify’s About shows the count. Hide About to keep it under the artist’s name."), SGRKeyArtistListenersInAbout),
        SGAppliesAtOnce(follow),
    ];
    // The card names what it shows by the rows' own titles, by their keys.
    NSMutableDictionary<NSString *, NSString *> *names = [NSMutableDictionary dictionary];
    names[follow.key] = follow.title;
    names[SGRKeyArtistPhotoStyle] = style.title;
    names[SGRKeyArtistLogoEffect] = effect.title;
    names[SGRKeyArtistApplePhoto] = SGL(@"settings.artist.apple_photo.title", @"Apple Music artist photo");
    for (NSArray<SGModRow *> *rows in @[appleMusic, play, hide]) for (SGModRow *row in rows) names[row.key] = row.title;
    SGModRow *hiddenReleases = SGPageRow(SGL(@"settings.artist.hidden_releases.title", @"Hidden releases"),
                                         ^UIViewController *{ return [SGRHiddenReleasesPage new]; });
    hiddenReleases.value = ^NSString *{
        NSUInteger count = 0;
        for (NSDictionary *releases in SGRArtistHiddenReleases().allValues) count += releases.count;
        return @(count).stringValue;
    };

    return SGRPagePreviewPage(SGL(@"settings.artist.title", @"Artists"), artistPreview(names), SGRestartNote, @[
        SGNotedSection(SGL(@"settings.artist.apple_music.header", @"Apple Music"), appleMusic,
                       SGL(@"settings.artist.apple_music.note", @"Only the artist's name is sent to Apple Music.")),
        SGNotedSection(SGL(@"settings.artist.play.header", @"Play"), play,
                       SGL(@"settings.artist.cut_out_play.footer", @"The triangle is cut out of the button.")),
        SGSection(SGL(@"settings.artist.header.header", @"Header"), header),
        SGPopularSettings(),
        SGSection(SGL(@"settings.visibility.on_page", @"On the page"), hide),
        SGNotedSection(SGL(@"settings.artist.releases.header", @"Releases"), @[
            SGAppliesAtOnce(SGOptionRow(SGL(@"settings.artist.releases.featured.title", @"Include featured releases"),
                SGL(@"settings.artist.releases.featured.subtitle", @"Show guest appearances in Latest releases on artist pages and in Home › Following."), SGRKeyFeaturedReleases)),
            hiddenReleases],
                       SGL(@"settings.artist.hidden_releases.note", @"Touch and hold a release on an artist’s page to hide it from that artist’s page and Show all list. Spotify itself is not changed.")),
    ]);
}
