#!/usr/bin/env bash
set -euo pipefail

DRY_RUN=0
CHECK_MODE=0
DRIFT_COUNT=0
SKIP_WINDOWS=0
WITH_TASKS=0
WIN_USER=""

usage() {
  cat <<'EOF'
Usage: pc/bootstrap.sh [options]

Idempotently sync WSL2 and Windows PC dotfiles, symlinks, and Antigravity/MCP configs
from tfwe/nixos.

Options:
  -n, --dry-run            Show planned changes without modifying any files
  -c, --check              Dry-run drift check; exit 1 if any file/symlink differs
      --skip-windows       Only sync WSL2 files/symlinks (skip /mnt/c/Users/<User>)
      --win-user <Name>    Windows username under /mnt/c/Users (auto-detected by default)
      --with-tasks         Also run pc/windows/register-tasks.ps1 via powershell.exe
  -h, --help               Show this help
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    -n|--dry-run)
      DRY_RUN=1
      shift
      ;;
    -c|--check)
      DRY_RUN=1
      CHECK_MODE=1
      shift
      ;;
    --skip-windows)
      SKIP_WINDOWS=1
      shift
      ;;
    --win-user)
      if [ "$#" -lt 2 ]; then
        echo "ERROR: --win-user requires a value" >&2
        exit 2
      fi
      WIN_USER="$2"
      shift 2
      ;;
    --with-tasks)
      WITH_TASKS=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "ERROR: Unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

log() {
  printf '%s\n' "$*"
}

mark_drift() {
  DRIFT_COUNT=$((DRIFT_COUNT + 1))
}

ensure_dir() {
  local dir="$1"
  if [ -d "$dir" ]; then
    return 0
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    log "[drift] missing dir $dir"
    mark_drift
  else
    mkdir -p "$dir"
    log "[ok] mkdir -p $dir"
  fi
}

ensure_symlink() {
  local target="$1"
  local link_path="$2"

  if [ ! -e "$target" ]; then
    echo "ERROR: Symlink target does not exist: $target" >&2
    exit 1
  fi

  ensure_dir "$(dirname "$link_path")"

  if [ -L "$link_path" ] && [ "$(readlink -f "$link_path")" = "$(readlink -f "$target")" ]; then
    log "[ok] symlink $link_path -> $target"
    return 0
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    mark_drift
    if [ -e "$link_path" ] || [ -L "$link_path" ]; then
      log "[drift] replace $link_path -> $target"
    else
      log "[drift] missing symlink $link_path -> $target"
    fi
    return 0
  fi

  ln -sfn "$target" "$link_path"
  log "[updated] symlink $link_path -> $target"
}

sync_copy() {
  local src="$1"
  local dst="$2"

  ensure_dir "$(dirname "$dst")"

  if [ -f "$dst" ] && cmp -s "$src" "$dst"; then
    log "[ok] copy $dst"
    return 0
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    mark_drift
    log "[drift] copy differs: $src -> $dst"
    return 0
  fi

  cp "$src" "$dst"
  log "[updated] copy $dst"
}

merge_json() {
  local template="$1"
  local dst="$2"
  local mode="${3:-}"

  ensure_dir "$(dirname "$dst")"

  local rc=0
  python3 - "$template" "$dst" "$DRY_RUN" "$mode" <<'PY' || rc=$?
import json
import os
import pathlib
import sys
import tempfile

template_path = pathlib.Path(sys.argv[1])
dst_path = pathlib.Path(sys.argv[2])
dry_run = sys.argv[3] == "1"
mode_str = sys.argv[4]

template = json.loads(template_path.read_text(encoding="utf-8"))

if dst_path.exists():
    current_raw = dst_path.read_text(encoding="utf-8")
    try:
        current = json.loads(current_raw)
    except json.JSONDecodeError as exc:
        raise SystemExit(f"ERROR: Invalid JSON in {dst_path}: {exc}")
else:
    current = {}

def deep_merge(base, override):
    if not isinstance(base, dict) or not isinstance(override, dict):
        return override
    merged = dict(base)
    for k, v in override.items():
        if k in merged and isinstance(merged[k], dict) and isinstance(v, dict):
            merged[k] = deep_merge(merged[k], v)
        elif k in merged and isinstance(merged[k], list) and isinstance(v, list):
            combined = list(merged[k])
            for item in v:
                if item not in combined:
                    combined.append(item)
            merged[k] = combined
        else:
            merged[k] = v
    return merged

merged = deep_merge(current, template)

if merged == current and dst_path.exists():
    print(f"[ok] json {dst_path}")
    sys.exit(0)

if dry_run:
    print(f"[drift] json differs: {template_path} -> {dst_path}")
    sys.exit(10)

rendered = json.dumps(merged, indent=2) + "\n"
dst_path.parent.mkdir(parents=True, exist_ok=True)
fd, tmp_name = tempfile.mkstemp(dir=str(dst_path.parent), prefix=".bootstrap.", suffix=".tmp")
try:
    with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(rendered)
    if mode_str:
        os.chmod(tmp_name, int(mode_str, 8))
    os.replace(tmp_name, dst_path)
finally:
    if os.path.exists(tmp_name):
        os.unlink(tmp_name)

print(f"[updated] json {dst_path}")
PY
  if [ "$rc" -eq 10 ]; then
    mark_drift
  elif [ "$rc" -ne 0 ]; then
    exit "$rc"
  fi
}

detect_win_home() {
  if [ -n "$WIN_USER" ]; then
    printf '/mnt/c/Users/%s' "$WIN_USER"
    return 0
  fi

  local candidate
  for candidate in "/mnt/c/Users/${USER}" "/mnt/c/Users/${USER^}"; do
    if [ -d "$candidate" ]; then
      printf '%s' "$candidate"
      return 0
    fi
  done

  return 1
}

log "==> Syncing WSL2 symlinks & Antigravity/MCP configs"
ensure_symlink "$REPO_ROOT/scripts/agent-code-run" "$HOME/bin/agent-code-run"
ensure_symlink "$REPO_ROOT/scripts/agent-bus" "$HOME/bin/agent-bus"
ensure_symlink "$REPO_ROOT/scripts/agy-run" "$HOME/bin/agy-run"
ensure_symlink "$REPO_ROOT/scripts/pc-coder-daemon" "$HOME/bin/pc-coder-daemon"
ensure_symlink "$REPO_ROOT/scripts/agent-review" "$HOME/bin/agent-review"
ensure_symlink "$REPO_ROOT/pi/scripts/supermemory-mcp.py" "$HOME/.local/bin/supermemory-mcp.py"
ensure_symlink "$REPO_ROOT/pc/gemini/GEMINI.md" "$HOME/.gemini/GEMINI.md"

merge_json "$REPO_ROOT/pc/gemini/wsl/mcp_config.json" "$HOME/.gemini/config/mcp_config.json" "0644"
merge_json "$REPO_ROOT/pc/gemini/wsl/config.json" "$HOME/.gemini/config/config.json" "0600"
merge_json "$REPO_ROOT/pc/gemini/wsl/antigravity-cli-settings.json" "$HOME/.gemini/antigravity-cli/settings.json" "0600"

if [ "$SKIP_WINDOWS" -eq 0 ] && [ -d /mnt/c/Users ]; then
  if WIN_HOME="$(detect_win_home)"; then
    log "==> Syncing Windows configs under $WIN_HOME"
    sync_copy "$REPO_ROOT/pc/gemini/GEMINI.md" "$WIN_HOME/.gemini/GEMINI.md"
    merge_json "$REPO_ROOT/pc/gemini/windows/mcp_config.json" "$WIN_HOME/.gemini/config/mcp_config.json"
    merge_json "$REPO_ROOT/pc/gemini/windows/config.json" "$WIN_HOME/.gemini/config/config.json"
    merge_json "$REPO_ROOT/pc/gemini/windows/antigravity-cli-settings.json" "$WIN_HOME/.gemini/antigravity-cli/settings.json"
  else
    log "[warn] Could not auto-detect Windows user directory under /mnt/c/Users; pass --win-user <Name>"
  fi

  if [ "$WITH_TASKS" -eq 1 ]; then
    PS_EXE="/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe"
    if [ ! -x "$PS_EXE" ]; then
      echo "ERROR: powershell.exe not found at $PS_EXE" >&2
      exit 1
    fi
    WIN_SCRIPT="$(wslpath -w "$REPO_ROOT/pc/windows/register-tasks.ps1")"
    if [ "$DRY_RUN" -eq 1 ]; then
      log "[dry-run] $PS_EXE -NoProfile -ExecutionPolicy Bypass -File $WIN_SCRIPT -WhatIf"
    else
      log "==> Registering Windows Scheduled Tasks"
      "$PS_EXE" -NoProfile -ExecutionPolicy Bypass -File "$WIN_SCRIPT"
    fi
  elif [ "$CHECK_MODE" -eq 0 ]; then
    log "[info] Skipping Windows Scheduled Tasks (re-run with --with-tasks or run pc\windows\register-tasks.ps1 from an elevated PowerShell prompt)."
  fi
fi

if [ "$CHECK_MODE" -eq 1 ]; then
  if [ "$DRIFT_COUNT" -gt 0 ]; then
    log "DRIFT: $DRIFT_COUNT item(s) out of sync. Run ./pc/bootstrap.sh to reconcile."
    exit 1
  fi
  log "OK: zero drift across PC/WSL2 symlinks and .gemini configs."
  exit 0
fi

log "Done."
