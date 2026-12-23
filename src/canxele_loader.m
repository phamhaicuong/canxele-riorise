// C:\Users\xin chao\.gemini\antigravity\scratch\canxele_riorise\src\canxele_loader.m
// Objective-C / canxele_loader.m / iOS 15.6+ / arm64 / target: com.novabits.riorise (RioRise 4.18.4 / 2.12.3)
// v12: FPS Aim System -- Mode 0: Aim-on-Fire (FOV circle + 60fps touch steering) + Mode 1: Hard Aim Lock
// (hands-free 3D pinning via phase-correlated touchEvent) + Crosshair Y alignment + Wide FOV + NSURLError -3000 fix.

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <OpenGLES/EAGL.h>
#import <OpenGLES/ES3/gl.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <mach-o/dyld.h>
#import <mach-o/loader.h>
#import <mach/mach.h>
#import <dlfcn.h>
#import <os/lock.h>
#import <math.h>
#import <string.h>
#import <strings.h>
#import <unistd.h>

// ============================================================================
// Configuration & Version-Pinned Bind Slots (RioRise 4.18.4 / 2.12.3)
// ============================================================================
static NSString * const kBrandName          = @"canxelo";
static NSString * const kDirName            = @"canxelo";
static NSString * const kMenuFileName       = @"menu.html";
static NSString * const kMenuVersionMarker  = @"<!-- canxelo-v12 -->";
static const NSTimeInterval kAttachDelaySec = 2.0;
static const CGFloat kToggleWidth           = 88.0;
static const CGFloat kToggleHeight          = 34.0;
static const CGFloat kQuickLockWidth        = 76.0;
static const CGFloat kQuickLockHeight       = 34.0;
static const CGFloat kPanelWidth            = 388.0;
static const CGFloat kPanelHeight           = 332.0;
static const CGFloat kSafeMargin            = 12.0;
static const NSUInteger kMaxLogLines        = 200;

typedef struct {
    uintptr_t rva;
    uint64_t addend;
} RioSlotSpec;

// RioRise main binary __DATA_CONST GOT slot for RioGame._touchEvent (4.18.4 / 2.12.3)
static const uintptr_t kRioRise_touchEvent_GOT_RVA = 0x8e9fd8;

// Verified LC_DYLD_CHAINED_FIXUPS (ptr_fmt=2, imports_format=3) bind slots in RioGame.framework/RioGame (4.18.4 / 2.12.3)
static const RioSlotSpec kRioDlsymSlots[] = {
    { 0x96afc8, 0x971aef00ULL },
    { 0x9b10d0, 0x2298c200ULL },
    { 0xa28fe0, 0x90318700ULL },
};
static const RioSlotSpec kRioUseProgramSlots[] = {
    { 0xa6e6c8, 0x0ULL },
    { 0x9b33a8, 0x081e3300ULL },
    { 0x9b33f8, 0x222e3000ULL },
};
static const RioSlotSpec kRioDrawArraysSlots[] = {
    { 0xa6e5b8, 0x0ULL },
    { 0x9b33b8, 0x0f023300ULL },
};
static const RioSlotSpec kRioDrawElementsSlots[] = {
    { 0xa6e5c0, 0x0ULL },
};

typedef struct {
    BOOL lockEnabled;
    int aimMode;           // 0 = Aim on Fire (FOV FPS), 1 = Hard Aim Lock (Hands-free pin), 2 = Full Freeze, 3 = Pitch Freeze
    BOOL showQuickBtn;
    BOOL skipSelf;
    float aimHeightZ;      // 3D local +Z offset in ObjMatrix: 0.72 = Head, 0.35 = Chest, 0.0 = Pelvis
    float aimCenterY;      // -40.0 .. +40.0 pt vertical alignment to match in-game weapon crosshair
    float zoneStartPct;    // 0.20 .. 0.75 (right-side fire/look touch zone)
    float fovRadius;       // 60.0 .. 320.0 pt
    float smoothness;      // 0.15 .. 1.00
    float minTargetDist;   // 1.5 .. 8.0 units
    BOOL showFov;
    BOOL wideFovEnabled;
    float wideFovScale;    // 1.00 .. 1.60
} CanxeloState;

typedef struct {
    float sx;
    float sy;
    float dist;
    float wx;
    float wy;
    float wz;
} CanxeloTarget;

#define MAX_FRAME_TARGETS 64
#define MAX_PROG_CACHE    64
#define MAX_GOT_SWAPS     256

// ============================================================================
// Clean minimal "canxelo" menu HTML (v12)
// ============================================================================
static NSString * const kDefaultMenuHTML =
@"<!-- canxelo-v12 -->"
@"<!doctype html><html lang='vi'><head><meta charset='utf-8'>"
@"<meta name='viewport' content='width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no'>"
@"<style>"
@"*{box-sizing:border-box;margin:0;padding:0;-webkit-user-select:none;font-family:-apple-system,system-ui,sans-serif;}"
@"body{background:rgba(24,29,38,0.94);color:#e5e7eb;font-size:13px;overflow:hidden;height:100vh;display:flex;flex-direction:column;}"
@".tabs{display:flex;align-items:center;gap:5px;padding:8px 10px;background:rgba(16,20,27,0.92);border-bottom:1px solid rgba(255,255,255,0.08);}"
@".brand{font-weight:800;font-size:14px;letter-spacing:.6px;color:#38bdf8;margin-right:4px;white-space:nowrap;}"
@".tab{flex:1;text-align:center;padding:6px 4px;border-radius:8px;font-size:11px;font-weight:700;color:#94a3b8;background:transparent;border:none;}"
@".tab.active{background:#0ea5e9;color:#ffffff;}"
@".content{flex:1;overflow-y:auto;padding:10px 12px;-webkit-overflow-scrolling:touch;}"
@".pane{display:none;flex-direction:column;gap:8px;}"
@".pane.active{display:flex;}"
@".sec{font-size:11px;font-weight:800;color:#cbd5e1;letter-spacing:.4px;padding-left:8px;border-left:3px solid #0ea5e9;}"
@".row{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:8px 11px;border-radius:9px;background:rgba(48,57,71,0.72);border:1px solid rgba(255,255,255,0.06);}"
@".lbl{font-size:12px;color:#f1f5f9;flex:1;}"
@".val{font-size:11.5px;font-weight:700;color:#38bdf8;min-width:46px;text-align:right;}"
@".sw{position:relative;width:42px;height:22px;flex-shrink:0;}"
@".sw input{opacity:0;width:0;height:0;}"
@".sl{position:absolute;inset:0;background:#475569;border-radius:22px;transition:.18s;}"
@".sl:before{content:'';position:absolute;height:18px;width:18px;left:2px;top:2px;background:#fff;border-radius:50%;transition:.18s;}"
@".sw input:checked + .sl{background:#0ea5e9;}"
@".sw input:checked + .sl:before{transform:translateX(20px);}"
@"input[type=range]{-webkit-appearance:none;width:110px;height:4px;border-radius:4px;background:#475569;outline:none;}"
@"input[type=range]::-webkit-slider-thumb{-webkit-appearance:none;width:15px;height:15px;border-radius:50%;background:#ffffff;border:2px solid #0ea5e9;}"
@"select{background:rgba(28,34,44,0.96);color:#38bdf8;border:1px solid rgba(56,189,248,0.35);border-radius:7px;padding:5px 7px;font-size:11.5px;font-weight:600;outline:none;}"
@".btnrow{display:flex;gap:6px;}"
@".btn{flex:1;padding:7px 6px;border-radius:8px;border:1px solid rgba(56,189,248,0.4);background:rgba(14,165,233,0.18);color:#e0f2fe;font-weight:700;font-size:11.5px;}"
@".logbox{background:rgba(10,13,18,0.94);border:1px solid rgba(255,255,255,0.08);border-radius:8px;padding:8px;font-family:ui-monospace,Menlo,monospace;font-size:10px;line-height:1.35;color:#93c5fd;white-space:pre-wrap;word-break:break-all;height:190px;overflow-y:auto;user-select:text;-webkit-user-select:text;}"
@"</style></head><body>"
@"<div class='tabs'>"
@"  <span class='brand'>canxelo</span>"
@"  <button class='tab active' onclick='setTab(0,this)'>AIM</button>"
@"  <button class='tab' onclick='setTab(1,this)'>GÓC NHÌN</button>"
@"  <button class='tab' onclick='setTab(2,this)'>HỆ THỐNG</button>"
@"</div>"
@"<div class='content'>"
@"  <div class='pane active' id='p0'>"
@"    <div class='sec'>FPS AIM SYSTEM</div>"
@"    <div class='row'><span class='lbl'>Bật Aim</span><label class='sw'><input type='checkbox' id='lockEnabled' onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Chế độ</span><select id='aimMode' onchange='sync()'><option value='0'>Aim khi bắn (Vòng FOV)</option><option value='1'>Aim Lock (Ghim thẳng tâm)</option><option value='2'>Khóa góc nhìn (Toàn bộ)</option><option value='3'>Khóa trục dọc (Giữ ngang)</option></select></div>"
@"    <div class='row'><span class='lbl'>Nút AIM nhanh</span><label class='sw'><input type='checkbox' id='showQuickBtn' checked onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Vị trí ngắm</span><select id='aimHeight' onchange='sync()'><option value='0.72'>Đầu mục tiêu</option><option value='0.35'>Ngực / Cổ</option><option value='0.0'>Thân giữa</option></select></div>"
@"    <div class='row'><span class='lbl'>Tự lọc bản thân</span><label class='sw'><input type='checkbox' id='skipSelf' checked onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Hiện vòng FOV & Tâm</span><label class='sw'><input type='checkbox' id='showFov' checked onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Vòng FOV</span><input type='range' id='fovRadius' min='60' max='320' step='10' value='150' oninput='sync()'><span class='val' id='v_fovRadius'>150px</span></div>"
@"    <div class='row'><span class='lbl'>Tốc độ kéo tâm</span><input type='range' id='smoothness' min='15' max='100' step='5' value='75' oninput='sync()'><span class='val' id='v_smoothness'>75%</span></div>"
@"    <div class='row'><span class='lbl'>Chỉnh tâm súng Y</span><input type='range' id='aimCenterY' min='-40' max='40' step='2' value='0' oninput='sync()'><span class='val' id='v_aimCenterY'>0px</span></div>"
@"    <div class='row'><span class='lbl'>Lọc khoảng cách gần</span><input type='range' id='minDist' min='20' max='80' step='5' value='42' oninput='sync()'><span class='val' id='v_minDist'>4.2m</span></div>"
@"  </div>"
@"  <div class='pane' id='p1'>"
@"    <div class='sec'>MỞ RỘNG GÓC NHÌN & CẢM ỨNG</div>"
@"    <div class='row'><span class='lbl'>Bật mở rộng góc nhìn</span><label class='sw'><input type='checkbox' id='wideFovEnabled' onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Mức mở rộng</span><input type='range' id='wideFovScale' min='100' max='160' step='5' value='125' oninput='sync()'><span class='val' id='v_wideFovScale'>1.25x</span></div>"
@"    <div class='row'><span class='lbl'>Vùng chạm khi bắn</span><input type='range' id='zoneStart' min='20' max='75' step='5' value='30' oninput='sync()'><span class='val' id='v_zoneStart'>30%</span></div>"
@"  </div>"
@"  <div class='pane' id='p2'>"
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
@"function sync(){"
@"  const fov=parseInt(g('fovRadius').value,10);"
@"  const sm=parseInt(g('smoothness').value,10);"
@"  const cy=parseInt(g('aimCenterY').value,10);"
@"  const md=parseInt(g('minDist').value,10)/10.0;"
@"  const zs=parseInt(g('zoneStart').value,10);"
@"  const wf=parseInt(g('wideFovScale').value,10)/100.0;"
@"  g('v_fovRadius').textContent=fov+'px';"
@"  g('v_smoothness').textContent=sm+'%';"
@"  g('v_aimCenterY').textContent=(cy>0?'+':'')+cy+'px';"
@"  g('v_minDist').textContent=md.toFixed(1)+'m';"
@"  g('v_zoneStart').textContent=zs+'%';"
@"  g('v_wideFovScale').textContent=wf.toFixed(2)+'x';"
@"  const s={lockEnabled:g('lockEnabled').checked,aimMode:parseInt(g('aimMode').value,10),showQuickBtn:g('showQuickBtn').checked,aimHeightZ:parseFloat(g('aimHeight').value),aimCenterY:cy,skipSelf:g('skipSelf').checked,showFov:g('showFov').checked,fovRadius:fov,smoothness:sm/100.0,minTargetDist:md,zoneStartPct:zs/100.0,wideFovEnabled:g('wideFovEnabled').checked,wideFovScale:wf};"
@"  if(window.webkit&&webkit.messageHandlers.canxeloBridge){webkit.messageHandlers.canxeloBridge.postMessage({type:'state',data:s});}"
@"}"
@"function cmd(name){if(window.webkit&&webkit.messageHandlers.canxeloBridge){webkit.messageHandlers.canxeloBridge.postMessage({type:'cmd',name:name});}}"
@"function g(id){return document.getElementById(id);}"
@"window.setCanxeloLockChecked=function(v){const el=g('lockEnabled');if(el){el.checked=!!v;}};"
@"window.setCanxeloLog=function(txt){const b=g('logbox');b.textContent=txt||'(trống)';b.scrollTop=b.scrollHeight;};"
@"window.onCanxeloCopied=function(){const c=g('copyBtn');c.textContent='Đã Copy!';setTimeout(()=>{c.textContent='Copy Log';},1200);};"
@"sync();"
@"</script></body></html>";

// ============================================================================
// Touch anchor state
// ============================================================================
@interface CanxeloTouchAnchor : NSObject
@property (nonatomic, assign) CGPoint anchorWin;
@property (nonatomic, assign) CGPoint synthWin;
@property (nonatomic, assign) CGPoint prevSynthWin;
@end

@implementation CanxeloTouchAnchor
@end

@interface CanxeloHost : NSObject <WKScriptMessageHandler>
+ (instancetype)sharedHost;
- (void)appendLog:(NSString *)line;
@end

// ============================================================================
// ObjC Table-Swap & Slot-Swap Registries + Clean Reverse Path
// ============================================================================
typedef struct {
    Class cls;
    SEL sel;
    IMP origImp;
    BOOL isClassMethod;
} SwizzleRecord;

typedef struct {
    void **slot;
    void *origSlotVal;
    BOOL needsProt;
} GotSwapRecord;

static SwizzleRecord gSwizzles[16];
static int gSwizzleCount = 0;

static GotSwapRecord gGotSwaps[MAX_GOT_SWAPS];
static int gGotSwapCount = 0;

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

static BOOL write_got_slot(void **slot, void *newVal, void **outOrigVal, kern_return_t *outKr) {
    if (!slot || !newVal) return NO;
    vm_size_t pageSize = vm_page_size;
    vm_address_t pageAddr = ((vm_address_t)slot) & ~(pageSize - 1);

    kern_return_t kr = vm_protect(mach_task_self(), pageAddr, pageSize, FALSE, VM_PROT_READ | VM_PROT_WRITE);
    if (kr != KERN_SUCCESS) {
        kr = vm_protect(mach_task_self(), pageAddr, pageSize, FALSE,
                        VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY);
    }
    if (outKr) *outKr = kr;
    if (kr != KERN_SUCCESS) return NO;

    void *prev = *slot;
    *slot = newVal;
    if (outOrigVal) *outOrigVal = prev;

    vm_protect(mach_task_self(), pageAddr, pageSize, FALSE, VM_PROT_READ);
    return YES;
}

static BOOL slot_already_swapped(void **slot) {
    for (int i = 0; i < gGotSwapCount; i++) {
        if (gGotSwaps[i].slot == slot) return YES;
    }
    return NO;
}

static BOOL install_slot_swap(uintptr_t imageBase, RioSlotSpec spec, const char *symName, void *hookFn, void **outRealFn) {
    void **slot = (void **)(imageBase + spec.rva);
    void *expectedReal = dlsym(RTLD_DEFAULT, symName);
    if (!expectedReal) return NO;

    uintptr_t curVal = (uintptr_t)(*slot);
    uintptr_t expectedSlotVal = (uintptr_t)expectedReal + (uintptr_t)spec.addend;
    if (curVal != expectedSlotVal) return NO;

    void *newSlotVal = (void *)((uintptr_t)hookFn + (uintptr_t)spec.addend);
    void *origSlotVal = NULL;
    kern_return_t kr = KERN_SUCCESS;
    if (!write_got_slot(slot, newSlotVal, &origSlotVal, &kr)) return NO;

    if (outRealFn && !*outRealFn) *outRealFn = expectedReal;
    if (gGotSwapCount < MAX_GOT_SWAPS) {
        gGotSwaps[gGotSwapCount++] = (GotSwapRecord){ slot, origSlotVal, YES };
    }
    return YES;
}

static void restore_all_got_swaps(void) {
    for (int i = gGotSwapCount - 1; i >= 0; i--) {
        GotSwapRecord r = gGotSwaps[i];
        if (!r.slot || !r.origSlotVal) continue;
        if (r.needsProt) {
            write_got_slot(r.slot, r.origSlotVal, NULL, NULL);
        } else {
            *r.slot = r.origSlotVal;
        }
    }
    gGotSwapCount = 0;
}

// ============================================================================
// RioGame touchEvent Interceptor & Phase-Correlated Hands-Free Aim Lock
// ============================================================================
typedef void (*RioTouchEventFn)(int32_t w0, int32_t w1, int32_t w2, int32_t w3,
                                int32_t w4, int32_t w5, int32_t w6, int32_t w7);
static RioTouchEventFn orig_touchEvent = NULL;

// Phase hint set by UIWindow sendEvent: right before EAGLView dispatches to touchEvent
static volatile int gPendingUiPhase = -1; // 0=Began, 1=Moved, 2=Ended
static int32_t gTouchCodeBegan = 0;
static int32_t gTouchCodeMoved = 2;
static int32_t gTouchCodeEnded = 1;
static int32_t gTouchW1Sample  = 0;
static BOOL gLearnedBegan      = NO;
static BOOL gLearnedMoved      = NO;
static BOOL gLearnedEnded      = NO;
static int gTouchLogCount      = 0;

static BOOL gAutoTouchActive   = NO;
static float gAutoTouchX       = 0.0f;
static float gAutoTouchY       = 0.0f;

static void hook_touchEvent(int32_t w0, int32_t w1, int32_t w2, int32_t w3,
                            int32_t w4, int32_t w5, int32_t w6, int32_t w7) {
    if (gPendingUiPhase == 0 && !gLearnedBegan) {
        gTouchCodeBegan = w0;
        gTouchW1Sample = w1;
        gLearnedBegan = YES;
    } else if (gPendingUiPhase == 1 && !gLearnedMoved) {
        gTouchCodeMoved = w0;
        gTouchW1Sample = w1;
        gLearnedMoved = YES;
    } else if (gPendingUiPhase == 2 && !gLearnedEnded) {
        gTouchCodeEnded = w0;
        gTouchW1Sample = w1;
        gLearnedEnded = YES;
    }
    if (gTouchLogCount < 6) {
        gTouchLogCount++;
        [[CanxeloHost sharedHost] appendLog:[NSString stringWithFormat:@"[TOUCH ui=%d] w0=%d w1=%d (%d,%d)",
                                             gPendingUiPhase, w0, w1, w2, w3]];
    }
    if (orig_touchEvent) {
        orig_touchEvent(w0, w1, w2, w3, w4, w5, w6, w7);
    }
}

static void auto_aim_release(void) {
    if (!gAutoTouchActive || !orig_touchEvent) return;
    orig_touchEvent(gTouchCodeEnded, gTouchW1Sample, (int32_t)gAutoTouchX, (int32_t)gAutoTouchY, 0, 0, 0, 0);
    gAutoTouchActive = NO;
}

static void auto_aim_step(float errX, float errY, float smoothness, float screenW, float screenH, float scale) {
    if (!orig_touchEvent) return;
    if (fabsf(errX) < 1.2f && fabsf(errY) < 1.2f) return;

    float stepX = MAX(-56.0f, MIN(56.0f, errX * smoothness)) * scale;
    float stepY = MAX(-56.0f, MIN(56.0f, errY * smoothness)) * scale;

    float anchorX = screenW * 0.72f * scale;
    float anchorY = screenH * 0.50f * scale;

    if (!gAutoTouchActive) {
        gAutoTouchX = anchorX;
        gAutoTouchY = anchorY;
        orig_touchEvent(gTouchCodeBegan, gTouchW1Sample, (int32_t)gAutoTouchX, (int32_t)gAutoTouchY, 0, 0, 0, 0);
        gAutoTouchActive = YES;
    }

    gAutoTouchX += stepX;
    gAutoTouchY += stepY;

    if (gAutoTouchX < screenW * 0.45f * scale || gAutoTouchX > screenW * 0.92f * scale ||
        gAutoTouchY < screenH * 0.15f * scale || gAutoTouchY > screenH * 0.85f * scale) {
        orig_touchEvent(gTouchCodeEnded, gTouchW1Sample, (int32_t)gAutoTouchX, (int32_t)gAutoTouchY, 0, 0, 0, 0);
        gAutoTouchX = anchorX;
        gAutoTouchY = anchorY;
        orig_touchEvent(gTouchCodeBegan, gTouchW1Sample, (int32_t)gAutoTouchX, (int32_t)gAutoTouchY, 0, 0, 0, 0);
        gAutoTouchX += stepX;
        gAutoTouchY += stepY;
    }

    orig_touchEvent(gTouchCodeMoved, gTouchW1Sample, (int32_t)gAutoTouchX, (int32_t)gAutoTouchY, 0, 0, 0, 0);
}

// ============================================================================
// OpenGL ES Render-Thread Wide FOV & 3D Head-Projected Target Collector
// ============================================================================
typedef struct {
    GLuint program;
    GLint locProj;
    GLint locView;
    GLint locObj;
    GLint locBones0;
    GLint locBones1;
    GLint locBones2;
} ProgUniformInfo;

static ProgUniformInfo gProgCache[MAX_PROG_CACHE];
static int gProgCacheCount = 0;
static GLuint gCurrentProgram = 0;

static void (*orig_glUseProgram)(GLuint program) = NULL;
static void (*orig_glDrawElements)(GLenum mode, GLsizei count, GLenum type, const void *indices) = NULL;
static void (*orig_glDrawArrays)(GLenum mode, GLint first, GLsizei count) = NULL;

static os_unfair_lock gTargetLock = OS_UNFAIR_LOCK_INIT;
static CanxeloTarget gPendingTargets[MAX_FRAME_TARGETS];
static int gPendingCount = 0;
static CanxeloTarget gPublishedTargets[MAX_FRAME_TARGETS];
static int gPublishedCount = 0;

static volatile BOOL gCollectTargets = NO;
static volatile BOOL gWideFovEnabled = NO;
static volatile float gWideFovScale  = 1.25f;
static volatile float gAimHeightZ    = 0.72f;
static volatile float gScreenW       = 844.0f;
static volatile float gScreenH       = 390.0f;

static const ProgUniformInfo *inspect_and_cache_program(GLuint program) {
    if (program == 0) return NULL;
    for (int i = 0; i < gProgCacheCount; i++) {
        if (gProgCache[i].program == program) {
            return &gProgCache[i];
        }
    }
    if (gProgCacheCount >= MAX_PROG_CACHE) return NULL;

    ProgUniformInfo info;
    info.program   = program;
    info.locProj   = -1;
    info.locView   = -1;
    info.locObj    = -1;
    info.locBones0 = -1;
    info.locBones1 = -1;
    info.locBones2 = -1;

    GLint activeCount = 0;
    glGetProgramiv(program, GL_ACTIVE_UNIFORMS, &activeCount);

    GLint maxCheck = activeCount > 64 ? 64 : activeCount;
    for (GLint i = 0; i < maxCheck; i++) {
        GLchar uname[128] = {0};
        GLsizei len = 0;
        GLint size = 0;
        GLenum type = 0;
        glGetActiveUniform(program, (GLuint)i, sizeof(uname) - 1, &len, &size, &type, uname);
        if (len <= 0) continue;

        GLint loc = glGetUniformLocation(program, uname);
        if (type == GL_FLOAT_MAT4) {
            if (strcasecmp(uname, "ProjMatrix") == 0 || strcasestr(uname, "Proj") != NULL) {
                if (info.locProj < 0) info.locProj = loc;
            } else if (strcasecmp(uname, "ViewMatrix") == 0 || strcasestr(uname, "View") != NULL) {
                if (info.locView < 0) info.locView = loc;
            } else if (strcasestr(uname, "Obj") != NULL || strcasestr(uname, "Model") != NULL || strcasestr(uname, "World") != NULL) {
                if (info.locObj < 0) info.locObj = loc;
            }
        } else if (type == GL_FLOAT_VEC4) {
            if (strcasestr(uname, "Bone") != NULL) {
                if (info.locBones0 < 0) {
                    info.locBones0 = glGetUniformLocation(program, "Bones[0]");
                    if (info.locBones0 < 0) info.locBones0 = loc;
                    info.locBones1 = glGetUniformLocation(program, "Bones[1]");
                    info.locBones2 = glGetUniformLocation(program, "Bones[2]");
                }
            }
        }
    }

    gProgCache[gProgCacheCount] = info;
    return &gProgCache[gProgCacheCount++];
}

static BOOL begin_draw_wide_fov(const ProgUniformInfo *info, GLfloat savedProj[16], GLfloat activeProj[16]) {
    if (!info || info->locProj < 0) return NO;
    glGetUniformfv(gCurrentProgram, info->locProj, savedProj);
    memcpy(activeProj, savedProj, sizeof(GLfloat) * 16);

    if (gWideFovEnabled && gWideFovScale > 1.01f &&
        fabsf(savedProj[15]) < 0.01f && fabsf(savedProj[11]) > 0.5f &&
        fabsf(savedProj[0]) > 0.05f && fabsf(savedProj[5]) > 0.05f) {
        float inv = 1.0f / gWideFovScale;
        activeProj[0] *= inv;
        activeProj[5] *= inv;
        glUniformMatrix4fv(info->locProj, 1, GL_FALSE, activeProj);
        return YES;
    }
    return NO;
}

static void collect_skinned_target(const ProgUniformInfo *info, const GLfloat proj[16]) {
    if (!gCollectTargets || !info || info->locBones0 < 0 || info->locView < 0 || info->locProj < 0) return;

    GLfloat view[16] = {0};
    glGetUniformfv(gCurrentProgram, info->locView, view);

    GLfloat b0[4] = {0}, b1[4] = {0}, b2[4] = {0};
    glGetUniformfv(gCurrentProgram, info->locBones0, b0);
    if (info->locBones1 >= 0) glGetUniformfv(gCurrentProgram, info->locBones1, b1);
    if (info->locBones2 >= 0) glGetUniformfv(gCurrentProgram, info->locBones2, b2);

    float lx = b0[3];
    float ly = b1[3];
    float lz = b2[3] + gAimHeightZ;

    float wx = lx, wy = ly, wz = lz;
    if (info->locObj >= 0) {
        GLfloat obj[16] = {0};
        glGetUniformfv(gCurrentProgram, info->locObj, obj);
        wx = obj[0] * lx + obj[4] * ly + obj[8]  * lz + obj[12];
        wy = obj[1] * lx + obj[5] * ly + obj[9]  * lz + obj[13];
        wz = obj[2] * lx + obj[6] * ly + obj[10] * lz + obj[14];
    }

    float vx = view[0] * wx + view[4] * wy + view[8]  * wz + view[12];
    float vy = view[1] * wx + view[5] * wy + view[9]  * wz + view[13];
    float vz = view[2] * wx + view[6] * wy + view[10] * wz + view[14];
    float vw = view[3] * wx + view[7] * wy + view[11] * wz + view[15];

    float cx = proj[0] * vx + proj[4] * vy + proj[8]  * vz + proj[12] * vw;
    float cy = proj[1] * vx + proj[5] * vy + proj[9]  * vz + proj[13] * vw;
    float cw = proj[3] * vx + proj[7] * vy + proj[11] * vz + proj[15] * vw;

    if (cw <= 0.1f) return;

    float ndcX = cx / cw;
    float ndcY = cy / cw;
    if (ndcX < -1.25f || ndcX > 1.25f || ndcY < -1.25f || ndcY > 1.25f) return;

    float sx = (ndcX * 0.5f + 0.5f) * gScreenW;
    float sy = (0.5f - ndcY * 0.5f) * gScreenH;
    float dist = sqrtf(vx * vx + vy * vy + vz * vz);

    for (int i = 0; i < gPendingCount; i++) {
        float dx = gPendingTargets[i].sx - sx;
        float dy = gPendingTargets[i].sy - sy;
        if (dx * dx + dy * dy < 196.0f) return;
    }

    if (gPendingCount < MAX_FRAME_TARGETS) {
        gPendingTargets[gPendingCount++] = (CanxeloTarget){ sx, sy, dist, wx, wy, wz };
    }
}

static void on_gl_frame_present(void) {
    if (!gCollectTargets) return;
    os_unfair_lock_lock(&gTargetLock);
    gPublishedCount = gPendingCount;
    if (gPendingCount > 0) {
        memcpy(gPublishedTargets, gPendingTargets, sizeof(CanxeloTarget) * (size_t)gPendingCount);
    }
    os_unfair_lock_unlock(&gTargetLock);
    gPendingCount = 0;
}

static void hook_glUseProgram(GLuint program) {
    gCurrentProgram = program;
    if (orig_glUseProgram) {
        orig_glUseProgram(program);
    }
}

static void hook_glDrawElements(GLenum mode, GLsizei count, GLenum type, const void *indices) {
    BOOL needHook = (gCurrentProgram != 0 && (gWideFovEnabled || (gCollectTargets && count >= 12)));
    const ProgUniformInfo *info = needHook ? inspect_and_cache_program(gCurrentProgram) : NULL;
    GLfloat savedProj[16] = {0}, activeProj[16] = {0};
    BOOL modifiedProj = NO;

    if (info && info->locProj >= 0 && (gWideFovEnabled || (gCollectTargets && info->locBones0 >= 0))) {
        modifiedProj = begin_draw_wide_fov(info, savedProj, activeProj);
    }

    if (orig_glDrawElements) {
        orig_glDrawElements(mode, count, type, indices);
    }

    if (modifiedProj) {
        glUniformMatrix4fv(info->locProj, 1, GL_FALSE, savedProj);
    }

    if (gCollectTargets && count >= 12 && info && info->locBones0 >= 0) {
        collect_skinned_target(info, activeProj);
    }
}

static void hook_glDrawArrays(GLenum mode, GLint first, GLsizei count) {
    BOOL needHook = (gCurrentProgram != 0 && (gWideFovEnabled || (gCollectTargets && count >= 12)));
    const ProgUniformInfo *info = needHook ? inspect_and_cache_program(gCurrentProgram) : NULL;
    GLfloat savedProj[16] = {0}, activeProj[16] = {0};
    BOOL modifiedProj = NO;

    if (info && info->locProj >= 0 && (gWideFovEnabled || (gCollectTargets && info->locBones0 >= 0))) {
        modifiedProj = begin_draw_wide_fov(info, savedProj, activeProj);
    }

    if (orig_glDrawArrays) {
        orig_glDrawArrays(mode, first, count);
    }

    if (modifiedProj) {
        glUniformMatrix4fv(info->locProj, 1, GL_FALSE, savedProj);
    }

    if (gCollectTargets && count >= 12 && info && info->locBones0 >= 0) {
        collect_skinned_target(info, activeProj);
    }
}

static void *hook_dlsym(void *handle, const char *symbol) {
    void *res = dlsym(handle, symbol);
    if (symbol && res) {
        if (strcmp(symbol, "glUseProgram") == 0) {
            if (!orig_glUseProgram) orig_glUseProgram = (void (*)(GLuint))res;
            return (void *)hook_glUseProgram;
        }
        if (strcmp(symbol, "glDrawElements") == 0) {
            if (!orig_glDrawElements) orig_glDrawElements = (void (*)(GLenum, GLsizei, GLenum, const void *))res;
            return (void *)hook_glDrawElements;
        }
        if (strcmp(symbol, "glDrawArrays") == 0) {
            if (!orig_glDrawArrays) orig_glDrawArrays = (void (*)(GLenum, GLint, GLsizei))res;
            return (void *)hook_glDrawArrays;
        }
    }
    return res;
}

// ============================================================================
// Overlay, FPS FOV Reticle, Hard 3D Pin & Aim Steering Host
// ============================================================================
@interface CanxeloHost ()
@property (nonatomic, strong) UIButton *toggleButton;
@property (nonatomic, strong) UIButton *quickLockButton;
@property (nonatomic, strong) UIView *panelContainer;
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) CAShapeLayer *fovLayer;
@property (nonatomic, strong) CAShapeLayer *crosshairLayer;
@property (nonatomic, strong) CAShapeLayer *reticleRingLayer;
@property (nonatomic, strong) CAShapeLayer *reticleDotLayer;
@property (nonatomic, strong) CADisplayLink *displayLink;
@property (nonatomic, strong) UIEvent *lastTouchEvent;
@property (nonatomic, strong) id launchObserver;
@property (nonatomic, strong) id terminateObserver;
@property (nonatomic, strong) NSMutableArray<NSString *> *logLines;
@property (nonatomic, strong) NSMapTable<UITouch *, CanxeloTouchAnchor *> *lockedTouchAnchors;
@property (nonatomic, assign) BOOL installed;
@property (nonatomic, assign) BOOL hooksInstalled;
@property (nonatomic, assign) BOOL glHooksActive;
@property (nonatomic, assign) CanxeloState state;
@property (nonatomic, assign) BOOL hasLockedTarget;
@property (nonatomic, assign) CanxeloTarget currentTarget;
@property (nonatomic, assign) NSInteger missedTargetFrames;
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
        _state.lockEnabled    = NO;
        _state.aimMode        = 0;
        _state.showQuickBtn   = YES;
        _state.skipSelf       = YES;
        _state.aimHeightZ     = 0.72f;
        _state.aimCenterY     = 0.0f;
        _state.zoneStartPct   = 0.30f;
        _state.fovRadius      = 150.0f;
        _state.smoothness     = 0.75f;
        _state.minTargetDist  = 4.2f;
        _state.showFov        = YES;
        _state.wideFovEnabled = NO;
        _state.wideFovScale   = 1.25f;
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
    if (self.quickLockButton && (view == self.quickLockButton || [view isDescendantOfView:self.quickLockButton])) return YES;
    if (self.panelContainer && (view == self.panelContainer || [view isDescendantOfView:self.panelContainer])) return YES;
    return NO;
}

- (BOOL)findRioGameHeader:(const struct mach_header_64 **)outHeader slide:(intptr_t *)outSlide {
    uint32_t count = _dyld_image_count();
    for (uint32_t i = 0; i < count; i++) {
        const char *name = _dyld_get_image_name(i);
        if (name && strstr(name, "RioGame.framework/RioGame") != NULL) {
            if (outHeader) *outHeader = (const struct mach_header_64 *)_dyld_get_image_header(i);
            if (outSlide) *outSlide = _dyld_get_image_vmaddr_slide(i);
            return YES;
        }
    }
    return NO;
}

- (void)scanRioGameWritableSegments:(const char *)tag {
    const struct mach_header_64 *mh = NULL;
    intptr_t slide = 0;
    if (![self findRioGameHeader:&mh slide:&slide] || !mh) return;

    void *realUseProg = dlsym(RTLD_DEFAULT, "glUseProgram");
    void *realDrawEl  = dlsym(RTLD_DEFAULT, "glDrawElements");
    void *realDrawArr = dlsym(RTLD_DEFAULT, "glDrawArrays");
    if (!orig_glUseProgram && realUseProg) orig_glUseProgram = (void (*)(GLuint))realUseProg;
    if (!orig_glDrawElements && realDrawEl) orig_glDrawElements = (void (*)(GLenum, GLsizei, GLenum, const void *))realDrawEl;
    if (!orig_glDrawArrays && realDrawArr) orig_glDrawArrays = (void (*)(GLenum, GLint, GLsizei))realDrawArr;

    const uint8_t *cmdPtr = (const uint8_t *)(mh + 1);
    for (uint32_t i = 0; i < mh->ncmds; i++) {
        const struct load_command *lc = (const struct load_command *)cmdPtr;
        if (lc->cmd == LC_SEGMENT_64) {
            const struct segment_command_64 *seg = (const struct segment_command_64 *)cmdPtr;
            if (strcmp(seg->segname, "__DATA") == 0 || strcmp(seg->segname, "__DATASTUB") == 0) {
                vm_address_t segStart = (vm_address_t)((uintptr_t)slide + seg->vmaddr);
                vm_address_t segEnd = segStart + (vm_size_t)seg->vmsize;
                vm_address_t cur = segStart;
                while (cur < segEnd) {
                    vm_address_t regAddr = cur;
                    vm_size_t regSize = 0;
                    vm_region_basic_info_data_64_t info;
                    mach_msg_type_number_t infoCnt = VM_REGION_BASIC_INFO_COUNT_64;
                    mach_port_t objName = MACH_PORT_NULL;
                    kern_return_t kr = vm_region_64(mach_task_self(), &regAddr, &regSize,
                                                    VM_REGION_BASIC_INFO_64, (vm_region_info_t)&info, &infoCnt, &objName);
                    if (kr != KERN_SUCCESS || regSize == 0 || regAddr >= segEnd) break;

                    vm_address_t scanStart = regAddr > segStart ? regAddr : segStart;
                    vm_address_t scanEnd = (regAddr + regSize) < segEnd ? (regAddr + regSize) : segEnd;
                    if ((info.protection & (VM_PROT_READ | VM_PROT_WRITE)) == (VM_PROT_READ | VM_PROT_WRITE)) {
                        for (uintptr_t p = (uintptr_t)scanStart; p + sizeof(void *) <= (uintptr_t)scanEnd; p += sizeof(void *)) {
                            void **slot = (void **)p;
                            void *val = *slot;
                            if (val == NULL || slot_already_swapped(slot)) continue;
                            if (val == realUseProg) {
                                *slot = (void *)hook_glUseProgram;
                                if (gGotSwapCount < MAX_GOT_SWAPS) gGotSwaps[gGotSwapCount++] = (GotSwapRecord){ slot, val, NO };
                            } else if (val == realDrawEl) {
                                *slot = (void *)hook_glDrawElements;
                                if (gGotSwapCount < MAX_GOT_SWAPS) gGotSwaps[gGotSwapCount++] = (GotSwapRecord){ slot, val, NO };
                            } else if (val == realDrawArr) {
                                *slot = (void *)hook_glDrawArrays;
                                if (gGotSwapCount < MAX_GOT_SWAPS) gGotSwaps[gGotSwapCount++] = (GotSwapRecord){ slot, val, NO };
                            }
                        }
                    }
                    cur = regAddr + regSize;
                }
            }
        }
        cmdPtr += lc->cmdsize;
    }
}

- (void)installRioGameSlots {
    if (self.glHooksActive) return;

    uintptr_t mainBase = (uintptr_t)_dyld_get_image_header(0);
    if (mainBase) {
        RioSlotSpec teSpec = { kRioRise_touchEvent_GOT_RVA, 0ULL };
        if (install_slot_swap(mainBase, teSpec, "touchEvent", (void *)hook_touchEvent, (void **)&orig_touchEvent)) {
            [self appendLog:@"[AIM] Bound RioRise.touchEvent GOT"];
        }
    }

    const struct mach_header_64 *mh = NULL;
    if (![self findRioGameHeader:&mh slide:NULL] || !mh) return;
    uintptr_t base = (uintptr_t)mh;

    int swapped = 0;
    void *dummyDlsym = NULL;
    for (size_t i = 0; i < sizeof(kRioDlsymSlots) / sizeof(kRioDlsymSlots[0]); i++) {
        if (install_slot_swap(base, kRioDlsymSlots[i], "dlsym", (void *)hook_dlsym, &dummyDlsym)) swapped++;
    }
    for (size_t i = 0; i < sizeof(kRioUseProgramSlots) / sizeof(kRioUseProgramSlots[0]); i++) {
        if (install_slot_swap(base, kRioUseProgramSlots[i], "glUseProgram",
                              (void *)hook_glUseProgram, (void **)&orig_glUseProgram)) swapped++;
    }
    for (size_t i = 0; i < sizeof(kRioDrawArraysSlots) / sizeof(kRioDrawArraysSlots[0]); i++) {
        if (install_slot_swap(base, kRioDrawArraysSlots[i], "glDrawArrays",
                              (void *)hook_glDrawArrays, (void **)&orig_glDrawArrays)) swapped++;
    }
    for (size_t i = 0; i < sizeof(kRioDrawElementsSlots) / sizeof(kRioDrawElementsSlots[0]); i++) {
        if (install_slot_swap(base, kRioDrawElementsSlots[i], "glDrawElements",
                              (void *)hook_glDrawElements, (void **)&orig_glDrawElements)) swapped++;
    }

    self.glHooksActive = (swapped > 0);
    [self appendLog:[NSString stringWithFormat:@"[GL] Bound %d slots @ 0x%lx", swapped, (unsigned long)base]];
    [self scanRioGameWritableSegments:"init"];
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

    // 2. Bind RioGame & RioRise GOT slots + scan writable tables
    [self installRioGameSlots];

    // 3. EAGLContext presentRenderbuffer: frame boundary
    Class eaglCls = [EAGLContext class];
    SEL presentSel = @selector(presentRenderbuffer:);
    if (eaglCls && class_getInstanceMethod(eaglCls, presentSel)) {
        __block IMP origPresent = NULL;
        origPresent = install_table_swap(eaglCls, presentSel, NO, ^BOOL(EAGLContext *ctx, NSUInteger target) {
            on_gl_frame_present();
            return origPresent ? ((BOOL (*)(id, SEL, NSUInteger))origPresent)(ctx, presentSel, target) : YES;
        });
    }

    // 4. Touch tracking, phase correlation & steering
    Class touchCls = [UITouch class];
    SEL locSel = @selector(locationInView:);
    SEL prevLocSel = @selector(previousLocationInView:);
    __block IMP origLocImp = NULL;
    __block IMP origPrevLocImp = NULL;

    Class winCls = [UIWindow class];
    SEL sendEvSel = @selector(sendEvent:);
    if (winCls && class_getInstanceMethod(winCls, sendEvSel)) {
        __block IMP origSendEv = NULL;
        origSendEv = install_table_swap(winCls, sendEvSel, NO, ^(UIWindow *win, UIEvent *event) {
            CanxeloHost *host = [CanxeloHost sharedHost];
            int uiPhaseHint = -1;
            if (event.type == UIEventTypeTouches) {
                host.lastTouchEvent = event;
                for (UITouch *t in [event allTouches]) {
                    if ([host isCanxeloView:t.view]) continue;
                    if (t.phase == UITouchPhaseBegan) uiPhaseHint = 0;
                    else if (t.phase == UITouchPhaseMoved && uiPhaseHint < 0) uiPhaseHint = 1;
                    else if ((t.phase == UITouchPhaseEnded || t.phase == UITouchPhaseCancelled) && uiPhaseHint < 0) uiPhaseHint = 2;

                    if (host.state.lockEnabled) {
                        if (t.phase == UITouchPhaseBegan) {
                            CGPoint wpt = origLocImp
                                ? ((CGPoint (*)(id, SEL, UIView *))origLocImp)(t, locSel, win)
                                : CGPointZero;
                            CGFloat thresholdX = win.bounds.size.width * host.state.zoneStartPct;
                            if (wpt.x >= thresholdX) {
                                CanxeloTouchAnchor *a = [[CanxeloTouchAnchor alloc] init];
                                a.anchorWin = wpt;
                                a.synthWin = wpt;
                                a.prevSynthWin = wpt;
                                @synchronized (host.lockedTouchAnchors) {
                                    [host.lockedTouchAnchors setObject:a forKey:t];
                                }
                            }
                        } else if (t.phase == UITouchPhaseEnded || t.phase == UITouchPhaseCancelled) {
                            dispatch_async(dispatch_get_main_queue(), ^{
                                @synchronized (host.lockedTouchAnchors) {
                                    [host.lockedTouchAnchors removeObjectForKey:t];
                                }
                            });
                        }
                    }
                }
            }
            gPendingUiPhase = uiPhaseHint;
            if (origSendEv) {
                ((void (*)(id, SEL, UIEvent *))origSendEv)(win, sendEvSel, event);
            }
            gPendingUiPhase = -1;
        });
    }

    if (touchCls && class_getInstanceMethod(touchCls, locSel)) {
        origLocImp = install_table_swap(touchCls, locSel, NO, ^CGPoint(UITouch *t, UIView *view) {
            CGPoint realPt = origLocImp ? ((CGPoint (*)(id, SEL, UIView *))origLocImp)(t, locSel, view) : CGPointZero;
            CanxeloHost *host = [CanxeloHost sharedHost];
            if (!host.state.lockEnabled || [host isCanxeloView:view] || [host isCanxeloView:t.view]) {
                return realPt;
            }
            CanxeloTouchAnchor *a = nil;
            @synchronized (host.lockedTouchAnchors) {
                a = [host.lockedTouchAnchors objectForKey:t];
            }
            if (!a) return realPt;

            UIWindow *win = t.window;
            if (host.state.aimMode == 0 || host.state.aimMode == 1) {
                if (!host.hasLockedTarget) return realPt;
                return (view && win) ? [win convertPoint:a.synthWin toView:view] : a.synthWin;
            }

            CGPoint anchorInView = (view && win) ? [win convertPoint:a.anchorWin toView:view] : a.anchorWin;
            if (host.state.aimMode == 2) {
                return anchorInView;
            } else {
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
            CanxeloTouchAnchor *a = nil;
            @synchronized (host.lockedTouchAnchors) {
                a = [host.lockedTouchAnchors objectForKey:t];
            }
            if (!a) return realPt;

            UIWindow *win = t.window;
            if (host.state.aimMode == 0 || host.state.aimMode == 1) {
                if (!host.hasLockedTarget) return realPt;
                return (view && win) ? [win convertPoint:a.prevSynthWin toView:view] : a.prevSynthWin;
            }

            CGPoint anchorInView = (view && win) ? [win convertPoint:a.anchorWin toView:view] : a.anchorWin;
            if (host.state.aimMode == 2) {
                return anchorInView;
            } else {
                return CGPointMake(realPt.x, anchorInView.y);
            }
        });
    }

    [self appendLog:@"[canxelo] Ready (v12 FPS Aim + Hard Aim Lock + Wide FOV)"];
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

- (void)driveAimStepWithCenter:(CGPoint)center window:(UIWindow *)win {
    CGFloat errX = self.currentTarget.sx - center.x;
    CGFloat errY = self.currentTarget.sy - center.y;

    NSMutableArray<UITouch *> *activeTouches = [NSMutableArray array];
    @synchronized (self.lockedTouchAnchors) {
        for (UITouch *t in self.lockedTouchAnchors) {
            if (t.phase != UITouchPhaseEnded && t.phase != UITouchPhaseCancelled && t.view != nil) {
                [activeTouches addObject:t];
            }
        }
    }

    if (activeTouches.count > 0) {
        auto_aim_release();
        CGFloat sm = (self.state.aimMode == 1) ? MAX(0.75f, self.state.smoothness) : self.state.smoothness;
        CGFloat deadzone = (self.state.aimMode == 1) ? 1.2 : 2.0;
        CGFloat maxStep  = (self.state.aimMode == 1) ? 56.0 : 38.0;
        CGFloat stepX = (fabs(errX) < deadzone) ? 0.0 : MAX(-maxStep, MIN(maxStep, errX * sm));
        CGFloat stepY = (fabs(errY) < deadzone) ? 0.0 : MAX(-maxStep, MIN(maxStep, errY * sm));
        if (stepX == 0.0 && stepY == 0.0) return;

        for (UITouch *t in activeTouches) {
            CanxeloTouchAnchor *a = nil;
            @synchronized (self.lockedTouchAnchors) {
                a = [self.lockedTouchAnchors objectForKey:t];
            }
            if (!a) continue;
            a.prevSynthWin = a.synthWin;
            a.synthWin = CGPointMake(a.synthWin.x + stepX, a.synthWin.y + stepY);
            [t.view touchesMoved:[NSSet setWithObject:t] withEvent:self.lastTouchEvent];
        }
    } else if (self.state.aimMode == 1) {
        CGFloat scale = win.screen.scale > 0.0 ? win.screen.scale : [UIScreen mainScreen].scale;
        float lockSm = MAX(0.75f, self.state.smoothness);
        auto_aim_step((float)errX, (float)errY, lockSm,
                      (float)win.bounds.size.width, (float)win.bounds.size.height, (float)scale);
    }
}

- (void)onDisplayTick:(CADisplayLink *)link {
    UIWindow *win = [self activeKeyWindow];
    if (!win) return;

    CGFloat w = win.bounds.size.width;
    CGFloat h = win.bounds.size.height;
    gScreenW = (float)w;
    gScreenH = (float)h;
    gWideFovEnabled = self.state.wideFovEnabled;
    gWideFovScale   = self.state.wideFovScale;
    gAimHeightZ     = self.state.aimHeightZ;

    BOOL isFovAimMode = (self.state.aimMode == 0);
    BOOL isHardLockMode = (self.state.aimMode == 1);
    BOOL wantAim = (self.state.lockEnabled && (isFovAimMode || isHardLockMode));
    gCollectTargets = wantAim;

    CGFloat cx = w * 0.5f;
    CGFloat cy = h * 0.5f + self.state.aimCenterY;

    if (!wantAim) {
        self.hasLockedTarget = NO;
        self.missedTargetFrames = 0;
        auto_aim_release();
        [self updateQuickLockStyle:NO];
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        self.fovLayer.hidden = YES;
        self.crosshairLayer.hidden = YES;
        self.reticleRingLayer.hidden = YES;
        self.reticleDotLayer.hidden = YES;
        [CATransaction commit];
        return;
    }

    CanxeloTarget localTargets[MAX_FRAME_TARGETS];
    int count = 0;
    os_unfair_lock_lock(&gTargetLock);
    count = gPublishedCount;
    if (count > 0) {
        memcpy(localTargets, gPublishedTargets, sizeof(CanxeloTarget) * (size_t)count);
    }
    os_unfair_lock_unlock(&gTargetLock);

    int selfIdx = -1;
    if (self.state.skipSelf && count > 0) {
        float closestDist = 6.2f;
        for (int i = 0; i < count; i++) {
            CanxeloTarget t = localTargets[i];
            if (t.dist < closestDist && fabs(t.sx - cx) < w * 0.24 && t.sy > h * 0.34) {
                closestDist = t.dist;
                selfIdx = i;
            }
        }
    }

    BOOL hasTouchDown = NO;
    if (isFovAimMode) {
        @synchronized (self.lockedTouchAnchors) {
            hasTouchDown = (self.lockedTouchAnchors.count > 0);
        }
        // In Aim-on-Fire mode, releasing finger immediately unpins so next burst acquires fresh target
        if (!hasTouchDown) {
            self.hasLockedTarget = NO;
            self.missedTargetFrames = 0;
        }
    }

    BOOL found = NO;
    CanxeloTarget bestTarget = {0};

    // 1. Hard 3D Target Pinning: stay locked on THAT exact target until dead/lost or disabled
    if (self.hasLockedTarget) {
        float bestMatch3D = 2.6f;
        for (int i = 0; i < count; i++) {
            if (i == selfIdx) continue;
            CanxeloTarget t = localTargets[i];
            if (t.dist < self.state.minTargetDist || t.dist > 140.0f) continue;
            float dx3 = t.wx - self.currentTarget.wx;
            float dy3 = t.wy - self.currentTarget.wy;
            float dz3 = t.wz - self.currentTarget.wz;
            float d3 = sqrtf(dx3 * dx3 + dy3 * dy3 + dz3 * dz3);
            if (d3 < bestMatch3D && t.sx > -80.0f && t.sx < w + 80.0f && t.sy > -80.0f && t.sy < h + 80.0f) {
                bestMatch3D = d3;
                bestTarget = t;
                found = YES;
            }
        }
        if (found) {
            self.missedTargetFrames = 0;
        } else if (self.missedTargetFrames < 15) {
            self.missedTargetFrames++;
            found = YES;
            bestTarget = self.currentTarget;
        } else {
            self.hasLockedTarget = NO;
            self.missedTargetFrames = 0;
        }
    }

    // 2. Acquire new target: inside FOV circle for Aim-on-Fire; anywhere on screen (closest to crosshair) for Hard Aim Lock
    if (!found) {
        CGFloat maxR = isHardLockMode ? hypot(w, h) : self.state.fovRadius;
        for (int i = 0; i < count; i++) {
            if (i == selfIdx) continue;
            CanxeloTarget t = localTargets[i];
            if (t.dist < self.state.minTargetDist || t.dist > 140.0f) continue;
            if (t.sx < 0.0f || t.sx > w || t.sy < 0.0f || t.sy > h) continue;

            CGFloat dx = t.sx - cx;
            CGFloat dy = t.sy - cy;
            CGFloat d = hypot(dx, dy);
            if (d <= maxR) {
                maxR = d;
                bestTarget = t;
                found = YES;
            }
        }
        self.missedTargetFrames = 0;
    }

    self.hasLockedTarget = found;
    if (found) {
        self.currentTarget = bestTarget;
        if (isHardLockMode || (isFovAimMode && hasTouchDown)) {
            [self driveAimStepWithCenter:CGPointMake(cx, cy) window:win];
        }
    } else {
        auto_aim_release();
    }
    [self updateQuickLockStyle:found];

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (self.state.showFov) {
        if (isFovAimMode) {
            CGFloat r = self.state.fovRadius;
            UIBezierPath *fovPath = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(cx - r, cy - r, r * 2.0, r * 2.0)];
            self.fovLayer.path = fovPath.CGPath;
            self.fovLayer.strokeColor = (found && hasTouchDown)
                ? [UIColor colorWithRed:0.13 green:0.90 blue:0.45 alpha:0.75].CGColor
                : [UIColor colorWithRed:0.22 green:0.74 blue:0.97 alpha:0.50].CGColor;
            self.fovLayer.hidden = NO;
        } else {
            self.fovLayer.hidden = YES;
        }

        UIBezierPath *chPath = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(cx - 2.0, cy - 2.0, 4.0, 4.0)];
        self.crosshairLayer.path = chPath.CGPath;
        self.crosshairLayer.hidden = NO;

        if (found) {
            CGFloat tx = bestTarget.sx;
            CGFloat ty = bestTarget.sy;
            UIBezierPath *ringPath = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(tx - 9.0, ty - 9.0, 18.0, 18.0)];
            UIBezierPath *dotPath  = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(tx - 3.5, ty - 3.5, 7.0, 7.0)];
            self.reticleRingLayer.path = ringPath.CGPath;
            self.reticleDotLayer.path  = dotPath.CGPath;
            self.reticleRingLayer.hidden = NO;
            self.reticleDotLayer.hidden  = NO;
        } else {
            self.reticleRingLayer.hidden = YES;
            self.reticleDotLayer.hidden  = YES;
        }
    } else {
        self.fovLayer.hidden = YES;
        self.crosshairLayer.hidden = YES;
        self.reticleRingLayer.hidden = YES;
        self.reticleDotLayer.hidden  = YES;
    }
    [CATransaction commit];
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
    gScreenW = (float)bounds.size.width;
    gScreenH = (float)bounds.size.height;

    CAShapeLayer *fov = [CAShapeLayer layer];
    fov.fillColor = [UIColor clearColor].CGColor;
    fov.lineWidth = 1.25;
    fov.zPosition = 9990.0;
    fov.hidden = YES;
    [hostWindow.layer addSublayer:fov];
    self.fovLayer = fov;

    CAShapeLayer *ch = [CAShapeLayer layer];
    ch.fillColor = [UIColor colorWithRed:1.0 green:1.0 blue:1.0 alpha:0.75].CGColor;
    ch.strokeColor = [UIColor colorWithWhite:0.0 alpha:0.65].CGColor;
    ch.lineWidth = 0.8;
    ch.zPosition = 9990.5;
    ch.hidden = YES;
    [hostWindow.layer addSublayer:ch];
    self.crosshairLayer = ch;

    CAShapeLayer *ring = [CAShapeLayer layer];
    ring.fillColor = [UIColor colorWithRed:0.08 green:0.95 blue:0.45 alpha:0.22].CGColor;
    ring.strokeColor = [UIColor colorWithRed:0.20 green:1.00 blue:0.55 alpha:0.98].CGColor;
    ring.lineWidth = 2.0;
    ring.zPosition = 9991.0;
    ring.hidden = YES;
    [hostWindow.layer addSublayer:ring];
    self.reticleRingLayer = ring;

    CAShapeLayer *dot = [CAShapeLayer layer];
    dot.fillColor = [UIColor colorWithRed:0.20 green:1.00 blue:0.55 alpha:1.0].CGColor;
    dot.strokeColor = [UIColor colorWithWhite:0.0 alpha:0.85].CGColor;
    dot.lineWidth = 1.0;
    dot.zPosition = 9992.0;
    dot.hidden = YES;
    [hostWindow.layer addSublayer:dot];
    self.reticleDotLayer = dot;

    CADisplayLink *dl = [CADisplayLink displayLinkWithTarget:self selector:@selector(onDisplayTick:)];
    [dl addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    self.displayLink = dl;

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
    [btn addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleDrag:)]];
    [hostWindow addSubview:btn];
    self.toggleButton = btn;

    UIButton *qbtn = [UIButton buttonWithType:UIButtonTypeSystem];
    qbtn.frame = CGRectMake(startX + kToggleWidth + 8.0, startY, kQuickLockWidth, kQuickLockHeight);
    [qbtn setTitle:@"AIM" forState:UIControlStateNormal];
    [qbtn setTitleColor:[UIColor colorWithRed:0.70 green:0.77 blue:0.86 alpha:1.0] forState:UIControlStateNormal];
    qbtn.titleLabel.font = [UIFont boldSystemFontOfSize:12.0];
    qbtn.backgroundColor = [UIColor colorWithRed:0.08 green:0.10 blue:0.14 alpha:0.90];
    qbtn.layer.cornerRadius = kQuickLockHeight / 2.0;
    qbtn.layer.borderWidth = 1.2;
    qbtn.layer.borderColor = [UIColor colorWithRed:0.40 green:0.48 blue:0.58 alpha:0.65].CGColor;
    qbtn.layer.zPosition = 9999.0;
    [qbtn addTarget:self action:@selector(toggleQuickLock) forControlEvents:UIControlEventTouchUpInside];
    [qbtn addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleDrag:)]];
    [hostWindow addSubview:qbtn];
    self.quickLockButton = qbtn;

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

    [dragBar addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePanelDrag:)]];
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

- (void)toggleQuickLock {
    CanxeloState st = self.state;
    st.lockEnabled = !st.lockEnabled;
    self.state = st;
    if (!st.lockEnabled) {
        self.hasLockedTarget = NO;
        self.missedTargetFrames = 0;
        auto_aim_release();
        @synchronized (self.lockedTouchAnchors) {
            [self.lockedTouchAnchors removeAllObjects];
        }
    }
    [self updatePillStyle];
    [self updateQuickLockStyle:self.hasLockedTarget];
    NSString *js = [NSString stringWithFormat:@"window.setCanxeloLockChecked && window.setCanxeloLockChecked(%@);",
                    st.lockEnabled ? @"true" : @"false"];
    [self.webView evaluateJavaScript:js completionHandler:nil];
}

- (void)updateQuickLockStyle:(BOOL)lockedTarget {
    if (!self.quickLockButton) return;
    self.quickLockButton.hidden = !self.state.showQuickBtn;
    NSString *label = (self.state.aimMode == 1) ? @"LOCK" : @"AIM";
    [self.quickLockButton setTitle:label forState:UIControlStateNormal];

    if (!self.state.lockEnabled) {
        self.quickLockButton.layer.borderColor = [UIColor colorWithRed:0.40 green:0.48 blue:0.58 alpha:0.65].CGColor;
        [self.quickLockButton setTitleColor:[UIColor colorWithRed:0.70 green:0.77 blue:0.86 alpha:1.0] forState:UIControlStateNormal];
        self.quickLockButton.backgroundColor = [UIColor colorWithRed:0.08 green:0.10 blue:0.14 alpha:0.90];
    } else if (lockedTarget) {
        self.quickLockButton.layer.borderColor = [UIColor colorWithRed:0.13 green:0.92 blue:0.45 alpha:1.0].CGColor;
        [self.quickLockButton setTitleColor:[UIColor colorWithRed:0.58 green:1.00 blue:0.72 alpha:1.0] forState:UIControlStateNormal];
        self.quickLockButton.backgroundColor = [UIColor colorWithRed:0.05 green:0.24 blue:0.13 alpha:0.92];
    } else {
        self.quickLockButton.layer.borderColor = [UIColor colorWithRed:0.22 green:0.74 blue:0.97 alpha:0.90].CGColor;
        [self.quickLockButton setTitleColor:[UIColor colorWithRed:0.49 green:0.83 blue:0.99 alpha:1.0] forState:UIControlStateNormal];
        self.quickLockButton.backgroundColor = [UIColor colorWithRed:0.06 green:0.16 blue:0.24 alpha:0.92];
    }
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
            st.lockEnabled    = [d[@"lockEnabled"] boolValue];
            st.aimMode        = [d[@"aimMode"] intValue];
            st.showQuickBtn   = d[@"showQuickBtn"] ? [d[@"showQuickBtn"] boolValue] : YES;
            st.aimHeightZ     = d[@"aimHeightZ"] ? MAX(-0.5f, MIN(1.4f, [d[@"aimHeightZ"] floatValue])) : 0.72f;
            st.aimCenterY     = d[@"aimCenterY"] ? MAX(-60.0f, MIN(60.0f, [d[@"aimCenterY"] floatValue])) : 0.0f;
            st.skipSelf       = d[@"skipSelf"] ? [d[@"skipSelf"] boolValue] : YES;
            st.showFov        = d[@"showFov"] ? [d[@"showFov"] boolValue] : YES;
            st.fovRadius      = MAX(40.0f, MIN(400.0f, [d[@"fovRadius"] floatValue]));
            st.smoothness     = MAX(0.05f, MIN(1.00f, [d[@"smoothness"] floatValue]));
            st.minTargetDist  = MAX(1.5f, MIN(12.0f, [d[@"minTargetDist"] floatValue]));
            st.zoneStartPct   = MAX(0.20f, MIN(0.85f, [d[@"zoneStartPct"] floatValue]));
            st.wideFovEnabled = [d[@"wideFovEnabled"] boolValue];
            st.wideFovScale   = MAX(1.00f, MIN(1.60f, [d[@"wideFovScale"] floatValue]));
            self.state = st;

            if (!st.lockEnabled) {
                self.hasLockedTarget = NO;
                self.missedTargetFrames = 0;
                auto_aim_release();
                @synchronized (self.lockedTouchAnchors) {
                    [self.lockedTouchAnchors removeAllObjects];
                }
            }
            [self updatePillStyle];
            [self updateQuickLockStyle:self.hasLockedTarget];
            [self appendLog:[NSString stringWithFormat:@"[AIM] en=%d mode=%d z=+%.2f cy=%.0f sm=%.0f%%",
                             st.lockEnabled, st.aimMode, st.aimHeightZ, st.aimCenterY, st.smoothness * 100.0f]];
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
        [self.quickLockButton.superview bringSubviewToFront:self.quickLockButton];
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
    gCollectTargets = NO;
    gWideFovEnabled = NO;
    auto_aim_release();
    [self.displayLink invalidate];
    self.displayLink = nil;
    [self.fovLayer removeFromSuperlayer];
    [self.crosshairLayer removeFromSuperlayer];
    [self.reticleRingLayer removeFromSuperlayer];
    [self.reticleDotLayer removeFromSuperlayer];
    self.fovLayer = nil;
    self.crosshairLayer = nil;
    self.reticleRingLayer = nil;
    self.reticleDotLayer = nil;

    restore_all_got_swaps();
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
    [self.quickLockButton removeFromSuperview];
    [self.toggleButton removeFromSuperview];
    self.webView = nil;
    self.panelContainer = nil;
    self.quickLockButton = nil;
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
