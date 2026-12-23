// C:\Users\xin chao\.gemini\antigravity\scratch\canxele_riorise\src\canxele_loader.m
// Objective-C / canxele_loader.m / iOS 15.6+ / arm64 / target: com.novabits.riorise (RioRise 4.18.4 / 2.12.3)
// Resident UI + diagnostic probe stage: clean "canxelo" glassmorphic menu, live FOV ring,
// ObjC table-swap probes on FLTFirebaseCrashlyticsPlugin, FIRCrashlytics, SentrySDK,
// JailbreakRootDetectionPlugin, NSURLSession + stdout/stderr capture. Zero CydiaSubstrate, zero RWX.

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <mach-o/dyld.h>
#import <dlfcn.h>
#import <unistd.h>

// ============================================================================
// Configuration & version-pinned / unresolved RioGame positions
// ============================================================================
static NSString * const kBrandName          = @"canxelo";
static NSString * const kDirName            = @"canxelo";
static NSString * const kMenuFileName       = @"menu.html";
static NSString * const kDebugLogFileName   = @"canxelo_debug.log";
static NSString * const kMenuVersionMarker  = @"<!-- canxelo-v3 -->";
static const NSTimeInterval kAttachDelaySec = 2.0;
static const CGFloat kToggleWidth           = 88.0;
static const CGFloat kToggleHeight          = 34.0;
static const CGFloat kPanelWidth            = 430.0;
static const CGFloat kPanelHeight           = 310.0;
static const CGFloat kSafeMargin            = 12.0;
static const NSUInteger kMaxLogLines        = 200;

// RioGame.framework (RioRise 4.18.4 / build 41012, arm64 stripped)
// FILL: kRvaViewMatrix -- dump 4x4 float view-projection matrix RVA in RioGame via IDA/Ghidra (RenderWare RwCamera)
static const uintptr_t kRvaViewMatrix       = 0x0;
// FILL: kRvaPlayerPool -- dump CPlayerPool / remote player list base RVA in RioGame via IDA/Ghidra
static const uintptr_t kRvaPlayerPool       = 0x0;
// FILL: kRvaLocalPed   -- dump local CPlayerPed* RVA in RioGame via IDA/Ghidra
static const uintptr_t kRvaLocalPed         = 0x0;
// FILL: kRvaCameraFov  -- dump camera FOV float RVA in RioGame via IDA/Ghidra
static const uintptr_t kRvaCameraFov        = 0x0;

typedef struct {
    BOOL espEnabled;
    BOOL aimEnabled;
    BOOL aimMaxLock;
    float aimFovRadius;
    int aimBone;        // 0 = Head, 1 = Neck, 2 = Chest
    float aimHeight;
    BOOL speedEnabled;
    float speedScale;
    BOOL povEnabled;
    float povValue;
} CanxeleState;

// ============================================================================
// Built-in "canxelo" menu HTML (clean, zero third-party branding)
// ============================================================================
static NSString * const kDefaultMenuHTML =
@"<!-- canxelo-v3 -->"
@"<!doctype html><html lang='vi'><head><meta charset='utf-8'>"
@"<meta name='viewport' content='width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no'>"
@"<style>"
@"*{box-sizing:border-box;margin:0;padding:0;-webkit-user-select:none;font-family:-apple-system,system-ui,sans-serif;}"
@"body{background:rgba(28,33,42,0.92);color:#e5e7eb;font-size:13px;overflow:hidden;height:100vh;display:flex;flex-direction:column;}"
@".tabs{display:flex;align-items:center;gap:6px;padding:8px 10px;background:rgba(18,22,29,0.88);border-bottom:1px solid rgba(255,255,255,0.08);}"
@".brand{font-weight:800;font-size:14px;letter-spacing:.6px;color:#38bdf8;margin-right:6px;white-space:nowrap;}"
@".tab{flex:1;text-align:center;padding:6px 6px;border-radius:8px;font-size:11px;font-weight:700;color:#94a3b8;background:transparent;border:none;cursor:pointer;}"
@".tab.active{background:#0ea5e9;color:#ffffff;}"
@".content{flex:1;overflow-y:auto;padding:10px 12px;-webkit-overflow-scrolling:touch;}"
@".pane{display:none;flex-direction:column;gap:8px;}"
@".pane.active{display:flex;}"
@".sec{font-size:11px;font-weight:800;color:#cbd5e1;letter-spacing:.4px;padding-left:8px;border-left:3px solid #0ea5e9;margin-top:4px;}"
@".row{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:8px 10px;border-radius:9px;background:rgba(51,60,74,0.68);border:1px solid rgba(255,255,255,0.06);}"
@".lbl{font-size:12.5px;color:#f1f5f9;flex:1;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;}"
@".val{font-size:12px;font-weight:700;color:#38bdf8;min-width:44px;text-align:right;}"
@".sw{position:relative;width:42px;height:22px;flex-shrink:0;}"
@".sw input{opacity:0;width:0;height:0;}"
@".sl{position:absolute;inset:0;background:#475569;border-radius:22px;transition:.18s;}"
@".sl:before{content:'';position:absolute;height:18px;width:18px;left:2px;top:2px;background:#fff;border-radius:50%;transition:.18s;}"
@".sw input:checked + .sl{background:#0ea5e9;}"
@".sw input:checked + .sl:before{transform:translateX(20px);}"
@"input[type=range]{-webkit-appearance:none;width:130px;height:4px;border-radius:4px;background:#475569;outline:none;}"
@"input[type=range]::-webkit-slider-thumb{-webkit-appearance:none;width:16px;height:16px;border-radius:50%;background:#ffffff;border:2px solid #0ea5e9;}"
@"select{background:rgba(30,36,46,0.95);color:#38bdf8;border:1px solid rgba(56,189,248,0.35);border-radius:7px;padding:5px 10px;font-size:12px;font-weight:600;outline:none;}"
@".btnrow{display:flex;gap:6px;}"
@".btn{flex:1;padding:7px 6px;border-radius:8px;border:1px solid rgba(56,189,248,0.4);background:rgba(14,165,233,0.18);color:#e0f2fe;font-weight:700;font-size:11.5px;}"
@".logbox{background:rgba(10,13,18,0.94);border:1px solid rgba(255,255,255,0.08);border-radius:8px;padding:8px;font-family:ui-monospace,Menlo,monospace;font-size:10px;line-height:1.35;color:#93c5fd;white-space:pre-wrap;word-break:break-all;height:165px;overflow-y:auto;user-select:text;-webkit-user-select:text;}"
@"</style></head><body>"
@"<div class='tabs'>"
@"  <span class='brand'>canxelo</span>"
@"  <button class='tab' onclick='setTab(0,this)'>DI CHUYỂN &amp; POV</button>"
@"  <button class='tab active' onclick='setTab(1,this)'>ESP &amp; KHÓA TÂM</button>"
@"  <button class='tab' onclick='setTab(2,this)'>HỆ THỐNG</button>"
@"</div>"
@"<div class='content'>"
@"  <div class='pane' id='p0'>"
@"    <div class='sec'>DI CHUYỂN &amp; GÓC NHÌN</div>"
@"    <div class='row'><span class='lbl'>Tăng tốc độ di chuyển</span><label class='sw'><input type='checkbox' id='speedEnabled' onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Hệ số tốc độ</span><input type='range' id='speedScale' min='1.0' max='3.0' step='0.1' value='1.0' oninput='sync()'><span class='val' id='v_speedScale'>1.0x</span></div>"
@"    <div class='row'><span class='lbl'>Mở rộng góc nhìn (POV)</span><label class='sw'><input type='checkbox' id='povEnabled' onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Độ rộng POV</span><input type='range' id='povValue' min='60' max='120' step='1' value='75' oninput='sync()'><span class='val' id='v_povValue'>75</span></div>"
@"  </div>"
@"  <div class='pane active' id='p1'>"
@"    <div class='sec'>HIỂN THỊ KHUNG 3D/2D (ESP)</div>"
@"    <div class='row'><span class='lbl'>Khung hiển thị 3D &amp; Máu (ESP)</span><label class='sw'><input type='checkbox' id='espEnabled' onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='sec'>HỖ TRỢ KHÓA TÂM (AUTO-AIM)</div>"
@"    <div class='row'><span class='lbl'>Tự động ngắm mục tiêu (Aim)</span><label class='sw'><input type='checkbox' id='aimEnabled' onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Độ dính khóa tâm siêu cứng (Max)</span><label class='sw'><input type='checkbox' id='aimMaxLock' onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Bán kính vòng ngắm</span><input type='range' id='aimFovRadius' min='20' max='240' step='2' value='90' oninput='sync()'><span class='val' id='v_aimFovRadius'>90</span></div>"
@"    <div class='row'><span class='lbl'>Vị trí khóa tâm</span><select id='aimBone' onchange='sync()'><option value='0'>Đầu (Head)</option><option value='1'>Cổ (Neck)</option><option value='2'>Ngực (Chest)</option></select></div>"
@"    <div class='row'><span class='lbl'>Độ cao tâm ngắm</span><input type='range' id='aimHeight' min='-1.0' max='1.0' step='0.05' value='0.0' oninput='sync()'><span class='val' id='v_aimHeight'>0.00</span></div>"
@"  </div>"
@"  <div class='pane' id='p2'>"
@"    <div class='sec'>CANXELO</div>"
@"    <div class='btnrow'>"
@"      <button class='btn' onclick='cmd(\"reload\")'>Reload</button>"
@"      <button class='btn' onclick='cmd(\"refreshLog\")'>Cập nhật Log</button>"
@"      <button class='btn' id='copyBtn' onclick='cmd(\"copyLog\")'>Copy Log</button>"
@"    </div>"
@"    <div class='logbox' id='logbox'>...</div>"
@"  </div>"
@"</div>"
@"<script>"
@"function setTab(i,el){document.querySelectorAll('.tab').forEach(b=>b.classList.remove('active'));el.classList.add('active');document.querySelectorAll('.pane').forEach((p,idx)=>p.classList.toggle('active',idx===i));if(i===2)cmd('refreshLog');}"
@"function sync(){const s={espEnabled:g('espEnabled').checked,aimEnabled:g('aimEnabled').checked,aimMaxLock:g('aimMaxLock').checked,aimFovRadius:parseFloat(g('aimFovRadius').value),aimBone:parseInt(g('aimBone').value,10),aimHeight:parseFloat(g('aimHeight').value),speedEnabled:g('speedEnabled').checked,speedScale:parseFloat(g('speedScale').value),povEnabled:g('povEnabled').checked,povValue:parseFloat(g('povValue').value)};g('v_aimFovRadius').textContent=s.aimFovRadius.toFixed(0);g('v_aimHeight').textContent=s.aimHeight.toFixed(2);g('v_speedScale').textContent=s.speedScale.toFixed(1)+'x';g('v_povValue').textContent=s.povValue.toFixed(0);if(window.webkit&&webkit.messageHandlers.canxeloBridge){webkit.messageHandlers.canxeloBridge.postMessage({type:'state',data:s});}}"
@"function cmd(name){if(window.webkit&&webkit.messageHandlers.canxeloBridge){webkit.messageHandlers.canxeloBridge.postMessage({type:'cmd',name:name});}}"
@"function g(id){return document.getElementById(id);}"
@"window.setCanxeloLog=function(txt){const b=g('logbox');b.textContent=txt||'(trống)';b.scrollTop=b.scrollHeight;};"
@"window.onCanxeloCopied=function(){const c=g('copyBtn');c.textContent='Đã Copy!';setTimeout(()=>{c.textContent='Copy Log';},1200);};"
@"sync();"
@"</script></body></html>";

// ============================================================================
// Saved IMP slots for clean table-swap reverse path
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

static NSString *safe_truncate(NSString *s, NSUInteger maxLen) {
    if (!s) return @"(nil)";
    if (s.length <= maxLen) return s;
    return [[s substringToIndex:maxLen] stringByAppendingString:@"..."];
}

// ============================================================================
// Overlay + Probe Host
// ============================================================================
@interface CanxeleOverlayHost : NSObject <WKScriptMessageHandler>
@property (nonatomic, strong) UIButton *toggleButton;
@property (nonatomic, strong) UIView *panelContainer;
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) CAShapeLayer *fovRingLayer;
@property (nonatomic, strong) CADisplayLink *displayLink;
@property (nonatomic, strong) id launchObserver;
@property (nonatomic, strong) id terminateObserver;
@property (nonatomic, strong) NSMutableArray<NSString *> *logLines;
@property (nonatomic, strong) dispatch_source_t stderrSource;
@property (nonatomic, strong) dispatch_source_t stdoutSource;
@property (nonatomic, assign) int savedStderrFd;
@property (nonatomic, assign) int savedStdoutFd;
@property (nonatomic, assign) BOOL installed;
@property (nonatomic, assign) BOOL probesInstalled;
@property (nonatomic, assign) uintptr_t rioGameSlide;
@property (nonatomic, assign) CanxeleState state;
@end

@implementation CanxeleOverlayHost

+ (instancetype)sharedHost {
    static CanxeleOverlayHost *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[CanxeleOverlayHost alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _logLines = [NSMutableArray array];
        _savedStderrFd = -1;
        _savedStdoutFd = -1;
        _state.aimFovRadius = 90.0f;
        _state.speedScale = 1.0f;
        _state.povValue = 75.0f;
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
    // Filter out noisy TikTok telemetry spam so real errors stay visible
    if ([line containsString:@"[TikTok]"] || [line containsString:@"[TikTokAppEventQueue]"]) {
        return;
    }
    NSString *entry = safe_truncate(line, 500);
    @synchronized (self.logLines) {
        [self.logLines addObject:entry];
        while (self.logLines.count > kMaxLogLines) {
            [self.logLines removeObjectAtIndex:0];
        }
    }
    // Mirror log to Documents/canxelo/canxelo_debug.log asynchronously
    NSURL *dir = [self canxeloDirURL];
    if (dir) {
        NSURL *logURL = [dir URLByAppendingPathComponent:kDebugLogFileName];
        NSData *data = [[entry stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0), ^{
            if (![[NSFileManager defaultManager] fileExistsAtPath:logURL.path]) {
                [data writeToURL:logURL atomically:YES];
            } else {
                NSFileHandle *fh = [NSFileHandle fileHandleForWritingToURL:logURL error:nil];
                if (fh) {
                    [fh seekToEndOfFile];
                    [fh writeData:data];
                    [fh closeFile];
                }
            }
        });
    }
}

- (void)installRuntimeProbes {
    if (self.probesInstalled) return;
    self.probesInstalled = YES;

    // 0. FIX NSURLErrorDomain Code=-3000 ("Cannot create file") under Lcsign/LiveContainer:
    //    Background URLSession delegates temp file creation to out-of-process nsurlsessiond,
    //    which fails sandbox/bundle validation under container signers. Swap to in-process defaultSessionConfiguration.
    Class cfgCls = [NSURLSessionConfiguration class];
    SEL bgWithIdSel = @selector(backgroundSessionConfigurationWithIdentifier:);
    if (cfgCls && class_getClassMethod(cfgCls, bgWithIdSel)) {
        install_table_swap(cfgCls, bgWithIdSel, YES, ^NSURLSessionConfiguration *(id selfCls, NSString *ident) {
            [[CanxeleOverlayHost sharedHost] appendLog:
                [NSString stringWithFormat:@"[FIX] BGSession(%@) -> defaultSessionConfiguration", ident ?: @"(nil)"]];
            return [NSURLSessionConfiguration defaultSessionConfiguration];
        });
    }
    SEL bgLegacySel = NSSelectorFromString(@"backgroundSessionConfiguration:");
    if (cfgCls && class_getClassMethod(cfgCls, bgLegacySel)) {
        install_table_swap(cfgCls, bgLegacySel, YES, ^NSURLSessionConfiguration *(id selfCls, NSString *ident) {
            [[CanxeleOverlayHost sharedHost] appendLog:
                [NSString stringWithFormat:@"[FIX] BGSessionLegacy(%@) -> defaultSessionConfiguration", ident ?: @"(nil)"]];
            return [NSURLSessionConfiguration defaultSessionConfiguration];
        });
    }

    // 1. Probe FLTFirebaseCrashlyticsPlugin handleMethodCall:result:
    //    Captures Flutter CrashlyticsTalkerObserver / Dio / ResourcesManager / fileListFetchError!
    Class fltCrashCls = objc_getClass("FLTFirebaseCrashlyticsPlugin");
    SEL handleSel = NSSelectorFromString(@"handleMethodCall:result:");
    if (fltCrashCls && class_getInstanceMethod(fltCrashCls, handleSel)) {
        __block IMP orig = NULL;
        orig = install_table_swap(fltCrashCls, handleSel, NO, ^(id selfObj, id call, void (^result)(id)) {
            @try {
                SEL mSel = NSSelectorFromString(@"method");
                SEL aSel = NSSelectorFromString(@"arguments");
                NSString *mName = [call respondsToSelector:mSel] ? ((id (*)(id, SEL))objc_msgSend)(call, mSel) : @"?";
                id args = [call respondsToSelector:aSel] ? ((id (*)(id, SEL))objc_msgSend)(call, aSel) : nil;
                if ([mName containsString:@"recordError"]) {
                    [[CanxeleOverlayHost sharedHost] appendLog:
                        [NSString stringWithFormat:@"[FLUTTER-ERR] %@ -> %@", mName, safe_truncate([args description], 460)]];
                }
            } @catch (__unused NSException *e) {}
            if (orig) {
                ((void (*)(id, SEL, id, void (^)(id)))orig)(selfObj, handleSel, call, result);
            }
        });
        [self appendLog:@"[PROBE] FLTFirebaseCrashlyticsPlugin: hooked"];
    }

    // 2. Probe FIRCrashlytics log: / recordError: / recordExceptionModel:
    Class firCrashCls = objc_getClass("FIRCrashlytics");
    if (firCrashCls) {
        SEL logSel = NSSelectorFromString(@"log:");
        if (class_getInstanceMethod(firCrashCls, logSel)) {
            __block IMP orig = NULL;
            orig = install_table_swap(firCrashCls, logSel, NO, ^(id selfObj, NSString *msg) {
                [[CanxeleOverlayHost sharedHost] appendLog:[NSString stringWithFormat:@"[CRASH-LOG] %@", safe_truncate(msg, 420)]];
                if (orig) ((void (*)(id, SEL, NSString *))orig)(selfObj, logSel, msg);
            });
        }
        SEL recErrSel = NSSelectorFromString(@"recordError:");
        if (class_getInstanceMethod(firCrashCls, recErrSel)) {
            __block IMP orig = NULL;
            orig = install_table_swap(firCrashCls, recErrSel, NO, ^(id selfObj, NSError *err) {
                [[CanxeleOverlayHost sharedHost] appendLog:[NSString stringWithFormat:@"[CRASH-ERR] %@", safe_truncate(err.description, 420)]];
                if (orig) ((void (*)(id, SEL, NSError *))orig)(selfObj, recErrSel, err);
            });
        }
        SEL recExSel = NSSelectorFromString(@"recordExceptionModel:");
        if (class_getInstanceMethod(firCrashCls, recExSel)) {
            __block IMP orig = NULL;
            orig = install_table_swap(firCrashCls, recExSel, NO, ^(id selfObj, id model) {
                [[CanxeleOverlayHost sharedHost] appendLog:[NSString stringWithFormat:@"[CRASH-EX] %@", safe_truncate([model description], 420)]];
                if (orig) ((void (*)(id, SEL, id))orig)(selfObj, recExSel, model);
            });
        }
    }

    // 3. Probe SentrySDK +captureError: and +captureEvent:
    Class sentryCls = objc_getClass("SentrySDK");
    if (sentryCls) {
        SEL capErrSel = NSSelectorFromString(@"captureError:");
        if (class_getClassMethod(sentryCls, capErrSel)) {
            __block IMP orig = NULL;
            orig = install_table_swap(sentryCls, capErrSel, YES, ^(id selfCls, NSError *err) {
                [[CanxeleOverlayHost sharedHost] appendLog:[NSString stringWithFormat:@"[SENTRY-ERR] %@", safe_truncate(err.description, 420)]];
                return orig ? ((id (*)(id, SEL, NSError *))orig)(selfCls, capErrSel, err) : nil;
            });
        }
        SEL capEvSel = NSSelectorFromString(@"captureEvent:");
        if (class_getClassMethod(sentryCls, capEvSel)) {
            __block IMP orig = NULL;
            orig = install_table_swap(sentryCls, capEvSel, YES, ^(id selfCls, id ev) {
                [[CanxeleOverlayHost sharedHost] appendLog:[NSString stringWithFormat:@"[SENTRY-EV] %@", safe_truncate([ev description], 420)]];
                return orig ? ((id (*)(id, SEL, id))orig)(selfCls, capEvSel, ev) : nil;
            });
        }
    }

    // 4. Probe JailbreakRootDetectionPlugin handleMethodCall:result:
    Class jbCls = objc_getClass("_TtC24jailbreak_root_detection28JailbreakRootDetectionPlugin");
    if (jbCls && class_getInstanceMethod(jbCls, handleSel)) {
        __block IMP orig = NULL;
        orig = install_table_swap(jbCls, handleSel, NO, ^(id selfObj, id call, void (^result)(id)) {
            SEL mSel = NSSelectorFromString(@"method");
            NSString *mName = [call respondsToSelector:mSel] ? ((id (*)(id, SEL))objc_msgSend)(call, mSel) : @"?";
            void (^wrappedResult)(id) = ^(id res) {
                [[CanxeleOverlayHost sharedHost] appendLog:
                    [NSString stringWithFormat:@"[JB-CHECK] %@ => %@", mName, res ?: @"(nil)"]];
                if (result) result(res);
            };
            if (orig) {
                ((void (*)(id, SEL, id, void (^)(id)))orig)(selfObj, handleSel, call, wrappedResult);
            }
        });
        [self appendLog:@"[PROBE] JailbreakRootDetectionPlugin: hooked"];
    }

    // 5. Probe NSURLSession dataTaskWithRequest:completionHandler: (logs URL + HTTP status / NSError)
    Class urlSesCls = objc_getClass("__NSURLSessionLocal") ?: [NSURLSession class];
    SEL dataTaskSel = @selector(dataTaskWithRequest:completionHandler:);
    if (urlSesCls && class_getInstanceMethod(urlSesCls, dataTaskSel)) {
        __block IMP orig = NULL;
        orig = install_table_swap(urlSesCls, dataTaskSel, NO,
            ^NSURLSessionDataTask *(id selfObj, NSURLRequest *req, void (^handler)(NSData *, NSURLResponse *, NSError *)) {
            NSString *urlStr = req.URL.absoluteString ?: @"";
            BOOL interesting = [urlStr containsString:@"riorise"] || [urlStr containsString:@"firebase"] || [urlStr containsString:@"google"];
            void (^wrapped)(NSData *, NSURLResponse *, NSError *) = ^(NSData *data, NSURLResponse *resp, NSError *err) {
                if (interesting || err != nil) {
                    NSInteger code = [resp isKindOfClass:[NSHTTPURLResponse class]] ? ((NSHTTPURLResponse *)resp).statusCode : -1;
                    if (err) {
                        [[CanxeleOverlayHost sharedHost] appendLog:
                            [NSString stringWithFormat:@"[HTTP-ERR] %@ | err=%ld %@", urlStr, (long)err.code, err.localizedDescription]];
                    } else if (code >= 400 || [urlStr containsString:@"riorise"]) {
                        [[CanxeleOverlayHost sharedHost] appendLog:
                            [NSString stringWithFormat:@"[HTTP] %ld %@ (%luB)", (long)code, urlStr, (unsigned long)data.length]];
                    }
                }
                if (handler) handler(data, resp, err);
            };
            if (orig) {
                return ((NSURLSessionDataTask * (*)(id, SEL, NSURLRequest *, void (^)(NSData *, NSURLResponse *, NSError *)))orig)(
                    selfObj, dataTaskSel, req, handler ? wrapped : nil);
            }
            return nil;
        });
        [self appendLog:@"[PROBE] NSURLSession: hooked"];
    }
}

- (dispatch_source_t)hookFd:(int)targetFd savedFdOut:(int *)savedOut tag:(NSString *)tag {
    int fds[2];
    if (pipe(fds) != 0) return nil;
    int saved = dup(targetFd);
    *savedOut = saved;
    dup2(fds[1], targetFd);
    close(fds[1]);
    int readFd = fds[0];

    dispatch_queue_t q = dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0);
    dispatch_source_t src = dispatch_source_create(DISPATCH_SOURCE_TYPE_READ, (uintptr_t)readFd, 0, q);
    __weak typeof(self) weakSelf = self;
    dispatch_source_set_event_handler(src, ^{
        char buf[1024];
        ssize_t n = read(readFd, buf, sizeof(buf) - 1);
        if (n > 0) {
            if (saved >= 0) (void)write(saved, buf, (size_t)n);
            buf[n] = '\0';
            NSString *chunk = [NSString stringWithUTF8String:buf];
            for (NSString *ln in [chunk componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
                NSString *trimmed = [ln stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
                if (trimmed.length > 0) {
                    [weakSelf appendLog:[NSString stringWithFormat:@"[%@] %@", tag, trimmed]];
                }
            }
        }
    });
    dispatch_source_set_cancel_handler(src, ^{
        if (readFd >= 0) close(readFd);
    });
    dispatch_resume(src);
    return src;
}

- (void)startDiagnosticProbe {
    // Ensure NSTemporaryDirectory() exists for in-process URLSession downloads
    NSString *tmpDir = NSTemporaryDirectory();
    if (tmpDir.length > 0) {
        [[NSFileManager defaultManager] createDirectoryAtPath:tmpDir
                                  withIntermediateDirectories:YES
                                                   attributes:nil
                                                        error:nil];
    }

    // Reset debug log file for clean per-launch capture
    NSURL *dir = [self canxeloDirURL];
    if (dir) {
        [[NSFileManager defaultManager] removeItemAtURL:[dir URLByAppendingPathComponent:kDebugLogFileName] error:nil];
    }

    uint32_t count = _dyld_image_count();
    BOOL foundRM = NO;
    for (uint32_t i = 0; i < count; i++) {
        const char *name = _dyld_get_image_name(i);
        if (!name) continue;
        if (strstr(name, "RioGame.framework/RioGame") != NULL) {
            self.rioGameSlide = (uintptr_t)_dyld_get_image_vmaddr_slide(i);
            [self appendLog:[NSString stringWithFormat:@"RioGame slide: 0x%lx", (unsigned long)self.rioGameSlide]];
        }
        if (strstr(name, "riorise_resources_manager_c_api") != NULL) {
            foundRM = YES;
        }
    }
    [self appendLog:foundRM ? @"RM preloaded: OK" : @"RM preloaded: NO"];
    [self appendLog:[NSString stringWithFormat:@"BundleID: %@", NSBundle.mainBundle.bundleIdentifier ?: @"(nil)"]];

    self.stderrSource = [self hookFd:STDERR_FILENO savedFdOut:&_savedStderrFd tag:@"ERR"];
    self.stdoutSource = [self hookFd:STDOUT_FILENO savedFdOut:&_savedStdoutFd tag:@"OUT"];
}

- (NSURL *)menuFileURL {
    NSURL *dirURL = [self canxeloDirURL];
    if (!dirURL) return nil;
    NSURL *fileURL = [dirURL URLByAppendingPathComponent:kMenuFileName isDirectory:NO];
    BOOL shouldWrite = ![[NSFileManager defaultManager] fileExistsAtPath:fileURL.path];
    if (!shouldWrite) {
        NSString *existing = [NSString stringWithContentsOfURL:fileURL encoding:NSUTF8StringEncoding error:nil];
        // Upgrade older built-in HTML automatically unless user marked <!-- custom -->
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

    CAShapeLayer *fov = [CAShapeLayer layer];
    fov.fillColor = [UIColor clearColor].CGColor;
    fov.strokeColor = [UIColor colorWithRed:0.22 green:0.74 blue:0.97 alpha:0.75].CGColor;
    fov.lineWidth = 1.5;
    fov.hidden = YES;
    fov.zPosition = 9990.0;
    [hostWindow.layer addSublayer:fov];
    self.fovRingLayer = fov;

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
    panel.backgroundColor = [UIColor colorWithRed:0.11 green:0.13 blue:0.17 alpha:0.92];
    panel.layer.cornerRadius = 14.0;
    panel.layer.borderWidth = 1.0;
    panel.layer.borderColor = [UIColor colorWithRed:0.22 green:0.74 blue:0.97 alpha:0.45].CGColor;
    panel.clipsToBounds = YES;
    panel.hidden = YES;
    panel.layer.zPosition = 9998.0;

    UIView *dragBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, pw, 26.0)];
    dragBar.backgroundColor = [UIColor colorWithRed:0.07 green:0.09 blue:0.12 alpha:0.95];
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

    CADisplayLink *dl = [CADisplayLink displayLinkWithTarget:self selector:@selector(onFrameTick)];
    [dl addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    self.displayLink = dl;
}

- (void)onFrameTick {
    UIWindow *w = self.toggleButton.window;
    if (!w || !self.fovRingLayer) return;

    if (self.state.aimEnabled) {
        CGFloat r = MAX(10.0f, MIN(300.0f, self.state.aimFovRadius));
        CGPoint c = CGPointMake(w.bounds.size.width / 2.0, w.bounds.size.height / 2.0);
        CGRect rect = CGRectMake(c.x - r, c.y - r, r * 2.0, r * 2.0);
        self.fovRingLayer.path = [UIBezierPath bezierPathWithOvalInRect:rect].CGPath;
        self.fovRingLayer.hidden = NO;
    } else {
        self.fovRingLayer.hidden = YES;
    }

    if (self.rioGameSlide != 0 && kRvaCameraFov != 0 && self.state.povEnabled) {
        float *fovPtr = (float *)(self.rioGameSlide + kRvaCameraFov);
        (void)fovPtr;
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
            CanxeleState st = self.state;
            st.espEnabled   = [d[@"espEnabled"] boolValue];
            st.aimEnabled   = [d[@"aimEnabled"] boolValue];
            st.aimMaxLock   = [d[@"aimMaxLock"] boolValue];
            st.aimFovRadius = [d[@"aimFovRadius"] floatValue];
            st.aimBone      = [d[@"aimBone"] intValue];
            st.aimHeight    = [d[@"aimHeight"] floatValue];
            st.speedEnabled = [d[@"speedEnabled"] boolValue];
            st.speedScale   = [d[@"speedScale"] floatValue];
            st.povEnabled   = [d[@"povEnabled"] boolValue];
            st.povValue     = [d[@"povValue"] floatValue];
            self.state = st;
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

// Reverse path: restore swizzles, close pipes/fds, release displayLink, observers, layers, views
- (void)teardown {
    restore_all_table_swaps();
    [self.displayLink invalidate];
    self.displayLink = nil;
    if (self.stderrSource) {
        dispatch_source_cancel(self.stderrSource);
        self.stderrSource = nil;
    }
    if (self.stdoutSource) {
        dispatch_source_cancel(self.stdoutSource);
        self.stdoutSource = nil;
    }
    if (self.savedStderrFd >= 0) {
        dup2(self.savedStderrFd, STDERR_FILENO);
        close(self.savedStderrFd);
        self.savedStderrFd = -1;
    }
    if (self.savedStdoutFd >= 0) {
        dup2(self.savedStdoutFd, STDOUT_FILENO);
        close(self.savedStdoutFd);
        self.savedStdoutFd = -1;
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
    [self.fovRingLayer removeFromSuperlayer];
    [self.panelContainer removeFromSuperview];
    [self.toggleButton removeFromSuperview];
    self.fovRingLayer = nil;
    self.webView = nil;
    self.panelContainer = nil;
    self.toggleButton = nil;
    self.installed = NO;
}

@end

__attribute__((constructor))
static void canxelo_entry(void) {
    @autoreleasepool {
        CanxeleOverlayHost *host = [CanxeleOverlayHost sharedHost];
        // Install pure ObjC table-swap probes early (zero UIKit access) to catch launch-time errors
        [host installRuntimeProbes];

        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        host.launchObserver = [nc addObserverForName:UIApplicationDidFinishLaunchingNotification
                                              object:nil
                                               queue:[NSOperationQueue mainQueue]
                                          usingBlock:^(__unused NSNotification *note) {
            [[CanxeleOverlayHost sharedHost] startDiagnosticProbe];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kAttachDelaySec * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                [[CanxeleOverlayHost sharedHost] installOverlay];
            });
        }];

        host.terminateObserver = [nc addObserverForName:UIApplicationWillTerminateNotification
                                                 object:nil
                                                  queue:[NSOperationQueue mainQueue]
                                             usingBlock:^(__unused NSNotification *note) {
            [[CanxeleOverlayHost sharedHost] teardown];
        }];
    }
}
