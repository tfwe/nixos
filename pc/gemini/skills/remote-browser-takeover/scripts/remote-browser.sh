#!/usr/bin/env bash
# General-purpose remote-login + CDP browser takeover wrapper for WSL2 (pc).
# Security invariants:
#   - CDP (default 9223) and VNC (default 5900) bind strictly to 127.0.0.1.
#   - websockify (default 6080) binds strictly to Tailscale IPv4 (never 0.0.0.0).
#   - User authenticates manually via noVNC; agents never handle credentials.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"

PROFILE="default"
TARGET_URL="about:blank"
CDP_PORT="9223"
NOVNC_PORT="6080"
VNC_PORT="5900"
DISPLAY_NUM="99"
RESOLUTION="1280x800"
STOP_ALL="0"
CHROMIUM_BIN="${REMOTE_BROWSER_CHROMIUM:-/snap/bin/chromium}"
PROFILE_ROOT="${REMOTE_BROWSER_PROFILE_ROOT:-$HOME/.local/share/remote-browser/profiles}"

usage() {
  cat <<'EOF'
Usage:
  remote-browser start [--profile NAME] [--url URL] [--cdp-port 9223] [--novnc-port 6080] [--vnc-port 5900] [--display 99] [--resolution 1280x800]
  remote-browser status [--profile NAME] [--cdp-port 9223] [--novnc-port 6080] [--display 99]
  remote-browser stop [--all] [--profile NAME] [--cdp-port 9223] [--novnc-port 6080] [--vnc-port 5900] [--display 99]
  remote-browser cdp <tabs|goto|text|html|screenshot|eval|click|download> [args...]
EOF
}

validate_profile() {
  if [[ ! "$PROFILE" =~ ^[A-Za-z0-9._-]+$ ]]; then
    echo "ERROR: Invalid profile name '$PROFILE' (use letters, numbers, ., _, -)" >&2
    exit 1
  fi
}

get_tailscale_ip() {
  local ip
  ip="$(tailscale ip -4 2>/dev/null | head -n1 | tr -d '[:space:]')"
  if [[ -z "$ip" ]]; then
    echo "ERROR: Tailscale IPv4 not found. Refusing to bind websockify to 0.0.0.0." >&2
    exit 1
  fi
  echo "$ip"
}

cdp_ready() {
  curl -fsS --max-time 2 "http://127.0.0.1:${CDP_PORT}/json/version" >/dev/null 2>&1
}

novnc_running() {
  pgrep -f "websockify.*:${NOVNC_PORT}" >/dev/null 2>&1
}

vnc_running() {
  pgrep -f "x11vnc.*-rfbport ${VNC_PORT}" >/dev/null 2>&1
}

xvfb_running() {
  pgrep -f "Xvfb :${DISPLAY_NUM}" >/dev/null 2>&1
}

CMD="${1:-}"
if [[ -z "$CMD" || "$CMD" == "-h" || "$CMD" == "--help" ]]; then
  usage
  exit 0
fi
shift

if [[ "$CMD" == "cdp" ]]; then
  exec node "${SCRIPT_DIR}/cdp-helper.js" "$@"
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    --profile) PROFILE="$2"; shift 2 ;;
    --url) TARGET_URL="$2"; shift 2 ;;
    --cdp-port) CDP_PORT="$2"; shift 2 ;;
    --novnc-port) NOVNC_PORT="$2"; shift 2 ;;
    --vnc-port) VNC_PORT="$2"; shift 2 ;;
    --display) DISPLAY_NUM="$2"; shift 2 ;;
    --resolution) RESOLUTION="$2"; shift 2 ;;
    --all) STOP_ALL="1"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "ERROR: Unknown option: $1" >&2; usage >&2; exit 1 ;;
  esac
done

validate_profile
PROFILE_DIR="${PROFILE_ROOT}/${PROFILE}"
LOG_DIR="/tmp/remote-browser-${PROFILE}"

cmd_start() {
  local ts_ip
  ts_ip="$(get_tailscale_ip)"

  if cdp_ready && novnc_running; then
    echo "ALREADY_RUNNING profile=${PROFILE} ts_ip=${ts_ip} novnc=http://${ts_ip}:${NOVNC_PORT}/vnc.html?autoconnect=true&resize=scale cdp=http://127.0.0.1:${CDP_PORT} profile_dir=${PROFILE_DIR}"
    exit 0
  fi

  if [[ ! -x "$CHROMIUM_BIN" ]]; then
    echo "ERROR: Chromium binary not found or not executable at $CHROMIUM_BIN" >&2
    exit 1
  fi

  mkdir -p "$PROFILE_DIR" "$LOG_DIR"
  chmod 700 "$PROFILE_DIR" "$LOG_DIR"

  # If CDP is already alive (e.g. after a novnc-only stop), re-attach x11vnc + websockify only.
  if cdp_ready && xvfb_running; then
    pkill -f "websockify.*:${NOVNC_PORT}" 2>/dev/null || true
    pkill -f "x11vnc.*-rfbport ${VNC_PORT}" 2>/dev/null || true
    sleep 1
    setsid x11vnc -display ":${DISPLAY_NUM}" -no6 -listen 127.0.0.1 -rfbport "${VNC_PORT}" -forever -shared -nopw -noxdamage </dev/null >"${LOG_DIR}/x11vnc.log" 2>&1 &
    sleep 1
    setsid websockify --web=/usr/share/novnc "${ts_ip}:${NOVNC_PORT}" "127.0.0.1:${VNC_PORT}" </dev/null >"${LOG_DIR}/novnc.log" 2>&1 &
    sleep 1
    echo "REATTACHED profile=${PROFILE} ts_ip=${ts_ip} novnc=http://${ts_ip}:${NOVNC_PORT}/vnc.html?autoconnect=true&resize=scale cdp=http://127.0.0.1:${CDP_PORT} profile_dir=${PROFILE_DIR}"
    exit 0
  fi

  # Clean any stale processes on the target display/ports.
  pkill -f "websockify.*:${NOVNC_PORT}" 2>/dev/null || true
  pkill -f "x11vnc.*-rfbport ${VNC_PORT}" 2>/dev/null || true
  pkill -f "Xvfb :${DISPLAY_NUM}" 2>/dev/null || true
  sleep 1

  export DISPLAY=":${DISPLAY_NUM}"
  local win_w win_h
  win_w="${RESOLUTION%x*}"
  win_h="${RESOLUTION#*x}"
  win_w=$((win_w - 20))
  win_h=$((win_h - 20))

  setsid Xvfb ":${DISPLAY_NUM}" -screen 0 "${RESOLUTION}x24" -ac +extension GLX +render -noreset </dev/null >"${LOG_DIR}/xvfb.log" 2>&1 &
  sleep 1

  setsid env DISPLAY=":${DISPLAY_NUM}" openbox </dev/null >"${LOG_DIR}/openbox.log" 2>&1 &
  sleep 1

  setsid env DISPLAY=":${DISPLAY_NUM}" "$CHROMIUM_BIN" \
    --remote-debugging-address=127.0.0.1 \
    --remote-debugging-port="${CDP_PORT}" \
    --user-data-dir="${PROFILE_DIR}" \
    --window-size="${win_w},${win_h}" \
    --window-position=10,10 \
    --no-first-run \
    --no-default-browser-check \
    --disable-dev-shm-usage \
    "${TARGET_URL}" </dev/null >"${LOG_DIR}/chromium.log" 2>&1 &

  setsid x11vnc -display ":${DISPLAY_NUM}" -no6 -listen 127.0.0.1 -rfbport "${VNC_PORT}" -forever -shared -nopw -noxdamage </dev/null >"${LOG_DIR}/x11vnc.log" 2>&1 &
  sleep 1

  setsid websockify --web=/usr/share/novnc "${ts_ip}:${NOVNC_PORT}" "127.0.0.1:${VNC_PORT}" </dev/null >"${LOG_DIR}/novnc.log" 2>&1 &

  local i
  for i in $(seq 1 20); do
    if cdp_ready && novnc_running; then
      echo "READY profile=${PROFILE} ts_ip=${ts_ip} novnc=http://${ts_ip}:${NOVNC_PORT}/vnc.html?autoconnect=true&resize=scale cdp=http://127.0.0.1:${CDP_PORT} profile_dir=${PROFILE_DIR}"
      exit 0
    fi
    sleep 0.5
  done

  echo "ERROR: Timed out waiting for CDP (127.0.0.1:${CDP_PORT}) or noVNC (${ts_ip}:${NOVNC_PORT}). Check logs in ${LOG_DIR}" >&2
  exit 1
}

cmd_status() {
  local ts_ip cdp_state novnc_state vnc_state xvfb_state tabs_count
  ts_ip="$(tailscale ip -4 2>/dev/null | head -n1 | tr -d '[:space:]' || true)"
  cdp_state="down"
  novnc_state="down"
  vnc_state="down"
  xvfb_state="down"
  tabs_count="0"

  if cdp_ready; then
    cdp_state="up"
    tabs_count="$(curl -fsS --max-time 2 "http://127.0.0.1:${CDP_PORT}/json/list" 2>/dev/null | node -e "let s='';process.stdin.on('data',d=>s+=d);process.stdin.on('end',()=>{try{const a=JSON.parse(s);console.log(a.filter(x=>x.type==='page').length)}catch{console.log(0)}})" 2>/dev/null || echo 0)"
  fi
  novnc_running && novnc_state="up"
  vnc_running && vnc_state="up"
  xvfb_running && xvfb_state="up"

  echo "STATUS cdp=${cdp_state}(127.0.0.1:${CDP_PORT}) tabs=${tabs_count} novnc=${novnc_state}(${ts_ip:-none}:${NOVNC_PORT}) x11vnc=${vnc_state}(127.0.0.1:${VNC_PORT}) xvfb=${xvfb_state}(:${DISPLAY_NUM})"
}

cmd_stop() {
  pkill -f "websockify.*:${NOVNC_PORT}" 2>/dev/null || true
  pkill -f "x11vnc.*-rfbport ${VNC_PORT}" 2>/dev/null || true

  if [[ "$STOP_ALL" == "1" ]]; then
    pkill -f "remote-debugging-port=${CDP_PORT}" 2>/dev/null || true
    pkill -f "user-data-dir=${PROFILE_DIR}" 2>/dev/null || true
    pkill -f "openbox" 2>/dev/null || true
    pkill -f "Xvfb :${DISPLAY_NUM}" 2>/dev/null || true
    echo "STOPPED all profile=${PROFILE} cdp_port=${CDP_PORT} display=:${DISPLAY_NUM}"
  else
    echo "STOPPED novnc-only (Chromium CDP remains active on 127.0.0.1:${CDP_PORT})"
  fi
}

case "$CMD" in
  start) cmd_start ;;
  status) cmd_status ;;
  stop) cmd_stop ;;
  *) echo "ERROR: Unknown subcommand '$CMD'" >&2; usage >&2; exit 1 ;;
esac
