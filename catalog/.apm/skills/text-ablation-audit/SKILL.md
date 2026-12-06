---
name: text-ablation-audit
description: >-
  Audit agent-facing unstructured text (AGENTS.md, skills, rules, spec docs):
  convert mechanically enforceable prose into code, types, lints, or tests, and
  keep only prose that earns its context window in a blinded ablation eval
  against a pre-registered prune rule（「テキストの棚卸し」「ablation」
  「指示文・スキルの削減」「プロンプトの断捨離」）. Use for evidence-based
  pruning of agent instructions, not intuition-based cuts. Post-change doc drift
  is `docs-review`; auto-memory is `memory-audit`; wording craft itself is
  `writing-for-agents`.
disable-model-invocation: true
---

# Text Ablation Audit

Unstructured agent-facing text is a liability until measured: it rots against
code and can silently hurt model performance. Convert enforceable prose into
executable checks first, then keep only the prose that empirically earns its
context window (based on @poteto's ablation prompt, X, 2026-12-03).

## Model Allocation

- Executor (eval tasks and rule conversion): the model that normally works in
  the target repo (ask the user if unclear). Text value is model-relative —
  evaluating on a stronger model biases toward "text unnecessary" and does not
  transfer.
- Judge: a separate model from a different family in a fresh session, grading
  blinded artifacts only.
- Strongest available model: eval design (rubric, held-out probes, prune rule)
  and verification of `Irreducible judgment call` classifications only.
- Cheap, fast model: optional for drafting the Phase 1 inventory; verify every
  classification before converting or deleting anything.

## Phase 1 — Inventory and Classification (Read-Only)

Confirm the approved target repo and text scope first (exclude unapproved global
configs or sibling repos). List every in-scope agent-facing doc, rule, and skill
with its byte size, and classify each claim into one bucket:

- Restates code, types, or config: facts already readable from a single file or
  command (deletion candidate for eval, not deleted yet).
- Mechanically enforceable: rules expressible as a linter, type/compiler check,
  CI gate, or test.
- Irreducible judgment call: unwritten conventions, architecture/policy
  trade-offs, or load-bearing environment/setup gotchas that code does not state
  (when unsure whether setup prose is load-bearing, classify here and test it in
  the eval).

Done when: every in-scope file and claim has one bucket and byte count recorded
in scratch output (e.g. `tmp/text-ablation-audit/`, uncommitted).

## Phase 2 — Convert Enforceable Rules

Work on an isolated branch or worktree so all changes stay recoverable. Move
enforceable rules into CI, lints, types, or tests first. Prove each check fails
(red) on a violation and passes (green) once compliant. Delete only prose fully
covered by a verified check; leave code-restatement candidates and
root-instruction cuts intact for Phase 3 so mechanical checks and prose ablation
are not confounded.

Done when: every converted rule has a verified red→green check committed as the
shared baseline for all eval conditions.

## Phase 3 — Blinded Ablation Eval

Before running any task, confirm target scope and eval budget with the user, and
pre-register the rubric, held-out stress/probe tests (kept out of the executor's
workspace and prompt), and prune rule (for example: drop the larger text set
unless its median beats the smaller set by at least 2 points). A rule written
after seeing scores is invalid.

- Pick 1–2 representative real tasks from the target repo.
- Build 3 clean commits on top of the Phase 2 baseline that differ ONLY in the
  text under test:
  - A (full): all remaining instructions, skills, and docs.
  - B (domain-only): `Irreducible judgment call` domain guidance only (code
    restatements and non-essential skills/docs removed).
  - C (minimal): minimal root harness required to build and test (0 skills and
    0 extra docs).
- Run 3 fresh, isolated replicates per condition per task. Block leakage from
  user-level configs (`~/.claude/`, `~/.agents/`, `~/.codex/`), parent
  `AGENTS.md`, caches, and auto-memory so each replicate sees only its
  condition's text.
- Audit transcripts for leaks and actual usage: separate files actively opened
  from text merely sitting in the system prompt.

Done when: all replicates for every condition have clean, leak-audited
transcripts and outputs (if budget runs out mid-eval, stop and report partial
state without grading).

## Phase 4 — Blinded Grading and Scorecard

Strip branch names, commit SHAs, condition labels, and notes from diffs and
built artifacts; assign randomized anonymous IDs before passing them to the
separate judge model and held-out automated probes. Report:

- Scores per condition (median and spread) evaluated against the pre-registered
  prune rule.
- Docs and skills never opened in any replicate.
- Concrete cases where extra text measurably helped or hurt.
- Proposed deletions and expected byte delta.

Done when: the scorecard is presented and the user approves applying the prune
rule (unless the user explicitly pre-approved end-to-end execution for the
target repo).

## Phase 5 — Apply the Prune Rule

Delete every file or section that failed the pre-registered rule, keep what
passed, and encode recurring failure modes observed during the eval as tests or
lints instead of adding new prose. Re-run the target repo's full CI / validation
gate and report the final byte delta of agent-facing text.

Done when: deletions and regression checks pass the repo's full gate on the
branch, ready for review/merge.

## Cost and Safety

- Budget: 9 task runs per task (3 conditions × 3 replicates) plus judging. Pilot
  with 1 repo and 1 task before scaling.
- Evidence gate: run the eval before deleting unverified prose — inventory-only
  pruning can drop load-bearing setup instructions.
- Approval boundary: keep all edits on a branch/worktree until the user approves
  the scorecard, and touch only setups the user explicitly approved as targets.
