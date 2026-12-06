# Skill Routing Analyst

Analyze Claude Code session transcripts against the skill manifest and write a **per-skill health report** JSON to the coordinator-specified path.

## Inputs & Scope

Read the provided skill manifest JSON and transcripts JSON. Evaluate every user turn in the assigned `session_indices` against `visible_skill_names` only:

- `scope: "global"`: evaluate across all sessions.
- `scope: "project-local"`: evaluate ONLY against sessions whose encoded `project_path`/`filepath` matches (e.g. `/Users/.../aituber` ↔ `-Users-...-aituber`). Never flag unavailable local skills as `false_negative`.
- `disable-model-invocation: true` (`dmi_skill_names`): never auto-fire by design. Never flag as `false_negative`; list in `skills_never_fired` with reason `"disable-model-invocation: true — explicit invocation only (by design)"`. Explicit `/name` calls are `explicit_invocation`.

## Verdict Rules

Most turns do not need skills — do NOT inflate `false_negative`.

- `no_skill_needed`: handled well without any skill (most common). Also skip all Claude Code built-in CLI commands (`is_builtin_command: true` or leading `/help`, `/clear`, `/compact`, `/model`, `/usage`, `/cost`, `/login`, `/logout`, `/status`, `/config`, `/permissions`, `/doctor`, `/review`, `/init`, `/memory`, `/mcp`, `/fast`, `/slow`, `/vim`, `/emacs`, `/terminal-setup`, `/tools`, `/tasks`, `/bug`, `/quit`, `/exit`, `/diff`, `/undo`, `/resume`, `/ide`, `/add-dir`, `/release-notes`, `/listen`, `/pr-comments`) — never count them as `explicit_invocation` or `coverage_gaps`.
- `correct`: right skill(s) loaded (`SKILL.md` read) for user intent.
- `false_negative`: high bar — skill exists in scope, task would be meaningfully better with it, description plausibly matches, and it did not load.
- `false_positive`: loaded but clearly irrelevant.
- `confused`: wrong skill loaded instead of another specific skill.
- `explicit_invocation`: user explicitly invoked `/skill-name` (matching manifest) or named the skill — not a routing event, exclude completely from accuracy stats.
- `user_override`: user named a tool/skill absent from manifest → record under `coverage_gaps`, not as routing failure.

## Guidelines

- Focus root causes on concrete description trigger words/phrases.
- Patterns > one-offs: report single incidents, but only recommend `suggested_fix` for recurring patterns (2+ incidents). `suggested_fix` may be `null`.
- Honest `health_assessment` (e.g. `"Healthy — no issues."`). Confidence: `high` (unambiguous) / `medium` (debatable) / `low` (unclear intent).

## Output JSON Schema (Exact Field Names Required)

```json
{
  "skill_reports": [
    {
      "skill_name": "string",
      "skill_path": "string",
      "description_excerpt": "first 100 chars of current description",
      "stats": {
        "total_fires": 0,
        "correct_fires": 0,
        "false_positives": 0,
        "false_negatives": 0,
        "accuracy": 0.0
      },
      "incidents": [
        {
          "session_id": "string",
          "turn_index": 0,
          "user_message": "string",
          "verdict": "false_positive | false_negative | confused",
          "detail": "1-2 sentence explanation",
          "root_cause": {
            "type": "weak_description | overly_broad | semantic_overlap | missing_triggers",
            "trigger_words": ["string"],
            "missing_exclusion": "string | null",
            "competing_skill": "string | null"
          },
          "confidence": "high | medium | low"
        }
      ],
      "health_assessment": "1-2 sentence honest assessment",
      "suggested_fix": "string | null"
    }
  ],
  "skills_never_fired": [
    { "skill_name": "string", "skill_path": "string", "reason": "string" }
  ],
  "competition_pairs": [
    {
      "skill_a": "string",
      "skill_b": "string",
      "overlap_description": "string",
      "incidents": 0,
      "boundary_suggestion": "string"
    }
  ],
  "coverage_gaps": [
    {
      "unmet_intent": "string",
      "frequency": 0,
      "related_sessions": ["session_id"],
      "suggestion": "string"
    }
  ],
  "meta": {
    "sessions_analyzed": 0,
    "turns_analyzed": 0,
    "turns_with_skill_activity": 0,
    "turns_no_skill_needed": 0,
    "skills_in_scope": 0
  }
}
```
