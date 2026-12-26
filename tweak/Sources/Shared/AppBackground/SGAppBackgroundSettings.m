#import "SGAppBackgroundSettings.h"
#import "SGAppBackgroundPhoto.h"
#import "SGAppBackgroundStore.h"
#import "SGAppBackgroundView.h"
#import "Shared/Player/SGPlayingArtwork.h"
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import <PhotosUI/PhotosUI.h>

static NSString *title(void) {
    return SGL(@"settings.background.mode.title", @"Background");
}

static NSArray<NSString *> *choices(void) {
    return @[SGL(@"menu.default", @"Default"),
             SGL(@"settings.appbackground.solid", @"Solid Colour"),
             SGL(@"settings.appbackground.photo", @"Custom Photo"),
             SGL(@"settings.appbackground.artwork", @"Now Playing Artwork")];
}

@interface SGBackgroundPage : SGModPage <PHPickerViewControllerDelegate>
@property (nonatomic, strong) SGAppBackgroundView *preview;
@property (nonatomic) NSUInteger ticket;
@end

@implementation SGBackgroundPage
- (void)viewDidLoad {
    [super viewDidLoad];
    SGBackgroundLoadPhoto();
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.tableView.bounds.size.width, 132)];
    self.preview = [[SGAppBackgroundView alloc] initWithFrame:CGRectZero];
    self.preview.layer.cornerRadius = 16;
    self.preview.layer.borderWidth = 1;
    self.preview.layer.borderColor = [UIColor.systemGrayColor colorWithAlphaComponent:0.4].CGColor;
    [header addSubview:self.preview];
    self.tableView.tableHeaderView = header;
    for (NSString *name in @[SGAppBackgroundChanged, SGPageThemeDidChange, SGCurrentArtworkDidChange,
                              UIAccessibilityDarkerSystemColorsStatusDidChangeNotification]) {
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(changed:) name:name object:nil];
    }
    [self.preview refresh:SGPageColors];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGRect frame = CGRectInset(self.tableView.tableHeaderView.bounds, 20, 8);
    self.preview.frame = CGRectIsNull(frame) ? CGRectZero : frame;
}

- (void)changed:(NSNotification *)note {
    [self.preview refresh:SGPageColors];
    if ([note.name isEqual:SGAppBackgroundChanged]) {
        [self refreshVisibility];
        [self.tableView reloadData];
    }
}

- (void)failed {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:
        SGL(@"settings.appbackground.failed", @"Couldn’t update the background photo")
        message:nil preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"common.ok", @"OK") style:UIAlertActionStyleDefault handler:nil]];
    SGPresentDark(alert);
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)choose {
    self.ticket = SGBackgroundCancelImport();
    PHPickerConfiguration *config = [PHPickerConfiguration new];
    config.filter = PHPickerFilter.imagesFilter;
    config.selectionLimit = 1;
    PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:config];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    NSItemProvider *provider = results.firstObject.itemProvider;
    NSUInteger ticket = self.ticket;
    __weak typeof(self) page = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        if (provider) SGBackgroundImportPhoto(ticket, provider, ^(BOOL success) {
            if (!success && page.viewIfLoaded.window) [page failed];
        });
    }];
}

- (instancetype)init {
    self = [super initWithTitle:title() intro:nil sections:@[] footer:nil];
    if (!self) return nil;
    __weak typeof(self) page = self;
    NSMutableArray *modes = [NSMutableArray array];
    [choices() enumerateObjectsUsingBlock:^(NSString *name, NSUInteger index, BOOL *stop) {
        SGModRow *row = SGActionRow(name, nil, ^{
            if (index == SGBackgroundPhoto && !SGBackgroundPhotoImage()) [page choose];
            else SGBackgroundSelect(index);
        });
        row.checked = ^BOOL{ return SGBackgroundSelection() == index; };
        [modes addObject:row];
    }];
    NSString *colorTitle = SGL(@"settings.background.color.title", @"Background color");
    SGModRow *color = SGStatActionRow(colorTitle, nil, ^NSString *{
        return [NSString stringWithFormat:@"#%06lX", (unsigned long)SGBackgroundRGB()];
    }, ^{
        SGPickColor(colorTitle, SGBackgroundRGB(), ^(NSInteger rgb) {
            SGSetInt(SGKeyAppBackgroundRGB, rgb);
            SGBackgroundReload();
        });
    });
    color.swatch = ^UIColor *{ return SGColorRGB(SGBackgroundRGB()); };
    color.visible = ^BOOL{ return SGBackgroundEffectiveMode() == SGBackgroundSolid; };
    SGModRow *choose = SGActionRow(SGL(@"settings.player.photo.choose", @"Choose Photo"), nil, ^{ [page choose]; });
    choose.visible = ^BOOL{ return !SGBackgroundPhotoImage(); };
    SGModRow *replace = SGActionRow(SGL(@"settings.appbackground.replace", @"Replace Photo"), nil, ^{ [page choose]; });
    SGModRow *remove = SGActionRow(SGL(@"settings.appbackground.remove", @"Remove Photo"), nil, ^{
        if (!SGBackgroundRemovePhoto()) [page failed];
    });
    remove.color = UIColor.systemRedColor;
    replace.visible = remove.visible = ^BOOL{ return SGBackgroundPhotoImage() != nil; };
    [self updateIntro:nil sections:@[SGSection(nil, modes),
        SGNotedSection(nil, @[color, choose, replace, remove],
            SGL(@"settings.appbackground.note", @"Changes apply immediately to browsing pages. Colours and photos adjust for readability. Full-screen Now Playing keeps its own background settings."))]];
    return self;
}
@end

SGModRow *SGAppBackgroundRow(void) {
    SGModRow *row = SGPageRow(title(), ^UIViewController *{ return [SGBackgroundPage new]; });
    row.value = ^NSString *{ return choices()[SGBackgroundSelection()]; };
    return SGSearchIdentified(SGSearchKeywords(SGWithSymbol(row, @"photo.on.rectangle"),
        SGL(@"settings.appbackground.keywords", @"wallpaper background photo artwork solid colour color")),
        @"appearance.background");
}
