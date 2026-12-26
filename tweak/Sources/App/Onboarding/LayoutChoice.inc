#import "Redesigned/Home/HomeSizing.h"

static const CGFloat kPreviewWidth = 390, kPreviewHeight = 446;

static void layoutPanel(CGRect frame, CGFloat radius, NSInteger rgb) {
    [SGColorRGB(rgb) setFill];
    [[UIBezierPath bezierPathWithRoundedRect:frame cornerRadius:radius] fill];
}

static void layoutText(NSString *text, CGFloat x, CGFloat y, CGFloat width, CGFloat size, BOOL secondary) {
    NSMutableParagraphStyle *style = [NSMutableParagraphStyle new];
    style.lineBreakMode = NSLineBreakByTruncatingTail;
    [text drawInRect:CGRectMake(x, y, width, ceil(size * 1.4)) withAttributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:size weight:secondary ? UIFontWeightRegular : UIFontWeightBold],
        NSForegroundColorAttributeName: secondary ? UIColor.lightGrayColor : UIColor.whiteColor,
        NSParagraphStyleAttributeName: style,
    }];
}

static void layoutCover(CGContextRef g, SGLayoutSample *sample, NSUInteger i, CGRect frame, CGFloat radius) {
    CGContextSaveGState(g);
    [[UIBezierPath bezierPathWithRoundedRect:frame cornerRadius:radius] addClip];
    if (sample.image) [sample.image drawInRect:frame];
    else {
        const NSInteger papers[] = {0xEEE9D9, 0xFF583C, 0x7364DF, 0xAAE3D9, 0xFFD856, 0xE3BDE9, 0x9FBFEB, 0xFFA69B};
        layoutPanel(frame, 0, papers[i]);
        CGContextTranslateCTM(g, frame.origin.x, frame.origin.y);
        CGContextScaleCTM(g, frame.size.width / 100, frame.size.height / 100);
        if (i == 2) {
            UIImage *heart = [[UIImage systemImageNamed:@"heart.fill"] imageWithTintColor:UIColor.whiteColor];
            [heart drawInRect:CGRectMake(30, 32, 40, 36)];
        } else {
            [SGColorRGB(0x161616) setStroke];
            CGContextSetLineWidth(g, 2.6);
            CGContextTranslateCTM(g, i % 2 ? 72 : 14, 38);
            CGContextRotateCTM(g, i % 2 ? -0.7 : 0.38);
            for (NSInteger j = 0; j < 14; j++) {
                CGFloat r = 4 + j * 4.4;
                CGContextStrokeEllipseInRect(g, CGRectMake(-r, -r * 0.65, 2 * r, r * 1.3));
            }
        }
    }
    CGContextRestoreGState(g);
}

static UIImage *layoutPreview(NSInteger layout, NSArray<SGLayoutSample *> *samples) {
    BOOL gallery = layout == SGRLayoutGallery, focus = layout == SGRLayoutFocus;
    BOOL showcase = layout == SGRLayoutShowcase, filters = SGRLayoutWithFilters(layout);
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 2;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(kPreviewWidth, kPreviewHeight) format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGContextRef g = context.CGContext;
        layoutPanel(CGRectMake(0, 0, kPreviewWidth, kPreviewHeight), 0, 0x101010);
        if (filters) {
            layoutPanel(CGRectMake(16, 13, 258, 44), 22, 0x333333);
            layoutPanel(CGRectMake(20, 17, 46, 36), 18, 0x555555);
            layoutText(SGL(@"settings.nowplayingbar.artists.all", @"All"), 32, 27, 32, 13, NO);
            layoutText(SGL(@"settings.tabbar.tab.playlists", @"Playlists"), 76, 27, 88, 13, YES);
            layoutText(SGL(@"settings.tabbar.tab.podcasts", @"Podcasts"), 168, 27, 96, 13, YES);
            layoutText(SGRHomeGreeting(), 16, 68, 318, 30, NO);
            layoutText(@"•••", 342, 76, 35, 16, YES);
        } else layoutText(SGL(@"settings.tabbar.tab.home", @"Home"), 16, 14, 255, 34, NO);
        layoutPanel(CGRectMake(284, 13, 92, 44), 22, 0x333333);
        [[[UIImage systemImageNamed:@"slider.horizontal.3"] imageWithTintColor:UIColor.whiteColor] drawInRect:CGRectMake(300, 25, 20, 20)];
        [[[UIImage systemImageNamed:@"person.crop.circle.fill"] imageWithTintColor:UIColor.lightGrayColor] drawInRect:CGRectMake(337, 20, 30, 30)];
        CGFloat top = filters ? 124 : 82;
        CGFloat side = filters ? SGRHomeCoverWidth(kPreviewWidth, gallery) : 234;
        CGFloat height = filters ? SGRHomeCoverHeight(kPreviewWidth, gallery) : side + 76;
        if (showcase) {
            height = SGRHomeSleeveHeight(kPreviewWidth);
            CGFloat sleeve = SGRHomeSleeveWidth(kPreviewWidth);
            for (NSUInteger i = 0; i < 2; i++) {
                CGFloat x = 16 + i * (sleeve + 16);
                SGLayoutSample *record = samples[i];
                layoutPanel(CGRectMake(x, top, sleeve, height), 18, 0x343038);
                layoutText(record.kind ?: SGL(@"settings.home.top_picks.title", @"Top picks"), x + 16, top + 64, 120, 12, YES);
                layoutText(record.title, x + 16, top + 84, 120, 20, NO);
                layoutText(record.detail, x + 16, top + 115, 120, 14, YES);
                layoutPanel(CGRectMake(x + 180, top + 33, 142, 142), 71, 0x111111);
                layoutCover(g, record, i, CGRectMake(x + 149, top + 32, 144, 144), 9);
            }
        } else for (NSUInteger i = 0; i < (focus ? 3 : 2); i++) {
            CGFloat x = 16 + i * (side + 16);
            SGLayoutSample *record = samples[i];
            CGContextSaveGState(g);
            if (focus) {
                layoutPanel(CGRectMake(x + 12, top, side - 24, 20), 7, 0x363636);
                layoutPanel(CGRectMake(x + 6, top + 4, side - 12, 20), 7, 0x525252);
            } else {
                CGRect frame = CGRectMake(x, top, side, height);
                [[UIBezierPath bezierPathWithRoundedRect:frame cornerRadius:16] addClip];
                layoutPanel(frame, 0, 0x302E38);
            }
            layoutCover(g, record, i, CGRectMake(x, top + (focus ? 8 : 0), side, side), focus ? 8 : 0);
            CGFloat inset = focus ? 0 : 12, y = top + side + (focus ? 14 : 11);
            layoutText(record.title, x + inset, y, side - 2 * inset, focus ? 14 : 17, NO);
            layoutText(record.detail ?: record.kind, x + inset, y + (focus ? 18 : 23), side - 2 * inset, 13, YES);
            CGContextRestoreGState(g);
        }
        NSInteger columns = showcase ? 4 : 2;
        CGFloat width = (358 - (columns - 1) * 8) / columns, tileH = showcase ? 104 : 48;
        for (NSInteger i = 0; i < (NSInteger)samples.count; i++) {
            CGFloat x = 16 + (i % columns) * (width + 8), y = top + height + 24 + (i / columns) * (tileH + 8);
            if (y >= kPreviewHeight) break;
            NSUInteger index = (i + 3) % samples.count;
            SGLayoutSample *sample = samples[index];
            layoutPanel(CGRectMake(x, y, width, tileH), 13, 0x282828);
            CGFloat art = showcase ? 64 : 38;
            layoutCover(g, sample, index, CGRectMake(x + (showcase ? (width - art) / 2 : 5), y + 5, art, art), 8);
            layoutText(sample.title, x + (showcase ? 5 : 51), y + (showcase ? 78 : 15),
                width - (showcase ? 10 : 60), showcase ? 11 : 13, NO);
        }
    }];
}
