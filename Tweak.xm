// 启用 X 手势 (XGesture) v1.2
// 目标: iPhone 8 (A11) / iOS 16.7.16 / RootHide Dopamine
//
// v1.2 核心思路 (来自 VitaTaf/HomeGesture 的 originalButton 技巧):
//   系统在启动早期会查询 BSPlatform.homeButtonType, 用来决定"这台机的界面按什么尺寸排版"。
//   v1.0 一上来就无条件返回 2(无 Home 键 = iPhone X), 连这次早期初始化也骗了,
//   于是系统按 5.8 寸 19.5:9 排版 → 红状态栏 / 锁屏比例错 / 手电筒被挤出 / 键盘多一圈留白。
//
//   v1.2 改成: 关键的那一次查询返回真实值(1), 让界面按 4.7 寸 16:9 正常排版;
//   之后才返回 2, 让切换器/手势引擎认为这是无 Home 键设备, 从而启用手势与小白条。

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

// 真实 Home 键类型, 由 %orig 缓存 (iPhone 8 = 1)
static long g_realHomeButtonType = 1;
// 是否还需要"说一次真话"
static BOOL g_speakTruth = NO;

// ---------------------------------------------------------------------------
// 1) 平台身份: 先真后假 (关键!)
// ---------------------------------------------------------------------------
%hook BSPlatform
- (NSInteger)homeButtonType {
    g_realHomeButtonType = %orig;
    if (g_speakTruth) {
        g_speakTruth = NO;
        return %orig;          // 这一次如实回答, 让界面按本机尺寸排版
    }
    return 2;                  // 之后都说"我是无 Home 键设备", 启用手势
}
%end

// ---------------------------------------------------------------------------
// 2) 锁屏界面加载完成后, 允许下一次查询"说一次真话"
//    对应 VitaTaf 在 SBDashBoardViewController.viewDidLoad 里置 originalButton = YES
// ---------------------------------------------------------------------------
%hook SBDashBoardViewController
- (void)viewDidLoad {
    g_speakTruth = YES;
    %orig;
}
%end

// ---------------------------------------------------------------------------
// 3) 启用 X 手势总开关
// ---------------------------------------------------------------------------
%hook SBHomeGestureSettings
- (bool)isHomeGestureEnabled {
    return YES;
}
%end

// ---------------------------------------------------------------------------
// 4) 显示底部小白条
// ---------------------------------------------------------------------------
%hook SBFHomeGrabberSettings
- (bool)isEnabled {
    return YES;
}
%end

// ---------------------------------------------------------------------------
// 5) 锁屏隐藏"按下主屏幕按钮以解锁"提示
// ---------------------------------------------------------------------------
%hook SBDashBoardTeachableMomentsContainerViewController
- (void)_updateTextLabel {
}
%end
