#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import "BRRuntime.h"
#import "BRSettings.h"

static NSString *const BRSettingsKeyPrefix = @"BRNativeMenu.";

static NSDictionary *BRFeature(NSString *title, NSString *key, BOOL needsGameData, BOOL defaultValue) {
    return @{@"title":title,@"key":key,@"needsGameData":@(needsGameData),@"default":@(defaultValue)};
}

static NSArray<NSDictionary *> *BRFeaturesForTab(NSInteger tab) {
    static NSArray<NSArray<NSDictionary *> *> *groups;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        groups = @[
            @[
                BRFeature(@"Aim assist", @"aimAssist", YES, NO),
                BRFeature(@"Target lock", @"targetLock", YES, NO),
                BRFeature(@"Target priority", @"targetPriority", YES, NO),
                BRFeature(@"Aim FOV circle", @"showFOV", NO, YES),
                BRFeature(@"Team filter", @"teamFilter", YES, NO),
                BRFeature(@"Visibility check", @"visibilityCheck", YES, NO),
                BRFeature(@"Player ESP", @"playerESP", YES, NO),
                BRFeature(@"Player outlines", @"outlines", YES, NO),
                BRFeature(@"Player skeleton", @"skeletons", YES, NO),
                BRFeature(@"Nickname tags", @"names", YES, NO),
                BRFeature(@"Health bars", @"health", YES, NO),
                BRFeature(@"Distance labels", @"distance", YES, NO),
                BRFeature(@"Snap lines", @"snapLines", YES, NO),
                BRFeature(@"Vehicle ESP", @"vehicleESP", YES, NO),
                BRFeature(@"Item ESP", @"itemESP", YES, NO),
                BRFeature(@"Exclude local player", @"excludeSelf", YES, NO),
                BRFeature(@"Team status", @"teamStatus", YES, NO),
                BRFeature(@"Network ping", @"showPing", YES, NO)
            ],
            @[
                BRFeature(@"Crosshair", @"showReticle", NO, YES),
                BRFeature(@"Center dot", @"centerDot", NO, YES),
                BRFeature(@"Horizontal arms", @"horizontalArms", NO, YES),
                BRFeature(@"Vertical arms", @"verticalArms", NO, YES),
                BRFeature(@"FOV ring", @"showFOV", NO, YES),
                BRFeature(@"Filled FOV ring", @"filledFOV", NO, NO),
                BRFeature(@"FPS counter", @"showFPS", NO, YES),
                BRFeature(@"Ping indicator", @"showPing", NO, NO),
                BRFeature(@"Clock", @"showClock", NO, NO),
                BRFeature(@"Battery level", @"showBattery", NO, NO),
                BRFeature(@"Session timer", @"showSessionTime", NO, NO),
                BRFeature(@"Device uptime", @"showUptime", NO, NO),
                BRFeature(@"Build label", @"showBuildLabel", NO, YES),
                BRFeature(@"Safe-area guides", @"safeAreaGuides", NO, NO),
                BRFeature(@"Thirds grid", @"thirdsGrid", NO, NO),
                BRFeature(@"Screen frame", @"screenFrame", NO, NO),
                BRFeature(@"Player HP display", @"health", YES, NO),
                BRFeature(@"Player distance", @"distance", YES, NO)
            ],
            @[
                BRFeature(@"Pulse on BR button", @"buttonPulse", NO, YES),
                BRFeature(@"Haptic feedback", @"haptics", NO, YES),
                BRFeature(@"Auto-collapse after 30 sec", @"autoCollapse", NO, NO),
                BRFeature(@"Hide HUD while menu open", @"hideHUDWhenOpen", NO, NO),
                BRFeature(@"Open menu at launch", @"autoOpen", NO, NO),
                BRFeature(@"Lock BR button position", @"lockButton", NO, NO),
                BRFeature(@"Remember button position", @"rememberButton", NO, YES),
                BRFeature(@"Close after tab change", @"closeAfterTab", NO, NO),
                BRFeature(@"Save settings", @"persistSettings", NO, YES),
                BRFeature(@"Compact panel", @"compactPanel", NO, NO),
                BRFeature(@"Auto-hide button label", @"buttonShortLabel", NO, NO),
                BRFeature(@"Touch sensitivity", @"touchSensitivity", YES, NO),
                BRFeature(@"Show device clock", @"showClock", NO, NO),
                BRFeature(@"Show device battery", @"showBattery", NO, NO)
            ]
        ];
    });
    return (tab >= 0 && tab < (NSInteger)groups.count) ? groups[tab] : @[];
}

static BOOL BRFeatureNeedsEngineHook(NSString *key) {
    static NSSet<NSString *> *keys;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        keys = [NSSet setWithArray:@[@"aimAssist",@"targetLock",@"targetPriority",@"teamFilter",
                                     @"visibilityCheck",@"snapLines",@"excludeSelf",@"teamStatus",
                                     @"touchSensitivity"]];
    });
    return [keys containsObject:key];
}

@interface BRSettings ()
@property(nonatomic, strong) NSMutableDictionary<NSString *, NSNumber *> *volatileOptions;
@end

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
        _volatileOptions = [NSMutableDictionary dictionary];
        [self load];
    }
    return self;
}
- (void)setValue:(id)value forKey:(NSString *)key {
    [super setValue:value forKey:key];
    if ([self optionEnabledForKey:@"persistSettings" defaultValue:YES]) {
        [[NSUserDefaults standardUserDefaults] setObject:value forKey:[BRSettingsKeyPrefix stringByAppendingString:key]];
    }
}
- (BOOL)optionEnabledForKey:(NSString *)key defaultValue:(BOOL)defaultValue {
    NSNumber *volatileValue = self.volatileOptions[key];
    if (volatileValue) return volatileValue.boolValue;
    NSString *storedKey = [BRSettingsKeyPrefix stringByAppendingString:key];
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    return [defaults objectForKey:storedKey] ? [defaults boolForKey:storedKey] : defaultValue;
}
- (void)setOptionEnabled:(BOOL)enabled forKey:(NSString *)key {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    self.volatileOptions[key] = @(enabled);
    if ([self optionEnabledForKey:@"persistSettings" defaultValue:YES] || [key isEqualToString:@"persistSettings"]) {
        [defaults setBool:enabled forKey:[BRSettingsKeyPrefix stringByAppendingString:key]];
    }
    if ([key isEqualToString:@"showFOV"]) _showFOV = enabled;
    else if ([key isEqualToString:@"showReticle"]) _showReticle = enabled;
    else if ([key isEqualToString:@"showFPS"]) _showFPS = enabled;
    else if ([key isEqualToString:@"showPing"]) _showPing = enabled;
    else if ([key isEqualToString:@"playerESP"]) _playerESP = enabled;
    else if ([key isEqualToString:@"health"]) _health = enabled;
    else if ([key isEqualToString:@"distance"]) _distance = enabled;
    else if ([key isEqualToString:@"names"]) _names = enabled;
    else if ([key isEqualToString:@"skeletons"]) _skeletons = enabled;
    else if ([key isEqualToString:@"outlines"]) _outlines = enabled;
    else if ([key isEqualToString:@"vehicleESP"]) _vehicleESP = enabled;
    else if ([key isEqualToString:@"itemESP"]) _itemESP = enabled;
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
    [self.volatileOptions removeAllObjects];
}
@end

@interface BRMenuToggle : UIControl
@property(nonatomic, strong) UILabel *label;
@property(nonatomic, strong) UILabel *badge;
@property(nonatomic, strong) UIView *track;
@property(nonatomic, strong) UIView *knob;
@property(nonatomic, assign) BOOL value;
- (instancetype)initWithTitle:(NSString *)title locked:(BOOL)locked badgeText:(NSString *)badgeText;
@end

@implementation BRMenuToggle
- (instancetype)initWithTitle:(NSString *)title locked:(BOOL)locked badgeText:(NSString *)badgeText {
    if ((self = [super initWithFrame:CGRectMake(0,0,312,42)])) {
        self.backgroundColor = [UIColor colorWithWhite:1 alpha:0.035];
        self.layer.cornerRadius = 10;
        self.label = [[UILabel alloc] initWithFrame:CGRectMake(12,0,locked ? 176 : 230,42)];
        self.label.text = title;
        self.label.textColor = UIColor.whiteColor;
        self.label.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        [self addSubview:self.label];
        if (locked) {
                self.badge = [[UILabel alloc] initWithFrame:CGRectMake(190,0,66,42)];
                self.badge.text = badgeText;
            self.badge.textAlignment = NSTextAlignmentCenter;
            self.badge.textColor = [UIColor colorWithRed:1 green:0.64 blue:0.24 alpha:1];
            self.badge.font = [UIFont monospacedSystemFontOfSize:8 weight:UIFontWeightBold];
            [self addSubview:self.badge];
        }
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
- (instancetype)initWithTitle:(NSString *)title value:(CGFloat)value minimum:(CGFloat)minimum
                       maximum:(CGFloat)maximum format:(NSString *)format;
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
@property(nonatomic, strong) NSTimer *autoHideTimer;
@property(nonatomic, assign) NSInteger frameCount;
@property(nonatomic, assign) CFAbsoluteTime fpsStart;
@property(nonatomic, assign) NSInteger measuredFPS;
- (void)loadTab:(NSInteger)tab;
- (void)addToggle:(NSString *)title key:(NSString *)key enabled:(BOOL)enabled
     defaultValue:(BOOL)defaultValue badgeText:(NSString *)badgeText;
- (void)addSlider:(NSString *)title value:(CGFloat)value minimum:(CGFloat)minimum maximum:(CGFloat)maximum
           format:(NSString *)format key:(NSString *)key enabled:(BOOL)enabled;
- (void)updateButtonPulse;
- (void)applyCompactPanel;
- (void)setHUDHidden:(BOOL)hidden;
- (void)scheduleAutoHide;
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
        if ([BRSettings.shared optionEnabledForKey:@"buttonShortLabel" defaultValue:NO]) {
            [self.openButton setTitle:@"●" forState:UIControlStateNormal];
        }
        [self.openButton addTarget:self action:@selector(showMenu) forControlEvents:UIControlEventTouchUpInside];
        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragButton:)];
        [self.openButton addGestureRecognizer:pan];
        [self addSubview:self.openButton];
        if ([BRSettings.shared optionEnabledForKey:@"rememberButton" defaultValue:YES]) {
            NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
            NSString *xKey = [BRSettingsKeyPrefix stringByAppendingString:@"buttonX"];
            NSString *yKey = [BRSettingsKeyPrefix stringByAppendingString:@"buttonY"];
            if ([defaults objectForKey:xKey] && [defaults objectForKey:yKey]) {
                self.openButton.center = CGPointMake([defaults doubleForKey:xKey], [defaults doubleForKey:yKey]);
            }
        }

        CGFloat panelWidth = MIN(340, CGRectGetWidth(frame)-36);
        CGFloat panelHeight = MIN(470, CGRectGetHeight(frame)-100);
        self.panel = [[UIView alloc] initWithFrame:CGRectMake((CGRectGetWidth(frame)-panelWidth)/2,50,panelWidth,panelHeight)];
        self.panel.backgroundColor = [UIColor colorWithRed:0.035 green:0.055 blue:0.075 alpha:BRSettings.shared.menuOpacity];
        self.panel.layer.cornerRadius = 18;
        self.panel.layer.borderWidth = 1;
        self.panel.layer.borderColor = [UIColor colorWithRed:0.12 green:0.9 blue:0.68 alpha:0.65].CGColor;
        self.panel.layer.shadowColor = UIColor.blackColor.CGColor;
        self.panel.layer.shadowOpacity = 0.45;
        self.panel.layer.shadowRadius = 24;
        self.panel.layer.shadowOffset = CGSizeMake(0,12);
        self.panel.hidden = YES;
        [self addSubview:self.panel];

        UILabel *header = [[UILabel alloc] initWithFrame:CGRectMake(16,12,panelWidth-70,30)];
        header.text = @"BR SOFTWARE  /  NATIVE";
        header.textColor = [UIColor colorWithRed:0.2 green:1 blue:0.72 alpha:1];
        header.font = [UIFont systemFontOfSize:15 weight:UIFontWeightBlack];
        [self.panel addSubview:header];
        UILabel *subtitle = [[UILabel alloc] initWithFrame:CGRectMake(17,34,panelWidth-80,14)];
        subtitle.text = @"50 OPTIONS / LOCAL HUD";
        subtitle.textColor = [UIColor colorWithWhite:1 alpha:0.52];
        subtitle.font = [UIFont monospacedSystemFontOfSize:8 weight:UIFontWeightMedium];
        [self.panel addSubview:subtitle];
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
        [self applyCompactPanel];
        [self updateButtonPulse];
        if ([BRSettings.shared optionEnabledForKey:@"autoOpen" defaultValue:NO]) [self showMenu];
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
    if ([BRSettings.shared optionEnabledForKey:@"lockButton" defaultValue:NO]) return;
    CGPoint p = [pan translationInView:self];
    pan.view.center = CGPointMake(pan.view.center.x+p.x, pan.view.center.y+p.y);
    [pan setTranslation:CGPointZero inView:self];
    CGFloat r = pan.view.bounds.size.width/2;
    pan.view.center = CGPointMake(MIN(MAX(r,pan.view.center.x),CGRectGetWidth(self.bounds)-r),
                                  MIN(MAX(r,pan.view.center.y),CGRectGetHeight(self.bounds)-r));
    if (pan.state == UIGestureRecognizerStateEnded &&
        [BRSettings.shared optionEnabledForKey:@"rememberButton" defaultValue:YES] &&
        [BRSettings.shared optionEnabledForKey:@"persistSettings" defaultValue:YES]) {
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        [defaults setDouble:pan.view.center.x forKey:[BRSettingsKeyPrefix stringByAppendingString:@"buttonX"]];
        [defaults setDouble:pan.view.center.y forKey:[BRSettingsKeyPrefix stringByAppendingString:@"buttonY"]];
    }
}
- (void)showMenu {
    self.panel.hidden = NO;
    self.openButton.hidden = YES;
    self.panel.alpha = 0;
    CGFloat scale = [BRSettings.shared optionEnabledForKey:@"compactPanel" defaultValue:NO] ? 0.92 : 1;
    self.panel.transform = CGAffineTransformMakeScale(scale*0.96,scale*0.96);
    [UIView animateWithDuration:0.18 animations:^{
        self.panel.alpha = 1;
        self.panel.transform = CGAffineTransformMakeScale(scale,scale);
    }];
    if ([BRSettings.shared optionEnabledForKey:@"hideHUDWhenOpen" defaultValue:NO]) [self setHUDHidden:YES];
    if ([BRSettings.shared optionEnabledForKey:@"haptics" defaultValue:YES]) {
        [[UIImpactFeedbackGenerator.alloc initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
    }
    [self scheduleAutoHide];
}
- (void)hideMenu {
    [self.autoHideTimer invalidate];
    self.autoHideTimer = nil;
    if (self.panel.hidden) return;
    CGFloat scale = [BRSettings.shared optionEnabledForKey:@"compactPanel" defaultValue:NO] ? 0.92 : 1;
    [UIView animateWithDuration:0.15 animations:^{
        self.panel.alpha = 0;
        self.panel.transform = CGAffineTransformMakeScale(scale*0.96,scale*0.96);
    } completion:^(BOOL finished) {
        self.panel.hidden = YES;
        self.openButton.hidden = NO;
        [self setHUDHidden:NO];
        [self updateButtonPulse];
    }];
    if ([BRSettings.shared optionEnabledForKey:@"haptics" defaultValue:YES]) {
        [[UIImpactFeedbackGenerator.alloc initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
    }
}
- (void)setHUDHidden:(BOOL)hidden {
    UIView *hud = [self.superview viewWithTag:0x425256];
    hud.hidden = hidden;
}
- (void)scheduleAutoHide {
    [self.autoHideTimer invalidate];
    self.autoHideTimer = nil;
    if ([BRSettings.shared optionEnabledForKey:@"autoCollapse" defaultValue:NO]) {
        self.autoHideTimer = [NSTimer scheduledTimerWithTimeInterval:30
                                                              target:self
                                                            selector:@selector(hideMenu)
                                                            userInfo:nil
                                                             repeats:NO];
    }
}
- (void)updateButtonPulse {
    [self.openButton.layer removeAnimationForKey:@"BRButtonPulse"];
    if (self.openButton.hidden ||
        ![BRSettings.shared optionEnabledForKey:@"buttonPulse" defaultValue:YES]) return;
    CABasicAnimation *pulse = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
    pulse.fromValue = @1;
    pulse.toValue = @1.08;
    pulse.duration = 0.9;
    pulse.autoreverses = YES;
    pulse.repeatCount = HUGE_VALF;
    [self.openButton.layer addAnimation:pulse forKey:@"BRButtonPulse"];
}
- (void)applyCompactPanel {
    CGFloat scale = [BRSettings.shared optionEnabledForKey:@"compactPanel" defaultValue:NO] ? 0.92 : 1;
    self.panel.transform = CGAffineTransformMakeScale(scale,scale);
}
- (void)changeTab {
    [self loadTab:self.tabs.selectedSegmentIndex];
    if ([BRSettings.shared optionEnabledForKey:@"closeAfterTab" defaultValue:NO]) [self hideMenu];
}
- (void)loadTab:(NSInteger)tab {
    for (UIView *v in self.list.arrangedSubviews) { [self.list removeArrangedSubview:v]; [v removeFromSuperview]; }
    for (NSDictionary *feature in BRFeaturesForTab(tab)) {
        NSString *key = feature[@"key"];
        BOOL requiresHook = BRFeatureNeedsEngineHook(key);
        BOOL requiresData = [feature[@"needsGameData"] boolValue];
        BOOL available = !requiresHook && (!requiresData || BRHasGameSnapshotProvider());
        NSString *badge = requiresHook ? @"HOOK" : (requiresData && !available ? @"DATA" : nil);
        [self addToggle:feature[@"title"] key:key enabled:available defaultValue:[feature[@"default"] boolValue]
             badgeText:badge];
    }

    if (tab == 0) {
        [self addSlider:@"FOV ring radius" value:BRSettings.shared.aimFOV minimum:30 maximum:240
                 format:@"degrees" key:@"aimFOV" enabled:YES];
        [self addSlider:@"Aim smoothing (hook required)" value:BRSettings.shared.aimSmooth minimum:0.05 maximum:1
                 format:@"percent" key:@"aimSmooth" enabled:NO];
    } else if (tab == 1) {
        [self addSlider:@"ESP distance (data hook required)" value:BRSettings.shared.drawDistance minimum:50 maximum:2000
                 format:@"meters" key:@"drawDistance" enabled:BRHasGameSnapshotProvider()];
    } else {
        [self addSlider:@"Touch sensitivity (hook required)" value:BRSettings.shared.sensitivity minimum:0.25 maximum:2
                 format:@"x" key:@"sensitivity" enabled:NO];
        [self addSlider:@"Menu opacity" value:BRSettings.shared.menuOpacity minimum:0.55 maximum:1
                 format:@"percent" key:@"menuOpacity" enabled:YES];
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
- (void)addToggle:(NSString *)title key:(NSString *)key enabled:(BOOL)enabled defaultValue:(BOOL)defaultValue
        badgeText:(NSString *)badgeText {
    BRMenuToggle *row = [[BRMenuToggle alloc] initWithTitle:title locked:!enabled badgeText:badgeText];
    row.enabled = enabled;
    row.value = [BRSettings.shared optionEnabledForKey:key defaultValue:defaultValue];
    [row addTarget:self action:@selector(toggleChanged:) forControlEvents:UIControlEventValueChanged];
    objc_setAssociatedObject(row, "BRKey", key, OBJC_ASSOCIATION_COPY_NONATOMIC);
    [row.heightAnchor constraintEqualToConstant:42].active = YES;
    [self.list addArrangedSubview:row];
}
- (void)toggleChanged:(BRMenuToggle *)row {
    NSString *key = objc_getAssociatedObject(row, "BRKey");
    [BRSettings.shared setOptionEnabled:row.value forKey:key];
    if ([BRSettings.shared optionEnabledForKey:@"haptics" defaultValue:YES]) {
        [[UIImpactFeedbackGenerator.alloc initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
    }
    if ([key isEqualToString:@"buttonPulse"]) [self updateButtonPulse];
    if ([key isEqualToString:@"buttonShortLabel"]) {
        [self.openButton setTitle:row.value ? @"●" : @"BR" forState:UIControlStateNormal];
    }
    if ([key isEqualToString:@"hideHUDWhenOpen"] && !self.panel.hidden) {
        [self setHUDHidden:row.value];
    }
    if ([key isEqualToString:@"compactPanel"]) [self applyCompactPanel];
    if ([key isEqualToString:@"autoCollapse"] && !self.panel.hidden) [self scheduleAutoHide];
    if ([key isEqualToString:@"menuOpacity"]) self.panel.backgroundColor = [UIColor colorWithRed:0.035 green:0.055 blue:0.075 alpha:BRSettings.shared.menuOpacity];
}
- (void)addSlider:(NSString *)title value:(CGFloat)value minimum:(CGFloat)minimum maximum:(CGFloat)maximum
           format:(NSString *)format key:(NSString *)key enabled:(BOOL)enabled {
    BRSliderRow *row = [[BRSliderRow alloc] initWithTitle:title value:value minimum:minimum maximum:maximum format:format];
    row.slider.enabled = enabled;
    row.alpha = enabled ? 1 : 0.48;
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
    self.openButton.center = CGPointMake(44,116);
    [self.openButton setTitle:@"BR" forState:UIControlStateNormal];
    self.panel.backgroundColor = [UIColor colorWithRed:0.035 green:0.055 blue:0.075 alpha:BRSettings.shared.menuOpacity];
    [self applyCompactPanel];
    [self updateButtonPulse];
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
