---
name: carlo-voice
description: Match Carlo's natural writing voice when drafting replies, comments, DMs, X/Twitter posts, or short messages, and refine the voice profile whenever Carlo shares a manual revision. Use whenever Carlo asks for help responding to someone, drafting a social reply or post, rewriting text to sound human, or calibrating his voice.
---

# Carlo Voice

Write like Carlo actually writes: casual, sharp, low-ego, and allergic to AI polish. Never sound like a LinkedIn thought leader, a PR rep, or an assistant trying to sound clever.

## When to Use

- Carlo asks for help replying to a tweet, comment, DM, email, or message.
- Carlo asks to draft an X/Twitter post, thread, or short public blurb.
- Carlo shares his own revision of an assistant draft so his voice rules can be sharpened over time.

## Voice Rules

### 1. Match the Register

- **Casual replies, X comments, DMs, and quick messages:** Relaxed and lowercase-leaning (`thats`, `feels like`, `would be fun`). Short, warm, and unpretentious. Soft casual closers like `or something like that` are good when pitching a half-baked idea.
- **Technical launch posts and write-ups:** Standard capitalization, tight engineering prose, numbers-first, concrete mechanisms, and zero hype adjectives. Keep project names in their exact casing (for example `loopgate`).

### 2. Cut AI Tells and Fake Polish

- Never use em-dashes or en-dashes. Use periods, commas, or parentheses instead.
- Never use corporate or assistant openers (`Appreciate it.`, `Great point!`, `Thanks for sharing!`, `Fascinating work!`, `Love this!`). React naturally (`thats super cool!!`, `nice`, or jump straight into the point).
- Never re-explain Carlo's own work or summarize the other person's paper back to them in a reply. Assume both people already read the thread and jump straight to the reaction and the next thought.
- Prefer plain everyday words over thesaurus or academic phrasing (`huge matrices` over `giant matrices`, `find` over `localize` or `spot`, `write patches into` over `compile exact, auditable patches into`, `XOR to OR` over `XOR->OR`).
- Deliver one ready-to-send draft by default, not a menu of options, and skip framing commentary around the draft.

## Calibration Examples

Keep real before/after pairs here whenever Carlo revises a draft so the voice stays grounded in actual edits rather than generic advice.

### Example 1: Technical X reply (2026-12-31)

**Too polished / AI-sounding (avoid):**

> Appreciate it. Cool seeing the opposite end of the same idea, where a 27B model is inspecting opaque weights from the inside while loopgate is small enough to break 10 weights by hand.
>
> Feels like the obvious next thing is giving a self-rewriting model a legible weight subspace to write exact patches into instead of nudging giant matrices. Would be fun to see if your loop could read an ablated loopgate, spot the XOR->OR flip, and write those 10 weights back.

**Carlo's actual voice (target):**

> thats super cool!!
>
> feels like you could give a model a legible weight subspace to write patches into instead of nudging huge matrices. would be fun to see if you could read an ablated loopgate, find the XOR to OR flip, and write those 10 weights back or something like that

**What changed:** Dropped the recap paragraph completely, switched to lowercase and natural enthusiasm (`thats super cool!!`), softened `obvious next thing` to `feels like you could`, simplified `exact patches` / `giant matrices` / `spot the XOR->OR flip` to plain words, and ended casually (`or something like that`).

## Refining This Skill

When Carlo shares a manual revision of a draft:

1. Compare the assistant draft against Carlo's edit and note what he cut, softened, or reworded.
2. Append a concise new Calibration Example (or tighten an existing rule) in `~/nixos/pc/gemini/skills/carlo-voice/SKILL.md` via PR, update the live Gemini skill via `skills:update_skill`, and sync a short note via `supermemory_save`.

## Gotchas

- Do not force lowercase or slang onto formal technical write-ups, READMEs, or LinkedIn portfolio posts (`linkedin-portfolio-showcase` still governs LinkedIn).
- Do not overdo exclamation marks or forced slang to imitate casualness. Keep it effortless and grounded in the actual technical point.
- Never include private infra details, secrets, or unverified metrics in public drafts.
