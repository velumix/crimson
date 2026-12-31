# Architecture

Crimson `v0.3.0` is written **in Blood** across **80 modular source files** (`package.blood`, root entrypoints/core modules, and 8 domain subfolders with dedicated `*_tests.blood` suites — every module kept under ~650 lines), with a small **Win32 C/FFI chrome layer** (`native/win_chrome.c`, stubbed on macOS/Linux), zero garbage collector, and zero Node/Python/PowerShell runtime dependencies. Host side effects—ConPTY/PTY, filesystem, networking, TLS, child processes, CSPRNG, clocks, and SQLite—are tracked explicitly through Blood's typed capability/effect system (`needs { ... }` / `provide { ... }`); the frameless window, tray and console-attachment chrome is the one native C/FFI surface.

## Module Map (Blood source layout)

| Area | Path | Responsibility |
|---|---|---|
| Entry & CLI | `package.blood` | Package manifest declaring explicit capabilities (`Env`, `Fs`, `Net`, `Clock`, `Process`, `Random`, `Scheduler`, `Stdio`) and transitive grants |
| | `main.blood`, `cli_commands.blood`, `sh_main.blood` | Unified CLI dispatcher (`--desktop`, `--tui`, `-p`, `--mode json/rpc`, `setup`, `cli`, `task`, `codemode`, `mcp`, `mcp-serve`, `sh`, `auth`), structured `scope`/`fork` host wiring, and standalone `crsh` binary entry point |
| | `config.blood`, `cli_args.blood`, `config_tests.blood` | Provider presets, env + `.crimson/config.json` persistence, credential resolution, CLI arg parsing, workspace/Git discovery |
| Desktop (`desktop/`) | `desktop/state.blood`, `tabs.blood`, `view.blood`, `window.blood` | Standalone GPU desktop terminal (`pkg/ui` + `pkg/ui.terminal` + `pkg/pty`), multi-tab (`◆ Crimson` + `❯ crsh`), Split View, zoom, linear PTY ownership, tab pills & chrome widgets |
| | `desktop/retro_shader.blood`, `win_chrome.blood`, `desktop_tests.blood` | Built-in retro/CRT background shader uniforms and Blood `extern service WinChrome` bindings to `native/win_chrome.c` |
| Shell (`shell/`) | `shell/state.blood`, `parser.blood`, `expand.blood`, `eval.blood`, `blocks.blood`, `repl.blood` | POSIX-style lexer/parser/expander (`|`, `|>`, `$VAR`, `$(...)`, `$((...))`, globs), pipeline & external runner, structured `if`/`elif`/`for`/`while`/`fn` block evaluator, `~/.crshrc`, and interactive `crsh` REPL |
| | `shell/rows.blood`, `ps_rows.blood`, `rows_tests.blood` | Typed row pipeline engine (`|>` with `filter`, `sort-by`, `take`, `select`, `to-jsonl`, numeric/null-last stable sorting, private `RowIdentity`) and `ps --all`/`--windows`/`--linux` collectors |
| | `shell/builtins_fs.blood`, `builtins_text.blood`, `builtins_net.blood`, `builtins_sys.blood` | Pure-Blood built-ins: filesystem (`ls`, `cat`, `head`/`tail`, `find`, `cp`, `test`, `tree`, `du`), text (`wc`, `grep`, `sort`, `uniq`, `cut`, `tr`, `replace`, `cols`, `seq`), TLS/data (`fetch`/`irm`/`iwr`, `json`, `sha256`/`sha1`), and system (`date`, `sleep`, `sysinfo`, `path`, `open`, `ps`, `kill`, Windows Terminal installer) |
| | `shell/dispatch.blood`, `dispatch_power.blood`, `platform.blood`, `readline.blood`, `finder.blood`, `shell_tests.blood`, `finder_tests.blood` | Built-in dispatch, PowerShell muscle-memory aliases, WSL/Windows interop, raw-mode PSReadLine replacement (`~/.crsh_history`, `Ctrl+R`, `Tab`, ghost suggestions), and cached `F1` interactive command finder |
| Code Mode & MCP (`codemode/`) | `codemode/ranking.blood`, `sdk_source.blood`, `sdk_gen.blood`, `bridge.blood` | Okapi BM25 tool ranker (`k1=1.2, b=0.75`), capability-sandboxed Blood SDK generator (`caps: [.Net, .Stdio, .Env]`), `// @options:` header, output spillover, and authenticated loopback HTTP bridge (`127.0.0.1:0` + 256-bit CSPRNG token) |
| | `codemode/mcp_config.blood`, `mcp_stdio.blood`, `mcp_http.blood`, `mcp_server.blood`, `codemode_tests.blood` | `.crimson/mcp.json` & `.crimson/codemode/catalog.json` stores, pooled stdio & HTTP JSON-RPC 2.0 MCP client, and 2-tool stdio MCP server (`crimson mcp-serve` exposing `run_blood` + `sdk_docs`) |
| Multi-CLI (`cli/`) | `cli/detect.blood`, `protocol.blood`, `opencode_sse.blood`, `opencode_warm.blood`, `onboarding.blood`, `cli_tests.blood` | Local AI CLI detection (`opencode`, `agy`, `muse` native `.exe`, `codex`), live streaming + `Esc` cancel, persistent warm `opencode serve` SSE daemon, OpenCode-first onboarding, multi-turn `<run_blood>` / `<sdk_docs>` protocol |
| OAuth (`auth/`) | `auth/store.blood`, `oauth_flow.blood`, `auth_tests.blood` | Pure-Blood RFC 7636 PKCE (`S256`), RFC 8628 Device Flow, loopback callback server, `.crimson/auth.json`, auto-refresh, native OS browser launcher |
| Pi-Core Harness (`pi/`) | `pi/ai.blood`, `skills.blood`, `themes_hooks.blood` | Unified model catalog + `.crimson/models.json`, `@aliases`, `ThinkingLevel` budgets, micro-USD cost tracking, native Anthropic `/v1/messages` SSE, `SKILL.md` discovery, Prompt Templates, 5 built-in + custom JSON Themes, `.crimson/hooks.json` & `.crimson/extensions/*.blood` |
| | `pi/durable.blood`, `rpc_codec.blood`, `rpc_runner.blood`, `pi_tests.blood` | SQLite branching session tree (`/tree`, `/fork`, `/compact`, Pi v3 JSONL), crash-resumable `durable_tasks` DAG, and headless Print (`-p`) / NDJSON (`--mode json`) / JSONL RPC (`--mode rpc`) engine |
| Agent, LLM & Tools | `agent.blood`, `agent_jobs.blood`, `llm.blood`, `llm_request.blood`, `llm_tests.blood` | Background `WorkerJob` loop unifying CLI & HTTP multi-turn Code Mode, ASK approvals, hooks, `/steer` draining, plus OpenAI-compatible & Gemini SSE request builders and parsers |
| | `tools/path_and_text.blood`, `fs_tools.blood`, `exec_tools.blood`, `tools_tests.blood` | 10 workspace-sandboxed tools (canonical path containment, `regex` search, globbing, line-numbered read, uniqueness-checked edit, unified diff, `crsh` runner, Git, HTML-stripped `web_fetch`) + `@file` expansion |
| | `session.blood`, `editor.blood` | Pure-Blood SQLite (`sql.sqlite` / `bsqlite`) session store, Markdown export, multi-line UTF-8 prompt buffer, and slash-command parser |
| TUI (`ui/`) | `ui/state.blood`, `scroll.blood`, `widgets.blood`, `view.blood`, `fx.blood` | Declarative `tui.View<AppMsg>` renderer, transcript scroll metrics, syntax-lexed code blocks, diffs, modals, file/model/command pickers, and animated `fx` brand ramps |
| | `ui/update.blood`, `update_worker.blood`, `commands.blood`, `events.blood`, `ui_tests.blood` | App message dispatch, background worker callbacks, slash-command execution, and raw keyboard/paste/mouse event handling |

## Runtime Topology & Security Boundaries

```text
  ┌──────────────────── Native GPU Window (desktop/) ─────────────────────────┐
  │  Tab 1: ◆ Crimson (--tui)           │  Tab 2: ❯ crsh (sh / --repl)        │
  │  ┌──────────────── scope ────────────────┐                                │
  │  │ Main Thread: tui.run(draw_app)        │  Pure-Blood PTY (ConPTY/UNIX)  │
  │  │  ├─ job_ch / approval_ch / steer_ch   │  Raw-mode readline + crsh v1.0 │
  │  │  └─ lock-free cancel Atomic<u64>      │                                │
  │  │           ▲  tx_ch + terminal.Waker   │                                │
  │  │           ▼                           │                                │
  │  │ Forked Worker: agent_worker_loop      │                                │
  │  │  ├─ HTTP SSE (Anthropic/OpenAI/Gemini)│                                │
  │  │  ├─ CLI Multi-Turn (opencode/agy/muse/codex)                           │
  │  │  └─ Sandboxed Blood Code Mode Bridge (127.0.0.1:0 + 256-bit Bearer)   │
  │  │       └─ `blood run --dev` in .crimson/codemode                        │
  │  │            caps: [.Net, .Stdio, .Env] ONLY (zero Fs/Process/FFI)       │
  │  │            -> fs_* / crsh / cli_run / search_tools / tasks / MCPs      │
  │  └───────────────────────────────────────┘                                │
  └───────────────────────────────────────────────────────────────────────────┘
```

## Verification & Headless Test Suite

Every subsystem is verified deterministically with zero live network or terminal required using swappable Blood service layers (`std.sys.MemFs`, `std.sys.Clock.Fixed`, `sql.sqlite.Memory`, `tui.TestApp`):
- `blood check` -> `ok`
- `blood lint` -> `ok: 0 lint findings`
- `blood test` -> **53 / 53 passed, 0 failed** (some results served from Blood's incremental cache)

### Security notes (current threat model)

- The Code Mode subprocess is capability-restricted (`caps: [.Net, .Stdio, .Env]`, no direct `Fs`/`Process`/FFI), but the authenticated loopback bridge re-exposes `fs_*`, `crsh`, `cli_run`, task and MCP tools to the agent. Treat it as a **mediated, audited boundary gated by Plan/Build and approval mode — not an OS sandbox** against a prompt-injected model.
- The bridge binds `127.0.0.1:0` with a per-run 256-bit CSPRNG bearer token and **fails closed** if token generation cannot produce 32 random bytes (it never falls back to a shared/default token).
- File tools resolve paths inside the workspace and reject absolute/drive-qualified paths and `..` escapes; the final canonical path is checked with `std.path.resolve`, which also follows symlinks/junctions so an in-workspace link cannot point outside the root.
- OAuth/API credentials are stored as plaintext JSON in `.crimson/auth.json` (default user-profile ACLs). Blood's TLS/crypto is pre-alpha and unaudited; for high-value accounts prefer environment variables or an external secret store.
