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
  printf 'unix cache\n' >"$FX/home/.cache/apm/sentinel"
  printf 'mac cache\n' >"$FX/home/Library/Caches/apm/sentinel"
  mkdir -p "$FX/home/.agents/skills/existing"
  printf 'existing skill\n' >"$FX/home/.agents/skills/existing/SKILL.md"
  env GIT_CONFIG_GLOBAL="$FX/gitconfig" GIT_CONFIG_NOSYSTEM=1 GIT_TEMPLATE_DIR="$FX/template" git init -q -b main "$FX/repo"
  git -C "$FX/repo" add scripts/native.sh scripts/native-sync.sh scripts/native-home.py scripts/lock-hashes.py scripts/lib .gitignore
  git -C "$FX/repo" -c user.name=fixture -c user.email=fixture@example.invalid commit -q -m fixture
  env GIT_CONFIG_GLOBAL="$FX/gitconfig" GIT_CONFIG_NOSYSTEM=1 GIT_TEMPLATE_DIR="$FX/template" git init --bare -q "$FX/remote.git"
  git -C "$FX/repo" push -q "$FX/remote.git" HEAD:refs/heads/main
}

teardown() {
  chmod -R u+w "$FX/home/.cache" 2>/dev/null || true
}

sync_fixture() {
  env -i PATH="$PATH" HOME="$FX/home" TMPDIR="$FX/tmp" GIT_CONFIG_GLOBAL="$FX/gitconfig" GIT_CONFIG_NOSYSTEM=1 \
    APM_NATIVE_SOURCE_URL="$FX/remote.git" APM_NATIVE_ACCOUNT_HOME="$FX/home" \
    "${@}"
}

@test "sync connects the real backup rehearsal migrate and verification commands in an isolated HOME" {
  local root
  root="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  cp "$root/apm.yml" "$FX/repo/apm.yml"
  cat >"$FX/apm-stub" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >>"$HOME/.sync-events"
if [ "$1" = install ]; then
  mkdir -p "$HOME/.apm"
  printf 'lockfile_version: 1\n' >"$HOME/.apm/apm.lock.yaml"
fi
EOF
  cat >"$FX/repo/scripts/apm-workspace.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$1" >>"$HOME/.sync-events"
case "$1" in
  sync:opencode)
    mkdir -p "$HOME/.config/opencode"
    printf 'fixture guide\n' >"$HOME/.config/opencode/AGENTS.md"
    ;;
  doctor)
    test -f "$HOME/.config/opencode/AGENTS.md"
    test -f "$HOME/.agents/skills/existing/SKILL.md"
    ;;
esac
EOF
  chmod +x "$FX/apm-stub"
  git -C "$FX/repo" add apm.yml scripts/apm-workspace.sh
  git -C "$FX/repo" -c user.name=fixture -c user.email=fixture@example.invalid commit -q -m integration
  git -C "$FX/repo" push -q "$FX/remote.git" HEAD:refs/heads/main
  run sync_fixture APM_BIN="$FX/apm-stub" bash "$FX/repo/scripts/native.sh" sync
  [ "$status" -eq 0 ]
  [[ "$output" == *".agents/skills: 1 -> 1 (+0)"* ]]
  [[ "$output" == *"Rollback of the migrated roots:"* ]]
  [ -f "$FX/home/.agents/skills/existing/SKILL.md" ]
  [ "$(find "$FX/home/.agents" -path '*.bak-*/existing/SKILL.md' | wc -l | tr -d ' ')" -eq 1 ]
  local run_dir report
  run_dir="$(find "$FX/repo/tmp/native-sync" -mindepth 1 -maxdepth 1 -type d)"
  [ "$(printf '%s\n' "$run_dir" | wc -l | tr -d ' ')" -eq 1 ]
  report="$run_dir/retention-report.txt"
  [ -f "$report" ]
  grep -q "^retained"$'\t'"${run_dir##*/}"$'\t' "$report"
}

@test "sync keeps entries APM does not deploy under the Antigravity skills root and backs them up" {
  local root
  root="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  cp "$root/apm.yml" "$FX/repo/apm.yml"
  mkdir -p "$FX/home/.gemini/config/skills/external"
  printf 'external skill\n' >"$FX/home/.gemini/config/skills/external/SKILL.md"
  cat >"$FX/apm-stub" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [ "$1" = install ]; then
  mkdir -p "$HOME/.apm" "$HOME/.gemini/config/skills/deployed"
  printf 'lockfile_version: 1\n' >"$HOME/.apm/apm.lock.yaml"
  printf 'deployed skill\n' >"$HOME/.gemini/config/skills/deployed/SKILL.md"
fi
EOF
  cat >"$FX/repo/scripts/apm-workspace.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
case "$1" in
  sync:opencode)
    mkdir -p "$HOME/.config/opencode"
    printf 'fixture guide\n' >"$HOME/.config/opencode/AGENTS.md"
    ;;
esac
EOF
  chmod +x "$FX/apm-stub"
  git -C "$FX/repo" add apm.yml scripts/apm-workspace.sh
  git -C "$FX/repo" -c user.name=fixture -c user.email=fixture@example.invalid commit -q -m antigravity
  git -C "$FX/repo" push -q "$FX/remote.git" HEAD:refs/heads/main
  run sync_fixture APM_BIN="$FX/apm-stub" bash "$FX/repo/scripts/native.sh" sync
  [ "$status" -eq 0 ]
  [[ "$output" == *".gemini/config/skills: 1 -> 2 (+1)"* ]]
  [ "$(cat "$FX/home/.gemini/config/skills/external/SKILL.md")" = "external skill" ]
  [ -f "$FX/home/.gemini/config/skills/deployed/SKILL.md" ]
  [ "$(find "$FX/home/.gemini/config" -path '*skills.bak-*/external/SKILL.md' | wc -l | tr -d ' ')" -eq 1 ]
  [ "$(find "$FX/repo/tmp/native-sync" -path '*/backup/home/.gemini/config/skills/external/SKILL.md' | wc -l | tr -d ' ')" -eq 1 ]
}

run_mcp_distribution_fixture() {
  printf '#!/usr/bin/env bash\nexit 0\n' >"$FX/apm-stub"
  chmod +x "$FX/apm-stub"
  run env APM_BIN="$FX/apm-stub" bash -c '
    . "$1/scripts/lib/shell-common.sh"
    . "$1/scripts/lib/native-core.sh"
    run_apm_mcp_distribution "$2"
  ' _ "$FX/repo" "$FX/home"
}

@test "the MCP stage backs up an existing Antigravity mcp_config.json before apm writes it" {
  mkdir -p "$FX/home/.gemini/config"
  printf '{"mcpServers":{"existing":{}}}\n' >"$FX/home/.gemini/config/mcp_config.json"
  chmod 644 "$FX/home/.gemini/config/mcp_config.json"
  run_mcp_distribution_fixture
  [ "$status" -eq 0 ]
  local backups=("$FX"/home/.gemini/config/mcp_config.json.pre-apm-mcp-*)
  [ "${#backups[@]}" -eq 1 ]
  [ -f "${backups[0]}" ]
  cmp "$FX/home/.gemini/config/mcp_config.json" "${backups[0]}"
  [ "$(stat -c "%a" "${backups[0]}" 2>/dev/null || stat -f "%Lp" "${backups[0]}")" = "600" ]
}

@test "the MCP stage succeeds when no Antigravity mcp_config.json exists" {
  run_mcp_distribution_fixture
  [ "$status" -eq 0 ]
  [ -z "$(find "$FX/home/.gemini" -name 'mcp_config.json*' 2>/dev/null)" ]
}

failing_ssh_fixture() {
  local root
  root="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  cp "$root/apm.yml" "$FX/repo/apm.yml"
  cat >"$FX/apm-stub" <<'EOF'
#!/usr/bin/env bash
if [ "$1" = install ]; then
  printf 'ssh: connect to host github.com port 22: Connection refused\n' >&2
  printf 'fatal: Could not read from remote repository.\n' >&2
  exit 1
fi
EOF
  chmod +x "$FX/apm-stub"
  git -C "$FX/repo" add apm.yml
  git -C "$FX/repo" -c user.name=fixture -c user.email=fixture@example.invalid commit -q -m ssh-failure
  git -C "$FX/repo" push -q "$FX/remote.git" HEAD:refs/heads/main
}

@test "sync suggests --https when a stage log shows an SSH transport failure" {
  failing_ssh_fixture
  run sync_fixture APM_BIN="$FX/apm-stub" bash "$FX/repo/scripts/native.sh" sync
  [ "$status" -ne 0 ]
  [[ "$output" == *"native:sync stopped"* ]]
  [[ "$output" == *"retry over HTTPS: mise run native:sync -- --https"* ]]
}

@test "sync does not suggest --https when --https was already passed" {
  failing_ssh_fixture
  run sync_fixture APM_BIN="$FX/apm-stub" bash "$FX/repo/scripts/native.sh" sync --https
  [ "$status" -ne 0 ]
  [[ "$output" == *"native:sync stopped"* ]]
  [[ "$output" == *"ssh: connect to host github.com port 22"* ]]
  [[ "$output" != *"retry over HTTPS"* ]]
}

# $1 is shell run inside the apm stub of the real HOME ("$REAL_HOME" is set there) and of the rehearsal's HOME ("$HOME").
stage_failure_fixture() {
  local root
  root="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  cp "$root/apm.yml" "$FX/repo/apm.yml"
  cat >"$FX/apm-stub" <<STUB
#!/usr/bin/env bash
set -euo pipefail
REAL_HOME="$FX/home"
if [ "\$1" = install ]; then
  mkdir -p "\$HOME/.apm"
  printf 'lockfile_version: 1\n' >"\$HOME/.apm/apm.lock.yaml"
fi
$1
STUB
  cat >"$FX/repo/scripts/apm-workspace.sh" <<'STUB'
#!/usr/bin/env bash
exit 0
STUB
  chmod +x "$FX/apm-stub"
  git -C "$FX/repo" add apm.yml scripts/apm-workspace.sh
  git -C "$FX/repo" -c user.name=fixture -c user.email=fixture@example.invalid commit -q -m stage-failure
  git -C "$FX/repo" push -q "$FX/remote.git" HEAD:refs/heads/main
}

@test "sync names the stage and says the roots are migrated when mcp-distribution fails after migrate" {
  stage_failure_fixture '[[ "$*" != *"--only mcp"* ]] || exit 1'
  run sync_fixture APM_BIN="$FX/apm-stub" bash "$FX/repo/scripts/native.sh" sync
  [ "$status" -ne 0 ]
  [[ "$output" == *"native:sync stopped"*"at stage mcp-distribution; HOME roots: migrated;"* ]]
  [[ "$output" == *"Rollback of the migrated roots:"* ]]
}

@test "sync says the roots are unconfirmed when the migrate stage itself fails" {
  stage_failure_fixture '[ "$1" != install ] || [ "$HOME" != "$REAL_HOME" ] || exit 1'
  run sync_fixture APM_BIN="$FX/apm-stub" bash "$FX/repo/scripts/native.sh" sync
  [ "$status" -ne 0 ]
  [[ "$output" == *"native:sync stopped"*"at stage migrate; HOME roots: unconfirmed ("* ]]
  [[ "$output" != *"HOME roots: not migrated"* ]]
}

@test "sync names the stage and says the roots are not migrated when moving the caches aside fails" {
  stage_failure_fixture '[ "$1" != install ] || [ "$HOME" = "$REAL_HOME" ] || chmod 555 "$REAL_HOME/.cache"'
  run sync_fixture APM_BIN="$FX/apm-stub" bash "$FX/repo/scripts/native.sh" sync
  [ "$status" -ne 0 ]
  [[ "$output" == *"native:sync stopped"*"at stage move-caches; HOME roots: not migrated;"* ]]
  [[ "$output" != *"Rollback of the migrated roots:"* ]]
}

@test "sync names the stage and says the roots are migrated when the post-migrate entry review fails" {
  stage_failure_fixture 'if [ "$1" = install ] && [ "$HOME" = "$REAL_HOME" ]; then
  for record in "$HOME"/.apm/native-migrate-????????T??????Z.txt; do
    stamp="${record##*/native-migrate-}"
    ln -s /dev/null "$HOME/.apm/native-migrate-${stamp%.txt}.dropped.txt"
  done
fi'
  run sync_fixture APM_BIN="$FX/apm-stub" bash "$FX/repo/scripts/native.sh" sync
  [ "$status" -ne 0 ]
  [[ "$output" == *"missing plain rehearsal report"*"native-migrate-"*".dropped.txt"* ]]
  [[ "$output" == *"native:sync stopped"*"at stage review-entries; HOME roots: migrated;"* ]]
}

@test "retire_orphaned_receipts removes only receipts whose recorded root is gone" {
  local receipts="$FX/home/.apm/deployment-receipts" record="$FX/retired.txt"
  mkdir -p "$receipts/mcp" "$FX/parent" "$FX/alive-root"
  printf '{"root": "%s/gone", "scope": "user"}' "$FX/parent" >"$receipts/orphan.json"
  cp "$receipts/orphan.json" "$receipts/mcp/orphan.json"
  printf '{"root": "%s/alive-root", "scope": "user"}' "$FX" >"$receipts/alive.json"
  printf '{"root": "/missing-parent-%s/gone", "scope": "user"}' "$$" >"$receipts/unmounted.json"
  printf '{"root": "relative/path", "scope": "user"}' >"$receipts/relative.json"
  printf 'not json\n' >"$receipts/broken.json"
  run bash -c '. "$1/scripts/lib/native-roots.sh"; retire_orphaned_receipts "$2" "$3"' _ "$FX/repo" "$FX/home" "$record"
  [ "$status" -eq 0 ]
  [ ! -e "$receipts/orphan.json" ]
  [ ! -e "$receipts/mcp/orphan.json" ]
  [ -f "$receipts/alive.json" ]
  [ -f "$receipts/unmounted.json" ]
  [ -f "$receipts/relative.json" ]
  [ -f "$receipts/broken.json" ]
  [ "$(cat "$record")" = "orphan.json"$'\t'"$FX/parent/gone" ]
}

@test "the link guards flag a symlinked intermediate directory above a migrated root" {
  mkdir -p "$FX/outside/skills" "$FX/home/.gemini"
  ln -s "$FX/outside" "$FX/home/.gemini/config"
  run bash -c '
    MIGRATE_ROOTS=".agents/skills .claude/skills .claude/agents .cursor/agents .gemini/config/skills"
    REAL_HOME_TOOL_DIRS=".agents .claude .codex .cursor .gemini .cache Library Library/Caches"
    REAL_HOME_WRITE_PATHS=".gemini/config/skills"
    . "$1/scripts/lib/native-core.sh"
    . "$1/scripts/lib/native-roots.sh"
    root_escaping_links "$2"
    real_home_shared_entries "$2"
    reinstate_escaping_links "$2" 20260101T000000Z
  ' _ "$FX/repo" "$FX/home"
  [ "$status" -eq 0 ]
  # The guards must name the escaping link; how many internal helpers each
  # report it is an implementation detail, so one or more lines is enough.
  [ "$(printf '%s\n' "$output" | grep -cF ".gemini/config -> ")" -ge 1 ]
}

ego_sync_fixture() {
  local root skills
  root="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  cp "$root/apm.yml" "$FX/repo/apm.yml"
  mkdir -p "$FX/app/ego-browser" "$FX/home/.local/share/ego"
  printf 'app skill\n' >"$FX/app/ego-browser/SKILL.md"
  ln -s "$FX/app/ego-browser" "$FX/home/.local/share/ego/ego-skills"
  for skills in .agents/skills .claude/skills .gemini/config/skills; do
    mkdir -p "$FX/home/$skills"
    ln -s "$FX/home/.local/share/ego/ego-skills" "$FX/home/$skills/ego-browser"
  done
  cat >"$FX/apm-stub" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
if [ "$1" = install ]; then
  mkdir -p "$HOME/.apm"
  printf 'lockfile_version: 1\n' >"$HOME/.apm/apm.lock.yaml"
fi
STUB
  cat >"$FX/repo/scripts/apm-workspace.sh" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
case "$1" in
  sync:opencode)
    mkdir -p "$HOME/.config/opencode"
    printf 'fixture guide\n' >"$HOME/.config/opencode/AGENTS.md"
    ;;
esac
STUB
  chmod +x "$FX/apm-stub"
  git -C "$FX/repo" add apm.yml scripts/apm-workspace.sh
  git -C "$FX/repo" -c user.name=fixture -c user.email=fixture@example.invalid commit -q -m ego
  git -C "$FX/repo" push -q "$FX/remote.git" HEAD:refs/heads/main
}

# The lock a native deployment left while the catalog still pinned ego-browser.
seed_ego_previous_lock() {
  local skills digest
  digest="$(printf 'app skill\n' | shasum -a 256 | awk '{print $1}')"
  mkdir -p "$FX/home/.apm"
  {
    printf "lockfile_version: '1'\ndependencies:\n- repo_url: fixture/ego-browser\n  name: ego-browser\n  deployed_files:\n"
    for skills in .agents/skills .claude/skills .gemini/config/skills; do
      printf '  - %s/ego-browser\n  - %s/ego-browser/SKILL.md\n' "$skills" "$skills"
    done
    printf '  deployed_file_hashes:\n'
    for skills in .agents/skills .claude/skills .gemini/config/skills; do
      printf '    %s/ego-browser/SKILL.md: sha256:%s\n' "$skills" "$digest"
    done
  } >"$FX/home/.apm/apm.lock.yaml"
}

ego_app_state() {
  (cd "$FX/app" && find . | LC_ALL=C sort && find . -type f -exec shasum -a 256 {} + | LC_ALL=C sort)
}

assert_ego_links_kept() {
  local skills
  for skills in .agents/skills .claude/skills .gemini/config/skills; do
    [ -L "$FX/home/$skills/ego-browser" ]
    [ "$(readlink "$FX/home/$skills/ego-browser")" = "$FX/home/.local/share/ego/ego-skills" ]
  done
  [ "$(readlink "$FX/home/.local/share/ego/ego-skills")" = "$FX/app/ego-browser" ]
  [ -d "$FX/repo/tmp/native-sync" ]
  [ -z "$(find "$FX/repo/tmp/native-sync" -path '*ego-browser*' -name SKILL.md)" ]
}

@test "sync lets the app's ego-browser links through without approval and leaves them and their content as they are" {
  ego_sync_fixture
  local before
  before="$(ego_app_state)"
  run sync_fixture APM_BIN="$FX/apm-stub" bash "$FX/repo/scripts/native.sh" sync
  [ "$status" -eq 0 ]
  assert_ego_links_kept
  [ "$(ego_app_state)" = "$before" ]
}

@test "sync keeps the app's ego-browser links without approval when the previous lock lists them as deployed" {
  ego_sync_fixture
  seed_ego_previous_lock
  local before
  before="$(ego_app_state)"
  run sync_fixture APM_BIN="$FX/apm-stub" bash "$FX/repo/scripts/native.sh" sync
  [ "$status" -eq 0 ]
  assert_ego_links_kept
  [ "$(ego_app_state)" = "$before" ]
}

assert_sync_refuses_link() {
  local link="$1" target="$2"
  ego_sync_fixture
  rm -f "$FX/home/$link"
  ln -s "$target" "$FX/home/$link"
  run sync_fixture APM_BIN="$FX/apm-stub" bash "$FX/repo/scripts/native.sh" sync
  [ "$status" -ne 0 ]
  [[ "$output" == *"$FX/home/$link -> "* ]]
  [ "$(readlink "$FX/home/$link")" = "$target" ]
  [ -z "$(find "$FX/home" -name '*.bak-*')" ]
}

@test "sync stops on a link of another name that points where the app's ego-browser link points" {
  assert_sync_refuses_link .claude/skills/other-skill "$FX/home/.local/share/ego/ego-skills"
}

@test "sync stops on an ego-browser link in a skill root whose target is outside the app's state directory and bundle" {
  assert_sync_refuses_link .claude/skills/ego-browser "$FX/app/ego-browser"
}

ego_link_guards() {
  run bash -c '
    . "$1/scripts/native.sh"
    EGO_APP_BUNDLE="$3"
    root_escaping_links "$2"
  ' _ "$FX/repo" "$FX/home" "$FX/ego lite.app"
}

@test "the link guards flag ego-browser links outside a skill root, climbing out with .., or broken" {
  mkdir -p "$FX/app/ego-browser" "$FX/home/.local/share/ego" "$FX/home/.claude/agents" "$FX/home/.claude/skills" "$FX/home/.agents/skills"
  ln -s "$FX/app/ego-browser" "$FX/home/.local/share/ego/ego-skills"
  ln -s "$FX/home/.local/share/ego/ego-skills" "$FX/home/.claude/agents/ego-browser"
  ln -s "$FX/home/.local/share/ego/../../../../app/ego-browser" "$FX/home/.claude/skills/ego-browser"
  ln -s "$FX/home/.local/share/ego/missing" "$FX/home/.agents/skills/ego-browser"
  ego_link_guards
  [ "$status" -eq 0 ]
  [[ "$output" == *"$FX/home/.claude/agents/ego-browser -> "* ]]
  [[ "$output" == *"$FX/home/.claude/skills/ego-browser -> "* ]]
  [[ "$output" == *"$FX/home/.agents/skills/ego-browser (broken)"* ]]
}

@test "the link guards let an ego-browser link into the app bundle through" {
  mkdir -p "$FX/ego lite.app/skills/ego-browser" "$FX/home/.gemini/config/skills"
  ln -s "$FX/ego lite.app/skills/ego-browser" "$FX/home/.gemini/config/skills/ego-browser"
  ego_link_guards
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "the link guards flag an ego-browser link that names the app's state directory itself" {
  mkdir -p "$FX/app" "$FX/home/.local/share" "$FX/home/.claude/skills"
  ln -s "$FX/app" "$FX/home/.local/share/ego"
  ln -s "$FX/home/.local/share/ego//" "$FX/home/.claude/skills/ego-browser"
  ego_link_guards
  [ "$status" -eq 0 ]
  [[ "$output" == *"$FX/home/.claude/skills/ego-browser -> "* ]]
}

# Runs reinstate_entries for an ego-browser link kept in a moved-aside root, with the app starting (and re-creating
# the link) just before reinstate's call of the command $1.
reinstate_while_app_restarts() {
  local before bak="$FX/home/.claude/skills.bak-20260101T000000Z"
  mkdir -p "$FX/app/ego-browser" "$FX/home/.local/share/ego" "$bak"
  printf 'app skill\n' >"$FX/app/ego-browser/SKILL.md"
  ln -s "$FX/app/ego-browser" "$FX/home/.local/share/ego/ego-skills"
  ln -s "$FX/home/.local/share/ego/ego-skills" "$bak/ego-browser"
  before="$(ego_app_state)"
  run bash -c '
    . "$1/scripts/native.sh"
    fixture_home="$2"
    app_restarts() {
      [ ! -L "$fixture_home/.claude/skills/ego-browser" ] || return 0
      command mkdir -p "$fixture_home/.claude/skills"
      command ln -s "$fixture_home/.local/share/ego/ego-skills" "$fixture_home/.claude/skills/ego-browser"
      : >"$fixture_home/app-restarted"
    }
    case "$3" in
      mkdir) mkdir() { app_restarts && command mkdir "$@"; } ;;
      ln) ln() { app_restarts && command ln "$@"; } ;;
    esac
    reinstate_entries "$fixture_home" 20260101T000000Z
  ' _ "$FX/repo" "$FX/home" "$1"
  [ "$status" -eq 0 ]
  [ -f "$FX/home/app-restarted" ]
  [ "$(readlink "$FX/home/.claude/skills/ego-browser")" = "$FX/home/.local/share/ego/ego-skills" ]
  [ "$(ego_app_state)" = "$before" ]
}

@test "putting the app's link back writes nothing through a link the app re-created in the meantime" {
  reinstate_while_app_restarts mkdir
}

@test "putting the app's link back accepts the same link when the app creates it at the last moment" {
  reinstate_while_app_restarts ln
}
