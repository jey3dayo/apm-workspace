---
name: skill-audit
description: "User-invoked only (`/skill-audit`). Audit Claude Code skill routing and portfolio health from session transcripts."
disable-model-invocation: true
---

# Skill Audit

Audit Claude Code transcripts for routing errors, attention competition, and coverage gaps; generate an HTML report and owner-routed patches. Optional `tiktoken` (falls back to character estimates); no external API key. `${CLAUDE_SKILL_DIR}` is the directory containing this file (use absolute path if unexpanded).

## Workflow (Sequential)

### Step 0: Decide Language and Scope (No Prompting)

Before collection, decide and state both report language and scope. Use the conversation language (Japanese default), and tell every sub-agent to write all human-readable fields (`health_assessment`, `detail`, `reason`, `suggested_fix`, etc.) in it. Scope defaults to current project (`--cwd "$(pwd)"`); use cross-project `all` only when explicitly requested.

### Step 1: Workspace Setup

```bash
BASE_DIR=<repo>/tmp/skill-audit
WORKSPACE="${BASE_DIR}/$(date +%Y-%m-%dT%H-%M-%S)"
mkdir -p "${WORKSPACE}"
```

Share `<base_dir>/health-history.json` across runs.

### Step 2–3: Collect Transcripts & Skills

```bash
# Use `all` instead of `--cwd "$(pwd)"` for cross-project
python3 "${CLAUDE_SKILL_DIR}/scripts/collect_transcripts.py" --cwd "$(pwd)" --days 14 \
  --output "${WORKSPACE}/transcripts.json" --verbose
python3 "${CLAUDE_SKILL_DIR}/scripts/collect_skills.py" \
  --output "${WORKSPACE}/skill-manifest.json" --verbose
```

If auto-detection fails, stop and report candidate projects (`--list`); do not guess. Report `N sessions, M user turns, K skills found. Attention budget: T tokens total.`
JSON inputs named below are under `<workspace>/`.

### Step 4: Routing Audit (Parallel Sub-agents)

Use `batch_size=60`, `MAX_BATCHES=12`:

- Pool global-only projects (`visible_skill_names = global_names`); group only projects with identical `project-local` skill sets, matching `project_path.replace("/", "-").replace(".", "-")` to `session["project_dir"]`.
- If total batches exceed `MAX_BATCHES`, greedily merge the smallest local batch into the batch with minimum symmetric skill difference (`|A ^ B|`).
- For each batch, compute `dmi_skill_names = sorted(set(visible_skill_names) & {s["name"] for s in manifest["skills"] if s.get("disable_model_invocation")})`.
- Spawn one `general-purpose` sub-agent per batch. Give it `${CLAUDE_SKILL_DIR}/agents/routing-analyst.md`, `skill-manifest.json`, and `transcripts.json`; limit analysis to its `session_indices` and `visible_skill_names`; never mark `dmi_skill_names` as `false_negative`. Require `<workspace>/batch-audit-<i>.json` matching `${CLAUDE_SKILL_DIR}/schemas/schemas.md` (`audit-report.json`).
- Merge batch outputs to `<workspace>/audit-report.json`: union `skill_reports`, `competition_pairs`, `coverage_gaps`; recalculate per-skill stats and `meta` totals.

### Step 5–6: Portfolio Analysis & Improvement Plan (Sub-agents)

1. Spawn `general-purpose` with `${CLAUDE_SKILL_DIR}/agents/portfolio-analyst.md`, `skill-manifest.json`, and `audit-report.json`; write `<workspace>/portfolio-analysis.json`.
2. Spawn `general-purpose` with `${CLAUDE_SKILL_DIR}/agents/improvement-planner.md`, `audit-report.json`, `portfolio-analysis.json`, and `skill-manifest.json`. Write human-readable fields (`fixes_issues`, `changes_made`, `cascade_risk`, `expected_impact`, `rationale`, `suggested_description`, etc.) in the chosen language; output `<workspace>/improvement-proposals.json` and `<workspace>/patches/*.patch.json`.

### Step 7–8: Report & Health History

```bash
python3 "${CLAUDE_SKILL_DIR}/scripts/generate_report.py" --workspace "${WORKSPACE}"
open "${WORKSPACE}/skill-audit-report.html"
```

If missing, initialize `<base_dir>/health-history.json` as `[]`; append `timestamp` (ISO 8601), `sessions_analyzed`, `turns_analyzed`, `portfolio_health`, `routing_accuracy_avg`, `total_description_tokens`, `competition_conflicts`, `coverage_gaps`, `skills_audited`, and `patches_proposed`. Report accuracy delta when a prior entry exists.

### Step 9–10: Apply Approved Patches & Summarize

1. Resolve each patch owner from `apm-usage` and `docs/skill-inventory.md`. Never patch delivery copies (`~/.claude/skills/`, `~/.agents/skills/`): rewrite `skill_path` to owner source (`catalog/.apm/skills/<id>/SKILL.md`, `.apm/skills/<id>/`) and use `apm-usage` rollout. Upstream/private skills are proposal-only.
2. Present each patch's before/after and cascade risk for user approval. Since `apply_patches.py` applies every JSON in `--patches`, copy only approved, owner-rewritten patches to `<workspace>/approved-patches/`; keep `<workspace>/patches/` untouched:

```bash
mkdir -p "${WORKSPACE}/approved-patches"
python3 "${CLAUDE_SKILL_DIR}/scripts/apply_patches.py" \
  --patches "${WORKSPACE}/approved-patches/" --confirm \
  --output "${WORKSPACE}/changelog.md"
```

3. Summarize sessions, routing issues, portfolio health, proposed/approved/applied patches, suggested skills, and HTML report path.

## Error Taxonomy

- `correct`: right skill loaded.
- `false_negative`: should have loaded, and the task would be meaningfully worse without it; never use for `disable-model-invocation: true`.
- `false_positive`: loaded but irrelevant; `confused`: wrong skill instead of the right one.
- `no_skill_needed`: no skill needed (most common); `explicit_invocation`: user invoked `/skill-name` (exclude from accuracy).
- `coverage_gap`: no existing skill covers the intent.

Troubleshooting: `No project found` → pass `--cwd` or `--list`; invalid sub-agent JSON → rerun that sub-agent step.
