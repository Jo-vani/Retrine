#import <UIKit/UIKit.h>

#define SGKeyFanartLogos @"spotifyglass.redesign.artist.fanartLogos"
#define SGFanartKeyDidChange @"spotifyglass.fanart.keyChanged"
NSString *SGFanartProjectKey(void);
NSString *SGFanartKey(void);
BOOL SGFanartHasPersonalKey(void);
BOOL SGFanartValidKey(NSString *key);
BOOL SGFanartSaveKey(NSString *key);
void SGFanartLogo(NSString *artistURI, void (^done)(UIImage *image, BOOL definitive));
