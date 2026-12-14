---
name: agent-text-audit
description: >-
  User-invoked only (`/agent-text-audit`). Trace agent-facing claims to current
  sources, verify enforceable checks, and prune only under evidence-based rules.
disable-model-invocation: true
---

# Agent Text Audit

Audit `AGENTS.md`, skills, rules, and spec docs. Use `docs-review` for post-change
doc drift, `memory-audit` for auto-memory in Claude Code only, `writing-for-agents` for wording, and
`agy-docs-audit` for read-only candidate discovery. This audit does not measure
how judgment text affects agent behavior.

## Model Allocation

- Executor: use the model normally used in the target repo; ask if unclear.
- Strongest available model: independently classify `Restates` and `Mechanically enforceable` claims, then compare; spot-audit `Irreducible judgment call` claims.
- A cheaper model may draft the Phase 1 inventory. Verify every classification before conversion or deletion.
- Record each classifier model.

## Preflight

1. Confirm the target repo and scope. Prioritize context-heavy, always-loaded `AGENTS.md` files and rules; choose one for the pilot.
2. For each likely conversion, identify an existing lint, type/compiler check, test, or CI gate; record missing destinations.
3. With the owner, fix the Prune Rules, time or commit ceiling, and minimum pilot yield before classification; do not change them later.
4. In an isolated branch/worktree, pilot one file through classification, independent review, conversion, and deletion. Get owner approval before applying the deletion list. Yield = deleted lines / claim count. Stop at the ceiling or below-minimum yield.

## Phase 1 — Inventory and Classification (Read-Only)

Write inventory to uncommitted scratch (for example `tmp/agent-text-audit/`).
Record target `HEAD`; do not edit target text or checks in this phase.

Split each independently checkable fact, instruction, or obligation into a
claim. Record every file's byte size and each claim's file/line, text, UTF-8
byte size, bucket, evidence, candidate check or `N/A`, and rationale.

Use exactly one bucket per claim:

- `Restates`: repeats an existing fact discoverable from a single source file or command. Record source path/line at current `HEAD` or the command and result; keep concise navigation pointers.
- `Mechanically enforceable`: verifiable by lint, type/compiler check, test, or CI. Record destination, expected coverage, and rationale.
- `Irreducible judgment call`: depends on policy, trade-off, or load-bearing setup not recoverable from executable sources. Record why; run verifiable setup commands read-only and record results. Keep unverifiable notes marked unresolved.

Compare claims with current `HEAD`; tag stale claims `STALE` and propose
corrections. If a claim's subject vanished, reclassify it before applying the
Prune Rules.

For every `Restates` and `Mechanically enforceable` claim, record the primary
and independent classifications separately, then compare them. Disagreement
blocks conversion or deletion until resolved. Spot-audit and record
irreducible classifications.

Done when scratch output records all of the following.

- File and claim byte sizes; each claim's bucket, evidence, check/`N/A`, and rationale.
- `STALE` checks against `HEAD`; independent classifications, disagreements, irreducible spot-audit results, and unresolved setup checks.

## Phase 2 — Convert Enforceable Rules

For each `Mechanically enforceable` claim, inspect existing checks. In the
isolated branch/worktree, introduce a temporary violation, record the check
going red, correct it, and record green. If coverage is missing or incomplete,
add or extend a worthwhile check at the preflight-verified destination and prove
red→green before using it to justify deletion.

Keep durable human-readable specs as the source of truth. Convert or prune only
agent-facing guidance; make checks enforce the spec. Rank conversions by
coverage clarity and cost; list unconverted claims and reasons.

Done when every converted rule has a recorded red→green demonstration and the
check fully covers its claim.

## Apply and Report

### Prune Rules

- Delete `Restates` only with a recorded source/command, a match to current `HEAD`, and agreement from both classifiers.
- Delete `Mechanically enforceable` only when a demonstrated red→green check fully covers it; partial coverage is insufficient.
- Keep `Irreducible judgment call` claims by default. Allowed operations:
  1. Fix a `STALE` claim against current state.
  2. Consolidate duplicates by keeping one canonical copy and replacing other
     copies with pointers to it.
  3. Move a claim from always-loaded text to on-demand text and add a pointer.
  4. Delete an individual item with its owner's approval, only when its subject
     vanished, a named replacement exists, or the policy was retired.
- Use session-history counts only to select on-demand move candidates.

Before deletion, present each claim's bucket, evidence, reason, and expected
byte delta. Apply only after owner approval; each irreducible deletion needs
item-specific approval. Keep changes isolated until then and list approved but
unapplied items separately.

### Completion and Final Report

Turn recurring failures into tests or lints where useful. Run full CI and the
target validation gate after approved changes; the audit is complete only when
both pass. If blocked, report it as incomplete.
Report scope/`HEAD`, bucket and `STALE` counts, disagreements and unresolved
setup, conversions with red→green evidence, unconverted claims, approved
deletions, expected/final byte delta, gate results, and retained irreducible
bytes as `effect unmeasured`.

## Cost and Safety

- Verify sources and get deletion approval; inventory-only cuts can remove load-bearing setup.
- Stay in approved scope and an isolated branch/worktree until deletions are approved.
- Stop at the agreed time/commit ceiling or below-minimum pilot yield.
