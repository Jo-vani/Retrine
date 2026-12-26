#import "ReleaseCard.h"
#import "Redesigned/Kit/SGRModeFinish.h"
#import "Redesigned/Kit/SGRTokens.h"

@implementation SGRReleaseCard {
    UIImageView *_art;
    UILabel *_title, *_detail;
    NSURLSessionDataTask *_task;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _art = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, SGRReleaseCoverSide, SGRReleaseCoverSide)];
    _art.layer.cornerCurve = kCACornerCurveContinuous;
    _art.layer.cornerRadius = SGRRadiusArtwork;
    _art.clipsToBounds = YES;
    SGRModeFinishCover(_art);
    _art.contentMode = UIViewContentModeScaleAspectFill;
    _art.backgroundColor = [UIColor.whiteColor colorWithAlphaComponent:0.1];
    _title = [[UILabel alloc] initWithFrame:CGRectMake(0, SGRReleaseCoverSide + SGRGrid, SGRReleaseCoverSide, 19)];
    _title.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    _detail = [[UILabel alloc] initWithFrame:CGRectMake(0, CGRectGetMaxY(_title.frame), SGRReleaseCoverSide, 17)];
    _detail.font = [UIFont systemFontOfSize:13];
    _detail.adjustsFontSizeToFitWidth = YES;
    _detail.minimumScaleFactor = 0.8;
    for (UIView *part in @[_art, _title, _detail]) [self.contentView addSubview:part];
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    return self;
}
- (void)dealloc { [_task cancel]; }
- (void)prepareForReuse {
    [super prepareForReuse];
    [_task cancel];
    _task = nil;
    _art.image = nil;
}
- (void)display:(SGSpotifyRelease *)item detail:(NSString *)detail {
    _title.text = self.accessibilityLabel = item.title;
    _detail.text = self.accessibilityValue = detail;
    _title.textColor = SGRPrimary();
    _detail.textColor = SGRSecondary();
    [_task cancel];
    _art.image = nil;
    if (!item.image) { _task = nil; return; }
    __weak SGRReleaseCard *weakSelf = self;
    __block __weak NSURLSessionDataTask *request;
    _task = [NSURLSession.sharedSession dataTaskWithURL:item.image completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error || !data.length || ![response isKindOfClass:NSHTTPURLResponse.class] || ((NSHTTPURLResponse *)response).statusCode != 200) return;
        UIImage *image = [[UIImage imageWithData:data] imageByPreparingForDisplay];
        dispatch_async(dispatch_get_main_queue(), ^{
            SGRReleaseCard *cell = weakSelf;
            if (cell && cell->_task && cell->_task == request) cell->_art.image = image;
        });
    }];
    request = _task;
    [_task resume];
}
@end

@implementation SGRDiscFlow
- (instancetype)init {
    if (!(self = [super init])) return nil;
    self.scrollDirection = UICollectionViewScrollDirectionHorizontal;
    self.itemSize = CGSizeMake(SGRReleaseCoverSide, SGRReleaseCoverSide + SGRReleaseCaptionHeight);
    self.minimumLineSpacing = SGRGrid * 1.5;
    self.sectionInset = UIEdgeInsetsMake(0, SGRSideMargin, 0, SGRSideMargin);
    return self;
}
- (BOOL)flipsHorizontallyInOppositeLayoutDirection { return YES; }
@end
