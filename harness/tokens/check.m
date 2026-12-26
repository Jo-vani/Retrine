#import "../harness-fail.h"
#import "Redesigned/Kit/SGRTokens.h"

NSInteger SGInt(NSString *key, NSInteger fallback) { return fallback; }
BOOL SGEnabled(NSString *key) { return YES; }
UIColor *SGRAccentColor(void) { return nil; }

int main(void) {
    @autoreleasepool {
        HARNESS_CHECK(SGRSquareCoverSide(320) == 184 && SGRSquareCoverTop(320) == 114);
        HARNESS_CHECK(SGRSquareCoverSide(440) == 304 && SGRSquareCoverTop(440) == 114);
        HARNESS_CHECK(SGRSquareCoverSide(744) == 304 && SGRSquareCoverTop(744) == 68);
        HARNESS_CHECK(SGRSpotifyCoverSide(402) == 242 && SGRSpotifyCoverSide(834) == 287);
        puts("PASS square and drawn covers");
    }
    return 0;
}
