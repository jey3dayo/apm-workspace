---
name: design-md-workflow
description: >-
  Create/update/review paired `DESIGN.md` and `DESIGN_REVIEW.md` from code,
  screenshots, URLs, or product intent; route durable visual rules to docs,
  shared UI, or feature-local code.
---

# Design MD Workflow

Use the repo's language and terminology in both documents:

- `DESIGN.md`: machine-readable, reusable visual rules across screens (no review flow, escalation, shared-vs-local routing, feature-local exceptions, or backlog notes).
- `DESIGN_REVIEW.md`: review process, `DESIGN.md` vs shared vs feature-local routing, exceptions, and escalation (move stable visual rules out into `DESIGN.md`).

## Workflow

1. Gather only sufficient input: UI code/tokens; screenshots (be conservative on hidden states); multiple live pages (ignore broken inconsistencies); narrow product intent; or existing docs, preferring the least-drift baseline.
2. Correct misplaced content in existing files and create only missing files.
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
