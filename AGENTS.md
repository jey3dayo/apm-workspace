# APM Workspace Guide

The authoring checkout (`~/src/github.com/jey3dayo/apm-workspace`) is the source of truth. Find owners in [apm-usage](catalog/.apm/skills/apm-usage/SKILL.md#ownership) and suppliers in the [skill inventory](docs/skill-inventory.md). Never infer ownership from deployed copies.

## Authoring Checkout and Worktrees

- Keep the primary checkout on `main`. Use separate linked worktrees for feature branches.
- For weekly or manual external-pin bumps, update `apm.yml` and `apm.lock.yaml` in the primary checkout and commit directly to `main` once checks pass.
- After a merge or pin bump, follow the [distribution runbook](docs/native-distribution.md) from the primary checkout to fast-forward `main` and distribute. Use the same runbook for rollback.
- Never edit generated or delivered copies. Regenerate them. On native HOME, leave `~/.apm` consumer state untouched except for placing private skills in `~/.apm/skills/`.
- Run `mise run check` for full validation and `mise run doctor` for read-only diagnostics. For supported skill-only or docs-only changes, use `apm-deploy-verify --light` with changed skill IDs or Markdown paths. Run the verifier after distribution to compare deployed files.
- Active `apm` source changes: update both checkout `mise.toml` and `~/.config/mise/config.dev.toml`.

## Task Tracking

- Unfinished work: `todo.txt` (`TODO_FILE=todo.txt tuxedo`); completed internal tasks: `done.txt`.
- Decision history: indexed by [docs/package-decisions.md](docs/package-decisions.md). Code history: git log. Local plans: gitignored `plans/`.
- Do not introduce `CHANGELOG.md` or recreate `TODO.md` for active work.
