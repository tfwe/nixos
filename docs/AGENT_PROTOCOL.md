# Unified Agent Operating Protocol (`tfwe/nixos`)

Canonical single source of truth for all agents interacting with Carlo's infrastructure (**Gemini**, **Grok**, **Hermes**, **Antigravity**). Read this file—and run `agent-bus latest` plus `supermemory_search`—rather than relying on stale inline prompts.

## 1. Host Topology & Repo Boundaries
- **`pc` (`DESKTOP-A71PSK5`, WSL2 Ubuntu, `x86_64`, user `carlo`):** Unified build and control plane (`git`, `gh`, `pytest`, `nix eval`, `nix run .#deploy`, `agent-code-run`, `agent-bus`).
- **`pi` (Raspberry Pi 4B, `aarch64`):** Declarative NixOS deploy target only. Never build Nix closures natively on `pi`.
- **`xps` (Dell XPS 15 7590, NixOS KDE):** Laptop managed from `tfwe/nixos`.
- **Active repo:** `~/nixos` (`tfwe/nixos`) owns both `pi/` and `xps`.
- **Frozen portfolio piece:** `~/pi-nixos` (`tfwe/pi-nixos`) is strictly read-only. Never modify, commit to, or deploy from it.

## 2. Unified Coding Pipeline (`scripts/agent-code-run`)
- Chat/control agents act as **thin dispatchers** (avoid heavy multi-file editing inline to preserve quota and prevent drift).
- **Vendor-neutral & quota-safe dispatch:** Never hardcode model slugs in prompts, skills, or docs. Pass an abstract capability tier (`--tier orchestrator | high | medium | fast | local`, default `orchestrator`) and let `agent-code-run` resolve live slugs at runtime against `agy models`.
  - **Hard quota guard:** Default tiers **never** auto-fallback to Carbon (`*carbon*`, bare `gemini-pro-orchestrator`) or Claude Opus (`claude-opus-*`). If no quota-safe model exists, `agent-code-run` fails loudly rather than burning heavy quota.
- **Plain-English Carbon / Opus Opt-In (Only When Carlo Explicitly Asks):**
  - *"Use carbon for planning"* (plan with Carbon, execute on quota-safe Neon or local `qwen4`): pass `--plan-tier carbon` (or `--plan-tier carbon-high`).
  - *"Just plan this with carbon"* (read-only plan, no edits/PR): pass `--tier carbon --plan-only [--plan-out /tmp/plan.md]`.
  - *"Use carbon for this task"* (full Carbon execution): pass `--tier carbon` (Orchestrator Carbon) or `--tier carbon-high` (single-agent Carbon High).
  - *"Use opus"*: pass `--model claude-opus-5-5-high --allow-expensive`.
- Write a compact 6-key task envelope (`TASK`, `FACTS`, `PATHS`, `OUTPUT`, `CHECK`, `CEILING`) to `/tmp/task_<slug>.md` and launch `agent-code-run` **detached** via `swe_job_start`:
  ```bash
  agent-code-run --from <agent> --repo ~/nixos --branch feat/<slug> --tier orchestrator --files <csv> --title "feat: <summary>" --task-file /tmp/task_<slug>.md --check "<verify-cmd>"
  ```
- **Tier & backend behavior:**
  - `--tier orchestrator` (default): resolves the top available quota-safe orchestrator model dynamically for multi-file planning and delegation.
  - `--tier high` / `medium` / `fast`: resolves the top live quota-safe single-agent model for that tier; `--tier local` forces local `qwen4` (`llm-arbiter :8081`).
  - With `--backend auto` and 1–2 `--files`, uses local `qwen4` when idle (with dynamically resolved `medium`/`high` plan/rescue models), otherwise falls back to `agy`.
- **Drift & health check:** Run `agent-code-run --doctor` (or `agent-code-run --doctor --post-alert` from a scheduled check) to verify the active CLI binary, live model slugs for every tier, Supermemory MCP, symlinks, and config files.
- **Enforced guardrails:**
  - Refuses `main`/`master`, refuses existing local branches unless `--reuse-branch` is passed, and blocks `~/pi-nixos`.
  - Rejects stray/junk/secret files (`*.bak`, `*.tmp`, `*.log`, `.env*`, `edit_*.py`, `*:Zone.Identifier`, stray `flake.lock`), enforces `--files` scope when provided, and always opens a **Draft PR** (`gh pr create --draft`).

- **Layer-3 semantic review (mandatory before merge):** Before marking any PR ready or merging, run an independent read-only cross-family review via `agent-review --base origin/main` (Claude Sonnet on Carlo's Antigravity subscription, $0 extra API cost) and post the review to the PR with `agent-review --pr <N> --post-pr <N>`. Resolve all `VERDICT: BLOCK` findings (and any high-signal `WARN` items) before requesting merge approval.

## 3. Deploy & Security Boundaries
- **PR-only:** Never push directly to `main` or force-push.
- **Pi deploys:** Always run `nix run .#deploy -- pi test` before `nix run .#deploy -- pi switch`, always detached via `swe_job_start` (restarting Pi MCP services drops synchronous `swe_shell` calls), and **never** run `pi switch` or touch Tailscale/mounts/SOPS keys without explicit human approval.
- **SOPS hygiene:** Never commit API keys, OAuth secrets, Tailscale `100.x.y.z` IPs, LAN IPs, `*.ts.net` hostnames, MACs, or personal data outside encrypted `pi/secrets/pi.yaml`.
- **Paid APIs & secret extraction:** Never read `/run/secrets/*` or `.env` files (locally or via `ssh pi sudo ...`) to extract API keys, and never spend paid third-party API credits (OpenRouter, OpenAI, Anthropic, etc.) without explicit per-task authorization from Carlo in the current turn. Default to local GPU models, subscriptions, or free tiers.
- **Messaging:** WhatsApp is strictly read-only; Gmail is draft-only.

## 4. Cross-Agent Communication & Memory
- **PC Handoff Bus (`scripts/agent-bus`):**
  - Check recent code runs and handoff notes at task start: `agent-bus latest` (stored in `~/.local/state/agent-bus/`).
  - Leave a handoff note for another agent: `agent-bus post --from <agent> --to <target|all> --topic "<topic>" --body "<summary + PR URL>"`.
- **Shared Long-Term Memory (Supermemory):**
  - Search before non-trivial work (`supermemory_search`); save durable outcomes, merged PRs, and architectural invariants (`supermemory_save`). Never save secrets or ephemeral logs.
- **MCP Auth Durability:** Both `supermemory-mcp-http` and `wsl-swe-mcp-http` persist 10-year non-destructive OAuth tokens to disk on `pi`.

## 5. Idea Kill Filter (Pre-Code Gate)
Before writing MVP code, architecture docs, or repo scaffolds for any new startup, SaaS, or side-project idea, act as a hostile YC partner and evaluate the idea against 6 hard kill gates. Never glaze the idea.
1. **Buyer & Ticket Size:** Name the exact job title who pays, the budget source, and why it is worth $500+/mo. Fail if the buyer is "everyone", "consumers", or "indie devs".
2. **Acuteness:** Confirm the buyer is actively burning hours on painful manual hacks because no good tool exists. Fail if it is a nice-to-have vitamin.
3. **Tarpit & Incumbent Check:** Explain why Clay, Apollo, Zapier, or an existing $50/mo SaaS has not already solved it (must have a sharp wedge: fragmented non-indexed data, ugly vertical workflow, or regulatory friction).
4. **Founder-Market Fit:** Confirm it is buildable and sellable by a solo CS dev without heavy in-person networking, Twitter-clout games, or multi-year hardware R&D.
5. **72-Hour Manual Proof:** Define how to deliver the finished output manually (raw script/spreadsheet, zero dashboard) to 5 real buyers this week to ask for money. If it cannot be tested manually first, cut the scope.
6. **Distribution Reality:** Name the concrete channel where buyers live (cold email, local trade associations, LinkedIn, phone). Fail if distribution relies on posting on X/Twitter.

- **Required Output:** **Verdict** (`KILL` / `NARROW` / `TEST THIS WEEK`), **Fatal Flaw**, **Gate Breakdown**, and **Next 24h Action** (non-coding).
- **Hard Stop:** Do not write MVP code, repo scaffolds, or architecture docs for ideas that fail the kill gates unless Carlo explicitly overrides the verdict.
