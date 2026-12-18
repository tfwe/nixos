#!/usr/bin/env bash
set -euo pipefail

ALLOW_STALE_PI=0
POSITIONAL=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --allow-stale-pi)
      ALLOW_STALE_PI=1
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

if [[ "${HOST}" == "pi" && "${ALLOW_STALE_PI}" -eq 0 ]]; then
  LOCKED_REV=""
  if command -v jq >/dev/null 2>&1; then
    LOCKED_REV="$(jq -r '.nodes["pi-nixos"].locked.rev // empty' "${FLAKE_ROOT}/flake.lock")"
  elif command -v python3 >/dev/null 2>&1; then
    LOCKED_REV="$(python3 -c 'import json, sys; d = json.load(open(sys.argv[1], encoding="utf-8")); print(d.get("nodes", {}).get("pi-nixos", {}).get("locked", {}).get("rev", ""))' "${FLAKE_ROOT}/flake.lock")"
  else
    echo "Error: neither jq nor python3 is available to inspect flake.lock." >&2
    exit 1
  fi

  if [[ -z "${LOCKED_REV}" || "${LOCKED_REV}" == "null" ]]; then
    echo "Error: could not read nodes[\"pi-nixos\"].locked.rev from ${FLAKE_ROOT}/flake.lock." >&2
    exit 1
  fi

  if REMOTE_OUT="$(git ls-remote https://github.com/tfwe/pi-nixos.git refs/heads/main 2>/dev/null)"; then
    REMOTE_REV="${REMOTE_OUT%%[[:space:]]*}"
    if [[ -n "${REMOTE_REV}" && "${LOCKED_REV}" != "${REMOTE_REV}" ]]; then
      echo "Error: pi-nixos lock (${LOCKED_REV}) is behind origin/main (${REMOTE_REV})." >&2
      echo "Run 'nix flake update pi-nixos' or pass '--allow-stale-pi' to deploy anyway." >&2
      exit 1
    elif [[ -z "${REMOTE_REV}" ]]; then
      echo "Warning: git ls-remote returned empty output for pi-nixos; continuing with locked rev ${LOCKED_REV}." >&2
    fi
  else
    echo "Warning: failed to query remote pi-nixos (offline or network error); continuing with locked rev ${LOCKED_REV}." >&2
  fi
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
