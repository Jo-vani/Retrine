#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "AppIcon.h"

static id ofClass(id value, Class kind) {
    return [value isKindOfClass:kind] ? value : nil;
}

static NSDictionary *alternateIcons(void) {
    NSDictionary *icons = ofClass([NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleIcons"], NSDictionary.class);
    return ofClass(icons[@"CFBundleAlternateIcons"], NSDictionary.class);
}

// icon_pack.py keeps both iOS IDs registered for merged artwork. Only follow a
// shared file when it names another alternate with exactly the same declaration.
static NSString *galleryName(NSDictionary *icons, NSString *name) {
    if (!name) return nil;
    NSDictionary *entry = ofClass(icons[name], NSDictionary.class);
    NSArray *files = ofClass(entry[@"CFBundleIconFiles"], NSArray.class);
    NSString *file = files.count == 1 ? ofClass(files.firstObject, NSString.class) : nil;
    return file && [entry isEqual:icons[file]] ? file : name;
}

// An alternate's identifier is persisted by iOS. The original artwork keeps
// its identifiers and joins the matching collections in newer builds.
static NSString *collectionKey(NSString *name) {
    if (!name.length) return @"Other";
    if ([name hasPrefix:@"SGIcon_"]) {
        NSArray *parts = [name componentsSeparatedByString:@"_"];
        if (parts.count >= 3) return parts[1];
    }
    if ([name hasPrefix:@"Custom_"]) return @"Custom";
    if ([name hasPrefix:@"Disco_"] || [name isEqual:@"20th_Anniversary"]) return @"Anniversary";
    if ([name isEqual:@"Retrine"] || [name hasPrefix:@"Retrine_"]) return @"Retrine";
    if ([name hasPrefix:@"Asta_Liebe_"] || [name hasPrefix:@"Eevee_"] || [name hasPrefix:@"Superman"] ||
        [@[@"Eevify", @"Hello_Kittify", @"Miku_Spotify", @"Smallville_Spotify",
           @"Spotify_Cat", @"Spotify_Frieren", @"Spotify_Miku"] containsObject:name]) return @"Characters";
    if ([@[@"Goldify", @"Greenify", @"Pinkly", @"Spotify_Dark_Blue", @"Spotify_Deep_Green",
           @"Spotify_Pink", @"Spotify_Purple_Neon"] containsObject:name]) return @"Colours";
    if ([name hasPrefix:@"Evil_Spotify"]) return @"Remixes";
    if ([@[@"Spotify_Monochrome", @"Spotify_Midnight", @"Spotify_Inverted", @"Spotify_Liquid_Glass"] containsObject:name]) return @"Retrine";
    if ([@[@"Neon", @"Chrome", @"Holo", @"Glass"] containsObject:name]) return @"Finishes";
    if ([@[@"Mono_Light", @"Mono_Dark", @"Inverted"] containsObject:name]) return @"Minimal";
    if ([@[@"Ocean", @"Sunset", @"Midnight"] containsObject:name]) return @"Daylight";
    if ([name hasPrefix:@"Spotify_"]) return @"Spotify";
    return @"Other";
}

NSArray<NSString *> *SGAppIconNames(void) {
    NSDictionary *icons = alternateIcons();
    NSMutableArray *names = [NSMutableArray array];
    for (NSString *name in icons) {
        if ([name isEqual:galleryName(icons, name)]) [names addObject:name];
    }
    return [names sortedArrayUsingSelector:@selector(localizedStandardCompare:)];
}

NSMutableSet<NSString *> *SGAppIconHiddenNames(void) {
    NSDictionary *icons = alternateIcons();
    NSMutableSet *hidden = [NSMutableSet set];
    for (NSString *name in [NSUserDefaults.standardUserDefaults stringArrayForKey:SGKeyHiddenAppIcons]) {
        [hidden addObject:galleryName(icons, name)];
    }
    return hidden;
}

NSArray<NSArray<NSString *> *> *SGAppIconCollections(NSArray<NSString *> *names) {
    NSMutableDictionary<NSString *, NSMutableArray<NSString *> *> *groups = [NSMutableDictionary dictionary];
    for (NSString *name in names) {
        NSString *key = collectionKey(name);
        if (!groups[key]) groups[key] = [NSMutableArray array];
        [groups[key] addObject:name];
    }
    NSMutableArray *result = [NSMutableArray array];
    NSArray *order = @[@"Retrine", @"Custom", @"Spotify", @"Anniversary", @"Apple", @"Colours",
                       @"Minimal", @"Finishes", @"Daylight", @"Art", @"Characters", @"Records", @"Remixes", @"Other"];
    // A custom build may introduce a collection not yet in the preferred order.
    NSMutableOrderedSet *keys = [NSMutableOrderedSet orderedSetWithArray:order];
    [keys addObjectsFromArray:[groups.allKeys sortedArrayUsingSelector:@selector(compare:)]];
    for (NSString *key in keys) {
        NSMutableArray *group = groups[key];
        if (!group) continue;
        [group sortUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
            return [SGAppIconLabel(a) localizedStandardCompare:SGAppIconLabel(b)];
        }];
        [result addObject:group];
    }
    return result;
}

NSString *SGAppIconCollectionTitle(NSArray<NSString *> *collection) {
    NSString *key = collectionKey(collection.firstObject);
    if ([key isEqual:@"Apple"]) return @"Apple Music";
    if ([key isEqual:@"Custom"]) return SGL(@"settings.appicon.group.custom", @"Custom");
    if ([key isEqual:@"Anniversary"]) return SGL(@"settings.appicon.group.anniversary", @"20th Anniversary");
    if ([key isEqual:@"Colours"]) return SGL(@"settings.appicon.group.colours", @"Colours");
    if ([key isEqual:@"Minimal"]) return SGL(@"settings.appicon.group.minimal", @"Minimal");
    if ([key isEqual:@"Finishes"]) return SGL(@"settings.appicon.group.finishes", @"Glass & metal");
    if ([key isEqual:@"Daylight"]) return SGL(@"settings.appicon.group.daylight", @"Day & night");
    if ([key isEqual:@"Art"]) return SGL(@"settings.appicon.group.art", @"Illustrations");
    if ([key isEqual:@"Characters"]) return SGL(@"settings.appicon.group.characters", @"Characters");
    if ([key isEqual:@"Records"]) return SGL(@"settings.appicon.group.records", @"Records");
    if ([key isEqual:@"Remixes"]) return SGL(@"settings.appicon.group.remixes", @"Remixes");
    if ([key isEqual:@"Other"]) return SGL(@"settings.appicon.group.other", @"Other");
    return key;
}

NSString *SGAppIconLabel(NSString *name) {
    if ([name hasPrefix:@"SGIcon_"]) {
        NSUInteger start = @"SGIcon_".length;
        NSRange separator = [name rangeOfString:@"_" options:0 range:NSMakeRange(start, name.length - start)];
        if (separator.location != NSNotFound) name = [name substringFromIndex:NSMaxRange(separator)];
    } else if ([name isEqual:@"Chrome"]) return @"Silver Chrome";
    else if ([name isEqual:@"Hello_Kittify"]) return @"Hello Kittify Glass";
    else if ([name isEqual:@"20th_Anniversary"]) return @"Original";
    else if ([name hasPrefix:@"Spotify_"] && [collectionKey(name) isEqual:@"Retrine"]) name = [name substringFromIndex:@"Spotify_".length];
    if ([name hasPrefix:@"Custom_"]) name = [name substringFromIndex:@"Custom_".length];
    return name ? [name stringByReplacingOccurrencesOfString:@"_" withString:@" "] : SGL(@"settings.appicon.choice.default", @"Default");
}

// The image an icon is drawn from, the last of its CFBundleIconFiles: scripts/pipeline.sh puts an alternate's
// <name>@2x.png and @3x.png at the bundle's root under its own name, and the primary icon's names are Spotify's.
static UIImage *iconImage(NSString *icon) {
    NSDictionary *icons = ofClass([NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleIcons"], NSDictionary.class);
    NSDictionary *entry = ofClass(icon ? alternateIcons()[icon] : icons[@"CFBundlePrimaryIcon"], NSDictionary.class);
    NSArray *files = ofClass(entry[@"CFBundleIconFiles"], NSArray.class);
    NSString *file = ofClass(files.lastObject, NSString.class) ?: icon;
    return file ? [UIImage imageNamed:file] : nil;
}

// The gallery redraws its tiles often, so a picture once found is kept. Main thread only, as UIKit's images are.
UIImage *SGAppIconImage(NSString *name) {
    static NSCache *cache;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [NSCache new]; });
    NSString *key = name ?: @"";
    UIImage *image = [cache objectForKey:key];
    if (image) return image;
    image = iconImage(name);
    if (!image && !name) image = [UIImage imageNamed:@"AppIcon"];
    if (image) [cache setObject:image forKey:key];
    return image;
}

static const CGFloat kThumb = 60;

// The icon at 60pt in the home screen's rounded square, edged with a hairline so a dark icon still shows on the
// card; a gray square where the image is not found.
static UIImage *thumbnail(NSString *icon) {
    UIImage *art = SGAppIconImage(icon);
    CGRect box = CGRectMake(0, 0, kThumb, kThumb);
    UIImage *drawn = [[[UIGraphicsImageRenderer alloc] initWithSize:box.size] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        // UIBezierPath's rounded rectangle has the continuous corner of the home screen's icons.
        UIBezierPath *shape = [UIBezierPath bezierPathWithRoundedRect:box cornerRadius:kThumb * 0.225];
        [shape addClip];
        if (art) [art drawInRect:box];
        else {
            [[UIColor colorWithWhite:0.23 alpha:1] setFill];
            [shape fill];
        }
        [[UIColor colorWithWhite:1 alpha:0.18] setStroke];
        shape.lineWidth = 2 / UIScreen.mainScreen.scale;   // half of it inside the clip
        [shape stroke];
    }];
    return [drawn imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

NSString *SGAppIconCurrent(void) {
    return galleryName(alternateIcons(), UIApplication.sharedApplication.alternateIconName);
}

static BOOL isCurrent(NSString *icon) {
    NSString *current = SGAppIconCurrent();
    return current == icon || [current isEqualToString:icon];
}

void SGAppIconSet(NSString *icon, void (^done)(BOOL ok)) {
    [UIApplication.sharedApplication setAlternateIconName:icon completionHandler:^(NSError *error) {
        // The handler can run off the main thread.
        dispatch_async(dispatch_get_main_queue(), ^{
            if (done) done(error == nil);
            if (!error) return;   // iOS says so itself when it worked
            SGLog(@"app icon: %@ not set: %@", SGAppIconLabel(icon), SGErrorCode(error));
            // A re-signed install, or a call while the app is not frontmost, can be refused; without
            // a word the row looks broken.
            SGPresentInformation(SGTopController(), SGL(@"settings.appicon.error.alert.title", @"The icon did not change"), error.localizedDescription);
        });
    }];
}

// Default and then each icon, as a picture beside its name, a checkmark against the one on the home screen. A
// pick stays on the page, and the checkmark moves once iOS has taken it.
@interface SGAppIconPage : SGPage <UISearchBarDelegate>
- (instancetype)initWithNames:(NSArray<NSString *> *)names;
@property (nonatomic) BOOL focusSearch;
@end

@implementation SGAppIconPage {
    NSArray<NSArray<NSString *> *> *_groups, *_allGroups;
    BOOL _showsDefault;
    UISearchBar *_search;
    NSCache<NSString *, UIImage *> *_thumbnails;
    UILabel *_empty;
}

- (instancetype)initWithNames:(NSArray<NSString *> *)names {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = SGL(@"settings.appicon.title", @"App icon");
    // Default is always available, including when every alternate is hidden.
    _allGroups = _groups = names.count ? SGAppIconCollections(names) : @[@[]];
    _showsDefault = YES;
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    _thumbnails = [NSCache new];
    _thumbnails.countLimit = 24;
    _search = [[UISearchBar alloc] initWithFrame:CGRectMake(0, 0, self.tableView.bounds.size.width, 56)];
    _search.delegate = self;
    _search.searchBarStyle = UISearchBarStyleMinimal;
    _search.placeholder = SGL(@"settings.appicon.find", @"Search icons");
    _search.autocorrectionType = UITextAutocorrectionTypeNo;
    _search.autocapitalizationType = UITextAutocapitalizationTypeNone;
    _search.tintColor = SGAccentMark();
    self.tableView.tableHeaderView = _search;
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    _empty = [UILabel new];
    _empty.text = SGL(@"settings.appicon.no_results", @"No matching icons");
    _empty.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    _empty.adjustsFontForContentSizeCategory = YES;
    _empty.textColor = UIColor.secondaryLabelColor;
    _empty.textAlignment = NSTextAlignmentCenter;
    _empty.numberOfLines = 0;
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (self.focusSearch) {
        self.focusSearch = NO;
        [_search becomeFirstResponder];
    }
}

static BOOL matchesIcon(NSString *label, NSString *collection, NSArray<NSString *> *terms) {
    NSString *text = [NSString stringWithFormat:@"%@ %@", label, collection];
    for (NSString *term in terms)
        if (term.length && ![text localizedStandardContainsString:term]) return NO;
    return YES;
}

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)text {
    // Keep collection order. Match words in any order without decoding any new artwork.
    NSString *query = [[text stringByReplacingOccurrencesOfString:@"_" withString:@" "]
        stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!query.length) {
        _groups = _allGroups;
        _showsDefault = YES;
    } else {
        NSArray *terms = [query componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        _showsDefault = matchesIcon(SGAppIconLabel(nil), @"Retrine", terms);
        NSMutableArray *filtered = [NSMutableArray array];
        for (NSArray *group in _allGroups) {
            NSString *title = group.count ? SGAppIconCollectionTitle(group) : @"";
            NSMutableArray *hits = [NSMutableArray array];
            for (NSString *name in group) {
                if (matchesIcon(SGAppIconLabel(name), title, terms)) [hits addObject:name];
            }
            if (hits.count || (_showsDefault && group == _allGroups.firstObject)) [filtered addObject:hits];
        }
        _groups = filtered;
    }
    if (!_groups.count) {
        CGFloat width = self.tableView.bounds.size.width;
        _empty.frame = CGRectMake(0, 0, width, 48 + [_empty sizeThatFits:CGSizeMake(MAX(1, width - 40), CGFLOAT_MAX)].height);
        self.tableView.tableFooterView = _empty;
    } else self.tableView.tableFooterView = nil;
    [self.tableView reloadData];
    self.tableView.contentOffset = CGPointMake(0, -self.tableView.adjustedContentInset.top);
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    SGInsetForBars(self.tableView);
}

- (NSString *)iconAt:(NSIndexPath *)path {
    BOOL hasDefault = _showsDefault && path.section == 0;
    if (hasDefault && !path.row) return nil;
    return _groups[path.section][path.row - hasDefault];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)table {
    return (NSInteger)_groups.count;
}

- (NSString *)tableView:(UITableView *)table titleForHeaderInSection:(NSInteger)section {
    NSArray *group = section == 0 && _showsDefault ? _allGroups.firstObject : _groups[section];
    return group.count ? SGAppIconCollectionTitle(group) : nil;
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)_groups[section].count + (_showsDefault && section == 0);
}

- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section {
    return CGFLOAT_MIN;
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    NSString *icon = [self iconAt:path];
    UITableViewCell *cell = SGDequeueCell(table, @"icon");
    SGFillCell(cell, SGAppIconLabel(icon), nil, nil, nil);
    UIListContentConfiguration *content = (UIListContentConfiguration *)cell.contentConfiguration;
    // Reuse the rendered 60 pt rounded thumbnails as the results narrow.
    NSString *key = icon ?: @"";
    UIImage *image = [_thumbnails objectForKey:key];
    if (!image) {
        image = thumbnail(icon);
        if (image) [_thumbnails setObject:image forKey:key];
    }
    content.image = image;
    content.imageProperties.maximumSize = CGSizeMake(kThumb, kThumb);
    content.imageProperties.reservedLayoutSize = CGSizeMake(kThumb, kThumb);
    content.imageToTextPadding = 14;
    content.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(10, 16, 10, 16);
    cell.contentConfiguration = content;
    cell.separatorInset = UIEdgeInsetsMake(0, 16 + kThumb + 14, 0, 0);
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    BOOL current = isCurrent(icon);
    // SGChoicePage's checkmark.
    UIImageView *tick = current ? SGSymbolView(@"checkmark", 13, UIImageSymbolWeightSemibold, 16) : nil;
    tick.tintColor = SGAccentMark();
    cell.accessoryView = tick;
    cell.accessibilityTraits = UIAccessibilityTraitButton | (current ? UIAccessibilityTraitSelected : 0);
    return cell;
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:YES];
    [_search resignFirstResponder];
    NSString *icon = [self iconAt:path];
    if (isCurrent(icon)) return;
    __weak UITableView *weakTable = table;
    SGAppIconSet(icon, ^(BOOL ok) { if (ok) [weakTable reloadData]; });
}

@end

UIViewController *SGAppIconSearchPage(NSSet<NSString *> *hidden) {
    NSString *current = SGAppIconCurrent();
    NSMutableArray *names = [NSMutableArray array];
    for (NSString *name in SGAppIconNames()) {
        if (![hidden containsObject:name] || [name isEqual:current]) [names addObject:name];
    }
    SGAppIconPage *page = [[SGAppIconPage alloc] initWithNames:names];
    page.focusSearch = YES;
    return page;
}

// A page of the icons as pictures, the current one's name beside the chevron.
SGModRow *SGAppIconRow(void) {
    NSArray<NSString *> *names = SGAppIconNames();
    if (!names.count || !UIApplication.sharedApplication.supportsAlternateIcons) return nil;
    SGModRow *row = SGPageRow(SGL(@"settings.appicon.title", @"App icon"), ^UIViewController *{ return [[SGAppIconPage alloc] initWithNames:names]; });
    row.value = ^NSString *{ return SGAppIconLabel(SGAppIconCurrent()); };
    row.searchIdentifier = @"page.appicon";
    return SGWithSymbol(row, @"app.badge");
}
