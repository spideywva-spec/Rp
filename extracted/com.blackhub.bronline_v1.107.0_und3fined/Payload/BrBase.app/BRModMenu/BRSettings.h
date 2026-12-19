#pragma once

#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

@interface BRSettings : NSObject
@property(nonatomic, assign) BOOL aimAssist;
@property(nonatomic, assign) BOOL playerESP;
@property(nonatomic, assign) BOOL health;
@property(nonatomic, assign) BOOL distance;
@property(nonatomic, assign) BOOL names;
@property(nonatomic, assign) BOOL skeletons;
@property(nonatomic, assign) BOOL outlines;
@property(nonatomic, assign) BOOL vehicleESP;
@property(nonatomic, assign) BOOL itemESP;
@property(nonatomic, assign) BOOL showFOV;
@property(nonatomic, assign) BOOL showReticle;
@property(nonatomic, assign) BOOL showFPS;
@property(nonatomic, assign) BOOL showPing;
@property(nonatomic, assign) CGFloat aimFOV;
@property(nonatomic, assign) CGFloat aimSmooth;
@property(nonatomic, assign) CGFloat drawDistance;
@property(nonatomic, assign) CGFloat menuOpacity;
@property(nonatomic, assign) CGFloat sensitivity;
+ (instancetype)shared;
- (void)reset;
- (void)load;
- (BOOL)optionEnabledForKey:(NSString *)key defaultValue:(BOOL)defaultValue;
- (void)setOptionEnabled:(BOOL)enabled forKey:(NSString *)key;
@end
