// Portions adapted from SpyGdev/Clover, commit c259ed9d9b3ccd7a41011f5e074bc5ec5693838c (GPL-3.0).
#import "SGShaderPort.h"
#import "SGPortPerformance.h"
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"

UIImage *SGCloverTile(void) {
    static UIImage *tile;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        CGRect box = CGRectMake(0, 0, 29, 29);
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:box.size];
        tile = [[renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
            [[UIColor colorWithRed:.045 green:.075 blue:.065 alpha:1] setFill];
            [[UIBezierPath bezierPathWithRoundedRect:box cornerRadius:7] fill];
            CGContextRef c = ctx.CGContext;
            CGContextTranslateCTM(c, 14.5, 14.5);
            CGContextRotateCTM(c, -M_PI / 12);
            UIBezierPath *leaf = [UIBezierPath bezierPath];
            [leaf moveToPoint:CGPointMake(0, -.55)];
            [leaf addCurveToPoint:CGPointMake(0, -9.5) controlPoint1:CGPointMake(-10, -7)
                     controlPoint2:CGPointMake(-3.2, -14)];
            [leaf addCurveToPoint:CGPointMake(0, -.55) controlPoint1:CGPointMake(3.2, -14)
                     controlPoint2:CGPointMake(10, -7)];
            [leaf closePath];
            for (int i = 0; i < 4; i++) {
                [[UIColor colorWithRed:.18 green:i % 2 ? .78 : .95 blue:.48 alpha:1] setFill];
                [leaf fill];
                CGContextRotateCTM(c, M_PI_2);
            }
        }] imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
    });
    return tile;
}

static NSString *spotTitle(SGShaderPortSpot spot) {
    switch (spot) {
        case SGShaderPortSpotPlayer: return SGL(@"clover.settings.player", @"Player shader");
        case SGShaderPortSpotTabBar: return SGL(@"settings.tabbar.shader.title", @"Tab bar shader");
        case SGShaderPortSpotLyrics: return SGL(@"clover.settings.lyrics", @"Lyrics shader");
        case SGShaderPortSpotLockScreen: return SGL(@"clover.settings.lock", @"Lock Screen shader");
    }
}

static NSString *spotSubtitle(SGShaderPortSpot spot) {
    switch (spot) {
        case SGShaderPortSpotPlayer: return SGL(@"clover.settings.player_note", @"Draws over the player background");
        case SGShaderPortSpotTabBar: return SGL(@"settings.tabbar.shader.subtitle", @"Choose an effect behind, inside or above the glass, even when the fade is off.");
        case SGShaderPortSpotLyrics: return SGL(@"clover.settings.lyrics_note", @"Styles lyrics or their background in the player, full screen and landscape");
        case SGShaderPortSpotLockScreen: return SGL(@"clover.settings.lock_note", @"Replaces Lock Screen artwork and lyrics until turned off");
    }
    return nil;
}

static void setParameter(SGShaderPortSpot spot, SGPortShaderParam *p, float value) {
    p.value = value;
    for (SGPortShaderParam *live in SGShaderPortPick(spot).params)
        if ([live.preference isEqual:p.preference]) live.value = value;
}

@interface SGPortParameterPage : SGModPage
@end
@implementation SGPortParameterPage
- (void)sceneChanged:(NSNotification *)note { [self tick]; }
@end

static void fillParameters(SGShaderPortSpot spot, SGModPage *page) {
    SGPortShader *shader = SGShaderPortPick(spot);
    NSMutableArray *rows = [NSMutableArray array];
    for (SGPortShaderParam *p in shader.params) {
        void (^change)(double) = ^(double value) {
            if (p.value == (float)value) return;
            setParameter(spot, p, value);
            [NSUserDefaults.standardUserDefaults setDouble:value forKey:p.preference];
            [NSNotificationCenter.defaultCenter postNotificationName:SGShaderPortDidChangeNotification object:@(spot)];
        };
        SGModRow *row = nil;
        if (p.color) {
            row = SGStatActionRow(p.label, nil, ^{ return [NSString stringWithFormat:@"#%06X",(unsigned)p.value]; }, ^{
                SGPickColor(p.label,p.value,^(NSInteger rgb) { change(rgb); });
            });
            row.swatch = ^{ return SGColorRGB(p.value); };
        } else if (p.toggle || p.options.count) {
            NSArray *choices = p.toggle ? @[SGL(@"common.off", @"Off"), SGL(@"common.on", @"On")] : p.options;
            row = SGMenuRow(p.label,choices,^{
                return choices[MIN((NSUInteger)MAX(0,p.value),choices.count-1)];
            },^(NSInteger index) { change(index); });
        } else if (p.maximum > p.minimum && p.step > 0) {
            row = SGSliderRow(p.label,nil,p.minimum,p.maximum,p.step,^{ return (double)p.value; },change,
                ^(double value) { return [NSString stringWithFormat:@"%.4g",value]; });
        }
        if (row) [rows addObject:row];
    }
    if (rows.count) {
        [rows addObject:SGActionRow(SGL(@"clover.settings.reset", @"Reset to defaults"),nil,^{
            for (SGPortShaderParam *p in shader.params) {
                [NSUserDefaults.standardUserDefaults removeObjectForKey:p.preference];
                setParameter(spot, p, p.initial);
            }
            [NSNotificationCenter.defaultCenter postNotificationName:SGShaderPortDidChangeNotification object:@(spot)];
        })];
    }
    if (shader.usesSceneVideo) {
        [rows addObject:SGActionRow(SGL(@"settings.clover.video", @"Choose scene video"),
            SGL(@"settings.clover.video_hint", @"Loop a silent clip from Files, up to 30 seconds. It stays on this device."),
            ^{ SGPortChooseSceneVideo(shader); })];
        SGModRow *remove = SGActionRow(SGL(@"settings.clover.video_remove", @"Remove scene video"), nil, ^{
            SGPortRemoveSceneVideo(shader);
        });
        remove.visible = ^BOOL { return SGPortSceneVideoURL(shader) != nil; };
        [rows addObject:remove];
        [NSNotificationCenter.defaultCenter addObserver:page selector:@selector(sceneChanged:) name:SGPortSceneVideoChanged object:shader];
    }
    page.title = shader.name ?: spotTitle(spot);
    NSString *intro = rows.count ? nil : SGL(@"clover.settings.no_params", @"Select a shader with adjustable parameters first.");
    NSArray *sections = rows.count ? @[SGSection(nil,rows)] : @[];
    [page updateIntro:intro sections:sections];
}

static UIViewController *parameters(SGShaderPortSpot spot) {
    SGModPage *page = [[SGPortParameterPage alloc] initWithTitle:spotTitle(spot) intro:nil sections:@[] footer:nil];
    __weak SGModPage *pending = page;
    SGShaderPortWhenReady(^{
        SGModPage *current = pending;
        if (current) fillParameters(spot, current);
    });
    return page;
}

// The spot's picker: Off, then the imported shaders of that kind with a checkmark against the one
// in use. A file the store marked broken shows grayed out with the reason, whatever its kind, so
// an import that did not take says why without leaving the app.
static void fillPicker(SGShaderPortSpot spot, SGModPage *page, SGModSection *choices) {
    // SGModPage's readValues updates value labels, not checked accessories.
    __weak SGModPage *picker = page;
    void (^select)(SGPortShader *) = ^(SGPortShader *shader) {
        SGShaderPortSetPick(spot, shader.identifier);
        [UIView performWithoutAnimation:^{ [picker.tableView reloadData]; }];
    };
    NSMutableArray<SGModRow *> *rows = [NSMutableArray array];
    SGModRow *off = SGActionRow(SGL(@"common.off", @"Off"), nil, ^{
        select(nil);
    });
    off.checked = ^{
        return [SGShaderPortPickIdentifier(spot) isEqualToString:@"off"];
    };
    [rows addObject:off];
    for (SGPortShader *shader in SGShaderPortLibrary()) {
        BOOL broken = shader.problem.length > 0;
        if (shader.spot != spot) continue;
        SGModRow *row = SGActionRow(shader.name, broken ? shader.problem : shader.lockStyle ? SGL(@"clover.settings.card", @"Synced Lock Screen card") : nil, ^{
            if (broken) return;
            select(shader);
        });
        row.checked = ^{
            return [SGShaderPortPickIdentifier(spot) isEqualToString:shader.identifier];
        };
        if (broken) row.color = UIColor.secondarySystemFillColor;
        [rows addObject:row];
    }
    choices.rows = rows;
}

static SGModRow *importRow(BOOL forBar, dispatch_block_t refreshed) {
    SGModRow *row = SGActionRow(SGL(@"clover.settings.import", @"Import shader from Files"),
        forBar ? SGL(@"clover.settings.formats", @"WGSL draft ZIP, Workshop JSON or Metal source") :
            SGL(@"clover.pack.formats", @"A whole pack as a ZIP, or one shader"),
        ^{ SGShaderPortImport(forBar, refreshed); });
    row.symbol = @"square.and.arrow.down";
    row.tint = UIColor.systemGreenColor;
    return row;
}

@interface SGCloverPicker : SGModPage
@property (nonatomic, copy) dispatch_block_t reloadShaders;
@end

@implementation SGCloverPicker
- (void)libraryChanged:(NSNotification *)note {
    if (!note.object && !SGShaderPortLibraryLoading()) self.reloadShaders();
}
@end

static UIViewController *pickPage(SGShaderPortSpot spot) {
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    if (spot != SGShaderPortSpotLockScreen)
        [sections addObject:SGSection(nil,@[SGPageRow(SGL(@"clover.settings.adjust", @"Adjust selected shader"),^{ return parameters(spot); })])];
    else {
        SGModRow *dim = SGOptionRow(SGL(@"settings.lockscreen.dim_artwork.title", @"Dim the whole artwork"),
            SGL(@"settings.lockscreen.dim_artwork.subtitle", @"Blurs and darkens the whole artwork, moving artwork included, and floats the lyrics over it instead of shading only around them."), SGKeyLockScreenDimArtwork);
        dim.changed = ^(BOOL on) { SGShaderPortChanged(); };
        SGModRow *trace = SGOptionRow(SGL(@"settings.clover.trace", @"Highlight sung words"),
            SGL(@"settings.clover.trace_note", @"Follow the words on Messages, Duotone and Newspaper cards."), SGKeyShaderPortCardTrace);
        trace.changed = dim.changed;
        [sections addObject:SGSection(nil, @[dim, trace])];
    }
    SGModSection *choices = SGSection(nil, @[]);
    [sections addObject:choices];
    NSString *intro = spot == SGShaderPortSpotTabBar ? spotSubtitle(spot) : nil;
    SGCloverPicker *page = [[SGCloverPicker alloc] initWithTitle:spotTitle(spot) intro:intro sections:sections footer:nil];
    __weak SGCloverPicker *picker = page;
    dispatch_block_t refresh = ^{
        SGModPage *current = picker;
        if (!current) return;
        fillPicker(spot, current, choices);
        if (current.isViewLoaded) [current tick];
    };
    if (spot == SGShaderPortSpotTabBar)
        sections.firstObject.rows = [sections.firstObject.rows arrayByAddingObject:importRow(YES,refresh)];
    SGShaderPortWhenReady(^{
        refresh();
        SGCloverPicker *current = picker;
        if (!current) return;
        current.reloadShaders = refresh;
        [NSNotificationCenter.defaultCenter addObserver:current selector:@selector(libraryChanged:) name:SGShaderPortDidChangeNotification object:nil];
    });
    return page;
}

static SGModRow *pickRow(SGShaderPortSpot spot, NSString *symbol, UIColor *tint) {
    SGModRow *row = SGPageRow(spotTitle(spot), ^UIViewController *{ return pickPage(spot); });
    row.whenPageReady = ^(dispatch_block_t ready) { SGShaderPortWhenReady(ready); };
    row.subtitle = spotSubtitle(spot);
    row.symbol = symbol;
    row.tint = tint;
    row.value = ^NSString *{
        if (spot == SGShaderPortSpotLockScreen && SGShaderPortOn()) {
            NSString *status = SGShaderPortPick(spot).clipStatus;
            if (status) return status;
        }
        return SGShaderPortPickName(spot);
    };
    if (spot != SGShaderPortSpotTabBar) row.waitsOn = SGKeyShaderPort;
    return row;
}

SGModRow *SGShaderPortBarRow(void) {
    return SGSearchIdentified(pickRow(SGShaderPortSpotTabBar, @"rectangle.3.group.fill", UIColor.systemIndigoColor), SGKeyShaderPortTabBar);
}

static SGModRow *performanceRow(void) {
    NSString *title = SGL(@"clover.performance.title", @"Performance");
    NSArray *names = @[SGL(@"clover.performance.auto", @"Automatic"), SGL(@"clover.performance.saver", @"Battery Saver"),
                       SGL(@"clover.performance.balanced", @"Balanced"), SGL(@"clover.performance.quality", @"Quality")];
    SGModRow *entry = SGPageRow(title, ^UIViewController *{
        __block __weak SGModPage *picker;
        NSMutableArray *rows = [NSMutableArray array];
        for (NSInteger mode = SGAutomatic; mode <= SGQuality; mode++) {
            SGPerformanceLimits limits = SGLimits(mode, NSProcessInfoThermalStateNominal);
            NSString *detail = mode == SGAutomatic
                ? [NSString stringWithFormat:SGL(@"clover.performance.device", @"On this device: %@"), names[SGDeviceMode(MTLCreateSystemDefaultDevice())]]
                : mode == SGQuality
                ? [NSString stringWithFormat:SGL(@"clover.performance.full", @"Up to %ld FPS · Original shader resolution"), (long)limits.fps]
                : [NSString stringWithFormat:SGL(@"clover.performance.scaled", @"Up to %ld FPS · %ld%% player resolution"), (long)limits.fps, lround(limits.scale * 100)];
            SGModRow *row = SGActionRow(names[mode], detail, ^{
                SGSetInt(SGPerformanceKey, mode);
                [NSNotificationCenter.defaultCenter postNotificationName:SGPerformanceChanged object:nil];
                [picker.tableView reloadData];
            });
            row.checked = ^BOOL{ return SGSelectedMode() == mode; };
            [rows addObject:row];
        }
        SGModRow *heat = SGOptionRow(SGL(@"clover.performance.heat", @"Ignore heat"), nil, SGKeyShaderPortHeatOverride);
        heat.symbol = @"thermometer.sun.fill";
        heat.tint = UIColor.systemOrangeColor;
        heat.changed = ^(BOOL on) {
            [NSNotificationCenter.defaultCenter postNotificationName:SGPerformanceChanged object:nil];
        };
        NSArray *sections = @[SGSection(nil, rows), SGNotedSection(nil, @[heat],
            SGL(@"clover.performance.note", @"By default, effects slow down or pause as the device heats up. Even with this on, critical heat or Low Power Mode pauses effects. Demanding shaders may run more slowly."))];
        SGModPage *page = [[SGModPage alloc] initWithTitle:title intro:nil sections:sections footer:nil];
        picker = page;
        return page;
    });
    entry.symbol = @"speedometer";
    entry.tint = UIColor.systemGreenColor;
    entry.value = ^NSString *{ return names[SGSelectedMode()]; };
    return entry;
}

NSArray<SGModSection *> *SGShaderPortSections(void) {
    SGModRow *toggle = SGOptionRow(SGL(@"clover.settings.enable", @"Enable Clover"), SGRedesignedUI()
        ? SGL(@"clover.settings.select", @"Select a shader for each surface below")
        : SGL(@"clover.settings.redesign", @"Enable Redesigned UI and restart Spotify for in-app shaders"), SGKeyShaderPort);
    toggle.changed = ^(BOOL on) { SGShaderPortChanged(); };
    toggle.symbol = SGCloverSymbol;
    toggle.tint = UIColor.systemGreenColor;
    toggle.tileImage = SGCloverTile();
    toggle.info = SGL(@"clover.settings.info", @"Import a shader pack or WGSL draft ZIP, Workshop JSON package or Metal file from Files. Clover compiles shaders on your device. They can react to the music, playback position and cover colors. Lock Screen videos are prepared while Spotify is active.");

    SGModRow *hdr = SGOptionRow(SGL(@"clover.settings.hdr", @"HDR highlights"),
        SGL(@"clover.settings.hdr.subtitle", @"Make bright areas of live shaders shine more on supported displays"), SGKeyShaderPortHDR);
    hdr.symbol = @"sun.max.fill";
    hdr.tint = UIColor.systemOrangeColor;
    hdr.changed = ^(BOOL on) { SGShaderPortChanged(); };

    SGModRow *rescan = SGActionRow(SGL(@"clover.settings.rescan", @"Rescan library"), nil, ^{
        if (!SGShaderPortLibraryLoading()) SGShaderPortReloadLibrary();
    });
    rescan.value = ^NSString *{
        NSUInteger imported = 0, broken = 0;
        NSArray *library = SGShaderPortLibrary();
        if (SGShaderPortLibraryLoading()) return @"…";
        for (SGPortShader *shader in library) {
            if (![shader.identifier hasPrefix:@"builtin:"] && !shader.bundledTabEffect && !shader.bundledLyricVisualiser) imported++;
            if (shader.problem) broken++;
        }
        return broken ? [NSString stringWithFormat:SGL(@"clover.settings.issues", @"Issues: %lu"), (unsigned long)broken]
                      : [NSString stringWithFormat:SGL(@"clover.settings.count", @"Imported: %lu"), (unsigned long)imported];
    };

    NSMutableArray *rows = [@[
        pickRow(SGShaderPortSpotPlayer, @"music.note.house.fill", UIColor.systemPurpleColor),
        pickRow(SGShaderPortSpotLyrics, @"music.quarternote.3", UIColor.systemPinkColor),
    ] mutableCopy];
    if (@available(iOS 26.0, *))
        [rows addObject:pickRow(SGShaderPortSpotLockScreen, @"lock.fill", UIColor.systemBlueColor)];
    rescan.symbol = @"arrow.clockwise";
    rescan.tint = UIColor.systemOrangeColor;
    return @[
        SGSection(nil, @[toggle, performanceRow(), hdr]),
        SGSection(nil, rows),
        SGNotedSection(nil, @[importRow(NO,nil), rescan], SGL(@"clover.settings.power", @"Effects pause in Low Power Mode or when the device gets too hot.")),
        SGSection(nil, @[
            SGWithSymbol(SGLinkRow(SGL(@"clover.settings.github", @"GitHub"), nil, @"https://github.com/SpyGdev/Clover"), @"chevron.left.forwardslash.chevron.right"),
            SGWithSymbol(SGLinkRow(SGL(@"clover.settings.telegram", @"Telegram"), nil, @"https://t.me/spyg_vault"), @"paperplane"),
            SGWithSymbol(SGLinkRow(SGL(@"clover.settings.discord", @"Discord"), nil, @"https://discord.gg/JsJBJE4AvX"), @"bubble.left.and.bubble.right")
        ])
    ];
}
