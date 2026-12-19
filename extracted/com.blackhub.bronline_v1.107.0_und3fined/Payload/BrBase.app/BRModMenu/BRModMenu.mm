#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import "BRRuntime.h"
#import "BRSettings.h"

static NSString *const BRSettingsKeyPrefix = @"BRNativeMenu.";

@implementation BRSettings
+ (instancetype)shared {
    static BRSettings *settings;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ settings = [[BRSettings alloc] init]; });
    return settings;
}
- (instancetype)init {
    if ((self = [super init])) {
        _aimFOV = 115;
        _aimSmooth = 0.35;
        _drawDistance = 500;
        _menuOpacity = 0.97;
        _sensitivity = 1.0;
        _showReticle = YES;
        _showFOV = YES;
        _showFPS = YES;
        [self load];
    }
    return self;
}
- (void)setValue:(id)value forKey:(NSString *)key {
    [super setValue:value forKey:key];
    [[NSUserDefaults standardUserDefaults] setObject:value forKey:[BRSettingsKeyPrefix stringByAppendingString:key]];
}
- (void)load {
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    NSArray *boolKeys = @[@"aimAssist",@"playerESP",@"health",@"distance",@"names",@"skeletons",@"outlines",@"vehicleESP",@"itemESP",@"showFOV",@"showReticle",@"showFPS",@"showPing"];
    for (NSString *key in boolKeys) {
        NSString *path = [BRSettingsKeyPrefix stringByAppendingString:key];
        if ([d objectForKey:path]) [self setValue:@([d boolForKey:path]) forKey:key];
    }
    NSDictionary *floats = @{@"aimFOV":@(115),@"aimSmooth":@(0.35),@"drawDistance":@(500),@"menuOpacity":@(0.97),@"sensitivity":@(1)};
    [floats enumerateKeysAndObjectsUsingBlock:^(NSString *key, NSNumber *fallback, BOOL *stop) {
        NSString *path = [BRSettingsKeyPrefix stringByAppendingString:key];
        [self setValue:@([d objectForKey:path] ? [d doubleForKey:path] : fallback.doubleValue) forKey:key];
    }];
}
- (void)reset {
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    for (NSString *key in d.dictionaryRepresentation) if ([key hasPrefix:BRSettingsKeyPrefix]) [d removeObjectForKey:key];
    _aimAssist = _playerESP = _health = _distance = _names = _skeletons = _outlines = _vehicleESP = _itemESP = _showPing = NO;
    _showFOV = _showReticle = _showFPS = YES;
    _aimFOV = 115; _aimSmooth = 0.35; _drawDistance = 500; _menuOpacity = 0.97; _sensitivity = 1;
}
@end

@interface BRMenuToggle : UIControl
@property(nonatomic, strong) UILabel *label;
@property(nonatomic, strong) UIView *track;
@property(nonatomic, strong) UIView *knob;
@property(nonatomic, assign) BOOL value;
@end

@implementation BRMenuToggle
- (instancetype)initWithTitle:(NSString *)title {
    if ((self = [super initWithFrame:CGRectMake(0,0,312,42)])) {
        self.backgroundColor = [UIColor colorWithWhite:1 alpha:0.035];
        self.layer.cornerRadius = 10;
        self.label = [[UILabel alloc] initWithFrame:CGRectMake(12,0,230,42)];
        self.label.text = title;
        self.label.textColor = UIColor.whiteColor;
        self.label.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        [self addSubview:self.label];
        self.track = [[UIView alloc] initWithFrame:CGRectMake(264,10,44,22)];
        self.track.layer.cornerRadius = 11;
        [self addSubview:self.track];
        self.knob = [[UIView alloc] initWithFrame:CGRectMake(3,3,16,16)];
        self.knob.backgroundColor = UIColor.whiteColor;
        self.knob.layer.cornerRadius = 8;
        [self.track addSubview:self.knob];
        [self addTarget:self action:@selector(toggle) forControlEvents:UIControlEventTouchUpInside];
    }
    return self;
}
- (void)setValue:(BOOL)value {
    _value = value;
    self.track.backgroundColor = value ? [UIColor colorWithRed:0.15 green:0.92 blue:0.68 alpha:1] :
                                         [UIColor colorWithWhite:1 alpha:0.16];
    self.knob.frame = CGRectMake(value ? 25 : 3,3,16,16);
}
- (void)setEnabled:(BOOL)enabled {
    [super setEnabled:enabled];
    self.alpha = enabled ? 1 : 0.5;
}
- (void)toggle {
    if (!self.enabled) return;
    self.value = !self.value;
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}
@end

@interface BRSliderRow : UIView
@property(nonatomic, strong) UILabel *label;
@property(nonatomic, strong) UISlider *slider;
@property(nonatomic, strong) UILabel *valueLabel;
@end

@implementation BRSliderRow
- (instancetype)initWithTitle:(NSString *)title value:(CGFloat)value minimum:(CGFloat)minimum maximum:(CGFloat)maximum format:(NSString *)format {
    if ((self = [super initWithFrame:CGRectMake(0,0,312,52)])) {
        self.backgroundColor = [UIColor colorWithWhite:1 alpha:0.035];
        self.layer.cornerRadius = 10;
        self.label = [[UILabel alloc] initWithFrame:CGRectMake(12,6,180,18)];
        self.label.text = title;
        self.label.textColor = UIColor.whiteColor;
        self.label.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
        [self addSubview:self.label];
        self.valueLabel = [[UILabel alloc] initWithFrame:CGRectMake(220,6,80,18)];
        self.valueLabel.textAlignment = NSTextAlignmentRight;
        self.valueLabel.textColor = [UIColor colorWithRed:0.2 green:1 blue:0.72 alpha:1];
        self.valueLabel.font = [UIFont monospacedDigitSystemFontOfSize:11 weight:UIFontWeightBold];
        [self addSubview:self.valueLabel];
        self.slider = [[UISlider alloc] initWithFrame:CGRectMake(12,24,288,24)];
        self.slider.minimumValue = minimum;
        self.slider.maximumValue = maximum;
        self.slider.value = value;
        self.slider.tintColor = [UIColor colorWithRed:0.15 green:0.92 blue:0.68 alpha:1];
        objc_setAssociatedObject(self.slider, "BRFormat", format, OBJC_ASSOCIATION_COPY_NONATOMIC);
        [self.slider addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
        [self addSubview:self.slider];
        [self sliderChanged:self.slider];
    }
    return self;
}
- (void)sliderChanged:(UISlider *)slider {
    NSString *format = objc_getAssociatedObject(slider, "BRFormat");
    if ([format isEqualToString:@"percent"]) self.valueLabel.text = [NSString stringWithFormat:@"%.0f%%", slider.value * 100];
    else if ([format isEqualToString:@"degrees"]) self.valueLabel.text = [NSString stringWithFormat:@"%.0f°", slider.value];
    else if ([format isEqualToString:@"meters"]) self.valueLabel.text = [NSString stringWithFormat:@"%.0fm", slider.value];
    else self.valueLabel.text = [NSString stringWithFormat:@"%.2fx", slider.value];
}
@end

@interface BRModMenuView : UIView
@property(nonatomic, strong) UIView *panel;
@property(nonatomic, strong) UIButton *openButton;
@property(nonatomic, strong) UISegmentedControl *tabs;
@property(nonatomic, strong) UIScrollView *scroll;
@property(nonatomic, strong) UIStackView *list;
@property(nonatomic, strong) CADisplayLink *displayLink;
@property(nonatomic, assign) NSInteger frameCount;
@property(nonatomic, assign) CFAbsoluteTime fpsStart;
@property(nonatomic, assign) NSInteger measuredFPS;
@end

@implementation BRModMenuView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.openButton = [UIButton buttonWithType:UIButtonTypeSystem];
        self.openButton.frame = CGRectMake(18,90,52,52);
        self.openButton.backgroundColor = [UIColor colorWithRed:0.08 green:0.12 blue:0.17 alpha:0.96];
        self.openButton.layer.borderColor = [UIColor colorWithRed:0.12 green:0.95 blue:0.7 alpha:1].CGColor;
        self.openButton.layer.borderWidth = 1.5;
        self.openButton.layer.cornerRadius = 26;
        [self.openButton setTitle:@"BR" forState:UIControlStateNormal];
        [self.openButton setTitleColor:[UIColor colorWithRed:0.2 green:1 blue:0.72 alpha:1] forState:UIControlStateNormal];
        self.openButton.titleLabel.font = [UIFont systemFontOfSize:18 weight:UIFontWeightBlack];
        [self.openButton addTarget:self action:@selector(showMenu) forControlEvents:UIControlEventTouchUpInside];
        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragButton:)];
        [self.openButton addGestureRecognizer:pan];
        [self addSubview:self.openButton];

        CGFloat panelWidth = MIN(340, CGRectGetWidth(frame)-36);
        CGFloat panelHeight = MIN(470, CGRectGetHeight(frame)-100);
        self.panel = [[UIView alloc] initWithFrame:CGRectMake((CGRectGetWidth(frame)-panelWidth)/2,50,panelWidth,panelHeight)];
        self.panel.backgroundColor = [UIColor colorWithRed:0.035 green:0.055 blue:0.075 alpha:BRSettings.shared.menuOpacity];
        self.panel.layer.cornerRadius = 18;
        self.panel.layer.borderWidth = 1;
        self.panel.layer.borderColor = [UIColor colorWithRed:0.12 green:0.9 blue:0.68 alpha:0.65].CGColor;
        self.panel.hidden = YES;
        [self addSubview:self.panel];

        UILabel *header = [[UILabel alloc] initWithFrame:CGRectMake(16,12,panelWidth-70,30)];
        header.text = @"BR SOFTWARE  /  1.107";
        header.textColor = [UIColor colorWithRed:0.2 green:1 blue:0.72 alpha:1];
        header.font = [UIFont systemFontOfSize:15 weight:UIFontWeightBlack];
        [self.panel addSubview:header];
        UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
        close.frame = CGRectMake(panelWidth-50,10,34,32);
        [close setTitle:@"×" forState:UIControlStateNormal];
        close.titleLabel.font = [UIFont systemFontOfSize:27 weight:UIFontWeightLight];
        [close setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        [close addTarget:self action:@selector(hideMenu) forControlEvents:UIControlEventTouchUpInside];
        [self.panel addSubview:close];

        self.tabs = [[UISegmentedControl alloc] initWithItems:@[@"PLAYER",@"VISUAL",@"TOOLS"]];
        self.tabs.frame = CGRectMake(14,52,panelWidth-28,32);
        self.tabs.selectedSegmentIndex = 0;
        [self.tabs addTarget:self action:@selector(changeTab) forControlEvents:UIControlEventValueChanged];
        [self.panel addSubview:self.tabs];

        self.scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(14,94,panelWidth-28,panelHeight-106)];
        [self.panel addSubview:self.scroll];
        self.list = [[UIStackView alloc] initWithFrame:CGRectMake(0,0,panelWidth-28,1)];
        self.list.axis = UILayoutConstraintAxisVertical;
        self.list.spacing = 8;
        [self.scroll addSubview:self.list];
        [self loadTab:0];

        self.fpsStart = CFAbsoluteTimeGetCurrent();
        self.displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(tickFPS)];
        [self.displayLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    }
    return self;
}
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.hidden || self.alpha < 0.01 || !self.userInteractionEnabled) return nil;
    if (!self.panel.hidden && CGRectContainsPoint(self.panel.frame, point)) {
        return [self.panel hitTest:[self convertPoint:point toView:self.panel] withEvent:event];
    }
    if (!self.openButton.hidden && CGRectContainsPoint(self.openButton.frame, point)) {
        return [self.openButton hitTest:[self convertPoint:point toView:self.openButton] withEvent:event];
    }
    return nil;
}
- (void)tickFPS {
    self.frameCount++;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    if (now-self.fpsStart >= 1) {
        self.measuredFPS = lrint(self.frameCount/(now-self.fpsStart));
        self.frameCount = 0; self.fpsStart = now;
        [self setNeedsLayout];
    }
}
- (void)dragButton:(UIPanGestureRecognizer *)pan {
    CGPoint p = [pan translationInView:self];
    pan.view.center = CGPointMake(pan.view.center.x+p.x, pan.view.center.y+p.y);
    [pan setTranslation:CGPointZero inView:self];
    CGFloat r = pan.view.bounds.size.width/2;
    pan.view.center = CGPointMake(MIN(MAX(r,pan.view.center.x),CGRectGetWidth(self.bounds)-r),
                                  MIN(MAX(r,pan.view.center.y),CGRectGetHeight(self.bounds)-r));
}
- (void)showMenu { self.panel.hidden = NO; self.openButton.hidden = YES; }
- (void)hideMenu { self.panel.hidden = YES; self.openButton.hidden = NO; }
- (void)changeTab { [self loadTab:self.tabs.selectedSegmentIndex]; }
- (void)loadTab:(NSInteger)tab {
    for (UIView *v in self.list.arrangedSubviews) { [self.list removeArrangedSubview:v]; [v removeFromSuperview]; }
    if (tab == 0) {
        [self addToggle:@"Aim assist UI (hook required)" key:@"aimAssist" enabled:NO];
        [self addSlider:@"Aim FOV" value:BRSettings.shared.aimFOV minimum:30 maximum:240 format:@"degrees" key:@"aimFOV"];
        [self addSlider:@"Aim smooth" value:BRSettings.shared.aimSmooth minimum:0.05 maximum:1 format:@"percent" key:@"aimSmooth"];
        [self addToggle:@"Player ESP" key:@"playerESP" enabled:YES];
        [self addToggle:@"Health" key:@"health" enabled:YES];
        [self addToggle:@"Distance" key:@"distance" enabled:YES];
        [self addToggle:@"Nicknames" key:@"names" enabled:YES];
    } else if (tab == 1) {
        [self addToggle:@"Outlines" key:@"outlines" enabled:YES];
        [self addToggle:@"Skeletons" key:@"skeletons" enabled:YES];
        [self addToggle:@"Vehicle ESP" key:@"vehicleESP" enabled:YES];
        [self addToggle:@"Item ESP" key:@"itemESP" enabled:YES];
        [self addToggle:@"FOV circle" key:@"showFOV" enabled:YES];
        [self addToggle:@"Crosshair" key:@"showReticle" enabled:YES];
        [self addSlider:@"Draw distance" value:BRSettings.shared.drawDistance minimum:50 maximum:2000 format:@"meters" key:@"drawDistance"];
    } else {
        [self addToggle:@"FPS counter" key:@"showFPS" enabled:YES];
        [self addToggle:@"Ping display" key:@"showPing" enabled:YES];
        [self addSlider:@"Touch sensitivity" value:BRSettings.shared.sensitivity minimum:0.25 maximum:2 format:@"x" key:@"sensitivity"];
        [self addSlider:@"Menu opacity" value:BRSettings.shared.menuOpacity minimum:0.55 maximum:1 format:@"percent" key:@"menuOpacity"];
        UIButton *reset = [UIButton buttonWithType:UIButtonTypeSystem];
        reset.frame = CGRectMake(0,0,312,42);
        [reset setTitle:@"RESET SETTINGS" forState:UIControlStateNormal];
        [reset setTitleColor:[UIColor colorWithRed:0.2 green:1 blue:0.72 alpha:1] forState:UIControlStateNormal];
        reset.backgroundColor = [UIColor colorWithWhite:1 alpha:0.035];
        reset.layer.cornerRadius = 10;
        [reset addTarget:self action:@selector(resetSettings) forControlEvents:UIControlEventTouchUpInside];
        [self.list addArrangedSubview:reset];
    }
}
- (void)addToggle:(NSString *)title key:(NSString *)key enabled:(BOOL)enabled {
    BRMenuToggle *row = [[BRMenuToggle alloc] initWithTitle:title];
    row.enabled = enabled;
    row.value = [[BRSettings.shared valueForKey:key] boolValue];
    row.tag = key.hash;
    [row addTarget:self action:@selector(toggleChanged:) forControlEvents:UIControlEventValueChanged];
    objc_setAssociatedObject(row, "BRKey", key, OBJC_ASSOCIATION_COPY_NONATOMIC);
    [row.heightAnchor constraintEqualToConstant:42].active = YES;
    [self.list addArrangedSubview:row];
}
- (void)toggleChanged:(BRMenuToggle *)row {
    NSString *key = objc_getAssociatedObject(row, "BRKey");
    [BRSettings.shared setValue:@(row.value) forKey:key];
    if ([key isEqualToString:@"menuOpacity"]) self.panel.backgroundColor = [UIColor colorWithRed:0.035 green:0.055 blue:0.075 alpha:BRSettings.shared.menuOpacity];
}
- (void)addSlider:(NSString *)title value:(CGFloat)value minimum:(CGFloat)minimum maximum:(CGFloat)maximum format:(NSString *)format key:(NSString *)key {
    BRSliderRow *row = [[BRSliderRow alloc] initWithTitle:title value:value minimum:minimum maximum:maximum format:format];
    objc_setAssociatedObject(row.slider, "BRKey", key, OBJC_ASSOCIATION_COPY_NONATOMIC);
    [row.slider addTarget:self action:@selector(sliderChangedForSetting:) forControlEvents:UIControlEventValueChanged];
    [row.heightAnchor constraintEqualToConstant:52].active = YES;
    [self.list addArrangedSubview:row];
}
- (void)sliderChangedForSetting:(UISlider *)slider {
    NSString *key = objc_getAssociatedObject(slider, "BRKey");
    [BRSettings.shared setValue:@(slider.value) forKey:key];
    if ([key isEqualToString:@"menuOpacity"]) self.panel.backgroundColor = [UIColor colorWithRed:0.035 green:0.055 blue:0.075 alpha:slider.value];
}
- (void)resetSettings {
    [BRSettings.shared reset];
    [self loadTab:self.tabs.selectedSegmentIndex];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    [self.list layoutIfNeeded];
    CGRect bounds = self.list.bounds;
    self.scroll.contentSize = CGSizeMake(bounds.size.width,
                                        MAX(self.scroll.bounds.size.height,
                                            [self.list systemLayoutSizeFittingSize:UILayoutFittingCompressedSize].height));
}
@end

// Runtime entry point for a loader/injected dylib. The host must call this after
// the game's main UIWindow exists. This function intentionally does not swizzle
// or modify the compiled game binary by itself.
extern "C" void BRModMenuInstall(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *window = nil;
        for (UIWindow *candidate in UIApplication.sharedApplication.windows) {
            if (candidate.isKeyWindow) { window = candidate; break; }
        }
        if (!window) window = UIApplication.sharedApplication.windows.firstObject;
        if (!window || [window viewWithTag:0x42524D]) return;
        BRModMenuView *menu = [[BRModMenuView alloc] initWithFrame:window.bounds];
        menu.tag = 0x42524D;
        menu.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [window addSubview:menu];
    });
}
