#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

load 'native-distribution-helpers'

# Contract: the exact paths, one <path><TAB><non-empty reason> line each; reason wording and line order are free.
assert_allowed_lost() {
  local file="$1" actual expected
  shift
  [ "$(awk 'END { print NR }' "$file")" -eq "$#" ] || return 1
  awk -F'\t' 'NF != 2 || $1 == "" || $2 == "" { bad = 1 } END { exit bad }' "$file" || return 1
  actual="$(cut -f1 "$file" | LC_ALL=C sort)" || return 1
  expected="$(printf '%s\n' "$@" | LC_ALL=C sort)" || return 1
  [ "$actual" = "$expected" ] || return 1
}

# Like apm install: deploys foo/SKILL.md only and replaces the lock with one that lists it. $2 adds an exec_status line
# to foo's dependency; $2 = unlisted writes a lock that lists nothing.
write_deploy_foo_and_relock_stub() {
  local stub="$1" exec_status="${2:-}" lock
  if [ "$exec_status" = unlisted ]; then
    lock="lockfile_version: 1\\n"
  else
    lock="lockfile_version: 1\\ndependencies:\\n- repo_url: fixture/foo\\n  name: foo\\n  deployed_files:\\n  - .claude/skills/foo\\n  - .claude/skills/foo/SKILL.md\\n  deployed_file_hashes:\\n    .claude/skills/foo/SKILL.md: sha256:$(printf 'deployed by apm\n' | shasum -a 256 | awk '{print $1}')\\n"
    [ -z "$exec_status" ] || lock="$lock  exec_status: $exec_status\\n"
  fi
  printf '#!/bin/sh\n[ "$1" = install ] || exit 0\nmkdir -p "$HOME/.claude/skills/foo" "$HOME/.apm"\necho "deployed by apm" >"$HOME/.claude/skills/foo/SKILL.md"\nprintf "%s" >"$HOME/.apm/apm.lock.yaml"\n' "$lock" >"$stub"
  chmod +x "$stub"
}

# A previous native lock as apm 0.39.2 writes it: one dependency per entry named after $2..., its files in deployed_files
# and deployed_file_hashes (hashed from the HOME), directories other than the entry itself not listed.
write_previous_lock_of() {
  local home="$1" entry file
  shift
  mkdir -p "$home/.apm"
  {
    printf "lockfile_version: '1'\ndependencies:\n"
    for entry in "$@"; do
      printf -- '- repo_url: fixture/%s\n  name: %s\n  deployed_files:\n  - .claude/skills/%s\n' "$entry" "$entry" "$entry"
      while IFS= read -r file; do printf '  - %s\n' "$file"; done < <(previous_lock_files "$home" "$entry")
      printf '  deployed_file_hashes:\n'
      while IFS= read -r file; do
        printf '    %s: sha256:%s\n' "$file" "$(shasum -a 256 <"$home/$file" | awk '{print $1}')"
      done < <(previous_lock_files "$home" "$entry")
    done
  } >"$home/.apm/apm.lock.yaml"
}

previous_lock_files() {
  (cd "$1" && find ".claude/skills/$2" -type f ! -name .apm-pin | LC_ALL=C sort)
}

# The old foo holds SKILL.md and references/a.md, both recorded by the previous lock. The pin marker is dropped so the
# allowed-lost report holds only what this rule decides.
seed_foo_with_references() {
  rm -f "$1/.claude/skills/foo/.apm-pin"
  mkdir -p "$1/.claude/skills/foo/references"
  echo "reference" >"$1/.claude/skills/foo/references/a.md"
  write_previous_lock_of "$1" foo
}

seed_foo_and_bar() {
  rm -f "$1/.claude/skills/foo/.apm-pin"
  mkdir -p "$1/.claude/skills/bar"
  echo "old bar" >"$1/.claude/skills/bar/SKILL.md"
  write_previous_lock_of "$1" foo bar
}

seed_foo_with_references_and_own_files() {
  seed_foo_with_references "$1"
  echo "mine" >"$1/.claude/skills/foo/references/mine.md"
  echo "notes" >"$1/.claude/skills/foo/notes.md"
}

# The lock still records references/a.md, but references is now a file of the user's.
seed_foo_with_references_replaced_by_own_file() {
  seed_foo_with_references "$1"
  rm -r "$1/.claude/skills/foo/references"
  echo "mine" >"$1/.claude/skills/foo/references"
}

seed_foo_with_references_and_duplicate_key() {
  seed_foo_with_references "$1"
  printf '    .claude/skills/foo/SKILL.md: sha256:%064d\n' 0 >>"$1/.apm/apm.lock.yaml"
}

# prepare_migrate without its success requirement: the rehearse runs under `run`.
run_rehearsal() {
  local name="$1" stub="$2" seed="$3"
  M_HOME="$(new_home "$name")"
  M_BACKUP="$FX/backups/$name"
  seed_migrate_home "$M_HOME"
  "$seed" "$M_HOME"
  real_native "$M_HOME" backup --real-home --backup-dir "$M_BACKUP"
  run real_native_with_stub "$M_HOME" "$stub" rehearse --real-home --backup-dir "$M_BACKUP" --source-ref "$SOURCE_SHA" --workspace-only --migrate
  M_REHEARSAL="$(dirname "$(compgen -G "$M_BACKUP/rehearsal-*/result.txt")")"
}

@test "files upstream removed from an entry that is still deployed are no loss, and migrate keeps them in the backup" {
  local stub="$FX/stub-apm" stamp
  write_deploy_foo_and_relock_stub "$stub"
  run_rehearsal upstream-removed "$stub" seed_foo_with_references
  [ "$status" -eq 0 ]
  grep -qxF lost=0 "$M_REHEARSAL/result.txt"
  grep -qxF allowed_lost=2 "$M_REHEARSAL/result.txt"
  [ ! -s "$M_REHEARSAL/lost.txt" ]
  assert_allowed_lost "$M_REHEARSAL/allowed-lost.txt" .claude/skills/foo/references .claude/skills/foo/references/a.md

  run real_native_with_stub "$M_HOME" "$stub" migrate --real-home --source-ref "$SOURCE_SHA" --workspace-only --rehearsal "$M_REHEARSAL"
  [ "$status" -eq 0 ]
  stamp="$(printf '%s\n' "$output" | tail -n 1)"
  [ "$(cat "$M_HOME/.claude/skills.bak-$stamp/foo/references/a.md")" = "reference" ]
  [ ! -e "$M_HOME/.claude/skills/foo/references" ]
}

@test "an entry the previous lock deployed and this install does not is still no loss" {
  local stub="$FX/stub-apm"
  write_deploy_foo_and_relock_stub "$stub"
  run_rehearsal entry-dropped "$stub" seed_foo_and_bar
  [ "$status" -eq 0 ]
  grep -qxF lost=0 "$M_REHEARSAL/result.txt"
  assert_allowed_lost "$M_REHEARSAL/allowed-lost.txt" .claude/skills/bar .claude/skills/bar/SKILL.md
  [ "$(cat "$M_REHEARSAL/dropped.txt")" = ".claude/skills/bar" ]
}

@test "a file no lock records inside an entry still deployed stops the rehearsal" {
  local stub="$FX/stub-apm"
  write_deploy_foo_and_relock_stub "$stub"
  run_rehearsal own-files "$stub" seed_foo_with_references_and_own_files
  [ "$status" -ne 0 ]
  [ "$(cat "$M_REHEARSAL/lost.txt")" = ".claude/skills/foo/notes.md
.claude/skills/foo/references/mine.md" ]
  assert_allowed_lost "$M_REHEARSAL/allowed-lost.txt" .claude/skills/foo/references .claude/skills/foo/references/a.md
}

@test "a file that replaced a directory the previous lock deployed into stops the rehearsal" {
  local stub="$FX/stub-apm"
  write_deploy_foo_and_relock_stub "$stub"
  run_rehearsal directory-replaced "$stub" seed_foo_with_references_replaced_by_own_file
  [ "$status" -ne 0 ]
  [ "$(cat "$M_REHEARSAL/lost.txt")" = ".claude/skills/foo/references" ]
  [ ! -s "$M_REHEARSAL/allowed-lost.txt" ]
}

@test "files of an entry whose executables apm withheld (pending approval or denied) stop the rehearsal" {
  local stub exec_status
  for exec_status in gated_pending_approval denied; do
    stub="$FX/stub-apm-$exec_status"
    write_deploy_foo_and_relock_stub "$stub" "$exec_status"
    run_rehearsal "withheld-$exec_status" "$stub" seed_foo_with_references
    [ "$status" -ne 0 ]
    [ "$(cat "$M_REHEARSAL/lost.txt")" = ".claude/skills/foo/references
.claude/skills/foo/references/a.md" ]
    [ ! -s "$M_REHEARSAL/allowed-lost.txt" ]
  done
}

@test "files of an entry the current lock does not list stop the rehearsal" {
  local stub="$FX/stub-apm-unlisted"
  write_deploy_foo_and_relock_stub "$stub" unlisted
  run_rehearsal current-lock-unlisted "$stub" seed_foo_with_references
  [ "$status" -ne 0 ]
  [ "$(cat "$M_REHEARSAL/lost.txt")" = ".claude/skills/foo/references
.claude/skills/foo/references/a.md" ]
}

@test "a previous lock that cannot be read strictly approves no removed file" {
  local stub="$FX/stub-apm"
  write_deploy_foo_and_relock_stub "$stub"
  run_rehearsal previous-lock-duplicate-key "$stub" seed_foo_with_references_and_duplicate_key
  [ "$status" -ne 0 ]
  [ "$(cat "$M_REHEARSAL/lost.txt")" = ".claude/skills/foo/references
.claude/skills/foo/references/a.md" ]
}
