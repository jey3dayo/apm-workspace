# APM Workspace Guide

The authoring checkout (`~/src/github.com/jey3dayo/apm-workspace`; "the checkout") is the operational SSoT. Keep authoring inputs, generated targets, and caches separate; never infer ownership from deployed copies. On the native HOME, `~/.apm` holds only APM consumer state — never edit it except placing private skills under `~/.apm/skills/`.

## Authoring Checkout and Worktrees

- Keep the primary authoring checkout on `main` for distribution. Do feature work on branches in separate linked worktrees.
- After a feature branch merges, follow the distribution procedure from the primary checkout to fast-forward `main` and distribute it.
- For a weekly or manual external-pin bump, update `apm.yml` and `apm.lock.yaml` in the primary checkout. Commit directly to `main` once the checks pass, then follow the same distribution procedure.

- Never edit generated or delivered copies (`apm_modules/`, `~/.claude/`, `~/.codex/`, `~/.agents/skills/`); regenerate them. Lanes and owner paths: `catalog/.apm/skills/apm-usage/SKILL.md`, inventory: [`docs/skill-inventory.md`](docs/skill-inventory.md).
- Run `mise run check` for full validation and `mise run doctor` for read-only diagnostics. Use `apm-deploy-verify --light` with the changed skill IDs or Markdown paths for skill-only or docs-only changes. Run the verifier after distribution to compare deployed files. See the [distribution runbook](docs/native-distribution.md) for rollout and rollback.
- Active `apm` source changes: update both checkout `mise.toml` and `~/.config/mise/config.dev.toml`.

## Task Tracking

- Unfinished work: `todo.txt` (`TODO_FILE=todo.txt tuxedo`); completed internal tasks: `done.txt`.
- Decision history: indexed by `docs/package-decisions.md`. Code history: git log. Local plans: gitignored `plans/`.
- Do not introduce `CHANGELOG.md` or recreate `TODO.md` for active work.
