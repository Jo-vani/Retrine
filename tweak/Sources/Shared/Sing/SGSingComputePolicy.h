#pragma once
#include <string.h>

typedef enum { SGSingStandard, SGSingForegroundGPU, SGSingCPUOnly } SGSingDeviceRoute;

static inline SGSingDeviceRoute SGSingRouteForMachine(const char *machine) {
    if (!machine || !*machine) return SGSingCPUOnly;
    // Avoid the Neural Engine on iPhone 14 Pro, including prewarming.
    return strcmp(machine, "iPhone15,2") == 0 ? SGSingForegroundGPU : SGSingStandard;
}

#ifdef __OBJC__
#import <Foundation/Foundation.h>
#import <sys/utsname.h>
static inline SGSingDeviceRoute SGSingDevicePolicy(void) {
    static SGSingDeviceRoute route;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        struct utsname system;
        route = SGSingRouteForMachine(uname(&system) == 0 ? system.machine : NULL);
    });
    return route;
}
#endif
