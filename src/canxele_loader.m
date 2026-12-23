// C:\Users\xin chao\.gemini\antigravity\scratch\canxele_riorise\src\canxele_loader.m
// Objective-C / canxele_loader.m / iOS 15.6+ / arm64 / target: com.novabits.riorise (RioRise 4.18.4 / 2.12.3)
// Clean "canxelo" build: NSURLError -3000 download fix + working Camera View Lock (Full Lock / Vertical Pitch Lock)
// via pure ObjC UITouch/UIApplication table swaps + hot-reloadable minimal menu. Zero CydiaSubstrate, zero RWX.

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <mach-o/dyld.h>
#import <unistd.h>

// ============================================================================
// Configuration
// ============================================================================
static NSString * const kBrandName          = @"canxelo";
static NSString * const kDirName            = @"canxelo";
static NSString * const kMenuFileName       = @"menu.html";
static NSString * const kDebugLogFileName   = @"canxelo_debug.log";
static NSString * const kMenuVersionMarker  = @"<!-- canxelo-v5 -->";
static const NSTimeInterval kAttachDelaySec = 2.0;
static const CGFloat kToggleWidth           = 88.0;
static const CGFloat kToggleHeight          = 34.0;
static const CGFloat kPanelWidth            = 370.0;
static const CGFloat kPanelHeight           = 255.0;
static const CGFloat kSafeMargin            = 12.0;
static const NSUInteger kMaxLogLines        = 150;

typedef struct {
    BOOL lockEnabled;
    int lockMode;         // 0 = Full Camera Lock, 1 = Vertical Pitch Lock (horizontal look only)
    float zoneStartPct;   // 0.30 .. 0.75 (default 0.50 = right half of screen)
} CanxeloState;

// ============================================================================
// Clean minimal "canxelo" menu HTML (no unused toggles, no third-party info)
// ============================================================================
static NSString * const kDefaultMenuHTML =
@"<!-- canxelo-v5 -->"
@"<!doctype html><html lang='vi'><head><meta charset='utf-8'>"
@"<meta name='viewport' content='width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no'>"
@"<style>"
@"*{box-sizing:border-box;margin:0;padding:0;-webkit-user-select:none;font-family:-apple-system,system-ui,sans-serif;}"
@"body{background:rgba(24,29,38,0.94);color:#e5e7eb;font-size:13px;overflow:hidden;height:100vh;display:flex;flex-direction:column;}"
@".tabs{display:flex;align-items:center;gap:6px;padding:8px 10px;background:rgba(16,20,27,0.92);border-bottom:1px solid rgba(255,255,255,0.08);}"
@".brand{font-weight:800;font-size:14px;letter-spacing:.6px;color:#38bdf8;margin-right:6px;white-space:nowrap;}"
@".tab{flex:1;text-align:center;padding:6px;border-radius:8px;font-size:11.5px;font-weight:700;color:#94a3b8;background:transparent;border:none;}"
@".tab.active{background:#0ea5e9;color:#ffffff;}"
@".content{flex:1;overflow-y:auto;padding:10px 12px;-webkit-overflow-scrolling:touch;}"
@".pane{display:none;flex-direction:column;gap:9px;}"
@".pane.active{display:flex;}"
@".sec{font-size:11px;font-weight:800;color:#cbd5e1;letter-spacing:.4px;padding-left:8px;border-left:3px solid #0ea5e9;}"
@".row{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:9px 11px;border-radius:9px;background:rgba(48,57,71,0.72);border:1px solid rgba(255,255,255,0.06);}"
@".lbl{font-size:12.5px;color:#f1f5f9;flex:1;}"
@".val{font-size:12px;font-weight:700;color:#38bdf8;min-width:38px;text-align:right;}"
@".sw{position:relative;width:44px;height:24px;flex-shrink:0;}"
@".sw input{opacity:0;width:0;height:0;}"
@".sl{position:absolute;inset:0;background:#475569;border-radius:24px;transition:.18s;}"
@".sl:before{content:'';position:absolute;height:20px;width:20px;left:2px;top:2px;background:#fff;border-radius:50%;transition:.18s;}"
@".sw input:checked + .sl{background:#0ea5e9;}"
@".sw input:checked + .sl:before{transform:translateX(20px);}"
@"input[type=range]{-webkit-appearance:none;width:115px;height:4px;border-radius:4px;background:#475569;outline:none;}"
@"input[type=range]::-webkit-slider-thumb{-webkit-appearance:none;width:16px;height:16px;border-radius:50%;background:#ffffff;border:2px solid #0ea5e9;}"
@"select{background:rgba(28,34,44,0.96);color:#38bdf8;border:1px solid rgba(56,189,248,0.35);border-radius:7px;padding:5px 8px;font-size:12px;font-weight:600;outline:none;}"
@".btnrow{display:flex;gap:6px;}"
@".btn{flex:1;padding:7px 6px;border-radius:8px;border:1px solid rgba(56,189,248,0.4);background:rgba(14,165,233,0.18);color:#e0f2fe;font-weight:700;font-size:11.5px;}"
@".logbox{background:rgba(10,13,18,0.94);border:1px solid rgba(255,255,255,0.08);border-radius:8px;padding:8px;font-family:ui-monospace,Menlo,monospace;font-size:10px;line-height:1.35;color:#93c5fd;white-space:pre-wrap;word-break:break-all;height:125px;overflow-y:auto;user-select:text;-webkit-user-select:text;}"
@"</style></head><body>"
@"<div class='tabs'>"
@"  <span class='brand'>canxelo</span>"
@"  <button class='tab active' onclick='setTab(0,this)'>KHÓA GÓC NHÌN</button>"
@"  <button class='tab' onclick='setTab(1,this)'>HỆ THỐNG</button>"
@"</div>"
@"<div class='content'>"
@"  <div class='pane active' id='p0'>"
@"    <div class='sec'>AUTO LOCK</div>"
@"    <div class='row'><span class='lbl'>Khóa góc nhìn</span><label class='sw'><input type='checkbox' id='lockEnabled' onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Chế độ khóa</span><select id='lockMode' onchange='sync()'><option value='0'>Khóa toàn bộ</option><option value='1'>Khóa trục dọc (Giữ ngang)</option></select></div>"
@"    <div class='row'><span class='lbl'>Vùng khóa (bên phải)</span><input type='range' id='zoneStart' min='30' max='75' step='5' value='50' oninput='sync()'><span class='val' id='v_zoneStart'>50%</span></div>"
@"  </div>"
@"  <div class='pane' id='p1'>"
@"    <div class='btnrow'>"
@"      <button class='btn' onclick='cmd(\"reload\")'>Reload</button>"
@"      <button class='btn' onclick='cmd(\"refreshLog\")'>Cập nhật Log</button>"
@"      <button class='btn' id='copyBtn' onclick='cmd(\"copyLog\")'>Copy Log</button>"
@"    </div>"
@"    <div class='logbox' id='logbox'>...</div>"
@"  </div>"
@"</div>"
@"<script>"
@"function setTab(i,el){document.querySelectorAll('.tab').forEach(b=>b.classList.remove('active'));el.classList.add('active');document.querySelectorAll('.pane').forEach((p,idx)=>p.classList.toggle('active',idx===i));if(i===1)cmd('refreshLog');}"
@"function sync(){const s={lockEnabled:g('lockEnabled').checked,lockMode:parseInt(g('lockMode').value,10),zoneStartPct:parseInt(g('zoneStart').value,10)/100.0};g('v_zoneStart').textContent=g('zoneStart').value+'%';if(window.webkit&&webkit.messageHandlers.canxeloBridge){webkit.messageHandlers.canxeloBridge.postMessage({type:'state',data:s});}}"
@"function cmd(name){if(window.webkit&&webkit.messageHandlers.canxeloBridge){webkit.messageHandlers.canxeloBridge.postMessage({type:'cmd',name:name});}}"
@"function g(id){return document.getElementById(id);}"
@"window.setCanxeloLog=function(txt){const b=g('logbox');b.textContent=txt||'(trống)';b.scrollTop=b.scrollHeight;};"
@"window.onCanxeloCopied=function(){const c=g('copyBtn');c.textContent='Đã Copy!';setTimeout(()=>{c.textContent='Copy Log';},1200);};"
@"sync();"
@"</script></body></html>";

// ============================================================================
// ObjC table-swap registry + clean reverse path
// ============================================================================
typedef struct {
    Class cls;
    SEL sel;
    IMP origImp;
    BOOL isClassMethod;
} SwizzleRecord;

static SwizzleRecord gSwizzles[16];
static int gSwizzleCount = 0;

static IMP install_table_swap(Class cls, SEL sel, BOOL isClassMethod, id blockImpl) {
    if (!cls || !sel || !blockImpl) return NULL;
    Method m = isClassMethod ? class_getClassMethod(cls, sel) : class_getInstanceMethod(cls, sel);
    if (!m) return NULL;
    IMP orig = method_getImplementation(m);
    IMP rep = imp_implementationWithBlock(blockImpl);
    if (!rep) return NULL;
    method_setImplementation(m, rep);
    if (gSwizzleCount < 16) {
        gSwizzles[gSwizzleCount++] = (SwizzleRecord){ cls, sel, orig, isClassMethod };
    }
    return orig;
}

static void restore_all_table_swaps(void) {
    for (int i = gSwizzleCount - 1; i >= 0; i--) {
        SwizzleRecord r = gSwizzles[i];
        Method m = r.isClassMethod ? class_getClassMethod(r.cls, r.sel) : class_getInstanceMethod(r.cls, r.sel);
        if (m && r.origImp) {
            method_setImplementation(m, r.origImp);
        }
    }
    gSwizzleCount = 0;
}

// ============================================================================
// Overlay & Camera View Lock Host
// ============================================================================
@interface CanxeloHost : NSObject <WKScriptMessageHandler>
@property (nonatomic, strong) UIButton *toggleButton;
@property (nonatomic, strong) UIView *panelContainer;
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) id launchObserver;
@property (nonatomic, strong) id terminateObserver;
@property (nonatomic, strong) NSMutableArray<NSString *> *logLines;
@property (nonatomic, strong) NSMapTable<UITouch *, NSValue *> *lockedTouchAnchors;
@property (nonatomic, assign) BOOL installed;
@property (nonatomic, assign) BOOL hooksInstalled;
@property (nonatomic, assign) CanxeloState state;
@end

@implementation CanxeloHost

+ (instancetype)sharedHost {
    static CanxeloHost *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[CanxeloHost alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _logLines = [NSMutableArray array];
        _lockedTouchAnchors = [NSMapTable weakToStrongObjectsMapTable];
        _state.lockEnabled = NO;
        _state.lockMode = 0;
        _state.zoneStartPct = 0.50f;
    }
    return self;
}

- (NSURL *)canxeloDirURL {
    NSArray<NSURL *> *docs = [[NSFileManager defaultManager] URLsForDirectory:NSDocumentDirectory
                                                                    inDomains:NSUserDomainMask];
    NSURL *docRoot = docs.firstObject;
    if (!docRoot) return nil;
    NSURL *dirURL = [docRoot URLByAppendingPathComponent:kDirName isDirectory:YES];
    [[NSFileManager defaultManager] createDirectoryAtURL:dirURL
                             withIntermediateDirectories:YES
                                              attributes:nil
                                                   error:nil];
    return dirURL;
}

- (void)appendLog:(NSString *)line {
    if (!line.length) return;
    @synchronized (self.logLines) {
        [self.logLines addObject:line];
        while (self.logLines.count > kMaxLogLines) {
            [self.logLines removeObjectAtIndex:0];
        }
    }
}

- (BOOL)isCanxeloView:(UIView *)view {
    if (!view) return NO;
    if (self.toggleButton && (view == self.toggleButton || [view isDescendantOfView:self.toggleButton])) return YES;
    if (self.panelContainer && (view == self.panelContainer || [view isDescendantOfView:self.panelContainer])) return YES;
    return NO;
}

- (void)installHooks {
    if (self.hooksInstalled) return;
    self.hooksInstalled = YES;

    // 1. FIX NSURLErrorDomain Code=-3000 ("Cannot create file") under Lcsign/LiveContainer
    Class cfgCls = [NSURLSessionConfiguration class];
    SEL bgWithIdSel = @selector(backgroundSessionConfigurationWithIdentifier:);
    if (cfgCls && class_getClassMethod(cfgCls, bgWithIdSel)) {
        install_table_swap(cfgCls, bgWithIdSel, YES, ^NSURLSessionConfiguration *(id selfCls, NSString *ident) {
            [[CanxeloHost sharedHost] appendLog:[NSString stringWithFormat:@"[FIX] BGSession(%@) -> default", ident ?: @""]];
            return [NSURLSessionConfiguration defaultSessionConfiguration];
        });
    }
    SEL bgLegacySel = NSSelectorFromString(@"backgroundSessionConfiguration:");
    if (cfgCls && class_getClassMethod(cfgCls, bgLegacySel)) {
        install_table_swap(cfgCls, bgLegacySel, YES, ^NSURLSessionConfiguration *(id selfCls, NSString *ident) {
            return [NSURLSessionConfiguration defaultSessionConfiguration];
        });
    }

    // 2. Working Camera View Lock via UITouch anchor tracking in UIWindow sendEvent: + UITouch locationInView:
    Class touchCls = [UITouch class];
    SEL locSel = @selector(locationInView:);
    SEL prevLocSel = @selector(previousLocationInView:);
    __block IMP origLocImp = NULL;
    __block IMP origPrevLocImp = NULL;

    // Track touch start points in window coordinates when phase == Began
    Class winCls = [UIWindow class];
    SEL sendEvSel = @selector(sendEvent:);
    if (winCls && class_getInstanceMethod(winCls, sendEvSel)) {
        __block IMP origSendEv = NULL;
        origSendEv = install_table_swap(winCls, sendEvSel, NO, ^(UIWindow *win, UIEvent *event) {
            CanxeloHost *host = [CanxeloHost sharedHost];
            if (host.state.lockEnabled && event.type == UIEventTypeTouches) {
                for (UITouch *t in [event allTouches]) {
                    if ([host isCanxeloView:t.view]) continue;
                    if (t.phase == UITouchPhaseBegan) {
                        CGPoint wpt = origLocImp
                            ? ((CGPoint (*)(id, SEL, UIView *))origLocImp)(t, locSel, win)
                            : CGPointZero;
                        CGFloat thresholdX = win.bounds.size.width * host.state.zoneStartPct;
                        if (wpt.x >= thresholdX) {
                            @synchronized (host.lockedTouchAnchors) {
                                [host.lockedTouchAnchors setObject:[NSValue valueWithCGPoint:wpt] forKey:t];
                            }
                        }
                    } else if (t.phase == UITouchPhaseEnded || t.phase == UITouchPhaseCancelled) {
                        // Keep anchor through Ended delivery, then clean up on next runloop turn
                        dispatch_async(dispatch_get_main_queue(), ^{
                            @synchronized (host.lockedTouchAnchors) {
                                [host.lockedTouchAnchors removeObjectForKey:t];
                            }
                        });
                    }
                }
            }
            if (origSendEv) {
                ((void (*)(id, SEL, UIEvent *))origSendEv)(win, sendEvSel, event);
            }
        });
    }

    if (touchCls && class_getInstanceMethod(touchCls, locSel)) {
        origLocImp = install_table_swap(touchCls, locSel, NO, ^CGPoint(UITouch *t, UIView *view) {
            CGPoint realPt = origLocImp ? ((CGPoint (*)(id, SEL, UIView *))origLocImp)(t, locSel, view) : CGPointZero;
            CanxeloHost *host = [CanxeloHost sharedHost];
            if (!host.state.lockEnabled || [host isCanxeloView:view] || [host isCanxeloView:t.view]) {
                return realPt;
            }
            NSValue *anchorVal = nil;
            @synchronized (host.lockedTouchAnchors) {
                anchorVal = [host.lockedTouchAnchors objectForKey:t];
            }
            if (!anchorVal) return realPt;

            CGPoint anchorWin = [anchorVal CGPointValue];
            UIWindow *win = t.window;
            CGPoint anchorInView = (view && win) ? [win convertPoint:anchorWin toView:view] : anchorWin;
            if (host.state.lockMode == 0) {
                // Full Camera Lock: freeze both X and Y drag deltas
                return anchorInView;
            } else {
                // Vertical Pitch Lock: allow horizontal X look, freeze vertical Y
                return CGPointMake(realPt.x, anchorInView.y);
            }
        });
    }

    if (touchCls && class_getInstanceMethod(touchCls, prevLocSel)) {
        origPrevLocImp = install_table_swap(touchCls, prevLocSel, NO, ^CGPoint(UITouch *t, UIView *view) {
            CGPoint realPt = origPrevLocImp ? ((CGPoint (*)(id, SEL, UIView *))origPrevLocImp)(t, prevLocSel, view) : CGPointZero;
            CanxeloHost *host = [CanxeloHost sharedHost];
            if (!host.state.lockEnabled || [host isCanxeloView:view] || [host isCanxeloView:t.view]) {
                return realPt;
            }
            NSValue *anchorVal = nil;
            @synchronized (host.lockedTouchAnchors) {
                anchorVal = [host.lockedTouchAnchors objectForKey:t];
            }
            if (!anchorVal) return realPt;

            CGPoint anchorWin = [anchorVal CGPointValue];
            UIWindow *win = t.window;
            CGPoint anchorInView = (view && win) ? [win convertPoint:anchorWin toView:view] : anchorWin;
            if (host.state.lockMode == 0) {
                return anchorInView;
            } else {
                return CGPointMake(realPt.x, anchorInView.y);
            }
        });
    }

    [self appendLog:@"[canxelo] Ready (v5 Camera Lock + Download Fix)"];
}

- (NSURL *)menuFileURL {
    NSURL *dirURL = [self canxeloDirURL];
    if (!dirURL) return nil;
    NSURL *fileURL = [dirURL URLByAppendingPathComponent:kMenuFileName isDirectory:NO];
    BOOL shouldWrite = ![[NSFileManager defaultManager] fileExistsAtPath:fileURL.path];
    if (!shouldWrite) {
        NSString *existing = [NSString stringWithContentsOfURL:fileURL encoding:NSUTF8StringEncoding error:nil];
        if (existing && ![existing containsString:kMenuVersionMarker] && ![existing containsString:@"<!-- custom -->"]) {
            shouldWrite = YES;
        }
    }
    if (shouldWrite) {
        [kDefaultMenuHTML writeToURL:fileURL atomically:YES encoding:NSUTF8StringEncoding error:nil];
    }
    return fileURL;
}

- (UIWindow *)activeKeyWindow {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (scene.activationState != UISceneActivationStateForegroundActive) continue;
        if ([scene isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *ws = (UIWindowScene *)scene;
            for (UIWindow *w in ws.windows) {
                if (w.isKeyWindow && !w.isHidden) return w;
            }
            if (ws.windows.firstObject) return ws.windows.firstObject;
        }
    }
    return nil;
}

- (void)installOverlay {
    if (self.installed) return;
    UIWindow *hostWindow = [self activeKeyWindow];
    if (!hostWindow) {
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [weakSelf installOverlay];
        });
        return;
    }
    self.installed = YES;

    CGRect bounds = hostWindow.bounds;
    CGFloat startX = kSafeMargin;
    CGFloat startY = MAX(44.0, hostWindow.safeAreaInsets.top + kSafeMargin);

    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.frame = CGRectMake(startX, startY, kToggleWidth, kToggleHeight);
    [btn setTitle:kBrandName forState:UIControlStateNormal];
    [btn setTitleColor:[UIColor colorWithRed:0.49 green:0.83 blue:0.99 alpha:1.0] forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont boldSystemFontOfSize:13.0];
    btn.backgroundColor = [UIColor colorWithRed:0.08 green:0.10 blue:0.14 alpha:0.90];
    btn.layer.cornerRadius = kToggleHeight / 2.0;
    btn.layer.borderWidth = 1.0;
    btn.layer.borderColor = [UIColor colorWithRed:0.22 green:0.74 blue:0.97 alpha:0.60].CGColor;
    btn.layer.zPosition = 9999.0;
    [btn addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleDrag:)];
    [btn addGestureRecognizer:pan];
    [hostWindow addSubview:btn];
    self.toggleButton = btn;

    CGFloat pw = MIN(kPanelWidth, bounds.size.width - kSafeMargin * 2.0);
    CGFloat ph = MIN(kPanelHeight, bounds.size.height - kSafeMargin * 2.0);
    CGFloat px = (bounds.size.width - pw) / 2.0;
    CGFloat py = (bounds.size.height - ph) / 2.0;

    UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(px, py, pw, ph)];
    panel.backgroundColor = [UIColor colorWithRed:0.10 green:0.12 blue:0.16 alpha:0.94];
    panel.layer.cornerRadius = 14.0;
    panel.layer.borderWidth = 1.0;
    panel.layer.borderColor = [UIColor colorWithRed:0.22 green:0.74 blue:0.97 alpha:0.45].CGColor;
    panel.clipsToBounds = YES;
    panel.hidden = YES;
    panel.layer.zPosition = 9998.0;

    UIView *dragBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, pw, 26.0)];
    dragBar.backgroundColor = [UIColor colorWithRed:0.07 green:0.09 blue:0.12 alpha:0.96];
    UILabel *barTitle = [[UILabel alloc] initWithFrame:CGRectMake(12, 0, 120, 26.0)];
    barTitle.text = kBrandName;
    barTitle.textColor = [UIColor colorWithRed:0.49 green:0.83 blue:0.99 alpha:1.0];
    barTitle.font = [UIFont boldSystemFontOfSize:12.0];
    [dragBar addSubview:barTitle];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(pw - 32.0, 2.0, 24.0, 22.0);
    [closeBtn setTitle:@"X" forState:UIControlStateNormal];
    [closeBtn setTitleColor:[UIColor colorWithRed:0.97 green:0.44 blue:0.44 alpha:1.0] forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:12.0];
    [closeBtn addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];
    [dragBar addSubview:closeBtn];

    UIPanGestureRecognizer *panelPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePanelDrag:)];
    [dragBar addGestureRecognizer:panelPan];
    [panel addSubview:dragBar];

    WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
    [cfg.userContentController addScriptMessageHandler:self name:@"canxeloBridge"];
    WKWebView *wv = [[WKWebView alloc] initWithFrame:CGRectMake(0, 26.0, pw, ph - 26.0) configuration:cfg];
    wv.opaque = NO;
    wv.backgroundColor = [UIColor clearColor];
    wv.scrollView.backgroundColor = [UIColor clearColor];
    [panel addSubview:wv];
    self.webView = wv;

    [hostWindow addSubview:panel];
    self.panelContainer = panel;

    [self reloadMenu];
}

- (void)updatePillStyle {
    if (!self.toggleButton) return;
    if (self.state.lockEnabled) {
        self.toggleButton.layer.borderColor = [UIColor colorWithRed:0.13 green:0.77 blue:0.37 alpha:0.95].CGColor;
        [self.toggleButton setTitleColor:[UIColor colorWithRed:0.53 green:0.94 blue:0.67 alpha:1.0] forState:UIControlStateNormal];
    } else {
        self.toggleButton.layer.borderColor = [UIColor colorWithRed:0.22 green:0.74 blue:0.97 alpha:0.60].CGColor;
        [self.toggleButton setTitleColor:[UIColor colorWithRed:0.49 green:0.83 blue:0.99 alpha:1.0] forState:UIControlStateNormal];
    }
}

- (NSString *)joinedLogs {
    @synchronized (self.logLines) {
        return [self.logLines componentsJoinedByString:@"\n"] ?: @"";
    }
}

- (void)userContentController:(WKUserContentController *)userContentController
      didReceiveScriptMessage:(WKScriptMessage *)message {
    if (![message.body isKindOfClass:[NSDictionary class]]) return;
    NSDictionary *body = (NSDictionary *)message.body;
    NSString *type = body[@"type"];
    if ([type isEqualToString:@"state"]) {
        NSDictionary *d = body[@"data"];
        if ([d isKindOfClass:[NSDictionary class]]) {
            CanxeloState st = self.state;
            st.lockEnabled  = [d[@"lockEnabled"] boolValue];
            st.lockMode     = [d[@"lockMode"] intValue];
            st.zoneStartPct = MAX(0.20f, MIN(0.85f, [d[@"zoneStartPct"] floatValue]));
            self.state = st;
            if (!st.lockEnabled) {
                @synchronized (self.lockedTouchAnchors) {
                    [self.lockedTouchAnchors removeAllObjects];
                }
            }
            [self updatePillStyle];
            [self appendLog:[NSString stringWithFormat:@"[LOCK] enabled=%d mode=%d zone=%.0f%%",
                             st.lockEnabled, st.lockMode, st.zoneStartPct * 100.0f]];
        }
    } else if ([type isEqualToString:@"cmd"]) {
        NSString *name = body[@"name"];
        if ([name isEqualToString:@"reload"]) {
            [self reloadMenu];
        } else if ([name isEqualToString:@"refreshLog"]) {
            [self pushLogsToWebView];
        } else if ([name isEqualToString:@"copyLog"]) {
            [UIPasteboard generalPasteboard].string = [self joinedLogs];
            [self.webView evaluateJavaScript:@"window.onCanxeloCopied && window.onCanxeloCopied();" completionHandler:nil];
        }
    }
}

- (void)pushLogsToWebView {
    NSString *joined = [self joinedLogs];
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:@[joined] options:0 error:nil];
    if (!jsonData) return;
    NSString *jsonArr = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
    NSString *js = [NSString stringWithFormat:@"window.setCanxeloLog && window.setCanxeloLog((%@)[0]);", jsonArr];
    [self.webView evaluateJavaScript:js completionHandler:nil];
}

- (void)reloadMenu {
    NSURL *fileURL = [self menuFileURL];
    if (fileURL && [[NSFileManager defaultManager] fileExistsAtPath:fileURL.path]) {
        [self.webView loadFileURL:fileURL allowingReadAccessToURL:fileURL.URLByDeletingLastPathComponent];
    } else {
        [self.webView loadHTMLString:kDefaultMenuHTML baseURL:nil];
    }
}

- (void)togglePanel {
    if (!self.panelContainer) return;
    BOOL willShow = self.panelContainer.hidden;
    self.panelContainer.hidden = !willShow;
    if (willShow) {
        [self.panelContainer.superview bringSubviewToFront:self.panelContainer];
        [self.toggleButton.superview bringSubviewToFront:self.toggleButton];
    }
}

- (void)handleDrag:(UIPanGestureRecognizer *)gr {
    UIView *v = gr.view;
    UIView *parent = v.superview;
    if (!v || !parent) return;
    CGPoint delta = [gr translationInView:parent];
    CGPoint next = CGPointMake(v.center.x + delta.x, v.center.y + delta.y);
    CGFloat minX = v.bounds.size.width / 2.0 + kSafeMargin;
    CGFloat maxX = parent.bounds.size.width - minX;
    CGFloat minY = v.bounds.size.height / 2.0 + kSafeMargin;
    CGFloat maxY = parent.bounds.size.height - minY;
    next.x = MAX(minX, MIN(maxX, next.x));
    next.y = MAX(minY, MIN(maxY, next.y));
    v.center = next;
    [gr setTranslation:CGPointZero inView:parent];
}

- (void)handlePanelDrag:(UIPanGestureRecognizer *)gr {
    UIView *panel = self.panelContainer;
    UIView *parent = panel.superview;
    if (!panel || !parent) return;
    CGPoint delta = [gr translationInView:parent];
    panel.center = CGPointMake(panel.center.x + delta.x, panel.center.y + delta.y);
    [gr setTranslation:CGPointZero inView:parent];
}

- (void)teardown {
    restore_all_table_swaps();
    @synchronized (self.lockedTouchAnchors) {
        [self.lockedTouchAnchors removeAllObjects];
    }
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    if (self.launchObserver) {
        [nc removeObserver:self.launchObserver];
        self.launchObserver = nil;
    }
    if (self.terminateObserver) {
        [nc removeObserver:self.terminateObserver];
        self.terminateObserver = nil;
    }
    [self.webView.configuration.userContentController removeScriptMessageHandlerForName:@"canxeloBridge"];
    [self.webView stopLoading];
    [self.panelContainer removeFromSuperview];
    [self.toggleButton removeFromSuperview];
    self.webView = nil;
    self.panelContainer = nil;
    self.toggleButton = nil;
    self.installed = NO;
}

@end

__attribute__((constructor))
static void canxelo_entry(void) {
    @autoreleasepool {
        CanxeloHost *host = [CanxeloHost sharedHost];
        [host installHooks];

        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        host.launchObserver = [nc addObserverForName:UIApplicationDidFinishLaunchingNotification
                                              object:nil
                                               queue:[NSOperationQueue mainQueue]
                                          usingBlock:^(__unused NSNotification *note) {
            NSString *tmpDir = NSTemporaryDirectory();
            if (tmpDir.length > 0) {
                [[NSFileManager defaultManager] createDirectoryAtPath:tmpDir
                                          withIntermediateDirectories:YES
                                                           attributes:nil
                                                                error:nil];
            }
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kAttachDelaySec * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                [[CanxeloHost sharedHost] installOverlay];
            });
        }];

        host.terminateObserver = [nc addObserverForName:UIApplicationWillTerminateNotification
                                                 object:nil
                                                  queue:[NSOperationQueue mainQueue]
                                             usingBlock:^(__unused NSNotification *note) {
            [[CanxeloHost sharedHost] teardown];
        }];
    }
}
