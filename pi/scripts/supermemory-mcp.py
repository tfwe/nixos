#!/usr/bin/env python3
"""Zero-dependency stdio MCP server for self-hosted local Supermemory."""

from __future__ import annotations

import json
import os
import sys
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

ENV_FILE = Path.home() / ".config" / "supermemory" / "client.env"


def _load_env_file(path: Path) -> None:
    if not path.is_file():
        return
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        k, v = line.split("=", 1)
        os.environ.setdefault(k.strip(), v.strip().strip('"').strip("'"))


_load_env_file(ENV_FILE)

BASE_URL = os.environ.get("SUPERMEMORY_BASE_URL", "http://127.0.0.1:6767").rstrip("/")
API_KEY = os.environ.get("SUPERMEMORY_API_KEY", "")
CONTAINER_TAG = os.environ.get("SUPERMEMORY_CONTAINER_TAG", "drive-ai-memory")

TOOLS = [
    {
        "name": "supermemory_search",
        "description": (
            "Semantic search over local Supermemory (container drive-ai-memory). "
            "Uses /v4/search with /v3/search chunk fallback."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "query": {"type": "string", "description": "Search query"},
                "limit": {"type": "integer", "default": 5, "minimum": 1, "maximum": 20},
            },
            "required": ["query"],
        },
    },
    {
        "name": "supermemory_list",
        "description": "List recent memories from local Supermemory sorted newest-first.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "limit": {"type": "integer", "default": 10, "minimum": 1, "maximum": 20},
                "include_content": {"type": "boolean", "default": False},
            },
        },
    },
    {
        "name": "supermemory_save",
        "description": "Save a durable fact or note into local Supermemory (container drive-ai-memory).",
        "inputSchema": {
            "type": "object",
            "properties": {
                "content": {"type": "string", "description": "Concise factual statement or note"},
                "custom_id": {
                    "type": "string",
                    "description": "Optional stable deduplication ID (e.g. topic:slug)",
                },
            },
            "required": ["content"],
        },
    },
]


def _post(path: str, payload: dict[str, Any], timeout: float = 15.0) -> dict[str, Any]:
    headers = {"Content-Type": "application/json"}
    if API_KEY:
        headers["Authorization"] = f"Bearer {API_KEY}"
    req = urllib.request.Request(
        f"{BASE_URL}{path}",
        data=json.dumps(payload).encode("utf-8"),
        headers=headers,
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def _extract_snippet(item: dict[str, Any]) -> str:
    for key in ("memory", "chunk", "content", "text", "summary"):
        val = item.get(key)
        if isinstance(val, str) and val.strip():
            return " ".join(val.split())
    chunks = item.get("chunks")
    if isinstance(chunks, list) and chunks and isinstance(chunks[0], dict):
        for key in ("content", "text"):
            val = chunks[0].get(key)
            if isinstance(val, str) and val.strip():
                return " ".join(val.split())
    return ""


def _call_tool(name: str, args: dict[str, Any]) -> str:
    if name == "supermemory_search":
        query = str(args.get("query", "")).strip()
        if not query:
            raise ValueError("query is required")
        limit = max(1, min(int(args.get("limit", 5)), 20))
        data = _post("/v4/search", {"q": query, "containerTag": CONTAINER_TAG, "limit": limit})
        items = data.get("results") or data.get("memories") or []
        source = "/v4/search"
        if not items:
            chunk_data = _post(
                "/v3/search",
                {"q": query, "containerTags": [CONTAINER_TAG], "limit": limit},
            )
            items = chunk_data.get("results") or []
            source = "/v3/search"
        if not items:
            return f"No matches in '{CONTAINER_TAG}'."
        lines = [f"Found {len(items)} match(es) via {source}:"]
        for i, item in enumerate(items, 1):
            title = (
                item.get("title")
                or item.get("customId")
                or item.get("documentId")
                or item.get("id")
                or "(untitled)"
            )
            snippet = _extract_snippet(item)[:400]
            lines.append(f"{i}. [{title}] {snippet}")
        return "\n".join(lines)

    if name == "supermemory_list":
        limit = max(1, min(int(args.get("limit", 10)), 20))
        include_content = bool(args.get("include_content", False))
        data = _post(
            "/v3/documents/list",
            {
                "containerTags": [CONTAINER_TAG],
                "limit": limit,
                "page": 1,
                "includeContent": include_content,
            },
        )
        items = data.get("results") or data.get("memories") or []
        if not items:
            return f"No entries in '{CONTAINER_TAG}'."
        lines = [f"Latest {len(items)} entry(ies) in '{CONTAINER_TAG}':"]
        for i, item in enumerate(items, 1):
            title = item.get("title") or item.get("customId") or item.get("id") or "(untitled)"
            created = item.get("createdAt") or ""
            snippet = _extract_snippet(item)[:240] if include_content else ""
            suffix = f" -- {snippet}" if snippet else ""
            lines.append(f"{i}. [{title}] ({created}){suffix}")
        return "\n".join(lines)

    if name == "supermemory_save":
        content = str(args.get("content", "")).strip()
        if not content:
            raise ValueError("content is required")
        payload: dict[str, Any] = {"content": content, "containerTag": CONTAINER_TAG}
        custom_id = str(args.get("custom_id", "")).strip()
        if custom_id:
            payload["customId"] = custom_id
        data = _post("/v3/documents", payload)
        return (
            f"Saved to '{CONTAINER_TAG}' "
            f"(id={data.get('id') or 'none'}, status={data.get('status', 'ok')})."
        )

    raise ValueError(f"Unknown tool: {name}")


def _send(msg: dict[str, Any]) -> None:
    sys.stdout.write(json.dumps(msg) + "\n")
    sys.stdout.flush()


def main() -> None:
    for raw in sys.stdin:
        line = raw.strip()
        if not line:
            continue
        try:
            req = json.loads(line)
        except json.JSONDecodeError:
            continue

        req_id = req.get("id")
        method = req.get("method", "")
        params = req.get("params") or {}

        if method == "notifications/initialized":
            continue

        if method == "initialize":
            _send(
                {
                    "jsonrpc": "2.0",
                    "id": req_id,
                    "result": {
                        "protocolVersion": params.get("protocolVersion", "2024-11-05"),
                        "capabilities": {"tools": {}},
                        "serverInfo": {"name": "local-supermemory", "version": "1.0.0"},
                    },
                }
            )
        elif method == "tools/list":
            _send({"jsonrpc": "2.0", "id": req_id, "result": {"tools": TOOLS}})
        elif method == "tools/call":
            try:
                text = _call_tool(params.get("name", ""), params.get("arguments") or {})
                _send(
                    {
                        "jsonrpc": "2.0",
                        "id": req_id,
                        "result": {"content": [{"type": "text", "text": text}]},
                    }
                )
            except (urllib.error.URLError, OSError, ValueError) as exc:
                _send(
                    {
                        "jsonrpc": "2.0",
                        "id": req_id,
                        "result": {
                            "content": [{"type": "text", "text": f"Supermemory error: {exc}"}],
                            "isError": True,
                        },
                    }
                )
        elif req_id is not None:
            _send(
                {
                    "jsonrpc": "2.0",
                    "id": req_id,
                    "error": {"code": -32601, "message": f"Method not found: {method}"},
                }
            )


if __name__ == "__main__":
    main()
