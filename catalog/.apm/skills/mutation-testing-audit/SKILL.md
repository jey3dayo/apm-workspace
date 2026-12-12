---
name: mutation-testing-audit
description: >-
  User-invoked only (`/mutation-testing-audit`). Audit test quality with mutation testing (@mizchi/mutator) on TypeScript/Vitest
  projects: pick pure-logic targets, classify survived mutants (real gap /
  equivalent / timeout), add adversarial tests, and re-run until targeted
  survivors reach zero（「ミューテーションテスト」「mutation testing」「テスト品質の監査」）.
  Not for UI/jsdom tests and not a CI gate.
disable-model-invocation: true
---

# Mutation Testing Audit

Spot-audit pure-logic test quality to close real behavioral gaps — not to chase scores or run in CI.

## Preconditions & Setup (Throwaway Worktree — Never Commit Setup)

- Vitest 5 recommended (4.1 verified), Node 24+, fast machine. On slow/shared-CPU machines, run serially and use a mutator-only Vitest config with raised `testTimeout`/`hookTimeout` (e.g. 60s) so baseline tests do not fail before mutants run.
- `pnpm add -D @mizchi/mutator` (if `minimumReleaseAge` rejects it, add to `minimumReleaseAgeExclude` in the throwaway worktree only — never commit). Add `.mutator/` to `.gitignore`, create `mutator.config.ts` (`include`, `excludedMutators: ["StringLiteral"]`, `reporters: ["text", "json"]`), and run `pnpm exec mutator` (no `run` subcommand).
- Judge long-run progress by run log / report timestamps, not process-name grep (wrapper shells stay matched after aborts).
- Target selection: 2–4 pure-logic files with unit tests (sorting, classification, date math, URL parsing, state derivation; ~300 mutants ≈ 4–6 min on fast laptop). Skip UI/jsdom/rendering tests.

## Classification & Adversarial Tests

Statuses: `Killed` / `Survived` / `Timeout` (counts as detected; note load-sensitive timeouts) / `CompileError` (excluded from denominator). Classify every survivor:

- Real gap: observable behavior changes without test failure → write adversarial test naming the concrete bug caught:
  - Make stages disagree (fixtures where the tested comparator/branch is the only decider); test both normal and reversed input orders.
  - Pin boundaries with equal values in distinct representations (e.g. UTC offsets for `>` vs `>=`); separate empty/whitespace/invalid error-type contracts.
- Equivalent: prove from code why no input distinguishes it (downstream fallback, always-true condition, redundant comparator stage, general path reproducing early return) and document in the brief without writing score-chasing tests.
- Regex / parser mutants that look equivalent: never settle by reading alone — diff original vs mutated code over a 100+ input corpus (valid, boundary, garbage). One discriminating input promotes it to a real gap.

## Loop & Reporting

1. Trial run → classify → add test-only PR (keep production code unchanged; report redundant code separately) → full re-run until targeted survivors reach 0 (on slow machines, substitute per-mutant manual red/green verification and record per cluster).
2. Report before/after score with machine conditions (CPU class, Timeout count), survivor classification table, killing tests, and documented equivalents.
