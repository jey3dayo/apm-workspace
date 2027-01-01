#!/usr/bin/env python3
"""Prepare, launch, and check a verdict review with `codex exec -s read-only`.

The review launch flags live only in this script. `check` prints exactly one
line: ACCEPT, ADVISORY, or REJECT.
"""

import argparse
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

EXPECTED_CODEX_VERSION = "codex-cli 0.180.0"
DISABLED_FEATURES = ("hooks", "plugins", "apps")
DEFAULT_EFFORT = "low"
DEFAULT_DIFF_PATH = "tmp/review/verdict-review.diff"
PLACEHOLDERS = ("HEAD_SHA", "BASE_SHA", "DIFF_PATH", "DIFF_SHA256")
VERDICT_LINE = re.compile(r"^VERDICT: (APPROVE|REQUEST_CHANGES)$")
NEWLINES = re.compile(r"[\r\n]+")
CHILD_AGENT_COMMAND = re.compile(r"\bspawn_agent\b")
FORBIDDEN_ITEM_TYPES = {"mcp_tool_call", "collab_tool_call"}
HEADER_FIELDS = {
    "# codex --version: ": "version",
    "# command: ": "command",
    "# prompt: ": "prompt",
    "# exit status: ": "exit_status",
}
REQUIRED_FLAG_GROUPS = (
    ("--ephemeral",),
    ("--ignore-user-config",),
    ("--ignore-rules",),
    ("--disable", "hooks"),
    ("--disable", "plugins"),
    ("--disable", "apps"),
    ("-c", "mcp_servers={}"),
    ("-s", "read-only"),
    ("--json",),
)
MODELS = Path(__file__).resolve().parent.parent / "references" / "MODELS.md"


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def sha256_file(path: Path) -> str:
    return sha256_bytes(path.read_bytes())


def git_bytes(repo: Path, *args: str) -> bytes:
    result = subprocess.run(["git", "-C", str(repo), *args], capture_output=True, check=False)
    if result.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)} failed: {result.stderr.decode('utf-8', 'replace').strip()}")
    return result.stdout


def git_text(repo: Path, *args: str) -> str:
    return git_bytes(repo, *args).decode("utf-8", "replace")


def status_lines(repo: Path) -> list[str]:
    return git_text(repo, "status", "--short").splitlines()


def untracked_lines(repo: Path) -> list[str]:
    return git_text(repo, "ls-files", "--others", "--exclude-standard").splitlines()


def diff_bytes(repo: Path, base_sha: str, head_sha: str) -> bytes:
    return git_bytes(repo, "diff", "--no-ext-diff", "--no-color", "--binary", base_sha, head_sha)


def run_capture(argv: list[str]) -> str:
    result = subprocess.run(argv, capture_output=True, text=True, check=False)
    if result.returncode != 0:
        raise RuntimeError(f"{' '.join(argv)} exited {result.returncode}: {result.stderr.strip()}")
    return result.stdout.strip()


def default_reviewer_model() -> str:
    in_roles = False
    for line in MODELS.read_text(encoding="utf-8").splitlines():
        if line == "## 役割ごとのモデル対応":
            in_roles = True
            continue
        if in_roles and line.startswith("## "):
            break
        columns = line.split("|")
        if in_roles and len(columns) > 3 and columns[1].strip() == "Reviewer":
            match = re.search(r"`(gpt-[^`]+)`", columns[3])
            if match:
                return match.group(1)
    raise RuntimeError(f"Codex Reviewer model not found in {MODELS}")


def launch_command(repo: str, model: str, effort: str) -> list[str]:
    command = ["codex", "exec", "--ephemeral", "--ignore-user-config", "--ignore-rules"]
    for feature in DISABLED_FEATURES:
        command += ["--disable", feature]
    command += [
        "-c", "mcp_servers={}",
        "-s", "read-only",
        "-m", model,
        "-c", f"model_reasoning_effort={effort}",
        "-C", repo,
        "--json",
        "-",
    ]
    return command


def disabled_feature_flags() -> dict[str, str]:
    argv = ["codex"]
    for feature in DISABLED_FEATURES:
        argv += ["--disable", feature]
    argv += ["features", "list"]
    flags: dict[str, str] = {}
    for line in run_capture(argv).splitlines():
        columns = line.split()
        if columns:
            flags[columns[0]] = columns[-1]
    return flags


def is_tracked(repo: Path, relative: str) -> bool:
    result = subprocess.run(
        ["git", "-C", str(repo), "ls-files", "--error-unmatch", "--", relative],
        capture_output=True,
        check=False,
    )
    return result.returncode == 0


def load_manifest(path: str) -> dict:
    data = json.loads(Path(path).read_text(encoding="utf-8"))
    if not isinstance(data, dict):
        raise ValueError(f"manifest is not a JSON object: {path}")
    for key in (
        "repo", "base_ref", "base_sha", "head_sha", "diff_path", "diff_sha256",
        "prompt_path", "prompt_sha256", "log_path", "git_status_short", "untracked",
    ):
        if key not in data:
            raise ValueError(f"manifest is missing {key}: {path}")
    return data


def prepare(args: argparse.Namespace) -> int:
    repo = Path(args.repo).resolve(strict=True)
    root = Path(git_text(repo, "rev-parse", "--show-toplevel").strip())
    base_sha = git_text(repo, "rev-parse", "--verify", f"{args.base}^{{commit}}").strip()
    head_sha = git_text(repo, "rev-parse", "HEAD").strip()
    relative = args.diff_path
    if Path(relative).is_absolute() or ".." in Path(relative).parts:
        raise RuntimeError(f"diff path must stay inside the worktree: {relative}")
    if is_tracked(root, relative):
        raise RuntimeError(f"diff path is tracked, expected an untracked path: {relative}")
    diff_file = root / relative
    diff_file.parent.mkdir(parents=True, exist_ok=True)
    diff = diff_bytes(root, base_sha, head_sha)
    diff_file.write_bytes(diff)
    diff_sha = sha256_bytes(diff)

    draft = Path(args.prompt_draft).read_text(encoding="utf-8")
    missing = [name for name in PLACEHOLDERS if "{{" + name + "}}" not in draft]
    if missing:
        raise RuntimeError(f"prompt draft is missing placeholders: {', '.join(missing)}")
    values = {
        "HEAD_SHA": head_sha,
        "BASE_SHA": base_sha,
        "DIFF_PATH": str(diff_file),
        "DIFF_SHA256": diff_sha,
    }
    prompt = draft
    for name, value in values.items():
        prompt = prompt.replace("{{" + name + "}}", value)
    prompt_path = Path(args.prompt).resolve()
    prompt_path.parent.mkdir(parents=True, exist_ok=True)
    prompt_path.write_text(prompt, encoding="utf-8")

    manifest = {
        "repo": str(root),
        "base_ref": args.base,
        "base_sha": base_sha,
        "head_sha": head_sha,
        "diff_path": relative,
        "diff_sha256": diff_sha,
        "prompt_path": str(prompt_path),
        "prompt_sha256": sha256_file(prompt_path),
        "log_path": str(Path(args.log).resolve()),
        "git_status_short": status_lines(root),
        "untracked": untracked_lines(root),
    }
    manifest_path = Path(args.manifest).resolve()
    manifest_path.parent.mkdir(parents=True, exist_ok=True)
    manifest_path.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"verdict-review: prepared {diff_file} sha256={diff_sha} head={head_sha}")
    return 0


def run_review(args: argparse.Namespace) -> int:
    manifest = load_manifest(args.manifest)
    prompt_path = Path(manifest["prompt_path"])
    if sha256_file(prompt_path) != manifest["prompt_sha256"]:
        raise RuntimeError("prompt file changed since prepare")
    version = run_capture(["codex", "--version"])
    if version != EXPECTED_CODEX_VERSION:
        raise RuntimeError(f"codex version {version!r} does not match expected {EXPECTED_CODEX_VERSION!r}")
    flags = disabled_feature_flags()
    enabled = [name for name in DISABLED_FEATURES if flags.get(name) != "false"]
    if enabled:
        raise RuntimeError(f"features are not disabled: {', '.join(enabled)}")
    model = args.model or default_reviewer_model()
    effort = args.effort or DEFAULT_EFFORT
    command = launch_command(manifest["repo"], model, effort)
    log_path = Path(manifest["log_path"])
    log_path.parent.mkdir(parents=True, exist_ok=True)
    header = [
        f"# codex --version: {version}",
        f"# command: {' '.join(command)}",
        f"# prompt: {prompt_path}",
    ]
    with prompt_path.open("rb") as stdin, log_path.open("wb") as output:
        output.write(("\n".join(header) + "\n").encode("utf-8"))
        output.flush()
        exit_status = subprocess.run(
            command, stdin=stdin, stdout=output, stderr=subprocess.STDOUT, check=False
        ).returncode
        output.write(f"# exit status: {exit_status}\n".encode("utf-8"))
    print(f"verdict-review: ran {' '.join(command)} -> {log_path} (exit status {exit_status})")
    return exit_status


def check_repo(manifest: dict) -> list[str]:
    reasons: list[str] = []
    repo = Path(manifest["repo"])
    if not repo.is_dir():
        return [f"repository is missing: {repo}"]
    try:
        head = git_text(repo, "rev-parse", "HEAD").strip()
    except RuntimeError as error:
        return [str(error)]
    if head != manifest["head_sha"]:
        reasons.append(f"HEAD changed: {head} != {manifest['head_sha']}")
    diff_file = repo / manifest["diff_path"]
    if not diff_file.is_file():
        reasons.append(f"diff file is missing: {manifest['diff_path']}")
    else:
        actual = sha256_file(diff_file)
        if actual != manifest["diff_sha256"]:
            reasons.append(f"diff file checksum changed: {actual} != {manifest['diff_sha256']}")
    try:
        regenerated = sha256_bytes(diff_bytes(repo, manifest["base_sha"], manifest["head_sha"]))
        if regenerated != manifest["diff_sha256"]:
            reasons.append(f"regenerated diff checksum differs: {regenerated} != {manifest['diff_sha256']}")
    except RuntimeError as error:
        reasons.append(str(error))
    try:
        if status_lines(repo) != manifest["git_status_short"]:
            reasons.append("git status --short changed since prepare")
        if untracked_lines(repo) != manifest["untracked"]:
            reasons.append("untracked file list changed since prepare")
    except RuntimeError as error:
        reasons.append(str(error))
    prompt_path = Path(manifest["prompt_path"])
    try:
        prompt = prompt_path.read_text(encoding="utf-8")
    except OSError:
        reasons.append(f"prompt file is missing: {prompt_path}")
    else:
        if sha256_file(prompt_path) != manifest["prompt_sha256"]:
            reasons.append("prompt file changed since prepare")
        if manifest["head_sha"] not in prompt or manifest["diff_sha256"] not in prompt:
            reasons.append("prompt does not contain the fixed SHA and diff checksum")
    return reasons


def header_values(text: str) -> dict[str, str]:
    values: dict[str, str] = {}
    for line in text.splitlines():
        for prefix, field in HEADER_FIELDS.items():
            if line.startswith(prefix):
                values[field] = line[len(prefix):]
    return values


def load_events(text: str) -> tuple[list[dict], int]:
    events: list[dict] = []
    unparseable = 0
    for line in text.splitlines():
        if not line.strip() or line.startswith(tuple(HEADER_FIELDS)):
            continue
        try:
            value = json.loads(line)
        except json.JSONDecodeError:
            unparseable += 1
            continue
        if isinstance(value, dict):
            events.append(value)
        else:
            unparseable += 1
    return events, unparseable


def item_of(event: dict) -> dict:
    item = event.get("item")
    return item if isinstance(item, dict) else {}


def contains_sequence(tokens: list[str], sequence: tuple[str, ...]) -> bool:
    width = len(sequence)
    return any(tuple(tokens[index:index + width]) == sequence for index in range(len(tokens) - width + 1))


def has_option(tokens: list[str], option: str, accept) -> bool:
    return any(
        tokens[index] == option and index + 1 < len(tokens) and accept(tokens[index + 1])
        for index in range(len(tokens))
    )


def check_boundary(header: dict[str, str], manifest: dict) -> list[str]:
    reasons: list[str] = []
    version = header.get("version")
    if version is None:
        reasons.append("launch version record is missing")
    elif version != EXPECTED_CODEX_VERSION:
        reasons.append(f"launch version {version!r} does not match expected {EXPECTED_CODEX_VERSION!r}")
    command = header.get("command")
    if command is None:
        reasons.append("launch command record is missing")
        return reasons
    tokens = command.split()
    missing = [" ".join(group) for group in REQUIRED_FLAG_GROUPS if not contains_sequence(tokens, group)]
    if not has_option(tokens, "-m", lambda value: bool(value) and not value.startswith("-")):
        missing.append("-m <model>")
    if not any(token.startswith("model_reasoning_effort=") for token in tokens):
        missing.append("-c model_reasoning_effort=<effort>")
    if not has_option(tokens, "-C", lambda value: value == manifest["repo"]):
        missing.append(f"-C {manifest['repo']}")
    if not tokens or tokens[-1] != "-":
        missing.append("-")
    if missing:
        reasons.append(f"launch command is missing required flags: {', '.join(missing)}")
    return reasons


def check_log(text: str, manifest: dict) -> list[str]:
    reasons: list[str] = []
    header = header_values(text)
    reasons += check_boundary(header, manifest)
    exit_status = header.get("exit_status")
    if exit_status is None:
        reasons.append("exit status record is missing")
    elif exit_status != "0":
        reasons.append(f"codex exec exit status is {exit_status}")
    events, unparseable = load_events(text)
    if unparseable:
        reasons.append(f"log has {unparseable} unparseable line(s)")
    if not events:
        reasons.append("log has no JSON events")
        return reasons
    if not any(event.get("type") == "turn.completed" for event in events):
        reasons.append("turn.completed is missing")
    violations: set[str] = set()
    for event in events:
        item = item_of(event)
        for kind in (item.get("type"), event.get("type")):
            if kind in FORBIDDEN_ITEM_TYPES:
                violations.add(str(kind))
        if item.get("type") == "command_execution" and CHILD_AGENT_COMMAND.search(str(item.get("command", ""))):
            violations.add("spawn_agent")
    if violations:
        reasons.append(f"disallowed tool calls in log: {', '.join(sorted(violations))}")
    messages = [
        str(item_of(event).get("text", ""))
        for event in events
        if event.get("type") == "item.completed" and item_of(event).get("type") == "agent_message"
    ]
    if not messages:
        reasons.append("log has no agent_message report")
        return reasons
    report = messages[-1]
    report_lines = [line.strip() for line in report.splitlines() if line.strip()]
    if not report_lines or not VERDICT_LINE.match(report_lines[-1]):
        reasons.append("final line is not a VERDICT line")
    if manifest["head_sha"] not in report:
        reasons.append("report does not echo the fixed HEAD SHA")
    if manifest["diff_sha256"] not in report:
        reasons.append("report does not echo the diff checksum")
    return reasons


def single_line(value: str) -> str:
    return NEWLINES.sub(" ", value).strip()


def check_review(args: argparse.Namespace) -> int:
    if not args.independent:
        print("verdict-review: ADVISORY: independence is not declared (--independent)")
        return 1
    try:
        manifest = load_manifest(args.manifest)
        log_path = Path(args.log) if args.log else Path(manifest["log_path"])
        log_text = log_path.read_text(encoding="utf-8", errors="replace")
    except (OSError, ValueError, KeyError) as error:
        print(f"verdict-review: REJECT: {single_line(str(error))}")
        return 1
    reasons = check_repo(manifest) + check_log(log_text, manifest)
    if reasons:
        print(f"verdict-review: ADVISORY: {single_line('; '.join(reasons))}")
        return 1
    print("verdict-review: ACCEPT")
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Prepare, launch, and check a verdict review.")
    subparsers = parser.add_subparsers(dest="mode", required=True)

    prepare_parser = subparsers.add_parser("prepare", help="Pin the diff, prompt, and manifest.")
    prepare_parser.add_argument("--repo", required=True)
    prepare_parser.add_argument("--base", required=True)
    prepare_parser.add_argument("--prompt-draft", required=True)
    prepare_parser.add_argument("--manifest", required=True)
    prepare_parser.add_argument("--prompt", required=True)
    prepare_parser.add_argument("--log", required=True)
    prepare_parser.add_argument("--diff-path", default=DEFAULT_DIFF_PATH)
    prepare_parser.set_defaults(handler=prepare)

    run_parser = subparsers.add_parser("run", help="Launch codex exec with the pinned flags.")
    run_parser.add_argument("--manifest", required=True)
    run_parser.add_argument("--model")
    run_parser.add_argument("--effort")
    run_parser.set_defaults(handler=run_review)

    check_parser = subparsers.add_parser("check", help="Check the acceptance conditions.")
    check_parser.add_argument("--manifest", required=True)
    check_parser.add_argument("--log")
    check_parser.add_argument("--independent", action="store_true")
    check_parser.set_defaults(handler=check_review)

    return parser


def main() -> int:
    args = build_parser().parse_args()
    if args.mode == "check":
        return check_review(args)
    try:
        return args.handler(args)
    except (RuntimeError, OSError, ValueError, KeyError, json.JSONDecodeError) as error:
        print(f"verdict-review: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
