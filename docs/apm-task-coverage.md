# APM Task Coverage

## Contract & Source of Truth

- Path ownership (catalog, optional-skills, workspace-only skills, lockfiles, caches) lives in `catalog/.apm/skills/apm-usage/SKILL.md` and [`skill-inventory.md`](skill-inventory.md); this file covers task responsibilities only.
- The [native distribution runbook](native-distribution.md#実-home-を切り替える手順) defines the rollout stages, delivery targets, and rollback. `setup:mcp:host` and `setup:rex:host` also write to HOME.
- The bold-heading formatter helper is vendored at `scripts/replace-bold-headings.ts`.

## Public Tasks (`mise tasks`)

- **`mise run check`**: sole read-only validation gate (`format:check`, `lint:yaml`, `lint:actions`, `actions-lock:verify`, `lint:frontmatter`, `lint:catalog-leaks`, `validate:workspace`, `validate:catalog`, `test:sh`).
- **`mise run format`**: formats Markdown (incl. bold-heading normalization), TOML, and YAML.
- **`mise run --skip-tools native:distribute`** fast-forwards the authoring checkout, runs `native:sync`, and reports the rollout checks and counts. `native:sync` also runs directly from an updated checkout.
- **`mise run upgrade:deps`**: lists dependency holds and regenerates `apm.lock.yaml` via `apm lock` (`-- --dry-run` previews).

## Catalog validation and distribution

[`validate:catalog`](../scripts/lib/catalog-validation.sh) checks paths that serve different purposes:

- **Distribution sources**: Native distribution uses skills from `catalog/.apm/skills/`, agents from `catalog/.apm/agents/` and `catalog/agents/<target>/.apm/agents/`, and instructions from `catalog/.apm/instructions/`. See the [native distribution runbook](native-distribution.md) for generated files and destinations.
- **Required placeholders**: `catalog/rules/` and `catalog/commands/` are empty and are not distributed. Validation fails if either directory is missing. Rules generated from `catalog/.apm/instructions/` are separate from `catalog/rules/`.
- **Forbidden path**: Validation rejects the retired `catalog/AGENTS.md`, including symlinks. Edit `catalog/.apm/instructions/ai-collaboration.instructions.md` instead.

## Hidden Tasks (Directly Runnable)

- **`check` components**:
  - `format:check` (`format:{markdown,markdown:bold-headings,toml,yaml}:check`; write twins exist without `:check`).
  - `lint:yaml` (`yamllint`), `lint:actions` (`jactionlint`), `actions-lock:verify` (offline `.github/workflows/actions.lock` coverage/syntax; online provenance is CI-only `actions-lock:upstream`).
  - `lint:frontmatter` (catalog + optional/manual lanes), `lint:catalog-leaks` (repo-specific leaks & unresolved agent refs in catalog).
  - `validate:workspace` (checkout scaffold, dependency holds, SHA pins vs. `apm.lock.yaml`), `validate:catalog` (catalog layout & required assets).
  - `test:sh` (full Bats suite; `APM_TEST_PARALLEL=0` forces serial execution as in CI).
- **Diagnostics & host setup**: `doctor` (workspace + intake diagnostics), `bootstrap` / `setup:mcp:host` (reconciles host-local MCP entries), `setup:rex:host` (one-time manual host setup).
- **Opt-in semantic lint** (not in `check` or CI): `jev:dry-run` (plans/prices without API key), `jev:check` (sends code to TypeSafe API; needs `TYPESAFE_API_KEY`).
