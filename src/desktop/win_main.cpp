//
//  win_main.cpp - Clean-room standalone Win32 + Microsoft WebView2 desktop IDE for MMIX Studio.
//  Zero external GUI framework dependencies; embeds web/index.html directly inside the executable.
//

#ifndef UNICODE
#define UNICODE
#endif
#ifndef _UNICODE
#define _UNICODE
#endif
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#include <commdlg.h>
#include <dwmapi.h>
#include <objbase.h>
#include <shellapi.h>
#include <shlobj.h>
#include <shlwapi.h>
#include <wrl.h>
#include "WebView2.h"

#include "desktop/mmix_rpc.h"

#include <atomic>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

using Microsoft::WRL::Callback;
using Microsoft::WRL::ComPtr;

extern const unsigned char kMMIXEmbeddedHtml[];
extern const unsigned int kMMIXEmbeddedHtmlLen;

namespace
{

constexpr UINT WM_MMIX_RPC_DONE = WM_APP + 101;
constexpr UINT_PTR TIMER_MMIX_SHOT = 9001;
constexpr const wchar_t* kVirtualOrigin = L"https://localhost/";

struct AsyncResult
{
    int64_t reqId = 0;
    std::string json;
    std::string err;
};

HWND g_hwnd = nullptr;
std::wstring g_shotPath;
ComPtr<ICoreWebView2Environment> g_env;
ComPtr<ICoreWebView2Controller> g_controller;
ComPtr<ICoreWebView2> g_webview;

std::atomic<int32_t> g_workerActive{0};
std::atomic<int32_t> g_cancelFlag{0};
std::mutex g_asyncMutex;
std::vector<AsyncResult> g_completed;
std::thread g_worker;

std::wstring Utf8ToWide(const std::string& s)
{
    if (s.empty()) return L"";
    int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), static_cast<int>(s.size()), nullptr, 0);
    if (n <= 0) return L"";
    std::wstring w(static_cast<size_t>(n), L'\0');
    MultiByteToWideChar(CP_UTF8, 0, s.data(), static_cast<int>(s.size()), w.data(), n);
    return w;
}

std::string WideToUtf8(const wchar_t* w)
{
    if (!w || !w[0]) return "";
    int n = WideCharToMultiByte(CP_UTF8, 0, w, -1, nullptr, 0, nullptr, nullptr);
    if (n <= 1) return "";
    std::string s(static_cast<size_t>(n - 1), '\0');
    WideCharToMultiByte(CP_UTF8, 0, w, -1, s.data(), n, nullptr, nullptr);
    return s;
}

void SendReply(int64_t reqId, const std::string& resultJson, const std::string& errMsg)
{
    if (!g_webview) return;
    std::string msg;
    if (errMsg.empty())
    {
        msg = "{\"id\":" + std::to_string(reqId) + ",\"ok\":true,\"r\":" + (resultJson.empty() ? "{}" : resultJson) + "}";
    }
    else
    {
        msg = "{\"id\":" + std::to_string(reqId) + ",\"ok\":false,\"e\":\"" + MMJson::Esc(errMsg.c_str()).GetStr() + "\"}";
    }
    std::wstring wmsg = Utf8ToWide(msg);
    g_webview->PostWebMessageAsJson(wmsg.c_str());
}

void ResizeWebView()
{
    if (!g_controller || !g_hwnd) return;
    RECT rc{};
    GetClientRect(g_hwnd, &rc);
    g_controller->put_Bounds(rc);
}

std::wstring ShowOpenDialog(HWND owner)
{
    wchar_t fileBuf[4096] = {};
    OPENFILENAMEW ofn{};
    ofn.lStructSize = sizeof(ofn);
    ofn.hwndOwner = owner;
    ofn.lpstrFilter = L"MMIX Source & Object (*.mms;*.mmo)\0*.mms;*.mmo;*.mmix;*.txt\0All Files (*.*)\0*.*\0";
    ofn.lpstrFile = fileBuf;
    ofn.nMaxFile = static_cast<DWORD>(sizeof(fileBuf) / sizeof(fileBuf[0]));
    ofn.lpstrTitle = L"Open MMIX Source (.mms) or Object (.mmo)";
    ofn.Flags = OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST | OFN_NOCHANGEDIR;
    return GetOpenFileNameW(&ofn) ? std::wstring(fileBuf) : std::wstring();
}

std::wstring ShowSaveDialog(HWND owner, const wchar_t* title, const wchar_t* filter, const wchar_t* defName,
                            const wchar_t* defExt)
{
    wchar_t fileBuf[4096] = {};
    if (defName) wcsncpy_s(fileBuf, defName, _TRUNCATE);
    OPENFILENAMEW ofn{};
    ofn.lStructSize = sizeof(ofn);
    ofn.hwndOwner = owner;
    ofn.lpstrFilter = filter;
    ofn.lpstrFile = fileBuf;
    ofn.nMaxFile = static_cast<DWORD>(sizeof(fileBuf) / sizeof(fileBuf[0]));
    ofn.lpstrTitle = title;
    ofn.lpstrDefExt = defExt;
    ofn.Flags = OFN_OVERWRITEPROMPT | OFN_PATHMUSTEXIST | OFN_NOCHANGEDIR;
    return GetSaveFileNameW(&ofn) ? std::wstring(fileBuf) : std::wstring();
}

void HandleRpcMessage(const std::string& rawJson)
{
    MMJsonValue root;
    if (!MMJson::Parse(root, rawJson.c_str()) || root.type != MMJSON_OBJECT) return;
    int64_t reqId = static_cast<int64_t>(MMJson::ObjNum(&root, "id", 0));
    std::string method = MMJson::ObjStr(&root, "m", "").GetStr();
    std::string argsJson = MMJson::ObjStr(&root, "a", "{}").GetStr();

    // Window & shell commands
    if (method == "win.chrome")
    {
        SendReply(reqId, "{\"native\":false}", "");
        return;
    }
    if (method == "win.ready")
    {
        if (g_hwnd && !IsWindowVisible(g_hwnd)) ShowWindow(g_hwnd, SW_SHOW);
        SendReply(reqId, "{}", "");
        return;
    }
    if (method == "win.min")
    {
        if (g_hwnd) ShowWindow(g_hwnd, SW_MINIMIZE);
        SendReply(reqId, "{}", "");
        return;
    }
    if (method == "win.max")
    {
        if (g_hwnd) ShowWindow(g_hwnd, IsZoomed(g_hwnd) ? SW_RESTORE : SW_MAXIMIZE);
        SendReply(reqId, "{}", "");
        return;
    }
    if (method == "win.close")
    {
        if (g_hwnd) PostMessageW(g_hwnd, WM_CLOSE, 0, 0);
        SendReply(reqId, "{}", "");
        return;
    }
    if (method == "win.drag")
    {
        int edge = static_cast<int>(MMJson::Int(argsJson.c_str(), "edge", 0));
        WPARAM ht = HTCAPTION;
        switch (edge)
        {
            case 1: ht = HTLEFT; break;
            case 2: ht = HTRIGHT; break;
            case 3: ht = HTTOP; break;
            case 4: ht = HTTOPLEFT; break;
            case 5: ht = HTTOPRIGHT; break;
            case 6: ht = HTBOTTOM; break;
            case 7: ht = HTBOTTOMLEFT; break;
            case 8: ht = HTBOTTOMRIGHT; break;
            default: ht = HTCAPTION; break;
        }
        if (g_hwnd)
        {
            ReleaseCapture();
            PostMessageW(g_hwnd, WM_NCLBUTTONDOWN, ht, 0);
        }
        SendReply(reqId, "{}", "");
        return;
    }
    if (method == "app.openUrl")
    {
        MMString url = MMJson::Str(argsJson.c_str(), "url");
        const char* u = url.GetStr();
        if (std::strncmp(u, "https://", 8) == 0 || std::strncmp(u, "http://", 7) == 0)
        {
            std::wstring wu = Utf8ToWide(u);
            ShellExecuteW(g_hwnd, L"open", wu.c_str(), nullptr, nullptr, SW_SHOWNORMAL);
            SendReply(reqId, "{}", "");
        }
        else
        {
            SendReply(reqId, "", "Only http/https URLs are allowed");
        }
        return;
    }
    if (method == "mm.stop")
    {
        g_cancelFlag.store(1, std::memory_order_release);
        SendReply(reqId, "{\"ok\":true}", "");
        return;
    }

    // Native file dialogs
    if (method == "mm.openFile")
    {
        if (g_workerActive.load(std::memory_order_acquire) != 0)
        {
            SendReply(reqId, "", "MMIX VM is running");
            return;
        }
        std::wstring path = ShowOpenDialog(g_hwnd);
        if (path.empty())
        {
            SendReply(reqId, "{\"cancelled\":true}", "");
            return;
        }
        std::string u8 = WideToUtf8(path.c_str());
        MMBuffer rawBuf;
        if (!MMStorage::ReadFileBytes(u8.c_str(), rawBuf, 4 * 1024 * 1024))
        {
            SendReply(reqId, "", "Failed to read selected file");
            return;
        }
        if (MMObject::IsMmoBinary(rawBuf.GetBuf(), rawBuf.GetSize()))
        {
            if (!MMStore::LoadMmoBytes(rawBuf.GetBuf(), rawBuf.GetSize()))
            {
                SendReply(reqId, "", "Failed to parse .mmo binary");
                return;
            }
        }
        else
        {
            MMString content(reinterpret_cast<const char*>(rawBuf.GetBuf()), static_cast<int32_t>(rawBuf.GetSize()));
            MMStore::AssembleAndLoad(content.GetStr(), false);
        }
        auto& st = mmix_rpc::State();
        std::string j = std::string("{\"cancelled\":false,\"state\":") +
                        MMStore::BuildFullStateJson(st.memBase, st.memLen).GetStr() + "}";
        SendReply(reqId, j, "");
        return;
    }
    if (method == "mm.exportFile")
    {
        std::wstring path = ShowSaveDialog(g_hwnd, L"Export MMIXAL Source",
                                           L"MMIXAL Source (*.mms)\0*.mms\0All Files (*.*)\0*.*\0", L"program.mms",
                                           L"mms");
        if (path.empty())
        {
            SendReply(reqId, "{\"cancelled\":true}", "");
            return;
        }
        MMString code = MMJson::Str(argsJson.c_str(), "code");
        std::string u8 = WideToUtf8(path.c_str());
        if (!MMStorage::WriteTextAtomic(MMString(u8), code))
        {
            SendReply(reqId, "", "Failed to write .mms file");
            return;
        }
        SendReply(reqId, "{\"cancelled\":false,\"ok\":true,\"bytes\":" + std::to_string(code.GetDataLength()) + "}",
                  "");
        return;
    }
    if (method == "mm.exportMmo")
    {
        MMBuffer mmoBuf;
        if (!MMStore::ExportMmoBytes(mmoBuf))
        {
            SendReply(reqId, "", "Assemble a valid program before exporting .mmo");
            return;
        }
        std::wstring path = ShowSaveDialog(g_hwnd, L"Export Knuth .mmo Object",
                                           L"MMIX Object Binary (*.mmo)\0*.mmo\0All Files (*.*)\0*.*\0", L"program.mmo",
                                           L"mmo");
        if (path.empty())
        {
            SendReply(reqId, "{\"cancelled\":true}", "");
            return;
        }
        std::string u8 = WideToUtf8(path.c_str());
        if (!MMStorage::WriteBufferAtomic(MMString(u8), mmoBuf))
        {
            SendReply(reqId, "", "Failed to write .mmo file");
            return;
        }
        SendReply(reqId, "{\"cancelled\":false,\"ok\":true,\"bytes\":" + std::to_string(mmoBuf.GetSize()) + "}", "");
        return;
    }

    // Async execution on worker thread so UI stays 100% responsive
    if (mmix_rpc::IsAsyncRunMethod(method))
    {
        if (g_workerActive.exchange(1, std::memory_order_acq_rel) != 0)
        {
            SendReply(reqId, "", "MMIX VM is already running");
            return;
        }
        if (g_worker.joinable()) g_worker.join();
        g_cancelFlag.store(0, std::memory_order_release);
        g_worker = std::thread([reqId, method, argsJson]() {
            std::string snap = mmix_rpc::ExecuteRunMethod(method, argsJson.c_str(), &g_cancelFlag);
            {
                std::lock_guard<std::mutex> lk(g_asyncMutex);
                g_completed.push_back(AsyncResult{reqId, std::move(snap), ""});
            }
            g_workerActive.store(0, std::memory_order_release);
            if (g_hwnd) PostMessageW(g_hwnd, WM_MMIX_RPC_DONE, 0, 0);
        });
        return;
    }

    if (g_workerActive.load(std::memory_order_acquire) != 0)
    {
        SendReply(reqId, "", "MMIX VM is running");
        return;
    }

    std::string outJson, outErr;
    if (mmix_rpc::DispatchCore(method, argsJson.c_str(), outJson, outErr))
    {
        SendReply(reqId, outJson, outErr);
    }
    else
    {
        SendReply(reqId, "", "Unknown RPC method: " + method);
    }
}

void InitWebView(HWND hwnd)
{
    wchar_t tempPath[MAX_PATH] = {};
    GetTempPathW(MAX_PATH, tempPath);
    std::wstring userDataDir = std::wstring(tempPath) + L"MMIXStudio_WebView2";

    HRESULT hr = CreateCoreWebView2EnvironmentWithOptions(
        nullptr, userDataDir.c_str(), nullptr,
        Callback<ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler>(
            [hwnd](HRESULT res, ICoreWebView2Environment* env) -> HRESULT {
                if (FAILED(res) || !env)
                {
                    MessageBoxW(hwnd, L"Microsoft Edge WebView2 Runtime is required to run MMIX Studio.",
                                L"MMIX Studio", MB_ICONERROR);
                    PostQuitMessage(1);
                    return S_OK;
                }
                g_env = env;
                env->CreateCoreWebView2Controller(
                    hwnd, Callback<ICoreWebView2CreateCoreWebView2ControllerCompletedHandler>(
                              [hwnd](HRESULT cres, ICoreWebView2Controller* ctrl) -> HRESULT {
                                  if (FAILED(cres) || !ctrl) return S_OK;
                                  g_controller = ctrl;
                                  ctrl->get_CoreWebView2(&g_webview);
                                  ResizeWebView();

                                  ComPtr<ICoreWebView2Settings> settings;
                                  if (SUCCEEDED(g_webview->get_Settings(&settings)) && settings)
                                  {
                                      settings->put_AreDefaultContextMenusEnabled(TRUE);
                                      settings->put_IsStatusBarEnabled(FALSE);
                                  }

                                  // Inject clean window.mmixBridge.invoke(method, params) shim before page scripts run
                                  static const wchar_t* kBridgeBootstrap = LR"JS(
(function() {
  if (window.mmixBridge) return;
  var nextId = 1;
  var pending = {};
  window.chrome.webview.addEventListener("message", function(ev) {
    var msg = ev.data;
    if (typeof msg === "string") { try { msg = JSON.parse(msg); } catch (e) { return; } }
    if (!msg || !msg.id) return;
    var p = pending[msg.id];
    if (!p) return;
    delete pending[msg.id];
    if (msg.ok) p.resolve(msg.r);
    else p.reject(new Error(msg.e || "RPC failed"));
  });
  window.mmixBridge = {
    invoke: function(method, params) {
      return new Promise(function(resolve, reject) {
        var id = nextId++;
        pending[id] = { resolve: resolve, reject: reject };
        window.chrome.webview.postMessage(JSON.stringify({
          id: id, m: method, a: JSON.stringify(params || {})
        }));
      });
    }
  };
})();
)JS";
                                  g_webview->AddScriptToExecuteOnDocumentCreated(kBridgeBootstrap, nullptr);

                                  // Lock navigation strictly to our in-memory virtual origin
                                  EventRegistrationToken navTok{};
                                  g_webview->add_NavigationStarting(
                                      Callback<ICoreWebView2NavigationStartingEventHandler>(
                                          [](ICoreWebView2*, ICoreWebView2NavigationStartingEventArgs* args) -> HRESULT {
                                              LPWSTR wurl = nullptr;
                                              if (SUCCEEDED(args->get_Uri(&wurl)) && wurl)
                                              {
                                                  bool ok = (wcscmp(wurl, kVirtualOrigin) == 0 ||
                                                             wcscmp(wurl, L"about:blank") == 0);
                                                  CoTaskMemFree(wurl);
                                                  if (!ok) args->put_Cancel(TRUE);
                                              }
                                              return S_OK;
                                          })
                                          .Get(),
                                      &navTok);

                                  // Serve compiled-in index.html at https://localhost/ (zero disk files, Secure Context!)
                                  g_webview->AddWebResourceRequestedFilter(L"https://localhost/*",
                                                                           COREWEBVIEW2_WEB_RESOURCE_CONTEXT_ALL);
                                  EventRegistrationToken resTok{};
                                  g_webview->add_WebResourceRequested(
                                      Callback<ICoreWebView2WebResourceRequestedEventHandler>(
                                          [](ICoreWebView2*, ICoreWebView2WebResourceRequestedEventArgs* args)
                                              -> HRESULT {
                                              ComPtr<ICoreWebView2WebResourceRequest> req;
                                              if (FAILED(args->get_Request(&req)) || !req) return S_OK;
                                              LPWSTR wuri = nullptr;
                                              req->get_Uri(&wuri);
                                              bool match = (wuri && wcscmp(wuri, kVirtualOrigin) == 0);
                                              if (wuri) CoTaskMemFree(wuri);
                                              if (!match || !g_env) return S_OK;

                                              ComPtr<IStream> st;
                                              if (SUCCEEDED(CreateStreamOnHGlobal(nullptr, TRUE, &st)) && st)
                                              {
                                                  ULONG written = 0;
                                                  st->Write(kMMIXEmbeddedHtml, kMMIXEmbeddedHtmlLen, &written);
                                                  LARGE_INTEGER zero{};
                                                  st->Seek(zero, STREAM_SEEK_SET, nullptr);
                                                  ComPtr<ICoreWebView2WebResourceResponse> resp;
                                                  if (SUCCEEDED(g_env->CreateWebResourceResponse(
                                                          st.Get(), 200, L"OK",
                                                          L"Content-Type: text/html; charset=utf-8\r\nCache-Control: no-store",
                                                          &resp)) &&
                                                      resp)
                                                  {
                                                      args->put_Response(resp.Get());
                                                  }
                                              }
                                              return S_OK;
                                          })
                                          .Get(),
                                      &resTok);

                                  // Receive JS -> C++ JSON-RPC messages
                                  EventRegistrationToken msgTok{};
                                  g_webview->add_WebMessageReceived(
                                      Callback<ICoreWebView2WebMessageReceivedEventHandler>(
                                          [](ICoreWebView2*, ICoreWebView2WebMessageReceivedEventArgs* args) -> HRESULT {
                                              LPWSTR wmsg = nullptr;
                                              if (SUCCEEDED(args->TryGetWebMessageAsString(&wmsg)) && wmsg)
                                              {
                                                  std::string u8 = WideToUtf8(wmsg);
                                                  CoTaskMemFree(wmsg);
                                                  HandleRpcMessage(u8);
                                              }
                                              return S_OK;
                                          })
                                          .Get(),
                                      &msgTok);

                                  g_webview->Navigate(kVirtualOrigin);
                                  if (!g_shotPath.empty())
                                  {
                                      SetTimer(hwnd, TIMER_MMIX_SHOT, 1800, nullptr);
                                  }
                                  return S_OK;
                              })
                              .Get());
                return S_OK;
            })
            .Get());
    if (FAILED(hr))
    {
        MessageBoxW(hwnd, L"Failed to initialize Microsoft Edge WebView2.", L"MMIX Studio", MB_ICONERROR);
        PostQuitMessage(1);
    }
}

LRESULT CALLBACK WndProc(HWND hwnd, UINT msg, WPARAM wParam, LPARAM lParam)
{
    switch (msg)
    {
        case WM_NCCALCSIZE:
            if (wParam == TRUE) return 0;
            break;
        case WM_SIZE:
            ResizeWebView();
            return 0;
        case WM_GETMINMAXINFO:
        {
            UINT dpi = GetDpiForWindow(hwnd);
            if (dpi < 96) dpi = 96;
            auto* mmi = reinterpret_cast<MINMAXINFO*>(lParam);
            mmi->ptMinTrackSize.x = MulDiv(960, static_cast<int>(dpi), 96);
            mmi->ptMinTrackSize.y = MulDiv(620, static_cast<int>(dpi), 96);
            return 0;
        }
        case WM_TIMER:
            if (wParam == TIMER_MMIX_SHOT)
            {
                KillTimer(hwnd, TIMER_MMIX_SHOT);
                if (g_webview && !g_shotPath.empty())
                {
                    ComPtr<IStream> st;
                    if (SUCCEEDED(SHCreateStreamOnFileW(g_shotPath.c_str(), STGM_CREATE | STGM_WRITE, &st)) && st)
                    {
                        g_webview->CapturePreview(
                            COREWEBVIEW2_CAPTURE_PREVIEW_IMAGE_FORMAT_PNG, st.Get(),
                            Callback<ICoreWebView2CapturePreviewCompletedHandler>([hwnd](HRESULT) -> HRESULT {
                                PostMessageW(hwnd, WM_CLOSE, 0, 0);
                                return S_OK;
                            }).Get());
                        return 0;
                    }
                }
                PostMessageW(hwnd, WM_CLOSE, 0, 0);
                return 0;
            }
            break;
        case WM_MMIX_RPC_DONE:
        {
            std::vector<AsyncResult> batch;
            {
                std::lock_guard<std::mutex> lk(g_asyncMutex);
                batch.swap(g_completed);
            }
            for (const auto& r : batch) SendReply(r.reqId, r.json, r.err);
            return 0;
        }
        case WM_CLOSE:
            g_cancelFlag.store(1, std::memory_order_release);
            if (g_worker.joinable()) g_worker.join();
            DestroyWindow(hwnd);
            return 0;
        case WM_DESTROY:
            if (g_controller)
            {
                g_controller->Close();
                g_controller.Reset();
            }
            g_webview.Reset();
            g_env.Reset();
            MMStore::Clear();
            PostQuitMessage(0);
            return 0;
    }
    return DefWindowProcW(hwnd, msg, wParam, lParam);
}

}  // namespace

int WINAPI wWinMain(HINSTANCE hInst, HINSTANCE, PWSTR lpCmdLine, int)
{
    if (lpCmdLine && wcsstr(lpCmdLine, L"--selftest") != nullptr)
    {
        return mmix_rpc::RunDesktopSelfTest();
    }
    int argc = 0;
    LPWSTR* argv = CommandLineToArgvW(GetCommandLineW(), &argc);
    if (argv)
    {
        for (int i = 1; i + 1 < argc; ++i)
        {
            if (wcscmp(argv[i], L"--shot") == 0)
            {
                g_shotPath = argv[i + 1];
                break;
            }
        }
        LocalFree(argv);
    }

    SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
    CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

    WNDCLASSEXW wc{};
    wc.cbSize = sizeof(wc);
    wc.lpfnWndProc = WndProc;
    wc.hInstance = hInst;
    wc.hCursor = LoadCursorW(nullptr, IDC_ARROW);
    wc.hbrBackground = CreateSolidBrush(RGB(10, 15, 24));
    wc.lpszClassName = L"MMIXStudioWindow";
    RegisterClassExW(&wc);

    UINT sysDpi = GetDpiForSystem();
    if (sysDpi < 96) sysDpi = 96;
    int sw = GetSystemMetrics(SM_CXSCREEN);
    int sh = GetSystemMetrics(SM_CYSCREEN);
    int w = MulDiv(1360, static_cast<int>(sysDpi), 96);
    int h = MulDiv(860, static_cast<int>(sysDpi), 96);
    if (w > sw - 40) w = sw - 40;
    if (h > sh - 60) h = sh - 60;
    g_hwnd = CreateWindowExW(0, wc.lpszClassName, L"MMIX Studio",
                             WS_POPUP | WS_THICKFRAME | WS_MINIMIZEBOX | WS_MAXIMIZEBOX | WS_SYSMENU,
                             (sw - w) / 2, (sh - h) / 2, w, h, nullptr, nullptr, hInst, nullptr);
    if (!g_hwnd)
    {
        CoUninitialize();
        return 1;
    }

    BOOL dark = TRUE;
    DwmSetWindowAttribute(g_hwnd, 20 /* DWMWA_USE_IMMERSIVE_DARK_MODE */, &dark, sizeof(dark));

    mmix_rpc::State();
    InitWebView(g_hwnd);
    ShowWindow(g_hwnd, SW_SHOW);
    UpdateWindow(g_hwnd);

    MSG msg{};
    while (GetMessageW(&msg, nullptr, 0, 0) > 0)
    {
        TranslateMessage(&msg);
        DispatchMessageW(&msg);
    }

    CoUninitialize();
    return static_cast<int>(msg.wParam);
}
