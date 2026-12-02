#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

setup() {
  local root
  root="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  # shellcheck source=tests/native-test-helpers.bash
  . "$root/tests/native-test-helpers.bash"
  FX="$(cd "$BATS_TEST_TMPDIR" && pwd -P)/sync-fixture"
  mkdir -p "$FX/home/.cache/apm" "$FX/home/Library/Caches/apm" "$FX/tmp" "$FX/template"
  copy_native_runtime "$root" "$FX/repo"
  cp "${NATIVE_SYNC_SOURCE:-$root}/scripts/native-sync.sh" "$FX/repo/scripts/native-sync.sh"
  printf 'tmp/\n' >"$FX/repo/.gitignore"
  printf '[fixture]\n  keep = global-value\n' >"$FX/gitconfig"
  # shellcheck source=scripts/lib/git-test-env.sh
  . "$root/scripts/lib/git-test-env.sh"
  apm_isolate_git_env "$FX/gitconfig"
  export GIT_TEMPLATE_DIR="$FX/template"
  mkdir -p "$FX/home/.agents/skills/existing"
  printf 'existing skill\n' >"$FX/home/.agents/skills/existing/SKILL.md"
  env GIT_CONFIG_GLOBAL="$FX/gitconfig" GIT_CONFIG_NOSYSTEM=1 GIT_TEMPLATE_DIR="$FX/template" git init -q -b main "$FX/repo"
  git -C "$FX/repo" add scripts/native.sh scripts/native-sync.sh scripts/native-home.py scripts/lock-hashes.py scripts/lib .gitignore
  git -C "$FX/repo" -c user.name=fixture -c user.email=fixture@example.invalid commit -q -m fixture
  env GIT_CONFIG_GLOBAL="$FX/gitconfig" GIT_CONFIG_NOSYSTEM=1 GIT_TEMPLATE_DIR="$FX/template" git init --bare -q "$FX/remote.git"
  git -C "$FX/repo" push -q "$FX/remote.git" HEAD:refs/heads/main
}

teardown() {
  chmod -R u+w "$FX/repo/tmp" 2>/dev/null || true
}

sync_fixture() {
  env -i PATH="$PATH" HOME="$FX/home" TMPDIR="$FX/tmp" GIT_CONFIG_GLOBAL="$FX/gitconfig" GIT_CONFIG_NOSYSTEM=1 \
    APM_NATIVE_SOURCE_URL="$FX/remote.git" APM_NATIVE_ACCOUNT_HOME="$FX/home" \
    "${@}"
}

# The doctor stage is where a sync fails after migrate has already run.
commit_sync_stubs() {
  local doctor_status="$1" root
  root="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  cp "$root/apm.yml" "$FX/repo/apm.yml"
  cat >"$FX/apm-stub" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [ "$1" = install ]; then
  mkdir -p "$HOME/.apm"
  printf 'lockfile_version: 1\n' >"$HOME/.apm/apm.lock.yaml"
fi
EOF
  cat >"$FX/repo/scripts/apm-workspace.sh" <<EOF
#!/usr/bin/env bash
set -euo pipefail
case "\$1" in
  sync:opencode)
    mkdir -p "\$HOME/.config/opencode"
    printf 'fixture guide\n' >"\$HOME/.config/opencode/AGENTS.md"
    ;;
  doctor) exit $doctor_status ;;
esac
EOF
  chmod +x "$FX/apm-stub"
  git -C "$FX/repo" add apm.yml scripts/apm-workspace.sh
  git -C "$FX/repo" -c user.name=fixture -c user.email=fixture@example.invalid commit -q -m stubs
  git -C "$FX/repo" push -q "$FX/remote.git" HEAD:refs/heads/main
}

run_sync() {
  run sync_fixture APM_BIN="$FX/apm-stub" bash "$FX/repo/scripts/native.sh" sync
}

stamp_ago() {
  python3 -c 'import datetime, sys
now = datetime.datetime.now(datetime.timezone.utc)
print((now - datetime.timedelta(hours=int(sys.argv[1]), seconds=int(sys.argv[2]))).strftime("%Y%m%dT%H%M%SZ"))' "$1" "$2"
}

# Seeds a finished generation that started HOURS ago: the run directory, what its migrate left in the HOME and a cache
# set aside. DEFECT names the one thing to break; $FX/generations.txt remembers "tag run stamp" for the assertions.
seed_generation() {
  local tag="$1" hours="$2" defect="${3:-}" run_stamp stamp run home="$FX/home" suffix run_suffix="${1}xxxxxx"
  run_suffix="${run_suffix:0:6}"
  run_stamp="$(stamp_ago "$hours" 0)"
  stamp="$(stamp_ago "$hours" -45)"
  run="$FX/repo/tmp/native-sync/$run_stamp.$run_suffix"
  mkdir -p "$run/backup/home" "$home/.apm" "$home/.claude" "$home/.agents"
  printf 'home=%s\ncreated=fixture\n' "$home" >"$run/backup/complete"
  printf 'native-migrate stamp: %s\nkept the previous manifest as %s/.apm/apm.yml.%s.bak\n' "$stamp" "$home" "$stamp" >"$run/migrate.log"
  printf '.agents/skills\t1\n' >"$run/after-counts.txt"
  printf 'previous manifest\n' >"$home/.apm/apm.yml.$stamp.bak"
  printf 'moved\t.agents/skills\ndone\t.agents/skills\nmoved\t.claude/skills\ndone\t.claude/skills\nabsent\t.claude/agents\nabsent\t.cursor/agents\nabsent\t.gemini/config/skills\n' >"$home/.apm/native-migrate-$stamp.txt"
  mkdir -p "$home/.agents/skills.bak-$stamp/old" "$home/.claude/skills.bak-$stamp/old"
  printf 'old skill\n' >"$home/.agents/skills.bak-$stamp/old/SKILL.md"
  printf 'old skill\n' >"$home/.claude/skills.bak-$stamp/old/SKILL.md"
  for suffix in deployed.txt deployed-files.txt dropped.txt skipped.txt auto-approved-skips.txt reinstated.txt; do
    printf 'record\n' >"$home/.apm/native-migrate-$stamp.$suffix"
  done
  : >"$home/.apm/native-migrate-$stamp.lost.txt"
  mkdir -p "$home/.cache/apm.native-aside-$run_stamp.$run_suffix"
  printf '%s\t%s\t%s\n' "$tag" "$run_stamp.$run_suffix" "$stamp" >>"$FX/generations.txt"
  case "$defect" in
    "") ;;
    no-after-counts) rm "$run/after-counts.txt" ;;
    other-home) printf 'home=%s/elsewhere\ncreated=fixture\n' "$FX" >"$run/backup/complete" ;;
    missing-bak) rm -r "$home/.claude/skills.bak-$stamp" ;;
    restored) printf 'restored\t.agents/skills\n' >>"$home/.apm/native-migrate-$stamp.txt" ;;
    *) return 1 ;;
  esac
}

gen_run() { awk -F '\t' -v t="$1" '$1 == t { print $2 }' "$FX/generations.txt"; }
gen_stamp() { awk -F '\t' -v t="$1" '$1 == t { print $3 }' "$FX/generations.txt"; }

generation_paths() {
  local run stamp suffix
  run="$(gen_run "$1")"
  stamp="$(gen_stamp "$1")"
  printf '%s\n' "$FX/repo/tmp/native-sync/$run" "$FX/home/.agents/skills.bak-$stamp" "$FX/home/.claude/skills.bak-$stamp" \
    "$FX/home/.apm/apm.yml.$stamp.bak"
  for suffix in txt deployed.txt deployed-files.txt dropped.txt skipped.txt auto-approved-skips.txt reinstated.txt lost.txt; do
    printf '%s\n' "$FX/home/.apm/native-migrate-$stamp.$suffix"
  done
}

assert_generation_kept() {
  local path
  while IFS= read -r path; do
    [ -e "$path" ] || { echo "missing: $path" >&2; return 1; }
  done < <(generation_paths "$1")
}

assert_generation_pruned() {
  local path
  while IFS= read -r path; do
    if [ -e "$path" ] || [ -L "$path" ]; then echo "still there: $path" >&2; return 1; fi
  done < <(generation_paths "$1")
  [ -d "$FX/home/.cache/apm.native-aside-$(gen_run "$1")" ]
}

report_has() {
  grep -qxF "$(IFS=$'\t'; printf '%s' "$*")" "$FX/report.txt"
}

load_report() {
  local reports=("$FX"/repo/tmp/native-sync/*/retention-report.txt)
  [ "${#reports[@]}" -eq 1 ] && [ -f "${reports[0]}" ]
  cp "${reports[0]}" "$FX/report.txt"
}

@test "retention keeps the newest three and anything within seven days, and prunes older successful generations" {
  commit_sync_stubs 0
  seed_generation a 2
  seed_generation b 30
  seed_generation c 100
  seed_generation d 200
  seed_generation e 400
  run_sync
  [ "$status" -eq 0 ]
  assert_generation_kept a
  assert_generation_kept b
  assert_generation_kept c
  assert_generation_pruned d
  assert_generation_pruned e
  load_report
  report_has retained "$(gen_run a)" "$(gen_stamp a)" newest
  report_has retained "$(gen_run b)" "$(gen_stamp b)" newest
  report_has retained "$(gen_run c)" "$(gen_stamp c)" recent
  grep -qE "^pruned"$'\t'"$(gen_run d)"$'\t'"$(gen_stamp d)"$'\t'"[0-9]+$" "$FX/report.txt"
  grep -qE "^pruned"$'\t'"$(gen_run e)"$'\t'"$(gen_stamp e)"$'\t'"[0-9]+$" "$FX/report.txt"
  [ "$(grep -c '^retained' "$FX/report.txt")" -eq 4 ]
  [[ "$output" == *"retention: pruned 2 generations"* ]]
  [ -f "$FX/home/.agents/skills/existing/SKILL.md" ]
}

@test "retention keeps a successful generation older than seven days while it is among the newest three" {
  commit_sync_stubs 0
  seed_generation a 200
  seed_generation b 300
  seed_generation c 400
  seed_generation d 500
  run_sync
  [ "$status" -eq 0 ]
  assert_generation_kept a
  assert_generation_kept b
  assert_generation_pruned c
  assert_generation_pruned d
  load_report
  report_has retained "$(gen_run a)" "$(gen_stamp a)" newest
  report_has retained "$(gen_run b)" "$(gen_stamp b)" newest
}

@test "retention never deletes generations that failed or cannot be matched, and lists them with the reason" {
  commit_sync_stubs 0
  seed_generation ok1 2
  seed_generation ok2 3
  seed_generation old 730
  seed_generation failed 720 no-after-counts
  seed_generation foreign 721 other-home
  seed_generation nobak 722 missing-bak
  seed_generation undone 723 restored
  seed_generation twin 724
  local twin_stamp orphan=20260101T000000Z
  twin_stamp="$(gen_stamp twin)"
  mkdir -p "$FX/repo/tmp/native-sync/20260101T000001Z.claim1"
  printf 'native-migrate stamp: %s\n' "$twin_stamp" >"$FX/repo/tmp/native-sync/20260101T000001Z.claim1/migrate.log"
  mkdir -p "$FX/home/.agents/skills.bak-$orphan"
  printf 'moved\t.agents/skills\ndone\t.agents/skills\n' >"$FX/home/.apm/native-migrate-$orphan.txt"
  mkdir -p "$FX/repo/tmp/native-sync/manual-keep"
  printf 'log\n' >"$FX/repo/tmp/native-sync/20260101-sync.log"
  run_sync
  [ "$status" -eq 0 ]
  assert_generation_pruned old
  local tag
  for tag in failed foreign nobak undone twin; do
    [ -d "$FX/repo/tmp/native-sync/$(gen_run "$tag")" ]
    [ -d "$FX/home/.agents/skills.bak-$(gen_stamp "$tag")" ]
    [ -f "$FX/home/.apm/native-migrate-$(gen_stamp "$tag").txt" ]
    [ -f "$FX/home/.apm/apm.yml.$(gen_stamp "$tag").bak" ]
    [ -d "$FX/home/.cache/apm.native-aside-$(gen_run "$tag")" ]
  done
  [ -d "$FX/repo/tmp/native-sync/20260101T000001Z.claim1" ]
  [ -d "$FX/home/.agents/skills.bak-$orphan" ]
  [ -f "$FX/home/.apm/native-migrate-$orphan.txt" ]
  [ -d "$FX/repo/tmp/native-sync/manual-keep" ]
  [ -f "$FX/repo/tmp/native-sync/20260101-sync.log" ]
  load_report
  grep -qE "^unjudged"$'\t'"$(gen_run failed)"$'\t'"no after-counts.txt" "$FX/report.txt"
  grep -qE "^unjudged"$'\t'"$(gen_run foreign)"$'\t'"backup is for another HOME" "$FX/report.txt"
  grep -qE "^unjudged"$'\t'"$(gen_run nobak)"$'\t'"skills.bak-$(gen_stamp nobak) missing for .claude/skills" "$FX/report.txt"
  grep -qE "^unjudged"$'\t'"$(gen_run undone)"$'\t'"record has restored lines" "$FX/report.txt"
  grep -qE "^unjudged"$'\t'"$(gen_run twin)"$'\t'"another run directory names the same migrate stamp" "$FX/report.txt"
  grep -qE "^unjudged"$'\t'"20260101T000001Z.claim1"$'\t' "$FX/report.txt"
  grep -qE "^unjudged"$'\t'"migrate-$orphan"$'\t'"no run directory names this stamp" "$FX/report.txt"
  grep -qE "^unjudged"$'\t'"manual-keep"$'\t' "$FX/report.txt"
  [ "$(grep -c "migrate-$(gen_stamp failed)" "$FX/report.txt")" -eq 0 ]
}

@test "retention does not run, and the old generations stay, when a stage after migrate fails" {
  commit_sync_stubs 1
  seed_generation a 2
  seed_generation b 30
  seed_generation c 100
  seed_generation d 200
  seed_generation e 400
  run_sync
  [ "$status" -ne 0 ]
  [[ "$output" != *"retention:"* ]]
  assert_generation_kept a
  assert_generation_kept b
  assert_generation_kept c
  assert_generation_kept d
  assert_generation_kept e
  [ -z "$(find "$FX/repo/tmp/native-sync" -name 'retention*')" ]
}

@test "a failed prune stops sync with a message that the distribution itself completed" {
  [ "$(id -u)" -ne 0 ] || skip "root ignores directory permissions"
  commit_sync_stubs 0
  seed_generation a 2
  seed_generation b 30
  seed_generation c 100
  seed_generation d 200
  mkdir "$FX/repo/tmp/native-sync/$(gen_run d)/locked"
  : >"$FX/repo/tmp/native-sync/$(gen_run d)/locked/file"
  chmod 555 "$FX/repo/tmp/native-sync/$(gen_run d)/locked"
  run_sync
  [ "$status" -ne 0 ]
  [[ "$output" == *"the distribution above completed; only pruning the old generations failed"* ]]
  [ -d "$FX/repo/tmp/native-sync/$(gen_run d)" ]
  assert_generation_kept a
}
