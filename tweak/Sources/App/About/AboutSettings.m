#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "About.h"
#import "App/Onboarding/Onboarding.h"
#import "App/Pages.h"
#import "Redesigned/ArtworkStudio/SGRArtworkStudio.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/AnimatedArtwork/SGAlbumCovers.h"
#import "Shared/AnimatedArtwork/SGArtistLogos.h"
#import "Shared/AnimatedArtwork/SGFanart.h"
#import "Shared/ArtistProfile/SGArtistProfileStore.h"
#import "Shared/ListeningStats/ListeningStats.h"
#import "Shared/AutoMix/AutoMix.h"
#import "Shared/Flags/Flags.h"
#import "Shared/Navigation/Links.h"
#import "Shared/Lossless/LosslessQuality.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"
#import "Shared/WireGuard/SGWGCredentials.h"
#import "Shared/VitrineDJ/SGDJEleven.h"
#import "Shared/SponsorBlock/SGSponsorBlockContribute.h"
#if SG_WIREGUARD
#import "Shared/WireGuard/SGWGCore.h"
#endif

// Reset preferences, not the history of which introductions have already been shown.
static void sweepSettings(void) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    NSUInteger removed = 0;
    for (NSString *key in [store persistentDomainForName:NSBundle.mainBundle.bundleIdentifier].allKeys) {
        if (![key hasPrefix:@"spotifyglass."]) continue;
        if ([key isEqualToString:SGKeyOnboardingSeen] || [key isEqualToString:SGKeyWhatsNewSeen]) continue;
        // The DJ notebooks survive a settings reset, so their per-account forget cutoffs must survive too.
        if ([key isEqual:SGKeyVitrineDJQueues] || [key isEqual:SGKeyVitrineDJMemory]) continue;
        [store removeObjectForKey:key];
        removed++;
    }
    [store setBool:YES forKey:SGKeyStock];
    SGLog(@"reset: removed %lu keys", (unsigned long)removed);
}

static void resetAll(void) {
    // Restore Spotify's settings while the keys that hold them are still there.
    SGAutoMixApply(NO);
    SGLosslessLowerQuality(NO);
    SGRestartSpotifyAfter(^{ sweepSettings(); });
}

static void confirmReset(void) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:SGL(@"settings.mod.reset.alert.title", @"Reset all settings?")
                                                                  message:SGL(@"settings.mod.reset.alert.message", @"Every switch and lyrics source turns off, flag overrides and the tab bar layout are cleared, and Spotify restarts as it came, with the mod doing nothing until asked. Spotify settings changed by AutoMix and Lossless are restored.")
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"settings.mod.reset.action.reset_and_restart", @"Reset and restart") style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) { resetAll(); }]];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
    SGPresentDark(alert);
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

// Reset all leaves the Keychain alone, so a key outlives a reset; this takes every item Retrine keeps there,
// by each service's own name, and keeps the settings.
static void confirmClearKeychain(void) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:SGL(@"settings.mod.keychain.alert.title", @"Delete saved keys?")
                                                                  message:[@[SGL(@"settings.mod.keychain.alert.message", @"Retrine removes lyrics and translation keys, the personal fanart.tv key, the Deezer ARL, and the WireGuard profile and proxy credentials. WireGuard and proxy settings are cleared. Spotify restarts if either connection is active."),
                                                                             SGL(@"sponsorblock.clear", @"This also removes all private SponsorBlock IDs. They cannot be recovered.")] componentsJoinedByString:@"\n\n"]
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"settings.mod.keychain.action.clear", @"Delete") style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        // Every service is asked even after one refuses, so a locked Keychain leaves as little as possible behind.
        BOOL cleared = YES;
        cleared &= SGGeminiForgetKey();
        cleared &= SGClaudeForgetKey();
        cleared &= SGOpenAIForgetKeys();
        cleared &= SGDJElevenForget();
        cleared &= SGDeepLForgetKey();
        cleared &= SGSpicyLyricsForgetKey();
        cleared &= SGDeezerForgetKey();
        cleared &= SGFanartSaveKey(nil);
        cleared &= SGSponsorBlockForgetUserIDs();
        BOOL networkCleared = SGWGForgetAllCredentials();
        cleared &= networkCleared;
        BOOL restart = NO;
#if SG_WIREGUARD
        restart = networkCleared && SGWGActiveThisLaunch();
#endif
        // The translators' rows, their pages and the lyrics menu follow this notification, as their own
        // Remove does. The lyrics sources read their key at each ask; their rows and the lyrics view hear
        // the sources' own change, so the track playing is announced reloaded and builds its lines again.
        SGLyricsTranslationServiceSettingsChanged();
        NSString *playing = SGKaraokePlayingTrack();
        if (playing.length) [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsDidReloadNotification object:playing];
        if (cleared) {
            SGLog(@"reset: keychain cleared");
            if (restart) SGRestartSpotify();
            return;
        }
        SGLog(@"reset: keychain not cleared, the Keychain refused a delete");
        UIAlertController *failed = [UIAlertController alertControllerWithTitle:SGL(@"settings.mod.keychain.failed.title", @"Keychain not cleared")
                                                                        message:SGL(@"settings.mod.keychain.failed.message", @"The Keychain could not remove every key, so some are still stored on this iPhone. Please try again.")
                                                                 preferredStyle:UIAlertControllerStyleAlert];
        [failed addAction:[UIAlertAction actionWithTitle:SGL(@"common.ok", @"OK") style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
            if (restart) SGRestartSpotify();
        }]];
        SGPresentDark(failed);
        [SGTopController() presentViewController:failed animated:YES completion:nil];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
    SGPresentDark(alert);
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

static void showStorageAction(SGModPage *page, NSString *title) {
    [page revealRowTitled:title];
    SGShowPage(SGTopController(), page);
}

static NSString *artistLogoUsage(void) {
    NSUInteger count;
    uint64_t bytes;
    return SGArtistLogosUsage(&count, &bytes, NULL) ?
        [NSString stringWithFormat:SGL(@"settings.mod.storage.logos.usage", @"Artists: %lu · %@"), (unsigned long)count,
            [NSByteCountFormatter stringFromByteCount:bytes countStyle:NSByteCountFormatterCountStyleFile]] :
        SGL(@"settings.artist.logo.unavailable", @"Custom logo storage is unavailable.");
}
static NSString *clearArtistLogos(void) {
    switch (SGArtistLogosRemoveAll(NULL)) {
        case SGArtistLogoClearNotCommitted: return SGL(@"settings.mod.storage.logos.failed", @"Custom logos could not be removed. Your choices are unchanged.");
        case SGArtistLogoClearCleanupIncomplete: return SGL(@"settings.mod.storage.logos.incomplete", @"Your logo choices were removed, but some files remain. Use Remove all again to finish cleanup.");
        case SGArtistLogoClearComplete: return SGL(@"settings.mod.storage.logos.complete", @"All custom artist logos were removed.");
    }
}
static SGModRow *artistLogoStorage(void) {
    NSString *title = SGL(@"settings.mod.storage.logos", @"Custom artist logos");
    __block NSString *size;
    __block NSUInteger measurement = 0;
    void (^measure)(void) = ^{
        NSUInteger generation = ++measurement;
        size = SGL(@"settings.artwork_clear.calculating", @"Calculating…");
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
            NSString *value = artistLogoUsage();
            dispatch_async(dispatch_get_main_queue(), ^{ if (measurement == generation) size = value; });
        });
    };
    return SGStatActionRow(title, nil, ^NSString *{ if (!size) measure(); return size; }, ^{
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
            message:SGL(@"settings.mod.storage.logos.confirm", @"Remove all custom artist logos? Artists will use their automatic logo or name again.")
            preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:SGL(@"settings.mod.storage.covers.remove", @"Remove all")
            style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
                dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
                    NSString *message = clearArtistLogos();
                    dispatch_async(dispatch_get_main_queue(), ^{
                        measure();
                        SGPresentInformation(SGTopController(), title, message);
                    });
                });
            }]];
        SGPresentDark(alert);
        [SGTopController() presentViewController:alert animated:YES completion:nil];
    });
}

static SGModRow *artistProfileStorage(void) {
    NSString *title = SGL(@"settings.mod.storage.profiles", @"Custom artist photos and videos");
    NSString *unavailable = SGL(@"settings.mod.storage.profiles.unavailable", @"Artist artwork is unavailable for this account.");
    __block SGAccountScope *measured;
    __block NSString *size;
    return SGStatActionRow(title, nil, ^NSString *{
        SGAccountScope *scope = SGAccountScope.current;
        if (!scope) return unavailable;
        if (measured != scope) {
            measured = scope;
            size = SGL(@"settings.artwork_clear.calculating", @"Calculating…");
            dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
                NSUInteger count;
                uint64_t bytes;
                NSString *value = SGArtistProfileUsage(scope, &count, &bytes) ?
                    [NSString stringWithFormat:SGL(@"settings.mod.storage.logos.usage", @"Artists: %lu · %@"), (unsigned long)count,
                        [NSByteCountFormatter stringFromByteCount:bytes countStyle:NSByteCountFormatterCountStyleFile]] : unavailable;
                dispatch_async(dispatch_get_main_queue(), ^{ if (measured == scope) size = value; });
            });
        }
        return size;
    }, ^{
        SGAccountScope *scope = SGAccountScope.current;
        if (!scope || scope != measured) { SGPresentInformation(SGTopController(), title, unavailable); return; }
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
            message:SGL(@"settings.mod.storage.profiles.confirm", @"Remove all custom artist photos and videos for this account on this device?")
            preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:SGL(@"settings.mod.storage.covers.remove", @"Remove all")
            style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
                dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
                    SGProfileClearResult status = SGArtistProfilesClear(scope);
                    dispatch_async(dispatch_get_main_queue(), ^{
                        measured = nil;
                        if (scope != SGAccountScope.current) return;
                        NSString *message = status == SGProfileClearComplete ?
                            SGL(@"settings.mod.storage.profiles.complete", @"Custom artist photos and videos removed.") :
                            status == SGProfileClearIncomplete ?
                            SGL(@"settings.mod.storage.profiles.incomplete", @"Some files remain. Use Remove all again to finish cleanup.") : unavailable;
                        SGPresentInformation(SGTopController(), title, message);
                    });
                });
            }]];
        SGPresentDark(alert);
        [SGTopController() presentViewController:alert animated:YES completion:nil];
    });
}

SGModPage *SGStoragePage(void) {
    NSString *title = SGL(@"settings.mod.storage.covers", @"Custom album covers");
    __block NSString *size;
    __block NSUInteger measurement = 0;
    void (^measure)(void) = ^{
        size = SGL(@"settings.artwork_clear.calculating", @"Calculating…");
        NSUInteger generation = ++measurement;
        SGAlbumCoverUsage(^(NSUInteger count, uint64_t bytes, NSError *error) {
            if (generation != measurement) return;
            size = error.localizedDescription ?: [NSString stringWithFormat:SGL(@"settings.mod.storage.covers.usage", @"Albums: %lu · %@"), (unsigned long)count,
                [NSByteCountFormatter stringFromByteCount:bytes countStyle:NSByteCountFormatterCountStyleFile]];
        });
    };
    SGModRow *covers = SGStatActionRow(title, nil, ^NSString *{
        if (!size) measure();
        return size;
    }, ^{
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
            message:SGL(@"settings.mod.storage.covers.confirm", @"Remove every album cover choice, including selected editions? Albums will use automatic artwork again.")
            preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:SGL(@"settings.mod.storage.covers.remove", @"Remove all") style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
            NSError *error;
            if (!SGAlbumCoverRemoveAll(&error)) SGPresentInformation(SGTopController(), title, error.localizedDescription);
            measure();
        }]];
        SGPresentDark(alert);
        [SGTopController() presentViewController:alert animated:YES completion:nil];
    });
    SGModRow *cacheLimit = SGNeedsRestart(SGSwitchRow(SGL(@"settings.mod.storage.limit", @"Show cache size limit"), nil, SGKeyShowCacheLimit));
    SGModRow *storage = SGActionRow(SGL(@"settings.mod.storage.open", @"Open Spotify storage settings"), nil, ^{
        SGOpenSpotifyURI([NSURL URLWithString:@"spotify:config:storage"]);
    });
    storage.searchIdentifier = @"action.spotifyStorage";
    SGModRow *lyrics = SGDeleteSavedLyricsRow(^{
        showStorageAction((SGModPage *)SGLyricsSettingsPage(), SGL(@"settings.lyrics.offline.delete", @"Delete saved lyrics"));
    });
    NSString *erase = SGL(@"settings.stats.action.erase", @"Erase listening history");
    SGModRow *history = SGActionRow(erase, nil, ^{
        showStorageAction((SGModPage *)SGListeningStatsPage(), erase);
    });
    return [[SGModPage alloc] initWithTitle:SGL(@"settings.mod.storage.title", @"Storage") intro:nil sections:@[
        SGNotedSection(@"Spotify", @[cacheLimit, storage],
            SGL(@"settings.mod.storage.footer", @"Spotify trims its cache to the size you choose and keeps your downloads. With a small cache, Pixie may need to download a streamed track before exporting it.")),
        SGSection(@"Retrine", @[SGSearchIdentified(SGArtworkCacheRow(), @"action.artwork.clear"), covers,
            SGPageRow(SGL(@"studio.folder_covers", @"Custom folder covers"), ^{ return SGRFolderCoverManager(); }),
            artistLogoStorage(), artistProfileStorage(), lyrics,
            SGSavedTranslationsRow(), SGSearchIdentified(history, @"action.stats.history")]),
    ] footer:nil];
}

UIViewController *SGAboutPage(void) {
    __block __weak SGModPage *owner = nil;
    SGModRow *capture = SGOptionRow(SGL(@"settings.mod.capture.title", @"Offer bug reports after captures"),
        SGL(@"settings.mod.capture.subtitle", @"Turn on to preview a report after a screenshot or screen recording. Nothing is shared until you choose."),
        SGKeyCaptureReport);
    capture.changed = ^(BOOL on) { SGRefreshCaptureReport(); };
    capture.visible = ^BOOL{ return !SGHidden(SGKeyStock); };
    SGModRow *language = SGChoiceRow(SGL(@"settings.mod.language.title", @"Language"), nil, SGKeyLanguage,
        @[SGL(@"settings.mod.language.system", @"System"),
          SGL(@"settings.mod.language.english", @"English"),
          SGL(@"settings.mod.language.korean", @"한국어"),
          SGL(@"settings.mod.language.spanish", @"Español"),
          SGL(@"settings.mod.language.vietnamese", @"Tiếng Việt"),
          SGL(@"settings.mod.language.russian", @"Русский"),
          SGL(@"settings.mod.language.chinese", @"简体中文"),
          SGL(@"settings.mod.language.czech", @"Čeština"),
          SGL(@"settings.mod.language.ukrainian", @"Українська"),
          SGL(@"settings.mod.language.polish", @"Polski"),
          SGL(@"settings.mod.language.italian", @"Italiano")], 0);
    language.needsRestart = YES;
    SGModRow *reset = SGWithSymbol(SGEraseRow(SGL(@"settings.mod.reset.title", @"Reset all settings"), nil, ^{ confirmReset(); }), @"trash");
    // Reset all removes the settings; the keys live in the Keychain, which it leaves alone, so this takes them.
    SGModRow *clearKeys = SGEraseRow(SGL(@"settings.mod.keychain.delete.title", @"Delete saved keys"),
                                    SGL(@"settings.mod.keychain.delete.subtitle", @"API keys, SponsorBlock IDs and network credentials"), ^{ confirmClearKeychain(); });
    SGFormerly(SGWithSymbol(clearKeys, @"key"), SGL(@"settings.mod.keychain.title", @"Clear Keychain"));
    NSString *spotify = SGSpotifyVersion();
    if ([SGSpotifyLikelyWorksVersions containsObject:spotify]) spotify = [spotify stringByAppendingString:SGL(@"settings.mod.spotify_version.likely_works", @", likely works")];
    else if (![SGSpotifySupportedVersions containsObject:spotify]) spotify = [NSString stringWithFormat:SGL(@"settings.mod.spotify_version.made_for", @"%@, made for %@"), spotify, SGSpotifyMadeFor];
    // The row reads out where the build stands and opens the changelog of everything newer than it.
    SGModRow *updates = SGPageRow(SGL(@"settings.mod.updates.title", @"Updates"), ^UIViewController *{ return SGUpdatePage(); });
    updates.value = ^NSString *{ return SGUpdateStatus(); };
    updates.searchIdentifier = @"page.mod.updates";
    NSMutableArray<SGModRow *> *links = [NSMutableArray array];
    if (SGRepoURL) [links addObject:SGWithSymbol(SGLinkRow(@"GitHub", nil, SGRepoURL), @"chevron.left.forwardslash.chevron.right")];
    [links addObjectsFromArray:@[
        SGWithSymbol(SGLinkRow(@"Discord", nil, SGDiscordURL), @"bubble.left.and.bubble.right"),
        SGWithSymbol(SGLinkRow(@"Telegram", nil, SGTelegramURL), @"paperplane"),
        SGWithSymbol(SGPageRow(SGL(@"settings.mod.licenses.title", @"Licenses"), ^UIViewController *{ return SGLicensesPage(); }), @"doc.text"),
        SGWithSymbol(SGActionRow(SGL(@"settings.mod.tour.title", @"Welcome tour"), nil, ^{ SGShowOnboarding(); }), @"map"),
    ]];
    if (SGWhatsNewChanges().count) [links insertObject:SGWithSymbol(SGActionRow(SGL(@"settings.mod.whats_new.title", @"What's New"), nil, ^{ SGShowWhatsNew(); }), @"sparkles") atIndex:links.count - 1];
    NSMutableArray<SGModRow *> *build = [NSMutableArray arrayWithObjects:updates,
        SGStatRow(SGL(@"settings.mod.version.title", @"Version"), ^NSString *{ return @(SG_VERSION); }),
        SGStatRow(@"Spotify", ^NSString *{ return spotify; }), nil];
    SGModRow *signedUntil = SGSigningExpiryRow();
    if (signedUntil) [build addObject:signedUntil];
    SGModPage *page = [[SGModPage alloc] initWithTitle:SGL(@"settings.mod.title", @"Mod") intro:nil sections:@[
        SGSection(nil, build),
        SGSection(nil, links),
        SGNotedSection(nil, @[language], language.choiceFooter),
        SGSection(nil, @[SGSearchIdentified(SGPageRow(SGL(@"settings.mod.storage.title", @"Storage"), ^UIViewController *{ return SGStoragePage(); }), @"page.mod.storage")]),
        SGSection(nil, @[
            SGWithSymbol(SGActionRow(SGL(@"settings.mod.export_settings.title", @"Export settings"), nil, ^{ SGExportSettings(); }), @"square.and.arrow.up"),
            SGWithSymbol(SGActionRow(SGL(@"settings.mod.import_settings.title", @"Import settings"), nil, ^{ SGImportSettings(owner); }), @"square.and.arrow.down"),
        ]),
        SGSection(SGL(@"settings.mod.support", @"Support & diagnostics"), @[
            SGWithSymbol(capture, @"camera.viewfinder"),
            SGWithSymbol(SGActionRow(SGL(@"settings.mod.share_diagnostics.title", @"Share diagnostics"), SGL(@"settings.mod.share_diagnostics.subtitle", @"For a bug report: versions, ad counts, this launch's log and Spotify's config. Song names can show."),
                                   ^{ SGShareDiagnostics(owner); }), @"stethoscope"),
            SGWithNew(SGWithSymbol(SGPageRow(SGL(@"settings.mod.report.title", @"Report a problem"), ^UIViewController *{ return SGReportListPage(); }), @"exclamationmark.bubble"), @"reportProblem"),
        ]),
        SGSection(nil, @[clearKeys, reset]),
    ] footer:nil];
    owner = page;
    return page;
}
