static UIImageView *guideImage(UIView *view, UILayoutGuide *guide);

@interface SGRQueueTrackCell : UITableViewCell
@property(nonatomic, weak) UIImageView *modeImage;
@property(nonatomic, weak) SGRPlayerQueueController *motionSheet;
- (UILayoutGuide *)artGuide;
@property (nonatomic, strong) SPTPlayerTrack *currentOccurrence;
- (void)updateBars;
@end
@implementation SGRQueueTrackCell
- (UILayoutGuide *)artGuide {
    UIView *parent = self.contentView;
    if ([parent isKindOfClass:UIListContentView.class]) return ((UIListContentView *)parent).imageLayoutGuide;
    for (UIView *v in parent.subviews) if ([v isKindOfClass:UIListContentView.class]) return ((UIListContentView *)v).imageLayoutGuide;
    return nil;
}
- (void)updateBars {
    SPTPlayerTrack *row = self.currentOccurrence;
    if (!row || !SGRPlayingBarsEnabled()) { SGRWithdrawBars(self); return; }
    SPTPlayerTrack *playing = SGPlayerState().track;
    NSString *uid = queueValue(row, @"UID"), *playingUID = queueValue(playing, @"UID");
    NSString *uri = SGURIString(row.URI);
    BOOL hasUID = [uid isKindOfClass:NSString.class] && uid.length;
    BOOL playingHasUID = [playingUID isKindOfClass:NSString.class] && playingUID.length;
    if (!uri.length || ![uri isEqualToString:SGURIString(playing.URI)] ||
        hasUID != playingHasUID || (hasUID && ![uid isEqualToString:playingUID])) {
        SGRWithdrawBars(self);
        return;
    }
    UIView *parent = self.contentView;
    UILayoutGuide *guide = self.artGuide;
    SGRMountBars(self, guide.owningView ? parent : nil, [guide.owningView convertRect:guide.layoutFrame toView:parent],
                 SGCurrentVisualMode() ? SGRModeCoverRadius(guide.layoutFrame.size.width) : SGRRadiusThumb,
                 kCACornerCurveContinuous, NO, nil, nil);
}
- (void)layoutSubviews {
    [super layoutSubviews];
    if (SGCurrentVisualMode()) {
        UILayoutGuide *guide = self.artGuide;
        UIView *owner = guide.owningView;
        UIImageView *image = self.modeImage;
        if (!image || !owner || ![image isDescendantOfView:owner] ||
            !CGRectEqualToRect([image convertRect:image.bounds toView:owner], guide.layoutFrame)) {
            UIImageView *next = owner && !CGRectIsEmpty(guide.layoutFrame) ? guideImage(owner, guide) : nil;
            if (image != next) {
                SGRModeRemoveReflection(image);
                self.modeImage = next;
                image = next;
            }
        }
        SGRModeFinishCover(image);
    }
    [self updateBars];
    if (self.motionSheet && [SGRExtraCovers() watch:self]) [self.motionSheet bindMotionCell:self];
}
- (void)prepareForReuse {
    self.motionSheet = nil;
    [SGRExtraCovers() forget:self];
    SGRForgetBarsRow(self, SGRBarsQueue);
    self.currentOccurrence = nil;
    [super prepareForReuse];
}
@end
