# `DESIGN.md` Structure

Durable visual contract enabling consistent UI generation without re-deriving the design system. Keep it visual, reusable, stable, and independent of review-process context.

## Format Contract

- YAML front matter: normative machine-readable tokens (`colors` sRGB hex, `typography` [`fontFamily`, `fontSize`, `fontWeight`, `lineHeight`, `letterSpacing`], `rounded`, `spacing`, `components`). Use `{colors.primary}` refs; broken refs are errors.
- Markdown body: human-readable intent and application rationale.
- Tokens are the source of exact values; repair mismatches rather than overriding broken tokens with prose.

## Allowed vs Forbidden Content

- Allowed: visual theme/atmosphere, semantic colors & roles, typography hierarchy, elevation/radius/surface patterns, reusable component appearance, layout/spacing/motion/responsive principles, UI-presentation accessibility rules.
- Forbidden: review flow, escalation rules, shared-vs-local ownership decisions, temporary exceptions, feature-specific logic, TODOs/backlog/"decide later" placeholders, single-screen implementation inventories. Ownership/routing statements belong in `DESIGN_REVIEW.md`.

## Canonical Section Order

Omit unsupported sections (no empty placeholders); keep existing ones in order and never duplicate headings (preserve useful unknown headings):

1. `## Overview` / `## Brand & Style` / `## Visual Theme & Atmosphere`
2. `## Colors`
3. `## Typography`
4. `## Layout` / `## Layout & Spacing`
5. `## Elevation & Depth` / `## Elevation`
6. `## Shapes`
7. `## Components`
8. `## Do's and Don'ts`

## Component Tokens

Reusable appearance decisions only (`backgroundColor`, `textColor`, `typography`, `rounded`, `padding`, `size`, `height`, `width`). Model states (`hover`, `active`, `pressed`) as separate related component entries; explain or simplify unknown properties that trigger lint warnings.

## Official Lint Checks

Run `npx @google/design.md lint DESIGN.md` when available. Rule families:

- `broken-ref` (unresolved token ref), `missing-primary` (colors without `primary`), `contrast-ratio` (below WCAG AA), `orphaned-tokens` (unused colors), `token-summary` (counts), `missing-sections` (absent optional groups), `missing-typography` (colors without typography), `section-order` (non-canonical order).

Use findings to improve `DESIGN.md`; put process/routing/exception decisions in `DESIGN_REVIEW.md`.

## Extraction & Writing Rules

- From code: infer reusable tokens/roles; prefer semantic names over one-off literals.
- From screenshots: capture durable hierarchy, rhythm, contrast, and component families; don't guess hidden states.
- From live URL: treat rendered UI as evidence; separate system patterns from page content and accidental drift.
- From rough intent: write only justified rules; keep narrow without inventing deep component specs.
- Writing: prefer rules surviving multiple features, semantic roles ("Primary", "Surface 300", "Caption"), explain usage not just values, exclude temporary/local rules.
