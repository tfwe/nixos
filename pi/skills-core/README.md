# skills-core

Immutable, NixOS-managed core skills mounted read-only at `/var/lib/hermes/skills-core`.

- Changes here are versioned in `tfwe/nixos` (`pi/skills-core/`) and deployed declaratively via NixOS (`nix run .#deploy -- pi`).
- Agent-editable domain skills belong exclusively in `/var/lib/hermes/skills-mutable/` (Git-backed for clean `git revert` rollback and mirrored to Drive every 6 hours).
