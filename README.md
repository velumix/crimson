# Crimson

A 100% pure-**Blood** OpenCode-style AI coding agent TUI—compiled natively with zero garbage collector, zero external runtime dependencies, built-in OAuth 2.0 PKCE browser sign-in, live SSE streaming, syntax highlighting, inline diffs, 10 workspace tools, and SQLite session persistence.

## Features

- **100% Pure Blood** — built directly on Blood's first-party `tui`, `terminal`, `http`, `http.tls`, `sql.sqlite`, `regex`, `syntax`, `md`, and `std.crypto` packages.
- **Automatic Browser OAuth 2.0 PKCE** — launches your default browser automatically on first run (RFC 7636 `S256` + loopback `127.0.0.1` callback server + RFC 8628 Device Flow + transparent `refresh_token` auto-refresh).
- **Multi-Provider Native Tool Calling & Streaming:**
  - **OpenAI-compatible** (OpenRouter, OpenAI, Ollama, LM Studio, DeepSeek, etc.) with native `tool_calls` / `role: "tool"` and `stream_options.include_usage`.
  - **Google Gemini** (`:streamGenerateContent?alt=sse`) with native `functionCall` / `functionResponse`, OAuth Bearer or API-key auth, and `usageMetadata`.
  - Live **Thinking / Reasoning** stream rendering (`reasoning_content` / Gemini `thought: true`) and live token counting.
- **10 Sandboxed Workspace Tools:**
  - Read-only (`PLAN` & `BUILD`): `list_files`, `glob_files`, `read_file`, `search_files` (regex + glob filter), `git_status` (with optional `git diff`), `web_fetch`.
  - Mutating (`BUILD` only, with optional `ASK` approval modal): `write_file`, `edit_file` (uniqueness-checked + colorized inline diff), `delete_file`, `run_command`.
- **OpenCode-Style Terminal UI:**
  - Crimson dark theme, collapsible sessions sidebar, multi-line prompt composer (`Shift+Enter` / `Alt+Enter`), syntax-highlighted code blocks, colorized `+`/`-`/`@@` diffs, collapsible thinking/tool blocks, `@file` mentions, fuzzy `Ctrl+P` file picker, fuzzy `Ctrl+K` command palette, instant `Esc` cancellation, and local SQLite persistence (`.crimson/sessions.db`).

## Prerequisites

- [Blood toolchain](https://blood-lang.org/) (`v0.0.26` or newer)

## Build & Run

```sh
blood check
blood test
blood build crimson.main -o crimson
./crimson
```

On Windows:

```powershell
blood check
blood test
blood build crimson.main -o crimson.exe
.\crimson.exe
```

On first launch (with no saved credentials or API keys), Crimson automatically starts its local OAuth PKCE callback server and opens your browser to sign in. Press `Esc` to skip and use local Ollama, or pass `--provider ollama` / `--no-auto-login`.

## CLI Usage

```sh
crimson [options]
crimson auth login [openrouter|google|custom] [--client-id ID] [--client-secret SECRET]
crimson auth status
crimson auth refresh [provider]
crimson auth logout [provider|all]
```

Key options:
- `--provider <preset>` — `ollama` | `lmstudio` | `openai` | `openrouter` | `gemini`
- `--model <name>` — Override model ID
- `--base-url <url>` — Override API endpoint
- `--workspace <dir>` — Target workspace directory (default: `.`)
- `--plan` / `--build` — Start in read-only `PLAN` or full `BUILD` mode
- `--ask` / `--auto` — Require interactive approval before mutating tools or auto-approve
- `--no-auto-login` — Skip automatic browser OAuth on unauthenticated startup

## Keybindings & Slash Commands

- **Shortcuts:** `Enter` send · `Shift+Enter` / `Alt+Enter` newline · `Tab` toggle `BUILD`/`PLAN` · `Ctrl+A` toggle `AUTO`/`ASK` approvals · `Ctrl+P` `@file` picker · `Ctrl+K` command palette · `Ctrl+B` sidebar · `Ctrl+O` toggle thinking · `Ctrl+T` expand tools · `Esc` cancel stream/modal · `PgUp`/`PgDn` or mouse wheel scroll · `Ctrl+C` quit
- **Slash commands:** `/login [openrouter|google|custom]`, `/logout`, `/auth`, `/provider <preset>`, `/model <id>`, `/url <url>`, `/key <key>`, `/mode build|plan`, `/approve auto|ask`, `/new`, `/rename <title>`, `/delete`, `/compact`, `/export [file.md]`, `/files`, `/save`, `/clear`, `/help`, `/quit`

> **Note:** Blood is early pre-alpha (`0.x`) and its built-in TLS/crypto libraries are currently unaudited. Crimson is intended for local/experimental use rather than production-audited security environments.

## License

MIT
