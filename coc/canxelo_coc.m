// C:\Users\xin chao\.gemini\antigravity\scratch\canxele_riorise\coc\canxelo_coc.m
// Objective-C / canxelo_coc.m / iOS 15.5+ / arm64 / target: com.supercell.magic (Clash of Clans v19.32.24)
// Probe v1: Zero-swizzle Lcsign Boot Verification + Gia Cat Luong (TFT Comp Selector) UI + Live View/Metal/Image Recon.

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <mach-o/dyld.h>
#import <mach-o/loader.h>
#import <objc/runtime.h>
#import <string.h>

static NSString * const kBrandName          = @"canxelo";
static NSString * const kDirName            = @"canxelo_coc";
static NSString * const kMenuFileName       = @"menu.html";
static NSString * const kMenuVersionMarker  = @"<!-- canxelo-coc-v1 -->";
static const NSTimeInterval kAttachDelaySec = 5.0;
static const CGFloat kToggleWidth           = 88.0;
static const CGFloat kToggleHeight          = 34.0;
static const CGFloat kPanelWidth            = 405.0;
static const CGFloat kPanelHeight           = 350.0;
static const CGFloat kSafeMargin            = 12.0;
static const NSUInteger kMaxLogLines        = 600;

static NSString * const kDefaultMenuHTML =
@"<!-- canxelo-coc-v1 -->"
@"<!doctype html><html lang='vi'><head><meta charset='utf-8'>"
@"<meta name='viewport' content='width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no'>"
@"<style>"
@"*{box-sizing:border-box;margin:0;padding:0;-webkit-user-select:none;font-family:-apple-system,system-ui,sans-serif;}"
@"body{background:rgba(15,19,27,0.96);color:#e5e7eb;font-size:13px;overflow:hidden;height:100vh;display:flex;flex-direction:column;}"
@".tabs{display:flex;align-items:center;gap:4px;padding:7px 9px;background:rgba(10,13,19,0.96);border-bottom:1px solid rgba(255,255,255,0.08);}"
@".brand{font-weight:800;font-size:13px;letter-spacing:.5px;color:#38bdf8;margin-right:3px;white-space:nowrap;}"
@".tab{flex:1;text-align:center;padding:6px 4px;border-radius:7px;font-size:10.5px;font-weight:700;color:#94a3b8;background:transparent;border:none;}"
@".tab.active{background:#0ea5e9;color:#ffffff;}"
@".content{flex:1;overflow-y:auto;padding:9px 11px;-webkit-overflow-scrolling:touch;}"
@".pane{display:none;flex-direction:column;gap:7px;}"
@".pane.active{display:flex;}"
@".sec{font-size:10.5px;font-weight:800;color:#cbd5e1;letter-spacing:.5px;padding-left:8px;border-left:3px solid #0ea5e9;margin-top:2px;}"
@".row{display:flex;align-items:center;justify-content:space-between;gap:8px;padding:7px 10px;border-radius:9px;background:rgba(36,44,58,0.80);border:1px solid rgba(255,255,255,0.06);}"
@".lbl{font-size:12px;color:#f1f5f9;flex:1;}"
@".val{font-size:11px;font-weight:700;color:#38bdf8;min-width:54px;text-align:right;}"
@".card{padding:8px 10px;border-radius:9px;background:rgba(30,38,52,0.85);border:1px solid rgba(255,255,255,0.08);display:flex;flex-direction:column;gap:3px;}"
@".card.sel{border-color:#38bdf8;background:rgba(14,165,233,0.16);}"
@".ctitle{font-size:12px;font-weight:800;color:#f8fafc;}"
@".cdesc{font-size:10.5px;color:#94a3b8;line-height:1.3;}"
@"input[type=range]{-webkit-appearance:none;width:110px;height:4px;border-radius:4px;background:#475569;outline:none;}"
@"input[type=range]::-webkit-slider-thumb{-webkit-appearance:none;width:15px;height:15px;border-radius:50%;background:#ffffff;border:2px solid #0ea5e9;}"
@".btnrow{display:flex;gap:6px;}"
@".btn{flex:1;padding:7px 6px;border-radius:8px;border:1px solid rgba(56,189,248,0.4);background:rgba(14,165,233,0.18);color:#e0f2fe;font-weight:700;font-size:11.5px;}"
@".btn.warn{border-color:rgba(251,146,60,0.6);background:rgba(249,115,22,0.22);color:#ffedd5;}"
@".logbox{background:rgba(9,12,17,0.96);border:1px solid rgba(255,255,255,0.08);border-radius:8px;padding:8px;font-family:ui-monospace,Menlo,monospace;font-size:10px;line-height:1.35;color:#93c5fd;white-space:pre-wrap;word-break:break-all;height:200px;overflow-y:auto;user-select:text;-webkit-user-select:text;}"
@"</style></head><body>"
@"<div class='tabs'>"
@"  <span class='brand'>canxelo</span>"
@"  <button class='tab active' onclick='setTab(0,this)'>BINH PHÁP</button>"
@"  <button class='tab' onclick='setTab(1,this)'>TRINH SÁT</button>"
@"  <button class='tab' onclick='setTab(2,this)'>LOG</button>"
@"</div>"
@"<div class='content'>"
@"  <div class='pane active' id='p0'>"
@"    <div class='sec'>GIA CÁT LƯỢNG — CHỌN ĐỘI HÌNH (KIỂU TFT)</div>"
@"    <div class='card sel' id='c_auto' onclick='pickComp(\"auto\")'><span class='ctitle'>Tự nhận theo quân đang mang (Auto)</span><span class='cdesc'>Đọc thanh quân hiện có rồi tự chọn giáo án phù hợp nhất.</span></div>"
@"    <div class='card' id='c_air' onclick='pickComp(\"air\")'><span class='ctitle'>Không Quân (Zap Rồng / Rồng Điện + Bóng)</span><span class='cdesc'>Giải điểm Sét ăn kép AD+Thổi khí -> Cắt góc -> Rải sau lưng gió -> Nộ/Băng/Quản giáo.</span></div>"
@"    <div class='card' id='c_ground' onclick='pickComp(\"ground\")'><span class='ctitle'>Bộ Binh Đẩy Lõi (Root Rider / Yeti / Pekka + Xe Gỗ)</span><span class='cdesc'>Căn thẳng trục Xe bắn gỗ xuyên Đại bàng -> Nhà chính, thả Nộ/Băng/Hồi máu theo cụm.</span></div>"
@"    <div class='card' id='c_farm' onclick='pickComp(\"farm\")'><span class='ctitle'>Farm Siêu Tốc (Goblin Ẩn Thân / Rồng Con)</span><span class='cdesc'>Lọc nhà chết mỏ ngoài đầy tài nguyên, hốt sạch mỏ & Nhà chính hở rồi tự thoát.</span></div>"
@"    <div class='sec'>BỘ LỌC TÀI NGUYÊN TỐI THIỂU</div>"
@"    <div class='row'><span class='lbl'>Vàng + Tiên dược (mỗi loại)</span><input type='range' id='minLoot' min='100' max='1500' step='50' value='500' oninput='sync()'><span class='val' id='v_minLoot'>500K</span></div>"
@"    <div class='row'><span class='lbl'>Dầu đen tối thiểu</span><input type='range' id='minDark' min='0' max='15000' step='500' value='3000' oninput='sync()'><span class='val' id='v_minDark'>3.0K</span></div>"
@"  </div>"
@"  <div class='pane' id='p1'>"
@"    <div class='sec'>PROBE v1 — KIỂM CHỨNG BOOT & LỚP HIỂN THỊ</div>"
@"    <div class='row' style='flex-direction:column;align-items:stretch;gap:6px;'>"
@"      <span class='lbl' id='probeStatus' style='font-size:11px;color:#93c5fd;'>Vào làng xong bấm Quét Trinh Sát để ghi đầy đủ cây View Metal, Touch & địa chỉ binary.</span>"
@"      <div class='btnrow'>"
@"        <button class='btn warn' onclick='cmd(\"probeNow\")'>Quét Trinh Sát</button>"
@"        <button class='btn' onclick='cmd(\"copyLog\")'>Copy Log</button>"
@"      </div>"
@"    </div>"
@"  </div>"
@"  <div class='pane' id='p2'>"
@"    <div class='btnrow'>"
@"      <button class='btn warn' onclick='cmd(\"probeNow\")'>Quét Full</button>"
@"      <button class='btn' onclick='cmd(\"refreshLog\")'>Cập nhật</button>"
@"      <button class='btn' id='copyBtn' onclick='cmd(\"copyLog\")'>Copy Log</button>"
@"      <button class='btn' onclick='cmd(\"clearLog\")'>Xóa</button>"
@"    </div>"
@"    <div class='logbox' id='logbox'>...</div>"
@"  </div>"
@"</div>"
@"<script>"
@"let curComp='auto';"
@"function setTab(i,el){document.querySelectorAll('.tab').forEach(b=>b.classList.remove('active'));el.classList.add('active');document.querySelectorAll('.pane').forEach((p,idx)=>p.classList.toggle('active',idx===i));if(i===2)cmd('refreshLog');}"
@"function pickComp(id){curComp=id;['auto','air','ground','farm'].forEach(k=>{const e=g('c_'+k);if(e)e.classList.toggle('sel',k===id);});sync();}"
@"function sync(){"
@"  const ml=parseInt(g('minLoot').value,10);"
@"  const md=parseInt(g('minDark').value,10);"
@"  g('v_minLoot').textContent=ml+'K';"
@"  g('v_minDark').textContent=(md/1000).toFixed(1)+'K';"
@"  if(window.webkit&&webkit.messageHandlers.canxeloCocBridge){webkit.messageHandlers.canxeloCocBridge.postMessage({type:'state',data:{comp:curComp,minLoot:ml*1000,minDark:md}});}"
@"}"
@"function cmd(name){if(window.webkit&&webkit.messageHandlers.canxeloCocBridge){webkit.messageHandlers.canxeloCocBridge.postMessage({type:'cmd',name:name});}}"
@"function g(id){return document.getElementById(id);}"
@"window.setCocLog=function(txt){const b=g('logbox');b.textContent=txt||'(trống)';b.scrollTop=b.scrollHeight;};"
@"window.setCocStatus=function(txt){const s=g('probeStatus');if(s)s.textContent=txt;};"
@"window.onCocCopied=function(){const c=g('copyBtn');if(c){c.textContent='Đã Copy!';setTimeout(()=>{c.textContent='Copy Log';},1200);}};"
@"sync();"
@"</script></body></html>";

@interface CanxeloCocHost : NSObject <WKScriptMessageHandler>
@property (nonatomic, strong) UIButton *toggleButton;
@property (nonatomic, strong) UIView *panelContainer;
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) id launchObserver;
@property (nonatomic, strong) id terminateObserver;
@property (nonatomic, strong) NSMutableArray<NSString *> *logLines;
@property (nonatomic, assign) BOOL installed;
@property (nonatomic, copy) NSString *selectedComp;
@property (nonatomic, assign) NSInteger minLoot;
@property (nonatomic, assign) NSInteger minDark;
+ (instancetype)sharedHost;
- (void)appendLog:(NSString *)line;
@end

@implementation CanxeloCocHost

+ (instancetype)sharedHost {
    static CanxeloCocHost *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        inst = [[CanxeloCocHost alloc] init];
    });
    return inst;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _logLines = [NSMutableArray array];
        _selectedComp = @"auto";
        _minLoot = 500000;
        _minDark = 3000;
    }
    return self;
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

- (NSString *)joinedLogs {
    @synchronized (self.logLines) {
        return [self.logLines componentsJoinedByString:@"\n"] ?: @"";
    }
}

- (NSURL *)menuFileURL {
    NSArray<NSURL *> *docs = [[NSFileManager defaultManager] URLsForDirectory:NSDocumentDirectory
                                                                    inDomains:NSUserDomainMask];
    NSURL *docRoot = docs.firstObject;
    if (!docRoot) return nil;
    NSURL *dirURL = [docRoot URLByAppendingPathComponent:kDirName isDirectory:YES];
    [[NSFileManager defaultManager] createDirectoryAtURL:dirURL
                             withIntermediateDirectories:YES
                                              attributes:nil
                                                   error:nil];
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

- (void)dumpViewTree:(UIView *)view depth:(int)depth maxDepth:(int)maxDepth {
    if (!view || depth > maxDepth) return;
    if (view == self.panelContainer || view == self.toggleButton) return;
    NSMutableString *pad = [NSMutableString string];
    for (int i = 0; i < depth; i++) [pad appendString:@"  "];

    NSString *clsName = NSStringFromClass([view class]);
    NSString *layerCls = NSStringFromClass([view.layer class]);
    CGRect f = view.frame;
    NSMutableArray<NSString *> *grNames = [NSMutableArray array];
    for (UIGestureRecognizer *gr in view.gestureRecognizers) {
        [grNames addObject:NSStringFromClass([gr class])];
    }
    NSString *grStr = grNames.count ? [NSString stringWithFormat:@" GR=[%@]", [grNames componentsJoinedByString:@","]] : @"";
    [self appendLog:[NSString stringWithFormat:@"[VIEW] %@%@ (layer=%@) rect=(%.0f,%.0f %.0fx%.0f) touch=%d%@",
                     pad, clsName, layerCls, f.origin.x, f.origin.y, f.size.width, f.size.height,
                     view.userInteractionEnabled, grStr]];
    for (UIView *sub in view.subviews) {
        [self dumpViewTree:sub depth:depth + 1 maxDepth:maxDepth];
    }
}

- (void)runLiveRecon {
    UIWindow *win = [self activeKeyWindow];
    CGSize sz = win ? win.bounds.size : [UIScreen mainScreen].bounds.size;
    CGFloat sc = win ? (win.screen.scale > 0.0 ? win.screen.scale : [UIScreen mainScreen].scale) : [UIScreen mainScreen].scale;
    UIEdgeInsets sa = win ? win.safeAreaInsets : UIEdgeInsetsZero;

    [self appendLog:[NSString stringWithFormat:@"[COC-BOOT] OK! win=%.1fx%.1f @%.1fx safe=(T%.0f L%.0f B%.0f R%.0f) comp=%@",
                     sz.width, sz.height, sc, sa.top, sa.left, sa.bottom, sa.right, self.selectedComp]];

    uint32_t imgCnt = _dyld_image_count();
    int hitImgs = 0;
    for (uint32_t i = 0; i < imgCnt; i++) {
        const char *name = _dyld_get_image_name(i);
        if (!name) continue;
        if (i == 0 || strstr(name, "Clash of Clans.app") != NULL || strstr(name, "canxelo") != NULL) {
            const struct mach_header_64 *mh = (const struct mach_header_64 *)_dyld_get_image_header(i);
            intptr_t slide = _dyld_get_image_vmaddr_slide(i);
            const char *shortName = strrchr(name, '/');
            shortName = shortName ? (shortName + 1) : name;
            [self appendLog:[NSString stringWithFormat:@"[IMG %u] %s base=0x%lx slide=0x%lx",
                             i, shortName, (unsigned long)mh, (unsigned long)slide]];
            if (++hitImgs >= 15) break;
        }
    }

    if (win) {
        [self appendLog:@"[VIEW-TREE] ---"];
        [self dumpViewTree:win depth:0 maxDepth:5];
    }

    // Check which ObjC game/view classes respond to touchesBegan:withEvent:
    NSArray<NSString *> *checkClasses = @[
        @"AppController", @"AppDelegate", @"GameAppDelegate", @"MetalView", @"MTKView",
        @"EAGLView", @"CCEAGLView", @"TitanView", @"SupercellView", @"PRMViewProtection",
        @"QuagoManager", @"QuagoGestureRecognizer"
    ];
    NSMutableArray<NSString *> *foundCls = [NSMutableArray array];
    for (NSString *cn in checkClasses) {
        Class c = NSClassFromString(cn);
        if (c) [foundCls addObject:cn];
    }
    [self appendLog:[NSString stringWithFormat:@"[OBJC] found=%@", [foundCls componentsJoinedByString:@","]]];

    [self pushLogsToWebView];
    NSString *status = [NSString stringWithFormat:@"Boot OK (%.0fx%.0f @%.0fx) — đã ghi %lu dòng log, bấm Copy Log gửi mình nhé.",
                        sz.width, sz.height, sc, (unsigned long)self.logLines.count];
    NSData *jd = [NSJSONSerialization dataWithJSONObject:@[status] options:0 error:nil];
    if (jd) {
        NSString *ja = [[NSString alloc] initWithData:jd encoding:NSUTF8StringEncoding];
        NSString *js = [NSString stringWithFormat:@"window.setCocStatus && window.setCocStatus((%@)[0]);", ja];
        [self.webView evaluateJavaScript:js completionHandler:nil];
    }
}

- (void)installOverlay {
    if (self.installed) return;
    UIWindow *hostWindow = [self activeKeyWindow];
    if (!hostWindow) {
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)),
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
    btn.layer.borderColor = [UIColor colorWithRed:0.22 green:0.74 blue:0.97 alpha:0.65].CGColor;
    btn.layer.zPosition = 9999.0;
    [btn addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];
    [btn addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleDrag:)]];
    [hostWindow addSubview:btn];
    self.toggleButton = btn;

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
    UILabel *barTitle = [[UILabel alloc] initWithFrame:CGRectMake(12, 0, 200, 26.0)];
    barTitle.text = @"canxelo";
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
    [cfg.userContentController addScriptMessageHandler:self name:@"canxeloCocBridge"];
    WKWebView *wv = [[WKWebView alloc] initWithFrame:CGRectMake(0, 26.0, pw, ph - 26.0) configuration:cfg];
    wv.opaque = NO;
    wv.backgroundColor = [UIColor clearColor];
    wv.scrollView.backgroundColor = [UIColor clearColor];
    [panel addSubview:wv];
    self.webView = wv;

    [hostWindow addSubview:panel];
    self.panelContainer = panel;

    [self reloadMenu];
    [self appendLog:@"[canxelo] CoC Probe v1 loaded (zero-swizzle boot test)"];
}

- (void)reloadMenu {
    NSURL *fileURL = [self menuFileURL];
    if (fileURL && [[NSFileManager defaultManager] fileExistsAtPath:fileURL.path]) {
        [self.webView loadFileURL:fileURL allowingReadAccessToURL:fileURL.URLByDeletingLastPathComponent];
    } else {
        [self.webView loadHTMLString:kDefaultMenuHTML baseURL:nil];
    }
}

- (void)pushLogsToWebView {
    NSString *joined = [self joinedLogs];
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:@[joined] options:0 error:nil];
    if (!jsonData) return;
    NSString *jsonArr = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
    NSString *js = [NSString stringWithFormat:@"window.setCocLog && window.setCocLog((%@)[0]);", jsonArr];
    [self.webView evaluateJavaScript:js completionHandler:nil];
}

- (void)userContentController:(WKUserContentController *)userContentController
      didReceiveScriptMessage:(WKScriptMessage *)message {
    if (![message.body isKindOfClass:[NSDictionary class]]) return;
    NSDictionary *body = (NSDictionary *)message.body;
    NSString *type = body[@"type"];
    if ([type isEqualToString:@"state"]) {
        NSDictionary *d = body[@"data"];
        if ([d isKindOfClass:[NSDictionary class]]) {
            if ([d[@"comp"] isKindOfClass:[NSString class]]) self.selectedComp = d[@"comp"];
            self.minLoot = [d[@"minLoot"] integerValue];
            self.minDark = [d[@"minDark"] integerValue];
        }
    } else if ([type isEqualToString:@"cmd"]) {
        NSString *name = body[@"name"];
        if ([name isEqualToString:@"probeNow"]) {
            [self runLiveRecon];
        } else if ([name isEqualToString:@"refreshLog"]) {
            [self pushLogsToWebView];
        } else if ([name isEqualToString:@"clearLog"]) {
            @synchronized (self.logLines) { [self.logLines removeAllObjects]; }
            [self pushLogsToWebView];
        } else if ([name isEqualToString:@"copyLog"]) {
            if (self.logLines.count <= 2) [self runLiveRecon];
            [UIPasteboard generalPasteboard].string = [self joinedLogs];
            [self.webView evaluateJavaScript:@"window.onCocCopied && window.onCocCopied();" completionHandler:nil];
        }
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
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    if (self.launchObserver) {
        [nc removeObserver:self.launchObserver];
        self.launchObserver = nil;
    }
    if (self.terminateObserver) {
        [nc removeObserver:self.terminateObserver];
        self.terminateObserver = nil;
    }
    [self.webView.configuration.userContentController removeScriptMessageHandlerForName:@"canxeloCocBridge"];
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
static void canxelo_coc_entry(void) {
    @autoreleasepool {
        CanxeloCocHost *host = [CanxeloCocHost sharedHost];
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        host.launchObserver = [nc addObserverForName:UIApplicationDidFinishLaunchingNotification
                                              object:nil
                                               queue:[NSOperationQueue mainQueue]
                                          usingBlock:^(__unused NSNotification *note) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kAttachDelaySec * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                [[CanxeloCocHost sharedHost] installOverlay];
            });
        }];

        host.terminateObserver = [nc addObserverForName:UIApplicationWillTerminateNotification
                                                 object:nil
                                                  queue:[NSOperationQueue mainQueue]
                                             usingBlock:^(__unused NSNotification *note) {
            [[CanxeloCocHost sharedHost] teardown];
        }];
    }
}
