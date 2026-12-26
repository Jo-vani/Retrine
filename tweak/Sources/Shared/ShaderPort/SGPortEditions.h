#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

BOOL SGPortIsEdition(NSString *layout);
CGImageRef SGPortPrintSleeve(CGImageRef image, BOOL news) CF_RETURNS_RETAINED;
