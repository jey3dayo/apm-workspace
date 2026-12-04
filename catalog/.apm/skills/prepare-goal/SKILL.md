---
name: prepare-goal
description: "Use when the user wants help deciding, writing, or automatically starting a `/goal`; gives rough intent, implementation/fix/proceed instructions, incremental next-step instructions, issue text, plans, TODOs, review notes, or asks what the practical landing point should be."
---

# Prepare Goal

Turn messy intent into a verifiable single-objective `/goal` contract (bounded scope, constraints, observable evidence, stop rule). Never use `/goal` for open-ended discovery or loose backlogs.

## Workflow

1. Read context: inspect only the smallest relevant sources (conversation, issue/PR/CI logs, `AGENTS.md`, package scripts, diff/status). Treat small cues ("continue", "this too") as pointers to a durable landing point. Never invent validation commands — use only commands confirmed from context/scripts, or mark them missing. Carry source constraints (comment IDs, failing checks, retry limits, non-goals).
2. Infer landing point & classify readiness:
   - `ready`: one durable outcome (outcome wording, not activity wording), known scope, clear validation evidence.
   - `needs-clarification`: 1–2 missing facts (ask at most 2 blocking questions).
   - `not-goal-ready`: broad discovery, product judgment, or unrelated backlog (split or propose a smaller first goal).
3. Pick execution mode (when `ready`):
   - `auto-start` (default for action requests: implement/fix/continue/proceed/set a goal).
   - `draft-only` only when explicitly asked to draft/write/review/copy without starting (read-only only; no edits, no validation runs, no goal creation).
4. Split into minimal ordered task units: one owner, one local outcome, one evidence point per unit (bundle 2–3 tightly coupled edits sharing one check/module; never merge unrelated backlog). Require audit-friendly step reports for long runs (`Step N: <unit> -> completed/skipped/blocked; evidence: ...; next: ...`).

## Goal Sentence Template

```text
<one objective>. Done means <observable end state>. Scope: <allowed scope>. Task sequence: <ordered minimal task units with local outcome and evidence>. Constraints: <non-goals, forbidden changes, source constraints>. Verification commands: <known commands only, or "none known">. Verification artifacts/reports: <changed files, completed/skipped/blocked units>. Stop if <same root cause fails 3 times, retry limit, blockers, risky actions, or budget>.
```

## Output Format

Always open with:

```text
Goal readiness: <ready / needs-clarification / not-goal-ready>
Execution mode: <auto-start / draft-only>   (only when ready)

Why:
- <short reason>
- Immediate request: <explicit request>
- Inferred landing point: <nearest durable objective>
- Key assumptions: <assumptions or "none">
```

- `auto-start`: print `Starting goal:` + goal sentence (no paste-ready `/goal` block), invoke the active goal-creation tool if available, and begin execution in the same turn unless stopped.
- `draft-only`: print `Paste-ready /goal:`, a yes/no audit checklist (objective singular / scope bounded / task sequence minimal & ordered / done state observable / verification explicit / stop conditions explicit), any blocking questions, and end immediately after:
  ````markdown
  Final /goal command:

  ```text
  /goal <goal sentence>
  ```
  ````
- Not ready: omit any `/goal` block; give the next best step and at most 2 blocking questions.
