#import <Foundation/Foundation.h>
@class SGDJClip;

#define SGKeyVitrineDJElevenVoice @"spotifyglass.vitrineDJ.elevenVoice"
#define SGKeyVitrineDJPhoneVoice @"spotifyglass.vitrineDJ.phoneVoice"
#define SGKeyVitrineDJDailyLimit @"spotifyglass.vitrineDJ.dailyLimit"

BOOL SGDJElevenHasKey(void);
BOOL SGDJElevenStore(NSString *value);
BOOL SGDJElevenForget(void);
NSString *SGDJElevenCredits(void);
void SGDJElevenLoad(void (^done)(NSArray<NSDictionary *> *voices));
void SGDJElevenSpeak(NSString *text, NSString *voice, void (^done)(SGDJClip *));
void SGDJVoicePicker(void);
