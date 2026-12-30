#!/usr/bin/env bash
set -euo pipefail

cd "$HOME/nixos"

SECRETS_FILE="pi/secrets/pi.yaml"
KEY_FILE="${SOPS_AGE_KEY_FILE:-$HOME/.config/sops/age/keys.txt}"

if [[ ! -f "$SECRETS_FILE" ]]; then
  echo "ERROR: $HOME/nixos/$SECRETS_FILE not found. Pull tfwe/nixos first." >&2
  exit 1
fi

if [[ ! -r "$KEY_FILE" ]]; then
  echo "ERROR: Age key file not readable at $KEY_FILE." >&2
  echo "Copy your age private key there (chmod 600) or set SOPS_AGE_KEY_FILE." >&2
  exit 1
fi

run_sops() {
  if command -v sops >/dev/null 2>&1; then
    SOPS_AGE_KEY_FILE="$KEY_FILE" sops "$@"
  elif command -v nix >/dev/null 2>&1; then
    SOPS_AGE_KEY_FILE="$KEY_FILE" nix --extra-experimental-features 'nix-command flakes' \
      shell nixpkgs#sops -c sops "$@"
  else
    echo "ERROR: Neither 'sops' nor 'nix' is in PATH." >&2
    exit 1
  fi
}

echo "Decrypting SWE MCP OAuth credentials locally (never leaves this terminal)..." >&2
CLIENT_ID="$(run_sops -d --extract '["supermemory_mcp_oauth_client_id"]' "$SECRETS_FILE")"
CLIENT_SECRET="$(run_sops -d --extract '["supermemory_mcp_oauth_client_secret"]' "$SECRETS_FILE")"

FUNNEL_URL="(could not reach pi over SSH — run: ssh pi 'tailscale funnel status')"
if command -v ssh >/dev/null 2>&1; then
  RAW_HOST="$(ssh -o BatchMode=yes -o ConnectTimeout=5 pi "tailscale funnel status" 2>/dev/null \
    | grep -Eo 'https://[A-Za-z0-9.-]+\.ts\.net' | head -n1 || true)"
  if [[ -n "$RAW_HOST" ]]; then
    FUNNEL_URL="${RAW_HOST}/mcp"
  fi
fi

cat <<EOF

=== Gemini Custom Connector (SWE) ===
Connectors page:   https://gemini.google.com/customize/connectors
Name:              SWE
MCP Server URL:    ${FUNNEL_URL}
OAuth Client ID:   ${CLIENT_ID}
OAuth Client Sec:  ${CLIENT_SECRET}

Next step in the second Gemini account:
1. Open the Connectors page above -> + Custom -> paste the URL, Client ID, and Client Secret -> Connect.
2. In a new chat, paste:
   Read every SKILL.md (and any files under scripts/) inside ~/nixos/pc/gemini/skills/ via swe_shell and save each one as a Gemini skill.
3. Paste the 13 entries from ~/nixos/pc/gemini/SAVED_INFO.md into Gemini Settings -> Saved info.
EOF
