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

## Interactive Line Editor (`shell_readline.blood`)

Pure-Blood raw-mode replacement for PSReadLine (`terminal.Host`):
- **Persistent history:** saved in `~/.crsh_history` (`Up` / `Down` navigation)
- **Reverse incremental search:** `Ctrl+R`
- **Tab completion:** built-ins, aliases, user functions, `PATH` executables, and workspace files/directories
- **Ghost autosuggestions:** dim inline history completion (`Right` / `End` accepts)
- **Full editing:** `Left`/`Right`, `Home`/`End`, `Ctrl+A`/`Ctrl+E`, `Ctrl+W`/`Ctrl+U`/`Ctrl+K`, `Ctrl+L` clear screen

## Scripting Language (`shell.blood` & `shell_power.blood`)

- **Pipelines, chains & redirection:** `|`, `&&`, `||`, `;`, `>`, `>>`, `2>`, `2>&1`, quotes (`'...'`, `"..."`), `$VAR`, `${VAR}`, command substitution `$(...)`, and arithmetic `$(( 1 + 2 * 3 ))`.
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
| Text & Data | `echo`, `printf`, `grep`, `wc`, `sort`, `uniq`, `cut`, `tr`, `replace`, `cols`, `xargs`, `seq`, `json` (dot-path JSON extractor, e.g. `json .provider .crimson/config.json`) |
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
