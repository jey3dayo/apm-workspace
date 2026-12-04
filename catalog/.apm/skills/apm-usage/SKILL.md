---
name: apm-usage
description: >-
  Owner router for the APM workspace checkout: which lane and path own a skill,
  agent, rule or MCP change, and how it is rolled out (native `native:*`
  rollout, 再配布). Covers apm.yml / apm.lock.yaml pins, `apmのバージョンあげて`,
  global MCP add/change/remove including ~/.codex/config.toml and `codex mcp
  add`/`remove`, repo-local apm.yml creation/cleanup（「repo に apm.yml を置いて」
  「この repo におすすめ skill 入れて」「ローカルスキル整理」）, and manual-skills /
  orphaned package triage. Skill wording itself: writing-for-agents.
---

# APM Usage

Route work in the APM workspace by ownership first, then run the smallest task matching the intent. Every edit happens in the authoring checkout (`~/src/github.com/jey3dayo/apm-workspace`; "the checkout"). On the native HOME, `~/.apm` holds only consumer state and is never an editing surface (except placing private skills under `~/.apm/skills/`).

## Ownership

Paths are relative to the checkout.

- `.apm/skills/**`: workspace-only skills. Maintain `.claude/skills/<id>` and `.agents/skills/<id>` symlink bridges; never edit through the bridges.
- `catalog/.apm/skills/**`: global personal skills (use `writing-for-agents` for new/migrated skills).
- `catalog/.apm/instructions/ai-collaboration.instructions.md` (global guide), `catalog/.apm/instructions/claude-md-design.instructions.md` (scoped rule), `catalog/claude/rules/model-policy.md` (manual Claude-only rule). Shared agents: `catalog/.apm/agents/`; target-specific agents: `catalog/agents/<target>/.apm/agents/` (follow `orchestrator-worker` model-assignment rules: agents driving production change, approval, or rejection omit `model:` to inherit the parent).
- `optional-skills/<id>/**`: independently installable repo-scoped skills (collection root has no manifest; never add to root `apm.yml`).
- `manual-skills/.apm/skills/**` + `manual-skills/upstreams/**`: upstream skills that fail the normal managed lane (symlinks, packaging quirks, missing files, incompatible layout). Promote to `catalog/.apm/skills/<id>/` once tuned over time.
- Root `apm.yml` + `apm.lock.yaml`: external global dependencies and accepted resolutions. For a user-specified upstream checkout, edit/commit/push upstream first, then bump the pin here.
- `README.md`, `llms.txt`, `docs/**`: workspace prose only (do not restage catalog unless `catalog/**` changed).
- `apm_modules/` and deployed targets (`~/.claude/`, `~/.codex/`, `~/.agents/skills/`): generated/cache state — never hand-edit.

## MCP Ownership Gate

Before any persistent MCP write:

1. Inspect root `apm.yml`, ownership rules, and rollout scripts, and classify the target path as source of truth vs. deployed output.
2. Apply to the right owner and verify delivery:
   - Root native (global): edit `dependencies.mcp` in root `apm.yml`. `native:sync` installs skills with `--only apm` first, then its MCP stage runs `apm install -g --only mcp` (backing up host configs except `~/.cursor/mcp.json`; see `docs/native-distribution.md`). Verify host configs match the manifest, including removals.
   - Repository-local: edit the target repo's `apm.yml`. Stop after the edit for manifest-only requests; otherwise run `apm install --mcp <name> ...` (add) or `apm install --only mcp` (change/remove). Verify target MCP config and lock fields (`mcp_servers`, `mcp_configs`, `mcp_target_servers`) — report transitive retention on removal and always inspect the tree even after a failed install.
   - Host-local: run `mise run setup:mcp:host`, then verify via `codex mcp list` and one real tool call.
3. For diagnostics, use a temporary `codex -c` override. Never use `codex mcp add`/`remove` or hand-edit `~/.codex/config.toml` as a durable change.

Placement rules (global foundations vs. repo-local runtime/browser/credential MCPs, tool-by-signal table, exception docs, and parallel-session browser constraints) live in `references/repo-local-mcp.md`. SaaS connector priority lives in `docs/saas-connectors.md`; record removal decisions via `docs/package-decisions.md`.

## Skill Placement

Choose the highest applicable layer for new knowledge: **Skill** (reusable procedure) > **Agent** (automated task) > **Command** (manual user trigger) > **Rules/Steering** (repo-specific rules) > **llms.txt** (short agent index) > **Docs** (minimal fallback).

Name the narrowest lane before creating or installing a skill:

- `workspace-only` (`.apm/skills/<id>/`): APM workspace operations only; delivered via local symlink bridges.
- `repository-local` (target repo's `apm.yml`): tied to one repo's runtime, credentials, framework, browser session, or service; installed via `apm install <ref>` there.
- `optional` (`optional-skills/<id>/`): workspace-owned, used by selected repos via `jey3dayo/apm-workspace/optional-skills/<id>#main`.
- `global-catalog` (`catalog/.apm/skills/<id>/`): personal cross-repo workflow owned here; global rollout.
- `global-dependency` (root `apm.yml` + `apm.lock.yaml`): external cross-repo foundation; global rollout via `native:sync`.
- `private` (`private-skills/.apm/skills/<id>/`): machine-local or unpublishable overlay (gitignored here, tracked in private repo); placed manually under consumer `~/.apm/skills/`.
- `manual` (`manual-skills/.apm/skills/<id>/`): upstream packaging failure; rolled out via `manual-skills` package.

## Install Gate

Assign exactly one lane before installing:

1. `workspace-only` for APM workspace operations; `repository-local` for single-repo runtime/credentials/framework/browser; `optional` for workspace-owned skills needed by selected repos.
2. `global-catalog` or `global-dependency` only when useful across unrelated repos, free of repo-specific credentials/runtime, **publishable as written** (public repo: no colleague handles, internal names/URLs, or personal data), and expected to be reused.
3. `private` for machine-local work or anything failing the publishable test (`scripts/lint-catalog-leaks.ts` catches only known patterns — decide before writing). `manual` only for upstream packaging failures.
4. When the lane is unclear, start `repository-local` in a named consumer repo and promote after real use; if no consumer repo exists, record the candidate without installing.
5. Whenever touching a `repository-local` `apm.yml`, verify `targets:` includes every agent runtime actually used in that repo (e.g., a `targets: [codex]`-only manifest silently skips `.claude/skills/`; add `claude` / `agent-skills` as needed, re-run `apm install`, and verify `.claude/skills/<id>`).

## Migration Gate

Moving content out of `catalog/` into a project repository activates every line as new at the destination. Verify the contract before activation:

1. Copy into an isolated branch/worktree outside auto-loaded paths (`.claude/{agents,commands,skills}/` activate immediately on copy).
2. Reconcile the contract surface against destination sources of truth: credentials/profiles, environment/resource IDs, executable scripts, delegation targets, and referenced paths.
3. Record `statement -> destination source path:line -> match / fixed / unverified` in the existing PR or report (no new ledger).
4. Require a non-author reviewer before activating anything touching production operations; leave `unverified` items deactivated.
5. After acceptance, replace volatile restated values with references to the destination repo's own skills/scripts.

## Task Selection

- Rollout: `mise run native:sync` is the sole rollout task on the native HOME (`~/.apm/apm.yml` starts with `# Rendered by scripts/native.sh`). Legacy writer tasks were retired on 2026-11-10 (`0bcce09`). See `docs/native-distribution.md` section B for stages and rollback.
- Validation: `mise run check` (format, linters, offline actions-lock, workspace/catalog validation, Bats suite). Run before rollout.
- Diagnostics: hidden `mise run doctor` (read-only workspace, deployed state, intake inbox).
- Lock refresh: `mise run upgrade:deps` regenerates `apm.lock.yaml` after manual manifest edits (does not bump pins). Follow [the refresh sequence](references/rollout-fast-paths.md#sha-pin-bump-sequence-fast-path-5--fast-path-7).
- Include section B rollout and deployed-target verification in plans for workspace skill/guidance/dependency changes unless local-only was requested.

## Routing

- Reusable implementation judgment from real work (e.g., "DB access belongs in repositories"): encode as a `concern -> owner candidates -> caller rule` table in the closest existing personal skill under `catalog/.apm/skills/<id>/` rather than creating a new skill by default.
- Dependency selection / manifest edits: follow `references/manifest-style.md`.
- Scanning an arbitrary repo to create/update/clean its repo-local `apm.yml`: read `references/repo-manifest.md`.
- Selecting an optional skill from an external bundle: keep upstream as source of truth and install via `apm install <package-ref> --skill <id>`.
- Non-APM `mise upgrade` / `minimum_release_age` questions: route to the `mise` skill unless the pinned `apm` source, manifest, lockfile, or rollout task is the subject.
- Missing repo-local MCP distribution lane: record placement guidance and treat building the lane as a separate workspace-mechanics task.

## Self-Referencing Repo-Local Skills

A repo declaring its own `skills/*` in `apm.yml` resolves the **remote** ref, never the working tree:

- Unpushed source: `apm install` before pushing reverts deployed copies; push first, then install.
- Stale SHA pin (silent failure): once pinned to a SHA, local edits never deploy and `apm audit` reports no drift. Use a SHA pin only when the repo's change flow enforces `edit -> commit -> push -> bump pin -> apm install -> commit lockfile`; otherwise `#main` (noisy unpinned warning, never silent) is safer.

## Guardrails

- Never duplicate a skill across lanes (`catalog`, `manual-skills`, `optional-skills`, `.apm/skills`, external dependency); keep one source of truth. Never add local `./packages/*` or the `optional-skills` collection root to root `apm.yml`.
- Never mark a deployed skill orphaned solely because it is absent from `catalog/` or `optional-skills/`. Name its supplier (lock record, `apm_modules/**`, `private-skills`, `manual-skills`, workspace bridge) and cross-check manifest, lock owner/scope/target, and deployed path (the lock retains retired skills).
- For manual `apm_modules/` cleanup: compare against both manifest and lock, and delete only after proving the resolved absolute path stays inside `apm_modules/`. Ignore orphan lists from temporary compile runs.
- `apm audit --ci` and deployed-target grep caveats: see `references/rollout-fast-paths.md`.
- `executables.allow`: approve in `apm.yml` (short key `<owner>/<repo>[/<path>]`; see `docs/native-distribution.md`), not by answering `y` to `Trust <package>? [y/N]` (which writes `config.json` and can diverge from manifest policy).
- Prefer `mise` tasks over ad hoc scripts. Verify resolved binary paths before changing user-global `mise` tools (`mise latest` can lag due to `minimum_release_age`).
- Separate intended `apm.lock.yaml` changes from unrelated unpinned drift before committing; report unrelated drift. For `gist.github.com/...#<sha>`, verify the regenerated lock record (shortened `owner/<gist-id>` is valid) and deployed target.
- If an upstream skill path is wrong, fix it to the real path and treat the successful install as the main result. Omit unrelated residual deploy/orphan warnings from final reports unless they affect the changed skill, manifest/lock entry, provenance, or exit code.

## Fast Paths

1. **Workspace-only skill**: edit `.apm/skills/**` → confirm `.claude/skills/<id>` and `.agents/skills/<id>` symlinks → `mise run check`.
2. **Personal skill**: edit `catalog/.apm/skills/**` → `mise run check` → PR/merge → `mise run native:sync` → verify `~/.agents/skills/<id>/`.
3. **Optional skill**: edit `optional-skills/<id>/**` → test `apm install jey3dayo/apm-workspace/optional-skills/<id>#main` in a fixture repo (no global rollout) → verify installed skill.
4. **Shared guidance**: edit `catalog/**` → `mise run check` → PR/merge → `mise run native:sync`.
5. Upstream refresh: follow [the refresh sequence](references/rollout-fast-paths.md#sha-pin-bump-sequence-fast-path-5--fast-path-7) → review `git diff apm.lock.yaml` (and gist records if present) → independent review with upstream commit compare (non-trivial even for 1-line pin bumps) → verify target `resolved_commit` and deployed file hash after rollout.
6. Add package or MCP: assign lane per Install Gate (`global-catalog` uses Fast Path 2) → for repo-local, check `targets:` and run `apm install` in target repo; for global, edit root `apm.yml` and roll out via section B → judge repo-local installs by `git status --short` and `deployed_files` in `apm.lock.yaml` (not exit code alone; revert only files written by this install on failure).
7. Checked-out external dependency: edit/verify/commit/push upstream → run Fast Path 5 refresh sequence in checkout → check for unrelated lock drift and verify deployed target → leave unrelated dirty files unstaged.
8. **Promote manual skill**: move `manual-skills/.apm/skills/<id>/` → `catalog/.apm/skills/<id>/`, note migration in `manual-skills/upstreams/**`, run `mise run check` + section B, confirm a single deployed copy.
9. Remove global external dependency: confirm clean `apm.lock.yaml`, delete `apm.yml` line, run [the refresh sequence](references/rollout-fast-paths.md#sha-pin-bump-sequence-fast-path-5--fast-path-7), roll out via section B, confirm removal from targets, record decision via `docs/package-decisions.md`. Never run `apm uninstall -g` on native HOME (`references/rollout-fast-paths.md`).
