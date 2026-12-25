#import "SGLocalize.h"
#import <os/lock.h>

static NSString *const kBundleName = @"Retrine.bundle";

NSBundle *SGResourceBundle(void) {
    NSMutableArray<NSString *> *paths = [NSMutableArray array];
    NSString *inApp = [NSBundle.mainBundle pathForResource:kBundleName ofType:nil];
    if (inApp) [paths addObject:inApp];
    [paths addObject:[@"/var/jb/Library/Application Support" stringByAppendingPathComponent:kBundleName]];
    [paths addObject:[@"/Library/Application Support" stringByAppendingPathComponent:kBundleName]];
    for (NSString *path in paths) {
        NSBundle *bundle = [NSBundle bundleWithPath:path];
        if (bundle) return bundle;
    }
    return nil;
}

// Spotify's own language, which iOS picks from the languages Spotify has and the one set for it in Settings. An app
// with one localization (a harness) has no such choice, so the user's first language stands in for it.
static NSString *appLanguage(void) {
    NSBundle *main = NSBundle.mainBundle;
    if (main.localizations.count > 1) {
        NSString *language = main.preferredLocalizations.firstObject;
        if (language.length) return language;
    }
    return NSLocale.preferredLanguages.firstObject ?: @"en";
}

// The bundle's localization for that language: the identifier itself (zh-Hans), then language and script, then the
// language code alone (ko for ko-KR). Nothing matching means English.
static NSString *matchLanguage(NSString *wanted, NSArray<NSString *> *available) {
    NSString *normal = [wanted stringByReplacingOccurrencesOfString:@"_" withString:@"-"];
    if ([available containsObject:normal]) return normal;
    NSDictionary<NSString *, NSString *> *parts = [NSLocale componentsFromLocaleIdentifier:normal];
    NSString *code = parts[NSLocaleLanguageCode], *script = parts[NSLocaleScriptCode];
    if (code.length && script.length) {
        NSString *withScript = [NSString stringWithFormat:@"%@-%@", code, script];
        if ([available containsObject:withScript]) return withScript;
    }
    if ([code isEqualToString:@"zh"] && !script.length && [available containsObject:@"zh-Hans"]) {
        NSString *region = parts[NSLocaleCountryCode];
        if (!region.length || [@[@"CN", @"SG", @"MY"] containsObject:region]) return @"zh-Hans";
    }
    if (code.length && [available containsObject:code]) return code;
    return @"en";
}

// What each argument of a format string is read as, by its position: the length modifier and conversion ("@", "ld",
// "llu", ".1f" -> "f"), and "*" for a width or precision read from the arguments. A translation is used only when it
// reads the same arguments as the same types as the English, so it may reorder them with positions (%2$@) but never
// read one the English does not pass. Two reads of one position as different types give nil, which matches nothing.
// A % followed by anything else, a space included, is text ("100% of"). scripts/check-strings.py reads them the same way.
static NSDictionary<NSNumber *, NSString *> *specifiers(NSString *format) {
    NSMutableDictionary<NSNumber *, NSString *> *found = [NSMutableDictionary dictionary];
    NSInteger next = 1;
    NSUInteger length = format.length;
    BOOL (^read)(NSInteger, NSString *) = ^BOOL(NSInteger position, NSString *type) {
        NSString *before = found[@(position)];
        if (before && ![before isEqualToString:type]) return NO;
        found[@(position)] = type;
        return YES;
    };
    for (NSUInteger i = 0; i < length; i++) {
        if ([format characterAtIndex:i] != '%') continue;
        NSUInteger j = i + 1;
        if (j < length && [format characterAtIndex:j] == '%') { i = j; continue; }
        NSInteger position = 0;
        NSUInteger digits = j;
        while (digits < length && [format characterAtIndex:digits] >= '0' && [format characterAtIndex:digits] <= '9') {
            position = position * 10 + ([format characterAtIndex:digits] - '0');
            digits++;
        }
        if (digits > j && digits < length && [format characterAtIndex:digits] == '$') j = digits + 1;
        else position = 0;
        NSInteger stars = 0;
        while (j < length && [format characterAtIndex:j] < 128 && strchr("0123456789.-+#*", [format characterAtIndex:j])) {
            if ([format characterAtIndex:j] == '*') stars++;
            j++;
        }
        NSUInteger start = j;
        while (j < length && [format characterAtIndex:j] < 128 && strchr("hlqLzjt", [format characterAtIndex:j])) j++;
        if (j >= length) continue;
        unichar conversion = [format characterAtIndex:j];
        if (conversion >= 128 || !strchr("@dDiuUxXoOfFeEgGaAcCsSp", conversion)) continue;
        if (!position) {
            for (NSInteger s = 0; s < stars; s++) if (!read(next++, @"*")) return nil;
        } else if (stars) {
            return nil;   // a positional conversion with a * width: nothing here uses one, so it is never trusted
        }
        if (!read(position ?: next, [format substringWithRange:NSMakeRange(start, j + 1 - start)])) return nil;
        next = (position ?: next) + 1;
        i = j;
    }
    return found;
}

static NSString *sg_language = @"en";
static NSDictionary<NSString *, NSString *> *sg_table;
static os_unfair_lock sg_validationLock = OS_UNFAIR_LOCK_INIT;
static NSMutableDictionary<NSString *, NSMutableDictionary<NSString *, NSNumber *> *> *sg_validated;

static void load(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSInteger choice = [NSUserDefaults.standardUserDefaults integerForKey:SGKeyLanguage];
        NSArray<NSString *> *languages = @[@"en", @"ko", @"es", @"vi", @"ru", @"zh-Hans", @"cs", @"uk", @"pl", @"it"];
        NSString *wanted = choice > 0 && (NSUInteger)choice <= languages.count ? languages[choice - 1] : appLanguage();
        if ([wanted isEqualToString:@"en"]) return;
        NSBundle *bundle = SGResourceBundle();
        if (!bundle) return;
        NSString *language = matchLanguage(wanted, bundle.localizations);
        if ([language isEqualToString:@"en"]) return;
        NSString *path = [bundle pathForResource:@"Localizable" ofType:@"strings" inDirectory:nil forLocalization:language];
        NSDictionary *table = path ? [NSDictionary dictionaryWithContentsOfFile:path] : nil;
        if (![table isKindOfClass:NSDictionary.class] || !table.count) return;
        sg_validated = [NSMutableDictionary dictionary];
        sg_table = table;
        sg_language = language;
    });
}

NSString *SGL(NSString *key, NSString *english) {
    load();
    if (!sg_table || !key) return english;
    id text = sg_table[key];
    if (![text isKindOfClass:NSString.class] || ![text length]) return english;
    if (!english || [english rangeOfString:@"%"].location != NSNotFound || [text rangeOfString:@"%"].location != NSNotFound) {
        NSString *englishKey = english ?: @"";
        os_unfair_lock_lock(&sg_validationLock);
        NSNumber *cached = sg_validated[key][englishKey];
        os_unfair_lock_unlock(&sg_validationLock);
        BOOL valid;
        if (cached) {
            valid = cached.boolValue;
        } else {
            NSDictionary *wanted = specifiers(english), *read = specifiers(text);
            valid = wanted && read && [wanted isEqualToDictionary:read];
            os_unfair_lock_lock(&sg_validationLock);
            NSMutableDictionary<NSString *, NSNumber *> *byEnglish = sg_validated[key];
            if (!byEnglish) {
                byEnglish = [NSMutableDictionary dictionaryWithCapacity:1];
                sg_validated[key] = byEnglish;
            }
            byEnglish[englishKey] = @(valid);
            os_unfair_lock_unlock(&sg_validationLock);
        }
        if (!valid) return english;
    }
    return text;
}

NSString *SGLanguage(void) {
    load();
    return sg_language;
}
