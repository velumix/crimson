# ◆ Crimson

> **A 100% pure-Blood, OpenCode-style AI coding agent TUI**—compiled to a single native binary with zero garbage collector, automatic browser OAuth 2.0 PKCE sign-in, live SSE streaming, syntax highlighting, inline diffs, 10 workspace tools, and embedded SQLite sessions.

**[Documentation Site (GitHub Pages)](https://velumix.github.io/crimson/)** · **[Getting Started](docs/getting-started.md)** · **[OAuth 2.0 Guide](docs/oauth.md)** · **[Agent Tools](docs/tools.md)** · **[TUI Reference](docs/tui-reference.md)** · **[Architecture](docs/architecture.md)**

---

## Highlights

- **100% Pure Blood** — built directly on Blood's first-party `tui`, `terminal`, `http`, `http.tls`, `sql.sqlite`, `regex`, `syntax`, `md`, and `std.crypto` packages. Zero Node, Python, or Rust runtime dependencies.
- **Automatic Browser OAuth 2.0 PKCE** — on first run with no credentials, Crimson automatically binds `127.0.0.1:0`, opens your browser for RFC 7636 `S256` sign-in, stores credentials in `.crimson/auth.json`, and auto-refreshes OAuth Bearer tokens transparently. Also supports RFC 8628 Device Flow.
- **Multi-Provider Native Tool Calling & Streaming:**
  - **OpenAI-compatible** (OpenRouter, OpenAI, Ollama, LM Studio, DeepSeek, etc.) with native `tool_calls` / `role: "tool"` and `stream_options.include_usage`.
  - **Google Gemini** (`:streamGenerateContent?alt=sse`) with native `functionCall` / `functionResponse`, OAuth Bearer or API-key auth, and `usageMetadata`.
  - Live **Thinking / Reasoning** stream rendering (`reasoning_content` / Gemini `thought: true`) and live token counting.
- **10 Sandboxed Workspace Tools:**
  - Read-only (`PLAN` & `BUILD`): `list_files`, `glob_files`, `read_file`, `search_files` (regex + glob), `git_status` (with optional `git diff`), `web_fetch`.
  - Mutating (`BUILD` only, with optional `ASK` approval modal): `write_file`, `edit_file` (uniqueness-checked + colorized inline diff), `delete_file`, `run_command`.
- **OpenCode-Style Terminal UI:**
  - Crimson dark palette, collapsible sessions sidebar, multi-line composer (`Shift+Enter` / `Alt+Enter`), `syntax`-highlighted code blocks, colorized `+`/`-`/`@@` diffs, collapsible thinking/tool cards, `@file` mentions, fuzzy `Ctrl+P` file picker, fuzzy `Ctrl+K` command palette, instant `Esc` cancellation, and local SQLite persistence (`.crimson/sessions.db`).

## Quickstart

Requires the [Blood toolchain](https://blood-lang.org/) (`v0.0.26` or newer).

```powershell
git clone https://github.com/velumix/crimson.git
cd crimson

blood check
blood test
blood build crimson.main -o crimson.exe
.\crimson.exe
```

*(On macOS/Linux, build with `blood build crimson.main -o crimson && ./crimson`.)*

On first launch, Crimson opens your browser automatically for OAuth sign-in. Press `Esc` to skip and use local Ollama, or launch directly in local mode with `--provider ollama`.

## Documentation

| Guide | Contents |
|---|---|
| [Getting Started](docs/getting-started.md) | Installing Blood, building Crimson, automatic first-run OAuth, local Ollama/LM Studio setup |
| [OAuth 2.0 & Authentication](docs/oauth.md) | OpenRouter PKCE, Google Gemini OAuth + auto-refresh, custom OIDC & Device Flow, `crimson auth` CLI |
| [Agent Tools & Safety](docs/tools.md) | All 10 tools, workspace sandboxing, `BUILD`/`PLAN` modes, `AUTO`/`ASK` approvals, `@file` mentions |
| [TUI Reference](docs/tui-reference.md) | Every keybinding, every slash command, persistent config & workspace context |
| [Architecture](docs/architecture.md) | Module map, capability grants, structured `scope`/`fork` concurrency, headless testing |

> **Pre-alpha notice:** Blood is early pre-alpha (`0.x`) and its built-in TLS/crypto libraries are currently unaudited. Crimson is intended for personal/experimental local workflows rather than production-audited security environments.

## License

[MIT](LICENSE)
