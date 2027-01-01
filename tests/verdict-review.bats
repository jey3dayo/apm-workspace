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
  REPO_REAL="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["repo"])' "$MANIFEST")"
  MODEL="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["model"])' "$MANIFEST")"
  EFFORT="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["effort"])' "$MANIFEST")"
}

launch_command() {
  printf 'codex exec --ephemeral --ignore-user-config --ignore-rules --disable hooks --disable plugins --disable apps -c mcp_servers={} -s read-only -m %s -c model_reasoning_effort=%s -C %s --json -' "$MODEL" "$EFFORT" "$REPO_REAL"
}

write_header() {
  printf '# codex --version: codex-cli 0.180.0\n'
  printf '# command: %s\n' "$(launch_command)"
  printf '# prompt: %s\n' "$PROMPT"
}

write_log() {
  local extra="${1:-}"
  {
    write_header
    printf '{"type":"thread.started","thread_id":"t1"}\n'
    printf '{"type":"turn.started"}\n'
    [ -z "$extra" ] || printf '%s\n' "$extra"
    printf '{"type":"item.completed","item":{"id":"i1","type":"agent_message","text":"HEAD: %s\\nDiff-SHA256: %s\\nVERDICT: APPROVE"}}\n' "$HEAD_SHA" "$DIFF_SHA"
    printf '{"type":"turn.completed","usage":{}}\n'
    printf '# exit status: 0\n'
  } >"$LOG"
}

write_log_with_report() {
  local report="$1"
  {
    write_header
    printf '{"type":"item.completed","item":{"id":"i1","type":"agent_message","text":"%s"}}\n' "$report"
    printf '{"type":"turn.completed","usage":{}}\n'
    printf '# exit status: 0\n'
  } >"$LOG"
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
  {
    write_header
    printf '{"type":"item.completed","item":{"id":"i1","type":"agent_message","text":"HEAD: %s\\nDiff-SHA256: %s\\nVERDICT: APPROVE"}}\n' "$HEAD_SHA" "$DIFF_SHA"
    printf '# exit status: 0\n'
  } >"$LOG"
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
  write_log_with_report "HEAD: $HEAD_SHA\\nDiff-SHA256: $DIFF_SHA\\nLooks fine."
  check_review --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"VERDICT"* ]]
}

@test "reports advisory when the report does not echo the fixed HEAD SHA" {
  write_log_with_report "HEAD: 0000000000000000000000000000000000000000\\nDiff-SHA256: $DIFF_SHA\\nVERDICT: APPROVE"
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

@test "reports advisory when the log has an unparseable line" {
  write_log
  printf '{"type":"item.completed","item":{"type":"mcp_tool_call"\n' >>"$LOG"
  check_review --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"unparseable line"* ]]
}

@test "reports advisory when the exit status record is missing" {
  {
    write_header
    printf '{"type":"item.completed","item":{"id":"i1","type":"agent_message","text":"HEAD: %s\\nDiff-SHA256: %s\\nVERDICT: APPROVE"}}\n' "$HEAD_SHA" "$DIFF_SHA"
    printf '{"type":"turn.completed","usage":{}}\n'
  } >"$LOG"
  check_review --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"exit status record is missing"* ]]
}

@test "reports advisory when the launch boundary record is missing" {
  {
    printf '{"type":"item.completed","item":{"id":"i1","type":"agent_message","text":"HEAD: %s\\nDiff-SHA256: %s\\nVERDICT: APPROVE"}}\n' "$HEAD_SHA" "$DIFF_SHA"
    printf '{"type":"turn.completed","usage":{}}\n'
    printf '# exit status: 0\n'
  } >"$LOG"
  check_review --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"launch version record is missing"* ]]
  [[ "$output" == *"launch command record is missing"* ]]
}

@test "reports advisory when the launch command lacks a required flag" {
  {
    printf '# codex --version: codex-cli 0.180.0\n'
    printf '# command: codex exec --ephemeral --ignore-user-config --disable hooks --disable plugins --disable apps -c mcp_servers={} -s read-only -m %s -c model_reasoning_effort=%s -C %s --json -\n' "$MODEL" "$EFFORT" "$REPO_REAL"
    printf '{"type":"item.completed","item":{"id":"i1","type":"agent_message","text":"HEAD: %s\\nDiff-SHA256: %s\\nVERDICT: APPROVE"}}\n' "$HEAD_SHA" "$DIFF_SHA"
    printf '{"type":"turn.completed","usage":{}}\n'
    printf '# exit status: 0\n'
  } >"$LOG"
  check_review --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"launch command does not match"* ]]
}

@test "reports advisory when the recorded command replaces codex exec with echo" {
  {
    printf '# codex --version: codex-cli 0.180.0\n'
    printf '# command: %s\n' "$(launch_command | sed 's/^codex exec/echo/')"
    printf '{"type":"item.completed","item":{"id":"i1","type":"agent_message","text":"HEAD: %s\\nDiff-SHA256: %s\\nVERDICT: APPROVE"}}\n' "$HEAD_SHA" "$DIFF_SHA"
    printf '{"type":"turn.completed","usage":{}}\n'
    printf '# exit status: 0\n'
  } >"$LOG"
  check_review --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"launch command does not match"* ]]
}

@test "reports advisory when the recorded effort value is empty" {
  {
    printf '# codex --version: codex-cli 0.180.0\n'
    printf '# command: %s\n' "$(launch_command | sed "s/model_reasoning_effort=$EFFORT/model_reasoning_effort=/")"
    printf '{"type":"item.completed","item":{"id":"i1","type":"agent_message","text":"HEAD: %s\\nDiff-SHA256: %s\\nVERDICT: APPROVE"}}\n' "$HEAD_SHA" "$DIFF_SHA"
    printf '{"type":"turn.completed","usage":{}}\n'
    printf '# exit status: 0\n'
  } >"$LOG"
  check_review --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"launch command does not match"* ]]
}

@test "reports advisory on a log event with an unexpected JSON shape" {
  write_log '{"type":[]}'
  check_review --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"unexpected JSON event"* ]]
}

@test "keeps the check output on one line when git fails with a multi-line error" {
  write_log
  mkdir "$WORK/bin"
  cat >"$WORK/bin/git" <<'EOF'
#!/bin/sh
printf 'fatal: first line\nfatal: second line\n' >&2
exit 1
EOF
  chmod +x "$WORK/bin/git"
  run env PATH="$WORK/bin:$PATH" python3 "$SCRIPT" check --manifest "$MANIFEST" --log "$LOG" --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"fatal: first line fatal: second line"* ]]
}

@test "reports advisory when independence is undeclared even if the manifest is unreadable" {
  run python3 "$SCRIPT" check --manifest "$WORK/missing.json" --log "$LOG"
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: ADVISORY: "* ]]
  [[ "$output" == *"--independent"* ]]
}

@test "rejects when the manifest cannot be read" {
  write_log
  run python3 "$SCRIPT" check --manifest "$WORK/missing.json" --log "$LOG" --independent
  [ "$status" -eq 1 ]
  [ "${#lines[@]}" -eq 1 ]
  [[ "$output" == "verdict-review: REJECT: "* ]]
}
