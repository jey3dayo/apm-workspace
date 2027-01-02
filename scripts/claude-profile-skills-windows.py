"""Expose APM's deployed skills to Claude profiles on Windows."""

import os
import re
import secrets
import subprocess
import sys
from pathlib import Path

PROFILES = (
    ".claude",
    ".claude-glimmer",
    ".claude-qwen4",
    ".claude-nexus",
    ".claude-glimmer-dmix",
    ".claude-magnitude",
)
VALID_NAME = re.compile(r"[A-Za-z0-9][A-Za-z0-9._-]*\Z")
STATE = ".apm-claude-profile-skills-windows"
MARKER_SUFFIX = ".managed"


def path_key(path):
    value = os.fspath(path)
    if value.upper().startswith("\\\\?\\UNC\\"):
        value = "\\\\" + value[8:]
    elif value.startswith("\\\\?\\"):
        value = value[4:]
    return os.path.normcase(os.path.abspath(value))


def marker_matches(marker, source):
    return (
        marker.is_file()
        and not marker.is_symlink()
        and marker.read_text(encoding="utf-8") == path_key(source)
    )


def prune_stale(target, state, source, eligible):
    removed = 0
    for marker in sorted(state.iterdir()):
        if not marker.name.endswith(MARKER_SUFFIX):
            continue
        name = marker.name.removesuffix(MARKER_SUFFIX)
        expected = source / name
        if not VALID_NAME.fullmatch(name) or name in eligible:
            continue
        if not marker_matches(marker, expected):
            continue
        dest = target / name
        if not os.path.lexists(dest):
            marker.unlink()
            continue
        if not dest.is_junction() or path_key(os.readlink(dest)) != path_key(expected):
            print(f"warning: keeping replaced skill {dest}", file=sys.stderr)
            continue
        moved = state / f".prune-{secrets.token_hex(16)}"
        os.rename(dest, moved)
        if not moved.is_junction() or path_key(os.readlink(moved)) != path_key(
            expected
        ):
            if not os.path.lexists(dest):
                os.rename(moved, dest)
            raise RuntimeError(f"skill changed during cleanup; preserved at {moved}")
        os.rmdir(moved)
        marker.unlink()
        removed += 1
    return removed


def sync(source, profiles):
    if not source.is_dir() or source.is_symlink() or source.is_junction():
        raise RuntimeError(f"expected an ordinary source directory: {source}")
    skills = [
        p
        for p in source.iterdir()
        if p.is_dir()
        and not p.is_symlink()
        and not p.is_junction()
        and (p / "SKILL.md").is_file()
    ]
    for skill in skills:
        if not VALID_NAME.fullmatch(skill.name):
            raise RuntimeError(f"unsupported skill name: {skill.name}")
    if not skills and not any(
        (profile / STATE).is_dir()
        and not (profile / STATE).is_symlink()
        and not (profile / STATE).is_junction()
        and any((profile / STATE).glob(f"*{MARKER_SUFFIX}"))
        for profile in profiles
    ):
        raise RuntimeError(f"no deployed skills found: {source}")
    eligible = {skill.name for skill in skills}
    for profile in profiles:
        if not os.path.lexists(profile):
            continue
        if not profile.is_dir() or profile.is_symlink() or profile.is_junction():
            raise RuntimeError(f"expected an ordinary profile directory: {profile}")
        target = profile / "skills"
        target.mkdir(exist_ok=True)
        if target.is_symlink() or target.is_junction() or not target.is_dir():
            raise RuntimeError(f"expected an ordinary skills directory: {target}")
        state = profile / STATE
        if not skills and not os.path.lexists(state):
            continue
        state.mkdir(exist_ok=True)
        if state.is_symlink() or state.is_junction() or not state.is_dir():
            raise RuntimeError(f"expected an ordinary state directory: {state}")
        removed = prune_stale(target, state, source, eligible)
        created = kept = 0
        for skill in sorted(skills):
            dest = target / skill.name
            if os.path.lexists(dest):
                if not (dest / "SKILL.md").is_file():
                    raise RuntimeError(f"existing skill is not readable: {dest}")
                kept += 1
                continue
            if any(char in str(dest) + str(skill) for char in '&|<>^%!()"\r\n'):
                raise RuntimeError(
                    "paths containing cmd metacharacters are unsupported"
                )
            marker = state / f"{skill.name}{MARKER_SUFFIX}"
            try:
                with marker.open("x", encoding="utf-8") as handle:
                    handle.write(path_key(skill))
            except FileExistsError:
                if not marker_matches(marker, skill):
                    raise RuntimeError(f"invalid managed marker: {marker}")
            result = subprocess.run(
                ["cmd.exe", "/d", "/c", "mklink", "/J", str(dest), str(skill)],
                check=False,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            if result.returncode:
                raise RuntimeError(
                    f"could not create junction {dest}: mklink exited {result.returncode}"
                )
            created += 1
        print(f"{target}: created {created}, kept {kept}, removed {removed}")


def main():
    if os.name != "nt":
        raise RuntimeError("Windows is required")
    if sys.version_info < (3, 12):
        raise RuntimeError("Python 3.12 or later is required")
    home = Path.home()
    sync(home / ".agents" / "skills", [home / p for p in PROFILES])


if __name__ == "__main__":
    try:
        main()
    except (OSError, RuntimeError) as error:
        print(f"error: {error}", file=sys.stderr)
        sys.exit(1)
