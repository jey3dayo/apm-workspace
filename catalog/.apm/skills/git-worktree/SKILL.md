---
name: git-worktree
description: >-
  Create worktrees only with `git wt`; manage branch isolation, `.worktrees/`,
  parallel work, and create/remove errors. Post-merge cleanup belongs to
  `git-branch-cleanup`.
---

# Git Worktree Management

Create worktrees only with `git wt` (`git worktree add` is denied, including `--detach`). Use native `git worktree` only for cleanup, diagnosis, or recovery (`list` / `remove` / `prune` / `unlock` / `repair`). PR lifecycle and post-merge branch deletion safety belong to `git-branch-cleanup`.

## First Pass & Core Rules

1. Run `git wt` to inspect existing worktrees and active branches; check `git config --local --get wt.basedir` if needed.
2. Keep default branch (`main` / `develop`) exclusively on the main checkout: never switch the main checkout to a feature branch and never check out the default branch in a linked worktree (unless repo `AGENTS.md` allows direct commits on default branch).
3. Workers with disjoint file sets may share a feature worktree; when edits may overlap or are unclear, isolate in a dedicated worktree.

## Common Operations

See [common `git wt` flags](references/git-wt-and-config.md#common-flags) for list, switch/create, rename, and delete syntax. After manual directory removal, run `git worktree prune -v`; diagnose config with `bash "$HOME/.agents/skills/git-worktree/scripts/check-worktree-config.sh"`.

`git worktree remove` refuses a locked worktree (`git worktree unlock <path>` first), one with uncommitted or untracked files, and one with initialized submodules (pass `--force` only after `git -C <path> status --short` is empty and submodule commits are pushed). `git branch -d` refuses a branch that a worktree has checked out; the error names the worktree to remove or switch first.

## Distribute Env Files After Creation

`wt.copy` runs only on new `git wt` creations. If it did not run (e.g. `isolation: "worktree"` or existing worktrees), copy `.env` / `.env.local` / `.env.keys` (including nested) from the main checkout. The script skips source-tracked files and can overwrite existing regular files:

```bash
"$HOME/.agents/skills/git-worktree/scripts/copy-env-files.sh" <worktree-path> [source-checkout-path]
```

For dotenvx repos, register `.env.keys` in `wt.copy` globally (`git config --global --add wt.copy ".env.keys"`).

## After the PR Merges

Update default branch only in the main checkout (never repurpose a linked worktree to default branch):

```bash
git -C <main-checkout> branch --show-current
git -C <main-checkout> rev-parse --abbrev-ref @{upstream}
git -C <main-checkout> pull --ff-only
```

Verify line 1 is the default branch and line 2 is its remote default branch before pulling; otherwise ask before switching. Clean up merged worktrees and branches via `git-branch-cleanup`. Syncing a worktree that checks out the PR base branch is handled by `pr-followup` §5「マージ後のローカル同期」.

## References

- `references/git-wt-and-config.md` — `git wt` flags and `wt.*` config keys (`basedir`, `copy`, `nocopy`, `symlink`, `hook`, `deletehook`)
- `references/workflows-and-troubleshooting.md` — parallel work patterns, error diagnosis, and recovery
