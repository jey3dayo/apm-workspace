---
name: mutation-testing-audit
description: >-
  User-invoked only (`/mutation-testing-audit`). Audit pure-logic TypeScript/Vitest test quality
  with `@mizchi/mutator`: classify and clear targeted survivors, add adversarial tests（「ミューテーションテスト」
  「mutation testing」「テスト品質の監査」）. Not for UI/jsdom or CI gates.
disable-model-invocation: true
---

# Mutation Testing Audit

Spot-audit pure-logic tests; do not chase scores or add this to CI.

## Preconditions & Setup (Throwaway Worktree — Never Commit Setup)

- Use Vitest 5 (4.1 verified), Node 24+, and a fast machine. On slow/shared CPU, run serially with a mutator-only Vitest config and raised `testTimeout` / `hookTimeout` (e.g. 60s).
- In a throwaway worktree: `pnpm add -D @mizchi/mutator`; if `minimumReleaseAge` blocks it, add to `minimumReleaseAgeExclude` there only. Add `.mutator/` to `.gitignore`; create `mutator.config.ts` with `include`, `excludedMutators: ["StringLiteral"]`, and `reporters: ["text", "json"]`; run `pnpm exec mutator` (no `run`). Never commit setup.
- Track long runs by log/report timestamps, not process-name grep (aborted wrapper shells may remain matched).
- Select 2–4 tested pure-logic files (e.g. sort, classification, date math, URL parsing, state derivation); ~300 mutants takes 4–6 min on a fast laptop. Skip UI/jsdom/rendering.

## Classification & Adversarial Tests

Classify every mutant: `Killed`, `Survived`, `Timeout` (detected; note load-sensitive timeouts), or `CompileError` (excluded from denominator).

- Real gap: changed observable behavior passes tests. Add an adversarial test naming the caught bug: make stages disagree so only the target comparator/branch decides, and test normal/reversed order; pin `>`/`>=` boundaries with equal values in distinct representations (e.g. UTC offsets); distinguish empty, whitespace, invalid inputs and error types.
- Equivalent: prove why no input distinguishes it (downstream fallback, always-true condition, redundant comparator stage, or general path reproducing an early return). Record the proof; do not add score-chasing tests.
- Regex/parser mutants that seem equivalent require comparing original and mutated code over 100+ valid, boundary, and garbage inputs. One discriminating input makes it a real gap.

## Loop & Reporting

1. Trial → classify → add a test-only PR (leave production code unchanged; report redundant code separately) → rerun until targeted survivors are 0. On slow machines, use per-mutant manual red/green checks and record each cluster.
2. Report before/after score and machine conditions (CPU class, timeout count), survivor classifications, killing tests, and documented equivalents.
