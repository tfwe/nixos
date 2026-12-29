# Repository Agent Instructions

Before making changes in `tfwe/nixos`, read the canonical operating protocol:

- **Protocol:** [`docs/AGENT_PROTOCOL.md`](docs/AGENT_PROTOCOL.md)
- **Unified coding runner:** [`scripts/agent-code-run`](scripts/agent-code-run) (symlinked at `~/bin/agent-code-run`)
- **Cross-agent handoff bus:** [`scripts/agent-bus`](scripts/agent-bus) (symlinked at `~/bin/agent-bus`)
- **Active invariants ledger:** [`docs/DECISIONS.md`](docs/DECISIONS.md) (enforced by [`pi/tests/test_pi_invariants.py`](pi/tests/test_pi_invariants.py))
- **Layer-3 semantic reviewer:** [`scripts/agent-review`](scripts/agent-review) (symlinked at `~/bin/agent-review`, Claude Sonnet via Antigravity)

## Non-Negotiable Rules

1. Check `agent-bus latest` before starting work and post a short handoff with `agent-bus post` when opening a PR or finishing a milestone.
2. `tfwe/nixos` (`pi/` subdirectory) is the **only** active NixOS / Raspberry Pi repo. Never edit or deploy from `~/pi-nixos` (`tfwe/pi-nixos`, frozen portfolio).
3. PR-only workflow: work on a fresh feature branch from `main` and open a Draft PR (`gh pr create --draft`). Never push directly to `main` or force-push.
4. Never run `nix run .#deploy -- pi switch` without explicit approval from Carlo. Always run Pi deploys detached so MCP/SSH restarts do not interrupt active sessions.
5. Never print or commit secrets (`sops`, `client.env`, tokens, Tailscale hostnames/IPs).
6. Run `agent-review --base origin/main` (and post via `agent-review --pr <N> --post-pr <N>`) before marking any PR ready or requesting merge approval; resolve all `VERDICT: BLOCK` findings first.
