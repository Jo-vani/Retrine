// Portions adapted from SpyGdev/Clover, commit 3c1fc529d5a4b653ba562360229e7c3407057da1 (GPL-3.0).
#import "SGPortRenderer.h"
#import <AVFoundation/AVFoundation.h>

// Implemented in the redesigned layer. No player or layout lookup in the Metal renderer.
void SGRNeedSpectrumReader(BOOL need);
void SGRShaderDetailReader(BOOL need, BOOL power, BOOL waveform);
enum { SGPortBands = 24 };
uint64_t SGRShaderSound(uint64_t previous, float bands[SGPortBands], float spectrum[128], float wave[256], float keys[12]);
void SGRShaderElements(UIView *host, SGPortFrame *frame, SGPortRenderer *renderer);
BOOL SGRShaderHostVisible(UIView *host, SGShaderPortSpot spot);
FOUNDATION_EXPORT NSNotificationName const SGRPlayerVisibilityDidChangeNotification;
AVPlayerItem *SGRShaderMotionItem(void);
void SGPortOwnField(UIView *shader, UIView *field);
void SGPortCoverChanged(UIView *field);
void SGPortLyricsChanged(UIView *host);
void SGPortLyricsStage(UIView *page, UIView *player, CGRect stage, BOOL tucking);

@protocol SGPortLyricsHost <NSObject>
- (UIView *)sg_shaderCanvas;
- (CAGradientLayer *)sg_shaderFade;
- (NSArray<SGPortLine *> *)sg_shaderLines:(SGPortShader *)shader device:(id<MTLDevice>)device frame:(SGPortFrame *)frame;
- (void)sg_restoreWords;
@end
