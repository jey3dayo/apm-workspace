# Curated Agents: Placement, Distribution & Sources

Entry-point memo for curated agents in the catalog. It records their source, target package, and distribution. Upstream installability evaluation stays in the `agent-curation` skill registry.

## Placement & Distribution

- Location: Shared definitions live in `catalog/.apm/agents/`. Target-specific definitions live in `catalog/agents/<target>/.apm/agents/`.
- Distribution: the catalog package provides shared agents to Claude and Cursor. Its child packages provide variants through their `targets` fields. Definitions that list the delegation tool use `Agent` for Claude Code and `TASK` for Cursor. `mise run doctor` compares shared and target-specific content for each destination. Codex and Antigravity receive no agents, and `~/.agents` remains skills-only.
- Formatting: both source directories are listed in `.prettierignore`, preserving curated agent formatting.

## Sources

Repo-level detail (APM-installability evidence, upstream Codex lane) lives in the registry:
`.apm/skills/agent-curation/references/hired-agents-registry.md`.

| Upstream repo                                   | Commit                                     | License                           |
| ----------------------------------------------- | ------------------------------------------ | --------------------------------- |
| <https://github.com/msitarzewski/agency-agents> | `24485830cd4b3c63a4a357b0664d9dedbab9653a` | MIT (2025 AgentLand Contributors) |
| <https://github.com/cursor/plugins>             | `ca782ed8b3c2c521cead8e1720d55c3a5dbf2347` | MIT (2026 Lauren Tan)             |

## Per-Agent Mapping

The `msitarzewski/agency-agents` rows are curated (adapted) from that repo: renamed and with frontmatter adjusted for Claude Code / Codex (`name`, `tools`, `color`); upstream `emoji` / `vibe` dropped. Not verbatim copies. Rows naming another upstream in their path follow the same curation shape for that source.

| Local agent (`catalog/agents/{claude,cursor}/.apm/agents/`) | Upstream path                                     | Consumed by             |
| ----------------------------------------------------------- | ------------------------------------------------- | ----------------------- |
| `frontend-developer.agent.md`                               | `engineering/engineering-frontend-developer.md`   | general frontend work   |
| `ui-designer.agent.md`                                      | `design/design-ui-designer.md`                    | visual design / handoff |
| `accessibility-auditor.agent.md`                            | `testing/testing-accessibility-auditor.md`        | accessibility review    |
| `comment-sicko.agent.md`                                    | `pstack/agents/comment-sicko.md` (cursor/plugins) | `no-comments` skill     |

## Retired Agent Contracts

The following verbose persona agents were retired. Their useful contracts are integrated into owning guidance; no runtime agent is distributed for them.

| Retired local agent                 | Upstream path                                        | Integrated into                                      | Status                                                             |
| ----------------------------------- | ---------------------------------------------------- | ---------------------------------------------------- | ------------------------------------------------------------------ |
| `agency-evidence-collector.md`      | `testing/testing-evidence-collector.md`              | `review-board` Evidence Collector overlay            | Retired; visual/browser evidence discipline retained.              |
| `agency-reality-checker.md`         | `testing/testing-reality-checker.md`                 | `review-board` readiness judgement                   | Retired; evidence-based ship/block judgement retained.             |
| `agency-minimal-change-engineer.md` | `engineering/engineering-minimal-change-engineer.md` | `implementer` and `review-board` Review And Fix Loop | Retired; minimal evidence-supported diff retained.                 |
| `agency-test-results-analyzer.md`   | `testing/testing-test-results-analyzer.md`           | `review-board` evidence and readiness judgement      | Retired; test-result patterns and residual-risk handling retained. |

## Adding a Curated Agent

1. Place shared definitions in `catalog/.apm/agents/`. Use a target package when the definition differs by target.
2. Add one row to the Per-Agent Mapping above; add a new Sources row if the upstream repo is new.
3. For upstream evaluation (is it APM-installable?), follow the `agent-curation` skill and record repo-level findings in its registry.
4. Distribute with `mise run native:sync` (use `-- --https` without SSH); see section B of `docs/native-distribution.md`.
