# OAuth 2.0 & Authentication

Crimson includes a **100% pure-Blood OAuth 2.0 engine** (`auth.blood`) implementing:
- **RFC 7636 PKCE (`S256`)** using `std.sys.Random` + `std.crypto.sha256` + unpadded Base64url
- **Loopback HTTP callback server** on `127.0.0.1:0` (OS-assigned free port) via `std.sys.Net`
- **RFC 8628 Device Authorization Flow** for headless or device-code providers
- **Automatic token refresh** (`grant_type=refresh_token`) before expired or near-expiring (`< 60s`) requests
- **Local credential store** at `.crimson/auth.json` (excluded from Git via `.gitignore`)

## Automatic Startup Browser Login

On a fresh launch (`crimson`), if no saved OAuth profile or API key environment variable is found—and you did not explicitly select a local provider (`--provider ollama`, `--provider lmstudio`) or pass `--no-auto-login`—Crimson automatically opens your browser and starts OAuth PKCE sign-in.

## Supported Providers

### 1. OpenRouter (Zero-Config PKCE — Default)
Works immediately out of the box with no Client ID or secret:

```sh
# Automatic on first launch, or run explicitly:
crimson auth login openrouter

# Or inside the TUI:
/login openrouter
```

This opens `https://openrouter.ai/auth`, captures the authorization code on `http://127.0.0.1:<port>/callback`, exchanges it at `https://openrouter.ai/api/v1/auth/keys` with your PKCE `code_verifier`, and stores the resulting key in `.crimson/auth.json`.

### 2. Google Gemini (OAuth 2.0 PKCE + Auto-Refresh)
Provide a Google Cloud Desktop OAuth Client ID via environment variable, CLI flag, or `.crimson/oauth_clients.json`:

```powershell
$env:CRIMSON_GOOGLE_CLIENT_ID = "your-client-id.apps.googleusercontent.com"
# Optional if your OAuth client requires a secret:
$env:CRIMSON_GOOGLE_CLIENT_SECRET = "your-client-secret"

.\crimson.exe auth login google
# Or launch directly into Gemini:
.\crimson.exe --provider gemini
```

When authenticated via Google OAuth, Crimson sends `Authorization: Bearer <access_token>` (instead of `x-goog-api-key`) and automatically refreshes expired tokens using `refresh_token`.

### 3. Custom OAuth 2.0 / OIDC or Device Flow Providers
Configure any OpenAI-compatible OAuth 2.0 server via `.crimson/oauth_clients.json`:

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

Then sign in with:
```sh
crimson auth login custom
# or inside the TUI:
/login custom
```

Alternatively, configure custom OAuth via environment variables:
`CRIMSON_OAUTH_AUTH_URL`, `CRIMSON_OAUTH_TOKEN_URL`, `CRIMSON_OAUTH_DEVICE_URL`, `CRIMSON_OAUTH_CLIENT_ID`, `CRIMSON_OAUTH_CLIENT_SECRET`, `CRIMSON_OAUTH_SCOPE`.

### 4. API Keys (Fallback)
You can always authenticate with standard environment variables (`CRIMSON_API_KEY`, `GEMINI_API_KEY`, `OPENAI_API_KEY`, `OPENROUTER_API_KEY`) or set a session-only key inside the TUI with `/key <secret>`.

## CLI Auth Commands

| Command | Description |
|---|---|
| `crimson auth login [provider]` | Start browser PKCE (or Device Flow) login (`openrouter`, `google`, `custom`) |
| `crimson auth status` | List signed-in accounts, auth kind, and token expiration status |
| `crimson auth refresh [provider]` | Manually refresh an OAuth Bearer access token |
| `crimson auth logout [provider\|all]` | Remove saved credentials from `.crimson/auth.json` |

> **Security Note:** Blood is early pre-alpha (`0.x`) and its standard `std.crypto` / `tls` packages are currently unaudited. Treat `.crimson/auth.json` as sensitive local state and keep `.crimson/` ignored by Git.
