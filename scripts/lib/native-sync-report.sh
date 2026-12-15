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
