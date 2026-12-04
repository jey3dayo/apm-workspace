---
name: 1password
description: >-
  1Password CLI (`op`) item work: find, create or edit logins, API credentials,
  secure notes, service-account tokens and `.env.keys` attachments without
  printing secret values. Environments / local .env generation are the 1password
  MCP; dotenvx key rotation is led by dotenvx.
---

# 1Password

Manage 1Password items via `op` without leaking secrets into transcripts, shell history, or logs. Homelab-specific items live in the `homelab-k3s` repo skills.

## Vault & Authentication

- Default vaults: `Personal` with app integration, `Automation` with a service account (service accounts cannot access built-in `Personal`/`Private`/`Employee`). Use vault IDs when names duplicate (`op vault list --format json` and confirm before mutating).
- Auth order: signed-in app integration (`--account <id>`; omit `--account` with service account token) → dotenvx-managed `OP_SERVICE_ACCOUNT_TOKEN` from `~/.config/.env.secrets` via `mise -C ~/.config x -- dotenvx run -q -f ~/.config/.env.secrets -- op <cmd>` (zsh alias `ws op <cmd>`; rotation/item IDs live in `~/.config/docs/tools/1password.md`) → `OP_SERVICE_ACCOUNT_TOKEN_FILE` → manual sign-in only if requested.
- Service account `list`/`read` does not prove write access. On `(101) You do not have permission`, if the vault contains `Service Account Auth Token: <name>`, read it into memory (`op item get <id> --fields <field-id> --reveal`), check prefix/length only, and retry as `OP_SERVICE_ACCOUNT_TOKEN`.

## Workflow & Secret Safety

1. Verify `op`, resolve vault, and search first (`op item list --vault <id> --format json`).
2. Proceed on one clear, low-risk item; confirm OK/NG before bulk edits, renames, deletes, vault moves, destructive updates, or ambiguous matches.
3. Never print secrets (passwords, tokens, license IDs, recovery keys, TOTP seeds, private keys) or pass secrets in CLI assignment args (use `</dev/null` to avoid JSON stdin parsing on metadata-only creates, and pass secrets via JSON stdin or `op read --no-newline <ref>` pipelines). Treat masked placeholders (`o-xxxx...`) as intentional placeholders unless real values are given.
4. Categories: `Login`, `Secure Note` (e.g. `.env.keys` file attachment `"env.keys[file]=/path/to/.env.keys"` — keep `.env.keys` gitignored), `API Credential`, `Software License` (`Customer.registered email[email]=...`, `Order.purchase date[date]=YYYY-MM-DD`, optional `Registration Date`).
5. Read back and report only safe fields: item ID, title, category, vault, non-secret metadata.

## Failure Handling

- `unsupported field type: ssoLogin`: stop retrying; report that UI editing or a narrower update is needed.
- Auth failures: check only key presence and dotenvx injection (never print token values). Stop after 3 failures with the same approach.
