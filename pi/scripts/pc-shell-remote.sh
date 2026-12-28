#!/usr/bin/env bash
# Runs on the PC as the SSH login user (carlo). Receives the action and
# base64-encoded arguments, so no command text is parsed by a shell before
# it reaches bash -lc here.
#   exec  <cwd_b64|-> <timeout_s> <cmd_b64>
#   start <cwd_b64|-> <cmd_b64>
#   status <job_id>
#   logs <job_id> <lines>
#   stop <job_id>
#   list
set -uo pipefail

state_root="${PC_SHELL_STATE:-$HOME/.local/state/pc-shell/jobs}"

dec() { printf '%s' "$1" | base64 -d; }

enter_cwd() {
  if [ "$1" != "-" ] && [ -n "$1" ]; then
    local d
    d="$(dec "$1")"
    cd "$d" || { echo "pc-shell: cannot cd to $d" >&2; exit 1; }
  fi
}

valid_job() { [[ "$1" =~ ^[A-Za-z0-9_-]{1,80}$ ]]; }

job_state() {
  local dir="$1" pid
  pid="$(cat "$dir/pid" 2>/dev/null || true)"
  if [ -f "$dir/exit_code" ]; then
    echo "finished"
  elif [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
    echo "running"
  else
    echo "exited-unknown"
  fi
}

action="${1:-}"
shift || true

case "$action" in
  exec)
    enter_cwd "${1:--}"
    t="${2:-60}"
    [[ "$t" =~ ^[0-9]+$ ]] || t=60
    cmd="$(dec "${3:-}")"
    if command -v timeout >/dev/null 2>&1; then
      exec timeout --kill-after=5 "$t" bash -lc "$cmd"
    fi
    exec bash -lc "$cmd"
    ;;
  start)
    enter_cwd "${1:--}"
    cmd="$(dec "${2:-}")"
    id="$(date +%Y%m%d-%H%M%S)-$(od -An -N4 -tx1 /dev/urandom | tr -d ' \n')"
    dir="$state_root/$id"
    mkdir -p "$dir" || exit 1
    printf '%s\n' "$cmd" > "$dir/command"
    pwd > "$dir/cwd"
    date -Is > "$dir/started_at"
    # setsid detaches the job from the SSH session so it keeps running after
    # the connection closes (overnight work).
    setsid bash -c 'bash -lc "$1"; echo $? > "$2/exit_code"' pc-shell "$cmd" "$dir" \
      > "$dir/run.log" 2>&1 < /dev/null &
    echo $! > "$dir/pid"
    printf '{"job_id":"%s","pid":%s,"log":"%s"}\n' "$id" "$(cat "$dir/pid")" "$dir/run.log"
    ;;
  status)
    id="${1:-}"
    valid_job "$id" || { echo "pc-shell: invalid job id" >&2; exit 2; }
    dir="$state_root/$id"
    [ -d "$dir" ] || { echo "pc-shell: no such job: $id" >&2; exit 3; }
    printf 'job_id: %s\nstate: %s\n' "$id" "$(job_state "$dir")"
    [ -f "$dir/exit_code" ] && printf 'exit_code: %s\n' "$(cat "$dir/exit_code")"
    printf 'started_at: %s\n' "$(cat "$dir/started_at" 2>/dev/null)"
    printf 'cwd: %s\n' "$(cat "$dir/cwd" 2>/dev/null)"
    printf 'command: %s\n' "$(cat "$dir/command" 2>/dev/null)"
    ;;
  logs)
    id="${1:-}"
    n="${2:-100}"
    valid_job "$id" || { echo "pc-shell: invalid job id" >&2; exit 2; }
    [[ "$n" =~ ^[0-9]+$ ]] || n=100
    dir="$state_root/$id"
    [ -d "$dir" ] || { echo "pc-shell: no such job: $id" >&2; exit 3; }
    printf 'state: %s\n' "$(job_state "$dir")"
    [ -f "$dir/exit_code" ] && printf 'exit_code: %s\n' "$(cat "$dir/exit_code")"
    echo "--- log tail ($n lines) ---"
    tail -n "$n" "$dir/run.log" 2>/dev/null
    ;;
  stop)
    id="${1:-}"
    valid_job "$id" || { echo "pc-shell: invalid job id" >&2; exit 2; }
    dir="$state_root/$id"
    [ -d "$dir" ] || { echo "pc-shell: no such job: $id" >&2; exit 3; }
    pid="$(cat "$dir/pid" 2>/dev/null || true)"
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
      kill -TERM -- "-$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
      echo "stopped: $id"
    else
      echo "not running: $id ($(job_state "$dir"))"
    fi
    ;;
  list)
    mkdir -p "$state_root"
    for dir in "$state_root"/*/; do
      [ -d "$dir" ] || continue
      id="$(basename "$dir")"
      printf '%s\t%s\t%s\n' "$id" "$(job_state "$dir")" "$(head -c 120 "$dir/command" 2>/dev/null | tr '\n' ' ')"
    done
    ;;
  *)
    echo "pc-shell: unknown action: $action" >&2
    exit 2
    ;;
esac
