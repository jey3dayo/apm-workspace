---
name: git-worktree
description: Use when managing Git worktrees with `git wt` or `git worktree`, especially for branch isolation, `.worktrees/` layout, parallel work, cleaning up a worktree after its PR merges, or diagnosing worktree create/remove errors.
---

# Git Worktree Management

Create worktrees only with `git wt` (`git worktree add` is denied, including `--detach`). Use native `git worktree` only for cleanup, diagnosis, or recovery (`list` / `remove` / `prune` / `unlock` / `repair`). PR lifecycle and post-merge branch deletion safety belong to `git-branch-cleanup`.

## First Pass & Core Rules

1. Run `git wt` to inspect existing worktrees and active branches; check `git config --local wt.basedir ".worktrees"` if needed.
2. Keep default branch (`main` / `develop`) exclusively on the main checkout: never switch the main checkout to a feature branch and never check out the default branch in a linked worktree (unless repo `AGENTS.md` allows direct commits on default branch).
3. Workers with disjoint file sets may share a feature worktree; when edits may overlap or are unclear, isolate in a dedicated worktree.

## Common Operations

```bash
git wt                              # list (or --json)
git wt feature/my-task              # switch or create worktree + branch
git wt feature/my-task origin/main  # create from start-point
git wt -b feature/my-task my-task   # explicit branch + dir name
git wt -m old-name new-name         # rename (-M force)
git wt -d feature/my-task           # delete (-D force)
git worktree prune -v               # clean stale metadata after manual dir removal
./scripts/check-worktree-config.sh  # diagnose config
```

## Distribute Env Files After Creation

`wt.copy` runs only on new `git wt` creations. For `isolation: "worktree"` or existing worktrees, copy `.env` / `.env.local` / `.env.keys` (including nested) from the main checkout via:

```bash
scripts/copy-env-files.sh <worktree-path> [source-checkout-path]
```

For dotenvx repos, register `.env.keys` in `wt.copy` globally (`git config --global --add wt.copy ".env.keys"`).

## After the PR Merges

Update default branch only in the main checkout (never repurpose a linked worktree to default branch):

```bash
git -C <main-checkout> branch --show-current
git -C <main-checkout> rev-parse --abbrev-ref @{upstream}
git -C <main-checkout> pull --ff-only
```

Verify line 1 is the default branch and line 2 is its remote default branch before pulling; otherwise ask before switching. Clean up merged worktrees and branches via `git-branch-cleanup`.

## References

- `references/git-wt-and-config.md` — `git wt` flags and `wt.*` config keys (`basedir`, `copy`, `nocopy`, `symlink`, `hook`, `deletehook`)
- `references/workflows-and-troubleshooting.md` — parallel work patterns, error diagnosis, and recovery
