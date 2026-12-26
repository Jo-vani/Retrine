#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "AutoMix.h"
#import "SGAutoMixPairs.h"
#import "SGAutoMixStructure.h"

UIImage *SGAutoMixMark(void) {
    return [UIImage systemImageNamed:@"arrow.triangle.merge"];
}

BOOL SGAutoMixEditorAvailable(void) {
    SGAutoMixPlan plan;
    return SGAutoMixPlanCurrent(SGPlayerState(), NULL, &plan);
}

static NSString *timeText(double seconds) {
    long tenths = lround(seconds * 10);
    return [NSString stringWithFormat:SGL(@"settings.automix.time", @"%ld:%02ld.%ld"), tenths / 600, tenths / 10 % 60, tenths % 10];
}

NSString *SGAutoMixEditorSubtitle(void) {
    SPTPlayerState *state = SGPlayerState();
    SGAutoMixPair pair;
    if (!SGAutoMixPairStored(SGAutoMixPairKey(state), &pair)) return SGPlayerUpNextIn(state).trackTitle;
    return [NSString stringWithFormat:SGL(@"settings.automix.pair", @"%@ → %@"), timeText(pair.exit), timeText(pair.entry)];
}

static void unavailable(void) {
    SGPresentInformation(SGTopController(), SGL(@"menu.automix_transition", @"AutoMix transition"),
        SGL(@"settings.automix.edit_note", @"Choose On-device and queue two songs at 1× to edit their transition."));
}

void SGAutoMixShowEditor(void) {
    SPTPlayerState *state = SGPlayerState();
    NSString *key = SGAutoMixPairKey(state);
    SGAutoMixPlan plan;
    if (!SGAutoMixPlanCurrent(state, NULL, &plan)) { unavailable(); return; }
    __block SGAutoMixPair draft = plan.pair;
    SGAutoMixSongMap *old = SGAutoMixMap(SGURIString(state.track.URI));
    SGAutoMixSongMap *fresh = SGAutoMixMap(SGURIString(SGPlayerUpNextIn(state).URI));
    double latestExit = state.duration - plan.seconds, latestEntry = SGAutoMixNextDuration(state) - plan.seconds;
    SGModRow *exit = SGSliderRow(SGL(@"settings.automix.exit", @"Start fading out"), nil,
        plan.seconds, latestExit, .1, ^double { return draft.exit; },
        ^(double value) { draft.exit = old ? [old snap:value minimum:plan.seconds maximum:latestExit] : value; },
        ^NSString *(double value) { return timeText(value); });
    SGModRow *entry = SGSliderRow(SGL(@"settings.automix.entry", @"Start next song"), nil,
        0, latestEntry, .1, ^double { return draft.entry; },
        ^(double value) { draft.entry = fresh ? [fresh snap:value minimum:0 maximum:latestEntry] : value; },
        ^NSString *(double value) { return timeText(value); });
    SGModRow *play = SGActionRow(SGL(@"settings.automix.play", @"Play transition"), nil, ^{
        if (!SGAutoMixPlayTransition(key, draft)) unavailable();
    });
    __block __weak UIViewController *sheet;
    SGModRow *save = SGActionRow(SGL(@"common.save", @"Save"), nil, ^{
        SGAutoMixPairSave(key, &draft);
        [sheet dismissViewControllerAnimated:YES completion:nil];
    });
    SGModRow *reset = SGActionRow(SGL(@"common.reset", @"Reset"), nil, ^{
        SGAutoMixPairSave(key, NULL);
        [sheet dismissViewControllerAnimated:YES completion:nil];
    });
    SGModPage *page = [[SGModPage alloc] initWithTitle:SGL(@"menu.automix_transition", @"AutoMix transition") intro:nil sections:@[
        SGSection(state.track.trackTitle, @[exit]), SGSection(SGPlayerUpNextIn(state).trackTitle, @[entry]),
        SGNotedSection(nil, @[play, save, reset], SGL(@"settings.automix.saved_pair", @"Saved transitions apply whenever these songs play in this order."))
    ] footer:nil];
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:page];
    sheet = navigation;
    page.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
        primaryAction:[UIAction actionWithTitle:SGL(@"common.cancel", @"Cancel") image:nil identifier:nil handler:^(UIAction *action) {
            [sheet dismissViewControllerAnimated:YES completion:nil];
        }] menu:nil];
    SGPresentAfterMenu(navigation);
}
