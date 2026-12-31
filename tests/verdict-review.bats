#!/usr/bin/env bats

# Check-mode tests for verdict-review.py. Real codex exec is never invoked: each
# test drives prepare against a scratch git repo and judges a fixture log.

setup() {
  REPO_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  SCRIPT="$REPO_ROOT/catalog/.apm/skills/orchestrator-worker/scripts/verdict-review.py"
  WORK="$BATS_TEST_TMPDIR"
  REPO="$WORK/repo"
  MANIFEST="$WORK/manifest.json"
  PROMPT="$WORK/prompt.md"
  LOG="$WORK/codex.jsonl"

  git init -q "$REPO"
  git -C "$REPO" config user.name apm-test
  git -C "$REPO" config user.email apm-test@example.invalid
  git -C "$REPO" config commit.gpgsign false
  printf 'one\n' >"$REPO/file.txt"
  git -C "$REPO" add file.txt
  git -C "$REPO" commit -q -m base
  BASE_SHA="$(git -C "$REPO" rev-parse HEAD)"
  printf 'one\ntwo\n' >"$REPO/file.txt"
  git -C "$REPO" add file.txt
  git -C "$REPO" commit -q -m head
  HEAD_SHA="$(git -C "$REPO" rev-parse HEAD)"

  cat >"$WORK/draft.md" <<'EOF'
Review only this diff.
HEAD: {{HEAD_SHA}}
Base: {{BASE_SHA}}
Diff: {{DIFF_PATH}}
Diff-SHA256: {{DIFF_SHA256}}
End with VERDICT: APPROVE or VERDICT: REQUEST_CHANGES.
EOF

  run python3 "$SCRIPT" prepare --repo "$REPO" --base "$BASE_SHA" \
    --prompt-draft "$WORK/draft.md" --manifest "$MANIFEST" --prompt "$PROMPT" --log "$LOG"
  [ "$status" -eq 0 ]
  DIFF_SHA="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["diff_sha256"])' "$MANIFEST")"
}

write_log() {
  local extra="${1:-}"
  cat >"$LOG" <<EOF
{"type":"thread.started","thread_id":"t1"}
{"type":"turn.started"}
${extra}
{"type":"item.completed","item":{"id":"i1","type":"agent_message","text":"HEAD: $HEAD_SHA\nDiff-SHA256: $DIFF_SHA\nVERDICT: APPROVE"}}
{"type":"turn.completed","usage":{}}
EOF
}

check_review() {
  run python3 "$SCRIPT" check --manifest "$MANIFEST" --log "$LOG" "$@"
}

@test "accepts a complete independent review" {
  write_log
  check_review --independent
  [ "$status" -eq 0 ]
  [ "$output" = "verdict-review: ACCEPT" ]
}

@test "reports advisory when the log contains an mcp_tool_call" {
  write_log '{"type":"item.completed","item":{"id":"i2","type":"mcp_tool_call","server":"x","tool":"y"}}'
  check_review --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"mcp_tool_call"* ]]
}

@test "reports advisory when turn.completed is missing" {
  cat >"$LOG" <<EOF
{"type":"thread.started","thread_id":"t1"}
{"type":"item.completed","item":{"id":"i1","type":"agent_message","text":"HEAD: $HEAD_SHA\nDiff-SHA256: $DIFF_SHA\nVERDICT: APPROVE"}}
EOF
  check_review --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"turn.completed"* ]]
}

@test "reports advisory when the fixed diff checksum no longer matches" {
  write_log
  printf 'tampered\n' >>"$REPO/tmp/review/verdict-review.diff"
  check_review --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"diff file checksum changed"* ]]
}

@test "reports advisory when independence is not declared" {
  write_log
  check_review
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"--independent"* ]]
}

@test "reports advisory when the final line is not a VERDICT line" {
  cat >"$LOG" <<EOF
{"type":"item.completed","item":{"id":"i1","type":"agent_message","text":"HEAD: $HEAD_SHA\nDiff-SHA256: $DIFF_SHA\nLooks fine."}}
{"type":"turn.completed","usage":{}}
EOF
  check_review --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"VERDICT"* ]]
}

@test "reports advisory when the report does not echo the fixed HEAD SHA" {
  cat >"$LOG" <<EOF
{"type":"item.completed","item":{"id":"i1","type":"agent_message","text":"HEAD: 0000000000000000000000000000000000000000\nDiff-SHA256: $DIFF_SHA\nVERDICT: APPROVE"}}
{"type":"turn.completed","usage":{}}
EOF
  check_review --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"HEAD SHA"* ]]
}

@test "reports advisory when HEAD moved after prepare" {
  write_log
  printf 'three\n' >>"$REPO/file.txt"
  git -C "$REPO" commit -q -am head-again
  check_review --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"HEAD changed"* ]]
}

@test "rejects when the manifest cannot be read" {
  write_log
  run python3 "$SCRIPT" check --manifest "$WORK/missing.json" --log "$LOG" --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: REJECT: "* ]]
}
