#import "SGDJEleven.h"
#import "SGDJVoice.h"
#import "Core/SGCore.h"
#import "Core/SGTopController.h"
#import "Settings/SGPageStyle.h"
#import <AVFoundation/AVFoundation.h>

@interface SGDJVoices : UITableViewController
@end

@implementation SGDJVoices {
    NSArray<AVSpeechSynthesisVoice *> *_phone;
    NSArray<NSDictionary *> *_cloud;
    AVSpeechSynthesizer *_speech;
    AVAudioEngine *_engine;
    AVAudioPlayerNode *_player;
    NSUInteger _preview, _loading;
    BOOL _hasKey;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = SGL(@"settings.dj.retrine.choose_voice", @"Choose a voice");
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(close)];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemRefresh target:self action:@selector(loadCloud)];
    _speech = [AVSpeechSynthesizer new];
    _phone = [AVSpeechSynthesisVoice.speechVoices filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(AVSpeechSynthesisVoice *voice, NSDictionary *bindings) {
        return [SGDJBaseOf(voice.language) isEqual:SGDJBaseOf(SGLanguage())];
    }]];
    [self loadCloud];
}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)stop {
    _preview++;
    [_speech stopSpeakingAtBoundary:AVSpeechBoundaryImmediate];
    [_player stop];
    [_engine stop];
    _player = nil;
    _engine = nil;
}
- (void)viewWillDisappear:(BOOL)animated { [super viewWillDisappear:animated]; [self stop]; }
- (void)loadCloud {
    _hasKey = SGDJElevenHasKey();
    _cloud = nil;
    NSUInteger ticket = ++_loading;
    [self.tableView reloadData];
    if (!_hasKey) return;
    __weak typeof(self) weakSelf = self;
    SGDJElevenLoad(^(NSArray *voices) {
        SGDJVoices *page = weakSelf;
        if (!page || ticket != page->_loading) return;
        page->_cloud = voices;
        [page.tableView reloadData];
        if (!voices.count && page.view.window) SGPresentInformation(page, page.title,
            SGL(@"settings.dj.retrine.voice_error", @"Check your ElevenLabs key and its voice, subscription and speech permissions."));
    });
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 3; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? (_hasKey ? 2 : 1) : section == 1 ? _cloud.count : 1 + _phone.count;
}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section == 0 ? nil : section == 1 ? SGL(@"settings.dj.retrine.eleven", @"ElevenLabs") : SGL(@"settings.dj.retrine.phone", @"iPhone");
}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    return section == 0 ? SGL(@"settings.dj.retrine.voice_privacy", @"ElevenLabs receives introductions and previews and may charge credits. Greetings stay on iPhone. If the limit is reached or a request fails, your iPhone speaks instead.") : nil;
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    cell.detailTextLabel.numberOfLines = 0;
    if (!path.section) {
        cell.textLabel.text = path.row ? SGL(@"settings.dj.retrine.daily", @"Daily limit") : SGL(@"settings.dj.retrine.eleven_key", @"ElevenLabs API key");
        cell.detailTextLabel.text = path.row ? SGDJElevenCredits() : _hasKey ? SGL(@"common.on", @"On") : SGL(@"common.off", @"Off");
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    NSString *cloud = [prefs stringForKey:SGKeyVitrineDJElevenVoice], *phone = [prefs stringForKey:SGKeyVitrineDJPhoneVoice];
    BOOL selected;
    if (path.section == 1) {
        NSDictionary *voice = _cloud[path.row], *labels = voice[@"labels"];
        cell.textLabel.text = voice[@"name"];
        NSMutableArray *values = [NSMutableArray array];
        if ([labels isKindOfClass:NSDictionary.class]) for (NSString *key in @[@"accent", @"gender", @"age"])
            if ([labels[key] isKindOfClass:NSString.class]) [values addObject:labels[key]];
        cell.detailTextLabel.text = values.count ? [values componentsJoinedByString:@" • "] : SGL(@"settings.dj.retrine.eleven", @"ElevenLabs");
        selected = [voice[@"voice_id"] isEqual:cloud];
    } else {
        AVSpeechSynthesisVoice *voice = path.row ? _phone[path.row - 1] : nil;
        cell.textLabel.text = voice.name ?: SGL(@"settings.dj.retrine.automatic", @"Automatic");
        cell.detailTextLabel.text = [NSLocale.currentLocale localizedStringForLocaleIdentifier:voice.language ?: SGLanguage()];
        selected = !cloud && (voice ? [voice.identifier isEqual:phone] : !phone);
    }
    if (selected) { cell.imageView.image = [UIImage systemImageNamed:@"checkmark"]; cell.accessibilityTraits |= UIAccessibilityTraitSelected; }
    UIButton *preview = [UIButton buttonWithType:UIButtonTypeSystem];
    [preview setImage:[UIImage systemImageNamed:@"play.circle"] forState:UIControlStateNormal];
    preview.accessibilityLabel = SGL(@"settings.dj.retrine.preview", @"Preview voice");
    preview.frame = CGRectMake(0, 0, 44, 44);
    __weak typeof(self) weakSelf = self;
    [preview addAction:[UIAction actionWithHandler:^(UIAction *action) { [weakSelf preview:path]; }] forControlEvents:UIControlEventTouchUpInside];
    cell.accessoryView = preview;
    return cell;
}
- (void)preview:(NSIndexPath *)path {
    [self stop];
    NSString *sample = SGL(@"settings.dj.retrine.greeting", @"Your DJ here. What can I play for you?");
    if (path.section == 2) {
        AVSpeechUtterance *line = [AVSpeechUtterance speechUtteranceWithString:sample];
        line.voice = path.row ? _phone[path.row - 1] : [AVSpeechSynthesisVoice voiceWithLanguage:SGLanguage()];
        [_speech speakUtterance:line];
        return;
    }
    NSUInteger number = _preview;
    __weak typeof(self) weakSelf = self;
    SGDJElevenSpeak(sample, _cloud[path.row][@"voice_id"], ^(SGDJClip *clip) {
        SGDJVoices *page = weakSelf;
        if (!page || number != page->_preview) return;
        [page.tableView reloadData];
        if (!clip || ![page play:clip]) SGPresentInformation(page, page.title, SGL(@"settings.dj.retrine.no_preview", @"Preview unavailable. Check your credits, daily limit and connection."));
    });
}
- (BOOL)play:(SGDJClip *)clip {
    AVAudioFormat *format = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:clip.rate channels:1];
    AVAudioPCMBuffer *buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:format frameCapacity:(AVAudioFrameCount)(clip.samples.length / sizeof(float))];
    buffer.frameLength = buffer.frameCapacity;
    memcpy(buffer.floatChannelData[0], clip.samples.bytes, clip.samples.length);
    _engine = [AVAudioEngine new];
    _player = [AVAudioPlayerNode new];
    [_engine attachNode:_player];
    [_engine connect:_player to:_engine.mainMixerNode format:format];
    if (![_engine startAndReturnError:nil]) return NO;
    NSUInteger ticket = _preview;
    __weak typeof(self) weakSelf = self;
    [_player scheduleBuffer:buffer completionCallbackType:AVAudioPlayerNodeCompletionDataPlayedBack completionHandler:^(AVAudioPlayerNodeCompletionCallbackType type) {
        dispatch_async(dispatch_get_main_queue(), ^{
            SGDJVoices *page = weakSelf;
            if (page && ticket == page->_preview) [page stop];
        });
    }];
    [_player play];
    return YES;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path {
    [tableView deselectRowAtIndexPath:path animated:YES];
    [self stop];
    if (!path.section) { [self configure:path.row != 0]; return; }
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    [prefs setObject:path.section == 1 ? _cloud[path.row][@"voice_id"] : nil forKey:SGKeyVitrineDJElevenVoice];
    if (path.section == 2) [prefs setObject:path.row ? _phone[path.row - 1].identifier : nil forKey:SGKeyVitrineDJPhoneVoice];
    [tableView reloadData];
}
- (void)configure:(BOOL)budget {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:budget ? SGL(@"settings.dj.retrine.daily", @"Daily limit") : SGL(@"settings.dj.retrine.eleven_key", @"ElevenLabs API key")
        message:budget ? SGL(@"settings.dj.retrine.allowance", @"Enter credits per day or leave blank to divide the remaining credits evenly until renewal.") : nil preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.secureTextEntry = !budget;
        if (budget) {
            field.keyboardType = UIKeyboardTypeNumberPad;
            field.text = [[NSUserDefaults.standardUserDefaults objectForKey:SGKeyVitrineDJDailyLimit] stringValue];
        }
    }];
    __weak UIAlertController *shown = alert;
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
    void (^update)(BOOL) = ^(BOOL ok) {
        if (ok) [self loadCloud];
        else SGPresentInformation(self, self.title, SGL(@"settings.dj.retrine.voice_settings_error", @"Could not save the voice settings."));
    };
    if (!budget && _hasKey) [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.remove", @"Remove") style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) { update(SGDJElevenForget()); }]];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.save", @"Save") style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *text = [shown.textFields.firstObject.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (!budget) { update(SGDJElevenStore(text)); return; }
        if (text.length && (text.integerValue <= 0 || ![@(text.integerValue).stringValue isEqual:text])) { update(NO); return; }
        [NSUserDefaults.standardUserDefaults setObject:text.length ? @(text.integerValue) : nil forKey:SGKeyVitrineDJDailyLimit];
        [self.tableView reloadData];
    }]];
    SGPresentDark(alert);
    [self presentViewController:alert animated:YES completion:nil];
}
@end

void SGDJVoicePicker(void) {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[[SGDJVoices alloc] initWithStyle:UITableViewStyleInsetGrouped]];
    SGPresentDark(nav);
    [SGTopController() presentViewController:nav animated:YES completion:nil];
}
