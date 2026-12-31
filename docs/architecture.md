# Architecture

Crimson `v0.3.0` is written **in Blood** across **28 source files** (23 feature modules plus entry points, FFI declarations, and desktop/shell helpers), with a small **Win32 C/FFI chrome layer** (`native/win_chrome.c`, stubbed on macOS/Linux), zero garbage collector, and zero Node/Python/PowerShell runtime dependencies. Host side effects—ConPTY/PTY, filesystem, networking, TLS, child processes, CSPRNG, clocks, and SQLite—are tracked explicitly through Blood's typed capability/effect system (`needs { ... }` / `provide { ... }`); the frameless window, tray and console-attachment chrome is the one native C/FFI surface.

## Module Map (Blood source files)

| Area | File | Responsibility |
|---|---|---|
| Entry & Desktop | `package.blood` | Package manifest declaring explicit capabilities (`Env`, `Fs`, `Net`, `Clock`, `Process`, `Random`, `Scheduler`, `Stdio`) and transitive grants |
| | `main.blood` | Unified CLI dispatcher (`--desktop`, `--tui`, `-p`, `--mode json/rpc`, `setup`, `cli`, `task`, `codemode`, `mcp`, `mcp-serve`, `sh`, `auth`) and structured `scope`/`fork` host wiring |
| | `desktop.blood` | Standalone GPU desktop terminal (`pkg/ui` + `pkg/ui.terminal` + `pkg/pty`), multi-tab (`◆ Crimson` + `❯ crsh`), Split View, zoom, linear PTY ownership |
| | `sh_main.blood` | Standalone `crsh.exe` / `crsh` binary entry point (GPU window, `--repl`, `-c`, script execution, `install-shell`) |
| Shell (`crsh` v1.0) | `shell.blood` | POSIX-style lexer/parser/evaluator (`\|`, `&&`, `\|\|`, redirects, `$VAR`, `$(...)`, core built-ins, `PATH` resolution) |
| | `shell_power.blood` | Control flow (`if`/`for`/`while`), user functions (`fn`), `$((...))` arithmetic, aliases, `~/.crshrc`, native TLS `fetch`/`irm`/`iwr`, `json`, `sha256`/`sha1`, `tree`, `du`, `ps`/`kill`, PowerShell aliases, Windows Terminal installer |
| | `shell_readline.blood` | Raw-mode interactive PSReadLine replacement via `terminal.Host` (persistent `~/.crsh_history`, `Ctrl+R`, `Tab` completion, ghost suggestions) |
| Blood Code Mode & MCP | `codemode.blood` | Capability-sandboxed Blood SDK generator (`caps: [.Net, .Stdio, .Env]`), Okapi BM25 tool ranker (`k1=1.2, b=0.75`), authenticated loopback HTTP bridge (`127.0.0.1:0` + 128-bit CSPRNG token), `// @options:` header, output spillover |
| | `mcp_client.blood` | Stdio & HTTP JSON-RPC 2.0 MCP client, `.crimson/mcp.json` store, schema introspection & `.crimson/codemode/catalog.json` cache |
| | `mcp_server.blood` | Pure-Blood 2-tool stdio MCP server (`crimson mcp-serve` exposing `run_blood` + `sdk_docs`, newline & `Content-Length` framing) |
| Multi-CLI & AI | `cli_providers.blood` | Local AI CLI detection (`opencode`, `agy`, `muse` native `.exe`, `codex`), live streaming + `Esc` cancel, OpenCode-first onboarding, multi-turn `<run_blood>` / `<sdk_docs>` protocol |
| | `pi_ai.blood` | Unified model catalog + `.crimson/models.json`, `@aliases`, `ThinkingLevel` budgets, micro-USD cost tracking, native Anthropic `/v1/messages` SSE protocol |
| | `llm.blood` | Streaming OpenAI-compatible & Google Gemini SSE clients, native 2-tool Code Mode & 10-tool classic schemas, reasoning extraction |
| | `auth.blood` | Pure-Blood RFC 7636 PKCE (`S256`), RFC 8628 Device Flow, loopback callback server, `.crimson/auth.json`, auto-refresh, native OS browser launcher (`rundll32`/`explorer`, zero PowerShell) |
| Pi-Core Harness | `pi_harness.blood` | `SKILL.md` progressive discovery, Prompt Templates (`$1`, `${1:-default}`, `${@:N:L}`), 5 built-in + custom JSON Themes, `.crimson/hooks.json` & `.crimson/extensions/*.blood` |
| | `pi_durable.blood` | SQLite branching session tree (`session_entries`, `session_branch_state`), `/tree`, `/fork`, non-destructive `/compact`, Pi v3 JSONL export, crash-resumable `durable_tasks` DAG |
| | `pi_rpc.blood` | Unified multi-turn headless engine powering Print (`-p`), NDJSON (`--mode json`), and stdin/stdout JSONL RPC (`--mode rpc`) with request-ID correlation, steering/follow-up queues, and Code Mode RPC commands |
| Agent, Tools & TUI | `agent.blood` | Background `WorkerJob` loop unifying CLI & HTTP multi-turn Code Mode, ASK approvals, hooks, direct `!cmd` / `/blood` / extension runs, and `/steer` draining |
| | `tools.blood` | 10 workspace-sandboxed tools (`regex` search, globbing, line-numbered read, uniqueness-checked edit, unified diff, `crsh` runner, Git, HTML-stripped `web_fetch`) + `@file` expansion |
| | `config.blood` | Provider presets, env + `.crimson/config.json` persistence, CLI arg parsing, workspace/Git discovery |
| | `session.blood` | Pure-Blood SQLite (`sql.sqlite` / `bsqlite`) session & message store, Markdown export, compaction |
| | `editor.blood` | UTF-8 multi-line prompt buffer (cursor row/col, history) and slash-command parser (including multiline `/blood`) |
| | `fx.blood` | Pure cell-TUI text-effects kit: integer RGB mixing, seamless brand ramp, per-character shimmer/sweep/glitch titles and labels, neon gem, color-cycling spinner and flowing gradient rule, all rendered via `v.rich`/`v.span`; used by the welcome hero and the live THINKING/CRIMSON/top-bar headers |
| | `ui.blood` | Declarative `tui.View<AppMsg>` renderer: themed palettes, `syntax`-lexed code blocks, colorized diffs, thinking/tool cards, onboarding/OAuth/approval modals, `Ctrl+P` file picker, `Ctrl+K` palette |
| | `desktop_components.blood` | Reusable GPU desktop tab/sidebar/chrome widgets shared by `desktop.blood` |
| | `retro_shader.blood` | Built-in retro/CRT background shader and uniform plumbing for the GPU window |
| | `shell_platform.blood` | Platform shell integration: WSL/Windows interop, environment and path helpers for `crsh` |
| | `win_chrome.blood` | Blood `extern service WinChrome` declarations bound to `native/win_chrome.c` (frameless window, tray, console attach) |

## Runtime Topology & Security Boundaries

```text
  ┌──────────────────── Native GPU Window (desktop.blood) ────────────────────┐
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
  │  │  └─ Sandboxed Blood Code Mode Bridge (127.0.0.1:0 + 128-bit Bearer)   │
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
- `blood test` -> **37 / 37 passed, 0 failed** (some results served from Blood's incremental cache)

### Security notes (current threat model)

- The Code Mode subprocess is capability-restricted (`caps: [.Net, .Stdio, .Env]`, no direct `Fs`/`Process`/FFI), but the authenticated loopback bridge re-exposes `fs_*`, `crsh`, `cli_run`, task and MCP tools to the agent. Treat it as a **mediated, audited boundary gated by Plan/Build and approval mode — not an OS sandbox** against a prompt-injected model.
- The bridge binds `127.0.0.1:0` with a per-run 256-bit CSPRNG bearer token and **fails closed** if token generation cannot produce 16 random bytes (it never falls back to a shared/default token).
- File tools resolve paths inside the workspace and reject absolute/drive-qualified paths and `..` escapes; the final canonical path is checked with `std.path.resolve`, which also follows symlinks/junctions so an in-workspace link cannot point outside the root.
- OAuth/API credentials are stored as plaintext JSON in `.crimson/auth.json` (default user-profile ACLs). Blood's TLS/crypto is pre-alpha and unaudited; for high-value accounts prefer environment variables or an external secret store.
