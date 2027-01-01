---
name: apm-usage
description: >-
  APM workspace checkout/lane, skill/agent/rule/MCP ownership, manifest pins,
  and `native:*` distribution（「apm のバージョンあげて」）. Global MCP add/change/remove
  without durable `codex mcp add`/`remove` or config edits; repo-local `apm.yml`
  setup/cleanup（「repo に apm.yml を置いて」「この repo におすすめ skill 入れて」
  「ローカルスキル整理」）; manual/orphaned packages. Skill wording → `writing-for-agents`.
---

# APM Usage

For checkout, worktrees, `~/.apm`, and validation, follow the authoring [AGENTS.md](https://github.com/jey3dayo/apm-workspace/blob/main/AGENTS.md#authoring-checkout-and-worktrees). Find the owner, then run the smallest matching task.

## Ownership

- `.apm/skills/**`: workspace-only skills; maintain `.claude/skills/<id>` and `.agents/skills/<id>` symlinks, never edit bridges.
- `catalog/.apm/skills/**`: global personal skills; use `writing-for-agents` for new/migrated skills.
- `catalog/.apm/instructions/*`, `catalog/claude/rules/model-policy.md`: shared instructions and manual Claude rule.
- `catalog/.apm/agents/`, `catalog/agents/<target>/.apm/agents/`: shared/target agents; production, approval, rejection agents omit `model:` per `orchestrator-worker`.
- `catalog/codex/agents/`: Codex native TOML agents copied to `~/.codex/agents/` by `sync:codex-agents`; `catalog/claude-skills/.apm/skills/**`: Claude-only skills.
- `optional-skills/<id>/**`: independently installable repo skills; no collection manifest and never add to root `apm.yml`.
- `manual-skills/.apm/skills/` + `upstreams/`: globally distributed copies with recorded provenance that cannot be installed directly from upstream as APM dependencies.
- Root `apm.yml` + `apm.lock.yaml`: external global dependencies (see [Fast Paths](#fast-paths) 5–7 and 9).
- `README.md`, `docs/`: workspace prose; not distributed.
- `apm_modules/`, `~/.claude/`, `~/.codex/`, `~/.agents/skills/`, `~/.cursor/`, `~/.gemini/config/`: cache/delivery; never hand-edit.

## MCP Ownership Gate

Before persistent MCP writes:

1. Inspect root `apm.yml`, ownership rules, and rollout scripts; classify source of truth vs deployed output.
2. Edit the owner and verify:
   - Global (`dependencies.mcp`): follow [the distribution runbook](https://github.com/jey3dayo/apm-workspace/blob/main/docs/native-distribution.md) §B, including B5a (`~/.cursor/mcp.json` has no backup); verify host configs match the manifest, including removals.
   - Repo-local (target `apm.yml`): for manifest-only changes, stop after editing; otherwise add via `apm install --mcp <name> ...`, change/remove via `apm install --only mcp`. Verify config and lock (`mcp_servers`, `mcp_configs`, `mcp_target_servers`), report transitive retention, and inspect the tree even after failure.
   - Host-local: run `mise run setup:mcp:host`; verify with `codex mcp list` and one real tool call.
   - T3-managed MCP (for example, Windows fastsh): follow [t3-stack](../t3-stack/SKILL.md#windows-の-fastsh-mcp).
3. Use temporary `codex -c` for diagnostics. Never durably run `codex mcp add`/`remove` or edit `~/.codex/config.toml`.

Placement rules, tool-by-signal table, and parallel-session browser constraints: `references/repo-local-mcp.md`. SaaS connector priority: `docs/saas-connectors.md`. Removals: `docs/package-decisions.md`.

## Skill Placement & Install Gate

Layer priority: Skill > Agent > Command > Rules/Steering > Docs. Assign one narrowest lane before creating/installing:

- `workspace-only` (`.apm/skills/<id>/`): APM workspace ops.
- `repository-local` (target repo `apm.yml`): one repo's runtime, credentials, framework, browser, or service.
- `optional` (`optional-skills/<id>/`): install selected repos from `jey3dayo/apm-workspace/optional-skills/<id>#main`.
- `global-catalog` (`catalog/.apm/skills/<id>/`) / `global-dependency` (root `apm.yml` + lock): cross-repo, credential/runtime-free, expected reuse, publishable as written. Public content must omit colleague handles, internal names/URLs, and personal data; `scripts/lint-catalog-leaks.ts` catches known patterns only.
- `private` (`private-skills/.apm/skills/<id>/`): machine-local/unpublishable overlay, gitignored here and tracked privately; place manually in `~/.apm/skills/`.
- `manual` (`manual-skills/.apm/skills/<id>/`): keep copies from broken packages, retired upstream skills, or articles here when adaptations preserve the original intent. Promote to `catalog/.apm/skills/<id>/` when maintaining custom requirements or operating procedures.

If unclear, start in a named consumer repo's `repository-local` lane; if none, record a candidate without installing. For repo-local `apm.yml`, confirm `targets:` includes every active runtime. For example, if the repo also uses Claude but `[codex]` omits it, add `claude`/`agent-skills`, rerun `apm install`, and verify `.claude/skills/<id>`.

## Migration Gate

Moving `catalog/` content into a project repo activates every line as new:

1. Copy on an isolated branch/worktree outside auto-loaded paths (`.claude/{agents,commands,skills}/` activate immediately).
2. Reconcile credentials/profiles, env/resource IDs, scripts, delegation targets, and paths with destination sources of truth.
3. In the existing PR/report, record `statement -> destination source path:line -> match / fixed / unverified`.
4. Require non-author review before activating production-touching items; keep `unverified` items inactive.
5. After acceptance, replace volatile restated values with destination skill/script references.

## Task Selection & Routing

- Rollout: [distribution runbook](https://github.com/jey3dayo/apm-workspace/blob/main/docs/native-distribution.md) §B is the sole procedure. Include §B and deployed verification in plans unless local-only.
- Lock refresh without pin bumps: `mise run upgrade:deps` per [refresh sequence](references/rollout-fast-paths.md#sha-pin-bump-sequence-fast-path-5--fast-path-7).
- Reusable implementation judgments: add a `concern -> owner candidates -> caller rule` table to the closest `catalog/.apm/skills/<id>/`, not a new skill.
- Manifest style: `references/manifest-style.md`; repo-local manifest scan/cleanup: `references/repo-manifest.md`; install one external optional skill: `apm install <package-ref> --skill <id>`; non-APM `mise upgrade` / `minimum_release_age`: `mise` skill; missing local MCP lane: record placement and track its build separately.

## Self-Referencing Repo-Local Skills

A repo's self-reference to `skills/*` resolves the **remote** ref: push before `apm install` or unpushed edits revert. SHA pins can fail silently (`apm audit` shows no drift); enforce `edit -> commit -> push -> bump pin -> apm install -> commit lockfile`, or use `#main`.

## Guardrails

- Never duplicate a skill across lanes or add `./packages/*` / `optional-skills` root to root `apm.yml`.
- Do not call a deployed skill orphaned because it is absent from `catalog/` or `optional-skills/`: identify supplier (lock, `apm_modules/**`, `private-skills`, `manual-skills`, bridge) and check manifest, lock (which can retain retired skills), and deployed path.
- Before manual `apm_modules/` cleanup, check manifest/lock and prove the resolved absolute path stays inside `apm_modules/`; ignore temporary-compile orphan lists.
- `apm audit --ci` and deployed-target grep caveats: `references/rollout-fast-paths.md`.
- Approve `executables.allow` in `apm.yml` as `<owner>/<repo>[/<path>]` per [runbook](https://github.com/jey3dayo/apm-workspace/blob/main/docs/native-distribution.md); never use interactive `y` (writes `config.json`).
- Prefer `mise` tasks; verify resolved binaries before changing global tools (`minimum_release_age` may lag `mise latest`).
- Separate intended lock diffs from unpinned drift and report drift. For `gist.github.com/...#<sha>`, verify lock (`owner/<gist-id>` is valid) and deployed target.
- Fix an incorrect upstream skill path to the real path; report install success as primary and unrelated deploy/orphan warnings only if they affect the changed entry, provenance, or exit code.

## Fast Paths

1. Workspace-only skill: edit `.apm/skills/**`; run `apm-deploy-verify --light <id>` for Markdown/symlinks.
2. Personal skill: edit `catalog/.apm/skills/**`; run `apm-deploy-verify --light <id>`, PR/merge, §B rollout, then verify distribution again.
3. Optional skill: edit `optional-skills/<id>/**`; test `apm install jey3dayo/apm-workspace/optional-skills/<id>#main` in a fixture repo (no global rollout), then verify.
4. Shared guidance: edit `catalog/**`; `mise run check`, PR/merge, then §B rollout. For `catalog/claude/rules/model-policy.md`, follow the [manual rule update procedure](https://github.com/jey3dayo/apm-workspace/blob/main/docs/native-distribution.md#ルールの更新) instead of §B.
5. Upstream refresh: follow the [refresh sequence](references/rollout-fast-paths.md#sha-pin-bump-sequence-fast-path-5--fast-path-7) including gist pins. Require independent review against upstream even for one-line bumps. After §B, verify `resolved_commit` and compare deployed file hashes with those at that commit.
6. Add package/MCP: assign a lane. Repo-local: verify `targets:` and `apm install` via `git status --short` plus lock `deployed_files`; on failure revert only newly written files. Global: edit root `apm.yml` and run §B. For external dependencies, verify deployed files as in step 5. `global-catalog` follows step 2.
7. Checked-out external dep: edit/verify/commit/push upstream; run step 5 in the APM authoring checkout; leave unrelated dirty files unstaged.
8. Promote manual skill: move `manual-skills/.apm/skills/<id>/` to `catalog/.apm/skills/<id>/`; note in `manual-skills/upstreams/**`, run `mise run check` + §B, and confirm one deployed copy.
9. Remove global dep: follow the removal steps in the [refresh sequence](references/rollout-fast-paths.md#sha-pin-bump-sequence-fast-path-5--fast-path-7), run §B, confirm deployed assets are gone, and record the decision in `docs/package-decisions.md`. Never run `apm uninstall -g` on native HOME (`references/rollout-fast-paths.md`).
