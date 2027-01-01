# ◆ Crimson `v0.3.1`

> **A Blood-native standalone GPU terminal, AI coding agent, the Crimson agent harness, universal Blood Code Mode framework, and `crsh` shell** — all application logic is written in Blood, with a small Win32 C/FFI layer for frameless window, tray and console chrome. It compiles to native executables with zero garbage collector and zero Node/Python/PowerShell runtime dependencies.

**[Documentation Site (GitHub Pages)](https://velumix.github.io/crimson/)** · **[Getting Started](docs/getting-started.md)** · **[Blood Code Mode & MCP](docs/codemode.md)** · **[Crimson Shell (`crsh`)](docs/crsh.md)** · **[OAuth & Multi-CLI](docs/oauth.md)** · **[Agent Tools](docs/tools.md)** · **[TUI Reference](docs/tui-reference.md)** · **[Architecture](docs/architecture.md)**

---

## Highlights

- **Standalone Native GPU Desktop GUI & Terminal (`src/desktop/`)** — Opens its own Win32/D3D12 native GPU window (`pkg/ui` + `pkg/ui.terminal` + `pkg/pty`) with an in-process **Native GPU Agent GUI** (collapsible sessions sidebar, **Hybrid Kinetic Dot-Matrix Display** switchable between LED Grid / 3D Flip-Dot / Particle Swarm across 6 morphing scenes, native typography, copyable Markdown code blocks, colorized tool diffs, native prompt composer & overlay modals — zero PTY wrapper!) alongside `❯ crsh` & `❯ Linux` GPU terminal tabs, side-by-side Split View (`Ctrl+Shift+\`), font zoom, and `--tui` inline fallback. Never hosted inside PowerShell or Windows Terminal.
- **Universal Blood Code Mode (`src/codemode/`)** — Eliminates raw MCP schema bloat by compiling agent-authored Blood scripts inside a capability-sandboxed package (`caps: [.Net, .Stdio, .Env]` — zero direct `.Fs`/`.Process`/`FFI`) wired to an authenticated loopback bridge (`127.0.0.1:0` + 256-bit CSPRNG token):
  - **Works across every backend:** native 2-tool calling (`run_blood`, `sdk_docs`) on HTTP APIs **and** multi-turn `<run_blood>` / `<sdk_docs>` execution across all 4 CLI backends (`opencode`, `antigravity`, `muse`, `chatgpt`).
  - **Typed MCP-to-Blood SDK + Okapi BM25 Discovery:** introspects stdio & HTTP MCP servers from `.crimson/mcp.json` into typed Blood structs/wrappers (`mcp_<server>_<tool>`) in `.crimson/codemode/sdk.blood`, ranked with Pi-CodeMode Okapi BM25 (`k1=1.2`, `b=0.75`).
  - **2-Tool Stdio MCP Server (`crimson mcp-serve`):** exposes only `run_blood` and `sdk_docs` over MCP JSON-RPC 2.0 (newline & `Content-Length` framing) so any external IDE/CLI can plug into Crimson's Blood Code Mode.
  - **Direct Execution Everywhere:** in-TUI `/blood <code>` (single & multiline), CLI stdin `crimson codemode run -`, and `crimson --mode rpc` (`run_blood`, `sdk_docs`, `sync_mcp`).
- **Bundled 100% Pure-Blood PowerShell-Replacing Shell (`crsh` `v1.0.0`, `src/shell/`)** — Full interactive line editor (`src/shell/readline.blood` & `src/shell/finder.blood`: `F1` fuzzy command finder, history, `Ctrl+R`, `Tab` completion, ghost autosuggestions), typed row pipelines (`|>` with `ps --all|--windows|--linux`, `filter`, `sort-by`, `take`, `select`, `to-jsonl`), control flow (`if/elif/for/while`), user functions (`fn`), `$((...))` arithmetic, `~/.crshrc`, native TLS `fetch`/`irm`/`iwr`, `json`, `sha256`/`sha1`, `tree`, `du`, `ps`/`kill`, PowerShell aliases (`dir`, `gci`, `gc`, `sls`, `Get-FileHash`, ...), and `crsh install-shell` for Windows Terminal.
- **OpenCode-First Onboarding & Multi-CLI Switching (`src/cli/`)** — Guided `/setup` wizard uses **OpenCode** first, then switches seamlessly across **OpenCode (`opencode`)**, **Antigravity (`agy`)**, **Muse (`muse`)**, and **ChatGPT / Codex (`codex`)** with live streaming, `Esc` cancel, and cross-CLI delegation via `cli_list()` / `cli_run(...)` in Blood Code Mode.
- **Crimson Harness, 100% in Pure Blood (`src/harness/`)** — Crimson’s own agent harness (branching sessions, durable task DAG, skills/templates/hooks, unified model catalog, Code Mode). Its architecture was originally inspired by `earendil-works/pi` (MIT) and has since diverged into Crimson’s Blood-native implementation:
  - **Unified Multi-Provider AI (`src/harness/ai.blood`, `src/agent/llm.blood`):** Native Anthropic `/v1/messages` SSE + extended thinking (`off..xhigh`), OpenAI-compatible (`openai`, `openrouter`, `xai`, `groq`, `ollama`, `lmstudio`, `llamacpp`), Google Gemini SSE, unified model catalog + `.crimson/models.json`, `@aliases` (`@smart`, `@code`, `@fast`, `@gpt`, `@gemini`, `@local`), micro-USD cost tracking, and automatic browser OAuth 2.0 PKCE (`src/auth/`).
  - **Extensible Harness (`src/harness/skills.blood`, `src/harness/themes_hooks.blood`):** `SKILL.md` discovery (`/skills`, `/skill:<name>`), Prompt Templates (`$1`, `${1:-default}`), 5 built-in + custom JSON themes (`/theme`), `.crimson/hooks.json` & `.crimson/extensions/*.blood`, `/reload`, and mid-run `/steer`.
  - **Branching Sessions & Durable Task DAG (`src/harness/durable.blood`):** SQLite tree-structured sessions (`/tree`, `/fork`, non-destructive `/compact`, Pi v3 `/export-jsonl`) plus crash-resumable `durable_tasks` DAG (`/tasks`, `crimson task`).
  - **Headless & RPC Modes (`src/harness/rpc_codec.blood`, `src/harness/rpc_runner.blood`):** Print mode (`crimson -p`), NDJSON event stream (`crimson --mode json`), and bidirectional stdin/stdout JSONL RPC daemon (`crimson --mode rpc`).

## Quickstart

Requires the [Blood toolchain](https://blood-lang.org/) — developed and verified with `v0.0.28` (the exact dependency revisions are pinned in `package.lock`; earlier `0.x` releases are not guaranteed to work).

```powershell
git clone https://github.com/velumix/crimson.git
cd crimson

blood check
blood lint
blood test

# Build Crimson (GPU desktop GUI + AI agent), standalone crsh shell, and Pure-Blood GPU installer
blood build --release -o crimson.exe
blood build crimson.sh.main --release -o crsh.exe
blood build crimson.setup.main --release -o crimson-setup.exe

.\crimson.exe
```

*(On macOS/Linux, omit `.exe`: `blood build --release -o crimson && ./crimson`.)*

### Everyday Commands

On Windows, use **Ctrl+Shift+L** to open a Linux tab through WSL. From standalone `crsh`, [combine Windows and Linux tools](docs/crsh.md#combine-windows-and-linux-tools) in one command, such as `win git ls-files | linux grep -E '\.blood$' | wc -l`.

```powershell
crimson                                   # Launch native GPU window (◆ Crimson + ❯ crsh tabs)
crimson --tui                             # Run inline inside an existing terminal
crimson setup                             # OpenCode-first onboarding + Blood Code Mode init
crimson cli list                          # Inspect OpenCode, Antigravity, Muse, ChatGPT CLIs
crimson update --check                    # Check GitHub Releases for newer Crimson builds
crimson -p "Summarize this workspace"     # Non-interactive print mode (with Blood Code Mode)
crimson --mode json "Check git status"    # NDJSON event stream
crimson --mode rpc                        # Stdin/stdout JSONL RPC daemon
crimson mcp-serve                         # 2-tool stdio MCP server (run_blood + sdk_docs)
crimson codemode run -                    # Execute Blood Code Mode script from stdin
crsh install-shell                        # Register crsh as Windows Terminal default profile
```

## Documentation

| Guide | Contents |
|---|---|
| [Getting Started](docs/getting-started.md) | Installing Blood, building `crimson` & `crsh`, OpenCode-first onboarding, local/cloud providers |
| [Blood Code Mode & MCP](docs/codemode.md) | Sandboxed Blood SDK, multi-turn CLI protocol, BM25 discovery, `.crimson/mcp.json`, `crimson mcp-serve`, RPC |
| [Crimson Shell (`crsh`)](docs/crsh.md) | Pure-Blood PowerShell replacement, interactive readline, control flow, native TLS/JSON/crypto built-ins |
| [OAuth 2.0 & Multi-CLI](docs/oauth.md) | OpenCode/Antigravity/Muse/ChatGPT CLIs, OpenRouter/Google PKCE, custom OIDC & Device Flow, API keys |
| [Agent Tools & Safety](docs/tools.md) | Code Mode vs 10 classic tools, workspace sandboxing, `BUILD`/`PLAN`, `AUTO`/`ASK`, hooks, `@file` |
| [TUI & CLI Reference](docs/tui-reference.md) | Desktop shortcuts, TUI keybindings, all slash commands (`/blood`, `/tree`, `/fork`, `/tasks`, `/theme`), config files |
| [Architecture](docs/architecture.md) | Modular Blood layout (`src/` with 11 domain subfolders, 93 source files), native GPU Agent GUI + kinetic dot-matrix art + PTY terminal split, Pure-Blood GPU installer, capability grants, loopback sandbox bridge, 62/62 headless tests |

> **Pre-alpha notice:** Blood is early pre-alpha (`0.x`) and its built-in TLS/crypto libraries are currently unaudited. Crimson is intended for personal/experimental local workflows rather than production-audited security environments.

## License

[MIT](LICENSE)
