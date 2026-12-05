---
name: ci-stability-hooks
description: "Use when adding or reviewing CI-stability hooks and gates: Lefthook/pre-commit/pre-push configuration, aligning local push gates with GitHub Actions, deciding commit-vs-push gate scope, migrating pre-commit to Lefthook, or auditing and re-scoring CI across repositories. For mise task design itself, use `mise`; for debugging failing PR checks, use `gh-fix-ci`."
---

# CI Stability Hooks

Make local hooks predict ordinary CI failures without making commits painful. Call repo-defined quality commands rather than inventing parallel ones.

## 1. Read Contract & Inventory Gates

- Read `AGENTS.md`, `CLAUDE.md`, `README.md`, `git status --short --branch`, `mise.toml`, `package.json`, `.github/workflows/**`, `lefthook.yml`, `.pre-commit-config.yaml`.
- Map existing commands across auto-format, fast checks (lint, shellcheck, yamllint, markdown lint, staged secret scan `gitleaks git --staged`), heavy checks (typecheck, test, build, `check`/`ci`), and CI file classes (`*.yml`, `*.yaml`, `*.toml`, workflows, config). Treat `mise` as the orchestration layer when CI already uses it.

## 2. Choose Gate Split

- Git hook (Lefthook) over agent hook: git hooks cover every actor (humans, agents, workers) and indirect pushes; agent hooks (`PreToolUse`) belong only to agent-specific permission guards, never duplicating a repo's full gate.
- `pre-commit`: fast staged-file formatters (`{staged_files}`, `stage_fixed: true`) and fast linters as separate named jobs (so failures identify the tool). Keep tests, builds, slow typechecks, network calls, and full aggregates out of `pre-commit`.
- `pre-push`: CI-equivalent gate. Prefer registering `mise run ci`'s constituent sub-tasks as separate sequential `pre-push` jobs (matching stage order for fail-fast + clear failure reporting) over one opaque aggregate job; fall back to one aggregate only when sub-tasks are not discoverable or the repo contract requires a single gate.
- Glob scoping: scope every `pre-push` job with `glob` (Lefthook 1.10.10+ skips jobs with no matching changed files) including non-obvious inputs (generated files, generators, lockfiles, shared configs, included task files). Omit `glob` only with an adjacent justification comment; re-verify that comment whenever the task contract changes.

## 3. Implement Lefthook

- Set `assert_lefthook_installed: true` when hooks are the repo's full gate (otherwise a missing `lefthook` binary silently passes).
- Use repo-matching prefixes (`pnpm exec`, `mise exec --`); install Lefthook via the existing tool source (`package.json` + `pnpm.onlyBuiltDependencies` if used, or `mise.toml`). Preserve `.pre-commit-config.yaml` during migration unless removal was requested.
- Workflow lint: use `jactionlint` (`"github:jdx/jactionlint"`, pinned; `rhysd/actionlint` stopped maintenance in 2026-04). When replacing actionlint, set `profile: correctness` in `.github/jactionlint.yaml`; keep `--online` out of hooks. If the repo uses `.github/workflows/actions.lock`, run `gh-actions-lock --verify-local` on `.github/**` and follow `references/actions-lockfile.md`.
- Report side effects (`lefthook run` syncing `.git/hooks`, `stage_fixed: true`). If a hook process hangs after a child exits, set `piped: true`. Concurrent pushes from separate worktrees are already isolated; use `flock` only when same-worktree pushes can race.

```yaml
assert_lefthook_installed: true
pre-commit:
  parallel: true
  jobs:
    - name: prettier
      glob: "*.{md,yml,yaml,json}"
      run: pnpm exec prettier --write --ignore-unknown {staged_files}
      stage_fixed: true
pre-push:
  jobs:
    - name: format:check
      glob: "*.{js,jsx,ts,tsx,json,md,yml,yaml}"
      run: mise run format:check
    - name: lint
      # no glob: covers every file class in the repo
      run: mise run lint
```

## 4. Align With GitHub Actions & Verify

- Ensure every stage of the repo's aggregate gate (`check`/`ci`/`verify`) runs in CI or `pre-push` (prefer calling the aggregate from CI so it cannot drift; exclude local-only stages that depend on gitignored/deployed state with an explicit reason). Keep deploy/release/production/manual jobs out of local hooks.
- Check workflow dependency drift once during review (advice only, never in `pre-push`): read latest default-branch run annotations (`gh run view <id>`) for deprecations, and on pnpm 11.16.0+ run `pnpm outdated --include-github-actions`. Suggest `update.githubActions: true` only when no Renovate/Dependabot and no `actions.lock` exist (leave enabling to the user; GHES needs `update.githubActionsServer`).
- Verify: `lefthook validate`, `git diff --check`, focused checks on touched files, and `lefthook run pre-push` when practical (report any skipped full gate).

## 5. Audit Checks & Cross-Repo Scoring

- Empty-pass gates: find gates that succeed with zero targets or a missing tool/script (`continue-on-error`, `|| true`, absent-tool branches); they must fail or report skip.
- Double triggers: read `on:` for `push` plus `pull_request` and confirm in run history that one SHA does not run the same workflow twice.
- Required status checks: read the default branch's rules/branch protection and confirm each required name matches a real job.
- Lefthook is a supplement: required CI is the real gate and `pre-push` only predicts it. Before bumping Lefthook, read the release notes and reproduce locally, then ship through the normal gate.
- Cross-repo audit or re-scoring: read `references/ci-audit-scorecard.md`.
