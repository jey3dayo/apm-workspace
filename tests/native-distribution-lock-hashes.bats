#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

load 'native-distribution-helpers'

# Deploys foo (with a link.md, so a link of that name in the old entry loses nothing) and, like apm install, replaces the
# lock, so the old hashes are only usable if they were read before install.
write_deploy_and_relock_stub() {
  printf '#!/bin/sh\n[ "$1" = install ] || exit 0\nmkdir -p "$HOME/.claude/skills/foo" "$HOME/.apm"\necho "deployed by apm" >"$HOME/.claude/skills/foo/SKILL.md"\ncp "$HOME/.claude/skills/foo/SKILL.md" "$HOME/.claude/skills/foo/link.md"\nprintf "lockfile_version: 1\\n" >"$HOME/.apm/apm.lock.yaml"\n' >"$1"
  chmod +x "$1"
}

add_quoted_lock_record_of_missing_file() {
  printf "    '.claude/skills/foo/gone file.md': sha256:%064d\n" 0 >>"$1/.apm/apm.lock.yaml"
}

add_explicit_key_lock_record_of_missing_file() {
  printf '    ? .claude/skills/foo/gone-file-with-a-very-long-name.md\n    : sha256:%064d\n' 0 >>"$1/.apm/apm.lock.yaml"
}

add_comment_between_lock_record_of_missing_file() {
  printf '# a comment at column 0\n    .claude/skills/foo/gone.md: sha256:%064d\n' 0 >>"$1/.apm/apm.lock.yaml"
}

add_lock_record_of_missing_file_at() {
  printf '    %s: sha256:%064d\n' "$2" 0 >>"$1/.apm/apm.lock.yaml"
}

add_dot_segment_lock_record_of_missing_file() {
  add_lock_record_of_missing_file_at "$1" .claude/skills/./foo/gone.md
}

add_double_slash_lock_record_of_missing_file() {
  add_lock_record_of_missing_file_at "$1" .claude/skills//foo/gone.md
}

add_pycache_dotdot_lock_record_of_missing_file() {
  add_lock_record_of_missing_file_at "$1" .claude/skills/foo/__pycache__/../gone.md
}

# The lock's only record is for a path with a NUL in it, which a shell would read as the old entry's SKILL.md.
add_nul_path_lock_record_of_missing_file() {
  local digest
  digest="$(printf 'old foo\n' | shasum -a 256 | awk '{print $1}')"
  printf "lockfile_version: '1'\ndependencies:\n- deployed_file_hashes:\n    \"%s\": sha256:%s\n" '.claude/skills/foo/\0SKILL.md' "$digest" >"$1/.apm/apm.lock.yaml"
}

# The only deployed_file_hashes: in this lock is text of a block scalar; the dependencies hold no record of foo.
use_lock_with_hashes_only_in_a_block_scalar() {
  local digest
  digest="$(printf 'old foo\n' | shasum -a 256 | awk '{print $1}')"
  printf "lockfile_version: '1'\ndependencies: []\nnotes: |\n  deployed_file_hashes:\n    .claude/skills/foo/SKILL.md: sha256:%s\n" "$digest" >"$1/.apm/apm.lock.yaml"
}

add_link_to_home_file() {
  ln -s "$1/private-skills/private-link/SKILL.md" "$1/.claude/skills/foo/link.md"
  printf '    .claude/skills/foo/link.md: sha256:%s\n' "$(shasum -a 256 <"$1/private-skills/private-link/SKILL.md" | awk '{print $1}')" >>"$1/.apm/apm.lock.yaml"
}

add_duplicate_key_lock_record_of_missing_file() {
  printf '    .claude/skills/foo/SKILL.md: sha256:%064d\n' 0 >>"$1/.apm/apm.lock.yaml"
}

add_bad_hash_lock_record_of_missing_file() {
  printf '    .claude/skills/foo/gone.md: sha256:not-a-hash\n' >>"$1/.apm/apm.lock.yaml"
}

# foo and f\oo are different entries; an awk -v would read the second as the first.
write_deploy_foo_and_backslash_entry_stub() {
  cat >"$1" <<'EOF'
#!/bin/sh
[ "$1" = install ] || exit 0
newline="$(printf '\n.')"
newline="${newline%.}"
mkdir -p "$HOME/.claude/skills/foo" "$HOME/.claude/skills/f\\oo" "$HOME/.claude/skills/foo$newline" "$HOME/.apm"
echo "deployed by apm" >"$HOME/.claude/skills/foo/SKILL.md"
cp "$HOME/.claude/skills/foo/SKILL.md" "$HOME/.claude/skills/foo/link.md"
cp "$HOME/.claude/skills/foo/SKILL.md" "$HOME/.claude/skills/f\\oo/SKILL.md"
cp "$HOME/.claude/skills/foo/SKILL.md" "$HOME/.claude/skills/foo$newline/SKILL.md"
printf "lockfile_version: 1\n" >"$HOME/.apm/apm.lock.yaml"
EOF
  chmod +x "$1"
}

add_hand_edited_newline_entry() {
  mkdir -p "$1/.claude/skills/foo"$'\n'
  echo "hand edited" >"$1/.claude/skills/foo"$'\n'/SKILL.md
}

add_hand_edited_backslash_entry() {
  mkdir -p "$1/.claude/skills/f\\oo"
  echo "hand edited" >"$1/.claude/skills/f\\oo/SKILL.md"
}

add_unlisted_file_to_foo() {
  echo "not in the lock" >"$1/.claude/skills/foo/link.md"
}

rewrite_foo_as_crlf() {
  printf 'old foo\r\n' >"$1/.claude/skills/foo/SKILL.md"
}

make_skills_root_an_absolute_link() {
  mv "$1/.claude/skills" "$1/real-skills"
  ln -s "$1/real-skills" "$1/.claude/skills"
}

# Its target is outside what backup copies, so the link is broken in the rehearsal's clone.
make_skills_root_a_relative_link() {
  mv "$1/.claude/skills" "$1/real-skills"
  ln -s ../real-skills "$1/.claude/skills"
}

make_claude_directory_a_link() {
  mv "$1/.claude" "$1/real-claude"
  ln -s real-claude "$1/.claude"
}

run_pristine_with_seeded_foo() {
  local name="$1" seed="${2:-}" home python
  home="$(new_home "$name")"
  python="$(APM_BIN="$APM_BIN" /bin/bash -c '. "$1/scripts/native.sh"; lock_python' _ "$REPO_ROOT")"
  mkdir -p "$home/.claude/skills/foo"
  printf 'old foo\n' >"$home/.claude/skills/foo/SKILL.md"
  seed_previous_lock "$home" "old foo"
  [ -z "$seed" ] || "$seed" "$home"
  run --separate-stderr env -i "$python" -I "$REPO_ROOT/scripts/lock-hashes.py" pristine "$home/.apm/apm.lock.yaml" "$home" .claude/skills
}

pristine_foo_lines() {
  printf '%s\n' "$output" | awk -F '\t' '$1 == ".claude/skills/foo"'
}

@test "an old entry that still matches the previous lock's hashes is replaced without an --allow-skip approval" {
  local stub="$FX/stub-apm-relock" stamp
  write_deploy_and_relock_stub "$stub"
  prepare_migrate skip-lock-match "$stub" "old foo"
  [ ! -s "$M_REHEARSAL/skipped.txt" ]
  [ "$(cat "$M_REHEARSAL/auto-approved-skips.txt")" = ".claude/skills/foo" ]
  [ "$(cut -f1 "$M_REHEARSAL/pristine-entries.txt")" = ".claude/skills/foo" ]

  run real_native_with_stub "$M_HOME" "$stub" migrate --real-home --source-ref "$SOURCE_SHA" --workspace-only --rehearsal "$M_REHEARSAL"
  [ "$status" -eq 0 ]
  stamp="$(printf '%s\n' "$output" | tail -n 1)"
  [ ! -s "$M_HOME/.apm/native-migrate-$stamp.skipped.txt" ]
  [ "$(cat "$M_HOME/.apm/native-migrate-$stamp.auto-approved-skips.txt")" = ".claude/skills/foo" ]
  [ "$(cat "$M_HOME/.claude/skills/foo/SKILL.md")" = "deployed by apm" ]
  [ "$(cat "$M_HOME/.claude/skills.bak-$stamp/foo/SKILL.md")" = "old foo" ]
}

@test "an old CRLF entry matches the previous lock's LF hash for approval" {
  local stub="$FX/stub-apm-relock"
  write_deploy_and_relock_stub "$stub"
  prepare_migrate skip-lock-crlf "$stub" "old foo" rewrite_foo_as_crlf
  [ ! -s "$M_REHEARSAL/skipped.txt" ]
  [ "$(cat "$M_REHEARSAL/auto-approved-skips.txt")" = ".claude/skills/foo" ]
}

@test "an old entry edited after the previous lock recorded it is still reported for --allow-skip" {
  local stub="$FX/stub-apm-relock"
  write_deploy_and_relock_stub "$stub"
  prepare_migrate skip-lock-edited "$stub" "what apm deployed before the hand edit"
  [ "$(cat "$M_REHEARSAL/skipped.txt")" = ".claude/skills/foo" ]
  [ ! -s "$M_REHEARSAL/auto-approved-skips.txt" ]
}

@test "a record of a file the old entry no longer has blocks the approval, in a valid lock and in a malformed one" {
  local stub="$FX/stub-apm-relock" form
  write_deploy_and_relock_stub "$stub"
  for form in quoted pycache-dotdot; do
    prepare_migrate "skip-lock-$form" "$stub" "old foo" "add_${form//-/_}_lock_record_of_missing_file"
    [ "$(cat "$M_REHEARSAL/skipped.txt")" = ".claude/skills/foo" ]
    [ ! -s "$M_REHEARSAL/auto-approved-skips.txt" ]
  done
}

@test "a file the lock does not list, or no lock at all, leaves the entry reported for --allow-skip" {
  local stub="$FX/stub-apm-relock"
  write_deploy_and_relock_stub "$stub"
  prepare_migrate skip-unlisted-file "$stub" "old foo" add_unlisted_file_to_foo
  [ "$(cat "$M_REHEARSAL/skipped.txt")" = ".claude/skills/foo" ]
  [ ! -s "$M_REHEARSAL/auto-approved-skips.txt" ]
  prepare_migrate skip-no-lock "$stub"
  [ "$(cat "$M_REHEARSAL/skipped.txt")" = ".claude/skills/foo" ]
  [ ! -s "$M_REHEARSAL/auto-approved-skips.txt" ]
}

@test "text of a block scalar that looks like a deployed_file_hashes section is not a record of the entry" {
  local stub="$FX/stub-apm-relock"
  write_deploy_and_relock_stub "$stub"
  prepare_migrate skip-lock-block-scalar "$stub" "old foo" use_lock_with_hashes_only_in_a_block_scalar
  [ "$(cat "$M_REHEARSAL/skipped.txt")" = ".claude/skills/foo" ]
  [ ! -s "$M_REHEARSAL/auto-approved-skips.txt" ]
}

@test "a link inside the entry, a root that is a link (absolute or relative) or a link above the root approves nothing, and the migrate lists agree with the rehearsal" {
  local stub="$FX/stub-apm-relock" seed
  write_deploy_and_relock_stub "$stub"
  for seed in add_link_to_home_file make_skills_root_an_absolute_link make_skills_root_a_relative_link make_claude_directory_a_link; do
    prepare_migrate "skip-link-$seed" "$stub" "old foo" "$seed"
    [ "$(cat "$M_REHEARSAL/skipped.txt")" = ".claude/skills/foo" ]
    [ ! -s "$M_REHEARSAL/auto-approved-skips.txt" ]
    run real_native_with_stub "$M_HOME" "$stub" migrate --real-home --source-ref "$SOURCE_SHA" --workspace-only --rehearsal "$M_REHEARSAL"
    [ "$status" -eq 0 ]
  done
}

@test "a pristine entry changed between the rehearsal and the migrate (edited, or edited with the lock rewritten to match) stops the migrate before it moves anything" {
  local stub="$FX/stub-apm-relock" before
  write_deploy_and_relock_stub "$stub"
  prepare_migrate skip-edited-after-rehearsal "$stub" "old foo"
  [ "$(cat "$M_REHEARSAL/auto-approved-skips.txt")" = ".claude/skills/foo" ]
  echo "edited after the rehearsal" >>"$M_HOME/.claude/skills/foo/SKILL.md"
  before="$(roots_snapshot "$M_HOME")"
  run real_native_with_stub "$M_HOME" "$stub" migrate --real-home --source-ref "$SOURCE_SHA" --workspace-only --rehearsal "$M_REHEARSAL"
  [ "$status" -ne 0 ]
  [[ "$output" == *"changed since the rehearsal"* ]]
  [ "$(roots_snapshot "$M_HOME")" = "$before" ]
  [ -z "$(compgen -G "$M_HOME/.claude/skills.bak-*" || true)" ]

  prepare_migrate skip-relocked-after-rehearsal "$stub" "old foo"
  echo "new content" >"$M_HOME/.claude/skills/foo/SKILL.md"
  seed_previous_lock "$M_HOME" "new content"
  before="$(roots_snapshot "$M_HOME")"
  run real_native_with_stub "$M_HOME" "$stub" migrate --real-home --source-ref "$SOURCE_SHA" --workspace-only --rehearsal "$M_REHEARSAL"
  [ "$status" -ne 0 ]
  [[ "$output" == *"changed since the rehearsal"* ]]
  [ "$(roots_snapshot "$M_HOME")" = "$before" ]
}

@test "an entry whose name holds a backslash or a newline is not taken for the pristine entry it would read as" {
  local stub="$FX/stub-apm-backslash"
  write_deploy_foo_and_backslash_entry_stub "$stub"
  prepare_migrate skip-backslash-name "$stub" "old foo" add_hand_edited_backslash_entry
  [ "$(cat "$M_REHEARSAL/skipped.txt")" = '.claude/skills/f\oo' ]
  [ "$(cat "$M_REHEARSAL/auto-approved-skips.txt")" = ".claude/skills/foo" ]
  prepare_migrate skip-newline-name "$stub" "old foo" add_hand_edited_newline_entry
  [ "$(cat "$M_REHEARSAL/auto-approved-skips.txt")" = ".claude/skills/foo" ]
  [ "$(wc -l <"$M_REHEARSAL/auto-approved-skips.txt" | tr -d ' ')" -eq 1 ]
}

@test "lock-hashes pristine lists the entries that hold exactly what the lock records, ignoring __pycache__ and .apm-pin" {
  local home python lock out again changed digest_of
  home="$(new_home pristine-mode)"
  python="$(APM_BIN="$APM_BIN" /bin/bash -c '. "$1/scripts/native.sh"; lock_python' _ "$REPO_ROOT")"
  hash_of() { shasum -a 256 <"$1" | awk '{print $1}'; }
  digest_of() { printf '%s\n' "$out" | awk -F '\t' -v entry="$1" '$1 == entry { print $2 }'; }
  write_lock() {
    {
      printf "lockfile_version: '1'\ndependencies:\n- deployed_file_hashes:\n"
      printf '    %s: sha256:%s\n' \
        .claude/skills/dir/SKILL.md "$(hash_of "$home/.claude/skills/dir/SKILL.md")" \
        .claude/skills/dir/sub/a.txt "$(hash_of "$home/.claude/skills/dir/sub/a.txt")" \
        .claude/skills/extra/SKILL.md "$(hash_of "$home/.claude/skills/extra/SKILL.md")" \
        .claude/skills/linked/SKILL.md "$(hash_of "$home/.claude/skills/linked/SKILL.md")" \
        .claude/skills/linked/alias.md "$(hash_of "$home/.claude/skills/linked/SKILL.md")" \
        .claude/agents/single.md "$(hash_of "$home/.claude/agents/single.md")"
    } >"$lock"
  }

  mkdir -p "$home/.claude/skills/dir/sub/__pycache__" "$home/.claude/skills/extra" "$home/.claude/skills/linked" "$home/.claude/agents"
  printf 'skill\n' >"$home/.claude/skills/dir/SKILL.md"
  printf 'nested\n' >"$home/.claude/skills/dir/sub/a.txt"
  printf 'cache\n' >"$home/.claude/skills/dir/sub/__pycache__/a.pyc"
  printf 'pin\n' >"$home/.claude/skills/dir/.apm-pin"
  printf 'one\n' >"$home/.claude/skills/extra/SKILL.md"
  printf 'unrecorded\n' >"$home/.claude/skills/extra/more.md"
  printf 'two\n' >"$home/.claude/skills/linked/SKILL.md"
  ln -s SKILL.md "$home/.claude/skills/linked/alias.md"
  printf 'agent\n' >"$home/.claude/agents/single.md"
  printf 'unrecorded\n' >"$home/.claude/agents/unlocked.md"

  lock="$home/lock.yaml"
  write_lock

  out="$(env -i "$python" -I "$REPO_ROOT/scripts/lock-hashes.py" pristine "$lock" "$home" .claude/skills .claude/agents .cursor/agents)"
  # The observable result is the set of pristine entries; the digest is an
  # internal token whose bytes are not pinned, only its stability and its
  # sensitivity to the recorded content.
  [ "$(printf '%s\n' "$out" | cut -f1)" = "$(
    printf '.claude/agents/single.md\n'
    printf '.claude/skills/dir\n'
  )" ]
  [ -n "$(digest_of .claude/skills/dir)" ]
  [ -n "$(digest_of .claude/agents/single.md)" ]

  again="$(env -i "$python" -I "$REPO_ROOT/scripts/lock-hashes.py" pristine "$lock" "$home" .claude/skills .claude/agents .cursor/agents)"
  [ "$again" = "$out" ]

  printf 'skill changed\n' >"$home/.claude/skills/dir/SKILL.md"
  write_lock
  changed="$(env -i "$python" -I "$REPO_ROOT/scripts/lock-hashes.py" pristine "$lock" "$home" .claude/skills .claude/agents .cursor/agents)"
  [ "$(printf '%s\n' "$changed" | cut -f1)" = "$(printf '%s\n' "$out" | cut -f1)" ]
  [ "$(printf '%s\n' "$changed" | awk -F '\t' -v entry='.claude/skills/dir' '$1 == entry { print $2 }')" != "$(digest_of .claude/skills/dir)" ]
  [ "$(printf '%s\n' "$changed" | awk -F '\t' -v entry='.claude/agents/single.md' '$1 == entry { print $2 }')" = "$(digest_of .claude/agents/single.md)" ]
}

@test "a lock record whose path is not valid UTF-8 makes the whole lock unreadable, even outside the roots" {
  local home python digest
  home="$(new_home pristine-surrogate)"
  python="$(APM_BIN="$APM_BIN" /bin/bash -c '. "$1/scripts/native.sh"; lock_python' _ "$REPO_ROOT")"
  mkdir -p "$home/.claude/skills/foo" "$home/.apm"
  printf 'skill\n' >"$home/.claude/skills/foo/SKILL.md"
  digest="$(shasum -a 256 <"$home/.claude/skills/foo/SKILL.md" | awk '{print $1}')"
  printf "lockfile_version: '1'\ndependencies:\n- deployed_file_hashes:\n    .claude/skills/foo/SKILL.md: sha256:%s\n    \"unrelated/\\\\uD800\": sha256:%064d\n" \
    "$digest" 0 >"$home/.apm/apm.lock.yaml"
  grep -qF 'unrelated/\uD800' "$home/.apm/apm.lock.yaml"

  run -1 env -i "$python" -I "$REPO_ROOT/scripts/lock-hashes.py" pristine "$home/.apm/apm.lock.yaml" "$home" .claude/skills
  [ -z "$(env -i "$python" -I "$REPO_ROOT/scripts/lock-hashes.py" pristine "$home/.apm/apm.lock.yaml" "$home" .claude/skills 2>/dev/null)" ]

  run --separate-stderr /bin/bash -c '. "$1/scripts/native.sh"; APM_BIN="$2"; pristine_entries "$3"' _ "$REPO_ROOT" "$APM_BIN" "$home"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  [[ "$stderr" == *"could not be read as expected"* ]]
}

@test "lock-hashes pristine reads a record of a missing file in either valid spelling as leaving foo unlisted" {
  local form
  run_pristine_with_seeded_foo pristine-control
  [ "$status" -eq 0 ]
  [ -n "$(pristine_foo_lines)" ]
  for form in explicit-key comment-between; do
    run_pristine_with_seeded_foo "pristine-$form" "add_${form//-/_}_lock_record_of_missing_file"
    [ "$status" -eq 0 ]
    [ -z "$(pristine_foo_lines)" ]
  done
}

@test "lock-hashes pristine rejects a lock with a malformed path, a duplicate key or a bad hash without listing anything" {
  local form
  run_pristine_with_seeded_foo pristine-control
  [ "$status" -eq 0 ]
  [ -n "$(pristine_foo_lines)" ]
  for form in nul-path dot-segment double-slash duplicate-key bad-hash; do
    run_pristine_with_seeded_foo "pristine-$form" "add_${form//-/_}_lock_record_of_missing_file"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
    grep -q '^lock-hashes:' <<<"$stderr"
  done
}

@test "conflicting hashes across dependencies invalidate the lock without approving any entry" {
  add_conflict() {
    printf -- '- deployed_file_hashes:\n    .claude/skills/foo/SKILL.md: sha256:%064d\n' 0 >>"$1/.apm/apm.lock.yaml"
  }
  run_pristine_with_seeded_foo conflicting-hashes add_conflict
  [ "$status" -eq 1 ]
  [ -z "$output" ]
}

@test "provenance refuses to select one of two sources for the same skill" {
  local python lock="$FX/lock.yaml"
  python="$(APM_BIN="$APM_BIN" /bin/bash -c '. "$1/scripts/native.sh"; lock_python' _ "$REPO_ROOT")"
  printf 'dependencies:\n' >"$lock"
  record_source() {
    printf -- '- repo_url: fixture/%s\n  deployed_files: [.claude/skills/foo/SKILL.md]\n' "$1" >>"$lock"
    run --separate-stderr env -i "$python" -I "$REPO_ROOT/scripts/lock-hashes.py" provenance "$lock" .claude/skills/foo
  }
  record_source first
  [ "$status" -eq 0 ]
  [[ "$output" == *"fixture/first"* ]]
  record_source second
  [ "$status" -eq 1 ]
  [ -z "$output" ]
}
