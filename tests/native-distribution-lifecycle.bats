#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

load 'native-distribution-helpers'

backed_up_snapshot() {
  local path
  (cd "$1" && for path in .apm/apm.yml .apm/config.json .apm/apm.lock.yaml .apm/deployment-receipts .claude/skills .claude/agents .claude/rules .claude/commands \
    .claude/CLAUDE.md .codex/AGENTS.md .codex/rules .cursor/agents .cursor/rules .cursor/AGENTS.md .agents/skills \
    AGENTS.md .config/opencode/AGENTS.md; do
    [ -e "$path" ] || [ -L "$path" ] || continue
    find "$path" \( -type f -o -type l \) | LC_ALL=C sort | while IFS= read -r f; do
      if [ -L "$f" ]; then printf '%s -> %s\n' "$f" "$(readlink "$f")"; else printf '%s %s\n' "$f" "$(git hash-object "$f")"; fi
    done
  done)
}

seed_agmsg() {
  local home="$1" name
  mkdir -p "$home/.agents/skills/agmsg"
  echo "agmsg skill" >"$home/.agents/skills/agmsg/SKILL.md"
  for name in db teams; do
    mkdir -p "$home/.local/state/agmsg/$name"
    echo "$name store" >"$home/.local/state/agmsg/$name/keep"
    ln -s "$home/.local/state/agmsg/$name" "$home/.agents/skills/agmsg/$name"
  done
}

@test "backup copies the backed-up paths, refuses to overwrite, and a clean rehearse loses nothing" {
  local home before backup="$FX/backups/real-clean" result
  home="$(new_home real-clean)"
  seed_sentinels "$home"
  before="$(backed_up_snapshot "$home")"

  real_native "$home" backup --real-home --backup-dir "$backup"
  [ -f "$backup/complete" ]
  run real_native "$home" backup --real-home --backup-dir "$backup"
  [ "$status" -ne 0 ]
  [[ "$output" == *"never overwritten"* ]]

  real_native "$home" rehearse --real-home --backup-dir "$backup" --source-ref "$SOURCE_SHA" --workspace-only
  result="$(compgen -G "$backup/rehearsal-*/result.txt")"
  grep -qxF "mode=plain" "$result"
  grep -qxF "lost=0" "$result"
  grep -qxF "install_status=0" "$result"
  grep -qxF "compile_status=0" "$result"
  [ "$(backed_up_snapshot "$home")" = "$before" ]
}

@test "migrate keeps what apm does not deploy, leaves config.toml and settings.json alone, and migrate-rollback restores the roots byte for byte" {
  local stamp original sentinels listing_bak rollback_command
  prepare_migrate migrate-roundtrip real
  original="$(roots_snapshot "$M_HOME")"
  sentinels="$(sentinel_snapshot "$M_HOME")"
  [ -n "$original" ]

  run real_native "$M_HOME" migrate --real-home --source-ref "$SOURCE_SHA" --workspace-only --rehearsal "$M_REHEARSAL"
  [ "$status" -eq 0 ]
  stamp="$(printf '%s\n' "$output" | tail -n 1)"
  [[ "$stamp" =~ ^[0-9]{8}T[0-9]{6}Z$ ]]
  printf -v rollback_command 'bash %q migrate-rollback %q %q %q' "$REPO_ROOT/scripts/native.sh" --real-home --stamp "$stamp"
  [[ "$output" == *"$rollback_command"* ]]
  grep -q "ref: $SOURCE_SHA" "$M_HOME/.apm/apm.yml"

  # apm deployed the workspace skills; what it does not own came back from the moved-aside roots.
  [ -f "$M_HOME/.claude/skills/polish/SKILL.md" ]
  [ -f "$M_HOME/.agents/skills/polish/SKILL.md" ]
  [ "$(cat "$M_HOME/.claude/skills/private-copy/SKILL.md")" = "private copy" ]
  [ ! -L "$M_HOME/.claude/skills/private-link" ]
  [ "$(cat "$M_HOME/.claude/skills/private-link/SKILL.md")" = "private link target" ]
  [ "$(cat "$M_HOME/.agents/skills/herdr-automations/SKILL.md")" = "tool-owned" ]
  [ "$(cat "$M_HOME/.claude/agents/my-agent.md")" = "agent" ]
  [ "$(cat "$M_HOME/.cursor/agents/my-agent.md")" = "cursor agent" ]
  [ "$(sentinel_snapshot "$M_HOME" | grep -E 'config.toml|settings.json')" = "$(grep -E 'config.toml|settings.json' <<<"$sentinels")" ]
  # The moved-aside roots are the originals, and the record lists them.
  [ "$(roots_snapshot "$M_HOME" ".bak-$stamp")" = "$original" ]
  [ "$(grep -c '^moved' "$M_HOME/.apm/native-migrate-$stamp.txt")" -eq 4 ]

  real_native "$M_HOME" migrate-rollback --real-home --stamp "$stamp"
  [ "$(roots_snapshot "$M_HOME")" = "$original" ]
  [ "$(sentinel_snapshot "$M_HOME")" = "$sentinels" ]
  [ -f "$M_HOME/.claude/skills.native-$stamp/polish/SKILL.md" ]
  [ -z "$(compgen -G "$M_HOME/.claude/skills.bak-*" || true)" ]

  # A second rollback finds every root already restored and changes nothing.
  listing_bak="$(find "$M_HOME" | LC_ALL=C sort)"
  run real_native "$M_HOME" migrate-rollback --real-home --stamp "$stamp"
  [ "$status" -eq 0 ]
  [ "$(find "$M_HOME" | LC_ALL=C sort)" = "$listing_bak" ]
}

@test "apm install runs with APM_NON_INTERACTIVE=1 so the Trust prompt cannot hold the lock on a terminal" {
  local stub="$FX/stub-apm-record-env" seen="$FX/apm-env-seen"
  printf '#!/bin/sh\n[ "$1" = install ] || exit 0\nprintf "%%s\\n" "${APM_NON_INTERACTIVE-unset}" >>"%s"\nmkdir -p "$HOME/.claude/skills/foo"\necho "deployed by apm" >"$HOME/.claude/skills/foo/SKILL.md"\n' "$seen" >"$stub"
  chmod +x "$stub"

  prepare_migrate non-interactive "$stub"
  [ -s "$seen" ]
  [ "$(sort -u "$seen")" = 1 ]
}

@test "migrate rolls the roots back when a step fails, and fails when config.toml or settings.json would change" {
  local stub="$FX/stub-apm-deploy" fail_compile="$FX/stub-apm-fail-compile" touch_config="$FX/stub-apm-touch-config"
  local original
  write_deploy_stub "$stub"
  printf '#!/bin/sh\n[ "$1" = install ] || exit 1\nmkdir -p "$HOME/.claude/skills/foo"\necho "deployed by apm" >"$HOME/.claude/skills/foo/SKILL.md"\n' >"$fail_compile"
  printf '#!/bin/sh\n[ "$1" = install ] || exit 0\nmkdir -p "$HOME/.claude/skills/foo"\necho "deployed by apm" >"$HOME/.claude/skills/foo/SKILL.md"\necho changed >>"$HOME/.claude/settings.json"\n' >"$touch_config"
  chmod +x "$fail_compile" "$touch_config"

  prepare_migrate migrate-fail-compile "$stub"
  original="$(roots_snapshot "$M_HOME")"
  run real_native_with_stub "$M_HOME" "$fail_compile" migrate --real-home --source-ref "$SOURCE_SHA" --workspace-only --rehearsal "$M_REHEARSAL"
  [ "$status" -ne 0 ]
  [[ "$output" == *"rolling the roots back"* ]]
  [[ "$output" == *"~/.apm.checkout-<UTC>"* ]]
  [ "$(roots_snapshot "$M_HOME")" = "$original" ]
  [ -z "$(compgen -G "$M_HOME/.claude/skills.bak-*" || true)" ]
  [ "$(cat "$M_HOME"/.claude/skills.native-*/foo/SKILL.md)" = "deployed by apm" ]

  prepare_migrate migrate-touch-config "$stub"
  original="$(roots_snapshot "$M_HOME")"
  chmod 600 "$M_HOME/.claude/settings.json"
  run real_native_with_stub "$M_HOME" "$touch_config" migrate --real-home --source-ref "$SOURCE_SHA" --workspace-only --rehearsal "$M_REHEARSAL"
  [ "$status" -ne 0 ]
  [[ "$output" == *"migrate changed these files"* ]]
  [[ "$output" == *".claude/settings.json"* ]]
  [[ "$output" != *'"fixture"'* ]]
  [ "$(roots_snapshot "$M_HOME")" = "$original" ]
  # The file is back to what it was, with its permissions; what migrate left is kept beside it.
  [ "$(cat "$M_HOME/.claude/settings.json")" = '{"fixture": true}' ]
  [ "$(python3 -c 'import os, sys; print(oct(os.stat(sys.argv[1]).st_mode & 0o777))' "$M_HOME/.claude/settings.json")" = 0o600 ]
  [ "$(tail -n 1 "$M_HOME"/.claude/settings.json.changed-*)" = "changed" ]
  [ "$(cat "$M_HOME/.codex/config.toml")" = 'model = "fixture"' ]
  [ -z "$(compgen -G "$M_HOME/.apm/native-migrate-*.untouched" || true)" ]
}

