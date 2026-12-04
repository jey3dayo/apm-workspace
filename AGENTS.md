# APM Workspace Guide

The authoring checkout (`~/src/github.com/jey3dayo/apm-workspace`; "the checkout") is the operational SSoT. Keep authoring inputs, generated targets, and caches separate; never infer ownership from deployed copies. On the native HOME, `~/.apm` holds only APM consumer state — never edit it except placing private skills under `~/.apm/skills/`.

## Ownership

| Asset                                    | Source of truth                                               | Rule                                                                                                                                                         |
| ---------------------------------------- | ------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Global personal skills & shared guidance | `catalog/**`                                                  | Edit skills in `catalog/.apm/skills/<id>/`; see [agent placement guide](docs/agents-provenance.md) for agents.                                               |
| Repository-scoped skills                 | `optional-skills/<id>/**`                                     | Consuming repo installs direct ref; never add to root `apm.yml`.                                                                                             |
| Workspace-only skills                    | `.apm/skills/**`                                              | Maintain child symlinks in `.claude/skills/` and `.agents/skills/`; edit neither bridge.                                                                     |
| Private local overrides                  | `private-skills/.apm/skills/**`                               | Gitignored here, tracked privately. Place manually under `~/.apm/skills/` (sole allowed `~/.apm` edit; `docs/native-distribution.md` "native と手動の境界"). |
| Managed external skills & global MCP     | `apm.yml` + `apm.lock.yaml`                                   | Manifest declares dependencies; lock records accepted resolution.                                                                                            |
| Manual upstream copies                   | `manual-skills/.apm/skills/**` + `manual-skills/upstreams/**` | Only when managed lane cannot package/deploy upstream.                                                                                                       |
| Host-local MCP                           | `mise.toml` + `scripts/apm-workspace.sh`                      | Reconcile via `mise bootstrap`; never edit runtime config.                                                                                                   |
| Cursor user-scope MCP                    | root `apm.yml` `dependencies.mcp`                             | `native:sync` writes `~/.cursor/mcp.json` and removes servers that leave the manifest; never hand-edit.                                                      |
| Decision records & task ownership        | `docs/package-decisions.md`, `docs/apm-task-coverage.md`      | Use decision index to record external dependency adds/removals.                                                                                              |

`apm_modules/`, `~/.claude/`, `~/.codex/`, and `~/.agents/skills/` are cache/delivery surfaces — regenerate rather than editing. `apm compile -g` writes `~/.codex/AGENTS.md`, `~/.cursor/AGENTS.md`, and `~/.gemini/config/AGENTS.md` (Antigravity). `apm install -g` deploys `~/.claude/rules/ai-collaboration.md`. Legacy root copies are documented in `docs/native-distribution.md` known issues.

## Task Tracking

- Unfinished work: `todo.txt` (`TODO_FILE=todo.txt tuxedo`); completed internal tasks: `done.txt`.
- Decision history: indexed by `docs/package-decisions.md`. Code history: git log. Local plans: gitignored `plans/`.
- Do not introduce `CHANGELOG.md` or recreate `TODO.md` for active work.
- Lane inventory: [`docs/skill-inventory.md`](docs/skill-inventory.md); placement rules: Install Gate in `catalog/.apm/skills/apm-usage/SKILL.md`.

## Rollout and Verification

Real HOME is native (`~/.apm/apm.yml` starts with `# Rendered by scripts/native.sh`); see `docs/native-distribution.md` section B for manual steps, HTTPS, and rollback.

| Intent     | Command                | Constraint                                                           |
| ---------- | ---------------------- | -------------------------------------------------------------------- |
| Rollout    | `mise run native:sync` | Runs backup + rehearsal before writing HOME.                         |
| Validation | `mise run check`       | Validation only; never rolls out or fetches external deps.           |
| Inspection | `mise run doctor`      | Hidden read-only diagnostics for workspace state and intake reports. |

PRs touching `apm.yml` or `apm.lock.yaml` also run CI `dependency-install` (`scripts/probe-dependency-install.sh manifest`) in a throwaway HOME.

### Shipping Flow

1. Feature branch → run `apm-deploy-verify` passing changed skill names explicitly (both before push and after rollout, since clean trees cannot infer from `git status`) → push & open PR (`full-stop`) → watch CI. Merge only when asked.
2. Exception: weekly/manual external-pin bump commits `apm.yml` / `apm.lock.yaml` directly to `main` and runs `native:sync` when all gates pass (stop and report on failure).
3. Post-merge: update `main` in the checkout itself (never in a linked worktree; clean up via `git-branch-cleanup`), run `mise run native:sync`, then re-run `apm-deploy-verify` for distribution match.
4. Always run full gate before external sharing (`git diff --check` before commits). Verify Codex skill rollout via `~/.agents/skills/<id>/SKILL.md` and workspace-only symlinks resolving to `.apm/skills/<id>/SKILL.md`. Windows is out of scope.

## Editing Rules & Recovery

- Active `apm` source changes: update both checkout `mise.toml` and `~/.config/mise/config.dev.toml`.
- MCP placement: pass MCP Ownership Gate in `catalog/.apm/skills/apm-usage/SKILL.md`.
- Holds: read `docs/dependency-holds.txt` before bumping external deps (`validate:workspace` fails on held bumps). Release a hold by deleting its line in the same PR and recording the decision via `docs/package-decisions.md`.
- Model IDs: never hard-code versioned model IDs outside `catalog/.apm/skills/orchestrator-worker/references/models.md` (short aliases like `model: sonnet` in config values are allowed).
- Cache recovery: if deployed `SKILL.md` is tiny/placeholder/drifted, compare source/cache/target first, run `mise run native:sync` (sets APM cache aside; manual `apm_modules/` deletion rules live in `apm-usage` Guardrails), verify deployed content, then run `mise run check`.
- Review focus (workspace mechanics): verify command semantics, verification-only `check`, native rollout order in `docs/native-distribution.md`, and intentional lockfile changes.
