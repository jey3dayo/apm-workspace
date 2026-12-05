# Prunes old native:sync generations: a run directory under tmp/native-sync plus what its migrate left in the HOME.
# Only a generation that provably finished is removed; anything else is kept and listed (docs/native-distribution.md).
RETENTION_KEEP_GENERATIONS=3
RETENTION_KEEP_DAYS=7
RETENTION_RECORD_SUFFIXES="txt deployed.txt deployed-files.txt dropped.txt skipped.txt auto-approved-skips.txt reinstated.txt lost.txt"
RETENTION_RUN_PATTERN='^[0-9]{8}T[0-9]{6}Z\.[A-Za-z0-9]{6}$'
RETENTION_STAMP_PATTERN='^[0-9]{8}T[0-9]{6}Z$'
RETENTION_MANIFEST_PATTERN='^[0-9]{8}T[0-9]{6}Z(\.[0-9]+)?\.bak$'

retention_plain_file() {
  [ -f "$1" ] && [ ! -L "$1" ]
}

retention_plain_dir() {
  [ -d "$1" ] && [ ! -L "$1" ]
}

retention_present() {
  [ -e "$1" ] || [ -L "$1" ]
}

retention_label() {
  printf '%s' "$1" | LC_ALL=C tr '\t\n' '??'
}

# True when no component of $1 is a link: a link inside the HOME could lead to the copies of another HOME kept there.
retention_unlinked() {
  local physical
  physical="$(physical_path "$1")" || return 1
  [ "$physical" = "$1" ]
}

retention_known_suffix() {
  local suffix
  for suffix in $RETENTION_RECORD_SUFFIXES; do
    [ "$suffix" = "$1" ] && return 0
  done
  return 1
}

retention_is_migrate_root() {
  local root
  for root in $MIGRATE_ROOTS; do
    [ "$root" = "$1" ] && return 0
  done
  return 1
}

retention_cutoff() {
  python3 -c 'import datetime, sys
fmt = "%Y%m%dT%H%M%SZ"
now = datetime.datetime.strptime(sys.argv[1], fmt)
print((now - datetime.timedelta(days=int(sys.argv[2]))).strftime(fmt))' "$1" "$RETENTION_KEEP_DAYS"
}

# Older syncs opened after-counts.txt before they counted, so one stopped while counting left a short file behind.
retention_counts_complete() {
  local before="$1/before-counts.txt" after="$1/after-counts.txt" row_pattern=$'^[^\t]+\t[0-9]+$'
  retention_plain_file "$before" && [ -s "$after" ] || return 1
  [ "$(tail -c 1 "$after" | od -An -tx1 | tr -d ' \n')" = 0a ] || return 1
  LC_ALL=C tr -d '\000' <"$after" | cmp -s - "$after" || return 1
  ! grep -qvE "$row_pattern" "$after" || return 1
  [ "$(cut -f1 "$before")" = "$(cut -f1 "$after")" ]
}

# A run that never reached migrate leaves nothing in the HOME; a link counts as present so it is never treated as absent.
retention_stopped_before_migrate() {
  ! retention_present "$1/migrate.log" && ! retention_present "$1/cache-aside.txt" && ! retention_present "$1/after-counts.txt"
}

# sync_move_caches moves the caches before it writes cache-aside.txt, so the HOME can show a set-aside cache of run $2 that
# the run directory does not.
retention_cache_aside_in_home() {
  retention_present "$1/.cache/apm.native-aside-$2" || retention_present "$1/Library/Caches/apm.native-aside-$2"
}

retention_log_stamps() {
  sed -n 's/^native-migrate stamp: //p' "$1"
}

# Reads only. On success sets RETENTION_STAMP, RETENTION_MANIFEST (empty when none was kept) and RETENTION_ROOTS (the
# migrated roots, space separated); otherwise sets RETENTION_REASON. $1 is the physical HOME, $2 the run directory.
retention_judge() {
  local home="$1" entry="$2" apm="$1/.apm" stamps stamp record line kind root name suffix path bak matches manifest rest
  local moved="" done_roots="" lines=0 row_pattern=$'^(moved|done|absent)\t([^\t]+)$'
  RETENTION_STAMP="" RETENTION_MANIFEST="" RETENTION_ROOTS="" RETENTION_REASON=""

  if ! retention_plain_file "$entry/after-counts.txt"; then
    if retention_present "$entry/migrate.log"; then
      RETENTION_REASON="stopped after migrate began: no after-counts.txt"
    elif retention_present "$entry/cache-aside.txt" || retention_cache_aside_in_home "$home" "${entry##*/}"; then
      RETENTION_REASON="stopped after the caches were set aside, before migrate: no after-counts.txt"
    elif retention_stopped_before_migrate "$entry"; then
      RETENTION_REASON="no sign of migrate in the run directory: no migrate.log, cache-aside.txt or after-counts.txt"
    else
      RETENTION_REASON="no after-counts.txt"
    fi
    return 1
  fi
  retention_counts_complete "$entry" || { RETENTION_REASON="after-counts.txt is incomplete"; return 1; }
  if ! retention_plain_dir "$entry/backup" || ! retention_plain_file "$entry/backup/complete"; then
    RETENTION_REASON="no backup/complete"
    return 1
  fi
  grep -qxF "home=$home" "$entry/backup/complete" || { RETENTION_REASON="backup is for another HOME"; return 1; }
  retention_plain_file "$entry/migrate.log" || { RETENTION_REASON="no migrate.log"; return 1; }

  stamps="$(retention_log_stamps "$entry/migrate.log")" || { RETENTION_REASON="cannot read migrate.log"; return 1; }
  [ -n "$stamps" ] || { RETENTION_REASON="migrate.log has no stamp line"; return 1; }
  [ "$(printf '%s\n' "$stamps" | wc -l | tr -d ' ')" = 1 ] || { RETENTION_REASON="migrate.log has several stamp lines"; return 1; }
  [[ "$stamps" =~ $RETENTION_STAMP_PATTERN ]] || { RETENTION_REASON="migrate.log stamp is malformed"; return 1; }
  stamp="$stamps"
  grep -qxF "$(migrate_completion_line "$home" "$stamp")" "$entry/migrate.log" ||
    { RETENTION_REASON="migrate.log does not show the migrate of $stamp finishing for this HOME"; return 1; }

  retention_unlinked "$apm" || { RETENTION_REASON=".apm is reached through a link"; return 1; }
  record="$apm/native-migrate-$stamp.txt"
  retention_plain_file "$record" || { RETENTION_REASON="no record native-migrate-$stamp.txt"; return 1; }
  while IFS= read -r line || [ -n "$line" ]; do
    lines=$((lines + 1))
    if [[ "$line" =~ $row_pattern ]]; then
      kind="${BASH_REMATCH[1]}" root="${BASH_REMATCH[2]}"
    else
      case "${line%%$'\t'*}" in
        restored) RETENTION_REASON="record has restored lines" ;;
        *) RETENTION_REASON="record has an unrecognized line" ;;
      esac
      return 1
    fi
    if [ "$kind" != absent ]; then
      retention_is_migrate_root "$root" || { RETENTION_REASON="record names $root, which is not a migrated root"; return 1; }
    fi
    case "$kind" in
      moved) moved+="$root"$'\n' ;;
      done) done_roots+="$root"$'\n' ;;
    esac
  done <"$record"
  [ "$lines" -gt 0 ] || { RETENTION_REASON="record is empty"; return 1; }
  moved="$(printf '%s' "$moved" | LC_ALL=C sort)"
  done_roots="$(printf '%s' "$done_roots" | LC_ALL=C sort)"
  [ -z "$(printf '%s' "$moved" | uniq -d)" ] && [ -z "$(printf '%s' "$done_roots" | uniq -d)" ] ||
    { RETENTION_REASON="record repeats a root"; return 1; }
  [ "$moved" = "$done_roots" ] || { RETENTION_REASON="record moved and done roots differ"; return 1; }

  for root in $MIGRATE_ROOTS; do
    bak="$home/$root.bak-$stamp"
    if printf '%s\n' "$done_roots" | grep -qxF "$root"; then
      retention_present "$bak" || { RETENTION_REASON="${root##*/}.bak-$stamp missing for $root"; return 1; }
      retention_plain_dir "$bak" || { RETENTION_REASON="${root##*/}.bak-$stamp is not a plain directory"; return 1; }
      retention_unlinked "$(dirname "$bak")" || { RETENTION_REASON="${root##*/}.bak-$stamp is reached through a link"; return 1; }
    else
      ! retention_present "$bak" || { RETENTION_REASON="${root##*/}.bak-$stamp exists but the record did not move $root"; return 1; }
    fi
    ! retention_present "$home/$root.native-$stamp" || { RETENTION_REASON="${root##*/}.native-$stamp exists (rolled back)"; return 1; }
  done
  ! retention_present "$apm/native-migrate-$stamp.untouched" || { RETENTION_REASON="untouched copies of $stamp remain (migrate failed)"; return 1; }
  [ ! -s "$apm/native-migrate-$stamp.lost.txt" ] || { RETENTION_REASON="lost.txt is not empty"; return 1; }

  for path in "$apm"/native-migrate-"$stamp".*; do
    retention_present "$path" || continue
    name="${path##*/}"
    suffix="${name#native-migrate-"$stamp".}"
    retention_plain_file "$path" || { RETENTION_REASON="$name is not a plain file"; return 1; }
    retention_known_suffix "$suffix" || { RETENTION_REASON="$name is not a known migrate record"; return 1; }
  done

  matches="$(grep -F 'kept the previous manifest as ' "$entry/migrate.log" || true)"
  if [ -n "$matches" ]; then
    [ "$(printf '%s\n' "$matches" | wc -l | tr -d ' ')" = 1 ] || { RETENTION_REASON="migrate.log has several previous-manifest lines"; return 1; }
    [[ "$matches" == "kept the previous manifest as $apm/apm.yml."* ]] || { RETENTION_REASON="previous manifest is not under .apm"; return 1; }
    manifest="${matches#kept the previous manifest as }"
    rest="${manifest#"$apm"/apm.yml.}"
    [[ "$rest" =~ $RETENTION_MANIFEST_PATTERN ]] || { RETENTION_REASON="previous manifest name is not an apm.yml backup"; return 1; }
    retention_plain_file "$manifest" || { RETENTION_REASON="previous manifest copy is missing"; return 1; }
    RETENTION_MANIFEST="$manifest"
  fi

  RETENTION_STAMP="$stamp"
  RETENTION_ROOTS="$(printf '%s' "$done_roots" | tr '\n' ' ')"
  RETENTION_ROOTS="${RETENTION_ROOTS% }"
}

# Reads only. The sorted migrate stamps $1 (a physical HOME) still carries: those of .apm/native-migrate-<stamp>.*, and of
# <root>.<infix>-<stamp> for each MIGRATE_ROOTS root and each infix after $1 (bak: moved aside, native: rolled back).
retention_home_stamps() {
  local home="$1" path root infix stamp
  shift
  {
    for path in "$home/.apm"/native-migrate-*; do
      retention_present "$path" || continue
      if [[ "${path##*/}" =~ ^native-migrate-([0-9]{8}T[0-9]{6}Z)\. ]]; then printf '%s\n' "${BASH_REMATCH[1]}"; fi
    done
    for root in $MIGRATE_ROOTS; do
      for infix in "$@"; do
        for path in "$home/$root.$infix"-*; do
          retention_present "$path" || continue
          stamp="${path#"$home/$root.$infix"-}"
          if [[ "$stamp" =~ $RETENTION_STAMP_PATTERN ]]; then printf '%s\n' "$stamp"; fi
        done
      done
    done
  } | LC_ALL=C sort -u
}

# Reads only. $1 HOME, $2 native-sync directory, $3 this run's directory (never pruned), $4 the current UTC stamp.
# Prints prune<TAB>run<TAB>stamp<TAB>manifest|-<TAB>roots|-, retain<TAB>run<TAB>stamp<TAB>newest|recent, unjudged<TAB>name<TAB>reason.
retention_plan() {
  local home dir="$2" current="${3##*/}" now="$4" cutoff entry name named="" gens="" unjudged="" entries=() index=0
  local stamps stamp suffix label manifest roots root path count orphan sorted
  [[ "$now" =~ $RETENTION_STAMP_PATTERN ]] || fail "the current time must be a UTC stamp such as 20261109T120000Z, got: $now"
  home="$(physical_path "$1")" || fail "cannot resolve $1"
  [ -d "$dir" ] || fail "$dir is not a directory"
  cutoff="$(retention_cutoff "$now")" || fail "cannot compute the retention cutoff"

  for entry in "$dir"/* "$dir"/.[!.]* "$dir"/..?*; do
    if retention_present "$entry"; then entries+=("$entry"); fi
  done

  for entry in ${entries[@]+"${entries[@]}"}; do
    name="${entry##*/}"
    if ! [[ "$name" =~ $RETENTION_RUN_PATTERN ]] || ! retention_plain_dir "$entry" || ! retention_plain_file "$entry/migrate.log"; then continue; fi
    while IFS= read -r stamp; do
      if [[ "$stamp" =~ $RETENTION_STAMP_PATTERN ]]; then named+="$stamp"$'\t'"$name"$'\n'; fi
    done < <(retention_log_stamps "$entry/migrate.log")
  done

  for entry in ${entries[@]+"${entries[@]}"}; do
    name="${entry##*/}"
    if ! [[ "$name" =~ $RETENTION_RUN_PATTERN ]]; then
      unjudged+="unjudged"$'\t'"$(retention_label "$name")"$'\t'"not a run directory name"$'\n'
      continue
    fi
    if ! retention_plain_dir "$entry"; then
      unjudged+="unjudged"$'\t'"$name"$'\t'"not a plain directory"$'\n'
      continue
    fi
    suffix=""
    stamps="$(printf '%s' "$named" | awk -F '\t' -v n="$name" '$2 == n { print $1 }' | tr '\n' ' ')"
    [ -z "$stamps" ] || suffix=" (migrate stamp ${stamps% })"
    if ! retention_judge "$home" "$entry"; then
      unjudged+="unjudged"$'\t'"$name"$'\t'"$(retention_label "$RETENTION_REASON$suffix")"$'\n'
      continue
    fi
    count="$(printf '%s' "$named" | awk -F '\t' -v s="$RETENTION_STAMP" '$1 == s' | wc -l | tr -d ' ')"
    if [ "$count" != 1 ]; then
      unjudged+="unjudged"$'\t'"$name"$'\t'"another run directory names the same migrate stamp$suffix"$'\n'
      continue
    fi
    manifest="${RETENTION_MANIFEST:--}" roots="${RETENTION_ROOTS:--}"
    gens+="$name"$'\t'"$RETENTION_STAMP"$'\t'"$manifest"$'\t'"$roots"$'\n'
  done

  sorted="$(printf '%s' "$gens" | LC_ALL=C sort -r)" || fail "cannot order the generations"
  while IFS=$'\t' read -r name stamp manifest roots; do
    [ -n "$name" ] || continue
    if [ "$index" -lt "$RETENTION_KEEP_GENERATIONS" ]; then
      label=newest
    elif ! [ "${name:0:16}" \< "$cutoff" ] || [ "$name" = "$current" ]; then
      label=recent
    else
      printf 'prune\t%s\t%s\t%s\t%s\n' "$name" "$stamp" "$manifest" "$roots"
      index=$((index + 1))
      continue
    fi
    printf 'retain\t%s\t%s\t%s\n' "$name" "$stamp" "$label"
    index=$((index + 1))
  done <<<"$sorted"
  printf '%s' "$unjudged"

  sorted="$(retention_home_stamps "$home" bak)" || fail "cannot order the migrate stamps"
  while IFS= read -r orphan; do
    [ -n "$orphan" ] || continue
    printf '%s' "$named" | awk -F '\t' -v s="$orphan" '$1 == s { found = 1 } END { exit !found }' ||
      printf 'unjudged\tmigrate-%s\tno run directory names this stamp\n' "$orphan"
  done <<<"$sorted"
}

# Removes one planned generation; the run directory goes last because it is what ties the rest to a finished sync.
# Sets RETENTION_PRUNED_KIB to the space it freed. $7 is this run's directory name.
retention_remove_generation() {
  local home="$1" dir="$2" name="$3" stamp="$4" manifest="$5" roots="$6" current="$7" root suffix path targets=()
  [[ "$name" =~ $RETENTION_RUN_PATTERN ]] || fail "refusing to prune $name: not a run directory name"
  [ "$name" != "$current" ] || fail "refusing to prune $name: it is this run"
  [[ "$stamp" =~ $RETENTION_STAMP_PATTERN ]] || fail "refusing to prune $name: malformed stamp $stamp"
  if [ "$roots" != - ]; then
    for root in $roots; do
      retention_is_migrate_root "$root" || fail "refusing to prune $name: $root is not a migrated root"
      targets+=("$home/$root.bak-$stamp")
    done
  fi
  for suffix in $RETENTION_RECORD_SUFFIXES; do
    path="$home/.apm/native-migrate-$stamp.$suffix"
    if retention_present "$path"; then targets+=("$path"); fi
  done
  if [ "$manifest" != - ]; then
    [[ "${manifest#"$home"/.apm/apm.yml.}" =~ $RETENTION_MANIFEST_PATTERN ]] || fail "refusing to prune $name: $manifest is not an apm.yml backup"
    targets+=("$manifest")
  fi
  targets+=("$dir/$name")
  RETENTION_PRUNED_KIB="$(du -sk "${targets[@]}" | awk '{ total += $1 } END { print total + 0 }')" || fail "cannot measure $name"
  for path in "${targets[@]}"; do
    rm -rf "$path" || fail "cannot remove $path; the generation $name is partly removed"
  done
}

# $1 HOME, $2 native-sync directory, $3 this run's directory, $4 report file, $5 the plan retention_plan printed.
retention_apply() {
  local home dir="$2" current="${3##*/}" report="$4" plan="$5" kind first second third fourth retained=0 unjudged=0 pruned=0 total=0
  home="$(physical_path "$1")" || fail "cannot resolve $1"
  [ -d "$dir" ] || fail "$dir is not a directory"
  : >"$report" || fail "cannot write $report"
  while IFS=$'\t' read -r kind first second third; do
    case "$kind" in
      retain)
        printf 'retained\t%s\t%s\t%s\n' "$first" "$second" "$third" >>"$report"
        retained=$((retained + 1))
        ;;
      unjudged)
        printf 'unjudged\t%s\t%s\n' "$first" "$second" >>"$report"
        unjudged=$((unjudged + 1))
        ;;
      prune | "") ;;
      *) fail "unknown line in the retention plan: $kind" ;;
    esac
  done <<<"$plan"
  while IFS=$'\t' read -r kind first second third fourth; do
    [ "$kind" = prune ] || continue
    retention_remove_generation "$home" "$dir" "$first" "$second" "$third" "$fourth" "$current"
    printf 'pruned\t%s\t%s\t%s\n' "$first" "$second" "$RETENTION_PRUNED_KIB" >>"$report"
    log "retention: pruned $first (migrate $second): $RETENTION_PRUNED_KIB KiB"
    pruned=$((pruned + 1))
    total=$((total + RETENTION_PRUNED_KIB))
  done <<<"$plan"
  log "retention: pruned $pruned generations ($total KiB), retained $retained, unjudged $unjudged (list: $report)"
}

# tmp/native-sync is shared by every HOME, so only the backup that names this HOME shows which HOME a run belongs to.
retention_run_is_for_home() {
  retention_plain_dir "$1/backup" && retention_plain_file "$1/backup/complete" && grep -qxF "home=$2" "$1/backup/complete"
}

# A migrate whose stamp falls from this run's time up to the next run's time inclusive (of the same HOME) may have been
# started by this run: its migrate.log can be missing when tee could not create it. $4 is retention_home_stamps' output.
retention_may_own_home_stamp() {
  local dir="$1" t="${2:0:16}" home="$3" home_stamps="$4" entry other next="" stamp
  for entry in "$dir"/*; do
    other="${entry##*/}"
    [[ "$other" =~ $RETENTION_RUN_PATTERN ]] || continue
    [ "${other:0:16}" \> "$t" ] || continue
    retention_run_is_for_home "$entry" "$home" || continue
    if [ -z "$next" ] || [ "${other:0:16}" \< "$next" ]; then next="${other:0:16}"; fi
  done
  while IFS= read -r stamp; do
    [ -n "$stamp" ] || continue
    [ "$stamp" \< "$t" ] && continue
    if [ -z "$next" ] || ! [ "$stamp" \> "$next" ]; then return 0; fi
  done <<<"$4"
  return 1
}

# Reads only. Succeeds for an old ($3 is the cutoff stamp) plain run directory of this HOME ($4) that stopped before migrate
# and left no migrate stamp ($5 is retention_home_stamps' output) or set-aside cache in the HOME.
retention_reclaimable() {
  local dir="$1" name="$2" cutoff="$3" home="$4" home_stamps="$5"
  [[ "$name" =~ $RETENTION_RUN_PATTERN ]] || return 1
  retention_plain_dir "$dir/$name" && retention_unlinked "$dir/$name" || return 1
  retention_run_is_for_home "$dir/$name" "$home" || return 1
  retention_stopped_before_migrate "$dir/$name" || return 1
  ! retention_cache_aside_in_home "$home" "$name" || return 1
  ! retention_may_own_home_stamp "$dir" "$name" "$home" "$home_stamps" || return 1
  [ "${name:0:16}" \< "$cutoff" ]
}

# Reads only. $1 native-sync directory, $2 HOME, $3 the current UTC stamp. Prints reclaim<TAB>run<TAB>KiB for each run
# directory of this HOME that stopped before migrate, left no migrate or cache trace in the HOME and is older than RETENTION_KEEP_DAYS.
retention_reclaim_plan() {
  local dir kib entry name cutoff home home_stamps now="$3"
  [[ "$now" =~ $RETENTION_STAMP_PATTERN ]] || fail "the current time must be a UTC stamp such as 20261109T120000Z, got: $now"
  [ -d "$1" ] || return 0
  dir="$(physical_path "$1")" || fail "cannot resolve $1"
  home="$(physical_path "$2")" || fail "cannot resolve $2"
  home_stamps="$(retention_home_stamps "$home" bak native)" || fail "cannot read the migrate stamps of $home"
  cutoff="$(retention_cutoff "$now")" || fail "cannot compute the retention cutoff"
  for entry in "$dir"/*; do
    name="${entry##*/}"
    retention_reclaimable "$dir" "$name" "$cutoff" "$home" "$home_stamps" || continue
    kib="$(du -sk "$entry" | awk '{ print $1 + 0 }')" || fail "cannot measure $name"
    printf 'reclaim\t%s\t%s\n' "$name" "$kib"
  done
}

# $1 native-sync directory, $2 HOME, $3 the current UTC stamp, $4 the plan retention_reclaim_plan printed.
retention_reclaim_apply() {
  local dir home home_stamps cutoff kind name kib count=0 total=0
  dir="$(physical_path "$1")" || fail "cannot resolve $1"
  home="$(physical_path "$2")" || fail "cannot resolve $2"
  home_stamps="$(retention_home_stamps "$home" bak native)" || fail "cannot read the migrate stamps of $home"
  cutoff="$(retention_cutoff "$3")" || fail "cannot compute the retention cutoff"
  while IFS=$'\t' read -r kind name kib; do
    [ -n "$kind" ] || continue
    [ "$kind" = reclaim ] || fail "unknown line in the reclaim plan: $kind"
    retention_reclaimable "$dir" "$name" "$cutoff" "$home" "$home_stamps" || fail "refusing to reclaim $name: it is not an old plain run directory of this HOME that stopped before migrate and left no trace in it"
    rm -rf "${dir:?}/$name" || fail "cannot remove $dir/$name"
    printf 'removed\t%s\t%s KiB\n' "$name" "$kib"
    count=$((count + 1))
    total=$((total + kib))
  done <<<"$4"
  printf 'removed %s run directories, %s KiB\n' "$count" "$total"
}

cmd_retention_reclaim() {
  local apply=0 args=() arg home dir="$REPO_ROOT/tmp/native-sync" now plan kind name kib count=0 total=0
  for arg in "$@"; do
    if [ "$arg" = --apply ]; then apply=1; else args+=("$arg"); fi
  done
  parse_options ${args[@]+"${args[@]}"}
  [ -n "$HOME_DIR" ] || REAL_HOME=1
  home="$(target_home retention-reclaim)"
  if ! native_lock_held "$home"; then native_lock_command "$home" retention-reclaim "$@"; return; fi
  now="$(date -u +%Y%m%dT%H%M%SZ)"
  plan="$(retention_reclaim_plan "$dir" "$home" "$now")"
  if [ "$apply" = 1 ]; then
    retention_reclaim_apply "$dir" "$home" "$now" "$plan"
    return
  fi
  while IFS=$'\t' read -r kind name kib; do
    [ -n "$kind" ] || continue
    printf 'would remove\t%s\t%s KiB\n' "$name" "$kib"
    count=$((count + 1))
    total=$((total + kib))
  done <<<"$plan"
  printf '%s run directories stopped before migrate and are older than %s days, %s KiB. Nothing was removed; add --apply to remove them.\n' "$count" "$RETENTION_KEEP_DAYS" "$total"
}
