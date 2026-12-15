# manual-skills

This package distributes copies with recorded provenance when the source cannot be installed directly as an APM dependency. The [skill inventory](../docs/skill-inventory.md#レーン一覧) lists the current copies and their origins.

- Keep copies from broken packages, retired upstream skills, or articles here when adaptations preserve the original intent. Promote a copy to [catalog](../catalog/README.md) when you maintain your own requirements or operating procedures.
- Author copies under `manual-skills/.apm/skills/**` and record provenance and migration notes in [`manual-skills/upstreams/`](upstreams/).
- The [root manifest](../apm.yml) includes `jey3dayo/apm-workspace/manual-skills#main` in the global rollout. Keep these copies separate from managed upstream dependencies.
- Recheck upstream compatibility before keeping a copy here permanently.
