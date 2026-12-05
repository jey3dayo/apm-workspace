assert_default_agmsg_store() {
  # agmsg removed; no-op
  :
}

# The previous rendered manifest records whether it was rendered with --workspace-only; the previous lock lists packages
# only a full render deploys, so a change of mode would make every external package look dropped.
assert_same_render_mode() {
  local home="$1" previous
  [ -f "$home/.apm/apm.yml" ] || return 0
  previous="$(sed -n 's/^# native-render: workspace_only=\([01]\)$/\1/p' "$home/.apm/apm.yml" | head -n 1)"
  [ -z "$previous" ] || [ "$previous" = "$WORKSPACE_ONLY" ] ||
    fail "the previous manifest of $home was rendered with workspace_only=$previous, this run uses workspace_only=$WORKSPACE_ONLY; the previous lock would make every external package look dropped. Use the same mode."
}

# Every directory above a migrated root, and the root itself, as HOME-relative paths. A root can sit more
# than one level below the HOME (.gemini/config/skills), and a link in an intermediate directory
# lets a rename or copy through it write outside the HOME, so the guards check every ancestor, not only
# the tool directory and the root.
root_ancestors() {
  local root rest path
  for root in $MIGRATE_ROOTS; do
    path="" rest="$root"
    while [ -n "$rest" ]; do
      case "$rest" in
        */*)
          path="${path:+$path/}${rest%%/*}"
          rest="${rest#*/}"
          ;;
        *)
          path="${path:+$path/}$rest"
          rest=""
          ;;
      esac
      printf '%s\n' "$path"
    done
  done | LC_ALL=C sort -u
}

# The links of the migrated roots that migrate would refuse: broken, or leading outside the HOME (escaping_link_line).
root_escaping_links() {
  local home="$1" root link path
  for path in $(root_ancestors); do
    if [ -L "$home/$path" ]; then escaping_link_line "$home" "$home/$path"; fi
  done
  for root in $MIGRATE_ROOTS; do
    [ -e "$home/$root" ] || [ -L "$home/$root" ] || continue
    find "$home/$root" -type l | LC_ALL=C sort | while IFS= read -r link; do
      escaping_link_line "$home" "$link"
    done
  done
}

agmsg_state() {
  # agmsg removed; no-op
  :
}

assert_stamp() {
  [[ "$1" =~ ^[0-9]{8}T[0-9]{6}Z$ ]] || fail "--stamp must be a UTC stamp such as 20261109T120000Z"
}

migrate_record() {
  printf '%s/.apm/native-migrate-%s.txt\n' "$1" "$2"
}

# The line migrate logs once it finished; retention_judge looks for exactly this line.
migrate_completion_line() {
  printf 'migrated %s; the previous roots are kept as <root>.bak-%s (record: %s)' "$1" "$2" "$(migrate_record "$1" "$2")"
}

# Creates the record exclusively (noclobber), so only the run that owns a stamp may move roots or roll them back; a second
# run that drew the same stamp stops here, before it sets the failure trap.
claim_migrate_record() {
  local home="$1" stamp="$2" record
  record="$(migrate_record "$home" "$stamp")"
  mkdir -p "$home/.apm"
  (set -o noclobber && : >"$record") 2>/dev/null || fail "$record already exists: another migrate drew the same stamp. Nothing was changed; run again."
}

migrate_deployed_record() {
  printf '%s/.apm/native-migrate-%s.deployed.txt\n' "$1" "$2"
}

migrate_deployed_files_record() {
  printf '%s/.apm/native-migrate-%s.deployed-files.txt\n' "$1" "$2"
}

# "<root><TAB><top-level entry>" for each entry of MIGRATE_ROOTS that the previous apm.lock.yaml of this HOME lists in a
# deployed_files list (the lock a native deployment left; there is none before the first migrate).
previous_deployed_entries() {
  local lock="$1/.apm/apm.lock.yaml"
  [ -f "$lock" ] || return 0
  awk -v roots="$MIGRATE_ROOTS" '
    BEGIN { n = split(roots, root, " ") }
    /^[[:space:]]*- / {
      line = $0
      sub(/^[[:space:]]*- /, "", line)
      gsub(/["\047]/, "", line)
      for (i = 1; i <= n; i++) {
        prefix = root[i] "/"
        if (index(line, prefix) != 1) continue
        rest = substr(line, length(prefix) + 1)
        sub(/\/.*/, "", rest)
        if (rest != "") print root[i] "\t" rest
      }
    }
  ' "$lock" | LC_ALL=C sort -u
}

# Moves each of MIGRATE_ROOTS to <root>.bak-<stamp> and records what it did in <HOME>/.apm/native-migrate-<stamp>.txt
# (claimed by claim_migrate_record first)
# (a "moved" line is written before the move and a "done" line after it, so a root without "done" may not have moved;
# rollback adds "restored" per root, so it can resume).
# Nothing is deleted. A root that does not exist is recorded as absent; a backup name already taken fails before any move.
migrate_roots() {
  local home="$1" stamp="$2" root record
  record="$(migrate_record "$home" "$stamp")"
  { [ -f "$record" ] && [ ! -s "$record" ]; } || fail "$record was not claimed (claim_migrate_record). Nothing was moved."
  for root in $MIGRATE_ROOTS; do
    if [ -e "$home/$root.bak-$stamp" ] || [ -L "$home/$root.bak-$stamp" ]; then
      fail "$home/$root.bak-$stamp already exists. Nothing was moved."
    fi
  done
  mkdir -p "$home/.apm"
  previous_deployed_entries "$home" >"$(migrate_deployed_record "$home" "$stamp")"
  previous_deployed_files "$home" >"$(migrate_deployed_files_record "$home" "$stamp")"
  for root in $MIGRATE_ROOTS; do
    if [ -e "$home/$root" ] || [ -L "$home/$root" ]; then
      printf 'moved\t%s\n' "$root" >>"$record"
      mv "$home/$root" "$home/$root.bak-$stamp" || fail "cannot move $home/$root aside"
      printf 'done\t%s\n' "$root" >>"$record"
      log "moved $home/$root to $home/$root.bak-$stamp"
    else
      printf 'absent\t%s\n' "$root" >>"$record"
      log "$home/$root does not exist; nothing to move"
    fi
  done
}

# inside: the link stays a link (it points into the root); outside: its content is copied; broken: reinstate fails.
link_scope() {
  local home="$1" root="$2" bak="$3" entry="$4" target rest resolved bakp
  target="$(readlink "$entry")"
  case "$target" in
    "$home/$root")
      echo inside
      return
      ;;
    "$home/$root/"*)
      rest="${target#"$home/$root/"}"
      if [ -e "$bak/$rest" ] || [ -e "$home/$root/$rest" ]; then echo inside; else echo broken; fi
      return
      ;;
  esac
  if [ ! -e "$entry" ] || ! resolved="$(realpath "$entry" 2>/dev/null)"; then
    echo broken
    return
  fi
  bakp="$(cd "$bak" && pwd -P)"
  case "$resolved/" in
    "$bakp/"*) echo inside ;;
    *) echo outside ;;
  esac
}

# Links among the directories reinstate writes into and copies from (the roots and every directory above
# them, their .bak-<stamp>, and .apm, where the reports go) that leave the HOME or are broken: a copy
# through one would write outside it.
reinstate_escaping_links() {
  local home="$1" stamp="$2" root path
  for path in .apm $(root_ancestors); do
    if [ -L "$home/$path" ]; then escaping_link_line "$home" "$home/$path"; fi
  done
  for root in $MIGRATE_ROOTS; do
    if [ -L "$home/$root.bak-$stamp" ]; then escaping_link_line "$home" "$home/$root.bak-$stamp"; fi
  done
}

# True when the old entry differs in more than runtime state: the synced-skill cache that a running Claude Code recreates during migrate.
reinstate_differs() {
  case "$3" in
    .claude/skills/synced) return 1 ;;
    *) ! diff -rq -x .apm-pin "$1" "$2" >/dev/null 2>&1 ;;
  esac
}

# The interpreter apm runs on already has PyYAML, so the lock is read with it instead of adding a dependency: the python in
# the shebang of APM_BIN (or of the apm on PATH, or behind a mise shim), then python3. The first that imports yaml wins.
lock_python() {
  local candidate bin line
  for bin in "$APM_BIN" apm; do
    case "$bin" in */*) ;; *) bin="$(command -v "$bin" 2>/dev/null || true)" ;; esac
    case "$bin" in
      */shims/*) if command -v mise >/dev/null 2>&1; then bin="$(mise which apm 2>/dev/null || true)"; fi ;;
    esac
    [ -f "$bin" ] || continue
    line="$(head -n 1 "$bin" 2>/dev/null | LC_ALL=C tr -d '\000' || true)"
    case "$line" in '#!'*python*) candidate="${line#'#!'}" ;; *) continue ;; esac
    candidate="${candidate%% *}"
    if [ -x "$candidate" ] && env -i "$candidate" -I -c 'import yaml' >/dev/null 2>&1; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  if command -v python3 >/dev/null 2>&1 && env -i "$(command -v python3)" -I -c 'import yaml' >/dev/null 2>&1; then
    command -v python3
    return 0
  fi
  return 1
}

# Reads the lock $1 once into PREVIOUS_LOCK_HASHES ("<sha256>  <path>" lines, scripts/lock-hashes.py) and sets
# PREVIOUS_LOCK_READ=1. A lock that is missing is no news; one that cannot be read leaves PREVIOUS_LOCK_READ=0 with a
# warning.
load_previous_lock_hashes() {
  local lock="$1" python
  PREVIOUS_LOCK_HASHES="" PREVIOUS_LOCK_READ=0
  [ -f "$lock" ] && [ ! -L "$lock" ] || return 0
  if ! python="$(lock_python)"; then
    log "warning: no python with PyYAML was found (APM_BIN's interpreter, apm on PATH, python3), so the previous apm.lock.yaml cannot be read and no skipped entry is auto-approved; every one needs --allow-skip"
    return 0
  fi
  if ! PREVIOUS_LOCK_HASHES="$(env -i "$python" -I "$SCRIPT_DIR/lock-hashes.py" "$lock")"; then
    PREVIOUS_LOCK_HASHES=""
    log "warning: the previous apm.lock.yaml could not be read as expected (see lock-hashes above), so no skipped entry is auto-approved; every one needs --allow-skip"
    return 0
  fi
  PREVIOUS_LOCK_READ=1
}

# The HOME-relative files the previous apm.lock.yaml of HOME $1 records in deployed_file_hashes, one per line; nothing
# when it cannot be read strictly. A subshell, so the globals of load_previous_lock_hashes do not leak.
previous_deployed_files() (
  load_previous_lock_hashes "$1/.apm/apm.lock.yaml"
  [ "$PREVIOUS_LOCK_READ" = 1 ] || exit 0
  printf '%s\n' "$PREVIOUS_LOCK_HASHES" | awk 'length($0) > 66 { print substr($0, 67) }'
)

assert_design_rule() (
  local home="$1" sha="$2" previous=""
  load_previous_lock_hashes "$home/.apm/apm.lock.yaml"
  if [ "$PREVIOUS_LOCK_READ" = 1 ]; then
    previous="$(printf '%s\n' "$PREVIOUS_LOCK_HASHES" | awk 'substr($0, 67) == ".claude/rules/claude-md-design.md" { print substr($0, 1, 64) }')"
  fi
  python3 "$SCRIPT_DIR/native-home.py" check-design-rule "$home" "$REPO_ROOT" "$sha" "$previous"
)

# The first link on the way to a root of MIGRATE_ROOTS, below $1.
root_path_link() {
  local home="$1" root path component
  local -a parts
  for root in $MIGRATE_ROOTS; do
    path="$home"
    IFS=/ read -ra parts <<<"$root"
    for component in "${parts[@]}"; do
      path="$path/$component"
      if [ -L "$path" ]; then
        printf '%s\n' "$path"
        return 0
      fi
    done
  done
  return 1
}

# "<root>/<entry><TAB><digest of the lock's records for it>" for each top-level entry of the roots of HOME $1 that apm
# itself deployed and nobody touched: only regular files and directories, and the files and their sha256 are exactly the
# deployed_file_hashes of the lock $1/.apm/apm.lock.yaml for it. Replacing such an entry loses nothing but the old
# deployment, which stays in <root>.bak-<stamp>. This is computed in the real HOME before anything moves, never from the
# rehearsal's clone or the moved-aside roots, where links are already resolved or broken. Nothing is listed when a root or
# a directory above it is a link, or the lock cannot be read.
pristine_entries() {
  local home="$1" link python lock="$1/.apm/apm.lock.yaml"
  local -a roots
  if link="$(root_path_link "$home")"; then
    log "warning: $link is a link, so no skipped entry is auto-approved; every one needs --allow-skip"
    return 0
  fi
  [ -f "$lock" ] && [ ! -L "$lock" ] || return 0
  if ! python="$(lock_python)"; then
    log "warning: no python with PyYAML was found (APM_BIN's interpreter, apm on PATH, python3), so the previous apm.lock.yaml cannot be read and no skipped entry is auto-approved; every one needs --allow-skip"
    return 0
  fi
  read -ra roots <<<"$MIGRATE_ROOTS"
  env -i "$python" -I "$SCRIPT_DIR/lock-hashes.py" pristine "$lock" "$home" "${roots[@]}" ||
    log "warning: the previous apm.lock.yaml could not be read as expected (see lock-hashes above), so no skipped entry is auto-approved; every one needs --allow-skip"
}

pristine_has() {
  [ -n "$1" ] && [ -f "$1" ] && ENTRY="$2" awk -F '\t' '$1 "" == ENVIRON["ENTRY"] "" { found = 1 } END { exit !found }' "$1"
}

# Puts back the top-level entries of each <root>.bak-<stamp> that the root lacks now (apm did not deploy them), except
# the entries the previous native lock listed as deployed (native-migrate-<stamp>.deployed.txt): those were not deployed this
# time. An entry that exists is left alone; one whose content differs from the old entry is listed in <report>skipped.txt, or in <report>auto-approved-skips.txt when the optional pristine list $4 (pristine_entries) has it. A link that leaves its root is
# copied, so nothing in the HOME depends on the place it pointed at; a broken link fails the whole step before anything
# is copied. The app's ego-browser link (ego_link_at, ego_link_target) is put back as the same link (app-link), even
# when the previous lock listed it. <report>reinstated.txt lists what was put back.
reinstate_entries() {
  local home="$1" stamp="$2" report="${3:-}" pristine="${4:-}" root bak entry name scope found=0 broken="" plan="" escaping deployed skipped="" approved="" target
  deployed="$(migrate_deployed_record "$home" "$stamp")"
  escaping="$(reinstate_escaping_links "$home" "$stamp")"
  [ -z "$escaping" ] || fail "these links of $home lead outside it or are broken, so copying into the roots would write outside the HOME; nothing was copied:
$escaping"
  for root in $MIGRATE_ROOTS; do
    bak="$home/$root.bak-$stamp"
    if [ ! -e "$bak" ] && [ ! -L "$bak" ]; then continue; fi
    found=1
    while IFS= read -r -d '' entry; do
      name="${entry##*/}"
      if [ -e "$home/$root/$name" ] || [ -L "$home/$root/$name" ]; then
        if reinstate_differs "$entry" "$home/$root/$name" "$root/$name"; then
          if pristine_has "$pristine" "$root/$name"; then
            approved="$approved$root/$name"$'\n'
          else
            skipped="$skipped$root/$name"$'\n'
          fi
        fi
        continue
      fi
      if ego_link_at "$home" "$home/$root/$name" && ego_link_target "$home" "$entry"; then
        plan="$plan$root"$'\t'"$name"$'\t'app-link$'\n'
        continue
      fi
      if [ -f "$deployed" ] && grep -qxF "$root"$'\t'"$name" "$deployed"; then continue; fi
      scope=plain
      if [ -L "$entry" ]; then scope="$(link_scope "$home" "$root" "$bak" "$entry")"; fi
      if [ "$scope" = broken ]; then
        broken="$broken  $entry -> $(readlink "$entry")"$'\n'
      else
        plan="$plan$root"$'\t'"$name"$'\t'"$scope"$'\n'
      fi
    done < <(find -H "$bak" -mindepth 1 -maxdepth 1 -print0)
  done
  [ "$found" = 1 ] || fail "no <root>.bak-$stamp of $MIGRATE_ROOTS exists in $home"
  [ -z "$broken" ] || fail "these entries are broken links, so they cannot be put back; nothing was copied:
$broken"
  if [ -n "$report" ]; then
    mkdir -p "$(dirname "${report}x")" || fail "cannot create the directory of ${report}"
    printf '%s' "$skipped" >"${report}skipped.txt"
    printf '%s' "$approved" >"${report}auto-approved-skips.txt"
    : >"${report}reinstated.txt"
    [ -z "$skipped" ] || log "warning: the entries of the old roots listed in ${report}skipped.txt share a name with what apm deployed, so they were not put back although their content differs from the old entry; if one is a private override of a catalog skill, put it back by hand"
  fi
  while IFS=$'\t' read -r root name scope; do
    [ -n "$root" ] || continue
    mkdir -p "$home/$root" || fail "cannot create $home/$root"
    bak="$home/$root.bak-$stamp"
    if [ "$scope" = outside ]; then
      cp -cpRL "$bak/$name" "$home/$root/$name" 2>/dev/null || {
        rm -rf "${home:?}/$root/$name"
        cp -pRL "$bak/$name" "$home/$root/$name" || fail "cannot copy $bak/$name"
      }
    elif [ "$scope" = app-link ]; then
      # The app may re-create the link at any moment; cp would follow it and write into the app's directory.
      target="$(readlink "$bak/$name")"
      if [ ! -e "$home/$root/$name" ] && [ ! -L "$home/$root/$name" ]; then
        ln -sn "$target" "$home/$root/$name" 2>/dev/null || true
      fi
      [ "$(readlink "$home/$root/$name" 2>/dev/null)" = "$target" ] ||
        fail "cannot put the link $home/$root/$name back; what is there now was left as it is"
    else
      clone_copy "$bak/$name" "$home/$root/$name" || fail "cannot copy $bak/$name"
    fi
    log "reinstated $root/$name ($scope)"
    if [ -n "$report" ]; then printf '%s/%s\t%s\n' "$root" "$name" "$scope" >>"${report}reinstated.txt"; fi
  done <<<"$plan"
}

record_has() {
  grep -qxF "$1"$'\t'"$2" "$3"
}

# The state a rollback leaves when it stops between moving the backup back and writing "restored": the backup is gone, the
# root exists, and the root native wrote is kept beside it. A backup deleted by hand leaves no <root>.native-<stamp>.
restored_but_unrecorded() {
  { [ -e "$1" ] || [ -L "$1" ]; } && { [ -e "$1.native-$2" ] || [ -L "$1.native-$2" ]; }
}

# Moves the current roots to <root>.native-<stamp> and each <root>.bak-<stamp> back, and records "restored" per root, so a
# run that stopped part way is finished by running it again. Nothing is deleted, and a name already taken fails before any
# move. A root whose move never finished (no "done", no backup) is left as it is; a backup that is gone after "done"
# (deleted by hand) fails before any move.
rollback_roots() {
  local home="$1" stamp="$2" record kind root current lines
  record="$(migrate_record "$home" "$stamp")"
  [ -f "$record" ] || fail "$record does not exist; nothing to roll back"
  lines="$(cat "$record")"
  while IFS=$'\t' read -r kind root; do
    [ -n "$kind" ] || continue
    current="$home/$root"
    case "$kind" in
      moved)
        record_has restored "$root" "$record" && continue
        if [ ! -e "$current.bak-$stamp" ] && [ ! -L "$current.bak-$stamp" ] && record_has "done" "$root" "$record"; then
          restored_but_unrecorded "$current" "$stamp" && continue
          fail "$current.bak-$stamp is missing. Nothing was changed."
        fi
        ;;
      absent) record_has restored "$root" "$record" && continue ;;
      done | restored) continue ;;
      *) fail "$record holds an unknown line: $kind $root" ;;
    esac
    if { [ -e "$current" ] || [ -L "$current" ]; } && { [ -e "$current.native-$stamp" ] || [ -L "$current.native-$stamp" ]; }; then
      fail "$current.native-$stamp already exists. Nothing was changed."
    fi
  done <<<"$lines"
  while IFS=$'\t' read -r kind root; do
    case "$kind" in moved | absent) ;; *) continue ;; esac
    current="$home/$root"
    record_has restored "$root" "$record" && continue
    if [ "$kind" = moved ] && [ ! -e "$current.bak-$stamp" ] && [ ! -L "$current.bak-$stamp" ] && record_has "done" "$root" "$record" && restored_but_unrecorded "$current" "$stamp"; then
      log "$current is already back in place (a rollback stopped before it wrote the line); recording it"
      printf 'restored\t%s\n' "$root" >>"$record"
      continue
    fi
    if [ "$kind" = moved ] && [ ! -e "$current.bak-$stamp" ] && [ ! -L "$current.bak-$stamp" ]; then
      log "$current was never moved aside (the migrate stopped first); left as it is"
      continue
    fi
    if [ -e "$current" ] || [ -L "$current" ]; then
      mv "$current" "$current.native-$stamp" || fail "cannot move $current aside"
      log "moved $current to $current.native-$stamp"
    fi
    if [ "$kind" = moved ]; then
      mv "$current.bak-$stamp" "$current" || fail "cannot move $current.bak-$stamp back"
      log "moved $current.bak-$stamp back to $current"
    fi
    printf 'restored\t%s\n' "$root" >>"$record"
  done <<<"$lines"
}

restore_agmsg_links() {
  # agmsg removed; no-op
  :
}

# APM 0.38+ retires deployment receipts whose recorded project root is gone during install
# (retire_receipts_of_missing_projects in apm_cli/core/deployment_ledger.py). Receipts whose
# recorded root is absolute, no longer exists, and whose parent still does (an unmounted
# volume must not look deleted) are removed from the rehearsal clone before the snapshot.
retire_orphaned_receipts() {
  local dir="$1/.apm/deployment-receipts"
  : >"$2"
  [ -d "$dir" ] && [ ! -L "$dir" ] || return 0
  python3 - "$dir" "$2" <<'PYEOF' || fail "could not sweep orphaned deployment receipts in $dir"
import json, os, sys
directory, record = sys.argv[1], sys.argv[2]
removed = []
for name in sorted(os.listdir(directory)):
    path = os.path.join(directory, name)
    if not name.endswith(".json") or os.path.islink(path) or not os.path.isfile(path):
        continue
    try:
        with open(path, encoding="utf-8") as fh:
            root = json.load(fh)["root"]
        if not isinstance(root, str):
            continue
    except Exception:
        continue
    if os.path.isabs(root) and not os.path.lexists(root) and os.path.isdir(os.path.dirname(root)):
        os.unlink(path)
        mcp = os.path.join(directory, "mcp", name)
        if os.path.isfile(mcp) and not os.path.islink(mcp):
            os.unlink(mcp)
        removed.append(name + "\t" + root)
with open(record, "w", encoding="utf-8") as fh:
    for line in removed:
        fh.write(line + "\n")
PYEOF
}

# True when the lock $1 (a plain file) lists the entry $2 or a path below it in a dependency whose executables apm did not
# withhold: a file of a withheld package may be parked rather than removed upstream. A loose read; it only narrows a rule.
lock_deploys_entry() {
  [ -f "$1" ] && [ ! -L "$1" ] && ENTRY="$2" awk '
    function end_dependency() {
      if (listed && !withheld) found = 1
      listed = 0
      withheld = 0
    }
    function read_key(key, value) {
      if (key !~ /^exec_status:/) return
      value = key
      sub(/^exec_status:/, "", value)
      gsub(/["\047[:space:]]/, "", value)
      if (value == "gated_pending_approval" || value == "denied") withheld = 1
    }
    BEGIN { entry = ENVIRON["ENTRY"] }
    /^[^[:space:]#-]/ { end_dependency(); in_dependencies = ($0 ~ /^dependencies:[[:space:]]*$/); next }
    !in_dependencies { next }
    /^- / { end_dependency(); read_key(substr($0, 3)); next }
    /^  [^[:space:]-]/ { read_key(substr($0, 3)); next }
    /^[[:space:]]+- / {
      line = $0
      sub(/^[[:space:]]+- /, "", line)
      gsub(/["\047]/, "", line)
      if (line == entry || index(line, entry "/") == 1) listed = 1
    }
    END { end_dependency(); exit !found }
  ' "$1"
}

# True when the files record $1 (migrate_deployed_files_record) holds the path $2 and $3, that path in the moved-aside
# root, is still a regular file, or holds a path below $2 and $3 is a directory: what replaced either is in no lock.
deployed_file_recorded() {
  [ -f "$1" ] && [ ! -L "$3" ] || return 1
  if [ -f "$3" ]; then
    grep -qxF -- "$2" "$1"
    return
  fi
  [ -d "$3" ] && RECORDED="$2/" awk 'index($0, ENVIRON["RECORDED"]) == 1 { found = 1; exit } END { exit !found }' "$1"
}

# The reason a lost path (relative to HOME) is no loss, or nothing. Every entry is a full path under one of MIGRATE_ROOTS,
# except the .apm-pin basename rule, the entries dropped from the catalog and the files the previous native lock recorded
# that upstream removed from an entry still deployed; docs/native-distribution.md lists them.
# Anything else counts as lost. $2 is the HOME the roots are read in, $3 the deployed record of migrate_roots.
allowed_lost_reason() {
  local path="$1" home="$2" deployed="$3" root rest name stamp
  stamp="${deployed##*/native-migrate-}"
  stamp="${stamp%.deployed.txt}"
  for root in $MIGRATE_ROOTS; do
    case "$path" in
      "$root/"*)
        rest="${path#"$root/"}"
        name="${rest%%/*}"
        if [ -f "$deployed" ] && [ ! -e "$home/$root/$name" ] && [ ! -L "$home/$root/$name" ] &&
          grep -qxF "$root"$'\t'"$name" "$deployed"; then
          echo "deployed by the previous native lock and not deployed this time"
          return
        fi
        if [ "$rest" != "$name" ] && [ -d "$home/$root/$name" ] && [ ! -L "$home/$root/$name" ] &&
          lock_deploys_entry "$home/.apm/apm.lock.yaml" "$root/$name" &&
          deployed_file_recorded "${deployed%.deployed.txt}.deployed-files.txt" "$path" "$home/$root.bak-$stamp/$rest"; then
          echo "recorded by the previous native lock inside an entry that is deployed this time without it"
          return
        fi
        ;;
    esac
  done
  case "$path" in
    .claude/skills/synced | .claude/skills/synced/*)
      echo "Claude Code's synced-skill cache; the running session recreates it"
      return
      ;;
  esac
  case "$path" in
    */__pycache__ | */__pycache__/* | *.pyc)
      echo "Python bytecode cache; regenerable"
      return
      ;;
  esac
  if [ "$(basename "$path")" = .apm-pin ]; then
    for root in $MIGRATE_ROOTS; do
      case "$path" in
        "$root/"*)
          echo "pin marker inside a root that migrate moved aside"
          return
          ;;
      esac
    done
  fi
  case "$path" in
    .agents/skills/*/.codex-plugin | .agents/skills/*/.codex-plugin/* | .claude/skills/*/.codex-plugin | .claude/skills/*/.codex-plugin/*)
      echo "Codex plugin marker; structured-dep install no longer deploys it"
      return
      ;;
  esac
}

# Tab-separated <path> <reason> for each lost path that is no loss. $2 and $3 are the arguments of allowed_lost_reason.
allowed_lost_paths() {
  local path reason
  while IFS= read -r path; do
    reason="$(allowed_lost_reason "$path" "$2" "$3")"
    if [ -n "$reason" ]; then printf '%s\t%s\n' "$path" "$reason"; fi
  done <"$1"
}
