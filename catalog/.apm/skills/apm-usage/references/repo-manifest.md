# Repo-Local Manifest — Scan and Create/Clean Up `apm.yml`

Scan the current repository, choose repo-local APM dependencies from concrete source-tree signals, and create or update the repository's `apm.yml` without turning common global preferences into local clutter.

Never edit global APM manifests through this reference. Use the rest of this
skill for the APM workspace's root `apm.yml`, global lockfiles, and global deployment.

## Policy

- Keep web/common coding skills global when they match the user's normal day-to-day work.
  - Do not add React, Next.js, TypeScript, UI review, or general frontend best-practice skills to repo-local `apm.yml` by default.
- Treat browser MCPs separately from web skills.
  - `chrome-devtools` is already distributed globally. It is being migrated to ego lite in stages and is no longer the main line for browser operation.
  - On a Mac that has ego lite, use `ego-browser` first for ordinary browser operation and authenticated verification; otherwise prefer `claude-in-chrome` or the Codex Chrome addon (click, form input, screenshot, console check) when available and sufficient.
  - While it remains distributed, `chrome-devtools` can still be used for DevTools-specific depth (Lighthouse audit, performance trace, heap snapshot) or for repeatable browser verification where ego lite is not available. Do not treat that depth as a reason to keep it: ego lite has no dedicated feature for it, and the global distribution is still planned for removal.
  - Transitional exception: repositories operated by parallel T3 stewards that still declare repo-local `chrome-devtools` with a per-product profile may keep using it for authenticated verification while the declaration remains, regardless of runtime Chrome-integration availability (`claude-in-chrome` in Claude sessions, the Codex Chrome addon in Codex sessions). The priority is stated in the always-loaded `ai-collaboration` instructions; the parallel-session details are in `repo-local-mcp.md`.
- Prefer repo-local dependencies for narrower, runtime-specific, infra-specific, presentation-specific, or credential-scoped tools.
  - Terraform skills belong near repositories that actually own Terraform modules, environments, or `.tftest.hcl` tests.
  - Tauri tools belong near repositories that actually own `src-tauri`.
  - Marp/slides/presentation skills belong near repositories that actually contain presentation sources.
  - Project-specific database, SaaS, observability, or private API MCPs belong near the project that owns their credentials and assumptions.
- Existing repo-local entries that no longer match the policy should be removed from `apm.yml`, but do not delete generated targets unless the user explicitly asks.

Read `recommendations.md` when mapping repository signals to package refs.
Read `preinstall-checklist.md` before a repository's first `apm install`, to check `.gitignore` and lint/format excludes for the install target directories, and the lockfile/yamllint interaction.

## Workflow

1. Inspect the repository before editing.
   - Check `git status --short`.
   - Read existing `apm.yml` if present.
   - On a repository's first `apm install`, walk `preinstall-checklist.md` before running install.
   - Search signals with `rg --files`, including `package.json`, `next.config.*`, `vite.config.*`, `src-tauri/**`, `terraform/**/*.tf`, `**/*.tftest.hcl`, `wrangler.toml`, `*.md`, and presentation sources.
2. Decide dependency scope.
   - Keep global-common web skills out of repo-local manifests unless the user explicitly asks to localize web skills too.
   - Treat MCPs separately from skills; `chrome-devtools` is a browser runtime tool, not a lightweight web skill.
   - Add repo-local skill package refs only when a repository signal matches the recommendation table.
   - Add repo-local MCPs only when the tool depends on that repository's runtime, credentials, browser/session state, or local service state.
3. Create or update `apm.yml`.
   - Preserve existing name, version, description, author, targets, includes, and scripts when present.
   - Merge dependencies without duplicates.
   - Write entries per `manifest-style.md` (form, ref, transport, comments).
   - Remove entries made obsolete by the policy, especially web/common skills that should stay global.
   - Keep the repository's existing target style, then add every runtime the repository actually uses (see this skill's Install Gate).
4. Verify the manifest.
   - Run `apm install --dry-run` (no `--target` override) first, so every manifest target is exercised.
   - If the user asked to install/distribute, run `apm install`.
   - Report unpinned dependency warnings; do not hide them.
5. Report results.
   - List changed files.
   - List installed skills/MCPs.
   - Mention existing dirty files not owned by this task.
   - State whether generated `.agents/skills/**`, `apm.lock.yaml`, `.gitignore`, or `apm_modules/` changed.

## Safety

- Do not hand-edit `.agents/skills/**` or `apm_modules/**`.
- Do not delete generated APM output as cleanup unless the user explicitly asks.
- Do not overwrite unrelated local edits. If `apm.yml` already has unrelated user changes, merge carefully.
- Prefer dry-run only unless the request clearly says to install, distribute, or place the APM setup.
- Keep the resulting `apm.yml` small. A local manifest is useful when it expresses what is special about the repository.
