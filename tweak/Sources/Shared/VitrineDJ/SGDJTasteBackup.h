#import <UIKit/UIKit.h>
@class SGModRow;

SGModRow *SGDJBackupRow(UIViewController *owner, dispatch_block_t reload);
void SGDJBackupResume(void);
void SGDJBackupFlush(void);
