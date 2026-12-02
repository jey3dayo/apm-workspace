---
name: dotenvx
description: >-
  dotenvx env files: `dotenvx run`, `encrypted:` values, `.env.*` loading, env drift,
  key rotation (`.env.keys`, no `rotate` command in 2.x; the 1Password step goes to 1password),
  and sanitizing shells where dotenvx/mise injection pollutes aws, terraform, cdk,
  gh or an AWS credential helper.
---

# dotenvx

Decide whether a command runs inside dotenvx, outside dotenvx, or in a sanitized clean environment.

## Core Rule

- App/runtime commands that intentionally need project secrets run inside dotenvx: `dotenvx run -f <env-file> -- <command>`.
- Infrastructure/auth/tooling commands (`aws`, `terraform`, `cdk`, `gh`, `git`, `mise`, AWS credential helpers) run outside dotenvx unless the repo explicitly requires decrypted app env.
- A shell where `AWS_*`, `GITHUB_*`, or other tool credentials look like `encrypted:...` is polluted: sanitize to a clean env before running the tool.
- Show only presence, file names, key names, or masked values — never a decrypted secret.

## Workflow

1. Classify the command: app/runtime (server start, app tests, scripts reading project env) or tooling/auth.
2. Inspect env loading sources: relevant `.env*`, `mise.toml`, task definitions, `encrypted:` values, mise auto-loading.
3. Apply the Core Rule. For a polluted shell, use a clean env or the non-shim binary path.
4. Verify with a harmless read-only command first: `sts get-caller-identity` for AWS; a non-secret health/version or dry-run command for dotenvx app env.
5. Report only the command shape, selected env file, and pass/fail signal.

## AWS and Credential Helpers

When AWS CLI, Terraform, CDK, or an AWS credential helper is involved, also follow the repo's AWS profile/account selection guidance (or its credential-helper skill, if one is enabled). This skill owns the sanitation step before invoking those tools.

Before AWS execution, inspect these names without printing secrets:

```bash
printenv AWS_PROFILE AWS_DEFAULT_PROFILE AWS_REGION AWS_DEFAULT_REGION 2>/dev/null
```

If any selected value is encrypted or inherited from app dotenvx config, the shell is polluted — run AWS from a clean environment with the profile/region chosen for the task:

```bash
AWS_BIN="$(mise which aws 2>/dev/null || command -v aws)"
env -u AWS_PROFILE -u AWS_DEFAULT_PROFILE \
  -u AWS_REGION -u AWS_DEFAULT_REGION \
  -u AWS_ACCESS_KEY_ID -u AWS_SECRET_ACCESS_KEY -u AWS_SESSION_TOKEN \
  AWS_PROFILE=<profile> \
  AWS_REGION=<region> \
  AWS_DEFAULT_REGION=<region> \
  "$AWS_BIN" sts get-caller-identity
```

Prefer the non-shim AWS binary when a `mise` shim or repo task injects dotenvx values; `mise which aws` resolves the real binary behind the shim. The same recipe with its failure signature and a reporting checklist is in `references/aws-cli-dotenvx.md`.

## dotenvx Recipes

Run a command with decrypted app env:

```bash
dotenvx run -f .env.development -- pnpm run dev
dotenvx run -f .env.staging -- pnpm run test
```

When an encrypted `.env` has a separate `.env.keys` file, pass the key file before
the env file for mutation and verification commands:

```bash
dotenvx set SLACK_BOT_TOKEN "$slack_token" -fk .env.keys -f .env
dotenvx get SLACK_BOT_TOKEN -fk .env.keys -f .env >/dev/null
```

When the user holds a new secret value (a token shown once in a dashboard), have them copy it
to the clipboard and pass it as `"$(pbpaste)"`, so the value never enters the transcript.
If the value is on a page in a browser the agent drives, the agent can press the page's copy
button itself, but must not screenshot or read that page, and must not leave it before copying.
Check the format first, printing only a count or yes/no, never the value; if it does not
match, stop and ask for a fresh copy instead of writing it. A repo with no `.env.keys` still
accepts `set` when `.env` already has `DOTENV_PUBLIC_KEY`; confirm with `get … >/dev/null`.

```bash
pbpaste | grep -Ecx '<token-regex>'   # expect 1; never print the clipboard
dotenvx set <KEY> "$(pbpaste)" -f .env
dotenvx get <KEY> -f .env >/dev/null && echo ok
```

The first `encrypt` or `set` on a new env file creates its keypair. Since 2.25.0 the
private key then goes only to the OS secret store, with no error, so 1Password, CI,
other machines and worktree copies cannot decrypt the file. Keys stay in `.env.keys`
here: pass `--no-native` when creating a key, and move one that landed in the store
with `dotenvx native down -f <env-file>`. Existing keys already in `.env.keys` keep
working without the flag.

If `dotenvx set` fails with `MISPAIRED_PRIVATE_KEY`, do not assume the stored
secrets are corrupt. First verify whether `.env`'s `DOTENV_PUBLIC_KEY` matches
the public key derived from `.env.keys`, while printing only short prefixes:

```bash
env_public_prefix=$(
  sed -n 's/^DOTENV_PUBLIC_KEY="\{0,1\}\([0-9a-f]\{8\}\).*/\1/p' .env
)
derived_public_prefix=$(
  dotenvx keypair -fk .env.keys --format json |
    python3 -c 'import json,sys; print(json.load(sys.stdin).get("DOTENV_PUBLIC_KEY","")[:8])'
)
printf 'env_public_prefix=%s\n' "$env_public_prefix"
printf 'derived_public_prefix=%s\n' "$derived_public_prefix"
```

If the prefixes match, retry with `-fk .env.keys -f .env` ordering before
rotating keys or replacing `.env.keys`.

### Key rotation

dotenvx 2.x has no `rotate` command (removed in 2.0.0). Rotate by re-encrypting
under a fresh keypair. Since 2.25.0, `encrypt` stores a new private key in the OS
secret store by default, so a repository that keeps keys in `.env.keys` passes
`--no-native` on every step:

```bash
dotenvx decrypt -f .env.production -fk .env.keys --no-native
sed -i '' '/^DOTENV_PUBLIC_KEY_PRODUCTION/d' .env.production   # .env uses DOTENV_PUBLIC_KEY
sed -i '' '/^DOTENV_PRIVATE_KEY_PRODUCTION/d' .env.keys
dotenvx encrypt -f .env.production -fk .env.keys --no-native
dotenvx get <KEY> -f .env.production -fk .env.keys --no-native >/dev/null
```

The env file is plaintext between `decrypt` and `encrypt`; run the steps back to
back and do not stage it in between. Done when the `DOTENV_PUBLIC_KEY_*` line
changed and `get` succeeds. Replacing the `.env.keys` attachment in 1Password
goes to `1password`.

Check which keys exist without exposing values (`-o` prints only the matched key, never the value):

```bash
rg -n -o '^[A-Z0-9_]+=' .env .env.* 2>/dev/null
```

List encrypted keys without exposing values:

```bash
rg -n -o '^[A-Z0-9_]+=encrypted:' .env .env.* 2>/dev/null
```

## Guardrails

- Load encrypted `.env.*` only through dotenvx commands, never shell `source` or `export $(...)`.
- Keep plain secret files out of commits; a needed local plain file must already be repo-ignored.
- Keep `.env.keys` out of git (repo-ignored) and share private keys only through a secure secret store, never chat, issues, or commits.
- Use a separate keypair per environment; give CI only that environment's private key (e.g. `DOTENV_PRIVATE_KEY_PRODUCTION`) as a CI secret.
- Follow existing repo env docs/tasks before introducing a new env convention.
- Decryption failure only inside a git worktree (key not found, `MISPAIRED_PRIVATE_KEY` while the main checkout works) usually means the gitignored `.env.keys` was never copied there. Fix it via the `git-worktree` skill: `wt.copy` config for `git wt`, or `scripts/copy-env-files.sh` for worktrees created by any other path.
