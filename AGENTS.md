# APM Workspace Guide

Authoring source: `~/src/github.com/jey3dayo/apm-workspace`. Find owners in [apm-usage](catalog/.apm/skills/apm-usage/SKILL.md#ownership) and suppliers in [skill inventory](docs/skill-inventory.md); do not infer ownership from deployed copies.

## Authoring Checkout and Worktrees

- Keep primary checkout on `main`; use linked worktrees for feature branches.
- Weekly/manual external-pin bumps: update `apm.yml` and `apm.lock.yaml` in primary; after checks pass, commit directly to `main`.
- After merges and pin bumps, use the primary checkout's [distribution runbook](docs/native-distribution.md) to fast-forward `main` and distribute; use it for rollback too.
- Regenerate generated/delivered copies; never edit them. On native HOME, preserve `~/.apm` consumer state except when placing private skills in `~/.apm/skills/`.
- Full validation: `mise run check`; read-only diagnostics: `mise run doctor`. Supported skill-only/docs-only changes: `apm-deploy-verify --light` with changed skill IDs or Markdown paths. After distribution, run it again to compare deployed files.
- Active `apm` source changes: update checkout `mise.toml` and `~/.config/mise/config.dev.toml`.

## Task Tracking

- Unfinished work: `todo.txt` (`TODO_FILE=todo.txt tuxedo`); completed internal tasks: `done.txt`.
- Decision history: [docs/package-decisions.md](docs/package-decisions.md); code history: git log; local plans: gitignored `plans/`.
- Do not add `CHANGELOG.md` or recreate `TODO.md` for active work.
