// 启用 X 手势 (XGesture)
// 目标: iPhone 8 (A11) / iOS 16.7.16 / RootHide Dopamine
// 功能: 禁用 Home 键物理响应(保留 Touch ID)、按下不震动、
//       显示底部小白条、启用 iPhone X 上滑/多任务手势、隐藏"按下主屏幕按钮以解锁"提示

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

// ---------------------------------------------------------------------------
// 1) 启用 X 手势总开关
//    hook 点来自开源实现 HomeGesture1315 (iOS 13-16 线验证)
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
// 3) 禁用 Home 键物理按压 + 不震动
//    让 Home 硬件按钮以"无 Home 键设备"(homeButtonType = 2) 初始化,
//    它既不触发返回主屏, 也不播放 Taptic 震动。
//    Touch ID 是指纹传感器(独立于按键逻辑), 不受影响。
// ---------------------------------------------------------------------------
%hook SBHomeHardwareButton
- (id)initWithScreenshotGestureRecognizer:(id)arg1 homeButtonType:(long long)arg2 buttonActions:(id)arg3 gestureRecognizerConfiguration:(id)arg4 {
    return %orig(arg1, 2, arg3, arg4);
}
- (id)initWithScreenshotGestureRecognizer:(id)arg1 homeButtonType:(long long)arg2 {
    return %orig(arg1, 2);
}
%end

// ---------------------------------------------------------------------------
// 4) 锁屏隐藏"按下主屏幕按钮以解锁"提示, 配合上滑解锁
// ---------------------------------------------------------------------------
%hook SBDashBoardTeachableMomentsContainerViewController
- (void)_updateTextLabel {
}
%end

// ---------------------------------------------------------------------------
// 5) 让系统整体认为本机无 Home 键 (锁屏/主屏走全面屏手势 UI)
//    若装后出现异常, 优先注释掉这一段再试
// ---------------------------------------------------------------------------
%hook BSPlatform
- (NSInteger)homeButtonType {
    return 2;
}
%end
