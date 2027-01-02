"""Expose APM's deployed skills to Claude profiles on Windows."""

import os
import re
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
    if not skills:
        raise RuntimeError(f"no deployed skills found: {source}")
    for profile in profiles:
        if not os.path.lexists(profile):
            continue
        if not profile.is_dir() or profile.is_symlink() or profile.is_junction():
            raise RuntimeError(f"expected an ordinary profile directory: {profile}")
        target = profile / "skills"
        target.mkdir(exist_ok=True)
        if target.is_symlink() or target.is_junction() or not target.is_dir():
            raise RuntimeError(f"expected an ordinary skills directory: {target}")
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
            result = subprocess.run(
                ["cmd.exe", "/d", "/c", "mklink", "/J", str(dest), str(skill)],
                check=False,
                capture_output=True,
                text=True,
            )
            if result.returncode:
                raise RuntimeError(
                    f"could not create junction {dest}: {result.stderr or result.stdout}"
                )
            created += 1
        print(f"{target}: created {created}, kept {kept}")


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
