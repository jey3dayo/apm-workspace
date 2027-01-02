# APM Task Coverage

## Contract & Source of Truth

- Path ownership (catalog, optional-skills, workspace-only skills, lockfiles, caches) lives in `catalog/.apm/skills/apm-usage/SKILL.md` and [`skill-inventory.md`](skill-inventory.md); this file covers task responsibilities only.
- The [native distribution runbook](native-distribution.md#実-home-を切り替える手順) defines the rollout stages, delivery targets, and rollback. `setup:mcp:host` and `setup:rex:host` also write to HOME.
- The bold-heading formatter helper is vendored at `scripts/replace-bold-headings.ts`.

## Public Tasks (`mise tasks`)

- **`mise run check`**: the sole read-only validation gate. Its composition is defined by [`[tasks.check]`](../mise.toml); see the hidden task **check components** below for component responsibilities.
- **`mise run format`**: formats Markdown (incl. bold-heading normalization), TOML, and YAML.
- **`mise run --skip-tools native:distribute`** requires a clean primary checkout on `main`, fast-forwards it from `origin/main`, then runs `native:sync` to overwrite managed HOME targets. `--rehearse-only` still fast-forwards `main` but skips HOME migration. See the [native distribution runbook](native-distribution.md#実-home-を切り替える手順).
- **`mise run --skip-tools native:sync`** performs a one-way sync from the pushed `main` commit to managed HOME targets, with backup, rehearsal, and post-distribution verification; it does not update `main`. See the [native distribution runbook](native-distribution.md#実-home-を切り替える手順).
- **`mise run sync:claude-profile-skills`**: links deployed Claude skills into existing local Claude profiles (`.claude-*`) without replacing local entries.
- **`mise run upgrade:deps`**: lists dependency holds and regenerates `apm.lock.yaml` via `apm lock` (`-- --dry-run` previews).

## Pin Bumps

- `mise.toml` tool pins: bump with `mise outdated --bump` / `mise upgrade --bump`, always excluding `pipx:apm-cli`; commit separately to `main`.
- `.github/workflows/actions.lock`: update the lock file; `actions-lock:verify` (in `check`) and `actions-lock:upstream` (CI) verify it.

## Catalog validation and distribution

[`validate:catalog`](../scripts/lib/catalog-validation.sh) checks paths that serve different purposes:

- **Distribution sources**: Native distribution uses skills from `catalog/.apm/skills/`, agents from `catalog/.apm/agents/` and `catalog/agents/<target>/.apm/agents/`, and instructions from `catalog/.apm/instructions/`. See the [native distribution runbook](native-distribution.md) for generated files and destinations.
- **Optional directories**: Validation allows `catalog/rules/` and `catalog/commands/` to be absent. Native distribution skips both directories. Rules generated from `catalog/.apm/instructions/` are separate from `catalog/rules/`.
- **Forbidden path**: Validation rejects the retired `catalog/AGENTS.md`, including symlinks. Edit `catalog/.apm/instructions/ai-collaboration.instructions.md` instead.

## Hidden Tasks (Directly Runnable)

- **`check` components**:
  - `format:check` (`format:{markdown,markdown:bold-headings,toml,yaml}:check`; write twins exist without `:check`).
  - `lint:yaml` (`yamllint`), `lint:actions` (`arbitre`), `actions-lock:verify` (offline `.github/workflows/actions.lock` coverage/syntax; online provenance is CI-only `actions-lock:upstream`).
  - `lint:frontmatter` (catalog + optional/manual lanes), `lint:catalog-leaks` (repo-specific leaks & unresolved agent refs in catalog).
  - `validate:workspace` (checkout scaffold, dependency holds, SHA pins vs. `apm.lock.yaml`), `validate:catalog` (catalog layout & required assets).
  - `test:sh` (full Bats suite; `APM_TEST_PARALLEL=0` forces serial execution as in CI).
- **Diagnostics & host setup**: `doctor` (`hide = true`) provides read-only diagnostics of the environment, dependencies, settings, distribution targets, and intake; it performs no automatic repair. This is read-only for an existing checkout: `ensure_workspace_repo` clones when the workspace directory is missing or empty. `bootstrap` / `setup:mcp:host` reconciles host-local MCP entries; `setup:rex:host` is one-time manual host setup.
- **Opt-in semantic lint** (not in `check` or CI): `jev:dry-run` (plans/prices without API key), `jev:check` (sends code to TypeSafe API; needs `TYPESAFE_API_KEY`).

## Naming rule re-measurement

See the [task naming and responsibilities convention](../catalog/.apm/skills/mise/SKILL.md#task-naming-and-responsibilities) for the rule; it is not repeated here.

- `check`, `format`, `format:check`, and `doctor` follow the convention; `format:check` is a hidden task.
- Neither `native:sync` nor `native:distribute` fits `<target>:sync`: `native` names the mechanism, not the target (this HOME). Both names stay for existing caller compatibility, and both descriptions state the sync direction and side effects.
- `sync:claude-profile-skills` uses `sync:<target>` order, but its description states the direction and effect, so its name stays.
- There is no `ci` task. CI (`.github/workflows/ci.yml`) runs `actions-lock:upstream` after `check`, so a CI-specific difference exists. It is recorded for gradual adoption; no `ci` task is added now.
