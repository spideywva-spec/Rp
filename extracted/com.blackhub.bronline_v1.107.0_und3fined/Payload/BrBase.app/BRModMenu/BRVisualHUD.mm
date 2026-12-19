// BRVisualHUD.mm — native visual-only HUD for BrBase.app
// Compile together with BRModMenu.mm into a loader/tweak. No web UI.
// Draws screen-space reticle/FOV/radar decorations only; it does not read live
// player coordinates or claim ESP data without game-engine integration.
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

@interface BRVisualHUD : UIView
@property(nonatomic, assign) BOOL showReticle;
@property(nonatomic, assign) BOOL showFOV;
@property(nonatomic, assign) BOOL showRadar;
@property(nonatomic, assign) CGFloat fovRadius;
@property(nonatomic, assign) CGFloat opacity;
@end

@implementation BRVisualHUD
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = UIColor.clearColor;
        self.userInteractionEnabled = NO; // let game touch controls pass through
        self.showReticle = YES;
        self.showFOV = YES;
        self.showRadar = NO;
        self.fovRadius = 115.0;
        self.opacity = 0.82;
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    }
    return self;
}
- (void)drawRect:(CGRect)rect {
    CGContextRef c = UIGraphicsGetCurrentContext();
    if (!c) return;
    CGFloat w = CGRectGetWidth(self.bounds), h = CGRectGetHeight(self.bounds);
    CGPoint center = CGPointMake(w * 0.5, h * 0.5);
    UIColor *mint = [UIColor colorWithRed:0.18 green:1.0 blue:0.72 alpha:self.opacity];
    CGContextSetStrokeColorWithColor(c, mint.CGColor);
    CGContextSetLineWidth(c, 1.6);
    if (self.showFOV) {
        CGContextAddEllipseInRect(c, CGRectMake(center.x-self.fovRadius, center.y-self.fovRadius,
                                                self.fovRadius*2, self.fovRadius*2));
        CGContextStrokePath(c);
    }
    if (self.showReticle) {
        CGFloat gap = 5, arm = 11;
        CGContextMoveToPoint(c, center.x-gap-arm, center.y);
        CGContextAddLineToPoint(c, center.x-gap, center.y);
        CGContextMoveToPoint(c, center.x+gap, center.y);
        CGContextAddLineToPoint(c, center.x+gap+arm, center.y);
        CGContextMoveToPoint(c, center.x, center.y-gap-arm);
        CGContextAddLineToPoint(c, center.x, center.y-gap);
        CGContextMoveToPoint(c, center.x, center.y+gap);
        CGContextAddLineToPoint(c, center.x, center.y+gap+arm);
        CGContextStrokePath(c);
        CGContextFillEllipseInRect(c, CGRectMake(center.x-1.5, center.y-1.5, 3, 3));
    }
    if (self.showRadar) {
        CGFloat r = 42;
        CGRect radar = CGRectMake(w-18-r*2, 18, r*2, r*2);
        CGContextSetFillColorWithColor(c, [UIColor colorWithWhite:0 alpha:0.45].CGColor);
        CGContextFillEllipseInRect(c, radar);
        CGContextSetStrokeColorWithColor(c, mint.CGColor);
        CGContextStrokeEllipseInRect(c, radar);
        CGContextMoveToPoint(c, CGRectGetMidX(radar), CGRectGetMinY(radar));
        CGContextAddLineToPoint(c, CGRectGetMidX(radar), CGRectGetMaxY(radar));
        CGContextMoveToPoint(c, CGRectGetMinX(radar), CGRectGetMidY(radar));
        CGContextAddLineToPoint(c, CGRectGetMaxX(radar), CGRectGetMidY(radar));
        CGContextStrokePath(c);
        CGContextFillEllipseInRect(c, CGRectMake(CGRectGetMidX(radar)-3, CGRectGetMidY(radar)-3, 6, 6));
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
