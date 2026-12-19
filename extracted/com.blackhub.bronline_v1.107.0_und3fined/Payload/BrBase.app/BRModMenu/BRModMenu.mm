// BRModMenu.mm
// Native UIKit overlay source for the Black Russia iOS app.
// This source must be compiled into an injected dylib or the app target and loaded
// by the game's runtime. Merely placing this file in BrBase.app does not activate it.
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

@interface BRMenuToggle : UIControl
@property(nonatomic, copy) NSString *titleText;
@property(nonatomic, assign) BOOL enabled;
@property(nonatomic, strong) UILabel *titleLabel;
@property(nonatomic, strong) UIView *switchTrack;
@property(nonatomic, strong) UIView *switchKnob;
@end

@implementation BRMenuToggle
- (instancetype)initWithTitle:(NSString *)title {
    if ((self = [super initWithFrame:CGRectZero])) {
        self.titleText = title;
        self.backgroundColor = [UIColor colorWithWhite:1 alpha:0.035];
        self.layer.cornerRadius = 10;
        self.titleLabel = [[UILabel alloc] init];
        self.titleLabel.text = title;
        self.titleLabel.textColor = UIColor.whiteColor;
        self.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        [self addSubview:self.titleLabel];
        self.switchTrack = [[UIView alloc] init];
        self.switchTrack.backgroundColor = [UIColor colorWithWhite:1 alpha:0.16];
        self.switchTrack.layer.cornerRadius = 11;
        [self addSubview:self.switchTrack];
        self.switchKnob = [[UIView alloc] initWithFrame:CGRectMake(3,3,16,16)];
        self.switchKnob.backgroundColor = UIColor.whiteColor;
        self.switchKnob.layer.cornerRadius = 8;
        [self.switchTrack addSubview:self.switchKnob];
        [self addTarget:self action:@selector(toggle) forControlEvents:UIControlEventTouchUpInside];
        self.enabled = NO;
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    self.titleLabel.frame = CGRectMake(12,0,self.bounds.size.width-70,self.bounds.size.height);
    self.switchTrack.frame = CGRectMake(self.bounds.size.width-48,(self.bounds.size.height-22)/2,44,22);
}
- (void)setEnabled:(BOOL)enabled {
    _enabled = enabled;
    self.switchTrack.backgroundColor = enabled ? [UIColor colorWithRed:0.15 green:0.92 blue:0.68 alpha:1] : [UIColor colorWithWhite:1 alpha:0.16];
    self.switchKnob.frame = CGRectMake(enabled ? 25 : 3,3,16,16);
}
- (void)toggle { self.enabled = !self.enabled; [self sendActionsForControlEvents:UIControlEventValueChanged]; }
@end

@interface BRModMenuView : UIView
@property(nonatomic, strong) UIView *panel;
@property(nonatomic, strong) UIButton *openButton;
@property(nonatomic, strong) UILabel *header;
@property(nonatomic, strong) UISegmentedControl *tabs;
@property(nonatomic, strong) UIStackView *list;
@property(nonatomic, strong) NSMutableDictionary<NSString *, BRMenuToggle *> *items;
@end

@implementation BRModMenuView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.items = [NSMutableDictionary dictionary];
        self.openButton = [UIButton buttonWithType:UIButtonTypeSystem];
        self.openButton.frame = CGRectMake(18, 90, 52, 52);
        self.openButton.backgroundColor = [UIColor colorWithRed:0.08 green:0.12 blue:0.17 alpha:0.96];
        self.openButton.layer.borderColor = [UIColor colorWithRed:0.12 green:0.95 blue:0.7 alpha:1].CGColor;
        self.openButton.layer.borderWidth = 1.5;
        self.openButton.layer.cornerRadius = 26;
        [self.openButton setTitle:@"BR" forState:UIControlStateNormal];
        [self.openButton setTitleColor:[UIColor colorWithRed:0.2 green:1 blue:0.72 alpha:1] forState:UIControlStateNormal];
        self.openButton.titleLabel.font = [UIFont systemFontOfSize:18 weight:UIFontWeightBlack];
        [self.openButton addTarget:self action:@selector(showMenu) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:self.openButton];

        self.panel = [[UIView alloc] initWithFrame:CGRectMake(18, 70, 340, 430)];
        self.panel.backgroundColor = [UIColor colorWithRed:0.035 green:0.055 blue:0.075 alpha:0.97];
        self.panel.layer.cornerRadius = 18;
        self.panel.layer.borderWidth = 1;
        self.panel.layer.borderColor = [UIColor colorWithRed:0.12 green:0.9 blue:0.68 alpha:0.65].CGColor;
        self.panel.hidden = YES;
        [self addSubview:self.panel];

        self.header = [[UILabel alloc] initWithFrame:CGRectMake(16,12,240,30)];
        self.header.text = @"BR SOFTWARE  /  1.0";
        self.header.textColor = [UIColor colorWithRed:0.2 green:1 blue:0.72 alpha:1];
        self.header.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBlack];
        [self.panel addSubview:self.header];
        UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
        close.frame = CGRectMake(290,10,34,32);
        [close setTitle:@"×" forState:UIControlStateNormal];
        close.titleLabel.font = [UIFont systemFontOfSize:27 weight:UIFontWeightLight];
        [close setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        [close addTarget:self action:@selector(hideMenu) forControlEvents:UIControlEventTouchUpInside];
        [self.panel addSubview:close];

        self.tabs = [[UISegmentedControl alloc] initWithItems:@[@"PLAYER",@"VISUAL",@"TOOLS"]];
        self.tabs.frame = CGRectMake(14,52,312,32);
        self.tabs.selectedSegmentIndex = 0;
        [self.tabs addTarget:self action:@selector(changeTab) forControlEvents:UIControlEventValueChanged];
        [self.panel addSubview:self.tabs];

        self.list = [[UIStackView alloc] initWithFrame:CGRectMake(14,94,312,320)];
        self.list.axis = UILayoutConstraintAxisVertical;
        self.list.spacing = 8;
        [self.panel addSubview:self.list];
        [self loadTab:0];
    }
    return self;
}
- (void)showMenu { self.panel.hidden = NO; self.openButton.hidden = YES; }
- (void)hideMenu { self.panel.hidden = YES; self.openButton.hidden = NO; }
- (void)changeTab { [self loadTab:self.tabs.selectedSegmentIndex]; }
- (void)loadTab:(NSInteger)tab {
    for (UIView *v in self.list.arrangedSubviews) { [self.list removeArrangedSubview:v]; [v removeFromSuperview]; }
    NSArray *names = tab == 0 ? @[@"Aim assist (runtime hook required)",@"Aim FOV",@"Aim smooth",@"Player ESP",@"Health display",@"Distance display"] :
                   tab == 1 ? @[@"Player outlines",@"Skeleton overlay",@"Name tags",@"Vehicle ESP",@"Loot markers",@"Draw distance"] :
                              @[@"FPS counter",@"Ping display",@"Touch sensitivity",@"Menu opacity",@"Casino stats (read-only)",@"Reset menu toggles"];
    for (NSString *name in names) {
        BRMenuToggle *item = self.items[name];
        if (!item) { item = [[BRMenuToggle alloc] initWithTitle:name]; self.items[name] = item; }
        item.translatesAutoresizingMaskIntoConstraints = NO;
        [item.heightAnchor constraintEqualToConstant:42].active = YES;
        [self.list addArrangedSubview:item];
    }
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
