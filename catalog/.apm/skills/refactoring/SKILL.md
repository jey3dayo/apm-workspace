---
name: refactoring
description: >-
  Plan and execute TS/JS/React refactoring orchestration: react-doctor diagnostics,
  dead code and unused exports, helper extraction, mutation-testing test-safety
  checks, and validation / Result / repository boundary ownership（「リファクタ」
  「コード整理」）. Duplicate-code detection itself is `similarity` and test-safety
  auditing itself is `mutation-testing-audit`; this skill consumes their reports.
  Not for feature work.
---

# Refactoring — TS/JS/React Orchestration

3-phase workflow: **Diagnose → Analyze & Plan → Execute**. Save diagnostic outputs under `tmp/refactoring/` unless specified otherwise. Choosing React hooks / `useEffect` patterns belongs to `react-hooks-refactoring`; duplicate detection belongs to `similarity`; mutation auditing belongs to `mutation-testing-audit`.

## Phase 1: Diagnose

Run applicable diagnostic tracks in parallel (dispatch workers via `references/parallel_dispatch.md` for broad surfaces; review loops use `sol-loop`):

- 1-A React (when `"react"` in `package.json`): `npx -y react-doctor@latest . --verbose > tmp/refactoring/react-doctor-report.txt` (0–100 score).
- 1-B Duplicates: follow `../similarity/SKILL.md` → save 90%+ scan to `tmp/refactoring/similarity-report.md` (optional default scan to `tmp/refactoring/similarity-default.md`, plus `similarity-ts --types --threshold 0.95 src/types/` if present).
- 1-C Boundary ownership: inspect existing owner folders (`schemas?`, `repositories?`, `db`, `services?`, `actions?`, `adapters?`) and imports (`valibot`, `neverthrow`, `ResultAsync`, `drizzle`, `.select`/`.insert`/`.update`). Treat a folder as owner only with concrete repo evidence; load `references/boundary_ownership.md` when drift is in scope.
- 1-D Helper extraction: classify by concern/owner via `references/helper_extraction.md`. Apply the deletion test (keep only if deleting it causes complexity to reappear across N callers; inline pass-throughs). Use `codebase-design` vocabulary (module, interface, seam).
- 1-F Test-safety spot check (conditional): when scope includes pure-logic modules with unit tests (especially before 3-3 replaces tests at a consolidated interface), run `../mutation-testing-audit/SKILL.md` → save brief to `tmp/refactoring/mutation-audit.md` and carry real-gap count into Phase 2. If skipped/unavailable, mark `not run` rather than guessing.

## Phase 2: Analyze & Plan

Base findings strictly on collected evidence (mark unrun tracks `not run`). Priority matrix:

- Critical: `react-doctor` errors + similarity 95%+ → fix immediately; DB/query/transaction logic leaking into UI/route/feature when a repository owner exists → move behind owner.
- High: `react-doctor` warnings or similarity 90–95%; duplicated schema / `Result` / error conversion outside owner → consolidate; mutation audit (1-F) real gaps in scope → write adversarial tests _before_ moving/consolidating.
- Low: similarity 87–90% candidates; test/mock/seed/migration/thin-wrapper boundary exceptions.

Summarize: diagnostics scores/counts, triaged subagent findings (`do-now`/`accept`/`next`/`park`/`reject`), prioritized actions, and immediate/planned/future scope counts.

## Phase 3: Execute (Incremental Checkpoints)

Parallelize only slices with disjoint write scopes (`references/parallel_dispatch.md`); main session owns sequencing, diff review, integration, and gates. Stop at 90–95% similarity (never merge semantically distinct code just for textual similarity).

1. 3-1: Fix `react-doctor` errors first.
2. 3-2: Consolidate 95%+ duplicates after listing all callers with `rg`.
3. 3-3: Repair boundary ownership into the repo's existing boundary shape (no speculative seam/port without two real adapters; see `codebase-design` `DEEPENING.md`). Move schemas/parsers, `Result`/error conversion, and DB/query/transaction logic to their owners; replace shallow tests with focused boundary-contract tests.
4. 3-4 / 3-5 / 3-6: Execute bounded slices, run lint auto-fix then address remaining lint/type backlog one risk category at a time (`references/code_quality_cleanup.md`), and remove dead code incrementally (`references/dead_code_tsr.md` when using TSR).
5. 3-7 Verification: run focused tests/typecheck/lint after every step (do not advance on red), re-run 1-F mutation check on modules with consolidated/adversarial tests to confirm targeted survivors are gone, and run the repo's full gate before sharing. Hand commit splitting to `atomic-commit`.

Done when every Critical/High item is fixed or explicitly parked with a reason and all repo checks pass.
