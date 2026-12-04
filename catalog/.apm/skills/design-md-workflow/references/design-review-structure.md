# `DESIGN_REVIEW.md` Structure

Operational guide for reviewing UI and deciding where design changes live (routing, review, escalation). Keep visual-system rules in `DESIGN.md`; exclude backlog, product planning, and generic implementation notes.

## Default Section Order

`## Purpose` → `## Scope` → `## Routing Rules` → `## Review Flow` → `## Review Format` → `## Escalation` → `## Notes`

## Routing Rules & Review Flow

Decide between `DESIGN.md`, shared UI primitives/references, and feature-local components in that evaluation order:

- Promote to shared only when semantics, state model, and accessibility align (never on visual similarity alone).
- Reusable visual language belongs in `DESIGN.md`; keep only the routing rule here.

## Review Format

Default Japanese format when none exists:

```md
総合判定: OK | 調整推奨 | 大幅修正推奨

- 構造: OK | 要修正 | 不足
  理由: ...
- 雰囲気記述: OK | 要修正 | 不足
  理由: ...
- 色: OK | 要修正 | 不足
  理由: ...
- タイポグラフィ: OK | 要修正 | 不足
  理由: ...
- コンポーネント: OK | 要修正 | 不足
  理由: ...
- レイアウト: OK | 要修正 | 不足
  理由: ...
- Stitch再利用性: OK | 要修正 | 不足
  理由: ...

優先修正:

1. ...
2. ...
3. ...
```

## Escalation & Notes

- Escalate (stating the unresolved decision and missing evidence) when a rule spans `DESIGN.md` + shared code, an exception repeats across screens, the design language contradicts/under-specifies, or an explicit non-spreading local exception is needed.
- Prefer the smallest fix restoring clear ownership; keep review ops separate from design-system authoring; document intentional local exceptions explicitly.
