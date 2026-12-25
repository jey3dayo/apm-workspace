"""Share deployed Claude skills with local profiles, preserving profile overrides."""

import errno
import os
import sys
from contextlib import ExitStack, suppress
from pathlib import Path


def sync_profile(profile, source):
    # Pin both directories so a concurrent replacement cannot redirect writes.
    flags = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW
    with ExitStack() as stack:
        root = profile / "skills"
        try:
            profile_fd = os.open(profile, flags)
            stack.callback(os.close, profile_fd)
            with suppress(FileExistsError):
                os.mkdir("skills", dir_fd=profile_fd)
            skills_fd = os.open("skills", flags, dir_fd=profile_fd)
            stack.callback(os.close, skills_fd)
        except OSError as exc:
            if exc.errno not in (errno.ELOOP, errno.ENOTDIR):
                raise
            print(f"warning: skipping {root}: expected plain directories", file=sys.stderr)
            return

        linked = 0
        for skill in sorted(source.iterdir()):
            if skill.name.startswith(".") or not (skill / "SKILL.md").is_file():
                continue
            target = os.path.relpath(skill, root)
            try:
                os.symlink(target, skill.name, dir_fd=skills_fd)
                linked += 1
            except FileExistsError:
                with suppress(OSError):
                    if os.readlink(skill.name, dir_fd=skills_fd) == target:
                        continue
                print(f"warning: keeping existing {root / skill.name}", file=sys.stderr)
        print(f"{root}: linked {linked} new skills")


def main():
    home = Path.home()
    source = home / ".claude/skills"
    for profile in (home / ".claude-glimmer", home / ".claude-qwen4"):
        if not os.path.lexists(profile):
            continue
        if not source.is_dir():
            sys.exit(f"error: missing Claude skills directory: {source}")
        sync_profile(profile, source)


if __name__ == "__main__":
    main()
