#import <objc/runtime.h>
#import "Core/SGLocalize.h"
#import "../harness-fail.h"

static NSUInteger sg_dictAllocs;
static IMP sg_origDict;
static id sg_countedDict(id self, SEL _cmd) {
    sg_dictAllocs++;
    return ((id (*)(id, SEL))sg_origDict)(self, _cmd);
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        HARNESS_CHECK(argc == 4);
        NSString *choice = @(argv[1]);
        NSMutableDictionary *defaults = [@{@"AppleLanguages": @[@(argv[3])]} mutableCopy];
        if (![choice isEqualToString:@"absent"]) defaults[SGKeyLanguage] = @([choice integerValue]);
        [NSUserDefaults.standardUserDefaults setVolatileDomain:defaults forName:NSArgumentDomain];
        NSString *language = @(argv[2]);
        NSString *expected = @{@"en": @"Cancel", @"ko": @"취소", @"es": @"Cancelar",
                               @"vi": @"Hủy", @"ru": @"Отмена", @"zh-Hans": @"取消", @"cs": @"Zrušit",
                               @"uk": @"Скасувати", @"pl": @"Anuluj", @"it": @"Annulla"}[language];
        HARNESS_CHECK([SGLanguage() isEqualToString:language]);
        HARNESS_CHECK([SGL(@"common.cancel", @"Cancel") isEqualToString:expected]);
        // A preference change waits for the next process, rather than mixing languages mid-launch.
        defaults[SGKeyLanguage] = @1;
        [NSUserDefaults.standardUserDefaults setVolatileDomain:defaults forName:NSArgumentDomain];
        HARNESS_CHECK([SGL(@"common.cancel", @"Cancel") isEqualToString:expected]);
        HARNESS_CHECK([SGL(@"harness.missing", @"English fallback") isEqualToString:@"English fallback"]);

        if ([SGLanguage() isEqualToString:@"ko"]) {
            // Format validation is keyed by both (key, english) and caches both pass and fail.
            NSString *usageKey = @"settings.mod.storage.logos.usage";
            NSString *koUsage = @"아티스트 %lu명 · %@";
            for (int i = 0; i < 3; i++) {
                HARNESS_CHECK([SGL(usageKey, @"Artists: %lu · %@") isEqualToString:koUsage]);
                HARNESS_CHECK([SGL(usageKey, @"%2$@ · %1$lu") isEqualToString:koUsage]);
                HARNESS_CHECK([SGL(usageKey, @"Artists: %d") isEqualToString:@"Artists: %d"]);
            }
            // Formatted outputs reflect each call's own arguments.
            NSString *first = [NSString stringWithFormat:SGL(usageKey, @"Artists: %lu · %@"), 2UL, @"1 MB"];
            NSString *second = [NSString stringWithFormat:SGL(usageKey, @"Artists: %lu · %@"), 5UL, @"9 MB"];
            HARNESS_CHECK([first isEqualToString:@"아티스트 2명 · 1 MB"]);
            HARNESS_CHECK([second isEqualToString:@"아티스트 5명 · 9 MB"]);

            // Width/precision, %%, and star-width mismatches preserve exact validation semantics.
            NSString *runKey = @"settings.audioeffects.status.running_format";
            NSString *koRun = @"%@ kHz에서 실행 중, 부하 %.1f%%";
            HARNESS_CHECK([SGL(runKey, @"Running at %@ kHz, load %.1f%%") isEqualToString:koRun]);
            HARNESS_CHECK([SGL(runKey, @"%@ %05.2f%%") isEqualToString:koRun]);
            HARNESS_CHECK([SGL(runKey, @"%@ %.*f%%") isEqualToString:@"%@ %.*f%%"]);
            HARNESS_CHECK([SGL(@"player.speed_pitch.reverb_value", @"%02ld%%") isEqualToString:@"%02ld%%"]);

            // More than 16 distinct English formats for one key all validate and remain cached.
            NSMutableArray<NSString *> *validFormats = [NSMutableArray array];
            NSMutableArray<NSString *> *invalidFormats = [NSMutableArray array];
            for (int i = 0; i < 20; i++) {
                NSString *okFmt = [NSString stringWithFormat:@"V%d: %%lu · %%@", i];
                NSString *badFmt = [NSString stringWithFormat:@"B%d: %%d", i];
                [validFormats addObject:okFmt];
                [invalidFormats addObject:badFmt];
                HARNESS_CHECK([SGL(usageKey, okFmt) isEqualToString:koUsage]);
                HARNESS_CHECK([SGL(usageKey, badFmt) isEqualToString:badFmt]);
            }
            Method dictMethod = class_getClassMethod(NSMutableDictionary.class, @selector(dictionary));
            sg_dictAllocs = 0;
            sg_origDict = method_setImplementation(dictMethod, (IMP)sg_countedDict);
            for (NSUInteger i = 0; i < validFormats.count; i++) {
                HARNESS_CHECK([SGL(usageKey, validFormats[i]) isEqualToString:koUsage]);
                HARNESS_CHECK([SGL(usageKey, invalidFormats[i]) isEqualToString:invalidFormats[i]]);
            }
            method_setImplementation(dictMethod, sg_origDict);
            HARNESS_CHECK(sg_dictAllocs == 0);

            dispatch_apply(64, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^(size_t idx) {
                if (idx % 2 == 0) {
                    HARNESS_CHECK([SGL(usageKey, @"Artists: %lu · %@") isEqualToString:koUsage]);
                } else {
                    HARNESS_CHECK([SGL(usageKey, @"Artists: %d") isEqualToString:@"Artists: %d"]);
                }
            });
        }
        NSLog(@"[harness] language %@ system %s -> %@ PASS", choice, argv[3], language);
    }
    return 0;
}
