// C:\Users\xin chao\.gemini\antigravity\scratch\canxele_riorise\src\canxele_loader.m
// Objective-C / canxele_loader.m / iOS 15.6+ / arm64 / target: com.novabits.riorise (RioRise 4.18.4)
// Resident UI stage: attaches after UIApplicationDidFinishLaunchingNotification, zero CydiaSubstrate, zero RWX.

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>

// ============================================================================
// Configuration block (single source of truth)
// ============================================================================
static NSString * const kCanxeleDirName         = @"canxele";
static NSString * const kCanxeleMenuFile        = @"menu.html";
static NSString * const kCanxeleLabel           = @"canxele";
static const NSTimeInterval kAttachDelaySec     = 2.0;    // settle after Flutter/RioGame window init
static const CGFloat kToggleWidth               = 86.0;
static const CGFloat kToggleHeight              = 34.0;
static const CGFloat kPanelWidth                = 260.0;
static const CGFloat kPanelHeight               = 220.0;
static const CGFloat kSafeMargin                = 12.0;

static NSString * const kDefaultMenuHTML =
@"<!doctype html><html><head><meta charset='utf-8'>"
@"<meta name='viewport' content='width=device-width,initial-scale=1,user-scalable=no'>"
@"<style>"
@"*{box-sizing:border-box;margin:0;padding:0;font-family:-apple-system,system-ui,sans-serif;}"
@"body{background:rgba(16,18,24,0.94);color:#eef2ff;padding:16px;display:flex;"
@"flex-direction:column;align-items:center;justify-content:center;min-height:100vh;gap:10px;}"
@"h1{font-size:22px;letter-spacing:1.2px;font-weight:700;color:#7dd3fc;}"
@"p{font-size:12px;color:#94a3b8;text-align:center;}"
@"</style></head><body>"
@"<h1>canxele</h1>"
@"<p>Documents/canxele/menu.html</p>"
@"</body></html>";

// ============================================================================
// Overlay controller (single-stage resident UI + clean reverse path)
// ============================================================================
@interface CanxeleOverlayHost : NSObject
@property (nonatomic, strong) UIButton *toggleButton;
@property (nonatomic, strong) UIView *panelContainer;
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) id launchObserver;
@property (nonatomic, strong) id terminateObserver;
@property (nonatomic, assign) BOOL installed;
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

- (NSURL *)menuFileURL {
    NSArray<NSURL *> *docs = [[NSFileManager defaultManager] URLsForDirectory:NSDocumentDirectory
                                                                    inDomains:NSUserDomainMask];
    NSURL *docRoot = docs.firstObject;
    if (!docRoot) {
        return nil;
    }
    NSURL *dirURL = [docRoot URLByAppendingPathComponent:kCanxeleDirName isDirectory:YES];
    NSError *err = nil;
    [[NSFileManager defaultManager] createDirectoryAtURL:dirURL
                             withIntermediateDirectories:YES
                                              attributes:nil
                                                   error:&err];
    NSURL *fileURL = [dirURL URLByAppendingPathComponent:kCanxeleMenuFile isDirectory:NO];
    if (![[NSFileManager defaultManager] fileExistsAtPath:fileURL.path]) {
        [kDefaultMenuHTML writeToURL:fileURL
                          atomically:YES
                            encoding:NSUTF8StringEncoding
                               error:&err];
    }
    return fileURL;
}

- (UIWindow *)activeKeyWindow {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (scene.activationState != UISceneActivationStateForegroundActive) {
            continue;
        }
        if ([scene isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *ws = (UIWindowScene *)scene;
            for (UIWindow *w in ws.windows) {
                if (w.isKeyWindow && !w.isHidden) {
                    return w;
                }
            }
            if (ws.windows.firstObject) {
                return ws.windows.firstObject;
            }
        }
    }
    return nil;
}

- (void)installOverlay {
    if (self.installed) {
        return;
    }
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
    CGFloat startY = MAX(56.0, hostWindow.safeAreaInsets.top + kSafeMargin);

    // Floating draggable toggle pill ("canxele")
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.frame = CGRectMake(startX, startY, kToggleWidth, kToggleHeight);
    [btn setTitle:kCanxeleLabel forState:UIControlStateNormal];
    [btn setTitleColor:[UIColor colorWithRed:0.49 green:0.83 blue:0.99 alpha:1.0]
              forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont boldSystemFontOfSize:13.0];
    btn.backgroundColor = [UIColor colorWithRed:0.07 green:0.08 blue:0.12 alpha:0.90];
    btn.layer.cornerRadius = kToggleHeight / 2.0;
    btn.layer.borderWidth = 1.0;
    btn.layer.borderColor = [UIColor colorWithRed:0.49 green:0.83 blue:0.99 alpha:0.55].CGColor;
    btn.layer.zPosition = 9999.0;
    [btn addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self
                                                                          action:@selector(handleDrag:)];
    [btn addGestureRecognizer:pan];
    [hostWindow addSubview:btn];
    self.toggleButton = btn;

    // Expandable panel container
    CGFloat px = MAX(kSafeMargin, (bounds.size.width - kPanelWidth) / 2.0);
    CGFloat py = MAX(64.0, (bounds.size.height - kPanelHeight) / 2.0);
    UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(px, py, kPanelWidth, kPanelHeight)];
    panel.backgroundColor = [UIColor colorWithRed:0.06 green:0.07 blue:0.10 alpha:0.95];
    panel.layer.cornerRadius = 14.0;
    panel.layer.borderWidth = 1.0;
    panel.layer.borderColor = [UIColor colorWithRed:0.49 green:0.83 blue:0.99 alpha:0.45].CGColor;
    panel.clipsToBounds = YES;
    panel.hidden = YES;
    panel.layer.zPosition = 9998.0;

    // Header bar with title + Reload + Close
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kPanelWidth, 34.0)];
    header.backgroundColor = [UIColor colorWithRed:0.10 green:0.12 blue:0.18 alpha:1.0];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(12, 0, 120, 34.0)];
    title.text = kCanxeleLabel;
    title.textColor = [UIColor whiteColor];
    title.font = [UIFont boldSystemFontOfSize:13.0];
    [header addSubview:title];

    UIButton *reloadBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    reloadBtn.frame = CGRectMake(kPanelWidth - 96.0, 4.0, 52.0, 26.0);
    [reloadBtn setTitle:@"Reload" forState:UIControlStateNormal];
    [reloadBtn setTitleColor:[UIColor colorWithRed:0.49 green:0.83 blue:0.99 alpha:1.0]
                    forState:UIControlStateNormal];
    reloadBtn.titleLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightSemibold];
    [reloadBtn addTarget:self action:@selector(reloadMenu) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:reloadBtn];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(kPanelWidth - 38.0, 4.0, 30.0, 26.0);
    [closeBtn setTitle:@"X" forState:UIControlStateNormal];
    [closeBtn setTitleColor:[UIColor colorWithRed:0.97 green:0.44 blue:0.44 alpha:1.0]
                   forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:12.0];
    [closeBtn addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:closeBtn];

    UIPanGestureRecognizer *panelPan = [[UIPanGestureRecognizer alloc] initWithTarget:self
                                                                               action:@selector(handlePanelDrag:)];
    [header addGestureRecognizer:panelPan];
    [panel addSubview:header];

    // WKWebView body loading Documents/canxele/menu.html
    WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
    WKWebView *wv = [[WKWebView alloc] initWithFrame:CGRectMake(0, 34.0, kPanelWidth, kPanelHeight - 34.0)
                                       configuration:cfg];
    wv.opaque = NO;
    wv.backgroundColor = [UIColor clearColor];
    wv.scrollView.backgroundColor = [UIColor clearColor];
    [panel addSubview:wv];
    self.webView = wv;

    [hostWindow addSubview:panel];
    self.panelContainer = panel;

    [self reloadMenu];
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
    if (!self.panelContainer) {
        return;
    }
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

// Reverse path: deregister observers and tear down views cleanly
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
    [self.webView stopLoading];
    [self.panelContainer removeFromSuperview];
    [self.toggleButton removeFromSuperview];
    self.webView = nil;
    self.panelContainer = nil;
    self.toggleButton = nil;
    self.installed = NO;
}

@end

// ============================================================================
// Entry: constructor registers lifecycle observers only (never touches UIKit here)
// ============================================================================
__attribute__((constructor))
static void canxele_entry(void) {
    @autoreleasepool {
        CanxeleOverlayHost *host = [CanxeleOverlayHost sharedHost];
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];

        host.launchObserver = [nc addObserverForName:UIApplicationDidFinishLaunchingNotification
                                              object:nil
                                               queue:[NSOperationQueue mainQueue]
                                          usingBlock:^(__unused NSNotification *note) {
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
