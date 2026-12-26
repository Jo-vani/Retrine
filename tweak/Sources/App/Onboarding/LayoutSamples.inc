#import "Redesigned/Home/Home.h"
#import "Redesigned/Home/HomeArtwork.h"
#import "Redesigned/Home/HomeCaptions.inc"

@interface SGLayoutSample : NSObject
@property (nonatomic, strong) UIImage *image;
@property (nonatomic, copy) NSString *title, *detail, *kind;
@end
@implementation SGLayoutSample
@end

// The originals stay under the restyled labels, often with alpha zero.
static SGLayoutSample *layoutSampleFromCard(UIView *card) {
    __block UIImage *image;
    NSMutableArray<UILabel *> *labels = [NSMutableArray array];
    SGForEachView(card, ^(UIView *part) {
        if (!SGShownUnder(part, card)) return;
        if ([part isKindOfClass:UIImageView.class] && [part.superview.accessibilityIdentifier isEqual:@"Encore.ImageView"]) {
            UIImage *cover = SGRHomeSquareCover((UIImageView *)part);
            if (!cover.CGImage || cover.isSymbolImage) return;
            CGFloat w = CGImageGetWidth(cover.CGImage), h = CGImageGetHeight(cover.CGImage);
            if (MIN(w, h) >= 40 && fabs(w - h) <= w * 0.05) image = cover;
        } else if ([part isKindOfClass:UILabel.class] && !part.accessibilityElementsHidden &&
                   ![part.accessibilityIdentifier containsString:@"SponsoredLabel"] && ((UILabel *)part).text.length) {
            [labels addObject:(UILabel *)part];
        }
    });
    if (!image || !labels.count) return nil;
    [labels sortUsingComparator:^NSComparisonResult(UILabel *a, UILabel *b) {
        CGFloat y1 = SGFrameIn(a, card).origin.y, y2 = SGFrameIn(b, card).origin.y;
        return y1 < y2 ? NSOrderedAscending : y1 > y2 ? NSOrderedDescending : NSOrderedSame;
    }];
    SGLayoutSample *sample = [SGLayoutSample new];
    sample.image = image;
    NSString *title = labels[0].text, *detail = labels.count > 1 ? labels[1].text : nil;
    if (labels.count > 2) detail = [detail stringByAppendingFormat:@" – %@", labels[2].text];
    sample.kind = SGRHomeSleeveCaption(&title, &detail, YES);
    sample.title = title;
    sample.detail = detail;
    return sample;
}

static NSArray<SGLayoutSample *> *layoutSamples(void) {
    NSArray *names = @[@"Daily Mix 1", @"On Repeat", SGL(@"settings.tabbar.tab.liked_songs", @"Liked Songs"),
                       @"daylist", @"Daily Mix 2", @"Pop Mix", @"Soul Mix", @"Rock Mix"];
    UIView *feed = SGRHomePreviewFeed();
    NSMutableArray<SGLayoutSample *> *samples = [NSMutableArray array];
    if (feed && !feed.hidden) SGFirstView(feed, ^BOOL(UIView *part) {
        if (([part.accessibilityIdentifier isEqual:@"Components.UI.HomeCard"] ||
             [part.accessibilityIdentifier isEqual:@"Shortcut.Card.Home"]) && SGShownUnder(part, feed)) {
            SGLayoutSample *sample = layoutSampleFromCard(part);
            if (!sample) return NO;
            for (SGLayoutSample *previous in samples) {
                if (sample.image.CGImage == previous.image.CGImage ||
                    ([sample.title isEqual:previous.title] && (!sample.detail.length || !previous.detail.length ||
                                                              [sample.detail isEqual:previous.detail]))) return NO;
            }
            [samples addObject:sample];
        }
        return samples.count == names.count;
    });
    for (NSUInteger i = samples.count; i < names.count; i++) {
        SGLayoutSample *sample = [SGLayoutSample new];
        sample.title = names[i];
        sample.detail = SGL(@"settings.pixie.category.playlist", @"Playlist");
        [samples addObject:sample];
    }
    return samples;
}
