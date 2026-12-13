// 启用 X 手势 (XGesture) v1.1
// 目标: iPhone 8 (A11) / iOS 16.7.16 / RootHide Dopamine
//
// v1.1 变更:
//   - 移除 BSPlatform 的 homeButtonType 全局伪装
//     (它让系统以为整台机是无 Home 键的 iPhone X, 所有尺寸按 5.8 寸 19.5:9 计算,
//      但本机是 4.7 寸 16:9 → 红状态栏/锁屏比例变大/手电筒被挤出/键盘多一圈留白)
//   - 移除 SBHomeHardwareButton 初始化改写 (实测未能消除按压震动)
//   - 保留: 手势开关、小白条、隐藏锁屏"按下主屏幕按钮以解锁"

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

// ---------------------------------------------------------------------------
// 1) 启用 X 手势总开关
// ---------------------------------------------------------------------------
%hook SBHomeGestureSettings
- (bool)isHomeGestureEnabled {
    return YES;
}
%end

// ---------------------------------------------------------------------------
// 2) 显示底部小白条 (Home Indicator)
// ---------------------------------------------------------------------------
%hook SBFHomeGrabberSettings
- (bool)isEnabled {
    return YES;
}
%end

// ---------------------------------------------------------------------------
// 3) 锁屏隐藏"按下主屏幕按钮以解锁"提示, 配合上滑解锁
// ---------------------------------------------------------------------------
%hook SBDashBoardTeachableMomentsContainerViewController
- (void)_updateTextLabel {
}
%end
