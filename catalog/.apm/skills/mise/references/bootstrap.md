# mise bootstrap — Declarative Machine Setup

One-command declarative setup (`settings.experimental = true` required; upgrade mise if `unknown field: bootstrap` appears). Declarative sections converge idempotently; `[tasks.bootstrap]` runs every time and must be kept idempotent.

## Sections & Order

Keys must be nested tables (`[bootstrap.packages]`, `[tasks.bootstrap]`; flat keys rejected). Execution order:

`[bootstrap.packages]` (with `[bootstrap.brew.taps]`) → `[bootstrap.repos]` → `[dotfiles]` → `[bootstrap.mise_shell_activate]` → `[bootstrap.macos.defaults]` → `[bootstrap.macos.launchd.agents]` → `[bootstrap.linux.systemd.units]` → `[bootstrap.user]` → `[tools]` → `[tasks.bootstrap]` → `[bootstrap.hooks.final]`.

Hooks run in the current env; invoke `[tools]` via `mise exec`. Put OS-specific sections in OS overlays (`config.macos.toml` via `MISE_ENV=macos`), not shared configs.

## Packages & CLI

- Backends: `apk`, `apt`, `dnf`, `pacman`, `brew`, `brew-cask` (native, no Homebrew required), `mas` (requires App Store sign-in). Pin via name suffix (`"brew:postgresql@17" = "latest"`).
- Key commands:
  - `mise bootstrap [--yes] [--dry-run] [--update] [--skip|--only <part>]` / `mise bootstrap status [--json] [--missing]`
  - `mise bootstrap packages apply|use|status|upgrade|import|prune`
  - `mise dotfiles add|apply|edit|status` (`--force-dotfiles` to override conflicts)
- import scope: Homebrew formulae only (no casks or `mas`).
- prune safety: opt-in, prefix-inventory based — removes _any_ linked brew formula outside declared configs (including manually installed ones). Always run `mise bootstrap packages prune --dry-run` first.
- Brewfile migration: run `packages import --dry-run` for formulae, hand-translate casks/`mas`, verify with `packages status --missing`, then retire the Brewfile.
