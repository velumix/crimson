# Blood Code Mode & MCP Bridge

Instead of dumping dozens of raw MCP tool JSON schemas into every LLM prompt, **Crimson Blood Code Mode** compiles and executes agent-authored **Pure-Blood scripts** inside a capability-sandboxed package (`.crimson/codemode/`) connected to an ephemeral authenticated loopback bridge.

## How the Sandbox Works

Every `run_blood` invocation runs inside `.crimson/codemode/package.blood`:

```blood
Package {
    name: "codemode"
    entry: "codemode.main"
    caps: [.Net, .Stdio, .Env]
}
```

- **Zero direct `.Fs`, `.Process`, `FFI`, or `.Unsafe` capabilities** are granted to generated scripts — enforced statically by the Blood compiler.
- Crimson binds an ephemeral loopback HTTP bridge on `127.0.0.1:0` protected by a per-run **128-bit CSPRNG Bearer token** (`CRIMSON_CM_PORT`, `CRIMSON_CM_TOKEN`).
- Every SDK function posts to `/v1/call`, where Crimson enforces `BUILD`/`PLAN` mode, workspace path sandboxing, `ASK`-mode approvals, and `before_tool` hooks.
- Intermediate data stays inside the Blood script; only concise `println(...)` output returns to the LLM context. Oversized outputs spill cleanly to `.crimson/codemode/last_output.txt` (keeping head + tail).

## Built-In Typed Blood SDK (`.crimson/codemode/sdk.blood`)

All functions live in `namespace codemode` and return `ToolResp { ok: bool, summary: str, body: str }`:

| Category | Functions |
|---|---|
| Workspace FS | `fs_list(path, recursive, max_entries)`, `fs_glob(pattern, path)`, `fs_read(path, start_line, end_line)`, `fs_search(query, is_regex, file_pattern, path)`, `fs_write(path, content)`, `fs_edit(path, target, replacement, replace_all)`, `fs_delete(path)` |
| Shell, Git & Web | `shell(command, timeout_sec)` (runs in `crsh`), `git_status(show_diff)`, `web_fetch(url)` |
| Multi-CLI Delegation | `cli_list()`, `cli_run(cli, prompt, model, timeout_sec)` (`opencode`, `antigravity`, `muse`, `chatgpt`) |
| Discovery & Durable DAG | `search_tools(query, limit)` (Okapi BM25 `k1=1.2, b=0.75`), `task_list()`, `task_create(title, prompt, depends_on, assigned_cli)`, `task_update(task_id, status, summary)` |
| MCP Bridge | `mcp_call(server, tool, args_json)` + auto-generated typed `mcp_<server>_<tool>(Mcp...Args { ... })` wrappers |
| Helpers | `println(s)`, `print(s)`, `json_quote(s)` |

Scripts can also pass a first-line Pi-CodeMode options header:
```blood
// @options: {"timeout_ms": 30000, "max_output_chars": 8192}
let files = fs_glob("*.blood", ".")
let clis = cli_list()
println("${files.summary} | ${clis.summary}")
```

## Available Across Every Backend & Surface

### 1. Direct HTTP API Providers (`anthropic`, `openai`, `gemini`, `openrouter`, `xai`, `groq`, `ollama`, `lmstudio`, `llamacpp`)
Models receive **only 2 tool schemas** (`run_blood` and `sdk_docs`) instead of dozens of MCP schemas.

### 2. All 4 Local CLI Backends (`opencode`, `antigravity`, `muse`, `chatgpt`)
When `code_mode` is enabled (default), Crimson injects the Blood Code Mode contract and runs a full **multi-turn agentic loop** over any CLI backend:
- The CLI emits `<run_blood>...</run_blood>` or `<sdk_docs>filter</sdk_docs>`.
- Crimson intercepts the block, enforces `ASK` approval & hooks, executes it in the sandboxed Blood bridge, renders a `⚙ run_blood` tool card in the TUI (or `tool_start`/`tool_end` JSONL events), and feeds the exact output back to the CLI for the next turn.

### 3. Direct TUI Execution (`/blood` & `/codemode run`)
Run single-line or multiline (`Shift+Enter`) Blood scripts right from Crimson's prompt box:
```text
/blood println(cli_list().summary)

/blood
let g = fs_glob("*.blood", ".")
let s = search_tools("durable task", 3)
println(g.summary)
println(s.body)
```

### 4. CLI & Stdin Execution (`crimson codemode`)
```powershell
crimson codemode init                      # Create .crimson/mcp.json + .crimson/codemode/sdk.blood
crimson codemode sync                      # Introspect MCP servers -> regenerate typed Blood SDK
crimson codemode sdk [filter]              # BM25-ranked SDK & MCP signature lookup
crimson codemode run script.blood          # Run a Blood Code Mode script file
Get-Content script.blood -Raw | crimson codemode run -   # Pipe via stdin (zero Windows quoting issues)
```

### 5. Pure-Blood 2-Tool Stdio MCP Server (`crimson mcp-serve`)
Expose Crimson's entire Blood Code Mode runtime to **any external MCP client** (Claude Code, OpenCode, Cursor, Antigravity, Codex, etc.) with **only 2 tools** (`run_blood` and `sdk_docs`):

```json
{
  "mcpServers": {
    "crimson-codemode": {
      "command": "crimson",
      "args": ["mcp-serve"]
    }
  }
}
```

- Supports both newline-delimited JSON-RPC 2.0 and `Content-Length:` framing.
- Supports `initialize`, `notifications/initialized`, `ping`, `tools/list`, and `tools/call` (`run_blood` with optional `mode: "plan"` read-only override, `sdk_docs` with optional `sync: true`).
- Start read-only with `crimson mcp-serve --plan --workspace <dir>` (or alias `crimson mcp serve`).

### 6. JSONL RPC Daemon (`crimson --mode rpc`)
Send correlated JSONL commands on stdin:
```json
{"id":"r1","type":"sdk_docs","filter":"github"}
{"id":"r2","type":"run_blood","code":"println(git_status(false).body)","timeout_sec":30}
{"id":"r3","type":"sync_mcp"}
```

## Bridging External MCP Servers into Blood

Register any stdio or HTTP MCP server in `.crimson/mcp.json` via CLI or TUI:

```powershell
# Stdio MCP server
crimson mcp add github npx.cmd -y @modelcontextprotocol/server-github

# HTTP / SSE MCP server
crimson mcp add-url docs https://mcp.example.com/v1

# Introspect schemas and generate typed Blood wrappers in .crimson/codemode/sdk.blood
crimson codemode sync
```

Every discovered tool generates a strongly typed Blood args struct and wrapper function (`mcp_github_list_issues(McpGithubListIssuesArgs { owner: "...", repo: "..." })`), indexed immediately in BM25 `search_tools(...)` and `/sdk <query>`.
