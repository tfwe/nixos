#!/usr/bin/env bash
# pc-shell: run commands on the PC WSL2 host as user carlo (no command allowlist).
# Usage:
#   pc-shell exec [--cwd DIR] [--timeout SECONDS] <command string>
#   pc-shell start [--cwd DIR] <command string>
#   pc-shell status <job_id>
#   pc-shell logs <job_id> [lines]
#   pc-shell stop <job_id>
#   pc-shell list
# Background jobs started with `start` are detached on the PC and keep running
# after the SSH connection closes; their output goes to
# ~carlo/.local/state/pc-shell/jobs/<job_id>/run.log on the PC.
set -euo pipefail

remote_script="${PC_SHELL_REMOTE_SCRIPT:?PC_SHELL_REMOTE_SCRIPT is not set}"
ssh_config="${PC_SHELL_SSH_CONFIG:?PC_SHELL_SSH_CONFIG is not set}"
ssh_bin="${PC_SHELL_SSH_BIN:-ssh}"

usage() {
  sed -n '3,11p' "$0" | sed 's/^# \{0,1\}//'
  exit 2
}

b64() { printf '%s' "$1" | base64 -w0; }

[ "$#" -ge 1 ] || usage
action="$1"
shift

cwd_b64="-"
timeout_s=60
args=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --cwd)
      [ "$#" -ge 2 ] || usage
      cwd_b64="$(b64 "$2")"
      shift 2
      ;;
    --timeout)
      [ "$#" -ge 2 ] || usage
      timeout_s="$2"
      shift 2
      ;;
    --)
      shift
      args+=("$@")
      break
      ;;
    *)
      args+=("$1")
      shift
      ;;
  esac
done

remote_args=()
case "$action" in
  exec)
    [ "${#args[@]}" -ge 1 ] || usage
    [[ "$timeout_s" =~ ^[0-9]+$ ]] || { echo "pc-shell: --timeout must be seconds" >&2; exit 2; }
    remote_args=(exec "$cwd_b64" "$timeout_s" "$(b64 "${args[*]}")")
    ;;
  start)
    [ "${#args[@]}" -ge 1 ] || usage
    remote_args=(start "$cwd_b64" "$(b64 "${args[*]}")")
    ;;
  status|stop)
    [ "${#args[@]}" -eq 1 ] || usage
    remote_args=("$action" "${args[0]}")
    ;;
  logs)
    [ "${#args[@]}" -ge 1 ] || usage
    remote_args=(logs "${args[0]}" "${args[1]:-100}")
    ;;
  list)
    remote_args=(list)
    ;;
  *)
    usage
    ;;
esac

quoted="bash -s --"
for a in "${remote_args[@]}"; do
  printf -v q '%q' "$a"
  quoted+=" $q"
done

exec "$ssh_bin" -F "$ssh_config" wsl-carlo -- "$quoted" < "$remote_script"
