# Getting Started with Crimson

Crimson is a **100% pure-Blood** AI coding agent TUI—compiled to a single native binary with no garbage collector, no Node/Python/Rust runtime, and built-in OAuth 2.0 PKCE browser sign-in.

## Prerequisites

Install the [Blood toolchain](https://blood-lang.org/) (`v0.0.26` or newer):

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
3. *(Recommended)* Use **Windows Terminal** (`winget install Microsoft.WindowsTerminal`) for 24-bit truecolor rendering, Unicode borders, and mouse scrolling.

### macOS (Apple Silicon) & Linux
```sh
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"
```

## Build & Verify Crimson

```sh
git clone https://github.com/velumix/crimson.git
cd crimson

blood check
blood test
blood lint
blood build crimson.main -o crimson
```

On Windows, output `crimson.exe`:
```powershell
blood build crimson.main -o crimson.exe
```

## First Launch (Automatic Browser OAuth)

Run Crimson with no arguments:

```powershell
.\crimson.exe
```

When no saved credentials (`.crimson/auth.json`) or API key env vars are detected:
1. Crimson starts its pure-Blood loopback callback server (`127.0.0.1:<free_port>/callback`).
2. Your default web browser opens automatically to authorize via **OpenRouter OAuth 2.0 PKCE** (zero client ID or secret required).
3. Once approved, Crimson saves your credentials to `.crimson/auth.json`, closes the sign-in modal, and drops you straight into chat.

Press **`Esc`** during startup sign-in if you want to skip OAuth and use a local model instead.

## Local / Offline Models (Ollama & LM Studio)

To skip automatic OAuth and connect directly to a local inference server:

```powershell
# Ollama (http://localhost:11434/v1)
.\crimson.exe --provider ollama --model qwen2.5-coder:7b

# LM Studio (http://localhost:1234/v1)
.\crimson.exe --provider lmstudio --model local-model

# Custom OpenAI-compatible server
.\crimson.exe --no-auto-login --base-url http://127.0.0.1:8080/v1 --model my-model
```

## Next Steps

- [OAuth 2.0 & Provider Setup](./oauth.md)
- [10 Coding Agent Tools & Safety](./tools.md)
- [TUI Keybindings & Slash Commands](./tui-reference.md)
- [Pure-Blood Architecture](./architecture.md)
