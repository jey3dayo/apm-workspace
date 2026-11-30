# Rollout Fast Paths — apm 0.31.0-specific procedures

Detailed procedures referenced by `SKILL.md` Fast Paths and Guardrails. The
first section follows `mise.toml` and `scripts/upgrade-deps.sh`. Later sections
record observations from apm 0.31.0 or 0.29.0; re-check them against the
installed version before relying on them.

## SHA-pin bump sequence (Fast Path 5 / Fast Path 7)

Use this lock regeneration and review sequence for Fast Path 9 removals too.

Read `docs/dependency-holds.txt` before bumping: a held dependency keeps its pin
(`check` fails otherwise), and a hold is released by deleting its line in the same
PR and recording the decision in the relevant part linked from
`docs/package-decisions.md`.

For a SHA pin, change the intended pin in `apm.yml` by hand. For branch or tag
tracking, retain or update the intended manifest ref. Then run
`mise run upgrade:deps` in the checkout to regenerate `apm.lock.yaml` with
`apm lock`. The task lists
holds but does not update pins or automatically enforce holds. Preview with
`mise run upgrade:deps -- --dry-run`, and run `mise run validate:workspace`
after regeneration to check holds and pin/lock consistency. For a removal, delete
the manifest entry before regenerating and verify its lock entry is removed.

Review `git diff apm.lock.yaml` for the intended `resolved_commit` and unrelated
changes before committing. Regeneration can also change version metadata without
moving commits; the unresolved behavior is tracked in `todo.txt`. Report
unrelated drift instead of including it silently.

The old `deploy:pins` and `upgrade` tasks were removed (last version: commit
`0bcce09`). On the native HOME, `apm install -g` operates on the
consumer `~/.apm`, not the checkout's lock; do not use `apm install -g` or
`apm update -g` as a substitute for this sequence.

`apm update` rewrites every declared SHA pin whose upstream has an annotated
semver tag to the highest such tag's commit, which can be older than the pinned
commit, and appends `# <tag>` to that line (observed on 0.31.0). A SHA-pinned
dependency therefore stays pinned by hand.

For a checked-out external dependency (Fast Path 7) that is SHA-pinned, bump
the pin in `apm.yml` to the pushed commit under the same constraint.

## Revision-pin failures on `apm update` (re-checked 0.31.0)

On 0.31.0, `apm update` revision-pin rewrite considers **annotated semver tags
only** (peeled `refs/tags/*^{}` from `git ls-remote`). Lightweight release tags
do not count, even when their commits are newer than every annotated tag.

When a SHA-pinned dependency's highest annotated tag points at an old package
layout, `apm update` can fail during integration — not only move the pin
backward. A typical symptom is `Invalid APM package … no apm.yml, SKILL.md,
hooks, or plugin structure` for a dependency that installs cleanly at HEAD.

Triage:

1. Run `apm update -g --dry-run` and note revision-pin rewrites (`ref: <sha> ->
<sha> (<tag>)`) for the failing package.
2. On the upstream repo, run `git ls-remote <url> 'refs/tags/*'` and check
   which semver tags have a matching `^{}` line (annotated). Compare that
   commit to the manifest SHA and to `main`.
3. If the annotated tag commit is stale but `main` (or a lightweight tag) has
   the intended `skills/` bundle, switch the manifest to branch tracking
   (`git:` + `ref: main`) so revision-pin rewrite no longer applies. Record the
   reason in the relevant part linked from `docs/package-decisions.md`. The lock still records
   `resolved_commit` at install time.
4. If the dependency must stay SHA-pinned, bump the pin by hand and use the
   dependency refresh sequence above instead of `apm update`.

Workspace precedent: `ibelick/ui-skills` (`docs/package-decisions-distribution-and-maintenance.md#ibelickui-skills-を-ref-main-で追跡2026-09-28`).

## `apm uninstall -g` side effects (Fast Path 9)

Record from the old path only. On the native HOME do not run `apm uninstall -g`:
it writes the consumer `~/.apm` and the real HOME, and the next native rollout
overrides it. Fast Path 9 hand-edits `apm.yml` in the checkout instead.

On the old path the uninstall re-integrated the remaining packages by itself.
On 0.31.0 it rewrote `apm.yml` (dropped the comment that followed the removed
entry, such as the next section header, and folded the gist URL) and deployed
the gist under its un-aliased hash name. Deploying undeclared sub-skills was
observed on 0.29.0 and not re-checked.

Some deployed skill directories also held a copy of the package's `.apm-pin`
cache marker, which the lock did not record. There `apm uninstall` removed the
tracked files, could not remove the directory, and aborted listing it
(`Uninstall could not remove tracked target files`, reproduced on 0.31.0),
leaving the package declared in `apm.yml` and the lock.

If someone already ran it on the native HOME, discard the consumer change by
rolling out with section B of `docs/native-distribution.md`.

## Guardrail details

- `apm audit --ci`: read a finding by its check name and by the absolute path
  it resolves to, never by its count. Run in the checkout (observed on 0.31.0 while the checkout was `~/.apm`; not re-checked
  elsewhere), it maps the workspace to the user deploy root, so `deployed-files-present` checks the
  real `~/.claude/...` and `~/.agents/...` paths. Every relative lock row is
  resolved against `$HOME`, so the missing list mixes three kinds: rows left
  by skills retired from the catalog or by the opted-out
  `~/.config/opencode/skills` face, stale files inside a live skill, and
  workspace rows (`.agents/skills/<bridge>`, `.apm/skills/...`) that exist
  under the checkout but not under `$HOME`. The target label does not tell them
  apart, so open each path under both `$HOME` and the checkout before treating
  it as a missing runtime file. Do not turn that into a standing rule that
  `apm audit --ci` may be ignored.
- grep wrapper: do not measure what is left on a deployed target with a
  search whose defaults honour `.gitignore` — deployed output is normally
  ignored, and the session's own `grep` may be such a wrapper (`type grep`).
  Sweep with `command grep -rIl <pattern> <root>` or
  `find -L <root> -type f -print0 | xargs -0 grep -Il <pattern>`, keep
  stderr, and open the matches before reporting a count.
