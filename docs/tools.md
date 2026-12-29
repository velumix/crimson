# Agent Tools & Safety Model

Crimson equips the LLM with **10 pure-Blood workspace tools** (`tools.blood`), using native multi-turn function calling (`tool_calls` + `role: "tool"` on OpenAI-compatible APIs; `functionCall` + `functionResponse` on Google Gemini).

## Tool Reference

| Tool | Mode | Description | Key Parameters |
|---|---|---|---|
| `list_files` | `PLAN` & `BUILD` | Lists files and directories (flat or recursive tree) | `path`, `recursive`, `max_entries` |
| `glob_files` | `PLAN` & `BUILD` | Finds workspace files matching wildcard patterns (`*`, `?`) | `pattern`, `path` |
| `read_file` | `PLAN` & `BUILD` | Reads UTF-8 text files with line numbers | `path`, `start_line`, `end_line` |
| `search_files` | `PLAN` & `BUILD` | Searches workspace files by literal text or regex (`pkg/regex`) | `query`, `path`, `is_regex`, `file_pattern` |
| `git_status` | `PLAN` & `BUILD` | Runs `git status --short --branch` and optional `git diff` | `show_diff` |
| `web_fetch` | `PLAN` & `BUILD` | Fetches an HTTP/HTTPS URL and strips HTML to readable text | `url` |
| `write_file` | `BUILD` only | Creates/overwrites a file atomically with inline diff preview | `path`, `content` |
| `edit_file` | `BUILD` only | Surgical text replacement with uniqueness check + inline diff | `path`, `target`, `replacement`, `replace_all` |
| `delete_file` | `BUILD` only | Deletes a file inside the workspace | `path` |
| `run_command` | `BUILD` only | Executes a shell command (`powershell.exe` on Windows, `/bin/sh` on POSIX) | `command`, `timeout_sec` |

## Safety Controls

### 1. Workspace Path Sandboxing
Every filesystem tool routes paths through `resolve_workspace_path`, which:
- Rejects absolute paths (`/etc/...`, `\Windows\...`) and drive-qualified paths (`C:\...`)
- Normalizes relative paths and blocks `..` escapes outside `--workspace`
- Skips noisy/sensitive directories (`.git`, `.crimson`, `.blood`, `target`, `node_modules`, `dist`, `.venv`) during recursive scans

### 2. `BUILD` vs `PLAN` Mode (`Tab` or `/mode`)
- **`BUILD` mode (default):** All 10 tools are available.
- **`PLAN` mode (`--plan` or `Tab`):** Read-only analysis mode. `write_file`, `edit_file`, `delete_file`, and `run_command` are blocked and return a clear message to the model.

### 3. `AUTO` vs `ASK` Interactive Approval (`Ctrl+A`, `--ask`, or `/approve`)
- **`AUTO` mode (default):** Approved tools run immediately without interruption.
- **`ASK` mode:** Before any mutating tool (`write_file`, `edit_file`, `delete_file`, `run_command`) executes, the worker pauses and displays an interactive **Approve Mutating Tool?** modal in the TUI showing the exact target path or command. Press **`Y` / `Enter`** to approve or **`N` / `Esc`** to deny (denials are fed back cleanly to the model).

### 4. `@file` Prompt Mentions
Mention any workspace file directly in your prompt (for example, `Refactor @main.blood and @ui.blood`), or press **`Ctrl+P`** to open the fuzzy file picker. Crimson automatically attaches the referenced file contents to the prompt sent to the model.

### 5. Uniqueness Checks & Colorized Inline Diffs
- `edit_file` counts exact occurrences before modifying a file and refuses ambiguous multi-matches unless `replace_all: true` is passed.
- Both `write_file` and `edit_file` generate unified diffs rendered in the TUI with emerald `+` additions, crimson `-` deletions, and cyan `@@` hunk headers.
