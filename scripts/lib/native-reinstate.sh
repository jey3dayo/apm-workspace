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
