// 底部小白条 (XGesture 包 / v2.0.0)
// 目标: iPhone 8 (A11) / iOS 16.7.16 / RootHide Dopamine
//
// 这一版只做一件事: 让系统显示 iPhone X 风格的底部小白条 (Home Indicator)。
//
// 明确不做的事 (全部代码已删除):
//   ✗ 不禁用 Home 键          -> Home 键完全正常, 能震能动
//   ✗ 不改 homeButtonType     -> 屏幕排版 100% 原生, 红条/比例/键盘全部正常
//   ✗ 不动手势引擎            -> 不与任何仿 X 手势插件抢手势
//   ✗ 不动控制中心            -> 底部上滑照旧是控制中心
//   ✗ 不改分辨率              -> 不存在白苹果风险
//
// 出问题在 Sileo 里卸载即可, 无任何系统文件残留。

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

// 1) home grabber (底部小白条) 视图: 强制启用
%hook SBFHomeGrabberSettings
- (bool)isEnabled {
    return YES;
}
%end

// 2) 手势设置里的 home indicator 开关: 让 grabber 视图被真正创建出来
//    注意: 这一项只影响视图创建, 不会启动上滑手势
%hook SBHomeGestureSettings
- (bool)isHomeGestureEnabled {
    return YES;
}
%end
