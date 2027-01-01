# Agent Tools & Safety Model

Crimson supports two tool execution modes — switchable anytime via `/codemode on|off`, `--code-mode` / `--classic-tools`, or `Ctrl+K`:

1. **Blood Code Mode (default, `CODE` badge):** Exposes only **2 tools** (`run_blood` and `sdk_docs`) across all HTTP APIs **and** all 4 CLI backends (`opencode`, `antigravity`, `muse`, `chatgpt`), executing capability-sandboxed Blood scripts against all built-in tools, multi-CLI delegation, durable tasks, and synced MCP servers. See [Blood Code Mode & MCP Bridge](./codemode.md).
2. **Classic 10-Tool Mode (`TOOLS` badge):** Exposes Crimson's **10 pure-Blood workspace tools** (`src/tools/`) directly via native multi-turn function calling (OpenAI `tool_calls`, Anthropic `tool_use`, Gemini `functionCall`).

## Tool Reference

| Classic Tool | Code Mode SDK Equivalent | Mode | Description |
|---|---|---|---|
| `list_files` | `fs_list(path, recursive, max_entries)` | `PLAN` & `BUILD` | Lists files and directories (flat or recursive tree) |
| `glob_files` | `fs_glob(pattern, path)` | `PLAN` & `BUILD` | Finds workspace files matching wildcard patterns (`*`, `?`) |
| `read_file` | `fs_read(path, start_line, end_line)` | `PLAN` & `BUILD` | Reads UTF-8 text files with line numbers |
| `search_files` | `fs_search(query, is_regex, file_pattern, path)` | `PLAN` & `BUILD` | Searches workspace files by literal text or regex (`pkg/regex`) |
| `git_status` | `git_status(show_diff)` | `PLAN` & `BUILD` | Runs `git status --short --branch` and optional `git diff` |
| `web_fetch` | `web_fetch(url)` | `PLAN` & `BUILD` | Fetches an HTTP/HTTPS URL and strips HTML to readable text |
| `write_file` | `fs_write(path, content)` | `BUILD` only | Creates/overwrites a file atomically with inline diff preview |
| `edit_file` | `fs_edit(path, target, replacement, replace_all)` | `BUILD` only | Surgical text replacement with uniqueness check + inline diff |
| `delete_file` | `fs_delete(path)` | `BUILD` only | Deletes a file inside the workspace |
| `run_command` | `shell(command, timeout_sec)` | `BUILD` only | Runs commands in Crimson's bundled pure-Blood `crsh` shell (pass `shell: "host"` only when OS shell is explicitly needed) |
| *(Code Mode only)* | `cli_list()`, `cli_run(cli, prompt, model, timeout_sec)` | `PLAN` & `BUILD` | Detects and delegates subtasks to OpenCode, Antigravity (`agy`), Muse, or ChatGPT (`codex`) |
| *(Code Mode only)* | `search_tools(query, limit)` | `PLAN` & `BUILD` | Okapi BM25 (`k1=1.2, b=0.75`) ranked discovery across built-in SDK & MCP tools |
| *(Code Mode only)* | `task_list()`, `task_create(...)`, `task_update(...)` | `PLAN` / `BUILD` | Read/write crash-resumable SQLite durable task DAG |
| *(Code Mode only)* | `mcp_call(server, tool, args_json)` & `mcp_<srv>_<tool>` | `PLAN` (read) / `BUILD` | Calls configured stdio/HTTP MCP servers through Crimson's bridge |

## Safety Controls

### 1. Workspace Path Sandboxing & Compiler Capability Sandbox
- Every filesystem tool routes paths through `resolve_workspace_path`, rejecting absolute paths (`/etc/...`, `\Windows\...`), drive-qualified paths (`C:\...`), and `..` escapes outside `--workspace`.
- Blood Code Mode scripts compile with `caps: [.Net, .Stdio, .Env]` **only** — the Blood compiler statically refuses any direct filesystem, process, or FFI access outside Crimson's authenticated loopback bridge.

### 2. `BUILD` vs `PLAN` Mode (`Tab` or `/mode`)
- **`BUILD` mode (default):** All workspace, `crsh`, durable task write, and MCP tools are permitted.
- **`PLAN` mode (`--plan` or `Tab`):** Read-only analysis mode. `write_file`/`fs_write`, `edit_file`/`fs_edit`, `delete_file`/`fs_delete`, `run_command`/`shell`, mutating task writes, and non-read MCP calls are blocked at the bridge.

### 3. `AUTO` vs `ASK` Interactive Approval (`Ctrl+A`, `--ask`, or `/approve`)
- **`AUTO` mode (default):** Permitted tools execute immediately.
- **`ASK` mode:** Before any mutating tool (`write_file`, `edit_file`, `delete_file`, `run_command`, `run_blood`) executes, the worker pauses and displays an interactive **Approve Mutating Tool?** modal in the TUI. Press **`Y` / `Enter`** to approve or **`N` / `Esc`** to deny.

### 4. Pre-Tool & Pre-Prompt Hooks (`.crimson/hooks.json`)
Configure declarative Pi-style guardrails in `.crimson/hooks.json` (`before_tool` blocks with custom reasons, `before_prompt` text injection) and custom Pure-Blood slash extensions in `.crimson/extensions/*.blood`. Reload live with `/reload`.

### 5. `@file` Prompt Mentions & Colorized Inline Diffs
- Mention any file inline (`Refactor @src/main.blood`) or press **`Ctrl+P`** to fuzzy-attach workspace files.
- `edit_file` / `fs_edit` counts occurrences before modifying a file and refuses ambiguous multi-matches unless `replace_all: true` is passed; both write and edit produce unified `+`/`-`/`@@` diffs rendered in color in the TUI.
