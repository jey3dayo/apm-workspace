#!/usr/bin/env bats

setup() {
  REPO_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  SCRIPT_UNDER_TEST="$REPO_ROOT/scripts/apm-workspace.sh"
}

@test "catalog instructions are limited to the two named files in the parent package" {
  local fixture
  fixture="$BATS_TEST_TMPDIR/catalog-layout"
  mkdir -p \
    "$fixture/catalog/.apm/instructions" \
    "$fixture/catalog/.apm/skills/example" \
    "$fixture/catalog/.apm/agents" \
    "$fixture/catalog/agents/cursor/.apm/agents"
  git -C "$fixture" init -q
  printf 'dependencies:\n  apm:\n    - jey3dayo/apm-workspace/catalog#main\n' >"$fixture/apm.yml"
  printf 'name: catalog\n' >"$fixture/catalog/apm.yml"
  printf 'name: catalog-cursor-agents\ntargets: [cursor]\n' >"$fixture/catalog/agents/cursor/apm.yml"
  printf -- '---\ndescription: fixture guide\n---\n\nguide\n' >"$fixture/catalog/.apm/instructions/ai-collaboration.instructions.md"
  printf 'design\n' >"$fixture/catalog/.apm/instructions/claude-md-design.instructions.md"
  printf 'skill\n' >"$fixture/catalog/.apm/skills/example/SKILL.md"
  printf 'agent\n' >"$fixture/catalog/agents/cursor/.apm/agents/example.agent.md"

  run env APM_WORKSPACE_DIR="$fixture" bash "$SCRIPT_UNDER_TEST" validate:catalog
  [ "$status" -eq 0 ]
  [[ "$output" == *"Catalog validation passed"* ]]

  printf 'other\n' >"$fixture/catalog/.apm/instructions/other.instructions.md"
  mkdir -p "$fixture/catalog/agents/cursor/.apm/instructions"
  printf 'design\n' >"$fixture/catalog/agents/cursor/.apm/instructions/claude-md-design.instructions.md"
  run env APM_WORKSPACE_DIR="$fixture" bash "$SCRIPT_UNDER_TEST" validate:catalog
  [ "$status" -ne 0 ]
  [[ "$output" == *"instructions/other.instructions.md"* ]]
  [[ "$output" == *"catalog/agents/cursor/.apm/instructions/claude-md-design.instructions.md"* ]]
}

make_doctor_fixture() {
  doctor_workspace_dir="$(mktemp -d)"
  doctor_home="$(mktemp -d)"
  doctor_bin="$(mktemp -d)"

  git -C "$doctor_workspace_dir" init -q
  mkdir -p \
    "$doctor_workspace_dir/catalog/.apm/skills" \
    "$doctor_workspace_dir/catalog/.apm/agents" \
    "$doctor_workspace_dir/catalog/commands" \
    "$doctor_workspace_dir/catalog/rules"
  printf 'dependencies: []\n' >"$doctor_workspace_dir/apm.yml"
  mkdir -p "$doctor_workspace_dir/catalog/.apm/instructions"
  printf -- '---\ndescription: fixture guide\n---\n\n# instructions\n' >"$doctor_workspace_dir/catalog/.apm/instructions/ai-collaboration.instructions.md"

  cat >"$doctor_bin/apm" <<'EOF'
#!/bin/sh
case "$1" in
  --version) printf '%s\n' 'apm test fixture' ;;
  deps|compile) ;;
esac
EOF
  chmod +x "$doctor_bin/apm"

  for target_dir in .claude .codex .cursor .config/opencode; do
    mkdir -p "$doctor_home/$target_dir/agents"
  done
  mkdir -p \
    "$doctor_home/.claude/skills" \
    "$doctor_home/.agents/skills" \
    "$doctor_home/.cursor/skills" \
    "$doctor_home/.config/opencode/skills"
  printf '# config\n' >"$doctor_home/.claude/CLAUDE.md"
  printf '# config\n' >"$doctor_home/.codex/AGENTS.md"
  printf '# config\n' >"$doctor_home/.cursor/AGENTS.md"
}

doctor_fixture_env() {
  # Pin HOME and XDG_STATE_HOME into the fixture explicitly so the session's
  # real values cannot leak in and make doctor compare against the live
  # machine's state instead of the fixture's.
  env HOME="$doctor_home" XDG_STATE_HOME="$doctor_home/.local/state" PATH="$doctor_bin:$PATH" APM_WORKSPACE_DIR="$doctor_workspace_dir" "$@"
}

@test "doctor succeeds when all managed catalog outputs are present with the right type" {
  make_doctor_fixture

  run doctor_fixture_env bash "$SCRIPT_UNDER_TEST" doctor

  [ "$status" -eq 0 ]
  rm -rf "$doctor_workspace_dir" "$doctor_home" "$doctor_bin"
}

@test "doctor fails when a required catalog output is missing" {
  make_doctor_fixture

  rm -rf "$doctor_home/.claude/agents"

  run doctor_fixture_env bash "$SCRIPT_UNDER_TEST" doctor

  [ "$status" -ne 0 ]
  [[ "$output" == *".claude/agents"* ]]
  rm -rf "$doctor_workspace_dir" "$doctor_home" "$doctor_bin"
}

@test "doctor compares shared and matching target agent packages" {
  make_doctor_fixture
  mkdir -p \
    "$doctor_workspace_dir/catalog/agents/claude/.apm/agents" \
    "$doctor_workspace_dir/catalog/agents/cursor/.apm/agents"
  cat >"$doctor_workspace_dir/catalog/.apm/agents/shared.agent.md" <<'EOF'
---
name: shared
tools: Read
---
shared
EOF
  cat >"$doctor_workspace_dir/catalog/agents/claude/.apm/agents/claude-only.agent.md" <<'EOF'
---
name: claude-only
tools: Agent
---
claude
EOF
  cat >"$doctor_workspace_dir/catalog/agents/cursor/.apm/agents/cursor-only.agent.md" <<'EOF'
---
name: cursor-only
tools: TASK
---
cursor
EOF
  cp "$doctor_workspace_dir/catalog/.apm/agents/shared.agent.md" "$doctor_home/.claude/agents/shared.md"
  cp "$doctor_workspace_dir/catalog/.apm/agents/shared.agent.md" "$doctor_home/.cursor/agents/shared.md"
  cp "$doctor_workspace_dir/catalog/agents/claude/.apm/agents/claude-only.agent.md" "$doctor_home/.claude/agents/claude-only.md"
  cp "$doctor_workspace_dir/catalog/agents/cursor/.apm/agents/cursor-only.agent.md" "$doctor_home/.cursor/agents/cursor-only.md"

  run doctor_fixture_env bash "$SCRIPT_UNDER_TEST" doctor

  [ "$status" -eq 0 ]
  cat >"$doctor_home/.cursor/agents/cursor-only.md" <<'EOF'
---
name: cursor-only
tools: Agent
---
cursor
EOF

  run doctor_fixture_env bash "$SCRIPT_UNDER_TEST" doctor

  [ "$status" -ne 0 ]
  [[ "$output" == *".cursor/agents/cursor-only.md"* ]]
  [[ "$output" != *".claude/agents/claude-only.md"* ]]
  rm -rf "$doctor_workspace_dir" "$doctor_home" "$doctor_bin"
}

make_holds_fixture() {
  holds_workspace_dir="$(mktemp -d)"
  held_sha="4a712f2aeba8f0b2070f7533b827c7cac78c9fdf"
  bumped_sha="0123456789abcdef0123456789abcdef01234567"

  git -C "$holds_workspace_dir" init -q
  mkdir -p "$holds_workspace_dir/docs"
  printf 'fujibee/agmsg %s hidden character, see docs/package-decisions.md\n' "$held_sha" >"$holds_workspace_dir/docs/dependency-holds.txt"
}

write_holds_fixture_pin() {
  printf 'dependencies:\n  apm:\n    - fujibee/agmsg#%s\n' "$1" >"$holds_workspace_dir/apm.yml"
  printf 'dependencies:\n- repo_url: fujibee/agmsg\n  resolved_commit: %s\n' "$1" >"$holds_workspace_dir/apm.lock.yaml"
}

@test "validate fails when a held dependency is pinned to a different commit" {
  make_holds_fixture
  write_holds_fixture_pin "$bumped_sha"

  run env APM_WORKSPACE_DIR="$holds_workspace_dir" bash "$SCRIPT_UNDER_TEST" validate

  [ "$status" -ne 0 ]
  [[ "$output" == *"fujibee/agmsg"* ]]
  [[ "$output" == *"$held_sha"* ]]
  [[ "$output" == *"$bumped_sha"* ]]
  rm -rf "$holds_workspace_dir"
}

@test "validate fails when a nested dependency of a held repo is pinned to a different commit" {
  make_holds_fixture
  printf 'dependencies:\n  apm:\n    - fujibee/agmsg#%s\n    - fujibee/agmsg/skills/extra#%s\n' "$held_sha" "$bumped_sha" >"$holds_workspace_dir/apm.yml"
  printf 'dependencies:\n- repo_url: fujibee/agmsg\n  resolved_commit: %s\n- repo_url: fujibee/agmsg\n  virtual_path: skills/extra\n  resolved_commit: %s\n' "$held_sha" "$bumped_sha" >"$holds_workspace_dir/apm.lock.yaml"

  run env APM_WORKSPACE_DIR="$holds_workspace_dir" bash "$SCRIPT_UNDER_TEST" validate

  [ "$status" -ne 0 ]
  [[ "$output" == *"held dependency fujibee/agmsg"* ]]
  [[ "$output" == *"$bumped_sha"* ]]
  rm -rf "$holds_workspace_dir"
}

@test "validate passes when a held dependency stays on its held commit" {
  make_holds_fixture
  write_holds_fixture_pin "$held_sha"

  run env APM_WORKSPACE_DIR="$holds_workspace_dir" bash "$SCRIPT_UNDER_TEST" validate

  [ "$status" -eq 0 ]
  rm -rf "$holds_workspace_dir"
}

@test "setup:rex:host fails when rex is not installed" {
  run env PATH="/usr/bin:/bin" bash "$SCRIPT_UNDER_TEST" setup:rex:host
  [ "$status" -ne 0 ]
  [[ "$output" == *"rex not found"* ]]
}

@test "Codex sync replaces only managed agents and preserves local definitions" {
  local home="$BATS_TEST_TMPDIR/home" agents="$BATS_TEST_TMPDIR/home/.codex/agents" name
  mkdir -p "$agents"
  printf 'local\n' >"$agents/local.toml"
  printf 'outdated\n' >"$agents/fixer.toml"

  HOME="$home" APM_WORKSPACE_DIR="$REPO_ROOT" bash "$SCRIPT_UNDER_TEST" sync:codex-agents

  for name in explorer fixer checker; do
    cmp "$REPO_ROOT/catalog/codex/agents/$name.toml" "$agents/$name.toml"
  done
  [ "$(cat "$agents/local.toml")" = local ]
  [ "$(find "$agents" -type f | wc -l)" -eq 4 ]
}

@test "Codex sync rejects linked directories and non-regular targets before replacing any agent" {
  local kind home agents
  for kind in codex agents file directory; do
    home="$BATS_TEST_TMPDIR/$kind/home"
    agents="$home/.codex/agents"
    mkdir -p "$home" "$home/../outside"
    case "$kind" in
      codex) ln -s ../outside "$home/.codex" ;;
      agents) mkdir "$home/.codex"; ln -s ../../outside "$agents" ;;
    esac
    mkdir -p "$agents"
    printf 'old\n' >"$agents/explorer.toml"
    case "$kind" in
      file) ln -s explorer.toml "$agents/checker.toml" ;;
      directory) mkdir "$agents/checker.toml" ;;
    esac
    cp -R "$BATS_TEST_TMPDIR/$kind" "$BATS_TEST_TMPDIR/before-$kind"
    run env HOME="$home" APM_WORKSPACE_DIR="$REPO_ROOT" bash "$SCRIPT_UNDER_TEST" sync:codex-agents
    [ "$status" -ne 0 ]
    diff -r "$BATS_TEST_TMPDIR/before-$kind" "$BATS_TEST_TMPDIR/$kind"
    case "$kind" in
      codex) [ "$(readlink "$home/.codex")" = ../outside ] ;;
      agents) [ "$(readlink "$agents")" = ../../outside ] ;;
      file) [ "$(readlink "$agents/checker.toml")" = explorer.toml ] ;;
    esac
  done
}

@test "validate rejects a mismatched SHA, an absent dependency and a missing lock" {
  local workspace="$BATS_TEST_TMPDIR/workspace" pin=0123456789abcdef0123456789abcdef01234567
  git init -q "$workspace"
  printf 'dependencies:\n  apm:\n    - fixture/tool#%s\n' "$pin" >"$workspace/apm.yml"
  validate_fixture() {
    run env APM_WORKSPACE_DIR="$workspace" bash "$SCRIPT_UNDER_TEST" validate
  }
  validate_fixture
  [ "$status" -ne 0 ]
  printf 'dependencies:\n- repo_url: fixture/other\n  resolved_commit: %s\n' "$pin" >"$workspace/apm.lock.yaml"
  validate_fixture
  [ "$status" -ne 0 ]
  printf 'dependencies:\n- repo_url: fixture/tool\n  resolved_commit: %040d\n' 1 >"$workspace/apm.lock.yaml"
  validate_fixture
  [ "$status" -ne 0 ]
  printf 'dependencies:\n- repo_url: fixture/tool\n  resolved_commit: %s\n' "$pin" >"$workspace/apm.lock.yaml"
  validate_fixture
  [ "$status" -eq 0 ]
}

@test "Claude profile sync links deployed skills once and preserves profile overrides" {
  local home="$BATS_TEST_TMPDIR/home" source glimmer qwen name
  source="$home/.claude/skills"
  glimmer="$home/.claude-glimmer/skills"
  qwen="$home/.claude-qwen4/skills"
  mkdir -p "$glimmer/image-fetch" "$home/.claude-qwen4" "$source/incomplete"
  for name in shared image-fetch file foreign dangling; do
    mkdir -p "$source/$name"
    touch "$source/$name/SKILL.md"
  done
  printf 'local\n' >"$glimmer/image-fetch/SKILL.md"
  printf 'custom\n' >"$glimmer/file"
  ln -s image-fetch "$glimmer/foreign"
  ln -s missing "$glimmer/dangling"

  run env HOME="$home" bash "$SCRIPT_UNDER_TEST" sync:claude-profile-skills
  [ "$status" -eq 0 ]
  for name in image-fetch file foreign dangling; do
    [[ "$output" == *"$glimmer/$name"* ]]
    [ -f "$qwen/$name/SKILL.md" ]
  done
  [[ "$(readlink "$glimmer/shared")" == ../* ]]
  [ "$glimmer/shared" -ef "$source/shared" ]
  [ ! -L "$qwen/incomplete" ]
  [ "$(cat "$glimmer/image-fetch/SKILL.md")" = local ]
  [ ! -L "$glimmer/image-fetch/image-fetch" ]
  [ "$(cat "$glimmer/file")" = custom ]
  [ "$(readlink "$glimmer/foreign")" = image-fetch ]
  [ "$(readlink "$glimmer/dangling")" = missing ]

  run env HOME="$home" bash "$SCRIPT_UNDER_TEST" sync:claude-profile-skills
  [ "$status" -eq 0 ]
  [[ "$output" == *"$qwen: linked 0"* ]]
  [[ "$output" != *"$glimmer/shared"* ]]
  [ -f "$glimmer/shared/SKILL.md" ]
}

@test "Claude profile sync leaves absent profiles and symlinked destination roots alone" {
  local home="$BATS_TEST_TMPDIR/home" outside="$BATS_TEST_TMPDIR/outside"
  mkdir -p "$home/.claude/skills/shared" "$home/.claude-worktrees" "$outside"
  touch "$home/.claude/skills/shared/SKILL.md"
  HOME="$home" bash "$SCRIPT_UNDER_TEST" sync:claude-profile-skills
  [ ! -e "$home/.claude-glimmer" ]
  [ ! -e "$home/.claude-qwen4" ]
  [ ! -e "$home/.claude-nexus" ]
  [ ! -e "$home/.claude-worktrees/skills" ]

  mkdir "$home/.claude-nexus"
  ln -s "$outside" "$home/.claude-glimmer"
  mkdir "$home/.claude-qwen4"
  ln -s "$outside" "$home/.claude-qwen4/skills"
  run env HOME="$home" bash "$SCRIPT_UNDER_TEST" sync:claude-profile-skills
  [ "$status" -eq 0 ]
  [[ "$output" == *".claude-glimmer"* && "$output" == *".claude-qwen4"* ]]
  [ "$home/.claude-nexus/skills/shared" -ef "$home/.claude/skills/shared" ]
  [ -z "$(ls -A "$outside")" ]

  mv "$home/.claude-qwen4/skills" "$home/.claude-qwen4/.apm-claude-profile-skills"
  HOME="$home" bash "$SCRIPT_UNDER_TEST" sync:claude-profile-skills
  [ ! -L "$home/.claude-qwen4/skills/shared" ]
  [ -z "$(ls -A "$outside")" ]
}

@test "Claude profile sync skips app symlinks and prunes only its own obsolete links" {
  local home="$BATS_TEST_TMPDIR/home" app="$BATS_TEST_TMPDIR/app" source skills
  source="$home/.claude/skills"
  skills="$home/.claude-glimmer/skills"
  mkdir -p "$source/retired" "$source/replaced" "$app" "$skills/local"
  touch "$source/retired/SKILL.md" "$source/replaced/SKILL.md" "$app/SKILL.md" "$skills/file"
  ln -s "$app" "$source/ego-browser"
  ln -s ../../.claude/skills/retired "$skills/alias"
  ln -s ../../.claude/skills/manual "$skills/manual"

  HOME="$home" bash "$SCRIPT_UNDER_TEST" sync:claude-profile-skills
  [ ! -L "$skills/ego-browser" ]
  [ -L "$skills/retired" ]
  [ -L "$skills/replaced" ]

  mv "$source/retired" "$home/retired"
  mv "$source/replaced" "$home/replaced"
  ln -s "$app" "$source/replaced"
  HOME="$home" bash "$SCRIPT_UNDER_TEST" sync:claude-profile-skills
  [ ! -L "$skills/retired" ]
  [ ! -L "$skills/replaced" ]
  HOME="$home" bash "$SCRIPT_UNDER_TEST" sync:claude-profile-skills
  [ "$(readlink "$skills/alias")" = ../../.claude/skills/retired ]
  [ "$(readlink "$skills/manual")" = ../../.claude/skills/manual ]
  [ -d "$skills/local" ]
  [ -f "$skills/file" ]
  [ -f "$source/ego-browser/SKILL.md" ]
  [ -z "$(ls -A "$home/.claude-glimmer/.apm-claude-profile-skills")" ]
  [ ! -L "$skills/replaced" ]
}

@test "Claude profile sync preserves and reports replacements during pruning, even same-target links" {
  local kind home profile target saved
  for kind in file symlink; do
    home="$BATS_TEST_TMPDIR/$kind"
    profile="$home/.claude-glimmer"
    mkdir -p "$profile" "$home/.claude/skills/retired"
    touch "$home/.claude/skills/retired/SKILL.md"
    HOME="$home" bash "$SCRIPT_UNDER_TEST" sync:claude-profile-skills
    mv "$home/.claude/skills/retired" "$home/retired"
    target="$(readlink "$profile/skills/retired")"
    case "$kind" in
      file) printf 'local\n' >"$home/replacement" ;;
      symlink) ln -s "$target" "$home/replacement" ;;
    esac

    run env HOME="$home" python3 -I - "$REPO_ROOT/scripts/claude-profile-skills.py" <<'PY'
import os
import runpy
import sys
from pathlib import Path

rename = os.rename

def swap_before_capture(*args, **kwargs):
    home = Path.home()
    os.replace(home / "replacement", home / ".claude-glimmer/skills/retired")
    return rename(*args, **kwargs)

os.rename = swap_before_capture
runpy.run_path(sys.argv[1], run_name="__main__")
PY
    [ "$status" -ne 0 ]
    saved="$(find "$profile" -name retired)"
    case "$kind" in
      file) [ "$(cat "$saved")" = local ] ;;
      symlink) [ "$(readlink "$saved")" = "$target" ] ;;
    esac
    [[ "$output" == *"$saved"* ]]
  done
}
