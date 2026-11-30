"""Parse Claude Code transcripts and derive session-level skill data."""

import json
import sys
from pathlib import Path


def _normalize_jsonl_line(obj: dict) -> dict:
    """Normalize a Claude Code JSONL line into a flat message dict.

    Claude Code wraps API messages in an envelope. We flatten this so that
    content is directly accessible. If already flat, pass through unchanged.
    """
    inner = obj.get("message")
    if not isinstance(inner, dict):
        return obj

    normalized = {}

    for key in ("type", "timestamp", "sessionId", "cwd", "uuid",
                "parentUuid", "userType", "requestId"):
        if key in obj:
            normalized[key] = obj[key]

    for key in ("role", "content", "model", "id", "stop_reason",
                "stop_sequence", "usage"):
        if key in inner:
            if key == "type" and "type" in normalized:
                continue
            normalized[key] = inner[key]

    if "role" not in normalized:
        outer_type = obj.get("type", "")
        role_map = {"human": "user", "user": "user",
                    "assistant": "assistant", "tool_result": "tool"}
        normalized["role"] = role_map.get(outer_type, outer_type)

    return normalized


def parse_jsonl_session(filepath: str, verbose: bool = False) -> dict | None:
    """Parse a single .jsonl session file into structured data."""
    session_id = Path(filepath).stem
    messages = []
    skills_loaded = []
    user_turns = []
    errors = []

    try:
        with open(filepath, "r", encoding="utf-8") as f:
            for line_num, line in enumerate(f, 1):
                line = line.strip()
                if not line:
                    continue
                try:
                    obj = json.loads(line)
                    obj = _normalize_jsonl_line(obj)
                    messages.append(obj)
                except json.JSONDecodeError as e:
                    errors.append(f"Line {line_num}: {e}")
    except Exception as e:
        if verbose:
            print(f"  ERROR reading {filepath}: {e}", file=sys.stderr)
        return None

    if not messages:
        return None

    for msg in messages:
        msg_type = msg.get("type", msg.get("role", ""))

        if msg_type in ("human", "user"):
            content = msg.get("content", "")
            if isinstance(content, str) and content.strip():
                user_turns.append(content.strip())
            elif isinstance(content, list):
                text_parts = [
                    p.get("text", "") for p in content
                    if isinstance(p, dict) and p.get("type") == "text"
                ]
                combined = " ".join(t for t in text_parts if t).strip()
                if combined:
                    user_turns.append(combined)

        if msg_type in ("assistant",):
            content = msg.get("content", [])
            if isinstance(content, list):
                for block in content:
                    if isinstance(block, dict) and block.get("type") == "tool_use":
                        _check_skill_load(block, skills_loaded)

        if msg_type == "tool_use":
            _check_skill_load(msg, skills_loaded)

        for tc in msg.get("tool_calls", []):
            if isinstance(tc, dict):
                _check_skill_load(tc, skills_loaded)

    first_ts = _extract_timestamp(messages[0]) if messages else None
    last_ts = _extract_timestamp(messages[-1]) if messages else None

    result = {
        "session_id": session_id,
        "filepath": filepath,
        "messages": messages,
        "skills_loaded": list(dict.fromkeys(skills_loaded)),
        "user_turns": user_turns,
        "first_timestamp": first_ts,
        "last_timestamp": last_ts,
        "message_count": len(messages),
        "user_turn_count": len(user_turns),
    }

    if errors and verbose:
        print(f"  WARN {session_id}: {len(errors)} parse errors", file=sys.stderr)
        result["parse_errors"] = errors

    return result


CLAUDE_BUILTIN_COMMANDS = frozenset([
    "help", "clear", "compact", "model", "usage", "cost", "login", "logout",
    "status", "config", "permissions", "doctor", "review", "init", "memory",
    "mcp", "fast", "slow", "vim", "emacs", "terminal-setup", "tools", "tasks",
    "bug", "quit", "exit", "diff", "undo", "resume", "ide", "add-dir",
    "release-notes", "listen", "pr-comments",
])


def _check_skill_load(tool_call: dict, skills_loaded: list):
    name = tool_call.get("name", "")
    inp = tool_call.get("input", {})

    if name in ("view", "Read", "read_file"):
        path = inp.get("path", inp.get("file_path", ""))
        if isinstance(path, str) and "SKILL.md" in path:
            skills_loaded.append(path)

    if name in ("bash", "bash_tool", "execute_command"):
        cmd = inp.get("command", inp.get("cmd", ""))
        if isinstance(cmd, str) and "SKILL.md" in cmd:
            for token in cmd.split():
                if "SKILL.md" in token:
                    skills_loaded.append(token)
                    break


def _extract_timestamp(msg: dict) -> str | None:
    for key in ("timestamp", "created_at", "ts"):
        val = msg.get(key)
        if val:
            return str(val)
    return None


def _build_turn_skill_map(messages: list[dict]) -> list[dict]:
    """For each user turn, find which skills were loaded between that turn
    and the next user turn."""
    result = []
    turn_index = 0
    current_user_msg = None
    skills_since_last_turn = []

    for msg in messages:
        msg_type = msg.get("type", msg.get("role", ""))

        if msg_type in ("human", "user"):
            if current_user_msg is not None:
                result.append({
                    "turn_index": turn_index,
                    "user_message": current_user_msg,
                    "skills_loaded_after": list(dict.fromkeys(skills_since_last_turn)),
                    "is_builtin_command": _is_builtin_command(current_user_msg),
                })
                turn_index += 1

            content = msg.get("content", "")
            if isinstance(content, list):
                text_parts = [
                    p.get("text", "") for p in content
                    if isinstance(p, dict) and p.get("type") == "text"
                ]
                content = " ".join(t for t in text_parts if t)
            current_user_msg = content.strip() if isinstance(content, str) else ""
            skills_since_last_turn = []

        else:
            _extract_skills_from_msg(msg, skills_since_last_turn)

    if current_user_msg is not None:
        result.append({
            "turn_index": turn_index,
            "user_message": current_user_msg,
            "skills_loaded_after": list(dict.fromkeys(skills_since_last_turn)),
            "is_builtin_command": _is_builtin_command(current_user_msg),
        })

    return result


def _is_builtin_command(msg: str) -> bool:
    msg = msg.strip()
    if not msg.startswith("/"):
        return False
    cmd = msg.lstrip("/").split()[0].split("\n")[0].lower() if msg else ""
    return cmd in CLAUDE_BUILTIN_COMMANDS


def _extract_skills_from_msg(msg: dict, skills_list: list):
    msg_type = msg.get("type", msg.get("role", ""))

    if msg_type in ("assistant",):
        content = msg.get("content", [])
        if isinstance(content, list):
            for block in content:
                if isinstance(block, dict) and block.get("type") == "tool_use":
                    _check_skill_load(block, skills_list)

    if msg_type == "tool_use":
        _check_skill_load(msg, skills_list)

    for tc in msg.get("tool_calls", []):
        if isinstance(tc, dict):
            _check_skill_load(tc, skills_list)
