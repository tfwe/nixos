---
name: pi-nixos-ops
description: Work safely with the user's declarative NixOS Raspberry Pi 4B environment managed in tfwe/nixos (pi/ subdirectory) via detached swe_job_start deploys on pc while keeping tfwe/pi-nixos frozen. Use whenever the user asks about their NixOS config, Raspberry Pi, tfwe/nixos, nix run .#deploy, sops secrets, Hermes or Supermemory services, or Pi systemd units.
---
# Pi NixOS Ops (Thin Pointer)

All NixOS/Pi topology, SOPS rules, active invariants (`A-01`–`A-14`), and coding/review/deploy protocols live in **`~/nixos/docs/AGENT_PROTOCOL.md`** and **`~/nixos/docs/DECISIONS.md`** (enforced by `pi/tests/test_pi_invariants.py`). Read those files live on `pc` instead of relying on local summaries.

## Gemini-Specific Safety Rules

1. **Active vs. frozen repo:** `~/nixos` (`tfwe/nixos`, `pi/` subdirectory) is the ONLY active NixOS/Pi repo. `~/pi-nixos` (`tfwe/pi-nixos`) is frozen—never edit, commit to, or deploy from it.
2. **Detached Pi deploys only:** Always run `nix run .#deploy -- pi test` and approved `nix run .#deploy -- pi switch` detached via **`swe_job_start`** (never synchronous `swe_shell`, because restarting Pi MCP services drops active connections). Use `--no-write-lock-file` on `nix eval`/`nix run` and revert accidental `flake.lock` churn.
3. **Explicit approval gate:** Never run `pi switch`, modify live Tailscale networking, `/mnt/ssd` mounts, or SOPS keys without explicit approval from Carlo in the current turn.
4. **Live inspection:** Use `ssh -o BatchMode=yes -o ConnectTimeout=8 pi "..."` via `swe_shell`. Never recursively search `/nix/store/`, never extract secrets from `/run/secrets/*`, and never restart `supermemory.service` casually mid-workflow.
