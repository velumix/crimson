# TUI, Desktop & CLI Reference

Crimson ships with a **standalone native GPU GUI & terminal** (`src/desktop/`, running the Agent directly on `pkg/ui` alongside `crsh`/`Linux` PTY panes), an inline **TUI** fallback (`--tui`, `src/ui/`), and **headless CLI / JSON / RPC modes** (`src/harness/rpc_runner.blood`, `src/main.blood`).

## Native Desktop Window Shortcuts (`crimson` / `crsh`)

| Shortcut / Button | Action |
|---|---|
| `Ctrl+Tab` / `Ctrl+Shift+Tab` | Cycle open desktop tabs (`◆ Crimson`, `❯ crsh`, ...) |
| `Ctrl+Shift+T` / `+ crsh` | Open a new pure-Blood `crsh` shell tab |
| `Ctrl+Shift+L` / `+ Linux` | Open the [WSL shell](crsh.md#combine-windows-and-linux-tools) in the desktop workspace on Windows |
| `Ctrl+Shift+N` / `+ Agent` | Open a new `◆ Crimson` agent tab |
| `Ctrl+Shift+\` / `◫ Split` | Toggle side-by-side Split View (e.g. Agent + `crsh`) |
| `Ctrl+Shift+W` / `×` | Close active tab |
| `Ctrl+Shift+F` / `F Find` | Open search in the active terminal pane |
| `Ctrl+Shift+C` / `C Copy` | Copy selected terminal text |
| `Ctrl+Shift+V` / `V Paste` | Paste using the terminal's usual paste checks |
| `Ctrl+Shift+B` / `B FX` | Cycle the pixel skyline through Motion, Still and Off on supported Windows desktops |
| `Ctrl+=` / `Ctrl+-` / `Ctrl+0` | Zoom monospace font in / out / reset |

*(Pass `--tui` to run Crimson inline inside an existing terminal instead of opening a desktop window.)*

The active tab has a graphite background and a blue dot. Other tabs show time since last focus. Hover a tab to reveal its close button. On narrow windows, the tab counter advances to the next tab. The agent sidebar uses the same selection marker and shows time since each saved session was updated.

The 26-point bottom bar hosts quick pane tools (`Find`, `Copy`, `Paste`, `FX`) alongside the pixel skyline in spare width, so toggling FX never changes the terminal grid. Motion runs smoothly at 60 FPS and pauses when the window loses focus. Set `CRIMSON_FX=still` or `CRIMSON_FX=off` before launch to choose a quieter default.

## TUI Keybindings

| Shortcut | Action |
|---|---|
| `Enter` | Send prompt (or confirm selected modal item) |
| `Shift+Enter` / `Alt+Enter` | Insert newline in multi-line prompt composer (supports multiline `/blood`) |
| `Tab` | Toggle `BUILD` / `PLAN` mode |
| `Ctrl+A` | Toggle `AUTO` / `ASK` tool approval mode |
| `Ctrl+P` | Open fuzzy `@file` workspace picker |
| `Ctrl+K` or `F1` | Open fuzzy Command Palette |
| `Ctrl+B` | Toggle left sessions sidebar |
| `Ctrl+N` | Start a new SQLite chat session |
| `Ctrl+O` | Expand / collapse Thinking blocks |
| `Ctrl+T` | Expand / collapse Tool output & diff previews |
| `Ctrl+U` | Clear current prompt input |
| `Up` / `Down` | Cycle prompt history (or navigate modal lists) |
| `PgUp` / `PgDn` / Mouse Wheel | Scroll transcript |
| `Esc` | Cancel active stream / close modal / cancel onboarding |
| `Ctrl+C` | Quit Crimson cleanly |

## Slash Commands

### Setup, Multi-CLI & Unified Models
| Command | Description |
|---|---|
| `/setup` (or `/onboard`) | Open guided OpenCode-first Setup & Onboarding modal |
| `/cli [list\|opencode\|antigravity\|muse\|chatgpt]` | List detected CLIs or switch active CLI backend |
| `/model` (no argument) | Open the **clickable Model Picker**: live `opencode models` for the workspace + bundled catalog, type-to-filter, mouse click or ↑/↓+Enter; selection is saved. The sidebar/welcome `provider/model` chip opens it too |
| `/models [filter]` | Print the unified model catalog (`@smart`, `@code`, `@fast`, `@gpt`, `@gemini`, `@local`, costs) into the transcript |
| `/provider <preset>` | Switch preset (`opencode`, `antigravity`, `muse`, `chatgpt`, `anthropic`, `openai`, `gemini`, `openrouter`, `xai`, `groq`, `ollama`, `lmstudio`, `llamacpp`) |
| `/model <id\|@alias>` | Switch model by ID or virtual `@alias` (also updates provider from catalog) |
| `/thinking [off\|minimal\|low\|medium\|high\|xhigh]` | Set or cycle extended thinking budget |
| `/login [provider]` · `/auth` · `/logout [provider\|all]` | Browser OAuth 2.0 PKCE sign-in, account status, and logout |
| `/url <base_url>` · `/key <secret>` | Override base URL or set session-only API key |

### Blood Code Mode, MCP & Bundled `crsh` Shell
| Command | Description |
|---|---|
| `/blood <code>` | Compile and run a Blood Code Mode script directly in the TUI (multiline supported!) |
| `/codemode on\|off\|sync\|sdk [filter]\|run <code>` | Toggle Blood Code Mode, sync MCPs, search BM25 SDK docs, or execute Blood |
| `/sdk [filter]` | Show typed Blood Code Mode SDK signatures & BM25-ranked MCP wrappers |
| `/mcp list\|sync\|add <name> <cmd> [args...]\|add-url <name> <url>\|remove <name>` | Manage `.crimson/mcp.json` MCP servers |
| `!<cmd>` or `/sh <cmd>` | Run a command directly in Crimson's bundled `crsh` shell (persistent `cwd`) |
| `/shell crimson\|host` | Switch `run_command` / `!cmd` between pure-Blood `crsh` and host OS shell |

### Crimson Harness: Branching Sessions, Skills, Templates, Tasks & Themes
| Command | Description |
|---|---|
| `/tree [entry_id]` | View ASCII branching session tree or jump active leaf to `#entry_id` |
| `/fork [entry_id]` | Fork active branch (or `#entry_id`) into a new SQLite session |
| `/compact` | Non-destructive context compaction (original entries stay reachable in `/tree`) |
| `/export [file.md]` · `/export-jsonl [file.jsonl]` | Export transcript to Markdown or Pi v3 JSONL tree |
| `/skills` · `/skill:<name> [args]` | List discovered `SKILL.md` skills or invoke a skill directly |
| `/templates` · `/<template> [args]` | List and invoke `.crimson/prompts/*.md` templates (`$1`, `${1:-default}`, `${@:N:L}`) |
| `/tasks [list\|add <title>\|done <id>]` | Inspect or update the crash-resumable SQLite durable task DAG |
| `/theme [crimson\|dark\|light\|midnight\|amber\|<custom>]` | Cycle or select built-in or `.crimson/themes/<name>.json` theme |
| `/steer <instruction>` | Queue a mid-run steering instruction injected after the current tool turn |
| `/reload` | Hot-reload skills, templates, hooks, Pure-Blood extensions, models, and theme. This also runs **automatically**: a background watcher polls the watched files every ~1.2s and fires the same reload when they change (no restart) |

### Session & Mode Controls
| Command | Description |
|---|---|
| `/mode build\|plan` · `/approve auto\|ask` | Switch safety mode or tool approval policy |
| `/new` · `/rename <title>` · `/delete` · `/clear` | Manage SQLite sessions and transcript view |
| `/files` · `/save` · `/help` · `/quit` | File picker, persist `.crimson/config.json`, help, exit |

## Headless & Automation CLI Modes

```powershell
crimson -p "<prompt>"                                   # Print mode (single run, stdout)
crimson --mode json "<prompt>"                          # NDJSON event stream (turn_start, text_delta, tool_start/end, usage, turn_end)
crimson --mode rpc                                      # Bidirectional JSONL RPC daemon (prompt, steer, follow_up, run_blood, sdk_docs, sync_mcp, tree, fork, tasks, ...)
crimson mcp-serve [--plan] [--workspace DIR]            # 2-tool stdio MCP server (run_blood + sdk_docs)
crimson codemode init | sync | sdk [filter] | run [-e "..." | file.blood | -]
crimson task list | ready | add "<title>" [--after IDs] [--cli NAME] | done|fail|block <id> [note]
crimson setup [--opencode | --quick | --status | --cli NAME]
crimson cli list | use <name> | run <name> "<prompt>"
crimson update [--check | --yes | --quiet]
```

## Persistent Files (`.crimson/`)

- `.crimson/config.json` — Preferences (`provider`, `base_url`, `model`, `mode`, `auto_approve`, `onboarded`, `enabled_clis`, `thinking_level`, `theme`, `code_mode`, `use_host_shell`, `max_tool_turns`). Picker and slash-command changes (`/provider`, `/model`, `/url`, `/mode`, `/approve`, `/shell`, `/theme`, `/thinking`, CLI backend) are saved immediately; `/save` writes the same file on demand. Raw `/key` values stay in memory for the session and are never written here.
- `.crimson/auth.json` — OAuth tokens, refresh tokens and saved API-key profiles (gitignored; currently plaintext JSON under your user profile — prefer env vars for sensitive keys).
- `.crimson/mcp.json` — Configured stdio/HTTP MCP servers.
- `.crimson/codemode/` — Generated `package.blood` (`caps: [.Net, .Stdio, .Env]`), `sdk.blood`, `catalog.json`, `main.blood`, and spillover `last_output.txt`.
- `.crimson/sessions.db` — SQLite (`bsqlite`) sessions, branching `session_entries` tree, token/cost totals, and crash-resumable `durable_tasks` DAG.
- `.crimson/models.json`, `.crimson/hooks.json`, `.crimson/prompts/*.md`, `.crimson/skills/*/SKILL.md`, `.crimson/themes/*.json`, `.crimson/extensions/*.blood` — Extensibility overlays (hot-reloaded via `/reload`).
