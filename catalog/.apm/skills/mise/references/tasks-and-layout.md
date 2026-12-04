# mise Tasks & Split Layout

Use `[task_config].includes` when splitting a large setup by responsibility — never split arbitrarily by file length. Keep `[tools]` in root or environment configs, not inside task files.

## User-Global / Dotfiles Layout (`~/.config/mise`)

- `config.toml`: settings, env, dotfiles only (no `[tools]`).
- `config.<env>.toml`: tool overlays selected by `MISE_ENV` (e.g., `shared,workstation`, `macos`).
- `entry.<profile>.toml`: environment entrypoints selected by `MISE_CONFIG_FILE`.
- `tasks/`: auto-loaded globally across every directory — reserve strictly for explicitly opt-in, cwd-independent (`dir` set), non-destructive commands.
- `local-tasks/*.toml`: dotfiles-repo checks and maintenance, loaded only via `~/.config/.mise.toml` `[task_config].includes`.

## Project-Local Task-Family Splitting

Keep `[settings]`, `[env]`, `[tools]`, primary lifecycle tasks (`dev`, `build`), common aggregates (`check`, `ci`), and `[task_config].includes` in root `mise.toml`. Split clear operational domains into `mise/<family>.toml` (`db`, `env`/`dotenvx`, `secrets`, `infra`/`terraform`, `deploy`, `tools`).

Included task files use top-level `["task:name"]` headers (not `[tasks."task:name"]`):

```toml
# mise/env.toml
["env:get:development"]
description = "Print one development environment value"
usage = 'arg "<key>" help="Environment variable name to print"'
run = 'pnpm dotenvx get "${usage_key?}" -f .env.development'
```

- Separate destructive in-place `decrypt` from read-only `decrypt --stdout` / `get <KEY>`; keep secret-printing tasks out of CI.
- Prefer `usage` variables over shell `"$@"` when passing positional arguments so mise does not append raw args unexpectedly.
- After splitting: verify with `mise tasks ls`, `mise task deps <entrypoint>`, and `rg` that moved tasks exist in exactly one include file.
