# Architecture

Crimson is written **100% in Blood** with zero C shims and zero external runtime dependencies. Every side effect—filesystem, networking, processes, clocks, CSPRNG, SQLite, and terminal I/O—is tracked explicitly through Blood's typed service/effect system (`needs { ... }` / `provide { ... }`).

## Module Map

| File | Responsibility |
|---|---|
| `package.blood` | Manifest declaring explicit capabilities (`Env`, `Fs`, `Net`, `Clock`, `Process`, `Random`, `Scheduler`, `Stdio`) and transitive grants |
| `main.blood` | CLI subcommands (`auth`), host service wiring (`http.Client.Reactor`, `sql.sqlite.Open`, `std.tasks.PoolTasks`), startup auto-OAuth, and structured `scope`/`fork` lifecycle |
| `config.blood` | Provider presets, env + `.crimson/config.json` loading/saving, CLI arg parsing, workspace context & Git branch detection |
| `auth.blood` | Pure-Blood RFC 7636 PKCE (`S256`), RFC 8628 Device Flow, loopback HTTP callback server (`127.0.0.1:0`), `.crimson/auth.json` store, browser launcher, and automatic token refresh |
| `llm.blood` | Streaming OpenAI-compatible and Gemini SSE clients (`http.Client.open` + `read_body`), native multi-turn tool-call encoding, reasoning/thinking extraction, token usage parsing, and cooperative cancellation |
| `tools.blood` | 10 workspace-sandboxed tools (`regex` search, globbing, line-numbered read, uniqueness-checked edit, unified diff generation, shell runner, Git status/diff, HTML-stripped `web_fetch`) and `@file` mention expansion |
| `agent.blood` | Background `WorkerJob` loop executing multi-turn LLM + tool loops and background OAuth flows, pushing live `AppMsg` events to the TUI |
| `session.blood` | Pure-Blood SQLite (`sql.sqlite` / `bsqlite`) schema, auto-migration, token accounting, Markdown export, and context compaction |
| `editor.blood` | UTF-8 multi-line prompt buffer (cursor row/col, history) and slash-command parser |
| `ui.blood` | Declarative `tui.View<AppMsg>` renderer: Crimson palette, `syntax`-lexed code blocks, colorized diff cards, thinking blocks, approval & OAuth modals, fuzzy file picker, and `Ctrl+K` command palette |

## Concurrency & Event Loop

```text
  ┌─────────────────────────── scope ────────────────────────────┐
  │                                                              │
  │  Main Thread: tui.run(...)                                   │
  │   ├─ Renders declarative View<AppMsg>                        │
  │   ├─ Handles keyboard/mouse/paste events                     │
  │   ├─ Sends WorkerJob (Chat / OAuthLogin) ──► job_ch ───┐     │
  │   ├─ Sends approval bool ──────────────────► approval_ch│    │
  │   └─ Stores cancel request ID ─────────────► Atomic<u64>│    │
  │                      ▲                                  ▼    │
  │                      │ tx_ch + terminal.Waker                │
  │                      │                                       │
  │  Forked Worker: agent_worker_loop(...)                       │
  │   ├─ Auto-refreshes OAuth tokens                             │
  │   ├─ Streams SSE via http.Client.Reactor (open + read_body)  │
  │   ├─ Runs 10 sandboxed tools / pauses for ASK approval       │
  │   └─ Runs loopback OAuth PKCE / Device Flow server           │
  └──────────────────────────────────────────────────────────────┘
```

- **Lock-free cancellation:** Pressing `Esc` writes the active request ID into a `Shared<Atomic<u64>>`. Both the SSE read loop and loopback callback accept loop poll this atomic with zero mutex contention.
- **Zero-blocking UI:** Network I/O, tool execution, and OAuth callbacks run on the forked worker and wake the TUI immediately via `terminal.Waker.wake()`.
- **Deterministic headless tests:** Every subsystem is verified under `blood test` using swappable service layers (`std.sys.MemFs`, `std.sys.Clock.Fixed`, `sql.sqlite.Memory`, `http.Client.Stub`, and `tui.TestApp`) with zero network or terminal required.
