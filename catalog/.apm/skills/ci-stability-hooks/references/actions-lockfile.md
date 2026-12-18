# GitHub Actions Workflow Lockfiles (`.github/workflows/actions.lock`)

GitHub Actions workflow lockfiles (GA 2026-10-28, github.com & GHEC; not GHES) record every direct and transitive action commit and enforce them at runtime. Lockfiles freeze execution — still review actions before locking.

## Pinning Style (Per Workflow / Reference)

- Onboarded workflow actions: prefer full version tags (`actions/checkout@v<major>.<minor>.<patch>`) with the commit in `actions.lock` and delete redundant version comments. Deliberate SHA exceptions stay in one table (reference, reason) enforced by an offline checker (`gh-actions-lock` 0.4.0 emits expected `sha-as-ref` warnings, exit 0; verify `gh api repos/<owner>/<repo>/tags` before writing "no tag exists").
- Where the lockfile does not reach (unonboarded workflows, cross-repo reusable workflows `jobs.<id>.uses: owner/repo/...`, GHES): keep 40-hex commit SHAs with version comments and keep the SHA-pin checker scoped to them. Container images also stay pinned by `@sha256:`.

## Setup & Tasks

Pin `gh-actions-lock` in `mise.toml` (bare platform release assets need `bin = "gh-actions-lock"` under `[tool_alias] gh-actions-lock = "github:github/gh-actions-lock"`). Never hand-edit `actions.lock`; expose:

```toml
[tasks."actions-lock:generate"]
run = ["gh-actions-lock --migrate-local-actions --no-interactive", "gh-actions-lock --verify"]

[tasks."actions-lock:verify"]
run = "gh-actions-lock --verify-local"
```

- Local `./` → `$/`: `--migrate-local-actions` rewrites same-repo composite actions to `$/` (always runs at the workflow's own commit, no `@ref`) so their remote actions can be locked. Check self-hosted runner support first. If a job checks out another ref or modifies the action path dynamically, use `--ignore-local-actions` and migrate safe references manually. Same-repo reusable workflow calls (`jobs.<id>.uses: ./.github/workflows/x.yml`) stay `./`.
- Before merging initial migration, compare each locked direct action `commit` against the old pinned SHA (or resolved moving tag via `gh api repos/<owner>/<repo>/commits/<tag> --jq .sha`, noting moving-tag proxies in the PR).

## CI & Hook Verification

```yaml
- name: Install gh-actions-lock
  env:
    GITHUB_TOKEN: ${{ github.token }}
  run: mise install gh-actions-lock
- name: Check actions.lock covers workflows
  run: mise run --skip-tools actions-lock:verify
```

- Always pass `--skip-tools` when mise was set up with `install: false` (otherwise `mise run` installs every `[tools]` entry).
- Keep this CI check even with runtime enforcement because GitHub ignores malformed lockfiles ([gh-actions-lock#125](https://github.com/github/gh-actions-lock/issues/125)).
- `--verify` vs `--verify-local` in CI: use `--verify` (with `GH_TOKEN: ${{ github.token }}`; GHEC data residency also needs `GH_ACTIONS_LOCK_GITHUB_COM_TOKEN`) when all locked actions are public/readable and no mutable partial tags (such as `@v<major>.<minor>`) remain; use `--verify-local` when private/internal cross-repo actions are referenced. `--verify-local` checks coverage/syntax only, so lockfile diffs must stay visible in code review (never mark `linguist-generated` or ignore in review bots).
- Include `.github/workflows/**` and `.github/actions/**` in any `on.<event>.paths` filter.

## Adoption Pitfalls & Rules

- Errors hidden in summary: read full output or `--json` (`findings`) — one `Pinned commit not in upstream history` makes all workflows report `Not pinned` / `Nothing was written`. Investigate via `git log -S <sha> -- .github/` and compare both directions (`compare/<old>...<new>` and `<new>...<old>`, watching the 250-commit / 300-file API cap) before explicitly re-pinning. Never use `--accept-moved` in automation.
- Run from the target checkout: a nested worktree can inherit an outer `mise.toml`; scripts assuming `.git` is a directory fail in worktrees. For lefthook, use `lefthook run pre-commit --file .github/workflows/actions.lock` (stage new files first for `{staged_files}`).
- Updaters & cooldown: enforce a 7-day release cooldown before bumping `uses:` tags; disable or pair tools that rewrite `uses:` back to SHAs (`update.githubActions`, `pinact`, Renovate digest pinning). Read release notes across major bumps for changed input defaults.
- Scarce runner / git quirks: check `gh api .../jobs?filter=latest` for unattached runners (`runner_name` empty, 0 steps); set explicit timeouts on long local CI runs; push new branches with `git push -u origin <branch>`.
