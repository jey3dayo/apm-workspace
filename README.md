# apm-workspace

Operational authoring checkout (`~/src/github.com/jey3dayo/apm-workspace`) for the global APM skill rollout (`apm` pinned in `mise.toml`). See [`AGENTS.md`](AGENTS.md#authoring-checkout-and-worktrees) for checkout and worktree policy. Never edit `~/.apm` (consumer state; sole exception: placing private skills under `~/.apm/skills/`), `apm_modules/`, or deployed targets (`~/.claude/`, `~/.codex/`, `~/.agents/skills/`).

## Documentation Map

- [`AGENTS.md`](AGENTS.md): checkout SSoT, rollout and verification entry points, task tracking (primary contract).
- [`todo.txt`](todo.txt) / [`done.txt`](done.txt): open tasks (tuxedo) and completed archive.
- [`docs/native-distribution.md`](docs/native-distribution.md): distribution procedure, manual boundaries, and rollback.
- [`docs/dependency-holds.txt`](docs/dependency-holds.txt): machine-readable input for `upgrade:deps` and `validate:workspace`. Keep it here because validation silently skips missing holds files.
- [`docs/apm-task-coverage.md`](docs/apm-task-coverage.md): `mise` task contract and visibility.
- [`docs/skill-inventory.md`](docs/skill-inventory.md) / [`docs/skill-overlaps.md`](docs/skill-overlaps.md): skill lanes and role boundaries.
- [`docs/saas-connectors.md`](docs/saas-connectors.md) / [`docs/agents-provenance.md`](docs/agents-provenance.md): SaaS connector priority and curated agent sources.
- [`docs/package-decisions.md`](docs/package-decisions.md) / [`docs/learning-ledger.md`](docs/learning-ledger.md): decision history and intake outcomes.

## Skill Placement

The four main skill lanes are [catalog](catalog/README.md) for shared workflows, [workspace-only](.apm/skills/) for this checkout, [manual](manual-skills/README.md) for upstream copies with recorded provenance, and [optional](optional-skills/README.md) for per-repository installs. See the [skill inventory](docs/skill-inventory.md#レーン一覧) for all lanes.

## Common Commands

```sh
cd ~/src/github.com/jey3dayo/apm-workspace
mise bootstrap              # first machine setup
mise run check              # validate without rollout
mise run format             # format workspace files
mise run --skip-tools native:distribute
mise run doctor             # hidden: deployed-state and intake diagnostics
```

## External Dependency Updates

1. For a dependency you maintain, verify, commit, and push upstream before updating its pin.
2. Check [dependency holds](docs/dependency-holds.txt) before changing pins. Follow the [SHA-pin refresh sequence](catalog/.apm/skills/apm-usage/references/rollout-fast-paths.md#sha-pin-bump-sequence-fast-path-5--fast-path-7) for lock regeneration and validation. Get an [independent review against upstream](catalog/.apm/skills/apm-usage/SKILL.md#fast-paths).
3. For weekly or manual pin bumps, follow the [checkout and commit policy](AGENTS.md#authoring-checkout-and-worktrees). For additions or removals, open a PR and record the [package decision](docs/package-decisions.md).
4. Once the change is on `main`, follow the [distribution runbook](docs/native-distribution.md#入口). For removals, verify that the dependency’s deployed assets are absent. Otherwise, compare the deployed files (e.g. `~/.agents/skills/<id>/SKILL.md`) with the resolved commit.
