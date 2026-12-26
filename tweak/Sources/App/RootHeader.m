#import "RootHeader.h"
#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "Shared/AutoMix/AutoMix.h"
#import "Shared/VitrineDJ/VitrineDJ.h"

static NSString *statusSentence(BOOL dj, BOOL mix) {
    if (dj && mix) return SGL(@"settings.root.status.both_on", @"The DJ and AutoMix are on.");
    if (!dj && !mix) return SGL(@"settings.root.status.both_off", @"The DJ and AutoMix are off.");
    NSString *djStatus = dj ? SGL(@"settings.root.status.dj_on", @"The DJ is on.") : SGL(@"settings.root.status.dj_off", @"The DJ is off.");
    NSString *mixStatus = mix ? SGL(@"settings.root.status.automix_on", @"AutoMix is on.") : SGL(@"settings.root.status.automix_off", @"AutoMix is off.");
    return [NSString stringWithFormat:@"%@ %@", djStatus, mixStatus];
}

@implementation SGRootHeader {
    UIImageView *_mark;
    UILabel *_word, *_sentence;
    BOOL _dj, _mix;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _mark = [UIImageView new];
    _mark.contentMode = UIViewContentModeScaleAspectFit;
    _word = [UILabel new];
    _word.text = @"Retrine";
    _word.adjustsFontSizeToFitWidth = YES;
    _word.minimumScaleFactor = 0.5;
    _sentence = [UILabel new];
    _sentence.numberOfLines = 0;
    _sentence.textColor = SGGrey();
    for (UIView *view in @[_word, _sentence, _mark]) [self addSubview:view];
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitHeader | UIAccessibilityTraitStaticText;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(defaultsChanged:)
        name:NSUserDefaultsDidChangeNotification object:NSUserDefaults.standardUserDefaults];
    [self refresh];
    return self;
}

- (void)defaultsChanged:(NSNotification *)note {
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf refresh]; });
}

- (void)refresh {
    BOOL dj = SGFlag(SGKeyVitrineDJ, NO), mix = SGFlag(SGKeyAutoMix, NO);
    if (_sentence.text && dj == _dj && mix == _mix) return;
    _dj = dj;
    _mix = mix;
    _sentence.text = statusSentence(dj, mix);
    _mark.image = [UIImage systemImageNamed:dj ? @"waveform.circle.fill" : mix ? @"shuffle.circle.fill" : @"music.note.list"];
    _mark.tintColor = dj || mix ? SGAccentMark() : SGGrey();
    self.accessibilityLabel = [NSString stringWithFormat:@"%@. %@", _word.text, _sentence.text];
    [self setNeedsLayout];
    for (UIView *v = self.superview; v; v = v.superview) {
        if ([v isKindOfClass:UITableView.class]) { [v setNeedsLayout]; break; }
    }
}

- (CGSize)sizeThatFits:(CGSize)size {
    _word.font = SGCategoryCappedFont(UIFontTextStyleLargeTitle, UIFontWeightHeavy, UIContentSizeCategoryAccessibilityLarge);
    _sentence.font = SGTitleFont();
    CGFloat side = MAX(16, self.layoutMargins.left);
    CGFloat width = MAX(0, size.width - 2 * side);
    CGFloat mark = MIN(44, width / 4);
    BOOL rtl = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    CGFloat titleH = MAX(mark, ceil(_word.font.lineHeight));
    CGFloat wordWidth = MAX(0, width - mark - 12);
    _word.textAlignment = _sentence.textAlignment = rtl ? NSTextAlignmentRight : NSTextAlignmentLeft;
    _word.frame = CGRectMake(rtl ? size.width - side - wordWidth : side, 10, wordWidth, titleH);
    _mark.frame = CGRectMake(rtl ? side : size.width - side - mark, 10 + (titleH - mark) / 2, mark, mark);
    CGFloat height = ceil([_sentence sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height);
    _sentence.frame = CGRectMake(side, CGRectGetMaxY(_word.frame) + 4, width, height);
    return CGSizeMake(size.width, CGRectGetMaxY(_sentence.frame) + 8);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self sizeThatFits:self.bounds.size];
}
@end
