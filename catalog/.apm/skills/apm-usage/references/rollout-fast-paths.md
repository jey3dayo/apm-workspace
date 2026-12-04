# Rollout Fast Paths — Lock Refresh & APM Edge Cases

Detailed procedures referenced by `SKILL.md` Fast Paths and Guardrails. The refresh sequence follows `mise.toml` and `scripts/upgrade-deps.sh`; later sections record older APM (`0.29.0`–`0.31.0`) behaviors — re-verify against the installed version before relying on them.

## SHA-pin bump sequence (Fast Path 5 / Fast Path 7)

Also used for Fast Path 9 removals.

1. Check `docs/dependency-holds.txt`: never bump a held pin (`validate:workspace` fails). Release a hold by deleting its line in the same PR and recording the decision via `docs/package-decisions.md`.
2. Edit `apm.yml` by hand (update SHA pin, retain/update branch ref, or delete entry for removal).
3. Regenerate `apm.lock.yaml` with `mise run upgrade:deps` (preview via `-- --dry-run`), then run `mise run validate:workspace` to verify holds and pin/lock consistency.
4. Review `git diff apm.lock.yaml` for the intended `resolved_commit` and report any unrelated drift (metadata-only version churn is tracked in `todo.txt`).

Do not substitute `apm install -g` or `apm update -g` on the native HOME: they operate on consumer `~/.apm`, not the checkout's lock.

## Revision-pin failures on `apm update` (observed 0.31.0)

`apm update` rewrites SHA pins whose upstream has an **annotated** semver tag (`refs/tags/*^{}`) to the highest annotated tag (ignoring lightweight tags), which can move backward or fail integration if that tag predates the skill layout.

Triage: run `apm update -g --dry-run` and `git ls-remote <url> 'refs/tags/*'`. If the highest annotated tag is stale, either keep bumping the SHA pin by hand via the sequence above, or switch to branch tracking (`git:` + `ref: main`) and record the decision via `docs/package-decisions.md` (precedent: `ibelick/ui-skills`).

## `apm uninstall -g` side effects (Fast Path 9)

Never run `apm uninstall -g` on the native HOME: it mutates consumer `~/.apm` and the real HOME, and the next `native:sync` overrides it (discard accidental runs by running `native:sync`). On the legacy path (`0.29.0`–`0.31.0`), it also dropped comments after removed entries, folded gist URLs, and aborted on leftover `.apm-pin` cache markers.

## Guardrail details

- `apm audit --ci`: judge each finding by check name and resolved absolute path, never by raw count. Relative lock paths resolve against `$HOME`, mixing retired catalog rows, stale files, and checkout-only workspace rows (`.apm/skills/...`). Inspect each path under both `$HOME` and the checkout before acting, without ignoring the check wholesale.
- grep wrapper: deployed outputs are normally `.gitignore`d, so an ignore-aware `grep` wrapper (`type grep`) undercounts them. Sweep with `command grep -rIl <pattern> <root>` or `find -L <root> -type f -print0 | xargs -0 grep -Il <pattern>`, preserve stderr, and open matches before reporting counts.
