# Tool Management & Troubleshooting

## Version Pinning Policy

- Committed repo configs and CI: resolve the newest acceptable version first, then pin concrete versions (`node = "24"`, `"npm:prettier" = "3.9.6"`, `"pipx:yamllint" = "1.38.0"`). No floating channels in CI.
- `pipx:` with dependency-age controls (`minimum_release_age`): pip fallback passes `--uploaded-prior-to` (requires modern pip). Verify `mise latest` against upstream registries when age policy lags behind releases.
- pnpm exception: keep version only in `package.json` `packageManager`, omit pnpm from `[tools]`, and set `[settings] idiomatic_version_file_enable_tools = ["pnpm"]`. Never use `npm:pnpm` (breaks on modern pnpm) or corepack (removed from Node 25+); pnpm 10+ `managePackageManagerVersions` makes a `mise.toml` pin a drifting duplicate.

## Troubleshooting

- Tool not found / wrong binary: check `mise ls`, `mise which <tool>`, and ensure `eval "$(mise activate zsh)"` runs _after_ other `PATH` edits so shims come first. Use `mise x -- <cmd>` in directories without mise config.
- macOS `.app` Gatekeeper error on `github:` backend ("damaged and can't be opened"): tar extraction can materialize AppleDouble `._*` files and break the codesign resource seal (Developer ID + hardened runtime, e.g., `terminal-browser`). Fix after install/upgrade:
  ```bash
  find <app-bundle> -name "._*" -delete
  codesign --verify --deep --strict <app-bundle>
  spctl --assess --type execute <app-bundle>
  ```
  This is not a quarantine xattr issue. If macOS moved the app to Trash, reinstall via `mise uninstall` / `mise install`.
