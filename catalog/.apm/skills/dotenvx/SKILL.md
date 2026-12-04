---
name: dotenvx
description: >-
  dotenvx env files: `dotenvx run`, `encrypted:` values, `.env.*` loading, env drift,
  key rotation (`.env.keys`, no `rotate` command in 2.x; the 1Password step goes to 1password),
  and sanitizing shells where dotenvx/mise injection pollutes aws, terraform, cdk,
  gh or an AWS credential helper.
---

# dotenvx

Decide whether a command runs inside dotenvx, outside dotenvx, or in a sanitized clean environment. Never print decrypted secrets — show only presence, filenames, key names, or masked prefixes.

## Core Rule & Workflow

- Inside dotenvx: app/runtime commands needing project secrets (`dotenvx run -f <env-file> -- <command>`).
- Outside dotenvx: tooling/auth (`aws`, `terraform`, `cdk`, `gh`, `git`, `mise`, AWS credential helpers) unless the repo explicitly requires decrypted app env.
- Polluted shell: if `AWS_*` / `GITHUB_*` look like `encrypted:...`, sanitize before running (`printenv AWS_PROFILE AWS_DEFAULT_PROFILE AWS_REGION AWS_DEFAULT_REGION`, then run non-shim `AWS_BIN="$(mise which aws 2>/dev/null || command -v aws)"` with `env -u AWS_PROFILE -u AWS_DEFAULT_PROFILE -u AWS_REGION -u AWS_DEFAULT_REGION -u AWS_ACCESS_KEY_ID -u AWS_SECRET_ACCESS_KEY -u AWS_SESSION_TOKEN AWS_PROFILE=<p> AWS_REGION=<r> AWS_DEFAULT_REGION=<r> "$AWS_BIN" sts get-caller-identity`; see `references/aws-cli-dotenvx.md`). Verify with read-only checks first.

## Recipes

- Separate `.env.keys` ordering: pass `-fk .env.keys` _before_ `-f .env`:
  ```bash
  dotenvx set KEY "$val" -fk .env.keys -f .env
  dotenvx get KEY -fk .env.keys -f .env >/dev/null
  ```
- One-time dashboard secrets without entering transcript: have the user copy to clipboard (or click the page copy button without reading/screenshotting the page), verify format via `pbpaste | grep -Ecx '<regex>'` (expect `1`), then `dotenvx set <KEY> "$(pbpaste)" -f .env`.
- Keep private keys in `.env.keys` (dotenvx 2.25.0+): pass `--no-native` when creating a new keypair (otherwise keys go only to the OS secret store); recover via `dotenvx native down -f <env-file>`.
- `MISPAIRED_PRIVATE_KEY` triage: before rotating, compare the first 8 hex chars of `DOTENV_PUBLIC_KEY` in `.env` against `dotenvx keypair -fk .env.keys --format json`; if they match, retry with `-fk .env.keys -f .env` ordering.
- Key rotation (2.x has no `rotate` command): run back-to-back with `--no-native` (file is plaintext between decrypt and encrypt; never stage in between):
  ```bash
  dotenvx decrypt -f .env.production -fk .env.keys --no-native
  sed -i '' '/^DOTENV_PUBLIC_KEY_PRODUCTION/d' .env.production
  sed -i '' '/^DOTENV_PRIVATE_KEY_PRODUCTION/d' .env.keys
  dotenvx encrypt -f .env.production -fk .env.keys --no-native
  dotenvx get <KEY> -f .env.production -fk .env.keys --no-native >/dev/null
  ```
  Update the `.env.keys` attachment in 1Password via `1password`.
- Inspect keys safely (`-o` prints key name only): `rg -n -o '^[A-Z0-9_]+=' .env .env.* 2>/dev/null` (or `=encrypted:` for encrypted keys).

## Guardrails

- Never load encrypted `.env.*` via `source` or `export $(...)`. Keep `.env.keys` and plain secret files gitignored; use separate keypairs per environment.
- Decryption failure _only_ inside a git worktree usually means `.env.keys` was not copied — fix via `git-worktree` (`wt.copy` or `scripts/copy-env-files.sh`).
