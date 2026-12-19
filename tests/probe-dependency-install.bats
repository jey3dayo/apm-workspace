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
  : >"$BATS_TEST_TMPDIR/tags"
  cat >"$bin/git" <<'EOF'
#!/bin/sh
case "$1:$2" in
  ls-remote:--tags) cat "$BATS_TEST_TMPDIR/tags" ;;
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
  grep -Fxq "    - git: $url" "$PROBE_MANIFEST"
  grep -Fxq "      ref: \"$PROBE_CANDIDATE\"" "$PROBE_MANIFEST"
  ! grep -Fq "      ref: $held" "$PROBE_MANIFEST"
}

@test "holds probe preserves structured path metadata while updating only its ref" {
  local url=https://github.com/fixture-owner/package.git
  local entry
  entry="    - git: $url
      path: skills/second
      ref: $held # pinned release
      alias: second-skill
      skills:
        - second
      targets:
        - codex"
  probe_hold fixture-owner/package "$entry"
  [ "$status" -eq 0 ]
  grep -Fxq "    - git: $url" "$PROBE_MANIFEST"
  grep -Fxq "      path: skills/second" "$PROBE_MANIFEST"
  grep -Fxq "      ref: \"$PROBE_CANDIDATE\" # pinned release" "$PROBE_MANIFEST"
  grep -Fxq "      alias: second-skill" "$PROBE_MANIFEST"
  grep -Fxq "        - second" "$PROBE_MANIFEST"
  grep -Fxq "        - codex" "$PROBE_MANIFEST"
}

@test "holds probe sends the candidate SHA for a path-first structured dependency" {
  local url=https://github.com/fixture-owner/package.git
  local entry
  entry="    - path: skills/path#$held
      git: $url
      ref: $held"
  probe_hold fixture-owner/package "$entry"
  [ "$status" -eq 0 ]
  grep -Fxq "    - path: skills/path#$held" "$PROBE_MANIFEST"
  grep -Fxq "      ref: \"$PROBE_CANDIDATE\"" "$PROBE_MANIFEST"
}

@test "holds probe selects path-first and short dependencies from the same repo" {
  local url=https://github.com/fixture-owner/package.git
  local entry
  entry="    - path: skills/path#$held
      ref: $held
      git: $url
    - fixture-owner/package/skills/short#$held"
  probe_hold fixture-owner/package "$entry"
  [ "$status" -eq 0 ]
  grep -Fxq "      ref: \"$PROBE_CANDIDATE\"" "$PROBE_MANIFEST"
  grep -Fxq "    - fixture-owner/package/skills/short#$PROBE_CANDIDATE" "$PROBE_MANIFEST"
}

@test "holds probe sends every matching package and excludes unrelated packages" {
  local url=https://github.com/fixture-owner/package.git
  local entry
  entry="    - fixture-owner/package/skills/first#$held
    - fixture-owner/package/skills/second#$held
    - 'fixture-owner/package/skills/third#$held'
    - git: $url
      path: skills/fourth
      ref: \"$held\"
    - fixture-owner/unrelated#$held"
  probe_hold fixture-owner/package "$entry"
  [ "$status" -eq 0 ]
  grep -Fxq "    - fixture-owner/package/skills/first#$PROBE_CANDIDATE" "$PROBE_MANIFEST"
  grep -Fxq "    - fixture-owner/package/skills/second#$PROBE_CANDIDATE" "$PROBE_MANIFEST"
  grep -Fxq "    - 'fixture-owner/package/skills/third#$PROBE_CANDIDATE'" "$PROBE_MANIFEST"
  grep -Fxq "      path: skills/fourth" "$PROBE_MANIFEST"
  grep -Fxq "      ref: \"$PROBE_CANDIDATE\"" "$PROBE_MANIFEST"
  ! grep -Fq "fixture-owner/unrelated" "$PROBE_MANIFEST"
}

@test "holds probe rejects a missing dependency before calling APM" {
  probe_hold fixture-owner/missing
  [ "$status" -eq 2 ]
  [[ "$output" == *"no SHA-pinned manifest dependency found for fixture-owner/missing"* ]]
  [ ! -e "$PROBE_MANIFEST" ]
}

probe_failed_install() {
  cat >"$bin/apm" <<'EOF'
#!/bin/sh
touch "$PROBE_MANIFEST"
printf '%s\n' "$DIAGNOSTIC" >&2
exit 1
EOF
  run env APM_BIN="$bin/apm" DIAGNOSTIC="$1" \
    bash "$BATS_TEST_TMPDIR/scripts/probe-dependency-install.sh" manifest "$BATS_TEST_TMPDIR/apm.yml"
  [ -f "$PROBE_MANIFEST" ]
}

@test "manifest probe reports a security block as exit 1" {
  probe_failed_install '1 critical security finding(s)'
  [ "$status" -eq 1 ]
}

@test "manifest probe reports an ordinary install failure as inconclusive" {
  probe_failed_install 'connection timed out'
  [ "$status" -eq 2 ]
}

@test "holds probe prefers the newest stable tag's commit over a newer prerelease and HEAD" {
  export HOME="$BATS_TEST_TMPDIR"
  local remote="$HOME/remote" release
  git init -q "$remote"
  git -C "$remote" config user.name fixture
  git -C "$remote" config user.email fixture@example.invalid
  git -C "$remote" commit -qm held --allow-empty
  held="$(git -C "$remote" rev-parse HEAD)"
  git -C "$remote" commit -qm older --allow-empty
  git -C "$remote" tag v1.9.0
  git -C "$remote" commit -qm release --allow-empty
  release="$(git -C "$remote" rev-parse HEAD)"
  git -C "$remote" tag -a 1.10.0 -m release
  git -C "$remote" commit -qm preview --allow-empty
  git -C "$remote" tag v2.0.0-rc.1
  git -C "$remote" commit -qm tip --allow-empty
  git ls-remote --tags "$remote" >"$HOME/tags"
  export PROBE_CANDIDATE
  PROBE_CANDIDATE="$(git -C "$remote" rev-parse HEAD)"
  cat >"$bin/gh" <<'EOF'
#!/bin/sh
case "$2" in
  */compare/"$BASE_SHA"..."$RELEASE_SHA") echo ahead ;;
  *) exit 1 ;;
esac
EOF
  export BASE_SHA="$held" RELEASE_SHA="$release"

  probe_hold fixture-owner/package "    - fixture-owner/package#$held"
  [ "$status" -eq 0 ]
  [[ "$output" == *"$release"* ]]
}

assert_head_skipped() {
  printf '#!/bin/sh\necho %s\n' "$1" >"$bin/gh"
  probe_hold fixture-owner/package "    - fixture-owner/package#$held"
  [ "$status" -eq 0 ]
  [ ! -e "$PROBE_MANIFEST" ]
}

@test "holds probe skips installation when HEAD is behind" {
  assert_head_skipped behind
}

@test "holds probe skips installation when HEAD has diverged" {
  assert_head_skipped diverged
}

@test "holds probe skips installation when HEAD is the held commit" {
  export PROBE_CANDIDATE="$held"
  assert_head_skipped ahead
}
