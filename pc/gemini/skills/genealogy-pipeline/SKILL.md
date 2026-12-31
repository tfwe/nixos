---
name: genealogy-pipeline
description: Run, develop, or audit Carlo's portable genealogy research pipeline in tfwe/genealogy-pipeline with strict PII isolation, ToS gating, tiered model routing, and hard budget caps. Use whenever the user mentions genealogy-pipeline, genpipe, client family trees, genealogy intake questionnaires, GEDCOM exports, FamilySearch/Antenati/NARA/Open Archives research automation, or monitoring genealogy batch runs.
---
# Genealogy Pipeline

Thin pointer for Carlo's portable genealogy pipeline in `~/genealogy-pipeline` (`tfwe/genealogy-pipeline`).

## When to Use

- Running or monitoring autonomous genealogy research batches for a client workspace.
- Adding source adapters, prompt schemas, or model-routing rules to `tfwe/genealogy-pipeline`.
- Exporting verified GEDCOM 7.0 deliverables or syncing client archives to Google Drive via `rclone`.
- Auditing compliance with `SOURCE_POLICY.md`, PII isolation, or per-client budget caps.

## Canonical References

Defer global host topology, PR-only workflow, `agent-code-run`, `agent-review`, and secret-handling rules to `~/nixos/docs/AGENT_PROTOCOL.md`.

Defer repo-specific rules, source compliance, ADRs, and client SOP to:

- `~/genealogy-pipeline/AGENTS.md`
- `~/genealogy-pipeline/docs/SOURCE_POLICY.md`
- `~/genealogy-pipeline/docs/DECISIONS.md`
- `~/genealogy-pipeline/docs/CLIENT_SOP.md`

## Core Workflow

1. Initialize or inspect an isolated workspace outside git under `~/genealogy-workspaces/<client_slug>/` using `genpipe init-client` or `genpipe status`.
2. Verify every source against `genealogy_pipeline.policy.assert_ai_allowed(source)` before running LLM transcription or extraction.
3. Run batches autonomously via `genpipe run` (backed by SQLite WAL leases and `worker.py`) rather than manual 2-minute polling loops.
4. Route Tier 0 (deterministic code) -> Tier 1 (local `qwen4`) -> Tier 2 (`gemini-helium-*` or `gemini-4-hydrogen-*`) -> Tier 3 (`gemini-4-neon-*` or `claude-sonnet-5-5-*` on escalation only), enforcing `max_cost_usd` in `manifest.json`.
5. Keep FamilySearch human-in-the-loop via `remote-browser-takeover`; on `AUTH_EXPIRED`, pause only auth-gated jobs and alert with the Tailscale noVNC link while offline stages continue.
6. Verify AI-extracted citations before running `genpipe export-gedcom`: promote citations either via `verify.verify_citation_consensus` (`UNVERIFIED` -> `CONSENSUS_VERIFIED` when >=2 independent allowed models agree at high confidence `>= 0.85`, `illegible_ratio <= 0.10`) or explicit human review (`VERIFIED`). Conflicts and low-resolution/low-confidence records are flagged `NEEDS_REVIEW` and excluded from default exports; human `VERIFIED` records are never downgraded by AI.

## Gotchas

- Never store client PII, living-relative details, or tree exports in git, Supermemory, `tfwe/nixos`, or phone push notifications.
- Never extract secrets from `pi` (`/run/secrets/*`) or `.env`; read API keys only from the current runtime environment.
- Never feed FamilySearch FSI Content into AI models or commercially resell mirrored restricted archive scans.
- Never default pipeline calls to Neon, Carbon, or Opus.
