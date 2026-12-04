# Plan Format (`git-branch-cleanup`)

Read with `SKILL.md` when presenting the Markdown plan.

## Required Tables

1. Proposed branch rows (numbered, stable IDs): columns `ID`, `local ref`, `upstream ref / remoteref / remote`, `local SHA`, `live remote SHA`, `same-repo PRs; excluded external rows`, `actor / owner / repository`, `linked worktrees`, `planned commands`, `force?`.
   - Every Git command includes `-C <checkout>` and exact refs, ordered: `worktree remove -- <path>` → `branch -d -- <local>` → `push <remote> --delete <remote-branch-name>`.
   - `remote-absent` rows put `remote-absent` in `live remote SHA` and omit `git push --delete`.
   - `force?`: `no; narrow -D fallback only` when squash/rebase fallback may apply (never general force).
2. Excluded rows: separate table with explicit reason (`remote-only`, `other-owner`, `OPEN`, `DRAFT`, `SHA mismatch`, `default`, `current`, `protected`, `dirty`, `locked`, `main worktree`, `ambiguous`).
3. Prune-action table: separate numbered table of exact `worktree prune --dry-run --verbose` records with planned command. Branch confirmation never confirms prune; prune requires separate confirmation of the complete preview set (partial set → `SKIP`).

## Confirmation & Deferred Questions

- Stop after presenting the plan. If proposed rows exist, ask one y/n question stating the exact count (e.g., `提案の 8 行（マージ済み・SHA 一致・clean）を削除しますか？ y/n`). If proposed is empty, ask no y/n.
- Do not ask about human-resolvable exclusions (`SHA mismatch`, no upstream, no same-repo PR) before that y/n. After execution, after `n`, or immediately when nothing was proposed, list them once with reason + suggested action. Answering that list resolves the cause only — it never authorizes deletion until a fresh plan passes and gets `y`.
