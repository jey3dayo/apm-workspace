#!/usr/bin/env python3
"""
collect_transcripts.py — Collect and parse Claude Code session transcripts.

Reads .jsonl session files from ~/.claude/projects/ and produces a structured
JSON file suitable for routing analysis.

Usage:
    python3 collect_transcripts.py <project-path> [options]

Arguments:
    project-path    Path to a Claude project directory under ~/.claude/projects/,
                    OR a direct project working directory (auto-resolves the
                    encoded path). Use "all" to scan all projects.

Options:
    --days N        Only include sessions from the last N days (default: 14)
    --output PATH   Output file path (default: ./transcripts.json)
    --min-turns N   Skip sessions with fewer than N user turns (default: 1)
    --verbose       Print progress and parsing details
"""

import json
import os
import sys
import glob
import argparse
from datetime import datetime, timedelta, timezone
from importlib import util as _importlib_util
from pathlib import Path

_session_path = Path(__file__).resolve().with_name("transcript_session.py")
_session_spec = _importlib_util.spec_from_file_location("transcript_session", _session_path)
if _session_spec is None or _session_spec.loader is None:
    raise ImportError(f"Cannot load transcript parser from {_session_path}")
_transcript_session = _importlib_util.module_from_spec(_session_spec)
_session_spec.loader.exec_module(_transcript_session)

CLAUDE_BUILTIN_COMMANDS = _transcript_session.CLAUDE_BUILTIN_COMMANDS
_build_turn_skill_map = _transcript_session._build_turn_skill_map
parse_jsonl_session = _transcript_session.parse_jsonl_session


def encode_project_path(working_dir: str) -> str:
    """Convert a working directory to Claude's encoded project directory name.

    Claude Code encodes /Users/sakasegawa/src/github.com/nyosegawa/aituber as
    -Users-sakasegawa-src-github-com-nyosegawa-aituber
    (replace / and . with -, no trailing -)
    """
    abs_path = os.path.abspath(os.path.expanduser(working_dir))
    encoded = abs_path.replace("/", "-").replace(".", "-")
    if not encoded.startswith("-"):
        encoded = "-" + encoded
    return encoded


def find_project_dir(project_path: str) -> list[str]:
    """Resolve project_path to one or more ~/.claude/projects/ directories."""
    claude_projects = os.path.expanduser("~/.claude/projects")

    if project_path == "all":
        if not os.path.isdir(claude_projects):
            return []
        return [
            os.path.join(claude_projects, d)
            for d in os.listdir(claude_projects)
            if os.path.isdir(os.path.join(claude_projects, d))
        ]

    # Direct path to a claude projects subdirectory
    if os.path.isdir(project_path) and project_path.startswith(claude_projects):
        return [project_path]

    # Path under ~/.claude/projects/ by name
    direct = os.path.join(claude_projects, project_path)
    if os.path.isdir(direct):
        return [direct]

    # Working directory — encode it and try exact match
    encoded = encode_project_path(project_path)
    encoded_path = os.path.join(claude_projects, encoded)
    if os.path.isdir(encoded_path):
        return [encoded_path]

    # Fuzzy: try without trailing dash (backward compat)
    encoded_trail = encoded.rstrip("-") if encoded.endswith("-") else encoded + "-"
    alt_path = os.path.join(claude_projects, encoded_trail)
    if os.path.isdir(alt_path):
        return [alt_path]

    return []


def auto_detect_project(cwd: str, verbose: bool = False) -> str | None:
    """Auto-detect the Claude project directory from a working directory.

    Strategy:
    1. Exact match: encode cwd -> check if dir exists
    2. Walk up parent dirs: maybe cwd is a subdirectory of the project root
    3. Return None if no match found (caller should prompt user)
    """
    claude_projects = os.path.expanduser("~/.claude/projects")
    if not os.path.isdir(claude_projects):
        return None

    available = set(os.listdir(claude_projects))
    abs_cwd = os.path.abspath(os.path.expanduser(cwd))

    # Try exact match first
    encoded = encode_project_path(abs_cwd)
    if os.path.basename(encoded) in available:
        return os.path.join(claude_projects, os.path.basename(encoded))

    # Walk up parent directories (cwd might be a subdir of the project)
    current = abs_cwd
    while current != os.path.dirname(current):  # stop at root
        current = os.path.dirname(current)
        encoded_parent = encode_project_path(current)
        name = os.path.basename(encoded_parent) if "/" in encoded_parent else encoded_parent
        if name in available:
            if verbose:
                print(f"  Auto-detected project: {name} (from parent of cwd)",
                      file=sys.stderr)
            return os.path.join(claude_projects, name)

    return None


def list_available_projects() -> list[dict]:
    """List all available projects with decoded paths for display."""
    claude_projects = os.path.expanduser("~/.claude/projects")
    if not os.path.isdir(claude_projects):
        return []

    result = []
    for name in sorted(os.listdir(claude_projects)):
        full = os.path.join(claude_projects, name)
        if not os.path.isdir(full):
            continue

        # Decode: -Users-sakasegawa-src-... -> /Users/sakasegawa/src/...
        decoded = name.replace("-", "/")
        if decoded.startswith("/"):
            pass  # already correct
        else:
            decoded = "/" + decoded

        # Count sessions
        sessions = glob.glob(os.path.join(full, "*.jsonl"))

        result.append({
            "encoded": name,
            "decoded": decoded,
            "path": full,
            "session_count": len(sessions),
        })

    return result


def filter_by_date(sessions: list[dict], days: int) -> list[dict]:
    """Filter sessions to only those within the last N days."""
    cutoff = datetime.now(timezone.utc) - timedelta(days=days)
    filtered = []

    for s in sessions:
        ts = s.get("first_timestamp")
        if ts is None:
            filtered.append(s)
            continue

        try:
            dt = datetime.fromisoformat(ts.replace("Z", "+00:00"))
            if dt >= cutoff:
                filtered.append(s)
        except (ValueError, TypeError):
            try:
                dt = datetime.fromtimestamp(float(ts), tz=timezone.utc)
                if dt >= cutoff:
                    filtered.append(s)
            except (ValueError, TypeError):
                filtered.append(s)

    return filtered


def collect(
    project_path: str,
    days: int = 14,
    min_turns: int = 1,
    verbose: bool = False,
) -> dict:
    """Main collection function. Returns structured JSON with session data."""
    project_dirs = find_project_dir(project_path)
    if not project_dirs:
        return {
            "error": f"No project directory found for: {project_path}",
            "hint": "Check ~/.claude/projects/ for available projects, "
                    "or use 'all' to scan everything.",
        }

    all_sessions = []
    parse_errors = []

    for pdir in project_dirs:
        jsonl_files = glob.glob(os.path.join(pdir, "*.jsonl"))
        if verbose:
            print(f"Scanning {pdir}: {len(jsonl_files)} session files", file=sys.stderr)

        for fp in sorted(jsonl_files):
            basename = Path(fp).name
            if basename == "history.jsonl":
                continue

            session = parse_jsonl_session(fp, verbose=verbose)
            if session is None:
                parse_errors.append(fp)
                continue

            if session["user_turn_count"] >= min_turns:
                all_sessions.append(session)

    if days > 0:
        before = len(all_sessions)
        all_sessions = filter_by_date(all_sessions, days)
        if verbose:
            print(
                f"Date filter: {before} -> {len(all_sessions)} sessions "
                f"(last {days} days)",
                file=sys.stderr,
            )

    all_sessions.sort(
        key=lambda s: s.get("first_timestamp") or "",
        reverse=True,
    )

    all_skills = set()
    total_turns = 0
    for s in all_sessions:
        all_skills.update(s["skills_loaded"])
        total_turns += s["user_turn_count"]

    # Strip raw messages — turn_skill_map has all the routing analysis needs
    sessions_slim = []
    for s in all_sessions:
        slim = {k: v for k, v in s.items()
                if k not in ("messages", "user_turns")}
        turn_skill_map = _build_turn_skill_map(s["messages"])
        slim["turn_skill_map"] = turn_skill_map
        slim["project_dir"] = _extract_project_dir(s["filepath"])
        sessions_slim.append(slim)

    # Per-project session counts
    sessions_by_project = {}
    for s in sessions_slim:
        pdir = s.get("project_dir", "unknown")
        sessions_by_project[pdir] = sessions_by_project.get(pdir, 0) + 1

    return {
        "project_path": project_path,
        "collected_at": datetime.now(timezone.utc).isoformat(),
        "config": {"days": days, "min_turns": min_turns},
        "sessions": sessions_slim,
        "summary": {
            "total_sessions": len(sessions_slim),
            "total_user_turns": total_turns,
            "unique_skills_loaded": sorted(all_skills),
            "skills_never_loaded": [],
            "parse_errors": len(parse_errors),
            "sessions_by_project": sessions_by_project,
        },
        "parse_error_files": parse_errors if parse_errors else [],
    }


def _extract_project_dir(session_filepath: str) -> str | None:
    """Extract the encoded project directory name from a session filepath.

    Session files live at ~/.claude/projects/<encoded-project-dir>/<uuid>.jsonl.
    Returns the encoded dir name (e.g., '-Users-sakasegawa-src-github-com-nyosegawa-aituber').
    """
    parts = Path(session_filepath).parts
    # Find 'projects' in the path and take the next segment
    for i, part in enumerate(parts):
        if part == "projects" and i + 1 < len(parts):
            return parts[i + 1]
    return None


def main():
    parser = argparse.ArgumentParser(
        description="Collect Claude Code session transcripts for skill routing analysis"
    )
    parser.add_argument(
        "project_path", nargs="?", default=None,
        help='Project path, encoded directory name, or "all". '
             'If omitted, auto-detects from --cwd.',
    )
    parser.add_argument(
        "--cwd", default=None,
        help="Working directory to auto-detect project from",
    )
    parser.add_argument(
        "--list", action="store_true", dest="list_projects",
        help="List all available projects and exit",
    )
    parser.add_argument(
        "--days", type=int, default=14,
        help="Include sessions from the last N days (default: 14, 0=all)",
    )
    parser.add_argument(
        "--output", default="./transcripts.json",
        help="Output file path (default: ./transcripts.json)",
    )
    parser.add_argument(
        "--min-turns", type=int, default=1,
        help="Skip sessions with fewer than N user turns (default: 1)",
    )
    parser.add_argument(
        "--verbose", action="store_true",
        help="Print progress details",
    )

    args = parser.parse_args()

    if args.list_projects:
        projects = list_available_projects()
        if not projects:
            print("No projects found in ~/.claude/projects/", file=sys.stderr)
            sys.exit(1)
        print(f"Found {len(projects)} projects:\n")
        for p in projects:
            print(f"  {p['decoded']}")
            print(f"    encoded: {p['encoded']}")
            print(f"    sessions: {p['session_count']}")
            print()
        sys.exit(0)

    project_path = args.project_path

    if project_path is None and args.cwd:
        detected = auto_detect_project(args.cwd, verbose=args.verbose)
        if detected:
            project_path = detected
            print(f"Auto-detected project: {os.path.basename(detected)}",
                  file=sys.stderr)
        else:
            print(f"ERROR: Could not auto-detect project from cwd: {args.cwd}",
                  file=sys.stderr)
            print(f"\nAvailable projects:", file=sys.stderr)
            for p in list_available_projects():
                print(f"  {p['decoded']}  ({p['session_count']} sessions)",
                      file=sys.stderr)
            sys.exit(1)
    elif project_path is None:
        print("ERROR: No project path specified. Use a path argument, "
              "--cwd for auto-detect, or --list to see available projects.",
              file=sys.stderr)
        sys.exit(1)

    result = collect(
        project_path,
        days=args.days,
        min_turns=args.min_turns,
        verbose=args.verbose,
    )

    if "error" in result:
        print(json.dumps(result, indent=2), file=sys.stderr)
        sys.exit(1)

    os.makedirs(os.path.dirname(os.path.abspath(args.output)), exist_ok=True)
    with open(args.output, "w", encoding="utf-8") as f:
        json.dump(result, f, indent=2, ensure_ascii=False, default=str)

    summary = result["summary"]
    print(
        f"Collected {summary['total_sessions']} sessions, "
        f"{summary['total_user_turns']} user turns, "
        f"{len(summary['unique_skills_loaded'])} unique skills loaded"
    )
    if summary["parse_errors"]:
        print(f"  ({summary['parse_errors']} sessions had parse errors)")
    print(f"Output: {args.output}")


if __name__ == "__main__":
    main()
