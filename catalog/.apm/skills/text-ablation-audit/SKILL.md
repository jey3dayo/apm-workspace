---
name: text-ablation-audit
description: >-
  Audit agent-facing text by tracing claims to current sources, moving
  enforceable rules into checks, and pruning only where explicit evidence rules
  allow.
disable-model-invocation: true
---

# Text Ablation Audit

Unstructured agent-facing text can drift from code and hide load-bearing setup.
This workflow checks each claim against its source, moves enforceable rules into
verified checks, and applies only the prune rules below. The evaluation portion
of @poteto's ablation prompt (X, 2026-12-03) is not adopted.

Scope: agent-facing unstructured text such as `AGENTS.md`, skills, rules, and
spec docs. Post-change doc drift is `docs-review`; auto-memory is
`memory-audit`; wording craft is `writing-for-agents`.

Scope limit: This audit does not measure the effect of judgment text; doing so
would require a proven isolation/auth harness and tasks that exercise the target
text.

## Model Allocation

- Executor (rule conversion): use the model that normally works in the target
  repo; ask the user if unclear.
- Strongest available model: independently verify restates and mechanically
  enforceable classifications against their sources. Compare judgments only
  after both are recorded; spot-audit irreducible judgment call claims.
- Cheap, fast model: optional for drafting the Phase 1 inventory. Verify every
  drafted classification before converting or proposing deletion.

Judgments are model-relative; record the model used for each independent
classification.

## Preflight

1. Confirm the approved target repo and text scope. Start with always-loaded
   `AGENTS.md` files and rules; prioritize the scope by context cost and choose
   one always-loaded file for the pilot. Session-history counts, when available,
   may help select candidates to move on demand; they are never deletion
   evidence.
2. Confirm a usable destination exists for each likely conversion: an existing
   lint, type/compiler check, test, or CI gate. Record any missing destination.
3. Agree with the owner on a time or commit-count ceiling and a minimum pilot
   yield before classification. Freeze the prune rules in this skill before
   classifying.
4. Run one file through classification, independent second judgment, conversion,
   and deletion in an isolated branch or worktree. Get the owner's approval and
   apply the pilot's deletion list under the Prune Rules below. Measure yield
   as deleted lines divided by claim count. Stop when the agreed ceiling is
   reached or the yield falls below the agreed minimum.

## Phase 1 — Inventory and Classification (Read-Only)

Read-only means do not edit target text or checks during this phase; scratch
inventory output is allowed. Record the target repo's current `HEAD` in scratch
output (for example, `tmp/text-ablation-audit/`, uncommitted).

A **claim** is one independently checkable fact, instruction, or obligation.
Split sentences that make multiple claims. For each in-scope claim, record its
file and line, the claim text, its UTF-8 byte size, one bucket, evidence, a
candidate check or `N/A`, and a short classification rationale. Record each
file's byte size as well.

Use exactly one bucket per claim:

- `Restates`: repeats a fact discoverable from a single source file or command.
  Record the source path and line at current `HEAD`, or the command and its
  observed result. Exclude location pointers from this bucket; keep a concise
  pointer when it is still useful.
- `Mechanically enforceable`: can be checked by a lint, type/compiler check,
  test, or CI gate. Record the candidate check and destination, expected
  coverage, and why the claim fits it.
- `Irreducible judgment call`: depends on a policy choice, trade-off, or
  load-bearing setup detail not recoverable from executable sources. Record the
  judgment rationale and any verifiable setup command; run that command and
  record its result. Mark unverifiable setup notes as unresolved and keep them.

`STALE` is a tag that can accompany any bucket, not a bucket of its own. Compare
each claim with current `HEAD`; tag stale claims in the inventory and record a
proposed correction for Phase 2. If a stale claim's subject no longer exists,
reclassify it and apply that bucket's deletion rule. `STALE` alone never
authorizes deletion.

The second classification must be independent. Record it separately for every
`Restates` and `Mechanically enforceable` claim, then compare the two judgments.
Record disagreements; an unresolved disagreement blocks conversion or
deletion. Spot-audit the irreducible classifications and record the result.

Done when: scratch output lists every in-scope file with its byte size and every
claim with its byte size, one bucket, source evidence, a candidate check or
`N/A`, and rationale; each `STALE` tag has been checked against current `HEAD`;
the required independent classifications agree or their disagreements are
listed; the irreducible spot-audit result is recorded; and unresolved setup
checks are identified.

## Phase 2 — Convert and Prune

Begin by looking for an existing check for each `Mechanically enforceable`
claim. In the isolated branch or worktree, introduce a temporary violation and
verify that the check goes red; then correct the violation and verify green.
Record the check and both results. If existing checks are missing or provide
incomplete coverage, add or extend a worthwhile check at a preflight-verified
destination. Demonstrate red on a temporary violation and green after correcting
it before using the check to support deletion.

Separate agent execution guidance from durable, human-readable specification
assets. Preserve the spec asset as the source of truth; convert or prune only
the agent-facing claim, and make the check enforce the intended specification.
Rank conversions by clarity of coverage and implementation cost. List claims
left unconverted with the reason; do not imply that they are enforced.

### Prune Rules

- Delete a `Restates` claim only when its source locator or command is recorded,
  the claim matches current `HEAD`, and both independent judgments agree.
- Delete a `Mechanically enforceable` claim only when a demonstrated red→green
  check fully covers that claim. Partial coverage does not permit deletion.
- Keep `Irreducible judgment call` claims by default. Its only permitted
  operations are:
  1. Fix a `STALE` claim against current state.
  2. Consolidate duplicates by keeping one canonical copy and replacing other
     copies with pointers to it.
  3. Move a claim from always-loaded text to on-demand text and add a pointer.
  4. Delete an individual item with its owner's approval, only when its subject
     vanished, a named replacement exists, or the policy was retired.
- Do not delete a claim because it was not opened or appeared unused in session
  history. Session-history counts may inform on-demand moves only.

Before applying any deletions, present the itemized deletion list with each
claim's bucket, evidence, reason, and expected byte delta. Apply the list after
the owner approves it. Each irreducible deletion needs explicit approval for
that item. Keep changes isolated until deletion approval. Record approved but
unapplied items separately.

### Completion and Final Report

Encode recurring failure modes found during the work as tests or lints where
appropriate, then rerun the target repo's full CI and validation gate after all
approved changes. Mark the work complete only when that gate passes; if blocked,
report the audit as incomplete.

Report the target scope and `HEAD`; claim counts by bucket and `STALE` status;
classification disagreements and unresolved setup results; conversions with
their red→green evidence; claims left unconverted; the approved deletion list
and expected versus actual byte delta; and full-gate results. Report bytes of
retained irreducible text explicitly as `effect unmeasured`.

## Cost and Safety

- Prune only after source verification and the approval boundary above;
  inventory-only cuts can remove load-bearing setup notes.
- Work only in the approved target scope and keep changes in an isolated branch
  or worktree until the deletion list is approved.
- Use the agreed time or commit-count ceiling and minimum pilot yield to stop
  before a low-yield full audit.
