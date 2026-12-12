---
name: apm-usage
description: >-
  APM workspace checkout lane/path and `native:*` 再配布 for skill/agent/rule/MCP edits.
  apm.yml/apm.lock.yaml pins, `apmのバージョンあげて`,
  global MCP add/change/remove (~/.codex/config.toml, `codex mcp add`/`remove`),
  repo-local apm.yml creation/cleanup（「repo に apm.yml を置いて」
  「この repo におすすめ skill 入れて」「ローカルスキル整理」）, manual-skills/orphaned package
  triage. Skill wording → writing-for-agents.
---

# APM Usage

Route APM workspace edits by ownership first, then run the smallest matching task. Follow the authoring repository’s checkout and worktree policy in the root [AGENTS.md](https://github.com/jey3dayo/apm-workspace/blob/main/AGENTS.md#authoring-checkout-and-worktrees). `~/.apm` is consumer state only — never edit it except placing private skills under `~/.apm/skills/`.

## Ownership

| Path (relative to checkout)                                           | Owns / Rule                                                                                                    |
| --------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| `.apm/skills/**`                                                      | Workspace-only skills; maintain `.claude/skills/<id>` & `.agents/skills/<id>` symlinks (never edit bridges)    |
| `catalog/.apm/skills/**`                                              | Global personal skills (use `writing-for-agents` for new/migrated skills)                                      |
| `catalog/.apm/instructions/*`, `catalog/claude/rules/model-policy.md` | Shared global/scoped instructions & manual Claude rule                                                         |
| `catalog/.apm/agents/`, `catalog/agents/<target>/.apm/agents/`        | Shared / target-specific agents (production/approval/rejection agents omit `model:` per `orchestrator-worker`) |
| `optional-skills/<id>/**`                                             | Independently installable repo-scoped skills (no collection manifest; never add to root `apm.yml`)             |
| `manual-skills/.apm/skills/` + `upstreams/`                           | Upstream packaging-failure copies; promote to `catalog/.apm/skills/<id>/` once tuned                           |
| Root `apm.yml` + `apm.lock.yaml`                                      | External global deps & lock; edit/commit/push user-specified upstream checkout before bumping pin here         |
| `README.md`, `docs/`                                                  | Workspace prose only (no catalog restage unless `catalog/` changed)                                            |
| `apm_modules/`, `~/.claude/`, `~/.codex/`, `~/.agents/skills/`        | Cache/delivery surfaces — never hand-edit                                                                      |

## MCP Ownership Gate

Before any persistent MCP write:

1. Inspect root `apm.yml`, ownership rules, and rollout scripts; classify target as SSoT vs deployed output.
2. Edit the right owner and verify:
   - Global (`dependencies.mcp` in root `apm.yml`): the distribution procedure runs `--only apm` then `apm install -g --only mcp` (backs up host configs except `~/.cursor/mcp.json`; see [the distribution runbook](https://github.com/jey3dayo/apm-workspace/blob/main/docs/native-distribution.md)). Verify host configs match manifest including removals.
   - Repo-local (target repo `apm.yml`): stop after edit if manifest-only; else `apm install --mcp <name> ...` (add) or `apm install --only mcp` (change/remove). Verify MCP config + lock (`mcp_servers`, `mcp_configs`, `mcp_target_servers`), report transitive retention, and inspect tree even after failed install.
   - Host-local: `mise run setup:mcp:host`, verify via `codex mcp list` + one real tool call.
3. Diagnostics: temporary `codex -c` only. Never use `codex mcp add`/`remove` or hand-edit `~/.codex/config.toml` durably.

Placement rules, tool-by-signal table, and parallel-session browser constraints: `references/repo-local-mcp.md`. SaaS connector priority: `docs/saas-connectors.md`. Removals: `docs/package-decisions.md`.

## Skill Placement & Install Gate

Layer priority: Skill > Agent > Command > Rules/Steering > Docs.

Assign exactly one narrowest lane before creating/installing:

- `workspace-only` (`.apm/skills/<id>/`): APM workspace ops only.
- `repository-local` (target repo `apm.yml`): single-repo runtime/credentials/framework/browser/service.
- `optional` (`optional-skills/<id>/`): workspace-owned, selected repos install `jey3dayo/apm-workspace/optional-skills/<id>#main`.
- `global-catalog` (`catalog/.apm/skills/<id>/`) or `global-dependency` (root `apm.yml` + lock): cross-repo, credential/runtime-free, **publishable as written** (public repo: no colleague handles, internal names/URLs, or personal data; `scripts/lint-catalog-leaks.ts` catches known patterns only), expected reuse.
- `private` (`private-skills/.apm/skills/<id>/`): machine-local or unpublishable overlay (gitignored here, tracked privately; placed manually in `~/.apm/skills/`).
- `manual` (`manual-skills/.apm/skills/<id>/`): upstream packaging failures only.

Unclear lane: start `repository-local` in a named consumer repo (or record candidate without installing if none). Whenever touching a repo-local `apm.yml`, confirm `targets:` includes every active agent runtime (e.g. `targets: [codex]` skips `.claude/skills/` — add `claude`/`agent-skills`, re-run `apm install`, verify `.claude/skills/<id>`).

## Migration Gate

Moving `catalog/` content into a project repo activates every line as new there:

1. Copy on an isolated branch/worktree outside auto-loaded paths (`.claude/{agents,commands,skills}/` activate immediately).
2. Reconcile credentials/profiles, env/resource IDs, scripts, delegation targets, and referenced paths against destination SSoT.
3. Record `statement -> destination source path:line -> match / fixed / unverified` in the existing PR/report.
4. Require non-author review before activating production-touching items; leave `unverified` deactivated.
5. After acceptance, replace volatile restated values with references to destination skills/scripts.

## Task Selection & Routing

- Rollout: follow [the distribution runbook](https://github.com/jey3dayo/apm-workspace/blob/main/docs/native-distribution.md) §B (sole distribution procedure; legacy writers retired 2026-11-10 `0bcce09`). Include §B + deployed verification in plans unless local-only requested.
- Use `apm-deploy-verify --light` for docs-only or skill-only changes within the verifier’s supported paths. Run `mise run check` for broader changes and `mise run doctor` for diagnostics.
- Lock refresh (manual manifest edits, no pin bumps): `mise run upgrade:deps` per [the refresh sequence](references/rollout-fast-paths.md#sha-pin-bump-sequence-fast-path-5--fast-path-7).
- Reusable implementation judgments: encode as a `concern -> owner candidates -> caller rule` table in the closest `catalog/.apm/skills/<id>/` instead of creating a new skill.
- Manifest edits: `references/manifest-style.md`; arbitrary repo-local `apm.yml` scan/cleanup: `references/repo-manifest.md`; single optional skill from external bundle: `apm install <package-ref> --skill <id>`; non-APM `mise upgrade` / `minimum_release_age`: route to `mise` skill; missing repo-local MCP lane: record placement and track lane build separately.

## Self-Referencing Repo-Local Skills

A repo referencing its own `skills/*` resolves the **remote** ref, never the working tree: push before `apm install` (unpushed edits revert). SHA pins fail silently (`apm audit` shows no drift) unless the repo enforces `edit -> commit -> push -> bump pin -> apm install -> commit lockfile`; otherwise `#main` is safer.

## Guardrails

- Never duplicate a skill across lanes; never add `./packages/*` or the `optional-skills` root to root `apm.yml`.
- Never call a deployed skill orphaned solely because it is absent from `catalog/` or `optional-skills/`: name its supplier (lock, `apm_modules/**`, `private-skills`, `manual-skills`, bridge) and cross-check manifest, lock (retains retired skills), and deployed path.
- Manual `apm_modules/` cleanup: verify against manifest + lock and prove resolved absolute path stays inside `apm_modules/`. Ignore orphan lists from temporary compile runs.
- `apm audit --ci` & deployed-target grep caveats: `references/rollout-fast-paths.md`.
- `executables.allow`: approve in `apm.yml` (`<owner>/<repo>[/<path>]`; [distribution runbook](https://github.com/jey3dayo/apm-workspace/blob/main/docs/native-distribution.md)), never via interactive `y` (writes `config.json`).
- Prefer `mise` tasks; verify resolved binaries before changing global `mise` tools (`minimum_release_age` lags `mise latest`).
- Separate intended `apm.lock.yaml` diffs from unrelated unpinned drift and report drift; for `gist.github.com/...#<sha>`, verify lock (`owner/<gist-id>` is valid) and deployed target.
- Wrong upstream skill path: fix to real path and report successful install as primary result; omit unrelated residual deploy/orphan warnings unless affecting changed entry, provenance, or exit code.

## Fast Paths

1. Workspace-only skill: edit `.apm/skills/**` → run `apm-deploy-verify --light <id>` to confirm Markdown and symlinks.
2. Personal skill: edit `catalog/.apm/skills/**` → run `apm-deploy-verify --light <id>` → PR/merge → follow distribution procedure → run `apm-deploy-verify --light <id>` again for deployed comparison.
3. Optional skill: edit `optional-skills/<id>/**` → test `apm install jey3dayo/apm-workspace/optional-skills/<id>#main` in fixture repo (no global rollout) → verify.
4. Shared guidance: edit `catalog/**` → `mise run check` → PR/merge → follow distribution procedure.
5. Upstream refresh: run [the refresh sequence](references/rollout-fast-paths.md#sha-pin-bump-sequence-fast-path-5--fast-path-7) → review `git diff apm.lock.yaml` (incl. gist) → independent review with upstream compare (non-trivial even for 1-line bumps) → verify `resolved_commit` & deployed hash post-rollout.
6. Add package / MCP: assign lane (Install Gate; `global-catalog` → Fast Path 2) → repo-local: verify `targets:` + `apm install`, judge by `git status --short` + lock `deployed_files` (revert only newly written files on failure); global: edit root `apm.yml` + §B rollout.
7. Checked-out external dep: edit/verify/commit/push upstream → Fast Path 5 in checkout → check unrelated lock drift + verify deployed target → leave unrelated dirty files unstaged.
8. Promote manual skill: move `manual-skills/.apm/skills/<id>/` → `catalog/.apm/skills/<id>/`, note in `manual-skills/upstreams/**`, `mise run check` + §B, confirm single deployed copy.
9. Remove global external dep: clean `apm.lock.yaml` → delete `apm.yml` line → [refresh sequence](references/rollout-fast-paths.md#sha-pin-bump-sequence-fast-path-5--fast-path-7) → §B rollout → verify removal → record in `docs/package-decisions.md`. Never run `apm uninstall -g` on native HOME (`references/rollout-fast-paths.md`).
