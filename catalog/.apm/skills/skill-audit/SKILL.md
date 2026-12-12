---
name: skill-audit
description: "User-invoked only (`/skill-audit`). Audit Claude Code skill routing and portfolio health from session transcripts."
disable-model-invocation: true
---

# Skill Audit

Analyze real Claude Code session transcripts for routing errors, attention competition, and coverage gaps, then generate an interactive HTML report and owner-routed patches. Optional dependency: `pip install tiktoken` (falls back to char estimation). No external API keys required.

`${CLAUDE_SKILL_DIR}` = directory holding this `SKILL.md` (substitute absolute path if unexpanded).

## Workflow (Sequential)

### Step 0: Decide Language and Scope (No Prompting)

Decide and state before collecting transcripts:

1. Report language: conversation language (Japanese default). Pass `"Write all output text (health_assessment, detail, reason, suggested_fix, etc.) in <lang>."` to every sub-agent.
2. Scope: current project (`--cwd "$(pwd)"`) default; cross-project (`all`) only when explicitly requested.

### Step 1: Workspace Setup

```bash
BASE_DIR=<repo>/tmp/skill-audit
WORKSPACE="${BASE_DIR}/$(date +%Y-%m-%dT%H-%M-%S)"
mkdir -p "${WORKSPACE}"
```

Keep `<base_dir>/health-history.json` shared across runs.

### Step 2–3: Collect Transcripts & Skills

```bash
# Current project (use `all` instead of `--cwd "$(pwd)"` for cross-project)
python3 "${CLAUDE_SKILL_DIR}/scripts/collect_transcripts.py" --cwd "$(pwd)" --days 14 \
  --output "${WORKSPACE}/transcripts.json" --verbose
python3 "${CLAUDE_SKILL_DIR}/scripts/collect_skills.py" \
  --output "${WORKSPACE}/skill-manifest.json" --verbose
```

If auto-detection fails, stop and report candidate projects (`--list`); do not guess. Report summary: `"N sessions, M user turns, K skills found. Attention budget: T tokens total."`

### Step 4: Routing Audit (Parallel Sub-agents)

Batch sessions (`batch_size=60`, `MAX_BATCHES=12`):

- Pool global-only projects together (`visible_skill_names = global_names`).
- Group projects sharing identical `project-local` skill sets (match encoded `project_path.replace("/", "-").replace(".", "-")` against `session["project_dir"]`).
- If `len(global_batches) + len(local_batches) > MAX_BATCHES`, greedily merge the smallest local batch into the batch with minimal symmetric skill difference (`|A ^ B|`).
- Compute per-batch `dmi_skill_names = sorted(set(visible_skill_names) & {s["name"] for s in manifest["skills"] if s.get("disable_model_invocation")})`.

Spawn one `general-purpose` sub-agent per batch in parallel with:

- Rubric: `${CLAUDE_SKILL_DIR}/agents/routing-analyst.md`
- Inputs: `<workspace>/skill-manifest.json`, `<workspace>/transcripts.json`
- Constraints: analyze only batch `session_indices`, evaluate only `visible_skill_names`, never flag `dmi_skill_names` as `false_negative`
- Output: `<workspace>/batch-audit-<i>.json` matching `schemas/schemas.md` (`audit-report.json` section)

Merge all batch outputs (union `skill_reports` + recalculate per-skill stats, union `competition_pairs` and `coverage_gaps`, recalculate `meta` totals) into `<workspace>/audit-report.json`.

### Step 5–6: Portfolio Analysis & Improvement Plan (Sub-agents)

1. Spawn `general-purpose` sub-agent: read `${CLAUDE_SKILL_DIR}/agents/portfolio-analyst.md`, `<workspace>/skill-manifest.json`, `<workspace>/audit-report.json` → write `<workspace>/portfolio-analysis.json`.
2. Spawn `general-purpose` sub-agent: read `${CLAUDE_SKILL_DIR}/agents/improvement-planner.md`, `<workspace>/audit-report.json`, `<workspace>/portfolio-analysis.json`, `<workspace>/skill-manifest.json` → write all human-readable fields (`fixes_issues`, `changes_made`, `cascade_risk`, `expected_impact`, `rationale`, `suggested_description`, etc.) in chosen language → output `<workspace>/improvement-proposals.json` and `<workspace>/patches/*.patch.json`.

### Step 7–8: Report & Health History

```bash
python3 "${CLAUDE_SKILL_DIR}/scripts/generate_report.py" --workspace "${WORKSPACE}"
open "${WORKSPACE}/skill-audit-report.html"
```

Append summary to `<base_dir>/health-history.json` (init `[]` if missing) with keys: `timestamp` (ISO 8601), `sessions_analyzed`, `turns_analyzed`, `portfolio_health`, `routing_accuracy_avg`, `total_description_tokens`, `competition_conflicts`, `coverage_gaps`, `skills_audited`, `patches_proposed`. Report accuracy delta against previous entry if present.

### Step 9–10: Apply Approved Patches & Summarize

1. Resolve each patch's owner lane first (`apm-usage`, `docs/skill-inventory.md`). Never apply to delivery surfaces (`~/.claude/skills/`, `~/.agents/skills/`): rewrite `skill_path` to owner source (`catalog/.apm/skills/<id>/SKILL.md`, `.apm/skills/<id>/`) and roll out per `apm-usage`. Upstream/private skills stay proposal-only.
2. Present before/after and cascade risk for per-patch user approval. `apply_patches.py` applies every JSON in `--patches`, so copy only approved owner-rewritten patches to `<workspace>/approved-patches/` (keep `<workspace>/patches/` untouched):

```bash
mkdir -p "${WORKSPACE}/approved-patches"
python3 "${CLAUDE_SKILL_DIR}/scripts/apply_patches.py" \
  --patches "${WORKSPACE}/approved-patches/" --confirm \
  --output "${WORKSPACE}/changelog.md"
```

3. Summarize sessions analyzed, routing issues, portfolio health, patches proposed/approved/applied, suggested new skills, and HTML report path.

## Error Taxonomy

| Verdict               | Meaning                                                                                                            |
| --------------------- | ------------------------------------------------------------------------------------------------------------------ |
| `correct`             | Right skill loaded                                                                                                 |
| `false_negative`      | Should have loaded (high bar: task meaningfully worse without it); never apply to `disable-model-invocation: true` |
| `false_positive`      | Loaded but irrelevant                                                                                              |
| `confused`            | Wrong skill loaded instead of correct one                                                                          |
| `no_skill_needed`     | No skill needed (most common)                                                                                      |
| `explicit_invocation` | User invoked `/skill-name` — exclude from accuracy calc                                                            |
| `coverage_gap`        | Intent uncovered by any existing skill                                                                             |

Troubleshooting: "No project found" → pass `--cwd` or `--list`; invalid sub-agent JSON → re-run that sub-agent step.
