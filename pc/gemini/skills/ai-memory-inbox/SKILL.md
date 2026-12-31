---
name: ai-memory-inbox
description: Save durable notes, decisions, and facts to local Supermemory via supermemory_save (primary) or Google Drive AI-Memory/inbox (fallback/bulk docs), and recall synced memory via supermemory_search or AI-Memory/published. Use whenever the user asks to save something to their AI memory, search or check their memory, drop a note in their AI memory inbox, or asks how the Supermemory or AI-Memory Drive pipeline works.
---
# AI Memory Inbox

Save and recall durable notes, decisions, and summaries in local Supermemory—using `supermemory_search` / `supermemory_list` / `supermemory_save` as the primary path, and Google Drive `AI-Memory/inbox` & `AI-Memory/published` strictly as the fallback or bulk-document path. (For live Pi service implementation details, inspect `~/nixos/pi/modules/` and `~/nixos/docs/AGENT_PROTOCOL.md`.)

## Steps

1. **Primary path — live Supermemory MCP tools:**
   - **Recall:** Call `supermemory_search` (or `supermemory_list`) for durable facts, past decisions, and cross-agent context.
   - **Save:** Call `supermemory_save` with a concise, durable fact and a stable `customId` when upserting an existing topic. Never save secrets, credentials, or ephemeral chatter.

2. **Fallback / bulk-document path — Google Drive `AI-Memory`:**
   - Use only when `supermemory_*` is unavailable, when the user explicitly requests a Google Doc/Drive note, or when ingesting multi-page documents/files.
   - **Add via Drive:** Create a Google Doc inside `AI-Memory/inbox` with a dated title (`YYYY-MM-DD - Topic Summary`). Supported inbox formats also include Google Sheets, Slides, PDFs, `.md`, `.txt`, `.csv`, `.json`, `.xml`, `.yaml`.
   - **Browse published export:** Read `AI-Memory/published/` (`00-INDEX.md`, `01-PROFILE.md`, and domain `.md` files).

## Gotchas

- Never put plaintext passwords, API keys, tokens, or SOPS secrets into `supermemory_save` or `AI-Memory/inbox`.
- Never put folders or Drive shortcuts inside `AI-Memory/inbox`.
- Never manually edit files inside `AI-Memory/published/` (overwritten automatically from Supermemory).
