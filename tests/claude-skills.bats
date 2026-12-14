#!/usr/bin/env bats

@test "memory-audit installs for Claude but not in the shared Codex skill directory" {
  local home catalog
  home="$BATS_TEST_TMPDIR/home"
  catalog="$(cd "$BATS_TEST_DIRNAME/../catalog" && pwd)"
  mkdir -p "$home/.apm"
  cd "$home/.apm"
  cat >apm.yml <<EOF
name: skill-target-test
version: 1.0.0
description: Verify skill targets
targets: [claude, codex, agent-skills]
dependencies:
  apm:
    - path: "$catalog"
EOF
  env -i PATH="$PATH" HOME="$home" APM_NON_INTERACTIVE=1 apm install -g --only apm
  diff -rq "$catalog/claude-skills/.apm/skills/memory-audit" "$home/.claude/skills/memory-audit"
  [ -x "$home/.claude/skills/memory-audit/scripts/lint-memory.sh" ]
  [ -f "$home/.agents/skills/agent-text-audit/SKILL.md" ]
  [ ! -e "$home/.agents/skills/memory-audit" ]
  [ ! -L "$home/.agents/skills/memory-audit" ]
}
