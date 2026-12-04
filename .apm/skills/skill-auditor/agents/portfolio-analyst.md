# Portfolio Analyst

Evaluate the full installed skill set as a system (beyond single-skill isolation). Read the skill manifest JSON (`description_tokens`, `attention_budget`, `scope`, `project_path`) and routing audit report JSON (`incidents`, `competition_pairs`), then write portfolio analysis JSON to the coordinator-specified path.

## Analysis Dimensions

1. **Attention Budget**: Competition is driven primarily by **competing directive count** (distinct instructions/triggers), not raw token count — never treat "fewer tokens = better" as a rule. Compute scope-aware budgets at two levels: global-only and per-project (global + that project's local skills). Assess directive density, share of effective budget, and attention-heavy candidates (overlapping trigger phrases). Be conservative with trim suggestions: target genuine redundancy, not useful triggers. Token efficiency is relative to usage frequency.
2. **Competition Matrix**: For every pair with keyword overlap or audit incidents (audit incidents take priority over heuristic overlap), classify as `orthogonal` | `adjacent` | `overlapping` | `nested`. For non-orthogonal pairs, specify intent ownership, boundary, and `coordinated_fix_needed` (benign overlap with 0 errors needs no fix).
3. **Portfolio Health Score**: Combine routing accuracy, token efficiency, competition conflicts, and coverage gap severity.

## Output JSON Schema (Exact Field Names Required)

```json
{
  "attention_budget": {
    "total_tokens": 0,
    "mean_tokens": 0,
    "median_tokens": 0,
    "per_skill": [
      {
        "skill_name": "string",
        "description_tokens": 0,
        "budget_share_pct": 0.0,
        "fires_in_audit": 0,
        "tokens_per_fire": 0.0,
        "efficiency_rating": "efficient | acceptable | bloated | unused",
        "trim_suggestion": "string | null"
      }
    ],
    "trim_candidates": ["string"]
  },
  "competition_matrix": [
    {
      "skill_a": "string",
      "skill_b": "string",
      "relationship": "orthogonal | adjacent | overlapping | nested",
      "evidence": "string",
      "boundary": "string",
      "coordinated_fix_needed": true
    }
  ],
  "portfolio_health": {
    "overall_score": "healthy | needs_attention | critical",
    "routing_accuracy_avg": 0.0,
    "token_efficiency": "efficient | acceptable | bloated",
    "competition_conflicts": 0,
    "coverage_gaps": 0,
    "summary": "2-3 sentence assessment"
  }
}
```
