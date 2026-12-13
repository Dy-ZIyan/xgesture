// 启用 X 手势 (XGesture) v1.3.1  —— 安全版
// 目标: iPhone 8 (A11) / iOS 16.7.16 / RootHide Dopamine
//
// v1.3.1 相对 v1.3 的唯一变化:
//   ★ 彻底移除 Home 键禁用与震动拦截 ★
//   原因: v1.3 先禁用了 Home 键, 但手势引擎并没有真的启动,
//         导致用户失去退出应用的手段。这一版绝不再碰 Home 键。
//
//   保留: 三个手势闸门 + 识别器创建探针 + 控制中心让路 + 日志。
//   目的: Home 键完全正常的前提下, 确认手势引擎到底卡在哪一步。

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

static BOOL g_homeGestureReady = NO;

#pragma mark - 日志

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

#pragma mark - 1) 手势闸门

%hook SBHomeGestureSettings
- (bool)isHomeGestureEnabled {
    static int once = 0;
    if (once < 3) { once++; XGLog(@"[gate] SBHomeGestureSettings.isHomeGestureEnabled"); }
    return YES;
}
%end

%hook SBFHomeGrabberSettings
- (bool)isEnabled {
    return YES;
}
%end

%hook SBHomeGestureInteraction
- (id)initWithSystemGestureManager:(id)arg1 delegate:(id)arg2 {
    XGLog(@"[ok] SBHomeGestureInteraction INIT");
    return %orig;
}
- (bool)isEnabled {
    static int once = 0;
    if (once < 3) { once++; XGLog(@"[gate] SBHomeGestureInteraction.isEnabled"); }
    return YES;
}
%end

%hook SBSystemGestureManager
- (void)addGestureRecognizer:(id)arg1 withType:(unsigned long long)arg2 {
    XGLog(@"[sys] add %@ type=%llu", NSStringFromClass([arg1 class]), arg2);
    %orig;
}
- (bool)_shouldEnableSystemGestureWithType:(unsigned long long)arg1 {
    return YES;
}
%end

#pragma mark - 2) 识别器创建探针

%hook SBHomeGesturePanGestureRecognizer

+ (id)homeGesturePanGestureRecognizerWithTarget:(id)arg1 action:(SEL)arg2 {
    g_homeGestureReady = YES;
    XGLog(@"[OK] pan recognizer CREATED (factory)");
    return %orig;
}

- (id)initWithTarget:(id)arg1 action:(SEL)arg2 type:(long long)arg3 options:(unsigned long long)arg4 {
    id r = %orig;
    g_homeGestureReady = YES;
    XGLog(@"[OK] pan recognizer init type=%lld", arg3);
    return r;
}

%end

#pragma mark - 3) 控制中心让路 (只有手势识别器真的创建后才让)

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

%end

#pragma mark - 4) 锁屏隐藏"按下主屏幕按钮以解锁"

%hook SBDashBoardTeachableMomentsContainerViewController
- (void)_updateTextLabel {
}
%end
