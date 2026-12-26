#import <Foundation/Foundation.h>

NSString *SGDJTasteFileName(NSUUID *identity);
NSDictionary *SGDJTasteFileRead(NSURL *file, NSString *account);
BOOL SGDJTasteFileWrite(NSURL *folder, NSUUID *identity, NSDictionary *memory, BOOL create, BOOL (^current)(void));
