// C:\Users\xin chao\.gemini\antigravity\scratch\canxele_riorise\src\canxele_loader.m
// Objective-C / canxele_loader.m / iOS 15.6+ / arm64 / target: com.novabits.riorise (RioRise 4.18.4 / 2.12.3)
// v18: GL-Frame-Synced Critically-Damped PD Aim Controller (fixes 120Hz ProMotion overshoot & EMA wobble)
// + Sticky 3D Crowd Target Lock + Always-On 3D Self Exclusion + Auto TouchDefaultV2/Adjustable Fire-Widget Parser
// + Game-Thread Safe Quest/Mining/GPS Teleport (0x1468d58 / 0xd59be8 -> CEntity::TeleportTo 0x4f4714) + 3 Saved Slots + 3-Clock Speed.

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
#import <sys/time.h>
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
static NSString * const kMenuVersionMarker  = @"<!-- canxelo-v19 -->";
static const NSTimeInterval kAttachDelaySec = 2.0;
static const CGFloat kToggleWidth           = 88.0;
static const CGFloat kToggleHeight          = 34.0;
static const CGFloat kQuickLockWidth        = 76.0;
static const CGFloat kQuickLockHeight       = 34.0;
static const CGFloat kPanelWidth            = 395.0;
static const CGFloat kPanelHeight           = 350.0;
static const CGFloat kSafeMargin            = 12.0;
static const NSUInteger kMaxLogLines        = 300;

// Standard GTA San Andreas RenderWare 3rd-person weapon crosshair screen multipliers
static const float kGtaCrosshairMultX = 0.530f;
static const float kGtaCrosshairMultY = 0.400f;

typedef struct {
    uintptr_t rva;
    uint64_t addend;
} RioSlotSpec;

// RioRise main binary __DATA_CONST GOT slot for RioGame._touchEvent (4.18.4 / 2.12.3)
static const uintptr_t kRioRise_touchEvent_GOT_RVA = 0x8e9fd8;

// Verified RioGame.framework/RioGame (4.18.4 / 2.12.3) CGame / GPS / Flutter-RPC RVAs
static const uintptr_t kRioGame_CGameGuard_RVA      = 0xc62188;
static const uintptr_t kRioGame_CGameInstance_RVA   = 0xc61f18; // CPlayerPed* at +0x1a8
static const uintptr_t kRioGame_PedIsInVehicle_RVA  = 0x4ea6c0;
static const uintptr_t kRioGame_PedGetVehicle_RVA   = 0x4f06e0;
static const uintptr_t kRioGame_RunClientMethod_RVA = 0x15e9e4; // void RunClientMethod(const char *json)
static const uintptr_t kRioGame_DartPostCObject_RVA = 0x1e57d58; // Writable __DATA ptr set by Dart_InitializeApiDL
static const uintptr_t kRioGame_GpsDestPos_RVA      = 0x1468d58; // Active Quest/Checkpoint/Map-Marker CVector
static const uintptr_t kRioGame_RadarGps1Flag_RVA   = 0xd8aa50;
static const uintptr_t kRioGame_RadarGps1Pos_RVA    = 0xd59bb0;
static const uintptr_t kRioGame_RadarGps2Flag_RVA   = 0xd8aa51;
static const uintptr_t kRioGame_RadarGpsPos_RVA     = 0xd59be8;  // Secondary radar_gps CVector
static const uintptr_t kRioGame_RadarMarkPos_RVA    = 0x2861730; // radar_mark CVector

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
// Engine OS_Time / CTimer slots + passive steady_clock probes (excludes RakNet 0xa0fd08..0xa0fd20)
static const RioSlotSpec kRioMediaTimeSlots[] = {
    { 0x9b1dc0, 0x32c23300ULL },
};
static const RioSlotSpec kRioGetTimeOfDaySlots[] = {
    { 0x9b1e98, 0xafa35a00ULL },
    { 0x9c3e98, 0x96324d00ULL },
};
static const RioSlotSpec kRioGetTimeOfDay96Slot = { 0x96acb8, 0x6d7de200ULL };
static const RioSlotSpec kRioSteadyClock9b9Slot = { 0x9b9000, 0x6e769600ULL };
static const RioSlotSpec kRioSteadyClockA6eSlot = { 0xa6ea98, 0x0ULL };

typedef struct {
    BOOL aimFireEnabled;   // Smooth FOV Aim ONLY when touch BEGINS inside exact Fire-widget
    BOOL aimLockEnabled;   // Hard 3D Aim Lock (hands-free pin until target dies/off)
    BOOL showQuickBtn;
    BOOL invertAimY;
    float aimHeightZ;      // 0.68 = Head, 0.32 = Chest, 0.0 = Body
    float fovRadius;       // 60 .. 280 pt
    float aimSpeed;        // 0.15 .. 1.00
    float minTargetDist;   // 1.5 .. 8.0 m
    BOOL showFov;
    // ESP
    BOOL espEnabled;
    BOOL espBox;
    BOOL espLine;
    BOOL espHead;
    BOOL espDist;
    float espMaxDist;      // 30 .. 150 m
    // View, Speed & Auto-Farm
    BOOL wideFovEnabled;
    float wideFovScale;    // 1.00 .. 1.60
    BOOL speedEnabled;
    float speedScale;      // 0.50 .. 2.50
    BOOL farmAutoInteract; // Auto-send actionLabel:click on prompt
    float farmWaitSec;     // 2.0 .. 15.0 s wait at A (ore)
} CanxeloState;

typedef struct {
    float sx;       // Aim point screen X
    float sy;       // Aim point screen Y
    float headX;    // Head top screen X
    float headY;    // Head top screen Y
    float footX;    // Feet screen X
    float footY;    // Feet screen Y
    float dist;     // Camera distance (m)
    float wx;       // 3D world X
    float wy;       // 3D world Y
    float wz;       // 3D world Z
} CanxeloTarget;

#define MAX_FRAME_TARGETS 64
#define MAX_ESP_LABELS    24
#define MAX_PROG_CACHE    64
#define MAX_GOT_SWAPS     256

// ============================================================================
// Clean minimal "canxelo" menu HTML (v18)
// ============================================================================
static NSString * const kDefaultMenuHTML =
@"<!-- canxelo-v18 -->"
@"<!doctype html><html lang='vi'><head><meta charset='utf-8'>"
@"<meta name='viewport' content='width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no'>"
@"<style>"
@"*{box-sizing:border-box;margin:0;padding:0;-webkit-user-select:none;font-family:-apple-system,system-ui,sans-serif;}"
@"body{background:rgba(16,20,28,0.96);color:#e5e7eb;font-size:13px;overflow:hidden;height:100vh;display:flex;flex-direction:column;}"
@".tabs{display:flex;align-items:center;gap:4px;padding:7px 9px;background:rgba(11,14,20,0.96);border-bottom:1px solid rgba(255,255,255,0.08);}"
@".brand{font-weight:800;font-size:13.5px;letter-spacing:.6px;color:#38bdf8;margin-right:3px;white-space:nowrap;}"
@".tab{flex:1;text-align:center;padding:6px 3px;border-radius:7px;font-size:10.5px;font-weight:700;color:#94a3b8;background:transparent;border:none;}"
@".tab.active{background:#0ea5e9;color:#ffffff;}"
@".content{flex:1;overflow-y:auto;padding:9px 11px;-webkit-overflow-scrolling:touch;}"
@".pane{display:none;flex-direction:column;gap:7px;}"
@".pane.active{display:flex;}"
@".sec{font-size:10.5px;font-weight:800;color:#cbd5e1;letter-spacing:.5px;padding-left:8px;border-left:3px solid #0ea5e9;margin-top:2px;}"
@".row{display:flex;align-items:center;justify-content:space-between;gap:8px;padding:7px 10px;border-radius:9px;background:rgba(38,46,60,0.78);border:1px solid rgba(255,255,255,0.06);}"
@".lbl{font-size:12px;color:#f1f5f9;flex:1;}"
@".val{font-size:11px;font-weight:700;color:#38bdf8;min-width:44px;text-align:right;}"
@".sw{position:relative;width:42px;height:22px;flex-shrink:0;}"
@".sw input{opacity:0;width:0;height:0;}"
@".sl{position:absolute;inset:0;background:#475569;border-radius:22px;transition:.18s;}"
@".sl:before{content:'';position:absolute;height:18px;width:18px;left:2px;top:2px;background:#fff;border-radius:50%;transition:.18s;}"
@".sw input:checked + .sl{background:#0ea5e9;}"
@".sw input:checked + .sl:before{transform:translateX(20px);}"
@"input[type=range]{-webkit-appearance:none;width:108px;height:4px;border-radius:4px;background:#475569;outline:none;}"
@"input[type=range]::-webkit-slider-thumb{-webkit-appearance:none;width:15px;height:15px;border-radius:50%;background:#ffffff;border:2px solid #0ea5e9;}"
@"select{background:rgba(22,27,36,0.96);color:#38bdf8;border:1px solid rgba(56,189,248,0.35);border-radius:7px;padding:4px 7px;font-size:11.5px;font-weight:600;outline:none;}"
@".btnrow{display:flex;gap:6px;}"
@".btn{flex:1;padding:7px 6px;border-radius:8px;border:1px solid rgba(56,189,248,0.4);background:rgba(14,165,233,0.18);color:#e0f2fe;font-weight:700;font-size:11.5px;}"
@".btn.warn{border-color:rgba(251,146,60,0.6);background:rgba(249,115,22,0.22);color:#ffedd5;}"
@".logbox{background:rgba(9,12,17,0.96);border:1px solid rgba(255,255,255,0.08);border-radius:8px;padding:8px;font-family:ui-monospace,Menlo,monospace;font-size:10px;line-height:1.35;color:#93c5fd;white-space:pre-wrap;word-break:break-all;height:195px;overflow-y:auto;user-select:text;-webkit-user-select:text;}"
@"</style></head><body>"
@"<div class='tabs'>"
@"  <span class='brand'>canxelo</span>"
@"  <button class='tab active' onclick='setTab(0,this)'>AIM</button>"
@"  <button class='tab' onclick='setTab(1,this)'>ESP</button>"
@"  <button class='tab' onclick='setTab(2,this)'>DI CHUYỂN</button>"
@"  <button class='tab' onclick='setTab(3,this)'>HỆ THỐNG</button>"
@"</div>"
@"<div class='content'>"
@"  <div class='pane active' id='p0'>"
@"    <div class='sec'>FPS AIM</div>"
@"    <div class='row'><span class='lbl'>Aim khi bắn (Trong vòng FOV)</span><label class='sw'><input type='checkbox' id='aimFireEnabled' onchange='onToggleFire()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Aim Lock (Ghim thẳng mục tiêu)</span><label class='sw'><input type='checkbox' id='aimLockEnabled' onchange='onToggleLock()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Nút LOCK nhanh trên màn hình</span><label class='sw'><input type='checkbox' id='showQuickBtn' checked onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='sec'>CÀI ĐẶT NHẮM</div>"
@"    <div class='row'><span class='lbl'>Vị trí ngắm</span><select id='aimHeight' onchange='sync()'><option value='0.68'>Đầu mục tiêu</option><option value='0.32'>Ngực / Cổ</option><option value='0.0'>Thân giữa</option></select></div>"
@"    <div class='row'><span class='lbl'>Hiện vòng FOV & Tâm FPS</span><label class='sw'><input type='checkbox' id='showFov' checked onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Vòng FOV</span><input type='range' id='fovRadius' min='60' max='280' step='10' value='140' oninput='sync()'><span class='val' id='v_fovRadius'>140px</span></div>"
@"    <div class='row'><span class='lbl'>Tốc độ kéo tâm</span><input type='range' id='aimSpeed' min='15' max='100' step='5' value='55' oninput='sync()'><span class='val' id='v_aimSpeed'>55%</span></div>"
@"    <div class='row'><span class='lbl'>Đảo trục dọc Aim</span><label class='sw'><input type='checkbox' id='invertAimY' onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Lọc khoảng cách gần</span><input type='range' id='minDist' min='10' max='80' step='5' value='15' oninput='sync()'><span class='val' id='v_minDist'>1.5m</span></div>"
@"  </div>"
@"  <div class='pane' id='p1'>"
@"    <div class='sec'>PRO ESP (VIỀN ĐEN SẮC NÉT)</div>"
@"    <div class='row'><span class='lbl'>Bật ESP</span><label class='sw'><input type='checkbox' id='espEnabled' checked onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Khung góc (Corner Box)</span><label class='sw'><input type='checkbox' id='espBox' checked onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Đường nối đáy (Snapline)</span><label class='sw'><input type='checkbox' id='espLine' onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Điểm đầu (Head Dot)</span><label class='sw'><input type='checkbox' id='espHead' checked onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Khoảng cách (m) & Đếm địch</span><label class='sw'><input type='checkbox' id='espDist' checked onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Tầm quét ESP</span><input type='range' id='espMaxDist' min='30' max='150' step='10' value='120' oninput='sync()'><span class='val' id='v_espMaxDist'>120m</span></div>"
@"  </div>"
@"  <div class='pane' id='p2'>"
@"    <div class='sec'>AUTO FARM ĐÀO ĐÁ (ĐI BỘ 100% — KHÔNG KICK)</div>"
@"    <div class='row' style='flex-direction:column;align-items:stretch;gap:4px;'>"
@"      <span class='lbl' id='farmInfo' style='font-size:11px;color:#93c5fd;'>Đang đọc tọa độ...</span>"
@"      <div class='btnrow'>"
@"        <button class='btn' onclick='cmd(\"saveFarmA\")'>Lưu A (Bãi đá)</button>"
@"        <button class='btn' onclick='cmd(\"saveFarmB\")'>Lưu B (Kho trả)</button>"
@"        <button class='btn' style='flex:0 0 54px;' onclick='cmd(\"refreshFarm\")'>Quét</button>"
@"      </div>"
@"      <div class='btnrow'>"
@"        <button class='btn warn' onclick='cmd(\"startFarmAB\")'>Chạy Farm A&lt;-&gt;B</button>"
@"        <button class='btn' onclick='cmd(\"walkQuest\")'>Đi tới NV/GPS</button>"
@"        <button class='btn' style='flex:0 0 64px;' onclick='cmd(\"stopFarm\")'>Dừng</button>"
@"      </div>"
@"    </div>"
@"    <div class='row'><span class='lbl'>Tự bấm Tương tác (actionLabel)</span><label class='sw'><input type='checkbox' id='farmAutoInteract' checked onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Chờ đào tại A (giây)</span><input type='range' id='farmWaitSec' min='2' max='15' step='1' value='6' oninput='sync()'><span class='val' id='v_farmWaitSec'>6s</span></div>"
@"    <div class='sec'>TỐC ĐỘ DI CHUYỂN (SPEED)</div>"
@"    <div class='row'><span class='lbl'>Bật chỉnh tốc độ di chuyển</span><label class='sw'><input type='checkbox' id='speedEnabled' onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Tốc độ di chuyển</span><input type='range' id='speedScale' min='50' max='250' step='5' value='130' oninput='sync()'><span class='val' id='v_speedScale'>1.30x</span></div>"
@"    <div class='sec'>MỞ RỘNG GÓC NHÌN (WIDE FOV)</div>"
@"    <div class='row'><span class='lbl'>Bật mở rộng góc nhìn</span><label class='sw'><input type='checkbox' id='wideFovEnabled' onchange='sync()'><span class='sl'></span></label></div>"
@"    <div class='row'><span class='lbl'>Mức mở rộng</span><input type='range' id='wideFovScale' min='100' max='160' step='5' value='125' oninput='sync()'><span class='val' id='v_wideFovScale'>1.25x</span></div>"
@"  </div>"
@"  <div class='pane' id='p3'>"
@"    <div class='btnrow'>"
@"      <button class='btn warn' onclick='cmd(\"fullDump\")'>Full Dump</button>"
@"      <button class='btn' onclick='cmd(\"refreshLog\")'>Cập nhật</button>"
@"      <button class='btn' id='copyBtn' onclick='cmd(\"copyLog\")'>Copy Log</button>"
@"      <button class='btn' onclick='cmd(\"clearLog\")'>Xóa</button>"
@"    </div>"
@"    <div class='logbox' id='logbox'>...</div>"
@"  </div>"
@"</div>"
@"<script>"
@"function setTab(i,el){document.querySelectorAll('.tab').forEach(b=>b.classList.remove('active'));el.classList.add('active');document.querySelectorAll('.pane').forEach((p,idx)=>p.classList.toggle('active',idx===i));if(i===2)cmd('refreshFarm');if(i===3)cmd('refreshLog');}"
@"function onToggleFire(){if(g('aimFireEnabled').checked){g('aimLockEnabled').checked=false;}sync();}"
@"function onToggleLock(){if(g('aimLockEnabled').checked){g('aimFireEnabled').checked=false;}sync();}"
@"function sync(){"
@"  const fov=parseInt(g('fovRadius').value,10);"
@"  const sp=parseInt(g('aimSpeed').value,10);"
@"  const md=parseInt(g('minDist').value,10)/10.0;"
@"  const emd=parseInt(g('espMaxDist').value,10);"
@"  const spd=parseInt(g('speedScale').value,10)/100.0;"
@"  const wf=parseInt(g('wideFovScale').value,10)/100.0;"
@"  const fws=parseInt(g('farmWaitSec').value,10);"
@"  g('v_fovRadius').textContent=fov+'px';"
@"  g('v_aimSpeed').textContent=sp+'%';"
@"  g('v_minDist').textContent=md.toFixed(1)+'m';"
@"  g('v_espMaxDist').textContent=emd+'m';"
@"  g('v_speedScale').textContent=spd.toFixed(2)+'x';"
@"  g('v_wideFovScale').textContent=wf.toFixed(2)+'x';"
@"  g('v_farmWaitSec').textContent=fws+'s';"
@"  const s={"
@"    aimFireEnabled:g('aimFireEnabled').checked,aimLockEnabled:g('aimLockEnabled').checked,"
@"    showQuickBtn:g('showQuickBtn').checked,aimHeightZ:parseFloat(g('aimHeight').value),"
@"    invertAimY:g('invertAimY').checked,"
@"    showFov:g('showFov').checked,fovRadius:fov,aimSpeed:sp/100.0,minTargetDist:md,"
@"    espEnabled:g('espEnabled').checked,espBox:g('espBox').checked,espLine:g('espLine').checked,"
@"    espHead:g('espHead').checked,espDist:g('espDist').checked,espMaxDist:emd,"
@"    speedEnabled:g('speedEnabled').checked,speedScale:spd,"
@"    wideFovEnabled:g('wideFovEnabled').checked,wideFovScale:wf,"
@"    farmAutoInteract:g('farmAutoInteract').checked,farmWaitSec:fws"
@"  };"
@"  if(window.webkit&&webkit.messageHandlers.canxeloBridge){webkit.messageHandlers.canxeloBridge.postMessage({type:'state',data:s});}"
@"}"
@"function cmd(name){if(window.webkit&&webkit.messageHandlers.canxeloBridge){webkit.messageHandlers.canxeloBridge.postMessage({type:'cmd',name:name});}}"
@"function g(id){return document.getElementById(id);}"
@"window.setCanxeloLockState=function(fireOn,lockOn){if(g('aimFireEnabled'))g('aimFireEnabled').checked=!!fireOn;if(g('aimLockEnabled'))g('aimLockEnabled').checked=!!lockOn;};"
@"window.setCanxeloFarmInfo=function(txt){const e=g('farmInfo');if(e)e.textContent=txt;};"
@"window.setCanxeloLog=function(txt){const b=g('logbox');b.textContent=txt||'(trống)';b.scrollTop=b.scrollHeight;};"
@"window.onCanxeloCopied=function(){const c=g('copyBtn');c.textContent='Đã Copy!';setTimeout(()=>{c.textContent='Copy Log';},1200);};"
@"sync();"
@"</script></body></html>";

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
// Continuous Monotonic Movement Speed Scaler (OS_Time / CTimer Only)
// ============================================================================
static CFTimeInterval (*orig_CACurrentMediaTime)(void) = NULL;
static int (*orig_gettimeofday)(struct timeval *, void *) = NULL;
static int (*orig_gettimeofday_96)(struct timeval *, void *) = NULL;
typedef int64_t (*SteadyClockNowFn)(void);
static SteadyClockNowFn orig_steady_9b9 = NULL;
static SteadyClockNowFn orig_steady_a6e = NULL;

static os_unfair_lock gSpeedLock     = OS_UNFAIR_LOCK_INIT;
static volatile BOOL gSpeedEnabled   = NO;
static volatile float gSpeedScale    = 1.30f;

static BOOL gCaInit       = NO;
static double gCaLastReal = 0.0;
static double gCaVirt     = 0.0;

static BOOL gTvInit       = NO;
static double gTvLastReal = 0.0;
static double gTvVirt     = 0.0;

static BOOL gScInit        = NO;
static int64_t gScLastReal = 0;
static double gScVirt      = 0.0;

static uint32_t gCaCalls      = 0;
static uint32_t gTvCalls      = 0;
static uint32_t gTv96Calls    = 0;
static uint32_t gSc9b9Calls   = 0;
static uint32_t gScA6eCalls   = 0;
static uint32_t gUseProgCalls = 0;
static uint32_t gDrawElCalls  = 0;
static uint32_t gDrawArrCalls = 0;

static int hook_gettimeofday_96(struct timeval *tv, void *tz) {
    gTv96Calls++;
    return orig_gettimeofday_96 ? orig_gettimeofday_96(tv, tz) : gettimeofday(tv, tz);
}

static int64_t hook_steady_9b9(void) {
    int64_t realNow = orig_steady_9b9 ? orig_steady_9b9() : 0;
    os_unfair_lock_lock(&gSpeedLock);
    gSc9b9Calls++;
    if (!gScInit) {
        gScLastReal = realNow;
        gScVirt = (double)realNow;
        gScInit = YES;
    } else {
        int64_t dtNs = realNow - gScLastReal;
        gScLastReal = realNow;
        if (dtNs > 0 && dtNs < 500000000LL) {
            double mult = gSpeedEnabled ? (double)gSpeedScale : 1.0;
            gScVirt += (double)dtNs * mult;
        } else if (dtNs >= 500000000LL) {
            gScVirt += (double)dtNs;
        }
    }
    int64_t out = (int64_t)llround(gScVirt);
    os_unfair_lock_unlock(&gSpeedLock);
    return out;
}

static int64_t hook_steady_a6e(void) {
    gScA6eCalls++;
    return orig_steady_a6e ? orig_steady_a6e() : 0;
}

static CFTimeInterval hook_CACurrentMediaTime(void) {
    double realNow = orig_CACurrentMediaTime ? orig_CACurrentMediaTime() : CACurrentMediaTime();
    os_unfair_lock_lock(&gSpeedLock);
    gCaCalls++;
    if (!gCaInit) {
        gCaLastReal = realNow;
        gCaVirt = realNow;
        gCaInit = YES;
    } else {
        double dt = realNow - gCaLastReal;
        gCaLastReal = realNow;
        if (dt > 0.0 && dt < 0.5) {
            double mult = gSpeedEnabled ? (double)gSpeedScale : 1.0;
            gCaVirt += dt * mult;
        } else if (dt >= 0.5) {
            gCaVirt += dt;
        }
    }
    double out = gCaVirt;
    os_unfair_lock_unlock(&gSpeedLock);
    return out;
}

static int hook_gettimeofday(struct timeval *tv, void *tz) {
    int rc = orig_gettimeofday ? orig_gettimeofday(tv, tz) : gettimeofday(tv, tz);
    if (rc != 0 || !tv) return rc;

    double realNow = (double)tv->tv_sec + (double)tv->tv_usec * 1e-6;
    os_unfair_lock_lock(&gSpeedLock);
    gTvCalls++;
    if (!gTvInit) {
        gTvLastReal = realNow;
        gTvVirt = realNow;
        gTvInit = YES;
    } else {
        double dt = realNow - gTvLastReal;
        gTvLastReal = realNow;
        if (dt > 0.0 && dt < 0.5) {
            double mult = gSpeedEnabled ? (double)gSpeedScale : 1.0;
            gTvVirt += dt * mult;
        } else if (dt >= 0.5) {
            gTvVirt += dt;
        }
    }
    double out = gTvVirt;
    os_unfair_lock_unlock(&gSpeedLock);

    time_t sec = (time_t)floor(out);
    suseconds_t usec = (suseconds_t)llround((out - (double)sec) * 1e6);
    if (usec >= 1000000) { sec += 1; usec -= 1000000; }
    if (usec < 0) { usec = 0; }
    tv->tv_sec = sec;
    tv->tv_usec = usec;
    return rc;
}

// ============================================================================
// Auto TouchDefaultV2.cfg + Adjustable.cfg Fire-Widget Hit Test & NV_MULTITOUCH Aim
// ============================================================================
typedef void (*RioTouchEventFn)(int32_t w0, int32_t w1, int32_t w2, int32_t w3,
                                int32_t w4, int32_t w5, int32_t w6, int32_t w7);
static RioTouchEventFn orig_touchEvent = NULL;

static const int32_t kNVTouchUp     = 1;
static const int32_t kNVTouchDown   = 2;
static const int32_t kNVTouchMove   = 3;
static const int32_t kNVTouchCancel = 4;

// Exact normalized (0..1) widget centers derived from RioRise's 640x448 TouchDefaultV2.cfg + Adjustable.cfg
typedef struct {
    float nx;
    float ny;
    float radiusScaleH; // Radius as fraction of screen height H
    BOOL enabled;
} RioWidgetBtn;

static RioWidgetBtn gFireAttackBtn  = { 535.05f / 640.0f, 299.0f / 448.0f, 0.097f, YES }; // WIDGET_POSITION_TARGETING_AND_ATTACK
static RioWidgetBtn gFireVcBtn      = { 477.05f / 640.0f, 341.0f / 448.0f, 0.062f, YES }; // WIDGET_POSITION_VC_SHOOT
static RioWidgetBtn gFireVcAltBtn   = { 211.95f / 640.0f, 243.0f / 448.0f, 0.062f, YES }; // WIDGET_POSITION_VC_SHOOT_ALT

static RioWidgetBtn gSprintBtn      = { 577.85f / 640.0f, 363.0f / 448.0f, 0.090f, YES }; // WIDGET_POSITION_BUTTON_SPRINT_AND_SWIM
static RioWidgetBtn gEnterCarBtn    = { 530.90f / 640.0f, 220.7f / 448.0f, 0.065f, YES }; // WIDGET_POSITION_ENTER_CAR
static RioWidgetBtn gReplayBtn      = { 566.05f / 640.0f, 239.0f / 448.0f, 0.065f, YES }; // WIDGET_POSITION_REPLAY
static RioWidgetBtn gSaveNotifBtn   = { 588.05f / 640.0f, 288.0f / 448.0f, 0.065f, YES }; // WIDGET_POSITION_SAVE_NOTIFICATION
static RioWidgetBtn gPedMoveBtn     = { 123.95f / 640.0f, 348.0f / 448.0f, 0.115f, YES }; // WIDGET_POSITION_PED_MOVE

// Live user touch slots & strict start-position Fire-widget hit test
static BOOL gRealP0Down        = NO;
static BOOL gRealP0StartedFire = NO;
static int32_t gRealP0X        = 0;
static int32_t gRealP0Y        = 0;

static BOOL gRealP1Down        = NO;
static BOOL gRealP1StartedFire = NO;
static int32_t gRealP1X        = 0;
static int32_t gRealP1Y        = 0;

static volatile BOOL gUserFireTouch       = NO;
static volatile CFTimeInterval gFireGraceUntil = 0.0; // 160ms grace bridges rapid tap-fire (Deagle/Shotgun)
static volatile float gScreenW            = 852.0f;
static volatile float gScreenH            = 393.0f;
static volatile float gScreenScale        = 3.0f;

static BOOL gAimFingerActive  = NO;
static int gAimFingerSlot     = 0;
static float gAimFingerX      = 0.0f;
static float gAimFingerY      = 0.0f;

static BOOL gHavePrevErr      = NO;
static float gPrevErrX        = 0.0f;
static float gPrevErrY        = 0.0f;

static float widget_dist_pt(RioWidgetBtn b, float ux, float uy) {
    float dx = ux - b.nx * gScreenW;
    float dy = uy - b.ny * gScreenH;
    return hypotf(dx, dy);
}

static BOOL point_is_fire_widget(int32_t px, int32_t py) {
    float sc = gScreenScale > 0.5f ? gScreenScale : 3.0f;
    float ux = (float)px / sc;
    float uy = (float)py / sc;
    float h  = gScreenH > 100.0f ? gScreenH : 393.0f;

    float dAttack = gFireAttackBtn.enabled ? widget_dist_pt(gFireAttackBtn, ux, uy) : 9999.0f;
    float dVc     = gFireVcBtn.enabled     ? widget_dist_pt(gFireVcBtn, ux, uy)     : 9999.0f;
    float dVcAlt  = gFireVcAltBtn.enabled  ? widget_dist_pt(gFireVcAltBtn, ux, uy)  : 9999.0f;

    BOOL inFire = (dAttack <= gFireAttackBtn.radiusScaleH * h) ||
                  (dVc     <= gFireVcBtn.radiusScaleH * h)     ||
                  (dVcAlt  <= gFireVcAltBtn.radiusScaleH * h);
    if (!inFire) return NO;

    float bestFire = fminf(dAttack, fminf(dVc, dVcAlt));
    // Voronoi exclusion: never treat Sprint, EnterCar, Replay, or SaveNotif as Fire
    if (gSprintBtn.enabled    && widget_dist_pt(gSprintBtn, ux, uy)    < bestFire) return NO;
    if (gEnterCarBtn.enabled  && widget_dist_pt(gEnterCarBtn, ux, uy)  < bestFire) return NO;
    if (gReplayBtn.enabled    && widget_dist_pt(gReplayBtn, ux, uy)    < bestFire) return NO;
    if (gSaveNotifBtn.enabled && widget_dist_pt(gSaveNotifBtn, ux, uy) < bestFire) return NO;
    return YES;
}

static void refresh_fire_touch_state(void) {
    BOOL active = (gRealP0Down && gRealP0StartedFire) || (gRealP1Down && gRealP1StartedFire);
    gUserFireTouch = active;
    if (active) {
        gFireGraceUntil = CACurrentMediaTime() + 0.16;
    }
}

static void release_aim_slot_raw(void) {
    if (!gAimFingerActive || !orig_touchEvent) return;
    int32_t p0x = gRealP0Down ? gRealP0X : 0;
    int32_t p0y = gRealP0Down ? gRealP0Y : 0;
    int32_t p1x = gRealP1Down ? gRealP1X : 0;
    int32_t p1y = gRealP1Down ? gRealP1Y : 0;
    if (gAimFingerSlot == 0) {
        orig_touchEvent(kNVTouchUp, 0, (int32_t)gAimFingerX, (int32_t)gAimFingerY, p1x, p1y, 0, 0);
    } else {
        orig_touchEvent(kNVTouchUp, 2, p0x, p0y, p1x, p1y, (int32_t)gAimFingerX, (int32_t)gAimFingerY);
    }
    gAimFingerActive = NO;
}

static void aim_finger_release(void) {
    gHavePrevErr = NO;
    release_aim_slot_raw();
}

static BOOL gJoyActive        = NO;
static int32_t gJoyCurX       = 0;
static int32_t gJoyCurY       = 0;

static void joy_finger_release(void) {
    if (!gJoyActive || !orig_touchEvent) return;
    int32_t p1x = gRealP1Down ? gRealP1X : 0;
    int32_t p1y = gRealP1Down ? gRealP1Y : 0;
    orig_touchEvent(kNVTouchUp, 0, gJoyCurX, gJoyCurY, p1x, p1y, 0, 0);
    gJoyActive = NO;
}

static void joy_finger_steer(float dirRight, float dirFwd) {
    if (!orig_touchEvent || gRealP0Down || gAimFingerActive) {
        joy_finger_release();
        return;
    }
    float mag = hypotf(dirRight, dirFwd);
    if (mag < 0.01f) {
        joy_finger_release();
        return;
    }
    if (mag > 1.0f) {
        dirRight /= mag;
        dirFwd   /= mag;
    }
    float sc = gScreenScale > 0.5f ? gScreenScale : 3.0f;
    float w  = gScreenW > 100.0f ? gScreenW : 852.0f;
    float h  = gScreenH > 100.0f ? gScreenH : 393.0f;
    float cx = gPedMoveBtn.nx * w * sc;
    float cy = gPedMoveBtn.ny * h * sc;
    float rad = gPedMoveBtn.radiusScaleH * h * sc;
    int32_t tx = (int32_t)lroundf(cx + dirRight * rad);
    int32_t ty = (int32_t)lroundf(cy - dirFwd * rad);
    int32_t p1x = gRealP1Down ? gRealP1X : 0;
    int32_t p1y = gRealP1Down ? gRealP1Y : 0;
    if (!gJoyActive) {
        orig_touchEvent(kNVTouchDown, 0, (int32_t)lroundf(cx), (int32_t)lroundf(cy), p1x, p1y, 0, 0);
        gJoyActive = YES;
    }
    gJoyCurX = tx;
    gJoyCurY = ty;
    orig_touchEvent(kNVTouchMove, 0, tx, ty, p1x, p1y, 0, 0);
}

static void hook_touchEvent(int32_t w0, int32_t w1, int32_t w2, int32_t w3,
                            int32_t w4, int32_t w5, int32_t w6, int32_t w7) {
    if (w1 == 0 && w0 == kNVTouchDown) {
        if (gAimFingerActive && gAimFingerSlot == 0) release_aim_slot_raw();
        if (gJoyActive) joy_finger_release();
    }

    if (w1 == 0) {
        gRealP0X = w2;
        gRealP0Y = w3;
        if (w0 == kNVTouchDown) {
            gRealP0Down = YES;
            gRealP0StartedFire = point_is_fire_widget(w2, w3);
        } else if (w0 == kNVTouchUp || w0 == kNVTouchCancel) {
            gRealP0Down = NO;
            gRealP0StartedFire = NO;
        }
    } else if (w1 == 1) {
        gRealP1X = w4;
        gRealP1Y = w5;
        if (w0 == kNVTouchDown) {
            gRealP1Down = YES;
            gRealP1StartedFire = point_is_fire_widget(w4, w5);
        } else if (w0 == kNVTouchUp || w0 == kNVTouchCancel) {
            gRealP1Down = NO;
            gRealP1StartedFire = NO;
        }
    }
    refresh_fire_touch_state();

    if (gAimFingerActive && gAimFingerSlot == 2 && w1 != 2) {
        w6 = (int32_t)gAimFingerX;
        w7 = (int32_t)gAimFingerY;
    }

    if (orig_touchEvent) {
        orig_touchEvent(w0, w1, w2, w3, w4, w5, w6, w7);
    }
}

static void aim_finger_step(float targetSX, float targetSY, float centerX, float centerY,
                            float aimSpeed, BOOL isHardLock, BOOL invertY) {
    if (!orig_touchEvent) return;

    float errX = targetSX - centerX;
    float errY = targetSY - centerY;
    float deadzone = isHardLock ? 2.5f : 3.2f;

    if (fabsf(errX) < deadzone && fabsf(errY) < deadzone) {
        gPrevErrX = errX;
        gPrevErrY = errY;
        gHavePrevErr = YES;
        return;
    }

    float dErrX = 0.0f;
    float dErrY = 0.0f;
    float effErrX = errX;
    float effErrY = errY;

    if (gHavePrevErr && fabsf(errX - gPrevErrX) < 120.0f && fabsf(errY - gPrevErrY) < 120.0f) {
        dErrX = errX - gPrevErrX;
        dErrY = errY - gPrevErrY;
        // Suppress bounce immediately if error crossed zero
        if (gPrevErrX * errX < 0.0f) { effErrX *= 0.45f; dErrX = 0.0f; }
        if (gPrevErrY * errY < 0.0f) { effErrY *= 0.45f; dErrY = 0.0f; }
    }
    gPrevErrX = errX;
    gPrevErrY = errY;
    gHavePrevErr = YES;

    float sc = gScreenScale > 0.5f ? gScreenScale : 3.0f;
    // Critically-damped loop-safe PD controller (1 step per rendered GL frame, zero EMA lag)
    float kp = isHardLock ? (0.065f + aimSpeed * 0.095f) : (0.050f + aimSpeed * 0.085f);
    float kd = kp * 0.32f;
    float maxStepPt = isHardLock ? (7.0f + aimSpeed * 11.0f) : (5.0f + aimSpeed * 9.0f);

    float pdX = effErrX * kp + dErrX * kd;
    float pdY = effErrY * kp + dErrY * kd;
    // Derivative brake must never reverse direction against the target
    if ((effErrX > 0.0f && pdX < 0.0f) || (effErrX < 0.0f && pdX > 0.0f)) pdX = 0.0f;
    if ((effErrY > 0.0f && pdY < 0.0f) || (effErrY < 0.0f && pdY > 0.0f)) pdY = 0.0f;

    if (fabsf(errX) < 14.0f) pdX *= 0.72f;
    if (fabsf(errY) < 14.0f) pdY *= 0.72f;

    float stepPtX = (fabsf(errX) < deadzone) ? 0.0f : MAX(-maxStepPt, MIN(maxStepPt, pdX));
    float stepPtY = (fabsf(errY) < deadzone) ? 0.0f : MAX(-maxStepPt, MIN(maxStepPt, pdY)) * (invertY ? -1.0f : 1.0f);
    float stepX = stepPtX * sc;
    float stepY = stepPtY * sc;
    if (fabsf(stepX) < 0.5f && fabsf(stepY) < 0.5f) return;

    int wantSlot = (gRealP0Down || gRealP1Down) ? 2 : 0;
    if (gAimFingerActive && gAimFingerSlot != wantSlot) {
        release_aim_slot_raw();
    }

    int32_t p0x = gRealP0Down ? gRealP0X : 0;
    int32_t p0y = gRealP0Down ? gRealP0Y : 0;
    int32_t p1x = gRealP1Down ? gRealP1X : 0;
    int32_t p1y = gRealP1Down ? gRealP1Y : 0;

    float anchorX = gScreenW * 0.58f * sc;
    float anchorY = gScreenH * 0.44f * sc;

    if (!gAimFingerActive) {
        gAimFingerSlot = wantSlot;
        gAimFingerX = anchorX;
        gAimFingerY = anchorY;
        if (wantSlot == 0) {
            orig_touchEvent(kNVTouchDown, 0, (int32_t)gAimFingerX, (int32_t)gAimFingerY, p1x, p1y, 0, 0);
        } else {
            orig_touchEvent(kNVTouchDown, 2, p0x, p0y, p1x, p1y, (int32_t)gAimFingerX, (int32_t)gAimFingerY);
        }
        gAimFingerActive = YES;
    }

    gAimFingerX += stepX;
    gAimFingerY += stepY;

    if (gAimFingerX < gScreenW * 0.28f * sc || gAimFingerX > gScreenW * 0.90f * sc ||
        gAimFingerY < gScreenH * 0.10f * sc || gAimFingerY > gScreenH * 0.85f * sc) {
        release_aim_slot_raw();
        gAimFingerSlot = wantSlot;
        gAimFingerX = anchorX;
        gAimFingerY = anchorY;
        if (wantSlot == 0) {
            orig_touchEvent(kNVTouchDown, 0, (int32_t)gAimFingerX, (int32_t)gAimFingerY, p1x, p1y, 0, 0);
        } else {
            orig_touchEvent(kNVTouchDown, 2, p0x, p0y, p1x, p1y, (int32_t)gAimFingerX, (int32_t)gAimFingerY);
        }
        gAimFingerActive = YES;
        gAimFingerX += stepX;
        gAimFingerY += stepY;
    }

    if (wantSlot == 0) {
        orig_touchEvent(kNVTouchMove, 0, (int32_t)gAimFingerX, (int32_t)gAimFingerY, p1x, p1y, 0, 0);
    } else {
        orig_touchEvent(kNVTouchMove, 2, p0x, p0y, p1x, p1y, (int32_t)gAimFingerX, (int32_t)gAimFingerY);
    }
}

// ============================================================================
// OpenGL ES Render-Thread Wide FOV & Full-Body Target Collector (Aim + ESP)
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
static uint64_t gPublishedFrameSeq = 0;

static volatile BOOL gCollectTargets = NO;
static volatile BOOL gWideFovEnabled = NO;
static volatile float gWideFovScale  = 1.25f;
static volatile float gAimHeightZ    = 0.68f;

static const ProgUniformInfo *inspect_and_cache_program(GLuint program) {
    if (program == 0) return NULL;
    for (int i = 0; i < gProgCacheCount; i++) {
        if (gProgCache[i].program == program) return &gProgCache[i];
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

static BOOL project_world_point(const GLfloat view[16], const GLfloat proj[16],
                                float wx, float wy, float wz,
                                BOOL allowOffscreen,
                                float *outSX, float *outSY, float *outDist) {
    float vx = view[0] * wx + view[4] * wy + view[8]  * wz + view[12];
    float vy = view[1] * wx + view[5] * wy + view[9]  * wz + view[13];
    float vz = view[2] * wx + view[6] * wy + view[10] * wz + view[14];
    float vw = view[3] * wx + view[7] * wy + view[11] * wz + view[15];

    float cx = proj[0] * vx + proj[4] * vy + proj[8]  * vz + proj[12] * vw;
    float cy = proj[1] * vx + proj[5] * vy + proj[9]  * vz + proj[13] * vw;
    float cw = proj[3] * vx + proj[7] * vy + proj[11] * vz + proj[15] * vw;
    if (cw <= (allowOffscreen ? 0.05f : 0.1f)) return NO;

    float ndcX = cx / cw;
    float ndcY = cy / cw;
    float lim = allowOffscreen ? 4.0f : 1.35f;
    if (ndcX < -lim || ndcX > lim || ndcY < -lim || ndcY > lim) return NO;

    if (outSX) *outSX = (ndcX * 0.5f + 0.5f) * gScreenW;
    if (outSY) *outSY = (0.5f - ndcY * 0.5f) * gScreenH;
    if (outDist) *outDist = sqrtf(vx * vx + vy * vy + vz * vz);
    return YES;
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

    float bx = b0[3], by = b1[3], bz = b2[3];
    GLfloat obj[16] = { 1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1 };
    BOOL hasObj = (info->locObj >= 0);
    if (hasObj) glGetUniformfv(gCurrentProgram, info->locObj, obj);

    float az = bz + gAimHeightZ;
    float hz = bz + 0.85f;
    float fz = bz - 0.95f;

    float aimWX = hasObj ? (obj[0]*bx + obj[4]*by + obj[8]*az  + obj[12]) : bx;
    float aimWY = hasObj ? (obj[1]*bx + obj[5]*by + obj[9]*az  + obj[13]) : by;
    float aimWZ = hasObj ? (obj[2]*bx + obj[6]*by + obj[10]*az + obj[14]) : az;

    for (int i = 0; i < gPendingCount; i++) {
        float dx3 = gPendingTargets[i].wx - aimWX;
        float dy3 = gPendingTargets[i].wy - aimWY;
        float dz3 = gPendingTargets[i].wz - aimWZ;
        if (dx3*dx3 + dy3*dy3 + dz3*dz3 < 0.64f) return;
    }

    float sx = 0, sy = 0, dist = 0;
    if (!project_world_point(view, proj, aimWX, aimWY, aimWZ, NO, &sx, &sy, &dist)) return;

    float headWX = hasObj ? (obj[0]*bx + obj[4]*by + obj[8]*hz  + obj[12]) : bx;
    float headWY = hasObj ? (obj[1]*bx + obj[5]*by + obj[9]*hz  + obj[13]) : by;
    float headWZ = hasObj ? (obj[2]*bx + obj[6]*by + obj[10]*hz + obj[14]) : hz;

    float footWX = hasObj ? (obj[0]*bx + obj[4]*by + obj[8]*fz  + obj[12]) : bx;
    float footWY = hasObj ? (obj[1]*bx + obj[5]*by + obj[9]*fz  + obj[13]) : by;
    float footWZ = hasObj ? (obj[2]*bx + obj[6]*by + obj[10]*fz + obj[14]) : fz;

    float hx = sx, hy = sy - 8.0f, fx = sx, fy = sy + 24.0f;
    project_world_point(view, proj, headWX, headWY, headWZ, YES, &hx, &hy, NULL);
    project_world_point(view, proj, footWX, footWY, footWZ, YES, &fx, &fy, NULL);

    if (gPendingCount < MAX_FRAME_TARGETS) {
        gPendingTargets[gPendingCount++] = (CanxeloTarget){ sx, sy, hx, hy, fx, fy, dist, aimWX, aimWY, aimWZ };
    }
}

// ============================================================================
// RioGame State, Camera Basis, All-4 GPS Readers & Dart RPC Observer (4.18.4)
// ============================================================================
static uintptr_t gRioGameBase = 0;

static volatile BOOL gNeedCamBasis   = NO;
static volatile BOOL gCamBasisValid  = NO;
static volatile float gCamRightX     = 1.0f;
static volatile float gCamRightY     = 0.0f;
static volatile float gCamFwdX       = 0.0f;
static volatile float gCamFwdY       = 1.0f;
static volatile uint64_t gGlFrameSeq = 0;
static volatile uint64_t gCamBasisSeq = 0;

typedef struct {
    int32_t type;
    int32_t _pad;
    union {
        bool as_bool;
        int32_t as_int32;
        int64_t as_int64;
        double as_double;
        const char *as_string;
    } value;
} CanxeloDartCObject;

typedef bool (*DartPostCObjectFn)(int64_t port_id, CanxeloDartCObject *message);
static DartPostCObjectFn orig_DartPostCObject = NULL;
static BOOL gDartHookInstalled = NO;
static volatile BOOL gActionLabelVisible = NO;
static volatile CFTimeInterval gMinedOreTime = 0.0;
static CFTimeInterval gLastInteractClickTime = 0.0;
static CFTimeInterval gLastRpcLogTime = 0.0;
static char gLastActionBtnType[64] = {0};

static BOOL rio_ptr_valid(const void *p) {
    uintptr_t v = (uintptr_t)p;
    return (v > 0x100000000ULL && v < 0x800000000000ULL && (v & 0x7ULL) == 0);
}

static BOOL rio_str_ptr_valid(const char *p) {
    uintptr_t v = (uintptr_t)p;
    return (v > 0x100000000ULL && v < 0x800000000000ULL);
}

static BOOL rio_vec_valid(float x, float y, float z) {
    return isfinite(x) && isfinite(y) && isfinite(z) &&
           fabsf(x) < 4000.0f && fabsf(y) < 4000.0f && fabsf(z) < 2000.0f;
}

static void *rio_get_player_ped_safe(void) {
    if (!gRioGameBase) return NULL;
    uint8_t guard = *(const uint8_t *)(gRioGameBase + kRioGame_CGameGuard_RVA);
    if (guard == 0) return NULL;
    void *playerPed = *(void *const *)(gRioGameBase + kRioGame_CGameInstance_RVA + 0x1a8);
    return rio_ptr_valid(playerPed) ? playerPed : NULL;
}

static void *rio_get_active_entity(BOOL *outInVeh) {
    if (outInVeh) *outInVeh = NO;
    void *playerPed = rio_get_player_ped_safe();
    if (!playerPed) return NULL;

    typedef BOOL (*IsInVehFn)(void *);
    typedef void *(*GetVehFn)(void *);
    IsInVehFn isInVehFn = (IsInVehFn)(gRioGameBase + kRioGame_PedIsInVehicle_RVA);
    if (isInVehFn(playerPed)) {
        GetVehFn getVehFn = (GetVehFn)(gRioGameBase + kRioGame_PedGetVehicle_RVA);
        void *veh = getVehFn(playerPed);
        if (rio_ptr_valid(veh)) {
            if (outInVeh) *outInVeh = YES;
            return veh;
        }
    }
    return playerPed;
}

static BOOL rio_read_entity_pos(void *sampEntity, float *outX, float *outY, float *outZ) {
    if (!rio_ptr_valid(sampEntity)) return NO;
    void *gtaEntity = *(void *const *)((uintptr_t)sampEntity + 0x10);
    if (!rio_ptr_valid(gtaEntity)) return NO;
    void *mat = *(void *const *)((uintptr_t)gtaEntity + 0x18);
    float x = 0.0f, y = 0.0f, z = 0.0f;
    if (rio_ptr_valid(mat)) {
        x = *(const float *)((uintptr_t)mat + 0x30);
        y = *(const float *)((uintptr_t)mat + 0x34);
        z = *(const float *)((uintptr_t)mat + 0x38);
    } else {
        x = *(const float *)((uintptr_t)gtaEntity + 0x08);
        y = *(const float *)((uintptr_t)gtaEntity + 0x0C);
        z = *(const float *)((uintptr_t)gtaEntity + 0x10);
    }
    if (!rio_vec_valid(x, y, z)) return NO;
    if (outX) *outX = x;
    if (outY) *outY = y;
    if (outZ) *outZ = z;
    return YES;
}

static BOOL rio_read_quest_gps_detailed(float *outX, float *outY, float *outZ, int *outSlot) {
    if (!gRioGameBase) return NO;
    const uintptr_t addrs[4] = {
        gRioGameBase + kRioGame_GpsDestPos_RVA,
        gRioGameBase + kRioGame_RadarGps1Pos_RVA,
        gRioGameBase + kRioGame_RadarGpsPos_RVA,
        gRioGameBase + kRioGame_RadarMarkPos_RVA
    };
    uint8_t flag1 = *(const uint8_t *)(gRioGameBase + kRioGame_RadarGps1Flag_RVA);
    uint8_t flag2 = *(const uint8_t *)(gRioGameBase + kRioGame_RadarGps2Flag_RVA);
    for (int i = 0; i < 4; i++) {
        if (i == 1 && flag1 == 0) continue;
        if (i == 2 && flag2 == 0) continue;
        const float *v = (const float *)addrs[i];
        float x = v[0], y = v[1], z = v[2];
        if (rio_vec_valid(x, y, z) && (fabsf(x) > 1.0f || fabsf(y) > 1.0f)) {
            if (outX) *outX = x;
            if (outY) *outY = y;
            if (outZ) *outZ = z;
            if (outSlot) *outSlot = i;
            return YES;
        }
    }
    return NO;
}

static BOOL rio_read_quest_gps(float *outX, float *outY, float *outZ) {
    return rio_read_quest_gps_detailed(outX, outY, outZ, NULL);
}

static bool hook_DartPostCObject(int64_t port_id, CanxeloDartCObject *msg) {
    if (msg && msg->type == 5 && rio_str_ptr_valid(msg->value.as_string)) {
        const char *s = msg->value.as_string;
        if (s[0] != '\0') {
            if (strstr(s, "actionLabel:show")) {
                gActionLabelVisible = YES;
            } else if (strstr(s, "actionLabel:hide")) {
                gActionLabelVisible = NO;
            } else if (strstr(s, "actionButton:setType")) {
                strlcpy(gLastActionBtnType, s, sizeof(gLastActionBtnType));
            }
            if (strstr(s, "khai th") || strstr(s, "mined ore") || strstr(s, "qu\xe1\xba\xb7ng")) {
                gMinedOreTime = CACurrentMediaTime();
            }
            BOOL noisy = (strstr(s, "ping:update") || strstr(s, "serverTime:update") ||
                          strstr(s, "speedometer:") || strstr(s, "questWidget:updateDistance"));
            if (!noisy) {
                CFTimeInterval now = CACurrentMediaTime();
                if ((now - gLastRpcLogTime) >= 0.15) {
                    gLastRpcLogTime = now;
                    char buf[160];
                    strlcpy(buf, s, sizeof(buf));
                    NSString *line = [NSString stringWithFormat:@"[RPC] %s", buf];
                    dispatch_async(dispatch_get_main_queue(), ^{
                        [[CanxeloHost sharedHost] appendLog:line];
                    });
                }
            }
        }
    }
    return orig_DartPostCObject ? orig_DartPostCObject(port_id, msg) : false;
}

static void rio_trigger_action_label_click(void) {
    if (!gRioGameBase) return;
    CFTimeInterval now = CACurrentMediaTime();
    if ((now - gLastInteractClickTime) < 1.2) return;
    gLastInteractClickTime = now;
    typedef void (*RunClientMethodFn)(const char *);
    RunClientMethodFn fn = (RunClientMethodFn)(gRioGameBase + kRioGame_RunClientMethod_RVA);
    fn("{\"method\":\"actionLabel:click\",\"args\":[]}");
    [[CanxeloHost sharedHost] appendLog:@"[FARM] Sent actionLabel:click"];
}

static void capture_camera_basis_if_needed(const ProgUniformInfo *info, const GLfloat proj[16]) {
    if (!gNeedCamBasis || !info || info->locView < 0) return;
    if (fabsf(proj[15]) >= 0.01f || fabsf(proj[11]) <= 0.5f ||
        fabsf(proj[0]) <= 0.05f || fabsf(proj[5]) <= 0.05f) {
        return;
    }
    if (gCamBasisValid && gCamBasisSeq == gGlFrameSeq) return;
    GLfloat view[16] = {0};
    glGetUniformfv(gCurrentProgram, info->locView, view);
    float fwdSign = (proj[11] < 0.0f) ? -1.0f : 1.0f;
    float rx = view[0], ry = view[4];
    float rLen = hypotf(rx, ry);
    float fx = view[2] * fwdSign, fy = view[6] * fwdSign;
    float fLen = hypotf(fx, fy);
    if (rLen > 0.05f && fLen > 0.05f) {
        gCamRightX = rx / rLen;
        gCamRightY = ry / rLen;
        gCamFwdX   = fx / fLen;
        gCamFwdY   = fy / fLen;
        gCamBasisValid = YES;
        gCamBasisSeq   = gGlFrameSeq;
    }
}

static void on_gl_frame_present(void) {
    gGlFrameSeq++;
    if (!gCollectTargets) return;
    os_unfair_lock_lock(&gTargetLock);
    gPublishedCount = gPendingCount;
    gPublishedFrameSeq++;
    if (gPendingCount > 0) {
        memcpy(gPublishedTargets, gPendingTargets, sizeof(CanxeloTarget) * (size_t)gPendingCount);
    }
    os_unfair_lock_unlock(&gTargetLock);
    gPendingCount = 0;
}

static void hook_glUseProgram(GLuint program) {
    gUseProgCalls++;
    gCurrentProgram = program;
    if (orig_glUseProgram) orig_glUseProgram(program);
}

static void hook_glDrawElements(GLenum mode, GLsizei count, GLenum type, const void *indices) {
    gDrawElCalls++;
    BOOL needHook = (gCurrentProgram != 0 && (gWideFovEnabled || gNeedCamBasis || (gCollectTargets && count >= 12)));
    const ProgUniformInfo *info = needHook ? inspect_and_cache_program(gCurrentProgram) : NULL;
    GLfloat savedProj[16] = {0}, activeProj[16] = {0};
    BOOL modifiedProj = NO;

    if (info && info->locProj >= 0 && (gWideFovEnabled || gNeedCamBasis || (gCollectTargets && info->locBones0 >= 0))) {
        modifiedProj = begin_draw_wide_fov(info, savedProj, activeProj);
        capture_camera_basis_if_needed(info, activeProj);
    }
    if (orig_glDrawElements) orig_glDrawElements(mode, count, type, indices);
    if (modifiedProj) glUniformMatrix4fv(info->locProj, 1, GL_FALSE, savedProj);
    if (gCollectTargets && count >= 12 && info && info->locBones0 >= 0) {
        collect_skinned_target(info, activeProj);
    }
}

static void hook_glDrawArrays(GLenum mode, GLint first, GLsizei count) {
    gDrawArrCalls++;
    BOOL needHook = (gCurrentProgram != 0 && (gWideFovEnabled || gNeedCamBasis || (gCollectTargets && count >= 12)));
    const ProgUniformInfo *info = needHook ? inspect_and_cache_program(gCurrentProgram) : NULL;
    GLfloat savedProj[16] = {0}, activeProj[16] = {0};
    BOOL modifiedProj = NO;

    if (info && info->locProj >= 0 && (gWideFovEnabled || gNeedCamBasis || (gCollectTargets && info->locBones0 >= 0))) {
        modifiedProj = begin_draw_wide_fov(info, savedProj, activeProj);
        capture_camera_basis_if_needed(info, activeProj);
    }
    if (orig_glDrawArrays) orig_glDrawArrays(mode, first, count);
    if (modifiedProj) glUniformMatrix4fv(info->locProj, 1, GL_FALSE, savedProj);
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
// Pro Outlined ESP, Draggable Fire-Button Calibrator, Red Hitmarker & Speed Host
// ============================================================================
@interface CanxeloHost ()
@property (nonatomic, strong) UIButton *toggleButton;
@property (nonatomic, strong) UIButton *quickLockButton;
@property (nonatomic, strong) UIView *panelContainer;
@property (nonatomic, strong) WKWebView *webView;
// High-contrast ESP layers
@property (nonatomic, strong) CAShapeLayer *espShadowLayer;
@property (nonatomic, strong) CAShapeLayer *espLineLayer;
@property (nonatomic, strong) CAShapeLayer *espFarBoxLayer;
@property (nonatomic, strong) CAShapeLayer *espNearBoxLayer;
@property (nonatomic, strong) CAShapeLayer *espHeadLayer;
@property (nonatomic, strong) CAShapeLayer *lockedLayer;
// FPS Crosshair, FOV & Hitmarker
@property (nonatomic, strong) CAShapeLayer *fovLayer;
@property (nonatomic, strong) CAShapeLayer *crosshairShadowLayer;
@property (nonatomic, strong) CAShapeLayer *crosshairLayer;
@property (nonatomic, strong) CAShapeLayer *hitmarkerLayer;
@property (nonatomic, strong) CATextLayer *enemyCountLabel;
@property (nonatomic, strong) NSArray<CATextLayer *> *espDistLabels;
@property (nonatomic, strong) CADisplayLink *displayLink;
@property (nonatomic, strong) id launchObserver;
@property (nonatomic, strong) id terminateObserver;
@property (nonatomic, strong) NSMutableArray<NSString *> *logLines;
@property (nonatomic, assign) BOOL installed;
@property (nonatomic, assign) BOOL hooksInstalled;
@property (nonatomic, assign) BOOL glHooksActive;
@property (nonatomic, assign) BOOL didDumpFiles;
@property (nonatomic, assign) CanxeloState state;
@property (nonatomic, assign) BOOL hasPinnedTarget;
@property (nonatomic, assign) CanxeloTarget pinnedTarget;
@property (nonatomic, assign) NSInteger missedPinFrames;
@property (nonatomic, assign) uint64_t lastAimFrameSeq;
@property (nonatomic, assign) BOOL selfWorldValid;
@property (nonatomic, assign) float selfWX;
@property (nonatomic, assign) float selfWY;
@property (nonatomic, assign) float selfWZ;
@property (nonatomic, assign) NSInteger selfMissedFrames;
@property (nonatomic, assign) CFTimeInterval hitFlashUntil;
@property (nonatomic, assign) int farmMode; // 0=Off, 1=WalkGps, 2=LoopAB
@property (nonatomic, assign) int farmStage; // 0=WalkA, 1=MineA, 2=WalkB, 3=DeliverB
@property (nonatomic, assign) int farmCycles;
@property (nonatomic, assign) float farmDstX;
@property (nonatomic, assign) float farmDstY;
@property (nonatomic, assign) float farmDstZ;
@property (nonatomic, assign) CFTimeInterval farmStageEnterTime;
@property (nonatomic, assign) CFTimeInterval farmMinedBaseline;
@property (nonatomic, assign) BOOL farmClickedAtStage;
@property (nonatomic, assign) CFTimeInterval farmStuckCheckTime;
@property (nonatomic, assign) float farmStuckRefX;
@property (nonatomic, assign) float farmStuckRefY;
@property (nonatomic, assign) CFTimeInterval farmStrafeUntil;
@property (nonatomic, assign) int farmStrafeDir;
@property (nonatomic, assign) CFTimeInterval farmLastUiPush;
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
        _state.aimFireEnabled = NO;
        _state.aimLockEnabled = NO;
        _state.showQuickBtn   = YES;
        _state.invertAimY     = NO;
        _state.aimHeightZ     = 0.68f;
        _state.fovRadius      = 140.0f;
        _state.aimSpeed       = 0.55f;
        _state.minTargetDist  = 1.5f;
        _state.showFov        = YES;
        _state.espEnabled     = YES;
        _state.espBox         = YES;
        _state.espLine        = NO;
        _state.espHead        = YES;
        _state.espDist        = YES;
        _state.espMaxDist     = 120.0f;
        _state.wideFovEnabled = NO;
        _state.wideFovScale   = 1.25f;
        _state.speedEnabled     = NO;
        _state.speedScale       = 1.30f;
        _state.farmAutoInteract = YES;
        _state.farmWaitSec      = 6.0f;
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

- (void)scanRioGameWritableSegments {
    const struct mach_header_64 *mh = NULL;
    intptr_t slide = 0;
    if (![self findRioGameHeader:&mh slide:&slide] || !mh) return;

    void *realUseProg = dlsym(RTLD_DEFAULT, "glUseProgram");
    void *realDrawEl  = dlsym(RTLD_DEFAULT, "glDrawElements");
    void *realDrawArr = dlsym(RTLD_DEFAULT, "glDrawArrays");
    void *realCaTime  = dlsym(RTLD_DEFAULT, "CACurrentMediaTime");
    if (!orig_glUseProgram && realUseProg) orig_glUseProgram = (void (*)(GLuint))realUseProg;
    if (!orig_glDrawElements && realDrawEl) orig_glDrawElements = (void (*)(GLenum, GLsizei, GLenum, const void *))realDrawEl;
    if (!orig_glDrawArrays && realDrawArr) orig_glDrawArrays = (void (*)(GLenum, GLint, GLsizei))realDrawArr;
    if (!orig_CACurrentMediaTime && realCaTime) orig_CACurrentMediaTime = (CFTimeInterval (*)(void))realCaTime;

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
                            } else if (val == realCaTime) {
                                *slot = (void *)hook_CACurrentMediaTime;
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
            [self appendLog:@"[AIM] Bound RioRise._touchEvent (Exact Fire Circle + Slot 2)"];
        }
    }

    const struct mach_header_64 *mh = NULL;
    if (![self findRioGameHeader:&mh slide:NULL] || !mh) return;
    uintptr_t base = (uintptr_t)mh;
    gRioGameBase = base;

    int swapped = 0, timeSwapped = 0;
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
    int bCa = 0, bTv = 0, bTv96 = 0, bSc9b9 = 0, bScA6e = 0;
    for (size_t i = 0; i < sizeof(kRioMediaTimeSlots) / sizeof(kRioMediaTimeSlots[0]); i++) {
        if (install_slot_swap(base, kRioMediaTimeSlots[i], "CACurrentMediaTime",
                              (void *)hook_CACurrentMediaTime, (void **)&orig_CACurrentMediaTime)) { timeSwapped++; bCa++; }
    }
    for (size_t i = 0; i < sizeof(kRioGetTimeOfDaySlots) / sizeof(kRioGetTimeOfDaySlots[0]); i++) {
        if (install_slot_swap(base, kRioGetTimeOfDaySlots[i], "gettimeofday",
                              (void *)hook_gettimeofday, (void **)&orig_gettimeofday)) { timeSwapped++; bTv++; }
    }
    if (install_slot_swap(base, kRioGetTimeOfDay96Slot, "gettimeofday",
                          (void *)hook_gettimeofday_96, (void **)&orig_gettimeofday_96)) { timeSwapped++; bTv96++; }
    if (install_slot_swap(base, kRioSteadyClock9b9Slot, "_ZNSt3__16chrono12steady_clock3nowEv",
                          (void *)hook_steady_9b9, (void **)&orig_steady_9b9)) { timeSwapped++; bSc9b9++; }
    if (install_slot_swap(base, kRioSteadyClockA6eSlot, "_ZNSt3__16chrono12steady_clock3nowEv",
                          (void *)hook_steady_a6e, (void **)&orig_steady_a6e)) { timeSwapped++; bScA6e++; }

    self.glHooksActive = (swapped > 0);
    [self appendLog:[NSString stringWithFormat:@"[BIND] GL=%d TIME=%d (ca=%d tv=%d tv96=%d sc9b9=%d scA6e=%d) @ 0x%lx",
                     swapped, timeSwapped, bCa, bTv, bTv96, bSc9b9, bScA6e, (unsigned long)base]];
    [self scanRioGameWritableSegments];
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

    // 2. Bind RioGame GL/Time slots + RioRise _touchEvent + scan writable tables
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

    [self appendLog:@"[canxelo] Ready (v19 Zero-Kick Auto-Walk Farm + Dart RPC Observer + PD Aim)"];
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

static void add_corner_box(CGMutablePathRef path, CGFloat x, CGFloat y, CGFloat w, CGFloat h) {
    CGFloat cw = MIN(w * 0.30, 12.0);
    CGFloat ch = MIN(h * 0.25, 14.0);
    CGPathMoveToPoint(path, NULL, x, y + ch);
    CGPathAddLineToPoint(path, NULL, x, y);
    CGPathAddLineToPoint(path, NULL, x + cw, y);

    CGPathMoveToPoint(path, NULL, x + w - cw, y);
    CGPathAddLineToPoint(path, NULL, x + w, y);
    CGPathAddLineToPoint(path, NULL, x + w, y + ch);

    CGPathMoveToPoint(path, NULL, x, y + h - ch);
    CGPathAddLineToPoint(path, NULL, x, y + h);
    CGPathAddLineToPoint(path, NULL, x + cw, y + h);

    CGPathMoveToPoint(path, NULL, x + w - cw, y + h);
    CGPathAddLineToPoint(path, NULL, x + w, y + h);
    CGPathAddLineToPoint(path, NULL, x + w, y + h - ch);
}

static void add_fps_crosshair(CGMutablePathRef path, CGFloat cx, CGFloat cy, CGFloat gap, CGFloat len) {
    CGPathMoveToPoint(path, NULL, cx - gap - len, cy);
    CGPathAddLineToPoint(path, NULL, cx - gap, cy);
    CGPathMoveToPoint(path, NULL, cx + gap, cy);
    CGPathAddLineToPoint(path, NULL, cx + gap + len, cy);
    CGPathMoveToPoint(path, NULL, cx, cy - gap - len);
    CGPathAddLineToPoint(path, NULL, cx, cy - gap);
    CGPathMoveToPoint(path, NULL, cx, cy + gap);
    CGPathAddLineToPoint(path, NULL, cx, cy + gap + len);
    CGPathAddEllipseInRect(path, NULL, CGRectMake(cx - 1.5, cy - 1.5, 3.0, 3.0));
}

static void add_hitmarker_x(CGMutablePathRef path, CGFloat cx, CGFloat cy, CGFloat inner, CGFloat outer) {
    CGPathMoveToPoint(path, NULL, cx - outer, cy - outer);
    CGPathAddLineToPoint(path, NULL, cx - inner, cy - inner);
    CGPathMoveToPoint(path, NULL, cx + outer, cy - outer);
    CGPathAddLineToPoint(path, NULL, cx + inner, cy - inner);
    CGPathMoveToPoint(path, NULL, cx - outer, cy + outer);
    CGPathAddLineToPoint(path, NULL, cx - inner, cy + inner);
    CGPathMoveToPoint(path, NULL, cx + outer, cy + outer);
    CGPathAddLineToPoint(path, NULL, cx + inner, cy + inner);
}

- (void)onDisplayTick:(CADisplayLink *)link {
    UIWindow *win = [self activeKeyWindow];
    if (!win) return;

    CGFloat w = win.bounds.size.width;
    CGFloat h = win.bounds.size.height;
    CGFloat sc = win.screen.scale > 0.0 ? win.screen.scale : [UIScreen mainScreen].scale;
    gScreenW        = (float)w;
    gScreenH        = (float)h;
    gScreenScale    = (float)sc;
    gWideFovEnabled = self.state.wideFovEnabled;
    gWideFovScale   = self.state.wideFovScale;
    gAimHeightZ     = self.state.aimHeightZ;
    gSpeedEnabled   = self.state.speedEnabled;
    gSpeedScale     = self.state.speedScale;

    [self installDartObserverIfNeeded];
    [self farmTick];

    BOOL fireOn  = self.state.aimFireEnabled;
    BOOL lockOn  = self.state.aimLockEnabled;
    BOOL wantAim = (fireOn || lockOn);
    BOOL wantEsp = self.state.espEnabled;
    gCollectTargets = (wantAim || wantEsp);

    CGFloat cx = w * kGtaCrosshairMultX;
    CGFloat cy = h * kGtaCrosshairMultY;

    if (!gCollectTargets) {
        self.hasPinnedTarget = NO;
        self.missedPinFrames = 0;
        self.selfWorldValid = NO;
        self.selfMissedFrames = 0;
        aim_finger_release();
        [self updateQuickLockStyle:NO];
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        self.espShadowLayer.hidden = YES;
        self.espLineLayer.hidden = YES;
        self.espFarBoxLayer.hidden = YES;
        self.espNearBoxLayer.hidden = YES;
        self.espHeadLayer.hidden = YES;
        self.lockedLayer.hidden = YES;
        self.fovLayer.hidden = YES;
        self.crosshairShadowLayer.hidden = YES;
        self.crosshairLayer.hidden = YES;
        self.hitmarkerLayer.hidden = YES;
        self.enemyCountLabel.hidden = YES;
        for (CATextLayer *lbl in self.espDistLabels) lbl.hidden = YES;
        [CATransaction commit];
        return;
    }

    CanxeloTarget localTargets[MAX_FRAME_TARGETS];
    int count = 0;
    uint64_t frameSeq = 0;
    os_unfair_lock_lock(&gTargetLock);
    count = gPublishedCount;
    frameSeq = gPublishedFrameSeq;
    if (count > 0) {
        memcpy(localTargets, gPublishedTargets, sizeof(CanxeloTarget) * (size_t)count);
    }
    os_unfair_lock_unlock(&gTargetLock);
    BOOL isNewGlFrame = (frameSeq != self.lastAimFrameSeq);

    // 1. ALWAYS-ON Multi-Layer Local-Player Self Exclusion (3D world-locked across normal walk & over-the-shoulder ADS)
    BOOL isSelfTarget[MAX_FRAME_TARGETS];
    memset(isSelfTarget, 0, sizeof(isSelfTarget));
    int selfIdx = -1;

    if (count > 0) {
        CGFloat midX = w * 0.5;
        // Layer A: Continuous 3D world-position tracker (stays locked onto local player even when ADS shifts character left & zooms in)
        if (self.selfWorldValid) {
            float bestScore = 1e9f;
            for (int i = 0; i < count; i++) {
                CanxeloTarget t = localTargets[i];
                if (t.dist > 6.5f) continue;
                float dxy = hypotf(t.wx - self.selfWX, t.wy - self.selfWY);
                float dz  = fabsf(t.wz - self.selfWZ);
                if (dxy < 1.50f && dz < 1.60f && t.sx <= w * 0.62f) {
                    float score = dxy + (i == 0 ? -0.35f : 0.0f) + (t.dist * 0.05f);
                    if (score < bestScore) {
                        bestScore = score;
                        selfIdx = i;
                    }
                }
            }
        }

        // Layer B1: Normal 3rd-person acquisition (local ped centered at sx ~ 0.50*W, dist 1.5..5.6m, footY > 0.65*H)
        if (selfIdx < 0) {
            CGFloat bestScore = 1e9;
            for (int i = 0; i < count; i++) {
                CanxeloTarget t = localTargets[i];
                CGFloat dxCenter = fabs(t.sx - midX);
                if (t.dist < 5.6f && dxCenter < w * 0.11 && t.sy > h * 0.20 && t.footY > h * 0.65) {
                    CGFloat score = dxCenter + t.dist * 5.0 - (i == 0 ? 22.0 : 0.0);
                    if (score < bestScore) {
                        bestScore = score;
                        selfIdx = i;
                    }
                }
            }
        }

        // Layer B2: Over-the-shoulder ADS acquisition fallback (local ped shifted left of crosshair, zoomed dist < 3.8m)
        if (selfIdx < 0) {
            CGFloat bestScore = 1e9;
            for (int i = 0; i < count; i++) {
                CanxeloTarget t = localTargets[i];
                if (t.dist < 3.8f && t.sx >= w * 0.10 && t.sx <= w * 0.54 && t.sy > h * 0.15 && t.footY > h * 0.72) {
                    CGFloat score = t.dist * 20.0 - (i == 0 ? 25.0 : 0.0);
                    if (score < bestScore) {
                        bestScore = score;
                        selfIdx = i;
                    }
                }
            }
        }

        if (selfIdx >= 0) {
            self.selfWorldValid = YES;
            self.selfWX = localTargets[selfIdx].wx;
            self.selfWY = localTargets[selfIdx].wy;
            self.selfWZ = localTargets[selfIdx].wz;
            self.selfMissedFrames = 0;
            isSelfTarget[selfIdx] = YES;
        } else if (self.selfWorldValid) {
            self.selfMissedFrames++;
            if (self.selfMissedFrames > 25) {
                self.selfWorldValid = NO;
                self.selfMissedFrames = 0;
            }
        }

        // Layer C: Exclude any extra skinned meshes/accessories attached to local player within 0.85m horizontally
        if (self.selfWorldValid) {
            for (int i = 0; i < count; i++) {
                if (isSelfTarget[i]) continue;
                CanxeloTarget t = localTargets[i];
                float dxy = hypotf(t.wx - self.selfWX, t.wy - self.selfWY);
                float dz  = fabsf(t.wz - self.selfWZ);
                if (dxy < 0.85f && dz < 1.60f) {
                    isSelfTarget[i] = YES;
                }
            }
        }
    }

    // 2. Cleanly Separated Aim Selection (Auto TouchDefaultV2 Fire-Widget + 160ms Tap Grace vs Aim Lock 3D Pin)
    CFTimeInterval now = CACurrentMediaTime();
    BOOL fireActiveNow = (gUserFireTouch || (now < gFireGraceUntil));
    int activeIdx = -1;
    BOOL hasTarget = NO;
    CanxeloTarget activeTarget = {0};

    if (fireOn) {
        if (!fireActiveNow) {
            self.hasPinnedTarget = NO;
            self.missedPinFrames = 0;
        }

        // Sticky 3D target lock while actively shooting (zero target hopping in crowds!)
        if (fireActiveNow && self.hasPinnedTarget) {
            float bestMatch3D = 2.2f;
            CGFloat stickyFov = self.state.fovRadius * 1.65;
            for (int i = 0; i < count; i++) {
                if (isSelfTarget[i]) continue;
                CanxeloTarget t = localTargets[i];
                if (t.dist < self.state.minTargetDist || t.dist > 150.0f) continue;
                if (t.sx < -40.0f || t.sx > w + 40.0f || t.sy < -40.0f || t.sy > h + 40.0f) continue;
                float dx3 = t.wx - self.pinnedTarget.wx;
                float dy3 = t.wy - self.pinnedTarget.wy;
                float dz3 = t.wz - self.pinnedTarget.wz;
                float d3 = sqrtf(dx3*dx3 + dy3*dy3 + dz3*dz3);
                if (d3 < bestMatch3D && hypot(t.sx - cx, t.sy - cy) <= stickyFov) {
                    bestMatch3D = d3;
                    activeTarget = t;
                    activeIdx = i;
                    hasTarget = YES;
                }
            }
            if (hasTarget) {
                self.missedPinFrames = 0;
                self.pinnedTarget = activeTarget;
            } else if (self.missedPinFrames < 8) {
                self.missedPinFrames++;
                hasTarget = YES;
                activeTarget = self.pinnedTarget;
            } else {
                self.hasPinnedTarget = NO;
                self.missedPinFrames = 0;
                gHavePrevErr = NO;
            }
        }

        if (!hasTarget) {
            CGFloat bestFov = self.state.fovRadius;
            for (int i = 0; i < count; i++) {
                if (isSelfTarget[i]) continue;
                CanxeloTarget t = localTargets[i];
                if (t.dist < self.state.minTargetDist || t.dist > 150.0f) continue;
                if (t.sx < 0.0f || t.sx > w || t.sy < 0.0f || t.sy > h) continue;
                CGFloat d = hypot(t.sx - cx, t.sy - cy);
                if (d <= bestFov) {
                    bestFov = d;
                    activeTarget = t;
                    activeIdx = i;
                    hasTarget = YES;
                }
            }
            if (hasTarget && fireActiveNow) {
                self.pinnedTarget = activeTarget;
                self.hasPinnedTarget = YES;
                self.missedPinFrames = 0;
                gHavePrevErr = NO;
            }
        }

        if (hasTarget && fireActiveNow) {
            if (activeIdx >= 0 && isNewGlFrame) {
                self.lastAimFrameSeq = frameSeq;
                aim_finger_step(activeTarget.sx, activeTarget.sy, (float)cx, (float)cy,
                                self.state.aimSpeed, NO, self.state.invertAimY);
            }
        } else {
            aim_finger_release();
        }
    } else if (lockOn) {
        if (self.hasPinnedTarget) {
            float bestMatch3D = 2.6f;
            for (int i = 0; i < count; i++) {
                if (isSelfTarget[i]) continue;
                CanxeloTarget t = localTargets[i];
                if (t.dist < self.state.minTargetDist || t.dist > 150.0f) continue;
                float dx3 = t.wx - self.pinnedTarget.wx;
                float dy3 = t.wy - self.pinnedTarget.wy;
                float dz3 = t.wz - self.pinnedTarget.wz;
                float d3 = sqrtf(dx3*dx3 + dy3*dy3 + dz3*dz3);
                if (d3 < bestMatch3D && t.sx > -80.0f && t.sx < w + 80.0f && t.sy > -80.0f && t.sy < h + 80.0f) {
                    bestMatch3D = d3;
                    activeTarget = t;
                    activeIdx = i;
                    hasTarget = YES;
                }
            }
            if (hasTarget) {
                self.missedPinFrames = 0;
            } else if (self.missedPinFrames < 14) {
                self.missedPinFrames++;
                hasTarget = YES;
                activeTarget = self.pinnedTarget;
            } else {
                self.hasPinnedTarget = NO;
                self.missedPinFrames = 0;
                gHavePrevErr = NO;
            }
        }

        if (!hasTarget) {
            CGFloat bestDist = hypot(w, h);
            for (int i = 0; i < count; i++) {
                if (isSelfTarget[i]) continue;
                CanxeloTarget t = localTargets[i];
                if (t.dist < self.state.minTargetDist || t.dist > 150.0f) continue;
                if (t.sx < 0.0f || t.sx > w || t.sy < 0.0f || t.sy > h) continue;
                CGFloat d = hypot(t.sx - cx, t.sy - cy);
                if (d < bestDist) {
                    bestDist = d;
                    activeTarget = t;
                    activeIdx = i;
                    hasTarget = YES;
                }
            }
            self.missedPinFrames = 0;
            gHavePrevErr = NO;
        }

        self.hasPinnedTarget = hasTarget;
        if (hasTarget) {
            self.pinnedTarget = activeTarget;
            if (activeIdx >= 0 && isNewGlFrame) {
                self.lastAimFrameSeq = frameSeq;
                aim_finger_step(activeTarget.sx, activeTarget.sy, (float)cx, (float)cy,
                                self.state.aimSpeed, YES, self.state.invertAimY);
            }
        } else {
            aim_finger_release();
        }
    } else {
        self.hasPinnedTarget = NO;
        self.missedPinFrames = 0;
        aim_finger_release();
    }

    [self updateQuickLockStyle:(lockOn && hasTarget)];

    // 3. Render Outlined Pro ESP + Crosshair + Red Hitmarker
    BOOL crosshairOnEnemy = NO;

    CGMutablePathRef shadowPath  = CGPathCreateMutable();
    CGMutablePathRef espLines    = CGPathCreateMutable();
    CGMutablePathRef farBoxes    = CGPathCreateMutable();
    CGMutablePathRef nearBoxes   = CGPathCreateMutable();
    CGMutablePathRef espHeads    = CGPathCreateMutable();
    CGMutablePathRef lockedPath  = CGPathCreateMutable();

    int visibleEnemies = 0;
    int labelUsed = 0;

    [CATransaction begin];
    [CATransaction setDisableActions:YES];

    for (int i = 0; i < count; i++) {
        if (isSelfTarget[i]) continue;
        CanxeloTarget t = localTargets[i];
        if (t.dist < self.state.minTargetDist || t.dist > self.state.espMaxDist) continue;
        if (t.sx < -40.0f || t.sx > w + 40.0f || t.sy < -40.0f || t.sy > h + 40.0f) continue;

        CGFloat topY = MIN(t.headY, t.footY);
        CGFloat botY = MAX(t.headY, t.footY);
        CGFloat boxH = MAX(16.0, MIN(380.0, botY - topY));
        CGFloat boxW = MAX(10.0, boxH * 0.48);
        CGFloat midX = (t.headX + t.footX) * 0.5;
        CGFloat boxX = midX - boxW * 0.5;

        if (cx >= boxX - 8.0 && cx <= boxX + boxW + 8.0 && cy >= topY - 8.0 && cy <= botY + 8.0) {
            crosshairOnEnemy = YES;
        }

        if (!wantEsp) continue;
        visibleEnemies++;

        BOOL isActive = (wantAim && hasTarget && i == activeIdx);
        BOOL isNear = (t.dist < 28.0f);

        if (self.state.espBox) {
            add_corner_box(shadowPath, boxX, topY, boxW, boxH);
            add_corner_box(isActive ? lockedPath : (isNear ? nearBoxes : farBoxes), boxX, topY, boxW, boxH);
        }
        if (self.state.espLine) {
            CGMutablePathRef lp = isActive ? lockedPath : espLines;
            CGPathMoveToPoint(lp, NULL, w * 0.5, h);
            CGPathAddLineToPoint(lp, NULL, midX, topY + boxH);
        }
        if (self.state.espHead) {
            CGFloat hr = isActive ? 5.5 : MAX(2.5, MIN(5.0, boxH * 0.08));
            CGPathAddEllipseInRect(shadowPath, NULL, CGRectMake(t.sx - hr, t.sy - hr, hr * 2.0, hr * 2.0));
            CGPathAddEllipseInRect(isActive ? lockedPath : espHeads, NULL, CGRectMake(t.sx - hr, t.sy - hr, hr * 2.0, hr * 2.0));
        }
        if (self.state.espDist && labelUsed < MAX_ESP_LABELS) {
            CATextLayer *lbl = self.espDistLabels[labelUsed++];
            lbl.string = [NSString stringWithFormat:@"%.0fm", t.dist];
            lbl.foregroundColor = isActive
                ? [UIColor colorWithRed:0.20 green:1.00 blue:0.50 alpha:1.0].CGColor
                : (isNear
                    ? [UIColor colorWithRed:1.00 green:0.42 blue:0.35 alpha:1.0].CGColor
                    : [UIColor colorWithRed:0.92 green:0.97 blue:1.00 alpha:0.95].CGColor);
            lbl.frame = CGRectMake(midX - 24.0, topY + boxH + 2.0, 48.0, 14.0);
            lbl.hidden = NO;
        }
    }

    if (fireActiveNow && crosshairOnEnemy) {
        self.hitFlashUntil = now + 0.16;
    }
    BOOL isHitRed = (now < self.hitFlashUntil);

    if (wantAim && hasTarget && activeIdx < 0 && self.state.showFov) {
        CGPathAddEllipseInRect(lockedPath, NULL, CGRectMake(activeTarget.sx - 6.0, activeTarget.sy - 6.0, 12.0, 12.0));
    }

    for (int j = labelUsed; j < MAX_ESP_LABELS; j++) {
        self.espDistLabels[j].hidden = YES;
    }

    self.espShadowLayer.path = shadowPath;
    self.espShadowLayer.hidden = (!wantEsp || (!self.state.espBox && !self.state.espHead));
    self.espLineLayer.path = espLines;
    self.espLineLayer.hidden = (!wantEsp || !self.state.espLine);
    self.espFarBoxLayer.path = farBoxes;
    self.espFarBoxLayer.hidden = (!wantEsp || !self.state.espBox);
    self.espNearBoxLayer.path = nearBoxes;
    self.espNearBoxLayer.hidden = (!wantEsp || !self.state.espBox);
    self.espHeadLayer.path = espHeads;
    self.espHeadLayer.hidden = (!wantEsp || !self.state.espHead);
    self.lockedLayer.path = lockedPath;
    self.lockedLayer.hidden = !(wantAim && hasTarget);

    if (wantEsp && self.state.espDist && visibleEnemies > 0) {
        self.enemyCountLabel.string = [NSString stringWithFormat:@"ĐỊCH: %d", visibleEnemies];
        self.enemyCountLabel.frame = CGRectMake((w - 76.0) * 0.5, MAX(14.0, win.safeAreaInsets.top + 6.0), 76.0, 18.0);
        self.enemyCountLabel.hidden = NO;
    } else {
        self.enemyCountLabel.hidden = YES;
    }

    if (wantAim && self.state.showFov) {
        if (fireOn) {
            CGFloat r = self.state.fovRadius;
            UIBezierPath *fovPath = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(cx - r, cy - r, r * 2.0, r * 2.0)];
            self.fovLayer.path = fovPath.CGPath;
            self.fovLayer.strokeColor = isHitRed
                ? [UIColor colorWithRed:1.00 green:0.15 blue:0.20 alpha:0.90].CGColor
                : ((hasTarget && fireActiveNow)
                    ? [UIColor colorWithRed:0.18 green:1.00 blue:0.48 alpha:0.80].CGColor
                    : [UIColor colorWithRed:0.22 green:0.80 blue:1.00 alpha:0.48].CGColor);
            self.fovLayer.hidden = NO;
        } else {
            self.fovLayer.hidden = YES;
        }

        CGMutablePathRef chPath = CGPathCreateMutable();
        add_fps_crosshair(chPath, cx, cy, isHitRed ? 5.0 : 4.0, isHitRed ? 9.5 : 7.5);
        self.crosshairShadowLayer.path = chPath;
        self.crosshairShadowLayer.hidden = NO;
        self.crosshairLayer.path = chPath;
        self.crosshairLayer.strokeColor = isHitRed
            ? [UIColor colorWithRed:1.00 green:0.12 blue:0.18 alpha:1.0].CGColor
            : (hasTarget
                ? [UIColor colorWithRed:0.20 green:1.00 blue:0.52 alpha:1.0].CGColor
                : [UIColor colorWithRed:1.00 green:1.00 blue:1.00 alpha:0.95].CGColor);
        self.crosshairLayer.hidden = NO;
        CGPathRelease(chPath);

        if (isHitRed) {
            CGMutablePathRef hmPath = CGPathCreateMutable();
            add_hitmarker_x(hmPath, cx, cy, 6.0, 14.0);
            self.hitmarkerLayer.path = hmPath;
            self.hitmarkerLayer.hidden = NO;
            CGPathRelease(hmPath);
        } else {
            self.hitmarkerLayer.hidden = YES;
        }
    } else {
        self.fovLayer.hidden = YES;
        self.crosshairShadowLayer.hidden = YES;
        self.crosshairLayer.hidden = YES;
        self.hitmarkerLayer.hidden = YES;
    }

    [CATransaction commit];

    CGPathRelease(shadowPath);
    CGPathRelease(espLines);
    CGPathRelease(farBoxes);
    CGPathRelease(nearBoxes);
    CGPathRelease(espHeads);
    CGPathRelease(lockedPath);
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
    CGFloat sc = hostWindow.screen.scale > 0.0 ? hostWindow.screen.scale : [UIScreen mainScreen].scale;
    gScreenW = (float)bounds.size.width;
    gScreenH = (float)bounds.size.height;
    gScreenScale = (float)sc;

    // 1. Outlined ESP Layers
    CAShapeLayer *espLine = [CAShapeLayer layer];
    espLine.fillColor = [UIColor clearColor].CGColor;
    espLine.strokeColor = [UIColor colorWithRed:0.22 green:0.82 blue:1.00 alpha:0.38].CGColor;
    espLine.lineWidth = 1.0;
    espLine.zPosition = 9983.0;
    espLine.hidden = YES;
    [hostWindow.layer addSublayer:espLine];
    self.espLineLayer = espLine;

    CAShapeLayer *espShadow = [CAShapeLayer layer];
    espShadow.fillColor = [UIColor clearColor].CGColor;
    espShadow.strokeColor = [UIColor colorWithWhite:0.0 alpha:0.85].CGColor;
    espShadow.lineWidth = 3.2;
    espShadow.zPosition = 9984.0;
    espShadow.hidden = YES;
    [hostWindow.layer addSublayer:espShadow];
    self.espShadowLayer = espShadow;

    CAShapeLayer *farBox = [CAShapeLayer layer];
    farBox.fillColor = [UIColor clearColor].CGColor;
    farBox.strokeColor = [UIColor colorWithRed:0.22 green:0.90 blue:1.00 alpha:0.95].CGColor;
    farBox.lineWidth = 1.6;
    farBox.zPosition = 9985.0;
    farBox.hidden = YES;
    [hostWindow.layer addSublayer:farBox];
    self.espFarBoxLayer = farBox;

    CAShapeLayer *nearBox = [CAShapeLayer layer];
    nearBox.fillColor = [UIColor clearColor].CGColor;
    nearBox.strokeColor = [UIColor colorWithRed:1.00 green:0.26 blue:0.24 alpha:0.98].CGColor;
    nearBox.lineWidth = 1.8;
    nearBox.zPosition = 9986.0;
    nearBox.hidden = YES;
    [hostWindow.layer addSublayer:nearBox];
    self.espNearBoxLayer = nearBox;

    CAShapeLayer *espHead = [CAShapeLayer layer];
    espHead.fillColor = [UIColor colorWithRed:1.00 green:0.28 blue:0.25 alpha:0.70].CGColor;
    espHead.strokeColor = [UIColor colorWithRed:1.00 green:0.90 blue:0.35 alpha:1.0].CGColor;
    espHead.lineWidth = 1.2;
    espHead.zPosition = 9987.0;
    espHead.hidden = YES;
    [hostWindow.layer addSublayer:espHead];
    self.espHeadLayer = espHead;

    CAShapeLayer *locked = [CAShapeLayer layer];
    locked.fillColor = [UIColor clearColor].CGColor;
    locked.strokeColor = [UIColor colorWithRed:0.15 green:1.00 blue:0.45 alpha:1.0].CGColor;
    locked.lineWidth = 2.0;
    locked.zPosition = 9988.0;
    locked.hidden = YES;
    [hostWindow.layer addSublayer:locked];
    self.lockedLayer = locked;

    NSMutableArray<CATextLayer *> *lblPool = [NSMutableArray arrayWithCapacity:MAX_ESP_LABELS];
    for (int i = 0; i < MAX_ESP_LABELS; i++) {
        CATextLayer *tl = [CATextLayer layer];
        tl.contentsScale = sc;
        tl.fontSize = 10.5;
        tl.alignmentMode = kCAAlignmentCenter;
        tl.shadowColor = [UIColor blackColor].CGColor;
        tl.shadowOffset = CGSizeMake(0.0, 1.0);
        tl.shadowRadius = 1.5;
        tl.shadowOpacity = 1.0;
        tl.zPosition = 9989.0;
        tl.hidden = YES;
        [hostWindow.layer addSublayer:tl];
        [lblPool addObject:tl];
    }
    self.espDistLabels = lblPool;

    CATextLayer *ecLbl = [CATextLayer layer];
    ecLbl.contentsScale = sc;
    ecLbl.fontSize = 11.0;
    ecLbl.alignmentMode = kCAAlignmentCenter;
    ecLbl.foregroundColor = [UIColor colorWithRed:1.0 green:0.35 blue:0.35 alpha:1.0].CGColor;
    ecLbl.backgroundColor = [UIColor colorWithRed:0.06 green:0.08 blue:0.12 alpha:0.75].CGColor;
    ecLbl.cornerRadius = 6.0;
    ecLbl.borderWidth = 0.8;
    ecLbl.borderColor = [UIColor colorWithRed:1.0 green:0.25 blue:0.25 alpha:0.55].CGColor;
    ecLbl.zPosition = 9989.5;
    ecLbl.hidden = YES;
    [hostWindow.layer addSublayer:ecLbl];
    self.enemyCountLabel = ecLbl;

    // 2. FPS FOV, Outlined Crosshair & Red Hitmarker Layers
    CAShapeLayer *fov = [CAShapeLayer layer];
    fov.fillColor = [UIColor clearColor].CGColor;
    fov.lineWidth = 1.3;
    fov.zPosition = 9990.0;
    fov.hidden = YES;
    [hostWindow.layer addSublayer:fov];
    self.fovLayer = fov;

    CAShapeLayer *chSh = [CAShapeLayer layer];
    chSh.fillColor = [UIColor clearColor].CGColor;
    chSh.strokeColor = [UIColor colorWithWhite:0.0 alpha:0.85].CGColor;
    chSh.lineWidth = 3.0;
    chSh.zPosition = 9990.5;
    chSh.hidden = YES;
    [hostWindow.layer addSublayer:chSh];
    self.crosshairShadowLayer = chSh;

    CAShapeLayer *ch = [CAShapeLayer layer];
    ch.fillColor = [UIColor clearColor].CGColor;
    ch.strokeColor = [UIColor whiteColor].CGColor;
    ch.lineWidth = 1.6;
    ch.zPosition = 9991.0;
    ch.hidden = YES;
    [hostWindow.layer addSublayer:ch];
    self.crosshairLayer = ch;

    CAShapeLayer *hm = [CAShapeLayer layer];
    hm.fillColor = [UIColor clearColor].CGColor;
    hm.strokeColor = [UIColor colorWithRed:1.00 green:0.10 blue:0.16 alpha:1.0].CGColor;
    hm.lineWidth = 2.2;
    hm.zPosition = 9991.5;
    hm.hidden = YES;
    [hostWindow.layer addSublayer:hm];
    self.hitmarkerLayer = hm;

    CADisplayLink *dl = [CADisplayLink displayLinkWithTarget:self selector:@selector(onDisplayTick:)];
    [dl addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    self.displayLink = dl;

    // 3. Floating Menu & Quick LOCK Buttons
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
    [qbtn setTitle:@"LOCK" forState:UIControlStateNormal];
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
    panel.backgroundColor = [UIColor colorWithRed:0.06 green:0.08 blue:0.11 alpha:0.96];
    panel.layer.cornerRadius = 14.0;
    panel.layer.borderWidth = 1.0;
    panel.layer.borderColor = [UIColor colorWithRed:0.22 green:0.74 blue:0.97 alpha:0.45].CGColor;
    panel.clipsToBounds = YES;
    panel.hidden = YES;
    panel.layer.zPosition = 9998.0;

    UIView *dragBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, pw, 26.0)];
    dragBar.backgroundColor = [UIColor colorWithRed:0.05 green:0.06 blue:0.09 alpha:0.96];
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

    [self loadTouchWidgetLayout];
    [self reloadMenu];
}

- (void)applyTouchCfgFile:(NSString *)path {
    NSString *txt = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
    if (!txt.length) return;
    NSArray<NSString *> *lines = [txt componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    for (NSString *raw in lines) {
        NSString *ln = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if (ln.length == 0 || [ln hasPrefix:@";"]) continue;
        float x = 0.0f, y = 0.0f;
        BOOL parsed = NO;
        if ([ln hasPrefix:@"PositionAndScale"]) {
            if (sscanf(ln.UTF8String, "PositionAndScale %f, %f", &x, &y) == 2 ||
                sscanf(ln.UTF8String, "PositionAndScale %f %f", &x, &y) == 2) {
                parsed = YES;
            }
        } else {
            // Adjustable.cfg override format: WIDGET_POSITION_... X Y ...
            NSArray<NSString *> *parts = [ln componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@" ,\t"]];
            NSMutableArray<NSString *> *nums = [NSMutableArray array];
            for (NSString *p in parts) {
                if (p.length == 0) continue;
                char c0 = (char)[p characterAtIndex:0];
                if ((c0 >= '0' && c0 <= '9') || c0 == '.') {
                    [nums addObject:p];
                }
            }
            if (nums.count >= 2) {
                x = [nums[0] floatValue];
                y = [nums[1] floatValue];
                parsed = YES;
            }
        }
        if (!parsed || x <= 0.0f || x > 640.0f || y <= 0.0f || y > 448.0f) continue;
        float nx = x / 640.0f;
        float ny = y / 448.0f;
        if ([ln containsString:@"WIDGET_POSITION_TARGETING_AND_ATTACK"]) {
            gFireAttackBtn.nx = nx; gFireAttackBtn.ny = ny;
        } else if ([ln containsString:@"WIDGET_POSITION_VC_SHOOT_ALT"]) {
            gFireVcAltBtn.nx = nx; gFireVcAltBtn.ny = ny;
        } else if ([ln containsString:@"WIDGET_POSITION_VC_SHOOT"]) {
            gFireVcBtn.nx = nx; gFireVcBtn.ny = ny;
        } else if ([ln containsString:@"WIDGET_POSITION_BUTTON_SPRINT_AND_SWIM"]) {
            gSprintBtn.nx = nx; gSprintBtn.ny = ny;
        } else if ([ln containsString:@"WIDGET_POSITION_ENTER_CAR"]) {
            gEnterCarBtn.nx = nx; gEnterCarBtn.ny = ny;
        } else if ([ln containsString:@"WIDGET_POSITION_REPLAY"]) {
            gReplayBtn.nx = nx; gReplayBtn.ny = ny;
        } else if ([ln containsString:@"WIDGET_POSITION_SAVE_NOTIFICATION"]) {
            gSaveNotifBtn.nx = nx; gSaveNotifBtn.ny = ny;
        } else if ([ln containsString:@"WIDGET_POSITION_PED_MOVE"]) {
            gPedMoveBtn.nx = nx; gPedMoveBtn.ny = ny;
        }
    }
}

- (void)loadTouchWidgetLayout {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray<NSURL *> *libs = [fm URLsForDirectory:NSLibraryDirectory inDomains:NSUserDomainMask];
    NSString *libRoot = libs.firstObject.path;
    if (libRoot.length) {
        NSString *defCfg = [libRoot stringByAppendingPathComponent:@"Application Support/Files/hard_tutorial/data/TouchDefaultV2.cfg"];
        NSString *adjCfg = [libRoot stringByAppendingPathComponent:@"Application Support/Files/rio_novo/Adjustable.cfg"];
        if ([fm fileExistsAtPath:defCfg]) [self applyTouchCfgFile:defCfg];
        if ([fm fileExistsAtPath:adjCfg]) [self applyTouchCfgFile:adjCfg];
    }
    [self appendLog:[NSString stringWithFormat:@"[FIRE-CFG] attack=(%.3f,%.3f) sprint=(%.3f,%.3f) pedMove=(%.3f,%.3f)",
                     gFireAttackBtn.nx, gFireAttackBtn.ny, gSprintBtn.nx, gSprintBtn.ny, gPedMoveBtn.nx, gPedMoveBtn.ny]];
}

- (void)dumpFullDiagnostic {
    [self loadTouchWidgetLayout];
    UIWindow *win = [self activeKeyWindow];
    CGFloat w = win ? win.bounds.size.width : gScreenW;
    CGFloat h = win ? win.bounds.size.height : gScreenH;
    CGFloat sc = win ? (win.screen.scale > 0.0 ? win.screen.scale : [UIScreen mainScreen].scale) : gScreenScale;

    uintptr_t mainBase = (uintptr_t)_dyld_get_image_header(0);
    const struct mach_header_64 *rgMh = NULL;
    [self findRioGameHeader:&rgMh slide:NULL];

    [self appendLog:[NSString stringWithFormat:@"[ENV] win=%.1fx%.1f @%.1fx px=%.0fx%.0f swaps=%d touch=%d main=0x%lx rg=0x%lx",
                     w, h, sc, w * sc, h * sc, gGotSwapCount, orig_touchEvent != NULL,
                     (unsigned long)mainBase, (unsigned long)rgMh]];

    [self appendLog:[NSString stringWithFormat:@"[TIME] ca_9b1=%u tv_9b1_9c3=%u tv_96a=%u sc_9b9=%u sc_a6e=%u | GL useProg=%u drawEl=%u drawArr=%u progs=%d",
                     gCaCalls, gTvCalls, gTv96Calls, gSc9b9Calls, gScA6eCalls,
                     gUseProgCalls, gDrawElCalls, gDrawArrCalls, gProgCacheCount]];

    CanxeloTarget snap[MAX_FRAME_TARGETS];
    int tcnt = 0;
    os_unfair_lock_lock(&gTargetLock);
    tcnt = gPublishedCount;
    if (tcnt > 0) memcpy(snap, gPublishedTargets, sizeof(CanxeloTarget) * (size_t)tcnt);
    os_unfair_lock_unlock(&gTargetLock);
    [self appendLog:[NSString stringWithFormat:@"[TGTS] count=%d (crosshair=%.1f,%.1f)",
                     tcnt, w * kGtaCrosshairMultX, h * kGtaCrosshairMultY]];
    int showT = tcnt < 12 ? tcnt : 12;
    for (int i = 0; i < showT; i++) {
        CanxeloTarget t = snap[i];
        [self appendLog:[NSString stringWithFormat:@"[T%d] dist=%.2fm scr=(%.1f,%.1f) headY=%.1f footY=%.1f world=(%.1f,%.1f,%.1f)",
                         i, t.dist, t.sx, t.sy, t.headY, t.footY, t.wx, t.wy, t.wz]];
    }
    float px = 0.0f, py = 0.0f, pz = 0.0f, gx = 0.0f, gy = 0.0f, gz = 0.0f;
    int gslot = -1;
    void *ped = rio_get_player_ped_safe();
    BOOL hasP = ped ? rio_read_entity_pos(ped, &px, &py, &pz) : NO;
    BOOL hasG = rio_read_quest_gps_detailed(&gx, &gy, &gz, &gslot);
    if (gRioGameBase) {
        const float *g0 = (const float *)(gRioGameBase + kRioGame_GpsDestPos_RVA);
        const float *g1 = (const float *)(gRioGameBase + kRioGame_RadarGps1Pos_RVA);
        const float *g2 = (const float *)(kRioGame_RadarGpsPos_RVA + gRioGameBase);
        const float *g3 = (const float *)(gRioGameBase + kRioGame_RadarMarkPos_RVA);
        uint8_t f1 = *(const uint8_t *)(gRioGameBase + kRioGame_RadarGps1Flag_RVA);
        uint8_t f2 = *(const uint8_t *)(gRioGameBase + kRioGame_RadarGps2Flag_RVA);
        [self appendLog:[NSString stringWithFormat:@"[FARM-DIAG] player=%d(%.1f,%.1f,%.1f) activeGps=%d(slot=%d %.1f,%.1f) dart=%d lbl=%d btn='%s' cam=%d",
                         hasP, px, py, pz, hasG, gslot, gx, gy, gDartHookInstalled, gActionLabelVisible, gLastActionBtnType, gCamBasisValid]];
        [self appendLog:[NSString stringWithFormat:@"[GPS-SLOTS] dest=(%.1f,%.1f) g1[f=%u]=(%.1f,%.1f) g2[f=%u]=(%.1f,%.1f) mark=(%.1f,%.1f)",
                         g0[0], g0[1], f1, g1[0], g1[1], f2, g2[0], g2[1], g3[0], g3[1]]];
    } else {
        [self appendLog:@"[FARM-DIAG] gRioGameBase=0"];
    }
    [self pushLogsToWebView];
}

- (void)installDartObserverIfNeeded {
    if (gDartHookInstalled || !gRioGameBase) return;
    void **slot = (void **)(gRioGameBase + kRioGame_DartPostCObject_RVA);
    void *cur = *slot;
    if (cur && cur != (void *)hook_DartPostCObject) {
        orig_DartPostCObject = (DartPostCObjectFn)cur;
        if (gGotSwapCount < MAX_GOT_SWAPS) {
            gGotSwaps[gGotSwapCount++] = (GotSwapRecord){ slot, cur, NO };
        }
        *slot = (void *)hook_DartPostCObject;
        gDartHookInstalled = YES;
        [self appendLog:[NSString stringWithFormat:@"[RPC] Dart_PostCObject_DL hooked @ 0x%lx", (unsigned long)cur]];
    }
}

- (void)pushFarmInfoToWebView:(NSString *)overrideStatus {
    NSString *text = overrideStatus;
    if (!text.length) {
        float px = 0, py = 0, pz = 0, gx = 0, gy = 0, gz = 0;
        void *ped = rio_get_player_ped_safe();
        BOOL hasP = ped ? rio_read_entity_pos(ped, &px, &py, &pz) : NO;
        BOOL hasG = rio_read_quest_gps(&gx, &gy, &gz);
        float ax = 0, ay = 0, az = 0, bx = 0, by = 0, bz = 0;
        BOOL hasA = [self loadFarmPoint:@"a" x:&ax y:&ay z:&az];
        BOOL hasB = [self loadFarmPoint:@"b" x:&bx y:&by z:&bz];
        if (!hasP) {
            text = @"Chưa vào nhân vật trong game";
        } else if (self.farmMode == 1) {
            float d = hypotf(self.farmDstX - px, self.farmDstY - py);
            text = [NSString stringWithFormat:@"Đang đi bộ tới NV/GPS (còn %.1fm)", d];
        } else if (self.farmMode == 2) {
            const char *stNames[4] = { "Đi tới A", "Đang đào tại A", "Mang về B", "Trả tại B" };
            int stIdx = (self.farmStage >= 0 && self.farmStage < 4) ? self.farmStage : 0;
            float d = (stIdx == 0) ? hypotf(ax - px, ay - py) : ((stIdx == 2) ? hypotf(bx - px, by - py) : 0.0f);
            text = [NSString stringWithFormat:@"Farm Vòng #%d: %s (%.1fm) | Lbl=%d",
                    self.farmCycles + 1, stNames[stIdx], d, gActionLabelVisible];
        } else {
            NSMutableString *s = [NSMutableString stringWithFormat:@"Bạn: %.0f, %.0f | A:%@ B:%@",
                                  px, py, hasA ? @"OK" : @"--", hasB ? @"OK" : @"--"];
            if (hasG) {
                [s appendFormat:@" | GPS:%.0fm", hypotf(gx - px, gy - py)];
            }
            text = s;
        }
    }
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:@[text] options:0 error:nil];
    if (!jsonData) return;
    NSString *jsonArr = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
    NSString *js = [NSString stringWithFormat:@"window.setCanxeloFarmInfo && window.setCanxeloFarmInfo((%@)[0]);", jsonArr];
    [self.webView evaluateJavaScript:js completionHandler:nil];
}

- (BOOL)loadFarmPoint:(NSString *)tag x:(float *)ox y:(float *)oy z:(float *)oz {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    if (![ud boolForKey:[NSString stringWithFormat:@"canxelo_farm_%@_ok", tag]]) return NO;
    if (ox) *ox = [ud floatForKey:[NSString stringWithFormat:@"canxelo_farm_%@_x", tag]];
    if (oy) *oy = [ud floatForKey:[NSString stringWithFormat:@"canxelo_farm_%@_y", tag]];
    if (oz) *oz = [ud floatForKey:[NSString stringWithFormat:@"canxelo_farm_%@_z", tag]];
    return YES;
}

- (void)saveFarmPoint:(NSString *)tag label:(NSString *)label {
    void *ped = rio_get_player_ped_safe();
    float px = 0, py = 0, pz = 0;
    if (!ped || !rio_read_entity_pos(ped, &px, &py, &pz)) {
        [self pushFarmInfoToWebView:@"Không đọc được vị trí hiện tại"];
        return;
    }
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setFloat:px forKey:[NSString stringWithFormat:@"canxelo_farm_%@_x", tag]];
    [ud setFloat:py forKey:[NSString stringWithFormat:@"canxelo_farm_%@_y", tag]];
    [ud setFloat:pz forKey:[NSString stringWithFormat:@"canxelo_farm_%@_z", tag]];
    [ud setBool:YES forKey:[NSString stringWithFormat:@"canxelo_farm_%@_ok", tag]];
    [ud synchronize];
    [self appendLog:[NSString stringWithFormat:@"[FARM] Saved %@ @ (%.1f, %.1f, %.1f)", label, px, py, pz]];
    [self pushFarmInfoToWebView:[NSString stringWithFormat:@"Đã lưu %@ (%.0f, %.0f)", label, px, py]];
}

- (void)resetFarmWalkWatchdog:(float)px y:(float)py {
    CFTimeInterval now = CACurrentMediaTime();
    self.farmStuckCheckTime = now;
    self.farmStuckRefX = px;
    self.farmStuckRefY = py;
    self.farmStrafeUntil = 0.0;
    self.farmStrafeDir = (self.farmStrafeDir == 0) ? 1 : -self.farmStrafeDir;
}

- (void)startWalkQuest {
    float gx = 0, gy = 0, gz = 0;
    if (!rio_read_quest_gps(&gx, &gy, &gz)) {
        [self pushFarmInfoToWebView:@"Chưa có điểm nhiệm vụ hoặc ghim GPS trên bản đồ"];
        return;
    }
    void *ped = rio_get_player_ped_safe();
    float px = 0, py = 0, pz = 0;
    if (!ped || !rio_read_entity_pos(ped, &px, &py, &pz)) {
        [self pushFarmInfoToWebView:@"Chưa vào nhân vật trong game"];
        return;
    }
    self.farmDstX = gx;
    self.farmDstY = gy;
    self.farmDstZ = gz;
    self.farmMode = 1;
    gNeedCamBasis = YES;
    [self resetFarmWalkWatchdog:px y:py];
    [self appendLog:[NSString stringWithFormat:@"[FARM] Auto-Walk GPS -> (%.1f, %.1f)", gx, gy]];
    [self pushFarmInfoToWebView:nil];
}

- (void)startFarmLoopAB {
    float ax = 0, ay = 0, az = 0, bx = 0, by = 0, bz = 0;
    if (![self loadFarmPoint:@"a" x:&ax y:&ay z:&az] ||
        ![self loadFarmPoint:@"b" x:&bx y:&by z:&bz]) {
        [self pushFarmInfoToWebView:@"Hãy đứng tại bãi đá bấm Lưu A và tại kho bấm Lưu B trước"];
        return;
    }
    void *ped = rio_get_player_ped_safe();
    float px = 0, py = 0, pz = 0;
    if (!ped || !rio_read_entity_pos(ped, &px, &py, &pz)) {
        [self pushFarmInfoToWebView:@"Chưa vào nhân vật trong game"];
        return;
    }
    self.farmCycles = 0;
    self.farmStage = 0;
    self.farmMode = 2;
    gNeedCamBasis = YES;
    [self resetFarmWalkWatchdog:px y:py];
    [self appendLog:[NSString stringWithFormat:@"[FARM] Started A(%.1f,%.1f) <-> B(%.1f,%.1f)", ax, ay, bx, by]];
    [self pushFarmInfoToWebView:nil];
}

- (void)stopFarm {
    if (self.farmMode != 0) {
        self.farmMode = 0;
        gNeedCamBasis = NO;
        joy_finger_release();
        [self appendLog:@"[FARM] Stopped"];
    }
    [self pushFarmInfoToWebView:@"Đã dừng Auto-Farm"];
}

- (void)steerWalkTowardX:(float)dstX y:(float)dstY fromX:(float)px y:(float)py {
    if (!gCamBasisValid) return;
    float dx = dstX - px;
    float dy = dstY - py;
    float dist = hypotf(dx, dy);
    if (dist < 0.01f) return;

    float ux = dx / dist;
    float uy = dy / dist;
    float dirRight = ux * gCamRightX + uy * gCamRightY;
    float dirFwd   = ux * gCamFwdX   + uy * gCamFwdY;

    CFTimeInterval now = CACurrentMediaTime();
    if (self.farmStrafeUntil > now) {
        dirRight = (float)self.farmStrafeDir * 0.65f;
        dirFwd   = 0.75f;
    } else if ((now - self.farmStuckCheckTime) >= 2.5) {
        float moved = hypotf(px - self.farmStuckRefX, py - self.farmStuckRefY);
        self.farmStuckCheckTime = now;
        self.farmStuckRefX = px;
        self.farmStuckRefY = py;
        if (moved < 0.35f) {
            self.farmStrafeDir = (self.farmStrafeDir >= 0) ? -1 : 1;
            self.farmStrafeUntil = now + 0.85;
        }
    }
    joy_finger_steer(dirRight, dirFwd);
}

- (void)farmTick {
    if (self.farmMode == 0) {
        gNeedCamBasis = NO;
        return;
    }
    gNeedCamBasis = YES;

    void *ped = rio_get_player_ped_safe();
    float px = 0, py = 0, pz = 0;
    if (!ped || !rio_read_entity_pos(ped, &px, &py, &pz)) {
        joy_finger_release();
        return;
    }

    CFTimeInterval now = CACurrentMediaTime();
    if (self.farmMode == 1) {
        float dist = hypotf(self.farmDstX - px, self.farmDstY - py);
        if (dist <= 1.8f) {
            joy_finger_release();
            self.farmMode = 0;
            gNeedCamBasis = NO;
            if (self.state.farmAutoInteract && gActionLabelVisible) {
                rio_trigger_action_label_click();
            }
            [self appendLog:@"[FARM] Arrived at GPS/Quest"];
            [self pushFarmInfoToWebView:@"Đã tới điểm NV/GPS"];
            return;
        }
        [self steerWalkTowardX:self.farmDstX y:self.farmDstY fromX:px y:py];
    } else if (self.farmMode == 2) {
        float ax = 0, ay = 0, az = 0, bx = 0, by = 0, bz = 0;
        if (![self loadFarmPoint:@"a" x:&ax y:&ay z:&az] ||
            ![self loadFarmPoint:@"b" x:&bx y:&by z:&bz]) {
            [self stopFarm];
            return;
        }
        if (self.farmStage == 0) {
            float d = hypotf(ax - px, ay - py);
            if (d <= 1.8f) {
                joy_finger_release();
                self.farmStage = 1;
                self.farmStageEnterTime = now;
                self.farmMinedBaseline = gMinedOreTime;
                self.farmClickedAtStage = NO;
                [self appendLog:@"[FARM] Reached A (ore), mining..."];
            } else {
                [self steerWalkTowardX:ax y:ay fromX:px y:py];
            }
        } else if (self.farmStage == 1) {
            joy_finger_release();
            if (self.state.farmAutoInteract && gActionLabelVisible && !self.farmClickedAtStage) {
                rio_trigger_action_label_click();
                self.farmClickedAtStage = YES;
            }
            BOOL oreDone = (gMinedOreTime > self.farmMinedBaseline) && ((now - self.farmStageEnterTime) >= 1.2);
            BOOL timedOut = (now - self.farmStageEnterTime) >= (double)self.state.farmWaitSec;
            if (oreDone || timedOut) {
                self.farmStage = 2;
                [self resetFarmWalkWatchdog:px y:py];
                [self appendLog:oreDone ? @"[FARM] Ore mined -> walking to B" : @"[FARM] Wait done -> walking to B"];
            }
        } else if (self.farmStage == 2) {
            float d = hypotf(bx - px, by - py);
            if (d <= 1.8f) {
                joy_finger_release();
                self.farmStage = 3;
                self.farmStageEnterTime = now;
                self.farmClickedAtStage = NO;
                [self appendLog:@"[FARM] Reached B (warehouse)"];
            } else {
                [self steerWalkTowardX:bx y:by fromX:px y:py];
            }
        } else if (self.farmStage == 3) {
            joy_finger_release();
            if (self.state.farmAutoInteract && gActionLabelVisible && !self.farmClickedAtStage) {
                rio_trigger_action_label_click();
                self.farmClickedAtStage = YES;
            }
            if ((now - self.farmStageEnterTime) >= 1.6) {
                self.farmCycles++;
                self.farmStage = 0;
                [self resetFarmWalkWatchdog:px y:py];
                [self appendLog:[NSString stringWithFormat:@"[FARM] Cycle %d complete -> walking to A", self.farmCycles]];
            }
        }
    }

    if (self.panelContainer && !self.panelContainer.hidden && (now - self.farmLastUiPush) >= 0.4) {
        self.farmLastUiPush = now;
        [self pushFarmInfoToWebView:nil];
    }
}

- (void)toggleQuickLock {
    CanxeloState st = self.state;
    st.aimLockEnabled = !st.aimLockEnabled;
    if (st.aimLockEnabled) st.aimFireEnabled = NO;
    self.state = st;
    if (!st.aimLockEnabled) {
        self.hasPinnedTarget = NO;
        self.missedPinFrames = 0;
        aim_finger_release();
    }
    [self updatePillStyle];
    [self updateQuickLockStyle:self.hasPinnedTarget];
    NSString *js = [NSString stringWithFormat:@"window.setCanxeloLockState && window.setCanxeloLockState(%@,%@);",
                    st.aimFireEnabled ? @"true" : @"false", st.aimLockEnabled ? @"true" : @"false"];
    [self.webView evaluateJavaScript:js completionHandler:nil];
}

- (void)updateQuickLockStyle:(BOOL)hasTarget {
    if (!self.quickLockButton) return;
    self.quickLockButton.hidden = !self.state.showQuickBtn;
    if (!self.state.aimLockEnabled) {
        self.quickLockButton.layer.borderColor = [UIColor colorWithRed:0.40 green:0.48 blue:0.58 alpha:0.65].CGColor;
        [self.quickLockButton setTitleColor:[UIColor colorWithRed:0.70 green:0.77 blue:0.86 alpha:1.0] forState:UIControlStateNormal];
        self.quickLockButton.backgroundColor = [UIColor colorWithRed:0.08 green:0.10 blue:0.14 alpha:0.90];
    } else if (hasTarget) {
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
    if (self.state.aimFireEnabled || self.state.aimLockEnabled || self.state.espEnabled || self.state.speedEnabled) {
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
            st.aimFireEnabled = [d[@"aimFireEnabled"] boolValue];
            st.aimLockEnabled = [d[@"aimLockEnabled"] boolValue];
            if (st.aimFireEnabled && st.aimLockEnabled) st.aimLockEnabled = NO;
            st.showQuickBtn   = d[@"showQuickBtn"] ? [d[@"showQuickBtn"] boolValue] : YES;
            st.aimHeightZ     = d[@"aimHeightZ"] ? MAX(-0.5f, MIN(1.4f, [d[@"aimHeightZ"] floatValue])) : 0.68f;
            st.invertAimY     = [d[@"invertAimY"] boolValue];
            st.showFov        = d[@"showFov"] ? [d[@"showFov"] boolValue] : YES;
            st.fovRadius      = MAX(40.0f, MIN(360.0f, [d[@"fovRadius"] floatValue]));
            st.aimSpeed       = MAX(0.10f, MIN(1.00f, [d[@"aimSpeed"] floatValue]));
            st.minTargetDist  = MAX(1.0f, MIN(12.0f, [d[@"minTargetDist"] floatValue]));
            st.espEnabled     = d[@"espEnabled"] ? [d[@"espEnabled"] boolValue] : YES;
            st.espBox         = d[@"espBox"] ? [d[@"espBox"] boolValue] : YES;
            st.espLine        = [d[@"espLine"] boolValue];
            st.espHead        = d[@"espHead"] ? [d[@"espHead"] boolValue] : YES;
            st.espDist        = d[@"espDist"] ? [d[@"espDist"] boolValue] : YES;
            st.espMaxDist     = MAX(20.0f, MIN(200.0f, [d[@"espMaxDist"] floatValue]));
            st.speedEnabled   = [d[@"speedEnabled"] boolValue];
            st.speedScale     = d[@"speedScale"] ? MAX(0.50f, MIN(2.50f, [d[@"speedScale"] floatValue])) : 1.30f;
            st.wideFovEnabled   = [d[@"wideFovEnabled"] boolValue];
            st.wideFovScale     = MAX(1.00f, MIN(1.60f, [d[@"wideFovScale"] floatValue]));
            st.farmAutoInteract = d[@"farmAutoInteract"] ? [d[@"farmAutoInteract"] boolValue] : YES;
            st.farmWaitSec      = d[@"farmWaitSec"] ? MAX(2.0f, MIN(15.0f, [d[@"farmWaitSec"] floatValue])) : 6.0f;
            self.state = st;

            if (!st.aimFireEnabled && !st.aimLockEnabled) {
                self.hasPinnedTarget = NO;
                self.missedPinFrames = 0;
                aim_finger_release();
            }
            [self updatePillStyle];
            [self updateQuickLockStyle:self.hasPinnedTarget];
            [self appendLog:[NSString stringWithFormat:@"[CFG] fire=%d lock=%d spd=%d(%.2fx ca=%u tv=%u tv96=%u sc9b9=%u scA6e=%u) esp=%d",
                             st.aimFireEnabled, st.aimLockEnabled, st.speedEnabled, st.speedScale,
                             gCaCalls, gTvCalls, gTv96Calls, gSc9b9Calls, gScA6eCalls, st.espEnabled]];
        }
    } else if ([type isEqualToString:@"cmd"]) {
        NSString *name = body[@"name"];
        if ([name isEqualToString:@"reload"]) {
            [self reloadMenu];
        } else if ([name isEqualToString:@"fullDump"]) {
            self.didDumpFiles = NO;
            [self dumpFullDiagnostic];
        } else if ([name isEqualToString:@"refreshLog"]) {
            [self pushLogsToWebView];
        } else if ([name isEqualToString:@"clearLog"]) {
            self.didDumpFiles = NO;
            @synchronized (self.logLines) { [self.logLines removeAllObjects]; }
            [self pushLogsToWebView];
        } else if ([name isEqualToString:@"walkQuest"]) {
            [self startWalkQuest];
        } else if ([name isEqualToString:@"startFarmAB"]) {
            [self startFarmLoopAB];
        } else if ([name isEqualToString:@"stopFarm"]) {
            [self stopFarm];
        } else if ([name isEqualToString:@"refreshFarm"]) {
            [self pushFarmInfoToWebView:nil];
        } else if ([name isEqualToString:@"saveFarmA"]) {
            [self saveFarmPoint:@"a" label:@"A (Bãi đá)"];
        } else if ([name isEqualToString:@"saveFarmB"]) {
            [self saveFarmPoint:@"b" label:@"B (Kho trả)"];
        } else if ([name isEqualToString:@"copyLog"]) {
            [self dumpFullDiagnostic];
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
    gSpeedEnabled = NO;
    gNeedCamBasis = NO;
    self.farmMode = 0;
    joy_finger_release();
    aim_finger_release();
    [self.displayLink invalidate];
    self.displayLink = nil;
    [self.espShadowLayer removeFromSuperlayer];
    [self.espLineLayer removeFromSuperlayer];
    [self.espFarBoxLayer removeFromSuperlayer];
    [self.espNearBoxLayer removeFromSuperlayer];
    [self.espHeadLayer removeFromSuperlayer];
    [self.lockedLayer removeFromSuperlayer];
    [self.fovLayer removeFromSuperlayer];
    [self.crosshairShadowLayer removeFromSuperlayer];
    [self.crosshairLayer removeFromSuperlayer];
    [self.hitmarkerLayer removeFromSuperlayer];
    [self.enemyCountLabel removeFromSuperlayer];
    for (CATextLayer *lbl in self.espDistLabels) [lbl removeFromSuperlayer];
    self.espDistLabels = nil;
    self.espShadowLayer = nil;
    self.espLineLayer = nil;
    self.espFarBoxLayer = nil;
    self.espNearBoxLayer = nil;
    self.espHeadLayer = nil;
    self.lockedLayer = nil;
    self.fovLayer = nil;
    self.crosshairShadowLayer = nil;
    self.crosshairLayer = nil;
    self.hitmarkerLayer = nil;
    self.enemyCountLabel = nil;

    restore_all_got_swaps();
    restore_all_table_swaps();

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
