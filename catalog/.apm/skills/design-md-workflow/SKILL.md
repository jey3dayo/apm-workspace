---
name: design-md-workflow
description: >-
  Create, update or review a paired DESIGN.md (durable visual rules) and DESIGN_REVIEW.md
  (routing, exceptions, escalation) from code, screenshots, URLs or product intent,
  and decide whether a rule belongs in DESIGN.md, shared UI or feature-local code.
---

# Design MD Workflow

Maintain a strict two-document system (mirroring the repo's own language and terminology):

- `DESIGN.md`: machine-readable, reusable visual rules across screens (no review flow, escalation, shared-vs-local routing, feature-local exceptions, or backlog notes).
- `DESIGN_REVIEW.md`: review process, `DESIGN.md` vs shared vs feature-local routing, exceptions, and escalation (move stable visual rules out into `DESIGN.md`).

## Workflow

1. Gather lightest sufficient input: existing UI code (repeated tokens/primitives across screens), screenshots (stay conservative on hidden states), live URLs (inspect multiple pages, ignore broken inconsistencies), rough product intent (keep narrower), or existing docs (preserve roles; treat the file closest to current UI with less drift as baseline).
2. Preserve pair separation: if both exist, strip role drift in-place; if one exists, create only the missing counterpart; if neither exists, create both.
3. Quick routing test:
   - Guides how UI looks/feels across multiple screens without review context → `DESIGN.md` (`references/design-md-structure.md`).
   - Tells a reviewer where a rule lives, when to promote to shared, or how to handle a one-off exception → `DESIGN_REVIEW.md` (`references/design-review-structure.md`).
   - Neither → keep out of both files.
4. Validate with official CLI (when `npx` is available; do not add as a project dependency unless already managed):
   ```bash
   npx @google/design.md lint DESIGN.md
   npx @google/design.md diff <before> DESIGN.md
   ```
5. Final check: omit unsupported sections instead of inventing detail; prefer semantic roles over accidental literals; verify zero feature-local exceptions in `DESIGN.md` and zero durable visual rules stranded in `DESIGN_REVIEW.md`.

## References

- `references/design-md-structure.md`
- `references/design-review-structure.md`
