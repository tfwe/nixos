#!/usr/bin/env bash
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

status=0

# a. SOPS metadata
echo "Checking SOPS metadata..."
shopt -s nullglob
sops_files=(secrets/*.yaml)
for f in "${sops_files[@]}"; do
  if ! grep -qE "^sops:" "$f"; then
    echo "FAIL: $f missing sops metadata"
    status=1
  fi
done

# b. Secret tokens & tracked rclone.conf
echo "Checking secret tokens and tracked rclone.conf..."
if git grep -n -I -E "tskey-auth-|AGE-SECRET-KEY-|BEGIN OPENSSH PRIVATE KEY" -- . ":!scripts/check.sh"; then
  echo "FAIL: Found secret tokens"
  status=1
fi

if git ls-files "*rclone.conf*" | grep -q .; then
  echo "FAIL: Tracked rclone.conf found"
  git ls-files "*rclone.conf*"
  status=1
fi

# c. [net-id-guard]
echo "Checking net-id-guard..."
net_guard_output="$(git grep -n -I -E "([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.[0-9]+\.[0-9]+|192\.168\.[0-9]+\.[0-9]+" -- . ":!secrets/" ":!scripts/check.sh" ":!*.lock" || true)"
filtered_net_guard="$(echo "$net_guard_output" | grep -vE "allow-net-id|100\.64\.0\.0/10" || true)"
if [ -n "$filtered_net_guard" ]; then
  echo "FAIL: [net-id-guard] violations found:"
  echo "$filtered_net_guard"
  status=1
fi

# d. shellcheck
echo "Checking shellcheck..."
if ! command -v shellcheck >/dev/null 2>&1; then
  echo "FAIL: shellcheck command not found. Please run inside nix develop."
  status=1
else
  shopt -s nullglob
  scripts_files=(scripts/*.sh pc/*.sh)
  if [ "${#scripts_files[@]}" -gt 0 ]; then
    shellcheck "${scripts_files[@]}"
  fi
fi

if [ "$status" -eq 0 ]; then
  echo "OK: All checks passed successfully."
else
  echo "FAIL: Some checks failed."
  exit 1
fi
