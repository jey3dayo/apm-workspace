---
name: web-research
description: >-
  Research current public facts, comparisons, or X/Twitter signals with citations; parallelize large
  investigations. Read a known X post by URL/ID/handle with `read-x-posts`.
---

# Web Research

Default to public sources; stop and confirm before authenticated browsing, form submission, paid APIs, or internal sources (exception: optional xAI X search below when `XAI_API_KEY` is configured).

## Workflow

1. Clarify the question, audience, time horizon, and required source types.
2. Size the task:
   - Small (1–2 sources, single fact check): collect directly in the main session.
   - Large (comparison/report with independent angles): split into 2–5 disjoint subtopics and dispatch parallel `model: sonnet` subagents (each follows Collection & Evidence Rules, stops once load-bearing claims have primary sources or reports the gap, and writes findings with quotes/URLs to `tmp/research_<topic>/findings_<subtopic>.md`). Parent reads all findings and owns synthesis, re-checking, and ranking.
3. Re-check load-bearing claims (anything that would change the recommendation) directly against primary sources — especially claims of state (unresolved/deprecated/default), absence, and version applicability. Unreachable primary sources must be labeled as inference with the gap named.
4. Synthesize an in-chat brief (or save under `tmp/research_<topic>/` when requested) covering recommendation, findings ranked by evidence strength, source map, X/Twitter signal (if searched), and gaps/caveats.

## Collection & Evidence Rules

- Search & fetch: use built-in web search (`WebSearch`/`web_search`, narrowed with `site:<domain>`) and `ax` (`ax agent-context` once first) or `WebFetch` (browser tools only for JS-required pages). Prefer `gh` CLI for GitHub repos/issues/PRs/releases. Note metadata-only limits on YouTube/RSS.
- Login-walled / X (Twitter): without login, fetchers see only indexed fragments (`site:x.com` + `site:twitter.com`, cite as excerpts with handle + direct URL).
- Optional xAI Responses API (`x_search`): run `scripts/x-search.sh "<question>" [--handles a,b] [--from YYYY-MM-DD] [--to YYYY-MM-DD]` (UTC inclusive, max 3 calls per task — billed per post). Cite only URLs under "Cited in answer" (open "Other URLs" before citing), report `x_posts_fetched`, and never log keys. On any non-zero exit, the caller silently falls back to the above `site:` searches.
  - If `XAI_API_KEY` is missing, the script retries once via `dotenvx run` when available with a readable `${XDG_CONFIG_HOME:-$HOME/.config}/.env.secrets`. Missing key or `XAI_MODEL` exits 2 before any API call. `XAI_MAX_TURNS` defaults to 2.
- Evidence: separate observed facts from inference; cite URLs and dates when recency matters; rank official/primary docs > reputable journalism/experts > social signals; never save secrets in research files.
