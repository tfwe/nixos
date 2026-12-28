---
name: pi-nixos-issue-triage
description: End-to-end GitHub issue triage, PR-only coding dispatch, and CI verification for tfwe/nixos via ssh wsl-carlo, agent-code-run, and agent-bus.
---

# `tfwe/nixos` Issue Triage & PR Workflow

## Active vs. Frozen Repo
- **`tfwe/nixos`** (`/home/carlo/nixos` on `pc`, `pi/` subdirectory) is the **only** active NixOS / Raspberry Pi repo.
- **`tfwe/pi-nixos`** (`/home/carlo/pi-nixos`) is a **frozen portfolio piece** — never edit, commit to, open PRs on, or deploy from it.

## Canonical PC Execution Bridge (`ssh wsl-carlo`)
Run all `git`, `gh`, `nix eval`, `pytest`, `agent-code-run`, and `agent-bus` commands on the `x86_64` WSL2 PC build host via `ssh wsl-carlo`:
- Check recent cross-agent work first: `ssh wsl-carlo 'agent-bus latest'`
- Inspect repo & PRs: `ssh wsl-carlo 'cd ~/nixos && git status -sb && gh pr list && gh issue list'`
- Run stack drift/health check: `ssh wsl-carlo 'agent-code-run --doctor'`
- Dispatch multi-file or verified coding tasks: write a concise 6-key task envelope (`TASK`, `FACTS`, `PATHS`, `OUTPUT`, `CHECK`, `CEILING`) on `pc` and run `agent-code-run` with vendor-neutral tiers (`--tier orchestrator|high|medium|fast|local`; never hardcode model slugs, and never pass Carbon/Opus flags unless Carlo explicitly asks).
- Post handoffs after opening a PR or finishing a milestone: `ssh wsl-carlo 'agent-bus post --from hermes --to all --topic <topic> --body "..."'`

## End-to-End Triage Workflow
1. **Read protocol & bus first:** Check `~/nixos/docs/AGENT_PROTOCOL.md` and `agent-bus latest` on `pc` so you don't duplicate active work from Gemini, Grok, or Antigravity.
2. **Inspect issue & open PRs:** Use `gh issue view <N>` and `gh pr list` on `pc` (reuse an existing branch/PR if already open).
3. **Custody & approval pre-check:** Stop and escalate to Carlo (`NEEDS-HUMAN`) before touching SOPS keys, `.sops.yaml`, Tailscale networking, `/mnt/ssd` mounts, or merging PRs.
4. **PR-only coding & verification:**
   - Work on a fresh feature branch cut from `origin/main` (never push directly to `main` or force-push).
   - Stage newly created files (`git add`) before `nix eval` (flakes ignore untracked files).
   - Verify with `./scripts/check.sh`, `statix check .`, `deadnix --fail .`, and `nix eval --no-write-lock-file --raw .#nixosConfigurations.pi.config.system.build.toplevel.drvPath` before pushing.
   - Open a **Draft PR** (`gh pr create --draft`) referencing `Closes #<issue>` when applicable.
5. **Check CI:** Inspect `gh pr checks <PR>` and `gh run view <run-id> --log-failed` if a check fails.

## Hard Safety Guardrails
- **Never run `nix run .#deploy -- pi switch`** from Hermes without explicit human approval from Carlo (and always run approved Pi deploys detached from `pc`).
- **Never run `sudo` or inspect isolated service directories on the Pi** (e.g., `/var/lib/comms/`, `/var/lib/jobsearch/`).
- **Never print or commit secrets** (`sops`, `client.env`, API keys, OAuth tokens, Tailscale `100.x.y.z` IPs, LAN IPs, or MAC addresses).
- **Keep `terminal` calls bounded (`timeout <= 300s`)** and avoid unbounded polling loops.
