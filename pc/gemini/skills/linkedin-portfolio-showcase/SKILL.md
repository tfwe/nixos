---
name: linkedin-portfolio-showcase
description: Draft grounded, anti-cringe LinkedIn posts, Featured items, and profile updates from the user's live GitHub/PC repo state, Supermemory, and AI-Memory. Use whenever the user asks to write a LinkedIn post, update their LinkedIn profile (Headline, About, Featured, Experience), turn a shipped repo or milestone into a showcase post, review their portfolio queue, or automate low-friction LinkedIn maintenance.
allowed-tools: drive
---
# LinkedIn Portfolio Showcase

Turn shipped engineering milestones, live repo state, and Supermemory / AI-Memory project records into ready-to-paste LinkedIn updates with zero corporate cringe and minimal time spent on LinkedIn.

## Steps

1. **Ground every claim in primary sources before drafting:**
   - Query `supermemory_search`, inspect live repo state on `pc` via `swe_shell` (`git log`, READMEs, benchmarks), and/or read `AI-Memory/published/career-projects.md` from Google Drive to verify exact tech stacks, metrics, commit state, and career dates.
   - Never fabricate metrics, overclaim sandbox prototypes as production, or cite unverified numbers from memory.
   - Respect the user's target positioning: AI Systems / Agent Platform Engineering bridged with Security / Detection Engineering, remote-preferred and open to relocation.

2. **Enforce strict anti-cringe voice and formatting:**
   - Write like a grounded systems engineer sharing real architecture, tradeoffs, constraints, and honest eval results.
   - Never use corporate buzzwords or LinkedIn clichés ("thrilled to announce", "excited to share", "humbled", "grateful", "game-changer", "synergy", "journey", "leveraging"), engagement-bait closing questions, or hashtag spam.
   - Deliver one ready-to-paste draft per requested section rather than a menu of variations.

3. **Enforce Tier-1 / Tier-2 public-safe hygiene:**
   - Never include private/Tailscale IPs, MAC addresses, API keys, tokens, private paths, personal contact info, or family details.
   - Keep Experience entries aligned with verified `career-projects.md` rules (e.g., Bell Cyber co-op-to-full-time as one combined entry).

4. **Keep output ready to paste in under 2 minutes:**
   - Project post (~180–260 words): lead with the engineering problem or architectural thesis, 3–4 concrete mechanisms/results, public GitHub URL at the bottom, plus exact repo diagram/screenshot attachment instructions.
   - Featured item: exact URL, Title, 2-sentence Description, and thumbnail recommendation.

5. **Keep cadence milestone-driven (~1–2x/month):**
   - When the user ships or updates a showcase decision, offer to save a short note via `supermemory_save` (falling back to `AI-Memory/inbox` if unavailable).

## Gotchas

- Never use browser automation to log in or post directly to LinkedIn unless explicitly requested.
- Do not surface old school toy projects when stronger recent AI systems, security, and infrastructure repos exist.
- Never leak private repository details or unredacted personal identifiers.
