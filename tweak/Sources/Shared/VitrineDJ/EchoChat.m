#import "EchoChat.h"
#import "EchoPlaylist.h"
#import "EchoSpotify.h"
#import "VitrineDJ.h"
#import "SGDJLearning.h"
#import "SGDJLines.h"
#import "SGDJMemory.h"
#import "Core/SGCore.h"
#import "Core/SGTopController.h"
#import "Settings/SGPageStyle.h"
#import "Shared/Account/SGAccountScope.h"
#import "Shared/ListeningStats/ListeningStats.h"
#import "Shared/ListeningStats/SGPlayLog.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"

@interface SGDJWriting : NSObject
+ (BOOL)knows:(NSString *)language;
+ (void)draft:(NSString *)prompt done:(void (^)(NSArray *lines))done;
@end

NSString *SGEchoTitle(void) { return SGL(@"dj.echo.title", @"Ask Retrine DJ"); }

NSString *SGDJBrain(void) {
    return SGDJResolveBrain([NSUserDefaults.standardUserDefaults stringForKey:SGKeyVitrineDJRequests],
                            SGAIListProviders(), [SGDJWriting knows:SGLanguage()]);
}

@interface SGEchoChat : UITableViewController
@end

@implementation SGEchoChat {
    SGEchoRevision *_draft;
    SGEchoSpotify *_spotify;
    SGAccountScope *_account;
    NSString *_brain;
    UISegmentedControl *_mode;
    UIBarButtonItem *_undo, *_share, *_save;
    BOOL _busy;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = SGEchoTitle();
    _account = SGAccountScope.current;
    _spotify = [SGEchoSpotify new];
    _brain = SGDJBrain();
    BOOL apple = [_brain isEqual:SGDJWordsApple];
    _mode = [[UISegmentedControl alloc] initWithItems:@[SGL(@"dj.echo.history", @"Listening history"),
        apple || !_brain ? SGL(@"settings.translation.intelligence.title", @"Apple Intelligence") : SGAIProviderName(_brain)]];
    _mode.selectedSegmentIndex = 0;
    [_mode setEnabled:_brain != nil forSegmentAtIndex:1];
    [_mode addTarget:self action:@selector(refresh) forControlEvents:UIControlEventValueChanged];
    self.navigationItem.titleView = _mode;
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose target:self action:@selector(close)];
    _undo = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemUndo target:self action:@selector(undo)];
    _share = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAction target:self action:@selector(share)];
    _save = [[UIBarButtonItem alloc] initWithTitle:nil style:UIBarButtonItemStyleDone target:self action:@selector(spotify)];
    UIBarButtonItem *space = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil];
    self.toolbarItems = @[_undo, _share, space, _save];
    self.navigationController.toolbarHidden = NO;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(accountChanged:) name:SGAccountDidChange object:nil];
    [self refresh];
}

- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)accountChanged:(NSNotification *)note {
    if (_account == SGAccountScope.current) return;
    _spotify = nil;
    _draft = nil;
    [self.tableView reloadData];
    [self.navigationController dismissViewControllerAnimated:YES completion:nil];
}
- (void)refresh {
    self.tableView.allowsSelection = !_busy;
    _mode.enabled = !_busy && !_draft;
    _undo.enabled = !_busy && _draft;
    _share.enabled = !_busy && _draft.selected.count;
    _save.enabled = _share.enabled;
    _save.title = _draft.uris ? SGL(@"dj.echo.save", @"Save to Spotify") : SGL(@"dj.echo.match", @"Match on Spotify");
    [self.tableView reloadData];
}
- (void)undo { _draft = _draft.previous; [self refresh]; }
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return _draft ? 2 : 1; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section ? 1 + _draft.songs.count : 1;
}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section) return nil;
    if (_draft) return [_draft.requests componentsJoinedByString:@"\n"];
    if (!_mode.selectedSegmentIndex) return SGL(@"dj.echo.local", @"Name an artist, album or song from your listening history. Start with a number for a shorter list. Everything stays here until you save or share.");
    return [_brain isEqual:SGDJWordsApple] ? SGL(@"dj.echo.device", @"Draft on this iPhone with Apple Intelligence.") :
        SGL(@"dj.echo.cloud", @"Only your requests go to the selected AI service. Matching sends artist and song names to Spotify.");
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    cell.textLabel.numberOfLines = 0;
    if (!path.section) {
        cell.textLabel.text = _busy ? SGL(@"dj.echo.working", @"Working…") : _draft ? SGL(@"dj.echo.revise", @"Revise the playlist") : SGEchoTitle();
        cell.imageView.image = [UIImage systemImageNamed:@"text.bubble"];
    } else if (!path.row) {
        cell.textLabel.text = _draft.name;
        cell.imageView.image = [UIImage systemImageNamed:@"pencil"];
    } else {
        NSUInteger index = path.row - 1;
        NSArray *song = _draft.songs[index];
        BOOL missing = _draft.uris && !_draft.uris[index].length;
        cell.textLabel.text = song.lastObject;
        cell.detailTextLabel.text = song.firstObject;
        cell.imageView.image = [UIImage systemImageNamed:missing ? @"questionmark.circle" : [_draft.selected containsIndex:index] ? @"checkmark.square.fill" : @"square"];
        if (missing) { cell.userInteractionEnabled = NO; cell.contentView.alpha = .45; }
        else if ([_draft.selected containsIndex:index]) cell.accessibilityTraits |= UIAccessibilityTraitSelected;
    }
    return cell;
}
- (void)input:(NSString *)title detail:(NSString *)detail initial:(NSString *)initial secret:(BOOL)secret done:(void (^)(NSString *))done {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:detail preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.secureTextEntry = secret;
        field.text = initial;
        field.autocorrectionType = UITextAutocorrectionTypeNo;
        field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    }];
    __weak UIAlertController *shown = alert;
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.ok", @"OK") style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *text = [shown.textFields.firstObject.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (text.length && self->_account == SGAccountScope.current) done(text);
    }]];
    SGPresentDark(alert);
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path {
    [tableView deselectRowAtIndexPath:path animated:YES];
    if (!path.section) {
        [self input:SGEchoTitle() detail:nil initial:nil secret:NO done:^(NSString *text) { [self ask:text]; }];
    } else if (!path.row) {
        [self input:SGL(@"dj.echo.rename", @"Playlist title") detail:nil initial:_draft.name secret:NO done:^(NSString *text) {
            self->_draft.name = text;
            [self refresh];
        }];
    } else {
        NSUInteger i = path.row - 1;
        if ([_draft.selected containsIndex:i]) [_draft.selected removeIndex:i]; else [_draft.selected addIndex:i];
        [self refresh];
    }
}
- (void)finish:(NSString *)message {
    _busy = NO;
    self.navigationController.modalInPresentation = NO;
    self.navigationItem.leftBarButtonItem.enabled = YES;
    [self refresh];
    if (message && self.view.window && _account == SGAccountScope.current) SGPresentInformation(self, SGEchoTitle(), message);
}
- (void)ask:(NSString *)request {
    _busy = YES;
    [self refresh];
    SGEchoRevision *before = _draft;
    __weak typeof(self) weakSelf = self;
    void (^accept)(SGEchoRevision *) = ^(SGEchoRevision *result) {
        SGEchoChat *page = weakSelf;
        if (!page || page->_account != SGAccountScope.current) return;
        if (result) page->_draft = result;
        [page finish:result ? nil : page->_mode.selectedSegmentIndex ? SGL(@"dj.echo.failed", @"No draft. Check the DJ brain and API keys, or use listening history.") :
            SGL(@"dj.echo.empty", @"No songs found. Play some tracks first or change your request.")];
    };
    if (_mode.selectedSegmentIndex) {
        NSString *prompt = SGEchoPrompt([(before.requests ?: @[]) arrayByAddingObject:request]);
        void (^answer)(NSArray *) = ^(NSArray *lines) { accept([SGEchoRevision draft:lines request:request previous:before]); };
        if ([_brain isEqual:SGDJWordsApple]) [SGDJWriting draft:prompt done:answer];
        else SGAIAskForList(_brain, prompt, SGEchoListCount, @"playlist entries", ^(NSArray *lines, NSString *error) { answer(lines); });
        return;
    }
    SGPlayLog *history = SGListeningLog(), *choices = SGListeningChosenLog();
    if (!history || !choices) { accept(nil); return; }
    [history loadWithCompletion:^{
        [choices loadWithCompletion:^{
            NSArray *all = history.plays, *chosen = choices.plays;
            NSSet *hidden = SGDJTasteNow().hidden;
            NSArray *others = SGDJNightsAt(SGDJOwn()[@"nights"], NSDate.date.timeIntervalSince1970, NSTimeZone.localTimeZone, NO);
            dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
                NSArray *plays = SGDJPlaysWithout(others, SGDJOwnPlays(all, chosen));
                SGEchoRevision *draft = [SGEchoRevision history:plays excluding:hidden request:request previous:before];
                dispatch_async(dispatch_get_main_queue(), ^{ accept(draft); });
            });
        }];
    }];
}
- (void)share {
    UIActivityViewController *sheet = [[UIActivityViewController alloc] initWithActivityItems:@[_draft.shareText] applicationActivities:nil];
    sheet.popoverPresentationController.barButtonItem = _share;
    SGPresentDark(sheet);
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)spotify {
    if (!_spotify.connected) {
        [self input:SGL(@"dj.echo.client", @"Spotify client ID") detail:[NSString stringWithFormat:SGL(@"dj.echo.redirect", @"Register %@ as the redirect URI in your Spotify developer app. Enter the client ID, not the secret. It won’t be saved."), SGEchoSpotify.redirectURI] initial:nil secret:YES done:^(NSString *client) {
            self->_busy = YES;
            [self refresh];
            __weak typeof(self) weakSelf = self;
            [self->_spotify connect:client window:self.view.window done:^(BOOL ok) {
                [weakSelf finish:ok ? nil : SGL(@"dj.echo.login", @"Could not connect to Spotify.")];
                if (ok) [weakSelf spotify];
            }];
        }];
        return;
    }
    if (!_draft.uris) {
        _busy = YES;
        [self refresh];
        __weak typeof(self) weakSelf = self;
        [_spotify match:_draft.songs done:^(NSArray *uris) {
            SGEchoChat *page = weakSelf;
            if (page) [page finish:[page->_draft reviewMatches:uris] ? nil : SGL(@"dj.echo.unmatched", @"No matches. Check Spotify and try again.")];
        }];
        return;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:_draft.name message:[NSString stringWithFormat:SGL(@"dj.echo.confirm", @"Create a private playlist with %lu selected tracks in the connected Spotify account?"), (unsigned long)_draft.selected.count] preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.save", @"Save") style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        self->_busy = YES;
        self.navigationController.modalInPresentation = YES;
        self.navigationItem.leftBarButtonItem.enabled = NO;
        [self refresh];
        SGEchoRevision *draft = self->_draft;
        [self->_spotify save:draft.name uris:[draft.uris objectsAtIndexes:draft.selected] done:^(NSURL *link, BOOL complete) {
            [self finish:complete ? SGL(@"dj.echo.saved", @"Playlist saved to Spotify.") : link ?
                SGL(@"dj.echo.partial", @"Playlist created, but adding the tracks could not be confirmed. Check Spotify.") :
                SGL(@"dj.echo.uncertain", @"Save not confirmed. Check Spotify before trying again.")];
        }];
    }]];
    SGPresentDark(alert);
    [self presentViewController:alert animated:YES completion:nil];
}
@end

void SGEchoPresent(void) {
    SGDJLearningBegin(nil);
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[[SGEchoChat alloc] initWithStyle:UITableViewStyleInsetGrouped]];
    SGPresentDark(nav);
    [SGTopController() presentViewController:nav animated:YES completion:nil];
}
