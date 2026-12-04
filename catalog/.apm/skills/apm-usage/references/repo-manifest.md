# Repo-Local Manifest — Scan and Create/Clean Up `apm.yml`

Scan a repository, choose repo-local APM dependencies from concrete source-tree signals, and create or clean up its `apm.yml` without copying global preferences locally. Never edit the APM workspace's root `apm.yml` or global lockfiles through this reference.

Placement heuristics and the signal-to-package mapping live in `repo-local-mcp.md`. First-time consumer setup (`.gitignore`, lint/format excludes for install targets and `apm.lock.yaml`) lives in `preinstall-checklist.md`. Entry formatting lives in `manifest-style.md`.

## Workflow

1. **Inspect**: check `git status --short`, read existing `apm.yml`, and scan signals with `rg --files` (`package.json`, `next.config.*`, `vite.config.*`, `src-tauri/**`, `terraform/**/*.tf`, `**/*.tftest.hcl`, `wrangler.toml`, presentation sources). On a repository's first `apm install`, walk `preinstall-checklist.md` first.
2. Scope: map signals via `repo-local-mcp.md`. Keep common web skills global unless the user explicitly asks to localize them, and treat browser MCPs separately from web skills.
3. Edit `apm.yml`: preserve existing metadata (`name`, `version`, `description`, `author`, `targets`, `includes`, `scripts`), merge dependencies without duplicates per `manifest-style.md`, remove obsolete global-common entries, and ensure `targets:` covers every runtime used in the repo (see `SKILL.md` Install Gate).
4. Verify: run `apm install --dry-run` (no `--target` override) first so every declared target is exercised; run `apm install` only when asked to install/distribute. Report unpinned dependency warnings.
5. **Report**: list changed files, installed skills/MCPs, unrelated dirty files, and whether generated targets (`.agents/skills/**`, `apm.lock.yaml`, `.gitignore`, `apm_modules/`) changed.

## Safety

- Never hand-edit `.agents/skills/**` or `apm_modules/**`, and do not delete generated APM output unless explicitly asked.
- Merge carefully when `apm.yml` has unrelated local edits; prefer dry-run unless install/distribution was requested.
- Keep `apm.yml` minimal — only what is specific to the repository.
