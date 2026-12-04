---
name: agent-curation
description: "Curate external agent collections into this APM workspace. Use when evaluating whether an outside agent repository can be installed through APM, importing selected agents into the managed catalog, recording provenance, or refreshing curated agents from upstream."
---

# Agent Curation

Turn external agent collections into workspace-managed agents without hand-editing deployed runtime targets. Always read `references/hired-agents-registry.md` before importing, refreshing, or looking up curated agents.

## Core Rule

Test direct APM installability first. If upstream is not an APM-valid package, curate selected agents into the managed catalog and record provenance. Never add invalid upstream repos directly to `apm.yml` or run upstream installers writing directly to runtime targets.

## Workflow

1. **Inspect upstream**: record repo URL, resolved commit, license, candidate paths, and install instructions. Check for APM entries (root `apm.yml`, root `SKILL.md`, `.apm/`, `plugin.json`, `.apm/agents/*.agent.md`, root `*.agent.md`); plain Markdown collections or runtime-specific installers are not directly installable.
2. **Prove APM installability**: test root and narrowest plausible subpath in an isolated temporary APM project; record exact command and failure reason if rejected.
3. **Select deliberately**: import the smallest useful set for the objective (no bulk-import unless requested); list adjacent candidates in `references/hired-agents-registry.md`.
4. **Curate**: place shared agents in `catalog/.apm/agents/<name>.agent.md` or target-specific ones in `catalog/agents/<target>/.apm/agents/<name>.agent.md`. Adapt to workspace format/style; strip upstream installer assumptions, unsupported tools, and persona boilerplate; add provenance near the top (upstream repo, commit, source path, license, curation date, relationship).
5. **Update registry**: record hired agent, source repo/commit/path, local target path, license, selection reason, verification status, and related candidates in `references/hired-agents-registry.md` (no non-agent notes in agent package dirs).
6. **Validate**:
   - Agent package changed: `mise run check` before PR → post-merge rollout via `docs/native-distribution.md` §B → verify runtime targets.
   - Skill/registry only: `mise run check` and confirm both local bridge symlinks resolve to `.apm/skills/agent-curation/`.

## Refresh & Report Requirements

- Refresh: re-check upstream commit and diff upstream, local curated agent, and registry before editing; never blindly overwrite. Switch to a direct APM dep only after reviewing contents/targets if upstream later becomes APM-compatible.
- Final report must include: APM installability decision + command/observation, changed files, upstream repo/commit/path/license per hired agent, validation commands + exit codes, and target/bridge check status.
