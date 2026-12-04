# Fixed-SHA regression fixtures

Use when a regression claim requires proving red before the fix and green after without touching the shared checkout.

## Build the fixture

1. Record the full base SHA and extract into a scratch dir (`git archive <full-sha> | tar -x -C <fixture-root>`). Never switch the shared checkout.
2. Keep dependencies self-contained inside the fixture (offline frozen install with local `node_modules` and store). If unavailable offline, stop rather than falling back to a shared store.
3. Run `python3 <orchestrator-worker-skill-root>/scripts/check-fixture-isolation.py <fixture-root>` (`catalog/.apm/skills/orchestrator-worker` in source; same relative `scripts/` when deployed).
4. A shared dependency tree is an exceptional mode allowed only under an OS-enforced read-only mount/sandbox (verify OS/sandbox config; clean Git status, frozen lockfile, or file modes do not prove writes are denied). Never report checker-rejected external links as fixture-contained.

## Prove red and green

- Reuse the same fixture SHA and dependency tree for both runs; overlay only the regression test and target source. Invoke the local runner directly (e.g. `./node_modules/.bin/vitest run <focused-test>`), never a package-manager command that could resolve/install deps.
- Record `package.json` + lockfile hashes before/after each run and resolved runner/package real paths + versions from the fixture dir; all must stay identical across red and green. Reject red if the failure is not the intended assertion.
- Checker scope: rejects external `node_modules`, root/nested `.pnpm-store`, and shallow `.pnpm` / unscoped / `@scope/package` links (inspects in-fixture `@scope` one level deep); prunes `node_modules`, stores, VCS, caches, and build outputs (path-containment check only, not OS write proof).
- If a scratch nested `biome.json` leaks into repo format scans, rename it to `.fixture-disabled` in the scratch copy or target explicit repo files — never alter tracked config.
