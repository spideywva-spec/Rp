#import <UIKit/UIKit.h>
#import "BRRuntime.h"

static const NSInteger BRLoaderRetryLimit = 40;
static NSInteger BRLoaderRetryCount = 0;
static BOOL BRLoaderRetryScheduled = NO;

static NSArray<UIWindow *> *BRVisibleWindows(void) {
    NSMutableArray<UIWindow *> *windows = [NSMutableArray array];
    UIApplication *application = UIApplication.sharedApplication;

    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in application.connectedScenes) {
            if (scene.activationState != UISceneActivationStateForegroundActive &&
                scene.activationState != UISceneActivationStateForegroundInactive) continue;
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *window in ((UIWindowScene *)scene).windows) {
                if (window && !window.hidden && window.alpha > 0.01 &&
                    ![windows containsObject:window]) [windows addObject:window];
            }
        }
    }

    // Compatibility fallback for apps that still expose their windows through
    // UIApplication (and for early launch, before a UIWindowScene is active).
    for (UIWindow *window in application.windows) {
        if (window && !window.hidden && window.alpha > 0.01 &&
            ![windows containsObject:window]) [windows addObject:window];
    }
    return windows;
}

static void BRInstallOverlaysInWindow(UIWindow *window) {
    if (!window || window.hidden || window.alpha <= 0.01) return;

    // Each overlay uses its own stable tag, so retrying after scene changes
    // cannot stack duplicate menu/HUD views on the same game window.
    if (![window viewWithTag:0x425256]) {
        BRVisualHUDInstall();
    }
    if (![window viewWithTag:0x42524D]) {
        BRModMenuInstall();
    }
}

static BOOL BRInstallOverlays(void) {
    NSArray<UIWindow *> *windows = BRVisibleWindows();
    BOOL installed = NO;
    for (UIWindow *window in windows) {
        BRInstallOverlaysInWindow(window);
        if ([window viewWithTag:0x42524D] || [window viewWithTag:0x425256]) installed = YES;
    }
    return installed;
}

static void BRScheduleInstallRetry(void) {
    if (BRLoaderRetryScheduled || BRLoaderRetryCount >= BRLoaderRetryLimit) return;
    BRLoaderRetryScheduled = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        BRLoaderRetryScheduled = NO;
        BRLoaderRetryCount++;
        if (!BRInstallOverlays()) BRScheduleInstallRetry();
    });
}

__attribute__((constructor))
static void BRModConstructor(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        // BrBase creates its rendering/game window asynchronously. Retry for up
        // to 20 seconds rather than assuming a fixed 500 ms launch delay.
        if (!BRInstallOverlays()) BRScheduleInstallRetry();
    });

    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserverForName:UIApplicationDidFinishLaunchingNotification
                       object:nil queue:NSOperationQueue.mainQueue
                   usingBlock:^(__unused NSNotification *notification) {
        BRLoaderRetryCount = 0;
        if (!BRInstallOverlays()) BRScheduleInstallRetry();
    }];
    [center addObserverForName:UIApplicationDidBecomeActiveNotification
                       object:nil queue:NSOperationQueue.mainQueue
                   usingBlock:^(__unused NSNotification *notification) {
        BRLoaderRetryCount = 0;
        if (!BRInstallOverlays()) BRScheduleInstallRetry();
    }];
    if (@available(iOS 13.0, *)) {
        [center addObserverForName:UISceneDidActivateNotification
                           object:nil queue:NSOperationQueue.mainQueue
                       usingBlock:^(__unused NSNotification *notification) {
            BRLoaderRetryCount = 0;
            if (!BRInstallOverlays()) BRScheduleInstallRetry();
        }];
    }
}
