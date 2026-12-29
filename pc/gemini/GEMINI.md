# Global Antigravity Instructions (Thin Pointer)

This file intentionally stays minimal so it never goes stale. Always read the live sources of truth below before acting:

1. **Canonical Protocol:** Read `/home/carlo/nixos/docs/AGENT_PROTOCOL.md` (WSL2 `Ubuntu`) before multi-step coding, architecture, or infrastructure work.
2. **Cross-Agent Bus:** Run `agent-bus latest` (via `wsl -d Ubuntu`) at the start of a task to see recent work from Gemini, Grok, and Hermes. After opening a PR or finishing a milestone, log a concise handoff with `agent-bus post --from agy --to all --topic <topic> --body "..."`.
3. **Shared Memory:** Use the configured `supermemory` MCP server (`supermemory_search` / `supermemory_save`) for durable decisions, user preferences, and cross-session context.
4. **Active vs Frozen Repos:** `/home/carlo/nixos` (`tfwe/nixos`, `pi/` subdirectory) is the ONLY active NixOS and Raspberry Pi repo. `/home/carlo/pi-nixos` (`tfwe/pi-nixos`) is a FROZEN portfolio piece — never edit, commit to, or deploy from it.
5. **PR-Only & Deploy Safety:** Always work on a fresh feature branch from `main` and open a Draft PR (`gh pr create --draft`). Never push directly to `main`, never force-push, and never run `nix run .#deploy -- pi switch` without explicit approval from Carlo.
6. **WSL2 & File Hygiene:** Execute git, Nix, Python, and test commands inside WSL2 (`wsl -d Ubuntu`). Keep all repo files UTF-8 with LF line endings and never print or commit secrets.
7. **Paid APIs & Secret Extraction:** Never read `/run/secrets/*` or `.env` files (locally or via `ssh pi sudo ...`) to extract API keys, and never spend paid third-party API credits (OpenRouter, OpenAI, Anthropic, etc.) without explicit per-task authorization from Carlo. Default to local GPU models, subscriptions, or free tiers.
