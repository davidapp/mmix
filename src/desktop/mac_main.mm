//
//  mac_main.mm - Clean-room standalone Cocoa + Apple WKWebView desktop IDE for MMIX Studio.
//  Zero third-party dependencies; embeds web/index.html directly inside the .app binary.
//

#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>

#include "desktop/mmix_rpc.h"

#include <atomic>
#include <string>

extern const unsigned char kMMIXEmbeddedHtml[];
extern const unsigned int kMMIXEmbeddedHtmlLen;

static std::atomic<int32_t> g_workerActive{0};
static std::atomic<int32_t> g_cancelFlag{0};

@interface MMIXAppDelegate : NSObject <NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate>
@property(strong) NSWindow* window;
@property(strong) WKWebView* webView;
@end

@implementation MMIXAppDelegate

- (void)sendReply:(int64_t)reqId json:(const std::string&)resJson err:(const std::string&)errMsg
{
    std::string payload;
    if (errMsg.empty())
    {
        payload = "{\"id\":" + std::to_string(reqId) + ",\"ok\":true,\"r\":" + (resJson.empty() ? "{}" : resJson) + "}";
    }
    else
    {
        payload = "{\"id\":" + std::to_string(reqId) + ",\"ok\":false,\"e\":\"" +
                  MMJson::Esc(errMsg.c_str()).GetStr() + "\"}";
    }
    NSString* js = [NSString stringWithFormat:@"window.__mmixRecv && window.__mmixRecv(%s);", payload.c_str()];
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.webView evaluateJavaScript:js completionHandler:nil];
    });
}

- (void)applicationDidFinishLaunching:(NSNotification*)note
{
    (void)note;
    mmix_rpc::State();

    NSRect frame = NSMakeRect(0, 0, 1360, 860);
    NSWindowStyleMask style = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable |
                              NSWindowStyleMaskResizable | NSWindowStyleMaskFullSizeContentView;
    self.window = [[NSWindow alloc] initWithContentRect:frame styleMask:style backing:NSBackingStoreBuffered defer:NO];
    self.window.title = @"MMIX Studio";
    self.window.titleVisibility = NSWindowTitleHidden;
    self.window.titlebarAppearsTransparent = YES;
    self.window.minSize = NSMakeSize(960, 620);
    self.window.backgroundColor = [NSColor colorWithRed:0.04 green:0.06 blue:0.09 alpha:1.0];
    [self.window center];

    WKWebViewConfiguration* cfg = [[WKWebViewConfiguration alloc] init];
    WKUserContentController* ucc = [[WKUserContentController alloc] init];
    [ucc addScriptMessageHandler:self name:@"mmix"];

    NSString* bootstrap = @"(function(){"
                           "if(window.mmixBridge)return;"
                           "var nid=1,pend={};"
                           "window.__mmixRecv=function(m){"
                           "var p=pend[m.id];if(!p)return;delete pend[m.id];"
                           "if(m.ok)p.resolve(m.r);else p.reject(new Error(m.e||'RPC error'));"
                           "};"
                           "window.mmixBridge={invoke:function(m,a){"
                           "return new Promise(function(res,rej){"
                           "var id=nid++;pend[id]={resolve:res,reject:rej};"
                           "window.webkit.messageHandlers.mmix.postMessage(JSON.stringify({id:id,m:m,a:JSON.stringify(a||{})}));"
                           "});}};"
                           "})();";
    WKUserScript* script = [[WKUserScript alloc] initWithSource:bootstrap
                                                  injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                               forMainFrameOnly:YES];
    [ucc addUserScript:script];
    cfg.userContentController = ucc;

    self.webView = [[WKWebView alloc] initWithFrame:self.window.contentView.bounds configuration:cfg];
    self.webView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    self.webView.navigationDelegate = self;
    [self.window.contentView addSubview:self.webView];

    NSString* html = [[NSString alloc] initWithBytes:kMMIXEmbeddedHtml
                                              length:kMMIXEmbeddedHtmlLen
                                            encoding:NSUTF8StringEncoding];
    [self.webView loadHTMLString:html baseURL:[NSURL URLWithString:@"https://localhost/"]];
    [self.window makeKeyAndOrderFront:nil];
}

- (void)webView:(WKWebView*)webView
    decidePolicyForNavigationAction:(WKNavigationAction*)action
                    decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler
{
    (void)webView;
    NSString* url = action.request.URL.absoluteString;
    if ([url isEqualToString:@"https://localhost/"] || [url isEqualToString:@"about:blank"])
    {
        decisionHandler(WKNavigationActionPolicyAllow);
    }
    else
    {
        decisionHandler(WKNavigationActionPolicyCancel);
    }
}

- (void)userContentController:(WKUserContentController*)ucc didReceiveScriptMessage:(WKScriptMessage*)message
{
    (void)ucc;
    if (![message.body isKindOfClass:[NSString class]]) return;
    std::string raw = [(NSString*)message.body UTF8String];
    MMJsonValue root;
    if (!MMJson::Parse(root, raw.c_str()) || root.type != MMJSON_OBJECT) return;
    int64_t reqId = static_cast<int64_t>(MMJson::ObjNum(&root, "id", 0));
    std::string method = MMJson::ObjStr(&root, "m", "").GetStr();
    std::string argsJson = MMJson::ObjStr(&root, "a", "{}").GetStr();

    if (method == "win.chrome")
    {
        [self sendReply:reqId json:"{\"native\":true}" err:""];
        return;
    }
    if (method == "win.ready" || method == "win.drag")
    {
        [self sendReply:reqId json:"{}" err:""];
        return;
    }
    if (method == "win.min")
    {
        [self.window miniaturize:nil];
        [self sendReply:reqId json:"{}" err:""];
        return;
    }
    if (method == "win.max")
    {
        [self.window zoom:nil];
        [self sendReply:reqId json:"{}" err:""];
        return;
    }
    if (method == "win.close")
    {
        [self.window close];
        [self sendReply:reqId json:"{}" err:""];
        return;
    }
    if (method == "app.openUrl")
    {
        MMString u = MMJson::Str(argsJson.c_str(), "url");
        if (std::strncmp(u.GetStr(), "https://", 8) == 0 || std::strncmp(u.GetStr(), "http://", 7) == 0)
        {
            [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:[NSString stringWithUTF8String:u.GetStr()]]];
            [self sendReply:reqId json:"{}" err:""];
        }
        else
        {
            [self sendReply:reqId json:"" err:"Only http/https URLs allowed"];
        }
        return;
    }
    if (method == "mm.stop")
    {
        g_cancelFlag.store(1, std::memory_order_release);
        [self sendReply:reqId json:"{\"ok\":true}" err:""];
        return;
    }
    if (method == "mm.openFile")
    {
        NSOpenPanel* panel = [NSOpenPanel openPanel];
        if ([panel runModal] != NSModalResponseOK || !panel.URL.path)
        {
            [self sendReply:reqId json:"{\"cancelled\":true}" err:""];
            return;
        }
        MMBuffer buf;
        if (!MMStorage::ReadFileBytes(panel.URL.path.UTF8String, buf, 4 * 1024 * 1024))
        {
            [self sendReply:reqId json:"" err:"Failed to read file"];
            return;
        }
        if (MMObject::IsMmoBinary(buf.GetBuf(), buf.GetSize()))
            MMStore::LoadMmoBytes(buf.GetBuf(), buf.GetSize());
        else
            MMStore::AssembleAndLoad(MMString(reinterpret_cast<const char*>(buf.GetBuf()),
                                              static_cast<int32_t>(buf.GetSize())).GetStr(), false);
        auto& st = mmix_rpc::State();
        std::string j = std::string("{\"cancelled\":false,\"state\":") +
                        MMStore::BuildFullStateJson(st.memBase, st.memLen).GetStr() + "}";
        [self sendReply:reqId json:j err:""];
        return;
    }
    if (method == "mm.exportFile" || method == "mm.exportMmo")
    {
        bool isMmo = (method == "mm.exportMmo");
        NSSavePanel* panel = [NSSavePanel savePanel];
        panel.nameFieldStringValue = isMmo ? @"program.mmo" : @"program.mms";
        if ([panel runModal] != NSModalResponseOK || !panel.URL.path)
        {
            [self sendReply:reqId json:"{\"cancelled\":true}" err:""];
            return;
        }
        if (isMmo)
        {
            MMBuffer mmo;
            if (!MMStore::ExportMmoBytes(mmo) || !MMStorage::WriteBufferAtomic(MMString(panel.URL.path.UTF8String), mmo))
            {
                [self sendReply:reqId json:"" err:"Failed to export .mmo"];
                return;
            }
            [self sendReply:reqId json:("{\"cancelled\":false,\"ok\":true,\"bytes\":" + std::to_string(mmo.GetSize()) + "}") err:""];
        }
        else
        {
            MMString code = MMJson::Str(argsJson.c_str(), "code");
            if (!MMStorage::WriteTextAtomic(MMString(panel.URL.path.UTF8String), code))
            {
                [self sendReply:reqId json:"" err:"Failed to export .mms"];
                return;
            }
            [self sendReply:reqId json:("{\"cancelled\":false,\"ok\":true,\"bytes\":" + std::to_string(code.GetDataLength()) + "}") err:""];
        }
        return;
    }
    if (mmix_rpc::IsAsyncRunMethod(method))
    {
        if (g_workerActive.exchange(1, std::memory_order_acq_rel) != 0)
        {
            [self sendReply:reqId json:"" err:"MMIX VM is already running"];
            return;
        }
        g_cancelFlag.store(0, std::memory_order_release);
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            std::string snap = mmix_rpc::ExecuteRunMethod(method, argsJson.c_str(), &g_cancelFlag);
            g_workerActive.store(0, std::memory_order_release);
            [self sendReply:reqId json:snap err:""];
        });
        return;
    }

    if (g_workerActive.load(std::memory_order_acquire) != 0)
    {
        [self sendReply:reqId json:"" err:"MMIX VM is running"];
        return;
    }
    std::string outJson, outErr;
    if (mmix_rpc::DispatchCore(method, argsJson.c_str(), outJson, outErr))
        [self sendReply:reqId json:outJson err:outErr];
    else
        [self sendReply:reqId json:"" err:("Unknown RPC method: " + method)];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication*)sender
{
    (void)sender;
    return YES;
}

- (void)applicationWillTerminate:(NSNotification*)note
{
    (void)note;
    g_cancelFlag.store(1, std::memory_order_release);
    MMStore::Clear();
}

@end

int main(int argc, const char* argv[])
{
    for (int i = 1; i < argc; ++i)
    {
        if (std::strcmp(argv[i], "--selftest") == 0) return mmix_rpc::RunDesktopSelfTest();
    }
    @autoreleasepool
    {
        NSApplication* app = [NSApplication sharedApplication];
        MMIXAppDelegate* del = [[MMIXAppDelegate alloc] init];
        app.delegate = del;
        [app run];
    }
    return 0;
}
