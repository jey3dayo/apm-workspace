---
name: mise
description: >-
  mise.toml task design (run vs depends DAG, [task_config].includes, global vs
  repo-local task placement), tool and npm:/pipx: version pinning, `mise upgrade`
  and minimum_release_age, and `mise bootstrap` / `[dotfiles]` / Brewfile
  migration. For APM workspace rollout use apm-usage.
---

# mise — Task Runner & Tool Configuration

Design, review, and fix `mise.toml` configurations: task dependency graphs, tool/package pinning, and declarative machine bootstrap.

## Mode & Overrides

Classify first and answer from that mode only:

1. Project-local repository mode (default): single root `mise.toml` for small/medium repos; split via `[task_config].includes` only when task families have clear owners (`references/tasks-and-layout.md`). Always read the repo's `AGENTS.md` and actual `mise.toml` first — existing task names, DAG semantics, and source-of-truth rules override generic defaults.
2. User-global / dotfiles mode (when mentioning `mise bootstrap`, `[dotfiles]`, `~/.config/mise`, or personal toolchains): split configs via `config.toml` (settings-only), `MISE_ENV` overlays, and `MISE_CONFIG_FILE` entrypoints. Treat `~/.config/mise/tasks/` as explicit opt-in for cross-repo visibility; keep dotfiles maintenance and credential-dependent or destructive tasks in a repo-local directory such as `local-tasks/` (split out only the safe subset if global exposure is needed).

## Core Task Rules

- `depends`: declarative prerequisites enabling parallel DAG execution; `run`: serial execution of what this task does. Never call `mise <task>` inside `run` strings — use `{ task = "x" }`.
- Aggregate tasks (`check`, `lint`) coordinate independent prerequisites with `depends`-only. Tasks that mutate the same files must run serially via `run = [{ task = "a" }, { task = "b" }]`.
- Mark internal DAG sub-tasks `hide = true` rather than inlining them into `run` (preserves parallelism while keeping `mise tasks` clean). Move >3 lines of shell logic into `scripts/` or `mise-tasks/` so TOML stays an interface.
- Keep routine aggregates (`update`, `check`, `ci`) non-destructive; put reset/clean/prune/deploy/restore behind explicitly named tasks.
- Section order: `[settings]` → `[env]` → `[tools]` → `[tasks]` (commands → aggregates → meta-tasks). Use lowercase-kebab-case with `description` on every task.

## Tool Pinning & Bootstrap

- Declare npm/Python CLIs in `[tools]` as `"npm:<pkg>"` / `"pipx:<pkg>"` (never `npm install -g` / `pip install --user`). Pin concrete versions in committed repo configs; add only tools actually invoked by tasks/setup.
- pnpm exception: pin only in `package.json` `packageManager`, omit pnpm from `[tools]`, and set `[settings] idiomatic_version_file_enable_tools = ["pnpm"]`. Never use `npm:pnpm` or corepack.
- Full pinning policy, pipx/age caveats, and macOS `.app` codesign troubleshooting: `references/tool-management.md`.
- `mise bootstrap` (`[bootstrap.packages]`, `[dotfiles]`, Brewfile migration, `packages prune` safety): `references/bootstrap.md`.

## Common Pitfalls & Review

- Nested `run = "mise a && mise b"` → `run = [{ task = "a" }, { task = "b" }]` (or `depends` if independent).
- `{ task = "build" }` at the start of `run` → move to `depends = ["build"]`.
- Verify DAG changes with `mise tasks ls` and `mise task deps <task>` without executing destructive DB/secret/deploy tasks.

## References

- `references/tasks-and-layout.md` — `[task_config].includes` for user-global and project-local task families, dotenvx `usage` args
- `references/tool-management.md` — version pinning, pnpm exception, `minimum_release_age`, macOS `._*` codesign fix
- `references/bootstrap.md` — `mise bootstrap` sections, CLI, `packages import`/`prune` safety, Brewfile migration
