# Architecture

Crimson `v0.3.1` is written **in Blood** across **97 modular source files** under `src/` (`package.blood` at root, three binary entry points `src/main.blood`, `src/sh_main.blood`, and `src/setup_main.blood`, and 12 domain subfolders with dedicated `*_tests.blood` suites), with a small **Win32 C/FFI chrome & installer layer** (`native/win_chrome.c`, `native/win_installer.c`, plus embedded Ruby Crystal artwork `native/crimson_logo_data.h`, stubbed on macOS/Linux), zero Electron, zero garbage collector, and zero Node/Python/PowerShell runtime dependencies. Host side effects—Direct3D 12 GPU windowing, ConPTY/PTY, filesystem, networking, TLS, child processes, CSPRNG, clocks, and SQLite—are tracked explicitly through Blood's typed capability/effect system (`needs { ... }` / `provide { ... }`).

## Module Map (Blood source layout)

| Area | Path | Responsibility |
|---|---|---|
| Entry & Manifest | `package.blood` | Package manifest (`src: "src"`, native Windows Ruby Crystal icon embedding) declaring explicit capabilities (`Env`, `Fs`, `Net`, `Clock`, `Process`, `Random`, `Scheduler`, `Stdio`), native FFI, and transitive grants |
| | `src/main.blood`, `src/sh_main.blood`, `src/setup_main.blood` | Binary entry points for `crimson.main` (Native GPU Studio + CLI), standalone `crimson.sh.main` (`crsh`), and the Pure-Blood GPU installer `crimson.setup.main` (`crimson-setup.exe`) |
| Native GPU Studio (`src/gui/`) | `src/gui/state.blood`, `window.blood`, `view.blood` | Default Direct3D 12 AI Coding Studio (`pkg/ui` + `pkg/syntax`): 60 FPS loop, shared `GuiColors` palette (also used by `src/setup/`), phased non-blocking startup hydration, dot-matrix boot loader, critically-damped spring sidebar & drawer physics, 5 themes + custom JSON themes, and headless `--gui-screenshot` / `--gui-frames` visual test harness |
| | `src/gui/sidebar.blood`, `transcript.blood`, `markdown.blood`, `composer.blood` | Spring-clipped session sidebar, editorial open-canvas transcript (right-aligned prompt pills, borderless Markdown prose, syntax-lexed code & unified diffs, collapsible Blood Code Mode & colored multi-worker vertical-rail trees, clean post-onboarding disclosure), and unified single-capsule composer with zero-jitter smoothly breathing `1.5 pt` GPU caret |
| | `src/gui/terminal_drawer.blood`, `modals.blood`, `gui_tests.blood` | Dockable bottom/right `crsh` & WSL ConPTY terminal drawer (`Ctrl+`` / `Ctrl+J`), First-Run Onboarding wizard, clickable Model Picker (`Ctrl+M`), Command Palette (`Ctrl+K`), `@file` picker (`Ctrl+P`), and 11 `pkg/ui` unit & scene tests |
| Pure-Blood Installer (`src/setup/`) | `src/setup/sfx.blood`, `engine.blood`, `view.blood`, `win_installer.blood`, `setup_tests.blood` | 100% Pure-Blood Zstd + SHA-256 self-extracting bundle (`CRMSFX01`), GPU Setup & Uninstall wizard with Ruby Crystal iconography, silent CLI mode, and Win32 `HKCU` PATH/shortcut/Registry FFI (`native/win_installer.c`) |
| App Core (`src/app/`) | `src/app/cli_args.blood`, `cli_commands.blood`, `update.blood` | Unified CLI argument parser & dispatcher (`--gui` default, `--terminal`, `--tui`, `--gui-screenshot`, `--gui-frames`, `-p`, `--mode json/rpc`, `setup`, `cli`, `update`, `task`, `codemode`, `mcp`, `mcp-serve`, `sh`, `auth`) and GitHub Releases self-updater (`CRIMSON_VERSION`) |
| | `src/app/config.blood`, `session.blood`, `config_tests.blood` | Provider presets, env + `.crimson/config.json` persistence, credential resolution, workspace/Git discovery, and pure-Blood SQLite (`sql.sqlite` / `bsqlite`) session store + Markdown export |
| Agent & LLM (`src/agent/`) | `src/agent/worker.blood`, `jobs.blood`, `llm.blood`, `llm_request.blood`, `llm_tests.blood` | Background `WorkerJob` loop unifying CLI & HTTP multi-turn Code Mode, ASK approvals, hooks, `/steer` draining, plus OpenAI-compatible & Gemini SSE request builders and parsers |
| Legacy Desktop & Shaders (`src/desktop/`) | `src/desktop/state.blood`, `tabs.blood`, `view.blood`, `window.blood`, `desktop_tests.blood` | Legacy multi-tab GPU desktop terminal (`--terminal` / `crsh`: `◆ Crimson` + `❯ crsh` + `❯ Linux` PTY tabs, Split View, zoom, linear PTY ownership) |
| | `src/desktop/retro_shader.blood`, `win_chrome.blood` | Restrained HLSL dot-matrix shader suite (`0x4C` dusk skyline, `0x4D` 1 px active stream hairline, `0x4E`–`0x4F` legacy terminal overlays, `0x50` minimalist 2-ink `CRIMSON` welcome plaque, `0x51` borderless `6×3` streaming micro-LEDs, `0x52` centered startup boot loader, `0x53` static architectural drafting dot grid) and `extern service WinChrome` FFI bindings |
| Shell (`src/shell/`) | `src/shell/state.blood`, `parser.blood`, `expand.blood`, `eval.blood`, `blocks.blood`, `repl.blood` | POSIX-style lexer/parser/expander (`|`, `|>`, `$VAR`, `$(...)`, `$((...))`, globs), pipeline & external runner, structured `if`/`elif`/`for`/`while`/`fn` block evaluator, `~/.crshrc`, and interactive `crsh` REPL |
| | `src/shell/rows.blood`, `ps_rows.blood`, `rows_tests.blood` | Typed row pipeline engine (`|>` with `filter`, `sort-by`, `take`, `select`, `to-jsonl`, numeric/null-last stable sorting, private `RowIdentity`) and `ps --all`/`--windows`/`--linux` collectors |
| | `src/shell/builtins_fs.blood`, `builtins_text.blood`, `builtins_net.blood`, `builtins_sys.blood` | Pure-Blood built-ins: filesystem (`ls`, `cat`, `head`/`tail`, `find`, `cp`, `test`, `tree`, `du`), text (`wc`, `grep`, `sort`, `uniq`, `cut`, `tr`, `replace`, `cols`, `seq`), TLS/data (`fetch`/`irm`/`iwr`, `json`, `sha256`/`sha1`), and system (`date`, `sleep`, `sysinfo`, `path`, `open`, `ps`, `kill`, Windows Terminal installer) |
| | `src/shell/dispatch.blood`, `dispatch_power.blood`, `platform.blood`, `readline.blood`, `finder.blood`, `shell_tests.blood`, `finder_tests.blood` | Built-in dispatch, PowerShell muscle-memory aliases, WSL/Windows interop, raw-mode PSReadLine replacement (`~/.crsh_history`, `Ctrl+R`, `Tab`, ghost suggestions), and cached `F1` interactive command finder |
| Code Mode & MCP (`src/codemode/`) | `src/codemode/ranking.blood`, `sdk_source.blood`, `sdk_gen.blood`, `bridge.blood` | Okapi BM25 tool ranker (`k1=1.2, b=0.75`), capability-sandboxed Blood SDK generator (`caps: [.Net, .Stdio, .Env]`), `// @options:` header, output spillover, and authenticated loopback HTTP bridge (`127.0.0.1:0` + 256-bit CSPRNG token) |
| | `src/codemode/mcp_config.blood`, `mcp_stdio.blood`, `mcp_http.blood`, `mcp_server.blood`, `codemode_tests.blood` | `.crimson/mcp.json` & `.crimson/codemode/catalog.json` stores, pooled stdio & HTTP JSON-RPC 2.0 MCP client, and 2-tool stdio MCP server (`crimson mcp-serve` exposing `run_blood` + `sdk_docs`) |
| Multi-CLI (`src/cli/`) | `src/cli/detect.blood`, `protocol.blood`, `opencode_sse.blood`, `opencode_warm.blood`, `onboarding.blood`, `cli_tests.blood` | Local AI CLI detection (`opencode`, `agy`, `muse` native `.exe`, `codex`), live streaming + `Esc` cancel, persistent warm `opencode serve` SSE daemon, OpenCode-first onboarding with clean CLI output scrubbing, multi-turn `<run_blood>` / `<sdk_docs>` protocol |
| OAuth (`src/auth/`) | `src/auth/store.blood`, `oauth_flow.blood`, `auth_tests.blood` | Pure-Blood RFC 7636 PKCE (`S256`), RFC 8628 Device Flow, loopback callback server, `.crimson/auth.json`, auto-refresh, native OS browser launcher |
| Crimson Harness (`src/harness/`) | `src/harness/ai.blood`, `provider_models.blood`, `skills.blood`, `themes_hooks.blood` | Unified model catalog + live `/models` discovery + `.crimson/models.json`, `@aliases`, `ThinkingLevel` budgets, micro-USD cost tracking, native Anthropic `/v1/messages` SSE, `SKILL.md` discovery, Prompt Templates, 5 built-in + custom JSON Themes, `.crimson/hooks.json` & `.crimson/extensions/*.blood` |
| | `src/harness/durable.blood`, `rpc_codec.blood`, `rpc_runner.blood`, `harness_tests.blood` | SQLite branching session tree (`/tree`, `/fork`, `/compact`, Pi v3-compatible JSONL), crash-resumable `durable_tasks` DAG, and headless Print (`-p`) / NDJSON (`--mode json`) / JSONL RPC (`--mode rpc`) engine |
| Tools (`src/tools/`) | `src/tools/path_and_text.blood`, `fs_tools.blood`, `exec_tools.blood`, `tools_tests.blood` | 10 workspace-sandboxed tools (canonical path containment, `regex` search, globbing, line-numbered read, uniqueness-checked edit, unified diff, `crsh` runner, Git, HTML-stripped `web_fetch`) + `@file` expansion |
| Inline TUI (`src/ui/`) | `src/ui/state.blood`, `editor.blood`, `scroll.blood`, `widgets.blood`, `view.blood`, `fx.blood` | Declarative `tui.View<AppMsg>` renderer (`--tui`), multi-line UTF-8 prompt buffer & slash parser, transcript scroll metrics, syntax-lexed code blocks, diffs, modals, file/model/command pickers, and animated `fx` brand ramps |
| | `src/ui/update.blood`, `update_worker.blood`, `commands.blood`, `events.blood`, `ui_tests.blood` | App message dispatch, background worker callbacks, slash-command execution, and raw keyboard/paste/mouse event handling |
| Assets & Packaging (`installer/`) | `installer/generate-assets.ps1`, `build-installer.ps1`, `assets/master/*.png` | Freestanding transparent Ruby Crystal master artwork compiled to multi-res ICOs (`crimson.ico`, `crsh.ico`, `blood-file.ico`) & `native/crimson_logo_data.h`, plus Pure-Blood SFX packager |

## Runtime Topology & Security Boundaries

```text
  ┌─────────────────── Native GPU Studio (src/gui/, default) ─────────────────┐
  │  Sidebar (spring) │ Editorial Transcript + Code Mode/Worker Trees │ Drawer│
  │  ┌──────────────── scope ────────────────┐  Dockable crsh / WSL ConPTY    │
  │  │ Main Thread: 60 FPS D3D12 (pkg/ui)    │  (lazy-spawned on Ctrl+` / J)  │
  │  │  ├─ HLSL dot-matrix shaders (0x4D-53) │                                │
  │  │  ├─ job_ch / approval_ch / steer_ch   │  Other modes on same binary:   │
  │  │  └─ lock-free cancel Atomic<u64>      │   • --terminal (src/desktop/)  │
  │  │           ▲  tx_ch + Waker            │   • --tui      (src/ui/)       │
  │  │           ▼                           │   • -p / --mode json|rpc       │
  │  │ Forked Worker: agent_worker_loop      │                                │
  │  │  ├─ HTTP SSE (Anthropic/OpenAI/Gemini)│  Companion binaries:           │
  │  │  ├─ CLI Multi-Turn (opencode/agy/muse/codex) • crsh.exe (sh_main)      │
  │  │  └─ Sandboxed Blood Code Mode Bridge  │      • crimson-setup.exe (SFX) │
  │  │       └─ `blood run --dev` in .crimson/codemode (127.0.0.1:0 + 256b)   │
  │  │            caps: [.Net, .Stdio, .Env] ONLY (zero Fs/Process/FFI)       │
  │  │            -> fs_* / crsh / cli_run / search_tools / tasks / MCPs      │
  │  └───────────────────────────────────────┘                                │
  └───────────────────────────────────────────────────────────────────────────┘
```

## Verification & Headless Test Suite

Every subsystem is verified deterministically with zero live network or terminal required using swappable Blood service layers (`std.sys.MemFs`, `std.sys.Clock.Fixed`, `sql.sqlite.Memory`, `tui.TestApp`, and `pkg/ui` headless scenes):
- `blood check` -> `ok: check` (`97` Blood files under `src/`)
- `blood lint --dead --entry crimson.main --entry crimson.sh.main --entry crimson.setup.main` -> `ok: 0 lint findings`, `0 dead`
- `blood test` -> **67 / 67 passed, 0 failed**

### Security notes (current threat model)

- The Code Mode subprocess is capability-restricted (`caps: [.Net, .Stdio, .Env]`, no direct `Fs`/`Process`/FFI), but the authenticated loopback bridge re-exposes `fs_*`, `crsh`, `cli_run`, task and MCP tools to the agent. Treat it as a **mediated, audited boundary gated by Plan/Build and approval mode — not an OS sandbox** against a prompt-injected model.
- The bridge binds `127.0.0.1:0` with a per-run 256-bit CSPRNG bearer token and **fails closed** if token generation cannot produce 32 random bytes (it never falls back to a shared/default token).
- File tools resolve paths inside the workspace and reject absolute/drive-qualified paths and `..` escapes; the final canonical path is checked with `std.path.resolve`, which also follows symlinks/junctions so an in-workspace link cannot point outside the root.
- OAuth/API credentials are stored as plaintext JSON in `.crimson/auth.json` (default user-profile ACLs). Blood's TLS/crypto is pre-alpha and unaudited; for high-value accounts prefer environment variables or an external secret store.
