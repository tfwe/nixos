#!/usr/bin/env bash
set -euo pipefail

# --allow-stale-pi is accepted and ignored: the Pi config now lives in this repo.
POSITIONAL=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --allow-stale-pi)
      shift
      ;;
    -*)
      echo "Usage: deploy [--allow-stale-pi] <xps|pi|pc> [switch|boot|test]" >&2
      exit 1
      ;;
    *)
      POSITIONAL+=("$1")
      shift
      ;;
  esac
done

if [[ ${#POSITIONAL[@]} -lt 1 || ${#POSITIONAL[@]} -gt 2 ]]; then
  echo "Usage: deploy [--allow-stale-pi] <xps|pi|pc> [switch|boot|test]" >&2
  exit 1
fi

HOST="${POSITIONAL[0]}"
ACTION="${POSITIONAL[1]:-switch}"

case "${ACTION}" in
  switch|boot|test) ;;
  *)
    echo "Error: invalid action '${ACTION}' (expected switch, boot, or test)." >&2
    exit 1
    ;;
esac

case "${HOST}" in
  xps) TARGET="xps" ;;
  pi)  TARGET="pi" ;;
  pc)  TARGET="local" ;;
  *)
    echo "Error: unknown host '${HOST}' (expected xps, pi, or pc)." >&2
    exit 1
    ;;
esac

FLAKE_ROOT="${FLAKE_ROOT:-$PWD}"
if [[ ! -f "${FLAKE_ROOT}/flake.nix" ]]; then
  FLAKE_ROOT="/home/carlo/nixos"
fi

echo "=== Building .#nixosConfigurations.${HOST} on $(hostname) ==="
OUT_PATH="$(nix build --no-link --print-out-paths "${FLAKE_ROOT}#nixosConfigurations.${HOST}.config.system.build.toplevel")"
echo "Built: ${OUT_PATH}"

if [[ "${TARGET}" == "local" ]]; then
  sudo nix-env -p /nix/var/nix/profiles/system --set "${OUT_PATH}"
  sudo "${OUT_PATH}/bin/switch-to-configuration" "${ACTION}"
else
  echo "=== Copying closure to ${TARGET} ==="
  nix copy --no-check-sigs --to "ssh-ng://${TARGET}" "${OUT_PATH}"

  echo "=== Activating (${ACTION}) on ${TARGET} ==="
  REMOTE_CMD="$(printf 'sudo nix-env -p /nix/var/nix/profiles/system --set %q && sudo %q %q' "${OUT_PATH}" "${OUT_PATH}/bin/switch-to-configuration" "${ACTION}")"
  ssh -t "${TARGET}" sh -c "$(printf '%q' "${REMOTE_CMD}")"
fi
