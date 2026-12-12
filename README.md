# apm-workspace

Operational authoring checkout (`~/src/github.com/jey3dayo/apm-workspace`) for the global APM skill rollout (`apm` pinned in `mise.toml`). See [`AGENTS.md`](AGENTS.md#authoring-checkout-and-worktrees) for checkout and worktree policy. Never edit `~/.apm` (consumer state; sole exception: placing private skills under `~/.apm/skills/`), `apm_modules/`, or deployed targets (`~/.claude/`, `~/.codex/`, `~/.agents/skills/`).

## Documentation Map

- [`AGENTS.md`](AGENTS.md): checkout SSoT, rollout and verification entry points, task tracking (primary contract).
- [`todo.txt`](todo.txt) / [`done.txt`](done.txt): open tasks (tuxedo) and completed archive.
- [`docs/native-distribution.md`](docs/native-distribution.md): distribution procedure, manual boundaries, and rollback.
- [`docs/apm-task-coverage.md`](docs/apm-task-coverage.md): `mise` task contract and visibility.
- [`docs/skill-inventory.md`](docs/skill-inventory.md) / [`docs/skill-overlaps.md`](docs/skill-overlaps.md): skill lanes and role boundaries.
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

1. Edit, verify, commit, and push upstream.
2. Check `docs/dependency-holds.txt`, update the SHA pin in `apm.yml`, and run `mise run upgrade:deps` (`-- --dry-run` previews).
3. Review `git diff apm.lock.yaml` and run `mise run validate:workspace`.
4. Open a PR; after merge, follow [`docs/native-distribution.md`](docs/native-distribution.md) and verify `~/.agents/skills/<id>/SKILL.md`. Record add/remove decisions via [`docs/package-decisions.md`](docs/package-decisions.md).
