---
name: refactoring
description: >-
  Orchestrate TS/JS/React refactors: `react-doctor`, dead code/unused exports, helper extraction,
  test safety, validation/`Result` and repository boundaries（「リファクタ」「コード整理」）.
  Uses reports from `similarity` and `mutation-testing-audit`; not for feature work.
---

# Refactoring — TS/JS/React Orchestration

Save diagnostics under `tmp/refactoring/` unless requested otherwise. Hook choice belongs to `react-hooks-refactoring`; duplicate and mutation audits to `similarity` and `mutation-testing-audit`.

## Phase 1: Diagnose

Run applicable tracks in parallel; for broad changes dispatch via `references/parallel_dispatch.md`. Review loops use `sol-loop`.

- 1-A React: if `react` is in `package.json`, run `npx -y react-doctor@latest . --verbose > tmp/refactoring/react-doctor-report.txt` (0–100 score).
- 1-B Duplicates: follow `../similarity/SKILL.md`; save 90%+ scan to `tmp/refactoring/similarity-report.md`, optional default scan to `tmp/refactoring/similarity-default.md`, and `similarity-ts --types-only --threshold 0.95 src/types/` if present.
- 1-C Boundary ownership: inspect owner folders (`schemas?`, `repositories?`, `db`, `services?`, `actions?`, `adapters?`) and imports (`valibot`, `neverthrow`, `ResultAsync`, `drizzle`, `.select`/`.insert`/`.update`). Treat a folder as owner only with repo evidence; read `references/boundary_ownership.md` when relevant.
- 1-D Helper extraction: classify by concern/owner via `references/helper_extraction.md`; keep a helper only if deleting it repeats complexity across N callers. Inline pass-throughs; preserve clear module/interface/seam boundaries.
- 1-E Test safety (conditional): for pure-logic modules with unit tests, especially before 3-3 replaces tests at a consolidated interface, run `../mutation-testing-audit/SKILL.md`, save `tmp/refactoring/mutation-audit.md`, and carry real-gap count forward.

## Phase 2: Analyze & Plan

Mark unrun tracks `not run`.

- Critical: `react-doctor` errors plus similarity 95%+; DB/query/transaction logic in UI/route/feature when a repository owner exists.
- High: `react-doctor` warnings or similarity 90–95%; duplicated schema/`Result`/error conversion outside owner; add adversarial tests for in-scope mutation real gaps before moving or consolidating.
- Low: similarity 87–90%; test/mock/seed/migration/thin-wrapper boundary exceptions.

Summarize scores/counts, triaged subagent findings (`do-now`/`accept`/`next`/`park`/`reject`), priorities, and immediate/planned/future scope counts.

## Phase 3: Execute (Incremental Checkpoints)

Parallelize only disjoint write scopes (`references/parallel_dispatch.md`); main session owns sequencing, integration, diff review, and gates. Stop at 90–95% similarity; do not merge semantically distinct code for textual similarity.

1. 3-1: fix `react-doctor` errors first.
2. 3-2: list all callers with `rg`, then consolidate 95%+ duplicates.
3. 3-3: align ownership to existing repo boundaries; no speculative seam/port without two real adapters. Move schemas/parsers, `Result`/error conversion, and DB/query/transaction logic to owners; replace shallow tests with focused boundary-contract tests.
4. 3-4 / 3-5 / 3-6: execute bounded slices; run lint auto-fix, then address lint/type backlog one risk category at a time (`references/code_quality_cleanup.md`); remove dead code incrementally (`references/dead_code_tsr.md` when using TSR).
5. 3-7 Verification: after every step run focused tests/typecheck/lint and stop on red. Re-run mutation audit after consolidation/adversarial tests to confirm targeted survivors are gone; run the full repo gate before sharing. Commit splitting belongs to `atomic-commit`.

Done when all Critical/High items are fixed or explicitly parked with reasons and repo checks pass.
