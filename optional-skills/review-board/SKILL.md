---
name: review-board
description: "Select and run expert review lanes for UI, forms, design specifications, accessibility, and multi-device product quality when ordinary /review or code review is too shallow."
---

# Review Board

Route expert UI/product reviews through `references/review-lanes.md` (keep all lane definitions there).

## Execution Modes (Choose Before Lane)

- **Review Only** (default for review/audit/critique/menu): evaluate against one primary lane + bounded secondary checks, then stop after reporting findings, residual risks, and verification. Subagent coverage or a second review pass alone stays Review Only.
- **Review And Fix Loop** (when asked to fix/implement/iterate/`直して`/`実装して`/`レビューと修正を繰り返して`/`95点以上`): review → smallest evidence-supported implementation plan → fix → repo gates → re-review until primary lane + secondary checks score ≥95 (or blocker / scope boundary / 3 repeated failures), ending with a final diff review rejecting unrelated edits.

## Workflow & Lane Selection

1. Read `references/review-lanes.md`. Choose execution mode.
2. Pick **one primary lane** (`Selected lane`):
   - Non-UI/product artifacts (skills, agents, commands, rules): set `specialist rubric: <source>` (e.g. `writing-for-agents`) and use this skill only for evidence discipline, severity, mode, and output structure.
   - Menu request: list every lane number & title (never list execution modes as lanes) and wait.
   - Specified lane or clear routing match: select it directly (propose up to 3 candidates only when equally plausible and choice materially changes findings).
   - Add `Secondary checks` only for concrete blind spots the primary lane misses.
3. Optional **Persona Overlays** (at most 2; supporting stance only — never override primary lane, mode, or severity):
   - `Evidence Collector`: tighten visual/browser/DOM/test evidence; log missing evidence as a gap.
   - `Reality Checker`: sharpen `ship`/`block`/`not assessed` judgment for launch/production-ready claims (failing required gate or unresolved P0/P1 blocks; passing tests alone ≠ blanket approval).
   - `Minimal Change Engineer`: constrain Review And Fix Loop edits to the smallest evidence-supported diff.
4. Read existing project guidance first (`AGENTS.md`, `CLAUDE.md`, `DESIGN.md`, `DESIGN_REVIEW.md`, tokens, Storybook, tests). Treat missing design criteria as an input-spec gap before blaming implementation.

## Evidence Minimums & Severity

- Never report a finding without concrete evidence (unverified concerns go under residual verification gaps).
- **UI**: project guidance, design source (if any), source/diff, current screenshot or browser observation, and keyboard/viewport/DOM/state checks for a11y/responsive claims.
- **Skills/agents/rules**: artifact source, routing references, `agents/openai.yaml` (if present), and repo ownership rules.
- **Tests**: record command, scope, pass/fail, failure pattern; separate product regressions from env/test failures.
- **Severity** (by user impact & likelihood, not fix effort): `P0` blocks task / critical access / data loss / security; `P1` breaks core flow / serious a11y / unreliable error recovery; `P2` degrades UX with workaround; `P3` minor polish/consistency.

## Output Format

```markdown
Mode: <Review Only | Review And Fix Loop>
Selected lane: <lane # & title | specialist rubric: <source>>
Secondary checks: <lanes | none>

Review basis:

- <rubric & project artifacts>
- Evidence minimum: <verified / unavailable>

Findings:

- [P0/P1/P2/P3] <issue> — Criterion / Evidence / Expected / Recommended fix

Implementation plan: <only when fixes requested>
Review score: <0-100; ship | block | not assessed + rationale & residual risk>
Verification performed: <commands/browser checks or "not run" + reason>
```
