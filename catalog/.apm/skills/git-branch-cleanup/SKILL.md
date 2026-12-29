---
name: git-branch-cleanup
description: >-
  Post-merge cleanup of merged local branches, matching upstreams, and clean
  linked worktrees. Delete only rows from the confirmed plan; skip remote-only,
  other-owner, or ambiguous branches.
---

# Git Branch Cleanup

Read `$git-worktree` before worktree operations; it owns `git wt` vs native syntax. This skill owns cleanup evidence, confirmation, safety, and deletion order. The first pass is plan-only (see Safety Contract).

## Delegate Planning to a Cheap Subagent

Planning is fail-closed and runs no destructive commands (only `git fetch --prune`), so delegate it to a cheap subagent (Claude Code: Agent tool with `model: haiku`), passing the absolute checkout path and this skill path. All Git commands must use `git -C <checkout> …` (never `cd`), and no `gh` command may infer the repo from cwd. The subagent runs "Resolve live context" through "Present the Markdown plan" and returns the proposed/exclusion/prune tables, evidence objects, and `git -C <checkout> rev-parse --path-format=absolute --show-toplevel --git-common-dir`. The parent re-runs `rev-parse` to verify identity (discard on mismatch), shows the plan, asks one y/n when proposed rows exist (skipped under standing approval, see Safety Contract), and runs live revalidation + execution itself. Keep `model:` out of frontmatter so confirmation stays with the parent.

## Safety Contract

- Confirmation: every invocation is `plan-only` until the user answers `y` to the plan just shown (one `y` covers all proposed rows; never covers exclusion/prune tables; stale plan `y` is invalid). When the user has standing approval (e.g. 「ブランチ片付けは基本 y」), show the plan and proceed without the per-plan y/n; it covers proposed rows only (never exclusion/prune tables) and live revalidation still runs before deletion.
- Candidate scope: local branch with one unambiguous upstream on a resolved remote (never remote-only). Base repo owner, same-repo PR head identity, base repo, local SHA, every matching same-repo PR head SHA, and remote SHA (if `remote-present`; `remote-absent` skips remote SHA and remote deletion) must all be known and agree. Record authenticated actor (`gh api user --jq .login`) separately from repo owner (do not require actor == org owner). Any unknown/divergent/ambiguous gating state is `SKIP`.
- Exclusions: default branch, current branch, protected branches, and any branch whose worktree is main, current, locked, dirty (`git -C <wt> status --porcelain=v1 --untracked-files=all`), unreadable, or active (`lsof +D` / ambiguous).
- PR partitioning: separate same-repo PRs from fork/other-repo PRs. Require >=1 same-repo PR, and every same-repo PR must be `MERGED`, non-draft, and SHA-equal (any `OPEN`/draft/closed-unmerged same-repo PR excludes the candidate). Fork rows neither veto nor satisfy the requirement.
- Worktree removal: clean linked worktrees only, using native non-forced `git -C <checkout> worktree remove -- <abs-path>` (or without `--` if Git rejects it; never `git wt -d`, never `--force`).
- Execution order: linked worktrees → local branch (`git branch -d`, or `-D` strictly for confirmed squash/rebase rows after live SHA + merged-PR revalidation) → remote branch (only for `remote-present`; keeping remote ref until local deletion finishes preserves mergedness evidence and recoverability).

## Resolve Live Context

Never assume `main`, `master`, or `origin`:

1. Identity & base remote: `git -C <checkout> rev-parse --path-format=absolute --show-toplevel --git-common-dir`. Pick base remote from unique `remote.<name>.gh-resolved=base` (`git config --get-regexp '^remote\..*\.gh-resolved$'`), else the sole remote, else any remote if all fetch URLs resolve via `gh repo view <url> --json nameWithOwner` to the same repo (otherwise suggest `gh repo set-default`). Resolve `nameWithOwner` and `defaultBranchRef.name` from its fetch URL (record `nameWithOwner`, never URL).
2. Actor: `gh api user --jq .login` (unavailable → `SKIP`).
3. Current branch: `git -C <checkout> symbolic-ref --quiet --short HEAD` (detached HEAD → no automatic candidates).
4. Remotes & branches: `git -C <checkout> for-each-ref --format='%(refname:short)%09%(upstream)%09%(upstream:remotename)%09%(upstream:remoteref)%09%(objectname)' refs/heads`. Verify each candidate remote's fetch URL and its single push URL (`remote get-url --push --all <remote>`) resolve to `nameWithOwner` (mismatch/multiple push URLs → `SKIP_UNSAFE` for `remote-present`).
5. Protected branches: `gh api --paginate "repos/<nameWithOwner>/branches?protected=true&per_page=100" --jq '.[].name'` (read failure → abort deletions).
6. Worktrees: `git -C <checkout> worktree list --porcelain` (first record is main only when non-bare) + cleanliness via `status --porcelain=v1 --untracked-files=all` (unreadable → `SKIP`).

## References & Script Policy

- Candidate construction & evidence objects: [references/candidate-construction.md](references/candidate-construction.md) (required during planning).
- Plan tables & y/n prompt: [references/plan-format.md](references/plan-format.md) (required during planning).
- Live revalidation & execution (parent only, after `y`): [references/execution-revalidation.md](references/execution-revalidation.md).
- Intentionally no `scripts/plan-cleanup.ts`: direct `git` / `gh` commands keep evidence tied to live state.
