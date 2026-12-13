---
name: 1password
description: >-
  Use `op` to find, create, or edit logins, API credentials, secure notes,
  service-account tokens, and `.env.keys` attachments without exposing secrets.
  Use the 1password MCP for Environments/local `.env` generation. `dotenvx` owns
  key rotation; this skill handles only the 1Password storage step.
---

# 1Password

Use `op` without exposing secrets in transcripts, shell history, or logs. Homelab-specific items are covered by the `homelab-k3s` repo skills.

## Vault & Authentication

- Default to `Personal` with app integration or `Automation` with a service account. Service accounts cannot access built-in `Personal`/`Private`/`Employee`. If vault names duplicate, resolve IDs with `op vault list --format json` and confirm before mutation.
- Authenticate in order: signed-in app integration (`--account <id>`; omit it with a service-account token); dotenvx-managed `OP_SERVICE_ACCOUNT_TOKEN` from `~/.config/.env.secrets` using `mise -C ~/.config x -- dotenvx run -q -f ~/.config/.env.secrets -- op <cmd>` (or zsh alias `ws op <cmd>`; rotation/item IDs: `~/.config/docs/tools/1password.md`); `OP_SERVICE_ACCOUNT_TOKEN_FILE`; manual sign-in only on request.
- `list`/`read` does not establish write access. On `(101) You do not have permission`, if the vault has `Service Account Auth Token: <name>`, read it into memory with `op item get <id> --fields <field-id> --reveal`, check prefix/length only, then retry with `OP_SERVICE_ACCOUNT_TOKEN`.

## Workflow & Secret Safety

- Verify `op`, resolve the vault, then search with `op item list --vault <id> --format json`.
- Make a single clear, low-risk change. Confirm OK/NG first for bulk edits, renames, deletes, vault moves, destructive updates, or ambiguous matches.
- Never print passwords, tokens, license IDs, recovery keys, TOTP seeds, or private keys; never pass secrets as CLI assignment arguments. For metadata-only creates, use `</dev/null`; pass secrets through JSON stdin or an `op read --no-newline <ref>` pipeline. Treat masked `o-xxxx...` values as placeholders unless real values are supplied.
- Categories: `Login`, `Secure Note`, `API Credential`, `Software License`. Keep `.env.keys` gitignored; attach it as `"env.keys[file]=/path/to/.env.keys"`. License fields: `Customer.registered email[email]=...`, `Order.purchase date[date]=YYYY-MM-DD`, optional `Registration Date`.
- Read back and report only item ID, title, category, vault, and non-secret metadata.

## Failure Handling

- `unsupported field type: ssoLogin`: stop; report that UI editing or a narrower update is needed.
- On auth failures, check only key presence and dotenvx injection. Never print token values; stop after three attempts with the same approach.
