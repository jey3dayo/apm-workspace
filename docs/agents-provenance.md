# Curated Agents: Placement, Distribution & Sources

Entry-point memo for curated agents in the catalog. Upstream installability evaluations live in the [external agents registry](../.apm/skills/agent-curation/references/hired-agents-registry.md).

## Placement & Distribution

- Shared agents: `catalog/.apm/agents/`; target-specific variants: `catalog/agents/{claude,cursor}/.apm/agents/` (delegation tool: `Agent` for Claude, `TASK` for Cursor). Both directories are in `.prettierignore`.
- Delivered to Claude and Cursor only (`mise run doctor` compares targets). Codex and Antigravity receive no agents; `~/.agents` stays skills-only.

## Sources & Per-Agent Mapping

配置先: 下記の 4 件はいずれも target 別配置で、実体は `catalog/agents/claude/.apm/agents/` と `catalog/agents/cursor/.apm/agents/` の両方にある（`catalog/.apm/agents/` には無い）。

- <https://github.com/msitarzewski/agency-agents> (`24485830cd4b3c63a4a357b0664d9dedbab9653a`, MIT) — adapted (frontmatter normalized for Claude/Cursor, upstream emoji/vibe dropped):
  - `frontend-developer.agent.md` ← `engineering/engineering-frontend-developer.md` (general frontend)
  - `ui-designer.agent.md` ← `design/design-ui-designer.md` (visual design / handoff)
  - `accessibility-auditor.agent.md` ← `testing/testing-accessibility-auditor.md` (accessibility review)
- <https://github.com/cursor/plugins> (`ca782ed8b3c2c521cead8e1720d55c3a5dbf2347`, MIT):
  - `comment-sicko.agent.md` ← `pstack/agents/comment-sicko.md` (`no-comments` skill)

Retired verbose persona agents (contracts absorbed, no runtime agent distributed): `agency-evidence-collector`, `agency-reality-checker`, `agency-test-results-analyzer` → `review-board`; `agency-minimal-change-engineer` → `implementer` & `review-board`.

## Adding a Curated Agent

1. Add under `catalog/.apm/agents/` (or `catalog/agents/<target>/.apm/agents/` when target-specific).
2. Update Sources & Mapping above (and `agent-curation` registry for new upstreams).
3. Run `mise run check` before opening the PR. After merge, follow the [distribution runbook](native-distribution.md#入口) from the primary checkout and verify the runtime targets.
