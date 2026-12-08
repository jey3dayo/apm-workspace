---
name: docs-review
description: "User-invoked only (`/docs-review`). Review which project entrypoint documents (AGENTS.md, CLAUDE.md, llms.txt, TODO.md, DESIGN*.md, README.md, CHANGELOG.md, docs/**) drifted after a change and propose update candidates before editing（「docs drift」「ドキュメントの陳腐化チェック」）. Writing DESIGN.md rules themselves is `design-md-workflow`. CHANGELOG.md maintenance is `todo-changelog-ops`."
disable-model-invocation: true
---

# Docs Entrypoint Review

Identify which entrypoint documents drifted from a change and propose updates before editing (edit only after confirmation or explicit upfront request).

## Workflow

Delegate steps 1–4 to a read-only subagent (Claude Code: Agent tool with `model: sonnet`), passing the user request and change summary (no conversation access). It returns the step 4 table without editing. The parent verifies `update`/`ask` rows, presents the table, and runs step 5 after confirmation.

### 1. Understand the Change

Inspect user request, `git status` / `git diff`, touched files, and related config/routes/commands/screens/workflows. Classify as one of: implementation, refactor, configuration, operations, UI rule, design system, release-visible behavior, or docs-only cleanup.

### 2. Inventory Entrypoint Documents

Scan repo root and guidance directories for `AGENTS.md`, `CLAUDE.md`, `llms.txt`, `TODO.md`, `DESIGN.md`, `DESIGN_REVIEW.md`, `README.md`, `CHANGELOG.md`, `docs/**`. Propose creating a missing doc only when durable knowledge has no existing owner.

### 3. Classify Ownership

| Knowledge / change type                            | Owner                                                                    |
| -------------------------------------------------- | ------------------------------------------------------------------------ |
| Agent behavior, repo rules, dev workflow           | `AGENTS.md`, `CLAUDE.md`                                                 |
| AI-facing index or short repo map (not a runbook)  | `llms.txt`                                                               |
| Unfinished work, follow-ups, known gaps            | Existing tracker (`todo.txt` / issues / `TODO.md`; `todo-changelog-ops`) |
| Durable reusable UI / visual-system rule           | `DESIGN.md`                                                              |
| Design review process, routing, exceptions, escal. | `DESIGN_REVIEW.md`                                                       |
| User-facing setup, usage, architecture, operations | `README.md`, `docs/**`                                                   |
| Release-visible behavior / user-facing history     | `CHANGELOG.md`                                                           |

Hand off instead of routing here: `DESIGN.md` / `DESIGN_REVIEW.md` split details → `design-md-workflow`; broad doc creation/repair/metadata/tags/size/links → `docs-manager` (optional skill when installed).

### 4. Recommend Before Editing

Output a table covering every inventoried document:

| file     | judgment                  | reason                                     | proposed change              |
| -------- | ------------------------- | ------------------------------------------ | ---------------------------- |
| `<path>` | `update` / `skip` / `ask` | `<concrete reason affected or unaffected>` | `<minimal edit or question>` |

- `update`: existing guidance drifted or new reusable knowledge has a clear owner
- `skip`: contract, audience, and SSoT unaffected (state concrete reason, not "not touched")
- `ask`: ownership, wording, or SSoT is ambiguous

Prefer fewer, higher-confidence updates; keep each fact in one owner unless audiences differ.

### 5. Edit After Confirmation

Preserve language, structure, and detail level; apply the smallest durable edit; move facts only when current ownership is clearly wrong; run relevant repo format/check/test tasks. Report what changed, what was skipped and why, and any open `ask` items.
