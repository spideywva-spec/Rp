#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "BRRuntime.h"
#import "BRSettings.h"

static BRGameSnapshotProvider BRSnapshotProvider = nil;

extern "C" void BRSetGameSnapshotProvider(BRGameSnapshotProvider provider) {
    BRSnapshotProvider = provider;
}

extern "C" BRGameSnapshot BRGetGameSnapshot(void) {
    if (BRSnapshotProvider) return BRSnapshotProvider();
    BRGameSnapshot snapshot = {};
    snapshot.pingValid = false;
    snapshot.entityCount = 0;
    return snapshot;
}

extern "C" bool BRHasGameSnapshotProvider(void) {
    return BRSnapshotProvider != nil;
}

@interface BRVisualHUD : UIView
@property(nonatomic, strong) CADisplayLink *displayLink;
@property(nonatomic, assign) NSInteger frameCount;
@property(nonatomic, assign) CFAbsoluteTime fpsStart;
@property(nonatomic, assign) NSInteger measuredFPS;
@property(nonatomic, assign) CFAbsoluteTime sessionStart;
@end

@implementation BRVisualHUD
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = UIColor.clearColor;
        self.userInteractionEnabled = NO;
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        self.fpsStart = CFAbsoluteTimeGetCurrent();
        self.sessionStart = self.fpsStart;
        UIDevice.currentDevice.batteryMonitoringEnabled = YES;
        self.displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick)];
        [self.displayLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    }
    return self;
}
- (void)tick {
    self.frameCount++;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    if (now-self.fpsStart >= 1) {
        self.measuredFPS = lrint(self.frameCount/(now-self.fpsStart));
        self.frameCount = 0;
        self.fpsStart = now;
        [self setNeedsDisplay];
    } else {
        [self setNeedsDisplay];
    }
}
- (void)drawRect:(CGRect)rect {
    CGContextRef c = UIGraphicsGetCurrentContext();
    if (!c) return;
    BRSettings *settings = [BRSettings shared];
    BOOL showCenterDot = [settings optionEnabledForKey:@"centerDot" defaultValue:YES];
    BOOL showHorizontal = [settings optionEnabledForKey:@"horizontalArms" defaultValue:YES];
    BOOL showVertical = [settings optionEnabledForKey:@"verticalArms" defaultValue:YES];
    BOOL filledFOV = [settings optionEnabledForKey:@"filledFOV" defaultValue:NO];
    BOOL safeGuides = [settings optionEnabledForKey:@"safeAreaGuides" defaultValue:NO];
    BOOL thirdsGrid = [settings optionEnabledForKey:@"thirdsGrid" defaultValue:NO];
    BOOL screenFrame = [settings optionEnabledForKey:@"screenFrame" defaultValue:NO];
    BOOL showClock = [settings optionEnabledForKey:@"showClock" defaultValue:NO];
    BOOL showBattery = [settings optionEnabledForKey:@"showBattery" defaultValue:NO];
    BOOL showSession = [settings optionEnabledForKey:@"showSessionTime" defaultValue:NO];
    BOOL showUptime = [settings optionEnabledForKey:@"showUptime" defaultValue:NO];
    BOOL showBuild = [settings optionEnabledForKey:@"showBuildLabel" defaultValue:YES];
    if (!settings.showFOV && !settings.showReticle && !settings.showFPS && !settings.showPing &&
        !settings.playerESP && !settings.vehicleESP && !settings.itemESP &&
        !safeGuides && !thirdsGrid && !screenFrame && !showClock && !showBattery &&
        !showSession && !showUptime && !showBuild) return;
    CGFloat w = CGRectGetWidth(self.bounds), h = CGRectGetHeight(self.bounds);
    CGPoint center = CGPointMake(w * 0.5, h * 0.5);
    UIColor *mint = [UIColor colorWithRed:0.18 green:1.0 blue:0.72 alpha:settings.menuOpacity];
    CGContextSetStrokeColorWithColor(c, mint.CGColor);
    CGContextSetLineWidth(c, 1.6);
    if (settings.showFOV) {
        if (filledFOV) {
            CGContextSetFillColorWithColor(c, [mint colorWithAlphaComponent:0.08].CGColor);
            CGContextFillEllipseInRect(c, CGRectMake(center.x-settings.aimFOV, center.y-settings.aimFOV,
                                                     settings.aimFOV*2, settings.aimFOV*2));
            CGContextSetStrokeColorWithColor(c, mint.CGColor);
        }
        CGContextAddEllipseInRect(c, CGRectMake(center.x-settings.aimFOV, center.y-settings.aimFOV,
                                                settings.aimFOV*2, settings.aimFOV*2));
        CGContextStrokePath(c);
    }
    if (settings.showReticle) {
        CGFloat gap = 5, arm = 11;
        if (showHorizontal) {
            CGContextMoveToPoint(c, center.x-gap-arm, center.y);
            CGContextAddLineToPoint(c, center.x-gap, center.y);
            CGContextMoveToPoint(c, center.x+gap, center.y);
            CGContextAddLineToPoint(c, center.x+gap+arm, center.y);
        }
        if (showVertical) {
            CGContextMoveToPoint(c, center.x, center.y-gap-arm);
            CGContextAddLineToPoint(c, center.x, center.y-gap);
            CGContextMoveToPoint(c, center.x, center.y+gap);
            CGContextAddLineToPoint(c, center.x, center.y+gap+arm);
        }
        CGContextStrokePath(c);
    }
    if (showCenterDot) {
        CGContextSetFillColorWithColor(c, mint.CGColor);
        CGContextFillEllipseInRect(c, CGRectMake(center.x-1.5, center.y-1.5, 3, 3));
    }
    if (screenFrame) {
        CGContextStrokeRect(c, CGRectInset(self.bounds, 8, 8));
    }
    if (thirdsGrid || safeGuides) {
        CGContextSetLineWidth(c, 0.7);
        if (thirdsGrid) {
            for (int i=1;i<=2;i++) {
                CGFloat x=w*i/3.0, y=h*i/3.0;
                CGContextMoveToPoint(c,x,0); CGContextAddLineToPoint(c,x,h);
                CGContextMoveToPoint(c,0,y); CGContextAddLineToPoint(c,w,y);
            }
        }
        if (safeGuides) {
            CGRect safe = UIEdgeInsetsInsetRect(self.bounds, self.safeAreaInsets);
            CGContextStrokeRect(c,safe);
        }
        CGContextStrokePath(c);
    }

    NSMutableString *status = [NSMutableString stringWithString:@"BR"];
    if (showBuild) {
        NSString *version = NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"] ?: @"";
        [status appendFormat:@"  %@", version.length ? version : @"iOS"];
    }
    if (settings.showFPS) [status appendFormat:@"  FPS %ld", (long)self.measuredFPS];
    BRGameSnapshot snapshot = BRGetGameSnapshot();
    if (settings.showPing) {
        [status appendString:snapshot.pingValid ? [NSString stringWithFormat:@"  PING %.0f", snapshot.pingMilliseconds] : @"  PING --"];
    }
    if (showClock) {
        NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
        formatter.dateFormat = @"HH:mm";
        [status appendFormat:@"  %@", [formatter stringFromDate:NSDate.date]];
    }
    if (showBattery) {
        float level = UIDevice.currentDevice.batteryLevel;
        [status appendFormat:@"  BAT %@", level < 0 ? @"--" : [NSString stringWithFormat:@"%.0f%%", level*100]];
    }
    if (showSession) {
        NSInteger seconds = (NSInteger)(CFAbsoluteTimeGetCurrent()-self.sessionStart);
        [status appendFormat:@"  SESSION %02ld:%02ld", (long)(seconds/60), (long)(seconds%60)];
    }
    if (showUptime) {
        NSInteger seconds = (NSInteger)NSProcessInfo.processInfo.systemUptime;
        [status appendFormat:@"  UP %02ld:%02ld", (long)(seconds/3600), (long)((seconds/60)%60)];
    }
    NSDictionary *attrs = @{NSFontAttributeName:[UIFont monospacedDigitSystemFontOfSize:11 weight:UIFontWeightBold],
                            NSForegroundColorAttributeName:mint};
    [status drawInRect:CGRectMake(18,18,w-36,34) withAttributes:attrs];

    for (unsigned int i=0; i<snapshot.entityCount; i++) {
        if (!snapshot.entities) break;
        BREntitySnapshot entity = snapshot.entities[i];
        if (!entity.valid) continue;
        if (entity.distanceMeters > settings.drawDistance) continue;
        if (entity.kind == BR_ENTITY_PLAYER && !settings.playerESP) continue;
        if (entity.kind == BR_ENTITY_VEHICLE && !settings.vehicleESP) continue;
        if (entity.kind == BR_ENTITY_ITEM && !settings.itemESP) continue;
        CGPoint p = entity.screenPosition;
        if (!CGRectContainsPoint(CGRectInset(self.bounds,-20,-20),p)) continue;

        CGContextSetStrokeColorWithColor(c, [UIColor colorWithRed:0.2 green:1 blue:0.72 alpha:0.95].CGColor);
        CGFloat boxH = entity.kind == BR_ENTITY_PLAYER ? 54 : 34;
        CGFloat boxW = entity.kind == BR_ENTITY_PLAYER ? 30 : 24;
        if (settings.outlines) CGContextStrokeRect(c, CGRectMake(p.x-boxW/2,p.y-boxH/2,boxW,boxH));
        if (entity.kind == BR_ENTITY_PLAYER && settings.health && entity.health01 >= 0) {
            CGFloat hp = MAX(0,MIN(1,entity.health01));
            CGRect bar = CGRectMake(p.x-boxW/2-5,p.y-boxH/2,3,boxH*hp);
            CGContextSetFillColorWithColor(c, [UIColor colorWithRed:(1-hp) green:hp blue:0.25 alpha:0.95].CGColor);
            CGContextFillRect(c,bar);
        }
        if (entity.kind == BR_ENTITY_PLAYER && settings.skeletons && entity.skeletonValid) {
            static const NSInteger links[][2] = {
                {0,1},{1,2},{2,3},{1,4},{4,5},{5,6},{1,7},{7,8},{8,9},{3,10},{3,11}
            };
            CGContextSetLineWidth(c,1);
            for (NSUInteger n=0;n<sizeof(links)/sizeof(links[0]);n++) {
                NSInteger a=links[n][0], b=links[n][1];
                CGContextMoveToPoint(c,entity.skeletonPoints[a].x,entity.skeletonPoints[a].y);
                CGContextAddLineToPoint(c,entity.skeletonPoints[b].x,entity.skeletonPoints[b].y);
            }
            CGContextStrokePath(c);
        }
        NSMutableString *label = [NSMutableString string];
        if (settings.names && entity.name) [label appendFormat:@"%s",entity.name];
        if (settings.distance) [label appendFormat:@"%@%.0fm", label.length ? @"  " : @"", entity.distanceMeters];
        if (label.length) [label drawAtPoint:CGPointMake(p.x+boxW/2+3,p.y-boxH/2) withAttributes:attrs];
    }
}
@end

// Loader may call this after BRModMenuInstall; this HUD is click-through.
extern "C" void BRVisualHUDInstall(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *window = nil;
        for (UIWindow *candidate in UIApplication.sharedApplication.windows)
            if (candidate.isKeyWindow) { window = candidate; break; }
        if (!window) window = UIApplication.sharedApplication.windows.firstObject;
        if (!window || [window viewWithTag:0x425256]) return;
        BRVisualHUD *hud = [[BRVisualHUD alloc] initWithFrame:window.bounds];
        hud.tag = 0x425256;
        [window addSubview:hud];
    });
}
