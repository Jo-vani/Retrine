#pragma once
#import "Core/SGLocalize.h"

static inline NSString *SGRHomeGreeting(void) {
    NSInteger hour = [NSCalendar.currentCalendar component:NSCalendarUnitHour fromDate:NSDate.date];
    if (hour >= 5 && hour < 12) return SGL(@"home.welcome.morning", @"Good morning");
    if (hour >= 12 && hour < 17) return SGL(@"home.welcome.afternoon", @"Good afternoon");
    if (hour >= 17 && hour < 22) return SGL(@"home.welcome.evening", @"Good evening");
    return SGL(@"home.welcome.back", @"Welcome back");
}

static inline BOOL SGRHomeIsMediaType(NSString *name) {
    if (!name.length) return NO;
    static NSSet *kinds;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        kinds = [NSSet setWithArray:@[@"album", @"single", @"playlist", @"ep",
            SGL(@"settings.pixie.category.album", @"Album").lowercaseString,
            SGL(@"settings.pixie.category.single", @"Single").lowercaseString,
            SGL(@"settings.pixie.category.playlist", @"Playlist").lowercaseString]];
    });
    return [kinds containsObject:name.lowercaseString];
}

static inline NSString *SGRHomeSleeveCaption(NSString **title, NSString **detail, BOOL showType) {
    NSString *lead = *title, *second = *detail;
    NSString *kind = nil;
    if (second.length && SGRHomeIsMediaType(lead)) {
        kind = lead;
        NSRange dash = [second rangeOfString:@" – " options:NSBackwardsSearch];
        lead = dash.location == NSNotFound ? second : [second substringToIndex:dash.location];
        second = dash.location == NSNotFound ? nil : [second substringFromIndex:NSMaxRange(dash)];
    } else if (showType && second.length) {
        NSRange dot = [second rangeOfString:@" • "];
        if (dot.location != NSNotFound && SGRHomeIsMediaType([second substringToIndex:dot.location])) {
            kind = [second substringToIndex:dot.location];
            second = [second substringFromIndex:NSMaxRange(dot)];
        }
    }
    *title = lead;
    *detail = second;
    return kind;
}
