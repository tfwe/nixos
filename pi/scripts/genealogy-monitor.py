#!/usr/bin/env python3
"""Zero-PII Tailscale status dashboard for genealogy-pipeline + agy-run on Pi."""
from __future__ import annotations

import html
import json
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any

ALLOWED_STATUS_KEYS = frozenset(
    {
        "client_id_hash",
        "stage",
        "counts",
        "auth_status",
        "cost_usd",
        "active_job_id",
        "updated_at_utc",
    }
)

HTML_TEMPLATE = (
    "<!doctype html><html><head><meta charset=utf-8>"
    "<meta name=viewport content=width=device-width,initial-scale=1>"
    "<meta http-equiv=refresh content=10>"
    "<title>Genealogy Monitor (Zero-PII)</title>"
    "<style>body{font-family:system-ui,sans-serif;margin:16px;background:#0f172a;color:#e2e8f0}"
    ".card{background:#1e293b;border-radius:12px;padding:14px;margin-bottom:12px}"
    "pre{white-space:pre-wrap;font-size:12px;background:#0f172a;padding:10px;border-radius:8px}"
    "</style></head><body><h1>Genealogy Pipeline Monitor (Zero-PII)</h1>__BODY__</body></html>"
)


def tail_jsonl(path: Path, limit: int = 10, *, max_bytes: int = 65536) -> list[dict[str, Any]]:
    if not path.exists() or limit <= 0:
        return []
    try:
        size = path.stat().st_size
        read_size = min(size, max_bytes)
        with path.open("rb") as f:
            if size > read_size:
                f.seek(size - read_size)
            chunk = f.read(read_size).decode("utf-8", errors="replace")
    except OSError:
        return []
    lines = chunk.splitlines()
    if size > read_size and lines:
        lines = lines[1:]
    out: list[dict[str, Any]] = []
    for ln in lines[-limit:]:
        try:
            item = json.loads(ln)
            if isinstance(item, dict):
                out.append(item)
        except json.JSONDecodeError:
            continue
    return out


def _pick(rows: list[dict[str, Any]], keys: tuple[str, ...], host_tag: str) -> list[dict[str, Any]]:
    out = []
    for r in rows:
        item = {k: r.get(k) for k in keys if k in r}
        item["host"] = host_tag
        out.append(item)
    return out


def collect_snapshot(state_root: Path, local_hermes_state: Path) -> dict[str, Any]:
    clients: list[dict[str, Any]] = []
    ws_root = state_root / "workspaces"
    if ws_root.exists():
        for status_file in sorted(ws_root.glob("*/logs/progress.json")):
            try:
                raw = json.loads(status_file.read_text(encoding="utf-8"))
                if isinstance(raw, dict):
                    clients.append({k: v for k, v in raw.items() if k in ALLOWED_STATUS_KEYS})
            except Exception:
                continue

    live_keys = ("event", "run_id", "model", "mode", "status", "timestamp", "wall_seconds")
    usage_keys = ("timestamp", "model", "mode", "status", "wall_seconds")

    agy_live = (
        _pick(tail_jsonl(state_root / "state" / "agy-live.jsonl", limit=8), live_keys, "pc")
        + _pick(tail_jsonl(local_hermes_state / "agy-live.jsonl", limit=8), live_keys, "pi")
    )
    agy_live.sort(key=lambda r: str(r.get("timestamp", "")))
    agy_live = agy_live[-10:]

    agy_recent = (
        _pick(tail_jsonl(state_root / "state" / "agy-usage.jsonl", limit=5), usage_keys, "pc")
        + _pick(tail_jsonl(local_hermes_state / "agy-usage.jsonl", limit=5), usage_keys, "pi")
    )
    agy_recent.sort(key=lambda r: str(r.get("timestamp", "")))
    agy_recent = agy_recent[-8:]

    return {"clients": clients, "agy_live": agy_live, "agy_recent": agy_recent}


def render_html(snapshot: dict[str, Any]) -> str:
    blocks = []
    for c in snapshot["clients"]:
        cid = html.escape(str(c.get("client_id_hash", "?")))
        body = html.escape(json.dumps(c, indent=2))
        blocks.append(f"<div class=card><h2>Client #{cid}</h2><pre>{body}</pre></div>")
    if not blocks:
        blocks.append("<div class=card><h2>Workspaces</h2><p>No active progress.json snapshots yet.</p></div>")
    blocks.append(f"<div class=card><h2>Live agy-run</h2><pre>{html.escape(json.dumps(snapshot['agy_live'], indent=2))}</pre></div>")
    blocks.append(f"<div class=card><h2>Recent agy-run</h2><pre>{html.escape(json.dumps(snapshot['agy_recent'], indent=2))}</pre></div>")
    return HTML_TEMPLATE.replace("__BODY__", "\n".join(blocks))


def main() -> None:
    host = os.environ.get("GENEALOGY_MONITOR_HOST", "127.0.0.1").strip() or "127.0.0.1"
    port = int(os.environ.get("GENEALOGY_MONITOR_PORT", "8787"))
    state_root = Path(os.environ.get("GENEALOGY_MONITOR_STATE_DIR", "/var/lib/genealogy-monitor"))
    local_hermes = Path(os.environ.get("HERMES_STATE_DIR", str(Path.home() / ".hermes" / "state")))

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self) -> None:
            route = self.path.split("?", 1)[0]
            if route == "/health":
                code, body, ctype = 200, b'{"ok": true}', "application/json"
            elif route == "/api/status":
                snap = collect_snapshot(state_root, local_hermes)
                code, body, ctype = 200, json.dumps(snap, indent=2).encode("utf-8"), "application/json"
            elif route in ("/", "/index.html"):
                snap = collect_snapshot(state_root, local_hermes)
                code, body, ctype = 200, render_html(snap).encode("utf-8"), "text/html; charset=utf-8"
            else:
                code, body, ctype = 404, b"Not Found", "text/plain; charset=utf-8"
            self.send_response(code)
            self.send_header("Content-Type", ctype)
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, format: str, *args: Any) -> None:
            return

    srv = ThreadingHTTPServer((host, port), Handler)
    print(f"Serving zero-PII genealogy monitor on port {port}", flush=True)
    try:
        srv.serve_forever()
    finally:
        srv.server_close()


if __name__ == "__main__":
    main()
