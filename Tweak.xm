// 启用 X 手势 (XGesture) v1.3.2  —— 探测 + 强行放行
// 目标: iPhone 8 (A11) / iOS 16.7.16 / RootHide Dopamine
//
// 依据 v1.3.1 日志确认的事实:
//   SBHomeGesturePanGestureRecognizer 已经创建, 并且以 type=44/57/8/45
//   注册进了 SBSystemGestureManager (主屏/应用/锁屏/浮窗四套场景都注册了)。
//   也就是说: 闸门已开、识别器已就位, 但上滑时它不响应。
//
// v1.3.2 因此只做两件事:
//   1) 在"识别器是否开始"这一层埋探针, 记录 _shouldBegin / gestureRecognizerShouldBegin
//      的真实返回值, 看系统到底拒绝在哪一步
//   2) 同时把它强行放行 (return YES), 如果有效就一步到位
//
//   Home 键保持完全不禁用 (无任何破坏性操作)。

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

static BOOL g_homeGestureReady = NO;

#pragma mark - 日志 (每条限流, 防止刷爆)

static void XGLogRaw(NSString *msg) {
    @autoreleasepool {
        NSString *line = [NSString stringWithFormat:@"[%@] %@\n", [NSDate date], msg];
        NSFileManager *fm = [NSFileManager defaultManager];
        NSString *dir = @"/var/mobile/Library/Logs";
        [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
        NSString *path = [dir stringByAppendingPathComponent:@"xgesture.log"];
        if (![fm fileExistsAtPath:path]) {
            [line writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil];
        } else {
            NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
            [fh seekToEndOfFile];
            [fh writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
            [fh closeFile];
        }
    }
}

static void XGLog(NSString *fmt, ...) {
    @autoreleasepool {
        va_list ap;
        va_start(ap, fmt);
        NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:ap];
        va_end(ap);
        XGLogRaw(msg);
    }
}

// 限流: 同一类日志最多记 N 次
static BOOL XGLimited(const char *key, int limit) {
    static NSMutableDictionary *counts = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ counts = [NSMutableDictionary new]; });
    NSString *k = [NSString stringWithUTF8String:key];
    @synchronized (counts) {
        int c = [[counts objectForKey:k] intValue];
        if (c >= limit) return NO;
        [counts setObject:@(c + 1) forKey:k];
        return YES;
    }
}

#pragma mark - 1) 闸门 (保持)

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
    return YES;
}
%end

%hook SBSystemGestureManager
- (bool)_shouldEnableSystemGestureWithType:(unsigned long long)arg1 {
    return YES;
}
%end

#pragma mark - 2) 识别器: 记录 + 强行放行

%hook SBHomeGesturePanGestureRecognizer

+ (id)homeGesturePanGestureRecognizerWithTarget:(id)arg1 action:(SEL)arg2 {
    g_homeGestureReady = YES;
    return %orig;
}

- (id)initWithTarget:(id)arg1 action:(SEL)arg2 type:(long long)arg3 options:(unsigned long long)arg4 {
    id r = %orig;
    g_homeGestureReady = YES;
    if (XGLimited("pan_init", 6)) {
        unsigned long long e = 999;
        if ([r respondsToSelector:@selector(edges)]) {
            e = (unsigned long long)[r edges];
        }
        XGLog(@"[pan] init type=%lld edges=%llu  (1=bottom 2=top 4=left 8=right)", arg3, e);
    }
    return r;
}

// 关键: 系统在这里判断"这次上滑要不要响应"
- (bool)_shouldBegin {
    bool orig = %orig;
    if (XGLimited("shouldBegin", 10)) {
        if (orig) {
            XGLog(@"[pan] _shouldBegin = %d (orig allowed)", orig);
        } else {
            XGLog(@"[pan] _shouldBegin = %d (orig BLOCKED -> forcing YES)", orig);
        }
    }
    return YES;
}

%end

#pragma mark - 3) 交互层: 记录手势是否被接住

%hook SBHomeGestureInteraction

- (bool)gestureRecognizerShouldBegin:(id)arg1 {
    bool orig = %orig;
    if (XGLimited("grShouldBegin", 10)) {
        if (orig) {
            XGLog(@"[interaction] gestureRecognizerShouldBegin = %d", orig);
        } else {
            XGLog(@"[interaction] gestureRecognizerShouldBegin = %d (BLOCKED -> forcing YES)", orig);
        }
    }
    return YES;
}

- (void)_handleGestureRecognizer:(id)arg1 {
    if (XGLimited("handleGR", 10)) {
        XGLog(@"[interaction] _handleGestureRecognizer %@", NSStringFromClass([arg1 class]));
    }
    %orig;
}

%end

#pragma mark - 4) 手势管理器: 记录它把这次手势归成什么类型

%hook SBFluidSwitcherGestureManager

- (long long)_gestureTypeForGestureRecognizer:(id)arg1 {
    long long t = %orig;
    if (XGLimited("gestureType", 12)) {
        XGLog(@"[manager] gestureType(%@) = %lld",
              NSStringFromClass([arg1 class]), t);
    }
    return t;
}

%end

#pragma mark - 5) 锁屏隐藏"按下主屏幕按钮以解锁"

%hook SBDashBoardTeachableMomentsContainerViewController
- (void)_updateTextLabel {
}
%end
