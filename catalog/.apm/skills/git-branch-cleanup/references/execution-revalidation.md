# Execution Revalidation (`git-branch-cleanup`)

Parent session reads this only after the user confirms a plan with `y` (never read/run by planning subagent). Reuses the same-repo PR partition (step 3.1) and all-page rules query (step 3.3) from [candidate-construction.md](candidate-construction.md).

## Per-Row Live Revalidation Gate

Process confirmed rows one at a time. Immediately before deleting a row, independently re-resolve and verify against the confirmed row:

- `rev-parse --path-format=absolute --show-toplevel --git-common-dir`, repo, default branch, protected baseline, actor, base owner, current branch
- `%(upstream)`, `%(upstream:remoteref)`, remote mapping, local ref & SHA
- Fresh targeted `git -C <checkout> ls-remote --heads <resolved-remote> <validated-upstream:remoteref>` (re-confirm `remote-absent` if empty)
- Fresh all-page rules query (`gh api --paginate --slurp ...`)
- Fresh targeted PR query (keep `--json` as one token; count == 1000 → `SKIP`; apply same-repo partition; ≥1 same-repo row, all `MERGED` non-draft SHA-equal; fork rows recorded outside gating):
  ```bash
  gh pr list --repo <nameWithOwner> --state all --head <remote-branch-name> --limit 1000 --json number,state,isDraft,headRefName,headRefOid,headRepositoryOwner,headRepository,mergedAt,url
  ```
- Fresh `git -C <checkout> worktree list --porcelain` + cleanliness checks

Any change, new/OPEN/DRAFT same-repo PR, or unknown gating value → mark only that row `SKIP_CHANGED` or `SKIP_UNSAFE` (never silently update plan or reuse old SHA).

## Execution Order (Per Passing Row)

1. Linked worktrees: remove each clean linked worktree via native non-forced `git -C <checkout> worktree remove -- <exact-abs-path>` (or without `--` if unsupported). On any failure, stop the row (both branches preserved).
2. Post-worktree live re-check: repeat branch, remote, rules, and PR checks (incl. 1000-row cap). On change/unknown → `SKIP_CHANGED`/`SKIP_UNSAFE` (both branches preserved).
3. Local branch: run `git -C <checkout> branch -d -- <local-branch>`. Permit narrow fallback `branch -D -- <local-branch>` _only_ when `-d` fails solely on squash/rebase non-ancestry, the immediately preceding live evidence proves all same-repo PRs are `MERGED` non-draft SHA-equal (and remote SHA-equal if `remote-present`, or confirmed absent via fresh successful `ls-remote` if `remote-absent`), and the row was confirmed with `y`. On failure, report local `FAILED` (if `remote-present`, remote stays `PRESERVED` / `SKIP`).
4. Pre-remote check:
   - `remote-absent`: repeat rules, PR gate, and fresh `ls-remote`. If still absent → remote `NOT_REQUIRED` (done; never call missing remote `PRESERVED`). If query fails (`SKIP_UNSAFE`) or ref reappeared (`SKIP_CHANGED`), keep local reported as `DELETED` and do not delete the reappeared ref.
   - `remote-present`: re-resolve upstream remote, single push URL, authoritative remote SHA, rules, and PR gate comparing against the confirmed row SHA. On change/unknown → report local `DELETED` and remote `SKIP_CHANGED`/`SKIP_UNSAFE` (`PRESERVED`).
5. Remote branch (`remote-present` only): `git -C <checkout> push <remote> --delete <remote-branch-name>`. On failure, report local `DELETED`, remote `FAILED` (`PRESERVED`, recoverable).

Report each worktree, local, and remote outcome separately (`DELETED`, `NOT_REQUIRED`, `SKIP_CHANGED`, `SKIP_UNSAFE`, `SKIP`, `FAILED`, `PRESERVED`) with observed refs, SHAs, commands, and failure reasons; never collapse a row in a way that hides a completed local deletion.

## Prune Execution (Separate Confirmation Only)

Never prune just because branch rows were confirmed. Only if prune IDs were separately confirmed, re-run `git -C <checkout> worktree prune --dry-run --verbose` and require an exact full-set match (any diff → `SKIP`) before running non-forced `git -C <checkout> worktree prune --verbose`.
