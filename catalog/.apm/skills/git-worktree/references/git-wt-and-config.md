# `git-wt` Commands & Configuration

`git-wt` reads Git config (`--local` for repo conventions, `--global` for user defaults); CLI flags override config for one invocation.

## `wt.*` Config Keys

- `wt.basedir` (default `.wt`): worktree base dir (`.worktrees` or `../{gitroot}-wt`).
- `wt.copy`: repeated `--add` gitignore-style patterns copied on creation. Prefer explicit patterns over `wt.copyignored true` (which copies `node_modules/`):
  ```bash
  git config --global --add wt.copy ".env.keys"
  git config --global --add wt.copy ".env.local"
  git config --global --add wt.copy ".env"
  ```
- `wt.nocopy`: patterns excluded from copying (overrides `wt.copy`).
- `wt.copyignored` / `wt.copyuntracked` / `wt.copymodified` (default `false`).
- `wt.symlink`: symlink matching top-level dirs (e.g. `node_modules/`; shared across worktrees).
- `wt.hook`: commands run in a newly created worktree (not on switching to existing).
- `wt.deletehook`: commands run before `git wt -d` deletes a worktree (note: `git-branch-cleanup` uses native `git worktree remove` to avoid triggering `wt.deletehook` and unintended branch deletion).

## Common Flags

- `git wt [--json]` — list worktrees.
- `git wt <name> [start-point]` — switch if exists, else create worktree + branch.
- `git wt -b <branch> <name> [start-point]` — separate branch name and directory name.
- `git wt --copy <pattern>` / `--nocopy <pattern>` — one-off copy overrides.
- `git wt -d <name>` — remove a clean worktree and delete its branch only if fully merged (check the output even on exit 0).
- `git wt -D <name>` — force-delete both the worktree and its branch.
- `git wt -m <old> <new>` / `-M` — move/rename worktree.
