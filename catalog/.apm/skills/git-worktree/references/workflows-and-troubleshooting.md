# Worktree Workflows & Troubleshooting

## Parallel Work Patterns

- Feature isolation: `git wt feature/<slug> origin/main` keeps the main checkout clean on `main`.
- Concurrent agents / sessions: assign separate worktrees when file sets may overlap; pass full SHA as start-point when base stability matters.
- Quick review: create a worktree on the PR branch (`git wt review/pr-123 origin/<branch>`), inspect/test without disturbing current work, then delete with `git wt -d`.

## Troubleshooting

| Symptom                                                                    | Cause & Fix                                                                                                                                                        |
| -------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `fatal: '<branch>' is already used by worktree`                            | Another worktree holds that branch (often `main`). Run `git worktree list`, switch/remove the other worktree, never check out default branch in a linked worktree. |
| Stale entry after deleting folder manually                                 | Run `git worktree prune -v` (or `git worktree repair` if the checkout moved).                                                                                      |
| Cannot remove locked worktree                                              | Check `git worktree list --porcelain` for `locked`, confirm no process uses it (`lsof +D <path>`), then `git worktree unlock <path>` and remove.                   |
| `dotenvx` fails with missing key / `MISPAIRED_PRIVATE_KEY` in new worktree | Gitignored `.env.keys` was not copied. Run `scripts/copy-env-files.sh <worktree-path>` and add `.env.keys` to `wt.copy`.                                           |
| Worktree created in `.wt/` instead of `.worktrees/`                        | Set `git config --local wt.basedir ".worktrees"` and run `./scripts/check-worktree-config.sh`.                                                                     |
| `git wt -d` fails on untracked/dirty files                                 | Inspect `git -C <path> status --short` before using `-D`; never force-remove unreviewed work.                                                                      |
