// 小白条 + 禁用 Home 键 + 关闭 Home 键震动   v2.1.0
// 目标: iPhone 8 (A11) / iOS 16.7.16 / RootHide Dopamine
//
// 只做三件事, 不做手势、不改身份、不改分辨率:
//   1) 显示底部小白条 (Home Indicator)
//   2) 禁用 Home 键 (Touch ID 指纹解锁不受影响, 那是独立传感器)
//   3) 关闭 Home 键按下时的触感震动
//
// 装之前请务必先打开「辅助触控」(小白点), 否则禁用 Home 键后无法回桌面:
//    设置 -> 辅助功能 -> 触控 -> 辅助触控 -> 打开
//    小白点的「主屏幕」是软件模拟, 不经过物理 Home 键。
//
// 出问题在 Sileo 卸载即可, 无系统文件残留。

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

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
// 按键响应链: SBHBSinglePressUpGestureRecognizer
//               -> SBHomeHardwareButton._singlePressUp:
//               -> SBHomeHardwareButtonActions.performXxxActions
// 在最早的入口就掐断, 后面的动作和震动都不会发生。

%hook SBHomeHardwareButton

// 单次按下抬起: Home 键最核心的响应入口, 直接吞掉
- (void)_singlePressUp:(id)arg1 {
}

// 加速单次抬起 (双击后的快捷行为)
- (void)acceleratedSinglePressUp:(id)arg1 {
}

// 触感类型: 读的时候恒为 0
- (long long)hapticType {
    return 0;
}

// 触感类型: 写的时候也压成 0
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

#pragma mark - 3) 关闭按键触感
// Home 键那下"哒"由 BKSButtonHapticsDefinition 的点击触感资源类型决定,
// 由 SpringBoard 定义后交给底层触感引擎执行。把资源类型固定为 0(无)。

%hook BKSButtonHapticsDefinition

- (void)setClickHapticAssetType:(long long)arg1 {
    %orig(0);
}

%end
