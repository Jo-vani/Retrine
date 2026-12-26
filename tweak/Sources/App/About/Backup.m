#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <OSLog/OSLog.h>
#import <sys/utsname.h>
#import "Core/SGCore.h"
#import "Core/SGPowerMode.h"
#import "Core/SGVisualMode.h"
#import "Core/SGAccentWash.h"
#import "Core/SGDataRoot.h"
#import "Shared/AdBlock/AdBlock.h"
#import "Shared/AnimatedArtwork/SGArtworkSources.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/LockScreenLyrics/SGLyricsClip.h"
#import "Shared/ArtworkManager/SGArtworkStudio.h"
#import "Shared/AppBackground/SGAppBackgroundStore.h"
#import "Shared/AudioEffects/AudioEffects.h"
#import "Shared/AudioEffects/AudioEffectsPresets.h"
#import "Shared/CustomVideo/CustomVideo.h"
#import "Shared/AutoMix/AutoMix.h"
#import "Shared/SponsorBlock/SponsorBlock.h"
#import "Shared/SponsorBlock/SGSponsorBlockContribute.h"
#import "Shared/ShaderPort/SGShaderPort.h"
#import "Shared/LiveActivity/LiveActivity.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsBackground/LyricsBackground.h"
#import "Shared/Flags/Flags.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGModPage.h"
#import "Settings/SGSettingsIndex.h"
#import "Settings/SGLikedColor.h"
#import "About.h"
#import "SGDiagnosticRedaction.h"
#import "Redesigned/Kit/SGRHeaderInfo.h"
#import "Redesigned/Kit/SGRDiscView.h"
#import "Redesigned/Kit/SGRPageStyle.h"
#import "Redesigned/Kit/SGRRestingCovers.h"
#import "Redesigned/Album/Album.h"
#import "Redesigned/Playlist/Playlist.h"
#import "Redesigned/Artist/Artist.h"
#import "Redesigned/Artist/ArtistLogoEffect.h"
#import "Redesigned/Artist/ArtistPhotoShape.h"
#import "Redesigned/Kit/SGRMotionPolicy.h"
#import "Redesigned/Kit/SGRSideways.h"
#import "Redesigned/Library/Library.h"
#import "Redesigned/Theme/AppLook.h"
#import "Redesigned/Theme/PlayerSkin.h"
#import "Redesigned/Navbar/BarTint.h"
#import "Redesigned/Radio/RadioPlacement.h"
#import "Redesigned/Lyrics/LyricsLook.h"
#import "Redesigned/Theme/SGRThemeStore.h"
#import "Redesigned/Player/Player.h"
#import "Redesigned/Player/PlayerElements.h"
#import "Redesigned/Podcast/Podcast.h"
#import "Redesigned/Artist/ArtistHiddenReleases.h"
#import "Redesigned/Artist/ArtistReleaseOverrides.h"
#import "Redesigned/Home/SGRPageAmbient.h"
#import "Redesigned/Home/Home.h"
#import "Redesigned/Library/SGRLikedArtwork.h"
#import "Shared/LikedSongs/LikedSearch.h"
#import "Shared/LikedSongs/ArtistList.h"
#import "Shared/AlbumSearch/AlbumSearch.h"
#import "Shared/AlbumQueue/AlbumQueue.h"
#import "Shared/SongStats/SongStats.h"
#import "Shared/TrackColors/TrackColors.h"
#import "Shared/ContextMenu/MenuLayout.h"
#import "Shared/Gestures/TapActions.h"
#import "Shared/Player/DJQueue.h"
#import "Shared/Player/PlayerSettings.h"
#import "Shared/Player/SGLastTrack.h"
#import "Shared/VitrineDJ/VitrineDJ.h"
#import "Shared/VitrineDJ/SGDJLearning.h"
#import "Shared/VitrineDJ/SGDJEleven.h"
#import "Shared/Player/QueueToast.h"
#import "Shared/Player/SGPlaybackTransitions.h"
#import "Diagnostics/SGPlayerLayout.h"
#import "Shared/Player/SpeedPitchSongs.h"
#import "Shared/LyricsSources/LyricsSources.h"

// Install-local state must survive replacement as well as stay out of the exported document.
static BOOL isSetting(NSString *key) {
    if (![key hasPrefix:@"spotifyglass."]) return NO;
    if ([key isEqual:SGKeyTrimSilenceSaved] || [key isEqual:@"spotifyglass.home.savedWithoutPreviews"] ||
        [key isEqual:@"spotifyglass.redesign.home.savedWithoutPreviews"] || [key isEqual:@"spotifyglass.redesign.player.menuRows.glyphs"] ||
        [key isEqual:SGRKeyHomeShelvesSeen] || [key isEqual:SGKeyLastTrack] ||
        [key isEqual:SGKeyAudioOutputBalance] || [key isEqual:SGKeyHiddenVideos]) return NO;
    // Choosing a paid voice authorizes sending introductions with this install's key.
    if ([key isEqual:SGKeyVitrineDJElevenVoice]) return NO;
    if ([key hasPrefix:SGKeyVitrineDJMatch @"."] && [key hasSuffix:@".downloadPaused"]) return NO;
    if ([key hasPrefix:@"spotifyglass.sing."] && [key hasSuffix:@".downloadPaused"]) return NO;
    if ([key isEqual:SGKeyDJQueueSession] || [key isEqual:SGKeySearchRecents] || [key isEqual:SGKeySeenNew] ||
        [key isEqual:SGRKeyPlayerBluetoothProducts] || [key isEqual:SGKeyLyricsRouteOffsets] ||
        [key isEqual:SGRKeyFullBleedCovers] || [key isEqual:SGRKeyFullCoverMigrated]) return NO;
    if (SGPrivatePreferenceKey(key) || [key isEqual:SGKeySponsorBlockServer] || [key isEqual:SGKeyLyricsOpenAIBaseURL] ||
        [key isEqual:@"spotifyglass.wireguard"] || [key isEqual:SGKeyRedesignUntested] || [key isEqual:SGKeyRedesignStarting] ||
        ([key hasPrefix:@"spotifyglass.dsp."] && [key hasSuffix:@".file"])) return NO;
    for (NSString *local in @[@"spotifyglass.adblock.counts", @"spotifyglass.privacy.counts", @"spotifyglass.update.",
                              @"spotifyglass.signing.", @"spotifyglass.onboarding.", @"spotifyglass.navbar.stock",
                              @"spotifyglass.redesign.navbar.stock", SGKeyAutoMixSaved,
                              @"spotifyglass.lossless.savedQuality", @"spotifyglass.liveActivity.startedAt",
                              @"spotifyglass.font.file", @"spotifyglass.font.name", @"spotifyglass.font.retired", @"spotifyglass.localFiles.",
                              @"spotifyglass.localfiles.imported", SGKeyDSPUserPresets, SGKeyDSPOutputs]) {
        if ([key hasPrefix:local]) return NO;
    }
    return YES;
}

static NSDictionary *storedDefaults(void) {
    NSMutableDictionary *values = [[NSUserDefaults.standardUserDefaults persistentDomainForName:NSBundle.mainBundle.bundleIdentifier] mutableCopy]
        ?: [NSMutableDictionary dictionary];
    NSDictionary *designs = SGArtworkDesigns(nil);
    values[SGKeyArtworkDesigns] = designs.count ? designs : nil;
    return values;
}

static UIAlertController *settingsAlert(NSString *title, NSString *message, UIAlertAction *confirm, void (^cancelled)(UIAlertAction *)) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    SGPresentDark(alert);
    if (confirm) [alert addAction:confirm];
    [alert addAction:[UIAlertAction actionWithTitle:confirm ? SGL(@"common.cancel", @"Cancel") : SGL(@"common.ok", @"OK") style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
        if (cancelled) cancelled(action);
    }]];
    return alert;
}

static BOOL importable(NSString *key, id value, NSDictionary *registered);

// Resolve the source's pending migration before crossing installs. Rollback state stays local.
static NSDictionary *coverChoices(NSDictionary *source) {
    id clips = source[SGKeyMotionSources], photo = source[SGRKeyArtistApplePhoto];
    if (!source[SGKeyArtistPhotoSources] && (clips || photo) &&
        (!clips || importable(SGKeyMotionSources, clips, nil)) && (!photo || [photo isKindOfClass:NSNumber.class])) {
        NSMutableDictionary *choices = [source mutableCopy];
        [choices addEntriesFromDictionary:SGArtistLegacyChoices(clips, [photo boolValue])];
        source = choices;
    }
    id legacy = source[SGRKeyFullBleedCovers];
    if (![legacy isKindOfClass:NSNumber.class] || [source[SGRKeyFullCoverMigrated] isEqual:@YES]) return source;
    NSMutableDictionary *choices = [source mutableCopy];
    for (NSString *key in @[SGRKeyAlbumFullCover, SGRKeyPlaylistFullCover])
        if (!source[key]) choices[key] = legacy;
    return choices;
}

static NSDictionary *exportSettings(NSDictionary *stored) {
    NSDictionary *registered = [NSUserDefaults.standardUserDefaults volatileDomainForName:NSRegistrationDomain];
    NSMutableDictionary *settings = [NSMutableDictionary dictionary];
    [coverChoices(stored) enumerateKeysAndObjectsUsingBlock:^(NSString *key, id value, BOOL *stop) {
        if ([key isEqual:SGKeyDSPUserPresets]) settings[key] = SGDSPBackupPresets(value, NO);
        else if (importable(key, value, registered) && [NSJSONSerialization isValidJSONObject:@[value]]) settings[key] = value;
    }];
    return settings;
}

void SGExportSettings(void) {
    NSDictionary *file = @{
        @"mod": @(SG_VERSION),
        @"spotify": [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"unknown",
        @"settings": exportSettings(storedDefaults()),
    };
    NSError *error = nil;
    NSData *data = [NSJSONSerialization dataWithJSONObject:file options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys error:&error];
    NSURL *url = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"spotifyglass-settings.json"]];
    UIViewController *top = SGTopController();
    if (!data || ![data writeToURL:url options:NSDataWritingAtomic error:&error]) {
        [top presentViewController:settingsAlert(SGL(@"settings.mod.export_settings.title", @"Export settings"), error.localizedDescription, nil, nil) animated:YES completion:nil];
        return;
    }
    UIActivityViewController *sheet = [[UIActivityViewController alloc] initWithActivityItems:@[url] applicationActivities:nil];
    sheet.popoverPresentationController.sourceView = top.view;
    SGPresentDark(sheet);
    [top presentViewController:sheet animated:YES completion:nil];
}

static NSMutableString *diagnosticMetadata(void) {
    NSMutableString *text = [NSMutableString string];
    struct utsname machine;
    uname(&machine);
    [text appendFormat:@"Retrine %s, Spotify %@, iOS %@, %s\n", SG_VERSION,
        [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"unknown",
        UIDevice.currentDevice.systemVersion, machine.machine];
    [text appendFormat:@"look %@, hide ads %d, hide upsells %d, spoof premium %d, EeveeSpotify %d\n\n",
        SGRedesignedUIStored() ? @"redesign" : @"native", SGHidden(SGKeyHideAds), SGHidden(SGKeyHideUpsells),
        SGHidden(SGKeyFakePremium), SGEeveeSpotifyInjected()];
    [text appendString:@"== ads blocked (stopped of checked)\n"];
    for (NSString *label in SGAdBlockLabels()) {
        NSUInteger checked = SGAdBlockChecked(label);
        [text appendFormat:@"%@: %lu%@\n", label, (unsigned long)SGAdBlockCount(label),
            checked == NSNotFound ? @"" : [NSString stringWithFormat:@" of %lu", (unsigned long)checked]];
    }
    [text appendString:@"\n== playback transitions\n"];
    [text appendString:SGPlaybackTransitionDiagnostics()];
    [text appendString:@"\n== player layout, this launch\n"];
    [text appendString:SGPlayerLayoutDiagnostics()];
    return text;
}

static dispatch_queue_t diagnosticWriter(void) {
    static dispatch_queue_t writer;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ writer = dispatch_queue_create("spotifyglass.diagnostics.export", DISPATCH_QUEUE_SERIAL); });
    return writer;
}

static NSString *const diagnosticLogPrefix = @"[spotifyglass] ";
static NSPredicate *diagnosticLogPredicate(void) {
    return [NSPredicate predicateWithFormat:@"composedMessage BEGINSWITH %@ AND NOT composedMessage BEGINSWITH %@ AND NOT composedMessage BEGINSWITH %@",
            diagnosticLogPrefix, [diagnosticLogPrefix stringByAppendingString:@"screen dump"],
            [diagnosticLogPrefix stringByAppendingString:@"driver:"]];
}

// Only the writer queue reads the system log and writes diagnostic reports.
static NSError *writeDiagnostics(NSMutableString *text, NSURL *url) {
        [text appendString:@"\n== player layout, latest churn\n"];
        [text appendString:SGPlayerLayoutLastChurn()];
        // Release builds keep no log of their own. Retain only the newest matching lines, even
        // when a whole day's launch holds tens of thousands.
        [text appendString:@"\n== log, this launch\n"];
        NSError *error = nil;
        OSLogStore *store = [OSLogStore storeWithScope:OSLogStoreCurrentProcessIdentifier error:&error];
        NSPredicate *ours = diagnosticLogPredicate();
        const NSUInteger limit = 1500;
        NSMutableArray<NSString *> *lines = [NSMutableArray arrayWithCapacity:limit];
        NSUInteger oldest = 0;
        for (OSLogEntry *entry in [store entriesEnumeratorWithOptions:0 position:nil predicate:ours error:&error]) {
            @autoreleasepool {
                NSString *line = [NSString stringWithFormat:@"%@ %@", entry.date, [entry.composedMessage substringFromIndex:diagnosticLogPrefix.length]];
                if (lines.count < limit) [lines addObject:line];
                else {
                    lines[oldest] = line;
                    oldest = (oldest + 1) % limit;
                }
            }
        }
        for (NSUInteger i = 0; i < lines.count; i++)
            [text appendFormat:@"%@%@", i ? @"\n" : @"", lines[(oldest + i) % lines.count]];
        if (!lines.count) [text appendFormat:@"(none: %@)", SGErrorCode(error) ?: @"the log is empty"];
        NSURL *caches = SGDataRoot(NSCachesDirectory);
        NSString *config = [NSString stringWithContentsOfURL:[caches URLByAppendingPathComponent:@"live-config.txt"]
                                                    encoding:NSUTF8StringEncoding error:nil];
        [text appendFormat:@"\n\n== config Spotify's server last sent\n%@", config ?: @"(none yet: Spoof Premium is off, or no fetch so far)\n"];
        NSError *writeError = nil;
        NSString *safe = SGRedactDiagnostics(text, NSUserDefaults.standardUserDefaults.dictionaryRepresentation);
        [safe writeToURL:url atomically:YES encoding:NSUTF8StringEncoding error:&writeError];
        if (writeError) SGLog(@"diagnostics export failed: %@", SGErrorCode(writeError));
        return writeError;
}

void SGExportDiagnosticsToURL(NSURL *url, void (^completion)(NSError *error)) {
    NSMutableString *text = diagnosticMetadata();
    dispatch_async(diagnosticWriter(), ^{
        NSError *error = writeDiagnostics(text, url);
        if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(error); });
    });
}

// NativeDownloads resolves this exact signature with dlsym from its report queue.
NSURL *SGWriteDiagnosticsFile(void) {
    __block NSMutableString *text;
    dispatch_sync(dispatch_get_main_queue(), ^{ text = diagnosticMetadata(); });
    NSURL *url = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"retrine-diagnostics.txt"]];
    __block NSError *error;
    dispatch_sync(diagnosticWriter(), ^{ error = writeDiagnostics(text, url); });
    return error ? nil : url;
}

BOOL SGDiagnosticsCanPresentFrom(UIViewController *presenter) {
    if (!presenter.viewIfLoaded.window) return NO;
    for (UIViewController *page = presenter; page; page = page.parentViewController) {
        if (page.presentedViewController || page.isBeingPresented || page.isBeingDismissed || page.transitionCoordinator) return NO;
    }
    return YES;
}

void SGShareDiagnostics(UIViewController *presenter) {
    static BOOL exporting;   // main thread, from the settings action and the export's completion
    if (exporting || !SGDiagnosticsCanPresentFrom(presenter)) return;
    exporting = YES;
    __weak UIViewController *weakPresenter = presenter;
    NSURL *url = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"retrine-diagnostics.txt"]];
    SGExportDiagnosticsToURL(url, ^(NSError *error) {
        exporting = NO;
        UIViewController *owner = weakPresenter;
        if (!SGDiagnosticsCanPresentFrom(owner)) return;
        if (error) {
            [owner presentViewController:settingsAlert(SGL(@"settings.mod.share_diagnostics.title", @"Share diagnostics"), error.localizedDescription, nil, nil) animated:YES completion:nil];
            return;
        }
        UIActivityViewController *sheet = [[UIActivityViewController alloc] initWithActivityItems:@[url] applicationActivities:nil];
        sheet.popoverPresentationController.sourceView = owner.view;
        SGPresentDark(sheet);
        [owner presentViewController:sheet animated:YES completion:nil];
    });
}

// Most settings use fallback arguments, not NSRegistrationDomain. Describe those portable
// settings here; never let the document itself decide the type of an unset preference.
static BOOL barTintSetting(NSString *key) {
    return [key isEqual:SGRKeyTabTint] || [key isEqual:SGRKeyTabTintCustom] ||
           [key isEqual:SGRKeyMiniTint] || [key isEqual:SGRKeyMiniTintMode];
}

static BOOL streamSwitch(NSString *key) {
    return [key isEqual:SGKeyAlbumStreams] || [key isEqual:SGKeyPlaylistStreams] ||
        [key isEqual:SGKeySearchStreams] || [key isEqual:SGKeyLikedStreams] ||
        [key isEqual:SGKeyArtistLikedStreams] || [key isEqual:SGKeyHidePopularStreams];
}

static Class settingClass(NSString *key, NSDictionary *registered) {
    if ([key isEqual:SGKeyVisualMode] || [key isEqual:SGKeyModePlayerBackground]) return NSNumber.class;
    if ([key isEqual:SGRKeyArtistReleaseOverrides]) return NSDictionary.class;
    if ([key isEqual:SGKeyAppBackgroundMode] || [key isEqual:SGKeyAppBackgroundRGB]) return NSNumber.class;
    if (streamSwitch(key) || [key isEqual:SGKeyPopularLimit]) return NSNumber.class;
    if ([key isEqual:SGKeyArtworkDesigns] || [key isEqual:SGRKeyTheme]) return NSDictionary.class;
    if ([key isEqual:SGRKeyMotionMode] || [key isEqual:SGRKeyHapticPolicy]) return NSNumber.class;
    if ([key isEqual:SGRKeyLook] || [key isEqual:SGRKeyPlayerStyle] ||
        [key isEqual:SGRKeyAppLandscape] || [key isEqual:SGRKeyLibraryPinnedRow]) return NSNumber.class;
    if ([key isEqual:SGKeyArtistOrder] || [key isEqual:SGKeyArtistSearchPinned] ||
        [key isEqual:SGKeyLikedPullSearch] || [key isEqual:SGKeyAlbumPullSearch] ||
        [key isEqual:SGKeyAlbumSearchButton] ||
        [key isEqual:SGKeyAlbumDownloadMenu] ||
        [key isEqual:SGRKeyPageAmbient] || [key isEqual:SGRKeyPageAmbientBeat] ||
        [key isEqual:SGRKeyPageAmbientSpeed] || [key isEqual:SGRKeyLikedStyle]) return NSNumber.class;
    if (barTintSetting(key)) return NSNumber.class;
    if ([key isEqual:SGKeyDJQueue] || [key isEqual:SGKeyDJQueuePickButton] || [key isEqual:SGKeyDJQueueSetMode]) return NSNumber.class;
    if ([key isEqual:SGKeyVitrineDJ] || [key isEqual:SGKeyVitrineDJVoice] || [key isEqual:SGKeyVitrineDJTalks] ||
        [key isEqual:SGKeyVitrineDJAfter] || [key isEqual:SGKeyVitrineDJSinging] || [key isEqual:SGKeyVitrineDJHoliday] ||
        [key isEqual:SGKeyVitrineDJLearns] || [key isEqual:SGKeyVitrineDJSuggestions] || [key isEqual:SGKeyVitrineDJDailyLimit] ||
        [key isEqual:SGKeyVitrineDJMatch] || [key isEqual:SGKeyVitrineDJMatchFile]) return NSNumber.class;
    if ([key isEqual:SGKeyVitrineDJRequests] || [key isEqual:SGKeyVitrineDJWords] || [key isEqual:SGKeyVitrineDJPhoneVoice]) return NSString.class;
    if ([key isEqual:SGKeyLegacyGlass] || [key isEqual:SGRKeyPodcast]) return NSNumber.class;
    if (![key hasPrefix:@"spotifyglass."]) return Nil;
    NSString *name = [key substringFromIndex:@"spotifyglass.".length];
    static NSSet *numbers, *strings, *stringLists, *numberLists;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        numbers = [NSSet setWithArray:[@"captureReport accent accent.custom adblock.ads adblock.premium adblock.searchVideos adblock.upsells aiBadges albumBackdrop amoled "
            "artistBlock artistBlock.featured artistFollowHeart artistPhotoFade automix automix.artwork automix.show-progress automix.show-queue automix.style blockTelemetry cleanSharedLinks "
            "font gestures gestures.hold gestures.hold.speed gestures.split gestures.step haptics.controls haptics.controls.strength haptics.music haptics.music.strength "
            "haptics.music.background haptics.music.follows haptics.music.mode headgestures headgestures.chime headgestures.nod headgestures.sensitivity headgestures.shake "
            "homeGradientTint homeGradientStrength homeGradientHeight redesign.fluid.speed redesign.fluid.warp redesign.fluid.blur redesign.fluid.saturation "
            "redesign.fluid.brightness redesign.fluid.grain redesign.fluid.renderer redesign.haptics.controls redesign.haptics.controls.strength "
            "redesign.haptics.music redesign.haptics.music.strength redesign.haptics.music.follows redesign.liveActivity redesign.liveActivity.view "
            "lockscreen.motion lyrics.typeFirst hideExplicit homeGradient language likelyAIBadges liveActivity liveActivity.alignment liveActivity.artwork liveActivity.colors liveActivity.progressBar "
            "liveActivity.textSize liveActivity.translation liveActivity.view liveActivity.withoutLyrics loadAhead lockScreenLyrics lockScreenLyrics.line lockscreen.artwork "
            "lockscreen.dimArtwork lockscreen.keepWidgetCover lockscreen.lyricsLayout lockscreen.lyricsSize lockscreen.lyricsStyle lockscreen.star lockscreen.star.back lockscreen.translation lossless lyrics.appleIntelligence "
            "lyrics.askMode lyrics.besideEevee lyrics.bingTranslate lyrics.culturalNotes lyrics.googleTranslate lyrics.offline lyrics.pip lyrics.pip.alignment lyrics.pip.info "
            "lyrics.pip.layout lyrics.pip.verticalPosition lyrics.pronunciationNotation lyrics.translateEverySong lyrics.translateOnDevice lyrics.translateTitles lyricsAllTracks lyricsCard lyricsCredit "
            "lyricsDelay lyricsFillWords lyricsFurigana lyricsJapaneseKana lyricsMeanings lyricsPreferWordTiming lyricsPronunciationHangul lyricsRomanised lyricsSimulateWords lyricsTranslationLanguage "
            "motion.lowdata navbar planLabel.backgroundColor planLabel.color planLabel.mode player player.audioQuality playerBackdrop playlistBackdrop redesign redesign.accent redesign.accent.auto redesign.accent.custom redesign.accentPlay "
            "redesign.album.adaptiveCover redesign.album.artistPicture redesign.album.compactMetadata redesign.album.countdown redesign.album.genre "
            "redesign.album.disc redesign.album.fullCover redesign.album.motion redesign.album.notesPlace redesign.album.playCounts "
            "redesign.album.playCounts.place redesign.album.playCounts.source redesign.album.trackNumbers redesign.artist.adaptivePhoto redesign.artist.applePhoto "
            "redesign.artist.cutOutPlay redesign.artist.fanartLogos redesign.artist.featuredReleases redesign.artist.listenersInAbout redesign.artist.logo redesign.artist.motion redesign.artist.roundPlay redesign.glass.interactive "
            "redesign.glass.material redesign.glass.tint redesign.hero.scrollVeil redesign.hideExplicit redesign.home.followingButton redesign.home.hidePodcasts redesign.home.keepTitle redesign.home.layout redesign.home.look "
            "redesign.home.previews redesign.home.shortcutGlass redesign.home.songSuggestions redesign.home.topPicks redesign.home.topPicksColour redesign.home.topPicksHeading "
            "redesign.inlinePlayer.artist redesign.library.hideChips redesign.lyrics.autoHide redesign.lyrics.autoTranslation redesign.lyrics.breakLabels redesign.lyrics.fullRate "
            "redesign.lyrics.keepAwake redesign.lyrics.landscape redesign.lyrics.rhymes redesign.lyrics.study redesign.lyricsPronunciation redesign.lyricsTranslation redesign.navbar redesign.navbar.fade redesign.navbar.hideLabels "
            "redesign.navbar.haptics redesign.navbar.searchKeyboard redesign.navbar.blurPercent redesign.navbar.fadePercent redesign.navbar.fadeAbovePt shaderport.hdr shaderport.ambience shaderport.heatOverride shaderport.cardTrace "
            "nowPlayingBar.hideListeningBanner redesign.navbar.minimize redesign.navbar.symbols redesign.nowPlayingBar.artworkShape redesign.nowPlayingBar.inlineConnect redesign.nowPlayingBar.nextButton "
            "redesign.pageTitleWhenScrolled redesign.pageZoom redesign.pages.coverBeside redesign.pages.flatHeaderButtons redesign.plainCheck redesign.playInPageColour redesign.player.animatedStill "
            "redesign.player.animatedVisualizer redesign.player.holdNoClip redesign.player.noClipBackground redesign.player.background redesign.player.background.artwork redesign.player.followsCover redesign.player.headerGlass "
            "redesign.player.hideContext redesign.player.hideRepeat redesign.player.hideShuffle redesign.player.landscape redesign.player.lyricLine redesign.player.movingBackground "
            "redesign.player.landscape.cinema redesign.player.landscape.right redesign.player.landscape.clock redesign.player.landscape.progress "
            "redesign.player.landscape.lyricsFirst redesign.player.landscape.awake redesign.player.landscape.tapOnly "
            "redesign.player.landscape.button1 redesign.player.landscape.button2 "
            "redesign.player.musicIcons redesign.player.litDevice redesign.player.queueHistory redesign.player.rollingDigits redesign.player.starAdd redesign.player.addStyle redesign.player.volume "
            "redesign.playingTrackInPageColour redesign.playlist.coverViewer redesign.playlist.glassAddButtons redesign.playlist.glassChips redesign.playlist.motion redesign.playlist.creatorLine "
            "redesign.playlist.creatorPicture redesign.playlist.description redesign.playlist.menuSortMix redesign.savedMark "
            "redesign.search.completion redesign.search.glassCards redesign.search.topCard showCacheLimit simplifyTitles "
            "sing sing.button sing.ignoreHeat sing.ignoreMemory sing.prepareAhead sing.runsOn sing.spatial sleepTimer.fade songMenu.album speed.pitchFollows speed.remember sponsorblock.enabled sponsorblock.haptics "
            "sponsorblock.minDuration sponsorblock.overlay sponsorblock.respectManualSeek stats.recap.announce stats.record stock visualizer.ignoreHeat visualizer.shuffle "
            "trimSilence dsp.ambient dsp.ambient.sound dsp.ambient.level "
            "dsp dsp.bass dsp.bass.gain dsp.compander dsp.compander.time dsp.convolver dsp.convolver.mode dsp.crossfeed dsp.crossfeed.mode dsp.ddc dsp.eq dsp.geq dsp.limiterRelease "
            "dsp.limiterThreshold dsp.liveprog dsp.postGain dsp.reverb dsp.reverb.amount dsp.reverb.preset dsp.tube dsp.tube.drive dsp.wide dsp.wide.level "
            "headgestures.nodaction headgestures.shakeaction sing.model sing.level sing.spatial.distance sing.spatial.room sing.spatial.front sing.spatial.width lyrics.ai.timeout "
            "sing.drums sing.bass sing.other sing.part sing.keepBacking sing.restInBreaks sing.stage.head sing.stage.venue sing.stage.voice.angle "
            "sing.stage.drums.angle sing.stage.drums.distance sing.stage.bass.angle sing.stage.bass.distance sing.stage.other.angle sing.stage.other.distance sing.stage.band.angle sing.stage.band.distance "
            "localfiles.suggest lyrics.pixie.enabled lyrics.pixie.paused player.keepPausedOnSkip redesign.animatedCoversEverywhere redesign.explicitBadgeStyle "
            "redesign.home.playingColor redesign.library.playingColor redesign.lyrics.keepMic redesign.lyrics.behindMic redesign.lyrics.progressiveBacking redesign.lyrics.tapHighlight "
            "redesign.lyricsSize.fullScreen redesign.lyricsSize.player redesign.menuIcons redesign.navbar.minimize.expandOnScrollUp redesign.nowPlayingBar.artists "
            "redesign.player.coverCD redesign.player.shrinkOnPause redesign.player.lyricLine.small redesign.player.musicClose redesign.player.queueStyle redesign.playingBars "
            "redesign.playlist.fullCover redesign.search.resultColor redesign.search.spotifyCodes redesign.tabbar.accent" componentsSeparatedByString:@" "]];
        strings = [NSSet setWithArray:[@"font.family font.library lyrics.pip.font lyrics.openai.model lyrics.claude.model lyrics.gemini.model "
            "lyrics.openai.thinking lyrics.claude.thinking lyrics.gemini.thinking lyrics.translationPrompt planLabel.text redesign.home.topPicksFrom dsp.eq.gains dsp.compander.gains dsp.geq.nodes "
            "dsp.geq.headphone startPage redesign.lyricsStyle visualizer.shader visualizer.shuffle.home shaderport.tabbar" componentsSeparatedByString:@" "]];
        stringLists = [NSSet setWithArray:@[@"motion.sources", @"motion.artistSources", @"lyricsProviders", @"lyrics.knownProviders", @"redesign.lyricsTextOrder", @"navbar.split", @"redesign.navbar.split", @"appicon.hidden"]];
        numberLists = [NSSet setWithArray:@[@"accent.recent", @"redesign.accent.recent", @"redesign.lyrics.autoTranslationOrder"]];
    });
    if (SGIsMenuLayoutKey(key)) return NSDictionary.class;
    if ([strings containsObject:name]) return NSString.class;
    if ([numberLists containsObject:name] || [stringLists containsObject:name] ||
        [@[@"artistBlock.list", @"taps", @"navbar.layout", @"redesign.navbar.layout", @"redesign.navbar.apart"] containsObject:name]) return NSArray.class;
    if ([@[@"lyrics.sourceTypes", @"lyrics.trackLanguages", @"lyrics.trackOffsets",
           @"gestures.zones", @"blockedSongs", @"lyrics.languageRules", @"lyrics.pins", @"lyrics.alsongPins",
           @"redesign.lyricsLook", @"redesign.lyricsColors", @"speedPitch.songs", @"visualizer.params", @"redesign.artist.hiddenReleases"] containsObject:name]) return NSDictionary.class;
    if ([numbers containsObject:name] || [name hasPrefix:@"hide."] || [name hasPrefix:@"sponsorblock.behavior."] ||
        [name hasPrefix:@"sponsorblock.category."] || ([name hasPrefix:@"redesign."] && [name containsString:@".hide."])) return NSNumber.class;
    // A registration alone cannot describe the contents of a collection.
    if ([registered[key] isKindOfClass:NSNumber.class]) return NSNumber.class;
    if ([registered[key] isKindOfClass:NSString.class]) return NSString.class;
    return Nil;
}

static BOOL listOf(id value, Class kind) {
    if (![value isKindOfClass:NSArray.class]) return NO;
    for (id item in value) if (![item isKindOfClass:kind]) return NO;
    return YES;
}

static int compareFlag(const void *key, const void *definition) {
    return strcmp(key, ((const SGFlagDef *)definition)->key);
}

static BOOL songRecords(NSDictionary *songs) {
    // Reject an oversized snapshot before SGSpeedPitchSongs would have to evict it on launch.
    const NSUInteger maximumSongs = 200;
    if (songs.count > maximumSongs) return NO;
    for (NSString *song in songs) {
        NSDictionary *record = songs[song];
        if (!song.length || ![record isKindOfClass:NSDictionary.class]) return NO;
        for (NSString *field in @[@"speed", @"pitch", @"follows", @"reverb", @"timestamp"]) {
            id number = record[field];
            if (![number isKindOfClass:NSNumber.class] || !isfinite([number doubleValue])) return NO;
            if (![field isEqual:@"follows"] && CFGetTypeID((__bridge CFTypeRef)number) == CFBooleanGetTypeID()) return NO;
        }
        double speed = [record[@"speed"] doubleValue], reverb = [record[@"reverb"] doubleValue];
        if (speed < 0.5 || speed > 2 || fabs([record[@"pitch"] doubleValue]) > 12 ||
            (![record[@"follows"] isEqual:@0] && ![record[@"follows"] isEqual:@1]) ||
            reverb < 0 || reverb > 100) return NO;
    }
    return YES;
}

static BOOL importable(NSString *key, id value, NSDictionary *registered) {
    if (!isSetting(key)) return NO;
    if ([key hasPrefix:SGAccentWashKeyPrefix]) {
        NSString *rgb = [key substringFromIndex:SGAccentWashKeyPrefix.length];
        return rgb.length == 6 && [rgb rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"0123456789ABCDEF"].invertedSet].location == NSNotFound &&
            ([value isEqual:@0] || [value isEqual:@1]);
    }
    NSString *textLook = @"spotifyglass.redesign.lyricsTextLook.";
    NSString *pipBackground = @"spotifyglass.lyrics.pip.background.";
    NSString *lockBackground = SGLyricsBackgroundLockScreen @".";
    BOOL element = [key isEqual:SGRKeyQueueSearchStyle] || [key isEqual:SGRKeyLyricsOptionsStyle] || [key isEqual:SGRKeyLyricsTimestampStyle];
    if (element || [key hasPrefix:textLook] || [key hasPrefix:pipBackground] || [key hasPrefix:lockBackground]) {
        if (![value isKindOfClass:NSNumber.class] || CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID()) return NO;
        double n = [value doubleValue];
        if (element) return n >= SGRPlayerElementGlass && n <= SGRPlayerElementHidden && n == floor(n);
        if ([key hasPrefix:textLook]) {
            NSArray *parts = [[key substringFromIndex:textLook.length] componentsSeparatedByString:@"."];
            if (parts.count != 2 || ![@[@"lyrics", @"pronunciation", @"translation"] containsObject:parts[0]]) return NO;
            if ([parts[1] isEqual:@"scale"]) return n >= 80 && n <= 130 && fmod(n, 5) == 0;
            if ([parts[1] isEqual:@"weight"]) return n >= 0 && n <= 2 && n == floor(n);
            return [parts[1] isEqual:@"brightness"] && ![parts[0] isEqual:@"lyrics"] &&
                n >= 40 && n <= 140 && fmod(n, 10) == 0;
        }
        NSString *field = [key substringFromIndex:[key hasPrefix:pipBackground] ? pipBackground.length : lockBackground.length];
        if ([field isEqual:@"mode"]) return n >= SGLyricsBackgroundCover && n <= SGLyricsBackgroundSolid && n == floor(n);
        if ([field isEqual:@"darkness"]) return n >= 0 && n <= 85;
        if ([field isEqual:@"blur"]) return n >= 0 && n <= SGLyricsBackgroundMaxBlur;
        return [field isEqual:@"color"] && n >= 0 && n <= 0xFFFFFF && n == floor(n);
    }
    NSString *pip = @"spotifyglass.lyrics.pip.";
    if ([key hasPrefix:pip]) {
        NSArray *parts = [[key substringFromIndex:pip.length] componentsSeparatedByString:@"."];
        if (parts.count == 2 && [@[@"original", @"pronunciation", @"translation"] containsObject:parts[0]]) {
            if (![value isKindOfClass:NSNumber.class] || CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID()) return NO;
            double n = [value doubleValue];
            if (n != floor(n)) return NO;
            if ([parts[1] isEqual:@"weight"]) return n >= 0 && n <= 3;
            if (![parts[1] isEqual:@"size"]) return NO;
            return [parts[0] isEqual:@"original"] ? n >= 24 && n <= 64 : n >= 16 && n <= 48;
        }
    }
    if ([key hasPrefix:SGFlagOverridePrefix]) {
        NSString *flag = [key substringFromIndex:SGFlagOverridePrefix.length];
        if (!flag.length || [flag containsString:@"\0"]) return NO;
        SGFlagCatalog catalog = SGGetFlagCatalog();
        if (!catalog.count) return NO;
        const SGFlagDef *def = bsearch(flag.UTF8String, catalog.entries, catalog.count, sizeof *catalog.entries, compareFlag);
        if (!def) return NO;
        if (def->type == SGFlagBool) return [value isEqual:@0] || [value isEqual:@1];
        return def->type == SGFlagEnum ? [value isKindOfClass:NSString.class] :
            [value isKindOfClass:NSNumber.class] || (def->type == SGFlagUnknown && [value isKindOfClass:NSString.class]);
    }
    if ([key isEqual:SGRKeyLyricsColors]) return SGRLyricsColorsValid(value);
    if ([key isEqual:SGKeyTrackColors]) return SGTrackColorsValid(value);
    if ([key isEqual:SGRKeyRadioPlacement]) return SGBackgroundValidNumber(value, SGRRadioHome);
    if ([key isEqual:SGKeyQueueToastStyle]) return SGBackgroundValidNumber(value, SGQueueToastHidden);
    if ([key isEqual:SGKeyQueueToastSeconds]) return SGBackgroundValidNumber(value, SGQueueToastMaxSeconds);
    if ([key isEqual:SGKeyLikedColor]) return [value isEqual:@(-1)] || SGBackgroundValidNumber(value, 0xFFFFFF);
    if ([key isEqual:SGRKeyAlbumHeaderStyle] || [key isEqual:SGRKeyPlaylistHeaderStyle])
        return SGBackgroundValidNumber(value, SGRPageBeside);
    if ([key isEqual:SGRKeyAlbumDiscPrint]) return SGBackgroundValidNumber(value, SGRDiscNone);
    if ([key isEqual:SGRKeyPlaylistDisc]) return SGBackgroundValidNumber(value, SGRPlaylistVinyl);
    if ([key isEqual:SGRKeyArtistPhotoStyle]) return SGBackgroundValidNumber(value, SGRArtistPhotoStyleCount - 1);
    if ([key isEqual:SGRKeyArtistLogoEffect]) return SGBackgroundValidNumber(value, SGRLogoEffectCount - 1);
    if ([key isEqual:SGKeyPictureInPicture] || [key isEqual:SGKeySponsorBlockContribute] ||
        [key isEqual:SGRKeyTabTintAccent] || [key isEqual:SGRKeyDiscVinyl] || [key isEqual:SGRKeyRestingCovers] ||
        [key isEqual:SGRKeyAlbumDiscEntrance] || [key isEqual:SGRKeyAlbumDiscShine] ||
        [key isEqual:SGRKeyAlbumDiscVideo] || [key isEqual:SGRKeyArtistLogoTilt] ||
        [key isEqual:SGKeyQueueToastSwipe] || [key isEqual:SGKeyLiveActivityExplicitBadge] ||
        [key isEqual:SGRKeyPlayerHideDislike] || [key isEqual:SGRKeyPlayerHideAIChat] ||
        [key isEqual:SGKeyOptimizeLowPower] || [key isEqual:SGRKeyPlayerControlsBlur] ||
        [key isEqual:SGRKeyPlayerDeviceSymbols] || [key isEqual:SGRKeyPlayerDeviceSpeakerIcon] ||
        [key isEqual:SGKeyShaderPort] || [key isEqual:SGKeyShaderPortHeatOverride] ||
        [key isEqual:SGKeyShaderPortCardTrace])
        return [value isEqual:@0] || [value isEqual:@1];
    Class kind = settingClass(key, registered);
    if (!kind || ![value isKindOfClass:kind]) return NO;
    if ([key isEqual:SGKeyVisualMode]) return SGBackgroundValidNumber(value, SGModeCount - 1);
    if ([key isEqual:SGKeyModePlayerBackground]) return SGBackgroundValidNumber(value, SGRPlayerBackgroundScene);
    if ([key isEqual:SGRKeyLook]) return SGBackgroundValidNumber(value, SGRLookBubbles);
    if ([key isEqual:SGRKeyPlayerStyle]) return SGBackgroundValidNumber(value, SGRPlayerStyleWater);
    if ([key isEqual:SGKeyLockScreenLyricsStyle]) return SGBackgroundValidNumber(value, SGLyricsClipChat);
    if ([key isEqual:SGKeyAppBackgroundMode]) return SGBackgroundValidNumber(value, SGBackgroundArtwork);
    if ([key isEqual:SGKeyAppBackgroundRGB]) return SGBackgroundValidNumber(value, 0xFFFFFF);
    if ([key isEqual:SGKeyArtworkDesigns]) return SGArtworkValidDesigns(value);
    if ([key isEqual:SGRKeyTheme]) return SGRThemeValid(value);
    if ([key isEqual:SGKeyArtistOrder]) return SGArtistOrderValid(value);
    if ([key isEqual:SGKeyVitrineDJPhoneVoice])
        return [value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length &&
            [value rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location == NSNotFound;
    if ([key isEqual:SGKeyVitrineDJDailyLimit])
        return CFGetTypeID((__bridge CFTypeRef)value) != CFBooleanGetTypeID() && isfinite([value doubleValue]) &&
            [value integerValue] >= 0 && [value isEqual:@([value integerValue])];
    if ([key isEqual:SGKeyPopularLimit]) {
        double limit = [value doubleValue];
        return CFGetTypeID((__bridge CFTypeRef)value) != CFBooleanGetTypeID() &&
            limit >= 0 && limit <= SGPopularExpanded && limit == floor(limit);
    }
    if (streamSwitch(key) || [key isEqual:SGKeyVitrineDJSuggestions] ||
        [key isEqual:SGKeyArtistSearchPinned] || [key isEqual:SGKeyLikedPullSearch] || [key isEqual:SGKeyAlbumPullSearch] ||
        [key isEqual:SGKeyAlbumSearchButton] ||
        [key isEqual:SGKeyAlbumDownloadMenu] ||
        [key isEqual:SGRKeyPageAmbient] || [key isEqual:SGRKeyPageAmbientBeat] || [key isEqual:SGRKeyPodcast] ||
        [key isEqual:SGRKeyLyricsBehindMic] || [key isEqual:SGRKeyLyricsTapHighlight] ||
        [key isEqual:SGRKeyAppLandscape] || [key isEqual:SGRKeyLibraryPinnedRow])
        return [value isEqual:@0] || [value isEqual:@1];
    if ([key isEqual:SGRKeyPageAmbientSpeed] || [key isEqual:SGRKeyLikedStyle] ||
        [key isEqual:SGRKeyMotionMode] || [key isEqual:SGRKeyHapticPolicy]) {
        if (CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID()) return NO;
        if ([key isEqual:SGRKeyLikedStyle])
            return [value integerValue] >= 0 && [value integerValue] <= SGRLikedAccent && [value isEqual:@([value integerValue])];
        return [@[@0, @1, @2] containsObject:value];
    }
    if (barTintSetting(key)) {
        if (CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID()) return NO;
        double n = [value doubleValue];
        return n >= 0 && n <= ([key isEqual:SGRKeyMiniTintMode] ? SGRMiniTintCustom : 0xFFFFFF) && n == floor(n);
    }
    if (SGIsMenuLayoutKey(key)) {
        if (!SGRMenuLayoutValid(key, value)) return NO;
    } else if ([key isEqual:SGKeySpeedPitchSongs]) {
        if (!songRecords(value)) return NO;
    } else if ([key isEqual:SGKeyLyricsPins] || [key isEqual:SGKeyLyricsAlsongPins]) {
        for (NSString *track in value) {
            id pin = value[track];
            if (!track.length || ![pin isKindOfClass:NSNumber.class] || !SGLyricsDecimalID(pin) ||
                [pin longLongValue] <= 0 || [pin compare:@(LLONG_MAX)] == NSOrderedDescending) return NO;
        }
    } else if ([key isEqual:@"spotifyglass.artistBlock.list"]) {
        for (id artist in value)
            if (![artist isKindOfClass:NSDictionary.class] || ![artist[@"uri"] isKindOfClass:NSString.class] ||
                ![artist[@"name"] isKindOfClass:NSString.class]) return NO;
    } else if ([key isEqual:SGKeyArtistPhotoSources] || [key isEqual:SGKeyMotionSources]) {
        if (![value isEqual:SGArtworkOrder(value, [key isEqual:SGKeyMotionSources] ? SGArtworkCanvas : SGArtworkSpotify)]) return NO;
    } else if ([key isEqual:SGRKeyArtistReleaseOverrides]) {
        // Validate links, edits and order together, independently of this device's local library.
        if (!SGRArtistReleaseOverridesValid(value)) return NO;
    } else if ([key isEqual:SGRKeyArtistHiddenReleases]) {
        if (!SGRArtistHiddenReleasesValid(value)) return NO;
    } else if ([key hasSuffix:@".navbar.layout"] || [key isEqual:@"spotifyglass.redesign.navbar.apart"]) {
        if (!listOf(value, NSDictionary.class)) return NO;
        for (NSDictionary *tab in value) {
            if (![tab[@"id"] isKindOfClass:NSString.class]) return NO;
            for (NSString *field in @[@"title", @"uri", @"icon", @"iconSet", @"customTitle"])
                if (tab[field] && ![tab[field] isKindOfClass:NSString.class]) return NO;
            if (tab[@"hidden"] && ![tab[@"hidden"] isKindOfClass:NSNumber.class]) return NO;
        }
    } else if ([key isEqual:SGKeyTapActions]) {
        if (!listOf(value, NSDictionary.class)) return NO;
        for (NSDictionary *place in value) {
            if (![place[@"place"] isKindOfClass:NSString.class]) return NO;
            for (NSString *gesture in @[@"double", @"hold"])
                if (place[gesture] && ![place[gesture] isKindOfClass:NSNumber.class]) return NO;
        }
    } else if (kind == NSArray.class) {
        if (!listOf(value, [key hasSuffix:@".recent"] || [key hasSuffix:@".autoTranslationOrder"] ? NSNumber.class : NSString.class)) return NO;
    } else if (kind == NSDictionary.class) {
        for (id entry in [value allValues]) {
            if ([key isEqual:@"spotifyglass.gestures.zones"]) {
                if (!listOf(entry, NSNumber.class)) return NO;
            } else if ([key isEqual:@"spotifyglass.blockedSongs"]) {
                if (!listOf(entry, NSString.class) || [entry count] != 2) return NO;
            } else if ([key isEqual:@"spotifyglass.lyrics.languageRules"]) {
                if (![entry isKindOfClass:NSDictionary.class] || ![entry[@"translation"] isKindOfClass:NSNumber.class] ||
                    ![entry[@"pronunciation"] isKindOfClass:NSNumber.class]) return NO;
            } else if ([key isEqual:SGRKeyVisualiserParams]) {
                if (![entry isKindOfClass:NSDictionary.class]) return NO;
                for (NSString *param in entry) {
                    id item = entry[param];
                    if ([param isEqual:SGRVisualiserInk]) {
                        if (![item isKindOfClass:NSString.class] || [item length] != 7 ||
                            [item rangeOfString:@"#[0-9A-Fa-f]{6}" options:NSRegularExpressionSearch].location == NSNotFound) return NO;
                    } else if (![item isKindOfClass:NSNumber.class]) return NO;
                }
            } else if (![entry isKindOfClass:[key isEqual:@"spotifyglass.lyrics.trackLanguages"] ? NSString.class : NSNumber.class]) return NO;
        }
    }
    return [NSPropertyListSerialization propertyList:value isValidForFormat:NSPropertyListBinaryFormat_v1_0];
}

// Settings exported by spoti.pw 0.50 under its own names, in ours. Its player background knows only
// Fluid (0) and Animated (1); its artwork sources call Spotify's clips "spotify". Its menu row cache and
// one-time notices have no counterpart and are left out.
static NSDictionary *fromSpotiExport(NSDictionary *settings) {
    NSDictionary<NSString *, NSString *> *renamed = @{
        @"spotifyglass.redesign.sing": @"spotifyglass.sing",
        @"spotifyglass.redesign.sing.ignoreHeat": @"spotifyglass.sing.ignoreHeat",
        @"spotifyglass.redesign.spatialVoice": @"spotifyglass.sing.spatial",
        @"spotifyglass.redesign.player.hideVideoSwitch": @"spotifyglass.hide.videoSwitch",
        @"spotifyglass.gestures.head": @"spotifyglass.headgestures",
        @"spotifyglass.redesign.inlinePlayer": @"spotifyglass.redesign.navbar.minimize",
    };
    NSSet<NSString *> *dropped = [NSSet setWithArray:@[@"spotifyglass.redesign.menuNumbers", @"spotifyglass.eevee.warned",
                                                       @"spotifyglass.spotifyversion.warned", @"spotifyglass.lockscreen.lyricsartwork"]];
    NSMutableDictionary *ours = [NSMutableDictionary dictionary];
    for (NSString *key in settings) {
        id value = settings[key];
        if ([dropped containsObject:key]) continue;
        if ([key isEqualToString:@"spotifyglass.redesign.player.backdrop"]) {
            NSString *target = @"spotifyglass.redesign.player.background";
            if (settings[target]) continue;
            // A present but invalid legacy value is not a missing choice in a replacement backup.
            ours[target] = [value isEqual:@0] || [value isEqual:@"0"] ? @(SGRPlayerBackgroundFluid) :
                [value isEqual:@1] || [value isEqual:@"1"] ? @(SGRPlayerBackgroundAnimated) : NSNull.null;
        } else if ([key isEqualToString:@"spotifyglass.redesign.player.artworksources"] && [value isKindOfClass:NSArray.class]) {
            NSMutableArray *sources = [NSMutableArray array];
            for (NSString *source in value) [sources addObject:[source isEqual:@"spotify"] ? @"canvas" : source];
            ours[@"spotifyglass.motion.sources"] = sources;
        } else {
            ours[renamed[key] ?: key] = value;
        }
    }
    return ours;
}

// Older files without per-item customizations should not erase them.
static BOOL keptWhenMissing(NSString *key) {
    if ([key isEqual:SGRKeyArtistReleaseOverrides]) return YES;
    return [key isEqual:SGKeyArtworkDesigns] || [key isEqual:SGKeyLyricsPins] ||
        [key isEqual:SGKeyLyricsAlsongPins] || [key isEqual:SGKeySpeedPitchSongs];
}

static BOOL validPinSnapshot(NSDictionary *settings, NSDictionary *stored, NSDictionary *registered) {
    if (!settings[SGKeyLyricsPins] && !settings[SGKeyLyricsAlsongPins]) return YES;
    NSDictionary *lrc = settings[SGKeyLyricsPins] ?: stored[SGKeyLyricsPins] ?: @{};
    NSDictionary *alsong = settings[SGKeyLyricsAlsongPins] ?: stored[SGKeyLyricsAlsongPins] ?: @{};
    const NSUInteger maximumPins = 500;
    if (![lrc isKindOfClass:NSDictionary.class] || ![alsong isKindOfClass:NSDictionary.class] ||
        lrc.count + alsong.count > maximumPins) return NO;
    for (NSString *track in lrc) if (alsong[track]) return NO;
    return importable(SGKeyLyricsPins, lrc, registered) && importable(SGKeyLyricsAlsongPins, alsong, registered);
}

static NSError *importSettings(NSDictionary *settings, NSUserDefaults *store, NSDictionary *stored) {
    settings = coverChoices(fromSpotiExport(settings));
    NSDictionary *registered = [store volatileDomainForName:NSRegistrationDomain];
    id designs = settings[SGKeyArtworkDesigns];
    if (designs) {
        NSError *error = nil;
        if (!SGArtworkRestore(designs, &error)) return error;
    }
    BOOL pinsFit = validPinSnapshot(settings, stored, registered);
    NSArray *covers = @[SGRKeyAlbumFullCover, SGRKeyPlaylistFullCover];
    BOOL coversFit = YES;
    for (NSString *key in [covers arrayByAddingObject:SGRKeyFullBleedCovers])
        if (settings[key] && ![settings[key] isEqual:@0] && ![settings[key] isEqual:@1]) coversFit = NO;
    if (coversFit && stored[SGRKeyFullBleedCovers] && ![store boolForKey:SGRKeyFullCoverMigrated])
        [store setBool:YES forKey:SGRKeyFullCoverMigrated];
    for (NSString *key in stored)
        if (!settings[key] && !keptWhenMissing(key) && (coversFit || ![covers containsObject:key]) &&
            importable(key, stored[key], registered)) [store removeObjectForKey:key];
    NSUInteger skipped = 0;
    for (NSString *key in settings) {
        if ([key isEqual:SGKeyArtworkDesigns]) continue;
        id value = settings[key];
        if ([key isEqual:SGKeyDSPUserPresets]) {
            NSDictionary *presets = SGDSPBackupPresets(value, YES);
            if (presets.count) {
                id existing = stored[key];
                NSMutableDictionary *merged = [existing isKindOfClass:NSDictionary.class] ? [existing mutableCopy] : [NSMutableDictionary dictionary];
                [merged addEntriesFromDictionary:presets];
                [store setObject:merged forKey:key];
            } else skipped++;
            continue;
        }
        BOOL fits = [key isEqual:SGKeyLyricsPins] || [key isEqual:SGKeyLyricsAlsongPins] ? pinsFit :
            (coversFit || ![covers containsObject:key]) && importable(key, value, registered);
        if (fits) [store setObject:value forKey:key];
        else skipped++;
    }
    if (![store boolForKey:SGKeyRedesign]) [store removeObjectForKey:SGKeyRedesignUntested];
    if (store == NSUserDefaults.standardUserDefaults) {
        // Even when AutoMix was already on, apply the imported style without losing the original Spotify settings.
        if ([store boolForKey:SGKeyAutoMix]) [store setBool:YES forKey:SGKeyAutoMixImported];
        else [store removeObjectForKey:SGKeyAutoMixImported];
        SGReloadTrackColors();
    }
    SGLog(@"import: set %lu keys, skipped %lu", (unsigned long)(settings.count - skipped), (unsigned long)skipped);
    return nil;
}

@interface SGSettingsPicker : NSObject <UIDocumentPickerDelegate, UIAdaptivePresentationControllerDelegate>
@property (nonatomic, weak) UIViewController *presenter;
@property (nonatomic, weak) UIDocumentPickerViewController *picker;
@property (nonatomic, weak) UIAlertController *alert;
@property (nonatomic) BOOL pending, reading, modalPresented;
- (void)finish;
@end

static const NSUInteger kSettingsImportLimitBytes = 5 * 1024 * 1024;

static BOOL settingsPresentationAttached(UIViewController *owner, UIViewController *modal) {
    if (modal.presentingViewController) return YES;
    for (UIViewController *page = owner; page; page = page.parentViewController) {
        if (page.presentedViewController == modal) return YES;
    }
    return NO;
}

// The picker gives us a local copy. Reject a large file before reading it, and bound the stream too
// so a file that grows after the size check cannot make the import allocate without a limit.
static NSDictionary *readSettingsFile(NSURL *url) {
    NSNumber *size = nil;
    if (![url getResourceValue:&size forKey:NSURLFileSizeKey error:nil] || size.unsignedLongLongValue > kSettingsImportLimitBytes) return nil;
    NSInputStream *stream = [NSInputStream inputStreamWithURL:url];
    [stream open];
    NSMutableData *data = [NSMutableData data];
    uint8_t buffer[16384];
    NSInteger count = 0;
    while (data.length <= kSettingsImportLimitBytes
           && (count = [stream read:buffer maxLength:MIN(sizeof(buffer), kSettingsImportLimitBytes + 1 - data.length)]) > 0) {
        [data appendBytes:buffer length:(NSUInteger)count];
    }
    [stream close];
    if (count < 0 || data.length > kSettingsImportLimitBytes) return nil;
    id file = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    return [file isKindOfClass:NSDictionary.class] && [file[@"settings"] isKindOfClass:NSDictionary.class] ? file : nil;
}

@implementation SGSettingsPicker

- (void)finish {
    self.pending = NO;
    self.reading = NO;
    self.modalPresented = NO;
    self.presenter = nil;
    self.picker = nil;
    self.alert = nil;
}

- (void)presentModal:(UIViewController *)modal {
    __weak UIViewController *weakModal = modal;
    [self.presenter presentViewController:modal animated:YES completion:^{
        UIViewController *completed = weakModal;
        if (completed && (completed == self.picker || completed == self.alert)) self.modalPresented = YES;
    }];
}

- (void)presentFile:(NSDictionary *)file {
    NSString *title, *message;
    UIAlertAction *confirm = nil;
    if (file) {
        NSString *mod = [file[@"mod"] isKindOfClass:NSString.class] ? file[@"mod"] : @"unknown";
        title = SGL(@"settings.mod.backup.import_confirm.alert.title", @"Import settings?");
        message = [NSString stringWithFormat:SGL(@"settings.mod.backup.import_confirm.alert.message", @"Your settings are replaced by the file's, exported from version %@. Anything it does not have goes back to its default, except audio presets: the file's are added, replacing any of the same name, and yours stay. Spotify restarts."), mod];
        confirm = [UIAlertAction actionWithTitle:SGL(@"settings.mod.backup.action.import_and_restart", @"Import and restart") style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
            if (![self.alert.actions containsObject:action]) return;
            [self finish];
            NSError *error = importSettings(file[@"settings"], NSUserDefaults.standardUserDefaults, storedDefaults());
            if (error) {
                [SGTopController() presentViewController:settingsAlert(SGL(@"studio.title", @"Cover & Logo Studio"),
                    error.localizedDescription, nil, nil) animated:YES completion:nil];
                return;
            }
            SGRestartSpotify();
        }];
    } else {
        title = SGL(@"settings.mod.backup.invalid_file.alert.title", @"Not a settings file");
        message = SGL(@"settings.mod.backup.invalid_file.alert.message", @"Pick a file made by Export settings.");
    }
    UIAlertController *alert = settingsAlert(title, message, confirm, ^(UIAlertAction *action) {
        if ([self.alert.actions containsObject:action]) [self finish];
    });
    self.picker = nil;
    self.reading = NO;
    self.modalPresented = NO;
    self.alert = alert;
    [self presentModal:alert];
}

- (void)presentFile:(NSDictionary *)file afterPicker:(UIDocumentPickerViewController *)picker
           deadline:(NSTimeInterval)deadline dismissalStarted:(BOOL)dismissalStarted {
    if (self.picker != picker || !self.reading) return;
    UIViewController *owner = self.presenter;
    if (!owner) {
        SGLog(@"import: settings screen was released before the result alert");
        [self finish];
        return;
    }
    // A full-screen picker temporarily removes the settings view from the window.
    BOOL inWindow = owner.viewIfLoaded.window != nil;
    BOOL attached = settingsPresentationAttached(owner, picker);
    BOOL dismissing = picker.isBeingDismissed;
    if (inWindow && !attached && !dismissing && !picker.transitionCoordinator && SGDiagnosticsCanPresentFrom(owner)) {
        [self presentFile:file];
        return;
    }
    if (NSProcessInfo.processInfo.systemUptime >= deadline) {
        SGLog(@"%@", inWindow ? @"import: presentation stayed busy until the result alert timed out"
                              : @"import: settings view did not return to the window before the result alert timed out");
        [self finish];
        return;
    }
    if (dismissing) dismissalStarted = YES;
    if (attached && !dismissalStarted) {
        dismissalStarted = YES;
        [picker dismissViewControllerAnimated:YES completion:nil];
    }
    // UIKit can clear the presentation context after its transition completion, or supply
    // no coordinator for a remote picker. Recheck the actual hierarchy on a later main turn.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 50 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
        [self presentFile:file afterPicker:picker deadline:deadline dismissalStarted:dismissalStarted];
    });
}

- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)picker {
    if (self.picker == picker && !self.reading) [self finish];
}

- (void)presentationControllerDidDismiss:(UIPresentationController *)presentationController {
    if (presentationController.presentedViewController == self.picker && !self.reading) [self finish];
}

- (void)documentPicker:(UIDocumentPickerViewController *)picker didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    if (!self.pending || self.reading || self.picker != picker) return;
    self.reading = YES;
    NSURL *url = urls.firstObject;
    // Open the imported copy independently of UIKit's dismissal callbacks.
    BOOL scoped = [url startAccessingSecurityScopedResource];
    BOOL dismissalStarted = picker.isBeingDismissed;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSDictionary *file = readSettingsFile(url);
        if (scoped) [url stopAccessingSecurityScopedResource];
        dispatch_async(dispatch_get_main_queue(), ^{
            [self presentFile:file afterPicker:picker deadline:NSProcessInfo.processInfo.systemUptime + 3
                dismissalStarted:dismissalStarted];
        });
    });
}

@end

void SGImportSettings(UIViewController *presenter) {
    static SGSettingsPicker *delegate;
    if (!delegate) delegate = [SGSettingsPicker new];
    if (delegate.pending && !delegate.reading) {
        UIViewController *previous = delegate.picker ?: (UIViewController *)delegate.alert;
        if (!delegate.presenter || !previous || (delegate.modalPresented && !previous.isBeingPresented && !previous.isBeingDismissed &&
                          !settingsPresentationAttached(delegate.presenter, previous))) {
            [delegate finish];
        }
    }
    if (delegate.pending) return;
    if (!SGDiagnosticsCanPresentFrom(presenter)) {
        SGLog(@"import: settings screen cannot present the picker");
        return;
    }
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeJSON] asCopy:YES];
    delegate.pending = YES;
    delegate.presenter = presenter;
    delegate.picker = picker;
    picker.delegate = delegate;
    SGPresentDark(picker);
    [delegate presentModal:picker];
    UIPresentationController *presentation = picker.presentationController;
    if (!presentation.delegate) presentation.delegate = delegate;
}
