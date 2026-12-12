---
name: agent-text-audit
description: >-
  User-invoked only (`/agent-text-audit`). Audit agent-facing text by tracing claims to current sources, moving
  enforceable rules into checks, and pruning only where explicit evidence rules
  allow.
disable-model-invocation: true
---

# Agent Text Audit

Unstructured agent-facing text can drift from code. This workflow checks claims
against their sources, moves enforceable rules into verified checks, and applies
the prune rules below. It draws from @poteto's ablation prompt (X, 2026-12-03)
and omits the evaluation.

Audit agent-facing text in `AGENTS.md`, skills, rules, and spec docs. Use
`docs-review` for post-change doc drift, `memory-audit` for auto-memory, and
`writing-for-agents` for wording.
Use `agy-docs-audit` to delegate read-only candidate discovery to `agy`.

This audit leaves the effect of judgment text on agent behavior unmeasured.
Measuring it would require a demonstrated isolation and authentication harness
and tasks that exercise the target text.

## Model Allocation

- Executor (rule conversion): use the model that normally works in the target
  repo. Ask the user if unclear.
- Strongest available model: independently verify restates and mechanically
  enforceable classifications against their sources. Compare judgments after
  both are recorded. Spot-audit irreducible judgment call claims.
- Cheap, fast model: optional for drafting the Phase 1 inventory. Verify every
  drafted classification before converting or proposing deletion.

Record the model used for each independent classification. Judgments can vary
by model.

## Preflight

1. Confirm the approved target repo and text scope. Prioritize by context cost,
   starting with always-loaded `AGENTS.md` files and rules. Choose one
   always-loaded file for the pilot.
2. Confirm a usable destination exists for each likely conversion: an existing
   lint, type/compiler check, test, or CI gate. Record any missing destination.
3. At scope approval, agree with the owner on the Prune Rules below, a time or
   commit-count ceiling, and a minimum pilot yield. Keep the approved rules
   fixed from the start of classification.
4. Run one file through classification, independent second judgment, conversion,
   and deletion in an isolated branch or worktree. Get the owner's approval and
   apply the pilot's deletion list under the Prune Rules below. Measure yield
   as deleted lines divided by claim count. Stop when the agreed ceiling is
   reached or the yield falls below the agreed minimum.

## Phase 1 — Inventory and Classification (Read-Only)

Write the inventory to uncommitted scratch output such as
`tmp/agent-text-audit/`. Record the target repo's current `HEAD` and defer
target text and check edits to Phase 2.

A **claim** is one independently checkable fact, instruction, or obligation.
Split sentences that make multiple claims. For each in-scope claim, record its
file and line, the claim text, its UTF-8 byte size, one bucket, evidence, a
candidate check or `N/A`, and a short classification rationale. Record each
file's byte size as well.

Use exactly one bucket per claim:

- `Restates`: repeats a fact discoverable from a single source file or command.
  Record the source path and line at current `HEAD`, or the command and its
  observed result. Preserve concise location pointers as navigation.
- `Mechanically enforceable`: can be checked by a lint, type/compiler check,
  test, or CI gate. Record the candidate check and destination, expected
  coverage, and why the claim fits it.
- `Irreducible judgment call`: depends on a policy choice, trade-off, or
  load-bearing setup detail not recoverable from executable sources. Record the
  judgment rationale. Run verifiable setup commands without editing the target
  and record their results. Mark unverifiable setup notes as unresolved and keep
  them.

Record `STALE` as a tag alongside the claim's bucket. Compare each claim with
current `HEAD`, tag stale claims, and propose corrections for the final edit.
If the subject no longer exists, reclassify the claim and use its new bucket
when applying the Prune Rules.

The second classification must be independent. Record it separately for every
`Restates` and `Mechanically enforceable` claim, then compare the two judgments.
Record disagreements. An unresolved disagreement blocks conversion or deletion.
Spot-audit the irreducible classifications and record the result.

Done when scratch output records all of the following.

- Every in-scope file's byte size and every claim's byte size, bucket, evidence,
  candidate check or `N/A`, and rationale.
- Verification of each `STALE` tag against current `HEAD`.
- The independent classifications and any disagreements, the irreducible spot
  audit results, and unresolved setup checks.

## Phase 2 — Convert Enforceable Rules

Begin by looking for an existing check for each `Mechanically enforceable`
claim. In the isolated branch or worktree, introduce a temporary violation and
verify that the check goes red. Correct the violation and verify green.
Record the check and both results. If existing checks are missing or provide
incomplete coverage, add or extend a worthwhile check at a preflight-verified
destination. Demonstrate red on a temporary violation and green after correcting
it before using the check to support deletion.

Separate agent execution guidance from durable, human-readable specification
assets. Preserve the spec asset as the source of truth. Convert or prune only
the agent-facing claim and make the check enforce the intended specification.
Rank conversions by clarity of coverage and implementation cost. List claims
left unconverted with the reason.

Done when every converted rule has a recorded red→green demonstration and the
check fully covers its claim.

## Apply and Report

### Prune Rules

- Delete a `Restates` claim only when its source locator or command is recorded,
  the claim matches current `HEAD`, and both independent judgments agree.
- Delete a `Mechanically enforceable` claim only when a demonstrated red→green
  check fully covers that claim. Partial coverage does not permit deletion.
- Keep `Irreducible judgment call` claims by default. The only permitted
  operations are:
  1. Fix a `STALE` claim against current state.
  2. Consolidate duplicates by keeping one canonical copy and replacing other
     copies with pointers to it.
  3. Move a claim from always-loaded text to on-demand text and add a pointer.
  4. Delete an individual item with its owner's approval, only when its subject
     vanished, a named replacement exists, or the policy was retired.
- Use session-history counts only to select candidates for on-demand moves.

Before applying any deletions, present the itemized deletion list with each
claim's bucket, evidence, reason, and expected byte delta. Apply the list after
the owner approves it. Each irreducible deletion needs explicit approval for
that item. Keep changes isolated until deletion approval. Record approved but
unapplied items separately.

### Completion and Final Report

Encode recurring failure modes found during the work as tests or lints where
appropriate, then rerun the target repo's full CI and validation gate after all
approved changes. Mark the work complete only when that gate passes. If blocked,
report the audit as incomplete.

Report the scope and `HEAD`, claim counts by bucket and `STALE` status,
classification disagreements, and unresolved setup results. List conversions
with their red→green evidence and claims left unconverted. Include the approved
deletion list, expected and final byte delta, and full-gate results. Report bytes
of retained irreducible text explicitly as `effect unmeasured`.

## Cost and Safety

- Verify sources and obtain deletion approval. Inventory-only cuts can remove
  load-bearing setup notes.
- Work only in the approved target scope and keep changes in an isolated branch
  or worktree until the deletion list is approved.
- Use the agreed time or commit-count ceiling and minimum pilot yield to stop
  before a low-yield full audit.
