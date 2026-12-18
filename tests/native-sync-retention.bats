#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

load native-sync-helpers
load native-sync-retention-helpers

setup() {
  prepare_sync_fixture
  seed_sync_repository
}

teardown() {
  chmod -R u+w "$FX/repo/tmp" 2>/dev/null || true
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
  grep -qE "^unjudged"$'\t'"$(gen_run failed)"$'\t'"stopped after migrate began: no after-counts.txt" "$FX/report.txt"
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

@test "the plan leaves a generation alone when its counts are short or its migrate did not report finishing" {
  seed_generation a 2
  seed_generation b 3
  seed_generation c 4
  seed_generation old 300
  seed_generation short 400 short-counts
  seed_generation unfinished 500 unfinished-migrate
  seed_generation cut 600 cut-counts
  seed_generation nul 700 nul-counts
  plan_fixture
  [ "$status" -eq 0 ]
  [ "$(grep -c '^prune' <<<"$output")" -eq 1 ]
  grep -q "^prune"$'\t'"$(gen_run old)"$'\t' <<<"$output"
  grep -q "^unjudged"$'\t'"$(gen_run short)"$'\t'"after-counts.txt is incomplete" <<<"$output"
  grep -q "^unjudged"$'\t'"$(gen_run cut)"$'\t'"after-counts.txt is incomplete" <<<"$output"
  grep -q "^unjudged"$'\t'"$(gen_run nul)"$'\t'"after-counts.txt is incomplete" <<<"$output"
  grep -q "^unjudged"$'\t'"$(gen_run unfinished)"$'\t'"migrate.log does not show the migrate" <<<"$output"
}

@test "the plan leaves every generation alone whose copies sit behind a link, even one that stays inside the HOME" {
  seed_generation a 2
  seed_generation b 3
  seed_generation c 4
  seed_generation old 300
  mv "$FX/home/.claude" "$FX/home/elsewhere"
  ln -s elsewhere "$FX/home/.claude"
  plan_fixture
  [ "$status" -eq 0 ]
  [ "$(grep -c '^prune' <<<"$output")" -eq 0 ]
  grep -q "^unjudged"$'\t'"$(gen_run old)"$'\t'"skills.bak-$(gen_stamp old) is reached through a link" <<<"$output"
}

@test "a record file name cannot add lines to the plan" {
  seed_generation a 2
  seed_generation b 3
  seed_generation c 4
  seed_generation old 300
  : >"$FX/home/.apm/native-migrate-$(gen_stamp old).x"$'\n'"prune"$'\t'"$(gen_run a)"$'\t'"$(gen_stamp a)"$'\t'"-"$'\t'".agents"
  plan_fixture
  [ "$status" -eq 0 ]
  [ "$(grep -c '^prune' <<<"$output")" -eq 0 ]
  [ "$(grep -c "^unjudged"$'\t'"$(gen_run old)"$'\t' <<<"$output")" -eq 1 ]
}

@test "the plan gives a different reason for a run that stopped before migrate, after the caches were set aside, and after migrate began" {
  seed_generation before 300 before-migrate
  seed_generation aside 301 cache-aside-only
  seed_generation begun 302 no-after-counts
  plan_fixture
  [ "$status" -eq 0 ]

  local before_reason aside_reason begun_reason
  before_reason=$(awk -F '\t' -v name="$(gen_run before)" '$1 == "unjudged" && $2 == name { print $3 }' <<<"$output")
  aside_reason=$(awk -F '\t' -v name="$(gen_run aside)" '$1 == "unjudged" && $2 == name { print $3 }' <<<"$output")
  begun_reason=$(awk -F '\t' -v name="$(gen_run begun)" '$1 == "unjudged" && $2 == name { print $3 }' <<<"$output")
  begun_reason=${begun_reason%" (migrate stamp $(gen_stamp begun))"}

  [ -n "$before_reason" ]
  [ -n "$aside_reason" ]
  [ -n "$begun_reason" ]
  [ "$before_reason" != "$aside_reason" ]
  [ "$before_reason" != "$begun_reason" ]
  [ "$aside_reason" != "$begun_reason" ]
}

reclaim_fixture() {
  sync_fixture bash "$FX/repo/scripts/native.sh" retention-reclaim "$@"
}

# A run directory that started HOURS ago and holds only what a sync leaves before it migrates. KIND adds the traces of a
# later stage, or makes the entry something other than a plain run directory of this HOME. $FX/runs.txt remembers "tag name".
seed_stopped_run() {
  local tag="$1" hours="$2" kind="${3:-before-migrate}" suffix="${1}xxxxxx" name run
  suffix="${suffix:0:6}"
  name="$(stamp_ago "$hours" 0).$suffix"
  run="$FX/repo/tmp/native-sync/$name"
  case "$kind" in
    link)
      mkdir -p "$FX/elsewhere"
      printf 'outside\n' >"$FX/elsewhere/keep"
      mkdir -p "$FX/repo/tmp/native-sync"
      ln -s "$FX/elsewhere" "$run"
      ;;
    badname)
      name="manual-$tag"
      run="$FX/repo/tmp/native-sync/$name"
      mkdir -p "$run"
      ;;
    backup-link)
      mkdir -p "$run" "$FX/linked-backup-$tag"
      printf 'x\n' >"$run/before-counts.txt"
      printf 'home=%s\ncreated=fixture\n' "$FX/home" >"$FX/linked-backup-$tag/complete"
      ln -s "$FX/linked-backup-$tag" "$run/backup"
      ;;
    other-home)
      mkdir -p "$run/backup"
      printf 'x\n' >"$run/before-counts.txt"
      printf 'home=%s/elsewhere\ncreated=fixture\n' "$FX" >"$run/backup/complete"
      ;;
    *)
      mkdir -p "$run/backup"
      printf 'x\n' >"$run/before-counts.txt"
      printf 'home=%s\ncreated=fixture\n' "$FX/home" >"$run/backup/complete"
      ;;
  esac
  case "$kind" in
    cache-moved) mkdir -p "$FX/home/.cache/apm.native-aside-$name" ;;
    with-migrate-log) printf 'native-migrate stamp: %s\n' "$(stamp_ago "$hours" -45)" >"$run/migrate.log" ;;
    with-cache-aside) printf 'src\tdst\n' >"$run/cache-aside.txt" ;;
    with-after-counts) printf 'x\n' >"$run/after-counts.txt" ;;
  esac
  printf '%s\t%s\n' "$tag" "$name" >>"$FX/runs.txt"
}

stopped_run() { awk -F '\t' -v t="$1" '$1 == t { print $2 }' "$FX/runs.txt"; }

seed_reclaim_cases() {
  seed_stopped_run old1 240
  seed_stopped_run old2 400
  seed_stopped_run recent 2
  seed_stopped_run sixdays 144
  seed_stopped_run logged 300 with-migrate-log
  seed_stopped_run aside 301 with-cache-aside
  seed_stopped_run counted 302 with-after-counts
  seed_stopped_run linked 303 link
  seed_stopped_run named 304 badname
  seed_stopped_run foreign 305 other-home
  seed_stopped_run moved 306 cache-moved
}

@test "retention-reclaim lists the old runs that stopped before migrate and removes nothing without --apply" {
  seed_reclaim_cases
  run reclaim_fixture
  [ "$status" -eq 0 ]
  grep -qE "^would remove"$'\t'"$(stopped_run old1)"$'\t'"[0-9]+ KiB$" <<<"$output"
  grep -qE "^would remove"$'\t'"$(stopped_run old2)"$'\t'"[0-9]+ KiB$" <<<"$output"
  [ "$(grep -c '^would remove' <<<"$output")" -eq 2 ]
  [[ "$output" == *"Nothing was removed"* ]]
  local tag
  for tag in old1 old2 recent sixdays logged aside counted linked named foreign moved; do
    [ -e "$FX/repo/tmp/native-sync/$(stopped_run "$tag")" ] || [ -L "$FX/repo/tmp/native-sync/$(stopped_run "$tag")" ]
  done
}

@test "retention-reclaim --apply removes only the old runs that stopped before migrate" {
  seed_reclaim_cases
  run reclaim_fixture --real-home --apply
  [ "$status" -eq 0 ]
  [ ! -e "$FX/repo/tmp/native-sync/$(stopped_run old1)" ]
  [ ! -e "$FX/repo/tmp/native-sync/$(stopped_run old2)" ]
  local tag
  for tag in recent sixdays logged aside counted named foreign moved; do
    [ -d "$FX/repo/tmp/native-sync/$(stopped_run "$tag")" ]
  done
  [ -L "$FX/repo/tmp/native-sync/$(stopped_run linked)" ]
  [ -f "$FX/elsewhere/keep" ]
  grep -qE "^removed"$'\t'"$(stopped_run old1)"$'\t' <<<"$output"
  [[ "$output" == *"removed 2 run directories"* ]]
}

@test "retention-reclaim does not run while another native operation holds the HOME lock" {
  seed_reclaim_cases
  python3 "$FX/repo/scripts/native-home.py" run "$FX/home" sleep 30 >/dev/null 2>&1 3>&- &
  local holder=$! tries=0
  until run reclaim_fixture; [[ "$output" == *"another native operation is active"* ]]; do
    tries=$((tries + 1))
    [ "$tries" -lt 50 ] || { pkill -P "$holder" || true; return 1; }
    sleep 0.1
  done
  run reclaim_fixture --apply
  pkill -P "$holder" || true
  wait "$holder" || true
  [ "$status" -ne 0 ]
  [[ "$output" == *"another native operation is active"* ]]
  [ -d "$FX/repo/tmp/native-sync/$(stopped_run old1)" ]
  [ -d "$FX/repo/tmp/native-sync/$(stopped_run old2)" ]
}

# A migrate can run although tee never created migrate.log, so a run is not reclaimable while the HOME holds a migrate of
# the time between this run and the next one.
seed_home_owned_cases() {
  seed_stopped_run foreign 600
  seed_stopped_run later 550 with-migrate-log
  seed_stopped_run nativeowned 500
  seed_stopped_run bakowned 400
  seed_stopped_run recordowned 300
  mkdir -p "$FX/home/.apm" "$FX/home/.claude/skills.native-$(stamp_ago 500 -45)" "$FX/home/.agents/skills.bak-$(stamp_ago 400 -45)"
  : >"$FX/home/.apm/native-migrate-$(stamp_ago 300 -45).txt"
  : >"$FX/home/.apm/native-migrate-$(stamp_ago 550 -45).txt"
}

@test "retention-reclaim lists and removes only runs whose time window holds no migrate of the HOME" {
  seed_home_owned_cases
  run reclaim_fixture
  [ "$status" -eq 0 ]
  grep -qE "^would remove"$'\t'"$(stopped_run foreign)"$'\t' <<<"$output"
  [ "$(grep -c '^would remove' <<<"$output")" -eq 1 ]
  run reclaim_fixture --apply
  [ "$status" -eq 0 ]
  [ ! -e "$FX/repo/tmp/native-sync/$(stopped_run foreign)" ]
  local tag
  for tag in later nativeowned bakowned recordowned; do
    [ -d "$FX/repo/tmp/native-sync/$(stopped_run "$tag")" ]
  done
}

@test "retention-reclaim does not let a run of another HOME end the window of a run of this HOME" {
  seed_stopped_run mine 600
  seed_stopped_run other 550 other-home
  mkdir -p "$FX/home/.apm"
  : >"$FX/home/.apm/native-migrate-$(stamp_ago 500 0).txt"
  run reclaim_fixture
  [ "$status" -eq 0 ]
  [ "$(grep -c '^would remove' <<<"$output")" -eq 0 ]
  run reclaim_fixture --apply
  [ "$status" -eq 0 ]
  [ -d "$FX/repo/tmp/native-sync/$(stopped_run mine)" ]
  [ -d "$FX/repo/tmp/native-sync/$(stopped_run other)" ]
}

@test "retention-reclaim keeps a run while the HOME holds a migrate stamped in the same second as the next run of the HOME" {
  seed_stopped_run mine 600
  seed_stopped_run next 550 with-migrate-log
  mkdir -p "$FX/home/.apm"
  : >"$FX/home/.apm/native-migrate-$(stopped_run next | cut -c1-16).txt"
  run reclaim_fixture
  [ "$status" -eq 0 ]
  [ "$(grep -c '^would remove' <<<"$output")" -eq 0 ]
  run reclaim_fixture --apply
  [ "$status" -eq 0 ]
  [ -d "$FX/repo/tmp/native-sync/$(stopped_run mine)" ]
}

@test "the plan says the caches were set aside when only the HOME shows it" {
  seed_generation aside 300 aside-in-home-only
  [ ! -e "$FX/repo/tmp/native-sync/$(gen_run aside)/cache-aside.txt" ]
  [ -d "$FX/home/.cache/apm.native-aside-$(gen_run aside)" ]
  plan_fixture
  [ "$status" -eq 0 ]
  grep -q "^unjudged"$'\t'"$(gen_run aside)"$'\t'"stopped after the caches were set aside, before migrate: " <<<"$output"
}

@test "retention-reclaim without a native-sync directory lists and removes nothing and succeeds" {
  rm -rf "$FX/repo/tmp/native-sync"
  run reclaim_fixture
  [ "$status" -eq 0 ]
  [[ "$output" == "0 run directories "* ]]
  run reclaim_fixture --apply
  [ "$status" -eq 0 ]
  [[ "$output" == "removed 0 run directories, 0 KiB" ]]
}

@test "retention-reclaim leaves a run whose backup directory is a link to a backup of this HOME" {
  seed_stopped_run old 240
  seed_stopped_run linkedbackup 300 backup-link
  run reclaim_fixture
  [ "$status" -eq 0 ]
  grep -qE "^would remove"$'\t'"$(stopped_run old)"$'\t' <<<"$output"
  [ "$(grep -c '^would remove' <<<"$output")" -eq 1 ]
  run reclaim_fixture --apply
  [ "$status" -eq 0 ]
  [ ! -e "$FX/repo/tmp/native-sync/$(stopped_run old)" ]
  [ -d "$FX/repo/tmp/native-sync/$(stopped_run linkedbackup)" ]
}
