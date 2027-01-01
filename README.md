# ◆ Crimson `v0.3.1`

> **A Blood-native GPU AI coding studio, universal Blood Code Mode runtime, Pure-Blood GPU installer, and `crsh` shell** — all application logic is written in Blood, with a small Win32 C/FFI layer for frameless window/tray chrome and registry/shortcut hooks. Compiles to native executables with zero Electron, zero garbage collector, and zero Node/Python/PowerShell runtime dependencies.

**[Documentation Site (GitHub Pages)](https://velumix.github.io/crimson/)** · **[Getting Started](docs/getting-started.md)** · **[Blood Code Mode & MCP](docs/codemode.md)** · **[Crimson Shell (`crsh`)](docs/crsh.md)** · **[OAuth & Multi-CLI](docs/oauth.md)** · **[Agent Tools](docs/tools.md)** · **[Studio & CLI Reference](docs/tui-reference.md)** · **[Architecture](docs/architecture.md)**

---

## Highlights

- **Native GPU AI Coding Studio (`src/gui/`, default)** — Opens directly into its own Direct3D 12 native window (`pkg/ui` + `pkg/syntax`) with freestanding transparent Ruby Crystal iconography:
  - **Editorial Open-Canvas Chat:** Right-aligned prompt pills, borderless Markdown prose, syntax-lexed code blocks, and per-edit collapsible unified diffs.
  - **Organized Multi-Worker & Blood Code Mode Trees:** Colored vertical-rail timelines for parallel CLI workers (`OpenCode`, `Antigravity`, `Muse`, `ChatGPT`) and grouped collapsible Blood Code Mode tool runs.
  - **Unified Floating Composer Capsule:** Integrated status strip, seamless theme-adaptive controls across 5 built-in + custom JSON themes, and a zero-jitter smoothly breathing `1.5 pt` GPU caret.
  - **Restrained HLSL Dot-Matrix Atmosphere (`src/desktop/retro_shader.blood`):** Centered dot-matrix startup boot loader (`0x52`), minimalist 2-ink `CRIMSON` welcome plaque (`0x50`), borderless `6×3` streaming micro-LEDs (`0x51`), 1 px active stream hairline (`0x4D`), static architectural drafting grid (`0x53`), and critically-damped spring sidebar & dockable `crsh` / WSL terminal drawer (`Ctrl+`` / `Ctrl+J`).
  - **Every Mode in One Binary:** Legacy multi-tab GPU terminal (`--terminal`, `src/desktop/`), inline console TUI (`--tui`, `src/ui/`), and deterministic headless D3D12 visual capture (`--gui-screenshot`, `--gui-scene`, `--gui-frames`).
- **100% Pure-Blood GPU Installer (`src/setup/`, `installer/`)** — Zstd + SHA-256 verified self-extracting Windows installer (`dist\Crimson-Setup-0.3.1-x64.exe`, zero Inno Setup, zero admin UAC prompt) with freestanding transparent Ruby Crystal icons (`crimson.ico`, `crsh.ico`, `blood-file.ico`) and embedded straight-alpha RGBA chrome artwork.
- **Universal Blood Code Mode (`src/codemode/`)** — Eliminates raw MCP schema bloat by compiling agent-authored Blood scripts inside a capability-sandboxed package (`caps: [.Net, .Stdio, .Env]` — zero direct `.Fs`/`.Process`/`FFI`) wired to an authenticated loopback bridge (`127.0.0.1:0` + 256-bit CSPRNG token):
  - **Works across every backend:** native 2-tool calling (`run_blood`, `sdk_docs`) on HTTP APIs **and** multi-turn `<run_blood>` / `<sdk_docs>` execution across all 4 CLI backends (`opencode`, `antigravity`, `muse`, `chatgpt`).
  - **Typed MCP-to-Blood SDK + Okapi BM25 Discovery:** introspects stdio & HTTP MCP servers from `.crimson/mcp.json` into typed Blood structs/wrappers (`mcp_<server>_<tool>`) in `.crimson/codemode/sdk.blood`, ranked with Okapi BM25 (`k1=1.2`, `b=0.75`).
  - **2-Tool Stdio MCP Server (`crimson mcp-serve`):** exposes only `run_blood` and `sdk_docs` over MCP JSON-RPC 2.0 (newline & `Content-Length` framing) so any external IDE/CLI can plug into Crimson's Blood Code Mode.
  - **Direct Execution Everywhere:** in-Studio/TUI `/blood <code>` (single & multiline), CLI stdin `crimson codemode run -`, and `crimson --mode rpc` (`run_blood`, `sdk_docs`, `sync_mcp`).
- **Bundled 100% Pure-Blood PowerShell-Replacing Shell (`crsh` `v1.0.0`, `src/shell/`)** — Full interactive line editor (`src/shell/readline.blood` & `src/shell/finder.blood`: `F1` fuzzy command finder, history, `Ctrl+R`, `Tab` completion, ghost autosuggestions), typed row pipelines (`|>` with `ps --all|--windows|--linux`, `filter`, `sort-by`, `take`, `select`, `to-jsonl`), control flow (`if/elif/for/while`), user functions (`fn`), `$((...))` arithmetic, `~/.crshrc`, native TLS `fetch`/`irm`/`iwr`, `json`, `sha256`/`sha1`, `tree`, `du`, `ps`/`kill`, PowerShell aliases (`dir`, `gci`, `gc`, `sls`, `Get-FileHash`, ...), and `crsh install-shell` for Windows Terminal.
- **OpenCode-First Onboarding & Multi-CLI Switching (`src/cli/`)** — Guided `/setup` wizard uses **OpenCode** first, lets you pick Cloud/OAuth/Local models straight from the modal, and switches seamlessly across **OpenCode (`opencode`)**, **Antigravity (`agy`)**, **Muse (`muse`)**, and **ChatGPT / Codex (`codex`)** with live streaming, `Esc` cancel, and cross-CLI delegation via `cli_list()` / `cli_run(...)` in Blood Code Mode.
- **Crimson Harness, 100% in Pure Blood (`src/harness/`)** — Crimson’s own agent harness (branching sessions, durable task DAG, skills/templates/hooks, unified model catalog, Code Mode). Its architecture was originally inspired by `earendil-works/pi` (MIT) and has since diverged into Crimson’s Blood-native implementation:
  - **Unified Multi-Provider AI (`src/harness/ai.blood`, `src/agent/llm.blood`):** Native Anthropic `/v1/messages` SSE + extended thinking (`off..xhigh`), OpenAI-compatible (`openai`, `openrouter`, `xai`, `groq`, `ollama`, `lmstudio`, `llamacpp`), Google Gemini SSE, unified model catalog + live `/models` discovery + `.crimson/models.json`, `@aliases` (`@smart`, `@code`, `@fast`, `@gpt`, `@gemini`, `@local`), micro-USD cost tracking, and automatic browser OAuth 2.0 PKCE (`src/auth/`).
  - **Extensible Harness (`src/harness/skills.blood`, `src/harness/themes_hooks.blood`):** `SKILL.md` discovery (`/skills`, `/skill:<name>`), Prompt Templates (`$1`, `${1:-default}`), 5 built-in + custom JSON themes (`/theme`), `.crimson/hooks.json` & `.crimson/extensions/*.blood`, `/reload` (plus automatic live file watcher), and mid-run `/steer`.
  - **Branching Sessions & Durable Task DAG (`src/harness/durable.blood`):** SQLite tree-structured sessions (`/tree`, `/fork`, non-destructive `/compact`, Pi v3 `/export-jsonl`) plus crash-resumable `durable_tasks` DAG (`/tasks`, `crimson task`).
  - **Headless & RPC Modes (`src/harness/rpc_codec.blood`, `src/harness/rpc_runner.blood`):** Print mode (`crimson -p`), NDJSON event stream (`crimson --mode json`), and bidirectional stdin/stdout JSONL RPC daemon (`crimson --mode rpc`).

## Quickstart

Requires the [Blood toolchain](https://blood-lang.org/) — developed and verified with `v0.0.28` (the exact dependency revisions are pinned in `package.lock`; earlier `0.x` releases are not guaranteed to work).

```powershell
git clone https://github.com/velumix/crimson.git
cd crimson

blood check
blood lint --dead --entry crimson.main --entry crimson.sh.main --entry crimson.setup.main
blood test

# Build Crimson Native GPU Studio, standalone crsh shell, and Pure-Blood GPU installer
blood build --release -o crimson.exe
blood build crimson.sh.main --release -o crsh.exe
blood build crimson.setup.main --release -o crimson-setup.exe

.\crimson.exe
```

To build and pack the self-extracting Pure-Blood Windows installer (`dist\Crimson-Setup-0.3.1-x64.exe` — Zstd + SHA-256 verified, zero Inno Setup):

```powershell
.\installer\build-installer.ps1
```

*(On macOS/Linux, omit `.exe`: `blood build --release -o crimson && ./crimson`.)*

### Everyday Commands

In the Studio, press **`Ctrl+``** or **`Ctrl+J`** to toggle the dockable `crsh` / WSL terminal drawer. From standalone `crsh`, [combine Windows and Linux tools](docs/crsh.md#combine-windows-and-linux-tools) in one command, such as `win git ls-files | linux grep -E '\.blood$' | wc -l`.

```powershell
crimson                                                 # Launch Native GPU Coding Studio (default)
crimson --terminal                                      # Launch legacy multi-tab GPU terminal
crimson --tui                                           # Run inline inside an existing terminal
crimson --gui-screenshot out.png --gui-scene workers    # Render deterministic D3D12 Studio capture
crimson setup                                           # OpenCode-first onboarding + Blood Code Mode init
crimson cli list                                        # Inspect OpenCode, Antigravity, Muse, ChatGPT CLIs
crimson update --check                                  # Check GitHub Releases for newer Crimson builds
crimson -p "Summarize this workspace"                   # Non-interactive print mode (with Blood Code Mode)
crimson --mode json "Check git status"                  # NDJSON event stream
crimson --mode rpc                                      # Stdin/stdout JSONL RPC daemon
crimson mcp-serve                                       # 2-tool stdio MCP server (run_blood + sdk_docs)
crimson codemode run -                                  # Execute Blood Code Mode script from stdin
crsh install-shell                                      # Register crsh as Windows Terminal default profile
```

## Documentation

| Guide | Contents |
|---|---|
| [Getting Started](docs/getting-started.md) | Installing Blood, building `crimson`, `crsh`, & Pure-Blood GPU installer, OpenCode-first onboarding, providers |
| [Blood Code Mode & MCP](docs/codemode.md) | Sandboxed Blood SDK, multi-turn CLI protocol, BM25 discovery, `.crimson/mcp.json`, `crimson mcp-serve`, RPC |
| [Crimson Shell (`crsh`)](docs/crsh.md) | Pure-Blood PowerShell replacement, interactive readline, control flow, native TLS/JSON/crypto built-ins |
| [OAuth 2.0 & Multi-CLI](docs/oauth.md) | OpenCode/Antigravity/Muse/ChatGPT CLIs, OpenRouter/Google PKCE, custom OIDC & Device Flow, API keys |
| [Agent Tools & Safety](docs/tools.md) | Code Mode vs 10 classic tools, workspace sandboxing, `BUILD`/`PLAN`, `AUTO`/`ASK`, hooks, `@file` |
| [Studio, TUI & CLI Reference](docs/tui-reference.md) | Studio shortcuts, `--gui-screenshot`, legacy `--terminal`, TUI keybindings, slash commands, config files |
| [Architecture](docs/architecture.md) | Modular Blood layout (`src/` with 12 domain subfolders, 97 source files), Native GPU Studio (`src/gui/`), Pure-Blood GPU installer (`src/setup/`), capability grants, loopback sandbox bridge, 67/67 headless tests |

> **Pre-alpha notice:** Blood is early pre-alpha (`0.x`) and its built-in TLS/crypto libraries are currently unaudited. Crimson is intended for personal/experimental local workflows rather than production-audited security environments.

## License

[MIT](LICENSE)
