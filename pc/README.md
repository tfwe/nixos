# PC (Windows + WSL2) Bootstrap & Templates

Declarative templates and an idempotent bootstrapper for the Windows + WSL2 (`Ubuntu`) control plane on `pc`.

## Layout

- `pc/bootstrap.sh` — Idempotently links WSL2 scripts/configs (`agent-code-run`, `agent-bus`, `agy-run`, `supermemory-mcp.py`, `GEMINI.md`) and deep-merges Windows/WSL2 Antigravity & MCP JSON settings without clobbering machine-local keys (`remoteControlHostname`, `sidecars`, extra `trustedWorkspaces`). Supports `--check` (exit `1` on drift, wired into `agent-code-run --doctor`).
- `pc/gemini/GEMINI.md` — Shared thin-pointer global instructions (symlinked on WSL2, copied on Windows).
- `pc/gemini/wsl/` — Native WSL2 templates (`mcp_config.json`, `config.json`, `antigravity-cli-settings.json`).
- `pc/gemini/windows/` — Windows templates (`mcp_config.json`, `config.json`, `antigravity-cli-settings.json`).
- `pc/windows/tasks/` — Parameterized XML templates for `\AntigravityCliDaemon` and `\WSL Ubuntu autostart` (no hardcoded SIDs or hostnames).
- `pc/windows/register-tasks.ps1` — PowerShell helper that renders the XML templates for the current Windows user and registers both tasks via `schtasks.exe`.

> **Secrets boundary:** `~/.gemini/settings.json` (Gemini CLI) holds a local API key and is intentionally excluded from Git and untouched by `pc/bootstrap.sh`.

## Usage

Check for drift (exits non-zero if anything differs):

```bash
./pc/bootstrap.sh --check
```

Preview changes without writing anything:

```bash
./pc/bootstrap.sh --dry-run
```

Apply WSL2 symlinks and merge WSL2 + Windows `.gemini` configs:

```bash
./pc/bootstrap.sh
```

Register or refresh the Windows boot-time Scheduled Tasks (from an elevated PowerShell prompt on Windows):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File \\wsl$\Ubuntu\home\carlo\nixos\pc\windows\register-tasks.ps1
```

Or dry-run the PowerShell registration first with `-WhatIf`.
