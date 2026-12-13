// 启用 X 手势 (XGesture) v1.3
// 目标: iPhone 8 (A11) / iOS 16.7.16 / RootHide Dopamine
//
// v1.3 策略转变 (重要):
//   v1.0 / v1.2 都靠骗 BSPlatform.homeButtonType = 2 来启动手势引擎。
//   但同一个开关同时决定「屏幕按多大尺寸排版」, 一骗就全乱:
//   红状态栏 / 锁屏比例变大 / 手电筒被挤出 / 键盘多一圈。
//
//   v1.3 不再碰身份, 改为直接打开手势引擎自身的闸门:
//     SBHomeGestureInteraction.isEnabled
//     SBSystemGestureManager._shouldEnableSystemGestureWithType:
//     SBHomeGestureSettings.isHomeGestureEnabled
//   同时把控制中心在底部中间的区域让出来, 只保留左右两侧角落可上滑呼出。

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

// 手势识别器是否真的被创建过 (创建了才认为手势引擎活了)
static BOOL g_homeGestureReady = NO;

#pragma mark - 诊断日志

static void XGLog(NSString *fmt, ...) {
    @autoreleasepool {
        va_list ap;
        va_start(ap, fmt);
        NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:ap];
        va_end(ap);

        NSString *line = [NSString stringWithFormat:@"[%@] %@\n",
                          [NSDate date], msg];
        NSFileManager *fm = [NSFileManager defaultManager];
        NSString *dir = @"/var/mobile/Library/Logs";
        [fm createDirectoryAtPath:dir
      withIntermediateDirectories:YES
                       attributes:nil
                            error:nil];
        NSString *path = [dir stringByAppendingPathComponent:@"xgesture.log"];
        if (![fm fileExistsAtPath:path]) {
            [line writeToFile:path atomically:YES
                     encoding:NSUTF8StringEncoding error:nil];
        } else {
            NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
            [fh seekToEndOfFile];
            [fh writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
            [fh closeFile];
        }
    }
}

#pragma mark - 1) 打开手势引擎的三道闸门

%hook SBHomeGestureSettings
- (bool)isHomeGestureEnabled {
    return YES;
}
%end

%hook SBFHomeGrabberSettings
- (bool)isEnabled {
    return YES;
}
%end

%hook SBHomeGestureInteraction
- (bool)isEnabled {
    static int once = 0;
    if (once < 3) { once++; XGLog(@"[gate] SBHomeGestureInteraction.isEnabled queried"); }
    return YES;
}
%end

%hook SBSystemGestureManager
- (bool)_shouldEnableSystemGestureWithType:(unsigned long long)arg1 {
    return YES;
}
- (bool)_isGestureWithTypeAllowed:(unsigned long long)arg1 {
    return YES;
}
%end

#pragma mark - 2) 关键: 真的把底部上滑手势造出来

%hook SBHomeGesturePanGestureRecognizer

+ (id)homeGesturePanGestureRecognizerWithTarget:(id)arg1 action:(SEL)arg2 {
    g_homeGestureReady = YES;
    XGLog(@"[ok] homeGesturePanGestureRecognizer CREATED (factory)");
    return %orig;
}

- (id)initWithTarget:(id)arg1 action:(SEL)arg2 type:(long long)arg3 options:(unsigned long long)arg4 {
    id r = %orig;
    g_homeGestureReady = YES;
    XGLog(@"[ok] homeGesturePanGestureRecognizer init type=%lld", arg3);
    return r;
}

%end

#pragma mark - 3) 禁用 Home 键 (保留 Touch ID 指纹)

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

// 熄灭按压触感 (那个"哒"一下的震动)
%hook SBHomeHardwareButton
- (void)setHapticType:(long long)arg1 {
    static int once = 0;
    if (once < 3) { once++; XGLog(@"[haptic] setHapticType:%lld -> forcing 0", arg1); }
    %orig(0);
}
%end

#pragma mark - 4) 控制中心让出底部中间区域
// 手势引擎活了之后, 底部上滑会被控制中心和 home 手势同时抢。
// 这里让控制中心只吃屏幕左右两侧 (各 22%), 中间 56% 交给手势。

%hook SBGrabberTongue

- (bool)_shouldReceiveTouch:(id)arg1 {
    if (g_homeGestureReady) {
        CGPoint p = [arg1 locationInView:nil];
        CGFloat w = [UIScreen mainScreen].bounds.size.width;
        if (w > 0 && p.x > w * 0.22 && p.x < w * 0.78) {
            return NO;
        }
    }
    return %orig;
}

- (bool)gestureRecognizer:(id)arg1 shouldReceiveTouch:(id)arg2 {
    if (g_homeGestureReady) {
        CGPoint p = [arg2 locationInView:nil];
        CGFloat w = [UIScreen mainScreen].bounds.size.width;
        if (w > 0 && p.x > w * 0.22 && p.x < w * 0.78) {
            return NO;
        }
    }
    return %orig;
}

%end

#pragma mark - 5) 锁屏隐藏"按下主屏幕按钮以解锁"

%hook SBDashBoardTeachableMomentsContainerViewController
- (void)_updateTextLabel {
}
%end
