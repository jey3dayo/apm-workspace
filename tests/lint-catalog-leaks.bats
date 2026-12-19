#!/usr/bin/env bats

# Behavioral tests for scripts/lint-catalog-leaks.ts. Every fixture is kept
# under a temporary catalog so the real managed catalog is never modified.

setup() {
  REPO_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  SCRIPT_UNDER_TEST="$REPO_ROOT/scripts/lint-catalog-leaks.ts"
  FIXTURE_DIR="$(mktemp -d)"
  mkdir -p "$FIXTURE_DIR/catalog/.apm/agents" "$FIXTURE_DIR/catalog/.apm/skills"
  touch "$FIXTURE_DIR/catalog/.apm/agents/existing-agent.agent.md"
  # Point at a fixture path so a real local denylist never leaks into tests.
  export APM_LEAK_DENYLIST="$FIXTURE_DIR/denylist.txt"
}

teardown() {
  rm -rf "$FIXTURE_DIR"
}

run_fixture() {
  run tsx "$SCRIPT_UNDER_TEST" "$FIXTURE_DIR/catalog/.apm/agents" "$FIXTURE_DIR/catalog/.apm/skills"
}

@test "resolves agent references in each catalog target that receives the file" {
  local claude_agents="$FIXTURE_DIR/catalog/agents/claude/.apm/agents"
  local cursor_agents="$FIXTURE_DIR/catalog/agents/cursor/.apm/agents"
  local skill="$FIXTURE_DIR/catalog/.apm/skills/consumer.md"
  local script="$FIXTURE_DIR/scripts/lint-catalog-leaks.ts"
  mkdir -p "$claude_agents" "$cursor_agents" "$FIXTURE_DIR/scripts"
  cp "$SCRIPT_UNDER_TEST" "$script"
  touch "$claude_agents/delegate.agent.md" "$cursor_agents/delegate.agent.md"
  printf '(use delegate)\n' >"$skill"
  printf '(use existing-agent)\n(use delegate)\n' >"$cursor_agents/consumer.agent.md"
  printf '(use delegate)\n' >"$claude_agents/consumer.agent.md"

  run tsx "$script"
  [ "$status" -eq 0 ]

  mv "$cursor_agents/delegate.agent.md" "$FIXTURE_DIR/"
  run tsx "$script"
  [ "$status" -eq 1 ]
  [[ "$output" == *"consumer.md:1: unresolved agent reference: delegate (missing from cursor)"* ]]
  [[ "$output" == *"cursor/.apm/agents/consumer.agent.md:2: unresolved agent reference: delegate (missing from cursor)"* ]]
  [[ "$output" != *"claude/.apm/agents/consumer.agent.md:1: unresolved agent reference"* ]]

  ln -s "$FIXTURE_DIR/catalog/.apm/skills" "$FIXTURE_DIR/scoped-skills"
  run tsx "$script" "$FIXTURE_DIR/scoped-skills/consumer.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"consumer.md:1: unresolved agent reference: delegate (missing from cursor)"* ]]
}

@test "fails on a denylisted organization term without echoing it" {
  printf '# comment\nexample-org\n' >"$APM_LEAK_DENYLIST"
  cat >"$FIXTURE_DIR/catalog/.apm/skills/broken.md" <<'EOF'
Deploy to Example-Org/service first.
EOF

  run_fixture
  [ "$status" -eq 1 ]
  [[ "$output" == *"broken.md:1: denylisted organization term"* ]]
  [[ "$output" != *"Example-Org"* ]]
}

@test "redacts denylisted terms from other diagnostics and paths" {
  printf 'example-org\n' >"$APM_LEAK_DENYLIST"
  mkdir -p "$FIXTURE_DIR/catalog/.apm/skills/example-org-skill"
  cat >"$FIXTURE_DIR/catalog/.apm/skills/example-org-skill/SKILL.md" <<'EOF'
(use example-org-agent)
EOF

  run_fixture
  [ "$status" -eq 1 ]
  [[ "$output" == *"unresolved agent reference: <redacted>-agent"* ]]
  [[ "$output" != *"example-org"* ]]
}

@test "literal profiles, account ARNs and checkout paths warn without failing, profile references stay quiet" {
  cat >"$FIXTURE_DIR/catalog/.apm/skills/examples.md" <<'EXAMPLES'
--profile dummy-profile
arn:aws:iam::000000000000:role/dummy
/Users/dummy/src/example
--profile $PROFILE
--profile <profile>
EXAMPLES
  run_fixture
  [ "$status" -eq 0 ]
  [[ "$output" == *"examples.md:1:"* ]]
  [[ "$output" == *"examples.md:2:"* ]]
  [[ "$output" == *"examples.md:3:"* ]]
  [[ "$output" != *"examples.md:4:"* ]]
  [[ "$output" != *"examples.md:5:"* ]]
}

@test "denylisted terms only fail outside alphanumeric words" {
  local file="$FIXTURE_DIR/catalog/.apm/skills/example.md"
  printf 'zzq\n' >"$APM_LEAK_DENYLIST"
  printf 'azzq zzqb 1zzq zzq2\n' >"$file"
  run_fixture
  [ "$status" -eq 0 ]
  printf 'prefix-ZZQ/suffix\n' >>"$file"
  run_fixture
  [ "$status" -eq 1 ]
  [[ "$output" != *"ZZQ"* ]]
}
