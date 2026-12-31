---
name: swe-pipeline
description: Run software engineering, debugging, PR, and review workflows across the user's tfwe/* repositories using direct carlo shell access on pc (swe_shell, swe_job_start, agent-code-run, agent-review, agent-bus, gh, and Supermemory), deferring all shared rules to ~/nixos/docs/AGENT_PROTOCOL.md. Use whenever the user asks to design, review, debug, refactor, plan features, or write code or specs for any of their software, portfolio, or infrastructure repositories.
---
# SWE Pipeline (Thin Pointer)

Canonical cross-agent rules (host topology, active vs. frozen repos, `agent-code-run` tiers and quota guards, Layer-3 `agent-review` pre-merge gate, PR-only discipline, deploy safety, `agent-bus`, and Supermemory) live in **`~/nixos/docs/AGENT_PROTOCOL.md`** and repo **`AGENTS.md`**. Do not duplicate or override those rules locally—read them live on `pc` at task start.

## Gemini-Specific Execution Mechanics

1. **Read canonical state first:** Via `swe_shell`, read `~/nixos/docs/AGENT_PROTOCOL.md` (and target repo `AGENTS.md` / `docs/DECISIONS.md`), check `agent-bus latest`, and query `supermemory_search`.
2. **Execute directly—never make the user copy-paste:** Run git, `gh`, lint/test checks, `agent-code-run`, `agent-review`, and approved merges directly on `pc` via `swe_shell` or `swe_job_start`.
3. **Tool constraints:**
   - `swe_shell` rejects embedded newlines (`\n`)—always send single-line commands (`&&`, `;`, or base64-decoded writers).
   - Use `swe_job_start` + `swe_job` for any job lasting >60s, heavy builds, `agent-code-run` runs, or anything that restarts Pi services.
4. **Hard safety gates:**
   - Require explicit approval in the current turn before merging PRs, running `nix run .#deploy -- pi switch`, destructive `rm`, or changing live Tailscale/mounts/SOPS keys.
   - Never extract API keys from `/run/secrets/*` or `.env` files, and never spend paid third-party API credits without explicit per-task authorization.
5. **Close the loop:** Before marking a PR ready or requesting merge approval, run `agent-review --base origin/main` (and `--post-pr <N>`). Log durable outcomes via `supermemory_save` and `agent-bus post`.
