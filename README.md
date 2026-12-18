# apm-workspace

Authoring checkout for the global APM rollout (`apm` pinned in `mise.toml`). Follow the [checkout and worktree policy](AGENTS.md#authoring-checkout-and-worktrees) and edit only the [authoring sources](catalog/.apm/skills/apm-usage/SKILL.md#ownership).

## Documentation Map

- [`AGENTS.md`](AGENTS.md): checkout SSoT, rollout and verification entry points, task tracking (primary contract).
- [`todo.txt`](todo.txt) / [`done.txt`](done.txt): open tasks (tuxedo) and completed archive.
- [`docs/native-distribution.md`](docs/native-distribution.md): distribution procedure, manual boundaries, and rollback.
- [`docs/dependency-holds.txt`](docs/dependency-holds.txt): machine-readable input for `upgrade:deps` and `validate:workspace`. Keep it here because validation silently skips missing holds files.
- [`docs/apm-task-coverage.md`](docs/apm-task-coverage.md): `mise` task contract and visibility.
- [`docs/skill-inventory.md`](docs/skill-inventory.md#レーン一覧) / [`docs/skill-overlaps.md`](docs/skill-overlaps.md): skill lanes and role boundaries.
- [`docs/saas-connectors.md`](docs/saas-connectors.md) / [`docs/agents-provenance.md`](docs/agents-provenance.md): SaaS connector priority and curated agent sources.
- [`docs/package-decisions.md`](docs/package-decisions.md) / [`docs/learning-ledger.md`](docs/learning-ledger.md): decision history and intake outcomes.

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

Follow [Fast Paths 5–7 and 9](catalog/.apm/skills/apm-usage/SKILL.md#fast-paths) for upstream changes, reviews and deployment checks. Use the [pin update policy](AGENTS.md#authoring-checkout-and-worktrees) for weekly or manual bumps. For additions and removals, open a PR and record the [package decision](docs/package-decisions.md). After landing on `main`, follow the [distribution runbook](docs/native-distribution.md#入口).
