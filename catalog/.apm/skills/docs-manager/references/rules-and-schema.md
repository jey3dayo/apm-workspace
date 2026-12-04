# Docs Manager Rules & Config Schema

## Default Effective Rules (no `.docs-manager-config.json`)

- `docs_root`: `./docs` / `project_type`: `generic` / `metadata_profile`: `legacy`
- Legacy metadata fields: `最終更新` (`YYYY-MM-DD`), `対象`, `タグ`
- Required tag prefixes: `category/`, `audience/` (separator: `, `)
- Size limits (lines): `ideal: 300`, `acceptable: 500`, `warning: 1000`, `maximum: 2000`
- Link validation: enabled unless explicitly disabled in config

## `.docs-manager-config.json` Schema

```json
{
  "docs_root": "./docs",
  "project_type": "generic",
  "metadata_profile": "okf",
  "required_tags": ["category/", "audience/"],
  "optional_tags": ["environment/"],
  "tag_separator": ", ",
  "size_limits": {
    "ideal": 300,
    "acceptable": 500,
    "warning": 1000,
    "maximum": 2000
  },
  "metadata_format": {
    "frontmatter": true,
    "required_fields": ["type"],
    "recommended_fields": [
      "title",
      "description",
      "resource",
      "tags",
      "timestamp",
      "audience",
      "owner"
    ],
    "date_field": "timestamp",
    "date_format": "YYYY-MM-DD"
  },
  "link_validation": { "enabled": true },
  "custom_rules": { "required_files": [], "update_frequency": {} }
}
```

`metadata_profile` values: `"okf"` (YAML frontmatter canonical), `"legacy"` (body metadata block), `"none"` (metadata/tag validation and OKF conversion disabled).

## OKF Frontmatter Shape

```yaml
---
type: guide # guide | reference | adr | runbook | spec
title: Document Title
description: One-line summary
tags: [category/architecture, audience/developers]
timestamp: 2026-01-01
---
```

## Splitting Guidelines

When a doc exceeds `warning`/`maximum`: split by topic, audience, or layer (overview → guide → reference), keep an index with valid relative cross-links, and re-run link validation after moving sections.
