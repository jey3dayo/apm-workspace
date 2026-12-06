---
name: docs-manager
description: >-
  Docs governance: validate and fix Markdown docs against metadata, OKF / YAML
  frontmatter, tag, link and size rules (`.docs-manager-config.json`), and convert docs
  to OKF when the project opts in. Which docs drifted after a change is docs-review.
  CHANGELOG.md entry maintenance is todo-changelog-ops.
---

# Docs Manager

Optional repository-scoped skill for docs governance (broken links, OKF / YAML frontmatter, tags, size limits). Target `ARGUMENTS` if given, otherwise `docs_root` from `.docs-manager-config.json`. Never write new prose content or touch code comments; leave ambiguous fixes for user/parent decision; never commit or push.

Out of scope: `CHANGELOG.md` entry maintenance (`todo-changelog-ops`), recurring audit definitions under `docs/prompts` (`scheduled-audit-ops`), prose copyediting only, 1-file summary, design-content review.

## First Pass

Determine effective rules (`docs_root`, `project_type`, `metadata_profile`, metadata fields, required tags, tag separator, size limits, link validation). Defaults and schema: [references/rules-and-schema.md](references/rules-and-schema.md).

- `metadata_profile: none`: never validate/add metadata/frontmatter/tags or propose OKF conversion (if user asks for OKF, report the config opt-out and stop).
- No config + user asks for OKF / YAML frontmatter: treat as `metadata_profile: okf` and add minimal frontmatter preserving existing prose.

## Validation Order

1. Configuration: `.docs-manager-config.json` presence and `docs_root`.
2. Metadata: date, audience, tags, format. Under `okf`, YAML frontmatter is SSoT (`type` required; `title`/`description`/`resource`/`tags`/`timestamp`/`audience`/`owner` recommended; `timestamp`=`最終更新`, `tags`=`タグ` aliases; body metadata warns only on conflict). Non-OKF governance follows config.
3. Tags: required prefix, separator, vocabulary (vocabulary applies to tag values only; `対象`/`Audience` only when explicit; if undefined, check prefix + separator only).
4. Size: line thresholds (`acceptable` → improvement candidate, `warning` → warn, `maximum` → split required).
5. Links (unless disabled): run project link checker or `npx markdown-link-check` over `ARGUMENTS` if given, otherwise over `docs_root` and `.claude`. Check internal paths, heading anchors (verify real file), external URLs (301/302 → canonical URL), and image paths. Repair at cause (update moved path/anchor, replace dead URL or rewrite sentence without link; prefer relative internal links and permanent external URLs) and re-run until clean.
6. Project-Specific Rules: `custom_rules.required_files` and `update_frequency` (missing files are reported as missing, not stale).

## Editing & Reporting

- Create: skeleton only (title, metadata, required tags, verified links); leave prose to caller.
- Update/Repair: state evidence (`git diff`, code, config), edit in-place without duplicate sections or overwriting human prose/judgments. Propose before large restructuring; move/split files only when requested (repairing all affected links).
- OKF migration: preserve body; separate OKF metadata hunks from prose hunks on dirty diffs.
- Report: outcome first (link-check before/after, passing metadata rules), 1-line summary per changed file, unfixable links/ambiguous items with reason, and exact commands run with results.
