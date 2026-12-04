---
name: find-skills
description: Helps users discover and install agent skills when they ask questions like "how do I do X", "find a skill for X", "is there a skill that can...", or express interest in extending capabilities. This skill should be used when the user is looking for functionality that might exist as an installable skill.
---

# Find Skills

Discover and evaluate open-ecosystem agent skills (`npx skills` / https://skills.sh/), then hand off installation to `apm-usage`.

## Commands

- `npx skills find [query] [--owner <owner>]` — search skills by keyword / GitHub owner
- `npx skills check` / `npx skills update` — check/update skills (do NOT use `npx skills add`: it writes directly into deployed targets and bypasses APM)

## Workflow

1. Identify domain and specific task; check the [skills.sh leaderboard](https://skills.sh/) first (e.g., `vercel-labs/agent-skills`, `anthropics/skills`).
2. If not covered, run `npx skills find <specific keywords> [--owner <owner>]` (try synonyms like `deploy` / `ci-cd` if needed).
3. Verify quality before recommending — never recommend from search hits alone:
   - Installs: prefer 1K+; cautious below 100
   - Source reputation: prefer official orgs (`vercel-labs`, `anthropics`, `microsoft`)
   - GitHub stars: skeptical below 100 stars
4. Present options with: skill name & purpose, install count & source, skills.sh id for `apm-usage` (e.g. `vercel-labs/agent-skills@react-best-practices`; `apm-usage` resolves it to an APM path ref — do not assume identical syntax), and `https://skills.sh/<owner>/<repo>/<skill>` link.
5. Install via `apm-usage`: assign a lane in its Install Gate first, then install through that lane (root `apm.yml` + Fast Path 6 for `global-dependency`, or target repo's `apm.yml`).
6. If nothing fits, state so, offer direct help, or suggest authoring a skill in the right lane via `apm-usage`.
