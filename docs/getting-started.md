# Getting Started with Crimson `v0.3.1`

Crimson is a **Blood-native** GPU AI coding studio (`src/gui/`), 100% Pure-Blood GPU installer (`src/setup/`), universal **Blood Code Mode** runtime (`src/codemode/`), and PowerShell-replacing shell (`crsh`, `src/shell/`) — application logic is written in Blood (with a small Win32 C/FFI layer for frameless window/tray chrome and registry/shortcut hooks), compiled to native executables with zero Electron, zero garbage collector, and zero Node/Python/PowerShell runtime dependencies.

## Prerequisites

Install the [Blood toolchain](https://blood-lang.org/) (developed and verified with `v0.0.28`; earlier `0.x` releases are not guaranteed to work):

### Windows 10 / 11 (x86-64)
1. Install Blood:
   ```powershell
   Invoke-WebRequest -Uri "https://blood-lang.org/install.ps1" -OutFile "$env:TEMP\blood-install.ps1"
   powershell -ExecutionPolicy Bypass -File "$env:TEMP\blood-install.ps1" -Version latest
   ```
2. Install LLVM (`clang.exe`, `lld-link.exe`, `LLVM-C.dll`) and Visual Studio C++ Build Tools + Windows SDK:
   ```powershell
   winget install LLVM.LLVM
   winget install Microsoft.VisualStudio.2022.BuildTools --override "--quiet --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
   ```

### macOS (Apple Silicon) & Linux
```sh
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"
```

## Build, Verify & Install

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
```

### Pure-Blood Self-Extracting Windows Installer (Recommended on Windows)

Pack the 100% Pure-Blood Zstd + SHA-256 verified Windows installer (`dist\Crimson-Setup-0.3.1-x64.exe` — zero Inno Setup, zero admin UAC prompt), bundling `crimson.exe` (PE Subsystem GUI with freestanding transparent Ruby Crystal icon), `crimson-cli.exe`, `crsh.exe`, Start Menu / Desktop shortcuts, PATH setup, Explorer context menu, and `.blood` file icons:

```powershell
.\installer\build-installer.ps1
```

*(Pass `-SkipBloodBuild` to repack already-compiled binaries; run `dist\Crimson-Setup-0.3.1-x64.exe --silent` for automated per-user install.)*

Optional manual user-local install on Windows (`%USERPROFILE%\.local\bin` on `PATH`):
```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\.local\bin" | Out-Null
Copy-Item .\crimson.exe, .\crsh.exe "$env:USERPROFILE\.local\bin\" -Force
```

*(On macOS/Linux, build with `blood build --release -o crimson && blood build crimson.sh.main --release -o crsh`.)*

## First Launch & OpenCode-First Onboarding

Launch the **Native GPU AI Coding Studio**:

```powershell
crimson
```

Crimson opens directly in its own Direct3D 12 native window with a subtle dot-matrix startup loader, editorial open-canvas chat, collapsible Blood Code Mode & multi-worker trees, a unified floating composer capsule with zero-jitter GPU caret, and a dockable `crsh` / WSL terminal drawer (`Ctrl+`` or `Ctrl+J`).

Other launch modes remain available anytime:
- `crimson --terminal` — Legacy multi-tab GPU desktop terminal (`◆ Crimson` + `❯ crsh` + Split View)
- `crimson --tui` — Inline terminal TUI inside your existing console
- `crimson --gui-screenshot out.png --gui-scene workers` — Deterministic headless D3D12 visual capture
- `crimson update --check` — Check GitHub Releases for newer builds

On first launch with no saved config, Crimson opens the **First-Run Setup & Onboarding Wizard** (`/setup`):
1. **Local AI CLIs (OpenCode-First):** Automatically detects installed **OpenCode (`opencode`)**, **Antigravity (`agy`)**, **Muse (`muse`)**, and **ChatGPT (`codex`)** CLIs on your `PATH`, initializes `.crimson/mcp.json` and `.crimson/codemode/sdk.blood`, and collapses setup details neatly once complete.
2. **Cloud, OAuth & Local Models:** Jump directly from onboarding into the clickable **Model Picker** (`Ctrl+M`), **Command Palette** (`Ctrl+K`), or Browser OAuth without leaving the studio.
3. **Switch Anytime:** Switch between any installed CLI with `/cli opencode`, `/cli antigravity`, `/cli muse`, or `/cli chatgpt` — using each CLI's existing login with zero extra API keys, while retaining full Crimson Blood Code Mode.

You can also run setup headlessly from the CLI:
```powershell
crimson setup                # Full OpenCode-assisted setup
crimson setup --quick        # Instant local CLI detection + Blood Code Mode SDK init
crimson setup --status       # Inspect detected CLIs and active config
crimson cli use antigravity  # Switch default backend to Antigravity (agy)
```

## Direct Cloud APIs, Browser OAuth & Local Models

Crimson also supports direct HTTP streaming with native tool calling & Blood Code Mode:

```powershell
# Native Anthropic Messages API (extended thinking + Claude Opus/Sonnet/Haiku)
crimson --provider anthropic --model @code

# Browser OAuth 2.0 PKCE (OpenRouter zero-config or Google Gemini)
crimson auth login openrouter
crimson auth login google

# Local / offline inference servers (Ollama, LM Studio, llama.cpp)
crimson --provider ollama --model qwen2.5-coder:7b
crimson --provider lmstudio --model local-model
crimson --provider llamacpp --model default
```

## Replace PowerShell with `crsh`

To make Crimson's pure-Blood `crsh` your standalone shell and default Windows Terminal profile:

```powershell
crsh install-shell     # Backs up WT settings.json, adds Crimson Shell (crsh), creates ~/.crshrc
crsh                   # Opens standalone GPU crsh terminal window
crsh --repl            # Starts interactive raw-mode REPL in the current console
```

## Next Steps

- [Blood Code Mode & MCP Bridge](./codemode.md)
- [Crimson Shell (`crsh`) PowerShell Replacement](./crsh.md)
- [OAuth 2.0 & Multi-CLI Backends](./oauth.md)
- [Agent Tools & Safety Model](./tools.md)
- [Studio, TUI & CLI Reference](./tui-reference.md)
- [Pure-Blood Architecture](./architecture.md)
