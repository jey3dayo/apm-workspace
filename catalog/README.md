# catalog

Managed catalog for the global APM workspace (`jey3dayo/apm-workspace/catalog#main`). Edit files here directly and run `mise run check` before commit/push.

## Layout & Rules

- Skills: `catalog/.apm/skills/<id>/` (personal global skills; do not recreate top-level `catalog/skills/`). Repo-specific skills belong in `optional-skills/<id>/`.
- Claude Code only: `catalog/claude-skills/.apm/skills/memory-audit/` uses Claude auto-memory and `CLAUDE_SKILL_DIR`. Its package targets Claude, not the shared `.agents/skills` directory.
- Instructions: `catalog/.apm/instructions/ai-collaboration.instructions.md` (global guide) and `catalog/.apm/instructions/claude-md-design.instructions.md` (scoped via `applyTo`). `catalog/AGENTS.md` is retired and rejected by `validate:catalog`.
- Agents: shared agents in `catalog/.apm/agents/<name>.agent.md`; target-specific packages in `catalog/agents/<target>/.apm/agents/` (see [`docs/agents-provenance.md`](../docs/agents-provenance.md)).
- Manual Claude-only rule: `catalog/claude/rules/model-policy.md`. `catalog/commands/` and `catalog/rules/` currently hold only `.gitkeep` and are not delivered by native distribution.
- **Validation**: `validate:catalog` allows only `skills/<id>/**` (with `SKILL.md`), `agents/<name>.agent.md`, and the two named instructions under `catalog/.apm/` (regular files only; no symlinks or extra entries).

## Distribution

- The global guide deploys as a Claude rule, compiled roots for Codex / Cursor / Antigravity (`~/.gemini/config/AGENTS.md`), and OpenCode via `sync:opencode`. The scoped `claude-md-design` instruction deploys as a Claude rule (and Cursor `.mdc` with `globs`) and is omitted from global roots. See [`docs/native-distribution.md`](../docs/native-distribution.md) for delivery, edited-root guards, and recovery.
- `catalog/apm.yml` sets `targets: [claude, cursor, agent-skills, antigravity]` so Codex receives no agents. A Codex-only consumer must include `agent-skills` (e.g. `--target codex,agent-skills`) to receive skills under `.agents/skills`.
