---
name: mise
description: >-
  Design mise tasks/DAGs, `[task_config].includes`, and global/repo placement; pin tools and
  npm:/pipx: packages; manage upgrades/`minimum_release_age` and bootstrap/`[dotfiles]`/Brewfile
  migration. APM rollout belongs to `apm-usage`.
---

# mise — Task Runner & Tool Configuration

## Mode & Overrides

Classify first and answer for that mode only:

1. Project-local (default): small/medium repo uses one root `mise.toml`; split `[task_config].includes` only for task families with clear owners (`references/tasks-and-layout.md`). Read repo `AGENTS.md` and `mise.toml` first; existing names, DAG behavior, and source-of-truth rules win.
2. User-global/dotfiles: for `mise bootstrap`, `[dotfiles]`, `~/.config/mise`, or personal toolchains, use `config.toml` for settings, `MISE_ENV` overlays, and `MISE_CONFIG_FILE` entrypoints. `~/.config/mise/tasks/` is opt-in for cross-repo visibility. Keep dotfiles, credential-dependent, and destructive tasks repo-local (e.g. `local-tasks/`); split out only a safe subset when global visibility is needed.

## Core Task Rules

- `depends` declares parallel prerequisites; `run` serializes this task's work. Never call `mise <task>` in `run`; use `{ task = "x" }`.
- Aggregates (`check`, `lint`) use `depends` only for independent prerequisites. Serialize tasks that mutate the same files with `run = [{ task = "a" }, { task = "b" }]`.
- Mark internal DAG tasks `hide = true`. Move shell logic over 3 lines to `scripts/` or `mise-tasks/`.
- Keep routine aggregates (`update`, `check`, `ci`) non-destructive; name reset/clean/prune/deploy/restore tasks explicitly.
- Order sections `[settings]`, `[env]`, `[tools]`, `[tasks]` (commands, aggregates, meta-tasks). Use lowercase-kebab-case and describe every task.

## Task Naming and Responsibilities

- `check` is the standard read-only verification gate and is reproducible locally.
- `ci` reuses `check` and adds only CI-specific verification; it may be omitted when there is no difference.
- `format` writes formatting; its check-only task is `format:check`.
- `doctor` provides read-only diagnostics of the environment, dependencies, and settings; it does not auto-repair.
- `<target>:sync` applies state to an explicitly named target. State the sync direction and side effects in the task `description`.
- Apply this convention gradually to new or changed tasks and keep existing callers compatible; no bulk rename is required.

## Tool Pinning & Bootstrap

- Declare only task/setup CLIs in `[tools]` as `"npm:<pkg>"` / `"pipx:<pkg>"`; never use `npm install -g` or `pip install --user`. Pin concrete repo versions.
- pnpm exception: pin in `package.json` `packageManager`, omit from `[tools]`, set `[settings] idiomatic_version_file_enable_tools = ["pnpm"]`; never use `npm:pnpm` or corepack.

## Common Pitfalls & Review

- If `{ task = "build" }` starts `run`, move it to `depends = ["build"]`.
- Check DAG edits with `mise tasks ls` and `mise task deps <task>`; do not execute destructive DB/secret/deploy tasks for verification.

## References

- `references/tasks-and-layout.md` — task includes/placement and dotenvx `usage` arguments.
- `references/tool-management.md` — pins, pnpm exception, `minimum_release_age`, pipx/age, macOS `.app` `._*` codesign.
- `references/bootstrap.md` — `[bootstrap.packages]`, `[dotfiles]`, CLI, `packages import`/`prune` safety, Brewfile migration.
