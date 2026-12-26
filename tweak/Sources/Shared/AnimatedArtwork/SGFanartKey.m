#import "SGFanart.h"
#import "Core/SGKeychain.h"
#import "Core/SGLocalize.h"

NSString *SGFanartProjectKey(void) {
    static NSString *project;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSURL *url = [SGResourceBundle() URLForResource:@"FanartProject" withExtension:@"txt"];
        if (!url) return;
        NSString *value = [NSString stringWithContentsOfURL:url encoding:NSASCIIStringEncoding error:nil];
        if (value.length == 32 && ![value rangeOfString:@"[^0-9a-fA-F]" options:NSRegularExpressionSearch].length)
            project = value;
    });
    return project;
}

static NSString *const service = @"Retrine.FanartTV";
static NSString *const account = @"client-key";

BOOL SGFanartValidKey(NSString *key) {
    return key.length >= 16 && key.length <= 256 &&
        ![key rangeOfString:@"[^A-Za-z0-9._-]" options:NSRegularExpressionSearch].length;
}

NSString *SGFanartKey(void) {
    NSString *key = SGKeychainRead(service, account);
    return SGFanartValidKey(key) ? key : nil;
}

// Settings polls visible rows. Keep only the presence flag between ticks.
static NSNumber *configured;
BOOL SGFanartHasPersonalKey(void) {
    if (!configured) configured = @(SGFanartKey() != nil);
    return configured.boolValue;
}

BOOL SGFanartSaveKey(NSString *key) {
    if (key && !SGFanartValidKey(key)) return NO;
    if (SGKeychainStore(service, account, key) != errSecSuccess) return NO;
    configured = @(key != nil);
    [NSNotificationCenter.defaultCenter postNotificationName:SGFanartKeyDidChange object:nil];
    return YES;
}
