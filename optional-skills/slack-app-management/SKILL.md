---
name: slack-app-management
description: Slack app management knowledge for app settings, manifests, OAuth installs, scopes, bot users, Marketplace settings, App Home, display names, sender names, mrkdwn message formatting, and safe workspace-visible changes. Use when diagnosing or changing a Slack app, installed app, bot user, app label, DM header, chat sender, message text decoration, Slack links, block quotes, app approval/install state, token impact, Slack API app settings, Slack Marketplace settings, or stale Slack app name propagation.
---

# Slack App Management

Diagnose Slack app issues across Slack API, manifests, Marketplace settings, and Slack UI. Start read-only, identify the surface that owns the symptom, then apply the narrowest safe change.

## Owner Surfaces & Triage

Slack app identity spans three distinct surfaces — inspect all three before concluding a rename failed to propagate:

1. **Slack API `Basic Information`** (`https://api.slack.com/apps/<APP_ID>/general` or manifest `display_information`): app card name, short description, background color, `App icon & Preview` (often controls the sender avatar beside app/bot messages).
2. **Slack API `App Home`** (`https://api.slack.com/apps/<APP_ID>/app-home` or manifest `features.bot_user`): app-level display name and `@handle`. Saving here does _not_ reliably update the already-installed workspace bot user (DM header / sender) and has no icon upload.
3. **Slack Marketplace `Settings`** (`https://<workspace>.slack.com/marketplace/<APP_ID>-<slug>?tab=settings` → `Bot User` / `ボットユーザー` → `Edit`): controls the installed workspace bot user name seen by members in DM headers and message senders. If no `Edit` control exists (common on externally managed platform apps), go to Escalation — `App Home` edits do not substitute.

Other owners: wrong workspace (`Install App`), scopes/approvals (`OAuth & Permissions` + workspace admin), one-off sender override (`chat.postMessage` `username` + `chat:write.customize`, workaround only).

## Message Formatting (`mrkdwn`)

Slack message text uses `mrkdwn` (not standard Markdown): `*bold*`, `<https://example.com|label>`, `` `code` ``, `> quote`. Use Block Kit when structured sections, fields, buttons, or dividers are required.

## Rename Workflow & Escalation

1. Confirm the stale name/icon directly in Slack DM/channel UI (not just app details modal or OAuth scope preview).
2. Inspect `Basic Information` (name + `App icon & Preview`) and `App Home` / manifest.
3. Inspect Marketplace `Settings` → `Bot User`. Confirm with the user before clicking workspace-visible `Save changes` unless explicitly pre-approved.
4. Verify with a fresh reload and low-risk smoke message checking both DM header and newest message sender.
5. **Escalation** (only if Marketplace `Edit` is absent or stale): re-save low-risk metadata (no new asset uploads without approval); `users.profile.set` only with scoped user token + explicit approval (never print/store tokens); consider reinstall only last after explaining token/approval blast radius.

## Safety & Tooling

- Treat app creation, OAuth install/reinstall/uninstall, scope changes, approvals, and token rotation as high-impact: confirm immediately before clicking any mutating control. Never print OAuth tokens, cookies, or secrets (compare masked prefixes only).
- Prefer authenticated browser sessions for Slack API / Marketplace / Web; use desktop automation only when native Slack Desktop state matters.
