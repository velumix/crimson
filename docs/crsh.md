# Crimson Shell (`crsh` `v1.0.0`)

`crsh` is a **100% pure-Blood shell** bundled inside Crimson and also compiled as a standalone executable (`crsh.exe` / `crsh`). It replaces PowerShell for interactive terminal sessions, scripting, and Crimson agent tool execution—with zero PowerShell, Node, or Python dependencies.

## Ways to Launch `crsh`

```powershell
crsh                           # Standalone native GPU desktop terminal window
crsh --repl                    # Raw-mode interactive REPL in the current console
crsh -c "ls -la | grep blood"  # Run a one-liner
crsh script.sh                 # Run a script file
crimson sh -c "sysinfo"        # Invoke bundled crsh via crimson
```

Inside the Crimson TUI, prefix any prompt with **`!cmd`** or **`/sh cmd`** to execute directly in `crsh` with persistent `cwd` and environment state.

## Combine Windows and Linux tools

In a standalone Windows `crsh` session, use `win` to run an external Windows tool or `linux` to run a program through WSL. Plain commands still use Crimson's usual resolution rules. For example, `curl` uses the Blood HTTP client, while the two commands below select the platform builds.

```sh
win curl --version | head -n 1
linux curl --version | head -n 1

# Windows Git lists tracked files, Linux grep filters them, crsh counts them.
win git ls-files | linux grep -E '\.blood$' | wc -l

# Each command inherits crsh's current directory.
cd docs && linux pwd
linux rg -n 'crsh' .

# Convert paths in either direction. Without an argument, use the current folder.
linuxpath 'C:\Program Files\Git'
winpath /mnt/c/Windows
linux ls -ld "$(linuxpath 'C:\Program Files\Git')"
```

Crimson handles quoting, expansion, pipes and redirection. It passes Linux arguments to `wsl.exe --exec` without a second shell parse. Use `linux sh -c '...'` when you want Linux shell syntax. Pipelines buffer text between stages, so keep large or binary streams inside one platform toolchain.

For an interactive session, type `linux` at the prompt and `exit` to return, or press **Ctrl+Shift+L** to open a separate Linux tab in the desktop workspace. **Ctrl+Shift+\\** toggles split view. A tab keeps its own shell state. A single `linux` command uses the current directory in `crsh`.

WSL uses its default distribution and user. Check the account with `linux id -un`. To select an existing account or distribution, set `CRSH_WSL_USER` or `CRSH_WSL_DISTRO` before launching Crimson. For a single command, use `CRSH_WSL_DISTRO=archlinux linux uname -s`. Changes made inside a running `crsh` session affect its commands only.

These four commands are disabled in sandboxed and read-only sessions. On a native Linux build, `linux <program>` runs the external program directly. Path conversion requires WSL's `wslpath`.

## Interactive Line Editor (`src/shell/readline.blood` & `src/shell/finder.blood`)

Pure-Blood raw-mode replacement for PSReadLine (`terminal.Host`):
- **Interactive command finder (`F1`):** fuzzy-ranked discovery across built-ins, aliases, functions, `PATH` executables (preserving duplicate entries with distinct origins and disambiguated insertion text), and local history — inserts without launching, restores partially edited Unicode lines on `Esc`/`Ctrl+C`, and never probes WSL on keystrokes
- **Persistent history:** saved in `~/.crsh_history` (`Up` / `Down` navigation)
- **Reverse incremental search:** `Ctrl+R`
- **Tab completion:** built-ins, aliases, user functions, `PATH` executables, and workspace files/directories
- **Ghost autosuggestions:** dim inline history completion (`Right` / `End` accepts)
- **Full editing:** `Left`/`Right`, `Home`/`End`, `Ctrl+A`/`Ctrl+E`, `Ctrl+W`/`Ctrl+U`/`Ctrl+K`, `Ctrl+L` clear screen

## Scripting Language (`src/shell/parser.blood`, `src/shell/expand.blood`, `src/shell/rows.blood` & `src/shell/blocks.blood`)

- **Text & typed row pipelines, chains & redirection:** `|` (text), `|>` (typed rows: `ps --all|--windows|--linux`, `filter`, `sort-by`, `take`, `select`, `to-jsonl`), `&&`, `||`, `;`, `>`, `>>`, `2>`, `2>&1`, quotes (`'...'`, `"..."`), `$VAR`, `${VAR}`, command substitution `$(...)`, and arithmetic `$(( 1 + 2 * 3 ))`.
- **Control flow:**
  ```sh
  for n in $(seq 1 5); do
      if test $n -ge 3; then
          echo "big: $n"
      fi
  done

  while test $i -lt 5; do
      i=$((i + 1))
  done
  ```
- **User functions:** `fn greet() { echo "hi $1 ($# args: $@)"; }`
- **Aliases & startup RC:** `alias ll="ls -la"`, `unalias ll`, `source ~/.crshrc` / `. script.sh` (automatically loads `~/.crshrc` on REPL startup).

## Pure-Blood Built-In Utilities

| Category | Built-ins |
|---|---|
| Files & Navigation | `cd`, `pwd`, `ls`, `cat`, `head`, `tail`, `touch`, `mkdir`, `rm`, `cp`, `mv`, `find`, `tree`, `du`, `which`, `stat`, `realpath` |
| Text & Data | `echo`, `printf`, `grep`, `wc`, `sort`, `uniq`, `cut`, `tr`, `replace`, `cols`, `xargs`, `seq`, `json` (dot-path JSON extractor), typed row operators (`filter`, `sort-by`, `take`, `select`, `to-jsonl` via `|>`) |
| Native TLS & Crypto | `fetch` / `irm` / `iwr` / `curl` (native Pure-Blood HTTPS), `sha256`, `sha1` |
| System & Process | `ps`, `kill`, `env`, `export`, `unset`, `path`, `sysinfo`, `uname`, `date`, `time`, `sleep`, `open` / `start`, `clear`, `history`, `help`, `exit` |
| PowerShell Muscle-Memory Aliases | `dir`, `gci`, `gc`, `gl`, `del`, `ri`, `copy`, `move`, `md`, `cls`, `gcm`, `sls`, `Get-FileHash`, `gps`, `spps` |
| Host Escape Hatch | `host <cmd>` (delegates to OS shell only when explicitly requested) |

### Examples

```sh
# Native HTTPS + Pure-Blood JSON path extraction (zero PowerShell / zero curl / zero jq)
irm https://api.github.com/repos/velumix/crimson | json .stargazers_count

# PowerShell muscle-memory pipeline
gc package.blood | sls 'name:'

# SHA-256 hash & disk usage
sha256 crimson.exe
du .crimson

# Typed row pipeline over processes (numeric sorting, missing values as — / JSON null)
ps --all |> filter rss_mb gt 200 |> sort-by rss_mb --desc |> take 5
ps --windows |> select host pid name rss_mb |> to-jsonl | wc -l

# Loop + arithmetic
sum=0; for i in $(seq 1 5); do sum=$((sum + i)); done; echo $sum
```

## Installing as Default Windows Terminal Profile

`crsh` includes a 100% pure-Blood Windows Terminal profile installer (no PowerShell scripts required):

```powershell
crsh install-shell     # Backs up settings.json -> settings.json.crsh.bak, adds Crimson Shell (crsh),
                       # sets defaultProfile, and initializes ~/.crshrc
crsh uninstall-shell   # Restores previous Windows Terminal default profile
```
