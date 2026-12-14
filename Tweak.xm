// 小白条 + 禁用 Home 键 + 关闭 Home 键震动   v2.2.0
// 目标: iPhone 8 (A11) / iOS 16.7.16 / RootHide Dopamine
//
// 三件事:
//   1) 显示底部小白条 (Home Indicator)
//   2) 禁用 Home 键 (Touch ID 指纹解锁不受影响, 那是独立传感器)
//   3) 关闭 Home 键按下时的触感震动
//
// 关于第 3 点为什么难: Home 键的"哒"不是 SpringBoard 播的,
// 是 backboardd 收到 HID 按键事件后, 自己驱动 Taptic Engine 播的.
// 所以本版把注入范围扩到 backboardd, 在触感定义落地那一刻把资源类型清零.
//
// 装之前请务必先打开「辅助触控」(小白点):
//    设置 -> 辅助功能 -> 触控 -> 辅助触控 -> 打开

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

// 私有类的前置声明: 编译器看不到这些私有头文件, 不声明就没法认 setter 的选择器
@interface BKSButtonHapticsDefinition : NSObject <NSCoding>
- (void)setClickHapticAssetType:(long long)arg1;
- (long long)clickHapticAssetType;
- (void)setRepresentsHomeButton:(BOOL)arg1;
- (id)initWithCoder:(NSCoder *)arg1;
@end

@interface BKSButtonHapticsController : NSObject
+ (id)sharedInstance;
- (void)applyDefinitions:(id)arg1;
@end


#pragma mark - 1) 底部小白条

%hook SBFHomeGrabberSettings
- (bool)isEnabled {
    return YES;
}
%end

%hook SBHomeGestureSettings
- (bool)isHomeGestureEnabled {
    return YES;
}
%end

#pragma mark - 2) 禁用 Home 键

%hook SBHomeHardwareButton

- (void)_singlePressUp:(id)arg1 {
}

- (void)acceleratedSinglePressUp:(id)arg1 {
}

- (long long)hapticType {
    return 0;
}

- (void)setHapticType:(long long)arg1 {
    %orig(0);
}

%end

%hook SBHomeHardwareButtonActions

- (void)performInitialButtonDownActions {}
- (void)performInitialButtonUpActions {}
- (void)performFinalButtonUpActions {}
- (void)performSinglePressUpActions {}
- (void)performSinglePressUpActionsWithSourceType:(unsigned long long)arg1 {}
- (void)performDoublePressDownActions {}
- (void)performDoubleTapUpActions {}
- (void)performTriplePressUpActions {}
- (void)performLongPressActions {}
- (void)performLongPressCancelledActions {}

%end

#pragma mark - 3) 关闭按键触感 (backboardd 侧)

// 把任意一个 definition 的点击触感资源清零, 全部防御式处理
static void xg_zero_definition(id d) {
    if (!d) return;
    @try {
        if ([d respondsToSelector:@selector(setClickHapticAssetType:)]) {
            [d setClickHapticAssetType:0];
        }
        if ([d respondsToSelector:@selector(setRepresentsHomeButton:)]) {
            [d setRepresentsHomeButton:NO];
        }
    } @catch (NSException *e) {
    }
}

%hook BKSButtonHapticsDefinition

// 写入时压成 0: 这是真正落到硬件参数上的那一步
- (void)setClickHapticAssetType:(long long)arg1 {
    %orig(0);
}

// 读取时恒为 0: 防止上层再读回原值
- (long long)clickHapticAssetType {
    return 0;
}

// SpringBoard 通过 XPC 把 definition 编码发给 backboardd, 这里解码后立刻清零
- (id)initWithCoder:(id)arg1 {
    id r = %orig;
    if (r) {
        @try { [r setClickHapticAssetType:0]; } @catch (NSException *e) {}
        @try { [r setRepresentsHomeButton:NO]; } @catch (NSException *e) {}
    }
    return r;
}

%end

// backboardd 拿到 definition 后由这个控制器交给 Taptic Engine 执行.
// 在真正 apply 之前把内容清空, 硬件端就没有可播的触感资源.
%hook BKSButtonHapticsController

- (void)applyDefinitions:(id)arg1 {
    @try {
        if (arg1) {
            if ([arg1 isKindOfClass:[NSArray class]]) {
                for (id d in (NSArray *)arg1) {
                    xg_zero_definition(d);
                }
            } else {
                xg_zero_definition(arg1);
            }
        }
    } @catch (NSException *e) {
    }
    %orig(arg1);
}

%end
