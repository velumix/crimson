/*
 * Native Win32 installer primitives for Crimson's Pure-Blood GPU installer (crimson-setup.exe).
 *
 * Provides per-user (zero-UAC) Windows integration:
 *   - HKCU\Environment\Path management (REG_EXPAND_SZ, case-insensitive dedup, WM_SETTINGCHANGE)
 *   - COM IShellLinkW .lnk shortcut creation (Start Menu & Desktop)
 *   - HKCU Registry string/DWORD writes and recursive key deletion (Add/Remove Programs,
 *     Explorer context menus, .blood file association, Win+R App Paths) + SHChangeNotify
 *   - Known user folder queries (Desktop, Start Menu Programs, Documents, LocalAppData)
 *   - Launching installed executables via ShellExecuteW
 */

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shlobj.h>
#include <shobjidl.h>
#include <shellapi.h>
#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

static wchar_t *utf8_to_wide(const uint8_t *ptr, size_t len) {
    if (!ptr || len == 0u) {
        wchar_t *empty = (wchar_t *)calloc(1u, sizeof(wchar_t));
        return empty;
    }
    if (len > 32768u) return NULL;
    int need = MultiByteToWideChar(CP_UTF8, 0, (const char *)ptr, (int)len, NULL, 0);
    if (need <= 0) return NULL;
    wchar_t *buf = (wchar_t *)calloc((size_t)need + 1u, sizeof(wchar_t));
    if (!buf) return NULL;
    MultiByteToWideChar(CP_UTF8, 0, (const char *)ptr, (int)len, buf, need);
    buf[need] = L'\0';
    return buf;
}

static uint32_t wide_to_utf8_buf(const wchar_t *wstr, uint8_t *out_ptr, size_t out_len) {
    if (!wstr || !out_ptr || out_len == 0u) return 0u;
    int need = WideCharToMultiByte(CP_UTF8, 0, wstr, -1, NULL, 0, NULL, NULL);
    if (need <= 1) return 0u;
    size_t text_len = (size_t)(need - 1);
    if (text_len > out_len) return 0u;
    int written = WideCharToMultiByte(CP_UTF8, 0, wstr, -1, (char *)out_ptr, (int)out_len, NULL, NULL);
    if (written <= 1) return 0u;
    return (uint32_t)(written - 1);
}

static void normalize_path_wide(const wchar_t *in, wchar_t *out, size_t cap) {
    if (!in || !out || cap == 0u) return;
    while (*in == L' ' || *in == L'\t') in++;
    size_t n = wcslen(in);
    while (n > 0u && (in[n - 1u] == L' ' || in[n - 1u] == L'\t')) n--;
    while (n > 3u && (in[n - 1u] == L'\\' || in[n - 1u] == L'/')) n--;
    if (n >= cap) n = cap - 1u;
    for (size_t i = 0u; i < n; i++) {
        wchar_t ch = in[i];
        if (ch == L'/') ch = L'\\';
        if (ch >= L'a' && ch <= L'z') ch = (wchar_t)(ch - L'a' + L'A');
        out[i] = ch;
    }
    out[n] = L'\0';
}

static void broadcast_env_change(void) {
    DWORD_PTR res = 0;
    SendMessageTimeoutW(
        HWND_BROADCAST,
        WM_SETTINGCHANGE,
        0,
        (LPARAM)L"Environment",
        SMTO_ABORTIFHUNG,
        2000u,
        &res
    );
}

uint32_t crimson_win_inst_known_dir(uint32_t kind, uint8_t *out_ptr, size_t out_len) {
    int csidl = CSIDL_LOCAL_APPDATA;
    if (kind == 1u) csidl = CSIDL_DESKTOPDIRECTORY;
    else if (kind == 2u) csidl = CSIDL_PROGRAMS;
    else if (kind == 3u) csidl = CSIDL_PERSONAL;
    else if (kind == 4u) csidl = CSIDL_LOCAL_APPDATA;
    else return 0u;

    wchar_t path[MAX_PATH];
    memset(path, 0, sizeof(path));
    if (FAILED(SHGetFolderPathW(NULL, csidl, NULL, SHGFP_TYPE_CURRENT, path))) {
        return 0u;
    }
    return wide_to_utf8_buf(path, out_ptr, out_len);
}

uint32_t crimson_win_inst_reg_set_str(
    const uint8_t *subkey_ptr, size_t subkey_len,
    const uint8_t *name_ptr, size_t name_len,
    const uint8_t *val_ptr, size_t val_len
) {
    wchar_t *subkey = utf8_to_wide(subkey_ptr, subkey_len);
    wchar_t *name = utf8_to_wide(name_ptr, name_len);
    wchar_t *val = utf8_to_wide(val_ptr, val_len);
    if (!subkey || !name || !val) {
        free(subkey); free(name); free(val);
        return 0u;
    }
    HKEY hkey = NULL;
    LONG rc = RegCreateKeyExW(
        HKEY_CURRENT_USER, subkey, 0, NULL,
        REG_OPTION_NON_VOLATILE, KEY_SET_VALUE, NULL, &hkey, NULL
    );
    uint32_t ok = 0u;
    if (rc == ERROR_SUCCESS && hkey) {
        DWORD bytes = (DWORD)((wcslen(val) + 1u) * sizeof(wchar_t));
        const wchar_t *vname = (name[0] == L'\0') ? NULL : name;
        if (RegSetValueExW(hkey, vname, 0, REG_SZ, (const BYTE *)val, bytes) == ERROR_SUCCESS) {
            ok = 1u;
        }
        RegCloseKey(hkey);
    }
    free(subkey); free(name); free(val);
    return ok;
}

uint32_t crimson_win_inst_reg_set_dword(
    const uint8_t *subkey_ptr, size_t subkey_len,
    const uint8_t *name_ptr, size_t name_len,
    uint32_t val
) {
    wchar_t *subkey = utf8_to_wide(subkey_ptr, subkey_len);
    wchar_t *name = utf8_to_wide(name_ptr, name_len);
    if (!subkey || !name) {
        free(subkey); free(name);
        return 0u;
    }
    HKEY hkey = NULL;
    LONG rc = RegCreateKeyExW(
        HKEY_CURRENT_USER, subkey, 0, NULL,
        REG_OPTION_NON_VOLATILE, KEY_SET_VALUE, NULL, &hkey, NULL
    );
    uint32_t ok = 0u;
    if (rc == ERROR_SUCCESS && hkey) {
        DWORD dw = (DWORD)val;
        if (RegSetValueExW(hkey, name, 0, REG_DWORD, (const BYTE *)&dw, sizeof(dw)) == ERROR_SUCCESS) {
            ok = 1u;
        }
        RegCloseKey(hkey);
    }
    free(subkey); free(name);
    return ok;
}

uint32_t crimson_win_inst_reg_del_tree(const uint8_t *subkey_ptr, size_t subkey_len) {
    wchar_t *subkey = utf8_to_wide(subkey_ptr, subkey_len);
    if (!subkey) return 0u;
    LONG rc = RegDeleteTreeW(HKEY_CURRENT_USER, subkey);
    free(subkey);
    return (rc == ERROR_SUCCESS || rc == ERROR_FILE_NOT_FOUND || rc == ERROR_PATH_NOT_FOUND) ? 1u : 0u;
}

void crimson_win_inst_notify_assoc(void) {
    SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, NULL, NULL);
}

static uint32_t update_user_path_env(const uint8_t *dir_ptr, size_t dir_len, int add_mode) {
    wchar_t *dir_w = utf8_to_wide(dir_ptr, dir_len);
    if (!dir_w || dir_w[0] == L'\0') {
        free(dir_w);
        return 0u;
    }
    wchar_t target_norm[1024];
    normalize_path_wide(dir_w, target_norm, 1024u);

    HKEY hkey = NULL;
    if (RegCreateKeyExW(
            HKEY_CURRENT_USER, L"Environment", 0, NULL,
            REG_OPTION_NON_VOLATILE, KEY_QUERY_VALUE | KEY_SET_VALUE, NULL, &hkey, NULL
        ) != ERROR_SUCCESS) {
        free(dir_w);
        return 0u;
    }

    DWORD type = REG_EXPAND_SZ;
    DWORD cb = 0;
    LONG qrc = RegQueryValueExW(hkey, L"Path", NULL, &type, NULL, &cb);
    wchar_t *cur = NULL;
    if (qrc == ERROR_SUCCESS && cb > 0) {
        cur = (wchar_t *)calloc((size_t)(cb / sizeof(wchar_t)) + 2u, sizeof(wchar_t));
        if (cur) {
            if (RegQueryValueExW(hkey, L"Path", NULL, &type, (LPBYTE)cur, &cb) != ERROR_SUCCESS) {
                cur[0] = L'\0';
            }
        }
    }
    if (!cur) {
        cur = (wchar_t *)calloc(1u, sizeof(wchar_t));
    }

    size_t cur_len = wcslen(cur);
    size_t dir_wlen = wcslen(dir_w);
    size_t out_cap = cur_len + dir_wlen + 16u;
    wchar_t *out = (wchar_t *)calloc(out_cap, sizeof(wchar_t));
    if (!out) {
        free(cur); free(dir_w); RegCloseKey(hkey);
        return 0u;
    }

    int found = 0;
    wchar_t norm_entry[1024];
    const wchar_t *p = cur;
    while (*p != L'\0') {
        const wchar_t *semi = wcschr(p, L';');
        size_t seg_len = semi ? (size_t)(semi - p) : wcslen(p);
        if (seg_len > 0u && seg_len < 1020u) {
            wchar_t seg[1024];
            memcpy(seg, p, seg_len * sizeof(wchar_t));
            seg[seg_len] = L'\0';
            normalize_path_wide(seg, norm_entry, 1024u);
            if (norm_entry[0] != L'\0') {
                if (wcscmp(norm_entry, target_norm) == 0) {
                    found = 1;
                    if (add_mode) {
                        if (out[0] != L'\0') wcscat_s(out, out_cap, L";");
                        wcscat_s(out, out_cap, seg);
                    }
                } else {
                    if (out[0] != L'\0') wcscat_s(out, out_cap, L";");
                    wcscat_s(out, out_cap, seg);
                }
            }
        }
        if (!semi) break;
        p = semi + 1;
    }

    int changed = 0;
    if (add_mode && !found) {
        if (out[0] != L'\0') wcscat_s(out, out_cap, L";");
        wcscat_s(out, out_cap, dir_w);
        changed = 1;
    } else if (!add_mode && found) {
        changed = 1;
    }

    uint32_t ok = 1u;
    if (changed) {
        DWORD out_bytes = (DWORD)((wcslen(out) + 1u) * sizeof(wchar_t));
        if (RegSetValueExW(hkey, L"Path", 0, REG_EXPAND_SZ, (const BYTE *)out, out_bytes) != ERROR_SUCCESS) {
            ok = 0u;
        } else {
            broadcast_env_change();
        }
    }

    free(out);
    free(cur);
    free(dir_w);
    RegCloseKey(hkey);
    return ok;
}

uint32_t crimson_win_inst_add_path(const uint8_t *dir_ptr, size_t dir_len) {
    return update_user_path_env(dir_ptr, dir_len, 1);
}

uint32_t crimson_win_inst_remove_path(const uint8_t *dir_ptr, size_t dir_len) {
    return update_user_path_env(dir_ptr, dir_len, 0);
}

uint32_t crimson_win_inst_create_shortcut(
    const uint8_t *lnk_ptr, size_t lnk_len,
    const uint8_t *target_ptr, size_t target_len,
    const uint8_t *args_ptr, size_t args_len,
    const uint8_t *workdir_ptr, size_t workdir_len,
    const uint8_t *icon_ptr, size_t icon_len,
    const uint8_t *desc_ptr, size_t desc_len
) {
    wchar_t *lnk = utf8_to_wide(lnk_ptr, lnk_len);
    wchar_t *target = utf8_to_wide(target_ptr, target_len);
    wchar_t *args = utf8_to_wide(args_ptr, args_len);
    wchar_t *workdir = utf8_to_wide(workdir_ptr, workdir_len);
    wchar_t *icon = utf8_to_wide(icon_ptr, icon_len);
    wchar_t *desc = utf8_to_wide(desc_ptr, desc_len);
    if (!lnk || !target || !args || !workdir || !icon || !desc) {
        free(lnk); free(target); free(args); free(workdir); free(icon); free(desc);
        return 0u;
    }

    HRESULT hr_co = CoInitializeEx(NULL, COINIT_APARTMENTTHREADED);
    int did_co = SUCCEEDED(hr_co);
    uint32_t ok = 0u;

    IShellLinkW *psl = NULL;
    HRESULT hr = CoCreateInstance(&CLSID_ShellLink, NULL, CLSCTX_INPROC_SERVER, &IID_IShellLinkW, (void **)&psl);
    if (SUCCEEDED(hr) && psl) {
        psl->lpVtbl->SetPath(psl, target);
        if (args[0] != L'\0') psl->lpVtbl->SetArguments(psl, args);
        if (workdir[0] != L'\0') psl->lpVtbl->SetWorkingDirectory(psl, workdir);
        if (icon[0] != L'\0') psl->lpVtbl->SetIconLocation(psl, icon, 0);
        if (desc[0] != L'\0') psl->lpVtbl->SetDescription(psl, desc);

        IPersistFile *ppf = NULL;
        hr = psl->lpVtbl->QueryInterface(psl, &IID_IPersistFile, (void **)&ppf);
        if (SUCCEEDED(hr) && ppf) {
            if (SUCCEEDED(ppf->lpVtbl->Save(ppf, lnk, TRUE))) {
                ok = 1u;
            }
            ppf->lpVtbl->Release(ppf);
        }
        psl->lpVtbl->Release(psl);
    }

    if (did_co) CoUninitialize();
    free(lnk); free(target); free(args); free(workdir); free(icon); free(desc);
    return ok;
}

uint32_t crimson_win_inst_launch(
    const uint8_t *exe_ptr, size_t exe_len,
    const uint8_t *args_ptr, size_t args_len,
    const uint8_t *workdir_ptr, size_t workdir_len
) {
    wchar_t *exe = utf8_to_wide(exe_ptr, exe_len);
    wchar_t *args = utf8_to_wide(args_ptr, args_len);
    wchar_t *workdir = utf8_to_wide(workdir_ptr, workdir_len);
    if (!exe || !args || !workdir) {
        free(exe); free(args); free(workdir);
        return 0u;
    }
    HINSTANCE h = ShellExecuteW(
        NULL,
        L"open",
        exe,
        (args[0] != L'\0') ? args : NULL,
        (workdir[0] != L'\0') ? workdir : NULL,
        SW_SHOWNORMAL
    );
    free(exe); free(args); free(workdir);
    return ((intptr_t)h > 32) ? 1u : 0u;
}
