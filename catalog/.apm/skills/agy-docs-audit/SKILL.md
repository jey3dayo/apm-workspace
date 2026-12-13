---
name: agy-docs-audit
description: >-
  User-invoked only (`/agy-docs-audit`). Delegate read-only docs discovery to
  `agy -p` for duplicates, inconsistent terms, stale references/TODOs, and
  broken links（「agy で docs 監査」「資料整理を agy に投げて」）；caller verifies
  and applies findings.
disable-model-invocation: true
---

# agy Docs Audit

Use headless `agy -p` for a read-only docs sweep. Treat findings as unverified; never let `agy` edit, commit, or push.

## Prerequisites

- Require an installed, signed-in `agy`. If `agy models` reports a sign-in error, stop and ask the owner to sign in via the interactive TUI; never store or relay codes/tokens.
- Invoke only as a sub-agent through `agy -p`. Do not proxy OAuth, expose the raw model, or share quota.

## Procedure

1. Check quota with `agy usage`; scope to the smallest useful directories, run once, and do not repeat the same target or chain broad unverified scans.
2. From repo root, run `agy -p "<prompt>" --print-timeout 900s`.
3. Require the prompt to specify repo/subdirectory scope, native read/search tools only, no shell or file writes, and output fields: category, file, evidence, recommended action.
4. Open cited files and verify every finding, especially stale/duplicate claims.
5. Report verified findings. Apply fixes only on request through the caller's normal edit/commit process.

## Headless Permissions

- Do not pass `--mode plan` (it exits after announcing the plan) or `--sandbox` (it requests denied `command` permission and fails with `no output produced`).
- Allow only `read_file(*)` in CLI `permissions.allow`; omit `write_file` to block writes.
- Get owner approval before widening these permissions.

## Guardrails

- Findings are candidates, not facts. In public repos, follow that repo's rule against company names (products/repositories) and strip them from `agy` output before putting it in a PR or file.
- Never delegate commit, push, or branch operations to `agy`.
