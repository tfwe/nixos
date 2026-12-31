# Gemini `@SWE` Environment Bootstrap & Disaster Recovery

Replicate or restore the full Gemini `@SWE` environment on a second (or replacement) Google account in under 3 minutes.

## What Already Survives Google Account Loss

- **Supermemory primary database:** Lives natively on the Raspberry Pi SSD at `/mnt/ssd/supermemory/data` (not on Google Drive). Google Drive only holds the 6-hourly age-encrypted off-site backup (`supermemory-backup.service`) and hourly Markdown export (`AI-Memory/published/`).
- **MCP server & multi-account auth:** `supermemory-mcp-http` on `pi` (`127.0.0.1:6768`, federating `wsl-swe-mcp-http` on `127.0.0.1:6769`) persists multiple concurrent OAuth 2.1 tokens in `/var/lib/supermemory-mcp-http/oauth-tokens.json` with a 10-year TTL. Connecting a second Gemini account does **not** disconnect the first.
- **Canonical cross-agent rules & repos:** Live in `tfwe/nixos` (`docs/AGENT_PROTOCOL.md`, `docs/DECISIONS.md`), `agent-bus`, and GitHub.

## Step 1: Print Your MCP URL & OAuth Credentials Locally

Run this on `xps` or `pc` (works even when `sops` is not installed globally, by falling back to `nix shell nixpkgs#sops`):

```bash
bash ~/nixos/pc/gemini/get_swe_mcp_oauth.sh
```

Never commit or paste the printed credentials or `*.ts.net` hostname into git, skills, or Supermemory.

## Step 2: Connect the `SWE` Custom Connector in Gemini

1. Open `https://gemini.google.com/customize/connectors` in the second Google account.
2. Select **+ Custom**.
3. Set **Name** to `SWE`, paste the **MCP Server URL** (`https://<pi-funnel-host>/mcp`), expand **Additional settings**, and paste the **OAuth Client ID** and **OAuth Client Secret** printed in Step 1.
4. Select **Next**, approve the OAuth prompt, review the actions, and select **Connect**.

## Step 3: Self-Bootstrap All 12 Custom Skills in One Prompt

Open a new chat in the second Gemini account (with `@SWE` connected) and paste:

> Read every `SKILL.md` (and any files under `scripts/`) inside `~/nixos/pc/gemini/skills/` via `swe_shell` and save each one as a Gemini skill.

Included skills (`pc/gemini/skills/`):
- `ai-memory-inbox`
- `carlo-voice`
- `editorial-visuals`
- `gemini-session-compact`
- `genealogy-pipeline`
- `linkedin-portfolio-showcase`
- `pi-nixos-ops`
- `remote-browser-takeover` (includes `scripts/remote-browser.sh` and `scripts/cdp-helper.js`)
- `skill-self-correction-and-sync`
- `subagent-research-planning`
- `swe-pipeline`
- `wsl-downloadable-scripts`

## Step 4: Restore Gemini Saved Info

Open **Gemini Settings → Saved info** and paste the 13 atomic entries from `pc/gemini/SAVED_INFO.md` one entry at a time.

## Optional: Switching Google Drive `AI-Memory` Sync

Primary memory (`supermemory_*` MCP) works identically from any connected Gemini account with zero Google Drive dependency. Only if you permanently abandon the original Google account, re-authenticate `gogcli` on `pi` as `aimem` to point `ai-mem-ingest`, `ai-mem-publish`, and `supermemory-backup` at the replacement Google Drive.
