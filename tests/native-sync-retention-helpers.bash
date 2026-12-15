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

completion_line() {
  bash -c '. "$1/scripts/native.sh"; migrate_completion_line "$2" "$3"' _ "$FX/repo" "$1" "$2"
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
  printf '%s\n' "$(completion_line "$home" "$stamp")" >>"$run/migrate.log"
  printf '.agents/skills\t1\n.claude/skills\t1\n' >"$run/before-counts.txt"
  printf '.agents/skills\t1\n.claude/skills\t1\n' >"$run/after-counts.txt"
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
    cache-aside-only) rm "$run/after-counts.txt" "$run/migrate.log"; printf 'src\tdst\n' >"$run/cache-aside.txt" ;;
    before-migrate) rm "$run/after-counts.txt" "$run/migrate.log"; rm -r "$home/.cache/apm.native-aside-$run_stamp.$run_suffix" ;;
    aside-in-home-only) rm "$run/after-counts.txt" "$run/migrate.log" ;;
    other-home) printf 'home=%s/elsewhere\ncreated=fixture\n' "$FX" >"$run/backup/complete" ;;
    missing-bak) rm -r "$home/.claude/skills.bak-$stamp" ;;
    restored) printf 'restored\t.agents/skills\n' >>"$home/.apm/native-migrate-$stamp.txt" ;;
    short-counts) printf '.agents/skills\t1\n' >"$run/after-counts.txt" ;;
    cut-counts) printf '.agents/skills\t1\n.claude/skills\t1' >"$run/after-counts.txt" ;;
    nul-counts) printf '.agents/skills\t1\n.claude/skills\t1\0' >"$run/after-counts.txt" ;;
    unfinished-migrate) sed -i.orig '/^migrated /d' "$run/migrate.log" ;;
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

# The plan alone, as of now, for states a whole sync would refuse to run in.
plan_fixture() {
  run bash -c '. "$1/scripts/native.sh"; retention_plan "$2" "$1/tmp/native-sync" "$1/tmp/native-sync/none" "$3"' \
    _ "$FX/repo" "$FX/home" "$(stamp_ago 0 0)"
}
