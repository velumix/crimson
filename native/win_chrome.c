/*
 * Native Windows 10/11 borderless integrated titlebar, taskbar icon, system tray,
 * and /SUBSYSTEM:WINDOWS console-attachment bridge for Crimson.
 *
 * - Removes the duplicate OS titlebar via WM_NCCALCSIZE while preserving Windows 11
 *   rounded corners, DWM shadow, Aero Snap, resize edges, and double-click maximize.
 * - Lives in the Windows notification tray (Shell_NotifyIconW): left-click toggles
 *   show/restore/hide, right-click opens a native menu (Show/Hide, New Agent Tab,
 *   New crsh Shell Tab, Quit Crimson), and clicking window X hides to tray without
 *   killing active sessions.
 * - Runs with /SUBSYSTEM:WINDOWS so launching Crimson never spawns a background
 *   console window; CLI/TUI/ConPTY sub-modes cleanly attach to a parent console or ConPTY.
 */

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <windowsx.h>
#include <dwmapi.h>
#include <commctrl.h>
#include <shellapi.h>
#include <stdio.h>
#include <stdint.h>
#include <stddef.h>
#include <string.h>

#include "crimson_logo_data.h"

#ifndef DWMWA_USE_IMMUTABLE_DARK_MODE
#define DWMWA_USE_IMMUTABLE_DARK_MODE 20
#endif
#ifndef DWMWA_WINDOW_CORNER_PREFERENCE
#define DWMWA_WINDOW_CORNER_PREFERENCE 33
#endif
#ifndef DWMWA_BORDER_COLOR
#define DWMWA_BORDER_COLOR 34
#endif
#ifndef DWMWCP_ROUND
#define DWMWCP_ROUND 2
#endif

static const UINT_PTR CRIMSON_SUBCLASS_ID = 0xC121504Eu;

#define WM_CRIMSON_TRAY   (WM_APP + 0x51)
#define CRIMSON_TRAY_ID   1u
#define ID_TRAY_TOGGLE    1001u
#define ID_TRAY_NEW_AGENT 1002u
#define ID_TRAY_NEW_SHELL 1003u
#define ID_TRAY_QUIT      1004u

static HWND g_hwnd = NULL;
static float g_caption_h_pt = 40.0f;
static float g_left_w_pt = 320.0f;
static float g_right_w_pt = 360.0f;
static HICON g_icon_big = NULL;
static HICON g_icon_small = NULL;
static int g_owns_big = 0;
static int g_owns_small = 0;
static uint32_t g_is_shell = 0u;
static int g_tray_added = 0;
static int g_allow_close = 0;
static uint32_t g_pending_tray_cmd = 0u;
static uint32_t g_pending_gesture = 0u;
static uint64_t g_last_zoom_dist = 0u;
static UINT g_msg_taskbar_created = 0u;

#ifndef WM_GESTURE
#define WM_GESTURE 0x0119
#endif
#ifndef GID_ZOOM
#define GID_ZOOM 3
#endif
#ifndef GF_BEGIN
#define GF_BEGIN 0x00000001
#endif
#ifndef APPCOMMAND_BROWSER_BACKWARD
#define APPCOMMAND_BROWSER_BACKWARD 1
#endif
#ifndef APPCOMMAND_BROWSER_FORWARD
#define APPCOMMAND_BROWSER_FORWARD 2
#endif

typedef struct {
    UINT cbSize;
    DWORD dwFlags;
    DWORD dwID;
    HWND hwndTarget;
    POINTS ptsLocation;
    DWORD dwInstanceID;
    DWORD dwSequenceID;
    ULONGLONG ullArguments;
    UINT cbExtraArgs;
} CRIMSON_GESTUREINFO;

typedef BOOL (WINAPI *GetGestureInfoFn)(HANDLE, CRIMSON_GESTUREINFO *);
typedef BOOL (WINAPI *CloseGestureInfoHandleFn)(HANDLE);

typedef UINT (WINAPI *GetDpiForWindowFn)(HWND);

static float get_window_scale(HWND hwnd) {
    HMODULE u32 = GetModuleHandleW(L"user32.dll");
    if (u32) {
        GetDpiForWindowFn fn = (GetDpiForWindowFn)GetProcAddress(u32, "GetDpiForWindow");
        if (fn) {
            UINT dpi = fn(hwnd);
            if (dpi >= 48 && dpi <= 960) {
                return (float)dpi / 96.0f;
            }
        }
    }
    HDC dc = GetDC(hwnd);
    if (dc) {
        int dpi = GetDeviceCaps(dc, LOGPIXELSX);
        ReleaseDC(hwnd, dc);
        if (dpi >= 48 && dpi <= 960) {
            return (float)dpi / 96.0f;
        }
    }
    return 1.0f;
}

static HICON create_hicon_from_rgba(const unsigned char *rgba, int dim) {
    BITMAPV5HEADER bi;
    memset(&bi, 0, sizeof(bi));
    bi.bV5Size = sizeof(BITMAPV5HEADER);
    bi.bV5Width = dim;
    bi.bV5Height = -dim; /* top-down DIB */
    bi.bV5Planes = 1;
    bi.bV5BitCount = 32;
    bi.bV5Compression = BI_BITFIELDS;
    bi.bV5RedMask   = 0x00FF0000u;
    bi.bV5GreenMask = 0x0000FF00u;
    bi.bV5BlueMask  = 0x000000FFu;
    bi.bV5AlphaMask = 0xFF000000u;

    void *bits = NULL;
    HDC hdc = GetDC(NULL);
    HBITMAP hColor = CreateDIBSection(hdc, (BITMAPINFO *)&bi, DIB_RGB_COLORS, &bits, NULL, 0);
    ReleaseDC(NULL, hdc);
    if (!hColor || !bits) {
        if (hColor) DeleteObject(hColor);
        return NULL;
    }

    unsigned char *dst = (unsigned char *)bits;
    int px_count = dim * dim;
    for (int i = 0; i < px_count; i++) {
        unsigned char r = rgba[i * 4 + 0];
        unsigned char g = rgba[i * 4 + 1];
        unsigned char b = rgba[i * 4 + 2];
        unsigned char a = rgba[i * 4 + 3];
        dst[i * 4 + 0] = b;
        dst[i * 4 + 1] = g;
        dst[i * 4 + 2] = r;
        dst[i * 4 + 3] = a;
    }

    HBITMAP hMask = CreateBitmap(dim, dim, 1, 1, NULL);
    ICONINFO ii;
    memset(&ii, 0, sizeof(ii));
    ii.fIcon = TRUE;
    ii.hbmMask = hMask;
    ii.hbmColor = hColor;
    HICON hIcon = CreateIconIndirect(&ii);

    if (hMask) DeleteObject(hMask);
    DeleteObject(hColor);
    return hIcon;
}

static void release_owned_icons(void) {
    if (g_owns_big && g_icon_big) {
        DestroyIcon(g_icon_big);
    }
    if (g_owns_small && g_icon_small && g_icon_small != g_icon_big) {
        DestroyIcon(g_icon_small);
    }
    g_owns_big = 0;
    g_owns_small = 0;
    g_icon_big = NULL;
    g_icon_small = NULL;
}

static void apply_window_icons(HWND hwnd, uint32_t is_shell) {
    release_owned_icons();

    HMODULE self = GetModuleHandleW(NULL);
    HICON big_ic = (HICON)LoadImageW(
        self, MAKEINTRESOURCEW(1), IMAGE_ICON,
        GetSystemMetrics(SM_CXICON), GetSystemMetrics(SM_CYICON), LR_DEFAULTCOLOR | LR_SHARED);
    HICON small_ic = (HICON)LoadImageW(
        self, MAKEINTRESOURCEW(1), IMAGE_ICON,
        GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON), LR_DEFAULTCOLOR | LR_SHARED);

    if (!big_ic || !small_ic) {
        const unsigned char *src = is_shell ? CRSH_LOGO_RGBA : CRIMSON_LOGO_RGBA;
        HICON fallback = create_hicon_from_rgba(src, CRIMSON_LOGO_DIM);
        if (fallback) {
            if (!big_ic) {
                big_ic = fallback;
                g_owns_big = 1;
            }
            if (!small_ic) {
                small_ic = fallback;
                g_owns_small = 1;
            }
        }
    }

    if (big_ic) {
        g_icon_big = big_ic;
        SendMessageW(hwnd, WM_SETICON, ICON_BIG, (LPARAM)big_ic);
        SetClassLongPtrW(hwnd, GCLP_HICON, (LONG_PTR)big_ic);
    }
    if (small_ic) {
        g_icon_small = small_ic;
        SendMessageW(hwnd, WM_SETICON, ICON_SMALL, (LPARAM)small_ic);
        SetClassLongPtrW(hwnd, GCLP_HICONSM, (LONG_PTR)small_ic);
    }
}

static void add_tray_icon(HWND hwnd) {
    if (!hwnd) return;
    NOTIFYICONDATAW nid;
    memset(&nid, 0, sizeof(nid));
    nid.cbSize = sizeof(nid);
    nid.hWnd = hwnd;
    nid.uID = CRIMSON_TRAY_ID;
    nid.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP;
    nid.uCallbackMessage = WM_CRIMSON_TRAY;
    nid.hIcon = g_icon_small ? g_icon_small : g_icon_big;
    const wchar_t *tip = g_is_shell
        ? L"crsh \u2014 Crimson Shell"
        : L"Crimson \u2014 GPU Terminal & AI Agent";
    wcsncpy_s(nid.szTip, sizeof(nid.szTip) / sizeof(nid.szTip[0]), tip, _TRUNCATE);
    if (g_tray_added) {
        Shell_NotifyIconW(NIM_MODIFY, &nid);
    } else if (Shell_NotifyIconW(NIM_ADD, &nid)) {
        g_tray_added = 1;
    }
}

static void remove_tray_icon(void) {
    if (!g_tray_added || !g_hwnd) return;
    NOTIFYICONDATAW nid;
    memset(&nid, 0, sizeof(nid));
    nid.cbSize = sizeof(nid);
    nid.hWnd = g_hwnd;
    nid.uID = CRIMSON_TRAY_ID;
    Shell_NotifyIconW(NIM_DELETE, &nid);
    g_tray_added = 0;
}

static void show_and_focus_window(HWND hwnd) {
    if (!hwnd) return;
    if (!IsWindowVisible(hwnd)) {
        ShowWindow(hwnd, IsZoomed(hwnd) ? SW_SHOWMAXIMIZED : SW_SHOW);
    } else if (IsIconic(hwnd)) {
        ShowWindow(hwnd, SW_RESTORE);
    }
    SetForegroundWindow(hwnd);
    BringWindowToTop(hwnd);
}

static void toggle_window_from_tray(HWND hwnd) {
    if (!hwnd) return;
    if (!IsWindowVisible(hwnd) || IsIconic(hwnd)) {
        show_and_focus_window(hwnd);
    } else if (GetForegroundWindow() != hwnd) {
        SetForegroundWindow(hwnd);
    } else {
        ShowWindow(hwnd, SW_HIDE);
    }
}

static void show_tray_context_menu(HWND hwnd) {
    HMENU menu = CreatePopupMenu();
    if (!menu) return;

    int visible = IsWindowVisible(hwnd) && !IsIconic(hwnd);
    const wchar_t *toggle_lbl = visible
        ? (g_is_shell ? L"Hide crsh to Tray" : L"Hide Crimson to Tray")
        : (g_is_shell ? L"Show crsh" : L"Show Crimson");

    AppendMenuW(menu, MF_STRING, ID_TRAY_TOGGLE, toggle_lbl);
    SetMenuDefaultItem(menu, ID_TRAY_TOGGLE, FALSE);
    AppendMenuW(menu, MF_SEPARATOR, 0, NULL);
    if (!g_is_shell) {
        AppendMenuW(menu, MF_STRING, ID_TRAY_NEW_AGENT, L"New Agent Tab");
    }
    AppendMenuW(menu, MF_STRING, ID_TRAY_NEW_SHELL, L"New crsh Shell Tab");
    AppendMenuW(menu, MF_SEPARATOR, 0, NULL);
    AppendMenuW(menu, MF_STRING, ID_TRAY_QUIT, g_is_shell ? L"Quit crsh" : L"Quit Crimson");

    POINT pt;
    GetCursorPos(&pt);
    SetForegroundWindow(hwnd);
    UINT cmd = (UINT)TrackPopupMenu(
        menu,
        TPM_RETURNCMD | TPM_RIGHTBUTTON | TPM_NONOTIFY,
        pt.x, pt.y, 0, hwnd, NULL
    );
    PostMessageW(hwnd, WM_NULL, 0, 0);
    DestroyMenu(menu);

    switch (cmd) {
    case ID_TRAY_TOGGLE:
        if (visible) {
            ShowWindow(hwnd, SW_HIDE);
        } else {
            show_and_focus_window(hwnd);
        }
        break;
    case ID_TRAY_NEW_AGENT:
        show_and_focus_window(hwnd);
        g_pending_tray_cmd = 1u;
        break;
    case ID_TRAY_NEW_SHELL:
        show_and_focus_window(hwnd);
        g_pending_tray_cmd = 2u;
        break;
    case ID_TRAY_QUIT:
        g_allow_close = 1;
        g_pending_tray_cmd = 3u;
        remove_tray_icon();
        PostMessageW(hwnd, WM_CLOSE, 0, 0);
        break;
    default:
        break;
    }
}

typedef struct {
    DWORD pid;
    HWND found;
} FindWinCtx;

static BOOL CALLBACK enum_own_window_cb(HWND hwnd, LPARAM lParam) {
    FindWinCtx *ctx = (FindWinCtx *)lParam;
    DWORD pid = 0;
    GetWindowThreadProcessId(hwnd, &pid);
    if (pid != ctx->pid) return TRUE;
    if (!IsWindowVisible(hwnd)) return TRUE;
    if (GetWindow(hwnd, GW_OWNER) != NULL) return TRUE;
    LONG_PTR ex = GetWindowLongPtrW(hwnd, GWL_EXSTYLE);
    if (ex & WS_EX_TOOLWINDOW) return TRUE;
    RECT rc;
    if (!GetWindowRect(hwnd, &rc)) return TRUE;
    if ((rc.right - rc.left) < 200 || (rc.bottom - rc.top) < 120) return TRUE;
    ctx->found = hwnd;
    return FALSE;
}

static HWND find_own_window(void) {
    FindWinCtx ctx;
    ctx.pid = GetCurrentProcessId();
    ctx.found = NULL;
    EnumWindows(enum_own_window_cb, (LPARAM)&ctx);
    return ctx.found;
}

static LRESULT CALLBACK crimson_chrome_proc(
    HWND hwnd,
    UINT msg,
    WPARAM wParam,
    LPARAM lParam,
    UINT_PTR subclass_id,
    DWORD_PTR ref_data
) {
    (void)subclass_id;
    (void)ref_data;

    if (g_msg_taskbar_created != 0u && msg == g_msg_taskbar_created) {
        g_tray_added = 0;
        add_tray_icon(hwnd);
        return 0;
    }

    switch (msg) {
    case WM_CRIMSON_TRAY: {
        UINT ev = (UINT)(lParam & 0xFFFFu);
        if (ev == WM_LBUTTONUP || ev == WM_LBUTTONDBLCLK) {
            toggle_window_from_tray(hwnd);
            return 0;
        }
        if (ev == WM_RBUTTONUP || ev == WM_CONTEXTMENU) {
            show_tray_context_menu(hwnd);
            return 0;
        }
        return 0;
    }

    case WM_CLOSE:
        if (!g_allow_close && g_tray_added) {
            ShowWindow(hwnd, SW_HIDE);
            return 0;
        }
        remove_tray_icon();
        break;

    case WM_NCCALCSIZE:
        if (wParam == TRUE) {
            NCCALCSIZE_PARAMS *ncp = (NCCALCSIZE_PARAMS *)lParam;
            if (IsZoomed(hwnd)) {
                HMONITOR mon = MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST);
                MONITORINFO mi;
                mi.cbSize = sizeof(mi);
                if (GetMonitorInfoW(mon, &mi)) {
                    ncp->rgrc[0] = mi.rcWork;
                }
            }
            return 0;
        }
        break;

    case WM_GETMINMAXINFO: {
        LRESULT res = DefSubclassProc(hwnd, msg, wParam, lParam);
        MINMAXINFO *mmi = (MINMAXINFO *)lParam;
        HMONITOR mon = MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST);
        MONITORINFO mi;
        mi.cbSize = sizeof(mi);
        if (mmi && GetMonitorInfoW(mon, &mi)) {
            mmi->ptMaxPosition.x = mi.rcWork.left - mi.rcMonitor.left;
            mmi->ptMaxPosition.y = mi.rcWork.top - mi.rcMonitor.top;
            mmi->ptMaxSize.x = mi.rcWork.right - mi.rcWork.left;
            mmi->ptMaxSize.y = mi.rcWork.bottom - mi.rcWork.top;
        }
        return res;
    }

    case WM_NCHITTEST: {
        RECT rc;
        if (!GetWindowRect(hwnd, &rc)) break;
        int px = GET_X_LPARAM(lParam);
        int py = GET_Y_LPARAM(lParam);
        int rel_x = px - rc.left;
        int rel_y = py - rc.top;
        int win_w = rc.right - rc.left;
        int win_h = rc.bottom - rc.top;
        float scale = get_window_scale(hwnd);

        if (!IsZoomed(hwnd)) {
            int b = (int)(6.0f * scale + 0.5f);
            if (b < 5) b = 5;
            int on_left   = (rel_x < b);
            int on_right  = (rel_x >= win_w - b);
            int on_top    = (rel_y < b);
            int on_bottom = (rel_y >= win_h - b);

            if (on_top && on_left)     return HTTOPLEFT;
            if (on_top && on_right)    return HTTOPRIGHT;
            if (on_bottom && on_left)  return HTBOTTOMLEFT;
            if (on_bottom && on_right) return HTBOTTOMRIGHT;
            if (on_top)    return HTTOP;
            if (on_left)   return HTLEFT;
            if (on_right)  return HTRIGHT;
            if (on_bottom) return HTBOTTOM;
        }

        /* Use client coordinates for caption hit-testing so maximized windows
         * (where GetWindowRect includes the off-screen OS resize border) align
         * pixel-for-pixel with the rendered top tab bar. */
        POINT cli_pt;
        cli_pt.x = px;
        cli_pt.y = py;
        RECT cli_rc;
        if (ScreenToClient(hwnd, &cli_pt) && GetClientRect(hwnd, &cli_rc)) {
            int cli_w = cli_rc.right - cli_rc.left;
            int cap_h = (int)(g_caption_h_pt * scale + 0.5f);
            if (cli_pt.y >= 0 && cli_pt.y < cap_h) {
                int left_px  = (int)(g_left_w_pt * scale + 0.5f);
                int right_px = (int)(g_right_w_pt * scale + 0.5f);
                if (cli_pt.x >= left_px && cli_pt.x < (cli_w - right_px)) {
                    return HTCAPTION;
                }
                return HTCLIENT;
            }
        }
        break;
    }

    case WM_NCACTIVATE:
        return DefWindowProcW(hwnd, msg, wParam, (LPARAM)-1);

    case WM_APPCOMMAND: {
        short cmd = GET_APPCOMMAND_LPARAM(lParam);
        if (cmd == APPCOMMAND_BROWSER_BACKWARD) {
            g_pending_gesture = 1u;
            return TRUE;
        }
        if (cmd == APPCOMMAND_BROWSER_FORWARD) {
            g_pending_gesture = 2u;
            return TRUE;
        }
        break;
    }

    case WM_XBUTTONUP: {
        WORD xb = GET_XBUTTON_WPARAM(wParam);
        if (xb == XBUTTON1) {
            g_pending_gesture = 1u;
            return TRUE;
        }
        if (xb == XBUTTON2) {
            g_pending_gesture = 2u;
            return TRUE;
        }
        break;
    }

    case WM_GESTURE: {
        HMODULE u32 = GetModuleHandleW(L"user32.dll");
        if (u32) {
            GetGestureInfoFn get_gi = (GetGestureInfoFn)GetProcAddress(u32, "GetGestureInfo");
            CloseGestureInfoHandleFn close_gi = (CloseGestureInfoHandleFn)GetProcAddress(u32, "CloseGestureInfoHandle");
            if (get_gi && close_gi) {
                CRIMSON_GESTUREINFO gi;
                memset(&gi, 0, sizeof(gi));
                gi.cbSize = sizeof(gi);
                if (get_gi((HANDLE)lParam, &gi) && gi.dwID == GID_ZOOM) {
                    if (gi.dwFlags & GF_BEGIN) {
                        g_last_zoom_dist = (uint64_t)gi.ullArguments;
                    } else if (g_last_zoom_dist > 0u) {
                        int64_t diff = (int64_t)gi.ullArguments - (int64_t)g_last_zoom_dist;
                        if (diff >= 18) {
                            g_pending_gesture = 3u;
                            g_last_zoom_dist = (uint64_t)gi.ullArguments;
                        } else if (diff <= -18) {
                            g_pending_gesture = 4u;
                            g_last_zoom_dist = (uint64_t)gi.ullArguments;
                        }
                    }
                    close_gi((HANDLE)lParam);
                    return 0;
                }
            }
        }
        break;
    }

    case WM_NCDESTROY:
        remove_tray_icon();
        RemoveWindowSubclass(hwnd, crimson_chrome_proc, CRIMSON_SUBCLASS_ID);
        release_owned_icons();
        g_hwnd = NULL;
        break;
    }

    return DefSubclassProc(hwnd, msg, wParam, lParam);
}

uint32_t crimson_win_init(float caption_h_pt, float left_w_pt, float right_w_pt, uint32_t is_shell) {
    // Defense-in-depth: if this GUI window was launched from a console-subsystem
    // binary directly (Explorer/shortcut) and Windows auto-created a dedicated
    // console window solely for this process, detach immediately without touching
    // any parent PowerShell/CMD/Windows Terminal session (which has count >= 2).
    if (GetConsoleWindow() != NULL) {
        DWORD pids[2];
        DWORD count = GetConsoleProcessList(pids, 2u);
        if (count == 1u) {
            FreeConsole();
        }
    }

    HWND hwnd = find_own_window();
    if (!hwnd) return 0u;

    g_hwnd = hwnd;
    g_is_shell = is_shell;
    g_allow_close = 0;
    g_pending_tray_cmd = 0u;
    g_caption_h_pt = caption_h_pt;
    g_left_w_pt = left_w_pt;
    g_right_w_pt = right_w_pt;
    g_msg_taskbar_created = RegisterWindowMessageW(L"TaskbarCreated");

    LONG_PTR style = GetWindowLongPtrW(hwnd, GWL_STYLE);
    style |= (WS_THICKFRAME | WS_CAPTION | WS_SYSMENU | WS_MINIMIZEBOX | WS_MAXIMIZEBOX);
    SetWindowLongPtrW(hwnd, GWL_STYLE, style);

    BOOL dark = TRUE;
    DwmSetWindowAttribute(hwnd, DWMWA_USE_IMMUTABLE_DARK_MODE, &dark, sizeof(dark));

    DWORD corner = DWMWCP_ROUND;
    DwmSetWindowAttribute(hwnd, DWMWA_WINDOW_CORNER_PREFERENCE, &corner, sizeof(corner));

    COLORREF border = RGB(0x26, 0x29, 0x38);
    DwmSetWindowAttribute(hwnd, DWMWA_BORDER_COLOR, &border, sizeof(border));

    MARGINS m = { 0, 0, 1, 0 };
    DwmExtendFrameIntoClientArea(hwnd, &m);

    apply_window_icons(hwnd, is_shell);
    SetWindowSubclass(hwnd, crimson_chrome_proc, CRIMSON_SUBCLASS_ID, 0);
    add_tray_icon(hwnd);

    SetWindowPos(
        hwnd, NULL, 0, 0, 0, 0,
        SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE
    );
    return 1u;
}

void crimson_win_set_drag_bounds(float caption_h_pt, float left_w_pt, float right_w_pt) {
    g_caption_h_pt = caption_h_pt;
    g_left_w_pt = left_w_pt;
    g_right_w_pt = right_w_pt;
}

void crimson_win_minimize(void) {
    if (g_hwnd) ShowWindow(g_hwnd, SW_MINIMIZE);
}

void crimson_win_toggle_maximize(void) {
    if (!g_hwnd) return;
    ShowWindow(g_hwnd, IsZoomed(g_hwnd) ? SW_RESTORE : SW_MAXIMIZE);
}

uint32_t crimson_win_is_maximized(void) {
    if (!g_hwnd) return 0u;
    return IsZoomed(g_hwnd) ? 1u : 0u;
}

void crimson_win_hide_to_tray(void) {
    if (!g_hwnd) return;
    if (g_tray_added) {
        ShowWindow(g_hwnd, SW_HIDE);
    } else {
        g_allow_close = 1;
        PostMessageW(g_hwnd, WM_CLOSE, 0, 0);
    }
}

void crimson_win_close(void) {
    g_allow_close = 1;
    remove_tray_icon();
    if (g_hwnd) PostMessageW(g_hwnd, WM_CLOSE, 0, 0);
}

void crimson_win_cleanup_tray(void) {
    remove_tray_icon();
}

uint32_t crimson_win_poll_tray_cmd(void) {
    uint32_t cmd = g_pending_tray_cmd;
    g_pending_tray_cmd = 0u;
    return cmd;
}

uint32_t crimson_win_poll_gesture(void) {
    uint32_t g = g_pending_gesture;
    g_pending_gesture = 0u;
    return g;
}

static void rebind_crt_std_handles(int need_in, int need_out, int need_err) {
    FILE *f = NULL;
    if (need_in) {
        freopen_s(&f, "CONIN$", "r", stdin);
    }
    if (need_out) {
        freopen_s(&f, "CONOUT$", "w", stdout);
    }
    if (need_err) {
        freopen_s(&f, "CONOUT$", "w", stderr);
    }
}

uint32_t crimson_win_attach_console(uint32_t allow_conpty_alloc) {
    HANDLE hIn  = GetStdHandle(STD_INPUT_HANDLE);
    HANDLE hOut = GetStdHandle(STD_OUTPUT_HANDLE);
    HANDLE hErr = GetStdHandle(STD_ERROR_HANDLE);
    DWORD tIn  = (hIn  && hIn  != INVALID_HANDLE_VALUE) ? GetFileType(hIn)  : FILE_TYPE_UNKNOWN;
    DWORD tOut = (hOut && hOut != INVALID_HANDLE_VALUE) ? GetFileType(hOut) : FILE_TYPE_UNKNOWN;
    DWORD tErr = (hErr && hErr != INVALID_HANDLE_VALUE) ? GetFileType(hErr) : FILE_TYPE_UNKNOWN;

    int need_in  = (tIn  == FILE_TYPE_UNKNOWN);
    int need_out = (tOut == FILE_TYPE_UNKNOWN);
    int need_err = (tErr == FILE_TYPE_UNKNOWN);

    if (!need_in && !need_out && !need_err) {
        return 1u;
    }

    if (AttachConsole(ATTACH_PARENT_PROCESS)) {
        rebind_crt_std_handles(need_in, need_out, need_err);
        return 1u;
    }

    if (allow_conpty_alloc) {
        if (AllocConsole()) {
            rebind_crt_std_handles(need_in, need_out, need_err);
            return 1u;
        }
    }
    return 0u;
}

uint32_t crimson_win_has_redirected_stdin(void) {
    HANDLE hIn = GetStdHandle(STD_INPUT_HANDLE);
    if (!hIn || hIn == INVALID_HANDLE_VALUE) return 0u;
    DWORD t = GetFileType(hIn);
    return (t == FILE_TYPE_PIPE || t == FILE_TYPE_DISK) ? 1u : 0u;
}

uint32_t crimson_win_logo_dim(void) {
    return (uint32_t)CRIMSON_LOGO_DIM;
}

uint32_t crimson_win_copy_logo_rgba(uint8_t *out_ptr, size_t out_len, uint32_t is_shell) {
    size_t need = (size_t)CRIMSON_LOGO_DIM * (size_t)CRIMSON_LOGO_DIM * 4u;
    if (!out_ptr || out_len < need) return 0u;
    const unsigned char *src = is_shell ? CRSH_LOGO_RGBA : CRIMSON_LOGO_RGBA;
    memcpy(out_ptr, src, need);
    return (uint32_t)need;
}
