# Candidate Construction (`git-branch-cleanup`)

Read with `SKILL.md` during planning; `SKILL.md` safety contract always applies.

## 1. Validate Upstream & Fetch

- Include a local branch only if `%(upstream)` matches `refs/remotes/<selected-remote>/...` (matching `%(upstream:remotename)`) and `%(upstream:remoteref)` is one non-empty `refs/heads/<branch>`.
- `<remote-branch-name>` = exact byte-for-byte suffix after `refs/heads/` (preserve slashes; never normalize/decode). Reuse verbatim for `gh pr list --head` and remote deletion.
- Run `git -C <checkout> fetch --prune <remote>` per resolved remote (allowed in plan-only; failure → `SKIP`).

## 2. Single Remote-Head & PR Queries (Client-Side Matching)

- Once per remote (no branch arg): `git -C <checkout> ls-remote --heads <resolved-remote>`. Match full `refs/heads/<remote-branch-name>` client-side (multiple/malformed → `SKIP`). Resolve local SHA via `git -C <checkout> rev-parse <local-ref>`.
  - 1 row: authoritative remote SHA must equal local SHA (divergence → `SKIP`).
  - 0 rows: classify `remote-absent` (normal when repo auto-deletes head branches on merge). Still requires all other gates (same-repo merged PR SHA == local SHA), with no remote deletion command.
- Once per repo:
  ```bash
  gh pr list --repo <nameWithOwner> --state all --limit 1000 --json number,state,isDraft,headRefName,headRefOid,headRepositoryOwner,headRepository,mergedAt,url
  ```
  Keep `--json` value as one token on the same line. Query failure or count == 1000 (saturated) → `SKIP`. Match client-side on exact `headRefName == <remote-branch-name>`.

## 3. Per-Candidate Gates

1. Same-repo PR partition: same-repo iff `headRepositoryOwner.login == <base-owner>` AND `headRepository.nameWithOwner == <nameWithOwner>`. Record external/fork/unknown rows separately (number, state, owner, repo, SHA, count); they neither veto nor satisfy gating. Require ≥1 same-repo row, and every same-repo row must have `state == MERGED`, `isDraft == false`, and `headRefOid == local SHA` (and `== remote SHA` if `remote-present`). Never infer human ownership from actor/committer/branch name.
2. Name exclusions: exclude default branch, current branch, protected baseline (`branches?protected=true`), remote-only, and external-only branches.
3. All-page branch rules query (URL-encode `<remote-branch-name>` as one path segment exactly once):
   ```bash
   gh api --paginate --slurp "repos/<nameWithOwner>/rules/branches/<URL-encoded-branch>"
   ```
   Require command exit 0 (not trailing `jq` exit), outer value is array, every page is array, flatten one level; else `SKIP`. Every rule must carry non-empty `type` + ruleset identity (`ruleset_id`/`ruleset_source`; `enforcement` not required), else `SKIP`.
   - Judge by `type`, never array length: `deletion` or `non_fast_forward` → `protected` (combine fail-closed with `branches?protected=true`).
   - Proceed only if every remaining `type` is confirmed unrelated — `max_file_size`, `file_path_restriction` (<https://docs.github.com/en/rest/repos/rules>), or verified against primary docs in this run. Any unconfirmed `type` → `SKIP_UNSAFE`. Never query a nonexistent branch name to guess repo-wide rules.
4. Worktrees: exclude if any related worktree is main/current, `locked`/`prunable`, dirty (`status --porcelain=v1 --untracked-files=all`), or has open files/cwd (`lsof +D <path>`; query failure → `SKIP_UNSAFE`; ask user if running container/dev stack like `tilt`/`docker compose`). All related worktrees must be clean (never pick a safe subset).

## 4. Prune Preview & Evidence Object

Preview stale metadata with `git -C <checkout> worktree prune --dry-run --verbose` (each exact record = its own numbered prune action; failure → prune `SKIP`).

Record an evidence object per candidate/exclusion containing: local ref, `%(upstream)`, `%(upstream:remoteref)`, remote, repo, default/current/protected/rules results, actor, base owner, same-repo PRs, excluded external PR count & rows, local/remote/head SHAs, and worktree paths/statuses.
