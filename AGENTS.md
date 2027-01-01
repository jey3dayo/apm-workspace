# APM Workspace Guide

Authoring source: `~/src/github.com/jey3dayo/apm-workspace`. Find owners in [apm-usage](catalog/.apm/skills/apm-usage/SKILL.md#ownership) and suppliers in [skill inventory](docs/skill-inventory.md); do not infer ownership from deployed copies.

## Authoring Checkout and Worktrees

- Keep primary checkout on `main`; use linked worktrees for feature branches.
- Weekly/manual external-pin bumps: respect `docs/dependency-holds.txt`; update `apm.yml` and regenerate `apm.lock.yaml` via `mise run upgrade:deps` in primary, and commit directly to `main` after `mise run check` passes. Additions, removals, and hold releases go through a PR and are recorded in `docs/package-decisions.md`.
- `mise.toml` tool pins: bump with `mise outdated --bump` / `mise upgrade --bump` (always excluding `pipx:apm-cli`) and commit separately to `main`.
- Workflow action pins: update `.github/workflows/actions.lock` (verified by `actions-lock:verify` in check and `actions-lock:upstream` in CI).
- After merges and pin bumps, use the primary checkout's [distribution runbook](docs/native-distribution.md) to fast-forward `main` and distribute; use it for rollback too.
- Regenerate generated/delivered copies; never edit them. On native HOME, preserve `~/.apm` consumer state except when placing private skills in `~/.apm/skills/`.
- Full validation: `mise run check`; read-only diagnostics: `mise run doctor`. Supported skill-only/docs-only changes: `apm-deploy-verify --light` with changed skill IDs or Markdown paths; after distribution, re-run it with the changed skill IDs to compare deployed files.
- APM CLI version/source changes: update checkout `mise.toml` and the host's active `~/.config/mise/config.<env>.toml` (e.g. `config.dev.toml` on current macOS).

## Task Tracking

- Unfinished work: `todo.txt` (`TODO_FILE=todo.txt tuxedo`); completed internal tasks: `done.txt`.
- Decision history: [docs/package-decisions.md](docs/package-decisions.md); code history: git log; local plans: gitignored `plans/`.
- Do not add `CHANGELOG.md` or recreate `TODO.md` for active work.
