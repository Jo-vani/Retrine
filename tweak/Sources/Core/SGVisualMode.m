#import "SGVisualMode.h"
#import "SGUIMode.h"

// Match the layout hooks' launch snapshot. A pending restart must never give
// newly mounted cells a different palette from the bars already on screen.
static SGVisualMode sg_modeAtLaunch;

__attribute__((constructor)) static void sg_captureVisualMode(void) {
    id value = [NSUserDefaults.standardUserDefaults objectForKey:SGKeyVisualMode];
    if (![value isKindOfClass:NSNumber.class] || CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID()) return;
    NSInteger index = [value integerValue];
    if (index > SGModeNormal && index < SGModeCount && [value doubleValue] == index && SGRedesignedUI())
        sg_modeAtLaunch = (SGVisualMode)index;
}

SGVisualMode SGCurrentVisualMode(void) { return sg_modeAtLaunch; }
