# Getting Started with Crimson `v0.3.1`

Crimson is a **Blood-native** standalone GPU desktop terminal, AI coding agent, the Crimson agent harness, universal Blood Code Mode runtime, and PowerShell-replacing shell (`crsh`) — application logic is written in Blood (a small Win32 C/FFI layer provides window/tray chrome), compiled to native executables with zero garbage collector and zero Node/Python/PowerShell runtime dependencies.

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
blood lint
blood test

# Build Crimson desktop GUI + standalone crsh shell + Pure-Blood GPU installer
blood build --release -o crimson.exe
blood build crimson.sh.main --release -o crsh.exe
blood build crimson.setup.main --release -o crimson-setup.exe
```

Optional user-local install on Windows (`%USERPROFILE%\.local\bin` on `PATH`):
```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\.local\bin" | Out-Null
Copy-Item .\crimson.exe, .\crsh.exe "$env:USERPROFILE\.local\bin\" -Force
```

*(On macOS/Linux, build with `blood build --release -o crimson && blood build crimson.sh.main --release -o crsh`.)*

## First Launch & OpenCode-First Onboarding

Launch the standalone native GPU desktop window:

```powershell
crimson
```

Crimson opens directly in its own native GPU window with two tabs ready out of the box:
- **Tab 1 (`◆ Crimson`)**: The AI coding agent TUI
- **Tab 2 (`❯ crsh`)**: Crimson's bundled 100% pure-Blood shell

On first launch with no saved config, Crimson displays the **Guided Setup & Onboarding Wizard** (`/setup`):
1. **Step 1 (OpenCode First):** Detects installed **OpenCode (`opencode`)**, **Antigravity (`agy`)**, **Muse (`muse`)**, and **ChatGPT (`codex`)** CLIs on your `PATH`, initializes `.crimson/mcp.json` and `.crimson/codemode/sdk.blood`, and uses OpenCode to generate a workspace setup brief.
2. **Step 2 (Switch Anytime):** Switch between any installed CLI with `/cli opencode`, `/cli antigravity`, `/cli muse`, or `/cli chatgpt` — using each CLI's existing login with zero extra API keys, while retaining full Crimson Blood Code Mode!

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
- [TUI Keybindings, Slash Commands & CLI Modes](./tui-reference.md)
- [Pure-Blood Architecture](./architecture.md)
