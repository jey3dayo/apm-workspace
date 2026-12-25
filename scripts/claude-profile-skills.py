"""Share deployed Claude skills with local profiles, preserving profile overrides."""

import errno
import os
import sys
from contextlib import ExitStack, suppress
from pathlib import Path


def managed_link(skills_fd, name, target):
    try:
        return os.readlink(name, dir_fd=skills_fd) == target
    except OSError as exc:
        if exc.errno not in (errno.EINVAL, errno.ENOENT):
            raise
        return False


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

        # App-owned symlinks such as ego-browser may resolve outside HOME.
        eligible = {
            skill.name
            for skill in source.iterdir()
            if not skill.name.startswith(".") and not skill.is_symlink() and (skill / "SKILL.md").is_file()
        }
        linked = removed = 0
        for name in sorted(eligible | set(os.listdir(skills_fd))):
            if name.startswith("."):
                continue
            target = os.path.relpath(source / name, root)
            if name not in eligible:
                if managed_link(skills_fd, name, target):
                    with suppress(FileNotFoundError):
                        os.unlink(name, dir_fd=skills_fd)
                        removed += 1
                continue
            try:
                os.symlink(target, name, dir_fd=skills_fd)
                linked += 1
            except FileExistsError:
                if not managed_link(skills_fd, name, target):
                    print(f"warning: keeping existing {root / name}", file=sys.stderr)
        print(f"{root}: linked {linked} new skills, removed {removed} stale links")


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
