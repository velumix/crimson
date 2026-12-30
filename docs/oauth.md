# OAuth 2.0, Multi-CLI & Provider Authentication

Crimson supports **three authentication models** so you can start coding immediately with zero friction:

1. **Installed Local AI CLIs (Recommended — Zero Extra API Keys):** Reuse your existing sign-in for **OpenCode (`opencode`)**, **Antigravity (`agy`)**, **Muse (`muse`)**, or **ChatGPT / Codex (`codex`)** — with full Crimson Blood Code Mode enabled across all four.
2. **Pure-Blood Browser OAuth 2.0 PKCE & Device Flow (`auth.blood`):** Automatic loopback callback on `127.0.0.1:0` with RFC 7636 `S256` (`std.crypto.sha256` + Base64url), RFC 8628 Device Flow, `.crimson/auth.json` storage, and transparent `grant_type=refresh_token` refresh.
3. **API Keys & Local Inference Servers:** Standard env vars (`ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `GEMINI_API_KEY`, `OPENROUTER_API_KEY`, `XAI_API_KEY`, `GROQ_API_KEY`, `CRIMSON_API_KEY`) or zero-key local endpoints (`ollama`, `lmstudio`, `llamacpp`).

## 1. OpenCode-First Multi-CLI Onboarding

On a fresh launch (`crimson`), Crimson opens its guided **Setup & Onboarding Wizard** (`/setup`) instead of hijacking your browser:
- **Step 1:** Detects `opencode`, `agy`, `muse` (launching native `muse-bin-*.exe` directly on Windows), and `codex` on `PATH`, initializes `.crimson/codemode/sdk.blood`, and selects a ready zero-key OpenCode model (e.g. `opencode/big-pickle`) when needed.
- **Step 2:** Switch active backends anytime:
  ```powershell
  # Inside the TUI:
  /cli opencode
  /cli antigravity
  /cli muse
  /cli chatgpt

  # Or via CLI:
  crimson setup
  crimson cli list
  crimson cli use antigravity
  ```
- **Multi-CLI orchestration:** Inside Blood Code Mode, call `cli_list()` and `cli_run("muse", "...")` to delegate subtasks across CLIs in a single script.

## 2. Browser OAuth 2.0 PKCE Providers

Crimson launches the default system browser natively (`rundll32.exe url.dll,FileProtocolHandler` / `explorer.exe` on Windows, `open` on macOS, `xdg-open` on Linux — zero PowerShell):

### OpenRouter (Zero-Config PKCE)
```sh
crimson auth login openrouter
# Or inside the TUI:
/login openrouter
```
Opens `https://openrouter.ai/auth`, captures the code on `http://127.0.0.1:<port>/callback`, exchanges it with the PKCE `code_verifier`, and saves credentials to `.crimson/auth.json`.

### Google Gemini (OAuth 2.0 PKCE + Auto-Refresh)
```powershell
$env:CRIMSON_GOOGLE_CLIENT_ID = "your-client-id.apps.googleusercontent.com"
$env:CRIMSON_GOOGLE_CLIENT_SECRET = "your-client-secret" # optional

crimson auth login google
crimson --provider gemini
```
Sends `Authorization: Bearer <access_token>` and transparently refreshes tokens `< 60s` before expiry.

### Custom OAuth 2.0 / OIDC & RFC 8628 Device Flow
Define providers in `.crimson/oauth_clients.json` (or `CRIMSON_OAUTH_*` env vars):

```json
{
  "custom": {
    "auth_url": "https://auth.example.com/oauth/authorize",
    "token_url": "https://auth.example.com/oauth/token",
    "client_id": "crimson-cli",
    "scope": "openid profile inference",
    "base_url": "https://llm.example.com/v1",
    "model": "gpt-4o-mini"
  },
  "device_example": {
    "device_auth_url": "https://auth.example.com/oauth/device/code",
    "token_url": "https://auth.example.com/oauth/token",
    "client_id": "crimson-cli",
    "scope": "read:models",
    "base_url": "https://llm.example.com/v1",
    "model": "default"
  }
}
```

## 3. Direct API Keys & Local Inference

```powershell
# Anthropic native /v1/messages (extended thinking + @smart / @code / @fast)
$env:ANTHROPIC_API_KEY = "sk-ant-..."
crimson --provider anthropic --model @code --thinking high

# OpenAI / xAI / Groq / OpenRouter / Gemini
crimson --provider openai --model gpt-5.4
crimson --provider xai --model @grok
crimson --provider groq --model @groq

# Local inference (zero key)
crimson --provider ollama --model qwen2.5-coder:7b
crimson --provider lmstudio --model local-model
crimson --provider llamacpp --model default
```

## CLI Auth Commands

| Command | Description |
|---|---|
| `crimson auth login [provider]` | Start browser PKCE or Device Flow login (`openrouter`, `google`, `custom`) |
| `crimson auth status` | List signed-in accounts, auth kind, and token expiration status |
| `crimson auth refresh [provider]` | Manually refresh an OAuth Bearer access token |
| `crimson auth logout [provider\|all]` | Remove saved credentials from `.crimson/auth.json` |

> **Security Note:** Blood is early pre-alpha (`0.x`) and its standard `std.crypto` / `tls` packages are currently unaudited. Treat `.crimson/auth.json` as sensitive local state and keep `.crimson/` ignored by Git.
