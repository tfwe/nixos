---
name: subagent-research-planning
description: Fan out 2-4 parallel subagents to research, architect, and critically review wide-surface-area project plans, specs, or architecture decisions before synthesizing a single recommendation. Use whenever the user asks to spec out a feature, compare architectural options, plan changes across many files or services, audit a repo or system design, or make a multi-part technical decision across any of their projects.
---
# Subagent Research and Planning

Use parallel subagents by default to gather grounded codebase evidence, design competing approaches, and run an independent critique before synthesizing a single decisive recommendation for wide-surface-area planning tasks.

## Steps

1. **Ground in live state before spawning subagents:**
   - Read `~/nixos/docs/AGENT_PROTOCOL.md` (and target repo `AGENTS.md` / `docs/DECISIONS.md`), run `agent-bus latest`, inspect live git/GitHub state via `swe_shell` on `pc`, and query `supermemory_search`.
   - Use Google Drive repo snapshots (`*-snapshot.md` / `AI-Memory/published`) strictly as read-only fallback when `pc` is offline or a subagent needs a whole-repo view (subagents do not inherit parent conversation history or `swe_shell` access—pass exact verified findings, file paths, Drive IDs, and today's date explicitly in each brief).

2. **Decompose into 2–4 orthogonal parallel tracks:**
   - **Option / Subsystem Researchers (1–2 subagents):** Concrete deliverables (files touched, contracts, security/custody impact, test ratchets, blind spots).
   - **Independent Critic / Anti-Overengineering Reviewer (1 subagent):** Grounded in `docs/DECISIONS.md` / repo architecture to stress-test solo-operator ROI, maintenance burden, and failure modes.
   - Launch all subagents concurrently via `invoke_subagent`.

3. **Wait cleanly and read every report:**
   - On completion wakeups, check `conversations:list(only_return_subagents: true)` and wait until all dispatched subagents finish; read every transcript via `conversations:read(only_user_visible_turns: true)`.

4. **Synthesize one decisive recommendation:**
   - Reconcile contradictions explicitly, include a compact comparison table, lead with an opinionated recommendation and concrete sequencing (now / defer with triggers / skip), and close with one focused next-step offer.

## Gotchas

- Never omit verified repo paths, findings, or Drive IDs from subagent prompts.
- Keep subagent scopes non-overlapping and never expose internal subagent conversation IDs or raw workspace paths.
