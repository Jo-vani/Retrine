#import "Core/SGCore.h"
#import "Shared/AppBackground/SGAppBackgroundSettings.h"
#import "Core/SGOptionalWork.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/ArtworkManager/SGArtworkItems.h"
#import "Redesigned/ArtworkStudio/SGRArtworkStudio.h"
#import "Shared/AppIcon/AppIcon.h"
#import "Shared/Fonts/Fonts.h"
#import "Shared/PlanLabel/PlanLabel.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"
#import "Redesigned/Player/Player.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Pages.h"
#import "Appearance/Studio.h"
#import "SGFontPreview.h"
#import "RedesignHelp.h"
#import "Shared/ArtistBlock/ArtistBlock.h"
#import "Shared/Gestures/Gestures.h"
#import "Shared/Gestures/TapActions.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsMeanings/Meanings.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/Player/PlayerSettings.h"
#import "Shared/Player/QueueToast.h"
#import "Shared/Player/SongMenu.h"
#import "Shared/TrackColors/TrackColorSettings.h"
#import "Shared/Player/AudioQuality.h"
#import "Shared/Player/SpeedPitch.h"
#import "Shared/Sing/Sing.h"
#import "Shared/SongStats/SongStats.h"
#import "Native/Appearance/Appearance.h"
#import "Core/SGVisualMode.h"
#import "Core/SGAccentWash.h"
#import "Native/Navbar/Navbar.h"
#import "Native/NowPlayingBar/NowPlayingBar.h"
#import "Native/Player/NowPlaying.h"
#import "Shared/LiveActivity/LiveActivity.h"
#import "Shared/Lossless/SGLossless.h"
#import "Shared/VitrineDJ/SGDJMatches.h"
#import "Shared/VitrineDJ/VitrineDJ.h"
#import "Shared/LocalFiles/LocalAudioImport.h"
#import "Shared/LocalFiles/LocalMusicStore.h"
#import "Redesigned/Lyrics/LyricsText.h"
#import "Redesigned/Lyrics/LyricsLook.h"
#import "Redesigned/Lyrics/LyricsTools.h"
#import "Redesigned/Lyrics/AutoTranslation.h"
#import "Redesigned/Navbar/Navbar.h"
#import "Redesigned/NowPlayingBar/NowPlayingBar.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Redesigned/Kit/SGRPagePreview.h"
#import "Redesigned/Search/Search.h"
#import "Redesigned/Library/Library.h"
#import "Native/Home/Home.h"
#import "Redesigned/Home/Home.h"
#import "Shared/Flags/Flags.h"
#import "Shared/AdBlock/AdBlock.h"

NSString *SGRedesignedUIInfoText(void) {
    return SGL(@"settings.redesign.info", @"Redesigned uses Retrine's Apple Music-inspired interface. Native keeps Spotify's interface. Appearance settings are separate for each look; shared features work in both. Switching requires a restart.");
}

static void lookWillChange(void) {
    SGRestartWillChange(SGKeyRedesign, ^id { return @(SGRedesignedUIStored()); });
}

// Below iOS 26 the redesign also needs SGKeyRedesignUntested (Core/SGUIMode.h): whoever calls this has
// shown the warning. Turning it off takes that back, so turning it on again warns again.
void SGSetRedesignedUI(BOOL on) {
    lookWillChange();
    SGSetEnabled(SGKeyRedesign, on);
    SGSetEnabled(SGKeyRedesignUntested, on && !SGRedesignAvailable());
}

NSString *SGRedesignUntestedWarning(void) {
    return [NSString stringWithFormat:SGL(@"settings.redesign.untested.alert.message", @"On iOS %@ the redesign uses a dark blur. On supported devices you can try Legacy Liquid Glass in Appearance. The redesign is untested here: pages may not fit, and Spotify may freeze at startup. If it cannot start, the next launch goes back to Native."),
            UIDevice.currentDevice.systemVersion];
}

// Below iOS 26 the switch stores the warning's key, not the look's: it is on only once the warning has
// been accepted, which restarts Spotify at once, so the switch never reads on for a look that is not coming.
static SGModRow *untestedRow(void) {
    SGModRow *row = SGOptionRow(SGL(@"settings.redesign.title", @"Redesigned UI"), [NSString stringWithFormat:SGL(@"settings.redesign.untested.subtitle", @"Untested on iOS %@"), UIDevice.currentDevice.systemVersion], SGKeyRedesignUntested);
    row.glows = YES;
    row.help = ^{ SGShowRedesignHelp(); };
    row.searchKeywords = SGRedesignedUIInfo;
    row.willChange = ^{ lookWillChange(); };
    row.changed = ^(BOOL on) {
        if (!on) {
            SGSetRedesignedUI(NO);
            return;
        }
        SGSetEnabled(SGKeyRedesignUntested, NO);   // the page reloads to off; the warning's button turns it on
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:SGL(@"settings.redesign.confirm.alert.title", @"Turn on the redesign?")
            message:[SGRedesignUntestedWarning() stringByAppendingString:SGL(@"settings.redesign.confirm_restart.alert.message", @"\n\nSpotify restarts to turn it on.")]
            preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:SGL(@"settings.redesign.action.turn_on_and_restart", @"Turn On and Restart") style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            SGSetRedesignedUI(YES);
            SGRestartSpotify();
        }]];
        SGPresentDark(alert);
        [SGTopController() presentViewController:alert animated:YES completion:nil];
    };
    return SGWithTile(SGAppliesAtOnce(row), @"sparkles", UIColor.systemIndigoColor);
}

SGModRow *SGRedesignedUIRow(void) {
    if (!SGRedesignAvailable()) return untestedRow();
    SGModRow *redesign = SGOptionRow(SGL(@"settings.redesign.title", @"Redesigned UI"), nil, SGKeyRedesign);
    redesign.glows = YES;
    redesign.help = ^{ SGShowRedesignHelp(); };
    redesign.searchKeywords = SGRedesignedUIInfo;
    redesign.changed = ^(BOOL on) { SGSetRedesignedUI(on); };
    return SGWithTile(redesign, @"sparkles", UIColor.systemIndigoColor);
}

// The words the search finds these rows by besides their titles (SGModRow.searchKeywords): what the settings are
// called elsewhere, and what people call what they change, in this language.
static void foundBy(NSArray<SGModRow *> *rows, NSString *keywords) {
    for (SGModRow *row in rows) {
        NSString *specific = row.searchKeywords;
        SGSearchKeywords(row, specific.length ? [NSString stringWithFormat:@"%@\n%@", specific, keywords] : keywords);
    }
}

// The name the search remembers a page row of these pages as when its results lead there (SGModRow.searchIdentifier):
// a page row has no key to be named by, and the name must not be its title, which the language changes. Pages whose
// rows differ by look are under a look-named row already, or say the look here.
static SGModRow *named(SGModRow *row, NSString *name) {
    return SGSearchIdentified(row, [NSString stringWithFormat:@"page.%@", name]);
}

static SGModRow *visualModeRow(void) {
    NSArray *names = @[SGL(@"settings.visual_mode.normal", @"Normal"),
                       SGL(@"settings.visual_mode.day", @"Aero Day"),
                       SGL(@"settings.visual_mode.night", @"Aero Night"),
                       SGL(@"settings.visual_mode.pixel", @"Pixel City"),
                       SGL(@"settings.visual_mode.bubbles", @"Bubbles"),
                       SGL(@"settings.visual_mode.night_city", @"Night City"),
                       SGL(@"settings.visual_mode.periapsis", @"Periapsis"),
                       SGL(@"settings.visual_mode.rain", @"Digital Rain"),
                       SGL(@"settings.visual_mode.aurora", @"Aurora"),
                       SGL(@"settings.visual_mode.sundown", @"Route 66")];
    SGModRow *visual = SGChoiceRow(SGL(@"settings.visual_mode.title", @"Visual mode"), nil, SGKeyVisualMode, names, SGModeNormal);
    visual.choiceThumbnail = ^UIImage *(NSUInteger index) {
        NSString *name = SGModeWallpaperName((SGVisualMode)index);
        if (!name) return [UIImage systemImageNamed:@"circle.lefthalf.filled"];
        NSString *path = [SGResourceBundle().resourcePath stringByAppendingPathComponent:name];
        UIImage *art = path ? [UIImage imageWithContentsOfFile:path] : nil;
        return [art imageByPreparingThumbnailOfSize:CGSizeMake(120, 186)];
    };
    visual.choiceFooter = SGL(@"settings.visual_mode.footer", @"Restart Spotify to apply. Choose Default in Background to see the wallpaper. Normal restores your theme.");
    SGSearchKeywords(visual, [names componentsJoinedByString:@" "]);
    return SGWithSymbol(SGNeedsRestart(visual), @"sun.horizon.fill");
}

UIViewController *SGAppearancePage(void) {
    BOOL redesign = SGRedesignedUIStored();
    // The rows the studio's swatches stand in for, by the names the look's builders give them.
    NSSet<NSString *> *swatched = [NSSet setWithObjects:SGRKeyAccent, @"menu.redesigned.accentPreset",
                                                        SGKeyAccent, @"menu.native.accentPreset", nil];
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    for (SGModSection *section in redesign ? SGRAppearanceSections() : SGNativeAppearanceSections()) {
        NSMutableArray<SGModRow *> *rows = [NSMutableArray array];
        for (SGModRow *row in section.rows)
            if (!row.searchIdentifier || ![swatched containsObject:row.searchIdentifier]) [rows addObject:row];
        if (!rows.count) continue;
        foundBy(rows, SGL(@"settings.search.appearance.look.keywords", @"theme colour color accent typeface amoled black dark"));
        section.rows = rows;
        [sections addObject:section];
    }
    SGModRow *wash = SGBlockSwitchRow(SGL(@"settings.appearance.tint.title", @"Tint backgrounds"),
        SGL(@"settings.appearance.tint.detail", @"Add a soft tint using your accent color. Each color remembers its own setting."),
        ^BOOL{ return SGAccentWashEnabled(SGAccentWashRGB(redesign)); },
        ^(BOOL on) { SGSetAccentWashEnabled(SGAccentWashRGB(redesign), on); });
    SGWithSymbol(SGSearchIdentified(wash, @"appearance.tint"), @"paintbrush.pointed");
    NSMutableArray *background = [NSMutableArray array];
    if (redesign) [background addObject:visualModeRow()];
    [background addObjectsFromArray:@[SGAppBackgroundRow(), SGAppliesAtOnce(wash)]];
    [sections insertObject:SGSection(nil, background) atIndex:0];
    NSString *menus = SGL(@"menu.section", @"Menus");
    SGModRow *album = SGOptionRow(SGL(@"menu.song_album.title", @"Album in song menus"),
        SGL(@"menu.song_album.subtitle", @"Show the album name next to the artist in a song’s More menu"), SGKeySongMenuAlbum);
    SGSearchKeywords(album, SGL(@"menu.song_album.keywords", @"track context menu subtitle playlist player"));
    SGWithSymbol(album, @"opticaldisc");
    SGModSection *menuSection = nil;
    for (SGModSection *section in sections) {
        if ([section.title isEqualToString:menus]) menuSection = section;
    }
    if (menuSection) menuSection.rows = [menuSection.rows arrayByAddingObject:album];
    else [sections addObject:SGSection(menus, @[album])];
    NSString *pagesHeader = SGL(@"settings.appearance.pages.header", @"Pages & badges");
    SGModRow *planLabel = SGPlanLabelRow();
    SGModSection *pagesSection = nil;
    for (SGModSection *section in sections) {
        if ([section.title isEqualToString:pagesHeader]) {
            pagesSection = section;
            break;
        }
    }
    if (planLabel && pagesSection) {
        pagesSection.rows = [pagesSection.rows arrayByAddingObject:planLabel];
    } else if (planLabel) {
        [sections addObject:SGSection(pagesHeader, @[planLabel])];
    }
    [sections addObject:SGAppFontSection([SGFontPreview new])];
    SGModRow *studio = named(SGPageRow(SGL(@"studio.title", @"Cover & Logo Studio"), ^UIViewController *{
        return SGRArtworkManager();
    }), @"appearance.artworkStudio");
    studio.value = ^NSString *{ return SGArtworkCount(); };
    SGSearchKeywords(studio, SGL(@"studio.keywords", @"custom album covers artist logos artwork photos design effects focus scale"));
    [sections addObject:SGSection(nil, @[SGWithSymbol(studio, @"photo.stack")])];
    NSString *note = redesign
        ? SGL(@"settings.appearance.intro", @"Explicit badge applies immediately. Restart Spotify to apply Saved mark and some color and layout changes.")
        : SGL(@"settings.appearance.native.note", @"Explicit badge applies immediately. Some color and layout changes require restarting Spotify.");
    return SGStudioAppearancePage(sections, note, wash);
}

UIViewController *SGNavbarPage(void) {
    return SGRedesignedUIStored() ? SGRNavbarSettingsPage() : SGNavbarSettingsPage();
}

UIViewController *SGSearchLibrarySettingsPage(void) {
    NSString *title = SGL(@"settings.main.search_library.title", @"Search & Library");
    NSString *search = SGL(@"settings.search_tab.title", @"Search");
    SGModSection *streams = SGSection(SGL(@"settings.streams.show", @"Show Spotify stream counts"), @[
        SGOptionRow(SGL(@"settings.search_tab.results.header", @"Search results"), nil, SGKeySearchStreams),
        SGOptionRow(SGL(@"settings.tabbar.tab.liked_songs", @"Liked Songs"), nil, SGKeyLikedStreams),
        SGOptionRow(SGL(@"settings.streams.artist_liked", @"Liked Songs by artist"), nil, SGKeyArtistLikedStreams),
    ]);
    if (SGRedesignedUIStored()) {
        SGModSection *library = SGRLibrarySection();
        return SGRPairedPreviewPage(title, SGRSearchPreview(), SGRLibraryPreview(), @[search, library.title], SGRestartNote,
                                    [SGRSearchSections() arrayByAddingObjectsFromArray:@[library, streams]]);
    }
    return [[SGModPage alloc] initWithTitle:title intro:SGRestartNote sections:@[
        SGSection(search, @[SGSearchKeywords(SGShownRow(SGL(@"settings.search_tab.hide.watch_feeds.title", @"Video carousels"), nil, SGKeyHideSearchVideos),
                            SGL(@"settings.privacy.hide_search_carousel.title", @"Hide the video carousel in Search"))]),
        SGNativeLibrarySection(),
        streams,
    ] footer:nil];
}

UIViewController *SGAPIKeysPage(void) {
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    NSArray<SGModRow *> *keys = @[SGGeminiKeyRow(), SGClaudeKeyRow(), SGOpenAIKeyRow()];
    NSArray<NSString *> *notes = @[
        SGL(@"settings.dj.retrine.gemini", @"Google gets a song's lyrics when you translate it with Gemini, and your request when Retrine DJ asks Gemini. Use your own key from Google AI Studio. It stays on this iPhone."),
        SGL(@"settings.dj.retrine.claude", @"Anthropic gets a song's lyrics when you translate it with Claude, and your request when Retrine DJ asks Claude. Use your own key from the Claude Console. It stays on this iPhone."),
        SGL(@"settings.dj.retrine.openai", @"The server below gets a song's lyrics when you translate it there, and your request when Retrine DJ asks it. It is OpenAI's own unless you name another, such as OpenRouter, or an Ollama on your network (http works for local addresses). The key stays on this iPhone; for a server without keys, copy any word and paste that."),
    ];
    for (SGLyricsAI service = SGLyricsAIGemini; service <= SGLyricsAIOpenAI; service++) {
        SGModRow *provider = SGLyricsAIServiceRow(service);
        SGModRow *key = keys[service];
        key.searchIdentifier = [provider.searchIdentifier stringByAppendingString:@".key"];
        key.title = [NSString stringWithFormat:SGL(@"settings.api_keys.provider_key", @"%@ API key"), provider.title];
        SGModSection *section = SGNotedSection(sections.count ? nil : SGL(@"settings.lyrics.translation_ai.services.header", @"Services"), @[provider, key], notes[service]);
        section.searchTitle = provider.title;
        [sections addObject:section];
    }
    [sections addObject:SGSection(SGL(@"settings.translation.title", @"Translation"), @[SGSearchIdentified(SGDeepLKeyRow(), @"apiKeys.deepL")])];
    [sections addObject:SGSection(SGL(@"settings.lyrics.accounts.header", @"Source accounts"),
        @[SGSearchIdentified(SGSpicyLyricsKeyRow(), @"apiKeys.spicy"), SGSearchIdentified(SGDeezerARLRow(), @"apiKeys.deezer")])];
    [sections addObject:SGNotedSection(nil, @[SGSearchIdentified(SGLyricsAITimeoutRow(), SGKeyAITimeout)],
                                      SGL(@"settings.api_keys.timeout", @"How long an AI or a translator may take to answer."))];
    return [[SGModPage alloc] initWithTitle:SGL(@"settings.dj.retrine.keys", @"API keys")
        intro:SGL(@"settings.dj.retrine.keys_intro", @"Your own keys, for lyrics and Retrine DJ. They stay in this iPhone's Keychain, and a settings backup leaves them out.")
        sections:sections footer:nil];
}

static UIViewController *translationPage(BOOL redesigned) {
    // The on-device translators lead the services: they need no key or account.
    SGModRow *prompt = SGLyricsTranslationPromptRow();
    NSMutableArray *services = [NSMutableArray arrayWithObject:prompt];
    [services addObjectsFromArray:SGOnDeviceTranslatorRows()];
    [services addObjectsFromArray:@[SGBingTranslateRow(), SGGoogleTranslateRow()]];
    NSMutableArray *language = [NSMutableArray arrayWithObjects:SGLyricsTranslationLanguageRow(), SGRAutoTranslationRow(), SGRAutoTranslationOrderRow(), nil];
    NSMutableArray *options = [NSMutableArray array];
    if (redesigned) {
        [language addObjectsFromArray:@[SGTranslateEverySongRow(), SGLyricsLanguageRulesRow(), SGTranslateTitlesRow()]];
        [options addObjectsFromArray:@[SGLyricsPronunciationNotationRow(), SGLyricsCulturalNotesRow()]];
    }
    [options addObject:SGSavedTranslationsRow()];
    return [[SGModPage alloc] initWithTitle:SGL(@"settings.lyrics.translation_ai.title", @"Translation & AI")
        intro:SGL(@"settings.api_keys.lyrics_note", @"Set your translation keys and models in Mod Settings under API keys.") sections:@[
        SGSection(SGL(@"settings.lyrics.translation_ai.automatic.header", @"Automatic translation"), language),
        SGNotedSection(SGL(@"settings.lyrics.translation_ai.services.header", @"Services"), services,
                       redesigned ? SGL(@"settings.lyrics.ai.footer", @"Write Pronunciation and Explain References in the lyrics' menu use Gemini, Claude or your AI service, on your own key. What they write is kept for the song.") : nil),
        SGSection(SGL(@"settings.lyrics.translation_ai.options", @"Options & storage"), options),
    ] footer:nil];
}

// Pronunciation, romanized lines, translation, word sweeping and line meanings exist only in the redesign's lyrics view.
static UIViewController *lyricsPage(void) {
    BOOL redesigned = SGRedesignedUIStored();
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    SGModSection *timing = SGNotedSection(SGL(@"settings.lyrics.timing.header", @"Timing"), SGLyricsDelayRows(),
        redesigned ? SGL(@"settings.lyrics.timing.footer.redesigned", @"A custom delay replaces the general delay whenever that output plays. Sync in the lyrics menu adds offsets for the song and headphones.")
                   : SGL(@"settings.lyrics.timing.footer", @"Shows lyrics later, for Bluetooth headphones that play behind them. A custom delay replaces the general one whenever that output plays."));
    if (redesigned) {
        SGModRow *backing = SGOptionRow(SGL(@"settings.lyrics.progressive_backing.title", @"Show backing vocals on cue"),
                                        SGL(@"settings.lyrics.progressive_backing.subtitle", @"Keep sub-lyrics hidden until they are sung"), SGRKeyLyricsProgressiveBacking);
        backing.changed = ^(BOOL on) { [NSNotificationCenter.defaultCenter postNotificationName:SGRLyricsTextDidChangeNotification object:nil]; };
        SGModRow *highlight = SGSwitchRow(SGL(@"settings.lyrics.tap_highlight.title", @"Highlight on tap"),
                                          SGL(@"settings.lyrics.tap_highlight.subtitle", @"Show a background behind the line you press or tap"), SGRKeyLyricsTapHighlight);
        highlight.changed = ^(BOOL on) {
            if (!on) [NSNotificationCenter.defaultCenter postNotificationName:SGRKeyLyricsTapHighlight object:nil];
        };
        [sections addObject:SGNotedSection(SGL(@"settings.lyrics.display.header", @"Display"), @[
                SGWithNew(named(SGPageRow(SGL(@"settings.lyricsstyle.title", @"Lyrics styles"), ^UIViewController *{ return SGRLyricsStylesSettingsPage(); }), @"lyricsstyles"), @"lyricsStyles"),
                SGRLyricsTextSizesRow(), SGLyricsWordTimingRow(), SGLyricsRomanisedRow(),
                SGLyricsAlphabetRow(), SGLyricsJapaneseReadingRow(), SGLyricsFuriganaRow()],
                SGL(@"settings.lyrics.pronunciation.alphabet.footer", @"Hangul reads Japanese and Chinese offline, replacing the Japanese reading choice. Other languages keep their usual readings. Applies at once."))];
        [sections addObject:SGSection(SGL(@"settings.lyrics.while_open", @"While the lyrics are open"), @[
                SGRLyricsKeepAwakeRow(), SGRLyricsFullRateRow(),
                SGOptionRow(SGL(@"settings.lyrics.break_labels.title", @"Name the breaks"), SGL(@"settings.lyrics.break_labels.subtitle", @"Intro, Interlude or Outro beside the dots"), SGRKeyLyricsBreakLabels),
                backing,
                highlight,
                SGRLyricsHideRow(),
                SGRLyricsKeepMicRow(),
                SGRLyricsBehindMicRow(),
                SGSwitchRow(SGL(@"settings.lyrics.landscape.title", @"Landscape lyrics"), SGL(@"settings.lyrics.landscape.subtitle", @"Turn the phone with the lyrics open"), SGRKeyLyricsLandscape)])];
    } else {
        [sections addObject:SGSection(SGL(@"settings.lyrics.display.header", @"Display"), @[SGGlassLyricsRow()])];
    }
    [sections addObject:timing];
    SGModRow *translation = named(SGPageRow(SGL(@"settings.lyrics.translation_ai.title", @"Translation & AI"),
        ^UIViewController *{ return translationPage(redesigned); }), @"lyrics.translation");
    translation.value = SGLyricsTranslationLanguageRow().value;
    [sections addObject:SGSection(nil, redesigned ? @[translation, SGLyricsMeaningsRow()] : @[translation])];
    [sections addObjectsFromArray:SGLyricsSourcesSections(redesigned)];
    // The redesign's page leads with its lyrics playing in the look the page sets, and that look's presets.
    if (redesigned) return SGRLyricsSettingsPage(SGL(@"settings.lyrics.title", @"Lyrics"), sections);
    return [[SGModPage alloc] initWithTitle:SGL(@"settings.lyrics.title", @"Lyrics") intro:nil sections:sections footer:nil];
}

UIViewController *SGLyricsSettingsPage(void) {
    return lyricsPage();
}

@interface SGPlaybackPage : SGModPage
@property (nonatomic, copy) NSString *importCount;
@end

@implementation SGPlaybackPage {
    NSUInteger _generation;
    BOOL _visible;
}

- (void)refreshImports {
    if (!_visible) return;
    NSUInteger generation = ++_generation;
    __weak SGPlaybackPage *weakPage = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSUInteger count = SGLocalAudioImportedNames(SGLocalAudioFolder(), NSUserDefaults.standardUserDefaults).count;
        dispatch_async(dispatch_get_main_queue(), ^{
            SGPlaybackPage *page = weakPage;
            if (!page || page->_generation != generation) return;
            page.importCount = @(count).stringValue;
            [page tick];
        });
    });
}

- (void)viewDidLoad {
    [super viewDidLoad];
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserver:self selector:@selector(refreshImports) name:UIApplicationDidBecomeActiveNotification object:nil];
    [center addObserver:self selector:@selector(refreshImports) name:SGLocalMusicFilesDidChangeNotification object:nil];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    _visible = YES;
    [self refreshImports];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    _visible = NO;
    _generation++;
}
@end

UIViewController *SGPlaybackSettingsPage(void) {
    SGModRow *blocked = named(SGPageRow(SGL(@"settings.player.blocked_artists.title", @"Blocked artists"), ^UIViewController *{ return SGArtistBlockSettingsPage(); }), @"player.blockedartists");
    blocked.value = ^NSString *{
        return SGFlag(SGKeyArtistBlock, NO) ? @(SGBlockedArtists().count).stringValue : SGL(@"common.off", @"Off");
    };
    SGModRow *songs = named(SGPageRow(SGL(@"settings.songblock.title", @"Blocked songs"), ^UIViewController *{ return SGSongBlockSettingsPage(); }), @"player.blockedsongs");
    songs.value = ^NSString *{ return @(SGBlockedSongs().count).stringValue; };

    SGModRow *local = named(SGPageRow(SGL(@"settings.localfiles.title", @"Local files"), ^UIViewController *{ return SGLocalFilesSettingsPage(); }), @"player.localfiles");
    SGPlaybackPage *page = [[SGPlaybackPage alloc] initWithTitle:SGL(@"settings.playback.title", @"Playback & local files") intro:nil sections:@[
        SGPlaybackRulesSection(blocked, songs),
        SGNotedSection(SGL(@"settings.playback.local", @"Local audio & lossless"), @[
            SGNeedsRestart(SGOptionRow(SGL(@"settings.lossless.files.title", @"Lossless files"), SGL(@"settings.lossless.files.subtitle", @"Your own FLACs in place of Spotify's stream"), SGKeyLossless)),
            local,
        ], SGL(@"settings.lossless.footer", @"Put FLAC or ALAC files in Files › Spotify › Lossless. A file plays when its title and length match the song "
           @"and its sound matches what Spotify plays, from about 4 s after the song starts or you seek. Spotify still "
           @"streams its own copy, at its lowest quality while the next song has a file. Karaoke, Stage once it changes "
           @"the song, and speeds other than 1x keep Spotify's sound. Applies after you restart Spotify.")),
        SGSection(SGL(@"settings.playback.data", @"Data & prefetch"), @[SGLoadAheadRow(),
            SGOptionRow(SGL(@"settings.player.motion_low_data.title", @"Download in Low Data Mode"),
                SGL(@"settings.player.motion_low_data.subtitle", @"Up to about 7 MB a song. Applies to animated artwork throughout Retrine."), SGKeyMotionLowData),
            SGSearchIdentified(SGMotionSourcesRow(), SGKeyMotionSources)]),
    ] footer:nil];
    __weak SGPlaybackPage *weakPage = page;
    local.value = ^NSString *{ return weakPage.importCount ?: @"…"; };
    return page;
}

static SGModSection *queueToastSection(void) {
    NSString *heading = SGL(@"settings.player.queue_toast.title", @"“Added to Queue” notification");
    NSString *standard = SGL(@"menu.default", @"Default");
    NSArray *styles = @[standard, SGL(@"settings.player.queue_toast.compact", @"Compact"), SGL(@"common.off", @"Off")];
    SGModRow *style = SGChoiceRow(heading, nil, SGKeyQueueToastStyle, styles, SGQueueToastDefault);
    SGSearchKeywords(style, [styles componentsJoinedByString:@" "]);
    NSMutableArray *times = [NSMutableArray arrayWithObject:standard];
    for (NSInteger seconds = 1; seconds <= SGQueueToastMaxSeconds; seconds++) {
        [times addObject:[NSString stringWithFormat:SGL(@"settings.player.queue_toast.seconds", @"%ld s"), (long)seconds]];
    }
    SGModRow *duration = SGChoiceRow(SGL(@"settings.player.queue_toast.duration", @"Display duration"), nil, SGKeyQueueToastSeconds, times, 0);
    SGModRow *swipe = SGOptionRow(SGL(@"settings.player.queue_toast.swipe", @"Swipe down to dismiss"), nil, SGKeyQueueToastSwipe);
    SGSearchIdentified(style, SGKeyQueueToastStyle);
    SGSearchIdentified(duration, SGKeyQueueToastSeconds);
    SGSearchKeywords(duration, heading);
    SGSearchKeywords(swipe, heading);
    return SGNotedSection(nil, @[style, duration, swipe],
        SGL(@"settings.player.queue_toast.footer", @"Applies to the next queue confirmation. Other notifications stay unchanged."));
}

UIViewController *SGPlayerSettingsPage(void) {
    BOOL native = !SGRedesignedUIStored();
    SGModRow *remember = SGSwitchRow(SGL(@"settings.player.remember_speed.title", @"Remember Speed & Pitch"),
        SGL(@"settings.player.remember_speed.subtitle", @"Restore your last slider values when Spotify opens again."), SGKeyRememberSpeedPitch);
    remember.changed = ^(BOOL on) { SGPlayerRememberSpeedPitchChanged(on); };
    remember.appliesAtOnce = YES;
    SGSearchKeywords(remember, SGL(@"settings.player.remember_speed.keywords", @"playback rate tempo semitones persist sliders"));
    SGModRow *taps = named(SGPageRow(SGL(@"settings.taps.title", @"Double tap and hold"), ^UIViewController *{
        return native ? SGTapActionsSettingsPage(SGNavbarShownTabs(), ^{ SGRefreshTabBar(); })
                      : SGTapActionsSettingsPage(SGRNavbarShownTabs(), ^{ SGRRefreshTabBar(); });
    }), @"player.taps");
    taps.subtitle = SGL(@"settings.taps.subtitle", @"On the tabs and the mini player");
    NSMutableArray<SGModSection *> *sections = [NSMutableArray arrayWithObject:SGSection(nil, @[
        SGWithTile(SGSearchKeywords(named(SGPageRow(SGL(@"settings.gestures.enable.title", @"Double tap the player"),
            ^UIViewController *{ return SGGesturesSettingsPage(); }), @"player.gestures"), SGL(@"settings.player.gestures.title", @"Gestures")), @"hand.tap", UIColor.systemBlueColor),
        SGWithTile(taps, @"hand.tap.fill", UIColor.systemBlueColor),
    ])];
    [sections addObject:SGSection(nil, @[
        SGWithTile(remember, @"speedometer", UIColor.systemOrangeColor),
        SGWithTile(SGAppliesAtOnce(SGSwitchRow(SGL(@"settings.player.picture_in_picture.title", @"Picture in Picture"),
            SGL(@"settings.player.picture_in_picture.subtitle", @"Keep Spotify videos playing in a small window when you leave Spotify. Applies from the next video."), SGKeyPictureInPicture)), @"pip", UIColor.systemTealColor),
    ])];
    if (native) {
        [sections addObject:SGSection(nil, @[
            named(SGPageRow(SGL(@"settings.player.queue_devices.title", @"Queue & devices"), ^UIViewController *{ return SGQueueSettingsPage(); }), @"player.queue"),
        ])];
        [sections addObjectsFromArray:SGNativePlayerScreenSections()];
    }
    SGModSection *toast = queueToastSection();
    for (SGModRow *row in toast.rows) row.appliesAtOnce = YES;
    [sections addObject:toast];
    // Switch to video is the same chip of Spotify's player under either look: a row here, and in the redesign one of the
    // Buttons chips with its Shuffle and Repeat (the native look uses its own keys).
    if (!native) [sections addObject:SGRPlayerButtonsSection()];
    // Spotify's full screen cover a tap on the player's cover opens, under either look.
    [sections addObject:SGSection(nil, @[
        SGAppliesAtOnce(SGShownRow(SGL(@"settings.player.full_screen_cover.title", @"Full screen cover on tap"),
                   SGL(@"settings.player.full_screen_cover.subtitle", @"A tap on the cover shows it alone. Off while Gestures is on."),
                   SGKeyHideFullScreenCover)),
    ])];
    // The audio quality badge under the progress bar, under either look and at once (Shared/Player/AudioQuality.h).
    SGModRow *quality = SGOptionRow(SGL(@"settings.player.audio_quality.title", @"Audio quality"),
                                    SGL(@"settings.player.audio_quality.subtitle", @"The quality Spotify plays the song in, under the progress bar"),
                                    SGKeyPlayerAudioQuality);
    quality.changed = ^(BOOL on) { SGAudioQualitySettingChanged(); };
    quality.appliesAtOnce = YES;
    [sections addObject:SGNotedSection(nil, @[quality],
        SGL(@"settings.player.audio_quality.footer", @"Applies at once. Tap the badge for the sample rate and where the song comes from. "
            @"With Lossless files on, it still shows what Spotify streams, not your file."))];

    if (!native) return SGRPlayerSettingsPage(sections);
    SGModPage *page = [[SGModPage alloc] initWithTitle:SGL(@"settings.player.title", @"Player") intro:SGRestartNote sections:sections footer:nil];
    page.tiles = YES;
    return page;
}

UIViewController *SGDJSettingsPage(void) {
    NSString *card = SGL(@"settings.home.hide.dj_card.title", @"DJ card");
    BOOL redesigned = SGRedesignedUIStored();
    NSArray *home = redesigned ? @[SGShownRow(card, nil, SGRKeyHomeHideDJ)] : @[
        SGShownRow(card, nil, SGHideHomeDJ),
        SGShownFlagRow(SGL(@"settings.home.hide.dj_button.title", @"DJ button"), @"ios-home-evopage-impl.idj_show_dj_button"),
        SGShownFlagRow(SGL(@"settings.home.hide.dj_beta_badge.title", @"DJ beta badge"), @"ios-home-evopage-impl.dj_mdc_beta_badge_enabled"),
    ];
    NSString *heading = SGL(@"settings.home.on_home.header", @"On Home");
    NSMutableArray *sections = [NSMutableArray arrayWithObject:SGVitrineDJSettingsSection()];
    SGModRow *providers = named(SGPageRow(SGL(@"settings.dj.retrine.keys", @"API keys"), ^UIViewController *{ return SGAPIKeysPage(); }), @"apiKeys");
    providers.searchLinkOnly = YES;
    providers.waitsOn = SGKeyVitrineDJ;
    [sections addObject:SGSection(nil, @[providers])];
    [sections addObjectsFromArray:SGDJMatchSettingsSections()];
    [sections addObjectsFromArray:@[SGDJSettingsSection(), SGSection(heading, home)]];
    SGModSection *labs = SGDJLabsSection();
    if (labs) [sections addObject:labs];
    return [[SGModPage alloc] initWithTitle:SGL(@"settings.dj.retrine.title", @"Retrine DJ") intro:SGRestartNote sections:sections footer:nil];
}
