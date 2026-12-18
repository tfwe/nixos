# `tfwe/nixos` — Declarative NixOS 26.11 Fleet

Clean 2026 NixOS monorepo unifying the **Dell XPS 15 7590** (`xps`), **Desktop PC** (`pc`), **Raspberry Pi 4B** (`pi`, re-exported from [`tfwe/pi-nixos`](https://github.com/tfwe/pi-nixos)), and the **XPS Installer ISO** (`xps-installer`).

## Layout

- `flake.nix` — NixOS 26.11 inputs, `formatter`, `devShell`, `deploy` app, `xps-installer-iso`, and host outputs (`xps`, `pc`, `pi`, `pi-bootstrap`, `xps-installer`).
- `lib/keys.nix` — Shared public SSH keys for `carlo`.
- `modules/` — Reusable NixOS modules (`core`, `desktop`, `hardware`).
- `hosts/` — Per-machine configs (`xps`, `pc`, `xps-installer`).
- `home/carlo/` — Modular Home Manager configs (`core`, `neovim`, `desktop`, `plasma-xps`, `plasma-pc`, `xps`, `pc`).
- `pkgs/` — Custom packages (`sweet-mars`).
- `scripts/deploy.sh` — Build on the PC and push/activate closures over Tailscale (`nix run .#deploy -- <xps|pi|pc>`).

## Common Commands

```bash
# Build on PC and deploy to any host over Tailscale (passwordless once wheelNeedsPassword = false is active)
nix run .#deploy -- xps
nix run .#deploy -- pi
nix run .#deploy -- pc

# Build Ventoy-ready XPS installer ISO
nix build .#xps-installer-iso

# Lint & check locally
nix develop -c bash -c 'statix check . && deadnix --fail . && shellcheck hosts/xps-installer/install-xps.sh scripts/deploy.sh'
```
