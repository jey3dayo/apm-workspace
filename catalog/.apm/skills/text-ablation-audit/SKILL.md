---
name: text-ablation-audit
description: >-
  Audit agent-facing unstructured text (AGENTS.md, skills, rules, spec /
  architecture markdown), convert mechanically enforceable prose into code,
  types, lints and tests, and prove with a blinded ablation eval (full /
  domain-only / minimal text, 3 fresh replicates each, separate judge model)
  which text actually earns its context window; delete only what fails a
  pre-registered prune rule（「テキストの棚卸し」「ablation」「指示文・スキルの削減」
  「プロンプトの断捨離」）. Based on @poteto's ablation prompt (X, 2026-12-03).
  Not for deleting text on intuition, and never run the prune phase against a
  setup the user has not approved as the target.
---

# Text Ablation Audit

Unstructured agent-facing text is a liability until measured: it can silently
hurt model performance, and it rots against the code it describes. This skill
replaces as much of it as possible with executable enforcement, then keeps
only the prose that empirically earns its context window.

## Model Allocation

- Executor (runs the eval tasks and the conversion work): the model that
  normally works in the target repo. Text value is model-relative — results
  measured on a stronger model do not transfer to the model that actually
  does the work, and bias toward "text unnecessary".
- Judge: a separate model from a different family than the executor, grading
  blinded artifacts only.
- Strongest available model: only for eval design (rubric, prune rule) and
  for classifying claims as irreducible judgment calls.
- A cheap, fast model may draft the Phase 1 inventory; classification is
  verified before anything is converted or deleted.

## Phase 1 — Inventory and Classification

List every agent-facing doc, rule and skill file in the repo with its byte
size. Classify each claim in the text into exactly one bucket:

- Restates code or types: delete candidate (the code is the source of truth).
- Mechanically enforceable: convert into a linter, compiler check, typed
  API, or test, then delete the prose.
- Irreducible judgment call: candidate to keep, only if concise.

## Phase 2 — Convert and Prune

Move enforceable rules into CI / lints / tests first and confirm the checks
actually fire. Only then delete the dead prose, and shrink root instructions
to what automated checks cannot catch. Do all of this on a branch or worktree
so every deletion stays recoverable until the eval verdict is in.

## Phase 3 — Blinded Ablation Eval

- Pick 1–2 representative real tasks from the repo with an objective rubric
  and stress tests.
- Pre-register the prune rule before running anything (for example: drop the
  larger text set unless its median beats the smaller set by at least 2
  points). A rule written after seeing scores is not a rule.
- Run 3 fresh, isolated replicates per condition, on clean commits that
  differ ONLY in the text under test:
  - A: full current instructions / skills
  - B: domain-only instructions
  - C: minimal root instructions only (0 skills / extra docs)
- Audit the transcripts for leaks: verify which files were actually opened
  versus merely sitting in the system prompt.

## Phase 4 — Grading and Scorecard

Grade blinded diffs and built artifacts only — strip branch names, SHAs and
notes — using the separate judge model plus automated probe tests. Report:

- Scores per condition (median and spread), against the pre-registered rule.
- Which docs / skills were never opened in any replicate.
- Where extra text measurably hurt, and where it measurably helped.

## Phase 5 — Apply the Prune Rule

Delete everything that fails the pre-registered rule, keep what passed, and
turn recurring failure modes into tests or lints — not new prose. Re-run the
repo's normal gate (CI) after the prune and report the final byte delta of
agent-facing text.

## Cost and Safety

- The full eval is 9 task runs plus judging. Pilot with 1 repo and 1 task
  before scaling; stop and report if the budget runs out mid-eval rather
  than grading partial replicates.
- Never skip the eval and delete on the inventory alone: an unguarded run of
  this procedure can delete setup files that are still load-bearing.
- Deletions stay on a branch until the user has seen the scorecard, unless
  the user explicitly approved full-send for the target repo.
