---
name: ci-audit
description: "User-invoked only (`/ci-audit`). Read-only CI audit for one repository or cross-repo score/re-score（「CI 横断監査」「スコアカード」「再採点」）. Use `ci-stability-hooks` to author gates. Use `gh-fix-ci` to debug PR checks."
disable-model-invocation: true
---

# CI Audit

Audit how CI and local gates behave in practice. Read-only: report deviations, never change repositories, commits, pushes, or rulesets during the audit; fixes are requested separately. To add or change hooks and gates, use `ci-stability-hooks`.

## Audit Checks

- Empty-pass gates: find gates that succeed with zero targets or a missing tool/script (`continue-on-error`, `|| true`, absent-tool branches); they must fail or report skip.
- Double triggers: read `on:` for `push` plus `pull_request` and confirm in run history that one SHA does not run the same workflow twice.
- Required status checks: read the default branch's rules/branch protection and confirm each required name matches a real job.
- Matrix aggregate gates: when a required aggregate job `needs` a matrix job, confirm it verifies the expected successful shard count via the API rather than relying on `needs` alone, which can still pass if a shard is cancelled before runner assignment.
- Lefthook is a supplement: required CI is the real gate and `pre-push` only predicts it. Before bumping Lefthook, read the release notes and reproduce locally, then ship through the normal gate.
- Lifecycle notifications: for each long-running service, confirm start and stop notifications are configured; where a stop or failure notification exists, confirm a paired recovery or steady-state notification is configured for the same destination, and that known benign one-off task terminations are excluded from the stop notification. A service with no lifecycle notifications, or a stop alert with no visible recovery, leaves its state changes invisible and the outage open-ended.

## Cross-Repo Scoring

Read `references/ci-audit-scorecard.md` for the scorecard, baseline, exception rules, re-review procedure, and re-scoring.
