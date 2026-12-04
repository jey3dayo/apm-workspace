# APM Workspace Guide

The authoring checkout (`~/src/github.com/jey3dayo/apm-workspace`; "the checkout") is the operational SSoT. Keep authoring inputs, generated targets, and caches separate; never infer ownership from deployed copies. On the native HOME, `~/.apm` holds only APM consumer state — never edit it except placing private skills under `~/.apm/skills/`.

- Never edit generated or delivered copies (`apm_modules/`, `~/.claude/`, `~/.codex/`, `~/.agents/skills/`); regenerate them. Lanes and owner paths: `catalog/.apm/skills/apm-usage/SKILL.md`, inventory: [`docs/skill-inventory.md`](docs/skill-inventory.md).
- Rollout is `mise run native:sync`, validation is `mise run check`, read-only diagnostics are `mise run doctor`; procedure and rollback: [`docs/native-distribution.md`](docs/native-distribution.md). After catalog changes run `apm-deploy-verify` with the changed skill names. After a merge, update `main` in the checkout itself (never in a linked worktree), run `native:sync`, then re-run `apm-deploy-verify`.
- Active `apm` source changes: update both checkout `mise.toml` and `~/.config/mise/config.dev.toml`.
- Weekly/manual external-pin bump commits `apm.yml` / `apm.lock.yaml` directly to `main` and runs `native:sync` when all gates pass (stop and report on failure).

## Task Tracking

- Unfinished work: `todo.txt` (`TODO_FILE=todo.txt tuxedo`); completed internal tasks: `done.txt`.
- Decision history: indexed by `docs/package-decisions.md`. Code history: git log. Local plans: gitignored `plans/`.
- Do not introduce `CHANGELOG.md` or recreate `TODO.md` for active work.
