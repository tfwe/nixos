# `tfwe/nixos` — Declarative NixOS 26.11 Fleet

Clean 2026 NixOS monorepo unifying the **Dell XPS 15 7590** (`xps`), **Desktop PC** (`pc`), **Desktop PC WSL2** (`pc-wsl`), **Raspberry Pi 4B** (`pi`, configured in this repo under `pi/`), and the **XPS Installer ISO** (`xps-installer`).

## Layout

- `flake.nix` — NixOS 26.11 inputs, `formatter`, `devShell`, `deploy` app, `xps-installer-iso`, `pc-wsl-tarball`, and host outputs (`xps`, `pc`, `pc-wsl`, `pi`, `pi-bootstrap`, `xps-installer`).
- `lib/keys.nix` — Shared public SSH keys for `carlo`.
- `modules/` — Reusable NixOS modules (`core`, `desktop`, `hardware`).
- `hosts/` — Per-machine configs (`xps`, `pc`, `pc-wsl`, `xps-installer`).
- `home/carlo/` — Modular Home Manager configs (`core`, `neovim`, `desktop`, `plasma-xps`, `plasma-pc`, `xps`, `pc`, `pc-wsl`).
- `pkgs/` — Custom packages (`sweet-mars`).
- `pc/` — Windows + WSL2 PC bootstrapper (`pc/bootstrap.sh`), `.gemini` config templates, and Windows Scheduled Task XML templates (`pc/windows/`).
- `scripts/deploy.sh` — Build on the PC and push/activate closures over Tailscale (`nix run .#deploy -- <xps|pi|pc>`).

## Parallel NixOS-WSL Bootstrap (`pc-wsl`)

1. Building the tarball from Ubuntu WSL2:
   ```bash
   nix build .#pc-wsl-tarball
   sudo ./result/bin/nixos-wsl-tarball-builder /mnt/c/Users/<user>/Downloads/pc-wsl.wsl
   ```
2. Importing as a separate `NixOS` distro in Windows PowerShell without replacing `Ubuntu`:
   ```powershell
   wsl --import NixOS C:\WSL\NixOS C:\Users\<user>\Downloads\pc-wsl.wsl --version 2
   wsl -d NixOS
   ```
3. Switching inside `pc-wsl`:
   ```bash
   sudo nixos-rebuild switch --flake .#pc-wsl
   ```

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
