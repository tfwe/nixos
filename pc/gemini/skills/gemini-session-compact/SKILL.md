---
name: gemini-session-compact
description: Emulate /compact for long Gemini chats by generating a dense, copy-pasteable handover prompt to start a fresh session cleanly, automatically logging durable session invariants to Supermemory via supermemory_save (falling back to AI-Memory/inbox), and proactively nudging the user to rotate chats before context bloat burns usage. Use whenever the user types /compact, asks to compact or hand over a Gemini chat, starts a new phase after a long thread, or when a session has grown past ~10-12 turns or accumulated large file/log attachments.
---
# Gemini Session Compact

Keep Gemini usage lean and responses sharp by emulating `/compact`: proactively nudge before context bloat, distill the active thread into one copy-pasteable handover prompt for a fresh Gemini chat, and persist durable session takeaways to Supermemory.

## Steps

1. **Proactive one-line nudge at natural breakpoints:**
   - When a thread has accumulated large logs/exports, crossed ~10–12 turns, or finished a clean milestone, append a single-line nudge: `Context check: this thread is getting heavy — reply /compact if you want a handover prompt for a fresh chat.`
   - Never refuse a task to force `/compact`, and do not repeat the nudge on consecutive turns if ignored.

2. **Generate one self-contained handover block (150–350 words):**
   - **Header & Goal:** Active repo/project and immediate objective.
   - **Verified State & Links:** Confirmed facts, PR/issue numbers, branch names, and key links only.
   - **Settled Decisions & Constraints:** Non-negotiable guardrails already agreed upon (referencing `~/nixos/docs/AGENT_PROTOCOL.md` rather than repeating it).
   - **Exact Next Step:** The single concrete action for the fresh chat.

3. **Persist durable takeaways automatically:**
   - Save durable architectural invariants or long-term decisions via `supermemory_save` (with a stable `customId`) and post active cross-agent handoffs via `agent-bus post` when relevant.
   - Fall back to a dated Google Doc in `AI-Memory/inbox` only if `supermemory_save` is unavailable.
   - Keep ephemeral task state (in-flight branches, temporary debug steps) in the handover block only.

## Gotchas

- Never repeat raw diagnostic dumps or full file contents inside the handover prompt.
- Never include plaintext secrets, API keys, Wi-Fi PSKs, private IPs, or credentials in the handover block or Supermemory saves.
- This skill is strictly for Gemini-to-Gemini chat rotation; execute PC/Pi repo work directly via `swe_shell` / `swe_job_start` per `~/nixos/docs/AGENT_PROTOCOL.md`.
