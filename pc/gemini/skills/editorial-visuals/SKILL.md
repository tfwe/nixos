---
name: editorial-visuals
description: Design and generate clean, thesis-first editorial charts, infographics, and technical diagrams using deterministic HTML/SVG rendered to 2x PNG (or Nano Banana strictly for text-free spot illustrations). Use whenever the user asks to create charts, benchmark visuals, infographics, architecture diagrams, comparison graphics, or visual summaries for reports, posts, or presentations, and wants to avoid dark-mode neon or SaaS dashboard slop.
---
# Editorial Visuals

Produce publication-grade, thesis-first charts, infographics, and technical diagrams modeled on print journalism and Tufte principles. Route data-bearing graphics to deterministic HTML/SVG rendered to high-DPI PNG, and reserve AI image generation strictly for text-free editorial metaphors.

## When to Use

- The user asks for charts, benchmark visuals, infographics, architecture diagrams, or visual summaries for a report, post, or deck.
- The user wants clean, print-style editorial visuals rather than dark-mode neon, glowing gradients, or SaaS KPI card grids.
- Exact numbers, proportional geometry, code literals, or crisp alignment matter to credibility.

## Steps

1. Route to the right renderer before designing:

   - **Deterministic HTML/SVG to 2x PNG (default):** Use for any visual containing numbers, percentages, timings, token counts, model or file names, proportional scales, tables, or multi-step architecture flows. Render self-contained HTML + inline SVG in the sandbox via WeasyPrint to PDF and `pypdfium2` at 2x DPI (`scale = 2 * 96 / 72`) with an explicit `@page { size: Wpx Hpx; margin: 0; }` rule so rendering finishes in seconds and avoids headless Chromium container hangs.
   - **Nano Banana (`image_gen:generate_image`):** Use strictly for text-free (or 1 to 3 word title-only) editorial spot illustrations, conceptual metaphors, or cover art. Never ask an image model to plot quantitative data or labeled technical diagrams. For hybrids, composite a text-free generated illustration inside a deterministic HTML/SVG typography frame.

2. Pass the thesis and subtraction gates before drawing:

   - State one clear claim in the headline (a finding, never a topic label) and put metric, unit, scope, and timeframe in the subtitle.
   - If 1 to 2 numbers tell the whole story, write a sentence instead of a chart. If exact values across up to 20 rows matter more than shape, use a clean table.
   - Pick the simplest geometry that makes the thesis obvious in 5 seconds (paired slope chart, sorted horizontal bars, small-multiple swimlanes, or annotated timeline).
   - Pass the Isomorphism Test: match spatial layout to system behavior instead of dropping concepts into uniform card grids. Cap diagrams at 9 nodes, 12 edges, 2 callouts, and under 30 percent boxed text. Use real endpoints, flags, or snippets instead of generic placeholder labels.

3. Apply the locked editorial design system:

   - **Warm paper and single active accent:** Background `#FAF8F5`, subtle recessed band `#F2EFE9` (no card borders), primary ink `#1C1B18`, secondary ink `#5C5852`, muted baseline series `#8E887E`, 1px structural hairlines `#D8D3C8`, and one active functional accent `#1B5E4B` (Deep Forest Ink) applied exclusively to the single focal winner or takeaway.
   - **Typography:** Editorial serif (`Libre Baskerville` or `EB Garamond`) for the conclusion-first headline, clean humanist sans (`Inter`) for subtitles and annotations, and tabular monospace (`DejaVu Sans Mono` with `font-variant-numeric: tabular-nums`) strictly for figures, ratios, and code literals.
   - **Direct labeling and honest scales:** Delete legends and label every series or endpoint directly. Magnitude bars always start at zero. Use orthogonal connectors (`r=6` to `8px`) snapped to a 4px grid with opaque paper masks behind arrow labels. Verify WCAG AA contrast (`4.5:1` text, `3:1` marks).

4. Enforce the hard anti-slop kill list:

   - Never use dark-mode neon, glowing gradients, drop shadows, rounded SaaS cards-in-cards, boxed legends, rainbow multi-accent palettes, 3D effects, pie charts, or dual y-axes.
   - Avoid mechanical editorial AI clichés too: do not stamp tracked-out ALL-CAPS mono eyebrows above every heading, `01 / 02 / 03` numbering on non-sequential items, middle-dot metadata chains, or terracotta-by-default palettes.

5. Run one mandatory render-and-inspect QA pass:

   - Open every rendered 2x PNG via `view_file` before showing it to the user.
   - Run a subtractive polish pass to fix any label collisions, orphan widow words on headlines, clipped text, or cramped margins without adding decorative clutter.

## Gotchas

- Never trust an image generation model with multi-digit figures, decimals, or proportional bar lengths; a single drifted digit destroys technical credibility.
- Never omit the active accent color on the focal point; pure grayscale minimalism reads flat and hides the thesis.
- Do not bloat this workflow with multi-theme pickers, dark-mode variants, JS charting libraries, or multi-file rubric checklists. One locked editorial palette and one visual inspection pass beat a 500-line design manual.
