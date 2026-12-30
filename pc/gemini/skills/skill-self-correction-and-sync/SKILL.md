---
name: skill-self-correction-and-sync
description: Route recurring user corrections to the right single source of truth (~/nixos/docs/AGENT_PROTOCOL.md for cross-agent/repo rules, Gemini skills only for Gemini-specific procedures, Supermemory for durable facts) and keep Supermemory in sync. Use whenever the user corrects a recurring mistake, asks to remember a workflow rule across sessions, or creates or updates a skill.
---
# Skill Self-Correction and Sync

Route recurring corrections to the right single source of truth so cross-platform rules never drift into Gemini-only skills, and keep Supermemory synchronized.

## When to Use

- The user corrects a recurring mistake or preference that should apply in future sessions.
- The user asks to create, refine, or self-correct a reusable skill.
- A skill has just been created or updated and needs to be recorded in Supermemory.

## Steps

1. **Classify the correction using the 4-way routing rule (strictly avoid duplicating cross-agent rules locally):**
   - **Shared Repo / Cross-Agent Protocol (`~/nixos/docs/AGENT_PROTOCOL.md`, repo `AGENTS.md`, `docs/DECISIONS.md`):** Any rule about repos, branches, PRs, code review (`agent-review`), coding tiers (`agent-code-run`), deploys, host topology, or cross-agent handoffs (**Gemini, Antigravity, Hermes, Grok**). Always update the canonical repo file via PR rather than localizing it to Gemini.
   - **Gemini Skills (only Gemini-specific procedures):** Reusable multi-step procedures unique to Gemini's tool surface (`swe_shell` mechanics, `/compact`, editorial visuals, LinkedIn drafting, subagent orchestration, Drive `AI-Memory` fallback). Keep repo-touching skills as thin pointers to `~/nixos/docs/AGENT_PROTOCOL.md`.
   - **Gemini Saved Info / Memories:** Global personal tone, communication preferences, and hard personal guardrails (short, atomic 1–3 sentence entries).
   - **Supermemory (`supermemory_save`):** Cross-session durable facts, decisions, and environment baselines searchable by all agents.

2. **Apply the change cleanly** (PR to `tfwe/nixos` for shared protocol rules; `skills:update_skill` for Gemini-specific skills).

3. **Sync durable skill changes to Supermemory** (pairing with `ai-memory-inbox`):
   - Call `supermemory_save` with a concise, dated summary and stable `customId` (and `agent-bus post` if other agents need to know immediately).
   - Fall back to a dated Google Doc in `AI-Memory/inbox` only if `supermemory_save` is unavailable.

## Gotchas

- Never put cross-agent repo/PR/deploy rules exclusively in a Gemini skill—update `~/nixos/docs/AGENT_PROTOCOL.md` instead.
- Never mirror plaintext secrets, tokens, API keys, or private credentials into skills, Supermemory, or Drive docs.
- Ask before overwriting or dramatically changing an existing skill if the correction is ambiguous or one-off.
