# Repo-Local APM & MCP Recommendations

Routing policy for choosing global vs. repo-local skills and MCPs. Not a complete inventory; inspect the repository's `apm.yml` and source tree before editing.

## Placement Heuristics

- Global: cross-repo coding/web skills (React, Next.js, TypeScript, UI review) and lightweight cross-repo MCP foundations (notifications, docs lookup, public readers, core agent bridges).
- Repo-local: tools tied to a specific app runtime, browser/session state, UI workflow, infra/presentation toolchain, or repository credential context.

## Recommended Placement by Signal

- Next.js / React / Vite / TypeScript / general frontend (global): keep common web skills global. For browser operation and authenticated verification, use ego lite (`ego-browser`) first on a Mac that has it, otherwise `claude-in-chrome` or Codex Chrome addon. DevTools-specific depth (Lighthouse, performance trace, heap snapshot) has no dedicated ego lite feature, and that gap is not a reason to restore a browser MCP globally.
- Tauri app (`src-tauri`) (repo-local): `tauri-mcp-server`; add browser tooling only if the repo's workflow requires it locally.
- Agentation toolbar (repo-local): `agentation-mcp`.
- **Terraform (`terraform/**/*.tf`, `**/*.tftest.hcl`)** (repo-local): `hashicorp/agent-skills/plugins/terraform/skills/terraform-style-guide`, `hashicorp/agent-skills/plugins/terraform/skills/terraform-test`.
- Marp / slides / presentation sources (repo-local): presentation or Marp skills used by that repository.
- Project-specific DB / SaaS / observability / private API (repo-local): project-specific MCPs scoped to that repository's credentials.
- One-off visual inspection or desktop automation (on-demand): screen automation MCPs only when needed; OS-level screenshots use `screenshot`.

## Repo-Local Exception Documentation

When a repository keeps a tool as an exception to the global default, record the concrete reason in that repository's `apm.yml` or `AGENTS.md` (e.g., "uses Lighthouse audits for perf regression checks"), not just "this is a web app".

## Browser MCPs in Parallel Sessions (T3 Headless Stewards)

- SingletonLock: Chromium allows one browser process per user data directory, so parallel long-lived sessions sharing a browser MCP profile contend on the lock. Any browser MCP kept for parallel agents requires a dedicated persistent profile per repository.
- Interactive Chrome addons are not fleet mechanisms: `claude-in-chrome` (interactive CLI / VS Code; inactive under API-key / `setup-token` auth) and the Codex Chrome addon lack multi-session isolation. Never assume them for headless T3 workers or pass `claude-in-chrome` steps to Codex workers.
- Temporary profiles (`--isolated`): discarded on close, so logins never persist; reserve for unauthenticated checks only.
- Auth & verification boundary: agents never learn or type credential values. Operating a profile's password-manager extension (autofill / passkey) is allowed and is not credential entry. Ask a human for headed sign-in only per `profile × origin` when not signed in (initial or expired) and the extension cannot complete it. Once signed in, opening/reloading pages, triggering SSR, and reading console/network/logs is verification the agent runs itself — never substitute by asking a human to open their everyday Chrome. Selection priority lives in `ai-collaboration` ("ブラウザ操作の選択").
