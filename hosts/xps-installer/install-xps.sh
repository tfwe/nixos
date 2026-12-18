#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Error: install-xps must be run as root (try: sudo install-xps)." >&2
  exit 1
fi

if [[ ! -d /sys/firmware/efi ]]; then
  echo "Error: UEFI boot is required (/sys/firmware/efi not found)." >&2
  echo "Reboot into UEFI mode (with SATA Operation set to AHCI) and try again." >&2
  exit 1
fi

echo "=== Available Block Devices ==="
lsblk -d -o NAME,SIZE,MODEL,TRAN
echo ""

DEFAULT_DISK="/dev/nvme0n1"
read -r -p "Enter target disk path [${DEFAULT_DISK}]: " TARGET_DISK
TARGET_DISK="${TARGET_DISK:-${DEFAULT_DISK}}"

if [[ ! -b "${TARGET_DISK}" ]]; then
  echo "Error: '${TARGET_DISK}' is not a valid block device." >&2
  exit 1
fi

echo ""
echo "WARNING: This will DESTROY ALL DATA on ${TARGET_DISK}."
EXPECTED_CONFIRM="WIPE ${TARGET_DISK}"
read -r -p "Type '${EXPECTED_CONFIRM}' verbatim to continue: " USER_CONFIRM

if [[ "${USER_CONFIRM}" != "${EXPECTED_CONFIRM}" ]]; then
  echo "Confirmation did not match '${EXPECTED_CONFIRM}'. Aborting without changes."
  exit 1
fi

check_network() {
  curl -fsS --max-time 5 https://cache.nixos.org/nix-cache-info >/dev/null 2>&1     || ping -c 1 -W 3 1.1.1.1 >/dev/null 2>&1
}

if ! check_network; then
  echo ""
  echo "Network appears offline. Launching nmtui so you can connect to Wi-Fi or Ethernet..."
  nmtui || true
  if ! check_network; then
    echo "Error: Network is still unreachable. Connect via nmtui and re-run sudo install-xps." >&2
    exit 1
  fi
fi

echo ""
echo "=== Partitioning and formatting ${TARGET_DISK} with disko ==="
disko --mode destroy,format,mount --arg device "\"${TARGET_DISK}\"" /etc/nixos-fleet/hosts/xps/disko.nix

echo ""
echo "=== Copying flake configuration to /mnt/home/carlo/nixos ==="
mkdir -p /mnt/home/carlo
rm -rf /mnt/home/carlo/nixos
cp -rL /etc/nixos-fleet /mnt/home/carlo/nixos
chmod -R u+w /mnt/home/carlo/nixos

echo ""
echo "=== Installing NixOS (flake: /etc/nixos-fleet#xps) ==="
nixos-install --no-root-passwd --flake /etc/nixos-fleet#xps

echo ""
echo "=== Fixing ownership of /home/carlo/nixos ==="
nixos-enter --root /mnt -c 'chown -R carlo:users /home/carlo/nixos'

echo ""
echo "=== Set password for user 'carlo' ==="
nixos-enter --root /mnt -c 'passwd carlo'

echo ""
echo "=== Installation complete! ==="
echo "Next steps:"
echo "  1. Run: reboot"
echo "  2. Remove the installer USB drive when prompted / before boot."
