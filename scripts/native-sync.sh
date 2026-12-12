#!/usr/bin/env bash
# Sourced by native.sh so sync's internal stages use the same HOME and loss guards.

sync_usage() {
  cat <<'EOF'
Usage: scripts/native.sh sync [--source-ref SHA] [--https] [--rehearse-only]
                             [--allow-drop ROOT/ENTRY] [--allow-skip ROOT/ENTRY]
                             [--home DISPOSABLE_DIR | --real-home]

Defaults to the real HOME and HEAD. HEAD must be clean and equal the source repository's current main SHA.
Takes a fresh backup, rehearses migrate, checks the reports, moves caches aside, migrates, writes the OpenCode guide,
runs doctor, and reports before/after entry counts. Existing native guards remain active. No sessions are closed.

--allow-drop and --allow-skip are repeatable exact paths from the rehearsal reports. Missing or extra approvals stop
before real migration; review the reports printed on failure, then re-run with the intended paths only.
--rehearse-only performs the backup and migrate rehearsal, prints candidate provenance and before/after counts, then
stops before cache movement or migration. Drops and unapproved skips remain pending and make the command exit non-zero.
--https uses invocation-only Git config to keep GitHub URLs on HTTPS. Original Git config files are unchanged.
Logs, the backup and rehearsal go under tmp/native-sync/ in this checkout. A successful sync ends by deleting the older
successful generations (run directory, <root>.bak-<UTC>, native-migrate-<UTC>.* and the kept apm.yml copy) that are
neither among the newest 3 nor within the last 7 days. Generations that failed or cannot be matched are never deleted; they
are listed in retention-report.txt of the run directory. Caches are moved, never deleted.
Failures after migrate has claimed a stamp print its rollback command; rollback restores only the migrated roots.
A stopped run reports its stage and whether the HOME roots were migrated. Run directories of syncs that stopped before
migrate can be reclaimed with scripts/native.sh retention-reclaim (lists only; --apply deletes).
Use the backup and docs/native-distribution.md for the other files and for restoring caches.
EOF
}

sync_native() {
  bash "$SCRIPT_DIR/native.sh" "$@"
}

sync_workspace() {
  native_workspace "$SYNC_HOME" "$@"
}

sync_exact_entry() {
  local path="$1" root name
  for root in $MIGRATE_ROOTS; do
    case "$path" in
      "$root/"*)
        name="${path#"$root/"}"
        [[ "$name" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] && return 0
        ;;
    esac
  done
  fail "expected an exact migrated ROOT/ENTRY path, got: $path"
}

sync_https_rule() {
  local file="$1" prefix="$2" https
  case "$prefix" in
    https://github.com/*) https="$prefix" ;;
    git@github.com:*) https="https://github.com/${prefix#git@github.com:}" ;;
    ssh://git@github.com/*) https="https://github.com/${prefix#ssh://git@github.com/}" ;;
    *) return ;;
  esac
  git -C "$REPO_ROOT" config --file "$file" --add "url.$https.insteadOf" "$prefix"
}

sync_https() {
  local globals system directory file path entry prefix
  globals="$(git -C "$REPO_ROOT" var GIT_CONFIG_GLOBAL)" || fail "cannot discover Git global config paths"
  system="$(GIT_CONFIG_NOSYSTEM=0 git -C "$REPO_ROOT" var GIT_CONFIG_SYSTEM)" || fail "cannot discover Git system config paths"
  mkdir -p "$REPO_ROOT/tmp/native-https"
  directory="$(mktemp -d "$REPO_ROOT/tmp/native-https/run.XXXXXX")"
  for file in "$directory/global" "$directory/system"; do
    for prefix in "$SOURCE_URL" https://github.com/ git@github.com: ssh://git@github.com/; do sync_https_rule "$file" "$prefix"; done
  done
  # Git chooses the first equal-length insteadOf match; put transport rules before the original config includes.
  {
    git -C "$REPO_ROOT" config --null --get-regexp '^url\..*\.insteadof$' || [ "$?" = 1 ]
  } | while IFS= read -r -d '' entry; do
    prefix="${entry#*$'\n'}"
    for file in "$directory/global" "$directory/system"; do sync_https_rule "$file" "$prefix"; done
  done
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    case "$path" in /*) ;; *) path="$PWD/$path" ;; esac
    git -C "$REPO_ROOT" config --file "$directory/global" --add include.path "$path"
  done <<<"$globals"
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    case "$path" in /*) ;; *) path="$PWD/$path" ;; esac
    git -C "$REPO_ROOT" config --file "$directory/system" --add include.path "$path"
  done <<<"$system"
  export GIT_CONFIG_GLOBAL="$directory/global" GIT_CONFIG_SYSTEM="$directory/system" APM_NATIVE_HTTPS=1
}

sync_assert_source() {
  local sha="$1" remote dirty resolved
  [ "$(git -C "$REPO_ROOT" rev-parse --verify HEAD)" = "$sha" ] || fail "local HEAD must equal --source-ref $sha"
  dirty="$(git -C "$REPO_ROOT" status --porcelain --untracked-files=all)" || fail "cannot inspect the source checkout"
  [ -z "$dirty" ] || fail "native:sync requires a clean source checkout"
  if [ "${APM_NATIVE_HTTPS:-0}" = 1 ]; then
    case "$SOURCE_URL" in
      https://github.com/* | git@github.com:* | ssh://git@github.com/*)
        resolved="$(git -C "$REPO_ROOT" ls-remote --get-url -- "$SOURCE_URL")" || fail "cannot check HTTPS source URL"
        case "$resolved" in https://github.com/*) ;; *) fail "Git did not resolve the source URL to GitHub HTTPS; no remote request was made" ;; esac
        ;;
    esac
  fi
  remote="$(git -C "$REPO_ROOT" ls-remote --exit-code -- "$SOURCE_URL" refs/heads/main)" || fail "cannot verify the source repository's main SHA"
  [ "$remote" = "$sha"$'\t'refs/heads/main ] || fail "local source $sha differs from the source repository's current main: $remote"
}

sync_mise_install_guard() {
  if ! python3 "$SCRIPT_DIR/native-home.py" check-mise-install-locks "${MISE_CACHE_DIR:-}"; then
    fail "a mise cache lock is active or its owner is unknown; let mise finish, then retry native:sync"
  fi
}

sync_assert_manifest_pins() {
  local sha="$1" manifest_file="$2" manifest
  [ -f "$manifest_file" ] && [ ! -L "$manifest_file" ] || fail "missing plain rendered manifest: $manifest_file"
  manifest="$(render_manifest "$sha" 0)"
  cmp -s <(printf '%s\n' "$manifest") "$manifest_file" || fail "rendered manifest at $manifest_file does not match the expected catalog and manual-skills pins for $sha"
  log "pin check passed: rendered catalog and manual-skills refs use $sha"
}

sync_repository_identity() {
  local value="$1"
  case "$value" in
    https://github.com/*) value="${value#https://github.com/}" ;;
    http://github.com/*) value="${value#http://github.com/}" ;;
    git@github.com:*) value="${value#git@github.com:}" ;;
    ssh://git@github.com/*) value="${value#ssh://git@github.com/}" ;;
    file://*) value="${value#file://}" ;;
  esac
  value="${value%.git}"
  printf '%s\n' "$value"
}

sync_report_candidate() {
  local candidate="$1" lock="$2" source_sha="$3" python provenance repo name pin virtual_path
  local entry="${candidate##*/}" source_path rename status old new old_entry new_entry source_identity
  if [ ! -f "$lock" ] || [ -L "$lock" ]; then
    log "  prior evidence: unknown; the backup has no plain previous apm.lock.yaml"
    return
  fi
  if ! python="$(lock_python)"; then
    log "  prior evidence: unknown; no interpreter with PyYAML is available"
    return
  fi
  if ! provenance="$(env -i "$python" -I "$SCRIPT_DIR/lock-hashes.py" provenance "$lock" "$candidate" 2>/dev/null)" || [ -z "$provenance" ]; then
    log "  prior evidence: unknown; the previous lock does not uniquely identify this candidate"
    return
  fi
  IFS='|' read -r repo name pin virtual_path <<<"$provenance"
  log "  previous lock: package=${name:-unknown} pin=${pin:-unknown} source_path=${virtual_path:-unknown}"
  [ -n "$repo" ] && [ -n "$pin" ] && [ -n "$virtual_path" ] || {
    log "  rename evidence: unknown; the previous lock omits a unique repository, resolved commit, or source path"
    return
  }
  source_identity="$(sync_repository_identity "$SOURCE_URL")"
  [ "$(sync_repository_identity "$repo")" = "$source_identity" ] || {
    log "  rename evidence: unknown; the previous package source is not this authoring repository"
    return
  }
  case "$virtual_path" in
    catalog) source_path="catalog/.apm/skills" ;;
    manual-skills) source_path="manual-skills/.apm/skills" ;;
    *)
      log "  rename evidence: unknown; source path $virtual_path has no native entry mapping"
      return
      ;;
  esac
  if ! git -C "$REPO_ROOT" cat-file -e "$pin^{commit}" 2>/dev/null; then
    log "  rename evidence: unknown; previous pin $pin is not available in the local Git history"
    return
  fi
  rename="$(git -C "$REPO_ROOT" diff --find-renames --name-status "$pin" "$source_sha" -- "$source_path" | awk -F '\t' -v root="$source_path" -v entry="$entry" '
    $1 ~ /^R[0-9]+$/ && NF >= 3 && found == 0 {
      prefix = root "/"
      old_path = $2
      new_path = $3
      old_suffix = prefix entry "/SKILL.md"
      if (old_path != old_suffix || index(new_path, prefix) != 1) next
      new_relative = substr(new_path, length(prefix) + 1)
      if (new_relative !~ /^[A-Za-z0-9][A-Za-z0-9._-]*\/SKILL\.md$/) next
      new_entry = new_relative
      sub(/\/SKILL\.md$/, "", new_entry)
      if (new_entry != entry) {
        print $1 "\t" old_path "\t" new_path
        found = 1
      }
    }
  ')"
  if [ -n "$rename" ]; then
    IFS=$'\t' read -r status old new <<<"$rename"
    log "  rename evidence: $status $old -> $new between $pin and $source_sha in the same skill source lane; --allow-drop remains required"
  else
    log "  rename evidence: no renamed SKILL.md to a different skill directory was found under $source_path between $pin and $source_sha; removal, an undetected rename, or other source changes remain possible"
  fi
}

sync_rehearsal_value() {
  local file="$1" key="$2" value=""
  if [ -f "$file" ] && [ ! -L "$file" ]; then
    value="$(awk -F= -v key="$key" '$1 == key { print $2; exit }' "$file")"
  fi
  printf '%s\n' "${value:-unknown}"
}

sync_rehearsal_file_count() {
  local file="$1"
  if [ -f "$file" ] && [ ! -L "$file" ]; then
    wc -l <"$file" | tr -d ' '
  else
    printf 'unknown\n'
  fi
}

sync_report_rehearsal() {
  local rehearsal="$1" sha="$2" state="${3:-complete}" path
  local lost allowed_lost dropped skipped baseline_skips auto_approved
  if [ -d "$rehearsal/home" ] && [ -f "$SYNC_RUN/before-counts.txt" ]; then
    if [ "$state" = partial ]; then log "partial rehearsal root counts:"; else log "proposed root counts:"; fi
    sync_counts "$rehearsal/home" | awk -F '\t' 'NR == FNR { before[$1] = $2; next } { printf "%s: %d -> %d (%+d)\n", $1, before[$1], $2, $2 - before[$1] }' \
      "$SYNC_RUN/before-counts.txt" -
  else
    log "rehearsal root counts: unavailable"
  fi
  lost="$(sync_rehearsal_value "$rehearsal/result.txt" lost)"
  allowed_lost="$(sync_rehearsal_value "$rehearsal/result.txt" allowed_lost)"
  dropped="$(sync_rehearsal_value "$rehearsal/result.txt" dropped)"
  skipped="$(sync_rehearsal_value "$rehearsal/result.txt" skip)"
  auto_approved="$(sync_rehearsal_value "$rehearsal/result.txt" auto_approved_skips)"
  baseline_skips="$(sync_rehearsal_value "$rehearsal/result.txt" baseline_skips)"
  [ "$lost" != unknown ] || lost="$(sync_rehearsal_file_count "$rehearsal/lost.txt")"
  [ "$allowed_lost" != unknown ] || allowed_lost="$(sync_rehearsal_file_count "$rehearsal/allowed-lost.txt")"
  [ "$dropped" != unknown ] || dropped="$(sync_rehearsal_file_count "$rehearsal/dropped.txt")"
  [ "$skipped" != unknown ] || skipped="$(sync_rehearsal_file_count "$rehearsal/skipped.txt")"
  [ "$auto_approved" != unknown ] || auto_approved="$(sync_rehearsal_file_count "$rehearsal/auto-approved-skips.txt")"
  if [ "$baseline_skips" = unknown ] && [ -f "$rehearsal/apm.log" ]; then
    baseline_skips="$(grep -c 'no trustworthy local deployment baseline' "$rehearsal/apm.log" || true)"
  fi
  log "rehearsal counters: lost=$lost allowed_lost=$allowed_lost dropped=$dropped baseline_skips=$baseline_skips skip=$skipped auto_approved_skips=$auto_approved"
  if [ -f "$rehearsal/dropped.txt" ] && [ ! -L "$rehearsal/dropped.txt" ] && [ -s "$rehearsal/dropped.txt" ]; then
    log "drop candidates:"
    while IFS= read -r path; do
      [ -n "$path" ] || continue
      log "  $path"
      sync_report_candidate "$path" "$SYNC_RUN/backup/home/.apm/apm.lock.yaml" "$sha"
    done <"$rehearsal/dropped.txt"
  fi
  if [ -f "$rehearsal/skipped.txt" ] && [ ! -L "$rehearsal/skipped.txt" ] && [ -s "$rehearsal/skipped.txt" ]; then
    log "skip candidates:"
    while IFS= read -r path; do [ -z "$path" ] || log "  $path"; done <"$rehearsal/skipped.txt"
  fi
  if [ -f "$rehearsal/auto-approved-skips.txt" ] && [ ! -L "$rehearsal/auto-approved-skips.txt" ] && [ -s "$rehearsal/auto-approved-skips.txt" ]; then
    log "skip entries matched the previous lock hashes and need no --allow-skip:"
    while IFS= read -r path; do [ -z "$path" ] || log "  $path"; done <"$rehearsal/auto-approved-skips.txt"
  fi
}

sync_counts() {
  local home="$1" root count
  for root in $MIGRATE_ROOTS; do
    count=0
    if [ -d "$home/$root" ]; then count="$(find -H "$home/$root" -mindepth 1 -maxdepth 1 -print0 | tr -cd '\000' | wc -c | tr -d ' ')"; fi
    printf '%s\t%s\n' "$root" "$count"
  done
}

sync_stage() {
  local stage="$1"
  shift
  SYNC_STAGE="$stage"
  log "native:sync: $stage (log: $SYNC_RUN/$stage.log)"
  "$@" 2>&1 | tee "$SYNC_RUN/$stage.log"
}

sync_review_entries() {
  local file="$1" approved="$2" kind="$3" path actual
  [ -f "$file" ] && [ ! -L "$file" ] || fail "missing plain rehearsal report: $file"
  while IFS= read -r path; do
    [ -n "$path" ] || fail "blank path in $file"
    sync_exact_entry "$path"
  done <"$file"
  actual="$(LC_ALL=C sort -u "$file")"
  [ "$actual" = "$(printf '%s' "$approved" | LC_ALL=C sort -u)" ] || {
    log "Review $file and approve only intended paths with --allow-$kind ROOT/ENTRY (extra approvals also fail):"
    cat "$file" >&2
    log "Original entries remain in $SYNC_RUN/backup/home; proposed entries are in the rehearsal's home directory."
    fail "the reported $kind list differs from the exact approvals"
  }
}

sync_review_rehearsal() {
  local rehearsal="$1" sha="$2" stamp deployed="" want candidate
  WORKSPACE_ONLY=0
  assert_migrate_rehearsal "$SYNC_HOME" "$sha" "$rehearsal"
  sync_assert_manifest_pins "$sha" "$rehearsal/home/.apm/apm.yml"
  for want in lost-all.txt allowed-lost.txt lost.txt apm.log; do
    [ -f "$rehearsal/$want" ] && [ ! -L "$rehearsal/$want" ] || fail "missing plain rehearsal report: $rehearsal/$want"
  done
  for want in dropped.txt skipped.txt auto-approved-skips.txt; do
    [ -f "$rehearsal/$want" ] && [ ! -L "$rehearsal/$want" ] || fail "missing plain rehearsal report: $rehearsal/$want"
  done
  LC_ALL=C sort -cu "$rehearsal/lost-all.txt" || fail "lost-all report must be sorted and unique"
  [ ! -s "$rehearsal/lost.txt" ] || fail "rehearsal lost files; review $rehearsal/lost.txt"
  for candidate in "$rehearsal/home/.apm"/native-migrate-*.deployed.txt; do
    [ -f "$candidate" ] && [ ! -L "$candidate" ] || continue
    [ -z "$deployed" ] || fail "expected one rehearsal deployment record in $rehearsal"
    deployed="$candidate"
  done
  [ -n "$deployed" ] || fail "missing rehearsal deployment record in $rehearsal"
  stamp="${deployed##*/native-migrate-}"
  stamp="${stamp%.deployed.txt}"
  assert_stamp "$stamp"
  allowed_lost_paths "$rehearsal/lost-all.txt" "$rehearsal/home" "$deployed" >"$SYNC_RUN/expected-allowed-lost.txt"
  cmp -s "$SYNC_RUN/expected-allowed-lost.txt" "$rehearsal/allowed-lost.txt" || fail "allowed-lost report does not match native loss rules: $rehearsal/allowed-lost.txt"
  LC_ALL=C comm -23 "$rehearsal/lost-all.txt" <(cut -f1 "$rehearsal/allowed-lost.txt") >"$SYNC_RUN/unapproved-loss.txt"
  [ ! -s "$SYNC_RUN/unapproved-loss.txt" ] || fail "loss outside native allowed-lost rules; review $SYNC_RUN/unapproved-loss.txt"
  for want in "allowed_lost=$(wc -l <"$rehearsal/allowed-lost.txt" | tr -d ' ')" "dropped=$(wc -l <"$rehearsal/dropped.txt" | tr -d ' ')"; do
    result_has "$rehearsal" "$want" || fail "rehearsal report count differs: $want"
  done
  if [ -f "$rehearsal/apm.log" ] && grep -q 'no trustworthy local deployment baseline' "$rehearsal/apm.log"; then fail "rehearsal skipped a deployment baseline; review $rehearsal/apm.log"; fi
  sync_report_rehearsal "$rehearsal" "$sha"
  if [ -s "$rehearsal/auto-approved-skips.txt" ]; then
    log "$(wc -l <"$rehearsal/auto-approved-skips.txt" | tr -d ' ') skipped entries need no --allow-skip: their old files match the previous lock's hashes (list: $rehearsal/auto-approved-skips.txt)"
  fi
  sync_review_entries "$rehearsal/dropped.txt" "$SYNC_ALLOW_DROP" drop
  sync_review_entries "$rehearsal/skipped.txt" "$SYNC_ALLOW_SKIP" skip
}

sync_move_caches() {
  local path source destination parent
  for path in .cache/apm Library/Caches/apm; do
    source="$SYNC_HOME/$path"
    if [ ! -e "$source" ] && [ ! -L "$source" ]; then continue; fi
    parent="$(physical_path "$(dirname "$source")")"
    case "$parent/" in "$SYNC_HOME/"*) ;; *) fail "cache parent leaves HOME: $parent" ;; esac
    destination="$source.native-aside-${SYNC_RUN##*/}"
    [ ! -e "$destination" ] && [ ! -L "$destination" ] || fail "cache aside path already exists: $destination"
  done
  for path in .cache/apm Library/Caches/apm; do
    source="$SYNC_HOME/$path"
    if [ ! -e "$source" ] && [ ! -L "$source" ]; then continue; fi
    destination="$source.native-aside-${SYNC_RUN##*/}"
    mv -n "$source" "$destination"
    [ ! -e "$source" ] && [ ! -L "$source" ] || fail "cache could not be moved without overwriting $destination"
    printf '%s\t%s\n' "$source" "$destination" >>"$SYNC_RUN/cache-aside.txt"
    log "cache kept at $destination"
  done
}

sync_migrate_stamp() {
  local lines
  [ -f "$SYNC_RUN/migrate.log" ] || return 1
  lines="$(sed -nE 's/^native-migrate stamp: ([0-9]{8}T[0-9]{6}Z)$/\1/p' "$SYNC_RUN/migrate.log")"
  [[ "$lines" =~ ^[0-9]{8}T[0-9]{6}Z$ ]] || return 1
  [ -f "$(migrate_record "$SYNC_HOME" "$lines")" ] && [ ! -L "$(migrate_record "$SYNC_HOME" "$lines")" ] || return 1
  printf '%s\n' "$lines"
}

sync_retention() {
  local plan
  plan="$(retention_plan "$SYNC_HOME" "$REPO_ROOT/tmp/native-sync" "$SYNC_RUN" "$(date -u +%Y%m%dT%H%M%SZ)")" || return 1
  retention_apply "$SYNC_HOME" "$REPO_ROOT/tmp/native-sync" "$SYNC_RUN" "$SYNC_RUN/retention-report.txt" "$plan"
}

sync_finish() {
  local status=$? stamp="" source destination roots="not migrated"
  trap - EXIT
  if [ "$SYNC_MIGRATED" = 1 ]; then
    roots=migrated
  elif [ "$SYNC_STAGE" = migrate ]; then
    roots="unconfirmed (the migrate stage did not finish cleanly; check migrate.log; a rollback command follows when a migrate stamp was recorded)"
  fi
  stamp="$(sync_migrate_stamp)" || stamp=""
  if [ "$status" != 0 ] && [ "$SYNC_DISTRIBUTED" = 1 ]; then
    log "the distribution above completed; only pruning the old generations failed (exit $status, log: $SYNC_RUN/retention.log). This failure needs no rollback."
  elif [ "$status" != 0 ]; then
    log "native:sync stopped (exit $status) at stage ${SYNC_STAGE:-none}; HOME roots: $roots; backup and logs: $SYNC_RUN"
  fi
  if [ "$status" != 0 ] && [ "$SYNC_HTTPS" = 0 ] && grep -qsE 'ssh: connect to host (ssh\.)?github\.com port [0-9]+' "$SYNC_RUN"/*.log; then
    log "GitHub over SSH failed (the rehearsal's disposable HOME may not load your ~/.ssh/config); retry over HTTPS: mise run native:sync -- --https"
  fi
  if [ -n "$stamp" ]; then
    printf 'Rollback of the migrated roots: %s\n' "$(migrate_rollback_command "$SYNC_HOME" "$SYNC_REAL_HOME" "$stamp")" >&2
    log "Other native outputs require the backup at $SYNC_RUN/backup (docs/native-distribution.md)."
  elif [ -f "$SYNC_RUN/migrate.log" ]; then
    log "No unique recorded migrate stamp was confirmed; inspect $SYNC_RUN/migrate.log before choosing a rollback."
  fi
  if [ -s "$SYNC_RUN/cache-aside.txt" ]; then
    log "Caches remain aside (move a regenerated cache to a fresh name before restoring; delete neither copy):"
    while IFS=$'\t' read -r source destination; do printf '  %q -> %q\n' "$destination" "$source" >&2; done <"$SYNC_RUN/cache-aside.txt"
  fi
  exit "$status"
}

cmd_sync() (
  local source_ref=HEAD https=0 rehearse_only=0 home_dir="" real_home=1 selected_home="" sha backup rehearsal path stamp rehearsal_status=0
  local sync_args=(sync "$@")
  SYNC_ALLOW_DROP="" SYNC_ALLOW_SKIP=""
  while [ $# -gt 0 ]; do
    case "$1" in
      -h | --help)
        sync_usage
        return
        ;;
      --source-ref | --home | --allow-drop | --allow-skip)
        [ $# -ge 2 ] || fail "$1 needs a value"
        case "$1" in
          --source-ref) source_ref="$2" ;;
          --home)
            [ "$selected_home" != real ] || fail "pass either --home or --real-home"
            home_dir="$2"
            real_home=0
            selected_home=disposable
            ;;
          --allow-drop)
            sync_exact_entry "$2"
            SYNC_ALLOW_DROP+="$2"$'\n'
            ;;
          --allow-skip)
            sync_exact_entry "$2"
            SYNC_ALLOW_SKIP+="$2"$'\n'
            ;;
        esac
        shift 2
        ;;
      --https)
        https=1
        shift
        ;;
      --rehearse-only)
        rehearse_only=1
        shift
        ;;
      --real-home)
        [ "$selected_home" != disposable ] || fail "pass either --home or --real-home"
        selected_home=real
        shift
        ;;
      *) fail "unknown sync option: $1" ;;
    esac
  done
  HOME_DIR="$home_dir" REAL_HOME="$real_home"
  SYNC_HOME="$(target_home sync)" SYNC_REAL_HOME="$real_home"
  SYNC_HTTPS="$https" SYNC_DISTRIBUTED=0 SYNC_STAGE="" SYNC_MIGRATED=0
  SYNC_REHEARSE_ONLY="$rehearse_only"
  assert_not_checkout "$SYNC_HOME"
  if ! native_lock_held "$SYNC_HOME"; then
    native_lock_command "$SYNC_HOME" "${sync_args[@]}"
    return
  fi
  sync_mise_install_guard
  [ "$https" = 0 ] || sync_https
  sha="$(git -C "$REPO_ROOT" rev-parse --verify "$source_ref^{commit}")" || fail "--source-ref must be a local commit"
  sync_assert_source "$sha"
  python3 "$SCRIPT_DIR/native-home.py" check-opencode "$SYNC_HOME"
  local home_args=(--real-home)
  if [ "$real_home" = 0 ]; then home_args=(--home "$SYNC_HOME"); fi
  assert_backup_dir_outside_targets "$SYNC_HOME" "$(physical_path "$REPO_ROOT/tmp/native-sync")"
  mkdir -p "$REPO_ROOT/tmp/native-sync"
  SYNC_RUN="$(mktemp -d "$REPO_ROOT/tmp/native-sync/$(date -u +%Y%m%dT%H%M%SZ).XXXXXX")"
  trap sync_finish EXIT
  log "native:sync source=$sha home=$SYNC_HOME logs=$SYNC_RUN"
  sync_counts "$SYNC_HOME" >"$SYNC_RUN/before-counts.txt"
  sync_stage plan sync_native plan --source-ref "$sha"
  backup="$SYNC_RUN/backup"
  sync_stage backup sync_native backup "${home_args[@]}" --backup-dir "$backup"
  if sync_stage rehearse sync_native rehearse "${home_args[@]}" --backup-dir "$backup" --source-ref "$sha" --migrate; then
    rehearsal_status=0
    SYNC_STAGE=review-rehearsal
  else
    rehearsal_status=$?
  fi
  rehearsal=""
  for path in "$backup"/rehearsal-*; do
    [ -d "$path" ] || continue
    [ -z "$rehearsal" ] || fail "expected one fresh rehearsal under $backup"
    rehearsal="$path"
  done
  if [ -z "$rehearsal" ]; then
    if [ "$rehearsal_status" != 0 ]; then exit "$rehearsal_status"; fi
    fail "no rehearsal directory under $backup"
  fi
  if [ "$rehearsal_status" != 0 ]; then
    SYNC_STAGE=review-rehearsal
    sync_report_rehearsal "$rehearsal" "$sha" partial || log "rehearsal summary could not be completed; inspect $rehearsal/result.txt and the stage log"
    exit "$rehearsal_status"
  fi
  SYNC_STAGE=review-rehearsal
  sync_review_rehearsal "$rehearsal" "$sha"
  if [ "$rehearse_only" = 1 ]; then
    log "native:sync rehearsal completed: $sha (no HOME migration or cache movement; backup and logs: $SYNC_RUN)"
    trap - EXIT
    return 0
  fi
  SYNC_STAGE=move-caches
  sync_assert_source "$sha"
  sync_move_caches
  sync_stage migrate sync_native migrate "${home_args[@]}" --source-ref "$sha" --rehearsal "$rehearsal"
  SYNC_MIGRATED=1
  sync_assert_manifest_pins "$sha" "$SYNC_HOME/.apm/apm.yml"
  SYNC_STAGE=migrate-stamp
  stamp="$(sync_migrate_stamp)" || fail "migrate did not print one valid recorded stamp; inspect $SYNC_RUN/migrate.log"
  SYNC_STAGE=review-entries
  sync_review_entries "$SYNC_HOME/.apm/native-migrate-$stamp.dropped.txt" "$SYNC_ALLOW_DROP" drop
  sync_review_entries "$SYNC_HOME/.apm/native-migrate-$stamp.skipped.txt" "$SYNC_ALLOW_SKIP" skip
  sync_stage mcp-distribution run_apm_mcp_distribution "$SYNC_HOME"
  sync_stage opencode sync_workspace sync:opencode
  sync_stage doctor sync_workspace doctor
  sync_stage doctor-intake sync_workspace doctor-intake
  SYNC_STAGE=counts
  sync_counts "$SYNC_HOME" >"$SYNC_RUN/after-counts.txt.partial"
  awk -F '\t' 'NR == FNR { before[$1] = $2; next } { printf "%s: %d -> %d (%+d)\n", $1, before[$1], $2, $2 - before[$1] }' \
    "$SYNC_RUN/before-counts.txt" "$SYNC_RUN/after-counts.txt.partial"
  log "native:sync completed: $sha (backup and logs: $SYNC_RUN)"
  # Retention reads after-counts.txt as the mark of a sync that passed every stage, so it appears only once that is true.
  mv "$SYNC_RUN/after-counts.txt.partial" "$SYNC_RUN/after-counts.txt"
  SYNC_DISTRIBUTED=1
  sync_stage retention sync_retention
)

distribute_usage() {
  cat <<'EOF'
Usage: scripts/native.sh distribute [--rehearse-only] [native:sync options]

Requires the clean primary checkout on main. Fetches origin/main, rejects an ahead or diverged local main, fast-forwards,
then runs native:sync from the refreshed checkout with its refreshed APM CLI pin.
--rehearse-only stops before HOME migration; drops and skipped entries still need exact approvals for a zero exit status.
EOF
}

sync_assert_primary_main() {
  local top git_dir common branch dirty
  top="$(git -C "$REPO_ROOT" rev-parse --show-toplevel)" || fail "cannot identify the source checkout"
  [ "$top" = "$REPO_ROOT" ] || fail "native:distribute must run from the primary authoring checkout root"
  git_dir="$(git -C "$REPO_ROOT" rev-parse --path-format=absolute --git-dir)" || fail "cannot identify the checkout Git directory"
  common="$(git -C "$REPO_ROOT" rev-parse --path-format=absolute --git-common-dir)" || fail "cannot identify the shared Git directory"
  [ "$git_dir" = "$common" ] || fail "native:distribute cannot run from a linked Git worktree"
  branch="$(git -C "$REPO_ROOT" symbolic-ref --short HEAD 2>/dev/null)" || fail "native:distribute requires a branch checkout"
  [ "$branch" = main ] || fail "native:distribute requires the primary checkout on main, found $branch"
  dirty="$(git -C "$REPO_ROOT" status --porcelain --untracked-files=all)" || fail "cannot inspect the source checkout"
  [ -z "$dirty" ] || fail "native:distribute requires a clean source checkout"
}

cmd_distribute() (
  local rehearse_only=0 counts ahead behind sha mise_bin resolved_apm
  local home_dir="" real_home=1 selected_home="" https=0
  local -a original_args forward_args sync_args
  original_args=("$@")
  forward_args=()
  sync_args=()
  SYNC_ALLOW_DROP="" SYNC_ALLOW_SKIP=""
  while [ $# -gt 0 ]; do
    case "$1" in
      -h | --help)
        distribute_usage
        return
        ;;
      --rehearse-only)
        rehearse_only=1
        shift
        ;;
      --source-ref | --source-ref=*)
        fail "native:distribute always uses the refreshed origin/main; --source-ref is not accepted"
        ;;
      --home | --allow-drop | --allow-skip)
        [ $# -ge 2 ] || fail "$1 needs a value"
        case "$1" in
          --home)
            [ "$selected_home" != real ] || fail "pass either --home or --real-home"
            home_dir="$2"
            real_home=0
            selected_home=disposable
            ;;
          --allow-drop)
            sync_exact_entry "$2"
            SYNC_ALLOW_DROP+="$2"$'\n'
            ;;
          --allow-skip)
            sync_exact_entry "$2"
            SYNC_ALLOW_SKIP+="$2"$'\n'
            ;;
        esac
        forward_args+=("$1" "$2")
        shift 2
        ;;
      --https)
        https=1
        forward_args+=("$1")
        shift
        ;;
      --real-home)
        [ "$selected_home" != disposable ] || fail "pass either --home or --real-home"
        selected_home=real
        forward_args+=("$1")
        shift
        ;;
      *)
        fail "unknown native:distribute option: $1"
        ;;
    esac
  done
  sync_assert_primary_main
  HOME_DIR="$home_dir" REAL_HOME="$real_home"
  SYNC_HOME="$(target_home native:distribute)"
  assert_not_checkout "$SYNC_HOME"
  if ! native_lock_held "$SYNC_HOME"; then
    native_lock_command "$SYNC_HOME" distribute "${original_args[@]+"${original_args[@]}"}"
    return
  fi
  sync_mise_install_guard
  sync_assert_primary_main
  [ "$https" = 0 ] || sync_https
  git -C "$REPO_ROOT" fetch --no-tags origin refs/heads/main:refs/remotes/origin/main || fail "cannot fetch origin/main"
  counts="$(git -C "$REPO_ROOT" rev-list --left-right --count HEAD...refs/remotes/origin/main)" || fail "cannot compare main with origin/main"
  read -r ahead behind <<<"$counts"
  [[ "${ahead:-}" =~ ^[0-9]+$ && "${behind:-}" =~ ^[0-9]+$ ]] || fail "cannot parse the main/origin comparison"
  [ "$ahead" = 0 ] || fail "local main is ahead of or diverged from origin/main; native:distribute will not publish or rewrite local commits"
  if [ "$behind" -gt 0 ]; then
    git -C "$REPO_ROOT" merge --ff-only refs/remotes/origin/main || fail "origin/main cannot be fast-forwarded"
  fi
  dirty="$(git -C "$REPO_ROOT" status --porcelain --untracked-files=all)" || fail "cannot inspect the refreshed source checkout"
  [ -z "$dirty" ] || fail "the refreshed source checkout is not clean"
  sha="$(git -C "$REPO_ROOT" rev-parse --verify HEAD^{commit})" || fail "cannot resolve refreshed main"
  if [ "$APM_BIN_OVERRIDE_SET" = 1 ]; then
    [ -n "$APM_BIN_OVERRIDE" ] || fail "APM_BIN was explicitly set but empty"
    resolved_apm="$APM_BIN_OVERRIDE"
  else
    mise_bin="$(command -v mise)" || fail "mise is required to resolve the refreshed APM CLI pin"
    if ! resolved_apm="$(cd "$REPO_ROOT" && "$mise_bin" which apm)"; then
      fail "the refreshed main's pinned APM CLI is not installed; install that project pin, then retry native:distribute -- (mise run --skip-tools native:distribute)"
    fi
    [ -x "$resolved_apm" ] || fail "mise resolved the refreshed APM CLI to a missing executable: $resolved_apm"
  fi
  if [ "$rehearse_only" = 1 ]; then sync_args+=(--rehearse-only); fi
  sync_args+=(--source-ref "$sha" "${forward_args[@]+"${forward_args[@]}"}")
  log "native:distribute refreshed main=$sha (primary checkout, ff-only)"
  log "native:distribute APM CLI resolved from refreshed main: $resolved_apm"
  APM_BIN="$resolved_apm" bash "$REPO_ROOT/scripts/native.sh" sync "${sync_args[@]}"
)
