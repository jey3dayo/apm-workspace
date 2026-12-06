---
name: agy-docs-audit
description: "User-invoked only (`/agy-docs-audit`). Read-only documentation audit of a repository delegated to the Antigravity CLI (`agy -p`) as a sub-agent: duplicates, inconsistent terms, stale references, broken links, stale TODOs（「agy で docs 監査」「資料整理を agy に投げて」）. Verifying and applying the findings stays with the caller."
disable-model-invocation: true
---

# agy Docs Audit

Delegate a read-only documentation sweep to the Antigravity CLI in headless mode and treat the result as unverified candidates. Never let `agy` edit, commit, or push.

## Prerequisites

- The `agy` CLI is installed and signed in on this machine. If `agy models` returns a sign-in error, stop and ask the owner to sign in again (interactive TUI); never store or relay login codes or tokens.
- Use `agy` only as a sub-agent called from this harness through `agy -p`. Do not proxy its OAuth token, expose the raw model, or share the quota.

## Procedure

1. Run `agy usage` and check the remaining quota. The quota is scarce: scope the run to the smallest set of directories that answers the question, audit them in one pass, and do not rerun the same target or chain broad unverified scans.
2. From the repository root, run `agy -p "<prompt>" --print-timeout 900s`.
3. Make the prompt state: the scope (repository and optional subdirectory), that only the native read and search tools may be used, that shell commands are forbidden, that no file may be written, and the output format (category, file, evidence, recommended action).
4. Open each cited file and verify the finding before acting, especially "stale" and "duplicate" judgments.
5. Report the verified findings. Apply fixes only when requested, with the caller's normal edit and commit procedure.

## Headless Permissions

- Do not pass `--mode plan`: in headless mode it only announces what it would do and exits.
- Do not pass `--sandbox`: it turns into a `command` permission request that is auto-denied and the run fails with `no output produced`.
- Allow only `read_file(*)` in the CLI's `permissions.allow`. Add no `write_file` rule: without it writes are auto-denied, which is the write barrier.
- Before widening beyond this read-only shape, get the owner's approval.

## Guardrails

- Findings are candidates, not facts.
- Public repositories: apply the repository's rule against company names (products, repositories) to `agy` output too, and strip them before the output reaches a PR or a file.
- Never delegate commit, push, or branch operations to `agy`.
