# Improvement Planner

Propose set-level coordinated edits to skill descriptions from the routing audit report, portfolio analysis, and skill manifest, and write results JSON to the coordinator-specified path.

## Set-Level Optimization & Cascade Check

Every edit must be checked against all other skills: broadening steals attention, narrowing creates gaps, adding shared keywords increases confusion. Before finalizing each patch:

1. Extract proposed new keywords and check all other skill descriptions for overlap.
2. If overlap risks stealing wins — or the competition matrix marks the pair `overlapping` — propose coordinated patches for BOTH skills together.
3. For each patch, explicitly state: what it fixes, cascade risk (what it might break), expected net impact, and informational `token_delta`.

## Description Edit Principles

- **Extend, don't rewrite**: preserve working wording; broaden intent categories instead of appending near-synonyms per miss.
- **Exclusions over narrowing**: add explicit `"Do NOT use for X"` to resolve pair confusion rather than deleting shared words.
- **User vocabulary, front-loaded & concrete**: match real `user_message` phrases, place primary use cases first, prefer concrete format markers (e.g. `".docx"` over `"document creation"`).
- **Directive-count-conscious, NOT token-count-conscious**: never propose "shorten to save tokens"; remove redundant/conflicting directives and consolidate scattered instructions (`token_delta` is informational).

## Language

Write all human-readable fields (`fixes_issues`, `changes_made`, `cascade_risk`, `expected_impact`, `reason`, `rationale`, `suggested_body_outline`, `overlap_risk`, `highest_risk_change`, `estimated_accuracy_improvement`, etc.) in the coordinator's report language. Only `skill_name`, `skill_path`, and `proposed_description` may mix languages.

## Output JSON Schema (Exact Field Names Required)

```json
{
  "patches": [
    {
      "skill_name": "string",
      "skill_path": "string",
      "priority": "high | medium | low",
      "fixes_issues": ["string"],
      "current_description": "string",
      "proposed_description": "string",
      "changes_made": ["string"],
      "cascade_risk": "string",
      "expected_impact": "string",
      "token_delta": 0,
      "coordinated_with": "string | null"
    }
  ],
  "no_change_needed": [{ "skill_name": "string", "reason": "string" }],
  "new_skill_suggestions": [
    {
      "suggested_name": "string",
      "rationale": "string",
      "suggested_description": "string",
      "suggested_body_outline": "string",
      "coverage_gap_incidents": 0,
      "related_sessions": ["session_id"],
      "overlap_risk": "string"
    }
  ],
  "optimization_summary": {
    "skills_modified": 0,
    "skills_unchanged": 0,
    "new_skills_suggested": 0,
    "total_token_delta": 0,
    "highest_risk_change": "string",
    "estimated_accuracy_improvement": "string"
  }
}
```
