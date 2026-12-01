#!/usr/bin/env bats

setup() {
  local root
  root="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  cp -R "$root/scripts" "$BATS_TEST_TMPDIR/scripts"
  cp "$root/apm.yml" "$BATS_TEST_TMPDIR/apm.yml"
  export PROBE_CANDIDATE=2222222222222222222222222222222222222222
  export PROBE_MANIFEST="$BATS_TEST_TMPDIR/installed.yml"
  held=1111111111111111111111111111111111111111
  bin="$BATS_TEST_TMPDIR/bin"
  mkdir "$bin"
  cat >"$bin/git" <<'EOF'
#!/bin/sh
case "$1:$2" in
  ls-remote:--tags) exit 0 ;;
  ls-remote:*) printf '%s\tHEAD\n' "$PROBE_CANDIDATE" ;;
  *) exit 1 ;;
esac
EOF
  printf '#!/bin/sh\nprintf "ahead\\n"\n' >"$bin/gh"
  printf '#!/bin/sh\ncp "$HOME/.apm/apm.yml" "$PROBE_MANIFEST"\n' >"$bin/apm"
  chmod +x "$bin/git" "$bin/gh" "$bin/apm"
}

probe_hold() {
  local repo="$1" entry="${2:-}" holds="$BATS_TEST_TMPDIR/holds.txt"
  printf '%s %s fixture\n' "$repo" "$held" >"$holds"
  PROBE_ENTRY="$entry" awk '{ print } /^  apm:$/ && ENVIRON["PROBE_ENTRY"] != "" { print ENVIRON["PROBE_ENTRY"] }' \
    "$BATS_TEST_TMPDIR/apm.yml" >"$BATS_TEST_TMPDIR/source.yml"
  mv "$BATS_TEST_TMPDIR/source.yml" "$BATS_TEST_TMPDIR/apm.yml"
  run env PATH="$bin:$PATH" APM_BIN="$bin/apm" GITHUB_OUTPUT= \
    bash "$BATS_TEST_TMPDIR/scripts/probe-dependency-install.sh" holds "$holds"
}

@test "holds probe sends the candidate SHA with the pinned subdirectory" {
  probe_hold fixture-owner/package "    - fixture-owner/package/skills/example#$held"
  [ "$status" -eq 0 ]
  grep -Fxq "    - fixture-owner/package/skills/example#$PROBE_CANDIDATE" "$PROBE_MANIFEST"
}

@test "holds probe sends the candidate SHA for a git/ref pin" {
  local url=https://github.com/fixture-owner/package.git
  probe_hold fixture-owner/package "    - git: $url"$'\n'"      ref: $held"
  [ "$status" -eq 0 ]
  grep -Fxq "    - $url#$PROBE_CANDIDATE" "$PROBE_MANIFEST"
}

@test "holds probe rejects a missing dependency before calling APM" {
  probe_hold fixture-owner/missing
  [ "$status" -eq 2 ]
  [[ "$output" == *"expected one manifest dependency for fixture-owner/missing"* ]]
  [ ! -e "$PROBE_MANIFEST" ]
}
