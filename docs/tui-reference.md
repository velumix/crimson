# TUI Reference: Keybindings, Slash Commands & Config

Crimson's terminal UI (`ui.blood`, `editor.blood`) is built on Blood's declarative `tui` and native `terminal` packages (using Win32 Console directly on Windows and raw TTY on macOS/Linux).

## Keybindings

| Shortcut | Action |
|---|---|
| `Enter` | Send prompt (or execute selected modal item) |
| `Shift+Enter` / `Alt+Enter` | Insert newline in multi-line prompt composer |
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
| `Esc` | Cancel active stream / close modal / skip startup OAuth |
| `Ctrl+C` | Quit Crimson cleanly |

## Slash Commands

| Command | Description |
|---|---|
| `/login [provider]` (or `/connect`) | Start browser OAuth PKCE (`openrouter`, `google`, `custom`) |
| `/auth` | Show signed-in OAuth accounts and token expiry status |
| `/logout [provider\|all]` | Sign out and remove stored credentials |
| `/provider <preset>` | Switch preset (`ollama`, `lmstudio`, `gemini`, `openai`, `openrouter`) |
| `/model <id>` | Change active model ID |
| `/url <base_url>` | Override API base URL |
| `/key <secret>` | Set an in-memory API key for the current session |
| `/mode build\|plan` | Switch between full `BUILD` and read-only `PLAN` mode |
| `/approve auto\|ask` | Switch between auto-approving tools and interactive approval prompts |
| `/new` | Create and switch to a new session |
| `/rename <title>` | Rename the active session in SQLite |
| `/delete` | Delete the active session |
| `/compact` | Summarize/trim older turns and verbose tool outputs |
| `/export [file.md]` | Export the active conversation to Markdown |
| `/files` | Open the fuzzy workspace file picker |
| `/save` | Persist current non-secret preferences to `.crimson/config.json` |
| `/clear` | Clear the current transcript view |
| `/help` | Display command reference in the transcript |
| `/quit` (or `/exit`, `/q`) | Exit Crimson |

## Persistent Configuration & Files

Crimson stores all local runtime files under `.crimson/`:
- `.crimson/config.json` — Saved preferences (`provider`, `base_url`, `model`, `mode`, `auto_approve`, `show_thinking`, `expand_tools`, `max_tool_turns`). Written via `/save` or after OAuth login. Never stores raw API keys.
- `.crimson/auth.json` — Saved OAuth credentials (access tokens, refresh tokens, expiry timestamps).
- `.crimson/oauth_clients.json` — Optional custom OAuth 2.0 / Google client definitions.
- `.crimson/sessions.db` — Pure-Blood SQLite database (`bsqlite`) storing sessions, messages, thinking blocks, native tool calls, and token usage.

## Automatic Workspace Context

On startup, Crimson scans `--workspace` to enrich the system prompt with:
- Active Git branch (`git rev-parse --abbrev-ref HEAD`), also shown in the header bar
- Top-level project directory layout
- Project instructions from `CRIMSON.md`, `AGENTS.md`, or `CLAUDE.md` (first match found)
