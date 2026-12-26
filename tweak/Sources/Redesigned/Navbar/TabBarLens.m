#import "TabBarLens.h"
#import "Redesigned/Kit/SGRModeFinish.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "TabBarGeometry.h"
#import "TabBarKeyframeReduction.h"
#import "Core/SGGlass.h"
#import <objc/message.h>

static id inkCutout(CGRect bounds, CGRect hole) {
    CGMutablePathRef path = CGPathCreateMutable();
    CGPathAddRect(path,NULL,bounds);
    CGFloat radius = SGRTabRoundedRadius(hole.size.width,hole.size.height,hole.size.height/2);
    CGPathAddRoundedRect(path,NULL,hole,radius,radius);
    return CFBridgingRelease(path);
}

// Same lateral crescent and restrained upper/lower rails as f2363d90's selected-ink texture.
static CGPoint inkSample(CGPoint p, CGRect lens, CGFloat gridStep, CGFloat left, CGFloat right) {
    CGFloat w=lens.size.width,h=lens.size.height,r=MIN(w,h)/2;
    CGFloat x=(p.x-lens.origin.x+1)/(1+2/w), y=(p.y-lens.origin.y+1)/(1+2/h);
    CGFloat qx=fabs(x-w/2)-w/2+r,qy=fabs(y-h/2)-h/2+r;
    CGFloat length=hypot(MAX(0,qx),MAX(0,qy));
    CGFloat sdf=length+MIN(0,MAX(qx,qy))-r;
    CGFloat band=MIN(18.83,r*.8);
    if (sdf<=-band || sdf>=gridStep) return p;
    CGFloat nx=copysign(length ? MAX(0,qx)/length : qx>qy,x-w/2);
    CGFloat ny=copysign(length ? MAX(0,qy)/length : qx<=qy,y-h/2);
    CGFloat d=MIN(x/w,1-x/w), guard=x<w/2 ? left:right;
    CGFloat crescent=guard*(d<=.09 ? 1 : d<=.19 ? 1-.45*(d-.09)/.10 : MAX(0,.55*(.25-d)/.06));
    CGFloat v=fabs(2*y/h-1), envelope=MIN(1,pow(MAX(0,1-v*v),1.32)+.18*pow(MAX(0,1-v/.985),5));
    CGFloat shift=2.63*band*MIN(1,r/38.79)*.86;
    CGFloat decay=5.90*band/18.83, cut=exp(-band/decay);
    CGFloat rail=MIN(.18,.78*decay*(1-cut)/shift);
    CGFloat distance=shift*(exp(-MAX(0,-sdf)/decay)-cut)/(1-cut)
        *MAX(crescent*envelope,rail*ny*ny)*(1-MAX(0,sdf)/gridStep);
    CGFloat corner=MIN(1,fabs(nx)*1.5);
    return CGPointMake(p.x-nx*distance,p.y-ny*distance*(1-.40*corner*corner*(3-2*corner)));
}

static id inkMesh(CGSize size, CGRect lens) {
    typedef struct { CGPoint from; struct { CGFloat x,y,z; } to; } Vertex;
    typedef struct { uint32_t indices[4]; float weights[4]; } Face;
    enum { cols=52,rows=24 };
    static Face faces[cols*rows];
    static dispatch_once_t once;
    dispatch_once(&once,^{
        for (int j=0;j<rows;j++) for (int i=0;i<cols;i++) {
            uint32_t a=j*(cols+1)+i,b=a+1,d=a+cols+1;
            faces[j*cols+i]=(Face){{a,b,d+1,d},{0,0,0,0}};
        }
    });
    Vertex vertices[(cols+1)*(rows+1)];
    CGFloat w=size.width,h=size.height,step=MAX(w/96,h/28);
    CGFloat lo=MAX(.5,MIN(w-1,CGRectGetMinX(lens)-2*step-2));
    CGFloat hi=MAX(lo+.5,MIN(w-.5,CGRectGetMaxX(lens)+2*step+2));
    CGFloat left=MAX(0,MIN(1,(CGRectGetMinX(lens)-20)/18));
    CGFloat right=MAX(0,MIN(1,(w-CGRectGetMaxX(lens)-20)/18));
    for (int i=0;i<=cols;i++) {
        CGFloat x=i<=2 ? lo*i/2 : i>=cols-2 ? hi+(w-hi)*(i-cols+2)/2 : lo+(hi-lo)*(i-2)/(cols-4);
        for (int j=0;j<=rows;j++) {
            CGFloat v=(CGFloat)j/rows;
            CGPoint sample=inkSample(CGPointMake(x,v*h),lens,step,left,right);
            vertices[j*(cols+1)+i]=(Vertex){{i && i<cols ? MAX(0,MIN(1,sample.x/w)) : x/w,
                j && j<rows ? MAX(0,MIN(1,sample.y/h)) : v},{x/w,v,0}};
        }
    }
    Class cls=NSClassFromString(@"CAMutableMeshTransform");
    SEL make=NSSelectorFromString(@"meshTransformWithVertexCount:vertices:faceCount:faces:depthNormalization:");
    if (![cls respondsToSelector:make]) return nil;
    return ((id (*)(id,SEL,NSUInteger,Vertex *,NSUInteger,Face *,id))objc_msgSend)(cls,make,(cols+1)*(rows+1),vertices,cols*rows,faces,@"none");
}

@implementation SGRLegacyLens {
    UIView *_pane;
    id _background;
    CAShapeLayer *_cutout;
    BOOL _meshFailed, _warped;
}
+ (Class)layerClass { return SGCurrentVisualMode() ? CAGradientLayer.class : [super layerClass]; }
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.userInteractionEnabled = NO;
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    if (SGCurrentVisualMode()) SGRModeGradient((CAGradientLayer *)self.layer, SGRModeSelection);
    else self.backgroundColor = [UIColor colorWithWhite:1 alpha:.16];
    _accentMask = [CALayer layer];
    _accentMask.backgroundColor = UIColor.blackColor.CGColor;
    _accentMask.cornerCurve = kCACornerCurveContinuous;
    _cutout = [CAShapeLayer layer];
    _cutout.fillRule = kCAFillRuleEvenOdd;
    __weak typeof(self) weak = self;
    _background = [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidEnterBackgroundNotification
        object:nil queue:nil usingBlock:^(NSNotification *note) { [weak stop]; }];
    return self;
}
- (void)stop {
    [self clearHeldInk];
    [self.layer removeAllAnimations];
    [_accentMask removeAllAnimations];
    _pane.hidden = YES;
}
- (void)clearHeldInk {
    if (_normalInk.layer.mask == _cutout) _normalInk.layer.mask = nil;
    [_cutout removeAllAnimations];
    if (_warped) {
        CALayer *layer = _selectedInk.layer;
        [layer removeAnimationForKey:@"warp"];
        [layer setValue:nil forKey:@"meshTransform"];
        layer.shouldRasterize = NO;
        _warped = NO;
    }
}
- (id)meshFor:(CGRect)rect {
    if (_meshFailed || SGGlassPaneKind()!=SGPaneLegacy || UIAccessibilityIsReduceTransparencyEnabled() ||
        ![_selectedInk.layer respondsToSelector:NSSelectorFromString(@"setMeshTransform:")]) return nil;
    @try { return inkMesh(_selectedInk.bounds.size,rect); }
    @catch (NSException *exception) { _meshFailed = YES; return nil; }
}
- (void)willMoveToWindow:(UIWindow *)window {
    if (!window) [self stop];
    [super willMoveToWindow:window];
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:_background]; }
- (void)place:(CGRect)rect raised:(BOOL)raised animate:(BOOL)animate {
    if (SGCurrentVisualMode()) raised = NO;
    CGRect previous = self.frame;
    CALayer *shown = self.layer.presentationLayer;
    CGRect from = shown ? shown.frame : previous;
    BOOL hidden = CGRectIsEmpty(rect);
    self.hidden = _accentMask.hidden = hidden;
    if (hidden) { [self stop]; return; }
    if (raised && !UIAccessibilityIsReduceTransparencyEnabled()) {
        static char key;
        _pane = SGGlassFor(self, &key);
        _pane.hidden = NO;
        _pane.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    } else _pane.hidden = YES;
    if (CGRectEqualToRect(previous, rect) && raised == (_normalInk.layer.mask == _cutout)) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.frame = _accentMask.frame = rect;
    if (raised) {
        _cutout.frame = _normalInk.bounds;
        _cutout.path = (__bridge CGPathRef)inkCutout(_normalInk.bounds,rect);
        _normalInk.layer.mask = _cutout;
        id mesh = [self meshFor:rect];
        if (mesh) {
            CALayer *layer = _selectedInk.layer;
            @try {
                [layer setValue:mesh forKey:@"meshTransform"];
                _warped = [layer valueForKey:@"meshTransform"] != nil;
                layer.rasterizationScale = self.window.screen.scale;
                layer.shouldRasterize = _warped;
            } @catch (NSException *exception) { _meshFailed = YES; [self clearHeldInk]; _normalInk.layer.mask = _cutout; }
        }
    } else [self clearHeldInk];
    self.layer.cornerRadius = _accentMask.cornerRadius = SGRTabRoundedRadius(rect.size.width,rect.size.height,rect.size.height/2);
    if (SGCurrentVisualMode() == SGModePixelCity) self.layer.cornerRadius = _accentMask.cornerRadius = 1;
    if (SGAeroMode()) self.layer.cornerRadius = _accentMask.cornerRadius = MIN(15, rect.size.height/2);
    if (_pane) {
        _pane.frame = self.bounds;
        SGShapeGlass(_pane,self.layer.cornerRadius,YES);
    }
    [self.layer removeAnimationForKey:@"slide"];
    [_accentMask removeAnimationForKey:@"slide"];
    if (animate && self.window && !CGRectIsEmpty(previous) && !SGRReduceMotion()) {
        NSTimeInterval raiseDuration = SGRTimingFor(SGRCurrentMotion(), .25, 0).duration;
        // The leading edge is stiffer than the trailing edge. The render server moves both the optic and its ink mask.
        enum { intervals = 60 };
        double samples[(intervals+1)*2], tolerance[2] = {.06,.06};
        bool keep[intervals+1];
        BOOL right = CGRectGetMidX(rect) > CGRectGetMidX(from);
        for (NSUInteger i=0; i<=intervals; i++) {
            double t = (double)i/intervals;
            double left = CGRectGetMinX(rect), end = CGRectGetMaxX(rect);
            if (i < intervals) {
                left += (CGRectGetMinX(from)-left)*exp(-(right ? 9 : 14)*t)*cos(9*t);
                end += (CGRectGetMaxX(from)-end)*exp(-(right ? 14 : 9)*t)*cos(9*t);
            }
            samples[2*i] = (left+end)/2;
            samples[2*i+1] = end-left;
        }
        SGRReduceLinearKeyframes(samples,intervals+1,2,tolerance,keep);
        if (raised) {
            NSMutableArray *times=[NSMutableArray array], *paths=[NSMutableArray array], *meshes=[NSMutableArray array];
            for (NSUInteger i=0;i<=intervals;i++) if (keep[i]) {
                CGFloat width = samples[2*i+1];
                CGRect pose = CGRectMake(samples[2*i]-width/2,rect.origin.y,width,rect.size.height);
                [times addObject:@((double)i/intervals)];
                [paths addObject:inkCutout(_normalInk.bounds,pose)];
                id mesh = _warped ? [self meshFor:pose] : nil;
                if (mesh) [meshes addObject:mesh];
            }
            CAKeyframeAnimation *hole = [CAKeyframeAnimation animationWithKeyPath:@"path"];
            hole.values = paths; hole.keyTimes = times; hole.duration = raiseDuration;
            [_cutout addAnimation:hole forKey:@"hole"];
            if (meshes.count == times.count) {
                CAKeyframeAnimation *warp = [CAKeyframeAnimation animationWithKeyPath:@"meshTransform"];
                warp.values = meshes; warp.keyTimes = times; warp.duration = hole.duration;
                warp.calculationMode = kCAAnimationDiscrete;
                [_selectedInk.layer addAnimation:warp forKey:@"warp"];
            }
        }
        NSMutableArray *animations = [NSMutableArray array];
        for (NSUInteger c=0;c<2;c++) {
            NSMutableArray *times = [NSMutableArray array], *values = [NSMutableArray array];
            for (NSUInteger i=0; i<=intervals; i++) if (keep[i]) {
                [times addObject:@((double)i/intervals)];
                [values addObject:@(samples[2*i+c])];
            }
            CAKeyframeAnimation *animation = [CAKeyframeAnimation animationWithKeyPath:c ? @"bounds.size.width" : @"position.x"];
            animation.values = values;
            animation.keyTimes = times;
            animation.duration = raised ? raiseDuration : 2 * raiseDuration;
            [animations addObject:animation];
        }
        CAAnimationGroup *slide = [CAAnimationGroup animation];
        slide.animations = animations;
        slide.duration = ((CAAnimation *)animations.firstObject).duration;
        [self.layer addAnimation:slide forKey:@"slide"];
        [_accentMask addAnimation:slide forKey:@"slide"];
    }
    [CATransaction commit];
}
@end
