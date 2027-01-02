"""Expose APM's deployed skills to Claude profiles on Windows."""

import json
import os
import re
import secrets
import subprocess
import sys
from pathlib import Path

PROFILES = (
    ".claude-glimmer",
    ".claude-qwen4",
    ".claude-nexus",
    ".claude-glimmer-dmix",
    ".claude-magnitude",
)
VALID_NAME = re.compile(r"[A-Za-z0-9][A-Za-z0-9._-]*\Z")
STATE = ".apm-claude-profile-skills-windows"
MARKER_SUFFIX = ".owned-v3"


def report(message, stream):
    encoding = stream.encoding or "utf-8"
    safe = message.encode(encoding, errors="backslashreplace").decode(encoding)
    print(safe, file=stream)


def path_key(path):
    value = os.fspath(path)
    if value.upper().startswith("\\\\?\\UNC\\"):
        value = "\\\\" + value[8:]
    elif value.startswith("\\\\?\\"):
        value = value[4:]
    return os.path.normcase(os.path.abspath(value))


def marker_matches(marker, source, junction=None, info=None):
    if not marker.is_file() or marker.is_symlink():
        return False
    try:
        data = json.loads(marker.read_text(encoding="utf-8"))
    except (UnicodeError, json.JSONDecodeError):
        return False
    if (
        not isinstance(data, dict)
        or data.get("source") != path_key(source)
        or type(data.get("device")) is not int
        or type(data.get("inode")) is not int
        or data["inode"] == 0
    ):
        return False
    if junction is None and info is None:
        return True
    if info is None:
        info = os.lstat(junction)
    return data["device"] == info.st_dev and data["inode"] == info.st_ino


def mark_owned(marker, source, info):
    temp = marker.parent / f".marker-{secrets.token_hex(16)}"
    try:
        with temp.open("x", encoding="utf-8") as handle:
            json.dump(
                {
                    "source": path_key(source),
                    "device": info.st_dev,
                    "inode": info.st_ino,
                },
                handle,
            )
            handle.flush()
            os.fsync(handle.fileno())
        try:
            os.rename(temp, marker)
        except FileExistsError:
            if not marker_matches(marker, source, info=info):
                raise RuntimeError(f"managed marker changed: {marker}") from None
    finally:
        if os.path.lexists(temp):
            temp.unlink()


def prune_stale(target, state, source, eligible):
    removed = 0
    for marker in sorted(state.iterdir()):
        if not marker.name.endswith(MARKER_SUFFIX):
            continue
        name = marker.name.removesuffix(MARKER_SUFFIX)
        expected = source / name
        if not VALID_NAME.fullmatch(name):
            continue
        if not marker_matches(marker, expected):
            continue
        dest = target / name
        moved = state / f".prune-{name}"
        if name in eligible:
            if os.path.lexists(moved) and os.path.lexists(dest):
                if (
                    moved.is_junction()
                    and path_key(os.readlink(moved)) == path_key(expected)
                    and marker_matches(marker, expected, moved)
                ):
                    os.rmdir(moved)
                    marker.unlink()
                else:
                    report(f"warning: keeping replaced staged skill {moved}", sys.stderr)
            if os.path.lexists(moved) and not os.path.lexists(dest):
                if (
                    moved.is_junction()
                    and path_key(os.readlink(moved)) == path_key(expected)
                    and marker_matches(marker, expected, moved)
                ):
                    os.rename(moved, dest)
                else:
                    report(
                        f"warning: keeping replaced staged skill {moved}", sys.stderr
                    )
            continue
        if not os.path.lexists(dest):
            if os.path.lexists(moved):
                if (
                    not moved.is_junction()
                    or path_key(os.readlink(moved)) != path_key(expected)
                    or not marker_matches(marker, expected, moved)
                ):
                    report(
                        f"warning: keeping replaced staged skill {moved}", sys.stderr
                    )
                    continue
                os.rmdir(moved)
                removed += 1
            marker.unlink()
            continue
        if (
            not dest.is_junction()
            or path_key(os.readlink(dest)) != path_key(expected)
            or not marker_matches(marker, expected, dest)
        ):
            report(f"warning: keeping replaced skill {dest}", sys.stderr)
            continue
        os.rename(dest, moved)
        if (
            not moved.is_junction()
            or path_key(os.readlink(moved)) != path_key(expected)
            or not marker_matches(marker, expected, moved)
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
    invalid = []
    for profile in profiles:
        if not os.path.lexists(profile):
            continue
        if not profile.is_dir() or profile.is_symlink() or profile.is_junction():
            report(f"warning: skipping non-ordinary profile directory: {profile}", sys.stderr)
            continue
        target = profile / "skills"
        if os.path.lexists(target) and (
            target.is_symlink() or target.is_junction() or not target.is_dir()
        ):
            report(f"warning: skipping non-ordinary skills directory: {target}", sys.stderr)
            continue
        target.mkdir(exist_ok=True)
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
            marker = state / f"{skill.name}{MARKER_SUFFIX}"
            if os.path.lexists(dest):
                if marker_matches(marker, skill) and (
                    not dest.is_junction()
                    or path_key(os.readlink(dest)) != path_key(skill)
                    or not marker_matches(marker, skill, dest)
                ):
                    marker.unlink()
                if not (dest / "SKILL.md").is_file():
                    report(
                        f"warning: existing skill is not readable: {dest}", sys.stderr
                    )
                    invalid.append(str(dest))
                    continue
                kept += 1
                continue
            if any(char in str(dest) + str(skill) for char in '&|<>^%!()"\r\n'):
                raise RuntimeError(
                    "paths containing cmd metacharacters are unsupported"
                )
            if os.path.lexists(marker):
                if not marker_matches(marker, skill):
                    raise RuntimeError(f"invalid managed marker: {marker}")
                marker.unlink()
            staged = state / f".create-{secrets.token_hex(16)}"
            info = None
            try:
                result = subprocess.run(
                    ["cmd.exe", "/d", "/c", "mklink", "/J", str(staged), str(skill)],
                    check=False,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.PIPE,
                )
                if result.returncode:
                    try:
                        detail = result.stderr.decode("utf-8")
                    except UnicodeDecodeError:
                        detail = result.stderr.decode("oem", errors="replace")
                    raise RuntimeError(
                        f"could not create junction {dest}: mklink exited {result.returncode}: {detail.strip()}"
                    )
                info = os.lstat(staged)
                if (
                    not staged.is_junction()
                    or not info.st_ino
                    or path_key(os.readlink(staged)) != path_key(skill)
                ):
                    raise RuntimeError(f"cannot identify created junction: {staged}")
                os.rename(staged, dest)
                mark_owned(marker, skill, info)
            finally:
                if info is not None and os.path.lexists(staged):
                    current = os.lstat(staged)
                    if (
                        staged.is_junction()
                        and current.st_dev == info.st_dev
                        and current.st_ino == info.st_ino
                        and path_key(os.readlink(staged)) == path_key(skill)
                    ):
                        os.rmdir(staged)
                    else:
                        report(
                            f"warning: preserving changed staged skill {staged}",
                            sys.stderr,
                        )
            created += 1
        report(
            f"{target}: created {created}, kept {kept}, removed {removed}", sys.stdout
        )
    if invalid:
        raise RuntimeError(f"existing skills are not readable: {', '.join(invalid)}")


def main():
    if os.name != "nt":
        raise RuntimeError("Windows is required")
    if sys.version_info < (3, 12):
        raise RuntimeError("Python 3.12 or later is required")
    home = Path.home()
    sync(home / ".claude" / "skills", [home / p for p in PROFILES])


if __name__ == "__main__":
    try:
        main()
    except (OSError, RuntimeError) as error:
        report(f"error: {error}", sys.stderr)
        sys.exit(1)
