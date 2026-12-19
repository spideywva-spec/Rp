#import <UIKit/UIKit.h>
#import "BRRuntime.h"

static void BRInstallOverlays(void) {
    BRModMenuInstall();
    BRVisualHUDInstall();
}

__attribute__((constructor))
static void BRModConstructor(void) {
    if (NSThread.isMainThread) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.5*NSEC_PER_SEC)),
                       dispatch_get_main_queue(),^{ BRInstallOverlays(); });
    } else {
        dispatch_async(dispatch_get_main_queue(),^{
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.5*NSEC_PER_SEC)),
                           dispatch_get_main_queue(),^{ BRInstallOverlays(); });
        });
    }
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidFinishLaunchingNotification
                                                       object:nil queue:NSOperationQueue.mainQueue
                                                   usingBlock:^(NSNotification *notification) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(1.0*NSEC_PER_SEC)),
                       dispatch_get_main_queue(),^{ BRInstallOverlays(); });
    }];
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                       object:nil queue:NSOperationQueue.mainQueue
                                                   usingBlock:^(NSNotification *notification) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.25*NSEC_PER_SEC)),
                       dispatch_get_main_queue(),^{ BRInstallOverlays(); });
    }];
}
