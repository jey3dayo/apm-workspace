# manual-skills

Use this package when symlinks, packaging quirks, or upstream layouts prevent normal APM rollout. The [skill inventory](../docs/skill-inventory.md#レーン一覧) lists the current copies and their origins.

- Author copies under `manual-skills/.apm/skills/**` and record provenance and migration notes in [`manual-skills/upstreams/`](upstreams/).
- The [root manifest](../apm.yml) includes `jey3dayo/apm-workspace/manual-skills#main` in the global rollout. Keep these copies separate from managed upstream dependencies.
- Recheck upstream compatibility before keeping a copy here permanently.
